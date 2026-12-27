// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novra/models.dart';
import 'package:novra/strings.dart';
import 'package:novra/strings_ar.dart';
import 'package:novra/strings_ckb.dart';
import 'package:novra/strings_ru.dart';
import 'package:novra/strings_tr.dart';
import 'package:novra/strings_zh.dart';

void main() {
  const languages = <String, S>{'en': SEn(), 'fa': SFa(), 'zh': SZh(), 'ru': SRu(), 'tr': STr(), 'ar': SAr(), 'ckb': SCkb()};

  test('every language says why the server turned the user away, a blocked device included', () {
    for (final MapEntry(key: code, value: s) in languages.entries) {
      final other = s.refusal('something new');
      for (final reason in ['expired', 'used_up', 'disabled', 'too_many_devices', 'device_blocked']) {
        expect(s.refusal(reason), isNot(other), reason: '$code: $reason');
      }
      expect(s.support, isNotEmpty, reason: code);
    }
  });

  test('every language says that the phone took the VPN, each in its own words', () {
    for (final words in [(S s) => s.vpnTakenOther, (S s) => s.vpnTakenOff, (S s) => s.phoneVpnSettings]) {
      final said = {for (final s in languages.values) words(s)};
      expect(said.length, languages.length);
      for (final text in said) {
        expect(text, contains('VPN'));
      }
    }
  });

  test('every language has a name for each country offered, and each stage', () {
    for (final MapEntry(key: code, value: s) in languages.entries) {
      for (final country in countries) {
        expect(s.countryName(country), isNot(country.toUpperCase()), reason: '$code: $country');
      }
      expect(s.countryName('de'), 'DE', reason: code);
      for (final stage in ['warp-wg', 'warp-masque', 'warp-masque-h2', 'relay', 'socks5', 'noise-kcp', 'tls', 'reality', 'cdn', 'quic', 'webrtc', 'dns', 'direct', 'xhttp', 'ssh']) {
        expect(s.stage(stage), isNot(stage), reason: '$code: $stage');
      }
      // A way over TLS in each form of its handshake: its name, and the form's.
      final names = {for (final form in ['whole', 'pieces', 'sni']) s.stage('tls:$form')};
      expect(names.length, 3, reason: code);
      for (final name in names) {
        expect(name, startsWith(s.stage('tls')), reason: code);
        expect(name, isNot(contains(':')), reason: code);
      }
      // XHTTP ways by what they speak: HTTP/2 in the forms of its
      // handshake, HTTP/3, and HTTP without TLS, with no form of a
      // handshake said.
      expect(s.stage('xhttp'), startsWith('HTTP/2'), reason: code);
      expect(s.stage('xhttp:whole'), startsWith(s.stage('xhttp')), reason: code);
      expect(s.stage('xhttp:h3'), startsWith('HTTP/3'), reason: code);
      final plain = s.stage('xhttp:plain');
      expect(plain, startsWith('HTTP'), reason: code);
      expect(plain, isNot(contains('HTTP/')), reason: code);
      expect(plain, isNot(contains('TLS')), reason: code);
      expect(plain, isNot(contains(':')), reason: code);
      // Through a CDN with the name encrypted, over HTTP/3 too.
      for (final way in ['cdn:ech', 'xhttp:ech', 'xhttp:h3-ech']) {
        final name = s.stage(way);
        expect(name, startsWith(way == 'xhttp:h3-ech' ? s.stage('xhttp:h3') : s.stage(way.split(':').first)), reason: code);
        expect(name, contains('ECH'), reason: code);
        expect(name, isNot(contains(':')), reason: code);
      }
      // Over HTTP/3 with STUN or a DNS query ahead of it, named as a QUIC way's.
      for (final first in ['stun', 'dns']) {
        final begun = s.stage('xhttp:h3-$first');
        expect(begun, startsWith(s.stage('xhttp:h3')), reason: code);
        expect(begun, allOf(contains(first.toUpperCase()), isNot(contains(':'))), reason: code);
        expect(begun.substring(begun.indexOf('(')), s.stage('quic:$first').substring(s.stage('quic:$first').indexOf('(')), reason: code);
      }
      // The forms for a network that stops a connection by its name; and
      // each form alone, as the order of them names it.
      final begins = {for (final form in helloForms) s.stage('cdn:$form')};
      expect(begins.length, helloForms.length, reason: code);
      for (final form in helloForms) {
        expect(s.form(form), isNot(form), reason: '$code: $form');
        expect(s.stage('cdn:$form'), contains(s.form(form)), reason: code);
      }
      expect({for (final from in ['user', 'panel', 'initial']) s.cdnFrom(from)}.length, 3, reason: code);
      // A WebRTC way through a relay: WebRTC's name, and the relay's.
      final relayed = s.stage('webrtc:relay');
      expect(relayed, startsWith(s.stage('webrtc')), reason: code);
      expect(relayed, isNot(endsWith('(relay)')), reason: code);
      expect(relayed, isNot(contains(':')), reason: code);
      expect(s.state(EngineState.idle), isNotEmpty);
    }
  });

  test('the languages the app speaks, and English for the others', () {
    expect(S.locales.map((l) => l.languageCode), ['fa', 'en', 'zh', 'ru', 'tr', 'ar', 'ckb']);
    expect(S.languageNames.keys.toSet(), S.locales.map((l) => l.languageCode).toSet());
    expect(S.resolve(const Locale('zh', 'TW')), const Locale('zh'));
    expect(S.resolve(const Locale('ar', 'MA')), const Locale('ar'));
    expect(S.resolve(const Locale('ckb', 'IQ')), const Locale('ckb'));
    expect(S.resolve(const Locale('de', 'DE')), const Locale('en'));
    expect(S.resolve(null), const Locale('en'));
    expect(
      [
        for (final code in S.languageNames.keys)
          if (!S.ownTypeface(code)) code,
      ],
      ['zh', 'ru'],
    );
  });

  test('dates, numbers and counts as each language writes them', () {
    final day = DateTime(2026, 12, 10);
    expect(const SEn().date(day), '10 December 2026');
    expect(const SZh().date(day), '2026年12月10日');
    expect(const SRu().date(day), '10 декабря 2026 г.');
    expect(const STr().date(day), '10 Aralık 2026');
    expect(const SAr().date(day), '10 ديسمبر 2026');
    // Sorani has the Arabic-Indic digits, Persian its own calendar and digits.
    expect(const SCkb().date(day), '١٠ی کانوونی یەکەمی ٢٠٢٦');
    expect(const SCkb().bytes(1536), '١٫٥ کیلۆبایت');
    expect(const SCkb().alsoTrying(2), '٢ ڕێگای تریش لە تەنیشتیەوە تاقی دەکرێتەوە.');
    expect(const SFa().date(day), contains('۱۴۰۵'));
    expect(const SRu().bytes(1536), '1,5 КБ');
    expect(const STr().bytes(1536), '1,5 KB');
    expect(const SAr().bytes(1536), '1.5 كيلوبايت');
    expect(const SRu().alsoTrying(2), 'Рядом пробуется ещё 2 способа.');
    expect(const SRu().alsoTrying(5), 'Рядом пробуется ещё 5 способов.');
    expect(const SRu().alsoTrying(21), 'Рядом пробуется ещё 21 способ.');
    expect(const SRu().accountUntil('1 января', 1), 'До 1 января, остался 1 день');
    expect(const SRu().accountUntil('1 января', 12), 'До 1 января, осталось 12 дней');
    expect(const SRu().rulesImported(3), 'Импортировано правил: 3.');
  });
}
