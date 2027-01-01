// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/control.dart';
import 'package:novra/models.dart';
import 'package:novra/rules.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

/// An engine that gives the real engine's answers, word for word, as its
/// own test wrote them down (mobile/contract_test.go in the core).
class _Recorded implements Control {
  _Recorded(this.names);

  /// Which recorded answer each method gets.
  final Map<String, String> names;
  final _events = StreamController<Map<String, Object?>>.broadcast(sync: true);
  final sent = <String, Map<String, Object?>?>{};

  void emit(String name) => _events.add((_fresh(name) as Map).cast<String, Object?>());

  static Object? _fresh(String name) {
    if (!engineAnswers.containsKey(name)) throw StateError('the engine recorded no answer called "$name"');
    return jsonDecode(jsonEncode(engineAnswers[name]));
  }

  @override
  Future<Object?> call(String method, [Map<String, Object?>? params]) async {
    sent[method] = params;
    return _fresh(names[method] ?? method);
  }

  @override
  Stream<Map<String, Object?>> get events => _events.stream;
  @override
  Future<void> connect(String profile, {int? way}) async {}
  @override
  Future<void> disconnect() async {}
  @override
  Future<String?> pref(String key) async => null;
  @override
  Future<void> setPref(String key, String value) async {}
  @override
  Future<String?> initialLink() async => null;
  @override
  Future<String> appVersion() async => '1.2.3';
  @override
  Future<String> abi() async => '';
  @override
  Future<String> country() async => 'ir';
  @override
  Future<void> openUrl(String url) async {}
  @override
  Future<List<PhoneApp>> apps() async => const [];
  @override
  Future<String?> scanQr(String prompt) async => null;
  @override
  Future<String?> qrInPicture() async => null;
  @override
  Future<bool> saveFile(String name, String text, {String type = 'application/json'}) async => true;
  @override
  Future<String?> openFile() async => null;
  @override
  Future<List<String>> addresses() async => const [];
  @override
  Future<void> openVpnSettings() async {}
  @override
  Future<String> vpnTaken() async => '';

  @override
  Future<void> installEngine() async {}
}

