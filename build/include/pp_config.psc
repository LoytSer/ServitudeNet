Scriptname pp_config extends SKI_ConfigBase  

import JsonUtil

pp_lib property lib auto
pp_eventManager property em auto
Actor property player auto hidden
Armor property petCollar auto
Armor property petBelt auto
Armor property petBeltOpen auto
Armor property petCuffsArms auto
Armor property petCuffsLegs auto
GlobalVariable property timescale auto

GlobalVariable property debug1 auto
GlobalVariable property debug2 auto
GlobalVariable property debug3 auto

bool property debugShown auto hidden

string EVENT_COLOR_SHORT = "#FF4C61"
string EVENT_COLOR_LONG  = "#FFA575"

; Storageutil keys for handling the item style changes
string property COLLAR_NAMES      = "COLLAR_NAMES"      autoreadonly
string property COLLAR_MODELS     = "COLLAR_MODELS"     autoreadonly
string property CUFF_NAMES        = "CUFF_NAMES"        autoreadonly
string property CUFF_MODELS_ARMS  = "CUFF_MODELS_ARMS"  autoreadonly
string property CUFF_MODELS_LEGS  = "CUFF_MODELS_LEGS"  autoreadonly
string property BELT_NAMES        = "BELT_NAMES"        autoreadonly
string property BELT_MODELS       = "BELT_MODELS"       autoreadonly
string property BELT_MODELS_OPEN  = "BELT_MODELS_OPEN"  autoreadonly
string property BELT              = "BELT_"             autoreadonly
string property COLLAR            = "COLLAR_"           autoreadonly
string property CUFFS             = "CUFFS_"            autoreadonly
string property CUFF              = "CUFF_"             autoreadonly
string property TEXTURE           = "TEXTURE_"          autoreadonly

TextureSet property defaultBeltTex    auto
TextureSet property defaultCollarTex  auto
TextureSet property defaultCuffsTex   auto

GlobalVariable property pp_showHiddenSkins auto

GlobalVariable property pp_config_termLengthMult auto
float property termLengthMult hidden
  float function get()
    return pp_config_termLengthMult.getValue()
  endFunction
  function set(float val)
    pp_config_termLengthMult.setValue(val)
  endFunction
endProperty

GlobalVariable property pp_config_termLengthMax auto
float property termLength hidden
  float function get()
    return pp_config_termLengthMax.getValue()
  endFunction
  function set(float val)
    pp_config_termLengthMax.setValue(val)
  endFunction
endProperty

GlobalVariable property pp_config_punishmentLengthMax auto
float property punishmentLength hidden
  float function get()
    return pp_config_punishmentLengthMax.getValue()
  endFunction
  function set(float val)
    pp_config_punishmentLengthMax.setValue(val)
  endFunction
endProperty

; Option IDs
int collarStyleOID
int beltStyleOID
int cuffStyleOID
int rescanOID
int allowCuffsOID
int allowCheatingOID
int maxTermLengthOID
int maxPunishmentLengthOID
int termLengthMultOID
int debugFnOID
int spouseArousalOID
int spouseSexualityOID
int denyBedsOID
int logLevelOID
int cityPetOID
int suspendOID
int recoverOID

; Guides
int readFirstOID
int eventGuideOID

string[] collarOptions
string[] beltOptions
string[] cuffOptions

int selectedCollar = 0
int selectedBelt = 0
int selectedCuffs = 0

string[] logLevels

float defaultTermLength = 31.0
float defaultPunishmentLength = 14.0

; PETPLAY: Pet Project's cuffing event (cuff periods from the restraint manager) is gone. Cuffs are
; either default pet gear (Spouse MCM > Owner > Default Pet Gear) or a 12-hour deal (DD cuffs).
bool property allowCuffs hidden
  bool function get()
    return false
  endFunction
  function set(bool v)
  endFunction
endProperty
bool property allowCuffsSetting hidden
  bool function get()
    return false
  endFunction
endProperty
bool property useSpouseArousal = true auto hidden
bool property denyBeds = true auto hidden

int property spouseSexuality = 0 auto hidden
string property spouseSexualityStr hidden
  string function get()
    if spouseSexuality <= 0
      return "$PP_c_sexualityHetero"
    elseIf spouseSexuality == 1
      if lib.marriage.isRunning() && lib.sl.getGender(lib.marriage.spouse) == 1
        return "$PP_c_sexualityLesbian"
      endIf
      return "$PP_c_sexualityHomo"
    elseIf spouseSexuality >= 2
      return "$PP_c_sexualityBi"
    endIf
  endFunction

  function set(String v)
    if v == "$PP_c_sexualityHetero"
      spouseSexuality = 0
    elseIf v == "$PP_c_sexualityHomo" || v == "$PP_c_sexualityLesbian"
      spouseSexuality = 1
    elseIf v == "$PP_c_sexualityBi"
      spouseSexuality = 2
    endIf
  endFunction
endProperty

GlobalVariable property pp_allowCheating auto
bool property allowCheating hidden
  bool function get()
    return pp_allowCheating.getValueInt() > 0
  endFunction
  function set(bool v)
    if v
      pp_allowCheating.setValueInt(1)
    else
      pp_allowCheating.setValueInt(0)
    endIf
  endFunction
endProperty

GlobalVariable property pp_config_cityPet auto
bool property cityPetEncounter hidden
  bool function get()
    return pp_config_cityPet.getValueInt() == 1
  endFunction
  function set(bool v)
    if v
      pp_config_cityPet.setValueInt(1)
    else
      pp_config_cityPet.setValueInt(0)
    endIf
  endFunction
endProperty


int shortCDOID
int longCDOID
GlobalVariable property pp_shortEventCooldown auto
GlobalVariable property pp_longEventCooldown auto
float property shortEventCD hidden
  float function get()
    return pp_shortEventCooldown.getValue()
  endFunction
  function set(float n)
    pp_shortEventCooldown.setValue(n)
  endFunction
endProperty
float property longEventCD hidden
  float function get()
    return pp_longEventCooldown.getValue()
  endFunction
  function set(float n)
    pp_longEventCooldown.setValue(n)
  endFunction
endProperty

int wakeUpOID
int homeEnterOID
int otherLocationOID
int cityEnterOID
int pollOID
int pollIntervalOID

int waitModeOID
string[] waitModeOptions
int property selectedWaitMode = 0 auto hidden

int waitTimescaleOID
int property waitTimescale = 60 auto hidden

int taxAmountOID
string[] taxAmountOptions
int property selectedTaxAmount = 1 auto hidden
float lastTaxAmountChange = 0.0
bool property canLowerTaxAmount hidden
  bool function get()
    return Utility.GetCurrentGameTime() - lastTaxAmountChange > 7.0
  endFunction
endProperty

int[] eventOIDs
int[] spousePrefOIDs

int spouseArousal = 0

event OnConfigInit()
  player = Game.GetPlayer()
  setDefaults()
  setupPages()
  initOptionLists()
  ; TODO: readJson() ?
endEvent

event onVersionUpdate(int v)
  setupPages()
  
  EVENT_COLOR_SHORT = "#FF4C61"
  EVENT_COLOR_LONG  = "#FFA575"
endEvent

int function getVersion()
  return lib.getVersion()
endFunction

function setDefaults()
  termLength = defaultTermLength
  punishmentLength = defaultPunishmentLength
endFunction

event onConfigOpen()
  readJson()
  eventOIDs = new int[128]
  spousePrefOIDs = Utility.createIntArray(lib.prefs.numPrefs)
  if lib.marriage.IsRunning()
    spouseArousal = em.sla.GetActorArousal(lib.marriage.spouse)
  endIf

  setupPages()                 ; PETPLAY: always - older saves still list the Events page
  debugShown = lib.isDebug
endEvent

