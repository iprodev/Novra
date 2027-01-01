// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
import 'rules.dart';
import 'strings.dart';

const _stages = {
  'warp-wg': 'WARP（WireGuard）',
  'warp-masque': 'WARP（MASQUE）',
  'warp-masque-h2': 'WARP（MASQUE，HTTP/2）',
  'relay': '中继服务器',
  'socks5': 'SOCKS5 服务器',
  'noise-kcp': '加密会话',
  'tls': 'TLS，像一个网站',
  'reality': 'Reality，像一个真实的网站',
  'cdn': '经 CDN 的 WebSocket',
  'quic': '基于 UDP 的 QUIC',
  'webrtc': 'WebRTC，如同视频通话',
  'xhttp': 'HTTP/2，作为网页请求',
  'xhttp-h3': 'HTTP/3，作为网页请求',
  'xhttp-plain': 'HTTP，作为网页请求',
  'ssh': 'SSH，像远程登录',
  'scrambled': '加扰 TCP，实验性',
  'dns': 'DNS 隧道',
  'direct': '本网络',
};

const _forms = {
  'whole': '握手完整发送',
  'pieces': '握手分段发送',
  'sni': '域名拆成小段',
  'stun': '先发一个 STUN 请求',
  'dns': '先发一个 DNS 查询',
  'own': '先发为此网络编写的数据包',
  'uneven': '第二种形式',
  'plain': '无 TLS',
  'relay': '经中继',
  'ech': '名称加密，ECH',
  'decoy': '藏在另一个名称之后',
  'oob': '名称中带紧急字节',
  'split': '在最初几个字节后切开',
  'disorder': '分成两半，后半先到',
  'records': '分成两个 TLS 记录',
};

const _countries = {
  'ir': '伊朗', 'cn': '中国', 'ru': '俄罗斯', 'tm': '土库曼斯坦', 'tr': '土耳其', 'by': '白俄罗斯', //
  'mm': '缅甸', 'vn': '越南', 'pk': '巴基斯坦', 'eg': '埃及', 'sa': '沙特阿拉伯', 'ae': '阿联酋', //
  'uz': '乌兹别克斯坦', 'kz': '哈萨克斯坦', 'tj': '塔吉克斯坦', 'az': '阿塞拜疆', 'sy': '叙利亚', //
  'iq': '伊拉克', 'af': '阿富汗', 'cu': '古巴', 've': '委内瑞拉', 'et': '埃塞俄比亚', 'bd': '孟加拉国', //
  'qa': '卡塔尔', 'bh': '巴林', 'om': '阿曼', 'kw': '科威特', 'jo': '约旦', 'dz': '阿尔及利亚', 'in': '印度',
};

/// The app's words in Chinese, simplified.
class SZh extends S {
  const SZh();

  String get _device => onDesktop ? '电脑' : '手机';

  @override
  String get home => '首页';
  @override
  String get settings => '设置';
  @override
  String get log => '日志';

  @override
  String state(EngineState s) => switch (s) {
    EngineState.idle => '未连接',
    EngineState.connecting => '正在连接',
    EngineState.connected => '已连接',
    EngineState.reconnecting => '正在重新连接',
    EngineState.disconnecting => '正在断开',
    EngineState.failed => '无法连接',
  };
  @override
  String get connect => '连接';
  @override
  String get disconnect => '断开';
  @override
  String get cancel => '取消';
  @override
  String get thisPhone => '这台$_device';
  @override
  String get internet => '互联网';
  @override
  String get sent => '已发送';
  @override
  String get received => '已接收';
  @override
  String direct(String n) => '$n 个直接连接';
  @override
  String blocked(String n) => '$n 个已拒绝';
  @override
  String get vpnDenied => 'Novra 需要在这台手机上建立 VPN 的权限。';
  @override
  String get waitingTitle => '正在等待引擎';
  @override
  String get noEngine => 'Novra 的引擎作为这台电脑的服务运行，但它现在没有运行。安装后它会随电脑启动；要现在启动它：';
  @override
  String get notAllowed => '引擎只为 novra 组的用户服务，而这个用户还不在其中。要加入（无需重新登录）：';
  @override
  String get engineError => '引擎的回答不对：';
  @override
  String get tryAgain => '重试';
  @override
  String get noEngineHere => 'Novra 的引擎作为这台电脑的服务运行，但它还没有安装或没有运行。安装时会要求输入一次电脑密码。';
  @override
  String get installEngine => '安装引擎';
  @override
  String get updateEngine => '更新引擎';
  @override
  String get connectionMode => '连接方式';
  @override
  String get modeVpn => 'VPN';
  @override
  String get modeVpnBody => '电脑上的所有程序都经过隧道。';
  @override
  String get modeProxy => '代理';
  @override
  String get engineBehind => '这个应用自带的引擎比电脑上正在运行的更新。';
  @override
  String get modeProxyBody => systemProxyHere
      ? '浏览器以及遵循系统代理设置的程序经过隧道；其余照旧。'
      : '设置为使用代理 127.0.0.1:1080（SOCKS5）的程序经过隧道。';
  @override
  String get engineGone => '引擎没有回应，几秒后会再试。';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
  @override
  String form(String form) => _forms[form] ?? form;
  @override
  String alsoTrying(int n) => '旁边还在尝试另外 $n 种方式。';
  @override
  String extraWays(int n, {required bool split}) => split ? '同时经由 ${n + 1} 条通道。' : '另有 $n 条通道保持就绪。';
  @override
  String accountLeft(String left, String quota) => '$quota 中还剩 $left';
  @override
  String accountUsed(String used) => '已用 $used';
  @override
  String accountUntil(String date, int days) => '到 $date 为止，还剩 $days 天';
  @override
  String get accountEnded => '有效期已过';
  @override
  String refusal(String reason) => switch (reason) {
    'expired' => '这个订阅已经到期。请联系给你链接的人续期。',
    'used_up' => '这个订阅的流量已经用完。请联系给你链接的人增加流量。',
    'disabled' => '这个订阅已被关闭。请联系给你链接的人。',
    'too_many_devices' => '已连接的设备数已达到这个订阅允许的上限。请断开一台，或向给你链接的人申请更多。',
    'device_blocked' => '这台设备已被此订阅阻止。请联系给你链接的人。',
    _ => '服务器拒绝了这个订阅。',
  };
  @override
  String date(DateTime day) => '${day.year}年${day.month}月${day.day}日';

