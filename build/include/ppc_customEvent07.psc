Scriptname ppc_customEvent07 extends ppc_eventSlot
{Mothra's Petplay - I Need a Drink (custom event slot 7).
 Entering an inn at night with the spouse: Mommy needs some mead. Behave yourself
 while I quench my thirst. A random Devious Devices contraption is built beside the
 entrance, a little into the room, and the pet is locked in (2 hour timed release)
 while the spouse drinks at the counter. Two hours later the spouse lets the pet
 out, walks them to the innkeeper and offers them as payment for the drinks.
 Dialogue: pc_DealTalk modes 15-18 (force greets run by pc_DealsQuest).}

; phases
;  0 idle
;  1 intro talk ("Mommy needs some mead...") - locked in when it's said
;  2 drinking (2 game hours)
;  3 spouse walking back to the pet
;  4 released, talk ("Time to settle my tab")
;  5 leading the pet to the innkeeper
;  6 offer talk at the counter
;  7 the pet pays (SexLab)
;  8 last talk
Int phase = 0
Float phaseStart = 0.0
Float drinkUntil = 0.0
ObjectReference marker = None
ObjectReference furn = None
Actor innkeeper = None
Location inn = None
Float sexStart = 0.0

Float Property SideOffset = 120.0 Auto Hidden      ; how far beside the entrance (units, + = right)
Float Property ForwardOffset = 130.0 Auto Hidden   ; how far into the room
Int Property Hours = 2 Auto Hidden

; ---------------------------------------------------------------------------
; Slot settings
; ---------------------------------------------------------------------------
Bool Function isSlotUsed()
	Return True
EndFunction

Function describe()
	eventName = "I Need a Drink"
	shortEvent = True
	infoText = "Entering an inn at night: your spouse locks you in a contraption by the door for two hours while they drink, then offers you to the innkeeper as payment."
	adultery = False
EndFunction

Int Function defaultWeight()
	Return 40
EndFunction

Float Function failsafeHours()
	Return 6.0
EndFunction

; ---------------------------------------------------------------------------
; Forms
; ---------------------------------------------------------------------------
pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

zadclibs Function Zadc()
	Return Deals().PillorySlot().Zadc()
EndFunction

Quest Function TQuest()
	Return Game.GetFormFromFile(0x00199B98, "MothrasPetplay.esp") as Quest
EndFunction

Package Function TPackage()
	Return Game.GetFormFromFile(0x00199B99, "MothrasPetplay.esp") as Package
EndFunction

Keyword Function InnKeyword()
	Return Game.GetFormFromFile(0x0001CB87, "Skyrim.esm") as Keyword     ; LocTypeInn
EndFunction

Bool Function IsInn(Location loc)
	Return loc && loc.HasKeyword(InnKeyword())
EndFunction

Bool Function IsNight()
	Float h = em.gameHour.GetValue()
	Return h >= 20.0 || h < 4.0
EndFunction

Actor Function FindInnkeeper()
	Faction f = Game.GetFormFromFile(0x0005091B, "Skyrim.esm") as Faction  ; JobInnkeeperFaction
	Actor[] near = MiscUtil.ScanCellNPCs(player, 4000.0, None, False)
	Int i = 0
	While i < near.Length
		Actor a = near[i]
		If a && a != player && a != spouse && !a.IsDead() && a.IsInFaction(f)
			Return a
		EndIf
		i += 1
	EndWhile
	Return None
EndFunction

String Function InnkeeperName()
	If innkeeper
		Return innkeeper.GetDisplayName()
	EndIf
	Return "the innkeeper"
EndFunction

; ---------------------------------------------------------------------------
; Triggers
; ---------------------------------------------------------------------------
String Function WhyNot()
	If phase != 0
		Return "it is already running"
	ElseIf !spouse || spouse.IsDead() || spouse.IsDisabled()
		Return "no spouse"
	ElseIf player.IsInCombat()
		Return "combat"
	ElseIf !Zadc()
		Return "Devious Devices - Contraptions.esm not found"
	ElseIf !player.IsInInterior() || !IsInn(player.GetCurrentLocation())
		Return "not in an inn"
	ElseIf !IsNight()
		Return "only at night (20:00 - 4:00)"
	ElseIf !em.isSpouseNearby()
		Return "your spouse isn't nearby"
	EndIf
	pc_DealsQuest d = Deals()
	If d.pc_DealTalkMode.GetValueInt() != 0
		Return "your spouse is in the middle of another talk"
	ElseIf d.KennelBusy && em.eventRunning
		Return "another Mothra's Petplay event is running"
	EndIf
	Return ""
