Scriptname ppc_customEvent06 extends ppc_eventSlot
{Mothra's Petplay - Walkies (custom event slot 6).
 Outdoors inside a walled city (Whiterun, Solitude, Markarth, Windhelm, Riften) during the day: the spouse clips on the leash and walks
 the pet around town for one to two hours - door to door around the streets, a short
 stop at each, and into a shop or two to chat with the shopkeeper, showing them off. Light teasing, story boxes, a reward at the end.}

; ===========================================================================
; PETPLAY-AI (0.9.0): единственная правка этого файла - гейт сторибоксов
; (интро и финал прогулки). В AI-режиме они не показываются: в них реплики
; владельца, а владелец говорит только через LLM. Текст уходит мосту
; (ModEvent "MPN_Story": тихое событие в историю SkyrimNet + мысль персонажа
; игрока); MCM-тогл "MPN_StoryBoxes" возвращает ванильные боксы. Прогулка
; (поводок, маршрут, тосты, награда) не тронута.
; ===========================================================================

; phases: 0 idle, 1 walking
Int phase = 0
Float endAt = 0.0
Float lastTease = 0.0
Float awaySince = 0.0
ObjectReference stopMarker = None
Location town = None

Float Property MinHours = 1.0 Auto Hidden
Float Property MaxHours = 2.0 Auto Hidden

Bool Function isSlotUsed()
	Return True
EndFunction

Function describe()
	eventName = "Walkies"
	shortEvent = True
	infoText = "Outdoors inside a walled city (Whiterun, Solitude, Markarth, Windhelm, Riften) during the day: your spouse walks you around town on the leash for an hour or two - through the streets and into a shop or two - showing you off."
	adultery = False
EndFunction

Int Function defaultWeight()
	Return 40
EndFunction

Float Function failsafeHours()
	Return 4.0
EndFunction

pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

Quest Function TQuest()
	Return Game.GetFormFromFile(0x00199B98, "MothrasPetplay.esp") as Quest
EndFunction

Package Function TPackage()
	Return Game.GetFormFromFile(0x00199B99, "MothrasPetplay.esp") as Package
EndFunction

; sandbox around the current stop (KennelTarget = a marker where the owner stopped)
Package Function SPackage()
	Return Game.GetFormFromFile(0x00199C31, "MothrasPetplay.esp") as Package
EndFunction

; Walkies only happen inside the walls of the five walled cities: they have their own
; worldspaces (Whiterun, Solitude, Markarth, Windhelm, Riften). The open towns and the
; smaller hold capitals (Dawnstar, Falkreath, Morthal, Winterhold) are in Tamriel itself.
Bool Function InTownOutside()
	If player.IsInInterior()
		Return False
	EndIf
	WorldSpace w = player.GetWorldSpace()
	If !w || w == Game.GetFormFromFile(0x0000003C, "Skyrim.esm") as WorldSpace
		Return False
	EndIf
	If Math.RightShift(w.GetFormID(), 24) != 0
		Return False                ; DLC / mod worldspaces (Solstheim, Blackreach...) aren't walled cities
	EndIf
	Location loc = player.GetCurrentLocation()
	Return loc && (loc.HasKeyword(em.locTypeCity) || loc.HasKeyword(lib.LocTypeTown))
EndFunction

String Function WhyNot()
	If phase != 0
		Return "it is already running"
	ElseIf !spouse || spouse.IsDead() || spouse.IsDisabled()
		Return "no spouse"
	ElseIf player.IsInCombat() || player.IsOnMount()
		Return "combat / riding"
	ElseIf !InTownOutside()
		Return "not outdoors inside a walled city (Whiterun, Solitude, Markarth, Windhelm, Riften)"
	ElseIf em.gameHour.GetValue() < 8.0 || em.gameHour.GetValue() > 20.0
		Return "only between 8:00 and 20:00"
	ElseIf !em.isSpouseNearby()
		Return "your spouse isn't nearby"
	ElseIf Deals().pc_DealTalkMode.GetValueInt() != 0
		Return "your spouse is in the middle of another talk"
	EndIf
	Return ""
EndFunction

Bool Function shouldTriggerPoll()
	Return WhyNot() == ""
EndFunction

Bool Function shouldTriggerEnterCity(Location cityLocation)
	Return WhyNot() == ""
EndFunction

Bool Function shouldTriggerEnterLocation(Location oldLocation, Location newLocation)
	Return WhyNot() == ""
EndFunction

