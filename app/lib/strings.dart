// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'jalali.dart';
import 'models.dart';
import 'platform.dart';
import 'rules.dart';
import 'strings_ar.dart';
import 'strings_ckb.dart';
import 'strings_ru.dart';
import 'strings_tr.dart';
import 'strings_zh.dart';

/// The app's words: in Persian, English, Chinese (simplified), Russian,
/// Turkish, Arabic and Central Kurdish (Sorani).
abstract class S {
  const S();

  static S of(BuildContext context) => Localizations.of<S>(context, S)!;

  static const delegate = _Delegate();

  /// What the app is given for its words: its own, and Flutter's for the
  /// few of Flutter's a screen shows (copy, paste, a back button's name)
  /// and the direction a language is written in. Flutter has none for
  /// Sorani, which gets Persian ones: written right to left, as it is.
  static final delegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
    for (final d in GlobalMaterialLocalizations.delegates) _Borrowed(d),
  ];
  static const locales = [Locale('fa'), Locale('en'), Locale('zh'), Locale('ru'), Locale('tr'), Locale('ar'), Locale('ckb')];

  /// Each language by its own name, in the order the settings list them.
  static const languageNames = {'en': 'English', 'fa': 'فارسی', 'zh': '中文（简体）', 'ru': 'Русский', 'tr': 'Türkçe', 'ar': 'العربية', 'ckb': 'کوردی (سۆرانی)'};

  /// The locale the app speaks for a phone's: its language if it is one
  /// of the app's, English otherwise.
  static Locale resolve(Locale? phone) =>
      locales.firstWhere((l) => l.languageCode == phone?.languageCode, orElse: () => const Locale('en'));

  /// Whether a language is written in a script the app's own typeface
  /// has; the others are drawn with the system's.
  static bool ownTypeface(String languageCode) => !const {'zh', 'ru'}.contains(languageCode);

  // Navigation
  String get home;
  String get settings;
  String get log;

  // Home
  String state(EngineState s);
  String get connect;
  String get disconnect;
  String get cancel;
  String get thisPhone;
  String get internet;
  String get sent;
  String get received;
  String direct(String n);
  String blocked(String n);
  String get vpnDenied;

  // A computer, whose engine is the system's service
  String get waitingTitle;
  String get noEngine;
  String get notAllowed;
  String get engineError;
  String get tryAgain;
  String get noEngineHere;
  String get installEngine;
  String get engineBehind;
  String get updateEngine;
  String get connectionMode;
  String get modeVpn;
  String get modeVpnBody;
  String get modeProxy;
  String get modeProxyBody;
  String get engineGone;

  /// What a stage of a chain is, in a user's words.
  String stage(String type);

  /// The form of a way's handshake alone, by the engine's word for it.
  String form(String form);

  /// That n more ways are being tried beside the one drawn.
  String alsoTrying(int n);

  /// That n more ways carry the session too: kept ready, or carrying it
  /// beside the one drawn.
  String extraWays(int n, {required bool split});

  /// What the server said of the user's account: what is left of the
  /// quota, or what was used where there is none; and until when.
  String accountLeft(String left, String quota);
  String accountUsed(String used);
  String accountUntil(String date, int days);
  String get accountEnded;

  /// Why the server turned the user away: "expired", "used_up",
  /// "disabled", or another.
  String refusal(String reason);

  /// A day, written as people here write it.
  String date(DateTime day);

  // Profiles
  String get pasteLink;
  String get linkHint;
  String get add;
  String get badLink;
  String get warpTitle;
  String get warpBody;
  String get make;
  String get makingWarp;
  String get copyLink;
  String get linkCopied;
  String get linkIsSecret;
  String get delete;
  String deleteQuestion(String name);
  String get used;
  String added(String name);

  // QR codes
  String get showQr;
  String get qrBody;
  String get qrTooLong;
  String get close;
  String get scanQr;
  String get qrFromPicture;
  String get scanPrompt;
  String get noCamera;
  String get noQrInPicture;
  String get noPictures;
  String get notANovraQr;

  // Finding resolvers
  String get findResolvers;
  String get findResolversBody;
  String searchProgress(int done, int total, int found);
  String searchFound(int n);
  String get searchFailed;
  String get searchStopped;
  String get searchBusy;
  String get searchOwn;
  String get searchAddAndAgain;

  /// A service's name: Google, Cloudflare, Quad9, the network's own, or the
  /// address it goes by.
  String serviceName(String service) => switch (service) {
        'google' => 'Google',
        'cloudflare' => 'Cloudflare',
        'quad9' => 'Quad9',
        'local' => serviceLocal,
        _ => service,
      };
  String get serviceLocal;
  String dnsService(String name);
  String dnsBanned(int minutes);
  String get stop;
  String millis(int n);

  // The apps that go through the tunnel
  String get apps;
  String get appsTitle;
  String appsMode(AppsMode mode);
  String appsSummary(AppsMode mode, int chosen);
  String get appsNoneChosen;
  String get searchApps;
  String get noApps;
  String? appHint(String package);

  // The order of a profile's ways
  String get orderOfWays;
  String get orderBody;
  String get moveUp;
  String get moveDown;
  String get dragToOrder;
  String get save;
  String get wayOn;
  String get oneWayOn;

  // Notes
  String get warpQrNote;
  String get searchZoneNote;

  // How fast the connection is, and a faster way
  String get speedTest;
  String get fasterWay;
  String get start;
  String get again;
  String get failed;
  String get speedTitle;
  String get speedBody;
  String get speedWorking;
  String get download;
  String get upload;
  String get latency;
  String mbit(int bps);
  String speedMoved(String bytes, String colo);
  String get fasterTitle;
  String get fasterBody;
  String get fasterWorking;
  String fasterMoved(int fromMs, int toMs);
  String fasterNotUsed(int ms);
  String fasterNone(int tried);
  String fasterStayed(int ms, int tried, int answered);
  String get compareAgain;

  // Settings
  String get off;
  String get otherCountry;
  String get countryCodeHint;
  String get noSuchCountry;

  /// A country's name, for the codes of [countries]; its code for others.
  String countryName(String code);
  String get xrayHint;
  String xrayOutbound(String tag);
  String get connectedProfile;
  String get importNow;
  String rulesImported(int n);
  String get differently;
  String get notXray;
  String get nextConnection;
  String get language;
  String get systemLanguage;
  String get about;
  String get aboutBody;
  String get version;
  String get engine;
  String get checkUpdate;
  String get details;
  String get upToDate;
  String newVersion(String version);
  String get getUpdate;
  String get updateFromSubscription;
  String get subscriptionChanged;
  String get subscriptionSame;
  String get experimental;
  String get masqueConnections;
  String get masqueConnectionsBody;
  String get waysHeading;
  String get sendReports;
  String get sendReportsBody;
  String get waysBody;
  String get waysOne;
  String get waysStandby;
  String get waysSplit;
  String get waysOneBody;
  String get waysStandbyBody;
  String get waysSplitBody;
  String get waysMost;
  String get lanesTitle;
  String get lanesBody;
  String get renewTitle;
  String get renewBody;
  String get learnTitle;
  String get learnBody;
  String get firstsTitle;
  String get firstsBody;
  String get firstsFromServer;
  String get firstsTurns;
  String firstsPackets(int n);
  String firstsOne(String n);
  String get firstsName;
  String get firstsNameBody;
  String firstsPacket(String n);
  String get firstsAddPacket;
  String firstsDropPacket(String n);
  String get firstsAdd;
  String get firstsLanguage;
  String get firstsLanguageBody;

  /// The parts of a packet's text, with what each gives.
  List<(String, String)> get firstsParts;

  /// That something is wrong at a character of a text, and what is, by the engine's word for
  /// it ([BeginningWrong.what]) with what stands there.
  String firstsAt(String n, String what);
  String firstsWrongWhat(String what, String found);
  String firstsWrong(BeginningWrong w) {
    final said = firstsWrongWhat(w.what, w.what == 'long' ? number(w.found) : '\u2068${w.found}\u2069');
    return w.at > 0 ? firstsAt(number('${w.at}'), said) : said;
  }
  String get checkWaysTitle;
  String get checkWaysBody;
  String get phoneBrowserTitle;
  String get phoneBrowserBody;

  // The DNS tunnel's settings
  String get dnsHeading;
  String get dnsTitle;
  String dnsSummary(int yours, bool replace, String record);
  String dnsRecordName(String record) => record == 'auto' ? dnsAuto : record.toUpperCase();
  String get dnsAuto;
  String get dnsBody;
  String get dnsYours;
  String get dnsNoneYet;
  String get dnsAdd;
  String get dnsAddHint;
  String get dnsModeAdd;
  String get dnsModeReplace;
  String get dnsModeAddBody;
  String get dnsModeReplaceBody;
  String get dnsRecord;
  String dnsRecordBody(String record);
  String get dnsLeftOut;
  String get dnsLetBackIn;
  String get dnsAtOnce;
  String get dnsHealth;
  String get dnsHealthNone;
  String dnsLine(String record, int rttMs, int lossPct, int sharePct);
  String get dnsResting;

  /// The server of the profile, asked itself beside the resolvers.
  String get dnsItself;
  String dnsItselfLine(String over, int rttMs, int sharePct);
  String get dnsItselfSilent;
  String get dnsLastOne;

  /// A share in hundredths, as the language writes it.
  String percent(int n) => '${number('$n')}%';

  // Log
  String get emptyLog;
  String get copyAll;
  String get logCopied;
  String get saveLog;
  String get logSaved;
  String get clearLog;
  String get logCleared;

  String get somethingWrong;

  // Servers, and the ring on the home screen
  String get servers;
  String viaWay(String way);
  String get failedHere;
  String get detailsAndSpeed;
  String get chooseServer;
  String get manageServers;
  String get serversHint;
  String waysCount(int n);
  String get addServer;
  String leftShort(String amount);

  // Settings, in groups
  String get connection;
  String get more;
  String get advanced;
  String get advancedSummary;
  String get routingSummary;
  String rulesCount(int n);
  String get aboutAndUpdate;

  // Routing: one list of rules, simple or as JSON
  String get simple;
  String get advancedJson;
  String get rulesHeading;
  String get rulesOrder;
  String get everythingElse;
  String get addRule;
  String get newRule;
  String get editRule;
  String get whatQuestion;
  String get whatHappens;
  String kindName(RuleKind kind);
  String get homeDetail;
  String countrySites(String country);
  String get countryDetail;
  String get siteDetail;
  String andMore(int n);
  String get listDetail;
  String get listAds;
  String get listAdult;

  /// A ready list's name: a service's own, or the language's.
  String listName(String tag) =>
      listBrands[tag] ??
      switch (tag) {
        'category-ads-all' => listAds,
        'category-porn' => listAdult,
        _ => tag,
      };
  String get ipDetail;
  String get torrentDetail;
  String get advancedDetail;
  String get sitesLabel;
  String get sitesHelp;
  String get ipsLabel;
  String get ipsHelp;
  String get torrentHelp;
  String get homeHelp;
  String get countryLabel;
  String actionName(RuleAction action, {String server = ''});
  String actionBody(RuleAction action);
  String get badSites;
  String get badAddresses;
  String get chooseOne;
  String get noOtherServer;
  String get tryLabel;
  String get tryIt;
  String byRule(int n, String title);
  String get byOtherwise;
  String decided(String action, String by);
  String get routingHelpTitle;
  String get routingHelpBody;
  String get jsonNote;
  String jsonOk(int n);
  String jsonBad(String why);
  String get notRouting;
  String get formatHelp;
  String get formatHelpBody;
  String importedToSave(int n);
  String get discardQuestion;
  String get discard;
  String get saved;
  String get routing;
  String get noProfilesTitle;
  String get noProfilesBody;
  String get makeWarp;
  String get importXray;
  String get importXrayBody;
  String get noProfile;

  /// What goes between the items of a short list on one line.
  String get listSeparator => ', ';

  /// A number in the digits of the language.
  String number(String latin) => latin;

  /// An amount of data, in powers of 1000 as servers count it, so that it
  /// reads as the account does.
  String bytes(int n) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = n.toDouble();
    var unit = 0;
    while (value >= 1000 && unit < units.length - 1) {
      value /= 1000;
      unit++;
    }
    final text = unit == 0 || value >= 100 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
    return '${number(text)} ${byteUnit(units[unit])}';
  }

  String byteUnit(String unit) => unit;

  /// An amount as servers give quotas: in powers of 1000, so that a quota
  /// of 50GB reads as 50 GB.
  String amount(int n) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = n.toDouble();
    var unit = 0;
    while (value >= 1000 && unit < units.length - 1) {
      value /= 1000;
      unit++;
    }
    final text = unit == 0 || value >= 100 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
    return '${number(text)} ${byteUnit(units[unit])}';
  }

  /// A rate in megabits a second, as the language writes numbers.
  String megabits(int bps) {
    final value = bps / 1e6;
    return number(value >= 100 ? value.toStringAsFixed(0) : value.toStringAsFixed(1));
  }

  // The servers in groups, their pings; a subscription's settings;
  // the address the tunnel comes out at; and the settings for them.
  String get localProfiles;
  String serversCount(int n);
  String updatedAgo(Duration d);
  String get pingAll;
  String get ping;
  String milliseconds(int ms);
  String get pingTimeout;
  String get pingChoked;
  String get pingInUse;
  String get pingNoWay;
  String get pingFailed;

  /// A way not timed: another of its kind at its address was, in its place.
  String get pingSameKind;
  String get sortBy;
  String get sortAdded;
  String get sortName;
  String get sortPing;
  String get updateSubscriptions;
  String get deleteTimedOut;
  String deleteTimedOutQuestion(int n);
  String get editSubscription;
  String get subscriptionName;
  String get subscriptionNameHelp;
  String get subscriptionAddress;
  String get autoUpdate;
  String get autoUpdateOff;
  String get autoUpdateFromPanel;
  String autoUpdateFromPanelEvery(String every);
  String everyHours(int n);
  String get updateNow;
  String get deleteSubscription;
  String deleteSubscriptionQuestion(String name, int n);
  String get subscriptionGone;
  String get badPage;
  String connectedOver(String way);
  String get exitAddress;
  String get askingAddress;
  String get addressUnknown;
  String get addressNetwork;
  String get addressCountry;
  String get addressPlace;
  String get addressCoordinates;
  String get geoFiles;
  String get geoFilesSummary;
  String get geoFilesBody;
  String get geoSites;
  String get geoAddresses;
  String get geoBuiltIn;
  String geoDownloaded(String date);
  String geoLists(int n);
  String get geoUpdateBoth;
  String get geoNext;
  String get tunnelDns;
  String get tunnelDnsBody;
  String get dnsOwn;
  String get dnsOwnHint;
  String get dnsOwnHelp;
  String get byDefault;
  String get ipVersion;
  String get ipv4And6;
  String get ipv4Only;
  String get ipv4OnlyBody;
  String get keepTunnel;
  String get keepTunnelBody;
  String get alwaysOn;
  String get alwaysOnBody;
  String get pingSettings;
  String secondsShort(int n);
  String get pingBody;
  String get pingWait;
  String get pingTogether;
  String get pingPage;
  String get pingPageHelp;
  String get subscriptionsSettings;
  String get subscriptionsSettingsSummary;
  String get updateOnOpen;
  String get updateOnOpenBody;
  String get userAgent;
  String get userAgentBody;
  String get userAgentOwn;
  String get share;
  String get shareBody;
  String get shareWhere;
  String get shareNoNetwork;
  String get shareNext;
  String get newPassword;
  String get userName;
  String get password;
  String get copied;
  String get on;
  String get backup;
  String get backupSummary;
  String get backupBody;
  String get exportBackup;
  String get importBackup;
  String get backupBeside;
  String get backupInPlace;
  String get backupSaved;
  String backupTaken(int n);
  String get backupSecret;
  String get savedInDownloads;
  String get noFiles;
  String get reset;
  String get resetBody;
  String get resetServers;
  String get resetServersBody;
  String get resetServersQuestion;
  String get resetRouting;
  String get resetRoutingBody;
  String get resetRoutingQuestion;
  String get resetGeo;
  String get resetGeoBody;
  String get resetGeoQuestion;
  String get resetDns;
  String get resetDnsBody;
  String get resetDnsQuestion;
  String get resetDone;
  String get novraOnline;
  String get website;
  String get websiteBody;
  String get telegramChannel;
  String get telegramChannelBody;
  String get telegramGroup;
  String get telegramGroupBody;
  String get disclaimer;


  String get autoConnect;
  String autoConnecting(String server);
  String get autoNoneAnswered;


  String get appearance;
  String get appearanceSystem;
  String get appearanceLight;
  String get appearanceDark;


  String get logLevel;
  String get logLevelDebugHelp;
  String get logLevelInfoHelp;
  String get logLevelWarnHelp;
  String get logLevelErrorHelp;
  String get logLevelNoneHelp;


  String get steadyMoved;
  String get steadyNot;

  /// Under the button once the phone took the VPN from Novra, until the next
  /// connection: another VPN has its place, or it was turned off; and what opens
  /// the phone's VPN settings.
  String get vpnTakenOther;
  String get vpnTakenOff;
  String get phoneVpnSettings;
  String get stalled;
  String get stalledHint;

  /// Under the button while it connects, nobody having answered in the last
  /// round: resolvers inside the country do; or nobody at all.
  String get silentOutside;
  String get silentAll;


  String get cdnTitle;
  String get cdnBody;
  String get cdnYours;
  String get cdnNoneYet;
  String get cdnAdd;
  String get cdnAddHint;
  String cdnBad(String address);
  String get cdnFind;
  String get cdnFindBody;
  String get cdnStart;
  String cdnChecking(int done, int total);
  String cdnAdded(int n);
  String get cdnNoneFound;
  String get cdnRanges;
  String get cdnRangesHint;
  String get cdnServer;
  String get cdnNoWay;
  String get cdnWorks;
  String cdnSummary(int n);

  /// How the ways through a CDN begin (cdn_start.dart).
  String get cdnStartTitle;
  String get cdnStartBody;

  /// Where a setting comes from: "user", "panel" (the server) or
  /// "initial" (what comes with the app).
  String cdnFrom(String source);
  String get cdnNames;
  String get cdnNamesBody;
  String cdnBadName(String name);
  String get cdnTtl;
  String get cdnTtlAuto;
  String get cdnTtlBody;
  String get cdnTwo;
  String get cdnSplit;
  String get cdnSplitBody;
  String get cdnRecord;
  String get cdnRecordBody;
  String get cdnForms;
  String get cdnFormsBody;
  String get cdnNoForm;
  String get cdnAutomatic;
  String get cdnStops;
  String cdnShown(String name);
  String get cdnNoDecoys;
  String get cdnNoDisorder;
  String get cdnGiven;

  /// Where WARP is looked for, and what a connection to it shows
  /// (warp_search.dart).
  String get warpSearchTitle;
  String get warpSearchBody;
  String get warpAddresses;
  String get warpAddressesBody;
  String get warpPorts;
  String get warpPortsBody;
  String get warpInside;
  String get warpFill;
  String get warpFillBody;
  String get warpResolvers;
  String get warpResolversBody;
  String get warpDevice;
  String get warpApi;
  String get warpApiBody;
  String warpBad(String text);


  String get support;

}

