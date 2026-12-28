Scriptname MPN_UI extends Quest
{Панель ивентов на Magelight UI (0.15.0) - ЯДРО. Пятый скрипт квеста
MPN_Quest; свою сессию (регистрации, клавишу) заводит из MPN_Bridge.

Что делает игрок в панели: видит каждый ивент с состоянием (в скоупе /
скрыт / блокнут - и почему), выключает и включает ивенты, снимает фейл
сцены в текущем месте, ставит кулдауны - глобальный (вкладка Core, 0-100
игровых часов) и собственный у каждого ивента (карточка, 0-30 игровых дней;
с 0.16.0), меняет общие настройки и смотрит "what the owner sees" - те
списки, что уходят в промпт 0350. Для отладки (с 0.16.2) карточка каждого
ивента имеет кнопку "Trigger now": вызвать ивент руками - панель
закрывается, а владельцу уходит та же прямая наррация, какую игрок мог бы
написать сам ("владелец решает начать ивент"); делает мост (MPN_ArmTrigger).

Magelight - МЯГКАЯ зависимость (решение пользователя): без плагина все
обращения к Magelight стоят за SKSE.GetPluginVersion, клавиша показывает
уведомление, мод работает как прежде. По решению пользователя MCM НЕ
дублирует функции панели - там только строка выбора клавиши.

КАК УСТРОЕНО (паттерн рабочего примера HoursWellSpent 0.4.0):
- страница: Data/Magelight/<modId>/views/<view>/index.html; хост создаёт
  её скрытой по manifest.json;
- каждая загрузка (SetupSession): RegisterMod, FindView, RegisterListener,
  ModEvent-обработчики, клавиша, карточка в списке модов хоста (1.11.0+,
  второй вход без своей клавиши);
- открыть: ShowView(True) -> RequestUIMode(view, True) (окно встаёт на
  паузу сразу) -> данные уходят следом;
- закрыть: ReleaseUIMode + ShowView(False); Escape и клавиша хоста закрывают
  сами - ловим Magelight_UIModeExited.

СПИСКИ - СРАЗУ (0.36.0; до 0.35.1 - "на паузе не пересобираем"). При
открытии панель показывает ЖИВОЙ список (его собрал последний тик моста -
MPN_Blocks.LiveKey), затем мост собирает списки заново и шлёт их странице,
если они переменились (PanelOpened -> MPN_Bridge.ServePanel). То же после
каждого изменения из панели (тумблер ивента, правила, бюджет выборки, окно
повторов, redraw, снятие фейлов, AI on/off) и после действия владельца при
открытой панели (MPN_Actions.NoteActivity -> MPN_Bridge.ListsTouched):
страница сразу показывает переключённое игроком сама и подпись
"Updating...", а собранные списки приходят ей из той же команды (ListsServed).
PETPLAY-AI (0.36.2): БЕЗ БУДИЛЬНИКОВ. Под паузой панели (её UI mode)
будильники Papyrus - RegisterForSingleUpdate - НЕ срабатывают; срабатывают
после закрытия панели (прогон пользователя 2026-12-20: за две минуты с
открытой панелью мод не начал ни одной сборки, обе удачные - через секунду
после закрытия). Поэтому схема 0.36.0 "команда будит тик моста" в открытой
панели не работала: списки приходили только после закрытия, а подпись не
снималась. Теперь списки собирает тот стек, который получил просьбу, - команда
страницы, открытие панели, действие владельца (MPN_Bridge.ServePanel):
лёгкой сборкой (MPN_Bridge.PublishSnapshot с light: каталоги источников
берутся готовыми). Просьбы считаются (uiAsk растёт с каждой, uiDone - какая
исполнена): просьба, пришедшая пока сборка шла, исполняется тут же ещё одной.
Введённое число мод не собирает (каждая цифра - команда): страницу просит она
сама - команда rebuild через 2 с после последней цифры (таймер страницы).
Поле gen записи Core (номер сборки) говорит странице, когда пришли данные,
уже учитывающие её изменения. (Чтение 0.15.2 "Papyrus на паузе в сотни раз
медленнее" было ошибкой: тормозило ожидание внутри вызванной функции каталога
- исправлено в 0.35.1.)

ТРАНСПОРТ игра -> страница (0.15.1). НЕ одним json: первый прогон в игре
показал, что одна большая json-строка (~25 КБ, сотни экранированных
кавычек) до страницы не доходит разобранной, а окно открывалось ~8 с.
Теперь - маленькие записи, по несколько штук на вызов Call, без json и без
экранирования: поля разделены символом с кодом 1, записи и строки списков -
символом с кодом 2 (в текстах их не бывает).
  mpnBegin -> mpnCore -> mpnSeen -> mpnOnPet (правила на питомце) -> mpnNear
  (кандидаты во владельцы, 0.25.0) -> mpnCollar (подписи ошейников, 0.26.0)
  -> mpnRows (записи ивентов) -> mpnSet (настройки источника, 0.22.0) -> mpnEnd
PETPLAY-AI (0.39.0): настройки источника идут ПОСЛЕ записей ивентов (до
0.39.0 - перед ними): страница начинает с Core, Core заполняется, не дожидаясь
каталога настроек (он читается здесь же, под паузой).
СКОРОСТЬ (0.39.0). Секунды при открытии панели в профиле пользователя (лог
23.12: посылка 4-6,5 с, из них вызовы страницы 0,2 с; пересборка списков
2,5-4 с) ели не вызовы страницы, а число мелких обращений к игре: каждое
стоит доли миллисекунды, а на строку списка их было около шестидесяти (каждое
поле искало свой разделитель с начала строки). Теперь строка статуса
разбирается немногими вызовами игры (MPN_Blocks.SplitFields - EventRecord,
Unpack, AddKind), каталог настроек плагина спрашивает квесты Petplay один раз (до
0.39.0 - на каждой своей строке), настройки едут после записей. Строки замера
в логе: "UI: open - push ...", "UI: open - of the rest: ..." (из чего сложилась
остальная работа посылки) и "UI: open - rebuilt and sent in ... s" (сколько
шла пересборка под паузой и из каких разделов).
0.39.1: игра в профиле пользователя ОПУСКАЕТ ПУСТЫЕ ПОЛЯ в ответе Split (его
прогон 0.39.0: из 22 записей одна разобралась одним вызовом), поэтому строка с
пустым полем разбирается своим проходом - и строка замера считает три дороги.
PETPLAY-AI (0.36.0): вызов страницы на паузе стоит десятые доли секунды, и
посылка держится на числе вызовов - записи идут партиями до 15 записей и до
4000 знаков (RowsPerCall / CallBudget), настройки источника - только когда
изменились. Аргумент mpnBegin - буквы: "s" (настроек в посылке нет,
странице держать прежние), "m" (записи идут мелкими партиями). Не досчитав
записей, страница просит "refresh" с small - и до конца сеанса записи идут
по шесть, как до 0.36.0.
При каждом открытии, до данных, - mpnOpen: страница начинает с вкладок.
Экрана ожидания нет (убран 0.15.3: его текст стоял рядом с панелью и сдвигал
её с центра): рамка окна видна сразу, содержание приходит с данными; пока
данных нет, в панели только кнопка "Ask the mod again" (та же команда
refresh; с 0.36.1 только здесь - на Core она не нужна: списки пересобираются
в открытой панели сами, просить там нечего).
Страница отвечает подтверждением приёма (команда "state") и пишет в лог
хоста (console.warn -> Magelight.log, "[view N console/warn]").

Служебные поля (kind, state, код, класс цвета) страница приводит к нижнему
регистру сама: Papyrus хранит строки без учёта регистра (побеждает первое
написание, встреченное игрой), а JS сравнивает строго - с строгими
сравнениями вкладки панели оставались пустыми при 55 полученных записях.

(String asEventName, String strArg, Float numArg, Form akSender).

Страница -> игра: window.mpnCmd(json) -> ModEvent Magelight_JS_mpnCmd
(strArg = json, numArg = view). Команды: close, off, set, cd, ai, redraw,
reenable, reenableAll, mpset, trigger, suspend, owner, refresh (повторить
посылку), state - подтверждение приёта (только в лог). "owner" (0.25.0) -
экран "Owner" на Core: выбрать владельца из ближних NPC (запись mpnNear:
имя и дистанция, страница расставляет ближними первыми); index - номер в
списке (формы между страницей и игрой не ходят). Мост вооружает смену
(MPN_ArmOwner), панель закрывается, смена проходит тиком моста, когда игра
снова идёт: Begin/EndOwnership Petplay ждут мир по секунде и дольше.
Ответной посылки нет - панель уже закрыта. "end" (0.29.0) - кнопка
"End servitude…" на Core: конец отношений с нынешним владельцем; тот же
порядок - мост вооружает конец (MPN_ArmOwnerEnd), панель закрывается, конец
проходит тиком моста. "suspend" (0.23.0) - тумблер
"Suspend the mod" на Core: on; паузу ставит и снимает мост
(MPN_Bridge.SetSuspend), ответная посылка несёт поле suspend записи Core и
настройки источника уже без категории Laws. "mpset" (0.22.0) - настройка источника
со вкладки Settings: id, value; источник (через MPN_State.SetMPSetting) правит
то же значение, что его собственный MCM, и странице уходят только изменившиеся
строки (запись mpnSet). "cd" (0.16.0) - собственный кулдаун ивента: kind, name,
value (игровые дни 0-30, 0 = выкл); глобальный кулдаун - команда "set" с ключом
MPN_CDGlobal (игровые часы 0-100). Обе настройки меняют статусы - их, как
прочее, тик моста пересчитает сразу, при открытой панели (0.36.0). С 0.16.1
все числовые настройки панель принимает полем ввода и шлёт каждым нажатием
клавиши (чтобы введённое не потерялось при закрытии панели), поэтому после
"cd" и числовых "set" (OfferCount, NoRepeat, CDGlobal, Initiative) посылка
списков идёт не сразу, а через 2 с после последней цифры (0.36.0: в ней -
пересобранные списки): страница перерисовалась бы посреди ввода, и поле
потеряло бы фокус.
"trigger" (0.16.2) - вызвать ивент (kind, name): имя сверяется со списком
статусов, мост вооружает вызов, панель закрывается, тик моста через секунду
доставляет наррацию владельцу. Ответной посылки нет - панель уже закрыта.
"set" с ключом MPN_Collar (0.26.0) - выбор ошейника в категории Devices
(value - номер выбора): запоминает мост (MPN_CollarChoose), при живых
отношениях он же меняет ошейник после закрытия панели; ответная посылка
несёт новое 19-е поле записи Core, панель не закрывается. "set" с ключом
MPN_LawsOn (0.32.0) - тумблер "Laws and registration mechanic" в категории
ServitudeNet на Settings вкладки Petplay (value 1/0): ведёт мост (MPN_Bridge.SetLawsOn);
ответная посылка несёт новое 20-е поле записи Core и настройки источника (категории
остаются на месте). PETPLAY-AI (0.38.0): "set" с ключом MPN_CourtAlways - тумблер
визита к Ярлу там же (value 1/0): ключ читает мост при каждой сборке списков (строка
двора стоит вне выборки, только пока тумблер включён); ответная посылка несёт 22-е
поле и новые списки. Команда "fixsettings" - кнопка "Fix other MP settings" внизу
страницы Settings: то же, что кнопка MCM (ActivateAIMode(True)); ответная посылка
несёт новые списки и настройки источника.

Связь проверяется на каждой загрузке: EvalAsync выполняет скрипт на
странице, ответ приходит событием Magelight_JSResult (или Magelight_JSError)
- в Papyrus-логе видно, доходят ли вызовы до страницы.

ПРАВИЛО ModEvent (урок 0.8.5): хост шлёт ЧЕТЫРЕ аргумента - обработчики
событий Magelight четырёхпараметровые (eventName, strArg, numArg, sender).
События приходят всем модам - каждый обработчик сначала сверяет view.

Имена modId и view не должны встречаться больше нигде: Papyrus хранит
строки без учёта регистра (побеждает первое написание), а Magelight
сравнивает точно.

ИНВАРИАНТ ЯДРА: ноль ссылок на pc_/pp_/ppc_* и MothrasPetplay.esp. Панель
читает только StorageUtil-ключи (публикует мост), MPN_Blocks и MPN_State.}