  @override
  String get pasteLink => '粘贴链接';
  @override
  String get linkHint => 'novra://… 或 https://…';
  @override
  String get add => '添加';
  @override
  String get badLink => '这不是可以读取的 novra:// 链接。';
  @override
  String get warpTitle => '创建 WARP 配置';
  @override
  String get warpBody => '会在 Cloudflare WARP 注册一台新设备，使用它的配置保存在这台$_device上。继续即表示你接受 Cloudflare 的 WARP 服务条款。';
  @override
  String get make => '创建';
  @override
  String get makingWarp => '正在向 Cloudflare 注册…';
  @override
  String get copyLink => '复制链接';
  @override
  String get linkCopied => '链接已复制';
  @override
  String get linkIsSecret => '链接包含这个配置的密钥。只分享给应该使用它的人。';
  @override
  String get delete => '删除';
  @override
  String deleteQuestion(String name) => '删除“$name”？';
  @override
  String get used => '使用中';
  @override
  String added(String name) => '已添加“$name”';

  @override
  String get showQr => '显示二维码';
  @override
  String get qrBody => '用另一台手机上的 Novra 扫描。它包含这个配置的密钥：只给应该使用它的人看。';
  @override
  String get qrTooLong => '这个配置的链接太长，放不进一个二维码。请改为复制链接。';
  @override
  String get close => '关闭';
  @override
  String get scanQr => '扫描二维码';
  @override
  String get qrFromPicture => '从图片读取';
  @override
  String get scanPrompt => '把 Novra 配置的二维码放进取景框';
  @override
  String get noCamera => 'Novra 不能使用相机。请在手机设置中允许，或者从图片读取二维码。';
  @override
  String get noQrInPicture => '这张图片中读不到二维码。';
  @override
  String get noPictures => '这台手机上没有可以选择图片的应用。';
  @override
  String get notANovraQr => '这个二维码里没有 novra:// 链接。';

  @override
  String get findResolvers => '查找解析器';
  @override
  String get findResolversBody => 'Novra 从这个网络尝试这个配置的解析器和公共列表中的解析器，保留能承载其隧道的那些。找到的会排在配置的最前面。';
  @override
  String searchProgress(int done, int total, int found) => total == 0 ? '正在开始…' : '已尝试 $done / $total，找到 $found 个。';
  @override
  String searchFound(int n) => '找到 $n 个解析器。从现在起它们排在配置的最前面。';
  @override
  String get searchFailed => '从这个网络没有找到能承载隧道的解析器。可能是服务器已停止，或者它的域名被封锁。';
  @override
  String get searchStopped => '查找已停止。';
  @override
  String get searchBusy => '已经有一个查找在进行。';
  @override
  String get searchOwn => '你自己的解析器：先试它';
  @override
  String get searchAddAndAgain => '添加并重新查找';
  @override
  String get serviceLocal => '本网络的';
  @override
  String dnsService(String name) => '服务：$name';
  @override
  String dnsBanned(int minutes) =>
      '其他都在回答时它停止了回答，看起来被封禁：${number('$minutes')} 分钟内不再询问';
  @override
  String get stop => '停止';
  @override
  String millis(int n) => '$n 毫秒';

  @override
  String get apps => '应用';
  @override
  String get appsTitle => '使用 Novra 的应用';
  @override
  String appsMode(AppsMode mode) => switch (mode) {
    AppsMode.all => '所有应用',
    AppsMode.only => '仅所选应用',
    AppsMode.except => '除所选外的所有应用',
  };
  @override
  String appsSummary(AppsMode mode, int chosen) => switch (mode) {
    AppsMode.all => '所有应用都经过 Novra。',
    AppsMode.only when chosen == 0 => '还没有选择应用，所以所有应用都经过 Novra。',
    AppsMode.only => '只有 $chosen 个应用经过 Novra。',
    AppsMode.except => '除了 $chosen 个应用，其他应用都经过 Novra。',
  };
  @override
  String get appsNoneChosen => '没有选择应用时，所有应用都经过 Novra。';
  @override
  String get searchApps => '搜索应用';
  @override
  String get noApps => '没有找到应用。';
  @override
  String? appHint(String package) => switch (package) {
    'com.google.android.gms' => '为许多应用传递通知',
    'com.android.vending' => '下载和更新应用',
    'com.android.providers.downloads' => '下载应用交给安卓的内容',
    _ => null,
  };

  @override
  String get orderOfWays => '方式';
  @override
  String get orderBody => '点按一种方式可开启或关闭，按住它的圆点拖动可调整顺序。Novra 按这个顺序尝试已开启的方式；在某个网络上连接成功过的方式，在那里会先试。';
  @override
  String get wayOn => '尝试';
  @override
  String get oneWayOn => '至少要开启一种方式。';
  @override
  String get moveUp => '上移';
  @override
  String get moveDown => '下移';
  @override
  String get dragToOrder => '拖动以调整顺序';
  @override
  String get save => '保存';

  @override
  String get warpQrNote => '这是一台 WARP 设备：两台手机不能同时使用。要给另一台手机用，请新建一个 WARP 配置并分享那个。';
  @override
  String get searchZoneNote => '每个被尝试的解析器都会看到隧道的域名。';

