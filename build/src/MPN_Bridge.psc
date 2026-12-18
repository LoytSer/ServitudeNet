Scriptname MPN_Bridge extends Quest
{Мост между Mothra's Petplay и SkyrimNet (квест MPN_Quest).

В AI-режиме мост:
- отключает случайную активность Petplay (шансы событий и сделок, разговоры о
  весе/возбуждении), запоминая прежние настройки;
- ставит все веса ивентов Petplay на 1 (0.22.2): вес не влияет на выбор
  владельца, но вес 0 в MCM Petplay блокировал бы ивент для него; прежние
  значения не запоминаются;
- получает от патченного Petplay события ModEvent (MPN_Offense, MPN_DealPhase,
  MPN_PlayerAsk) и передаёт их нейросети (RegisterEvent + DirectNarration);
- каждые 10 секунд публикует снапшот состояния в StorageUtil (ключи MPN_*),
  откуда их читают промпт-подмодули через papyrus_util.

Решения (какая сделка, наказывать ли, прощать ли) принимает LLM через
действия из слоя loyt.servitudenet (см. MPN_Actions).

Пауза мода (0.23.0, тумблер "Suspend the mod" на Core панели; SetSuspend
ниже): пока включена, не начинается ни один ивент, владелец не получает
ничего, все законы Petplay стоят на "allowed"; идущее доходит само.}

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
Float lastStoryThoughtRT = -999.0  ; реальное время последней мысли по сторибоксу (анти-спам)
String lastTrace = ""        ; последняя строка диагностики "owner sees" (пишем только при изменении)

; ===========================================================================
; Инициализация
; ===========================================================================

Event OnInit()
    RegisterBridgeEvents()
    If MPN_State.IsOn() && CanEnable(False)
        ActivateAIMode(True)
    EndIf
EndEvent

; Вызывается из MPN_PlayerAlias и из MCM (пульс при каждой загрузке игры).
Function OnGameLoaded()
    RegisterBridgeEvents()
    ; SkyUI держит список вкладок MCM в сейве, а штатный триггер пересборки
    ; (SKI_PlayerLoadGameAlias -> OnGameReload -> CheckVersion) у квеста нет.
    ; Все три скрипта сидят на одном квесте - пересобираем вкладки сами,
    ; при каждой загрузке, без зависимости от механики версий SkyUI.
    MPN_MCM mcm = self as MPN_MCM
    If mcm
        mcm.MPN_EnsurePages()
    EndIf
    If MPN_State.IsOn()
        ActivateAIMode(True)      ; повторно: свойства квестов живут в сейве,
                                  ; но MCM мог их переписать
    EndIf
    ; PETPLAY-AI (0.15.2): признак "сборка статусов идёт" не переживает
    ; загрузку - сейв мог быть сделан посреди сборки (см. MPN_Blocks.Begin)
    MPN_Blocks.Commit("")
    ; PETPLAY-AI (0.20.0): журнал нарушений правил - с нуля: метки реального
    ; времени не переживают перезапуск игры (см. CheckRuleViolations)
    ClearViolationLedger()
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
; в ядро (scripts/MPN_Scenes.psc, сцена "A night on display") и стала
; полноценным ивентом: попадает в скоуп через каталог (SceneCatalog),
; стартует
; вместе со всеми сценами действием ServitudeNetScene через маршрутизатор
; моста (0.18.0; до него - действием ядра OwnerStartScene); авто-спас
; инн-сцены MP УДАЛЁН (решение
; пользователя): при смерти сцены MP владелец получает только честный
; foundered-отчёт. Будильник ночи - MPN_Scenes.OnLoadRearm.
; ===========================================================================

