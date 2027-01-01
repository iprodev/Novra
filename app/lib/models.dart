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
    this.extra = const [],
    this.error = '',
    this.sent = 0,
    this.received = 0,
    this.direct = 0,
    this.blocked = 0,
    this.refusal = '',
    this.steadiness = '',
    this.stalled = false,
    this.silent = '',
    this.learnOff = false,
    this.account,
    this.since,
  });

  factory EngineStatus.fromJson(Map<String, Object?> json) => EngineStatus(
        state: EngineState.parse(json['state']),
        profile: '${json['profile'] ?? ''}',
        name: '${json['name'] ?? ''}',
        chain: '${json['chain'] ?? ''}',
        trying: [
          for (final c in (json['trying'] is List ? json['trying'] as List : const [])) '$c',
        ],
        extra: [
          for (final c in (json['extra'] is List ? json['extra'] as List : const [])) '$c',
        ],
        error: '${json['error'] ?? ''}',
        sent: _int(json['bytes_sent']),
        received: _int(json['bytes_received']),
        direct: _int(json['direct']),
        blocked: _int(json['blocked']),
        refusal: '${json['refusal'] ?? ''}',
        steadiness: '${json['steadiness'] ?? ''}',
        stalled: json['stalled'] == true,
        silent: '${json['silent'] ?? ''}',
        learnOff: json['learn_off'] == true,
        account: json['account'] is Map ? Account.fromJson((json['account'] as Map).cast<String, Object?>()) : null,
        since: DateTime.tryParse('${json['since'] ?? ''}'),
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

  /// The other chains that carry the session beside [chain], to a Novra
  /// server that is carried over several ways at once.
  final List<String> extra;
  final String error;
  final int sent;
  final int received;
  final int direct;
  final int blocked;

  /// Why the server turned the user away on every way, when the engine
  /// failed for that: "expired", "used_up", "disabled" (or "refused").
  final String refusal;

  /// Whether the ways hold on this network: "moved", the ways to an
  /// address of the server were cut off seconds after they connected and
  /// another way carries the connection; "unsteady", they were and nothing
  /// else carries it; "" while nothing is known amiss.
  final String steadiness;

  /// Whether nothing comes through the connection now, though something was
  /// asked through it: the engine is making another in its place.
  final bool stalled;

  /// Whether nobody answered in the engine's last round of trying to
  /// connect: "outside", resolvers inside the country do, and it is the way
  /// out of it that is closed; "all", nobody at all; "" otherwise.
  final String silent;

  /// Whether the owner of the server connected to has it that how much a
  /// network lets a connection carry is not learned, for those who set nothing.
  final bool learnOff;

  /// Whether the device is connected, and what is asked is answered.
  bool get carries => state == EngineState.connected && !stalled;

  /// When the engine came into its state: for a connection, since when it
  /// has been up.
  final DateTime? since;

  /// What the server says of the user's account, for servers that keep
  /// accounts.
  final Account? account;

  /// This status with the counts of another: what was carried, and what
  /// the rules sent past the tunnel or refused.
  EngineStatus withCountsOf(EngineStatus other) => EngineStatus(
        state: state,
        profile: profile,
        name: name,
        chain: chain,
        trying: trying,
        extra: extra,
        error: error,
        sent: other.sent,
        received: other.received,
        direct: other.direct,
        blocked: other.blocked,
        refusal: refusal,
        steadiness: steadiness,
        stalled: stalled,
        silent: silent,
        learnOff: learnOff,
        account: account,
        since: since,
      );

  bool sameCountsAs(EngineStatus other) =>
      sent == other.sent && received == other.received && direct == other.direct && blocked == other.blocked;

  static int _int(Object? v) => v is num ? v.toInt() : 0;
}

/// The user's account on a Novra server, as the engine last heard it.
class Account {
  const Account({required this.name, this.up = 0, this.down = 0, this.quota = 0, this.expires, this.hide = const {}});

