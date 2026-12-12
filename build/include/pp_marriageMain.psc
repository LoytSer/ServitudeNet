;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 9
Scriptname pp_marriageMain Extends Quest Hidden Conditional

;BEGIN ALIAS PROPERTY Spouse
;ALIAS PROPERTY TYPE ReferenceAlias
ReferenceAlias Property Alias_Spouse Auto
;END ALIAS PROPERTY

;BEGIN ALIAS PROPERTY Player
;ALIAS PROPERTY TYPE ReferenceAlias
ReferenceAlias Property Alias_Player Auto
;END ALIAS PROPERTY

;BEGIN FRAGMENT Fragment_4
Function Fragment_4()
;BEGIN CODE
; Permanent chastity
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_6
Function Fragment_6()
;BEGIN CODE
; Normal operation
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_2
Function Fragment_2()
;BEGIN CODE
lib.clearPackage(spouse, startForceGreetPackage)
lib.clearPackage(spouse, releaseStartPackage)
log("Removed initial package")
lib.rm.endCuffPeriod()
lib.destroyItems()
Utility.wait(1.0)
shutDown()
;reset()
stop()
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_8
Function Fragment_8()
;BEGIN CODE
; Part time
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_7
Function Fragment_7()
;BEGIN CODE
; "Trial period", no extra events yet
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_5
Function Fragment_5()
;BEGIN CODE
; "Trial period" starting, no extra events yet
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_0
Function Fragment_0()
;BEGIN CODE
SetStage(10)
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment


pp_lib property lib auto
pp_marriageProgression property mp auto
pp_ticker property ticker auto

Package property startForceGreetPackage auto
Package property hesitantFinishPackage auto
Package property releaseStartPackage auto
Package property annFGPackage auto
Quest property hesitantEndForceGreetQuest auto
Quest property releaseScenePt1 auto
Quest property releaseScenePt2 auto
Quest property helloDialogue auto

bool property isVirgin auto hidden conditional
bool confessedIsVirgin
bool hesitant
bool property partTime auto hidden conditional

bool property hesitantEnd auto hidden conditional

Actor property spouse hidden
  Actor function get()
    return Alias_Spouse.GetActorRef()
  endFunction
endProperty

bool property releaseIsRunning hidden
  bool function get()
    return releaseScenePt1.isRunning() || releaseScenePt2.isRunning()
  endFunction
endProperty

GlobalVariable property _timesReleased auto
; How many releases has the player had
int property timesReleased hidden
  int function get()
    return _timesReleased.getValueInt()
  endFunction

  function set(int n)
    _timesReleased.setValueInt(n)
  endFunction
endProperty

GlobalVariable property _petStartTime auto
; When the player originally became a pet
float property petStartTime hidden
  float function get()
    return _petStartTime.getValue()
  endFunction

  function set(float n)
    _petStartTime.setValue(n)
  endFunction
endProperty

GlobalVariable property _daysUntilRelease auto
; Days until next release date
float property daysUntilRelease hidden
  float function get()
    return _daysUntilRelease.getValue()
  endFunction

  function set(float n)
    _daysUntilRelease.setValue(n)
  endFunction
endProperty

GlobalVariable property _releaseDate auto
; When is the player due for next release
float property releaseDate hidden
  float function get()
    return _releaseDate.getValue()
  endFunction

  function set(float n)
    _releaseDate.setValue(n)
  endFunction
endProperty

GlobalVariable property _timesAskedRelease auto
; How many times has the player asked spouse for time left in belt
int property timesAskedRelease hidden
  int function get()
    return _timesAskedRelease.getValueInt()
  endFunction

  function set(int n)
    _timesAskedRelease.setValue(n)
  endFunction
endProperty

GlobalVariable property _timesSkippedRelease auto
; How many times has player skipped their release, either by being demanded or by begging
int property timesSkippedRelease hidden
  int function get()
    return _timesSkippedRelease.getValueInt()
  endFunction

  function set(int n)
    _timesSkippedRelease.setValue(n)
  endFunction
