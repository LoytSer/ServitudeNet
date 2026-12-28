Scriptname pp_lib extends Quest

Actor property player auto
SexLabFramework property sl auto hidden
slaFrameworkScr property sla auto

Faction property DLC1SeranaFaction      auto
Faction property currentFollowerFaction auto
Package property followerSandBoxPackage auto

; Sets allowed genders for spouse partners to be used in conditions
; 0 = male, 1 = female, 2 = either
GlobalVariable property spousePartnerGender auto

int property version = 0 auto hidden

Armor property beltClosedInventory auto
Armor property beltClosedScript auto

Armor property beltOpenInventory auto
Armor property beltOpenScript auto

Armor property cuffsLegInventory auto
Armor property cuffsLegScript auto

Armor property cuffsArmInventory auto
Armor property cuffsArmScript auto

Armor property collarInventory auto
Armor property collarScript auto

Armor property plugTeaserVagInventory auto
Armor property plugTeaserVagScript auto

Armor property plugHelperVagInventory auto
Armor property plugHelperVagScript auto

Armor property armbinderInventory auto
Armor property armbinderScript auto

Armor property elbowbinderInventory auto
Armor property elbowbinderScript auto

Armor property ropeArmbinderInventory auto
Armor property ropeArmbinderScript auto

Armor property sceneBlindfold auto

Keyword property pp_petItemKW auto

Sound property gaspMild     auto 
Sound property gaspMed      auto
Sound property gaspHard     auto
Sound property gaspRecover  auto

zadLibs property zad auto
zadxLibs property zadx auto

Keyword property pp_petTeaserPlugKW auto
Keyword property pp_petHelperPlugKW auto


; For checking if a location is a town or city
Location  property WhiterunLoc    auto
Location  property RiftenLoc      auto
Location  property SolitudeLoc    auto
Location  property WindhelmLoc    auto
Location  property MarkarthLoc    auto

Location  property DawnstarLoc    auto
Location  property FalkreathLoc   auto
Location  property MorthalLoc     auto

Keyword   property LocTypeCity    auto
Keyword   property LocTypeTown    auto


; Handles stuff related to the marriage. start scenes, chastity periods
pp_marriageMain property marriage auto
; Config script
pp_config property config auto
; monitors player and triggers events based on time, location etc
pp_eventManager property em auto
; Simple events that don't have their own quest
quest property internalEvents auto
; utility for handling time skipping in events
pp_timeManager property tm auto
; utility for handling restraints on player
pp_restraintManager property rm auto
; utility to find locations to position player and/or NPCs during scenes
pp_locationHelper property loc auto
; Utility for managing bondage furniture
pp_furnitureHelper property furn auto
; Utility for handling NPC preferences/fetishes
pp_libPreferences property prefs auto
; Player leash utility, to retain some control at least
pp_libLeash property libLeash auto
; Has marriageMain started
bool property marriageStarted auto hidden
; Quest for finding followers for sandboxing
Quest property sandboxFinder auto
ReferenceAlias[] property followersToSandbox auto

; Use this list to cache already found valid beds in player houses
string property BEDS = "BEDS" autoreadonly hidden

; --- DEBUG ---
GlobalVariable property pp_debug auto
bool property isDebug hidden
  bool function get()
    return pp_debug.getValueInt() > 0
  endFunction
endProperty
bool property isDev hidden
  bool function get()
    return pp_debug.getValueInt() > 100
  endFunction
endProperty

GlobalVariable property pp_logLevel auto

int property logLevel hidden
  int function get()
    return pp_logLevel.getValueInt()
  endFunction

  function set(int val)
    pp_logLevel.setValueInt(PapyrusUtil.ClampInt(val, 0, 3))
  endFunction
endProperty
; --- END DEBUG ---

GlobalVariable property pp_allowCheating auto
bool property allowCheating hidden
  bool function get()
    return pp_allowCheating.getValueInt() > 0
  endFunction
endProperty

Event OnInit()
  sl = SexLabUtil.getApi()
  marriageStarted = false
  checkMarriage()
  doubleBeds = sslConfig.doubleBedsList
  bedsList = sslConfig.bedsList
EndEvent

function startRestraints()
  if !rm.isRunning()
    rm.start()
    ;rm.startMonitor()
  endIf
endFunction

int function getVersion()
  return 60
endFunction

string function getVersionStr()
  return "2.2.2"
endFunction

function update()
  checkMarriage()

  if !doubleBeds
    doubleBeds = sslConfig.doubleBedsList
  endIf
  if !bedsList
    bedsList = sslConfig.bedsList
  endIf

  ; This wasn't cleared properly in 1.1.0 and 1.1.1, make sure it's cleared for old users as well
  Package floorTiedPackage = Game.GetFormFromFile(0x1831F, "MothrasPetplay.esp") as Package
  if floorTiedPackage
    clearPackage(player, floorTiedPackage)
  endIf

  if version > 0
    ; skip update scripts on game start

    ; Updating from older than 1.4.0, first version with "other location" events,
    ; adjust the default trigger chance for them.
    if version < 17
      em.otherLocationChance = 15
    endIf

    ; 1.4.0 equipped the wrong belt (closed) during stopping at an inn
    ; fix that
    if version < 18 && playerBeltType() == 0
      log("Detected closed belt, switching to open")
      unequipPetBelt()
      player.RemoveItem(beltClosedInventory, 10, true)
      equipCurrentPetBelt()
    endIf

    ; 1.4.1 and before didn't reregister gametimeupdates for restraintmanager
    ; when player asked for extending, effectively making cuffs permanent.
    ; 1.4.4 and before didn't reregister after getting out of the cuffs.
    ; Making cuffs a one time thing.
    if version < 21 && config.allowCuffs && rm.isRunning()
      log("Cuffs are allowed, force update tick")
      rm.UnregisterForUpdateGameTime()
      rm.RegisterForSingleUpdateGameTime(1.0)
    endIf

    ; Update to 1.5.0
    if version < 22 && marriage.isRunning()
      ; Change some config defaults, only if they still are at the previous defaults
      if em.pollChance == 13
        em.pollChance = 15
      endIf
      if em.pollInterval == 1.1
        em.pollInterval = 0.7
      endIf
      ; This adds tracking of the original initation date for the player
      ; Estimate it based on number of releases for old saves.
      marriage.petStartTime = Utility.getCurrentGameTime() - (marriage.timesReleased as float * 5.7)
      ; Adds the progression quest, for collar and hopefully more in the future
      if marriage.getStage() >= 200
        marriage.mp.start()
      endIf
      unequipPetCollar()

      ; Setup spouse sexuality from SL
      if sl.isStraight(marriage.spouse)
        config.spouseSexuality = 0
      elseIf sl.isGay(marriage.spouse)
        config.spouseSexuality = 1
      elseIf sl.isBisexual(marriage.spouse)
        config.spouseSexuality = 2
      endIf

      ; Starts the dialogue quest
      marriage.helloDialogue.start()
      ; Starts the background ticker
      marriage.ticker.start()
      marriage.ticker.startTicker()

      ; Restart the base events quest to properly fill the aliases
      internalEvents.stop()
      internalEvents.start()
    endIf

    ; Update to 1.5.1
    if version < 30
      if !rm.isRunning()
        rm.unregisterForUpdateGameTime()
      endIf

      if !marriage.IsRunning()
        marriage.ticker.UnregisterForUpdate()
      endIf

    endIf

    ; Update to 1.6.0
    if version < 33
      ObjectReference goldContainer = Game.GetFormFromFile(0x0003B82A, "MothrasPetplay.esp") as ObjectReference
      log("Updating to 1.6.0, found goldContainer " + goldContainer)
      marriage.mp.goldContainer = goldContainer

      if marriage.isRunning()
        marriage.ticker.lastTimeHome = Utility.getCurrentGameTime()
      endIf
    endIf

    ; Update to 2.0.0
    if version < 46
      Quest mpq = marriage.mp as Quest
      (mpq as pp_mpBedDeny).resetBeds()
    endIf

    ; Update to 2.0.1
    if version < 47
      clearPackage(marriage.spouse, Game.getFormFromFile(0x0007904C, "MothrasPetplay.esp") as Package)
    endIf

    ; Update to 2.0.3
    if version < 48
      pp_marriageReleaseEnd releaseEnd = Game.GetFormFromFile(0x0000EB85, "MothrasPetplay.esp") as pp_marriageReleaseEnd
      if (releaseEnd.isRunning())
        releaseEnd.checkLockupStatus()
      endIf
    endIf

    ; Update to 2.1.1
    if version < 50
      prefs.reinitalizeAllActors()
      ; PETPLAY-AI (0.26.0): как в выпущенном pp_lib.pex - там второй аргумент
      ; передаётся явно (false); в исходнике из пакета 5.16.2 он опущен
      prefs.initActor(marriage.spouse, false)
    endIf 

    ; Update to 2.2.0
    if version < 54
      ;marriage.currentUninterruptedPeriodStart = marriage.currentPeriodStart
      marriage.updateCopyPeriodStart()
    endIf
    
    ; Update to 2.2.1
    if version < 58
      storeMinGreetDistance()
      storeSandboxCylinderTop()
    endIf

    if !marriage.isRunning()
      em.UnregisterForUpdateGameTime()
    endIf

    prefs.setup()

  endIf

  ; Start or restart the event manager to make sure everything is working correctly
  if marriage.isRunning() && marriage.getStage() > 100
    log("Restarting event manager")
    em.stop()
    internalEvents.stop()
    Utility.wait(0.5)
    internalEvents.start()
    em.start()
    Utility.wait(1.0)
    em.registerEvents()
    em.startEventPoll()
    log("Event manager restarted")

    startRestraints()
  endIf

  log("PetProject updated to version " + getVersion())
  Debug.notification("Mothra's Petplay " + getVersionStr() + " installed.")
