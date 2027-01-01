// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
import 'rules.dart';
import 'strings.dart';

const _stages = {
  'warp-wg': 'WARP بە WireGuard',
  'warp-masque': 'WARP بە MASQUE',
  'warp-masque-h2': 'WARP بە MASQUE (HTTP/2)',
  'relay': 'سێرڤەری ڕیلە',
  'socks5': 'سێرڤەری SOCKS5',
  'noise-kcp': 'دانیشتنی شفرەکراو',
  'tls': 'TLS، وەک ماڵپەڕێک',
  'reality': 'Reality، وەک ماڵپەڕێکی ڕاستەقینە',
  'cdn': 'WebSocket لە ڕێگەی CDN',
  'quic': 'QUIC بەسەر UDP',
  'webrtc': 'WebRTC، وەک پەیوەندییەکی ڤیدیۆیی',
  'xhttp': 'HTTP/2، وەک داواکاریی وێب',
  'xhttp-h3': 'HTTP/3، وەک داواکاریی وێب',
  'xhttp-plain': 'HTTP، وەک داواکاریی وێب',
  'ssh': 'SSH، وەک چوونەژوورەوە لە دوورەوە',
  'scrambled': 'TCP تێکەڵکراو، تاقیکاری',
  'dns': 'تونێلی DNS',
  'direct': 'ئەم تۆڕە',
};

const _forms = {
  'whole': 'تەوقەکردن بە یەکجار',
  'pieces': 'تەوقەکردن پارچە پارچە',
  'sni': 'ناو لە پارچەی ورددا',
  'stun': 'یەکەم داواکارییەکی STUN',
  'dns': 'یەکەم پرسیارێکی DNS',
  'own': 'یەکەم پاکەتی نووسراو بۆ ئەم تۆڕە',
  'uneven': 'شێوەی دووەم',
  'plain': 'بێ TLS',
  'relay': 'لە ڕێگەی ڕیلەوە',
  'ech': 'ناو شێوێنراوە، ECH',
  'decoy': 'لە پشت ناوێکی تر',
  'oob': 'بایتێکی بەپەلە لە ناودا',
  'split': 'بڕاو لە دوای بایتەکانی سەرەتا',
  'disorder': 'دوو پارچە، دووەم لە پێشەوە',
  'records': 'لە دوو تۆماری TLSدا',
};

const _countries = {
  'ir': 'ئێران', 'cn': 'چین', 'ru': 'ڕووسیا', 'tm': 'تورکمانستان', 'tr': 'تورکیا', 'by': 'بیلاڕووس', //
  'mm': 'میانمار', 'vn': 'ڤێتنام', 'pk': 'پاکستان', 'eg': 'میسر', 'sa': 'عەرەبستانی سعوودی', 'ae': 'ئیمارات', //
  'uz': 'ئۆزبەکستان', 'kz': 'کازاخستان', 'tj': 'تاجیکستان', 'az': 'ئازەربایجان', 'sy': 'سووریا', //
  'iq': 'عێراق', 'af': 'ئەفغانستان', 'cu': 'کووبا', 've': 'ڤەنزوێلا', 'et': 'ئەسیوپیا', 'bd': 'بەنگلادیش', //
  'qa': 'قەتەر', 'bh': 'بەحرەین', 'om': 'عومان', 'kw': 'کوەیت', 'jo': 'ئوردن', 'dz': 'جەزائیر', 'in': 'هیندستان',
};

/// The app's words in Central Kurdish (Sorani), in its Arabic script and
/// with its digits.
class SCkb extends S {
  const SCkb();

  String get _device => onDesktop ? 'کۆمپیوتەرە' : 'مۆبایلە';

  @override
  String get home => 'سەرەکی';
  @override
  String get settings => 'ڕێکخستنەکان';
  @override
  String get log => 'تۆمار';

  @override
  String state(EngineState s) => switch (s) {
    EngineState.idle => 'پەیوەست نییە',
    EngineState.connecting => 'پەیوەست دەبێت',
    EngineState.connected => 'پەیوەستە',
    EngineState.reconnecting => 'دووبارە پەیوەست دەبێتەوە',
    EngineState.disconnecting => 'دەپچڕێت',
    EngineState.failed => 'پەیوەست نەبوو',
  };
  @override
  String get connect => 'پەیوەست بە';
  @override
  String get disconnect => 'بیپچڕێنە';
  @override
  String get cancel => 'هەڵوەشاندنەوە';
  @override
  String get thisPhone => 'ئەم $_device';
  @override
  String get internet => 'ئینتەرنێت';
  @override
  String get sent => 'نێردراو';
  @override
  String get received => 'وەرگیراو';
  @override
  String direct(String n) => 'ڕاستەوخۆ: $n';
  @override
  String blocked(String n) => 'ڕەتکراوە: $n';
  @override
  String get vpnDenied => 'Novra بۆ کارکردن پێویستی بە مۆڵەتە بۆ دروستکردنی VPN لەسەر ئەم مۆبایلە.';
  @override
  String get waitingTitle => 'چاوەڕوانی بزوێنەر';
  @override
  String get noEngine =>
      'بزوێنەری Novra وەک خزمەتگوزارییەکی ئەم کۆمپیوتەرە کار دەکات و ئێستا کار ناکات. دوای دامەزراندن، لەگەڵ هەڵکردنی کۆمپیوتەرەکە خۆی دەست پێدەکات؛ بۆ دەستپێکردنی هەر ئێستا:';
  @override
  String get notAllowed =>
      'بزوێنەر وەڵامی بەکارهێنەرانی گرووپی novra دەداتەوە و ئەم بەکارهێنەرە هێشتا ئەندامی نییە. بۆ ئەندامبوون (پێویست ناکات دووبارە بچیتە ژوورەوە):';
  @override
  String get engineError => 'بزوێنەر وەک پێویست وەڵامی نەدایەوە:';
  @override
  String get tryAgain => 'دووبارە هەوڵ بدەرەوە';
  @override
  String get noEngineHere => 'بزوێنەری Novra وەک خزمەتگوزارییەکی ئەم کۆمپیوتەرە کار دەکات و هێشتا دانەمەزراوە یان کار ناکات. دامەزراندنی تەنها یەک جار وشەی نهێنیی کۆمپیوتەرەکە دەخوازێت.';
  @override
  String get installEngine => 'دامەزراندنی بزوێنەر';
  @override
  String get updateEngine => 'نوێکردنەوەی بزوێنەر';
  @override
  String get connectionMode => 'شێوازی پەیوەندی';
  @override
  String get modeVpn => 'VPN';
  @override
  String get modeVpnBody => 'هەموو بەرنامەکانی کۆمپیوتەرەکە بە تونێلدا دەڕۆن.';
  @override
  String get modeProxy => 'پرۆکسی';
  @override
  String get engineBehind => 'ئەو بزوێنەرەی لەگەڵ ئەم بەرنامەیە هاتووە، لەوەی لەسەر کۆمپیوتەرەکە کار دەکات نوێترە.';
  @override
  String get modeProxyBody => systemProxyHere
      ? 'وێبگەڕەکان و ئەو بەرنامانەی پەیڕەوی ڕێکخستنەکانی پرۆکسیی سیستەم دەکەن بە تونێلدا دەڕۆن؛ ئەوانی تر وەک پێشوو.'
      : 'ئەو بەرنامانەی لەسەر پرۆکسیی 127.0.0.1:1080 (SOCKS5) ڕێکخراون بە تونێلدا دەڕۆن.';
  @override
  String get engineGone => 'بزوێنەر وەڵام ناداتەوە؛ دوای چەند چرکەیەک دووبارە هەوڵ دەدرێتەوە.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
  @override
  String form(String form) => _forms[form] ?? form;
  @override
  String alsoTrying(int n) => '${number('$n')} ڕێگای تریش لە تەنیشتیەوە تاقی دەکرێتەوە.';
  @override
  String extraWays(int n, {required bool split}) =>
      split ? 'لە یەک کاتدا بەسەر ${number('${n + 1}')} ڕێگادا.' : '${number('$n')} ڕێگای تر ئامادە ڕادەگیرێت.';
  @override
  String accountLeft(String left, String quota) => '$left لە $quota ماوە';
  @override
  String accountUsed(String used) => '$used بەکارهاتووە';
  @override
  String accountUntil(String date, int days) => 'تا $date، ${number('$days')} ڕۆژ ماوە';
  @override
  String get accountEnded => 'ماوەکەی تەواو بووە';
  @override
  String refusal(String reason) => switch (reason) {
    'expired' => 'ماوەی ئەم ئابوونەیە تەواو بووە. داوا لەو کەسە بکە کە بەستەرەکەی پێداویت نوێی بکاتەوە.',
    'used_up' => 'قەبارەی ئەم ئابوونەیە تەواو بووە. داوا لەو کەسە بکە کە بەستەرەکەی پێداویت قەبارەی زیاترت بداتێ.',
    'disabled' => 'ئەم ئابوونەیە ڕاگیراوە. پەیوەندی بەو کەسەوە بکە کە بەستەرەکەی پێداویت.',
    'too_many_devices' => 'ئەوەندە ئامێر پەیوەستن کە ئەم ئابوونەیە ڕێگەی پێدەدات. یەکێکیان بپچڕێنە، یان داوای زیاتر لەو کەسە بکە کە بەستەرەکەی پێداویت.',
    'device_blocked' => 'ئەم ئامێرە بۆ ئەم ئابوونەیە بلۆک کراوە. پەیوەندی بەو کەسەوە بکە کە بەستەرەکەی پێداویت.',
    _ => 'سێرڤەرەکە ئەم ئابوونەیەی ڕەت کردەوە.',
  };
  @override
  String date(DateTime day) {
    const months = [
      'کانوونی دووەم', 'شوبات', 'ئازار', 'نیسان', 'ئایار', 'حوزەیران', //
      'تەممووز', 'ئاب', 'ئەیلوول', 'تشرینی یەکەم', 'تشرینی دووەم', 'کانوونی یەکەم',
    ];
    return '${number('${day.day}')}ی ${months[day.month - 1]}ی ${number('${day.year}')}';
  }

