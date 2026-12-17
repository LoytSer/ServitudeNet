Scriptname pc_PetQuests extends Quest
{Mothra's Petplay - pet quests. Ask your spouse "Mistress..." > "I want you to give me a task. [Quest]" and get a
 small errand (journal: Miscellaneous, "Your Owner's Errand"):
  1 deliver the Owner's Package to someone nearby
  2 fetch an Owner's Package from someone nearby and bring it back
  4 your owner has promised your body to someone nearby (SexLab)
  5 breeding with a tame animal your owner brings (SexLab), then it's gone again
    (wolves and dogs can come as a pair - PairChance)
 Before the errand the owner may lock a few Devious Devices on you (never collar or
 plug slots). Done: 50-100 gold and a cooked meal, a rare spell tome, rarer jewelry.
 Settings: Spouse MCM > Pet Quests.

 PETPLAY-AI (MothrasPetplayAI): в AI-режиме случайный выбор типа поручения
 и сторибоксы замолкают - тип и момент выбирает нейросеть через действие
 PetplayAssignErrand (MPN_AssignErrandAI; с 0.18.0 действие называется
 ServitudeNetErrand и идёт через маршрутизатор моста), реплики говорит ИИ; просьба
 питомца через меню мода уходит нейросети (см. PetAsked/MPN-* ниже).}



; ---- settings (MCM) ----
Int Property WDeliver = 25 Auto Hidden
Int Property WFetch = 25 Auto Hidden
Int Property WSolicit = 25 Auto Hidden
Int Property WBreed = 25 Auto Hidden
Int Property DeviceChance = 40 Auto Hidden
Int Property MaxDevices = 2 Auto Hidden
Bool Property KeepDevices = False Auto Hidden
Int Property GoldMin = 50 Auto Hidden
Int Property GoldMax = 100 Auto Hidden
Int Property BookChance = 5 Auto Hidden       ; %
Int Property JewelChance = 2 Auto Hidden      ; %
Int Property PairChance = 25 Auto Hidden      ; % - wolves and dogs come as a pair

; ---- state ----
Int mode = 0                  ; 0 none, 1 deliver, 2 pick up, 3 bring back, 4 solicited, 5 breeding
Actor target = None
Actor partner = None
Actor partner2 = None
Armor[] lockedDevices
Int lockedCount = 0
Float sceneStart = 0.0
Bool inScene = False

; PETPLAY-AI: имена устройств, закрытых на питомце перед поручением (для
; текста-отчёта нейросети; см. LockDevices / MPN_ErrandAssignedText)
String mpnDeviceNames = ""

; ---------------------------------------------------------------------------
; Forms
; ---------------------------------------------------------------------------
pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

pp_lib Function Lib()
	Return Deals().lib
EndFunction

Actor Function Player()
	Return Game.GetPlayer()
EndFunction

Actor Function Owner()
	Return Deals().em.spouse
EndFunction

Quest Function Journal()
	Return Game.GetFormFromFile(0x00199C0F, "MothrasPetplay.esp") as Quest
EndFunction

ReferenceAlias Function JAlias(Int id)
	Return Journal().GetAlias(id) as ReferenceAlias
EndFunction

GlobalVariable Function ModeGlobal()
	Return Game.GetFormFromFile(0x00199C14, "MothrasPetplay.esp") as GlobalVariable
EndFunction

Faction Function TargetFaction()
	Return Game.GetFormFromFile(0x00199C15, "MothrasPetplay.esp") as Faction
EndFunction

MiscObject Function OwnersPackage()
	Return Game.GetFormFromFile(0x00199C0D, "MothrasPetplay.esp") as MiscObject
EndFunction

Function SetMode(Int m)
	mode = m
	ModeGlobal().SetValue(m as Float)
EndFunction

Bool Function Active()
	Return mode != 0
EndFunction

; ---------------------------------------------------------------------------
; Picking someone nearby
; ---------------------------------------------------------------------------
Actor Function FindTarget(Actor notThis)
	Actor pl = Player()
	Actor sp = Owner()
	Keyword npcKw = Game.GetFormFromFile(0x00013794, "Skyrim.esm") as Keyword     ; ActorTypeNPC
	Actor[] near = MiscUtil.ScanCellNPCs(pl, 6000.0, None, True)
	Actor[] ok = PapyrusUtil.ActorArray(near.Length)
	Int n = 0
	Int i = 0
	While i < near.Length
		Actor a = near[i]
		If a && a != pl && a != sp && a != notThis && !a.IsDead() && !a.IsDisabled() && !a.IsChild() && a.HasKeyword(npcKw) && !a.IsHostileToActor(pl) && !a.IsInCombat() && !a.IsPlayerTeammate() && a.GetDisplayName() != "" && !a.IsInFaction(Deals().em.SexLabAnimatingFaction)
			ok[n] = a
			n += 1
		EndIf
		i += 1
	EndWhile
	If n == 0
		Return None
	EndIf
	Return ok[Utility.RandomInt(0, n - 1)]
EndFunction

Function SetTarget(Actor a)
	If target
		target.RemoveFromFaction(TargetFaction())
	EndIf
	target = a
	If a
		a.AddToFaction(TargetFaction())
		JAlias(0).ForceRefTo(a)
	Else
		JAlias(0).Clear()
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; Asking for work (pc_TIF_PQServe)
; ---------------------------------------------------------------------------
Function PetAsked(Actor sp)
	; PETPLAY-AI: в AI-режиме просьба уходит нейросети - тип и момент
		; выбирает владелец (действие ServitudeNetErrand), не бросок кубика
	If MPN_AIOn()
		Deals().MPNNotifyPlayerAsk("quest")
		Return
	EndIf
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 40
		Utility.WaitMenuMode(0.25)
		waited += 1
	EndWhile
	Utility.Wait(0.5)
	If mode != 0
		Return
	EndIf
	Int kind = PickKind()
	Actor who = None
	If kind == 1 || kind == 2 || kind == 4
		who = FindTarget(None)
		If !who
			kind = 5
			If WBreed <= 0
				Debug.Notification(sp.GetDisplayName() + ": Hm. There's nobody around to send you to. Later, pet.")
				Return
			EndIf
		EndIf
	EndIf
	If kind == 0
		Debug.Notification(sp.GetDisplayName() + ": Actually... nothing comes to mind. Later, pet.")
		Return
	EndIf
	Journal().Start()
	JAlias(1).ForceRefTo(sp)
	LockDevices()
	If kind == 1
		StartDeliver(who)
	ElseIf kind == 2
		StartFetch(who)
	ElseIf kind == 4
		StartSolicit(who)
	Else
		StartBreed()
	EndIf
