Scriptname ppc_customEvent08 extends ppc_eventSlot
{Mothra's Petplay - Time in the Pillory (custom event slot 8).
 In any of the nine hold capitals, during the day: the spouse has shopping to do
 and leads the pet on the leash to a spot in town (the spots Deviously Cursed Loot
 uses for its pillories). A random Devious Devices contraption is built there, the
 pet is locked in with a timed release, and the spouse goes off shopping / to the
 tavern. When the time is up the spouse comes back, frees the pet and the
 contraption is taken away again.
 Needs only Devious Devices (Contraptions) - Deviously Cursed Loot is NOT required.
 If DCL is installed, its own pillory on the chosen spot is hidden meanwhile.
 Dialogue: pc_DealTalk modes 12 / 13 / 14 (force greets run by pc_DealsQuest).}

; phases
;  0 idle
;  1 intro talk ("Pet! I have some shopping to do...")
;  2 leading the pet to the spot
;  3 goodbye talk (pet locked in)
;  4 spouse walks off
;  5 away (shopping / tavern)
;  6 spouse back, walking over
;  7 last talk ("There we go... Let's be on our way")
Int phase = 0
Int hold = -1
Int spot = -1
Float phaseStart = 0.0
Float returnAt = 0.0
Int lockHours = 3
ObjectReference marker = None
ObjectReference furn = None
ObjectReference dclHidden = None
Armor usedGag = None

Bool Property PilloriesOnly = False Auto Hidden   ; MCM: only the two pillories, no poles / crosses / horses
Int Property MinHours = 2 Auto Hidden
Int Property MaxHours = 4 Auto Hidden

; ---------------------------------------------------------------------------
; Slot settings
; ---------------------------------------------------------------------------
Bool Function isSlotUsed()
	Return True
EndFunction

Function describe()
	eventName = "Time in the Pillory"
	shortEvent = True
	infoText = "In a hold capital during the day: your spouse goes shopping and leaves you locked in a random Devious Devices contraption in town (timed release) until they come back."
	adultery = False
EndFunction

Int Function defaultWeight()
	Return 40
EndFunction

Float Function failsafeHours()
	Return 8.0
EndFunction

; ---------------------------------------------------------------------------
; Forms (looked up by id - no masters needed)
; ---------------------------------------------------------------------------
pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

zadclibs Function Zadc()
	Return Game.GetFormFromFile(0x000022FD, "Devious Devices - Contraptions.esm") as zadclibs
EndFunction

; travel quest + package shared with Time in the Kennel (never both at once)
Quest Function TQuest()
	Return Game.GetFormFromFile(0x00199B98, "MothrasPetplay.esp") as Quest
EndFunction

Package Function TPackage()
	Return Game.GetFormFromFile(0x00199B99, "MothrasPetplay.esp") as Package
EndFunction

; hold order: Solitude, Whiterun, Markarth, Riften, Windhelm, Dawnstar, Falkreath, Morthal, Winterhold
FormList Function HoldLocs()
	Return Game.GetFormFromFile(0x00199BB8, "MothrasPetplay.esp") as FormList
EndFunction

ObjectReference Function HallDoor()
	Return (Game.GetFormFromFile(0x00199BB9, "MothrasPetplay.esp") as FormList).GetAt(hold) as ObjectReference
EndFunction

; the 18 contraptions Deviously Cursed Loot builds for its furniture traps
Activator Function PickContraption()
	Int[] ids = new Int[18]
	ids[0] = 0x00D997      ; zadc_Pillory
	ids[1] = 0x007EF5      ; zadc_Pillory2
	ids[2] = 0x007DB9      ; zadc_BondageChair
	ids[3] = 0x00845D      ; zadc_BondagePole
	ids[4] = 0x005904      ; zadc_cross
	ids[5] = 0x001D96      ; zadc_gallowspole_overhead
	ids[6] = 0x0063F7      ; zadc_gallowspole_strappado
	ids[7] = 0x008324      ; zadc_gallowspole_suspend_hogtie
	ids[8] = 0x008325      ; zadc_gallowspole_upside_down
	ids[9] = 0x0063F9      ; zadc_gallowspole_woodenhorse
	ids[10] = 0x0089C4     ; zadc_RestraintPost
	ids[11] = 0x00E9E6     ; zadc_TorturePole01
	ids[12] = 0x00E9E7     ; zadc_TorturePole02
	ids[13] = 0x00E9E8     ; zadc_TorturePole03
	ids[14] = 0x00E9E9     ; zadc_TorturePole04
	ids[15] = 0x00E9EA     ; zadc_TorturePole05
	ids[16] = 0x006963     ; zadc_WoodenHorse
	ids[17] = 0x0012C7     ; zadc_xcross
	Int top = 17
	If PilloriesOnly
		top = 1
	EndIf
	Activator a = Game.GetFormFromFile(ids[Utility.RandomInt(0, top)], "Devious Devices - Contraptions.esm") as Activator
	If !a
		a = Game.GetFormFromFile(ids[1], "Devious Devices - Contraptions.esm") as Activator
	EndIf
	Return a
