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

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/cdn_start.dart';
import 'package:novra/platform.dart';
import 'package:novra/state.dart';
import 'package:novra/ui.dart';
import 'package:novra/warp_search.dart';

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

const _account = {'name': 'hemn', 'up': 1200000000, 'down': 10600000000, 'quota': 50000000000, 'expires': '2027-01-04'};

void main() {
  // The app as it is on a phone; test/desktop_test.dart has it on a computer.
  setUpAll(() => onDesktop = false);
  Future<(FakeControl, AppState)> start(WidgetTester tester, {String language = 'fa', Brightness light = Brightness.light}) async {
    await tester.runAsync(_fonts);
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.platformBrightnessTestValue = light;
    tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final control = FakeControl()..upFor = const Duration(hours: 1, minutes: 24, seconds: 10);
    await control.call('profiles.import', {'link': 'novra://main'});
    await control.call('warp.register');
    control.settings['routing'] = {
      'direct': ['iran', 'private'],
      'rules': [
        {
          'domain': ['geosite:category-ads-all'],
          'action': 'block',
        },
      ],
    };
    final state = AppState(control);
    await state.load();
    await tester.pumpWidget(NovraApp(state: state));
    await tester.pumpAndSettle();
    return (control, state);
  }

  Future<void> shot(WidgetTester tester, String name) =>
      expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));

  Future<void> connected(FakeControl control, AppState state, WidgetTester tester) async {
    await state.connect();
    control.setState('connected', chain: 'relay > tls > direct', account: _account);
    await tester.pump();
    control.carry(120 * 1000 * 1000, 1400 * 1000 * 1000);
    await tester.pump(AppState.countsEvery);
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('home, in Persian', skip: !_shots, (tester) async {
    final (control, state) = await start(tester);
    await shot(tester, 'fa_home_idle');
    control.setState('connecting');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await shot(tester, 'fa_home_connecting');
    await connected(control, state, tester);
    await shot(tester, 'fa_home_connected');
    await tester.tap(find.text('جزئیات و سنجش سرعت'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_details');
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    control.setState('connected', chain: 'relay > cdn:whole > direct', account: _account, steadiness: 'moved');
    await tester.pump();
    await shot(tester, 'fa_home_moved');
    control.setState('connected', chain: 'relay > reality:whole > direct', account: _account, steadiness: 'unsteady');
    await tester.pump();
    await shot(tester, 'fa_home_unsteady');
    control.setState('connected', chain: 'relay > cdn:whole > direct', account: _account, stalled: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await shot(tester, 'fa_home_stalled');
    control.setState('connecting', silent: 'outside');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await shot(tester, 'fa_home_silent');
    for (final (lang, silent) in [('en', 'outside'), ('ru', 'outside'), ('tr', 'all'), ('ckb', 'outside'), ('ar', 'all'), ('zh', 'outside')]) {
      await state.setLanguage(lang);
      control.setState('connecting', silent: silent);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await shot(tester, '${lang}_home_silent');
    }
    await state.setLanguage('fa');
    control.setState('failed', error: 'no chain connected: warp-wg: handshake did not complete after 15s');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300)); // the ring's colour changes
    await shot(tester, 'fa_home_failed');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a newer version told of at home, in every language, and by night', skip: !_shots, (tester) async {
    for (final (language, light) in [('fa', Brightness.light), ('en', Brightness.dark), ('ckb', Brightness.light), ('ar', Brightness.light), ('tr', Brightness.light), ('ru', Brightness.light), ('zh', Brightness.light)]) {
      final (control, state) = await start(tester, language: language, light: light);
      control.latestRelease = 'v10.20.30';
      await connected(control, state, tester);
      await tester.pump(AppState.newsAfter);
      await tester.pump(const Duration(milliseconds: 100));
      await shot(tester, '${language}_home_news');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the VPN taken by the phone, in every language, and by night', skip: !_shots, (tester) async {
    for (final (language, light) in [('fa', Brightness.light), ('en', Brightness.dark), ('ckb', Brightness.light), ('ar', Brightness.light), ('tr', Brightness.light), ('ru', Brightness.light), ('zh', Brightness.light)]) {
      for (final taken in ['other', 'off']) {
        final (control, _) = await start(tester, language: language, light: light);
        control.emit({'taken': taken});
        await tester.pumpAndSettle();
        await shot(tester, '${language}_home_taken_$taken');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('servers, settings and routing, in Persian', skip: !_shots, (tester) async {
    await start(tester);
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_servers');
    await tester.tap(find.text('افزودن سرور'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_add_server');
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_settings');
    await tester.tap(find.text('مسیریابی'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_routing');
    await tester.enterText(find.byKey(const ValueKey('try')), 'digikala.ir');
    await tester.tap(find.text('بیازما'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_routing_try');
    await tester.tap(find.text('افزودن قانون'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('sites')), 'telegram.org');
    await tester.pumpAndSettle();
    await shot(tester, 'fa_rule');
    await tester.tap(find.text('انصراف').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('پیشرفته (JSON)'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_routing_json');
  });

  testWidgets('the ways of a server, in Persian and by night in English', skip: !_shots, (tester) async {
    for (final (language, light, ways, name) in [('fa', Brightness.light, 'راه‌ها', 'fa_ways'), ('en', Brightness.dark, 'Ways', 'en_ways_dark')]) {
      final (control, _) = await start(tester, language: language, light: light);
      await tester.tap(find.text(language == 'fa' ? 'سرورها' : 'Servers'));
      await tester.pumpAndSettle();
      await tester.longPress(find.byType(GroupTile).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(ways));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('on-1')));
      await tester.pumpAndSettle();
      // Pinged: one answered soon, one not at all.
      control.wayPingAnswers
        ..[0] = {'ms': 342}
        ..[2] = {'reason': 'timeout'};
      await tester.tap(find.byKey(const ValueKey('ping-ways')));
      await tester.pumpAndSettle();
      await shot(tester, name);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the ways to a Novra server, in Persian and by night in English', skip: !_shots, (tester) async {
    for (final (language, light, settings, ways) in [('fa', Brightness.light, 'تنظیمات', 'راه‌ها به سرور نورا'), ('en', Brightness.dark, 'Settings', 'Ways to a Novra server')]) {
      await start(tester, language: language, light: light);
      await tester.tap(find.text(settings));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ways));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_ways');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('by night, in Persian', skip: !_shots, (tester) async {
    final (control, state) = await start(tester, light: Brightness.dark);
    await connected(control, state, tester);
    await shot(tester, 'fa_home_connected_dark');
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسیریابی'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_routing_dark');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('settings by night, in English', skip: !_shots, (tester) async {
    await start(tester, language: 'en', light: Brightness.dark);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await shot(tester, 'en_settings_dark');
  });

  testWidgets('home, in English', skip: !_shots, (tester) async {
    final (control, state) = await start(tester, language: 'en');
    await connected(control, state, tester);
    await shot(tester, 'en_home_connected');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a subscription and its servers, pinged; its settings; and the new settings, in Persian and by night in English', skip: !_shots, (tester) async {
    for (final (language, light) in [('fa', Brightness.light), ('en', Brightness.dark)]) {
      final (control, state) = await start(tester, language: language, light: light);
      await state.importLink('https://panel.example/sub/token#pin=00');
      control.pingAnswers['novra-c1-de'] = {'id': 'novra-c1-de', 'reason': 'timeout'};
      control.pingAnswers['warp'] = {'id': 'warp', 'ms': 342};
      await state.ping();
      final fa = language == 'fa';
      await tester.tap(find.text(fa ? 'سرورها' : 'Servers'));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_servers_groups');
      await tester.longPress(find.text('Novra'));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_subscription_menu');
      await tester.tap(find.text(fa ? 'تنظیمات اشتراک' : 'Subscription settings'));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_subscription');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fa ? 'تنظیمات' : 'Settings'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_settings_more');
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_settings_end');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('clean IPs and a search for them, in Persian and by night in English', skip: !_shots, (tester) async {
    for (final (language, light) in [('fa', Brightness.light), ('en', Brightness.dark)]) {
      final (control, state) = await start(tester, language: language, light: light);
      control.profiles.add({
        'id': 'edge',
        'name': 'Frankfurt',
        'chains': ['relay > tls:whole > direct', 'relay > cdn:whole > direct'],
      });
      await state.refresh();
      await state.setCdnAddresses(['104.18.32.47', '172.67.181.9:2053']);
      await tester.pumpAndSettle();
      await tester.tap(find.text(language == 'fa' ? 'تنظیمات' : 'Settings').last);
      await tester.pumpAndSettle();
      final advanced = find.text(language == 'fa' ? 'پیشرفته' : 'Advanced');
      await tester.scrollUntilVisible(advanced, 300);
      // Clear of the bar at the bottom.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(advanced.last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('clean-ips')));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_clean_ips');
      await state.searchCdn('edge');
      control.cdnGoes('edge', 'checking', done: 3, total: 8, found: [
        {'address': '104.17.92.140', 'rtt_ms': 38},
        {'address': '188.114.97.6', 'rtt_ms': 44},
        {'address': '104.25.11.201', 'rtt_ms': 57},
        {'address': '172.66.40.8', 'rtt_ms': 61},
      ]);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('found 104.17.92.140')), 300, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      await shot(tester, '${language}_clean_ips_search');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('how the ways through a CDN begin, in Persian and by night in English', skip: !_shots, (tester) async {
    for (final (language, light) in [('fa', Brightness.light), ('en', Brightness.dark)]) {
      final (control, state) = await start(tester, language: language, light: light);
      control.profiles.add({
        'id': 'edge',
        'name': 'Edge',
        'chains': ['relay > cdn:whole > direct', 'relay > cdn:decoy > direct', 'relay > cdn:oob > direct'],
      });
      control.cdnGiven['edge'] = {
        'names': ['www.example.com', 'shop.example.net'],
      };
      control.cdnStops = true;
      await state.setCdn(ttl: 7, record: 9);
      await state.refresh();
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(Scaffold).first)).push(MaterialPageRoute<void>(builder: (_) => CdnStartScreen(state: state)));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_cdn_start');
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_cdn_start_two');
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_cdn_start_end');
      await tester.drag(find.byType(ListView).last, const Offset(0, 1600));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cdn-names')));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_cdn_start_names');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('where WARP is looked for, in Persian and by night in English', skip: !_shots, (tester) async {
    for (final (language, light) in [('fa', Brightness.light), ('en', Brightness.dark)]) {
      final (_, state) = await start(tester, language: language, light: light);
      await state.setWarp('names', ['www.example.com', 'shop.example.net']);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(Scaffold).first)).push(MaterialPageRoute<void>(builder: (_) => WarpSearchScreen(state: state)));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_warp_search');
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_warp_search_end');
      await tester.tap(find.byKey(const ValueKey('warp-fill')));
      await tester.pumpAndSettle();
      await shot(tester, '${language}_warp_search_fill');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('where the tunnel comes out, in Persian', skip: !_shots, (tester) async {
    final (control, state) = await start(tester);
    await connected(control, state, tester);
    await tester.tap(find.text('جزئیات و سنجش سرعت'));
    await tester.pumpAndSettle();
    await shot(tester, 'fa_details_address');
    await tester.pumpWidget(const SizedBox());
  });

  // Its picture is ICON, a file; else the recorded one.
  for (final (name, language, light, ratio) in [('fa_icon_dark_3', 'fa', Brightness.dark, 3.0), ('en_icon_light_4', 'en', Brightness.light, 4.0), ('fa_icon_light_4', 'fa', Brightness.light, 4.0), ('en_icon_dark_3', 'en', Brightness.dark, 3.0)]) {
    testWidgets('a subscription with its icon, $name', skip: !_shots, (tester) async {
      final (control, state) = await start(tester, language: language, light: light);
      tester.view.physicalSize = Size(390 * ratio, 700 * ratio);
      tester.view.devicePixelRatio = ratio;
      if (Platform.environment['ICON'] case final file?) control.icons.updateAll((_, _) => base64Encode(File(file).readAsBytesSync()));
      await state.importLink('https://panel.example/sub/token#pin=00');
      await tester.tap(find.text(language == 'fa' ? 'سرورها' : 'Servers'));
      await tester.pumpAndSettle();
      await tester.runAsync(() => precacheImage(MemoryImage(state.icons.values.single), tester.element(find.byType(MaterialApp))));
      await tester.pumpAndSettle();
      await shot(tester, name);
    });
  }
}
