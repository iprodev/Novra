// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
import 'strings.dart';

const _stages = {
  'warp-wg': 'WARP через WireGuard',
  'warp-masque': 'WARP через MASQUE',
  'warp-masque-h2': 'WARP через MASQUE (HTTP/2)',
  'relay': 'Сервер-ретранслятор',
  'socks5': 'Сервер SOCKS5',
  'noise-kcp': 'Зашифрованный сеанс',
  'tls': 'TLS, как веб-сайт',
  'reality': 'Reality, как настоящий сайт',
  'cdn': 'WebSocket через CDN',
  'quic': 'QUIC поверх UDP',
  'xhttp': 'XHTTP поверх HTTP/2',
  'ssh': 'SSH, как удалённый вход',
  'dns': 'DNS-туннель',
  'direct': 'Эта сеть',
};

const _forms = {
  'whole': 'рукопожатие целиком',
  'pieces': 'рукопожатие по частям',
  'sni': 'имя мелкими частями',
};

const _countries = {
  'ir': 'Иран', 'cn': 'Китай', 'ru': 'Россия', 'tm': 'Туркменистан', 'tr': 'Турция', 'by': 'Беларусь', //
  'mm': 'Мьянма', 'vn': 'Вьетнам', 'pk': 'Пакистан', 'eg': 'Египет', 'sa': 'Саудовская Аравия', 'ae': 'ОАЭ', //
  'uz': 'Узбекистан', 'kz': 'Казахстан', 'tj': 'Таджикистан', 'az': 'Азербайджан', 'sy': 'Сирия', //
  'iq': 'Ирак', 'af': 'Афганистан', 'cu': 'Куба', 've': 'Венесуэла', 'et': 'Эфиопия', 'bd': 'Бангладеш', //
  'qa': 'Катар', 'bh': 'Бахрейн', 'om': 'Оман', 'kw': 'Кувейт', 'jo': 'Иордания', 'dz': 'Алжир', 'in': 'Индия',
};

/// One, few or many, as Russian counts: 1 приложение, 2 приложения, 5
/// приложений.
String _plural(int n, String one, String few, String many) {
  final ten = n % 10, hundred = n % 100;
  if (ten == 1 && hundred != 11) return one;
  if (ten >= 2 && ten <= 4 && (hundred < 12 || hundred > 14)) return few;
  return many;
}

/// The app's words in Russian.
class SRu extends S {
  const SRu();

  @override
  String get home => 'Главная';
  @override
  String get profiles => 'Профили';
  @override
  String get settings => 'Настройки';
  @override
  String get log => 'Журнал';

  @override
  String state(EngineState s) => switch (s) {
    EngineState.idle => 'Не подключено',
    EngineState.connecting => 'Подключение',
    EngineState.connected => 'Подключено',
    EngineState.reconnecting => 'Переподключение',
    EngineState.disconnecting => 'Отключение',
    EngineState.failed => 'Не удалось подключиться',
  };
  @override
  String get connect => 'Подключить';
  @override
  String get disconnect => 'Отключить';
  @override
  String get cancel => 'Отмена';
  @override
  String get noProfile => 'Профилей пока нет';
  @override
  String get chooseProfile => 'Добавить профиль';
  @override
  String get thisPhone => onDesktop ? 'Этот компьютер' : 'Этот телефон';
  @override
  String get internet => 'Интернет';
  @override
  String get sent => 'Отправлено';
  @override
  String get received => 'Получено';
  @override
  String direct(String n) => 'Напрямую: $n';
  @override
  String blocked(String n) => 'Отклонено: $n';
  @override
  String get vpnDenied => 'Novra нужно разрешение на настройку VPN на этом телефоне.';
  @override
  String get waitingTitle => 'Ожидание движка';
  @override
  String get noEngine =>
      'Движок Novra работает как служба этого компьютера, и сейчас он не запущен. После установки он запускается вместе с компьютером; чтобы запустить его сейчас:';
  @override
  String get notAllowed =>
      'Движок обслуживает пользователей группы novra, а этот пользователь пока в неё не входит. Чтобы войти в неё (заново входить в систему не нужно):';
  @override
  String get engineError => 'Движок ответил не так, как должен:';
  @override
  String get tryAgain => 'Повторить';
  @override
  String get engineGone => 'Движок не отвечает; через несколько секунд будет новая попытка.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
  @override
  String alsoTrying(int n) =>
      n == 1 ? 'Рядом пробуется ещё один способ.' : 'Рядом пробуется ещё $n ${_plural(n, 'способ', 'способа', 'способов')}.';
  @override
  String extraWays(int n, {required bool split}) => split
      ? 'Идёт по ${n + 1} путям сразу.'
      : n == 1
          ? 'Ещё один путь держится наготове.'
          : 'Ещё путей наготове: $n.';
  @override
  String accountLeft(String left, String quota) => 'Осталось $left из $quota';
  @override
  String accountUsed(String used) => 'Использовано $used';
  @override
  String accountUntil(String date, int days) =>
      'До $date, ${_plural(days, 'остался', 'осталось', 'осталось')} $days ${_plural(days, 'день', 'дня', 'дней')}';
  @override
  String get accountEnded => 'Срок истёк';
  @override
  String refusal(String reason) => switch (reason) {
    'expired' => 'Срок этой подписки истёк. Попросите того, кто дал вам ссылку, продлить её.',
    'used_up' => 'Трафик этой подписки исчерпан. Попросите того, кто дал вам ссылку, добавить ещё.',
    'disabled' => 'Эта подписка отключена. Обратитесь к тому, кто дал вам ссылку.',
    'too_many_devices' => 'Уже подключено столько устройств, сколько позволяет эта подписка. Отключите одно или попросите больше у того, кто дал вам ссылку.',
    _ => 'Сервер не пустил эту подписку.',
  };
  @override
  String date(DateTime day) {
    const months = [
      'января', 'февраля', 'марта', 'апреля', 'мая', 'июня', //
      'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
    ];
    return '${day.day} ${months[day.month - 1]} ${day.year} г.';
  }

