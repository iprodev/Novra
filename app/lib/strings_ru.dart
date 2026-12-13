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
  String get serversHint => 'Нажмите на сервер, чтобы дальше подключаться через него. Его пути и остальное — в его меню.';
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
}
