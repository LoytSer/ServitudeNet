Scriptname pc_DealEvent extends ppc_eventSlot
{Mothra's Petplay - the "Deals" event. On entering a home or a city with the spouse,
 the spouse offers a deal (see pc_DealsQuest). Also passes the player's drinks
 and location changes on to the deals quest.}

pc_DealsQuest Property deals Auto

; Deals no longer go through Petplay's event manager (they run on their own,
; next to events), so this slot stays unregistered. The alias is kept for the
; player events below and the game-load hook.
Bool Function isSlotUsed()
	Return False
EndFunction

Function onLoadGame()
	Parent.onLoadGame()
	deals.OnGameLoad()
	StartLawWatch()
EndFunction

; ---- laws: magic, shouts, and the check loop ----
Function StartLawWatch()
	RegisterForAnimationEvent(deals.lib.player, "BeginCastVoice")
	RegisterForSingleUpdate(5.0)
EndFunction

Event OnUpdate()
	deals.LawTick()
	deals.OfferWatch()
	deals.SurvivalFastTick()
	pc_Jail jl = deals.Jail()
	If jl
		jl.Watch()
	EndIf
	RegisterForSingleUpdate(4.0)
EndEvent

Event OnSpellCast(Form akSpell)
	Spell sp = akSpell as Spell
	Actor pl = deals.lib.player
	If sp && (pl.GetEquippedSpell(0) == sp || pl.GetEquippedSpell(1) == sp)
		deals.lastCastAt = Utility.GetCurrentRealTime()
	EndIf
EndEvent

Event OnAnimationEvent(ObjectReference akSource, String asEventName)
	deals.lastShoutAt = Utility.GetCurrentRealTime()
EndEvent

Function describe()
	eventName = "Deals"
	shortEvent = True
	infoText = "Starts on entering a home, a city or any other location (set on the Spouse MCM, Deals page). Your spouse makes you a deal: wear something, go naked in town, pay merchants with your body or drink what you're given - for twelve hours. Keep it and you're a good girl. Break it and you'll spend a day tied up in town."
	adultery = False
EndFunction

Int Function defaultWeight()
	Return 60
EndFunction

Float Function failsafeHours()
	Return 2.0
EndFunction

; Which triggers are used is set on the Deals MCM page.
Bool Function shouldTriggerEnterLocation(Location oldLocation, Location newLocation)
	If !newLocation
		Return False
	EndIf
	If newLocation.HasKeyword(em.LocTypePlayerHouse)
		If !deals.TrigHome || (oldLocation && oldLocation.HasKeyword(em.LocTypePlayerHouse))
			Return False
		EndIf
	ElseIf !deals.TrigOther
		Return False
	EndIf
	Return em.isSpouseNearby() && deals.CanOffer()
EndFunction

Bool Function shouldTriggerEnterCity(Location cityLocation)
	Return deals.TrigCity && em.isSpouseNearby() && deals.CanOffer()
EndFunction

Bool Function shouldTriggerPoll()
	Return deals.TrigPoll && em.isSpouseNearby() && deals.CanOffer()
EndFunction

Function execute()
	deals.StartOffer(self)
EndFunction

Function onSlotLoadGame()
	deals.OnGameLoad()
EndFunction

Event OnObjectEquipped(Form akBaseObject, ObjectReference akReference)
	If akBaseObject as Potion
		deals.PlayerDrank(akBaseObject)
	EndIf
EndEvent

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
	If !lawWatchOn
		lawWatchOn = True
		StartLawWatch()           ; first run on an existing save
	EndIf
	deals.PlayerChangedLocation(akOldLoc, akNewLoc)
EndEvent

Bool lawWatchOn = False

; Scenes that walk the pet behind the spouse: show the LeashFramework chain
Event OnPackageStart(Package akNewPackage)
	deals.CheckFollowLeash()
EndEvent

Event OnPackageEnd(Package akOldPackage)
	Utility.Wait(0.5)
	deals.CheckFollowLeash()
EndEvent
