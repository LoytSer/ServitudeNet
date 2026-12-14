Scriptname ppc_customEvent09 extends ppc_eventSlot
{Mothra's Petplay - Meeting with the Jarl (custom event slot 9).
 On entering a hold capital with the spouse (chance on the Registration MCM page),
 the spouse leashes the pet and walks to the Jarl's throne to announce them.
 Registered: "Yes, you are all set." Not registered: the pet is tied to a post
 beside the Thane (Public Whore) or the throne for an observation (Registration page: 1-12 h), then the spouse pays the 3000 gold
 fee and the hold's "Pet Registered" flag is set.
 Lines: pc_DealTalk mode 11 (force greet) and pc_JarlSay (Say, pc_JarlLine 1-9).

 PETPLAY-AI (MothrasPetplayAI): в AI-режиме визит к двору не запускается ни
 шансом JarlChance, ни вопросом первого визита - вместо этого владелец
 узнаёт о возможности (регистрация / коронация Crown Pet) через ModEvent
 "MPN_Court" и решает сам сценой "Meeting with the Jarl" (действие
 ServitudeNetScene -> мост -> MPN_Actions.VisitCourt,
 отложенный старт, дальнее зеркало DebugStart). Диалоговые просьбы питомца
 (pc_TIF_JarlRegister / pc_TIF_CrownAsk) работают как в ванили.}

; holds, same order as the form lists pc_JarlThrones / pc_JarlHalls / pc_JarlHolds
;  0 Solitude, 1 Whiterun, 2 Markarth, 3 Riften, 4 Windhelm,
;  5 Dawnstar, 6 Falkreath, 7 Morthal, 8 Winterhold
Int Property NUM_HOLDS = 9 AutoReadOnly

Int Property JarlChance = 30 Auto Hidden            ; % on entering a hold capital with the spouse
Int Property ObserveHours = 4 Auto Hidden          ; time on display at court (Registration page)
Bool Property ShowStory = True Auto Hidden           ; story text boxes between the steps
Bool Property ShowAsText = False Auto Hidden          ; also show the spouse/Jarl lines as notifications
Bool Property SkipRegistered = False Auto Hidden     ; True: no meeting where the pet is registered already
Int[] registered
Int[] asked                  ; 0 not asked yet, 1 wants to register, 2 declined

; phases
;  0 idle, 1 intro talk, 2 leash walk to the throne, 3 talking with the Jarl,
;  4 tied - spouse away, 5 spouse back - talking with the Jarl
Int phase = 0
Int hold = -1
Float phaseStart = 0.0
Actor jarl = None
ObjectReference pole = None
Armor usedGag = None
Bool spouseHidden = False
Float returnAt = 0.0
Int pendingHold = -1         ; arrived in the hold outside the walls: start once inside
Bool pendingMeet = False     ; the pet asked the Thane: start the meeting on the next update
Bool usingThane = False     ; talking to Public Whore's Thane instead of the Jarl
Bool startedLeash = False
Bool insideHall = False      ; through the hall doors, walking to the throne
Bool nudged = False
Bool crowning = False        ; this meeting is a Crown Pet coronation
Bool crowdOn = False

; ---------------------------------------------------------------------------
; Slot settings
; ---------------------------------------------------------------------------
Bool Function isSlotUsed()
	Return True
EndFunction

Function describe()
	eventName = "Meeting with the Jarl"
	shortEvent = False
	infoText = "On arriving in a hold capital your spouse walks you on the leash to the Jarl to announce you. If you aren't registered in that hold yet, you're tied beside the Thane (Public Whore) or the throne for an observation (4 hours by default) and your spouse pays the 3000 gold fee. Chance: Spouse MCM, Registration page."
	adultery = False
EndFunction

Int Function defaultWeight()
	Return 0          ; started by its own city-entry chance, not by Pet Project's roll
EndFunction

Float Function failsafeHours()
	Return 20.0
EndFunction

; Pet Project never picks it by itself - the Registration slider decides
Bool Function shouldTriggerPoll()
	Return False
EndFunction

; ---------------------------------------------------------------------------
; Forms
; ---------------------------------------------------------------------------
pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

GlobalVariable Function LineGlobal()
	Return Game.GetFormFromFile(0x00199BA9, "MothrasPetplay.esp") as GlobalVariable
EndFunction

Topic Function SayTopic()
	Return Game.GetFormFromFile(0x00199BAA, "MothrasPetplay.esp") as Topic
EndFunction

FormList Function JList(Int n)        ; 0 thrones, 1 halls (cells), 2 hold locations, 3 hall front doors, 4 their inside sides
	Return Game.GetFormFromFile(0x00199BB6 + n, "MothrasPetplay.esp") as FormList
EndFunction

ObjectReference Function Throne()
	Return JList(0).GetAt(hold) as ObjectReference
EndFunction

Cell Function Hall()
	Return JList(1).GetAt(hold) as Cell
EndFunction

Quest Function TravelQuest()          ; shared with Time in the Kennel (only one event runs at a time)
	Return Game.GetFormFromFile(0x00199B98, "MothrasPetplay.esp") as Quest
EndFunction

Package Function TravelPackage()
	Return Game.GetFormFromFile(0x00199B99, "MothrasPetplay.esp") as Package
EndFunction

; ---------------------------------------------------------------------------
; Registration
; ---------------------------------------------------------------------------
String Function HoldName(Int i)
	String[] n = new String[9]
	n[0] = "Solitude"
	n[1] = "Whiterun"
	n[2] = "Markarth"
	n[3] = "Riften"
	n[4] = "Windhelm"
	n[5] = "Dawnstar"
	n[6] = "Falkreath"
	n[7] = "Morthal"
	n[8] = "Winterhold"
	Return n[i]
EndFunction

String Function HoldInfo(Int i)
	String[] n = new String[9]
	n[0] = "The capital of Haafingar and of Skyrim, home to the Blue Palace and the Imperial Legion."
	n[1] = "The central hub and capital of Whiterun Hold, home to Dragonsreach."
	n[2] = "The ancient stone city of the Reach, home to Understone Keep."
	n[3] = "The capital of the Rift, with its docks, the lake, and the Ratway beneath."
	n[4] = "The capital of Eastmarch, an ancient snowy city near Morrowind, home to the Palace of the Kings."
	n[5] = "A northern port and capital of the Pale. The Jarl sits in the White Hall."
	n[6] = "A southern forest town and capital of Falkreath Hold. The Jarl sits in the Jarl's Longhouse."
	n[7] = "The quiet swamp capital of Hjaalmarch. The Jarl sits in Highmoon Hall."
	n[8] = "The cold cliffside city that lost most of itself to the sea, home to the College. The Jarl sits in the Jarl's Longhouse."
	Return n[i]
EndFunction

Function SetupArray()
	If !registered || registered.Length != NUM_HOLDS
		registered = new Int[9]
	EndIf
	If !asked || asked.Length != NUM_HOLDS
		asked = new Int[9]
	EndIf
EndFunction

; Pet Project's own "city fees done" (from A Long Day in the City) also counts
Int Function CityMask(Int i)
	If i > 4
		Return 0
	EndIf
	Location l = JList(2).GetAt(i) as Location
	Return lib.loc.getCityFromLoc(l)
EndFunction

GlobalVariable Function CityFeesDone()
	pp_eventADayInTheCityQuest q = Game.GetFormFromFile(0x0012F52E, "MothrasPetplay.esp") as pp_eventADayInTheCityQuest
	If q
		Return q.cityFeesDone
	EndIf
	Return None
EndFunction

Bool Function IsRegistered(Int i)
	SetupArray()
	If i < 0 || i >= NUM_HOLDS
		Return False
	ElseIf registered[i] == 1
		Return True
	EndIf
	Int m = CityMask(i)
	GlobalVariable g = CityFeesDone()
	Return m > 0 && g && Math.LogicalAnd(g.GetValueInt(), m) > 0
EndFunction

Function SetRegistered(Int i, Bool on)
	SetupArray()
	If i < 0 || i >= NUM_HOLDS
		Return
	EndIf
	registered[i] = on as Int
	If on
		asked[i] = 1
	EndIf
	Int m = CityMask(i)
	GlobalVariable g = CityFeesDone()
	If m > 0 && g
		If on
			g.SetValueInt(Math.LogicalOr(g.GetValueInt(), m))
		Else
			g.SetValueInt(Math.LogicalAnd(g.GetValueInt(), Math.LogicalNot(m)))
		EndIf
	EndIf
	UpdateRegistrar(HoldHere())
	PublishRegister()
EndFunction