/// The countries the domestic bypass offers by name, in this order: where
/// the internet is censored. Any other is chosen by its code.
const countries = [
  'ir', 'cn', 'ru', 'tm', 'tr', 'by', 'mm', 'vn', 'pk', 'eg', 'sa', 'ae', 'uz', 'kz', 'tj', //
  'az', 'sy', 'iq', 'af', 'cu', 've', 'et', 'bd', 'qa', 'bh', 'om', 'kw', 'jo', 'dz', 'in',
];

class _Delegate extends LocalizationsDelegate<S> {
  const _Delegate();

  @override
  bool isSupported(Locale locale) => S.locales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<S> load(Locale locale) async => switch (locale.languageCode) {
    'fa' => const SFa(),
    'zh' => const SZh(),
    'ru' => const SRu(),
    'tr' => const STr(),
    'ar' => const SAr(),
    'ckb' => const SCkb(),
    _ => const SEn(),
  };

  @override
  bool shouldReload(_Delegate old) => false;
}

/// One of Flutter's delegates, giving Sorani what it gives Persian.
class _Borrowed extends LocalizationsDelegate<Object?> {
  const _Borrowed(this.of);

  final LocalizationsDelegate<dynamic> of;

  @override
  Type get type => of.type;

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ckb';

  @override
  Future<Object?> load(Locale locale) => of.load(const Locale('fa'));

  @override
  bool shouldReload(_Borrowed old) => false;
}

/// A stage's name, with the form of its handshake, or what goes ahead of it,
/// where the chain says it ("tls:pieces").
String stageWithForm(String type, Map<String, String> stages, Map<String, String> forms) {
  final at = type.indexOf(':');
  if (at < 0) return stages[type] ?? type;
  final kind = type.substring(0, at), form = type.substring(at + 1);
  // An XHTTP way is named by what it speaks: HTTP/2 (with the form of
  // its handshake), HTTP/3, or HTTP without TLS.
  if (kind == 'xhttp' && (form == 'h3' || form == 'plain')) return stages['xhttp-$form'] ?? type;
  if (kind == 'xhttp' && form.startsWith('h3-')) {
    final how = form.substring(3); // ech, stun, dns
    return '${stages['xhttp-h3'] ?? kind} (${forms[how] ?? how})';
  }
  return '${stages[kind] ?? kind} (${forms[form] ?? form})';
}

const _stagesEn = {
  'warp-wg': 'WARP over WireGuard',
  'warp-masque': 'WARP over MASQUE',
  'warp-masque-h2': 'WARP over MASQUE (HTTP/2)',
  'relay': 'Relay server',
  'socks5': 'SOCKS5 server',
  'noise-kcp': 'Encrypted session',
  'tls': 'TLS, as a web site',
  'reality': 'Reality, as a real web site',
  'cdn': 'WebSocket through a CDN',
  'quic': 'QUIC over UDP',
  'webrtc': 'WebRTC, as a video call',
  'xhttp': 'HTTP/2, as web requests',
  'xhttp-h3': 'HTTP/3, as web requests',
  'xhttp-plain': 'HTTP, as web requests',
  'ssh': 'SSH, as a remote login',
  'scrambled': 'Scrambled TCP, experimental',
  'dns': 'DNS tunnel',
  'direct': 'This network',
};

const _formsEn = {
  'whole': 'handshake whole',
  'pieces': 'handshake in pieces',
  'sni': 'name in tiny pieces',
  'stun': 'a STUN request first',
  'dns': 'a DNS query first',
  'own': 'packets written for this network first',
  'uneven': 'second form',
  'plain': 'without TLS',
  'relay': 'through a relay',
  'ech': 'name encrypted, ECH',
  'decoy': 'behind another name',
  'oob': 'an urgent byte in the name',
  'split': 'cut after its first bytes',
  'disorder': 'two halves, the second first',
  'records': 'in two TLS records',
};

const _stagesFa = {
  'warp-wg': 'WARP با WireGuard',
  'warp-masque': 'WARP با MASQUE',
  'warp-masque-h2': 'WARP با MASQUE (HTTP/2)',
  'relay': 'سرور رله',
  'socks5': 'سرور SOCKS5',
  'noise-kcp': 'نشست رمزشده',
  'tls': 'TLS، مثل یک وب‌سایت',
  'reality': 'Reality، مثل یک سایت واقعی',
  'cdn': 'وب‌سوکت از راه CDN',
  'quic': 'QUIC روی UDP',
  'webrtc': 'WebRTC، مثل یک تماس تصویری',
  'xhttp': 'HTTP/2، مثل درخواست‌های وب',
  'xhttp-h3': 'HTTP/3، مثل درخواست‌های وب',
  'xhttp-plain': 'HTTP، مثل درخواست‌های وب',
  'ssh': 'SSH، مثل ورود از راه دور',
  'scrambled': 'TCP درهم، آزمایشی',
  'dns': 'تونل DNS',
  'direct': 'همین شبکه',
};

const _formsFa = {
  'whole': 'دست‌دادن یکجا',
  'pieces': 'دست‌دادن تکه‌تکه',
  'sni': 'نام در تکه‌های ریز',
  'stun': 'اول یک درخواست STUN',
  'dns': 'اول یک پرسش DNS',
  'own': 'اول متن نوشته‌شده برای این شبکه',
  'uneven': 'شکل دوم',
  'plain': 'بدون TLS',
  'relay': 'از راه رله',
  'ech': 'نام رمزشده، ECH',
  'decoy': 'پشت نام دیگر',
  'oob': 'بایت فوری در نام',
  'split': 'بریده بعد از بایت‌های اول',
  'disorder': 'دو تکه، دومی جلوتر',
  'records': 'در دو رکورد TLS',
};

const _countriesEn = {
  'ir': 'Iran', 'cn': 'China', 'ru': 'Russia', 'tm': 'Turkmenistan', 'tr': 'Türkiye', 'by': 'Belarus', //
  'mm': 'Myanmar', 'vn': 'Vietnam', 'pk': 'Pakistan', 'eg': 'Egypt', 'sa': 'Saudi Arabia', //
  'ae': 'United Arab Emirates', 'uz': 'Uzbekistan', 'kz': 'Kazakhstan', 'tj': 'Tajikistan', //
  'az': 'Azerbaijan', 'sy': 'Syria', 'iq': 'Iraq', 'af': 'Afghanistan', 'cu': 'Cuba', 've': 'Venezuela', //
  'et': 'Ethiopia', 'bd': 'Bangladesh', 'qa': 'Qatar', 'bh': 'Bahrain', 'om': 'Oman', 'kw': 'Kuwait', //
  'jo': 'Jordan', 'dz': 'Algeria', 'in': 'India',
};

const _countriesFa = {
  'ir': 'ایران', 'cn': 'چین', 'ru': 'روسیه', 'tm': 'ترکمنستان', 'tr': 'ترکیه', 'by': 'بلاروس', //
  'mm': 'میانمار', 'vn': 'ویتنام', 'pk': 'پاکستان', 'eg': 'مصر', 'sa': 'عربستان سعودی', //
  'ae': 'امارات متحده‌ی عربی', 'uz': 'ازبکستان', 'kz': 'قزاقستان', 'tj': 'تاجیکستان', //
  'az': 'جمهوری آذربایجان', 'sy': 'سوریه', 'iq': 'عراق', 'af': 'افغانستان', 'cu': 'کوبا', 've': 'ونزوئلا', //
  'et': 'اتیوپی', 'bd': 'بنگلادش', 'qa': 'قطر', 'bh': 'بحرین', 'om': 'عمان', 'kw': 'کویت', //
  'jo': 'اردن', 'dz': 'الجزایر', 'in': 'هند',
};

class SEn extends S {
  const SEn();

  @override
  String get home => 'Home';
  @override
  String get settings => 'Settings';
  @override
  String get log => 'Log';

  @override
  String state(EngineState s) => switch (s) {
        EngineState.idle => 'Not connected',
        EngineState.connecting => 'Connecting',
        EngineState.connected => 'Connected',
        EngineState.reconnecting => 'Connecting again',
        EngineState.disconnecting => 'Disconnecting',
        EngineState.failed => 'Could not connect',
      };
  @override
  String get connect => 'Connect';
  @override
  String get disconnect => 'Disconnect';
  @override
  String get cancel => 'Cancel';
  @override
  String get thisPhone => onDesktop ? 'This computer' : 'This phone';
  @override
  String get internet => 'Internet';
  @override
  String get sent => 'Sent';
  @override
  String get received => 'Received';
  @override
  String direct(String n) => '$n reached directly';
  @override
  String blocked(String n) => '$n refused';
  @override
  String get vpnDenied => 'Novra needs permission to set up a VPN on this phone.';
  @override
  String get waitingTitle => 'Waiting for the engine';
  @override
  String get noEngine =>
      'Novra\'s engine runs as a service of this computer, and it is not running. It starts with the computer once it is installed; to start it now:';
  @override
  String get notAllowed =>
      'The engine serves the users of the group novra, and this user is not one of them yet. To be let in (no need to log in again):';
  @override
  String get engineError => 'The engine did not answer as it should:';
  @override
  String get tryAgain => 'Try again';
  @override
  String get noEngineHere => 'Novra\'s engine runs as a service of this computer, and it is not installed yet, or not running. Installing it asks for the computer\'s password once.';
  @override
  String get installEngine => 'Install the engine';
  @override
  String get updateEngine => 'Update the engine';
  @override
  String get connectionMode => 'Connection mode';
  @override
  String get modeVpn => 'VPN';
  @override
  String get modeVpnBody => 'Every program on the computer goes through the tunnel.';
  @override
  String get modeProxy => 'Proxy';
  @override
  String get engineBehind => 'This app came with a newer engine than the one running on the computer.';
  @override
  String get modeProxyBody => systemProxyHere
      ? 'Browsers, and the programs that follow the system\'s proxy settings, go through the tunnel; the rest as before.'
      : 'Programs set to use the proxy at 127.0.0.1:1080 (SOCKS5) go through the tunnel.';
  @override
  String get engineGone => 'The engine is not answering; it is tried again in a few seconds.';
  @override
  String stage(String type) => stageWithForm(type, _stagesEn, _formsEn);
  @override
  String form(String form) => _formsEn[form] ?? form;
  @override
  String alsoTrying(int n) => n == 1 ? 'One more way is being tried beside it.' : '$n more ways are being tried beside it.';
  @override
  String extraWays(int n, {required bool split}) => split
      ? 'Carried over ${n + 1} ways at once.'
      : n == 1
          ? 'One more way is kept ready.'
          : '$n more ways are kept ready.';
  @override
  String accountLeft(String left, String quota) => '$left left of $quota';
  @override
  String accountUsed(String used) => '$used used';
  @override
  String accountUntil(String date, int days) => days == 1 ? 'Until $date, one day left' : 'Until $date, $days days left';
  @override
  String get accountEnded => 'Its time has run out';
  @override
  String refusal(String reason) => switch (reason) {
        'expired' => 'This subscription\'s time has run out. Ask whoever gave you the link to renew it.',
        'used_up' => 'The traffic of this subscription is used up. Ask whoever gave you the link for more.',
        'disabled' => 'This subscription has been turned off. Ask whoever gave you the link.',
        'too_many_devices' => 'As many devices as this subscription allows are connected already. Disconnect one, or ask whoever gave you the link for more.',
        'device_blocked' => 'This device has been blocked for this subscription. Ask whoever gave you the link.',
        _ => 'The server would not let this subscription in.',
      };
  @override
  String date(DateTime day) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  @override
  String get pasteLink => 'Paste a link';
  @override
  String get linkHint => 'novra://… or https://…';
  @override
  String get add => 'Add';
  @override
  String get badLink => 'This is not a novra:// link that can be read.';
  @override
  String get warpTitle => 'Make a WARP profile';
  @override
  String get warpBody =>
      'A new device is registered with Cloudflare WARP, and the profile that uses it is kept on this ${onDesktop ? 'computer' : 'phone'}. By going on you accept Cloudflare\'s terms of service for WARP.';
  @override
  String get make => 'Make';
  @override
  String get makingWarp => 'Registering with Cloudflare…';
  @override
  String get copyLink => 'Copy link';
  @override
  String get linkCopied => 'Link copied';
  @override
  String get linkIsSecret => 'The link holds this profile\'s keys. Share it only with someone who should use it.';
  @override
  String get delete => 'Delete';
  @override
  String deleteQuestion(String name) => 'Delete “$name”?';
  @override
  String get used => 'In use';
  @override
  String added(String name) => 'Added “$name”';

  @override
  String get showQr => 'Show QR code';
  @override
  String get qrBody => 'Scan it with Novra on another phone. It holds this profile\'s keys: show it only to someone who should use it.';
  @override
  String get qrTooLong => 'This profile\'s link is too long for one QR code. Copy the link instead.';
  @override
  String get close => 'Close';
  @override
  String get scanQr => 'Scan a QR code';
  @override
  String get qrFromPicture => 'From a picture';
  @override
  String get scanPrompt => 'Hold the QR code of a Novra profile in the frame';
  @override
  String get noCamera => 'Novra may not use the camera. Allow it in the phone\'s settings, or read the QR code from a picture.';
  @override
  String get noQrInPicture => 'No QR code could be read in this picture.';
  @override
  String get noPictures => 'There is nothing on this phone to pick a picture with.';
  @override
  String get notANovraQr => 'This QR code does not hold a novra:// link.';

  @override
  String get findResolvers => 'Find resolvers';
  @override
  String get findResolversBody =>
      'From this network, Novra tries this profile\'s resolvers and those of public lists, and keeps the ones that carry its tunnel. Those it finds go first in the profile.';
  @override
  String searchProgress(int done, int total, int found) => total == 0 ? 'Starting…' : 'Tried $done of $total, found $found.';
  @override
  String searchFound(int n) => n == 1
      ? 'One resolver was found. It goes first in the profile from now on.'
      : '$n resolvers were found. They go first in the profile from now on.';
  @override
  String get searchFailed =>
      'No resolver was found that carries the tunnel from this network. Its server may be down, or its domain blocked.';
  @override
  String get searchStopped => 'The search was stopped.';
  @override
  String get searchBusy => 'A search is already running.';
  @override
  String get searchOwn => 'Your own resolver: it is tried first';
  @override
  String get searchAddAndAgain => 'Add and search again';
  @override
  String get serviceLocal => 'This network\'s';
  @override
  String dnsService(String name) => 'Service: $name';
  @override
  String dnsBanned(int minutes) =>
      'Stopped answering while others answer, as a ban looks: left alone for ${number('$minutes')} min';
  @override
  String get stop => 'Stop';
  @override
  String millis(int n) => '$n ms';