function initOptionLists()
  ; Init with just 1 item for now
  collarOptions = utility.createStringArray(1)
  beltOptions = utility.createStringArray(1)
  cuffOptions = utility.createStringArray(1)
  ; Create actual arrays from the storageutil lists in readJson()

  collarOptions[0] = "Steel"
  beltOptions[0] = "Steel"
  cuffOptions[0] = "Steel"

  ; Clear any previous data
  StorageUtil.clearAllObjPrefix(self, BELT)
  StorageUtil.clearAllObjPrefix(self, COLLAR)
  StorageUtil.clearAllObjPrefix(self, CUFFS)
  StorageUtil.clearAllObjPrefix(self, CUFF)
  StorageUtil.clearAllObjPrefix(self, TEXTURE)

  ; Add defaults, also matches the indices with the actual shown options
  StorageUtil.stringListAdd(self, COLLAR_NAMES, "Steel")
  StorageUtil.stringListAdd(self, COLLAR_MODELS, "Devious\\Devices\\cuffsPaddedCollar_1.nif")
  StorageUtil.formListAdd(self, TEXTURE + COLLAR + "Steel", defaultCollarTex)

  StorageUtil.stringListAdd(self, BELT_NAMES, "Steel")
  StorageUtil.stringListAdd(self, BELT_MODELS, "Devious\\Devices\\beltPadded_1.niff")
  StorageUtil.stringListAdd(self, BELT_MODELS_OPEN, "Devious\\Devices\\beltPaddedOpen_1.nif")
  StorageUtil.formListAdd(self, TEXTURE + BELT + "Steel", defaultBeltTex) ; Concatenate the strings to make sure the case matches, yay, papyrus
  StorageUtil.formListAdd(self, TEXTURE + BELT + "Steel", defaultBeltTex)

  StorageUtil.stringListAdd(self, CUFF_NAMES, "Steel")
  StorageUtil.stringListAdd(self, CUFF_MODELS_ARMS, "Devious\\Devices\\cuffsPaddedArms_1.nif")
  StorageUtil.stringListAdd(self, CUFF_MODELS_LEGS, "Devious\\Devices\\cuffsPaddedLegs_1.nif")
  StorageUtil.formListAdd(self, TEXTURE + CUFFS + "Steel", defaultCuffsTex)
endFunction

function setupPages()
  bool showDebug = lib.isDebug && lib.marriage.isRunning() && lib.marriage.getStage() >= 100
  int numPages = SexLabUtil.intIfElse(showDebug, 6, 5)
  pages = Utility.createStringArray(numPages)
  ; PETPLAY: the Events page (weights, triggers, cooldowns) and the device styles moved to
  ; "Mothra's Petplay - Spouse" > Events & Styles
  numPages = SexLabUtil.intIfElse(showDebug, 5, 4)
  pages = Utility.createStringArray(numPages)
  pages[0] = "$PP_c_p_general"
  pages[1] = "$PP_c_p_marriage"
  pages[2] = "$PP_c_p_stats"
  pages[3] = "$PP_c_p_guide"
  if showDebug
    pages[4] = "$PP_c_p_debug"
  endIf

  waitModeOptions = new String[3]
  waitModeOptions[0] = "$PP_c_wait0"
  waitModeOptions[1] = "$PP_c_wait1"
  waitModeOptions[2] = "$PP_c_wait2"

  logLevels = new String[4]
  logLevels[0] = "Debug"
  logLevels[1] = "Info"
  logLevels[2] = "Warn"
  logLevels[3] = "Error"

  generateTaxAmountOptions()
endFunction

function generateTaxAmountOptions()
  taxAmountOptions = new String[3]

  if (selectedTaxAmount > 0 && !canLowerTaxAmount)
    taxAmountOptions[0] = "$PP_c_taxGenerousBlocked"
  else
    taxAmountOptions[0] = "$PP_c_taxGenerous"
  endIf

  if (selectedTaxAmount > 1 && !canLowerTaxAmount)
    taxAmountOptions[1] = "$PP_c_taxStrictBlocked"
  else
    taxAmountOptions[1] = "$PP_c_taxStrict"
  endIf

  taxAmountOptions[2] = "$PP_c_taxHarsh"
endFunction

; Events

event onPageReset(string page)
  bool mainQuestRunning = lib.marriage.isRunning() && lib.marriage.getStage() >= 100
  if (page == "" || page == "$PP_c_p_general")
    setCursorFillMode(TOP_TO_BOTTOM)

    addHeaderOption("$PP_c_stylesHeader")
    ; PETPLAY: styles are chosen by name in the Spouse MCM and re-applied on every load
    collarStyleOID = -1
    beltStyleOID = -1
    cuffStyleOID = -1
    addTextOption("Collar, cuffs and belt styles", "", OPTION_FLAG_DISABLED)
    addTextOption("  moved to Mothra's Petplay - Spouse", "", OPTION_FLAG_DISABLED)
    addTextOption("  > Owner page", "", OPTION_FLAG_DISABLED)
    addHeaderOption("$PP_c_miscHeader")
    cityPetOID = addToggleOption("$PP_c_cityPetEncounter", cityPetEncounter)
    setCursorPosition(1)
    addHeaderOption("$PP_c_devicesHeader")
    int cuffFlags = OPTION_FLAG_NONE
    if lib.rm.isCuffed
      cuffFlags = OPTION_FLAG_DISABLED
    endIf
    allowCuffsOID = addToggleOption("$PP_c_devicesCuffsEvents", allowCuffs, cuffFlags)
    addHeaderOption("$PP_c_maintenanceHeader")
    rescanOID = addTextOption("$PP_c_rescan", "$PP_c_rescanRun")
  elseif (page == "$PP_c_p_marriage")
    setCursorFillMode(TOP_TO_BOTTOM)

    addHeaderOption("$PP_c_spouseHeader")
    spouseSexualityOID = addTextOption("$PP_c_spouseSexuality", spouseSexualityStr)
    allowCheatingOID = addToggleOption("$PP_c_allowAdultery", allowCheating)
    spouseArousalOID = AddToggleOption("$PP_c_spouseArousal", useSpouseArousal)

    if lib.prefs.isActorInitialized(lib.marriage.spouse)
      addHeaderOption("$PP_c_spousePrefHeader")
      int numPrefs = lib.prefs.numPrefs
      int i = 0
      while i < numPrefs
        spousePrefOIDs[i] = addSliderOption(lib.prefs.getPrefenceName(i), lib.prefs.getActorPrefenceWeight(lib.marriage.spouse, i), "{0}")
        i += 1
      endWhile
    endIf

    ; PETPLAY: no chastity terms, so no term length settings
    termLengthMultOID = -1
    maxTermLengthOID = -1
    maxPunishmentLengthOID = -1
    
    SetCursorPosition(1)
    if lib.marriage.IsRunning()
      if lib.marriage.mp.getStage() >= 41
        AddHeaderOption("$PP_c_rulesHeader")
        denyBedsOID = AddToggleOption("$PP_c_denyBed", denyBeds)
      endIf
      
      if lib.marriage.mp.getStage() >= 51
        if !canLowerTaxAmount && selectedTaxAmount == 2
          taxAmountOID = AddMenuOption("$PP_c_goldLimit", taxAmountOptions[selectedTaxAmount], OPTION_FLAG_DISABLED)
        else 
          taxAmountOID = AddMenuOption("$PP_c_goldLimit", taxAmountOptions[selectedTaxAmount])
        endIf
      endIf
    endIf
  elseif (page == "$PP_c_p_events")
    setCursorFillMode(TOP_TO_BOTTOM)
    addHeaderOption("$PP_c_eventWeightHeader")
    
    if !mainQuestRunning
      addTextOption("$PP_c_eventHelp1", "", OPTION_FLAG_DISABLED)
      addTextOption("$PP_c_eventHelp2", "", OPTION_FLAG_DISABLED)
    endIf

    ; Add registered events
    int i = 0
    pp_baseEvent e
    while i < em.eventList.length && em.eventList[i] != none
      e = em.eventList[i]
      if e.adultery && !allowCheating
        eventOIDs[i] = addSliderOption(e.eventName, e.weight, "{0}", OPTION_FLAG_DISABLED)
      else
        string coloredName = "<font color='" + SexlabUtil.stringIfElse(e.shortEvent, EVENT_COLOR_SHORT, EVENT_COLOR_LONG) + "'>" + e.eventName + "</font>"
        eventOIDs[i] = addSliderOption(coloredName, e.weight, "{0}")
      endIf
      i += 1
    endWhile


    setCursorPosition(1)
    addHeaderOption("$PP_c_triggersHeader")
    wakeUpOID = addSliderOption("$PP_c_wakeupChance", em.wakeUpChance, formatTriggerChance(em.wakeUpChance))
    homeEnterOID = addSliderOption("$PP_c_homeChance", em.homeEnterChance, formatTriggerChance(em.homeEnterChance))
    cityEnterOID = addSliderOption("$PP_c_cityChance", em.cityEnterChance, formatTriggerChance(em.cityEnterChance))
    otherLocationOID = addSliderOption("$PP_c_otherLocChance", em.otherLocationChance, formatTriggerChance(em.otherLocationChance))
    pollOID = addSliderOption("$PP_c_pollChance", em.pollChance, formatTriggerChance(em.pollChance))
    pollIntervalOID = addSliderOption("$PP_c_pollInterval", em.pollInterval, "$PP_c_pollIntervalFmt")
    

    addHeaderOption("Cooldowns")
    ;shortCDOID = addSliderOption("<font color='" + EVENT_COLOR_SHORT +"'>" + "$PP_shortEvent" + "</font> " + "$PP_c_eventCooldown", shortEventCD, "$PP_c_cooldownFmt")
    ;longCDOID = addSliderOption("<font color='" + EVENT_COLOR_LONG + "'>" + "$PP_c_longEvent" + "</font> " + "$PP_c_eventCooldown", longEventCD, "$PP_c_cooldownFmt")
    shortCDOID = addSliderOption("$PP_c_cooldownShort{" + EVENT_COLOR_SHORT + "}", shortEventCD, "$PP_c_cooldownFmt")
    longCDOID = addSliderOption("$PP_c_cooldownLong{" + EVENT_COLOR_LONG + "}", longEventCD, "$PP_c_cooldownFmt")

    addHeaderOption("$PP_c_genEventHeader")
    waitModeOID = addMenuOption("$PP_c_waitMode", waitModeOptions[selectedWaitMode])
    waitTimescaleOID = AddSliderOption("$PP_c_timescale", waitTimescale, "{0}")
  elseIf page == ("$PP_c_p_guide")
    setCursorFillMode(TOP_TO_BOTTOM)

    AddHeaderOption("$PP_c_guideFirstHeader")
    readFirstOID = AddTextOption("$PP_c_guideStart", "$PP_c_guideRead")

    AddHeaderOption("$PP_c_guideDetailsHeader")
    eventGuideOID = AddTextOption("$PP_c_guideEvtDetails", "$PP_c_guideRead")

    SetCursorPosition(21)
    AddHeaderOption("Mothra's Petplay - based on PetProject " + lib.getVersionStr())
    AddHeaderOption("By Srende @ www.loverslab.com")
  elseIf page == "$PP_c_p_stats"
    statsPage()
  elseIf page == "$PP_c_p_debug"
    debugPage(mainQuestRunning)
  endIf
