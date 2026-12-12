Scriptname ppc_customEvent10 extends ppc_eventSlot
{Mothra's Petplay - Time in the Kennel (custom event slot 10).
 In Whiterun, Solitude, Markarth, Windhelm or Riften, any time of day: the spouse
 has errands to run, walks the pet to the city's kennel and past the gate, says
 goodbye and leaves. The gate locks behind them. Two game hours later they come
 back, unlock the gate and praise the pet.
 Dialogue: pc_DealTalk modes 8 / 9 / 10 (force greets run by pc_DealsQuest).}

; phases
;  0 idle
;  1 intro talk ("I need to stop by the temple...")
;  2 spouse walks to the kennel's outside door
;  3 spouse went in, waiting for the pet to follow
;  4 spouse leads the pet past the gate
;  5 goodbye talk ("Okay, be a good girl for me.")
;  6 spouse walks out through the gate, gate locks behind them
;  7 away for two game hours
;  8 spouse back, walking to the gate
;  9 last talk ("I'm so proud of you, darling!")
Int phase = 0
Int city = -1
Float phaseStart = 0.0
Bool nudged = False
Bool gateLocked = False
Bool spouseHidden = False
Float returnAt = 0.0
Bool walkChain = False      ; LeashFramework chain on the walk in
Float lastChainTry = 0.0

; ---------------------------------------------------------------------------
; Slot settings
; ---------------------------------------------------------------------------
Bool Function isSlotUsed()
	Return True
EndFunction

Function describe()
	eventName = "Time in the Kennel"
	shortEvent = True
	infoText = "In Whiterun, Solitude, Markarth, Windhelm or Riften, any time of day: your spouse has errands to run and leaves you locked in the city's kennel for two hours."
	adultery = False
EndFunction

Int Function defaultWeight()
	Return 40
EndFunction

Float Function failsafeHours()
	Return 6.0
EndFunction

; ---------------------------------------------------------------------------
; Forms (looked up by id so old saves never miss a property)
; ---------------------------------------------------------------------------
pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

Quest Function KQuest()
	Return Game.GetFormFromFile(0x00199B98, "MothrasPetplay.esp") as Quest
EndFunction

Package Function KPackage()
	Return Game.GetFormFromFile(0x00199B99, "MothrasPetplay.esp") as Package
EndFunction

; 0 gates, 1 marker past the gate, 2 marker in front of the gate, 3 inside doors,
; 4 outside doors, 5 city worldspaces, 6 kennel cells - one entry per city, same order
FormList Function KList(Int n)
	Return Game.GetFormFromFile(0x00199BA0 + n, "MothrasPetplay.esp") as FormList
EndFunction

ObjectReference Function KRef(Int n)
	Return KList(n).GetAt(city) as ObjectReference
EndFunction

Cell Function KCell()
	Return KList(6).GetAt(city) as Cell
EndFunction

; which kennel city the player is standing in (outdoors), -1 = none
Int Function CityHere()
	If player.IsInInterior()
		Return -1
	EndIf
	WorldSpace w = player.GetWorldSpace()
	FormList l = KList(5)
	Int i = l.GetSize()
	While i > 0
		i -= 1
		If l.GetAt(i) == w
			Return i
		EndIf
	EndWhile
	Return -1
EndFunction

Bool Function InKennel()
	Return city >= 0 && player.GetParentCell() == KCell()
EndFunction

; ---------------------------------------------------------------------------
; Triggers
; ---------------------------------------------------------------------------
Bool Function CanStart()
	If phase != 0 || !spouse || spouse.IsDead() || spouse.IsDisabled()
		Return False
	ElseIf player.IsInCombat() || spouse.IsInCombat() || player.IsOnMount()
		Return False
	ElseIf CityHere() < 0 || !em.isSpouseNearby()
		Return False
	EndIf
	pc_DealsQuest d = Deals()
	Return d && d.pc_DealTalkMode.GetValueInt() == 0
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
	city = CityHere()
	If city < 0 || !spouse
		eventDone()
		Return
	EndIf
	lib.log("[kennel] Time in the Kennel starts, city " + city)
	nudged = False
	gateLocked = False
	spouseHidden = False
	KQuest().Start()
	Deals().KennelBusy = True
	SetPhase(1)
	Deals().StartTalk(8)
	RegisterForSingleUpdate(1.0)
