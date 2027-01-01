// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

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

  /// The kernel it runs on, "Linux 4.14.190", as the engine says it: on a
  /// phone, and on a computer with Linux.
  String kernel = '';

  /// The app's own version.
  String appVersion = '';

  /// The settings as the engine keeps them. They are changed in place and
  /// sent back whole, so that what this app does not show is not lost.
  Map<String, Object?> settings = {};

  /// The language the user chose: "fa", "en", or "" for the phone's.
  String language = '';

  /// The look the user chose: "light", "dark", or "" for the phone's.
  String appearance = '';

  ThemeMode get themeMode => switch (appearance) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  final List<LogLine> log = [];

  /// Empties the log as the app shows it: what comes after is kept.
  void clearLog() {
    log.clear();
    notifyListeners();
  }

  /// The log for whoever is to read it. Its first line says which app and
  /// engine said it, on which kernel, how much they said, and on which day:
  /// the lines have the time of day alone.
  String logText() {
    String day(DateTime? at) => at == null ? '' : at.toIso8601String().substring(0, 10);
    final days = {day(log.firstOrNull?.at), day(log.lastOrNull?.at)}..remove('');
    final head = [
      'Novra app $appVersion',
      'engine $version',
      if (kernel.isNotEmpty) kernel,
      'log level $logLevel',
      if (days.isNotEmpty) days.join(' to '),
      'times in UTC',
    ].join(', ');
    return [head, ...log].join('\n');
  }

  /// Saves the log where the user chooses; false when they went back. Its
  /// name has the day and the time as the lines have them.
  Future<bool> saveLog() {
    final now = DateTime.now().toUtc().toIso8601String();
    return control.saveFile('novra-log-${now.substring(0, 10)}-${now.substring(11, 13)}${now.substring(14, 16)}.txt', logText(), type: 'text/plain');
  }

  /// The most log lines kept: enough for a long run of the engine to be
  /// read back, the tunnel's own lines among them. Past it, the oldest
  /// [_logSlack] go at once, not one with each new line.
  static const _logLimit = 20000;
  static const _logSlack = 1000;

  /// A link the app was opened with, waiting to be shown.
  String? pendingLink;

  /// Why something shared with the app gave no link, waiting to be said:
  /// "no_qr" or "not_novra".
  String? sharedNotice;

  /// That the phone took the VPN from Novra, until it connects again: "other"
  /// where another VPN has its place, "off" where none does; "" otherwise.
  String vpnTaken = '';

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

  /// The newer version of the app that the home page tells of, and where to get it;
  /// null where there is none, or the user closed what was told of it.
  ({String version, String url})? get news {
    final n = _news;
    if (n == null || status.state != EngineState.connected || n.version == _newsClosed) return null;
    return newer(n.version, appVersion) ? n : null;
  }

  ({String version, String url})? _news;
  String _newsClosed = '';
  DateTime? _newsAsked;
  DateTime? _newsNot;
  bool _newsAsking = false;
  Timer? _newsTimer;

  /// How often the newest version of the app is asked for: once a day, while a
  /// connection is on the screen, and not in its first seconds, which are the
  /// user's. What gets no answer is asked again after an hour at the soonest,
  /// and nothing is said of it.
  static const newsEvery = Duration(days: 1);
  static const newsAgain = Duration(hours: 1);
  static const newsAfter = Duration(seconds: 3);
  static const _newsVersionPref = 'news.version';
  static const _newsUrlPref = 'news.url';
  static const _newsAskedPref = 'news.asked';
  static const _newsClosedPref = 'news.closed';

  /// The time, for the tests to set.
  DateTime Function() clock = DateTime.now;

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
    appearance = await control.pref('appearance') ?? '';
    appsMode = AppsMode.parse(await control.pref(_appsMode));
    appsChosen = _chosenOf(await control.pref(_appsList));
    await _loadServerPrefs();
    await _loadNews();
    await refresh();
    await _settleRouting();
    await _settleMode();
    pendingLink = await control.initialLink();
    appVersion = await control.appVersion();
    vpnTaken = await control.vpnTaken();
    loaded = true;
    _count();
    notifyListeners();
    if (updateOnOpen) unawaited(updateSubscriptions().catchError((Object _) => 0));
  }

  /// How often the engine has told its state.
  int _told = 0;

  /// Reads everything again from the engine.
  Future<void> refresh() async {
    final told = _told;
    final answers = await Future.wait([
      control.call('engine.status'),
      control.call('profiles.list'),
      control.call('settings.get'),
    ]);
    final statusJson = (answers[0] as Map).cast<String, Object?>();
    // What it told of its state while it was asked is newer than the answer.
    if (told == _told) status = EngineStatus.fromJson(statusJson);
    version = '${statusJson['version'] ?? ''}';
    kernel = '${statusJson['kernel'] ?? ''}';
    profiles = [
      for (final p in answers[1] as List? ?? const [])
        ProfileSummary.fromJson((p as Map).cast<String, Object?>()),
    ];
    settings = (answers[2] as Map).cast<String, Object?>();
    _count();
    notifyListeners();
    unawaited(_loadIcons());
  }

  /// The pictures of subscriptions, by their names ([Subscription.icon]),
  /// each a PNG. A name is of one picture for good: it is asked for once.
  final Map<String, Uint8List> icons = {};
  final Set<String> _iconsAsked = {};

  Future<void> _loadIcons() async {
    final named = {
      for (final p in profiles)
        if (p.page case final page? when page.icon.isNotEmpty) page.icon,
    };
    icons.removeWhere((name, _) => !named.contains(name));
    for (final name in named) {
      if (icons.containsKey(name) || !_iconsAsked.add(name)) continue;
      try {
        final answer = await control.call('subscriptions.icon', {'icon': name});
        icons[name] = base64Decode('${(answer as Map)['png']}');
        notifyListeners();
      } catch (e) {
        debugPrint('novra: a subscription\'s icon is not shown: $e');
      } finally {
        _iconsAsked.remove(name);
      }
    }
  }

  /// Says whether the screens are being looked at. What was carried is
  /// only asked for while they are: a phone in a pocket is left alone.
  void shown(bool yes) {
    _shown = yes;
    _count();
    if (yes) _askCounts();
    if (yes && vpnTaken.isNotEmpty) unawaited(_askTaken());
  }

  /// Another VPN may have come up since.
  Future<void> _askTaken() async {
    try {
      final now = await control.vpnTaken();
      if (now == vpnTaken) return;
      vpnTaken = now;
      notifyListeners();
    } on ControlError {
      // It stays as it was told.
    }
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
    _newsTimer?.cancel();
    _newsTimer = wanted && loaded ? Timer(_newsIn(), _askNews) : null;
  }

  /// How long until the newest version is to be asked for.
  Duration _newsIn() {
    final now = clock();
    var at = (status.since ?? now).add(newsAfter);
    // A day not over yet; of one that is to come, the clock was put back since.
    if (_newsAsked case final asked? when !asked.isAfter(now) && asked.add(newsEvery).isAfter(at)) at = asked.add(newsEvery);
    if (_newsNot case final not? when not.isAfter(at)) at = not;
    return at.isAfter(now) ? at.difference(now) : Duration.zero;
  }

  Future<void> _loadNews() async {
    final version = await control.pref(_newsVersionPref) ?? '';
    final url = await control.pref(_newsUrlPref) ?? '';
    if (version.isNotEmpty && url.isNotEmpty) _news = (version: version, url: url);
    _newsClosed = await control.pref(_newsClosedPref) ?? '';
    final asked = int.tryParse(await control.pref(_newsAskedPref) ?? '');
    if (asked != null) _newsAsked = DateTime.fromMillisecondsSinceEpoch(asked);
  }

  Future<void> _askNews() async {
    if (_newsAsking || !_shown || status.state != EngineState.connected) return;
    _newsAsking = true;
    _newsNot = clock().add(newsAgain);
    try {
      final found = await newerApp();
      _news = found;
      _newsAsked = clock();
      notifyListeners();
      await control.setPref(_newsVersionPref, found?.version ?? '');
      await control.setPref(_newsUrlPref, found?.url ?? '');
      await control.setPref(_newsAskedPref, '${_newsAsked!.millisecondsSinceEpoch}');
    } catch (_) {
      // No answer: nothing is said, and it is asked again later.
    } finally {
      _newsAsking = false;
      _count();
    }
  }

  /// Closes what the home page tells of a newer version: it is not told of that one
  /// again.
  Future<void> closeNews() async {
    final n = _news;
    if (n == null) return;
    _newsClosed = n.version;
    notifyListeners();
    await control.setPref(_newsClosedPref, n.version);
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
    final cdnJson = event['cdn_scan'];
    final shared = event['shared'];
    final taken = event['taken'];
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
      _told++;
      status = EngineStatus.fromJson(statusJson.cast<String, Object?>());
      _count();
    } else if (logJson is Map) {
      log.add(LogLine.fromJson(logJson.cast<String, Object?>()));
      if (log.length > _logLimit + _logSlack) {
        log.removeRange(0, log.length - _logLimit);
      }
    } else if (link is String) {
      pendingLink = link;
    } else if (shared is String) {
      sharedNotice = shared;
    } else if (taken is String) {
      if (taken.isNotEmpty) debugPrint('novra: the phone took the VPN, $taken');
      vpnTaken = taken;
    } else if (cdnJson is Map) {
      cdnSearch = CdnSearch.fromJson(cdnJson.cast<String, Object?>());
      // What carried the way is now first among the user's addresses:
      // the settings are read again with it.
      if (cdnSearch!.state == 'done') refresh().catchError((Object _) {});
    } else if (scanJson is Map) {
      search = ResolverSearch.fromJson(scanJson.cast<String, Object?>());
      // What was found is now in the profile, first: its link is read
      // again with it.
      if (search!.state == 'done') refresh().catchError((Object _) {});
    } else if (event['profile'] is String) {
      // Its server gave other ways, or its page was fetched again.
      refresh().catchError((Object _) {});
      return;
    } else {
      return;
    }
    notifyListeners();
  }

  Future<void> connect({int? way}) async {
    final id = chosen;
    if (id.isEmpty) return;
    await control.connect(id, way: way);
  }

  Future<void> disconnect() => control.disconnect();

  /// Makes a profile the one that is connected, and, if one is connected
  /// or connecting, connects it in its place: the engine switches, and
  /// keeps the tunnel up meanwhile unless the settings say not to.
  Future<void> switchTo(String id) async {
    final busy = status.state.busy;
    if (id == chosen && busy) return;
    await choose(id);
    if (!busy) return;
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
      await setRules(await _usualRules());
    } catch (_) {
      // The routing is as the engine has it; nothing here is needed to
      // connect.
    }
  }

  static const _routingStarted = 'routing.started';

  /// The rules a new install starts with: the home network, and the sites
  /// of the phone's country where the engine has a list for it, directly.
  Future<List<RouteRule>> _usualRules() async {
    final country = (await control.country()).toLowerCase();
    var known = false;
    if (RegExp(r'^[a-z]{2}$').hasMatch(country)) {
      await loadCountries();
      known = engineCountries.contains(country);
    }
    return [
      const RouteRule(kind: RuleKind.home, action: RuleAction.direct),
      if (known) RouteRule(kind: RuleKind.country, values: [country], action: RuleAction.direct),
    ];
  }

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
    // On Windows and macOS, the file that installs it there.
    if (onDesktop && desktopFile.isNotEmpty) {
      for (final a in (r['assets'] as List? ?? const [])) {
        final asset = (a as Map).cast<String, Object?>();
        if (asset['name'] == desktopFile) url = '${asset['url'] ?? url}';
      }
    }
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

  /// The search of a CDN under way, or the last one.
  CdnSearch? cdnSearch;

  /// Starts a search for addresses of a CDN that work on the network the
  /// phone is on (clean IPs), for a profile's way through it, in [ranges]
  /// (Cloudflare's if none). Those that carry the way go first among the
  /// user's own ([cdnAddresses]); how it goes is [cdnSearch].
  Future<void> searchCdn(String profile, {List<String> ranges = const []}) async {
    cdnSearch = CdnSearch(profile: profile, state: 'searching');
    notifyListeners();
    try {
      await control.call('cdn.scan', {'profile': profile, if (ranges.isNotEmpty) 'ranges': ranges, 'keep': true});
    } catch (_) {
      cdnSearch = null;
      notifyListeners();
      rethrow;
    }
  }

  /// Calls the search of a CDN under way off; the engine says when it has
  /// ended.
  Future<void> stopCdnSearch() async {
    await control.call('cdn.cancel');
  }

  Map<String, Object?> get _cdn => ((settings['cdn'] as Map?) ?? const {}).cast<String, Object?>();

  List<String> _cdnList(String key) => [for (final v in (_cdn[key] is List ? _cdn[key] as List : const [])) '$v'];

  /// The user's own addresses of a CDN (clean IPs), which every way
  /// through a CDN tries first.
  List<String> get cdnAddresses => _cdnList('addresses');

  int _cdnNumber(String key) => _cdn[key] is num ? (_cdn[key] as num).toInt() : 0;

  /// The user's own of how the ways through a CDN begin: the names shown
  /// in the server's place, how far such a message goes, where one that goes
  /// in two parts is cut, and the forms in their order. None (or 0) is
  /// automatic: what the way's server gives, else what comes with the app
  /// ([cdnNow] says which holds).
  List<String> get cdnNames => _cdnList('names');
  int get cdnTtl => _cdnNumber('ttl');
  int get cdnSplit => _cdnNumber('split');
  int get cdnRecord => _cdnNumber('record');
  List<String> get cdnForms => _cdnList('forms');

  /// Puts the user's own addresses of a CDN; the ways built from now on
  /// take them. It throws what the engine refuses them with.
  Future<void> setCdnAddresses(List<String> addresses) => setCdn(addresses: addresses);

  /// Puts what is given of the user's own for the ways through a CDN, and
  /// leaves the rest; none (or 0) is automatic again. It throws what the
  /// engine refuses it with.
  Future<void> setCdn({List<String>? addresses, List<String>? names, int? ttl, int? split, int? record, List<String>? forms}) async {
    final cdn = Map<String, Object?>.from(_cdn);
    for (final (key, list) in [('addresses', addresses), ('names', names), ('forms', forms)]) {
      if (list != null) list.isEmpty ? cdn.remove(key) : cdn[key] = list;
    }
    for (final (key, n) in [('ttl', ttl), ('split', split), ('record', record)]) {
      if (n != null) n == 0 ? cdn.remove(key) : cdn[key] = n;
    }
    if (cdn.isEmpty) {
      settings.remove('cdn');
    } else {
      settings['cdn'] = cdn;
    }
    notifyListeners();
    await _putSettings();
  }

  /// What holds of a profile's ways through a CDN on the network there is,
  /// and where each setting comes from.
  Future<CdnNow> cdnNow(String profile) async =>
      CdnNow.fromJson(((await control.call('cdn.now', {'id': profile})) as Map).cast<String, Object?>());

  Map<String, Object?> get _warp => ((settings['warp'] as Map?) ?? const {}).cast<String, Object?>();

  /// The user's own of one of the lists WARP is looked for with
  /// ([warpLists]); none is what comes with the app.
  List<String> warpOwn(String list) => warpListOf(_warp, list);

  /// Puts the user's own in the place of one of the lists WARP is looked
  /// for with, and leaves the rest; none is what comes with the app again.
  /// The ways to WARP built from now on take it. It throws what the engine
  /// refuses it with.
  Future<void> setWarp(String list, List<String> own) async {
    final warp = Map<String, Object?>.from(_warp);
    final [first, ...rest] = list.split('.');
    final inside = rest.isEmpty ? warp : Map<String, Object?>.from((warp[first] as Map?) ?? const {});
    final name = rest.isEmpty ? first : rest.single;
    if (own.isEmpty) {
      inside.remove(name);
    } else {
      inside[name] = switch (name) {
        'ports' => [for (final port in own) int.parse(port)],
        'fill' => own.first,
        _ => own,
      };
    }
    if (rest.isNotEmpty) inside.isEmpty ? warp.remove(first) : warp[first] = inside;
    if (warp.isEmpty) {
      settings.remove('warp');
    } else {
      settings['warp'] = warp;
    }
    notifyListeners();
    await _putSettings();
  }

  /// What WARP is looked for with, and where each list comes from.
  Future<WarpNow> warpNow() async => WarpNow.fromJson(((await control.call('warp.now')) as Map).cast<String, Object?>());

  /// Whether a profile has a way through a CDN, whose addresses can be
  /// looked for.
  static bool hasCdnWay(ProfileSummary profile) => profile.chains.any((chain) => chain.any((stage) => stage.split(':').first == 'cdn'));

  /// Whether a profile has a way that begins with the server's own name to be
  /// seen: through a CDN, or straight to it over TLS. What [CdnNow] says is of
  /// these.
  static bool hasNamedWay(ProfileSummary profile) => profile.chains.any((chain) => chain.any((stage) {
        final [kind, ...form] = stage.split(':');
        return switch (kind) {
          'cdn' || 'tls' => true,
          'xhttp' => form.isEmpty || !(form.first.startsWith('h3') || form.first == 'plain'),
          _ => false,
        };
      }));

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

  Future<void> setAppearance(String code) async {
    appearance = code;
    notifyListeners();
    await control.setPref('appearance', code);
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

  /// Whether how much each network lets a connection carry before it stops it is
  /// learned, for the next to be made before that: as the user set it; else as the
  /// owner of the server connected to has it, or on (the engine's default).
  bool get waysLearn => switch ((settings['ways'] as Map?)?['learn']) {
        'off' => false,
        'auto' => true,
        _ => !status.learnOff,
      };

  /// Whether the WebRTC ways open their channels with the phone's own
  /// browser, on Android (the engine's default).
  bool get waysBrowser => (settings['ways'] as Map?)?['browser'] != 'off';

  /// Whether, while connected, the other ways are tried now and then so
  /// that what is known of them stays fresh (the engine's default).
  bool get waysCheck => (settings['ways'] as Map?)?['check'] != 'off';

  /// Sets how a session with a Novra server is carried, from the next
  /// connection. The engine's defaults are left unsaid.
  Future<void> setWays(String mode, int most) => _setWays(mode: mode, most: most);

  /// Sets how many connections a way carries, from the next connection.
  Future<void> setLanes(int lanes) => _setWays(lanes: lanes);

  /// Sets whether the ways' connections are renewed now and then.
  Future<void> setRenew(bool renew) => _setWays(renew: renew);

  /// Sets whether how much each network lets a connection carry is learned, at
  /// once. What the user chose is said, on too: it is theirs, whatever a server says.
  Future<void> setLearn(bool learn) => _setWays(learn: learn ? 'auto' : 'off');

  /// Sets whether the WebRTC ways use the phone's own browser.
  Future<void> setBrowser(bool browser) => _setWays(browser: browser);

  /// Sets whether the other ways are tried now and then.
  Future<void> setCheck(bool check) => _setWays(check: check);

  /// The user's own of what goes ahead of the ways over UDP that begin so, in the place of
  /// what a server gives.
  List<Beginning> get firsts => [
        for (final b in ((settings['ways'] as Map?)?['firsts'] as List? ?? const []))
          if (b is Map) Beginning.fromJson(b.cast<String, Object?>()),
      ];

  /// Puts them, and leaves the rest; none is what the server gives again. The ways there are
  /// may be others with them ([ProfileSummary.unwritten]). It throws what the engine refuses
  /// them with.
  Future<void> setFirsts(List<Beginning> list) async {
    try {
      await _setWays(firsts: list);
    } finally {
      await refresh();
    }
  }

  /// What is wrong with them, if anything.
  Future<BeginningWrong?> wrongFirsts(List<Beginning> list) async {
    final answer = await control.call('firsts.check', {
      'firsts': [for (final b in list) b.toJson()],
    });
    final wrong = answer is Map ? answer['wrong'] : null;
    return wrong is Map ? BeginningWrong.fromJson(wrong.cast<String, Object?>()) : null;
  }

  Future<void> _setWays({String? mode, int? most, int? lanes, bool? renew, String? learn, bool? browser, bool? check, List<Beginning>? firsts}) async {
    mode ??= waysMode;
    most ??= waysMost;
    lanes ??= waysLanes;
    renew ??= waysRenew;
    final learned = learn ?? (settings['ways'] as Map?)?['learn'];
    final written = firsts ?? this.firsts;
    browser ??= waysBrowser;
    check ??= waysCheck;
    final ways = <String, Object?>{};
    if (mode != 'standby') ways['mode'] = mode;
    if (mode != 'one' && most > 2) ways['most'] = most.clamp(2, 4);
    if (lanes != 2) ways['lanes'] = lanes.clamp(1, 4);
    if (!renew) ways['renew'] = 'off';
    if (learned == 'auto' || learned == 'off') ways['learn'] = learned;
    if (!browser) ways['browser'] = 'off';
    if (!check) ways['check'] = 'off';
    if (written.isNotEmpty) ways['firsts'] = [for (final b in written) b.toJson()];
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

  /// How much the engine logs: "debug", "info", "warn", "error" or
  /// "none" (log.level; info when unset).
  String get logLevel {
    final level = (settings['log'] as Map?)?['level'];
    return level is String && level.isNotEmpty ? level : 'info';
  }

  /// Keeps the engine's log at level from now on.
  Future<void> setLogLevel(String level) async {
    if (level == 'info') {
      settings.remove('log');
    } else {
      settings['log'] = {'level': level};
    }
    notifyListeners();
    await _putSettings();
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
  /// they are now, by index, in the order they are to be in. Turns those
  /// in [off] off and the others on; [off] holds places in the old order.
  /// [was] is the profile as the user saw it: where its ways are others
  /// since, as its server gave them, nothing is changed.
  Future<void> reorder(String id, List<int> order, {Set<int>? off, ProfileSummary? was}) async {
    final now = profiles.where((p) => p.id == id).firstOrNull;
    if (was != null && now != null && '${was.chains}' != '${now.chains}') {
      throw ControlError(ControlError.invalid, 'the profile changed');
    }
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

  // The servers: as groups, pinged, in an order.

  /// The profiles that came from no page.
  List<ProfileSummary> get localProfiles => _ordered([for (final p in profiles) if (p.page == null) p]);

  /// The pages profiles came from, each with its profiles, in the order
  /// the pages first come in the list.
  List<SubscriptionGroup> get subscriptionGroups {
    final groups = <String, List<ProfileSummary>>{};
    final pages = <String, Subscription>{};
    for (final p in profiles) {
      final page = p.page;
      if (page == null) continue;
      (groups[page.url] ??= []).add(p);
      pages[page.url] ??= page;
    }
    return [for (final url in groups.keys) SubscriptionGroup(page: pages[url]!, profiles: _ordered(groups[url]!))];
  }

  /// The order the servers are listed in: as added, by name, or by ping.
  String sortBy = 'added';

  /// The groups the user closed, by their page ("" for the local ones).
  Set<String> closed = {};

  /// What the last ping of each profile found, and the profiles being
  /// pinged now.
  Map<String, PingResult> pings = {};
  Set<String> pinging = {};

  /// How profiles are pinged: how long each may take, how many at once,
  /// and the page asked for ("" for the engine's).
  int pingSeconds = 5;
  int pingParallel = 4;
  String pingUrl = '';

  static const _sortBy = 'servers.sort';
  static const _closed = 'servers.closed';
  static const _pingSeconds = 'ping.seconds';
  static const _pingParallel = 'ping.parallel';
  static const _pingUrl = 'ping.url';

  Future<void> _loadServerPrefs() async {
    sortBy = await control.pref(_sortBy) ?? 'added';
    final closedText = await control.pref(_closed) ?? '';
    closed = {for (final c in closedText.split('\n')) if (c.isNotEmpty) c};
    if (closedText.startsWith('\n')) closed.add('');
    pingSeconds = int.tryParse(await control.pref(_pingSeconds) ?? '') ?? 5;
    pingParallel = int.tryParse(await control.pref(_pingParallel) ?? '') ?? 4;
    pingUrl = await control.pref(_pingUrl) ?? '';
  }

  List<ProfileSummary> _ordered(List<ProfileSummary> list) {
    switch (sortBy) {
      case 'name':
        list.sort((a, b) => a.shown.toLowerCase().compareTo(b.shown.toLowerCase()));
      case 'ping':
        // Those that answered first, the fastest first; then those that
        // did not, then those not pinged, each as they were.
        int rank(ProfileSummary p) {
          final r = pings[p.id];
          if (r == null) return 1 << 30;
          return r.answered ? r.ms : (1 << 29);
        }
        final index = {for (var i = 0; i < list.length; i++) list[i].id: i};
        list.sort((a, b) {
          final c = rank(a).compareTo(rank(b));
          return c != 0 ? c : index[a.id]!.compareTo(index[b.id]!);
        });
    }
    return list;
  }

  Future<void> setSortBy(String by) async {
    sortBy = by;
    notifyListeners();
    await control.setPref(_sortBy, by);
  }

  /// Opens or closes a group of servers: a page's, or "" for the local
  /// ones.
  Future<void> toggleGroup(String page) async {
    if (!closed.remove(page)) closed.add(page);
    notifyListeners();
    // The local group, "", is kept as an empty first line.
    await control.setPref(_closed, [if (closed.contains('')) '', ...closed.where((c) => c.isNotEmpty)].join('\n'));
  }

  Future<void> setPing({int? seconds, int? parallel, String? url}) async {
    if (seconds != null) {
      pingSeconds = seconds;
      await control.setPref(_pingSeconds, '$seconds');
    }
    if (parallel != null) {
      pingParallel = parallel;
      await control.setPref(_pingParallel, '$parallel');
    }
    if (url != null) {
      pingUrl = url.trim();
      await control.setPref(_pingUrl, pingUrl);
    }
    notifyListeners();
  }

  /// Pings a subscription's servers, each of their ways on its own, and
  /// connects to the one that answered soonest, over its soonest way: in
  /// place of the one connected, if one is. The server it chose, or null
  /// when none answered.
  Future<ProfileSummary?> autoConnect(SubscriptionGroup group) async {
    final ids = [for (final p in group.profiles) p.id];
    await _ping(ids, ways: true);
    PingResult? best;
    for (final id in ids) {
      final r = pings[id];
      if (r == null || !r.answered) continue;
      if (best == null || r.ms < best.ms) best = r;
    }
    if (best == null) return null;
    final chosenId = best.id;
    // Connected to it already: the engine keeps its best way by itself.
    if (status.state.busy && status.profile == chosenId) return profiles.firstWhere((p) => p.id == chosenId);
    await choose(chosenId);
    await connect(way: best.way);
    return profiles.firstWhere((p) => p.id == best!.id, orElse: () => group.profiles.first);
  }

  /// Pings profiles, every one unless said which: how long a page takes
  /// through each.
  Future<void> ping([List<String>? ids]) => _ping(ids);

  /// [ping]; with [ways], through each of their ways on its own, the
  /// soonest named.
  Future<void> _ping(List<String>? ids, {bool ways = false}) async {
    final asked = ids ?? [for (final p in profiles) p.id];
    if (asked.isEmpty) return;
    pinging.addAll(asked);
    for (final id in asked) {
      pings.remove(id);
    }
    notifyListeners();
    try {
      final result = await control.call('profiles.ping', {
        'ids': asked,
        if (pingUrl.isNotEmpty) 'url': pingUrl,
        'timeout_ms': pingSeconds * 1000,
        'parallel': pingParallel,
        if (ways) 'ways': true,
      });
      for (final r in result as List? ?? const []) {
        final p = PingResult.fromJson((r as Map).cast<String, Object?>());
        pings[p.id] = p;
      }
    } finally {
      pinging.removeAll(asked);
      notifyListeners();
    }
  }

  /// Times each of [ways] of a profile on its own, on or off, as the ways
  /// screen has them: how each did, by its index in the profile's order.
  Future<Map<int, WayPing>> pingWays(String id, List<int> ways) async {
    final result = await control.call('profiles.ping', {
      'ids': [id],
      if (pingUrl.isNotEmpty) 'url': pingUrl,
      'timeout_ms': pingSeconds * 1000,
      'ways': true,
      'only': ways,
    });
    final list = result as List? ?? const [];
    if (list.isEmpty) return {};
    final r = PingResult.fromJson((list.first as Map).cast<String, Object?>());
    return {for (final w in r.ways) w.way: w};
  }

  /// The servers added by hand that the last ping found no answer through, in
  /// time: those that are offered for deletion. A subscription's are its page's to
  /// give and to take away: one that is off now may answer in a quarter of an hour.
  List<String> get timedOut => [
        for (final p in localProfiles)
          if (pings[p.id]?.reason == 'timeout' && !(status.state.busy && status.profile == p.id)) p.id,
      ];

  /// Deletes profiles, the one in use aside.
  Future<void> deleteProfiles(List<String> ids) async {
    for (final id in ids) {
      if (status.state.busy && status.profile == id) continue;
      await control.call('profiles.delete', {'id': id});
      pings.remove(id);
    }
    await refresh();
  }

  // Subscriptions.

  /// What is asked of the subscriptions' pages (subscriptions).
  Map<String, Object?> get _subs => ((settings['subscriptions'] as Map?) ?? const {}).cast<String, Object?>();

  /// Whether every subscription is fetched again when the app opens, as it
  /// is unless the user turned it off: with it comes what the servers give
  /// for the ways, changed since.
  bool get updateOnOpen => _subs['on_open'] != false;

  /// What the engine calls itself to the pages: "" for Novra.
  String get userAgent => '${_subs['user_agent'] ?? ''}';

  Future<void> setSubscriptions({bool? onOpen, String? agent}) async {
    final subs = Map<String, Object?>.from(_subs);
    if (onOpen != null) subs['on_open'] = onOpen;
    if (agent != null) {
      agent.trim().isEmpty ? subs.remove('user_agent') : subs['user_agent'] = agent.trim();
    }
    if (subs.isEmpty) {
      settings.remove('subscriptions');
    } else {
      settings['subscriptions'] = subs;
    }
    notifyListeners();
    await _putSettings();
  }

  /// Fetches every page again; how many gave something new.
  Future<int> updateSubscriptions() async {
    var changed = 0;
    final groups = subscriptionGroups;
    if (groups.isEmpty) return 0;
    for (final group in groups) {
      try {
        final result = (await control.call('profiles.refresh', {'id': group.profiles.first.id}) as Map).cast<String, Object?>();
        if (result['changed'] == true) changed++;
      } on ControlError {
        // A page that cannot be fetched now is fetched again later.
      }
    }
    await refresh();
    return changed;
  }

  /// Fetches a page again; whether it gave something new.
  Future<bool> updateSubscription(SubscriptionGroup group) => refreshSubscription(group.profiles.first.id);

  /// Changes what is asked of a page: its name, how often it is fetched,
  /// its address.
  Future<void> setSubscription(String url, {String? name, int? hours, String? newUrl}) async {
    await control.call('subscriptions.set', {
      'url': url,
      'name': ?name,
      'hours': ?hours,
      if (newUrl != null && newUrl != url) 'new_url': newUrl,
    });
    await refresh();
  }

  /// Deletes every profile a page gave.
  Future<void> deleteSubscription(String url) async {
    await control.call('subscriptions.delete', {'url': url});
    await refresh();
  }

  // Where the tunnel comes out.

  Future<ExitAddress> address() async =>
      ExitAddress.fromJson(((await control.call('engine.address')) as Map).cast<String, Object?>());

  // How a computer's programs reach the tunnel: all of them through the
  // tunnel device (VPN), or those that follow the system's proxy settings
  // through the engine's proxies (proxy).

  /// Whether the whole computer's traffic goes into the tunnel device.
  bool get vpnMode => _tun['enabled'] == true;

  /// Where the HTTP proxy the system's settings point at listens, in the
  /// proxy mode.
  static const systemProxyListen = '127.0.0.1:10809';

  /// The first time the app meets the engine where it installs it, the
  /// computer is taken to the VPN mode: what a user of a VPN expects.
  Future<void> _settleMode() async {
    if (!installsEngine || await control.pref(_modeChosen) != null) return;
    await setVpnMode(true);
  }

  static const _modeChosen = 'mode-chosen';

  /// Takes the computer to the VPN mode, or to the proxy mode; from the
  /// next connection.
  Future<void> setVpnMode(bool vpn) async {
    await control.setPref(_modeChosen, vpn ? 'vpn' : 'proxy');
    final tun = Map<String, Object?>.from(_tun);
    if (vpn) {
      tun['enabled'] = true;
    } else {
      tun.remove('enabled');
    }
    settings['tun'] = tun;
    _fitSystemProxy();
    notifyListeners();
    await _putSettings();
  }

  /// Points the system's proxy settings at the engine in the proxy mode,
  /// where the system has them; not while the proxies are shared, since
  /// the system's programs are not given their password.
  void _fitSystemProxy() {
    if (!systemProxyHere) return;
    if (vpnMode || sharing) {
      settings.remove('system_proxy');
      return;
    }
    final listen = '${((settings['http'] as Map?) ?? const {})['listen'] ?? ''}';
    if (listen.isEmpty || listen == 'off') settings['http'] = {'listen': systemProxyListen};
    settings['system_proxy'] = true;
  }

  /// The engine's version the app was built with (NOVRA_ENGINE_VERSION,
  /// as v1.2.3); empty where unknown.
  static const engineBuilt = String.fromEnvironment('NOVRA_ENGINE_VERSION');

  /// Whether the computer's engine is not the one that came with the app,
  /// where the app installs it: after the app was updated on macOS.
  bool get engineBehind =>
      installsEngine && engineBuilt.isNotEmpty && version.isNotEmpty && !version.split(' ').contains(engineBuilt);

  /// Puts the engine that came with the app in place of the computer's,
  /// asking for the computer's password.
  Future<void> updateEngine() async {
    await control.installEngine();
    // The engine starts again: it is waited for, and read again.
    for (var i = 0; i < 40; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      try {
        await refresh();
        if (!engineBehind) break;
      } catch (_) {
        // Not answering yet.
      }
    }
    notifyListeners();
  }

  // The tunnel device, as the settings have it.

  Map<String, Object?> get _tun => ((settings['tun'] as Map?) ?? const {}).cast<String, Object?>();

  Future<void> _setTun(void Function(Map<String, Object?> tun) change) async {
    final tun = Map<String, Object?>.from(_tun);
    change(tun);
    settings['tun'] = tun;
    notifyListeners();
    await _putSettings();
  }

  /// The resolvers names are looked up at through the tunnel.
  List<String> get tunnelDns => [for (final r in (_tun['dns'] as List? ?? const [])) '$r'];

  Future<void> setTunnelDns(List<String> resolvers) => _setTun((tun) => tun['dns'] = resolvers);

  /// IPv4 alone through the tunnel, or IPv6 too.
  bool get ipv4Only => _tun['ipv4_only'] == true;

  Future<void> setIpv4Only(bool on) => _setTun((tun) => on ? tun['ipv4_only'] = true : tun.remove('ipv4_only'));

  /// Whether the tunnel stays up while another server connects.
  bool get keepsTunnel => _tun['close_on_switch'] != true;

  Future<void> setKeepsTunnel(bool on) => _setTun((tun) => on ? tun.remove('close_on_switch') : tun['close_on_switch'] = true);

  // Sharing the tunnel with the devices around: SOCKS5 and HTTP on every
  // address the phone has, with a name and password.

  static const sharePorts = (socks5: 10808, http: 10809);

  Map<String, Object?> get _socks5 => ((settings['socks5'] as Map?) ?? const {}).cast<String, Object?>();

  /// Whether the proxies listen where other devices reach them.
  bool get sharing => '${_socks5['listen'] ?? ''}'.startsWith('0.0.0.0:');

  String get shareUser => '${_socks5['username'] ?? ''}';
  String get sharePassword => '${_socks5['password'] ?? ''}';

  /// Shares the tunnel, with a name and password made now unless there
  /// are some, or stops; [newPassword] makes another.
  Future<void> setSharing(bool on, {bool newPassword = false}) async {
    if (on) {
      final user = shareUser.isNotEmpty ? shareUser : 'novra';
      final password = sharePassword.isNotEmpty && !newPassword ? sharePassword : makePassword();
      settings['socks5'] = {'listen': '0.0.0.0:${sharePorts.socks5}', 'username': user, 'password': password};
      settings['http'] = {'listen': '0.0.0.0:${sharePorts.http}', 'username': user, 'password': password};
    } else {
      settings['socks5'] = {'listen': onDesktop ? '127.0.0.1:1080' : 'off'};
      settings.remove('http');
    }
    _fitSystemProxy();
    notifyListeners();
    await _putSettings();
  }

  /// A password of twelve letters and digits, easy to type on another
  /// device.
  static String makePassword() {
    const letters = 'abcdefghjkmnpqrstuvwxyz23456789';
    final r = Random.secure();
    return String.fromCharCodes([for (var i = 0; i < 12; i++) letters.codeUnitAt(r.nextInt(letters.length))]);
  }

  // A backup: the servers, the pages they came from, and the settings.

  /// Saves a backup where the user chooses; false when they went back.
  Future<bool> exportBackup() async {
    final backup = await control.call('backup.export');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    return control.saveFile('novra-backup-$day.json', const JsonEncoder.withIndent('  ').convert(backup));
  }

  /// Takes a backup: its servers beside these or in their place; how
  /// many servers it held.
  Future<int> importBackup(String text, {required bool replace}) async {
    Object? backup;
    try {
      backup = jsonDecode(text);
    } on FormatException {
      throw ControlError(ControlError.invalid, 'not a Novra backup');
    }
    if (backup is! Map || backup['novra_backup'] == null) throw ControlError(ControlError.invalid, 'not a Novra backup');
    final result = (await control.call('backup.import', {'backup': backup, 'replace': replace}) as Map).cast<String, Object?>();
    pings.clear();
    await refresh();
    return (result['profiles'] as num?)?.toInt() ?? 0;
  }

  // Putting things back as they were.

  /// Deletes every server, the one in use aside.
  Future<void> deleteAllServers() => deleteProfiles([for (final p in profiles) p.id]);

  /// The routing as a new install has it: the rules it starts with, and
  /// nothing else.
  Future<void> resetRouting() async {
    settings['routing'] = <String, Object?>{};
    await _putSettings();
    await setRules(await _usualRules(), otherwise: RuleAction.parse(null));
  }

  /// The DNS through the tunnel, and over DNS, as they were first.
  Future<void> resetDns() async {
    settings.remove('dns_tunnel');
    await _setTun((tun) => tun.remove('dns'));
  }

  // The routing's lists.

  Future<List<GeoFile>> geoFiles() async {
    final info = ((await control.call('geo.info')) as Map).cast<String, Object?>();
    return [for (final f in (info['files'] as List? ?? const [])) GeoFile.fromJson((f as Map).cast<String, Object?>())];
  }

  /// Downloads the lists again, of a kind or both.
  Future<void> updateGeo([String kind = '']) => control.call('geo.update', {if (kind.isNotEmpty) 'kind': kind}).then((_) {});

  /// The lists built in, in the place of those downloaded.
  Future<void> resetGeo() => control.call('geo.reset').then((_) {});

  @override
  void dispose() {
    _counting?.cancel();
    _newsTimer?.cancel();
    _events?.cancel();
    super.dispose();
  }
}
