Scriptname MPN_Scenes extends Quest
{Собственные ивенты ядра - сцены, которых нет ни в одном плагине. Первая:
"A night on display" (0.13.0; до этого жила в MPN_Bridge авто-спасом
инн-сцены Mothra's Petplay).

ИНВАРИАНТ ЯДРА (0.13.0): этот скрипт НЕ ссылается на pc_/pp_/ppc_* и на
формы MothrasPetplay.esp. Ядро говорит с миром через ванильные формы
Skyrim.esm, StorageUtil-ключи (ABI ядра: MPN_Barred, MPN_Hist; о состоянии
плагинов - только по ключам, напр. "MPN_EventRunning" от моста), SkyrimNetApi
и свою контентную зависимость - Devious Devices: Contraptions (без DDC сцена
честно не предлагается). Направление вызовов одно: плагины и мост спрашивают
ядро (NightRunning/StartPending/IsCoreScene/SceneCatalog/OnLoadRearm), ядро
никого не спрашивает. С 0.14.0 сцена - источник каталога ядра (MPN_Blocks):
строка "name|tags|code|text" - теги и код блока сообщает здесь, а правила
данжа и смысла, статусы и скоуп решает ядро. С 0.16.0 ночь - СЦЕНА для ядра:
SceneBegan в начале ночи (до утра не начинается ничего), SceneEnded(True)
утром - кулдауны сцены отсчитываются с её конца. С 0.17.0 "A night on
display" обозначена как SCENE всюду, где её видят владелец и игрок (решение
пользователя: все ивенты мода делятся на scenes, rules и errands): действие
OwnerStartScene зовёт её "your own scene", в промпте она стоит в списке
"Scenes you can start right now", в панели - в группе Scenes вкладки Own
Events. Своего kind "o" и отдельного действия она не теряет: сцена
принадлежит ядру, а не плагину MP.}

; --- состояние ночной сцены ---
ObjectReference mpnNightFurn = None     ; поставленный contraption (None = ночи нет)
ObjectReference mpnNightMarker = None   ; его маркер (убирается утром вместе с мебелью)
Actor mpnNightOwner = None              ; владелец, устроивший текущую ночь
String mpnPendingScene = ""             ; сцена, ждущая конца разговора (отложенный старт)
Actor mpnPendingOwner = None
Int mpnWaitTries = 0                    ; сколько раз ждали выхода из диалога
Bool mpnSettle = False                  ; разговор окончен: постоять один тик моста до старта

; ===========================================================================
; Каталог собственных сцен (пул + словарь для промптов)
; ===========================================================================

String Function SceneNightName()
    Return "A night on display"
EndFunction

; Описание голосом владельца (формат строк пула: "Имя - описание")
String Function SceneNightDesc()
    Return "Have your own contraption set up in the inn's common room and leave your pet locked on it, on show to everyone, until morning"
EndFunction

; Это имя из нашего каталога? Регистронезависимого поиска в доступном
; Papyrus нет (StringUtil.ToLower не существует) - сравниваем без первой
; буквы: "ight on display" ловит и "Night…", и "night…".
Bool Function IsCoreScene(String asSceneName)
    Return StringUtil.Find(asSceneName, "ight on display") >= 0
EndFunction

; Идёт ли наша ночная сцена прямо сейчас (гейт для чужих стартов).
Bool Function NightRunning()
    Return mpnNightFurn != None
EndFunction

; Ждёт ли наша сцена конца разговора (гейт для чужих стартов).
Bool Function StartPending()
    Return mpnPendingScene != ""
EndFunction

; Единая правда о блоке собственной сцены (0.14.0): "" = может начаться
; прямо сейчас, иначе "code|предложение отказа". Эту же функцию зовут каталог
; (SceneCatalog) и действие (StartCoreScene) - дублей "пул + гейт" нет.
; Тексты - дословно прежние отказы действия. Правила ядра (off/failed/
; dungeon/sense) добавляет MPN_Blocks.CoreBlock.
String Function SceneBlockReason()
	If NightRunning()
		Return "busy|Your pet is already on display for the night - let morning come first"
	EndIf
	If StartPending()
		Return "busy|The night on display is already set to begin - let it start first"
	EndIf
	If SceneBarred(SceneNightName())
		Return "repeat|You made this scene not long ago - reach for something else this time"
	EndIf
	If !InInnCommonRoom()
		Return "place|The night on display wants an inn's common room - say where you two are staying, and call it again once you are there"
	EndIf
	If !Zadc()
		Return "place|You have no contraption of your own to set up here"
	EndIf
	If StorageUtil.GetIntValue(None, "MPN_EventRunning", 0) == 1
		Return "busy|A scene is already running - let it finish first"
	EndIf
	Return ""