endFunction

function onLoad()
  if version != getVersion()
    update()
    version = getVersion()
  endIf
  config.updateModelsIfNeeded()
endFunction

function checkMarriage()
  unregisterForUpdateGameTime()
  if !marriageStarted
    ; Tries to start the main marriage quest.
    ; Spouse is a required Alias in that, matching the LoverInterest alias from RelationshipMarriageFIN
    ; If that is not set, this one fails to start.
    ; PETPLAY: MARAS spouses (and the one chosen in the Spouse MCM) can fill it too.
    pc_SpouseMCM spouseMCM = Game.GetFormFromFile(0x199B44, "MothrasPetplay.esp") as pc_SpouseMCM
    if spouseMCM
      spouseMCM.SyncMaras()
    endIf
    marriage.start()
    Utility.wait(2.0)
    if !marriage.isRunning()
      RegisterForSingleUpdateGameTime(24.0)
    else
      if !marriage.spouse
        ; WTH is going on
        error("MarriageMain started, without spouse!")
        marriage.Stop()

        ; Someone reported marriagemain running, but spouse alias being empty
        ; No idea how that would happen. Just retry.
        RegisterForSingleUpdateGameTime(6.0)
      else
        marriageStarted = true
        prefs.setup()
        storeMinGreetDistance()
        storeSandboxCylinderTop()
      endIf
    endIf
  endIf
endFunction

event OnUpdateGameTime()
  checkMarriage()
EndEvent

function stripActor(Actor akActor, bool animate = false)
  log("Stripping actor " + akActor.getActorBase().getName())
  sl.stripActor(akActor, doAnimate = animate)
endFunction

function startSpouseSex(string playerPos, string tag, Actor spouse, string hook = "", string extraTags = "")
  string tags = ""
  string supressed = SexLabUtil.stringIfElse(Utility.randomInt(0, 99) < 50, "aggressive,", "" ) + "zap,zaz,guro,"
  bool requireAll = true
  bool allowBed = true

  if tag == "vaginal"
    tags = "vaginal"
    supressed = supressed + "oral,anal,boobjob,footjob,handjob"
  elseIf tag == "anal"
    tags = "anal"
    supressed = supressed + "oral,vaginal,boobjob,footjob,handjob"
  elseIf tag == "oral"
    tags = "oral"
    supressed = supressed + "anal,vaginal,boobjob,footjob,handjob"
  elseIf tag == "misc"
    tags = "boobjob,footjob,handjob,cuddling"
    supressed = supressed + "anal,vaginal,oral"
    requireAll = false
  elseIf tag == "random"
    ; For clarity
    tags = ""
    supressed = supressed
  elseIf tag == "cuddle"
    tags = "kissing,loving,leito"
    supressed = "vaginal,oral,anal,boobjob,footjob,handjob"
    allowBed = false
  endIf

  tags = tags + "," + extraTags

  Actor top = player
  Actor bottom = spouse

  if playerPos == ""
    playerPos = "bottom"
    if Utility.randomInt(0, 99) < 50
      playerPos = "top"
    endIf
  endIf

  if playerPos == "bottom"
    top = spouse
    bottom = player
  endIf
  Actor[] positions = new Actor[2]
  positions[0] = bottom
  positions[1] = top

  sslBaseAnimation[] anims = sl.getAnimationsByTags(2, tags, supressed, requireAll)
  sl.startSex(positions, anims, allowBed = allowBed, hook = hook)
endFunction

function startPetSex(string type = "any", Actor spouse, string hook = "")
  string tags = ""
  ;string supressed = SexLabUtil.stringIfElse(Utility.randomInt(0, 99) < 30, "aggressive,", "" ) + "zap,zaz,subsub,guro"

  Actor[] positions = new Actor[2]
  positions[0] = player
  positions[1] = spouse

  if type == "oral"
    tags = "oral"
    ;supressed = supressed + "anal,vaginal,boobjob,footjob,handjob"
    if marriage.getRelationshipType() == 1
      tags += ",lesbian"
      positions[0] = spouse
      positions[1] = player
    else
      ;supressed += ",lesbian"
    endIf
  elseif type == "anal"
    tags = "anal"
    ;supressed = supressed + "oral,vaginal,boobjob,footjob,handjob"
  else ; type == any
    tags = ""
    ;supressed = supressed + "vaginal"
  endIf

  ;sslBaseAnimation[] anims = sl.getAnimationsByTags(2, tags, supressed)
  ;sl.startSex(positions, anims, allowBed = true, hook = hook)

  zad.startValidDDAnimation(positions, forceaggressive = false, includetag = tags, allowBed = true, hook = hook)
endFunction

