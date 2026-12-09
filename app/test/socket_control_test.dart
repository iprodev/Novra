// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/control.dart';
import 'package:novra/models.dart';
import 'package:novra/socket_control.dart';
import 'package:novra/state.dart';

import 'fake_control.dart' show engineAnswers;

/// An engine on a real Unix socket, answering as the core's control API
/// does: one JSON object to a line.
class SocketEngine {
  SocketEngine(this.path);

  final String path;
  ServerSocket? _server;
  final _peers = <Socket>[];
  final asked = <String>[];
  String state = 'idle';

  /// What the engine says to whoever connects, if it does not answer them.
  String? refusal;

  Future<void> start() async {
    _server = await ServerSocket.bind(InternetAddress(path, type: InternetAddressType.unix), 0);
    _server!.listen(_serve);
  }

  Map<String, Object?> get status => {
        ...(engineAnswers['engine.status, new'] as Map).cast<String, Object?>(),
        'state': state,
        'version': 'novrad test',
      };

  void _serve(Socket peer) {
    _peers.add(peer);
    peer.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      final request = (jsonDecode(line) as Map).cast<String, Object?>();
      final method = request['method'] as String;
      asked.add(method);
      if (refusal != null) {
        peer.write('${jsonEncode({
              'jsonrpc': '2.0',
              'id': request['id'],
              'error': {'code': 6, 'message': refusal},
            })}\n');
        peer.destroy();
        return;
      }
      final Object? result = switch (method) {
        'events.subscribe' || 'engine.status' => status,
        'profiles.list' => <Object?>[],
        'settings.get' => engineAnswers['settings.get, new'],
        'engine.connect' => <String, Object?>{},
        _ => null,
      };
      final answer = result == null
          ? {
              'jsonrpc': '2.0',
              'id': request['id'],
              'error': {'code': -32601, 'message': 'there is no method "$method"'},
            }
          : {'jsonrpc': '2.0', 'id': request['id'], 'result': result};
      peer.write('${jsonEncode(answer)}\n');
      if (method == 'engine.connect') {
        state = 'connected';
        tell({'status': status});
      }
    }, onError: (Object _) {});
  }

  /// A notification to everyone connected.
  void tell(Map<String, Object?> params) {
    for (final peer in _peers) {
      peer.write('${jsonEncode({'jsonrpc': '2.0', 'method': 'event', 'params': params})}\n');
    }
  }

  Future<void> stop() async {
    for (final peer in _peers) {
      peer.destroy();
    }
    _peers.clear();
    await _server?.close();
    _server = null;
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
  }
}

void main() {
  late Directory dir;
  late String socket;
  late SocketEngine engine;
  late SocketControl control;

  SocketControl controlFor({String? link}) => SocketControl(
        socketPath: socket,
        prefsFile: File('${dir.path}/config/novra-app/prefs.json'),
        version: '1.2.3',
        link: link,
        retryEvery: const Duration(milliseconds: 50),
      );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('nv');
    socket = '${dir.path}/s.sock';
    engine = SocketEngine(socket);
    control = controlFor(link: 'novra://from-the-start');
  });

  tearDown(() async {
    await control.close();
    await engine.stop();
    await dir.delete(recursive: true);
  });

  test('asks the engine over its socket, subscribed first', () async {
    await engine.start();
    final status = (await control.call('engine.status')) as Map;
    expect(status['state'], 'idle');
    expect(engine.asked, ['events.subscribe', 'engine.status']);
    await expectLater(
      control.call('no.such'),
      throwsA(isA<ControlError>().having((e) => e.code, 'code', -32601)),
    );
  });

  test('connects, and is told of the change', () async {
    await engine.start();
    final events = <Map<String, Object?>>[];
    control.events.listen(events.add);
    await control.connect('warp');
    await pumpEventQueue();
    expect(engine.asked, contains('engine.connect'));
    expect(events.where((e) => e['status'] is Map).map((e) => (e['status'] as Map)['state']), contains('connected'));
  });

  test('says when nothing answers, and what starts the engine', () async {
    await expectLater(
      control.call('engine.status'),
      throwsA(isA<ControlError>()
          .having((e) => e.code, 'code', ControlError.noEngine)
          .having((e) => e.message, 'message', contains('systemctl enable --now novrad'))),
    );
  });

  test('passes on the engine\'s refusal, with what would let this user in', () async {
    engine.refusal = 'this engine serves root and the members of the group novra, and you are not one; '
        'to let them in: sudo usermod -aG novra you';
    await engine.start();
    await expectLater(
      control.call('engine.status'),
      throwsA(isA<ControlError>()
          .having((e) => e.code, 'code', ControlError.notAllowed)
          .having((e) => e.message, 'message', contains('usermod -aG novra you'))),
    );
    // Let in, the next try is answered.
    engine.refusal = null;
    expect(((await control.call('engine.status')) as Map)['state'], 'idle');
  });

  test('says when the engine goes away, and when it is back', () async {
    await engine.start();
    final state = AppState(control);
    await state.load();
    expect(state.loaded, isTrue);
    await control.connect('warp');
    await pumpEventQueue();
    expect(state.status.state, EngineState.connected);

    await engine.stop();
    await _until(() => state.unreachable != null);
    expect(state.status.state, EngineState.idle);

    engine = SocketEngine(socket)..state = 'connected';
    await engine.start();
    await _until(() => state.unreachable == null && state.status.state == EngineState.connected);
  });

  test('keeps its own settings in a file, and the link it was started with', () async {
    expect(await control.pref('language'), isNull);
    await control.setPref('language', 'en');
    await control.setPref('other', 'x');
    expect(await controlFor().pref('language'), 'en');
    expect(jsonDecode(File('${dir.path}/config/novra-app/prefs.json').readAsStringSync()), {'language': 'en', 'other': 'x'});

    expect(await control.initialLink(), 'novra://from-the-start');
    expect(await control.initialLink(), isNull);
    expect(await control.appVersion(), '1.2.3');
    expect(SocketControl.linkIn(['--x', 'novra://a', 'novra://b']), 'novra://a');
    expect(SocketControl.linkIn(['https://a']), isNull);
  });
}

/// Waits for a condition the event loop brings about.
Future<void> _until(bool Function() done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) fail('it did not happen in time');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