endProperty

GlobalVariable property _virginStart auto
; Was player a virgin when starting
bool property virginStart hidden
  bool function get()
    return _virginStart.getValueInt() > 0
  endFunction

  function set(bool v)
    _virginStart.setValueInt(SexLabUtil.IntIfElse(v, 1, 0))
  endFunction
endProperty

; Time after which break can be requested
GlobalVariable property pp_partTimeAllowedTime auto
; 0 - No break
; 1 - Currently on break
; 2 - Break requested
GlobalVariable property pp_partTimeBreak auto

GlobalVariable property pp_annCurrent auto
GlobalVariable property pp_annDone auto

GlobalVariable property pp_helperPlugEnd auto
; Returns which type of plug the player should currently have
; "helper" | "teaser"
string property currentPlug hidden
  string function get()
    if pp_helperPlugEnd.getValue() > 0.0
      return "helper"
    endIf
    return "teaser"
  endFunction
endProperty

float lastTimeAskedRelease = 0.0
float currentPeriodStart = 0.0
float property currentUninterruptedPeriodStart = 0.0 auto
float property longestPeriodLength = 0.0 auto
GlobalVariable property pp_unknownPeriod auto
GlobalVariable property pp_releaseDeniedOnce auto

float property currentPeriodDaysLocked hidden
  float function get()
    return Utility.getCurrentGameTime() - currentPeriodStart
  endFunction
endProperty

float property currentUninterruptedPeriodDaysLocked hidden
  float function get()
    return Utility.getCurrentGameTime() - currentUninterruptedPeriodStart
  endFunction
endProperty

; The game day when the "times asked for release" counter was last decayed
float lastAskedDecay = 0.0

function startEventStart()
  confessedIsVirgin = false
  hesitant = false
  hesitantEnd = false

  lib.prefs.initActor(spouse)

  ; Use VaginalCount here instead of Vaginal
  ; Vaginal can be 0 or unskilled, while still having positive VaginalCount
  isVirgin = !lib.sl.hadSex(lib.player) || lib.sl.GetSkill(lib.player, "VaginalCount") < 1
  log("player is virgin: " + isVirgin)

  helloDialogue.start()
endFunction

function startEventStripPlayer(bool both = false)
  Game.ForceThirdPerson()
  lib.stripActor(lib.player, true)
  if both
    lib.stripActor(Alias_Spouse.GetActorRef(), true)
  endIf
endFunction

function startEventEquipPlayer(int type = 0)
  lib.equipPetPlug()
  lib.equipCurrentPetBelt()
endFunction

function confessVirginity()
  confessedIsVirgin = true
  virginStart = true
endFunction

function setHesitant()
  hesitant = true
endFunction

function setPartTime()
  partTime = true
endFunction

function startEventSex()
  lib.clearPackage(spouse, startForceGreetPackage)
  log("Removed initial package")
  int rType = getRelationshipType()
  string extraTags = "loving"

  if rType == 1
    extraTags = extraTags + ",lesbian"
  endIf

  petStartTime = Utility.getCurrentGameTime()

  if hesitant && !confessedIsVirgin && !partTime
    setStage(100)
    hesitantEndForceGreetQuest.start()
    registerForModEvent("HookAnimationEnd_pp", "hesitantStartEnd")
    lib.startSpouseSex("bottom", "vaginal", Alias_Spouse.GetActorRef(), hook = "pp", extraTags = extraTags)
  elseif !hesitant && !confessedIsVirgin
    if (partTime)
      setStage(300)
      calculateNextAllowedBreak()
    else
      setStage(200)
    endIf
    startEvents()
    lib.startRestraints()
    lib.startSpouseSex("top", "oral", Alias_Spouse.GetActorRef(), extraTags = extraTags)
  else
    ; Player confessed virginity. PETPLAY: no permanent chastity - same as a normal start.
    setStage(200)
    startEvents()
    lib.startRestraints()
    lib.startSpouseSex("top", "oral", Alias_Spouse.GetActorRef(), extraTags = extraTags)
  endIf

  ticker.start()
  ticker.startTicker()
