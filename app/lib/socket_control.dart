// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'control.dart';
import 'models.dart';

/// The control on a computer. There the engine is the system's service,
/// novrad, and this app is its user's: it reaches the engine over the
/// engine's control socket (docs/control-api.md in NovraCore), as the
/// command line does, and the engine decides who it answers.
class SocketControl implements Control {
  SocketControl({
    required this.socketPath,
    required this.prefsFile,
    required this._version,
    this._link,
    Stream<String>? links,
    this.retryEvery = const Duration(seconds: 2),
  }) {
    links?.listen((link) {
      if (!_events.isClosed) _events.add({'link': link});
    });
  }

  /// Where the system's engine answers (packaging/linux in NovraCore).
  static const systemSocket = '/run/novra/novrad.sock';

  /// The control of this computer's engine: at NOVRA_SOCKET if it is set,
  /// at [systemSocket] if not; with the app's own settings in its user's
  /// configuration directory, and the link it was started with, if any.
  factory SocketControl.forThisComputer(List<String> args, {Stream<String>? links}) {
    final env = Platform.environment;
    final config = env['XDG_CONFIG_HOME'] ?? '${env['HOME'] ?? '.'}/.config';
    return SocketControl(
      socketPath: env['NOVRA_SOCKET'] ?? systemSocket,
      prefsFile: File('$config/novra-app/prefs.json'),
      version: const String.fromEnvironment('NOVRA_APP_VERSION'),
      link: linkIn(args),
      links: links,
    );
  }

  /// The novra:// link among a program's arguments, if there is one.
  static String? linkIn(List<String> args) {
    for (final arg in args) {
      if (arg.startsWith('novra://')) return arg;
    }
    return null;
  }

  final String socketPath;
  final File prefsFile;
  final String _version;
  String? _link;

  /// How long to wait before trying the engine again once it went away.
  final Duration retryEvery;

  final _events = StreamController<Map<String, Object?>>.broadcast();
  Future<_Connection>? _connection;
  Timer? _retry;
  bool _closed = false;
  bool _lost = false;

  /// The connection to the engine, made if there is none. One that cannot
  /// be made is said as a [ControlError]: code 5 when nothing answers,
  /// or the engine's own refusal (code 6) with what would let this user
  /// in.
  Future<_Connection> _connect() {
    final pending = _connection;
    if (pending != null) return pending;
    final made = _open();
    _connection = made;
    made.then((_) {}, onError: (Object _) {
      if (identical(_connection, made)) _connection = null;
    });
    return made;
  }

  Future<_Connection> _open() async {
    final Socket socket;
    try {
      socket = await Socket.connect(InternetAddress(socketPath, type: InternetAddressType.unix), 0)
          .timeout(const Duration(seconds: 5));
    } on SocketException catch (e) {
      throw ControlError(ControlError.noEngine, _unreachable(e));
    } on TimeoutException {
      throw ControlError(ControlError.noEngine, 'The engine does not answer at $socketPath.');
    }
    final connection = _Connection(socket, onEvent: _tell, onClosed: _closedBy);
    // Subscribed first, so that no change of state falls between what
    // is read and what is told; and the first answer says whether the
    // engine answers this user at all.
    final Object? status;
    try {
      status = await connection.call('events.subscribe', null);
    } catch (_) {
      connection.close();
      rethrow;
    }
    connection.established = true;
    _tell({'status': status});
    if (_lost) {
      _lost = false;
      _tell({'engine': 'back'});
    }
    return connection;
  }

  void _tell(Map<String, Object?> event) {
    if (!_events.isClosed) _events.add(event);
  }

  /// What a failed connection to the socket means for the user.
  String _unreachable(SocketException e) {
    final code = e.osError?.errorCode;
    // ENOENT, ECONNREFUSED: no engine; EACCES: not open to this user.
    if (code == 13) {
      return 'This user may not reach the engine at $socketPath.';
    }
    return 'The engine is not running: nothing answers at $socketPath. '
        'Start it with: sudo systemctl enable --now novrad';
  }

  /// The connection ended: what waits for it is told, the screens are
  /// told, and the engine is looked for again.
  void _closedBy(_Connection connection, String why) {
    // One that was never made is said by the call that made it.
    if (_closed || !connection.established) return;
    _connection = null;
    _lost = true;
    _tell({'engine': 'gone', 'error': why});
    _retryLater();
  }

  void _retryLater() {
    _retry?.cancel();
    _retry = Timer(retryEvery, () async {
      if (_closed || _connection != null) return;
      try {
        await _connect();
      } catch (_) {
        _retryLater();
      }
    });
  }

  @override
  Future<Object?> call(String method, [Map<String, Object?>? params]) async {
    final connection = await _connect();
    return connection.call(method, params);
  }

  @override
  Stream<Map<String, Object?>> get events => _events.stream;

  @override
  Future<void> connect(String profile, {int? way}) => call('engine.connect', {'profile': profile, 'way': ?way});

  @override
  Future<void> disconnect() => call('engine.disconnect');

  @override
  Future<String?> pref(String key) async {
    final prefs = await _readPrefs();
    final value = prefs[key];
    return value is String ? value : null;
  }

  @override
  Future<void> setPref(String key, String value) async {
    final prefs = await _readPrefs();
    prefs[key] = value;
    await prefsFile.parent.create(recursive: true);
    // Written whole and then put in place, so that a crash leaves the
    // old file or the new one.
    final next = File('${prefsFile.path}.new');
    await next.writeAsString(const JsonEncoder.withIndent('  ').convert(prefs));
    await next.rename(prefsFile.path);
  }