endEvent

event onOptionSelect(int option)
  if option == rescanOID
    setTextOptionValue(rescanOID, "$PP_c_working")
    readJson(true)
  elseIf option == allowCuffsOID
    allowCuffs = !allowCuffs
    setToggleOptionValue(allowCuffsOID, allowCuffs)
    ;/
    if lib.rm.isRunning()
      if allowCuffs
        lib.rm.startMonitor()
      else
        lib.rm.stopMonitor()
      endIf
    endIf
    /;
  elseIf option == allowCheatingOID
    allowCheating = !allowCheating
    setToggleOptionValue(allowCheatingOID, allowCheating)
  elseIf option == spouseArousalOID
    useSpouseArousal = !useSpouseArousal
    setToggleOptionValue(spouseArousalOID, useSpouseArousal)
  elseIf option == spouseSexualityOID
    spouseSexuality = (spouseSexuality + 1) % 3
    SetTextOptionValue(spouseSexualityOID, spouseSexualityStr)
  elseIf option == denyBedsOID
    denyBeds = !denyBeds
    SetToggleOptionValue(denyBedsOID, denyBeds)
    if !denyBeds
      lib.marriage.mp.beds.resetBeds()
      lib.marriage.mp.beds.bedGrant = -99
    else
      lib.marriage.mp.beds.bedGrant = 0
    endIf
  elseIf option == cityPetOID
    cityPetEncounter = !cityPetEncounter
    SetToggleOptionValue(cityPetOID, cityPetEncounter)
  elseIf option == debugFnOID
    ;lib.prefs.initActor(lib.marriage.spouse, true)
    ;lib.prefs.reinitalizeAllActors()
    lib.printSpouseLovers()
    lib.clearFollowerSandbox()
  elseIf option == recoverOID
    tryToRestartEvents()
  else
    showGuide(option)
  endIf
endEvent

event onOptionSliderOpen(int option)
  if option == maxTermLengthOID
    setSliderDialogStartValue(termLength)
    setSliderDialogDefaultValue(defaultTermLength)
    setSliderDialogRange(1.0, 365.0)
    setSliderDialogInterval(0.1)
  elseIf option == maxPunishmentLengthOID
    setSliderDialogStartValue(punishmentLength)
    setSliderDialogDefaultValue(defaultPunishmentLength)
    setSliderDialogRange(1.0, 365.0)
    setSliderDialogInterval(0.1)
  elseIf option == termLengthMultOID
    setSliderDialogStartValue(termLengthMult)
    setSliderDialogDefaultValue(1.0)
    setSliderDialogRange(0.65, 2.0)
    setSliderDialogInterval(0.01)
  elseIf option == shortCDOID
    setSliderDialogStartValue(shortEventCD)
    setSliderDialogDefaultValue(6.0)
    setSliderDialogRange(0.5, 72.0)
    setSliderDialogInterval(0.1)
  elseIf option == longCDOID
    setSliderDialogStartValue(longEventCD)
    setSliderDialogDefaultValue(36.0)
    setSliderDialogRange(0.5, 240.0)
    setSliderDialogInterval(0.1)
  elseIf option == waitTimescaleOID
    SetSliderDialogStartValue(waitTimescale)
    SetSliderDialogDefaultValue(60.0)
    SetSliderDialogRange(21.0, 300.0)
    SetSliderDialogInterval(1.0)
  elseIf option == wakeUpOID
    setSliderDialogStartValue(em.wakeUpChance)
    setSliderDialogDefaultValue(25)
    setSliderDialogRange(0, 100)
    setSliderDialogInterval(1.0)
  elseIf option == homeEnterOID
    setSliderDialogStartValue(em.homeEnterChance)
    setSliderDialogDefaultValue(30)
    setSliderDialogRange(0, 100)
    setSliderDialogInterval(1.0)
  elseIf option == cityEnterOID
    setSliderDialogStartValue(em.cityEnterChance)
    setSliderDialogDefaultValue(30)
    setSliderDialogRange(0, 100)
    setSliderDialogInterval(1.0)
  elseIf option == pollOID
    setSliderDialogStartValue(em.pollChance)
    setSliderDialogDefaultValue(15)
    setSliderDialogRange(0, 100)
    setSliderDialogInterval(1.0)
  elseIf option == pollIntervalOID
    setSliderDialogStartValue(em.pollInterval)
    setSliderDialogDefaultValue(0.7)
    setSliderDialogRange(PapyrusUtil.clampFloat(timescale.getValue() / 60.0, 0.05, 0.3), 24)
    setSliderDialogInterval(0.01)
  elseIf option == otherLocationOID
    setSliderDialogStartValue(em.otherLocationChance)
    setSliderDialogDefaultValue(20)
    setSliderDialogRange(0, 100)
    setSliderDialogInterval(1.0)
  else
    int i = 0
    while i < eventOIDs.length && eventOIDs[i] != 0
      if option == eventOIDs[i]
        setSliderDialogStartValue(em.eventList[i].weight)
        setSliderDialogRange(0, 200)
        setSliderDialogInterval(1.0)
        i = 999 ; break
      endIf
      i += 1
    endWhile
    if i != 999 ; didn't find the correct one yet
      i = 0
      while i < spousePrefOIDs.length
        if option == spousePrefOIDs[i]
          setSliderDialogStartValue(lib.prefs.getActorPrefenceWeight(lib.marriage.spouse, i))
          setSliderDialogRange(0, 100)
          setSliderDialogInterval(1.0)
          i = 999 ; break
        endIf
        i += 1
      endWhile
    endIf
  endIf
