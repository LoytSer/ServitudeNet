scriptname pp_eventManager extends Quest
; Feels a bit deja vu writing this system...
; FHU had something similar I think

pp_lib property lib auto
pp_marriageMain property mm auto
slaframeworkscr property sla auto

Faction property SexLabAnimatingFaction auto

ReferenceAlias property Alias_Spouse auto
Actor property spouse hidden
  Actor function get()
    return Alias_Spouse.getActorReference()
  endFunction
endProperty

LocationAlias property CityTriggerLocationAlias auto
Location property cityTriggerLocation hidden
  Location function get()
    return CityTriggerLocationAlias.getLocation()
  endFunction
  function set(Location newLoc)
    if !newLoc
      CityTriggerLocationAlias.clear()
    else
      CityTriggerLocationAlias.forceLocationTo(newLoc)
    endIf
  endFunction
endProperty

; Kinda annoying solution, but the value in this is used as a condition for the event specific dialogue
; DO NOT USE - INTERNAL USE ONLY
; --------------------------------------------------------------------
; Event ID listing (PETPLAY-AI: справка вынесена из тела свойства - компилятор
; papyrus.exe не принимает комментарии между endFunction и endProperty)
; -1 = No event
; 00 = Any event
; 01 = Breakfast
; 02 = A night out
; 03 = Helping hand
; 04 = Stopping at an inn
; 05 = Marital duties
;      Variants for dialogue: 5.1 & 5.2
; 06 = Lunch break
; 07 = Sleeping in ropes
; 08 = Sleeping in rubber
; 09 = Shop assistant
;      Variants: 9.1, 9.2, 9.3
; 10 = Day in the City
; --------------------------------------------------------------------
GlobalVariable property pp_currentEvent auto
int property currentEvent hidden
  int function get()
    return pp_currentEvent.getValueInt()
  endFunction
  function set(int n)
    pp_currentEvent.setValueInt(n)
  endFunction
endProperty

int property currentEventVariant hidden
  int function get()
    float val = pp_currentEvent.getValue()
    int base = Math.floor(val)

    return Math.floor((val - (base as float)) * 10)
  endFunction
  function set(int sub)
    float currentVal = Math.floor(pp_currentEvent.getValue())

    pp_currentEvent.setValue(currentVal + ((sub as float) / 10.0))
  endFunction
endProperty

; Stored as hours, handle them here as days through the getters
; Should make things easier to compare to GameDaysPassed
GlobalVariable property pp_shortEventCooldown auto
GlobalVariable property pp_longEventCooldown auto
float property shortEventCD hidden
  float function get()
    return pp_shortEventCooldown.getValue() / 24.0
  endFunction
endProperty
float property longEventCD hidden
  float function get()
    return pp_longEventCooldown.getValue() / 24.0
  endFunction
endProperty

GlobalVariable property pp_lastShortEvent auto
GlobalVariable property pp_lastLongEvent auto
bool property canShortEventStart hidden
  bool function get()
    return pp_lastShortEvent.getValue() + shortEventCD < GameDaysPassed.getValue()
  endFunction
endProperty
bool property canLongEventStart hidden
  bool function get()
    return pp_lastLongEvent.getValue() + longEventCD < GameDaysPassed.getValue()
  endFunction
endProperty

GlobalVariable property GameDaysPassed auto
GlobalVariable property GameHour auto

Keyword property LocTypePlayerHouse auto
Keyword property locTypeCity auto

bool property eventRunning = false auto hidden
form property suspender = none auto hidden

GlobalVariable property pp_suspended auto
bool property suspended hidden
  bool function get()
    return pp_suspended.getValueInt() > 0
  endFunction

  function set(bool v)
    pp_suspended.setValueInt(SexlabUtil.IntIfElse(v, 1, 0))
  endFunction
endProperty

; Event chances to start
int property breakfastChance = 25 auto hidden

int property wakeUpChance = 25 auto hidden
int property cityEnterChance = 30 auto hidden
int property homeEnterChance = 30 auto hidden
int property otherLocationChance = 20 auto hidden
int property pollChance = 15 auto hidden
float property pollInterval = 0.7 auto hidden

