// SPDX-License-Identifier: AGPL-3.0-or-later

// The routing's rules as the simple routing shows them: each about one
// kind of thing, with what happens to it. The engine keeps them as JSON
// (the routing section of its settings); a rule this cannot show is kept
// as it is and edited as JSON.

/// What a rule is about.
enum RuleKind { site, country, list, ip, home, torrent, advanced }

/// What happens to what a rule fits: through the tunnel, directly,
/// nowhere, or through another server's tunnel.
enum RuleAction {
  tunnel,
  direct,
  block,
  server;

  /// The engine's name of an action, for the routing's default.
  String get engineName => this == server ? 'tunnel' : name;

  static RuleAction parse(Object? name) => switch ('${name ?? ''}') {
        'direct' => direct,
        'block' => block,
        _ => tunnel,
      };
}

/// The lists ready to be chosen by name: lists of sites the engine
/// carries (geosite), in the order they are offered.
const readyLists = [
  'category-ads-all',
  'category-porn',
  'telegram',
  'whatsapp',
  'instagram',
  'youtube',
  'google',
  'twitter',
  'facebook',
  'tiktok',
  'discord',
  'signal',
  'github',
  'openai',
  'netflix',
  'spotify',
];

/// The ready lists that are a service's own sites, by the service's name,
/// which is the same in every language.
const listBrands = {
  'telegram': 'Telegram',
  'whatsapp': 'WhatsApp',
  'instagram': 'Instagram',
  'youtube': 'YouTube',
  'google': 'Google',
  'twitter': 'X (Twitter)',
  'facebook': 'Facebook',
  'tiktok': 'TikTok',
  'discord': 'Discord',
  'signal': 'Signal',
  'github': 'GitHub',
  'openai': 'ChatGPT',
  'netflix': 'Netflix',
  'spotify': 'Spotify',
};

class RouteRule {
  const RouteRule({required this.kind, this.values = const [], this.action = RuleAction.tunnel, this.server = '', this.raw});

  /// A rule as the settings hold it. What the simple routing cannot show
  /// is an [RuleKind.advanced] rule, kept whole.
  factory RouteRule.fromJson(Map<String, Object?> json) {
    final advanced = RouteRule(kind: RuleKind.advanced, raw: json);
    final outbound = '${json['outbound'] ?? ''}';
    final action = switch ('${json['action'] ?? ''}') {
      '' || 'tunnel' => outbound.isEmpty ? RuleAction.tunnel : RuleAction.server,
      'direct' when outbound.isEmpty => RuleAction.direct,
      'block' when outbound.isEmpty => RuleAction.block,
      _ => null,
    };
    final keys = json.keys.where((k) => k != 'action' && k != 'outbound').toList();
    if (action == null || keys.length != 1) return advanced;
    final value = json[keys.single];
    if (value is! List || value.isEmpty || value.any((v) => v is! String || v.isEmpty)) return advanced;
    final values = value.cast<String>();
    RouteRule rule(RuleKind kind, List<String> values) => RouteRule(kind: kind, values: values, action: action, server: outbound);
    switch (keys.single) {
      case 'list' when values.length == 1:
        final name = values.single == 'iran' ? 'ir' : values.single;
        if (name == 'private') return rule(RuleKind.home, const []);
        if (RegExp(r'^[a-z]{2}$').hasMatch(name)) return rule(RuleKind.country, [name]);
      case 'domain':
        if (values.length == 1 && values.single.startsWith('geosite:') && readyLists.contains(values.single.substring(8))) {
          return rule(RuleKind.list, [values.single.substring(8)]);
        }
        if (values.every((v) => v.startsWith('domain:') && isSite(v.substring(7)))) {
          return rule(RuleKind.site, [for (final v in values) v.substring(7)]);
        }
      case 'domain_suffix' when values.every(isSite):
        return rule(RuleKind.site, values);
      case 'ip' when values.every(isAddress):
        return rule(RuleKind.ip, values);
      case 'protocol' when values.length == 1 && values.single == 'bittorrent':
        return rule(RuleKind.torrent, const []);
    }
    return advanced;
  }

  final RuleKind kind;

  /// The sites, the country's code, the list's name or the addresses.
  final List<String> values;
  final RuleAction action;

  /// The profile whose tunnel [RuleAction.server] sends through.
  final String server;

  /// The rule as the settings hold it, for an advanced one.
  final Map<String, Object?>? raw;

  Map<String, Object?> toJson() {
    if (kind == RuleKind.advanced) return raw ?? const {};
    return {
      ...switch (kind) {
        RuleKind.site => {'domain_suffix': values},
        RuleKind.country => {'list': [values.first]},
        RuleKind.list => {'domain': ['geosite:${values.first}']},
        RuleKind.ip => {'ip': values},
        RuleKind.home => {'list': ['private']},
        RuleKind.torrent => {'protocol': ['bittorrent']},
        RuleKind.advanced => const <String, Object?>{},
      },
      'action': action.engineName,
      if (action == RuleAction.server) 'outbound': server,
    };
  }
}