  Future<Map<String, Object?>> _readPrefs() async {
    try {
      final decoded = jsonDecode(await prefsFile.readAsString());
      if (decoded is Map) return decoded.cast<String, Object?>();
    } on FileSystemException {
      // None yet.
    } on FormatException {
      // Unreadable: started again.
    }
    return {};
  }

  @override
  Future<String?> initialLink() async {
    final link = _link;
    _link = null;
    return link;
  }

  @override
  Future<String> appVersion() async => _version;

  @override
  Future<String> abi() async => '';

  // A computer has no mobile network to say where it is.
  @override
  Future<String> country() async => '';

  @override
  Future<void> openUrl(String url) async {
    try {
      await Process.run('xdg-open', [url]);
    } on ProcessException {
      // No browser to open it with: the page is in the settings to copy.
    }
  }

  // What only a phone has: the screens that would ask for it are not
  // shown on a computer.
  @override
  Future<List<PhoneApp>> apps() async => const [];

  @override
  Future<String?> scanQr(String prompt) async => throw ControlError(ControlError.noCamera, 'not on a computer');

  @override
  Future<String?> qrInPicture() async => throw ControlError(ControlError.noPictures, 'not on a computer');

  /// Saved in the Downloads folder, or the home folder where there is
  /// none.
  @override
  Future<bool> saveFile(String name, String text) async {
    final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? '.';
    final downloads = Directory('$home${Platform.pathSeparator}Downloads');
    final dir = downloads.existsSync() ? downloads.path : home;
    await File('$dir${Platform.pathSeparator}$name').writeAsString(text);
    return true;
  }

  /// Picked with the desktop's own dialog, where it has zenity.
  @override
  Future<String?> openFile() async {
    try {
      final picked = await Process.run('zenity', ['--file-selection']);
      if (picked.exitCode != 0) return null;
      final path = '${picked.stdout}'.trim();
      return path.isEmpty ? null : await File(path).readAsString();
    } on ProcessException {
      throw ControlError(ControlError.noFiles, 'no way to pick a file here');
    }
  }

  @override
  Future<List<String>> addresses() async => [
        for (final nif in await NetworkInterface.list(type: InternetAddressType.IPv4))
          if (!nif.name.startsWith('novra') && !nif.name.startsWith('tun'))
            for (final a in nif.addresses)
              if (!a.isLoopback && !a.isLinkLocal) '${a.address} ${nif.name}',
      ];

  @override
  Future<void> openVpnSettings() async {}

  /// Lets go of the engine, which goes on as it was.
  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    final pending = _connection;
    _connection = null;
    if (pending != null) {
      try {
        (await pending).close();
      } catch (_) {
        // It was never made.
      }
    }
    await _events.close();
  }
}

/// One connection to the control socket: requests out, answers and
/// notifications in, one JSON object to a line.
class _Connection {
  _Connection(this._socket, {required this.onEvent, required this.onClosed}) {
    _socket.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter()).listen(
          _receive,
          onError: (Object e) => _end('the connection to the engine failed: $e'),
          onDone: () => _end('the engine closed the connection'),
          cancelOnError: true,
        );
  }

  final Socket _socket;
  final void Function(Map<String, Object?> event) onEvent;
  final void Function(_Connection connection, String why) onClosed;
  final _waiting = <int, Completer<Object?>>{};
  int _next = 1;
  bool _ended = false;

  /// Whether the engine took this connection: it answered the first
  /// thing asked.
  bool established = false;

  Future<Object?> call(String method, Map<String, Object?>? params) {
    if (_ended) {
      return Future.error(ControlError(ControlError.noEngine, 'The engine went away.'));
    }
    final id = _next++;
    final answer = Completer<Object?>();
    _waiting[id] = answer;
    final request = {'jsonrpc': '2.0', 'id': id, 'method': method, 'params': ?params};
    _socket.write('${jsonEncode(request)}\n');
    return answer.future;
  }

  void _receive(String line) {
    if (line.trim().isEmpty) return;
    final Object? message;
    try {
      message = jsonDecode(line);
    } on FormatException {
      return;
    }
    if (message is! Map) return;
    if (message['method'] == 'event') {
      final params = message['params'];
      if (params is Map) onEvent(params.cast<String, Object?>());
      return;
    }
    final id = message['id'];
    final answer = id is int ? _waiting.remove(id) : null;
    final error = message['error'];
    if (answer == null) {
      // An answer to no one: the engine's refusal, which it sends to the
      // first thing asked, may come with no number it knows.
      if (error is Map && _waiting.isNotEmpty) {
        final first = _waiting.keys.first;
        _waiting.remove(first)!.completeError(_errorOf(error));
      }
      return;
    }
    if (error is Map) {
      answer.completeError(_errorOf(error));
    } else {
      answer.complete(message['result']);
    }
  }

  static ControlError _errorOf(Map<dynamic, dynamic> error) {
    final code = error['code'];
    return ControlError(code is int ? code : -32603, '${error['message'] ?? ''}');
  }

  void _end(String why) {
    if (_ended) return;
    _ended = true;
    for (final answer in _waiting.values) {
      answer.completeError(ControlError(ControlError.noEngine, 'The engine went away: $why.'));
    }
    _waiting.clear();
    _socket.destroy();
    onClosed(this, why);
  }

  void close() {
    _ended = true;
    _socket.destroy();
  }
}
