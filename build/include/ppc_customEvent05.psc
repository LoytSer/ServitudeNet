Scriptname ppc_customEvent05 extends ppc_eventSlot
{Custom event slot 5. Empty until isSlotUsed() returns True. See CUSTOM_EVENTS.txt.
 Examples\ has finished events you can copy over this file.}

; Return True when your event is ready. While False the slot does nothing at all.
Bool Function isSlotUsed()
	Return False
EndFunction

Function describe()
	eventName = "Custom event 5"    ; shown in Pet Project's MCM, must be unique
	shortEvent = True                 ; False = long event (uses the long cooldown)
	infoText = ""                     ; MCM hover text
	adultery = False                  ; True = only runs if cheating is allowed in the MCM
EndFunction

; ---- When can it start? Return True from any trigger that applies. ----------
; Pet Project only asks while no other event runs, the cooldown is over and the
; player isn't in heavy bondage or a SexLab scene.

Bool Function shouldTriggerPoll()
	Return False
EndFunction

Bool Function shouldTriggerEnterLocation(Location oldLocation, Location newLocation)
	Return False
EndFunction

Bool Function shouldTriggerEnterCity(Location cityLocation)
	Return False
EndFunction

Bool Function shouldTriggerWakeUp(Float daysSlept, Bool interrupted)
	Return False
EndFunction

; ---- The event itself ---------------------------------------------------------
; Call eventDone() when it's over - right away, or later from a callback.
Function execute()
	eventDone()
EndFunction