  @override
  String get apps => 'Apps';
  @override
  String get appsTitle => 'Apps that use Novra';
  @override
  String appsMode(AppsMode mode) => switch (mode) {
        AppsMode.all => 'All apps',
        AppsMode.only => 'Only the apps chosen',
        AppsMode.except => 'All but the apps chosen',
      };
  @override
  String appsSummary(AppsMode mode, int chosen) => switch (mode) {
        AppsMode.all => 'All apps go through Novra.',
        AppsMode.only when chosen == 0 => 'No app is chosen yet, so all apps go through Novra.',
        AppsMode.only => chosen == 1 ? 'Only one app goes through Novra.' : 'Only $chosen apps go through Novra.',
        AppsMode.except => chosen == 1 ? 'All apps but one go through Novra.' : 'All apps but $chosen go through Novra.',
      };
  @override
  String get appsNoneChosen => 'With no app chosen, all apps go through Novra.';
  @override
  String get searchApps => 'Search apps';
  @override
  String get noApps => 'No app was found.';
  @override
  String? appHint(String package) => switch (package) {
        'com.google.android.gms' => 'Brings the notifications of many apps',
        'com.android.vending' => 'Downloads and updates apps',
        'com.android.providers.downloads' => 'Downloads what apps hand to Android',
        _ => null,
      };

  @override
  String get orderOfWays => 'Ways';
  @override
  String get orderBody =>
      'Tap a way to turn it on or off; drag it by its dots to change the order. Novra tries the ways that are on, in this order, and the one that connected on a network goes first there.';
  @override
  String get wayOn => 'Tried';
  @override
  String get oneWayOn => 'At least one way has to stay on.';
  @override
  String get moveUp => 'Move up';
  @override
  String get moveDown => 'Move down';
  @override
  String get dragToOrder => 'Drag to change the order';
  @override
  String get save => 'Save';

  @override
  String get warpQrNote =>
      'This is one WARP device: two phones cannot use it at the same time. For another phone, make a new WARP profile and share that one.';
  @override
  String get searchZoneNote => 'Each resolver tried sees the tunnel\'s domain.';

  @override
  String get speedTest => 'Speed test';
  @override
  String get fasterWay => 'Faster way';
  @override
  String get start => 'Start';
  @override
  String get again => 'Again';
  @override
  String get failed => 'Did not work';
  @override
  String get speedTitle => 'Speed through the tunnel';
  @override
  String get speedBody =>
      'Measures how long a small request takes, then downloads for up to 8 seconds and uploads for up to 6, through the tunnel to Cloudflare\'s speed test. It uses up to 90 MB of data.';
  @override
  String get speedWorking => 'Measuring… about 20 seconds.';
  @override
  String get download => 'Download';
  @override
  String get upload => 'Upload';
  @override
  String get latency => 'Latency';
  @override
  String mbit(int bps) => '${megabits(bps)} Mbit/s';
  @override
  String speedMoved(String bytes, String colo) =>
      colo.isEmpty ? 'Used $bytes of data.' : 'Used $bytes of data. Cloudflare\'s data centre: $colo.';
  @override
  String get fasterTitle => 'A faster way to WARP';
  @override
  String get fasterBody =>
      'Novra measures how quickly WARP answers the way it is reached now and through its other addresses, and moves to one that answers clearly sooner. What is open through the tunnel starts again then. Up to half a minute.';
  @override
  String get fasterWorking => 'Measuring… up to half a minute.';
  @override
  String fasterMoved(int fromMs, int toMs) => fromMs == 0
      ? 'Moved to a way through which WARP answers in ${millis(toMs)}.'
      : 'Moved to a faster way: WARP answers in ${millis(toMs)} instead of ${millis(fromMs)}.';
  @override
  String fasterNotUsed(int ms) =>
      'A faster way answered (${millis(ms)}), but the connection could not be made through it. The way in use stays.';
  @override
  String fasterNone(int tried) => 'None of the $tried other ways answered. The way in use stays.';
  @override
  String fasterStayed(int ms, int tried, int answered) =>
      'The way in use is the fastest: WARP answers in ${millis(ms)}. $answered of $tried other ways answered, none clearly sooner.';
  @override
  String get compareAgain => 'Run the speed test again to compare.';

  @override
  String get off => 'Off';
  @override
  String get otherCountry => 'Another country';
  @override
  String get countryCodeHint => 'Its two-letter code, such as de';
  @override
  String get noSuchCountry => 'There is no list for this code.';
  @override
  String countryName(String code) => _countriesEn[code] ?? code.toUpperCase();
  @override
  String get xrayHint => '{"routing": {"rules": [ … ]}}';
  @override
  String xrayOutbound(String tag) => 'What goes to “$tag”';
  @override
  String get connectedProfile => 'The profile connected';
  @override
  String get importNow => 'Import';
  @override
  String rulesImported(int n) => n == 1 ? 'One rule imported.' : '$n rules imported.';
  @override
  String get differently => 'What Novra does differently:';
  @override
  String get notXray => 'This is not an Xray configuration that can be read.';
  @override
  String get nextConnection => 'Takes effect the next time you connect.';
  @override
  String get language => 'Language';
  @override
  String get systemLanguage => onDesktop ? 'The system\'s language' : 'The phone\'s language';
  @override
  String get about => 'About';
  @override
  String get aboutBody =>
      'Novra is free software under the GNU Affero General Public License, version 3 or later. It sends nothing about you anywhere.';
  @override
  String get version => 'Version';
  @override
  String get engine => 'Engine';
  @override
  String get checkUpdate => 'Check for update';
  @override
  String get details => 'Details';
  @override
  String get upToDate => 'This is the newest version.';
  @override
  String newVersion(String version) => 'Version $version is out.';
  @override
  String get getUpdate => 'Get it';
  @override
  String get updateFromSubscription => 'Update from its subscription';
  @override
  String get subscriptionChanged => 'Updated: the new ways are taken the next time it connects.';
  @override
  String get subscriptionSame => 'Already up to date.';
  @override
  String get experimental => 'Experimental';
  @override
  String get masqueConnections => 'Several connections for WARP over HTTP/2';
  @override
  String get masqueConnectionsBody =>
      'Spreads the tunnel of WARP over MASQUE (HTTP/2) over this many TCP connections, which can help on a network that slows each connection down. Cloudflare may keep only one; then it stays on one. Takes effect the next time you connect.';
  @override
  String get sendReports => 'Send connection reports';
  @override
  String get sendReportsBody =>
      'The server is told which of its ways worked on your mobile network. Never your address or what you open.';
  @override
  String get waysHeading => 'Ways to a Novra server';
  @override
  String get waysBody =>
      'How a connection to a Novra server is carried when the server has several ways in (TLS, QUIC, reality…). Takes effect the next time you connect.';
  @override
  String get waysOne => 'One';
  @override
  String get waysStandby => 'Standby';
  @override
  String get waysSplit => 'Split';
  @override
  String get waysOneBody => 'One way at a time. If it stops, another is found, which takes a few seconds.';
  @override
  String get waysStandbyBody =>
      'One more way is kept ready and takes over at once if the way in use stops. Uses a little more data and battery.';
  @override
  String get waysSplitBody =>
      'The traffic goes over several ways at once: faster on some networks, and nothing stops when one way does. Uses more battery.';
  @override
  String get waysMost => 'How many ways at once';
  @override
  String get lanesTitle => "Connections to the server";
  @override
  String get lanesBody => "Each carries a share of what your apps open: a new one goes on the least busy, so a page does not wait behind a download. More connections, a little more battery.";
  @override
  String get renewTitle => "Renew connections";
  @override
  String get renewBody => "Each connection is replaced by a new one every half hour or so, or after about a gigabyte, without a break: one that lasts for hours is easier for a censor to single out. Needs NovraServer 0.33 or later.";
  @override
  String get learnTitle => "Learn each network's limit";
  @override
  String get learnBody => "Some networks cut every connection off without a word after so much data or so many seconds. The app learns how much that is on each network, and from then on replaces each connection with a new one before it gets there, without a break. Where nothing is cut off, nothing changes.";
  @override
  String get firstsTitle => "First packets over UDP";
  @override
  String get firstsBody => "Filters of some networks know a UDP flow by its first packets, and what gets through differs from one operator to another. What you write here goes ahead of the QUIC ways and of XHTTP over HTTP/\u20603, on every network, in the place of what the server gives. Where nothing is written, neither here nor on the server, these ways are not there.";
  @override
  String get firstsFromServer => "As the server gives it";
  @override
  String get firstsTurns => "Up to four. Each is given two seconds, then it is the next one's turn; the one that was answered goes first the next time.";
  @override
  String firstsPackets(int n) => n == 1 ? 'One packet' : '$n packets';
  @override
  String firstsOne(String n) => "Beginning $n";
  @override
  String get firstsName => "Name";
  @override
  String get firstsNameBody => "The reports say by it which one was answered.";
  @override
  String firstsPacket(String n) => "Packet $n";
  @override
  String get firstsAddPacket => "Add a packet";
  @override
  String firstsDropPacket(String n) => "Remove packet $n";
  @override
  String get firstsAdd => "Add another beginning";
  @override
  String get firstsLanguage => "How a packet is written";
  @override
  String get firstsLanguageBody => "As Xray (noise of type exp) and AmneziaWG (I1 to I5) write it: their texts work as they are. One to three packets, each of 1250 bytes at most, made anew each time.";
  @override
  List<(String, String)> get firstsParts => const [
        ('<b 0d0a>', "these bytes, in hexadecimal, with 0x before them or without"),
        ('<r\u00a024>, <r\u00a010-20>', "so many random bytes"),
        ('<rc 5>', "random letters, a-z and A-Z"),
        ('<rd 5>', "random digits"),
        ('<t>', "the time, in 4 bytes"),
        ('<c>', "a counter, in 4 bytes"),
        ('<n>', "8 random bytes"),
      ];
  @override
  String firstsAt(String n, String what) => "Character $n: $what";
  @override
  String firstsWrongWhat(String what, String found) => switch (what) {
        'outside' => "“$found” is outside < and >",
        'open' => "there is no > after “$found”",
        'part' => "there is no part “$found”; there are b, r, rc, rd, t, c and n",
        'hex' => "“$found” is not pairs of hexadecimal digits",
        'count' => "“$found” is neither a number nor two such as 5-10",
        'more' => "“$found” is too much here: t, c and n take nothing",
        'empty' => "the packet is empty",
        'long' => "it may have $found bytes; a packet has 1250 at most",
        'name' => "“$found” is not a name: up to 24 letters, digits, spaces, . _ and -",
        'twice' => "there are two named “$found”",
        'packets' => "a beginning has one to three packets",
        'many' => "a network has four at most",
        _ => what,
      };
  @override
  String get checkWaysTitle => "Check the other ways now and then";
  @override
  String get checkWaysBody => "While connected, every 20 to 30 minutes the app tries one or two of its other ways for a moment (a few kilobytes), so that it knows which work here when the one in use is cut off. Not while battery saver or Data Saver is on.";
  @override
  String get phoneBrowserTitle => "WebRTC with the phone's browser";
  @override
  String get phoneBrowserBody => "WebRTC ways open their channels with the phone's own browser (its WebView): every packet is then the browser's, not an imitation of it. Off, the app opens them itself.";

  @override
  String get dnsHeading => 'DNS tunnel';
  @override
  String get dnsTitle => 'Resolvers and record types';
  @override
  String dnsSummary(int yours, bool replace, String record) {
    final whose = switch ((yours, replace)) {
      (0, _) => 'The profiles\' own resolvers',
      (1, true) => 'One of your own, in place of the profiles\'',
      (_, true) => '$yours of your own, in place of the profiles\'',
      (1, false) => 'One of your own, beside the profiles\'',
      _ => '$yours of your own, beside the profiles\'',
    };
    return '$whose · ${dnsRecordName(record)}';
  }
  @override
  String get dnsAuto => 'Automatic';
  @override
  String get dnsBody =>
      'For every profile that runs over DNS. A resolver passes the tunnel\'s queries on to its server; the more of them answer, the faster and steadier the tunnel.';
  @override
  String get dnsYours => 'Your resolvers';
  @override
  String get dnsNoneYet => 'None: each profile\'s own are used.';
  @override
  String get dnsAdd => 'Add resolvers';
  @override
  String get dnsAddHint => '8.8.8.8, tls://1.1.1.1 or https://dns.google/dns-query; several with spaces between';
  @override
  String get dnsModeAdd => 'Beside the profile\'s';
  @override
  String get dnsModeReplace => 'Instead';
  @override
  String get dnsModeAddBody => 'Yours are asked first, and each profile\'s own as well.';
  @override
  String get dnsModeReplaceBody => 'Only yours are asked, and those a search finds.';
  @override
  String get dnsRecord => 'Record type';
  @override
  String dnsRecordBody(String record) => switch (record) {
        'txt' => 'The most room, and the type that is blocked first.',
        'aaaa' => 'Half the room of TXT. Gets through where TXT is blocked.',
        'a' => 'A fifth of the room of TXT. Gets through where only addresses do. The server has to be up to date.',
        _ => 'Each resolver is asked in the roomiest type it lets through: TXT, then AAAA, then A. What works is remembered for each network.',
      };
  @override
  String get dnsLeftOut => 'Left out';
  @override
  String get dnsLetBackIn => 'Use again';
  @override
  String get dnsAtOnce => 'Resolvers added or left out are taken at once; the rest from the next connection.';
  @override
  String get dnsHealth => 'How they fare';
  @override
  String get dnsHealthNone => 'Connect a profile that runs over DNS to see how each resolver fares.';
  @override
  String dnsLine(String record, int rttMs, int lossPct, int sharePct) => [
        if (record.isNotEmpty) dnsRecordName(record),
        if (rttMs > 0) millis(rttMs) else 'not answered yet',
        '${percent(lossPct)} unanswered',
        '${percent(sharePct)} of queries',
      ].join(' · ');
  @override
  String get dnsResting => 'Not answering; set aside for a while';
  @override
  String get dnsItself => 'The server itself';
  @override
  String dnsItselfLine(String over, int rttMs, int sharePct) => [
        if (over.isNotEmpty) over.toUpperCase(),
        if (rttMs > 0) millis(rttMs),
        '${percent(sharePct)} of queries',
      ].join(' · ');
  @override
  String get dnsItselfSilent => 'Does not answer on this network; asked again now and then';
  @override
  String get dnsLastOne => 'At least one resolver has to stay in use.';

  @override
  String get emptyLog => 'Nothing yet. What the engine does while connecting shows up here.';
  @override
  String get copyAll => 'Copy all';
  @override
  String get logCopied => 'Log copied';
  @override
  String get saveLog => 'Save to a file';
  @override
  String get logSaved => 'Log saved';
  @override
  String get clearLog => "Clear the log";
  @override
  String get logCleared => "The log was cleared";

