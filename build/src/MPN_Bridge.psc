Scriptname MPN_Bridge extends Quest
{Мост между Mothra's Petplay и SkyrimNet (квест MPN_Quest).

В AI-режиме мост:
- отключает случайную активность Petplay (шансы событий и сделок, разговоры о
  весе/возбуждении), запоминая прежние настройки;
- ставит все веса ивентов Petplay на 1 (0.22.2): вес не влияет на выбор
  владельца, но вес 0 в MCM Petplay блокировал бы ивент для него; прежние
  значения не запоминаются;
- получает от патченного Petplay события ModEvent (MPN_DealPhase,
  MPN_PlayerAsk) и передаёт их нейросети (RegisterEvent + DirectNarration);
- каждые 10 секунд публикует снапшот состояния в StorageUtil (ключи MPN_*),
  откуда их читают промпт-подмодули через papyrus_util.

Решения (какая сделка, наказывать ли) принимает LLM через
действия из слоя loyt.servitudenet (см. MPN_Actions). PETPLAY-AI (0.42.0):
висящего нарушения ("has offended you", PENDING OFFENSE, действие Forgive) в
моде больше нет - рудимент времён, когда мод был только интеграцией с
Petplay; правило, которое Petplay рвёт сам, закрывается сразу и владелец
слышит, что оно провалено.

Пауза мода (0.23.0, тумблер "Suspend the mod" на Core панели; SetSuspend
ниже): пока включена, не начинается ни один ивент, владелец не получает
ничего, все законы Petplay стоят на "allowed"; идущее доходит само.

Владелец (0.25.0) - НАШ: актёр алиаса OwnerAlias квеста MPN_Quest
(MPN_State.Owner), пишется только через SetOwner. Пока контент событий у
Mothra's Petplay, наш владелец всегда равен его владельцу: OwnerSync ведёт
нашего за Petplay (перенос старых сейвов, уход или смена через его диалог),
а выбор в панели (экран "Owner": MPN_ArmOwner -> ApplyOwnerChange) ведёт
Petplay за нашим - теми же функциями, что зовут его собственные диалоги.

Ошейник (0.26.0) - выбор игрока в категории Devices панели (SN_Collar): 0 =
"No collar" - ошейника нет вовсе, и ошейник самого Petplay не надевается
(0.28.1); 1..6 = один из ошейников Devious
Devices. Наш выбор запоминает ядро (MPN_CollarChoose) и само же держит
ошейник надетым (0.27.0: SN_CollarWatch - тик алиаса игрока); надевает и
снимает его патч Petplay (pc_Owner.Begin / EndOwnership). Смена выбора при
живых отношениях вооружается из панели и проходит тиком моста (OnUpdate ->
CollarApplyNow), когда панель закрыта.

Без Mothra's Petplay (0.28.0) мод работает на одном ядре: MPReady решает,
работает ли Petplay в этом сеансе, и все его пути (шансы, веса, законы,
каталоги MP, правила, нарушение, двор) стоят за этой проверкой; без него
владелец, ошейник и собственная сцена - наши, и владельцу уходят только они.}

Actor Property PlayerRef Auto

Bool aiActive = False        ; зеркало флага MPN_AI (для быстрой проверки в тиках)
Actor markedOwner = None     ; актер, помеченный как владелец (ключ MPN_IsOwner)
String wordDuePhase = ""     ; отложенный нарратив по сделке (мир не был готов - см. OnMPNDealPhase)
String wordDueDeal = ""
Bool nudgePending = False    ; позыв, вооружённый из MCM (ждёт закрытия меню)
Float nudgeArmedRT = 0.0     ; реальное время вооружения позыва (защита от зависания)
Bool triggerPending = False  ; вызов ивента, вооружённый из панели "Trigger now" (0.16.2; ждёт закрытия панели)
String triggerKind = ""      ; вид вызванного ивента (rule/scene/errand) и его имя
String triggerName = ""
Float triggerArmedRT = 0.0   ; реальное время вооружения вызова (защита от зависания)
Bool triggerPinned = False  ; PETPLAY-AI (0.37.2): этот вызов закрепил ивент вне выборки владельца и ждёт сборки списков, которая поставит его в списки
Float lastStoryThoughtRT = -999.0  ; реальное время последней мысли по сторибоксу (анти-спам)
String lastTrace = ""        ; последняя строка диагностики "owner sees" (пишем только при изменении)
Actor ownerNext = None       ; владелец, выбранный в панели (0.25.0; смена ждёт закрытия панели)
Bool ownerEndPending = False ; конец отношений, выбранный в панели кнопкой "End servitude…" (0.29.0; ждёт закрытия панели)
Bool ownerBusy = False       ; смена владельца идёт (OwnerSync не вмешивается)
Bool ownerCatchUp = False    ; ownerNext - не выбор из панели: Petplay догоняет нашего владельца после загрузки (0.35.0; см. OwnerLoadSync)
String snapParts = ""        ; замер сборки списков по частям (0.35.0; пишется в PublishSnapshot, читается тиком при медленной сборке)
Bool collarPending = False   ; ошейник выбран в панели при живых отношениях (0.26.0; смена ждёт закрытия панели)
Int collarOld = 0            ; прежний выбор ошейника (0 = "No collar"; нужен патчу при возврате к нему)
Int mpReady = -1            ; Mothra's Petplay работает в этом сеансе: 1 да, 0 нет, -1 ещё не спрашивали (0.28.0; см. MPReady)
Actor endWordTo = None      ; кому уйдёт слово о конце отношений (0.30.0; доставит тик после сборки)
Float endWordRT = 0.0       ; реальное время его вооружения (защита от зависания)
Actor startWordTo = None    ; кому уйдёт слово о старте отношений (0.30.0)
Bool startWordCollar = False ; старт: ошейник выбран - в слове есть фраза про ошейник
Float startWordRT = 0.0     ; реальное время его вооружения (защита от зависания)
; PETPLAY-AI (0.36.0): списки устали - действие владельца (MPN_Actions.NoteActivity -> ListsTouched) или команда панели меняли то, что списки показывают. Открытая панель получает пересборку не очередным тиком (10 с), а сразу (тику об этом говорят MPN_UI.WantsList / ListsReady); сборка флаг снимает
Bool listsDirty = False
; PETPLAY-AI (0.36.0): каталоги источников посчитаны при открытой панели, и мир с тех пор стоял - лёгкая сборка (PublishSnapshot с light) берёт их готовыми, не спрашивая Petplay и Devious Devices заново. Снимается действием владельца (ListsTouched), командой панели (CatalogsStale), закрытием панели и загрузкой
Bool catValid = False
String[] catRuleCore = None     ; собственные правила ядра (SN_Rules.Catalog)
String[] catRuleMP = None       ; сделки Petplay без правил ядра
String[] catSceneMP = None      ; сцены Petplay
String[] catErrandMP = None     ; поручения Petplay
String[] catTrickMP = None      ; трюки Petplay
; PETPLAY-AI (0.37.0): реальное время, когда мосту нужно проснуться раньше обычного - игрок предупреждён о нарушении правила ядра, и через SN_Rules.WarnDelay секунд нарушение уходит владельцу, если питомец не исправился (см. NextTick). 0 - ничего не ждёт; не переживает загрузку
Float violWake = 0.0

; ===========================================================================
; Инициализация
; ===========================================================================

Event OnInit()
    RegisterBridgeEvents()
    OwnerLoadSync()           ; 0.35.0: как при загрузке - наш владелец не теряется, когда Petplay только появился
    If MPN_State.IsOn() && CanEnable(False)
        ActivateAIMode(True)
    EndIf
EndEvent

; PETPLAY-AI (0.40.0): включить AI-режим по умолчанию - только если ключ ещё
; ни разу не писался (HasIntValue) и SkyrimNet совместим. Зовёт OnGameLoaded
; при каждой загрузке игры. Тихо, как повторное включение при загрузке: событие
; SkyrimNet и строка на экране во время загрузки всё равно не видны, а промпты
; читают ключ напрямую. True - включили сейчас.
Bool Function AIModeByDefault()
    If StorageUtil.HasIntValue(None, MPN_State.KeyAI())
        Return False        ; ключ есть: 1 - включён, 0 - игрок выключил сам
    EndIf
    If !CanEnable(False)
        Return False
    EndIf
    ActivateAIMode(True)
    Debug.Trace("[ServitudeNet] AI mode switched on by default (never set in this save)")
    Return True
EndFunction

; Вызывается из MPN_PlayerAlias и из MCM (пульс при каждой загрузке игры).
Function OnGameLoaded()
    ; 0.28.0: работает ли Mothra's Petplay, спрашиваем заново - его могли
    ; убрать из load order или добавить после прошлого сеанса. 0.28.2: сброс -
    ; ДО RegisterBridgeEvents: тот первым спрашивает MPReady, а оба значения
    ; (переменная и ключ) приезжают из сейва - с ответом прошлого сеанса
    mpReady = -1
    StorageUtil.UnSetIntValue(None, MPN_State.KeyPatch())     ; 0.28.1: на месте ли наши файлы для Petplay - спросим заново
    RegisterBridgeEvents()
    ; 0.25.0: выбор владельца, вооружённый из панели или начатый (сейв могли
    ; сделать в секунды, пока Begin ждёт мир), не переживает загрузку. Сброс -
    ; до синхронизации: флаг из сейва заблокировал бы её
    ownerNext = None
    ownerCatchUp = False      ; 0.35.0: догонять или выбирать - решит синхронизация ниже, по сейву
    ownerBusy = False
    ownerEndPending = False
    ; 0.30.0: слова владельцу о старте / конце отношений не переживают загрузку
    endWordTo = None
    startWordTo = None
    ; 0.26.0: смена ошейника, вооружённая из панели, не переживает загрузку;
    ; метка "ошейника нет с такого-то времени" (SN_Collar.Watch) - тоже:
    ; реальное время идёт с запуска игры, в сейве оно с прошлой сессии
    collarPending = False
    StorageUtil.UnSetFloatValue(None, SN_Collar.KeyMissing())
    ; PETPLAY-AI (0.37.0): предупреждение игроку о нарушении, отсрочка правила-задачи и пауза между сообщениями
    ; владельцу - на реальном времени, а оно с прошлой сессии (как метка ошейника выше): ждавшее нарушение
    ; мост не будит, отсрочки у поставленного раньше правила нет, ближайшее нарушение скажется без паузы
    violWake = 0.0
    SN_Rules.Loaded()
    Int vl = StorageUtil.StringListCount(None, "MPN_ViolNames")
    While vl > 0
        vl -= 1
        StorageUtil.UnsetFloatValue(None, "MPN_ViolAt|" + StorageUtil.StringListGet(None, "MPN_ViolNames", vl))
    EndWhile
    ; 0.25.0: наш владелец - тот, с кем мод уже начал (в сейве, сохранённом до
    ; 0.25.0, его знал только Petplay); дальнейшие перемены ловит каждый тик.
    ; 0.35.0: сводит владельцев тоже при загрузке, но нашего не стирает, когда
    ; Petplay только появился в load order (плагин догоняет - OwnerLoadSync)
    OwnerLoadSync()
    ; SkyUI держит список вкладок MCM в сейве, а штатный триггер пересборки
    ; (SKI_PlayerLoadGameAlias -> OnGameReload -> CheckVersion) у квеста нет.
    ; Все три скрипта сидят на одном квесте - пересобираем вкладки сами,
    ; при каждой загрузке, без зависимости от механики версий SkyUI.
    MPN_MCM mcm = self as MPN_MCM
    If mcm
        mcm.MPN_EnsurePages()
    EndIf
    ; PETPLAY-AI (0.40.0): AI-режим ВКЛЮЧЁН по умолчанию (слово пользователя
    ; 24.12.2026; тумблер ушёл с панели, остался в MCM). Ключ режима ещё ни разу
    ; не писался - первая установка или сейв с версий, где режим молчал
    ; выключенным, пока его не включили, - включаем. Явный ноль (игрок выключил
    ; в MCM) остаётся выключенным; читатели ключа не меняются - без совместимого
    ; SkyrimNet ничего не включается
    Bool defaulted = AIModeByDefault()
    If MPN_State.IsOn() && !defaulted
        ActivateAIMode(True)      ; повторно: свойства квестов живут в сейве,
                                  ; но MCM мог их переписать
    EndIf
    ; PETPLAY-AI (0.15.2): признак "сборка статусов идёт" не переживает
    ; загрузку - сейв мог быть сделан посреди сборки (см. MPN_Blocks.Begin)
    MPN_Blocks.Commit("")
    ; PETPLAY-AI (0.20.0): журнал нарушений правил - с нуля: метки реального
    ; времени не переживают перезапуск игры (см. CheckRuleViolations)
    ClearViolationLedger()
    ; PETPLAY-AI (0.37.1): список «нарушается» - тоже с нуля. Он лежит в сейве, а сейв мог
    ; быть сделан посреди прохода мода: движок доигрывает сохранённый стек один раз, и тот
    ; после сборки звал CheckRuleViolations со СТАРЫМ списком - владелец получал строку о
    ; нарушении через секунду после загрузки, раньше предупреждения игроку и без «как»
    ; (прогон пользователя 21.12: две загрузки - две таких строки). Отметку поставит заново
    ; обычный порядок: сначала строка игроку, через 5 секунд - владельцу
    MPN_Blocks.RulesViolatedBegin()
    ; PETPLAY-AI (0.18.0): флаги видимости действий - с нуля до первой сборки.
    ; В сейве прошлой версии список статусов ещё старого формата (вид - буква
    ; источника), и маршрутизатор не нашёл бы в нём имени. Вернёт их первый
    ; тик моста. Флаги отдельных действий сцены ядра и двора ушли вместе с
    ; действиями - их ключи снимаем.
    PublishKindFlags(0, 0, 0)         ; PETPLAY-AI (0.18.1): глобальная форма и зеркало на владельце
    StorageUtil.UnSetIntValue(None, "MPN_CanOwnScene")
    StorageUtil.UnSetIntValue(None, "MPN_CourtOpen")
    MPN_MarkGuards()              ; стражи рядом при загрузке - сразу с меткой
    MPN_StuckEventWatch()         ; PETPLAY-AI (0.11.0): сейв со «висящим» событием лечим при загрузке
    ; PETPLAY-AI (0.16.2): вызов, вооружённый из панели, не переживает загрузку -
    ; сейв мог быть сделан в секунду между "Trigger now" и доставкой
    triggerPending = False
    triggerPinned = False
    ; PETPLAY-AI (0.36.0): каталоги и "списки устали" не переживают загрузку -
    ; мир шёл, пока игры не было; первая сборка считает всё заново
    listsDirty = False
    catValid = False
    ; PETPLAY-AI (0.36.2): пустые массивы, а не None - на присваивании None
    ; массиву движок пишет "Cannot cast from None to String[]" (одна строка
    ; на каждой загрузке, лог пользователя 2026-12-20). Каталоги всё равно
    ; перевыпрашиваются: catValid снят
    catRuleCore = Utility.CreateStringArray(0)
    catRuleMP = Utility.CreateStringArray(0)
    catSceneMP = Utility.CreateStringArray(0)
    catErrandMP = Utility.CreateStringArray(0)
    catTrickMP = Utility.CreateStringArray(0)
    MPN_State.ForgetForms()       ; формы чужих файлов ищутся заново: load order мог измениться
    ; PETPLAY-AI (0.13.0): будильник нашей ночной сцены не переживает
    ; сейв/лоад - перевзводим (ядро -> ядро, см. MPN_Scenes.OnLoadRearm)
    MPN_Scenes sc = Self as MPN_Scenes
    If sc
        sc.OnLoadRearm()
    EndIf
    ; PETPLAY-AI (0.15.0): панель Magelight - регистрации, слушатель страницы
    ; и клавиша не переживают загрузку (ядро -> ядро, MPN_UI.SetupSession)
    MPN_UI ui = Self as MPN_UI
    If ui
        ui.SetupSession()
    EndIf
EndFunction

; Пометить стражу рядом (StorageUtil "MPN_IsGuard" на актера): так 0355
; находит стражей в промпте. УРОК 0.9.3: фактии "GuardFaction" в игре НЕТ -
; ванильные стражи сидят в per-hold факциях (GuardFactionWhiterun и т.п.),
; гейт is_in_faction(actorUUID, "GuardFaction") молча проваливался всегда,
; досье законов не доходило ни до одного стражника. Детект теперь тот же,
; что у самого Petplay (pc_DealsQuest.GuardWitness): флаг IsGuard() на базе
; актора. Пометка пишется в cosave StorageUtil и переживает сейвы; страж не
; перестаёт быть стражем, так что повторные проходы ничего не портят.
; Тик моста (10 с) обновляет метки в радиусе 3000 - если стража подгрузили и
; заговорили с ним в первые секунды, его первый промпт может выйти без
; досье, следующий уже с ним.
Function MPN_MarkGuards()
    Actor[] near = MiscUtil.ScanCellNPCs(PlayerRef, 3000.0, None, True)
    Int i = 0
    While i < near.Length
        If near[i] && near[i].IsGuard()
            StorageUtil.SetIntValue(near[i], "MPN_IsGuard", 1)
        EndIf
        i += 1
    EndWhile
EndFunction

; Записать нашего владельца в алиас квеста (None - владельца нет). Метка
; MPN_IsOwner и зеркала переедут на нового владельца тиком моста
; (PublishSnapshot). ЯДРО: только наш алиас, без Petplay.
; PETPLAY-AI (0.33.0): вместе с владельцем решается судьба bond - числа ядра
; (MPN_State.Bond): новый владелец (не тот, что был) - 10; владелец ушёл -
; число забывается. Тот же владелец - число не трогается.
Function SetOwner(Actor who)
    ReferenceAlias a = MPN_State.OwnerAlias()
    If !a
        Return
    EndIf
    Actor before = a.GetActorReference()
    If who
        If who != before
            MPN_State.BondSet(10)
        EndIf
        a.ForceRefTo(who)
    Else
        a.Clear()
        MPN_State.BondForget()
    EndIf
EndFunction

; Наш владелец = владелец Mothra's Petplay, пока Petplay установлен: смена с
; любой стороны (наша панель; диалог Petplay - уход или просьба к другому)
; подводит вторую. Отсюда же перенос старых сейвов: до 0.25.0 наш алиас не
; существовал, владелец был только у Petplay. Пока смена идёт из панели
; (ownerNext / ownerBusy, ApplyOwnerChange), не вмешиваемся: Begin ждёт по
; секунде, и всё это время у Petplay владельца нет.
Function OwnerSync()
    ReferenceAlias a = MPN_State.OwnerAlias()
    If !a || ownerNext || ownerBusy || ownerEndPending
        Return
    EndIf
    If !MPReady()           ; 0.28.0: без работающего Petplay подводить не к чему
        Return
    EndIf
    Actor theirs = MPN_State.MPOwner()
    If a.GetActorReference() != theirs
        SetOwner(theirs)
    EndIf
EndFunction

; PETPLAY-AI (0.35.0): при загрузке - чей владелец прав, если владельцы
; разошлись. Решение пользователя: плагин, поставленный посреди прохождения,
; должен заработать сам - отношения, начатые без него, он подхватывает.
; Petplay работает, у нас владелец есть, у него нет - нашего не стираем (до
; 0.35.0 OwnerSync делал это при загрузке: сейв без плагина + плагин в load
; order = владелец «никто», а с ним терялись и вызовы из панели), а просим
; Petplay начать с ним - тем же путём, что выбор в панели (ApplyOwnerChange с
; ownerCatchUp: без слова владельцу о старте и без снятия наших правил).
; У Petplay владелец есть - наш следует за ним, как всегда; оба пусты - ничего.
; Зовется только при загрузке (OnInit, OnGameLoaded): в игре OwnerSync, как
; прежде, ведёт нашего за Petplay. Уход через собственный диалог Petplay здесь
; не разбирается (решение пользователя, 2026-12-20): уходим через наш интерфейс
Function OwnerLoadSync()
    ReferenceAlias a = MPN_State.OwnerAlias()
    If !a || !MPReady()
        Return
    EndIf
    Actor ours = a.GetActorReference()
    Actor theirs = MPN_State.MPOwner()
    If theirs
        If ours != theirs
            SetOwner(theirs)
        EndIf
    ElseIf ours
        ownerCatchUp = True
        ownerNext = ours
        RegisterForSingleUpdate(1.0)
    EndIf
EndFunction

; Mothra's Petplay действительно работает в этом сеансе (0.28.0): его файл
; есть (MPN_State.PetplayInstalled - молча) и его квесты находятся. Вопрос
; квестов задаётся один раз за сеанс: PetplayInstalled отвечает "да" и на
; esp, который лежит в Data, но выключен в load order, а GetFormFromFile по
; нему пишет ошибку в лог - здесь она будет одной строкой на загрузку,
; а не на каждом тике. Кэш живёт в сейве, поэтому OnGameLoaded его сбрасывает.
; По этой проверке идут все пути моста, где прежде стоял PetplayInstalled;
; флаг MPN_Petplay (промпты, условия действий) пишется отсюда же.
; PETPLAY-AI (0.28.1): резолверы MPN_State (Deals, Em) отвечают None и тогда,
; когда Petplay стоит без наших файлов для него (семь патчей - опция
; установщика "Mothra's Petplay integration"; см. MPN_State.PatchOk): наши
; функции на квестах Petplay отсутствуют, и без этой проверки мост звал бы
; несуществующие MPN_DealCatalog и прочие - по ошибке движка на каждом тике.
; Такой сеанс для мода - как без Petplay; в логе одна строка моста (ниже).
; 0.28.2: спрашивает MPN_State.PatchOk - записью патча в StorageUtil, не
; возвращаемым значением (см. там).
Bool Function MPReady()
    If mpReady < 0
        Bool ok = MPN_State.Deals() != None && MPN_State.Em() != None
        If MPN_State.PatchMissing()
            Debug.Trace("[ServitudeNet] Mothra's Petplay is active, but without ServitudeNet's files for it - install ServitudeNet again with the option Mothra's Petplay integration. Until then the mod works as without Mothra's Petplay.")
        EndIf
        mpReady = ok as Int
        Debug.Trace("[ServitudeNet] Mothra's Petplay ready: " + (ok as Int))
    EndIf
    Return mpReady == 1
EndFunction

; Флаг "Mothra's Petplay работает" для слоя SkyrimNet (0.28.0): на None -
; для промптов (papyrus_util "none") и зеркалом на владельца - для условий
; действий (currentActor), как MPN_CanScene. Без Petplay промпты остаются
; без правил, законов, связи и двора, а действия Petplay владельцу не
; предлагаются.
Function PublishPetplayFlag()
    Int v = 0
    If MPReady()
        v = 1
    EndIf
    StorageUtil.SetIntValue(None, MPN_State.KeyPetplay(), v)
    Actor ow = MPN_State.Owner()
    If !ow
        ow = markedOwner
    EndIf
    If ow
        StorageUtil.SetIntValue(ow, MPN_State.KeyPetplay(), v)
    EndIf