endFunction

function startEvents(bool skipProgression = false)
  lib.internalEvents.start()
  lib.em.start()
  lib.em.registerEvents()
  lib.em.startEventPoll()
  lib.startRestraints()
  ;lib.rm.startMonitor()
  if !skipProgression
    mp.start()
  endIf
  lib.initDCURDialogueBlock()
endFunction

event hesitantStartEnd(int tid, bool hasPlayer)
  unregisterForModEvent("HookAnimationEnd_pp")
  log("hesitant start ending")
  ActorUtil.AddPackageOverride(spouse, hesitantFinishPackage, 99)
  hesitantEnd = true
endEvent

function hesitantStartFinish()
  if getStage() != 100
    warn("hesitantStartFinish() called from wrong stage! " + getStage())
    return
  endIf
  log("Finishing hesitant start...")
  lib.clearPackage(spouse, hesitantFinishPackage)
  ;log("FG Package removed from spouse")
  setStage(101)
  ;log("Stage advanced to 101")
  if !confessedIsVirgin && lib.playerBeltType() < 0
    startEventEquipPlayer()
  endIf
  
  setNextRelease(7.0, false, 0.95, 1.3)
  log("Next release set")
  startEvents(true)
  lib.startRestraints()
endFunction


function setNextRelease(float baseDaysUntil, bool exact = false, float minVar = 0.9, float maxVar = 1.30)
  if baseDaysUntil < 1.0
    baseDaysUntil = 1.0
  endIf

  log("Setting next release about " + baseDaysUntil + " days ahead.")

  float now = Utility.getCurrentGameTime()
  currentPeriodStart = now

  if (currentUninterruptedPeriodStart == 0.0)
    currentUninterruptedPeriodStart = now
  endIf

  if exact
    releaseDate = now + PapyrusUtil.clampFloat(baseDaysUntil, 1.0, lib.config.termLength)
  else
    releaseDate = now + PapyrusUtil.clampFloat(baseDaysUntil * Utility.randomFloat(minVar, maxVar), 1.0, lib.config.termLength)
  endIf
  log("Release date is " + releaseDate + ", now is " + now)
  calcDaysRemaining()
  dayTracker()
endFunction

function doubleDaysUntilRelease()
  log("Doubling the remaining days in lockup")
  float now = Utility.getCurrentGameTime()

  float daysRemaining = releaseDate - now

  releaseDate = now + PapyrusUtil.clampFloat(daysRemaining * 2.0, daysRemaining, lib.config.termLength)

  calcDaysRemaining()
  dayTracker()
endFunction

function addDays(float daysToAdd, float minVar = 0.9, float maxVar = 1.20)
  if daysToAdd < 0.5
    daysToAdd = 0.5
  endIf

  log("Adding " + daysToAdd + " until next release")

  releaseDate = releaseDate + PapyrusUtil.clampFloat(daysToAdd * Utility.randomFloat(minVar, maxVar), 0.5, lib.config.punishmentLength)
  calcDaysRemaining()
  dayTracker()
endFunction

function calcDaysRemaining()
  float now = Utility.getCurrentGameTime()
  daysUntilRelease = releaseDate - now
  if lib.isDev
    log(daysUntilRelease + " days until release")
  endIf
endFunction

function askTimeUntilRelease()
  lastTimeAskedRelease = Utility.getCurrentGameTime()
  timesAskedRelease = timesAskedRelease + 1
  lastAskedDecay = lastTimeAskedRelease
  lib.sla.UpdateActorExposure(spouse, 1, "reminding pet she needs to stay locked")
  log("Player asked time until release, counter is now at " + timesAskedRelease)
endFunction

function addTimeOnAsk()
  ; Fourth ask within a short period should trigger this,
  ; so the multiplier is 1
  int multiplier = timesAskedRelease - 3
  float pDays = 2.0 * multiplier
  if pDays > lib.config.punishmentLength
    pDays = lib.config.punishmentLength
  endIf
  addDays(pDays)
  lib.sla.UpdateActorExposure(spouse, 3, "adding extra days for pet lockup for asking about it too much")