function startPetNPCSex(string type = "any", Actor partner, string hook = "", bool noAggressive = false)
  string tags = ""
  ;string supressed = SexLabUtil.stringIfElse(Utility.randomInt(0, 99) < 50 || noAggressive, "aggressive,", "" ) + "zap,zaz,subsub,guro,69,animObject"

  Actor[] positions = new Actor[2]
  positions[0] = player
  positions[1] = partner

  int partnerGender = sl.getGender(partner)

  if partnerGender == 1 && type == "handjob"
    type = "oral"
  endIf

  if type == "oral"
    tags = "oral"
    ;/
    tags = "oral,blowjob"
    ;supressed = supressed + "anal,vaginal,boobjob,footjob,foreplay"
    if partnerGender == 1
      tags += ",lesbian"
      positions[0] = partner
      positions[1] = player
    else
      supressed += ",lesbian"
    endIf
    /;
  elseIf type == "handjob"
    tags = "handjob"
    ;supressed = supressed + "oral,vaginal,boobjob,footjob,foreplay"
  elseIf type == "boobjob"
    tags = "boobjob"
    ;supressed = supressed + "oral,vaginal,handjob,footjob,oral,foreplay"
  elseIf type == "anal"
    tags = "anal"
    ;supressed = supressed + "oral,vaginal,boobjob,footjob,handjob,foreplay"
  else ; type == any
    tags = ""
    ;supressed = supressed + "vaginal"
  endIf

  log("Starting SL animation through DD")
  zad.startValidDDAnimation(positions, false, tags, suppresstag = "", victim = none, allowBed = true, hook = hook, nofallbacks = false)
  ;/
  sslBaseAnimation[] anims = sl.getAnimationsByTags(2, tags, supressed, false)
  log("Got " + anims.length + " animations")
  sl.startSex(positions, anims, allowBed = true, hook = hook)
  /;
endFunction

function startSpouseNPCSex(string type = "any", Actor partner, string hook = "", bool noAggressive = false)
  string tags = ""
  string supressed = SexLabUtil.stringIfElse(Utility.randomInt(0, 99) < 50 || noAggressive, "aggressive,", "" ) + "zap,zaz,subsub,guro,69,animObject,foreplay"

  Actor[] positions = new Actor[2]
  positions[0] = marriage.spouse
  positions[1] = partner

  int partnerGender = sl.getGender(partner)
  int spouseGender = sl.getGender(marriage.spouse)

  if (spouseGender == 0)
    positions[0] = partner
    positions[1] = marriage.spouse
  endIf

  if partnerGender == 1 && spouseGender == 1 && type == "handjob"
    type = "oral"
  endIf

  if type == "oral"
    tags = "oral,blowjob"
    ;supressed = supressed + "anal,vaginal,boobjob,footjob,foreplay"
    if partnerGender == 1 && spouseGender == 1
      tags += ",lesbian"
    else
      supressed += ",lesbian"
    endIf
  elseIf type == "handjob"
    tags = "handjob"
    ;supressed = supressed + "oral,vaginal,boobjob,footjob,foreplay"
  elseIf type == "boobjob"
    tags = "boobjob"
    ;supressed = supressed + "oral,vaginal,handjob,footjob,oral,foreplay"
  elseIf type == "anal"
    tags = "anal"
    ;supressed = supressed + "oral,vaginal,boobjob,footjob,handjob,foreplay"
  else ; type == any
    tags = ""
    supressed = supressed + "vaginal"
  endIf

  sslBaseAnimation[] anims = sl.getAnimationsByTags(2, tags, supressed, false)
  log("Got " + anims.length + " animations")
  sl.startSex(positions, anims, allowBed = true, hook = hook)
endFunction

string function getSlSupressedTagsForNPCs(bool allowAggressive = true)
  string supressed = SexLabUtil.stringIfElse(Utility.randomInt(0, 99) < 33 || allowAggressive, "", "aggressive," ) + "zap,zaz,subsub,guro,69,animObject,foreplay"
  return supressed
endFunction

function startSoloSex(Actor a, string hook = "")
  Actor[] positions = new Actor[1]
  positions[0] = a

  sl.startSex(positions, new sslBaseAnimation[1], none, none, true, hook)
endFunction

function info(string msg)
  log(msg, 1)
endFunction
function warn(string msg)
  log(msg, 2)
endFunction
function error(string msg)
  log(msg, 3)
endFunction

function log(string msg, int lvl = 0, bool toConsole = true)
  if lvl < logLevel
    return
  endIf
  string prefix = "[PP] -- "
  string level = "[DEBUG] "
  if lvl == 1
    level = "[INFO ] "
  elseIf lvl == 2
    level = "[WARN ] "
  elseIf lvl == 3
    level = "[ERROR] "
  endIf
  string final = prefix + level + msg
  Debug.trace(final)
  if toConsole && pp_debug.GetValueInt() > 1
    MiscUtil.PrintConsole(final)
  endIf
endFunction

; Starts a kissing/hugging SL animation between two actors
; returns false if the scene failed to start
bool function startKissScene(Actor a, Actor b, string hook = "")
  bool isBFemale = sl.getGender(b) == 1

  ; Make sure 0 index has a female actor
  
  Actor[] positions = new Actor[2]
  positions[0] = a
  positions[1] = b
  
  if isBFemale || b == player
    positions[0] = b
    positions[1] = a
  endIf

  string tags = "kissing,leito"
  string supressed = "vaginal,oral,anal,boobjob,footjob,handjob"

  sslBaseAnimation[] anims = sl.getAnimationsByTags(2, tags, supressed)

  ; Do this manually to avoid stripping the actors
  sslThreadModel t = sl.newThread()
  if !t
    log("Failed to start sl thread!", 3)
    ; try again
    return sl.startSex(positions, anims, none, allowBed = false, hook = hook) >= 0
  elseIf !t.addActors(positions, none)
    log("Failed to add actors to sl thread!", 3)
    ; try again
    return sl.startSex(positions, anims, none, allowBed = false, hook = hook) >= 0
  endIf

  bool[] stripArr = new bool[33]
  t.setAnimations(anims)
  t.setStrip(a, stripArr)
  t.setStrip(b, stripArr)
  t.centerOnObject(none)
  t.disableBedUse(true)
  t.setHook(hook)
  return t.startThread() != none
endFunction

; type 0: closed
; type 1: open
; PETPLAY: the belt is optional (Spouse MCM > Pet Life, "Chastity belt", off by default).
; The pet collar always goes on; the belt only when it's switched on.
function equipPetBelt(int type = 1, bool skipEvents = false)
  equipPetCollar()
  if !beltOn()
    return
  endIf
  if petBeltWorn() >= 0
    return ; already wearing it
  endIf
  Armor bInv = beltClosedInventory
  if type == 1
    bInv = beltOpenInventory
  endIf
  zad.lockDevice(player, bInv)
endFunction

bool function beltOn()
  pc_DealsQuest d = Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
  return d && d.ChastityBelt
endFunction

; Mothra's Petplay: the pet plug is optional (Spouse MCM > Pet Life, off by default)
bool function petPlugOn()
  pc_DealsQuest d = Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
  return d && d.PetPlug
endFunction

; 0: Teaser
; 1: Helper
function equipPetPlug(int type = 0, bool skipEvents = false)
  if !petPlugOn()
    unequipPetPlugs(true)
    return
  endIf
  removeGenericPlugs()
  if type == 0
    ;zad.equipDevice(player, plugTeaserVagInventory, plugTeaserVagScript, zad.zad_DeviousPlugVaginal, skipEvents)
    zad.lockDevice(player, plugTeaserVagInventory)
  elseif type == 1
    ;zad.equipDevice(player, plugHelperVagInventory, plugHelperVagScript, zad.zad_DeviousPlugVaginal, skipEvents)
    zad.lockDevice(player, plugHelperVagInventory)
  else
    log("Unknown type given to equipPetPlug! " + type, 3)
  endIf
endFunction

; Dunno if closed will be used, just have this use open for now
function equipCurrentPetBelt(bool skipEvents = false)
  equipPetBelt(1, skipEvents)
endFunction