Function execute()
	If WhyNot() != "" && phase == 0 && !InTownOutside()
		eventDone()
		Return
	EndIf
	Begin()
EndFunction

String Function DebugStart()
	If phase != 0
		Return "it is already running"
	ElseIf em.eventRunning
		Return "another event is running (" + StorageUtil.GetStringValue(None, "pc_eventName", "unknown") + ")"
	ElseIf !spouse || spouse.IsDead()
		Return "no spouse"
	ElseIf !InTownOutside()
		Return "you're not outdoors inside a walled city (Whiterun, Solitude, Markarth, Windhelm, Riften)"
	EndIf
	If spouse.IsDisabled()
		spouse.Enable()
	EndIf
	If spouse.GetDistance(player) > 1500.0
		Float a = player.GetAngleZ()
		spouse.MoveTo(player, -150.0 * Math.Sin(a), -150.0 * Math.Cos(a), 0.0)
	EndIf
	prepare()
	StorageUtil.SetStringValue(None, "pc_eventName", eventName)
	eventStart()
	Begin()
	Return ""
EndFunction

Function Begin()
	town = player.GetCurrentLocation()
	phase = 1
	Deals().KennelBusy = True
	TQuest().Start()
	Float hrs = Utility.RandomFloat(MinHours, PapyrusUtil.ClampFloat(MaxHours, MinHours, 6.0))
	endAt = Utility.GetCurrentGameTime() + hrs / 24.0
	Intro()
	lib.leashPlayerToSpouse()
	wp = None
	lastWp = None
	keeper = None
	stops = 0
	shopsDone = 0
	onRoute = False
	maxShops = 1
	If hrs >= 1.5
		maxShops = 2
	EndIf
	NextStop()
	lastTease = Utility.GetCurrentRealTime()
	awaySince = 0.0
	RegisterForSingleUpdateGameTime(hrs)
	RegisterForSingleUpdate(2.0)
	lib.log("[walkies] starts, " + hrs + " h")
EndFunction

String Function Who()
	Return spouse.GetDisplayName()
EndFunction

; флаг AI-режима (тот же ключ StorageUtil, что в pc_Owner/pc_DealsQuest)
Bool Function MPN_AIOn()
	Return StorageUtil.GetIntValue(None, "MPN_AI", 0) == 1
EndFunction

Function Box(String t)
	If MPN_AIOn() && StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) == 0
		Int h = ModEvent.Create("MPN_Story")
		If h
			ModEvent.PushString(h, t)
			ModEvent.PushFloat(h, 0.0)
			ModEvent.Send(h)
		EndIf
		Return
	EndIf
	Debug.MessageBox(t)
	Utility.Wait(0.2)
EndFunction

Function Intro()
	pc_DealsQuest d = Deals()
	String o = Who()
	String t = d.OwnerTitle()
	String girl = "boy"
	If player.GetActorBase().GetSex() == 1
		girl = "girl"
	EndIf
	String wi = pc_Texts.WalkIntro(d.ToneNow(), o, t, girl)
	If wi != ""
		Box(wi)
		Return
	EndIf
	Int v = Utility.RandomInt(0, 3)
	If v == 0
		Box(o + " jingles the leash in front of your face.\n\n\"Walkies!\"\n\nYou know better than to argue. The clip snaps onto your collar and off you go - nowhere in particular, for as long as your " + t + " likes.")
	ElseIf v == 1
		Box("\"It's far too nice a day to keep you cooped up.\" " + o + " clips the leash to your collar with a happy little tug.\n\n\"Let's go show you off. Heel, pet - and smile for the nice people.\"")
	ElseIf v == 2
		Box(o + " stretches lazily.\n\n\"I feel like a stroll. And what's a stroll without my pet?\" Click - the leash is on.\n\n\"Stay close. If you pull, we go twice as long.\"")
	Else
		Box("\"Come here, you.\" " + o + " ruffles your hair and clips the leash on.\n\n\"You've been so good lately. You deserve a nice long walk around town where everybody can see what a well-behaved little pet you are.\"")
	EndIf
EndFunction