  factory Account.fromJson(Map<String, Object?> json) => Account(
        name: '${json['name'] ?? ''}',
        up: EngineStatus._int(json['up']),
        down: EngineStatus._int(json['down']),
        quota: EngineStatus._int(json['quota']),
        expires: json['expires'] is String ? DateTime.tryParse(json['expires'] as String) : null,
        hide: {for (final h in (json['hide'] as List?) ?? const []) '$h'},
      );

  final String name;
  final int up;
  final int down;

  /// How much the user may move, up and down together; 0 for no limit.
  final int quota;

  /// When the user's access ends; null for never.
  final DateTime? expires;

  /// What the server's operator keeps from the app: "volume", "days".
  final Set<String> hide;

  bool get showsVolume => !hide.contains('volume');
  bool get showsDays => !hide.contains('days');

  /// Whether there is anything to show.
  bool get shown => showsVolume || showsDays && expires != null;

  int get used => up + down;

  /// What is left of the quota; null for no limit, or hidden.
  int? get left => showsVolume && quota > 0 ? (quota - used).clamp(0, quota) : null;
}

/// What goes ahead of the ways over UDP that begin with what is written for a network: one
/// to three packets, each a text, and what they are called.
class Beginning {
  const Beginning(this.name, this.packets);

  factory Beginning.fromJson(Map<String, Object?> json) => Beginning('${json['name'] ?? ''}', [for (final p in (json['packets'] as List? ?? const [])) '$p']);

  final String name;
  final List<String> packets;

  Map<String, Object?> toJson() => {'name': name, 'packets': packets};
}

/// What is wrong with one, as firsts.check says it: in which packet, and at which character of
/// its text (each from 1; 0 where it is about none), and what stands there.
class BeginningWrong {
  const BeginningWrong({required this.what, this.beginning = 0, this.packet = 0, this.at = 0, this.found = ''});

  factory BeginningWrong.fromJson(Map<String, Object?> json) => BeginningWrong(
        what: '${json['what'] ?? ''}',
        beginning: EngineStatus._int(json['beginning']),
        packet: EngineStatus._int(json['packet']),
        at: EngineStatus._int(json['at']),
        found: '${json['is'] ?? ''}',
      );

  final String what;
  final int beginning;
  final int packet;
  final int at;
  final String found;
}

/// A profile as profiles.list returns it: no options, so no keys.
class ProfileSummary {
  const ProfileSummary({
    required this.id,
    required this.name,
    this.chains = const [],
    this.off = const {},
    this.unwritten = const {},
    this.subscription = '',
    this.page,
    this.servers = const [],
  });

  factory ProfileSummary.fromJson(Map<String, Object?> json) {
    final page = json['subscription'] is Map ? Subscription.fromJson((json['subscription'] as Map).cast<String, Object?>()) : null;
    return ProfileSummary(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      chains: [
        for (final chain in (json['chains'] as List? ?? const [])) stagesOf('$chain'),
      ],
      off: {for (final i in (json['off'] as List? ?? const [])) if (i is num) i.toInt()},
      unwritten: {for (final i in (json['unwritten'] as List? ?? const [])) if (i is num) i.toInt()},
      subscription: page?.url ?? '',
      page: page,
      servers: [for (final s in (json['servers'] as List? ?? const [])) '$s'],
    );
  }

  final String id;
  final String name;

  /// The page the profile is fetched from again, if it came from one.
  final String subscription;

  /// What the page said when it was last fetched, and what the user asks
  /// of it; null for a profile that came from no page.
  final Subscription? page;

  /// The servers its ways reach: hosts without ports, a CDN's name, the
  /// zone of a way over DNS; none for WARP.
  final List<String> servers;

  /// The name shown: its own, or its ID.
  String get shown => name.isEmpty ? id : name;

  /// The stage names of each chain, top down. The engine writes a chain
  /// as it writes the one in use: "warp-wg > direct".
  final List<List<String>> chains;

  /// The chains the user turned off, by their place in [chains].
  final Set<int> off;