  @override
  String get speedTest => '测速';
  @override
  String get fasterWay => '更快的方式';
  @override
  String get start => '开始';
  @override
  String get again => '再测一次';
  @override
  String get failed => '没有成功';
  @override
  String get speedTitle => '隧道内的速度';
  @override
  String get speedBody => '先测量一个小请求需要多久，然后通过隧道向 Cloudflare 的测速服务下载最多 8 秒、上传最多 6 秒。最多使用 90 MB 流量。';
  @override
  String get speedWorking => '正在测量…大约 20 秒。';
  @override
  String get download => '下载';
  @override
  String get upload => '上传';
  @override
  String get latency => '延迟';
  @override
  String mbit(int bps) => '${megabits(bps)} Mbit/s';
  @override
  String speedMoved(String bytes, String colo) => colo.isEmpty ? '使用了 $bytes 流量。' : '使用了 $bytes 流量。Cloudflare 数据中心：$colo。';
  @override
  String get fasterTitle => '通往 WARP 的更快方式';
  @override
  String get fasterBody => 'Novra 测量 WARP 通过当前方式和它的其他地址回应得有多快，并换到明显更快的一个。届时通过隧道打开的连接会重新开始。最多半分钟。';
  @override
  String get fasterWorking => '正在测量…最多半分钟。';
  @override
  String fasterMoved(int fromMs, int toMs) =>
      fromMs == 0 ? '已换到一种 WARP 在 ${millis(toMs)} 内回应的方式。' : '已换到更快的方式：WARP 在 ${millis(toMs)} 内回应，而不是 ${millis(fromMs)}。';
  @override
  String fasterNotUsed(int ms) => '有一种更快的方式回应了（${millis(ms)}），但无法通过它建立连接。保留当前方式。';
  @override
  String fasterNone(int tried) => '其他 $tried 种方式都没有回应。保留当前方式。';
  @override
  String fasterStayed(int ms, int tried, int answered) => '当前方式是最快的：WARP 在 ${millis(ms)} 内回应。其他 $tried 种方式中有 $answered 种回应，但都没有明显更快。';
  @override
  String get compareAgain => '再测一次速度来比较。';

  @override
  String get off => '关闭';
  @override
  String get otherCountry => '其他国家';
  @override
  String get countryCodeHint => '两个字母的代码，例如 de';
  @override
  String get noSuchCountry => '这个代码没有对应的列表。';
  @override
  String countryName(String code) => _countries[code] ?? code.toUpperCase();
  @override
  String get xrayHint => '{"routing": {"rules": [ … ]}}';
  @override
  String xrayOutbound(String tag) => '发往“$tag”的流量';
  @override
  String get connectedProfile => '当前连接的配置';
  @override
  String get importNow => '导入';
  @override
  String rulesImported(int n) => '已导入 $n 条规则。';
  @override
  String get differently => 'Novra 的不同处理：';
  @override
  String get notXray => '这不是可以读取的 Xray 配置。';
  @override
  String get nextConnection => '下次连接时生效。';
  @override
  String get language => '语言';
  @override
  String get systemLanguage => onDesktop ? '跟随系统' : '跟随手机';
  @override
  String get about => '关于';
  @override
  String get aboutBody => 'Novra 是自由软件，采用 GNU Affero 通用公共许可证第 3 版或更高版本。它不会把关于你的任何信息发送到任何地方。';
  @override
  String get version => '版本';
  @override
  String get engine => '引擎';
  @override
  String get checkUpdate => '检查更新';
  @override
  String get details => '详情';
  @override
  String get upToDate => '已是最新版本。';
  @override
  String newVersion(String version) => '新版本 $version 已发布。';
  @override
  String get getUpdate => '下载';
  @override
  String get updateFromSubscription => '从订阅更新';
  @override
  String get subscriptionChanged => '已更新：新的线路将在下次连接时使用。';
  @override
  String get subscriptionSame => '已是最新。';
  @override
  String get experimental => '实验功能';
  @override
  String get masqueConnections => 'WARP over HTTP/2 的多个连接';
  @override
  String get masqueConnectionsBody => '把 WARP over MASQUE（HTTP/2）的隧道分散到这么多个 TCP 连接上，在限制每个连接速度的网络上可能有帮助。Cloudflare 可能只保留一个；那样就保持一个。下次连接时生效。';
  @override
  String get sendReports => '发送连接报告';
  @override
  String get sendReportsBody =>
      '服务器会知道它的哪些通道在您的移动网络上可用，但绝不会知道您的地址或您访问的内容。';
  @override
  String get waysHeading => '到 Novra 服务器的通道';
  @override
  String get waysBody => '当 Novra 服务器有多个入口（TLS、QUIC、reality…）时，如何承载到它的连接。下次连接时生效。';
  @override
  String get waysOne => '单一';
  @override
  String get waysStandby => '备用';
  @override
  String get waysSplit => '分流';
  @override
  String get waysOneBody => '一次只用一条通道。它停止时会另找一条，需要几秒钟。';
  @override
  String get waysStandbyBody => '另有一条通道保持就绪，正在使用的通道停止时立即接替。会多用一点流量和电量。';
  @override
  String get waysSplitBody => '流量同时走多条通道：在某些网络上更快，一条通道停止时也不会中断。更耗电。';
  @override
  String get waysMost => '同时几条通道';
  @override
  String get lanesTitle => "到服务器的连接数";
  @override
  String get lanesBody => "每条连接承载应用所开内容的一部分：新的连接走最不忙的那条，网页就不必排在下载后面等待。连接越多，耗电略多。";
  @override
  String get renewTitle => "定期更换连接";
  @override
  String get renewBody => "每条连接大约每半小时，或传输约 1 GB 后，会被新的连接无缝替换：持续数小时的连接更容易被审查者识别。需要 NovraServer 0.33 或更新版本。";
  @override
  String get learnTitle => "学习各网络的限制";
  @override
  String get learnBody => "有些网络会在每条连接传输一定数据或持续几秒后，悄无声息地将其切断。应用会了解每个网络的这个限度，此后每条连接在达到限度之前就会被新的连接无缝替换。在不切断连接的网络上，什么都不会改变。";
  @override
  String get firstsTitle => "UDP 线路的首个数据包";
  @override
  String get firstsBody => "有些网络的过滤器会根据最初的数据包来识别 UDP 流，而能通过的内容因运营商而异。你在这里写的内容会在 QUIC 线路和基于 HTTP/\u20603 的 XHTTP 的数据包之前发出，适用于所有网络，并取代服务器给出的内容。如果这里和服务器上都没有写任何内容，这些线路就不存在。";
  @override
  String get firstsFromServer => "以服务器给出的为准";
  @override
  String get firstsTurns => "最多四个。每个给两秒，然后轮到下一个；得到应答的下次先发。";
  @override
  String firstsPackets(int n) => '$n 个数据包';
  @override
  String firstsOne(String n) => "开头 $n";
  @override
  String get firstsName => "名称";
  @override
  String get firstsNameBody => "报告用它来说明哪一个得到了应答。";
  @override
  String firstsPacket(String n) => "数据包 $n";
  @override
  String get firstsAddPacket => "添加数据包";
  @override
  String firstsDropPacket(String n) => "移除数据包 $n";
  @override
  String get firstsAdd => "再添加一个开头";
  @override
  String get firstsLanguage => "数据包的写法";
  @override
  String get firstsLanguageBody => "与 Xray（exp 类型的 noise）和 AmneziaWG（I1 至 I5）的写法相同，它们的文本可原样使用。一至三个数据包，每个最多 1250 字节，每次都重新生成。";
  @override
  List<(String, String)> get firstsParts => const [
        ('<b 0d0a>', "这些字节（十六进制），前面可加 0x"),
        ('<r\u00a024>, <r\u00a010-20>', "这么多随机字节"),
        ('<rc 5>', "随机字母，a-z 与 A-Z"),
        ('<rd 5>', "随机数字"),
        ('<t>', "时间，4 字节"),
        ('<c>', "计数器，4 字节"),
        ('<n>', "8 个随机字节"),
      ];
  @override
  String firstsAt(String n, String what) => "第 $n 个字符：$what";
  @override
  String firstsWrongWhat(String what, String found) => switch (what) {
        'outside' => "“$found”在 < 与 > 之外",
        'open' => "“$found”之后没有 >",
        'part' => "没有“$found”这一部分；只有 b、r、rc、rd、t、c 和 n",
        'hex' => "“$found”不是成对的十六进制数字",
        'count' => "“$found”既不是数字，也不是 5-10 这样的两个数字",
        'more' => "“$found”在此多余：t、c 和 n 不带参数",
        'empty' => "数据包为空",
        'long' => "可能达到 $found 字节；每个数据包最多 1250 字节",
        'name' => "“$found”不能作名称：最多 24 个字母、数字、空格、. _ 和 -",
        'twice' => "有两个都叫“$found”",
        'packets' => "一个开头有一至三个数据包",
        'many' => "每个网络最多四个",
        _ => what,
      };
  @override
  String get checkWaysTitle => "不时检查其他线路";
  @override
  String get checkWaysBody => "连接期间，应用每 20 到 30 分钟会短暂尝试一两条其他线路（几 KB），以便在当前线路被切断时知道这里哪些可用。省电模式或流量节省程序开启时不会进行。";
  @override
  String get phoneBrowserTitle => "用手机浏览器的 WebRTC";
  @override
  String get phoneBrowserBody => "WebRTC 入口用手机自带的浏览器（WebView）打开通道：这样每个数据包都出自浏览器本身，而不是模仿。关闭后由应用自己打开。";

