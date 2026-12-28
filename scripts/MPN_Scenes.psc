Scriptname MPN_Scenes extends Quest
{Собственные ивенты ядра - сцены, которых нет ни в одном плагине. Первая:
"A time on display" (0.13.0; до этого жила в MPN_Bridge авто-спасом
инн-сцены Mothra's Petplay). PETPLAY-AI (0.40.0): до 0.40.0 звалась "A night
on display" (перенос настроек и истории со старого имени - мост,
PublishSnapshot). Сцена идёт до 8:00 следующего дня, но не дольше 8 часов
(ExecuteNight): начатая вечером - до утра, начатая днём - просто восемь
часов и может кончиться засветло. Поэтому в имени и текстах для владельца
нет ни "night", ни "until morning" (слово пользователя 24.12.2026).
PETPLAY-AI (0.40.2): перед посадкой питомец раздет - всё, кроме девайсов Devious
Devices; тяжёлый бондаж снят на время сцены и возвращается после неё, если срок
правила ещё идёт (StripPet, SN_Rules.HideHeavy / UnhideHeavy).

ИНВАРИАНТ ЯДРА (0.13.0): этот скрипт НЕ ссылается на pc_/pp_/ppc_* и на
формы MothrasPetplay.esp. Ядро говорит с миром через ванильные формы
Skyrim.esm, StorageUtil-ключи (ABI ядра: MPN_Barred, MPN_Hist; о состоянии
плагинов - только по ключам, напр. "MPN_EventRunning" от моста), SkyrimNetApi
и свою контентную зависимость - Devious Devices: Contraptions (без DDC сцена
честно не предлагается). Направление вызовов одно: плагины и мост спрашивают
ядро (NightRunning/StartPending/SceneCatalog/Launch/OnLoadRearm), ядро
никого не спрашивает. С 0.14.0 сцена - источник каталога ядра (MPN_Blocks):
строка "name|tags|code|text" - теги и код блока сообщает здесь, а правила
данжа и смысла, статусы и скоуп решает ядро. С 0.16.0 ночь - СЦЕНА для ядра:
SceneBegan в начале ночи (до утра не начинается ничего), SceneEnded(True)
в конце сцены - кулдауны сцены отсчитываются с её конца. С 0.17.0 сцена
(тогда - "A night on display") обозначена как SCENE всюду, где её видят владелец и игрок (решение
пользователя: все ивенты мода делятся на scenes, rules и errands): в промпте
она стоит в списке "Scenes you can start right now", в панели - в группе
Scenes вкладки ServitudeNet Events (до 0.38.0 - Own Events). PETPLAY-AI
(0.18.0): отдельного действия больше
нет - все сцены всех источников лежат в одном массиве вида "scene" и
стартуют действием ServitudeNetScene через маршрутизатор моста
(MPN_Bridge.StartScene); что сцена принадлежит ядру, говорит поле источника
"core" её строки, а маршрутизатор зовёт отсюда Launch.}

; --- состояние ночной сцены ---
ObjectReference mpnNightFurn = None     ; поставленный contraption (None = ночи нет)
ObjectReference mpnNightMarker = None   ; его маркер (убирается в конце сцены вместе с мебелью)
Actor mpnNightOwner = None              ; владелец, устроивший текущую ночь
String mpnPendingScene = ""             ; сцена, ждущая конца разговора (отложенный старт)
Actor mpnPendingOwner = None
Int mpnWaitTries = 0                    ; сколько раз ждали выхода из диалога
Bool mpnSettle = False                  ; разговор окончен: постоять один тик моста до старта

; ===========================================================================
; Каталог собственных сцен (пул + словарь для промптов)
; ===========================================================================

; PETPLAY-AI (0.40.0): имя сцены для владельца и панели - "A time on display"
; (слово пользователя 24.12.2026; до 0.40.0 - "A night on display": сцена
; кончается не только утром, см. шапку). Истинное имя одно - здесь; фразы для
; владельца пишут "the time on display"
String Function SceneNightName()
    Return "A time on display"
EndFunction

; Описание голосом владельца (формат строк пула: "Имя - описание").
; PETPLAY-AI (0.40.0): текст пользователя; "in the inn's common room" -
; сцена отказывает в любом другом зале (SceneBlockReason)
; PETPLAY-AI (0.40.2): "stripped" - перед посадкой питомец раздет (StripPet;
; слово пользователя 25.12.2026)
String Function SceneNightDesc()
    Return "Have a contraption set up in the inn's common room and leave your pet stripped and locked on it"
EndFunction