  @override
  String get noProfilesTitle => 'Пока нет выхода';
  @override
  String get noProfilesBody => 'Профиль — это путь в интернет. Вставьте полученную ссылку novra:// или создайте бесплатный профиль WARP.';
  @override
  String get pasteLink => 'Вставить ссылку';
  @override
  String get makeWarp => 'Создать профиль WARP';
  @override
  String get linkHint => 'novra://… или https://…';
  @override
  String get add => 'Добавить';
  @override
  String get badLink => 'Это не ссылка novra://, которую можно прочитать.';
  @override
  String get warpTitle => 'Создать профиль WARP';
  @override
  String get warpBody =>
      'В Cloudflare WARP регистрируется новое устройство, и профиль, который его использует, хранится на этом ${onDesktop ? 'компьютере' : 'телефоне'}. Продолжая, вы принимаете условия использования WARP от Cloudflare.';
  @override
  String get make => 'Создать';
  @override
  String get makingWarp => 'Регистрация в Cloudflare…';
  @override
  String get copyLink => 'Копировать ссылку';
  @override
  String get linkCopied => 'Ссылка скопирована';
  @override
  String get linkIsSecret => 'В ссылке ключи этого профиля. Делитесь ею только с тем, кто должен им пользоваться.';
  @override
  String get delete => 'Удалить';
  @override
  String deleteQuestion(String name) => 'Удалить «$name»?';
  @override
  String get used => 'Используется';
  @override
  String added(String name) => 'Добавлен «$name»';
  @override
  String get tries => 'Пробует по порядку';

  @override
  String get showQr => 'Показать QR-код';
  @override
  String get qrBody =>
      'Отсканируйте его в Novra на другом телефоне. В нём ключи этого профиля: показывайте его только тому, кто должен им пользоваться.';
  @override
  String get qrTooLong => 'Ссылка этого профиля слишком длинная для одного QR-кода. Скопируйте ссылку.';
  @override
  String get close => 'Закрыть';
  @override
  String get scanQr => 'Сканировать QR-код';
  @override
  String get qrFromPicture => 'Из изображения';
  @override
  String get scanPrompt => 'Наведите рамку на QR-код профиля Novra';
  @override
  String get noCamera => 'Novra не может использовать камеру. Разрешите это в настройках телефона или прочитайте QR-код из изображения.';
  @override
  String get noQrInPicture => 'На этом изображении не удалось прочитать QR-код.';
  @override
  String get noPictures => 'На этом телефоне нет приложения для выбора изображения.';
  @override
  String get notANovraQr => 'В этом QR-коде нет ссылки novra://.';

