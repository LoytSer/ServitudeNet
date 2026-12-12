scriptname pp_spouseArousalScript extends ActiveMagicEffect

slaframeworkscr property sla auto
pp_lib property lib auto

Keyword property zad_DeviousBelt auto
Keyword property zad_DeviousGag auto
Keyword property zad_DeviousHeavyBondage auto
Keyword property zad_DeviousArmCuffs auto
Keyword property zad_DeviousLegCuffs auto

Actor spouse
Actor player

string ORIGINAL_EXPOSURE = "pp_storedExposureRate"

event onInit()
  ;log("onInit()")

endEvent

Event OnEffectStart(Actor akTarget, Actor akCaster)
  ;log("onEffectStart")

  spouse = GetTargetActor()
  player = Game.GetPlayer()

  storeOriginalExposureRate()
  setSpouseExposureRate()

  registerForModEvent("DDI_DeviceEquipped", "deviceChange")
  registerForModEvent("DDI_DeviceRemoved", "deviceChange")
EndEvent

Event deviceChange(Form inventoryDevice, Form deviceKeyword, Form akActor)
  if akActor as Actor == player
    ;log("Received device change event for player")
    setSpouseExposureRate()
  endIf
endEvent

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
  ;log("onLocationChange")
  ;setSpouseExposureRate()
EndEvent

Event OnEffectFinish(Actor akTarget, Actor akCaster)
  ;log("onEffectFinish")

  sla.SetActorExposureRate(spouse, getOriginalExposureRate())
  StorageUtil.UnsetFloatValue(spouse, ORIGINAL_EXPOSURE)

  ; Avoid papyrus log errors, if this has already disappeared
  if self && GetTargetActor()
    UnregisterForModEvent("DDI_DeviceEquipped")
    UnregisterForModEvent("DDI_DeviceRemoved")
  endIf
EndEvent

function setSpouseExposureRate()
  float modifiedExposure = getOriginalExposureRate() * getExposureRateMult()
  ;log("Setting spouse exposure to " + modifiedExposure)
  sla.SetActorExposureRate(spouse, modifiedExposure)
endFunction

; This potentially clashes with DDi implementation if spouse gets equipped with belt / plugs
function storeOriginalExposureRate()
  float stored = StorageUtil.GetFloatValue(spouse, ORIGINAL_EXPOSURE, 0.0)
  if (stored <= 0)
    StorageUtil.SetFloatValue(spouse, ORIGINAL_EXPOSURE, sla.GetActorExposureRate(spouse))
  else
    warn("Tried to store original spouse exposure rate after it was already stored")
  endIf
endFunction

float function getOriginalExposureRate()
  return StorageUtil.GetFloatValue(spouse, ORIGINAL_EXPOSURE, sla.slaConfig.DefaultExposureRate)
endFunction

; Spouse gets aroused faster when near the player
; Wearing belt, gag or heavy bondage items additionally increase the multplier
float function getExposureRateMult()
  float mult = 1.0
  Cell spouseCell = spouse.GetParentCell()
  Cell playerCell = player.GetParentCell()

  if lib.em.isSpouseNearby()

    mult += 0.2
    if (player.WornHasKeyword(lib.zad.zad_DeviousCollar)) ; PETPLAY: collar instead of belt
      mult += 0.3
    endIf

    if (player.WornHasKeyword(zad_DeviousGag))
      mult += 0.3
    endIf

    if (player.WornHasKeyword(zad_DeviousArmCuffs) || player.WornHasKeyword(zad_DeviousLegCuffs))
      mult += 0.2
    endIf

    if (player.WornHasKeyword(zad_DeviousHeavyBondage))
      mult += 0.6
    endIf
  endIf

  return mult
endFunction


function log(string msg)
  lib.log("[SpouseArousal] " + msg)
endFunction
function warn(string msg)
  lib.warn("[SpouseArousal] " + msg)
endFunction

