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

; PETPLAY-AI (0.42.0): барьер повторов (MPN_EventBarred - "event|имя" в списке
; MPN_Barred) из патча убран: окно повторов - ОДНА проверка ядра
; (MPN_Blocks.CoreBlock, код repeat) для ивента любого источника и вида.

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
; PETPLAY-AI (0.35.1): ИСКЛЮЧЕНИЕ - "A Day in the City": её
; shouldTriggerEnterCity - НЕ проверка, а запуск: ditcq.start() и ожидание
; по секунде, пока квест сцены стартует (в открытом меню ожидание не
; вернётся вовсе). Каталог звал её на КАЖДУЮ сборку списков - раз в 10 с:
; сборка стояла ~13 с (при открытой панели - до её закрытия) и заводила
; квест сцены плагина без слова владельца; плагин писал в лог
; "[PP] Day in the city failed to start!" на каждую сборку. Теперь каталог
; спрашивает только чистыми условиями (MPN_DayInTheCityStartsHere), а квест
; заводит действие владельца (MPN_StartSceneQuest) - как ванильный
; triggerCityEnter перед execute. Сцены с исходниками сверены - чистые проверки.
; PETPLAY-AI (0.41.1): найдено второе исключение - "Shop assistant" (исходников
; нет, читал по .pex): её shouldTrigger тоже запускает квест с ожиданием; см.
; MPN_ShopAssistantStartsHere. Каталог с 0.41.1 не зовёт её should* вовсе -
; только чистыми условиями.
bool function MPN_EventStartsHere(pp_baseEvent e)
  if !e
    return false
  endIf
  ; PETPLAY-AI (0.35.1): "A Day in the City" - без запуска её квеста (см. выше)
  pp_eventADayInTheCity day = e as pp_eventADayInTheCity
  if day
    return MPN_DayInTheCityStartsHere(day)
  endIf
  ; PETPLAY-AI (0.41.1): "Shop assistant" - то же исключение (см. ниже)
  pp_eventShopAssistant shop = e as pp_eventShopAssistant
  if shop
    return MPN_ShopAssistantStartsHere(shop)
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

; PETPLAY-AI (0.35.1): "A Day in the City" - начинается ли здесь, БЕЗ запуска
; её квеста. Условия те же, что в её shouldTrigger (без ditcq.start()): не
; выключена (extended), владелец рядом, игровые часы 9..16. Место - как у
; ванильного менеджера: вход в ГОРОД (locTypeCity); в таверне, доме и прочих
; интерьерах сцена не начинается (там её квест и раньше сворачивался).
bool function MPN_DayInTheCityStartsHere(pp_eventADayInTheCity day)
  if day.extended
    return false
  endIf
  Location here = lib.player.GetCurrentLocation()
  if !here
    return false
  endIf
  if !here.HasKeyword(locTypeCity)
    return false
  endIf
  if !isSpouseNearby()
    return false
  endIf
  float h = GameHour.GetValue()
  return h >= 9.0 && h <= 16.0
endFunction

