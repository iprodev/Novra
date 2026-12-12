// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/rules.dart';

/// A rule in a line, to compare: kind, values, action, server.
String sig(RouteRule r) => '${r.kind.name} ${r.values.join(',')} ${r.action.name} ${r.server}'.trim();

void main() {
  test('rules the simple routing can show are read as what they are about', () {
    RouteRule read(Map<String, Object?> json) => RouteRule.fromJson(json);
    expect(read({'list': ['private'], 'action': 'direct'}).kind, RuleKind.home);
    expect(sig(read({'list': ['iran'], 'action': 'direct'})), 'country ir direct');
    expect(sig(read({'domain': ['geosite:category-ads-all'], 'action': 'block'})), 'list category-ads-all block');
    expect(sig(read({'domain_suffix': ['example.com', 't.me'], 'outbound': 'home'})), 'site example.com,t.me server home');
    // Xray's way of writing a site and its subdomains is a site too.
    expect(read({'domain': ['domain:example.com'], 'action': 'tunnel'}).values, ['example.com']);
    expect(read({'ip': ['10.0.0.0/8', '2001:db8::/32']}).kind, RuleKind.ip);
    expect(read({'protocol': ['bittorrent'], 'action': 'block'}).kind, RuleKind.torrent);
  });

  test('what the simple routing cannot show is kept whole', () {
    for (final json in [
      {'domain': ['keyword:shop'], 'action': 'direct'},
      {'domain': ['geosite:cn', 'domain:example.cn'], 'action': 'direct'},
      {'ip': ['geoip:cn', 'geoip:private'], 'action': 'direct'},
      {'domain_suffix': ['example.com'], 'port': ['443'], 'action': 'block'},
      {'list': ['ir', 'cn'], 'action': 'direct'},
      {'domain': ['geosite:apple'], 'action': 'direct'},
      {'domain_suffix': ['example.com'], 'action': 'direct', 'outbound': 'home'},
      {'action': 'direct'},
    ]) {
      final rule = RouteRule.fromJson(json);
      expect(rule.kind, RuleKind.advanced, reason: '$json');
      expect(rule.toJson(), json, reason: '$json');
    }
  });

  test('a rule is written as the engine reads it, and read back the same', () {
    const rules = [
      RouteRule(kind: RuleKind.home, action: RuleAction.direct),
      RouteRule(kind: RuleKind.country, values: ['cn'], action: RuleAction.direct),
      RouteRule(kind: RuleKind.list, values: ['telegram'], action: RuleAction.server, server: 'office'),
      RouteRule(kind: RuleKind.site, values: ['example.com'], action: RuleAction.block),
      RouteRule(kind: RuleKind.ip, values: ['1.2.3.0/24']),
      RouteRule(kind: RuleKind.torrent, action: RuleAction.direct),
    ];
    expect(rules[2].toJson(), {
      'domain': ['geosite:telegram'],
      'action': 'tunnel',
      'outbound': 'office',
    });
    for (final rule in rules) {
      expect(sig(RouteRule.fromJson(rule.toJson())), sig(rule));
    }
  });

  test('sites and addresses are read as people write them', () {
    expect(parseSites('https://Example.com/path  *.t.me,www.youtube.com\nexample.com'), ['example.com', 't.me', 'www.youtube.com']);
    expect(parseSites('سایت.ایران'), ['سایت.ایران']);
    expect(parseSites('not a site'), isNull);
    expect(parseSites('   '), isNull);
    expect(parseAddresses('1.2.3.4 10.0.0.0/8, 2001:db8::/32'), ['1.2.3.4', '10.0.0.0/8', '2001:db8::/32']);
    expect(parseAddresses('1.2.3.400'), isNull);
    expect(parseAddresses('10.0.0.0/33'), isNull);
    expect(parseAddresses('example.com'), isNull);
  });

  test('direct lists become rules at the end, so nothing is reached otherwise', () {
    expect(
      foldDirect({
        'rules': [
          {'domain': ['geosite:category-ads-all'], 'action': 'block'},
        ],
        'direct': ['iran', 'private'],
        'domain_strategy': 'ip_if_non_match',
      }),
      {
        'rules': [
          {'domain': ['geosite:category-ads-all'], 'action': 'block'},
          {'list': ['ir'], 'action': 'direct'},
          {'list': ['private'], 'action': 'direct'},
        ],
        'domain_strategy': 'ip_if_non_match',
      },
    );
    final none = {'rules': <Object?>[]};
    expect(identical(foldDirect(none), none), isTrue);
  });

  test('what the engine decided is read, with the rule that decided', () {
    final byRule = Decision.fromJson({'action': 'direct', 'why': 'rule 2'});
    expect((byRule.action, byRule.rule), (RuleAction.direct, 2));
    final through = Decision.fromJson({'action': 'tunnel', 'outbound': 'home', 'why': 'rule 4'});
    expect((through.action, through.outbound), (RuleAction.server, 'home'));
    expect(Decision.fromJson({'action': 'tunnel', 'why': 'default'}).rule, isNull);
  });
}