endEvent

event onOptionSliderAccept(int option, float value)
  ;lib.log("Setting opt to val, " + option + ", " + value)
  if option == maxTermLengthOID
    setSliderOptionValue(option, value, "$PP_c_periodFmt")
    termLength = value
  elseIf option == maxPunishmentLengthOID
    setSliderOptionValue(option, value, "$PP_c_periodFmt")
    punishmentLength = value
  elseIf option == termLengthMultOID
    setSliderOptionValue(option, value, "{2}")
    termLengthMult = value
  elseIf option == shortCDOID
    setSliderOptionValue(option, value, "$PP_c_cooldownFmt")
    shortEventCD = value
  elseIf option == longCDOID
    setSliderOptionValue(option, value, "$PP_c_cooldownFmt")
    longEventCD = value
  elseIf option == wakeUpOID
    em.wakeUpChance = value as int
    setSliderOptionValue(option, value, formatTriggerChance(em.wakeUpChance))
  elseIf option == homeEnterOID
    em.homeEnterChance = value as int
    setSliderOptionValue(option, value, formatTriggerChance(em.homeEnterChance))
  elseIf option == cityEnterOID
    em.cityEnterChance = value as int
    setSliderOptionValue(option, value, formatTriggerChance(em.cityEnterChance))
  elseIf option == otherLocationOID
    em.otherLocationChance = value as int
    setSliderOptionValue(option, value, formatTriggerChance(em.otherLocationChance))
  elseIf option == pollOID
    em.pollChance = value as int
    setSliderOptionValue(option, value, formatTriggerChance(em.pollChance))
  elseIf option == pollIntervalOID
    setSliderOptionValue(option, value, "$PP_c_pollIntervalFmt")
    em.pollInterval = value
  elseIf option == waitTimescaleOID
    waitTimescale = value as int
    SetSliderOptionValue(option, value, "{0}")
  else
    int i = 0
    while i < eventOIDs.length && eventOIDs[i] != 0
      if option == eventOIDs[i]
        setSliderOptionValue(option, value, "{0}")
        em.eventList[i].weight = value as int
        i = 999 ; break
      endIf
      i += 1
    endWhile
    if i != 999 ; didn't find the correct one yet
      i = 0
      while i < spousePrefOIDs.length
        if option == spousePrefOIDs[i]
          lib.prefs.setActorPreferenceWeight(lib.marriage.spouse, i, value as int)
          setSliderOptionValue(option, lib.prefs.getActorPrefenceWeight(lib.marriage.spouse, i), "{0}")
          i = 999 ; break
        endIf
        i += 1
      endWhile
    endIf
  endIf
endEvent

event onOptionHighlight(int option)
  if option == maxTermLengthOID
    setInfoText("$PP_c_infoMaxTerm")
  elseif option == maxPunishmentLengthOID
    setInfoText("$PP_c_infoMaxPunishment")
  elseif option == termLengthMultOID
    setInfoText("$PP_c_infoTermMult")
  elseif option == shortCDOID
    setInfoText("$PP_c_infoShortCD")
  elseif option == longCDOID
    setInfoText("$PP_c_infoLongCD")
  elseif option == wakeUpOID
    setInfoText("$PP_c_infoWakeUp")
  elseif option == homeEnterOID
    setInfoText("$PP_c_infoEnterHome")
  elseif option == cityEnterOID
    setInfoText("$PP_c_infoEnterCity")
  elseIf option == otherLocationOID
    setInfoText("$PP_c_infoEnterOther")
  elseif option == pollOID
    setInfoText("$PP_c_infoChancePoll")
  elseif option == pollIntervalOID
    setInfoText("$PP_c_infoPollInterval")
  elseif option == waitModeOID
    setInfoText("$PP_c_infoWaitMode")
  elseIf option == waitTimescaleOID
    SetInfoText("$PP_c_infoWaitTimescacle")
  elseIf option == allowCuffsOID
    setInfoText("$PP_c_infoCuffs")
  elseIf option == allowCheatingOID
    setInfoText("$PP_c_infoCheating")
  elseIf option == spouseArousalOID
    setInfoText("$PP_c_infoSpouseArousal")
  elseIf option == spouseSexualityOID
    setInfoText("$PP_c_infoSpouseSexuality")
  elseIf option == denyBedsOID
    SetInfoText("$PP_c_infoDenyBeds")
  elseIf option == taxAmountOID
    SetInfoText("$PP_c_infoTax")
  elseIf option == cityPetOID
    SetInfoText("$PP_c_infoCityPet")
  elseIf option == logLevelOID
    SetInfoText("$PP_c_infoLogLevel")
  elseIf option == suspendOID
    if !lib.em.suspended
      SetInfoText("$PP_c_infoSuspend")
    else
      SetInfoText("$PP_c_infoSuspended{" + lib.em.suspender + "}")
    endIf
  elseIf option == recoverOID
    setInfoText("$PP_c_infoRecover")
  else
    int i = 0
    while i < eventOIDs.length && eventOIDs[i] != 0
      if option == eventOIDs[i]
        setInfoText(em.eventList[i].infoText)
        i = 999
        return
      endIf
      i += 1
    endWhile    
    if i != 999 ; didn't find the correct one yet
      i = 0
      while i < spousePrefOIDs.length
        if option == spousePrefOIDs[i]
          setInfoText("$PP_c_infoPrefs{" + lib.prefs.getPrefenceName(i) + "}")
          i = 999 ; break
          return
        endIf
        i += 1
      endWhile
    endIf
    setInfoText("")
  endIf
endEvent

event onConfigClose()
  ; PETPLAY: styles are applied by the Spouse MCM (pc_SpouseMCM.ApplyStyles)
endEvent

; PETPLAY: called on every game load (pp_lib.onLoad). Model paths set with SetModelPath don't
; survive restarting the game, and the old check only compared the belt's texture - so the
; collar and cuffs often came back as plain steel. Now every load re-applies all three.
bool function updateModelsIfNeeded()
  pc_SpouseMCM s = Game.GetFormFromFile(0x00199B44, "MothrasPetplay.esp") as pc_SpouseMCM
  if s
    s.ApplyStyles()
  else
    updateModels(selectedBelt, selectedCollar, selectedCuffs)
  endIf
  return true
endFunction

; ---- PETPLAY: styles by NAME (indexes shift when Lockables files come and go) ----
; kind: 0 collar, 1 belt, 2 cuffs
string[] function StyleNames(int kind)
  readJson()
  if kind == 0
    return collarOptions
  elseIf kind == 1
    return beltOptions
  endIf
  return cuffOptions
endFunction

int function StyleIndexOf(int kind, string nm)
  string[] l = StyleNames(kind)
  int i = l.find(nm)
  if i < 0
    return 0
  endIf
  return i