EndFunction

; Выбор ошейника в панели (категория Devices, 0.26.0): 0 = "No collar",
; 1..6 = наш список (SN_Collar). Запоминается всегда - наденет патч
; pc_Owner.Begin при старте отношений. При живых отношениях смена
; вооружается и проходит тиком моста (OnUpdate -> CollarApplyNow), когда
; панель закрыта: в открытой панели Devious Devices показал бы меню устройства.
; collarOld - что надето сейчас (прежний выбор): пока одна смена ждёт,
; вторая его не переписывает - надет ещё прежний.
; ЯДРО: без типов Petplay (отношения живы - по нашему владельцу, MPN_State.Owner).
Bool Function MPN_CollarChoose(Int idx)
    If idx < 0 || idx > 6 || idx == SN_Collar.Choice()
        Return False
    EndIf
    If !collarPending
        collarOld = SN_Collar.Choice()
    EndIf
    StorageUtil.SetIntValue(None, MPN_State.KeyCollar(), idx)
    Debug.Trace("[ServitudeNet] collar: choice " + idx)
    ; 0.27.0: отношения живы - по нашему алиасу, а не вопросом к Petplay;
    ; алиас заранее подводим к Petplay (уход или смена через его диалог)
    OwnerSync()
    If MPN_State.Owner()
        collarPending = True
        RegisterForSingleUpdate(1.0)     ; тик моста может не стоять (AI-режим выкл) или быть в 10 с
    EndIf
    Return True
EndFunction

; ===========================================================================
; --- MP PLUGIN SECTION (инвариант 0.13.0): страховки, канал ModEvent,
; подавление шансов и обработчики ниже - код ИНТЕГРАЦИИ Mothra's Petplay
; (плюс PublishLaws и court-блок в PublishSnapshot). При выделении MP в
; отдельный плагин этот кластер переезжает туда целиком; полная карта
; "ядро / плагин / отложено" - docs/PATCH_NOTES.md, 0.13.0. До этого блока -
; ядро (пульс загрузки, метки ролей).
; ===========================================================================

; PETPLAY-AI (0.11.0): страховка "мёртвый слот / живой менеджер". Слоты
; Мотры (ppc_eventSlot) в execute() при "не то место/время" молча зовут
; eventDone - eventRunning менеджера повисает навсегда и блокирует все
; сцены (кейс 12/08: Walkies, запущенная в таверне; сейв остался с висящим
; событием). Лечение: флаг MPN_EventAbort (награды нет - гейт 0.9.4,
; событие не состоялось) + resetEventState + тихое событие в ленту,
; чтобы LLM не ждал прогулки, которой нет.
Function MPN_StuckEventWatch()
    If !MPReady()          ; 0.28.0: без Mothra's Petplay страховать нечего
        Return
    EndIf
    pp_eventManager em = MPN_State.Em()
    If !em || !em.eventRunning
        Return
    EndIf
    String nm = StorageUtil.GetStringValue(None, "pc_eventName", "")
    If nm == "" || !MPN_Events.SlotDead(em, nm)
        Return
    EndIf
    StorageUtil.SetIntValue(None, "MPN_EventAbort", 1)
    em.resetEventState(True)
    SkyrimNetApi.RegisterPersistentEvent("The '" + nm + "' scene quietly fell through - it never truly began.", PlayerRef, None)
EndFunction

; ===========================================================================
; PETPLAY-AI (0.13.0): В3'-мини-сцена "ночь на витрине" переехала из моста
; в ядро (scripts/MPN_Scenes.psc, сцена "A night on display" - с 0.40.0
; "A time on display") и стала
; полноценным ивентом: попадает в скоуп через каталог (SceneCatalog),
; стартует
; вместе со всеми сценами действием ServitudeNetScene через маршрутизатор
; моста (0.18.0; до него - действием ядра OwnerStartScene); авто-спас
; инн-сцены MP УДАЛЁН (решение
; пользователя): при смерти сцены MP владелец получает только честный
; foundered-отчёт. Будильник ночи - MPN_Scenes.OnLoadRearm.
; ===========================================================================

Function RegisterBridgeEvents()
    UnregisterForModEvent("MPN_DealPhase")
    UnregisterForModEvent("MPN_PlayerAsk")
    UnregisterForModEvent("MPN_Errand")
    UnregisterForModEvent("MPN_Court")
    UnregisterForModEvent("MPN_Bowl")
    UnregisterForModEvent("MPN_Story")
    UnregisterForModEvent("MPN_SceneLine")
    If !MPReady()          ; 0.28.0: без Mothra's Petplay события шлют некому
        Return
    EndIf
    RegisterForModEvent("MPN_DealPhase", "OnMPNDealPhase")
    RegisterForModEvent("MPN_PlayerAsk", "OnMPNPlayerAsk")
    RegisterForModEvent("MPN_Errand", "OnMPNErrand")
    RegisterForModEvent("MPN_Court", "OnMPNCourt")
    RegisterForModEvent("MPN_Bowl", "OnMPNBowl")
    RegisterForModEvent("MPN_Story", "OnMPNStory")
    RegisterForModEvent("MPN_SceneLine", "OnMPNSceneLine")
EndFunction

; ===========================================================================
; Включение / выключение AI-режима (из MCM)
; ===========================================================================

; Можно ли включить AI-режим. Тихий режим (для OnInit) не пишет уведомления.
; PETPLAY-AI (0.28.0): Mothra's Petplay больше не условие - без него мод
; работает на одном ядре (владелец, ошейник, собственная сцена).
Bool Function CanEnable(Bool verbose)
    If !MPN_Compat.IsSkyrimNetCompatible()
        If verbose
            Debug.Notification("[ServitudeNet] SkyrimNet " + MPN_Compat.MinimumVersion() + "+ is required.")
        EndIf
        Return False
    EndIf
    Return True
EndFunction

; Включить/выключить. Возвращает фактическое состояние.
Bool Function SetAI(Bool on)
    If on
        If !CanEnable(True)
            Return False
        EndIf
        ActivateAIMode(False)
    Else
        DeactivateAIMode()
    EndIf
    Return aiActive
EndFunction

; Применить AI-режим: сохранить и обнулить случайные шансы Petplay, все веса
; его ивентов поставить на 1.
; SaveChances сама не затирает уже сохранённые значения (флаг MPN_ChancesSaved).
; PETPLAY-AI (0.28.0): блок Petplay - только когда он действительно работает
; (MPReady); без него AI-режим включается на одном ядре.
Function ActivateAIMode(Bool reassert)
    OwnerSync()      ; 0.25.0: метки и пауза уходят владельцу, с которым мод начал
    ; PETPLAY-AI (0.33.0): bond - число ядра. Сейв прежних сборок: под ключом
    ; MPN_Bond лежало зеркало bond Petplay - оно и остаётся числом (без владельца
    ; забывается). Зеркала ранга и тона Petplay больше не пишутся - старые ключи
    ; снять, иначе они живут в сейве мёртвым грузом (их никто не читает)
    Bool bondWasOurs = MPN_State.HasBond()
    MPN_State.BondAdopt(MPN_State.Owner() != None)
    If !bondWasOurs
        StorageUtil.UnSetIntValue(None, "MPN_Rank")
        StorageUtil.UnSetStringValue(None, "MPN_RankName")
        StorageUtil.UnSetIntValue(None, "MPN_Tone")
        StorageUtil.UnSetStringValue(None, "MPN_ToneName")
    EndIf
    ; PETPLAY-AI (0.42.0): висящего нарушения больше нет. Два ключа, которые
    ; писали сборки до 0.42.0 (их читали промпт владельца и шлюзы инициативы),
    ; снять - иначе они живут в сейве мёртвым грузом. Здесь: выполняется при
    ; каждом включении AI-режима и при каждой загрузке с ним
    StorageUtil.UnSetIntValue(None, "MPN_OffensePending")
    StorageUtil.UnSetStringValue(None, "MPN_LastOffense")
    Bool mp = MPReady()
    pc_DealsQuest d = MPN_State.Deals()
    pp_eventManager em = MPN_State.Em()
    If mp && d && em
        SaveChances(d, em)
        ; PETPLAY-AI (0.24.2): лимит правил - только наш (MPN_MaxRules), со
        ; значениями MP он не связан. Слайдер MP "Deals at the same time" в
        ; AI-режиме стоит на максимуме (10): решает ядро, MP не режет раньше.
        ; Прежнее значение слайдера сохранено строкой выше (MPN_CH_maxActive) и
        ; вернётся при выключении AI-режима (RestoreChances)
        d.MaxActive = 10
        ; PETPLAY-AI (0.22.2): веса ивентов MP - все на 1 (вес 0 в его MCM
        ; блокировал бы ивент для владельца); прежние значения не запоминаются
        MPWeightsToOne(d, em, MPN_State.PQ())
        ; события Pet Project: все случайные входы в ноль
        em.breakfastChance = 0
        em.wakeUpChance = 0
        em.cityEnterChance = 0
        em.homeEnterChance = 0
        em.otherLocationChance = 0
        em.pollChance = 0
        ; сделки: случайные офферы в ноль, разговоры о весе/возбуждении выключить
        d.ChanceHome = 0
        d.ChanceCity = 0
        d.ChanceOther = 0
        d.ChancePoll = 0
        d.WeightTalks = False
        d.ArousalTalks = False
        ; PETPLAY-AI (0.42.2): ещё шесть настроек MCM MP, которые мешали нашим ивентам и
        ; не были покрыты ни панелью, ни этой правкой (аудит 2026-12-26, решение
        ; пользователя): Allow adultery, лимиты возбуждения, пауза самого MP, Default
        ; Pet Gear, potty breaks, утренний разговор с похмелья. Логика - в
        ; pc_DealsQuest.MPN_Fix*: прежние значения запоминаются один раз, ставятся
        ; наши - при каждом включении, возвращаются при выключении (ниже)
        d.MPN_FixSave(em)
        d.MPN_FixApply(em)
    EndIf
    ; PETPLAY-AI (0.23.0): сейв сохранён на паузе - законы снова на "allowed"
    ; (копия прежних не затирается) и зеркало паузы - на владельца
    ; 0.32.0: законы ведёт ApplyLaws - "allowed" и при паузе, и при выключенных
    ; законах и регистрации
    MirrorSuspend(MPN_State.Owner())
    ApplyLaws()
    StorageUtil.SetIntValue(None, MPN_State.KeyAI(), 1)
    PublishPetplayFlag()      ; 0.28.0: промпты и условия действий знают, есть ли Petplay
    ; 0.31.0: какие правила стоят на питомце, тик запомнит заново - что ушло,
    ; пока AI-режим был выключен (или шла загрузка), собственного кулдауна не получает
    StorageUtil.StringListClear(None, MPN_Blocks.KeyRulesSeen())
    aiActive = True
    RegisterForSingleUpdate(2.0)
    If !reassert
        MPN_Events.SendAIEvent(True, MPN_State.Owner(), PlayerRef)
        Debug.Notification("[ServitudeNet] The owner's decisions are now the AI's.")
    EndIf
EndFunction

; Вернуть настройки Petplay и выключить AI-режим.
Function DeactivateAIMode()
    ; PETPLAY-AI (0.23.0): выключение AI-режима снимает паузу мода - законы MP
    ; возвращаются, ванильный Petplay играет по своему MCM
    If MPN_State.IsSuspended()
        SetSuspend(False, True)
    EndIf
    ; PETPLAY-AI (0.32.0): выключенные законы и регистрация действуют только в
    ; AI-режиме - вне его законы Petplay свои (копия значений, если она была, возвращается)
    MPN_State.MPLawsRestore()
    pc_DealsQuest d = MPN_State.Deals()
    pp_eventManager em = MPN_State.Em()
    If d && em
        RestoreChances(d, em)
        d.MPN_FixRestore(em)     ; 0.42.2: значения игрока, которые держала правка AI-режима, - назад
    EndIf
    StorageUtil.SetIntValue(None, MPN_State.KeyAI(), 0)
    aiActive = False
    ; PETPLAY-AI (0.34.0): собственные правила ядра снимаются - вне AI-режима
    ; некому освободить питомца их словом (молча; в открытом меню снимет тик алиаса)
    SN_Rules.Release()
    UnregisterForUpdate()
    ; PETPLAY-AI (0.14.0): тик остановлен - закрываем виды, чтобы действия
    ; слоя не оставались доступными по старым флагам
    PublishKindFlags(0, 0, 0)
    ; PETPLAY-AI (0.16.0): флаг сцены - тоже закрыть: вне AI-режима блоки ядра
    ; не действуют, не оставляем после себя "сцена идёт" (она могла кончиться,
    ; пока режим был выключен - крючки работают только в AI-режиме)
    MPN_Blocks.SceneEnded(False)
    ; PETPLAY-AI (0.16.2): вызов из панели вооружается только в AI-режиме -
    ; не оставляем его на случай повторного включения
    triggerPending = False
    triggerPinned = False
    StorageUtil.UnSetStringValue(None, "MPN_TriggerPin")     ; 0.37.2: закрепление «Trigger now» - тоже
    ; 0.30.0: слова владельцу о старте / конце отношений идут только в AI-режиме
    endWordTo = None
    startWordTo = None
    ; PETPLAY-AI (0.20.0): журнал нарушений правил не оставляем - вне AI-режима
    ; нарушения решает сам Petplay, счётчики сообщений владельцу не нужны
    ClearViolationLedger()
    MPN_Events.SendAIEvent(False, MPN_State.Owner(), PlayerRef)
    ; PETPLAY-AI (0.28.0): без Mothra's Petplay возвращать некому - его и нет
    If MPReady()
        Debug.Notification("[ServitudeNet] Mothra's Petplay runs its own scripts again.")
    Else
        Debug.Notification("[ServitudeNet] AI mode is off.")
    EndIf
EndFunction

; --- сохранение/восстановление ванильных настроек ---

Function SaveChances(pc_DealsQuest d, pp_eventManager em)
    If StorageUtil.GetIntValue(None, MPN_State.KeySavedChances(), 0) == 1
        Return                      ; уже сохранены - не затирать нулями
    EndIf
    StorageUtil.SetIntValue(None, "MPN_CH_breakfast", em.breakfastChance)
    StorageUtil.SetIntValue(None, "MPN_CH_wakeUp", em.wakeUpChance)
    StorageUtil.SetIntValue(None, "MPN_CH_cityEnter", em.cityEnterChance)
    StorageUtil.SetIntValue(None, "MPN_CH_homeEnter", em.homeEnterChance)
    StorageUtil.SetIntValue(None, "MPN_CH_otherLocation", em.otherLocationChance)
    StorageUtil.SetIntValue(None, "MPN_CH_poll", em.pollChance)
    StorageUtil.SetIntValue(None, "MPN_CH_dealHome", d.ChanceHome)
    StorageUtil.SetIntValue(None, "MPN_CH_dealCity", d.ChanceCity)
    StorageUtil.SetIntValue(None, "MPN_CH_dealOther", d.ChanceOther)
    StorageUtil.SetIntValue(None, "MPN_CH_dealPoll", d.ChancePoll)
    StorageUtil.SetIntValue(None, "MPN_CH_weightTalks", d.WeightTalks as Int)
    StorageUtil.SetIntValue(None, "MPN_CH_arousalTalks", d.ArousalTalks as Int)
    ; PETPLAY-AI (0.19.0): лимит правил переехал в ядро (MPN_MaxRules).
    ; Слайдер MP "Deals at the same time" - ванильная настройка: сохраняем
    ; вместе с прочими, вернётся при выключении AI-режима
    If !StorageUtil.HasIntValue(None, "MPN_CH_maxActive")
        StorageUtil.SetIntValue(None, "MPN_CH_maxActive", d.MaxActive)
    EndIf
    StorageUtil.SetIntValue(None, MPN_State.KeySavedChances(), 1)
EndFunction

Function RestoreChances(pc_DealsQuest d, pp_eventManager em)
    If StorageUtil.GetIntValue(None, MPN_State.KeySavedChances(), 0) != 1
        Return
    EndIf
    em.breakfastChance = StorageUtil.GetIntValue(None, "MPN_CH_breakfast", 25)
    em.wakeUpChance = StorageUtil.GetIntValue(None, "MPN_CH_wakeUp", 25)
    em.cityEnterChance = StorageUtil.GetIntValue(None, "MPN_CH_cityEnter", 30)
    em.homeEnterChance = StorageUtil.GetIntValue(None, "MPN_CH_homeEnter", 30)
    em.otherLocationChance = StorageUtil.GetIntValue(None, "MPN_CH_otherLocation", 20)
    em.pollChance = StorageUtil.GetIntValue(None, "MPN_CH_poll", 15)
    d.ChanceHome = StorageUtil.GetIntValue(None, "MPN_CH_dealHome", 30)
    d.ChanceCity = StorageUtil.GetIntValue(None, "MPN_CH_dealCity", 40)
    d.ChanceOther = StorageUtil.GetIntValue(None, "MPN_CH_dealOther", 25)
    d.ChancePoll = StorageUtil.GetIntValue(None, "MPN_CH_dealPoll", 10)
    d.WeightTalks = StorageUtil.GetIntValue(None, "MPN_CH_weightTalks", 1) == 1
    d.ArousalTalks = StorageUtil.GetIntValue(None, "MPN_CH_arousalTalks", 1) == 1
    ; PETPLAY-AI (0.19.0): лимит MP - каким был до AI-режима (пока режим
    ; включён, мост держит его на 10 - 0.24.2). Сохранён не на всяком
    ; сейве: на тех, где AI-режим включили до 0.19.0, - только если успели
    If StorageUtil.HasIntValue(None, "MPN_CH_maxActive")
        d.MaxActive = StorageUtil.GetIntValue(None, "MPN_CH_maxActive", d.MaxActive)
    EndIf
    StorageUtil.UnSetIntValue(None, MPN_State.KeySavedChances())
EndFunction

; PETPLAY-AI (0.22.2): веса ивентов MP - все на 1. Вес не влияет на то, что
; выбирает наш владелец (нашу выборку он не интересует), но вес 0 в MCM MP
; блокирует ивент для владельца: правило - MPN_DealBlockReason / DealUsable,
; сцена - MPN_CanStartAI, поручение - MPN_ErrandBlockReason. По умолчанию MP
; держит 11 правил с весом 0 (кляп, повязка на глаза и т.п.). Зовётся из
; ActivateAIMode - при включении AI-режима, при каждой загрузке сейва с
; включённым режимом и по кнопке «Fix other MP settings» (низ страницы Settings
; вкладки Petplay и строка MCM; тот же путь; 0.38.0). Без
; запоминания прежних значений и без слежки в тике (решение пользователя
; 2026-12-17): игрок ставит наш мод не ради ванильного MP, в ридми будет
; сказано, что мод перезаписывает MCM MP; поменял там что-то - нажми Fix other
; MP settings.
; Трюки - те же сделки (ids 28/29), уходят вместе с правилами. Solicitation
; (WSolicit) не наш: поручение удалено в 0.19.1.
Function MPWeightsToOne(pc_DealsQuest d, pp_eventManager em, pc_PetQuests pq)
    Int nr = 0            ; сколько весов правил поставлено
    Int ns = 0            ; ... сцен
    Int ne = 0            ; ... поручений
    If d
        d.Setup()       ; массивы сделок созданы (SetupWeights готовый массив не трогает)
        Int i = 1
        While i <= d.NUM_DEALS && i < d.DealWeight.Length
            d.DealWeight[i] = 1
            nr += 1
            i += 1
        EndWhile
    EndIf
    If em && em.eventList
        pp_baseEvent e = None
        Int j = 0
        While j < em.eventList.Length && em.eventList[j] != None
            e = em.eventList[j]
            e.weight = 1
            ns += 1
            j += 1
        EndWhile
    EndIf
    If pq
        pq.WDeliver = 1
        pq.WFetch = 1
        pq.WBreed = 1
        ne = 3
    EndIf
    Debug.Trace("[ServitudeNet] MP weights set to 1: rules " + nr + ", scenes " + ns + ", errands " + ne)
EndFunction

; ===========================================================================
; PETPLAY-AI (0.23.0): ПАУЗА МОДА - тумблер "Suspend the mod" на Core панели
; ===========================================================================
; Пока пауза включена (ключ MPN_Suspend, живёт в сейве):
;  - не начинается ни один ивент из любого источника (MPN_Blocks.CoreBlock,
;    код "suspend"); настройки ивентов не трогаются - после снятия каждый
;    пересчитывается сам;
;  - владелец не получает ничего: позывы, уведомления и реплики ему молчат
;    (шлюзы ниже и в тике), промпт-подмодули слоя закрыты условием, девять
;    действий SkyrimNet не предлагаются (условие "MPN_Suspend == 0" в их YAML,
;    значение - зеркало на актере-владельце, MirrorSuspend);
;  - все законы Petplay стоят на "allowed": прежние значения сохраняет и
;    возвращает источник (pc_DealsQuest.MPN_LawsSuspend / MPN_LawsRestore);
;  - идущее не трогаем: правило, сцена и поручение доходят сами.
; Ванильный Petplay не просыпается: флаг MPN_AI и обнулённые шансы остаются.
; Отложенные старты снимаются, как при выключенном AI-режиме (MPN_Actions,
; MPN_Scenes); ожидающие позыв, "Trigger now" и реплику по сделке сбрасываем.
; Выключение AI-режима снимает паузу (DeactivateAIMode).

; Зеркало паузы на актере - для условий действий слоя: "none" в условиях
; действий не проверен, ключи там читаются с currentActor. 1 - на паузе; иначе
; ключ снят. Зовётся из SetSuspend, каждым тиком следом за PublishKindFlags
; (новый владелец) и при загрузке сейва с паузой; прежнему владельцу ключ
; снимается вместе с MPN_Can* (PublishSnapshot).
Function MirrorSuspend(Actor ow)
    If !ow
        Return
    EndIf
    If MPN_State.IsSuspended()
        StorageUtil.SetIntValue(ow, MPN_State.KeySuspend(), 1)
    Else
        StorageUtil.UnSetIntValue(ow, MPN_State.KeySuspend())
    EndIf
EndFunction