endFunction

function dayTracker()
  ;log("dayTracker()")
  unregisterForUpdateGameTime()
  if daysUntilRelease <= 0.5 && daysUntilRelease > 0.01
    registerForSingleUpdateGameTime(daysUntilRelease * 24.0)
  else
    registerForSingleUpdateGameTime(12.0)
  endIf
endFunction

event onUpdateGameTime()
  ;log("onUpdateGameTime()")
  calcDaysRemaining()
  dayTracker()
  
  float now = Utility.getCurrentGameTime()
  ; More than one day since player asked how long until release,
  ; decay the ask counter by one
  if now - lastAskedDecay > 1.0 && timesAskedRelease > 0
    timesAskedRelease = timesAskedRelease - 1
    lastAskedDecay = now
  endIf
  
  ; PETPLAY: there is no chastity term, so the release scene never starts.
endEvent

function addRelease()
  info("Player granted relase")
  timesReleased = timesReleased + 1
  lastTimeAskedRelease = 0.0
  timesAskedRelease = 0
  
  if (currentUninterruptedPeriodDaysLocked > longestPeriodLength)
    longestPeriodLength = currentUninterruptedPeriodDaysLocked
  endIf

  currentUninterruptedPeriodStart = Utility.getCurrentGameTime()
endFunction

; 0: straight
; 1: lesbian
; 2: gay (?)
int function getRelationshipType()
  int p = lib.sl.getGender(lib.player)
  int s = lib.sl.getGender(spouse)

  if (p == 0 && s == 1) || (p == 1 && s == 0)
    return 0
  elseif (p == 1 && s == 1)
    return 1
  elseif (p == 0 && s == 0)
    return 2
  endIf
endFunction

function shutDown()
  lib.clearDCURDialogueBlock()
  lib.internalEvents.stop()
  lib.em.stop()
  helloDialogue.stop()
  ticker.UnregisterForUpdate()
  ticker.stop()
  unregisterForUpdateGameTime()
endFunction

function calcNextReleaseDate()
  float mult = timesReleased as float
  if mult < 1.0
    mult = 1.0
  endIf
  float days = (Math.sqrt(mult * 30.0) + ( mult / 3.0 )) * lib.config.termLengthMult

  days = PapyrusUtil.clampFloat(days, 2.0, lib.config.termLength)

  setNextRelease(days, false, 0.9, 1.15)
endFunction

function addDefaultPunishment(bool add = true)
  log("Owner was angered, adding extra days")
  float pMult = (timesReleased as float) / 3.0
  ; If no releases have been given yet, make sure there's at least a couple of days of punishment
  if pMult < 0.1
    pMult = 1.0 / 3.0
  endIf
  float pDays = 6.0 * pMult
  if pDays > lib.config.punishmentLength
    pDays = lib.config.punishmentLength
  endIf
  if add
    addDays(pDays, 0.8, 1.4)
  else
    setNextRelease(pDays, false, 0.8, 1.4)
  endIf
endFunction


; Version of the chastity period, where the player needs to ask to be let out, to be let out.
; Spouse won't force greet when the time is up.
; Also asking for release too early, will add more days.
; And there won't be any hints how long is left.
state unknownDays
  Event onBeginState()
    log("Starting period of unkown duration")
    pp_unknownPeriod.setValueInt(1)
    float mult = (timesReleased as float) / 2.0
    float days = 12.0 * mult
    ; This should end up with term length between
    ; 7 days and 75% of the max set term.
    days = PapyrusUtil.clampFloat(days, 10.0, lib.config.termLength / 2.0)
    setNextRelease(days, false, 0.7, 1.5)
  endEvent

  ; A bit more harsh version of added time when the whole thing is unknown.
  ; Adds days based on how large portion of the current chastity sentence has passed.
  ; More days are added the closer the current release date is, up to the max set in config.
  function addTimeOnAsk()
    log("Adding time to unknown period")
    float now = Utility.getCurrentGameTime()
    if releaseDate > now
      float periodDaysPassed = now - currentPeriodStart

      float currentPeriodLength = releaseDate - currentPeriodStart
      float periodPassedPct = periodDaysPassed / currentPeriodLength

      float pDays = periodPassedPct * lib.config.punishmentLength
      pDays = PapyrusUtil.clampFloat(pDays, 1.0, lib.config.punishmentLength)

      addDays(pDays, 0.9, 1.1)

      lib.sla.UpdateActorExposure(spouse, Math.floor(periodPassedPct * (10 as float) + 0.5), "increasing pet lockup time for asking for release too early")
    endIf
  endFunction

  event onEndState()
    log("Unknown duration period ending")
    pp_unknownPeriod.setValueInt(0)
  endEvent