  /// Those that begin with what is written for the network, where nothing is for the one the
  /// device is on: there they are none, and are not shown.
  final Set<int> unwritten;
}

/// The page a subscription's profiles came from, as profiles.list says it.
class Subscription {
  const Subscription({
    required this.url,
    this.fetched,
    this.up = 0,
    this.down = 0,
    this.total = 0,
    this.expires,
    this.title = '',
    this.name = '',
    this.customer = '',
    this.support = '',
    this.announce = '',
    this.icon = '',
    this.hours = 0,
    this.everyHours = 0,
  });

  factory Subscription.fromJson(Map<String, Object?> json) => Subscription(
        url: '${json['url'] ?? ''}',
        fetched: DateTime.tryParse('${json['fetched'] ?? ''}'),
        up: EngineStatus._int(json['up']),
        down: EngineStatus._int(json['down']),
        total: EngineStatus._int(json['total']),
        expires: DateTime.tryParse('${json['expires'] ?? ''}'),
        title: '${json['title'] ?? ''}',
        name: '${json['name'] ?? ''}',
        customer: '${json['customer'] ?? ''}',
        support: '${json['support'] ?? ''}',
        announce: '${json['announce'] ?? ''}',
        icon: '${json['icon'] ?? ''}',
        hours: EngineStatus._int(json['hours']),
        everyHours: json['every_h'] is num ? (json['every_h'] as num).toDouble() : 0,
      );

  final String url;

  /// When it was last fetched.
  final DateTime? fetched;

  /// What the page said of the account: bytes up and down, the quota
  /// (0 for none), and its end (null for none).
  final int up;
  final int down;
  final int total;
  final DateTime? expires;

  /// The name the page gives its profiles, and the user's in its place.
  final String title;
  final String name;

  /// Whose account it is, as the panel says.
  final String customer;

  /// Where its users are helped (an https, tg or mailto address), and what
  /// the page has to tell them, as the panel says.
  final String support;
  final String announce;

  /// The page's picture, by the name the engine has it under
  /// ([AppState.icons]); empty where it has none, or not yet.
  final String icon;

  /// How often the user asked it to be fetched again: 0 as the page asks,
  /// -1 never by itself, else every so many hours.
  final int hours;

  /// How often the page asks to be fetched again, in hours; 0 if it says
  /// nothing.
  final double everyHours;

  int get used => up + down;

  /// What is left of the quota; null for no limit.
  int? get left => total > 0 ? (total - used).clamp(0, total) : null;

  /// The name its profiles are shown under: the user's, the page's, or
  /// the page's host.
  String get shown {
    if (name.isNotEmpty) return name;
    if (title.isNotEmpty) return title;
    return Uri.tryParse(url)?.host ?? url;
  }
}

/// A page and the profiles it gave.
class SubscriptionGroup {
  const SubscriptionGroup({required this.page, required this.profiles});

  final Subscription page;
  final List<ProfileSummary> profiles;
}

/// What profiles.ping found of one profile: how long the page took, in
/// milliseconds, or why it did not answer (timeout, in_use, no_way, choked,
/// other); and whether it carries more than the first bytes ([health]).
class PingResult {
  const PingResult({required this.id, this.ms = 0, this.reason = '', this.health = '', this.error = '', this.way, this.ways = const []});

  factory PingResult.fromJson(Map<String, Object?> json) => PingResult(
        id: '${json['id'] ?? ''}',
        ms: EngineStatus._int(json['ms']),
        reason: '${json['reason'] ?? ''}',
        health: '${json['health'] ?? ''}',
        error: '${json['error'] ?? ''}',
        way: json['way'] is num ? (json['way'] as num).toInt() : null,
        ways: [
          for (final w in (json['ways'] is List ? json['ways'] as List : const []))
            if (w is Map) WayPing.fromJson(w.cast<String, Object?>()),
        ],
      );

  final String id;
  final int ms;
  final String reason;

  /// "healthy": 64 KB came through it; "choked": it connected, and nothing
  /// more came after the first bytes; "unknown": neither is known; "" where
  /// it was not asked.
  final String health;
  final String error;