EndFunction

; Теги собственной сцены (читает ядро - оно не знает, что такая сцена есть):
; town (таверна в городе - не данж и не глушь), heavy (сильно ограничивающая),
; long (ночь до утра).
String Function SceneTags()
	Return "town,heavy,long"
EndFunction

; Каталог собственных сцен ядра (формат строк - MPN_Blocks.Row): Bridge
; собирает из него статус каждого ивента и скоуп владельца.
String[] Function SceneCatalog()
	String[] rows = Utility.CreateStringArray(1)
	rows[0] = MPN_Blocks.Row(SceneNightName(), SceneTags(), SceneBlockReason(), SceneNightName() + " - " + SceneNightDesc())
	Return rows
EndFunction

; ===========================================================================
; Действие ядра OwnerStartScene: цель YAML, отложенный старт, тело сцены
; ===========================================================================

; True, когда действие может выполниться: AI-режим включён, говорит владелец.
Bool Function GuardOk(Actor akSpeaker)
    Return MPN_State.IsOn() && MPN_Compat.IsSkyrimNetCompatible() && MPN_State.IsOwner(akSpeaker)
EndFunction

; Цель YAML-действия OwnerStartScene: владелец запускает свой ивент по имени.
Function StartCoreScene(Actor akSpeaker, String asSceneName)
    If !GuardOk(akSpeaker)
        Return
    EndIf
    Actor pet = Game.GetPlayer()
	If !IsCoreScene(asSceneName)
		MPN_Events.SendFeedback("'" + asSceneName + "' is not one of your own scenes - pick a scene from your current list.", akSpeaker, pet)
		Return
	EndIf
	; PETPLAY-AI (0.14.0): блок ЯДРА (off/failed/dungeon/sense) - та же
	; функция, что строит статус в каталоге; отказ честный
	String core = MPN_Blocks.CoreBlock("o", SceneNightName(), SceneTags())
	If core != ""
		MPN_Blocks.Trace("o", SceneNightName(), core)
		MPN_Events.SendFeedback(MPN_Blocks.Refusal("o", SceneNightName(), core), akSpeaker, pet)
		Return
	EndIf
	; PETPLAY-AI (0.14.0): правда сцены - та же функция, что строит каталог
	String block = SceneBlockReason()
	If block != ""
		MPN_Events.SendFeedback(MPN_Blocks.BlockText(block) + ".", akSpeaker, pet)
		Return
	EndIf
	mpnPendingScene = SceneNightName()
    mpnPendingOwner = akSpeaker
    mpnWaitTries = 0
    mpnSettle = False
    NoteSceneActivity(SceneNightName())
    RegisterForSingleUpdate(3.0)
    ; фидбек в тот же ход: сцена начнётся сама после разговора - ИИ подводит
    ; к ней словами в этой же реплике (механика безмолвна - паттерн StartEvent)
    MPN_Events.SendFeedback("The night on display is set: your contraption goes up as soon as your talk is over. Lead into it with your own words now.", akSpeaker, pet)
EndFunction

; Отложенный старт: ждём конца разговора (ставить мебель, пока владелец в
; диалоге, нельзя - паттерн MPN_Actions: до 45 раз по 2 с), затем тело сцены.
Event OnUpdate()
    If mpnPendingScene == ""
        Return
    EndIf
    If !MPN_State.IsOn()
        CancelPending()
        Return
    EndIf
    Actor owner = mpnPendingOwner
    If owner && owner.IsInDialogueWithPlayer() && mpnWaitTries < 45
        mpnWaitTries += 1
        RegisterForSingleUpdate(2.0)
        Return
    EndIf
    ; разговор окончен. Постоять один тик моста (10 с): если в том же ответе
    ; владелец завёл и сцену Petplay, её отложенный старт (опрос каждые 2 с)
    ; уйдёт раньше, и ключ MPN_EventRunning успеет обновиться - иначе две
    ; сцены легли бы друг на друга
    If !mpnSettle
        mpnSettle = True
        RegisterForSingleUpdate(10.0)
        Return
    EndIf
    CancelPending()
    If !owner
        Return
    EndIf
    Actor pet = Game.GetPlayer()
    If NightRunning() || !InInnCommonRoom() || !Zadc()
        MPN_Events.SendFeedback("The night on display could not begin after all - conditions changed. Pick from your current lists.", owner, pet)
        Return
    EndIf
    If StorageUtil.GetIntValue(None, "MPN_EventRunning", 0) == 1
        MPN_Events.SendFeedback("Another scene started while you talked - the night on display was dropped.", owner, pet)
        Return
    EndIf
    ExecuteNight(owner)