EndFunction

Bool Function shouldTriggerEnterLocation(Location oldLocation, Location newLocation)
	; only on walking in, not on moving around inside
	If !IsInn(newLocation) || (oldLocation && oldLocation == newLocation)
		Return False
	EndIf
	Return WhyNot() == ""
EndFunction

; ---------------------------------------------------------------------------
; The event
; ---------------------------------------------------------------------------
Function execute()
	If WhyNot() != ""
		eventDone()
		Return
	EndIf
	inn = player.GetCurrentLocation()
	lib.log("[drink] I Need a Drink starts")
	TQuest().Start()
	Deals().KennelBusy = True
	PlaceMarker()
	SetPhase(1)
	Deals().StartTalk(15)
	RegisterForSingleUpdate(1.0)
EndFunction

; the spot: beside the entrance and a little into the room, from where (and how) the
; player stood when coming through the door
Function PlaceMarker()
	Float px = player.GetPositionX()
	Float py = player.GetPositionY()
	Float pz = player.GetPositionZ()
	Float a = player.GetAngleZ()
	Float rt = StorageUtil.GetFloatValue(None, "pc_innEntryAt", -100.0)
	If Utility.GetCurrentRealTime() - rt < 60.0 && rt > 0.0
		px = StorageUtil.GetFloatValue(None, "pc_innEntryX", px)
		py = StorageUtil.GetFloatValue(None, "pc_innEntryY", py)
		pz = StorageUtil.GetFloatValue(None, "pc_innEntryZ", pz)
		a = StorageUtil.GetFloatValue(None, "pc_innEntryA", a)
	EndIf
	; forward = (sin a, cos a), right = (cos a, -sin a)
	Float x = px + ForwardOffset * Math.Sin(a) + SideOffset * Math.Cos(a)
	Float y = py + ForwardOffset * Math.Cos(a) - SideOffset * Math.Sin(a)
	marker = player.PlaceAtMe(Game.GetFormFromFile(0x00000034, "Skyrim.esm"), 1, False, True)
	marker.SetPosition(x, y, pz)
	marker.SetAngle(0.0, 0.0, a)
	marker.Enable()
EndFunction

; Debug page: start right now. "" = started.
String Function DebugStart()
	If phase != 0
		Return "it is already running"
	ElseIf em.eventRunning
		Return "another event is running (" + StorageUtil.GetStringValue(None, "pc_eventName", "unknown") + "). Use Clear stuck event if nothing is happening"
	ElseIf !spouse || spouse.IsDead()
		Return "no spouse"
	ElseIf !Zadc()
		Return "Devious Devices - Contraptions.esm not found"
	ElseIf !player.IsInInterior() || !IsInn(player.GetCurrentLocation())
		Return "you're not in an inn"
	EndIf
	If spouse.IsDisabled()
		spouse.Enable()
	EndIf
	If spouse.GetDistance(player) > 2000.0 || spouse.GetParentCell() != player.GetParentCell()
		Float a = player.GetAngleZ()
		spouse.MoveTo(player, -150.0 * Math.Sin(a), -150.0 * Math.Cos(a), 0.0)
		Utility.Wait(0.5)
	EndIf
	; debug: the spot is built from where you stand now, facing the way you face
	StorageUtil.SetFloatValue(None, "pc_innEntryAt", -100.0)
	lib.log("[drink] debug start")
	prepare()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	eventStart()
	inn = player.GetCurrentLocation()
	TQuest().Start()
	Deals().KennelBusy = True
	PlaceMarker()
	SetPhase(1)
	Deals().StartTalk(15)
	RegisterForSingleUpdate(1.0)
	Return ""
EndFunction

Function SetPhase(Int p)
	phase = p
	phaseStart = Utility.GetCurrentRealTime()
EndFunction

Int Function TalkMode()
	If phase == 1
		Return 15
	ElseIf phase == 4
		Return 16
	ElseIf phase == 6
		Return 17
	EndIf
	Return 18
EndFunction

Function Travel(ObjectReference target)
	(TQuest().GetAlias(0) as ReferenceAlias).ForceRefTo(target)
	ActorUtil.AddPackageOverride(spouse, TPackage(), 100)
	spouse.EvaluatePackage()
EndFunction

Function StopTravel()
	If spouse
		ActorUtil.RemovePackageOverride(spouse, TPackage())
		spouse.EvaluatePackage()
	EndIf