Int uiView = 0          ; id страницы в Magelight (0 = страницы нет)
Bool uiOpen = False     ; панель открыта: наш UI mode держится
Bool uiFailed = False   ; страница не загрузилась - до конца сессии
Int boundKey = 0        ; клавиша, слушаемая RegisterForKey (0 = нет)
Int sentRows = 0        ; записей ивентов ушло в страницу последним push
Bool pushing = False    ; посылка данных идёт (другой стек просит повторить)
Bool pushAgain = False  ; во время посылки пришла команда - повторить после
Actor[] nearScan = None ; обзор ячейки при открытии панели - кандидаты во владельцы (0.25.0)
Int[] nearIdx = None    ; номера годных кандидатов в nearScan, в порядке обзора
; PETPLAY-AI (0.35.1): замер последней посылки - сколько заняли вызовы страницы,
; сколько их было и из чего посылка сложилась (строка "UI: open" в логе)
Float pushHost = 0.0
Int pushCalls = 0
String pushParts = ""
; PETPLAY-AI (0.39.0): из чего сложилась остальная работа посылки (список, записи шапки, записи ивентов, подпись) и скольких
; записей хватило одного вызова игры на разбор (recFast), сколькие разобраны своим проходом (recPass - 0.39.1:
; игра опускает пустые поля), сколькие пошли прежним путём (recSlow) - строка "UI: open - of the rest" в логе
String pushRest = ""
Int recFast = 0
Int recPass = 0
Int recSlow = 0
; PETPLAY-AI (0.36.0): настройки плагина читать и слать при следующей посылке - они изменились или страница новая (иначе не шлются: их чтение и посылка - заметная часть посылки)
Bool setsDirty = True
; PETPLAY-AI (0.36.0): страница недосчитала записи крупных партий (команда refresh с small) - до конца сеанса записи уходят мелкими, по шесть, как прежде
Bool uiSmall = False
; PETPLAY-AI (0.36.0): какие данные ушли последней посылкой (Sig) - вторая посылка нужна, только если данные переменились.
; PETPLAY-AI (0.36.4): подпись лежит КУСКАМИ не длиннее SigChunkLen знаков (SigChunks), а не одной строкой:
; член скрипта движок пишет в сейв, а строку длиннее 4096 байтов из сейва не читает - вылет при
; загрузке (сейвы пользователя 2026-12-20: подпись была ~12 000 знаков, в отчёте о вылете -
; её длина и её же знаки с номера 4096). Сравнение - SigSame, по кускам.
; Имя новое (до 0.36.4 член назывался lastSig и был строкой): переменную из старого
; сейва движок пропускает с предупреждением, типы не сверяет
String[] sigParts
; PETPLAY-AI (0.36.2): просьбы открытой панели - счётчиком. uiAsk растёт с каждой просьбой (изменение из панели,
; действие владельца при открытой панели, открытие панели), uiDone - какая просьба исполнена последней сборкой.
; Пока они не равны, панель ждёт списки (WantsList); просьба, пришедшая ПОКА сборка шла, видна по смене uiAsk
Int uiAsk = 0
Int uiDone = 0
; PETPLAY-AI (0.36.2): последняя просьба - от открытия панели (посылка странице, только если данные переменились), не от изменения игрока (посылка всегда)
Bool uiFromOpen = False

; ===========================================================================
; Имена
; ===========================================================================

; modId в Magelight = папка Data/Magelight/<modId>/. Без "MothrasPetplay" в
; имени: проверка инварианта ядра (grep по этой строке) должна быть чистой.
String Function ModId() Global
    Return "ServitudeNet"
EndFunction

; Имя view - точно как ключ "views" в manifest.json
String Function ViewName() Global
    Return "mpn_panel"
EndFunction

; Имя мода, каким его показывает Magelight (регистрация мода и карточка в
; списке модов) - то же, что "name" в manifest.json.
; PETPLAY-AI (0.18.3): ServitudeNet, прежде "Mothra's Petplay AI".
String Function DisplayName() Global
    Return "ServitudeNet"
EndFunction

; Ключ клавиши панели (StorageUtil, DX scan code; 0 = нет)
String Function KeyKey() Global
    Return "MPN_UIKey"
EndFunction

; Pause/Break - редкая в биндах клавиша
Int Function DefaultKey() Global
    Return 69
EndFunction

; ===========================================================================
; Доступность
; ===========================================================================

; Плагин Magelight загружен (пригоден или нет)
Bool Function Installed() Global
    Return SKSE.GetPluginVersion("Magelight") > 0
EndFunction

; Хост достаточно новый и не отключил себя на эту сессию
Bool Function Available() Global
    If !Installed()
        Return False
    EndIf
    Return Magelight.GetVersion() >= 10300 && Magelight.IsReady()
EndFunction

; ===========================================================================
; Загрузка: регистрации живут одну сессию
; ===========================================================================

; Каждая загрузка игры (зовёт MPN_Bridge.OnGameLoaded). До проверки Installed
; - никаких обращений к Magelight: без плагина каждый вызов пишет ошибку в лог.
Function SetupSession()
    BindKey()
    uiOpen = False
    uiAsk = 0            ; PETPLAY-AI (0.36.2)
    uiDone = 0
    uiFromOpen = False
    setsDirty = True
    uiSmall = False
    sigParts = Utility.CreateStringArray(0)
    ; 0.28.3: обзор ячейки (nearScan) не сбрасываем в None - движок пишет на этом
    ; "Cannot cast from None to Actor[]" на каждой загрузке (его логи
    ; 2026-12-19, стек: SetupSession). Обзор строится заново при каждом открытии
    ; панели (CollectNearby в OpenPanel), пустой nearIdx ниже не даёт
    ; воспользоваться старым
    nearIdx = Utility.CreateIntArray(0)
    UnregisterForModEvent("Magelight_JS_mpnCmd")
    UnregisterForModEvent("Magelight_UIModeExited")
    UnregisterForModEvent("Magelight_ViewLoadFailed")
    UnregisterForModEvent("Magelight_ViewDomReady")
    UnregisterForModEvent("Magelight_LauncherOpen")
    UnregisterForModEvent("Magelight_JSResult")
    UnregisterForModEvent("Magelight_JSError")
    If !Installed()
        uiView = 0
        Debug.Trace("[ServitudeNet] UI: Magelight UI is not installed - the panel stays off, settings in the MCM")
        Return
    EndIf
    RegisterForModEvent("Magelight_JS_mpnCmd", "OnMlCmd")
    RegisterForModEvent("Magelight_UIModeExited", "OnMlExited")
    RegisterForModEvent("Magelight_ViewLoadFailed", "OnMlFailed")
    RegisterForModEvent("Magelight_ViewDomReady", "OnMlReady")
    RegisterForModEvent("Magelight_LauncherOpen", "OnMlLauncher")
    RegisterForModEvent("Magelight_JSResult", "OnMlJsResult")
    RegisterForModEvent("Magelight_JSError", "OnMlJsError")
    If !Available()
        uiView = 0
        Debug.Trace("[ServitudeNet] UI: Magelight " + Magelight.GetVersionString() + " is installed but unusable (needs 1.3.0 and a ready overlay) - settings in the MCM")
        Return
    EndIf
    Setup()
EndFunction