endFunction

; the style picked in the old MCM (for moving it over once)
string function SelectedStyleName(int kind)
  string[] l = StyleNames(kind)
  int i = selectedCuffs
  if kind == 0
    i = selectedCollar
  elseIf kind == 1
    i = selectedBelt
  endIf
  if i < 0 || i >= l.length
    return "Steel"
  endIf
  return l[i]
endFunction

; re-reads the Lockables files (so the lists match the mods loaded now), then applies
function ApplyStyleNames(string collarName, string beltName, string cuffsName, bool rescan = true)
  if rescan
    readJson(true)
  endIf
  selectedCollar = StyleIndexOf(0, collarName)
  selectedBelt = StyleIndexOf(1, beltName)
  selectedCuffs = StyleIndexOf(2, cuffsName)
  if !rescan || !StylesMatch(selectedBelt, selectedCollar, selectedCuffs)
    updateModels(selectedBelt, selectedCollar, selectedCuffs)
  endIf
endFunction

; true when the devices already carry these models and first textures (then a load needs
; no unequip / re-equip)
bool function StylesMatch(int sBelt, int sCollar, int sCuffs)
  ArmorAddon collarAA = petCollar.getNthArmorAddon(0)
  if collarAA.getModelPath(false, true) != StorageUtil.stringListGet(self, COLLAR_MODELS, sCollar)
    return false
  endIf
  if collarAA.getModelNthTextureSet(0, false, true) != StorageUtil.formListGet(self, TEXTURE + COLLAR + collarOptions[sCollar], 0)
    return false
  endIf
  ArmorAddon cuffsAA = petCuffsArms.getNthArmorAddon(0)
  if cuffsAA.getModelPath(false, true) != StorageUtil.stringListGet(self, CUFF_MODELS_ARMS, sCuffs)
    return false
  endIf
  if cuffsAA.getModelNthTextureSet(0, false, true) != StorageUtil.formListGet(self, TEXTURE + CUFFS + cuffOptions[sCuffs], 0)
    return false
  endIf
  ArmorAddon beltAA = petBeltOpen.getNthArmorAddon(0)
  if beltAA.getModelPath(false, true) != StorageUtil.stringListGet(self, BELT_MODELS_OPEN, sBelt)
    return false
  endIf
  return true
endFunction

function updateModels(int sBelt, int sCollar, int sCuffs)
  if Utility.isInMenuMode()
    Utility.wait(0.5)
  endIf

  ; Collar
  string collarModelPath = StorageUtil.stringListGet(self, COLLAR_MODELS, sCollar)
  ArmorAddon collarAA = petCollar.getNthArmorAddon(0)
   ;lib.log("Setting pet collar model to " + collarModelPath + " for " + collarAA)
  collarAA.setModelPath(collarModelPath, false, true)

  string collarKey = TEXTURE + COLLAR + collarOptions[sCollar]
  int collarTexNum = 0 ;StorageUtil.formListCount(self, collarKey)
  TextureSet collarTex = none
  int collarTexMax = collarAA.GetModelNumTextureSets(false, true)   ; PETPLAY: every alternate texture slot
  if collarTexMax < 2
    collarTexMax = 2
  endIf
  while collarTexNum < collarTexMax
    if StorageUtil.formListGet(self, collarKey, collarTexNum) as TextureSet != none
      collarTex = StorageUtil.formListGet(self, collarKey, collarTexNum) as TextureSet
    endIf

    lib.log("Setting pet collar texture " + collarTexNum + " to " + collarTex)

    collarAA.setModelNthTextureSet(collarTex, collarTexNum, false, true)
    ;lib.log("Collar texture " + collarTexNum + " set to " + collarAA.GetModelNthTextureSet(collarTexNum, false, true) )
    collarTexNum = collarTexNum + 1
  endWhile

  ; Belt
  string beltModelPath = StorageUtil.stringListGet(self, BELT_MODELS, sBelt)
  string beltOpenModelPath = StorageUtil.stringListGet(self, BELT_MODELS_OPEN, sBelt)
  ArmorAddon beltAA = petBelt.getNthArmorAddon(0)
  ArmorAddon openBeltAA = petBeltOpen.getNthArmorAddon(0)
   ;lib.log("Setting pet belt model to " + beltModelPath + " for " + beltAA)
  beltAA.setModelPath(beltModelPath, false, true)
  openBeltAA.setModelPath(beltOpenModelPath, false, true)

  string beltKey = TEXTURE + BELT + beltOptions[sBelt]
  int beltTexNum = StorageUtil.formListCount(self, beltKey)
  while beltTexNum > 0
    beltTexNum = beltTexNum - 1
    TextureSet tex = StorageUtil.formListGet(self, beltKey, beltTexNum) as TextureSet

     ;lib.log("Setting pet belt texture " + beltTexNum + " to " + tex)

    beltAA.setModelNthTextureSet(tex, beltTexNum, false, true)
    openBeltAA.setModelNthTextureSet(tex, beltTexNum, false, true)
    ;lib.log("Belt texture " + beltTexNum + " set to " + beltAA.GetModelNthTextureSet(beltTexNum, false, true) )
  endWhile

  ; Cuffs
  string cuffsArmsModelPath = Storageutil.stringListGet(self, CUFF_MODELS_ARMS, sCuffs)
  string cuffsLegsModelPath = Storageutil.stringListGet(self, CUFF_MODELS_LEGS, sCuffs)

  ;lib.log("Setting arm cuffs: " + cuffsArmsModelPath)
  ;lib.log("Setting leg cuffs: " + cuffsLegsModelPath)

  ArmorAddon cuffsLegsAA =  petCuffsLegs.getNthArmorAddon(0)
  ArmorAddon cuffsArmsAA =  petCuffsArms.getNthArmorAddon(0)

  cuffsLegsAA.setModelPath(cuffsLegsModelPath, false, true)
  cuffsArmsAA.setModelPath(cuffsArmsModelPath, false, true)

  string cuffsKey = TEXTURE + CUFFS + cuffOptions[sCuffs]
  int cuffsTexNum = 0 ;Storageutil.formListCount(self, cuffsKey)
  TextureSet cuffsTex = none
  int cuffsTexMax = cuffsArmsAA.GetModelNumTextureSets(false, true)
  if cuffsLegsAA.GetModelNumTextureSets(false, true) > cuffsTexMax
    cuffsTexMax = cuffsLegsAA.GetModelNumTextureSets(false, true)
  endIf
  if cuffsTexMax < 2
    cuffsTexMax = 2
  endIf
  while cuffsTexNum < cuffsTexMax
    if Storageutil.formListGet(self, cuffsKey, cuffsTexNum) as TextureSet != none
      ; If there is no texture for this index, keep the previous texture
      cuffsTex = Storageutil.formListGet(self, cuffsKey, cuffsTexNum) as TextureSet
      ; some cuffs have 2 textures (leather, ebonit) others, just one (metal)
      ; But since the base AA has 2 in order to accomodate ones with two textures, the second one needs to be changed for the ones with just one as well
    endIf
    ;lib.log("Setting pet cuffs texture " + cuffsTexNum + " to " + cuffsTex)

    cuffsLegsAA.setModelNthTextureSet(cuffsTex, cuffsTexNum, false, true)
    cuffsArmsAA.setModelNthTextureSet(cuffsTex, cuffsTexNum, false, true)

    cuffsTexNum += 1
  endWhile

  ;verifyUpdates()
  forceModelUpdate() ; queueNiNodeUpdate didn't seem to do the trick
  ;player.queueNiNodeUpdate()
endFunction