EndFunction

Int Function PickKind()
	Int[] w = new Int[4]
	w[0] = PapyrusUtil.ClampInt(WDeliver, 0, 100)
	w[1] = PapyrusUtil.ClampInt(WFetch, 0, 100)
	w[2] = PapyrusUtil.ClampInt(WSolicit, 0, 100)
	w[3] = PapyrusUtil.ClampInt(WBreed, 0, 100)
	Int total = w[0] + w[1] + w[2] + w[3]
	If total <= 0
		Return 0
	EndIf
	Int r = Utility.RandomInt(1, total)
	Int[] kinds = new Int[4]
	kinds[0] = 1
	kinds[1] = 2
	kinds[2] = 4
	kinds[3] = 5
	Int i = 0
	While i < 4
		r -= w[i]
		If r <= 0
			Return kinds[i]
		EndIf
		i += 1
	EndWhile
	Return 5
EndFunction

String Function OwnerName()
	Actor sp = Owner()
	If sp
		Return sp.GetDisplayName()
	EndIf
	Return "Your owner"
EndFunction

; ---------------------------------------------------------------------------
; Devices for the errand (never collar / plug / belt - those are Petplay's)
; ---------------------------------------------------------------------------
Function LockDevices()
	lockedDevices = new Armor[9]
	lockedCount = 0
	If Utility.RandomInt(0, 99) >= DeviceChance || MaxDevices <= 0
		Return
	EndIf
	zadlibs z = Lib().zad
	Actor pl = Player()
	Keyword[] pool = new Keyword[9]
	pool[0] = z.zad_DeviousArmCuffs
	pool[1] = z.zad_DeviousLegCuffs
	pool[2] = z.zad_DeviousGag
	pool[3] = z.zad_DeviousBlindfold
	pool[4] = z.zad_DeviousGloves
	pool[5] = z.zad_DeviousBoots
	pool[6] = z.zad_DeviousCorset
	pool[7] = z.zad_DeviousClamps
	pool[8] = z.zad_DeviousArmbinder
	Int want = Utility.RandomInt(1, PapyrusUtil.ClampInt(MaxDevices, 1, 9))
	Int tries = 0
	String names = ""
	While lockedCount < want && tries < 20
		tries += 1
		Keyword kw = pool[Utility.RandomInt(0, 8)]
		Bool heavy = kw == z.zad_DeviousArmbinder
		If kw && !pl.WornHasKeyword(kw) && !(heavy && pl.WornHasKeyword(z.zad_DeviousHeavyBondage))
			Armor dev = z.GetGenericDeviceByKeyword(kw)
			If dev && z.LockDevice(pl, dev)
				lockedDevices[lockedCount] = dev
				lockedCount += 1
				If names != ""
					names += ", "
				EndIf
				names += dev.GetName()
			EndIf
		EndIf
	EndWhile
	; PETPLAY-AI: запоминаем для отчёта нейросети (сторибокс выше молчит)
	mpnDeviceNames = names
	If lockedCount > 0
		Box("Before you go, " + OwnerName() + " takes a moment to dress you for the job - click, click.\n\n" + names + "\n\n\"There. Now everyone will know exactly whose errand pet you are.\"")
		Utility.Wait(0.2)
	EndIf
EndFunction

Function UnlockDevices()
	If KeepDevices || lockedCount == 0
		lockedCount = 0
		Return
	EndIf
	zadlibs z = Lib().zad
	Actor pl = Player()
	Int i = 0
	While i < lockedCount
		If lockedDevices[i]
			z.UnlockDevice(pl, lockedDevices[i])
		EndIf
		i += 1
	EndWhile
	lockedCount = 0
EndFunction

; ---------------------------------------------------------------------------
; The errands
; ---------------------------------------------------------------------------
; a random line out of a few (story box texts are built per errand below)
; PETPLAY-AI (0.9.0): в AI-режиме сторибокс не показывается - в момент выдачи
; поручения в нём реплики владельца, а владелец уже сам сказал свою версию
; словами LLM (двойной голос). Текст уходит мосту (ModEvent "MPN_Story":
; тихое событие в историю SkyrimNet + мысль персонажа игрока). MCM-тогл
; "MPN_StoryBoxes" (вкладка AI Owner) возвращает ванильные боксы.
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

Function StartDeliver(Actor who)
	SetTarget(who)
	SetMode(1)
	Player().AddItem(OwnersPackage(), 1)
	Journal().SetObjectiveDisplayed(10)
	String o = OwnerName()
	String n = who.GetDisplayName()
	Int v = Utility.RandomInt(0, 2)
	If v == 0
		Box(o + " presses a heavy, tightly wrapped package into your arms.\n\n\"Take this to " + n + ". Don't open it, don't dawdle, and don't you dare drop it. If anyone asks what you are, tell them you're my errand pet.\"\n\nIt's heavier than it looks.")
	ElseIf v == 1
		Box(o + " drops a bulky package into your hands and steps back to watch you struggle with it.\n\n\"" + n + " is expecting this. Carry it with both hands, pet - and keep that pretty little head down while you walk. Everyone should see exactly what you are: a delivery " + PetGirl() + " on a leash.\"")
	Else
		Box("\"Up, up, up.\" " + o + " snaps " + Pr() + " fingers and a wrapped package lands against your chest.\n\n\"For " + n + ". And pet? If you're quick, there might be a treat in it for you. If you're slow, there might be a spanking. Your choice.\"")
	EndIf
EndFunction

Function StartFetch(Actor who)
	SetTarget(who)
	SetMode(2)
	Journal().SetObjectiveDisplayed(20)
	String o = OwnerName()
	String n = who.GetDisplayName()
	Int v = Utility.RandomInt(0, 2)
	If v == 0
		Box(o + " gives your collar a fond little tug.\n\n\"" + n + " is holding a package for me. Trot over, ask for it nicely, and bring it straight back to me. On all fours, if you want a treat.\"")
	ElseIf v == 1
		Box("\"Fetch, pet.\" " + o + " points lazily across the room.\n\n\"" + n + " has something of mine. Go and get it - and say please. Good pets always say please.\"\n\nSomeone nearby snickers.")
	Else
		Box(o + " scratches you behind the ear like a dog.\n\n\"Who's my good little retriever? You are! " + n + " has a package for me. Go get it, " + PetGirl() + ". Go get it!\"")
	EndIf
EndFunction

Function StartSolicit(Actor who)
	SetTarget(who)
	SetMode(4)
	Journal().SetObjectiveDisplayed(40)
	String o = OwnerName()
	String n = who.GetDisplayName()
	Int v = Utility.RandomInt(0, 2)
	If v == 0
		Box(o + " leans in close, voice low and amused.\n\n\"I've made a little arrangement with " + n + ". They've been eyeing you all day - so I told them they could have you for a while.\"\n\nA pat on your bottom.\n\n\"Go on. Tell them you're theirs, and be a good little pet for them.\"")
	ElseIf v == 1
		Box("\"I rented you out.\" " + o + " says it the way someone else might mention the weather.\n\n\"" + n + " paid in advance, so don't you embarrass me. Walk over, tell them you're theirs, and do whatever they like. Whatever. They. Like.\"")
	Else
		Box(o + " hooks a finger under your chin and turns your face toward " + n + ".\n\n\"See them? They asked about you. I said yes before they'd even finished the question.\"\n\nA soft laugh.\n\n\"Off you go, my little party favour. Make me proud.\"")
	EndIf
EndFunction

; breeding partners (spriggan dropped). Wolves and dogs can come as a pair.
Function StartBreed()
	SetMode(5)
	Journal().SetObjectiveDisplayed(50)
	Int[] ids = new Int[7]
	ids[0] = 0x00199BBD     ; tame wolf
	ids[1] = 0x00199C08     ; ice wolf
	ids[2] = 0x00199C09     ; dog
	ids[3] = 0x00199BBF     ; chaurus
	ids[4] = 0x00199BBE     ; sabre cat
	ids[5] = 0x00199C0A     ; flame atronach
	ids[6] = 0x00199C0C     ; horse
	Int pick = Utility.RandomInt(0, 6)
	If Player().IsInInterior()
		; sabre cats and horses are too big for most rooms: indoors only the smaller partners
		Int[] small = new Int[5]
		small[0] = 0
		small[1] = 1
		small[2] = 2
		small[3] = 3
		small[4] = 5
		pick = small[Utility.RandomInt(0, 4)]
	EndIf
	breedPick = pick
	ActorBase b = Game.GetFormFromFile(ids[pick], "MothrasPetplay.esp") as ActorBase
	Bool canPair = pick <= 2
	Actor pl = Player()
	Float a = pl.GetAngleZ()
	partner = pl.PlaceAtMe(b, 1) as Actor
	If !partner
		Finish(False)
		Return
	EndIf
	partner.MoveTo(pl, 220.0 * Math.Sin(a), 220.0 * Math.Cos(a), 0.0)
	partner.SetActorValue("Aggression", 0)
	JAlias(2).ForceRefTo(partner)
	partner2 = None
	If canPair && Utility.RandomInt(0, 99) < PairChance
		partner2 = pl.PlaceAtMe(b, 1) as Actor
		If partner2
			partner2.MoveTo(pl, 220.0 * Math.Sin(a + 40.0), 220.0 * Math.Cos(a + 40.0), 0.0)
			partner2.SetActorValue("Aggression", 0)
		EndIf
	EndIf
	Box(BreedAnnounce(partner.GetDisplayName(), partner2 != None))
	Utility.Wait(2.0)
	If partner2
		inScene = True
		sceneStart = Utility.GetCurrentRealTime()
		RegisterForModEvent("HookAnimationEnd_PCPQBREED", "OnPQSexEnd")
		sslThreadController th = Lib().sl.QuickStart(pl, partner, partner2, None, None, None, "PCPQBREED", "")
		If th
			RegisterForSingleUpdate(5.0)
			Return
		EndIf
		; no three-way animation for these two - one at a time
		Lib().log("[petquest] no 3-actor creature animation - using one partner")
		partner2.Disable()
		partner2.Delete()
		partner2 = None
	EndIf
	StartScene(partner, "PCPQBREED")
EndFunction

String Function Pr()
	Return Deals().OwnerHis()
EndFunction

String Function Plural(String kind)
	Int l = StringUtil.GetLength(kind)
	If l > 4 && StringUtil.Substring(kind, l - 4, 4) == "Wolf"
		Return StringUtil.Substring(kind, 0, l - 1) + "ves"
	ElseIf l == 4 && kind == "Wolf"
		Return "Wolves"
	EndIf
	Return kind + "s"
EndFunction

String Function PetGirl()
	If Player().GetActorBase().GetSex() == 1
		Return "girl"
	EndIf
	Return "boy"
EndFunction

String Function PetShe()
	If Player().GetActorBase().GetSex() == 1
		Return "She"
	EndIf
	Return "He"
EndFunction

String Function BreedAnnounce(String kind, Bool pair)
	String o = OwnerName()
	If pair
		Int pv = Utility.RandomInt(0, 2)
		If pv == 0
			Return o + " is practically glowing.\n\n\"Two of them, pet. TWO. I couldn't decide, so I didn't. Meet your new " + kind + " studs.\"\n\nThey circle you, panting, noses already busy.\n\n\"On your hands and knees. You've got a long, busy afternoon ahead of you, my greedy little breeding bitch.\""
		ElseIf pv == 1
			Return "\"I know, I know - one would have been plenty for a normal pet.\" " + o + " shrugs as a pair of " + Plural(kind) + " trot up to you.\n\n\"But you're not a normal pet, are you? You're MY little breeding bitch. Present for both of them. Nicely.\""
		EndIf
		Return o + " holds two leashes, a " + kind + " straining at the end of each.\n\n\"Your breeding partners. Yes, both. Don't pout - you'll thank me later. Or you'll be too fucked-out to say anything at all, which is honestly even better.\"\n\nThe leashes drop."
	EndIf
	Int v = Utility.RandomInt(0, 3)
	If v == 0
		Return o + " can barely hide a grin.\n\n\"Good news, pet! I've found you a breeding partner - another pet, just like you. Well. Not quite like you. It's a " + kind + ".\"\n\nThe beast pads closer, sniffing at you with obvious interest.\n\n\"Don't look at me like that. Present yourself properly. You two are going to get along SO well.\""
	ElseIf v == 1
		Return "\"I've been talking to some breeders,\" " + o + " says, far too casually, \"and they all agreed you have excellent hips.\"\n\nA " + kind + " is led over and let off its rope.\n\n\"So. Tail up, pet. Let's see if they were right.\""
	ElseIf v == 2
		Return o + " pats the " + kind + " on the head - then pats you on the head, in exactly the same way.\n\n\"There. Two good pets. Now one good pet is going to mount the other good pet, and I'm going to watch. Guess which one you are?\""
	EndIf
	Return "\"Look who's here to see you!\" " + o + " coos, like you're a puppy meeting a new friend. A " + kind + " noses eagerly between your thighs.\n\n\"Aww, it likes you already. Down you go, little breeding bitch. Don't keep your date waiting.\""
EndFunction

String Function BreedPraise(String kind, Bool pair)
	String o = OwnerName()
	If pair
		Int pv = Utility.RandomInt(0, 2)
		If pv == 0
			Return o + " applauds as the two " + Plural(kind) + " finally wander off and vanish.\n\n\"Both of them! You took both of them! I'm so proud I could cry. My little breeding bitch, all grown up and dripping.\"\n\nA condescending kiss on your forehead."
		ElseIf pv == 1
			Return "\"Well. That was thorough.\" " + o + " looks you over - flushed, shaking, and thoroughly bred - and tuts.\n\n\"Look at the state of you. Two " + Plural(kind) + " and you're still wagging. Honestly, pet, I'm starting to think you'd breed with the whole kennel if I let you.\""
		EndIf
		Return o + " ruffles your hair as you lie there, panting.\n\n\"Twice the studs, twice the fun. I'll be bragging about this one for weeks: 'Oh, my pet? " + PetShe() + " took two " + Plural(kind) + " in one afternoon and BEGGED for more.'\"\n\nYou didn't beg. Probably. But try telling anyone that."
	EndIf
	Int v = Utility.RandomInt(0, 3)
	If v == 0
		Return o + " claps slowly, absolutely delighted with your flushed, trembling state.\n\n\"Look at you! A successful breeding! My clever little pet - who knew you'd take to a " + kind + " so naturally?\"\n\nA patronising pat on the head.\n\n\"Honestly, I think it enjoyed you more than you enjoyed it. No - I take that back. Look at your face. Such a proud little breeding bitch. I'll be telling everyone.\""
	ElseIf v == 1
		Return "\"Good " + PetGirl() + "! Good, good " + PetGirl() + "!\" " + o + " praises you in the exact voice people use for dogs that finally learned to sit.\n\n\"A successful breeding with a " + kind + "! I knew you had it in you. Well - it's in you now, isn't it?\"\n\n" + o + " laughs at " + Pr() + " own joke for far too long."
	ElseIf v == 2
		Return o + " crouches beside you and tilts your chin up to inspect you, like livestock at market.\n\n\"Mm. Thoroughly bred. Good colour, good stamina, very eager.\" A smirk.\n\n\"If you were a mare I'd get a fine price for you. Lucky for you, you're just my silly little breeding bitch, and I'm keeping you.\""
	EndIf
	Return "The " + kind + " is gone as suddenly as it came, and " + o + " is still giggling.\n\n\"Oh, pet. The noises you made! I didn't know a person could make noises like that.\" " + o + " wipes a tear from " + Pr() + " eye.\n\n\"Congratulations on your breeding, sweetheart. Same time next week?\""
EndFunction

; ---- dialogue fragments ----
Function Delivered(Actor who)
	If mode != 1
		Return
	EndIf
	Player().RemoveItem(OwnersPackage(), 1, True, who)
	Journal().SetObjectiveCompleted(10)
	AddCount("PackagesDelivered", 1)
	Debug.Notification("Package delivered.")
	Finish(True)
EndFunction

Function PickedUp(Actor who)
	If mode != 2
		Return
	EndIf
	Player().AddItem(OwnersPackage(), 1)
	Journal().SetObjectiveCompleted(20)
	SetMode(3)
	Journal().SetObjectiveDisplayed(30)
EndFunction

Function Returned(Actor sp)
	If mode != 3
		Return
	EndIf
	Player().RemoveItem(OwnersPackage(), 1, True, sp)
	Journal().SetObjectiveCompleted(30)
	AddCount("PackagesFetched", 1)
	Finish(True)
EndFunction

Function SolicitStart(Actor who)
	If mode != 4
		Return
	EndIf
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 40
		Utility.WaitMenuMode(0.25)
		waited += 1
	EndWhile
	StartScene(who, "PCPQSOL")
EndFunction

Function StartScene(Actor other, String hook)
	inScene = True
	sceneStart = Utility.GetCurrentRealTime()
	RegisterForModEvent("HookAnimationEnd_" + hook, "OnPQSexEnd")
	Lib().startPetNPCSex("any", other, hook, False)
	RegisterForSingleUpdate(5.0)
EndFunction

Event OnPQSexEnd(Int tid, Bool hasPlayer)
	UnregisterForModEvent("HookAnimationEnd_PCPQSOL")
	UnregisterForModEvent("HookAnimationEnd_PCPQBREED")
	If !inScene
		Return
	EndIf
	inScene = False
	SceneDone(True)
EndEvent

Function SceneDone(Bool happened)
	If mode == 4
		Journal().SetObjectiveCompleted(40)
		If happened
			AddCount("PartnersSolicited", 1)
			Debug.Notification(target.GetDisplayName() + " is very pleased with your owner's arrangement.")
		EndIf
		Finish(True)
	ElseIf mode == 5
		Journal().SetObjectiveCompleted(50)
		String kind = "beast"
		If partner
			kind = partner.GetDisplayName()
			partner.Disable(True)
			partner.Delete()
		EndIf
		partner = None
		Bool pair = partner2 != None
		If partner2
			partner2.Disable(True)
			partner2.Delete()
		EndIf
		partner2 = None
		If happened
			Int howMany = 1
			If pair
				howMany = 2
				AddCount("PairBreedings", 1)
			EndIf
			AddCount("Breedings", 1)
			AddCount(AnimalKey(breedPick), howMany)
			Box(BreedPraise(kind, pair))
		EndIf
		Finish(True)
	EndIf
EndFunction

Event OnUpdate()
	If inScene
		Actor pl = Player()
		If !pl.IsInFaction(Deals().em.SexLabAnimatingFaction) && Utility.GetCurrentRealTime() - sceneStart > 20.0
			; the scene never started (SexLab busy, no animation for this creature...)
			inScene = False
			UnregisterForModEvent("HookAnimationEnd_PCPQSOL")
			UnregisterForModEvent("HookAnimationEnd_PCPQBREED")
			Lib().log("[petquest] SexLab scene didn't start - moving on")
			Debug.Notification("(The scene couldn't start - check SexLab's creature / animation settings.)")
			SceneDone(False)
			Return
		EndIf
		RegisterForSingleUpdate(5.0)
	EndIf
EndEvent

; ---------------------------------------------------------------------------
; Done: reward, clean up
; ---------------------------------------------------------------------------
Function Finish(Bool success)
	pc_Owner ow = Game.GetFormFromFile(0x00199C27, "MothrasPetplay.esp") as pc_Owner
	If success && ow
		ow.AddBond(4.0, "errand")
	EndIf
	If success
		AddCount("ErrandsCompleted", 1)
		Reward()
	EndIf
	; PETPLAY-AI: в AI-режиме владелец узнаёт о выполненном поручении и сам
	; решает, как отреагировать (мост: событие + DirectNarration)
	String mpnDone = ""
	If success && MPN_AIOn()
		mpnDone = MPN_CurrentErrandText()
	EndIf
	UnlockDevices()
	SetTarget(None)
	If partner
		partner.Disable()
		partner.Delete()
		partner = None
	EndIf
	If partner2
		partner2.Disable()
		partner2.Delete()
		partner2 = None
	EndIf
	inScene = False
	mpnDeviceNames = ""
	SetMode(0)
	Utility.Wait(1.0)
	Journal().Stop()
	If mpnDone != ""
		Int h = ModEvent.Create("MPN_Errand")
		If h
			ModEvent.PushString(h, "done|" + mpnDone)
			ModEvent.PushFloat(h, 0.0)
			ModEvent.Send(h)
		EndIf
	EndIf
EndFunction

Function Reward()
	Actor pl = Player()
	Int gold = Utility.RandomInt(PapyrusUtil.ClampInt(GoldMin, 0, 5000), PapyrusUtil.ClampInt(GoldMax, GoldMin, 5000))
	pc_DealsQuest dq = Deals()
	pl.AddItem(Game.GetForm(0x0000000F), gold, True)
	dq.TrackReward(Game.GetForm(0x0000000F), gold, 2)
	dq.RewardMoment()
	String got = gold + " gold"
	Form food = Game.GetFormFromFile(0x00199C26, "MothrasPetplay.esp")      ; your owner feeds you: a Pet Bowl
	If food
		pl.AddItem(food, 1, True)
		dq.TrackReward(food, 1, 2)
		got += ", " + food.GetName()
	EndIf
	If Utility.RandomInt(1, 100) <= JewelChance
		Form j = RandomJewelry()
		If j
			pl.AddItem(j, 1, True)
			dq.TrackReward(j, 1, 2)
			got += " and - oh! - " + j.GetName()
		EndIf
	ElseIf Utility.RandomInt(1, 100) <= BookChance
		Form bk = RandomTome()
		If bk
			pl.AddItem(bk, 1, True)
			dq.TrackReward(bk, 1, 2)
			got += " and " + bk.GetName()
		EndIf
	EndIf
	Debug.Notification(OwnerName() + " rewards their good errand pet: " + got + ".")
	Lib().log("[petquest] reward: " + got)
EndFunction

Form Function RandomFood()
	Int[] ids = new Int[16]
	ids[0] = 0x0F4314      ; beef stew
	ids[1] = 0x0F4315      ; horker stew
	ids[2] = 0x0EBA01      ; apple cabbage stew
	ids[3] = 0x0EBA02      ; cabbage soup
	ids[4] = 0x0F431B      ; cabbage potato soup
	ids[5] = 0x0F431E      ; vegetable soup
	ids[6] = 0x0F431D      ; venison stew
	ids[7] = 0x0F431C      ; tomato soup
	ids[8] = 0x064B43      ; apple pie
	ids[9] = 0x0722C7      ; cooked pheasant
	ids[10] = 0x0E8947     ; cooked chicken
	ids[11] = 0x0722BD     ; cooked venison
	ids[12] = 0x0721E8     ; cooked beef
	ids[13] = 0x064B3B     ; cooked salmon
	ids[14] = 0x0722C2     ; cooked rabbit
	ids[15] = 0x064B3D     ; sweet roll
	Return Game.GetFormFromFile(ids[Utility.RandomInt(0, 15)], "Skyrim.esm")
EndFunction

Form Function RandomTome()
	Int[] ids = new Int[24]
	ids[0] = 0x09CD51      ; Flames
	ids[1] = 0x09CD52      ; Frostbite
	ids[2] = 0x09CD53      ; Sparks
	ids[3] = 0x09E2AF      ; Healing
	ids[4] = 0x09E2A8      ; Oakflesh
	ids[5] = 0x09E2A7      ; Candlelight
	ids[6] = 0x09E2AA      ; Raise Zombie
	ids[7] = 0x09E2AB      ; Conjure Familiar
	ids[8] = 0x09E2A9      ; Bound Sword
	ids[9] = 0x0FF7D1      ; Clairvoyance
	ids[10] = 0x09E2AC     ; Fury
	ids[11] = 0x09E2AD     ; Courage
	ids[12] = 0x09E2AE     ; Lesser Ward
	ids[13] = 0x0A26FD     ; Firebolt
	ids[14] = 0x0A26FE     ; Ice Spike
	ids[15] = 0x0A26FF     ; Lightning Bolt
	ids[16] = 0x0A271D     ; Fast Healing
	ids[17] = 0x0A26E3     ; Stoneflesh
	ids[18] = 0x0A26EC     ; Conjure Flame Atronach
	ids[19] = 0x09CD54     ; Soul Trap
	ids[20] = 0x0A26E7     ; Detect Life
	ids[21] = 0x0A26E2     ; Magelight
	ids[22] = 0x0A2711     ; Calm
	ids[23] = 0x0A270F     ; Muffle
	Return Game.GetFormFromFile(ids[Utility.RandomInt(0, 23)], "Skyrim.esm")
EndFunction

Form Function RandomJewelry()
	Int[] ids = new Int[12]
	ids[0] = 0x01CF2B      ; gold ring
	ids[1] = 0x03B97C      ; silver ring
	ids[2] = 0x0877A7      ; silver amethyst ring
	ids[3] = 0x0877AB      ; silver garnet ring
	ids[4] = 0x0877B1      ; silver ruby ring
	ids[5] = 0x0877C9      ; gold diamond ring
	ids[6] = 0x0877CA      ; gold emerald ring
	ids[7] = 0x0877D5      ; gold necklace
	ids[8] = 0x0877DC      ; gold ruby necklace
	ids[9] = 0x09171B      ; silver necklace
	ids[10] = 0x087834     ; jeweled silver necklace
	ids[11] = 0x087835     ; jeweled gold necklace
	Return Game.GetFormFromFile(ids[Utility.RandomInt(0, 11)], "Skyrim.esm")
EndFunction

; ---------------------------------------------------------------------------
; PETPLAY-AI: API для нейросети (действие ServitudeNetErrand -> мост -> MPN_Actions)
; ---------------------------------------------------------------------------

; Флаг AI-режима (тот же ключ, что у pc_Owner/pc_DealsQuest).
Bool Function MPN_AIOn()
	Return StorageUtil.GetIntValue(None, "MPN_AI", 0) == 1
EndFunction

; Дать поручение по решению нейросети. Возвращает "" при успехе или причину
; отказа. Адресат (FindTarget), устройства (MCM-шансы) и награда - как в
; ванили; реплику говорит ИИ. Владелец должен быть рядом (он "запирает"
; устройства и вручает посылку).
String Function MPN_AssignErrandAI(String nm)
	Int kind = MPN_ErrandKindByName(nm)
	If kind == 0
		Return "you know no errand called '" + nm + "'"
	EndIf
	; PETPLAY-AI (0.14.0): причина блока - та же функция, что строит каталог
	; (идущее поручение, окно повторов, вес MCM); тексты прежние, дословно
	String why = MPN_ErrandBlockReason(kind)
	If why != ""
		Return MPN_Blocks.BlockText(why)
	EndIf
	If !Owner() || !Deals().em.isSpouseNearby()
		Return "you are not with your pet right now"
	EndIf
	Actor who = None
	If kind == 1 || kind == 2
		who = FindTarget(None)
		If !who
			Return "nobody suitable is nearby right now"
		EndIf
	EndIf
	Journal().Start()
	JAlias(1).ForceRefTo(Owner())
	LockDevices()
	If kind == 1
		StartDeliver(who)
	ElseIf kind == 2
		StartFetch(who)
	Else
		StartBreed()
	EndIf
	Return ""
EndFunction

; Тип поручения по имени из меню нейросети: 1 deliver, 2 fetch, 5 breed.
; 0 = не распознано.
; PETPLAY-AI (0.19.1): Solicitation (тип 4) убран из нашего мода по решению
; пользователя: не работает, а ниша та же, что у правила «Carry your weight
; (sell yourself)». Имя не распознаётся, в каталог тип не попадает. Почему он
; не работает, не разбирался (просьба пользователя). Ванильный старт
; поручения (StartSolicit) и вес WSolicit не тронуты: вне AI-режима MP
; работает как раньше.
Int Function MPN_ErrandKindByName(String nm)
	If nm == ""
		Return 0
	EndIf
	String[] names = new String[3]
	Int[] kinds = new Int[3]
	names[0] = "Delivery"
	names[1] = "Fetch"
	names[2] = "Breeding"
	kinds[0] = 1
	kinds[1] = 2
	kinds[2] = 5
	Int i = 0
	While i < 3
		String n = names[i]
		If n == nm
			Return kinds[i]
		ElseIf StringUtil.Find(n, nm) >= 0 || StringUtil.Find(nm, n) >= 0
			Return kinds[i]
		EndIf
		i += 1
	EndWhile
	Return 0
EndFunction

; Описание только что выданного поручения (для события нейросети):
; "a delivery errand: carry your package to N (you also locked: ...)".
; PETPLAY-AI: тексты события "assigned" читают ВСЕ актёры (запись события)
; - третье лицо, без обращений "you/your" к читателю.
String Function MPN_ErrandAssignedText()
	If mode == 0
		Return ""
	EndIf
	String t = ""
	If mode == 1
		t = "a delivery errand: carry a package to " + target.GetDisplayName()
	ElseIf mode == 2
		t = "a fetch errand: bring back the package " + target.GetDisplayName() + " is holding"
	ElseIf mode == 5
		t = "a breeding errand"
		If partner
			t = "a breeding errand with a " + partner.GetDisplayName()
		EndIf
	EndIf
	If mpnDeviceNames != ""
		t = t + " (devices locked on the pet: " + mpnDeviceNames + ")"
	EndIf
	Return t
EndFunction

; Активное поручение глазами владельца (для снапшота и записи события "done"
; - поэтому деепричастия, без притяжательных "your": читается и в био
; владельца ("Your pet is currently on your errand: carrying a package to
; X"), и в записи события третьим лицом). "" = поручения нет.
String Function MPN_CurrentErrandText()
	If mode == 0
		Return ""
	EndIf
	If mode == 1
		Return "carrying a package to " + target.GetDisplayName()
	ElseIf mode == 2
		Return "fetching the package " + target.GetDisplayName() + " is holding"
	ElseIf mode == 3
		Return "bringing the package back"
	; PETPLAY-AI (0.19.1): Solicitation больше не выдаётся, но на сейве,
	; сохранённом посреди этого поручения, оно всё ещё идёт - честный текст
	; для него остаётся, пока оно не кончится
	ElseIf mode == 4
		Return "serving " + target.GetDisplayName() + " as their promised pet"
	EndIf
	Return "breeding with the animal brought for them"
EndFunction

; Меню поручений для нейросети: типы с весом > 0 (MCM) и без активного
; поручения. Адресат выбирает мод; если рядом никого нет, нейросеть получит
; честный отказ в момент выдачи. "" = сейчас ничего выдать нельзя.
; PETPLAY-AI: барьер повторов (вкладка MCM "Owner Limits"): поручение того же
; типа было среди последних N приказов владельца (список "MPN_Barred"
; публикует мост из истории "MPN_Hist" - записи "errand|тип"). Меню такой тип
; не показывает, MPN_AssignErrandAI честно отвергает.
String Function MPN_ErrandBarName(Int kind)
	If kind == 1
		Return "errand|Delivery"
	ElseIf kind == 2
		Return "errand|Fetch"
	ElseIf kind == 5
		Return "errand|Breeding"
	EndIf
	Return ""
EndFunction

Bool Function MPN_ErrandBarred(Int kind)
	String want = MPN_ErrandBarName(kind)
	If want == ""
		Return False
	EndIf
	Int n = StorageUtil.StringListCount(None, "MPN_Barred")
	Int i = 0
	While i < n
		If StorageUtil.StringListGet(None, "MPN_Barred", i) == want
			Return True
		EndIf
		i += 1
	EndWhile
	Return False
EndFunction

; PETPLAY-AI (0.14.0): ЕДИНАЯ правда о поручении - "" = можно выдать прямо
; сейчас, иначе "code|текст отказа". Эту же функцию зовут каталог
; (MPN_ErrandCatalog) и действие (MPN_AssignErrandAI) - дублей "пул + гейт"
; нет. Тексты - прежние отказы, дословно; коды причин читает ядро
; (MPN_Blocks) для диагностики. Адресат (FindTarget) здесь не проверяется -
; как и прежде, честный отказ "nobody suitable" приходит в момент выдачи.
String Function MPN_ErrandBlockReason(Int kind)
	If mode != 0
		Return "busy|your pet is already on an errand"
	EndIf
	; PETPLAY-AI: барьер повторов (вкладка MCM "Owner Limits")
	If MPN_ErrandBarred(kind)
		Return "repeat|you have given this errand not long ago - reach for something else"
	EndIf
	; выключен в MCM Petplay (вес 0) - для игрока это "switched off by you"
	If kind == 1 && WDeliver <= 0
		Return "off|you do not give delivery errands (MCM weight is 0)"
	ElseIf kind == 2 && WFetch <= 0
		Return "off|you do not give fetch errands (MCM weight is 0)"
	ElseIf kind == 5 && WBreed <= 0
		Return "off|you do not give breeding errands (MCM weight is 0)"
	EndIf
	Return ""
EndFunction

; PETPLAY-AI (0.14.0): каталог-строка одного поручения по типу (формат -
; MPN_Blocks.Row): "имя|теги|code|текст". Строки меню - прежние, дословно.
; Тег town: поручениям нужны люди - правило смысла ядра не предлагает их
; в данжах и wilderness. "" = неизвестный тип.
String Function MPN_ErrandRow(Int kind)
	String nm = ""
	String line = ""
	If kind == 1
		nm = "Delivery"
		line = "Delivery - have your pet carry a package of yours to someone nearby"
	ElseIf kind == 2
		nm = "Fetch"
		line = "Fetch - have your pet bring back a package someone nearby is holding for you"
	ElseIf kind == 5
		nm = "Breeding"
		line = "Breeding - you bring a tame animal for your pet"
	Else
		Return ""
	EndIf
	Return MPN_Blocks.Row(nm, "town", MPN_ErrandBlockReason(kind), line)
EndFunction

; PETPLAY-AI (0.14.0): каталог-строка по имени типа из меню нейросети
; (для действия AssignErrand). "" = неизвестное имя.
String Function MPN_ErrandRowByType(String nm)
	Return MPN_ErrandRow(MPN_ErrandKindByName(nm))
EndFunction

; PETPLAY-AI (0.14.0): КАТАЛОГ поручений массивом строк - по каждому типу,
; включая блокнутый (прежде - пул только из доступных,
; MPN_ErrandMenuLines; в данжах и wilderness пул был пуст по MPN_LocClass -
; теперь это правило смысла ядра по тегу town). Статусы и выборку "x из y"
; строит мост.
String[] Function MPN_ErrandCatalog()
	; PETPLAY-AI (0.19.1): Solicitation (тип 4) убран из нашего мода - в
	; каталоге три поручения (см. MPN_ErrandKindByName)
	; PETPLAY-AI (0.23.5): Breeding (тип 5) требует More Nasty Critters - без него
	; поручения нет ни на панели, ни у владельца (в самом MP проверки нет -
	; сцена просто не стартует). 0.23.2 держал его в трюках - по решению
	; пользователя 2026-12-17 это снова поручение
	Int n = 3
	If !MPN_MncInstalled()
		n = 2
	EndIf
	Int[] kinds = new Int[3]
	kinds[0] = 1
	kinds[1] = 2
	kinds[2] = 5
	String[] rows = Utility.CreateStringArray(n)
	Int i = 0
	While i < n
		rows[i] = MPN_ErrandRow(kinds[i])
		i += 1
	EndWhile
	Return rows
EndFunction

; More Nasty Critters - креатурные анимации SexLab для сцены Breeding.
; Обычный и light-плагин - как MP проверяет свои ESL-моды (pc_PNO.Installed).
; PETPLAY-AI (0.23.2)
Bool Function MPN_MncInstalled()
	Return Game.GetModByName("MoreNastyCritters.esp") != 255 || Game.GetLightModByName("MoreNastyCritters.esp") != 65535
EndFunction
; ---------------------------------------------------------------------------
; Debug page
; ---------------------------------------------------------------------------
String Function DebugNewTarget()
	If mode != 1 && mode != 2 && mode != 4
		Return "no errand with a person is running"
	EndIf
	Actor a = FindTarget(target)
	If !a
		Return "nobody else suitable nearby"
	EndIf
	SetTarget(a)
	Debug.Notification("Your errand is now for " + a.GetDisplayName() + ".")
	Return ""
EndFunction

Function DebugAbandon()
	If mode == 0
		Return
	EndIf
	Player().RemoveItem(OwnersPackage(), Player().GetItemCount(OwnersPackage()), True)
	Finish(False)
EndFunction

; ---------------------------------------------------------------------------
; Counters - kept in StorageUtil (saved with the game), so any script can read them:
;   StorageUtil.GetIntValue(None, "pc_pq_PackagesDelivered")
; Keys: ErrandsCompleted, PackagesDelivered, PackagesFetched, PartnersSolicited,
;       Breedings, PairBreedings, WolvesMounted, IceWolvesMounted, DogsMounted,
;       ChaurusMounted, SabreCatsMounted, FlameAtronachsMounted, HorsesMounted
; ---------------------------------------------------------------------------
Int breedPick = -1

Function AddCount(String countKey, Int n)
	If countKey != ""
		StorageUtil.AdjustIntValue(None, "pc_pq_" + countKey, n)
	EndIf
EndFunction

Int Function GetCount(String countKey)
	Return StorageUtil.GetIntValue(None, "pc_pq_" + countKey, 0)
EndFunction

; same order as StartBreed's list
String Function AnimalKey(Int i)
	String[] k = new String[7]
	k[0] = "WolvesMounted"
	k[1] = "IceWolvesMounted"
	k[2] = "DogsMounted"
	k[3] = "ChaurusMounted"
	k[4] = "SabreCatsMounted"
	k[5] = "FlameAtronachsMounted"
	k[6] = "HorsesMounted"
	If i < 0 || i > 6
		Return ""
	EndIf
	Return k[i]
EndFunction

Function ResetCounts()
	String[] k = CountKeys()
	Int i = 0
	While i < k.Length
		StorageUtil.UnsetIntValue(None, "pc_pq_" + k[i])
		i += 1
	EndWhile
EndFunction

String[] Function CountKeys()
	String[] k = new String[13]
	k[0] = "ErrandsCompleted"
	k[1] = "PackagesDelivered"
	k[2] = "PackagesFetched"
	k[3] = "PartnersSolicited"
	k[4] = "Breedings"
	k[5] = "PairBreedings"
	k[6] = "WolvesMounted"
	k[7] = "IceWolvesMounted"
	k[8] = "DogsMounted"
	k[9] = "ChaurusMounted"
	k[10] = "SabreCatsMounted"
	k[11] = "FlameAtronachsMounted"
	k[12] = "HorsesMounted"
	Return k
EndFunction

String[] Function CountLabels()
	String[] k = new String[13]
	k[0] = "Errands completed"
	k[1] = "Packages delivered"
	k[2] = "Packages fetched"
	k[3] = "Partners solicited"
	k[4] = "Breedings"
	k[5] = "Pair breedings"
	k[6] = "Wolves mounted"
	k[7] = "Ice wolves mounted"
	k[8] = "Dogs mounted"
	k[9] = "Chaurus mounted"
	k[10] = "Sabre cats mounted"
	k[11] = "Flame atronachs mounted"
	k[12] = "Horses mounted"
	Return k
EndFunction

String Function StatusText()
	If mode == 0
		Return "none"
	EndIf
	String who = ""
	If target
		who = " (" + target.GetDisplayName() + ")"
	EndIf
	If mode == 1
		Return "deliver the package" + who
	ElseIf mode == 2
		Return "pick up a package" + who
	ElseIf mode == 3
		Return "bring the package back"
	ElseIf mode == 4
		Return "promised to someone" + who
	EndIf
	Return "breeding"
EndFunction