; PETPLAY-AI (0.35.1): завести квест сцены перед execute - то, что ванильный
; менеджер делает до executeEvent (triggerCityEnter: shouldTriggerEnterCity
; кандидата). Нужно двум сценам: "A Day in the City" - её shouldTriggerEnterCity
; стартует квест и ждёт (по секунде), пока он стартует; "Shop assistant"
; (0.41.1) - MPN_StartShopAssistantQuest ниже. Прочие сцены квеста не требуют.
; PETPLAY-AI (0.42.1): ответ - ТРИ исхода вместо да/нет (слово пользователя
; 26.12.2026: «почему он не отметился в нашем фреймворке как упавший и
; исправить именно это»). До 0.42.1 «квест не встал» возвращал false, и
; владелец слышал лишь «could not start after all - conditions changed», а
; сцена оставалась в списках - тогда как сцена, закрывшаяся САМА после
; запуска, записывается упавшей здесь (MPN_Actions.OnUpdate,
; MPN_Blocks.NoteFailed). Одна и та же беда плагина - его квест не может
; собрать свои алиасы в этом месте - отмечалась по-разному, смотря каким
; из двух наших шагов поймана (прогон 0.42.0: «Shop display» записалась,
; «Shop assistant» - нет).
;   1 - квест идёт (или сцене он не нужен): сцену заводить;
;   0 - условия сцены уже не держатся - успели измениться за разговор:
;       отказ «conditions changed», ничего не записывается;
;  -1 - квест сцены не встал: та же беда, что сцена, закрывшаяся при
;       старте, - вызывающий записывает её упавшей здесь.
; Зовёт действие владельца (MPN_Actions.StartSceneByName), не каталог:
; startEventByName зовут только при ответе 1.
int function MPN_StartSceneQuest(string name)
  ; PETPLAY-AI (0.41.1): "Shop assistant" - её квест заводит только это место
  if name == "Shop assistant"
    pp_eventShopAssistant shop = MPN_EventByName(name) as pp_eventShopAssistant
    if !shop
      return 1
    endIf
    ; PETPLAY-AI (0.42.1): сначала её условия - те же, что спрашивает каталог.
    ; За разговор (до 90 с ожидания его конца) игрок мог выйти из лавки, время
    ; перейти за 16:00, владелец - отойти. Это не беда места: квест не заводим
    ; (в чужом месте он и не встал бы - и место записалось бы виноватым)
    if !MPN_ShopAssistantStartsHere(shop)
      return 0
    endIf
    if MPN_StartShopAssistantQuest(shop)
      return 1
    endIf
    return -1
  endIf
  if name != "A Day in the City"
    return 1
  endIf
  pp_eventADayInTheCity day = MPN_EventByName(name) as pp_eventADayInTheCity
  if !day
    return 1
  endIf
  if day.shouldTriggerEnterCity(lib.player.GetCurrentLocation())
    return 1
  endIf
  ; PETPLAY-AI (0.42.1): её собственная проверка не различает «условия уже не
  ; те» и «квест не встал» - в обоих случаях false. Различаем здесь: держатся
  ; ли ещё её условия (та же функция, что у каталога)
  if MPN_DayInTheCityStartsHere(day)
    return -1
  endIf
  return 0
endFunction

; PETPLAY-AI (0.41.1): "Shop assistant" - может ли начаться ЗДЕСЬ, только
; условиями (слово пользователя 25.12.2026: «По хорошему мы должны именно
; проверять условиями, а не запускать квест»). Условия - её собственные, по
; байтам shouldTrigger в .pex 5.16.2 (исходников нет; прогнана в симуляторе
; гейта на всех входах): лавка с типом pp_storeLocation, часы игры 8:30 <= h <
; 16:00, владелец рядом (isSpouseNearby). Пятое её условие - ПРЕДЫДУЩАЯ
; локация - сюда не входит: без неё её shouldTrigger отвечает false сразу
; (ничего не запуская), а каталог звал её именно так - квест из каталога не
; заводился никогда, зато сцена с 0.11.0 не могла начаться вовсе. В AI-режиме
; сцену зовёт владелец словом, уже стоя в лавке, - прежняя локация не нужна
bool function MPN_ShopAssistantStartsHere(pp_eventShopAssistant shop)
  if !shop
    return false
  endIf
  Location here = lib.player.GetCurrentLocation()
  if !here
    return false
  endIf
  if !here.HasRefType(shop.pp_storeLocation)
    return false
  endIf
  float h = GameHour.GetValue()
  if h < 8.5 || h >= 16.0
    return false
  endIf
  return isSpouseNearby()
endFunction