  @override
  String get pasteLink => 'لکاندنی بەستەر';
  @override
  String get linkHint => 'novra://… یان https://…';
  @override
  String get add => 'زیادکردن';
  @override
  String get badLink => 'ئەمە بەستەرێکی novra:// نییە کە بخوێندرێتەوە.';
  @override
  String get warpTitle => 'دروستکردنی پرۆفایلی WARP';
  @override
  String get warpBody =>
      'ئامێرێکی نوێ لای Cloudflare WARP تۆمار دەکرێت و پرۆفایلەکەی لەسەر ئەم $_device دەمێنێتەوە. بە بەردەوامبوون، مەرجەکانی بەکارهێنانی WARPی Cloudflare قبووڵ دەکەیت.';
  @override
  String get make => 'دروستی بکە';
  @override
  String get makingWarp => 'تۆمارکردن لای Cloudflare…';
  @override
  String get copyLink => 'کۆپیکردنی بەستەر';
  @override
  String get linkCopied => 'بەستەرەکە کۆپی کرا';
  @override
  String get linkIsSecret => 'کلیلەکانی ئەم پرۆفایلە لەناو بەستەرەکەدان. تەنها بیدە بەو کەسەی کە دەبێت بەکاری بهێنێت.';
  @override
  String get delete => 'سڕینەوە';
  @override
  String deleteQuestion(String name) => '«$name» بسڕدرێتەوە؟';
  @override
  String get used => 'لە بەکارهێناندایە';
  @override
  String added(String name) => '«$name» زیاد کرا';

  @override
  String get showQr => 'پیشاندانی کۆدی QR';
  @override
  String get qrBody => 'بە Novra لەسەر مۆبایلێکی تر سکانی بکە. کلیلەکانی ئەم پرۆفایلەی تێدایە؛ تەنها پیشانی ئەو کەسەی بدە کە دەبێت بەکاری بهێنێت.';
  @override
  String get qrTooLong => 'بەستەری ئەم پرۆفایلە بۆ یەک کۆدی QR زۆر درێژە. لە جیاتی ئەوە بەستەرەکە کۆپی بکە.';
  @override
  String get close => 'داخستن';
  @override
  String get scanQr => 'سکانکردنی کۆدی QR';
  @override
  String get qrFromPicture => 'لە وێنەوە';
  @override
  String get scanPrompt => 'کۆدی QRی پرۆفایلی Novra بخە ناو چوارچێوەکەوە';
  @override
  String get noCamera => 'Novra مۆڵەتی بەکارهێنانی کامێرای نییە. لە ڕێکخستنەکانی مۆبایلەکەدا ڕێگەی پێ بدە، یان کۆدی QR لە وێنەیەکەوە بخوێنەرەوە.';
  @override
  String get noQrInPicture => 'لەم وێنەیەدا هیچ کۆدێکی QR نەخوێندرایەوە.';
  @override
  String get noPictures => 'لەسەر ئەم مۆبایلە هیچ بەرنامەیەک بۆ هەڵبژاردنی وێنە نییە.';
  @override
  String get notANovraQr => 'ئەم کۆدی QRـە بەستەری novra://ی تێدا نییە.';

  @override
  String get findResolvers => 'دۆزینەوەی ڕیزۆڵڤەر';
  @override
  String get findResolversBody =>
      'Novra لەم تۆڕەوە ڕیزۆڵڤەرەکانی ئەم پرۆفایلە و لیستە گشتییەکان تاقی دەکاتەوە و ئەوانەی تونێلەکەی دەگەیەنن دەیانهێڵێتەوە. ئەوانەی دەدۆزرێنەوە لە پرۆفایلەکەدا یەکەم دادەنرێن.';
  @override
  String searchProgress(int done, int total, int found) => total == 0
      ? 'دەست پێدەکات…'
      : '${number('$done')} لە ${number('$total')} تاقی کرایەوە، ${number('$found')} دۆزرایەوە.';
  @override
  String searchFound(int n) => '${number('$n')} ڕیزۆڵڤەر دۆزرایەوە و لەمەودوا لە پرۆفایلەکەدا یەکەمە.';
  @override
  String get searchFailed =>
      'لەم تۆڕەوە هیچ ڕیزۆڵڤەرێک نەدۆزرایەوە کە تونێلەکە بگەیەنێت. لەوانەیە سێرڤەرەکەی کوژابێتەوە، یان دۆمەینەکەی بلۆک کرابێت.';
  @override
  String get searchStopped => 'گەڕان ڕاگیرا.';
  @override
  String get searchBusy => 'گەڕانێکی تر لە ئارادایە.';
  @override
  String get searchOwn => 'ڕیزۆڵڤەری خۆت: یەکەم جار ئەم تاقی دەکرێتەوە';
  @override
  String get searchAddAndAgain => 'زیادکردن و دووبارە گەڕان';
  @override
  String get serviceLocal => 'هی ئەم تۆڕە';
  @override
  String dnsService(String name) => 'خزمەتگوزاری: $name';
  @override
  String dnsBanned(int minutes) =>
      'لە کاتێکدا ئەوانی تر وەڵام دەدەنەوە بێدەنگ بوو، وا دیارە بلۆکی کردووە: بۆ ${number('$minutes')} خولەک پرسیاری لێ ناکەین';
  @override
  String get stop => 'ڕاگرتن';
  @override
  String millis(int n) => '${number('$n')} میلیچرکە';

  @override
  String get apps => 'بەرنامەکان';
  @override
  String get appsTitle => 'ئەو بەرنامانەی Novra بەکاردەهێنن';
  @override
  String appsMode(AppsMode mode) => switch (mode) {
    AppsMode.all => 'هەموو بەرنامەکان',
    AppsMode.only => 'تەنها بەرنامە هەڵبژێردراوەکان',
    AppsMode.except => 'هەموو جگە لە بەرنامە هەڵبژێردراوەکان',
  };
  @override
  String appsSummary(AppsMode mode, int chosen) => switch (mode) {
    AppsMode.all => 'هەموو بەرنامەکان بە Novraدا تێدەپەڕن.',
    AppsMode.only when chosen == 0 => 'هێشتا هیچ بەرنامەیەک هەڵنەبژێردراوە، بۆیە هەموو بەرنامەکان بە Novraدا تێدەپەڕن.',
    AppsMode.only => 'تەنها ${number('$chosen')} بەرنامە بە Novraدا تێدەپەڕێت.',
    AppsMode.except => 'هەموو بەرنامەکان جگە لە ${number('$chosen')} بەرنامە بە Novraدا تێدەپەڕن.',
  };
  @override
  String get appsNoneChosen => 'ئەگەر هیچ بەرنامەیەک هەڵنەبژێردرێت، هەموو بەرنامەکان بە Novraدا تێدەپەڕن.';
  @override
  String get searchApps => 'گەڕان بۆ بەرنامە';
  @override
  String get noApps => 'هیچ بەرنامەیەک نەدۆزرایەوە.';
  @override
  String? appHint(String package) => switch (package) {
    'com.google.android.gms' => 'ئاگادارکردنەوەی زۆرێک لە بەرنامەکان دەگەیەنێت',
    'com.android.vending' => 'بەرنامەکان دادەبەزێنێت و نوێیان دەکاتەوە',
    'com.android.providers.downloads' => 'ئەوەی بەرنامەکان بۆ داگرتن دەیسپێرن بە ئەندرۆید',
    _ => null,
  };

  @override
  String get orderOfWays => 'ڕێگاکان';
  @override
  String get orderBody =>
      'لە ڕێگایەک بدە بۆ هەڵکردن یان کوژاندنەوەی، و لە خاڵەکانییەوە ڕایبکێشە بۆ گۆڕینی ڕیزبەندی. Novra ڕێگا هەڵکراوەکان بەم ڕیزبەندییە تاقی دەکاتەوە، و ئەو ڕێگایەی لە تۆڕێکدا پەیوەست بووە لەوێ یەکەم دێت.';
  @override
  String get wayOn => 'تاقی بکرێتەوە';
  @override
  String get oneWayOn => 'دەبێت لانیکەم یەک ڕێگا هەڵکراو بمێنێتەوە.';
  @override
  String get moveUp => 'بۆ سەرەوە';
  @override
  String get moveDown => 'بۆ خوارەوە';
  @override
  String get dragToOrder => 'ڕایبکێشە بۆ گۆڕینی ڕیز';
  @override
  String get save => 'پاشەکەوتکردن';

  @override
  String get warpQrNote =>
      'ئەمە یەک ئامێری WARPـە و دوو مۆبایل ناتوانن لە یەک کاتدا بەکاری بهێنن. بۆ مۆبایلێکی تر پرۆفایلێکی نوێی WARP دروست بکە و ئەوە بنێرە.';
  @override
  String get searchZoneNote => 'هەر ڕیزۆڵڤەرێک کە تاقی دەکرێتەوە دۆمەینی تونێلەکە دەبینێت.';

