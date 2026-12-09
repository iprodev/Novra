// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/control.dart';
import 'package:novra/models.dart';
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
  Future<void> connect(String profile) async {}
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
}

void main() {
  test('a new engine is read: no profiles, the app\'s own settings', () async {
    final state = AppState(_Recorded({
      'engine.status': 'engine.status, new',
      'profiles.list': 'profiles.list, none',
      'settings.get': 'settings.get, new',
    }));
    await state.load();
    expect(state.status.state, EngineState.idle);
    expect(state.version, 'novra v0.0.0');
    expect(state.profiles, isEmpty);
    expect(state.chosen, '');
    expect(state.directs('iran'), isFalse);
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
    expect(state.directs('iran'), isTrue);
    expect(state.directs('private'), isFalse);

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
    await state.setDirect('private', true);
    final put = (control.sent['settings.put']!['settings'] as Map).cast<String, Object?>();
    expect((put['routing'] as Map)['direct'], ['iran', 'private']);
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
  });
}
