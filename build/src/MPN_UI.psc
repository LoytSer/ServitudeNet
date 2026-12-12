Scriptname MPN_UI extends Quest
{Панель ивентов на Magelight UI (0.15.0) - ЯДРО. Пятый скрипт квеста
MPN_Quest; свою сессию (регистрации, клавишу) заводит из MPN_Bridge.

Что делает игрок в панели: видит каждый ивент с состоянием (в скоупе /
скрыт / блокнут - и почему), выключает и включает ивенты, снимает фейл
сцены в текущем месте, меняет общие настройки и смотрит "what the owner
sees" - те списки, что уходят в промпт 0350.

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
  паузу сразу) -> данные уходят следом: сначала то, что уже есть, затем
  пересобранные статусы;
- закрыть: ReleaseUIMode + ShowView(False); Escape и клавиша хоста закрывают
  сами - ловим Magelight_UIModeExited.

ТРАНСПОРТ игра -> страница (0.15.1). НЕ одним json: первый прогон в игре
показал, что одна большая json-строка (~25 КБ, сотни экранированных
кавычек) до страницы не доходит разобранной, а окно открывалось ~8 с.
Теперь - маленькие записи, по несколько штук на вызов Call, без json и без
экранирования: поля разделены символом с кодом 1, записи и строки списков -
символом с кодом 2 (в текстах их не бывает).
  mpnBegin -> mpnCore -> mpnSeen -> mpnRows (записи ивентов) -> mpnEnd
Страница отвечает подтверждением приёма (команда "state") и пишет в лог
хоста (console.warn -> Magelight.log, "[view N console/warn]").

Страница -> игра: window.mpnCmd(json) -> ModEvent Magelight_JS_mpnCmd
(strArg = json, numArg = view). Команды: close, off, set, ai, redraw,
reenable, reenableAll, refresh (любая неизвестная тоже обновляет состояние),
state - подтверждение приёма (только в лог).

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

; ===========================================================================
; Имена
; ===========================================================================

; modId в Magelight = папка Data/Magelight/<modId>/. Без "MothrasPetplay" в
; имени: проверка инварианта ядра (grep по этой строке) должна быть чистой.
String Function ModId() Global
    Return "PetplayAIPanel"
EndFunction