; PETPLAY-AI (0.41.1): завести квест "Shop assistant" - тело её shouldTrigger
; ПОСЛЕ условий, по байтам .pex: start, ожидание, пока квест стартует, будильник
; самой сцены на 15 с (её onUpdate убирает квест, если сцена так и не началась).
; Два отличия - мои: ожидание не без предела, как у плагина, а до 10 кругов по
; 2 с (зависший квест не должен вешать действие владельца), и провал пишется
; в лог. false - квест не встал: с 0.42.1 вызывающий записывает сцену упавшей
; здесь (MPN_StartSceneQuest отвечает -1); до 0.42.1 владелец слышал лишь
; «could not start after all». Зовёт действие владельца
; (MPN_StartSceneQuest), не каталог
bool function MPN_StartShopAssistantQuest(pp_eventShopAssistant shop)
  shop.esaq.start()
  Utility.Wait(0.1)
  int rounds = 0
  while shop.esaq.isStarting() && rounds < 10
    Utility.Wait(2.0)
    rounds += 1
  endWhile
  if shop.esaq.isStarting() || !shop.esaq.isRunning()
    lib.warn("[ServitudeNet] Shop assistant: the scene's quest did not start")
    return false
  endIf
  shop.RegisterForSingleUpdate(15.0)
  return true
endFunction

; PETPLAY-AI (0.40.0): ИМЯ СЦЕНЫ, какое видит владелец. У четырёх сцен в самом
; плагине стоит adultery = true (владелец изменяет питомцу: партнёр в постели,
; клиенты в задней комнате, секс с помощником) - с 0.40.0 по 0.40.2 их имена
; помечены словом в скобках. PETPLAY-AI (0.41.0): пометка ушла из имён (слово
; пользователя 25.12.2026) - измену сцене говорит тег adultery на карточке
; игрока (MPN_SceneTags). Имя владельца - снова имя самого плагина. Функция
; осталась: здесь решается, какое имя видит владелец; это имя - во всех наших
; списках, отказах, истории и ключах ("выключен", кулдаун).
string function MPN_SceneShownName(string name)
  return name
endFunction

; Прежнее имя сцены из списков владельца (0.40.0-0.40.2: четыре сцены с изменой
; носили "(adultery)") - нынешнее; прочее имя - как есть. Так владелец, помнящий
; старое имя, всё равно попадает на сцену (MPN_EventByName, StartSceneByName).
string function MPN_ScenePlainName(string shown)
  string[] pairs = MPN_SceneRenames()
  int i = 0
  while i < pairs.length
    int bar = StringUtil.Find(pairs[i], "|")
    if StringUtil.Substring(pairs[i], 0, bar) == shown
      return StringUtil.Substring(pairs[i], bar + 1)
    endIf
    i += 1
  endWhile
  return shown
endFunction

; Пары "прежнее имя|нынешнее имя" - по одной на каждую из четырёх сцен, носивших
; "(adultery)" (0.40.0-0.40.2). Мост переносит под ними "выключен", кулдауны и
; историю старого сейва (флаг "MPN_KeysMigrated|renames3").
string[] function MPN_SceneRenames()
  string[] r = Utility.CreateStringArray(4)
  r[0] = "Extra Helping hand (adultery)|Extra Helping hand"
  r[1] = "Shop display (adultery)|Shop display"
  r[2] = "A night out with friends (adultery)|A night out with friends"
  r[3] = "A stop at an inn with company (adultery)|A stop at an inn with company"
  return r
endFunction

