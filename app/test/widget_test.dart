// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/control.dart';
import 'package:novra/models.dart';
import 'package:novra/platform.dart';
import 'package:novra/rules.dart';
import 'package:novra/dns.dart';
import 'package:novra/home.dart';
import 'package:novra/log.dart';
import 'package:novra/more_settings.dart';
import 'package:novra/state.dart';
import 'package:novra/strings.dart';
import 'package:novra/ui.dart';

import 'fake_control.dart';

String? clipboard;

/// Starts the app on a phone whose language is [phone]: Persian, unless a
/// test is about something else.
Future<(FakeControl, AppState)> start(
  WidgetTester tester, {
  void Function(FakeControl)? before,
  Locale phone = const Locale('fa', 'IR'),
}) async {
  tester.platformDispatcher.localesTestValue = [phone];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  // The phone's clipboard.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    switch (call.method) {
      case 'Clipboard.getData':
        return clipboard == null ? null : {'text': clipboard};
      case 'Clipboard.setData':
        clipboard = (call.arguments as Map)['text'] as String?;
    }
    return null;
  });
  final control = FakeControl();
  before?.call(control);
  final state = AppState(control);
  await state.load();
  await tester.pumpWidget(NovraApp(state: state));
  await tester.pumpAndSettle();
  return (control, state);
}

/// Opens the routing, from the settings.
Future<void> openRouting(WidgetTester tester) async {
  await tester.tap(find.text('تنظیمات').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('مسیریابی'));
  await tester.pumpAndSettle();
}

/// A phone's screen: 360 by 780.
void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Taps what may be below the fold of a sheet.
Future<void> tapIn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens the sheet of the ways to add a server.
Future<void> openAdd(WidgetTester tester) async {
  // What was said a moment ago would be over the button.
  tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).clearSnackBars();
  await tester.pumpAndSettle();
  await tester.tap(find.text('افزودن سرور'));
  await tester.pumpAndSettle();
}

