Scriptname pp_libLeash extends ReferenceAlias
{Pet Project's player leash. PETPLAY: when LeashFramework (Leash.esm) is installed
 and turned on in the Spouse MCM, a visible chain runs from the holder's hand to the
 pet's neck and LeashFramework does the pulling. Without it, Pet Project's original
 leash (AI-driven walk back to the holder) is used.}

Package         property leashPackage auto
ReferenceAlias  property leashTarget  auto

pp_lib          property lib          auto

float property pollInterval     = 2.0   auto
float property triggerDistance  = 180.0 auto
float property safeDistance     = 150.0 auto
float property teleTimeout      = 15.0  auto

bool tooFar = false
float tooFarStart = 0.0
bool chain = false          ; PETPLAY: LeashFramework chain in use
bool combatDrop = false     ; PETPLAY: chain taken off for a fight

pc_DealsQuest function pcDeals()
  return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
endFunction

bool function isLeashed()
  return GetState() == "leashed"
endFunction

ObjectReference function currentTarget()
  return leashTarget.GetReference()
endFunction

function startLeash(ObjectReference targetRef)
  if !targetRef
    lib.warn("Tried to start leash without target")
    return
  endIf
  leashTarget.ForceRefTo(targetRef)
  goToState("leashed")
endFunction

function endLeash()
  goToState("")
endFunction

state leashed
  event onBeginState()
    lib.log("Starting leash")
    combatDrop = false
    chain = false
    pc_DealsQuest d = pcDeals()
    if d && d.ChainLeash(leashTarget.GetReference(), false)
      chain = true
    else
      ActorUtil.addPackageOverride(getActorReference(), leashPackage, 100)
    endIf
    RegisterForSingleUpdate(pollInterval)
  endEvent

  event onUpdate()
    Actor me = GetActorReference()
    ObjectReference target = leashTarget.GetReference()

    ; ---- PETPLAY: LeashFramework chain ----
    if chain || combatDrop
      pc_DealsQuest d = pcDeals()
      if chain && me.IsInCombat()
        ; never drag the pet around in a fight
        d.ChainOff(target)
        chain = false
        combatDrop = true
      elseIf combatDrop && !me.IsInCombat()
        combatDrop = false
        if d.ChainLeash(target, false)
          chain = true
        else
          ActorUtil.addPackageOverride(me, leashPackage, 100)
          me.EvaluatePackage()
        endIf
      elseIf chain && !d.ChainIsOn(target)
        ; lost (game loaded, or another mod took the leash over): put it back
        if !d.ChainLeash(target, false)
          chain = false
          ActorUtil.addPackageOverride(me, leashPackage, 100)
          me.EvaluatePackage()
        endIf
      endIf
      RegisterForSingleUpdate(pollInterval)
      return
    endIf

    ; ---- Pet Project's original leash ----
    float dist = me.GetDistance(target)

    If !tooFar && dist > triggerDistance
      Game.SetPlayerAIDriven(true)
      me.EvaluatePackage()
      tooFar = true
      tooFarStart = Utility.GetCurrentRealTime()
    elseIf tooFar && Utility.GetCurrentRealTime() - tooFarStart > teleTimeout
      ; If we're too far from the target for too long, teleport to it.
      ; Prevents player getting stuck in e.g. stairs...
      ; PETPLAY: only when the holder is really here (same cell / same worldspace and
      ; loaded) - teleporting to someone in another worldspace dropped you under the map.
      if target.Is3DLoaded() && ((me.IsInInterior() && me.GetParentCell() == target.GetParentCell()) || (!me.IsInInterior() && me.GetWorldSpace() == target.GetWorldSpace()))
        me.MoveTo(target)
      endIf
      Game.SetPlayerAIDriven(false)
      tooFar = false
    elseIf tooFar && dist <= safeDistance
      Game.SetPlayerAIDriven(false)
      tooFar = false
    endIf

    RegisterForSingleUpdate(pollInterval)
  endEvent

  function startLeash(ObjectReference targetRef)
    if targetRef && targetRef != leashTarget.GetReference()
      ; PETPLAY: hand the leash to someone else (Pet Project ends and restarts it otherwise)
      goToState("")
      leashTarget.ForceRefTo(targetRef)
      goToState("leashed")
      return
    endIf
    lib.warn("startLeash() called in leashed state!")
  endFunction

  event onEndState()
    lib.log("Stopping leash")
    if chain
      pcDeals().ChainOff(leashTarget.GetReference())
    endIf
    chain = false
    combatDrop = false
    Game.SetPlayerAIDriven(false)
    ActorUtil.RemoveAllPackageOverride(leashPackage)
    tooFar = false
    unregisterForUpdate()
    leashTarget.Clear()
  endEvent
endState