; Страница и слушатель команд: после каждой загрузки и при открытии, если в
; прошлый раз страницы не было. Возвращает id view (0 = нет).
Int Function Setup()
    uiView = 0
    If !Available()
        Return 0
    EndIf
    If !Magelight.RegisterMod(ModId(), DisplayName())
        Debug.Trace("[ServitudeNet] UI: Magelight refused the mod - " + Magelight.GetLastError(ModId()))
        Return 0
    EndIf
    uiView = Magelight.FindView(ModId(), ViewName())
    If uiView == 0
        Debug.Trace("[ServitudeNet] UI: Magelight has no '" + ViewName() + "' view - " + Magelight.GetLastError(ModId()))
        Return 0
    EndIf
    Bool listening = Magelight.RegisterListener(uiView, "mpnCmd")
    Debug.Trace("[ServitudeNet] UI: Magelight " + Magelight.GetVersionString() + ", view " + uiView + ", listener " + listening)
    PingPage()
    AddLauncher()
    Return uiView
EndFunction

; Проверка связи со страницей: EvalAsync выполняет скрипт на странице и
; присылает результат событием Magelight_JSResult (ошибка - Magelight_JSError).
; Ответ в Papyrus-логе - доказательство, что вызовы игры доходят до страницы.
Function PingPage()
    Magelight.EvalAsync(uiView, "typeof window.mpnRow + '/' + typeof window.mpnCmd + '/' + document.readyState", "ping")
EndFunction

; Хост 1.11.0+: карточка в списке модов Magelight (PageUp без открытой
; страницы) - второй вход в панель, без своей клавиши. openEvent: хост только
; закрывает список и шлёт Magelight_LauncherOpen - открываем сами, как всегда.
; Карточка живёт до выхода из игры - ставим на каждой загрузке.
Function AddLauncher()
    If Magelight.GetVersion() < 11100
        Return
    EndIf
    If !Magelight.SetLauncherEntry(uiView, DisplayName(), "", False, True)
        Debug.Trace("[ServitudeNet] UI: Magelight refused the mod list card - " + Magelight.GetLastError(ModId()))
    EndIf
EndFunction

; ===========================================================================
; Клавиша
; ===========================================================================

; Клавиша панели: StorageUtil "MPN_UIKey" (DX scan code, 0 = нет). Регистрация
; переживает загрузку в косейве - перевзводим безусловно, это безвредно.
Function BindKey()
    UnregisterForAllKeys()
    boundKey = StorageUtil.GetIntValue(None, KeyKey(), DefaultKey())
    If boundKey > 0
        RegisterForKey(boundKey)
    EndIf
EndFunction

; Клавиша панели: открыть или закрыть. Не в меню и не при вводе текста
; (консоль, текстовое поле), не поверх чужого окна Magelight.
Event OnKeyDown(Int aiKeyCode)
    If aiKeyCode != boundKey || boundKey <= 0
        Return
    EndIf
    Debug.Trace("[ServitudeNet] UI: hotkey")
    If uiOpen
        ClosePanel()
        Return
    EndIf
    If Utility.IsInMenuMode() || UI.IsTextInputEnabled()
        Return
    EndIf
    OpenPanel()
EndEvent

; ===========================================================================
; Открыть / закрыть
; ===========================================================================

Function OpenPanel()
    If uiFailed
        Debug.Notification("[ServitudeNet] The events panel failed to load - see the Papyrus log.")
        Return
    EndIf
    If uiView == 0
        Setup()
    EndIf
    If uiView == 0
        If !Installed()
            Debug.Notification("[ServitudeNet] The events panel needs Magelight UI - your settings stay in the MCM.")
        Else
            Debug.Notification("[ServitudeNet] Magelight UI is not ready right now - settings stay in the MCM.")
        EndIf
        Return
    EndIf
    If Magelight.IsUIModeActive()
        If Magelight.GetUIModeView() != uiView
            Debug.Notification("[ServitudeNet] Another window holds the screen right now.")
        EndIf
        Return
    EndIf
    ; 0.25.0: кандидаты во владельцы для экрана "Owner" - обзор ячейки на
    ; момент открытия. Клавишей панель открывается, пока игра ещё идёт; через
    ; список модов хоста - уже на его паузе, поэтому отбор линейный (сортирует
    ; страница), а не сортировка в Papyrus.
    CollectNearby()
    uiOpen = True
    Magelight.ShowView(uiView, True)
    If !Magelight.RequestUIMode(uiView, True)
        Debug.Trace("[ServitudeNet] UI: UI mode refused - " + Magelight.GetLastError(ModId()))
        Magelight.ShowView(uiView, False)
        uiOpen = False
        Debug.Notification("[ServitudeNet] Another window holds the screen right now.")
        Return
    EndIf
    ; Окно уже стоит и держит паузу - данные уходят следом: живой список
    ; последнего тика, какой он есть (0.15.2: собирать список ЗДЕСЬ нельзя -
    ; посылка шла бы после сборки, и окно стояло бы пустым). mpnOpen - страница
    ; начинает с вкладок (не с карточки, оставленной в прошлый раз); экрана
    ; ожидания у страницы нет - рамка окна видна сразу, содержание приходит с
    ; данными (0.15.3).
    ; PETPLAY-AI (0.36.0): живой список мог состариться - последний тик был до
    ; 10 с назад (правило встало на питомца, выборка ушла). Поэтому сразу после
    ; посылки мост собирает списки заново, лёгкой сборкой, и переменившиеся
    ; уходят странице сами - закрывать панель не нужно.
    ; PETPLAY-AI (0.36.2): собирает здесь же, в этом стеке (ServePanel), а не
    ; тик по будильнику: под паузой панели будильники не срабатывают
    Magelight.Call(uiView, "mpnOpen", "")
    setsDirty = True      ; 0.36.0: настройки плагина - при каждом открытии (вне панели их мог поменять MCM)
    Float t0 = Utility.GetCurrentRealTime()
    Bool handed = pushing      ; PETPLAY-AI (0.36.6): посылка уже идёт в другом стеке - он повторит её сам (PushState)
    PushState()
    ; PETPLAY-AI (0.35.1): в скобках - из чего сложилась посылка (настройки
    ; плагина, вызовы страницы, сборка записей): по этой строке видно, что
    ; ускорять, чтобы панель показывала свежий список сразу
    ; PETPLAY-AI (0.36.6): "в чужом стеке" - этой посылки не было, числа были от прошлой
    ; (0.02 s и 13.5 s в его логе 20.12 - смешивались замеры двух посылок)
    If handed
        Debug.Trace("[ServitudeNet] UI: open - a push is already running in another stack, it repeats with the live list (this stack waited " + (Utility.GetCurrentRealTime() - t0) + " s)")
    Else
        Debug.Trace("[ServitudeNet] UI: open - push " + (Utility.GetCurrentRealTime() - t0) + " s, rows " + sentRows + " (" + pushParts + ")")
        ; PETPLAY-AI (0.39.0): из чего сложилась остальная работа посылки (pushRest)
        Debug.Trace("[ServitudeNet] UI: open - of the rest: " + pushRest)
    EndIf
    PanelOpened()
    MPN_Bridge brNow = Self as MPN_Bridge
    If brNow
        ; PETPLAY-AI (0.39.0): пересборка списков под паузой панели (лёгкая сборка, сверка и вторая посылка, если
        ; данные переменились) - сколько она шла и из каких разделов сложилась (части последней сборки -
        ; PartsOfBuild). До 0.39.0 о ней в логе не было ничего: строку "snapshot slow" пишет тик, а эту
        ; сборку - открытие панели
        Float tServe = Utility.GetCurrentRealTime()
        brNow.ServePanel()
        Debug.Trace("[ServitudeNet] UI: open - rebuilt and sent in " + brNow.Tenths(Utility.GetCurrentRealTime() - tServe) + " s" + brNow.PartsOfBuild())
    EndIf
EndFunction

; Закрыть панель. Дважды закрыть нельзя: страницу закрывает и кнопка Close
; (команда "close"), и сам хост (Escape) - второе событие просто игнорируется.
Function ClosePanel()
    If !uiOpen
        Return
    EndIf
    uiOpen = False
    Magelight.ReleaseUIMode(ModId())
    If uiView > 0
        Magelight.ShowView(uiView, False)
    EndIf
    MPN_Bridge brNow = Self as MPN_Bridge
    If brNow
        brNow.CatalogsStale()     ; 0.36.0: мир снова идёт - каталоги прошлой сборки больше не верны
    EndIf
    If WantsList()
        ; PETPLAY-AI (0.36.3): просьба панели (открытие или изменение) ещё не
        ; исполнена. Сборка уже идёт в другом стеке (открытие панели успело её
        ; начать - его лог 2026-12-20: три закрытия из восьми) - она и закончит:
        ; списки будут свежими, а панели нет - странице ничего не шлём. Иначе
        ; (из панели что-то поменяли, а собрать не успели) - пересобрать тиком
        ; моста через секунду, когда игра снова идёт; будильник ставит сам мост
        ; (MPN_Wake): под паузой панели будильники не срабатывают (0.36.2)
        uiDone = uiAsk      ; просьба снята с закрытой панели - не ждать списков, которые некому показать
        If MPN_Blocks.BusyAge() < 0.0
            brNow.ListsStale()
            brNow.MPN_Wake(1.0)
            Debug.Trace("[ServitudeNet] UI: close - changed from the panel, the bridge tick rebuilds the lists")
        EndIf
    EndIf
EndFunction

; ===========================================================================
; Панель и тик моста (0.36.0)
; ===========================================================================
; Панель открыта (держит паузу)
Bool Function IsOpen()
    Return uiOpen
EndFunction

; Панель просит списки: изменилось с последней исполненной просьбы (0.36.2 -
; счётчик просьб; до него флаги uiDirty / uiFresh). Просят команда страницы
; (PanelAsk), действие владельца при открытой панели (MPN_Bridge.ListsTouched),
; открытие панели (PanelOpened); исполняет тот стек, который просьбу получил
; (MPN_Bridge.ServePanel) - под паузой панели будильники не срабатывают
Bool Function WantsList()
    Return uiAsk != uiDone