EndFunction

; ---------------------------------------------------------------------------
; Spots: the positions of DCL's town pillories (copied, so DCL isn't needed).
; Index ranges per hold in SpotFirst / SpotCount.
; ---------------------------------------------------------------------------
Int Function SpotFirst(Int h)
	Int[] f = new Int[9]
	f[0] = 0
	f[1] = 3
	f[2] = 5
	f[3] = 7
	f[4] = 9
	f[5] = 11
	f[6] = 13
	f[7] = 15
	f[8] = 17
	Return f[h]
EndFunction

Int Function SpotCount(Int h)
	If h == 0
		Return 3
	EndIf
	Return 2
EndFunction

; n: 0 x, 1 y, 2 z, 3 angle (degrees), 4 DCL's own ref id (Deviously Cursed Loot.esp)
Float Function SpotValue(Int s, Int n)
	Float[] v = new Float[95]
	; Solitude
	SetSpot(v, 0, -64312.0, 104408.0, -8393.7, 1.317, 0x1251CE)
	SetSpot(v, 1, -53736.0, 103048.0, -9048.0, 0.800, 0x1251D3)
	SetSpot(v, 2, -53840.0, 103152.0, -9048.0, 0.800, 0x1251D2)
	; Whiterun
	SetSpot(v, 3, 24480.0, -4456.0, -3000.0, 0.695, 0x1240F2)
	SetSpot(v, 4, 24360.0, -4304.0, -3000.0, 1.100, 0x1240F1)
	; Markarth
	SetSpot(v, 5, -174496.0, 3176.0, -3984.0, 2.775, 0x125129)
	SetSpot(v, 6, -174624.0, 3128.0, -3984.0, 2.775, 0x125128)
	; Riften
	SetSpot(v, 7, 172816.0, -96432.0, 11136.0, 2.400, 0x12513E)
	SetSpot(v, 8, 172632.0, -96712.0, 11136.0, 2.000, 0x12513D)
	; Windhelm
	SetSpot(v, 9, 131912.0, 35656.0, -12256.0, 3.142, 0x125125)
	SetSpot(v, 10, 131776.0, 35656.0, -12256.0, 3.142, 0x125123)
	; Dawnstar
	SetSpot(v, 11, 30856.0, 104472.0, -13848.0, 3.142, 0x125737)
	SetSpot(v, 12, 30720.0, 104472.0, -13848.0, 3.142, 0x125736)
	; Falkreath
	SetSpot(v, 13, -30240.0, -85960.0, -3112.0, 5.983, 0x12573A)
	SetSpot(v, 14, -30408.0, -85992.0, -3112.0, 0.000, 0x125739)
	; Morthal
	SetSpot(v, 15, -38968.0, 65632.0, -13944.0, 0.700, 0x125734)
	SetSpot(v, 16, -39072.0, 65720.0, -13944.0, 0.700, 0x125733)
	; Winterhold
	SetSpot(v, 17, 109072.0, 101784.0, -9016.0, 4.400, 0x12573D)
	SetSpot(v, 18, 109032.0, 101920.0, -9016.0, 4.400, 0x12573C)
	Return v[s * 5 + n]
EndFunction

Function SetSpot(Float[] v, Int s, Float x, Float y, Float z, Float rad, Int dclId)
	Int i = s * 5
	v[i] = x
	v[i + 1] = y
	v[i + 2] = z
	v[i + 3] = rad * 57.29578
	v[i + 4] = dclId as Float
EndFunction

ObjectReference Function DclRef(Int s)
	If Game.GetModByName("Deviously Cursed Loot.esp") == 255
		Return None
	EndIf
	Return Game.GetFormFromFile(SpotValue(s, 4) as Int, "Deviously Cursed Loot.esp") as ObjectReference
EndFunction

; the spots are in the town's own worldspace (Whiterun, Solitude... have their own) -
; outside the walls the coordinates would be the distant view of the city
Bool Function InsideWalls(Int h)
	ObjectReference d = (Game.GetFormFromFile(0x00199BB9, "MothrasPetplay.esp") as FormList).GetAt(h) as ObjectReference
	Return !d || player.GetWorldSpace() == d.GetWorldSpace()
