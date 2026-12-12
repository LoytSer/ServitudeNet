Scriptname pc_Jail extends Quest
{Mothra's Petplay - jail replacement (MCM > Jail).
 Two ways in:
  - a guard who adds one of Petplay's law bounties comes over to arrest you
    ("Stop right there!" - I submit / I'll pay my bounty / No.)
  - any guard: "I want to turn myself in." (while you have a bounty in that hold)
 Submitting picks an outcome from the ones enabled on the Jail page:
  - the vanilla prison (Faction.SendPlayerToJail)
  - the town pillory: locked in a Devious Devices pillory on one of the town's
    pillory spots for a time based on the bounty (timed release), bounty cleared
  - the town's public whore (Public Whore), bounty cleared
 Vanilla's own "Stop right there, criminal scum" arrests are not changed (that
 would need edits to Skyrim.esm's guard dialogue).}

Int arrestHold = -1
Actor arrester = None
Float arrestStart = 0.0
Int bountyHere = 0

; pillory sentence
Int pilHold = -1
Int pilSpot = -1
ObjectReference pilMarker = None
ObjectReference pilFurn = None
ObjectReference pilDcl = None
Float pilUntil = 0.0

; ---------------------------------------------------------------------------
; Forms
; ---------------------------------------------------------------------------
pc_SpouseMCM Function MCM()
	Return Game.GetFormFromFile(0x00199B44, "MothrasPetplay.esp") as pc_SpouseMCM
EndFunction

pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

GlobalVariable Function G(Int id)
	Return Game.GetFormFromFile(id, "MothrasPetplay.esp") as GlobalVariable
EndFunction

Package Function ArrestFG()
	Return Game.GetFormFromFile(0x00199BF7, "MothrasPetplay.esp") as Package
EndFunction

Actor Function Player()
	Return Game.GetPlayer()
EndFunction

Faction Function CrimeFaction(Int h)
	Return Game.GetFormFromFile(Deals().CrimeFactionId(h), "Skyrim.esm") as Faction
EndFunction

Int Function Bounty(Int h)
	If h < 0
		Return 0
	EndIf
	Faction f = CrimeFaction(h)
	Return f.GetCrimeGold()
EndFunction

Bool Function PWInstalled()
	Return Game.GetModByName("Public Whore.esp") != 255
EndFunction

; our hold order -> Public Whore's (Dawnstar, Falkreath, Markarth, Morthal, Riften, Solitude, Whiterun, Windhelm, Winterhold)
Int Function PWIndex(Int h)
	Int[] m = new Int[9]
	m[0] = 5
	m[1] = 6
	m[2] = 2
	m[3] = 4
	m[4] = 7
	m[5] = 0
	m[6] = 1
	m[7] = 3
	m[8] = 8
	Return m[h]
EndFunction

Bool Function IsPublicWhoreIn(Int h)
	Keyword k = Game.GetFormFromFile(0x065E63, "Public Whore.esp") as Keyword
	Location l = (Game.GetFormFromFile(0x00199BB8, "MothrasPetplay.esp") as FormList).GetAt(h) as Location
	Return k && l && (l.GetKeywordData(k) as Int) == 2
EndFunction

; ---------------------------------------------------------------------------
; Status kept for the dialogue conditions (called every few seconds by the law loop)
; ---------------------------------------------------------------------------
Function UpdateBounty(Int h)
	pc_SpouseMCM m = MCM()
	G(0x00199BEC).SetValue((m && m.JailReplace) as Float)       ; pc_JailOn
	bountyHere = Bounty(h)
EndFunction

; ---------------------------------------------------------------------------
; A guard comes to arrest you (after adding a law bounty). True = arrest started.
; ---------------------------------------------------------------------------
Bool Function ArrestOnCrime(Actor guard, Int h)
	pc_SpouseMCM m = MCM()
	If !m || !m.JailReplace || !guard || arrester || pilFurn
		Return False
	EndIf
	Return Arrest(guard, h)
EndFunction

Bool Function Arrest(Actor guard, Int h)
	If h < 0 || !guard || guard.IsDead() || guard.IsInCombat()
		Return False
	EndIf
	arrestHold = h
	arrester = guard
	arrestStart = Utility.GetCurrentRealTime()
	Int b = Bounty(h)
	G(0x00199BED).SetValue((b > 0 && Player().GetItemCount(Game.GetForm(0x0000000F)) >= b) as Float)   ; pc_JailCanPay
	G(0x00199BEB).SetValue(1.0)                                                                       ; pc_JailLine
	ActorUtil.AddPackageOverride(guard, ArrestFG(), 100)
	guard.EvaluatePackage()
	Deals().lib.log("[jail] " + guard.GetDisplayName() + " comes to arrest you (" + b + " gold in " + Deals().JarlSlot().HoldName(h) + ")")
	Return True
EndFunction

Function EndArrest()
	G(0x00199BEB).SetValue(0.0)
	If arrester
		ActorUtil.RemovePackageOverride(arrester, ArrestFG())
		arrester.EvaluatePackage()
	EndIf
	arrester = None
EndFunction

Bool Function Busy()
	Return arrester != None || pilFurn != None
EndFunction

; called every few seconds by pc_DealEvent
Function Watch()
	UpdateAnyBounty()
	If arrester
		Float now = Utility.GetCurrentRealTime()
		If UI.IsMenuOpen("Dialogue Menu") || Utility.IsInMenuMode()
			arrestStart = now
		ElseIf arrester.IsDead() || arrester.IsInCombat() || now - arrestStart > 45.0 || arrester.GetDistance(Player()) > 4000.0
			Deals().lib.log("[jail] the arrest never happened - dropped")
			EndArrest()
		EndIf
	EndIf
	If pilFurn && Utility.GetCurrentGameTime() >= pilUntil
		EndPillory("time served")
	EndIf
EndFunction

; ---- dialogue fragments ----
Function SaidSubmit(Actor guard)
	Int h = arrestHold
	EndArrest()
	Submit(guard, h)
EndFunction

Function SaidTurnIn(Actor guard)
	Int h = HoldOfGuard(guard)
	If h < 0
		h = Deals().JarlSlot().HoldHere()
	EndIf
	If h >= 0 && Bounty(h) <= 0
		Debug.Notification(guard.GetDisplayName() + ": You don't have a bounty in this hold.")
		Return
	EndIf
	Submit(guard, h)
EndFunction

; which hold a guard serves (by his crime faction), -1 = none of the nine
Int Function HoldOfGuard(Actor guard)
	If !guard
		Return -1
	EndIf
	Int i = 0
	While i < 9
		If guard.IsInFaction(CrimeFaction(i))
			Return i
		EndIf
		i += 1
	EndWhile
	Return -1
EndFunction

; any bounty in any of the nine holds (for the "turn myself in" line - works outside the walls too)
Function UpdateAnyBounty()
	Int i = 0
	Bool any = False
	While i < 9 && !any
		any = Bounty(i) > 0
		i += 1
	EndWhile
	G(0x00199C02).SetValue(any as Float)
	pc_SpouseMCM m = MCM()
	G(0x00199BEC).SetValue((m && m.JailReplace) as Float)
EndFunction

Function SaidPay(Actor guard)
	Int h = arrestHold
	EndArrest()
	If h >= 0
		CrimeFaction(h).PlayerPayCrimeGold(True, False)
		Deals().lib.log("[jail] bounty paid")
	EndIf
EndFunction

Function SaidRefuse(Actor guard)
	EndArrest()
	If guard
		guard.StartCombat(Player())
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; Submitting: pick and run an outcome
; ---------------------------------------------------------------------------
Function Submit(Actor guard, Int h)
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 40
		Utility.WaitMenuMode(0.25)
		waited += 1
	EndWhile
	Utility.Wait(0.5)
	If h < 0
		Debug.Notification("You're not in a hold capital.")
		Return
	EndIf
	pc_SpouseMCM m = MCM()
	Int b = Bounty(h)
	Int mask = 0
	If m.JailAllowVanilla
		mask += 1
	EndIf
	If m.JailAllowPillory && Deals().PillorySlot().Zadc()
		mask += 2
	EndIf
	If m.JailAllowWhore && PWInstalled() && !IsPublicWhoreIn(h)
		mask += 4
	EndIf
	If mask == 0
		mask = 1                                   ; nothing usable: the prison
	EndIf
	Int pick = 0
	If m.JailChoose == 0
		pick = Ask(mask)
	ElseIf m.JailChoose == 1
		pick = ByBounty(mask, b, m)
	Else
		pick = RandomOutcome(mask)
	EndIf
	Deals().lib.log("[jail] submitted in " + Deals().JarlSlot().HoldName(h) + ", bounty " + b + ", outcome " + pick)
	pc_Owner ow = Game.GetFormFromFile(0x00199C27, "MothrasPetplay.esp") as pc_Owner
	If ow
		ow.Offense("arrested", 2)
	EndIf
	If pick == 2
		Pillory(h, b, m)
	ElseIf pick == 4
		PublicWhore(h)
	Else
		Prison(h)
	EndIf
EndFunction

; outcome bits: 1 prison, 2 pillory, 4 public whore
Int Function Ask(Int mask)
	Message msg = Game.GetFormFromFile(0x00199BFB + mask - 1, "MothrasPetplay.esp") as Message
	Int btn = msg.Show()
	Int bit = 1
	Int seen = 0
	While bit <= 4
		If Math.LogicalAnd(mask, bit)
			If seen == btn
				Return bit
			EndIf
			seen += 1
		EndIf
		bit *= 2
	EndWhile
	Return FirstOf(mask)
EndFunction

Int Function FirstOf(Int mask)
	If Math.LogicalAnd(mask, 2)
		Return 2
	ElseIf Math.LogicalAnd(mask, 4)
		Return 4
	EndIf
	Return 1
EndFunction

Int Function RandomOutcome(Int mask)
	Int[] o = new Int[3]
	Int n = 0
	Int bit = 1
	While bit <= 4
		If Math.LogicalAnd(mask, bit)
			o[n] = bit
			n += 1
		EndIf
		bit *= 2
	EndWhile
	Return o[Utility.RandomInt(0, n - 1)]
EndFunction

; below "public whore from": pillory; from it: public whore; from "prison from": prison.
; A disabled outcome falls back to the next milder enabled one, then any enabled one.
Int Function ByBounty(Int mask, Int b, pc_SpouseMCM m)
	Int want = 2
	If b >= m.JailPrisonAt
		want = 1
	ElseIf b >= m.JailWhoreAt
		want = 4
	EndIf
	If Math.LogicalAnd(mask, want)
		Return want
	ElseIf want == 1 && Math.LogicalAnd(mask, 4)
		Return 4
	ElseIf want != 2 && Math.LogicalAnd(mask, 2)
		Return 2
	EndIf
	Return FirstOf(mask)
EndFunction

Function Prison(Int h)
	CrimeFaction(h).SendPlayerToJail(True, True)
EndFunction

Function ClearBounty(Int h)
	Faction f = CrimeFaction(h)
	f.SetCrimeGold(0)
	f.SetCrimeGoldViolent(0)
	Player().StopCombatAlarm()
EndFunction

Function PublicWhore(Int h)
	ClearBounty(h)
	Int e = ModEvent.Create("PW_MakePublicWhoreSelfCont")      ; Public Whore's own arrest + intro
	ModEvent.PushInt(e, PWIndex(h))
	ModEvent.PushBool(e, False)
	ModEvent.Send(e)
	Deals().lib.log("[jail] handed over to Public Whore (" + PWIndex(h) + ")")
EndFunction

; ---------------------------------------------------------------------------
; The pillory sentence
; ---------------------------------------------------------------------------
Function Pillory(Int h, Int b, pc_SpouseMCM m)
	ppc_customEvent08 ps = Deals().PillorySlot()
	zadclibs z = ps.Zadc()
	If !z
		Prison(h)
		Return
	EndIf
	Int first = ps.SpotFirst(h)
	Int cnt = ps.SpotCount(h)
	Int s = first + Utility.RandomInt(0, cnt - 1)
	Int tries = cnt
	While tries > 0 && ps.DclBusy(s)
		s = first + ((s - first + 1) % cnt)
		tries -= 1
	EndWhile
	If tries == 0
		Debug.Notification("The pillory is taken. You're going to prison instead.")
		Prison(h)
		Return
	EndIf
	Float hrs = (b / 100.0) * m.JailHoursPer100
	If hrs < 1.0
		hrs = 1.0
	ElseIf hrs > m.JailMaxHours
		hrs = m.JailMaxHours
	EndIf
	Int hours = Math.Ceiling(hrs)
	Actor pl = Player()
	ClearBounty(h)
	Game.DisablePlayerControls()
	FadeOut()
	; into the town (you may have been arrested indoors), then to the pillory spot
	ObjectReference hallDoor = (Game.GetFormFromFile(0x00199BB9, "MothrasPetplay.esp") as FormList).GetAt(h) as ObjectReference
	; (the spots are in the city's own worldspace - outside the walls you'd land in the
	; distant view of the city)
	If hallDoor && (pl.IsInInterior() || pl.GetWorldSpace() != hallDoor.GetWorldSpace())
		pl.MoveTo(hallDoor)
		Utility.Wait(2.0)
	EndIf
	pilMarker = pl.PlaceAtMe(Game.GetFormFromFile(0x00000034, "Skyrim.esm"), 1, False, True)
	pilMarker.SetPosition(ps.SpotValue(s, 0), ps.SpotValue(s, 1), ps.SpotValue(s, 2))
	pilMarker.SetAngle(0.0, 0.0, ps.SpotValue(s, 3))
	pilMarker.Enable()
	pl.MoveTo(pilMarker)
	Utility.Wait(1.0)
	ObjectReference dcl = ps.DclRef(s)
	If dcl && !dcl.IsDisabled() && z.GetUser(dcl) == None
		dcl.Disable()
		pilDcl = dcl
	EndIf
	Int[] ids = new Int[2]
	ids[0] = 0x00D997       ; zadc_Pillory
	ids[1] = 0x007EF5       ; zadc_Pillory2
	Activator a = Game.GetFormFromFile(ids[Utility.RandomInt(0, 1)], "Devious Devices - Contraptions.esm") as Activator
	pilFurn = z.BobTheBuilder(a, pilMarker)
	zadcFurnitureScript fs = pilFurn as zadcFurnitureScript
	If fs
		fs.DestroyOnRemove = True
		fs.AllowRewardonEscape = False
		fs.DestroyKey = True
	EndIf
	Game.EnablePlayerControls()
	FadeIn()
	If !pilFurn || !z.LockActor(pl, pilFurn)
		Deals().lib.warn("[jail] couldn't lock you in the pillory - prison instead")
		EndPillory("failed")
		Prison(h)
		Return
	EndIf
	z.SetTimedRelease(pilFurn, hours, True)
	pilHold = h
	pilSpot = s
	pilUntil = Utility.GetCurrentGameTime() + hours / 24.0
	ppc_customEvent09 js = Deals().JarlSlot()
	String petNote = ""
	If !js.IsPetIn(h)
		js.SetRegistered(h, True)          ; a pilloried criminal is no person here any more
		petNote = "\n\nThe court has entered you in its register: in " + js.HoldName(h) + " you are now a Pet."
		Deals().lib.log("[jail] pillory sentence: registered as a Pet in " + js.HoldName(h))
	EndIf
	Debug.MessageBox("For your crimes against " + js.HoldName(h) + " you are sentenced to " + hours + " hours in the town pillory.\n\nYour bounty is cleared." + petNote)
	Deals().lib.log("[jail] pillory for " + hours + " h")
EndFunction

Function FadeOut()
	Game.FadeOutGame(True, True, 0.0, 1.0)
	Utility.Wait(1.0)
EndFunction

Function FadeIn()
	Game.FadeOutGame(False, True, 0.5, 1.0)
EndFunction

Function EndPillory(String why)
	ppc_customEvent08 ps = Deals().PillorySlot()
	zadclibs z = ps.Zadc()
	Actor pl = Player()
	If z && pilFurn && z.GetUser(pilFurn) == pl
		z.UnlockActor(pl)
		Utility.Wait(1.0)
	EndIf
	If pilFurn
		pilFurn.Disable()
		pilFurn.Delete()
	EndIf
	pilFurn = None
	If pilMarker
		pilMarker.Disable()
		pilMarker.Delete()
	EndIf
	pilMarker = None
	If pilDcl
		pilDcl.Enable()
	EndIf
	pilDcl = None
	If why == "time served"
		Debug.Notification("You have served your time in the pillory.")
	EndIf
	Deals().lib.log("[jail] pillory over: " + why)
	pilHold = -1
	pilSpot = -1
EndFunction

; Debug / Clear stuck event
Function ForceEnd()
	EndArrest()
	If pilFurn || pilMarker
		EndPillory("cleared")
	EndIf
EndFunction

String Function StatusText()
	If pilFurn
		Float left = (pilUntil - Utility.GetCurrentGameTime()) * 24.0
		If left < 0.0
			left = 0.0
		EndIf
		Return "in the pillory (" + (Math.Ceiling(left * 60.0) as String) + " min left)"
	ElseIf arrester
		Return "a guard is coming to arrest you"
	EndIf
	pc_SpouseMCM m = MCM()
	If !m || !m.JailReplace
		Return "off"
	EndIf
	Return "on - bounty here " + bountyHere + " gold"
EndFunction