Function RegisterBridgeEvents()
    UnregisterForModEvent("MPN_Offense")
    UnregisterForModEvent("MPN_DealPhase")
    UnregisterForModEvent("MPN_PlayerAsk")
    UnregisterForModEvent("MPN_Errand")
    UnregisterForModEvent("MPN_Court")
    UnregisterForModEvent("MPN_Bowl")
    UnregisterForModEvent("MPN_Story")
    UnregisterForModEvent("MPN_SceneLine")
    If !MPN_State.PetplayInstalled()
        Return
    EndIf
    RegisterForModEvent("MPN_Offense", "OnMPNOffense")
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
Bool Function CanEnable(Bool verbose)
    If !MPN_State.PetplayInstalled()
        If verbose
            Debug.Notification("[ServitudeNet] Mothra's Petplay is not installed.")
        EndIf
        Return False
    EndIf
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
Function ActivateAIMode(Bool reassert)
    pc_DealsQuest d = MPN_State.Deals()
    pp_eventManager em = MPN_State.Em()
    If !d || !em
        Return
    EndIf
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
    ; PETPLAY-AI (0.23.0): сейв сохранён на паузе - законы снова на "allowed"
    ; (копия прежних не затирается) и зеркало паузы - на владельца
    If MPN_State.IsSuspended()
        MPN_State.MPLawsSuspend()
        MirrorSuspend(MPN_State.Owner())
    EndIf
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
    StorageUtil.SetIntValue(None, MPN_State.KeyAI(), 1)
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
    pc_DealsQuest d = MPN_State.Deals()
    pp_eventManager em = MPN_State.Em()
    If d && em
        RestoreChances(d, em)
    EndIf
    StorageUtil.SetIntValue(None, MPN_State.KeyAI(), 0)
    aiActive = False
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
    ; PETPLAY-AI (0.20.0): журнал нарушений правил не оставляем - вне AI-режима
    ; нарушения решает сам Petplay, счётчики сообщений владельцу не нужны
    ClearViolationLedger()
    MPN_Events.SendAIEvent(False, MPN_State.Owner(), PlayerRef)
    Debug.Notification("[ServitudeNet] Mothra's Petplay runs its own scripts again.")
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
; включённым режимом и по кнопке «Re-apply AI mode» (тот же путь). Без
; запоминания прежних значений и без слежки в тике (решение пользователя
; 2026-12-17): игрок ставит наш мод не ради ванильного MP, в ридми будет
; сказано, что мод перезаписывает MCM MP; поменял там что-то - нажми Re-apply.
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
        MPN_State.MPLawsSuspend()
        ; ожидающее владельцу больше не нужно
        nudgePending = False
        triggerPending = False
        wordDuePhase = ""
        wordDueDeal = ""
        ; действия сцен, поручений и трюков закрывает и флаг видов
        PublishKindFlags(0, 0, 0)
    Else
        MPN_State.MPLawsRestore()
        StorageUtil.UnSetIntValue(None, MPN_State.KeySuspend())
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
; Пострадали ВСЕ ModEvent-пути моста: нарушения, фазы сделок, просьбы,
; поручения, двор, миска. Прямые вызовы (MPN_Actions) не задеты.

; Нарушение: автоочередь наказания не ставилась, решение за нейросетью.
Event OnMPNOffense(String strArg, Float numArg)
    NotifyOffense(strArg, numArg as Int)
EndEvent

; Единая труба нарушения: событие в SkyrimNet + немедленная реакция владельца
; (DirectNarration адресован владельцу - он обязан ответить и решить сам).
; Вызывается из ModEvent-обработчика и напрямую из MCM-кнопки.
Function NotifyOffense(String what, Int weight)
    ; PETPLAY-AI (0.23.0): на паузе мода владельцу ничего не идёт
    If !MPN_State.IsOn() || MPN_State.IsSuspended()
        Return
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Return
    EndIf
    MPN_Events.SendOffenseEvent(what, weight, owner, PlayerRef)
    ; PETPLAY-AI (0.17.0): знак нарушения внутри MP - "broken deal"; владельцу
    ; он показывается словами словаря rules ("broken rule" - MPN_Events.OffenseText)
    SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " has offended you: " + MPN_Events.OffenseText(what) + ". What you do about it is entirely your decision.", owner, PlayerRef)
EndFunction

; MCM: тест нарушения - та же труба, без ModEvent (диагностика кнопки).
Function TestOffense()
    RegisterBridgeEvents()
    NotifyOffense("broken rule (test)", 3)
    Debug.Notification("[ServitudeNet] Offense event registered - close the MCM and watch the owner react.")
EndFunction

; Сделка завершилась (done), сломана (broken) и ждёт слова владельца, либо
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
        MPN_Events.SendDealEvent("kept", dealName, "the rule ran out; the devices stay on until the owner frees them", owner, PlayerRef)
    Else
        MPN_Events.SendDealEvent("broken", dealName, "the pet failed the rule", owner, PlayerRef)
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

