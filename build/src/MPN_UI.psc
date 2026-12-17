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

НА ПАУЗЕ НЕ ПЕРЕСБИРАЕМ (0.15.2). При открытом меню (игра на паузе) Papyrus
работает в сотни раз медленнее: пересборка статусов из панели шла 20-100 с и
держала стек (прогон 0.15.1, 12/11/2026), а две посылки данных мешали друг
другу. Поэтому панель только показывает ЖИВОЙ список (его собрал последний
тик моста - MPN_Blocks.LiveKey) и пишет настройки. То, что меняет статусы
(тумблер ивента, правила, бюджет выборки, окно повторов, redraw, снятие
фейлов, AI on/off), помечается uiDirty и пересчитывается тиком моста сразу
после закрытия панели (RegisterForSingleUpdate). До тех пор страница
показывает переключённое игроком сама; поле gen записи Core (номер сборки)
говорит ей, когда пришли данные, уже учитывающие её изменения.

ТРАНСПОРТ игра -> страница (0.15.1). НЕ одним json: первый прогон в игре
показал, что одна большая json-строка (~25 КБ, сотни экранированных
кавычек) до страницы не доходит разобранной, а окно открывалось ~8 с.
Теперь - маленькие записи, по несколько штук на вызов Call, без json и без
экранирования: поля разделены символом с кодом 1, записи и строки списков -
символом с кодом 2 (в текстах их не бывает).
  mpnBegin -> mpnCore -> mpnSeen -> mpnOnPet (правила на питомце) -> mpnSet
  (настройки источника, 0.22.0) -> mpnRows (записи ивентов) -> mpnEnd
При каждом открытии, до данных, - mpnOpen: страница начинает с вкладок.
Экрана ожидания нет (убран 0.15.3: его текст стоял рядом с панелью и сдвигал
её с центра): рамка окна видна сразу, содержание приходит с данными; пока
данных нет, в панели только кнопка "Ask the mod again" (та же команда
refresh) - она же лежит на вкладке Core.
Страница отвечает подтверждением приёма (команда "state") и пишет в лог
хоста (console.warn -> Magelight.log, "[view N console/warn]").

Служебные поля (kind, state, код, класс цвета) страница приводит к нижнему
регистру сама: Papyrus хранит строки без учёта регистра (побеждает первое
написание, встреченное игрой), а JS сравнивает строго - с строгими
сравнениями вкладки панели оставались пустыми при 55 полученных записях.

(String asEventName, String strArg, Float numArg, Form akSender).