bool property canStartEvent hidden
  bool function get()
    return !suspended && \
      !eventRunning && \
      (canLongEventStart || canShortEventStart) && \
      !lib.player.wornHasKeyword(lib.zad.zad_DeviousHeavyBondage) && \
      Game.IsActivateControlsEnabled() && \
      !lib.player.isInFaction(SexLabAnimatingFaction) && \
      getState() == "" ;&& StorageUtil.StringListCount(none, "current-player-scene") > 0
  endFunction
endProperty

string property EVENT_NAMES = "EVENT_NAMES" autoreadonly hidden
pp_baseEvent[] property eventList auto hidden

; event onInit()
;   eventList = new pp_baseEvent[128]
;   registerEvents()
;   lib.log("Event manager initialized")
; endEvent
  
function startEventPoll()
  RegisterForSingleUpdateGameTime(pollInterval)
endFunction

function onLoadGame()
  registerForModEvent("dhlp-suspend", "onSuspend")
  registerForModEvent("dhlp-resume", "onResume")
  if suspended
    lib.log("PetProject events are suspended, last caller is " + suspender, 1)
  endIf
  if eventRunning
    sendModEvent("dhlp-suspend")
  endIf
endFunction

function setEventRunning(bool running)
  if running
    ; PETPLAY: remember when (and, from executeEvent, which) event started - shown on the Debug page
    StorageUtil.SetFloatValue(none, "pc_eventStartedAt", Utility.GetCurrentGameTime())
    ; PETPLAY-AI: реальное (секундное) время старта - гейт награды фальстартов (см. MPN_EventRewardDue)
    StorageUtil.SetFloatValue(none, "MPN_EventStartRT", Utility.GetCurrentRealTime())
    eventRunning = true
    ; PETPLAY-AI (0.16.0): сцена началась - пока она идёт, ядро не пускает
    ; прочие ивенты владельца (MPN_Blocks: флаг сцены). Здесь только флаг и
    ; без ключа: ключ называет integration-сторона (MPN_Actions) сразу после
    ; запуска. Все старты сцен Pet Project и Мотры идут через эту функцию
    ; (базовый pp_baseEvent.eventStart зовёт её - сверено по строкам .pex)
    if MPN_AIOn()
      MPN_Blocks.SceneBegan("", "")
    endIf
    sendModEvent("dhlp-suspend")
    currentEvent = 0
    lib.stopDCURFollowerComments()
    ;StorageUtil.StringListAdd(none, "current-player-scene", "PetProject", false)
  else
    ; PETPLAY-AI (0.16.0): сцена кончилась. resetEventState сообщает об этом
    ; сам - с вердиктом "состоялась" (оттуда стартуют кулдауны); прочие пути
    ; (отладочный сброс, сцены брака pp_marriageProgression) только гасят
    ; флаг сцены. Флага не было - вызов ничего не делает
    if MPN_AIOn()
      MPN_Blocks.SceneEnded(false)
    endIf
    sendModEvent("dhlp-resume")
    StorageUtil.SetStringValue(none, "pc_eventName", "")   ; PETPLAY: no stale event name on the Debug page
    eventRunning = false
    currentEvent = -1
    lib.resumeDCURFollowerComments()
    ;StorageUtil.StringListRemove(none, "current-player-scene", "PetProject", true)
  endIf
endFunction

event onSuspend(string eventName, string strArg, float numArg, Form sender)
  if sender != self
    suspended = true
    suspender = sender
    lib.log("Suspending, called from " + sender, 1)
  endIf
endEvent

event onResume(string eventName, string strArg, float numArg, Form sender)
  if sender != self
    suspended = false
    suspender = none
    lib.log("Resuming, called from " + sender, 1)
  endIf
endEvent

bool function isSpouseNearby()
  Cell playerCell = lib.player.getParentCell()
  Cell spouseCell = spouse.getParentCell()

  if playerCell && playerCell.isInterior() && spouseCell && spouseCell.isInterior()
    ; Both in interiors
    if playerCell != spouseCell
      return false
    endIf

  endIf

  return lib.player.getDistance(spouse) <= 4000

endFunction