; Имя view - точно как ключ "views" в manifest.json
String Function ViewName() Global
    Return "mpn_panel"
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
    UnregisterForModEvent("Magelight_JS_mpnCmd")
    UnregisterForModEvent("Magelight_UIModeExited")
    UnregisterForModEvent("Magelight_ViewLoadFailed")
    UnregisterForModEvent("Magelight_ViewDomReady")
    UnregisterForModEvent("Magelight_LauncherOpen")
    UnregisterForModEvent("Magelight_JSResult")
    UnregisterForModEvent("Magelight_JSError")
    If !Installed()
        uiView = 0
        Debug.Trace("[Petplay AI] UI: Magelight UI is not installed - the panel stays off, settings in the MCM")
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
        Debug.Trace("[Petplay AI] UI: Magelight " + Magelight.GetVersionString() + " is installed but unusable (needs 1.3.0 and a ready overlay) - settings in the MCM")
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
    If !Magelight.RegisterMod(ModId(), "Mothra's Petplay AI")
        Debug.Trace("[Petplay AI] UI: Magelight refused the mod - " + Magelight.GetLastError(ModId()))
        Return 0
    EndIf
    uiView = Magelight.FindView(ModId(), ViewName())
    If uiView == 0
        Debug.Trace("[Petplay AI] UI: Magelight has no '" + ViewName() + "' view - " + Magelight.GetLastError(ModId()))
        Return 0
    EndIf
    Bool listening = Magelight.RegisterListener(uiView, "mpnCmd")
    Debug.Trace("[Petplay AI] UI: Magelight " + Magelight.GetVersionString() + ", view " + uiView + ", listener " + listening)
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
    If !Magelight.SetLauncherEntry(uiView, "Mothra's Petplay AI", "", False, True)
        Debug.Trace("[Petplay AI] UI: Magelight refused the mod list card - " + Magelight.GetLastError(ModId()))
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
    Debug.Trace("[Petplay AI] UI: hotkey")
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
        Debug.Notification("[Petplay AI] The events panel failed to load - see the Papyrus log.")
        Return
    EndIf
    If uiView == 0
        Setup()
    EndIf
    If uiView == 0
        If !Installed()
            Debug.Notification("[Petplay AI] The events panel needs Magelight UI - your settings stay in the MCM.")
        Else
            Debug.Notification("[Petplay AI] Magelight UI is not ready right now - settings stay in the MCM.")
        EndIf
        Return
    EndIf
    If Magelight.IsUIModeActive()
        If Magelight.GetUIModeView() != uiView
            Debug.Notification("[Petplay AI] Another window holds the screen right now.")
        EndIf
        Return
    EndIf
    uiOpen = True
    Magelight.ShowView(uiView, True)
    If !Magelight.RequestUIMode(uiView, True)
        Debug.Trace("[Petplay AI] UI: UI mode refused - " + Magelight.GetLastError(ModId()))
        Magelight.ShowView(uiView, False)
        uiOpen = False
        Debug.Notification("[Petplay AI] Another window holds the screen right now.")
        Return
    EndIf
    ; Окно уже стоит и держит паузу - данные уходят следом: сначала те, что
    ; есть (мгновенно), затем пересобранные статусы (не старее 10 с тика).
    Float t0 = Utility.GetCurrentRealTime()
    PushState()
    Float t1 = Utility.GetCurrentRealTime()
    MPN_Bridge br = Self as MPN_Bridge
    If MPN_State.IsOn() && br
        br.MPN_RefreshStatus()
        PushState()
    EndIf
    Float t2 = Utility.GetCurrentRealTime()
    Debug.Trace("[Petplay AI] UI: open - first push " + (t1 - t0) + " s, fresh statuses " + (t2 - t1) + " s, rows " + sentRows)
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
    Debug.Trace("[Petplay AI] UI: cmd " + asPayload)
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
    If cmd == "off"
        If kind != "" && name != ""
            MPN_Blocks.SetOff(kind, name, on)
        EndIf
    ElseIf cmd == "set"
        ApplySetting(SkyrimNetApi.GetJsonString(asPayload, "key", ""), SkyrimNetApi.GetJsonFloat(asPayload, "value", 0.0))
    ElseIf cmd == "ai"
        If br
            br.SetAI(on)
        EndIf
    ElseIf cmd == "redraw"
        If MPN_State.IsOn() && br
            br.MPN_Resample()
        EndIf
    ElseIf cmd == "reenable"
        If name != ""
            MPN_Blocks.ReenableFailed(name)
        EndIf
    ElseIf cmd == "reenableAll"
        MPN_Blocks.ClearFailed()
    EndIf
    ; "refresh" и любая другая команда: пересобрать и отдать состояние
    RefreshState()
EndEvent

