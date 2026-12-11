// SPDX-License-Identifier: AGPL-3.0-or-later

// Pictures of the app's screens, for looking at and for the documents.
// They are made only when asked for:
//
//   flutter test --update-goldens --dart-define=shots=true test/screenshots_test.dart
//
// and are written to test/shots/. They are not compared with anything:
// how text is drawn differs between machines.
@Tags(['shots'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/platform.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

const _shots = bool.fromEnvironment('shots');

Future<void> _fonts() async {
  final text = FontLoader('Vazirmatn')..addFont(File('assets/fonts/Vazirmatn.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
  await text.load();
  final flutter = Platform.environment['FLUTTER_ROOT'] ?? '/opt/tool/flutter';
  final icons = File('$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')..addFont(icons.readAsBytes().then((b) => ByteData.sublistView(b)));
    await loader.load();
  }
}

void main() {
  // The app as it is on a phone; test/desktop_test.dart has it on a computer.
  setUpAll(() => onDesktop = false);
  Future<(FakeControl, AppState)> start(WidgetTester tester, {String language = 'fa', Brightness light = Brightness.light}) async {
    await tester.runAsync(_fonts);
    tester.view.physicalSize = const Size(780, 1600);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.platformBrightnessTestValue = light;
    tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final control = FakeControl();
    await control.call('warp.register');
    control.settings['routing'] = {
      'direct': ['iran'],
    };
    final state = AppState(control);
    await state.load();
    await tester.pumpWidget(NovraApp(state: state));
    await tester.pumpAndSettle();
    return (control, state);
  }

  Future<void> shot(WidgetTester tester, String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));

  testWidgets('home, in Persian', skip: !_shots, (tester) async {
    final (control, state) = await start(tester);
    await shot(tester, 'fa_home_idle');
    control.setState('connecting');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await shot(tester, 'fa_home_connecting');
    await state.connect();
    await tester.pump();
    // Some time connected, with something carried.
    control.carry(1536, 5 * 1024 * 1024);
    await tester.pump(AppState.countsEvery);
    await tester.pump(const Duration(milliseconds: 100));
    await shot(tester, 'fa_home_connected');
    control.setState('failed', error: 'no chain connected: warp-wg: handshake did not complete after 15s');
    await tester.pump();
    await shot(tester, 'fa_home_failed');
  });

  testWidgets('profiles and settings, in Persian', skip: !_shots, (tester) async {
    final (control, _) = await start(tester);
    await control.call('profiles.import', {'link': 'novra://tunnel'});
    await tester.tap(find.text('پروفایل‌ها'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_profiles');
    await tester.tap(find.text('ساختن پروفایل WARP'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_warp_dialog');
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_settings');
  });

  testWidgets('the DNS tunnel\'s settings, connected, in Persian', skip: !_shots, (tester) async {
    final (control, state) = await start(tester);
    control.settings['dns_tunnel'] = {
      'resolvers': ['8.8.8.8', 'tls://1.1.1.1'],
    };
    await state.refresh();
    await state.connect();
    control.setState('connected', chain: 'relay > noise-kcp > dns > dns');
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    final settings = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('ریزالورها و نوع رکورد'), 100, scrollable: settings);
    await tester.tap(find.text('ریزالورها و نوع رکورد'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_dns');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_dns_health');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('home, in English and by night', skip: !_shots, (tester) async {
    final (control, state) = await start(tester, language: 'en', light: Brightness.dark);
    await state.connect();
    await tester.pump();
    control.carry(1536, 5 * 1024 * 1024);
    await tester.pump(AppState.countsEvery);
    await tester.pump(const Duration(milliseconds: 100));
    await shot(tester, 'en_home_connected_dark');
  });
}