  @override
  String get dnsHeading => 'DNS 隧道';
  @override
  String get dnsTitle => '解析器与记录类型';
  @override
  String dnsSummary(int yours, bool replace, String record) {
    final whose = switch ((yours, replace)) {
      (0, _) => '各配置自己的解析器',
      (_, true) => '你的 $yours 个解析器，代替配置的',
      _ => '你的 $yours 个解析器，加在配置的旁边',
    };
    return '$whose · ${dnsRecordName(record)}';
  }
  @override
  String get dnsAuto => '自动';
  @override
  String get dnsBody => '适用于所有通过 DNS 运行的配置。解析器把隧道的查询转给它的服务器；回答的解析器越多，隧道越快越稳。';
  @override
  String get dnsYours => '你的解析器';
  @override
  String get dnsNoneYet => '没有：使用各配置自己的解析器。';
  @override
  String get dnsAdd => '添加解析器';
  @override
  String get dnsAddHint => '8.8.8.8、tls://1.1.1.1 或 https://dns.google/dns-query；多个用空格分开';
  @override
  String get dnsModeAdd => '加在配置的旁边';
  @override
  String get dnsModeReplace => '代替';
  @override
  String get dnsModeAddBody => '先问你的，也问各配置自己的。';
  @override
  String get dnsModeReplaceBody => '只问你的，以及搜索找到的。';
  @override
  String get dnsRecord => '记录类型';
  @override
  String dnsRecordBody(String record) => switch (record) {
        'txt' => '容量最大，也是最先被封锁的类型。',
        'aaaa' => '容量是 TXT 的一半。在 TXT 被封锁的地方能通过。',
        'a' => '容量是 TXT 的五分之一。在只有地址能通过的地方可用。服务器需要是最新的。',
        _ => '每个解析器都用它放行的最大类型来问：先 TXT，再 AAAA，再 A。可用的会按网络记住。',
      };
  @override
  String get dnsLeftOut => '已排除';
  @override
  String get dnsLetBackIn => '重新使用';
  @override
  String get dnsAtOnce => '添加或排除的解析器立即生效；其余的从下次连接起生效。';
  @override
  String get dnsHealth => '运行情况';
  @override
  String get dnsHealthNone => '连接一个通过 DNS 运行的配置，即可查看每个解析器的情况。';
  @override
  String dnsLine(String record, int rttMs, int lossPct, int sharePct) => [
        if (record.isNotEmpty) dnsRecordName(record),
        if (rttMs > 0) millis(rttMs) else '尚未回答',
        '${percent(lossPct)} 无回答',
        '占查询的 ${percent(sharePct)}',
      ].join(' · ');
  @override
  String get dnsResting => '没有回答；暂时搁置';
  @override
  String get dnsItself => '服务器本身';
  @override
  String dnsItselfLine(String over, int rttMs, int sharePct) => [
        if (over.isNotEmpty) over.toUpperCase(),
        if (rttMs > 0) millis(rttMs),
        '占查询的 ${percent(sharePct)}',
      ].join(' · ');
  @override
  String get dnsItselfSilent => '在此网络上没有回答；会不时再次询问';
  @override
  String get dnsLastOne => '至少要保留一个解析器在用。';