; Реплика-требование решения по сделке (адресована владельцу).
; PETPLAY-AI (0.20.0): истёкшая сделка - без вердикта "выдержано": правило
; просто перестало действовать, нарушения разбирались по ходу (CheckRuleViolations).
; Сорванной ("broken") бывает только та, которую MP рвёт сам помимо счётчика
; (правила-задачи: еда, не выпито к сроку) - их переделка в следующей итерации.
Function NarrateDealWord(String phase, String dealName, Actor owner)
    If phase == "done"
        SkyrimNetApi.DirectNarration("The rule '" + dealName + "' on your pet " + MPN_State.PetName() + " is no longer in effect. The devices stay on until you free them - ServitudeNetCompleteRule.", owner, PlayerRef)
    Else
        SkyrimNetApi.DirectNarration("Your pet " + MPN_State.PetName() + " has broken their rule: " + dealName + ". What you do about it is entirely your decision.", owner, PlayerRef)
    EndIf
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
; (ServitudeNetPunishPet). Между сообщениями по одному правилу - 180 секунд
; реального времени; счётчик сообщений живёт, пока правило на питомце (ушло -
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
            If last < 0.0 || now - last >= 180.0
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
    String text = "Your pet " + pet + " is breaking the rule '" + name + "' right now - give them a verbal remark."
    If count > 1
        text = "Your pet " + pet + " is breaking the rule '" + name + "' again - reprimand them and punish them (ServitudeNetPunishPet)."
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
    ; "off" - сорванный визит гасит флаг сцены и пишет факт игроку
    If MPN_State.IsSuspended() && reason != "off"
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
    String what = "got down on all fours and ate from their bowl like a pet"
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
    If !aiActive
        UnregisterForUpdate()
        Return
    EndIf
    Float t0 = Utility.GetCurrentRealTime()
    PublishSnapshot()
    ; PETPLAY-AI (0.15.2): при открытом меню (игра на паузе) Papyrus работает
    ; в сотни раз медленнее - сборка тянулась до полуторы минуты (прогон
    ; 0.15.1, 12/11/2026); долго - пишем в лог
    Float took = Utility.GetCurrentRealTime() - t0
    If took > 2.0
        Debug.Trace("[ServitudeNet] snapshot slow - " + took + " s (a menu is open or the game is busy)")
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
    ; на карточке) - тем же порядком, что и позыв из MCM
    If triggerPending
        Actor trigOwner = MPN_State.Owner()
        If !trigOwner
            triggerPending = False
            Debug.Trace("[ServitudeNet] trigger dropped - no owner: " + triggerKind + "|" + triggerName)
        ElseIf NarrationReady(trigOwner)
            triggerPending = False
            Int trigResult = SkyrimNetApi.DirectNarration(TriggerText(triggerKind, triggerName, trigOwner, MPN_State.PetName()), trigOwner, PlayerRef)
            Debug.Trace("[ServitudeNet] trigger sent (" + trigResult + "): " + triggerKind + "|" + triggerName)
        ElseIf Utility.GetCurrentRealTime() - triggerArmedRT > 180.0
            triggerPending = False     ; не зависаем: мир так и не стал готов
            Debug.Trace("[ServitudeNet] trigger dropped - the world never became ready: " + triggerKind + "|" + triggerName)
        EndIf
    EndIf
    RegisterForSingleUpdate(10.0)
EndEvent