; Equips the plug that the player should currently have
; based on other events
function equipCurrentPetPlug(bool skipEvents = false)
  if !petPlugOn()
    unequipPetPlugs(true)
    return
  endIf
  removeGenericPlugs()
  if marriage.currentPlug == "teaser"
    equipPetPlug(0, skipEvents)
  elseif marriage.currentPlug == "helper"
    equipPetPlug(1, skipEvents)
  else
    error("Unknown type given to equipCurrentPetPlug! " + marriage.currentPlug)
  endIf
endFunction

function validatePlugs()
  if !petPlugOn()
    unequipPetPlugs(true)          ; switched off: take off a pet plug still worn
    return
  endIf
  if (!marriage.releaseIsRunning && em.currentEvent < 0.0) ; nothing is going on
    if(!player.isEquipped(plugTeaserVagScript) && !player.isEquipped(plugHelperVagScript)) ; yet a plug is missingz
    ;  if (!player.wornHasKeyword(pp_petHelperPlugKW) && !player.wornHasKeyword(pp_petTeaserPlugKW))
      warn("Worn plug is missing, re-equipping.")
      zad.RemoveQuestDevice(player, plugTeaserVagInventory, plugTeaserVagScript, zad.zad_DeviousPlugVaginal, pp_petItemKW, true)
      zad.RemoveQuestDevice(player, plugHelperVagInventory, plugHelperVagScript, zad.zad_DeviousPlugVaginal, pp_petItemKW, true)
      equipCurrentPetPlug(true)
    endIf
  endIf
endFunction

function equipPetCollar()
  ; PETPLAY-AI (0.26.0, 0.28.1): ошейник - дело ServitudeNet (категория Devices его
  ; панели): выбранный там надевает и держит сам ServitudeNet (SN_Collar), при
  ; "No collar" ошейника нет вовсе. Ошейник Petplay отсюда не надевается никогда,
  ; и ничей чужой им не подменяется. Ниже - как было у Petplay
  return
  if player.isEquipped(collarScript)
    return ; already wearing the pet collar
  endIf
  if player.wornHasKeyword(zad.zad_DeviousCollar)
    ;zad.ManipulateGenericDeviceByKeyword(player, zad.zad_DeviousCollar, false)
    zad.swapDevices(player, collarInventory, zad.zad_DeviousCollar, false, false)
  else
    ;zad.equipDevice(player, collarInventory, collarScript, zad.zad_DeviousCollar)
    zad.lockDevice(player, collarInventory)
  endIf
endFunction

; PETPLAY: arm cuffs first, then legs - but wait for each lock to finish. Locking both back to
; back let Devious Devices drop the arm cuffs (only the leg cuffs ended up on). Any piece still
; missing afterwards gets one more try.
function equipPetCuffs()
  lockPetCuff(true)
  lockPetCuff(false)
  Utility.wait(1.0)
  if !player.isEquipped(cuffsArmScript)
    log("Arm cuffs didn't lock - trying again", 1)
    lockPetCuff(true)
  endIf
  if !player.isEquipped(cuffsLegScript)
    log("Leg cuffs didn't lock - trying again", 1)
    lockPetCuff(false)
  endIf
endFunction

function lockPetCuff(bool arms)
  Armor inv = cuffsLegInventory
  Armor rendered = cuffsLegScript
  Keyword kw = zad.zad_DeviousLegCuffs
  if arms
    inv = cuffsArmInventory
    rendered = cuffsArmScript
    kw = zad.zad_DeviousArmCuffs
  endIf
  if player.isEquipped(rendered)
    return
  endIf
  if player.wornHasKeyword(kw)
    return                     ; other cuffs there (a deal) - never swap them out
  endIf
  zad.lockDevice(player, inv)
  int n = 0
  while n < 30 && !player.isEquipped(rendered)
    Utility.wait(0.1)
    n += 1
  endWhile
endFunction

; PETPLAY: 0 none, 1 arms only, 2 legs only, 3 both
int function petCuffsWorn()
  int w = 0
  if player.isEquipped(cuffsArmScript)
    w += 1
  endIf
  if player.isEquipped(cuffsLegScript)
    w += 2
  endIf
  return w
endFunction

; PETPLAY: Pet Life 'Pet cuffs' option (off by default)
bool function cuffsOn()
  pc_DealsQuest d = Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
  return d && d.PetCuffs
endFunction

function unequipPetCollar()
  zad.RemoveQuestDevice(player, collarInventory, collarScript, zad.zad_DeviousCollar, pp_petItemKW, true)
  Utility.wait(1.5)
  player.removeItem(collarInventory, 99, true)
endFunction

function unequipPetCuffs()
  zad.RemoveQuestDevice(player, cuffsLegInventory, cuffsLegScript, zad.zad_DeviousLegCuffs, pp_petItemKW, true)
  zad.RemoveQuestDevice(player, cuffsArmInventory, cuffsArmScript, zad.zad_DeviousArmCuffs, pp_petItemKW, true)
  player.removeItem(cuffsLegInventory, 1, true)
  player.removeItem(cuffsArmInventory, 1, true)
endFunction

function unequipAllCommonItems()
  unequipPetCuffs()
  unequipPetBelt()
  unequipPetPlugs()
  unequipPetCollar()
endFunction

function equipPetArmbinder()
  if player.wornHasKeyword(zad.zad_DeviousArmbinder) || player.wornHasKeyword(zad.zad_DeviousHeavyBondage)
    ;zad.ManipulateGenericDeviceByKeyword(player, zad.zad_DeviousArmbinder, false)
    ;zad.ManipulateGenericDeviceByKeyword(player, zad.zad_DeviousHeavyBondage, false)
    zad.swapDevices(player, armbinderInventory, zad.zad_DeviousArmbinder, false, false)
  else
    zad.lockDevice(player, armbinderInventory)
  endIf
  ;zad.equipDevice(player, armbinderInventory, armbinderScript, zad.zad_DeviousHeavyBondage)
endFunction

function unequipPetArmbinder()
  zad.RemoveQuestDevice(player, armbinderInventory, armbinderScript, zad.zad_DeviousHeavyBondage, pp_petItemKW)
  player.removeItem(armbinderInventory, 99, true)
endFunction


function unequipPetPlugs(bool skipEvents = false)
  log("Unequipping pet plugs")
  if player.isEquipped(plugTeaserVagScript)
    zad.RemoveQuestDevice(player, plugTeaserVagInventory, plugTeaserVagScript, zad.zad_DeviousPlugVaginal, pp_petItemKW, true)
  elseIf player.isEquipped(plugHelperVagScript)
    zad.RemoveQuestDevice(player, plugHelperVagInventory, plugHelperVagScript, zad.zad_DeviousPlugVaginal, pp_petItemKW, true)
  endIf
endFunction

; In case some mod is installed that likes to equip stuff past the belt
function removeGenericPlugs()
  if player.wornHasKeyword(zad.zad_DeviousPlugVaginal) && !(player.WornHasKeyword(pp_petTeaserPlugKW) || player.WornHasKeyword(pp_petHelperPlugKW))
    ;zad.ManipulateGenericDeviceByKeyword(player, zad.zad_DeviousPlugVaginal, false)
    zad.UnlockDeviceByKeyword(player, zad.zad_DeviousPlugVaginal, false)
  endIf
  if player.wornHasKeyword(zad.zad_DeviousPlugAnal)
    ;zad.ManipulateGenericDeviceByKeyword(player, zad.zad_DeviousPlugAnal, false)
    zad.UnlockDeviceByKeyword(player, zad.zad_DeviousPlugAnal, false)
  endIf
  if player.wornHasKeyword(zad.zad_DeviousPiercingsVaginal)
    ;zad.ManipulateGenericDeviceByKeyword(player, zad.zad_DeviousPiercingsVaginal, false)
    zad.UnlockDeviceByKeyword(player, zad.zad_DeviousPiercingsVaginal, false)
  endIf