/// Whether a text is a site's name: letters, digits and hyphens between
/// dots, in any script.
bool isSite(String name) => RegExp(r'^[^\s/:@*.]+(\.[^\s/:@*.]+)+$').hasMatch(name);

/// The words of what was typed, each once: separated by spaces, commas or
/// lines, the digits of any of the languages as the engine reads them.
List<String> wordsIn(String text) {
  final out = StringBuffer();
  for (final unit in text.codeUnits) {
    final from = [0x06f0, 0x0660].where((zero) => unit >= zero && unit < zero + 10).firstOrNull;
    out.writeCharCode(from == null ? unit : unit - from + 0x30);
  }
  return {for (final word in out.toString().split(RegExp(r'[\s,،;]+'))) if (word.isNotEmpty) word}.toList();
}

/// The names in what was typed, each once, as the engine writes them; an
/// address pasted whole gives its name.
List<String> namesIn(String text) => {
      for (final word in wordsIn(text))
        word.toLowerCase().replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'[/?#].*$'), ''),
    }.where((name) => name.isNotEmpty).toList();

/// Whether a name is one the engine takes for a site's.
bool isShownName(String name) => isSite(name) && name.contains('.') && name.length <= 253;

/// The number in what was typed: 0 for none, null for what is no number.
int? numberIn(String text) {
  final words = wordsIn(text);
  if (words.isEmpty) return 0;
  return words.length == 1 && RegExp(r'^\d{1,5}$').hasMatch(words.single) ? int.parse(words.single) : null;
}

/// Whether a text is an address or a block of them.
bool isAddress(String text) {
  final v4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})(/(\d{1,2}))?$').firstMatch(text);
  if (v4 != null) {
    final parts = [for (var i = 1; i <= 4; i++) int.parse(v4.group(i)!)];
    final bits = v4.group(6) == null ? 32 : int.parse(v4.group(6)!);
    return parts.every((p) => p <= 255) && bits <= 32;
  }
  final v6 = RegExp(r'^([0-9a-fA-F]{0,4}:){2,7}[0-9a-fA-F]{0,4}(/(\d{1,3}))?$').firstMatch(text);
  return v6 != null && (v6.group(3) == null || int.parse(v6.group(3)!) <= 128);
}

/// The sites in what was typed: separated by spaces, commas or lines, as
/// a name or an address, with "www." and "*." left as they mean.
List<String>? parseSites(String text) {
  final sites = <String>[];
  for (var word in text.split(RegExp(r'[\s,،]+'))) {
    word = word.trim().toLowerCase();
    if (word.isEmpty) continue;
    word = word.replaceFirst(RegExp(r'^[a-z]+://'), '');
    word = word.split('/').first;
    word = word.replaceFirst(RegExp(r'^\*?\.'), '');
    if (!isSite(word)) return null;
    if (!sites.contains(word)) sites.add(word);
  }
  return sites.isEmpty ? null : sites;
}

/// The addresses and blocks of addresses in what was typed.
List<String>? parseAddresses(String text) {
  final addresses = <String>[];
  for (final word in text.split(RegExp(r'[\s,،]+'))) {
    final w = word.trim();
    if (w.isEmpty) continue;
    if (!isAddress(w)) return null;
    if (!addresses.contains(w)) addresses.add(w);
  }
  return addresses.isEmpty ? null : addresses;
}

/// A routing whose direct lists (as the app wrote them before) are rules
/// at the end of its rules: the engine looks at them after the rules, so
/// what is reached how stays as it was.
Map<String, Object?> foldDirect(Map<String, Object?> routing) {
  final direct = routing['direct'];
  if (direct is! List || direct.isEmpty) return routing;
  final out = Map<String, Object?>.from(routing)..remove('direct');
  out['rules'] = [
    ...(routing['rules'] is List ? routing['rules'] as List : const []),
    for (final name in direct)
      {
        'list': [name == 'iran' ? 'ir' : '$name'],
        'action': 'direct',
      },
  ];
  return out;
}

/// What the engine made of a destination: what happens to it, through
/// which profile, and which rule said so ("rule N", "list CC", "default").
class Decision {
  const Decision({required this.action, this.outbound = '', this.why = ''});

  factory Decision.fromJson(Map<String, Object?> json) => Decision(
        action: '${json['outbound'] ?? ''}'.isEmpty ? RuleAction.parse(json['action']) : RuleAction.server,
        outbound: '${json['outbound'] ?? ''}',
        why: '${json['why'] ?? ''}',
      );

  final RuleAction action;
  final String outbound;
  final String why;

  /// The rule that decided, counted from 1; null for the default.
  int? get rule {
    final m = RegExp(r'^rule (\d+)$').firstMatch(why);
    return m == null ? null : int.parse(m.group(1)!);
  }
}