  @override
  String get speedTest => 'پێوانی خێرایی';
  @override
  String get fasterWay => 'ڕێگای خێراتر';
  @override
  String get start => 'دەستپێکردن';
  @override
  String get again => 'دووبارە';
  @override
  String get failed => 'سەرنەکەوت';
  @override
  String get speedTitle => 'خێرایی لەناو تونێلەوە';
  @override
  String get speedBody =>
      'کاتی داواکارییەکی بچووک دەپێوێت، پاشان تا ٨ چرکە دادەبەزێنێت و تا ٦ چرکە بار دەکات، لەناو تونێلەوە و لەگەڵ سێرڤەری پێوانی خێرایی Cloudflare. لانیزۆر ٩٠ مێگابایت داتا بەکاردەهێنێت.';
  @override
  String get speedWorking => 'پێوان… نزیکەی ٢٠ چرکە.';
  @override
  String get download => 'داگرتن';
  @override
  String get upload => 'بارکردن';
  @override
  String get latency => 'دواکەوتن';
  @override
  String mbit(int bps) => '${megabits(bps)} مێگابیت لە چرکەیەکدا';
  @override
  String speedMoved(String bytes, String colo) =>
      colo.isEmpty ? 'داتای بەکارهاتوو: $bytes.' : 'داتای بەکارهاتوو: $bytes. ناوەندی داتای Cloudflare: $colo.';
  @override
  String get fasterTitle => 'ڕێگای خێراتر بۆ WARP';
  @override
  String get fasterBody =>
      'Novra دەپێوێت WARP لەو ڕێگایەی ئێستا پەیوەستە و لە ناونیشانەکانی تریەوە بە چ خێراییەک وەڵام دەداتەوە، و ئەگەر یەکێکیان بە ڕوونی زووتر وەڵام بداتەوە دەچێتە سەری. ئەوەی لە تونێلەکەدا کراوەیە ئەو کاتە لە سەرەتاوە دەست پێدەکاتەوە. تا نیو خولەک دەخایەنێت.';
  @override
  String get fasterWorking => 'پێوان… تا نیو خولەک.';
  @override
  String fasterMoved(int fromMs, int toMs) => fromMs == 0
      ? 'چووە سەر ڕێگایەک کە WARP لێیەوە لە ${millis(toMs)}دا وەڵام دەداتەوە.'
      : 'چووە سەر ڕێگایەکی خێراتر: WARP لە جیاتی ${millis(fromMs)} لە ${millis(toMs)}دا وەڵام دەداتەوە.';
  @override
  String fasterNotUsed(int ms) =>
      'ڕێگایەکی خێراتر وەڵامی دایەوە (${millis(ms)})، بەڵام پەیوەندی لێیەوە دروست نەبوو. هەمان ڕێگای پێشوو دەمێنێتەوە.';
  @override
  String fasterNone(int tried) => 'هیچ کام لە ${number('$tried')} ڕێگاکەی تر وەڵامیان نەدایەوە. هەمان ڕێگای پێشوو دەمێنێتەوە.';
  @override
  String fasterStayed(int ms, int tried, int answered) =>
      'ئەو ڕێگایەی پەیوەستە خێراترینە: WARP لە ${millis(ms)}دا وەڵام دەداتەوە. ${number('$answered')} لە ${number('$tried')} ڕێگاکەی تر وەڵامیان دایەوە و هیچیان بە ڕوونی زووتر نەبوون.';
  @override
  String get compareAgain => 'بۆ بەراوردکردن، خێرایی دووبارە بپێوە.';

  @override
  String get off => 'کوژاوە';
  @override
  String get otherCountry => 'وڵاتێکی تر';
  @override
  String get countryCodeHint => 'کۆدە دوو پیتییەکەی، بۆ نموونە de';
  @override
  String get noSuchCountry => 'بۆ ئەم کۆدە هیچ لیستێک نییە.';
  @override
  String countryName(String code) => _countries[code] ?? code.toUpperCase();
  @override
  String get xrayHint => '{"routing": {"rules": [ … ]}}';
  @override
  String xrayOutbound(String tag) => 'ئەوەی دەچێت بۆ «$tag»';
  @override
  String get connectedProfile => 'ئەو پرۆفایلەی پەیوەستە';
  @override
  String get importNow => 'بیهێنە';
  @override
  String rulesImported(int n) => '${number('$n')} ڕێسا هێنرا.';
  @override
  String get differently => 'ئەوەی Novra بە شێوەیەکی تر دەیکات:';
  @override
  String get notXray => 'ئەمە ڕێکخستنی Xray نییە، یان ناخوێندرێتەوە.';
  @override
  String get nextConnection => 'لە پەیوەندی داهاتووەوە کار دەکات.';
  @override
  String get language => 'زمان';
  @override
  String get systemLanguage => onDesktop ? 'زمانی سیستەم' : 'زمانی مۆبایل';
  @override
  String get about => 'دەربارە';
  @override
  String get aboutBody =>
      'Novra نەرمەکاڵایەکی ئازادە، بە مۆڵەتی GNU Affero General Public License وەشانی ٣ یان نوێتر. هیچ شتێک دەربارەی تۆ بۆ هیچ شوێنێک نانێرێت.';
  @override
  String get version => 'وەشان';
  @override
  String get engine => 'بزوێنەر';
  @override
  String get checkUpdate => 'پشکنینی نوێکردنەوە';
  @override
  String get details => 'وردەکاری';
  @override
  String get upToDate => 'ئەمە نوێترین وەشانە.';
  @override
  String newVersion(String version) => 'وەشانی $version بڵاوکرایەوە.';
  @override
  String get getUpdate => 'داگرتن';
  @override
  String get updateFromSubscription => 'نوێکردنەوە لە ئابوونەکە';
  @override
  String get subscriptionChanged => 'نوێکرایەوە: ڕێگا نوێیەکان لە پەیوەندیی داهاتوودا بەکاردێن.';
  @override
  String get subscriptionSame => 'پێشتر نوێ بوو.';
  @override
  String get experimental => 'تاقیکاری';
  @override
  String get masqueConnections => 'چەند پەیوەندییەک بۆ WARP بە HTTP/2';
  @override
  String get masqueConnectionsBody =>
      'تونێلی WARP بە MASQUE (HTTP/2) بەسەر ئەم ژمارەیە پەیوەندی TCPدا دابەش دەکات، کە لە تۆڕێکدا کە خێرایی هەر پەیوەندییەک کەم دەکاتەوە دەتوانێت یارمەتی بدات. لەوانەیە Cloudflare تەنها یەک پەیوەندی بهێڵێتەوە؛ ئەو کاتە لەسەر یەک دەمێنێتەوە. لە پەیوەندی داهاتووەوە کار دەکات.';
  @override
  String get sendReports => 'ناردنی ڕاپۆرتی پەیوەندی';
  @override
  String get sendReportsBody =>
      'سێرڤەر دەزانێت کام لە ڕێگاکانی لەسەر تۆڕی مۆبایلەکەت کاریان کرد. هەرگیز ناونیشانەکەت یان ئەوەی دەیکەیتەوە نا.';
  @override
  String get waysHeading => 'ڕێگاکان بۆ سێرڤەری Novra';
  @override
  String get waysBody =>
      'پەیوەندی بە سێرڤەری Novra چۆن دەبرێت، کاتێک چەند ڕێگای چوونەژوورەوەی هەیە (TLS، QUIC، reality…). لە پەیوەندی داهاتووەوە کار دەکات.';
  @override
  String get waysOne => 'یەک';
  @override
  String get waysStandby => 'ئامادە';
  @override
  String get waysSplit => 'دابەشکراو';
  @override
  String get waysOneBody => 'هەر جارێک یەک ڕێگا. ئەگەر وەستا، ڕێگایەکی تر دەدۆزرێتەوە، کە چەند چرکەیەک دەخایەنێت.';
  @override
  String get waysStandbyBody =>
      'ڕێگایەکی تر ئامادە ڕادەگیرێت و ئەگەر ڕێگای بەکارهاتوو وەستا، یەکسەر جێگەی دەگرێتەوە. کەمێک داتا و پاتری زیاتر بەکاردەهێنێت.';
  @override
  String get waysSplitBody =>
      'هاتوچۆ لە یەک کاتدا بەسەر چەند ڕێگایەکدا دەڕوات: لە هەندێک تۆڕدا خێراترە، و کاتێک ڕێگایەک دەوەستێت هیچ ناوەستێت. پاتری زیاتر بەکاردەهێنێت.';
  @override
  String get waysMost => 'چەند ڕێگا لە یەک کاتدا';
  @override
  String get lanesTitle => "پەیوەندییە هاوکاتەکان بە ڕاژەکار";
  @override
  String get lanesBody => "هەر یەکێکیان بەشێک لەوەی بەرنامەکانت دەیکەنەوە دەبات و هەر پەیوەندییەکی نوێ دەچێتە سەر ئەوەی کەمترین کاری هەیە؛ بەم شێوەیە پەڕەیەک لە دوای داگرتنێک چاوەڕێ ناکات. پەیوەندی زیاتر، کەمێک باتری زیاتر.";
  @override
  String get renewTitle => "نوێکردنەوەی پەیوەندییەکان";
  @override
  String get renewBody => "هەر پەیوەندییەک نزیکەی هەموو نیو کاتژمێرێک، یان دوای نزیکەی یەک گیگابایت، بێ پچڕان بە پەیوەندییەکی نوێ دەگۆڕدرێت: پەیوەندییەک کە چەند کاتژمێر بمێنێتەوە، سانسۆرکەر ئاسانتر دەیناسێتەوە. NovraServer 0.33 یان نوێتر پێویستە.";
  @override
  String get learnTitle => "فێربوونی سنووری هەر تۆڕێک";
  @override
  String get learnBody => "هەندێک تۆڕ هەموو پەیوەندییەک دوای بڕێک داتا یان چەند چرکەیەک بێدەنگ دەپچڕێنن. بەرنامەکە ئەم سنوورە بۆ هەر تۆڕێک فێر دەبێت و لەوە بەدواوە هەر پەیوەندییەک پێش گەیشتن بەو سنوورە، بێ پچڕان بە پەیوەندییەکی نوێ دەگۆڕدرێت. لەو شوێنەی هیچ ناپچڕێت، هیچ ناگۆڕدرێت.";
  @override
  String get firstsTitle => "یەکەم پاکەتی ڕێگاکانی UDP";
  @override
  String get firstsBody => "پاڵێوەری هەندێک تۆڕ هەر لێشاوێکی UDP بە پاکەتە یەکەمەکانی دەناسێتەوە، و ئەوەی تێدەپەڕێت لە ئۆپەراتۆرێکەوە بۆ یەکێکی تر جیاوازە. ئەوەی لێرە دەینووسیت لە پێش پاکەتەکانی ڕێگاکانی QUIC و XHTTP بەسەر HTTP/\u20603 دەڕوات، لە هەموو تۆڕێکدا و لە جێی ئەوەی ڕاژەکار دەیدات. لەو شوێنەی نە لێرە و نە لە ڕاژەکار هیچ نەنووسرابێت، ئەم ڕێگایانە نین.";
  @override
  String get firstsFromServer => "هەر وەک ئەوەی ڕاژەکار دەیدات";
  @override
  String get firstsTurns => "تا چوار دەستپێک. هەر یەکەیان دوو چرکەی پێ دەدرێت و پاشان نۆرەی ئەوەی دواترە؛ ئەوەی وەڵامی وەرگرت جاری داهاتوو یەکەم دەڕوات.";
  @override
  String firstsPackets(int n) => '${number('$n')} پاکەت';
  @override
  String firstsOne(String n) => "دەستپێکی $n";
  @override
  String get firstsName => "ناو";
  @override
  String get firstsNameBody => "ڕاپۆرتەکان بەم ناوە دەڵێن کامیان وەڵامی وەرگرت.";
  @override
  String firstsPacket(String n) => "پاکەتی $n";
  @override
  String get firstsAddPacket => "پاکەتێک زیاد بکە";
  @override
  String firstsDropPacket(String n) => "سڕینەوەی پاکەتی $n";
  @override
  String get firstsAdd => "دەستپێکێکی تر زیاد بکە";
  @override
  String get firstsLanguage => "پاکەت چۆن دەنووسرێت";
  @override
  String get firstsLanguageBody => "هەر وەک Xray (‏noise لە جۆری exp) و AmneziaWG (‏I1 تا I5) دەینووسن: دەقەکانیان بەبێ گۆڕین کار دەکەن. یەک تا سێ پاکەت، هەر یەک لانی زۆر ١٢٥٠ بایت، و هەموو جارێک لە نوێ دروست دەکرێن.";
  @override
  List<(String, String)> get firstsParts => const [
        ('<b 0d0a>', "ئەم بایتانە بە هێکس، بە 0x یان بەبێ ئەو"),
        ('<r\u00a024>, <r\u00a010-20>', "ئەوەندە بایتی هەڕەمەکی"),
        ('<rc 5>', "پیتی هەڕەمەکی، a-z و A-Z"),
        ('<rd 5>', "ژمارەی هەڕەمەکی"),
        ('<t>', "کات، لە ٤ بایتدا"),
        ('<c>', "ژمێرەر، لە ٤ بایتدا"),
        ('<n>', "٨ بایتی هەڕەمەکی"),
      ];
  @override
  String firstsAt(String n, String what) => "نووسەی $n: $what";
  @override
  String firstsWrongWhat(String what, String found) => switch (what) {
        'outside' => "«$found» لە دەرەوەی < و >ـە",
        'open' => "دوای «$found» نیشانەی > نییە",
        'part' => "بەشی «$found» نییە؛ تەنها b، r، rc، rd، t، c و n هەن",
        'hex' => "«$found» جووت‌جووتی ژمارەی هێکس نییە",
        'count' => "«$found» نە ژمارەیە و نە دوو ژمارەی وەک 5-10",
        'more' => "«$found» لێرە زیادە: t، c و n هیچ وەرناگرن",
        'empty' => "پاکەتەکە بەتاڵە",
        'long' => "دەگاتە $found بایت؛ پاکەت لانی زۆر ١٢٥٠ بایتە",
        'name' => "«$found» ناو نییە: تا ٢٤ پیت، ژمارە، بۆشایی، . و _ و -",
        'twice' => "دووان ناویان «$found»ـە",
        'packets' => "دەستپێک یەک تا سێ پاکەتی هەیە",
        'many' => "بۆ هەر تۆڕێک لانی زۆر چوار",
        _ => what,
      };
  @override
  String get checkWaysTitle => "جار جار ڕێگاکانی تر تاقی بکەرەوە";
  @override
  String get checkWaysBody => "لە کاتی پەیوەستبووندا، بەرنامەکە هەموو ٢٠ تا ٣٠ خولەکێک بۆ ساتێک یەک دوو ڕێگای تری تاقی دەکاتەوە (چەند کیلۆبایتێک)، تا بزانێت کاتێک ڕێگای ئێستا پچڕا کامیان لێرە کار دەکەن. کاتێک پاشەکەوتی پاتری یان پاشەکەوتی داتا هەڵکرابێت، نا.";
  @override
  String get phoneBrowserTitle => "WebRTC بە وێبگەڕی مۆبایلەکە";
  @override
  String get phoneBrowserBody => "ڕێگاکانی WebRTC کەناڵەکانیان بە وێبگەڕی خودی مۆبایلەکە (WebViewـەکەی) دەکەنەوە: ئەو کات هەموو پاکەتێکیان هی وێبگەڕەکەیە، نەک لاساییکردنەوەی. ئەگەر کوژاوە بێت، ئەپەکە خۆی دەیانکاتەوە.";