  @override
  String get findResolvers => 'Найти резолверы';
  @override
  String get findResolversBody =>
      'Из этой сети Novra пробует резолверы профиля и публичных списков и оставляет те, что пропускают его туннель. Найденные встают в профиле первыми.';
  @override
  String searchProgress(int done, int total, int found) => total == 0 ? 'Начинаем…' : 'Проверено $done из $total, найдено $found.';
  @override
  String searchFound(int n) => n == 1
      ? 'Найден один резолвер. Теперь он в профиле первый.'
      : 'Найдено $n ${_plural(n, 'резолвер', 'резолвера', 'резолверов')}. Теперь они в профиле первые.';
  @override
  String get searchFailed =>
      'Из этой сети не найдено ни одного резолвера, пропускающего туннель. Возможно, сервер не работает или его домен заблокирован.';
  @override
  String get searchStopped => 'Поиск остановлен.';
  @override
  String get searchBusy => 'Поиск уже идёт.';
  @override
  String get stop => 'Стоп';
  @override
  String millis(int n) => '$n мс';

  @override
  String get apps => 'Приложения';
  @override
  String get appsTitle => 'Приложения, использующие Novra';
  @override
  String appsMode(AppsMode mode) => switch (mode) {
    AppsMode.all => 'Все приложения',
    AppsMode.only => 'Только выбранные',
    AppsMode.except => 'Все, кроме выбранных',
  };
  @override
  String appsSummary(AppsMode mode, int chosen) => switch (mode) {
    AppsMode.all => 'Все приложения идут через Novra.',
    AppsMode.only when chosen == 0 => 'Приложения ещё не выбраны, поэтому через Novra идут все.',
    AppsMode.only => 'Через Novra идут только $chosen ${_plural(chosen, 'приложение', 'приложения', 'приложений')}.',
    AppsMode.except => 'Через Novra идут все приложения, кроме выбранных ($chosen).',
  };
  @override
  String get appsNoneChosen => 'Если ничего не выбрано, через Novra идут все приложения.';
  @override
  String get searchApps => 'Поиск приложений';
  @override
  String get noApps => 'Приложения не найдены.';
  @override
  String? appHint(String package) => switch (package) {
    'com.google.android.gms' => 'Доставляет уведомления многих приложений',
    'com.android.vending' => 'Скачивает и обновляет приложения',
    'com.android.providers.downloads' => 'Скачивает то, что приложения передают Android',
    _ => null,
  };

  @override
  String get orderOfWays => 'Способы';
  @override
  String get orderBody =>
      'Novra пробует включённые способы в этом порядке. Когда способ подключился в какой-то сети, в следующий раз там он пробуется первым; сохранённый новый порядок начинается с начала. Выключенный способ сохраняется, но не пробуется.';
  @override
  String get wayOn => 'Пробовать';
  @override
  String get oneWayOn => 'Хотя бы один способ должен остаться включённым.';
  @override
  String get moveUp => 'Выше';
  @override
  String get moveDown => 'Ниже';
  @override
  String get save => 'Сохранить';

  @override
  String get warpQrNote =>
      'Это одно устройство WARP: два телефона не могут пользоваться им одновременно. Для другого телефона создайте новый профиль WARP и поделитесь им.';
  @override
  String get searchZoneNote => 'Каждый проверяемый резолвер видит домен туннеля.';

  @override
  String get speedTest => 'Проверка скорости';
  @override
  String get fasterWay => 'Более быстрый путь';
  @override
  String get start => 'Начать';
  @override
  String get again => 'Ещё раз';
  @override
  String get failed => 'Не получилось';
  @override
  String get speedTitle => 'Скорость через туннель';
  @override
  String get speedBody =>
      'Измеряет, сколько занимает небольшой запрос, затем скачивает до 8 секунд и загружает до 6 секунд через туннель к тесту скорости Cloudflare. Расходует до 90 МБ трафика.';
  @override
  String get speedWorking => 'Измерение… около 20 секунд.';
  @override
  String get download => 'Скачивание';
  @override
  String get upload => 'Загрузка';
  @override
  String get latency => 'Задержка';
  @override
  String mbit(int bps) => '${megabits(bps)} Мбит/с';
  @override
  String speedMoved(String bytes, String colo) =>
      colo.isEmpty ? 'Израсходовано $bytes трафика.' : 'Израсходовано $bytes трафика. Центр обработки данных Cloudflare: $colo.';
  @override
  String get fasterTitle => 'Более быстрый путь к WARP';
  @override
  String get fasterBody =>
      'Novra измеряет, как быстро отвечает WARP тем путём, которым он достигается сейчас, и через другие его адреса, и переходит на тот, что отвечает заметно быстрее. Всё открытое через туннель тогда начинается заново. До полуминуты.';
  @override
  String get fasterWorking => 'Измерение… до полуминуты.';
  @override
  String fasterMoved(int fromMs, int toMs) => fromMs == 0
      ? 'Переход на путь, по которому WARP отвечает за ${millis(toMs)}.'
      : 'Переход на более быстрый путь: WARP отвечает за ${millis(toMs)} вместо ${millis(fromMs)}.';
  @override
  String fasterNotUsed(int ms) =>
      'Ответил более быстрый путь (${millis(ms)}), но подключиться через него не удалось. Остаётся текущий путь.';
  @override
  String fasterNone(int tried) => 'Ни один из других путей ($tried) не ответил. Остаётся текущий путь.';
  @override
  String fasterStayed(int ms, int tried, int answered) =>
      'Текущий путь самый быстрый: WARP отвечает за ${millis(ms)}. Из других путей ($tried) ответили $answered, ни один не заметно быстрее.';
  @override
  String get compareAgain => 'Проверьте скорость ещё раз, чтобы сравнить.';

