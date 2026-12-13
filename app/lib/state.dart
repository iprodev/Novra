// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'control.dart';
import 'models.dart';
import 'platform.dart';
import 'rules.dart';

/// What the app knows, and what it can be asked to do. The screens watch
/// it; it talks to the engine.
class AppState extends ChangeNotifier {
  AppState(this.control);

  final Control control;

  EngineStatus status = const EngineStatus();
  List<ProfileSummary> profiles = const [];

  /// The engine's version, as the engine says it.
  String version = '';

  /// The app's own version.
  String appVersion = '';

  /// The settings as the engine keeps them. They are changed in place and
  /// sent back whole, so that what this app does not show is not lost.
  Map<String, Object?> settings = {};

  /// The language the user chose: "fa", "en", or "" for the phone's.
  String language = '';

  final List<LogLine> log = [];
  static const _logLimit = 500;

  /// A link the app was opened with, waiting to be shown.
  String? pendingLink;

  /// Why something shared with the app gave no link, waiting to be said:
  /// "no_qr" or "not_novra".
  String? sharedNotice;

  /// The search for resolvers under way, or the last one, as the engine
  /// tells of it.
  ResolverSearch? search;

  /// Which apps go through the tunnel, and the apps chosen. They are kept
  /// where the VPN reads them when it starts, so they count from the next
  /// connection.
  AppsMode appsMode = AppsMode.all;
  Set<String> appsChosen = {};
  static const _appsMode = 'apps.mode';
  static const _appsList = 'apps.list';

  /// Why the engine does not answer, while it does not: on a computer
  /// the engine is a service that can stop and start again.
  String? unreachable;

  bool loaded = false;
  StreamSubscription<Map<String, Object?>>? _events;

  /// How often the engine is asked what it has carried, while a connection
  /// is on the screen. The engine tells of its state when the state
  /// changes; the counts change without it, so they have to be asked for.
  static const countsEvery = Duration(seconds: 2);
  Timer? _counting;
  bool _shown = false;

  /// The profile that is connected when the user, or the phone, asks.
  String get chosen {
    final id = '${settings['connect_on_start'] ?? ''}';
    if (profiles.any((p) => p.id == id)) return id;
    return profiles.isEmpty ? '' : profiles.first.id;
  }