endState

function startReleaseScene()
  log("Starting release quest")
  releaseScenePt1.start()
  Utility.wait(0.2)
  if !releaseScenePt1.isRunning()
    error("pp_marriageReleasePt1 failed to start!")
  endIf
endFunction

function setChastityPermanent()
  setStage(500)
  denyPlayerPermanently()
  unregisterForUpdateGameTime()
endFunction

function switchToTeaserPlug()
  lib.unequipPetPlugs()
  lib.equipPetPlug()
  pp_helperPlugEnd.setValue(0.0)
  lib.player.removeItem(lib.plugHelperVagInventory, 1, true)
endFunction

function remindPlayer()
  lib.sla.UpdateActorExposure(spouse, 3, "reminding pet of her permanent lockup")
endFunction

function denyPlayer()
  lib.sla.UpdateActorExposure(spouse, 5, "denying pet her orgasm")
endFunction

function denyPlayerPermanently()
  lib.sla.UpdateActorExposure(spouse, 20, "denying pet her orgasm permanently")
endFunction

event edgePlayer(string eventName, string actorName, float unused, Form sender)
  if actorName == lib.player.getLeveledActorBase().GetName() && lib.em.isSpouseNearby()
    lib.sla.UpdateActorExposure(spouse, 4, "watching pet get edged")
  endIf
endEvent

event vibratePlayer(string eventName, string actorName, float vibStrength, Form sender)
  if actorName == lib.player.getLeveledActorBase().GetName() && lib.em.isSpouseNearby()
    lib.sla.UpdateActorExposure(spouse, 2, "watching pet get teased")
  endIf
endEvent

function onLoadGame()
  ;log("onLoadGame()")
  RegisterForModEvent("HookOrgasmEnd", "sexlabOrgasm")
  RegisterForModEvent("DeviceEdgedActor", "edgePlayer")
  RegisterForModEvent("DeviceVibrateEffectStop", "vibratePlayer")

  if getStage() >= 500
    ; Doubt anyone will ever see this, but feels like a fun idea :P
    calculateAnniversary()
  endIf
endFunction

event sexlabOrgasm(int tid, bool hasPlayer)
  if hasPlayer
    ;log("Player was involved in a sexlab scene")

    if !lib.em.isSpouseNearby()
      ;log("Spouse was nowhere to be seen, aborting.")
      return
    endIf

    sslThreadController ctrl = lib.sl.GetController(tid)

    Actor[] actors = ctrl.Positions
    int i = actors.Length
    if i == 1
      ; only player
      ;log("Player was alone")
      lib.sla.UpdateActorExposure(spouse, 5, "watching pet pleasure herself")
      return
    endIf

    while i > 0
      i -= 1
      if actors[i] && actors[i] == spouse
        ;log("Spouse was in the scene")
        ; Don't adjust spouse arousal if they were present in the animation
        return
      endIf
    endWhile
    
    ;log("Player was with others")
    lib.sla.UpdateActorExposure(spouse, 7, "watching pet helping others orgasm")
  endIf
endEvent