; PETPLAY-AI (0.40.0): прежнее имя сцены - для одноразового переноса настроек
; и истории старого сейва (мост, PublishSnapshot)
String Function SceneNightOldName()
    Return "A night on display"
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
; (SceneCatalog) и старт (Launch) - дублей "пул + гейт" нет.
; Тексты - дословно прежние отказы действия. Правила ядра (off/failed/
; dungeon/sense) перед стартом проверяет маршрутизатор моста
; (MPN_Bridge.StartScene) - той же CoreBlock, что строит статус в каталоге.
; PETPLAY-AI (0.42.0): окно повторов - тоже причина ядра (CoreBlock, код
; repeat); собственная проверка сцены (SceneBarred) убрана
String Function SceneBlockReason()
	If NightRunning()
        Return "busy|Your pet is already on display - let it end first"
    EndIf
    If StartPending()
        Return "busy|The time on display is already set to begin - let it start first"
    EndIf
    If !InInnCommonRoom()
        Return "place|The time on display wants an inn's common room - say where you two are staying, and call it again once you are there"
	EndIf
	If !Zadc()
		Return "place|You have no contraption of your own to set up here"
	EndIf
    If StorageUtil.GetIntValue(None, "MPN_EventRunning", 0) == 1
		Return "busy|A scene is already running - let it finish first"
	EndIf
    ; PETPLAY-AI (0.40.2): тяжёлый бондаж сцену НЕ блокирует - он снимается перед
    ; посадкой и надевается обратно после неё (ExecuteNight / MorningCleanup;
    ; слово пользователя 25.12.2026). Понятный отказ за тяжёлый бондаж остался
    ; только у сцен Petplay - тот блок ставит сам плагин (MPN_Blocks.HeavySceneBlock)
    Return ""
EndFunction

; Теги собственной сцены - поле тегов её строки каталога. PETPLAY-AI (0.41.0):
; town - пометка ядра (таверна в городе - не данж и не глушь: правило смысла
; и место в "Conditions" карточки); long - тег игрока на карточке (сцена идёт до 8 часов).
; Пометка heavy ушла: ядро не читало её с 0.20.1, а на карточке она звала бы
; сцену тяжёлым бондажем
String Function SceneTags()
	Return "town,long"
EndFunction