EndFunction

; which hold capital the player is in (outdoors), -1 = none
Int Function HoldHere()
	If player.IsInInterior()
		Return -1
	EndIf
	FormList l = HoldLocs()
	Int i = l.GetSize()
	While i > 0
		i -= 1
		Location loc = l.GetAt(i) as Location
		If loc && player.IsInLocation(loc)
			Return i
		EndIf
	EndWhile
	Return -1
EndFunction

; ---------------------------------------------------------------------------
; Triggers
; ---------------------------------------------------------------------------
Bool Function CanStart()
	String why = WhyNot()
	If why != ""
		lib.log("[pillory] can't start: " + why)
		Return False
	EndIf
	Return True
EndFunction

; "" = it could start right now, otherwise the reason it can't
String Function WhyNot()
	If phase != 0
		Return "it is already running"
	ElseIf !spouse || spouse.IsDead() || spouse.IsDisabled()
		Return "no spouse"
	ElseIf player.IsInCombat() || spouse.IsInCombat()
		Return "combat"
	ElseIf player.IsOnMount()
		Return "you're on a horse"
	ElseIf !Zadc()
		Return "Devious Devices - Contraptions.esm not found"
	ElseIf HoldHere() < 0
		Return "not outdoors in a hold capital"
	ElseIf !InsideWalls(HoldHere())
		Return "not inside the town walls"
	ElseIf !em.isSpouseNearby()
		Return "your spouse isn't nearby"
	ElseIf em.gameHour.GetValue() < 8.0 || em.gameHour.GetValue() > 18.0
		Return "only between 8:00 and 18:00"
	EndIf
	pc_DealsQuest d = Deals()
	If !d
		Return "Petplay's deals quest is missing"
	ElseIf d.pc_DealTalkMode.GetValueInt() != 0
		Return "your spouse is in the middle of another talk"
	ElseIf d.KennelBusy && !em.eventRunning
		d.KennelBusy = False                  ; left over from an event that ended badly
	ElseIf d.KennelBusy
		Return "another Mothra's Petplay event is running"
	EndIf
	Return ""
EndFunction

Bool Function shouldTriggerPoll()
	Return CanStart()
EndFunction

Bool Function shouldTriggerEnterLocation(Location oldLocation, Location newLocation)
	Return CanStart()
EndFunction

Bool Function shouldTriggerEnterCity(Location cityLocation)
	Return CanStart()
EndFunction

; ---------------------------------------------------------------------------
; The event
; ---------------------------------------------------------------------------
Function execute()
	hold = HoldHere()
	If hold < 0 || !spouse || !Zadc()
		eventDone()
		Return
	EndIf
	; pick a spot whose DCL pillory (if any) is free
	Int first = SpotFirst(hold)
	Int cnt = SpotCount(hold)
	spot = first + Utility.RandomInt(0, cnt - 1)
	Int tries = cnt
	While tries > 0 && DclBusy(spot)
		spot = first + ((spot - first + 1) % cnt)
		tries -= 1
	EndWhile
	If tries == 0
		lib.log("[pillory] every spot in this town is in use - not starting")
		eventDone()
		Return
	EndIf
	lib.log("[pillory] Time in the Pillory starts, hold " + hold + ", spot " + spot)
	TQuest().Start()
	Deals().KennelBusy = True
	; the marker the spouse walks to and the contraption gets built on
	marker = player.PlaceAtMe(Game.GetFormFromFile(0x00000034, "Skyrim.esm"), 1, False, True)
	marker.SetPosition(SpotValue(spot, 0), SpotValue(spot, 1), SpotValue(spot, 2))
	marker.SetAngle(0.0, 0.0, SpotValue(spot, 3))
	marker.Enable()
	SetPhase(1)
	Deals().StartTalk(12)
	RegisterForSingleUpdate(1.0)
EndFunction

Bool Function DclBusy(Int s)
	ObjectReference r = DclRef(s)
	Return r && !r.IsDisabled() && Zadc().GetUser(r) != None
EndFunction

