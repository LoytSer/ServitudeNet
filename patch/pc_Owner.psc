Scriptname pc_Owner extends Quest
{Mothra's Petplay - your owner, your bond, and the shells for punishments and playmates.

 OWNERSHIP: ask any follower or spouse Skyrim is a cruel world and I need some
 assistance. Would you, perhaps, be my owner? You can have one owner. Spouses who
 aren't your owner (and other followers) are your playmates. I don't want to be your
 pet anymore. ends it.

 BOND (-25 to 100) with your owner, in five ranks:
   0 Disgraced (-25-0), 1 New Owner (1-24), 2 Trusted (25-49), 3 Devoted (50-74),
   4 Bonded (75-100). Punishments you receive lower it.
 A follower starts at 10, a spouse at 55; a follower-owner who marries you: +35.

 TONE: each rank has a tone (MCM, Owner page), which story texts use:
   0 Cruel, 1 Apathetic, 2 Teasing (the original texts), 3 Wholesome, 4 Adoring
 Default: Disgraced Cruel, New Owner Apathetic, Trusted Teasing, Devoted Teasing,
 Bonded Adoring. MORE TONES: see ToneCount / ToneName / ToneFallback below.

 PUNISHMENTS: an offense (a broken deal, being arrested...) is punished right away -
 a story box from your owner, the bond drops, and optionally a whole rank and a share
 of your gold as compensation (Owner page settings, both off by default).

 PLAYMATES (shell): followers and spouses who aren't your owner. Each has a fondness
 value (StorageUtil, on the actor). No playmate events yet.

 Other scripts: StorageUtil.GetFloatValue(None, pc_bond) / GetIntValue(None, pc_bondRank).}

; ---- settings ----
Int[] Property ToneForRank Auto Hidden        ; 5 entries, tone per bond rank
Float Property FollowerStartBond = 10.0 Auto Hidden
Float Property SpouseStartBond = 55.0 Auto Hidden
Float Property MarriageBoost = 35.0 Auto Hidden

; ---- state ----
Float Property Bond = 10.0 Auto Hidden
Int Property Debt = 0 Auto Hidden             ; punishment debt (shell)
Bool wasSpouse = False
Bool initDone = False
Int lastRank = -1

Int Property TONE_CRUEL = 0 AutoReadOnly
Int Property TONE_APATHETIC = 1 AutoReadOnly
Int Property TONE_TEASING = 2 AutoReadOnly
Int Property TONE_WHOLESOME = 3 AutoReadOnly
Int Property TONE_ADORING = 4 AutoReadOnly

; ---------------------------------------------------------------------------
; Forms
; ---------------------------------------------------------------------------
pc_DealsQuest Function Deals()
	Return Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

pc_SpouseMCM Function MCM()
	Return Game.GetFormFromFile(0x00199B44, "MothrasPetplay.esp") as pc_SpouseMCM
EndFunction

pp_lib Function Lib()
	Return Deals().lib
EndFunction

pp_marriageMain Function Main()
	Return Lib().marriage
EndFunction

Actor Function Player()
	Return Game.GetPlayer()
EndFunction

; the owner, or None
Actor Function Owner()
	pp_marriageMain m = Main()
	If m && m.IsRunning() && m.GetStage() >= 200
		Return m.spouse
	EndIf
	Return None
EndFunction

Bool Function HasOwner()
	Return Owner() != None
EndFunction

String Function OwnerName()
	Actor o = Owner()
	If o
		Return o.GetDisplayName()
	EndIf
	Return "nobody"
EndFunction

Faction Function MarriedFaction()
	Return Game.GetFormFromFile(0x000C6472, "Skyrim.esm") as Faction    ; PlayerMarriedFaction
EndFunction

Faction Function FollowerFaction()
	Return Game.GetFormFromFile(0x0005C84E, "Skyrim.esm") as Faction    ; CurrentFollowerFaction
EndFunction

Faction Function MarasSpouseFaction()
	Return Game.GetFormFromFile(0x00199B43, "MothrasPetplay.esp") as Faction  ; pc_MarasSpouseFaction (only with MARAS)
EndFunction