  @override
  String get somethingWrong => 'That did not work';
  @override
  String get servers => 'Servers';
  @override
  String viaWay(String way) => 'via $way';
  @override
  String get failedHere => "None of this server's ways answered on this network.";
  @override
  String get detailsAndSpeed => 'Details and speed test';
  @override
  String get chooseServer => 'Choose a server';
  @override
  String get manageServers => 'Manage servers';
  @override
  String get serversHint => 'Tap a server to connect with it. Hold a finger on a server, or on a subscription, for its menu.';
  @override
  String waysCount(int n) => n == 1 ? '1 way' : '$n ways';
  @override
  String get addServer => 'Add a server';
  @override
  String leftShort(String amount) => '$amount left';
  @override
  String get connection => 'Connection';
  @override
  String get more => 'More';
  @override
  String get advanced => 'Advanced';
  @override
  String get advancedSummary => 'Resolvers and record type, experimental';
  @override
  String get routingSummary => 'What goes through the tunnel, and what directly';
  @override
  String rulesCount(int n) => n == 1 ? '1 rule' : '$n rules';
  @override
  String get aboutAndUpdate => 'About and updates';
  @override
  String get simple => 'Simple';
  @override
  String get advancedJson => 'Advanced (JSON)';
  @override
  String get rulesHeading => 'Rules';
  @override
  String get rulesOrder => 'In order: the first rule that fits decides.';
  @override
  String get everythingElse => 'Everything else';
  @override
  String get addRule => 'Add a rule';
  @override
  String get newRule => 'New rule';
  @override
  String get editRule => 'Edit rule';
  @override
  String get whatQuestion => 'What?';
  @override
  String get whatHappens => 'What happens?';
  @override
  String kindName(RuleKind kind) => switch (kind) { RuleKind.site => 'Site or domain', RuleKind.country => 'A country', RuleKind.list => 'Ready list', RuleKind.ip => 'IP address', RuleKind.home => 'Home network', RuleKind.torrent => 'Torrent', RuleKind.advanced => 'Advanced rule' };
  @override
  String get homeDetail => 'Printer, modem and Wi-Fi devices';
  @override
  String countrySites(String country) => 'Sites of $country';
  @override
  String get countryDetail => "The country's sites and addresses";
  @override
  String get siteDetail => 'and its subdomains';
  @override
  String andMore(int n) => 'and $n more';
  @override
  String get listDetail => 'Ready list';
  @override
  String get listAds => 'Ads';
  @override
  String get listAdult => 'Adult sites';
  @override
  String get ipDetail => 'Addresses';
  @override
  String get torrentDetail => 'Torrent apps';
  @override
  String get advancedDetail => 'Edited as JSON';
  @override
  String get sitesLabel => 'Sites';
  @override
  String get sitesHelp => 'Subdomains count too. Separate several sites with spaces.';
  @override
  String get ipsLabel => 'Addresses';
  @override
  String get ipsHelp => 'Like 1.2.3.4 or 10.0.0.0/8; separate several with spaces.';
  @override
  String get torrentHelp => 'Torrent is told by the first bytes of each connection.';
  @override
  String get homeHelp => 'The local network: the modem, printers and the devices at home or work.';
  @override
  String get countryLabel => 'Country';
  @override
  String actionName(RuleAction action, {String server = ''}) => switch (action) { RuleAction.tunnel => 'Through the tunnel', RuleAction.direct => 'Directly', RuleAction.block => 'Blocked', RuleAction.server => server.isEmpty ? 'Through another server' : 'Through $server' };
  @override
  String actionBody(RuleAction action) => switch (action) { RuleAction.tunnel => 'Through the server that is connected', RuleAction.direct => onDesktop ? "Without the tunnel, over the computer's own internet" : "Without the tunnel, over the phone's own internet", RuleAction.block => 'It does not open at all', RuleAction.server => 'Connects to it by itself when needed' };
  @override
  String get badSites => "Write a site's name, like example.com.";
  @override
  String get badAddresses => 'Write an address or a block, like 1.2.3.0/24.';
  @override
  String get chooseOne => 'Choose one.';
  @override
  String get noOtherServer => 'There is no other server: add one first.';
  @override
  String get tryLabel => 'Where does this site go?';
  @override
  String get tryIt => 'Try';
  @override
  String byRule(int n, String title) => 'by rule $n ($title)';
  @override
  String get byOtherwise => 'by "Everything else"';
  @override
  String decided(String action, String by) => '$action, $by';
  @override
  String get routingHelpTitle => 'How rules work';
  @override
  String get routingHelpBody => 'Each time an app opens somewhere, the rules are looked at from the top, and the first that fits decides: through the tunnel, directly, blocked, or through another server. If none fits, "Everything else" decides.\n\nChange the order by dragging the handle beside a rule. Tap a rule to edit or delete it.\n\nFor example, a country\'s sites "Directly" opens its banks and its own sites without the tunnel, and "Ads, Blocked" keeps ads from opening.\n\nTo see where a site goes, write it under "Where does this site go?".';
  @override
  String get jsonNote => 'The same rules as the simple routing, as JSON. A change here shows there too.';
  @override
  String jsonOk(int n) => n == 1 ? 'Good: 1 rule' : 'Good: $n rules';
  @override
  String jsonBad(String why) => 'Not right: $why';
  @override
  String get notRouting => 'It has to be a JSON object, like { "rules": [ … ] }.';
  @override
  String get formatHelp => 'Format guide';
  @override
  String get formatHelpBody => 'Each rule is an object with one or more of these, and an "action" (tunnel, direct or block) or an "outbound" (another server\'s id):\n\n"domain_suffix": sites and their subdomains\n"domain": names, with full:, domain:, keyword:, regexp: or geosite:\n"ip": addresses, blocks, or geoip:\n"list": lists, like "ir" or "private"\n"port", "network" and "protocol"\n\n"default" says what happens to everything else.';
  @override
  String importedToSave(int n) => n == 1 ? '1 rule imported. Save to keep it.' : '$n rules imported. Save to keep them.';
  @override
  String get discardQuestion => 'Leave without saving the changes?';
  @override
  String get discard => 'Discard';
  @override
  String get saved => 'Saved';
  @override
  String get routing => 'Routing';
  @override
  String get noProfilesTitle => 'No server yet';
  @override
  String get noProfilesBody => 'A server is a way to reach the internet. Add the novra:// link or QR code you were given, or make a free WARP one.';
  @override
  String get makeWarp => 'Make a free WARP';
  @override
  String get importXray => 'Import from v2rayNG or Xray';
  @override
  String get importXrayBody => 'Paste an Xray or v2rayNG configuration, whole or its routing section. Its rules take the place of these in the editor; nothing changes until you save.';
  @override
  String get noProfile => 'No server yet';

  @override
  String get localProfiles => 'Added here';
  @override
  String serversCount(int n) => n == 1 ? '1 server' : '$n servers';
  @override
  String updatedAgo(Duration d) => d.inMinutes < 1 ? 'updated just now' : d.inMinutes < 60 ? 'updated ${d.inMinutes} min ago' : d.inHours < 48 ? 'updated ${d.inHours} h ago' : 'updated ${d.inDays} days ago';
  @override
  String get pingAll => 'Ping every server';
  @override
  String get ping => 'Ping';
  @override
  String milliseconds(int ms) => '$ms ms';
  @override
  String get pingTimeout => 'Timeout';

  @override
  String get pingChoked => 'Choked';
  @override
  String get pingInUse => 'in use';
  @override
  String get pingNoWay => 'no way on';
  @override
  String get pingFailed => 'failed';
  @override
  String get pingSameKind => 'same kind';
  @override
  String get sortBy => 'Sort by';
  @override
  String get sortAdded => 'As added';
  @override
  String get sortName => 'Name';
  @override
  String get sortPing => 'Ping';
  @override
  String get updateSubscriptions => 'Update every subscription';
  @override
  String get deleteTimedOut => 'Delete the servers without an answer';
  @override
  String deleteTimedOutQuestion(int n) => n == 1 ? 'One server gave no answer in time. Delete it?' : '$n servers gave no answer in time. Delete them?';
  @override
  String get editSubscription => 'Subscription settings';
  @override
  String get subscriptionName => 'Name';
  @override
  String get subscriptionNameHelp => 'Optional: empty, the name the provider gives, or its address.';
  @override
  String get subscriptionAddress => 'Address (URL)';
  @override
  String get autoUpdate => 'Update automatically';
  @override
  String get autoUpdateOff => 'Off';
  @override
  String get autoUpdateFromPanel => 'As the provider says';
  @override
  String autoUpdateFromPanelEvery(String every) => 'As the provider says (${every.toLowerCase()})';
  @override
  String everyHours(int n) => n == 1 ? 'Every hour' : 'Every $n hours';
  @override
  String get updateNow => 'Update now';
  @override
  String get deleteSubscription => 'Delete the subscription';
  @override
  String deleteSubscriptionQuestion(String name, int n) => 'Delete $name and its ${serversCount(n)}?';
  @override
  String get subscriptionGone => 'This subscription is no longer here.';
  @override
  String get badPage => 'That is not an address: it starts with https://';
  @override
  String connectedOver(String way) => 'Connected over $way';
  @override
  String get exitAddress => 'Where you come out';
  @override
  String get askingAddress => 'Asking where you come out…';
  @override
  String get addressUnknown => 'Where you come out could not be asked.';
  @override
  String get addressNetwork => 'Network';
  @override
  String get addressCountry => 'Country';
  @override
  String get addressPlace => 'City';
  @override
  String get addressCoordinates => 'Latitude, longitude';
  @override
  String get geoFiles => 'Geo lists';
  @override
  String get geoFilesSummary => 'The sites and addresses of each country, for the rules';
  @override
  String get geoFilesBody => 'The rules know the sites and addresses of a country, and lists such as ads, from these two files. Novra comes with them; downloaded again, they are newer.';
  @override
  String get geoSites => 'Sites (geosite)';
  @override
  String get geoAddresses => 'Addresses (geoip)';
  @override
  String get geoBuiltIn => 'built in';
  @override
  String geoDownloaded(String date) => 'downloaded $date';
  @override
  String geoLists(int n) => '$n lists';
  @override
  String get geoUpdateBoth => 'Download both again';
  @override
  String get geoNext => 'Through the tunnel while connected, directly otherwise. The rules read them from the next connection.';
  @override
  String get tunnelDns => 'DNS';
  @override
  String get tunnelDnsBody => 'Where the names apps ask for are looked up, through the tunnel: by HTTPS (DoH) or TLS (DoT), so that no one on the way reads them.';
  @override
  String get dnsOwn => 'Your own';
  @override
  String get dnsOwnHint => 'https://1.1.1.1/dns-query';
  @override
  String get dnsOwnHelp => 'One a line, asked in order: https://… (DoH), tls://… (DoT), tcp://… or udp://… (DoU, over TCP where the way carries no UDP)';
  @override
  String get byDefault => 'As it comes';
  @override
  String get ipVersion => 'IP version';
  @override
  String get ipv4And6 => 'IPv4 and IPv6';
  @override
  String get ipv4Only => 'IPv4 only';
  @override
  String get ipv4OnlyBody => 'For servers without IPv6, and apps that do badly with it. IPv6 is held back inside the tunnel, so it does not go around it.';
  @override
  String get keepTunnel => 'Keep the tunnel while switching';
  @override
  String get keepTunnelBody => 'While another server connects, nothing goes outside the tunnel.';
  @override
  String get alwaysOn => 'Always-on VPN';
  @override
  String get alwaysOnBody => 'The phone\'s VPN settings, to keep Novra on always and block what goes without it';
  @override
  String get pingSettings => 'Ping';
  @override
  String secondsShort(int n) => '$n s';
  @override
  String get pingBody => 'A ping asks for a small page through each server, as connecting would, and says how long the answer took.';
  @override
  String get pingWait => 'Wait at most';
  @override
  String get pingTogether => 'Servers at once';
  @override
  String get pingPage => 'Page asked for';
  @override
  String get pingPageHelp => 'Empty: a page that answers with nothing, made for this.';
  @override
  String get subscriptionsSettings => 'Subscriptions';
  @override
  String get subscriptionsSettingsSummary => 'Updating them, and how the app names itself';
  @override
  String get updateOnOpen => 'Update when the app opens';
  @override
  String get updateOnOpenBody => 'Every subscription is fetched again each time Novra opens, beside its own interval.';
  @override
  String get userAgent => 'The name the app gives (User-Agent)';
  @override
  String get userAgentBody => 'Some providers give what they give by the app that asks. Novra’s own panel needs no other name.';
  @override
  String get userAgentOwn => 'Another name';
  @override
  String get share => 'Share on this network';
  @override
  String get shareBody => 'Other devices on this Wi-Fi, or on this phone\'s hotspot, can go through the tunnel by these proxies, with the name and password below.';
  @override
  String get shareWhere => 'Set on the other device';
  @override
  String get shareNoNetwork => 'This phone is on no Wi-Fi and makes no hotspot.';
  @override
  String get shareNext => 'Taken at the next connection.';
  @override
  String get newPassword => 'Make a new password';
  @override
  String get userName => 'User name';
  @override
  String get password => 'Password';
  @override
  String get copied => 'Copied';
  @override
  String get on => 'On';
  @override
  String get backup => 'Backup';
  @override
  String get backupSummary => 'The servers and the settings, in a file';
  @override
  String get backupBody => 'A backup holds every server, the subscriptions they came from, and the settings: to keep, or to take to another phone.';
  @override
  String get exportBackup => 'Save a backup';
  @override
  String get importBackup => 'Take a backup';
  @override
  String get backupBeside => 'Beside the servers here';
  @override
  String get backupInPlace => 'In place of the servers here';
  @override
  String get backupSaved => 'Backup saved.';
  @override
  String backupTaken(int n) => 'Taken: ${serversCount(n)}.';
  @override
  String get backupSecret => 'A backup holds the servers’ keys, as their links do: keep it to yourself.';
  @override
  String get savedInDownloads => 'In the Downloads folder';
  @override
  String get noFiles => 'There is no way to pick a file here.';
  @override
  String get reset => 'Reset';
  @override
  String get resetBody => 'Put back as it was first, each on its own.';
  @override
  String get resetServers => 'Delete every server';
  @override
  String get resetServersBody => 'And the subscriptions; the one in use stays';
  @override
  String get resetServersQuestion => 'Delete every server and subscription?';
  @override
  String get resetRouting => 'Routing rules';
  @override
  String get resetRoutingBody => 'As a new install has them';
  @override
  String get resetRoutingQuestion => 'Put the routing rules back as they were first?';
  @override
  String get resetGeo => 'Geo lists';
  @override
  String get resetGeoBody => 'Those that came with Novra, in place of those downloaded';
  @override
  String get resetGeoQuestion => 'Take the downloaded lists away?';
  @override
  String get resetDns => 'DNS';
  @override
  String get resetDnsBody => 'Through the tunnel, and over DNS, as they came';
  @override
  String get resetDnsQuestion => 'Put the DNS settings back as they came?';
  @override
  String get resetDone => 'Done.';
  @override
  String get novraOnline => 'Novra on the web and Telegram';
  @override
  String get website => 'Website';
  @override
  String get websiteBody => 'Guides and more about Novra';
  @override
  String get telegramChannel => 'Channel';
  @override
  String get telegramChannelBody => 'News and new versions';
  @override
  String get telegramGroup => 'Group';
  @override
  String get telegramGroupBody => 'Questions and help';
  @override
  String get disclaimer => 'Novra gives no servers of its own, and collects nothing of what you do. The servers you add are yours, or your provider’s.';


  @override
  String get autoConnect => 'Automatic connection';
  @override
  String autoConnecting(String server) => 'The best was $server: connecting to it.';
  @override
  String get autoNoneAnswered => 'No server of this subscription answered.';


  @override
  String get appearance => 'Appearance';
  @override
  String get appearanceSystem => 'Like the phone';
  @override
  String get appearanceLight => 'Light';
  @override
  String get appearanceDark => 'Dark';


  @override
  String get logLevel => 'Log level';
  @override
  String get logLevelDebugHelp => 'Everything, to find out why';
  @override
  String get logLevelInfoHelp => 'What happens (default)';
  @override
  String get logLevelWarnHelp => 'Only what goes wrong';
  @override
  String get logLevelErrorHelp => 'Only failures';
  @override
  String get logLevelNoneHelp => 'Nothing';


  @override
  String get vpnTakenOther => 'Another VPN took Novra\'s place. Close it and connect again.';
  @override
  String get vpnTakenOff => 'Novra\'s VPN was turned off on the phone.';
  @override
  String get phoneVpnSettings => 'The phone\'s VPN settings';

  @override
  String get steadyMoved => 'Some of this server\'s ways are cut off seconds after they connect on this network; another way carries the connection.';
  @override
  String get steadyNot => 'This server\'s ways do not hold on this network: each is cut off seconds after it connects. The network may be blocking the server\'s address.';
  @override
  String get stalled => "No data gets through";

  @override
  String get stalledHint => "a new connection is being made";

  @override
  String get silentOutside =>
      'The network inside the country works, but the way out of it is closed. Novra goes on trying.';

  @override
  String get silentAll => 'Nothing on the network answers. Novra goes on trying.';