  @override
  String get dnsHeading => 'تونێلی DNS';
  @override
  String get dnsTitle => 'ڕیزۆڵڤەرەکان و جۆری تۆمار';
  @override
  String dnsSummary(int yours, bool replace, String record) {
    final whose = switch ((yours, replace)) {
      (0, _) => 'ڕیزۆڵڤەرەکانی خودی پرۆفایلەکان',
      (_, true) => '${number('$yours')} ڕیزۆڵڤەری خۆت، لە جیاتی هی پرۆفایلەکان',
      _ => '${number('$yours')} ڕیزۆڵڤەری خۆت، لە پاڵ هی پرۆفایلەکان',
    };
    return '$whose · ${dnsRecordName(record)}';
  }
  @override
  String get dnsAuto => 'خۆکار';
  @override
  String get dnsBody =>
      'بۆ هەموو ئەو پرۆفایلانەی لەسەر DNS کار دەکەن. ڕیزۆڵڤەر داواکارییەکانی تونێل دەگەیەنێتە سێرڤەرەکەی؛ تا ڕیزۆڵڤەری زیاتر وەڵام بدەنەوە، تونێل خێراتر و جێگیرترە.';
  @override
  String get dnsYours => 'ڕیزۆڵڤەرەکانی خۆت';
  @override
  String get dnsNoneYet => 'هیچ؛ ڕیزۆڵڤەرەکانی خودی هەر پرۆفایلێک بەکار دێن.';
  @override
  String get dnsAdd => 'زیادکردنی ڕیزۆڵڤەر';
  @override
  String get dnsAddHint => '8.8.8.8، tls://1.1.1.1 یان https://dns.google/dns-query؛ چەندانێک بە بۆشایی جیا بکەرەوە';
  @override
  String get dnsModeAdd => 'لە پاڵ هی پرۆفایل';
  @override
  String get dnsModeReplace => 'لە جیاتییان';
  @override
  String get dnsModeAddBody => 'سەرەتا لە ڕیزۆڵڤەرەکانی تۆ دەپرسرێت، و لە هی خودی هەر پرۆفایلێکیش.';
  @override
  String get dnsModeReplaceBody => 'تەنها لە ڕیزۆڵڤەرەکانی تۆ دەپرسرێت، و لەوانەی گەڕان دەیاندۆزێتەوە.';
  @override
  String get dnsRecord => 'جۆری تۆمار';
  @override
  String dnsRecordBody(String record) => switch (record) {
        'txt' => 'زۆرترین جێ، و ئەو جۆرەی پێش هەموو دادەخرێت.',
        'aaaa' => 'نیوەی جێی TXT. لەو شوێنانە تێدەپەڕێت کە TXT داخراوە.',
        'a' => 'پێنج یەکی جێی TXT. لەو شوێنانە کار دەکات کە تەنها ناونیشان تێدەپەڕن. سێرڤەر دەبێت نوێ بێت.',
        _ => 'لە هەر ڕیزۆڵڤەرێک بە بەرینترین جۆر دەپرسرێت کە تێیدەپەڕێنێت: سەرەتا TXT، پاشان AAAA، پاشان A. ئەوەی کار دەکات بۆ هەر تۆڕێک لەبیر دەکرێت.',
      };
  @override
  String get dnsLeftOut => 'وەلانراو';
  @override
  String get dnsLetBackIn => 'دیسان بەکاری بهێنە';
  @override
  String get dnsAtOnce => 'ڕیزۆڵڤەرە زیادکراو یان وەلانراوەکان یەکسەر کار دەکەن؛ ئەوانی تر لە پەیوەندیی داهاتووەوە.';
  @override
  String get dnsHealth => 'باری ڕیزۆڵڤەرەکان';
  @override
  String get dnsHealthNone => 'پرۆفایلێک کە لەسەر DNS کار دەکات پەیوەست بکە بۆ ئەوەی باری هەر ڕیزۆڵڤەرێک ببینیت.';
  @override
  String dnsLine(String record, int rttMs, int lossPct, int sharePct) => [
        if (record.isNotEmpty) '${dnsRecordName(record)}\u200F',
        if (rttMs > 0) millis(rttMs) else 'هێشتا وەڵامی نەداوەتەوە',
        '${percent(lossPct)} بێ وەڵام',
        '${percent(sharePct)} ی داواکارییەکان',
      ].join(' · ');
  @override
  String get dnsResting => 'وەڵام ناداتەوە؛ بۆ ماوەیەک وەلانراوە';
  @override
  String get dnsItself => 'خودی ڕاژەکار';
  @override
  String dnsItselfLine(String over, int rttMs, int sharePct) => [
        if (over.isNotEmpty) '${over.toUpperCase()}\u200F',
        if (rttMs > 0) millis(rttMs),
        '${percent(sharePct)} ی داواکارییەکان',
      ].join(' · ');
  @override
  String get dnsItselfSilent => 'لەم تۆڕەدا وەڵام ناداتەوە؛ جاروبار دووبارە دەپرسرێتەوە';
  @override
  String get dnsLastOne => 'لانیکەم یەک ڕیزۆڵڤەر دەبێت لە کاردا بمێنێت.';
  @override
  String percent(int n) => '${number('$n')}٪';