Function Tease()
	String o = Who()
	Int v = Utility.RandomInt(0, 7)
	If v == 0
		Debug.Notification(o + " stops to chat and absent-mindedly pats your head.")
	ElseIf v == 1
		Debug.Notification("Someone asks if they can pet you. " + o + " says yes.")
	ElseIf v == 2
		Debug.Notification(o + ": \"Heel. Good pet.\"")
	ElseIf v == 3
		Debug.Notification("A child points at you. " + o + " waves back cheerfully.")
	ElseIf v == 4
		Debug.Notification(o + " tells a stranger all about how well-trained you are.")
	ElseIf v == 5
		Debug.Notification(o + ": \"Don't sniff that. Come on.\"")
	ElseIf v == 6
		Debug.Notification("A merchant offers you a scrap. " + o + " says you're on a diet.")
	Else
		Debug.Notification(o + " gives the leash a playful tug. \"Keep up, slowpoke.\"")
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; The stroll: your owner walks the town guards' patrol routes (pc_WalkPatrolMarkers -
; the patrol markers of the vanilla guard routes; each marker links to the next), so
; they keep walking the real streets the whole time. Where there's no guard route,
; door to door (pc_WalkDoorBases). Now and then into a shop to chat with the
; shopkeeper (pc_WalkShopOutside / pc_WalkShopInside).
; ---------------------------------------------------------------------------
; mode: 0 walking to a stop, 1 short stop, 2 walking to a shop door, 3 going in,
;       4 inside: to the shopkeeper, 5 chatting, 6 going out
Int mode = 0
Float modeAt = 0.0
Float pauseFor = 6.0
ObjectReference wp = None
ObjectReference lastWp = None
ObjectReference shopOut = None
ObjectReference shopIn = None
Actor keeper = None
Int talkStep = 0
Float nextLineAt = 0.0
Int stops = 0
Int shopsDone = 0
Int maxShops = 1
Bool onRoute = False
Float bestDist = 0.0       ; closest the owner has got to the current stop
Float progressAt = 0.0     ; last time they got closer

FormList Function WList(Int n)          ; 0 door types, 1 shop doors outside, 2 their inside sides, 3 patrol markers
	Return Game.GetFormFromFile(0x00199C35 + n, "MothrasPetplay.esp") as FormList
EndFunction

Function SetMode(Int m)
	mode = m
	modeAt = Utility.GetCurrentRealTime()
EndFunction

Function Travel(ObjectReference target)
	(TQuest().GetAlias(0) as ReferenceAlias).ForceRefTo(target)
	ActorUtil.RemovePackageOverride(spouse, SPackage())
	ActorUtil.AddPackageOverride(spouse, TPackage(), 100)
	spouse.EvaluatePackage()
EndFunction

Function StopTravel()
	If spouse
		ActorUtil.RemovePackageOverride(spouse, TPackage())
		ActorUtil.RemovePackageOverride(spouse, SPackage())
		spouse.EvaluatePackage()
	EndIf
EndFunction

Function InFrontOfPet()
	Float a = player.GetAngleZ()
	spouse.MoveTo(player, 120.0 * Math.Sin(a), 120.0 * Math.Cos(a), 0.0)
EndFunction