  @override
  String get emptyLog => '还没有内容。引擎连接时做的事会显示在这里。';
  @override
  String get copyAll => '全部复制';
  @override
  String get logCopied => '日志已复制';
  @override
  String get saveLog => '保存到文件';
  @override
  String get logSaved => '日志已保存';
  @override
  String get clearLog => "清空日志";
  @override
  String get logCleared => "日志已清空";

  @override
  String get somethingWrong => '没有成功';
  @override
  String get servers => '服务器';
  @override
  String viaWay(String way) => '经由 $way';
  @override
  String get failedHere => '此服务器的所有方式在这个网络上都没有回应。';
  @override
  String get detailsAndSpeed => '详情和测速';
  @override
  String get chooseServer => '选择服务器';
  @override
  String get manageServers => '管理服务器';
  @override
  String get serversHint => '点按一个服务器即可用它连接。长按服务器或订阅可打开其菜单。';
  @override
  String waysCount(int n) => '$n 种方式';
  @override
  String get addServer => '添加服务器';
  @override
  String leftShort(String amount) => '剩余 $amount';
  @override
  String get connection => '连接';
  @override
  String get more => '更多';
  @override
  String get advanced => '高级';
  @override
  String get advancedSummary => '解析器和记录类型、实验功能';
  @override
  String get routingSummary => '哪些走隧道，哪些直连';
  @override
  String rulesCount(int n) => '$n 条规则';
  @override
  String get aboutAndUpdate => '关于和更新';
  @override
  String get simple => '简单';
  @override
  String get advancedJson => '高级（JSON）';
  @override
  String get rulesHeading => '规则';
  @override
  String get rulesOrder => '按顺序：第一条匹配的规则决定。';
  @override
  String get everythingElse => '其他所有';
  @override
  String get addRule => '添加规则';
  @override
  String get newRule => '新规则';
  @override
  String get editRule => '编辑规则';
  @override
  String get whatQuestion => '什么？';
  @override
  String get whatHappens => '怎么处理？';
  @override
  String kindName(RuleKind kind) => switch (kind) { RuleKind.site => '网站或域名', RuleKind.country => '一个国家', RuleKind.list => '现成列表', RuleKind.ip => 'IP 地址', RuleKind.home => '家庭网络', RuleKind.torrent => 'BT 下载', RuleKind.advanced => '高级规则' };
  @override
  String get homeDetail => '打印机、调制解调器和 Wi-Fi 设备';
  @override
  String countrySites(String country) => '$country的网站';
  @override
  String get countryDetail => '这个国家的网站和地址';
  @override
  String get siteDetail => '及其子域名';
  @override
  String andMore(int n) => '还有 $n 个';
  @override
  String get listDetail => '现成列表';
  @override
  String get listAds => '广告';
  @override
  String get listAdult => '成人网站';
  @override
  String get ipDetail => '地址';
  @override
  String get torrentDetail => 'BT 下载应用';
  @override
  String get advancedDetail => '在高级模式中编辑';
  @override
  String get sitesLabel => '网站';
  @override
  String get sitesHelp => '子域名也算在内。多个网站用空格分开。';
  @override
  String get ipsLabel => '地址';
  @override
  String get ipsHelp => '例如 1.2.3.4 或 10.0.0.0/8；多个用空格分开。';
  @override
  String get torrentHelp => 'BT 流量通过每个连接的前几个字节识别。';
  @override
  String get homeHelp => '局域网：调制解调器、打印机以及家里或单位的设备。';
  @override
  String get countryLabel => '国家';
  @override
  String actionName(RuleAction action, {String server = ''}) => switch (action) { RuleAction.tunnel => '走隧道', RuleAction.direct => '直连', RuleAction.block => '屏蔽', RuleAction.server => server.isEmpty ? '经由另一服务器' : '经由 $server' };
  @override
  String actionBody(RuleAction action) => switch (action) { RuleAction.tunnel => '经由当前连接的服务器', RuleAction.direct => onDesktop ? '不走隧道，用电脑自己的网络' : '不走隧道，用手机自己的网络', RuleAction.block => '完全打不开', RuleAction.server => '需要时自动连接' };
  @override
  String get badSites => '请正确填写网站名，例如 example.com。';
  @override
  String get badAddresses => '请正确填写地址或地址段，例如 1.2.3.0/24。';
  @override
  String get chooseOne => '请选择一个。';
  @override
  String get noOtherServer => '没有其他服务器：请先添加一个。';
  @override
  String get tryLabel => '这个网站怎么走？';
  @override
  String get tryIt => '试一下';
  @override
  String byRule(int n, String title) => '按第 $n 条规则（$title）';
  @override
  String get byOtherwise => '按“其他所有”';
  @override
  String decided(String action, String by) => '$action，$by';
  @override
  String get routingHelpTitle => '规则是怎么工作的？';
  @override
  String get routingHelpBody => '每当应用要访问某处时，会从上往下查看规则，第一条匹配的规则决定怎么走：走隧道、直连、屏蔽，或经由另一服务器。如果都不匹配，就由“其他所有”决定。\n\n拖动规则旁的把手可以调整顺序。点按规则可以编辑或删除。\n\n想知道某个网站怎么走，把它写在“这个网站怎么走？”里。';
  @override
  String get jsonNote => '与简单模式相同的规则，以 JSON 表示。在这里的修改在那边也能看到。';
  @override
  String jsonOk(int n) => '正确：$n 条规则';
  @override
  String jsonBad(String why) => '不正确：$why';
  @override
  String get notRouting => '必须是一个 JSON 对象，例如 { "rules": [ … ] }。';
  @override
  String get formatHelp => '格式说明';
  @override
  String get formatHelpBody => '每条规则是一个对象，包含以下一项或多项，以及 "action"（tunnel、direct 或 block）或 "outbound"（另一服务器的 id）：\n\n"domain_suffix"：网站及其子域名\n"domain"：名称，可带 full:、domain:、keyword:、regexp: 或 geosite:\n"ip"：地址、地址段或 geoip:\n"list"：列表，例如 "ir" 或 "private"\n"port"、"network" 和 "protocol"\n\n"default" 决定其他所有流量怎么处理。';
  @override
  String importedToSave(int n) => '已导入 $n 条规则。保存后才会保留。';
  @override
  String get discardQuestion => '不保存更改就离开吗？';
  @override
  String get discard => '放弃';
  @override
  String get saved => '已保存';
  @override
  String get routing => '路由';
  @override
  String get noProfilesTitle => '还没有服务器';
  @override
  String get noProfilesBody => '服务器是通往互联网的一条路。添加别人给你的 novra:// 链接或二维码，或者创建一个免费的 WARP。';
  @override
  String get makeWarp => '创建免费 WARP';
  @override
  String get importXray => '从 v2rayNG 或 Xray 导入';
  @override
  String get importXrayBody => '粘贴 Xray 或 v2rayNG 配置，完整的或只有路由部分。它的规则会在编辑器中替换这些规则；在你保存之前不会有任何改变。';
  @override
  String get noProfile => '还没有服务器';
  @override
  String get listSeparator => '，';