; Включить / снять паузу. quiet - без уведомления (снятие при выключении
; AI-режима). Идемпотентно. Статусы на вкладках панели пересоберёт ближайший
; тик моста: панель - меню, тик придёт после её закрытия.
Function SetSuspend(Bool on, Bool quiet)
    If on == MPN_State.IsSuspended()
        Return
    EndIf
    ; пауза имеет смысл только в AI-режиме (тумблер и рисуется только там)
    If on && !aiActive
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If on
        StorageUtil.SetIntValue(None, MPN_State.KeySuspend(), 1)
        ApplyLaws()      ; 0.32.0: законы - "allowed", пока включена пауза ИЛИ выключены законы и регистрация
        ; ожидающее владельцу больше не нужно
        nudgePending = False
        triggerPending = False
        triggerPinned = False
        wordDuePhase = ""
        wordDueDeal = ""
        ; действия сцен, поручений и трюков закрывает и флаг видов
        PublishKindFlags(0, 0, 0)
    Else
        StorageUtil.UnSetIntValue(None, MPN_State.KeySuspend())
        ApplyLaws()
    EndIf
    MirrorSuspend(owner)
    Debug.Trace("[ServitudeNet] suspend " + on)
    If !quiet
        If on
            Debug.Notification("[ServitudeNet] The mod is suspended.")
        Else
            Debug.Notification("[ServitudeNet] The mod is back on.")
        EndIf
    EndIf
    ; списки и флаги видов - сразу, не ждать десятисекундного тика
    RegisterForSingleUpdate(1.0)
EndFunction

; ===========================================================================
; --- MP PLUGIN SECTION (0.32.0): ЗАКОНЫ И РЕГИСТРАЦИЯ - тумблер "Laws and
; registration" на Settings вкладки Petplay (MPN_UI, команда "set" с ключом
; MPN_LawsOn; хранит ядро - MPN_State.LawsOn). Выключенные действуют только в
; AI-режиме: все законы Petplay стоят на "allowed" (та же копия значений, что
; у паузы мода), визит к двору блокнут (код "laws" строки "Meeting with the
; Jarl"; отказ - MPN_Actions.VisitCourt), владельцу не идут ни строка законов
; (PublishLaws пишет пустое досье), ни сообщения двора (OnMPNCourt), страже -
; промпт законов (0355), промпт владельца - без судов и законов (0345, 0665).
; Сама регистрация в памяти Petplay не трогается: включение возвращает всё
; как было. Категории Laws и Registration каталог настроек тогда не отдаёт
; сам источник (pc_DealsQuest.MPN_SettingsCatalog).
; ===========================================================================

; Законы Petplay: "allowed" (награда 0), пока включена пауза мода ИЛИ выключены
; законы и регистрация; иначе - значения игрока. Копию значений держит и
; возвращает источник (pc_DealsQuest.MPN_LawsSuspend / MPN_LawsRestore):
; первый вызов её делает, повторный не затирает - обе причины могут стоять
; и сниматься независимо. Зовётся при активации AI-режима, паузе и тумблере.
Function ApplyLaws()
    If MPN_State.IsSuspended() || !MPN_State.LawsOn()
        MPN_State.MPLawsSuspend()
    Else
        MPN_State.MPLawsRestore()
    EndIf
EndFunction

; Тумблер переключён на панели (MPN_UI). Идемпотентно. Статусы (строка визита
; к двору) пересоберёт тик моста - с 0.36.0 сразу, при открытой панели; досье законов
; переписываем сразу - его читают промпты стражи и владельца.
Function SetLawsOn(Bool on)
    Bool was = MPN_State.LawsOn()
    If on
        StorageUtil.SetIntValue(None, MPN_State.KeyLawsOn(), 1)
    Else
        StorageUtil.SetIntValue(None, MPN_State.KeyLawsOn(), 0)
    EndIf
    If on == was
        Return
    EndIf
    ApplyLaws()
    PublishLaws(MPN_State.Deals())
    Debug.Trace("[ServitudeNet] laws and registration " + on)
    ; списки - сразу: строка визита к двору входит в списки или уходит из них
    RegisterForSingleUpdate(1.0)
EndFunction

; ===========================================================================
; События от патченного Petplay
; ===========================================================================
; ПРАВИЛО ModEvent (урок 0.8.5, Papyrus-лог 12/06/2026): текущий SKSE сверяет
; ЧИСЛО и типы аргументов СТРОГО - параметры обработчика должны в точности
; повторять пуш отправителя, позиционно, без автозаполнения eventName/sender.
; Классическая 4-параметровая сигнатура (eventName, strArg, numArg, sender)
; с нашими двумя пушами (String + Float) убивала событие ЦЕЛИКОМ: "Incorrect
; number of arguments... Expected 4, got 2" - обработчик не вызывался вовсе
; (тот же урок зафиксирован в DDCI 0.2.1). Наши отправители шлют ровно
; String + Float - значит все обработчики здесь двухпараметровые.
; Пострадали ВСЕ ModEvent-пути моста: фазы сделок, просьбы,
; поручения, двор, миска. Прямые вызовы (MPN_Actions) не задеты.
; PETPLAY-AI (0.42.0): путь нарушения (MPN_Offense / OnMPNOffense /
; NotifyOffense / TestOffense) убран вместе с висящим нарушением.

; Сделка завершилась (done), сломана (broken) и закрывается сразу, либо
; закрылась сама по истечении окна ожидания (closed). strArg = "фаза|имя
; сделки", numArg = слот.
Event OnMPNDealPhase(String strArg, Float numArg)
    If !aiActive || MPN_State.IsSuspended()      ; 0.23.0: на паузе мода владельцу ничего не идёт
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Return
    EndIf
    Int bar = StringUtil.Find(strArg, "|")
    String phase = StringUtil.Substring(strArg, 0, bar)
    String dealName = StringUtil.Substring(strArg, bar + 1)
    If phase == "closed"
        ; слово так и не прозвучало за 3 игровых часа - сделка закрылась сама
        MPN_Events.SendDealEvent("closed", dealName, "", owner, PlayerRef)
        Return
    EndIf
    If phase == "done"
        ; PETPLAY-AI (0.40.0): без "the devices stay on" - у правил Petplay в наших
        ; списках устройств нет (правила-устройства ведёт ядро; слово пользователя)
        MPN_Events.SendDealEvent("kept", dealName, "the rule ran out; it waits for your word", owner, PlayerRef)
    Else
        ; PETPLAY-AI (0.42.0): правило, которое Petplay рвёт сам, - ФАКТ: оно
        ; провалено и закрыто (патч закрывает слот тем же мигом,
        ; pc_DealsQuest.MPNFailClose). До 0.42.0 читалось «объявил правило
        ; нарушенным», и за этим шло висящее нарушение
        MPN_Events.SendDealEvent("failed", dealName, "", owner, PlayerRef)
    EndIf
    ; нарратив владельцу - немедленно, если мир готов. Фаза могла наступить
    ; во время быстрого перемещения или меню ожидания: реплика ушла бы «в
    ; пустоту», а ModEvent из-за дедупликации в патче повторно не придёт.
    ; Отложенный нарратив доставит тик снапшота, когда всё загрузится.
    If NarrationReady(owner)
        NarrateDealWord(phase, dealName, owner)
    Else
        wordDuePhase = phase
        wordDueDeal = dealName
    EndIf
EndEvent

; Мир готов к DirectNarration: владелец загружен, игрок не в меню.
Bool Function NarrationReady(Actor owner)
    Return owner.Is3DLoaded() && !Utility.IsInMenuMode()
EndFunction

; ===========================================================================
; СЛОВО ВЛАДЕЛЬЦУ О СТАРТЕ И КОНЦЕ ОТНОШЕНИЙ (0.30.0). Отношения начинаются
; и кончаются в панели (0.25.0, 0.29.0), и раньше владелец об этом узнавал
; разве что из состояния промпта. Теперь старт и конец - два события для
; него: реплика (DirectNarration), на которую он отвечает сам. Только в AI-
; режиме и не на паузе мода; вне AI-режима владельцем служит сам Petplay со
; своими окошками, и от нас ничего не идёт.
; Доставляет тик моста. Слово О КОНЦЕ - ПОСЛЕ сборки (PublishSnapshot): бывший
; владелец уже не числится владельцем, промпт это знает; текст об этом и
; говорит (прошедшее время). Слово О СТАРТЕ - ДО сборки (0.31.0): первый тик
; после старта отношений собирает списки около 15 с (прогон пользователя,
; 04:50:12-04:50:27), и реплика уходила только после него. Мир не готов
; (меню, владелец не подгружен, бой) - ждём; дольше минуты - не зависаем.
; ===========================================================================

Function ArmEndWord(Actor who)
    If !who
        Return
    EndIf
    endWordTo = who
    endWordRT = Utility.GetCurrentRealTime()
EndFunction

Function ArmStartWord(Actor who, Bool collar)
    If !who
        Return
    EndIf
    startWordTo = who
    startWordCollar = collar
    startWordRT = Utility.GetCurrentRealTime()
EndFunction

; Тексты владельцу (согласованы с пользователем, 0.30.0); без рода
String Function OwnerEndText()
    Return MPN_State.PetName() + " was your submissive, but you agreed to pause this relationship."
EndFunction

String Function OwnerStartText(Bool collar)
    String pet = MPN_State.PetName()
    String t = pet + " has acknowledged you as their owner, and you agreed to command them."
    If collar
        t += " You put on them the collar that " + pet + " must always wear."
    EndIf
    Return t
EndFunction

; Состояние вооружённого слова: 1 - уходить, 0 - ждать мира, -1 - снять
; (вне AI-режима, на паузе мода, старше минуты)
Int Function WordState(Actor who, Float armedRT)
    If !aiActive || MPN_State.IsSuspended()
        Return -1
    EndIf
    If Utility.GetCurrentRealTime() - armedRT > 60.0
        Return -1
    EndIf
    If NarrationReady(who) && !who.IsInCombat() && !PlayerRef.IsInCombat()
        Return 1
    EndIf
    Return 0
EndFunction

; Слово новому владельцу о старте - до сборки списков (см. шапку)
Function DeliverStartWord()
    Actor who = startWordTo
    If !who
        Return
    EndIf
    Int st = WordState(who, startWordRT)
    If st == 0
        Return
    EndIf
    startWordTo = None
    If st > 0
        Int res = SkyrimNetApi.DirectNarration(OwnerStartText(startWordCollar), who, PlayerRef)
        Debug.Trace("[ServitudeNet] owner word sent (" + res + "): start - " + who.GetDisplayName())
    EndIf
EndFunction

; Слово прежнему владельцу о конце - после сборки списков (см. шапку)
Function DeliverEndWord()
    Actor who = endWordTo
    If !who
        Return
    EndIf
    Int st = WordState(who, endWordRT)
    If st == 0
        Return
    EndIf
    endWordTo = None
    If st > 0
        Int res = SkyrimNetApi.DirectNarration(OwnerEndText(), who, PlayerRef)
        Debug.Trace("[ServitudeNet] owner word sent (" + res + "): end - " + who.GetDisplayName())
    EndIf
EndFunction

; Реплика-требование решения по сделке (адресована владельцу).
; PETPLAY-AI (0.20.0): истёкшая сделка - без вердикта "выдержано": правило
; просто перестало действовать, нарушения разбирались по ходу (CheckRuleViolations).
; PETPLAY-AI (0.42.0): правило, которое Petplay рвёт сам (правило-задача:
; счётчик или срок; правило о еде - с первого куска), закрыто в тот же миг
; (pc_DealsQuest.MPNFailClose). Владельцу - ФАКТ и его собственное решение
; (слово пользователя 25.12.2026: висящего нарушения не должно быть у нас
; вообще); висящего нарушения и вердикта больше нет. Текст - черновик из плана
; 0.42.0, утверждённого им без правок
Function NarrateDealWord(String phase, String dealName, Actor owner)
    If phase == "done"
        ; PETPLAY-AI (0.40.0): без "The devices stay on until you free them" - у
        ; правил Petplay в наших списках устройств нет (правила-устройства ведёт
        ; ядро; слово пользователя 24.12.2026)
        SkyrimNetApi.DirectNarration("The rule '" + dealName + "' on your pet " + MPN_State.PetName() + " is no longer in effect. Close it with ServitudeNetCompleteRule.", owner, PlayerRef)
    Else
        SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " failed the rule '" + dealName + "' - it is closed. Reprimand them and punish them (ServitudeNetPunishPet), or let it go.", owner, PlayerRef)
    EndIf
EndFunction

; PETPLAY-AI (0.42.0): отложенная реплика по сделке (фаза пришла во время
; перемещения/меню) доставляется тиком снапшота, когда мир готов. Вынесено из
; тика, чтобы правило можно было проверить отдельно.
; О ПРОВАЛЕ реплика доходит всегда: правило уже закрыто и ни в одном списке
; не стоит - до 0.42.0 такое слово молча терялось (проверка "ещё ждёт слова"
; его отсекала). Об истёкшем - только пока правило ещё ждёт слова владельца
Function DeliverDealWord(pc_DealsQuest d, Actor owner)
    If wordDueDeal == "" || !owner || MPN_State.IsSuspended()
        Return
    EndIf
    If !NarrationReady(owner)
        Return
    EndIf
    If DealWordStillDue(wordDuePhase, d.MPN_DealsText(), wordDueDeal)
        NarrateDealWord(wordDuePhase, wordDueDeal, owner)
    EndIf
    wordDuePhase = ""
    wordDueDeal = ""
EndFunction

; PETPLAY-AI (0.42.0): ждёт ли ещё отложенная реплика своего правила.
; "broken" (слово фазы на канале патча) - всегда: правило закрыто. Иначе -
; пока правило стоит в списке "Rules on the pet"
Bool Function DealWordStillDue(String phase, String dealsText, String dueDeal)
    If phase == "broken"
        Return True
    EndIf
    Return StringUtil.Find(dealsText, dueDeal) >= 0
EndFunction

; ===========================================================================
; PETPLAY-AI (0.20.0): нарушения правил - информация владельцу, не вердикт
; ===========================================================================
; Правило на питомце нарушается прямо сейчас (список MPN_RulesViolated -
; его публикует источник вместе со списком правил, PublishRulesNow). Правило
; при этом НЕ прекращается и идёт до своего срока. Факт нарушения обрабатывает
; ядро, последствия назначает сам владелец - словом или наказанием.
; Владельцу уходит реплика (DirectNarration): первое сообщение по правилу -
; устное замечание, каждое следующее - отчитать и наказать
; (ServitudeNetPunishPet). Между сообщениями по одному правилу - пауза
; настройки игрока (0.39.2; MPN_Blocks.ViolationMinutes: целые минуты
; реального времени 1-5, ключ "MPN_ViolRepeat", нет ключа = 3; до 0.39.2 было
; жёстко 180 секунд); счётчик сообщений живёт, пока правило на питомце (ушло -
; снят, ForgetLeftRules). В MP ничего не пишется: долг (pc_Owner.Debt /
; "PENDING OFFENSE") нарушение не растит, инициативу владельца не блокирует.
; Журнал - ключи на None: "MPN_ViolAt|<имя>" (реальное время последнего
; сообщения), "MPN_ViolN|<имя>" (сколько сообщений было), список имён
; "MPN_ViolNames". Реальное время не переживает перезапуск игры - журнал
; чистится при загрузке сейва и при выключении AI-режима.
; Мир не готов (меню, бой) - реплика не уходит: отметка - состояние, сообщение
; доставит следующий тик. Одно сообщение за тик.

; Сообщить владельцу о нарушениях. True - реплика ушла в этом тике.
Bool Function CheckRuleViolations(Actor owner)
    If !owner || !NarrationReady(owner) || owner.IsInCombat() || PlayerRef.IsInCombat()
        Return False
    EndIf
    Bool told = False
    Int i = 0
    While i < StorageUtil.StringListCount(None, "MPN_RulesViolated") && !told
        String name = StorageUtil.StringListGet(None, "MPN_RulesViolated", i)
        ; только правило, которое всё ещё на питомце
        If MPN_Blocks.OnPetRow(name) != ""
            Float last = StorageUtil.GetFloatValue(None, "MPN_ViolAt|" + name, -1.0)
            Float now = Utility.GetCurrentRealTime()
            If last < 0.0 || now - last >= 60.0 * (MPN_Blocks.ViolationMinutes() as Float)
                Int count = StorageUtil.GetIntValue(None, "MPN_ViolN|" + name, 0) + 1
                StorageUtil.SetFloatValue(None, "MPN_ViolAt|" + name, now)
                StorageUtil.SetIntValue(None, "MPN_ViolN|" + name, count)
                StorageUtil.StringListAdd(None, "MPN_ViolNames", name, False)
                NarrateViolation(name, count, owner)
                told = True
            EndIf
        EndIf
        i += 1
    EndWhile
    ForgetLeftRules()
    Return told
EndFunction

Function NarrateViolation(String name, Int count, Actor owner)
    String pet = MPN_State.PetName()
    ; PETPLAY-AI (0.37.0): как именно нарушается - записало ядро (ключ по имени правила): "wearing Steel Armor",
    ; "the Ebonite Ball Gag is off"; у правил Petplay со своим предупреждением - пусто, строка как прежде
    String how = StorageUtil.GetStringValue(None, SN_Rules.KeyHow(name), "")
    If how != ""
        how = " - " + how
    EndIf
    String text = "Your pet " + pet + " is breaking the rule '" + name + "' right now" + how + " - give them a verbal remark."
    If count > 1
        text = "Your pet " + pet + " is breaking the rule '" + name + "' again" + how + " - reprimand them and punish them (ServitudeNetPunishPet)."
    EndIf
    SkyrimNetApi.DirectNarration(text, owner, PlayerRef)
    Debug.Trace("[ServitudeNet] violation reported (" + count + "): " + name)
EndFunction

; Правило ушло с питомца (истекло, снято, сорвано самим MP) - его счётчик
; сообщений больше не нужен
Function ForgetLeftRules()
    Int n = StorageUtil.StringListCount(None, "MPN_ViolNames")
    While n > 0
        n -= 1
        String name = StorageUtil.StringListGet(None, "MPN_ViolNames", n)
        If MPN_Blocks.OnPetRow(name) == ""
            StorageUtil.StringListRemove(None, "MPN_ViolNames", name)
            StorageUtil.UnsetIntValue(None, "MPN_ViolN|" + name)
            StorageUtil.UnsetFloatValue(None, "MPN_ViolAt|" + name)
            ; PETPLAY-AI (0.37.0): предупреждение игроку и «как» этого правила - тоже прошлые
            StorageUtil.UnsetFloatValue(None, SN_Rules.KeyWarn(name))
            StorageUtil.UnsetStringValue(None, SN_Rules.KeyHow(name))
        EndIf
    EndWhile
EndFunction

Function ClearViolationLedger()
    Int n = StorageUtil.StringListCount(None, "MPN_ViolNames")
    While n > 0
        n -= 1
        String name = StorageUtil.StringListGet(None, "MPN_ViolNames", n)
        StorageUtil.UnsetIntValue(None, "MPN_ViolN|" + name)
        StorageUtil.UnsetFloatValue(None, "MPN_ViolAt|" + name)
        StorageUtil.UnsetFloatValue(None, SN_Rules.KeyWarn(name))
        StorageUtil.UnsetStringValue(None, SN_Rules.KeyHow(name))
    EndWhile
    StorageUtil.StringListClear(None, "MPN_ViolNames")
EndFunction

; Питомец попросил через диалоговое меню мода: провести время (event),
; задачу-сделку (deal) или поручение (quest). В AI-режиме это просто
; реплика для нейросети.
Event OnMPNPlayerAsk(String strArg, Float numArg)
    If !aiActive || MPN_State.IsSuspended()      ; 0.23.0: на паузе мода владельцу ничего не идёт
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Return
    EndIf
    If strArg == "event"
        SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " quietly asks you to spend some time together.", owner, PlayerRef)
    ElseIf strArg == "quest"
        SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " asks you for an errand. Whether to give one - and which - is your decision.", owner, PlayerRef)
    Else
        SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " quietly asks you for a task.", owner, PlayerRef)
    EndIf
EndEvent

; Поручение выдано и выполнено (патч pc_PetQuests). strArg = "фаза|текст".
; Фаза "done": питомец справился - владелец сам решает, как отреагировать.
Event OnMPNErrand(String strArg, Float numArg)
    If !aiActive || MPN_State.IsSuspended()      ; 0.23.0: на паузе мода владельцу ничего не идёт
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Return
    EndIf
    Int bar = StringUtil.Find(strArg, "|")
    String phase = StringUtil.Substring(strArg, 0, bar)
    String details = StringUtil.Substring(strArg, bar + 1)
    If phase != "done"
        Return
    EndIf
    MPN_Events.SendErrandEvent("done", details, owner, PlayerRef)
    If NarrationReady(owner)
        SkyrimNetApi.DirectNarration("Your pet has returned: your errand (" + details + ") is done and waits for your word.", owner, PlayerRef)
    EndIf
EndEvent