endFunction

function destroyItems()
  player.removeItem(plugTeaserVagInventory, 1, true)
  player.removeItem(beltClosedInventory, 1, true)
  player.removeItem(beltOpenInventory, 1, true)
endFunction


; PETPLAY: events that slip the belt off (inn, helping hand...) take the belt off when it's
; worn (Chastity belt on); the collar always stays on. Releases take the collar off with
; releaseCollar().
function unequipPetBelt(bool skipEvents = false)
  if petBeltWorn() < 0
    log("unequipPetBelt: no belt worn - collar stays on")
    return
  endIf
  removePetBeltNow()
endFunction

; takes Pet Project's belt off (whatever the setting)
function removePetBeltNow()
  log("Unequipping pet belt")
  Armor bInv = beltClosedInventory
  Armor bScript = beltClosedScript
  if petBeltWorn() == 1
    bInv = beltOpenInventory
    bScript = beltOpenScript
  endIf
  zad.RemoveQuestDevice(player, bInv, bScript, zad.zad_DeviousBelt, pp_petItemKW)
endFunction

; the real belt: -1 none, 0 closed, 1 open (playerBeltType() means the collar in Petplay)
int function petBeltWorn()
  if player.isEquipped(beltClosedScript)
    return 0
  elseIf player.isEquipped(beltOpenScript)
    return 1
  endIf
  return -1
endFunction

; Release: the collar comes off until the release ends (equipPetBelt puts it back).
function releaseCollar()
  log("Release - removing pet collar")
  unequipPetCollar()
endFunction

; -1: none
;  0: closed
;  1: open
; PETPLAY: 1 = wearing the pet collar ("locked"), -1 = not.
int function playerBeltType()
  if player.isEquipped(collarScript)
    return 1
  endIf
  return -1
endFunction


function clearPackage(Actor akActor, Package akPackage, bool wait = true)
  ActorUtil.RemovePackageOverride(akActor, akPackage)
  ActorUtil.RemoveAllPackageOverride(akPackage)
  ;ActorUtil.ClearPackageOverride(akActor)
  ;if wait
  ;  Utility.wait(1.0)
  ;endIf
  akActor.evaluatePackage()
endFunction

; ---------------------------------
; Bed helpers
; ---------------------------------

; Use sexlabs bed list and hope it is there
sslSystemConfig property sslConfig auto
Formlist property doubleBeds Auto hidden
FormList property bedsList auto hidden
Static property xMarker auto

ObjectReference function findBed(float radius = 5000.0)
  if radius < 10.0
    return none
  endIf

  ObjectReference candidate = getCachedBed(radius)
  if candidate
    return candidate
  endIf

  log("No valid bed found in cache, searching...")

  ; 40 = kFurniture
  ObjectReference[] candidates = MiscUtil.ScanCellObjects(40, player, radius)
  int i = candidates.length
  Form bedBase
  while i > 0
    i -= 1
    bedBase = candidates[i].getBaseObject()
    if doubleBeds.find(bedBase) >= 0 && isBedUsable(candidates[i])
      log("Found bed " + candidates[i])
      StorageUtil.formListAdd(self, BEDS, candidates[i])
      return candidates[i]
    endIf
  endWhile

  log("No bed found")

  return none
endFunction

bool function isBedUsable(ObjectReference bedRef)
  ; Returns true if:
  ; - bed is not NONE
  ; - bed is enabled
  ; - bed is not in use
  ; - bed model is loaded
  ;   OR bed is in the same interior cell as the player
  return bedRef && bedRef.isEnabled() && (bedRef.is3DLoaded() || (bedRef.getParentCell() == player.getParentCell() && player.getParentCell().isInterior()) ) && !bedRef.isFurnitureInUse(true)
endFunction

ObjectReference function getCachedBed(float maxDist = 1000.0)
  ;lib.log("Checking bed cache...")
  int i = StorageUtil.formListCount(self, BEDS)
  ;lib.log(i + " beds cached.")
  ObjectReference bed
  while i > 0
    i -= 1
    bed = StorageUtil.formListGet(self, BEDS, i) as ObjectReference
    if !bed
      ; Remove a none reference from the list
      StorageUtil.formListRemoveAt(self, BEDS, i)
      ; Shouldn't need to change the index here, as we're going backwards in the list anyway,
      ; and removing an element should only move the indices on the end of the list, after the removed index.
    elseif isBedUsable(bed) && player.getDistance(bed) < maxDist
      ;lib.log("Found " + bed + " in cache.")
      return bed
    endIf
  endWhile
  ;lib.log("No valid bed found in cache.")
  return none
endFunction

