// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
import 'rules.dart';
import 'strings.dart';

const _stages = {
  'warp-wg': 'WARP عبر WireGuard',
  'warp-masque': 'WARP عبر MASQUE',
  'warp-masque-h2': 'WARP عبر MASQUE (HTTP/2)',
  'relay': 'خادم ترحيل',
  'socks5': 'خادم SOCKS5',
  'noise-kcp': 'جلسة مشفّرة',
  'tls': 'TLS، كأنه موقع ويب',
  'reality': 'Reality، كأنه موقع حقيقي',
  'cdn': 'WebSocket عبر CDN',
  'quic': 'QUIC عبر UDP',
  'webrtc': 'WebRTC، كمكالمة فيديو',
  'xhttp': 'HTTP/2، كطلبات ويب',
  'xhttp-h3': 'HTTP/3، كطلبات ويب',
  'xhttp-plain': 'HTTP، كطلبات ويب',
  'ssh': 'SSH، كأنه دخول عن بُعد',
  'scrambled': 'TCP مشوَّش، تجريبي',
  'dns': 'نفق DNS',
  'direct': 'هذه الشبكة',
};

const _forms = {
  'whole': 'المصافحة دفعة واحدة',
  'pieces': 'المصافحة على أجزاء',
  'sni': 'الاسم في أجزاء صغيرة',
  'stun': 'طلب STUN أولًا',
  'dns': 'استعلام DNS أولًا',
  'own': 'الحزم المكتوبة لهذه الشبكة أولًا',
  'uneven': 'الشكل الثاني',
  'plain': 'بلا TLS',
  'relay': 'عبر مُرحِّل',
  'ech': 'الاسم مشفّر، ECH',
  'decoy': 'خلف اسم آخر',
  'oob': 'بايت عاجل في الاسم',
  'split': 'مقطوعة بعد بايتاتها الأولى',
  'disorder': 'نصفان، الثاني أولًا',
  'records': 'في سجلَّي TLS',
};

const _countries = {
  'ir': 'إيران', 'cn': 'الصين', 'ru': 'روسيا', 'tm': 'تركمانستان', 'tr': 'تركيا', 'by': 'بيلاروس', //
  'mm': 'ميانمار', 'vn': 'فيتنام', 'pk': 'باكستان', 'eg': 'مصر', 'sa': 'السعودية', 'ae': 'الإمارات', //
  'uz': 'أوزبكستان', 'kz': 'كازاخستان', 'tj': 'طاجيكستان', 'az': 'أذربيجان', 'sy': 'سوريا', //
  'iq': 'العراق', 'af': 'أفغانستان', 'cu': 'كوبا', 've': 'فنزويلا', 'et': 'إثيوبيا', 'bd': 'بنغلاديش', //
  'qa': 'قطر', 'bh': 'البحرين', 'om': 'عُمان', 'kw': 'الكويت', 'jo': 'الأردن', 'dz': 'الجزائر', 'in': 'الهند',
};

/// The app's words in Arabic.
class SAr extends S {
  const SAr();

  String get _device => onDesktop ? 'الحاسوب' : 'الهاتف';

  @override
  String get home => 'الرئيسية';
  @override
  String get settings => 'الإعدادات';
  @override
  String get log => 'السجل';