Function PublishSnapshot()
    pc_DealsQuest d = MPN_State.Deals()
    pc_Owner ow = MPN_State.OwnerQ()
    If !d || !ow
        Return
    EndIf
    ; пульс: регистрации ModEvent не переживают загрузку сейва -
    ; перерегистрируем каждый тик (идемпотентно и дёшево)
    RegisterBridgeEvents()
    Actor owner = ow.Owner()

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
        EndIf
        If owner
            StorageUtil.SetIntValue(owner, MPN_State.KeyIsOwner(), 1)
        EndIf
        markedOwner = owner
    EndIf

    ; доставка отложенного нарратива по сделке (фаза пришла во время
    ; перемещения/меню); только если сделка всё ещё ждёт слова.
    ; PETPLAY-AI (0.23.0): на паузе мода реплика не доставляется
    If wordDueDeal != "" && owner && NarrationReady(owner) && !MPN_State.IsSuspended()
        If StringUtil.Find(d.MPN_DealsText(), wordDueDeal) >= 0
            NarrateDealWord(wordDuePhase, wordDueDeal, owner)
        EndIf
        wordDuePhase = ""
        wordDueDeal = ""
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

    ; связь, ранг, тон (bond - целым: papyrus_util в промптах читает Int)
    StorageUtil.SetIntValue(None, "MPN_Bond", ow.Bond as Int)
    StorageUtil.SetIntValue(None, "MPN_Rank", ow.Rank())
    StorageUtil.SetStringValue(None, "MPN_RankName", ow.RankName(ow.Rank()))
    StorageUtil.SetIntValue(None, "MPN_Tone", ow.Tone())
    StorageUtil.SetStringValue(None, "MPN_ToneName", ow.ToneName(ow.Tone()))

    ; класс локации для фильтров меню (0 - город/дом/обычный интерьер,
    ; 1 - данж, 2 - wilderness). Публикуем ДО каталога - его читает ядро
    ; (правила данжа и смысла в MPN_Blocks). В данжах блокнуто всё (0.20.1;
    ; правило данжа), в wilderness скрыты городские ивенты.
    Int locClass = 0
    If MPN_InDungeon()
        locClass = 1
    ElseIf !PlayerRef.IsInInterior() && !d.InCityOrHome()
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
    StorageUtil.SetStringValue(None, "MPN_Deals", d.MPN_DealsText())
    StorageUtil.SetStringValue(None, "MPN_WhyNoDeal", d.MPN_WhyNoDealText())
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
    PublishRulesNow(d)
    String sk = MPN_Blocks.Begin()
    If sk == ""
        Return
    EndIf
    ; заказ на новую выборку (кнопка MCM / панель): прошлая выборка больше
    ; не прилипает - SampleSticky увидит пустую и бросит кубики заново
    If StorageUtil.GetIntValue(None, "MPN_Resample", 0) == 1
        StorageUtil.UnSetIntValue(None, "MPN_Resample")
        StorageUtil.StringListClear(None, "MPN_SampleAll")
    EndIf
    ; PETPLAY-AI (0.18.0): один массив на ВИД - rule, scene, errand. Откуда
    ; событие, говорит не вид, а поле источника строки ("core" / "mp"): все
    ; сцены - плагина, ядра и визит к двору - лежат в одном массиве "scene".
    ; Аргументы AddKind слева направо: вид, каталог источника, участвует ли
    ; в выборке, буфер, источник. Последний - старый вид (буква до 0.18.0):
    ; пока у источника не стоит флаг переноса, AddKind перекладывает настройки
    ; игрока со старых ключей (MPN_Blocks.LegacyKind / MigrateKeys)
    MPN_Blocks.AddKind("rule", MPN_State.MPDealCatalog(), True, sk, "mp", MPN_Blocks.LegacyKind("mp", "d"))
    MPN_Blocks.AddKind("scene", MPN_State.MPEventCatalog(), True, sk, "mp", MPN_Blocks.LegacyKind("mp", "e"))
    MPN_Scenes scn = Self as MPN_Scenes
    If scn
        MPN_Blocks.AddKind("scene", scn.SceneCatalog(), True, sk, "core", MPN_Blocks.LegacyKind("core", "o"))
        MPN_Blocks.KeysMigrated("core")
    EndIf
    MPN_Blocks.AddKind("errand", MPN_State.MPErrandCatalog(), True, sk, "mp", MPN_Blocks.LegacyKind("mp", "r"))
    ; PETPLAY-AI (0.21.0): трюки - разовые действия (в MP это мгновенные сделки,
    ; ids 28/29). Вид четвёртый. Настройка "выключен" переезжает со старого ключа
    ; правила ниже, отдельным проходом (LegacyKind("mp", "rule") нельзя -
    ; закрыл бы перенос сцен и поручений)
    MPN_Blocks.AddKind("trick", MPN_State.MPTrickCatalog(), True, sk, "mp")
    pc_PetQuests pq = MPN_State.PQ()
    If pq
        StorageUtil.SetStringValue(None, "MPN_ErrandText", pq.MPN_CurrentErrandText())
    EndIf
    ; court-материя текущего холда: незарегистрирован / пора коронации
    ; (двор - строка массива сцен, вне выборки; см. ниже). PETPLAY-AI
    ; (0.14.1): строка двора стоит ДО PublishHistory (фильтр строки Lately
    ; сверяется со строками статуса двора - они уже должны существовать);
    ; на выборку это не влияет: двор не бывает "avail"
    ppc_customEvent09 j9 = d.JarlSlot()
    String court = ""
    String courtBlock = "place|there is no court here - this is decided inside the walls of a hold capital"
    If j9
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
    ; флага MPN_CourtOpen больше нет. Вне выборки: пока в холде есть дело,
    ; строка доступна и сразу стоит в списке сцен владельца - так же, как
    ; прежде дело двора показывалось своим блоком. Без дела строка блокнута,
    ; и визит не стартует ни из списка, ни по памяти (кейс 12/07)
    String[] courtRows = Utility.CreateStringArray(1)
    String courtLine = ""
    If court != ""
        courtLine = "Meeting with the Jarl - " + court
    EndIf
    courtRows[0] = MPN_Blocks.Row("Meeting with the Jarl", "town", courtBlock, courtLine)
    MPN_Blocks.AddKind("scene", courtRows, False, sk, "mp", MPN_Blocks.LegacyKind("mp", "c"), "Court visit")
    ; перенос настроек MP сделан: все его каталоги (сделки, сцены, поручения,
    ; двор) обработаны в этой сборке. Ставим флаг, только когда все три
    ; квеста MP на месте - иначе его настройки переедут, когда он появится
    If d && MPN_State.Em() && MPN_State.PQ()
        MPN_Blocks.KeysMigrated("mp")
    EndIf
    ; PETPLAY-AI (0.21.0): до 0.21.0 трюки были правилами - их настройки
    ; ("выключен", кулдаун) лежат под ключом правила. Переносим один раз,
    ; после флага переноса MP (иначе повторялся бы каждый тик)
    If StorageUtil.GetIntValue(None, "MPN_KeysMigrated|tricks", 0) == 0
        String[] trickRows = MPN_State.MPTrickCatalog()
        Int ti = 0
        While ti < trickRows.Length
            MPN_Blocks.MigrateKeys("rule", "", "trick", MPN_Blocks.RowName(trickRows[ti]))
            ti += 1
        EndWhile
        StorageUtil.SetIntValue(None, "MPN_KeysMigrated|tricks", 1)
    EndIf
    ; PETPLAY-AI (0.19.0): лимит ядра закрыл все правила - причина пустого
    ; списка владельца (строка "none: ..." в промпте) называет его, а не то,
    ; что нашёл MP. Мгновенные правила под лимит не попадают: пока хоть одно
    ; доступно, список не пуст и причина остаётся от MP
    If MPN_Blocks.Count("rule", "avail", sk) == 0 && MPN_Blocks.RulesOn() >= MPN_Blocks.MaxRules()
        StorageUtil.SetStringValue(None, "MPN_WhyNoDeal", "rule limit reached (" + MPN_Blocks.RulesOn() + "/" + MPN_Blocks.MaxRules() + ")")
    ; PETPLAY-AI (0.20.1): правило данжа блокнуло всё - причина пустого списка
    ; правил называет данж (иначе владелец видел бы просто пустой список)
    ElseIf MPN_Blocks.Count("rule", "avail", sk) == 0 && StorageUtil.GetIntValue(None, "MPN_LocClass", 0) == 1 && StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1
        StorageUtil.SetStringValue(None, "MPN_WhyNoDeal", "you are in a dungeon - nothing begins here until you leave")
    EndIf
    ; PETPLAY-AI (0.14.0): флаги видов для eligibilityRules действий слоя:
    ; вид блокнут целиком - действие владельцу не показывается вовсе. Любой
    ; неблокнутый ивент вида (в скоупе, скрытый или ещё до выборки) открывает
    ; действие - скрытые владелец зовёт по имени
    PublishKindFlags(MPN_Blocks.Flag(MPN_Blocks.AnyAvail("scene", sk)), MPN_Blocks.Flag(MPN_Blocks.AnyAvail("errand", sk)), MPN_Blocks.Flag(MPN_Blocks.AnyAvail("trick", sk)))
    ; PETPLAY-AI (0.23.0): зеркало паузы - на актуального владельца (условие
    ; "MPN_Suspend == 0" в действиях слоя; см. MirrorSuspend)
    MirrorSuspend(owner)
    ; PETPLAY-AI (0.24.4): строка двора ("Meeting with the Jarl") стоит вне
    ; выборки - доступная, она сразу в списках. Теперь она занимает одно из
    ; N мест владельца: "The owner sees at most" считают и её (решение
    ; пользователя, вариант B). Блокнутая места не занимает
    Bool courtIn = MPN_Blocks.StState(MPN_Blocks.FindRow("scene", "Meeting with the Jarl", sk)) == "scope"
    Int takeN = offerN
    If courtIn
        takeN = offerN - 1
    EndIf
    ; прилипчивая выборка из доступных (ключи "kind|name") - на случайные
    ; ивенты остаётся takeN мест (0 = в списках одна строка двора)
    String[] sample = Utility.CreateStringArray(0)
    If takeN > 0
        sample = SampleSticky(MPN_Blocks.AvailKeys("", sk), ReadSampleList("MPN_SampleAll"), takeN)
    EndIf
    ; PETPLAY-AI (0.20.2): гарантия «хотя бы одна сцена» (0.11.0, всегда
    ; включена и в панели не видна) заменена настройкой ядра MPN_OnePerGroup
    ; (тумблер Core) - OnePerGroup: хоть один ивент каждой группы
    If StorageUtil.GetIntValue(None, "MPN_OnePerGroup", 1) == 1
        sample = OnePerGroup(sample, sk, takeN, courtIn)
    EndIf
    WriteSampleList("MPN_SampleAll", sample)
    ; доступенные из выборки - "scope", остальные доступные - "hidden"
    MPN_Blocks.MarkScope(sample, sk)
    ; витрины промпта: только то, что в скоупе; total = всё доступное. Ключи
    ; витрин не переименованы (их читают 0350, MCM и панель); виды - новые
    StorageUtil.SetStringValue(None, "MPN_DealMenu", MPN_Blocks.Menu("rule", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_DealShown", MPN_Blocks.Count("rule", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_DealTotal", MPN_Blocks.Count("rule", "scope", sk) + MPN_Blocks.Count("rule", "hidden", sk))
    WriteSampleList("MPN_SampleDeals", MPN_Blocks.Lines("rule", "scope", sk))
    StorageUtil.SetStringValue(None, "MPN_EventMenu", MPN_Blocks.Menu("scene", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_EventShown", MPN_Blocks.Count("scene", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_EventTotal", MPN_Blocks.Count("scene", "scope", sk) + MPN_Blocks.Count("scene", "hidden", sk))
    WriteSampleList("MPN_SampleEvents", MPN_Blocks.Lines("scene", "scope", sk))
    StorageUtil.SetStringValue(None, "MPN_ErrandMenu", MPN_Blocks.Menu("errand", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_ErrandShown", MPN_Blocks.Count("errand", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_ErrandTotal", MPN_Blocks.Count("errand", "scope", sk) + MPN_Blocks.Count("errand", "hidden", sk))
    WriteSampleList("MPN_SampleErrands", MPN_Blocks.Lines("errand", "scope", sk))
    ; PETPLAY-AI (0.21.0): витрина трюков - те же ключи, что у прочих видов
    StorageUtil.SetStringValue(None, "MPN_TrickMenu", MPN_Blocks.Menu("trick", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_TrickShown", MPN_Blocks.Count("trick", "scope", sk))
    StorageUtil.SetIntValue(None, "MPN_TrickTotal", MPN_Blocks.Count("trick", "scope", sk) + MPN_Blocks.Count("trick", "hidden", sk))
    WriteSampleList("MPN_SampleTricks", MPN_Blocks.Lines("trick", "scope", sk))

    ; висящее нарушение (пока нейросеть не решила)
    Int pending = ow.Debt
    If d.PunishPending
        pending = 1
    EndIf
    StorageUtil.SetIntValue(None, "MPN_OffensePending", pending)
    ; PETPLAY-AI (0.17.0): знак нарушения - как его записал MP ("broken deal");
    ; владельцу он показывается словами словаря rules ("broken rule")
    StorageUtil.SetStringValue(None, "MPN_LastOffense", MPN_Events.OffenseText(StorageUtil.GetStringValue(None, "pc_lastOffense", "")))

    ; состояние питомца
    StorageUtil.SetIntValue(None, "MPN_PetArousal", d.PetArousal())
    StorageUtil.SetStringValue(None, "MPN_WeightStatus", d.WeightStatus())
    StorageUtil.SetStringValue(None, "MPN_ArousalStatus", d.ArousalStatus())
    ; пора ли слово владельцу о весе/возбуждении (1 = пора; решает нейросеть)
    Int moodDue = 0
    If StringUtil.Find(d.WeightStatus(), "talk due") >= 0 || StringUtil.Find(d.ArousalStatus(), "talk due") >= 0
        moodDue = 1
    EndIf
    StorageUtil.SetIntValue(None, "MPN_MoodDue", moodDue)

    ; события Petplay (в AI-режиме случайные отключены; статус на всякий случай)
    pp_eventManager em = MPN_State.Em()
    If em
        StorageUtil.SetIntValue(None, "MPN_EventRunning", em.eventRunning as Int)
        StorageUtil.SetStringValue(None, "MPN_EventName", d.RunningEventName())
    EndIf

    ; законы холда: досье для промпта стражи (только текущий холд)
    PublishLaws(d)

    ; история активностей владельца (для промпта и позыва: "что было
    ; недавно" - основа для разнообразия; с 0.14.1 блокнутое из неё
    ; отфильтровано, см. PublishHistory)
    PublishHistory(sk)
    TraceSnapshot(sk)
    ; новый список статусов целиком собран - теперь он живой
    MPN_Blocks.Commit(sk)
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
    d.Setup()                   ; слоты могут ещё не быть созданы в этом сеансе
    MPN_Blocks.RulesNowBegin()
    MPN_Blocks.RulesViolatedBegin()
    Int i = 0
    While i < d.MAX_SLOTS
        Int id = d.SlotDeal(i)
        If id > 0
            String name = d.DealName(id)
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
            MPN_Blocks.RulesNowAdd(name, toPlayer, toOwner)
        EndIf
        i += 1
    EndWhile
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
Function TraceSnapshot(String sk)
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
    String line = "rules " + StorageUtil.GetIntValue(None, "MPN_DealShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_DealTotal", 0) \
        + ", scenes " + StorageUtil.GetIntValue(None, "MPN_EventShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_EventTotal", 0) \
        + ", errands " + StorageUtil.GetIntValue(None, "MPN_ErrandShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_ErrandTotal", 0) \
        + ", tricks " + StorageUtil.GetIntValue(None, "MPN_TrickShown", 0) + "/" + StorageUtil.GetIntValue(None, "MPN_TrickTotal", 0) \
        + "; out of the lists: " + MPN_Blocks.Count("", "blocked", sk) + " blocked (" + MPN_Blocks.BlockedCodes(sk) + "), " \
        + MPN_Blocks.Count("", "hidden", sk) + " not drawn; place class " + StorageUtil.GetIntValue(None, "MPN_LocClass", 0) \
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
Function PublishHistory(String sk)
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
                skip = MPN_Blocks.StatusBlocked("rule", what, sk)
            ElseIf kind == "event"
                skip = MPN_Blocks.StatusBlocked("scene", what, sk)
            ElseIf kind == "trick"
                skip = MPN_Blocks.StatusBlocked("trick", what, sk)
            Else
                skip = MPN_Blocks.StatusBlocked("errand", what, sk)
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
    If prev.Length == take && take > 0
        Bool ok = True
        Int i = 0
        While i < take && ok
            If pool.Find(prev[i]) < 0
                ok = False
            EndIf
            i += 1
        EndWhile
        If ok
            Return prev
        EndIf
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
; когда та стоит в списках); courtIn - строка двора в списках: группу
; scene уже представляет она, в подсчёт способных групп та не входит.
String[] Function OnePerGroup(String[] sample, String sk, Int seats, Bool courtIn)
    String[] kinds = Utility.CreateStringArray(4)
    kinds[0] = "rule"
    kinds[1] = "scene"
    kinds[2] = "errand"
    kinds[3] = "trick"
    ; группы, в которых есть хоть один доступный ивент
    Int able = 0
    Int c = 0
    While c < 4
        If !(courtIn && kinds[c] == "scene") && MPN_Blocks.AvailKeys(kinds[c], sk).Length > 0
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
        String k = kinds[c]
        String[] av = MPN_Blocks.AvailKeys(k, sk)
        If av.Length > 0 && !(courtIn && k == "scene") && CountKind(sample, k) == 0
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

; Дебаг-кнопка MCM («What the Owner Sees» → Redraw): принудительная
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
; её выполнит ближайший тик моста. Для панели Magelight: она работает на
; паузе, где пересборка тянулась бы до полуторы минуты (см. MPN_Blocks.Begin).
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
    pc_DealsQuest d = MPN_State.Deals()
    pp_eventManager em = MPN_State.Em()
    If !d || !em
        Return
    EndIf
    ; сцена идёт / нарушение или слово по сделке ждут - там свои механизмы,
    ; позыв не нужен
    If em.eventRunning
        Return
    EndIf
    If StorageUtil.GetIntValue(None, "MPN_OffensePending", 0) > 0
        Return
    EndIf
    If StringUtil.Find(d.MPN_DealsText(), "awaiting your word") >= 0
        Return
    EndIf
    If !em.isSpouseNearby()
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
    triggerKind = kind
    triggerName = name
    triggerPending = True
    triggerArmedRT = Utility.GetCurrentRealTime()
    Debug.Trace("[ServitudeNet] trigger armed: " + kind + "|" + name)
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
; ядра ("A night on display"), визит к двору ("Meeting with the Jarl").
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
    ; [MP PLUGIN SECTION] источник "mp": пока правила есть только у MP
    MPN_Actions act = Self as MPN_Actions
    If act
        act.PutRule(akSpeaker, MPN_Blocks.StName(row))
    EndIf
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

; Почему позыв не приходит прямо сейчас ("" = пора, ждём только доставки).
; Зеркалит шлюзы CheckOwnerInitiative В ТОМ ЖЕ ПОРЯДКЕ, но без мутаций.
; Меняем шлюзы - меняем и здесь.
; PETPLAY-AI (0.20.1): шлюза данжа здесь нет - в данже списки владельца пусты
; и позыв останавливает шлюз "предложить нечего"; причина названа ниже.
; fromMenu = вызов из MCM: открытое меню (сам MCM) не считаем блокером.
String Function WhyNoUrge(Bool fromMenu)
    If !aiActive
        Return "AI mode is off"
    EndIf
    ; PETPLAY-AI (0.23.0): пауза мода (шлюз CheckOwnerInitiative - тот же)
    If MPN_State.IsSuspended()
        Return "the mod is suspended"
    EndIf
    Float hours = StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0)
    If hours <= 0.0
        Return "off (the owner only ever reacts)"
    EndIf
    Actor owner = MPN_State.Owner()
    If !owner
        Return "no owner right now"
    EndIf
    If !owner.Is3DLoaded()
        Return "the owner is not here"
    EndIf
    If !fromMenu && Utility.IsInMenuMode()
        Return "a menu is open"
    EndIf
    If owner.IsInCombat() || PlayerRef.IsInCombat() || owner.IsInDialogueWithPlayer()
        Return "combat, or you two are talking"
    EndIf
    ; PETPLAY-AI (0.20.1): в данже блокнуто всё - предлагаем нечего (шлюз
    ; "предложить нечего" ниже назвал бы это "nothing to offer right now")
    If StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1 && MPN_InDungeon()
        Return "in a dungeon - nothing begins here"
    EndIf
    Float now = Utility.GetCurrentGameTime()
    Float last = StorageUtil.GetFloatValue(None, "MPN_LastOwnerAct", -1.0)
    If last > 0.0 && now - last < hours / 24.0
        Float h = (hours / 24.0 - (now - last)) * 24.0
        Return "in ~" + (Math.Ceiling(h) as String) + " h"
    EndIf
    pc_DealsQuest d = MPN_State.Deals()
    pp_eventManager em = MPN_State.Em()
    If !d || !em
        Return "Petplay is not ready"
    EndIf
    If em.eventRunning
        Return "a scene is running"
    EndIf
    If StorageUtil.GetIntValue(None, "MPN_OffensePending", 0) > 0
        Return "an offense awaits the owner's decision"
    EndIf
    If StringUtil.Find(d.MPN_DealsText(), "awaiting your word") >= 0
        Return "a kept rule awaits the owner's word"
    EndIf
    If !em.isSpouseNearby()
        Return "the owner is too far away"
    EndIf
    If StorageUtil.GetStringValue(None, "MPN_DealMenu", "") == "" && StorageUtil.GetStringValue(None, "MPN_EventMenu", "") == "" && StorageUtil.GetStringValue(None, "MPN_ErrandMenu", "") == "" && StorageUtil.GetStringValue(None, "MPN_TrickMenu", "") == ""
        Return "nothing to offer right now"
    EndIf
    Return ""
EndFunction
