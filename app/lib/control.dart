// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';

/// What the app asks of the engine and of the device it runs on.
///
/// The engine is reached through its control API (docs/control-api.md):
/// [call] runs one method. On a phone, connecting and disconnecting go
/// through the phone instead, because it has to be asked for the VPN
/// first ([PlatformControl]); on a computer the engine is the system's
/// service and is asked directly (SocketControl).
abstract class Control {
  /// Runs one method of the control API and returns its result.
  Future<Object?> call(String method, [Map<String, Object?>? params]);

  /// The engine's events: `{status: ...}` for a change of state,
  /// `{log: ...}` for a line of its log, and `{link: ...}` when the app is
  /// opened with a novra:// link.
  Stream<Map<String, Object?>> get events;

  /// Asks the phone for the VPN, if it was not allowed yet, and connects
  /// the profile: over its way [way] first, where a ping found one.
  Future<void> connect(String profile, {int? way});

  Future<void> disconnect();

  /// What the app remembers about itself, such as its language.
  Future<String?> pref(String key);
  Future<void> setPref(String key, String value);

  /// The link the app was opened with, if it was opened with one.
  Future<String?> initialLink();

  /// The app's own version, which is not its engine's: the engine is the
  /// core, and says its own version in its status.
  Future<String> appVersion();

  /// The processor the phone's apps are built for first (arm64-v8a, say),
  /// for the download of a newer app; empty on a computer.
  Future<String> abi();

  /// The country the phone is in, by its two-letter code, as its mobile
  /// network or SIM says; "" where there is none to ask.
  Future<String> country();

  /// Opens a web page, or a file to download, with the device's browser.
  Future<void> openUrl(String url);

  /// The phone's apps, which may be chosen to go through the tunnel or
  /// not. A computer has none to choose: there the tunnel is the system's.
  Future<List<PhoneApp>> apps();

  /// Reads a QR code with the camera, saying [prompt] while it looks; the
  /// code's text, or null when the user went back.
  Future<String?> scanQr(String prompt);

  /// Reads the QR code in a picture the user picks; null when none was
  /// picked, [ControlError.noQr] when none could be read in it.
  Future<String?> qrInPicture();

  /// Saves text, of [type], in a file the user names where they choose,
  /// [name] the name offered; false when they went back.
  Future<bool> saveFile(String name, String text, {String type = 'application/json'});

  /// The text of a file the user picks; null when none was picked,
  /// [ControlError.noFiles] where there is nothing to pick one with.
  Future<String?> openFile();

  /// The device's own IPv4 addresses on the networks other devices can
  /// reach it on, each with its interface's name: "192.168.1.23 wlan0".
  Future<List<String>> addresses();

  /// Opens the phone's VPN settings, where Novra can be made the VPN that
  /// is always on.
  Future<void> openVpnSettings();

  /// Whether the phone took the VPN from Novra since it last connected: "other"
  /// where another VPN has its place, "off" where none does, "" where it did
  /// not. The events tell of a change too, as `{taken: ...}`.
  Future<String> vpnTaken();

  /// Makes the engine that comes with the app the computer's service, or
  /// puts it in place of an older one, asking for the computer's password
  /// (macOS and Windows); throws [ControlError] where it cannot.
  Future<void> installEngine();
}

/// An error the control API answered with, or one of the phone's.
class ControlError implements Exception {
  ControlError(this.code, this.message);

  /// The API's code (docs/control-api.md), or [denied] when the user did
  /// not allow the VPN.
  final int code;
  final String message;

  static const denied = -1;

  /// The camera may not be used, or there is none.
  static const noCamera = -2;

  /// No QR code could be read in the picture.
  static const noQr = -3;

  /// The phone has nothing to pick a picture with.
  static const noPictures = -4;

  /// There is nothing to pick a file with.
  static const noFiles = -5;
  static const notFound = 1;

  /// The engine is in no state for this: a search for resolvers runs.
  static const busy = 3;
  static const invalid = 4;

