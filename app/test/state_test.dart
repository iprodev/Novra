// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/control.dart';
import 'package:novra/models.dart';
import 'package:novra/platform.dart';
import 'package:novra/rules.dart';
import 'package:novra/state.dart';
import 'package:novra/strings.dart';

import 'fake_control.dart';

void main() {
  test('the status is read as the API writes it', () {
    final status = EngineStatus.fromJson({
      'state': 'connected',
      'profile': 'warp',
      'name': 'WARP',
      'chain': 'warp-wg > direct',
      'bytes_sent': 48211,
      'bytes_received': 1930442,
      'direct': 3,
      'blocked': 0,
    });
    expect(status.state, EngineState.connected);
    expect(stagesOf(status.chain), ['warp-wg', 'direct']);
    expect(status.sent, 48211);
    expect(status.direct, 3);
    // A state this app does not know is no reason to fall over.
    expect(EngineStatus.fromJson({'state': 'resting'}).state, EngineState.idle);
    expect(EngineStatus.fromJson({}).chain, '');
    expect(stagesOf(''), isEmpty);
    expect(EngineState.connecting.busy, isTrue);
    expect(EngineState.failed.busy, isFalse);
  });

  test('a line of the log keeps what the engine said', () {
    final line = LogLine.fromJson({
      'time': '2026-12-07T19:12:11.927+01:00',
      'level': 'INFO',
      'msg': 'connected',
      'profile': 'WARP',
      'chain': 'warp-wg > direct',
    });
    expect(line.time, '19:12:11');
    expect(line.toString(), '19:12:11 INFO connected  profile=WARP  chain=warp-wg > direct');
  });

  test('numbers and sizes are written in the digits of the language', () {
    const fa = SFa();
    const en = SEn();
    expect(fa.number('1024.5'), '۱۰۲۴٫۵');
    expect(en.bytes(0), '0 B');
    expect(en.bytes(1536), '1.5 KB');
    // In powers of 1000, as servers count quotas.
    expect(en.bytes(5 * 1000 * 1000), '5.0 MB');
    expect(en.bytes(5 * 1024 * 1024), '5.2 MB');
    expect(en.bytes(300 * 1000 * 1000), '300 MB');
    expect(fa.bytes(1536), '۱٫۵ کیلوبایت');
    expect(fa.bytes(12), '۱۲ بایت');
    for (final s in <S>[fa, en]) {
      for (final state in EngineState.values) {
        expect(s.state(state), isNotEmpty);
      }
      for (final stage in ['warp-wg', 'warp-masque', 'warp-masque-h2', 'relay', 'socks5', 'noise-kcp', 'dns', 'direct']) {
        expect(s.stage(stage), isNot(stage), reason: 'the stage $stage has no name');
      }
      // A stage this app has not heard of is shown as it is called.
      expect(s.stage('hysteria'), 'hysteria');
    }
  });

  test('errors of the phone and of the API are told apart', () {
    final api = PlatformControl.errorOf('api', '{"code":4,"message":"config: invalid profile: not a link"}');
    expect(api.code, ControlError.invalid);
    expect(api.message, contains('not a link'));
    expect(PlatformControl.errorOf('vpn_denied', 'no').code, ControlError.denied);
    expect(PlatformControl.errorOf('api', 'not json').message, 'not json');
    expect(PlatformControl.errorOf('gone', null).message, 'gone');
  });

  group('the state', () {
    late FakeControl control;
    late AppState state;

    setUp(() async {
      control = FakeControl();
      state = AppState(control);
      await state.load();
    });

    test('begins with what the engine has', () {
      expect(state.loaded, isTrue);
      expect(state.profiles, isEmpty);
      expect(state.chosen, '');
      expect(state.version, 'novra test');
      expect(state.appVersion, '1.2.3');
      expect(state.status.state, EngineState.idle);
    });

    test('the first profile becomes the chosen one, later ones do not', () async {
      final first = await state.importLink('novra://home');
      expect(first.id, 'home');
      expect(state.chosen, 'home');
      expect(control.settings['connect_on_start'], 'home');
      await state.makeWarp();
      expect(state.profiles.map((p) => p.id), ['home', 'warp']);
      expect(state.chosen, 'home');
      await state.choose('warp');
      expect(control.settings['connect_on_start'], 'warp');
      // A chosen profile that is gone: the first there is.
      await state.delete('warp');
      expect(state.chosen, 'home');
      expect(await state.linkOf('home'), 'novra://home');
    });

    test('a link that cannot be read is said, and nothing is added', () async {
      await expectLater(state.importLink('example.com'), throwsA(isA<ControlError>()));
      await expectLater(state.importLink('http://example.com/sub'), throwsA(isA<ControlError>()));
      expect(state.profiles, isEmpty);
    });

    test('an address is a subscription: added, and fetched again when asked', () async {
      final added = await state.importLink('https://panel.example/u/token#pin=ab');
      expect(added.subscription, 'https://panel.example/u/token#pin=ab');
      expect(control.calls, contains('profiles.import'));
      expect(await state.refreshSubscription(added.id), isTrue);
      expect(control.calls, contains('profiles.refresh'));
    });

    test('a newer release is offered for the phone\'s processor, and none that is not newer', () async {
      final was = onDesktop;
      onDesktop = false;
      addTearDown(() => onDesktop = was);
      state.appVersion = '1.2.3';
      control.latestRelease = 'v1.2.3';
      expect(await state.newerApp(), isNull);
      control.latestRelease = 'v1.3.0';
      final newer = await state.newerApp();
      expect(newer?.version, '1.3.0');
      expect(newer?.url, 'https://example.test/Novra-arm64-v8a.apk');
      expect(AppState.newer('0.34.0', '0.33.1'), isTrue);
      expect(AppState.newer('0.33.1', '0.34.0'), isFalse);
      expect(AppState.newer('0.34.0', ''), isTrue);
    });

    test('the rules are put whole, and keep the rest of the settings', () async {
      await state.setRules([
        const RouteRule(kind: RuleKind.home, action: RuleAction.direct),
        const RouteRule(kind: RuleKind.site, values: ['example.com'], action: RuleAction.block),
      ], otherwise: RuleAction.direct);
      expect(control.settings['routing'], {
        'rules': [
          {
            'list': ['private'],
            'action': 'direct',
          },
          {
            'domain_suffix': ['example.com'],
            'action': 'block',
          },
        ],
        'default': 'direct',
      });
      expect(state.rules.map((r) => r.kind), [RuleKind.home, RuleKind.site]);
      expect(state.otherwise, RuleAction.direct);
      await state.setRules(state.rules, otherwise: RuleAction.tunnel);
      expect((control.settings['routing'] as Map).containsKey('default'), isFalse);
      // What this app does not show is still there.
      expect((control.settings['tun'] as Map)['dns'], ['https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query']);
      expect((control.settings['health'] as Map)['interval_s'], 60);
    });

    test('a new install starts with the home network and the phone\'s country, directly, once', () async {
      final control = FakeControl()..phoneCountry = 'CN';
      final fresh = AppState(control);
      await fresh.load();
      expect(fresh.rules.map((r) => '${r.kind.name} ${r.values.join(',')}'), ['home ', 'country cn']);
      expect(fresh.rules.every((r) => r.action == RuleAction.direct), isTrue);
      // Taken away, they do not come back.
      await fresh.setRules(const []);
      await AppState(control).load();
      expect(fresh.rules, isEmpty);

      // A country the engine has no list for, or none, gives the home
      // network alone; an install with servers already is left as it is.
      final nowhere = FakeControl()..phoneCountry = 'zz';
      final none = AppState(nowhere);
      await none.load();
      expect(none.rules.map((r) => r.kind), [RuleKind.home]);
      final used = FakeControl()..phoneCountry = 'ir';
      await used.call('warp.register');
      final kept = AppState(used);
      await kept.load();
      expect(kept.rules, isEmpty);
    });

    test('a site is checked against the rules, or against rules not saved', () async {
      await state.setRules([const RouteRule(kind: RuleKind.site, values: ['example.com'], action: RuleAction.block)]);
      final saved = await state.check('www.example.com');
      expect(saved.action, RuleAction.block);
      expect(saved.rule, 1);
      final other = await state.check('example.org');
      expect(other.action, RuleAction.tunnel);
      expect(other.rule, isNull);
      expect(
        () => state.check('example.com', routing: {
          'rules': [
            {'nonsense': true},
          ],
        }),
        throwsA(isA<ControlError>()),
      );
    });

    test('follows the engine\'s events', () async {
      await state.importLink('novra://home');
      await state.connect();
      await Future<void>.delayed(Duration.zero);
      expect(control.calls, contains('connect home'));
      expect(state.status.state, EngineState.connected);
      expect(state.status.chain, 'relay > noise-kcp > dns > dns');

      for (var i = 0; i < 600; i++) {
        control.emit({
          'log': {'time': '2026-12-07T19:12:11Z', 'level': 'INFO', 'msg': 'line $i'},
        });
      }
      control.emit({'something': 'new'});
      await Future<void>.delayed(Duration.zero);
      expect(state.log.length, 500);
      expect(state.log.last.text, 'line 599');

      control.emit({'link': 'novra://shared'});
      await Future<void>.delayed(Duration.zero);
      expect(state.pendingLink, 'novra://shared');
    });

    test('remembers the language', () async {
      await state.setLanguage('en');
      expect(control.prefs['language'], 'en');
      final again = AppState(control);
      await again.load();
      expect(again.language, 'en');
    });
  });
}
