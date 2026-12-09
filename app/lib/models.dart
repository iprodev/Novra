// SPDX-License-Identifier: AGPL-3.0-or-later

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