EndEvent

Function CancelPending()
    mpnPendingScene = ""
    mpnPendingOwner = None
    mpnWaitTries = 0
    mpnSettle = False
EndFunction

; Тело сцены: свой contraption в общем зале таверны, питомец на витрине до
; утра. Постановка - паттерн TiePet (сцена у Ярла): маркер PlaceAtMe +
; BobTheBuilder по случайному contraption, LockActor + SetTimedRelease.
Function ExecuteNight(Actor owner)
    zadclibs zc = Zadc()
    If !zc
        Return
    EndIf
    Actor pet = Game.GetPlayer()
    ; ночь до 8:00, клэмп 1-8 ч (при timescale 60 это минуты реального времени)
    Float now = 8.0
    GlobalVariable gh = GameHourVar()
    If gh
        now = gh.GetValue()
    EndIf
    Float hours = 8.0 - now
    If hours <= 0.0
        hours += 24.0
    EndIf
    hours = PapyrusUtil.ClampFloat(hours, 1.0, 8.0)
    Float wakeHour = now + hours
    If wakeHour >= 24.0
        wakeHour -= 24.0
    EndIf
    Debug.Trace("[Petplay AI] night on display: setting up a contraption for the night (" + hours as Int + " h)")
    Float a = pet.GetAngleZ()
    ObjectReference marker = pet.PlaceAtMe(Game.GetFormFromFile(0x00000034, "Skyrim.esm"), 1, False, True)
    marker.SetPosition(pet.GetPositionX() + 160.0 * Math.Sin(a), pet.GetPositionY() + 160.0 * Math.Cos(a), pet.GetPositionZ())
    marker.SetAngle(0.0, 0.0, a)
    marker.Enable()
    Utility.Wait(0.5)
	ObjectReference furn = zc.BobTheBuilder(PickContraption(), marker)
	If !furn
		marker.Disable()
		marker.Delete()
		; PETPLAY-AI (0.14.0): сцена не встала в этом зале - блокнута здесь
		; до ручного включения (MPN_Blocks), чтобы владелец не бился об неё снова
		MPN_Blocks.NoteFailed(SceneNightName())
		MPN_Events.SendFeedback("The contraption would not set up in this hall - the night on display was dropped.", owner, pet)
		Return
	EndIf
    zadcFurnitureScript fs = furn as zadcFurnitureScript
    If fs
        fs.DestroyOnRemove = False      ; убираем утром сами
        fs.AllowRewardonEscape = False
        fs.DestroyKey = True
    EndIf
	If !zc.LockActor(pet, furn)
		furn.Disable()
		furn.Delete()
		marker.Disable()
		marker.Delete()
		MPN_Blocks.NoteFailed(SceneNightName())
		MPN_Events.SendFeedback("Your pet could not be locked on the contraption - the night on display was dropped.", owner, pet)
		Return
	EndIf
    zc.SetTimedRelease(furn, hours as Int, True)    ; DD снимет лок по сроку сам
    mpnNightFurn = furn
    mpnNightMarker = marker
    mpnNightOwner = owner
    ; PETPLAY-AI (0.16.0): сцена идёт - ядро блокирует прочие ивенты до утра
    ; (busy), кулдауны начнутся с конца сцены (MorningCleanup)
    MPN_Blocks.SceneBegan("o", SceneNightName())
    StorageUtil.SetFloatValue(None, "MPN_SceneWakeHour", wakeHour)
    String petName = pet.GetDisplayName()
    ; факт - всем в зале (посетители видят питомца и реагируют живым диалогом);
    ; наррация - владельцу: он говорит о своей выходке сам, своими словами
    SkyrimNetApi.RegisterPersistentEvent("With a word to the innkeeper, " + owner.GetDisplayName() + " had their own contraption set up in the common room - " + petName + " is locked on it, on display for the night.", pet, None)
    SkyrimNetApi.DirectNarration("You had your own contraption set up in the common room and put your pet on it - " + petName + " will spend the night on display before the whole room. Speak of it as you please.", owner, pet)
    ; ускорение ночи: timescale -> 60, прежнее значение - в ключ (утром
    ; вернём). Уже разогнанное время базой не считаем (чужое ускорение или
    ; неснятая ночь) - берём прежнее сохранённое, иначе ванильные 20
    GlobalVariable tsVar = TimeScaleVar()
    If tsVar
        Float ts = tsVar.GetValue()
        If ts < 1.0 || ts >= 60.0
            ts = StorageUtil.GetFloatValue(None, "MPN_SceneTimeScale", 20.0)
            If ts < 1.0 || ts >= 60.0
                ts = 20.0
            EndIf
        EndIf
        StorageUtil.SetFloatValue(None, "MPN_SceneTimeScale", ts)
        tsVar.SetValue(60.0)
    EndIf
    RegisterForSingleUpdateGameTime(hours)
