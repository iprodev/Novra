// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:novra/control.dart';
import 'package:novra/models.dart';

/// What the engine itself answered, written by its own test
/// (mobile/contract_test.go in the core). The stand-in below starts from it, so that
/// the app is tested with the shapes the engine sends.
final Map<String, Object?> engineAnswers =
    (jsonDecode(File('test/fixtures/api.json').readAsStringSync()) as Map).cast<String, Object?>();

Map<String, Object?> _answer(String name) =>
    (jsonDecode(jsonEncode(engineAnswers[name])) as Map).cast<String, Object?>();

/// An engine and a phone for tests: it keeps profiles and settings as the
/// real ones do, and connects at once unless told otherwise.
class FakeControl implements Control {
  final calls = <String>[];
  final prefs = <String, String>{};
  final profiles = <Map<String, Object?>>[];
  Map<String, Object?> settings = _answer('settings.get, new');
  Map<String, Object?> status = {..._answer('engine.status, new'), 'version': 'novra test'};
  String? opened;
  final openedUrls = <String>[];

  /// The newest release releases.latest says there is.
  String latestRelease = 'v1.2.3';
  bool denyVpn = false;
  bool warpDown = false;

  /// What the last warp.register was asked with.
  Map<String, Object?>? warpAsked;

  /// What engine.resolvers says of a resolver besides what was recorded,
  /// by its address.
  final resolverChanges = <String, Map<String, Object?>>{};

  /// What engine.resolvers says of the profile's server, asked itself; null
  /// where it is not.
  Map<String, Object?>? itself;

  /// What the last scan.start was asked with.
  Map<String, Object?>? scanAsked;

  /// What the last cdn.scan was asked with.
  Map<String, Object?>? cdnAsked;

  /// What the server of a profile gives for its ways through a CDN, by the
  /// profile's id ("names", "ttl", "forms", "clean"), and whether the
  /// network stops connections by their name; whether this system shows it
  /// another; and an engine that is not asked about any of it.
  final cdnGiven = <String, Map<String, Object?>>{};
  bool cdnStops = false;
  bool cdnDecoys = true;
  bool cdnUnasked = false;

  /// An engine that is not asked what WARP is looked for with.
  bool warpUnasked = false;

  /// What the last profiles.put was asked with.
  Map<String, Object?>? putAsked;

  /// What the last routing.import was asked with.
  Map<String, Object?>? xrayAsked;

  /// What the last subscriptions.set, profiles.ping and backup.import
  /// were asked with; whether geo.reset was asked.
  Map<String, Object?>? subscriptionAsked;
  Map<String, Object?>? pingAsked;
  Map<String, Object?>? backupAsked;
  bool geoReset = false;

  /// The pictures of subscriptions the engine has, in base64, by their
  /// names: the recorded one; and those that were asked for.
  final icons = <String, String>{'bb9149688cad02c94523370d1d3b027f': '${_answer('subscriptions.icon')['png']}'};
  final iconAsked = <String>[];

  /// What profiles.ping answers for a profile, where not 120 ms.
  final pingAnswers = <String, Map<String, Object?>>{};

  /// What profiles.ping with ways answers for a way, by its index, where
  /// not 120 ms.
  final wayPingAnswers = <int, Map<String, Object?>>{};

  /// What the phone saves, and what file it opens; its addresses; whether
  /// its VPN settings were opened.
  final saved = <String, String>{};
  String? fileToOpen;
  List<String> phoneAddresses = const ['192.168.43.1 wlan0'];
  bool vpnSettingsOpened = false;

  /// What the phone did with the VPN: "other", "off", or "" for nothing.
  String taken = '';

  /// What engine.faster answers, and what the speed test waits for
  /// before it answers, if anything.
  Map<String, Object?> fasterAnswer = {
    'chain': 0,
    'way': '162.159.198.2:443, with the server name, the ClientHello in pieces',
    'way_ms': 640,
    'fastest': '162.159.199.243:443, with the server name, the ClientHello whole',
    'fastest_ms': 120,
    'tried': 17,
    'answered': 9,
    'moved': true,
  };
  Completer<void>? speedGate;