; Debug page: start right now where the player is. "" = started.
String Function DebugStart()
	If phase != 0
		Return "it is already running"
	ElseIf !spouse || spouse.IsDead()
		Return "no spouse"
	ElseIf !Zadc()
		Return "Devious Devices - Contraptions.esm isn't loaded"
	ElseIf em.eventRunning
		Return "another event is running (" + StorageUtil.GetStringValue(None, "pc_eventName", "unknown") + "). Use Clear stuck event if nothing is happening"
	ElseIf Deals().pc_DealTalkMode.GetValueInt() != 0
		Return "your spouse is in the middle of another talk"
	ElseIf player.IsInCombat()
		Return "you are in combat"
	ElseIf HoldHere() < 0
		Return "you're not outdoors in a hold capital (Solitude, Whiterun, Markarth, Riften, Windhelm, Dawnstar, Falkreath, Morthal or Winterhold)"
	ElseIf !InsideWalls(HoldHere())
		Return "you're outside the town walls - go inside first"
	EndIf
	If spouse.IsDisabled()
		spouse.Enable()
	EndIf
	If !em.isSpouseNearby() || spouse.GetDistance(player) > 2000.0
		Float a = player.GetAngleZ()
		spouse.MoveTo(player, -150.0 * Math.Sin(a), -150.0 * Math.Cos(a), 0.0)
		Utility.Wait(0.5)
	EndIf
	lib.log("[pillory] debug start")
	prepare()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	eventStart()
	execute()
	If phase == 0
		Return "every spot in this town is in use"
	EndIf
	Return ""
EndFunction

Function SetPhase(Int p)
	phase = p
	phaseStart = Utility.GetCurrentRealTime()
EndFunction

Int Function TalkMode()
	If phase == 1
		Return 12
	ElseIf phase == 3
		Return 13
	EndIf
	Return 14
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
		SetPhase(2)
		lib.leashPlayerToSpouse()
		Travel(marker)
	ElseIf stepDone == 2 && phase == 3
		SetPhase(4)
		ObjectReference d = HallDoor()
		If d
			Travel(d)                          ; off into town
		EndIf
	ElseIf stepDone == 3 && phase == 7
		Finish("done")
		Return
	EndIf
	RegisterForSingleUpdate(1.0)
EndFunction

; ---- a force greet never happened ----
Function TalkFailed(Int mode)
	String who = spouse.GetDisplayName()
	If mode == 12
		Finish("the spouse never came to talk")
	ElseIf mode == 13
		Debug.Notification(who + ": Be a good girl. I'll be back when I'm done.")
		TalkStep(2)
	Else
		Debug.Notification(who + ": There we go. Let's be on our way, come.")
		TalkStep(3)
	EndIf
EndFunction

Event OnUpdate()
	If phase == 0 || phase == 5
		Return
	EndIf
	Step()
	If phase != 0 && phase != 5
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
	If phase == 1 || phase == 3 || phase == 7
		If d.pc_DealTalkMode.GetValueInt() == 0     ; dropped (game loaded) - ask again
			d.StartTalk(TalkMode())
		EndIf
		Return
	EndIf
	Float now = Utility.GetCurrentRealTime()
	If Utility.IsInMenuMode() || player.IsInCombat() || sp.IsInCombat()
		phaseStart = now
		Return
	EndIf

	If phase == 2
		If HoldHere() != hold
			Finish("the pet left the town")
		ElseIf sp.GetDistance(marker) < 250.0 && player.GetDistance(marker) < 700.0
			StopTravel()
			LockIn()
		ElseIf now - phaseStart > 240.0
			; stuck on the way: both of you to the spot
			sp.MoveTo(marker, 120.0, 0.0, 0.0)
			phaseStart = now - 200.0
		EndIf

	ElseIf phase == 4
		If !sp.Is3DLoaded() || sp.GetDistance(player) > 1800.0 || now - phaseStart > 45.0
			SendAway()
		EndIf

	ElseIf phase == 6
		If sp.GetDistance(player) < 220.0 || now - phaseStart > 60.0
			StopTravel()
			Release()
			SetPhase(7)
			d.StartTalk(14)
		EndIf
	EndIf
EndFunction

Function LockIn()
	lib.endLeash()
	zadclibs z = Zadc()
	ObjectReference dcl = DclRef(spot)
	If dcl && !dcl.IsDisabled() && z.GetUser(dcl) == None
		dcl.Disable()                          ; DCL's own pillory stands on this spot
		dclHidden = dcl
	EndIf
	furn = z.BobTheBuilder(PickContraption(), marker)
	If !furn
		Finish("the contraption couldn't be built")
		Return
	EndIf
	zadcFurnitureScript fs = furn as zadcFurnitureScript
	If fs
		fs.DestroyOnRemove = True              ; taken away when you're let out
		fs.AllowRewardonEscape = False
		fs.DestroyKey = True
	EndIf
	lib.unequipWeapons()
	usedGag = lib.rm.equipRandomGag()
	Game.ForceThirdPerson()
	If !z.LockActor(player, furn)
		Finish("couldn't lock the pet in")
		Return
	EndIf
	lockHours = Utility.RandomInt(PapyrusUtil.ClampInt(MinHours, 1, 12), PapyrusUtil.ClampInt(MaxHours, MinHours, 24))
	z.SetTimedRelease(furn, lockHours, True)
	lib.log("[pillory] locked in " + furn.GetDisplayName() + " for " + lockHours + " hours")
	SetPhase(3)
	Deals().StartTalk(13)