; Court-возможность от слота Ярла (patch ppc_customEvent09): регистрация,
; коронация Crown Pet, или анонс "пора бы". strArg = "причина|холд";
; "off|холд|код" - визит сорван (MPNFinishAbort): тихое событие, без наррации.
Event OnMPNCourt(String strArg, Float numArg)
    If !aiActive
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Return
    EndIf
    Int bar = StringUtil.Find(strArg, "|")
    String reason = StringUtil.Substring(strArg, 0, bar)
    String holdName = StringUtil.Substring(strArg, bar + 1)
    ; PETPLAY-AI (0.23.0): на паузе мода владельцу ничего не идёт, кроме ветки
    ; "off" - сорванный визит гасит флаг сцены и пишет факт игроку.
    ; PETPLAY-AI (0.32.0): то же при выключенных законах и регистрации
    If (MPN_State.IsSuspended() || !MPN_State.LawsOn()) && reason != "off"
        Return
    EndIf
    If reason == "off"
        ; PETPLAY-AI (0.9.4): визит к двору сорван (MPNFinishAbort в слоте Ярла:
        ; питомец ушёл с пути, встреча не началась, во дворце никого...).
        ; Тихое персистентное событие - только факт, без готовых реплик
        ; (паттерн миски/сторибоксов): оседает в истории игрока и рядом
        ; стоящего владельца - он на поводке рядом и сам решает, как реагировать.
        Int bar2 = StringUtil.Find(holdName, "|")
        String code = ""
        If bar2 >= 0
            code = StringUtil.Substring(holdName, bar2 + 1)
            holdName = StringUtil.Substring(holdName, 0, bar2)
        EndIf
        String why = "it came to nothing"
        If code == "wandered"
            why = PlayerRef.GetDisplayName() + " wandered off on the way"
        ElseIf code == "nostart"
            why = "it never got under way"
        ElseIf code == "nojarl"
            why = "there was no one at the court to hold the meeting"
        ElseIf code == "stuck"
            why = "it quietly fell through"
        EndIf
        SkyrimNetApi.RegisterPersistentEvent("The visit to the court of " + holdName + " fell through - " + why + ".", PlayerRef, None)
        ; PETPLAY-AI (0.16.0): сорванный визит - не сцена: гасим флаг сразу
        ; (визит мог сорваться ещё внутри DebugStart, до того как VisitCourt
        ; назвал его ключ); кулдаун не стартует
        MPN_Blocks.SceneEnded(False)
    ElseIf reason == "registered"
        ; PETPLAY-AI (0.11.0): регистрация завершена (ComeBack после
        ; наблюдения). Досье обновляем СРАЗУ (обычно это делает тик 10 с,
        ; но наррация нужна с новыми законами), и владелец в своей
        ; следующей реплике рассказывает питомцу, что теперь ему нельзя
        ; (решение пользователя: "владелец говорит питомцу о законах")
        pc_DealsQuest dl = MPN_State.Deals()
        If dl
            PublishLaws(dl)
        EndIf
        SkyrimNetApi.DirectNarration("The register of " + holdName + " now names your pet. The law on your pet here: " + StorageUtil.GetStringValue(None, "MPN_LawsText", "") + " Make sure your pet hears from your own lips what is forbidden of a pet in " + holdName + " now.", owner, PlayerRef)
    ElseIf reason == "crowned"
        ; PETPLAY-AI (0.11.0): коронация завершена - объявить питомцу статус
        SkyrimNetApi.DirectNarration("It is done: your pet is the Crown Pet of " + holdName + " - nothing a pet may do is a crime for them there. Let your pet hear their new standing from your lips.", owner, PlayerRef)
    ElseIf reason == "crownpending"
        MPN_Events.SendCrownIdea(holdName, owner, PlayerRef)
        SkyrimNetApi.DirectNarration("The Thane's seal of " + holdName + ", and your pet's name in its register - together they could make your pet the Crown's own. Take them to the court when you see fit (ServitudeNetScene: 'Meeting with the Jarl').", owner, PlayerRef)
    ElseIf reason == "crown"
        SkyrimNetApi.DirectNarration("You are in " + holdName + ", and the Crown Pet pledge is due: your Thane-pet should kneel at its court and rise as the Crown's own (ServitudeNetScene: 'Meeting with the Jarl').", owner, PlayerRef)
    Else
        SkyrimNetApi.DirectNarration("You've arrived in " + holdName + " with your pet, and they are not registered in its court yet. Whether to present them to the Jarl - now or at all - is your decision (ServitudeNetScene: 'Meeting with the Jarl').", owner, PlayerRef)
    EndIf
EndEvent

; Реплика/шаг сцены (патчи pc_DealsQuest.TextTalk, ppc_customEvent09
; SayLine/CrownSay): в AI-режиме текст-путь сцен идёт мимо ванильных боксов.
; strArg = описание шага БЕЗ готовых фраз; при "|" - "наррация владельцу|факт
; в ленту" (без "|" - только событие). numArg = класс голоса: 0 = реплика
; владельца, 1 = чужая реплика (только событие), 2 = говорит сам whoArg
; (запас на будущее). whoArg = актер-говорящий. ModEvent несёт S+F+Form,
; обработчик строго 3-параметровый (урок 0.8.5).
Event OnMPNSceneLine(String strArg, Float numArg, Form whoArg)
    If !aiActive
        Return
    EndIf
    String feed = strArg
    String narr = ""
    Int bar = StringUtil.Find(strArg, "|")
    If bar >= 0
        narr = StringUtil.Substring(strArg, 0, bar)
        feed = StringUtil.Substring(strArg, bar + 1)
    EndIf
    ; факт шага оседает в историях игрока и всех рядом (зрители, лавочник,
    ; стража) - живой синопсис сцены без единого ванильного бокса
    SkyrimNetApi.RegisterPersistentEvent(feed, PlayerRef, None)
    Int voice = numArg as Int
    Actor owner = MPN_State.Owner()
    If voice == 0 && narr != "" && owner
        ; владелец говорит СВОЮ версию реплики: LLM получает суть шага и
        ; произносит её своими словами (решение пользователя 12/07)
        SkyrimNetApi.DirectNarration(narr, owner, PlayerRef)
    ElseIf voice == 2 && narr != "" && whoArg
        SkyrimNetApi.DirectNarration(narr, whoArg as Actor, PlayerRef)
    EndIf
EndEvent

; Питомец поел из миски (патч pc_DealsQuest.EatPetBowl): в AI-режиме сторибокс
; с репликами владельца молчит. Одно описание случившегося уходит ТИХИМ
; персистентным событием от лица игрока (паттерн DDCI/Messagebox-слоя: событие
; оседает в истории игрока и рядом стоящих). Вкладываем в него только факт -
; никаких готовых реплик. Монетка 50/50: внутренняя мысль игрока
; (TriggerPlayerThought генерирует её из контекста - свежее событие о миске
; там уже лежит, мысль будет о ней) или устоявшийся факт владельцу
; (DirectNarration с тем же описанием - реплику LLM сочиняет сам). Сбой
; выбранной ветки - пробуем вторую, чтобы момент не прошёл незамеченным.
Event OnMPNBowl(String strArg, Float numArg)
    If !aiActive
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Return
    EndIf
    ; PETPLAY-AI (0.40.0): по коду Petplay при еде из петбула играется трёхсекундное
    ; вставание на колени (ZazAPC018), а не поза на четвереньках - "on all fours" убрано
    String what = "knelt and ate from their bowl like a pet"
    If numArg > 0.0
        what = what + " - right in the street, with passers-by watching"
    EndIf
    String text = MPN_State.PetName() + " " + what + "."
    Int result = SkyrimNetApi.RegisterPersistentEvent(text, PlayerRef, None)
    If result != 0
        Debug.Trace("[ServitudeNet] bowl event not registered (" + result + "): " + text)
    EndIf
    ; PETPLAY-AI (0.23.0): на паузе мода - только факт, без мысли и реплики
    If MPN_State.IsSuspended()
        Return
    EndIf
    Bool wantThought = Utility.RandomInt(0, 1) == 0
    Bool delivered = False
    If wantThought
        delivered = SkyrimNetApi.TriggerPlayerThought() == 0
    ElseIf NarrationReady(owner)
        delivered = SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " " + what + ".", owner, PlayerRef) == 0
    EndIf
    If !delivered
        If wantThought && NarrationReady(owner)
            ; мысль не вышла (фича выключена?) - слово за владельцем
            SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " " + what + ".", owner, PlayerRef)
        ElseIf !wantThought
            ; реплике мешало открытое меню - пусть подумает игрок
            SkyrimNetApi.TriggerPlayerThought()
        EndIf
    EndIf
EndEvent

; Сторибокс патченного Petplay (ModEvent "MPN_Story" из Box()/Story(): интро и
; финал прогулки, выдача поручений, potty break, свадьба и т.п. - в них реплики
; владельца, а в AI-режиме говорит только LLM). Текст уходит ТИХИМ персистентным
; событием в историю от лица игрока (паттерн DDCI, без готовых реплик), и
; персонаж игрока думает над ним мысль - владелец сознательно молчит: момент
; либо прожит внутри, либо LLM сам вспомнит его из события. MCM-тогл "Show the
; mod's story boxes" возвращает ванильные боксы - тогда патч событие не шлёт.
Event OnMPNStory(String strArg, Float numArg)
    If !aiActive
        Return
    EndIf
    Int result = SkyrimNetApi.RegisterPersistentEvent(strArg, PlayerRef, None)
    If result != 0
        Debug.Trace("[ServitudeNet] story event not registered (" + result + "): " + strArg)
    EndIf
    ; мысль игрока - не чаще раза в 15 секунд: сцены выдают боксы пачками
    ; (одевание + выдача поручения за одну секунду), а каждая мысль -
    ; отдельный запрос к LLM. События при этом пишутся все.
    Float now = Utility.GetCurrentRealTime()
    If now - lastStoryThoughtRT >= 15.0
        lastStoryThoughtRT = now
        SkyrimNetApi.TriggerPlayerThought()
    EndIf
EndEvent

; ===========================================================================
; Снапшот состояния для промптов (StorageUtil, ключи MPN_*)
; ===========================================================================

Event OnUpdate()
    ; 0.25.0: смена владельца, выбранная в панели, - первым делом и вне
    ; AI-режима (её вооружает MPN_UI; панель закрыта, игра снова идёт). В меню
    ; её не делаем: Begin ждёт мир по секунде, и сам Petplay свой checkMarriage
    ; в меню не зовёт, - ждём закрытия меню (та же проверка, что у наррации).
    ; 0.26.0: тем же порядком - смена ошейника при живых отношениях
    ; 0.29.0: тем же порядком - конец отношений (кнопка "End servitude…")
    If ownerNext || ownerEndPending || collarPending
        If Utility.IsInMenuMode()
            RegisterForSingleUpdate(1.0)
        Else
            If ownerNext
                ApplyOwnerChange()
            EndIf
            If ownerEndPending
                ApplyOwnerEnd()
            EndIf
            If collarPending
                CollarApplyNow()
            EndIf
        EndIf
    EndIf
    If !aiActive
        ; 0.26.0: вооружённая смена (владельца, ошейника) в открытом меню ждёт
        ; закрытия меню; при выключенном AI-режиме будильник тогда не снимаем -
        ; иначе смена ждала бы включения AI-режима
        If !ownerNext && !ownerEndPending && !collarPending
            UnregisterForUpdate()
        EndIf
        Return
    EndIf
    ; PETPLAY-AI (0.36.0): панель открыта - игра на паузе, мир стоит. want =
    ; панель просит списки (MPN_UI.WantsList: изменение из панели, действие
    ; владельца, открытие панели), списки устали после действия владельца (listsDirty).
    ; Без просьбы списки в паузе не собираются: с прошлого тика они и так верны.
    ; PETPLAY-AI (0.36.2): под паузой панели будильники НЕ срабатывают (лог
    ; пользователя 2026-12-20: ни одна сборка не началась при открытой панели) -
    ; сюда с открытой панелью тик попадает, только если сборка уже шла, когда
    ; панель открылась. Просьбы панели исполняют те, кто их получает: команда
    ; страницы, открытие панели, действие владельца - MPN_Bridge.ServePanel
    Bool menu = Utility.IsInMenuMode()
    Bool want = listsDirty      ; действие владельца (ListsTouched / ListsStale) - с открытой панелью и без неё
    MPN_UI uiNow = Self as MPN_UI
    Bool paused = False
    If uiNow
        paused = uiNow.IsOpen() && menu
        want = want || uiNow.WantsList()
    EndIf
    ; PETPLAY-AI (0.35.0): вызов из панели ждёт закрытого меню - пока меню
    ; открыто, тик короткий (0.36.0: если панель не просит списки)
    If triggerPending && menu && !want
        DeliverTrigger(False)    ; здесь вызов может только сняться (владельца нет / мир так и не стал готов)
        If triggerPending
            RegisterForSingleUpdate(1.0)
            Return
        EndIf
    EndIf
    DeliverStartWord()           ; 0.31.0: слово о старте - до сборки (она бывает долгой)
    Float t0 = Utility.GetCurrentRealTime()
    OwnerSync()                 ; 0.25.0: владелец мог уйти или смениться через диалог Petplay
    DeliverTrigger(True)        ; 0.35.0: нажатый вызов - до сборки списков, если владельцу уже есть чем ответить
    SN_Rules.Tick(MPN_State.Owner())   ; 0.34.0: срок собственных правил - до сборки, списки уже знают новую фазу
    ; PETPLAY-AI (0.36.0): на паузе панели списки собираются только по её просьбе или после действия владельца.
    ; "Списки устали" снимается только с собранным списком - не собрать (другая сборка идёт), и следующий тик попробует снова
    Bool built = False
    If !paused || want
        If uiNow && uiNow.IsOpen() && uiNow.WantsList()
            built = ServePanel()    ; PETPLAY-AI (0.36.2): просьбу открытой панели исполняем здесь же и отдаём странице
        Else
            built = PublishSnapshot(paused)
        EndIf
        If built
            listsDirty = False
        EndIf
        ; PETPLAY-AI (0.36.2): пока собиралось (панель могла открыться в это время),
        ; панель попросила списки - собрать и отдать сейчас же: под паузой панели
        ; будильники не срабатывают, другого повода не будет
        If built && uiNow && uiNow.IsOpen() && uiNow.WantsList()
            built = ServePanel()
        EndIf
    EndIf
    DeliverEndWord()              ; 0.30.0: слово о конце - когда промпт уже знает новое состояние
    MPN_Blocks.RulesOffWatch()  ; 0.31.0: правило ушло с питомца с прошлого тика - его собственный кулдаун начинается сейчас
    Float took = Utility.GetCurrentRealTime() - t0
    ; PETPLAY-AI (0.15.2): долго - пишем в лог. (До 0.35.1 здесь стояло "при
    ; открытом меню Papyrus работает в сотни раз медленнее" - ошибочное чтение
    ; прогона 0.15.1: тормозила не пауза, а ожидание внутри вызванной функции
    ; каталога; см. патч pp_eventManager.MPN_EventStartsHere)
    If took > 2.0
        Debug.Trace("[ServitudeNet] snapshot slow - " + took + " s (a menu is open or the game is busy)" + snapParts)
    EndIf
    MPN_MarkGuards()
    MPN_StuckEventWatch()         ; PETPLAY-AI (0.11.0): страховка каждый тик
    ; PETPLAY-AI (0.20.0): нарушение правила - реплика владельцу; когда она
    ; ушла, позыв инициативы в этом тике лишний. PETPLAY-AI (0.23.0): на паузе
    ; мода владельцу ничего не идёт (позыв ниже закрыт собственным шлюзом)
    Bool violationTold = False
    Actor violOwner = MPN_State.Owner()
    If violOwner && !MPN_State.IsSuspended()
        violationTold = CheckRuleViolations(violOwner)
    EndIf
    If !violationTold
        CheckOwnerInitiative()
    EndIf
    ; доставка позыва, вооружённого из MCM: кнопка нажимается в меню, а
    ; DirectNarration дойдёт только когда мир снова "играет" - доставляет
    ; первый же тик после закрытия меню (см. TestNudge)
    If nudgePending
        Actor no = MPN_State.Owner()
        If !no
            nudgePending = False
        ElseIf NarrationReady(no) && !no.IsInCombat() && !PlayerRef.IsInCombat()
            nudgePending = False
            SendInitiativeNudge(no)
        ElseIf Utility.GetCurrentRealTime() - nudgeArmedRT > 180.0
            nudgePending = False     ; не зависаем: мир так и не стал готов
        EndIf
    EndIf
    ; PETPLAY-AI (0.16.2): вызов ивента, вооружённый из панели ("Trigger now"
    ; на карточке) - тем же порядком, что и позыв из MCM.
    ; PETPLAY-AI (0.35.0): сам вызов - в DeliverTrigger; в начале тика он уже
    ; пробовал уйти до сборки, здесь достаётся тот, что ждал
    DeliverTrigger(False)
    If want && !built
        RegisterForSingleUpdate(1.0)     ; 0.36.0: панель ждёт списки, а собрать не вышло - снова через секунду
        Return
    EndIf
    RegisterForSingleUpdate(NextTick())
EndEvent

; PETPLAY-AI (0.37.0): через сколько секунд следующий тик. Обычный интервал - 10 с; ждёт нарушения -
; раньше: игрок предупреждён, и через SN_Rules.WarnDelay секунд владелец должен узнать, исправился ли
; питомец. НЕ Global: читает и сбрасывает violWake - переменную скрипта (Global-функция её не видит;
; компилятор туториала такого не запрещает - гейт проверяет по скомпилированному коду)
Float Function NextTick()
    Float d = 10.0
    If triggerPinned
        ; PETPLAY-AI (0.37.2): вызов «Trigger now» закрепил ивент и ждёт сборки, которая ещё не прошла
        ; (другая держала дверь) - через секунду попробует снова
        d = 1.0
    EndIf
    If violWake > 0.0
        Float left = violWake - Utility.GetCurrentRealTime()
        violWake = 0.0
        If left < 1.0
            left = 1.0
        EndIf
        If left < d
            d = left
        EndIf
    EndIf
    Return d
EndFunction

; PETPLAY-AI (0.36.0): действие владельца что-то переменило (мост -
; MPN_Actions.NoteActivity). Списки устали, каталоги - тоже. Открыта панель -
; списки отдаются здесь же (0.36.2: под паузой панели будильник не сработал бы;
; ServePanel). Панель закрыта - мост просыпается через полсекунды, и списки
; пересоберёт тик
Function ListsTouched()
    listsDirty = True
    catValid = False
    MPN_UI ui = Self as MPN_UI
    If ui && ui.IsOpen()
        ; PETPLAY-AI (0.36.2): под паузой панели будильник не сработал бы - списки
        ; отдаём здесь же, в стеке действия владельца
        ui.PanelAsk()
        ServePanel()
    Else
        RegisterForSingleUpdate(0.5)
    EndIf
EndFunction

; PETPLAY-AI (0.36.0): то же без будильника - для мест, где общий таймер квеста
; уже заведён под своё (отложенный старт сцены: MPN_Actions.OnUpdate): списки
; пересоберёт ближайшее срабатывание таймера
Function ListsStale()
    listsDirty = True
    catValid = False
EndFunction

; PETPLAY-AI (0.36.0): команда панели или её закрытие могли поменять каталоги
; источников (AI-режим, пауза мода, законы, настройки Petplay) - лёгкая сборка
; спросит их заново (зовёт MPN_UI)
Function CatalogsStale()
    catValid = False
EndFunction

; PETPLAY-AI (0.36.2): исполнить просьбы открытой панели - здесь и сейчас, в
; стеке того, кто просьбу получил: команда страницы (MPN_UI.OnMlCmd), открытие
; панели (OpenPanel), действие владельца (ListsTouched). Пока панель держит
; паузу, будильники не срабатывают - схема 0.36.0 "команда будит тик моста"
; в открытой панели не работала: списки приходили только после её закрытия, а
; подпись "Updating..." не снималась (прогон пользователя 2026-12-20).
; Списки собираются лёгкой сборкой и уходят странице (MPN_UI.ListsServed).
; Просьба, пришедшая ПОКА собиралось (панель знает её по счётчику ListAsk),
; исполняется тут же ещё одной сборкой - другого повода не будет.
; False - не собрано: другая сборка идёт (её стек увидит просьбу в конце тика
; и соберёт) или источник не готов; просьба остаётся. Дверь занята дольше
; полуминуты (MPN_Blocks.BusyAge) - та сборка застряла или погибла: вскрываем
; и собираем сами; та, когда очнётся, узнаёт по своему номеру, что дверь у неё
; отобрали, и ничего не опубликует (0.36.3, MPN_Blocks.Mine)
Bool Function ServePanel()
    MPN_UI ui = Self as MPN_UI
    If !ui || !ui.IsOpen() || !ui.WantsList()
        Return False
    EndIf
    Int guard = 0
    While guard < 4
        Int ask = ui.ListAsk()
        If !PublishSnapshot(True)
            If MPN_Blocks.BusyAge() > 30.0
                MPN_Blocks.Commit("")
            Else
                Return False
            EndIf
        Else
            listsDirty = False
            If ui.ListAsk() == ask
                ui.ListsServed(ask)
                Return True
            EndIf
        EndIf
        guard += 1
    EndWhile
    ui.ListsServed(ui.ListAsk())     ; не зависнуть: четыре сборки подряд сделано
    Return True
EndFunction

; PETPLAY-AI (0.36.2): разбудить тик моста через delay секунд (зовёт MPN_UI,
; когда панель закрыта). Регистрация на самом мосту: под паузой панели
; будильники не срабатывают, после закрытия - срабатывают
Function MPN_Wake(Float delay)
    RegisterForSingleUpdate(delay)
EndFunction