Bool Function IsSpouse(Actor a)
	If !a
		Return False
	EndIf
	Faction mf = MarasSpouseFaction()
	Return a.IsInFaction(MarriedFaction()) || (mf && a.IsInFaction(mf)) || a.GetRelationshipRank(Player()) >= 4
EndFunction

Bool Function IsFollower(Actor a)
	Return a && a.IsInFaction(FollowerFaction()) && a.GetFactionRank(FollowerFaction()) >= 0
EndFunction

; ---------------------------------------------------------------------------
; Bond
; ---------------------------------------------------------------------------
Float Property BOND_MIN = -25.0 AutoReadOnly
Float Property BOND_MAX = 100.0 AutoReadOnly
Int Property RANK_COUNT = 5 AutoReadOnly

Int Function Rank()
	If Bond >= 75.0
		Return 4
	ElseIf Bond >= 50.0
		Return 3
	ElseIf Bond >= 25.0
		Return 2
	ElseIf Bond > 0.0
		Return 1
	EndIf
	Return 0
EndFunction

String Function RankName(Int r)
	If r == 4
		Return "Bonded"
	ElseIf r == 3
		Return "Devoted"
	ElseIf r == 2
		Return "Trusted"
	ElseIf r == 1
		Return "New Owner"
	EndIf
	Return "Disgraced"
EndFunction

; ---------------------------------------------------------------------------
; TONES. To add a tone later:
;   1. raise ToneCount()
;   2. give it a name in ToneName()
;   3. say in ToneFallback() which tone its texts fall back to while it has none
;   4. write its texts (pc_Texts.EventText and the boxes in this script: If tone == N)
; The MCM lists every tone up to ToneCount() automatically.
; ---------------------------------------------------------------------------
Int Function ToneCount()
	Return 5
EndFunction

String Function ToneName(Int t)
	If t == 0
		Return "Cruel"
	ElseIf t == 1
		Return "Apathetic"
	ElseIf t == 2
		Return "Teasing"
	ElseIf t == 3
		Return "Wholesome"
	ElseIf t == 4
		Return "Adoring"
	; ElseIf t == 5
	;	Return "New tone"
	EndIf
	Return "Teasing"
EndFunction

; which built-in tone a tone's missing texts fall back to (Teasing = the original texts)
Int Function ToneFallback(Int t)
	If t >= 0 && t <= 4
		Return t
	EndIf
	Return 2
EndFunction

Function SetupTones()
	If ToneForRank && ToneForRank.Length == 4
		; from the four-rank version: Disgraced (Cruel) goes in front
		Int[] old = ToneForRank
		ToneForRank = new Int[5]
		ToneForRank[0] = 0
		ToneForRank[1] = old[0]
		ToneForRank[2] = old[1]
		ToneForRank[3] = old[2]
		ToneForRank[4] = old[3]
	EndIf
	If !ToneForRank || ToneForRank.Length != 5
		ToneForRank = new Int[5]
		ToneForRank[0] = 0      ; Disgraced: Cruel
		ToneForRank[1] = 1      ; New Owner: Apathetic
		ToneForRank[2] = 2      ; Trusted: Teasing
		ToneForRank[3] = 2      ; Devoted: Teasing
		ToneForRank[4] = 4      ; Bonded: Adoring
	EndIf
EndFunction

Int Function DefaultTone(Int r)
	Int[] d = new Int[5]
	d[0] = 0
	d[1] = 1
	d[2] = 2
	d[3] = 2
	d[4] = 4
	Return d[r]
EndFunction

; the tone the owner speaks in right now (texts that don't exist for it yet use
; ToneFallback(Tone()))
Int Function Tone()
	SetupTones()
	Return ToneForRank[Rank()]
EndFunction

; the tone chosen for the current rank, as set in the MCM
Int Function ChosenTone()
	SetupTones()
	Return ToneForRank[Rank()]
EndFunction

Function SetBond(Float v)
	Bond = PapyrusUtil.ClampFloat(v, BOND_MIN, BOND_MAX)
	StorageUtil.SetFloatValue(None, "pc_bond", Bond)
	StorageUtil.SetIntValue(None, "pc_bondRank", Rank())