function registerEvent(pp_baseEvent evt)
  string eName = evt.eventName
  if StorageUtil.stringListFind(self, EVENT_NAMES, eName) < 0
    lib.log("Registering event '" + eName + "'", 1)
    int i = StorageUtil.stringListAdd(self, EVENT_NAMES, eName)
    eventList[i] = evt
  endIf
endFunction

function registerEvents()
  StorageUtil.stringListClear(self, EVENT_NAMES)
  eventList = new pp_baseEvent[128]
  lib.log("Sending register call")
  sendModEvent("PetProject-event-register")
endFunction

event onUpdateGameTime()
  triggerPoll()
  RegisterForSingleUpdateGameTime(pollInterval)
endEvent


; -----------------------------------
; Actual event handling
; -----------------------------------

; Does the general cleanup for an event,
; events still need to do their own more specific cleanup and call this
function resetEventState(bool isShort = true)
  lib.log("Resetting event state")
  ; PETPLAY: a reward for getting through an event (MCM > Deals > Event reward)
  ; PETPLAY-AI: в AI-режиме фальстарт (сцена свернулась, не начавшись - не то
  ; место/время) награды не даёт: см. MPN_EventRewardDue.
  ; PETPLAY-AI (0.9.4): явный флаг "событие сорвано" (MPN_EventAbort) ставят
  ; аварийные ветки слотов ПЕРЕД Finish (см. ppc_customEvent09.MPNFinishAbort) -
  ; награда не выдаётся вовсе. Встреча Ярла живёт минуты и проходит
  ; 30-секундный гейт, поэтому эвристики мало: сорванность знает сам слот.
  ; Флаг гасим сразу - иначе он съест награду следующему честному ивенту.
  bool mpnAborted = StorageUtil.GetIntValue(none, "MPN_EventAbort", 0) == 1
  StorageUtil.SetIntValue(none, "MPN_EventAbort", 0)
  ; PETPLAY-AI (0.16.0): сцена СОСТОЯЛАСЬ = та же правда, что даёт награду:
  ; шла (eventRunning), не сорвана (флаг выше) и не фальстарт (30 с). С этого
  ; момента отсчитываются кулдауны сцены - глобальный и её собственный
  ; (ядро, MPN_Blocks.SceneEnded); фальстарт и срыв только гасят флаг сцены
  bool mpnCounted = eventRunning && !mpnAborted && MPN_EventRewardDue()
  if mpnCounted
    pc_DealsQuest pcd = Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
    if pcd
      pcd.GiveEventReward(StorageUtil.GetStringValue(none, "pc_eventName", ""))
    endIf
  endIf
  if MPN_AIOn()
    MPN_Blocks.SceneEnded(mpnCounted)
  endIf
  if isShort
    pp_lastShortEvent.setValue(GameDaysPassed.getValue())
  else
    pp_lastLongEvent.setValue(GameDaysPassed.getValue())
  endIf
  setEventRunning(false)
endFunction

float function getModifiedChance(int baseChance, float spouseArousal)
  float base = baseChance as float

  ; In case someone locks the spouse arousal, pick a random value to use instead
  if spouseArousal < 0.0
    spouseArousal = Utility.randomFloat(30.0, 80.0)
  endIf

  float modifier = spouseArousal * 0.15 ; Use 15% of the spouse exposure
  modifier = PapyrusUtil.ClampFloat(modifier, 0.0, baseChance as float) ; At most, double the base chance

  return PapyrusUtil.ClampFloat((baseChance as float) + modifier, 0.0 , 100.0)
endFunction

bool function canEventTrigger(pp_baseEvent e)
  bool isCooldownOver = (( e.shortEvent && canShortEventStart ) || ( !e.shortEvent && canLongEventStart ))
  bool isAdulteryAllowed = (!e.adultery || lib.allowCheating)
  bool isEventEnabled = e.weight > 0
  return isCooldownOver && isAdulteryAllowed && isEventEnabled && arousalAllows(e)
endFunction