EndFunction

; ---- called by pc_DealsQuest when a talk line was said ----
Function TalkStep(Int stepDone)
	If stepDone == 1 && phase == 1
		LockIn()
		Return
	ElseIf stepDone == 2 && phase == 4
		If innkeeper
			SetPhase(5)
			lib.leashPlayerToSpouse()
			Travel(innkeeper)
		Else
			Finish("no innkeeper")
			Return
		EndIf
	ElseIf stepDone == 3 && phase == 6
		PayWithPet()
		Return
	ElseIf stepDone == 4 && phase == 8
		Finish("done")
		Return
	EndIf
	RegisterForSingleUpdate(1.0)
EndFunction

Function TalkFailed(Int mode)
	String who = spouse.GetDisplayName()
	If mode == 15
		Debug.Notification(who + ": " + pc_Texts.MomDad(Deals().OwnerTitle()) + " needs some mead. Behave yourself while I quench my thirst.")
		TalkStep(1)
	ElseIf mode == 16
		Debug.Notification(who + ": Time to settle my tab. Come along, pet.")
		TalkStep(2)
	ElseIf mode == 17
		Debug.Notification(who + ": I'm a little short on coin. My pet will cover the drinks.")
		TalkStep(3)
	Else
		Finish("last line never said")
	EndIf
EndFunction

Function LockIn()
	zadclibs z = Zadc()
	furn = z.BobTheBuilder(Deals().PillorySlot().PickContraption(), marker)
	If !furn
		Finish("the contraption couldn't be built")
		Return
	EndIf
	zadcFurnitureScript fs = furn as zadcFurnitureScript
	If fs
		fs.DestroyOnRemove = False          ; removed by Release()
		fs.AllowRewardonEscape = False
		fs.DestroyKey = True
	EndIf
	lib.unequipWeapons()
	Game.ForceThirdPerson()
	If !z.LockActor(player, furn)
		Finish("couldn't lock the pet in")
		Return
	EndIf
	z.SetTimedRelease(furn, Hours, True)
	innkeeper = FindInnkeeper()
	If innkeeper
		Travel(innkeeper)                   ; off to the counter
	EndIf
	SetPhase(2)
	drinkUntil = Utility.GetCurrentGameTime() + Hours / 24.0
	RegisterForSingleUpdateGameTime(Hours as Float)
	lib.log("[drink] locked in " + furn.GetDisplayName() + " for " + Hours + " h, innkeeper " + innkeeper)
EndFunction

Function Release()
	zadclibs z = Zadc()
	If z && furn && z.GetUser(furn) == player
		z.UnlockActor(player)
		Utility.Wait(1.0)
	EndIf
	If furn
		furn.Disable()
		furn.Delete()
	EndIf
	furn = None
	If marker
		marker.Disable()
		marker.Delete()
	EndIf
	marker = None
EndFunction

Function PayWithPet()
	If !innkeeper || innkeeper.IsDead()
		SetPhase(8)
		Deals().StartTalk(18)
		RegisterForSingleUpdate(1.0)
		Return
	EndIf
	SetPhase(7)
	sexStart = Utility.GetCurrentRealTime()
	RegisterForModEvent("HookAnimationEnd_PCDRINK", "OnPaySexEnd")
	lib.startPetNPCSex("any", innkeeper, "PCDRINK", False)
	RegisterForSingleUpdate(2.0)
EndFunction

Event OnPaySexEnd(Int tid, Bool hasPlayer)
	UnregisterForModEvent("HookAnimationEnd_PCDRINK")
	If phase == 7
		SetPhase(8)
		Utility.Wait(2.0)
		Deals().StartTalk(18)
		RegisterForSingleUpdate(1.0)
	EndIf
EndEvent

Event OnUpdate()
	If phase == 0 || phase == 2
		Return
	EndIf
	Step()
	If phase != 0 && phase != 2
		RegisterForSingleUpdate(1.0)
	EndIf
EndEvent