EndFunction

; Debug page: start right now. target -1 = where the player is, 0-4 = take the
; player (and spouse) to that city's kennel street first. "" = started.
String Function DebugStart(Int target)
	If phase != 0
		Return "it is already running"
	ElseIf !spouse || spouse.IsDead()
		Return "no spouse"
	ElseIf em.eventRunning
		Return "another event is running (" + StorageUtil.GetStringValue(None, "pc_eventName", "unknown") + "). Use Clear stuck event if nothing is happening"
	ElseIf Deals().pc_DealTalkMode.GetValueInt() != 0
		Return "your spouse is in the middle of another talk"
	ElseIf player.IsInCombat()
		Return "you are in combat"
	EndIf
	If spouse.IsDisabled()
		spouse.Enable()
	EndIf
	If target >= 0
		city = target
		; into the kennel, then out through its door: lands you on the street in front of it
		player.MoveTo(KRef(1))
		Utility.Wait(1.0)
		KRef(3).Activate(player)
		Utility.Wait(2.0)
		city = -1
	EndIf
	If CityHere() < 0
		Return "you're not outdoors in Whiterun, Solitude, Markarth, Windhelm or Riften. Pick a city to be taken there"
	EndIf
	If target >= 0 || !em.isSpouseNearby() || spouse.GetDistance(player) > 2000.0
		Float a = player.GetAngleZ()
		spouse.MoveTo(player, -150.0 * Math.Sin(a), -150.0 * Math.Cos(a), 0.0)
		Utility.Wait(0.5)
	EndIf
	lib.log("[kennel] debug start")
	prepare()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	eventStart()
	execute()
	Return ""
EndFunction

Function SetPhase(Int p)
	phase = p
	phaseStart = Utility.GetCurrentRealTime()
EndFunction

Int Function TalkMode()
	If phase == 1
		Return 8
	ElseIf phase == 5
		Return 9
	EndIf
	Return 10
EndFunction

Function Travel(ObjectReference target)
	(KQuest().GetAlias(0) as ReferenceAlias).ForceRefTo(target)
	ActorUtil.AddPackageOverride(spouse, KPackage(), 100)
	spouse.EvaluatePackage()
EndFunction

Function StopTravel()
	If spouse
		ActorUtil.RemovePackageOverride(spouse, KPackage())
		spouse.EvaluatePackage()
	EndIf
EndFunction

Function OpenGate()
	ObjectReference g = KRef(0)
	g.Lock(False)
	g.SetOpen(True)
	gateLocked = False
EndFunction

Function LockGate()
	ObjectReference g = KRef(0)
	g.SetOpen(False)
	g.SetLockLevel(255)          ; needs a key - no lockpicking out
	g.Lock(True)
	gateLocked = True
EndFunction

; ---- called by pc_DealsQuest when a talk line was said ----
Function TalkStep(Int stepDone)
	If stepDone == 1 && phase == 1
		SetPhase(2)
		Travel(KRef(4))                       ; to the kennel's outside door
		walkChain = Deals().ChainLeash(spouse, False)   ; on the leash, if LeashFramework is installed
	ElseIf stepDone == 2 && phase == 5
		SetPhase(6)
		Travel(KRef(2))                       ; back out past the gate
	ElseIf stepDone == 3 && phase == 9
		Finish("done")
		Return
	EndIf
	RegisterForSingleUpdate(1.0)
EndFunction

; ---- a force greet never happened ----
Function TalkFailed(Int mode)
	String who = spouse.GetDisplayName()
	If mode == 8
		Finish("the spouse never came to talk")
	ElseIf mode == 9
		Debug.Notification(who + ": Okay, be a good girl for me.")
		TalkStep(2)
	Else
		Debug.Notification(who + ": I'm so proud of you, darling!")
		TalkStep(3)
	EndIf