EndFunction

Function SendAway()
	StopTravel()
	spouse.Disable(True)
	SetPhase(5)
	returnAt = Utility.GetCurrentGameTime() + lockHours / 24.0
	RegisterForSingleUpdateGameTime(lockHours as Float)   ; replaces the failsafe until they're back
	lib.log("[pillory] spouse away for " + lockHours + " hours")
EndFunction

Function ComeBack()
	Actor sp = spouse
	If HoldHere() != hold && player.GetDistance(marker) > 3000.0
		; the pet got free and wandered off - the spouse just turns up again
		sp.MoveTo(player, 0.0, 0.0, 0.0)
		sp.Enable()
		Finish("the pet wasn't at the spot any more")
		Return
	EndIf
	; comes walking back from behind you
	Float a = marker.GetAngleZ()
	sp.MoveTo(marker, -900.0 * Math.Sin(a), -900.0 * Math.Cos(a), 0.0)
	sp.Enable(True)
	RegisterForSingleUpdateGameTime(3.0)       ; failsafe again
	SetPhase(6)
	Travel(player)
	RegisterForSingleUpdate(1.0)
EndFunction

; let the pet out (if the timed release hasn't already) and take the contraption away
Function Release()
	zadclibs z = Zadc()
	If z && furn && z.GetUser(furn) == player
		z.UnlockActor(player)
		Utility.Wait(1.0)
	EndIf
	If furn
		furn.Disable()
		furn.Delete()
		furn = None
	EndIf
	If dclHidden
		dclHidden.Enable()
		dclHidden = None
	EndIf
	If usedGag
		lib.rm.removeGag(usedGag)
		usedGag = None
	EndIf
EndFunction

Event OnUpdateGameTime()
	If phase == 5
		ComeBack()
	ElseIf running
		lib.warn("[pillory] failsafe - ending Time in the Pillory")
		Finish("failsafe")
	EndIf
EndEvent

Function onSlotLoadGame()
	If phase == 5 && Utility.GetCurrentGameTime() > returnAt + 0.05
		ComeBack()
	ElseIf phase != 0 && phase != 5
		RegisterForSingleUpdate(2.0)
	EndIf
EndFunction

Function Finish(String why)
	lib.log("[pillory] Time in the Pillory ends: " + why)
	pc_DealsQuest d = Deals()
	If phase == 2
		lib.endLeash()
	EndIf
	If spouse
		ActorUtil.RemovePackageOverride(spouse, TPackage())
		If spouse.IsDisabled()
			spouse.Enable()
		EndIf
		spouse.EvaluatePackage()
	EndIf
	Release()
	If marker
		marker.Disable()
		marker.Delete()
		marker = None
	EndIf
	If d
		If d.pc_DealTalkMode.GetValueInt() >= 12
			d.EndTalk()
		EndIf
		d.KennelBusy = False
	EndIf
	TQuest().Stop()
	phase = 0
	hold = -1
	spot = -1
	UnregisterForUpdate()
	eventDone()
	If em.eventRunning && StorageUtil.GetStringValue(None, "pc_eventName", "") == eventName
		lib.log("[pillory] event manager still busy with Time in the Pillory - releasing it")
		em.resetEventState(shortEvent)
	EndIf
EndFunction

; Clear stuck event (Debug page)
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
	String[] n = new String[8]
	n[1] = "intro talk"
	n[2] = "leading you to the spot"
	n[3] = "goodbye talk"
	n[4] = "walking off"
	n[5] = "shopping"
	n[6] = "coming back"
	n[7] = "last talk"
	String t = n[phase]
	If phase == 5
		Float left = (returnAt - Utility.GetCurrentGameTime()) * 24.0
		If left < 0.0
			left = 0.0
		EndIf
		t += " (" + (Math.Ceiling(left * 60.0) as String) + " min left)"
	EndIf
	Return t
EndFunction