  @override
  String get localProfiles => '在此添加的';
  @override
  String serversCount(int n) => '$n 台服务器';
  @override
  String updatedAgo(Duration d) => d.inMinutes < 1 ? '刚刚更新' : d.inMinutes < 60 ? '${d.inMinutes} 分钟前更新' : d.inHours < 48 ? '${d.inHours} 小时前更新' : '${d.inDays} 天前更新';
  @override
  String get pingAll => '测试所有服务器延迟';
  @override
  String get ping => '测试延迟';
  @override
  String milliseconds(int ms) => '$ms ms';
  @override
  String get pingTimeout => '超时';

  @override
  String get pingChoked => '被掐断';
  @override
  String get pingInUse => '使用中';
  @override
  String get pingNoWay => '无启用线路';
  @override
  String get pingFailed => '失败';
  @override
  String get pingSameKind => '同类';
  @override
  String get sortBy => '排序方式';
  @override
  String get sortAdded => '添加顺序';
  @override
  String get sortName => '名称';
  @override
  String get sortPing => '延迟';
  @override
  String get updateSubscriptions => '更新所有订阅';
  @override
  String get deleteTimedOut => '删除无响应的服务器';
  @override
  String deleteTimedOutQuestion(int n) => '$n 台服务器未及时响应。要删除吗？';
  @override
  String get editSubscription => '订阅设置';
  @override
  String get subscriptionName => '名称';
  @override
  String get subscriptionNameHelp => '可选：留空则使用提供方给的名称或其地址。';
  @override
  String get subscriptionAddress => '地址（URL）';
  @override
  String get autoUpdate => '自动更新';
  @override
  String get autoUpdateOff => '关闭';
  @override
  String get autoUpdateFromPanel => '按提供方设置';
  @override
  String autoUpdateFromPanelEvery(String every) => '按提供方设置（$every）';
  @override
  String everyHours(int n) => '每 $n 小时';
  @override
  String get updateNow => '立即更新';
  @override
  String get deleteSubscription => '删除订阅';
  @override
  String deleteSubscriptionQuestion(String name, int n) => '删除 $name 及其 ${serversCount(n)}？';
  @override
  String get subscriptionGone => '此订阅已不存在。';
  @override
  String get badPage => '这不是地址：应以 https:// 开头';
  @override
  String connectedOver(String way) => '已通过 $way 连接';
  @override
  String get exitAddress => '出口位置';
  @override
  String get askingAddress => '正在查询出口位置…';
  @override
  String get addressUnknown => '无法查询出口位置。';
  @override
  String get addressNetwork => '网络';
  @override
  String get addressCountry => '国家';
  @override
  String get addressPlace => '城市';
  @override
  String get addressCoordinates => '纬度，经度';
  @override
  String get geoFiles => '地理列表';
  @override
  String get geoFilesSummary => '供规则使用的各国网站和地址';
  @override
  String get geoFilesBody => '规则依据这两个文件识别一个国家的网站和地址，以及广告等列表。Novra 自带它们；重新下载可获得更新版本。';
  @override
  String get geoSites => '网站（geosite）';
  @override
  String get geoAddresses => '地址（geoip）';
  @override
  String get geoBuiltIn => '内置';
  @override
  String geoDownloaded(String date) => '下载于 $date';
  @override
  String geoLists(int n) => '$n 个列表';
  @override
  String get geoUpdateBoth => '重新下载两者';
  @override
  String get geoNext => '连接时经隧道下载，否则直接下载。规则在下次连接时读取。';
  @override
  String get tunnelDns => 'DNS';
  @override
  String get tunnelDnsBody => '应用查询的域名经隧道解析的位置：使用 HTTPS（DoH）或 TLS（DoT），途中无人能读取。';
  @override
  String get dnsOwn => '自定义';
  @override
  String get dnsOwnHint => 'https://1.1.1.1/dns-query';
  @override
  String get dnsOwnHelp => '每行一个，按顺序查询：https://…（DoH）、tls://…（DoT）、tcp://… 或 udp://…（DoU；路径不承载 UDP 时改用 TCP）';
  @override
  String get byDefault => '默认';
  @override
  String get ipVersion => 'IP 版本';
  @override
  String get ipv4And6 => 'IPv4 和 IPv6';
  @override
  String get ipv4Only => '仅 IPv4';
  @override
  String get ipv4OnlyBody => '适用于不支持 IPv6 的服务器以及与之不兼容的应用。IPv6 会被拦在隧道内，不会绕过隧道。';
  @override
  String get keepTunnel => '切换时保持隧道';
  @override
  String get keepTunnelBody => '在连接其他服务器期间，任何流量都不会绕过隧道。';
  @override
  String get alwaysOn => '始终开启的 VPN';
  @override
  String get alwaysOnBody => '手机的 VPN 设置：让 Novra 始终开启，并阻止不经它的连接';
  @override
  String get pingSettings => '测速';
  @override
  String secondsShort(int n) => '$n 秒';
  @override
  String get pingBody => '测速会像连接一样经每台服务器请求一个小页面，并显示响应用时。';
  @override
  String get pingWait => '最长等待';
  @override
  String get pingTogether => '同时测试的服务器数';
  @override
  String get pingPage => '请求的页面';
  @override
  String get pingPageHelp => '留空：使用专为此设计、不返回内容的页面。';
  @override
  String get subscriptionsSettings => '订阅';
  @override
  String get subscriptionsSettingsSummary => '更新方式及应用的自称';
  @override
  String get updateOnOpen => '打开应用时更新';
  @override
  String get updateOnOpenBody => '每次打开 Novra 都会重新获取所有订阅，另外仍按各自的间隔更新。';
  @override
  String get userAgent => '应用的自称（User-Agent）';
  @override
  String get userAgentBody => '有些提供方会根据请求的应用返回不同内容。Novra 自己的面板不需要其他名称。';
  @override
  String get userAgentOwn => '其他名称';
  @override
  String get share => '在此网络中共享';
  @override
  String get shareBody => '同一 Wi-Fi 或本机热点上的其他设备，可用下面的用户名和密码通过这些代理使用隧道。';
  @override
  String get shareWhere => '在另一台设备上设置';
  @override
  String get shareNoNetwork => '本机未连接 Wi-Fi，也未开启热点。';
  @override
  String get shareNext => '下次连接时生效。';
  @override
  String get newPassword => '生成新密码';
  @override
  String get userName => '用户名';
  @override
  String get password => '密码';
  @override
  String get copied => '已复制';
  @override
  String get on => '开启';
  @override
  String get backup => '备份';
  @override
  String get backupSummary => '服务器和设置，保存在一个文件中';
  @override
  String get backupBody => '备份包含所有服务器、其来源订阅以及设置：可用于保存或迁移到另一部手机。';
  @override
  String get exportBackup => '保存备份';
  @override
  String get importBackup => '恢复备份';
  @override
  String get backupBeside => '与此处的服务器并存';
  @override
  String get backupInPlace => '替换此处的服务器';
  @override
  String get backupSaved => '备份已保存。';
  @override
  String backupTaken(int n) => '已恢复：${serversCount(n)}。';
  @override
  String get backupSecret => '备份与链接一样包含服务器密钥：请自行妥善保管。';
  @override
  String get savedInDownloads => '保存到“下载”文件夹';
  @override
  String get noFiles => '此处无法选择文件。';
  @override
  String get reset => '重置';
  @override
  String get resetBody => '将各项分别恢复为初始状态。';
  @override
  String get resetServers => '删除所有服务器';
  @override
  String get resetServersBody => '以及订阅；正在使用的保留';
  @override
  String get resetServersQuestion => '删除所有服务器和订阅？';
  @override
  String get resetRouting => '路由规则';
  @override
  String get resetRoutingBody => '恢复为新安装时的状态';
  @override
  String get resetRoutingQuestion => '将路由规则恢复为初始状态？';
  @override
  String get resetGeo => '地理列表';
  @override
  String get resetGeoBody => '使用 Novra 自带的，替换下载的版本';
  @override
  String get resetGeoQuestion => '移除下载的列表？';
  @override
  String get resetDns => 'DNS';
  @override
  String get resetDnsBody => '隧道内及 DNS 隧道的设置恢复为初始';
  @override
  String get resetDnsQuestion => '将 DNS 设置恢复为初始状态？';
  @override
  String get resetDone => '已完成。';
  @override
  String get novraOnline => 'Novra 的网站与 Telegram';
  @override
  String get website => '网站';
  @override
  String get websiteBody => '指南及 Novra 的更多信息';
  @override
  String get telegramChannel => '频道';
  @override
  String get telegramChannelBody => '新闻和新版本';
  @override
  String get telegramGroup => '群组';
  @override
  String get telegramGroupBody => '问题与帮助';
  @override
  String get disclaimer => 'Novra 不提供自己的服务器，也不收集您的任何活动。您添加的服务器属于您或您的提供方。';