  @override
  String get cdnTitle => 'Clean IPs';
  @override
  String get cdnBody => 'Where a CDN\'s usual addresses are blocked, others of its often are not. Ways through a CDN try these first, and still ask for their server\'s name.';
  @override
  String get cdnYours => 'Your addresses';
  @override
  String get cdnNoneYet => 'None yet: add some that work on your network, or find them below.';
  @override
  String get cdnAdd => 'Add addresses';
  @override
  String get cdnAddHint => '104.16.0.1 or 172.64.0.1:2053; several with spaces between';
  @override
  String cdnBad(String address) => '\u2066$address\u2069 is not an IP address, alone or with a port.';
  @override
  String get cdnFind => 'Find clean IPs';
  @override
  String get cdnFindBody => 'From this network, a few hundred of Cloudflare\'s addresses are tried with the names of sites that networks let through, so this works where your server\'s name is blocked too. Then your server\'s CDN way is carried through the fastest, in each of its forms. Those that carry it are added to your addresses. It takes about a minute.';
  @override
  String get cdnStart => 'Start the search';
  @override
  String cdnChecking(int done, int total) => 'Carrying the way through the fastest: ${number('$done')} of ${number('$total')}.';
  @override
  String cdnAdded(int n) => n == 1 ? 'One address carries the way; it is now first among yours.' : '${number('$n')} addresses carry the way; they are now first among yours.';
  @override
  String get cdnNoneFound => 'No address carried the way from this network. Try again, or search other ranges.';
  @override
  String get cdnRanges => 'Where to search';
  @override
  String get cdnRangesHint => 'Ranges such as 104.16.0.0/13; Cloudflare\'s if empty';
  @override
  String get cdnServer => 'Server';
  @override
  String get cdnNoWay => 'None of your servers has a way through a CDN.';
  @override
  String get cdnWorks => 'Carries the way';
  @override
  String cdnSummary(int n) => n == 0 ? 'None yet' : n == 1 ? 'One address' : '${number('$n')} addresses';
  @override
  String get cdnStartTitle => 'How CDN/TLS ways begin';
  @override
  String get cdnStartBody => 'Some networks stop connections to a CDN, or over TLS to a server itself, by the name they show. When the app sees that, it shows the network another name in the server\'s place. Nothing has to be changed here: what your server gives, or what comes with the app, is used until you set your own.';
  @override
  String cdnFrom(String source) => switch (source) {
        'user' => 'Set by you',
        'panel' => 'From your server',
        _ => 'Comes with the app',
      };
  @override
  String get cdnNames => 'Names that are shown';
  @override
  String get cdnNamesBody => 'One on each line, in the order they are tried: well known sites behind Cloudflare that open on your network. Empty: automatic.';
  @override
  String cdnBadName(String name) => '\u2066$name\u2069 is not a site\'s name.';
  @override
  String get cdnTtl => 'How far the other name goes (TTL)';
  @override
  String get cdnTtlAuto => 'Measured by the app';
  @override
  String get cdnTtlBody => 'It has to pass the filter and not reach the CDN. A number from 1 to 64; empty: automatic. To a server itself it is always automatic.';
  @override
  String get cdnTwo => 'Forms in two parts';
  @override
  String get cdnSplit => 'Cut after how many bytes (split)';
  @override
  String get cdnSplitBody => 'How many bytes go in the first packet: a filter that goes by it cannot tell from so few that this is TLS. A number from 1 to 4; empty: automatic.';
  @override
  String get cdnRecord => 'Size of the first record (records)';
  @override
  String get cdnRecordBody => 'How many bytes of the first message go in the first of the two TLS records. The server\'s name is never cut. A number from 1 to 64; empty: automatic.';
  @override
  String get cdnForms => 'Forms, in the order they are tried';
  @override
  String get cdnFormsBody => 'Those that hide the server\'s name (behind another name, an urgent byte, and the three in two parts) are tried only where the network stopped a connection that showed it.';
  @override
  String get cdnNoForm => 'At least one form has to stay on.';
  @override
  String get cdnAutomatic => 'Back to automatic';
  @override
  String get cdnStops => 'This network stops connections by the name they show.';
  @override
  String cdnShown(String name) => 'Shown in its place now: \u2066$name\u2069';
  @override
  String get cdnNoDecoys => 'This system cannot send a message that only the network sees, so no other name is shown from it.';
  @override
  String get cdnNoDisorder => 'The form «${form('disorder')}» cannot be sent from this system; it is passed over here.';
  @override
  String get cdnGiven => 'Tried after yours.';
  @override
  String get warpSearchTitle => 'Where WARP is looked for';
  @override
  String get warpSearchBody => 'Many networks block some of WARP\'s addresses, or stop a connection to it after its first packets. The app goes through these lists until a way really carries data, and remembers that way for the network. Nothing has to be changed here. What you set takes the place of the app\'s own list, and no server can change it.';
  @override
  String get warpAddresses => 'Addresses';
  @override
  String get warpAddressesBody => 'One on each line: an address, one with its port, or a range such as 162.159.199.0/24. Empty: automatic.';
  @override
  String get warpPorts => 'Ports';
  @override
  String get warpPortsBody => 'Numbers from 1 to 65535, in the order they are tried. Empty: automatic.';
  @override
  String get warpInside => 'Checking the tunnel';
  @override
  String get warpFill => 'Trial download from';
  @override
  String get warpFillBody => 'Each time WARP connects, 64 KB are downloaded from this server through the tunnel, to see that it really carries data. The server has to answer as Cloudflare\'s speed test does. Empty: automatic.';
  @override
  String get warpResolvers => 'Resolvers';
  @override
  String get warpResolversBody => 'The IP addresses of resolvers that are asked through the tunnel, one on each line. Empty: automatic.';
  @override
  String get warpDevice => 'Registering the device';
  @override
  String get warpApi => 'Cloudflare\'s API';
  @override
  String get warpApiBody => 'The name it is reached by, or name@address to reach it at an address of your choice. One on each line, in the order they are tried. Empty: automatic.';
  @override
  String warpBad(String text) => '\u2066$text\u2069 cannot be used here.';


  @override
  String get support => 'Get help';

}

class SFa extends S {
  const SFa();

  @override
  String get home => 'خانه';
  @override
  String get settings => 'تنظیمات';
  @override
  String get log => 'گزارش';

  @override
  String state(EngineState s) => switch (s) {
        EngineState.idle => 'وصل نیست',
        EngineState.connecting => 'در حال وصل شدن',
        EngineState.connected => 'وصل است',
        EngineState.reconnecting => 'دوباره وصل می‌شود',
        EngineState.disconnecting => 'در حال قطع شدن',
        EngineState.failed => 'وصل نشد',
      };
  @override
  String get connect => 'وصل شو';
  @override
  String get disconnect => 'قطع کن';
  @override
  String get cancel => 'انصراف';
  @override
  String get thisPhone => onDesktop ? 'این کامپیوتر' : 'این گوشی';
  @override
  String get internet => 'اینترنت';
  @override
  String get sent => 'ارسال';
  @override
  String get received => 'دریافت';
  @override
  String direct(String n) => '$n مقصد مستقیم';
  @override
  String blocked(String n) => '$n مقصد ردشده';
  @override
  String get vpnDenied => 'Novra برای کار کردن باید اجازه‌ی ساختن VPN روی این گوشی را داشته باشد.';
  @override
  String get waitingTitle => 'در انتظار موتور';
  @override
  String get noEngine =>
      'موتور Novra به شکل سرویسِ این کامپیوتر اجرا می‌شود و الان اجرا نیست. بعد از نصب، با روشن شدن کامپیوتر خودش شروع می‌شود؛ برای شروعش همین حالا:';
  @override
  String get notAllowed =>
      'موتور به کاربرهای گروه novra جواب می‌دهد و این کاربر هنوز عضو آن نیست. برای عضو شدن (لازم نیست دوباره وارد شوی):';
  @override
  String get engineError => 'موتور آن‌طور که باید جواب نداد:';
  @override
  String get tryAgain => 'دوباره امتحان کن';
  @override
  String get noEngineHere => 'موتور Novra به شکل سرویسِ این کامپیوتر اجرا می‌شود و هنوز نصب نشده یا روشن نیست. نصبش یک بار رمز کامپیوتر را می‌خواهد.';
  @override
  String get installEngine => 'نصب موتور';
  @override
  String get updateEngine => 'به‌روزرسانی موتور';
  @override
  String get connectionMode => 'حالت اتصال';
  @override
  String get modeVpn => 'VPN';
  @override
  String get modeVpnBody => 'همه‌ی برنامه‌های کامپیوتر از تونل می‌روند.';
  @override
  String get modeProxy => 'پراکسی';
  @override
  String get engineBehind => 'موتوری که با این برنامه آمده، از موتوری که روی کامپیوتر کار می‌کند تازه‌تر است.';
  @override
  String get modeProxyBody => systemProxyHere
      ? 'مرورگرها و برنامه‌هایی که از تنظیمات پراکسیِ سیستم پیروی می‌کنند از تونل می‌روند؛ بقیه مثل قبل.'
      : 'برنامه‌هایی که روی پراکسیِ 127.0.0.1:1080 (SOCKS5) تنظیم شده‌اند از تونل می‌روند.';
  @override
  String get engineGone => 'موتور جواب نمی‌دهد؛ چند ثانیه‌ی دیگر دوباره امتحان می‌شود.';
  @override
  String stage(String type) => stageWithForm(type, _stagesFa, _formsFa);
  @override
  String form(String form) => _formsFa[form] ?? form;
  @override
  String alsoTrying(int n) => '${number('$n')} راه دیگر هم کنارش امتحان می‌شود.';
  @override
  String extraWays(int n, {required bool split}) =>
      split ? 'هم‌زمان روی ${number('${n + 1}')} راه.' : '${number('$n')} راه دیگر آماده نگه داشته می‌شود.';
  @override
  String accountLeft(String left, String quota) => '$left از $quota باقی مانده';
  @override
  String accountUsed(String used) => '$used مصرف شده';
  @override
  String accountUntil(String date, int days) => 'تا $date، ${number('$days')} روز مانده';
  @override
  String get accountEnded => 'زمانش تمام شده است';
  @override
  String refusal(String reason) => switch (reason) {
        'expired' => 'زمان این اشتراک تمام شده است. از کسی که لینک را به تو داده بخواه تمدیدش کند.',
        'used_up' => 'حجم این اشتراک تمام شده است. از کسی که لینک را به تو داده بخواه حجم بیشتری بدهد.',
        'disabled' => 'این اشتراک خاموش شده است. با کسی که لینک را به تو داده تماس بگیر.',
        'too_many_devices' => 'به اندازه‌ای که این اشتراک اجازه می‌دهد دستگاه وصل است. یکی را قطع کن، یا از کسی که لینک را به تو داده بیشتر بخواه.',
        'device_blocked' => 'این دستگاه برای این اشتراک مسدود شده است. با کسی که لینک را به تو داده تماس بگیر.',
        _ => 'سرور این اشتراک را راه نداد.',
      };
  @override
  String date(DateTime day) {
    final j = toJalali(day.year, day.month, day.day);
    return '${number('${j.day}')} ${jalaliMonths[j.month - 1]} ${number('${j.year}')}';
  }

  @override
  String get pasteLink => 'چسباندن لینک';
  @override
  String get linkHint => 'novra://… یا https://…';
  @override
  String get add => 'افزودن';
  @override
  String get badLink => 'این یک لینک novra:// خوانا نیست.';
  @override
  String get warpTitle => 'ساختن پروفایل WARP';
  @override
  String get warpBody =>
      'یک دستگاه تازه نزد Cloudflare WARP ثبت می‌شود و پروفایلش روی همین ${onDesktop ? 'کامپیوتر' : 'گوشی'} می‌ماند. با ادامه دادن، شرایط استفاده‌ی Cloudflare برای WARP را می‌پذیری.';
  @override
  String get make => 'بساز';
  @override
  String get makingWarp => 'در حال ثبت نزد Cloudflare…';
  @override
  String get copyLink => 'کپی لینک';
  @override
  String get linkCopied => 'لینک کپی شد';
  @override
  String get linkIsSecret => 'کلیدهای این پروفایل داخل لینک است. فقط به کسی بده که باید از آن استفاده کند.';
  @override
  String get delete => 'حذف';
  @override
  String deleteQuestion(String name) => '«$name» حذف شود؟';
  @override
  String get used => 'در حال استفاده';
  @override
  String added(String name) => '«$name» افزوده شد';

  @override
  String get showQr => 'نمایش کد QR';
  @override
  String get qrBody => 'با Novra روی گوشی دیگری اسکنش کن. کلیدهای این پروفایل داخل آن است؛ فقط به کسی نشانش بده که باید از آن استفاده کند.';
  @override
  String get qrTooLong => 'لینک این پروفایل برای یک کد QR بیش از حد بلند است. به جایش لینک را کپی کن.';
  @override
  String get close => 'بستن';
  @override
  String get scanQr => 'اسکن کد QR';
  @override
  String get qrFromPicture => 'از روی عکس';
  @override
  String get scanPrompt => 'کد QR پروفایل Novra را داخل کادر بگیر';
  @override
  String get noCamera => 'Novra اجازه‌ی استفاده از دوربین را ندارد. در تنظیمات گوشی اجازه بده، یا کد QR را از روی عکس بخوان.';
  @override
  String get noQrInPicture => 'در این عکس کد QR خوانده نشد.';
  @override
  String get noPictures => 'روی این گوشی برنامه‌ای برای انتخاب عکس نیست.';
  @override
  String get notANovraQr => 'این کد QR لینک novra:// ندارد.';

  @override
  String get findResolvers => 'یافتن ریزالور';
  @override
  String get findResolversBody =>
      'Novra از همین شبکه ریزالورهای این پروفایل و فهرست‌های عمومی را امتحان می‌کند و آن‌هایی را که تونلش را می‌رسانند نگه می‌دارد. آن‌هایی که پیدا شوند در پروفایل اول قرار می‌گیرند.';
  @override
  String searchProgress(int done, int total, int found) => total == 0
      ? 'در حال شروع…'
      : '${number('$done')} از ${number('$total')} امتحان شد، ${number('$found')} پیدا شد.';
  @override
  String searchFound(int n) => '${number('$n')} ریزالور پیدا شد و از این به بعد اول در پروفایل است.';
  @override
  String get searchFailed => 'از این شبکه ریزالوری پیدا نشد که تونل را برساند. شاید سرورش خاموش باشد یا دامنه‌اش مسدود شده باشد.';
  @override
  String get searchStopped => 'جستجو متوقف شد.';
  @override
  String get searchBusy => 'یک جستجوی دیگر در جریان است.';
  @override
  String get searchOwn => 'ریزالور خودت: اول همین امتحان می‌شود';
  @override
  String get searchAddAndAgain => 'افزودن و جست‌وجوی دوباره';
  @override
  String get serviceLocal => 'خود شبکه';
  @override
  String dnsService(String name) => 'سرویس: $name';
  @override
  String dnsBanned(int minutes) =>
      'وقتی بقیه جواب می‌دهند ساکت شد؛ ظاهراً مسدود کرده. ${number('$minutes')} دقیقه از آن نمی‌پرسیم';
  @override
  String get stop => 'توقف';
  @override
  String millis(int n) => '${number('$n')} میلی‌ثانیه';

  @override
  String get apps => 'برنامه‌ها';
  @override
  String get appsTitle => 'برنامه‌هایی که از Novra استفاده می‌کنند';
  @override
  String appsMode(AppsMode mode) => switch (mode) {
        AppsMode.all => 'همه‌ی برنامه‌ها',
        AppsMode.only => 'فقط برنامه‌های انتخاب‌شده',
        AppsMode.except => 'همه به‌جز برنامه‌های انتخاب‌شده',
      };
  @override
  String appsSummary(AppsMode mode, int chosen) => switch (mode) {
        AppsMode.all => 'همه‌ی برنامه‌ها از Novra رد می‌شوند.',
        AppsMode.only when chosen == 0 => 'هنوز برنامه‌ای انتخاب نشده، پس همه‌ی برنامه‌ها از Novra رد می‌شوند.',
        AppsMode.only => 'فقط ${number('$chosen')} برنامه از Novra رد می‌شود.',
        AppsMode.except => 'همه‌ی برنامه‌ها به‌جز ${number('$chosen')} برنامه از Novra رد می‌شوند.',
      };
  @override
  String get appsNoneChosen => 'اگر برنامه‌ای انتخاب نشود، همه‌ی برنامه‌ها از Novra رد می‌شوند.';
  @override
  String get searchApps => 'جستجوی برنامه';
  @override
  String get noApps => 'برنامه‌ای پیدا نشد.';
  @override
  String? appHint(String package) => switch (package) {
        'com.google.android.gms' => 'اعلان‌های بسیاری از برنامه‌ها را می‌رساند',
        'com.android.vending' => 'برنامه‌ها را دانلود و به‌روز می‌کند',
        'com.android.providers.downloads' => 'آنچه برنامه‌ها برای دانلود به اندروید می‌سپارند',
        _ => null,
      };

  @override
  String get orderOfWays => 'راه‌ها';
  @override
  String get orderBody =>
      'روی هر راه بزنید تا روشن یا خاموش شود، و با نقطه‌هایش بکشید تا ترتیبش عوض شود. Novra راه‌های روشن را به همین ترتیب امتحان می‌کند، و راهی که در یک شبکه وصل شده، آن‌جا اول می‌آید.';
  @override
  String get wayOn => 'امتحان شود';
  @override
  String get oneWayOn => 'دست‌کم یک راه باید روشن بماند.';
  @override
  String get moveUp => 'بالاتر';
  @override
  String get moveDown => 'پایین‌تر';
  @override
  String get dragToOrder => 'برای جابه‌جایی بکشید';
  @override
  String get save => 'ذخیره';