Страница -> игра: window.mpnCmd(json) -> ModEvent Magelight_JS_mpnCmd
(strArg = json, numArg = view). Команды: close, off, set, cd, ai, redraw,
reenable, reenableAll, mpset, trigger, suspend, refresh (повторить посылку),
state - подтверждение приёма (только в лог). "suspend" (0.23.0) - тумблер
"Suspend the mod" на Core: on; паузу ставит и снимает мост
(MPN_Bridge.SetSuspend), ответная посылка несёт поле suspend записи Core и
настройки источника уже без категории Laws. "mpset" (0.22.0) - настройка источника
со вкладки Settings: id, value; источник (через MPN_State.SetMPSetting) правит
то же значение, что его собственный MCM, и странице уходят только изменившиеся
строки (запись mpnSet). "cd" (0.16.0) - собственный кулдаун ивента: kind, name,
value (игровые дни 0-30, 0 = выкл); глобальный кулдаун - команда "set" с ключом
MPN_CDGlobal (игровые часы 0-100). Обе настройки меняют статусы - их, как
прочее, пересчитает тик моста после закрытия панели. С 0.16.1 все числовые
настройки панель принимает полем ввода и шлёт каждым нажатием клавиши (чтобы
введённое не потерялось при закрытии панели), поэтому после "cd" и числовых
"set" (OfferCount, NoRepeat, CDGlobal, Initiative) ответная посылка списков
НЕ идёт: страница перерисовалась бы посреди ввода, и поле потеряло бы фокус.
"trigger" (0.16.2) - вызвать ивент (kind, name): имя сверяется со списком
статусов, мост вооружает вызов, панель закрывается, тик моста через секунду
доставляет наррацию владельцу. Ответной посылки нет - панель уже закрыта.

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
Bool uiDirty = False    ; из панели поменяли статусы - пересобрать после закрытия
Bool pushing = False    ; посылка данных идёт (другой стек просит повторить)
Bool pushAgain = False  ; во время посылки пришла команда - повторить после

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
    uiDirty = False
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
    ; последнего тика. Статусы здесь НЕ пересобираем: на паузе сборка шла бы
    ; 20-100 с (см. шапку). mpnOpen - страница начинает с вкладок (не с
    ; карточки, оставленной в прошлый раз); экрана ожидания у страницы нет -
    ; рамка окна видна сразу, содержание приходит с данными (0.15.3).
    Magelight.Call(uiView, "mpnOpen", "")
    Float t0 = Utility.GetCurrentRealTime()
    PushState()
    Debug.Trace("[ServitudeNet] UI: open - push " + (Utility.GetCurrentRealTime() - t0) + " s, rows " + sentRows)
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
    If uiDirty
        uiDirty = False
        ; Из панели что-то поменяли - пересобрать статусы тиком моста через
        ; секунду, когда игра снова идёт (на паузе сборка тянулась бы до
        ; полуторы минуты). AI-режим выключен - тик сам выйдет: списков у
        ; владельца всё равно нет.
        RegisterForSingleUpdate(1.0)
        Debug.Trace("[ServitudeNet] UI: close - changed from the panel, the bridge tick rebuilds the lists")
    EndIf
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
    ElseIf cmd == "set"
        String key = SkyrimNetApi.GetJsonString(asPayload, "key", "")
        ApplySetting(key, SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0))
        changes = key != "MPN_Initiative" && key != "MPN_StoryBoxes"
        typed = key == "MPN_OfferCount" || key == "MPN_NoRepeat" || key == "MPN_CDGlobal" || key == "MPN_Initiative"
    ElseIf cmd == "ai"
        If br
            br.SetAI(on)
            changes = True
        EndIf
    ElseIf cmd == "suspend"
        ; PETPLAY-AI (0.23.0): тумблер "Suspend the mod" на Core - пауза мода.
        ; Статусы пересчитает тик моста после закрытия панели; ответная
        ; посылка (не typed) несёт новое поле suspend и настройки источника
        If br && MPN_State.IsOn()
            br.SetSuspend(on, False)
            changes = True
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
        EndIf
        typed = True
    ElseIf cmd == "trigger"
        ; PETPLAY-AI (0.16.2): "Trigger now" на карточке - вызвать ивент руками.
        ; Имя сверяется со списком статусов (вызвать можно только ивент из
        ; каталога), мост вооружает вызов - наррация владельцу уйдёт тиком
        ; моста через секунду, когда панель закрыта и игра снова идёт
        If kind != "" && name != "" && MPN_Blocks.StatusHas(kind, name) && br
            If br.MPN_ArmTrigger(kind, name)
                ClosePanel()
                RegisterForSingleUpdate(1.0)
                Return
            EndIf
        EndIf
    EndIf
    If changes
        uiDirty = True
    EndIf
    ; Странице - живой список без пересборки (свои правки она держит сама);
    ; "refresh" и любая незнакомая команда делают то же.
    ; PETPLAY-AI (0.16.1): после ВВЕДЁННОГО числа - не шлём. Числовые настройки
    ; страница теперь получает с клавиатуры и присылает каждым нажатием клавиши
    ; (чтобы введённое не потерялось при закрытии панели), а посылка - это
    ; десятки вызовов хоста и 0.6-2.3 с на паузе: страница перерисовалась бы
    ; посреди ввода, и поле потеряло бы фокус. Новое значение страница
    ; показывает сама; статусы пересчитает тик моста после закрытия панели
    If !typed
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
    ElseIf key == "MPN_StoryBoxes" || key == "MPN_Rule|dungeon" || key == "MPN_Rule|sense" || key == "MPN_OnePerGroup"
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
    ; ЖИВОЙ список - собранный до конца (в другом буфере в это время может
    ; собираться новый)
    String sk = MPN_Blocks.LiveKey()
    Magelight.Call(uiView, "mpnBegin", "")
    Magelight.Call(uiView, "mpnCore", CoreRecord(sep))
    Magelight.Call(uiView, "mpnSeen", SeenRecord(sep, sep2))
    Magelight.Call(uiView, "mpnOnPet", OnPetRecord(sep, sep2))
    ; PETPLAY-AI (0.22.0): настройки источника (вкладка Settings) - каталог
    ; отдаёт сам источник через фасад, ядро только пересылает его строки
    PushSetRows(MPN_State.MPSettingsCatalog())
    Int n = StorageUtil.StringListCount(None, sk)
    Int sent = 0
    Int inCall = 0
    String batch = ""
    Int i = 0
    While i < n
        String rec = EventRecord(StorageUtil.StringListGet(None, sk, i), sep)
        If rec != ""
            If inCall > 0
                batch += sep2
            EndIf
            batch += rec
            inCall += 1
            sent += 1
            If inCall >= RowsPerCall()
                Magelight.Call(uiView, "mpnRows", batch)
                batch = ""
                inCall = 0
            EndIf
        EndIf
        i += 1
    EndWhile
    If inCall > 0
        Magelight.Call(uiView, "mpnRows", batch)
    EndIf
    Magelight.Call(uiView, "mpnEnd", sent as String)
    sentRows = sent