; Ответ страницы на проверку связи (PingPage): "function/function/complete" -
; вызовы игры доходят, приёмники стоят.
Event OnMlJsResult(String asEventName, String asResult, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    Debug.Trace("[Petplay AI] UI: page answers - " + asResult)
EndEvent

Event OnMlJsError(String asEventName, String asError, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    Debug.Trace("[Petplay AI] UI: page script error - " + asError)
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
    Debug.Trace("[Petplay AI] UI: page failed to load (" + asDetail + ") - the panel stays off this session")
    ClosePanel()
    uiFailed = True
EndEvent

; Страница загрузилась: если панель уже открыта - отдать ей состояние
Event OnMlReady(String asEventName, String asModId, Float afView, Form akSender)
    If uiView == 0 || afView as Int != uiView
        Return
    EndIf
    uiFailed = False
    Debug.Trace("[Petplay AI] UI: page ready")
    PingPage()
    If uiOpen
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
    ElseIf key == "MPN_Initiative"
        If value < 0.0
            value = 0.0
        ElseIf value > 24.0
            value = 24.0
        EndIf
        StorageUtil.SetFloatValue(None, key, value)
    ElseIf key == "MPN_NoDungeonInitiative" || key == "MPN_StoryBoxes" || key == "MPN_Rule|dungeon" || key == "MPN_Rule|sense"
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

; Статусы публикует только AI-режим: вне его PublishSnapshot поднял бы флаги
; MPN_Can* - действия владельца стали бы видны в ванильном режиме.
Function RefreshState()
    MPN_Bridge br = Self as MPN_Bridge
    If MPN_State.IsOn() && br
        br.MPN_RefreshStatus()
    EndIf
    PushState()
EndFunction

; Одна посылка: begin -> core -> seen -> rows (по ROWS_PER_CALL) -> end.
; Записей немного и каждая короткая: ни лимита длины аргумента, ни
; посимвольного экранирования - то, на чём ломался один большой json.
Function PushState()
    If uiView <= 0
        Return
    EndIf
    String sep = StringUtil.AsChar(1)
    String sep2 = StringUtil.AsChar(2)
    Magelight.Call(uiView, "mpnBegin", "")
    Magelight.Call(uiView, "mpnCore", CoreRecord(sep))
    Magelight.Call(uiView, "mpnSeen", SeenRecord(sep, sep2))
    Int n = StorageUtil.StringListCount(None, "MPN_Status")
    Int sent = 0
    Int inCall = 0
    String batch = ""
    Int i = 0
    While i < n
        String rec = EventRecord(StorageUtil.StringListGet(None, "MPN_Status", i), sep)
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

; Один ивент, 10 полей: kind, имя, состояние, код причины, класс цвета,
; причина словами, текст статуса (строка промпта либо отказ владельцу),
; описание, где начинается, выключен игроком (1/0). "" = пустая строка статуса.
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
        + MPN_Blocks.WhereText(MPN_Blocks.StTags(r)) + sep + MPN_Blocks.Flag(MPN_Blocks.IsOff(kind, name))
EndFunction

; Причина словами для карточки. "off" от источника (выключен собственными
; настройками Mothra's Petplay - вес 0), а не нашим тумблером - говорим прямо.
String Function ReasonLine(String kind, String name, String code)
    If code == "off" && !MPN_Blocks.IsOff(kind, name)
        Return "switched off in Mothra's Petplay's own settings"
    EndIf
    Return MPN_Blocks.ReasonText(code)
EndFunction

; Общее, 12 полей: AI-режим, владелец, MP установлен, где мы, бюджет
; выборки, окно повторов, правило данжа, правило смысла, инициатива (ч),
; тихо в данжах, сторибоксы, число записей о фейлах.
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
        + (StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0) as Int) + sep + StorageUtil.GetIntValue(None, "MPN_NoDungeonInitiative", 1) + sep \
        + StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) + sep + StorageUtil.StringListCount(None, "MPN_FailedLog")
EndFunction

String Function OwnerName()
    Actor owner = MPN_State.Owner()
    If owner
        Return owner.GetDisplayName()
    EndIf
    Return "nobody (no pet yet)"
EndFunction

; "What the owner sees" - те же ключи, что читает 0350. 14 полей: показано
; сделок, всего, список сделок, почему нельзя новую сделку, показано сцен,
; всего, список сцен, показано поручений, всего, список поручений, идущее
; поручение, дело двора, строка Lately, сделки на питомце.
String Function SeenRecord(String sep, String sep2)
    Return StorageUtil.GetIntValue(None, "MPN_DealShown", 0) + sep + StorageUtil.GetIntValue(None, "MPN_DealTotal", 0) + sep \
        + ListText("MPN_SampleDeals", sep2) + sep + StorageUtil.GetStringValue(None, "MPN_WhyNoDeal", "") + sep \
        + StorageUtil.GetIntValue(None, "MPN_EventShown", 0) + sep + StorageUtil.GetIntValue(None, "MPN_EventTotal", 0) + sep \
        + ListText("MPN_SampleEvents", sep2) + sep \
        + StorageUtil.GetIntValue(None, "MPN_ErrandShown", 0) + sep + StorageUtil.GetIntValue(None, "MPN_ErrandTotal", 0) + sep \
        + ListText("MPN_SampleErrands", sep2) + sep \
        + StorageUtil.GetStringValue(None, "MPN_ErrandText", "") + sep + StorageUtil.GetStringValue(None, "MPN_CourtText", "") + sep \
        + StorageUtil.GetStringValue(None, "MPN_HistoryText", "") + sep + StorageUtil.GetStringValue(None, "MPN_Deals", "")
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
