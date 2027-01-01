// SPDX-License-Identifier: AGPL-3.0-or-later

import 'models.dart';
import 'platform.dart';
import 'rules.dart';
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
  'webrtc': 'WebRTC, как видеозвонок',
  'xhttp': 'HTTP/2, как веб-запросы',
  'xhttp-h3': 'HTTP/3, как веб-запросы',
  'xhttp-plain': 'HTTP, как веб-запросы',
  'ssh': 'SSH, как удалённый вход',
  'scrambled': 'Зашумлённый TCP, экспериментально',
  'dns': 'DNS-туннель',
  'direct': 'Эта сеть',
};

const _forms = {
  'whole': 'рукопожатие целиком',
  'pieces': 'рукопожатие по частям',
  'sni': 'имя мелкими частями',
  'stun': 'сначала запрос STUN',
  'dns': 'сначала запрос DNS',
  'own': 'сначала пакеты, написанные для этой сети',
  'uneven': 'вторая форма',
  'plain': 'без TLS',
  'relay': 'через ретранслятор',
  'ech': 'имя зашифровано, ECH',
  'decoy': 'за другим именем',
  'oob': 'срочный байт в имени',
  'split': 'разрез после первых байтов',
  'disorder': 'две половины, вторая первой',
  'records': 'в двух записях TLS',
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
  String get noEngineHere => 'Движок Novra работает как служба этого компьютера, и он ещё не установлен или не запущен. Установка один раз спросит пароль компьютера.';
  @override
  String get installEngine => 'Установить движок';
  @override
  String get updateEngine => 'Обновить движок';
  @override
  String get connectionMode => 'Режим подключения';
  @override
  String get modeVpn => 'VPN';
  @override
  String get modeVpnBody => 'Все программы компьютера идут через туннель.';
  @override
  String get modeProxy => 'Прокси';
  @override
  String get engineBehind => 'С этим приложением пришёл более новый движок, чем тот, что работает на компьютере.';
  @override
  String get modeProxyBody => systemProxyHere
      ? 'Браузеры и программы, которые следуют системным настройкам прокси, идут через туннель; остальные — как раньше.'
      : 'Через туннель идут программы, настроенные на прокси 127.0.0.1:1080 (SOCKS5).';
  @override
  String get engineGone => 'Движок не отвечает; через несколько секунд будет новая попытка.';
  @override
  String stage(String type) => stageWithForm(type, _stages, _forms);
  @override
  String form(String form) => _forms[form] ?? form;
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
    'device_blocked' => 'Это устройство заблокировано для этой подписки. Обратитесь к тому, кто дал вам ссылку.',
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
  String get pasteLink => 'Вставить ссылку';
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
  String get searchOwn => 'Свой резолвер: пробуется первым';
  @override
  String get searchAddAndAgain => 'Добавить и искать снова';
  @override
  String get serviceLocal => 'Этой сети';
  @override
  String dnsService(String name) => 'Сервис: $name';
  @override
  String dnsBanned(int minutes) =>
      'Перестал отвечать, пока другие отвечают, — похоже на бан: не спрашиваем его ${number('$minutes')} мин';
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
      'Нажмите на способ, чтобы включить или выключить его; перетащите за точки, чтобы изменить порядок. Novra пробует включённые способы в этом порядке, а тот, что уже подключался в этой сети, — первым.';
  @override
  String get wayOn => 'Пробовать';
  @override
  String get oneWayOn => 'Хотя бы один способ должен остаться включённым.';
  @override
  String get moveUp => 'Выше';
  @override
  String get moveDown => 'Ниже';
  @override
  String get dragToOrder => 'Перетащите, чтобы изменить порядок';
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
  String get notXray => 'Это не конфигурация Xray, которую можно прочитать.';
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
  String get sendReports => 'Отправлять отчёты о подключении';
  @override
  String get sendReportsBody =>
      'Сервер узнаёт, какие из его путей сработали в вашей мобильной сети. Но никогда — ваш адрес или то, что вы открываете.';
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
  String get lanesTitle => "Соединения с сервером";
  @override
  String get lanesBody => "Каждое несёт часть того, что открывают приложения: новое идёт по наименее загруженному, и страница не ждёт за загрузкой. Больше соединений — чуть больше расход батареи.";
  @override
  String get renewTitle => "Обновлять соединения";
  @override
  String get renewBody => "Каждое соединение примерно раз в полчаса или после примерно гигабайта без перерыва заменяется новым: соединение, которое держится часами, цензору легче выделить. Нужен NovraServer 0.33 или новее.";
  @override
  String get learnTitle => "Узнавать предел каждой сети";
  @override
  String get learnBody => "Некоторые сети молча обрывают каждое соединение после какого-то объёма данных или через несколько секунд. Приложение узнаёт этот предел для каждой сети и дальше заменяет каждое соединение новым ещё до него, без перерыва. Там, где ничего не обрывают, ничего не меняется.";
  @override
  String get firstsTitle => "Первые пакеты по UDP";
  @override
  String get firstsBody => "Фильтры некоторых сетей узнают поток UDP по его первым пакетам, и то, что проходит, у каждого оператора своё. Написанное здесь идёт перед пакетами путей QUIC и XHTTP поверх HTTP/\u20603, в любой сети и вместо того, что даёт сервер. Там, где ничего не написано ни здесь, ни на сервере, этих путей нет.";
  @override
  String get firstsFromServer => "Как даёт сервер";
  @override
  String get firstsTurns => "До четырёх. Каждому даётся две секунды, затем очередь следующего; то, на которое ответили, в следующий раз пойдёт первым.";
  @override
  String firstsPackets(int n) => n == 1 ? '1 пакет' : '$n пакета';
  @override
  String firstsOne(String n) => "Начало $n";
  @override
  String get firstsName => "Название";
  @override
  String get firstsNameBody => "По нему отчёты говорят, на какое ответили.";
  @override
  String firstsPacket(String n) => "Пакет $n";
  @override
  String get firstsAddPacket => "Добавить пакет";
  @override
  String firstsDropPacket(String n) => "Убрать пакет $n";
  @override
  String get firstsAdd => "Добавить ещё начало";
  @override
  String get firstsLanguage => "Как пишется пакет";
  @override
  String get firstsLanguageBody => "Так же, как в Xray (noise типа exp) и AmneziaWG (I1–I5): их тексты работают без изменений. От одного до трёх пакетов, не больше 1250 байт каждый; они составляются заново каждый раз.";
  @override
  List<(String, String)> get firstsParts => const [
        ('<b 0d0a>', "эти байты в шестнадцатеричном виде, с 0x или без"),
        ('<r\u00a024>, <r\u00a010-20>', "столько случайных байтов"),
        ('<rc 5>', "случайные буквы, a-z и A-Z"),
        ('<rd 5>', "случайные цифры"),
        ('<t>', "время, 4 байта"),
        ('<c>', "счётчик, 4 байта"),
        ('<n>', "8 случайных байтов"),
      ];
  @override
  String firstsAt(String n, String what) => "Символ $n: $what";
  @override
  String firstsWrongWhat(String what, String found) => switch (what) {
        'outside' => "«$found» стоит вне < и >",
        'open' => "после «$found» нет >",
        'part' => "части «$found» нет; есть b, r, rc, rd, t, c и n",
        'hex' => "«$found» — не пары шестнадцатеричных цифр",
        'count' => "«$found» — ни число, ни два числа вида 5-10",
        'more' => "«$found» здесь лишнее: t, c и n ничего не принимают",
        'empty' => "пакет пуст",
        'long' => "выходит до $found байт, а в пакете не больше 1250",
        'name' => "«$found» не годится как название: до 24 букв, цифр, пробелов, . _ и -",
        'twice' => "два с названием «$found»",
        'packets' => "в начале от одного до трёх пакетов",
        'many' => "не больше четырёх для сети",
        _ => what,
      };
  @override
  String get checkWaysTitle => "Время от времени проверять другие пути";
  @override
  String get checkWaysBody => "Пока есть соединение, каждые 20–30 минут приложение ненадолго пробует один-два других пути (несколько килобайт), чтобы знать, какие здесь работают, если текущий оборвётся. Не при включённой экономии заряда или трафика.";
  @override
  String get phoneBrowserTitle => "WebRTC через браузер телефона";
  @override
  String get phoneBrowserBody => "Входы WebRTC открывают свои каналы собственным браузером телефона (его WebView): тогда каждый пакет принадлежит браузеру, а не подражанию ему. Если выключено, их открывает само приложение.";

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
  String get dnsItself => 'Сам сервер';
  @override
  String dnsItselfLine(String over, int rttMs, int sharePct) => [
        if (over.isNotEmpty) over.toUpperCase(),
        if (rttMs > 0) millis(rttMs),
        '${percent(sharePct)} запросов',
      ].join(' · ');
  @override
  String get dnsItselfSilent => 'Не отвечает в этой сети; время от времени спрашивается снова';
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
  String get saveLog => 'Сохранить в файл';
  @override
  String get logSaved => 'Журнал сохранён';
  @override
  String get clearLog => "Очистить журнал";
  @override
  String get logCleared => "Журнал очищен";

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
  @override
  String get servers => 'Серверы';
  @override
  String viaWay(String way) => 'через $way';
  @override
  String get failedHere => 'Ни один путь этого сервера не ответил в этой сети.';
  @override
  String get detailsAndSpeed => 'Подробности и скорость';
  @override
  String get chooseServer => 'Выберите сервер';
  @override
  String get manageServers => 'Управление серверами';
  @override
  String get serversHint => 'Нажмите на сервер, чтобы подключиться через него. Для меню удерживайте палец на сервере или подписке.';
  @override
  String waysCount(int n) => '${number('$n')} ${_plural(n, 'путь', 'пути', 'путей')}';
  @override
  String get addServer => 'Добавить сервер';
  @override
  String leftShort(String amount) => 'осталось $amount';
  @override
  String get connection => 'Подключение';
  @override
  String get more => 'Ещё';
  @override
  String get advanced => 'Дополнительно';
  @override
  String get advancedSummary => 'Резолверы и тип записи, экспериментальное';
  @override
  String get routingSummary => 'Что идёт через туннель, а что напрямую';
  @override
  String rulesCount(int n) => '${number('$n')} ${_plural(n, 'правило', 'правила', 'правил')}';
  @override
  String get aboutAndUpdate => 'О приложении и обновления';
  @override
  String get simple => 'Просто';
  @override
  String get advancedJson => 'Расширенно (JSON)';
  @override
  String get rulesHeading => 'Правила';
  @override
  String get rulesOrder => 'По порядку: решает первое подходящее правило.';
  @override
  String get everythingElse => 'Всё остальное';
  @override
  String get addRule => 'Добавить правило';
  @override
  String get newRule => 'Новое правило';
  @override
  String get editRule => 'Изменить правило';
  @override
  String get whatQuestion => 'Что?';
  @override
  String get whatHappens => 'Что сделать?';
  @override
  String kindName(RuleKind kind) => switch (kind) { RuleKind.site => 'Сайт или домен', RuleKind.country => 'Страна', RuleKind.list => 'Готовый список', RuleKind.ip => 'IP-адрес', RuleKind.home => 'Домашняя сеть', RuleKind.torrent => 'Торрент', RuleKind.advanced => 'Расширенное правило' };
  @override
  String get homeDetail => 'Принтер, модем и устройства Wi-Fi';
  @override
  String countrySites(String country) => 'Сайты: $country';
  @override
  String get countryDetail => 'Сайты и адреса этой страны';
  @override
  String get siteDetail => 'и его поддомены';
  @override
  String andMore(int n) => 'и ещё ${number('$n')}';
  @override
  String get listDetail => 'Готовый список';
  @override
  String get listAds => 'Реклама';
  @override
  String get listAdult => 'Сайты для взрослых';
  @override
  String get ipDetail => 'Адреса';
  @override
  String get torrentDetail => 'Торрент-приложения';
  @override
  String get advancedDetail => 'Изменяется в расширенном режиме';
  @override
  String get sitesLabel => 'Сайты';
  @override
  String get sitesHelp => 'Поддомены тоже считаются. Несколько сайтов разделяйте пробелами.';
  @override
  String get ipsLabel => 'Адреса';
  @override
  String get ipsHelp => 'Например, 1.2.3.4 или 10.0.0.0/8; несколько — через пробел.';
  @override
  String get torrentHelp => 'Торрент узнаётся по первым байтам каждого соединения.';
  @override
  String get homeHelp => 'Локальная сеть: модем, принтеры и устройства дома или на работе.';
  @override
  String get countryLabel => 'Страна';
  @override
  String actionName(RuleAction action, {String server = ''}) => switch (action) { RuleAction.tunnel => 'Через туннель', RuleAction.direct => 'Напрямую', RuleAction.block => 'Заблокировано', RuleAction.server => server.isEmpty ? 'Через другой сервер' : 'Через $server' };
  @override
  String actionBody(RuleAction action) => switch (action) { RuleAction.tunnel => 'Через подключённый сервер', RuleAction.direct => onDesktop ? 'Без туннеля, через интернет самого компьютера' : 'Без туннеля, через интернет самого телефона', RuleAction.block => 'Не открывается совсем', RuleAction.server => 'Подключается к нему сам, когда нужно' };
  @override
  String get badSites => 'Напишите имя сайта правильно, например example.com.';
  @override
  String get badAddresses => 'Напишите адрес или диапазон правильно, например 1.2.3.0/24.';
  @override
  String get chooseOne => 'Выберите один вариант.';
  @override
  String get noOtherServer => 'Другого сервера нет: сначала добавьте его.';
  @override
  String get tryLabel => 'Как пойдёт этот сайт?';
  @override
  String get tryIt => 'Проверить';
  @override
  String byRule(int n, String title) => 'по правилу ${number('$n')} ($title)';
  @override
  String get byOtherwise => 'по «Всё остальное»';
  @override
  String decided(String action, String by) => '$action, $by';
  @override
  String get routingHelpTitle => 'Как работают правила?';
  @override
  String get routingHelpBody => 'Каждый раз, когда приложение куда-то обращается, правила просматриваются сверху вниз, и решает первое подходящее: через туннель, напрямую, заблокировать или через другой сервер. Если не подошло ни одно, решает «Всё остальное».\n\nМеняйте порядок, перетаскивая ручку рядом с правилом. Нажмите на правило, чтобы изменить или удалить его.\n\nЧтобы узнать, как пойдёт сайт, впишите его в «Как пойдёт этот сайт?».';
  @override
  String get jsonNote => 'Те же правила, что и в простом режиме, в виде JSON. Изменение здесь видно и там.';
  @override
  String jsonOk(int n) => 'Верно: ${number('$n')} ${_plural(n, 'правило', 'правила', 'правил')}';
  @override
  String jsonBad(String why) => 'Неверно: $why';
  @override
  String get notRouting => 'Это должен быть объект JSON, например { "rules": [ … ] }.';
  @override
  String get formatHelp => 'Описание формата';
  @override
  String get formatHelpBody => 'Каждое правило — объект с одним или несколькими из этих полей и с "action" (tunnel, direct или block) или "outbound" (id другого сервера):\n\n"domain_suffix": сайты и их поддомены\n"domain": имена, с full:, domain:, keyword:, regexp: или geosite:\n"ip": адреса, диапазоны или geoip:\n"list": списки, например "ir" или "private"\n"port", "network" и "protocol"\n\n"default" говорит, что делать со всем остальным.';
  @override
  String importedToSave(int n) => 'Импортировано: ${number('$n')}. Сохраните, чтобы оставить.';
  @override
  String get discardQuestion => 'Выйти, не сохраняя изменения?';
  @override
  String get discard => 'Не сохранять';
  @override
  String get saved => 'Сохранено';
  @override
  String get routing => 'Маршрутизация';
  @override
  String get noProfilesTitle => 'Серверов пока нет';
  @override
  String get noProfilesBody => 'Сервер — это путь в интернет. Добавьте ссылку novra:// или QR-код, которые вам дали, или создайте бесплатный WARP.';
  @override
  String get makeWarp => 'Создать бесплатный WARP';
  @override
  String get importXray => 'Импорт из v2rayNG или Xray';
  @override
  String get importXrayBody => 'Вставьте конфигурацию Xray или v2rayNG, целиком или только раздел маршрутизации. Её правила заменят эти в редакторе; ничего не изменится, пока вы не сохраните.';
  @override
  String get noProfile => 'Серверов пока нет';

  @override
  String get localProfiles => 'Добавленные здесь';
  @override
  String serversCount(int n) => '${number('$n')} ${_plural(n, 'сервер', 'сервера', 'серверов')}';
  @override
  String updatedAgo(Duration d) => d.inMinutes < 1 ? 'обновлено только что' : d.inMinutes < 60 ? 'обновлено ${d.inMinutes} мин назад' : d.inHours < 48 ? 'обновлено ${d.inHours} ч назад' : 'обновлено ${d.inDays} ${_plural(d.inDays, 'день', 'дня', 'дней')} назад';
  @override
  String get pingAll => 'Пинг всех серверов';
  @override
  String get ping => 'Пинг';
  @override
  String milliseconds(int ms) => '$ms мс';
  @override
  String get pingTimeout => 'Нет ответа';

  @override
  String get pingChoked => 'Глушится';
  @override
  String get pingInUse => 'занят';
  @override
  String get pingNoWay => 'нет включённых путей';
  @override
  String get pingFailed => 'ошибка';
  @override
  String get pingSameKind => 'тот же вид';
  @override
  String get sortBy => 'Сортировать';
  @override
  String get sortAdded => 'По порядку добавления';
  @override
  String get sortName => 'Имя';
  @override
  String get sortPing => 'Пинг';
  @override
  String get updateSubscriptions => 'Обновить все подписки';
  @override
  String get deleteTimedOut => 'Удалить серверы без ответа';
  @override
  String deleteTimedOutQuestion(int n) => '${number('$n')} ${_plural(n, 'сервер не ответил', 'сервера не ответили', 'серверов не ответили')} вовремя. Удалить?';
  @override
  String get editSubscription => 'Настройки подписки';
  @override
  String get subscriptionName => 'Название';
  @override
  String get subscriptionNameHelp => 'Необязательно: если пусто — имя от поставщика или его адрес.';
  @override
  String get subscriptionAddress => 'Адрес (URL)';
  @override
  String get autoUpdate => 'Обновлять автоматически';
  @override
  String get autoUpdateOff => 'Выключено';
  @override
  String get autoUpdateFromPanel => 'Как скажет поставщик';
  @override
  String autoUpdateFromPanelEvery(String every) => 'Как скажет поставщик (${every.toLowerCase()})';
  @override
  String everyHours(int n) => n == 1 ? 'Каждый час' : 'Каждые ${number('$n')} ${_plural(n, 'час', 'часа', 'часов')}';
  @override
  String get updateNow => 'Обновить сейчас';
  @override
  String get deleteSubscription => 'Удалить подписку';
  @override
  String deleteSubscriptionQuestion(String name, int n) => 'Удалить $name и ${serversCount(n)}?';
  @override
  String get subscriptionGone => 'Этой подписки больше нет.';
  @override
  String get badPage => 'Это не адрес: он начинается с https://';
  @override
  String connectedOver(String way) => 'Подключено через $way';
  @override
  String get exitAddress => 'Где вы выходите';
  @override
  String get askingAddress => 'Узнаём, где вы выходите…';
  @override
  String get addressUnknown => 'Не удалось узнать, где вы выходите.';
  @override
  String get addressNetwork => 'Сеть';
  @override
  String get addressCountry => 'Страна';
  @override
  String get addressPlace => 'Город';
  @override
  String get addressCoordinates => 'Широта, долгота';
  @override
  String get geoFiles => 'Гео-списки';
  @override
  String get geoFilesSummary => 'Сайты и адреса каждой страны для правил';
  @override
  String get geoFilesBody => 'Правила узнают сайты и адреса страны и такие списки, как реклама, из этих двух файлов. Они есть в Novra; загруженные заново, они новее.';
  @override
  String get geoSites => 'Сайты (geosite)';
  @override
  String get geoAddresses => 'Адреса (geoip)';
  @override
  String get geoBuiltIn => 'встроенный';
  @override
  String geoDownloaded(String date) => 'загружен $date';
  @override
  String geoLists(int n) => '${number('$n')} ${_plural(n, 'список', 'списка', 'списков')}';
  @override
  String get geoUpdateBoth => 'Загрузить оба заново';
  @override
  String get geoNext => 'Через туннель при подключении, иначе напрямую. Правила читают их со следующего подключения.';
  @override
  String get tunnelDns => 'DNS';
  @override
  String get tunnelDnsBody => 'Где ищутся имена, которые запрашивают приложения, — через туннель, по HTTPS (DoH) или TLS (DoT), чтобы никто в пути их не прочёл.';
  @override
  String get dnsOwn => 'Свои';
  @override
  String get dnsOwnHint => 'https://1.1.1.1/dns-query';
  @override
  String get dnsOwnHelp => 'По одному в строке, по порядку: https://… (DoH), tls://… (DoT), tcp://… или udp://… (DoU; по TCP, если путь не несёт UDP)';
  @override
  String get byDefault => 'По умолчанию';
  @override
  String get ipVersion => 'Версия IP';
  @override
  String get ipv4And6 => 'IPv4 и IPv6';
  @override
  String get ipv4Only => 'Только IPv4';
  @override
  String get ipv4OnlyBody => 'Для серверов без IPv6 и приложений, которые плохо с ним работают. IPv6 задерживается внутри туннеля и не идёт в обход него.';
  @override
  String get keepTunnel => 'Не закрывать туннель при смене';
  @override
  String get keepTunnelBody => 'Пока подключается другой сервер, ничего не идёт мимо туннеля.';
  @override
  String get alwaysOn => 'Постоянная VPN';
  @override
  String get alwaysOnBody => 'Настройки VPN телефона: держать Novra всегда включённой и блокировать соединения без неё';
  @override
  String get pingSettings => 'Пинг';
  @override
  String secondsShort(int n) => '$n с';
  @override
  String get pingBody => 'Пинг запрашивает маленькую страницу через каждый сервер, как при подключении, и показывает, сколько занял ответ.';
  @override
  String get pingWait => 'Ждать не дольше';
  @override
  String get pingTogether => 'Серверов одновременно';
  @override
  String get pingPage => 'Запрашиваемая страница';
  @override
  String get pingPageHelp => 'Пусто — страница, сделанная для этого и ничего не возвращающая.';
  @override
  String get subscriptionsSettings => 'Подписки';
  @override
  String get subscriptionsSettingsSummary => 'Обновление и то, как приложение себя называет';
  @override
  String get updateOnOpen => 'Обновлять при открытии приложения';
  @override
  String get updateOnOpenBody => 'Каждая подписка загружается заново при каждом открытии Novra, помимо её интервала.';
  @override
  String get userAgent => 'Имя приложения (User-Agent)';
  @override
  String get userAgentBody => 'Некоторые поставщики отдают разное в зависимости от приложения. Собственной панели Novra другое имя не нужно.';
  @override
  String get userAgentOwn => 'Другое имя';
  @override
  String get share => 'Раздать в этой сети';
  @override
  String get shareBody => 'Другие устройства в этой Wi-Fi или в точке доступа телефона могут идти через туннель по этим прокси с именем и паролем ниже.';
  @override
  String get shareWhere => 'Укажите на другом устройстве';
  @override
  String get shareNoNetwork => 'Телефон не подключён к Wi-Fi и не раздаёт точку доступа.';
  @override
  String get shareNext => 'Вступит в силу при следующем подключении.';
  @override
  String get newPassword => 'Новый пароль';
  @override
  String get userName => 'Имя пользователя';
  @override
  String get password => 'Пароль';
  @override
  String get copied => 'Скопировано';
  @override
  String get on => 'Включено';
  @override
  String get backup => 'Резервная копия';
  @override
  String get backupSummary => 'Серверы и настройки в файле';
  @override
  String get backupBody => 'В копии — все серверы, подписки, из которых они пришли, и настройки: чтобы сохранить или перенести на другой телефон.';
  @override
  String get exportBackup => 'Сохранить копию';
  @override
  String get importBackup => 'Восстановить из копии';
  @override
  String get backupBeside => 'В дополнение к здешним серверам';
  @override
  String get backupInPlace => 'Вместо здешних серверов';
  @override
  String get backupSaved => 'Копия сохранена.';
  @override
  String backupTaken(int n) => 'Восстановлено: ${serversCount(n)}.';
  @override
  String get backupSecret => 'В копии есть ключи серверов, как и в ссылках: никому её не давайте.';
  @override
  String get savedInDownloads => 'В папку «Загрузки»';
  @override
  String get noFiles => 'Здесь нельзя выбрать файл.';
  @override
  String get reset => 'Сброс';
  @override
  String get resetBody => 'Вернуть как было вначале — каждое по отдельности.';
  @override
  String get resetServers => 'Удалить все серверы';
  @override
  String get resetServersBody => 'И подписки; используемый остаётся';
  @override
  String get resetServersQuestion => 'Удалить все серверы и подписки?';
  @override
  String get resetRouting => 'Правила маршрутизации';
  @override
  String get resetRoutingBody => 'Как после новой установки';
  @override
  String get resetRoutingQuestion => 'Вернуть правила маршрутизации в исходный вид?';
  @override
  String get resetGeo => 'Гео-списки';
  @override
  String get resetGeoBody => 'Встроенные в Novra вместо загруженных';
  @override
  String get resetGeoQuestion => 'Удалить загруженные списки?';
  @override
  String get resetDns => 'DNS';
  @override
  String get resetDnsBody => 'Через туннель и поверх DNS — как было';
  @override
  String get resetDnsQuestion => 'Вернуть настройки DNS по умолчанию?';
  @override
  String get resetDone => 'Готово.';
  @override
  String get novraOnline => 'Novra в сети и в Telegram';
  @override
  String get website => 'Сайт';
  @override
  String get websiteBody => 'Руководства и всё о Novra';
  @override
  String get telegramChannel => 'Канал';
  @override
  String get telegramChannelBody => 'Новости и новые версии';
  @override
  String get telegramGroup => 'Группа';
  @override
  String get telegramGroupBody => 'Вопросы и помощь';
  @override
  String get disclaimer => 'Novra не даёт своих серверов и ничего не собирает о том, что вы делаете. Добавленные серверы — ваши или вашего поставщика.';


  @override
  String get autoConnect => 'Автоподключение';
  @override
  String autoConnecting(String server) => 'Лучший — $server: подключаемся к нему.';
  @override
  String get autoNoneAnswered => 'Ни один сервер этой подписки не ответил.';


  @override
  String get appearance => 'Оформление';
  @override
  String get appearanceSystem => 'Как в телефоне';
  @override
  String get appearanceLight => 'Светлое';
  @override
  String get appearanceDark => 'Тёмное';


  @override
  String get logLevel => 'Уровень журнала';
  @override
  String get logLevelDebugHelp => 'Всё, чтобы найти причину';
  @override
  String get logLevelInfoHelp => 'Что происходит (по умолчанию)';
  @override
  String get logLevelWarnHelp => 'Только проблемы';
  @override
  String get logLevelErrorHelp => 'Только ошибки';
  @override
  String get logLevelNoneHelp => 'Ничего';


  @override
  String get vpnTakenOther => 'Место Novra заняла другая VPN. Закройте её и подключитесь снова.';
  @override
  String get vpnTakenOff => 'VPN Novra отключена на телефоне.';
  @override
  String get phoneVpnSettings => 'Настройки VPN телефона';

  @override
  String get steadyMoved => 'Часть путей к этому серверу в этой сети обрывается через несколько секунд после подключения; соединение держит другой путь.';
  @override
  String get steadyNot => 'Пути к этому серверу в этой сети не держатся: каждый обрывается через несколько секунд после подключения. Возможно, сеть блокирует адрес сервера.';
  @override
  String get stalled => "Данные не идут";

  @override
  String get stalledHint => "создаётся новое соединение";

  @override
  String get silentOutside =>
      'Интернет внутри страны работает, но выход за её пределы закрыт. Novra продолжает попытки.';

  @override
  String get silentAll => 'Из сети не приходит никакого ответа. Novra продолжает попытки.';


  @override
  String get cdnTitle => 'Чистые IP';
  @override
  String get cdnBody => 'Там, где обычные адреса CDN заблокированы, другие её адреса часто открыты. Пути через CDN пробуют их первыми и по-прежнему запрашивают имя своего сервера.';
  @override
  String get cdnYours => 'Ваши адреса';
  @override
  String get cdnNoneYet => 'Пока нет: добавьте те, что работают в вашей сети, или найдите их ниже.';
  @override
  String get cdnAdd => 'Добавить адреса';
  @override
  String get cdnAddHint => '104.16.0.1 или 172.64.0.1:2053; несколько — через пробел';
  @override
  String cdnBad(String address) => '\u2066$address\u2069 — не IP-адрес, ни сам по себе, ни с портом.';
  @override
  String get cdnFind => 'Найти чистые IP';
  @override
  String get cdnFindBody => 'Из этой сети несколько сотен адресов Cloudflare пробуются с именами сайтов, которые сети пропускают, поэтому поиск работает и там, где имя вашего сервера заблокировано. Затем путь вашего сервера через CDN проверяется через самые быстрые, во всех своих формах. Те, что его проводят, добавляются к вашим адресам. Это занимает около минуты.';
  @override
  String get cdnStart => 'Начать поиск';
  @override
  String cdnChecking(int done, int total) => 'Путь проверяется через самые быстрые: ${number('$done')} из ${number('$total')}.';
  @override
  String cdnAdded(int n) => 'Путь проводят адресов: ${number('$n')}; теперь они первые среди ваших.';
  @override
  String get cdnNoneFound => 'Ни один адрес не провёл путь из этой сети. Попробуйте ещё раз или поищите в других диапазонах.';
  @override
  String get cdnRanges => 'Где искать';
  @override
  String get cdnRangesHint => 'Диапазоны вроде 104.16.0.0/13; если пусто — Cloudflare';
  @override
  String get cdnServer => 'Сервер';
  @override
  String get cdnNoWay => 'Ни у одного из ваших серверов нет пути через CDN.';
  @override
  String get cdnWorks => 'Проводит путь';
  @override
  String cdnSummary(int n) => n == 0 ? 'Пока нет' : 'Адресов: ${number('$n')}';
  @override
  String get cdnStartTitle => 'Начало путей CDN и TLS';
  @override
  String get cdnStartBody => 'Некоторые сети обрывают соединения с CDN и TLS-соединения с самим сервером по имени, которое в них видно. Заметив это, приложение показывает сети другое имя вместо имени сервера. Менять здесь ничего не нужно: пока вы не задали своё, используется то, что даёт ваш сервер или что идёт с приложением.';
  @override
  String cdnFrom(String source) => switch (source) {
        'user' => 'Задано вами',
        'panel' => 'От вашего сервера',
        _ => 'Из приложения',
      };
  @override
  String get cdnNames => 'Имена, которые видны';
  @override
  String get cdnNamesBody => 'По одному в строке, в порядке проб: известные сайты за Cloudflare, которые открываются в вашей сети. Пусто — автоматически.';
  @override
  String cdnBadName(String name) => '\u2066$name\u2069 — не имя сайта.';
  @override
  String get cdnTtl => 'Как далеко идёт другое имя (TTL)';
  @override
  String get cdnTtlAuto => 'Измеряет приложение';
  @override
  String get cdnTtlBody => 'Оно должно пройти фильтр и не дойти до CDN. Число от 1 до 64; пусто — автоматически. До самого сервера — всегда автоматически.';
  @override
  String get cdnTwo => 'Формы из двух частей';
  @override
  String get cdnSplit => 'Разрез после скольких байтов (split)';
  @override
  String get cdnSplitBody => 'Сколько байтов в первом пакете: фильтр, который судит по нему, по стольким не поймёт, что это TLS. Число от 1 до 4; пусто — автоматически.';
  @override
  String get cdnRecord => 'Размер первой записи (records)';
  @override
  String get cdnRecordBody => 'Сколько байтов первого сообщения идёт в первой из двух записей TLS. Имя сервера никогда не разрезается. Число от 1 до 64; пусто — автоматически.';
  @override
  String get cdnForms => 'Формы в порядке проб';
  @override
  String get cdnFormsBody => 'Формы, скрывающие имя сервера («за другим именем», «срочный байт» и три формы из двух частей), пробуются только там, где сеть остановила соединение, показавшее его.';
  @override
  String get cdnNoForm => 'Хотя бы одна форма должна остаться включённой.';
  @override
  String get cdnAutomatic => 'Вернуть автоматический выбор';
  @override
  String get cdnStops => 'Эта сеть обрывает соединения по имени, которое в них видно.';
  @override
  String cdnShown(String name) => 'Сейчас вместо него показывается: \u2066$name\u2069';
  @override
  String get cdnNoDecoys => 'Из этой системы нельзя отправить сообщение, которое увидит только сеть, поэтому другое имя не показывается.';
  @override
  String get cdnNoDisorder => 'Форму «${form('disorder')}» с этой системы отправить нельзя; здесь она пропускается.';
  @override
  String get cdnGiven => 'Пробуются после ваших.';
  @override
  String get warpSearchTitle => 'Где искать WARP';
  @override
  String get warpSearchBody => 'Многие сети блокируют часть адресов WARP или обрывают соединение с ним после первых пакетов. Приложение перебирает эти списки, пока не найдёт путь, который действительно передаёт данные, и запоминает его для этой сети. Менять здесь ничего не нужно. Ваше значение заменяет список приложения, и ни один сервер не может его изменить.';
  @override
  String get warpAddresses => 'Адреса';
  @override
  String get warpAddressesBody => 'По одному в строке: адрес, адрес с портом или диапазон вроде 162.159.199.0/24. Пусто — автоматически.';
  @override
  String get warpPorts => 'Порты';
  @override
  String get warpPortsBody => 'Числа от 1 до 65535 в порядке проб. Пусто — автоматически.';
  @override
  String get warpInside => 'Проверка туннеля';
  @override
  String get warpFill => 'Пробная загрузка с';
  @override
  String get warpFillBody => 'При каждом подключении WARP с этого сервера через туннель загружаются 64 КБ, чтобы убедиться, что он действительно передаёт данные. Сервер должен отвечать так же, как тест скорости Cloudflare. Пусто — автоматически.';
  @override
  String get warpResolvers => 'Резолверы';
  @override
  String get warpResolversBody => 'IP-адреса резолверов, которых спрашивают через туннель, по одному в строке. Пусто — автоматически.';
  @override
  String get warpDevice => 'Регистрация устройства';
  @override
  String get warpApi => 'API Cloudflare';
  @override
  String get warpApiBody => 'Имя, по которому к нему обращаться, или имя@адрес, чтобы обращаться по выбранному вами адресу. По одному в строке, в порядке проб. Пусто — автоматически.';
  @override
  String warpBad(String text) => '\u2066$text\u2069 здесь не подходит.';


  @override
  String get support => 'Поддержка';

}