  /// Where each way was timed: the index of the way that answered
  /// soonest, which [ms] is of.
  final int? way;

  /// Where each way was timed: how each did.
  final List<WayPing> ways;

  bool get answered => ms > 0;
}

/// How soon one way of a profile answered, by its index in the profile's
/// order; or, in a word, why it did not.
class WayPing {
  const WayPing({required this.way, this.ms = 0, this.reason = '', this.health = ''});

  factory WayPing.fromJson(Map<String, Object?> json) => WayPing(
        way: EngineStatus._int(json['way']),
        ms: EngineStatus._int(json['ms']),
        reason: '${json['reason'] ?? ''}',
        health: '${json['health'] ?? ''}',
      );

  final int way;
  final int ms;
  final String reason;
  final String health;

  bool get answered => ms > 0;
}

/// Where the tunnel comes out, as public pages see it (engine.address).
class ExitAddress {
  const ExitAddress({
    this.ipv4 = '',
    this.ipv6 = '',
    this.asn = '',
    this.org = '',
    this.country = '',
    this.countryCode = '',
    this.region = '',
    this.city = '',
    this.lat,
    this.lon,
  });

  factory ExitAddress.fromJson(Map<String, Object?> json) => ExitAddress(
        ipv4: '${json['ipv4'] ?? ''}',
        ipv6: '${json['ipv6'] ?? ''}',
        asn: '${json['asn'] ?? ''}',
        org: '${json['org'] ?? ''}',
        country: '${json['country'] ?? ''}',
        countryCode: '${json['country_code'] ?? ''}',
        region: '${json['region'] ?? ''}',
        city: '${json['city'] ?? ''}',
        lat: json['lat'] is num ? (json['lat'] as num).toDouble() : null,
        lon: json['lon'] is num ? (json['lon'] as num).toDouble() : null,
      );

  final String ipv4;
  final String ipv6;
  final String asn;
  final String org;
  final String country;
  final String countryCode;
  final String region;
  final String city;
  final double? lat;
  final double? lon;
}

/// One of the routing's list files (geo.info): of sites or addresses,
/// built in or downloaded, and when.
class GeoFile {
  const GeoFile({required this.kind, this.builtIn = true, this.size = 0, this.tags = 0, this.modified});

  factory GeoFile.fromJson(Map<String, Object?> json) => GeoFile(
        kind: '${json['kind'] ?? ''}',
        builtIn: json['origin'] == 'built in',
        size: EngineStatus._int(json['size']),
        tags: EngineStatus._int(json['tags']),
        modified: DateTime.tryParse('${json['modified'] ?? ''}'),
      );

  /// geosite or geoip.
  final String kind;
  final bool builtIn;
  final int size;
  final int tags;
  final DateTime? modified;
}

/// The stage that names a way best: the WARP exit where there is one, else
/// the session or carrier a Novra server is reached by (TLS, DNS), else
/// the first.
String wayOf(List<String> stages) {
  if (stages.isEmpty) return '';
  if (stages.first.startsWith('warp-')) return stages.first;
  // The way in a server is reached by, with the form of its handshake
  // where it has one ("tls:pieces").
  for (final stage in stages) {
    if (const {'tls', 'reality', 'cdn', 'xhttp', 'ssh', 'scrambled', 'quic', 'webrtc', 'dns'}.contains(stage.split(':').first)) return stage;
  }
  return stages.first;
}

/// The stages of a chain written as the status writes it.
List<String> stagesOf(String chain) => [
      for (final stage in chain.split('>'))
        if (stage.trim().isNotEmpty) stage.trim(),
    ];

/// A line of the engine's log.
class LogLine {
  const LogLine({required this.time, required this.level, required this.text, this.at});