function calculateAnniversary()

  float days = 0.0
  if !virginStart
    ; Normal start, use time since last orgasm
    days = lib.sla.GetActorDaysSinceLastOrgasm(lib.player)
  else
    ; Virgin start, use time since agreeing to become pet
    days = Utility.GetCurrentGameTime() - petStartTime
  endIf

  float pctYears = days / 365.0
  int years = Math.floor(pctYears)

  info("calculateAnniversary(): " + pctYears + "%, " + years + " years.")

  pp_annCurrent.SetValueInt(years)

  if pp_annDone.GetValueInt() < years
    ; Had issues with this just being in the quest alias, do it this way instead
    ActorUtil.AddPackageOverride(spouse, annFGPackage, 95)
  endIf
endFunction

function anniversaryDone()
  ActorUtil.RemoveAllPackageOverride(annFGPackage)
  pp_annDone.SetValueInt(pp_annCurrent.GetValueInt())
  ; In case you're reading this, try not to go around this posting fake pics :P
  Debug.MessageBox("I didn't expect anyone to actually get this far, so congrats!\n\nPlease post a picture of this in the loverslab thread!\n\n- Srende\n\n" + lib.sla.GetActorDaysSinceLastOrgasm(lib.player))
endFunction

function startBreak()
  if (getStage() < 300 || getStage() >= 400)
    warn("startBreak() called in wrong stage!")
    return
  endIf
  log("Starting break")
  ticker.stopTicker()
  lib.em.goToState("breakTime")
  mp.startBreak()
  lib.unequipAllCommonItems()
  lib.rm.endCuffPeriod()

  UnregisterForUpdateGameTime()
  
  pp_partTimeBreak.SetValueInt(1)
endFunction

function endBreak(bool skipReleaseDate = false)
  if (getStage() < 300 || getStage() >= 400)
    warn("endBreak() called in wrong stage!")
    return
  endIf
  log("Ending break")
  lib.equipCurrentPetPlug()
  lib.equipCurrentPetBelt()
  
  if (mp.getStage() >= 32)
    lib.equipPetCollar()
  endIf
  
  lib.em.goToState("")
  float breakDuration = mp.endBreak()
  lib.rm.breakAdjust(breakDuration)
  ticker.startTicker()
  
  calculateNextAllowedBreak()
  pp_partTimeBreak.SetValueInt(0)

  if (!skipReleaseDate)
    calcNextReleaseDate()
  else
    warn("Not setting release date in endBreak()")
  endIf
endFunction

function calculateNextAllowedBreak()
  float now = Utility.GetCurrentGameTime()

  float timeBeforeBreak = 7.0 + (timesReleased * 1.5)
  pp_partTimeAllowedTime.setValue(now + timeBeforeBreak)
endFunction

string logPrefix = "[marriage] "
function log(string msg)
  lib.log(logPrefix + msg)
endFunction
function info(string msg)
  lib.info(logPrefix + msg)
endFunction
function warn(string msg)
  lib.warn(logPrefix + msg)
endFunction
function error(string msg)
  lib.error(logPrefix + msg)
endFunction

function updateCopyPeriodStart()
  currentUninterruptedPeriodStart = currentPeriodStart
endFunction
; PETPLAY (Debug page): skip the spouse's offer - straight from stage 10 to 200,
; collared and plugged, with events, restraints and the daily ticker running.
string function debugSkipToPet()
  if getStage() >= 200
    return "you're past the offer already (stage " + getStage() + ")"
  endIf
  if !spouse
    return "the marriage quest has no spouse"
  endIf
  log("Debug: skipping the offer, stage " + getStage() + " -> 200")
  startEventStart()
  lib.clearPackage(spouse, startForceGreetPackage)
  ActorUtil.RemovePackageOverride(spouse, hesitantFinishPackage)
  hesitant = false
  hesitantEnd = false
  partTime = false
  confessedIsVirgin = false
  petStartTime = Utility.getCurrentGameTime()
  startEventEquipPlayer(1)
  setStage(200)
  startEvents()
  lib.startRestraints()
  ticker.start()
  ticker.startTicker()
  return ""
endFunction