; PETPLAY: per-event arousal limits, set on the "Mothra's Petplay - Spouse" MCM (Arousal page).
; Stored by event name: pc_arousal_minPet_<name>, pc_arousal_maxPet_<name>, pc_arousal_minSpouse_<name>.
bool function arousalAllows(pp_baseEvent e)
  string n = e.eventName
  int minPet = StorageUtil.GetIntValue(none, "pc_arousal_minPet_" + n, 0)
  int maxPet = StorageUtil.GetIntValue(none, "pc_arousal_maxPet_" + n, 100)
  int minSpouse = StorageUtil.GetIntValue(none, "pc_arousal_minSpouse_" + n, 0)
  if minPet <= 0 && maxPet >= 100 && minSpouse <= 0
    return true
  endIf
  int pet = sla.GetActorArousal(lib.player)
  if pet < minPet || pet > maxPet
    return false
  endIf
  if minSpouse > 0 && spouse && sla.GetActorArousal(spouse) < minSpouse
    return false
  endIf
  return true
endFunction

function triggerLocationChange(Location oldLocation, Location newLocation)
  if !canStartEvent
    return
  endIf

  float spouseArousal = SexLabUtil.FloatIfElse(lib.config.useSpouseArousal, sla.GetActorArousal(spouse) as float, 0.0)

  ; Player home check, other location check
  ;if ( (newLocation && newLocation.hasKeyword(locTypeCity) && ( !oldLocation || !oldLocation.hasKeyword(locTypeCity) )) && Utility.randomFloat(0.0, 99.99) < getModifiedChance(cityEnterChance, spouseArousal) ) \
  if ( (newLocation && newLocation.hasKeyword(locTypePlayerHouse) && (!oldLocation || !oldLocation.hasKeyword(locTypePlayerHouse))) && Utility.randomFloat(0.0, 99.99) < getModifiedChance(homeEnterChance, spouseArousal) ) \
    || ( Utility.randomFloat(0.0, 99.99) < getModifiedChance(otherLocationChance, spouseArousal) && newLocation && !newLocation.hasKeyword(locTypeCity) && !newLocation.hasKeyword(locTypePlayerHouse) && !pcIsKennel(newLocation) && !pcIsKennel(oldLocation) )
    Utility.wait(2.5) ; Give stuff a bit of time to load in
  
    int i = 0 
    lib.log("Checking location change")
    pp_baseEvent e
    pp_baseEvent[] candidates = new pp_baseEvent[128]
    int j = 0
    while i < eventList.length && eventList[i] != none
      e = eventList[i]
      if canEventTrigger(e) && e.shouldTriggerEnterLocation(oldLocation, newLocation)
        candidates[j] = e
        j += 1   
      endIf
      i += 1
    endWhile
    executeEvent(candidates)
  endIf
endFunction

; PETPLAY: the city kennels (pc_KennelLocations)
bool function pcIsKennel(Location l)
  FormList k = Game.GetFormFromFile(0x00199BA7, "MothrasPetplay.esp") as FormList
  return l && k && k.HasForm(l)
endFunction

function triggerCityEnter(Location cityLocation)
  if !canStartEvent
    return
  endIf

  Utility.wait(2.0)

  ; PETPLAY: walking out of a city kennel isn't arriving in the city
  float kx = StorageUtil.GetFloatValue(none, "pc_kennelExitAt", -100.0)
  float rt = Utility.GetCurrentRealTime()
  if rt - kx >= 0.0 && rt - kx < 15.0
    lib.log("City enter skipped - just left the kennel")
    return
  endIf

  float spouseArousal = SexLabUtil.FloatIfElse(lib.config.useSpouseArousal, sla.GetActorArousal(spouse) as float, 0.0)

  if Utility.randomFloat(0.0, 99.99) < getModifiedChance(cityEnterChance, spouseArousal)
    int i = 0 
    lib.log("Checking city enter")
    pp_baseEvent e
    pp_baseEvent[] candidates = new pp_baseEvent[128]
    int j = 0
    while i < eventList.length && eventList[i] != none
      e = eventList[i]
      ;lib.log(e.eventName)
      if canEventTrigger(e) && e.shouldTriggerEnterCity(cityLocation)
        candidates[j] = e
        j += 1   
      endIf
      i += 1
    endWhile
    executeEvent(candidates)
  endIf
endFunction