  factory LogLine.fromJson(Map<String, Object?> json) {
    final rest = <String>[];
    json.forEach((key, value) {
      if (key != 'time' && key != 'level' && key != 'msg') rest.add('$key=$value');
    });
    final time = '${json['time'] ?? ''}';
    // In UTC, wherever the device is: a phone's engine says it so, a
    // computer's by its own clock.
    final at = DateTime.tryParse(time)?.toUtc();
    return LogLine(
      at: at,
      // The time of day is enough on a phone's screen.
      time: at == null ? time : at.toIso8601String().substring(11, 19),
      level: '${json['level'] ?? ''}',
      text: ['${json['msg'] ?? ''}', ...rest].join('  '),
    );
  }

  final DateTime? at;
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
  const FoundResolver({required this.resolver, this.rttMs = 0, this.service = ''});

  factory FoundResolver.fromJson(Map<String, Object?> json) => FoundResolver(
        resolver: '${json['resolver'] ?? ''}',
        rttMs: json['rtt_ms'] is num ? (json['rtt_ms'] as num).toInt() : 0,
        service: '${json['service'] ?? ''}',
      );

  final String resolver;
  final int rttMs;

  /// The service it belongs to: google, cloudflare, quad9, local (the
  /// network's own) or its address; empty from an engine before 0.70.
  final String service;
}

/// A search for addresses of a CDN that work where its name does not
/// (clean IPs), for a profile's way through it, as the engine tells of it
/// (the `cdn_scan` events of docs/control-api.md).
class CdnSearch {
  const CdnSearch({
    required this.profile,
    this.chain = 0,
    this.state = 'searching',
    this.done = 0,
    this.total = 0,
    this.found = const [],
    this.error = '',
  });

  factory CdnSearch.fromJson(Map<String, Object?> json) => CdnSearch(
        profile: '${json['profile'] ?? ''}',
        chain: json['chain'] is num ? (json['chain'] as num).toInt() : 0,
        state: '${json['state'] ?? ''}',
        done: json['done'] is num ? (json['done'] as num).toInt() : 0,
        total: json['total'] is num ? (json['total'] as num).toInt() : 0,
        found: [
          for (final f in (json['found'] is List ? json['found'] as List : const []))
            if (f is Map) FoundAddress.fromJson(f.cast<String, Object?>()),
        ],
        error: '${json['error'] ?? ''}',
      );

  final String profile;
  final int chain;

  /// "searching" (the CDN's addresses are tried), "checking" (the way is
  /// carried through the soonest), then "done", "cancelled" or "failed".
  final String state;

  /// How many of the [total] have been tried, in the state there is.
  final int done;
  final int total;

  /// The addresses the CDN answered at, the soonest first; at the end,
  /// those that carried the way.
  final List<FoundAddress> found;
  final String error;

  bool get running => state == 'searching' || state == 'checking';
}

/// An address of a CDN a search found: how long the CDN took to answer
/// there, and whether the way was carried through it.
class FoundAddress {
  const FoundAddress({required this.address, this.rttMs = 0, this.works = false});

  factory FoundAddress.fromJson(Map<String, Object?> json) => FoundAddress(
        address: '${json['address'] ?? ''}',
        rttMs: json['rtt_ms'] is num ? (json['rtt_ms'] as num).toInt() : 0,
        works: json['works'] == true,
      );

  final String address;
  final int rttMs;
  final bool works;
}

/// The forms the first message of a way through a CDN is sent in, by the
/// engine's words, in the order that comes with it.
const helloForms = ['whole', 'decoy', 'oob', 'split', 'disorder', 'records', 'ech', 'pieces', 'sni'];

int _number(Object? v) => v is num ? v.toInt() : 0;

/// How a profile's ways through a CDN begin on the network the device is
/// on, and where each setting comes from (`cdn.now` in
/// docs/control-api.md).
class CdnNow {
  const CdnNow({this.servers = const [], this.names = const [], this.split = 0, this.record = 0, this.forms = helloForms, this.decoys = true, this.disorders = true});