  /// No engine answers: on a computer, the service is not running.
  static const noEngine = 5;

  /// The engine does not answer this user, or not for this.
  static const notAllowed = 6;

  @override
  String toString() => message;
}

/// The control that talks to the Kotlin side of the app.
class PlatformControl implements Control {
  static const _methods = MethodChannel('novra/control');
  static const _events = EventChannel('novra/events');

  Stream<Map<String, Object?>>? _stream;

  Future<T?> _invoke<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _methods.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      throw errorOf(e.code, e.message);
    }
  }

  /// Turns what the Kotlin side reports into a [ControlError]. An error of
  /// the API comes with the code "api" and the API's own error as JSON.
  static ControlError errorOf(String code, String? message) {
    if (code == 'api' && message != null) {
      try {
        final body = jsonDecode(message);
        if (body is Map && body['code'] is int) {
          return ControlError(body['code'] as int, '${body['message'] ?? ''}');
        }
      } on FormatException {
        // Not the API's: said as it is.
      }
    }
    switch (code) {
      case 'vpn_denied':
        return ControlError(ControlError.denied, message ?? '');
      case 'no_camera':
        return ControlError(ControlError.noCamera, message ?? '');
      case 'no_qr':
        return ControlError(ControlError.noQr, message ?? '');
      case 'no_pictures':
        return ControlError(ControlError.noPictures, message ?? '');
    }
    return ControlError(-32603, message ?? code);
  }

  @override
  Future<Object?> call(String method, [Map<String, Object?>? params]) async {
    final result = await _invoke<String>('call', {
      'method': method,
      'params': params == null ? '' : jsonEncode(params),
    });
    return result == null || result.isEmpty ? null : jsonDecode(result);
  }

  @override
  Stream<Map<String, Object?>> get events =>
      _stream ??= _events.receiveBroadcastStream().map((event) {
        final decoded = jsonDecode(event as String);
        return (decoded as Map).cast<String, Object?>();
      });

  @override
  Future<void> connect(String profile, {int? way}) => _invoke<void>('connect', {'profile': profile, 'way': ?way});

  @override
  Future<void> disconnect() => _invoke<void>('disconnect');

  @override
  Future<String?> pref(String key) => _invoke<String>('pref.get', {'key': key});

  @override
  Future<void> setPref(String key, String value) =>
      _invoke<void>('pref.set', {'key': key, 'value': value});

  @override
  Future<String?> initialLink() => _invoke<String>('initialLink');

  @override
  Future<String> appVersion() async => await _invoke<String>('appVersion') ?? '';

  @override
  Future<String> abi() async => await _invoke<String>('abi') ?? '';

  @override
  Future<String> country() async => await _invoke<String>('country') ?? '';

  @override
  Future<void> openUrl(String url) => _invoke<void>('openUrl', {'url': url});

  @override
  Future<List<PhoneApp>> apps() async {
    final list = jsonDecode(await _invoke<String>('apps.list') ?? '[]') as List;
    return [
      for (final app in list)
        if (app is Map) PhoneApp.fromJson(app.cast<String, Object?>()),
    ];
  }

  @override
  Future<String?> scanQr(String prompt) => _invoke<String>('qr.scan', {'prompt': prompt});

  @override
  Future<String?> qrInPicture() => _invoke<String>('qr.picture');

  @override
  Future<bool> saveFile(String name, String text, {String type = 'application/json'}) async =>
      await _invoke<bool>('file.save', {'name': name, 'text': text, 'type': type}) ?? false;

  @override
  Future<String?> openFile() => _invoke<String>('file.open');

  @override
  Future<List<String>> addresses() async => [for (final a in jsonDecode(await _invoke<String>('net.addresses') ?? '[]') as List) '$a'];

  @override
  Future<void> openVpnSettings() => _invoke<void>('vpn.settings');

  @override
  Future<String> vpnTaken() async => await _invoke<String>('vpn.taken') ?? '';

  // The engine is in the app.
  @override
  Future<void> installEngine() async {}
}