function forceModelUpdate()
  bool wearingCollar = player.isEquipped(petCollar)
  bool wearingBelt = player.isEquipped(petBelt)
  bool wearingOpenBelt = player.isEquipped(petBeltOpen)
  bool wearingCuffsLegs = player.isEquipped(petCuffsLegs)
  bool wearingCuffsArms = player.isEquipped(petCuffsArms)
  
  
  if wearingBelt || wearingCollar || wearingOpenBelt || wearingCuffsLegs || wearingCuffsArms
    if wearingBelt
      player.unequipItemEx(petBelt, 0, false)
    endIf
    if wearingCollar
      player.unequipItemEx(petCollar, 0, false)
    endIf
    if wearingOpenBelt
      player.unequipItemEx(petBeltOpen, 0, false)
    endIf
    if wearingCuffsLegs
      player.unequipItemEx(petCuffsLegs, 0, false)
    endIf
    if wearingCuffsArms
      player.unequipItemEx(petCuffsArms, 0, false)
    endIf
    Utility.wait(0.2)
    if wearingBelt
      player.equipItemEx(petBelt, 0, true, false)
    endIf
    if wearingCollar
      player.equipItemEx(petCollar, 0, true, false)
    endIf
    if wearingOpenBelt
      player.equipItemEx(petBeltOpen, 0, true, false)
    endIf
    if wearingCuffsLegs
      player.equipItemEx(petCuffsLegs, 0, true, false)
    endIf
    if wearingCuffsArms
      player.equipItemEx(petCuffsArms, 0, true, false)
    endIf
  endIf
endFunction

event onOptionMenuOpen(int option)
  if option == collarStyleOID
    setMenuDialogOptions(collarOptions)
    setMenuDialogStartIndex(selectedCollar)
    setMenuDialogDefaultIndex(0)
  elseIf option == beltStyleOID
    setMenuDialogOptions(beltOptions)
    setMenuDialogStartIndex(selectedBelt)
    setMenuDialogDefaultIndex(0)
  elseIf option == cuffStyleOID
    setMenuDialogOptions(cuffOptions)
    setMenuDialogStartIndex(selectedCuffs)
    setMenuDialogDefaultIndex(0)
  elseIf option == waitModeOID
    setMenuDialogOptions(waitModeOptions)
    setMenuDialogStartIndex(selectedWaitMode)
    setMenuDialogDefaultIndex(0)
  elseIF option == taxAmountOID
    generateTaxAmountOptions()
    setMenuDialogOptions(taxAmountOptions)
    setMenuDialogStartIndex(selectedTaxAmount)
    setMenuDialogDefaultIndex(1)
  elseIf option == logLevelOID
    setMenuDialogOptions(logLevels)
    setMenuDialogStartIndex(lib.logLevel)
    setMenuDialogDefaultIndex(2)
  endIf
endEvent

event onOptionMenuAccept(int option, int index)
  if option == collarStyleOID
    selectedCollar = index
    setMenuOptionValue(option, collarOptions[index])
  elseIf option == beltStyleOID
    selectedBelt = index
    setMenuOptionValue(option, beltOptions[index])
  elseIf option == cuffStyleOID
    selectedCuffs = index
    setMenuOptionValue(option, cuffOptions[index])
  elseIf option == waitModeOID
    selectedWaitMode = index
    setMenuOptionValue(option, waitModeOptions[selectedWaitMode])
  elseIf option == taxAmountOID
    if index < selectedTaxAmount && !canLowerTaxAmount
      ; Check that at least a week has passed since previous change when changing
      ; to a lower setting.
      return
    endIf
    
    selectedTaxAmount = index
    setMenuOptionValue(option, taxAmountOptions[selectedTaxAmount])

    lastTaxAmountChange = Utility.GetCurrentGameTime()
  elseIf option == logLevelOID
    lib.logLevel = index
    SetMenuOptionValue(option, logLevels[lib.logLevel])
  endIf
endEvent

function readJson(bool force = false)
  if StorageUtil.getIntValue(self, "readDone") == 1 && !force
    return
  endIf
  lib.log("Reading files")
  string folder = "../PetProject/Lockables/"
  string[] files = jsonInFolder("../PetProject/Lockables")

  lib.log("Found " + files.Length + " files: " + files)

  initOptionLists()
  int collarIndex = 1
  int beltIndex = 1
  int cuffsIndex = 1

  ;lib.log("Old lists cleared, cuffOptions length: " + cuffOptions.Length)
  
  int i = files.length
  string currentFile = ""
  while i > 0
    i = i - 1
    currentFile = files[i]
    ;lib.log("Current json file is " + currentFile)
    
    int filenameLength = StringUtil.getLength(currentFile)
    string currentModName = StringUtil.substring(currentFile, 0, filenameLength - 5) ; remove .json from the filename to get the actual plugin name

    currentFile = folder + currentFile
    ;lib.log("full path to json: " + currentFile)

    ;lib.log("Testing for " + currentModName, 1)
    if Game.GetModByName(currentModName) != 255
      lib.log("Found " + currentModName, 1)
      int itemCount = pathCount(currentFile, ".items")
       ;lib.log("Found " + itemCount + " items")
      while itemCount > 0
        itemCount = itemCount - 1
        ; Turns out while strings in papyrus aren't case sensitive, the paths used by JsonUtil are,
        ; as they should be to be honest.
        ; And, due to how strings are implemented in Skyrim/Papyrus strings like "name" and "Name" are the exact same
        ; and when concatenating strings, the form that was used first, is used for concatenation
        ; Which means doing stuff like having the common path as a single variable and appending
        ; "name" to it won't work as "Name" was used previously, making the path wrong, and not found
        ; in the json. Another way to explain this can be found in StringUtil.psc

        ; Result of this being that it took me 2 hours to get something read from a json \o/

        ; Addendum for SSE: Looks like some other mod is probaly using "].Name", breaking my original workaround for the same reason. Blegh.
        ; Apparently there are people using PascalCase in JSON. Sick fucks.
        ; Anyway, changed the property to "displayName" to hopefully get around the issue for good.
        string itemName = getPathStringValue(currentFile, ".items[" + itemCount + "].displayName")
        string itemType = getPathStringValue(currentFile, ".items[" + itemCount + "].type")
        string itemModel = getPathStringValue(currentFile, ".items[" + itemCount + "].model")

        bool isHidden = getPathBoolValue(currentFile, ".items[" + itemCount + "].isHidden", false)
        
        if (!isHidden || pp_showHiddenSkins.getValueInt() == 1)
          ; Usually the formIds are represented as hexadecimal 0x000000,
          ; but as json doesn't support that and getFormFromFile needs an int and not a string,
          ; the json holds them as normal decimal values, which works as well.
          ; The downside of this is that anyone making the json files needs to manually convert the IDs to
          ; decimal first.
          string itemTypePrefix = "OTHER_"
          if itemType == "collarItem"
            ;lib.log("Found collar: " + itemName)
            itemTypePrefix = COLLAR
            ;collarOptions[collarIndex] = itemName
            collarIndex = collarIndex + 1
            StorageUtil.stringListAdd(self, COLLAR_NAMES, itemName)
            StorageUtil.stringListAdd(self, COLLAR_MODELS, itemModel)
          elseIf itemType == "beltItem"
            ;lib.log("Found belt: " + itemName)
            itemTypePrefix = BELT
            ;beltOptions[beltIndex] = itemName
            beltIndex = beltIndex + 1
            StorageUtil.stringListAdd(self, BELT_NAMES, itemName)
            StorageUtil.stringListAdd(self, BELT_MODELS, itemModel)

            string itemModelOpen = getPathStringValue(currentFile, ".items[" + itemCount + "].modelOpen")
            StorageUtil.stringListAdd(self, BELT_MODELS_OPEN, itemModelOpen)
          elseIf itemType == "cuffsItem" ; yay for papyrus string handling, cuffs gets changed to Cuffs
            ;lib.log("Found cuffs: " + itemName)
            itemTypePrefix = CUFFS
            cuffsIndex = cuffsIndex + 1
            StorageUtil.stringListAdd(self, CUFF_NAMES, itemName)
            
            string cuffModelArms = getPathStringValue(currentFile, ".items[" + itemCount + "].modelArms")
            string cuffModelLegs = getPathStringValue(currentFile, ".items[" + itemCount + "].modelLegs")
            ;lib.log("Cuff leg model: " + cuffModelLegs)
            ;lib.log("Cuff arm model: " + cuffModelArms)
            StorageUtil.stringListAdd(self, CUFF_MODELS_ARMS, cuffModelArms)
            StorageUtil.stringListAdd(self, CUFF_MODELS_LEGS, cuffModelLegs)
          endIf

          ;lib.log("Found item, name: " + itemName + ", type: " + itemType + ", model: " + itemModel )

          ; Put textures on their own list per item, with the key "TEXTURE_{itemType}_{itemName}"
          int itemTextureCount = pathCount(currentFile, ".items[" + itemCount + "].textures")
          string textureKey = TEXTURE + itemTypePrefix + itemName
          ;lib.log("Found " + itemTextureCount + " textures for " + textureKey)
          int texIndex = 0 ; preserve the actual index, as it corrseponds to the texture index in the model
          while texIndex < itemTextureCount
            int texFormId = getPathIntValue(currentFile, ".items["+itemCount+"].textures["+texIndex+"]")
            TextureSet tex = none
            ;lib.log("Found texture id: " + texFormId)
            if texFormId != 0
              tex = Game.GetFormFromFile(texFormId, currentModName) as TextureSet
            endIf
            ;lib.log("Found texture: " + tex)
            StorageUtil.formListAdd(self, textureKey, tex)

            texIndex = texIndex + 1
          endWhile

        endIf
      endWhile
    else
      lib.log(currentModName + " is not loaded", 1)
    endIf
  endWhile

  beltOptions = StorageUtil.stringListToArray(self, BELT_NAMES)
  collarOptions = StorageUtil.stringListToArray(self, COLLAR_NAMES)
  cuffOptions = Storageutil.stringListToArray(self, CUFF_NAMES)

  ;lib.log("final beltOptions: " + beltOptions)
  ;lib.log("final collarOptions: " + collarOptions)
  ;lib.log("final cuffOptions: " + cuffOptions)

  StorageUtil.setIntValue(self, "readDone", 1)

  if rescanOID != 0
    setTextOptionValue(rescanOID, "$PP_c_done")
  endIf