EndFunction

; Номер последней просьбы - его запоминает сборка, чтобы увидеть просьбу, пришедшую пока она шла
Int Function ListAsk()
    Return uiAsk
EndFunction

; Просьба: игрок что-то поменял в панели (или владелец подействовал при открытой панели)
Function PanelAsk()
    uiAsk += 1
    uiFromOpen = False
EndFunction

; Просьба: панель открылась - списки могли состариться с прошлого тика
Function PanelOpened()
    uiAsk += 1
    uiFromOpen = True
EndFunction

; Списки собраны по просьбе ask и уходят странице: после изменения игрока -
; всегда (страница ждёт их, чтобы снять "Updating..."), после открытия - только
; если данные переменились (живой список ушёл ей при открытии)
Function ListsServed(Int ask)
    uiDone = ask
    If uiOpen
        If uiFromOpen
            PushIfChanged()
        Else
            PushState()
        EndIf
    EndIf
EndFunction

; Послать странице только то, что она ещё не видела: данные переменились с
; последней посылки (Sig) или настройки плагина не ушли
Function PushIfChanged()
    If uiView <= 0 || !uiOpen
        Return
    EndIf
    If setsDirty || !SigSame(Sig(StringUtil.AsChar(2)))
        PushState()
    EndIf
EndFunction

; Какие данные уйдут странице, одной строкой: запись Core, "what the owner
; sees", правила на питомце, кандидаты во владельцы, подписи ошейников и все
; строки живого списка как есть. Записи ивентов страницы строятся из этих
; строк - строки те же, записи те же
; PETPLAY-AI (0.36.6): из ОДНОЙ копии живого списка (LiveRows) и той же
; сборкой, какой посылка подписывает ушедшее (SigOf): сверка в PushIfChanged
; сравнивает "что ушло" с "что живёт", без третьего чтения списков
String Function Sig(String sep2)
    String sep = StringUtil.AsChar(1)
    Return SigOf(CoreRecord(sep), SeenRecord(sep, sep2), OnPetRecord(sep, sep2), NearRecord(sep, sep2), CollarNames(sep2), LiveRows())
EndFunction

; PETPLAY-AI (0.36.6): подпись УШЕДШЕГО - записи шапки и строки списка, как их
; получила страница. Одна сборка для посылки (PushOnce) и для сверки (Sig):
; посылка подписывает то, что послала, а не то, что найдёт в списках в конце
String Function SigOf(String core, String seen, String onPet, String near, String collar, String[] rows)
    String s = core + "|" + seen + "|" + onPet + "|" + near + "|" + collar
    Int i = 0
    While i < rows.Length
        s += "|" + rows[i]
        i += 1
    EndWhile
    Return s
EndFunction

; PETPLAY-AI (0.36.6): строки живого списка - одной копией, до первого вызова
; страницы. До 0.36.5 посылка читала их по ходу: между чтением стояли вызовы
; страницы (секунды), а сборка, закончившаяся за это время, тут же занимала
; этот буфер под новый список - Begin берёт буфер, который перестал быть
; живым. Страница получала 29 и 17 карточек из 52 (лог 20.12, 23:45), а
; подпись в конце читалась уже из нового списка. Список чистит только новая
; сборка, и только переставший быть живым буфер: поэтому копия сверяется -
; живой список тот же, что был в начале; иначе копия снимается заново с нового
; живого (он цел: сборка публикует список только в конце)
String[] Function LiveRows()
    String[] rows = Utility.CreateStringArray(0)
    Int guard = 0
    While guard < 4
        String sk = MPN_Blocks.LiveKey()
        Int n = StorageUtil.StringListCount(None, sk)
        rows = Utility.ResizeStringArray(rows, n)
        Int i = 0
        While i < n
            rows[i] = StorageUtil.StringListGet(None, sk, i)
            i += 1
        EndWhile
        If MPN_Blocks.LiveKey() == sk
            Return rows
        EndIf
        guard += 1
    EndWhile
    Return rows
EndFunction

; PETPLAY-AI (0.36.4): длина куска подписи - с запасом против 4096 знаков читальщика сейвов
Int Function SigChunkLen()
    Return 400
EndFunction

; PETPLAY-AI (0.36.4): строку - в массив кусков не длиннее SigChunkLen; пустая строка - пустой массив
String[] Function SigChunks(String s)
    String[] out = Utility.CreateStringArray(0)
    Int len = StringUtil.GetLength(s)
    Int step = SigChunkLen()
    Int at = 0
    While at < len
        Int n = len - at
        If n > step
            n = step
        EndIf
        out = Utility.ResizeStringArray(out, out.Length + 1)
        out[out.Length - 1] = StringUtil.Substring(s, at, n)
        at += n
    EndWhile
    Return out
EndFunction

; PETPLAY-AI (0.36.4): те же данные, что ушли последней посылкой? - строка против кусков sigParts
Bool Function SigSame(String s)
    If !sigParts
        Return False
    EndIf
    String[] now = SigChunks(s)
    If sigParts.Length != now.Length
        Return False
    EndIf
    Int i = 0
    While i < now.Length
        If now[i] != sigParts[i]
            Return False
        EndIf
        i += 1
    EndWhile
    Return True
EndFunction

; ===========================================================================
; События Magelight
; ===========================================================================