EndFunction

; Утро: DD уже снял лок по сроку (страховка ниже на случай сбоя) - убираем
; мебель, возвращаем timescale и объявляем освобождение.
Event OnUpdateGameTime()
    If mpnNightFurn
        MorningCleanup()
    EndIf
EndEvent

Function MorningCleanup()
    ObjectReference furn = mpnNightFurn
    ObjectReference marker = mpnNightMarker
    Actor owner = mpnNightOwner
    mpnNightFurn = None
    mpnNightMarker = None
    mpnNightOwner = None
    ; PETPLAY-AI (0.16.0): ночь состоялась - кулдауны сцены (глобальный и её
    ; собственный) отсчитываются с этого утра (решение пользователя: у сцен
    ; кулдаун начинается после завершения). Ключ называем снова: за ночь флаг
    ; могла перезаписать чужая сцена менеджера событий (без ключа)
    MPN_Blocks.SceneBegan("o", SceneNightName())
    MPN_Blocks.SceneEnded(True)
    Actor pet = Game.GetPlayer()
    zadclibs zc = Zadc()
    If zc && furn && zc.GetUser(furn) == pet
        zc.UnlockActor(pet)            ; страховка: обычно DD снял сам
        Utility.Wait(1.0)
    EndIf
    If furn
        furn.Disable()
        furn.Delete()
    EndIf
    If marker
        marker.Disable()
        marker.Delete()
    EndIf
    ; timescale возвращаем из ключа (актуально и после сейв/лоад посреди ночи)
    GlobalVariable tsVar = TimeScaleVar()
    If tsVar
        tsVar.SetValue(StorageUtil.GetFloatValue(None, "MPN_SceneTimeScale", 20.0))
    EndIf
    String nm = "The owner"
    If owner
        nm = owner.GetDisplayName()
    EndIf
    SkyrimNetApi.RegisterPersistentEvent("Morning: " + nm + " lets " + pet.GetDisplayName() + " off the contraption.", pet, None)
EndFunction

; Вызывается из Bridge.OnGameLoaded. RegisterForSingleUpdateGameTime НЕ
; переживает сейв/лоад: ночь, застигнутая сейвом, теряла утро (мебель и
; timescale оставались навсегда). Если ночь идёт - перевзводим будильник по
; остатку часов (MPN_SceneWakeHour) и снова ускоряем время. Отложенный
; старт тоже не переживает загрузку - снимаем, владелец позовёт сцену снова.
Function OnLoadRearm()
    CancelPending()
    If !mpnNightFurn
        Return
    EndIf
    Float now = 8.0
    GlobalVariable gh = GameHourVar()
    If gh
        now = gh.GetValue()
    EndIf
    Float left = StorageUtil.GetFloatValue(None, "MPN_SceneWakeHour", 8.0) - now
    If left <= 0.0
        left += 24.0
    EndIf
    If left <= 0.05
        MorningCleanup()               ; утро наступило, пока грузились
        Return
    EndIf
    GlobalVariable tsVar = TimeScaleVar()
    If tsVar
        tsVar.SetValue(60.0)
    EndIf
    RegisterForSingleUpdateGameTime(left)
    Debug.Trace("[Petplay AI] night on display: re-armed after load, " + (left * 60.0) as Int + " min left")
EndFunction