; for other mods (A Pet's Training): StorageUtil pc_reg0..pc_reg8 = 1 where you are a
; registered Pet (0 Solitude, 1 Whiterun, 2 Markarth, 3 Riften, 4 Windhelm, 5 Dawnstar,
; 6 Falkreath, 7 Morthal, 8 Winterhold), pc_regCount = how many
Function PublishRegister()
	Int n = 0
	Int i = 0
	While i < NUM_HOLDS
		Int r = IsRegistered(i) as Int
		StorageUtil.SetIntValue(None, "pc_reg" + i, r)
		n += r
		i += 1
	EndWhile
	StorageUtil.SetIntValue(None, "pc_regCount", n)
EndFunction

; Registration page: forget the answer to the first-visit question
Function ResetAsked(Int i)
	SetupArray()
	asked[i] = 0
EndFunction

; the hold capital the player is in: the town/city itself, any building in it, or the Jarl's hall
Int Function HoldHere()
	Location l = player.GetCurrentLocation()
	Int h = HoldOf(l)
	Cell c = player.GetParentCell()
	Int i = 0
	While i < NUM_HOLDS && h < 0
		Location hl = JList(2).GetAt(i) as Location
		If (l && hl.IsChild(l)) || c == JList(1).GetAt(i) as Cell
			h = i
		EndIf
		i += 1
	EndWhile
	Return h
EndFunction

Int Function HoldOf(Location loc)
	If !loc
		Return -1
	EndIf
	; the town/city location itself or anything inside it (districts, markets, buildings)
	FormList l = JList(2)
	Int i = l.GetSize()
	While i > 0
		i -= 1
		Location hl = l.GetAt(i) as Location
		If hl == loc || hl.IsChild(loc)
			Return i
		EndIf
	EndWhile
	Return -1
EndFunction

; ---------------------------------------------------------------------------
; Trigger: pc_DealsQuest calls this on every location change
; ---------------------------------------------------------------------------
Function PlayerChangedLocation(Location oldLoc, Location newLoc)
	CheckPublicWhore()
	Int h = HoldOf(newLoc)
	If h < 0
		Return                  ; between holds: the last hold's licence rules stay
	EndIf
	If HoldOf(oldLoc) == h
		Return                  ; moving around inside the same city (districts, in and out of buildings)
	EndIf
	lib.log("[jarl] arrived in " + HoldName(h) + " (from " + oldLoc + " to " + newLoc + ")")
	UpdateRegistrar(h)
	If phase != 0 || !PetActive()
		Return
	EndIf
	If !InHallWorld(h)
		; e.g. the stables/bridge outside Windhelm's walls already count as Windhelm:
		; wait until you're through the gate
		lib.log("[jarl] outside the city walls of " + HoldName(h) + " - waiting until you're inside")
		pendingHold = h
		RegisterForSingleUpdate(3.0)
		Return
	EndIf
	Arrive(h)
EndFunction

; same worldspace as the hall's front door (inside the city walls), outdoors
Bool Function InHallWorld(Int h)
	ObjectReference front = JList(3).GetAt(h) as ObjectReference
	Return !player.IsInInterior() && player.GetWorldSpace() == front.GetWorldSpace()
EndFunction

Function Arrive(Int h)
	If phase != 0 || !PetActive()
		Return
	EndIf
	If player.IsInInterior()
		lib.log("[jarl] arrived indoors (fast travel?) - no meeting")
		Return
	EndIf
	SetupArray()
	Bool crownDue = CrownDue(h)
	; PETPLAY-AI: в AI-режиме визит к ярлу не запускается ни шансом, ни
	; вопросом первого визита - владелец узнаёт о возможности и решает сам
		; (сцена "Meeting with the Jarl", ServitudeNetScene). Отказ игрока (asked=2, ещё до AI-режима)
	; уважается - не дёргаем владельца понапрасну.
	If MPN_AIOn()
		If crownDue
			MPNNotifyCourt("crown")
		ElseIf !IsRegistered(h) && asked[h] != 2
			MPNNotifyCourt("register")
		EndIf
		Return
	EndIf
	Bool firstVisit = asked[h] == 0 && !IsRegistered(h)
	If firstVisit
		; the hard choice, once per hold
		Utility.Wait(1.5)
		Message m = Game.GetFormFromFile(0x00199BC1, "MothrasPetplay.esp") as Message
		Debug.Notification("You have arrived in " + HoldName(h) + ".")
		If m.Show() == 1
			asked[h] = 2
			lib.log("[jarl] not registering in " + HoldName(h))
			Debug.Notification("You are not registered as a pet in " + HoldName(h) + ". Normal licence rules apply here.")
			UpdateRegistrar(h)
			Return
		EndIf
		asked[h] = 1
	ElseIf asked[h] == 2
		Return                  ; declined here - only a talk with the Thane changes that
	ElseIf crownDue
		lib.log("[jarl] Crown Pet pledge due in " + HoldName(h))
	ElseIf SkipRegistered && IsRegistered(h)
		lib.log("[jarl] registered in " + HoldName(h) + " already - skipped")
		Return
	ElseIf JarlChance <= 0 || Utility.RandomInt(0, 99) >= JarlChance
		lib.log("[jarl] chance roll failed (" + JarlChance + "%)")
		Return
	EndIf
	; the spouse arrives a moment after you through the gate: give them a few seconds
	String why = "?"
	Int tries = 0
	While why != "" && tries < 8
		Utility.Wait(1.0)
		why = WhyNot(h)
		tries += 1
		If StringUtil.Find(why, "spouse isn't with you") < 0 && StringUtil.Find(why, "another talk") < 0 && StringUtil.Find(why, "combat") < 0
			tries = 99              ; anything else won't sort itself out
		EndIf
	EndWhile
	If why != ""
		lib.log("[jarl] no meeting in " + HoldName(h) + ": " + why)
		If firstVisit
			Debug.MessageBox("Your owner can't take you to the court right now (" + why + ").\n\nTalk to the " + RegistrarWord() + " of " + HoldName(h) + " with your owner beside you to register later.")
		EndIf
		Return
	EndIf
	crowning = crownDue
	Begin(h)
EndFunction

; ===========================================================================
; Registering by talking to the Thane (or Jarl) yourself
; ===========================================================================
String Function RegistrarWord()
	If Game.GetModByName("Public Whore.esp") != 255
		Return "Thane"
	EndIf
	Return "Jarl"
EndFunction

; who may take the request: this hold's Thane (Public Whore), else any Jarl (dialogue condition)
Function UpdateRegistrar(Int h)
	Faction rf = Game.GetFormFromFile(0x00199BC2, "MothrasPetplay.esp") as Faction
	GlobalVariable noPW = Game.GetFormFromFile(0x00199BC4, "MothrasPetplay.esp") as GlobalVariable
	GlobalVariable canReg = Game.GetFormFromFile(0x00199BC3, "MothrasPetplay.esp") as GlobalVariable
	noPW.SetValue((Game.GetModByName("Public Whore.esp") == 255) as Float)
	Actor t = FindThaneAnywhere(h)
	If t && !t.IsInFaction(rf)
		t.AddToFaction(rf)
	EndIf
	canReg.SetValue((h >= 0 && PetActive() && !IsRegistered(h) && phase == 0) as Float)
	GlobalVariable canCrown = Game.GetFormFromFile(0x001A082B, "MothrasPetplay.esp") as GlobalVariable
	If canCrown
		canCrown.SetValue((h >= 0 && PetActive() && phase == 0 && CrownPending(h) && crownState[h] != 0) as Float)
	EndIf
	; for the guards' greetings and the freedom topic
	(Game.GetFormFromFile(0x00199BD6, "MothrasPetplay.esp") as GlobalVariable).SetValue(IsPetIn(h) as Float)
	(Game.GetFormFromFile(0x00199BD7, "MothrasPetplay.esp") as GlobalVariable).SetValue(IsForced(h) as Float)
EndFunction

Actor Function FindThaneAnywhere(Int h)
	If h < 0 || Game.GetModByName("Public Whore.esp") == 255
		Return None
	EndIf
	Int[] ids = new Int[9]
	ids[0] = 0x00E02C
	ids[1] = 0x00AF49
	ids[2] = 0x00AF57
	ids[3] = 0x00E02D
	ids[4] = 0x00AF59
	ids[5] = 0x00E593
	ids[6] = 0x00AF58
	ids[7] = 0x00E594
	ids[8] = 0x00E02E
	Return Game.GetFormFromFile(ids[h], "Public Whore.esp") as Actor
EndFunction

; pc_TIF_JarlRegister: "I would like to register as a pet."
Function PlayerAsksToRegister(Actor official)
	Int h = HoldHere()
	If h < 0
		Return
	EndIf
	String why = WhyNot(h)
	If why != ""
		Debug.MessageBox("Not now: " + why + ".")
		Return
	EndIf
	SetupArray()
	asked[h] = 1
	crowning = False
	hold = h
	lib.log("[jarl] the pet asked " + official.GetDisplayName() + " to register in " + HoldName(h))
	prepare()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	eventStart()
	Deals().KennelBusy = True
	jarl = official
	usingThane = Game.GetModByName("Public Whore.esp") != 255 && official == FindThaneAnywhere(h)
	ThaneGlobal().SetValue(usingThane as Float)
	pole = None
	usedGag = None
	spouseHidden = False
	startedLeash = False
	insideHall = True
	SetPhase(3)
	pendingMeet = True
	RegisterForSingleUpdate(1.0)          ; out of the dialogue fragment first
EndFunction

; pc_TIF_CrownAsk: "I wish to pledge myself to this hold, as its Crown Pet."
Function PlayerAsksToCrown(Actor official)
	Int h = HoldHere()
	If h < 0 || !CrownPending(h)
		Return
	EndIf
	String why = WhyNot(h)
	If why != ""
		Debug.MessageBox("Not now: " + why + ".")
		Return
	EndIf
	SetupArray()
	crowning = True
	hold = h
	lib.log("[jarl] the pet asked " + official.GetDisplayName() + " to be crowned in " + HoldName(h))
	prepare()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	eventStart()
	Deals().KennelBusy = True
	jarl = official
	usingThane = Game.GetModByName("Public Whore.esp") != 255 && official == FindThaneAnywhere(h)
	ThaneGlobal().SetValue(usingThane as Float)
	pole = None
	usedGag = None
	spouseHidden = False
	startedLeash = False
	insideHall = True
	SetPhase(3)
	pendingMeet = True
	RegisterForSingleUpdate(1.0)
EndFunction

Bool Function PetActive()
	Return lib.marriage.IsRunning() && lib.marriage.GetStage() >= 200
EndFunction

; ===========================================================================
; Classes: in every hold capital with a Thane you are a Pet or a Person.
;   Pet    = registered with the court (or forced: Public Whore city whore there)
;   Person = everything else
; ===========================================================================
Bool Function IsPetIn(Int h)
	Return h >= 0 && IsRegistered(h)
EndFunction

String Function ClassName(Int h)
	If IsCrownPet(h)
		Return "Crown Pet"
	ElseIf IsPetIn(h)
		Return "Pet"
	EndIf
	Return "Person"
EndFunction

; what the Laws page shows for a hold
String Function LawsLabel(Int h)
	If IsCrownPet(h)
		Return "Crown Pet - nothing is a crime"
	EndIf
	Return ClassName(h) + " laws"
EndFunction

; ===========================================================================
; Crown Pet: Thane of the hold AND a Pet in its register. The third class - nothing
; in Mothra's Petplay's laws is a crime there. Thaneship is read from the vanilla
; FavorJarlsMakeFriends quest (set when the Jarl names you Thane, either side of the war).
; ===========================================================================
Bool Function IsThaneOf(Int h)
	FavorJarlsMakeFriendsScript f = Game.GetFormFromFile(0x00087E24, "Skyrim.esm") as FavorJarlsMakeFriendsScript
	If !f || h < 0
		Return False
	ElseIf h == 0
		Return f.HaafingarImpGetOutofJail > 0 || f.HaafingarSonsGetOutofJail > 0
	ElseIf h == 1
		Return f.WhiterunImpGetOutofJail > 0 || f.WhiterunSonsGetOutofJail > 0
	ElseIf h == 2
		Return f.ReachImpGetOutofJail > 0 || f.ReachSonsGetOutofJail > 0
	ElseIf h == 3
		Return f.RiftImpGetOutofJail > 0 || f.RiftSonsGetOutofJail > 0
	ElseIf h == 4
		Return f.EastmarchImpGetOutofJail > 0 || f.EastmarchSonsGetOutofJail > 0
	ElseIf h == 5
		Return f.PaleImpGetOutofJail > 0 || f.PaleSonsGetOutofJail > 0
	ElseIf h == 6
		Return f.FalkreathImpGetOutofJail > 0 || f.FalkreathSonsGetOutofJail > 0
	ElseIf h == 7
		Return f.HjaalmarchImpGetOutofJail > 0 || f.HjaalmarchSonsGetOutofJail > 0
	ElseIf h == 8
		Return f.WinterholdImpGetOutofJail > 0 || f.WinterholdSonsGetOutofJail > 0
	EndIf
	Return False
EndFunction

; Crown Pet: Thane + registered Pet is only the start. The owner suggests a word with the
; Thane (Jarl without Public Whore); the pet pledges itself at court, is put on display before
; the throne while a crowd gathers, and then the Thane pronounces it Crown Pet.
;   crownState: 0 not yet, 1 owner suggested it (pledge due), 2 crowned, 3 pledge refused
;   (then only by asking the Thane / Jarl yourself)
Int[] crownState

Function SetupCrown()
	If crownState && crownState.Length == 9
		Return
	EndIf
	crownState = new Int[9]
	Int i = 0
	While i < 9
		; saves from before the coronation: a hold already announced keeps its Crown Pet
		If crownSeen && crownSeen.Length == 9 && crownSeen[i] == 1 && IsPetIn(i) && IsThaneOf(i)
			crownState[i] = 2
		EndIf
		i += 1
	EndWhile
EndFunction

Bool Function IsCrownPet(Int h)
	If h < 0 || h >= 9
		Return False
	EndIf
	SetupCrown()
	Return crownState[h] == 2 && IsPetIn(h) && IsThaneOf(h)
EndFunction

; Thane and Pet there, not crowned yet
Bool Function CrownPending(Int h)
	If h < 0 || h >= 9
		Return False
	EndIf
	SetupCrown()
	Return crownState[h] != 2 && IsPetIn(h) && IsThaneOf(h)
EndFunction

; the owner will take you to court for it on arrival
Bool Function CrownDue(Int h)
	Return CrownPending(h) && crownState[h] == 1
EndFunction

String Function CrownTitle(Int h)
	Return "Crown Pet of " + HoldName(h)
EndFunction

Int[] crownSeen              ; 1 = the Crown Pet announcement was shown for that hold

; on arrival, on load and every 15 game minutes (with CheckPublicWhore)
Function CheckCrown()
	If !PetActive()
		Return
	EndIf
	If !crownSeen || crownSeen.Length != 9
		crownSeen = new Int[9]
	EndIf
	SetupCrown()
	Int i = 0
	While i < 9
		If crownState[i] == 0 && IsPetIn(i) && IsThaneOf(i) && spouse && em.isSpouseNearby() && phase == 0 && !Utility.IsInMenuMode()
			crownState[i] = 1
			crownSeen[i] = 1
			lib.log("[jarl] Crown Pet pledge due in " + HoldName(i))
			; PETPLAY-AI: без ванильного бокса - об идее коронации узнаёт
			; владелец (мост: DirectNarration + запись в ленту событий)
			If MPN_AIOn()
				MPNNotifyCourtHold("crownpending", HoldName(i))
			Else
				String o = spouse.GetDisplayName()
				Debug.MessageBox(o + " turns your Thane's seal of " + HoldName(i) + " over in their fingers, then taps the line in the court's register where your name is written as a pet.\n\n\"Thane of " + HoldName(i) + "... and my registered pet. Do you know what that makes you? Nothing - not yet. But it could make you the Crown's own.\"\n\n\"We should speak with the " + RegistrarWord() + " of " + HoldName(i) + ".\"")
				Debug.Notification("Next time you're in " + HoldName(i) + " together, your owner takes you to court - or ask the " + RegistrarWord() + " yourself.")
			EndIf
		EndIf
		i += 1
	EndWhile
EndFunction

Int[] forced                 ; 1 = made a Pet there by Public Whore (city whore of that hold)

Bool Function IsForced(Int h)
	Return forced && h >= 0 && h < forced.Length && forced[h] == 1
EndFunction

; Public Whore: being declared a hold's city whore makes you a Pet in that hold at
; once. Public Whore keeps each hold's status as keyword data on the city's location
; (PW_TrackerScript.SetStatus: keyword PW_Status, 2 = public whore). Checked on
; arrival and every 15 game minutes (pc_DealsQuest heartbeat).
Function CheckPublicWhore()
	CheckCrown()
	PublishRegister()
	If Game.GetModByName("Public Whore.esp") == 255
		Return
	EndIf
	If !forced || forced.Length != 9
		forced = new Int[9]
	EndIf
	Keyword pwStatus = Game.GetFormFromFile(0x065E63, "Public Whore.esp") as Keyword
	If !pwStatus
		Return
	EndIf
	Int i = 0
	While i < 9
		Location hl = JList(2).GetAt(i) as Location
		Bool whore = hl && (hl.GetKeywordData(pwStatus) as Int) == 2
		If whore && forced[i] == 0
			forced[i] = 1
			If !IsRegistered(i)
				SetRegistered(i, True)
				; PETPLAY-AI (0.10.0): решение суда - не голос владельца:
				; тихое событие + мысль игрока вместо ванильного бокса
				If Deals().MPN_SceneGate()
					Int h = ModEvent.Create("MPN_Story")
					If h
						ModEvent.PushString(h, "The court of " + HoldName(i) + " has entered " + player.GetDisplayName() + " in its register as the city whore: in " + HoldName(i) + " they are a Pet, not a person.")
						ModEvent.PushFloat(h, 0.0)
						ModEvent.Send(h)
					EndIf
				Else
					Debug.MessageBox("As the city whore of " + HoldName(i) + " you are no longer a person there.\n\nThe court has entered you in its register: in " + HoldName(i) + " you are a Pet.")
				EndIf
			EndIf
			lib.log("[jarl] Public Whore: city whore of " + HoldName(i) + " - forced Pet")
		ElseIf !whore && forced[i] == 1
			forced[i] = 0            ; still a Pet there - the Thane can sell you your freedom now
			lib.log("[jarl] Public Whore: no longer city whore of " + HoldName(i))
		EndIf
		i += 1
	EndWhile
	UpdateRegistrar(HoldHere())
EndFunction

; pc_TIF_JarlFreedom: "I would like to buy my freedom. (2500 gold)"
Function BuyFreedom(Actor official)
	Int h = HoldHere()
	If h < 0 || !IsPetIn(h) || IsForced(h)
		Return
	EndIf
	If player.GetItemCount(Game.GetForm(0x0000000F)) < 2500
		Debug.Notification("You don't have 2500 gold.")
		Return
	EndIf
	player.RemoveItem(Game.GetForm(0x0000000F), 2500, False, official)
	SetRegistered(h, False)
	SetupArray()
	asked[h] = 2                ; a Person here now - no first-visit question again
	UpdateRegistrar(h)
	lib.log("[jarl] freedom bought in " + HoldName(h))
	Story("Your name is struck from the register of " + HoldName(h) + ".\n\nIn " + HoldName(h) + " you are a Person again.")
EndFunction

String Function HoldState(Int h)
	SetupArray()
	If IsCrownPet(h) && IsForced(h)
		Return "Crown Pet (city whore)"
	ElseIf IsCrownPet(h)
		Return "Crown Pet"
	ElseIf CrownPending(h)
		Return "Pet - Crown pledge due"
	ElseIf IsForced(h)
		Return "Pet (city whore)"
	ElseIf IsRegistered(h)
		Return "Pet"
	ElseIf asked[h] == 2
		Return "Person"
	ElseIf asked[h] == 1
		Return "Person (to register)"
	EndIf
	Return "Person (not asked yet)"
EndFunction

String Function WhyNot(Int h)
	If phase != 0
		Return "it is already running"
	ElseIf !spouse || spouse.IsDead() || spouse.IsDisabled()
		Return "no spouse"
	ElseIf !em.isRunning() || em.suspended || em.eventRunning
		Return "another event is running (" + StorageUtil.GetStringValue(None, "pc_eventName", "unknown") + ")"
	ElseIf Deals().Paused
		Return "Mothra's Petplay is paused"
	ElseIf !em.isSpouseNearby()
		Return "your spouse isn't with you"
	ElseIf player.IsInCombat() || spouse.IsInCombat()
		Return "combat"
	ElseIf Deals().pc_DealTalkMode.GetValueInt() != 0
		Return "your spouse is in the middle of another talk"
	ElseIf player.WornHasKeyword(lib.zad.zad_DeviousHeavyBondage)
		Return "you're in heavy bondage"
	ElseIf HoldHere() != h
		Return "you're not in " + HoldName(h)
	ElseIf player.GetParentCell() != JList(1).GetAt(h) as Cell && !InHallWorld(h)
		Return "you're not inside the walls of " + HoldName(h) + " (go in first, or into the Jarl's hall)"
	EndIf
	Return ""
EndFunction

; Registration page: start right now in the hold you're in
String Function DebugStart()
	Int h = HoldHere()
	If h < 0
		Return "you're not in a hold capital (Solitude, Whiterun, Markarth, Riften, Windhelm, Dawnstar, Falkreath, Morthal or Winterhold)"
	EndIf
	String why = WhyNot(h)
	If why != ""
		Return why
	EndIf
	crowning = CrownPending(h)
	Begin(h)
	Return ""
EndFunction

Function Begin(Int h)
	hold = h
	lib.log("[jarl] Meeting with the Jarl, " + HoldName(h))
	prepare()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	eventStart()
	execute()
EndFunction

; ---------------------------------------------------------------------------
; The event
; ---------------------------------------------------------------------------
Function execute()
	If hold < 0
		MPNFinishAbort("no hold", "nostart")
		Return
	EndIf
	jarl = None
	pole = None
	usedGag = None
	spouseHidden = False
	startedLeash = False
	Deals().KennelBusy = True       ; no deal offers meanwhile
	SetPhase(1)
	Deals().StartTalk(11)           ; "Darling, I need to have a word with the Jarl..."
	RegisterForSingleUpdate(1.0)
EndFunction

Function SetPhase(Int p)
	phase = p
	phaseStart = Utility.GetCurrentRealTime()
EndFunction

Function Travel(ObjectReference target)
	Quest q = TravelQuest()
	If !q.IsRunning()
		q.Start()
	EndIf
	(q.GetAlias(0) as ReferenceAlias).ForceRefTo(target)
	ActorUtil.AddPackageOverride(spouse, TravelPackage(), 100)
	spouse.EvaluatePackage()
EndFunction

Function StopTravel()
	If spouse
		ActorUtil.RemovePackageOverride(spouse, TravelPackage())
		spouse.EvaluatePackage()
	EndIf
EndFunction

; ---- talk callbacks (pc_DealsQuest) ----
Function TalkStep(Int stepDone)
	If stepDone == 1 && phase == 1
		If crowning
			Story(spouse.GetDisplayName() + " clips the leash to your collar.\n\n\"The court of " + HoldName(hold) + " is expecting us. Today you kneel as its Thane - and rise as something rarer.\"")
		Else
			Story(spouse.GetDisplayName() + " clips the leash to your collar.\n\nEvery owner must present their pet at the court of " + HoldName(hold) + ". Today it is your turn.")
		EndIf
		lib.leashPlayerToSpouse()             ; LeashFramework chain if installed
		startedLeash = True
		insideHall = False
		nudged = False
		If player.GetParentCell() == Hall()
			EnterHall()
		Else
			Travel(JList(3).GetAt(hold) as ObjectReference)   ; to the hall's front door
		EndIf
		SetPhase(2)
		RegisterForSingleUpdate(1.0)
	EndIf
EndFunction

Function TalkFailed(Int mode)
	If phase == 1
		MPNFinishAbort("the spouse never came to talk", "nostart")
	EndIf
EndFunction

Event OnUpdate()
	If phase == 0 && pendingHold >= 0
		Int ph = pendingHold
		If HoldHere() != ph
			pendingHold = -1                 ; left again
		ElseIf InHallWorld(ph)
			pendingHold = -1
			lib.log("[jarl] through the walls of " + HoldName(ph))
			Arrive(ph)
		Else
			RegisterForSingleUpdate(3.0)
		EndIf
		Return
	EndIf
	If phase == 3 && pendingMeet
		pendingMeet = False
		If crowning
			Story("You ask " + jarl.GetDisplayName() + " to take your pledge as the Crown's own. " + spouse.GetDisplayName() + " steps forward to speak for you.")
		Else
			Story("You ask " + jarl.GetDisplayName() + " to be entered in the register of " + HoldName(hold) + ". " + spouse.GetDisplayName() + " steps forward to speak for you.")
		EndIf
		MeetJarl()
		Return
	EndIf
	If phase != 1 && phase != 2
		Return
	EndIf
	Step()
	If phase == 1 || phase == 2
		RegisterForSingleUpdate(1.0)
	EndIf
EndEvent

Function Step()
	Actor sp = spouse
	If !sp || sp.IsDead()
		MPNFinishAbort("no spouse", "nostart")
		Return
	EndIf
	pc_DealsQuest d = Deals()
	Float now = Utility.GetCurrentRealTime()
	If phase == 1
		If d.pc_DealTalkMode.GetValueInt() == 0
			d.StartTalk(11)
		EndIf
		Return
	EndIf
	If Utility.IsInMenuMode() || player.IsInCombat() || sp.IsInCombat()
		phaseStart = now
		Return
	EndIf
	; phase 2: the walk. Outside, the spouse only walks up to the hall's front door
	; (NPCs that go through doors ahead of you get far ahead and drag you after them);
	; at the door you both go in together, then the walk continues inside.
	ObjectReference t = MeetSpot()
	Bool inHall = player.GetParentCell() == Hall()
	If inHall && !insideHall
		EnterHall()
		Return
	EndIf
	If !inHall
		ObjectReference front = JList(3).GetAt(hold) as ObjectReference
		If HoldHere() != hold || player.GetWorldSpace() != front.GetWorldSpace()
			; PETPLAY-AI: интерьер внутри города (лавка, таверна) тоже даёт
			; GetWorldSpace() != worldspace города - ваниль считает это
			; "питомец ушёл из холда" и роняет встречу (см. MPNFinishAbort)
			MPNFinishAbort("the pet left " + HoldName(hold), "wandered")
		ElseIf sp.GetDistance(front) < 300.0 && player.GetDistance(sp) < 800.0
			GoInside()
		ElseIf now - phaseStart > 420.0
			lib.log("[jarl] walk to the hall took too long - going in")
			GoInside()
		ElseIf !nudged && sp.GetDistance(front) < 300.0 && now - phaseStart > 60.0
			nudged = True
			Debug.Notification(sp.GetDisplayName() + " is waiting for you at the door.")
		EndIf
		Return
	EndIf
	If sp.GetParentCell() != Hall()
		InFrontOfPet()
	EndIf
	Float closeEnough = 400.0
	If usingThane
		closeEnough = 250.0
	EndIf
	If sp.GetDistance(t) < closeEnough && player.GetDistance(sp) < 700.0
		SetPhase(3)                            ; the travel package stays on: the spouse stays put next to them
		MeetJarl()
	ElseIf now - phaseStart > 300.0
		lib.log("[jarl] walk to the meeting took too long - starting it where you are")
		SetPhase(3)                            ; JoinConversation brings the spouse over - the pet is never teleported
		MeetJarl()
	EndIf
EndFunction

Function InFrontOfPet()
	Float a = player.GetAngleZ()
	spouse.MoveTo(player, 120.0 * Math.Sin(a), 120.0 * Math.Cos(a), 0.0)
EndFunction

; through the front door together
Function GoInside()
	StopTravel()
	lib.endLeash()
	ObjectReference front = JList(3).GetAt(hold) as ObjectReference
	spouse.MoveTo(JList(4).GetAt(hold) as ObjectReference)
	insideHall = False
	phaseStart = Utility.GetCurrentRealTime()
	front.Activate(player)                   ; loading screen; EnterHall() runs once you're in
EndFunction

Function EnterHall()
	insideHall = True
	Utility.Wait(1.0)
	InFrontOfPet()
	Utility.Wait(0.5)
	jarl = FindOfficial()
	Story("The doors of " + HallName(hold) + " close behind you. Heads turn as " + spouse.GetDisplayName() + " leads a leashed pet across the hall.")
	lib.leashPlayerToSpouse()
	startedLeash = True
	Travel(MeetSpot())
	phaseStart = Utility.GetCurrentRealTime()
EndFunction

; ---- who keeps the register: Public Whore's Thane (never sleeps, no court scenes), else the Jarl ----
Actor Function FindThane()
	If Game.GetModByName("Public Whore.esp") == 255
		Return None
	EndIf
	Int[] ids = new Int[9]
	ids[0] = 0x00E02C   ; Thane Salingus, Solitude
	ids[1] = 0x00AF49   ; Thane Fausus, Whiterun
	ids[2] = 0x00AF57   ; Thane Dralstein, Markarth
	ids[3] = 0x00E02D   ; Thane Cienhart, Riften
	ids[4] = 0x00AF59   ; Thane Enrensen, Windhelm
	ids[5] = 0x00E593   ; Thane Shuzra, Dawnstar
	ids[6] = 0x00AF58   ; Thane Arella, Falkreath
	ids[7] = 0x00E594   ; Thane Alenssen, Morthal
	ids[8] = 0x00E02E   ; Thane Mirene, Winterhold
	Actor a = Game.GetFormFromFile(ids[hold], "Public Whore.esp") as Actor
	If a && !a.IsDead() && !a.IsDisabled() && a.GetParentCell() == Hall()
		Return a
	EndIf
	Return None
EndFunction

Actor Function FindOfficial()
	Actor a = FindThane()
	usingThane = a != None
	If !a
		a = FindJarl()
	EndIf
	ThaneGlobal().SetValue(usingThane as Float)
	Return a
EndFunction

GlobalVariable Function ThaneGlobal()
	Return Game.GetFormFromFile(0x00199BBB, "MothrasPetplay.esp") as GlobalVariable
EndFunction

; where the meeting happens: next to the Thane, or at the throne
ObjectReference Function MeetSpot()
	If usingThane && jarl
		Return jarl
	EndIf
	Return Throne()
EndFunction

String Function OfficialTitle()
	If usingThane
		Return "Thane of " + HoldName(hold)
	EndIf
	Return "Jarl of " + HoldName(hold)
EndFunction

String Function HallName(Int i)
	String[] n = new String[9]
	n[0] = "the Blue Palace"
	n[1] = "Dragonsreach"
	n[2] = "Understone Keep"
	n[3] = "Mistveil Keep"
	n[4] = "the Palace of the Kings"
	n[5] = "the White Hall"
	n[6] = "the Jarl's Longhouse"
	n[7] = "Highmoon Hall"
	n[8] = "the Jarl's Longhouse"
	Return n[i]
EndFunction

; ---- keep the spouse in the conversation ----
; walk up beside them and stand still (MARAS / follower AI would otherwise wander off)
Function JoinConversation(ObjectReference withRef)
	Travel(withRef)
	Float t0 = Utility.GetCurrentRealTime()
	While spouse.GetDistance(withRef) > 220.0 && Utility.GetCurrentRealTime() - t0 < 12.0
		Utility.Wait(0.5)
	EndWhile
	If spouse.GetDistance(withRef) > 400.0
		Float a = withRef.GetAngleZ()
		spouse.MoveTo(withRef, 130.0 * Math.Sin(a), 130.0 * Math.Cos(a), 0.0)   ; right in front of them
	EndIf
	spouse.SetDontMove(True)
	Face(withRef)
EndFunction

Function LeaveConversation()
	If spouse
		spouse.SetDontMove(False)
	EndIf
EndFunction

; turn the spouse's body toward someone
Function Face(ObjectReference r)
	If r && spouse
		spouse.SetAngle(0.0, 0.0, spouse.GetAngleZ() + spouse.GetHeadingAngle(r))
	EndIf
EndFunction

; story text box (Registration page: "Story text boxes")
Function Story(String text)
	; PETPLAY-AI (0.10.0): сторибит встречи уходит мосту - тихое событие +
	; мысль игрока (тот же паттерн, что в 06/PetQuests/DealsQuest). Гейт
	; работает независимо от ShowStory: в AI-режиме ванильный тумблер не
	; важен, вернуться к боксам можно только нашей галкой story boxes.
	If Deals().MPN_SceneGate()
		Int h = ModEvent.Create("MPN_Story")
		If h
			ModEvent.PushString(h, text)
			ModEvent.PushFloat(h, 0.0)
			ModEvent.Send(h)
		EndIf
		Utility.Wait(1.0)
		Return
	EndIf
	If ShowStory
		Debug.MessageBox(text)
		Utility.Wait(0.1)
	EndIf
EndFunction

; The Jarl. There's no "is Jarl" flag on an NPC; the game marks the current ruler with
; factions: JobJarlFaction (every possible Jarl - both sides of the civil war, plus a few
; relatives/thanes) and GovRuling / GovExiled, which the civil war quests swap when a
; Jarl is replaced. So: a sitting JobJarlFaction NPC on the throne wins, then the ruling
; (GovRuling, not GovExiled) one closest to the throne, then any JobJarlFaction NPC
; closest to it (Elisif and a few others aren't in GovRuling at all).
Actor Function FindJarl()
	ObjectReference t = Throne()
	Faction jf = Game.GetFormFromFile(0x00050920, "Skyrim.esm") as Faction    ; JobJarlFaction
	Faction ruling = Game.GetFormFromFile(0x0003662A, "Skyrim.esm") as Faction ; GovRuling
	Faction exiled = Game.GetFormFromFile(0x00036629, "Skyrim.esm") as Faction ; GovExiled
	Actor sitter = Game.FindClosestActorFromRef(t, 150.0)
	If sitter && sitter != player && sitter != spouse && !sitter.IsDead() && sitter.GetSitState() >= 2 && sitter.IsInFaction(jf)
		Return sitter
	EndIf
	Actor best = None
	Float bestD = 999999.0
	Bool bestRules = False
	Actor[] near = MiscUtil.ScanCellNPCs(t, 8000.0, None, True)
	Int i = 0
	While i < near.Length
		Actor a = near[i]
		If a && a != player && a != spouse && !a.IsDisabled() && a.IsInFaction(jf)
			Bool rules = a.GetFactionRank(ruling) >= 0 && a.GetFactionRank(exiled) < 0
			Float dd = a.GetDistance(t)
			If (rules && !bestRules) || (rules == bestRules && dd < bestD)
				best = a
				bestD = dd
				bestRules = rules
			EndIf
		EndIf
		i += 1
	EndWhile
	If !best && sitter && sitter != player && sitter != spouse && !sitter.IsDead()
		best = sitter                    ; someone right at the throne
	EndIf
	If !best
		lib.warn("[jarl] no Jarl found near the throne in " + HoldName(hold) + " (" + near.Length + " NPCs scanned)")
	EndIf
	Return best
EndFunction

; one line through pc_JarlSay, then wait while it plays
; One line of the court conversation, said in a normal dialogue window: the speaker
; force greets you with it (pc_JarlTalk, picked by pc_JarlLine). If that doesn't
; happen within 25 s the line is shown as a notification instead.
Bool lineDone = False

Function SayLine(Actor who, Actor toWhom, Int n, Float secs)
	; PETPLAY-AI (0.10.0): реплика встречи уходит мосту - тихое событие в
	; ленту; реплики ВЛАДЕЛЬЦА мост дополнительно озвучивает DirectNarration
	; (LLM говорит свою версию), реплики ДВОРА - только событие (факт доносят
	; тост у привязи и шаги сцены). Темп = ванильный secs.
	If Deals().MPN_SceneGate()
		If who == spouse
			Face(toWhom)
		EndIf
		Deals().MPNNotifySceneLine(MPN_LineDesc(n), MPN_LineVoice(n), who)
		Utility.Wait(secs)
		Return
	EndIf
	If Deals().TextBoxTalks
		; story box instead of a force greet (Spouse MCM: Event talks as text boxes)
		If who == spouse
			Face(toWhom)
		EndIf
		Debug.MessageBox(who.GetDisplayName() + ":\n\n\"" + LineText(n) + "\"")
		Utility.Wait(0.5)
		Return
	EndIf
	LineGlobal().SetValue(n as Float)
	lineDone = False
	Bool wasHeld = who == spouse
	If wasHeld
		StopTravel()
		spouse.SetDontMove(False)       ; it has to step up to you
	EndIf
	Package fg = Game.GetFormFromFile(0x00199BCA, "MothrasPetplay.esp") as Package
	ActorUtil.AddPackageOverride(who, fg, 100)
	who.EvaluatePackage()
	Float t0 = Utility.GetCurrentRealTime()
	While !lineDone && Utility.GetCurrentRealTime() - t0 < 25.0
		If UI.IsMenuOpen("Dialogue Menu")
			t0 = Utility.GetCurrentRealTime()     ; it's being said - wait for it
		EndIf
		Utility.Wait(0.25)
	EndWhile
	ActorUtil.RemovePackageOverride(who, fg)
	who.EvaluatePackage()
	If !lineDone
		lib.warn("[jarl] line " + n + " never came up as dialogue - shown as text")
		ShowLine(who.GetDisplayName(), LineText(n))
		Utility.Wait(secs)
	ElseIf ShowAsText
		ShowLine(who.GetDisplayName(), LineText(n))
	EndIf
	If wasHeld
		spouse.SetDontMove(True)
		If toWhom && toWhom != player
			Face(toWhom)
		EndIf
	EndIf
	Utility.Wait(0.5)
EndFunction

; pc_TIF_JarlLine (end of each line)
Function LineDone()
	lineDone = True
EndFunction

String Function LineText(Int n)
	String tl = pc_Texts.JarlLine(n, Deals().ToneNow(), Hrs())
	If tl != ""
		Return tl
	EndIf
	If n == 1
		Return "Greetings, I would like to formally announce the arrival of myself and my pet here. Please let me know the status of their registration. Thank you."
	ElseIf n == 2
		Return "Yes, you are all set. Welcome."
	ElseIf n == 3
		Return "Your pet has not been registered. Please leash them here for the mandatory " + Hrs() + " hour observational period to approve behavior standards. If approved, you will be permitted to pay the registration fee of 3000 gold."
	ElseIf n == 4
		Return "I understand."
	ElseIf n == 5
		Return "Little whore, can you behave for " + pc_Texts.HoursWord(Hrs()) + " please?"
	ElseIf n == 6
		If usingThane
			Return "Greetings, Thane. Has my pet behaved?"
		EndIf
		Return "Greetings, Jarl. Has my pet behaved?"
	ElseIf n == 7
		String pr = "his"
		If player.GetActorBase().GetSex() == 1
			pr = "her"
		EndIf
		Return "Yes, " + pr + " behavior has been approved. Please pay the registration fee of 3000 gold and you are all set."
	ElseIf n == 8
		Return "Here is the payment."
	EndIf
	Return "You owe me, little whore."
EndFunction

; notifications are cut off when long: split the line on spaces into pieces of ~70 characters
Function ShowLine(String who, String text)
	String piece = who + ":"
	Int len = StringUtil.GetLength(text)
	Int i = 0
	While i < len
		Int sp = StringUtil.Find(text, " ", i)
		If sp < 0
			sp = len
		EndIf
		String word = StringUtil.Substring(text, i, sp - i)
		If StringUtil.GetLength(piece) + StringUtil.GetLength(word) > 70
			Debug.Notification(piece)
			piece = "   " + word
		Else
			piece += " " + word
		EndIf
		i = sp + 1
	EndWhile
	Debug.Notification(piece)
EndFunction

Function MeetJarl()
	Actor sp = spouse
	If !jarl || jarl.IsDead() || jarl.GetParentCell() != Hall()
		jarl = FindOfficial()
	EndIf
	If !jarl
		Debug.Notification("The Jarl isn't here.")
		lib.endLeash()
		MPNFinishAbort("no Jarl in " + HoldName(hold), "nojarl")
		Return
	EndIf
	lib.log("[jarl] meeting " + jarl.GetDisplayName())
	JoinConversation(jarl)
	If crowning
		CrownMeet()
		Return
	EndIf
	Story(jarl.GetDisplayName() + ", " + OfficialTitle() + ", keeps the register of pets for " + HoldName(hold) + ".\n\nYour owner steps forward to speak while you wait at heel - good, and silent.")
	SayLine(sp, jarl, 1, 9.0)       ; "Greetings, I would like to formally announce..."
	If IsRegistered(hold)
		SayLine(jarl, sp, 2, 4.0)   ; "Yes, you are all set. Welcome."
		Story("Your name is already in the register of " + HoldName(hold) + ". Your owner nods, and you are led back out to the rest of the day.")
		lib.endLeash()
		Finish("registered already")
		Return
	EndIf
	SayLine(jarl, sp, 3, 13.0)      ; "Your pet has not been registered..."
	SayLine(sp, jarl, 4, 3.0)       ; "I understand."
	SayLine(sp, player, 5, 5.0)     ; "Little whore, can you behave for 4 hours please?"
	TiePet()
	SetPhase(4)
	Story("You are stripped, gagged and locked into a contraption before " + jarl.GetDisplayName() + "'s seat, where the whole court can watch.\n\nFor the next " + pc_Texts.HoursWord(Hrs()) + " your every move will be judged. Your owner leaves you to it.")
	SpouseLeaves()
	Debug.Notification("Behave. " + jarl.GetDisplayName() + " is watching.")
	; PETPLAY-AI (0.10.0): реплики двора не звучат - ключевой факт (сколько
	; часов на привязи, потом плата) доносит механический тост, без LLM
	If MPN_AIOn()
		Debug.Notification("On display for " + Hrs() + " hours, then the 3000 gold fee.")
	EndIf
EndFunction

; the spouse leaves the hall; back after the observation (ComeBack)
Function SpouseLeaves()
	Actor sp = spouse
	LeaveConversation()
	ObjectReference exitDoor = lib.findDoor()
	If exitDoor
		Travel(exitDoor)
		Utility.Wait(8.0)
	EndIf
	StopTravel()
	sp.Disable(True)
	spouseHidden = True
	Float obsH = Hrs() as Float
	returnAt = Utility.GetCurrentGameTime() + obsH / 24.0
	RegisterForSingleUpdateGameTime(obsH)
	lib.tm.waitGameTimeNoJump(obsH, "pc_JarlReturnTime", None, True, 60)   ; time passes faster, like A Day in the City
EndFunction

; ---- the coronation ----
Message Function PledgeMsg()
	Return Game.GetFormFromFile(0x001A082C, "MothrasPetplay.esp") as Message
EndFunction

pc_CrowdScript Function Crowd()
	Return Game.GetFormFromFile(0x001A0830, "MothrasPetplay.esp") as pc_CrowdScript
EndFunction

Function CrownSay(Actor who, Actor toWhom, String text, String mpnDesc = "")
	; PETPLAY-AI (0.10.0): реплика коронации уходит мосту - тихое событие в
	; ленту; реплики владельца мост озвучивает DirectNarration (LLM говорит
	; свою версию), реплики двора - только событие. mpnDesc = описание шага
	; ("наррация|факт в ленту"); пусто = ванильный бокс (клонированные вызовы
	; из будущих версий мода).
	If Deals().MPN_SceneGate() && mpnDesc != ""
		Int voice = 1
		If who == spouse
			voice = 0
		EndIf
		Deals().MPNNotifySceneLine(mpnDesc, voice, who)
		Utility.Wait(2.0)
		Return
	EndIf
	If who == spouse && toWhom
		Face(toWhom)
	EndIf
	Debug.MessageBox(who.GetDisplayName() + ":\n\n\"" + text + "\"")
	Utility.Wait(0.5)
EndFunction

Function CrownMeet()
	Actor sp = spouse
	String title = "Jarl"
	If usingThane
		title = "Thane"
	EndIf
	Story(jarl.GetDisplayName() + " sets down a cup and looks you over - the seal of a Thane of " + HoldName(hold) + " on one hand, a pet's collar around your throat.\n\nThe hall goes quiet. Everyone here knows what is being asked.")
	CrownSay(sp, jarl, title + ", my pet is a Thane of this hold and written in your register as a pet. I ask that you take their pledge - as the Crown's own.", "You present your Thane-pet to the court and ask it to take their pledge as the Crown's own|" + sp.GetDisplayName() + " asks the court of " + HoldName(hold) + " to take their pet's pledge as the Crown's own")
	CrownSay(jarl, sp, "A Thane who kneels. It has been a long time since this court saw one. Very well - let the pet answer for itself.", "The court notes a Thane who kneels - a rare sight here - and bids the pet answer for itself")
	CrownSay(jarl, player, "Kneel. Before this court and all who care to watch: will you give yourself to the Crown of " + HoldName(hold) + "?", "The court bids the pet kneel before it and give themselves to the Crown of " + HoldName(hold))
	If PledgeMsg().Show() == 1
		crownState[hold] = 3
		CrownSay(jarl, sp, "Not today, then. The register will wait - it is very patient.", "The court lets the register wait - not today")
		CrownSay(sp, player, "...Another time, pet. When you're ready to ask for it yourself.", "You tell your pet to ask for the crown themselves when they are ready|" + sp.GetDisplayName() + " tells their pet to ask for the crown themselves when they are ready")
		Story("You are led back out. You can still ask the " + RegistrarWord() + " of " + HoldName(hold) + " yourself, whenever you are ready.")
		lib.endLeash()
		Finish("the pet didn't pledge")
		Return
	EndIf
	Story("You kneel at " + jarl.GetDisplayName() + "'s feet and speak the pledge - your body, your obedience, your shame, given to the Crown of " + HoldName(hold) + ".\n\nThe hall hears every word.")
	CrownSay(jarl, sp, "Then the court will see that pledge kept. Bind your pet before my seat - and have the doors opened. Let " + HoldName(hold) + " come and see what it owns.")
	TiePet()
	SetPhase(4)
	pc_CrowdScript c = Crowd()
	If c
		c.Gather("crown")
		crowdOn = True
	EndIf
	Story("You are stripped, gagged and locked into a contraption before " + jarl.GetDisplayName() + "'s seat. The doors stand open, and word spreads through " + HoldName(hold) + " faster than you'd think possible: a Thane, on display.\n\nFor the next " + pc_Texts.HoursWord(Hrs()) + " the hold comes to look at its newest possession. Your owner bows to the court and leaves you to keep your pledge.")
	SpouseLeaves()
	Debug.Notification("Keep your pledge. " + HoldName(hold) + " is watching.")
	; PETPLAY-AI (0.10.0): тот же тост-гарантия для коронации
	If MPN_AIOn()
		Debug.Notification("On display for " + Hrs() + " hours.")
	EndIf
EndFunction

Function CrownDone()
	Actor sp = spouse
	If crowdOn
		Crowd().Disperse()
		crowdOn = False
	EndIf
	If jarl
		JoinConversation(jarl)
		String title = "Jarl"
		If usingThane
			title = "Thane"
		EndIf
		CrownSay(sp, jarl, title + ", my pet has kept the pledge.", "You tell the court your pet has kept the pledge|" + sp.GetDisplayName() + " tells the court their pet has kept the pledge")
		CrownSay(jarl, sp, "It has. The whole hold saw it.", "The court confirms the pledge was kept before the whole hold")
		Story(jarl.GetDisplayName() + " rises.\n\n\"By the authority of the court of " + HoldName(hold) + ", before its people and its Crown, I name this pet the " + CrownTitle(hold) + ". Within these walls you are the hold's own - and no law that binds a pet will bind you.\"\n\nThe steward writes the new title into the register, beside your name.")
	EndIf
	CrownSay(sp, player, "Crown Pet. Mine - and theirs. Don't let it go to your head, little whore.", "You greet your pet as the Crown's own - and still yours|" + sp.GetDisplayName() + " greets their pet as the Crown's own - and still theirs")
	crownState[hold] = 2
	crownSeen[hold] = 1
	; PETPLAY-AI (0.11.0): коронация завершена - владелец объявляет питомцу
	; новый статус (награда ванильная, сцена состоялась)
	MPNNotifyCourtHold("crowned", HoldName(hold))
	Story("You are the " + CrownTitle(hold) + ".\n\nIn " + HoldName(hold) + " nothing a pet does is a crime for the Crown's own.")
	Finish("crowned")
EndFunction

Int Function Hrs()
	If ObserveHours < 1
		Return 4                     ; not set yet (save from before the slider)
	ElseIf ObserveHours > 12
		Return 12
	EndIf
	Return ObserveHours
EndFunction

Function TiePet()
	Actor pl = player
	lib.endLeash()
	ObjectReference t = Throne()
	Float a = t.GetAngleZ()
	; about three metres (210 units) in front of the Jarl's chair, facing the same way
	; the chair does (away from it). Markarth: twice as far - the stairs below the throne
	Float dist = 210.0
	If hold == 2
		dist = 420.0
	EndIf
	Float x = t.GetPositionX() + dist * Math.Sin(a)
	Float y = t.GetPositionY() + dist * Math.Cos(a)
	Float z = t.GetPositionZ()
	; the throne often stands on a dais - three metres out is usually down on the hall
	; floor, where the pet is standing
	Float pz = pl.GetPositionZ()
	If pz < z && z - pz < 250.0 + (dist - 210.0) * 1.5
		z = pz
	EndIf
	pc_DealsQuest d = Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
	ppc_customEvent08 ps = d.PillorySlot()
	zadclibs zc = ps.Zadc()
	If !zc
		lib.warn("[jarl] Devious Devices - Contraptions.esm not found - no contraption")
		Return
	EndIf
	poleMarker = t.PlaceAtMe(Game.GetFormFromFile(0x00000034, "Skyrim.esm"), 1, False, True)
	poleMarker.SetPosition(x, y, z)
	poleMarker.SetAngle(0.0, 0.0, a)
	poleMarker.Enable()
	Utility.Wait(0.5)
	; a random Devious Devices contraption (MCM: "Pillories only" applies here too)
	pole = zc.BobTheBuilder(ps.PickContraption(), poleMarker)
	If !pole
		lib.warn("[jarl] the contraption couldn't be built")
		Return
	EndIf
	zadcFurnitureScript fs = pole as zadcFurnitureScript
	If fs
		fs.DestroyOnRemove = False           ; removed by FreePet
		fs.AllowRewardonEscape = False
		fs.DestroyKey = True
	EndIf
	lib.unequipWeapons()
	lib.stripActor(pl)
	lib.rm.equipPreferenceOutiftFromSpouse()
	usedGag = lib.rm.equipRandomGag()        ; a good, silent little pet
	Game.ForceThirdPerson()
	If zc.LockActor(pl, pole)
		zc.SetTimedRelease(pole, Hrs(), True)    ; the observation
	Else
		lib.warn("[jarl] couldn't lock the pet in the contraption")
	EndIf
EndFunction

ObjectReference poleMarker = None

Function FreePet()
	If pole
		pc_DealsQuest d = Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
		zadclibs zc = d.PillorySlot().Zadc()
		If zc && zc.GetUser(pole) == player
			zc.UnlockActor(player)
			Utility.Wait(1.0)
		EndIf
		pole.Disable()
		pole.Delete()
		pole = None
	EndIf
	If poleMarker
		poleMarker.Disable()
		poleMarker.Delete()
		poleMarker = None
	EndIf
	If usedGag
		lib.rm.removeGag(usedGag)
		usedGag = None
	EndIf
	lib.rm.removePreferenceOutift()
	lib.toggleControls(True)
EndFunction

Event OnUpdateGameTime()
	If phase == 4
		ComeBack()
	ElseIf running
		lib.warn("[jarl] failsafe - ending Meeting with the Jarl")
		MPNFinishAbort("failsafe", "stuck")
	EndIf
EndEvent

Function ComeBack()
	If phase != 4
		Return
	EndIf
	SetPhase(5)
	Actor sp = spouse
	sp.MoveTo(player, 0.0, -250.0, 0.0)
	sp.Enable(True)
	spouseHidden = False
	RegisterForSingleUpdateGameTime(3.0)          ; failsafe again
	Utility.Wait(2.0)
	If player.GetParentCell() != Hall() || !pole
		; the pet isn't on the post any more - nothing to approve
		FreePet()
		If crowning
			Story("The pledge wasn't kept - you are no longer on display. The coronation will have to wait for another visit to " + HoldName(hold) + ".")
		EndIf
		Finish("the pet left the contraption")
		Return
	EndIf
	If !jarl || jarl.IsDead() || jarl.GetParentCell() != Hall()
		jarl = FindOfficial()
	EndIf
	If jarl
		Story(pc_Texts.HoursWord(Hrs(), True) + " pass.\n\n" + sp.GetDisplayName() + " returns to the hall, and " + jarl.GetDisplayName() + " looks you over one last time.")
	EndIf
	FreePet()                          ; untied first: the talk happens in dialogue windows
	Utility.Wait(1.5)
	If crowning
		CrownDone()
		Return
	EndIf
	If jarl
		JoinConversation(jarl)
		SayLine(sp, jarl, 6, 5.0)      ; "Greetings, Thane/Jarl. Has my pet behaved?"
		SayLine(jarl, sp, 7, 8.0)      ; "Yes, her behavior has been approved..."
		SayLine(sp, jarl, 8, 3.0)      ; "Here is the payment."
	EndIf
	SayLine(sp, player, 9, 4.0)        ; "You owe me, little whore."
	SetRegistered(hold, True)
	; PETPLAY-AI (0.11.0): регистрация завершена - мост свежует досье и
	; велит владельцу рассказать питомцу законы, которые теперь его касаются
	MPNNotifyCourtHold("registered", HoldName(hold))
	Story("The fee is paid and your name is written into the register of " + HoldName(hold) + ".\n\nYou are now a registered pet.")
	Finish("registered")
EndFunction

Int cfgVersion = 0
Function onSlotLoadGame()
	If cfgVersion < 2
		cfgVersion = 2
		ShowAsText = False           ; the conversation now uses real dialogue windows
	EndIf
	CheckPublicWhore()
	If phase == 4 && Utility.GetCurrentGameTime() > returnAt + 0.05
		ComeBack()
	ElseIf phase == 1 || phase == 2
		RegisterForSingleUpdate(2.0)
	EndIf
EndFunction

Function ForceEnd(String why)
	If phase != 0
		FreePet()
		; PETPLAY-AI: отладочное принудительное завершение (Clear stuck event) -
		; награды не даём, но и владельца не дёргаем: человек сделал это сам
		MPNFinishAbort(why, "")
	EndIf
EndFunction

String Function StatusText()
	If phase == 0
		Return "not running"
	EndIf
	String[] n = new String[6]
	n[1] = "intro talk"
	n[2] = "walking to the Jarl"
	n[3] = "talking with the Jarl"
	n[4] = "tied - spouse away"
	n[5] = "spouse back"
	String t = HoldName(hold) + ": " + n[phase]
	If crowning
		t = HoldName(hold) + " (coronation): " + n[phase]
	EndIf
	If phase == 4
		Float left = (returnAt - Utility.GetCurrentGameTime()) * 24.0
		If left < 0.0
			left = 0.0
		EndIf
		t += " (" + (Math.Ceiling(left) as String) + " h left)"
	EndIf
	Return t
EndFunction

Function Finish(String why)
	lib.log("[jarl] Meeting with the Jarl ends: " + why)
	LeaveConversation()
	pc_DealsQuest d = Deals()
	If spouse
		ActorUtil.RemovePackageOverride(spouse, TravelPackage())
		If spouseHidden || spouse.IsDisabled()
			spouse.Enable()
		EndIf
		spouse.ClearLookAt()
		spouse.EvaluatePackage()
	EndIf
	spouseHidden = False
	If crowdOn
		Crowd().Disperse()
		crowdOn = False
	EndIf
	crowning = False
	If startedLeash
		lib.endLeash()
		startedLeash = False
	EndIf
	If d
		If d.pc_DealTalkMode.GetValueInt() == 11
			d.EndTalk()
		EndIf
		d.KennelBusy = False
	EndIf
	LineGlobal().SetValue(0.0)
	Quest q = TravelQuest()
	If q.IsRunning()
		q.Stop()
	EndIf
	phase = 0
	hold = -1
	jarl = None
	UnregisterForUpdate()
	UpdateRegistrar(HoldHere())
	eventDone()
	If em.eventRunning && StorageUtil.GetStringValue(None, "pc_eventName", "") == eventName
		em.resetEventState(shortEvent)
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; PETPLAY-AI: уведомления мосту (ModEvent "MPN_Court": "причина|холд")
; ---------------------------------------------------------------------------

; PETPLAY-AI (0.9.4): прерванная встреча не приносит награды и не остаётся
; незамеченной. Ваниль платит награду за ЛЮБОЙ конец события (resetEventState),
; а 30-секундный гейт фальстартов встречу Ярла не ловит - она честно идёт
; минуты (форс-грит, реплика, поводок, шаг к трону). Аварийные ветки зовут
; ЭТОТ хелпер вместо Finish: он ставит флаг "MPN_EventAbort" (гейт награды
; в pp_eventManager.resetEventState) и, если встреча успела начаться,
; тихим ModEvent "MPN_Court" ("off|холд|код") сообщает мосту, что визит
; сорван - иначе LLM продолжает вести питомца к трону, куда никто не идёт.
; Коды причины: wandered (питомец ушёл), nostart (не сдвинулась с места),
; nojarl (во дворце никого), stuck (фейлсейф). Пустой код - только флаг.
Function MPNFinishAbort(String why, String code)
	If MPN_AIOn()
		StorageUtil.SetIntValue(None, "MPN_EventAbort", 1)
		If hold >= 0 && code != ""
			Int hEv = ModEvent.Create("MPN_Court")
			If hEv
				ModEvent.PushString(hEv, "off|" + HoldName(hold) + "|" + code)
				ModEvent.PushFloat(hEv, 0.0)
				ModEvent.Send(hEv)
			EndIf
		EndIf
	EndIf
	Finish(why)
EndFunction

; Флаг AI-режима (тот же ключ, что у pc_Owner/pc_DealsQuest).
Bool Function MPN_AIOn()
	Return StorageUtil.GetIntValue(None, "MPN_AI", 0) == 1
EndFunction

; Сообщить мосту о court-возможности в текущем холде
; (reason: "register" - питомец не зарегистрирован, "crown" - коронация должна).
Function MPNNotifyCourt(String reason)
	Int hNow = HoldHere()
	If hNow < 0
		Return
	EndIf
	MPNNotifyCourtHold(reason, HoldName(hNow))
EndFunction

; То же с явным именем холда (используется и из CheckCrown по всем холдам).
Function MPNNotifyCourtHold(String reason, String holdName)
	Int hEv = ModEvent.Create("MPN_Court")
	If hEv
		ModEvent.PushString(hEv, reason + "|" + holdName)
		ModEvent.PushFloat(hEv, 0.0)
		ModEvent.Send(hEv)
	EndIf
EndFunction

; PETPLAY-AI (0.10.0): описание реплики двора (JarlLine 1-9) для моста.
; Формат "наррация владельцу|факт в ленту"; без "|" - только событие:
; реплики ДВОРА владелец не пересказывает (решение пользователя - факт
; доносит тост у привязи и ход самой сцены). Без готовых фраз, только суть.
String Function MPN_LineDesc(Int n)
	String o = spouse.GetDisplayName()
	String p = player.GetDisplayName()
	If n == 1
		Return "You announce yourself and your pet to the court and ask about their registration|" + o + " announces themselves and their pet to the court of " + HoldName(hold) + " and asks about the pet's registration"
	ElseIf n == 2
		Return "The court confirms the pet is already registered - all is in order"
	ElseIf n == 3
		Return "The court orders the pet leashed beside the throne for the next " + Hrs() + " hours of observation, with the 3000 gold fee to follow"
	ElseIf n == 4
		Return "You accept the court's terms|" + o + " accepts the court's terms"
	ElseIf n == 5
		Return "You tell your pet to behave through the observation|" + o + " tells " + p + " to behave through the observation"
	ElseIf n == 6
		Return "You ask the court whether your pet behaved|" + o + " asks the court whether their pet behaved"
	ElseIf n == 7
		Return "The court approves the pet's behavior and asks for the 3000 gold registration fee"
	ElseIf n == 8
		Return "You pay the registration fee|" + o + " pays the registration fee"
	ElseIf n == 9
		Return "You remind your pet who paid for them|" + o + " reminds " + p + " who paid for them"
	EndIf
	; фолбэк: ванильная реплика в одну строку (моды из будущих версий мода)
	Return em.MPN_OneLine(LineText(n))
EndFunction

; Класс голоса реплики двора: 0 = владелец (мост озвучит наррацией),
; 1 = двор (только событие в ленту).
Int Function MPN_LineVoice(Int n)
	If n == 2 || n == 3 || n == 7
		Return 1
	EndIf
	Return 0
EndFunction
