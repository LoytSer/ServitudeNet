Scriptname MPN_Events Hidden
{Отправка событий SkyrimNet для MothrasPetplayAI - готовым человеческим текстом
(паттерн SkyrimNet_Leashed): содержимое читаемо в любом представлении -
дашборд, контекст сцены, память. Структурированные схемы (JSON) сознательно
не используем: они требуют регистрации при каждой загрузке и в дашборде
отображаются сырой строкой.}

; --- типы событий (видны нейросети в контексте сцены; в истории SkyrimNet
; тип показывается с пробелами вместо подчёркиваний - "ServitudeNet bond") ---
; PETPLAY-AI (0.18.2): типы названы под имя мода - ServitudeNet_* вместо
; petplay_* (решение пользователя 2026-12-14: в истории SkyrimNet мод должен
; называться ServitudeNet). Прежние записи истории остаются со старыми
; тегами - это история, её не переписываем. Настроек SkyrimNet, привязанных
; к именам типов, нет (config/Events.yaml наших типов не знает) - ничего не
; осиротело. PETPLAY-AI (0.18.3): имя мода в тексте событий SendAIEvent -
; тоже ServitudeNet (согласовано с пользователем).
; PETPLAY-AI (0.17.0): для владельца сделки - rules (решение пользователя),
; поэтому и тип события ..._rule; до этого был petplay_deal.
String Function TypeDeal() Global
    Return "ServitudeNet_rule"
EndFunction

String Function TypeOffense() Global
    Return "ServitudeNet_offense"
EndFunction

String Function TypePunishment() Global
    Return "ServitudeNet_punishment"
EndFunction

String Function TypeBond() Global
    Return "ServitudeNet_bond"
EndFunction

String Function TypeAI() Global
    Return "ServitudeNet_ai"
EndFunction

String Function TypeEvent() Global
    Return "ServitudeNet_event"
EndFunction

String Function TypeErrand() Global
    Return "ServitudeNet_errand"
EndFunction

; PETPLAY-AI (0.21.0): разовые действия (трюки) - свой тип события в истории
String Function TypeTrick() Global
    Return "ServitudeNet_trick"
EndFunction

; --- отправка ---

Function SendDealEvent(String action, String deal, String details, Actor akOwner, Actor akPet) Global
    String o = akOwner.GetDisplayName()
    String p = akPet.GetDisplayName()
    String text = ""
    If action == "offered"
        text = o + " set a new rule for " + p + ": " + deal + " - " + details
    ElseIf action == "kept"
        ; PETPLAY-AI (0.20.0): истёкшее правило - без вердикта "выдержано"
        text = "The rule '" + deal + "' on " + p + " is no longer in effect - it waits for " + o + "'s word"
    ElseIf action == "completed"
        text = o + " released " + p + " from the rule '" + deal + "' and gave a small reward"
    ElseIf action == "broken"
        text = o + " declared the rule broken: " + deal
        If details != ""
            text = text + " (" + details + ")"
        EndIf
    ElseIf action == "ended"
        text = o + " lifted the rule '" + deal + "' by their own decision"
        If details != ""
            text = text + " (" + details + ")"
        EndIf
    ElseIf action == "closed"
        text = "The rule '" + deal + "' ran out of time waiting for " + o + "'s word and ended on its own"
    Else
        text = o + " " + action + " the rule: " + deal
    EndIf
    SkyrimNetApi.RegisterEvent(TypeDeal(), text + ".", akOwner, akPet)
EndFunction

Function SendOffenseEvent(String offense, Int weight, Actor akOwner, Actor akPet) Global
    String text = akOwner.GetDisplayName() + " learned of an offense: " + akPet.GetDisplayName() + " " + OffensePhrase(offense) + "."
    SkyrimNetApi.RegisterEvent(TypeOffense(), text, akOwner, akPet)
EndFunction

Function SendForgivenEvent(Actor akOwner, Actor akPet) Global
    String text = akOwner.GetDisplayName() + " forgave " + akPet.GetDisplayName() + " and let the matter drop."
    SkyrimNetApi.RegisterEvent(TypeOffense(), text, akOwner, akPet)
EndFunction

Function SendPunishmentEvent(String reason, Float bondLoss, Int goldTaken, Actor akOwner, Actor akPet) Global
    String o = akOwner.GetDisplayName()
    String text = o + " punished " + akPet.GetDisplayName() + " for " + reason + " (bond -" + (bondLoss as Int)
    If goldTaken > 0
        text = text + ", " + goldTaken + " gold taken as compensation"
    EndIf
    text = text + ")."
    SkyrimNetApi.RegisterEvent(TypePunishment(), text, akOwner, akPet)
EndFunction

Function SendBondEvent(Float change, Float value, String reason, Actor akOwner, Actor akPet) Global
    String sign = "-"
    Float mag = change
    If change >= 0.0
        sign = "+"
    Else
        mag = change * -1.0
    EndIf
    String text = akOwner.GetDisplayName() + " judged " + akPet.GetDisplayName() + ": bond " + sign + (mag as Int) + " (" + reason + "), now " + (value as Int) + "/100."
    SkyrimNetApi.RegisterEvent(TypeBond(), text, akOwner, akPet)
EndFunction

Function SendAIEvent(Bool enabled, Actor akOwner, Actor akPet) Global
    String text = "ServitudeNet control disabled: the mod's own scripts decide again."
    If enabled
        text = "ServitudeNet control enabled: the owner now decides rules and punishments himself, in his own words."
    EndIf
    SkyrimNetApi.RegisterEvent(TypeAI(), text, akOwner, akPet)
EndFunction