  @override
  String get emptyLog => 'هێشتا هیچ نییە. ئەوەی بزوێنەر لە کاتی پەیوەستبووندا دەیکات لێرە دەردەکەوێت.';
  @override
  String get copyAll => 'کۆپیکردنی هەموو';
  @override
  String get logCopied => 'تۆمارەکە کۆپی کرا';
  @override
  String get saveLog => 'پاشەکەوتکردن لە فایلێک';
  @override
  String get logSaved => 'تۆمارەکە پاشەکەوت کرا';
  @override
  String get clearLog => "پاککردنەوەی تۆمار";
  @override
  String get logCleared => "تۆمارەکە پاککرایەوە";

  @override
  String get somethingWrong => 'سەرنەکەوت';

  // The Arabic-Indic digits, which Sorani is written with.
  static const _digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  @override
  String number(String latin) {
    final out = StringBuffer();
    for (final unit in latin.codeUnits) {
      if (unit >= 0x30 && unit <= 0x39) {
        out.write(_digits[unit - 0x30]);
      } else if (unit == 0x2e) {
        out.write('٫'); // the Arabic decimal mark
      } else {
        out.writeCharCode(unit);
      }
    }
    return out.toString();
  }

  @override
  String byteUnit(String unit) => switch (unit) {
    'B' => 'بایت',
    'KB' => 'کیلۆبایت',
    'MB' => 'مێگابایت',
    'GB' => 'گیگابایت',
    _ => 'تێرابایت',
  };
  @override
  String get servers => 'ڕاژەکارەکان';
  @override
  String viaWay(String way) => 'لە ڕێگەی $way';
  @override
  String get failedHere => 'هیچ کام لە ڕێگاکانی ئەم ڕاژەکارە لەسەر ئەم تۆڕە وەڵامیان نەدایەوە.';
  @override
  String get detailsAndSpeed => 'وردەکاری و پێوانی خێرایی';
  @override
  String get chooseServer => 'هەڵبژاردنی ڕاژەکار';
  @override
  String get manageServers => 'بەڕێوەبردنی ڕاژەکارەکان';
  @override
  String get serversHint => 'لە هەر ڕاژەکارێک بدە بۆ ئەوەی پێی پەیوەست ببیت. بۆ لیستەکەی، پەنجەت لەسەر ڕاژەکار یان ئابوونەکە ڕابگرە.';
  @override
  String waysCount(int n) => '${number('$n')} ڕێگا';
  @override
  String get addServer => 'زیادکردنی ڕاژەکار';
  @override
  String leftShort(String amount) => '$amount ماوە';
  @override
  String get connection => 'پەیوەندی';
  @override
  String get more => 'زیاتر';
  @override
  String get advanced => 'پێشکەوتوو';
  @override
  String get advancedSummary => 'ڕیزۆڵڤەرەکان و جۆری تۆمار، تاقیکاری';
  @override
  String get routingSummary => 'چی بە تونێلدا بڕوات و چی ڕاستەوخۆ';
  @override
  String rulesCount(int n) => '${number('$n')} یاسا';
  @override
  String get aboutAndUpdate => 'دەربارە و نوێکردنەوە';
  @override
  String get simple => 'سادە';
  @override
  String get advancedJson => 'پێشکەوتوو (JSON)';
  @override
  String get rulesHeading => 'یاساکان';
  @override
  String get rulesOrder => 'بە ڕیز؛ یەکەم یاسا کە بگونجێت بڕیار دەدات.';
  @override
  String get everythingElse => 'هەموو شتێکی تر';
  @override
  String get addRule => 'زیادکردنی یاسا';
  @override
  String get newRule => 'یاسای نوێ';
  @override
  String get editRule => 'دەستکاریکردنی یاسا';
  @override
  String get whatQuestion => 'چی؟';
  @override
  String get whatHappens => 'چی ڕوو بدات؟';
  @override
  String kindName(RuleKind kind) => switch (kind) { RuleKind.site => 'ماڵپەڕ یان دۆمەین', RuleKind.country => 'وڵاتێک', RuleKind.list => 'لیستی ئامادە', RuleKind.ip => 'ناونیشانی IP', RuleKind.home => 'تۆڕی ماڵ', RuleKind.torrent => 'تۆرێنت', RuleKind.advanced => 'یاسای پێشکەوتوو' };
  @override
  String get homeDetail => 'پرینتەر، مۆدێم و ئامێرەکانی وای‌فای';
  @override
  String countrySites(String country) => 'ماڵپەڕەکانی $country';
  @override
  String get countryDetail => 'ماڵپەڕ و ناونیشانەکانی ئەم وڵاتە';
  @override
  String get siteDetail => 'و ژێردۆمەینەکانی';
  @override
  String andMore(int n) => 'و ${number('$n')} ماڵپەڕی تر';
  @override
  String get listDetail => 'لیستی ئامادە';
  @override
  String get listAds => 'ڕیکلام';
  @override
  String get listAdult => 'ماڵپەڕی گەورەساڵان';
  @override
  String get ipDetail => 'ناونیشانەکان';
  @override
  String get torrentDetail => 'بەرنامەکانی تۆرێنت';
  @override
  String get advancedDetail => 'لە دۆخی پێشکەوتوودا دەستکاری دەکرێت';
  @override
  String get sitesLabel => 'ماڵپەڕەکان';
  @override
  String get sitesHelp => 'ژێردۆمەینەکانیش دەژمێردرێن. چەند ماڵپەڕ بە بۆشایی لێک جیا بکەرەوە.';
  @override
  String get ipsLabel => 'ناونیشانەکان';
  @override
  String get ipsHelp => 'وەک 1.2.3.4 یان 10.0.0.0/8؛ چەندان بە بۆشایی جیا بکەرەوە.';
  @override
  String get torrentHelp => 'تۆرێنت لە یەکەم بایتەکانی هەر پەیوەندییەک دەناسرێتەوە.';
  @override
  String get homeHelp => 'تۆڕی ناوخۆیی: مۆدێم، پرینتەر و ئامێرەکانی ماڵ یان شوێنی کار.';
  @override
  String get countryLabel => 'وڵات';
  @override
  String actionName(RuleAction action, {String server = ''}) => switch (action) { RuleAction.tunnel => 'بە تونێلدا', RuleAction.direct => 'ڕاستەوخۆ', RuleAction.block => 'داخراو', RuleAction.server => server.isEmpty ? 'لە ڕێگەی ڕاژەکارێکی ترەوە' : 'لە ڕێگەی $server' };
  @override
  String actionBody(RuleAction action) => switch (action) { RuleAction.tunnel => 'لە ڕێگەی ئەو ڕاژەکارەی کە پەیوەستە', RuleAction.direct => onDesktop ? 'بێ تونێل، بە ئینتەرنێتی خودی کۆمپیوتەر' : 'بێ تونێل، بە ئینتەرنێتی خودی مۆبایل', RuleAction.block => 'هەرگیز ناکرێتەوە', RuleAction.server => 'هەر کاتێک پێویست بوو خۆی پەیوەست دەبێت' };
  @override
  String get badSites => 'ناوی ماڵپەڕ بە دروستی بنووسە، وەک example.com.';
  @override
  String get badAddresses => 'ناونیشان یان مەودا بە دروستی بنووسە، وەک 1.2.3.0/24.';
  @override
  String get chooseOne => 'یەکێک هەڵبژێرە.';
  @override
  String get noOtherServer => 'ڕاژەکارێکی تر نییە؛ سەرەتا یەکێک زیاد بکە.';
  @override
  String get tryLabel => 'ئەم ماڵپەڕە بە کوێدا دەڕوات؟';
  @override
  String get tryIt => 'تاقی بکەرەوە';
  @override
  String byRule(int n, String title) => 'بە یاسای ${number('$n')} ($title)';
  @override
  String get byOtherwise => 'بە «هەموو شتێکی تر»';
  @override
  String decided(String action, String by) => '$action، $by';
  @override
  String get routingHelpTitle => 'یاساکان چۆن کار دەکەن؟';
  @override
  String get routingHelpBody => 'هەر جارێک بەرنامەیەک شوێنێک دەکاتەوە، یاساکان لە سەرەوە بۆ خوارەوە سەیر دەکرێن و یەکەم یاسا کە بگونجێت بڕیار دەدات: بە تونێلدا، ڕاستەوخۆ، داخراو، یان لە ڕێگەی ڕاژەکارێکی ترەوە. ئەگەر هیچ یاسایەک نەگونجا، «هەموو شتێکی تر» بڕیار دەدات.\n\nبۆ گۆڕینی ڕیز، دەستەکەی تەنیشت یاساکە ڕابکێشە. بۆ دەستکاری یان سڕینەوە، لە یاساکە بدە.\n\nبۆ بینینی ئەوەی ماڵپەڕێک بە کوێدا دەڕوات، لە «ئەم ماڵپەڕە بە کوێدا دەڕوات؟» بینووسە.';
  @override
  String get jsonNote => 'هەمان یاساکانی دۆخی سادە، بە شێوەی JSON. هەر گۆڕانکارییەک لێرە، لە دۆخی سادەشدا دەبینرێت.';
  @override
  String jsonOk(int n) => 'دروستە: ${number('$n')} یاسا';
  @override
  String jsonBad(String why) => 'دروست نییە: $why';
  @override
  String get notRouting => 'دەبێت ئۆبجێکتێکی JSON بێت، وەک { "rules": [ … ] }.';
  @override
  String get formatHelp => 'ڕێنمایی شێواز';
  @override
  String get formatHelpBody => 'هەر یاسایەک ئۆبجێکتێکە بە یەک یان چەند دانەیەک لەمانە، و "action" (tunnel، direct یان block) یان "outbound" (ناسنامەی ڕاژەکارێکی تر):\n\n"domain_suffix": ماڵپەڕەکان و ژێردۆمەینەکانیان\n"domain": ناوەکان، بە full:، domain:، keyword:، regexp: یان geosite:\n"ip": ناونیشانەکان، مەوداکان یان geoip:\n"list": لیستەکان، وەک "ir" یان "private"\n"port"، "network" و "protocol"\n\n"default" دەڵێت چی بەسەر هەموو شتێکی تردا بێت.';
  @override
  String importedToSave(int n) => '${number('$n')} یاسا هێنرایە ناوەوە. بۆ هێشتنەوەیان، پاشەکەوتی بکە.';
  @override
  String get discardQuestion => 'گۆڕانکارییە پاشەکەوتنەکراوەکان فڕێ بدرێن؟';
  @override
  String get discard => 'فڕێی بدە';
  @override
  String get saved => 'پاشەکەوت کرا';
  @override
  String get routing => 'ڕێڕەوکردن';
  @override
  String get noProfilesTitle => 'هێشتا ڕاژەکارت نییە';
  @override
  String get noProfilesBody => 'ڕاژەکار ڕێگایەکە بۆ گەیشتن بە ئینتەرنێت. بەستەری novra:// یان کۆدی QR کە پێت دراوە زیاد بکە، یان WARPێکی بێبەرامبەر دروست بکە.';
  @override
  String get makeWarp => 'دروستکردنی WARPی بێبەرامبەر';
  @override
  String get importXray => 'هێنان لە v2rayNG یان Xray';
  @override
  String get importXrayBody => 'ڕێکخستنی Xray یان v2rayNG بلکێنە، تەواو یان تەنها بەشی ڕێڕەوکردنەکەی. یاساکانی لە دەستکاریکەرەکەدا دەچنە شوێنی ئەمانە؛ تا پاشەکەوتی نەکەیت هیچ ناگۆڕێت.';
  @override
  String get noProfile => 'هێشتا ڕاژەکار نییە';
  @override
  String get listSeparator => '، ';

