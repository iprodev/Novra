// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/control.dart';
import 'package:novra/models.dart';
import 'package:novra/platform.dart';
import 'package:novra/dns.dart';
import 'package:novra/route_view.dart';
import 'package:novra/settings.dart';
import 'package:novra/state.dart';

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

void main() {
  // The app as it is on a phone; test/desktop_test.dart has it on a computer.
  setUpAll(() => onDesktop = false);
  testWidgets('a new app is in Persian, right to left, and says how to begin', (tester) async {
    await start(tester);
    expect(Directionality.of(tester.element(find.text('وصل نیست'))), TextDirection.rtl);
    // Nothing to connect yet: the button says what it would do and waits.
    final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'وصل شو'));
    expect(button.onPressed, isNull);
    expect(find.text('هنوز پروفایلی نیست'), findsOneWidget);

    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('هنوز راهی نداری'), findsOneWidget);
    expect(find.text('چسباندن لینک'), findsOneWidget);
    expect(find.text('ساختن پروفایل WARP'), findsOneWidget);
  });

  testWidgets('a WARP profile is made after saying what that means', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ساختن پروفایل WARP'));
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
    expect(find.textContaining('به ترتیب امتحان می‌کند:\nWARP با MASQUE\nWARP با MASQUE (HTTP/2)\nWARP با WireGuard'), findsOneWidget);
  });

  testWidgets('connecting shows the way that is taken, and disconnecting ends it', (tester) async {
    final (control, state) = await start(tester, before: (c) => c.call('warp.register'));
    expect(state.chosen, 'warp');
    // The way the profile would take is drawn before anything runs on it.
    expect(tester.widget<RouteView>(find.byType(RouteView)).mode, RouteMode.planned);
    expect(tester.widget<RouteView>(find.byType(RouteView)).stops, ['اینترنت', 'WARP با WireGuard', 'همین شبکه', 'این گوشی']);

    await tester.tap(find.widgetWithText(FilledButton, 'وصل شو'));
    await tester.pumpAndSettle();
    expect(control.calls, contains('connect warp'));
    expect(find.text('وصل است'), findsOneWidget);
    expect(tester.widget<RouteView>(find.byType(RouteView)).mode, RouteMode.open);
    // Nothing carried yet; then what the engine carries shows, though the
    // engine says nothing of it by itself.
    expect(find.text('ارسال ۰ بایت'), findsOneWidget);
    control.carry(1536, 5 * 1024 * 1024);
    await tester.pump(AppState.countsEvery);
    await tester.pump();
    expect(find.text('ارسال ۱٫۵ کیلوبایت'), findsOneWidget);
    expect(find.text('دریافت ۵٫۰ مگابایت'), findsOneWidget);

    // The engine finds the tunnel gone and connects again by another way.
    control.setState('reconnecting', error: 'the connection did not answer');
    await tester.pump();
    expect(find.text('دوباره وصل می‌شود'), findsOneWidget);
    expect(find.text('the connection did not answer'), findsOneWidget);
    expect(tester.widget<RouteView>(find.byType(RouteView)).mode, RouteMode.progress);
    expect(find.widgetWithText(OutlinedButton, 'انصراف'), findsOneWidget);
    // What is drawn is the way being tried, not the profile's first.
    control.setState('reconnecting', error: 'the connection did not answer', trying: ['warp-masque > direct']);
    await tester.pump();
    expect(tester.widget<RouteView>(find.byType(RouteView)).stops[1], 'WARP با MASQUE');
    expect(find.textContaining('کنارش امتحان می‌شود'), findsNothing);
    control.setState('reconnecting',
        error: 'the connection did not answer', trying: ['warp-masque-h2 > direct', 'relay > noise-kcp > dns > dns']);
    await tester.pump();
    expect(tester.widget<RouteView>(find.byType(RouteView)).stops[1], 'WARP با MASQUE (HTTP/2)');
    expect(find.text('۱ راه دیگر هم کنارش امتحان می‌شود.'), findsOneWidget);
    control.setState('connected', chain: 'warp-masque > direct');
    await tester.pump();
    expect(tester.widget<RouteView>(find.byType(RouteView)).stops[1], 'WARP با MASQUE');
    expect(find.textContaining('آماده نگه داشته می‌شود'), findsNothing);
    // A Novra server's session, with a way kept ready beside the one drawn.
    control.setState('connected', chain: 'relay > tls > direct', extra: ['relay > quic > direct']);
    await tester.pump();
    expect(find.text('۱ راه دیگر آماده نگه داشته می‌شود.'), findsOneWidget);
    control.setState('connected', chain: 'warp-masque > direct');
    await tester.pump();

    await tester.tap(find.widgetWithText(OutlinedButton, 'قطع کن'));
    await tester.pumpAndSettle();
    expect(control.calls.last, 'disconnect');
    expect(find.text('وصل نیست'), findsOneWidget);

    control.setState('failed', error: 'no chain connected');
    await tester.pump();
    expect(find.text('وصل نشد'), findsOneWidget);
    expect(tester.widget<RouteView>(find.byType(RouteView)).mode, RouteMode.broken);
    expect(find.widgetWithText(FilledButton, 'وصل شو'), findsOneWidget);
  });

  testWidgets('the connection is measured, and a faster way to WARP looked for', (tester) async {
    final (control, _) = await start(tester, before: (c) => c.call('warp.register', {'masque_first': true}));
    // Nothing to measure while not connected.
    expect(find.text('سنجش سرعت'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'وصل شو'));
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
    expect(find.text('سنجش سرعت'), findsOneWidget);
    expect(find.text('راه سریع‌تر'), findsNothing);
  });

  testWidgets('a phone that does not allow the VPN is told why it is needed', (tester) async {
    final (control, _) = await start(tester, before: (c) {
      c.call('warp.register');
      c.denyVpn = true;
    });
    await tester.tap(find.widgetWithText(FilledButton, 'وصل شو'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اجازه‌ی ساختن VPN'), findsOneWidget);
    expect(find.text('وصل نیست'), findsOneWidget);
    expect(control.calls, contains('connect warp'));
  });

  testWidgets('a link is pasted, refused if it is none, and its profile chosen and deleted', (tester) async {
    clipboard = 'something else';
    final (control, state) = await start(tester, before: (c) => c.call('warp.register'));
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('چسباندن لینک'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'https://example.com');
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
    await tester.tap(find.text('چسباندن لینک'));
    await tester.pumpAndSettle();
    expect(find.text('novra://fromclipboard'), findsOneWidget);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('کپی لینک'));
    await tester.pumpAndSettle();
    expect(clipboard, 'novra://home');
    // The word about the profile that was added has its turn first.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('کلیدهای این پروفایل داخل لینک است'), findsOneWidget);

    // The profile in use cannot be deleted; another can, after asking.
    await tester.tap(find.byType(PopupMenuButton<String>).first);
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
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نمایش کد QR'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('qr')), findsOneWidget);
    expect(find.textContaining('کلیدهای این پروفایل داخل آن است'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    // Read with the camera, a link is offered to be added, as one pasted.
    control.camera = 'novra://scanned\n';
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
    await tester.tap(find.text('اسکن کد QR'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    // What goes wrong is said.
    control.camera = ControlError(ControlError.noCamera, 'the camera was not allowed');
    await tester.tap(find.text('اسکن کد QR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اجازه‌ی استفاده از دوربین را ندارد'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    control.picture = 'https://example.com';
    await tester.tap(find.text('از روی عکس'));
    await tester.pumpAndSettle();
    expect(find.text('این کد QR لینک novra:// ندارد.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    control.picture = ControlError(ControlError.noQr, 'no QR code could be read in the picture');
    await tester.tap(find.text('از روی عکس'));
    await tester.pumpAndSettle();
    expect(find.text('در این عکس کد QR خوانده نشد.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    control.picture = 'novra://pictured';
    await tester.tap(find.text('از روی عکس'));
    await tester.pumpAndSettle();
    expect(find.text('novra://pictured'), findsOneWidget);
  });

  testWidgets('resolvers are looked for, for a profile with a DNS tunnel only, and the search can be stopped', (tester) async {
    final (control, state) = await start(tester, before: (c) {
      c.call('warp.register');
      c.call('profiles.import', {'link': 'novra://tunnel'});
    });
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    // WARP has no DNS tunnel: nothing to look for.
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    expect(find.text('یافتن ریزالور'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).last);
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
    await tester.tap(find.byType(PopupMenuButton<String>).last);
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
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('یافتن ریزالور'));
    await _pumpFrames(tester);
    control.searchGoes('tunnel', 'failed', done: 96, total: 96, error: 'no resolver was found');
    await tester.pumpAndSettle();
    expect(find.textContaining('از این شبکه ریزالوری پیدا نشد'), findsOneWidget);
  });

  testWidgets('a profile\'s ways are put in another order', (tester) async {
    final (control, state) = await start(tester, before: (c) {
      c.call('warp.register', {'masque_first': true});
      c.call('profiles.import', {'link': 'novra://tunnel'});
    });
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    // A profile of one way has no order to change.
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('راه‌ها'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها'));
    await tester.pumpAndSettle();
    expect(find.textContaining('۱. '), findsOneWidget);
    expect(find.textContaining('۳. '), findsOneWidget);
    // Nothing changed, nothing to save.
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'ذخیره')).onPressed, isNull);
    // WireGuard, last, goes first: down twice for the first, then the
    // last up once more.
    await tester.tap(find.byTooltip('پایین‌تر').first);
    await tester.pump();
    await tester.tap(find.byTooltip('بالاتر').last);
    await tester.pump();
    await tester.tap(find.byTooltip('بالاتر').at(1));
    await tester.pump();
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
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('راه‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('on-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('on-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('on-2')));
    await tester.pump();
    expect(find.text('دست‌کم یک راه باید روشن بماند.'), findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'ذخیره')).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('on-1')));
    await tester.tap(find.byKey(const ValueKey('on-2')));
    await tester.pump();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    final put = ((control.putAsked!['profile'] as Map)['chains'] as List).cast<Map>();
    expect([for (final c in put) c['off'] == true], [true, false, false]);
    expect(state.profiles.first.off, {0});
    expect(state.profiles.first.chains.length, 3);
    expect(find.textContaining('WARP با WireGuard'), findsNothing);
    expect(find.textContaining('WARP با MASQUE (HTTP/2)'), findsOneWidget);
  });

  testWidgets('what the server says of the account shows, and why it turned the user away', (tester) async {
    final (control, _) = await start(tester, before: (c) => c.call('profiles.import', {'link': 'novra://tunnel'}));
    await tester.tap(find.widgetWithText(FilledButton, 'وصل شو'));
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
    expect(tester.widget<RouteView>(find.byType(RouteView)).stops[2], 'TLS، مثل یک وب‌سایت');
    // With no quota, what was used; with no end, no date.
    control.setState('connected', chain: 'relay > tls > direct', account: {'name': 'hemn', 'up': 1500, 'down': 0});
    await tester.pump();
    expect(find.text('۱٫۵ کیلوبایت مصرف شده'), findsOneWidget);
    expect(find.textContaining('روز مانده'), findsNothing);

    control.setState('failed', error: 'no chain could connect: the server refused', refusal: 'used_up');
    await tester.pump();
    expect(find.textContaining('حجم این اشتراک تمام شده است'), findsOneWidget);
    expect(find.text('no chain could connect: the server refused'), findsNothing);
  });

  testWidgets('a WARP profile\'s QR code says it is one device; another\'s does not', (tester) async {
    await start(tester, before: (c) {
      c.call('warp.register');
      c.call('profiles.import', {'link': 'novra://tunnel'});
    });
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    for (final (which, said) in [(0, findsOneWidget), (1, findsNothing)]) {
      await tester.tap(find.byType(PopupMenuButton<String>).at(which));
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
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).last);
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
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('برنامه‌هایی که از Novra استفاده می‌کنند'),
      100,
      scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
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

  testWidgets('the settings send a country directly and change the language', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('خاموش'), findsOneWidget);
    await tester.tap(find.text('سایت‌های داخل یک کشور مستقیم باز شوند'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ایران'));
    await tester.pumpAndSettle();
    expect((control.settings['routing'] as Map)['direct'], ['ir']);
    expect(find.textContaining('ایران\n'), findsOneWidget);
    expect(find.text('از اتصال بعدی اثر می‌کند.'), findsOneWidget);

    // Another country takes its place; the local network stays.
    await tester.tap(find.text('شبکه‌ی محلی مستقیم باشد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سایت‌های داخل یک کشور مستقیم باز شوند'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('چین'));
    await tester.pumpAndSettle();
    expect((control.settings['routing'] as Map)['direct'], ['cn', 'private']);
    // One not among those named, by its code, if the engine has a list
    // for it.
    await tester.tap(find.text('سایت‌های داخل یک کشور مستقیم باز شوند'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('کشوری دیگر'),
      100,
      scrollable: find.descendant(of: find.byType(SimpleDialog), matching: find.byType(Scrollable)).first,
    );
    await tester.tap(find.text('کشوری دیگر'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(find.text('برای این کد فهرستی نیست.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'DE');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect((control.settings['routing'] as Map)['direct'], ['de', 'private']);
    expect(find.textContaining('DE\n'), findsOneWidget);
    // And none.
    await tester.tap(find.text('سایت‌های داخل یک کشور مستقیم باز شوند'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خاموش'));
    await tester.pumpAndSettle();
    expect((control.settings['routing'] as Map)['direct'], ['private']);

    await tester.scrollUntilVisible(
      find.text('زبان گوشی'),
      100,
      scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('زبان گوشی'));
    await tester.pumpAndSettle();
    for (final name in ['English', 'فارسی', '中文（简体）', 'Русский', 'Türkçe', 'العربية']) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(state.language, 'en');
    await tester.scrollUntilVisible(find.text('Reach sites inside a country directly'), -200);
    expect(find.text('Reach sites inside a country directly'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Settings').first)), TextDirection.ltr);
    await tester.scrollUntilVisible(find.textContaining('novra test'), 200);
    expect(find.textContaining('novra test'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Not connected'), findsOneWidget);
  });

  testWidgets('a country chosen before by its old name is shown, and replaced', (tester) async {
    final (control, _) = await start(
      tester,
      before: (c) => c.settings['routing'] = {
        'direct': ['iran', 'private'],
      },
    );
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ایران\n'), findsOneWidget);
    await tester.tap(find.text('سایت‌های داخل یک کشور مستقیم باز شوند'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('روسیه'));
    await tester.pumpAndSettle();
    expect((control.settings['routing'] as Map)['direct'], ['ru', 'private']);
  });

  testWidgets('an Xray routing is imported, its outbounds sent through profiles', (tester) async {
    final (control, state) = await start(
      tester,
      before: (c) {
        c.profiles.add({
          'id': 'office',
          'name': 'Office',
          'chains': ['fake-o > direct'],
        });
      },
    );
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('وارد کردن مسیریابی Xray'));
    await tester.pumpAndSettle();
    // Not JSON: said, and nothing changes.
    await tester.enterText(find.byType(TextField), '{"routing": ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('وارد کن'));
    await tester.pumpAndSettle();
    expect(find.textContaining('این پیکربندی Xray نیست'), findsOneWidget);
    expect(state.ruleCount, 0);

    const xray = '''{"outbounds": [{"tag": "proxy", "protocol": "vless"}, {"tag": "direct", "protocol": "freedom"},
      {"tag": "block", "protocol": "blackhole"}],
      "routing": {"rules": [{"inboundTag": ["api"], "outboundTag": "api"},
        {"domain": ["geosite:cn"], "outboundTag": "direct"}, {"domain": ["domain:work.example"], "outboundTag": "office"}]}}''';
    await tester.enterText(find.byType(TextField), xray);
    await tester.pumpAndSettle();
    // The outbounds that go through a tunnel, each to be given a profile.
    expect(find.text('آنچه به «proxy» می‌رود'), findsOneWidget);
    expect(find.text('آنچه به «office» می‌رود'), findsOneWidget);
    expect(find.text('آنچه به «direct» می‌رود'), findsNothing);
    expect(find.text('آنچه به «api» می‌رود'), findsNothing);
    await tester.tap(find.text('پروفایلی که وصل است').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Office').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('وارد کن'),
      100,
      scrollable: find.descendant(of: find.byType(XrayScreen), matching: find.byType(Scrollable)).first,
    );
    await tester.tap(find.text('وارد کن'));
    await tester.pumpAndSettle();
    expect(control.xrayAsked?['outbounds'], {'office': 'office'});
    expect(control.xrayAsked?['apply'], true);
    expect(find.text('۴ قاعده وارد شد.'), findsOneWidget);
    expect(find.textContaining('rule 1 is left out'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    expect(state.ruleCount, 4);
    expect(find.text('۴ قاعده در کار است'), findsOneWidget);

    // The rules taken away again.
    await tester.tap(find.text('برداشتن قاعده‌ها'));
    await tester.pumpAndSettle();
    expect(state.ruleCount, 0);
    expect((control.settings['routing'] as Map).containsKey('rules'), isFalse);
  });

  testWidgets('the experiment of several connections is set, and left out when it is off', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    final settings = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('چند اتصال برای WARP با HTTP/2'), 100, scrollable: settings);
    await tester.pumpAndSettle();
    expect(state.masqueConnections, 1);
    await tester.scrollUntilVisible(find.text('۳'), 100, scrollable: settings);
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
    final settings = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('تقسیم'), 100, scrollable: settings);
    await tester.pumpAndSettle();
    expect(state.waysMode, 'standby');
    expect(state.waysMost, 2);
    expect(find.textContaining('همان لحظه جایش را می‌گیرد'), findsOneWidget);
    await tester.tap(find.text('تقسیم'));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'mode': 'split'});
    expect(find.textContaining('هم‌زمان روی چند راه می‌رود'), findsOneWidget);
    final most = find.descendant(of: find.byType(SegmentedButton<int>).first, matching: find.text('۳'));
    await tester.scrollUntilVisible(most, 100, scrollable: settings);
    await tester.tap(most);
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'mode': 'split', 'most': 3});
    expect(state.waysMost, 3);
    await tester.scrollUntilVisible(find.text('یکی'), -100, scrollable: settings);
    await tester.drag(settings, const Offset(0, 150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('یکی'));
    await tester.pumpAndSettle();
    expect(control.settings['ways'], {'mode': 'one'});
    expect(find.text('چند راه هم‌زمان'), findsNothing);
    await tester.tap(find.text('آماده'));
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('ways'), isFalse);
    expect(state.waysMode, 'standby');
  });

  testWidgets('the DNS tunnel\'s resolvers and record type are set, and the engine\'s defaults left out', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    final settings = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('ریزالورها و نوع رکورد'), 100, scrollable: settings);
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

  testWidgets('how each resolver fares is shown while connected, and one is left out and let back in', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    final settings = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('ریزالورها و نوع رکورد'), 100, scrollable: settings);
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

  testWidgets('the log shows what the engine said and can be copied', (tester) async {
    final (control, _) = await start(tester);
    await tester.tap(find.byTooltip('گزارش'));
    await tester.pumpAndSettle();
    expect(find.textContaining('هنوز چیزی نیست'), findsOneWidget);
    control.emit({
      'log': {'time': '2026-12-07T19:12:11Z', 'level': 'WARN', 'msg': 'the connection was lost', 'err': 'timeout'},
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('the connection was lost  err=timeout'), findsOneWidget);
    expect(find.text('کپی همه'), findsOneWidget);
  });

  testWidgets('by night and on a small screen nothing overflows', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final (control, _) = await start(tester, before: (c) => c.call('warp.register'));
    expect(Theme.of(tester.element(find.text('وصل نیست'))).brightness, Brightness.dark);
    await tester.tap(find.widgetWithText(FilledButton, 'وصل شو'));
    await tester.pumpAndSettle();
    control.setState('failed', error: 'a very long reason ' * 12);
    await tester.pump();
    for (final place in ['پروفایل‌ها', 'تنظیمات', 'خانه']) {
      await tester.tap(find.text(place).last);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);

    // The QR code, and the apps to choose from.
    await tester.tap(find.text('پروفایل‌ها').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نمایش کد QR'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('qr')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تنظیمات').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('برنامه‌هایی که از Novra استفاده می‌کنند'), 100,
        scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('برنامه‌هایی که از Novra استفاده می‌کنند'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('همه به‌جز برنامه‌های انتخاب‌شده'));
    await tester.pumpAndSettle();
    expect(find.text('Telegram'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Lets a few frames go by, for a screen with something that moves for
/// as long as it waits.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