; PETPLAY-AI (0.11.0): событие из eventList по имени (для гейта места в
; MPN_Actions.StartEvent). none - не найдено.
; PETPLAY-AI (0.40.0): ищем по имени, какое видит владелец (MPN_SceneShownName).
; PETPLAY-AI (0.41.0): имя владельца равно имени плагина; прежнее имя сцены
; (с "(adultery)" до 0.41.0) переводится в нынешнее (MPN_ScenePlainName) -
; вызов по памяти не обязан падать
pp_baseEvent function MPN_EventByName(string name)
  if !eventList
    return none
  endIf
  name = MPN_ScenePlainName(name)
  int i = 0
  while i < eventList.length
    if eventList[i]
      string shown = MPN_SceneShownName(eventList[i].eventName)
      if shown == name || (shown != eventList[i].eventName && eventList[i].eventName == name)
        return eventList[i]
      endIf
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
; магазину: питомца привязывают на витрине; "A stop at an inn" - питомца вяжут
; к мебели в общем зале, ночью подходят посетители).
; PETPLAY-AI (0.39.1): "Marital duties" описания не имеет - сцена выведена
; из нашего покрытия (MPN_SceneCovered).
; PETPLAY-AI (0.40.0): большой пересбор по коду (слово пользователя 24.12.2026;
; у Petplay исходники есть лишь у шести сцен - остальные читаны по скомпилированному
; коду и дампу файла плагина). "A night out" - владелец уходит из дома на вечер
; и возвращается (прежний текст описывал вариант с друзьями); Helping hands -
; порка помощником, а не "пользование" питомцем; "Lunch break" - питомец привязан
; у таверны, владелец обедает внутри; "Shop assistant" - владелец идёт по делам,
; покупатели только смотрят; "A Day in the City" - формулировка пользователя.
; Правило пользователя: каждое описание стоит само по себе и НИКОГДА не сравнивает
; сцену с другой (нет "more", "unlike" и тому подобного) - второй сцены может
; не быть в списках владельца в этот момент. "Breakfast" описания не имеет -
; сцена выведена из покрытия.
string function MPN_EventDesc(string name)
  if name == "Walkies"
    return "Walk your pet around town on the leash, showing them off (walled city, daytime)"
  elseIf name == "Helping hand"
    return "Have your pet bound on a cross at home and let a follower whip them"
  elseIf name == "Extra Helping hand"
    return "Have your pet bound on a cross at home, let a follower whip them, then have sex with the helper"
  elseIf name == "A stop at an inn with company"
    return "Tie your pet up for the night in the inn's common room and find yourself company for your own bed"
  elseIf name == "A night out"
    return "Tie your pet up at home for the night and go out on your own; use them as you like when you return, then sleep till morning"
  elseIf name == "A night out with friends"
    return "Tie your pet up at home for the night, go out and bring a partner back to share your bed while your pet watches"
  elseIf name == "A stop at an inn"
    return "Tie your pet up for the night in the inn's common room - late visitors may help themselves while you rest"
  elseIf name == "Lunch break"
    return "Tie your pet up at a post outside the inn and go in for lunch; an old friend may spot you and join"
  elseIf name == "Shop assistant"
    return "Have your pet bound on display in a shop as its advertisement while you run your errands in town - the customers get a good look"
  elseIf name == "Shop display"
    return "Have your pet bound on display in a shop to draw in the customers while you have fun with others in the back room"
  elseIf name == "A Day in the City"
    return "Put your pet on display in the city streets while you do your business"
  elseIf name == "I Need a Drink"
    return "Lock your pet up by the inn door while you drink; offer them to the innkeeper after"
  elseIf name == "Time in the Pillory"
    return "Leave your pet locked in a town contraption while you go shopping, until you return"
  elseIf name == "Time in the Kennel"
    return "Leave your pet locked in the city kennel for 2 hours while you run errands"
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