; Владелец запустил событие Pet Project по своему решению.
Function SendEventStarted(String eventName, Actor akOwner, Actor akPet) Global
    String text = akOwner.GetDisplayName() + " decided it is time for " + eventName + " - the scene begins."
    SkyrimNetApi.RegisterEvent(TypeEvent(), text, akOwner, akPet)
EndFunction

; Сцена не началась (фальстарт: не то место/время) - честная запись вместо «begins».
; PETPLAY-AI (0.12.1): SendEventFailed удалён - его текст ("did not begin -
; the place or the time was not right") был ложью для всех своих вызовов:
; до ветки смерти доходит только уже стартовавшая сцена (startEventByName
; вернул true), место/время проверены гейтом StartEvent. Замена -
; SendEventFoundered ("began but could not find its footing").

; PETPLAY-AI (0.12.0): сцена НАЧАЛАСЬ и умерла изнутри (не место/время - они
; были честно проверены гейтами). Кейс: Pet Project ищет место привязи по
; хардкоду (16 ванильных таверен + конкретные статик-формы) и в модлисте
; игрока ожидаемого статика может не быть - сцена умирает на старте.
; "Foundered" = "начала и не нашла опоры" - честный диагноз, не "place or
; the time".
Function SendEventFoundered(String eventName, Actor akOwner, Actor akPet) Global
    String text = akOwner.GetDisplayName() + " set the scene '" + eventName + "', but it began and could not find its footing here - the hall lacks what it needs."
    SkyrimNetApi.RegisterEvent(TypeEvent(), text, akOwner, akPet)
EndFunction

; Владелец решил вести питомца к двору (регистрация или коронация).
; PETPLAY-AI (0.11.0): мёртв ли слот события при "живом" менеджере.
; Слоты Мотры (ppc_eventSlot) в execute() при "не то место/время" молча
; зовут eventDone - сам слот мёртв, а eventRunning менеджера повисает
; навсегда (кейс 12/08: Walkies в таверне - объявили "begins", а в игре
; ничего, ни награды, ни срыва). События Pet Project - не ppc_eventSlot,
; их жизненным циклом управляют их квесты: считаем живыми.
Bool Function SlotDead(pp_eventManager em, String eventName) Global
    If !em || !em.eventRunning || eventName == ""
        Return False
    EndIf
    Int i = 0
    While i < em.eventList.Length
        pp_baseEvent e = em.eventList[i]
        If !e
            Return False
        ElseIf e.eventName == eventName
            ppc_eventSlot s = e as ppc_eventSlot
            If s
                Return !s.running
            EndIf
            Return False
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

Function SendCourtStarted(String holdName, Actor akOwner, Actor akPet) Global
    String text = akOwner.GetDisplayName() + " decided it is time to present " + akPet.GetDisplayName() + " at the court of " + holdName + "."
    SkyrimNetApi.RegisterEvent(TypeEvent(), text, akOwner, akPet)
EndFunction

; Владелец понял, что питомца можно представить Crown Pet (CheckCrown в AI-режиме).
Function SendCrownIdea(String holdName, Actor akOwner, Actor akPet) Global
    String text = akOwner.GetDisplayName() + " saw that " + akPet.GetDisplayName() + ", the Thane of " + holdName + " and their registered pet, could be presented to its court as the Crown Pet."
    SkyrimNetApi.RegisterEvent(TypeEvent(), text, akOwner, akPet)
EndFunction

; Короткое событие-обратная связь для LLM (например, отказ действия).
; PETPLAY-AI (0.18.2): тип короткоживущего события - тоже под имя мода
; (был "petplay"); идентификатор события mpn_feedback прежний.
Function SendFeedback(String text, Actor akOwner, Actor akPet) Global
    SkyrimNetApi.RegisterShortLivedEvent("mpn_feedback", "ServitudeNet_feedback", text, "", 15000, akOwner, akPet)
EndFunction

; Поручения (pet quests): владелец дал поручение нейросети или питомец
; выполнил его (мост узнаёт через ModEvent "MPN_Errand").
Function SendErrandEvent(String action, String details, Actor akOwner, Actor akPet) Global
    String text = ""
    If action == "assigned"
        text = akOwner.GetDisplayName() + " gave " + akPet.GetDisplayName() + " an errand: " + details + "."
    ElseIf action == "done"
        text = akPet.GetDisplayName() + " finished the errand " + akOwner.GetDisplayName() + " gave them (" + details + ")."
    Else
        text = akOwner.GetDisplayName() + " errand: " + details
    EndIf
    SkyrimNetApi.RegisterEvent(TypeErrand(), text + ".", akOwner, akPet)
EndFunction

; PETPLAY-AI (0.21.0): владелец велел трюк - разовое действие (в MP это
; мгновенная сделка). Оно происходит сразу, поэтому событие говорит о нём
; как о случившемся.
Function SendTrickEvent(String name, Actor akOwner, Actor akPet) Global
    String text = akOwner.GetDisplayName() + " had " + akPet.GetDisplayName() + " do the '" + name + "' trick."
    SkyrimNetApi.RegisterEvent(TypeTrick(), text, akOwner, akPet)
EndFunction

; Как нарушение называется для владельца. Внутри Mothra's Petplay
; сорванная сделка так и записана - "broken deal" (тот же знак читает и
; ванильный режим при выключенном AI), поэтому знак не меняется: владельцу
; он переводится здесь. PETPLAY-AI (0.17.0): для владельца сделки - rules.
String Function OffenseText(String offense) Global
    If offense == "broken deal" || offense == "broken rule"
        Return "broken rule"
    EndIf
    Return offense
EndFunction

; Человеческая формулировка нарушения для текста события.
String Function OffensePhrase(String offense) Global
    If offense == "broken deal" || offense == "broken rule"
        Return "broke a rule"
    ElseIf offense == "arrested"
        Return "got arrested"
    EndIf
    Return offense
EndFunction