; the next stop: a door somewhere else in town (not the one we're at), else a person
ObjectReference Function PickStop()
	FormList bases = WList(0)
	Int tries = 0
	While tries < 8
		ObjectReference r = Game.FindRandomReferenceOfAnyTypeInListFromRef(bases, spouse, 4000.0)
		If r && r != wp && r != lastWp && !r.IsDisabled() && spouse.GetDistance(r) > 900.0
			Return r
		EndIf
		tries += 1
	EndWhile
	Actor[] near = MiscUtil.ScanCellNPCs(player, 3000.0, None, True)
	Int i = Utility.RandomInt(0, 5)
	Int n = 0
	While n < near.Length
		Actor x = near[(i + n) % near.Length]
		If x && x != player && x != spouse && !x.IsInCombat() && !x.IsHostileToActor(player) && spouse.GetDistance(x) > 600.0
			Return x
		EndIf
		n += 1
	EndWhile
	Return None
EndFunction

; the closest guard patrol marker around (to join a route), not one we just left
ObjectReference Function NearestPatrol(ObjectReference skip1, ObjectReference skip2)
	FormList pm = WList(3)
	If !pm
		Return None
	EndIf
	ObjectReference best = None
	Float bestD = 3500.0
	Int n = pm.GetSize()
	Int i = 0
	While i < n
		ObjectReference m = pm.GetAt(i) as ObjectReference
		If m && m != skip1 && m != skip2 && m.Is3DLoaded() && m.GetWorldSpace() == player.GetWorldSpace()
			Float dm = spouse.GetDistance(m)
			If dm < bestD
				best = m
				bestD = dm
			EndIf
		EndIf
		i += 1
	EndWhile
	Return best
EndFunction

; next marker on the route (each patrol marker links to the next one)
ObjectReference Function NextOnRoute()
	If !onRoute || !wp
		Return None
	EndIf
	ObjectReference nx = wp.GetLinkedRef()
	If !nx || nx == lastWp || nx.IsDisabled() || nx.GetWorldSpace() != player.GetWorldSpace() || spouse.GetDistance(nx) > 5000.0
		Return None
	EndIf
	Return nx
EndFunction

Function NextStop()
	ObjectReference nx = NextOnRoute()
	If !nx
		nx = NearestPatrol(wp, lastWp)
	EndIf
	onRoute = nx != None
	If !nx
		nx = PickStop()                    ; no guard route here - door to door
	EndIf
	lastWp = wp
	wp = nx
	If wp
		Travel(wp)
		SetMode(0)
		bestDist = spouse.GetDistance(wp)
		progressAt = Utility.GetCurrentRealTime()
	Else
		pauseFor = 3.0                     ; nothing to walk to right here - look again in a moment
		SetMode(1)
	EndIf
EndFunction

; a shop close by in this town: a loaded front door, unlocked (open hours)
Int Function PickShop()
	FormList outs = WList(1)
	Int n = outs.GetSize()
	Int[] ok = Utility.CreateIntArray(n)
	Int c = 0
	Int i = 0
	While i < n
		ObjectReference d = outs.GetAt(i) as ObjectReference
		If d && d.Is3DLoaded() && d.GetWorldSpace() == player.GetWorldSpace() && player.GetDistance(d) < 6000.0 && !d.IsLocked()
			ok[c] = i
			c += 1
		EndIf
		i += 1
	EndWhile
	If c == 0
		Return -1
	EndIf
	Return ok[Utility.RandomInt(0, c - 1)]
EndFunction

Bool Function WantShop()
	If shopsDone >= maxShops || stops < 4
		Return False
	EndIf
	Return Utility.RandomInt(1, 100) <= 15
EndFunction

Bool Function StartShop()
	Int k = PickShop()
	If k < 0
		Return False
	EndIf
	shopOut = WList(1).GetAt(k) as ObjectReference
	shopIn = WList(2).GetAt(k) as ObjectReference
	If !shopOut || !shopIn
		Return False
	EndIf
	shopsDone += 1
	Travel(shopOut)
	SetMode(2)
	Debug.Notification(Who() + " steers you towards a shop.")
	Return True
EndFunction

; through the door together (like the Jarl visit): the owner waits inside, you get the loading screen
Function GoIn()
	StopTravel()
	lib.endLeash()
	spouse.MoveTo(shopIn)
	SetMode(3)
	shopOut.Activate(player)
EndFunction

Function GoOut()
	StopTravel()
	If keeper
		keeper.ClearLookAt()
	EndIf
	spouse.ClearLookAt()
	lib.endLeash()
	spouse.MoveTo(shopOut)
	SetMode(6)
	shopIn.Activate(player)
EndFunction

Actor Function FindKeeper()
	Faction merchant = Game.GetFormFromFile(0x00051596, "Skyrim.esm") as Faction   ; JobMerchantFaction
	Actor[] near = MiscUtil.ScanCellNPCs(player, 4000.0, None, True)
	Actor anyone = None
	Int i = 0
	While i < near.Length
		Actor x = near[i]
		If x && x != player && x != spouse && !x.IsDead() && !x.IsInCombat() && !x.IsChild() && x.GetParentCell() == player.GetParentCell()
			If merchant && x.IsInFaction(merchant)
				Return x
			ElseIf !anyone
				anyone = x
			EndIf
		EndIf
		i += 1
	EndWhile
	Return anyone
EndFunction

String Function ShopName()
	Cell c = player.GetParentCell()
	If c && c.GetName() != ""
		Return c.GetName()
	EndIf
	Return "the shop"
EndFunction

Function Entered()
	Utility.Wait(1.0)
	If spouse.GetParentCell() != player.GetParentCell() || spouse.GetDistance(player) > 600.0
		InFrontOfPet()
	EndIf
	lib.leashPlayerToSpouse()
	keeper = FindKeeper()
	Debug.Notification(Who() + " leads you into " + ShopName() + ".")
	If keeper
		Travel(keeper)
		SetMode(4)
	Else
		talkStep = 3
		nextLineAt = Utility.GetCurrentRealTime() + 15.0
		SetMode(5)
		Debug.Notification("Nobody's minding the counter. " + Who() + " browses the shelves.")
	EndIf
EndFunction

Function Outside()
	Utility.Wait(1.0)
	If spouse.GetParentCell() != player.GetParentCell() || spouse.GetDistance(player) > 600.0
		InFrontOfPet()
	EndIf
	lib.leashPlayerToSpouse()
	keeper = None
	NextStop()
EndFunction

Function ChatLine()
	String o = Who()
	String k = keeper.GetDisplayName()
	Int v = 0
	String she = "him"
	If player.GetActorBase().GetSex() == 1
		she = "her"
	EndIf
	If talkStep == 0
		v = Utility.RandomInt(0, 2)
		If v == 0
			Debug.Notification(o + " greets " + k + " and makes small talk.")
		ElseIf v == 1
			Debug.Notification(k + ": \"Back again? And you brought your pet!\"")
		Else
			Debug.Notification(o + " chats with " + k + " about prices - and about you.")
		EndIf
	ElseIf talkStep == 1
		v = Utility.RandomInt(0, 4)
		If v == 0
			Debug.Notification(k + " leans over the counter: \"Look at " + she + ". So well-behaved.\"")
		ElseIf v == 1
			Debug.Notification(o + " asks " + k + " if they stock anything for pets.")
		ElseIf v == 2
			Debug.Notification(k + " offers you a treat. You look at " + o + " first. Good pet.")
		ElseIf v == 3
			Debug.Notification(k + " laughs as you sit at " + o + "'s feet. \"I wish my customers had those manners.\"")
		Else
			Debug.Notification(o + ": \"Sit.\" You sit. " + k + " looks impressed.")
		EndIf
	ElseIf talkStep == 2
		If Utility.RandomInt(1, 100) <= 40
			Potion bowl = Game.GetFormFromFile(0x00199C26, "MothrasPetplay.esp") as Potion
			If bowl
				player.AddItem(bowl, 1, True)
				Deals().TrackReward(bowl, 1, 4)
				Deals().RewardMoment()
				Debug.Notification(o + " buys you a Pet Bowl. \"Something for later.\"")
			EndIf
		Else
			Debug.Notification(o + " pays for a few things and thanks " + k + ".")
		EndIf
	EndIf
EndFunction

Event OnUpdate()
	If phase != 1
		Return
	EndIf
	Float now = Utility.GetCurrentRealTime()
	If !spouse || spouse.IsDead()
		Finish("no spouse", False)
		Return
	EndIf
	If Utility.IsInMenuMode() || player.IsInCombat() || spouse.IsInCombat() || player.IsInFaction(em.SexLabAnimatingFaction)
		RegisterForSingleUpdate(3.0)
		Return
	EndIf
	Bool shopping = mode >= 3
	If !shopping
		If !InTownOutside()
			If awaySince <= 0.0
				awaySince = now
			ElseIf now - awaySince > 60.0
				Finish("left town", False)
				Return
			EndIf
		Else
			awaySince = 0.0
		EndIf
	EndIf
	Float inMode = now - modeAt
	If mode == 0
		; no stops: the moment the owner is there - or stops getting closer (a marker
		; they can't quite reach) - they head for the next one
		Float dw = 0.0
		If wp
			dw = spouse.GetDistance(wp)
			If dw < bestDist - 50.0
				bestDist = dw
				progressAt = now
			EndIf
		EndIf
		If !wp || dw < 300.0 || now - progressAt > 6.0 || inMode > 30.0
			stops += 1
			If !(WantShop() && StartShop())
				NextStop()
			EndIf
		EndIf
	ElseIf mode == 1
		If inMode > pauseFor
			NextStop()
		EndIf
	ElseIf mode == 2
		If spouse.GetDistance(shopOut) < 300.0 && player.GetDistance(spouse) < 900.0
			GoIn()
		ElseIf inMode > 90.0 || shopOut.IsLocked()
			NextStop()                         ; couldn't get there - keep strolling
		EndIf
	ElseIf mode == 3
		If player.IsInInterior() && player.GetParentCell() == shopIn.GetParentCell()
			Entered()
		ElseIf inMode > 30.0
			StopTravel()
			InFrontOfPet()
			lib.leashPlayerToSpouse()
			NextStop()
		EndIf
	ElseIf mode == 4
		If !keeper || keeper.IsDead() || keeper.GetParentCell() != player.GetParentCell()
			talkStep = 3
			nextLineAt = now + 10.0
			SetMode(5)
		ElseIf spouse.GetDistance(keeper) < 230.0 || inMode > 25.0
			If spouse.GetDistance(keeper) > 450.0
				Float a = keeper.GetAngleZ()
				spouse.MoveTo(keeper, 130.0 * Math.Sin(a), 130.0 * Math.Cos(a), 0.0)
			EndIf
			spouse.SetLookAt(keeper)
			keeper.SetLookAt(spouse)
			talkStep = 0
			nextLineAt = now + 2.0
			SetMode(5)
		EndIf
	ElseIf mode == 5
		If now >= nextLineAt
			If talkStep >= 3 || !keeper
				GoOut()
			Else
				ChatLine()
				talkStep += 1
				nextLineAt = now + Utility.RandomFloat(7.0, 10.0)
			EndIf
		EndIf
	ElseIf mode == 6
		If !player.IsInInterior()
			Outside()
		ElseIf inMode > 30.0
			player.MoveTo(shopOut)
			Outside()
		EndIf
	EndIf
	If mode <= 2 && now - lastTease > Utility.RandomFloat(50.0, 90.0)
		lastTease = now
		Tease()
	EndIf
	If Utility.GetCurrentGameTime() >= endAt && mode <= 2
		Finish("done", True)
		Return
	EndIf
	If mode == 0
		RegisterForSingleUpdate(1.5)          ; catch the arrival right away - no standing around
	Else
		RegisterForSingleUpdate(3.0)
	EndIf
EndEvent

Event OnUpdateGameTime()
	If phase == 1 && mode >= 3
		RegisterForSingleUpdateGameTime(0.25)   ; inside a shop - finish once you're back out
	ElseIf phase == 1
		Finish("done", True)
	ElseIf running
		eventDone()
	EndIf
EndEvent

Function onSlotLoadGame()
	If phase == 1
		RegisterForSingleUpdate(2.0)
	EndIf
EndFunction

Function Finish(String why, Bool happy)
	lib.log("[walkies] ends: " + why)
	phase = 0
	UnregisterForUpdate()
	If spouse
		ActorUtil.RemovePackageOverride(spouse, TPackage())
		ActorUtil.RemovePackageOverride(spouse, SPackage())
		spouse.EvaluatePackage()
	EndIf
	If stopMarker
		stopMarker.Delete()
		stopMarker = None
	EndIf
	If keeper
		keeper.ClearLookAt()
	EndIf
	If spouse
		spouse.ClearLookAt()
	EndIf
	keeper = None
	wp = None
	mode = 0
	lib.endLeash()
	TQuest().Stop()
	Deals().KennelBusy = False
	String we = ""
	If happy && spouse
		we = pc_Texts.WalkEnd(Deals().ToneNow(), Who())
	EndIf
	If we != ""
		Box(we)
	ElseIf happy && spouse
		String o = Who()
		Int v = Utility.RandomInt(0, 2)
		If v == 0
			Box(o + " finally unclips the leash and gives you a scratch behind the ear.\n\n\"That was lovely. Everyone was so jealous of my well-behaved pet.\" A kiss on your forehead. \"Good walk.\"")
		ElseIf v == 1
			Box("\"Alright, alright - walk's over.\" " + o + " laughs as the leash comes off.\n\n\"You did so well! Barely pulled at all. Well. Only a little. Only at the bakery.\"")
		Else
			Box("The leash comes off with a soft click.\n\n\"Tired, pet?\" " + o + " looks you over with a satisfied smile. \"Good. A tired pet is a happy pet. And a well-behaved one.\"")
		EndIf
	EndIf
	eventDone()
	If em.eventRunning && StorageUtil.GetStringValue(None, "pc_eventName", "") == eventName
		em.resetEventState(shortEvent)
	EndIf
EndFunction

Function ForceEnd(String why)
	If phase != 0
		Finish(why, False)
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
	Float left = (endAt - Utility.GetCurrentGameTime()) * 24.0 * 60.0
	If left < 0.0
		left = 0.0
	EndIf
	String[] m = new String[7]
	m[0] = "walking"
	m[1] = "looking for the next stop"
	m[2] = "walking to a shop"
	m[3] = "going into the shop"
	m[4] = "walking to the shopkeeper"
	m[5] = "chatting in the shop"
	m[6] = "leaving the shop"
	String t = m[mode]
	If mode == 0
		If onRoute
			t += " a guard patrol route"
		Else
			t += " door to door"
		EndIf
		If wp
			t += ", next stop " + (spouse.GetDistance(wp) as Int) + " away"
		EndIf
	EndIf
	Return t + " (" + (left as Int) + " min left, " + stops + " stops)"
EndFunction