; ===========================================================================
; Внутренние помощники
; ===========================================================================

; Мы в общем зале таверны? (интерьер + ключевик LocTypeInn)
Bool Function InInnCommonRoom()
    Actor pet = Game.GetPlayer()
    If !pet.IsInInterior()
        Return False
    EndIf
    Location l = pet.GetCurrentLocation()
    Keyword innKw = Game.GetFormFromFile(0x0001CB87, "Skyrim.esm") as Keyword    ; LocTypeInn
    Return l != None && innKw != None && l.HasKeyword(innKw)
EndFunction

; zadclibs из Devious Devices - Contraptions (прямой резолв: ядро не идёт
; за мебелью к плагину MP, у него своя зависимость контента).
zadclibs Function Zadc()
    Return Game.GetFormFromFile(0x000022FD, "Devious Devices - Contraptions.esm") as zadclibs
EndFunction

; Ванильные глобальные переменные времени. FormID сверен по байтам самого
; Skyrim.esm (0.13.0), не по памяти: TimeScale = 0x3A (сосед 0x39 -
; GameDaysPassed), GameHour = 0x38. Ускорение времени - та же переменная,
; что у pp_timeManager мода (дамп строк: originalTimescale -> Timescale);
; INI-ключа у timescale нет.
GlobalVariable Function TimeScaleVar()
    Return Game.GetFormFromFile(0x00003A, "Skyrim.esm") as GlobalVariable
EndFunction

GlobalVariable Function GameHourVar()
    Return Game.GetFormFromFile(0x00000038, "Skyrim.esm") as GlobalVariable
EndFunction

; Случайный contraption из набора DDC (18 форм; список Мотры не используем -
; у ядра свой набор, чужие MCM не читаем).
Activator Function PickContraption()
    Int[] ids = new Int[18]
    ids[0] = 0x00D997      ; zadc_Pillory
    ids[1] = 0x007EF5      ; zadc_Pillory2
    ids[2] = 0x007DB9      ; zadc_BondageChair
    ids[3] = 0x00845D      ; zadc_BondagePole
    ids[4] = 0x005904      ; zadc_cross
    ids[5] = 0x001D96      ; zadc_gallowspole_overhead
    ids[6] = 0x0063F7      ; zadc_gallowspole_strappado
    ids[7] = 0x008324      ; zadc_gallowspole_suspend_hogtie
    ids[8] = 0x008325      ; zadc_gallowspole_upside_down
    ids[9] = 0x0063F9      ; zadc_gallowspole_woodenhorse
    ids[10] = 0x0089C4     ; zadc_RestraintPost
    ids[11] = 0x00E9E6     ; zadc_TorturePole01
    ids[12] = 0x00E9E7     ; zadc_TorturePole02
    ids[13] = 0x00E9E8     ; zadc_TorturePole03
    ids[14] = 0x00E9E9     ; zadc_TorturePole04
    ids[15] = 0x00E9EA     ; zadc_TorturePole05
    ids[16] = 0x006963     ; zadc_WoodenHorse
    ids[17] = 0x0012C7     ; zadc_xcross
    Activator a = Game.GetFormFromFile(ids[Utility.RandomInt(0, 17)], "Devious Devices - Contraptions.esm") as Activator
    If !a
        a = Game.GetFormFromFile(ids[1], "Devious Devices - Contraptions.esm") as Activator
    EndIf
    Return a
EndFunction

; Барьер повторов: "event|имя" в списке MPN_Barred (ядро пишет свою сцену в
; историю тем же kind "event", что и сцены плагинов, - словарь LLM один).
Bool Function SceneBarred(String nm)
    Return StorageUtil.StringListFind(None, "MPN_Barred", "event|" + nm) >= 0
EndFunction

; Запись активности (та же запись, что NoteActivity в MPN_Actions: таймер
; инициативы + история "kind|what|время", из неё мост строит строку
; недавних активностей для промпта и барьер повторов).
Function NoteSceneActivity(String nm)
    Float now = Utility.GetCurrentGameTime()
    StorageUtil.SetFloatValue(None, "MPN_LastOwnerAct", now)
    StorageUtil.StringListAdd(None, "MPN_Hist", "event|" + nm + "|" + now)
    While StorageUtil.StringListCount(None, "MPN_Hist") > 8
        StorageUtil.StringListRemoveAt(None, "MPN_Hist", 0)
    EndWhile
EndFunction
