// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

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
  /// the profile.
  Future<void> connect(String profile);

  Future<void> disconnect();

  /// What the app remembers about itself, such as its language.
  Future<String?> pref(String key);
  Future<void> setPref(String key, String value);

  /// The link the app was opened with, if it was opened with one.
  Future<String?> initialLink();

  /// The app's own version, which is not its engine's: the engine is the
  /// core, and says its own version in its status.
  Future<String> appVersion();
}

/// An error the control API answered with, or one of the phone's.
class ControlError implements Exception {
  ControlError(this.code, this.message);

  /// The API's code (docs/control-api.md), or [denied] when the user did
  /// not allow the VPN.
  final int code;
  final String message;

  static const denied = -1;
  static const notFound = 1;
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
    if (code == 'vpn_denied') {
      return ControlError(ControlError.denied, message ?? '');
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
  Future<void> connect(String profile) =>
      _invoke<void>('connect', {'profile': profile});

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
}