; PETPLAY-AI (0.36.0): light = сборку попросила открытая панель (игра на
; паузе): правила блока, выборка и витрины считаются заново, а каталоги
; источников берутся готовыми с прошлой сборки (catValid), если с тех пор
; ничего не менялось - мир стоял, их строки те же. Возвращает True, когда
; новый список собран и стал живым
Bool Function PublishSnapshot(Bool light = False)
    snapParts = ""      ; PETPLAY-AI (0.35.0): замер сборки по частям - заполняется ниже; читает тик при медленной сборке
    ; PETPLAY-AI (0.28.0): сборка идёт и без Mothra's Petplay. mp = он
    ; работает в этом сеансе; без него d, ow, em - None (резолверы молчат), а
    ; секции Petplay ниже пропускаются: ядру они не нужны
    Bool mp = MPReady()
    pc_DealsQuest d = MPN_State.Deals()
    pc_Owner ow = MPN_State.OwnerQ()
    If mp && (!d || !ow)
        Return False
    EndIf
    ; пульс: регистрации ModEvent не переживают загрузку сейва -
    ; перерегистрируем каждый тик (идемпотентно и дёшево)
    RegisterBridgeEvents()
    ; PETPLAY-AI (0.35.0): часы сборки. На каждой границе раздела в parts
    ; уходит время предыдущего (с точностью до 0.1 с) - по строке "snapshot
    ; slow" в логе видно, какой раздел тянет (прогон пользователя 20.12: 6-8 с
    ; с закрытой панелью в полном профиле с Petplay, против меньше 2 с без него)
    Float ts = Utility.GetCurrentRealTime()
    String parts = ""
    Actor owner = MPN_State.Owner()      ; 0.25.0: наш владелец (алиас квеста; OwnerSync уже свёл его с Petplay)

    ; пометка владельца для промптов (ключ на самом актере)
    If owner != markedOwner
        If markedOwner
            StorageUtil.UnSetIntValue(markedOwner, MPN_State.KeyIsOwner())
            ; PETPLAY-AI (0.18.1): зеркало флагов видов (PublishKindFlags)
            ; прежнему владельцу не оставляем
            StorageUtil.UnSetIntValue(markedOwner, "MPN_CanScene")
            StorageUtil.UnSetIntValue(markedOwner, "MPN_CanErrand")
            StorageUtil.UnSetIntValue(markedOwner, "MPN_CanTrick")
            ; PETPLAY-AI (0.23.0): зеркало паузы (условие действий слоя) - тоже
            StorageUtil.UnSetIntValue(markedOwner, MPN_State.KeySuspend())
            ; PETPLAY-AI (0.28.0): зеркало "Petplay работает" - тоже
            StorageUtil.UnSetIntValue(markedOwner, MPN_State.KeyPetplay())
        EndIf
        If owner
            StorageUtil.SetIntValue(owner, MPN_State.KeyIsOwner(), 1)
        EndIf
        markedOwner = owner
    EndIf

    ; доставка отложенного нарратива по сделке (фаза пришла во время
    ; перемещения/меню).
    ; PETPLAY-AI (0.23.0): на паузе мода реплика не доставляется
    ; PETPLAY-AI (0.42.0): сам вынос - DeliverDealWord (о провале доходит и без
    ; правила в списке: оно закрыто)
    If d && wordDueDeal != ""
        DeliverDealWord(d, owner)
    EndIf

    ; PETPLAY-AI: барьер повторов (вкладка MCM "Owner Limits", ключ
    ; MPN_NoRepeat): последние N приказов владельца (записи истории
    ; "kind|what|время") публикуются списком "MPN_Barred" ("kind|what").
    ; Патч скрывает их из меню нейросети, действия честно отвергают.
    ; N = 0: список пуст, владелец свободен. Публикуем ДО меню - чтобы
    ; меню этого же тика уже видели барьер.
    Int noRepeat = StorageUtil.GetIntValue(None, "MPN_NoRepeat", 0)
    StorageUtil.StringListClear(None, "MPN_Barred")
    If noRepeat > 0
        Int hn = StorageUtil.StringListCount(None, "MPN_Hist")
        Int startAt = hn - noRepeat
        If startAt < 0
            startAt = 0
        EndIf
        Int hi = startAt
        While hi < hn
            String he = StorageUtil.StringListGet(None, "MPN_Hist", hi)
            Int hp1 = StringUtil.Find(he, "|")
            Int hp2 = StringUtil.Find(he, "|", hp1 + 1)
            If hp1 > 0 && hp2 > hp1
                StorageUtil.StringListAdd(None, "MPN_Barred", StringUtil.Substring(he, 0, hp1) + "|" + StringUtil.Substring(he, hp1 + 1, hp2 - hp1 - 1))
            EndIf
            hi += 1
        EndWhile
    EndIf

    ; PETPLAY-AI (0.23.4): связь, ранг, тон Petplay писались здесь ключами
    ; MPN_Bond / MPN_Rank / MPN_RankName / MPN_Tone / MPN_ToneName.
    ; PETPLAY-AI (0.33.0): bond - число ядра (MPN_State.Bond, ключ MPN_Bond,
    ; пишется при изменении); ранг и тон Petplay моду не нужны - не публикуются

    ; класс локации для фильтров меню (0 - город/дом/обычный интерьер,
    ; 1 - данж, 2 - wilderness). Публикуем ДО каталога - его читает ядро
    ; (правила данжа и смысла в MPN_Blocks). В данжах блокнуто всё (0.20.1;
    ; правило данжа), в wilderness скрыты городские ивенты.
    Int locClass = 0
    If MPN_InDungeon()
        locClass = 1
    ElseIf !PlayerRef.IsInInterior() && !InTownOrHome(d)
        locClass = 2
    EndIf
    StorageUtil.SetIntValue(None, "MPN_LocClass", locClass)

    ; PETPLAY-AI (0.16.0): страховка флага сцены - ядро читает его в каждом
    ; правиле блока (пока сцена идёт, не начинается ничего), приводим к факту
    ; ДО сборки статусов
    SyncSceneFlag()

    ; МЕНЮ ВЛАДЕЛЬЦА: общий бюджет выборки. Слайдер "The owner sees at most"
    ; (MPN_OfferCount) задаёт СУММАРНОЕ число позиций во всех трёх меню
    ; вместе (сделки+сцены+поручения) - распределение по категориям
    ; случайно: 5 может лечь как 5/0/0, 1/2/2 и т.д. Каталоги строят
    ; источники (MPN_*Catalog), правила блока и статусы - MPN_Blocks (ниже).
    Int offerN = StorageUtil.GetIntValue(None, "MPN_OfferCount", 12)
    ; PETPLAY-AI (0.38.0): тумблер визита к Ярлу (MPN_CourtAlways, категория
    ; ServitudeNet на Settings вкладки Petplay). Включён (ключа нет = включено -
    ; так вели себя списки до тумблера) - строка двора стоит вне выборки; выключен
    ; - идёт в общий жребий, как любая сцена. Читаем на каждой сборке
    Bool courtAlways = StorageUtil.GetIntValue(None, "MPN_CourtAlways", 1) == 1
    ; PETPLAY-AI (0.34.0): правила на питомце - Petplay и собственные правила
    ; ядра (SN_Rules) одной строкой. Причина пустого списка пишется после сборки
    ; статусов - ниже (решает и ядро: лимит, данж, свои правила)
    StorageUtil.SetStringValue(None, "MPN_Deals", RulesOnPetText(d))
    ; PETPLAY-AI (0.14.0): КАТАЛОГ -> СТАТУСЫ -> ВЫБОРКА (ядро, MPN_Blocks).
    ; Источники отдают КАТАЛОГ - строку "name|tags|code|text" по каждому
    ; своему ивенту, включая блокнутый: сделки/сцены/поручения MP - через
    ; фасады MPN_State (граница ядра), собственные сцены ядра - MPN_Scenes.
    ; Ядро добавляет свои правила (off/failed/dungeon/sense), пишет статус
    ; каждого ивента в список "MPN_Status" и выбирает скоуп только из
    ; доступных. Блокнутый в скоуп не попадает и действием отказывает.
    ; PETPLAY-AI (0.15.2): новый список собирается в свободном буфере (sk) и
    ; в конце становится живым (Commit) - читатели не видят его наполовину.
    ; "" = другая сборка ещё идёт: этот тик ничего не публикует.
    ; PETPLAY-AI (0.19.0): правила на питомце - список пула ДО сборки статусов:
    ; CoreBlock читает его на каждой строке правил (правило на питомце -
    ; код "active"; число строк - счётчик лимита MPN_MaxRules). Лимит решает
    ; только ядро; слайдер MP с 0.24.2 здесь не трогаем - его держит на 10
    ; ActivateAIMode. [MP PLUGIN SECTION]
    parts += " head " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()
    PublishRulesNow(d)
    String sk = MPN_Blocks.Begin()
    If sk == ""
        Return False
    EndIf
    ; PETPLAY-AI (0.36.3): номер этой сборки - по нему она узнаёт перед Finish
    ; и в Commit, не отобрали ли у неё дверь (см. MPN_Blocks.Begin)
    Int mine = MPN_Blocks.BuildId()
    ; заказ на новую выборку (кнопка MCM / панель): прошлая выборка больше
    ; не прилипает - SampleSticky увидит пустую и бросит кубики заново
    If StorageUtil.GetIntValue(None, "MPN_Resample", 0) == 1
        StorageUtil.UnSetIntValue(None, "MPN_Resample")
        StorageUtil.StringListClear(None, "MPN_SampleAll")
        StorageUtil.UnSetStringValue(None, "MPN_TriggerPin")     ; 0.37.2: новая выборка по просьбе игрока - закрепление «Trigger now» снимается
    EndIf
    ; PETPLAY-AI (0.18.0): один массив на ВИД - rule, scene, errand. Откуда
    ; событие, говорит не вид, а поле источника строки ("core" / "mp"): все
    ; сцены - плагина, ядра и визит к двору - лежат в одном массиве "scene".
    ; Аргументы AddKind слева направо: вид, каталог источника, участвует ли
    ; в выборке, буфер, источник. Последний - старый вид (буква до 0.18.0):
    ; пока у источника не стоит флаг переноса, AddKind перекладывает настройки
    ; игрока со старых ключей (MPN_Blocks.LegacyKind / MigrateKeys)
    parts += " rules on pet " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()
    MPN_Scenes scn = Self as MPN_Scenes
    If scn
        ; PETPLAY-AI (0.40.0): сцена ядра переименована ("A night on display" ->
        ; "A time on display", слово пользователя 24.12.2026). Один раз переносим
        ; "выключен", кулдауны и историю со старого имени - тот же приём, что у
        ; трюков ниже (отдельный флаг: флаг источника "core" на старых сейвах
        ; давно стоит)
        If StorageUtil.GetIntValue(None, "MPN_KeysMigrated|display", 0) == 0
            MPN_Blocks.MigrateKeys("scene", scn.SceneNightOldName(), "scene", scn.SceneNightName())
            MPN_Blocks.MigrateHistory("event", scn.SceneNightOldName(), scn.SceneNightName())
            StorageUtil.SetIntValue(None, "MPN_KeysMigrated|display", 1)
        EndIf
        MPN_Blocks.AddKind("scene", scn.SceneCatalog(), True, sk, "core", MPN_Blocks.LegacyKind("core", "o"))
        MPN_Blocks.KeysMigrated("core")
    EndIf
    parts += " core scenes " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()
    ; PETPLAY-AI (0.28.0): каталоги Mothra's Petplay, его строка двора и
    ; перенос его ключей - только когда он работает (mp); без него массивы
    ; rule / errand / trick пусты, а сценами владеет одно ядро
    ; PETPLAY-AI (0.34.0): собственные правила ядра (SN_Rules) - раньше Petplay:
    ; имя внутри вида общее, и правило, которое ядро ведёт само, из каталога
    ; Petplay уходит (WithoutCoreRules) - владельцу оно одно. Настройки игрока
    ; (выключено, кулдаун) лежат по "kind|name" - правило ядра под прежним именем
    ; наследует их у Petplay; переносятся и старые ключи (вид "d" до 0.18.0)
    ; PETPLAY-AI (0.36.0): каталоги - из кэша, пока панель открыта и с прошлой
    ; сборки ничего не менялось (ListsTouched / CatalogsStale снимают catValid);
    ; правила блока AddKind считает по строкам кэша заново.
    ; PETPLAY-AI (0.36.5): «массив != None» не пишем - компилятор превращает это в приведение
    ; None к типу массива; движок пишет «Cannot cast from None to String[]» и портит временную
    ; ячейку: все следующие присваивания в неё падают («Mismatched types … ::temp»), каталоги
    ; остаются пустыми - «owner sees: rules 0/0» (его логи 0.36.2-0.36.4, при всяком втором
    ; лёгком построении списков за одно открытие панели). «Массив есть» - проверкой истинности
    Bool haveCore = False
    If catRuleCore
        haveCore = True
    EndIf
    Bool haveMP = False
    If catRuleMP
        haveMP = True
    EndIf
    Bool reuse = light && catValid && haveCore && (!mp || haveMP)
    If !reuse
        catRuleCore = SN_Rules.Catalog()
    EndIf
    MPN_Blocks.AddKind("rule", catRuleCore, True, sk, "core", MPN_Blocks.LegacyKind("mp", "d"))
    parts += " core rules " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()
    If mp
        If !reuse
            catRuleMP = WithoutCoreRules(MPN_State.MPDealCatalog())
            catSceneMP = MPN_State.MPEventCatalog()
            catErrandMP = MPN_State.MPErrandCatalog()
            catTrickMP = MPN_State.MPTrickCatalog()
        EndIf
        MPN_Blocks.AddKind("rule", catRuleMP, True, sk, "mp", MPN_Blocks.LegacyKind("mp", "d"))
        MPN_Blocks.AddKind("scene", catSceneMP, True, sk, "mp", MPN_Blocks.LegacyKind("mp", "e"))
        MPN_Blocks.AddKind("errand", catErrandMP, True, sk, "mp", MPN_Blocks.LegacyKind("mp", "r"))
        ; PETPLAY-AI (0.21.0): трюки - разовые действия (в MP это мгновенные сделки,
        ; ids 28/29). Вид четвёртый. Настройка "выключен" переезжает со старого ключа
        ; правила ниже, отдельным проходом (LegacyKind("mp", "rule") нельзя -
        ; закрыл бы перенос сцен и поручений)
        MPN_Blocks.AddKind("trick", catTrickMP, True, sk, "mp")
        pc_PetQuests pq = MPN_State.PQ()
        If pq
            StorageUtil.SetStringValue(None, "MPN_ErrandText", pq.MPN_CurrentErrandText())
        EndIf
        parts += " mp lists " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
        ts = Utility.GetCurrentRealTime()
        ; court-материя текущего холда: незарегистрирован / пора коронации
        ; (двор - строка массива сцен; тумблер включён - вне выборки, см. ниже).
        ; PETPLAY-AI (0.14.1): строка двора стоит ДО PublishHistory (фильтр строки
        ; Lately сверяется со строками статуса двора - они уже должны существовать)
        ppc_customEvent09 j9 = d.JarlSlot()
        String court = ""
        String courtBlock = "place|there is no court here - this is decided inside the walls of a hold capital"
        If !MPN_State.LawsOn()
            ; PETPLAY-AI (0.32.0): законы и регистрация выключены (тумблер на Settings
            ; вкладки Petplay) - визита к двору нет; отказ владельцу - обычный
            courtBlock = "laws|laws and registration are switched off"
        ElseIf j9
            Int ch = j9.HoldHere()
            If ch >= 0
                If j9.CrownPending(ch)
                    court = "The Crown Pet pledge of " + j9.HoldName(ch) + " is due: your pet is its Thane and your registered pet - present them at its court to be crowned the Crown's own."
                    courtBlock = ""
                ElseIf !j9.IsRegistered(ch)
                    court = "Your pet is not registered in " + j9.HoldName(ch) + " yet - a visit to its court would enter them in its register."
                    courtBlock = ""
                Else
                    courtBlock = "busy|there is nothing to do at the court - your pet is registered there already"
                EndIf
            EndIf
        EndIf
        ; PETPLAY-AI (0.18.0): двор - строка массива сцен "Meeting with the Jarl"
        ; (источник "mp"). Отдельного блока промпта, отдельного действия и
        ; флага MPN_CourtOpen больше нет. PETPLAY-AI (0.38.0): тумблер визита к
        ; Ярлу решает, стоит ли строка вне выборки (courtAlways). Включён: пока в
        ; холде есть дело, строка доступна и сразу стоит в списке сцен владельца -
        ; так же, как прежде дело двора показывалось своим блоком. Выключен:
        ; строка идёт в общий жребий, как любая сцена (вне жребия её ставит только
        ; «Trigger now», 0.37.2). Без дела строка блокнута, и визит не стартует
        ; ни из списка, ни по памяти (кейс 12/07)
        String[] courtRows = Utility.CreateStringArray(1)
        String courtLine = ""
        If court != ""
            courtLine = "Meeting with the Jarl - " + court
        EndIf
        ; PETPLAY-AI (0.41.0): тег long - визит к Ярлу долгий (десятый в списке
        ; пользователя 25.12.2026; остальные девять - MPN_SceneLong патча).
        ; Строку двора собирает мост, теги держит здесь; town - пометка ядра
        courtRows[0] = MPN_Blocks.Row("Meeting with the Jarl", "town,long", courtBlock, courtLine)
        ; PETPLAY-AI (0.41.1): условия визита - строке "Conditions" карточки
        ; (слово пользователя 25.12.2026): слова его собственного отказа про
        ; место; ограничения по часам нет
        MPN_Blocks.Conditions("scene", "Meeting with the Jarl", "inside the walls of a hold capital")
        MPN_Blocks.AddKind("scene", courtRows, !courtAlways, sk, "mp", MPN_Blocks.LegacyKind("mp", "c"), "Court visit")
        ; перенос настроек MP сделан: все его каталоги (сделки, сцены, поручения,
        ; двор) обработаны в этой сборке. Ставим флаг, только когда все три
        ; квеста MP на месте - иначе его настройки переедут, когда он появится
        If d && MPN_State.Em() && MPN_State.PQ()
            MPN_Blocks.KeysMigrated("mp")
        EndIf
        ; PETPLAY-AI (0.21.0): до 0.21.0 трюки были правилами - их настройки
        ; ("выключен", кулдаун) лежат под ключом правила. Переносим один раз,
        ; после флага переноса MP (иначе повторялся бы каждый тик)
        If StorageUtil.GetIntValue(None, "MPN_KeysMigrated|tricks", 0) == 0 && catTrickMP
            String[] trickRows = catTrickMP
            Int ti = 0
            While ti < trickRows.Length
                MPN_Blocks.MigrateKeys("rule", "", "trick", MPN_Blocks.RowName(trickRows[ti]))
                ti += 1
            EndWhile
            StorageUtil.SetIntValue(None, "MPN_KeysMigrated|tricks", 1)
        EndIf
        ; PETPLAY-AI (0.40.0): переименование в списках владельца - трюк "Sex
        ; with your spouse" -> "Sex" (слово пользователя 24.12.2026). Один раз
        ; переносим "выключен", кулдауны и историю со старых имён; пары
        ; "старое|новое" держат сами источники (MPN_TrickRenames). Только когда
        ; оба квеста на месте - иначе переедет, когда появятся (как флаг "mp").
        ; PETPLAY-AI (0.41.0): сцен здесь больше нет - их перенос 0.40.0 (имя
        ; плагина -> имя с "(adultery)") не нужен: с 0.41.0 имя владельца и есть
        ; имя плагина, а сейвы 0.40.0-0.40.2 переносит блок renames3 ниже
        If StorageUtil.GetIntValue(None, "MPN_KeysMigrated|renames", 0) == 0 && d && MPN_State.Em()
            String[] tren = d.MPN_TrickRenames()
            Int rt = 0
            While rt < tren.Length
                MPN_Blocks.RenameEvent("trick", "trick", tren[rt])
                rt += 1
            EndWhile
            StorageUtil.SetIntValue(None, "MPN_KeysMigrated|renames", 1)
        EndIf
        ; PETPLAY-AI (0.40.2): ещё два переименования - правила Petplay
        ; "Carry your weight (sell yourself)" -> "Sell yourself" и
        ; "Humiliate yourself (towns)" -> "Humiliate yourself" (слово
        ; пользователя 25.12.2026). Тот же перенос, под НОВЫМ флагом: прежний
        ; уже стоит в его сейве. Пары держит сам патч (MPN_RuleRenames);
        ; только когда Petplay на месте - иначе переедет, когда появится
        If StorageUtil.GetIntValue(None, "MPN_KeysMigrated|renames2", 0) == 0 && d
            String[] rren = d.MPN_RuleRenames()
            Int rr = 0
            While rr < rren.Length
                MPN_Blocks.RenameEvent("rule", "deal", rren[rr])
                rr += 1
            EndWhile
            StorageUtil.SetIntValue(None, "MPN_KeysMigrated|renames2", 1)
        EndIf
        ; PETPLAY-AI (0.41.0): пометка "(adultery)" ушла из имён четырёх сцен
        ; (слово пользователя 25.12.2026: измену говорит тег на карточке) - их
        ; имена снова имена самого плагина. Перенос "выключен", кулдаунов и
        ; истории с прежних имён - под НОВЫМ флагом: флаг renames уже стоит в
        ; его сейве, под ним ничего бы не поехало. Пары "прежнее|нынешнее"
        ; держит патч (MPN_SceneRenames); только когда менеджер событий на
        ; месте - иначе переедет, когда появится. Вызов по прежнему имени всё
        ; равно находит сцену (MPN_EventByName)
        If StorageUtil.GetIntValue(None, "MPN_KeysMigrated|renames3", 0) == 0 && MPN_State.Em()
            pp_eventManager emr3 = MPN_State.Em()
            String[] sren3 = emr3.MPN_SceneRenames()
            Int rs3 = 0
            While rs3 < sren3.Length
                MPN_Blocks.RenameEvent("scene", "event", sren3[rs3])
                rs3 += 1
            EndWhile
            StorageUtil.SetIntValue(None, "MPN_KeysMigrated|renames3", 1)
        EndIf
    EndIf
    parts += " court " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()
    ; PETPLAY-AI (0.34.0): причина пустого списка правил - после сборки статусов.
    ; Petplay говорит "no rule usable", когда у него самого ничего нет, - а
    ; собственное правило ядра может быть доступно; тогда причины нет. Без
    ; Petplay причина одна - владелец не рядом (его "spouse not nearby" словами
    ; владельца)
    ; PETPLAY-AI (0.36.0): список прочитан и разобран ОДИН раз (MPN_Blocks.Unpack);
    ; все вопросы о нём ниже - по разобранному f и подсчёту t (Tally: вид * 4 +
    ; состояние; 0 = avail, 1 = blocked, 2 = scope, 3 = hidden). Прежде каждый
    ; вопрос был отдельным проходом по списку с чтением и разбором каждой
    ; строки - около 75 проходов на сборку, 5-7 секунд в полном профиле
    String[] f = MPN_Blocks.Unpack(sk)
    Int[] t = MPN_Blocks.Tally(f)
    Int ruleAvail = t[0]
    String why = ""
    If d
        why = d.MPN_WhyNoDealText()
        If StringUtil.Find(why, "no rule usable") >= 0 && ruleAvail > 0
            why = ""
        EndIf
    ElseIf owner && ruleAvail > 0 && !OwnerNearby(owner)
        why = "you are not with your pet right now"
    EndIf
    ; PETPLAY-AI (0.19.0): лимит ядра закрыл все правила - причина пустого
    ; списка владельца (строка "none: ..." в промпте) называет его, а не то,
    ; что нашёл MP. Мгновенные правила под лимит не попадают: пока хоть одно
    ; доступно, список не пуст и причина остаётся от MP
    If ruleAvail == 0 && MPN_Blocks.RulesOn() >= MPN_Blocks.MaxRules()
        why = "rule limit reached (" + MPN_Blocks.RulesOn() + "/" + MPN_Blocks.MaxRules() + ")"
    ; PETPLAY-AI (0.20.1): правило данжа блокнуло всё - причина пустого списка
    ; правил называет данж (иначе владелец видел бы просто пустой список)
    ElseIf ruleAvail == 0 && locClass == 1 && StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1
        why = "you are in a dungeon - nothing begins here until you leave"
    ; PETPLAY-AI (0.41.0): лимит девайсовых правил ("Maximum device rules" на
    ; Blocks) держит все оставшиеся правила - причина пустого списка называет
    ; его; после общего лимита и данжа
    ElseIf ruleAvail == 0 && MPN_Blocks.DeviceRulesOn() >= MPN_Blocks.MaxDeviceRules()
        why = "device rule limit reached (" + MPN_Blocks.DeviceRulesOn() + "/" + MPN_Blocks.MaxDeviceRules() + ")"
    EndIf
    StorageUtil.SetStringValue(None, "MPN_WhyNoDeal", why)
    ; PETPLAY-AI (0.14.0): флаги видов для eligibilityRules действий слоя:
    ; вид блокнут целиком - действие владельцу не показывается вовсе. Любой
    ; неблокнутый ивент вида (в скоупе, скрытый или ещё до выборки) открывает
    ; действие - скрытые владелец зовёт по имени
    ; PETPLAY-AI (0.36.0): сколько строк вида не блокнуто - из подсчёта t (виды: rule 0, scene 1, errand 2, trick 3)
    ; PETPLAY-AI (0.36.3): дверь у этой сборки отобрали - флаги видов ("какие действия владельцу предлагаются")
    ; она больше не пишет: их пишет та сборка, что держит дверь. Вторая проверка - перед Finish
    If !MPN_Blocks.Mine(mine)
        Return False
    EndIf
    PublishKindFlags(MPN_Blocks.Flag(t[4] + t[6] + t[7] > 0), MPN_Blocks.Flag(t[8] + t[10] + t[11] > 0), MPN_Blocks.Flag(t[12] + t[14] + t[15] > 0))
    ; PETPLAY-AI (0.28.0): флаг "Petplay работает" - на None и зеркалом на владельца
    PublishPetplayFlag()
    ; PETPLAY-AI (0.23.0): зеркало паузы - на актуального владельца (условие
    ; "MPN_Suspend == 0" в действиях слоя; см. MirrorSuspend)
    MirrorSuspend(owner)
    parts += " flags " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()
    ; PETPLAY-AI (0.24.4): строка двора ("Meeting with the Jarl"), стоящая вне
    ; выборки, занимает одно из N мест владельца: "The owner sees at most" считают
    ; и её (решение пользователя, вариант B). Блокнутая места не занимает.
    ; PETPLAY-AI (0.38.0): вне выборки строка стоит, только пока включён тумблер
    ; визита к Ярлу; выключенный отдаёт её в жребий - взятая жребием, она место
    ; и так занимает, как всякая строка выборки, и групп у способных не убавляет
    Bool courtIn = mp && courtAlways && MPN_Blocks.StateOf(f, "scene", "Meeting with the Jarl") == "scope"
    Int takeN = offerN
    If courtIn
        takeN = offerN - 1
    EndIf
    ; прилипчивая выборка из доступных (ключи "kind|name") - на случайные
    ; ивенты остаётся takeN мест (0 = в списках одна строка двора)
    ; PETPLAY-AI (0.36.3): дверь отобрали - и выборку эта сборка не пишет
    If !MPN_Blocks.Mine(mine)
        Return False
    EndIf
    String[] sample = Utility.CreateStringArray(0)
    If takeN > 0
        String[] pool = MPN_Blocks.AvailKeysOf(f)
        String[] prev = ReadSampleList("MPN_SampleAll")
        ; PETPLAY-AI (0.37.2): набор доступных изменился - прошлая выборка больше не держится, её бросят
        ; заново; вместе с ней уходит и закрепление «Trigger now» (см. DeliverTrigger)
        If StorageUtil.GetStringValue(None, "MPN_TriggerPin", "") != "" && !SampleHolds(prev, pool, takeN)
            StorageUtil.UnSetStringValue(None, "MPN_TriggerPin")
        EndIf
        sample = SampleSticky(pool, prev, takeN)
    EndIf
    ; PETPLAY-AI (0.20.2): гарантия «хотя бы одна сцена» (0.11.0, всегда
    ; включена, в панели не видна) заменена настройкой ядра MPN_OnePerGroup
    ; (тумблер Core) - OnePerGroup: хоть один ивент каждой группы
    If StorageUtil.GetIntValue(None, "MPN_OnePerGroup", 1) == 1
        sample = OnePerGroup(sample, f, takeN, courtIn, t)
    EndIf
    WriteSampleList("MPN_SampleAll", sample)
    ; доступленные из выборки - "scope", остальные доступные - "hidden".
    ; Витрины промпта: только то, что в скоупе; total = всё доступное. Ключи
    ; витрин не переименованы (их читают 0350, MCM и панель); виды - новые.
    ; PETPLAY-AI (0.36.0): отметка, меню всех четырёх видов, списки образцов
    ; и числа - ОДНИМ проходом по разобранному списку (MPN_Blocks.Finish; прежде
    ; - MarkScope и шестнадцать проходов Menu / Count / Lines). Возвращённый
    ; подсчёт - уже ПОСЛЕ отметки: его читает строка диагностики
    ; PETPLAY-AI (0.36.3): дверь у этой сборки отобрали - панель не стала ждать
    ; (MPN_Bridge.ServePanel вскрыла дверь и собрала списки другой сборкой).
    ; Меню владельца, счётчики и живой список эта сборка больше не пишет
    If !MPN_Blocks.Mine(mine)
        Return False
    EndIf
    Int[] after = MPN_Blocks.Finish(sk, f, sample)
    parts += " sample " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()

    ; PETPLAY-AI (0.42.0): публикации висящего нарушения (ключи
    ; MPN_OffensePending / MPN_LastOffense из долга Petplay) здесь больше нет -
    ; механики в моде нет; старые ключи снимает ActivateAIMode

    ; состояние питомца. PETPLAY-AI (0.28.0): без Petplay - нейтральные
    ; значения (возбуждение 0, слова о весе и настроении не нужны)
    Int moodDue = 0
    If d
        StorageUtil.SetIntValue(None, "MPN_PetArousal", d.PetArousal())
        StorageUtil.SetStringValue(None, "MPN_WeightStatus", d.WeightStatus())
        StorageUtil.SetStringValue(None, "MPN_ArousalStatus", d.ArousalStatus())
        ; пора ли слово владельцу о весе/возбуждении (1 = пора; решает нейросеть)
        If StringUtil.Find(d.WeightStatus(), "talk due") >= 0 || StringUtil.Find(d.ArousalStatus(), "talk due") >= 0
            moodDue = 1
        EndIf
    Else
        StorageUtil.SetIntValue(None, "MPN_PetArousal", 0)
        StorageUtil.SetStringValue(None, "MPN_WeightStatus", "")
        StorageUtil.SetStringValue(None, "MPN_ArousalStatus", "")
    EndIf
    StorageUtil.SetIntValue(None, "MPN_MoodDue", moodDue)

    ; события Petplay (в AI-режиме случайные отключены; статус на всякий случай).
    ; PETPLAY-AI (0.28.0): без Petplay идущей его сцены нет - ноль читает
    ; блок собственной сцены ядра (MPN_Scenes.SceneBlockReason)
    pp_eventManager em = MPN_State.Em()
    If em
        StorageUtil.SetIntValue(None, "MPN_EventRunning", em.eventRunning as Int)
        StorageUtil.SetStringValue(None, "MPN_EventName", d.RunningEventName())
    Else
        StorageUtil.SetIntValue(None, "MPN_EventRunning", 0)
        StorageUtil.SetStringValue(None, "MPN_EventName", "")
    EndIf
    parts += " pet state " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()

    ; законы холда: досье для промпта стражи (только текущий холд)
    PublishLaws(d)
    parts += " laws " + Tenths(Utility.GetCurrentRealTime() - ts) + ","
    ts = Utility.GetCurrentRealTime()

    ; история активностей владельца (для промпта и позыва: "что было
    ; недавно" - основа для разнообразия; с 0.14.1 блокнутое из неё
    ; отфильтровано, см. PublishHistory)
    PublishHistory(f)
    TraceSnapshot(after, MPN_Blocks.CodesOf(f))
    parts += " history " + Tenths(Utility.GetCurrentRealTime() - ts)
    snapParts = ":" + parts
    ; новый список статусов целиком собран - теперь он живой
    ; PETPLAY-AI (0.36.3): со своим номером - дверь отобрали, и Commit ничего не публикует
    MPN_Blocks.Commit(sk, mine)
    ; PETPLAY-AI (0.36.0): каталоги этой сборки верны, пока мир стоит с ними и
    ; ничего не поменялось - то есть пока открыта панель (лёгкая сборка на
    ; паузе возьмёт их готовыми). С закрытой панелью мир идёт - не верны
    MPN_UI uiEnd = Self as MPN_UI
    catValid = (light || !reuse) && uiEnd && uiEnd.IsOpen() && Utility.IsInMenuMode()
    Return True