  /// The phone's apps, and what its camera and pictures read: a QR
  /// code's text, null for a user who went back, or an error.
  List<PhoneApp> phoneApps = const [
    PhoneApp(package: 'org.telegram.messenger', name: 'Telegram'),
    PhoneApp(package: 'com.instagram.android', name: 'Instagram'),
    PhoneApp(package: 'ir.bank.app', name: 'Bank'),
    PhoneApp(package: 'com.google.android.gms', name: 'Google Play services', system: true),
  ];
  Object? camera;
  Object? picture;
  String? cameraPrompt;
  // Events are delivered as they are sent, so that a test sees what an
  // event did without waiting for it.
  final _events = StreamController<Map<String, Object?>>.broadcast(sync: true);

  void emit(Map<String, Object?> event) => _events.add(event);

  /// How long a connection has been up when it is said to be connected.
  Duration upFor = Duration.zero;

  void setState(String state,
      {String chain = '',
      String error = '',
      List<String> trying = const [],
      List<String> extra = const [],
      String refusal = '',
      String steadiness = '',
      bool stalled = false,
      String silent = '',
      bool learnOff = false,
      Map<String, Object?>? account}) {
    status = {...status, 'state': state, 'chain': chain, 'error': error, 'trying': trying, 'refusal': refusal};
    if (steadiness.isNotEmpty) {
      status['steadiness'] = steadiness;
    } else {
      status.remove('steadiness');
    }
    if (stalled) {
      status['stalled'] = true;
    } else {
      status.remove('stalled');
    }
    if (silent.isNotEmpty) {
      status['silent'] = silent;
    } else {
      status.remove('silent');
    }
    if (learnOff) {
      status['learn_off'] = true;
    } else {
      status.remove('learn_off');
    }
    if (state == 'connected') {
      status['since'] = DateTime.now().subtract(upFor).toIso8601String();
    } else {
      status.remove('since');
    }
    if (extra.isNotEmpty) {
      status['extra'] = extra;
    } else {
      status.remove('extra');
    }
    if (account != null) {
      status['account'] = account;
    } else {
      status.remove('account');
    }
    emit({'status': status});
  }

  Object? _copy(Object? v) => jsonDecode(jsonEncode(v));

  /// What holds of a profile's ways through a CDN, as the engine tells it:
  /// each setting the user's own if there is one, else the server's, else
  /// what comes with Novra.
  Map<String, Object?> _cdnNow(String id) {
    final answer = _answer('cdn.now');
    final initial = (answer['initial'] as Map).cast<String, Object?>();
    final own = ((settings['cdn'] as Map?) ?? const {}).cast<String, Object?>();
    final given = cdnGiven[id] ?? const <String, Object?>{};
    final server = <String, Object?>{'host': '$id.example.test', 'stops': cdnStops};
    for (final key in ['names', 'ttl', 'split', 'record', 'forms']) {
      final (value, from) = own[key] != null
          ? (own[key], 'user')
          : given[key] != null
              ? (given[key], 'panel')
              : (initial[key], 'initial');
      if (value != null) server[key] = value;
      server['${key}_from'] = from;
    }
    if (given['clean'] != null) server['clean'] = given['clean'];
    server['shown'] = (server['names'] as List).first;
    return (_copy({
      ...answer,
      'decoys': cdnDecoys,
      'disorders': cdnDecoys,
      'servers': [server],
    }) as Map).cast<String, Object?>();
  }

  /// What WARP is looked for with, as the engine tells it: of each list the
  /// user's own if there is one, else what comes with Novra.
  Map<String, Object?> _warpNow() {
    final answer = _answer('warp.now');
    final own = ((settings['warp'] as Map?) ?? const {}).cast<String, Object?>();
    final from = (answer['from'] as Map).cast<String, Object?>();
    for (final list in warpLists) {
      final [first, ...rest] = list.split('.');
      final value = rest.isEmpty ? own[first] : (own[first] as Map?)?[rest.single];
      if (value == null) continue;
      if (rest.isEmpty) {
        answer[first] = value;
      } else {
        (answer[first] as Map)[rest.single] = value;
      }
      from[list] = 'user';
    }
    return (_copy(answer) as Map).cast<String, Object?>();
  }