void main() {
  // The app as it is on a phone; test/desktop_test.dart has it on a computer.
  setUpAll(() => onDesktop = false);
  testWidgets('a new app is in Persian, right to left, and says how to begin', (tester) async {
    await start(tester);
    expect(Directionality.of(tester.element(find.text('وصل نیست'))), TextDirection.rtl);
    // Nothing to connect yet: the ring says what it would do and waits.
    expect(find.text('وصل شو'), findsOneWidget);
    expect(tester.widget<InkWell>(find.byKey(const ValueKey('ring'))).onTap, isNull);
    expect(find.text('هنوز سروری نیست'), findsOneWidget);

    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    expect(find.text('هنوز سروری نداری'), findsOneWidget);
    await tester.tap(find.text('افزودن سرور'));
    await tester.pumpAndSettle();
    expect(find.text('چسباندن لینک'), findsOneWidget);
    expect(find.text('اسکن کد QR'), findsOneWidget);
    expect(find.text('از روی عکس'), findsOneWidget);
    expect(find.text('ساختن WARP رایگان'), findsOneWidget);
  });

  testWidgets('a WARP profile is made after saying what that means', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('افزودن سرور'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ساختن WARP رایگان'));
    await tester.pumpAndSettle();
    expect(find.textContaining('شرایط استفاده‌ی Cloudflare'), findsOneWidget);
    expect(control.calls, isNot(contains('warp.register')));

    // An API that does not answer: said in the dialog, which stays.
    control.warpDown = true;
    await tester.tap(find.text('بساز'));
    await tester.pumpAndSettle();
    expect(find.text('warp: the API did not answer'), findsOneWidget);
    expect(state.profiles, isEmpty);

    control.warpDown = false;
    await tester.tap(find.text('بساز'));
    await tester.pumpAndSettle();
    expect(find.text('«WARP» افزوده شد'), findsOneWidget);
    expect(state.chosen, 'warp');
    // MASQUE first: where WireGuard is filtered, the device is already
    // on the key that works.
    expect(control.warpAsked, {'masque_first': true});
    // A server is one line: its name, and how many ways it has.
    expect(find.text('WARP'), findsOneWidget);
    expect(find.text('۳ راه'), findsOneWidget);
  });

  testWidgets('the ring says whether it is connected and changes it; the way and what it carried are in the details', (tester) async {
    final (control, state) = await start(tester, before: (c) => c.call('warp.register'));
    expect(state.chosen, 'warp');
    expect(find.text('وصل نیست'), findsOneWidget);

    control.upFor = const Duration(hours: 1, minutes: 2, seconds: 3);
    await tester.tap(find.text('وصل شو'));
    await tester.pumpAndSettle();
    expect(control.calls, contains('connect warp'));
    expect(find.text('وصل است'), findsOneWidget);
    // How long it has been up, and the way it is up by, in a word.
    expect(find.textContaining('۰۱:۰۲:۰'), findsOneWidget);
    expect(find.text('از راه WARP با WireGuard'), findsOneWidget);
    expect(find.textContaining('ارسال'), findsNothing);

    // The details: the way it is connected over, where it comes out, and
    // what was carried, which shows though the engine says nothing of it
    // by itself.
    await tester.tap(find.text('جزئیات و سنجش سرعت'));
    await tester.pumpAndSettle();
    expect(find.text('وصل از راه WARP با WireGuard'), findsOneWidget);
    expect(find.text('جایی که بیرون می‌آیید'), findsOneWidget);
    expect(find.text('203.0.113.7'), findsOneWidget);
    expect(find.text('AS13335'), findsOneWidget);
    expect(find.text('🇩🇪 آلمان'), findsOneWidget);
    expect(find.text('ارسال ۰ بایت'), findsOneWidget);
    control.carry(1536, 5 * 1000 * 1000);
    await tester.pump(AppState.countsEvery);
    await tester.pump();
    expect(find.text('ارسال ۱٫۵ کیلوبایت'), findsOneWidget);
    expect(find.text('دریافت ۵٫۰ مگابایت'), findsOneWidget);
    // A Novra server's session, with a way kept ready beside the one in use.
    control.setState('connected', chain: 'relay > tls > direct', extra: ['relay > quic > direct']);
    await tester.pump();
    expect(find.text('۱ راه دیگر آماده نگه داشته می‌شود.'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    // The engine finds the tunnel gone and connects again; what it said is
    // in the log, not on the screen.
    control.setState('reconnecting', error: 'the connection did not answer', trying: ['warp-masque-h2 > direct', 'relay > noise-kcp > dns > dns']);
    await tester.pump();
    expect(find.text('دوباره وصل می‌شود'), findsOneWidget);
    expect(find.text('انصراف'), findsOneWidget);
    expect(find.text('the connection did not answer'), findsNothing);
    control.setState('connected', chain: 'warp-masque > direct');
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('ring')));
    await tester.pumpAndSettle();
    expect(control.calls.last, 'disconnect');
    expect(find.text('وصل نیست'), findsOneWidget);

    control.setState('failed', error: 'no chain connected');
    await tester.pump();
    expect(find.text('وصل نشد'), findsOneWidget);
    expect(find.text('دوباره امتحان کن'), findsOneWidget);
    expect(find.text('هیچ‌کدام از راه‌های این سرور روی این شبکه جواب نداد.'), findsOneWidget);
    expect(find.text('no chain connected'), findsNothing);
    await tester.tap(find.text('دوباره امتحان کن'));
    await tester.pumpAndSettle();
    expect(control.calls.last, 'connect warp');
  });

  testWidgets('another server is chosen from the ring\'s screen, and connected in place of the one before', (tester) async {
    final (control, state) = await start(tester, before: (c) {
      c.call('warp.register');
      c.call('profiles.import', {'link': 'novra://home'});
    });
    expect(state.chosen, 'warp');
    await tester.tap(find.text('وصل شو'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WARP'));
    await tester.pumpAndSettle();
    expect(find.text('انتخاب سرور'), findsOneWidget);
    await tester.tap(find.text('home').last);
    await tester.pumpAndSettle();
    expect(state.chosen, 'home');
    // The engine switches: no disconnect, so the tunnel stays meanwhile.
    expect(control.calls, contains('connect home'));
    expect(control.calls, isNot(contains('disconnect')));
    expect(find.text('وصل است'), findsOneWidget);
  });

  testWidgets('the connection is measured, and a faster way to WARP looked for', (tester) async {
    final (control, _) = await start(tester, before: (c) => c.call('warp.register', {'masque_first': true}));
    // Nothing to measure while not connected.
    expect(find.text('جزئیات و سنجش سرعت'), findsNothing);
    await tester.tap(find.text('وصل شو'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('جزئیات و سنجش سرعت'));
    await tester.pumpAndSettle();
    expect(find.text('سنجش سرعت'), findsOneWidget);
    expect(find.text('راه سریع‌تر'), findsOneWidget);

    // The speed test says what it costs before it starts.
    control.speedGate = Completer<void>();
    await tester.tap(find.text('سنجش سرعت'));
    await tester.pumpAndSettle();
    expect(find.textContaining('حداکثر ۹۰ مگابایت'), findsOneWidget);
    expect(control.calls, isNot(contains('engine.speed')));
    await tester.tap(find.widgetWithText(FilledButton, 'شروع'));
    await _pumpFrames(tester);
    expect(find.text('در حال سنجش… حدود ۲۰ ثانیه.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'شروع')).onPressed, isNull);
    control.speedGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('۴٫۲ مگابیت بر ثانیه'), findsOneWidget);
    expect(find.text('۱٫۳ مگابیت بر ثانیه'), findsOneWidget);
    expect(find.text('۱۸۰ میلی‌ثانیه (±۱۴)'), findsOneWidget);
    expect(find.textContaining('مرکز داده‌ی Cloudflare: FRA'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'دوباره'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    // A faster way: the connection moved to it.
    await tester.tap(find.text('جزئیات و سنجش سرعت'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه سریع‌تر'));
    await tester.pumpAndSettle();
    expect(find.textContaining('از نو شروع می‌شود'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'شروع'));
    await tester.pumpAndSettle();
    expect(find.text('به راه سریع‌تری رفت: WARP به‌جای ۶۴۰ میلی‌ثانیه در ۱۲۰ میلی‌ثانیه جواب می‌دهد.'), findsOneWidget);
    expect(find.text('برای مقایسه، سرعت را دوباره بسنج.'), findsOneWidget);

    // None faster: the way stays.
    control.fasterAnswer = {...control.fasterAnswer, 'moved': false, 'way_ms': 130};
    await tester.tap(find.widgetWithText(FilledButton, 'دوباره'));
    await tester.pumpAndSettle();
    expect(find.textContaining('راهی که وصل است سریع‌ترین است: WARP در ۱۳۰ میلی‌ثانیه جواب می‌دهد. ۹ از ۱۷'), findsOneWidget);

    // Faster, but the connection could not be made through it.
    control.fasterAnswer = {...control.fasterAnswer, 'error': 'chain: exit "warp-masque": no answer'};
    await tester.tap(find.widgetWithText(FilledButton, 'دوباره'));
    await tester.pumpAndSettle();
    expect(find.textContaining('یک راه سریع‌تر جواب داد (۱۲۰ میلی‌ثانیه)'), findsOneWidget);
    expect(find.text('chain: exit "warp-masque": no answer'), findsOneWidget);

    // What the engine refuses is said.
    control.status = {...control.status, 'state': 'idle'};
    await tester.tap(find.widgetWithText(FilledButton, 'دوباره'));
    await tester.pumpAndSettle();
    expect(find.text('engine: not connected'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    // No faster way is looked for for a way of another kind.
    control.setState('connected', chain: 'relay > noise-kcp > dns > dns');
    await tester.pump();
    await tester.tap(find.text('جزئیات و سنجش سرعت'));
    await tester.pumpAndSettle();
    expect(find.text('سنجش سرعت'), findsOneWidget);
    expect(find.text('راه سریع‌تر'), findsNothing);
  });

  testWidgets('a phone that does not allow the VPN is told why it is needed', (tester) async {
    final (control, _) = await start(tester, before: (c) {
      c.call('warp.register');
      c.denyVpn = true;
    });
    await tester.tap(find.text('وصل شو'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اجازه‌ی ساختن VPN'), findsOneWidget);
    expect(find.text('وصل نیست'), findsOneWidget);
    expect(control.calls, contains('connect warp'));
  });

  testWidgets('a link is pasted, refused if it is none, and its profile chosen and deleted', (tester) async {
    clipboard = 'something else';
    final (control, state) = await start(tester, before: (c) => c.call('warp.register'));
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    await openAdd(tester);
    await tester.tap(find.text('چسباندن لینک'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'example.com');
    await tester.tap(find.text('افزودن'));
    await tester.pumpAndSettle();
    expect(find.text('این یک لینک novra:// خوانا نیست.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  novra://home ');
    await tester.tap(find.text('افزودن'));
    await tester.pumpAndSettle();
    expect(state.profiles.map((p) => p.id), ['warp', 'home']);
    expect(state.chosen, 'warp');

    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
    expect(control.settings['connect_on_start'], 'home');

    // A link in the clipboard is offered; one that was copied is the
    // profile's.
    clipboard = 'novra://fromclipboard';
    await openAdd(tester);
    await tester.tap(find.text('چسباندن لینک'));
    await tester.pumpAndSettle();
    expect(find.text('novra://fromclipboard'), findsOneWidget);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(GroupTile).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('کپی لینک'));
    await tester.pumpAndSettle();
    expect(clipboard, 'novra://home');
    expect(find.textContaining('کلیدهای این پروفایل داخل لینک است'), findsOneWidget);

    // The profile in use cannot be deleted; another can, after asking.
    await tester.longPress(find.byType(GroupTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(find.text('«WARP» حذف شود؟'), findsOneWidget);
    await tester.tap(find.text('حذف').last);
    await tester.pumpAndSettle();
    expect(state.profiles.map((p) => p.id), ['home']);
  });

  testWidgets('a profile is shown as a QR code, and one is read with the camera or in a picture', (tester) async {
    final (control, state) = await start(tester, before: (c) => c.call('warp.register'));
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(GroupTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نمایش کد QR'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('qr')), findsOneWidget);
    expect(find.textContaining('کلیدهای این پروفایل داخل آن است'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    // Read with the camera, a link is offered to be added, as one pasted.
    control.camera = 'novra://scanned\n';
    await openAdd(tester);
    await tester.tap(find.text('اسکن کد QR'));
    await tester.pumpAndSettle();
    expect(control.cameraPrompt, 'کد QR پروفایل Novra را داخل کادر بگیر');
    expect(find.text('novra://scanned'), findsOneWidget);
    await tester.tap(find.text('افزودن'));
    await tester.pumpAndSettle();
    expect(state.profiles.map((p) => p.id), ['warp', 'scanned']);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // A user who went back is left alone.
    control.camera = null;
    await openAdd(tester);
    await tester.tap(find.text('اسکن کد QR'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    // What goes wrong is said.
    control.camera = ControlError(ControlError.noCamera, 'the camera was not allowed');
    await openAdd(tester);
    await tester.tap(find.text('اسکن کد QR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اجازه‌ی استفاده از دوربین را ندارد'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    control.picture = 'example.com';
    await openAdd(tester);
    await tester.tap(find.text('از روی عکس'));
    await tester.pumpAndSettle();
    expect(find.text('این کد QR لینک novra:// ندارد.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    control.picture = ControlError(ControlError.noQr, 'no QR code could be read in the picture');
    await openAdd(tester);
    await tester.tap(find.text('از روی عکس'));
    await tester.pumpAndSettle();
    expect(find.text('در این عکس کد QR خوانده نشد.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    control.picture = 'novra://pictured';
    await openAdd(tester);
    await tester.tap(find.text('از روی عکس'));
    await tester.pumpAndSettle();
    expect(find.text('novra://pictured'), findsOneWidget);
  });

  testWidgets('resolvers are looked for, for a profile with a DNS tunnel only, and the search can be stopped', (tester) async {
    final (control, state) = await start(tester, before: (c) {
      c.call('warp.register');
      c.call('profiles.import', {'link': 'novra://tunnel'});
    });
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    // WARP has no DNS tunnel: nothing to look for.
    await tester.longPress(find.byType(GroupTile).first);
    await tester.pumpAndSettle();
    expect(find.text('یافتن ریزالور'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(GroupTile).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('یافتن ریزالور'));
    await _pumpFrames(tester);
    expect(control.scanAsked, {'profile': 'tunnel', 'keep': true});
    expect(find.text('در حال شروع…'), findsOneWidget);

    control.searchGoes('tunnel', 'searching', done: 40, total: 96, found: [
      {'resolver': 'tls://9.9.9.9:853', 'rtt_ms': 84},
    ]);
    await tester.pump();
    expect(find.text('۴۰ از ۹۶ امتحان شد، ۱ پیدا شد.'), findsOneWidget);
    expect(find.text('tls://9.9.9.9:853'), findsOneWidget);
    expect(find.text('۸۴ میلی‌ثانیه'), findsOneWidget);
    // A search for another profile is not this one's.
    control.searchGoes('other', 'failed', error: 'nothing');
    await tester.pump();
    expect(find.text('۴۰ از ۹۶ امتحان شد، ۱ پیدا شد.'), findsNothing);
    control.searchGoes('tunnel', 'searching', done: 41, total: 96, found: [
      {'resolver': 'tls://9.9.9.9:853', 'rtt_ms': 84},
    ]);
    await tester.pump();

    await tester.tap(find.text('توقف'));
    await _pumpFrames(tester);
    expect(control.calls, contains('scan.cancel'));
    control.searchGoes('tunnel', 'cancelled', done: 41, total: 96, found: [
      {'resolver': 'tls://9.9.9.9:853', 'rtt_ms': 84},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('جستجو متوقف شد.'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    // Once more, to the end: what was found is said, and the profile read
    // again, since it now begins with what was found.
    await tester.longPress(find.byType(GroupTile).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('یافتن ریزالور'));
    await _pumpFrames(tester);
    final reads = control.calls.where((c) => c == 'profiles.list').length;
    control.searchGoes('tunnel', 'done', done: 96, total: 96, found: [
      {'resolver': 'tls://9.9.9.9:853', 'rtt_ms': 84},
      {'resolver': '1.1.1.1:53', 'rtt_ms': 120},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('۲ ریزالور پیدا شد و از این به بعد اول در پروفایل است.'), findsOneWidget);
    expect(control.calls.where((c) => c == 'profiles.list').length, reads + 1);
    expect(state.search!.found.length, 2);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    // And when nothing was found.
    await tester.longPress(find.byType(GroupTile).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('یافتن ریزالور'));
    await _pumpFrames(tester);
    control.searchGoes('tunnel', 'failed', done: 96, total: 96, error: 'no resolver was found');
    await tester.pumpAndSettle();
    expect(find.textContaining('از این شبکه ریزالوری پیدا نشد'), findsOneWidget);
  });

  testWidgets('the resolver search shows all it found with their services, takes the user\'s own, and leads to the resolvers', (tester) async {
    final (control, state) = await start(tester, before: (c) => c.call('profiles.import', {'link': 'novra://tunnel'}));
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(GroupTile).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('یافتن ریزالور'));
    await _pumpFrames(tester);
    // While it searches, no field to add one.
    expect(find.byKey(const ValueKey('own resolver')), findsNothing);
    final found = [
      for (var i = 1; i <= 7; i++) {'resolver': '203.0.113.$i:53', 'rtt_ms': 100 + i, 'service': '203.0.113.$i'},
      {'resolver': 'tcp://8.8.8.8:53', 'rtt_ms': 90, 'service': 'google'},
      {'resolver': '192.168.1.1:53', 'rtt_ms': 30, 'service': 'local'},
    ];
    control.searchGoes('tunnel', 'done', done: 96, total: 96, found: found);
    await tester.pumpAndSettle();
    // Every one, not the first five.
    for (final f in found) {
      await tester.scrollUntilVisible(find.text('${f['resolver']}'), 50, scrollable: find.byType(Scrollable).last);
      expect(find.text('${f['resolver']}'), findsOneWidget);
    }
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('خود شبکه'), findsOneWidget);
    // A service by its address is not said twice.
    expect(find.text('203.0.113.1'), findsNothing);

    // The user's own: put first among theirs, and searched again.
    final starts = control.calls.where((c) => c == 'scan.start').length;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('own resolver')), 50, scrollable: find.byType(Scrollable).last);
    await tester.enterText(find.byKey(const ValueKey('own resolver')), ' tcp://9.9.9.9 ');
    await tester.tap(find.text('افزودن و جست‌وجوی دوباره'));
    await _pumpFrames(tester);
    expect(state.dnsResolvers, contains('tcp://9.9.9.9'));
    expect(control.calls.where((c) => c == 'scan.start').length, starts + 1);
    control.searchGoes('tunnel', 'done', done: 97, total: 97, found: found);
    await tester.pumpAndSettle();

    // And to the resolvers and their record types.
    await tester.scrollUntilVisible(find.byKey(const ValueKey('to resolvers')), 50, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.byKey(const ValueKey('to resolvers')));
    await tester.pumpAndSettle();
    expect(find.text('tcp://9.9.9.9'), findsOneWidget);
  });

  testWidgets('a profile\'s ways are put in another order', (tester) async {
    final (control, state) = await start(tester, before: (c) {
      c.call('warp.register', {'masque_first': true});
      c.call('profiles.import', {'link': 'novra://tunnel'});
    });
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    // A profile of one way has no order to change.
    await tester.longPress(find.byType(GroupTile).last);
    await tester.pumpAndSettle();
    expect(find.text('راه‌ها'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(GroupTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها'));
    await tester.pumpAndSettle();
    expect(find.textContaining('۱. '), findsOneWidget);
    expect(find.textContaining('۳. '), findsOneWidget);
    // Nothing changed, nothing to save.
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'ذخیره')).onPressed, isNull);
    // No arrows and no switches: a tap turns a way on or off, a drag by
    // its handle moves it.
    expect(find.byTooltip('بالاتر'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    // WireGuard, last, is dragged first; then MASQUE over HTTP/3, now
    // second, is dragged last.
    await tester.ensureVisible(find.byKey(const ValueKey('drag-2')));
    await tester.pumpAndSettle();
    await tester.timedDrag(find.byKey(const ValueKey('drag-2')), const Offset(0, -120), const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('drag-0')));
    await tester.pumpAndSettle();
    await tester.timedDrag(find.byKey(const ValueKey('drag-0')), const Offset(0, 120), const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(control.putAsked!['replace'], isTrue);
    expect(state.profiles.first.chains.map((c) => c.join(' > ')), [
      'warp-wg > direct',
      'warp-masque-h2 > direct',
      'warp-masque > direct',
    ]);

    // A way turned off: kept, not listed among what the profile tries,
    // and not all of them.
    await tester.longPress(find.byType(GroupTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('on-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-0')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('on-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-1')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('on-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-2')));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('دست‌کم یک راه باید روشن بماند.'), findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'ذخیره')).onPressed, isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('on-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-1')));
    await tester.ensureVisible(find.byKey(const ValueKey('on-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-2')));
    await tester.pump();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    final put = ((control.putAsked!['profile'] as Map)['chains'] as List).cast<Map>();
    expect([for (final c in put) c['off'] == true], [true, false, false]);
    expect(state.profiles.first.off, {0});
    expect(state.profiles.first.chains.length, 3);
    // Two ways are on, of three.
    expect(find.text('۲ راه'), findsOneWidget);

    // Ping, at the bottom: every way that is on as the screen has them,
    // saved or not, each on its own; each one's answer beside it.
    control.wayPingAnswers[1] = {'reason': 'timeout'};
    await tester.longPress(find.byType(GroupTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('on-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('ping-ways')));
    await tester.pumpAndSettle();
    expect(control.pingAsked!['only'], [0, 1, 2]);
    expect(control.pingAsked!['ways'], isTrue);
    expect(find.descendant(of: find.byKey(const ValueKey('ping-0')), matching: find.text('120 ms')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('ping-1')), matching: find.text('بی‌پاسخ')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('ping-2')), matching: find.text('120 ms')), findsOneWidget);
    // A way turned off shows no answer, and is not pinged the next time.
    await tester.ensureVisible(find.byKey(const ValueKey('on-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-1')));
    await tester.pump();
    expect(find.byKey(const ValueKey('ping-1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ping-ways')));
    await tester.pumpAndSettle();
    expect(control.pingAsked!['only'], [0, 2]);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    expect(state.profiles.first.off, {0});
  });

  testWidgets('what the server says of the account shows, and why it turned the user away', (tester) async {
    final (control, _) = await start(tester, before: (c) => c.call('profiles.import', {'link': 'novra://tunnel'}));
    await tester.tap(find.text('وصل شو'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account')), findsNothing);
    final ends = DateTime.now().toUtc().add(const Duration(days: 30));
    control.setState('connected', chain: 'relay > tls > direct', account: {
      'name': 'hemn',
      'up': 2000000000,
      'down': 8000000000,
      'quota': 50000000000,
      'expires': DateTime.utc(ends.year, ends.month, ends.day).toIso8601String(),
    });
    await tester.pump();
    expect(find.text('۴۰٫۰ گیگابایت از ۵۰٫۰ گیگابایت باقی مانده'), findsOneWidget);
    expect(find.textContaining('روز مانده'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // With no quota, what was used; with no end, no date.
    control.setState('connected', chain: 'relay > tls > direct', account: {'name': 'hemn', 'up': 1500, 'down': 0});
    await tester.pump();
    expect(find.text('۱٫۵ کیلوبایت مصرف شده'), findsOneWidget);
    expect(find.textContaining('روز مانده'), findsNothing);
    // What the server's operator keeps from the app is not shown: the
    // volume; then the days too, and so nothing.
    final day = DateTime.utc(ends.year, ends.month, ends.day).toIso8601String();
    control.setState('connected', chain: 'relay > tls > direct', account: {'name': 'hemn', 'up': 0, 'down': 0, 'expires': day, 'hide': ['volume']});
    await tester.pump();
    expect(find.textContaining('مصرف شده'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('روز مانده'), findsOneWidget);
    control.setState('connected', chain: 'relay > tls > direct', account: {'name': 'hemn', 'up': 0, 'down': 0, 'hide': ['volume', 'days']});
    await tester.pump();
    expect(find.byKey(const ValueKey('account')), findsNothing);

    control.setState('failed', error: 'no chain could connect: the server refused', refusal: 'used_up');
    await tester.pump();
    expect(find.textContaining('حجم این اشتراک تمام شده است'), findsOneWidget);
    expect(find.text('no chain could connect: the server refused'), findsNothing);
    control.setState('failed', error: 'no chain could connect: the server refused', refusal: 'too_many_devices');
    await tester.pump();
    expect(find.textContaining('به اندازه‌ای که این اشتراک اجازه می‌دهد دستگاه وصل است'), findsOneWidget);
  });

  testWidgets('a WARP profile\'s QR code says it is one device; another\'s does not', (tester) async {
    await start(tester, before: (c) {
      c.call('warp.register');
      c.call('profiles.import', {'link': 'novra://tunnel'});
    });
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    for (final (which, said) in [(0, findsOneWidget), (1, findsNothing)]) {
      await tester.longPress(find.byType(GroupTile).at(which));
      await tester.pumpAndSettle();
      await tester.tap(find.text('نمایش کد QR'));
      await tester.pumpAndSettle();
      expect(find.textContaining('دو گوشی نمی‌توانند هم‌زمان'), said);
      await tester.tap(find.text('بستن'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('back while resolvers are looked for stops the search, and the dialog says so', (tester) async {
    final (control, state) = await start(tester, before: (c) => c.call('profiles.import', {'link': 'novra://tunnel'}));
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(GroupTile).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('یافتن ریزالور'));
    await _pumpFrames(tester);
    expect(find.textContaining('دامنه‌ی تونل را می‌بیند'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await _pumpFrames(tester);
    expect(control.calls, contains('scan.cancel'));
    expect(find.byType(AlertDialog), findsOneWidget);
    control.searchGoes('tunnel', 'cancelled', done: 3, total: 96);
    await tester.pumpAndSettle();
    expect(find.text('جستجو متوقف شد.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(state.search!.searching, isFalse);
  });

  testWidgets('what another app shares: a link is offered, and why a picture gave none is said', (tester) async {
    final (control, _) = await start(tester);
    control.emit({'shared': 'no_qr'});
    await tester.pumpAndSettle();
    expect(find.text('در این عکس کد QR خوانده نشد.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    control.emit({'shared': 'not_novra'});
    await tester.pumpAndSettle();
    expect(find.text('این کد QR لینک novra:// ندارد.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    control.emit({'link': 'novra://shared'});
    await tester.pumpAndSettle();
    expect(find.text('novra://shared'), findsOneWidget);
  });

  testWidgets('the apps that use Novra are chosen, and kept where the VPN reads them', (tester) async {
    final (control, state) = await start(tester);
    await openRouting(tester);
    expect(find.text('همه‌ی برنامه‌ها از Novra رد می‌شوند.'), findsOneWidget);
    await tester.tap(find.text('برنامه‌هایی که از Novra استفاده می‌کنند'));
    await tester.pumpAndSettle();
    // All apps: there is nothing to choose.
    expect(find.text('Telegram'), findsNothing);
    expect(control.calls, isNot(contains('apps')));

    await tester.tap(find.text('فقط برنامه‌های انتخاب‌شده'));
    await tester.pumpAndSettle();
    expect(control.prefs['apps.mode'], 'only');
    expect(find.textContaining('اگر برنامه‌ای انتخاب نشود'), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);

    await tester.tap(find.text('Telegram'));
    await tester.pumpAndSettle();
    expect(control.prefs['apps.list'], '["org.telegram.messenger"]');
    expect(find.textContaining('اگر برنامه‌ای انتخاب نشود'), findsNothing);
    await tester.tap(find.text('Instagram'));
    await tester.pumpAndSettle();
    expect(control.prefs['apps.list'], '["com.instagram.android","org.telegram.messenger"]');
    await tester.tap(find.text('Instagram'));
    await tester.pumpAndSettle();
    expect(control.prefs['apps.list'], '["org.telegram.messenger"]');

    // The system's that carry other apps' traffic say what they carry.
    await tester.scrollUntilVisible(find.text('Google Play services'), 100,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).last);
    expect(find.text('اعلان‌های بسیاری از برنامه‌ها را می‌رساند'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bank');
    await tester.pumpAndSettle();
    expect(find.text('Telegram'), findsNothing);
    expect(find.text('Bank'), findsOneWidget);

    await tester.tap(find.text('همه به‌جز برنامه‌های انتخاب‌شده'));
    await tester.pumpAndSettle();
    expect(control.prefs['apps.mode'], 'except');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('همه‌ی برنامه‌ها به‌جز ۱ برنامه از Novra رد می‌شوند.'), findsOneWidget);

    // What was chosen is read again when the app starts.
    final again = AppState(control);
    await again.load();
    expect(again.appsMode, AppsMode.except);
    expect(again.appsChosen, {'org.telegram.messenger'});
    expect(state.appsChosen, {'org.telegram.messenger'});
  });

  testWidgets('the language is changed, and the app speaks it at once', (tester) async {
    final (_, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('زبان'));
    await tester.pumpAndSettle();
    for (final name in ['English', 'فارسی', '中文（简体）', 'Русский', 'Türkçe', 'العربية']) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(state.language, 'en');
    expect(find.text('Routing'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Settings').first)), TextDirection.ltr);
    await tester.scrollUntilVisible(find.text('About and updates'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('About and updates'));
    await tester.pumpAndSettle();
    expect(find.textContaining('novra test'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Not connected'), findsOneWidget);
  });

  testWidgets('the names are looked up through the tunnel over UDP (DoU) or plain TCP as well', (tester) async {
    phone(tester);
    final (_, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('DNS'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('DNS'));
    await tester.pumpAndSettle();
    final screen = find.descendant(of: find.byType(SubScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Cloudflare (DoU)'), 200, scrollable: screen);
    await tester.pumpAndSettle();
    expect(find.text('Cloudflare (TCP)'), findsOneWidget);
    await tester.tap(find.text('Cloudflare (DoU)'));
    await tester.pumpAndSettle();
    expect(state.tunnelDns, ['udp://1.1.1.1', 'udp://1.0.0.1']);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Cloudflare (DoU)'), findsOneWidget);
  });

  testWidgets('the look is the phone\'s, or light or dark as the user chooses, and kept', (tester) async {
    final (control, state) = await start(tester);
    ThemeMode mode() => tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
    expect(mode(), ThemeMode.system);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    expect(find.text('مثل گوشی'), findsOneWidget);
    await tester.tap(find.text('ظاهر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تیره'));
    await tester.pumpAndSettle();
    expect(state.appearance, 'dark');
    expect(mode(), ThemeMode.dark);
    expect(Theme.of(tester.element(find.text('ظاهر'))).brightness, Brightness.dark);
    expect(find.text('تیره'), findsOneWidget);
    final again = AppState(control);
    await again.load();
    expect(again.themeMode, ThemeMode.dark);
    await tester.tap(find.text('ظاهر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('روشن'));
    await tester.pumpAndSettle();
    expect(mode(), ThemeMode.light);
    expect(Theme.of(tester.element(find.text('ظاهر'))).brightness, Brightness.light);
  });

  testWidgets('the routing is one list: the old direct lists become rules, at the end', (tester) async {
    phone(tester);
    final (control, state) = await start(
      tester,
      before: (c) => c.settings['routing'] = {
        'direct': ['iran', 'private'],
        'rules': [
          {
            'domain': ['geosite:category-ads-all'],
            'action': 'block',
          },
        ],
      },
    );
    // Nothing is reached otherwise than before: the engine looked at the
    // direct lists after the rules.
    expect(control.settings['routing'], {
      'rules': [
        {
          'domain': ['geosite:category-ads-all'],
          'action': 'block',
        },
        {
          'list': ['ir'],
          'action': 'direct',
        },
        {
          'list': ['private'],
          'action': 'direct',
        },
      ],
    });
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    expect(find.text('۳ قانون'), findsOneWidget);
    await openRouting(tester);
    expect(find.text('تبلیغات'), findsOneWidget);
    expect(find.text('سایت‌های ایران'), findsOneWidget);
    expect(find.text('شبکه‌ی خانه'), findsOneWidget);
    expect(find.text('هر چیز دیگر'), findsOneWidget);
    expect(find.text('مسدود'), findsOneWidget);
    expect(find.text('مستقیم'), findsNWidgets(2));
    expect(find.text('از تونل'), findsOneWidget);

    // Where a site goes, and which rule said so.
    await tester.enterText(find.byKey(const ValueKey('try')), 'https://www.digikala.ir/home');
    await tapIn(tester, find.text('بیازما'));
    expect(find.text('مستقیم، با قانون ۲ (سایت‌های ایران)'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('try')), 'example.com');
    await tapIn(tester, find.text('بیازما'));
    expect(find.text('از تونل، با «هر چیز دیگر»'), findsOneWidget);

    // Everything else, directly.
    await tester.tap(find.text('هر چیز دیگر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مستقیم').last);
    await tester.pumpAndSettle();
    expect((control.settings['routing'] as Map)['default'], 'direct');
    expect(state.otherwise, RuleAction.direct);
  });

  testWidgets('a rule is added, changed and taken away, in the simple routing', (tester) async {
    phone(tester);
    final (control, state) = await start(tester, before: (c) {
      c.call('profiles.import', {'link': 'novra://home'});
      c.call('warp.register');
    });
    await openRouting(tester);
    await tester.tap(find.text('افزودن قانون'));
    await tester.pumpAndSettle();
    expect(find.text('قانون تازه'), findsOneWidget);

    // A site, written as people paste them; one that is no site is refused.
    await tester.enterText(find.byKey(const ValueKey('sites')), 'not a site');
    await tapIn(tester, find.text('افزودن'));
    expect(find.text('نام سایت را درست بنویسید، مثل example.com.'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('sites')), 'https://Telegram.org/a  *.t.me');
    await tapIn(tester, find.text('از سروری دیگر'));
    await tapIn(tester, find.text('افزودن'));
    final rules = (control.settings['routing'] as Map)['rules'] as List;
    expect(rules.last, {
      'domain_suffix': ['telegram.org', 't.me'],
      'action': 'tunnel',
      'outbound': 'home',
    });
    expect(find.text('telegram.org'), findsOneWidget);
    expect(find.text('و ۱ سایت دیگر'), findsOneWidget);
    expect(find.text('از home'), findsOneWidget);

    // Changed into a ready list, blocked.
    await tester.tap(find.text('telegram.org'));
    await tester.pumpAndSettle();
    expect(find.text('ویرایش قانون'), findsOneWidget);
    await tester.tap(find.text('فهرست آماده'));
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('ذخیره'));
    expect(find.text('یکی را انتخاب کنید.'), findsOneWidget);
    await tapIn(tester, find.text('Telegram'));
    await tapIn(tester, find.text('مسدود'));
    await tapIn(tester, find.text('ذخیره'));
    expect(((control.settings['routing'] as Map)['rules'] as List).last, {
      'domain': ['geosite:telegram'],
      'action': 'block',
    });
    expect(find.text('Telegram'), findsOneWidget);

    // A country, chosen by name.
    await tester.tap(find.text('افزودن قانون'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('یک کشور'));
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('کشور'));
    await tester.tap(find.text('چین'));
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('افزودن'));
    expect(find.text('سایت‌های چین'), findsOneWidget);
    expect(state.rules.last.values, ['cn']);
    expect(state.rules.last.action, RuleAction.direct);

    // Taken away.
    await tapIn(tester, find.text('Telegram'));
    await tapIn(tester, find.text('حذف'));
    expect(find.text('Telegram'), findsNothing);
    expect(state.rules.map((r) => r.kind), [RuleKind.country]);
  });

  testWidgets('the routing is written as JSON, checked by the engine before it is kept, and brought from Xray', (tester) async {
    phone(tester);
    final (control, state) = await start(tester, before: (c) {
      c.profiles.add({
        'id': 'office',
        'name': 'Office',
        'chains': ['fake-o > direct'],
      });
    });
    await state.setRules([const RouteRule(kind: RuleKind.home, action: RuleAction.direct)]);
    await openRouting(tester);
    await tester.tap(find.text('پیشرفته (JSON)'));
    await tester.pumpAndSettle();
    expect(find.text('درست است: ۱ قانون'), findsOneWidget);
    final editor = find.byKey(const ValueKey('json'));
    expect(tester.widget<TextField>(editor).controller!.text, contains('"private"'));

    // Not JSON: said as it is typed, and it cannot be saved.
    await tester.enterText(editor, '{"rules": [');
    await tester.pumpAndSettle();
    expect(find.textContaining('درست نیست'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'ذخیره')).onPressed, isNull);

    // JSON the engine cannot use: it says why, and nothing is kept.
    await tester.enterText(editor, '{"rules": [{"nonsense": true}]}');
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('ذخیره'));
    expect(find.textContaining('unknown field "nonsense"'), findsOneWidget);
    expect(state.rules.single.kind, RuleKind.home);

    // Leaving it unsaved is asked about.
    await tester.tap(find.text('ساده'));
    await tester.pumpAndSettle();
    expect(find.text('تغییرهای ذخیره‌نشده کنار گذاشته شوند؟'), findsOneWidget);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();

    // Good JSON is kept, and the simple routing shows it; a rule it cannot
    // show is kept whole and said to be edited as JSON.
    await tester.enterText(editor, '{"rules": [{"domain": ["keyword:shop"], "action": "direct"}, {"list": ["private"], "action": "direct"}], "default": "tunnel"}');
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('ذخیره'));
    expect(find.text('ذخیره شد'), findsOneWidget);
    expect(state.rules.map((r) => r.kind), [RuleKind.advanced, RuleKind.home]);
    await tester.tap(find.text('ساده'));
    await tester.pumpAndSettle();
    expect(find.text('قانون پیشرفته'), findsOneWidget);
    await tester.tap(find.text('قانون پیشرفته'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('json')), findsOneWidget);

    // An Xray routing: its tunnel outbounds sent through profiles, its
    // rules brought into the editor, kept only when saved.
    await tapIn(tester, find.text('وارد کردن از v2rayNG یا Xray'));
    await tester.enterText(find.byType(TextField), '{"routing": ');
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('وارد کن'));
    expect(find.textContaining('این پیکربندی Xray نیست'), findsOneWidget);
    const xray = '''{"outbounds": [{"tag": "proxy", "protocol": "vless"}, {"tag": "direct", "protocol": "freedom"},
      {"tag": "block", "protocol": "blackhole"}],
      "routing": {"rules": [{"inboundTag": ["api"], "outboundTag": "api"},
        {"domain": ["geosite:cn"], "outboundTag": "direct"}, {"domain": ["domain:work.example"], "outboundTag": "office"}]}}''';
    await tester.enterText(find.byType(TextField), xray);
    await tester.pumpAndSettle();
    expect(find.text('آنچه به «proxy» می‌رود'), findsOneWidget);
    expect(find.text('آنچه به «direct» می‌رود'), findsNothing);
    await tapIn(tester, find.text('وارد کن'));
    expect(find.textContaining('rule 1 is left out'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    expect(control.xrayAsked!.containsKey('apply'), isFalse);
    expect(find.text('۴ قانون وارد شد. برای نگه داشتن، ذخیره کنید.'), findsOneWidget);
    expect(tester.widget<TextField>(editor).controller!.text, contains('geosite:category-ads-all'));
    expect(state.rules.length, 2);
    await tapIn(tester, find.text('ذخیره'));
    expect(state.rules.length, 4);
    expect((control.settings['routing'] as Map)['domain_strategy'], 'ip_if_non_match');
  });

  testWidgets('the experiment of several connections is set, and left out when it is off', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
    await tester.tap(find.text('پیشرفته'));
    await tester.pumpAndSettle();
    expect(find.text('چند اتصال برای WARP با HTTP/2'), findsOneWidget);
    expect(state.masqueConnections, 1);
    await tester.ensureVisible(find.text('۳'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('۳'));
    await tester.pumpAndSettle();
    expect(control.settings['experimental'], {'masque_connections': 3});
    expect(state.masqueConnections, 3);
    await tester.tap(find.text('۱'));
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('experimental'), isFalse);
    expect(state.masqueConnections, 1);
  });

  testWidgets('the ways to a Novra server are set, and the engine\'s defaults left out', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    expect(find.text('آماده'), findsOneWidget);
    await tester.tap(find.text('راه‌ها به سرور نورا'));
    await tester.pumpAndSettle();
    expect(state.waysMode, 'standby');
    expect(state.waysMost, 2);
    expect(find.textContaining('همان لحظه جایش را می‌گیرد'), findsOneWidget);
    await tester.tap(find.text('تقسیم'));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'mode': 'split'});
    expect(find.textContaining('هم‌زمان روی چند راه می‌رود'), findsOneWidget);
    final most = find.descendant(of: find.byType(SegmentedButton<int>).first, matching: find.text('۳'));
    await tester.tap(most);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'mode': 'split', 'most': 3});
    expect(state.waysMost, 3);
    await tester.tap(find.text('یکی'));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'mode': 'one'});
    expect(find.text('چند راه هم‌زمان'), findsNothing);
    await tester.tap(find.text('آماده'));
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('ways'), isFalse);
    expect(state.waysMode, 'standby');
  });

  testWidgets('the connections to the server and their renewal are set, the others kept', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها به سرور نورا'));
    await tester.pumpAndSettle();
    expect(state.waysLanes, 2);
    expect(state.waysRenew, isTrue);
    final lanes = find.byType(SegmentedButton<int>).last;
    await tester.ensureVisible(lanes);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: lanes, matching: find.text('۳')));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'lanes': 3});
    final renew = find.widgetWithText(SwitchListTile, 'تازه کردن اتصال‌ها');
    await tester.ensureVisible(renew);
    await tester.pumpAndSettle();
    await tester.tap(renew);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'lanes': 3, 'renew': 'off'});
    expect(state.waysRenew, isFalse);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تقسیم'));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'mode': 'split', 'lanes': 3, 'renew': 'off'});
    await tester.tap(find.text('آماده'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(lanes);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: lanes, matching: find.text('۲')));
    await tester.ensureVisible(renew);
    await tester.pumpAndSettle();
    await tester.tap(renew);
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('ways'), isFalse);
  });

  testWidgets('WebRTC with the phone\'s browser is turned off and on again, the others kept', (tester) async {
    // As tall as the page of the ways, for each of its keys to be there to tap.
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.reset);
    // It is the Android app's.
    final was = onDesktop;
    onDesktop = false;
    addTearDown(() => onDesktop = was);
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها به سرور نورا'));
    await tester.pumpAndSettle();
    expect(state.waysBrowser, isTrue);
    final browser = find.widgetWithText(SwitchListTile, 'WebRTC با مرورگر گوشی');
    await tester.scrollUntilVisible(browser, 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(browser);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'browser': 'off'});
    expect(state.waysBrowser, isFalse);
    final renew = find.widgetWithText(SwitchListTile, 'تازه کردن اتصال‌ها');
    await tester.tap(renew);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'renew': 'off', 'browser': 'off'});
    await tester.tap(browser);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'renew': 'off'});
    expect(state.waysBrowser, isTrue);
    // Checking the other ways now and then: on at first.
    expect(state.waysCheck, isTrue);
    final check = find.widgetWithText(SwitchListTile, 'هر از گاهی راه‌های دیگر را امتحان کن');
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'renew': 'off', 'check': 'off'});
    expect(state.waysCheck, isFalse);
  });

  testWidgets('learning each network\'s limit is on at first, and what the user chose is said', (tester) async {
    // As tall as the page of the ways, for each of its keys to be there to tap.
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.reset);
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها به سرور نورا'));
    await tester.pumpAndSettle();
    expect(state.waysLearn, isTrue);
    final learn = find.widgetWithText(SwitchListTile, 'یاد گرفتن حد هر شبکه');
    await tester.scrollUntilVisible(learn, 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(learn).value, isTrue);
    await tester.tap(learn);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'learn': 'off'});
    expect(state.waysLearn, isFalse);
    await tester.tap(find.widgetWithText(SwitchListTile, 'تازه کردن اتصال‌ها'));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'renew': 'off', 'learn': 'off'});
    await tester.tap(learn);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'renew': 'off', 'learn': 'auto'});
    expect(state.waysLearn, isTrue);
  });

  testWidgets('where the owner of the server has it off the key shows it, until the user sets it', (tester) async {
    // As tall as the page of the ways, for each of its keys to be there to tap.
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.reset);
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها به سرور نورا'));
    await tester.pumpAndSettle();
    final learn = find.widgetWithText(SwitchListTile, 'یاد گرفتن حد هر شبکه');
    await tester.scrollUntilVisible(learn, 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    control.setState('connected', chain: 'relay > cdn:whole > direct', learnOff: true);
    await tester.pumpAndSettle();
    expect(state.waysLearn, isFalse);
    expect(tester.widget<SwitchListTile>(learn).value, isFalse);
    // What else is set there does not say it is the user's word.
    await tester.tap(find.widgetWithText(SwitchListTile, 'تازه کردن اتصال‌ها'));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'renew': 'off'});
    await tester.tap(learn);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'renew': 'off', 'learn': 'auto'});
    expect(tester.widget<SwitchListTile>(learn).value, isTrue);
    control.setState('connected', chain: 'relay > cdn:whole > direct');
    await tester.pumpAndSettle();
    expect(state.waysLearn, isTrue);
  });

  testWidgets('the home page says that the phone took the VPN, and opens its settings, until the next connection', (tester) async {
    final (control, state) = await start(tester);
    const other = 'یک VPN دیگر جای نورا را گرفت. آن را ببند و دوباره وصل شو.';
    const off = 'VPN نورا در گوشی خاموش شد.';
    void says(String? text) {
      expect(find.text(other), text == other ? findsOneWidget : findsNothing);
      expect(find.text(off), text == off ? findsOneWidget : findsNothing);
      expect(find.text('تنظیمات VPN گوشی'), text == null ? findsNothing : findsOneWidget);
    }

    control.setState('connected', chain: 'relay > cdn:whole > direct');
    await tester.pumpAndSettle();
    says(null);
    // Disconnected by the user, with the app's button: nothing is said.
    control.setState('idle');
    await tester.pumpAndSettle();
    says(null);
    // Taken by the phone; and another VPN is up a moment later.
    control.emit({'taken': 'off'});
    await tester.pumpAndSettle();
    says(off);
    control.emit({'taken': 'other'});
    await tester.pumpAndSettle();
    says(other);
    await tester.tap(find.text('تنظیمات VPN گوشی'));
    await tester.pumpAndSettle();
    expect(control.vpnSettingsOpened, isTrue);
    // It is still so while the engine is asked again.
    await state.refresh();
    await tester.pumpAndSettle();
    says(other);
    // Connecting again, it is over, and does not come back.
    control.emit({'taken': ''});
    control.setState('connecting');
    await tester.pump();
    says(null);
    control.setState('idle');
    await tester.pumpAndSettle();
    says(null);
  });

  testWidgets('taken with no screen open, it is said once the app is opened, and is looked at again as it is come back to', (tester) async {
    final (control, state) = await start(tester, before: (control) => control.taken = 'off');
    expect(find.text('VPN نورا در گوشی خاموش شد.'), findsOneWidget);
    control.taken = 'other';
    state.shown(true);
    await tester.pumpAndSettle();
    expect(find.text('یک VPN دیگر جای نورا را گرفت. آن را ببند و دوباره وصل شو.'), findsOneWidget);
  });

  testWidgets('connection reports are on at first, and turned off and on again', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    expect(state.sendsReports, isTrue);
    await tester.scrollUntilVisible(find.text('ارسال گزارش اتصال'), 300);
    final on = find.descendant(of: find.widgetWithText(GroupTile, 'ارسال گزارش اتصال'), matching: find.byType(Switch));
    await tester.ensureVisible(on);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(on).value, isTrue);
    await tester.tap(on);
    await tester.pumpAndSettle();
    expect(control.settings['no_report'], isTrue);
    expect(tester.widget<Switch>(on).value, isFalse);
    await tester.tap(find.text('ارسال گزارش اتصال'));
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('no_report'), isFalse);
    expect(state.sendsReports, isTrue);
  });

  testWidgets('the DNS tunnel\'s resolvers and record type are set, and the engine\'s defaults left out', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
    await tester.tap(find.text('پیشرفته'));
    await tester.pumpAndSettle();
    expect(find.text('ریزالورهای خود پروفایل‌ها · خودکار'), findsOneWidget);
    await tester.tap(find.text('ریزالورها و نوع رکورد'));
    await tester.pumpAndSettle();
    expect(find.byType(DnsScreen), findsOneWidget);
    expect(find.text('هیچ؛ ریزالورهای خود هر پروفایل به کار می‌روند.'), findsOneWidget);
    expect(find.text('به‌جای آن‌ها'), findsNothing);

    // Two at once, and one of them again, which is not added twice.
    await tester.tap(find.text('افزودن ریزالور'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '8.8.8.8  tls://1.1.1.1');
    await tester.tap(find.widgetWithText(FilledButton, 'افزودن'));
    await tester.pumpAndSettle();
    expect(control.settings['dns_tunnel'], {
      'resolvers': ['8.8.8.8', 'tls://1.1.1.1'],
    });
    await tester.tap(find.text('افزودن ریزالور'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '8.8.8.8');
    await tester.tap(find.widgetWithText(FilledButton, 'افزودن'));
    await tester.pumpAndSettle();
    expect(state.dnsResolvers, ['8.8.8.8', 'tls://1.1.1.1']);

    await tester.tap(find.text('به‌جای آن‌ها'));
    await tester.pumpAndSettle();
    expect((control.settings['dns_tunnel'] as Map)['mode'], 'replace');
    expect(find.text('فقط از ریزالورهای شما پرسیده می‌شود، و از آن‌هایی که جست‌وجو پیدا می‌کند.'), findsOneWidget);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect((control.settings['dns_tunnel'] as Map)['record'], 'a');
    expect(find.textContaining('یک‌پنجم جای TXT'), findsOneWidget);
    await tester.tap(find.text('خودکار'));
    await tester.pumpAndSettle();
    expect((control.settings['dns_tunnel'] as Map).containsKey('record'), isFalse);

    // With none of the user's own, nothing is said: replacing goes too.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('حذف').first);
      await tester.pumpAndSettle();
    }
    expect(control.settings.containsKey('dns_tunnel'), isFalse);
    expect(state.dnsMode, 'add');
  });

  testWidgets('a resolver\'s service is named, and one banned says for how long it is left alone', (tester) async {
    final (control, _) = await start(tester);
    control.resolverChanges['192.0.2.54:53'] = {
      'service': 'google',
      'banned': true,
      'banned_until': DateTime.now().add(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000,
    };
    control.resolverChanges['192.0.2.53:53'] = {'service': 'local'};
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
    await tester.tap(find.text('پیشرفته'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ریزالورها و نوع رکورد'));
    await tester.pumpAndSettle();
    control.setState('connected', chain: 'relay > noise-kcp > dns > dns');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    final screen = find.descendant(of: find.byType(DnsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('192.0.2.54:53'), 100, scrollable: screen);
    expect(find.textContaining('سرویس: Google'), findsOneWidget);
    expect(find.textContaining('سرویس: خود شبکه'), findsOneWidget);
    expect(find.textContaining('ظاهراً مسدود کرده. ۵ دقیقه از آن نمی‌پرسیم'), findsOneWidget);
    // Banned is said in place of set aside.
    expect(find.textContaining('جواب نمی‌دهد؛ مدتی کنار گذاشته شده'), findsNothing);
  });

  testWidgets('the profile\'s server, asked itself, stands ahead of the resolvers, with nothing to turn off', (tester) async {
    final (control, _) = await start(tester);
    control.itself = {'over': 'udp', 'rtt_ms': 140, 'share': 0.97, 'alive': true, 'sent': 970, 'answered': 960};
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
    await tester.tap(find.text('پیشرفته'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ریزالورها و نوع رکورد'));
    await tester.pumpAndSettle();
    control.setState('connected', chain: 'relay > noise-kcp > dns > dns');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    final screen = find.descendant(of: find.byType(DnsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('192.0.2.54:53'), 100, scrollable: screen);
    final row = find.widgetWithText(ListTile, 'خود سرور');
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.byType(Switch)), findsNothing);
    expect(find.text('UDP\u200F · ۱۴۰ میلی‌ثانیه · ۹۷٪ از درخواست‌ها'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNWidgets(2));
    expect(tester.getTopLeft(row).dy, lessThan(tester.getTopLeft(find.text('192.0.2.53:53')).dy));

    control.itself = {'over': 'udp', 'share': 0.1, 'alive': false, 'sent': 32};
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.descendant(of: row, matching: find.text('روی این شبکه جواب نمی‌دهد؛ گاهی دوباره پرسیده می‌شود')), findsOneWidget);
  });

  testWidgets('how each resolver fares is shown while connected, and one is left out and let back in', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
    await tester.tap(find.text('پیشرفته'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ریزالورها و نوع رکورد'));
    await tester.pumpAndSettle();
    final screen = find.descendant(of: find.byType(DnsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('وضعیت ریزالورها'), 100, scrollable: screen);
    expect(find.textContaining('وصل کنید تا وضعیت هر ریزالور'), findsOneWidget);

    control.setState('connected', chain: 'relay > noise-kcp > dns > dns');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('192.0.2.54:53'), 100, scrollable: screen);
    expect(find.text('192.0.2.53:53'), findsOneWidget);
    // The record type is followed by a right-to-left mark, which keeps it
    // first in a line read right to left.
    expect(find.text('TXT\u200F · ۱۲ میلی‌ثانیه · ۲٪ بی‌جواب · ۸۰٪ از درخواست‌ها'), findsOneWidget);
    expect(find.textContaining('جواب نمی‌دهد؛ مدتی کنار گذاشته شده'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(SwitchListTile, '192.0.2.54:53'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.widgetWithText(SwitchListTile, '192.0.2.54:53'), matching: find.byType(Switch)));
    await tester.pumpAndSettle();
    expect((control.settings['dns_tunnel'] as Map)['off'], ['192.0.2.54:53']);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    // The resolver left out is listed above now, which moves the health
    // down.
    await tester.scrollUntilVisible(find.widgetWithText(SwitchListTile, '192.0.2.54:53'), 100, scrollable: screen);
    expect(find.descendant(of: find.widgetWithText(SwitchListTile, '192.0.2.54:53'), matching: find.text('کنار گذاشته‌شده')), findsOneWidget);
    // The last one in use stays.
    await tester.ensureVisible(find.widgetWithText(SwitchListTile, '192.0.2.53:53'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.widgetWithText(SwitchListTile, '192.0.2.53:53'), matching: find.byType(Switch)));
    await tester.pumpAndSettle();
    expect(find.text('دست‌کم یک ریزالور باید به کار بماند.'), findsOneWidget);
    expect((control.settings['dns_tunnel'] as Map)['off'], ['192.0.2.54:53']);
    // Let back in, from the list of those left out.
    await tester.scrollUntilVisible(find.byTooltip('دوباره به کار ببر'), -100, scrollable: screen);
    await tester.tap(find.byTooltip('دوباره به کار ببر'));
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('dns_tunnel'), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the app speaks the phone\'s language if it can, and English if it cannot', (tester) async {
    await start(tester, phone: const Locale('en', 'GB'));
    expect(find.text('Not connected'), findsOneWidget);
    await start(tester, phone: const Locale('sv', 'SE'));
    await tester.pumpAndSettle();
    expect(find.text('Not connected'), findsOneWidget);
    for (final (phone, idle, direction) in [
      (const Locale('fa', 'IR'), 'وصل نیست', TextDirection.rtl),
      (const Locale('zh', 'CN'), '未连接', TextDirection.ltr),
      (const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW'), '未连接', TextDirection.ltr),
      (const Locale('ru', 'RU'), 'Не подключено', TextDirection.ltr),
      (const Locale('tr', 'TR'), 'Bağlı değil', TextDirection.ltr),
      (const Locale('ckb', 'IQ'), 'پەیوەست نییە', TextDirection.rtl),
      (const Locale('ar', 'EG'), 'غير متصل', TextDirection.rtl),
    ]) {
      await start(tester, phone: phone);
      await tester.pumpAndSettle();
      expect(find.text(idle), findsOneWidget, reason: '$phone');
      expect(Directionality.of(tester.element(find.text(idle))), direction, reason: '$phone');
    }
    // Chinese and Russian are drawn in the system's typeface, the rest in
    // the app's.
    expect(Theme.of(tester.element(find.text('غير متصل'))).textTheme.bodyMedium?.fontFamily, 'Vazirmatn');
    // Flutter has no words of its own for Sorani: it is given Persian
    // ones, and the Persian direction.
    await start(tester, phone: const Locale('ckb', 'IQ'));
    await tester.pumpAndSettle();
    final sorani = tester.element(find.text('پەیوەست نییە'));
    expect(MaterialLocalizations.of(sorani).copyButtonLabel, 'کپی کردن');
    expect(Theme.of(sorani).textTheme.bodyMedium?.fontFamily, 'Vazirmatn');
    await start(tester, phone: const Locale('ru', 'RU'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('Не подключено'))).textTheme.bodyMedium?.fontFamily, isNot('Vazirmatn'));
    // What the user chose stands, whatever the phone speaks.
    final (_, _) = await start(tester, phone: const Locale('fa', 'IR'), before: (c) => c.prefs['language'] = 'en');
    await tester.pumpAndSettle();
    expect(find.text('Not connected'), findsOneWidget);
  });

  testWidgets('opened with a link, the app offers to add it', (tester) async {
    final (_, state) = await start(tester, before: (c) => c.opened = 'novra://shared');
    expect(find.text('novra://shared'), findsOneWidget);
    await tester.tap(find.text('افزودن'));
    await tester.pumpAndSettle();
    expect(state.profiles.single.id, 'shared');
    expect(state.chosen, 'shared');
  });

  testWidgets('the home screen says when the ways do not hold on this network', (tester) async {
    phone(tester);
    final (control, _) = await start(tester);
    control.setState('connected', chain: 'relay > cdn:whole > direct');
    await tester.pump();
    expect(find.byKey(const ValueKey('steadiness')), findsNothing);
    expect(find.text('وصل است'), findsOneWidget);
    // Nothing comes through: not said to be connected meanwhile.
    control.setState('connected', chain: 'relay > cdn:whole > direct', stalled: true);
    await tester.pump();
    expect(find.text('وصل است'), findsNothing);
    expect(find.text('داده رد نمی‌شود'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    control.setState('connected', chain: 'relay > cdn:whole > direct', steadiness: 'moved');
    await tester.pump();
    expect(find.textContaining('راه دیگری اتصال را نگه داشته است'), findsOneWidget);
    control.setState('connected', chain: 'relay > reality:whole > direct', steadiness: 'unsteady');
    await tester.pump();
    expect(find.textContaining('راه‌های این سرور روی این شبکه نمی‌مانند'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('steadiness')), matching: find.text('گزارش')));
    await tester.pumpAndSettle();
    expect(find.byType(LogScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    // Not connected: nothing said of the ways.
    control.setState('reconnecting', steadiness: 'unsteady');
    await tester.pump();
    expect(find.byKey(const ValueKey('steadiness')), findsNothing);
  });

  testWidgets('the home screen says that nobody answers on the network, while it connects', (tester) async {
    phone(tester);
    final (control, _) = await start(tester);
    const outside = 'اینترنت داخلی کار می‌کند ولی راه خارج بسته است. نورا باز هم امتحان می‌کند.';
    const nobody = 'هیچ جوابی از شبکه نمی‌آید. نورا باز هم امتحان می‌کند.';
    control.setState('connecting');
    await tester.pump();
    expect(find.byKey(const ValueKey('silent')), findsNothing);
    control.setState('connecting', silent: 'all');
    await tester.pump();
    expect(find.text('در حال وصل شدن'), findsOneWidget);
    expect(find.text(nobody), findsOneWidget);
    control.setState('reconnecting', silent: 'outside');
    await tester.pump();
    expect(find.text(outside), findsOneWidget);
    expect(find.text(nobody), findsNothing);
    control.setState('connected', chain: 'relay > quic:stun > direct');
    await tester.pump();
    expect(find.byKey(const ValueKey('silent')), findsNothing);
  });

  testWidgets('the log shows what the engine said and can be copied', (tester) async {
    final (control, _) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('گزارش'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('گزارش'));
    await tester.pumpAndSettle();
    expect(find.textContaining('هنوز چیزی نیست'), findsOneWidget);
    control.emit({
      'log': {'time': '2026-12-07T19:12:11Z', 'level': 'WARN', 'msg': 'the connection was lost', 'err': 'timeout'},
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('the connection was lost  err=timeout'), findsOneWidget);
    expect(find.textContaining('WARN  the connection was lost'), findsOneWidget);
    expect(find.byTooltip('کپی همه'), findsOneWidget);
    expect(find.byTooltip('پاک کردن گزارش'), findsOneWidget);

    // How much the engine logs: as in v2rayNG, from Debug to None.
    expect(find.text('Info'), findsOneWidget);
    await tester.tap(find.text('Info'));
    await tester.pumpAndSettle();
    expect(find.text('سطح لاگ'), findsOneWidget);
    expect(find.text('همه‌چیز، برای پیدا کردن علت'), findsOneWidget);
    await tester.tap(find.text('Debug'));
    await tester.pumpAndSettle();
    expect(control.settings['log'], {'level': 'debug'});
    expect(find.text('Debug'), findsOneWidget);
    control.emit({
      'log': {'time': '2026-12-07T19:12:12Z', 'level': 'DEBUG', 'msg': 'a way could not be measured'},
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('DEBUG  a way could not be measured'), findsOneWidget);
    // Copied, the log says first which app and engine, and how much.
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(find.byKey(const ValueKey('copy-log')));
    await tester.pumpAndSettle();
    final head = copied.single.split('\n').first;
    expect(head, startsWith('Novra app '));
    expect(head, contains(', engine novra test, Linux 4.14.190, log level debug, '));
    expect(head, endsWith('2026-12-07, times in UTC'));
    // Or saved in a file, plain text that says the same.
    await tester.pump(const Duration(seconds: 5)); // what was said of the copy is gone
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-log')));
    await tester.pumpAndSettle();
    expect(find.text('گزارش ذخیره شد'), findsOneWidget);
    expect(control.saved.keys.single, matches(RegExp(r'^novra-log-\d{4}-\d\d-\d\d-\d{4}\.txt$')));
    expect(control.saved.values.single, copied.single);
    expect(control.savedType, 'text/plain');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    control.saveError = 'no room is left';
    await tester.tap(find.byKey(const ValueKey('save-log')));
    await tester.pumpAndSettle();
    expect(find.text('no room is left'), findsOneWidget);
    // Cleared, it is empty, and what comes after shows.
    await tester.tap(find.byKey(const ValueKey('clear-log')));
    await tester.pumpAndSettle();
    expect(find.textContaining('DEBUG  a way could not be measured'), findsNothing);
    expect(find.textContaining('هنوز چیزی نیست'), findsOneWidget);
    control.emit({
      'log': {'time': '2026-12-07T19:12:13Z', 'level': 'INFO', 'msg': 'after the clearing'},
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('after the clearing'), findsOneWidget);
    // Back to the default: the setting goes.
    await tester.tap(find.text('Debug'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Info'));
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('log'), isFalse);
  });

  testWidgets('by night and on a small screen nothing overflows', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final (control, _) = await start(tester, before: (c) => c.call('warp.register'));
    expect(Theme.of(tester.element(find.text('وصل نیست'))).brightness, Brightness.dark);
    await tester.tap(find.text('وصل شو'));
    await tester.pumpAndSettle();
    control.setState('failed', error: 'a very long reason ' * 12);
    await tester.pump();
    for (final place in ['سرورها', 'تنظیمات', 'خانه']) {
      await tester.tap(find.text(place).last);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);

    // The QR code, and the apps to choose from.
    await tester.tap(find.text('سرورها').last);
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(GroupTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نمایش کد QR'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('qr')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تنظیمات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسیریابی'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('افزودن قانون'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapIn(tester, find.text('انصراف'));
    await tester.tap(find.text('پیشرفته (JSON)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('ساده'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('برنامه‌هایی که از Novra استفاده می‌کنند'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('همه به‌جز برنامه‌های انتخاب‌شده'));
    await tester.pumpAndSettle();
    expect(find.text('Telegram'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('in every language the ring, the servers and the routing fit a small phone', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final language in S.languageNames.keys) {
      final (control, state) = await start(tester, phone: Locale(language), before: (c) {
        c.call('warp.register');
        c.settings['routing'] = {
          'rules': [
            {'domain_suffix': ['a-rather-long-site-name.example.com', 'another.example.org'], 'outbound': 'warp'},
            {'list': ['ir'], 'action': 'direct'},
            {'domain': ['geosite:category-porn'], 'action': 'block'},
            {'domain': ['keyword:shop'], 'action': 'direct'},
          ],
        };
      });
      await state.connect();
      control.setState('connected', chain: 'relay > tls > direct', account: {'name': 'a', 'up': 1, 'down': 2, 'quota': 50000000000, 'expires': '2030-01-01'});
      await tester.pump();
      expect(tester.takeException(), isNull, reason: '$language: home');
      final s = S.of(tester.element(find.byType(HomeScreen)));
      await tester.tap(find.text(s.servers).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$language: servers');
      await tester.tap(find.text(s.settings).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.routing));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$language: routing');
      await tester.scrollUntilVisible(find.text(s.addRule), 200,
          scrollable: find.descendant(of: find.byType(ReorderableListView), matching: find.byType(Scrollable)).first);
      await tapIn(tester, find.text(s.addRule));
      await tapIn(tester, find.text(s.actionName(RuleAction.server)));
      expect(tester.takeException(), isNull, reason: '$language: a rule');
      await tapIn(tester, find.text(s.cancel));
      await tester.tap(find.text(s.advancedJson));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$language: JSON');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a subscription\'s icon stands between the arrow and the name, its corners round, and the card is no higher for it', (tester) async {
    phone(tester);
    final (control, state) = await start(tester, phone: const Locale('en'));
    const url = 'https://panel.example/sub/token#pin=00';
    await state.importLink(url);
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    final arrow = find.byIcon(Icons.expand_more), icon = find.byType(Image), title = find.text('Novra'), line = find.text('ali');
    final head = find.ancestor(of: title, matching: find.byType(InkWell)).first;
    expect(control.iconAsked, state.icons.keys);
    expect(icon, findsOneWidget);
    expect(tester.getSize(icon), const Size(40, 40));
    final round = find.ancestor(of: icon, matching: find.byType(ClipRRect)).first;
    expect(tester.getSize(round), const Size(40, 40));
    expect(tester.widget<ClipRRect>(round).borderRadius, BorderRadius.circular(10));
    expect(tester.getRect(icon).left, greaterThan(tester.getRect(arrow).right));
    expect(tester.getRect(icon).right, lessThan(tester.getRect(title).left));
    final high = tester.getSize(head).height;
    expect(tester.getRect(icon).top, greaterThanOrEqualTo(tester.getRect(title).top));
    expect(tester.getRect(icon).bottom, lessThanOrEqualTo(tester.getRect(line).bottom));

    // From the right, where the words are.
    await state.setLanguage('fa');
    await tester.pumpAndSettle();
    expect(tester.getRect(icon).right, lessThan(tester.getRect(arrow).left));
    expect(tester.getRect(icon).left, greaterThan(tester.getRect(title).right));

    // The same again: it is asked for once.
    await state.refresh();
    control.emit({'profile': 'novra-c1-de'});
    await tester.pumpAndSettle();
    expect(control.iconAsked, hasLength(1));

    // One that the engine has not, one that is no picture, and none: the card
    // is as it was, and nothing is said of it.
    void now(String? name) {
      for (final p in control.profiles) {
        if (p['subscription'] case final Map page) name == null ? page.remove('icon') : page['icon'] = name;
      }
    }

    now('0' * 32);
    await state.refresh();
    await tester.pumpAndSettle();
    expect(control.iconAsked.last, '0' * 32);
    expect(state.icons, isEmpty);
    expect(tester.takeException(), isNull);
    expect(icon, findsNothing);
    control.icons['1' * 32] = 'bm8gcGljdHVyZQ==';
    now('1' * 32);
    await state.refresh();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    now(null);
    await state.refresh();
    await tester.pumpAndSettle();
    expect(icon, findsNothing);
    expect(state.icons, isEmpty);
    expect(tester.getSize(head).height, high);
  });

  testWidgets('a subscription is a card of its own: its name, the customer, what is left; its servers by name; its menu; automatic connection', (tester) async {
    phone(tester);
    final (control, state) = await start(tester, before: (c) => c.call('profiles.import', {'link': 'novra://home'}));
    const url = 'https://panel.example/sub/token#pin=00';
    await state.importLink(url);
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    // The servers added here, and the subscription's under its name and
    // the customer's, each server by its name alone: no address.
    expect(find.text('افزوده‌شده در اینجا'), findsOneWidget);
    expect(find.text('Novra'), findsOneWidget);
    expect(find.text('ali'), findsOneWidget);
    expect(find.textContaining('باقی مانده'), findsOneWidget);
    expect(find.text('Frankfurt'), findsOneWidget);
    expect(find.text('Stockholm'), findsOneWidget);
    expect(find.textContaining('example.com'), findsNothing);
    expect(find.byIcon(Icons.info_outline), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);

    // Pinged: how long each took, and the one that did not answer, which is not offered for
    // deletion, as it is the subscription's; nor from the menu.
    control.pingAnswers['novra-c1-de'] = {'id': 'novra-c1-de', 'reason': 'timeout'};
    await tester.tap(find.byTooltip('پینگ همهٔ سرورها'));
    await tester.pumpAndSettle();
    expect(find.text('120 ms'), findsNWidgets(2));
    expect(find.text('بی‌پاسخ'), findsOneWidget);
    expect(find.textContaining('به‌موقع پاسخ ندادند'), findsNothing);
    PopupMenuItem<String> menuItem() => tester.widget(find.ancestor(of: find.text('حذف سرورهای بی‌پاسخ'), matching: find.byType(PopupMenuItem<String>)));
    await tester.tap(find.byTooltip('بیشتر'));
    await tester.pumpAndSettle();
    expect(menuItem().enabled, isFalse);
    await tester.tapAt(const Offset(300, 700));
    await tester.pumpAndSettle();

    // One added here is: that one alone, though neither answers.
    control.pingAnswers['home'] = {'id': 'home', 'reason': 'timeout'};
    await tester.tap(find.byTooltip('پینگ همهٔ سرورها'));
    await tester.pumpAndSettle();
    expect(find.text('بی‌پاسخ'), findsNWidgets(2));
    expect(find.text('۱ سرور به‌موقع پاسخ ندادند. حذف شوند؟'), findsOneWidget);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('بیشتر'));
    await tester.pumpAndSettle();
    expect(menuItem().enabled, isTrue);
    await tester.tapAt(const Offset(300, 700));
    await tester.pumpAndSettle();

    // A tap on the head folds it away and opens it again.
    await tester.tap(find.text('Novra'));
    await tester.pumpAndSettle();
    expect(find.text('Frankfurt'), findsNothing);
    await tester.tap(find.text('Novra'));
    await tester.pumpAndSettle();

    // Held, a server's menu; held, the subscription's.
    await tester.longPress(find.text('Stockholm'));
    await tester.pumpAndSettle();
    expect(find.text('نمایش کد QR'), findsOneWidget);
    expect(find.text('اتصال خودکار'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Automatic connection: every server of the card, each of its ways
    // on its own; the soonest, over its soonest way.
    control.pingAnswers
      ..['novra-c1-de'] = {'id': 'novra-c1-de', 'ms': 210, 'way': 0}
      ..['novra-c1-se'] = {'id': 'novra-c1-se', 'ms': 80, 'way': 1};
    await tester.longPress(find.text('Novra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اتصال خودکار'));
    await tester.pumpAndSettle();
    expect(control.pingAsked?['ids'], ['novra-c1-de', 'novra-c1-se']);
    expect(control.pingAsked?['ways'], isTrue);
    expect(control.calls, contains('connect novra-c1-se way 1'));
    expect(state.chosen, 'novra-c1-se');
    expect(find.textContaining('بهترین، Stockholm بود'), findsOneWidget);
    // None answering: nothing changes.
    control.pingAnswers
      ..['novra-c1-de'] = {'id': 'novra-c1-de', 'reason': 'timeout'}
      ..['novra-c1-se'] = {'id': 'novra-c1-se', 'reason': 'timeout'};
    control.calls.clear();
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).clearSnackBars();
    await tester.longPress(find.text('Novra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اتصال خودکار'));
    await tester.pumpAndSettle();
    expect(control.calls.where((c) => c.startsWith('connect')), isEmpty);
    expect(find.text('هیچ سروری از این اشتراک پاسخ نداد.'), findsOneWidget);
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).clearSnackBars();
    await tester.pumpAndSettle();

    // Its settings: a name of the user's, every 12 hours.
    await tester.longPress(find.text('Novra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تنظیمات اشتراک'));
    await tester.pumpAndSettle();
    expect(find.text('طبق ارائه‌دهنده (هر ۶ ساعت)'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'نام'), 'Mine');
    await tester.tap(find.text('هر ۱۲ ساعت'));
    await tester.pumpAndSettle();
    final screen = find.descendant(of: find.byType(SubScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('ذخیره'), 300, scrollable: screen);
    await tester.ensureVisible(find.text('ذخیره'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(control.subscriptionAsked, {'url': url, 'name': 'Mine', 'hours': 12});
    expect(find.text('Mine'), findsOneWidget);

    // Deleted from its menu, with its servers.
    await tester.longPress(find.text('Mine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف اشتراک'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mine و ۲ سرور آن حذف شوند؟'), findsOneWidget);
    await tester.tap(find.text('حذف').last);
    await tester.pumpAndSettle();
    expect(state.profiles.map((p) => p.id), ['home']);
    expect(find.text('Mine'), findsNothing);
  });

  testWidgets('the page of the DNS opens, and takes one of the user\'s own', (tester) async {
    phone(tester);
    final (_, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('DNS'), 300);
    await tester.ensureVisible(find.text('DNS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DNS'));
    await tester.pumpAndSettle();
    expect(find.byType(TunnelDnsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The button is as wide as its word, with the one beside it on the screen.
    final save = find.widgetWithText(FilledButton, 'ذخیره');
    await tester.scrollUntilVisible(save, 200, scrollable: find.descendant(of: find.byType(TunnelDnsScreen), matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
    expect(tester.getSize(save).width, lessThan(180));
    expect(find.text('پیش‌فرض').hitTestable(), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'https://dns.example.test/dns-query');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(state.tunnelDns, ['https://dns.example.test/dns-query']);
    await tester.tap(find.text('پیش‌فرض'));
    await tester.pumpAndSettle();
    expect(state.tunnelDns, isEmpty);
  });

  testWidgets('the details say where the tunnel comes out; the settings share it, and name Novra on Telegram', (tester) async {
    phone(tester);
    final (control, state) = await start(tester, before: (c) => c.call('warp.register'));
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('اشتراک‌گذاری در این شبکه'), 300);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اشتراک‌گذاری در این شبکه'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(state.sharing, isTrue);
    expect(find.text('192.168.43.1'), findsOneWidget);
    expect(find.text('10808'), findsOneWidget);
    expect(find.text('10809'), findsOneWidget);
    expect(find.text(state.sharePassword), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('درباره و به‌روزرسانی'), 300);
    await tester.tap(find.text('درباره و به‌روزرسانی'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('گروه'), 300);
    expect(find.text('نورا در وب و تلگرام'), findsOneWidget);
    await tester.tap(find.text('سایت'));
    await tester.tap(find.text('کانال'));
    await tester.tap(find.text('گروه'));
    expect(control.openedUrls, ['https://novragate.com', 'https://t.me/NovraApp', 'https://t.me/NovraSupport']);
    expect(find.textContaining('نورا خودش سروری نمی‌دهد'), findsOneWidget);
  });

}

/// Lets a few frames go by, for a screen with something that moves for
/// as long as it waits.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }

}