Function Step()
	Actor sp = spouse
	If !sp || sp.IsDead()
		Finish("no spouse")
		Return
	EndIf
	pc_DealsQuest d = Deals()
	If phase == 1 || phase == 4 || phase == 6 || phase == 8
		If d.pc_DealTalkMode.GetValueInt() == 0
			d.StartTalk(TalkMode())
		EndIf
		Return
	EndIf
	Float now = Utility.GetCurrentRealTime()
	If Utility.IsInMenuMode() || player.IsInCombat() || sp.IsInCombat()
		phaseStart = now
		Return
	EndIf
	If phase == 3
		If sp.GetDistance(player) < 220.0 || now - phaseStart > 45.0
			StopTravel()
			Release()
			SetPhase(4)
			d.StartTalk(16)
		EndIf
	ElseIf phase == 5
		If player.GetParentCell() != sp.GetParentCell() && now - phaseStart > 20.0
			lib.endLeash()
			Finish("the pet left the inn")
		ElseIf sp.GetDistance(innkeeper) < 220.0 && player.GetDistance(innkeeper) < 500.0
			lib.endLeash()
			StopTravel()
			SetPhase(6)
			d.StartTalk(17)
		ElseIf now - phaseStart > 120.0
			sp.MoveTo(innkeeper, 100.0, 0.0, 0.0)
			phaseStart = now - 90.0
		EndIf
	ElseIf phase == 7
		; the scene never started (SexLab busy / no animation): skip it
		If now - sexStart > 20.0 && !player.IsInFaction(em.SexLabAnimatingFaction)
			UnregisterForModEvent("HookAnimationEnd_PCDRINK")
			lib.log("[drink] payment scene didn't start - skipping")
			SetPhase(8)
			d.StartTalk(18)
		EndIf
	EndIf
EndFunction

; how much the spouse had (for the story): 1 tipsy, 2 drunk, 3 wasted
Int Property OwnerTier = 1 Auto Hidden

Function ComeBack()
	If phase != 2
		Return
	EndIf
	Int r = Utility.RandomInt(1, 100)
	OwnerTier = 1
	If r > 85
		OwnerTier = 3
	ElseIf r > 50
		OwnerTier = 2
	EndIf
	If player.GetParentCell() != spouse.GetParentCell()
		Release()
		Finish("the pet wasn't in the inn any more")
		Return
	EndIf
	RegisterForSingleUpdateGameTime(3.0)       ; failsafe again
	SetPhase(3)
	Travel(player)
	RegisterForSingleUpdate(1.0)
EndFunction

Event OnUpdateGameTime()
	If phase == 2
		ComeBack()
	ElseIf running
		lib.warn("[drink] failsafe - ending I Need a Drink")
		Finish("failsafe")
	EndIf
EndEvent

Function onSlotLoadGame()
	If phase == 2 && Utility.GetCurrentGameTime() > drinkUntil + 0.05
		ComeBack()
	ElseIf phase == 7
		RegisterForModEvent("HookAnimationEnd_PCDRINK", "OnPaySexEnd")
		RegisterForSingleUpdate(2.0)
	ElseIf phase != 0 && phase != 2
		RegisterForSingleUpdate(2.0)
	EndIf
EndFunction

Function Finish(String why)
	lib.log("[drink] I Need a Drink ends: " + why)
	pc_DealsQuest d = Deals()
	If phase == 5
		lib.endLeash()
	EndIf
	UnregisterForModEvent("HookAnimationEnd_PCDRINK")
	StopTravel()
	Release()
	If d
		If d.pc_DealTalkMode.GetValueInt() >= 15
			d.EndTalk()
		EndIf
		d.KennelBusy = False
	EndIf
	TQuest().Stop()
	phase = 0
	innkeeper = None
	inn = None
	UnregisterForUpdate()
	eventDone()
	If em.eventRunning && StorageUtil.GetStringValue(None, "pc_eventName", "") == eventName
		em.resetEventState(shortEvent)
	EndIf
EndFunction

Function ForceEnd(String why)
	If phase != 0 || furn || marker
		Finish(why)
	EndIf
EndFunction

String Function StatusText()
	If phase == 0
		String why = WhyNot()
		If why == ""
			Return "not running (could start here now)"
		EndIf
		Return "not running - can't start: " + why
	EndIf
	String[] n = new String[9]
	n[1] = "intro talk"
	n[2] = "drinking"
	n[3] = "coming back"
	n[4] = "released, talking"
	n[5] = "walking you to the innkeeper"
	n[6] = "offering you to the innkeeper"
	n[7] = "you're paying"
	n[8] = "last talk"
	String t = n[phase]
	If phase == 2
		Float left = (drinkUntil - Utility.GetCurrentGameTime()) * 24.0
		If left < 0.0
			left = 0.0
		EndIf
		t += " (" + (Math.Ceiling(left * 60.0) as String) + " min left)"
	EndIf
	Return t
EndFunction