  ProfileSummary? get chosenProfile {
    final id = chosen;
    for (final p in profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// The routing section of the settings, as a copy to change.
  Map<String, Object?> get routing => Map<String, Object?>.from(((settings['routing'] as Map?) ?? const {}).cast<String, Object?>());

  /// The routing's rules, in the order they are looked at.
  List<RouteRule> get rules => [
        for (final r in (routing['rules'] is List ? routing['rules'] as List : const []))
          if (r is Map) RouteRule.fromJson(r.cast<String, Object?>()),
      ];

  /// What happens to what no rule fits.
  RuleAction get otherwise => RuleAction.parse(routing['default']);

  /// The codes of the countries the engine has a list for; empty until
  /// asked for with [loadCountries].
  List<String> engineCountries = const [];

  Future<void> load() async {
    _events ??= control.events.listen(_onEvent, onError: (Object _) {});
    language = await control.pref('language') ?? '';
    appsMode = AppsMode.parse(await control.pref(_appsMode));
    appsChosen = _chosenOf(await control.pref(_appsList));
    await refresh();
    await _settleRouting();
    pendingLink = await control.initialLink();
    appVersion = await control.appVersion();
    loaded = true;
    notifyListeners();
  }

  /// Reads everything again from the engine.
  Future<void> refresh() async {
    final answers = await Future.wait([
      control.call('engine.status'),
      control.call('profiles.list'),
      control.call('settings.get'),
    ]);
    final statusJson = (answers[0] as Map).cast<String, Object?>();
    status = EngineStatus.fromJson(statusJson);
    version = '${statusJson['version'] ?? ''}';
    profiles = [
      for (final p in answers[1] as List? ?? const [])
        ProfileSummary.fromJson((p as Map).cast<String, Object?>()),
    ];
    settings = (answers[2] as Map).cast<String, Object?>();
    _count();
    notifyListeners();
  }

  /// Says whether the screens are being looked at. What was carried is
  /// only asked for while they are: a phone in a pocket is left alone.
  void shown(bool yes) {
    _shown = yes;
    _count();
    if (yes) _askCounts();
  }

  /// Starts or stops asking for the counts, as the state and the screen
  /// say.
  void _count() {
    final wanted = _shown && status.state == EngineState.connected && unreachable == null;
    if (!wanted) {
      _counting?.cancel();
      _counting = null;
    } else {
      _counting ??= Timer.periodic(countsEvery, (_) => _askCounts());
    }
  }

  Future<void> _askCounts() async {
    if (!_shown || status.state != EngineState.connected) return;
    final EngineStatus now;
    try {
      now = EngineStatus.fromJson(((await control.call('engine.status')) as Map).cast<String, Object?>());
    } catch (_) {
      return; // asked again in a moment
    }
    // Only the counts are taken, and only for the connection that was
    // asked about: the state itself comes with the engine's events, and
    // an answer can arrive after one of them.
    if (status.state != EngineState.connected || now.state != EngineState.connected) return;
    if (now.profile != status.profile || status.sameCountsAs(now)) return;
    status = status.withCountsOf(now);
    notifyListeners();
  }

  void _onEvent(Map<String, Object?> event) {
    final statusJson = event['status'];
    final logJson = event['log'];
    final link = event['link'];
    final engine = event['engine'];
    final scanJson = event['scan'];
    final shared = event['shared'];
    if (engine == 'gone') {
      // With its engine gone, nothing is connected.
      unreachable = '${event['error'] ?? ''}';
      status = const EngineStatus();
      _count();
    } else if (engine == 'back') {
      unreachable = null;
      // What changed while it was away is read again.
      refresh().catchError((Object _) {});
    } else if (statusJson is Map) {
      status = EngineStatus.fromJson(statusJson.cast<String, Object?>());
      _count();
    } else if (logJson is Map) {
      log.add(LogLine.fromJson(logJson.cast<String, Object?>()));
      if (log.length > _logLimit) log.removeRange(0, log.length - _logLimit);
    } else if (link is String) {
      pendingLink = link;
    } else if (shared is String) {
      sharedNotice = shared;
    } else if (scanJson is Map) {
      search = ResolverSearch.fromJson(scanJson.cast<String, Object?>());
      // What was found is now in the profile, first: its link is read
      // again with it.
      if (search!.state == 'done') refresh().catchError((Object _) {});
    } else {
      return;
    }
    notifyListeners();
  }

  Future<void> connect() async {
    final id = chosen;
    if (id.isEmpty) return;
    await control.connect(id);
  }

  Future<void> disconnect() => control.disconnect();

  /// Makes a profile the one that is connected, and, if one is connected
  /// or connecting, connects it in its place.
  Future<void> switchTo(String id) async {
    final busy = status.state.busy;
    if (id == chosen && busy) return;
    await choose(id);
    if (!busy) return;
    await disconnect();
    await connect();
  }

  /// Makes a profile the one that is connected.
  Future<void> choose(String id) async {
    settings['connect_on_start'] = id;
    notifyListeners();
    await _putSettings();
  }

  Future<void> _putSettings() async {
    try {
      await control.call('settings.put', {'settings': settings});
    } finally {
      // What the engine has is what counts, also when it refused.
      settings = ((await control.call('settings.get')) as Map).cast<String, Object?>();
      notifyListeners();
    }
  }

  /// Puts the routing's rules, and what happens to what none fits, in
  /// place of those before. The rest of the routing stays.
  Future<void> setRules(List<RouteRule> rules, {RuleAction? otherwise}) async {
    final r = routing..remove('direct');
    r['rules'] = [for (final rule in rules) rule.toJson()];
    final to = otherwise ?? this.otherwise;
    if (to == RuleAction.tunnel) {
      r.remove('default');
    } else {
      r['default'] = to.engineName;
    }
    settings['routing'] = r;
    notifyListeners();
    await _putSettings();
  }

  /// Puts a whole routing section in place of the one before, as the
  /// advanced routing writes it.
  Future<void> setRouting(Map<String, Object?> routing) async {
    settings['routing'] = routing;
    notifyListeners();
    await _putSettings();
  }

  /// What the routing (or, given, another) makes of a destination, without
  /// connecting anything. The engine refuses a routing it cannot use, and
  /// says why.
  Future<Decision> check(String destination, {Map<String, Object?>? routing}) async {
    final answer = ((await control.call('routing.check', {
      'destinations': [destination],
      'routing': ?routing,
    })) as Map).cast<String, Object?>();
    final decisions = answer['decisions'] as List? ?? const [];
    if (decisions.isEmpty) return const Decision(action: RuleAction.tunnel, why: 'default');
    return Decision.fromJson((decisions.first as Map).cast<String, Object?>());
  }

  /// The direct lists the app wrote before become rules at the end of the
  /// rules, so that the routing is one list; and a new install, with no
  /// server yet and no routing, starts with the usual rules: the home
  /// network and the sites of the phone's country, directly.
  Future<void> _settleRouting() async {
    try {
      final r = routing;
      if (r['direct'] is List && (r['direct'] as List).isNotEmpty) {
        await setRouting(foldDirect(r));
      }
      if (await control.pref(_routingStarted) != null) return;
      await control.setPref(_routingStarted, '1');
      if (profiles.isNotEmpty || rules.isNotEmpty || routing['default'] != null) return;
      final country = (await control.country()).toLowerCase();
      var known = false;
      if (RegExp(r'^[a-z]{2}$').hasMatch(country)) {
        await loadCountries();
        known = engineCountries.contains(country);
      }
      await setRules([
        const RouteRule(kind: RuleKind.home, action: RuleAction.direct),
        if (known) RouteRule(kind: RuleKind.country, values: [country], action: RuleAction.direct),
      ]);
    } catch (_) {
      // The routing is as the engine has it; nothing here is needed to
      // connect.
    }
  }

  static const _routingStarted = 'routing.started';

  /// Asks the engine which countries it has a list for, once.
  Future<void> loadCountries() async {
    if (engineCountries.isNotEmpty) return;
    final info = ((await control.call('geo.info')) as Map).cast<String, Object?>();
    engineCountries = [for (final code in (info['countries'] as List? ?? const [])) '$code'];
    notifyListeners();
  }

  /// Reads an Xray configuration (or its routing section) into routing
  /// rules: each of [outbounds] maps an outbound tag to a profile. Without
  /// [apply] the settings stay as they are, and what would come of it is
  /// returned; with it, the rules take the place of the routing's.
  Future<XrayImport> importXray(String text, {Map<String, String> outbounds = const {}, bool apply = false}) async {
    final result = ((await control.call('routing.import', {
      'xray': text,
      if (outbounds.isNotEmpty) 'outbounds': outbounds,
      if (apply) 'apply': true,
    })) as Map).cast<String, Object?>();
    if (apply) {
      settings = ((await control.call('settings.get')) as Map).cast<String, Object?>();
      notifyListeners();
    }
    return XrayImport.fromJson(result);
  }

  /// Stores the profile of a link and returns what it was stored as. The
  /// first profile there is becomes the chosen one.
  Future<ProfileSummary> importLink(String link) async {
    // An address is a subscription: a page that gives the link, which the
    // engine fetches again now and then.
    final page = isPage(link);
    final result = (await control.call('profiles.import', {page ? 'url' : 'link': link}) as Map).cast<String, Object?>();
    return _added(result);
  }

  /// Whether text is a page's address, not a link.
  static bool isPage(String text) => text.startsWith('https://') || text.startsWith('http://');

  /// Fetches a profile's subscription again; whether it gave a new link.
  Future<bool> refreshSubscription(String id) async {
    final result = (await control.call('profiles.refresh', {'id': id}) as Map).cast<String, Object?>();
    await refresh();
    return result['changed'] == true;
  }

  /// The newest release of the app, as GitHub has it: its version (no v)
  /// and where to get it; null where it is not newer than this one.
  Future<({String version, String url})?> newerApp() async {
    final r = (await control.call('releases.latest', {'repo': 'iprodev/Novra'}) as Map).cast<String, Object?>();
    final tag = '${r['tag'] ?? ''}';
    final latest = tag.startsWith('v') ? tag.substring(1) : tag;
    if (!newer(latest, appVersion)) return null;
    var url = '${r['url'] ?? ''}';
    // On a phone, the APK itself, the one for the phone's processor: the
    // release has one per processor.
    if (!onDesktop) {
      final abi = await control.abi();
      for (final a in (r['assets'] as List? ?? const [])) {
        final asset = (a as Map).cast<String, Object?>();
        final name = '${asset['name']}';
        if (abi.isNotEmpty && name.endsWith('-$abi.apk')) url = '${asset['url'] ?? url}';
      }
    }
    return (version: latest, url: url);
  }

  /// Whether version a (1.2.3) is newer than b; an unreadable b is older.
  static bool newer(String a, String b) {
    List<int>? parts(String v) {
      final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)').firstMatch(v.startsWith('v') ? v.substring(1) : v);
      return m == null ? null : [for (var i = 1; i <= 3; i++) int.parse(m.group(i)!)];
    }

    final x = parts(a), y = parts(b);
    if (x == null) return false;
    if (y == null) return true;
    for (var i = 0; i < 3; i++) {
      if (x[i] != y[i]) return x[i] > y[i];
    }
    return false;
  }

  /// Registers a WARP device and stores its profile. MASQUE comes first:
  /// where WireGuard is filtered, as in Iran, a device left on its
  /// WireGuard key would need the API, which may not be reachable either,
  /// to move to MASQUE; the other way round only where WireGuard gets
  /// through.
  Future<ProfileSummary> makeWarp() async {
    final result = (await control.call('warp.register', const {'masque_first': true}) as Map).cast<String, Object?>();
    return _added(result);
  }

  Future<ProfileSummary> _added(Map<String, Object?> result) async {
    final hadNone = profiles.isEmpty;
    await refresh();
    final id = '${result['id']}';
    if (hadNone) await choose(id);
    return profiles.firstWhere(
      (p) => p.id == id,
      orElse: () => ProfileSummary(id: id, name: '${result['name'] ?? id}'),
    );
  }

  Future<void> delete(String id) async {
    await control.call('profiles.delete', {'id': id});
    await refresh();
  }

  Future<String> linkOf(String id) async {
    final result = (await control.call('profiles.link', {'id': id}) as Map).cast<String, Object?>();
    return '${result['link']}';
  }

  /// Starts a search for resolvers that carry the DNS tunnel of a
  /// profile, from the network the phone is on. What it finds is put in
  /// the profile, before the resolvers it had; how it goes is [search].
  Future<void> findResolvers(String profile) async {
    search = ResolverSearch(profile: profile);
    notifyListeners();
    try {
      await control.call('scan.start', {'profile': profile, 'keep': true});
    } catch (_) {
      search = null;
      notifyListeners();
      rethrow;
    }
  }

  /// Calls the search under way off; the engine says when it has ended.
  Future<void> stopSearch() async {
    await control.call('scan.cancel');
  }

  /// Whether a profile has a DNS tunnel, for which resolvers can be
  /// looked for.
  static bool hasDnsTunnel(ProfileSummary profile) => profile.chains.any((chain) => chain.contains('dns'));

  Future<void> setAppsMode(AppsMode mode) async {
    appsMode = mode;
    notifyListeners();
    await control.setPref(_appsMode, mode.name);
  }

  /// Chooses an app, or no longer.
  Future<void> chooseApp(String package, bool chosen) async {
    if (chosen) {
      appsChosen.add(package);
    } else {
      appsChosen.remove(package);
    }
    notifyListeners();
    await control.setPref(_appsList, jsonEncode(appsChosen.toList()..sort()));
  }

  static Set<String> _chosenOf(String? list) {
    if (list == null || list.isEmpty) return {};
    try {
      return {for (final name in jsonDecode(list) as List) '$name'};
    } catch (_) {
      return {};
    }
  }

  Future<void> setLanguage(String code) async {
    language = code;
    notifyListeners();
    await control.setPref('language', code);
  }

  void takePendingLink() => pendingLink = null;

  void takeSharedNotice() => sharedNotice = null;

  /// Measures the connection through the tunnel: about twenty seconds.
  Future<SpeedResult> speed() async {
    final result = await control.call('engine.speed');
    return SpeedResult.fromJson((result as Map).cast<String, Object?>());
  }

  /// Looks for a faster way to WARP's endpoint for the connection, and
  /// moves to it: up to about half a minute.
  Future<FasterResult> faster() async {
    final result = await control.call('engine.faster');
    return FasterResult.fromJson((result as Map).cast<String, Object?>());
  }

  /// How a session with a Novra server is carried over its ways: "one",
  /// "standby" (the engine's default) or "split".
  String get waysMode {
    final m = (settings['ways'] as Map?)?['mode'];
    return m is String && const {'one', 'standby', 'split'}.contains(m) ? m : 'standby';
  }

  /// How many ways carry a session at once, with standby or split: 2
  /// unless the settings say more.
  int get waysMost {
    final n = (settings['ways'] as Map?)?['most'];
    return n is num && n >= 2 ? n.toInt().clamp(2, 4) : 2;
  }

  /// How many connections, each a session of its own, a way not over DNS
  /// carries to a server: 2 unless the settings say otherwise.
  int get waysLanes {
    final n = (settings['ways'] as Map?)?['lanes'];
    return n is num && n >= 1 ? n.toInt().clamp(1, 4) : 2;
  }

  /// Whether the ways' connections are renewed now and then (the
  /// engine's default), or kept.
  bool get waysRenew => (settings['ways'] as Map?)?['renew'] != 'off';

  /// Sets how a session with a Novra server is carried, from the next
  /// connection. The engine's defaults are left unsaid.
  Future<void> setWays(String mode, int most) => _setWays(mode: mode, most: most);

  /// Sets how many connections a way carries, from the next connection.
  Future<void> setLanes(int lanes) => _setWays(lanes: lanes);

  /// Sets whether the ways' connections are renewed now and then.
  Future<void> setRenew(bool renew) => _setWays(renew: renew);

  Future<void> _setWays({String? mode, int? most, int? lanes, bool? renew}) async {
    mode ??= waysMode;
    most ??= waysMost;
    lanes ??= waysLanes;
    renew ??= waysRenew;
    final ways = <String, Object?>{};
    if (mode != 'standby') ways['mode'] = mode;
    if (mode != 'one' && most > 2) ways['most'] = most.clamp(2, 4);
    if (lanes != 2) ways['lanes'] = lanes.clamp(1, 4);
    if (!renew) ways['renew'] = 'off';
    if (ways.isEmpty) {
      settings.remove('ways');
    } else {
      settings['ways'] = ways;
    }
    notifyListeners();
    await _putSettings();
  }

  /// The settings of every chain over DNS (dns_tunnel).
  Map<String, Object?> get _dns => ((settings['dns_tunnel'] as Map?) ?? const {}).cast<String, Object?>();

  /// The user's own resolvers.
  List<String> get dnsResolvers => [for (final r in (_dns['resolvers'] as List? ?? const [])) '$r'];

  /// Whether the user's resolvers are asked beside a link's ("add", the
  /// engine's default) or in their place ("replace").
  String get dnsMode => _dns['mode'] == 'replace' && dnsResolvers.isNotEmpty ? 'replace' : 'add';

  /// The type of record answers come in: "auto" (the engine's default),
  /// "txt", "aaaa" or "a".
  String get dnsRecord {
    final r = _dns['record'];
    return r is String && const {'txt', 'aaaa', 'a'}.contains(r) ? r : 'auto';
  }

  /// The resolvers left out.
  List<String> get dnsOff => [for (final r in (_dns['off'] as List? ?? const [])) '$r'];

  /// Changes the settings of every chain over DNS. The resolvers added and
  /// left out are taken at once by what is connected over DNS; the rest
  /// from the next connection. The engine's defaults are left unsaid. It
  /// throws what the engine refuses them with.
  Future<void> setDns({List<String>? resolvers, String? mode, String? record, List<String>? off}) async {
    final rs = resolvers ?? dnsResolvers;
    final m = mode ?? dnsMode;
    final rec = record ?? dnsRecord;
    final o = off ?? dnsOff;
    final dns = <String, Object?>{
      if (rs.isNotEmpty) 'resolvers': rs,
      if (m == 'replace' && rs.isNotEmpty) 'mode': 'replace',
      if (rec != 'auto') 'record': rec,
      if (o.isNotEmpty) 'off': o,
    };
    if (dns.isEmpty) {
      settings.remove('dns_tunnel');
    } else {
      settings['dns_tunnel'] = dns;
    }
    notifyListeners();
    await _putSettings();
  }

  /// How the resolvers of what is connected over DNS fare; none when
  /// nothing is.
  Future<List<ResolverHealth>> resolverHealth() async {
    final result = ((await control.call('engine.resolvers')) as Map).cast<String, Object?>();
    return [
      for (final r in (result['resolvers'] as List? ?? const [])) ResolverHealth.fromJson((r as Map).cast<String, Object?>()),
    ];
  }

  /// Whether the engine tells a Novra server how its ways did each time it
  /// connects: on unless turned off (no_report).
  bool get sendsReports => settings['no_report'] != true;

  /// Turns the reports of how the ways did on or off, from the next
  /// connection.
  Future<void> setSendsReports(bool on) async {
    if (on) {
      settings.remove('no_report');
    } else {
      settings['no_report'] = true;
    }
    notifyListeners();
    await _putSettings();
  }

  /// How many connections WARP over MASQUE over HTTP/2 spreads over, as
  /// the settings say: 1 unless they say more.
  int get masqueConnections {
    final n = (settings['experimental'] as Map?)?['masque_connections'];
    return n is num && n >= 1 ? n.toInt() : 1;
  }

  /// Sets how many connections WARP over MASQUE over HTTP/2 spreads over,
  /// from the next connection.
  Future<void> setMasqueConnections(int n) async {
    final experimental = Map<String, Object?>.from((settings['experimental'] as Map?) ?? const {});
    if (n <= 1) {
      experimental.remove('masque_connections');
    } else {
      experimental['masque_connections'] = n;
    }
    if (experimental.isEmpty) {
      settings.remove('experimental');
    } else {
      settings['experimental'] = experimental;
    }
    notifyListeners();
    await _putSettings();
  }

  /// Puts a profile's ways in another order: order lists the chains as
  /// they are now, by index, in the order they are to be in.
  /// Puts a profile's ways in another order, and turns those in [off]
  /// off and the others on; [off] holds places in the old order.
  Future<void> reorder(String id, List<int> order, {Set<int>? off}) async {
    final raw = await control.call('profiles.get', {'id': id});
    if (raw is! Map) throw ControlError(ControlError.notFound, 'no profile $id');
    final profile = raw.cast<String, Object?>();
    final chains = profile['chains'];
    if (chains is! List || chains.length != order.length) {
      throw ControlError(ControlError.invalid, 'the profile changed');
    }
    profile['chains'] = [
      for (final i in order)
        if (off == null)
          chains[i]
        else
          {...(chains[i] as Map).cast<String, Object?>(), 'off': off.contains(i)}..removeWhere((k, v) => k == 'off' && v == false),
    ];
    await control.call('profiles.put', {'profile': profile, 'replace': true});
    await refresh();
  }

  @override
  void dispose() {
    _counting?.cancel();
    _events?.cancel();
    super.dispose();
  }
}