  @override
  Future<Object?> call(String method, [Map<String, Object?>? params]) async {
    calls.add(method);
    switch (method) {
      case 'engine.status':
        return _copy(status);
      case 'profiles.list':
        return _copy(profiles);
      case 'settings.get':
        return _copy(settings);
      case 'settings.put':
        settings = (_copy(params!['settings']) as Map).cast<String, Object?>();
        return null;
      case 'profiles.import' when params?['url'] != null:
        // As a panel gives a customer on two servers: a link for each,
        // named by the server, under the page's title, with the account
        // and the customer's name.
        final url = '${params!['url']}';
        if (!url.startsWith('https://')) throw ControlError(ControlError.invalid, 'the subscription could not be fetched');
        final recorded = (engineAnswers['profiles.list, subscription'] as List).cast<Map>().firstWhere((p) => p['subscription'] != null)['subscription'] as Map;
        final page = {...(_copy(recorded) as Map).cast<String, Object?>(), 'url': url, 'fetched': DateTime.now().toUtc().toIso8601String()};
        final added = _add('novra-c1-de', 'relay > tls:whole > direct');
        profiles.last
          ..['name'] = 'Frankfurt'
          ..['subscription'] = page
          ..['servers'] = ['de.example.com'];
        (profiles.last['chains'] as List).add('relay > cdn > direct');
        _add('novra-c1-se', 'relay > tls:whole > direct');
        profiles.last
          ..['name'] = 'Stockholm'
          ..['subscription'] = {...page}
          ..['servers'] = ['se.example.com'];
        return {...added, 'name': 'Frankfurt', 'ids': [added['id'], 'novra-c1-se']};
      case 'subscriptions.icon':
        iconAsked.add('${params!['icon']}');
        final icon = icons[params['icon']];
        if (icon == null) throw ControlError(ControlError.notFound, 'no such icon');
        return {'png': icon};
      case 'subscriptions.set':
        subscriptionAsked = params;
        final url = '${params!['url']}';
        final from = [for (final p in profiles) if ((p['subscription'] as Map?)?['url'] == url) p];
        if (from.isEmpty) throw ControlError(ControlError.notFound, 'no profile came from that page');
        for (final p in from) {
          final page = (p['subscription'] as Map).cast<String, Object?>();
          if (params['hours'] != null) page['hours'] = params['hours'];
          if (params['name'] != null) page['name'] = params['name'];
          if (params['new_url'] != null) page['url'] = params['new_url'];
        }
        return null;
      case 'subscriptions.delete':
        final url = '${params!['url']}';
        profiles.removeWhere((p) => (p['subscription'] as Map?)?['url'] == url);
        return null;
      case 'profiles.ping':
        pingAsked = params;
        if (params!['only'] is List) {
          final ways = [
            for (final w in params['only'] as List) {'way': w, ...?wayPingAnswers[w], if (!wayPingAnswers.containsKey(w)) 'ms': 120},
          ];
          return [
            {'id': (params['ids'] as List).single, 'ms': 120, 'way': (params['only'] as List).first, 'ways': ways},
          ];
        }
        return [
          for (final id in (params['ids'] as List? ?? [for (final p in profiles) p['id']]))
            pingAnswers[id] ?? {'id': id, 'ms': 120, if (params['ways'] == true) 'way': 0},
        ];
      case 'engine.address':
        if (status['state'] != 'connected') throw ControlError(ControlError.busy, 'engine: not connected');
        return {
          'ipv4': '203.0.113.7',
          'asn': 'AS13335',
          'org': 'Cloudflare, Inc.',
          'country': 'آلمان',
          'country_code': 'DE',
          'region': 'Hesse',
          'city': 'Frankfurt',
          'lat': 50.1109,
          'lon': 8.6821,
          'source': 'ipinfo.io',
        };
      case 'backup.export':
        return _answer('backup.export');
      case 'backup.import':
        backupAsked = params;
        final backup = (params!['backup'] as Map).cast<String, Object?>();
        if (params['replace'] == true) profiles.clear();
        for (final bp in (backup['profiles'] as List)) {
          final p = ((bp as Map)['profile'] as Map).cast<String, Object?>();
          profiles.removeWhere((x) => x['id'] == p['id']);
          profiles.add({'id': p['id'], 'name': p['name'], 'chains': ['relay > tls:whole > direct']});
        }
        return {'profiles': (backup['profiles'] as List).length, 'settings': true};
      case 'geo.reset':
        geoReset = true;
        return null;
      case 'geo.update':
        return {'updated': <Object?>[]};
      case 'profiles.refresh':
        return {'id': params!['id'], 'name': 'ali', 'changed': true};
      case 'releases.latest':
        return {
          'tag': latestRelease,
          'url': 'https://github.com/iprodev/Novra/releases/tag/$latestRelease',
          'assets': [
            {'name': 'Novra-arm64-v8a.apk', 'url': 'https://example.test/Novra-arm64-v8a.apk', 'size': 1},
            {'name': 'Novra-windows-x64-setup.exe', 'url': 'https://example.test/Novra-windows-x64-setup.exe', 'size': 1},
            {'name': 'Novra-x86_64.apk', 'url': 'https://example.test/Novra-x86_64.apk', 'size': 1},
          ],
        };
      case 'profiles.import':
        final link = '${params!['link']}';
        if (!link.startsWith('novra://')) throw ControlError(ControlError.invalid, 'config: invalid profile: not a link');
        return _add(link.substring('novra://'.length), 'relay > noise-kcp > dns > dns');
      case 'warp.register':
        if (warpDown) throw ControlError(-32603, 'warp: the API did not answer');
        warpAsked = params;
        final ways = params?['masque_first'] == true
            ? ['warp-masque > direct', 'warp-masque-h2 > direct', 'warp-wg > direct']
            : ['warp-wg > direct', 'warp-masque > direct', 'warp-masque-h2 > direct'];
        final added = _add('warp', ways.first);
        (profiles.last['chains'] as List).addAll(ways.skip(1));
        profiles.last['name'] = 'WARP';
        return {...added, 'name': 'WARP'};
      case 'profiles.delete':
        profiles.removeWhere((p) => p['id'] == params!['id']);
        return null;
      case 'profiles.link':
        return {'link': 'novra://${params!['id']}'};
      case 'profiles.get':
        final p = profiles.where((p) => p['id'] == params!['id']).firstOrNull;
        if (p == null) throw ControlError(ControlError.notFound, 'store: no profile ${params!['id']}');
        // The profile whole: here each chain holds only its route, and
        // whether it is off.
        final off = (p['off'] as List?) ?? const [];
        final chains = p['chains'] as List;
        return {
          'schema': 1,
          'id': p['id'],
          'name': p['name'],
          'chains': [
            for (var i = 0; i < chains.length; i++) {'route': '${chains[i]}', if (off.contains(i)) 'off': true},
          ],
        };
      case 'profiles.put':
        putAsked = params;
        final raw = (params!['profile'] as Map).cast<String, Object?>();
        final p = profiles.firstWhere((p) => p['id'] == raw['id']);
        final put = raw['chains'] as List;
        p['chains'] = [for (final c in put) (c as Map)['route']];
        final off = [
          for (var i = 0; i < put.length; i++)
            if ((put[i] as Map)['off'] == true) i,
        ];
        if (off.length == put.length) throw ControlError(ControlError.invalid, 'config: invalid profile: every chain is turned off');
        if (off.isEmpty) {
          p.remove('off');
        } else {
          p['off'] = off;
        }
        return {'id': raw['id'], 'name': raw['name']};
      case 'scan.start':
        final id = '${params!['profile']}';
        final profile = profiles.where((p) => p['id'] == id).firstOrNull;
        if (profile == null) throw ControlError(ControlError.notFound, 'engine: no such profile');
        if (!(profile['chains'] as List).any((c) => '$c'.contains('dns'))) {
          throw ControlError(ControlError.invalid, 'engine: no chain of the profile runs over DNS');
        }
        scanAsked = params;
        emit({
          'scan': {'profile': id, 'chain': 0, 'state': 'searching', 'done': 0, 'total': 0, 'found': <Object?>[]},
        });
        return <String, Object?>{};
      case 'scan.cancel':
        return <String, Object?>{};
      case 'cdn.scan':
        final id = '${params!['profile']}';
        final profile = profiles.where((p) => p['id'] == id).firstOrNull;
        if (profile == null) throw ControlError(ControlError.notFound, 'engine: no such profile');
        if (!(profile['chains'] as List).any((c) => RegExp(r'> cdn[:\s]').hasMatch('$c'))) {
          throw ControlError(ControlError.invalid, 'engine: no way of the profile goes through a CDN');
        }
        cdnAsked = params;
        cdnGoes(id, 'searching', total: 400);
        return <String, Object?>{};
      case 'cdn.cancel':
        return <String, Object?>{};
      case 'cdn.now':
        if (cdnUnasked) throw ControlError(ControlError.invalid, 'unknown method "cdn.now"');
        return _cdnNow('${params!['id']}');
      case 'warp.now':
        if (warpUnasked) throw ControlError(ControlError.invalid, 'unknown method "warp.now"');
        return _warpNow();
      case 'engine.speed':
        if (status['state'] != 'connected') throw ControlError(ControlError.busy, 'engine: not connected');
        await speedGate?.future;
        return _answer('engine.speed');
      case 'geo.info':
        return _answer('geo.info');
      case 'firsts.check':
        // A text is wrong here at the first part "q", as the engine says it.
        for (final (i, b) in (params!['firsts'] as List).indexed) {
          for (final (k, text) in ((b as Map)['packets'] as List).indexed) {
            final at = '$text'.indexOf('<q>');
            if (at < 0 && '$text'.isNotEmpty) continue;
            return {
              'wrong': {'what': at < 0 ? 'empty' : 'part', 'beginning': i + 1, 'packet': k + 1, 'at': max(at, -1) + 2, if (at >= 0) 'is': 'q'},
              'error': 'it is wrong',
            };
          }
        }
        return <String, Object?>{};
      case 'routing.check':
        return _check(params!);
      case 'routing.import':
        final text = '${params!['xray']}';
        try {
          jsonDecode(text);
        } on FormatException {
          throw ControlError(-32602, 'xray: unexpected EOF');
        }
        xrayAsked = (_copy(params) as Map).cast<String, Object?>();
        final answer = _answer('routing.import');
        if (params['apply'] == true) {
          final routing = Map<String, Object?>.from((settings['routing'] as Map?) ?? const {});
          routing
            ..remove('direct')
            ..addAll(((answer['routing'] as Map).cast<String, Object?>()));
          settings['routing'] = routing;
        }
        return answer;
      case 'engine.resolvers':
        // The engine's own answer, with the resolvers the settings leave
        // out said to be: they are no longer asked.
        if (status['state'] != 'connected') return {'resolvers': <Object?>[]};
        final off = [for (final o in ((settings['dns_tunnel'] as Map?)?['off'] as List? ?? const [])) '$o'];
        final answer = _answer('engine.resolvers');
        for (final r in (answer['resolvers'] as List).cast<Map>()) {
          r.addAll(resolverChanges['${r['address']}'] ?? const <String, Object?>{});
          if (off.contains(r['address'])) {
            r['off'] = true;
            r['alive'] = false;
          }
        }
        if (itself != null) {
          answer['resolvers'] = [
            {'chain': 0, 'address': '', 'itself': true, ...itself!},
            ...(answer['resolvers'] as List),
          ];
        }
        return answer;
      case 'engine.faster':
        if (status['state'] != 'connected') throw ControlError(ControlError.busy, 'engine: not connected');
        if (!fasterWayFor('${status['chain']}')) {
          throw ControlError(
              ControlError.invalid, 'engine: a faster way is looked for only for WARP over MASQUE straight over the network');
        }
        return _copy(fasterAnswer);
    }
    throw ControlError(-32601, 'there is no method "$method"');
  }

