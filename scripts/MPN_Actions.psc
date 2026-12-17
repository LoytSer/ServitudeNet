Scriptname MPN_Actions extends Quest
{Функции-цели YAML-действий слоя loyt.servitudenet. Нейросеть выбирает их
в диалоге; каждая функция короткая и защитная: проверяет режим, спикера и
состояние, выполняет механику Mothra's Petplay и сообщает результат событием
(успех - постоянное событие, отказ - короткий фидбек для LLM).

MP PLUGIN SECTION (инвариант 0.13.0): dispatch-слой. Пока тела всех
действий над ивентами Mothra's Petplay - интеграция MP и живут здесь (при
выделении MP в отдельный плагин переезжают в его скрипты); собственные
ивенты ядра живут отдельно - MPN_Scenes, этот слой их только спрашивает
(NightRunning/StartPending). Карта - docs/PATCH_NOTES.md, 0.13.0.

PETPLAY-AI (0.18.0): старт ивента по имени - не прямая цель YAML, а маршрут
через мост. Действия слоя ServitudeNetScene / ServitudeNetRule /
ServitudeNetErrand / ServitudeNetTrick (0.21.0) зовут маршрутизатор MPN_Bridge
(StartScene / StartRule / StartErrand / StartTrick): он находит строку в
массиве вида, проверяет правила ядра и по
полю источника вызывает старт источника - отсюда StartEvent (сцены MP и
визит к двору), PutRule, AssignErrand, DoTrick. Прямые цели YAML - только действия
без ивента каталога: ServitudeNetCompleteRule / EndRule,
PunishPet, Forgive, AdjustBond.}

; ===========================================================================
; Общая защита
; ===========================================================================

; Общая проверка действия (AI-режим, совместимость SkyrimNet, говорит
; владелец) - с 0.18.0 одна на все скрипты: MPN_State.GuardOk.

Actor Function Pet()
    Return Game.GetPlayer()
EndFunction

; PETPLAY-AI: любое решённое действие = активность владельца; сбрасываем
; таймер инициативы (см. MPN_Bridge.CheckOwnerInitiative), чтобы не дёргать
; владельца новым "позывом" сразу после решения. Контентные действия
; (asWhat != "") дополнительно пишутся в историю "MPN_Hist" (kind|what|время)
; - из неё мост строит строку "недавних активностей" для промпта и позыва,
; чтобы нейросеть видела, что уже было, и не повторялась без умысла.
Function NoteActivity(String asKind, String asWhat)
    Float now = Utility.GetCurrentGameTime()
    StorageUtil.SetFloatValue(None, "MPN_LastOwnerAct", now)
    If asWhat == ""
        Return
    EndIf
    StorageUtil.StringListAdd(None, "MPN_Hist", asKind + "|" + asWhat + "|" + now)
    While StorageUtil.StringListCount(None, "MPN_Hist") > 8
        StorageUtil.StringListRemoveAt(None, "MPN_Hist", 0)
    EndWhile
EndFunction

; ===========================================================================
; Сделки Mothra's Petplay - для владельца RULES
; ===========================================================================

; PETPLAY-AI (0.17.0): во всех текстах владельцу и игроку сделка называется
; RULE (решение пользователя: владелец есть владелец, "deal" для него смысла
; не имеет). Слово deal владельцу и игроку не показывать.
; PETPLAY-AI (0.18.0): внутренние имена дотянуты - функции названы по-новому
; (PutRule / CompleteRule / EndRule), вид события в ядре - слово
; "rule" (настройки игрока со старых ключей "d" перенесены - MPN_Blocks.
; MigrateKeys). Остались в API патча MP и в истории: CompleteDealAI и прочие
; *Deal* в patch/, ключи MPN_Deal*, ModEvent MPN_DealPhase, слова истории
; deal| / event| / errand| (их читает патч).
; PETPLAY-AI (0.20.0): вердикта за нарушенное правило больше нет - действие
; ServitudeNetBreakRule и функция BreakRule убраны. Нарушение идущего правила
; его не прекращает: мост сообщает владельцу (MPN_Bridge.CheckRuleViolations),
; тот сам решает - слово или ServitudeNetPunishPet.