EndFunction

; PETPLAY-AI (0.35.0): число секунд одной десятой - для замера сборки списков
; (PublishSnapshot -> snapParts); меньше нуля не бывает
String Function Tenths(Float s)
    Int v = (s * 10.0) as Int
    If v < 0
        v = 0
    EndIf
    Return ((v / 10) as String) + "." + ((v - (v / 10) * 10) as String)
EndFunction

; PETPLAY-AI (0.39.0): из каких разделов сложилась последняя сборка списков (snapParts - ": head 0.0,
; rules on pet 0.1, ..."). Читает открытие панели для строки "UI: open - rebuilt and sent in ... s":
; эта сборка идёт не из тика, и строки "snapshot slow" у неё нет. НЕ Global - читает член скрипта
String Function PartsOfBuild()
    Return snapParts
EndFunction

; PETPLAY-AI (0.16.0): страховка флага сцены (MPN_Blocks: "MPN_SceneOn").
; Ставят и снимают его сами сцены в момент старта и конца - ядро узнаёт тут
; же (крючки менеджера событий Pet Project, MPN_Scenes). Здесь только приводим
; флаг к факту, если он отстал: AI-режим выключили и включили посреди сцены
; (крючки работают только в AI-режиме), сцена кончилась нестандартно. Кулдауны
; отсюда НЕ стартуют - их пускает только честный конец сцены.
; [MP PLUGIN SECTION: читает менеджер событий Mothra's Petplay]
; [MP PLUGIN SECTION] PETPLAY-AI (0.19.0): правила на питомце - список пула
; (MPN_Blocks.RulesNowBegin / RulesNowAdd): по каждому занятому слоту MP -
; имя и статус двумя голосами. Игроку (панель): "Active - 5 h left",
; "Over - waiting for your owner's word", "Broken - report to your owner".
; Владельцу (отказ на повторный приказ) - те же слова, что в его строке
; "Rules on the pet" (MPN_DealsText). Фазы MP: 1 идёт, 2 истекло (ждёт слова;
; PETPLAY-AI (0.20.0): без вердикта "выдержано" - правило просто перестало
; действовать), 3 сорвано самим MP (ждёт слова; так рвутся только
; правила-задачи). Какой-то статус уйдёт - меняется только эта функция: ядро
; и страница панели знают лишь список.
; PETPLAY-AI (0.20.0): идущее правило, которое нарушается прямо сейчас
; (pc_DealsQuest.MPN_SlotViolated), попадает в список "нарушаемых"
; (MPN_Blocks.RulesViolatedAdd) - его читает CheckRuleViolations - и его
; статус получает пометку нарушения.
Function PublishRulesNow(pc_DealsQuest d)
    ; PETPLAY-AI (0.28.0): без Petplay правил на питомце нет - списки пустые
    ; (RulesOn = 0: лимит правил ядра честно видит ноль)
    MPN_Blocks.RulesNowBegin()
    MPN_Blocks.RulesViolatedBegin()
    ; PETPLAY-AI (0.37.0): проверка нарушений - в ядре: каждое идущее правило ядра спрашивается, как оно
    ; нарушается; впервые в случае ядро предупреждает игрока и просит разбудить мост через пять секунд -
    ; если питомец не исправится, следующая сборка поставит отметку и владелец узнаёт (SN_Rules.CheckBroken).
    ; До PublishOnPet: пометка "being violated" в статусе правила ставится по этому списку
    If SN_Rules.CheckBroken()
        violWake = Utility.GetCurrentRealTime() + SN_Rules.WarnDelay()
    EndIf
    ; PETPLAY-AI (0.34.0): собственные правила ядра - в тот же список пула
    ; (лимит, код "active", "Active rules" на панели) - с Petplay и без него
    SN_Rules.PublishOnPet()
    If !d
        Return
    EndIf
    d.Setup()                   ; слоты могут ещё не быть созданы в этом сеансе
    Int i = 0
    While i < d.MAX_SLOTS
        Int id = d.SlotDeal(i)
        If id > 0
            ; PETPLAY-AI (0.40.2): имя - какое видит владелец (MPN_RuleName), им
            ; записаны история, "выключен" и кулдауны правила
            String name = d.MPN_RuleName(id)
            String toPlayer = "Active - " + d.SlotText(i)
            String toOwner = "active, " + d.SlotText(i)
            Int phase = d.MPN_SlotPhase(i)
            If phase == 2
                toPlayer = "Over - waiting for your owner's word"
                toOwner = "no longer in effect, awaiting your word"
            ElseIf phase == 3
                toPlayer = "Broken - report to your owner"
                toOwner = "broken, awaiting your word"
            ElseIf d.MPN_SlotViolated(i)
                MPN_Blocks.RulesViolatedAdd(name)
                toPlayer = toPlayer + " - being violated"
                toOwner = toOwner + ", being violated right now"
            EndIf
            ; PETPLAY-AI (0.41.0): четвёртым - теги правила, как их называет сам
            ; плагин (MPN_DealTags): по тегу device ядро считает девайсовые
            ; правила; у правил Petplay такого тега нет с 0.34.2
            MPN_Blocks.RulesNowAdd(name, toPlayer, toOwner, d.MPN_DealTags(id))
        EndIf
        i += 1
    EndWhile
EndFunction

; PETPLAY-AI (0.34.0): строка "Rules on your pet right now" - правила Petplay
; (его текст) и собственные правила ядра (SN_Rules.DealsText) через "; ".
; Без Petplay - только наши
String Function RulesOnPetText(pc_DealsQuest d)
    String t = ""
    If d
        t = d.MPN_DealsText()
    EndIf
    String ours = SN_Rules.DealsText()
    If t != "" && ours != ""
        Return t + "; " + ours
    EndIf
    Return t + ours
EndFunction

; PETPLAY-AI (0.34.0): каталог правил Petplay без тех, что ядро теперь ведёт
; само: имя внутри вида общее - правило с занятым "kind|name" в статус всё
; равно не попало бы, но с лишней строкой в логе на каждой сборке. 0.34.2:
; спрашивает Replaces - знает и прежние имена Petplay (Vaginal piercing,
; Arm and leg cuffs), которые наши правила носят иначе
String[] Function WithoutCoreRules(String[] rows)
    String[] kept = Utility.CreateStringArray(0)
    Int i = 0
    While rows && i < rows.Length
        String nm = MPN_Blocks.RowName(rows[i])
        If nm == "" || !SN_Rules.Replaces(nm)
            kept = Utility.ResizeStringArray(kept, kept.Length + 1)
            kept[kept.Length - 1] = rows[i]
        EndIf
        i += 1
    EndWhile
    Return kept
EndFunction

Function SyncSceneFlag()
    Bool real = False
    String nm = ""
    pp_eventManager em = MPN_State.Em()
    If em && em.eventRunning
        real = True
        nm = StorageUtil.GetStringValue(None, "pc_eventName", "")
    EndIf
    MPN_Scenes scn = Self as MPN_Scenes
    Bool own = scn && scn.NightRunning()
    If own
        real = True
        nm = scn.SceneNightName()
    EndIf
    If real == MPN_Blocks.SceneOn()
        Return
    EndIf
    If real
        MPN_Blocks.SceneBegan(RunningSceneKey(nm, own), nm)
    Else
        MPN_Blocks.SceneEnded(False)
    EndIf
    Debug.Trace("[ServitudeNet] scene flag re-synced: " + real)
EndFunction

; PETPLAY-AI (0.16.0): ключ "kind|name" идущей сцены по её имени - для
; страховки флага (обычно ключ называет MPN_Actions в момент старта).
; Только ивент каталога владельца: сцена, начатая без его приказа (сцены
; брака, отладочный запуск), кулдаунов не запускает - ключ пустой.
; [MP PLUGIN SECTION: "Meeting with the Jarl" - событие Mothra's Petplay, в
; массиве сцен ему соответствует строка двора - та же связка, что
; в PublishHistory]
String Function RunningSceneKey(String name, Bool own)
    MPN_Scenes scn = Self as MPN_Scenes
    If own && scn
        Return "scene|" + scn.SceneNightName()
    EndIf
    ; PETPLAY-AI (0.18.0): все сцены - один вид "scene"; имя менеджера событий
    ; ("Meeting with the Jarl" у визита к двору) - оно же имя строки массива
    If MPN_Blocks.StatusHas("scene", name)
        Return "scene|" + name
    EndIf
    Return ""
EndFunction

; PETPLAY-AI (0.14.0, 0.18.1): флаги видов для eligibilityRules действий слоя
; (MPN_CanScene / MPN_CanErrand): вид блокнут целиком - SkyrimNet не предлагает
; владельцу это действие вовсе. Пишем на глобальную форму и ЗЕРКАЛОМ на
; актера-владельца: условия действий читают зеркало через "currentActor" - эта
; форма доказана в игре (условие MPN_IsOwner), а "none" в условии доказано
; только сравнением с нулём (примеры HWS). Глобальная копия - для шаблонов
; промптов и диагностики. Владельца нет (не успел определиться после загрузки)
; - пишем тому, кто помечен прошлой сессией, чтобы снять его старое зеркало.
Function PublishKindFlags(Int canScene, Int canErrand, Int canTrick)
    ; PETPLAY-AI (0.21.0): третий флаг - MPN_CanTrick (разовые действия, вид trick)
    StorageUtil.SetIntValue(None, "MPN_CanScene", canScene)
    StorageUtil.SetIntValue(None, "MPN_CanErrand", canErrand)
    StorageUtil.SetIntValue(None, "MPN_CanTrick", canTrick)
    Actor ow = MPN_State.Owner()
    If !ow
        ow = markedOwner
    EndIf
    If ow
        StorageUtil.SetIntValue(ow, "MPN_CanScene", canScene)
        StorageUtil.SetIntValue(ow, "MPN_CanErrand", canErrand)
        StorageUtil.SetIntValue(ow, "MPN_CanTrick", canTrick)
    EndIf
EndFunction

; PETPLAY-AI (0.15.2): диагностика одной строкой - что владелец увидит в
; списках после этой сборки. Пишется в Papyrus-лог, когда картина ИЗМЕНИЛАСЬ
; (после загрузки - всегда): по логу видно, были ли у владельца списки и что
; их опустошало. Пример: "rules 5/32, scenes 4/18, errands 1/4; out of the
; lists: 3 blocked (place 3), 41 not drawn; place class 0; actions offered:
; scene 1, errand 1".
; PETPLAY-AI (0.36.0): строка диагностики читает подсчёт после отметки (t:
; Tally или то, что вернул Finish) и коды блоков разобранного списка - без
; новых проходов по хранилищу
Function TraceSnapshot(Int[] t, String codes)
    ; PETPLAY-AI (0.18.1): флаги видов - ровно то, что читают условия действий
    ; слоя (зеркало на актере-владельце); нет владельца - нет и действий
    Int canScene = 0
    Int canErrand = 0
    Int canTrick = 0
    Actor ow = MPN_State.Owner()
    If ow
        canScene = StorageUtil.GetIntValue(ow, "MPN_CanScene", 0)
        canErrand = StorageUtil.GetIntValue(ow, "MPN_CanErrand", 0)
        canTrick = StorageUtil.GetIntValue(ow, "MPN_CanTrick", 0)
    EndIf
    Int blocked = 0
    Int notDrawn = 0
    Int k = 0
    While k < 4
        blocked += t[k * 4 + 1]
        notDrawn += t[k * 4 + 3]
        k += 1
    EndWhile
    String line = "rules " + StorageUtil.GetIntValue(None, "MPN_DealShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_DealTotal", 0) \
        + ", scenes " + StorageUtil.GetIntValue(None, "MPN_EventShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_EventTotal", 0) \
        + ", errands " + StorageUtil.GetIntValue(None, "MPN_ErrandShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_ErrandTotal", 0) \
        + ", tricks " + StorageUtil.GetIntValue(None, "MPN_TrickShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_TrickTotal", 0) \
        + "; out of the lists: " + blocked + " blocked (" + codes + "), " \
        + notDrawn + " not drawn; place class " + StorageUtil.GetIntValue(None, "MPN_LocClass", 0) \
        + "; actions offered: scene " + canScene + ", errand " + canErrand + ", trick " + canTrick
    If line != lastTrace
        lastTrace = line
        Debug.Trace("[ServitudeNet] owner sees: " + line)
    EndIf
EndFunction

; История недавних активностей: "the 'Walkies' scene (3 h ago), then the
; 'Gag' rule (1 h ago)". Пишут её NoteActivity в MPN_Actions (сделки, сцены,
; поручения); записи старше двух суток подрезаются. Пустая строка = истории нет.
; PETPLAY-AI (0.14.1): записи, чей ивент сейчас БЛОКНУТ, в строку не
; попадают (принцип пользователя: блокнутое нигде не показывается) - строка
; пустеет, и секция "Lately" в 0350 исчезает вовсе. Сам список истории
; "MPN_Hist" не трогается: окно повторов (MPN_Barred) строится из него,
; как прежде.
; PETPLAY-AI (0.36.0): f - разобранный список (MPN_Blocks.Unpack): блокнута
; ли запись, спрашивает BlockedIn - без прохода по хранилищу на каждую запись
Function PublishHistory(String[] f)
    Float now = Utility.GetCurrentGameTime()
    ; подрезаем устаревшие записи (старше 48 игровых часов) с головы списка
    Bool pruning = True
    While pruning && StorageUtil.StringListCount(None, "MPN_Hist") > 0
        Float at = HistAt(StorageUtil.StringListGet(None, "MPN_Hist", 0))
        If at > 0.0 && (now - at) * 24.0 > 48.0
            StorageUtil.StringListRemoveAt(None, "MPN_Hist", 0)
        Else
            pruning = False
        EndIf
    EndWhile
    ; собираем текст: от старых к новым, до 5 записей
    Int n = StorageUtil.StringListCount(None, "MPN_Hist")
    String t = ""
    Int shown = 0
    Int i = n - 1
    While i >= 0 && shown < 5
        String e = StorageUtil.StringListGet(None, "MPN_Hist", i)
        Int p1 = StringUtil.Find(e, "|")
        Int p2 = StringUtil.Find(e, "|", p1 + 1)
        If p1 > 0 && p2 > p1
            String kind = StringUtil.Substring(e, 0, p1)
            String what = StringUtil.Substring(e, p1 + 1, p2 - p1 - 1)
            ; PETPLAY-AI (0.14.1): принцип пользователя - блокнутое нигде не
            ; показывается: запись, чей ивент сейчас блокнут (окно повторов,
            ; занятый слот, не то место, фейл, выключено), в строку не
            ; попадает. Ивента нет в текущем каталоге (нет строки статуса -
            ; блок не подтверждён) - запись остаётся: исторический факт, не
            ; предложение. Слова истории - прежние (их читает патч MP):
            ; "deal" - правило, "event" - сцена, "errand" - поручение, "trick" -
            ; разовое действие (0.21.0). Визит
            ; к двору записан сценой "Meeting with the Jarl" - с 0.18.0 под
            ; этим же именем он стоит в массиве сцен, особого случая нет.
            Bool skip = False
            If kind == "deal"
                skip = MPN_Blocks.BlockedIn(f, "rule", what)
            ElseIf kind == "event"
                skip = MPN_Blocks.BlockedIn(f, "scene", what)
            ElseIf kind == "trick"
                skip = MPN_Blocks.BlockedIn(f, "trick", what)
            Else
                skip = MPN_Blocks.BlockedIn(f, "errand", what)
            EndIf
            If !skip
                Int tl = StringUtil.GetLength(e) - p2 - 1
                Float at = (StringUtil.Substring(e, p2 + 1, tl)) as Float
                String one = ""
                If kind == "deal"
                    one = "the '" + what + "' rule"
                ElseIf kind == "event"
                    one = "the '" + what + "' scene"
                ElseIf kind == "trick"
                    one = "the '" + what + "' trick"
                Else
                    one = "a " + what + " errand"
                EndIf
                Int hAgo = ((now - at) * 24.0) as Int
                If hAgo < 1
                    one = one + " (just now)"
                Else
                    one = one + " (" + hAgo + " h ago)"
                EndIf
                If t != ""
                    t = one + ", then " + t
                Else
                    t = one
                EndIf
                shown += 1
            EndIf
        EndIf
        i -= 1
    EndWhile
    StorageUtil.SetStringValue(None, "MPN_HistoryText", t)
EndFunction

; Время записи истории (третий элемент "kind|what|time"). 0.0 = не разобрано.
Float Function HistAt(String e)
    Int p1 = StringUtil.Find(e, "|")
    Int p2 = StringUtil.Find(e, "|", p1 + 1)
    If p1 <= 0 || p2 <= p1
        Return 0.0
    EndIf
    Return (StringUtil.Substring(e, p2 + 1, StringUtil.GetLength(e) - p2 - 1)) as Float
EndFunction

; ===========================================================================
; Выборка меню для промпта ("x из y"): мост показывает владельцу не весь
; пул, а случайную выборку до N позиций (N = MCM "Owner Limits",
; MPN_OfferCount). Выборка "прилипчивая": пока прошлые строки всё ещё
; валидны, она не тасуется заново - список в промпте не мерцает посреди
; разговора. Любое изменение пула (сделка встала в слот, слот освободился,
; сменился фильтр локации, сдвинулся слайдер) - новая выборка.
; ===========================================================================

; Пул + прошлая выборка + N -> до N случайных строк пула. Если прошлая
; выборка всё ещё валидна (размер совпал, каждая строка есть в пуле) -
; возвращаем её без изменений.
String[] Function SampleSticky(String[] pool, String[] prev, Int n)
    Int take = pool.Length
    If n > 0 && n < take
        take = n
    EndIf
    If SampleHolds(prev, pool, take)
        Return prev
    EndIf
    ; частичный тас Фишера-Йетса: первые take строк случайны
    Int j = 0
    Int i = 0
    While i < take
        j = Utility.RandomInt(i, pool.Length - 1)
        String tmp = pool[i]
        pool[i] = pool[j]
        pool[j] = tmp
        i += 1
    EndWhile
    Return Utility.ResizeStringArray(pool, take)
EndFunction

; PETPLAY-AI (0.37.2): та же проверка, что стояла в SampleSticky, - отдельно:
; прошлая выборка ещё держится (размер совпал, каждая строка есть в пуле)?
; Её спрашивает и сборка списков перед выборкой - изменился ли набор доступных
; (с ним уходит закрепление «Trigger now», см. DeliverTrigger)
Bool Function SampleHolds(String[] prev, String[] pool, Int take)
    If take <= 0 || prev.Length != take
        Return False
    EndIf
    Int i = 0
    While i < take
        If pool.Find(prev[i]) < 0
            Return False
        EndIf
        i += 1
    EndWhile
    Return True
EndFunction

; PETPLAY-AI (0.20.2): «хоть один ивент каждой группы» - настройка ядра
; MPN_OnePerGroup (тумблер Core, по умолчанию 1). Группы - виды rule / scene /
; errand (PETPLAY-AI (0.21.0): + trick). Каждая группа, в которой есть хоть
; один доступный ивент, получает
; в выборке владельца один из них: если выборка его не взяла - случайная
; позиция, чей вид представлен больше одного раза, заменяется на случайный
; доступный ивент группы (выборка всегда полная: неполная содержит весь пул).
; Лимит выборки меньше числа таких групп (MPN_OfferCount) - правило не
; применяется ЦЕЛИКОМ (решение пользователя): выборка остаётся случайной.
; Заменили гарантию «хотя бы одна сцена» (0.11.0) - она была всегда включена
; и в панели не видна. Прилипчивость: вставленный ивент записывается в прошлую
; выборку, поэтому SampleSticky его не перетасовывает.
; PETPLAY-AI (0.24.4): seats - мест в выборке (лимит без строки двора,
; когда та стоит в списках вне выборки - тумблер визита включён, 0.38.0);
; courtIn - строка двора в списках вне выборки: группу
; scene уже представляет она, в подсчёт способных групп та не входит.
; PETPLAY-AI (0.36.0): f - список, разобранный один раз (MPN_Blocks.Unpack);
; t - его подсчёт до выборки (Tally). В группе есть доступный ивент, когда
; t[вид * 4] больше нуля, - прежде на каждую группу заводился отдельный
; проход по хранилищу (AvailKeys), восемь за сборку
String[] Function OnePerGroup(String[] sample, String[] f, Int seats, Bool courtIn, Int[] t)
    ; группы, в которых есть хоть один доступный ивент
    Int able = 0
    Int c = 0
    While c < 4
        If !(courtIn && c == 1) && t[c * 4] > 0
            able += 1
        EndIf
        c += 1
    EndWhile
    ; групп больше, чем мест в выборке, или выборка пуста - правило не действует
    If able == 0 || able > seats || sample.Length == 0
        Return sample
    EndIf
    c = 0
    While c < 4
        String k = KindWord(c)
        If t[c * 4] > 0 && !(courtIn && c == 1) && CountKind(sample, k) == 0
            String[] av = MPN_Blocks.AvailKeysOf(f, k)
            ; страховка от пустого списка (по подсчёту выше не бывает)
            If av.Length == 0
                Return sample
            EndIf
            ; позиции, чей вид встречается больше одного раза - их можно уступить
            Int spare = 0
            Int i = 0
            While i < sample.Length
                If CountKind(sample, MPN_Blocks.Field(sample[i], 0)) > 1
                    spare += 1
                EndIf
                i += 1
            EndWhile
            ; страховка от пустого списка (по рассуждению выше не бывает)
            If spare == 0
                Return sample
            EndIf
            Int want = Utility.RandomInt(0, spare - 1)
            i = 0
            While i < sample.Length
                If CountKind(sample, MPN_Blocks.Field(sample[i], 0)) > 1
                    If want == 0
                        sample[i] = av[Utility.RandomInt(0, av.Length - 1)]
                        i = sample.Length
                    Else
                        want -= 1
                    EndIf
                EndIf
                i += 1
            EndWhile
        EndIf
        c += 1
    EndWhile
    Return sample
EndFunction

; Слово вида по его номеру в подсчёте (0.36.0): 0 rule, 1 scene, 2 errand, 3 trick
String Function KindWord(Int c)
    If c == 0
        Return "rule"
    ElseIf c == 1
        Return "scene"
    ElseIf c == 2
        Return "errand"
    EndIf
    Return "trick"
EndFunction

; Сколько строк выборки принадлежит виду
Int Function CountKind(String[] sample, String kind)
    Int n = 0
    Int i = 0
    While i < sample.Length
        If MPN_Blocks.Field(sample[i], 0) == kind
            n += 1
        EndIf
        i += 1
    EndWhile
    Return n
EndFunction

String[] Function ReadSampleList(String key)
    Int n = StorageUtil.StringListCount(None, key)
    String[] a = Utility.CreateStringArray(n)
    Int i = 0
    While i < n
        a[i] = StorageUtil.StringListGet(None, key, i)
        i += 1
    EndWhile
    Return a
EndFunction

Function WriteSampleList(String key, String[] a)
    StorageUtil.StringListClear(None, key)
    Int i = 0
    While i < a.Length
        StorageUtil.StringListAdd(None, key, a[i])
        i += 1
    EndWhile
EndFunction

; PETPLAY-AI (0.38.0): кнопка «Redraw what the owner sees» (подвкладка View
; вкладки Core; до 0.23.6 - дебаг-кнопка MCM «What the Owner Sees» → Redraw):
; принудительная
; перегенерация выборки. Прилипчивость живёт в списке MPN_SampleAll -
; чистим его и пересобираем снапшот: SampleSticky увидит пустую прошлую
; выборку и бросит кубики заново по текущим пулам (локация, барьер
; повторов, слайдер - как есть). Владельцу о перегенерации не сообщаем:
; это те же данные, следующий промпт просто покажет новую витрину.
Function MPN_Resample()
    MPN_MarkResample()
    PublishSnapshot()
EndFunction

; PETPLAY-AI (0.15.2): только заказ на новую выборку, без пересборки сейчас -
; её выполнит ближайший тик моста. Для панели Magelight: с 0.36.0 тик
; просыпается сразу (MPN_UI будит его после команды) и собранная выборка
; уходит открытой панели; прежде пересборка шла только после закрытия панели.
Function MPN_MarkResample()
    StorageUtil.SetIntValue(None, "MPN_Resample", 1)
EndFunction

; PETPLAY-AI (0.14.0): пересобрать статусы и скоуп сейчас, не дожидаясь
; тика (кнопка MCM "Re-enable failed scenes") - тот же тик делает это каждые
; 10 секунд, меню хочет видеть результат сразу.
Function MPN_RefreshStatus()
    PublishSnapshot()
EndFunction

; Досье законов для стражи: класс игрока в текущем холде и действующие
; запреты (bounty > 0). Пустая строка = вне столиц (законов нет).
; Механику (crime gold, арест) это не трогает - только информация для LLM.
Function PublishLaws(pc_DealsQuest d)
    StorageUtil.SetStringValue(None, "MPN_LawsText", "")
    StorageUtil.SetStringValue(None, "MPN_LawsNow", "outside the hold capitals")
    ; PETPLAY-AI (0.28.0): без Petplay законов и двора нет - остаётся пустое
    ; досье (промпт стражи закрыт по флагу MPN_Petplay)
    ; PETPLAY-AI (0.32.0): законы и регистрация выключены - то же: владельцу и
    ; страже ничего о законах текущего холда не идёт
    If !d || !MPN_State.LawsOn()
        Return
    EndIf
    ppc_customEvent09 j = d.JarlSlot()
    If !j
        Return
    EndIf
    Int h = j.HoldHere()
    If h < 0
        Return
    EndIf
    StorageUtil.SetStringValue(None, "MPN_LawsNow", j.HoldName(h) + ": " + j.ClassName(h))
    String pet = MPN_State.PetName()
    String town = j.HoldName(h)
    If j.IsCrownPet(h)
        StorageUtil.SetStringValue(None, "MPN_LawsText", pet + " is the Crown Pet of " + town + ": whatever a pet may do, nothing is a crime for them here.")
        Return
    EndIf
    Bool isPet = j.IsPetIn(h)
    d.SetupLaws()      ; массивы наград могли ещё не инициализироваться
    String laws = ""
    Int c = 0
    While c < 7
        Int b = d.PersonBounty[c]
        If isPet
            b = d.PetBounty[c]
        EndIf
        If c == 6 && isPet && SN_Collar.Choice() <= 0
            ; PETPLAY-AI (0.28.1): "No collar" в Devices - ошейника нет по выбору игрока; закон "Out of your collar" не показываем
            b = 0
        EndIf
        If b > 0
            If laws != ""
                laws = laws + ", "
            EndIf
            laws = laws + d.CrimeName(c, isPet)
        EndIf
        c += 1
    EndWhile
    ; PNO-закон (Laws page показывает его только при установленном Private Needs)
    If pc_PNO.Installed()
        Int bPee = d.PeeBountyPerson
        If isPet
            bPee = d.PeeBountyPet
        EndIf
        If bPee > 0
            If laws != ""
                laws = laws + ", "
            EndIf
            laws = laws + "Relieving yourself in public"
        EndIf
    EndIf
    String t = pet + " is a registered pet of " + town + "."
    If !isPet
        ; PETPLAY-AI (0.10.1): "Person" - НЕ пожалованный статус с полными
        ; правами, а отсутствие записи в реестре (класс по умолчанию для
        ; всех незарегистрированных). LLM владельца читала его как "у
        ; питомца тут права, цеплять нельзя" (кейс 12/07: "you're a person
        ; of Markarth - no register, no chains") - подаём как "ещё не в
        ; реестре": свободы питомца НЕ действуют, пока не представишь двор.
        ; Текст нейтрален: то же досье читает стража (0355).
        t = pet + " is not entered in the court's register of " + town + " - there they count as a Person, not a pet: none of a pet's freedoms apply to them until they are presented at court and registered."
    EndIf
    If laws == ""
        If isPet
            t = t + " No petplay laws apply to them here."
        Else
            t = t + " No petplay laws bind them here either."
        EndIf
    ElseIf isPet
        t = t + " Forbidden for a pet in " + town + ": " + laws + "."
    Else
        t = t + " Like anyone unregistered, they are forbidden in " + town + ": " + laws + "."
    EndIf
    StorageUtil.SetStringValue(None, "MPN_LawsText", t)
EndFunction

; ===========================================================================
; Инициатива владельца (MCM: "позыв" раз в N игровых часов, 0 = выкл)
;
; LLM владельца думает только в момент разговора; в AI-режиме случайные
; офферы замолкают, и без подталкивания владелец ничего не "захочет" сам.
; Раз в заданный интервал мост посылает владельцу DirectNarration-позыв:
; он обязан отреагировать - и сам решает, что делать (сделка, сцена, слова
; или ничего). Таймер сбрасывается и любым действием владельца (MPN_Actions
; пишет MPN_LastOwnerAct), чтобы не дёргать его сразу после решения.
; ===========================================================================

; Данж ли вокруг игрока: интерьер с ванильным ключевиком LocTypeDungeon
; (пещеры, руины, шахты, форты). Wilderness и внешние зоны - не данж; у
; интерьера без локации (редкость) - консервативный ответ "не данж".
Bool Function MPN_InDungeon()
    Cell c = PlayerRef.GetParentCell()
    If !c || !c.IsInterior()
        Return False
    EndIf
    Keyword kwD = MPN_State.DungeonKW()
    Location loc = PlayerRef.GetCurrentLocation()
    Return kwD != None && loc != None && loc.HasKeyword(kwD)
EndFunction

; «Город или дом» без Mothra's Petplay (0.28.0) - для класса локации: снаружи
; и не город/дом = wilderness (городские ивенты скрыты правилом смысла). У
; Petplay проверка его же (pc_DealsQuest.InCityOrHome: его списки столиц и
; нор, квест двора); здесь - ванильные ключевые слова самой локации: город,
; городок, дом игрока, таверна. Базовые FormID сверенены по байтам Skyrim.esm
; (2026-12-18); заполнения одноимённых свойств в MothrasPetplay.esp - те же.
Bool Function MPN_TownKW(Location loc)
    If !loc
        Return False
    EndIf
    Keyword kCity = Game.GetFormFromFile(0x00013168, "Skyrim.esm") as Keyword    ; LocTypeCity
    Keyword kTown = Game.GetFormFromFile(0x00013166, "Skyrim.esm") as Keyword    ; LocTypeTown
    Keyword kHome = Game.GetFormFromFile(0x000FC1A3, "Skyrim.esm") as Keyword    ; LocTypePlayerHouse
    Keyword kInn = Game.GetFormFromFile(0x0001CB87, "Skyrim.esm") as Keyword     ; LocTypeInn
    Return (kCity && loc.HasKeyword(kCity)) || (kTown && loc.HasKeyword(kTown)) || (kHome && loc.HasKeyword(kHome)) || (kInn && loc.HasKeyword(kInn))
EndFunction

Bool Function MPN_InTownOrHome()
    Location loc = PlayerRef.GetCurrentLocation()
    If !loc
        Return False
    EndIf
    If MPN_TownKW(loc)
        Return True
    EndIf
    ; на уровень выше: таверна или магазин лежит в своём городе (родителя
    ; даёт Papyrus Extender - у SKSE такой функции нет)
    Return MPN_TownKW(PO3_SKSEFunctions.GetParentLocation(loc))
EndFunction

; Класс локации спрашивает «город или дом» у Petplay, когда он работает, и
; у собственной проверки - когда нет (0.28.0).
Bool Function InTownOrHome(pc_DealsQuest d)
    If d
        Return d.InCityOrHome()
    EndIf
    Return MPN_InTownOrHome()
EndFunction

; Владелец рядом? (0.28.0 - для позыва без Petplay.) Логика та же, что у
; pp_eventManager.isSpouseNearby: расстояние не больше 4000, а если оба в
; интерьерах - обязательно одна клетка.
Bool Function OwnerNearby(Actor owner)
    If !owner
        Return False
    EndIf
    Cell here = PlayerRef.GetParentCell()
    Cell there = owner.GetParentCell()
    If here && here.IsInterior() && there && there.IsInterior() && here != there
        Return False
    EndIf
    Return PlayerRef.GetDistance(owner) <= 4000.0
EndFunction

Function CheckOwnerInitiative()
    ; PETPLAY-AI (0.23.0): на паузе мода позывов владельцу нет
    If !aiActive || MPN_State.IsSuspended()
        Return
    EndIf
    Float hours = StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0)
    If hours <= 0.0
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner || !NarrationReady(owner)
        Return
    EndIf
    If owner.IsInCombat() || PlayerRef.IsInCombat() || owner.IsInDialogueWithPlayer()
        Return
    EndIf
    ; PETPLAY-AI (0.20.1): отдельной тишины в данжах ("Quiet in dungeons") нет -
    ; в данже блокнуто всё, списки владельца пусты и позыв не приходит сам
    ; (шлюз "предложить нечего" ниже)
    Float now = Utility.GetCurrentGameTime()
    Float last = StorageUtil.GetFloatValue(None, "MPN_LastOwnerAct", -1.0)
    If last > 0.0 && now - last < hours / 24.0
        Return
    EndIf
    ; PETPLAY-AI (0.28.0): проверки Petplay - когда он работает; без него
    ; сцены Petplay идущей не бывает, а "владелец рядом" решает своя проверка
    ; (OwnerNearby).
    ; PETPLAY-AI (0.34.0): истёкшее правило ждёт слова владельца - Petplay или
    ; собственное (ядро): там свой механизм, позыв не нужен.
    ; PETPLAY-AI (0.42.0): шлюза "висящее нарушение" нет - механики в моде нет
    pc_DealsQuest dw = MPN_State.Deals()
    If StringUtil.Find(RulesOnPetText(dw), "awaiting your word") >= 0
        Return
    EndIf
    Bool near = False
    If MPReady()
        pc_DealsQuest d = MPN_State.Deals()
        pp_eventManager em = MPN_State.Em()
        If !d || !em
            Return
        EndIf
        ; сцена идёт - там свой механизм, позыв не нужен
        If em.eventRunning
            Return
        EndIf
        near = em.isSpouseNearby()
    Else
        near = OwnerNearby(owner)
    EndIf
    If !near
        Return
    EndIf
    ; предложить нечего - не дёргаем (сделки, события или поручения)
    If StorageUtil.GetStringValue(None, "MPN_DealMenu", "") == "" && StorageUtil.GetStringValue(None, "MPN_EventMenu", "") == "" && StorageUtil.GetStringValue(None, "MPN_ErrandMenu", "") == "" && StorageUtil.GetStringValue(None, "MPN_TrickMenu", "") == ""
        Return
    EndIf
    SendInitiativeNudge(owner)