function triggerWakeUp(float daysSlept, bool interrupted)
  if !canStartEvent
    return
  endIf

  float spouseArousal = SexLabUtil.FloatIfElse(lib.config.useSpouseArousal, sla.GetActorArousal(spouse) as float, 0.0)

  if Utility.randomInt(0, 99) < getModifiedChance(wakeUpChance, spouseArousal)
    int i = 0
    lib.log("Checking wake up")
    pp_baseEvent e
    pp_baseEvent[] candidates = new pp_baseEvent[128]
    int j = 0
    while i < eventList.length && eventList[i] != none
      e = eventList[i]
      if canEventTrigger(e) && e.shouldTriggerWakeUp(daysSlept, interrupted)
        candidates[j] = e
        j += 1   
      endIf
      i += 1
    endWhile
    executeEvent(candidates)
  endIf
endFunction

function triggerPoll()
  if !canStartEvent
    return
  endIf

  float spouseArousal = SexLabUtil.FloatIfElse(lib.config.useSpouseArousal, sla.GetActorArousal(spouse) as float, 0.0)

  if Utility.randomInt(0, 99) < getModifiedChance(pollChance, spouseArousal)
    int i = 0
    lib.log("Checking poll triggers")
    pp_baseEvent e
    pp_baseEvent[] candidates = new pp_baseEvent[128]
    int j = 0
    while i < eventList.length && eventList[i] != none
      e = eventList[i]
      if canEventTrigger(e) && e.shouldTriggerPoll()
        candidates[j] = e
        j += 1   
      endIf
      i += 1
    endWhile
    executeEvent(candidates)
  endIf
endFunction

function executeEvent(pp_baseEvent[] candidates)
  lib.log("Finding event to execute")
  int i = 0
  int totalWeight = 0
  while i < candidates.length && candidates[i] != none
    totalWeight += candidates[i].weight
    i += 1
  endWhile

  lib.log("Total weight is " + totalWeight)

  int toTrigger = Utility.randomInt(0, totalWeight - 1)
  lib.log("Triggering at " + toTrigger)

  int currentWeight = 0
  i = 0
  while i < candidates.length && candidates[i] != none
    currentWeight += candidates[i].weight
    if toTrigger < currentWeight
      lib.log("Executing " + candidates[i])
      StorageUtil.SetStringValue(none, "pc_eventName", candidates[i].eventName)
      candidates[i].eventStart()
      candidates[i].execute()
      i = 999 ; break
    endIf
    i += 1
  endWhile
endFunction


state breakTime
  float function getModifiedChance(int baseChance, float spouseArousal)
    return 0.0
  endFunction

  bool function canEventTrigger(pp_baseEvent e)
    return false
  endFunction

  function triggerLocationChange(Location oldLocation, Location newLocation)
    ; Nop
  endFunction

  function triggerWakeUp(float daysSlept, bool interrupted)
    ; Nop
  endFunction

  function triggerPoll()
    ; Nop
  endFunction
endState

function onCityEnter(Location cityLocation)
  if cityTriggerLocation != none
    return
  endIf
  lib.log("Entered city " + cityLocation.getName())
  cityTriggerLocation = cityLocation
  triggerCityEnter(cityLocation)
endFunction

; -----------------------------------
; PETPLAY-AI: запуск конкретного события по имени (решение принимает нейросеть
; через мост MothrasPetplayAI). Откаты игнорируются по умолчанию - ИИ сам
; решает, когда пора; проверяются только вес, измена и границы возбуждения.
; -----------------------------------
bool function startEventByName(string name, bool ignoreCooldown = true)
  if !eventList
    return false
  endIf
  int i = 0
  while i < eventList.length && eventList[i] != none
    if eventList[i].eventName == name
      pp_baseEvent e = eventList[i]
      if !MPN_CanStartAI(e)
        return false
      endIf
      if !ignoreCooldown && !canEventTrigger(e)
        return false
      endIf
      lib.log("Executing (by name) " + e.eventName)
      StorageUtil.SetStringValue(none, "pc_eventName", e.eventName)
      e.eventStart()
      e.execute()
      return true
    endIf
    i += 1
  endWhile
  return false
endFunction

; PETPLAY-AI: чтение флага AI-режима (тот же ключ, что у pc_Owner/pc_DealsQuest).
bool function MPN_AIOn()
  return StorageUtil.GetIntValue(none, "MPN_AI", 0) == 1