; PETPLAY-AI (0.41.1): УСЛОВИЯ СЦЕН - место и часы, одна таблица. Слово
; пользователя 25.12.2026: «Нам нужно разделить подсказку блокировки сцен
; "it does not begin here" на "it does not begin here" и "it does not begin at
; this hour" - в зависимости от конкретной причины. Переименовать в карточке
; ивента "Where it starts" в "Conditions" и помимо места (уже выводится) также
; выводить точный временной промежуток (если его есть). Если его нет (вроде в
; A time on display нет ограничения по времени), то не выводить».
; Где что читается: Walkies, I Need a Drink, Time in the Pillory, Time in the
; Kennel, A Day in the City - по исходникам слотов (WhyNot / CanStart /
; MPN_DayInTheCityStartsHere); Helping hand (обе), Lunch break, A night out
; (обе), Shop assistant (обе), A stop at an inn (обе) - по дизассембляции их
; pex (исходников нет: shouldTrigger); какие имена и варианты (adultery) сидят
; на одном скрипте - по VMAD квеста событий в esp. Сцены вне нашего покрытия
; (Breakfast, A Long Day in the City, Marital duties) и визит к двору (строку
; собирает мост) здесь не нужны.
; Прочие условия сцены (владелец рядом, не верхом, другой разговор, второй
; день после обеда) в таблицу не входят: каталог по-прежнему спрашивает саму
; сцену (MPN_EventStartsHere), а когда та не может начаться, таблица называет
; ПРИЧИНУ - вне своих часов код hour, иначе place - и точные условия в отказе
; владельцу. Строка таблицы: "место|от|до" - часы игры дробью (14.5 = 14:30),
; "-" = любое время; место - с маленькой буквы: оно же стоит в отказе.
string function MPN_SceneRule(string name)
  if name == "Walkies"
    return "outdoors in a walled city|8|20"
  elseif name == "I Need a Drink"
    return "in an inn|20|4"
  elseif name == "Time in the Pillory"
    return "outdoors in a hold capital|8|18"
  elseif name == "Time in the Kennel"
    return "outdoors in Whiterun, Solitude, Markarth, Windhelm or Riften|-|-"
  elseif name == "A Day in the City"
    return "in a city|9|16"
  elseif name == "Helping hand" || name == "Extra Helping hand"
    return "at home|11.5|20"
  elseif name == "Lunch break"
    return "outdoors in a city|11|17"
  elseif name == "A night out" || name == "A night out with friends"
    return "at home|16.25|22"
  elseif name == "Shop assistant" || name == "Shop display"
    return "in a shop|8.5|16"
  elseif name == "A stop at an inn" || name == "A stop at an inn with company"
    return "in an inn|14.5|22.5"
  endIf
  return ""
endFunction

; Час игры дробью - как на часах: 14.5 -> "14:30", 8 -> "8:00"
string function MPN_HourText(float h)
  int whole = h as Int
  int minutes = ((h - (whole as Float)) * 60.0 + 0.5) as Int
  if minutes >= 60
    whole += 1
    minutes -= 60
  endIf
  string m = minutes as String
  if minutes < 10
    m = "0" + m
  endIf
  return (whole as String) + ":" + m
endFunction

; Условия сцены одной строкой - карточке ("Conditions") и отказам владельцу:
; "in an inn, from 14:30 to 22:30"; сцена любого времени - одно место; сцены
; нет в таблице - ""
string function MPN_SceneConditions(string name)
  string rule = MPN_SceneRule(name)
  if rule == ""
    return ""
  endIf
  string place = MPN_Blocks.Field(rule, 0)
  string from = MPN_Blocks.Field(rule, 1)
  if from == "-"
    return place
  endIf
  return place + ", from " + MPN_HourText(from as Float) + " to " + MPN_HourText(MPN_Blocks.Field(rule, 2) as Float)
endFunction

; Вне своих часов ли сцена сейчас. Только у сцены с часами; окно через полночь
; (20 -> 4) читается как положено
bool function MPN_SceneHourWrong(string name)
  string rule = MPN_SceneRule(name)
  if rule == ""
    return false
  endIf
  string from = MPN_Blocks.Field(rule, 1)
  if from == "-"
    return false
  endIf
  float a = from as Float
  float b = MPN_Blocks.Field(rule, 2) as Float
  float h = GameHour.GetValue()
  if a <= b
    return h < a || h > b
  endIf
  return h < a && h > b
endFunction

