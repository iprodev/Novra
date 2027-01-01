// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
import 'rules.dart';
import 'strings.dart';

const _stages = {
  'warp-wg': 'WireGuard ile WARP',
  'warp-masque': 'MASQUE ile WARP',
  'warp-masque-h2': 'MASQUE ile WARP (HTTP/2)',
  'relay': 'Aktarma sunucusu',
  'socks5': 'SOCKS5 sunucusu',
  'noise-kcp': 'Şifreli oturum',
  'tls': 'TLS, bir web sitesi gibi',
  'reality': 'Reality, gerçek bir web sitesi gibi',
  'cdn': 'CDN üzerinden WebSocket',
  'quic': 'UDP üzerinden QUIC',
  'webrtc': 'WebRTC, görüntülü görüşme gibi',
  'xhttp': 'HTTP/2, web istekleri gibi',
  'xhttp-h3': 'HTTP/3, web istekleri gibi',
  'xhttp-plain': 'HTTP, web istekleri gibi',
  'ssh': 'SSH, uzaktan oturum gibi',
  'scrambled': 'Karıştırılmış TCP, deneysel',
  'dns': 'DNS tüneli',
  'direct': 'Bu ağ',
};

const _forms = {
  'whole': 'el sıkışma tek parça',
  'pieces': 'el sıkışma parça parça',
  'sni': 'ad küçük parçalarda',
  'stun': 'önce bir STUN isteği',
  'dns': 'önce bir DNS sorgusu',
  'own': 'önce bu ağ için yazılan paketler',
  'uneven': 'ikinci biçim',
  'plain': 'TLS\'siz',
  'relay': 'bir aktarıcı üzerinden',
  'ech': 'ad şifreli, ECH',
  'decoy': 'başka bir adın arkasında',
  'oob': 'adda acil bir bayt',
  'split': 'ilk baytlarından sonra kesik',
  'disorder': 'iki yarı, ikincisi önde',
  'records': 'iki TLS kaydında',
};

const _countries = {
  'ir': 'İran', 'cn': 'Çin', 'ru': 'Rusya', 'tm': 'Türkmenistan', 'tr': 'Türkiye', 'by': 'Belarus', //
  'mm': 'Myanmar', 'vn': 'Vietnam', 'pk': 'Pakistan', 'eg': 'Mısır', 'sa': 'Suudi Arabistan', //
  'ae': 'Birleşik Arap Emirlikleri', 'uz': 'Özbekistan', 'kz': 'Kazakistan', 'tj': 'Tacikistan', //
  'az': 'Azerbaycan', 'sy': 'Suriye', 'iq': 'Irak', 'af': 'Afganistan', 'cu': 'Küba', 've': 'Venezuela', //
  'et': 'Etiyopya', 'bd': 'Bangladeş', 'qa': 'Katar', 'bh': 'Bahreyn', 'om': 'Umman', 'kw': 'Kuveyt', //
  'jo': 'Ürdün', 'dz': 'Cezayir', 'in': 'Hindistan',
};

/// The app's words in Turkish.
class STr extends S {
  const STr();

  String get _device => onDesktop ? 'bilgisayar' : 'telefon';

  @override
  String get home => 'Ana sayfa';
  @override
  String get settings => 'Ayarlar';
  @override
  String get log => 'Kayıt';

