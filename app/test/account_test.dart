// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/jalali.dart';
import 'package:novra/models.dart';

import 'fake_control.dart';

void main() {
  test('the Solar Hijri calendar, against days whose date is known', () {
    expect(toJalali(2024, 3, 20), (year: 1403, month: 1, day: 1)); // Nowruz
    expect(toJalali(2025, 3, 21), (year: 1404, month: 1, day: 1));
    expect(toJalali(2026, 3, 21), (year: 1405, month: 1, day: 1));
    expect(toJalali(2025, 3, 20), (year: 1403, month: 12, day: 30)); // 1403 is leap
    expect(toJalali(2024, 3, 19), (year: 1402, month: 12, day: 29));
    expect(toJalali(2027, 1, 31), (year: 1405, month: 11, day: 11));
    expect(toJalali(1979, 2, 11), (year: 1357, month: 11, day: 22));
  });

  test('an account and a refusal are read as the engine writes them', () {
    final s = EngineStatus.fromJson({
      'state': 'connected',
      'account': {
        'name': 'hemn',
        'up': 1,
        'down': 2,
        'quota': 50000000000,
        'expires': '2027-02-01T00:00:00Z',
        'checked': '2026-12-10T12:00:00Z',
      },
    });
    expect(s.account!.name, 'hemn');
    expect(s.account!.used, 3);
    expect(s.account!.left, 50000000000 - 3);
    expect(s.account!.expires, DateTime.utc(2027, 2, 1));
    expect(EngineStatus.fromJson({'state': 'failed', 'refusal': 'expired'}).refusal, 'expired');
    final none = EngineStatus.fromJson({'state': 'connected', 'account': {'name': 'a', 'up': 5, 'down': 5}});
    expect(none.account!.left, isNull);
    expect(none.account!.expires, isNull);
    expect(none.account!.shown, isTrue);
    // What the server's operator keeps from the app.
    final kept = EngineStatus.fromJson({
      'state': 'connected',
      'account': {'name': 'a', 'up': 0, 'down': 0, 'expires': '2027-02-01T00:00:00Z', 'hide': ['volume']},
    }).account!;
    expect(kept.showsVolume, isFalse);
    expect(kept.showsDays, isTrue);
    expect(kept.left, isNull);
    expect(kept.shown, isTrue);
    expect(Account.fromJson({'name': 'a', 'hide': ['volume', 'days']}).shown, isFalse);
    // Counts taken from another status keep the account.
    expect(s.withCountsOf(const EngineStatus()).account!.name, 'hemn');
  });

  test('what a panel tells its customers comes with the subscription', () {
    final p = ProfileSummary.fromJson({
      'id': 'novra-c1',
      'name': 'ali',
      'subscription': {'url': 'https://panel.example/sub/x', 'customer': 'ali', 'support': 'https://t.me/help_desk', 'announce': 'Maintenance tonight.\nThanks!'},
    });
    expect(p.page!.support, 'https://t.me/help_desk');
    expect(p.page!.announce, 'Maintenance tonight.\nThanks!');
    final none = ProfileSummary.fromJson({'id': 'a', 'subscription': {'url': 'https://x/'}});
    expect(none.page!.support, isEmpty);
    expect(none.page!.announce, isEmpty);
    expect(EngineStatus.fromJson({'state': 'failed', 'refusal': 'device_blocked'}).refusal, 'device_blocked');
  });

  test('the ways turned off are read from the engine list, and a way is named by what it is', () {
    final list = (engineAnswers['profiles.list, a way off'] as List).cast<Map>();
    final off = ProfileSummary.fromJson(list.last.cast<String, Object?>());
    expect(off.off, {0});
    expect(ProfileSummary.fromJson(list.first.cast<String, Object?>()).off, isEmpty);
    expect(wayOf(['relay', 'tls', 'direct']), 'tls');
    expect(wayOf(['relay', 'noise-kcp', 'dns', 'dns']), 'dns');
    expect(wayOf(['warp-masque', 'relay', 'noise-kcp', 'dns', 'dns']), 'warp-masque');
    expect(wayOf(['socks5', 'direct']), 'socks5');
    expect(wayOf([]), '');
    expect(wayOf(['relay', 'tls:pieces', 'direct']), 'tls:pieces');
    expect(wayOf(['relay', 'xhttp:sni', 'direct']), 'xhttp:sni');
    expect(wayOf(['relay', 'ssh', 'direct']), 'ssh');
    expect(wayOf(['relay', 'webrtc', 'direct']), 'webrtc');
    expect(wayOf(['relay', 'reality:whole', 'direct']), 'reality:whole');
  });
}