  @override
  String get routing => 'Что идёт через туннель';
  @override
  String get countryDirect => 'Открывать сайты внутри страны напрямую';
  @override
  String get countryDirectBody =>
      'Банки и государственные сервисы часто не пускают посетителей из-за рубежа. Адреса внутри выбранной страны не идут через туннель.';
  @override
  String get off => 'Выключено';
  @override
  String get otherCountry => 'Другая страна';
  @override
  String get countryCodeHint => 'Её двухбуквенный код, например de';
  @override
  String get noSuchCountry => 'Для этого кода нет списка.';
  @override
  String countryName(String code) => _countries[code] ?? code.toUpperCase();
  @override
  String get importXray => 'Импортировать маршрутизацию Xray';
  @override
  String get importXrayBody =>
      'Вставьте конфигурацию Xray, целиком или только её маршрутизацию. Её правила заменят здешние, а то, что Novra не может сделать так, как Xray, будет указано.';
  @override
  String get xrayHint => '{"routing": {"rules": [ … ]}}';
  @override
  String xrayOutbound(String tag) => 'То, что идёт в «$tag»';
  @override
  String get connectedProfile => 'Подключённый профиль';
  @override
  String get importNow => 'Импортировать';
  @override
  String rulesImported(int n) => 'Импортировано правил: $n.';
  @override
  String get differently => 'Что Novra делает иначе:';
  @override
  String rulesInUse(int n) => 'Действующих правил: $n';
  @override
  String get removeRules => 'Убрать правила';
  @override
  String get notXray => 'Это не конфигурация Xray, которую можно прочитать.';
  @override
  String get localDirect => 'Локальная сеть напрямую';
  @override
  String get localDirectBody => 'Принтеры, роутеры и другие устройства вашей сети Wi-Fi.';
  @override
  String get nextConnection => 'Вступает в силу при следующем подключении.';
  @override
  String get language => 'Язык';
  @override
  String get systemLanguage => onDesktop ? 'Как в системе' : 'Как в телефоне';
  @override
  String get about => 'О программе';
  @override
  String get aboutBody =>
      'Novra — свободная программа под лицензией GNU Affero General Public License версии 3 или более поздней. Она никуда не отправляет никаких сведений о вас.';
  @override
  String get version => 'Версия';
  @override
  String get engine => 'Движок';
  @override
  String get checkUpdate => 'Проверить обновления';
  @override
  String get details => 'Подробности';
  @override
  String get upToDate => 'Это самая новая версия.';
  @override
  String newVersion(String version) => 'Вышла версия $version.';
  @override
  String get getUpdate => 'Скачать';
  @override
  String get updateFromSubscription => 'Обновить из подписки';
  @override
  String get subscriptionChanged => 'Обновлено: новые пути будут использованы при следующем подключении.';
  @override
  String get subscriptionSame => 'Уже актуально.';
  @override
  String get experimental => 'Экспериментальное';
  @override
  String get masqueConnections => 'Несколько соединений для WARP через HTTP/2';
  @override
  String get masqueConnectionsBody =>
      'Распределяет туннель WARP через MASQUE (HTTP/2) по стольким TCP-соединениям, что может помочь в сети, которая замедляет каждое соединение. Cloudflare может оставить только одно; тогда оно остаётся одним. Вступает в силу при следующем подключении.';
  @override
  String get waysHeading => 'Пути к серверу Novra';
  @override
  String get waysBody =>
      'Как идёт соединение с сервером Novra, у которого несколько входов (TLS, QUIC, reality…). Вступает в силу при следующем подключении.';
  @override
  String get waysOne => 'Один';
  @override
  String get waysStandby => 'Запасной';
  @override
  String get waysSplit => 'Раздельно';
  @override
  String get waysOneBody => 'Один путь за раз. Если он перестаёт работать, находится другой; на это уходит несколько секунд.';
  @override
  String get waysStandbyBody =>
      'Ещё один путь держится наготове и сразу заменяет используемый, если тот перестаёт работать. Чуть больше трафика и расхода батареи.';
  @override
  String get waysSplitBody =>
      'Трафик идёт по нескольким путям сразу: в некоторых сетях быстрее, и ничего не останавливается, когда один путь перестаёт работать. Больше расход батареи.';
  @override
  String get waysMost => 'Сколько путей сразу';