  @override
  String state(EngineState s) => switch (s) {
    EngineState.idle => 'غير متصل',
    EngineState.connecting => 'جارٍ الاتصال',
    EngineState.connected => 'متصل',
    EngineState.reconnecting => 'جارٍ إعادة الاتصال',
    EngineState.disconnecting => 'جارٍ قطع الاتصال',
    EngineState.failed => 'تعذّر الاتصال',
  };
  @override
  String get connect => 'اتصل';
  @override
  String get disconnect => 'اقطع الاتصال';
  @override
  String get cancel => 'إلغاء';
  @override
  String get thisPhone => 'هذا $_device';
  @override
  String get internet => 'الإنترنت';
  @override
  String get sent => 'المُرسَل';
  @override
  String get received => 'المُستقبَل';
  @override
  String direct(String n) => 'وصول مباشر: $n';
  @override
  String blocked(String n) => 'مرفوض: $n';
  @override
  String get vpnDenied => 'يحتاج Novra إلى إذن لإعداد VPN على هذا الهاتف.';
  @override
  String get waitingTitle => 'في انتظار المحرّك';
  @override
  String get noEngine => 'يعمل محرّك Novra خدمةً على هذا الحاسوب، وهو لا يعمل الآن. بعد تثبيته يبدأ مع الحاسوب؛ لتشغيله الآن:';
  @override
  String get notAllowed =>
      'يخدم المحرّك مستخدمي المجموعة novra، وهذا المستخدم ليس منهم بعد. للانضمام إليها (دون الحاجة إلى تسجيل الدخول من جديد):';
  @override
  String get engineError => 'لم يُجب المحرّك كما ينبغي:';
  @override
  String get tryAgain => 'أعد المحاولة';
  @override
  String get noEngineHere => 'يعمل محرّك Novra خدمةً على هذا الحاسوب، ولم يُثبَّت بعد أو لا يعمل. يطلب تثبيته كلمة مرور الحاسوب مرة واحدة.';
  @override
  String get installEngine => 'تثبيت المحرّك';
  @override
  String get updateEngine => 'تحديث المحرّك';
  @override
  String get connectionMode => 'طريقة الاتصال';
  @override
  String get modeVpn => 'VPN';
  @override
  String get modeVpnBody => 'تمرّ كل برامج الحاسوب عبر النفق.';
  @override
  String get modeProxy => 'وكيل (Proxy)';
  @override
  String get engineBehind => 'جاء هذا التطبيق بمحرّك أحدث من المحرّك الذي يعمل على الحاسوب.';
  @override
  String get modeProxyBody => systemProxyHere
      ? 'تمرّ المتصفحات والبرامج التي تتبع إعدادات الوكيل في النظام عبر النفق؛ والباقي كما كان.'
      : 'تمرّ عبر النفق البرامج المضبوطة على الوكيل 127.0.0.1:1080 (SOCKS5).';
  @override
  String get engineGone => 'المحرّك لا يجيب؛ ستُعاد المحاولة بعد ثوانٍ.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
  @override
  String form(String form) => _forms[form] ?? form;
  @override
  String alsoTrying(int n) => n == 1 ? 'تُجرَّب طريقة أخرى إلى جانبها.' : 'تُجرَّب إلى جانبها طرق أخرى: $n.';
  @override
  String extraWays(int n, {required bool split}) => split
      ? 'محمول عبر ${n + 1} طرق معًا.'
      : n == 1
          ? 'يُبقى طريق آخر جاهزًا.'
          : 'تُبقى طرق أخرى جاهزة: $n.';
  @override
  String accountLeft(String left, String quota) => 'تبقّى $left من $quota';
  @override
  String accountUsed(String used) => 'استُخدم $used';
  @override
  String accountUntil(String date, int days) => days == 1 ? 'حتى $date، تبقّى يوم واحد' : 'حتى $date، الأيام المتبقية: $days';
  @override
  String get accountEnded => 'انتهت مدته';
  @override
  String refusal(String reason) => switch (reason) {
    'expired' => 'انتهت مدة هذا الاشتراك. اطلب من الشخص الذي أعطاك الرابط تجديده.',
    'used_up' => 'نفدت حصة هذا الاشتراك. اطلب من الشخص الذي أعطاك الرابط المزيد.',
    'disabled' => 'أُوقف هذا الاشتراك. راجع الشخص الذي أعطاك الرابط.',
    'too_many_devices' => 'عدد الأجهزة المتصلة بلغ ما يسمح به هذا الاشتراك. افصل أحدها، أو اطلب المزيد من الشخص الذي أعطاك الرابط.',
    'device_blocked' => 'حُظر هذا الجهاز لهذا الاشتراك. راجع الشخص الذي أعطاك الرابط.',
    _ => 'رفض الخادم هذا الاشتراك.',
  };
  @override
  String date(DateTime day) {
    const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  @override
  String get pasteLink => 'الصق رابطًا';
  @override
  String get linkHint => 'novra://… أو https://…';
  @override
  String get add => 'أضف';
  @override
  String get badLink => 'هذا ليس رابط novra:// يمكن قراءته.';
  @override
  String get warpTitle => 'أنشئ ملف WARP';
  @override
  String get warpBody =>
      'يُسجَّل جهاز جديد في Cloudflare WARP، ويُحفظ الملف الذي يستخدمه على هذا $_device. بالمتابعة توافق على شروط خدمة WARP من Cloudflare.';
  @override
  String get make => 'أنشئ';
  @override
  String get makingWarp => 'جارٍ التسجيل في Cloudflare…';
  @override
  String get copyLink => 'انسخ الرابط';
  @override
  String get linkCopied => 'نُسخ الرابط';
  @override
  String get linkIsSecret => 'يحمل الرابط مفاتيح هذا الملف. لا تشاركه إلا مع من ينبغي أن يستخدمه.';
  @override
  String get delete => 'احذف';
  @override
  String deleteQuestion(String name) => 'هل تحذف «$name»؟';
  @override
  String get used => 'قيد الاستخدام';
  @override
  String added(String name) => 'أُضيف «$name»';

  @override
  String get showQr => 'اعرض رمز QR';
  @override
  String get qrBody => 'امسحه بتطبيق Novra على هاتف آخر. يحمل مفاتيح هذا الملف: لا تعرضه إلا على من ينبغي أن يستخدمه.';
  @override
  String get qrTooLong => 'رابط هذا الملف أطول من أن يتسع له رمز QR واحد. انسخ الرابط بدلًا من ذلك.';
  @override
  String get close => 'أغلق';
  @override
  String get scanQr => 'امسح رمز QR';
  @override
  String get qrFromPicture => 'من صورة';
  @override
  String get scanPrompt => 'ضع رمز QR لملف Novra داخل الإطار';
  @override
  String get noCamera => 'لا يستطيع Novra استخدام الكاميرا. اسمح بذلك في إعدادات الهاتف، أو اقرأ رمز QR من صورة.';
  @override
  String get noQrInPicture => 'تعذّرت قراءة رمز QR في هذه الصورة.';
  @override
  String get noPictures => 'لا يوجد على هذا الهاتف تطبيق لاختيار صورة.';
  @override
  String get notANovraQr => 'لا يحمل رمز QR هذا رابط novra://.';

  @override
  String get findResolvers => 'ابحث عن محلّلات';
  @override
  String get findResolversBody =>
      'من هذه الشبكة، يجرّب Novra محلّلات هذا الملف ومحلّلات القوائم العامة، ويحتفظ بالتي تحمل نفقه. ما يجده يوضع أولًا في الملف.';
  @override
  String searchProgress(int done, int total, int found) => total == 0 ? 'جارٍ البدء…' : 'جُرّب $done من $total، وُجد $found.';
  @override
  String searchFound(int n) =>
      n == 1 ? 'وُجد محلّل واحد. سيكون الأول في الملف من الآن.' : 'المحلّلات التي وُجدت: $n. ستكون الأولى في الملف من الآن.';
  @override
  String get searchFailed => 'لم يوجد من هذه الشبكة محلّل يحمل النفق. قد يكون خادمه متوقفًا، أو نطاقه محجوبًا.';
  @override
  String get searchStopped => 'أُوقف البحث.';
  @override
  String get searchBusy => 'هناك بحث جارٍ بالفعل.';
  @override
  String get searchOwn => 'محلّلك الخاص: يُجرَّب أولًا';
  @override
  String get searchAddAndAgain => 'أضف وابحث من جديد';
  @override
  String get serviceLocal => 'الخاص بهذه الشبكة';
  @override
  String dnsService(String name) => 'الخدمة: $name';
  @override
  String dnsBanned(int minutes) =>
      'توقف عن الرد بينما يرد غيره، ويبدو أنه حظر الجهاز: لن نسأله لمدة ${number('$minutes')} دقيقة';
  @override
  String get stop => 'أوقف';
  @override
  String millis(int n) => '$n ملّي ثانية';

  @override
  String get apps => 'التطبيقات';
  @override
  String get appsTitle => 'التطبيقات التي تستخدم Novra';
  @override
  String appsMode(AppsMode mode) => switch (mode) {
    AppsMode.all => 'كل التطبيقات',
    AppsMode.only => 'التطبيقات المختارة فقط',
    AppsMode.except => 'كل التطبيقات عدا المختارة',
  };
  @override
  String appsSummary(AppsMode mode, int chosen) => switch (mode) {
    AppsMode.all => 'كل التطبيقات تمر عبر Novra.',
    AppsMode.only when chosen == 0 => 'لم يُختر أي تطبيق بعد، لذا تمر كل التطبيقات عبر Novra.',
    AppsMode.only => chosen == 1 ? 'تطبيق واحد فقط يمر عبر Novra.' : 'التطبيقات المختارة فقط ($chosen) تمر عبر Novra.',
    AppsMode.except => chosen == 1 ? 'كل التطبيقات عدا واحدًا تمر عبر Novra.' : 'كل التطبيقات عدا المختارة ($chosen) تمر عبر Novra.',
  };
  @override
  String get appsNoneChosen => 'إذا لم يُختر أي تطبيق، تمر كل التطبيقات عبر Novra.';
  @override
  String get searchApps => 'ابحث في التطبيقات';
  @override
  String get noApps => 'لم يوجد أي تطبيق.';
  @override
  String? appHint(String package) => switch (package) {
    'com.google.android.gms' => 'يجلب إشعارات كثير من التطبيقات',
    'com.android.vending' => 'ينزّل التطبيقات ويحدّثها',
    'com.android.providers.downloads' => 'ينزّل ما تسلّمه التطبيقات إلى أندرويد',
    _ => null,
  };

  @override
  String get orderOfWays => 'الطرق';
  @override
  String get orderBody =>
      'اضغط على طريقة لتفعيلها أو تعطيلها، واسحبها من نقاطها لتغيير الترتيب. يجرّب Novra الطرق المفعّلة بهذا الترتيب، والطريقة التي اتصلت على شبكة ما تُجرَّب أولًا هناك.';
  @override
  String get wayOn => 'تُجرَّب';
  @override
  String get oneWayOn => 'يجب أن تبقى طريقة واحدة مفعّلة على الأقل.';
  @override
  String get moveUp => 'انقل للأعلى';
  @override
  String get moveDown => 'انقل للأسفل';
  @override
  String get dragToOrder => 'اسحب لتغيير الترتيب';
  @override
  String get save => 'احفظ';

  @override
  String get warpQrNote => 'هذا جهاز WARP واحد: لا يستطيع هاتفان استخدامه في الوقت نفسه. لهاتف آخر، أنشئ ملف WARP جديدًا وشاركه.';
  @override
  String get searchZoneNote => 'كل محلّل يُجرَّب يرى نطاق النفق.';

  @override
  String get speedTest => 'اختبار السرعة';
  @override
  String get fasterWay => 'طريق أسرع';
  @override
  String get start => 'ابدأ';
  @override
  String get again => 'مرة أخرى';
  @override
  String get failed => 'لم ينجح';
  @override
  String get speedTitle => 'السرعة عبر النفق';
  @override
  String get speedBody =>
      'يقيس مدة طلب صغير، ثم ينزّل لمدة تصل إلى 8 ثوانٍ ويرفع لمدة تصل إلى 6 ثوانٍ عبر النفق إلى اختبار السرعة من Cloudflare. يستهلك حتى 90 ميغابايت من البيانات.';
  @override
  String get speedWorking => 'جارٍ القياس… نحو 20 ثانية.';
  @override
  String get download => 'التنزيل';
  @override
  String get upload => 'الرفع';
  @override
  String get latency => 'زمن الاستجابة';
  @override
  String mbit(int bps) => '${megabits(bps)} ميغابت/ث';
  @override
  String speedMoved(String bytes, String colo) =>
      colo.isEmpty ? 'استُهلك $bytes من البيانات.' : 'استُهلك $bytes من البيانات. مركز بيانات Cloudflare: $colo.';
  @override
  String get fasterTitle => 'طريق أسرع إلى WARP';
  @override
  String get fasterBody =>
      'يقيس Novra مدى سرعة استجابة WARP عبر الطريق الحالي وعبر عناوينه الأخرى، وينتقل إلى طريق يستجيب أسرع بوضوح. يبدأ عندها من جديد كل ما كان مفتوحًا عبر النفق. حتى نصف دقيقة.';
  @override
  String get fasterWorking => 'جارٍ القياس… حتى نصف دقيقة.';
  @override
  String fasterMoved(int fromMs, int toMs) => fromMs == 0
      ? 'انتقل إلى طريق يستجيب عبره WARP خلال ${millis(toMs)}.'
      : 'انتقل إلى طريق أسرع: يستجيب WARP خلال ${millis(toMs)} بدلًا من ${millis(fromMs)}.';
  @override
  String fasterNotUsed(int ms) => 'استجاب طريق أسرع (${millis(ms)})، لكن تعذّر الاتصال عبره. يبقى الطريق الحالي.';
  @override
  String fasterNone(int tried) => 'لم يستجب أي من الطرق الأخرى ($tried). يبقى الطريق الحالي.';
  @override
  String fasterStayed(int ms, int tried, int answered) =>
      'الطريق الحالي هو الأسرع: يستجيب WARP خلال ${millis(ms)}. من الطرق الأخرى ($tried) استجاب $answered، ولم يكن أي منها أسرع بوضوح.';
  @override
  String get compareAgain => 'أعد اختبار السرعة للمقارنة.';

  @override
  String get off => 'معطّل';
  @override
  String get otherCountry => 'بلد آخر';
  @override
  String get countryCodeHint => 'رمزه المكوّن من حرفين، مثل de';
  @override
  String get noSuchCountry => 'لا توجد قائمة لهذا الرمز.';
  @override
  String countryName(String code) => _countries[code] ?? code.toUpperCase();
  @override
  String get xrayHint => '{"routing": {"rules": [ … ]}}';
  @override
  String xrayOutbound(String tag) => 'ما يذهب إلى «$tag»';
  @override
  String get connectedProfile => 'الملف المتصل';
  @override
  String get importNow => 'استورد';
  @override
  String rulesImported(int n) => n == 1 ? 'استُوردت قاعدة واحدة.' : 'القواعد المستوردة: $n.';
  @override
  String get differently => 'ما يفعله Novra بشكل مختلف:';
  @override
  String get notXray => 'هذه ليست إعدادات Xray يمكن قراءتها.';
  @override
  String get nextConnection => 'يسري في الاتصال التالي.';
  @override
  String get language => 'اللغة';
  @override
  String get systemLanguage => onDesktop ? 'لغة النظام' : 'لغة الهاتف';
  @override
  String get about => 'حول';
  @override
  String get aboutBody => 'Novra برنامج حر بموجب رخصة جنو أفيرو العمومية العامة، الإصدار 3 أو أحدث. لا يرسل أي شيء عنك إلى أي مكان.';
  @override
  String get version => 'الإصدار';
  @override
  String get engine => 'المحرّك';
  @override
  String get checkUpdate => 'التحقق من التحديث';
  @override
  String get details => 'التفاصيل';
  @override
  String get upToDate => 'هذا أحدث إصدار.';
  @override
  String newVersion(String version) => 'صدر الإصدار $version.';
  @override
  String get getUpdate => 'تنزيل';
  @override
  String get updateFromSubscription => 'التحديث من الاشتراك';
  @override
  String get subscriptionChanged => 'تم التحديث: تُستخدم الطرق الجديدة عند الاتصال التالي.';
  @override
  String get subscriptionSame => 'محدَّث بالفعل.';
  @override
  String get experimental => 'تجريبي';
  @override
  String get masqueConnections => 'عدة اتصالات لـ WARP عبر HTTP/2';
  @override
  String get masqueConnectionsBody =>
      'يوزّع نفق WARP عبر MASQUE (HTTP/2) على هذا العدد من اتصالات TCP، وقد يفيد ذلك على شبكة تبطّئ كل اتصال. قد تُبقي Cloudflare اتصالًا واحدًا فقط؛ عندها يبقى على واحد. يسري في الاتصال التالي.';
  @override
  String get sendReports => 'إرسال تقارير الاتصال';
  @override
  String get sendReportsBody =>
      'يعرف الخادم أيّ طرقه نجحت على شبكة جوالك، ولا يعرف أبدًا عنوانك أو ما تفتحه.';
  @override
  String get waysHeading => 'الطرق إلى خادم Novra';
  @override
  String get waysBody => 'كيف يُحمل الاتصال بخادم Novra حين تكون له عدة طرق دخول (TLS وQUIC وreality…). يسري في الاتصال التالي.';
  @override
  String get waysOne => 'واحد';
  @override
  String get waysStandby => 'احتياطي';
  @override
  String get waysSplit => 'توزيع';
  @override
  String get waysOneBody => 'طريق واحد في كل مرة. إن توقف يُبحث عن غيره، وهذا يستغرق بضع ثوانٍ.';
  @override
  String get waysStandbyBody => 'يُبقى طريق آخر جاهزًا ويحلّ محلّ الطريق المستخدم فورًا إن توقف. يستهلك بيانات وبطارية أكثر قليلًا.';
  @override
  String get waysSplitBody => 'تمر الحركة عبر عدة طرق معًا: أسرع على بعض الشبكات، ولا يتوقف شيء حين يتوقف طريق. يستهلك بطارية أكثر.';
  @override
  String get waysMost => 'كم طريقًا معًا';
  @override
  String get lanesTitle => "الاتصالات المتزامنة بالخادم";
  @override
  String get lanesBody => "يحمل كلٌّ منها جزءًا مما تفتحه تطبيقاتك، ويذهب كل اتصال جديد إلى أقلها انشغالًا، فلا تنتظر صفحةٌ خلف تنزيل. اتصالات أكثر تعني استهلاكًا أكبر قليلًا للبطارية.";
  @override
  String get renewTitle => "تجديد الاتصالات";
  @override
  String get renewBody => "يُستبدل كل اتصال باتصال جديد كل نصف ساعة تقريبًا، أو بعد نحو غيغابايت، دون انقطاع: فالاتصال الذي يدوم ساعات أسهل على الرقيب أن يميّزه. يتطلب NovraServer 0.33 أو أحدث.";
  @override
  String get learnTitle => "تعلّم حدّ كل شبكة";
  @override
  String get learnBody => "بعض الشبكات تقطع كل اتصال بصمت بعد قدر من البيانات أو بعد ثوانٍ. يتعلّم التطبيق هذا الحدّ لكل شبكة، ومن ثمّ يُستبدل كل اتصال باتصال جديد قبل بلوغه، دون انقطاع. وحيث لا يُقطع شيء لا يتغيّر شيء.";
  @override
  String get firstsTitle => "أول حزم طرق UDP";
  @override
  String get firstsBody => "مرشّحات بعض الشبكات تعرف تدفّق UDP من حزمه الأولى، وما يمرّ يختلف من مشغّل إلى آخر. ما تكتبه هنا يسبق حزم طرق QUIC وXHTTP عبر HTTP/\u20603، على كل شبكة، ومكان ما يعطيه الخادم. وحيث لم يُكتب شيء، لا هنا ولا على الخادم، لا وجود لهذه الطرق.";
  @override
  String get firstsFromServer => "كما يعطيه الخادم";
  @override
  String get firstsTurns => "حتى أربع بدايات. تُعطى كل واحدة ثانيتين ثم يأتي دور التي بعدها؛ والتي أُجيبت تذهب أولًا في المرة التالية.";
  @override
  String firstsPackets(int n) => n == 1 ? 'حزمة واحدة' : n == 2 ? 'حزمتان' : '${number('$n')} حزم';
  @override
  String firstsOne(String n) => "بداية $n";
  @override
  String get firstsName => "الاسم";
  @override
  String get firstsNameBody => "به تقول التقارير أيّها أُجيبت.";
  @override
  String firstsPacket(String n) => "الحزمة $n";
  @override
  String get firstsAddPacket => "إضافة حزمة";
  @override
  String firstsDropPacket(String n) => "حذف الحزمة $n";
  @override
  String get firstsAdd => "إضافة بداية أخرى";
  @override
  String get firstsLanguage => "كيف تُكتب الحزمة";
  @override
  String get firstsLanguageBody => "كما يكتبها Xray (‏noise من نوع exp) وAmneziaWG (‏من I1 إلى I5): نصوصهما تعمل كما هي. من حزمة إلى ثلاث، كل منها 1250 بايت على الأكثر، وتُصنع من جديد في كل مرة.";
  @override
  List<(String, String)> get firstsParts => const [
        ('<b 0d0a>', "هذه البايتات بالستّ عشري، مع 0x قبلها أو بدونها"),
        ('<r\u00a024>, <r\u00a010-20>', "هذا العدد من البايتات العشوائية"),
        ('<rc 5>', "أحرف عشوائية، a-z وA-Z"),
        ('<rd 5>', "أرقام عشوائية"),
        ('<t>', "الوقت، في 4 بايتات"),
        ('<c>', "عدّاد، في 4 بايتات"),
        ('<n>', "8 بايتات عشوائية"),
      ];
  @override
  String firstsAt(String n, String what) => "المحرف $n: $what";
  @override
  String firstsWrongWhat(String what, String found) => switch (what) {
        'outside' => "«$found» خارج < و>",
        'open' => "لا > بعد «$found»",
        'part' => "لا جزء اسمه «$found»؛ هناك b وr وrc وrd وt وc وn",
        'hex' => "«$found» ليست أزواج أرقام ستّ عشرية",
        'count' => "«$found» ليس عددًا ولا عددين مثل 5-10",
        'more' => "«$found» زائد هنا: t وc وn لا تأخذ شيئًا",
        'empty' => "الحزمة فارغة",
        'long' => "قد تبلغ $found بايت؛ والحزمة 1250 على الأكثر",
        'name' => "«$found» لا يصلح اسمًا: حتى 24 حرفًا ورقمًا ومسافة و. و_ و-",
        'twice' => "هناك اثنتان باسم «$found»",
        'packets' => "للبداية من حزمة إلى ثلاث",
        'many' => "أربع على الأكثر لكل شبكة",
        _ => what,
      };
  @override
  String get checkWaysTitle => "جرّب الطرق الأخرى من حين لآخر";
  @override
  String get checkWaysBody => "أثناء الاتصال، يجرّب التطبيق كل ٢٠ إلى ٣٠ دقيقة طريقًا أو اثنين من طرقه الأخرى للحظة (بضعة كيلوبايتات)، ليعرف أيها يعمل هنا إذا انقطع الطريق المستخدم. لا يفعل ذلك أثناء تشغيل توفير البطارية أو توفير البيانات.";
  @override
  String get phoneBrowserTitle => "WebRTC عبر متصفح الهاتف";
  @override
  String get phoneBrowserBody => "تفتح طرق WebRTC قنواتها بمتصفح الهاتف نفسه (WebView): فتكون كل حزمة منها من المتصفح، لا تقليدًا له. وعند الإيقاف يفتحها التطبيق بنفسه.";

  @override
  String get dnsHeading => 'نفق DNS';
  @override
  String get dnsTitle => 'المحلّلات ونوع السجلّ';
  @override
  String dnsSummary(int yours, bool replace, String record) {
    final whose = switch ((yours, replace)) {
      (0, _) => 'محلّلات الملفات نفسها',
      (_, true) => 'محلّلاتك ($yours)، بدل محلّلات الملفات',
      _ => 'محلّلاتك ($yours)، إلى جانب محلّلات الملفات',
    };
    return '$whose · ${dnsRecordName(record)}';
  }
  @override
  String get dnsAuto => 'تلقائي';
  @override
  String get dnsBody =>
      'لكل ملف يعمل عبر DNS. ينقل المحلّل استعلامات النفق إلى خادمه؛ وكلّما أجاب عدد أكبر منها كان النفق أسرع وأثبت.';
  @override
  String get dnsYours => 'محلّلاتك';
  @override
  String get dnsNoneYet => 'لا شيء: تُستعمل محلّلات كل ملف.';
  @override
  String get dnsAdd => 'أضف محلّلات';
  @override
  String get dnsAddHint => '8.8.8.8 أو tls://1.1.1.1 أو https://dns.google/dns-query؛ وعدّة منها تفصل بينها مسافات';
  @override
  String get dnsModeAdd => 'إلى جانب محلّلات الملف';
  @override
  String get dnsModeReplace => 'بدلًا منها';
  @override
  String get dnsModeAddBody => 'تُسأل محلّلاتك أولًا، ومحلّلات كل ملف أيضًا.';
  @override
  String get dnsModeReplaceBody => 'تُسأل محلّلاتك وحدها، وما يجده البحث.';
  @override
  String get dnsRecord => 'نوع السجلّ';
  @override
  String dnsRecordBody(String record) => switch (record) {
        'txt' => 'أوسعها، وهو النوع الذي يُحجب أولًا.',
        'aaaa' => 'نصف سعة TXT. يمرّ حيث يُحجب TXT.',
        'a' => 'خُمس سعة TXT. يمرّ حيث لا تمرّ إلا العناوين. ويحتاج خادمًا محدّثًا.',
        _ => 'يُسأل كل محلّل بأوسع نوع يمرّره: TXT ثم AAAA ثم A. وما ينجح يُحفظ لكل شبكة.',
      };
  @override
  String get dnsLeftOut => 'مستبعَدة';
  @override
  String get dnsLetBackIn => 'استعمله من جديد';
  @override
  String get dnsAtOnce => 'ما يُضاف من المحلّلات أو يُستبعد يسري فورًا؛ والباقي من الاتصال التالي.';
  @override
  String get dnsHealth => 'حال المحلّلات';
  @override
  String get dnsHealthNone => 'اتّصل بملف يعمل عبر DNS لترى حال كل محلّل.';
  @override
  String dnsLine(String record, int rttMs, int lossPct, int sharePct) => [
        if (record.isNotEmpty) '${dnsRecordName(record)}\u200F',
        if (rttMs > 0) millis(rttMs) else 'لم يُجب بعد',
        '${percent(lossPct)} بلا جواب',
        '${percent(sharePct)} من الاستعلامات',
      ].join(' · ');
  @override
  String get dnsResting => 'لا يُجيب؛ مستبعَد لبعض الوقت';
  @override
  String get dnsItself => 'الخادم نفسه';
  @override
  String dnsItselfLine(String over, int rttMs, int sharePct) => [
        if (over.isNotEmpty) '${over.toUpperCase()}\u200F',
        if (rttMs > 0) millis(rttMs),
        '${percent(sharePct)} من الاستعلامات',
      ].join(' · ');
  @override
  String get dnsItselfSilent => 'لا يُجيب على هذه الشبكة؛ يُسأل من جديد بين حين وآخر';
  @override
  String get dnsLastOne => 'يجب أن يبقى محلّل واحد على الأقل قيد الاستعمال.';
  @override
  String percent(int n) => '${number('$n')}٪';

  @override
  String get emptyLog => 'لا شيء بعد. ما يفعله المحرّك أثناء الاتصال يظهر هنا.';
  @override
  String get copyAll => 'انسخ الكل';
  @override
  String get logCopied => 'نُسخ السجل';
  @override
  String get saveLog => 'حفظ في ملف';
  @override
  String get logSaved => 'حُفظ السجل';
  @override
  String get clearLog => "مسح السجل";
  @override
  String get logCleared => "مُسح السجل";

  @override
  String get somethingWrong => 'لم ينجح ذلك';

  @override
  String byteUnit(String unit) => switch (unit) {
    'B' => 'بايت',
    'KB' => 'كيلوبايت',
    'MB' => 'ميغابايت',
    'GB' => 'غيغابايت',
    _ => 'تيرابايت',
  };
  @override
  String get servers => 'الخوادم';
  @override
  String viaWay(String way) => 'عبر $way';
  @override
  String get failedHere => 'لم يُجب أيٌّ من طرق هذا الخادم على هذه الشبكة.';
  @override
  String get detailsAndSpeed => 'التفاصيل وقياس السرعة';
  @override
  String get chooseServer => 'اختر خادمًا';
  @override
  String get manageServers => 'إدارة الخوادم';
  @override
  String get serversHint => 'انقر على خادم لتتصل به. للقائمة، أبقِ إصبعك على الخادم أو على الاشتراك.';
  @override
  String waysCount(int n) => n == 1 ? 'طريق واحد' : n == 2 ? 'طريقان' : n <= 10 ? '$n طرق' : '$n طريقًا';
  @override
  String get addServer => 'أضف خادمًا';
  @override
  String leftShort(String amount) => 'متبقٍّ: $amount';
  @override
  String get connection => 'الاتصال';
  @override
  String get more => 'المزيد';
  @override
  String get advanced => 'متقدّم';
  @override
  String get advancedSummary => 'المحلّلات ونوع السجل، تجريبي';
  @override
  String get routingSummary => 'ما يمر عبر النفق وما يذهب مباشرة';
  @override
  String rulesCount(int n) => n == 1 ? 'قاعدة واحدة' : n == 2 ? 'قاعدتان' : n <= 10 ? '$n قواعد' : '$n قاعدة';
  @override
  String get aboutAndUpdate => 'حول التطبيق والتحديثات';
  @override
  String get simple => 'بسيط';
  @override
  String get advancedJson => 'متقدّم (JSON)';
  @override
  String get rulesHeading => 'القواعد';
  @override
  String get rulesOrder => 'بالترتيب: أول قاعدة تنطبق هي التي تقرّر.';
  @override
  String get everythingElse => 'كل ما عدا ذلك';
  @override
  String get addRule => 'أضف قاعدة';
  @override
  String get newRule => 'قاعدة جديدة';
  @override
  String get editRule => 'تعديل القاعدة';
  @override
  String get whatQuestion => 'ماذا؟';
  @override
  String get whatHappens => 'ماذا يحدث؟';
  @override
  String kindName(RuleKind kind) => switch (kind) { RuleKind.site => 'موقع أو نطاق', RuleKind.country => 'بلد', RuleKind.list => 'قائمة جاهزة', RuleKind.ip => 'عنوان IP', RuleKind.home => 'شبكة المنزل', RuleKind.torrent => 'تورنت', RuleKind.advanced => 'قاعدة متقدّمة' };
  @override
  String get homeDetail => 'الطابعة والمودم وأجهزة Wi-Fi';
  @override
  String countrySites(String country) => 'مواقع $country';
  @override
  String get countryDetail => 'مواقع هذا البلد وعناوينه';
  @override
  String get siteDetail => 'ونطاقاته الفرعية';
  @override
  String andMore(int n) => 'ومواقع أخرى: $n';
  @override
  String get listDetail => 'قائمة جاهزة';
  @override
  String get listAds => 'الإعلانات';
  @override
  String get listAdult => 'مواقع البالغين';
  @override
  String get ipDetail => 'عناوين';
  @override
  String get torrentDetail => 'تطبيقات التورنت';
  @override
  String get advancedDetail => 'يُعدَّل في الوضع المتقدّم';
  @override
  String get sitesLabel => 'المواقع';
  @override
  String get sitesHelp => 'تُحسب النطاقات الفرعية أيضًا. افصل بين المواقع بمسافة.';
  @override
  String get ipsLabel => 'العناوين';
  @override
  String get ipsHelp => 'مثل 1.2.3.4 أو 10.0.0.0/8، وافصل بينها بمسافة.';
  @override
  String get torrentHelp => 'يُعرف التورنت من البايتات الأولى لكل اتصال.';
  @override
  String get homeHelp => 'الشبكة المحلية: المودم والطابعات وأجهزة المنزل أو العمل.';
  @override
  String get countryLabel => 'البلد';
  @override
  String actionName(RuleAction action, {String server = ''}) => switch (action) { RuleAction.tunnel => 'عبر النفق', RuleAction.direct => 'مباشرة', RuleAction.block => 'محظور', RuleAction.server => server.isEmpty ? 'عبر خادم آخر' : 'عبر $server' };
  @override
  String actionBody(RuleAction action) => switch (action) { RuleAction.tunnel => 'عبر الخادم المتصل', RuleAction.direct => onDesktop ? 'بلا نفق، عبر إنترنت الحاسوب نفسه' : 'بلا نفق، عبر إنترنت الهاتف نفسه', RuleAction.block => 'لا يُفتح أبدًا', RuleAction.server => 'يتصل به تلقائيًا عند الحاجة' };
  @override
  String get badSites => 'اكتب اسم موقع صحيحًا، مثل example.com.';
  @override
  String get badAddresses => 'اكتب عنوانًا أو نطاق عناوين صحيحًا، مثل 1.2.3.0/24.';
  @override
  String get chooseOne => 'اختر واحدًا.';
  @override
  String get noOtherServer => 'لا يوجد خادم آخر؛ أضف واحدًا أولًا.';
  @override
  String get tryLabel => 'من أين يمر هذا الموقع؟';
  @override
  String get tryIt => 'جرّب';
  @override
  String byRule(int n, String title) => 'بالقاعدة $n ($title)';
  @override
  String get byOtherwise => 'بـ«كل ما عدا ذلك»';
  @override
  String decided(String action, String by) => '$action، $by';
  @override
  String get routingHelpTitle => 'كيف تعمل القواعد؟';
  @override
  String get routingHelpBody => 'في كل مرة يفتح فيها تطبيق موقعًا، تُقرأ القواعد من الأعلى، وأول قاعدة تنطبق هي التي تقرّر: عبر النفق، أو مباشرة، أو الحظر، أو عبر خادم آخر. وإن لم تنطبق أي قاعدة، يقرّر «كل ما عدا ذلك».\n\nغيّر الترتيب بسحب المقبض بجانب القاعدة. انقر على قاعدة لتعديلها أو حذفها.\n\nلمعرفة من أين يمر موقع ما، اكتبه تحت «من أين يمر هذا الموقع؟».';
  @override
  String get jsonNote => 'القواعد نفسها في الوضع البسيط، بصيغة JSON. أي تغيير هنا يظهر هناك أيضًا.';
  @override
  String jsonOk(int n) => n == 1 ? 'صحيح: قاعدة واحدة' : 'صحيح، القواعد: $n';
  @override
  String jsonBad(String why) => 'غير صحيح: $why';
  @override
  String get notRouting => 'يجب أن يكون كائن JSON، مثل { "rules": [ … ] }.';
  @override
  String get formatHelp => 'دليل الصيغة';
  @override
  String get formatHelpBody => 'كل قاعدة كائن فيه واحد أو أكثر مما يلي، مع "action" (tunnel أو direct أو block) أو "outbound" (معرّف خادم آخر):\n\n"domain_suffix": مواقع ونطاقاتها الفرعية\n"domain": أسماء، مع full: أو domain: أو keyword: أو regexp: أو geosite:\n"ip": عناوين أو نطاقات أو geoip:\n"list": قوائم، مثل "ir" أو "private"\n"port" و"network" و"protocol"\n\n"default" يحدّد ما يحدث لكل ما عدا ذلك.';
  @override
  String importedToSave(int n) => 'القواعد المستوردة: $n. احفظ للإبقاء عليها.';
  @override
  String get discardQuestion => 'الخروج دون حفظ التغييرات؟';
  @override
  String get discard => 'تجاهل';
  @override
  String get saved => 'حُفظ';
  @override
  String get routing => 'التوجيه';
  @override
  String get noProfilesTitle => 'لا يوجد خادم بعد';
  @override
  String get noProfilesBody => 'الخادم طريق للوصول إلى الإنترنت. أضف رابط novra:// أو رمز QR الذي أُعطيته، أو أنشئ WARP مجانيًا.';
  @override
  String get makeWarp => 'أنشئ WARP مجانيًا';
  @override
  String get importXray => 'استيراد من v2rayNG أو Xray';
  @override
  String get importXrayBody => 'الصق إعدادات Xray أو v2rayNG، كاملة أو قسم التوجيه منها. تحلّ قواعدها محلّ هذه في المحرّر، ولا يتغيّر شيء حتى تحفظ.';
  @override
  String get noProfile => 'لا يوجد خادم بعد';
  @override
  String get listSeparator => '، ';

  @override
  String get localProfiles => 'المضافة هنا';
  @override
  String serversCount(int n) => n == 1 ? 'خادم واحد' : n == 2 ? 'خادمان' : n <= 10 ? '$n خوادم' : '$n خادمًا';
  @override
  String updatedAgo(Duration d) => d.inMinutes < 1 ? 'حُدِّث للتو' : d.inMinutes < 60 ? 'حُدِّث قبل ${d.inMinutes} ${d.inMinutes >= 3 && d.inMinutes <= 10 ? 'دقائق' : 'دقيقة'}' : d.inHours < 48 ? 'حُدِّث قبل ${d.inHours} ${d.inHours >= 3 && d.inHours <= 10 ? 'ساعات' : 'ساعة'}' : 'حُدِّث قبل ${d.inDays} ${d.inDays <= 10 ? 'أيام' : 'يومًا'}';
  @override
  String get pingAll => 'قياس زمن كل الخوادم';
  @override
  String get ping => 'قياس الزمن';
  @override
  String milliseconds(int ms) => '$ms ms';
  @override
  String get pingTimeout => 'لا ردّ';

  @override
  String get pingChoked => 'يُخنق';
  @override
  String get pingInUse => 'قيد الاستخدام';
  @override
  String get pingNoWay => 'لا طريق مفعّل';
  @override
  String get pingFailed => 'فشل';
  @override
  String get pingSameKind => 'النوع نفسه';
  @override
  String get sortBy => 'الترتيب حسب';
  @override
  String get sortAdded => 'حسب الإضافة';
  @override
  String get sortName => 'الاسم';
  @override
  String get sortPing => 'زمن الاستجابة';
  @override
  String get updateSubscriptions => 'تحديث كل الاشتراكات';
  @override
  String get deleteTimedOut => 'حذف الخوادم التي لا تردّ';
  @override
  String deleteTimedOutQuestion(int n) => 'لم يردّ ${serversCount(n)} في الوقت. هل تحذفها؟';
  @override
  String get editSubscription => 'إعدادات الاشتراك';
  @override
  String get subscriptionName => 'الاسم';
  @override
  String get subscriptionNameHelp => 'اختياري: إن بقي فارغًا، فالاسم الذي يعطيه المزوّد أو عنوانه.';
  @override
  String get subscriptionAddress => 'العنوان (URL)';
  @override
  String get autoUpdate => 'التحديث التلقائي';
  @override
  String get autoUpdateOff => 'معطّل';
  @override
  String get autoUpdateFromPanel => 'كما يقول المزوّد';
  @override
  String autoUpdateFromPanelEvery(String every) => 'كما يقول المزوّد ($every)';
  @override
  String everyHours(int n) => n == 1 ? 'كل ساعة' : n == 2 ? 'كل ساعتين' : n <= 10 ? 'كل $n ساعات' : 'كل $n ساعة';
  @override
  String get updateNow => 'حدّث الآن';
  @override
  String get deleteSubscription => 'حذف الاشتراك';
  @override
  String deleteSubscriptionQuestion(String name, int n) => 'حذف $name مع ${serversCount(n)}؟';
  @override
  String get subscriptionGone => 'لم يعد هذا الاشتراك موجودًا.';
  @override
  String get badPage => 'هذا ليس عنوانًا: يبدأ بـ https://';
  @override
  String connectedOver(String way) => 'متصل عبر $way';
  @override
  String get exitAddress => 'من أين تخرج';
  @override
  String get askingAddress => 'جارٍ السؤال عن مكان الخروج…';
  @override
  String get addressUnknown => 'تعذّر السؤال عن مكان الخروج.';
  @override
  String get addressNetwork => 'الشبكة';
  @override
  String get addressCountry => 'البلد';
  @override
  String get addressPlace => 'المدينة';
  @override
  String get addressCoordinates => 'خط العرض، خط الطول';
  @override
  String get geoFiles => 'القوائم الجغرافية';
  @override
  String get geoFilesSummary => 'مواقع كل بلد وعناوينه، للقواعد';
  @override
  String get geoFilesBody => 'تعرف القواعد مواقع البلد وعناوينه، وقوائم مثل الإعلانات، من هذين الملفين. يأتي Novra بهما؛ وإن نُزّلا من جديد كانا أحدث.';
  @override
  String get geoSites => 'المواقع (geosite)';
  @override
  String get geoAddresses => 'العناوين (geoip)';
  @override
  String get geoBuiltIn => 'مدمج';
  @override
  String geoDownloaded(String date) => 'نُزّل $date';
  @override
  String geoLists(int n) => n >= 3 && n <= 10 ? '$n قوائم' : '$n قائمة';
  @override
  String get geoUpdateBoth => 'تنزيل الاثنين من جديد';
  @override
  String get geoNext => 'عبر النفق أثناء الاتصال، ومباشرة في غير ذلك. تقرؤها القواعد من الاتصال التالي.';
  @override
  String get tunnelDns => 'DNS';
  @override
  String get tunnelDnsBody => 'حيث تُسأل الأسماء التي تطلبها التطبيقات، عبر النفق: بـ HTTPS (DoH) أو TLS (DoT)، فلا يقرؤها أحد في الطريق.';
  @override
  String get dnsOwn => 'خوادمك الخاصة';
  @override
  String get dnsOwnHint => 'https://1.1.1.1/dns-query';
  @override
  String get dnsOwnHelp => 'واحد في كل سطر، تُسأل بالترتيب: https://… (DoH) أو tls://… (DoT) أو tcp://… أو udp://… (DoU، وعبر TCP إن لم يحمل الطريق UDP)';
  @override
  String get byDefault => 'الافتراضي';
  @override
  String get ipVersion => 'إصدار IP';
  @override
  String get ipv4And6 => 'IPv4 وIPv6';
  @override
  String get ipv4Only => 'IPv4 فقط';
  @override
  String get ipv4OnlyBody => 'للخوادم التي بلا IPv6، والتطبيقات التي لا تعمل معه جيدًا. يُحجز IPv6 داخل النفق فلا يلتفّ حوله.';
  @override
  String get keepTunnel => 'إبقاء النفق عند التبديل';
  @override
  String get keepTunnelBody => 'ريثما يتصل خادم آخر، لا يخرج شيء من خارج النفق.';
  @override
  String get alwaysOn => 'VPN دائم التشغيل';
  @override
  String get alwaysOnBody => 'إعدادات VPN في الهاتف، لإبقاء Novra يعمل دائمًا وحظر ما يمرّ دونه';
  @override
  String get pingSettings => 'قياس الزمن';
  @override
  String secondsShort(int n) => '$n ث';
  @override
  String get pingBody => 'يطلب القياس صفحة صغيرة عبر كل خادم، كما يفعل الاتصال، ويقول كم استغرق الردّ.';
  @override
  String get pingWait => 'الانتظار بحد أقصى';
  @override
  String get pingTogether => 'خوادم في آن واحد';
  @override
  String get pingPage => 'الصفحة المطلوبة';
  @override
  String get pingPageHelp => 'فارغ: صفحة صُنعت لهذا ولا تردّ بشيء.';
  @override
  String get subscriptionsSettings => 'الاشتراكات';
  @override
  String get subscriptionsSettingsSummary => 'تحديثها، وكيف يسمّي التطبيق نفسه';
  @override
  String get updateOnOpen => 'التحديث عند فتح التطبيق';
  @override
  String get updateOnOpenBody => 'يُجلب كل اشتراك من جديد في كل مرة يُفتح فيها Novra، إلى جانب مدته الخاصة.';
  @override
  String get userAgent => 'الاسم الذي يعطيه التطبيق (User-Agent)';
  @override
  String get userAgentBody => 'يعطي بعض المزوّدين ما يعطونه بحسب التطبيق الذي يسأل. لوحة Novra نفسها لا تحتاج اسمًا آخر.';
  @override
  String get userAgentOwn => 'اسم آخر';
  @override
  String get share => 'المشاركة على هذه الشبكة';
  @override
  String get shareBody => 'يمكن للأجهزة الأخرى على شبكة Wi-Fi هذه، أو على نقطة اتصال هذا الهاتف، المرور عبر النفق بهذه الوكلاء، بالاسم وكلمة المرور أدناه.';
  @override
  String get shareWhere => 'اضبط على الجهاز الآخر';
  @override
  String get shareNoNetwork => 'هذا الهاتف ليس على أي Wi-Fi ولا يشغّل نقطة اتصال.';
  @override
  String get shareNext => 'يُطبَّق في الاتصال التالي.';
  @override
  String get newPassword => 'إنشاء كلمة مرور جديدة';
  @override
  String get userName => 'اسم المستخدم';
  @override
  String get password => 'كلمة المرور';
  @override
  String get copied => 'نُسخ';
  @override
  String get on => 'مفعّل';
  @override
  String get backup => 'النسخ الاحتياطي';
  @override
  String get backupSummary => 'الخوادم والإعدادات، في ملف';
  @override
  String get backupBody => 'تضمّ النسخة الاحتياطية كل خادم، والاشتراكات التي جاء منها، والإعدادات: للحفظ أو للنقل إلى هاتف آخر.';
  @override
  String get exportBackup => 'حفظ نسخة احتياطية';
  @override
  String get importBackup => 'استعادة نسخة احتياطية';
  @override
  String get backupBeside => 'إلى جانب الخوادم هنا';
  @override
  String get backupInPlace => 'بدلًا من الخوادم هنا';
  @override
  String get backupSaved => 'حُفظت النسخة الاحتياطية.';
  @override
  String backupTaken(int n) => 'استُعيدت: ${serversCount(n)}.';
  @override
  String get backupSecret => 'تحمل النسخة الاحتياطية مفاتيح الخوادم كما تحملها روابطها: احتفظ بها لنفسك.';
  @override
  String get savedInDownloads => 'في مجلد التنزيلات';
  @override
  String get noFiles => 'لا توجد طريقة لاختيار ملف هنا.';
  @override
  String get reset => 'إعادة الضبط';
  @override
  String get resetBody => 'أعِد كل واحد كما كان أولًا، كلًّا على حدة.';
  @override
  String get resetServers => 'حذف كل الخوادم';
  @override
  String get resetServersBody => 'والاشتراكات؛ يبقى الخادم المستخدم';
  @override
  String get resetServersQuestion => 'حذف كل الخوادم والاشتراكات؟';
  @override
  String get resetRouting => 'قواعد التوجيه';
  @override
  String get resetRoutingBody => 'كما في تثبيت جديد';
  @override
  String get resetRoutingQuestion => 'إعادة قواعد التوجيه كما كانت أولًا؟';
  @override
  String get resetGeo => 'القوائم الجغرافية';
  @override
  String get resetGeoBody => 'التي جاءت مع Novra، بدل المنزّلة';
  @override
  String get resetGeoQuestion => 'إزالة القوائم المنزّلة؟';
  @override
  String get resetDns => 'DNS';
  @override
  String get resetDnsBody => 'عبر النفق وعبر DNS، كما كانت';
  @override
  String get resetDnsQuestion => 'إعادة إعدادات DNS كما كانت؟';
  @override
  String get resetDone => 'تم.';
  @override
  String get novraOnline => 'Novra على الويب وتيليجرام';
  @override
  String get website => 'الموقع';
  @override
  String get websiteBody => 'الأدلة والمزيد عن Novra';
  @override
  String get telegramChannel => 'القناة';
  @override
  String get telegramChannelBody => 'الأخبار والإصدارات الجديدة';
  @override
  String get telegramGroup => 'المجموعة';
  @override
  String get telegramGroupBody => 'الأسئلة والمساعدة';
  @override
  String get disclaimer => 'لا يقدّم Novra خوادم خاصة به، ولا يجمع شيئًا مما تفعله. الخوادم التي تضيفها لك أو لمزوّدك.';


  @override
  String get autoConnect => 'اتصال تلقائي';
  @override
  String autoConnecting(String server) => 'الأفضل كان $server: جارٍ الاتصال به.';
  @override
  String get autoNoneAnswered => 'لم يردّ أي خادم من هذا الاشتراك.';


  @override
  String get appearance => 'المظهر';
  @override
  String get appearanceSystem => 'مثل الهاتف';
  @override
  String get appearanceLight => 'فاتح';
  @override
  String get appearanceDark => 'داكن';


  @override
  String get logLevel => 'مستوى السجل';
  @override
  String get logLevelDebugHelp => 'كل شيء، لمعرفة السبب';
  @override
  String get logLevelInfoHelp => 'ما يحدث (الافتراضي)';
  @override
  String get logLevelWarnHelp => 'المشكلات فقط';
  @override
  String get logLevelErrorHelp => 'الأخطاء فقط';
  @override
  String get logLevelNoneHelp => 'لا شيء';


  @override
  String get vpnTakenOther => 'أخذ VPN آخر مكان Novra. أغلقه ثم اتصل من جديد.';
  @override
  String get vpnTakenOff => 'أُوقف VPN الخاص بـ Novra في الهاتف.';
  @override
  String get phoneVpnSettings => 'إعدادات VPN في الهاتف';

  @override
  String get steadyMoved => 'بعض طرق هذا الخادم تنقطع على هذه الشبكة بعد ثوانٍ من اتصالها؛ طريق آخر يحمل الاتصال.';
  @override
  String get steadyNot => 'طرق هذا الخادم لا تصمد على هذه الشبكة: كل منها ينقطع بعد ثوانٍ من اتصاله. قد تكون الشبكة تعطّل عنوان الخادم.';
  @override
  String get stalled => "الاتصال لا ينقل شيئًا";

  @override
  String get stalledHint => "يُنشأ اتصال جديد";

  @override
  String get silentOutside =>
      'الإنترنت داخل البلد يعمل، لكن الطريق إلى الخارج مغلق. يواصل Novra المحاولة.';

  @override
  String get silentAll => 'لا يأتي أي جواب من الشبكة. يواصل Novra المحاولة.';


  @override
  String get cdnTitle => 'عناوين IP النظيفة';
  @override
  String get cdnBody => 'حيث تُحجب عناوين شبكة CDN المعتادة، كثيرًا ما تبقى عناوين أخرى لها مفتوحة. الطرق عبر CDN تجرّب هذه أولًا، وتظل تطلب اسم خادمها.';
  @override
  String get cdnYours => 'عناوينك';
  @override
  String get cdnNoneYet => 'لا شيء بعد: أضف عناوين تعمل على شبكتك، أو ابحث عنها أدناه.';
  @override
  String get cdnAdd => 'إضافة عناوين';
  @override
  String get cdnAddHint => '104.16.0.1 أو 172.64.0.1:2053؛ وعدّة منها تفصل بينها مسافات';
  @override
  String cdnBad(String address) => '\u2066$address\u2069 ليس عنوان IP، لا وحده ولا مع منفذ.';
  @override
  String get cdnFind => 'البحث عن عناوين نظيفة';
  @override
  String get cdnFindBody => 'من هذه الشبكة، تُجرَّب بضع مئات من عناوين Cloudflare بأسماء مواقع تسمح بها الشبكات، فينجح البحث حيث يُحجب اسم خادمك أيضًا. ثم يُمرَّر طريق CDN الخاص بخادمك، بكل أشكاله، عبر أسرعها. ما يحمل الطريق منها يُضاف إلى عناوينك. يستغرق ذلك نحو دقيقة.';
  @override
  String get cdnStart => 'ابدأ البحث';
  @override
  String cdnChecking(int done, int total) => 'يُمرَّر الطريق عبر أسرعها: ${number('$done')} من ${number('$total')}.';
  @override
  String cdnAdded(int n) => '${number('$n')} من العناوين تحمل الطريق، وهي الآن أول عناوينك.';
  @override
  String get cdnNoneFound => 'لم يحمل أيّ عنوان الطريق من هذه الشبكة. أعد المحاولة، أو ابحث في نطاقات أخرى.';
  @override
  String get cdnRanges => 'أين يُبحث';
  @override
  String get cdnRangesHint => 'نطاقات مثل 104.16.0.0/13؛ نطاقات Cloudflare إن تُرك فارغًا';
  @override
  String get cdnServer => 'الخادم';
  @override
  String get cdnNoWay => 'لا يملك أيّ من خوادمك طريقًا عبر CDN.';
  @override
  String get cdnWorks => 'يحمل الطريق';
  @override
  String cdnSummary(int n) => n == 0 ? 'لا شيء بعد' : '${number('$n')} من العناوين';
  @override
  String get cdnStartTitle => 'بداية طرق CDN وTLS';
  @override
  String get cdnStartBody => 'بعض الشبكات توقف الاتصالات بشبكة CDN، أو بالخادم نفسه عبر TLS، بحسب الاسم الذي تُظهره. حين يرى التطبيق ذلك يُظهر للشبكة اسمًا آخر مكان اسم الخادم. لا حاجة إلى تغيير شيء هنا: يُستعمل ما يعطيه خادمك أو ما يأتي مع التطبيق إلى أن تضع ما تريد.';
  @override
  String cdnFrom(String source) => switch (source) {
        'user' => 'وضعتَه بنفسك',
        'panel' => 'من خادمك',
        _ => 'يأتي مع التطبيق',
      };
  @override
  String get cdnNames => 'الأسماء التي تُظهَر';
  @override
  String get cdnNamesBody => 'واحد في كل سطر، بترتيب تجربتها: مواقع معروفة خلف Cloudflare تُفتح على شبكتك. فارغ: تلقائي.';
  @override
  String cdnBadName(String name) => '\u2066$name\u2069 ليس اسم موقع.';
  @override
  String get cdnTtl => 'إلى أي مدى يذهب الاسم الآخر (TTL)';
  @override
  String get cdnTtlAuto => 'يقيسه التطبيق';
  @override
  String get cdnTtlBody => 'يجب أن يعبر المرشّح ولا يصل إلى CDN. رقم من 1 إلى 64؛ فارغ: تلقائي. وإلى الخادم نفسه تلقائي دائمًا.';
  @override
  String get cdnTwo => 'أشكال من جزأين';
  @override
  String get cdnSplit => 'القطع بعد كم بايت (split)';
  @override
  String get cdnSplitBody => 'عدد البايتات في الحزمة الأولى: المرشّح الذي يحكم منها لا يعرف من هذا القدر أن هذا TLS. رقم من 1 إلى 4؛ فارغ: تلقائي.';
  @override
  String get cdnRecord => 'حجم السجل الأول (records)';
  @override
  String get cdnRecordBody => 'كم بايتًا من الرسالة الأولى يذهب في أول سجلَّي TLS. لا يُقطع اسم الخادم أبدًا. رقم من 1 إلى 64؛ فارغ: تلقائي.';
  @override
  String get cdnForms => 'الأشكال، بترتيب تجربتها';
  @override
  String get cdnFormsBody => 'الأشكال التي تخفي اسم الخادم («خلف اسم آخر» و«بايت عاجل» والثلاثة ذات الجزأين) لا تُجرَّب إلا حيث أوقفت الشبكة اتصالًا أظهر اسمه.';
  @override
  String get cdnNoForm => 'يجب أن يبقى شكل واحد مفعّلًا على الأقل.';
  @override
  String get cdnAutomatic => 'العودة إلى التلقائي';
  @override
  String get cdnStops => 'هذه الشبكة توقف الاتصالات بحسب الاسم الذي تُظهره.';
  @override
  String cdnShown(String name) => 'ما يُظهَر مكانه الآن: \u2066$name\u2069';
  @override
  String get cdnNoDecoys => 'لا يمكن من هذا النظام إرسال رسالة تراها الشبكة وحدها، فلا يُظهَر منه اسم آخر.';
  @override
  String get cdnNoDisorder => 'لا يمكن إرسال الشكل «${form('disorder')}» من هذا النظام، فيُتجاوَز هنا.';
  @override
  String get cdnGiven => 'تُجرَّب بعد عناوينك.';
  @override
  String get warpSearchTitle => 'أين يُبحث عن WARP';
  @override
  String get warpSearchBody => 'كثير من الشبكات تحجب بعض عناوين WARP، أو توقف الاتصال به بعد حزمه الأولى. يمرّ التطبيق على هذه القوائم حتى يجد طريقًا ينقل البيانات فعلًا، ويتذكّره لتلك الشبكة. لا حاجة إلى تغيير شيء هنا. ما تضعه يحلّ محلّ قائمة التطبيق، ولا يستطيع أي خادم تغييره.';
  @override
  String get warpAddresses => 'العناوين';
  @override
  String get warpAddressesBody => 'واحد في كل سطر: عنوان، أو عنوان مع منفذه، أو نطاق مثل 162.159.199.0/24. فارغ: تلقائي.';
  @override
  String get warpPorts => 'المنافذ';
  @override
  String get warpPortsBody => 'أرقام من 1 إلى 65535، بترتيب تجربتها. فارغ: تلقائي.';
  @override
  String get warpInside => 'فحص النفق';
  @override
  String get warpFill => 'تنزيل تجريبي من';
  @override
  String get warpFillBody => 'في كل مرة يتصل فيها WARP يُنزَّل 64 كيلوبايت من هذا الخادم عبر النفق، ليُعرف أنه ينقل البيانات فعلًا. يجب أن يجيب الخادم كما يجيب اختبار سرعة Cloudflare. فارغ: تلقائي.';
  @override
  String get warpResolvers => 'المحلّلات';
  @override
  String get warpResolversBody => 'عناوين IP للمحلّلات التي تُسأل عبر النفق، واحد في كل سطر. فارغ: تلقائي.';
  @override
  String get warpDevice => 'تسجيل الجهاز';
  @override
  String get warpApi => 'واجهة Cloudflare (API)';
  @override
  String get warpApiBody => 'الاسم الذي يُوصل إليها به، أو name@address للوصول إليها عند عنوان تختاره. واحد في كل سطر، بترتيب التجربة. فارغ: تلقائي.';
  @override
  String warpBad(String text) => '\u2066$text\u2069 لا يصلح هنا.';


  @override
  String get support => 'الدعم';

}