  Map<String, Object?> _add(String id, String chain) {
    var free = id;
    for (var n = 2; profiles.any((p) => p['id'] == free); n++) {
      free = '$id-$n';
    }
    profiles.add({
      'id': free,
      'name': free,
      'chains': [chain],
    });
    return {'id': free, 'name': free};
  }

  /// What the rules make of destinations, as the engine's would for the
  /// few things these tests route by: sites, .ir names, home addresses.
  Map<String, Object?> _check(Map<String, Object?> params) {
    final routing = ((params['routing'] ?? settings['routing']) as Map?)?.cast<String, Object?>() ?? const {};
    final rules = routing['rules'] as List? ?? const [];
    const known = {'domain', 'domain_suffix', 'ip', 'list', 'port', 'network', 'protocol', 'action', 'outbound'};
    for (final (i, r) in rules.indexed) {
      for (final k in (r as Map).keys) {
        if (!known.contains(k)) throw ControlError(-32602, 'routing: rule ${i + 1}: unknown field "$k"');
      }
    }
    return {
      'decisions': [
        for (final d in params['destinations'] as List)
          () {
            final host = '$d'.split(':').first;
            for (final (i, r) in rules.indexed) {
              final m = (r as Map).cast<String, Object?>();
              final fits = [for (final x in m['domain_suffix'] as List? ?? const []) host == x || host.endsWith('.$x')].contains(true) ||
                  [
                    for (final l in m['list'] as List? ?? const [])
                      (l == 'ir' && host.endsWith('.ir')) || (l == 'private' && (host.startsWith('192.168.') || host.startsWith('10.')))
                  ].contains(true);
              if (fits) {
                return {
                  'destination': '$d',
                  'network': 'tcp',
                  'action': m['action'] ?? 'tunnel',
                  'outbound': ?m['outbound'],
                  'why': 'rule ${i + 1}',
                };
              }
            }
            return {'destination': '$d', 'network': 'tcp', 'action': routing['default'] ?? 'tunnel', 'why': 'default'};
          }(),
      ],
    };
  }