endFunction

; PETPLAY-AI: заслужена ли награда за ивент. В ванили - всегда да (как раньше).
; В AI-режиме - только если событие реально шло хотя бы 30 секунд: «фальстарт»
; (квест события проверил свои условия места/времени и свернулся сразу после
; eventStart) не должен приносить золото, миску и bond.
bool function MPN_EventRewardDue()
  if !MPN_AIOn()
    return true
  endIf
  float dur = Utility.GetCurrentRealTime() - StorageUtil.GetFloatValue(none, "MPN_EventStartRT", 0.0)
  if dur < 0.0 || dur >= 30.0
    return true
  endIf
  lib.log("PETPLAY-AI: event lasted only " + dur + " s - no reward (false start)")
  return false
endFunction

; PETPLAY-AI: можно ли запустить событие решением нейросети прямо сейчас.
; Те же условия, что в canStartEvent, кроме кулдаунов (когда запускать -
; решает ИИ), плюс владелец рядом (иначе сцена не сможет начаться).
bool function MPN_CanStartAI(pp_baseEvent e)
  if !e
    return false
  endIf
  if eventRunning || suspended
    return false
  endIf
  if !spouse || !isSpouseNearby()
    return false
  endIf
  if lib.player.wornHasKeyword(lib.zad.zad_DeviousHeavyBondage)
    return false
  endIf
  if !Game.IsActivateControlsEnabled()
    return false
  endIf
  if lib.player.isInFaction(SexLabAnimatingFaction)
    return false
  endIf
  if getState() != ""
    return false
  endIf
  if e.weight <= 0
    return false
  endIf
  if e.adultery && !lib.allowCheating
    return false
  endIf
  if !arousalAllows(e)
    return false
  endIf
  return true
endFunction

; PETPLAY-AI: барьер повторов (вкладка MCM "Owner Limits"): сцена была среди
; последних N приказов владельца (список "MPN_Barred" публикует мост из
; истории "MPN_Hist" - записи "event|имя"). Из каталога такая сцена скрыта.
bool function MPN_EventBarred(string name)
  string want = "event|" + name
  int n = StorageUtil.StringListCount(none, "MPN_Barred")
  int i = 0
  while i < n
    if StorageUtil.StringListGet(none, "MPN_Barred", i) == want
      return true
    endIf
    i += 1
  endWhile
  return false
endFunction

; PETPLAY-AI (0.11.0): может ли сцена начаться ЗДЕСЬ ПО МЕСТУ. Рецепт -
; ванильный PlayerAskedEvent (его собственный фильтр кандидатов): дом ->
; shouldTriggerEnterLocation; иначе -> shouldTriggerEnterCity ||
; shouldTriggerEnterLocation; shouldTriggerPoll - запас. Сами should*-
; функции событий проверяют место (кейс 12/08: Walkies в таверне - её
; WhyNot требует "outdoors inside a walled city", а меню всё равно её
; показывало и LLM запускала сцену, которая молча умирала в execute).
; Время суток и соседство владельца should* тоже проверяют сами -
; меню всегда честно. Breakfast имеет только shouldTriggerWakeUp и с
; этим фильтром из меню исчезает (осознанно; сообщено пользователю).
bool function MPN_EventStartsHere(pp_baseEvent e)
  if !e
    return false
  endIf
  Location here = lib.player.GetCurrentLocation()
  bool home = here && here.HasKeyword(LocTypePlayerHouse)
  bool ok = false
  if home
    ok = e.shouldTriggerEnterLocation(none, here)
  else
    ok = e.shouldTriggerEnterCity(here) || e.shouldTriggerEnterLocation(none, here)
  endIf
  if !ok
    ok = e.shouldTriggerPoll()
  endIf
  return ok
endFunction

; PETPLAY-AI (0.11.0): событие из eventList по имени (для гейта места в
; MPN_Actions.StartEvent). none - не найдено.
pp_baseEvent function MPN_EventByName(string name)
  if !eventList
    return none
  endIf
  int i = 0
  while i < eventList.length
    if eventList[i] && eventList[i].eventName == name
      return eventList[i]
    endIf
    i += 1
  endWhile
  return none