  @override
  String get localProfiles => 'لێرە زیادکراو';
  @override
  String serversCount(int n) => '${number('$n')} ڕاژەکار';
  @override
  String updatedAgo(Duration d) => d.inMinutes < 1 ? 'ئێستا نوێکرایەوە' : d.inMinutes < 60 ? '${number('${d.inMinutes}')} خولەک لەمەوبەر نوێکرایەوە' : d.inHours < 48 ? '${number('${d.inHours}')} کاتژمێر لەمەوبەر نوێکرایەوە' : '${number('${d.inDays}')} ڕۆژ لەمەوبەر نوێکرایەوە';
  @override
  String get pingAll => 'پینگی هەموو ڕاژەکارەکان';
  @override
  String get ping => 'پینگ';
  @override
  String milliseconds(int ms) => '$ms ms';
  @override
  String get pingTimeout => 'بێ وەڵام';

  @override
  String get pingChoked => 'دەخنکێنرێت';
  @override
  String get pingInUse => 'لە بەکارهێناندایە';
  @override
  String get pingNoWay => 'هیچ ڕێگایەک هەڵنەکراوە';
  @override
  String get pingFailed => 'سەرنەکەوت';
  @override
  String get pingSameKind => 'هەمان جۆر';
  @override
  String get sortBy => 'ڕیزکردن بەپێی';
  @override
  String get sortAdded => 'بەپێی زیادکردن';
  @override
  String get sortName => 'ناو';
  @override
  String get sortPing => 'پینگ';
  @override
  String get updateSubscriptions => 'نوێکردنەوەی هەموو ئابوونەکان';
  @override
  String get deleteTimedOut => 'سڕینەوەی ڕاژەکارە بێ وەڵامەکان';
  @override
  String deleteTimedOutQuestion(int n) => '${number('$n')} ڕاژەکار لە کاتی خۆیدا وەڵامیان نەدایەوە. بسڕدرێنەوە؟';
  @override
  String get editSubscription => 'ڕێکخستنی ئابوونە';
  @override
  String get subscriptionName => 'ناو';
  @override
  String get subscriptionNameHelp => 'ئارەزوومەندانە: ئەگەر بەتاڵ بێت، ئەو ناوەی دابینکەر دەیدات یان ناونیشانەکەی.';
  @override
  String get subscriptionAddress => 'ناونیشان (URL)';
  @override
  String get autoUpdate => 'نوێکردنەوەی خۆکار';
  @override
  String get autoUpdateOff => 'کوژاوە';
  @override
  String get autoUpdateFromPanel => 'وەک دابینکەر دەڵێت';
  @override
  String autoUpdateFromPanelEvery(String every) => 'وەک دابینکەر دەڵێت ($every)';
  @override
  String everyHours(int n) => 'هەر ${number('$n')} کاتژمێر';
  @override
  String get updateNow => 'ئێستا نوێ بکەرەوە';
  @override
  String get deleteSubscription => 'سڕینەوەی ئابوونە';
  @override
  String deleteSubscriptionQuestion(String name, int n) => '$name و ${serversCount(n)}ەکەی بسڕدرێنەوە؟';
  @override
  String get subscriptionGone => 'ئەم ئابوونەیە ئیتر لێرە نییە.';
  @override
  String get badPage => 'ئەمە ناونیشان نییە: بە https:// دەست پێ دەکات';
  @override
  String connectedOver(String way) => 'پەیوەستە لە ڕێگای $way';
  @override
  String get exitAddress => 'لە کوێوە دەردەچیت';
  @override
  String get askingAddress => 'پرسیار دەکرێت لە کوێوە دەردەچیت…';
  @override
  String get addressUnknown => 'نەتوانرا بپرسرێت لە کوێوە دەردەچیت.';
  @override
  String get addressNetwork => 'تۆڕ';
  @override
  String get addressCountry => 'وڵات';
  @override
  String get addressPlace => 'شار';
  @override
  String get addressCoordinates => 'پانی و درێژی';
  @override
  String get geoFiles => 'لیستە جوگرافییەکان';
  @override
  String get geoFilesSummary => 'ماڵپەڕ و ناونیشانەکانی هەر وڵاتێک، بۆ یاساکان';
  @override
  String get geoFilesBody => 'یاساکان ماڵپەڕ و ناونیشانەکانی وڵاتێک و لیستی وەک ڕیکلام لەم دوو فایلەوە دەناسن. Novra لەگەڵیاندا دێت؛ ئەگەر دووبارە دابەزێنرێن نوێترن.';
  @override
  String get geoSites => 'ماڵپەڕەکان (geosite)';
  @override
  String get geoAddresses => 'ناونیشانەکان (geoip)';
  @override
  String get geoBuiltIn => 'لەگەڵ ئەپەکەدا';
  @override
  String geoDownloaded(String date) => 'دابەزێنراوە $date';
  @override
  String geoLists(int n) => '${number('$n')} لیست';
  @override
  String get geoUpdateBoth => 'دابەزاندنەوەی هەردووکیان';
  @override
  String get geoNext => 'لە کاتی پەیوەستبووندا لە ڕێگای تونێلەوە، ئەگینا ڕاستەوخۆ. یاساکان لە پەیوەندیی داهاتووەوە دەیانخوێننەوە.';
  @override
  String get tunnelDns => 'DNS';
  @override
  String get tunnelDnsBody => 'ئەو شوێنەی ناوەکانی ئەپەکان دەیپرسن لێی دەپرسرێن، لە ڕێگای تونێلەوە: بە HTTPS (DoH) یان TLS (DoT)، بۆ ئەوەی کەس لە ڕێگادا نەیانخوێنێتەوە.';
  @override
  String get dnsOwn => 'هی خۆت';
  @override
  String get dnsOwnHint => 'https://1.1.1.1/dns-query';
  @override
  String get dnsOwnHelp => 'هەر هێڵێک یەکێک، بە ڕیز دەپرسرێن: https://… (DoH)، tls://… (DoT)، tcp://… یان udp://… (DoU؛ ئەگەر ڕێگاکە UDP نەبات، بە TCP)';
  @override
  String get byDefault => 'بنەڕەت';
  @override
  String get ipVersion => 'وەشانی IP';
  @override
  String get ipv4And6 => 'IPv4 و IPv6';
  @override
  String get ipv4Only => 'تەنها IPv4';
  @override
  String get ipv4OnlyBody => 'بۆ ڕاژەکاری بێ IPv6 و ئەو ئەپانەی باش لەگەڵیدا کار ناکەن. IPv6 لە ناو تونێلدا ڕادەگیرێت بۆ ئەوەی بە دەوریدا نەڕوات.';
  @override
  String get keepTunnel => 'هێشتنەوەی تونێل لە کاتی گۆڕیندا';
  @override
  String get keepTunnelBody => 'تا ڕاژەکارێکی تر پەیوەست دەبێت، هیچ لە دەرەوەی تونێلەوە ناڕوات.';
  @override
  String get alwaysOn => 'VPNی هەمیشە هەڵکراو';
  @override
  String get alwaysOnBody => 'ڕێکخستنەکانی VPNی مۆبایل، بۆ هەمیشە هەڵکراوی Novra و بەستنی ئەوەی بەبێ ئەو دەڕوات';
  @override
  String get pingSettings => 'پینگ';
  @override
  String secondsShort(int n) => '${number('$n')} چرکە';
  @override
  String get pingBody => 'پینگ لە ڕێگای هەر ڕاژەکارێکەوە پەڕەیەکی بچووک دەخوازێت، وەک پەیوەستبوون، و دەڵێت وەڵامەکە چەندی خایاند.';
  @override
  String get pingWait => 'زۆرترین چاوەڕوانی';
  @override
  String get pingTogether => 'ڕاژەکار لە یەک کاتدا';
  @override
  String get pingPage => 'پەڕەی داواکراو';
  @override
  String get pingPageHelp => 'بەتاڵ: پەڕەیەک کە بۆ ئەمە دروستکراوە و هیچ ناگەڕێنێتەوە.';
  @override
  String get subscriptionsSettings => 'ئابوونەکان';
  @override
  String get subscriptionsSettingsSummary => 'نوێکردنەوەیان، و ئەپەکە چ ناوێک بە خۆی دەدات';
  @override
  String get updateOnOpen => 'نوێکردنەوە لە کاتی کردنەوەی ئەپەکەدا';
  @override
  String get updateOnOpenBody => 'هەموو ئابوونەیەک هەر جارێک Novra دەکرێتەوە دووبارە وەردەگیرێتەوە، جگە لە ماوەی خۆی.';
  @override
  String get userAgent => 'ئەو ناوەی ئەپەکە دەیدات (User-Agent)';
  @override
  String get userAgentBody => 'هەندێک دابینکەر بەپێی ئەو ئەپەی دەپرسێت شت دەدەن. پانێڵی خودی Novra پێویستی بە ناوێکی تر نییە.';
  @override
  String get userAgentOwn => 'ناوێکی تر';
  @override
  String get share => 'هاوبەشکردن لەم تۆڕەدا';
  @override
  String get shareBody => 'ئامێرەکانی تر لەسەر ئەم وای‌فایە یان هۆتسپۆتی ئەم مۆبایلە دەتوانن بەم پرۆکسیانە و بەو ناو و وشەی نهێنییەی خوارەوە بە تونێلدا بڕۆن.';
  @override
  String get shareWhere => 'لە ئامێرەکەی تردا دابنێ';
  @override
  String get shareNoNetwork => 'ئەم مۆبایلە لەسەر هیچ وای‌فایەک نییە و هۆتسپۆتیش ناکات.';
  @override
  String get shareNext => 'لە پەیوەندیی داهاتوودا جێبەجێ دەکرێت.';
  @override
  String get newPassword => 'دروستکردنی وشەی نهێنیی نوێ';
  @override
  String get userName => 'ناوی بەکارهێنەر';
  @override
  String get password => 'وشەی نهێنی';
  @override
  String get copied => 'کۆپی کرا';
  @override
  String get on => 'هەڵکراو';
  @override
  String get backup => 'پاشەکەوت';
  @override
  String get backupSummary => 'ڕاژەکار و ڕێکخستنەکان، لە فایلێکدا';
  @override
  String get backupBody => 'پاشەکەوتەکە هەموو ڕاژەکارێک، ئەو ئابوونانەی لێیەوە هاتوون و ڕێکخستنەکان لەخۆ دەگرێت: بۆ هەڵگرتن یان بردن بۆ مۆبایلێکی تر.';
  @override
  String get exportBackup => 'پاشەکەوتکردنی پاشەکەوت';
  @override
  String get importBackup => 'گەڕاندنەوەی پاشەکەوت';
  @override
  String get backupBeside => 'لە تەنیشت ڕاژەکارەکانی ئێرە';
  @override
  String get backupInPlace => 'لە جیاتی ڕاژەکارەکانی ئێرە';
  @override
  String get backupSaved => 'پاشەکەوتەکە پاشەکەوت کرا.';
  @override
  String backupTaken(int n) => 'گەڕێندرایەوە: ${serversCount(n)}.';
  @override
  String get backupSecret => 'پاشەکەوتەکە وەک لینکەکان کلیلی ڕاژەکارەکانی تێدایە: لای خۆت بیهێڵەوە.';
  @override
  String get savedInDownloads => 'لە بوخچەی داگرتنەکاندا';
  @override
  String get noFiles => 'لێرە هیچ ڕێگایەک بۆ هەڵبژاردنی فایل نییە.';
  @override
  String get reset => 'ڕێکخستنەوە';
  @override
  String get resetBody => 'هەر یەکێکیان بە جیا بگەڕێنەوە بۆ دۆخی یەکەم.';
  @override
  String get resetServers => 'سڕینەوەی هەموو ڕاژەکارەکان';
  @override
  String get resetServersBody => 'و ئابوونەکان؛ ئەوەی لە بەکارهێناندایە دەمێنێتەوە';
  @override
  String get resetServersQuestion => 'هەموو ڕاژەکار و ئابوونەکان بسڕدرێنەوە؟';
  @override
  String get resetRouting => 'یاساکانی ڕێڕەوکردن';
  @override
  String get resetRoutingBody => 'وەک دامەزراندنێکی نوێ';
  @override
  String get resetRoutingQuestion => 'یاساکانی ڕێڕەوکردن بگەڕێنەوە بۆ دۆخی یەکەم؟';
  @override
  String get resetGeo => 'لیستە جوگرافییەکان';
  @override
  String get resetGeoBody => 'ئەوانەی لەگەڵ Novra هاتوون، لە جیاتی دابەزێنراوەکان';
  @override
  String get resetGeoQuestion => 'لیستە دابەزێنراوەکان لاببرێن؟';
  @override
  String get resetDns => 'DNS';
  @override
  String get resetDnsBody => 'لە ڕێگای تونێل و سەر DNS، وەک خۆیان بوون';
  @override
  String get resetDnsQuestion => 'ڕێکخستنەکانی DNS بگەڕێنەوە بۆ دۆخی یەکەم؟';
  @override
  String get resetDone => 'کرا.';
  @override
  String get novraOnline => 'Novra لە وێب و تێلێگرام';
  @override
  String get website => 'ماڵپەڕ';
  @override
  String get websiteBody => 'ڕێنمایی و زیاتر دەربارەی Novra';
  @override
  String get telegramChannel => 'کەناڵ';
  @override
  String get telegramChannelBody => 'هەواڵ و وەشانی نوێ';
  @override
  String get telegramGroup => 'گروپ';
  @override
  String get telegramGroupBody => 'پرسیار و یارمەتی';
  @override
  String get disclaimer => 'Novra هیچ ڕاژەکارێکی خۆی نادات و هیچ شتێک لەوەی دەیکەیت کۆ ناکاتەوە. ئەو ڕاژەکارانەی زیادیان دەکەیت هی خۆتن یان هی دابینکەرەکەت.';