; PETPLAY-AI (0.14.0): ЕДИНАЯ правда о сцене - "" = может начаться прямо
; сейчас, иначе "code|текст отказа". Эту же функцию зовут каталог
; (MPN_EventCatalog) и действие (MPN_Actions.StartEvent) - дублей "пул +
; гейт" нет. Тексты - прежние отказы действия, дословно. Правила ядра
; (off/failed/dungeon/sense) добавляет MPN_Blocks.CoreBlock - с 0.42.0 и окно
; повторов (код repeat): собственная проверка сцены убрана
string function MPN_EventBlockReason(pp_baseEvent e)
  if !e
    return "busy|it cannot start right now"
  endIf
  ; PETPLAY-AI (0.11.0): сцена должна начинаться в своём месте (0665 и так
  ; говорит "a scene begins in its proper place and time"). Кейс 12/08:
  ; Walkies, запущенная в таверне, молча умирала в execute() и вешала
  ; менеджер событий.
  ; PETPLAY-AI (0.41.1): причина называется точно (слово пользователя
  ; 25.12.2026): сцена вне своих часов - код hour и когда звать снова; иначе
  ; место - код place и куда идти. Условия - из таблицы (MPN_SceneConditions);
  ; сцены вне таблицы - прежний общий отказ
  if !MPN_EventStartsHere(e)
    string nm = MPN_SceneShownName(e.eventName)
    string where = MPN_SceneConditions(nm)
    if where == ""
      return "place|The '" + nm + "' scene does not begin here - it wants its proper place and hour. Say where you two are going, and call it again once you are there"
    elseif MPN_SceneHourWrong(nm)
      return "hour|The '" + nm + "' scene does not begin at this hour - it begins " + where + ". Call it again then"
    endIf
    return "place|The '" + nm + "' scene does not begin here - it begins " + where + ". Say where you two are going, and call it again once you are there"
  endIf
  ; PETPLAY-AI (0.40.2): тяжёлый бондаж на питомце - у MP при нём не
  ; начинается ни одна сцена (его собственное условие canStartEvent), а
  ; владелец до 0.40.2 читал безликое "it cannot start right now". Теперь -
  ; понятная причина (слово пользователя 25.12.2026); тот же отказ - у сцены
  ; ядра (MPN_Blocks.HeavySceneBlock)
  if SN_Rules.HeavyWorn()
    return MPN_Blocks.HeavySceneBlock()
  endIf
  if !MPN_CanStartAI(e)
    return "busy|it cannot start right now"
  endIf
  return ""
endFunction

; PETPLAY-AI (0.14.0): каталог-строка одной сцены (формат - MPN_Blocks.Row):
; "имя|теги|code|текст". Описания - голосом владельца (MPN_EventDesc; фолбэк
; - infoText в одну строку). Теги - MPN_SceneTags; правила ядра по тегу town
; (правило смысла) применяет мост.
; PETPLAY-AI (0.41.0): имя строки - имя самого плагина (MPN_SceneShownName; с
; 0.40.0 по 0.40.2 четыре сцены носили "(adultery)") - по нему идут списки,
; история, "выключен" и кулдаун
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
  string nm = MPN_SceneShownName(e.eventName)
  ; PETPLAY-AI (0.41.1): условия сцены - карточке игрока (строка "Conditions":
  ; место и часы из таблицы, MPN_SceneRule)
  MPN_Blocks.Conditions("scene", nm, MPN_SceneConditions(nm))
  ; PETPLAY-AI (0.41.1): две сцены закрывают питомца в устройство Devious
  ; Devices: Contraptions - без мода стоят серыми, "Requires ..." (слово
  ; пользователя 25.12.2026). Мод спрашивается молча (IsPluginFound): их
  ; собственный Zadc() звал бы GetFormFromFile по отсутствующему файлу
  string lacking = ""
  if nm == "I Need a Drink" || nm == "Time in the Pillory"
    if !PO3_SKSEFunctions.IsPluginFound("Devious Devices - Contraptions.esm")
      lacking = "Devious Devices: Contraptions"
    endIf
  endIf
  MPN_Blocks.Requires("scene", nm, lacking)
  return MPN_Blocks.Row(nm, MPN_SceneTags(e), MPN_EventBlockReason(e), nm + " - " + d)
endFunction