; Страница -> игра: кнопки панели. asPayload - json {"cmd": ...}. Обработка
; синхронная, без Utility.Wait - работает и на паузе.
Event OnMlCmd(String asEventName, String asPayload, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    String cmd = SkyrimNetApi.GetJsonString(asPayload, "cmd", "")
    Debug.Trace("[ServitudeNet] UI: cmd " + asPayload)
    If cmd == "close"
        ClosePanel()
        Return
    ElseIf cmd == "state"
        Return      ; подтверждение приёма - только строка в логе выше
    EndIf
    MPN_Bridge br = Self as MPN_Bridge
    String kind = SkyrimNetApi.GetJsonString(asPayload, "kind", "")
    String name = SkyrimNetApi.GetJsonString(asPayload, "name", "")
    Bool on = SkyrimNetApi.GetJsonBool(asPayload, "on", True)
    Bool changes = False     ; команда меняет статусы или списки владельца
    Bool typed = False       ; PETPLAY-AI (0.16.1): число введено в поле страницы - ответной посылки не нужно
    Bool staleCat = False    ; PETPLAY-AI (0.36.0): команда меняет и каталоги источников - лёгкая сборка спросит их заново
    Bool handed = False      ; PETPLAY-AI (0.36.2): списки по этой команде ушли странице или их собирает другой стек (ServePanel) - посылка старого состояния не нужна
    If cmd == "off"
        If kind != "" && name != ""
            MPN_Blocks.SetOff(kind, name, on)
            changes = True
        EndIf
    ElseIf cmd == "cd"
        ; PETPLAY-AI (0.16.0): собственный кулдаун ивента (карточка)
        If kind != "" && name != ""
            MPN_Blocks.SetCdDays(kind, name, ClampInt(SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0) as Int, 0, 30))
            changes = True
        EndIf
        typed = True
    ElseIf cmd == "hours"
        ; PETPLAY-AI (0.34.0): срок собственного правила ядра (карточка, поле
        ; "Lasts"). Строку списка владельца ("... for 12 hours") пересоберёт
        ; мост по просьбе страницы - через 2 с после последней цифры (0.36.2)
        If kind != "" && name != ""
            SN_Rules.SetHours(name, ClampInt(SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0) as Int, SN_Rules.MinHours(), SN_Rules.MaxHours()))
            changes = True
            staleCat = True       ; 0.36.0: срок стоит в строке каталога правил
        EndIf
        typed = True
    ElseIf cmd == "set"
        String key = SkyrimNetApi.GetJsonString(asPayload, "key", "")
        If key == "MPN_Collar" && br
            ; 0.26.0: выбор ошейника (категория Devices) - ведёт мост
            ; (MPN_CollarChoose): ключ и, при живых отношениях, смену ошейника
            ; после закрытия панели. Ответная посылка несёт новое 19-е поле
            br.MPN_CollarChoose(ClampInt(SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0) as Int, 0, 6))
            changes = True
        ElseIf key == "MPN_LawsOn" && br
            ; 0.32.0: тумблер "Laws and registration mechanic" на Settings вкладки Petplay (с 0.38.0 - в категории
            ; ServitudeNet) - ведёт мост (SetLawsOn). Ответная посылка несёт новое 20-е поле и настройки источника
            br.SetLawsOn(SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0) != 0.0)
            changes = True
        ElseIf key == "MPN_CourtAlways"
            ; 0.38.0: тумблер визита к Ярлу (категория ServitudeNet) - строка двора стоит в списках владельца всегда,
            ; пока тумблер включён, а выключенный отдаёт её в общий жребий. Ключ читает мост при каждой сборке списков
            ApplySetting(key, SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0))
            changes = True
        Else
            ApplySetting(key, SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0))
            ; 0.39.2: MPN_ViolRepeat (пауза до наказания) списков не меняет и печатается, как инициатива;
            ; страницу про пересборку оно не просит (numberRow с quiet)
            changes = key != "MPN_Initiative" && key != "MPN_StoryBoxes" && key != "MPN_ViolRepeat"
            typed = key == "MPN_OfferCount" || key == "MPN_NoRepeat" || key == "MPN_CDGlobal" || key == "MPN_Initiative" || key == "MPN_ViolRepeat"
            ; 0.36.0: правило тяжёлого бондажа читает каталог правил ядра.
            ; 0.42.0: окно повторов каталоги больше не читает - его проверяет ядро на каждой сборке (MPN_Blocks.CoreBlock,
            ; код repeat) по строкам кэша; список пересобирается (changes), каталоги источников не спрашиваются
            staleCat = key == "MPN_Rule|heavy"
        EndIf
    ElseIf cmd == "ai"
        If br
            br.SetAI(on)
            changes = True
            staleCat = True     ; 0.36.0: AI-режим переписывает настройки Petplay - его каталоги другие
            setsDirty = True    ; ответная посылка несёт настройки источника - их набор мог измениться
        EndIf
    ElseIf cmd == "suspend"
        ; PETPLAY-AI (0.23.0): тумблер "Suspend the mod" на Core - пауза мода.
        ; Статусы пересобираются здесь же, при открытой панели (0.36.2); ответная
        ; посылка несёт новое поле suspend и настройки источника
        If br && MPN_State.IsOn()
            br.SetSuspend(on, False)
            changes = True
            setsDirty = True
        EndIf
    ElseIf cmd == "redraw"
        If br
            ; только заказ - новую выборку сделает ближайший тик моста
            br.MPN_MarkResample()
            changes = True
        EndIf
    ElseIf cmd == "reenable"
        If name != ""
            changes = MPN_Blocks.ReenableFailed(name)
        EndIf
    ElseIf cmd == "reenableAll"
        changes = MPN_Blocks.ClearFailed() > 0
    ElseIf cmd == "mpset"
        ; PETPLAY-AI (0.22.0): настройка источника (вкладка Settings на вкладке
        ; MP): id + значение уходят источнику через фасад, он правит то же
        ; значение, что его собственный MCM, и присылает строки изменившихся
        ; настроек - только они и уходят странице (посылать всё состояние из-за
        ; каждого нажатия клавиши нельзя: поле ввода потеряло бы фокус).
        String sid = SkyrimNetApi.GetJsonString(asPayload, "id", "")
        If sid != ""
            String[] changed = MPN_State.SetMPSetting(sid, SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0))
            If changed.Length > 0
                PushSetRows(changed)
            EndIf
            changes = True
            staleCat = True      ; 0.36.0: настройка Petplay может закрыть или открыть его ивент
        EndIf
        typed = True
    ElseIf cmd == "fixsettings"
        ; 0.38.0: кнопка "Fix other MP settings" - внизу страницы Settings вкладки Petplay. То же, что
        ; кнопка MCM и каждая загрузка с AI-режимом (ActivateAIMode(True)): веса, шансы и разговоры
        ; Petplay возвращаются в "не мешать ServitudeNet". Списки пересобираются здесь же, при открытой
        ; панели; без AI-режима кнопке нечего чинить (на странице она тогда недоступна)
        If br && MPN_State.IsOn()
            br.ActivateAIMode(True)
            changes = True
            staleCat = True     ; веса изменились - каталоги Petplay могут быть другими
            setsDirty = True    ; законы применены заново - строки настроек источника могли измениться
        EndIf
    ElseIf cmd == "rebuild"
        ; PETPLAY-AI (0.36.2): страница просит списки после введённого числа -
        ; сама, через 2 с после последней цифры (её таймер: мод не знает, когда
        ; печать кончилась, а под паузой панели его будильники не срабатывают).
        ; Собираем здесь же, в этом стеке
        If br && uiOpen
            PanelAsk()
            br.ServePanel()
            handed = True     ; собрано здесь или собирает другой стек - в обоих случаях посылка старого состояния не нужна
        EndIf
    ElseIf cmd == "refresh"
        ; PETPLAY-AI (0.36.0): страница недосчитала записи крупных партий (или
        ; они пришли битыми) - до конца сеанса записи уходят мелкими, по шесть,
        ; как до 0.36.0. Эта посылка - уже мелкая. Просто "refresh" (кнопка
        ; "Ask the mod again" в пустой панели - с 0.36.1 только там) ничего не меняет
        If SkyrimNetApi.GetJsonBool(asPayload, "small", False) && !uiSmall
            uiSmall = True
            Debug.Trace("[ServitudeNet] UI: the page lost records of the large batches - small ones until the game is closed")
        EndIf
    ElseIf cmd == "owner"
        ; 0.25.0: экран "Owner" - сделать владельцем NPC из списка ближних.
        ; Номер в списке (собран при открытии панели) -> мост вооружает смену;
        ; она пройдёт тиком моста через секунду, когда панель закрыта и игра
        ; снова идёт - Begin/EndOwnership Petplay ждут мир по секунде и дольше
        Int pick = SkyrimNetApi.GetJsonInt(asPayload, "index", -1)
        If pick >= 0 && nearIdx && pick < nearIdx.Length && br
            If br.MPN_ArmOwner(nearScan[nearIdx[pick]])
                ClosePanel()
                RegisterForSingleUpdate(1.0)
                Return
            EndIf
        EndIf
    ElseIf cmd == "end"
        ; 0.29.0: кнопка "End servitude…" на Core - конец отношений с нынешним
        ; владельцем. Панель закрывается, конец проходит тиком моста, когда панель
        ; закрыта и игра снова идёт (снять ошейник в открытом меню нельзя)
        If br && MPN_State.Owner()
            If br.MPN_ArmOwnerEnd()
                ClosePanel()
                RegisterForSingleUpdate(1.0)
                Return
            EndIf
        EndIf
    ElseIf cmd == "trigger"
        ; PETPLAY-AI (0.16.2): "Trigger now" на карточке - вызвать ивент руками.
        ; Имя сверяется со списком статусов (вызвать можно только ивент из
        ; каталога), мост вооружает вызов - наррация владельцу уйдёт тиком
        ; моста через секунду, когда панель закрыта и игра снова идёт
        If kind != "" && name != "" && MPN_Blocks.StatusHas(kind, name) && br
            ; PETPLAY-AI (0.35.0): без владельца вызывать некому - строка на экран
            ; сразу, панель не закрывается (до 0.35.0 вызов вооружался и молча
            ; снимался тиком моста)
            If !MPN_State.Owner()
                Debug.Notification("[ServitudeNet] No owner yet - choose an owner first.")
                Return
            EndIf
            If br.MPN_ArmTrigger(kind, name)
                ClosePanel()
                RegisterForSingleUpdate(1.0)
                Return
            EndIf
        EndIf
    EndIf
    If changes
        PanelAsk()
        If br && staleCat
            br.CatalogsStale()
        EndIf
        ; PETPLAY-AI (0.36.2): панель открыта и число не печатали - списки
        ; собираются здесь же, в этом стеке, и уходят странице (ServePanel):
        ; под паузой панели будильники не срабатывают. До 0.36.0 результат своих
        ; изменений игрок видел, только закрыв панель; в 0.36.0-0.36.1 команда
        ; будила тик моста - и в открытой панели сборка не начиналась никогда
        If br && uiOpen && !typed
            br.ServePanel()
            handed = True     ; собрано здесь или собирает другой стек (ServePanel ответил False): страница ждёт списки
        EndIf
    EndIf
    ; Странице - живой список без пересборки (свои правки она держит сама);
    ; "refresh" и любая незнакомая команда делают то же.
    ; PETPLAY-AI (0.16.1): после ВВЕДЁННОГО числа - не шлём: страница получает
    ; число с клавиатуры каждым нажатием клавиши, а посылка перерисовала бы её
    ; посреди ввода, и поле потеряло бы фокус. Новое значение страница
    ; показывает сама; пересобранные списки просит она сама - через 2 с после
    ; последней цифры (команда "rebuild", 0.36.2)
    ; PETPLAY-AI (0.36.2): после изменения, которое мост собрал здесь же, -
    ; тоже не шлём: странице уже ушли собранные списки (ListsServed), а посылка
    ; старого состояния была бы второй, лишней (2-4 с) и без новых списков
    If !typed && !handed
        PushState()
    EndIf
EndEvent