  factory CdnNow.fromJson(Map<String, Object?> json) {
    final initial = json['initial'] is Map ? json['initial'] as Map : const <String, Object?>{};
    return CdnNow(
      servers: [
        for (final s in (json['servers'] is List ? json['servers'] as List : const []))
          if (s is Map) CdnServer.fromJson(s.cast<String, Object?>()),
      ],
      names: _strings(initial['names']),
      split: _number(initial['split']),
      record: _number(initial['record']),
      forms: _strings(initial['forms']),
      decoys: json['decoys'] == true,
      disorders: json['disorders'] != false,
    );
  }

  /// What holds for each of the profile's servers.
  final List<CdnServer> servers;

  /// What comes with the app.
  final List<String> names;
  final int split;
  final int record;
  final List<String> forms;

  /// Whether this system can show the network another name.
  final bool decoys;

  /// Whether it can send a first message's second half ahead of its first.
  final bool disorders;
}

/// The lists WARP is looked for with, by the engine's words: those of a
/// tunnel of WARP's after its name.
const warpLists = [
  'names',
  'http3.addresses',
  'http3.ports',
  'http2.addresses',
  'http2.ports',
  'wireguard.addresses',
  'wireguard.ports',
  'api',
  'resolvers',
  'fill',
];

/// One of [warpLists] in what the engine or the settings say of them; "fill"
/// is a single address, and a list of one here.
List<String> warpListOf(Map<String, Object?> lists, String name) {
  Object? at = lists;
  for (final part in name.split('.')) {
    at = at is Map ? at[part] : null;
  }
  return at is String && at.isNotEmpty ? [at] : _strings(at);
}

/// What WARP is looked for with, and where each list comes from
/// (`warp.now` in docs/control-api.md).
class WarpNow {
  const WarpNow({this.lists = const {}, this.from = const {}});

  factory WarpNow.fromJson(Map<String, Object?> json) => WarpNow(
        lists: {for (final name in warpLists) name: warpListOf(json, name)},
        from: {
          if (json['from'] is Map)
            for (final e in (json['from'] as Map).entries) '${e.key}': '${e.value}',
        },
      );

  final Map<String, List<String>> lists;

  /// "user", or "initial" for what comes with the app.
  final Map<String, String> from;
}

/// What holds for how the ways to one server begin, through a CDN and over TLS.
class CdnServer {
  const CdnServer({
    required this.host,
    this.names = const [],
    this.clean = const [],
    this.ttl = 0,
    this.split = 0,
    this.record = 0,
    this.forms = const [],
    this.namesFrom = 'initial',
    this.ttlFrom = 'initial',
    this.splitFrom = 'initial',
    this.recordFrom = 'initial',
    this.formsFrom = 'initial',
    this.shown = '',
    this.stops = false,
  });

  factory CdnServer.fromJson(Map<String, Object?> json) => CdnServer(
        host: '${json['host'] ?? ''}',
        names: _strings(json['names']),
        clean: _strings(json['clean']),
        ttl: _number(json['ttl']),
        split: _number(json['split']),
        record: _number(json['record']),
        forms: _strings(json['forms']),
        namesFrom: '${json['names_from'] ?? 'initial'}',
        ttlFrom: '${json['ttl_from'] ?? 'initial'}',
        splitFrom: '${json['split_from'] ?? 'initial'}',
        recordFrom: '${json['record_from'] ?? 'initial'}',
        formsFrom: '${json['forms_from'] ?? 'initial'}',
        shown: '${json['shown'] ?? ''}',
        stops: json['stops'] == true,
      );

  /// The name the CDN serves it under; without one, the name its ways ask for,
  /// or its address.
  final String host;

  /// The names shown to the network in the server's place, in the order
  /// they are tried.
  final List<String> names;

  /// The CDN's addresses the server gives for this network.
  final List<String> clean;

  /// How many routers such a message goes through; 0 for as many as the
  /// engine measures.
  final int ttl;

  /// After how many bytes the form "split" cuts, and how many the first of
  /// the two records has in the form "records"; 0 of an engine that has
  /// neither.
  final int split;
  final int record;

  /// The forms used, in the order they are tried.
  final List<String> forms;

