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
    // In UTC, wherever it was said.
    expect(line.time, '18:12:11');
    expect(line.toString(), '18:12:11 INFO connected  profile=WARP  chain=warp-wg > direct');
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

    test('on a computer, the file that installs it there', () async {
      final (wasDesktop, wasFile) = (onDesktop, desktopFile);
      onDesktop = true;
      desktopFile = 'Novra-windows-x64-setup.exe';
      addTearDown(() {
        onDesktop = wasDesktop;
        desktopFile = wasFile;
      });
      state.appVersion = '1.2.3';
      control.latestRelease = 'v1.3.0';
      expect((await state.newerApp())?.url, 'https://example.test/Novra-windows-x64-setup.exe');
      // Where the release has none for this computer, its page.
      desktopFile = 'Novra-macos-universal.dmg';
      expect((await state.newerApp())?.url, 'https://github.com/iprodev/Novra/releases/tag/v1.3.0');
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

      // 20,000 lines are kept; past 21,000, the oldest go down to 20,000.
      for (var i = 0; i < 21001; i++) {
        control.emit({
          'log': {'time': '2026-12-07T19:12:11Z', 'level': 'INFO', 'msg': 'line $i'},
        });
      }
      control.emit({'something': 'new'});
      await Future<void>.delayed(Duration.zero);
      expect(state.log.length, 20000);
      expect(state.log.first.text, 'line 1001');
      expect(state.log.last.text, 'line 21000');

      control.emit({'link': 'novra://shared'});
      await Future<void>.delayed(Duration.zero);
      expect(state.pendingLink, 'novra://shared');
    });

    test('reads a profile again when its server gave it other ways', () async {
      await state.importLink('novra://home');
      final was = state.profiles.single;
      (control.profiles.single['chains'] as List).insert(0, 'relay > tls:whole > direct');
      control.emit({'profile': 'home'});
      await pumpEventQueue();
      expect(state.profiles.single.chains.length, 2);
      // The order of the ways as they were is not put on those of now.
      await expectLater(() => state.reorder('home', [0], was: was), throwsA(isA<ControlError>()));
      expect(control.putAsked, isNull);
      await state.reorder('home', [1, 0], off: {1}, was: state.profiles.single);
      expect(state.profiles.single.chains.first.last, 'dns');
    });

    test('remembers the language', () async {
      await state.setLanguage('en');
      expect(control.prefs['language'], 'en');
      final again = AppState(control);
      await again.load();
      expect(again.language, 'en');
    });

    test('a subscription is a group: its servers under its name, what is left, and what the user asks of it', () async {
      await state.importLink('novra://home');
      const url = 'https://panel.example/sub/token#pin=00';
      await state.importLink(url);
      expect([for (final p in state.localProfiles) p.id], ['home']);
      final groups = state.subscriptionGroups;
      expect(groups, hasLength(1));
      final page = groups.single.page;
      expect([for (final p in groups.single.profiles) p.id], ['novra-c1-de', 'novra-c1-se']);
      expect(groups.single.page.customer, 'ali');
      expect(page.title, 'Novra');
      expect(page.shown, 'Novra');
      expect(page.total, 10737418240);
      expect(page.left, 10737418240 - 4294967296);
      expect(page.everyHours, 6);
      expect(groups.single.profiles.first.shown, 'Frankfurt');

      await state.setSubscription(url, name: 'Mine', hours: 12);
      expect(control.subscriptionAsked, {'url': url, 'name': 'Mine', 'hours': 12});
      expect(state.subscriptionGroups.single.page.shown, 'Mine');
      expect(state.subscriptionGroups.single.page.hours, 12);
      // What is not changed is not sent.
      await state.setSubscription(url, newUrl: url);
      expect(control.subscriptionAsked, {'url': url});

      await state.deleteSubscription(url);
      expect(state.subscriptionGroups, isEmpty);
      expect([for (final p in state.profiles) p.id], ['home']);
    });

    test('servers are pinged, sorted by it, and those without an answer offered for deletion', () async {
      await state.importLink('novra://home');
      await state.importLink('novra://far');
      await state.importLink('novra://slow');
      control.pingAnswers['far'] = {'id': 'far', 'reason': 'timeout', 'error': 'context deadline exceeded'};
      control.pingAnswers['slow'] = {'id': 'slow', 'ms': 900};
      await state.setPing(seconds: 3, parallel: 2);
      await state.ping();
      expect(control.pingAsked, {'ids': ['home', 'far', 'slow'], 'timeout_ms': 3000, 'parallel': 2});
      expect(state.pings['home']?.ms, 120);
      expect(state.pings['far']?.answered, isFalse);
      expect(state.timedOut, ['far']);
      await state.setSortBy('ping');
      expect([for (final p in state.localProfiles) p.id], ['home', 'slow', 'far']);
      await state.setSortBy('name');
      expect([for (final p in state.localProfiles) p.id], ['far', 'home', 'slow']);
      expect(control.prefs['servers.sort'], 'name');
      // A subscription's servers are not among them, whether they answer or not.
      await state.importLink('https://panel.example/sub/token#pin=00');
      control.pingAnswers['novra-c1-de'] = {'id': 'novra-c1-de', 'reason': 'timeout'};
      await state.ping();
      expect(state.pings['novra-c1-de']?.answered, isFalse);
      expect(state.timedOut, ['far']);
      await state.deleteProfiles(state.timedOut);
      expect([for (final p in state.profiles) p.id], ['home', 'slow', 'novra-c1-de', 'novra-c1-se']);
    });

    test('the tunnel is shared with a name and password, and no longer', () async {
      await state.setSharing(true);
      final socks5 = (control.settings['socks5'] as Map).cast<String, Object?>();
      final http = (control.settings['http'] as Map).cast<String, Object?>();
      expect(socks5['listen'], '0.0.0.0:10808');
      expect(http['listen'], '0.0.0.0:10809');
      expect(socks5['username'], 'novra');
      expect('${socks5['password']}', hasLength(12));
      expect(http['password'], socks5['password']);
      expect(state.sharing, isTrue);
      final was = state.sharePassword;
      await state.setSharing(true);
      expect(state.sharePassword, was);
      await state.setSharing(true, newPassword: true);
      expect(state.sharePassword, isNot(was));
      await state.setSharing(false);
      expect(state.sharing, isFalse);
      expect(control.settings.containsKey('http'), isFalse);
    });

    test('the device: IPv4 alone, the tunnel kept while switching, its DNS; and put back', () async {
      expect(state.ipv4Only, isFalse);
      expect(state.keepsTunnel, isTrue);
      await state.setIpv4Only(true);
      await state.setKeepsTunnel(false);
      await state.setTunnelDns(['tls://1.1.1.1']);
      final tun = (control.settings['tun'] as Map).cast<String, Object?>();
      expect(tun['ipv4_only'], isTrue);
      expect(tun['close_on_switch'], isTrue);
      expect(tun['dns'], ['tls://1.1.1.1']);
      expect(tun['enabled'], isTrue);
      await state.setKeepsTunnel(true);
      expect((control.settings['tun'] as Map).containsKey('close_on_switch'), isFalse);
      await state.resetDns();
      expect((control.settings['tun'] as Map).containsKey('dns'), isFalse);
      await state.resetGeo();
      expect(control.geoReset, isTrue);
    });

    test('a connection begun while everything is read again is not taken for ended', () async {
      await state.importLink('novra://home');
      final reading = state.refresh();
      await state.connect();
      expect(state.status.state, EngineState.connected);
      await reading;
      expect(state.status.state, EngineState.connected);
    });

    test('subscriptions are fetched by the name asked for, and on opening unless told not to', () async {
      expect(state.updateOnOpen, isTrue);
      await state.setSubscriptions(agent: ' v2rayNG/1.10.0 ');
      expect(control.settings['subscriptions'], {'on_open': true, 'user_agent': 'v2rayNG/1.10.0'});
      // Told not to, the engine has to be told, or it would again.
      await state.setSubscriptions(onOpen: false, agent: '');
      expect(control.settings['subscriptions'], {'on_open': false});
      expect(state.updateOnOpen, isFalse);
      await state.setSubscriptions(onOpen: true);
      expect(control.settings['subscriptions'], {'on_open': true});
      // Of an engine from before, which does not say, they are fetched too.
      state.settings.remove('subscriptions');
      expect(state.updateOnOpen, isTrue);
    });

    test('of what is set for the ways through a CDN, one part is put and the rest stays', () async {
      control.settings['cdn'] = {
        'addresses': ['192.0.2.80'],
        'newer': 'something this app does not show',
      };
      await state.refresh();
      await state.setCdn(names: ['a.example.test', 'b.example.test'], ttl: 7);
      expect(control.settings['cdn'], {
        'addresses': ['192.0.2.80'],
        'newer': 'something this app does not show',
        'names': ['a.example.test', 'b.example.test'],
        'ttl': 7,
      });
      await state.setCdnAddresses(const []);
      await state.setCdn(forms: ['oob', 'whole']);
      expect(control.settings['cdn'], {
        'newer': 'something this app does not show',
        'names': ['a.example.test', 'b.example.test'],
        'ttl': 7,
        'forms': ['oob', 'whole'],
      });
      expect(state.cdnAddresses, isEmpty);
      expect(state.cdnTtl, 7);
      await state.setCdn(split: 1, record: 9);
      expect((state.cdnSplit, state.cdnRecord), (1, 9));
      await state.setCdn(names: const [], ttl: 0, split: 0, record: 0, forms: const []);
      expect(control.settings['cdn'], {'newer': 'something this app does not show'});
    });

    test('a backup is saved, and taken beside the servers or in their place', () async {
      expect(await state.exportBackup(), isTrue);
      final name = control.saved.keys.single;
      expect(name, startsWith('novra-backup-'));
      expect(control.saved[name], contains('"novra_backup": 1'));
      await state.importLink('novra://other');
      final n = await state.importBackup(control.saved[name]!, replace: true);
      expect(n, 4);
      expect(control.backupAsked?['replace'], isTrue);
      expect(state.profiles.map((p) => p.id), isNot(contains('other')));
      await expectLater(state.importBackup('{"a": 1}', replace: false), throwsA(isA<ControlError>()));
      await expectLater(state.importBackup('not json', replace: false), throwsA(isA<ControlError>()));
    });
  });
}