EndFunction

; Сам "позыв": адресован владельцу, стилизован под его собственные мысли -
; решение (что именно делать - или ничего) остаётся за персонажем.
; PETPLAY-AI (0.20.3): тексты переписаны пользователем - прежние были слишком
; общие, новые склоняют владельца к действию. Прежние три (до 0.20.3),
; закомментированы по его просьбе:
;     Your eyes wander to <pet>. It has been quiet between you two for a while now. If you want something from your pet - a scene, a rule, an errand, or just an order spoken aloud - this is the moment to decide it and say so.
;     You catch yourself watching <pet> again. An owner's mind wanders to ideas: something to keep the pet busy, a little scene, a new rule or an errand to run. You are the one who decides here - so decide, and speak.
;     <pet> is right there, attentive, waiting on your mood as a good pet should. It is your place to give your pet something to do or think about - whatever fits you right now.
; PETPLAY-AI (0.20.4): одна фраза на все три текста - «влечение в нашу
; сторону» (решение пользователя): без неё владелец начинает «что-то», но не
; обязательно через наш мод. Хвост дословно его.
Function SendInitiativeNudge(Actor owner)
    StorageUtil.SetFloatValue(None, "MPN_LastOwnerAct", Utility.GetCurrentGameTime())
    String pet = MPN_State.PetName()
    Int v = Utility.RandomInt(0, 2)
    String text = ""
    If v == 0
        text = "You're getting bored. Maybe it's time to do something fun to your pet."
    ElseIf v == 1
        text = "You have so many kinky ideas, you want at least one of them to happen. " + pet + " should take it like a good bitch."
    Else
        text = "Maybe " + pet + "'s life is too easy? Time to do something to them and watch them struggle."
    EndIf
    text = text + " Maybe it's time for a ServitudeNet Action?"
    ; Разнообразие решает настройка игрока ("Owner Limits" в MCM): барьер
    ; повторов механический - запрещённое в меню владельца просто не
    ; попадает, поэтому позыв чистый: мысль о желании, без свалки истории.
    SkyrimNetApi.DirectNarration(text, owner, PlayerRef)
EndFunction

; MCM (debug): подтолкнуть владельца прямо сейчас, не дожидаясь интервала.
; MCM - это меню: произнести позыв (DirectNarration) из меню нельзя, поэтому
; кнопка не отправляет, а ВООРУЖАЕТ позыв - его доставит первый тик моста
; после закрытия меню (см. OnUpdate). 0.6.6 и раньше кнопка отказывала
; "the owner is not around" прямо из открытого MCM - владелец был рядом.
Function TestNudge()
    If !aiActive
        Debug.Notification("[ServitudeNet] AI mode is off.")
        Return
    EndIf
    ; PETPLAY-AI (0.23.0): на паузе мода владельцу ничего не идёт
    If MPN_State.IsSuspended()
        Debug.Notification("[ServitudeNet] The mod is suspended.")
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Debug.Notification("[ServitudeNet] You have no owner right now.")
        Return
    EndIf
    If NarrationReady(owner) && !owner.IsInCombat() && !PlayerRef.IsInCombat()
        SendInitiativeNudge(owner)
        Debug.Notification("[ServitudeNet] Urge sent - watch the owner.")
        Return
    EndIf
    nudgePending = True
    nudgeArmedRT = Utility.GetCurrentRealTime()
    Debug.Notification("[ServitudeNet] Urge armed - it will arrive once you close this menu.")
