// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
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
  'xhttp': 'HTTP/2 üzerinden XHTTP',
  'ssh': 'SSH, uzaktan oturum gibi',
  'dns': 'DNS tüneli',
  'direct': 'Bu ağ',
};

const _forms = {
  'whole': 'el sıkışma tek parça',
  'pieces': 'el sıkışma parça parça',
  'sni': 'ad küçük parçalarda',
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
  String get profiles => 'Profiller';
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
  String get noProfile => 'Henüz profil yok';
  @override
  String get chooseProfile => 'Profil ekle';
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
  String get engineGone => 'Motor yanıt vermiyor; birkaç saniye sonra yeniden denenecek.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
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
    _ => 'Sunucu bu aboneliği içeri almadı.',
  };
  @override
  String date(DateTime day) {
    const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  @override
  String get noProfilesTitle => 'Henüz bir çıkış yolu yok';
  @override
  String get noProfilesBody =>
      'Profil, internete ulaşmanın bir yoludur. Size verilen bir novra:// bağlantısını yapıştırın ya da ücretsiz bir WARP profili oluşturun.';
  @override
  String get pasteLink => 'Bağlantı yapıştır';
  @override
  String get makeWarp => 'WARP profili oluştur';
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
  String get tries => 'Sırayla dener';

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
      'Novra açık olan yolları bu sırayla dener. Bir yol bir ağda bağlandığında, bir dahaki sefere orada önce o denenir; kaydettiğiniz yeni sıra baştan başlar. Kapatılan yol saklanır, denenmez.';
  @override
  String get wayOn => 'Denenir';
  @override
  String get oneWayOn => 'En az bir yol açık kalmalı.';
  @override
  String get moveUp => 'Yukarı taşı';
  @override
  String get moveDown => 'Aşağı taşı';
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
  String get routing => 'Tünelden ne geçer';
  @override
  String get countryDirect => 'Bir ülkenin içindeki sitelere doğrudan ulaş';
  @override
  String get countryDirectBody =>
      'Bankalar ve kamu hizmetleri çoğu zaman yurt dışından gelen ziyaretçileri reddeder. Seçilen ülkenin içindeki hedefler tünelden geçmez.';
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
  String get importXray => 'Xray yönlendirmesini içe aktar';
  @override
  String get importXrayBody =>
      'Bir Xray yapılandırmasını, tamamını ya da yalnızca yönlendirme bölümünü yapıştırın. Kuralları buradaki kuralların yerini alır; Novra\'nın Xray gibi yapamadığı şeyler belirtilir.';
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
  String rulesInUse(int n) => n == 1 ? 'Bir kural kullanımda' : '$n kural kullanımda';
  @override
  String get removeRules => 'Kuralları kaldır';
  @override
  String get notXray => 'Bu, okunabilen bir Xray yapılandırması değil.';
  @override
  String get localDirect => 'Yerel ağa doğrudan ulaş';
  @override
  String get localDirectBody => 'Kendi Wi-Fi ağınızdaki yazıcılar, modemler ve diğer cihazlar.';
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
  String get somethingWrong => 'Olmadı';

  @override
  String number(String latin) => latin.replaceAll('.', ',');
}