  @override
  Stream<Map<String, Object?>> get events => _events.stream;

  @override
  Future<void> connect(String profile, {int? way}) async {
    calls.add(way == null ? 'connect $profile' : 'connect $profile way $way');
    if (denyVpn) throw ControlError(ControlError.denied, 'denied');
    final chain = '${(profiles.firstWhere((p) => p['id'] == profile)['chains'] as List).first}';
    // A connection begins with nothing carried.
    status = {...status, 'profile': profile, 'bytes_sent': 0, 'bytes_received': 0};
    setState('connected', chain: chain);
  }

  /// What the engine has carried since. Its counts move and its state does
  /// not, so it tells nobody: as the real engine, it has to be asked.
  void carry(int sent, int received) {
    status = {...status, 'bytes_sent': sent, 'bytes_received': received};
  }

  @override
  Future<void> disconnect() async {
    calls.add('disconnect');
    setState('idle');
  }

  @override
  Future<String?> pref(String key) async => prefs[key];

  @override
  Future<void> setPref(String key, String value) async => prefs[key] = value;

  @override
  Future<String?> initialLink() async => opened;

  @override
  Future<String> appVersion() async => '1.2.3';

  @override
  Future<String> abi() async => 'arm64-v8a';

  /// The country the phone says it is in.
  String phoneCountry = '';