  @override
  String get autoConnect => '自动连接';
  @override
  String autoConnecting(String server) => '最佳的是 $server：正在连接。';
  @override
  String get autoNoneAnswered => '此订阅的服务器均无响应。';


  @override
  String get appearance => '外观';
  @override
  String get appearanceSystem => '跟随手机';
  @override
  String get appearanceLight => '浅色';
  @override
  String get appearanceDark => '深色';


  @override
  String get logLevel => '日志级别';
  @override
  String get logLevelDebugHelp => '全部，用于查找原因';
  @override
  String get logLevelInfoHelp => '发生的事（默认）';
  @override
  String get logLevelWarnHelp => '仅问题';
  @override
  String get logLevelErrorHelp => '仅错误';
  @override
  String get logLevelNoneHelp => '不记录';


  @override
  String get vpnTakenOther => '另一个 VPN 占用了 Novra 的位置。请关闭它，然后重新连接。';
  @override
  String get vpnTakenOff => 'Novra 的 VPN 已在手机上关闭。';
  @override
  String get phoneVpnSettings => '手机的 VPN 设置';

  @override
  String get steadyMoved => '此服务器的部分线路在此网络上连接几秒后即被切断；连接已由另一条线路承载。';
  @override
  String get steadyNot => '此服务器的线路在此网络上无法保持：每条连接几秒后即被切断。网络可能在干扰服务器的地址。';
  @override
  String get stalled => "数据不通";

  @override
  String get stalledHint => "正在建立新的连接";

  @override
  String get silentOutside =>
      '国内网络可用，但通往国外的出口已关闭。Novra 会继续尝试。';

  @override
  String get silentAll => '网络没有任何回应。Novra 会继续尝试。';