  @override
  String get autoConnect => 'پەیوەندیی خۆکار';
  @override
  String autoConnecting(String server) => 'باشترین $server بوو: پەیوەست دەبێت پێیەوە.';
  @override
  String get autoNoneAnswered => 'هیچ ڕاژەکارێکی ئەم ئابوونەیە وەڵامی نەدایەوە.';


  @override
  String get appearance => 'ڕووکار';
  @override
  String get appearanceSystem => 'وەک مۆبایلەکە';
  @override
  String get appearanceLight => 'ڕووناک';
  @override
  String get appearanceDark => 'تاریک';


  @override
  String get logLevel => 'ئاستی لۆگ';
  @override
  String get logLevelDebugHelp => 'هەموو شتێک، بۆ دۆزینەوەی هۆکار';
  @override
  String get logLevelInfoHelp => 'ئەوەی ڕوودەدات (بنەڕەت)';
  @override
  String get logLevelWarnHelp => 'تەنها کێشەکان';
  @override
  String get logLevelErrorHelp => 'تەنها هەڵەکان';
  @override
  String get logLevelNoneHelp => 'هیچ';


  @override
  String get vpnTakenOther => 'VPNێکی تر جێگای Novraی گرتەوە. دایبخە و دووبارە پەیوەست بە.';
  @override
  String get vpnTakenOff => 'VPNی Novra لە مۆبایلەکەدا کوژێنرایەوە.';
  @override
  String get phoneVpnSettings => 'ڕێکخستنەکانی VPNی مۆبایل';

  @override
  String get steadyMoved => 'هەندێک ڕێگای ئەم ڕاژەکارە لەسەر ئەم تۆڕە چەند چرکەیەک دوای پەیوەستبوون دەپچڕێن؛ ڕێگایەکی تر پەیوەندییەکە هەڵدەگرێت.';
  @override
  String get steadyNot => 'ڕێگاکانی ئەم ڕاژەکارە لەسەر ئەم تۆڕە نامێننەوە: هەر یەکێک چەند چرکەیەک دوای پەیوەستبوون دەپچڕێت. لەوانەیە تۆڕەکە ناونیشانی ڕاژەکارەکە تێکبدات.';
  @override
  String get stalled => "داتا تێناپەڕێت";

  @override
  String get stalledHint => "پەیوەندییەکی نوێ دروست دەکرێت";

  @override
  String get silentOutside =>
      'ئینتەرنێتی ناوخۆ کار دەکات، بەڵام ڕێگای دەرەوە داخراوە. Novra بەردەوامە لە هەوڵدان.';

  @override
  String get silentAll => 'هیچ وەڵامێک لە تۆڕەکەوە نایەت. Novra بەردەوامە لە هەوڵدان.';