  /// Where each comes from: "user", "panel" (the server) or "initial".
  final String namesFrom;
  final String ttlFrom;
  final String splitFrom;
  final String recordFrom;
  final String formsFrom;

  /// The name shown next, and whether the network was lately seen to stop
  /// connections by theirs.
  final String shown;
  final bool stops;
}

List<String> _strings(Object? list) => [for (final v in (list is List ? list : const [])) '$v'];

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

/// What a speed test measured through the tunnel (engine.speed).
class SpeedResult {
  const SpeedResult({
    this.colo = '',
    this.chain = '',
    this.latencyMs = 0,
    this.jitterMs = 0,
    this.downBps = 0,
    this.upBps = 0,
    this.downBytes = 0,
    this.upBytes = 0,
    this.downError = '',
    this.upError = '',
  });

  factory SpeedResult.fromJson(Map<String, Object?> json) => SpeedResult(
        colo: '${json['colo'] ?? ''}',
        chain: '${json['chain'] ?? ''}',
        latencyMs: _int(json['latency_ms']),
        jitterMs: _int(json['jitter_ms']),
        downBps: _int(json['down_bps']),
        upBps: _int(json['up_bps']),
        downBytes: _int(json['down_bytes']),
        upBytes: _int(json['up_bytes']),
        downError: '${json['down_error'] ?? ''}',
        upError: '${json['up_error'] ?? ''}',
      );

  /// The data centre that answered, where the server names it: "FRA".
  final String colo;
  final String chain;
  final int latencyMs;
  final int jitterMs;

  /// In bits a second.
  final int downBps;
  final int upBps;
  final int downBytes;
  final int upBytes;

  /// Why the download or the upload moved nothing.
  final String downError;
  final String upError;

  static int _int(Object? v) => v is num ? v.toInt() : 0;
}

/// What a look for a faster way found (engine.faster).
class FasterResult {
  const FasterResult({
    this.way = '',
    this.wayMs = 0,
    this.fastest = '',
    this.fastestMs = 0,
    this.tried = 0,
    this.answered = 0,
    this.moved = false,
    this.error = '',
  });

  factory FasterResult.fromJson(Map<String, Object?> json) => FasterResult(
        way: '${json['way'] ?? ''}',
        wayMs: _int(json['way_ms']),
        fastest: '${json['fastest'] ?? ''}',
        fastestMs: _int(json['fastest_ms']),
        tried: _int(json['tried']),
        answered: _int(json['answered']),
        moved: json['moved'] == true,
        error: '${json['error'] ?? ''}',
      );

  /// The way in use, and how long the endpoint took to answer through it;
  /// 0 for no answer.
  final String way;
  final int wayMs;

  /// The fastest other way that answered, if one did.
  final String fastest;
  final int fastestMs;
  final int tried;
  final int answered;

  /// Whether the connection moved to [fastest]; [error] is why a way that
  /// is faster was not moved to.
  final bool moved;
  final String error;

  static int _int(Object? v) => v is num ? v.toInt() : 0;
}

/// Whether a chain, written as the status writes it, is WARP over MASQUE
/// straight over the network: the one kind a faster way is looked for.
bool fasterWayFor(String chain) {
  final stages = stagesOf(chain);
  return stages.length == 2 && (stages[0] == 'warp-masque' || stages[0] == 'warp-masque-h2') && stages[1] == 'direct';
}

/// What reading an Xray routing came to: how many rules, and what Novra
/// does differently from Xray.
class XrayImport {
  const XrayImport({required this.rules, this.routing = const {}, this.warnings = const []});

  factory XrayImport.fromJson(Map<String, Object?> json) {
    final routing = ((json['routing'] as Map?) ?? const {}).cast<String, Object?>();
    return XrayImport(
      rules: (routing['rules'] as List?)?.length ?? 0,
      routing: routing,
      warnings: [for (final w in (json['warnings'] as List? ?? const [])) '$w'],
    );
  }

  final int rules;

