scriptname pp_marriageProgression extends Quest

pp_lib            property lib  auto
pp_marriageMain   property mm   auto
pp_mpBedDeny      property beds auto

ReferenceAlias property playerAlias auto
ReferenceAlias property spouseAlias auto

MiscObject     property gold        auto

; Quest stages
; 0 - Starts here
; 10 - initial, nothing happens
; 30 - player gets collared
; 31 - player is being collared
; 32 - player is collared
; 40 - Start deny home beds (FG)
; 41 - Bed use is denied
; 50 - Start Gold tax (FG)
; 51 - All earnings are taxed

float property daysUntilCollaring = 15.0 autoreadonly hidden
float property daysUntilBedDeny = 25.0 autoreadonly hidden

float property currentStageStartedAt = 0.0 auto hidden

float property breakStartedAt = 0.0 auto hidden
float property totalBreakTime = 0.0 auto hidden
float property stageBreakTime = 0.0 auto hidden

GlobalVariable property _petStartTime auto
; When the player originally became a pet
float property petStartTime hidden
  float function get()
    return _petStartTime.getValue()
  endFunction
endProperty

float property daysAsAPet hidden
  float function get()
    return Utility.getCurrentGameTime() - petStartTime - totalBreakTime
  endFunction
endProperty

float property daysInCurrentStage hidden
  float function get()
    return Utility.getCurrentGameTime() - currentStageStartedAt - stageBreakTime
  endFunction
endProperty

Actor property player hidden
  Actor function get()
    return playerAlias.getActorReference()
  endFunction
endProperty

Actor property spouse hidden
  Actor function get()
    return spouseAlias.getActorReference()
  endFunction
endProperty

ReferenceAlias property _goldContainer auto
ObjectReference property goldContainer hidden
  ObjectReference function get()
    return _goldContainer.getReference()
  endFunction
  function set(ObjectReference o)
    _goldContainer.forceRefTo(o)
  endFunction
endProperty

ReferenceAlias property mistressTitleAlias auto
ReferenceAlias property masterTitleAlias   auto

GlobalVariable property pp_spouseGoldSpent auto

; -------------------------------------------
;      General bits
; -------------------------------------------

function dailyUpdate()
  log("Daily update")
  int currentStage = getStage()
  log("Days in stage " + currentStage + ": " + daysInCurrentStage)
  log("Days as a pet: " + daysAsAPet)

  ; Check if player should be collared
  ; PETPLAY: the pet collar is on from day one - skip the collaring
  ; ceremony and count the player as collared straight away.
  if currentStage < 30
    log("Mothra's Petplay: already collared, setting stage 32")
    setStageTrack(32)
  endIf

  ; Check if player should be denied beds in home
  if currentStage == 32 && daysAsAPet >= daysUntilBedDeny && \
      daysInCurrentStage >= 7.5
    log("Setting stage 40 to deny beds")
    setStageTrack(40)
  endIf

  if currentStage == 41 && daysInCurrentStage >= 1.5
    log("Setting stage to 50 to start taxing gold")
    setStageTrack(50)
  endIf

  ; Comment out for now, this is also checked directly in the ticker script daily
  ; Check for orgasm anniversary
  ; if mm.getStage() >= 500
  ;  mm.calculateAnniversary()
  ; endIf
endFunction

; Set quest stage to the specified one and updates the current stage
; start time to current time
function setStageTrack(int newStage)
  setStage(newStage)
  currentStageStartedAt = Utility.getCurrentGameTime()
  stageBreakTime = 0.0
endFunction

; -------------------------------------------
;      Collaring scene
; -------------------------------------------

Package property collarSceneEndPackage auto

function collarPlayerKneel()
  log("Collaring player")
  startScene()

  lib.toggleControls(false)
  Game.setPlayerAiDriven(true)
  Game.forceThirdPerson()

  Utility.wait(0.3)

  Debug.sendAnimationEvent(player, "ZazAPC018")

  Utility.wait (3.5)
  
  lib.equipPetCollar()
  setStageTrack(31)
  ; This doesn't seem to work for some reason, maybe not with unique NPCs?
  ; setSpouseTitle()

  lib.toggleControls(true)
  ActorUtil.addPackageOverride(spouse, collarSceneEndPackage, 95)
  spouse.EvaluatePackage()
endFunction

function collarSceneEnd()
  Debug.sendAnimationEvent(player, "IdleForceDefaultState")
  Game.setPlayerAIDriven(false)
  setStageTrack(32)
  ActorUtil.removePackageOverride(spouse, collarSceneEndPackage)
  
  endScene()
endFunction

function setSpouseTitle()
  bool fSpouse = lib.sl.getGender(spouse) == 1
  if fSpouse
    mistressTitleAlias.ForceRefTo(spouse)
  else
    masterTitleAlias.ForceRefTo(spouse)
  endIf
endFunction

; -------------------------------------------
;      Gold tax
; -------------------------------------------

function startTax()
  float goldAmount = player.GetItemCount(gold) as float

  ; Remove 60% of players gold
  ; This corresponds to the default setting
  goldAmount = (goldAmount * 0.6) + 0.5

  player.RemoveItem(gold, Math.floor(goldAmount), false, goldContainer)

  setStageTrack(51)
endFunction

bool function hasAmountGold(int amount)
  return amount <= goldContainer.GetItemCount(gold)
endFunction

function spendGold(int amount, ObjectReference target = none)
  if amount > goldContainer.GetItemCount(gold)
    return
  endIf
  goldContainer.RemoveItem(gold, amount, true, target)
  pp_spouseGoldSpent.SetValueInt(pp_spouseGoldSpent.GetValueInt() + amount)
endFunction

; -------------------------------------------
;      Break time
; -------------------------------------------

function startBreak()
  breakStartedAt = Utility.getCurrentGameTime()
endFunction

float function endBreak()
  float now = Utility.GetCurrentGameTime()
  float breakTime = now - breakStartedAt

  totalBreakTime += breakTime
  stageBreakTime += breakTime

  return breakTime
endFunction

; -------------------------------------------
;      UTILS
; -------------------------------------------

string logPrefix = "[mp] "

function log(string msg)
  lib.log(logPrefix + msg)
endFunction
function warn(string msg)
  lib.warn(logPrefix + msg)
endFunction
function info(string msg)
  lib.info(logPrefix + msg)
endFunction
function error(string msg)
  lib.error(logPrefix + msg)
endFunction


function startScene()
  lib.em.setEventRunning(true)
endFunction

function endScene()
  lib.em.setEventRunning(false)
endFunction
