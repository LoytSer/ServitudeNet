Scriptname ppc_eventSlot extends pp_baseEvent Hidden
{Mothra's Petplay - base for the custom event slots (ppc_customEvent01-10).
 A slot stays invisible (not registered with Pet Project, not in its MCM) until
 its isSlotUsed() returns True. See CUSTOM_EVENTS.txt.}

; ---------------------------------------------------------------------------
; Shortcuts for slot scripts
; ---------------------------------------------------------------------------
pp_lib Property lib Hidden
	pp_lib Function Get()
		Return em.lib
	EndFunction
EndProperty

Actor Property player Hidden
	Actor Function Get()
		Return em.lib.player
	EndFunction
EndProperty

Actor Property spouse Hidden
	Actor Function Get()
		Return em.spouse
	EndFunction
EndProperty

; Arousal from SLO Aroused NG (0-100)
Int Function petArousal()
	Return em.sla.GetActorArousal(em.lib.player)
EndFunction

Int Function spouseArousal()
	If !em.spouse
		Return 0
	EndIf
	Return em.sla.GetActorArousal(em.spouse)
EndFunction

Bool Property running = False Auto Hidden
Bool weightSet = False

; ---------------------------------------------------------------------------
; Override these in a slot
; ---------------------------------------------------------------------------
Bool Function isSlotUsed()
{Return True once the slot holds a finished event.}
	Return False
EndFunction

Function describe()
{Set eventName, shortEvent, infoText and adultery here. eventName must be unique.}
EndFunction

Int Function defaultWeight()
{Starting MCM weight (0-200). Only used the first time; after that the MCM slider rules.}
	Return 50
EndFunction

Float Function failsafeHours()
{Game hours after which an event that never called eventDone() is ended for you,
 so Pet Project can't get stuck. 0 = no failsafe.}
	If shortEvent
		Return 6.0
	EndIf
	Return 30.0
EndFunction

Function onSlotLoadGame()
{Called on every game load while the slot is used. Re-register mod events etc. here.}
EndFunction

; ---------------------------------------------------------------------------
; Internals
; ---------------------------------------------------------------------------
Function prepare()
	describe()
	If !weightSet
		weight = defaultWeight()
		weightSet = True
	EndIf
EndFunction

Event registerSelf(String evtName, String strArg, Float numArg, Form sender)
	If isSlotUsed()
		prepare()
		em.registerEvent(self)
	EndIf
EndEvent

Function onLoadGame()
	If !isSlotUsed()
		If weightSet
			weight = 0      ; switched off after being used: never picked again
			weightSet = False
		EndIf
		Return
	EndIf
	prepare()
	; A slot switched on in a running game joins without waiting for Pet Project to re-register.
	If em.IsRunning() && em.eventList
		em.registerEvent(self)
	EndIf
	onSlotLoadGame()
EndFunction

Function eventStart()
	running = True
	Parent.eventStart()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	Float h = failsafeHours()
	If h > 0.0
		RegisterForSingleUpdateGameTime(h)
	EndIf
EndFunction

Function eventDone()
	If !running
		Return
	EndIf
	running = False
	UnregisterForUpdateGameTime()
	Parent.eventDone()
EndFunction

Event OnUpdateGameTime()
	If running
		lib.warn("[" + eventName + "] never called eventDone() - ending it (failsafe)")
		eventDone()
	EndIf
EndEvent