  /// The routing section the Xray routing makes.
  final Map<String, Object?> routing;
  final List<String> warnings;
}

/// The outbound tags of an Xray configuration that go through a tunnel:
/// those whose protocol is not freedom or blackhole, and not named for
/// either. Each may be sent through a profile of the user's. What is not
/// JSON, or has no outbounds, has none.
List<String> xrayTunnelTags(String text) {
  Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException {
    return const [];
  }
  final tags = <String>{};
  void add(String tag, String protocol) {
    if (tag.isEmpty || const {'freedom', 'blackhole'}.contains(protocol)) return;
    if (const {'direct', 'freedom', 'bypass', 'block', 'blackhole', 'blocked', 'reject', 'adblock'}.contains(tag.toLowerCase())) return;
    tags.add(tag);
  }

  if (json is Map) {
    final protocols = <String, String>{};
    for (final o in (json['outbounds'] as List? ?? const [])) {
      if (o is Map) protocols['${o['tag'] ?? ''}'] = '${o['protocol'] ?? ''}'.toLowerCase();
    }
    protocols.forEach(add);
    final routing = (json['routing'] as Map?) ?? json;
    for (final r in (routing['rules'] as List? ?? const [])) {
      // A rule about where traffic comes from is left out by the engine.
      if (r is Map && const ['inboundTag', 'source', 'sourceIP', 'user', 'attrs', 'process'].any(r.containsKey)) continue;
      if (r is Map && r['outboundTag'] is String) {
        final tag = r['outboundTag'] as String;
        add(tag, protocols[tag] ?? '');
      }
    }
  }
  return tags.toList();
}

/// One resolver of a chain over DNS that is connected (engine.resolvers):
/// how it fares.
class ResolverHealth {
  const ResolverHealth({
    required this.address,
    this.chain = 0,
    this.record = '',
    this.rttMs = 0,
    this.loss = 0,
    this.share = 0,
    this.alive = false,
    this.off = false,
    this.answered = 0,
    this.service = '',
    this.banned = false,
    this.bannedUntil = 0,
    this.itself = false,
    this.over = '',
  });

  factory ResolverHealth.fromJson(Map<String, Object?> json) => ResolverHealth(
        address: '${json['address'] ?? ''}',
        chain: _int(json['chain']),
        record: '${json['record'] ?? ''}',
        rttMs: _int(json['rtt_ms']),
        loss: _double(json['loss']),
        share: _double(json['share']),
        alive: json['alive'] == true,
        off: json['off'] == true,
        answered: _int(json['answered']),
        service: '${json['service'] ?? ''}',
        banned: json['banned'] == true,
        bannedUntil: _int(json['banned_until']),
        itself: json['itself'] == true,
        over: '${json['over'] ?? ''}',
      );

  /// That it is no resolver but the profile's server, asked itself on port
  /// 53, whose address is not said: over what it answers, udp or tcp.
  final bool itself;
  final String over;

  /// The service it belongs to: google, cloudflare, quad9, local (the
  /// network's own) or its address; its resolvers share one budget.
  final String service;

  /// Whether its service stopped answering while others answered, as a
  /// ban looks, and is left alone until [bannedUntil] (Unix seconds).
  final bool banned;
  final int bannedUntil;

  /// As the engine writes resolvers: 192.0.2.1:53, tls://dns.example#192.0.2.2.
  final String address;
  final int chain;

  /// The type of record it is asked in: txt, aaaa or a; empty where the
  /// settings fix it.
  final String record;

  /// Its round trip, smoothed; 0 until it has answered.
  final int rttMs;

  /// The share of queries it did not answer, and its share of the
  /// chain's queries, from 0 to 1.
  final double loss;
  final double share;

  /// Whether it is asked; one that stops answering is set aside a while.
  final bool alive;

  /// Whether the user left it out.
  final bool off;
  final int answered;

  static int _int(Object? v) => v is num ? v.toInt() : 0;
  static double _double(Object? v) => v is num ? v.toDouble() : 0;
}