  @override
  String get cdnTitle => '干净 IP';
  @override
  String get cdnBody => 'CDN 的常用地址被封锁时，它的其他地址往往仍可用。经 CDN 的线路会先尝试这些地址，并仍请求其服务器的名称。';
  @override
  String get cdnYours => '你的地址';
  @override
  String get cdnNoneYet => '暂无：添加在你的网络上可用的地址，或在下方查找。';
  @override
  String get cdnAdd => '添加地址';
  @override
  String get cdnAddHint => '104.16.0.1 或 172.64.0.1:2053；多个用空格分隔';
  @override
  String cdnBad(String address) => '\u2066$address\u2069 不是 IP 地址，无论带不带端口。';
  @override
  String get cdnFind => '查找干净 IP';
  @override
  String get cdnFindBody => '从当前网络，用网络放行的网站的名称试探 Cloudflare 的几百个地址，因此在你服务器的名称被封锁的地方也能找到。再让你服务器的 CDN 线路以它的各种形式经由其中最快的几个通过。能承载线路的地址会加入你的地址。约需一分钟。';
  @override
  String get cdnStart => '开始查找';
  @override
  String cdnChecking(int done, int total) => '正在经由最快的地址测试线路：${number('$done')} / ${number('$total')}。';
  @override
  String cdnAdded(int n) => '${number('$n')} 个地址可承载线路，现已排在你的地址最前面。';
  @override
  String get cdnNoneFound => '在此网络上没有地址能承载线路。请重试，或查找其他地址段。';
  @override
  String get cdnRanges => '查找范围';
  @override
  String get cdnRangesHint => '如 104.16.0.0/13 的地址段；留空则用 Cloudflare 的';
  @override
  String get cdnServer => '服务器';
  @override
  String get cdnNoWay => '你的服务器都没有经 CDN 的线路。';
  @override
  String get cdnWorks => '可承载线路';
  @override
  String cdnSummary(int n) => n == 0 ? '暂无' : '${number('$n')} 个地址';
  @override
  String get cdnStartTitle => 'CDN 与 TLS 线路如何开始';
  @override
  String get cdnStartBody => '有些网络会按连接所显示的名称阻断到 CDN 的连接，或直接到服务器的 TLS 连接。应用发现后，会向网络显示另一个名称来代替服务器的名称。这里无需改动：在你自行设置之前，使用服务器给出的或应用自带的内容。';
  @override
  String cdnFrom(String source) => switch (source) {
        'user' => '由你设置',
        'panel' => '来自你的服务器',
        _ => '应用自带',
      };
  @override
  String get cdnNames => '所显示的名称';
  @override
  String get cdnNamesBody => '每行一个，按尝试顺序：在你的网络上能打开的、位于 Cloudflare 之后的知名网站。留空：自动。';
  @override
  String cdnBadName(String name) => '\u2066$name\u2069 不是网站名称。';
  @override
  String get cdnTtl => '另一名称走多远（TTL）';
  @override
  String get cdnTtlAuto => '由应用测量';
  @override
  String get cdnTtlBody => '它必须越过过滤器而不到达 CDN。1 到 64 之间的数字；留空：自动。到服务器本身始终为自动。';
  @override
  String get cdnTwo => '分成两部分的形式';
  @override
  String get cdnSplit => '在多少字节后切开（split）';
  @override
  String get cdnSplitBody => '第一个数据包中有多少字节：只看它的过滤器无法从这几个字节看出这是 TLS。1 到 4 之间的数字；留空：自动。';
  @override
  String get cdnRecord => '第一个记录的大小（records）';
  @override
  String get cdnRecordBody => '第一条消息有多少字节放进两个 TLS 记录中的第一个。服务器的名称绝不会被切开。1 到 64 之间的数字；留空：自动。';
  @override
  String get cdnForms => '形式，按尝试顺序';
  @override
  String get cdnFormsBody => '隐藏服务器名称的形式（“藏在另一个名称之后”、“紧急字节”以及三种分成两部分的形式）仅在网络阻断过显示该名称的连接时才会尝试。';
  @override
  String get cdnNoForm => '至少要开启一种形式。';
  @override
  String get cdnAutomatic => '恢复自动';
  @override
  String get cdnStops => '此网络按连接所显示的名称阻断连接。';
  @override
  String cdnShown(String name) => '现在代替它显示的是：\u2066$name\u2069';
  @override
  String get cdnNoDecoys => '此系统无法发送只有网络能看到的消息，因此不会显示另一个名称。';
  @override
  String get cdnNoDisorder => '“${form('disorder')}”这种形式无法从此系统发送，在这里会被跳过。';
  @override
  String get cdnGiven => '在你的地址之后尝试。';
  @override
  String get warpSearchTitle => '在哪里查找 WARP';
  @override
  String get warpSearchBody => '许多网络会封锁 WARP 的部分地址，或在最初几个数据包之后中断到它的连接。应用会依次尝试这些列表，直到找到真正能传输数据的线路，并为该网络记住它。这里无需更改任何内容。你设置的内容会代替应用自带的列表，任何服务器都无法更改它。';
  @override
  String get warpAddresses => '地址';
  @override
  String get warpAddressesBody => '每行一个：一个地址、带端口的地址，或如 162.159.199.0/24 的地址段。留空：自动。';
  @override
  String get warpPorts => '端口';
  @override
  String get warpPortsBody => '1 到 65535 之间的数字，按尝试顺序。留空：自动。';
  @override
  String get warpInside => '检查隧道';
  @override
  String get warpFill => '试下载来源';
  @override
  String get warpFillBody => '每次 WARP 连接时，会通过隧道从此服务器下载 64 KB，以确认它真的能传输数据。该服务器必须像 Cloudflare 测速那样应答。留空：自动。';
  @override
  String get warpResolvers => '解析器';
  @override
  String get warpResolversBody => '通过隧道查询的解析器的 IP 地址，每行一个。留空：自动。';
  @override
  String get warpDevice => '注册设备';
  @override
  String get warpApi => 'Cloudflare 的 API';
  @override
  String get warpApiBody => '访问它所用的名称，或用 名称@地址 通过你指定的地址访问。每行一个，按尝试顺序。留空：自动。';
  @override
  String warpBad(String text) => '\u2066$text\u2069 不能用在这里。';


  @override
  String get support => '获取帮助';

}