endFunction

string function formatTriggerChance(int baseChance)
  if !lib.marriage.IsRunning() || !useSpouseArousal
    return "{0}%"
  endIf
  string res = "{0}% ("

  int subStrLen = 6
  float modChance = em.getModifiedChance(baseChance, spouseArousal)
  if modChance < 10.00
    subStrLen = 4
  elseIf modChance < 100.00
    subStrLen = 5
  endIf

  res += StringUtil.Substring("" + modChance, 0, subStrLen) + "%)"

  return res
endFunction

; Debug stuff -------------------------

function verifyUpdates()
  ArmorAddon beltAA = petBelt.getNthArmorAddon(0)
  string beltModelPath = beltAA.getModelPath(false, true)
  int numBeltTextures = beltAA.getModelNumTextureSets(false, true)
   ;lib.log("Belt model is '" + beltModelPath + "', with " + numBeltTextures + " textures.")
   ;lib.log("Belt textures are:")
  while numBeltTextures > 0
    numBeltTextures = numBeltTextures - 1
    Form ct = beltAA.GetModelNthTextureSet(numBeltTextures, false, true)
     ;lib.log(numBeltTextures + ": " + ct)
  endWhile

  ArmorAddon collarAA = petCollar.getNthArmorAddon(0)
  string collarModelPath = collarAA.getModelPath(false, true)
  int numCollarTextures = collarAA.getModelNumTextureSets(false, true)
   ;lib.log("Collar model is '" + collarModelPath + "', with " + numCollarTextures + " textures.")
   ;lib.log("Collar textures are:")
  while numCollarTextures > 0
    numCollarTextures = numCollarTextures - 1
    Form ct = collarAA.GetModelNthTextureSet(numCollarTextures, false, true)
     ;lib.log(numCollarTextures + ": " + ct )
  endWhile
endFunction

; Guide page ------------------------

function showGuide(int option)
  if option == readFirstOID
    readFirstText()
  elseIf option == eventGuideOID
    eventGuideText()
  endIf
endFunction

; Message property pp_guideReadFirst1 auto
; Message property pp_guideReadFirst2 auto
; Message property pp_guideReadFirst3 auto
; Message property pp_guideEvents1 auto
; Message property pp_guideEvents2 auto
; Message property pp_guideEvents3 auto
; Message property pp_guideEvents4 auto

; Sadly, seems like have to keep these in the script code.
; Messageboxes can't be translated when done through scripts.
; If using Message forms to show these, they show up only after closing the config.
function readFirstText()
  string readFirstText1 = "Congratulations on choosing PetProject" + lib.getVersionStr() + "!\nWe hope you have many joyous hours with the mod!\n\n"
  string readFirstText2 = "Before starting, make sure the Spouse sexuality setting is set correctly in the MCM menu to your preferences."
  string readFirstText3 = "This setting makes sure the arousal and possible partner choices by PetProject are made correctly."
  Debug.messageBox(readFirstText1) 
  Debug.messageBox(readFirstText2) 
  Debug.messageBox(readFirstText3) 
  ; pp_guideReadFirst1.show()
  ; pp_guideReadFirst2.show()
  ; pp_guideReadFirst3.show()
endFunction

function eventGuideText()
  string eventText1 = "Events are scenes that can play out when you are near your spouse during specific gameplay events. These gameplay events include entering different types of locations, waking up from sleep, or just periodic checks. " + \
  "The 'events' menu allows you to set different probabilites for an event to trigger at any of these points."
  string eventText2 = "If multiple events are eligible to start at the same time, a random one is chosen based on the weights set up in the 'events' menu. These weights are relative to each other, " + \
  "for example an event with a weight of 100 is twice as likely to be chosen compared to an event with a weight of 50."
  string eventText3 = "In addition to the basic trigger probabilites, each event has certain conditions that need to be met for the event to start. These are specific to each event, but can include things like " + \
  "time of the day, current location or spouse arousal."
  string eventText4 = "If spouse arousal is set to be used for all events in general, the actual used probability for event triggers is show nin parenthesis after the configured probability."
  Debug.messageBox(eventText1)
  Debug.messageBox(eventText2)
  Debug.messageBox(eventText3)
  Debug.messageBox(eventText4)
  ; pp_guideEvents1.show()
  ; pp_guideEvents2.show()
  ; pp_guideEvents3.show()
  ; pp_guideEvents4.show()
endFunction

; Stats page -----------------

ObjectReference property taxChest auto
MiscObject property gold auto
function statsPage()
  setCursorFillMode(TOP_TO_BOTTOM)
  if (!lib.marriage.isRunning())
    AddTextOption("$PP_stats_status", "$PP_stats_sFree")
  else
    int stage = lib.marriage.getStage()
    if stage < 100
      AddTextOption("$PP_stats_status", "$PP_stats_sUndecided")
    elseIf stage < 200
      AddTextOption("$PP_stats_status", "$PP_stats_sHesistant")
    elseIf stage < 300
      AddTextOption("$PP_stats_status", "$PP_stats_sPet")
    elseIf stage < 500
      if (lib.marriage.pp_partTimeBreak.getValueInt() == 1)
        AddTextOption("$PP_stats_status", "$PP_stats_sPartTimeBreak")
      else
        AddTextOption("$PP_stats_status", "$PP_stats_sPartTimePet")
      endIf
    else
      AddTextOption("$PP_stats_status", "$PP_stats_sPermanent")
    endIf
  endIf

  AddEmptyOption()
  AddTextOption("$PP_stats_virgin", SexLabUtil.StringIfElse(lib.marriage.virginStart, "$PP_stats_yes", "$PP_stats_no"))
  AddTextOption("$PP_stats_daysAsPet", "$PP_stats_days{" + lib.toFixed(lib.marriage.mp.daysAsAPet) + "}")
  ;AddTextOption("$PP_stats_longestPeriodLength", "$PP_stats_days{" + lib.toFixed(SexLabUtil.FloatIfElse(lib.marriage.longestPeriodLength > lib.marriage.currentUninterruptedPeriodDaysLocked, lib.marriage.longestPeriodLength, lib.marriage.currentUninterruptedPeriodDaysLocked)) + "}")
  AddEmptyOption()
  AddTextOption("$PP_stats_spouseLovers", lib.getSpouseLoverCount())
  AddTextOption("$PP_stats_goldTaxed", (taxChest.getItemCount(gold) + lib.marriage.mp.pp_spouseGoldSpent.getValueInt()))