ObjectReference function getCachedBedInCell(Cell targetCell)
  { Checks if we have a cached bed in a cell that's not necessarily loaded currently }
  int i = StorageUtil.formListCount(self, BEDS)
  ObjectReference bed
  while i > 0
    i -= 1
    bed = StorageUtil.formListGet(self, BEDS, i) as ObjectReference
    if !bed
      StorageUtil.formListRemoveAt(self, BEDS, i)
    elseif bed.IsEnabled() && bed.GetParentCell() == targetCell
      return bed
    endIf
  endWhile
  return none
endFunction

ObjectReference function getCachedBedInLocation(Location targetLocation)
  { Checks if we have a cached bed in a location that's not necessarily loaded currently }
  int i = StorageUtil.formListCount(self, BEDS)
  ObjectReference bed
  while i > 0
    i -= 1
    bed = StorageUtil.formListGet(self, BEDS, i) as ObjectReference
    if !bed
      StorageUtil.formListRemoveAt(self, BEDS, i)
    elseif bed.IsEnabled() && bed.getCurrentLocation() == targetLocation
      return bed
    endIf
  endWhile
  return none
endFunction

; offsetAngle = offset from front of the ref, also rotates the marker to point to the middle of the ref
; markerRotation = rotate the marker around its own axis, so it doesn't point to the ref
ObjectReference function findSpotNearRef(ObjectReference ref, float distance = 256.0, float offsetAngle = 0.0, float markerRotation = 0.0)
  ; Finds a spot in front of the ref, facing it. Returns a correctly angled xmarker on the spot.
  float realAngle  
  float refAngle = ref.GetAngleZ()
  if ( refAngle < 90 )
    realAngle = 90 - refAngle
  else
    realAngle = 450 - refAngle
  endif

  realAngle += offsetAngle

  ObjectReference tester = ref.placeAtMe(xMarker, 1, abForcePersist = true)
  float newX = distance * Math.cos(realAngle)
  float newY = distance * Math.sin(realAngle)
  tester.moveTo(ref, newX, newY, 0.0)
  tester.setAngle(tester.getAngleX(), tester.getAngleY(), refAngle - 180 - offsetAngle + markerRotation)
  ;lib.player.moveTo(tester)
  return tester
endFunction

; ---------------------------------
; Common helpers
; ---------------------------------

function unequipWeapons()
  player.unequipItemSlot(39)
  form left = player.GetEquippedObject(0)
  form right = player.GetEquippedObject(1)
  log("Left hand " + left + ", right hand " + right)
  if left
    player.UnequipItem(left, 2)
  endIf
  if right
    player.UnequipItemEx(right, 1)
  endIf
  
  Utility.wait(0.5)

  left = player.GetEquippedObject(0)
  right = player.GetEquippedObject(1)
  if left
    player.UnequipItemEx(left, 2)
  endIf
  if right
    player.UnequipItemEx(right, 1)
  endIf
endFunction

function toggleControls(bool enable)
  if enable
    Game.enablePlayerControls()
    Game.setInCharGen(false, false, false)
  else
    Game.disablePlayerControls(abMovement = true, abFighting = true, abCamSwitch = false, abLooking = false, abSneaking = true, abMenu = true, abActivate = true, abJournalTabs = true)
    Game.setInCharGen(false, true, false)
  endIf
endFunction

; Checks config for the user selected fast forward method,
; returns false if a wait was already in progress
bool function waitGameTime(float hours, string callback, Message jumpMsg = none)
  return tm.waitGameTime(hours, callback, jumpMsg)
endFunction

ObjectReference function findDoor()
  {Finds the furthes away door from the player, within 5000 units}
  ; 29 = kDoor
  ObjectReference[] oList = MiscUtil.ScanCellObjects(29, player, 5000.0)
  ObjectReference foundDoor = none
  float maxDist = 0.0
  int i = oList.length
  ;log("Found " + i + " doors.")
  while i > 0
    i -= 1
    if player.getDistance(oList[i]) > maxDist
      foundDoor = oList[i]
      maxDist = player.getDistance(oList[i])
    endIf
  endWhile
  return foundDoor
endFunction

Actor[] function findFollowers(bool ignoreSpouse = true)
{If player has multiple followers, find all of them in the current cell, optionally, include spouse (if follower) as well. DO NOT USE - BROKEN}
  Actor[] followers = MiscUtil.ScanCellNPCsByFaction(currentFollowerFaction, player, 0.0) ; FIXME: Not working until papyrusutil is updated

  if !marriage.spouse || followers.find(marriage.spouse) < 0 || !ignoreSpouse
    return followers
  endIf

  int n = followers.length

  log("Found " + n + " followers.")

  Actor[] fFollowers
  if n == 1 ; only the spouse is follower, return none, none.length == 0
    return none
  elseIf n == 2
    fFollowers = new Actor[1]
  elseIf n == 3
    fFollowers = new Actor[2]
  elseIf n == 4
    fFollowers = new Actor[3]
  elseIf n == 5
    fFollowers = new Actor[4]
  elseIf n == 6
    fFollowers = new Actor[5]
  elseIf n == 7
    fFollowers = new Actor[6]
  elseIf n == 8
    fFollowers = new Actor[7]
  elseIf n == 9
    fFollowers = new Actor[8]
  elseIf n == 10
    fFollowers = new Actor[9]
  else ;If n == 11
    fFollowers = new Actor[10]
  endIf
  ; Yay for papyrus!
  ; Utility script has dynamic arrays from SKSE, but only for FORM, and casting arrays is not possible.
  ; And since ScanCellNPCsByFaction returns Actor[], we'de need to manually convert that to form[] to return that straight from this function.
  ; Opted for this horrible else if instead.
  ; Let's assume no one has more than 10 followers

  int i = followers.length
  int j = 0
  while i > 0 && j < 10
    i -= 1
    log("Follower " + followers[i])
    if followers[i] != marriage.spouse
      fFollowers[j] = followers[i]
      j += 1
    endIf
  endWhile

  return fFollowers
endFunction

bool function isActorSexuallyCompatibleWithSpouse(Actor target)
  Actor spouse = marriage.spouse
  if !spouse || !target
    return false
  endif

  ; bool isStraight = sl.isStraight(spouse)
  ; bool isGay      = sl.isGay(spouse)
  ; bool isBisexual = sl.isBisexual(spouse)
  bool isStraight = config.spouseSexuality == 0
  bool isGay      = config.spouseSexuality == 1
  bool isBisexual = config.spouseSexuality == 2

  if isBisexual
    return true
  endIf

  bool femaleSpouse = sl.getGender(spouse) == 1
  bool femaleTarget = sl.getGender(target) == 1

  return (femaleSpouse && ((isGay && femaleTarget) || (isStraight && !femaleTarget))) \
      || (!femaleSpouse && ((isGay && !femaleTarget) || (isStraight && femaleTarget)))

endFunction

function checkAllowedPartnerGender()
  Actor spouse = marriage.spouse
  if !spouse
    return
  endIf

  bool isStraight = config.spouseSexuality == 0
  bool isGay      = config.spouseSexuality == 1

  ; 0 = male, 1 = female
  int spouseGender = sl.getGender(spouse)

  if isStraight
    spousePartnerGender.setValueInt((spouseGender + 1) % 2)
  elseIf isGay
    spousePartnerGender.setValueInt(spouseGender)
  else ; bi
    spousePartnerGender.setValueInt(2)
  endIf

endFunction


function sandBoxFollowers(Actor spouse)
  sandboxFinder.start()
  int i = followersToSandbox.Length
  Actor c
  while i > 0
    i -= 1
    c = followersToSandbox[i].GetActorReference()
    if c
      log("Sandboxing " + c.getActorBase().getName())
      ActorUtil.addPackageOverride(c, followerSandBoxPackage, 99)
    endIf
  endWhile

  sandboxFinder.stop()
  ;/
  Actor[] npcList = MiscUtil.ScanCellNPCs(player, 0.0)
  int i = npcList.length
  Actor c
  while i > 0
    i -= 1
    c = npcList[i]
    if c && (c.isInFaction(currentFollowerFaction) || c.isInFaction(DLC1SeranaFaction)) && c != spouse
      log("Sandboxing " + c.getActorBase().getName())
      ActorUtil.addPackageOverride(c, followerSandBoxPackage, 95)
    endIf
  endWhile
  /;
endFunction

function clearFollowerSandbox()
  ActorUtil.RemoveAllPackageOverride(followerSandBoxPackage)
endFunction

function applyFollowerPackage(Actor spouse, Package pkg)
  Actor[] npcList = MiscUtil.ScanCellNPCs(player, 0.0)
  int i = npcList.length
  Actor c
  while i > 0
    i -= 1
    c = npcList[i]
    if c && (c.isInFaction(currentFollowerFaction) || c.isInFaction(DLC1SeranaFaction)) && c != spouse
      ActorUtil.addPackageOverride(c, pkg, 95)
    endIf
  endWhile
endFunction

function clearFollowerPackage(Package pkg)
  ActorUtil.RemoveAllPackageOverride(pkg)
endFunction


bool function isLocationTownOrCity(Location l)
  if l == none
    return false
  endIf
  
  return !l.IsSameLocation(WhiterunLoc, LocTypeCity) && \
    !l.IsSameLocation(RiftenLoc, LocTypeCity) && \
    !l.IsSameLocation(SolitudeLoc, LocTypeCity) && \
    !l.IsSameLocation(WindhelmLoc, LocTypeCity) && \
    !l.IsSameLocation(MarkarthLoc, LocTypeCity) && \
    !l.IsSameLocation(DawnstarLoc, LocTypeTown) && \
    !l.IsSameLocation(FalkreathLoc, LocTypeTown) && \
    !l.IsSameLocation(MorthalLoc, LocTypeTown)
endFunction

; -------------------------------------------
; Leash
; -------------------------------------------

function leashPlayerToSpouse()
  libLeash.startLeash(marriage.spouse)
endFunction

function leashPlayerToRef(ObjectReference targetRef)
  libLeash.startLeash(targetRef)
endFunction

function endLeash()
  libLeash.endLeash()
endFunction

; -------------------------------------------
; Animation stuff
; -------------------------------------------

Package property zbfFallBackDollPackage auto

; Returns a doll stand idle from Display model, if installed,
; otherwise a pole shackled idle from ZAP
Package function getDollStandPackage()
  string packageList = "pp_dollpackages"
  StorageUtil.formListAdd(self, packageList, zbfFallBackDollPackage, false)

  if Game.getModByName("dcc-dm2.esp") != 255
    ; This is only applicable for LE, but keep it here
    Form p
    p = Game.GetFormFromFile(0x9509, "dcc-dm2.esp") ; Metal, legs together
    StorageUtil.formListAdd(self, packageList, p, false)
    p = Game.GetFormFromFile(0xE0AD, "dcc-dm2.esp") ; wood, legs apart, off ground
    StorageUtil.formListAdd(self, packageList, p, false)
    p = Game.GetFormFromFile(0xDB44, "dcc-dm2.esp") ; wood, legs together, off ground
    StorageUtil.formListAdd(self, packageList, p, false)
    ;if Utility.randomInt(1,2) == 2
      ;return Game.GetFormFromFile(0x9509, "dcc-dm2.esp") as Package ; Metal, legs together
      ;return Game.GetFormFromFile(0xE0AD, "dcc-dm2.esp") as Package ; wood, legs apart, off ground
      ;return Game.GetFormFromFile(0x9A73, "dcc-dm2.esp") as Package ; Wood base, metal pole, legs together
      ;return Game.GetFormFromFile(0x84DE, "dcc-dm2.esp") as Package ; wood, legs together
      ;return Game.GetFormFromFile(0xDB44, "dcc-dm2.esp") as Package ; wood, legs together, off ground
    ;else
      ;return Game.GetFormFromFile(0x9A75, "dcc-dm2.esp") as Package ; Metal, legs together
    ;endIf
  endIf

  if Game.getModByName("dse-display-model.esp") != 255 ; Display Model 3 for SE
    Form p = Game.GetFormFromFile(0x1D93, "dse-display-model.esp")
    ; Add this multiple times so it is more likely than the basic zbf one
    StorageUtil.formListAdd(self, packageList, p, true)
    StorageUtil.formListAdd(self, packageList, p, true)
    StorageUtil.formListAdd(self, packageList, p, true)
  endIf

  int len = StorageUtil.formListCount(self, packageList)
  int i = Utility.randomInt(0, len - 1)

  Package dollPackage = StorageUtil.formListGet(self, packageList, i) as Package

  StorageUtil.formListClear(self, packageList)

  if dollPackage
    return dollPackage
  endIf
  return zbfFallBackDollPackage
endFunction

string function getDollStandAnimation()
  string animList = "pp_dollanims"
  ;StorageUtil.stringListAdd(self, animList, "ZazAPCAO013")
  StorageUtil.stringListAdd(self, animList, "ZazTightPostPoleBondage0_Loop") ; ZazTightPoleBondage00_Loop - zbfPoleBondage furn
  
  if Game.getModByName("dcc-dm2.esp") != 255
    ; This is only applicable for LE, but keep it here
    StorageUtil.stringListAdd(self, animList, "dcc-dm-dollstand-a2") ; IdleDollStandA2
    StorageUtil.stringListAdd(self, animList, "dcc-dm-dollstand-d1") ; IdleDollStandD1
    StorageUtil.stringListAdd(self, animList, "dcc-dm-dollstand-c1") ; IdleDollStandC1

  endIf

  if Game.getModByName("dse-display-model.esp") != 255 ; Display Model 3 for SE
    StorageUtil.stringListAdd(self, animList, "dse-dm-dollstand01-a1") ; dse_dm_IdleDollstand01A1
  endIf

  int len = StorageUtil.stringListCount(self, animList)
  int i = Utility.randomInt(0, len - 1)

  String dollAnim = StorageUtil.stringListGet(self, animList, i)

  StorageUtil.stringListClear(self, animList)

  return SexLabUtil.stringIfElse(dollAnim != "", dollAnim, "ZazAPCAO013")
endFunction


function lockActorToRef(Actor a, ObjectReference ref)
  a.setVehicle(ref)
  if a != player
    a.setDontMove(true)
    a.setRestrained(true)
  endIf
endFunction

function unlockActor(Actor a)
  a.setVehicle(none)
  if a != player
    a.setDontMove(false)
    a.setRestrained(false)
  endIf
endFunction

; Collar choke for the player
; severity - what happens
;  0 - view darkens a bit, notification, quiet gasp
;  1 - view darkens, notification, animation grasping the collar, gasps
;  2 - view darkens more, notification, animation grasping the collar, ends on the ground catching breath, gasps
;  3 - same as 2, but player blacks out
; NOT USED
function collarChoke(int severity = 0)

  severity = PapyrusUtil.ClampInt(severity, 0, 3)

  if severity > 0
    Game.ForceThirdPerson()
  endIf

  Sound gaspSound
  String chokeMessage = ""
  if severity == 0
    chokeMessage = "Your collar suddenly tightens, restricting your breathing."
    gaspSound = gaspMild
  elseIf severity == 1
    chokeMessage = "Your collar quickly tightens, greatly hampering your breathing."
    gaspSound = gaspMed
  elseIf severity == 2
    chokeMessage = "Your collar feels like it collapses on itself, almost preventing you from breathing."
    gaspSound = gaspHard
  elseIf severity == 3
    chokeMessage = "Your collar squeezes your throat mercilessly, blocking your breathing."
    gaspSound = gaspHard
  endIf

  int soundId = gaspSound.play(player)
  Sound.setInstanceVolume(soundId, 1)
  Debug.Notification(chokeMessage)

  if severity > 0
    Debug.sendAnimationEvent(player, "ft_struggle_gag_1")
  endIf
  
  if severity == 1
    Utility.wait(2.5)
  elseIf severity >= 2
    Utility.wait(8.6)
    int rsId = gaspRecover.play(player)
    Sound.setInstanceVolume(rsId, 0.8)
  endIf
  
  Debug.sendAnimationEvent(player, "IdleForceDefaultState")
  

  if severity >= 2
    ; 5s duration
    zad.CatchBreath(player)
  endIf

  ; TODO: severity 3, black out

endFunction

; ------------------------------------------- ;
; Spouse lover handling                       ;
; ------------------------------------------- ;
Faction property pp_spouseLoverFaction auto

function resetSpouseLover(Actor lover)
  lover.RemoveFromFaction(pp_spouseLoverFaction)
  StorageUtil.formListRemove(self, "pp.spouse.lovers", lover, true)
endFunction

function modSpouseLoverStatus(Actor lover, int amount)
  if (lover == none)
    return
  endIf
  StorageUtil.formListAdd(self, "pp.spouse.lovers", lover, false)
  lover.AddToFaction(pp_spouseLoverFaction)
  lover.modFactionRank(pp_spouseLoverFaction, amount)
endFunction

function clearSpouseLovers()
  int i = StorageUtil.formListCount(self, "pp.spouse.lovers")
  while i > 0
    i -= 1
    Actor lover = StorageUtil.formListGet(self, "pp.spouse.lovers", i) as Actor
    lover.removeFromFaction(pp_spouseLoverFaction)
  endWhile
  StorageUtil.formListClear(self, "pp.spouse.lovers")
endFunction

function printSpouseLovers()
  string str = "Spouse lovers:\n"
  int i = StorageUtil.formListCount(self, "pp.spouse.lovers")
  while i > 0
    i -= 1
    Actor lover = StorageUtil.formListGet(self, "pp.spouse.lovers", i) as Actor
    str += "\t" + lover.getActorBase().getName() + " - " + lover.GetFactionRank(pp_spouseLoverFaction) + "\n"
  endWhile
  log(str)
endFunction

int function getSpouseLoverCount()
  return StorageUtil.formListCount(self, "pp.spouse.lovers")
endFunction

; ---------------------------------------------------------------------- ;
; For disabling NiOverride offset / heels effect during bound animations ;
; ---------------------------------------------------------------------- ;
Int Property NIOVERRIDE_VERSION = 6 AutoReadOnly
Int Property NIOVERRIDE_SCRIPT_VERSION = 6 AutoReadOnly
String Property NINODE_ROOT = "NPC" AutoReadOnly
String Property PP_KEY = "PetProject" AutoReadOnly

bool function hasNiOverride()
  ; PETPLAY: RaceMenu SE/AE registers its SKSE plugin as "skee"; "NiOverride" was the LE name.
  return (SKSE.getPluginVersion("skee") >= 1 || SKSE.getPluginVersion("NiOverride") >= NIOVERRIDE_VERSION) && NiOverride.getScriptVersion() >= NIOVERRIDE_SCRIPT_VERSION
endFunction

function disableHeels(Actor target)
  if hasNiOverride()
    int isFemale = target.getLeveledActorBase().getSex()
    if NiOverride.hasNodeTransformPosition(target, false, isFemale, NINODE_ROOT, "internal")
      ; Get the current offset and set a opposite one on the actor
      float[] pos = NiOverride.getNodeTransformPosition(target, false, isFemale, NINODE_ROOT, "internal")
      pos[0] = -pos[0]
      pos[1] = -pos[1]
      pos[2] = -pos[2]
      NiOverride.AddNodeTransformPosition(target, false, isFemale, NINODE_ROOT, PP_KEY, pos)
      NiOverride.UpdateNodeTransform(target, false, isFemale, NINODE_ROOT)
    endIf
  endIf
endFunction

function enableHeels(Actor target)
  if hasNiOverride()
    int isFemale = target.getLeveledActorBase().getSex()
    if NiOverride.hasNodeTransformPosition(target, false, isFemale, NINODE_ROOT, PP_KEY)
      ; Remove our transform
      NiOverride.removeNodeTransformPosition(target, false, isFemale, NINODE_ROOT, PP_KEY)
      NiOverride.updateNodeTransform(target, false, isFemale, NINODE_ROOT)
    endIf
  endIf
endFunction

; ---------------------------------------
;   Deviously Cursed Loot
; ---------------------------------------
; Block the "Hello, I'm restrained, help plsx" dialogue for spouse.
; This happens when they are in JobMerchantFaction for example.
; There's also no nice way of doing this, but the dialogue checks
; if the actor is in a list of children. We can use that to block the dialogue.
; Shouldn't have too much side effects, looks like the list isn't used elsewhere beyond this dialogue.

function initDCURDialogueBlock()
  if Game.GetModByName("Deviously Cursed Loot.esp") != 255
    FormList dcur_childrenlist = Game.GetFormFromFile(0x00098142, "Deviously Cursed Loot.esp") as FormList
    dcur_childrenlist.addForm(marriage.spouse.GetActorBase())
  endIf
endFunction

function clearDCURDialogueBlock()
  if Game.GetModByName("Deviously Cursed Loot.esp") != 255
    FormList dcur_childrenlist = Game.GetFormFromFile(0x00098142, "Deviously Cursed Loot.esp") as FormList
    dcur_childrenlist.removeAddedForm(marriage.spouse.GetActorBase())
  endIf
endFunction

; Try to block follower comments during scene forcegreets, as that might be interfering a bit
GlobalVariable property dcur_devicecomments_followerallowed auto hidden
float dcur_storedDeviceCommentValue = 0.0

function stopDCURFollowerComments()
  if Game.GetModByName("Deviously Cursed Loot.esp") != 255
    if dcur_devicecomments_followerallowed == none
      dcur_devicecomments_followerallowed = Game.GetFormFromFile(0x00057E29, "Deviously Cursed Loot.esp") as GlobalVariable
    endIf
    dcur_storedDeviceCommentValue = dcur_devicecomments_followerallowed.getValue()
    dcur_devicecomments_followerallowed.setValueInt(0)
  endIf
endFunction

function resumeDCURFollowerComments()
  if Game.GetModByName("Deviously Cursed Loot.esp") != 255
    dcur_devicecomments_followerallowed.setValue(dcur_storedDeviceCommentValue)
  endIf
endFunction

; ---------------------------------------
;   Blush when aroused integration
; ---------------------------------------

function blushActor(Actor target, float opacity = 1.0, int fullTime = 4, float fadeTime = 3.0)
  int handle = 0
  if target != player
    handle = ModEvent.create("BWA_ForceBlushOn")
  else
    handle = ModEvent.create("BWA_ForceBlushOnPlr")
  endIf

  if handle
    if target != player
      ModEvent.pushForm(handle, target as Form)
    endIf

    ModEvent.pushFloat(handle, opacity)
    ModEvent.pushInt(handle, fullTime)
    ModEvent.pushFloat(handle, fadeTime)
    ModEvent.pushBool(handle, false)

    ModEvent.send(handle)
  endIf
endFunction

; ---------------------------------------
;   Needs integrations
; --------------------------------------- 

function playerSleepStart(float hoursToSleep)
  int handle = ModEvent.create("js-sleepStart")
  if (handle)
    float daysToSleep = hoursToSleep / 24.0
    float desiredEndTime = Utility.GetCurrentGameTime() + daysToSleep

    ModEvent.pushFloat(handle, desiredEndTime)

    ModEvent.send(handle)
  endIf

  ; Add other mods here if requested
endFunction

function playerSleepStop(bool interrupted = false)
  int handle = ModEvent.create("js-sleepStop")
  if (handle)
    ModEvent.pushBool(handle, interrupted)

    ModEvent.send(handle)
  endIf
endFunction

; ---------------------------------------
;   Utils
; --------------------------------------- 

string function toFixed(float val, int decimals = 2)
  int totalLen = decimals + 1
  if (val < 0)
    totalLen += 1
  endIf

  float absVal = Math.abs(val)

  if absVal < 10
    totalLen += 1
  elseIf absVal < 100
    totalLen += 2
  elseIf absVal < 1000
    totalLen += 3
  elseIf absVal < 10000
    totalLen += 4
  elseIf absVal < 100000
    totalLen += 5
  else
    totalLen += 6
  endIf

  return StringUtil.subString(val, 0, totalLen)
endFunction

float originalMinGreetDistance = 150.0
float originalSandboxCylinderTop = 150.0

function storeMinGreetDistance()
  originalMinGreetDistance = Game.GetGameSettingFloat("fAIMinGreetingDistance")
endFunction

function disableNpcGreetings()
  ;originalMinGreetDistance = Game.GetGameSettingFloat("fAIMinGreetingDistance")
  log("Disabling NPC greets, original dist is " + originalMinGreetDistance)
  Game.SetGameSettingFloat("fAIMinGreetingDistance", 0.0)
endFunction

function restoreNpcGreetings()
  Game.SetGameSettingFloat("fAIMinGreetingDistance", originalMinGreetDistance)
  log("Restored NPC greets to original setting")
endFunction

function storeSandboxCylinderTop()
  originalSandboxCylinderTop = Game.GetGameSettingFloat("fSandboxCylinderTop")
endFunction

; If someone has a mod for multilevel sandboxing, this can be used to temporarily disable it
function disableMultilevelSandboxing()
  ;originalSandboxCylinderTop = Game.GetGameSettingFloat("fSandboxCylinderTop")
  log("Setting sandbox cylinder top to default, was " + originalSandboxCylinderTop)
  Game.SetGameSettingFloat("fSandboxCylinderTop", 150.0)
endFunction

function restoreMultilevelSandboxing()
  Game.SetGameSettingFloat("fSandboxCylinderTop", originalSandboxCylinderTop)
  log("Restored sandbox cylinder top setting")
endFunction