; Каталог собственных сцен ядра (формат строк - MPN_Blocks.Row): Bridge
; собирает из него статус каждого ивента и скоуп владельца.
; PETPLAY-AI (0.41.1): без Devious Devices: Contraptions сцена стоит серой -
; "Requires Devious Devices: Contraptions" (слово пользователя 25.12.2026:
; событию, которому не хватает мода, - серым, а не красным "не начинается
; здесь"). Требование объявлено ядру (MPN_Blocks.Requires), отказывает ядро;
; собственный отказ SceneBlockReason остаётся на месте старта
String[] Function SceneCatalog()
	String[] rows = Utility.CreateStringArray(1)
	rows[0] = MPN_Blocks.Row(SceneNightName(), SceneTags(), SceneBlockReason(), SceneNightName() + " - " + SceneNightDesc())
	String lacking = ""
	If !Zadc()
		lacking = "Devious Devices: Contraptions"
	EndIf
	MPN_Blocks.Requires("scene", SceneNightName(), lacking)
	; PETPLAY-AI (0.41.1): условия сцены - строке "Conditions" карточки: общий
	; зал таверны, ограничения по часам нет (слово пользователя 25.12.2026)
	MPN_Blocks.Conditions("scene", SceneNightName(), "in an inn's common room")
	Return rows
EndFunction

; ===========================================================================
; Старт собственной сцены: цель маршрутизатора моста, отложенный старт, тело
; ===========================================================================

; Старт собственной сцены. PETPLAY-AI (0.18.0): зовёт маршрутизатор моста
; (MPN_Bridge.StartScene) - цель YAML-действия ServitudeNetScene - после
; своих проверок: имя найдено в массиве сцен, источник "core", правила ядра
; (off/failed/busy/cooldown/dungeon/sense) прошли. Имя "Start" не занято
; намеренно: у Quest есть родной Start().
Function Launch(Actor akSpeaker, String asSceneName)
    If !MPN_State.GuardOk(akSpeaker)
        Return
    EndIf
    Actor pet = Game.GetPlayer()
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
    ; фидбек в тот же ход: сцена начнётся сама после разговора - ИИ подводит
    ; к ней словами в этой же реплике (механика безмолвна - паттерн StartEvent)
    ; PETPLAY-AI (0.40.2): питомец раздет перед посадкой (StripPet)
    MPN_Events.SendFeedback("The time on display is set: your contraption goes up as soon as your talk is over, and your pet is stripped and locked on it. Lead into it with your own words now.", akSpeaker, pet)
EndFunction

; Отложенный старт: ждём конца разговора (ставить мебель, пока владелец в
; диалоге, нельзя - паттерн MPN_Actions: до 45 раз по 2 с), затем тело сцены.
Event OnUpdate()
    If mpnPendingScene == ""
        Return
    EndIf
	If !MPN_State.IsOn() || MPN_State.IsSuspended()		; 0.23.0: пауза мода - как выключенный AI-режим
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
        MPN_Events.SendFeedback("The time on display could not begin after all - conditions changed. Pick from your current lists.", owner, pet)
        Return
    EndIf
    If StorageUtil.GetIntValue(None, "MPN_EventRunning", 0) == 1
        MPN_Events.SendFeedback("Another scene started while you talked - the time on display was dropped.", owner, pet)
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
    Debug.Trace("[ServitudeNet] night on display: setting up a contraption for the night (" + hours as Int + " h)")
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
        MPN_Events.SendFeedback("The contraption would not set up in this hall - the time on display was dropped.", owner, pet)
		Return
	EndIf
    zadcFurnitureScript fs = furn as zadcFurnitureScript
    If fs
        fs.DestroyOnRemove = False      ; убираем утром сами
        fs.AllowRewardonEscape = False
        fs.DestroyKey = True
    EndIf
    ; PETPLAY-AI (0.40.2): тяжёлый бондаж - тоже снят перед посадкой (слово
    ; пользователя 25.12.2026): девайсы НАШИХ правил снимает ядро правил и
    ; наденет обратно после сцены, если срок правила ещё не вышел (SN_Rules.
    ; HideHeavy / UnhideHeavy); чужой тяжёлый бондаж Devious Devices держит в
    ; своём списке до конца позы и наденет сам (StoreBondage / RestoreBondage)
    Int hid = SN_Rules.HideHeavy(pet)
    zadLibs dd = SN_Collar.DD()
    If zc && dd && SN_Rules.HeavyWorn()
        Keyword[] heavyKw = new Keyword[1]
        heavyKw[0] = dd.zad_DeviousHeavyBondage
        zc.StoreBondage(pet, heavyKw, False)
    EndIf
    ; PETPLAY-AI (0.40.2): питомец раздет ДО посадки - всё надетое, кроме
    ; девайсов Devious Devices (слово пользователя 25.12.2026: «принудительно
    ; раздевается перед тем как быть закрытым в мебель (кроме DD девайсов)»).
    ; Девайсы, мешающие позе, Devious Devices прячет сам и наденет обратно
    Int stripped = StripPet(pet)
    Debug.Trace("[ServitudeNet] night on display: the pet is stripped (" + stripped + " taken off, Devious Devices stay); heavy bondage of our rules taken off: " + hid)
    If !zc.LockActor(pet, furn)
        ; PETPLAY-AI (0.40.2): сцена не встала - снятое на время возвращается на место
        SN_Rules.UnhideHeavy(pet)
        zc.RestoreBondage(pet)
        furn.Disable()
		furn.Delete()
		marker.Disable()
		marker.Delete()
		MPN_Blocks.NoteFailed(SceneNightName())
        MPN_Events.SendFeedback("Your pet could not be locked on the contraption - the time on display was dropped.", owner, pet)
		Return
	EndIf
    zc.SetTimedRelease(furn, hours as Int, True)    ; DD снимет лок по сроку сам
    mpnNightFurn = furn
    mpnNightMarker = marker
    mpnNightOwner = owner
    ; PETPLAY-AI (0.16.0): сцена идёт - ядро блокирует прочие ивенты до утра
    ; (busy), кулдауны начнутся с конца сцены (MorningCleanup)
    MPN_Blocks.SceneBegan("scene|" + SceneNightName(), SceneNightName())
    StorageUtil.SetFloatValue(None, "MPN_SceneWakeHour", wakeHour)
    String petName = pet.GetDisplayName()
    ; факт - всем в зале (посетители видят питомца и реагируют живым диалогом);
    ; наррация - владельцу: он говорит о своей выходке сам, своими словами
    ; PETPLAY-AI (0.40.0): без "for the night" / "night on display" - сцена,
    ;    начатая днём, кончается засветло (см. шапку)
    ; PETPLAY-AI (0.40.2): "stripped" - питомец раздет перед посадкой
    SkyrimNetApi.RegisterPersistentEvent("With a word to the innkeeper, " + owner.GetDisplayName() + " had their own contraption set up in the common room - " + petName + " is stripped and locked on it, on display.", pet, None)
    SkyrimNetApi.DirectNarration("You had your own contraption set up in the common room and your pet stripped and put on it - " + petName + " will stay on display before the whole room. Speak of it as you please.", owner, pet)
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
    MPN_Blocks.SceneBegan("scene|" + SceneNightName(), SceneNightName())
    MPN_Blocks.SceneEnded(True)
    Actor pet = Game.GetPlayer()
    zadclibs zc = Zadc()
    If zc && furn && zc.GetUser(furn) == pet
        zc.UnlockActor(pet)            ; страховка: обычно DD снял сам
        Utility.Wait(1.0)
    EndIf
    ; PETPLAY-AI (0.40.2): тяжёлый бондаж наших правил - обратно, если срок правила ещё идёт
    ; (свои и чужие скрытые девайсы Devious Devices уже надел при UnlockActor)
    Int back = SN_Rules.UnhideHeavy(pet)
    Debug.Trace("[ServitudeNet] night on display: heavy bondage back on (" + back + ")")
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
    ; PETPLAY-AI (0.40.0): без "Morning:" - сцена, начатая днём, кончается засветло
    SkyrimNetApi.RegisterPersistentEvent(nm + " lets " + pet.GetDisplayName() + " off the contraption.", pet, None)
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
    Debug.Trace("[ServitudeNet] night on display: re-armed after load, " + (left * 60.0) as Int + " min left")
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

; PETPLAY-AI (0.40.2): раздеть питомца - снять всё надетое, кроме девайсов
; Devious Devices (признак девайса - SN_Rules.Device, тот же, каким его
; узнаёт сам DD). Слоты 30-61 перебираются по одному - так делает сам DD
; (zadcLibs.StoreBondage); сверх того то, что зажато в руках, - щит, оружие
; обеих рук, факел (GetEquippedObject: 0 - левая рука, 1 - правая; так снимает
; из рук сам DD, zadLibs.stripweapons), и стрелы. Заклинание в руке не трогается.
; Предметы остаются в инвентаре игрока, обратно ничего не надевается.
; Отвечает число снятого (предмет в двух слотах или в обеих руках считается
; один раз - после снятия второй слот уже пуст). Снаряжение самого Petplay
; (ушки и хвост питомца) - не девайс DD: его сцена снимет, а Petplay наденет
; обратно своим тикером, как после любой пропажи
Int Function StripPet(Actor pet)
    If !pet
        Return 0
    EndIf
    zadLibs dd = SN_Collar.DD()
    Int n = 0
    Int k = 30
    While k <= 61
        Armor a = pet.GetWornForm(Armor.GetMaskForSlot(k)) as Armor
        If a && !SN_Rules.Device(a, dd)
            pet.UnequipItem(a, False, True)
            n += 1
        EndIf
        k += 1
    EndWhile
    Int h = 0
    While h < 2
        Form f = pet.GetEquippedObject(h)
        If f && !(f as Spell) && !SN_Rules.Device(f as Armor, dd)
            pet.UnequipItem(f, False, True)
            n += 1
        EndIf
        h += 1
    EndWhile
    Ammo am = PO3_SKSEFunctions.GetEquippedAmmo(pet)
    If am
        pet.UnequipItem(am, False, True)
        n += 1
    EndIf
    Return n
EndFunction

; zadclibs из Devious Devices - Contraptions (прямой резолв: ядро не идёт
; за мебелью к плагину MP, у него своя зависимость контента).
zadclibs Function Zadc()
	; PETPLAY-AI (0.28.0): без Devious Devices - Contraptions файла нет - молча
	; None (иначе GetFormFromFile писал бы ошибку в лог на каждом вызове - а
	; его зовёт каждая сборка каталога в таверне)
	If !PO3_SKSEFunctions.IsPluginFound("Devious Devices - Contraptions.esm")
		Return None
	EndIf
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

; Запись активности (та же запись, что NoteActivity в MPN_Actions: таймер
; инициативы + история "kind|what|время", из неё мост строит строку
; недавних активностей для промпта и список окна повторов MPN_Barred - его
; читает общая проверка ядра, MPN_Blocks.CoreBlock, с 0.42.0).
Function NoteSceneActivity(String nm)
    Float now = Utility.GetCurrentGameTime()
    StorageUtil.SetFloatValue(None, "MPN_LastOwnerAct", now)
    StorageUtil.StringListAdd(None, "MPN_Hist", "event|" + nm + "|" + now)
    While StorageUtil.StringListCount(None, "MPN_Hist") > 8
        StorageUtil.StringListRemoveAt(None, "MPN_Hist", 0)
    EndWhile
EndFunction