; Поставить правило: устройства и таймер ставит Petplay, реплику говорит ИИ.
; Зовёт маршрутизатор моста (MPN_Bridge.StartRule) после правил ядра.
Function PutRule(Actor akSpeaker, String asDealName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_DealsQuest d = MPN_State.Deals()
    If !d
        Return
    EndIf
    Int id = d.DealIdByName(asDealName)
    If id == 0
        MPN_Events.SendFeedback("You know no rule called '" + asDealName + "'. Pick a name from your rule list.", akSpeaker, Pet())
        Return
    EndIf
    ; PETPLAY-AI (0.14.0): блок ЯДРА (off) - та же функция, что строит статус
    ; в каталоге; правда плагина (место, слот, окно повторов) - внутри
    ; ApplyDealAI, той же функцией, что строит каталог
    String core = MPN_Blocks.CoreBlock("rule", d.DealName(id), d.MPN_DealTags(id))
    If core != ""
        MPN_Blocks.Trace("rule", d.DealName(id), core)
        MPN_Events.SendFeedback(MPN_Blocks.Refusal("rule", d.DealName(id), core), akSpeaker, Pet())
        Return
    EndIf
    String err = d.ApplyDealAI(id)
    If err != ""
        MPN_Events.SendFeedback("The rule '" + asDealName + "' cannot start: " + err + ".", akSpeaker, Pet())
        Return
    EndIf
    MPN_Events.SendDealEvent("offered", d.DealName(id), "locked on the pet for twelve hours", akSpeaker, Pet())
    ; PETPLAY-AI (0.16.0): кулдауны сделки (глобальный и её собственный)
    ; отсчитываются с момента приказа
    MPN_Blocks.StartCooldowns("rule", d.DealName(id))
    NoteActivity("deal", d.DealName(id))
EndFunction

; PETPLAY-AI (0.21.0): трюк - разовое действие (в MP это мгновенная сделка:
; Sex with your spouse, Solo show). Происходит сразу, слота не занимает, до
; своего конца идёт без владельца. Зовёт маршрутизатор моста
; (MPN_Bridge.StartTrick) после правил ядра. Механику пускает тот же
; ApplyDealAI - с его честными отказами (не время, занято, окно повторов).
Function DoTrick(Actor akSpeaker, String asTrickName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_DealsQuest d = MPN_State.Deals()
    If !d
        Return
    EndIf
    Int id = d.DealIdByName(asTrickName)
    If id == 0 || !d.DealInstant(id)
        MPN_Events.SendFeedback("You know no trick called '" + asTrickName + "'. Pick a name from your trick list.", akSpeaker, Pet())
        Return
    EndIf
    ; PETPLAY-AI (0.14.0): блок ЯДРА - та же функция, что строит статус
    ; в каталоге; правда плагина (DealUsable, окно повторов) - внутри
    ; ApplyDealAI, той же функцией, что строит каталог
    String core = MPN_Blocks.CoreBlock("trick", d.DealName(id), "")
    If core != ""
        MPN_Blocks.Trace("trick", d.DealName(id), core)
        MPN_Events.SendFeedback(MPN_Blocks.Refusal("trick", d.DealName(id), core), akSpeaker, Pet())
        Return
    EndIf
    String err = d.ApplyDealAI(id)
    If err != ""
        MPN_Events.SendFeedback("The trick '" + asTrickName + "' cannot happen now: " + err + ".", akSpeaker, Pet())
        Return
    EndIf
    MPN_Events.SendTrickEvent(d.DealName(id), akSpeaker, Pet())
    ; PETPLAY-AI (0.16.0): кулдауны (глобальный и собственный) отсчитываются
    ; с момента приказа
    MPN_Blocks.StartCooldowns("trick", d.DealName(id))
    NoteActivity("trick", d.DealName(id))
EndFunction

; Признать правило выполненным: снять устройство, наградить, +bond.
Function CompleteRule(Actor akSpeaker, String asDealName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_DealsQuest d = MPN_State.Deals()
    If !d
        Return
    EndIf
    Int slot = d.SlotByDealName(asDealName)
    If slot < 0
        MPN_Events.SendFeedback("There is no rule called '" + asDealName + "' on your pet.", akSpeaker, Pet())
        Return
    EndIf
    String dealName = d.DealName(d.SlotDeal(slot))     ; имя до очистки слота
    String err = d.CompleteDealAI(slot)
    If err != ""
        MPN_Events.SendFeedback("The rule '" + asDealName + "' cannot be completed: " + err + ".", akSpeaker, Pet())
        Return
    EndIf
    MPN_Events.SendDealEvent("completed", dealName, "devices unlocked and the pet rewarded", akSpeaker, Pet())
    NoteActivity("", "")
EndFunction

; Закончить идущее правило по решению самого владельца - не вердикт:
; устройства снимаются, за питомцем ничего не записывается. Милость,
; смена планов, серьёзные события - причина только для реплики ИИ.
Function EndRule(Actor akSpeaker, String asDealName, String asReason)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_DealsQuest d = MPN_State.Deals()
    If !d
        Return
    EndIf
    Int slot = d.SlotByDealName(asDealName)
    If slot < 0
        MPN_Events.SendFeedback("There is no rule called '" + asDealName + "' on your pet.", akSpeaker, Pet())
        Return
    EndIf
    String err = d.EndDealAI(slot)
    If err != ""
        MPN_Events.SendFeedback("The rule '" + asDealName + "' cannot be ended: " + err + ".", akSpeaker, Pet())
        Return
    EndIf
    MPN_Events.SendDealEvent("ended", asDealName, asReason, akSpeaker, Pet())
    NoteActivity("", "")
EndFunction

; ===========================================================================
; События Pet Project
; ===========================================================================

; Отложенный запуск сцены: имя, ожидающее конца разговора (см. StartEvent).
String mpnPendingEventName = ""
Actor mpnPendingEventOwner = None
Int mpnEventWaitTries = 0    ; циклов ожидания конца разговора (защита от вечного ожидания)
Int mpnEventKickLeft = 0     ; сколько ещё "пинков" пакетов владельца после запуска сцены
String mpnEventAnnounceName = ""   ; сцена, ожидающая подтверждения «реально идёт» (объявление)
Actor mpnEventAnnounceOwner = None
Bool mpnPendingCourt = False      ; визит к двору ждёт конца разговора (см. VisitCourt)

; Старт сцены Mothra's Petplay (Pet Project) по имени. PETPLAY-AI (0.18.0):
; зовёт маршрутизатор моста (MPN_Bridge.StartScene - цель YAML-действия
; ServitudeNetScene) после правил ядра; имя - каноническое, из массива сцен.
; Сцена после запуска идёт штатными пакетами/диалогами мода - ИИ только
; принимает решение.
; PETPLAY-AI: запуск ОТЛОЖЕН до конца текущего разговора. Действие выполняется,
; пока владелец стоит в диалоге (реплика LLM), а пакеты события - включая
; force-greet со стартовой репликой сцены - не работают, пока НПС в диалоге.
; Квест события заводим, когда владелец свободен: тогда он сам подходит к
; игроку, и сцена играет свой штатный ход (hello-топик остаётся запасным входом).
Function StartEvent(Actor akSpeaker, String asEventName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pp_eventManager em = MPN_State.Em()
    If !em
        Return
    EndIf
    If asEventName == ""
        Return
    EndIf
    ; PETPLAY-AI: слот Ярла стартом по имени не работает (hold ставит Begin).
    ; PETPLAY-AI (0.18.0): визит к двору - сцена "Meeting with the Jarl" в
    ; общем массиве сцен, отдельного действия больше нет; её тело - VisitCourt
    If asEventName == "Meeting with the Jarl"
        VisitCourt(akSpeaker)
        Return
    EndIf
    ; PETPLAY-AI (0.14.0): строки сцены в каталоге нет - честный отказ сразу
    ; (прежде владелец узнавал об этом только после конца разговора)
    String row = em.MPN_EventRow(asEventName)
    If row == ""
        MPN_Events.SendFeedback("The scene '" + asEventName + "' could not start after all - conditions changed. Pick from your current scene list.", akSpeaker, Pet())
        Return
    EndIf
    ; PETPLAY-AI (0.14.0): блок ЯДРА (off/failed/dungeon/sense) - та же
    ; функция, что строит статус в каталоге: блокнутая сцена не в скоупе
    ; и по памяти не запускается
    ; PETPLAY-AI (0.16.0): ядро отвечает и за занятость сценой (busy), и за
    ; кулдауны (cooldown) - ниже остались только очереди отложенных стартов
    String core = MPN_Blocks.CoreBlock("scene", asEventName, MPN_Blocks.RowTags(row))
    If core != ""
        MPN_Blocks.Trace("scene", asEventName, core)
        MPN_Events.SendFeedback(MPN_Blocks.Refusal("scene", asEventName, core), akSpeaker, Pet())
        Return
    EndIf
    ; PETPLAY-AI: питомец уже на ночной привязи (сцена ядра, см. 0.13.0):
    ; вторая сцена поверх не нужна - ночь дойдёт до утра
    If (Self as MPN_Scenes).NightRunning()
        MPN_Events.SendFeedback("Your pet is already on display for the night - let morning come first.", akSpeaker, Pet())
        Return
    EndIf
    ; PETPLAY-AI (0.13.0): сцена ядра уже ждёт конца разговора
    If (Self as MPN_Scenes).StartPending()
        MPN_Events.SendFeedback("The night on display is already set to begin - let it start first.", akSpeaker, Pet())
        Return
    EndIf
    If mpnPendingEventName != ""
        MPN_Events.SendFeedback("A scene (" + mpnPendingEventName + ") is already set to begin - let it start first.", akSpeaker, Pet())
        Return
    EndIf
    If em.eventRunning
        String running = ""
        pc_DealsQuest dn = MPN_State.Deals()
        If dn
            running = dn.RunningEventName()
        EndIf
        MPN_Events.SendFeedback("A scene is already running (" + running + ") - let it finish first.", akSpeaker, Pet())
        Return
    EndIf
    ; PETPLAY-AI (0.14.0): правда плагина - та же функция, что строит каталог
    ; (MPN_EventBlockReason): место и окно повторов отказывают сразу, тексты
    ; прежние, дословно. "busy" здесь не проверяем: источник перепроверит его
    ; перед самым стартом, после конца разговора (Кейс 12/08: Walkies,
    ; запущенная в таверне, молча умирала в execute() и вешала менеджер
    ; событий - теперь её не пускает проверка места)
    String code = MPN_Blocks.RowCode(row)
    If code == "place" || code == "repeat"
        MPN_Blocks.Trace("scene", asEventName, code)
        MPN_Events.SendFeedback(MPN_Blocks.RowText(row) + ".", akSpeaker, Pet())
        Return
    EndIf
    mpnPendingEventName = asEventName
    mpnPendingEventOwner = akSpeaker
    mpnEventWaitTries = 0
    NoteActivity("event", asEventName)
    RegisterForSingleUpdate(3.0)
    ; фидбек в тот же ход: сцена начнётся сама после разговора - ИИ должен
    ; подвести к ней словами в этой же реплике (механика безмолвна)
    MPN_Events.SendFeedback("The scene '" + asEventName + "' is set and will begin on its own the moment your talk is over. Lead into it with your own words now.", akSpeaker, Pet())
EndFunction

; ===========================================================================
; Визит к двору (Meeting with the Jarl: регистрация / коронация Crown Pet)
; ===========================================================================

; ИИ ведёт питомца к двору текущего холда. Что там будет - решает сам мод:
; если питомец не зарегистрирован - регистрация, если тан и обещание
; должно - коронация (зеркало ванильного DebugStart). Встреча у ярла идёт
; по своему сценарию (поводок, трон, наблюдение, плата); реплику-подводку
; говорит ИИ. Старт отложен до конца разговора - как у сцен.
; PETPLAY-AI (0.18.0): отдельного действия PetplayCourtVisit больше нет -
; визит стоит в массиве сцен строкой "Meeting with the Jarl" (источник "mp",
; вне выборки: пока в холде есть дело, строка всегда в списке владельца) и
; стартует через StartEvent - маршрутизатор моста зовёт его для этой строки.
Function VisitCourt(Actor akSpeaker)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_DealsQuest d = MPN_State.Deals()
    If !d
        Return
    EndIf
    ppc_customEvent09 j9 = d.JarlSlot()
    If !j9
        Return
    EndIf
    ; PETPLAY-AI (0.14.0): блок ЯДРА - как у остальных событий: без дела у
    ; двора строка блокнута, и визит не стартует ни из списка, ни по памяти
    String core = MPN_Blocks.CoreBlock("scene", "Meeting with the Jarl", "town")
    If core != ""
        MPN_Blocks.Trace("scene", "Meeting with the Jarl", core)
        ; PETPLAY-AI (0.16.0): визит - сцена, отказ получает текст СЦЕНЫ;
        ; имя - "Meeting with the Jarl", как владелец знает его по строке
        ; Lately (решение пользователя 2026-12-12)
        MPN_Events.SendFeedback(MPN_Blocks.Refusal("scene", "Meeting with the Jarl", core), akSpeaker, Pet())
        Return
    EndIf
    Int h = j9.HoldHere()
    If h < 0
        MPN_Events.SendFeedback("There is no court to visit here - this is decided inside the walls of a hold capital.", akSpeaker, Pet())
        Return
    EndIf
    If mpnPendingCourt || mpnPendingEventName != ""
        MPN_Events.SendFeedback("A scene is already set to begin - let it start first.", akSpeaker, Pet())
        Return
    EndIf
    ; PETPLAY-AI (0.13.0): питомец заперт на витрине до утра или ночь уже
    ; назначена - к двору его не вести
    If (Self as MPN_Scenes).NightRunning() || (Self as MPN_Scenes).StartPending()
        MPN_Events.SendFeedback("Your pet is on display until morning - the court can wait.", akSpeaker, Pet())
        Return
    EndIf
    pp_eventManager em = MPN_State.Em()
    If em && em.eventRunning
        String running = ""
        pc_DealsQuest dn = MPN_State.Deals()
        If dn
            running = dn.RunningEventName()
        EndIf
        MPN_Events.SendFeedback("A scene is already running (" + running + ") - let it finish first.", akSpeaker, Pet())
        Return
    EndIf
    ; незачем: уже зарегистрирован, коронация не должна
    If j9.IsRegistered(h) && !j9.CrownPending(h)
        MPN_Events.SendFeedback("There is nothing to do at the court of " + j9.HoldName(h) + " - your pet is registered there already.", akSpeaker, Pet())
        Return
    EndIf
    mpnPendingCourt = True
    NoteActivity("event", "Meeting with the Jarl")
    RegisterForSingleUpdate(3.0)
    MPN_Events.SendFeedback("The court visit is set: it begins on its own the moment your talk is over. Tell your pet where you two are going.", akSpeaker, Pet())
EndFunction

Event OnUpdate()
    ; --- визит к двору: ждём конца разговора, затем старт (force-greet
    ; встречи должен сработать на свободном владельце) ---
    If mpnPendingCourt
        pp_eventManager em = MPN_State.Em()
        pc_DealsQuest d = MPN_State.Deals()
        ; 0.23.0: на паузе мода отложенный старт снимается, как при выключенном AI-режиме
        If !em || !d || !MPN_State.IsOn() || MPN_State.IsSuspended()
            mpnPendingCourt = False
            Return
        EndIf
        Actor owner = em.spouse
        If owner && owner.IsInDialogueWithPlayer() && mpnEventWaitTries < 45
            mpnEventWaitTries += 1
            RegisterForSingleUpdate(2.0)
            Return
        EndIf
        mpnPendingCourt = False
        mpnEventWaitTries = 0
        ppc_customEvent09 j9 = d.JarlSlot()
        If !j9
            Return
        EndIf
        Int h = j9.HoldHere()
        String err = j9.DebugStart()
        Actor own = em.spouse
        If err == ""
            ; PETPLAY-AI (0.16.0): визит к двору - сцена: пока идёт, ничего не
            ; начинается, кулдауны - с его конца (ключ - строка каталога:
            ; вид "scene", имя - как в истории, "Meeting with the Jarl")
            MPN_Blocks.SceneBegan("scene", "Meeting with the Jarl")
            If own && h >= 0
                MPN_Events.SendCourtStarted(j9.HoldName(h), own, Pet())
            EndIf
        ElseIf own
            MPN_Events.SendFeedback("The court visit cannot begin: " + err + ".", own, Pet())
        EndIf
        Return
    EndIf
    ; --- фаза ожидания: разговор окончен? заводим квест сцены ---
    If mpnPendingEventName != ""
        pp_eventManager em = MPN_State.Em()
        If !em || !MPN_State.IsOn() || MPN_State.IsSuspended()      ; 0.23.0: пауза мода - как выключенный AI-режим
            mpnPendingEventName = ""
            mpnPendingEventOwner = None
            Return
        EndIf
        Actor owner = em.spouse
        If !owner
            owner = mpnPendingEventOwner
        EndIf
        Actor who = mpnPendingEventOwner
        If !who
            who = owner
        EndIf
        ; игрок может продолжать разговор - force-greet не работает, пока
        ; владелец в диалоге; ждём конца (но не дольше ~90 секунд)
        If owner && owner.IsInDialogueWithPlayer() && mpnEventWaitTries < 45
            mpnEventWaitTries += 1
            RegisterForSingleUpdate(2.0)
            Return
        EndIf
        String name = mpnPendingEventName
        mpnPendingEventName = ""
        mpnPendingEventOwner = None
        mpnEventWaitTries = 0
        If em.eventRunning
            If who
                MPN_Events.SendFeedback("Another scene started while you talked - the scene '" + name + "' was dropped.", who, Pet())
            EndIf
            Return
        EndIf
        ; PETPLAY-AI (0.13.0): перепроверка ночи ядра - её могли завести тем же
        ; ответом, что и эту сцену (её отложенный старт уходит раньше нашего)
        If (Self as MPN_Scenes).NightRunning()
            If who
                MPN_Events.SendFeedback("The night on display began while you talked - the scene '" + name + "' was dropped.", who, Pet())
            EndIf
            Return
        EndIf
        If em.startEventByName(name, True)
            ; PETPLAY-AI (0.16.0): сцена идёт - называем ядрю её ключ (флаг
            ; уже поставил крючок pp_eventManager.setEventRunning): до конца
            ; сцены не начинается ничего, с конца - кулдауны. Сцена могла
            ; умереть ещё внутри execute() - мёртвую не объявляем (её снимет
            ; ветвь смерти на первом «пинке»)
            If em.eventRunning && !MPN_Events.SlotDead(em, name)
                MPN_Blocks.SceneBegan("scene", name)
            EndIf
            ; PETPLAY-AI: «the scene begins» объявляем НЕ здесь, а на первом
            ; «пинке» (~5 с): если сцена - фальстарт (квест свернулся, не то
            ; место/время), она к этому моменту уже закроется, и вместо ложного
            ; объявления LLM получит честный фидбек
            mpnEventAnnounceName = name
            mpnEventAnnounceOwner = who
            mpnEventKickLeft = 3
            RegisterForSingleUpdate(5.0)
        ElseIf who
            MPN_Events.SendFeedback("The scene '" + name + "' could not start after all - conditions changed. Pick from your current scene list.", who, Pet())
        EndIf
        Return
    EndIf
    ; --- фаза "пинков": сцена запущена - объявляем её (только когда реально
    ; идёт) и перепроверяем пакеты владельца, чтобы force-greet сработал ---
    If mpnEventKickLeft > 0
        pp_eventManager em = MPN_State.Em()
        ; PETPLAY-AI (0.12.1): ЕДИНАЯ ветка смерти сцены. До сюда доходит
        ; только стартовавшая сцена (startEventByName вернул true: eventStart
        ; + execute отработали) - значит "did not begin - the place or the
        ; time" здесь всегда ЛОЖЬ (место/время уже проверил гейт StartEvent).
        ; Честный диагноз: сцена началась и закрылась сама изнутри.
        ; Два способа умереть: (а) Pet Project-квесты снимают менеджер сами
        ; (инн-сцена: endInnStop) - eventRunning уже false; (б) слоты Мотры
        ; молча зовут свой eventDone, менеджер остаётся "running" навсегда -
        ; ловит SlotDead (кейс Walkies 12/08). В 0.12.0 моя ветка rescues
        ; стояла НИЖЕ старого фальстарт-кэтч-олла и (а) съедалась им -
        ; кейс Silver-Blood Inn 12/08: старый текст, ноль спаса.
        If !em || !em.eventRunning || MPN_Events.SlotDead(em, mpnEventAnnounceName)
            ; PETPLAY-AI (0.12.1): единая ветка смерти сцены. До сюда доходит
            ; только стартовавшая сцена (startEventByName вернул true:
            ; eventStart + execute отработали) - значит "did not begin - the
            ; place or the time" здесь всегда ЛОЖЬ (место/время уже проверил
            ; гейт StartEvent). Честный диагноз: сцена началась и закрылась
            ; сама изнутри. Два способа умереть: (а) Pet Project-квесты снимают
            ; менеджер сами (инн-сцена: endInnStop) - eventRunning уже false;
            ; (б) слоты Мотры молча зовут свой eventDone, менеджер остаётся
            ; "running" навсегда - ловит SlotDead (кейс Walkies 12/08).
            ; PETPLAY-AI (0.13.0): авто-спас В3' УДАЛЁН (решение пользователя):
            ; решения принимает только владелец - при смерти сцены MP он
            ; получает честный foundered-отчёт и волен сам выбрать свою сцену
            ; ("A night on display") из скоупа. Смерть сцены = только диагноз.
            If mpnEventAnnounceName != "" && mpnEventAnnounceOwner
                If em
                    em.lib.log("[ServitudeNet] scene '" + mpnEventAnnounceName + "' closed itself at once")
                    ; PETPLAY-AI (0.14.0): сцена умерла при старте в этом месте -
                    ; блокнута здесь до ручного включения (решение пользователя;
                    ; снять - кнопка MCM "Re-enable failed scenes"). Менеджер
                    ; потерян (!em) - вину сцены не записываем
                    MPN_Blocks.NoteFailed(mpnEventAnnounceName)
                EndIf
                MPN_Events.SendEventFoundered(mpnEventAnnounceName, mpnEventAnnounceOwner, Pet())
                MPN_Events.SendFeedback("The '" + mpnEventAnnounceName + "' scene began but could not find its footing here - this hall lacks what it needs. Try another scene, or have your way with your pet.", mpnEventAnnounceOwner, Pet())
            EndIf
            ; менеджер ещё "running" с мёртвым слотом (сцены Мотры) -
            ; снимаем сами, без награды (флаг 0.9.4 - событие не состоялось)
            If em && em.eventRunning
                StorageUtil.SetIntValue(None, "MPN_EventAbort", 1)
                em.resetEventState(True)
            EndIf
            ; PETPLAY-AI (0.16.0): флаг сцены гасим и сами - сцена могла умереть
            ; внутри execute(), до того как мы назвали её ключ. Кулдаун
            ; мёртвой сцены не стартует (happened = False)
            MPN_Blocks.SceneEnded(False)
            mpnEventAnnounceName = ""
            mpnEventAnnounceOwner = None
            mpnEventKickLeft = 0
            Return
        EndIf
        ; сцена реально идёт - «the scene begins» только сейчас
        If mpnEventAnnounceName != ""
            If mpnEventAnnounceOwner
                MPN_Events.SendEventStarted(mpnEventAnnounceName, mpnEventAnnounceOwner, Pet())
            EndIf
            mpnEventAnnounceName = ""
            mpnEventAnnounceOwner = None
        EndIf
        Actor owner = em.spouse
        If owner && owner.IsInDialogueWithPlayer() && mpnEventWaitTries < 60
            ; ещё говорим - пакеты не переоценятся; ждём дальше
            mpnEventWaitTries += 1
            RegisterForSingleUpdate(4.0)
            Return
        EndIf
        mpnEventWaitTries = 0
        mpnEventKickLeft -= 1
        If owner
            ; PETPLAY-AI (0.10.0): FG-фельдшер - Pet Project-сцены ждут
            ; ванильный форс-грит владельца (их реплики - диалоги из esp,
            ; текст-пути нет); если он так и не заговорил, подводим его
            ; вплотную к игроку: патфайндинг через двери/углы - главная
            ; причина молчащего FG (кейс Shop assistant, Маркарф 12/07)
            If !owner.IsInDialogueWithPlayer() && owner.GetDistance(Pet()) > 600.0
                Float a = Pet().GetAngleZ()
                owner.MoveTo(Pet(), 120.0 * Math.Sin(a), 120.0 * Math.Cos(a), 0.0)
            EndIf
            owner.EvaluatePackage()
        EndIf
        If mpnEventKickLeft > 0
            RegisterForSingleUpdate(8.0)
        EndIf
    EndIf
EndEvent

; ===========================================================================
; Поручения (pet quests)
; ===========================================================================

; ИИ посылает питомца на поручение: тип из меню, адресата и награду выбирает
; мод, устройства - по MCM-шансам; реплику говорит ИИ.
Function AssignErrand(Actor akSpeaker, String asErrandType)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_PetQuests pq = MPN_State.PQ()
    If !pq
        Return
    EndIf
    ; PETPLAY-AI (0.14.0): блок ЯДРА для известного типа поручения - та же
    ; функция, что строит статус в каталоге (правило смысла: поручениям нужны
    ; люди - город или дом; отказ прежний, дословно)
    String row = pq.MPN_ErrandRowByType(asErrandType)
    If row != ""
        String core = MPN_Blocks.CoreBlock("errand", MPN_Blocks.RowName(row), MPN_Blocks.RowTags(row))
        If core != ""
            MPN_Blocks.Trace("errand", MPN_Blocks.RowName(row), core)
            MPN_Events.SendFeedback(MPN_Blocks.Refusal("errand", MPN_Blocks.RowName(row), core), akSpeaker, Pet())
            Return
        EndIf
    EndIf
    String err = pq.MPN_AssignErrandAI(asErrandType)
    If err != ""
        MPN_Events.SendFeedback("The errand cannot be given: " + err + ".", akSpeaker, Pet())
        Return
    EndIf
    MPN_Events.SendErrandEvent("assigned", pq.MPN_ErrandAssignedText(), akSpeaker, Pet())
    ; PETPLAY-AI (0.16.0): кулдауны поручения - с момента выдачи; ключ -
    ; имя из каталога (нейросеть могла назвать тип не точно, напр. "deliver")
    String cdName = asErrandType
    If row != ""
        cdName = MPN_Blocks.RowName(row)
    EndIf
    MPN_Blocks.StartCooldowns("errand", cdName)
    NoteActivity("errand", asErrandType)
EndFunction

; ===========================================================================
; Наказания и связь
; ===========================================================================

; Наказать: механика Punish без сторибокса - реплику говорит ИИ.
Function PunishPet(Actor akSpeaker, String asOffense, Float afBondLoss, Int aiTakeGold)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_Owner ow = MPN_State.OwnerQ()
    If !ow
        Return
    EndIf
    If asOffense == ""
        asOffense = "disappointing their owner"
    EndIf
    Int taken = ow.PunishSilent(asOffense, afBondLoss, aiTakeGold == 1)
    MPN_Events.SendPunishmentEvent(asOffense, afBondLoss, taken, akSpeaker, Pet())
    NoteActivity("", "")
EndFunction

; Похвалить или охладить: изменение bond с записью причины.
; Ограничения: разовое изменение -5..+5, не чаще одного раза в 3 игровых часа
; (наказания через ServitudeNetPunishPet кулдауном не связаны - это отдельное решение).
Function AdjustBond(Actor akSpeaker, Float afChange, String asReason)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_Owner ow = MPN_State.OwnerQ()
    If !ow
        Return
    EndIf
    ; кулдаун: 3 игровых часа между изменениями bond "словом"
    Float last = StorageUtil.GetFloatValue(None, "MPN_LastBondAdj", -1.0)
    Float now = Utility.GetCurrentGameTime()
    If last > 0.0 && now - last < 3.0 / 24.0
        MPN_Events.SendFeedback("You have already judged your pet's bond recently - your words alone will have to do for now.", akSpeaker, Pet())
        Return
    EndIf
    ; разовое изменение ограничено: -5..+5
    Float change = PapyrusUtil.ClampFloat(afChange, -5.0, 5.0)
    If change == 0.0
        Return
    EndIf
    If asReason == ""
        asReason = "the owner's judgement"
    EndIf
    StorageUtil.SetFloatValue(None, "MPN_LastBondAdj", now)
    ow.AddBond(change, asReason)
    MPN_Events.SendBondEvent(change, ow.Bond, asReason, akSpeaker, Pet())
    NoteActivity("", "")
EndFunction

; Простить: снять висящее нарушение без наказания.
Function ForgiveOffense(Actor akSpeaker)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    pc_Owner ow = MPN_State.OwnerQ()
    pc_DealsQuest d = MPN_State.Deals()
    If !ow
        Return
    EndIf
    ow.Debt = 0
    If d
        d.PunishPending = False
    EndIf
    MPN_Events.SendForgivenEvent(akSpeaker, Pet())
    NoteActivity("", "")
EndFunction
