// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/platform.dart';
import 'package:novra/route_view.dart';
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

  testWidgets('the settings send Iran directly and change the language', (tester) async {
    final (control, state) = await start(tester);
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سایت‌های داخل ایران مستقیم باز شوند'));
    await tester.pumpAndSettle();
    expect((control.settings['routing'] as Map)['direct'], ['iran']);
    expect(find.text('از اتصال بعدی اثر می‌کند.'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(state.language, 'en');
    expect(find.text('Reach sites inside Iran directly'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Settings').first)), TextDirection.ltr);
    await tester.scrollUntilVisible(find.textContaining('novra test'), 200);
    expect(find.textContaining('novra test'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Not connected'), findsOneWidget);
  });

  testWidgets('the app speaks the phone\'s language if it can, and Persian if it cannot', (tester) async {
    await start(tester, phone: const Locale('en', 'GB'));
    expect(find.text('Not connected'), findsOneWidget);
    await start(tester, phone: const Locale('sv', 'SE'));
    await tester.pumpAndSettle();
    expect(find.text('وصل نیست'), findsOneWidget);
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
  });
}