  @override
  String get cdnTitle => 'ئایپییە پاکەکان';
  @override
  String get cdnBody => 'لەو شوێنەی ناونیشانە ئاساییەکانی CDN داخراون، ناونیشانەکانی تری زۆرجار کراوەن. ڕێگاکانی ناو CDN سەرەتا ئەمانە تاقی دەکەنەوە و هەر ناوی ڕاژەکارەکەیان دەنێرن.';
  @override
  String get cdnYours => 'ناونیشانەکانت';
  @override
  String get cdnNoneYet => 'هێشتا هیچ: ئەوانەی لەسەر تۆڕەکەت کار دەکەن زیاد بکە، یان لە خوارەوە بیاندۆزەرەوە.';
  @override
  String get cdnAdd => 'زیادکردنی ناونیشان';
  @override
  String get cdnAddHint => '104.16.0.1 یان 172.64.0.1:2053؛ چەندانێک بە بۆشایی جیا بکەرەوە';
  @override
  String cdnBad(String address) => '\u2066$address\u2069 ناونیشانی IP نییە، نە بە تەنها و نە لەگەڵ پۆرت.';
  @override
  String get cdnFind => 'دۆزینەوەی ئایپیی پاک';
  @override
  String get cdnFindBody => 'لەم تۆڕەوە، چەند سەد ناونیشانی Cloudflare بە ناوی ئەو ماڵپەڕانە تاقی دەکرێنەوە کە تۆڕەکان ڕێگەیان پێ دەدەن، بۆیە لەو شوێنەی ناوی ڕاژەکارەکەت داخراوە هەر ناونیشان دەدۆزرێتەوە. پاشان ڕێگای CDNی ڕاژەکارەکەت، بە هەموو شێوەکانی، بە خێراترینەکاندا تێدەپەڕێت. ئەوانەی ڕێگاکە دەگەیەنن بۆ ناونیشانەکانت زیاد دەکرێن. نزیکەی خولەکێک دەخایەنێت.';
  @override
  String get cdnStart => 'دەستپێکردنی گەڕان';
  @override
  String cdnChecking(int done, int total) => 'ڕێگاکە بە خێراترینەکاندا تێدەپەڕێنرێت: ${number('$done')} لە ${number('$total')}.';
  @override
  String cdnAdded(int n) => '${number('$n')} ناونیشان ڕێگاکە دەگەیەنن و ئێستا یەکەمی ناونیشانەکانتن.';
  @override
  String get cdnNoneFound => 'لەم تۆڕەوە هیچ ناونیشانێک ڕێگاکەی نەگەیاند. دووبارە هەوڵ بدەرەوە، یان لە مەودای تردا بگەڕێ.';
  @override
  String get cdnRanges => 'لە کوێ بگەڕێت';
  @override
  String get cdnRangesHint => 'مەودای وەک 104.16.0.0/13؛ ئەگەر بەتاڵ بێت، هی Cloudflare';
  @override
  String get cdnServer => 'ڕاژەکار';
  @override
  String get cdnNoWay => 'هیچ یەک لە ڕاژەکارەکانت ڕێگای ناو CDNی نییە.';
  @override
  String get cdnWorks => 'ڕێگاکە دەگەیەنێت';
  @override
  String cdnSummary(int n) => n == 0 ? 'هێشتا هیچ' : '${number('$n')} ناونیشان';
  @override
  String get cdnStartTitle => 'دەستپێکی ڕێگاکانی CDN و TLS';
  @override
  String get cdnStartBody => 'هەندێک تۆڕ پەیوەندی بە CDN، یان پەیوەندی TLS بە خودی ڕاژەکار، بەپێی ئەو ناوەی پیشانی دەدات دەوەستێنن. کاتێک ئەپەکە ئەمە دەبینێت، لە جیاتی ناوی ڕاژەکار ناوێکی تر پیشانی تۆڕەکە دەدات. پێویست ناکات هیچ بگۆڕیت: تا خۆت شتێک دانەنێیت، ئەوەی ڕاژەکارەکەت دەیدات یان لەگەڵ ئەپەکە دێت بەکار دەهێنرێت.';
  @override
  String cdnFrom(String source) => switch (source) {
        'user' => 'خۆت داتناوە',
        'panel' => 'لە ڕاژەکارەکەتەوە',
        _ => 'لەگەڵ ئەپەکە دێت',
      };
  @override
  String get cdnNames => 'ئەو ناوانەی پیشان دەدرێن';
  @override
  String get cdnNamesBody => 'لە هەر دێڕێک یەک، بە ڕیزی تاقیکردنەوە: ماڵپەڕە ناسراوەکانی پشت Cloudflare کە لە تۆڕەکەتدا دەکرێنەوە. بەتاڵ: خۆکار.';
  @override
  String cdnBadName(String name) => '\u2066$name\u2069 ناوی ماڵپەڕ نییە.';
  @override
  String get cdnTtl => 'ناوەکەی تر تا کوێ بڕوات (TTL)';
  @override
  String get cdnTtlAuto => 'ئەپەکە دەیپێوێت';
  @override
  String get cdnTtlBody => 'دەبێت لە فلتەر تێپەڕێت و نەگاتە CDN. ژمارەیەک لە ١ تا ٦٤؛ بەتاڵ: خۆکار. تا خودی ڕاژەکار هەمیشە خۆکارە.';
  @override
  String get cdnTwo => 'شێوە دوو پارچەییەکان';
  @override
  String get cdnSplit => 'بڕین لە دوای چەند بایت (split)';
  @override
  String get cdnSplitBody => 'پاکەتی یەکەم چەند بایتی هەبێت: فلتەرێک کە لەسەر ئەو بڕیار دەدات، لەم چەند بایتەوە نازانێت کە ئەمە TLSـە. ژمارەیەک لە ١ تا ٤؛ بەتاڵ: خۆکار.';
  @override
  String get cdnRecord => 'قەبارەی تۆماری یەکەم (records)';
  @override
  String get cdnRecordBody => 'چەند بایت لە پەیامی یەکەم لە تۆماری یەکەمی TLSدا بڕوات. ناوی ڕاژەکار هەرگیز نابڕدرێت. ژمارەیەک لە ١ تا ٦٤؛ بەتاڵ: خۆکار.';
  @override
  String get cdnForms => 'شێوەکان، بە ڕیزی تاقیکردنەوە';
  @override
  String get cdnFormsBody => 'ئەو شێوانەی ناوی ڕاژەکار دەشارنەوە («لە پشت ناوێکی تر»، «بایتی بەپەلە» و سێ شێوەی دوو پارچەیی) تەنیا لەو شوێنە تاقی دەکرێنەوە کە تۆڕەکە پەیوەندییەکی وەستاندبێت کە ناوی خۆی پیشان دابێت.';
  @override
  String get cdnNoForm => 'دەبێت لانیکەم یەک شێوە هەڵکراو بمێنێتەوە.';
  @override
  String get cdnAutomatic => 'گەڕانەوە بۆ خۆکار';
  @override
  String get cdnStops => 'ئەم تۆڕە پەیوەندییەکان بەپێی ناوەکانیان دەوەستێنێت.';
  @override
  String cdnShown(String name) => 'ئەوەی ئێستا لە جیاتی پیشان دەدرێت: \u2066$name\u2069';
  @override
  String get cdnNoDecoys => 'لەم سیستەمەوە ناتوانرێت پەیامێک بنێردرێت کە تەنیا تۆڕەکە بیبینێت؛ بۆیە ناوێکی تر پیشان نادرێت.';
  @override
  String get cdnNoDisorder => 'شێوەی «${form('disorder')}» لەم سیستەمەوە نانێردرێت؛ لێرە بەسەریدا تێدەپەڕێت.';
  @override
  String get cdnGiven => 'دوای ناونیشانەکانی خۆت تاقی دەکرێنەوە.';
  @override
  String get warpSearchTitle => 'گەڕان بۆ WARP';
  @override
  String get warpSearchBody => 'زۆر تۆڕ هەندێک لە ناونیشانەکانی WARP دادەخەن، یان پەیوەندی پێیەوە دوای یەکەم پاکێتەکانی دەوەستێنن. ئەپەکە بەم لیستانەدا دەگەڕێت تا ڕێگایەک بدۆزێتەوە کە بەڕاستی داتا بگوازێتەوە، و بۆ ئەو تۆڕە لەبیری دەمێنێت. پێویست ناکات لێرە هیچ بگۆڕیت. ئەوەی دایدەنێیت جێی لیستی ئەپەکە دەگرێتەوە و هیچ ڕاژەکارێک ناتوانێت بیگۆڕێت.';
  @override
  String get warpAddresses => 'ناونیشانەکان';
  @override
  String get warpAddressesBody => 'لە هەر دێڕێک یەک: ناونیشانێک، ناونیشانێک لەگەڵ پۆرتەکەی، یان مەودایەک وەک 162.159.199.0/24. بەتاڵ: خۆکار.';
  @override
  String get warpPorts => 'پۆرتەکان';
  @override
  String get warpPortsBody => 'ژمارەکانی ١ تا ٦٥٥٣٥، بە ڕیزی تاقیکردنەوە. بەتاڵ: خۆکار.';
  @override
  String get warpInside => 'پشکنینی تونێل';
  @override
  String get warpFill => 'داگرتنی تاقیکاری لە';
  @override
  String get warpFillBody => 'هەر جارێک WARP پەیوەست دەبێت، ٦٤ کیلۆبایت لەم ڕاژەکارەوە و لەناو تونێلەوە دادەگیرێت تا دەربکەوێت بەڕاستی داتا دەگوازێتەوە. ڕاژەکارەکە دەبێت وەک تاقیکردنەوەی خێرایی Cloudflare وەڵام بداتەوە. بەتاڵ: خۆکار.';
  @override
  String get warpResolvers => 'ڕیزۆڵڤەرەکان';
  @override
  String get warpResolversBody => 'ناونیشانی IPی ئەو ڕیزۆڵڤەرانەی لەناو تونێلەوە پرسیاریان لێ دەکرێت، لە هەر دێڕێک یەک. بەتاڵ: خۆکار.';
  @override
  String get warpDevice => 'تۆمارکردنی ئامێر';
  @override
  String get warpApi => 'APIی Cloudflare';
  @override
  String get warpApiBody => 'ئەو ناوەی پێی دەگەین، یان name@address بۆ گەیشتن پێی لە ناونیشانێکەوە کە خۆت هەڵیدەبژێریت. لە هەر دێڕێک یەک، بە ڕیزی تاقیکردنەوە. بەتاڵ: خۆکار.';
  @override
  String warpBad(String text) => '\u2066$text\u2069 لێرە بەکار نایەت.';


  @override
  String get support => 'پشتگیری';

}