  @override
  String get warpQrNote =>
      'این یک دستگاه WARP است و دو گوشی نمی‌توانند هم‌زمان از آن استفاده کنند. برای گوشی دیگر یک پروفایل WARP تازه بساز و همان را بفرست.';
  @override
  String get searchZoneNote => 'هر ریزالوری که امتحان می‌شود دامنه‌ی تونل را می‌بیند.';

  @override
  String get speedTest => 'سنجش سرعت';
  @override
  String get fasterWay => 'راه سریع‌تر';
  @override
  String get start => 'شروع';
  @override
  String get again => 'دوباره';
  @override
  String get failed => 'نشد';
  @override
  String get speedTitle => 'سرعت از داخل تونل';
  @override
  String get speedBody =>
      'زمان یک درخواست کوچک را می‌سنجد، بعد تا ۸ ثانیه دانلود و تا ۶ ثانیه آپلود می‌کند، از داخل تونل و با سرور سنجش سرعت Cloudflare. حداکثر ۹۰ مگابایت داده مصرف می‌کند.';
  @override
  String get speedWorking => 'در حال سنجش… حدود ۲۰ ثانیه.';
  @override
  String get download => 'دانلود';
  @override
  String get upload => 'آپلود';
  @override
  String get latency => 'تأخیر';
  @override
  String mbit(int bps) => '${megabits(bps)} مگابیت بر ثانیه';
  @override
  String speedMoved(String bytes, String colo) =>
      colo.isEmpty ? 'مصرف داده: $bytes.' : 'مصرف داده: $bytes. مرکز داده‌ی Cloudflare: $colo.';
  @override
  String get fasterTitle => 'راه سریع‌تر به WARP';
  @override
  String get fasterBody =>
      'Novra می‌سنجد WARP از راهی که الان وصل است و از نشانی‌های دیگرش با چه سرعتی جواب می‌دهد، و اگر یکی به‌روشنی زودتر جواب بدهد به آن می‌رود. آنچه از تونل باز است آن موقع از نو شروع می‌شود. تا نیم دقیقه طول می‌کشد.';
  @override
  String get fasterWorking => 'در حال سنجش… تا نیم دقیقه.';
  @override
  String fasterMoved(int fromMs, int toMs) => fromMs == 0
      ? 'به راهی رفت که WARP از آن در ${millis(toMs)} جواب می‌دهد.'
      : 'به راه سریع‌تری رفت: WARP به‌جای ${millis(fromMs)} در ${millis(toMs)} جواب می‌دهد.';
  @override
  String fasterNotUsed(int ms) =>
      'یک راه سریع‌تر جواب داد (${millis(ms)})، ولی اتصال از آن برقرار نشد. همان راه قبلی می‌ماند.';
  @override
  String fasterNone(int tried) => 'هیچ‌کدام از ${number('$tried')} راه دیگر جواب نداد. همان راه قبلی می‌ماند.';
  @override
  String fasterStayed(int ms, int tried, int answered) =>
      'راهی که وصل است سریع‌ترین است: WARP در ${millis(ms)} جواب می‌دهد. ${number('$answered')} از ${number('$tried')} راه دیگر جواب دادند و هیچ‌کدام به‌روشنی زودتر نبود.';
  @override
  String get compareAgain => 'برای مقایسه، سرعت را دوباره بسنج.';

  @override
  String get off => 'خاموش';
  @override
  String get otherCountry => 'کشوری دیگر';
  @override
  String get countryCodeHint => 'کد دوحرفی‌اش، مثلاً de';
  @override
  String get noSuchCountry => 'برای این کد فهرستی نیست.';
  @override
  String countryName(String code) => _countriesFa[code] ?? code.toUpperCase();
  @override
  String get xrayHint => '{"routing": {"rules": [ … ]}}';
  @override
  String xrayOutbound(String tag) => 'آنچه به «$tag» می‌رود';
  @override
  String get connectedProfile => 'پروفایلی که وصل است';
  @override
  String get importNow => 'وارد کن';
  @override
  String rulesImported(int n) => '${number('$n')} قاعده وارد شد.';
  @override
  String get differently => 'آنچه Novra جور دیگری انجام می‌دهد:';
  @override
  String get notXray => 'این پیکربندی Xray نیست، یا خوانده نمی‌شود.';
  @override
  String get nextConnection => 'از اتصال بعدی اثر می‌کند.';
  @override
  String get language => 'زبان';
  @override
  String get systemLanguage => onDesktop ? 'زبان سیستم' : 'زبان گوشی';
  @override
  String get about => 'درباره';
  @override
  String get aboutBody =>
      'Novra نرم‌افزار آزاد است، با مجوز GNU Affero General Public License نسخه‌ی ۳ یا بالاتر. چیزی درباره‌ی تو به جایی نمی‌فرستد.';
  @override
  String get version => 'نسخه';
  @override
  String get engine => 'موتور';
  @override
  String get checkUpdate => 'بررسی به‌روزرسانی';
  @override
  String get details => 'جزئیات';
  @override
  String get upToDate => 'این تازه‌ترین نسخه است.';
  @override
  String newVersion(String version) => 'نسخه‌ی $version آمده است.';
  @override
  String get getUpdate => 'دریافت';
  @override
  String get updateFromSubscription => 'به‌روزرسانی از اشتراک';
  @override
  String get subscriptionChanged => 'به‌روز شد: راه‌های تازه از اتصال بعدی به کار می‌روند.';
  @override
  String get subscriptionSame => 'از قبل به‌روز بود.';
  @override
  String get experimental => 'آزمایشی';
  @override
  String get masqueConnections => 'چند اتصال برای WARP با HTTP/2';
  @override
  String get masqueConnectionsBody =>
      'تونل WARP با MASQUE (HTTP/2) را روی این تعداد اتصال TCP پخش می‌کند، که در شبکه‌ای که سرعت هر اتصال را پایین می‌آورد می‌تواند کمک کند. ممکن است Cloudflare فقط یک اتصال نگه دارد؛ آن وقت روی یکی می‌ماند. از اتصال بعدی اثر می‌کند.';
  @override
  String get sendReports => 'ارسال گزارش اتصال';
  @override
  String get sendReportsBody =>
      'سرور می‌فهمد کدام راه‌هایش روی شبکهٔ موبایل شما کار کرد. هرگز نشانی شما یا آنچه باز می‌کنید را نه.';
  @override
  String get waysHeading => 'راه‌ها به سرور نورا';
  @override
  String get waysBody => 'وقتی سرور نورا چند راه ورود دارد (TLS، QUIC، reality…)، اتصال به آن چطور برده شود. از اتصال بعدی اثر می‌کند.';
  @override
  String get waysOne => 'یکی';
  @override
  String get waysStandby => 'آماده';
  @override
  String get waysSplit => 'تقسیم';
  @override
  String get waysOneBody => 'هر بار یک راه. اگر از کار بیفتد، راه دیگری پیدا می‌شود که چند ثانیه طول می‌کشد.';
  @override
  String get waysStandbyBody =>
      'یک راه دیگر آماده نگه داشته می‌شود و اگر راهِ در کار از کار بیفتد، همان لحظه جایش را می‌گیرد. کمی داده و باتری بیشتر مصرف می‌کند.';
  @override
  String get waysSplitBody =>
      'ترافیک هم‌زمان روی چند راه می‌رود: در بعضی شبکه‌ها سریع‌تر است، و با از کار افتادن یک راه چیزی نمی‌ایستد. باتری بیشتری مصرف می‌کند.';
  @override
  String get waysMost => 'چند راه هم‌زمان';
  @override
  String get lanesTitle => "اتصال‌های هم‌زمان به سرور";
  @override
  String get lanesBody => "هر کدام بخشی از آنچه برنامه‌ها باز می‌کنند را می‌برد و هر اتصال تازه روی کم‌کارترینشان می‌رود؛ این‌طوری صفحه‌ای که باز می‌کنید پشت یک دانلود منتظر نمی‌ماند. اتصال بیشتر، کمی باتری بیشتر.";
  @override
  String get renewTitle => "تازه کردن اتصال‌ها";
  @override
  String get renewBody => "هر اتصال حدود هر نیم ساعت، یا بعد از حدود یک گیگابایت، بی‌وقفه با اتصالی تازه عوض می‌شود: اتصالی که ساعت‌ها بماند را سانسورچی راحت‌تر تشخیص می‌دهد. سرور نورا ۰٫۳۳ یا تازه‌تر لازم است.";
  @override
  String get learnTitle => "یاد گرفتن حد هر شبکه";
  @override
  String get learnBody => "بعضی شبکه‌ها هر اتصال را بعد از مقداری داده یا چند ثانیه بی‌صدا قطع می‌کنند. برنامه این حد را برای هر شبکه یاد می‌گیرد و از آن به بعد هر اتصال پیش از رسیدن به آن، بی‌وقفه با اتصالی تازه عوض می‌شود. جایی که چیزی قطع نمی‌شود، هیچ چیز عوض نمی‌شود.";
  @override
  String get firstsTitle => "بسته‌ی اول راه‌های UDP";
  @override
  String get firstsBody => "فیلتر بعضی شبکه‌ها هر جریان UDP را از روی بسته‌های اولش می‌شناسد، و آنچه رد می‌شود برای هر اپراتور فرق دارد. آنچه اینجا بنویسید پیش از بسته‌های راه‌های QUIC و XHTTP روی HTTP/\u20603 می‌رود، روی هر شبکه‌ای و به‌جای آنچه سرور می‌دهد. جایی که نه اینجا چیزی نوشته شده و نه در سرور، این راه‌ها نیستند.";
  @override
  String get firstsFromServer => "همان که سرور می‌دهد";
  @override
  String get firstsTurns => "تا چهار شروع. به هر کدام دو ثانیه فرصت داده می‌شود و بعد نوبت بعدی است؛ آن که جواب بگیرد دفعه‌ی بعد اول می‌رود.";
  @override
  String firstsPackets(int n) => '${number('$n')} بسته';
  @override
  String firstsOne(String n) => "شروع $n";
  @override
  String get firstsName => "نام";
  @override
  String get firstsNameBody => "گزارش‌ها با همین نام می‌گویند کدام جواب گرفت.";
  @override
  String firstsPacket(String n) => "بسته‌ی $n";
  @override
  String get firstsAddPacket => "افزودن بسته";
  @override
  String firstsDropPacket(String n) => "حذف بسته‌ی $n";
  @override
  String get firstsAdd => "افزودن شروع دیگر";
  @override
  String get firstsLanguage => "هر بسته چطور نوشته می‌شود";
  @override
  String get firstsLanguageBody => "همان زبان Xray (‏noise از نوع exp) و AmneziaWG (‏I1 تا I5)؛ متن‌های آن‌ها بی‌تغییر کار می‌کند. یک تا سه بسته، هر کدام حداکثر ۱۲۵۰ بایت، و هر بار از نو ساخته می‌شود.";
  @override
  List<(String, String)> get firstsParts => const [
        ('<b 0d0a>', "همین بایت‌ها، به‌صورت هگز، با 0x یا بی آن"),
        ('<r\u00a024>, <r\u00a010-20>', "این تعداد بایت تصادفی"),
        ('<rc 5>', "حرف تصادفی، a-z و A-Z"),
        ('<rd 5>', "رقم تصادفی"),
        ('<t>', "زمان، در ۴ بایت"),
        ('<c>', "شمارنده، در ۴ بایت"),
        ('<n>', "۸ بایت تصادفی"),
      ];
  @override
  String firstsAt(String n, String what) => "نویسه‌ی $n: $what";
  @override
  String firstsWrongWhat(String what, String found) => switch (what) {
        'outside' => "«$found» بیرون از < و > است",
        'open' => "بعد از «$found» علامت > نیست",
        'part' => "جزء «$found» نداریم؛ فقط b، r، rc، rd، t، c و n",
        'hex' => "«$found» جفت‌جفت رقم هگز نیست",
        'count' => "«$found» نه عدد است و نه دو عدد مثل 5-10",
        'more' => "«$found» اینجا اضافی است: t، c و n چیزی نمی‌گیرند",
        'empty' => "بسته خالی است",
        'long' => "تا $found بایت می‌شود؛ هر بسته حداکثر ۱۲۵۰ بایت است",
        'name' => "«$found» نام نمی‌شود: تا ۲۴ حرف، رقم، فاصله، نقطه، _ و -",
        'twice' => "دو شروع نام «$found» دارند",
        'packets' => "هر شروع یک تا سه بسته دارد",
        'many' => "برای هر شبکه حداکثر چهار شروع",
        _ => what,
      };
  @override
  String get checkWaysTitle => "هر از گاهی راه‌های دیگر را امتحان کن";
  @override
  String get checkWaysBody => "وقتی وصل است، هر ۲۰ تا ۳۰ دقیقه برنامه یکی دو راه دیگرش را لحظه‌ای امتحان می‌کند (چند کیلوبایت)، تا بداند وقتی راه فعلی قطع شد کدام‌ها اینجا کار می‌کنند. وقتی صرفه‌جویی باتری یا صرفه‌جویی داده روشن است، نه.";
  @override
  String get phoneBrowserTitle => "WebRTC با مرورگر گوشی";
  @override
  String get phoneBrowserBody => "راه‌های WebRTC کانالشان را با مرورگر خود گوشی (WebView آن) باز می‌کنند: آن وقت هر بسته‌شان مال خود مرورگر است، نه تقلیدی از آن. اگر خاموش باشد، خود برنامه بازشان می‌کند.";

  @override
  String get dnsHeading => 'تونل DNS';
  @override
  String get dnsTitle => 'ریزالورها و نوع رکورد';
  @override
  String dnsSummary(int yours, bool replace, String record) {
    final whose = switch ((yours, replace)) {
      (0, _) => 'ریزالورهای خود پروفایل‌ها',
      (_, true) => '${number('$yours')} ریزالور شما، به‌جای ریزالورهای پروفایل‌ها',
      _ => '${number('$yours')} ریزالور شما، کنار ریزالورهای پروفایل‌ها',
    };
    return '$whose · ${dnsRecordName(record)}';
  }
  @override
  String get dnsAuto => 'خودکار';
  @override
  String get dnsBody =>
      'برای همه‌ی پروفایل‌هایی که روی DNS کار می‌کنند. ریزالور درخواست‌های تونل را به سرورش می‌رساند؛ هرچه ریزالورهای بیشتری جواب بدهند، تونل سریع‌تر و پایدارتر است.';
  @override
  String get dnsYours => 'ریزالورهای شما';
  @override
  String get dnsNoneYet => 'هیچ؛ ریزالورهای خود هر پروفایل به کار می‌روند.';
  @override
  String get dnsAdd => 'افزودن ریزالور';
  @override
  String get dnsAddHint => '8.8.8.8، tls://1.1.1.1 یا https://dns.google/dns-query؛ چندتا را با فاصله جدا کنید';
  @override
  String get dnsModeAdd => 'کنار ریزالورهای پروفایل';
  @override
  String get dnsModeReplace => 'به‌جای آن‌ها';
  @override
  String get dnsModeAddBody => 'اول از ریزالورهای شما پرسیده می‌شود و از ریزالورهای خود هر پروفایل هم.';
  @override
  String get dnsModeReplaceBody => 'فقط از ریزالورهای شما پرسیده می‌شود، و از آن‌هایی که جست‌وجو پیدا می‌کند.';
  @override
  String get dnsRecord => 'نوع رکورد';
  @override
  String dnsRecordBody(String record) => switch (record) {
        'txt' => 'بیشترین جا را دارد، و اول از همه همین نوع بسته می‌شود.',
        'aaaa' => 'نصف جای TXT. جایی که TXT بسته است رد می‌شود.',
        'a' => 'یک‌پنجم جای TXT. جایی که فقط آدرس‌ها رد می‌شوند کار می‌کند. سرور باید به‌روز باشد.',
        _ => 'از هر ریزالور با جادارترین نوعی پرسیده می‌شود که از آن رد می‌شود: اول TXT، بعد AAAA، بعد A. آنچه کار می‌کند برای هر شبکه به خاطر سپرده می‌شود.',
      };
  @override
  String get dnsLeftOut => 'کنار گذاشته‌شده';
  @override
  String get dnsLetBackIn => 'دوباره به کار ببر';
  @override
  String get dnsAtOnce => 'ریزالورهایی که اضافه یا کنار گذاشته می‌شوند همان لحظه اثر می‌کنند؛ بقیه از اتصال بعدی.';
  @override
  String get dnsHealth => 'وضعیت ریزالورها';
  @override
  String get dnsHealthNone => 'پروفایلی را که روی DNS کار می‌کند وصل کنید تا وضعیت هر ریزالور را ببینید.';
  @override
  String dnsLine(String record, int rttMs, int lossPct, int sharePct) => [
        if (record.isNotEmpty) '${dnsRecordName(record)}\u200F',
        if (rttMs > 0) millis(rttMs) else 'هنوز جواب نداده',
        '${percent(lossPct)} بی‌جواب',
        '${percent(sharePct)} از درخواست‌ها',
      ].join(' · ');
  @override
  String get dnsResting => 'جواب نمی‌دهد؛ مدتی کنار گذاشته شده';
  @override
  String get dnsItself => 'خود سرور';
  @override
  String dnsItselfLine(String over, int rttMs, int sharePct) => [
        if (over.isNotEmpty) '${over.toUpperCase()}\u200F',
        if (rttMs > 0) millis(rttMs),
        '${percent(sharePct)} از درخواست‌ها',
      ].join(' · ');
  @override
  String get dnsItselfSilent => 'روی این شبکه جواب نمی‌دهد؛ گاهی دوباره پرسیده می‌شود';
  @override
  String get dnsLastOne => 'دست‌کم یک ریزالور باید به کار بماند.';
  @override
  String percent(int n) => '${number('$n')}٪';