  @override
  String state(EngineState s) => switch (s) {
    EngineState.idle => 'Bağlı değil',
    EngineState.connecting => 'Bağlanıyor',
    EngineState.connected => 'Bağlandı',
    EngineState.reconnecting => 'Yeniden bağlanıyor',
    EngineState.disconnecting => 'Bağlantı kesiliyor',
    EngineState.failed => 'Bağlanılamadı',
  };
  @override
  String get connect => 'Bağlan';
  @override
  String get disconnect => 'Bağlantıyı kes';
  @override
  String get cancel => 'İptal';
  @override
  String get thisPhone => onDesktop ? 'Bu bilgisayar' : 'Bu telefon';
  @override
  String get internet => 'İnternet';
  @override
  String get sent => 'Gönderilen';
  @override
  String get received => 'Alınan';
  @override
  String direct(String n) => '$n doğrudan ulaşıldı';
  @override
  String blocked(String n) => '$n reddedildi';
  @override
  String get vpnDenied => 'Novra\'nın bu telefonda VPN kurmak için izne ihtiyacı var.';
  @override
  String get waitingTitle => 'Motor bekleniyor';
  @override
  String get noEngine =>
      'Novra\'nın motoru bu bilgisayarın bir hizmeti olarak çalışır ve şu anda çalışmıyor. Kurulduktan sonra bilgisayarla birlikte başlar; şimdi başlatmak için:';
  @override
  String get notAllowed =>
      'Motor novra grubunun kullanıcılarına hizmet verir ve bu kullanıcı henüz o grupta değil. Gruba katılmak için (yeniden oturum açmaya gerek yok):';
  @override
  String get engineError => 'Motor gerektiği gibi yanıt vermedi:';
  @override
  String get tryAgain => 'Yeniden dene';
  @override
  String get noEngineHere => 'Novra\'nın motoru bu bilgisayarın bir hizmeti olarak çalışır; henüz kurulmamış ya da çalışmıyor. Kurulumu bilgisayarın parolasını bir kez ister.';
  @override
  String get installEngine => 'Motoru kur';
  @override
  String get updateEngine => 'Motoru güncelle';
  @override
  String get connectionMode => 'Bağlantı biçimi';
  @override
  String get modeVpn => 'VPN';
  @override
  String get modeVpnBody => 'Bilgisayardaki her program tünelden geçer.';
  @override
  String get modeProxy => 'Proxy';
  @override
  String get engineBehind => 'Bu uygulama, bilgisayarda çalışandan daha yeni bir motorla geldi.';
  @override
  String get modeProxyBody => systemProxyHere
      ? 'Tarayıcılar ve sistemin proxy ayarlarına uyan programlar tünelden geçer; geri kalanlar eskisi gibi.'
      : '127.0.0.1:1080 (SOCKS5) proxy\'sini kullanacak şekilde ayarlanan programlar tünelden geçer.';
  @override
  String get engineGone => 'Motor yanıt vermiyor; birkaç saniye sonra yeniden denenecek.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
  @override
  String form(String form) => _forms[form] ?? form;
  @override
  String alsoTrying(int n) => n == 1 ? 'Yanında bir yol daha deneniyor.' : 'Yanında $n yol daha deneniyor.';
  @override
  String extraWays(int n, {required bool split}) => split
      ? 'Aynı anda ${n + 1} yoldan taşınıyor.'
      : n == 1
          ? 'Bir yol daha hazır tutuluyor.'
          : '$n yol daha hazır tutuluyor.';
  @override
  String accountLeft(String left, String quota) => '$quota kotadan $left kaldı';
  @override
  String accountUsed(String used) => '$used kullanıldı';
  @override
  String accountUntil(String date, int days) => '$date tarihine kadar, $days gün kaldı';
  @override
  String get accountEnded => 'Süresi doldu';
  @override
  String refusal(String reason) => switch (reason) {
    'expired' => 'Bu aboneliğin süresi doldu. Bağlantıyı size veren kişiden yenilemesini isteyin.',
    'used_up' => 'Bu aboneliğin trafiği bitti. Bağlantıyı size veren kişiden daha fazlasını isteyin.',
    'disabled' => 'Bu abonelik kapatıldı. Bağlantıyı size veren kişiye sorun.',
    'too_many_devices' => 'Bu aboneliğin izin verdiği kadar cihaz zaten bağlı. Birinin bağlantısını kesin ya da bağlantıyı size veren kişiden daha fazlasını isteyin.',
    'device_blocked' => 'Bu cihaz bu abonelik için engellendi. Bağlantıyı size veren kişiye sorun.',
    _ => 'Sunucu bu aboneliği içeri almadı.',
  };
  @override
  String date(DateTime day) {
    const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  @override
  String get pasteLink => 'Bağlantı yapıştır';
  @override
  String get linkHint => 'novra://… veya https://…';
  @override
  String get add => 'Ekle';
  @override
  String get badLink => 'Bu, okunabilen bir novra:// bağlantısı değil.';
  @override
  String get warpTitle => 'WARP profili oluştur';
  @override
  String get warpBody =>
      'Cloudflare WARP\'a yeni bir cihaz kaydedilir ve onu kullanan profil bu ${_device}da saklanır. Devam ederek Cloudflare\'in WARP hizmet koşullarını kabul etmiş olursunuz.';
  @override
  String get make => 'Oluştur';
  @override
  String get makingWarp => 'Cloudflare\'e kaydediliyor…';
  @override
  String get copyLink => 'Bağlantıyı kopyala';
  @override
  String get linkCopied => 'Bağlantı kopyalandı';
  @override
  String get linkIsSecret => 'Bağlantı bu profilin anahtarlarını içerir. Yalnızca onu kullanması gereken biriyle paylaşın.';
  @override
  String get delete => 'Sil';
  @override
  String deleteQuestion(String name) => '“$name” silinsin mi?';
  @override
  String get used => 'Kullanımda';
  @override
  String added(String name) => '“$name” eklendi';

  @override
  String get showQr => 'QR kodu göster';
  @override
  String get qrBody =>
      'Başka bir telefondaki Novra ile tarayın. Bu profilin anahtarlarını içerir: yalnızca onu kullanması gereken birine gösterin.';
  @override
  String get qrTooLong => 'Bu profilin bağlantısı tek bir QR kod için fazla uzun. Bunun yerine bağlantıyı kopyalayın.';
  @override
  String get close => 'Kapat';
  @override
  String get scanQr => 'QR kod tara';
  @override
  String get qrFromPicture => 'Bir resimden';
  @override
  String get scanPrompt => 'Bir Novra profilinin QR kodunu çerçeveye getirin';
  @override
  String get noCamera => 'Novra kamerayı kullanamıyor. Telefonun ayarlarından izin verin ya da QR kodu bir resimden okuyun.';
  @override
  String get noQrInPicture => 'Bu resimde QR kod okunamadı.';
  @override
  String get noPictures => 'Bu telefonda resim seçecek bir uygulama yok.';
  @override
  String get notANovraQr => 'Bu QR kodda novra:// bağlantısı yok.';

  @override
  String get findResolvers => 'Çözümleyici bul';
  @override
  String get findResolversBody =>
      'Novra bu ağdan, bu profilin çözümleyicilerini ve herkese açık listelerdekileri dener, tünelini taşıyanları tutar. Bulunanlar profilde ilk sıraya geçer.';
  @override
  String searchProgress(int done, int total, int found) => total == 0 ? 'Başlıyor…' : '$total içinden $done denendi, $found bulundu.';
  @override
  String searchFound(int n) => n == 1
      ? 'Bir çözümleyici bulundu. Bundan sonra profilde ilk sırada.'
      : '$n çözümleyici bulundu. Bundan sonra profilde ilk sıradalar.';
  @override
  String get searchFailed => 'Bu ağdan tüneli taşıyan bir çözümleyici bulunamadı. Sunucusu kapalı ya da alan adı engellenmiş olabilir.';
  @override
  String get searchStopped => 'Arama durduruldu.';
  @override
  String get searchBusy => 'Zaten bir arama sürüyor.';
  @override
  String get searchOwn => 'Kendi çözümleyiciniz: önce o denenir';
  @override
  String get searchAddAndAgain => 'Ekle ve yeniden ara';
  @override
  String get serviceLocal => 'Bu ağınki';
  @override
  String dnsService(String name) => 'Hizmet: $name';
  @override
  String dnsBanned(int minutes) =>
      'Diğerleri yanıt verirken yanıt vermeyi bıraktı, engellenmiş gibi: ${number('$minutes')} dk sorulmayacak';
  @override
  String get stop => 'Durdur';
  @override
  String millis(int n) => '$n ms';

  @override
  String get apps => 'Uygulamalar';
  @override
  String get appsTitle => 'Novra\'yı kullanan uygulamalar';
  @override
  String appsMode(AppsMode mode) => switch (mode) {
    AppsMode.all => 'Tüm uygulamalar',
    AppsMode.only => 'Yalnızca seçilenler',
    AppsMode.except => 'Seçilenler dışındakiler',
  };
  @override
  String appsSummary(AppsMode mode, int chosen) => switch (mode) {
    AppsMode.all => 'Tüm uygulamalar Novra\'dan geçer.',
    AppsMode.only when chosen == 0 => 'Henüz uygulama seçilmedi, bu yüzden tüm uygulamalar Novra\'dan geçer.',
    AppsMode.only => chosen == 1 ? 'Yalnızca bir uygulama Novra\'dan geçer.' : 'Yalnızca $chosen uygulama Novra\'dan geçer.',
    AppsMode.except =>
      chosen == 1 ? 'Biri dışında tüm uygulamalar Novra\'dan geçer.' : '$chosen tanesi dışında tüm uygulamalar Novra\'dan geçer.',
  };
  @override
  String get appsNoneChosen => 'Hiç uygulama seçilmezse tüm uygulamalar Novra\'dan geçer.';
  @override
  String get searchApps => 'Uygulama ara';
  @override
  String get noApps => 'Uygulama bulunamadı.';
  @override
  String? appHint(String package) => switch (package) {
    'com.google.android.gms' => 'Birçok uygulamanın bildirimlerini getirir',
    'com.android.vending' => 'Uygulamaları indirir ve günceller',
    'com.android.providers.downloads' => 'Uygulamaların Android\'e verdiklerini indirir',
    _ => null,
  };

  @override
  String get orderOfWays => 'Yollar';
  @override
  String get orderBody =>
      'Bir yolu açıp kapatmak için üzerine dokunun; sırasını değiştirmek için noktalarından tutup sürükleyin. Novra açık yolları bu sırayla dener; bir ağda bağlanmış olan yol orada önce denenir.';
  @override
  String get wayOn => 'Denenir';
  @override
  String get oneWayOn => 'En az bir yol açık kalmalı.';
  @override
  String get moveUp => 'Yukarı taşı';
  @override
  String get moveDown => 'Aşağı taşı';
  @override
  String get dragToOrder => 'Sırayı değiştirmek için sürükleyin';
  @override
  String get save => 'Kaydet';

  @override
  String get warpQrNote =>
      'Bu tek bir WARP cihazıdır: iki telefon aynı anda kullanamaz. Başka bir telefon için yeni bir WARP profili oluşturup onu paylaşın.';
  @override
  String get searchZoneNote => 'Denenen her çözümleyici tünelin alan adını görür.';

  @override
  String get speedTest => 'Hız testi';
  @override
  String get fasterWay => 'Daha hızlı yol';
  @override
  String get start => 'Başla';
  @override
  String get again => 'Yeniden';
  @override
  String get failed => 'Olmadı';
  @override
  String get speedTitle => 'Tünel içinden hız';
  @override
  String get speedBody =>
      'Küçük bir isteğin ne kadar sürdüğünü ölçer, sonra tünel üzerinden Cloudflare\'in hız testine en fazla 8 saniye indirir ve 6 saniye yükler. En fazla 90 MB veri kullanır.';
  @override
  String get speedWorking => 'Ölçülüyor… yaklaşık 20 saniye.';
  @override
  String get download => 'İndirme';
  @override
  String get upload => 'Yükleme';
  @override
  String get latency => 'Gecikme';
  @override
  String mbit(int bps) => '${megabits(bps)} Mbit/s';
  @override
  String speedMoved(String bytes, String colo) =>
      colo.isEmpty ? '$bytes veri kullanıldı.' : '$bytes veri kullanıldı. Cloudflare veri merkezi: $colo.';
  @override
  String get fasterTitle => 'WARP\'a daha hızlı bir yol';
  @override
  String get fasterBody =>
      'Novra, WARP\'ın şu anki yoldan ve diğer adreslerinden ne kadar hızlı yanıt verdiğini ölçer ve belirgin biçimde daha hızlı olana geçer. Tünelden açık olan her şey o zaman yeniden başlar. En fazla yarım dakika.';
  @override
  String get fasterWorking => 'Ölçülüyor… en fazla yarım dakika.';
  @override
  String fasterMoved(int fromMs, int toMs) => fromMs == 0
      ? 'WARP\'ın ${millis(toMs)} içinde yanıt verdiği bir yola geçildi.'
      : 'Daha hızlı bir yola geçildi: WARP ${millis(fromMs)} yerine ${millis(toMs)} içinde yanıt veriyor.';
  @override
  String fasterNotUsed(int ms) =>
      'Daha hızlı bir yol yanıt verdi (${millis(ms)}), ama onun üzerinden bağlantı kurulamadı. Kullanılan yol kalıyor.';
  @override
  String fasterNone(int tried) => 'Diğer $tried yolun hiçbiri yanıt vermedi. Kullanılan yol kalıyor.';
  @override
  String fasterStayed(int ms, int tried, int answered) =>
      'Kullanılan yol en hızlısı: WARP ${millis(ms)} içinde yanıt veriyor. Diğer $tried yoldan $answered tanesi yanıt verdi, hiçbiri belirgin biçimde daha hızlı değil.';
  @override
  String get compareAgain => 'Karşılaştırmak için hız testini yeniden yapın.';

  @override
  String get off => 'Kapalı';
  @override
  String get otherCountry => 'Başka bir ülke';
  @override
  String get countryCodeHint => 'İki harfli kodu, örneğin de';
  @override
  String get noSuchCountry => 'Bu kod için bir liste yok.';
  @override
  String countryName(String code) => _countries[code] ?? code.toUpperCase();
  @override
  String get xrayHint => '{"routing": {"rules": [ … ]}}';
  @override
  String xrayOutbound(String tag) => '“$tag” çıkışına gidenler';
  @override
  String get connectedProfile => 'Bağlı profil';
  @override
  String get importNow => 'İçe aktar';
  @override
  String rulesImported(int n) => n == 1 ? 'Bir kural içe aktarıldı.' : '$n kural içe aktarıldı.';
  @override
  String get differently => 'Novra\'nın farklı yaptıkları:';
  @override
  String get notXray => 'Bu, okunabilen bir Xray yapılandırması değil.';
  @override
  String get nextConnection => 'Bir sonraki bağlantıda geçerli olur.';
  @override
  String get language => 'Dil';
  @override
  String get systemLanguage => onDesktop ? 'Sistemin dili' : 'Telefonun dili';
  @override
  String get about => 'Hakkında';
  @override
  String get aboutBody =>
      'Novra, GNU Affero Genel Kamu Lisansı sürüm 3 veya sonrası altında özgür bir yazılımdır. Sizinle ilgili hiçbir şeyi hiçbir yere göndermez.';
  @override
  String get version => 'Sürüm';
  @override
  String get engine => 'Motor';
  @override
  String get checkUpdate => 'Güncellemeyi denetle';
  @override
  String get details => 'Ayrıntılar';
  @override
  String get upToDate => 'Bu en yeni sürüm.';
  @override
  String newVersion(String version) => '$version sürümü çıktı.';
  @override
  String get getUpdate => 'İndir';
  @override
  String get updateFromSubscription => 'Abonelikten güncelle';
  @override
  String get subscriptionChanged => 'Güncellendi: yeni yollar bir sonraki bağlantıda kullanılır.';
  @override
  String get subscriptionSame => 'Zaten güncel.';
  @override
  String get experimental => 'Deneysel';
  @override
  String get masqueConnections => 'HTTP/2 üzerinden WARP için birden çok bağlantı';
  @override
  String get masqueConnectionsBody =>
      'MASQUE (HTTP/2) ile WARP tünelini bu kadar TCP bağlantısına yayar; bu, her bağlantıyı yavaşlatan bir ağda yardımcı olabilir. Cloudflare yalnızca birini tutabilir; o zaman tek bağlantıda kalır. Bir sonraki bağlantıda geçerli olur.';
  @override
  String get sendReports => 'Bağlantı raporları gönder';
  @override
  String get sendReportsBody =>
      'Sunucu, yollarından hangilerinin mobil ağınızda çalıştığını öğrenir. Adresinizi ya da açtıklarınızı asla.';
  @override
  String get waysHeading => 'Novra sunucusuna yollar';
  @override
  String get waysBody =>
      'Birden çok girişi (TLS, QUIC, reality…) olan bir Novra sunucusuna bağlantının nasıl taşınacağı. Bir sonraki bağlantıda geçerli olur.';
  @override
  String get waysOne => 'Tek';
  @override
  String get waysStandby => 'Yedekli';
  @override
  String get waysSplit => 'Bölünmüş';
  @override
  String get waysOneBody => 'Bir seferde bir yol. Durursa başka biri bulunur; bu birkaç saniye sürer.';
  @override
  String get waysStandbyBody =>
      'Bir yol daha hazır tutulur ve kullanılan yol durursa hemen yerini alır. Biraz daha fazla veri ve pil kullanır.';
  @override
  String get waysSplitBody =>
      'Trafik aynı anda birkaç yoldan gider: bazı ağlarda daha hızlıdır ve bir yol durduğunda hiçbir şey durmaz. Daha fazla pil kullanır.';
  @override
  String get waysMost => 'Aynı anda kaç yol';
  @override
  String get lanesTitle => "Sunucuya bağlantılar";
  @override
  String get lanesBody => "Her biri uygulamalarının açtıklarının bir kısmını taşır; yeni olan en az meşgul olana gider, böylece bir sayfa bir indirmenin arkasında beklemez. Daha çok bağlantı, biraz daha fazla pil.";
  @override
  String get renewTitle => "Bağlantıları yenile";
  @override
  String get renewBody => "Her bağlantı yaklaşık yarım saatte bir ya da yaklaşık bir gigabayttan sonra kesintisiz olarak yenisiyle değiştirilir: saatlerce süren bir bağlantıyı sansürcü daha kolay ayırt eder. NovraServer 0.33 veya sonrası gerekir.";
  @override
  String get learnTitle => "Her ağın sınırını öğren";
  @override
  String get learnBody => "Bazı ağlar her bağlantıyı belli bir miktar veriden ya da birkaç saniyeden sonra sessizce keser. Uygulama bu sınırı her ağ için öğrenir ve bundan sonra her bağlantıyı sınıra varmadan, kesintisiz olarak yenisiyle değiştirir. Hiçbir şeyin kesilmediği yerde hiçbir şey değişmez.";
  @override
  String get firstsTitle => "UDP'nin ilk paketleri";
  @override
  String get firstsBody => "Bazı ağların filtreleri bir UDP akışını ilk paketlerinden tanır ve neyin geçtiği operatörden operatöre değişir. Buraya yazdığınız, QUIC yollarının ve HTTP/\u20603 üzerinden XHTTP'nin paketlerinden önce gider; her ağda ve sunucunun verdiğinin yerine. Ne burada ne de sunucuda bir şey yazılıysa bu yollar yoktur.";
  @override
  String get firstsFromServer => "Sunucunun verdiği gibi";
  @override
  String get firstsTurns => "En çok dört. Her birine iki saniye verilir, sonra sıra bir sonrakine geçer; yanıt alan, bir dahaki sefere önce gider.";
  @override
  String firstsPackets(int n) => '$n paket';
  @override
  String firstsOne(String n) => "Başlangıç $n";
  @override
  String get firstsName => "Ad";
  @override
  String get firstsNameBody => "Raporlar hangisinin yanıt aldığını bu adla söyler.";
  @override
  String firstsPacket(String n) => "Paket $n";
  @override
  String get firstsAddPacket => "Paket ekle";
  @override
  String firstsDropPacket(String n) => "$n. paketi kaldır";
  @override
  String get firstsAdd => "Başka bir başlangıç ekle";
  @override
  String get firstsLanguage => "Bir paket nasıl yazılır";
  @override
  String get firstsLanguageBody => "Xray (exp türü noise) ve AmneziaWG (I1–I5) nasıl yazıyorsa öyle: onların metinleri olduğu gibi çalışır. Bir ile üç paket, her biri en çok 1250 bayt; her seferinde yeniden yapılır.";
  @override
  List<(String, String)> get firstsParts => const [
        ('<b 0d0a>', "bu baytlar, onaltılık, başında 0x olsa da olmasa da"),
        ('<r\u00a024>, <r\u00a010-20>', "bu kadar rastgele bayt"),
        ('<rc 5>', "rastgele harfler, a-z ve A-Z"),
        ('<rd 5>', "rastgele rakamlar"),
        ('<t>', "zaman, 4 bayt"),
        ('<c>', "sayaç, 4 bayt"),
        ('<n>', "8 rastgele bayt"),
      ];
  @override
  String firstsAt(String n, String what) => "$n. karakter: $what";
  @override
  String firstsWrongWhat(String what, String found) => switch (what) {
        'outside' => "“$found”, < ve > dışında",
        'open' => "“$found” sonrasında > yok",
        'part' => "“$found” diye bir parça yok; b, r, rc, rd, t, c ve n var",
        'hex' => "“$found” onaltılık rakam çiftleri değil",
        'count' => "“$found” ne bir sayı ne de 5-10 gibi iki sayı",
        'more' => "“$found” burada fazla: t, c ve n bir şey almaz",
        'empty' => "paket boş",
        'long' => "$found bayta varabilir; bir paket en çok 1250 bayttır",
        'name' => "“$found” bir ad değil: en çok 24 harf, rakam, boşluk, . _ ve -",
        'twice' => "“$found” adında iki tane var",
        'packets' => "bir başlangıçta bir ile üç paket olur",
        'many' => "bir ağ için en çok dört",
        _ => what,
      };
  @override
  String get checkWaysTitle => "Diğer yolları ara sıra dene";
  @override
  String get checkWaysBody => "Bağlıyken uygulama her 20–30 dakikada bir diğer yollarından bir ikisini kısa bir an dener (birkaç kilobayt); böylece kullanılan yol kesilirse burada hangilerinin çalıştığını bilir. Pil tasarrufu veya Veri Tasarrufu açıkken denemez.";
  @override
  String get phoneBrowserTitle => "Telefonun tarayıcısıyla WebRTC";
  @override
  String get phoneBrowserBody => "WebRTC girişleri kanallarını telefonun kendi tarayıcısıyla (WebView) açar: her paket böylece tarayıcının kendisinindir, bir taklit değil. Kapalıyken onları uygulama kendisi açar.";

  @override
  String get dnsHeading => 'DNS tüneli';
  @override
  String get dnsTitle => 'Çözümleyiciler ve kayıt türleri';
  @override
  String dnsSummary(int yours, bool replace, String record) {
    final whose = switch ((yours, replace)) {
      (0, _) => 'Profillerin kendi çözümleyicileri',
      (_, true) => 'Sizin ${number('$yours')} çözümleyiciniz, profillerinkinin yerine',
      _ => 'Sizin ${number('$yours')} çözümleyiciniz, profillerinkinin yanında',
    };
    return '$whose · ${dnsRecordName(record)}';
  }
  @override
  String get dnsAuto => 'Otomatik';
  @override
  String get dnsBody =>
      'DNS üzerinden çalışan her profil için. Çözümleyici, tünelin sorgularını sunucusuna iletir; ne kadar çoğu yanıt verirse tünel o kadar hızlı ve kararlı olur.';
  @override
  String get dnsYours => 'Çözümleyicileriniz';
  @override
  String get dnsNoneYet => 'Yok: her profilin kendi çözümleyicileri kullanılır.';
  @override
  String get dnsAdd => 'Çözümleyici ekle';
  @override
  String get dnsAddHint => '8.8.8.8, tls://1.1.1.1 ya da https://dns.google/dns-query; birden çoğu boşlukla ayrılarak';
  @override
  String get dnsModeAdd => 'Profilinkinin yanında';
  @override
  String get dnsModeReplace => 'Yerine';
  @override
  String get dnsModeAddBody => 'Önce sizinkilere sorulur, her profilin kendilerine de.';
  @override
  String get dnsModeReplaceBody => 'Yalnızca sizinkilere ve aramanın bulduklarına sorulur.';
  @override
  String get dnsRecord => 'Kayıt türü';
  @override
  String dnsRecordBody(String record) => switch (record) {
        'txt' => 'En çok yer; ilk engellenen tür de budur.',
        'aaaa' => 'TXT\'nin yarısı kadar yer. TXT\'nin engellendiği yerde geçer.',
        'a' => 'TXT\'nin beşte biri kadar yer. Yalnızca adreslerin geçtiği yerde çalışır. Sunucunun güncel olması gerekir.',
        _ => 'Her çözümleyiciye geçirdiği en geniş türle sorulur: önce TXT, sonra AAAA, sonra A. Çalışan, her ağ için hatırlanır.',
      };
  @override
  String get dnsLeftOut => 'Dışarıda bırakılanlar';
  @override
  String get dnsLetBackIn => 'Yeniden kullan';
  @override
  String get dnsAtOnce => 'Eklenen ya da dışarıda bırakılan çözümleyiciler hemen geçerli olur; gerisi bir sonraki bağlantıdan itibaren.';
  @override
  String get dnsHealth => 'Nasıl çalışıyorlar';
  @override
  String get dnsHealthNone => 'Her çözümleyicinin nasıl çalıştığını görmek için DNS üzerinden çalışan bir profile bağlanın.';
  @override
  String dnsLine(String record, int rttMs, int lossPct, int sharePct) => [
        if (record.isNotEmpty) dnsRecordName(record),
        if (rttMs > 0) millis(rttMs) else 'henüz yanıt vermedi',
        '${percent(lossPct)} yanıtsız',
        'sorgu payı ${percent(sharePct)}',
      ].join(' · ');
  @override
  String get dnsResting => 'Yanıt vermiyor; bir süre kenara alındı';
  @override
  String get dnsItself => 'Sunucunun kendisi';
  @override
  String dnsItselfLine(String over, int rttMs, int sharePct) => [
        if (over.isNotEmpty) over.toUpperCase(),
        if (rttMs > 0) millis(rttMs),
        'sorgu payı ${percent(sharePct)}',
      ].join(' · ');
  @override
  String get dnsItselfSilent => 'Bu ağda yanıt vermiyor; arada bir yeniden sorulur';
  @override
  String get dnsLastOne => 'En az bir çözümleyici kullanımda kalmalı.';
  @override
  String percent(int n) => '%${number('$n')}';

  @override
  String get emptyLog => 'Henüz bir şey yok. Motorun bağlanırken yaptıkları burada görünür.';
  @override
  String get copyAll => 'Tümünü kopyala';
  @override
  String get logCopied => 'Kayıt kopyalandı';
  @override
  String get saveLog => 'Dosyaya kaydet';
  @override
  String get logSaved => 'Kayıt dosyaya kaydedildi';
  @override
  String get clearLog => "Günlüğü temizle";
  @override
  String get logCleared => "Günlük temizlendi";

  @override
  String get somethingWrong => 'Olmadı';

  @override
  String number(String latin) => latin.replaceAll('.', ',');
  @override
  String get servers => 'Sunucular';
  @override
  String viaWay(String way) => '$way üzerinden';
  @override
  String get failedHere => 'Bu sunucunun hiçbir yolu bu ağda yanıt vermedi.';
  @override
  String get detailsAndSpeed => 'Ayrıntılar ve hız testi';
  @override
  String get chooseServer => 'Sunucu seç';
  @override
  String get manageServers => 'Sunucuları yönet';
  @override
  String get serversHint => 'Bağlanmak için bir sunucuya dokunun. Menüsü için bir sunucuya ya da aboneliğe parmağınızı basılı tutun.';
  @override
  String waysCount(int n) => '${number('$n')} yol';
  @override
  String get addServer => 'Sunucu ekle';
  @override
  String leftShort(String amount) => '$amount kaldı';
  @override
  String get connection => 'Bağlantı';
  @override
  String get more => 'Diğer';
  @override
  String get advanced => 'Gelişmiş';
  @override
  String get advancedSummary => 'Çözümleyiciler ve kayıt türü, deneysel';
  @override
  String get routingSummary => 'Ne tünelden, ne doğrudan gider';
  @override
  String rulesCount(int n) => '${number('$n')} kural';
  @override
  String get aboutAndUpdate => 'Hakkında ve güncellemeler';
  @override
  String get simple => 'Basit';
  @override
  String get advancedJson => 'Gelişmiş (JSON)';
  @override
  String get rulesHeading => 'Kurallar';
  @override
  String get rulesOrder => 'Sırayla: uyan ilk kural karar verir.';
  @override
  String get everythingElse => 'Geri kalan her şey';
  @override
  String get addRule => 'Kural ekle';
  @override
  String get newRule => 'Yeni kural';
  @override
  String get editRule => 'Kuralı düzenle';
  @override
  String get whatQuestion => 'Ne?';
  @override
  String get whatHappens => 'Ne olsun?';
  @override
  String kindName(RuleKind kind) => switch (kind) { RuleKind.site => 'Site veya alan adı', RuleKind.country => 'Bir ülke', RuleKind.list => 'Hazır liste', RuleKind.ip => 'IP adresi', RuleKind.home => 'Ev ağı', RuleKind.torrent => 'Torrent', RuleKind.advanced => 'Gelişmiş kural' };
  @override
  String get homeDetail => 'Yazıcı, modem ve Wi-Fi cihazları';
  @override
  String countrySites(String country) => '$country siteleri';
  @override
  String get countryDetail => 'Bu ülkenin siteleri ve adresleri';
  @override
  String get siteDetail => 've alt alan adları';
  @override
  String andMore(int n) => 've ${number('$n')} site daha';
  @override
  String get listDetail => 'Hazır liste';
  @override
  String get listAds => 'Reklamlar';
  @override
  String get listAdult => 'Yetişkin siteleri';
  @override
  String get ipDetail => 'Adresler';
  @override
  String get torrentDetail => 'Torrent uygulamaları';
  @override
  String get advancedDetail => 'Gelişmiş modda düzenlenir';
  @override
  String get sitesLabel => 'Siteler';
  @override
  String get sitesHelp => 'Alt alan adları da sayılır. Birden çok siteyi boşlukla ayır.';
  @override
  String get ipsLabel => 'Adresler';
  @override
  String get ipsHelp => '1.2.3.4 veya 10.0.0.0/8 gibi; birden çoğunu boşlukla ayır.';
  @override
  String get torrentHelp => 'Torrent, her bağlantının ilk baytlarından tanınır.';
  @override
  String get homeHelp => 'Yerel ağ: modem, yazıcılar ve evdeki ya da iş yerindeki cihazlar.';
  @override
  String get countryLabel => 'Ülke';
  @override
  String actionName(RuleAction action, {String server = ''}) => switch (action) { RuleAction.tunnel => 'Tünelden', RuleAction.direct => 'Doğrudan', RuleAction.block => 'Engelli', RuleAction.server => server.isEmpty ? 'Başka bir sunucudan' : '$server üzerinden' };
  @override
  String actionBody(RuleAction action) => switch (action) { RuleAction.tunnel => 'Bağlı olan sunucudan', RuleAction.direct => onDesktop ? 'Tünelsiz, bilgisayarın kendi internetiyle' : 'Tünelsiz, telefonun kendi internetiyle', RuleAction.block => 'Hiç açılmaz', RuleAction.server => 'Gerektiğinde kendisi bağlanır' };
  @override
  String get badSites => 'Bir site adını doğru yaz, örneğin example.com.';
  @override
  String get badAddresses => 'Bir adresi veya aralığı doğru yaz, örneğin 1.2.3.0/24.';
  @override
  String get chooseOne => 'Birini seç.';
  @override
  String get noOtherServer => 'Başka sunucu yok; önce bir tane ekle.';
  @override
  String get tryLabel => 'Bu site nereden gider?';
  @override
  String get tryIt => 'Dene';
  @override
  String byRule(int n, String title) => '${number('$n')}. kuralla ($title)';
  @override
  String get byOtherwise => '"Geri kalan her şey" ile';
  @override
  String decided(String action, String by) => '$action, $by';
  @override
  String get routingHelpTitle => 'Kurallar nasıl çalışır?';
  @override
  String get routingHelpBody => 'Bir uygulama bir yere her bağlandığında kurallara yukarıdan aşağı bakılır ve uyan ilk kural karar verir: tünelden, doğrudan, engelli ya da başka bir sunucudan. Hiçbiri uymazsa "Geri kalan her şey" karar verir.\n\nSırayı, kuralın yanındaki tutamacı sürükleyerek değiştir. Düzenlemek ya da silmek için kurala dokun.\n\nBir sitenin nereden gittiğini görmek için onu "Bu site nereden gider?" altına yaz.';
  @override
  String get jsonNote => 'Basit moddaki kuralların aynısı, JSON olarak. Burada yapılan bir değişiklik orada da görünür.';
  @override
  String jsonOk(int n) => 'Doğru: ${number('$n')} kural';
  @override
  String jsonBad(String why) => 'Doğru değil: $why';
  @override
  String get notRouting => 'Bir JSON nesnesi olmalı, örneğin { "rules": [ … ] }.';
  @override
  String get formatHelp => 'Biçim rehberi';
  @override
  String get formatHelpBody => 'Her kural, bunlardan bir ya da birkaçını ve bir "action" (tunnel, direct ya da block) veya "outbound" (başka bir sunucunun kimliği) içeren bir nesnedir:\n\n"domain_suffix": siteler ve alt alan adları\n"domain": adlar; full:, domain:, keyword:, regexp: ya da geosite: ile\n"ip": adresler, aralıklar ya da geoip:\n"list": listeler, örneğin "ir" ya da "private"\n"port", "network" ve "protocol"\n\n"default" geri kalan her şeye ne olacağını söyler.';
  @override
  String importedToSave(int n) => '${number('$n')} kural içe aktarıldı. Tutmak için kaydet.';
  @override
  String get discardQuestion => 'Değişiklikler kaydedilmeden çıkılsın mı?';
  @override
  String get discard => 'Vazgeç';
  @override
  String get saved => 'Kaydedildi';
  @override
  String get routing => 'Yönlendirme';
  @override
  String get noProfilesTitle => 'Henüz sunucu yok';
  @override
  String get noProfilesBody => 'Sunucu, internete ulaşmanın bir yoludur. Sana verilen novra:// bağlantısını veya QR kodunu ekle ya da ücretsiz bir WARP oluştur.';
  @override
  String get makeWarp => 'Ücretsiz WARP oluştur';
  @override
  String get importXray => "v2rayNG veya Xray'den içe aktar";
  @override
  String get importXrayBody => 'Bir Xray ya da v2rayNG yapılandırmasını, tamamını veya yalnızca yönlendirme bölümünü yapıştır. Kuralları düzenleyicide bunların yerine geçer; kaydetmedikçe hiçbir şey değişmez.';
  @override
  String get noProfile => 'Henüz sunucu yok';

  @override
  String get localProfiles => 'Burada eklenenler';
  @override
  String serversCount(int n) => '$n sunucu';
  @override
  String updatedAgo(Duration d) => d.inMinutes < 1 ? 'az önce güncellendi' : d.inMinutes < 60 ? '${d.inMinutes} dk önce güncellendi' : d.inHours < 48 ? '${d.inHours} sa önce güncellendi' : '${d.inDays} gün önce güncellendi';
  @override
  String get pingAll => 'Tüm sunuculara ping';
  @override
  String get ping => 'Ping';
  @override
  String milliseconds(int ms) => '$ms ms';
  @override
  String get pingTimeout => 'Zaman aşımı';

  @override
  String get pingChoked => 'Boğuluyor';
  @override
  String get pingInUse => 'kullanımda';
  @override
  String get pingNoWay => 'açık yol yok';
  @override
  String get pingFailed => 'başarısız';
  @override
  String get pingSameKind => 'aynı tür';
  @override
  String get sortBy => 'Sıralama';
  @override
  String get sortAdded => 'Eklenme sırası';
  @override
  String get sortName => 'Ad';
  @override
  String get sortPing => 'Ping';
  @override
  String get updateSubscriptions => 'Tüm abonelikleri güncelle';
  @override
  String get deleteTimedOut => 'Yanıt vermeyen sunucuları sil';
  @override
  String deleteTimedOutQuestion(int n) => '$n sunucu zamanında yanıt vermedi. Silinsin mi?';
  @override
  String get editSubscription => 'Abonelik ayarları';
  @override
  String get subscriptionName => 'Ad';
  @override
  String get subscriptionNameHelp => 'İsteğe bağlı: boşsa sağlayıcının verdiği ad ya da adresi.';
  @override
  String get subscriptionAddress => 'Adres (URL)';
  @override
  String get autoUpdate => 'Otomatik güncelle';
  @override
  String get autoUpdateOff => 'Kapalı';
  @override
  String get autoUpdateFromPanel => 'Sağlayıcının dediği gibi';
  @override
  String autoUpdateFromPanelEvery(String every) => 'Sağlayıcının dediği gibi ($every)';
  @override
  String everyHours(int n) => n == 1 ? 'Her saat' : '$n saatte bir';
  @override
  String get updateNow => 'Şimdi güncelle';
  @override
  String get deleteSubscription => 'Aboneliği sil';
  @override
  String deleteSubscriptionQuestion(String name, int n) => '$name ve ${serversCount(n)} silinsin mi?';
  @override
  String get subscriptionGone => 'Bu abonelik artık yok.';
  @override
  String get badPage => 'Bu bir adres değil: https:// ile başlar';
  @override
  String connectedOver(String way) => '$way üzerinden bağlı';
  @override
  String get exitAddress => 'Çıktığınız yer';
  @override
  String get askingAddress => 'Çıktığınız yer soruluyor…';
  @override
  String get addressUnknown => 'Çıktığınız yer sorulamadı.';
  @override
  String get addressNetwork => 'Ağ';
  @override
  String get addressCountry => 'Ülke';
  @override
  String get addressPlace => 'Şehir';
  @override
  String get addressCoordinates => 'Enlem, boylam';
  @override
  String get geoFiles => 'Coğrafi listeler';
  @override
  String get geoFilesSummary => 'Kurallar için her ülkenin siteleri ve adresleri';
  @override
  String get geoFilesBody => 'Kurallar bir ülkenin sitelerini, adreslerini ve reklam gibi listeleri bu iki dosyadan bilir. Novra ile gelirler; yeniden indirilirlerse daha yenidirler.';
  @override
  String get geoSites => 'Siteler (geosite)';
  @override
  String get geoAddresses => 'Adresler (geoip)';
  @override
  String get geoBuiltIn => 'yerleşik';
  @override
  String geoDownloaded(String date) => '$date indirildi';
  @override
  String geoLists(int n) => '$n liste';
  @override
  String get geoUpdateBoth => 'İkisini de yeniden indir';
  @override
  String get geoNext => 'Bağlıyken tünel üzerinden, değilse doğrudan. Kurallar onları bir sonraki bağlantıdan itibaren okur.';
  @override
  String get tunnelDns => 'DNS';
  @override
  String get tunnelDnsBody => 'Uygulamaların sorduğu adların tünel üzerinden sorulduğu yer: yolda kimse okumasın diye HTTPS (DoH) ya da TLS (DoT) ile.';
  @override
  String get dnsOwn => 'Kendininki';
  @override
  String get dnsOwnHint => 'https://1.1.1.1/dns-query';
  @override
  String get dnsOwnHelp => 'Her satıra bir tane, sırayla sorulur: https://… (DoH), tls://… (DoT), tcp://… ya da udp://… (DoU; yol UDP taşımıyorsa TCP ile)';
  @override
  String get byDefault => 'Varsayılan';
  @override
  String get ipVersion => 'IP sürümü';
  @override
  String get ipv4And6 => 'IPv4 ve IPv6';
  @override
  String get ipv4Only => 'Yalnızca IPv4';
  @override
  String get ipv4OnlyBody => 'IPv6 olmayan sunucular ve onunla iyi çalışmayan uygulamalar için. IPv6 tünelin içinde tutulur, böylece onun dışından gitmez.';
  @override
  String get keepTunnel => 'Geçerken tüneli koru';
  @override
  String get keepTunnelBody => 'Başka bir sunucu bağlanırken hiçbir şey tünelin dışından gitmez.';
  @override
  String get alwaysOn => 'Her zaman açık VPN';
  @override
  String get alwaysOnBody => 'Telefonun VPN ayarları: Novra’yı hep açık tutmak ve onsuz gideni engellemek için';
  @override
  String get pingSettings => 'Ping';
  @override
  String secondsShort(int n) => '$n sn';
  @override
  String get pingBody => 'Ping, bağlanırken olduğu gibi her sunucu üzerinden küçük bir sayfa ister ve yanıtın ne kadar sürdüğünü söyler.';
  @override
  String get pingWait => 'En fazla bekle';
  @override
  String get pingTogether => 'Aynı anda sunucu';
  @override
  String get pingPage => 'İstenen sayfa';
  @override
  String get pingPageHelp => 'Boş: bunun için yapılmış, hiçbir şey döndürmeyen bir sayfa.';
  @override
  String get subscriptionsSettings => 'Abonelikler';
  @override
  String get subscriptionsSettingsSummary => 'Güncelleme ve uygulamanın kendine verdiği ad';
  @override
  String get updateOnOpen => 'Uygulama açılınca güncelle';
  @override
  String get updateOnOpenBody => 'Novra her açıldığında, kendi aralığından ayrı olarak her abonelik yeniden alınır.';
  @override
  String get userAgent => 'Uygulamanın verdiği ad (User-Agent)';
  @override
  String get userAgentBody => 'Bazı sağlayıcılar soran uygulamaya göre farklı verir. Novra’nın kendi paneli başka bir ada ihtiyaç duymaz.';
  @override
  String get userAgentOwn => 'Başka bir ad';
  @override
  String get share => 'Bu ağda paylaş';
  @override
  String get shareBody => 'Bu Wi-Fi’deki ya da bu telefonun erişim noktasındaki diğer cihazlar, aşağıdaki ad ve parolayla bu proxy’ler üzerinden tünelden geçebilir.';
  @override
  String get shareWhere => 'Diğer cihazda ayarlayın';
  @override
  String get shareNoNetwork => 'Bu telefon hiçbir Wi-Fi’de değil ve erişim noktası açmıyor.';
  @override
  String get shareNext => 'Bir sonraki bağlantıda geçerli olur.';
  @override
  String get newPassword => 'Yeni parola oluştur';
  @override
  String get userName => 'Kullanıcı adı';
  @override
  String get password => 'Parola';
  @override
  String get copied => 'Kopyalandı';
  @override
  String get on => 'Açık';
  @override
  String get backup => 'Yedek';
  @override
  String get backupSummary => 'Sunucular ve ayarlar, bir dosyada';
  @override
  String get backupBody => 'Bir yedek her sunucuyu, geldikleri abonelikleri ve ayarları içerir: saklamak ya da başka bir telefona taşımak için.';
  @override
  String get exportBackup => 'Yedek kaydet';
  @override
  String get importBackup => 'Yedeği geri yükle';
  @override
  String get backupBeside => 'Buradaki sunucuların yanına';
  @override
  String get backupInPlace => 'Buradaki sunucuların yerine';
  @override
  String get backupSaved => 'Yedek kaydedildi.';
  @override
  String backupTaken(int n) => 'Geri yüklendi: ${serversCount(n)}.';
  @override
  String get backupSecret => 'Yedek, bağlantılar gibi sunucuların anahtarlarını içerir: kendinize saklayın.';
  @override
  String get savedInDownloads => 'İndirilenler klasörüne';
  @override
  String get noFiles => 'Burada dosya seçmenin yolu yok.';
  @override
  String get reset => 'Sıfırla';
  @override
  String get resetBody => 'Her birini ayrı ayrı ilk hâline döndürün.';
  @override
  String get resetServers => 'Tüm sunucuları sil';
  @override
  String get resetServersBody => 'Ve abonelikler; kullanımdaki kalır';
  @override
  String get resetServersQuestion => 'Tüm sunucular ve abonelikler silinsin mi?';
  @override
  String get resetRouting => 'Yönlendirme kuralları';
  @override
  String get resetRoutingBody => 'Yeni kurulumdaki gibi';
  @override
  String get resetRoutingQuestion => 'Yönlendirme kuralları ilk hâline dönsün mü?';
  @override
  String get resetGeo => 'Coğrafi listeler';
  @override
  String get resetGeoBody => 'İndirilenlerin yerine Novra ile gelenler';
  @override
  String get resetGeoQuestion => 'İndirilen listeler kaldırılsın mı?';
  @override
  String get resetDns => 'DNS';
  @override
  String get resetDnsBody => 'Tünel üzerinden ve DNS üzerinden, geldikleri gibi';
  @override
  String get resetDnsQuestion => 'DNS ayarları ilk hâline dönsün mü?';
  @override
  String get resetDone => 'Tamam.';
  @override
  String get novraOnline => 'Web’de ve Telegram’da Novra';
  @override
  String get website => 'Web sitesi';
  @override
  String get websiteBody => 'Kılavuzlar ve Novra hakkında daha fazlası';
  @override
  String get telegramChannel => 'Kanal';
  @override
  String get telegramChannelBody => 'Haberler ve yeni sürümler';
  @override
  String get telegramGroup => 'Grup';
  @override
  String get telegramGroupBody => 'Sorular ve yardım';
  @override
  String get disclaimer => 'Novra kendi sunucusunu vermez ve yaptıklarınızdan hiçbir şey toplamaz. Eklediğiniz sunucular sizin ya da sağlayıcınızındır.';


  @override
  String get autoConnect => 'Otomatik bağlantı';
  @override
  String autoConnecting(String server) => 'En iyisi $server: ona bağlanılıyor.';
  @override
  String get autoNoneAnswered => 'Bu aboneliğin hiçbir sunucusu yanıt vermedi.';


  @override
  String get appearance => 'Görünüm';
  @override
  String get appearanceSystem => 'Telefondaki gibi';
  @override
  String get appearanceLight => 'Açık';
  @override
  String get appearanceDark => 'Koyu';


  @override
  String get logLevel => 'Günlük düzeyi';
  @override
  String get logLevelDebugHelp => 'Her şey, nedenini bulmak için';
  @override
  String get logLevelInfoHelp => 'Olanlar (varsayılan)';
  @override
  String get logLevelWarnHelp => 'Yalnızca sorunlar';
  @override
  String get logLevelErrorHelp => 'Yalnızca hatalar';
  @override
  String get logLevelNoneHelp => 'Hiçbir şey';


  @override
  String get vpnTakenOther => 'Novra’nın yerini başka bir VPN aldı. Onu kapat ve yeniden bağlan.';
  @override
  String get vpnTakenOff => 'Novra’nın VPN’i telefonda kapatıldı.';
  @override
  String get phoneVpnSettings => 'Telefonun VPN ayarları';

  @override
  String get steadyMoved => 'Bu sunucunun bazı yolları bu ağda bağlandıktan birkaç saniye sonra kesiliyor; bağlantıyı başka bir yol taşıyor.';
  @override
  String get steadyNot => 'Bu sunucunun yolları bu ağda tutunmuyor: her biri bağlandıktan birkaç saniye sonra kesiliyor. Ağ, sunucunun adresini engelliyor olabilir.';
  @override
  String get stalled => "Veri geçmiyor";

  @override
  String get stalledHint => "yeni bir bağlantı kuruluyor";

  @override
  String get silentOutside =>
      'Ülke içindeki internet çalışıyor, ama dışarıya çıkış kapalı. Novra denemeyi sürdürüyor.';

  @override
  String get silentAll => 'Ağdan hiçbir yanıt gelmiyor. Novra denemeyi sürdürüyor.';


  @override
  String get cdnTitle => 'Temiz IP\'ler';
  @override
  String get cdnBody => 'Bir CDN\'nin olağan adresleri engellendiğinde başka adresleri çoğu zaman açıktır. CDN üzerinden geçen yollar önce bunları dener ve yine sunucularının adını ister.';
  @override
  String get cdnYours => 'Adresleriniz';
  @override
  String get cdnNoneYet => 'Henüz yok: ağınızda çalışanları ekleyin ya da aşağıda bulun.';
  @override
  String get cdnAdd => 'Adres ekle';
  @override
  String get cdnAddHint => '104.16.0.1 ya da 172.64.0.1:2053; birden çoğu boşlukla ayrılarak';
  @override
  String cdnBad(String address) => '\u2066$address\u2069 bir IP adresi değil, ne tek başına ne de portla.';
  @override
  String get cdnFind => 'Temiz IP bul';
  @override
  String get cdnFindBody => 'Bu ağdan, Cloudflare\'in birkaç yüz adresi ağların geçirdiği sitelerin adlarıyla denenir; böylece arama, sunucunuzun adının engellendiği yerde de işler. Sonra sunucunuzun CDN yolu, bütün biçimleriyle, en hızlılardan geçirilir. Yolu taşıyanlar adreslerinize eklenir. Yaklaşık bir dakika sürer.';
  @override
  String get cdnStart => 'Aramayı başlat';
  @override
  String cdnChecking(int done, int total) => 'Yol en hızlılardan geçiriliyor: ${number('$total')} içinden ${number('$done')}.';
  @override
  String cdnAdded(int n) => '${number('$n')} adres yolu taşıyor; artık adreslerinizin başında.';
  @override
  String get cdnNoneFound => 'Bu ağdan hiçbir adres yolu taşımadı. Yeniden deneyin ya da başka aralıklarda arayın.';
  @override
  String get cdnRanges => 'Nerede aranacak';
  @override
  String get cdnRangesHint => '104.16.0.0/13 gibi aralıklar; boşsa Cloudflare\'inkiler';
  @override
  String get cdnServer => 'Sunucu';
  @override
  String get cdnNoWay => 'Sunucularınızın hiçbirinde CDN üzerinden bir yol yok.';
  @override
  String get cdnWorks => 'Yolu taşıyor';
  @override
  String cdnSummary(int n) => n == 0 ? 'Henüz yok' : '${number('$n')} adres';
  @override
  String get cdnStartTitle => 'CDN ve TLS yolu başlangıcı';
  @override
  String get cdnStartBody => 'Bazı ağlar CDN bağlantılarını ya da sunucunun kendisine giden TLS bağlantılarını gösterdikleri ada göre durdurur. Uygulama bunu görünce ağa sunucunun adı yerine başka bir ad gösterir. Burada bir şey değiştirmen gerekmez: kendininkini koyana kadar sunucunun verdiği ya da uygulamayla gelen kullanılır.';
  @override
  String cdnFrom(String source) => switch (source) {
        'user' => 'Sen ayarladın',
        'panel' => 'Sunucundan',
        _ => 'Uygulamayla gelir',
      };
  @override
  String get cdnNames => 'Gösterilen adlar';
  @override
  String get cdnNamesBody => 'Her satırda bir tane, deneme sırasıyla: ağında açılan, Cloudflare arkasındaki bilinen siteler. Boş: otomatik.';
  @override
  String cdnBadName(String name) => '\u2066$name\u2069 bir site adı değil.';
  @override
  String get cdnTtl => 'Öteki ad ne kadar uzağa gider (TTL)';
  @override
  String get cdnTtlAuto => 'Uygulama ölçer';
  @override
  String get cdnTtlBody => 'Filtreyi geçmeli, CDN\'e ulaşmamalı. 1 ile 64 arası bir sayı; boş: otomatik. Sunucunun kendisi için her zaman otomatiktir.';
  @override
  String get cdnTwo => 'İki parçalı biçimler';
  @override
  String get cdnSplit => 'Kaç bayttan sonra kesilsin (split)';
  @override
  String get cdnSplitBody => 'İlk pakette kaç bayt gider: ona bakarak karar veren bir filtre, bu kadarından bunun TLS olduğunu anlayamaz. 1 ile 4 arası bir sayı; boş: otomatik.';
  @override
  String get cdnRecord => 'İlk kaydın boyu (records)';
  @override
  String get cdnRecordBody => 'İlk iletinin kaç baytı iki TLS kaydının ilkinde gider. Sunucunun adı hiçbir zaman kesilmez. 1 ile 64 arası bir sayı; boş: otomatik.';
  @override
  String get cdnForms => 'Biçimler, deneme sırasıyla';
  @override
  String get cdnFormsBody => 'Sunucunun adını gizleyen biçimler («başka bir adın arkasında», «acil bayt» ve iki parçalı üç biçim) yalnızca ağın onu gösteren bir bağlantıyı durdurduğu yerde denenir.';
  @override
  String get cdnNoForm => 'En az bir biçim açık kalmalı.';
  @override
  String get cdnAutomatic => 'Otomatiğe dön';
  @override
  String get cdnStops => 'Bu ağ bağlantıları gösterdikleri ada göre durduruyor.';
  @override
  String cdnShown(String name) => 'Şu anda yerine gösterilen: \u2066$name\u2069';
  @override
  String get cdnNoDecoys => 'Bu sistemden yalnızca ağın göreceği bir ileti gönderilemez; bu yüzden başka bir ad gösterilmez.';
  @override
  String get cdnNoDisorder => '«${form('disorder')}» biçimi bu sistemden gönderilemez; burada atlanır.';
  @override
  String get cdnGiven => 'Seninkilerden sonra denenir.';
  @override
  String get warpSearchTitle => 'WARP nerede aranır';
  @override
  String get warpSearchBody => 'Birçok ağ WARP\'ın bazı adreslerini engeller ya da ona kurulan bağlantıyı ilk paketlerinden sonra durdurur. Uygulama, gerçekten veri taşıyan bir yol bulana kadar bu listeleri dener ve onu o ağ için hatırlar. Burada bir şeyi değiştirmen gerekmez. Koyduğun değer uygulamanın kendi listesinin yerini alır ve hiçbir sunucu onu değiştiremez.';
  @override
  String get warpAddresses => 'Adresler';
  @override
  String get warpAddressesBody => 'Her satırda bir tane: bir adres, portuyla bir adres ya da 162.159.199.0/24 gibi bir aralık. Boş: otomatik.';
  @override
  String get warpPorts => 'Portlar';
  @override
  String get warpPortsBody => '1 ile 65535 arası sayılar, deneme sırasıyla. Boş: otomatik.';
  @override
  String get warpInside => 'Tünelin denetlenmesi';
  @override
  String get warpFill => 'Deneme indirmesi';
  @override
  String get warpFillBody => 'WARP her bağlandığında, gerçekten veri taşıdığını görmek için bu sunucudan tünel içinden 64 KB indirilir. Sunucu, Cloudflare\'in hız testi gibi yanıt vermelidir. Boş: otomatik.';
  @override
  String get warpResolvers => 'Çözümleyiciler';
  @override
  String get warpResolversBody => 'Tünel içinden sorulan çözümleyicilerin IP adresleri, her satırda bir tane. Boş: otomatik.';
  @override
  String get warpDevice => 'Cihazın kaydı';
  @override
  String get warpApi => 'Cloudflare API\'si';
  @override
  String get warpApiBody => 'Ona ulaşılan ad ya da seçtiğin bir adresten ulaşmak için ad@adres. Her satırda bir tane, deneme sırasıyla. Boş: otomatik.';
  @override
  String warpBad(String text) => '\u2066$text\u2069 burada kullanılamaz.';


  @override
  String get support => 'Destek';

}