  @override
  String get dnsHeading => 'DNS-туннель';
  @override
  String get dnsTitle => 'Резолверы и типы записей';
  @override
  String dnsSummary(int yours, bool replace, String record) {
    final whose = switch ((yours, replace)) {
      (0, _) => 'Резолверы самих профилей',
      (_, true) => 'Ваших: ${number('$yours')}, вместо резолверов профилей',
      _ => 'Ваших: ${number('$yours')}, вместе с резолверами профилей',
    };
    return '$whose · ${dnsRecordName(record)}';
  }
  @override
  String get dnsAuto => 'Автоматически';
  @override
  String get dnsBody =>
      'Для всех профилей, работающих через DNS. Резолвер передаёт запросы туннеля его серверу; чем больше их отвечает, тем быстрее и устойчивее туннель.';
  @override
  String get dnsYours => 'Ваши резолверы';
  @override
  String get dnsNoneYet => 'Нет: используются резолверы каждого профиля.';
  @override
  String get dnsAdd => 'Добавить резолверы';
  @override
  String get dnsAddHint => '8.8.8.8, tls://1.1.1.1 или https://dns.google/dns-query; несколько — через пробел';
  @override
  String get dnsModeAdd => 'Вместе с резолверами профиля';
  @override
  String get dnsModeReplace => 'Вместо них';
  @override
  String get dnsModeAddBody => 'Сначала спрашиваются ваши, а также резолверы каждого профиля.';
  @override
  String get dnsModeReplaceBody => 'Спрашиваются только ваши и те, что найдёт поиск.';
  @override
  String get dnsRecord => 'Тип записей';
  @override
  String dnsRecordBody(String record) => switch (record) {
        'txt' => 'Больше всего места, и этот тип блокируют первым.',
        'aaaa' => 'Вдвое меньше места, чем в TXT. Проходит там, где TXT заблокирован.',
        'a' => 'Впятеро меньше места, чем в TXT. Проходит там, где проходят только адреса. Сервер должен быть обновлён.',
        _ => 'Каждый резолвер спрашивается в самом вместительном типе, который он пропускает: TXT, затем AAAA, затем A. Что работает, запоминается для каждой сети.',
      };
  @override
  String get dnsLeftOut => 'Исключены';
  @override
  String get dnsLetBackIn => 'Снова использовать';
  @override
  String get dnsAtOnce => 'Добавленные или исключённые резолверы действуют сразу; остальное — со следующего подключения.';
  @override
  String get dnsHealth => 'Как они работают';
  @override
  String get dnsHealthNone => 'Подключите профиль, работающий через DNS, чтобы увидеть, как работает каждый резолвер.';
  @override
  String dnsLine(String record, int rttMs, int lossPct, int sharePct) => [
        if (record.isNotEmpty) dnsRecordName(record),
        if (rttMs > 0) millis(rttMs) else 'ещё не ответил',
        'без ответа ${percent(lossPct)}',
        '${percent(sharePct)} запросов',
      ].join(' · ');
  @override
  String get dnsResting => 'Не отвечает; на время отложен';
  @override
  String get dnsLastOne => 'Хотя бы один резолвер должен остаться в работе.';
  @override
  String percent(int n) => '${number('$n')} %';

  @override
  String get emptyLog => 'Пока ничего. Здесь появится то, что движок делает при подключении.';
  @override
  String get copyAll => 'Копировать всё';
  @override
  String get logCopied => 'Журнал скопирован';

  @override
  String get somethingWrong => 'Не получилось';

  @override
  String byteUnit(String unit) => switch (unit) {
    'B' => 'Б',
    'KB' => 'КБ',
    'MB' => 'МБ',
    'GB' => 'ГБ',
    _ => 'ТБ',
  };

  @override
  String number(String latin) => latin.replaceAll('.', ',');
}