  @override
  String get emptyLog => 'هنوز چیزی نیست. کارهایی که موتور هنگام وصل شدن می‌کند این‌جا دیده می‌شود.';
  @override
  String get copyAll => 'کپی همه';
  @override
  String get logCopied => 'گزارش کپی شد';
  @override
  String get saveLog => 'ذخیره در فایل';
  @override
  String get logSaved => 'گزارش ذخیره شد';
  @override
  String get clearLog => "پاک کردن گزارش";
  @override
  String get logCleared => "گزارش پاک شد";

  @override
  String get somethingWrong => 'نشد';

  static const _digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  @override
  String number(String latin) {
    final out = StringBuffer();
    for (final unit in latin.codeUnits) {
      if (unit >= 0x30 && unit <= 0x39) {
        out.write(_digits[unit - 0x30]);
      } else if (unit == 0x2e) {
        out.write('٫'); // the Persian decimal mark
      } else {
        out.writeCharCode(unit);
      }
    }
    return out.toString();
  }

  @override
  String byteUnit(String unit) => switch (unit) {
        'B' => 'بایت',
        'KB' => 'کیلوبایت',
        'MB' => 'مگابایت',
        'GB' => 'گیگابایت',
        _ => 'ترابایت',
      };
  @override
  String get servers => 'سرورها';
  @override
  String viaWay(String way) => 'از راه $way';
  @override
  String get failedHere => 'هیچ‌کدام از راه‌های این سرور روی این شبکه جواب نداد.';
  @override
  String get detailsAndSpeed => 'جزئیات و سنجش سرعت';
  @override
  String get chooseServer => 'انتخاب سرور';
  @override
  String get manageServers => 'مدیریت سرورها';
  @override
  String get serversHint => 'روی هر سرور بزنید تا با آن وصل شوید. برای منوی هر سرور یا هر اشتراک، انگشت را روی آن نگه دارید.';
  @override
  String waysCount(int n) => '${number('$n')} راه';
  @override
  String get addServer => 'افزودن سرور';
  @override
  String leftShort(String amount) => '$amount مانده';
  @override
  String get connection => 'اتصال';
  @override
  String get more => 'بیشتر';
  @override
  String get advanced => 'پیشرفته';
  @override
  String get advancedSummary => 'ریزالورها و نوع رکورد، آزمایشی';
  @override
  String get routingSummary => 'چه چیزی از تونل برود و چه چیزی مستقیم';
  @override
  String rulesCount(int n) => '${number('$n')} قانون';
  @override
  String get aboutAndUpdate => 'درباره و به‌روزرسانی';
  @override
  String get simple => 'ساده';
  @override
  String get advancedJson => 'پیشرفته (JSON)';
  @override
  String get rulesHeading => 'قانون‌ها';
  @override
  String get rulesOrder => 'به ترتیب؛ اولین قانونی که بخورد، تصمیم می‌گیرد.';
  @override
  String get everythingElse => 'هر چیز دیگر';
  @override
  String get addRule => 'افزودن قانون';
  @override
  String get newRule => 'قانون تازه';
  @override
  String get editRule => 'ویرایش قانون';
  @override
  String get whatQuestion => 'چه چیزی؟';
  @override
  String get whatHappens => 'چه شود؟';
  @override
  String kindName(RuleKind kind) => switch (kind) { RuleKind.site => 'سایت یا دامنه', RuleKind.country => 'یک کشور', RuleKind.list => 'فهرست آماده', RuleKind.ip => 'نشانی IP', RuleKind.home => 'شبکه‌ی خانه', RuleKind.torrent => 'تورنت', RuleKind.advanced => 'قانون پیشرفته' };
  @override
  String get homeDetail => 'چاپگر، مودم و دستگاه‌های وای‌فای';
  @override
  String countrySites(String country) => 'سایت‌های $country';
  @override
  String get countryDetail => 'سایت‌ها و نشانی‌های این کشور';
  @override
  String get siteDetail => 'و زیردامنه‌هایش';
  @override
  String andMore(int n) => 'و ${number('$n')} سایت دیگر';
  @override
  String get listDetail => 'فهرست آماده';
  @override
  String get listAds => 'تبلیغات';
  @override
  String get listAdult => 'سایت‌های بزرگسالان';
  @override
  String get ipDetail => 'نشانی‌ها';
  @override
  String get torrentDetail => 'برنامه‌های تورنت';
  @override
  String get advancedDetail => 'در حالت پیشرفته ویرایش می‌شود';
  @override
  String get sitesLabel => 'سایت‌ها';
  @override
  String get sitesHelp => 'زیردامنه‌ها هم حساب می‌شوند. چند سایت را با فاصله جدا کنید.';
  @override
  String get ipsLabel => 'نشانی‌ها';
  @override
  String get ipsHelp => 'مثل 1.2.3.4 یا 10.0.0.0/8؛ چندتا را با فاصله جدا کنید.';
  @override
  String get torrentHelp => 'تورنت از بایت‌های اول هر اتصال شناخته می‌شود.';
  @override
  String get homeHelp => 'شبکه‌ی محلی: مودم، چاپگر و دستگاه‌های خانه یا محل کار.';
  @override
  String get countryLabel => 'کشور';
  @override
  String actionName(RuleAction action, {String server = ''}) => switch (action) { RuleAction.tunnel => 'از تونل', RuleAction.direct => 'مستقیم', RuleAction.block => 'مسدود', RuleAction.server => server.isEmpty ? 'از سروری دیگر' : 'از $server' };
  @override
  String actionBody(RuleAction action) => switch (action) { RuleAction.tunnel => 'از سروری که وصل است', RuleAction.direct => onDesktop ? 'بی‌تونل، با اینترنت خود کامپیوتر' : 'بی‌تونل، با اینترنت خود گوشی', RuleAction.block => 'اصلاً باز نمی‌شود', RuleAction.server => 'هر وقت لازم شد، خودش وصل می‌شود' };
  @override
  String get badSites => 'نام سایت را درست بنویسید، مثل example.com.';
  @override
  String get badAddresses => 'نشانی یا محدوده را درست بنویسید، مثل 1.2.3.0/24.';
  @override
  String get chooseOne => 'یکی را انتخاب کنید.';
  @override
  String get noOtherServer => 'سرور دیگری نیست؛ اول یکی اضافه کنید.';
  @override
  String get tryLabel => 'این سایت از کجا می‌رود؟';
  @override
  String get tryIt => 'بیازما';
  @override
  String byRule(int n, String title) => 'با قانون ${number('$n')} ($title)';
  @override
  String get byOtherwise => 'با «هر چیز دیگر»';
  @override
  String decided(String action, String by) => '$action، $by';
  @override
  String get routingHelpTitle => 'قانون‌ها چطور کار می‌کنند؟';
  @override
  String get routingHelpBody => 'هر بار که برنامه‌ای جایی را باز می‌کند، قانون‌ها از بالا به پایین نگاه می‌شوند و اولین قانونی که بخورد تصمیم می‌گیرد: از تونل، مستقیم، مسدود، یا از سروری دیگر. اگر هیچ قانونی نخورد، «هر چیز دیگر» تصمیم می‌گیرد.\n\nترتیب را با کشیدن دستگیره‌ی کنار هر قانون عوض کنید. برای ویرایش یا حذف، روی قانون بزنید.\n\nمثلاً «سایت‌های ایران، مستقیم» بانک‌ها و سایت‌های داخلی را بی‌تونل باز می‌کند و «تبلیغات، مسدود» جلوی تبلیغ‌ها را می‌گیرد.\n\nبرای دیدن این‌که یک سایت از کجا می‌رود، آن را در «این سایت از کجا می‌رود؟» بنویسید.';
  @override
  String get jsonNote => 'همان قانون‌های حالت ساده، به شکل JSON. هر تغییری این‌جا، در حالت ساده هم دیده می‌شود.';
  @override
  String jsonOk(int n) => 'درست است: ${number('$n')} قانون';
  @override
  String jsonBad(String why) => 'درست نیست: $why';
  @override
  String get notRouting => 'باید یک شیء JSON باشد، مثل { "rules": [ … ] }.';
  @override
  String get formatHelp => 'راهنمای قالب';
  @override
  String get formatHelpBody => 'هر قانون یک شیء است با یکی یا چندتا از این‌ها، و "action" (tunnel، direct یا block) یا "outbound" (شناسه‌ی سروری دیگر):\n\n"domain_suffix": سایت‌ها و زیردامنه‌هایشان\n"domain": نام‌ها، با full:، domain:، keyword:، regexp: یا geosite:\n"ip": نشانی‌ها، محدوده‌ها یا geoip:\n"list": فهرست‌ها، مثل "ir" یا "private"\n"port"، "network" و "protocol"\n\n"default" می‌گوید با هر چیز دیگر چه شود.';
  @override
  String importedToSave(int n) => '${number('$n')} قانون وارد شد. برای نگه داشتن، ذخیره کنید.';
  @override
  String get discardQuestion => 'تغییرهای ذخیره‌نشده کنار گذاشته شوند؟';
  @override
  String get discard => 'کنار بگذار';
  @override
  String get saved => 'ذخیره شد';
  @override
  String get routing => 'مسیریابی';
  @override
  String get noProfilesTitle => 'هنوز سروری نداری';
  @override
  String get noProfilesBody => 'سرور راهی است برای رسیدن به اینترنت. لینک novra:// یا کد QR که به تو داده‌اند را اضافه کن، یا یک WARP رایگان بساز.';
  @override
  String get makeWarp => 'ساختن WARP رایگان';
  @override
  String get importXray => 'وارد کردن از v2rayNG یا Xray';
  @override
  String get importXrayBody => 'پیکربندی Xray یا v2rayNG را بچسبانید، کامل یا فقط بخش مسیریابی‌اش. قانون‌هایش در ویرایشگر جای این قانون‌ها می‌نشینند و تا ذخیره نکنید چیزی عوض نمی‌شود.';
  @override
  String get noProfile => 'هنوز سروری نیست';
  @override
  String get listSeparator => '، ';

  @override
  String get localProfiles => 'افزوده‌شده در اینجا';
  @override
  String serversCount(int n) => '${number('$n')} سرور';
  @override
  String updatedAgo(Duration d) => d.inMinutes < 1 ? 'همین الان به‌روز شد' : d.inMinutes < 60 ? '${number('${d.inMinutes}')} دقیقه پیش به‌روز شد' : d.inHours < 48 ? '${number('${d.inHours}')} ساعت پیش به‌روز شد' : '${number('${d.inDays}')} روز پیش به‌روز شد';
  @override
  String get pingAll => 'پینگ همهٔ سرورها';
  @override
  String get ping => 'پینگ';
  @override
  String milliseconds(int ms) => '$ms ms';
  @override
  String get pingTimeout => 'بی‌پاسخ';

