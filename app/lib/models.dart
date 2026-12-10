// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';
import 'dart:typed_data';

/// The states of the engine, as the control API names them.
enum EngineState {
  idle,
  connecting,
  connected,
  reconnecting,
  disconnecting,
  failed;

  static EngineState parse(Object? name) => EngineState.values.firstWhere(
        (s) => s.name == name,
        orElse: () => EngineState.idle,
      );

  /// Whether the engine is on its way to a connection, or has one.
  bool get busy => this != idle && this != failed;
}

/// The engine's status (docs/control-api.md).
class EngineStatus {
  const EngineStatus({
    this.state = EngineState.idle,
    this.profile = '',
    this.name = '',
    this.chain = '',
    this.trying = const [],
    this.error = '',
    this.sent = 0,
    this.received = 0,
    this.direct = 0,
    this.blocked = 0,
  });

  factory EngineStatus.fromJson(Map<String, Object?> json) => EngineStatus(
        state: EngineState.parse(json['state']),
        profile: '${json['profile'] ?? ''}',
        name: '${json['name'] ?? ''}',
        chain: '${json['chain'] ?? ''}',
        trying: [
          for (final c in (json['trying'] is List ? json['trying'] as List : const [])) '$c',
        ],
        error: '${json['error'] ?? ''}',
        sent: _int(json['bytes_sent']),
        received: _int(json['bytes_received']),
        direct: _int(json['direct']),
        blocked: _int(json['blocked']),
      );

  final EngineState state;
  final String profile;
  final String name;

  /// The chain in use, top down: "warp-wg > direct".
  final String chain;

  /// The chains being tried while the engine connects, in the profile's
  /// order and in the form of [chain]: the ways that do not get in each
  /// other's way are tried side by side.
  final List<String> trying;
  final String error;
  final int sent;
  final int received;
  final int direct;
  final int blocked;

  /// This status with the counts of another: what was carried, and what
  /// the rules sent past the tunnel or refused.
  EngineStatus withCountsOf(EngineStatus other) => EngineStatus(
        state: state,
        profile: profile,
        name: name,
        chain: chain,
        trying: trying,
        error: error,
        sent: other.sent,
        received: other.received,
        direct: other.direct,
        blocked: other.blocked,
      );

  bool sameCountsAs(EngineStatus other) =>
      sent == other.sent && received == other.received && direct == other.direct && blocked == other.blocked;

  static int _int(Object? v) => v is num ? v.toInt() : 0;
}

/// A profile as profiles.list returns it: no options, so no keys.
class ProfileSummary {
  const ProfileSummary({required this.id, required this.name, this.chains = const []});

  factory ProfileSummary.fromJson(Map<String, Object?> json) => ProfileSummary(
        id: '${json['id'] ?? ''}',
        name: '${json['name'] ?? ''}',
        chains: [
          for (final chain in (json['chains'] as List? ?? const [])) stagesOf('$chain'),
        ],
      );

  final String id;
  final String name;

  /// The stage names of each chain, top down. The engine writes a chain
  /// as it writes the one in use: "warp-wg > direct".
  final List<List<String>> chains;
}

/// The stages of a chain written as the status writes it.
List<String> stagesOf(String chain) => [
      for (final stage in chain.split('>'))
        if (stage.trim().isNotEmpty) stage.trim(),
    ];

/// A line of the engine's log.
class LogLine {
  const LogLine({required this.time, required this.level, required this.text});

  factory LogLine.fromJson(Map<String, Object?> json) {
    final rest = <String>[];
    json.forEach((key, value) {
      if (key != 'time' && key != 'level' && key != 'msg') rest.add('$key=$value');
    });
    final time = '${json['time'] ?? ''}';
    return LogLine(
      // The time of day is enough on a phone's screen.
      time: time.length >= 19 ? time.substring(11, 19) : time,
      level: '${json['level'] ?? ''}',
      text: ['${json['msg'] ?? ''}', ...rest].join('  '),
    );
  }

  final String time;
  final String level;
  final String text;

  @override
  String toString() => '$time $level $text';
}

/// A search for resolvers that carry a profile's DNS tunnel, as the
/// engine tells of it (the `scan` events of docs/control-api.md).
class ResolverSearch {
  const ResolverSearch({
    required this.profile,
    this.chain = 0,
    this.state = 'searching',
    this.done = 0,
    this.total = 0,
    this.found = const [],
    this.error = '',
  });

  factory ResolverSearch.fromJson(Map<String, Object?> json) => ResolverSearch(
        profile: '${json['profile'] ?? ''}',
        chain: json['chain'] is num ? (json['chain'] as num).toInt() : 0,
        state: '${json['state'] ?? ''}',
        done: json['done'] is num ? (json['done'] as num).toInt() : 0,
        total: json['total'] is num ? (json['total'] as num).toInt() : 0,
        found: [
          for (final f in (json['found'] is List ? json['found'] as List : const []))
            if (f is Map) FoundResolver.fromJson(f.cast<String, Object?>()),
        ],
        error: '${json['error'] ?? ''}',
      );

  final String profile;
  final int chain;

  /// "searching", then "done", "cancelled" or "failed".
  final String state;

  /// How many of the [total] candidates have been tried.
  final int done;
  final int total;

  /// What was found so far; fastest first once the search is over.
  final List<FoundResolver> found;
  final String error;

  bool get searching => state == 'searching';
}

/// A resolver a search found, as a chain writes it, with how long its
/// first answer took.
class FoundResolver {
  const FoundResolver({required this.resolver, this.rttMs = 0});

  factory FoundResolver.fromJson(Map<String, Object?> json) => FoundResolver(
        resolver: '${json['resolver'] ?? ''}',
        rttMs: json['rtt_ms'] is num ? (json['rtt_ms'] as num).toInt() : 0,
      );

  final String resolver;
  final int rttMs;
}

/// An app of the phone, which may be chosen to go through the tunnel or
/// not.
class PhoneApp {
  const PhoneApp({required this.package, required this.name, this.icon, this.system = false});

  factory PhoneApp.fromJson(Map<String, Object?> json) {
    final icon = '${json['icon'] ?? ''}';
    Uint8List? bytes;
    if (icon.isNotEmpty) {
      try {
        bytes = base64Decode(icon);
      } on FormatException {
        bytes = null;
      }
    }
    return PhoneApp(
      package: '${json['package'] ?? ''}',
      name: '${json['name'] ?? ''}',
      icon: bytes,
      system: json['system'] == true,
    );
  }

  /// The app's package name, which is how Android knows it.
  final String package;
  final String name;

  /// Its icon, as a PNG.
  final Uint8List? icon;

  /// Whether it is one of the system's that carry other apps' traffic,
  /// which are not among the phone's apps.
  final bool system;
}

/// Which apps go through the tunnel: all of them, only those chosen, or
/// all but those chosen. Kept in the app's preferences, where the VPN
/// reads it when it starts (NovraVpnService.kt).
enum AppsMode {
  all,
  only,
  except;

  static AppsMode parse(String? name) => AppsMode.values.firstWhere((m) => m.name == name, orElse: () => AppsMode.all);
}