EndFunction

; for other mods (A Pet's Training): who owns you, your bond and its rank, in StorageUtil
; (pc_owner = the owner actor or None, pc_bond, pc_bondRank = 0-4, -1 without an owner)
Function Publish()
	Actor o = None
	If HasOwner()
		o = Owner()
	EndIf
	StorageUtil.SetFormValue(None, "pc_owner", o)
	StorageUtil.SetFloatValue(None, "pc_bond", Bond)
	If o
		StorageUtil.SetIntValue(None, "pc_bondRank", Rank())
	Else
		StorageUtil.SetIntValue(None, "pc_bondRank", -1)
	EndIf
EndFunction

; why: shown in the log
; PETPLAY-AI (0.33.0): в AI-режиме bond Petplay заморожен (решение пользователя):
; bond для ИИ - число ядра ServitudeNet (ключ MPN_Bond), с этим Mod не сводится;
; свои +bond за сцену, поручение, миску и отчёт Petplay не начисляет, ранг не
; меняет - и его уведомления "Your bond with ... has grown / has weakened"
; не спорят с нашим числом. Вне AI-режима - как в ванили.
Function AddBond(Float amount, String why)
	If MPN_AIOn()
		Return
	EndIf
	If !HasOwner() || amount == 0.0
		Return
	EndIf
	Int before = Rank()
	SetBond(Bond + amount)
	Lib().log("[owner] bond " + amount + " (" + why + ") -> " + Bond)
	Int after = Rank()
	If after != before
		RankChanged(before, after)
	EndIf
	lastRank = after
EndFunction

Function RankChanged(Int before, Int after)
	String o = OwnerName()
	If after > before
		Debug.Notification("Your bond with " + o + " has grown: " + RankName(after) + ".")
	Else
		Debug.Notification("Your bond with " + o + " has weakened: " + RankName(after) + ".")
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; Becoming someone's pet (pc_TIF_OwnerAsk)
; ---------------------------------------------------------------------------
Function Asked(Actor who)
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 40
		Utility.WaitMenuMode(0.25)
		waited += 1
	EndWhile
	Utility.Wait(0.5)
	If HasOwner()
		Debug.Notification("You already have an owner.")
		Return
	EndIf
	Begin(who)
EndFunction

Function Begin(Actor who)
	pc_SpouseMCM m = MCM()
	pp_lib lib = Lib()
	If !m.Choose(who)
		Return
	EndIf
	; start Mothra's Petplay with this owner and skip Pet Project's old courtship
	If !Main().IsRunning()
		lib.marriageStarted = False
		lib.checkMarriage()
	EndIf
	Utility.Wait(1.0)
	pp_marriageMain mm = Main()
	If !mm.IsRunning() || mm.spouse != who
		Debug.MessageBox("Mothra's Petplay couldn't make " + who.GetDisplayName() + " your owner (the marriage quest didn't start). Try again in a moment, or use the Owner page.")
		Return
	EndIf
	If mm.GetStage() < 200
		mm.debugSkipToPet()
	EndIf
	Deals().RepairSpouseLinks()
	; PETPLAY-AI (0.26.0): ошейник выбран в ServitudeNet (категория Devices) -
		; надеть его. Ошейник самого Petplay не надевается никогда (0.28.1):
	; equipPetCollar молчит (см. patch/pp_lib.psc)
	If SN_Collar.Active()
		MPN_CollarOn()
	EndIf
	Bool spouse = IsSpouse(who)
	wasSpouse = spouse
	initDone = True
	Debt = 0
	If spouse
		SetBond(SpouseStartBond)
	Else
		SetBond(FollowerStartBond)
	EndIf
	lastRank = Rank()
	Lib().log("[owner] " + who.GetDisplayName() + " is now your owner (bond " + Bond + ")")
	; PETPLAY-AI (0.30.0): в AI-режиме старт отношений озвучивает мост - наррация
	; владельцу своим словом (MPN_Bridge ArmStartWord); текст Petplay тогда не
	; нужен. Вне AI-режима - как было
	If !MPN_AIOn()
		Story(BeginText(who, spouse))
	EndIf
EndFunction

String Function BeginText(Actor who, Bool spouse)
	String o = who.GetDisplayName()
	Int t = ToneFallback(Tone())
	If spouse
		If t == 0
			Return o + " looks at you for a long moment, then smiles in a way you've never seen before.\n\n\"Finally. I wondered how long you'd make me wait.\"\n\nThe collar closes around your throat with a cold little click. \"Mine. Don't forget it.\""
		ElseIf t == 1
			Return o + " shrugs, as if you'd asked them to pass the bread.\n\n\"If that's what you want.\"\n\nThe collar goes on. \"You'll do as you're told, then. That's all.\""
		ElseIf t == 3
			Return o + "'s eyes go soft.\n\n\"Oh, love. You don't have to face any of it alone. Not anymore.\"\n\nThe collar is fastened gently, almost reverently. \"I'll take good care of you. I promise.\""
		ElseIf t == 4
			Return o + " pulls you into a hug so tight it squeezes the breath out of you.\n\n\"Yes! Yes, yes, a thousand times yes! My spouse AND my pet - I'm the luckiest person in Skyrim!\"\n\nThe collar goes on between kisses."
		EndIf
		Return o + " grins slowly.\n\n\"My spouse... and my pet? Oh, I like the sound of that.\"\n\nThe collar clicks shut. \"Don't worry, sweetheart. I'll take very good care of you. Mostly.\""
	EndIf
	If t == 0
		Return o + " circles you once, appraising, like livestock at market.\n\n\"Fine. I'll own you. But understand what that means: you're property now. Property doesn't argue.\"\n\nThe collar snaps shut. It's tight. It's meant to be."
	ElseIf t == 1
		Return o + " considers you for a moment.\n\n\"Alright. I suppose someone has to look after you.\"\n\nThe collar goes on with no ceremony at all. \"Do what I say and we'll get along.\""
	ElseIf t == 3
		Return o + " takes both your hands.\n\n\"You've been through enough out there. Let me carry some of it.\"\n\nThe collar is fastened carefully. \"You're mine to look after now. Okay?\""
	ElseIf t == 4
		Return o + " lights up like you've handed them the moon.\n\n\"Really? Me? Oh, you won't regret this. You're going to be the most spoiled pet in all of Skyrim.\"\n\nThe collar goes on, and they can't stop smiling at it."
	EndIf
	Return o + " raises an eyebrow, then laughs.\n\n\"Well, well. Asking for a leash, are we?\" They hook a finger under your chin. \"Alright, pet. You're mine.\"\n\nThe collar clicks shut. \"Let's see how well-behaved you can be.\""
EndFunction

; ---------------------------------------------------------------------------
; Leaving your owner (pc_TIF_OwnerLeave)
; ---------------------------------------------------------------------------
Function LeaveAsked(Actor who)
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 40
		Utility.WaitMenuMode(0.25)
		waited += 1
	EndWhile
	Utility.Wait(0.5)
	Message conf = Game.GetFormFromFile(0x00199C2F, "MothrasPetplay.esp") as Message
	If conf && conf.Show() != 0
		Debug.Notification("You stay.")
		Return
	EndIf
	Story(LeaveText(who))
	EndOwnership()
EndFunction

String Function LeaveText(Actor who)
	String o = who.GetDisplayName()
	Int t = ToneFallback(Tone())
	If t == 0
		Return o + "'s face goes cold.\n\n\"Fine. Go. See how long you last out there without someone to hold your leash.\"\n\nThe collar comes off - roughly."
	ElseIf t == 1
		Return o + " shrugs.\n\n\"Suit yourself.\" The collar comes off. That's it. That's the whole goodbye."
	ElseIf t == 3
		Return o + " is quiet for a moment, then nods.\n\n\"If that's what you need, I understand.\" The collar comes off, carefully. \"I'm still here. Whatever you decide.\""
	ElseIf t == 4
		Return o + "'s lip trembles.\n\n\"But... you're my pet. My favourite pet.\" A long, unhappy sigh, and the collar comes off.\n\n\"If you ever change your mind - I'll be waiting. I'll ALWAYS be waiting.\""
	EndIf
	Return o + " sighs dramatically.\n\n\"Bored of me already? Fine, fine.\" The collar comes off. \"You'll be back. They always come back.\""
EndFunction

; ends Mothra's Petplay with this owner: devices off, deals and events over, Pet Project stopped
Function EndOwnership()
	pp_lib lib = Lib()
	pc_DealsQuest d = Deals()
	pp_marriageMain mm = Main()
	Actor old = Owner()
	If old
		old.RemoveFromFaction(d.pc_DealSpouseFaction)
	EndIf
	d.ClearStuckEvent()
	d.EndAllDeals()
	d.PunishPending = False
	pc_PetQuests pq = Game.GetFormFromFile(0x00199C0E, "MothrasPetplay.esp") as pc_PetQuests
	If pq && pq.Active()
		pq.DebugAbandon()
	EndIf
	lib.unequipPetArmbinder()
	lib.unequipAllCommonItems()
	; PETPLAY-AI (0.26.0): ошейник, выбранный в ServitudeNet, уходит вместе с
	; остальным (снимет только его и только если надет именно он)
	SN_Collar.TakeOff(lib.player, SN_Collar.Choice())
	If mm.ticker
		mm.ticker.Stop()
	EndIf
	If mm.mp
		mm.mp.Stop()
	EndIf
	lib.rm.Stop()
	lib.em.Stop()
	lib.internalEvents.Stop()
	mm.Stop()
	lib.marriageStarted = False
	MCM().ClearChoice()
	SetBond(0.0)
	Debt = 0
	initDone = False
	wasSpouse = False
	lastRank = -1
	Lib().log("[owner] ownership ended")
EndFunction

; PETPLAY-AI (0.26.0): ошейник по выбору игрока (ServitudeNet, категория
; Devices; сам ошейник - ядро, SN_Collar). Зовётся из Begin при старте
; отношений и из моста (MPN_Bridge.CollarApplyNow), когда выбор сменён при
; живых отношениях. prev - прежний выбор (0 = "No collar"): он нужен, чтобы
; снять прежде выбранный DD, когда игрок выбрал "No collar". PETPLAY-AI
; (0.28.1): при "No collar" ошейника нет вовсе - ошейник самого Petplay тоже
; не надевается (предмет квестовый, снять его умеет только Petplay)
Function MPN_CollarOn(Int prev = -1)
	pp_lib l = Lib()
	If !l
		Return
	EndIf
	Actor pl = l.player
	If !SN_Collar.Active()
		; "No collar": наш прежде выбранный - снять, ошейник самого Petplay не
		; надевать (надетый - снять)
		If prev > 0
			SN_Collar.TakeOff(pl, prev)
		EndIf
		If pl.IsEquipped(l.collarScript)
			l.unequipPetCollar()
		EndIf
		Return
	EndIf
	If pl.IsEquipped(l.collarScript)
		l.unequipPetCollar()
	EndIf
	Bool ok = SN_Collar.PutOn(pl, True)
	; смена одного нашего ошейника на другой: DD оставляет прежний предмет в
	; инвентаре (его замена старый не уничтожает) - убираем
	If ok && prev > 0 && prev != SN_Collar.Choice()
		SN_Collar.Discard(pl, prev)
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; Heartbeat (every 15 game minutes, from pc_DealsQuest)
; ---------------------------------------------------------------------------
Function Tick()
	Publish()
	SetupTones()
	Actor o = Owner()
	GlobalVariable g = Game.GetFormFromFile(0x00199C28, "MothrasPetplay.esp") as GlobalVariable   ; pc_HasOwner
	If g
		g.SetValue((o != None) as Float)
	EndIf
	If !o
		Return
	EndIf
	If !initDone
		; a save from before ownership existed: the current spouse becomes the owner
		initDone = True
		pc_SpouseMCM m = MCM()
		If m.ChosenActor != o
			m.Choose(o)
		EndIf
		wasSpouse = IsSpouse(o)
		If wasSpouse
			SetBond(SpouseStartBond)
		Else
			SetBond(FollowerStartBond)
		EndIf
		lastRank = Rank()
		Return
	EndIf
	; your follower-owner married you
	Bool sp = IsSpouse(o)
	If sp && !wasSpouse
		wasSpouse = True
		AddBond(MarriageBoost, "married")
		Story(MarriedText(o))
	EndIf
	wasSpouse = sp
EndFunction

String Function MarriedText(Actor who)
	String o = who.GetDisplayName()
	Int t = ToneFallback(Tone())
	If t == 0
		Return "Married now. " + o + " tugs your collar, satisfied.\n\n\"Signed, sealed, and owned twice over. You're not going anywhere, ever.\""
	ElseIf t == 1
		Return o + " glances at the ring, then at your collar.\n\n\"Well. That settles it, I suppose.\" A pause. Then, quieter: \"...I'm glad.\""
	ElseIf t == 3
		Return o + " holds your hand and doesn't let go for the rest of the day.\n\n\"My spouse. My pet. My whole heart, honestly.\" A kiss on your collar. \"I'll keep you safe. Always.\""
	ElseIf t == 4
		Return o + " can't stop showing everyone the ring - and your collar.\n\n\"MY spouse! And MY pet! Isn't my pet the cutest spouse you've ever seen?\"\n\nYou've never been squeezed so hard in your life."
	EndIf
	Return o + " laughs and kisses the top of your head.\n\n\"Married to my own pet. The scandal!\" A playful tug on your collar. \"Now you really can't get rid of me.\""
EndFunction

; PETPLAY-AI (0.9.0): в AI-режиме сторибоксы не показываются - в них реплики
; владельца и повествование за него, а в AI-режиме владелец говорит только
; через LLM. Текст уходит мосту (ModEvent "MPN_Story": тихое событие в историю
; SkyrimNet + мысль персонажа игрока). MCM-тогл "MPN_StoryBoxes" возвращает
; ванильные боксы.
Function Story(String t)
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

; ---------------------------------------------------------------------------
; Punishments - an offense is punished right away (pc_DealsQuest queues it until
; nothing else is on screen): story box, bond loss, gold taken as compensation
; ---------------------------------------------------------------------------
Bool Property PunishDropRank Auto Hidden       ; drop at least to the next lower rank
Int Property PunishBondLoss Auto Hidden        ; bond lost per punishment (at least)
Bool Property PunishTakeGold Auto Hidden       ; owner takes gold as compensation
Int Property PunishGoldPct Auto Hidden         ; % of the gold you carry
Int Property PunishGoldMin Auto Hidden         ; at least this much (if you have it)
Int Property PunishGoldMax Auto Hidden         ; at most this much (0 = no cap)
Int Property PunishCount Auto Hidden
Int Property PunishGoldTaken Auto Hidden
Int punishCfg = 0                              ; new settings on an old save: defaults once

Function PunishDefaults()
	If punishCfg >= 1
		Return
	EndIf
	punishCfg = 1
	PunishDropRank = False
	PunishBondLoss = 10
	PunishTakeGold = False
	PunishGoldPct = 10
	PunishGoldMin = 50
	PunishGoldMax = 1000
EndFunction

; something your owner punishes you for (pc_DealsQuest broken deals, pc_Jail arrests)
Function Offense(String what, Int weight)
	If !HasOwner()
		Return
	EndIf
	; PETPLAY-AI (0.42.0): в AI-режиме нарушений-«долгов» нет - ни долга, ни
	; очереди наказания, ни события мосту (слово пользователя 25.12.2026:
	; висящего нарушения не должно быть у нас вообще; рудиментом времён, когда
	; мод был только интеграцией, его назвал мой план 0.42.0). Правило, которое
	; Petplay рвёт сам, закрывает патч (pc_DealsQuest.MPNFailClose) и сообщает
	; владельцу фактом; арест владельцу не сообщается - моё решение из того же
	; плана. Вне AI-режима - как было
	If MPN_AIOn()
		Return
	EndIf
	Debt += weight
	StorageUtil.SetStringValue(None, "pc_lastOffense", what)
	StorageUtil.AdjustIntValue(None, "pc_offenses", 1)
	Lib().log("[punish] offense: " + what + " (+" + weight + ", debt " + Debt + ")")
	Deals().QueuePunish(what)
EndFunction

; ===========================================================================
; PETPLAY-AI: поверхность для моста MothrasPetplayAI (решения принимает нейросеть)
; ===========================================================================

; флаг AI-режима (StorageUtil на None; включает мост через MCM)
Bool Function MPN_AIOn()
	Return StorageUtil.GetIntValue(None, "MPN_AI", 0) == 1
EndFunction

; наказание по решению ИИ: та же механика, что Punish(), но без сторибокса -
; реплику владельца произносит нейросеть. Строгость задают параметры:
; bondLoss <= 0 -> значение MCM (PunishBondLoss), takeGold -> изъять компенсацию.
; Возвращает, сколько золота забрали (для отчёта в событии).
Int Function PunishSilent(String what, Float bondLoss = -1.0, Bool takeGold = False)
	PunishDefaults()
	If !HasOwner()
		Return 0
	EndIf
	Actor pl = Game.GetPlayer()
	Actor o = Owner()
	Int taken = 0
	If takeGold
		; явное решение ИИ перекрывает выключенный в MCM PunishTakeGold:
		; считаем долю напрямую (PunishDefaults() уже вызван выше)
		Form gold = Game.GetForm(0x0000000F)
		Int have = pl.GetItemCount(gold)
		taken = (have * PunishGoldPct) / 100
		If taken < PunishGoldMin
			taken = PunishGoldMin
		EndIf
		If PunishGoldMax > 0 && taken > PunishGoldMax
			taken = PunishGoldMax
		EndIf
		If taken > have
			taken = have
		EndIf
		If taken > 0
			If o
				pl.RemoveItem(gold, taken, True, o)
			Else
				pl.RemoveItem(gold, taken, True)
			EndIf
			PunishGoldTaken += taken
		EndIf
	EndIf
	Float loss = bondLoss
	If loss <= 0.0
		loss = PunishBondLoss as Float
	EndIf
	Float target = Bond - loss
	Int r = Rank()
	If PunishDropRank && r > 0 && target > RankFloor(r) - 1.0
		target = RankFloor(r) - 1.0
	EndIf
	If target < BOND_MIN
		target = BOND_MIN
	EndIf
	AddBond(target - Bond, "punished: " + what)
	Debt = 0
	PunishCount += 1
	StorageUtil.AdjustIntValue(None, "pc_punishments", 1)
	Lib().log("[punish] (ai) " + what + ": bond " + Bond + ", gold " + taken)
	Return taken
EndFunction

; the gold your owner would take right now
Int Function PunishGoldFor(Int have)
	PunishDefaults()
	If !PunishTakeGold || PunishGoldPct <= 0 || have <= 0
		Return 0
	EndIf
	Int want = (have * PunishGoldPct) / 100
	If want < PunishGoldMin
		want = PunishGoldMin
	EndIf
	If PunishGoldMax > 0 && want > PunishGoldMax
		want = PunishGoldMax
	EndIf
	If want > have
		want = have
	EndIf
	Return want
EndFunction

Float Function RankFloor(Int r)
	If r >= 4
		Return 75.0
	ElseIf r == 3
		Return 50.0
	ElseIf r == 2
		Return 25.0
	ElseIf r == 1
		Return 1.0
	EndIf
	Return BOND_MIN
EndFunction

; carried out by pc_DealsQuest.PunishTick when nothing else is happening
Function Punish(String what)
	PunishDefaults()
	If !HasOwner()
		Return
	EndIf
	Actor pl = Game.GetPlayer()
	Actor o = Owner()
	String on = OwnerName()
	String g = Deals().PetGirlWord()
	; compensation
	Form gold = Game.GetForm(0x0000000F)
	Int taken = PunishGoldFor(pl.GetItemCount(gold))
	If taken > 0
		If o
			pl.RemoveItem(gold, taken, True, o)
		Else
			pl.RemoveItem(gold, taken, True)
		EndIf
		PunishGoldTaken += taken
	EndIf
	; the talking-to
	String t = PunishText(ChosenTone(), on, g, OffenseWhy(what))
	If taken > 0
		t += "\n\n" + on + " takes " + taken + " gold from your purse. \"Compensation.\""
	EndIf
	Story(t)
	; the bond
	Int r = Rank()
	Float target = Bond - (PunishBondLoss as Float)
	If PunishDropRank && r > 0 && target > RankFloor(r) - 1.0
		target = RankFloor(r) - 1.0
	EndIf
	If target < BOND_MIN
		target = BOND_MIN
	EndIf
	AddBond(target - Bond, "punished: " + what)
	Debt = 0
	PunishCount += 1
	StorageUtil.AdjustIntValue(None, "pc_punishments", 1)
	Lib().log("[punish] " + what + ": bond " + Bond + ", gold " + taken)
EndFunction

; what you did, as your owner says it ("...you broke our deal...")
String Function OffenseWhy(String what)
	If what == "broken deal"
		Return "you broke our deal"
	ElseIf what == "arrested"
		Return "the guards had to drag you in"
	EndIf
	Return what
EndFunction

String Function PunishText(Int tone, String o, String g, String why)
	If tone == TONE_CRUEL
		Return o + " grabs you by the collar and drags you close.\n\n\"Pathetic. And now " + why + ".\" A cold, hard stare. \"I expected nothing from you, and you still managed to disappoint me. Remember this, animal.\""
	ElseIf tone == TONE_APATHETIC
		Return o + " barely looks up.\n\n\"So " + why + ".\" A flat sigh. \"I'm disappointed, pet. Don't make me waste more time on you.\""
	ElseIf tone == TONE_WHOLESOME
		Return o + " kneels down to your level, looking genuinely hurt.\n\n\"Sweetheart... " + why + ". I'm really disappointed in you.\" A soft sigh and a hand on your cheek. \"I know you can do better. Let's not have this happen again, okay?\""
	ElseIf tone == TONE_ADORING
		Return o + "'s face falls.\n\n\"My precious little pet... " + why + "?\" A wounded pout. \"I'm SO disappointed. I still love you - you know I do - but you broke my heart a little today.\""
	EndIf
	Return o + " tuts and tilts your chin up with one finger.\n\n\"Oh, my little pet... " + why + "?\" A slow shake of the head. \"I'm very disappointed in you. Good " + g + "s don't do that - you'll have to earn your way back to me.\""
EndFunction

; (old shell) kept for older callers: a punishment carried out elsewhere
Function Punished(Int paid)
	Debt = PapyrusUtil.ClampInt(Debt - paid, 0, 9999)
	AddBond(-(paid as Float) * 1.5, "punished")
EndFunction

String Function DebtText()
	If Debt <= 0
		Return "none"
	ElseIf Debt < 4
		Return Debt + " (light)"
	ElseIf Debt < 8
		Return Debt + " (medium)"
	EndIf
	Return Debt + " (heavy)"
EndFunction

; ---------------------------------------------------------------------------
; Playmates (shell) - followers and spouses who aren't your owner
; ---------------------------------------------------------------------------
Bool Function IsPlaymate(Actor a)
	Return a && a != Owner() && a != Player() && !a.IsDead() && (IsFollower(a) || IsSpouse(a))
EndFunction

Actor[] Function PlaymatesNearby()
	Actor[] near = MiscUtil.ScanCellNPCs(Player(), 4000.0, None, True)
	Actor[] out = PapyrusUtil.ActorArray(near.Length)
	Int n = 0
	Int i = 0
	While i < near.Length
		If IsPlaymate(near[i])
			out[n] = near[i]
			n += 1
		EndIf
		i += 1
	EndWhile
	Return PapyrusUtil.ResizeActorArray(out, n)
EndFunction

Float Function Fondness(Actor a)
	Return StorageUtil.GetFloatValue(a, "pc_fondness", 20.0)
EndFunction

Function AddFondness(Actor a, Float amount)
	If a
		StorageUtil.SetFloatValue(a, "pc_fondness", PapyrusUtil.ClampFloat(Fondness(a) + amount, 0.0, 100.0))
	EndIf
EndFunction