  @override
  String get pingChoked => 'خفه می‌شود';
  @override
  String get pingInUse => 'در حال استفاده';
  @override
  String get pingNoWay => 'راهی روشن نیست';
  @override
  String get pingFailed => 'ناموفق';
  @override
  String get pingSameKind => 'همان نوع';
  @override
  String get sortBy => 'مرتب‌سازی بر اساس';
  @override
  String get sortAdded => 'به ترتیب افزودن';
  @override
  String get sortName => 'نام';
  @override
  String get sortPing => 'پینگ';
  @override
  String get updateSubscriptions => 'به‌روزرسانی همهٔ اشتراک‌ها';
  @override
  String get deleteTimedOut => 'حذف سرورهای بی‌پاسخ';
  @override
  String deleteTimedOutQuestion(int n) => '${number('$n')} سرور به‌موقع پاسخ ندادند. حذف شوند؟';
  @override
  String get editSubscription => 'تنظیمات اشتراک';
  @override
  String get subscriptionName => 'نام';
  @override
  String get subscriptionNameHelp => 'اختیاری: اگر خالی بماند، نامی که ارائه‌دهنده می‌دهد یا نشانی آن.';
  @override
  String get subscriptionAddress => 'نشانی (URL)';
  @override
  String get autoUpdate => 'به‌روزرسانی خودکار';
  @override
  String get autoUpdateOff => 'خاموش';
  @override
  String get autoUpdateFromPanel => 'طبق ارائه‌دهنده';
  @override
  String autoUpdateFromPanelEvery(String every) => 'طبق ارائه‌دهنده ($every)';
  @override
  String everyHours(int n) => 'هر ${number('$n')} ساعت';
  @override
  String get updateNow => 'همین حالا به‌روز شود';
  @override
  String get deleteSubscription => 'حذف اشتراک';
  @override
  String deleteSubscriptionQuestion(String name, int n) => '$name و ${serversCount(n)} آن حذف شوند؟';
  @override
  String get subscriptionGone => 'این اشتراک دیگر وجود ندارد.';
  @override
  String get badPage => 'این نشانی نیست: باید با https:// شروع شود';
  @override
  String connectedOver(String way) => 'وصل از راه $way';
  @override
  String get exitAddress => 'جایی که بیرون می‌آیید';
  @override
  String get askingAddress => 'در حال پرسیدن جای خروج…';
  @override
  String get addressUnknown => 'جای خروج را نشد پرسید.';
  @override
  String get addressNetwork => 'شبکه';
  @override
  String get addressCountry => 'کشور';
  @override
  String get addressPlace => 'شهر';
  @override
  String get addressCoordinates => 'عرض و طول جغرافیایی';
  @override
  String get geoFiles => 'فهرست‌های جغرافیایی';
  @override
  String get geoFilesSummary => 'سایت‌ها و نشانی‌های هر کشور، برای قانون‌ها';
  @override
  String get geoFilesBody => 'قانون‌ها سایت‌ها و نشانی‌های هر کشور، و فهرست‌هایی مثل تبلیغات را از این دو فایل می‌شناسند. نورا آن‌ها را همراه دارد؛ اگر دوباره دانلود شوند، تازه‌ترند.';
  @override
  String get geoSites => 'سایت‌ها (geosite)';
  @override
  String get geoAddresses => 'نشانی‌ها (geoip)';
  @override
  String get geoBuiltIn => 'همراه برنامه';
  @override
  String geoDownloaded(String date) => 'دانلودشده $date';
  @override
  String geoLists(int n) => '${number('$n')} فهرست';
  @override
  String get geoUpdateBoth => 'دانلود دوبارهٔ هر دو';
  @override
  String get geoNext => 'هنگام اتصال از راه تونل و در غیر این صورت مستقیم. قانون‌ها از اتصال بعدی آن‌ها را می‌خوانند.';
  @override
  String get tunnelDns => 'DNS';
  @override
  String get tunnelDnsBody => 'جایی که نام‌هایی که برنامه‌ها می‌پرسند، از راه تونل پرسیده می‌شوند: با HTTPS (DoH) یا TLS (DoT)، تا کسی در مسیر آن‌ها را نخواند.';
  @override
  String get dnsOwn => 'سرورهای خودتان';
  @override
  String get dnsOwnHint => 'https://1.1.1.1/dns-query';
  @override
  String get dnsOwnHelp => 'هر خط یکی، به ترتیب پرسیده می‌شوند: https://… (DoH)، tls://… (DoT)، tcp://… یا udp://… (DoU؛ اگر راه UDP نبرد، با TCP)';
  @override
  String get byDefault => 'پیش‌فرض';
  @override
  String get ipVersion => 'نسخهٔ IP';
  @override
  String get ipv4And6 => 'IPv4 و IPv6';
  @override
  String get ipv4Only => 'فقط IPv4';
  @override
  String get ipv4OnlyBody => 'برای سرورهای بدون IPv6 و برنامه‌هایی که با آن خوب کار نمی‌کنند. IPv6 درون تونل نگه داشته می‌شود تا از کنار آن بیرون نرود.';
  @override
  String get keepTunnel => 'نگه‌داشتن تونل هنگام عوض کردن سرور';
  @override
  String get keepTunnelBody => 'تا سرور دیگر وصل شود، چیزی بیرون از تونل نمی‌رود.';
  @override
  String get alwaysOn => 'VPN همیشه روشن';
  @override
  String get alwaysOnBody => 'تنظیمات VPN گوشی، برای همیشه روشن نگه‌داشتن نورا و بستن هرچه بی آن می‌رود';
  @override
  String get pingSettings => 'پینگ';
  @override
  String secondsShort(int n) => '${number('$n')} ثانیه';
  @override
  String get pingBody => 'پینگ از راه هر سرور، همان‌طور که اتصال می‌کند، یک صفحهٔ کوچک می‌خواهد و می‌گوید پاسخ چقدر طول کشید.';
  @override
  String get pingWait => 'حداکثر صبر';
  @override
  String get pingTogether => 'سرورها هم‌زمان';
  @override
  String get pingPage => 'صفحهٔ درخواستی';
  @override
  String get pingPageHelp => 'خالی: صفحه‌ای که برای همین کار ساخته شده و چیزی برنمی‌گرداند.';
  @override
  String get subscriptionsSettings => 'اشتراک‌ها';
  @override
  String get subscriptionsSettingsSummary => 'به‌روزرسانی آن‌ها و نامی که برنامه به خود می‌دهد';
  @override
  String get updateOnOpen => 'به‌روزرسانی هنگام باز شدن برنامه';
  @override
  String get updateOnOpenBody => 'هر بار که نورا باز می‌شود، همهٔ اشتراک‌ها دوباره گرفته می‌شوند، جدا از بازهٔ خودشان.';
  @override
  String get userAgent => 'نامی که برنامه می‌دهد (User-Agent)';
  @override
  String get userAgentBody => 'برخی ارائه‌دهنده‌ها بسته به برنامه‌ای که می‌پرسد چیز دیگری می‌دهند. پنل خود نورا نام دیگری لازم ندارد.';
  @override
  String get userAgentOwn => 'نامی دیگر';
  @override
  String get share => 'اشتراک‌گذاری در این شبکه';
  @override
  String get shareBody => 'دستگاه‌های دیگر در همین وای‌فای یا هات‌اسپات این گوشی می‌توانند با این پراکسی‌ها و نام و رمز زیر از تونل استفاده کنند.';
  @override
  String get shareWhere => 'در دستگاه دیگر وارد کنید';
  @override
  String get shareNoNetwork => 'این گوشی به هیچ وای‌فایی وصل نیست و هات‌اسپات هم ندارد.';
  @override
  String get shareNext => 'از اتصال بعدی اعمال می‌شود.';
  @override
  String get newPassword => 'ساختن رمز تازه';
  @override
  String get userName => 'نام کاربری';
  @override
  String get password => 'رمز';
  @override
  String get copied => 'کپی شد';
  @override
  String get on => 'روشن';
  @override
  String get backup => 'پشتیبان';
  @override
  String get backupSummary => 'سرورها و تنظیمات، در یک فایل';
  @override
  String get backupBody => 'پشتیبان همهٔ سرورها، اشتراک‌هایی که از آن آمده‌اند و تنظیمات را دارد: برای نگه‌داشتن یا بردن به گوشی دیگر.';
  @override
  String get exportBackup => 'ذخیرهٔ پشتیبان';
  @override
  String get importBackup => 'بازگردانی پشتیبان';
  @override
  String get backupBeside => 'کنار سرورهای فعلی';
  @override
  String get backupInPlace => 'به جای سرورهای فعلی';
  @override
  String get backupSaved => 'پشتیبان ذخیره شد.';
  @override
  String backupTaken(int n) => 'بازگردانی شد: ${serversCount(n)}.';
  @override
  String get backupSecret => 'پشتیبان مثل لینک‌ها کلیدهای سرورها را دارد: آن را پیش خودتان نگه دارید.';
  @override
  String get savedInDownloads => 'در پوشهٔ دانلودها';
  @override
  String get noFiles => 'اینجا راهی برای انتخاب فایل نیست.';
  @override
  String get reset => 'بازنشانی';
  @override
  String get resetBody => 'هر کدام را جداگانه به حالت اول برگردانید.';
  @override
  String get resetServers => 'حذف همهٔ سرورها';
  @override
  String get resetServersBody => 'و اشتراک‌ها؛ سرور در حال استفاده می‌ماند';
  @override
  String get resetServersQuestion => 'همهٔ سرورها و اشتراک‌ها حذف شوند؟';
  @override
  String get resetRouting => 'قانون‌های مسیریابی';
  @override
  String get resetRoutingBody => 'مثل نصب تازه';
  @override
  String get resetRoutingQuestion => 'قانون‌های مسیریابی به حالت اول برگردند؟';
  @override
  String get resetGeo => 'فهرست‌های جغرافیایی';
  @override
  String get resetGeoBody => 'همان‌هایی که با نورا آمده‌اند، به جای دانلودشده‌ها';
  @override
  String get resetGeoQuestion => 'فهرست‌های دانلودشده حذف شوند؟';
  @override
  String get resetDns => 'DNS';
  @override
  String get resetDnsBody => 'از راه تونل و روی DNS، همان‌طور که بودند';
  @override
  String get resetDnsQuestion => 'تنظیمات DNS به حالت اول برگردند؟';
  @override
  String get resetDone => 'انجام شد.';
  @override
  String get novraOnline => 'نورا در وب و تلگرام';
  @override
  String get website => 'سایت';
  @override
  String get websiteBody => 'راهنماها و معرفی نورا';
  @override
  String get telegramChannel => 'کانال';
  @override
  String get telegramChannelBody => 'خبرها و نسخه‌های تازه';
  @override
  String get telegramGroup => 'گروه';
  @override
  String get telegramGroupBody => 'پرسش و راهنمایی';
  @override
  String get disclaimer => 'نورا خودش سروری نمی‌دهد و چیزی از کارهای شما جمع نمی‌کند. سرورهایی که اضافه می‌کنید مال خودتان یا ارائه‌دهندهٔ شماست.';


  @override
  String get autoConnect => 'اتصال خودکار';
  @override
  String autoConnecting(String server) => 'بهترین، $server بود: به آن وصل می‌شود.';
  @override
  String get autoNoneAnswered => 'هیچ سروری از این اشتراک پاسخ نداد.';


  @override
  String get appearance => 'ظاهر';
  @override
  String get appearanceSystem => 'مثل گوشی';
  @override
  String get appearanceLight => 'روشن';
  @override
  String get appearanceDark => 'تیره';


  @override
  String get logLevel => 'سطح لاگ';
  @override
  String get logLevelDebugHelp => 'همه‌چیز، برای پیدا کردن علت';
  @override
  String get logLevelInfoHelp => 'آنچه پیش می‌آید (پیش‌فرض)';
  @override
  String get logLevelWarnHelp => 'فقط مشکل‌ها';
  @override
  String get logLevelErrorHelp => 'فقط خطاها';
  @override
  String get logLevelNoneHelp => 'هیچ';


  @override
  String get vpnTakenOther => 'یک VPN دیگر جای نورا را گرفت. آن را ببند و دوباره وصل شو.';
  @override
  String get vpnTakenOff => 'VPN نورا در گوشی خاموش شد.';
  @override
  String get phoneVpnSettings => 'تنظیمات VPN گوشی';

  @override
  String get steadyMoved => 'بعضی راه‌های این سرور روی این شبکه چند ثانیه پس از وصل شدن قطع می‌شوند؛ راه دیگری اتصال را نگه داشته است.';
  @override
  String get steadyNot => 'راه‌های این سرور روی این شبکه نمی‌مانند: هر کدام چند ثانیه پس از وصل شدن قطع می‌شود. شاید شبکه آدرس سرور را مختل کرده باشد.';
  @override
  String get stalled => "داده رد نمی‌شود";

  @override
  String get stalledHint => "اتصال تازه ساخته می‌شود";

  @override
  String get silentOutside =>
      'اینترنت داخلی کار می‌کند ولی راه خارج بسته است. نورا باز هم امتحان می‌کند.';

  @override
  String get silentAll => 'هیچ جوابی از شبکه نمی‌آید. نورا باز هم امتحان می‌کند.';


  @override
  String get cdnTitle => 'آی‌پی‌های تمیز';
  @override
  String get cdnBody => 'جایی که آدرس‌های معمول CDN بسته است، آدرس‌های دیگرش اغلب باز است. راه‌هایی که از CDN می‌گذرند اول این‌ها را امتحان می‌کنند و همچنان نام سرورشان را می‌فرستند.';
  @override
  String get cdnYours => 'آدرس‌های شما';
  @override
  String get cdnNoneYet => 'هنوز هیچ؛ آدرس‌هایی را که روی شبکه‌تان کار می‌کنند اضافه کنید، یا پایین پیدایشان کنید.';
  @override
  String get cdnAdd => 'افزودن آدرس';
  @override
  String get cdnAddHint => '104.16.0.1 یا 172.64.0.1:2053؛ چندتا را با فاصله جدا کنید';
  @override
  String cdnBad(String address) => '\u2066$address\u2069 آدرس IP نیست، نه تنها و نه با پورت.';
  @override
  String get cdnFind => 'پیدا کردن آی‌پی تمیز';
  @override
  String get cdnFindBody => 'از همین شبکه، چند صد آدرس کلودفلر با نام سایت‌هایی که بسته نیستند امتحان می‌شوند؛ پس جایی که نام سرورتان بسته است هم آدرس پیدا می‌شود. بعد راه CDN سرورتان، با همه‌ی شکل‌هایش، از سریع‌ترین‌ها رد می‌شود. آن‌هایی که راه را می‌رسانند به آدرس‌های شما اضافه می‌شوند. حدود یک دقیقه طول می‌کشد.';
  @override
  String get cdnStart => 'شروع جست‌وجو';
  @override
  String cdnChecking(int done, int total) => 'در حال رد کردن راه از سریع‌ترین‌ها: ${number('$done')} از ${number('$total')}.';
  @override
  String cdnAdded(int n) => '${number('$n')} آدرس راه را می‌رساند و حالا اول آدرس‌های شماست.';
  @override
  String get cdnNoneFound => 'از این شبکه هیچ آدرسی راه را نرساند. دوباره امتحان کنید، یا محدوده‌های دیگری را بگردید.';
  @override
  String get cdnRanges => 'کجا جست‌وجو شود';
  @override
  String get cdnRangesHint => 'محدوده‌هایی مثل 104.16.0.0/13؛ اگر خالی باشد، محدوده‌های کلودفلر';
  @override
  String get cdnServer => 'سرور';
  @override
  String get cdnNoWay => 'هیچ‌کدام از سرورهای شما راهی از CDN ندارد.';
  @override
  String get cdnWorks => 'راه را می‌رساند';
  @override
  String cdnSummary(int n) => n == 0 ? 'هنوز هیچ' : '${number('$n')} آدرس';
  @override
  String get cdnStartTitle => 'شروع راه‌های CDN و TLS';
  @override
  String get cdnStartBody => 'بعضی شبکه‌ها اتصال به CDN، یا اتصال TLS به خود سرور، را از روی نامی که نشان می‌دهد قطع یا خفه می‌کنند. برنامه وقتی این را ببیند، به‌جای نام سرور نام دیگری به شبکه نشان می‌دهد. لازم نیست چیزی را عوض کنید: تا خودتان چیزی نگذاشته‌اید، آنچه سرورتان می‌دهد یا با برنامه می‌آید به کار می‌رود.';
  @override
  String cdnFrom(String source) => switch (source) {
        'user' => 'خودتان گذاشته‌اید',
        'panel' => 'از سرور شما',
        _ => 'همراه برنامه',
      };
  @override
  String get cdnNames => 'نام‌هایی که نشان داده می‌شوند';
  @override
  String get cdnNamesBody => 'هر خط یکی، به ترتیب امتحان: سایت‌های شناخته‌شده‌ی پشت کلودفلر که در شبکه‌ی شما باز می‌شوند. خالی: خودکار.';
  @override
  String cdnBadName(String name) => '\u2066$name\u2069 نام یک سایت نیست.';
  @override
  String get cdnTtl => 'نام دیگر تا کجا برود (TTL)';
  @override
  String get cdnTtlAuto => 'برنامه اندازه می‌گیرد';
  @override
  String get cdnTtlBody => 'باید از فیلتر بگذرد و به CDN نرسد. عددی از ۱ تا ۶۴؛ خالی: خودکار. تا خود سرور همیشه خودکار است.';
  @override
  String get cdnTwo => 'شکل‌های دوتکه‌ای';
  @override
  String get cdnSplit => 'برش بعد از چند بایت (split)';
  @override
  String get cdnSplitBody => 'بسته‌ی اول چند بایت داشته باشد: فیلتری که از روی آن تصمیم می‌گیرد، از این چند بایت نمی‌فهمد که این TLS است. عددی از ۱ تا ۴؛ خالی: خودکار.';
  @override
  String get cdnRecord => 'اندازه‌ی رکورد اول (records)';
  @override
  String get cdnRecordBody => 'چند بایت از پیام اول در رکورد اولِ TLS برود. نام سرور هیچ‌وقت بریده نمی‌شود. عددی از ۱ تا ۶۴؛ خالی: خودکار.';
  @override
  String get cdnForms => 'شکل‌ها، به ترتیب امتحان';
  @override
  String get cdnFormsBody => 'شکل‌هایی که نام سرور را پنهان می‌کنند («پشت نام دیگر»، «بایت فوری» و سه شکل دوتکه‌ای) فقط جایی امتحان می‌شوند که شبکه اتصالی را که نام خودش را نشان می‌داد قطع یا خفه کرده باشد.';
  @override
  String get cdnNoForm => 'دست‌کم یک شکل باید روشن بماند.';
  @override
  String get cdnAutomatic => 'برگشت به خودکار';
  @override
  String get cdnStops => 'این شبکه اتصال‌ها را از روی نامشان قطع می‌کند.';
  @override
  String cdnShown(String name) => 'نامی که حالا به‌جایش نشان داده می‌شود: \u2066$name\u2069';
  @override
  String get cdnNoDecoys => 'از این سیستم نمی‌شود پیامی فرستاد که فقط شبکه آن را ببیند؛ برای همین نام دیگری نشان داده نمی‌شود.';
  @override
  String get cdnNoDisorder => 'شکل «${form('disorder')}» از این سیستم فرستاده نمی‌شود؛ این‌جا از آن رد می‌شود.';
  @override
  String get cdnGiven => 'بعد از آدرس‌های خودتان امتحان می‌شوند.';
  @override
  String get warpSearchTitle => 'جست‌وجوی WARP';
  @override
  String get warpSearchBody => 'خیلی از شبکه‌ها بعضی آدرس‌های WARP را بسته‌اند، یا اتصال به آن را بعد از چند بسته خفه می‌کنند. برنامه این فهرست‌ها را می‌گردد تا راهی پیدا شود که واقعاً داده رد کند، و آن راه را برای همان شبکه نگه می‌دارد. لازم نیست چیزی را عوض کنید. هر چه این‌جا بگذارید جای فهرست خود برنامه را می‌گیرد و هیچ سروری نمی‌تواند عوضش کند.';
  @override
  String get warpAddresses => 'آدرس‌ها';
  @override
  String get warpAddressesBody => 'هر خط یکی: یک آدرس، آدرس با پورت، یا محدوده‌ای مثل 162.159.199.0/24. خالی: خودکار.';
  @override
  String get warpPorts => 'پورت‌ها';
  @override
  String get warpPortsBody => 'عددهای ۱ تا ۶۵۵۳۵، به ترتیب امتحان. خالی: خودکار.';
  @override
  String get warpInside => 'بررسی تونل';
  @override
  String get warpFill => 'دانلود آزمایشی از';
  @override
  String get warpFillBody => 'هر بار که WARP وصل می‌شود، ۶۴ کیلوبایت از این سرور و از داخل تونل دانلود می‌شود تا معلوم شود تونل واقعاً داده رد می‌کند. سرور باید مثل تست سرعت کلودفلر جواب بدهد. خالی: خودکار.';
  @override
  String get warpResolvers => 'ریزالورها';
  @override
  String get warpResolversBody => 'آدرس IP ریزالورهایی که از داخل تونل از آن‌ها پرسیده می‌شود، هر خط یکی. خالی: خودکار.';
  @override
  String get warpDevice => 'ثبت دستگاه';
  @override
  String get warpApi => 'API کلودفلر';
  @override
  String get warpApiBody => 'نامی که با آن به API می‌رسیم، یا «نام@آدرس» تا از آدرسی که خودتان می‌دهید به آن برسیم. هر خط یکی، به ترتیب امتحان. خالی: خودکار.';
  @override
  String warpBad(String text) => '\u2066$text\u2069 این‌جا به کار نمی‌آید.';


  @override
  String get support => 'پشتیبانی';

}