endFunction

; Debug page -----------------

function debugPage(bool mainQuestRunning)
  setCursorFillMode(TOP_TO_BOTTOM)
  addHeaderOption("$PP_debug_headerGeneral")
  logLevelOID = AddMenuOption("$PP_debug_logLevel",  logLevels[lib.logLevel])
  if mainQuestRunning && lib.isDev
   debugFnOID = AddTextOption("Debug option", "click!")
  endIf
  if mainQuestRunning && !lib.marriage.spouse
    addTextOption("$PP_debug_missingSpouse1", "")
    addTextOption("$PP_debug_missingSpouse2", "")
  endIf
  setCursorPosition(1)
  addHeaderOption("$PP_debug_headerEvents")
  addTextOption("$PP_debug_canStart", lib.em.canStartEvent)
  addTextOption("$PP_debug_canLongStart", lib.em.canLongEventStart)
  addTextOption("$PP_debug_canShortStart", lib.em.canShortEventStart)
  suspendOID = addTextOption("$PP_debug_suspended", lib.em.suspended)
  addTextOption("$PP_debug_spouseNearby", lib.em.isSpouseNearby())
  AddEmptyOption()
  addTextOption("$PP_debug_currentEvent", SexlabUtil.stringIfElse(lib.em.currentEvent >= 0, lib.em.currentEvent, "$PP_debug_currentEventNone"))
  AddEmptyOption()
  if !lib.em.isRunning() || !lib.em.spouse
    addTextOption("$PP_debug_eventsBroken1", "")
    addTextOption("$PP_debug_eventsBroken2", "")
    recoverOID = addTextOption("$PP_debug_eventsBroken3", "$PP_debug_eventsRecover")
  endIf
endFunction

function tryToRestartEvents()
  setTextOptionValue(recoverOID, "$PP_debug_eventsRecoverClose")
  Utility.wait(0.1)
  Debug.notification("Trying to recover...")
  lib.log("Trying to restart event manager...")
  lib.em.stop()
  lib.em.start()
  lib.em.registerEvents()
  lib.em.startEventPoll()
  lib.log("done")
  Debug.notification("Done.")
endFunction

; ============================================================================================
; PETPLAY 5.13: this MCM is retired. Everything that mattered moved to "Mothra's Petplay - Spouse"
; (Owner page: device styles; Events page: weights/triggers/cooldowns; Spouse page: sexuality,
; adultery, spouse arousal, tastes, beds, gold limit, stats; Debug page: log level). The quest
; and this script keep running - they still hold the data the rest of Pet Project reads - but
; the menu no longer registers with SkyUI, and an old save's entry is removed on load.
; ============================================================================================
event OnConfigManagerReady(string a_eventName, string a_strArg, float a_numArg, Form a_sender)
  SKI_ConfigManager m = a_sender as SKI_ConfigManager
  if m
    m.UnregisterMod(self)
  endIf
endEvent

; ---- API for the Spouse MCM ----
string[] function TaxOptions()
  generateTaxAmountOptions()
  return taxAmountOptions
endFunction

string function TaxName()
  generateTaxAmountOptions()
  if selectedTaxAmount < 0 || selectedTaxAmount > 2
    selectedTaxAmount = 1
  endIf
  return taxAmountOptions[selectedTaxAmount]
endFunction

; false when blocked (lowering the limit again within a week of the last change)
bool function SetTaxAmount(int index)
  if index < 0 || index > 2
    return false
  endIf
  if index < selectedTaxAmount && !canLowerTaxAmount
    return false
  endIf
  if index != selectedTaxAmount
    selectedTaxAmount = index
    lastTaxAmountChange = Utility.GetCurrentGameTime()
  endIf
  return true
endFunction

bool function TaxLocked()
  return !canLowerTaxAmount && selectedTaxAmount == 2
endFunction

function SetDenyBeds(bool on)
  denyBeds = on
  if !lib.marriage.IsRunning()
    return
  endIf
  if !on
    lib.marriage.mp.beds.resetBeds()
    lib.marriage.mp.beds.bedGrant = -99
  else
    lib.marriage.mp.beds.bedGrant = 0
  endIf
endFunction

int function GoldTaxed()
  int n = lib.marriage.mp.pp_spouseGoldSpent.getValueInt()
  if taxChest && gold
    n += taxChest.getItemCount(gold)
  endIf
  return n
endFunction

string function MarriageStatus()
  if !lib.marriage.isRunning()
    return "$PP_stats_sFree"
  endIf
  int stage = lib.marriage.getStage()
  if stage < 100
    return "$PP_stats_sUndecided"
  elseIf stage < 200
    return "$PP_stats_sHesistant"
  elseIf stage < 300
    return "$PP_stats_sPet"
  elseIf stage < 500
    if lib.marriage.pp_partTimeBreak.getValueInt() == 1
      return "$PP_stats_sPartTimeBreak"
    endIf
    return "$PP_stats_sPartTimePet"
  endIf
  return "$PP_stats_sPermanent"
endFunction

string[] function LogLevelNames()
  string[] l = new String[4]
  l[0] = "Debug"
  l[1] = "Info"
  l[2] = "Warn"
  l[3] = "Error"
  return l
endFunction

; ---- PETPLAY: plain look (Spouse MCM > Owner > Styles: "Devious Devices' own look") ----
; No style swaps at all: the collar, cuffs and belt go back to the look they have in the plugin
; (Devious Devices' leather collar and cuffs, padded belt) - the same meshes and textures as DD's
; own items. For custom bodies (UBE and others) whose DD patch meshes don't take the style textures.
function PlainAA(ArmorAddon aa, string path, int texId)
  if !aa
    return
  endIf
  aa.SetModelPath(path, false, true)
  TextureSet tex = Game.GetFormFromFile(texId, "MothrasPetplay.esp") as TextureSet
  int n = aa.GetModelNumTextureSets(false, true)
  int i = 0
  while i < n
    aa.SetModelNthTextureSet(tex, i, false, true)
    i += 1
  endWhile
endFunction

function ApplyPlain()
  if Utility.IsInMenuMode()
    Utility.Wait(0.5)
  endIf
  PlainAA(petCollar.GetNthArmorAddon(0), "devious\\devices\\cuffsLeatherCollar_1.nif", 0x01EFA6)
  PlainAA(petCuffsArms.GetNthArmorAddon(0), "devious\\devices\\cuffsLeatherArms_1.nif", 0x01EFA5)
  PlainAA(petCuffsLegs.GetNthArmorAddon(0), "devious\\devices\\cuffsLeatherLegs_1.nif", 0x01EA3C)
  PlainAA(petBelt.GetNthArmorAddon(0), "Devious\\Devices\\beltPadded_1.nif", 0x00BAB3)
  PlainAA(petBeltOpen.GetNthArmorAddon(0), "Devious\\Devices\\beltPaddedOpen_1.nif", 0x00BAB3)
  forceModelUpdate()
endFunction