; Ответ страницы на проверку связи (PingPage): "function/function/complete" -
; вызовы игры доходят, приёмники стоят.
Event OnMlJsResult(String asEventName, String asResult, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    Debug.Trace("[ServitudeNet] UI: page answers - " + asResult)
EndEvent

Event OnMlJsError(String asEventName, String asError, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    Debug.Trace("[ServitudeNet] UI: page script error - " + asError)
EndEvent

; Панель закрыта без нас: Escape или клавиша хоста
Event OnMlExited(String asEventName, String asModId, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    ClosePanel()
EndEvent

; Страница не загрузилась: панель закрыта до конца сессии, настройки - в MCM
Event OnMlFailed(String asEventName, String asDetail, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    Debug.Trace("[ServitudeNet] UI: page failed to load (" + asDetail + ") - the panel stays off this session")
    ClosePanel()
    uiFailed = True
EndEvent

; Страница загрузилась: если панель уже открыта - отдать ей состояние
Event OnMlReady(String asEventName, String asModId, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    uiFailed = False
    Debug.Trace("[ServitudeNet] UI: page ready")
    PingPage()
    setsDirty = True      ; PETPLAY-AI (0.36.0): страница загрузилась заново - её настройки плагина пусты
    If uiOpen
        Magelight.Call(uiView, "mpnOpen", "")
        PushState()
    EndIf
EndEvent

; Игрок выбрал нашу карточку в списке модов хоста (1.11.0+)
Event OnMlLauncher(String asEventName, String asModId, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    OpenPanel()
EndEvent

; ===========================================================================
; Общие настройки (вкладка Core): только ключи этого списка, значения зажаты
; в те же пределы, что слайдеры MCM
; ===========================================================================
Function ApplySetting(String key, Float value)
    If key == "MPN_OfferCount"
        StorageUtil.SetIntValue(None, key, ClampInt(value as Int, 1, 20))
    ElseIf key == "MPN_NoRepeat"
        StorageUtil.SetIntValue(None, key, ClampInt(value as Int, 0, 10))
    ElseIf key == "MPN_CDGlobal"
        ; PETPLAY-AI (0.16.0): глобальный кулдаун, игровые часы (вкладка Core)
        MPN_Blocks.SetCdGlobal(ClampInt(value as Int, 0, 100))
    ElseIf key == "MPN_Initiative"
        If value < 0.0
            value = 0.0
        ElseIf value > 24.0
            value = 24.0
        EndIf
        StorageUtil.SetFloatValue(None, key, value)
    ElseIf key == "MPN_MaxRules"
        ; PETPLAY-AI (0.19.0): лимит одновременных правил на питомце (вкладка Core)
        MPN_Blocks.SetMaxRules(ClampInt(value as Int, 0, 10))
    ; 0.41.0: из них - не больше стольких девайсовых правил (тег Device; поле на Blocks)
    ElseIf key == "MPN_MaxDeviceRules"
        MPN_Blocks.SetMaxDeviceRules(ClampInt(value as Int, 0, 10))
    ; 0.39.2: пауза между словами владельцу о нарушаемом праве, минуты (поле на Core); 1-5
    ElseIf key == "MPN_ViolRepeat"
        MPN_Blocks.SetViolationMinutes(ClampInt(value as Int, 1, 5))
    ; 0.38.0: MPN_CourtAlways - тумблер визита к Ярлу (категория ServitudeNet на Settings вкладки Petplay)
    ; 0.41.0: MPN_Content|creature / MPN_Content|adultery - тумблеры под-вкладки Content (1 = контент разрешён;
    ; ключа нет = выключено). Ключи читает ядро при каждой сборке списков (MPN_Blocks.ContentBlock) - каталогы не нужны
    ElseIf key == "MPN_StoryBoxes" || key == "MPN_Rule|dungeon" || key == "MPN_Rule|sense" || key == "MPN_OnePerGroup" || key == "MPN_Rule|heavy" || key == "MPN_CourtAlways" || key == "MPN_Content|creature" || key == "MPN_Content|adultery"
        StorageUtil.SetIntValue(None, key, MPN_Blocks.Flag(value != 0.0))
    EndIf
EndFunction

Int Function ClampInt(Int v, Int lo, Int hi)
    If v < lo
        Return lo
    ElseIf v > hi
        Return hi
    EndIf
    Return v
EndFunction

; ===========================================================================
; Состояние для страницы: маленькие записи, без json и без экранирования.
; Разделители - символы с кодом 1 (поля) и 2 (записи, строки списков).
; ===========================================================================

; Одна посылка данных: begin -> core -> seen -> rows (по ROWS_PER_CALL) -> end.
; Две посылки сразу (открытие и почти одновременно кнопка страницы) мешали
; друг другу - страница получала "121 запись из 55". Кто пришёл, пока посылка
; идёт (другой стек), просит повторить и уходит.
Function PushState()
    If uiView <= 0
        Return
    EndIf
    If pushing
        pushAgain = True
        Return
    EndIf
    pushing = True
    PushOnce()
    pushing = False
    While pushAgain
        pushAgain = False
        pushing = True
        PushOnce()
        pushing = False
    EndWhile
EndFunction

Function PushOnce()
    String sep = StringUtil.AsChar(1)
    String sep2 = StringUtil.AsChar(2)
    ; PETPLAY-AI (0.35.1): замер посылки - чтение настроек плагина, вызовы
    ; страницы (считает Host), всё остальное - сборка записей
    Float ts = Utility.GetCurrentRealTime()
    pushHost = 0.0
    pushCalls = 0
    ; PETPLAY-AI (0.39.0): замер по частям (pushRest) и счётчики дорог разбора
    ; строки (EventRecord)
    pushRest = ""
    recFast = 0
    recPass = 0
    recSlow = 0
    ; PETPLAY-AI (0.22.0): настройки источника (вкладка Settings) - каталог
    ; отдаёт сам источник через фасад, ядро только пересылает его строки
    ; PETPLAY-AI (0.36.0): читаются и едут, только когда изменились (setsDirty)
    ; или страница новая - на каждой посылке они были заметной долей: и
    ; чтение, и свои вызовы страницы
    ; PETPLAY-AI (0.39.0): читаются и едут ПОСЛЕ записей ивентов - внизу
    ; посылки. Страница начинает с Core, настройки нужны на Settings вкладки
    ; Petplay: Core заполняется, не дожидаясь каталога (в профиле пользователя
    ; он читался 1,6-2,6 с - лог 23.12). Мир под паузой стоит, значение то же,
    ; что читалось до первого вызова страницы
    Bool withSets = setsDirty
    Float tSets = 0.0
    ; ЖИВОЙ список - собранный до конца (в другом буфере в это время может
    ; собираться новый)
    ; PETPLAY-AI (0.36.6): одной копией, ДО первого вызова страницы, и записи
    ; шапки - тоже: посылка шлёт и подписывает (SigOf) одно и то же, что бы ни
    ; делали сборки, пока она идёт (см. LiveRows)
    String[] rows = LiveRows()
    Float tList = Utility.GetCurrentRealTime() - ts
    String core = CoreRecord(sep)
    String seen = SeenRecord(sep, sep2)
    String onPet = OnPetRecord(sep, sep2)
    String near = NearRecord(sep, sep2)
    String collar = CollarNames(sep2)
    Float tHead = Utility.GetCurrentRealTime() - ts
    ; PETPLAY-AI (0.36.0): странице - буквами аргумента mpnBegin: "s" -
    ; настроек в этой посылке нет, держать прежние; "m" - записи пойдут
    ; мелкими партиями. Пустой аргумент - как прежде
    String flags = ""
    If !withSets
        flags = "s"
    EndIf
    If uiSmall
        flags = flags + "m"
    EndIf
    Host("mpnBegin", flags)
    Host("mpnCore", core)
    Host("mpnSeen", seen)
    Host("mpnOnPet", onPet)
    ; 0.25.0: кандидаты во владельцы (экран "Owner") - обзор на момент открытия
    Host("mpnNear", near)
    ; 0.26.0: подписи ошейников (категория Devices) - выбор уходит 19-м полем Core
    Host("mpnCollar", collar)
    Int n = rows.Length
    Int sent = 0
    Int inCall = 0
    Int chars = 0
    String batch = ""
    Int i = 0
    While i < n
        String rec = EventRecord(rows[i], sep)
        If rec != ""
            sent += 1
            ; PETPLAY-AI (0.36.0): партия полна - по числу записей (RowsPerCall)
            ; или по знакам (CallBudget). Вызов страницы на паузе стоит десятые
            ; доли секунды независимо от объёма - посылка держится на числе
            ; вызовов. Запись длиннее бюджета едет одна, целиком
            If inCall > 0 && (inCall >= RowsPerCall() || chars + StringUtil.GetLength(rec) + 1 > CallBudget())
                Host("mpnRows", batch)
                batch = ""
                inCall = 0
                chars = 0
            EndIf
            If inCall > 0
                batch += sep2
            EndIf
            batch += rec
            chars += StringUtil.GetLength(rec) + 1
            inCall += 1
        EndIf
        i += 1
    EndWhile
    If inCall > 0
        Host("mpnRows", batch)
    EndIf
    Float tRec = Utility.GetCurrentRealTime() - ts
    ; PETPLAY-AI (0.39.0): настройки плагина - после записей ивентов (см. вверху посылки)
    If withSets
        String[] sets = MPN_State.MPSettingsCatalog()
        tSets = Utility.GetCurrentRealTime() - ts - tRec
        PushSetRows(sets)
        setsDirty = False
    EndIf
    Host("mpnEnd", sent as String)
    sentRows = sent
    Float tSent = Utility.GetCurrentRealTime() - ts
    ; PETPLAY-AI (0.36.0): какие данные ушли - с ними сверяется следующая посылка после пересборки (PushIfChanged).
    ; PETPLAY-AI (0.36.4): кусками (SigChunks) - одной строкой её писал в сейв, и сейв переставал читаться
    ; PETPLAY-AI (0.36.6): из ушедшего - записей шапки и той копии строк, что ушли (до 0.36.5 читалась
    ; из списков в конце посылки: сборка, прошедшая за это время, подписывала странице то, чего она не получала)
    sigParts = SigChunks(SigOf(core, seen, onPet, near, collar, rows))
    Float took = Utility.GetCurrentRealTime() - ts
    MPN_Bridge br = Self as MPN_Bridge
    pushParts = "settings " + br.Tenths(tSets) + " s, the page " + br.Tenths(pushHost) + " s in " + pushCalls \
        + " calls, the rest " + br.Tenths(took - tSets - pushHost) + " s"
    ; PETPLAY-AI (0.39.0): из чего сложилась остальная работа - живой список, записи шапки, записи ивентов (с вызовами
    ; страницы между ними) и подпись; скольким записям хватило одного вызова игры на разбор, сколькие разобраны своим проходом
    pushRest = "the list " + br.Tenths(tList) + " s, the head " + br.Tenths(tHead - tList) + " s, the records " \
        + br.Tenths(tRec - tHead) + " s (" + recFast + " rows in one call of the game, " + recPass + " in a pass of our own, " \
        + recSlow + " the old way), the sign " + br.Tenths(took - tSent) + " s"
EndFunction

; PETPLAY-AI (0.35.1): вызов страницы с замером. На паузе каждый вызов хоста
; стоит заметного времени - по числу и суммарному времени вызовов видно, что
; ускорять в посылке
Function Host(String fn, String arg)
    Float t = Utility.GetCurrentRealTime()
    Magelight.Call(uiView, fn, arg)
    pushHost += Utility.GetCurrentRealTime() - t
    pushCalls += 1
EndFunction

; PETPLAY-AI (0.36.0): сколько записей уходит одним вызовом. Крупная партия
; экономит вызовы страницы (52 записи: 4-5 вызовов вместо девяти); страница,
; не досчитавшая записи крупной партии, просит мелкие (команда refresh с
; small) - тогда по шесть, как было до 0.36.0
Int Function RowsPerCall()
    If uiSmall
        Return 6
    EndIf
    Return 15
EndFunction

; PETPLAY-AI (0.36.0): предел знаков одного вызова страницы: партия
; собирается, пока в неё помещается очередная запись. Мелкими партиями
; предела нет - их размер прежний (шесть записей)
Int Function CallBudget()
    If uiSmall
        Return 1000000
    EndIf
    Return 4000
EndFunction

; PETPLAY-AI (0.22.0): строки настроек источника (MPN_State.MPSettingsCatalog)
; странице записями "mpnSet" - та же партия, что у ивентов. Строка каталога
; разделена "|" и уходит как есть (в StringUtil нет замены подстроки): страница
; режет поля по "|", записи - по символу 2. Данные страницы - самого
; источника, ядро их не читает. PETPLAY-AI (0.36.0): партия - как у записей
; ивентов: по числу строк и по знакам
Function PushSetRows(String[] rows)
    If uiView <= 0
        Return
    EndIf
    String sep2 = StringUtil.AsChar(2)
    Int inCall = 0
    Int chars = 0
    String batch = ""
    Int i = 0
    While rows && i < rows.Length
        If rows[i] != ""
            If inCall > 0 && (inCall >= RowsPerCall() || chars + StringUtil.GetLength(rows[i]) + 1 > CallBudget())
                Host("mpnSet", batch)
                batch = ""
                inCall = 0
                chars = 0
            EndIf
            If inCall > 0
                batch += sep2
            EndIf
            batch += rows[i]
            chars += StringUtil.GetLength(rows[i]) + 1
            inCall += 1
        EndIf
        i += 1
    EndWhile
    If inCall > 0
        Host("mpnSet", batch)
    EndIf
EndFunction

; Один ивент, 12 полей: kind, имя, состояние, код причины, класс цвета,
; причина словами, текст статуса (строка промпта либо отказ владельцу),
; описание, где начинается, выключен игроком (1/0), собственный кулдаун в
; игровых днях (0 = нет; 0.16.0), источник - core / mp (0.18.0: вкладка
; события - это его источник). "" = пустая строка статуса.
; PETPLAY-AI (0.34.0): 13-е поле - срок правила в игровых часах (RuleHours): у
; собственного правила ядра число, иначе "".
; PETPLAY-AI (0.39.0): строка статуса разбирается немногими вызовами игры
; (MPN_Blocks.SplitFields, восемь полей) - прежде восемь обращений к полям
; искали разделитель каждый с начала строки, около восьмидесяти вызовов на
; запись. Строка не в восемь полей (старый формат, "|" в тексте) разбирается
; как прежде. Счётчики recFast / recPass / recSlow (обнуляет посылка) говорят в
; строке замера, какая дорога работала в игре. 0.39.1: игра спрошена здесь,
; чтобы замер ЗНАЛ дорогу, а не гадал: ответ игры годится - один вызов; нет -
; SplitFields разбирает своим проходом (внутри он спрашивает игру ещё раз);
; строка другого формата - прежний путь (road: 0 / 1 / 2)
; PETPLAY-AI (0.41.0): 14-е поле - теги ивента. Поле тегов строки статуса
; ядро читало давно, но только свои служебные пометки (town, instant); теперь
; страница рисует из него строку "Tags" карточки - остальные теги источника
; (device, heavy, adultery, creature, long), без тегов - "None". Служебные
; пометки страница не показывает (строка условий уже говорит своё)
; PETPLAY-AI (0.41.1): 9-е поле - "Conditions" (слово пользователя 25.12.2026;
; было "Where it starts"): у сцены - место и часы словами её источника, если он
; их объявил (MPN_Blocks.Conditions), иначе место по тегу, как прежде
String Function EventRecord(String r, String sep)
    String[] p = StringUtil.Split(r, "|")
    Bool fast = p.Length == 8
    Int road = 0
    If !fast
        p = MPN_Blocks.SplitFields(r, 8)
        fast = p.Length == 8
        If fast
            road = 1
        Else
            road = 2
        EndIf
    EndIf
    String name
    String kind
    String st
    String code
    String text
    String desc
    String tags
    String source
    If fast
        kind = p[0]
        name = p[1]
        st = p[2]
        code = p[3]
        text = p[4]
        desc = p[5]
        tags = p[6]
        source = p[7]
    Else
        name = MPN_Blocks.StName(r)
        kind = MPN_Blocks.StKind(r)
        st = MPN_Blocks.StState(r)
        code = MPN_Blocks.StCode(r)
        text = MPN_Blocks.StText(r)
        desc = MPN_Blocks.StDesc(r)
        tags = MPN_Blocks.StTags(r)
        source = MPN_Blocks.StSource(r)
    EndIf
    If name == ""
        Return ""
    EndIf
    If road == 0
        recFast += 1
    ElseIf road == 1
        recPass += 1
    Else
        recSlow += 1
    EndIf
    ; PETPLAY-AI (0.41.1): 9-е поле - строка "Conditions" карточки (до 0.41.0
    ; "Where it starts"). Сцена, чей источник объявил свои условия
    ; (MPN_Blocks.Conditions), несёт их - место и часы словами источника; прочая
    ; сцена, правила и поручения - место по тегу, как прежде. Хранилище
    ; спрашивается только у сцен: условия объявляют лишь сцены
    String where = MPN_Blocks.WhereText(tags)
    If kind == "scene"
        String own = MPN_Blocks.ConditionsOf(kind, name)
        If own != ""
            where = own
        EndIf
    EndIf
    Return kind + sep + name + sep + st + sep + code + sep + MPN_Blocks.UiClass(st, code) + sep \
        + ReasonLine(kind, name, code) + sep + text + sep + desc + sep \
        + where + sep + MPN_Blocks.Flag(MPN_Blocks.IsOff(kind, name)) + sep \
        + MPN_Blocks.CdDays(kind, name) + sep + source + sep + RuleHours(kind, name) + sep + tags
EndFunction

; PETPLAY-AI (0.34.0): 13-е поле записи - срок правила в игровых часах (поле
; "Lasts" на карточке): у собственного правила ядра (SN_Rules) - число, у
; всего прочего - пустая строка (карточка поля не рисует)
String Function RuleHours(String kind, String name)
    If kind == "rule" && SN_Rules.Owns(name)
        Return SN_Rules.Hours(name) as String
    EndIf
    Return ""
EndFunction

; Причина словами для карточки. "off" от источника (выключен собственными
; настройками Mothra's Petplay - вес 0), а не нашим тумблером - говорим прямо.
; Остальное решает ядро (MPN_Blocks.ReasonOf): у кулдауна - со сроком, у
; занятости сценой - с именем сцены.
String Function ReasonLine(String kind, String name, String code)
    If code == "off" && !MPN_Blocks.IsOff(kind, name)
        Return "switched off in Mothra's Petplay's own settings"
    EndIf
    Return MPN_Blocks.ReasonOf(kind, name, code)
EndFunction

; Общее, 15 полей: AI-режим, владелец, MP установлен, где мы, бюджет
; выборки, окно повторов, правило данжа, правило смысла, инициатива (ч),
; сторибоксы, число записей о фейлах, номер сборки статусов (ген: изменился -
; данные уже учитывают изменения, сделанные из панели), глобальный кулдаун в
; игровых часах (0 = нет; 0.16.0), лимит одновременных правил на питомце
; (0-10; 0.19.0). PETPLAY-AI (0.20.1): поля "тихо в данжах" нет;
; настройка "MPN_NoDungeonInitiative" больше не читается. PETPLAY-AI (0.20.2):
; 15-е поле - "хоть один ивент каждой группы" (MPN_OnePerGroup, тумблер
; Core; заменил гарантию «хотя бы одна сцена»). PETPLAY-AI (0.23.0): 16-е
; поле - мод на паузе (тумблер "Suspend the mod", MPN_Suspend).
; PETPLAY-AI (0.23.4): 17-е поле - bond владельца целым
; (MPN_State.OwnerBondText; "" - владельца нет). PETPLAY-AI (0.33.0): bond -
; число ядра (MPN_State.Bond), не Mothra's Petplay; показывается и без плагина.
; PETPLAY-AI (0.25.0): 18-е поле - есть владелец (0/1): странице нужно знать,
; "Choose owner…" ей предложить или "Change owner…" (имя для этого не годится).
; PETPLAY-AI (0.26.0): 19-е поле - выбор ошейника (0 = "No collar", 0.28.1;
; 1..6 = наш список; MPN_Collar, см. SN_Collar); подписи - записью mpnCollar.
; PETPLAY-AI (0.32.0): 20-е поле - законы и регистрация включены (1/0;
; MPN_LawsOn, тумблер "Laws and registration mechanic" на Settings вкладки Petplay).
; PETPLAY-AI (0.34.2): 21-е поле - тяжёлый бондаж вне города запрещён (1/0;
; MPN_Rule|heavy, тумблер "Disable heavy bondage outside towns" на Core; ключа
; нет = включено).
; PETPLAY-AI (0.38.0): 22-е поле - визит к Ярлу всегда в списках владельца, пока в
; городе есть дело двора (1/0; MPN_CourtAlways, тумблер в категории ServitudeNet
; на Settings вкладки Petplay; ключа нет = включено - как вели себя списки до
; тумблера).
; PETPLAY-AI (0.39.2): 23-е поле - пауза между словами владельцу о нарушаемом
; праве, целые минуты реального времени 1-5 (MPN_ViolRepeat; поле "Owner punishes
; the broken rule after N minutes" на Core; ключа нет = 3). Сам тумблер "Owner
; decided by AI" с этой же сборки страница не рисует (слово пользователя
; 24.12.2026: он важен лишь при установленном плагине и был кнопкой "мод
; работает" первых версий - теперь мод держит "Suspend the mod"); первое поле
; записи (AI-режим) остаётся: вне AI-режима страница называет это состояние.
; PETPLAY-AI (0.41.0): с 24-го по 26-е поле - лимит девайсовых правил
; (MPN_MaxDeviceRules, 0-10; поля "Maximum device rules" на Blocks; ключа нет
; = 10) и два тумблера контента под-вкладки Content (1 = разрешено; ключа нет =
; выключено): creature, adultery. Блок ставит ядро по тегу ивента.
String Function CoreRecord(String sep)
    String loc = "a town, a home or an ordinary interior"
    Int lc = StorageUtil.GetIntValue(None, "MPN_LocClass", 0)
    If lc == 1
        loc = "dungeon"
    ElseIf lc == 2
        loc = "the wild"
    EndIf
    ; PETPLAY-AI (0.28.0): "Mothra's Petplay работает в этом сеансе" - как
    ; спрашивает мост (MPReady); без него вкладка Petplay говорит "not found"
    MPN_Bridge br = Self as MPN_Bridge
    Bool mpReady = False
    If br
        mpReady = br.MPReady()
    EndIf
    Return MPN_Blocks.Flag(MPN_State.IsOn()) + sep + OwnerName() + sep + MPN_Blocks.Flag(mpReady) + sep + loc + sep \
        + StorageUtil.GetIntValue(None, "MPN_OfferCount", 12) + sep + StorageUtil.GetIntValue(None, "MPN_NoRepeat", 0) + sep \
        + StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) + sep + StorageUtil.GetIntValue(None, "MPN_Rule|sense", 1) + sep \
        + (StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0) as Int) + sep \
        + StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) + sep + StorageUtil.StringListCount(None, "MPN_FailedLog") + sep + MPN_Blocks.Generation() + sep \
        + MPN_Blocks.CdGlobal() + sep + MPN_Blocks.MaxRules() + sep + StorageUtil.GetIntValue(None, "MPN_OnePerGroup", 1) + sep \
        + MPN_Blocks.Flag(MPN_State.IsSuspended()) + sep + MPN_State.OwnerBondText() + sep \
        + MPN_Blocks.Flag(MPN_State.Owner() != None) + sep + SN_Collar.Choice() + sep + MPN_Blocks.Flag(MPN_State.LawsOn()) + sep \
    + StorageUtil.GetIntValue(None, "MPN_Rule|heavy", 1) + sep + StorageUtil.GetIntValue(None, "MPN_CourtAlways", 1) + sep \
    + MPN_Blocks.ViolationMinutes() + sep + MPN_Blocks.MaxDeviceRules() + sep \
    + StorageUtil.GetIntValue(None, "MPN_Content|creature", 0) + sep + StorageUtil.GetIntValue(None, "MPN_Content|adultery", 0)
EndFunction

; Подписи выбора ошейника (0.26.0): через sep2, по порядку номеров выбора
String Function CollarNames(String sep2)
    String[] n = SN_Collar.Names()
    String t = ""
    Int i = 0
    While i < n.Length
        If i > 0
            t += sep2
        EndIf
        t += n[i]
        i += 1
    EndWhile
    Return t
EndFunction

; PETPLAY-AI (0.19.0): правила на питомце - список пула (MPN_Blocks.RulesOn):
; по строке "имя<sep>статус игроку" на каждое, строки через sep2; "" - правил
; нет. Статус словами источника - страница только рисует. Список актуален,
; пока включён AI-режим (его публикует тик моста): вне AI-режима отдаём
; пустым, чтобы панель не показывала вчерашнее.
String Function OnPetRecord(String sep, String sep2)
    String t = ""
    Int n = MPN_Blocks.RulesOn()
    If !MPN_State.IsOn()
        n = 0
    EndIf
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, "MPN_RulesNow", i)
        If i > 0
            t += sep2
        EndIf
        t += MPN_Blocks.Field(r, 0) + sep + MPN_Blocks.Field(r, 1)
        i += 1
    EndWhile
    Return t
EndFunction

String Function OwnerName()
    ; 0.25.0: владелец мог уйти или смениться через диалог Petplay, пока
    ; AI-режим был выключен и тика моста не было, - сверяем перед показом
    MPN_Bridge br = Self as MPN_Bridge
    If br
        br.OwnerSync()
    EndIf
    Actor owner = MPN_State.Owner()
    If owner
        Return owner.GetDisplayName()
    EndIf
    Return "nobody"
EndFunction

; Ближние NPC - кандидаты во владельцы (экран "Owner", 0.25.0): живые взрослые
; не враждебные ИМЕННЫЕ NPC (0.28.4, NamedCandidate ниже) в радиусе 4000 (как
; isSpouseNearby у Petplay), кроме игрока, стражей и нынешнего владельца; не
; более 60, в порядке обзора ячейки.
; По расстоянию их расставляет страница (ей уходят имя и дистанция): сортировку
; на паузе Papyrus тянул бы секунды. Массив актёров нужной длины в игре не
; создать (есть только Form[]/String[]), поэтому держим обзор целиком и номера
; годных кандидатов в нём. Формы между страницей и игрой не ходят: страница
; шлёт номер кандидата в этом списке.
; 0.28.4: кандидат - только именной NPC (решение пользователя: «должен искать
; только именных npc, только взрослых, только людей/игровые расы и без пустой
; строки»). Unique - база NPC помечена в Creation Kit как уникальная: у Courier,
; стражников и прочих рядовых NPC она не помечена, у Ysolda или Nazeem - да.
; Игровая раса - флаг Playable у расы: cat, тигры и прочие звери уходят, расы из
; модов остаются. Имя - непустое: пустая строка в списке давала вопрос «Make
; your owner?» без имени. Дети отсеиваются выше (IsChild). Вариант «только
; фолловеры» пользователь отклонил: список остаётся надмножеством.
Bool Function NamedCandidate(Actor a)
    ActorBase ab = a.GetLeveledActorBase()
    If !ab || !ab.IsUnique()
        Return False
    EndIf
    Race r = a.GetRace()
    If !r || !r.IsPlayable()
        Return False
    EndIf
    Return a.GetDisplayName() != ""
EndFunction

Function CollectNearby()
    Actor pl = Game.GetPlayer()
    nearScan = MiscUtil.ScanCellNPCs(pl, 4000.0, None, True)
    nearIdx = Utility.CreateIntArray(0)
    Actor owner = MPN_State.Owner()
    Int n = nearScan.Length
    Int i = 0
    While i < n && nearIdx.Length < 60
        Actor a = nearScan[i]
        If a && a != pl && a != owner && !a.IsDead() && !a.IsChild() && !a.IsHostileToActor(pl) \
            && StorageUtil.GetIntValue(a, MPN_State.KeyIsGuard(), 0) != 1 && NamedCandidate(a)
            nearIdx = Utility.ResizeIntArray(nearIdx, nearIdx.Length + 1)
            nearIdx[nearIdx.Length - 1] = i
        EndIf
        i += 1
    EndWhile
    Debug.Trace("[ServitudeNet] UI: owner candidates nearby - " + nearIdx.Length + " of " + n)
EndFunction

; Кандидаты во владельцы для страницы (0.25.0): строки "имя<sep>дистанция"
; через sep2, в порядке списка (номер строки шлёт обратно страница).
String Function NearRecord(String sep, String sep2)
    String t = ""
    If !nearIdx || !nearScan
        Return t
    EndIf
    Int i = 0
    While i < nearIdx.Length
        If i > 0
            t += sep2
        EndIf
        Actor a = nearScan[nearIdx[i]]
        t += a.GetDisplayName() + sep + (a.GetDistance(Game.GetPlayer()) as Int)
        i += 1
    EndWhile
    Return t
EndFunction

; "What the owner sees" (с 0.38.0 - подвкладка View вкладки Core) - те же ключи, что читает 0350. 13 полей: показано
; правил, всего, список правил, почему нельзя новое правило, показано сцен,
; всего, список сцен, показано поручений, всего, список поручений, идущее
; поручение, строка Lately, правила на питомце. PETPLAY-AI (0.18.0): поля
; "дело двора" нет - визит к двору стоит строкой в списке сцен.
; PETPLAY-AI (0.21.0): 16 полей - добавлены показано трюков, всего, список
; трюков (в конце записи).
String Function SeenRecord(String sep, String sep2)
    Return StorageUtil.GetIntValue(None, "MPN_DealShown", 0) + sep + StorageUtil.GetIntValue(None, "MPN_DealTotal", 0) + sep \
        + ListText("MPN_SampleDeals", sep2) + sep + StorageUtil.GetStringValue(None, "MPN_WhyNoDeal", "") + sep \
        + StorageUtil.GetIntValue(None, "MPN_EventShown", 0) + sep + StorageUtil.GetIntValue(None, "MPN_EventTotal", 0) + sep \
        + ListText("MPN_SampleEvents", sep2) + sep \
        + StorageUtil.GetIntValue(None, "MPN_ErrandShown", 0) + sep + StorageUtil.GetIntValue(None, "MPN_ErrandTotal", 0) + sep \
        + ListText("MPN_SampleErrands", sep2) + sep \
        + StorageUtil.GetStringValue(None, "MPN_ErrandText", "") + sep \
        + StorageUtil.GetStringValue(None, "MPN_HistoryText", "") + sep + StorageUtil.GetStringValue(None, "MPN_Deals", "") + sep \
        + StorageUtil.GetIntValue(None, "MPN_TrickShown", 0) + sep + StorageUtil.GetIntValue(None, "MPN_TrickTotal", 0) + sep \
        + ListText("MPN_SampleTricks", sep2)
EndFunction

; Список StorageUtil одной строкой, элементы через разделитель
String Function ListText(String key, String sep2)
    String t = ""
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        If i > 0
            t += sep2
        EndIf
        t += StorageUtil.StringListGet(None, key, i)
        i += 1
    EndWhile
    Return t
EndFunction
