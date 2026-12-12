// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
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
  'xhttp': 'XHTTP لەسەر HTTP/2',
  'ssh': 'SSH، وەک چوونەژوورەوە لە دوورەوە',
  'dns': 'تونێلی DNS',
  'direct': 'ئەم تۆڕە',
};

const _forms = {
  'whole': 'تەوقەکردن بە یەکجار',
  'pieces': 'تەوقەکردن پارچە پارچە',
  'sni': 'ناو لە پارچەی ورددا',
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
  String get profiles => 'پرۆفایلەکان';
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
  String get noProfile => 'هێشتا هیچ پرۆفایلێک نییە';
  @override
  String get chooseProfile => 'زیادکردنی پرۆفایل';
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
  String get engineGone => 'بزوێنەر وەڵام ناداتەوە؛ دوای چەند چرکەیەک دووبارە هەوڵ دەدرێتەوە.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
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
  String get noProfilesTitle => 'هێشتا هیچ ڕێگایەکت نییە';
  @override
  String get noProfilesBody =>
      'پرۆفایل واتە ڕێگایەک بۆ گەیشتن بە ئینتەرنێت. ئەو بەستەرە novra://ـیە بلکێنە کە پێیان داویت، یان پرۆفایلێکی بەخۆڕایی WARP دروست بکە.';
  @override
  String get pasteLink => 'لکاندنی بەستەر';
  @override
  String get makeWarp => 'دروستکردنی پرۆفایلی WARP';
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
  String get tries => 'بە ڕیز تاقی دەکاتەوە';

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
      'Novra ڕێگا هەڵکراوەکان بەم ڕیزبەندییە تاقی دەکاتەوە. ڕێگایەک کە لە تۆڕێکدا پەیوەست بێت، جاری داهاتوو لەو تۆڕەدا یەکەم تاقی دەکرێتەوە؛ ڕیزبەندییەکی نوێ کە پاشەکەوتی بکەیت، دووبارە لە خۆیەوە دەست پێدەکات. ڕێگای کوژاوە دەمێنێتەوە و تاقی ناکرێتەوە.';
  @override
  String get wayOn => 'تاقی بکرێتەوە';
  @override
  String get oneWayOn => 'دەبێت لانیکەم یەک ڕێگا هەڵکراو بمێنێتەوە.';
  @override
  String get moveUp => 'بۆ سەرەوە';
  @override
  String get moveDown => 'بۆ خوارەوە';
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
  String get routing => 'چی بە تونێلدا بڕوات';
  @override
  String get countryDirect => 'ماڵپەڕەکانی ناو وڵاتێک ڕاستەوخۆ بکرێنەوە';
  @override
  String get countryDirectBody =>
      'بانک و خزمەتگوزارییە حکومییەکان زۆرجار وەڵامی سەردانکەری دەرەوە نادەنەوە. ئەو شوێنانەی لەناو وڵاتی هەڵبژێردراودان بە تونێلدا ناڕۆن.';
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
  String get importXray => 'هێنانی ڕێڕەوکردنی Xray';
  @override
  String get importXrayBody =>
      'ڕێکخستنی Xray بلکێنە، تەواوی یان تەنها بەشی ڕێڕەوکردنەکەی. ڕێساکانی جێگای ڕێساکانی ئێرە دەگرنەوە، و هەرچییەک Novra نەتوانێت وەک Xray بیکات دەوترێت.';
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
  String rulesInUse(int n) => '${number('$n')} ڕێسا لە کاردایە';
  @override
  String get removeRules => 'لابردنی ڕێساکان';
  @override
  String get notXray => 'ئەمە ڕێکخستنی Xray نییە، یان ناخوێندرێتەوە.';
  @override
  String get localDirect => 'تۆڕی ناوخۆیی ڕاستەوخۆ بێت';
  @override
  String get localDirectBody => 'چاپکەر، ڕاوتەر و ئامێرەکانی تری وایفایەکەی خۆت.';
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
}