endFunction

; PETPLAY-AI: описание сцены ГОЛОСОМ ВЛАДЕЛЬЦА ("что я делаю с питомцем").
; Ванильные infoText написаны для ИГРОКА от второго лица ("Your owner
; demands some attention...") - в био владельца они читались как приказы
; самому владельцу. Имена сверены с eventList (лог промптов SkyrimNet и
; Sources). Неизвестное имя -> "" (меню возьмёт санитизированный infoText).
; PETPLAY-AI (0.10.0): ПЕРЕПИСАНО ПО ФАКТАМ - дампы строк .pex Pet Project
; показали, что часть описаний лгала ("Shop assistant" - вовсе не помощь
; магазину: питомца привязывают на витрине; "A night out" - не выход в свет,
; а гость дома при связанном питомце; "A stop at an inn" - питомца вяжут к
; мебели в общем зале, ночью подходят посетители; у "Marital duties" есть
; вариант с фолловером). LLM отыгрывала описания, а не сцены.
string function MPN_EventDesc(string name)
  if name == "Walkies"
    return "Walk your pet around town on the leash, showing them off (walled city, daytime)"
  elseIf name == "Helping hand"
    return "Ask a follower or housecarl in the house to make use of your pet"
  elseIf name == "Extra Helping hand"
    return "Offer your pet for more intimate help to a follower or housecarl in the house"
  elseIf name == "Breakfast"
    return "Wake your pet with demands of their attentions in bed (mornings only)"
  elseIf name == "A stop at an inn with company"
    return "Tie your pet up for the night in the inn's common room and find yourself company for your own bed"
  elseIf name == "A night out"
    return "Tie your pet up at home for the night and bring a friend over - they share your bed, your pet serves and watches from the floor"
  elseIf name == "A night out with friends"
    return "Tie your pet up at home for the night and bring friends over - your pet serves while you enjoy your night"
  elseIf name == "A stop at an inn"
    return "Tie your pet up for the night in the inn's common room - late visitors may help themselves while you rest"
  elseIf name == "Marital duties"
    return "Claim your pet's marital duties where you stand - one of your followers may be called in to share"
  elseIf name == "Lunch break"
    return "Have lunch together in the city, your pet at heel - an old friend of yours may spot you and join"
  elseIf name == "Shop assistant"
    return "Have your pet bound on display in a shop to draw customers - the townsfolk get a good look, some do more; you see to your errands meanwhile"
  elseIf name == "Shop display"
    return "Put your pet on bound display in a shop to draw in the customers while you tend the counter"
  elseIf name == "A Day in the City"
    return "Put your pet on display at a pole in the city streets - their services offered around while you are about your business; the night watch has its perks"
  elseIf name == "I Need a Drink"
    return "Lock your pet up by the inn door while you drink; offer them to the innkeeper after"
  elseIf name == "Time in the Pillory"
    return "Leave your pet locked in a town contraption while you go shopping, until you return"
  elseIf name == "Time in the Kennel"
    return "Leave your pet locked in the city kennel for two hours while you run errands"
  endIf
  return ""
endFunction

; PETPLAY-AI: infoText в одну строку (внутренние \n ванильных описаний
; ломали меню фантомными строками - ср. "Marital duties", вторая строка
; "The starting of this event is hi...").
string function MPN_OneLine(string t)
  int i = StringUtil.Find(t, "\n")
  while i >= 0
    t = StringUtil.Substring(t, 0, i) + " " + StringUtil.Substring(t, i + 1)
    i = StringUtil.Find(t, "\n")
  endWhile
  return t
endFunction

; PETPLAY-AI (0.14.0): ЕДИНАЯ правда о сцене - "" = может начаться прямо
; сейчас, иначе "code|текст отказа". Эту же функцию зовут каталог
; (MPN_EventCatalog) и действие (MPN_Actions.StartEvent) - дублей "пул +
; гейт" нет. Тексты - прежние отказы действия, дословно. Правила ядра
; (off/failed/dungeon/sense) добавляет MPN_Blocks.CoreBlock.
string function MPN_EventBlockReason(pp_baseEvent e)
  if !e
    return "busy|it cannot start right now"
  endIf
  ; PETPLAY-AI: барьер повторов (вкладка MCM "Owner Limits"): сцена была в
  ; последних N приказах владельца - в скоупе её нет; вызов по памяти -
  ; честный отказ сразу, без фальстарт-роундтрипа
  if MPN_EventBarred(e.eventName)
    return "repeat|You made this scene not long ago - reach for something else this time"
  endIf
  ; PETPLAY-AI (0.11.0): сцена должна начинаться в своём месте (0665 и так
  ; говорит "a scene begins in its proper place and time"). Кейс 12/08:
  ; Walkies, запущенная в таверне, молча умирала в execute() и вешала
  ; менеджер событий.
  if !MPN_EventStartsHere(e)
    return "place|The '" + e.eventName + "' scene does not begin here - it wants its proper place and hour. Say where you two are going, and call it again once you are there"
  endIf
  if !MPN_CanStartAI(e)
    return "busy|it cannot start right now"
  endIf
  return ""
endFunction

; PETPLAY-AI (0.14.0): каталог-строка одной сцены (формат - MPN_Blocks.Row):
; "имя|теги|code|текст". Описания - голосом владельца (MPN_EventDesc; фолбэк
; - infoText в одну строку). Теги сцен MP: town (город, дом, таверна - не
; данж и не глушь), heavy (долгие и сильно ограничивающие) - по ним ядро
; применяет правило данжа и правило смысла.
string function MPN_EventRowOf(pp_baseEvent e)
  string d = MPN_EventDesc(e.eventName)
  if d == ""
    d = MPN_OneLine(e.infoText)
  endIf
  if d == ""
    d = "a scene with your pet"
  endIf
  ; PETPLAY-AI (0.11.0): 90 -> 160 - честные описания 0.10.0 длиннее,
  ; обрезка на 90 рубила их на полуслове (терялся смысл "bound on
  ; display", "late visitors may help themselves")
  if StringUtil.GetLength(d) > 160
    d = StringUtil.Substring(d, 0, 160)
  endIf
  return MPN_Blocks.Row(e.eventName, "town,heavy", MPN_EventBlockReason(e), e.eventName + " - " + d)
endFunction

; PETPLAY-AI (0.14.0): каталог-строка сцены по имени (для действия
; StartEvent). "" = такой сцены нет либо по имени она не запускается.
string function MPN_EventRow(string name)
  pp_baseEvent e = MPN_EventByName(name)
  if !e
    return ""
  endIf
  if e.eventName == "Deals" || e.eventName == "Meeting with the Jarl"
    return ""
  endIf
  return MPN_EventRowOf(e)
endFunction

; PETPLAY-AI (0.14.0): КАТАЛОГ сцен массивом строк - по КАЖДОЙ сцене
; eventList, включая блокнутую (прежде - пул только из стартуемых,
; MPN_EventMenuLines). "Deals" исключён - сделки ИИ ведёт сам; "Meeting
; with the Jarl" стартом по имени не работает (hold ставит только Begin) -
; визит к двору мост кладёт отдельной строкой массива сцен (действием
; ServitudeNetScene, с 0.18.0; его тело в MPN_Actions - VisitCourt). Фильтр локации (данж,
; wilderness) и окно повторов теперь решает ядро (MPN_Blocks) по тегам и
; коду; статусы и выборку "x из y" строит мост.
string[] function MPN_EventCatalog()
  string[] rows = Utility.CreateStringArray(0)
  if !eventList
    return rows
  endIf
  int i = 0
  while i < eventList.length && eventList[i] != none
    pp_baseEvent e = eventList[i]
    if e.eventName != "Deals" && e.eventName != "Meeting with the Jarl"
      rows = Utility.ResizeStringArray(rows, rows.Length + 1)
      rows[rows.Length - 1] = MPN_EventRowOf(e)
    endIf
    i += 1
  endWhile
  return rows
endFunction

function onCityleave(Location newLocation = none)
  if cityTriggerLocation == none || cityTriggerLocation.isSameLocation(newLocation, LocTypeCity)
    return
  endIf
  cityTriggerLocation = none
endFunction