EndFunction

Event OnUpdate()
	If phase == 0 || phase == 7
		Return
	EndIf
	Step()
	If phase != 0 && phase != 7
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
	If phase == 1 || phase == 5 || phase == 9
		If d.pc_DealTalkMode.GetValueInt() == 0     ; dropped (game loaded) - ask again
			d.StartTalk(TalkMode())
		EndIf
		Return
	EndIf
	Float now = Utility.GetCurrentRealTime()
	If Utility.IsInMenuMode() || player.IsInCombat() || sp.IsInCombat()
		phaseStart = now
		If walkChain && (player.IsInCombat() || sp.IsInCombat()) && d.ChainIsOn(sp)
			d.ChainOff(sp)                     ; not in a fight
		EndIf
		Return
	EndIf
	If walkChain && (phase == 2 || phase == 4) && now - lastChainTry > 10.0 && !d.ChainIsOn(sp) && sp.GetParentCell() == player.GetParentCell()
		lastChainTry = now
		d.ChainLeash(sp, False)                ; back on (after a fight or a game load)
	EndIf

	If phase == 2
		If InKennel()                          ; the pet went in first
			EnterKennel()
		ElseIf CityHere() != city
			Finish("the pet left the city")
		ElseIf sp.GetDistance(KRef(4)) < 300.0 || now - phaseStart > 240.0
			StopTravel()
			If walkChain && player.GetDistance(sp) < 600.0
				; on the leash: in you both go
				d.ChainOff(sp)
				sp.MoveTo(KRef(2))
				SetPhase(3)
				KRef(4).Activate(player)
			Else
				sp.MoveTo(KRef(2))             ; through the door (NPCs can't path into the kennel)
				Debug.Notification(sp.GetDisplayName() + " goes into the kennel. Follow.")
				SetPhase(3)
			EndIf
		EndIf

	ElseIf phase == 3
		If InKennel()
			EnterKennel()
		ElseIf CityHere() != city
			sp.MoveTo(KRef(4))
			Finish("the pet left the city")
		ElseIf !nudged && now - phaseStart > 90.0
			nudged = True
			Debug.Notification(sp.GetDisplayName() + " is waiting for you inside the kennel.")
		EndIf

	ElseIf phase == 4
		ObjectReference past = KRef(1)
		If !InKennel()
			Finish("the pet left the kennel")
		ElseIf sp.GetDistance(past) < 200.0 && player.GetDistance(past) < 450.0
			StopTravel()
			If walkChain
				d.ChainOff(sp)                 ; unclipped
				walkChain = False
			EndIf
			SetPhase(5)
			d.StartTalk(9)
		ElseIf now - phaseStart > 90.0 && sp.GetDistance(past) > 200.0
			sp.MoveTo(past)
			phaseStart = now
		EndIf

	ElseIf phase == 6
		ObjectReference front = KRef(2)
		ObjectReference g = KRef(0)
		Float span = front.GetDistance(g)
		If !gateLocked && (sp.GetDistance(front) < span - 60.0 || now - phaseStart > 30.0)
			If InKennel() && player.GetDistance(front) < span
				player.MoveTo(KRef(1))         ; the pet stays on the inside
			EndIf
			LockGate()
			phaseStart = now
		ElseIf gateLocked && (sp.GetDistance(front) < 200.0 || now - phaseStart > 20.0)
			SendAway()
		EndIf

	ElseIf phase == 8
		If sp.GetDistance(KRef(0)) < 250.0 || now - phaseStart > 60.0
			OpenGate()
			StopTravel()
			SetPhase(9)
			d.StartTalk(10)
		EndIf
	EndIf
EndFunction

Function EnterKennel()
	If walkChain
		Float a = player.GetAngleZ()
		spouse.MoveTo(player, 120.0 * Math.Sin(a), 120.0 * Math.Cos(a), 0.0)    ; right in front of you
	ElseIf spouse.GetParentCell() != KCell()
		spouse.MoveTo(KRef(2))
	EndIf
	OpenGate()
	Travel(KRef(1))                            ; lead the pet down past the gate
	If walkChain
		Utility.Wait(0.5)
		walkChain = Deals().ChainLeash(spouse, False)
	EndIf
	SetPhase(4)
EndFunction

Function SendAway()
	StopTravel()
	spouse.Disable(True)
	spouseHidden = True
	SetPhase(7)
	returnAt = Utility.GetCurrentGameTime() + 2.0 / 24.0
	RegisterForSingleUpdateGameTime(2.0)       ; replaces the failsafe until they're back
	lib.log("[kennel] spouse away for two hours")
EndFunction

Function ComeBack()
	Actor sp = spouse
	If !InKennel()
		; the pet got out somehow - the spouse just turns up again outside
		sp.MoveTo(KRef(4))
		sp.Enable()
		spouseHidden = False
		OpenGate()
		Finish("the pet wasn't in the kennel any more")
		Return
	EndIf
	sp.MoveTo(KRef(2))
	sp.Enable(True)
	spouseHidden = False
	RegisterForSingleUpdateGameTime(3.0)       ; failsafe again
	SetPhase(8)
	Travel(KRef(0))
	RegisterForSingleUpdate(1.0)
EndFunction

Event OnUpdateGameTime()
	If phase == 7
		ComeBack()
	ElseIf running
		lib.warn("[kennel] failsafe - ending Time in the Kennel")
		Finish("failsafe")
	EndIf
EndEvent

Function onSlotLoadGame()
	lastChainTry = 0.0
	If phase == 7 && Utility.GetCurrentGameTime() > returnAt + 0.05
		ComeBack()
	ElseIf phase != 0 && phase != 7
		RegisterForSingleUpdate(2.0)
	EndIf
EndFunction

Function Finish(String why)
	lib.log("[kennel] Time in the Kennel ends: " + why)
	pc_DealsQuest d = Deals()
	If walkChain && d && spouse
		d.ChainOff(spouse)
	EndIf
	walkChain = False
	If spouse
		ActorUtil.RemovePackageOverride(spouse, KPackage())
		If spouseHidden || spouse.IsDisabled()
			spouse.Enable()
		EndIf
		spouse.EvaluatePackage()
	EndIf
	spouseHidden = False
	If city >= 0 && gateLocked
		OpenGate()
	EndIf
	If d
		If d.pc_DealTalkMode.GetValueInt() >= 8
			d.EndTalk()
		EndIf
		d.KennelBusy = False
	EndIf
	KQuest().Stop()
	phase = 0
	city = -1
	UnregisterForUpdate()
	eventDone()
	; make sure the event manager really lets go (eventDone() does nothing if the slot
	; already thinks it's finished)
	If em.eventRunning && StorageUtil.GetStringValue(None, "pc_eventName", "") == eventName
		lib.log("[kennel] event manager still busy with Time in the Kennel - releasing it")
		em.resetEventState(shortEvent)
	EndIf
EndFunction

; Clear stuck event (Debug page): end it wherever it is and unlock every kennel gate
Function ForceEnd(String why)
	If phase != 0
		Finish(why)
	EndIf
	FormList g = KList(0)
	Int i = g.GetSize()
	While i > 0
		i -= 1
		ObjectReference r = g.GetAt(i) as ObjectReference
		If r
			r.Lock(False)
		EndIf
	EndWhile
	gateLocked = False
EndFunction

String Function StatusText()
	If phase == 0
		Return "not running"
	EndIf
	String[] n = new String[10]
	n[1] = "intro talk"
	n[2] = "walking to the kennel"
	n[3] = "waiting for you inside"
	n[4] = "leading you past the gate"
	n[5] = "goodbye talk"
	n[6] = "leaving, locking the gate"
	n[7] = "away"
	n[8] = "coming back"
	n[9] = "last talk"
	String t = n[phase]
	If phase == 7
		Float left = (returnAt - Utility.GetCurrentGameTime()) * 24.0
		If left < 0.0
			left = 0.0
		EndIf
		t += " (" + (Math.Ceiling(left * 60.0) as String) + " min left)"
	EndIf
	Return t
EndFunction
