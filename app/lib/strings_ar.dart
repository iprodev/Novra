// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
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
  'xhttp': 'XHTTP عبر HTTP/2',
  'ssh': 'SSH، كأنه دخول عن بُعد',
  'dns': 'نفق DNS',
  'direct': 'هذه الشبكة',
};

const _forms = {
  'whole': 'المصافحة دفعة واحدة',
  'pieces': 'المصافحة على أجزاء',
  'sni': 'الاسم في أجزاء صغيرة',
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
  String get profiles => 'الملفات';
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
  String get noProfile => 'لا يوجد ملف بعد';
  @override
  String get chooseProfile => 'أضف ملفًا';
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
  String get engineGone => 'المحرّك لا يجيب؛ ستُعاد المحاولة بعد ثوانٍ.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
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
    _ => 'رفض الخادم هذا الاشتراك.',
  };
  @override
  String date(DateTime day) {
    const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  @override
  String get noProfilesTitle => 'لا طريق للخروج بعد';
  @override
  String get noProfilesBody => 'الملف طريق للوصول إلى الإنترنت. الصق رابط novra:// أُعطي لك، أو أنشئ ملف WARP مجانيًا.';
  @override
  String get pasteLink => 'الصق رابطًا';
  @override
  String get makeWarp => 'أنشئ ملف WARP';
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
  String get tries => 'يجرّب بالترتيب';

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
      'يجرّب Novra الطرق المفعّلة بهذا الترتيب. حين تتصل طريقة على شبكة ما، تُجرَّب أولًا هناك في المرة التالية؛ والترتيب الجديد الذي تحفظه يبدأ من جديد. الطريقة المعطّلة تبقى ولا تُجرَّب.';
  @override
  String get wayOn => 'تُجرَّب';
  @override
  String get oneWayOn => 'يجب أن تبقى طريقة واحدة مفعّلة على الأقل.';
  @override
  String get moveUp => 'انقل للأعلى';
  @override
  String get moveDown => 'انقل للأسفل';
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
  String get routing => 'ما يمر عبر النفق';
  @override
  String get countryDirect => 'الوصول المباشر إلى المواقع داخل بلد';
  @override
  String get countryDirectBody => 'كثيرًا ما ترفض البنوك والخدمات العامة الزوار من الخارج. الوجهات داخل البلد المختار لا تمر عبر النفق.';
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
  String get importXray => 'استيراد توجيه Xray';
  @override
  String get importXrayBody =>
      'الصق إعدادات Xray، كاملة أو قسم التوجيه منها فقط. تحل قواعدها محل القواعد هنا، ويُذكر ما لا يستطيع Novra فعله كما يفعله Xray.';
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
  String rulesInUse(int n) => n == 1 ? 'قاعدة واحدة مستخدمة' : 'القواعد المستخدمة: $n';
  @override
  String get removeRules => 'أزل القواعد';
  @override
  String get notXray => 'هذه ليست إعدادات Xray يمكن قراءتها.';
  @override
  String get localDirect => 'الوصول المباشر إلى الشبكة المحلية';
  @override
  String get localDirectBody => 'الطابعات وأجهزة التوجيه والأجهزة الأخرى على شبكة Wi-Fi الخاصة بك.';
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
  String get somethingWrong => 'لم ينجح ذلك';

  @override
  String byteUnit(String unit) => switch (unit) {
    'B' => 'بايت',
    'KB' => 'كيلوبايت',
    'MB' => 'ميغابايت',
    'GB' => 'غيغابايت',
    _ => 'تيرابايت',
  };
}