EndFunction

; Сколько записей ивентов уходит одним вызовом: немного, чтобы аргумент
; оставался коротким, и не по одной - чтобы не забивать очередь вызовов хоста.
Int Function RowsPerCall() Global
    Return 6
EndFunction

; PETPLAY-AI (0.22.0): строки настроек источника (MPN_State.MPSettingsCatalog)
; странице записями "mpnSet" - та же партия, что у ивентов. Строка каталога
; разделена "|" и уходит как есть (в StringUtil нет замены подстроки): страница
; режет поля по "|", записи - по символу 2. Данные страницы - самого
; источника, ядро их не читает.
Function PushSetRows(String[] rows)
    If uiView <= 0
        Return
    EndIf
    String sep2 = StringUtil.AsChar(2)
    Int inCall = 0
    String batch = ""
    Int i = 0
    While rows && i < rows.Length
        If rows[i] != ""
            If inCall > 0
                batch += sep2
            EndIf
            batch += rows[i]
            inCall += 1
            If inCall >= RowsPerCall()
                Magelight.Call(uiView, "mpnSet", batch)
                batch = ""
                inCall = 0
            EndIf
        EndIf
        i += 1
    EndWhile
    If inCall > 0
        Magelight.Call(uiView, "mpnSet", batch)
    EndIf
EndFunction

; Один ивент, 12 полей: kind, имя, состояние, код причины, класс цвета,
; причина словами, текст статуса (строка промпта либо отказ владельцу),
; описание, где начинается, выключен игроком (1/0), собственный кулдаун в
; игровых днях (0 = нет; 0.16.0), источник - core / mp (0.18.0: вкладка
; события - это его источник). "" = пустая строка статуса.
String Function EventRecord(String r, String sep)
    String name = MPN_Blocks.StName(r)
    If name == ""
        Return ""
    EndIf
    String kind = MPN_Blocks.StKind(r)
    String st = MPN_Blocks.StState(r)
    String code = MPN_Blocks.StCode(r)
    Return kind + sep + name + sep + st + sep + code + sep + MPN_Blocks.UiClass(st, code) + sep \
        + ReasonLine(kind, name, code) + sep + MPN_Blocks.StText(r) + sep + MPN_Blocks.StDesc(r) + sep \
        + MPN_Blocks.WhereText(MPN_Blocks.StTags(r)) + sep + MPN_Blocks.Flag(MPN_Blocks.IsOff(kind, name)) + sep \
        + MPN_Blocks.CdDays(kind, name) + sep + MPN_Blocks.StSource(r)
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
; (MPN_State.OwnerBondText; "" - владельца нет).
String Function CoreRecord(String sep)
    String loc = "a town, a home or an ordinary interior"
    Int lc = StorageUtil.GetIntValue(None, "MPN_LocClass", 0)
    If lc == 1
        loc = "dungeon"
    ElseIf lc == 2
        loc = "the wild"
    EndIf
    Return MPN_Blocks.Flag(MPN_State.IsOn()) + sep + OwnerName() + sep + MPN_Blocks.Flag(MPN_State.PetplayInstalled()) + sep + loc + sep \
        + StorageUtil.GetIntValue(None, "MPN_OfferCount", 12) + sep + StorageUtil.GetIntValue(None, "MPN_NoRepeat", 0) + sep \
        + StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) + sep + StorageUtil.GetIntValue(None, "MPN_Rule|sense", 1) + sep \
        + (StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0) as Int) + sep \
        + StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) + sep + StorageUtil.StringListCount(None, "MPN_FailedLog") + sep + MPN_Blocks.Generation() + sep \
        + MPN_Blocks.CdGlobal() + sep + MPN_Blocks.MaxRules() + sep + StorageUtil.GetIntValue(None, "MPN_OnePerGroup", 1) + sep \
        + MPN_Blocks.Flag(MPN_State.IsSuspended()) + sep + MPN_State.OwnerBondText()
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
    Actor owner = MPN_State.Owner()
    If owner
        Return owner.GetDisplayName()
    EndIf
    Return "nobody (no pet yet)"
EndFunction

; "What the owner sees" - те же ключи, что читает 0350. 13 полей: показано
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