; PETPLAY-AI (0.41.0): ТЕГИ сцены - поле тегов её строки каталога; на карточке
; игрока их рисует страница (MPN_UI.EventRecord). town - служебная пометка
; ядра (город, дом, таверна: правило смысла и место в "Conditions"); adultery -
; свойство самого события плагина (владелец изменяет питомцу); long - список
; пользователя (MPN_SceneLong). Прежняя общая пометка heavy ушла: ядро читало
; по ней правило данжа до 0.20.1, а на карточке она звала бы тяжёлым бондажем
; всякую сцену
string function MPN_SceneTags(pp_baseEvent e)
  string t = "town"
  if e.adultery
    t += ",adultery"
  endIf
  if MPN_SceneLong(e.eventName)
    t += ",long"
  endIf
  return t
endFunction

; Долгая сцена - по списку пользователя (слово 25.12.2026): «A night out (обе),
; a stop at an inn (обе), helping hand (обе), a day in the city, shop display,
; shop assistant, Jarl». Визит к Ярлу - десятый, его строку собирает мост.
; У самого Petplay долгая (shortEvent = false) из наших сцен только одна -
; визит к Ярлу; остальные девять он назвал долгими сам, пометка Long идёт
; отсюда, а не от свойства события
bool function MPN_SceneLong(string name)
  if name == "A night out" || name == "A night out with friends" || name == "A stop at an inn" || name == "A stop at an inn with company"
    return true
  elseIf name == "Helping hand" || name == "Extra Helping hand" || name == "A Day in the City" || name == "Shop assistant" || name == "Shop display"
    return true
  endIf
  return false
endFunction

; PETPLAY-AI (0.14.0): каталог-строка сцены по имени (для действия
; StartEvent). "" = такой сцены нет либо по имени она не запускается.
string function MPN_EventRow(string name)
  pp_baseEvent e = MPN_EventByName(name)
  if !e
    return ""
  endIf
  if !MPN_SceneCovered(e.eventName)
    return ""
  endIf
  return MPN_EventRowOf(e)
endFunction

; PETPLAY-AI (0.39.1): сцена ВНЕ нашего покрытия - её нет в каталоге и по
; имени она не запускается (владельцу список её не называет, вызов по памяти
; получает отказ маршрута). "Deals" - сделки ИИ ведёт сам; "Meeting with the
; Jarl" - стартом по имени не работает (hold ставит только Begin), визит к
; двору мост кладёт отдельной строкой массива сцен (действием
; ServitudeNetScene, с 0.18.0; его тело в MPN_Actions - VisitCourt);
; "Marital duties" - лишняя, повторяет секс-трюк (слово пользователя
; 24.12.2026). Код самого Petplay не тронут.
; PETPLAY-AI (0.40.0): + "A Long Day in the City" - в Petplay 5.16.2 выключена
; самим автором (её shouldTrigger всегда false, вес сбрасывается в 0 при
; загрузке: регистрация заменена визитом к Ярлу), у нас стояла вечно
; заблокированной строкой с "пустой" подсказкой; + "Breakfast" - нашу проверку
; места не проходит никогда (у неё есть только триггер "проснулся"), а
; собственный триггер Petplay в AI-режиме выключен - владельцу её не запустить.
; Обе убрать - слово пользователя 24.12.2026.
bool function MPN_SceneCovered(string name)
  if name == "Deals" || name == "Meeting with the Jarl" || name == "Marital duties"
    return false
  endIf
  if name == "A Long Day in the City" || name == "Breakfast"
    return false
  endIf
  return true
endFunction

; PETPLAY-AI (0.14.0): КАТАЛОГ сцен массивом строк - по КАЖДОЙ сцене
; eventList, включая блокнутую (прежде - пул только из стартуемых,
; MPN_EventMenuLines). Сцены вне нашего покрытия (MPN_SceneCovered:
; "Deals", "Meeting with the Jarl", с 0.39.1 "Marital duties", с 0.40.0
; "A Long Day in the City" и "Breakfast")
; исключены. Фильтр локации (данж,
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
    if MPN_SceneCovered(e.eventName)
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