  @override
  Future<String> country() async => phoneCountry;
  @override
  Future<void> openUrl(String url) async => openedUrls.add(url);

  @override
  Future<List<PhoneApp>> apps() async {
    calls.add('apps');
    return phoneApps;
  }

  @override
  Future<String?> scanQr(String prompt) async {
    cameraPrompt = prompt;
    final read = camera;
    if (read is ControlError) throw read;
    return read as String?;
  }

  @override
  Future<String?> qrInPicture() async {
    final read = picture;
    if (read is ControlError) throw read;
    return read as String?;
  }

  @override
  Future<bool> saveFile(String name, String text, {String type = 'application/json'}) async {
    if (saveError.isNotEmpty) throw ControlError(ControlError.invalid, saveError);
    saved[name] = text;
    savedType = type;
    return true;
  }

  /// Of what type the last file saved was, and why none can be.
  String savedType = '';
  String saveError = '';

  @override
  Future<String?> openFile() async => fileToOpen;

  @override
  Future<List<String>> addresses() async => phoneAddresses;

  @override
  Future<void> openVpnSettings() async => vpnSettingsOpened = true;

  @override
  Future<String> vpnTaken() async => taken;

  int enginesInstalled = 0;

  @override
  Future<void> installEngine() async => enginesInstalled++;

  /// Tells how a search of a CDN goes, as the engine would; at its end,
  /// with keep, those that carried the way go first in the settings.
  void cdnGoes(String profile, String state, {int done = 0, int total = 0, List<Map<String, Object?>> found = const [], String error = ''}) {
    if (state == 'done' && cdnAsked?['keep'] == true) {
      final had = [for (final a in (((settings['cdn'] as Map?)?['addresses'] as List?) ?? const [])) '$a'];
      final kept = [for (final f in found) '${f['address']}'];
      settings['cdn'] = {
        'addresses': [...kept, for (final a in had) if (!kept.contains(a)) a],
      };
    }
    emit({
      'cdn_scan': {'profile': profile, 'chain': 0, 'state': state, 'done': done, 'total': total, 'found': found, 'error': error},
    });
  }

  /// Tells how a search goes, as the engine would.
  void searchGoes(String profile, String state, {int done = 0, int total = 0, List<Map<String, Object?>> found = const [], String error = ''}) {
    emit({
      'scan': {'profile': profile, 'chain': 0, 'state': state, 'done': done, 'total': total, 'found': found, 'error': error},
    });
  }
}