void main() {
  test('how a profile\'s ways through a CDN begin is read, with where each comes from', () async {
    final now = await AppState(_Recorded({})).cdnNow('edge');
    expect((now.decoys, now.disorders), (true, true));
    expect(now.forms, helloForms);
    expect(now.names, isNotEmpty);
    final server = now.servers.single;
    expect(server.host, 'cdn.example.test');
    expect(server.names, ['a.example.test', 'b.example.test']);
    expect(server.ttl, 7);
    expect((server.split, server.record), (3, 5));
    expect((server.splitFrom, server.recordFrom), ('panel', 'initial'));
    expect((now.split, now.record), (2, 5));
    expect(server.clean, ['192.0.2.80']);
    expect(server.forms, ['whole', 'oob']);
    expect((server.namesFrom, server.ttlFrom, server.formsFrom), ('panel', 'panel', 'user'));
    expect((server.shown, server.stops), ('a.example.test', false));
  });

  test('a new engine is read: no profiles, the app\'s own settings', () async {
    final control = _Recorded({
      'engine.status': 'engine.status, new',
      'profiles.list': 'profiles.list, none',
      'settings.get': 'settings.get, new',
    });
    final state = AppState(control);
    await state.load();
    expect(state.status.state, EngineState.idle);
    expect(state.version, 'novra v0.0.0');
    expect(state.profiles, isEmpty);
    expect(state.chosen, '');
    // A new install starts with the usual rules: the home network and the
    // phone's country, directly; Iran's list is one the engine has.
    final put = (control.sent['settings.put']!['settings'] as Map).cast<String, Object?>();
    expect((put['routing'] as Map)['rules'], [
      {
        'list': ['private'],
        'action': 'direct',
      },
      {
        'list': ['ir'],
        'action': 'direct',
      },
    ]);
  });

  test('an engine with a profile is read, and what it tells without being asked', () async {
    final control = _Recorded({'engine.status': 'engine.status, new'});
    final state = AppState(control);
    await state.load();
    expect(state.profiles.single.id, 'home');
    expect(state.profiles.single.name, 'Home');
    expect(state.profiles.single.chains, [
      ['fake', 'direct'],
      ['fake', 'direct'],
    ]);
    expect(state.chosen, 'home');
    // The direct list the app wrote before is a rule now, at the end.
    final folded = (control.sent['settings.put']!['settings'] as Map).cast<String, Object?>();
    expect(folded['routing'], {
      'rules': [
        {
          'list': ['ir'],
          'action': 'direct',
        },
      ],
    });

    control.emit('event, connected');
    expect(state.status.state, EngineState.connected);
    expect(state.status.profile, 'home');
    expect(state.status.name, 'Home');
    expect(stagesOf(state.status.chain), ['fake-a', 'direct']);
    expect(state.status.sent, 1536);
    expect(state.status.received, 5242880);

    control.emit('event, log');
    expect(state.log.single.level, 'INFO');
    expect(state.log.single.time, '03:04:05');
    expect(state.log.single.text, startsWith('connected'));
    expect(state.log.single.text, contains('tun=novra0'));

    // What the screen changes goes back whole, in the shape it came in.
    await state.setRules([const RouteRule(kind: RuleKind.home, action: RuleAction.direct)]);
    final put = (control.sent['settings.put']!['settings'] as Map).cast<String, Object?>();
    expect((put['routing'] as Map)['rules'], [
      {
        'list': ['private'],
        'action': 'direct',
      },
    ]);
    final before = (engineAnswers['settings.get'] as Map).cast<String, Object?>();
    expect(put.keys.toSet(), before.keys.toSet());
    expect(put['tun'], before['tun']);
    expect(put['health'], before['health']);

    expect(await state.linkOf('home'), 'novra://a-link');
  });

  test('the status when connected is read', () {
    final status = EngineStatus.fromJson((engineAnswers['engine.status, connected'] as Map).cast<String, Object?>());
    expect(status.state, EngineState.connected);
    expect(status.chain, 'fake-a > direct');
  });

  test('the ways being tried while connecting are read', () {
    final event = (engineAnswers['event, trying'] as Map).cast<String, Object?>();
    final status = EngineStatus.fromJson((event['status'] as Map).cast<String, Object?>());
    expect(status.state, EngineState.connecting);
    expect(status.chain, '');
    expect(status.trying, ['fake > direct']);
    // A status that tries nothing has none.
    final idle = EngineStatus.fromJson((engineAnswers['engine.status, new'] as Map).cast<String, Object?>());
    expect(idle.trying, isEmpty);
  });

  test('what goes wrong is read with the engine\'s own code', () {
    final failure = (engineAnswers['error, no such profile'] as Map).cast<String, Object?>();
    final error = PlatformControl.errorOf('api', jsonEncode(failure));
    expect(error.code, ControlError.notFound);
    expect(error.message, contains('no such profile'));
    final noDns = (engineAnswers['error, scan of a profile with no DNS tunnel'] as Map).cast<String, Object?>();
    expect(PlatformControl.errorOf('api', jsonEncode(noDns)).code, ControlError.invalid);
    // And the phone's own, for the camera and pictures.
    expect(PlatformControl.errorOf('no_camera', 'the camera was not allowed').code, ControlError.noCamera);
    expect(PlatformControl.errorOf('no_qr', null).code, ControlError.noQr);
  });

  test('a search for resolvers is started, and read as the engine tells of it', () async {
    final control = _Recorded({'engine.status': 'engine.status, new'});
    final state = AppState(control);
    await state.load();
    await state.findResolvers('tunnel');
    expect(control.sent['scan.start'], {'profile': 'tunnel', 'keep': true});
    expect(state.search!.searching, isTrue);

    // The user's own two resolvers are candidates too.
    control.emit('event, scan begins');
    expect(state.search!.profile, 'tunnel');
    expect(state.search!.total, 5);
    expect(state.search!.found, isEmpty);

    control.emit('event, scan done');
    expect(state.search!.searching, isFalse);
    expect(state.search!.state, 'done');
    expect(state.search!.done, 5);
    expect(state.search!.found.single.resolver, '192.0.2.53:53');
    expect(state.search!.found.single.rttMs, 12);
    expect(state.search!.found.single.service, '192.0.2.53');

    await state.stopSearch();
    expect(control.sent.containsKey('scan.cancel'), isTrue);
  });

  test('how the resolvers fare is read as the engine answers, each with its service', () async {
    final control = _Recorded({'engine.status': 'engine.status, new'});
    final state = AppState(control);
    await state.load();
    final health = await state.resolverHealth();
    expect(health.length, 2);
    expect(health.first.address, '192.0.2.53:53');
    expect(health.first.service, '192.0.2.53');
    expect(health.first.alive, isTrue);
    expect(health.first.banned, isFalse);
    expect(health.last.service, '192.0.2.54');
    expect(health.last.bannedUntil, 0);
  });

  test('a speed test is read as the engine answers it, and what it refuses with', () async {
    final control = _Recorded({'engine.status': 'engine.status, new'});
    final state = AppState(control);
    await state.load();
    final r = await state.speed();
    expect(control.sent['engine.speed'], isNull);
    expect(r.chain, 'fake-a > direct');
    expect(r.colo, 'FRA');
    expect(r.latencyMs, 180);
    expect(r.jitterMs, 14);
    expect(r.downBps, 4200000);
    expect(r.upBps, 1300000);
    expect(r.downBytes, 4194304);
    expect(r.upBytes, 1048576);
    expect(r.downError, isEmpty);
    final notConnected = (engineAnswers['error, speed test with nothing connected'] as Map).cast<String, Object?>();
    expect(PlatformControl.errorOf('api', jsonEncode(notConnected)).code, ControlError.busy);
    final notMasque = (engineAnswers['error, faster way for a chain that is not WARP over MASQUE'] as Map).cast<String, Object?>();
    expect(PlatformControl.errorOf('api', jsonEncode(notMasque)).code, ControlError.invalid);
  });

  test('a faster way is read as the engine documents it', () {
    final r = FasterResult.fromJson({
      'chain': 0,
      'way': '162.159.198.2:443, with the server name, the ClientHello in pieces',
      'way_ms': 640,
      'fastest': '162.159.199.243:443, with the server name, the ClientHello whole',
      'fastest_ms': 120,
      'tried': 17,
      'answered': 9,
      'moved': true,
    });
    expect(r.moved, isTrue);
    expect(r.wayMs, 640);
    expect(r.fastestMs, 120);
    expect(r.tried, 17);
    expect(r.answered, 9);
    expect(r.error, isEmpty);
    expect(fasterWayFor('warp-masque-h2 > direct'), isTrue);
    expect(fasterWayFor('warp-masque > direct'), isTrue);
    expect(fasterWayFor('warp-wg > direct'), isFalse);
    expect(fasterWayFor('warp-masque > relay > noise-kcp > dns > dns'), isFalse);
  });
}