EndFunction

; ===========================================================================
; Вызов ивента руками (0.16.2): кнопка "Trigger now" на карточке ивента в панели
;
; Для проверки кулдаунов и блоков игрок пишет в SkyrimNet прямую наррацию
; вроде "Lydia decides to start a Delivery errand." - кнопка делает то
; же самое: владельцу уходит DirectNarration "владелец решает начать
; <ивент>", а что делать, решает его LLM через своё обычное действие. Все
; блоки работают как в игре: ивент на своём кулдауне (или выключен) -
; действие отказывает владельцу тем же текстом; при глобальном кулдауне и
; идущей сцене действий сцен, поручений и двора у владельца нет - он
; отвечает своими словами.
;
; Панель - это меню: наррация доходит только при закрытом меню, поэтому
; кнопка ВООРУЖАЕТ вызов (MPN_ArmTrigger), панель закрывается, а доставляет
; первый тик после закрытия (OnUpdate) - тот же порядок, что у позыва из MCM.
; ===========================================================================

; Игрок нажал "Trigger now" в карточке (MPN_UI). False - в AI-режиме
; владельцу никто не решает, вызвать нечего.
Bool Function MPN_ArmTrigger(String kind, String name)
    ; 0.23.0: на паузе мода вызывать нечего - все ивенты блокнуты
    If !aiActive || MPN_State.IsSuspended() || kind == "" || name == ""
        Return False
    EndIf
    ; PETPLAY-AI (0.35.0): место для ожидания одно - новый вызов затирает
    ; ждавший (прогон пользователя 20.12: StraitJacket ждал мира и молча ушёл
    ; под нажатый Delivery); игроку - строка на экран
    If triggerPending
        Debug.Notification("[ServitudeNet] '" + triggerName + "' was still waiting to start and is dropped.")
    EndIf
    triggerKind = kind
    triggerName = name
    triggerPending = True
    triggerPinned = False     ; 0.37.2: новое нажатие - своё закрепление, если ивент вне выборки
    triggerArmedRT = Utility.GetCurrentRealTime()
    Debug.Trace("[ServitudeNet] trigger armed: " + kind + "|" + name)
    RegisterForSingleUpdate(0.5)     ; 0.35.0: мост просыпается сразу, а не в ближайший десятисекундный тик
    Return True
EndFunction

; PETPLAY-AI (0.35.0): вызов из панели ("Trigger now") - одним местом.
; early = True стоит в начале тика, до сборки списков: она бывает долгой (в
; полном профиле с Petplay - 6-8 с с закрытой панелью, 24-48 с в меню), и вызов
; ждал её (прогон пользователя 20.12: нажатие в 10:52:26, ушло в 10:53:18).
; До сборки вызов уходит только владельцу, у которого действие уже доступно
; нейросети (OwnerKnowsTrigger: метку и флаг вида пишет прошлая сборка); только
; что выбранному владельцу - после сборки, как прежде. Второй заход (ранний
; или поздний) уже ничего не делает: вызов один.
; Игроку на экран - когда вызов пропал: владельца нет (до 0.35.0 - молча)
Function DeliverTrigger(Bool early)
    If !triggerPending
        Return
    EndIf
    Actor trigOwner = MPN_State.Owner()
    If !trigOwner
        triggerPending = False
        triggerPinned = False
        Debug.Trace("[ServitudeNet] trigger dropped - no owner: " + triggerKind + "|" + triggerName)
        Debug.Notification("[ServitudeNet] No owner yet - choose an owner first.")
    ElseIf NarrationReady(trigOwner)
        If early && !OwnerKnowsTrigger(trigOwner, triggerKind)
            Return
        EndIf
        ; PETPLAY-AI (0.37.2): ивент доступен, но не попал в выборку владельца («Not drawn
        ; this time»). Наррация уходила, а в списке владельца его не было - и модель
        ; отвечала словами без строки действия (прогон пользователя 21.12). Теперь вызов
        ; закрепляет ивент (ключ MPN_TriggerPin - одна запись хранилища, её сборка не
        ; перебьёт) и ЖДЁТ сборки списков: та ставит строку в витрину вида (MPN_Blocks.
        ; Finish) - «N of M» на единицу больше, - и поздний заход шлёт наррацию владельцу,
        ; у которого ивент уже в списке. Сам вызов витрины не пишет: их пишет сборка, а
        ; две записи в один список из двух стеков - задвоение. Сборка ещё не применила
        ; закрепление (другая сборка держала дверь) - ждём следующего тика (NextTick:
        ; секунда), пока закрепление наше; дольше трёх минут - шлём как есть. Сборка
        ; сняла закрепление (ивент за это время стал недоступен) - шлём как прежде:
        ; действие откажет владельцу своим текстом
        String pin = triggerKind + "|" + triggerName
        String rowState = MPN_Blocks.StateOf(MPN_Blocks.Unpack(), triggerKind, triggerName)
        Bool mine = StorageUtil.GetStringValue(None, "MPN_TriggerPin", "") == pin
        If !triggerPinned && rowState == "hidden"
            triggerPinned = True
            mine = True
            StorageUtil.SetStringValue(None, "MPN_TriggerPin", pin)
            Debug.Trace("[ServitudeNet] trigger pinned - not in the owner's lists, it waits for the next build: " + triggerKind + "|" + triggerName)
            Return
        ElseIf triggerPinned && mine && rowState != "scope" && Utility.GetCurrentRealTime() - triggerArmedRT <= 180.0
            Return
        EndIf
        triggerPending = False
        triggerPinned = False
        String note = ""
        If mine && rowState == "scope"
            note = " - put into the owner's list"
        EndIf
        Int trigResult = SkyrimNetApi.DirectNarration(TriggerText(triggerKind, triggerName, trigOwner, MPN_State.PetName()), trigOwner, PlayerRef)
        Debug.Trace("[ServitudeNet] trigger sent (" + trigResult + "): " + triggerKind + "|" + triggerName + note)
    ElseIf Utility.GetCurrentRealTime() - triggerArmedRT > 180.0
        triggerPending = False     ; не зависаем: мир так и не стал готов
        triggerPinned = False
        Debug.Trace("[ServitudeNet] trigger dropped - the world never became ready: " + triggerKind + "|" + triggerName)
    EndIf
EndFunction

; PETPLAY-AI (0.35.0): действие этого вызова уже доступно нейросети у
; владельца? Метка владельца (условие всех наших действий) и, для сцены,
; поручения и трюка, флаг вида - их пишет сборка списков (метка - в начале
; PublishSnapshot, флаги - PublishKindFlags; при загрузке флаги обнулены до
; первой сборки). Правило флага вида не имеет - только метка
Bool Function OwnerKnowsTrigger(Actor trigOwner, String kind)
    If StorageUtil.GetIntValue(trigOwner, MPN_State.KeyIsOwner(), 0) != 1
        Return False
    EndIf
    String flag = ""
    If kind == "scene"
        flag = "MPN_CanScene"
    ElseIf kind == "errand"
        flag = "MPN_CanErrand"
    ElseIf kind == "trick"
        flag = "MPN_CanTrick"
    EndIf
    If flag != "" && StorageUtil.GetIntValue(trigOwner, flag, 0) != 1
        Return False
    EndIf
    Return True
EndFunction

; Сама фраза - третьим лицом, как её пишет игрок от руки. Имя ивента - то,
; что владелец видит в своих списках.
; PETPLAY-AI (0.21.1): фраза называет действие мода в скобках - mod знает вид
; и имя точно, а модель по одной фразе выбирала чужое действие (кейс: на
; трюке «Solo show» вызвала ServitudeNetScene и получила отказ). Фразы
; отладочные («Trigger now»), в живой игре их нет.
String Function TriggerText(String kind, String name, Actor owner, String pet)
    String who = owner.GetDisplayName()
    If kind == "rule"
        Return who + " decides to set the '" + name + "' rule for " + pet + " (ServitudeNetRule)."
    ElseIf kind == "errand"
        Return who + " decides to send " + pet + " on the '" + name + "' errand (ServitudeNetErrand)."
    ElseIf kind == "trick"
        Return who + " decides to have " + pet + " do the '" + name + "' trick (ServitudeNetTrick)."
    EndIf
    Return who + " decides to start the '" + name + "' scene with " + pet + " (ServitudeNetScene)."
EndFunction

; ===========================================================================
; --- MP PLUGIN SECTION (0.25.0): ВЫБОР ВЛАДЕЛЬЦА В ПАНЕЛИ. Наш владелец
; живёт в алиасе квеста (MPN_State.Owner), но контент событий - у Mothra's
; Petplay, и он идёт только с ЕГО владельцем (алиас "супруг" квеста
; pp_marriageMain). Поэтому выбор из панели ведёт обоих: наш алиас пишем
; сами, Petplay просим теми же функциями, что зовут его собственные диалоги
; ("Стань моим владельцем" -> pc_Owner.Begin, "I don't want to be your pet
; anymore" -> EndOwnership). Фракции не нужны ни одной стороне: свои метки
; Petplay ставит сам внутри Begin.
; ===========================================================================

; Игрок подтвердил выбор на экране "Owner" (MPN_UI). Панель стоит на паузе:
; смена вооружается и проходит тиком моста (OnUpdate -> ApplyOwnerChange)
; через секунду, когда панель закрыта и игра снова идёт.
Bool Function MPN_ArmOwner(Actor who)
    If !who || who.IsDead()
        Return False
    EndIf
    ownerCatchUp = False     ; 0.35.0: это выбор из панели, а не догон плагина
    ownerNext = who
    Return True
EndFunction

; 0.29.0: конец отношений из панели - кнопка "End servitude…" на Core.
; ЯДРО: наш владелец и наш ошейник. Единственное, что берётся у Petplay, когда
; он готов (MPReady): его EndOwnership - без него конец отменялся бы сам: наш
; владелец каждый тик равен владельцу Petplay (OwnerSync), и сторож вернул бы
; ошейник.
; 0.30.0: владельцу уходит слово о конце (ArmEndWord - в AI-режиме, следующим
; тиком); прощальную реплику Petplay (Story(LeaveText)) мод не зовёт.
Bool Function MPN_ArmOwnerEnd()
    If !MPN_State.Owner()
        Return False
    EndIf
    ownerEndPending = True
    Return True
EndFunction

; Сам конец - после закрытия панели (тик моста, OnUpdate), не в меню: Devious
; Devices не снимает устройство при открытом меню.
Function ApplyOwnerEnd()
    ownerEndPending = False
    ownerBusy = True
    Actor who = MPN_State.Owner()
    If !who
        ownerBusy = False
        Return
    EndIf
    Debug.Trace("[ServitudeNet] owner: ended in the panel - " + who.GetDisplayName())
    If MPReady()
        pc_Owner ow = MPN_State.OwnerQ()
        If ow && MPN_State.MPOwner()
            ow.EndOwnership()      ; правила и поручения Petplay закрыты, амуниция снята - и наш ошейник (патч 0.26.0)
        Else
            SN_Collar.TakeOff(PlayerRef, SN_Collar.Choice())
        EndIf
    Else
        SN_Collar.TakeOff(PlayerRef, SN_Collar.Choice())
    EndIf
    SN_Rules.Release()          ; 0.34.0: собственные правила ядра - сняты ("The devices come off")
    SetOwner(None)
    ArmEndWord(who)             ; 0.30.0: прежнему владельцу - слово о конце
    MirrorSuspend(MPN_State.Owner())
    ownerBusy = False
EndFunction

; Сама смена - после закрытия панели. Прежний владелец в Petplay:
; EndOwnership - амуниция снята, все правила закрыты, bond САМОГО Petplay с нуля
; (наш bond - число ядра: забывается и начинается с 10, SetOwner); ровно это
; делает его диалог ухода. 0.30.0: в AI-режиме ему уходит наше слово о конце
; (ArmEndWord), вне AI-режима - прощальный текст самого Petplay. Новый
; владелец: Begin - ставит pp_marriageMain на стадию 200 (ошейник надевает
; наш патч), чинит алиасы Pet Project, bond Petplay заново; в AI-режиме Begin своего
; текста начала не показывает - слово новому владельцу говорит мост
; (ArmStartWord). Отказ Petplay (Begin показывает своё окошко): наш владелец
; следует за тем, с кем Petplay остался (после EndOwnership прежнего - никто).
; В меню смену не делаем: Begin ждёт мир по секунде (см. OnUpdate).
Function ApplyOwnerChange()
    ownerBusy = True
    Actor who = ownerNext
    Bool catchUp = ownerCatchUp     ; 0.35.0: Petplay догоняет нашего владельца после загрузки (OwnerLoadSync), не выбор из панели
    ownerCatchUp = False
    ownerNext = None
    If !who
        ownerBusy = False
        Return
    EndIf
    If catchUp
        Debug.Trace("[ServitudeNet] owner: Mothra's Petplay catches up with " + who.GetDisplayName())
    Else
        Debug.Trace("[ServitudeNet] owner: chosen in the panel - " + who.GetDisplayName())
        SN_Rules.Release()          ; 0.34.0: собственные правила ядра уходят вместе с прежним владельцем - новые ставит уже новый
    EndIf
    If MPReady()
        pc_Owner ow = MPN_State.OwnerQ()
        Actor theirs = MPN_State.MPOwner()
        If catchUp && theirs
            ; 0.35.0: Petplay уже начал сам - с ним или с другим; догонять нечего, наш следует за ним
            SetOwner(theirs)
            ownerBusy = False
            Return
        EndIf
        If theirs == who
            SetOwner(who)     ; уже владелец Petplay - нашим его делает и эта ветка
            ownerBusy = False
            Return
        EndIf
        If ow && theirs
            If aiActive
                ArmEndWord(theirs)     ; 0.30.0: прежнему - слово о конце
            Else
                ow.Story(ow.LeaveText(theirs))
            EndIf
            ow.EndOwnership()
        EndIf
        ; наш выбор встал заранее (OwnerSync при этом не вмешивается)
        SetOwner(who)
        Bool ok = False
        If ow
            If catchUp
                Debug.Notification("[ServitudeNet] Mothra's Petplay plugin: getting ready...")
            EndIf
            ow.Begin(who)
            ok = MPN_State.MPOwner() == who
        EndIf
        If ok
            If !catchUp
                ; 0.35.0: догон плагина - не старт отношений: слова владельцу о старте нет,
                ; таймер инициативы не трогаем - правила и bond остаются как были
                ArmStartWord(who, SN_Collar.Active())     ; 0.30.0: новому - слово о старте
                ; 0.31.0: таймер инициативы - с начала отношений. Без этого новый
                ; владелец получал позыв ("You're getting bored…") в тот же тик,
                ; что и слово о старте (прогон пользователя, 04:50:27)
                StorageUtil.SetFloatValue(None, "MPN_LastOwnerAct", Utility.GetCurrentGameTime())
            Else
                Debug.Notification("[ServitudeNet] Mothra's Petplay plugin: ready.")
            EndIf
        EndIf
        If !ok
            ; наш следует за Petplay: после EndOwnership прежнего у него уже нет
            Actor back = MPN_State.MPOwner()
            SetOwner(back)
            String oldName = "nobody"
            If back
                oldName = back.GetDisplayName()
            EndIf
            Debug.Trace("[ServitudeNet] owner: Mothra's Petplay refused " + who.GetDisplayName() + " - the owner stays " + oldName)
            If catchUp
                Debug.Notification("[ServitudeNet] Mothra's Petplay plugin: couldn't start with " + who.GetDisplayName() + ".")
            EndIf
        EndIf
    Else
        If catchUp
            ; 0.35.0: плагин не работает (перестал между загрузкой и этим тиком) - догонять нечего
            ownerBusy = False
            Return
        EndIf
        ; PETPLAY-AI (0.28.0): без Petplay отношения начинаются здесь, и
        ; ошейник надевает само ядро (выбор игрока; 0 = ошейника нет)
        SetOwner(who)
        If SN_Collar.Active()
            SN_Collar.PutOn(PlayerRef, True)
        EndIf
        ArmStartWord(who, SN_Collar.Active())         ; 0.30.0: словом о старте владелец обязан ответить
        ; 0.31.0: таймер инициативы - с начала отношений (см. ветку с Petplay)
        StorageUtil.SetFloatValue(None, "MPN_LastOwnerAct", Utility.GetCurrentGameTime())
    EndIf
    MirrorSuspend(MPN_State.Owner())
    ownerBusy = False
EndFunction

; ===========================================================================
; --- MP PLUGIN SECTION (0.26.0): ОШЕЙНИК ПО ВЫБОРУ ИГРОКА. Выбор хранит ядро
; (MPN_CollarChoose, SN_Collar), а надеть, заменить и снять умеет только
; Petplay: его ошейник снимается его же unequipPetCollar (предмет квестовый
; - Devious Devices сам его не заменит), наш ставится через Devious Devices.
; Всё это - в патче pc_Owner.MPN_CollarOn.
; ===========================================================================

; Сама смена ошейника - после закрытия панели (тик моста, OnUpdate).
; prev - что надето сейчас (см. MPN_CollarChoose).
Function CollarApplyNow()
    collarPending = False
    If !MPReady()
        ; PETPLAY-AI (0.28.0): без Petplay ошейник ведёт ядро (смена выбора
        ; посреди отношений); отношений нет - надевать некому
        If MPN_State.Owner()
            SN_Collar.Apply(collarOld)
        EndIf
        Return
    EndIf
    pc_Owner ow = MPN_State.OwnerQ()
    If !ow || !MPN_State.MPOwner()
        Return     ; отношения уже кончились - надевать некому
    EndIf
    ow.MPN_CollarOn(collarOld)
EndFunction

; ===========================================================================
; МАРШРУТИЗАТОР (0.18.0): цели YAML-действий, стартующих ивент, -
; ServitudeNetScene / ServitudeNetRule / ServitudeNetErrand / ServitudeNetTrick
; (0.21.0)
; ===========================================================================
; Владелец зовёт ивент по имени; откуда ивент - дело мода, не нейросети: для
; неё все ивенты одного вида - "свои". Путь один: найти строку в массиве
; вида -> правила ядра (та же CoreBlock и те же тексты отказа, что стоят в
; строке статуса) -> по полю источника вызвать старт источника. Источник
; "core" - собственные сцены (MPN_Scenes, ядро); "mp" - интеграция Mothra's
; Petplay (MPN_Actions, секция плагина). Новый плагин = свой каталог в
; PublishSnapshot плюс одна строка в маршруте. Скрипт уже сидит на MPN_Quest
; вместе со стартами источников, поэтому esp не меняется.

; Общая часть маршрута: имя, как его назвал владелец, -> строка массива
; вида; затем правила ядра. "" = владельцу уже отправлен отказ (нет такого
; ивента либо блок), иначе строка статуса с каноническим именем и источником.
String Function RouteResolve(Actor akSpeaker, String kind, String asName)
    String row = MPN_Blocks.FindRow(kind, asName)
    If row == ""
        MPN_Events.SendFeedback("You know no " + kind + " called '" + asName + "'. Pick from your current list.", akSpeaker, PlayerRef)
        Return ""
    EndIf
    String name = MPN_Blocks.StName(row)
    String core = MPN_Blocks.CoreBlock(kind, name, MPN_Blocks.StTags(row))
    If core != ""
        MPN_Blocks.Trace(kind, name, core)
        MPN_Events.SendFeedback(MPN_Blocks.Refusal(kind, name, core), akSpeaker, PlayerRef)
        Return ""
    EndIf
    Return row
EndFunction

; ServitudeNetScene: сцена любого источника - плагина MP, собственная сцена
; ядра ("A time on display"), визит к двору ("Meeting with the Jarl").
Function StartScene(Actor akSpeaker, String asSceneName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    ; [MP PLUGIN SECTION] "Deals" - вход к сделкам в собственном меню MP:
    ; владелец мог запомнить его как сцену
    If asSceneName == "Deals"
        MPN_Events.SendFeedback("Rules are yours to set directly - use ServitudeNetRule instead.", akSpeaker, PlayerRef)
        Return
    EndIf
    String row = RouteResolve(akSpeaker, "scene", asSceneName)
    If row == ""
        Return
    EndIf
    If MPN_Blocks.StSource(row) == "core"
        MPN_Scenes scn = Self as MPN_Scenes
        If scn
            scn.Launch(akSpeaker, MPN_Blocks.StName(row))
        EndIf
        Return
    EndIf
    ; [MP PLUGIN SECTION] источник "mp": сцену плагина и визит к двору
    ; различает сам старт - у двора своё тело (MPN_Actions.VisitCourt)
    MPN_Actions act = Self as MPN_Actions
    If act
        act.StartEvent(akSpeaker, MPN_Blocks.StName(row))
    EndIf
EndFunction

; ServitudeNetRule: правило.
Function StartRule(Actor akSpeaker, String asRuleName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    String row = RouteResolve(akSpeaker, "rule", asRuleName)
    If row == ""
        Return
    EndIf
    MPN_Actions act = Self as MPN_Actions
    If !act
        Return
    EndIf
    ; PETPLAY-AI (0.34.0): источник "core" - собственные правила ядра (SN_Rules)
    If MPN_Blocks.StSource(row) == "core"
        act.PutCoreRule(akSpeaker, MPN_Blocks.StName(row))
        Return
    EndIf
    ; [MP PLUGIN SECTION] источник "mp": правила Petplay
    act.PutRule(akSpeaker, MPN_Blocks.StName(row))
EndFunction

; ServitudeNetErrand: поручение.
Function StartErrand(Actor akSpeaker, String asErrandName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    String row = RouteResolve(akSpeaker, "errand", asErrandName)
    If row == ""
        Return
    EndIf
    ; [MP PLUGIN SECTION] источник "mp": пока поручения есть только у MP
    MPN_Actions act = Self as MPN_Actions
    If act
        act.AssignErrand(akSpeaker, MPN_Blocks.StName(row))
    EndIf
EndFunction

; ServitudeNetTrick (PETPLAY-AI (0.21.0)): разовое действие.
Function StartTrick(Actor akSpeaker, String asTrickName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    String row = RouteResolve(akSpeaker, "trick", asTrickName)
    If row == ""
        Return
    EndIf
    ; [MP PLUGIN SECTION] источник "mp": пока трюки есть только у MP
    MPN_Actions act = Self as MPN_Actions
    If act
        act.DoTrick(akSpeaker, MPN_Blocks.StName(row))
    EndIf
EndFunction
