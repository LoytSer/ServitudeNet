Scriptname pc_DealsQuest extends Quest Conditional
{Mothra's Petplay - Deals. The spouse makes the pet wear or do something for twelve
 hours (ideas from Devious Followers' modular deals, rebuilt for Mothra's Petplay).
 Offers come from the "Deals" event (home / city entry). Done = "Good girl".
 Broken = your owner punishes you right away (pc_Owner.Punish).}

pp_lib Property lib Auto
pp_eventManager Property em Auto
GlobalVariable Property pc_DealTalkMode Auto   ; 0 none, 1 offer, 2 done, 3 broken, 4 skinny, 5 fat, 6 arousal low, 7 arousal high
GlobalVariable Property pc_DealOfferId Auto    ; deal id being offered
GlobalVariable Property pc_DealBarter Auto     ; (old barter interrupt - unused)
GlobalVariable Property pc_DealSellTarget Auto ; "sell yourself to N people" - picks the matching offer line
Faction Property pc_DealPaidFaction Auto       ; merchants/innkeepers already paid this deal
Package Property pc_DealFG Auto                ; spouse force greet (topic pc_DealTalk)
GlobalVariable Property pc_DealHumiliate Auto  ; 1 = "humiliate yourself" deal waiting for an NPC
Faction Property pc_BeggedFaction Auto         ; NPCs the pet begged from today
Faction Property pc_DealSpouseFaction Auto     ; marks the spouse (excluded from NPC-only dialogue)
GlobalVariable Property pc_PetArousal Auto     ; pet's SLO Aroused arousal (0-100), for conditions
GlobalVariable Property pc_SpouseArousal Auto  ; spouse's arousal

Int Property NUM_DEALS = 33 AutoReadOnly
Int Property MAX_SLOTS = 10 AutoReadOnly
Float Property DEAL_HOURS = 12.0 AutoReadOnly
String Property PAID_LIST = "pc_dealPaid" AutoReadOnly

; ---- settings (MCM) ----
Int Property MaxActive = 10 Auto Hidden
Bool[] Property DealOn Auto Hidden    ; old on/off switches (kept for older saves)
Int[] Property DealWeight Auto Hidden ; how often each deal is picked, 0 = never (MCM sliders)
Int Property DEFAULT_WEIGHT = 50 AutoReadOnly
Bool Property TrigHome = True Auto Hidden     ; (old switches, replaced by the chances below)
Bool Property TrigCity = True Auto Hidden
Bool Property TrigOther = True Auto Hidden
Bool Property TrigPoll = False Auto Hidden
; Deals run on their own (not through Petplay's event manager): chance per trigger, 0 = never
Int Property ChanceHome = 30 Auto Hidden      ; entering a home
Int Property ChanceCity = 40 Auto Hidden      ; entering a city or town
Int Property ChanceOther = 25 Auto Hidden     ; entering any other location
Int Property ChancePoll = 10 Auto Hidden       ; every game hour, anywhere
Int Property SellTarget = 3 Auto Hidden       ; "sell yourself out to N people" (1-10)
; weight / arousal talk cooldowns (game hours)
Float Property SkinnyHours = 12.0 Auto Hidden
Float Property FatHours = 10.0 Auto Hidden
Float Property ArousalHours = 8.0 Auto Hidden
Float lastPoll = 0.0
Bool Property Paused = False Auto Hidden      ; Mothra's Petplay paused from the debug page
Bool Property WeightTalks = True Auto Hidden   ; spouse comments on a very low / high body weight
Bool Property PetPlug = False Auto Hidden       ; Pet Life: wear Pet Project's pet plug (vibrations, shocks) - off by default
Bool plugWasOn = False
Bool Property ChastityBelt = False Auto Hidden  ; Pet Life: wear Pet Project's chastity belt again - off by default
Bool beltWasOn = False
Bool Property PetCuffs = False Auto Hidden  ; Pet Life: Pet Project's arm + leg cuffs locked on - off by default
Bool cuffsWasOn = False
Float cuffsOffTry = 0.0
Bool Property ArousalTalks = True Auto Hidden  ; spouse reacts to a very low / high arousal (plug vibrates)
Float lastSkinny = 0.0
Float lastFat = 0.0
Float lastArousalTalk = 0.0

Float pausedAt = 0.0

; ---- state ----
Int[] slotDeal      ; deal id, 0 = free
Float[] slotEnd     ; game time the deal ends
Int[] slotPhase     ; 1 active, 2 done (waiting for talk), 3 broken (waiting for talk)
Armor[] slotItem    ; locked DD device(s) (inventory)
Armor[] slotItem2
Armor[] slotRend    ; their rendered (worn) parts
Armor[] slotRend2
Int[] slotLeft      ; drinks left
Int[] slotStrikes   ; failed checks in a row
Bool Property PunishPending = False Auto Hidden
Bool Property Ready = False Auto Hidden

ppc_eventSlot offerEvent
Int offerDeal = 0
Int talkSlot = -1
Float talkStarted = 0.0
Int talkTries = 0
; PETPLAY-AI: фаза, о которой мост уже уведомлён, по каждому слоту
; (0 = не уведомлён; не спамить каждый тик, даже когда ждут несколько сделок)
Int[] mpnNotifiedPhase
Bool Property PackageBlocked = False Auto Hidden   ; MARAS sent the spouse to its sandbox instead of our force greet
Bool blockWarned = False
Bool Property UseChainLeash = True Auto Hidden    ; use LeashFramework's visible chain when installed
Int Property ChainStyle = 0 Auto Hidden           ; 0 chain, 1 long chain, 2 extra long chain
Bool followChain = False                          ; chain shown while a scene walks the pet behind the spouse
Bool Property KennelBusy = False Auto Hidden   ; Time in the Kennel is running - no deal offers meanwhile

; ===========================================================================
; Setup
; ===========================================================================
Event OnInit()
	Setup()
EndEvent

Function Setup()
	If Ready
		If !slotRend     ; saves from before rendered-device tracking
			slotRend = new Armor[10]
			slotRend2 = new Armor[10]
		EndIf
		GrowSlots()
		If DealOn.Length < NUM_DEALS + 1
			DealOn = Utility.ResizeBoolArray(DealOn, NUM_DEALS + 1, True)
		EndIf
		SetupWeights()
		Return
	EndIf
	DealOn = Utility.CreateBoolArray(NUM_DEALS + 1, True)
	DealWeight = Utility.CreateIntArray(NUM_DEALS + 1, DEFAULT_WEIGHT)
	Int dw = 1
	While dw <= NUM_DEALS
		DealWeight[dw] = DefaultWeight(dw)
		dw += 1
	EndWhile
	slotDeal = Utility.CreateIntArray(MAX_SLOTS)
	slotEnd = Utility.CreateFloatArray(MAX_SLOTS)
	slotPhase = Utility.CreateIntArray(MAX_SLOTS)
	slotItem = new Armor[10]
	slotItem2 = new Armor[10]
	slotRend = new Armor[10]
	slotRend2 = new Armor[10]
	slotLeft = Utility.CreateIntArray(MAX_SLOTS)
	slotStrikes = Utility.CreateIntArray(MAX_SLOTS)
	Ready = True
	RegisterForSingleUpdateGameTime(0.1)
EndFunction

; Default "how often" weight for each deal (new games, and the R key on the MCM slider)
Int Function DefaultWeight(Int id)
	If id == 25
		Return 70
	ElseIf id == 30
		Return 60
	ElseIf id == 23 || id == 26 || id == 27 || id == 32 || id == 33
		Return 50
	ElseIf id == 22 || id == 24
		Return 40
	ElseIf id == 31
		Return 35
	ElseIf id == 29
		Return 30
	ElseIf id == 13 || id == 14 || id == 28
		Return 20
	ElseIf id == 3 || id == 4 || id == 6 || id == 7 || id == 9 || id == 10
		Return 10
	ElseIf id == 2
		Return 5
	EndIf
	Return 0
EndFunction

; Saves from before the weight sliders: switched-off deals start at 0, the rest at 50
Function SetupWeights()
	If DealWeight && DealWeight.Length >= NUM_DEALS + 1
		Return
	EndIf
	Int old = 0
	If DealWeight
		old = DealWeight.Length
		DealWeight = Utility.ResizeIntArray(DealWeight, NUM_DEALS + 1, DEFAULT_WEIGHT)
	Else
		DealWeight = Utility.CreateIntArray(NUM_DEALS + 1, DEFAULT_WEIGHT)
	EndIf
	Int id = old
	While id <= NUM_DEALS
		If id < DealOn.Length && !DealOn[id]
			DealWeight[id] = 0
		ElseIf id >= old && id > 0
			DealWeight[id] = DefaultWeight(id)
		EndIf
		id += 1
	EndWhile
EndFunction

; Saves made with 5 deal slots get 10
Function GrowSlots()
	If slotDeal.Length >= MAX_SLOTS
		Return
	EndIf
	slotDeal = Utility.ResizeIntArray(slotDeal, MAX_SLOTS)
	slotEnd = Utility.ResizeFloatArray(slotEnd, MAX_SLOTS)
	slotPhase = Utility.ResizeIntArray(slotPhase, MAX_SLOTS)
	slotLeft = Utility.ResizeIntArray(slotLeft, MAX_SLOTS)
	slotStrikes = Utility.ResizeIntArray(slotStrikes, MAX_SLOTS)
	slotItem = GrowArmor(slotItem)
	slotItem2 = GrowArmor(slotItem2)
	slotRend = GrowArmor(slotRend)
	slotRend2 = GrowArmor(slotRend2)
EndFunction

Armor[] Function GrowArmor(Armor[] old)
	Armor[] a = new Armor[10]
	Int i = 0
	While old && i < old.Length && i < 10
		a[i] = old[i]
		i += 1
	EndWhile
	Return a
EndFunction

; ===========================================================================
; Arousal (SLO Aroused NG through its SexLab Aroused API)
; ===========================================================================
Int Function PetArousal()
	If !lib.sla
		Return 0
	EndIf
	Return lib.sla.GetActorArousal(lib.player)
EndFunction

Int Function SpouseArousal()
	If !lib.sla || !em.spouse
		Return 0
	EndIf
	Return lib.sla.GetActorArousal(em.spouse)
EndFunction

Function UpdateArousal()
	pc_PetArousal.SetValue(PetArousal() as Float)
	pc_SpouseArousal.SetValue(SpouseArousal() as Float)
EndFunction

; ---- stuck events ----
String Function RunningEventName()
	String n = StorageUtil.GetStringValue(None, "pc_eventName", "")
	If n == ""
		Return "unknown (Pet Project)"
	EndIf
	Return n
EndFunction

; PETPLAY-AI (0.40.0): имя идущей сцены, какое видят игрок и владелец - сцены
; с изменой помечены (pp_eventManager.MPN_SceneShownName). Сам плагин сравнивает
; имя сцены со своим через RunningEventName() - её не трогаем
String Function MPN_RunningEventShown()
	If !em
		Return RunningEventName()
	EndIf
	Return em.MPN_SceneShownName(RunningEventName())
EndFunction

Float Function RunningEventHours()
	Float t = StorageUtil.GetFloatValue(None, "pc_eventStartedAt", 0.0)
	If t <= 0.0
		Return -1.0
	EndIf
	Return (Utility.GetCurrentGameTime() - t) * 24.0
EndFunction

; An event that broke halfway (for example while the spouse link was lost) never
; says it's done, and then no other event can ever start. Clear it.
Function ClearStuckEvent()
	lib.warn("[deals] clearing stuck event: " + RunningEventName())
	ppc_customEvent10 k = KennelSlot()
	If k
		k.ForceEnd("cleared from the Debug page")
	EndIf
	ppc_customEvent09 j = JarlSlot()
	If j
		j.ForceEnd("cleared from the Debug page")
	EndIf
	ppc_customEvent08 p = PillorySlot()
	If p
		p.ForceEnd("cleared from the Debug page")
	EndIf
	pc_Jail jl = Jail()
	If jl
		jl.ForceEnd()
	EndIf
	ppc_customEvent07 dr = DrinkSlot()
	If dr
		dr.ForceEnd("cleared from the Debug page")
	EndIf
	ppc_customEvent06 wk = WalkSlot()
	If wk
		wk.ForceEnd("cleared from the Debug page")
	EndIf
	em.setEventRunning(False)
	em.currentEvent = -1
	lib.restoreNpcGreetings()
	lib.zad.EnableEventProcessing()
EndFunction

Function CheckStuckEvent()
	If em.eventRunning && pc_DealTalkMode.GetValueInt() == 0
		Float h = RunningEventHours()
		If h < 0.0
			; started before Mothra's Petplay kept track: start counting now
			StorageUtil.SetFloatValue(None, "pc_eventStartedAt", Utility.GetCurrentGameTime())
		ElseIf h > 28.0      ; the longest Mothra's Petplay events take about a day
			ClearStuckEvent()
		EndIf
	EndIf
EndFunction

; ---- body weight (vanilla weight slider, 0-100) ----
Bool Function HasFood()
	Keyword food = Game.GetForm(0x0008CDEA) as Keyword   ; VendorItemFood
	Int n = lib.player.GetNumItems()
	Int i = 0
	While i < n
		Form f = lib.player.GetNthForm(i)
		If f && f.HasKeyword(food)
			Return True
		EndIf
		i += 1
	EndWhile
	Return False
EndFunction

Float Function BodyWeight()
	Return lib.player.GetActorBase().GetWeight()
EndFunction

; Why the spouse can't start a weight / arousal talk right now ("" = can)
String Function WhyNoMoodTalk()
	If Paused
		Return "Mothra's Petplay is paused"
	ElseIf !lib.marriage.IsRunning() || lib.marriage.GetStage() < 200
		Return "not a pet yet"
	ElseIf pc_DealTalkMode.GetValueInt() != 0
		Return "another talk is going"
	ElseIf em.eventRunning
		Return "an event is running: " + MPN_RunningEventShown()	; PETPLAY-AI (0.40.0): имя, какое видит владелец
	ElseIf !em.spouse || !em.isSpouseNearby()
		Return "spouse not nearby"
	ElseIf !SpouseFree()
		Return "spouse or you busy (combat, scene, dialogue)"
	EndIf
	Return ""
EndFunction

String Function WeightStatus()
	Float w = BodyWeight()
	Float now = Utility.GetCurrentGameTime()
	String t = (Math.Floor(w) as String)
	If !WeightTalks
		Return t + " (talks off)"
	ElseIf w <= 20.0
		If now - lastSkinny < SkinnyHours / 24.0
			Return t + " skinny - next food in " + (Math.Ceiling((lastSkinny + SkinnyHours / 24.0 - now) * 24.0) as String) + " h"
		EndIf
		Return t + " skinny - talk due"
	ElseIf w >= 80.0
		If now - lastFat < FatHours / 24.0
			Return t + " fat - next in " + (Math.Ceiling((lastFat + FatHours / 24.0 - now) * 24.0) as String) + " h"
		ElseIf !HasFood()
			Return t + " fat - no food to take"
		EndIf
		Return t + " fat - talk due"
	EndIf
	Return t + " (between 20 and 80: nothing to say)"
EndFunction

String Function ArousalStatus()
	Int a = PetArousal()
	Float now = Utility.GetCurrentGameTime()
	String t = (a as String)
	If !ArousalTalks
		Return t + " (talks off)"
	ElseIf a >= 10 && a < 90
		Return t + " (between 10 and 90: nothing to say)"
	ElseIf now - lastArousalTalk < ArousalHours / 24.0
		Return t + " - next talk in " + (Math.Ceiling((lastArousalTalk + ArousalHours / 24.0 - now) * 24.0) as String) + " h"
	EndIf
	Return t + " - talk due"
EndFunction

; Weight first (it's rarer), then arousal. Returns True if a talk started.
Bool Function CheckMoodTalks()
	If MPN_AIOn()
		Return False               ; PETPLAY-AI: слово о весе/возбуждении решает нейросеть
	EndIf
	If WhyNoMoodTalk() != ""
		Return False
	EndIf
	Float now = Utility.GetCurrentGameTime()
	If WeightTalks
		Float w = BodyWeight()
		If w <= 20.0 && now - lastSkinny >= SkinnyHours / 24.0
			lastSkinny = now
			StartTalk(4)
			Return True
		ElseIf w >= 80.0 && now - lastFat >= FatHours / 24.0 && HasFood()
			lastFat = now
			StartTalk(5)
			Return True
		EndIf
	EndIf
	If ArousalTalks && now - lastArousalTalk >= ArousalHours / 24.0
		Int a = PetArousal()
		If a < 10
			lastArousalTalk = now
			StartTalk(6)
			Return True
		ElseIf a >= 90
			lastArousalTalk = now
			StartTalk(7)
			Return True
		EndIf
	EndIf
	Return False
EndFunction

Function TalkArousal(Bool low)
	EndTalk()
	If !PetPlug
		Return                                                   ; no pet plug: the talk only
	ElseIf low
		lib.zad.VibrateEffectAsync(lib.player, 4, 60, False)     ; spice it up
	Else
		lib.zad.VibrateEffectAsync(lib.player, 5, 60, True)      ; tease only - no relief
	EndIf
EndFunction

Function TalkSkinny()
	EndTalk()
	Reward(PetBowl(), 1, 5, False)          ; food from your owner: a Pet Bowl
	RewardMoment()
EndFunction

Function TalkFat()
	EndTalk()
	Keyword food = Game.GetForm(0x0008CDEA) as Keyword
	Actor pl = lib.player
	Form[] take = Utility.CreateFormArray(128)
	Int c = 0
	Int n = pl.GetNumItems()
	Int i = 0
	While i < n && c < 128
		Form f = pl.GetNthForm(i)
		If f && f.HasKeyword(food) && !Game.IsObjectFavorited(f)
			take[c] = f
			c += 1
		EndIf
		i += 1
	EndWhile
	Int total = 0
	i = 0
	While i < c
		Int cnt = pl.GetItemCount(take[i])
		total += cnt
		pl.RemoveItem(take[i], cnt, True, em.spouse)
		i += 1
	EndWhile
	If total > 0
		Debug.Notification(em.spouse.GetDisplayName() + " took " + total + " food items from you.")
	EndIf
EndFunction

Event OnUpdateGameTime()
	; keep the 15-minute clock running even if something below fails
	RegisterForSingleUpdateGameTime(0.25)
	DailyReset()
	RepairSpouseLinks()
	CheckStuckEvent()
	UpdateArousal()
	CheckMoodTalks()
	JarlSlot().CheckPublicWhore()
	SurvivalTick()
	pc_Owner ow = OwnerQ()
	If ow
		ow.Tick()
	EndIf
	If KennelBusy && !em.eventRunning
		lib.warn("[deals] KennelBusy was left on with no event running - clearing it")
		KennelBusy = False
	EndIf
	If Paused && !em.suspended
		em.suspended = True     ; another mod resumed events - stay paused
	EndIf
EndEvent

; ===========================================================================
; Pause (debug page)
; ===========================================================================
Function SetPaused(Bool on)
	If on == Paused
		Return
	EndIf
	Float now = Utility.GetCurrentGameTime()
	If on
		pausedAt = now
		EndTalk()
		If gearLocked
			GearUnlock()
		EndIf
	Else
		; deals don't run out while paused
		Int i = 0
		While i < MAX_SLOTS
			If slotDeal[i] > 0
				slotEnd[i] = slotEnd[i] + (now - pausedAt)
			EndIf
			i += 1
		EndWhile
	EndIf
	Paused = on
	If !on
		Tick()
	EndIf
EndFunction

; ---- spouse links ----
; Pet Project's quests copy the spouse from pp_marriageMain when they start.
; If one of them started (or was restarted) while that was empty, it keeps
; "no spouse" for good and its events stop working. This puts the spouse back.
Int Function RepairAlias(Int formId, Int aliasId, Actor sp)
	Quest q = Game.GetFormFromFile(formId, "MothrasPetplay.esp") as Quest
	If !q || !q.IsRunning()
		Return 0
	EndIf
	ReferenceAlias a = q.GetAlias(aliasId) as ReferenceAlias
	If !a || a.GetActorReference() == sp
		Return 0
	EndIf
	a.ForceRefTo(sp)
	lib.log("[deals] spouse link repaired: " + q)
	Return 1
EndFunction

Int Function RepairSpouseLinks()
	If !lib.marriage.IsRunning()
		Return 0
	EndIf
	Actor sp = lib.marriage.spouse
	If !sp
		Return 0
	EndIf
	Int n = 0
	n += RepairAlias(0x015259, 0, sp)   ; pp_eventManager
	n += RepairAlias(0x0157CB, 1, sp)   ; pp_baseEvents
	n += RepairAlias(0x02D2DE, 1, sp)   ; pp_marriageProgression
	n += RepairAlias(0x020534, 0, sp)   ; pp_restraintManager
	n += RepairAlias(0x02E32C, 0, sp)   ; pp_spouseHelloDial
	n += RepairAlias(0x02F8D5, 1, sp)   ; pp_eventDuties
	n += RepairAlias(0x032558, 1, sp)   ; pp_eventLunchBreak
	n += RepairAlias(0x03812B, 1, sp)   ; pp_eventShopAssistant
	n += RepairAlias(0x12F52E, 1, sp)   ; pp_eventDayInTheCity
	If !sp.IsInFaction(pc_DealSpouseFaction)
		sp.AddToFaction(pc_DealSpouseFaction)
	EndIf
	Return n
EndFunction

; ---- diagnostics (Debug page) ----
pc_DealEvent Function DealEvent()
	Return GetAlias(0) as pc_DealEvent
EndFunction

Bool Function EventRegistered()
	pc_DealEvent evt = DealEvent()
	If !evt || !em.eventList
		Return False
	EndIf
	Return em.eventList.Find(evt as pp_baseEvent) >= 0
EndFunction

; Why the Deals event can't offer a deal right now ("" = it can)
String Function WhyNoDeal(Bool forEvent)
	Setup()
	If Paused
		Return "Mothra's Petplay is paused"
	ElseIf KennelBusy
		Return "your spouse is busy (Time in the Kennel / Meeting with the Jarl)"
	ElseIf !lib.marriage.IsRunning() || !lib.marriage.spouse
		Return "no spouse yet (marriage quest has none)"
	ElseIf em.spouse != lib.marriage.spouse
		RepairSpouseLinks()
		If em.spouse != lib.marriage.spouse
			Return "event manager lost the spouse - use Restart the event system"
		EndIf
	EndIf
	If !em.spouse
		Return "no spouse yet"
	ElseIf !em.isSpouseNearby()
		Return "spouse not nearby"
	ElseIf pc_DealTalkMode.GetValueInt() != 0
		Return "a deal talk is already going"
	ElseIf PickDeal() == 0
		If ActiveCount() >= MaxActive
			Return "deal limit reached (" + ActiveCount() + "/" + MaxActive + ")"
		EndIf
		Return "no deal usable (all off, or already wearing them)"
	EndIf
	If forEvent && em.eventRunning
		Return "waiting for the event to finish: " + MPN_RunningEventShown()	; PETPLAY-AI (0.40.0): имя, какое видит владелец
	EndIf
	Return ""
EndFunction

; The pet asked: "Mistress, I want... to spend some time with you." - start a
; Mothra's Petplay event right away (homes, cities and towns only).
Function PlayerAskedEvent()
	If MPN_AIOn()
		; PETPLAY-AI: события выбирает нейросеть - просим мост передать просьбу владельцу
		MPNNotifyPlayerAsk("event")
		Return
	EndIf
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 40
		Utility.WaitMenuMode(0.25)
		waited += 1
	EndWhile
	Utility.Wait(0.5)
	String who = em.spouse.GetDisplayName()
	If !InCityOrHome()
		lib.log("[deals] pet asked for an event outside town: " + lib.player.GetCurrentLocation())
		Debug.Notification(who + ": Not out here, pet. When we're in town or at home.")
		Return
	ElseIf em.eventRunning || !em.isRunning() || em.suspended
		Debug.Notification(who + ": We're already busy, pet.")
		Return
	EndIf
	Location here = lib.player.GetCurrentLocation()
	Bool home = here.HasKeyword(em.LocTypePlayerHouse)
	pp_baseEvent[] candidates = new pp_baseEvent[128]
	Int n = 0
	Int i = 0
	While i < em.eventList.Length && em.eventList[i]
		pp_baseEvent e = em.eventList[i]
		If e.weight > 0 && (!e.adultery || lib.allowCheating) && em.arousalAllows(e) && e.eventName != "Deals"
			Bool ok = False
			If home
				ok = e.shouldTriggerEnterLocation(None, here)
			Else
				ok = e.shouldTriggerEnterCity(here) || e.shouldTriggerEnterLocation(None, here)
			EndIf
			If !ok
				ok = e.shouldTriggerPoll()
			EndIf
			If ok
				candidates[n] = e
				n += 1
			EndIf
		EndIf
		i += 1
	EndWhile
	If n == 0
		lib.log("[deals] pet asked for an event, none can start. Pillory: " + PillorySlot().WhyNot() + " / weight " + PillorySlot().weight + ". Drink: " + DrinkSlot().WhyNot() + " / weight " + DrinkSlot().weight)
		Debug.Notification(who + ": Nothing comes to mind right now, pet.")
		Return
	EndIf
	lib.log("[deals] pet asked for an event, " + n + " can start")
	em.executeEvent(candidates)
EndFunction

; The pet asked: "Mistress, I want... you to give me a task."
Function PlayerAsked()
	If MPN_AIOn()
		; PETPLAY-AI: задачу (сделку) выбирает нейросеть
		MPNNotifyPlayerAsk("deal")
		Return
	EndIf
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 40
		Utility.WaitMenuMode(0.25)
		waited += 1
	EndWhile
	Utility.Wait(0.5)
	String why = DebugOffer()
	If why != ""
		lib.log("[deals] pet asked for a task, but: " + why)
		If ActiveCount() >= MaxActive
			Debug.Notification(em.spouse.GetDisplayName() + ": You already have enough to do, pet.")
		Else
			Debug.Notification(em.spouse.GetDisplayName() + ": Not now, pet.")
		EndIf
	EndIf
EndFunction

; Debug: offer a deal right now, skipping chance and cooldown. "" = started
String Function DebugOffer()
	String why = WhyNoDeal(False)
	If why != ""
		Return why
	EndIf
	If em.eventRunning
		Return "an event is running: " + MPN_RunningEventShown() + " (" + (Math.Floor(RunningEventHours()) as String) + " h) - deals wait for it. Use Clear stuck event if nothing is really happening"
	EndIf
	lib.log("[deals] debug offer")
	StartOffer(None)
	Return ""
EndFunction

; scripts and plugin must come from the same build (stale .pex files from an older
; install keep old behaviour - e.g. food rules that were removed)
Int Property BUILD = 51900 AutoReadOnly
Bool buildWarned = False
Function CheckBuild()
	; the plugin's build is the gold value of pc_BuildMarker (a global would be read from
	; the save game, which keeps the value of the version you started with)
	Form m = Game.GetFormFromFile(0x00199C34, "MothrasPetplay.esp")
	Int esp = 0
	If m
		esp = m.GetGoldValue()
	EndIf
	If esp != BUILD && !buildWarned
		buildWarned = True
		Debug.MessageBox("Mothra's Petplay: the plugin (MothrasPetplay.esp, build " + esp + ") and the scripts (build " + BUILD + ") don't match.\n\nOld script files from an earlier install are probably overriding the new ones. Reinstall the latest version (or run Compile.bat again) and make sure nothing else overwrites its Scripts.")
	EndIf
EndFunction

Function OnGameLoad()
	Setup()
	CheckBuild()
	ResetClocks()
	SyncOwnerTitle()
	; a talk cut off by loading: drop it (the deal is offered again another time)
	If pc_DealTalkMode.GetValueInt() != 0
		EndTalk()
	EndIf
	If offerEvent
		FinishOfferEvent()
	EndIf
	; the crawl deal is gone: drop one left over from an older version
	Int ci = 0
	While ci < MAX_SLOTS
		If slotDeal[ci] == 21
			ClearSlot(ci)
		EndIf
		ci += 1
	EndWhile
	If HasKind(5)
		RegisterForModEvent("HookAnimationEnd", "OnAnySexEnd")   ; mod events don't survive loading
	EndIf
	If pc_PNO.Installed()
		RegisterForModEvent("PNO_ExcreteEnd", "OnPNOExcreteEnd")
	EndIf
	RepairSpouseLinks()
	UpdateArousal()
	RegisterForSingleUpdateGameTime(0.25)
	Tick()
EndFunction

; ===========================================================================
; Deal table
; ===========================================================================
String Function DealName(Int id)
	If id == 1
		Return "Gag"
	ElseIf id == 2
		Return "Arm and leg cuffs"
	ElseIf id == 3
		Return "Nipple piercings"
	ElseIf id == 4
		Return "Vaginal piercing"
	ElseIf id == 5
		Return "Blindfold"
	ElseIf id == 6
		Return "Bondage boots"
	ElseIf id == 7
		Return "Bondage gloves"
	ElseIf id == 8
		Return "Bondage mittens"
	ElseIf id == 9
		Return "Harness"
	ElseIf id == 10
		Return "Corset"
	ElseIf id == 11
		Return "Hood"
	ElseIf id == 12
		Return "Nipple clamps"
	ElseIf id == 13
		Return "Anal plug"
	ElseIf id == 14
		Return "Hobble skirt"
	ElseIf id == 15
		Return "Ankle shackles"
	ElseIf id == 16
		Return "Armbinder"
	ElseIf id == 17
		Return "Elbowbinder"
	ElseIf id == 18
		Return "Yoke"
	ElseIf id == 19
		Return "Pet suit"
	ElseIf id == 20
		Return "Straitjacket"
	ElseIf id == 21
		Return "Crawl in town"
	ElseIf id == 22
		Return "Naked in town"
	ElseIf id == 23
		Return "Carry your weight (sell yourself)"
	ElseIf id == 24
		Return "Skooma"
	ElseIf id == 25
		Return "Lactacid"
	ElseIf id == 26
		Return "Alcohol"
	ElseIf id == 27
		Return "Strip naked (fallback)"
	ElseIf id == 28
		Return "Sex with your spouse"
	ElseIf id == 29
		Return "Solo show"
	ElseIf id == 30
		Return "Humiliate yourself (towns)"
	ElseIf id == 31
		Return "No food"
	ElseIf id == 32
		Return "Only from my hand"
	ElseIf id == 33
		Return "Finish your meal"
	EndIf
	Return ""
EndFunction

; 1 device, 2 heavy device, 3 crawl, 4 naked, 5 barter, 6 drink, 7 strip,
; 8 sex with spouse, 9 solo show (8/9 happen right away, no timer), 10 humiliate
Int Function DealKind(Int id)
	If id == 1
		Return 1
	ElseIf id == 2
		Return 1
	ElseIf id == 3
		Return 1
	ElseIf id == 4
		Return 1
	ElseIf id == 5
		Return 1
	ElseIf id == 6
		Return 1
	ElseIf id == 7
		Return 1
	ElseIf id == 8
		Return 1
	ElseIf id == 9
		Return 1
	ElseIf id == 10
		Return 1
	ElseIf id == 11
		Return 1
	ElseIf id == 12
		Return 1
	ElseIf id == 13
		Return 1
	ElseIf id == 14
		Return 1
	ElseIf id == 15
		Return 1
	ElseIf id == 16
		Return 2
	ElseIf id == 17
		Return 2
	ElseIf id == 18
		Return 2
	ElseIf id == 19
		Return 2
	ElseIf id == 20
		Return 2
	ElseIf id == 21
		Return 3
	ElseIf id == 22
		Return 4
	ElseIf id == 23
		Return 5
	ElseIf id == 24
		Return 6
	ElseIf id == 25
		Return 6
	ElseIf id == 26
		Return 6
	ElseIf id == 27
		Return 7
	ElseIf id == 28
		Return 8
	ElseIf id == 29
		Return 9
	ElseIf id == 30
		Return 10
	ElseIf id == 31
		Return 11
	ElseIf id == 32
		Return 12
	ElseIf id == 33
		Return 13
	EndIf
	Return 0
EndFunction

String Function OfferText(Int id)
	If id == 1
		Return "That pretty mouth of yours talks far too much, pet.\nYou'll wear a gag for the next twelve hours."
	ElseIf id == 2
		Return "Your wrists and ankles look so bare.\nCuffs, pet. Twelve hours, and they stay on."
	ElseIf id == 3
		Return "I want to see something pretty on your chest.\nYou'll wear these piercings for the next twelve hours."
	ElseIf id == 4
		Return "I have a little piece of jewelry for you, somewhere only I get to see.\nIt stays in for the next twelve hours."
	ElseIf id == 5
		Return "You don't need to see where we're going, pet.\nBlindfold on, for the next twelve hours."
	ElseIf id == 6
		Return "I want to watch you totter around for me.\nThese boots stay on for the next twelve hours."
	ElseIf id == 7
		Return "Your hands could use some decoration.\nGloves, pet. Twelve hours."
	ElseIf id == 8
		Return "I don't think you need your fingers today.\nMittens on, for the next twelve hours."
	ElseIf id == 9
		Return "A good pet should be strapped up properly.\nYou'll wear a harness for the next twelve hours."
	ElseIf id == 10
		Return "Let's give you a nicer figure, pet.\nThe corset stays laced for the next twelve hours."
	ElseIf id == 11
		Return "Today I don't want to see that face.\nA hood, for the next twelve hours."
	ElseIf id == 12
		Return "I want you to feel me all day, pet.\nClamps, for the next twelve hours."
	ElseIf id == 13
		Return "I think you're missing something, pet.\nA plug. It stays in for the next twelve hours."
	ElseIf id == 14
		Return "You walk far too fast for a pet.\nA hobble skirt for the next twelve hours. Little steps."
	ElseIf id == 15
		Return "No running off on me today.\nShackles on your ankles for the next twelve hours."
	ElseIf id == 16
		Return "Your hands only get you into trouble.\nInto the armbinder, pet. Twelve hours."
	ElseIf id == 17
		Return "Arms behind you, pet. Elbows together.\nYou'll stay like that for the next twelve hours."
	ElseIf id == 18
		Return "I want to see you carry a yoke for me.\nTwelve hours in it, pet."
	ElseIf id == 19
		Return "I want a real pet today.\nInto the pet suit with you, for the next twelve hours."
	ElseIf id == 20
		Return "I think you need to be kept out of mischief.\nStraitjacket, pet. Twelve hours."
	ElseIf id == 21
		Return "Pets don't walk on two legs in town.\nWith this plug in, you crawl in every town for the next twelve hours."
	ElseIf id == 22
		Return "I want everyone in town to see what's mine.\nNo clothes in town for the next twelve hours, pet."
	ElseIf id == 23
		Return "You need to carry your weight more.\nSell yourself out to 1 person."
	ElseIf id == 24
		Return "I have a little treat for you, pet.\nDrink both of these before twelve hours are up."
	ElseIf id == 25
		Return "I want you full and leaking, pet.\nDrink both of these before twelve hours are up."
	ElseIf id == 26
		Return "Let's loosen you up a little, pet.\nFinish all three of these before twelve hours are up."
	ElseIf id == 27
		Return "Nothing else fits on you right now, pet.\nSo I'll just strip you naked for the next twelve hours."
	ElseIf id == 28
		Return "I want you, pet.\nRight here, right now."
	ElseIf id == 29
		Return "I want to watch you play with yourself, pet.\nGo on. Show me how much you need it."
	ElseIf id == 30
		Return "I want you to humiliate yourself, pet.\nThe next person you talk to gets to take whatever they like from your pockets."
	ElseIf id == 31
		Return "You've been nibbling all day, pet. That stops now.\nNo food at all for the next twenty-four hours. Not a crumb."
	ElseIf id == 32
		Return "From now on, you eat what I give you - and nothing else.\nTwelve hours. Here's your bowl. Make it last."
	ElseIf id == 33
		Return "You're looking a little thin, pet. Sit.\nYou'll finish every last bite of these before twelve hours are up."
	EndIf
	Return ""
EndFunction

Keyword Function DealKeyword(Int id)
	zadLibs z = lib.zad
	If id == 1
		Return z.zad_DeviousGag
	ElseIf id == 2
		Return z.zad_DeviousArmCuffs
	ElseIf id == 3
		Return z.zad_DeviousPiercingsNipple
	ElseIf id == 4
		Return z.zad_DeviousPiercingsVaginal
	ElseIf id == 5
		Return z.zad_DeviousBlindfold
	ElseIf id == 6
		Return z.zad_DeviousBoots
	ElseIf id == 7
		Return z.zad_DeviousGloves
	ElseIf id == 8
		Return z.zad_DeviousBondageMittens
	ElseIf id == 9
		Return z.zad_DeviousHarness
	ElseIf id == 10
		Return z.zad_DeviousCorset
	ElseIf id == 11
		Return z.zad_DeviousHood
	ElseIf id == 12
		Return z.zad_DeviousClamps
	ElseIf id == 13
		Return z.zad_DeviousPlugAnal
	ElseIf id == 14
		Return z.zad_DeviousHobbleSkirt
	ElseIf id == 15
		Return z.zad_DeviousAnkleShackles
	ElseIf id == 16
		Return z.zad_DeviousArmbinder
	ElseIf id == 17
		Return z.zad_DeviousArmbinderElbow
	ElseIf id == 18
		Return z.zad_DeviousYoke
	ElseIf id == 19
		Return z.zad_DeviousPetSuit
	ElseIf id == 20
		Return z.zad_DeviousStraitJacket
	ElseIf id == 21
		Return z.zad_DeviousPlugAnal
	EndIf
	Return None
EndFunction

Keyword Function DealKeyword2(Int id)
	zadLibs z = lib.zad
	If id == 2
		Return z.zad_DeviousLegCuffs
	EndIf
	Return None
EndFunction

; Devious Devices' own random-device lists (DD NG, zadDeviceLists on zadxQuest)
; PETPLAY-AI (0.36.0): форма - один раз за сеанс (MPN_State.CachedForm): этот
; поиск шёл на каждой сделке-устройстве дважды за каталог
zadDeviceLists Function DeviceLists()
	Return MPN_State.CachedForm(0x0000CA01, "Devious Devices - Expansion.esm", "DDLists") as zadDeviceLists
EndFunction

LeveledItem Function DealList(Int id)
	zadDeviceLists d = DeviceLists()
	If !d
		Return None
	EndIf
	If id == 1
		Return d.zad_dev_gags
	ElseIf id == 2
		Return d.zad_dev_armcuffs
	ElseIf id == 3
		Return d.zad_dev_piercings_nipple
	ElseIf id == 4
		Return d.zad_dev_piercings_vaginal
	ElseIf id == 5
		Return d.zad_dev_blindfolds
	ElseIf id == 6
		Return d.zad_dev_boots
	ElseIf id == 7
		Return d.zad_dev_gloves
	ElseIf id == 8
		Return d.zad_dev_mittens
	ElseIf id == 9
		Return d.zad_dev_harnesses
	ElseIf id == 10
		Return d.zad_dev_corsets_regular
	ElseIf id == 11
		Return d.zad_dev_hoods
	ElseIf id == 13
		Return d.zad_dev_plugs_anal
	ElseIf id == 14
		Return d.zad_dev_suits_hobbledresses
	ElseIf id == 15
		Return d.zad_dev_ankleshackles
	ElseIf id == 16
		Return d.zad_dev_armbinders
	ElseIf id == 17
		Return d.zad_dev_elbowbinders
	ElseIf id == 18
		Return d.zad_dev_yokes
	ElseIf id == 19
		Return MPN_State.CachedForm(0x000022ED, "Devious Devices - Expansion.esm", "DDList" + 0x000022ED) as LeveledItem
	ElseIf id == 20
		Return d.zad_dev_suits_straitjackets
	ElseIf id == 21
		Return d.zad_dev_tails_pony
	EndIf
	Return None
EndFunction

LeveledItem Function DealList2(Int id)
	zadDeviceLists d = DeviceLists()
	If !d
		Return None
	EndIf
	If id == 2
		Return d.zad_dev_legcuffs
	EndIf
	Return None
EndFunction

Int Function DrinkCount(Int id)
	If id == 24
		Return 2
	ElseIf id == 25
		Return 2
	ElseIf id == 26
		Return 3
	EndIf
	Return 0
EndFunction

Potion Function DrinkItem(Int id)
	If id == 24
		Return Game.GetForm(0x00057A7A) as Potion                       ; Skooma
	ElseIf id == 25
		Return Game.GetFormFromFile(0x000343F2, "MilkModNEW.esp") as Potion  ; Lactacid
	ElseIf id == 26
		Return Game.GetForm(0x00034C5D) as Potion                       ; Nord Mead
	EndIf
	Return None
EndFunction

Bool Function MmeInstalled()
	Return Game.GetModByName("MilkModNEW.esp") != 255
EndFunction

; Why a deal can't be used at all right now (MCM): "" = fine
String Function MissingRequirement(Int id)
	If id == 21
		Return "removed (crawl deal)"
	ElseIf id == 25 && !MmeInstalled()
		Return "needs Milk Mod Economy"
	ElseIf DealKind(id) <= 3 && !DealList(id)
		Return "Devious Devices has no list for this device"
	EndIf
	Return ""
EndFunction

; ===========================================================================
; Picking a deal
; ===========================================================================
Int Function ActiveCount()
	Int n = 0
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0
			n += 1
		EndIf
		i += 1
	EndWhile
	Return n
EndFunction

Bool Function HasDeal(Int id)
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] == id
			Return True
		EndIf
		i += 1
	EndWhile
	Return False
EndFunction

Bool Function HasKind(Int kind)
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0 && DealKind(slotDeal[i]) == kind
			Return True
		EndIf
		i += 1
	EndWhile
	Return False
EndFunction

; A gag (or a hood with one) means no drinking
Bool Function Gagged()
	Return lib.player.WornHasKeyword(lib.zad.zad_DeviousGag)
EndFunction

Bool Function DrinksPending()
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0 && DealKind(slotDeal[i]) == 6 && slotPhase[i] == 1 && slotLeft[i] > 0
			Return True
		EndIf
		i += 1
	EndWhile
	Return False
EndFunction

Bool noHeavy = False    ; set while picking a deal for the text fallback

Bool Function InCityOrHome()
	Location loc = lib.player.GetCurrentLocation()
	If !loc
		Return False
	ElseIf IsCityLoc(loc) || loc.HasKeyword(em.LocTypePlayerHouse)
		Return True
	EndIf
	; any inn, and any building inside a city or town (shops, the Jarl's hall...)
	; PETPLAY-AI (0.36.0): формы - один раз за сеанс (MPN_State.CachedForm): эти
	; поиски шли на каждой сделке с тяжёлым бондажом по три раза за каталог
	Keyword innKw = MPN_State.CachedForm(0x0001CB87, "Skyrim.esm", "LocTypeInn") as Keyword     ; LocTypeInn
	If loc.HasKeyword(innKw) || JarlSlot().HoldHere() >= 0
		Return True
	EndIf
	Location p = PyramidParent(loc)
	Return p && IsCityLoc(p)
EndFunction

; the location one level up (an inn's town, a shop's city) - SKSE has no GetParent, so
; look through the hold capitals and their children
Location Function PyramidParent(Location loc)
	FormList holds = MPN_State.CachedForm(0x00199BB8, "MothrasPetplay.esp", "HoldCaps") as FormList
	Int i = 0
	While i < holds.GetSize()
		Location h = holds.GetAt(i) as Location
		If h && h.IsChild(loc)
			Return h
		EndIf
		i += 1
	EndWhile
	Return None
EndFunction

; the city kennels count as part of their city (for Mothra's Petplay only)
Bool Function IsKennel(Location loc)
	FormList l = MPN_State.CachedForm(0x00199BA7, "MothrasPetplay.esp", "Kennels") as FormList
	Return loc && l && l.HasForm(loc)
EndFunction

Bool Function IsCityLoc(Location loc)
	Return loc && (loc.HasKeyword(em.locTypeCity) || loc.HasKeyword(lib.LocTypeTown) || IsKennel(loc))
EndFunction

Bool Function DealUsable(Int id)
	If DealWeight[id] <= 0 || HasDeal(id) || MissingRequirement(id) != ""
		Return False
	EndIf
	If DealKind(id) == 6 && Gagged()
		Return False      ; can't drink through a gag
	EndIf
	If DealKind(id) == 10 && !InTown()
		Return False      ; humiliation only in cities and towns
	EndIf
	If DealInstant(id) && (lib.player.IsInFaction(em.SexLabAnimatingFaction) || !em.spouse)
		Return False
	EndIf
	If id == 1 && DrinksPending()
		Return False      ; don't gag a pet who still has to drink
	EndIf
	Actor pl = lib.player
	Int kind = DealKind(id)
	Keyword k1 = DealKeyword(id)
	Keyword k2 = DealKeyword2(id)
	If k1 && pl.WornHasKeyword(k1)
		Return False
	EndIf
	If k2 && pl.WornHasKeyword(k2)
		Return False
	EndIf
	If kind == 2 && (noHeavy || !InCityOrHome() || pl.WornHasKeyword(lib.zad.zad_DeviousHeavyBondage) || HasKind(2))
		Return False      ; heavy bondage: only in a city, town or home, never through the text fallback
	EndIf
	If (id == 13 && HasDeal(21)) || (id == 21 && HasDeal(13))
		Return False
	EndIf
	If kind >= 11 && kind <= 13
		If HasKind(11) || HasKind(12) || HasKind(13)
			Return False      ; one food deal at a time
		EndIf
		Int ht = pc_MI.HungerTier()
		If kind == 11 && ht >= 0 && ht <= 1
			Return False      ; no fasting for a pet who's already starving
		ElseIf kind == 13 && (ht >= 4 || Gagged())
			Return False      ; already fed - or can't eat through a gag
		ElseIf kind == 12 && Gagged()
			Return False
		EndIf
	EndIf
	Return True
EndFunction

Int Property STRIP_DEAL = 27 AutoReadOnly

Bool Function DealInstant(Int id)
	Int k = DealKind(id)
	Return k == 8 || k == 9
EndFunction

Int Function PickDeal()
	Int[] pool = Utility.CreateIntArray(NUM_DEALS)
	Int n = 0
	Bool room = ActiveCount() < MaxActive
	Int id = 1
	While id <= NUM_DEALS
		If id != STRIP_DEAL && (room || DealInstant(id)) && DealUsable(id)
			pool[n] = id
			n += 1
		EndIf
		id += 1
	EndWhile
	If n == 0
		If !room
			Return 0
		EndIf
		Return PickFallback()
	EndIf
	Return WeightedPick(pool, n)
EndFunction

; Picks one of the first n ids, each as likely as its MCM weight
Int Function WeightedPick(Int[] pool, Int n)
	Int total = 0
	Int i = 0
	While i < n
		total += DealWeight[pool[i]]
		i += 1
	EndWhile
	If total <= 0
		Return 0
	EndIf
	Int roll = Utility.RandomInt(0, total - 1)
	i = 0
	While i < n
		roll -= DealWeight[pool[i]]
		If roll < 0
			Return pool[i]
		EndIf
		i += 1
	EndWhile
	Return pool[n - 1]
EndFunction

; When nothing else fits: a drink deal, or else "strip naked".
Int Function PickFallback()
	Int[] pool = new Int[3]
	Int n = 0
	Int id = 24
	While id <= 26
		If DealUsable(id)
			pool[n] = id
			n += 1
		EndIf
		id += 1
	EndWhile
	If n > 0
		Return WeightedPick(pool, n)
	EndIf
	If DealUsable(STRIP_DEAL)
		Return STRIP_DEAL
	EndIf
	Return 0
EndFunction

Function MaybeOfferOnLocation(Location oldLoc, Location newLoc)
	If !newLoc
		Return
	EndIf
	Int chance = ChanceOther
	If newLoc.HasKeyword(em.LocTypePlayerHouse)
		If oldLoc && oldLoc.HasKeyword(em.LocTypePlayerHouse)
			Return
		EndIf
		chance = ChanceHome
	ElseIf IsCityLoc(newLoc)
		If oldLoc && (oldLoc.IsSameLocation(newLoc, em.locTypeCity) || oldLoc.IsSameLocation(newLoc, lib.LocTypeTown))
			Return     ; just moving around inside the same city
		EndIf
		chance = ChanceCity
	EndIf
	If chance <= 0
		Return
	EndIf
	Int roll = Utility.RandomInt(0, 99)
	If roll >= chance
		lib.log("[deals] location change: rolled " + roll + " vs " + chance + "% - no deal")
		Return
	EndIf
	; the offer waits (checked every few seconds) until the spouse has caught up and
	; nothing else is going on - an event that started on the same location change,
	; a loading door, a fight...
	lib.log("[deals] location change: rolled " + roll + " vs " + chance + "% - a deal offer is waiting")
	pendingOfferUntil = Utility.GetCurrentRealTime() + PendingOfferSeconds
EndFunction

Float pendingOfferUntil = 0.0
Float Property PendingOfferSeconds = 240.0 Auto Hidden

; called every few seconds by pc_DealEvent
Function OfferWatch()
	If pendingOfferUntil <= 0.0
		Return
	EndIf
	Float now = Utility.GetCurrentRealTime()
	String why = WhyNoDeal(True)
	If why == "" && SpouseFree() && !UI.IsMenuOpen("Dialogue Menu") && !Utility.IsInMenuMode()
		pendingOfferUntil = 0.0
		lib.log("[deals] waiting deal offer starts")
		StartOffer(None)
	ElseIf now > pendingOfferUntil
		pendingOfferUntil = 0.0
		lib.log("[deals] waiting deal offer dropped: " + why)
	EndIf
EndFunction

String Function PendingOfferText()
	If pendingOfferUntil <= 0.0
		Return "none"
	EndIf
	Int left = (pendingOfferUntil - Utility.GetCurrentRealTime()) as Int
	String why = WhyNoDeal(True)
	If why == ""
		why = "spouse busy / not loaded"
	EndIf
	Return "waiting " + left + " s more (" + why + ")"
EndFunction

Function MaybeOfferPoll()
	Float now = Utility.GetCurrentGameTime()
	If ChancePoll <= 0 || now - lastPoll < 1.0 / 24.0
		Return
	EndIf
	lastPoll = now
	If Utility.RandomInt(0, 99) < ChancePoll && CanOffer() && !em.eventRunning
		StartOffer(None)
	EndIf
EndFunction

Bool Function CanOffer()
	Setup()
	Return !Paused && pc_DealTalkMode.GetValueInt() == 0 && em.spouse && PickDeal() > 0
EndFunction

; ===========================================================================
; Talking (force greet with pc_DealTalk)
; ===========================================================================
Bool Function SpouseFree()
	Actor sp = em.spouse
	Actor pl = lib.player
	Return sp && sp.Is3DLoaded() && em.isSpouseNearby() && !sp.IsInCombat() && !pl.IsInCombat() && !pl.IsInFaction(em.SexLabAnimatingFaction) && !sp.IsInFaction(em.SexLabAnimatingFaction) && !UI.IsMenuOpen("Dialogue Menu")
EndFunction

Function StartTalk(Int mode)
	lib.log("[deals] force greet, mode " + mode + ", deal " + offerDeal)
	If em.spouse && !em.spouse.IsInFaction(pc_DealSpouseFaction)
		em.spouse.AddToFaction(pc_DealSpouseFaction)     ; owner talk is conditioned on this faction
	EndIf
	pc_DealTalkMode.SetValue(mode as Float)
	talkStarted = Utility.GetCurrentRealTime()
	talkTries = 0
	If IsTextMode(mode)
		RegisterForSingleUpdate(1.0)          ; shown as a story box by TalkWatch
		Return
	EndIf
	ActorUtil.AddPackageOverride(em.spouse, pc_DealFG, 100)
	em.spouse.EvaluatePackage()
	RegisterForSingleUpdate(2.0)
EndFunction

Function EndTalk()
	pc_DealTalkMode.SetValue(0.0)
	If em.spouse
		ActorUtil.RemovePackageOverride(em.spouse, pc_DealFG)
		em.spouse.EvaluatePackage()
	EndIf
	talkSlot = -1
EndFunction

; Called by the "Deals" event
Function StartOffer(ppc_eventSlot evt)
	offerEvent = evt
	offerDeal = PickDeal()
	If offerDeal == 0
		FinishOfferEvent()
		Return
	EndIf
	pc_DealOfferId.SetValue(offerDeal as Float)
	pc_DealSellTarget.SetValue(PapyrusUtil.ClampInt(SellTarget, 1, 10) as Float)
	StartTalk(1)
EndFunction

; ---- topic info fragments ----
Function TalkAccepted()
	Int id = offerDeal
	EndTalk()
	; the event is over once the deal is agreed - end it before locking devices,
	; which can take a while (or stall in Devious Devices)
	FinishOfferEvent()
	ApplyDeal(id)
EndFunction

Function FinishOfferEvent()
	ppc_eventSlot evt = offerEvent
	offerEvent = None
	If evt
		evt.eventDone()
	EndIf
	; make sure the event manager really lets go of the Deals event
	If em.eventRunning && RunningEventName() == "Deals"
		lib.log("[deals] event manager still busy with Deals - resetting it")
		em.resetEventState(True)
	EndIf
EndFunction

Function TalkDeclined()
	lib.log("[deals] pet declined " + DealName(offerDeal))
	EndTalk()
	FinishOfferEvent()
EndFunction

Function TalkDone()
	Int i = talkSlot
	EndTalk()
	If i >= 0
		ClearSlot(i)
	EndIf
	GiveReward()
	RewardMoment()
	If OwnerQ()
		OwnerQ().AddBond(3.0, "deal kept")
	EndIf
	If PetNow()
		Reward(PetBowl(), 1, 0, False)          ; a good pet has earned its dinner
	EndIf
EndFunction

; "That's my good girl": a minor healing potion, 10 gold, or a jolt from the plug
Function GiveReward()
	Int r = Utility.RandomInt(0, 2)
	If r == 2 && !PetPlug
		r = Utility.RandomInt(0, 1)                    ; no plug, no jolt
	EndIf
	If r == 0
		Reward(Game.GetForm(0x0003EADD), 1, 0, False)    ; Potion of Minor Healing
	ElseIf r == 1
		Reward(Game.GetForm(0x0000000F), 10, 0, False)   ; gold
	Else
		Debug.Notification("Your plug gives you a sharp little shock.")
		lib.zad.ShockActor(lib.player)
	EndIf
EndFunction

Function TalkBroken()
	Int i = talkSlot
	EndTalk()
	If i >= 0
		ClearSlot(i)
	EndIf
	Offense("broken deal")
EndFunction

; ===========================================================================
; Punishments: an offense is queued and carried out as soon as nothing else is on
; screen (pc_Owner.Punish: story box, bond loss, gold as compensation)
; ===========================================================================
Int punishQueued = 0
String punishWhat = ""

Function Offense(String what)
	pc_Owner ow = OwnerQ()
	If ow && ow.HasOwner()
		ow.Offense(what, 3)          ; queues the punishment (QueuePunish)
	EndIf
EndFunction

Function QueuePunish(String what)
	punishQueued += 1
	punishWhat = what
	PunishPending = True
	RegisterForSingleUpdate(2.0)
EndFunction

Bool Function PunishCanRun()
	Actor pl = lib.player
	Return !Utility.IsInMenuMode() && !UI.IsMenuOpen("Dialogue Menu") && pc_DealTalkMode.GetValueInt() == 0 && !pl.IsInCombat() && !pl.IsInFaction(em.SexLabAnimatingFaction) && !em.eventRunning && !pl.IsArrested() && !(Jail() && Jail().Busy())
EndFunction

Function PunishTick()
	If !PunishPending
		Return
	EndIf
	pc_Owner ow = OwnerQ()
	If !ow || !ow.HasOwner()
		PunishPending = False
		punishQueued = 0
		Return
	EndIf
	If !PunishCanRun()
		Return
	EndIf
	String w = punishWhat
	If w == ""
		w = "broken deal"           ; queued by an older version
	EndIf
	punishQueued -= 1
	If punishQueued <= 0
		punishQueued = 0
		PunishPending = False
		punishWhat = ""
	EndIf
	ow.Punish(w)
EndFunction

; Keeps a force greet going: waits out combat / sex / dialogue, brings the spouse
; closer and re-applies the package when they don't come, and only gives up after
; a few tries. Weight / arousal talks never fall back to text - they're retried later.
Function TalkWatch(Int mode)
	If IsTextMode(mode)
		TextTalk(mode)
		Return
	EndIf
	Actor sp = em.spouse
	Actor pl = lib.player
	Float now = Utility.GetCurrentRealTime()
	If !sp || sp.IsDead()
		EndTalk()
		FinishOfferEvent()
		Return
	EndIf
	If UI.IsMenuOpen("Dialogue Menu") || Utility.IsInMenuMode() || sp.IsInCombat() || pl.IsInCombat() || pl.IsInFaction(em.SexLabAnimatingFaction) || sp.IsInFaction(em.SexLabAnimatingFaction)
		talkStarted = now      ; wait it out
		Return
	EndIf
	Float waited = now - talkStarted
	If waited > 6.0 && sp.Is3DLoaded() && sp.GetCurrentPackage() != pc_DealFG
		If !PackageBlocked
			lib.warn("[deals] spouse is not running pc_DealFG - another mod (MARAS PackageOverrides.ini?) replaced it")
		EndIf
		PackageBlocked = True
		If !blockWarned
			blockWarned = True
			Debug.MessageBox("Mothra's Petplay: your spouse's force greet package is being replaced (most likely by MARAS).\n\nIn Vortex, let Mothra's Petplay win the file conflict for SKSE/Plugins/PackageOverrides.ini (Mothra's Petplay after MARAS) and deploy - or add MothrasPetplay.esp to AllowedPlugins in MARAS's copy.")
		EndIf
	ElseIf sp.GetCurrentPackage() == pc_DealFG
		PackageBlocked = False
	EndIf
	If waited < 25.0
		Return
	EndIf
	talkTries += 1
	If talkTries <= 3
		lib.log("[deals] spouse hasn't come over (try " + talkTries + ") - bringing them closer")
		If !sp.Is3DLoaded() || sp.GetDistance(pl) > 1500.0
			Float a = pl.GetAngleZ()
			sp.MoveTo(pl, -350.0 * Math.Sin(a), -350.0 * Math.Cos(a), 0.0)    ; behind you, out of sight
		EndIf
		ActorUtil.RemovePackageOverride(sp, pc_DealFG)
		ActorUtil.AddPackageOverride(sp, pc_DealFG, 100)
		sp.EvaluatePackage()
		talkStarted = now
		Return
	EndIf
	If mode >= 15
		lib.warn("[deals] drink force greet never happened (mode " + mode + ")")
		EndTalk()
		DrinkSlot().TalkFailed(mode)
	ElseIf mode >= 12
		lib.warn("[deals] pillory force greet never happened (mode " + mode + ")")
		EndTalk()
		PillorySlot().TalkFailed(mode)
	ElseIf mode == 11
		lib.warn("[deals] Jarl force greet never happened")
		EndTalk()
		JarlSlot().TalkFailed(mode)
	ElseIf mode >= 8
		lib.warn("[deals] kennel force greet never happened (mode " + mode + ")")
		EndTalk()
		KennelSlot().TalkFailed(mode)
	ElseIf mode >= 4
		lib.warn("[deals] weight/arousal force greet never happened (mode " + mode + ") - trying again in half an hour")
		PostponeMood(mode)
		EndTalk()
	Else
		TalkTimeout()
	EndIf
EndFunction

; ===========================================================================
; LeashFramework (optional): a visible chain from the holder's hand to the pet's neck
; ===========================================================================
Bool Function LeashFrameworkInstalled()
	Return Game.GetFormFromFile(0x00000D6A, "Leash.esm") != None     ; lf_leashed faction
EndFunction

Bool Function LeashFrameworkOn()
	Return UseChainLeash && LeashFrameworkInstalled()
EndFunction

String Function ChainModel(Int style)
	If style == 1
		Return "Leash\\world_chain_long.nif"
	ElseIf style == 2
		Return "Leash\\world_chain_xlong.nif"
	EndIf
	Return "Leash\\world_chain.nif"
EndFunction

String Function ChainStyleName(Int style)
	If style == 1
		Return "Long chain"
	ElseIf style == 2
		Return "Extra long chain"
	EndIf
	Return "Chain"
EndFunction

; Leash the pet to target (an actor holds it in the right hand; anything else is a
; fixed anchor). loose = only for show while a scene package does the walking.
Bool Function ChainLeash(ObjectReference target, Bool loose)
	If !target || !LeashFrameworkOn()
		Return False
	EndIf
	Actor pl = lib.player
	If !pl.Is3DLoaded() || pl.IsInCombat()
		Return False
	EndIf
	Float mn = 70.0
	Float mx = 130.0
	If ChainStyle == 1
		mn = 120.0
		mx = 220.0
	ElseIf ChainStyle == 2
		mn = 180.0
		mx = 320.0
	EndIf
	If loose
		mn = mn * 1.5
		mx = mx * 2.5
	EndIf
	Bool ok = ApplyChain(target, ChainModel(ChainStyle), mn, mx)
	If !ok && ChainStyle != 0
		ok = ApplyChain(target, ChainModel(0), mn, mx)    ; fall back to the short chain
	EndIf
	If ok
		LeashFramework.SetTeleportOverride(pl, 0)    ; never teleport the pet (or holder) across the map
		lib.log("[leash] chain on, held by " + target)
	Else
		lib.warn("[leash] LeashFramework refused the chain (see SKSE\\LeashFramework.log) - using Pet Project's leash")
	EndIf
	Return ok
EndFunction

Bool Function ApplyChain(ObjectReference target, String model, Float mn, Float mx)
	Actor pl = lib.player
	Actor h = target as Actor
	If h
		If !h.Is3DLoaded()
			Return False
		EndIf
		Return LeashFramework.ApplyStandaloneLeash(h, pl, model, "NPC Neck [Neck]", "", "Leash1_1_", mn, mx, False, True)
	EndIf
	Return LeashFramework.ApplyStandaloneLeashAtPosition(pl, target.GetParentCell(), target.GetPositionX(), target.GetPositionY(), target.GetPositionZ(), model, "NPC Neck [Neck]", "", "Leash1_1_", mn, mx, False)
EndFunction

Bool Function ChainIsOn(ObjectReference target)
	If !LeashFrameworkInstalled()
		Return False
	EndIf
	Actor pl = lib.player
	Return LeashFramework.IsLeashed(pl) && LeashFramework.GetLeashHolder(pl) == (target as Actor)
EndFunction

Function ChainOff(ObjectReference target)
	If LeashFrameworkInstalled()
		LeashFramework.DisconnectLeash(target as Actor, lib.player)
	EndIf
EndFunction

; Scenes that walk the pet behind the spouse (Lunch, Shop assistant, Inn, Bed...):
; show the chain while one of those packages runs on the player.
Function CheckFollowLeash()
	Actor pl = lib.player
	Actor sp = em.spouse
	If !followChain && !LeashFrameworkOn()
		Return
	EndIf
	Bool want = False
	FormList fl = Game.GetFormFromFile(0x00199BA8, "MothrasPetplay.esp") as FormList
	Package p = pl.GetCurrentPackage()
	If sp && p && fl && fl.HasForm(p) && !pl.IsInCombat() && LeashFrameworkOn()
		want = True
	EndIf
	If lib.libLeash.isLeashed()
		followChain = False          ; Pet Project's own leash is in charge
		Return
	EndIf
	If want && (!followChain || !ChainIsOn(sp))
		followChain = ChainLeash(sp, True)
	ElseIf !want && followChain
		If ChainIsOn(sp)
			ChainOff(sp)
		EndIf
		followChain = False
	EndIf
EndFunction

; ---- Time in the Kennel (custom event slot 10) ----
ppc_customEvent10 Function KennelSlot()
	Quest q = Game.GetFormFromFile(0x00199B45, "MothrasPetplay.esp") as Quest
	Return q.GetAlias(9) as ppc_customEvent10
EndFunction

; ===========================================================================
; Laws: in the nine hold capitals you are a Pet or a Person (see the Jarl slot);
; each class has its own bounties. A guard who sees you break one adds the bounty
; to the hold's vanilla crime gold. Checked every few seconds by pc_DealEvent.
; ===========================================================================
Bool Property LawsOn = True Auto Hidden
Int[] Property PetBounty Auto Hidden
Int[] Property PersonBounty Auto Hidden
Float[] lastCrime
Float[] lawWarned
Float nextLawCheck = 0.0
Int Property LawInterval = 30 Auto Hidden     ; seconds between guard checks (MCM, Laws page)
Bool Property LawWarn = True Auto Hidden      ; a first sighting is only a warning
Float Property lastCastAt = -100.0 Auto Hidden
Float Property lastShoutAt = -100.0 Auto Hidden

Function SetupLaws()
	If !PetBounty || PetBounty.Length != 7
		PetBounty = new Int[7]
		PetBounty[0] = 0       ; nudity - pets may go naked
		PetBounty[1] = 0       ; sex in public
		PetBounty[2] = 100     ; carrying an equipped weapon
		PetBounty[3] = 100     ; casting magic
		PetBounty[4] = 200     ; shouting
		PetBounty[5] = 100     ; wearing armor
		PetBounty[6] = 200     ; out of your collar
	EndIf
	If !PersonBounty || PersonBounty.Length != 7
		PersonBounty = new Int[7]
		PersonBounty[0] = 50
		PersonBounty[1] = 100
		PersonBounty[2] = 0
		PersonBounty[3] = 0
		PersonBounty[4] = 0
		PersonBounty[5] = 0
		PersonBounty[6] = 0    ; wearing a collar
	EndIf
	If !lastCrime || lastCrime.Length != 7
		lastCrime = new Float[7]
		Int i = 0
		While i < 7
			lastCrime[i] = -1.0
			i += 1
		EndWhile
	EndIf
	If !lawWarned || lawWarned.Length != 7
		lawWarned = new Float[7]
		Int w = 0
		While w < 7
			lawWarned[w] = -1.0
			w += 1
		EndWhile
	EndIf
EndFunction

; what a guard says the first time he sees it
String Function CrimeWarning(Int c, Bool pet)
	If c == 0
		Return "Cover yourself up. Last warning."
	ElseIf c == 1
		Return "Not in the street! Stop that, now."
	ElseIf c == 2
		Return "Put that weapon away."
	ElseIf c == 3
		Return "No spellcasting in the city. Don't make me tell you again."
	ElseIf c == 4
		Return "Shouting in the city? Try that again and you'll pay for it."
	ElseIf c == 5
		Return "Get out of that armor. Boots are fine - the rest comes off."
	ElseIf pet
		Return "Where's your collar, pet? Put it back on."
	EndIf
	Return "Take that collar off. You're not anyone's pet here."
EndFunction

String Function CrimeName(Int c, Bool pet)
	If c == 0
		Return "Nudity"
	ElseIf c == 1
		Return "Sex in public"
	ElseIf c == 2
		Return "Carrying an equipped weapon"
	ElseIf c == 3
		Return "Casting magic"
	ElseIf c == 4
		Return "Shouting"
	ElseIf c == 5
		Return "Wearing body armor"
	ElseIf pet
		Return "Out of your collar"
	EndIf
	Return "Wearing a collar"
EndFunction

Int Function CrimeFactionId(Int h)
	Int[] f = new Int[9]
	f[0] = 0x029DB0     ; Haafingar (Solitude)
	f[1] = 0x0267EA     ; Whiterun
	f[2] = 0x02816C     ; the Reach (Markarth)
	f[3] = 0x02816B     ; the Rift (Riften)
	f[4] = 0x0267E3     ; Eastmarch (Windhelm)
	f[5] = 0x02816E     ; the Pale (Dawnstar)
	f[6] = 0x028170     ; Falkreath
	f[7] = 0x02816D     ; Hjaalmarch (Morthal)
	f[8] = 0x02816F     ; Winterhold
	Return f[h]
EndFunction

Bool Function Violating(Int c, Bool pet)
	Actor pl = lib.player
	Float rt = Utility.GetCurrentRealTime()
	If c == 0
		; PETPLAY-AI (0.37.0): закон о наготе не действует, пока по правилу ядра ServitudeNet питомец
		; должен быть нагим: ядро публикует факт MPN_PetNaked, а читает его модуль Petplay - само
		; ядро о Mothra's Petplay не знает. Прежнюю льготу давала сделка «Naked in town» (вид 4) -
		; ядро заменило её своим правилом Naked, и льгота переехала с ним
		Return pl.GetWornForm(0x00000004) == None && !HasKind(4) && !HasKind(7) && StorageUtil.GetIntValue(None, "MPN_PetNaked", 0) != 1
	ElseIf c == 1
		Return pl.IsInFaction(em.SexLabAnimatingFaction)
	ElseIf c == 2
		Return pl.GetEquippedWeapon(False) != None || pl.GetEquippedWeapon(True) != None
	ElseIf c == 3
		Return rt - lastCastAt >= 0.0 && rt - lastCastAt < LawWindow()
	ElseIf c == 4
		Return rt - lastShoutAt >= 0.0 && rt - lastShoutAt < LawWindow()
	ElseIf c == 5
		Keyword kl = Game.GetFormFromFile(0x06BBD3, "Skyrim.esm") as Keyword    ; ArmorLight
		Keyword kh = Game.GetFormFromFile(0x06BBD2, "Skyrim.esm") as Keyword    ; ArmorHeavy
		; only the body slot (32): boots, gloves, helmets and shields are fine
		Armor body = pl.GetWornForm(0x00000004) as Armor
		Return body && (body.HasKeyword(kl) || body.HasKeyword(kh))
	EndIf
	Bool collared = pl.WornHasKeyword(lib.zad.zad_DeviousCollar)
	If pet
		; not while a scene has it off, and not for a quick swap: missing for a minute+
		; PETPLAY-AI (0.28.1): в ServitudeNet выбрано "No collar" (категория Devices) -
		; ошейника нет по выбору игрока, закон нарушенным не считается
		Return SN_Collar.Choice() > 0 && !collared && !RecentScene(120.0) && CollarMissingFor() >= 60.0
	EndIf
	Return collared
EndFunction

Actor Function GuardWitness()
	Actor pl = lib.player
	Actor[] near = MiscUtil.ScanCellNPCs(pl, 2500.0, None, True)
	Int i = 0
	While i < near.Length
		Actor a = near[i]
		If a && a != pl && a.IsGuard() && !a.IsInCombat() && a.HasLOS(pl)
			Return a
		EndIf
		i += 1
	EndWhile
	Return None
EndFunction

Function LawTick()
	If !LawsOn || Paused
		Return
	EndIf
	ppc_customEvent09 j = JarlSlot()
	Int h = j.HoldHere()
	If h < 0
		Return
	EndIf
	Actor pl = lib.player
	Location loc = pl.GetCurrentLocation()
	If (loc && loc.HasKeyword(em.LocTypePlayerHouse)) || pl.IsInCombat() || em.eventRunning || pc_DealTalkMode.GetValueInt() != 0 || UI.IsMenuOpen("Dialogue Menu")
		Return
	EndIf
	pc_Jail jl = Jail()
	If jl
		jl.UpdateBounty(h)
		If jl.Busy()
			Return            ; serving a sentence / being arrested
		EndIf
	EndIf
	Float rtNow = Utility.GetCurrentRealTime()
	If rtNow < nextLawCheck && nextLawCheck - rtNow <= 600.0
		Return
	EndIf
	nextLawCheck = rtNow + PapyrusUtil.ClampInt(LawInterval, 4, 600)
	SetupLaws()
	Bool pet = j.IsPetIn(h)
	Float now = Utility.GetCurrentGameTime()
	Actor witness = None
	Bool looked = False
	Int c = 0
	If j.IsCrownPet(h)
		CrownTick(j, h, now)        ; the Crown's own pet: nothing is a crime here
		Return
	EndIf
	While c < 7
		Int b = PersonBounty[c]
		If pet
			b = PetBounty[c]
		EndIf
		If b > 0 && (lastCrime[c] < 0.0 || now - lastCrime[c] > 2.0 / 24.0) && Violating(c, pet)
			If !looked
				witness = GuardWitness()
				looked = True
			EndIf
			If witness && LawWarn && (lawWarned[c] < 0.0 || rtNow - lawWarned[c] > LawInterval * 4.0 + 60.0)
				; first time: a warning - the bounty comes if he still sees it at the next check
				lawWarned[c] = rtNow
				Debug.Notification(witness.GetDisplayName() + ": " + CrimeWarning(c, pet))
				lib.log("[laws] warning: " + CrimeName(c, pet) + " in " + j.HoldName(h))
			ElseIf witness
				lastCrime[c] = now
				lawWarned[c] = -1.0
				Faction cf = Game.GetFormFromFile(CrimeFactionId(h), "Skyrim.esm") as Faction
				cf.ModCrimeGold(b, False)
				Debug.Notification(witness.GetDisplayName() + ": " + CrimeName(c, pet) + "! " + b + " gold bounty in " + j.HoldName(h) + ".")
				lib.log("[laws] " + CrimeName(c, pet) + " in " + j.HoldName(h) + " (" + j.ClassName(h) + ") +" + b)
				If jl && jl.ArrestOnCrime(witness, h)
					Return
				EndIf
			EndIf
		EndIf
		c += 1
	EndWhile
EndFunction

; Crown Pet: a guard who sees what would be a crime for a Pet shrugs it off (now and
; then, at most once every 2 game hours per law) - no bounty, no arrest
Function CrownTick(ppc_customEvent09 j, Int h, Float now)
	Int c = 0
	Actor witness = None
	Bool looked = False
	While c < 7
		If (PetBounty[c] > 0 || PersonBounty[c] > 0) && (lastCrime[c] < 0.0 || now - lastCrime[c] > 2.0 / 24.0) && Violating(c, True)
			If !looked
				witness = GuardWitness()
				looked = True
			EndIf
			If witness
				lastCrime[c] = now
				Debug.Notification(witness.GetDisplayName() + ": " + CrownShrug(j.HoldName(h)))
				lib.log("[laws] Crown Pet in " + j.HoldName(h) + ": " + CrimeName(c, True) + " - allowed")
			EndIf
		EndIf
		c += 1
	EndWhile
EndFunction

String Function CrownShrug(String hold)
	Int v = Utility.RandomInt(0, 5)
	If v == 0
		Return "Not my concern. That's the Crown Pet of " + hold + "."
	ElseIf v == 1
		Return "Leave that one be - the Jarl's own pet."
	ElseIf v == 2
		Return "Eyes front. The Jarl's pet does as the Jarl's pet pleases."
	ElseIf v == 3
		Return "I'm not arresting the Crown Pet. You arrest the Crown Pet."
	ElseIf v == 4
		Return "Thane or pet, it's above my pay either way."
	EndIf
	Return "Move along. Nothing to see but the Jarl's own."
EndFunction

; how long a cast / shout still counts as "just now" for the next guard check
Float Function LawWindow()
	Return PapyrusUtil.ClampInt(LawInterval, 4, 600) + 6.0
EndFunction

pc_Jail Function Jail()
	Return Game.GetFormFromFile(0x00199BEA, "MothrasPetplay.esp") as pc_Jail
EndFunction

; ---- Meeting with the Jarl (custom event slot 9) ----
ppc_customEvent09 Function JarlSlot()
	; PETPLAY-AI (0.36.0): форма - один раз за сеанс (MPN_State.CachedForm): строка двора и каждая сделка с тяжёлым бондажом звали этот поиск
	Quest q = MPN_State.CachedForm(0x00199B45, "MothrasPetplay.esp", "CourtQuest") as Quest
	Return q.GetAlias(8) as ppc_customEvent09
EndFunction

Function JarlTalk(Int stepDone)
	EndTalk()
	JarlSlot().TalkStep(stepDone)
EndFunction

; ===========================================================================
; Event conversations as story boxes (Spouse MCM: "Event talks as text boxes").
; Kennel 8-10, Jarl intro 11, Pillory 12-14, Drink 15-18. Deal offers and the
; weight / arousal talks stay real dialogue.
; ===========================================================================
Bool Property TextBoxTalks = True Auto Hidden
Bool textBusy = False

; what the pet calls the spouse and how the story boxes refer to them (Spouse MCM)
; 0 = by the spouse's sex, 1 = Mistress / she, 2 = Master / he
Int Property OwnerTitleSetting = 0 Auto Hidden
Int Property OwnerPronounSetting = 0 Auto Hidden

Bool Function SpouseIsFemale()
	Actor sp = em.spouse
	Return sp && sp.GetActorBase().GetSex() == 1
EndFunction

String Function OwnerTitle()
	If OwnerTitleSetting == 1 || (OwnerTitleSetting == 0 && SpouseIsFemale())
		Return "Mistress"
	EndIf
	Return "Master"
EndFunction

Bool Function OwnerIsShe()
	Return OwnerPronounSetting == 1 || (OwnerPronounSetting == 0 && SpouseIsFemale())
EndFunction

String Function OwnerHis()
	If OwnerIsShe()
		Return "her"
	EndIf
	Return "his"
EndFunction

String Function OwnerHim()
	If OwnerIsShe()
		Return "her"
	EndIf
	Return "him"
EndFunction

Function SyncOwnerTitle()
	GlobalVariable g = Game.GetFormFromFile(0x00199C07, "MothrasPetplay.esp") as GlobalVariable   ; pc_OwnerTitle (dialogue replies)
	If g
		g.SetValue(OwnerTitleSetting as Float)
	EndIf
EndFunction

Bool Function IsTextMode(Int mode)
	; PETPLAY-AI (0.10.0): в AI-режиме сцены всегда идут текст-путём -
	; форс-гриты не нужны вовсе (реплики перехватывает TextTalk и отдаёт
	; мосту). MCM-тумблер оригинала в AI-режиме не важен; вернуться к
	; ванили можно только галкой "Show the mod's story boxes".
	Return (TextBoxTalks || MPN_SceneGate()) && mode >= 8 && mode <= 18
EndFunction

Function TextTalk(Int mode)
	If textBusy
		Return
	EndIf
	Actor sp = em.spouse
	Actor pl = lib.player
	If !sp || sp.IsDead()
		EndTalk()
		Return
	EndIf
	If UI.IsMenuOpen("Dialogue Menu") || Utility.IsInMenuMode() || pl.IsInCombat() || sp.IsInCombat() || pl.IsInFaction(em.SexLabAnimatingFaction)
		RegisterForSingleUpdate(2.0)
		Return
	EndIf
	textBusy = True
	If sp.IsDisabled()
		sp.Enable()
	EndIf
	If !sp.Is3DLoaded() || sp.GetParentCell() != pl.GetParentCell() || sp.GetDistance(pl) > 700.0
		Float a = pl.GetAngleZ()
		sp.MoveTo(pl, -200.0 * Math.Sin(a), -200.0 * Math.Cos(a), 0.0)    ; catches up with you
		Utility.Wait(0.5)
	EndIf
	; PETPLAY-AI (0.10.0): вместо ванильного бокса - шаг уходит мосту
	; (тихое событие в ленту + владелец говорит свою версию вслух);
	; 3 секунды темпа, чтобы реплика LLM успела прозвучать до следующего шага
	If MPN_SceneGate()
		MPNNotifySceneLine(MPN_TalkDesc(mode), 0, None)
		Utility.Wait(3.0)
	Else
		Debug.MessageBox(TalkText(mode))
		Utility.Wait(0.2)                  ; game time stops while the box is open
	EndIf
	textBusy = False
	If mode <= 10
		KennelTalk(mode - 7)
	ElseIf mode == 11
		JarlTalk(1)
	ElseIf mode <= 14
		PilloryTalk(mode - 11)
	Else
		If mode == 16 && DrinkSlot().OwnerTier >= 2
			ShareADrink()
		EndIf
		DrinkTalk(mode - 14)
	EndIf
EndFunction

; I Need a Drink: a tipsy owner shares - the pet drinks it on the spot (MI Survival counts it)
Function ShareADrink()
	Potion mead = Game.GetForm(0x00034C5D) as Potion        ; Nord Mead
	If mead && !Gagged()
		lib.player.AddItem(mead, 1, True)
		lib.player.EquipItem(mead, False, True)
	EndIf
EndFunction

String Function TalkText(Int mode)
	Actor sp = em.spouse
	String who = sp.GetDisplayName()
	String title = OwnerTitle()
	String his = OwnerHis()
	String him = OwnerHim()
	String girl = "boy"
	If lib.player.GetActorBase().GetSex() == 1
		girl = "girl"
	EndIf
	; the owner's tone (bond rank -> tone, Owner MCM page); Teasing = the texts below
	pc_Owner ow = OwnerQ()
	If ow
		Int tone = ow.Tone()
		String alt = ""
		If tone != 2
			alt = pc_Texts.EventText(mode, tone, who, title, his, him, girl, DrinkSlot().InnkeeperName())
		EndIf
		Int fb = ow.ToneFallback(tone)
		If alt == "" && fb != tone && fb != 2
			alt = pc_Texts.EventText(mode, fb, who, title, his, him, girl, DrinkSlot().InnkeeperName())
		EndIf
		If alt != ""
			Return alt
		EndIf
	EndIf
	If mode == 8
		Return who + " hooks a finger through the ring of your collar and tips your face up.\n\n\"Hey pet, I need to stop by the temple, then run some errands. I will drop you off with the other pets.\"\n\nThe other pets. The kennel. Your thighs press together at the thought of being left down there among the beasts - and the leash clicks onto your collar before you can say a word.\n\n\"Okay, I understand, " + title + ".\"\n\n\"Follow me.\""
	ElseIf mode == 9
		Return "Past the gate the air is thick with straw and musk. Warm animal eyes follow your every move as " + who + " unclips the leash and gives your bare bottom a playful pat.\n\n\"Okay, be a good " + girl + " for me.\"\n\nThe gate swings shut behind " + him + ". The lock turns with a heavy clunk, and the footsteps fade away up the stairs.\n\nIt's just you and the beasts now."
	ElseIf mode == 10
		Return "The lock clunks open. " + who + " stands at the gate, drinking in the sight of you - flushed, filthy, straw tangled in your hair.\n\n\"I'm so proud of you, darling!\"\n\n\"Looks like you had fun down here my little pet.\"\n\nA slow smile, a finger under your chin.\n\n\"What an adorable little beast whore you are. Let's head out.\""
	ElseIf mode == 11
		Return who + " gives the leash a short tug and you stop at heel, eyes on the floor.\n\n\"Darling, I need to have a word with the Jarl. Please be a good, silent, little pet.\"\n\nA good, silent little pet - in front of the whole court. You feel every gaze in the hall slide over your collar as you are led forward."
	ElseIf mode == 12
		Return "\"Pet!\"\n\nYou snap to attention. " + who + " is already looking past you, toward the market stalls.\n\n\"I have some shopping to do in town today, and I might stop by the tavern after. So, we're going to make sure you stay out of the way.\"\n\n\"Yes, " + title + ".\"\n\n\"I know just the spot to keep you out of trouble. Follow!\"\n\nThe leash goes taut, and you are led out to the busiest street in town, where everyone can see."
	ElseIf mode == 13
		Return "Wood and iron close around you with a final, heavy click. You test it once - nothing gives. Passers-by are already slowing down to stare.\n\n" + who + " steps back to admire the view, then cups your chin and smiles.\n\n\"There we go. Nice and snug. Be a good " + girl + " and let the town have a good look at you. I'll be back when I'm done.\"\n\nAnd then you are alone - on display, with nothing to do but wait, and be looked at."
	ElseIf mode == 14
		Return "Hours later: familiar footsteps. " + who + " strolls up with a full shopping bag and a little wine on " + his + " breath, and takes " + his + " sweet time unlocking you.\n\n\"There we go. Good " + girl + ". I hope you gave the whole town a nice show.\"\n\nYour legs wobble as you straighten up. The leash clicks back onto your collar.\n\n\"Let's be on our way, come.\""
	ElseIf mode == 15
		Return "The warmth of the hearth and the smell of spilled ale wash over you as you come in. " + who + " stops just inside the door, eyes already on the bar, and pats your head.\n\n\"" + pc_Texts.MomDad(title) + " needs some mead. Behave yourself while I quench my thirst.\"\n\nBefore you can answer you are steered to the spot beside the entrance - right where every patron who walks in will see you first."
	ElseIf mode == 16
		Int t16 = DrinkSlot().OwnerTier
		If t16 >= 3
			Return "Two hours and far too many tankards later, " + who + " weaves back over, singing something filthy, and fumbles with your lock for a good while.\n\n\"There she- there you are! My PET! Everyone, this is my pet!\"\n\nA tankard is pressed into your hands. \"Drink! Drink with me! Then - then we pay. Somehow.\""
		ElseIf t16 == 2
			Return who + " comes back flushed and grinning, two tankards in hand, and lets you out.\n\n\"Ahh, that hit the spot. Here - you've been so good, have one on me.\" One of the tankards is yours.\n\n\"Drink up. Then we settle my tab. Come along, pet.\""
		EndIf
		Return "Two hours, a few tankards and a lot of laughter at the bar later, " + who + " saunters back over, cheeks flushed, and lets you out.\n\n\"Ahh, that hit the spot. Time to settle my tab. Come along, pet.\"\n\nThe leash snaps onto your collar and you are led, a little unsteady, toward the counter."
	ElseIf mode == 17
		Int t17 = DrinkSlot().OwnerTier
		If t17 >= 3
			Return who + " slaps the counter far too hard.\n\n\"Innkeeper! My dear, dear friend. I have NO money. None! But I have THIS.\" A wobbly gesture at you. \"Best pet in Skyrim. Pays for everything. Go on, pet - pay the nice " + DrinkSlot().InnkeeperName() + ". Pay 'em good.\"\n\nHalf the room cheers."
		ElseIf t17 == 2
			Return who + " leans on the counter with a lopsided smile.\n\n\"Funny thing - I seem to have drunk more than I brought.\" A hand on the back of your neck nudges you forward. \"Luckily, I brought my pet. Go on, sweetheart. Make it worth " + DrinkSlot().InnkeeperName() + "'s while.\""
		EndIf
		Return who + " leans on the counter and gives " + DrinkSlot().InnkeeperName() + " an apologetic little shrug.\n\n\"I'm a little short on coin tonight. But my pet here will happily cover the drinks.\"\n\nA firm hand on the back of your neck pushes you forward.\n\n\"Go on, pet. Pay the innkeeper.\""
	EndIf
	If DrinkSlot().OwnerTier >= 3
		Return "When it's over, " + who + " is asleep on the bar, snoring happily.\n\nYou have to wake " + him + " up. \"Mm? Oh! Good pet. Best pet. Our tab is... settled?\" A hiccup. \"Let's go. You lead. I'll hold the leash. Wait, no -\""
	EndIf
	Return "When it's over, " + who + " drains the last of " + his + " mead and ruffles your hair.\n\n\"Good pet. Our tab is settled. Let's go.\"\n\nBehind the counter, " + DrinkSlot().InnkeeperName() + " looks very satisfied with the payment."
EndFunction

; ===========================================================================
; The collar: scenes (SexLab strip), device swaps and other mods can take it off for a
; moment. Guards give that a grace period, and your owner locks it back on.
; ===========================================================================
Bool Property RecollarOn = True Auto Hidden          ; owner puts a missing collar back on
Float Property NoRecollarUntil = -100.0 Auto Hidden  ; game time - set by the Debug page removals
Float lastSceneAt = -100.0
Float collarMissingSince = 0.0

; real seconds the collar has been missing outside a scene (0 = wearing it)
Float Function CollarMissingFor()
	If collarMissingSince <= 0.0
		Return 0.0
	EndIf
	Return Utility.GetCurrentRealTime() - collarMissingSince
EndFunction

Bool Function RecentScene(Float secs)
	Return Utility.GetCurrentRealTime() - lastSceneAt < secs
EndFunction

Function CollarWatch()
	Actor pl = lib.player
	; PETPLAY-AI (0.26.0, 0.27.0, 0.28.1): ошейник - дело ServitudeNet (категория
	; Devices панели): выбранный держит его собственный сторож на тике алиаса
	; игрока (SN_CollarWatch -> SN_Collar.Watch: "надет ли любой ошейник", без
	; условий "владелец рядом / не в бою", со своим уведомлением игроку), а при
	; выборе "No collar" ошейника нет вовсе. Поэтому Petplay свой ошейник не
	; надевает никогда, а надетый (прошлая версия мода, прежний выбор) снимается.
	; Учёт "без ошейника с..." остаётся - по нему работает закон "Out of your
	; collar". Ушки и хвост - GearWatch, не тут
	If pl.IsEquipped(lib.collarScript) && !pl.IsInFaction(em.SexLabAnimatingFaction) && !Utility.IsInMenuMode()
		lib.unequipPetCollar()
		collarMissingSince = 0.0
		Return
	EndIf
	Float rt = Utility.GetCurrentRealTime()
	If pl.IsInFaction(em.SexLabAnimatingFaction)
		lastSceneAt = rt
		collarMissingSince = 0.0
		Return
	EndIf
	If pl.WornHasKeyword(lib.zad.zad_DeviousCollar)
		collarMissingSince = 0.0
		Return
	EndIf
	If rt - lastSceneAt < 5.0
		Return                     ; the scene just ended - let SexLab / DD redress first
	EndIf
	If collarMissingSince <= 0.0
		collarMissingSince = rt
		Return
	EndIf
	Return                     ; PETPLAY-AI: свой ошейник надевает сам ServitudeNet - проверка и уведомление Petplay не работают
EndFunction

; ===========================================================================
; Pet gear: ears and a tail (any armor - GR Inari EarsTails, or whatever you wear).
; Picked on the MCM Pet Life page; locked on like the collar while you are a pet.
; ===========================================================================
Armor Property PetEars Auto Hidden
Armor Property PetTail Auto Hidden
Bool Property GearNow = False Auto Hidden      ; MCM: fit the new choice at the next check
Bool gearLocked = False
Float gearMissingSince = 0.0

Bool Function GearMissing(Armor a)
	Return a && !lib.player.IsEquipped(a)
EndFunction

; a locked Devious Device already sits in that slot - never fight DD over it
Bool Function GearSlotBlocked(Armor a)
	Form w = lib.player.GetWornForm(a.GetSlotMask())
	If !w || w == a
		Return False
	EndIf
	Keyword kw = Keyword.GetKeyword("zad_Lockable")
	Return kw && w.HasKeyword(kw)
EndFunction

Bool Function GearPutOne(Armor a)
	If !a || GearSlotBlocked(a)
		Return False
	EndIf
	Actor pl = lib.player
	If pl.GetItemCount(a) < 1
		pl.AddItem(a, 1, True)
	EndIf
	pl.EquipItem(a, True, True)        ; True = you can not take it off yourself
	Return True
EndFunction

Function GearPut()
	Bool e = GearPutOne(PetEars)
	Bool t = GearPutOne(PetTail)
	gearLocked = e || t
EndFunction

; take the lock off (the item stays on - it is yours now)
Function GearUnlockOne(Armor a)
	Actor pl = lib.player
	If a && pl.IsEquipped(a)
		pl.UnequipItem(a, False, True)
		pl.EquipItem(a, False, True)
	EndIf
EndFunction

Function GearUnlock()
	GearUnlockOne(PetEars)
	GearUnlockOne(PetTail)
	gearLocked = False
EndFunction

; MCM: a new choice for ears (slot 0) or the tail (slot 1); None = nothing locked
Function SetPetGear(Int slot, Armor a)
	Armor old = PetEars
	If slot == 1
		old = PetTail
	EndIf
	If old && old != a
		GearUnlockOne(old)
	EndIf
	If slot == 1
		PetTail = a
	Else
		PetEars = a
	EndIf
	gearLocked = False
	GearNow = a != None
EndFunction

String Function GearWord()
	If PetEars && PetTail
		Return "ears and tail"
	ElseIf PetTail
		Return "tail"
	EndIf
	Return "ears"
EndFunction

; the Pet Life toggle: plug off -> Pet Project's pet plug comes off; on -> it goes on
Function PlugSync()
	Actor pl = lib.player
	If pl.IsInFaction(em.SexLabAnimatingFaction) || UI.IsMenuOpen("Dialogue Menu")
		Return
	EndIf
	If !PetPlug
		plugWasOn = False
		If pl.IsEquipped(lib.plugTeaserVagScript) || pl.IsEquipped(lib.plugHelperVagScript)
			lib.unequipPetPlugs(True)          ; off (the default): no pet plug
		EndIf
	ElseIf !plugWasOn
		plugWasOn = True
		If PetNow()
			lib.equipCurrentPetPlug()
			Debug.Notification(Owner() + " slips your pet plug in.")
		EndIf
	EndIf
EndFunction

; the chastity belt (Pet Project's open belt) - optional, off by default. Events still take it
; off and put it back themselves (pp_lib unequipPetBelt / equipCurrentPetBelt); this only
; puts it on once when switched on and keeps it off while switched off.
Function BeltSync()
	Actor pl = lib.player
	If pl.IsInFaction(em.SexLabAnimatingFaction) || UI.IsMenuOpen("Dialogue Menu")
		Return
	EndIf
	If !ChastityBelt
		beltWasOn = False
		If lib.petBeltWorn() >= 0
			lib.removePetBeltNow()            ; off (the default): no belt
		EndIf
	ElseIf !beltWasOn
		beltWasOn = True
		If PetNow() && lib.petBeltWorn() < 0
			lib.equipCurrentPetBelt()
			Debug.Notification(Owner() + " locks your chastity belt on.")
		EndIf
	EndIf
EndFunction

; the pet cuffs (Pet Project's arm and leg cuffs) - optional, off by default. Switched on:
; locked on once (while you're a pet). Switched off: no pet cuffs at all - Pet Project's cuff
; periods don't start (pp_config.allowCuffs needs PetCuffs) and any worn pet cuffs come off.
Function CuffsSync()
	Actor pl = lib.player
	If pl.IsInFaction(em.SexLabAnimatingFaction) || UI.IsMenuOpen("Dialogue Menu")
		Return
	EndIf
	If lib.rm.isCuffed
		lib.rm.endCuffPeriod()            ; Pet Project's cuffing event is gone (old saves)
	EndIf
	If !PetCuffs
		; off = no pet cuffs at all
		Bool was = cuffsWasOn
		cuffsWasOn = False
		Float rt = Utility.GetCurrentRealTime()
		If lib.petCuffsWorn() > 0 && (rt - cuffsOffTry > 20.0 || rt < cuffsOffTry)
			cuffsOffTry = rt
			lib.unequipPetCuffs()
			If was
				Debug.Notification(Owner() + " unlocks your cuffs.")
			EndIf
		EndIf
	ElseIf !cuffsWasOn && PetNow()
		cuffsWasOn = True
		If lib.petCuffsWorn() < 3
			lib.equipPetCuffs()
			Debug.Notification(Owner() + " locks cuffs on your wrists and ankles.")
		EndIf
	EndIf
EndFunction

; "I no longer want to wear the belt." (owner menu) - same as switching Pet Life > Chastity belt off
Function BeltOffAsk(Actor sp)
	ChastityBelt = False
	beltWasOn = False
	Utility.Wait(1.0)
	If lib.petBeltWorn() >= 0
		lib.removePetBeltNow()
	EndIf
	Debug.Notification(Owner() + " unlocks your chastity belt.")
EndFunction

; Default Pet Gear (Spouse MCM > Owner): every 30 s, put back the pet cuffs / belt / plug that are
; switched on but missing - not during events, scenes, dialogue or combat, and never over another
; device in the same slot (a deal's DD cuffs, a deal's belt or plug). Switched-off pieces are taken
; off by CuffsSync / BeltSync / PlugSync.
Float gearCheckAt = 0.0
Function DefaultGearCheck()
	Float rt = Utility.GetCurrentRealTime()
	If rt < gearCheckAt - 60.0
		gearCheckAt = 0.0                 ; the real-time clock restarted (new session)
	EndIf
	If rt < gearCheckAt
		Return
	EndIf
	gearCheckAt = rt + 30.0
	Actor pl = lib.player
	If Paused || !PetNow() || em.eventRunning || pl.IsInFaction(em.SexLabAnimatingFaction) || pl.IsInCombat() || UI.IsMenuOpen("Dialogue Menu")
		Return
	EndIf
	If rt - lastSceneAt < 10.0
		Return
	EndIf
	zadLibs z = lib.zad
	If PetCuffs && cuffsWasOn
		Int cw = lib.petCuffsWorn()
		Bool armsFree = Math.LogicalAnd(cw, 1) == 0 && !pl.WornHasKeyword(z.zad_DeviousArmCuffs)
		Bool legsFree = Math.LogicalAnd(cw, 2) == 0 && !pl.WornHasKeyword(z.zad_DeviousLegCuffs)
		If armsFree || legsFree
			lib.equipPetCuffs()
			Debug.Notification(Owner() + " locks your cuffs back on.")
		EndIf
	EndIf
	If ChastityBelt && beltWasOn && lib.petBeltWorn() < 0 && !pl.WornHasKeyword(z.zad_DeviousBelt)
		lib.equipCurrentPetBelt()
		Debug.Notification(Owner() + " locks your chastity belt back on.")
	EndIf
	If PetPlug && plugWasOn && !pl.IsEquipped(lib.plugTeaserVagScript) && !pl.IsEquipped(lib.plugHelperVagScript) && !pl.WornHasKeyword(z.zad_DeviousPlugVaginal)
		lib.equipCurrentPetPlug()
		Debug.Notification(Owner() + " slips your pet plug back in.")
	EndIf
EndFunction

; Pet Project's food events (Breakfast, Lunch break) start at weight 0 - once per save; raise them
; on the Events page if you want them
Function FoodEventsOff()
	If StorageUtil.GetIntValue(None, "pc_foodEventsOff", 0) == 1
		Return
	EndIf
	If !em.eventList
		Return
	EndIf
	Int found = 0
	Int i = 0
	While i < em.eventList.Length
		pp_baseEvent e = em.eventList[i]
		If e && (e.eventName == "Breakfast" || e.eventName == "Lunch break")
			e.weight = 0
			found += 1
		EndIf
		i += 1
	EndWhile
	If found >= 2
		StorageUtil.SetIntValue(None, "pc_foodEventsOff", 1)
	EndIf
EndFunction

Function GearWatch()
	If !PetEars && !PetTail
		Return
	EndIf
	Actor pl = lib.player
	If Paused || !PetNow()
		If gearLocked
			GearUnlock()
		EndIf
		gearMissingSince = 0.0
		Return
	EndIf
	Float rt = Utility.GetCurrentRealTime()
	If pl.IsInFaction(em.SexLabAnimatingFaction) || rt - lastSceneAt < 5.0
		gearMissingSince = 0.0
		Return
	EndIf
	If GearNow
		GearNow = False
		GearPut()
		gearMissingSince = 0.0
		Debug.Notification(Owner() + " fits your pet " + GearWord() + " and locks them on.")
		Return
	EndIf
	If !GearMissing(PetEars) && !GearMissing(PetTail)
		gearMissingSince = 0.0
		If !gearLocked
			GearPut()                  ; worn but not locked yet (new save, after a pause)
		EndIf
		Return
	EndIf
	If gearMissingSince <= 0.0
		gearMissingSince = rt
		Return
	EndIf
	If !RecollarOn || rt - gearMissingSince < 8.0 || Utility.GetCurrentGameTime() < NoRecollarUntil
		Return
	EndIf
	If !em.spouse || !em.isSpouseNearby() || pl.IsInCombat() || UI.IsMenuOpen("Dialogue Menu")
		Return
	EndIf
	GearPut()
	gearMissingSince = 0.0
	If gearLocked
		Debug.Notification(Owner() + " puts your pet " + GearWord() + " back on.")
		lib.log("[gear] put back on by the owner")
	EndIf
EndFunction

; ===========================================================================
; Private Needs - Orgasm (optional - see pc_PNO): potty breaks, and a pet is not a criminal
; ===========================================================================
Bool Property PeeWalks = True Auto Hidden          ; owner calls a potty break when your bladder fills up
Int Property PeeAt = 80 Auto Hidden                ; at this bladder % (PNO: 100 = full)
Int Property PeeBountyPet = 0 Auto Hidden          ; Mothra's Petplay law: relieving yourself in public (hold capitals)
Int Property PeeBountyPerson = 40 Auto Hidden      ; (Private Needs' own crime setting should be off)
Float lastPNOCheck = -100.0
Float lastPee = -100.0
Float peeEndAt = 0.0
Bool peeBusy = False

; a pet right now: owner close by, or in a city where you are a registered Pet
Bool Function PetHere()
	If !PetNow()
		Return False
	ElseIf em.spouse && em.isSpouseNearby()
		Return True
	EndIf
	ppc_customEvent09 j = JarlSlot()
	Int h = j.HoldHere()
	Return h >= 0 && j.IsPetIn(h)
EndFunction

Bool Function PeeOk()
	Return PeeWhyNot() == ""
EndFunction

; why no potty break right now ("" = one can start) - shown on the MCM Pet Life page
String Function PeeWhyNot()
	Actor pl = lib.player
	If !pc_PNO.Installed()
		Return "Private Needs not installed"
	ElseIf !PeeWalks
		Return "potty breaks are off"
	ElseIf Paused
		Return "Mothra's Petplay is paused"
	ElseIf !PetNow()
		Return "you aren't a pet right now"
	EndIf
	Float b = pc_PNO.Bladder()
	If b < 0.0
		Return "bladder not tracked (PNO: register + bladder on)"
	ElseIf b < PeeAt as Float
		Return "bladder " + (b as Int) + "% (needs " + PeeAt + "%)"
	ElseIf peeBusy
		Return "a potty break is running"
	ElseIf Utility.GetCurrentGameTime() - lastPee <= 1.0 / 24.0
		Return "had one less than an hour ago"
	ElseIf !em.spouse || !em.isSpouseNearby()
		Return "owner not nearby"
	ElseIf !InCityOrHome()
		Return "not in a city, town, inn or home"
	ElseIf em.eventRunning
		Return "a Petplay event is running"
	ElseIf KennelBusy
		Return "Time in the Kennel is running"
	ElseIf pc_DealTalkMode.GetValueInt() != 0
		Return "a deal talk is running"
	ElseIf pl.IsInCombat() || pl.IsOnMount() || pl.IsInFaction(em.SexLabAnimatingFaction) || pl.IsArrested()
		Return "busy (combat, riding, a scene or arrested)"
	ElseIf Utility.IsInMenuMode() || UI.IsMenuOpen("Dialogue Menu")
		Return "a menu is open"
	EndIf
	Return ""
EndFunction

; Utility.GetCurrentRealTime() starts at 0 every time the game is launched, so real-time
; stamps kept in a save mean nothing after loading it in a new session. Without this, the
; potty-break and law checks waited until the new session caught up with the old clock.
Function ResetClocks()
	nextLawCheck = 0.0
	lastSceneAt = -100.0
	collarMissingSince = 0.0
	gearMissingSince = 0.0
	lastCastAt = -100.0
	lastPNOCheck = -100.0
	lastTollGrant = -100.0
	If peeBusy
		peeEndAt = 0.0
	EndIf
	If PeeAt <= 0
		PeeAt = 80                     ; a save from before potty breaks existed
	EndIf
EndFunction

Function PNOTick()
	Float rt = Utility.GetCurrentRealTime()
	If rt - lastPNOCheck < 5.0 && rt >= lastPNOCheck
		Return
	EndIf
	lastPNOCheck = rt
	If peeBusy && (rt >= peeEndAt || peeEndAt - rt > 60.0)
		PeeFinish()
	EndIf
	If PeeOk()
		PeeEvent()
	EndIf
EndFunction

String Function PetGirlWord()
	If lib.player.GetActorBase().GetSex() == 1
		Return "girl"
	EndIf
	Return "boy"
EndFunction

; "Good girl goes pee for me" - a quick event, PNO's own pee sequence without the hotkey
Function PeeEvent()
	peeBusy = True
	lastPee = Utility.GetCurrentGameTime()
	String o = Owner()
	String g = PetGirlWord()
	String t = pc_Texts.PeeCall(ToneNow(), o, g)
	If t == ""
		Int v = Utility.RandomInt(0, 2)
		If v == 0
			t = o + " notices you shifting from foot to foot and smirks.\n\n\"Need to go, pet? Go on, then - right here. Good " + g + " goes pee for me.\""
		ElseIf v == 1
			t = "\"Squirming again?\" " + o + " points at the ground with a grin.\n\n\"Down you go. Good " + g + "s go pee when they're told - and they don't make their owner wait.\""
		Else
			t = o + " steers you aside by the collar.\n\n\"Potty break. Don't give me that look - pets don't get privacy.\" A pat on your head. \"Good " + g + " goes pee for me.\""
		EndIf
	EndIf
	Box(t)
	pc_PNO.Pee(lib.player)
	peeEndAt = Utility.GetCurrentRealTime() + 30.0
	StorageUtil.AdjustIntValue(None, "pc_pq_PottyBreaks", 1)
EndFunction

; PNO tells us when any relief sequence ends (its hotkey, a privy, our potty break).
; Petplay's own law, never PNO's settings: outdoors in a hold capital, a guard sees it.
Event OnPNOExcreteEnd(Form akActor, Int bladderLv, Int bowelLv, Bool bForce)
	Actor pl = lib.player
	If akActor != pl || peeBusy || !LawsOn || Paused || pl.IsInInterior()
		Return
	EndIf
	ppc_customEvent09 j = JarlSlot()
	Int h = j.HoldHere()
	If h < 0
		Return
	EndIf
	If j.IsCrownPet(h)
		Return                     ; the Crown's own pet: no crime
	EndIf
	Bool pet = j.IsPetIn(h) || (PetNow() && em.spouse && em.isSpouseNearby())
	Int b = PeeBountyPerson
	If pet
		b = PeeBountyPet
	EndIf
	If b <= 0
		Return
	EndIf
	Actor witness = GuardWitness()
	If !witness
		Return
	EndIf
	Faction cf = Game.GetFormFromFile(CrimeFactionId(h), "Skyrim.esm") as Faction
	cf.ModCrimeGold(b, False)
	Debug.Notification(witness.GetDisplayName() + ": Relieving yourself in the street! " + b + " gold bounty in " + j.HoldName(h) + ".")
	lib.log("[laws] relieving yourself in public in " + j.HoldName(h) + " +" + b)
	pc_Jail jl = Jail()
	If jl
		jl.ArrestOnCrime(witness, h)
	EndIf
EndEvent

Function PeeFinish()
	peeBusy = False
	String d = pc_Texts.PeeDone(ToneNow(), Owner(), PetGirlWord())
	If d == ""
		d = Owner() + ": \"That's my good " + PetGirlWord() + ".\""
	EndIf
	Debug.Notification(d)
	pc_Owner ow = OwnerQ()
	If ow && ow.HasOwner()
		ow.AddBond(1.0, "potty break")
	EndIf
EndFunction

; ===========================================================================
; Food, the Pet Bowl, and the rest of MI Survival (all optional - see pc_MI)
; ===========================================================================
Bool Property PetBowlFame = True Auto Hidden        ; eating from the bowl in town: SLSF Submissive fame
Bool Property PetTollFree = True Auto Hidden        ; MI tolls: registered pets with their owner pass free
Bool Property LeashBlocksTravel = True Auto Hidden  ; no fast travel on the leash or during an errand
Bool Property HangoverTalk = True Auto Hidden       ; MI hangover: a morning-after story box

Bool hadHangover = False
Bool travelBlocked = False
Float lastTollGrant = -100.0

; the owner's tone for the built-in texts (a newer tone borrows via its fallback)
Int Function ToneNow()
	pc_Owner ow = OwnerQ()
	If ow
		Return ow.ToneFallback(ow.Tone())
	EndIf
	Return 2
EndFunction

pc_Owner Function OwnerQ()
	Return Game.GetFormFromFile(0x00199C27, "MothrasPetplay.esp") as pc_Owner
EndFunction

Potion Function PetBowl()
	Return Game.GetFormFromFile(0x00199C26, "MothrasPetplay.esp") as Potion
EndFunction

pc_PetQuests Function PQ()
	Return Game.GetFormFromFile(0x00199C0E, "MothrasPetplay.esp") as pc_PetQuests
EndFunction

Bool Function PetNow()
	Return lib.marriage.IsRunning() && lib.marriage.GetStage() >= 200
EndFunction

Bool Function IsAlcoholName(String nm)
	Return StringUtil.Find(nm, "Mead") >= 0 || StringUtil.Find(nm, "Ale") >= 0 || StringUtil.Find(nm, "Wine") >= 0 || StringUtil.Find(nm, "Brandy") >= 0 || StringUtil.Find(nm, "Sujamma") >= 0 || StringUtil.Find(nm, "Flin") >= 0 || StringUtil.Find(nm, "Shein") >= 0 || StringUtil.Find(nm, "Mazte") >= 0 || StringUtil.Find(nm, "Matze") >= 0 || StringUtil.Find(nm, "Skooma") >= 0 || StringUtil.Find(nm, "Lactacid") >= 0
EndFunction

String Function Owner()
	If em.spouse
		Return em.spouse.GetDisplayName()
	EndIf
	Return "Your owner"
EndFunction

; PETPLAY-AI (0.9.0): в AI-режиме сторибоксы не показываются - в них реплики
; владельца и повествование за него, а в AI-режиме владелец говорит только
; через LLM. Текст уходит мосту (ModEvent "MPN_Story": тихое событие в историю
; SkyrimNet + мысль персонажа игрока). MCM-тогл "MPN_StoryBoxes" (вкладка AI
; Owner) возвращает ванильные боксы - тогда событие не шлётся вовсе.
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

; every potion the player uses passes here (from PlayerDrank)
Function AteSomething(Form item)
	If item == PetBowl()
		EatPetBowl()
		Return
	EndIf
	Potion p = item as Potion
	If !p || !p.IsFood() || IsAlcoholName(item.GetName())
		Return
	EndIf
	; food deals
	Int i = 0
	While i < MAX_SLOTS
		Int k = DealKind(slotDeal[i])
		If slotDeal[i] > 0 && slotPhase[i] == 1 && (k == 11 || k == 12)
			slotPhase[i] = 3
			; PETPLAY-AI (0.42.0): в AI-режиме правило о еде рвётся с первого куска
			; и закрывается ТЕМ ЖЕ МИГОМ - одно уведомление мосту, одна строка
			; игроку (MPNFailClose; причина - что было съедено - уходит параметром);
			; тоста и нарушения-«долга» больше нет
			If MPN_AIOn()
				MPNFailClose(i, ": you ate " + item.GetName())
				Return
			EndIf
			Debug.Notification("You ate " + item.GetName() + " - your deal is broken.")
			lib.log("[deals] broken by eating: " + DealName(slotDeal[i]))
			Return
		EndIf
		i += 1
	EndWhile
EndFunction


; the Pet Bowl: kneel, eat, feel very much like a pet
Function EatPetBowl()
	Actor pl = lib.player
	; finish-your-meal deal
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0 && slotPhase[i] == 1 && DealKind(slotDeal[i]) == 13 && slotLeft[i] > 0
			slotLeft[i] = slotLeft[i] - 1
			If slotLeft[i] == 0
				Debug.Notification("Every last bite. Your owner will be pleased.")
			EndIf
			i = MAX_SLOTS
		EndIf
		i += 1
	EndWhile
	; it's food now: the game (and MI Survival, if installed) feeds you like any stew
	If OwnerQ()
		OwnerQ().AddBond(1.0, "ate from the bowl")
	EndIf
	If !pl.IsInCombat() && !pl.IsInFaction(em.SexLabAnimatingFaction) && !pl.GetSitState() && !pl.WornHasKeyword(lib.zad.zad_DeviousHeavyBondage)
		Game.ForceThirdPerson()
		Debug.SendAnimationEvent(pl, "ZazAPC018")       ; kneel
		Utility.Wait(3.0)
	EndIf
	Bool watched = InTown() && OthersNearby()
	If watched && PetBowlFame && pc_Fame.Installed()
		Int e = ModEvent.Create("SLSF_Reloaded_SendManualFameGain")
		ModEvent.PushString(e, "Submissive")
		ModEvent.PushString(e, "Current")
		ModEvent.PushInt(e, 1)
		ModEvent.PushInt(e, 3)
		ModEvent.Send(e)
	EndIf
	; PETPLAY-AI (0.8.3): в AI-режиме сторибоксы миски молчат - в них реплики
	; владельца, а в AI-режиме владелец говорит только через LLM. Вместо бокса
	; мосту уходит факт (ModEvent "MPN_Bowl", float 1 = ел на людях): мост
	; регистрирует тихое персистентное событие и монеткой 50/50 решает, кому
	; реагировать - мысли игрока или реплике владельца. 0.9.0: MCM-тогл
	; "MPN_StoryBoxes" возвращает ванильные боксы (тогда событие не шлётся).
	; Механика не тронута: счётчик сделки kind 13, bond, анимация на коленях,
	; SLSF-слава.
	If MPN_AIOn() && StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) == 0
		Int ev = ModEvent.Create("MPN_Bowl")
		If ev
			ModEvent.PushString(ev, "ate")
			If watched
				ModEvent.PushFloat(ev, 1.0)
			Else
				ModEvent.PushFloat(ev, 0.0)
			EndIf
			ModEvent.Send(ev)
		EndIf
		Debug.SendAnimationEvent(pl, "IdleForceDefaultState")
		Return
	EndIf
	String o = Owner()
	String pb = pc_Texts.PetBowl(ToneNow(), o, PetWord(), watched)
	If pb != ""
		Box(pb)
		Debug.SendAnimationEvent(pl, "IdleForceDefaultState")
		Return
	EndIf
	Int v = Utility.RandomInt(0, 3)
	If watched && v <= 1
		Box("You kneel and eat from the bowl right there in the street. A couple of passers-by slow down to watch, and one of them laughs.\n\n\"Look at that,\" someone says. \"Eats just like a puppy.\"\n\nYour cheeks burn. It's very good stew.")
	ElseIf v == 0
		Box("On your knees, bowl on the ground, no spoon. That's how " + o + " likes it.\n\n\"Good " + PetWord() + ". Lick it clean, now.\"")
	ElseIf v == 1
		Box(o + " pats your head while you eat.\n\n\"There's my hungry little pet. Messy, though - you've got stew on your nose.\"\n\nThey don't wipe it off.")
	ElseIf v == 2
		Box("You eat every bit, kneeling, while " + o + " watches with open fondness.\n\n\"See? Isn't it nicer when I feed you? Everything tastes better when you've earned it.\"")
	Else
		Box("The bowl is warm, the stew is good, and " + o + " scratches behind your ear like you're a very good dog.\n\nYou try very hard not to wag.")
	EndIf
	Debug.SendAnimationEvent(pl, "IdleForceDefaultState")
EndFunction

String Function PetWord()
	If lib.player.GetActorBase().GetSex() == 1
		Return "girl"
	EndIf
	Return "boy"
EndFunction

Bool Function OthersNearby()
	Actor[] near = MiscUtil.ScanCellNPCs(lib.player, 1500.0, None, True)
	Int i = 0
	While i < near.Length
		If near[i] && near[i] != lib.player && near[i] != em.spouse && !near[i].IsChild()
			Return True
		EndIf
		i += 1
	EndWhile
	Return False
EndFunction

; every 15 game minutes (heartbeat)
Function SurvivalTick()
	If Paused || !PetNow()
		Return
	EndIf
	; the morning after
	Bool hung = pc_MI.HasHangover()
	If hung && !hadHangover && HangoverTalk && em.spouse && em.isSpouseNearby() && !em.eventRunning && pc_DealTalkMode.GetValueInt() == 0
		HangoverBox()
	EndIf
	hadHangover = hung
EndFunction


Function HangoverBox()
	String o = Owner()
	String hb = pc_Texts.Hangover(ToneNow(), o)
	If hb != ""
		Box(hb)
		Return
	EndIf
	Int v = Utility.RandomInt(0, 2)
	If v == 0
		Box("Your head is pounding. Your mouth tastes like a skeever slept in it.\n\n" + o + " looks far too cheerful about it. \"Good morning, sunshine! Rough night?\"\n\nThey open the shutters. All of them.")
	ElseIf v == 1
		Box(o + " finds you curled up with your face in your hands.\n\n\"Aww. Is my little pet hungover?\" A kiss on the top of your aching head. \"That's what you get for keeping up with me. Drink some water - and no whining.\"\n\nYou whine anyway.")
	Else
		Box("\"Up you get, grumpy.\" " + o + " nudges you with a foot.\n\n\"You were SO much fun last night. You don't remember? Oh, that's a shame. I'll tell you all about it.\"\n\nThey do. In detail. Loudly.")
	EndIf
EndFunction

; every few seconds (pc_DealEvent): tolls and leashed travel
Function SurvivalFastTick()
	If Paused
		Return
	EndIf
	Actor pl = lib.player
	; fast travel: not on the leash, not during an errand
	pc_PetQuests q = PQ()
	Bool want = LeashBlocksTravel && PetNow() && (lib.libLeash.isLeashed() || (q && q.Active()))
	If want && !travelBlocked
		Game.EnableFastTravel(False)
		travelBlocked = True
	ElseIf !want && travelBlocked
		Game.EnableFastTravel(True)
		travelBlocked = False
	EndIf
	CollarWatch()
	GearWatch()
	PlugSync()
	BeltSync()
	CuffsSync()
	DefaultGearCheck()
	FoodEventsOff()
	CatsuitSync()
	If pc_PNO.Installed()
		PNOTick()
	EndIf
	; MI Survival tolls: a registered pet walking in with its owner is property, not a visitor
	If PetTollFree && PetNow() && pc_MI.Installed() && em.spouse && !pl.IsInInterior()
		Float rt = Utility.GetCurrentRealTime()
		If rt - lastTollGrant > 20.0 && pl.GetWorldSpace() == Game.GetFormFromFile(0x3C, "Skyrim.esm") as WorldSpace && em.isSpouseNearby()
			lastTollGrant = rt
			ppc_customEvent09 j = JarlSlot()
			Int h = 0
			While h < 5
				If j.IsPetIn(h)
					pc_MI.GrantPassage(MICity(h), "Mothra's Petplay: owner's pet")
				EndIf
				h += 1
			EndWhile
		EndIf
	EndIf
EndFunction

; Mothra's Petplay hold order -> MI Survival city names (the five walled cities)
String Function MICity(Int h)
	String[] c = new String[5]
	c[0] = "Solitude"
	c[1] = "Whiterun"
	c[2] = "Markarth"
	c[3] = "Riften"
	c[4] = "Windhelm"
	Return c[h]
EndFunction

; ---- reward for getting through an event (called by the event manager) ----
Bool Property EventReward = True Auto Hidden
Int Property RewardGoldMin = 10 Auto Hidden
Int Property RewardGoldMax = 50 Auto Hidden

Function GiveEventReward(String evName)
	If evName != "" && evName != "Deals" && OwnerQ()
		OwnerQ().AddBond(2.0, evName)
	EndIf
	If !EventReward || Paused || evName == "Deals" || evName == ""
		Return
	EndIf
	Actor pl = lib.player
	Actor sp = em.spouse
	Int gold = Utility.RandomInt(PapyrusUtil.ClampInt(RewardGoldMin, 0, 1000), PapyrusUtil.ClampInt(RewardGoldMax, RewardGoldMin, 1000))
	String got = ""
	If gold > 0
		Reward(Game.GetForm(0x0000000F), gold, 1)
		got = gold + " gold"
	EndIf
	Potion lact = Game.GetFormFromFile(0x000343F2, "MilkModNEW.esp") as Potion     ; Lactacid (Milk Mod Economy)
	If lact
		Int n = Utility.RandomInt(1, 2)
		Reward(lact, n, 1)
		got += ", " + n + " Lactacid"
	EndIf
	Reward(PetBowl(), 1, 1)
	RewardMoment()
	got += ", a Pet Bowl"
	String who = "Your owner"
	If sp
		who = sp.GetDisplayName()
	EndIf
	Debug.Notification(who + " rewards their good pet: " + got + ".")
	lib.log("[reward] " + evName + ": " + got)
EndFunction

; ===========================================================================
; Rewards earned: everything your owner gives you for being good (MCM Pet Life page).
; Sources: 0 deals, 1 events, 2 pet quests, 3 begging, 4 walkies / shops, 5 owner's care, 6 solicitation
; ===========================================================================
Int Property RwGold = 0 Auto Hidden          ; gold received
Int Property RwItems = 0 Auto Hidden         ; items received (not counting gold)
Int Property RwItemValue = 0 Auto Hidden     ; their value (base gold value)
Int Property RwBowls = 0 Auto Hidden         ; Pet Bowls among them
Int Property RwCount = 0 Auto Hidden         ; times you were rewarded
Int[] rwBySource

Int Function RwSourceValue(Int src)
	If !rwBySource || src < 0 || src >= rwBySource.Length
		Return 0
	EndIf
	Return rwBySource[src]
EndFunction

String Function RwSourceName(Int src)
	String[] n = new String[7]
	n[6] = "Solicitation"
	n[0] = "Deals kept"
	n[1] = "Events"
	n[2] = "Pet quests"
	n[3] = "Begging"
	n[4] = "Walkies / shops"
	n[5] = "Owner's care (food, clothes)"
	If src < 0 || src > 6
		Return ""
	EndIf
	Return n[src]
EndFunction

; give it and count it
Function Reward(Form f, Int n, Int src, Bool silent = True)
	If !f || n < 1
		Return
	EndIf
	lib.player.AddItem(f, n, silent)
	TrackReward(f, n, src)
EndFunction

; count something already given (scripts that do their own AddItem)
Function TrackReward(Form f, Int n, Int src)
	If !f || n < 1
		Return
	EndIf
	If !rwBySource || rwBySource.Length < 7
		Int[] grown = new Int[7]
		If rwBySource
			Int k = 0
			While k < rwBySource.Length
				grown[k] = rwBySource[k]
				k += 1
			EndWhile
		EndIf
		rwBySource = grown
	EndIf
	Int v = 0
	If f == Game.GetForm(0x0000000F)
		RwGold += n
		v = n
	Else
		RwItems += n
		v = f.GetGoldValue() * n
		If v < 0
			v = 0
		EndIf
		RwItemValue += v
		If f == PetBowl()
			RwBowls += n
		EndIf
	EndIf
	If src >= 0 && src < 7
		rwBySource[src] = rwBySource[src] + v
	EndIf
EndFunction

; one reward "moment" (several items count once)
Function RewardMoment()
	RwCount += 1
EndFunction

Function ResetRewards()
	RwGold = 0
	RwItems = 0
	RwItemValue = 0
	RwBowls = 0
	RwCount = 0
	rwBySource = new Int[7]
EndFunction

; ===========================================================================
; "Mistress, I'm starting to get a little cold.": your owner gives you the transparent
; latex catsuit from Devious Devices - Expansion (suit, long gloves, boots). No effect of
; our own: with Frostfall, a text box suggests protection values to set in Frostfall's
; Equipment page (so Frostfall never becomes a requirement).
; ===========================================================================
Armor catSuit = None

String Function DDX()
	Return "Devious Devices - Expansion.esm"
EndFunction

Armor Function CatsuitPiece(Int i)        ; 0 suit, 1 long gloves, 2 boots (inventory items)
	Int[] ids = new Int[3]
	ids[0] = 0x03D2DB     ; zadx_catsuit_transparent_Inventory
	ids[1] = 0x049711     ; zadx_catsuit_longgloves_transparent_Inventory
	ids[2] = 0x03D2DD     ; zadx_catsuit_boots_transparent_Inventory
	If !Game.IsPluginInstalled(DDX())
		Return None
	EndIf
	Return Game.GetFormFromFile(ids[i], DDX()) as Armor
EndFunction

GlobalVariable Function CatGivenGlobal()
	Return Game.GetFormFromFile(0x00199C3D, "MothrasPetplay.esp") as GlobalVariable
EndFunction

; pc_TIF_ColdAsk
Function ColdAsk(Actor who)
	Actor pl = lib.player
	Armor s = CatsuitPiece(0)
	If !s
		Debug.Notification(Owner() + " looks through the pack - nothing warm in there. (Needs Devious Devices - Expansion.)")
		Return
	EndIf
	Int i = 0
	While i < 3
		Armor a = CatsuitPiece(i)
		If a && pl.GetItemCount(a) < 1
			Reward(a, 1, 5)
		EndIf
		i += 1
	EndWhile
	RewardMoment()
	CatGivenGlobal().SetValue(1.0)
	String o = Owner()
	Int tone = ToneNow()
	If tone == 0
		Debug.MessageBox(o + " tosses you a bundle of clear latex.\n\n\"A catsuit. It'll keep the chill off - and it hides absolutely nothing. Put it on.\"")
	ElseIf tone == 1
		Debug.MessageBox(o + " hands you a folded transparent catsuit, long gloves and boots.\n\n\"Wear these. You'll stay warm.\"")
	ElseIf tone == 4
		Debug.MessageBox(o + " pulls out a shiny, see-through latex catsuit with a big smile.\n\n\"Here, my darling! Toasty warm - and you'll look absolutely adorable in it!\"")
	Else
		Debug.MessageBox(o + " wraps a clear latex catsuit, gloves and boots around your shoulders.\n\n\"There. Put these on, sweetheart - they'll keep you warm, and everyone can still see my pretty pet.\"")
	EndIf
	If Game.IsPluginInstalled("Frostfall.esp")
		Utility.Wait(0.5)
		Debug.MessageBox("Frostfall: to make the catsuit keep you warm, put the three pieces on, then open Frostfall's MCM > Equipment page and set:\n\nTransparent catsuit (body): Warmth 110 (Fair), Coverage 91 (Excellent)\nLong gloves (hands): Warmth 12 (Fair), Coverage 29 (Excellent)\nBoots (feet): Warmth 12 (Fair), Coverage 29 (Excellent)\n\nThin latex - not very warm, but airtight and waterproof.")
	EndIf
EndFunction

; fast tick: the dialogue shows again if you lose the suit
Function CatsuitSync()
	If !catSuit
		catSuit = CatsuitPiece(0)
	EndIf
	GlobalVariable g = CatGivenGlobal()
	Bool has = catSuit && lib.player.GetItemCount(catSuit) > 0
	If g && (g.GetValue() >= 1.0) != has
		g.SetValue(has as Float)
	EndIf
EndFunction

; ===========================================================================
; Solicitation: "Would it be okay if I made us some money?" - with your owner's
; permission, anyone (not your owner, not a child) can be asked "Would you like to use
; this pet?" once a day. Success chance, gold and Speech XP: MCM Pet Life page.
; ===========================================================================
Int Property SolicitChance = 50 Auto Hidden     ; % that they say yes
Int Property SolicitGoldMin = 5 Auto Hidden
Int Property SolicitGoldMax = 25 Auto Hidden
Int Property SolicitXP = 50 Auto Hidden         ; Speech skill XP when they say yes
Int Property SolicitAsked = 0 Auto Hidden       ; stats
Int Property SolicitYes = 0 Auto Hidden
Int Property SolicitEarned = 0 Auto Hidden
Actor solNpc = None

GlobalVariable Function SolicitGlobal()
	Return Game.GetFormFromFile(0x00199C41, "MothrasPetplay.esp") as GlobalVariable
EndFunction

Faction Function SolicitFaction()
	Return Game.GetFormFromFile(0x00199C42, "MothrasPetplay.esp") as Faction
EndFunction

Bool Function SolicitOn()
	GlobalVariable g = SolicitGlobal()
	Return g && g.GetValue() >= 1.0
EndFunction

; pc_TIF_SolicitOn / pc_TIF_SolicitOff (and the MCM)
Function SolicitSet(Bool on)
	GlobalVariable g = SolicitGlobal()
	If g
		g.SetValue(on as Float)
	EndIf
	If on
		Debug.Notification("You may offer yourself to anyone in town: \"Would you like to use this pet?\"")
	Else
		Debug.Notification("No more soliciting for now.")
	EndIf
EndFunction

String Function SolicitNo(String n)
	Int v = Utility.RandomInt(0, 9)
	If v == 0
		Return n + " looks you up and down. \"Not today, pet.\""
	ElseIf v == 1
		Return n + " laughs. \"I'd sooner pay you to go away.\""
	ElseIf v == 2
		Return n + ": \"Does your owner know you're out here begging for it?\""
	ElseIf v == 3
		Return n + " goes red and hurries off without a word."
	ElseIf v == 4
		Return n + ": \"Ugh. Keep your leash away from me.\""
	ElseIf v == 5
		Return n + ": \"Can't afford a pet. Can barely afford bread.\""
	ElseIf v == 6
		Return n + " shakes their head. \"Married. Very married.\""
	ElseIf v == 7
		Return n + ": \"Maybe if you'd had a bath this week.\""
	ElseIf v == 8
		Return n + " pats your head like a dog's and walks on. \"Cute. No.\""
	EndIf
	Return n + ": \"Ask me again and I'm calling the guard.\""
EndFunction

String Function SolicitYesLine(String n)
	Int v = Utility.RandomInt(0, 7)
	If v == 0
		Return n + " grins. \"Well, aren't you a forward little thing. Come here.\""
	ElseIf v == 1
		Return n + " glances around, then nods. \"Quickly - before anyone sees.\""
	ElseIf v == 2
		Return n + ": \"Your owner's lending you out? Lucky me.\""
	ElseIf v == 3
		Return n + " pats your head. \"Good pet. Let's see what you're worth.\""
	ElseIf v == 4
		Return n + " doesn't even answer - just takes hold of your collar."
	ElseIf v == 5
		Return n + ": \"I've had a long day. You'll do nicely.\""
	ElseIf v == 6
		Return n + " counts the coins in their purse and smiles. \"Deal.\""
	EndIf
	Return n + ": \"I was hoping someone would ask.\""
EndFunction

String Function SolicitPaidLine(String n, Int gold)
	Int v = Utility.RandomInt(0, 4)
	If v == 0
		Return n + " tosses you " + gold + " gold. \"Give your owner my thanks.\""
	ElseIf v == 1
		Return n + " drops " + gold + " gold at your knees."
	ElseIf v == 2
		Return n + " tucks " + gold + " gold into your collar. \"Worth every coin.\""
	ElseIf v == 3
		Return n + " counts out " + gold + " gold. \"Same time tomorrow?\""
	EndIf
	Return n + " pays you " + gold + " gold and pats your head."
EndFunction

; pc_TIF_SolicitAsk
Function SolicitAsk(Actor npc)
	If !npc || solNpc
		Return
	EndIf
	If !UI.IsMenuOpen("Dialogue Menu")
		Return                                    ; a passing bark, not a conversation
	EndIf
	Faction f = SolicitFaction()
	If f
		npc.AddToFaction(f)                       ; once a day per person
		StorageUtil.FormListAdd(self, "pc_solicited", npc, False)
	EndIf
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 20
		Utility.WaitMenuMode(0.5)
		waited += 1
	EndWhile
	SolicitAsked += 1
	String n = npc.GetDisplayName()
	If Utility.RandomInt(1, 100) > PapyrusUtil.ClampInt(SolicitChance, 0, 100)
		Debug.MessageBox(SolicitNo(n))
		Return
	EndIf
	SolicitYes += 1
	Debug.MessageBox(SolicitYesLine(n))
	Utility.Wait(0.5)                             ; the scene starts once the box is closed
	If SolicitXP > 0
		Game.AdvanceSkill("Speechcraft", SolicitXP as Float)
	EndIf
	solNpc = npc
	RegisterForModEvent("HookAnimationEnd_PCSolicit", "OnSolicitSexEnd")
	lib.startPetNPCSex("any", npc, "PCSolicit")
EndFunction

Event OnSolicitSexEnd(Int tid, Bool hasPlayer)
	UnregisterForModEvent("HookAnimationEnd_PCSolicit")
	Actor npc = solNpc
	solNpc = None
	Int lo = PapyrusUtil.ClampInt(SolicitGoldMin, 0, 5000)
	Int gold = Utility.RandomInt(lo, PapyrusUtil.ClampInt(SolicitGoldMax, lo, 5000))
	Utility.Wait(1.5)
	If gold > 0
		Reward(Game.GetForm(0x0000000F), gold, 6)
		RewardMoment()
		SolicitEarned += gold
		StorageUtil.AdjustIntValue(None, "pc_solicitGold", gold)     ; for A Pet's Training ("Show me your price")
	EndIf
	If npc
		Debug.MessageBox(SolicitPaidLine(npc.GetDisplayName(), gold))
	EndIf
EndEvent

; ---- Walkies (custom event slot 6) ----
ppc_customEvent06 Function WalkSlot()
	Quest q = Game.GetFormFromFile(0x00199B45, "MothrasPetplay.esp") as Quest
	Return q.GetAlias(5) as ppc_customEvent06
EndFunction

; ---- I Need a Drink (custom event slot 7) ----
ppc_customEvent07 Function DrinkSlot()
	Quest q = Game.GetFormFromFile(0x00199B45, "MothrasPetplay.esp") as Quest
	Return q.GetAlias(6) as ppc_customEvent07
EndFunction

; talk fragments: 1 intro said, 2 "settle my tab" said, 3 offer said, 4 last line said
Function DrinkTalk(Int stepDone)
	EndTalk()
	DrinkSlot().TalkStep(stepDone)
EndFunction

; ---- Time in the Pillory (custom event slot 8) ----
ppc_customEvent08 Function PillorySlot()
	Quest q = Game.GetFormFromFile(0x00199B45, "MothrasPetplay.esp") as Quest
	Return q.GetAlias(7) as ppc_customEvent08
EndFunction

; talk fragments: 1 = pet agreed, 2 = goodbye said, 3 = last line said
Function PilloryTalk(Int stepDone)
	EndTalk()
	PillorySlot().TalkStep(stepDone)
EndFunction

; talk fragments: 1 = pet agreed, 2 = "be a good girl" said, 3 = "proud of you" said
Function KennelTalk(Int stepDone)
	EndTalk()
	KennelSlot().TalkStep(stepDone)
EndFunction

; next try in about half an in-game hour instead of the full cooldown
Function PostponeMood(Int mode)
	Float t = Utility.GetCurrentGameTime() + 0.5 / 24.0
	If mode == 4
		lastSkinny = t - SkinnyHours / 24.0
	ElseIf mode == 5
		lastFat = t - FatHours / 24.0
	Else
		lastArousalTalk = t - ArousalHours / 24.0
	EndIf
EndFunction

; Talk didn't happen in time (spouse stuck, player busy...): say it in text instead
Function TalkTimeout()
	Int mode = pc_DealTalkMode.GetValueInt()
	lib.warn("[deals] force greet didn't happen within a minute (mode " + mode + ") - using text instead")
	String who = em.spouse.GetDisplayName()
	If mode == 1
		pc_DealSellTarget.SetValue(PapyrusUtil.ClampInt(SellTarget, 1, 10) as Float)
		If DealKind(offerDeal) == 2
			; heavy bondage isn't handed out through a text box - pick something lighter
			noHeavy = True
			offerDeal = PickDeal()
			noHeavy = False
			If offerDeal == 0
				EndTalk()
				FinishOfferEvent()
				Return
			EndIf
		EndIf
		String ot = OfferText(offerDeal)
		If DealKind(offerDeal) == 5
			ot = "You need to carry your weight more.\nSell yourself out to " + SellTarget + " people."
		EndIf
		Debug.MessageBox(who + ":\n" + ot)
		TalkAccepted()
	ElseIf mode == 2
		Debug.Notification(who + ": You did what I asked, pet. That's my good girl.")
		TalkDone()
	ElseIf mode == 3
		TalkBroken()
	ElseIf mode == 4
		Debug.Notification(who + ": Pet, you are looking a little skinny. Take this, pay me later.")
		TalkSkinny()
	ElseIf mode == 5
		Debug.Notification(who + ": Pig, you need to slim down. I'm taking all your food.")
		TalkFat()
	ElseIf mode == 6
		Debug.Notification(who + ": It is time to spice up your life, my little dumb pet.")
		TalkArousal(True)
	ElseIf mode == 7
		Debug.Notification(who + ": Aren't you a horny little monster. Control yourself, slut.")
		TalkArousal(False)
	Else
		EndTalk()
	EndIf
EndFunction

; ===========================================================================
; Applying / ending deals
; ===========================================================================
Int Function FreeSlot()
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] == 0
			Return i
		EndIf
		i += 1
	EndWhile
	Return -1
EndFunction

; Picks a random device from a DD list, gives it to the player and locks it on.
Armor Function LockFromList(LeveledItem list)
	If !list
		Return None
	EndIf
	zadDeviceLists d = DeviceLists()
	Armor inv = None
	Int tries = 0
	While !inv && tries < 6
		inv = d.GetRandomDevice(list)
		If inv && (inv.HasKeyword(lib.zad.zad_QuestItem) || inv.HasKeyword(lib.zad.zad_BlockGeneric))
			inv = None
		EndIf
		tries += 1
	EndWhile
	If inv
		lib.player.AddItem(inv, 1, True)
		lib.zad.LockDevice(lib.player, inv)
	EndIf
	Return inv
EndFunction

Bool Function Worn(Armor rend)
	Return !rend || lib.player.IsEquipped(rend)
EndFunction

Function ApplyDeal(Int id)
	If DealKind(id) == 8
		lib.log("[deals] sex with the spouse")
		Utility.Wait(1.0)
		lib.startPetSex("any", em.spouse)
		Return
	ElseIf DealKind(id) == 9
		lib.log("[deals] solo show")
		Utility.Wait(1.0)
		lib.startSoloSex(lib.player)
		Return
	EndIf
	Int i = FreeSlot()
	If i < 0 || id <= 0
		Return
	EndIf
	slotDeal[i] = id
	slotEnd[i] = Utility.GetCurrentGameTime() + DEAL_HOURS / 24.0
	slotPhase[i] = 1
	slotStrikes[i] = 0
	slotItem[i] = None
	slotItem2[i] = None
	slotRend[i] = None
	slotRend2[i] = None
	slotLeft[i] = 0
	Int kind = DealKind(id)
	If kind == 1 || kind == 2 || kind == 3
		slotItem[i] = LockFromList(DealList(id))
		slotItem2[i] = LockFromList(DealList2(id))
		If slotItem[i]
			slotRend[i] = lib.zad.GetRenderedDevice(slotItem[i])
		EndIf
		If slotItem2[i]
			slotRend2[i] = lib.zad.GetRenderedDevice(slotItem2[i])
		EndIf
		; DD takes a moment to lock (longer for heavy bondage)
		Int waitN = 0
		While waitN < 10 && slotItem[i] && !(Worn(slotRend[i]) && Worn(slotRend2[i]))
			Utility.Wait(1.0)
			waitN += 1
		EndWhile
		If !slotItem[i] || !(Worn(slotRend[i]) && Worn(slotRend2[i]))
			; no device found, or DD refused it (something already in that slot)
			lib.warn("[deals] could not lock the device for " + DealName(id))
			ClearSlot(i)
			; PETPLAY-AI: в AI-режиме никакого автовыбора замены и никаких
			; тостов - чем заменить несостоявшуюся сделку, решает владелец
			; (ApplyDealAI вернёт ему честную причину отказа)
			If MPN_AIOn()
				Return
			EndIf
			Int fb = PickFallback()
			If fb > 0
				Debug.Notification(em.spouse.GetDisplayName() + ": That won't fit with what you're wearing. " + FallbackLine(fb))
				ApplyDeal(fb)
			Else
				Debug.Notification(em.spouse.GetDisplayName() + " couldn't get the " + DealName(id) + " on you - the deal is off.")
			EndIf
			Return
		EndIf
	ElseIf kind == 5
		StorageUtil.FormListClear(self, PAID_LIST)   ; clients counted so far
		slotLeft[i] = SellTarget
		RegisterForModEvent("HookAnimationEnd", "OnAnySexEnd")
		Debug.Notification("Clients to go: " + SellTarget)
	ElseIf kind == 7
		lib.stripActor(lib.player)
	ElseIf kind == 10
		pc_DealHumiliate.SetValue(1.0)
		Debug.Notification("Talk to someone in town...")
	ElseIf kind == 6
		slotLeft[i] = DrinkCount(id)
		Potion p = DrinkItem(id)
		If p
			lib.player.AddItem(p, slotLeft[i])
		EndIf
	ElseIf kind == 11
		slotEnd[i] = Utility.GetCurrentGameTime() + 1.0          ; a whole day without food
	ElseIf kind == 12
		lib.player.AddItem(PetBowl(), 1)
	ElseIf kind == 13
		slotLeft[i] = 3
		lib.player.AddItem(PetBowl(), 3)
	EndIf
	lib.log("[deals] started " + DealName(id))
	Tick()
EndFunction

; A drink deal that can't be finished because the pet got gagged: naked instead,
; for the rest of the same twelve hours.
Function DrinkToStrip(Int i)
	String who = em.spouse.GetDisplayName()
	If HasDeal(STRIP_DEAL) || DealWeight[STRIP_DEAL] <= 0
		Debug.Notification(who + ": You can't drink with that in your mouth. Forget the drinks, pet.")
		ClearSlot(i)
		Return
	EndIf
	Debug.Notification(who + ": You can't drink with that in your mouth. Then you'll stay naked instead.")
	lib.log("[deals] " + DealName(slotDeal[i]) + " -> " + DealName(STRIP_DEAL) + " (gagged)")
	slotDeal[i] = STRIP_DEAL
	slotLeft[i] = 0
	slotStrikes[i] = 0
	lib.stripActor(lib.player)
EndFunction

String Function FallbackLine(Int id)
	If id == 24
		Return "Drink these skooma instead."
	ElseIf id == 25
		Return "Drink this lactacid instead."
	ElseIf id == 26
		Return "Drink these instead."
	EndIf
	Return "I'll just strip you naked for the next twelve hours."
EndFunction

; the deal is over: the owner unlocks the device AND takes it back (not left in your inventory)
Function UnlockItem(Armor inv, Armor rend)
	If !inv
		Return
	EndIf
	Actor pl = lib.player
	Bool took = False
	If rend && pl.IsEquipped(rend)
		took = True
		lib.zad.UnlockDevice(pl, inv, rend, None, True)
		Int w = 0
		While w < 10 && pl.IsEquipped(rend)
			Utility.Wait(0.3)
			w += 1
		EndWhile
	EndIf
	If pl.GetItemCount(inv) > 0
		pl.RemoveItem(inv, 1, True)
		took = True
	EndIf
	If rend && pl.GetItemCount(rend) > 0 && !pl.IsEquipped(rend)
		pl.RemoveItem(rend, pl.GetItemCount(rend), True)
	EndIf
	If took
		Debug.Notification(Owner() + " takes the " + inv.GetName() + " back.")
	EndIf
EndFunction

Function ClearSlot(Int i)
	Int id = slotDeal[i]
	If id <= 0
		Return
	EndIf
	Int kind = DealKind(id)
	If kind <= 3
		UnlockItem(slotItem[i], slotRend[i])
		UnlockItem(slotItem2[i], slotRend2[i])
	EndIf
	If kind == 10
		pc_DealHumiliate.SetValue(0.0)
	EndIf
	If kind == 5
		StorageUtil.FormListClear(self, PAID_LIST)
	EndIf
	slotDeal[i] = 0
	slotPhase[i] = 0
	slotItem[i] = None
	slotItem2[i] = None
	slotRend[i] = None
	slotRend2[i] = None
	slotLeft[i] = 0
	; PETPLAY-AI: слот освободился - снимаем отметку об уведомлении
	If mpnNotifiedPhase && mpnNotifiedPhase.Length > i
		mpnNotifiedPhase[i] = 0
	EndIf
EndFunction

Function EndAllDeals()
	Int i = 0
	While i < MAX_SLOTS
		ClearSlot(i)
		i += 1
	EndWhile
	PunishPending = False
	EndTalk()
	pc_DealBarter.SetValue(0.0)
EndFunction

; ===========================================================================
; Checking (every few seconds while anything is going on)
; ===========================================================================
Bool Function InTown()
	Return IsCityLoc(lib.player.GetCurrentLocation())
EndFunction

Bool Function WearingClothes()
	Armor body = lib.player.GetWornForm(0x00000004) as Armor
	Return body && !body.HasKeyword(lib.zad.zad_Lockable) && !body.HasKeyword(lib.zad.zad_InventoryDevice)
EndFunction

Function Strike(Int i, Bool failing, String warning)
	If !failing
		slotStrikes[i] = 0
		Return
	EndIf
	slotStrikes[i] = slotStrikes[i] + 1
	If slotStrikes[i] == 1 && warning != ""
		Debug.Notification(warning)
	ElseIf slotStrikes[i] == 1 && warning == "" && MPN_AIOn() && slotItem[i]
		; PETPLAY-AI (0.37.0): правило-девайс - своего предупреждения у него нет; в AI-режиме игрока
		; предупреждает ядро (SN_Rules.WarnPlayer): та же строка, что у правил ядра, а «как» -
		; в строку владельцу о нарушении. Какое из двух устройств не надето ("Arm and leg cuffs") -
		; по признаку Petplay (Worn)
		Armor off = slotItem[i]
		If Worn(slotRend[i]) && slotItem2[i]
			off = slotItem2[i]
		EndIf
		String how = "the " + off.GetName() + " is off"
		; PETPLAY-AI (0.37.1): без «Your owner will hear of it» - решение пользователя (прогон 21.12)
		SN_Rules.WarnPlayer(DealName(slotDeal[i]), "Rule '" + DealName(slotDeal[i]) + "': " + how + ".", how)
	ElseIf slotStrikes[i] >= 3
		; PETPLAY-AI (0.20.0): в AI-режиме нарушение - не вердикт. Счётчик
		; дальше не ломает сделку: она остаётся идущей (фаза 1, таймер идёт),
		; а мост читает отметку "нарушается прямо сейчас" (MPN_SlotViolated),
		; сообщает владельцу и тот сам решает, что делать. Правила-задачи MP
		; рвёт сам - не через счётчик (еда, не выпито к сроку) - они не тронуты.
		If MPN_AIOn()
			Return
		EndIf
		slotPhase[i] = 3
		lib.log("[deals] broken: " + DealName(slotDeal[i]))
	EndIf
EndFunction

; PETPLAY-AI (0.20.0): предупреждение сделки словами словаря rules - в AI-режиме
; владелец говорит "rule", "deal" он не знает. Вне AI-режима - текст MP как есть.
String Function MPN_Warning(String vanilla)
	If !MPN_AIOn()
		Return vanilla
	EndIf
	Return "Your rule: " + StringUtil.Substring(vanilla, StringUtil.Find(vanilla, ": ") + 2)
EndFunction

Function CheckSlot(Int i)
	Int id = slotDeal[i]
	Int kind = DealKind(id)
	Actor pl = lib.player
	If Utility.GetCurrentGameTime() >= slotEnd[i]
		If (kind == 6 && slotLeft[i] > 0 && !Gagged()) || (kind == 13 && slotLeft[i] > 0 && !Gagged()) || kind == 10 || kind == 5
			slotPhase[i] = 3
		Else
			slotPhase[i] = 2
		EndIf
			Return
	EndIf
	If kind <= 3
		Bool off = !(Worn(slotRend[i]) && Worn(slotRend2[i]))
		Strike(i, off, "")
	ElseIf kind == 4
		Strike(i, InTown() && WearingClothes(), MPN_Warning("Your deal: no clothes in town. Take them off!"))
	ElseIf kind == 7
		Strike(i, WearingClothes(), MPN_Warning("Your deal: no clothes at all. Take them off!"))
	ElseIf kind == 6 && slotLeft[i] > 0 && Gagged()
		DrinkToStrip(i)
	EndIf
EndFunction

Function Tick()
	Setup()
	If Paused
		Return
	EndIf
	Bool busy = False
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0
			busy = True
			If slotPhase[i] == 1
				CheckSlot(i)
			EndIf
			; PETPLAY-AI (0.42.0): правило, которое Petplay только что рвёт сам
			; (срок настал - CheckSlot выше мог поставить фазу 3 этим же ходом;
			; сорвано раньше), в AI-режиме закрывается тем же тиком - без
			; нарушения и без трёх часов ожидания (MPNFailClose). Фазу спрашивает
			; простой массив: вне AI-режима и у прочих слотов хранилище не звано
			If slotPhase[i] == 3
				MPNFailClose(i)
			EndIf
		EndIf
		i += 1
	EndWhile

	; barter greeting only fires with the spouse nearby
	Float barter = 0.0
	If HasKind(5) && em.spouse && em.isSpouseNearby()
		barter = 1.0
	EndIf
	pc_DealBarter.SetValue(barter)

	Int mode = pc_DealTalkMode.GetValueInt()
	If mode != 0
		busy = True
		TalkWatch(mode)
	ElseIf SpouseFree() && !em.eventRunning
		; finished / broken deals get their talk
		i = 0
		While i < MAX_SLOTS && talkSlot < 0
			If slotDeal[i] > 0 && slotPhase[i] >= 2
				; PETPLAY-AI: в режиме ИИ диалог мода не запускается - мост узнаёт
				; о завершённой/сломанной сделке, и решение принимает нейросеть
				If MPN_AIOn()
					MPNNotifyDealPhase(i)
				Else
					talkSlot = i
					StartTalk(slotPhase[i])
				EndIf
			EndIf
			i += 1
		EndWhile
	EndIf

	; done deals whose talk never happens are closed after three game hours
	i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0 && slotPhase[i] >= 2 && i != talkSlot && Utility.GetCurrentGameTime() > slotEnd[i] + 3.0 / 24.0
			; PETPLAY-AI (0.42.0): в AI-режиме сорванное правило закрывается как
			; проваленное (и уже закрыто было тиком выше, если не стояло в слоте
			; разговора) - нарушения-«долга» больше нет
			If MPNFailClose(i)
				; closed as failed
			ElseIf slotPhase[i] == 3
				Offense("broken deal")
			Else
				; PETPLAY-AI: в AI-режиме без ванильного тоста - нейросеть узнаёт
				; о само-закрытии сделки событием "closed"
				If MPN_AIOn()
					MPNNotifyDealClosed(i)
				Else
					Debug.Notification("Your deal with your spouse is over. Good girl.")
				EndIf
			EndIf
			ClearSlot(i)
		EndIf
		i += 1
	EndWhile

	CheckFollowLeash()
	PunishTick()

	; weight / arousal talks and the hourly deal roll ride on the same heartbeat
	If pc_DealTalkMode.GetValueInt() == 0
		If !CheckMoodTalks()
			MaybeOfferPoll()
		EndIf
	EndIf
	If followChain || (em.eventRunning && LeashFrameworkOn())
		RegisterForSingleUpdate(3.0)      ; catch scene walks quickly
	ElseIf busy || PunishPending
		RegisterForSingleUpdate(5.0)
	Else
		RegisterForSingleUpdate(20.0)
	EndIf
EndFunction

Event OnUpdate()
	Tick()
EndEvent

; ===========================================================================
; From the player alias
; ===========================================================================
Function PlayerDrank(Form item)
	AteSomething(item)
	String nm = item.GetName()
	Int i = 0
	While i < MAX_SLOTS
		Int id = slotDeal[i]
		If id >= 24 && slotPhase[i] == 1 && slotLeft[i] > 0
			Bool match = (item == DrinkItem(id))
			If !match && id == 24
				match = StringUtil.Find(nm, "Skooma") >= 0
			ElseIf !match && id == 25
				match = StringUtil.Find(nm, "Lactacid") >= 0
			ElseIf !match && id == 26
				match = StringUtil.Find(nm, "Mead") >= 0 || StringUtil.Find(nm, "Ale") >= 0 || StringUtil.Find(nm, "Wine") >= 0 || StringUtil.Find(nm, "Brandy") >= 0 || StringUtil.Find(nm, "Sujamma") >= 0 || StringUtil.Find(nm, "Flin") >= 0 || StringUtil.Find(nm, "Shein") >= 0 || StringUtil.Find(nm, "Mazte") >= 0 || StringUtil.Find(nm, "Matze") >= 0
			EndIf
			If match
				slotLeft[i] = slotLeft[i] - 1
				If slotLeft[i] == 0
					Debug.Notification("Your spouse will be pleased - you drank it all.")
				EndIf
				Return
			EndIf
		EndIf
		i += 1
	EndWhile
EndFunction

Function PlayerChangedLocation(Location oldLoc, Location newLoc)
	Keyword innKw = Game.GetFormFromFile(0x0001CB87, "Skyrim.esm") as Keyword     ; LocTypeInn
	If newLoc && newLoc.HasKeyword(innKw) && lib.player.IsInInterior()
		; where (and which way) you came through the inn's door - I Need a Drink builds beside it
		Actor pl = lib.player
		StorageUtil.SetFloatValue(None, "pc_innEntryX", pl.GetPositionX())
		StorageUtil.SetFloatValue(None, "pc_innEntryY", pl.GetPositionY())
		StorageUtil.SetFloatValue(None, "pc_innEntryZ", pl.GetPositionZ())
		StorageUtil.SetFloatValue(None, "pc_innEntryA", pl.GetAngleZ())
		StorageUtil.SetFloatValue(None, "pc_innEntryAt", Utility.GetCurrentRealTime())
	EndIf
	Tick()
	If PetTollFree && pc_MI.Installed() && PetNow() && newLoc && newLoc.HasKeyword(em.locTypeCity) && !(oldLoc && oldLoc.IsSameLocation(newLoc, em.locTypeCity)) && !lib.player.IsInInterior() && em.isSpouseNearby()
		Int th = JarlSlot().HoldOf(newLoc)
		If th >= 0 && th < 5 && JarlSlot().IsPetIn(th)
			Debug.Notification("The gate guard glances at your collar and waves your owner's pet through.")
		EndIf
	EndIf
	If IsKennel(oldLoc)
		; walking out of a kennel isn't arriving in the city
		StorageUtil.SetFloatValue(None, "pc_kennelExitAt", Utility.GetCurrentRealTime())
	EndIf
	If !Paused
		JarlSlot().PlayerChangedLocation(oldLoc, newLoc)    ; Meeting with the Jarl goes first
	EndIf
	MaybeOfferOnLocation(oldLoc, newLoc)
EndFunction

; ===========================================================================
; Humiliate yourself / begging (NPC dialogue fragments)
; ===========================================================================
Function Humiliated(Actor npc)
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] == 30 && slotPhase[i] == 1
			pc_DealHumiliate.SetValue(0.0)
			slotPhase[i] = 2
			Utility.Wait(0.5)
			Form f = RandomPocketItem()
			If f && npc
				lib.player.RemoveItem(f, 1, False, npc)
			ElseIf npc
				Debug.Notification(npc.GetDisplayName() + " finds nothing worth taking and laughs at you.")
			EndIf
			Return
		EndIf
		i += 1
	EndWhile
EndFunction

; Something ordinary from the player's inventory: never equipped or favorited
; items, quest items, gold, keys, books or devices.
Form Function RandomPocketItem()
	Actor pl = lib.player
	Form[] questItems = None
	Int[] ver = PO3_SKSEFunctions.GetPapyrusExtenderVersion()
	Bool po3 = ver && ver.Length > 0
	If po3
		questItems = PO3_SKSEFunctions.GetQuestItems(pl, False, False)
	EndIf
	Int n = pl.GetNumItems()
	Form[] pool = Utility.CreateFormArray(128)
	Int c = 0
	Int i = 0
	While i < n && c < 128
		Form f = pl.GetNthForm(i)
		If f && OkToTake(f, questItems, po3)
			pool[c] = f
			c += 1
		EndIf
		i += 1
	EndWhile
	If c == 0
		Return None
	EndIf
	Return pool[Utility.RandomInt(0, c - 1)]
EndFunction

Bool Function OkToTake(Form f, Form[] questItems, Bool po3)
	Actor pl = lib.player
	If f == Game.GetForm(0x0000000F) || pl.IsEquipped(f) || Game.IsObjectFavorited(f)
		Return False
	EndIf
	If questItems && questItems.Find(f) >= 0
		Return False
	EndIf
	If f.HasKeyword(lib.zad.zad_InventoryDevice) || f.HasKeyword(lib.zad.zad_Lockable) || f.HasKeyword(lib.pp_petItemKW)
		Return False
	EndIf
	If f as Potion || f as Ingredient || f as Ammo || f as SoulGem
		Return True
	EndIf
	; weapons, armor and misc items can be quest items: only with Papyrus Extender's check
	Return po3 && (f as Weapon || f as Armor || f as MiscObject)
EndFunction

Form Function RandomForm(Int[] ids)
	Return Game.GetForm(ids[Utility.RandomInt(0, ids.Length - 1)])
EndFunction

Function Begged(Actor npc, Bool clothes)
	If !npc
		Return
	EndIf
	npc.AddToFaction(pc_BeggedFaction)
	StorageUtil.FormListAdd(self, "pc_begged", npc, False)
	Int[] ids
	If clothes
		ids = new Int[9]
		ids[0] = 0x0008F19A   ; prisoner rags
		ids[1] = 0x0003C9FE   ; prisoner tunic
		ids[2] = 0x00013105   ; beggar robes
		ids[3] = 0x0001BE1A   ; farm clothes
		ids[4] = 0x000209A6
		ids[5] = 0x000261C0
		ids[6] = 0x0003452E
		ids[7] = 0x00080697   ; miner clothes
		ids[8] = 0x0001BC82   ; chef clothes
	Else
		Reward(PetBowl(), 1, 3, False)
		RewardMoment()
		Return
	EndIf
	Form f = RandomForm(ids)
	If f
		Reward(f, 1, 3, False)
		RewardMoment()
	EndIf
EndFunction

Form Function RandomFood()
	Int[] ids = new Int[13]
	If True
		ids[0] = 0x00064B2E   ; apple
		ids[1] = 0x00064B2F
		ids[2] = 0x00065C97   ; bread
		ids[3] = 0x00065C98
		ids[4] = 0x00064B3F   ; cabbage
		ids[5] = 0x00064B40   ; carrot
		ids[6] = 0x00064B41   ; potato
		ids[7] = 0x000669A5   ; leek
		ids[8] = 0x00064B42   ; tomato
		ids[9] = 0x00064B31   ; cheese wedge
		ids[10] = 0x00064B32
		ids[11] = 0x00064B3D  ; sweetroll
		ids[12] = 0x0010D666  ; gourd
	EndIf
	Return RandomForm(ids)
EndFunction

; begging resets every day
Int begDay = -1
Function DailyReset()
	Int today = Math.Floor(Utility.GetCurrentGameTime())
	If today == begDay
		Return
	EndIf
	begDay = today
	Int n = StorageUtil.FormListCount(self, "pc_begged")
	While n > 0
		n -= 1
		Actor a = StorageUtil.FormListGet(self, "pc_begged", n) as Actor
		If a
			a.RemoveFromFaction(pc_BeggedFaction)
		EndIf
	EndWhile
	StorageUtil.FormListClear(self, "pc_begged")
	Faction sf = SolicitFaction()
	n = StorageUtil.FormListCount(self, "pc_solicited")
	While n > 0
		n -= 1
		Actor sa = StorageUtil.FormListGet(self, "pc_solicited", n) as Actor
		If sa && sf
			sa.RemoveFromFaction(sf)
		EndIf
	EndWhile
	StorageUtil.FormListClear(self, "pc_solicited")
EndFunction

; ===========================================================================
; Carry your weight: every SexLab scene with someone new (not the spouse) counts
; ===========================================================================
Event OnAnySexEnd(Int tid, Bool hasPlayer)
	If !hasPlayer
		Return
	EndIf
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0 && DealKind(slotDeal[i]) == 5 && slotPhase[i] == 1
			sslThreadController ctrl = lib.sl.GetController(tid)
			If !ctrl
				Return
			EndIf
			Actor[] who = ctrl.Positions
			Int j = 0
			While j < who.Length
				Actor a = who[j]
				If a && a != lib.player && a != em.spouse && StorageUtil.FormListFind(self, PAID_LIST, a) < 0
					StorageUtil.FormListAdd(self, PAID_LIST, a, False)
					slotLeft[i] = slotLeft[i] - 1
				EndIf
				j += 1
			EndWhile
			If slotLeft[i] <= 0
				slotLeft[i] = 0
				slotPhase[i] = 2
				Debug.Notification("You've sold yourself to enough people. Go back to your spouse.")
			Else
				Debug.Notification("Clients to go: " + slotLeft[i])
			EndIf
			Return
		EndIf
		i += 1
	EndWhile
EndEvent

; ===========================================================================
; Merchant / innkeeper barter (greeting fragment - no longer used)
; ===========================================================================
Actor barterNpc

Function BarterPay(Actor npc)
	If !npc
		Return
	EndIf
	; a passing "hello" bark is not a conversation - only pay when actually talking
	If !UI.IsMenuOpen("Dialogue Menu")
		Return
	EndIf
	npc.AddToFaction(pc_DealPaidFaction)
	StorageUtil.FormListAdd(self, PAID_LIST, npc, False)
	barterNpc = npc
	; wait for the line to finish and the conversation to close
	Int waited = 0
	While UI.IsMenuOpen("Dialogue Menu") && waited < 20
		Utility.WaitMenuMode(0.5)
		waited += 1
	EndWhile
	RegisterForModEvent("HookAnimationEnd_PCDealBarter", "OnBarterSexEnd")
	lib.startPetNPCSex("any", npc, "PCDealBarter")
EndFunction

Event OnBarterSexEnd(Int tid, Bool hasPlayer)
	UnregisterForModEvent("HookAnimationEnd_PCDealBarter")
	Utility.Wait(2.0)
	If barterNpc && !barterNpc.IsDead()
		barterNpc.Activate(lib.player)   ; back to their normal dialogue
	EndIf
	barterNpc = None
EndEvent

; ===========================================================================
; PETPLAY-AI: поверхность для моста MothrasPetplayAI.
; В AI-режиме решения (какая сделка, наказывать ли, какая строгость) принимает
; нейросеть SkyrimNet; эти функции дают ей механику мода без диалоговых деревьев.
; ===========================================================================

; флаг AI-режима (StorageUtil на None; включает мост через MCM)
Bool Function MPN_AIOn()
	Return StorageUtil.GetIntValue(None, "MPN_AI", 0) == 1
EndFunction

; PETPLAY-AI (0.28.1): версия наших файлов для Mothra's Petplay. По ней мост
; (MPN_Bridge.MPReady) отличает "Petplay стоит, а файлов ServitudeNet для него
; нет" (мод ставили без модуля интеграции) от "Petplay не установлен": без
; этой проверки мост звал бы несуществующие MPN_DealCatalog и прочие - по
; ошибке движка на каждом тике. Поднимать при всяком изменении, от которого
; зависит мост.
; PETPLAY-AI (0.28.2): ответ - ЗАПИСЬ, не возвращаемое значение. Мост пишет
; случайное число (StorageUtil "MPN_PatchAsk" на None) и зовёт эту функцию;
; она записывает "MPN_PatchAsk" * 10 + уровень в "MPN_PatchAnswer" (тоже на
; None). Функции нет - записи нет, и число не совпадёт: от того, что движок
; кладёт в результат неудавшегося вызова, ничего не зависит (числовой вариант
; в прогоне без наших файлов ответил "на месте"). Уровень - последняя цифра
; ответа (здесь 2); держать в согласии с MPN_State.PatchLevel.
; PETPLAY-AI (0.32.0): уровень 2 - строки законов и их запись знают копию
; значений тумблера "Laws and registration mechanic" (MPN_LawsCopied, MPN_LawShown).
; PETPLAY-AI (0.33.0): уровень 3 - CompleteDealAI без +bond (bond - число
; ядра ServitudeNet), bond самого Petplay заморожен в AI-режиме (pc_Owner.AddBond).
Function MPN_PatchLevel()
	StorageUtil.SetIntValue(None, "MPN_PatchAnswer", StorageUtil.GetIntValue(None, "MPN_PatchAsk", 0) * 10 + 3)
EndFunction

; PETPLAY-AI (0.10.0): гейт сцен-реплик. В AI-режиме ванильные messagebox'ы
; сцен (реплики владельца, слова двора, сторибиты) не показываются: вместо
; них мост получает ModEvent "MPN_SceneLine" и решает сам (тихое событие в
; ленту + реплика владельца своими словами). MCM-тогглер "MPN_StoryBoxes"
; (= галка "Show the mod's story boxes") возвращает ванильные боксы целиком.
Bool Function MPN_SceneGate()
	Return MPN_AIOn() && StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) == 0
EndFunction

; Отправить мосту реплику/шаг сцены. desc = описание шага БЕЗ готовых фраз
; (принцип миски: "наррация для владельца|текст события в ленту", без "|" =
; только событие, без наррации). voice: 0 = реплика владельца (мост шлёт
; DirectNarration владельцу - он произносит свою версию вслух), 1 = чужая
; реплика (только событие в ленту), 2 = говорит сам speaker (запас на
; будущее: включается правкой класса в таблице - протокол не меняется).
; speaker = актер-говорящий (None = владелец). ModEvent несёт S+F+Form,
; обработчик моста строго 3-параметровый (урок строгого диспетчера 0.8.5).
Function MPNNotifySceneLine(String desc, Int voice, Form speaker)
	Int h = ModEvent.Create("MPN_SceneLine")
	If h
		ModEvent.PushString(h, desc)
		ModEvent.PushFloat(h, voice as Float)
		ModEvent.PushForm(h, speaker)
		ModEvent.Send(h)
	EndIf
EndFunction

; PETPLAY-AI (0.10.0): описание шага TextTalk (моды 8-18) для события.
; "наррация владельцу|факт в ленту" - без готовых фраз, только суть шага.
; Ванильный TalkText - голос владельца с готовыми репликами, сюда не идёт.
String Function MPN_TalkDesc(Int mode)
	Actor sp = em.spouse
	String o = "your owner"
	String p = "their owner's pet"
	If sp
		o = sp.GetDisplayName()
	EndIf
	Actor pl = lib.player
	If pl
		p = pl.GetDisplayName()
	EndIf
	If mode == 8
		Return "You tell your pet you have errands and they would only be in the way - they are going into the city kennel with the other animals, and you leash them for the walk there|" + o + " tells " + p + " they are going into the city kennel with the other animals while " + o + " runs errands, and leashes them for the walk"
	ElseIf mode == 9
		Return "You hand your pet over into the kennel, tell them to be good, and leave them locked in with the beasts|" + o + " hands " + p + " over into the city kennel and leaves them locked in with the animals"
	ElseIf mode == 10
		Return "You come back for your pet, proud of them, and lead them out on the leash|" + o + " comes back for " + p + ", proud of them, and leads them out on the leash"
	ElseIf mode == 11
		Return "You tell your pet you need a word with the Jarl and to stand a good, silent pet at heel, and leash them for the walk to the court|" + o + " tells " + p + " to wait silent at heel while they speak with the Jarl, and leashes them for the walk to the court"
	ElseIf mode == 12
		Return "You have shopping to do in town, so your pet will stay out of the way - you lead them on the leash to the busiest street in town|" + o + " has shopping to do in town and leads " + p + " on the leash to the busiest street, to stay out of the way"
	ElseIf mode == 13
		Return "You lock your pet into the street contraption on display before the whole town, tell them to give the town a good look, and leave them there|" + o + " locks " + p + " into a street contraption on display before the whole town and leaves"
	ElseIf mode == 14
		Return "You come back with your shopping, unlock your pet and praise the show they gave the town, and lead them away on the leash|" + o + " returns with the shopping, unlocks " + p + ", praises the show they gave the town, and leads them away on the leash"
	ElseIf mode == 15
		Return "You stop at the inn for a drink and steer your pet to the spot by the entrance, where every patron walking in sees them first|" + o + " stops at the inn for a drink and steers " + p + " to the spot by the entrance, in full view of every patron"
	ElseIf mode == 16
		Return "You come back from the bar, flushed, and let your pet out|" + o + " comes back from the bar, flushed, and lets " + p + " out"
	ElseIf mode == 17
		Return "You are short on coin for the tab - you offer your pet to the innkeeper to settle it|" + o + " is short on coin for the tab and offers " + p + " to the innkeeper to settle it"
	ElseIf mode == 18
		Return "The tab is settled - you ruffle your pet's hair and lead them out|The tab is settled; " + o + " ruffles " + p + "'s hair and leads them out of the inn"
	EndIf
	; фолбэк: ванильный текст в одну строку (моды из будущих версий мода)
	Return em.MPN_OneLine(TalkText(mode))
EndFunction

; Уведомить мост: сделка в слоте i завершилась (фаза 2) или сломана (фаза 3).
; Отправляется один раз на смену фазы слота, чтобы не спамить каждый тик.
; PETPLAY-AI (0.20.0): фаза 3 в AI-режиме теперь наступает только там, где
; её ставит сам MP помимо счётчика (еда при сделке о еде, не выпито к сроку) -
; непрерывные сделки счётчик больше не ломает (см. Strike).
Function MPNNotifyDealPhase(Int i)
	If i < 0 || i >= MAX_SLOTS || slotDeal[i] <= 0
		Return
	EndIf
	If !mpnNotifiedPhase || mpnNotifiedPhase.Length < MAX_SLOTS
		mpnNotifiedPhase = Utility.CreateIntArray(MAX_SLOTS)
	EndIf
	If mpnNotifiedPhase[i] == slotPhase[i]
		Return
	EndIf
	mpnNotifiedPhase[i] = slotPhase[i]
	String ph = "done"
	If slotPhase[i] == 3
		ph = "broken"
	EndIf
	; одна строка "фаза|сделка" + слот числом (ModEvent надёжно несёт S+F)
	; PETPLAY-AI (0.40.2): имя - какое видит владелец (MPN_RuleName)
	Int h = ModEvent.Create("MPN_DealPhase")
	If h
		ModEvent.PushString(h, ph + "|" + MPN_RuleName(slotDeal[i]))
		ModEvent.PushFloat(h, i as Float)
		ModEvent.Send(h)
	EndIf
EndFunction

; PETPLAY-AI (0.42.0): правило, которое Petplay рвёт САМ (фаза 3: правило-
; задача не выполнено в срок; правило о еде - с первого куска), в AI-режиме
; закрывается тем же мигом. До 0.42.0 оно стояло «сорвано» ещё три игровых
; часа после своего конца и только потом поднимало висящее нарушение
; («has offended you») - та механика убрана из ServitudeNet целиком (слово
; пользователя 25.12.2026: висящего нарушения не должно быть у нас вообще).
; Здесь: одно уведомление мосту (фаза broken - владелец слышит «failed»),
; одна строка игроку, слот свободен - правило больше не держит места в
; лимите и не закрывает повторную постановку. Вне AI-режима, не фаза 3,
; либо слот занят разговором самого мода - False, ничего не меняется.
; why - добавка к строке игроку с причиной едой (ею зовёт AteSomething:
; ": you ate <предмет>"); пусто - срок настал. Новых членов скрипта нет
Bool Function MPNFailClose(Int i, String why = "")
	If !MPN_AIOn() || i < 0 || i >= MAX_SLOTS || slotDeal[i] <= 0 || slotPhase[i] != 3 || i == talkSlot
		Return False
	EndIf
	MPNNotifyDealPhase(i)
	Debug.Notification("[ServitudeNet] The rule '" + MPN_RuleName(slotDeal[i]) + "' is failed" + why + " - the rule is closed.")
	lib.log("[deals] failed, closed at once: " + DealName(slotDeal[i]) + why)
	ClearSlot(i)
	Return True
EndFunction

; Питомец попросил через обычное диалоговое меню мода ("хочу провести время с
; тобой" / "дай мне задачу") - в AI-режиме просьбу решает нейросеть.
Function MPNNotifyPlayerAsk(String kind)
	Int h = ModEvent.Create("MPN_PlayerAsk")
	If h
		ModEvent.PushString(h, kind)
		ModEvent.PushFloat(h, 0.0)
		ModEvent.Send(h)
	EndIf
EndFunction

; PETPLAY-AI: занят ли "слот" сделки - питомец уже носит DD-устройство того
; же типа (тогда новое DD не наденет, и сделка не состоится). Вызывается до
; решения нейросети (фильтр меню) и до ApplyDeal (мгновенный честный отказ).
; Возвращает "" или причину отказа.
String Function MPN_DealBlocked(Int id)
	Int kind = DealKind(id)
	If kind != 1 && kind != 2 && kind != 3
		Return ""
	EndIf
	Actor pl = lib.player
	Form[] kws = MPN_DealKeywords(id)
	Int i = 0
	While i < kws.Length
		Keyword kw = kws[i] as Keyword
		If kw && pl.WornHasKeyword(kw)
			Return "your pet already wears something of that kind"
		EndIf
		i += 1
	EndWhile
	If kind == 2 && pl.WornHasKeyword(lib.zad.zad_DeviousHeavyBondage)
		Return "your pet is already in heavy bondage"
	EndIf
	Return ""
EndFunction

; Ключевое слово DD-устройства для каждой сделки-устройства (имена свойств
; сверены с исходником Devious Devices NG: zadLibs.psc, Keyword Property
; zad_Devious*). None в непокрытых слотах - проверка пропускается.
Form[] Function MPN_DealKeywords(Int id)
	Form[] k = Utility.CreateFormArray(2)
	If id == 1
		k[0] = lib.zad.zad_DeviousGag
	ElseIf id == 2
		k[0] = lib.zad.zad_DeviousArmCuffs
		k[1] = lib.zad.zad_DeviousLegCuffs
	ElseIf id == 3
		k[0] = lib.zad.zad_DeviousPiercingsNipple
	ElseIf id == 4
		k[0] = lib.zad.zad_DeviousPiercingsVaginal
	ElseIf id == 5
		k[0] = lib.zad.zad_DeviousBlindfold
	ElseIf id == 6
		k[0] = lib.zad.zad_DeviousBoots
	ElseIf id == 7
		k[0] = lib.zad.zad_DeviousGloves
	ElseIf id == 8
		k[0] = lib.zad.zad_DeviousBondageMittens
	ElseIf id == 9
		k[0] = lib.zad.zad_DeviousHarness
	ElseIf id == 10
		k[0] = lib.zad.zad_DeviousCorset
	ElseIf id == 11
		k[0] = lib.zad.zad_DeviousHood
	ElseIf id == 12
		k[0] = lib.zad.zad_DeviousClamps
	ElseIf id == 13
		k[0] = lib.zad.zad_DeviousPlugAnal
	ElseIf id == 14
		k[0] = lib.zad.zad_DeviousHobbleSkirt
	ElseIf id == 15
		k[0] = lib.zad.zad_DeviousAnkleShackles
	ElseIf id == 16
		k[0] = lib.zad.zad_DeviousArmbinder
	ElseIf id == 17
		k[0] = lib.zad.zad_DeviousArmbinderElbow
	ElseIf id == 18
		k[0] = lib.zad.zad_DeviousYoke
	ElseIf id == 19
		k[0] = lib.zad.zad_DeviousPetSuit
	ElseIf id == 20
		k[0] = lib.zad.zad_DeviousStraitJacket
	EndIf
	Return k
EndFunction

; Найти id сделки по имени из меню (точное имя, начало имени или вхождение).
; 0 = не найдено.
; PETPLAY-AI (0.40.0): сначала - точное имя, какое видит владелец (для трюка
; "Sex" оно короче имени плагина; прежнее имя владелец мог помнить)
; PETPLAY-AI (0.40.2): так же - для правил "Sell yourself" и "Humiliate yourself"
Int Function DealIdByName(String nm)
	If nm == ""
		Return 0
	EndIf
	Int id = 1
	While id <= NUM_DEALS
		If MPN_RuleName(id) == nm
			Return id
		EndIf
		String n = DealName(id)
		If n == nm
			Return id
		ElseIf StringUtil.Find(n, nm) == 0
			Return id
		ElseIf StringUtil.Find(nm, n) >= 0
			Return id
		EndIf
		id += 1
	EndWhile
	Return 0
EndFunction

; Найти слот с активной сделкой по имени (фаза 1 = идёт, 2/3 = ждёт решения).
; -1 = не найдено.
Int Function SlotByDealName(String nm)
	Int id = DealIdByName(nm)
	If id == 0
		Return -1
	EndIf
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] == id
			Return i
		EndIf
		i += 1
	EndWhile
	Return -1
EndFunction

; ИИ предлагает сделку: проверки + применение без диалога (устройство/таймер
; ставит ApplyDeal). "" = получилось, иначе - причина отказа (для отчёта ИИ).
String Function ApplyDealAI(Int id)
	Setup()
	If id <= 0 || id > NUM_DEALS
		Return "no rule with that name"
	EndIf
	; PETPLAY-AI (0.14.0): причина блока - та же функция, что строит каталог
	; (MPN_DealBlockReason: вес MCM, место тяжёлого бондажа, DealUsable, слот
	; устройства); тексты прежние, дословно. 0.42.0: окно повторов - причина
	; ядра (MPN_Blocks.CoreBlock), маршрутизатор моста проверяет её до сюда
	String why = MPN_DealBlockReason(id)
	If why != ""
		Return MPN_Blocks.BlockText(why)
	EndIf
	If !PetNow()
		Return "not a pet right now"
	EndIf
	; PETPLAY-AI (0.24.2): предохранитель читает лимит ЯДРА (MPN_MaxRules) -
	; значение MP с нашим лимитом не связано, в AI-режиме оно стоит на 10
	If ActiveCount() >= MPN_Blocks.MaxRules() && !DealInstant(id)
		Return "rule limit reached (" + ActiveCount() + "/" + MPN_Blocks.MaxRules() + ")"
	EndIf
	ApplyDeal(id)
	; PETPLAY-AI: ApplyDeal мог тихо свернуть сделку - DD отказался
	; экипировать устройство (слот занят); в AI-режиме замена автоматически
	; не выбирается. Возвращаем владельцу честную причину - он сам решает,
	; чем заменить (сделки-сцены 8/9 слота не занимают, для них не проверяем)
	Int kindDone = DealKind(id)
	If kindDone != 8 && kindDone != 9 && !HasDeal(id)
		Return "the device would not go on your pet - something already occupies that place. Pick another rule (or none)"
	EndIf
	lib.log("[deals] (ai) applied " + DealName(id))
	Return ""
EndFunction

; ИИ признаёт сделку выполненной: снять устройство, награда (зеркало TalkDone).
; PETPLAY-AI (0.33.0): без +bond - решение пользователя: bond для ИИ - число
; ядра ServitudeNet, завершение правила на него не влияет; bond самого Petplay
; в AI-режиме заморожен (pc_Owner.AddBond).
String Function CompleteDealAI(Int slot)
	If slot < 0 || slot >= MAX_SLOTS || slotDeal[slot] <= 0
		Return "no rule in that slot"
	EndIf
	ClearSlot(slot)
	GiveReward()
	RewardMoment()
	If PetNow()
		Reward(PetBowl(), 1, 0, False)
	EndIf
	lib.log("[deals] (ai) completed slot " + slot)
	Return ""
EndFunction

; PETPLAY-AI: закончить идущую сделку по решению самого владельца (фаза 1):
; устройства снимаются, нарушение НЕ записывается, Debt не растёт -
; отмена из милости / смена планов, не вердикт. Истёкшее (фаза 2) ждёт слова
; (CompleteRule), сломанная самим MP (фаза 3) - уже вердикт или авто-закрытие.
String Function EndDealAI(Int slot)
	If slot < 0 || slot >= MAX_SLOTS || slotDeal[slot] <= 0
		Return "no rule in that slot"
	EndIf
	If slotPhase[slot] == 2
		Return "it is already over - it waits for your word (ServitudeNetCompleteRule), not an end"
	ElseIf slotPhase[slot] == 3
		Return "it is already broken - the pet failed it"
	EndIf
	String nm = DealName(slotDeal[slot])
	ClearSlot(slot)
	lib.log("[deals] (ai) ended slot " + slot + " (" + nm + ") by the owner's decision")
	Return ""
EndFunction

; Текст активных сделок для снапшота моста: "Gag - 3 h left; ...".
String Function MPN_DealsText()
	String t = ""
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0
			String one = MPN_RuleName(slotDeal[i])
			If slotPhase[i] == 2
				one = one + " - no longer in effect, awaiting your word"
			ElseIf slotPhase[i] == 3
				one = one + " - broken, awaiting your word"
			Else
				one = one + " - " + SlotText(i)
			EndIf
			If t != ""
				t = t + "; "
			EndIf
			t = t + one
		EndIf
		i += 1
	EndWhile
	Return t
EndFunction

; PETPLAY-AI: активные сделки по одной в строке (для MCM - одна строка на
; опцию; в одну строку не влезают). Формат строки тот же, что в MPN_DealsText.
String[] Function MPN_DealLines()
	String[] lines = Utility.CreateStringArray(MAX_SLOTS)
	Int n = 0
	Int i = 0
	While i < MAX_SLOTS
		If slotDeal[i] > 0
			String one = MPN_RuleName(slotDeal[i])
			If slotPhase[i] == 2
				one = one + " - no longer in effect, awaiting your word"
			ElseIf slotPhase[i] == 3
				one = one + " - broken, awaiting your word"
			Else
				one = one + " - " + SlotText(i)
			EndIf
			lines[n] = one
			n += 1
		EndIf
		i += 1
	EndWhile
	If n == 0
		Return Utility.CreateStringArray(0)
	EndIf
	If n < MAX_SLOTS
		lines = Utility.ResizeStringArray(lines, n)
	EndIf
	Return lines
EndFunction

; PETPLAY-AI: сделка ждала слова владельца три игровых часа и закрылась сама
; (устройства сняты, награды нет). В AI-режиме ванильного тоста нет - мост
; сообщает нейросети событием "closed".
Function MPNNotifyDealClosed(Int i)
	If i < 0 || i >= MAX_SLOTS || slotDeal[i] <= 0
		Return
	EndIf
	Int h = ModEvent.Create("MPN_DealPhase")
	If h
		ModEvent.PushString(h, "closed|" + MPN_RuleName(slotDeal[i]))
		ModEvent.PushFloat(h, i as Float)
		ModEvent.Send(h)
	EndIf
EndFunction

; PETPLAY-AI (0.42.0): барьер повторов (MPN_DealBarred - "deal|имя" / "trick|имя"
; в списке MPN_Barred) из патча убран: окно повторов - ОДНА проверка ядра
; (MPN_Blocks.CoreBlock, код repeat) для ивента любого источника и вида.

; PETPLAY-AI: причина "сделку предложить нельзя" ГОЛОСОМ ВЛАДЕЛЬЦА для био.
; Ванильный WhyNoDeal написан для игрока ("your spouse is busy", "spouse not
; nearby") - в био владельца это читалось как "твой супруг занят". Здесь
; перевод известных формулировок; нейтральные проходят как есть.
String Function MPN_WhyNoDealText()
	String why = WhyNoDeal(False)
	If why == "your spouse is busy (Time in the Kennel / Meeting with the Jarl)"
		Return "you are busy (Time in the Kennel / a court visit)"
	ElseIf why == "spouse not nearby"
		Return "you are not with your pet right now"
	ElseIf why == "no spouse yet (marriage quest has none)" || why == "no spouse yet"
		Return "you have no pet right now"
	ElseIf why == "event manager lost the spouse - use Restart the event system"
		Return "the link to your pet is broken - use Restart the event system in the Petplay MCM"
	ElseIf why == "no deal usable (all off, or already wearing them)"
		Return "no rule usable (all off, or your pet already wears them)"
	; PETPLAY-AI (0.17.0): сделки для владельца - rules (решение
	; пользователя), а ванильные причины WhyNoDeal говорят "deal" - их
	; переводим тем же словом, каким владелец видит свои списки
	ElseIf why == "a deal talk is already going"
		Return "you are already talking something over with your pet"
	ElseIf StringUtil.Find(why, "deal limit reached") == 0
		Return "rule limit reached (" + ActiveCount() + "/" + MPN_Blocks.MaxRules() + ")"
	EndIf
	Return why
EndFunction

; PETPLAY-AI: однострочный оффер сделки ГОЛОСОМ ВЛАДЕЛЬЦА для меню в био.
; Ванильный OfferText - реплика ПИТОМЦУ ("You'll wear a gag...") и в био
; владельца читался как приказ ему самому. Здесь - от лица владельца, в
; одну строку; смысл сверен с ванильными офферами. Ванильная реплика при
; оффере остаётся сцене сделки (её произносит владелец своим словом).
; id 27 (Strip naked, fallback) в меню не попадает - не описываем.
; PETPLAY-AI (0.40.1): каждая строка начинается с заглавной буквы, число -
; цифрой (слово пользователя 25.12.2026) - в том числе у правил-устройств,
; которые с 0.34.2 ведёт ядро (строки остаются на случай, если правило
; снова покажется из плагина).
String Function MPN_DealOneLiner(Int id)
	If id == 1
		Return "Silence your pet with a gag for 12 hours"
	ElseIf id == 2
		Return "Cuff your pet's wrists and ankles for 12 hours"
	ElseIf id == 3
		Return "Put pretty piercings on your pet's chest for 12 hours"
	ElseIf id == 4
		Return "Put a piercing somewhere only you will see, for 12 hours"
	ElseIf id == 5
		Return "Blindfold your pet for 12 hours"
	ElseIf id == 6
		Return "Have your pet totter in bondage boots for 12 hours"
	ElseIf id == 7
		Return "Dress your pet's hands in bondage gloves for 12 hours"
	ElseIf id == 8
		Return "Take your pet's fingers away - mittens for 12 hours"
	ElseIf id == 9
		Return "Strap your pet up in a harness for 12 hours"
	ElseIf id == 10
		Return "Lace your pet into a corset for 12 hours"
	ElseIf id == 11
		Return "Hood your pet for 12 hours"
	ElseIf id == 12
		Return "Clamp your pet's nipples for 12 hours"
	ElseIf id == 13
		Return "Plug your pet - the plug stays in for 12 hours"
	ElseIf id == 14
		Return "Hobble your pet with a skirt - little steps for 12 hours"
	ElseIf id == 15
		Return "Shackle your pet's ankles so they can't run off, for 12 hours"
	ElseIf id == 16
		Return "Bind your pet's arms behind them in an armbinder for 12 hours"
	ElseIf id == 17
		Return "Bind your pet's arms elbows-together for 12 hours"
	ElseIf id == 18
		Return "Make your pet carry a yoke for 12 hours"
	ElseIf id == 19
		Return "Dress your pet in a full pet suit for 12 hours"
	ElseIf id == 20
		Return "Keep your pet out of mischief in a straitjacket for 12 hours"
	ElseIf id == 21
		Return "Have your pet crawl on all fours in every town, plug in, for 12 hours"
	ElseIf id == 22
		Return "Keep your pet naked in town for 12 hours - show everyone what's yours"
	ElseIf id == 23
		; PETPLAY-AI (0.40.0): по коду - N партнёров из настройки Petplay ("Carry
		; your weight: clients", 1-10, по умолчанию 3): считается каждая сцена
		; SexLab с новым партнёром; денег никто не платит. Прежде было "1 new client"
		String partners = " new partners within 12 hours"
		If SellTarget == 1
			partners = " new partner within 12 hours"
		EndIf
		Return "Have your pet have sex with " + SellTarget + partners
	ElseIf id == 24
		Return "Hand your pet 2 bottles of skooma to finish within 12 hours"
	ElseIf id == 25
		Return "Have your pet drink both bottles of lactacid within 12 hours"
	ElseIf id == 26
		Return "Loosen your pet up - 3 drinks to finish within 12 hours"
	ElseIf id == 28
		Return "Take your pet right here and now"
	ElseIf id == 29
		Return "Watch your pet play with themselves for you"
	ElseIf id == 30
		Return "Have your pet beg the next stranger to raid their pockets"
	ElseIf id == 31
		; PETPLAY-AI (0.40.0): по коду петбоул (pet food) пост разрешён - ломает
		; правило любая другая еда
		; PETPLAY-AI (0.40.1): из списков владельца правило выведено
		; (MPN_DealCovered) - слово пользователя 25.12.2026: раз петбоул
		; разрешён, такого события не нужно. Строка остаётся для rules-записи
		; старого сейва, где оно ещё идёт
		Return "Put your pet on a fast - nothing but pet food for 24 hours"
	ElseIf id == 32
		; PETPLAY-AI (0.40.0): по коду правило даёт один петбоул, и двенадцать
		; часов питомец не ест ничего, кроме петбула ("из руки" в коде нет);
		; прежний текст "feed your pet only from your hand" лгал
		Return "Let your pet eat nothing but pet food for 12 hours"
	ElseIf id == 33
		; PETPLAY-AI (0.40.0): формулировка пользователя: правило даёт три
		; петбула, они должны быть съедены; правило идёт свои 12 часов и раньше
		; не кончается. "On all fours" код не требует - при еде играется
		; трёхсекундное вставание на колени (решение пользователя - оставить)
		Return "Make your pet eat 3 bowls of pet food on all fours in the next 12 hours"
	EndIf
	Return ""
EndFunction

; PETPLAY-AI (0.40.0): имя трюка, какое видит владелец. "Sex with your spouse"
; -> "Sex" (слово пользователя 24.12.2026: питомец - не супруг). Списки,
; отказы, история, "выключен" и кулдаун идут по этому имени; сам плагин зовёт
; сделку по её id и своему имени (DealName не тронут - его читает сам Petplay).
; Прочие имена - как в плагине.
String Function MPN_TrickName(Int id)
	String n = DealName(id)
	If n == "Sex with your spouse"
		Return "Sex"
	EndIf
	Return n
EndFunction

; Пары "старое|новое" для переноса настроек старого сейва (разбирает мост, один раз).
String[] Function MPN_TrickRenames()
	String[] r = Utility.CreateStringArray(1)
	r[0] = "Sex with your spouse|Sex"
	Return r
EndFunction

; PETPLAY-AI (0.40.2): имя правила Petplay, какое видит владелец. Два правила
; показываются коротко (слово пользователя 25.12.2026): "Carry your weight
; (sell yourself)" -> "Sell yourself", "Humiliate yourself (towns)" ->
; "Humiliate yourself". Списки, отказы, история, "выключен" и кулдаун идут по
; этому имени; сам плагин знает сделку по её id и своему имени (DealName не
; тронут - его читает сам Petplay в своих сообщениях игроку и в логе).
; Мгновенная сделка (трюк) - имя трюка (MPN_TrickName). Прочие - как в плагине.
String Function MPN_RuleName(Int id)
	If DealInstant(id)
		Return MPN_TrickName(id)
	EndIf
	String n = DealName(id)
	If n == "Carry your weight (sell yourself)"
		Return "Sell yourself"
	ElseIf n == "Humiliate yourself (towns)"
		Return "Humiliate yourself"
	EndIf
	Return n
EndFunction

; Пары "старое|новое" правил для переноса настроек старого сейва (разбирает
; мост, один раз - флаг "MPN_KeysMigrated|renames2").
String[] Function MPN_RuleRenames()
	String[] r = Utility.CreateStringArray(2)
	r[0] = "Carry your weight (sell yourself)|Sell yourself"
	r[1] = "Humiliate yourself (towns)|Humiliate yourself"
	Return r
EndFunction

; PETPLAY-AI (0.40.0): чем для владельца кончается постановка правила Petplay -
; срок по коду (DEAL_HOURS = 12; "No food", kind 11 - 24 часа). Устройств ни
; у одного правила наших списков нет: все правила-устройства ведёт ядро
; (SN_Rules.Replaces), "Nipple clamps" скрыта (MissingRequirement) - слова
; "locked" и "devices" здесь быть не должно (слово пользователя 24.12.2026)
; PETPLAY-AI (0.40.1): срок - числом (слово пользователя 25.12.2026)
String Function MPN_RuleSetLine(Int id)
	If DealKind(id) == 11
		Return "set on the pet for 24 hours"
	EndIf
	Return "set on the pet for 12 hours"
EndFunction

; PETPLAY-AI: фолбэк для сделок без однострочника (новая сделка в новой
; версии мода): ванильный оффер в одну строку.
String Function MPN_OneLineDeal(String t)
	Int i = StringUtil.Find(t, "\n")
	While i >= 0
		t = StringUtil.Substring(t, 0, i) + " " + StringUtil.Substring(t, i + 1)
		i = StringUtil.Find(t, "\n")
	EndWhile
	Return t
EndFunction

; PETPLAY-AI (0.14.0): ЕДИНАЯ правда о сделке - "" = доступна прямо сейчас,
; иначе "code|текст отказа". Эту же функцию зовут каталог (MPN_DealCatalog)
; и действие (ApplyDealAI) - дублей "пул + гейт" нет. Тексты - прежние
; отказы, дословно; коды причин читает ядро (MPN_Blocks) для диагностики.
; Порядок проверок - прежний: вес MCM, место тяжёлого бондажа, DealUsable,
; слот устройства. PETPLAY-AI (0.42.0): окно повторов отсюда ушло - его
; проверяет ядро (MPN_Blocks.CoreBlock, код repeat) до всякого источника
String Function MPN_DealBlockReason(Int id)
	; выключена в MCM Petplay (вес 0) - для игрока это "switched off by you"
	; PETPLAY-AI (0.40.0): имя в отказе - какое видит владелец (MPN_TrickName)
	; PETPLAY-AI (0.40.2): для правила и трюка - MPN_RuleName (трюк она зовёт MPN_TrickName)
	If DealWeight[id] <= 0
		Return "off|'" + MPN_RuleName(id) + "' cannot be used right now"
	ElseIf DealKind(id) == 2 && !InCityOrHome()
		Return "place|heavy bondage only in a city, town or home"
	ElseIf !DealUsable(id)
		Return "busy|'" + MPN_RuleName(id) + "' cannot be used right now"
	EndIf
	; PETPLAY-AI: слот устройства занят - отказ ДО применения, чтобы ничего
	; не попадало в инвентарь и событие не врало
	String blocked = MPN_DealBlocked(id)
	If blocked != ""
		Return "busy|" + blocked
	EndIf
	Return ""
EndFunction

; PETPLAY-AI (0.14.0): теги сделки для правил ядра: heavy - сильно
; ограничивающие устройства (kind 2: armbinder, elbow, yoke, pet suit,
; straitjacket) - их правило данжа не пускает в подземелья.
; PETPLAY-AI (0.19.0): instant - мгновенные сделки (kind 8 и 9 - сцены без
; слота): под лимит правил ядра (MPN_MaxRules) не попадают, как не попадали
; под MaxActive.
String Function MPN_DealTags(Int id)
	If DealKind(id) == 2
		Return "heavy"
	ElseIf DealInstant(id)
		Return "instant"
	EndIf
	Return ""
EndFunction

; PETPLAY-AI (0.14.0): КАТАЛОГ сделок массивом строк - по КАЖДОЙ сделке,
; включая блокнутую (прежде - пул только из доступных, MPN_DealMenuLines;
; тяжёлые сделки прятали в данжах и wilderness по MPN_LocClass - теперь это
; правило ядра по тегу). Строка каталога (MPN_Blocks.Row): "имя|теги|code|
; текст"; для доступной текст - "Name - offer text" голосом владельца.
; id 27 (Strip naked, fallback) в каталог не попадает. Статусы и выборку
; "x из y" строит мост.
; PETPLAY-AI (0.15.0): описание считается у каждой сделки, и у блокнутой -
; оно уходит 5-м полем строки каталога (MPN_Blocks.Row) в панель Magelight.
; PETPLAY-AI (0.21.0): мгновенные сделки (Sex with your spouse, Solo show) в
; каталог правил не входят - для владельца они не правила, а разовые действия
; (вид trick, отдельный каталог MPN_TrickCatalog).
; PETPLAY-AI (0.23.2): ЕДИНОЕ ПРАВИЛО - в наш каталог не попадает то, что не
; предлагает сам MP: сделка, для которой его MissingRequirement непуста
; (его MCM показывает такую серым нулём или не показывает вовсе: Crawl in town
; удалена автором, Lactacid без Milk Mod Economy, Nipple clamps - у MP нет
; списка DD для зажимов). Та же функция стоит в DealUsable - такое правило и нам
; выдать нельзя. Прежние исключения по одной сделке (0.22.3, 0.23.1) отсюда
; ушли; новые случаи MP закроет сам (решение пользователя 2026-12-17).
; PETPLAY-AI (0.40.1): сделка ВНЕ нашего покрытия - её нет в каталоге, а
; вызов по имени получает отказ маршрута ("You know no rule called ...";
; мост ищет имя в массиве вида, а строки такой там больше нет).
; No food (31): по коду плагина во время этого правила есть из петбула
; (pet food) РАЗРЕШЕНО - AteSomething разбирает петбоул до проверки правил
; еды; правило ломает любая другая еда. Условие пользователя 25.12.2026:
; "если там правда позволяется есть pet bowl, то вообще удалить этот
; ивент". Единственное правило про еду остаётся - Only from my hand (32).
; Код самого Petplay не тронут; правило, уже стоящее на питомце в старом
; сейве, доживёт свой срок.
Bool Function MPN_DealCovered(Int id)
	If id == 31
		Return False
	EndIf
	Return True
EndFunction

; PETPLAY-AI (0.41.1): мод, которого сделке нужен, а в этой сборке его нет -
; Lactacid без Milk Mod Economy. "" = всего хватает. Такую сделку каталог
; больше не прячет (MPN_DealOffered): она стоит серым, "Requires …" -
; требование объявлено ядру (MPN_Blocks.Requires в MPN_DealCatalog), отказывает
; ядро. Скрытое НЕ из-за мода (сделка 21, убранная автором; устройство без
; списка в DD) так и остаётся скрытым - это решает MissingRequirement, он же
; по-прежнему стоит в DealUsable: собственный путь Mothra's Petplay не тронут
String Function MPN_DealMissing(Int id)
	If id == 25 && !MmeInstalled()
		Return "Milk Mod Economy"
	EndIf
	Return ""
EndFunction

Bool Function MPN_DealOffered(Int id)
	; PETPLAY-AI (0.41.1): сделка, которой не хватает мода, предлагается тоже
	Return MPN_DealCovered(id) && (MissingRequirement(id) == "" || MPN_DealMissing(id) != "")
EndFunction

; PETPLAY-AI (0.36.0): правило-устройство, которое ядро теперь ведёт само
; (SN_Rules.Replaces - и под прежними именами MP), здесь не считается вовсе:
; до 0.36.0 каталог собирал строку каждой такой сделки (текст предложения,
; причина блока со всеми проверками DealUsable), а мост выбрасывал её после
; (WithoutCoreRules) - девятнадцать сделок из тридцати трёх. Мост фильтрует
; по-прежнему - эта проверка только экономит работу
Bool Function MPN_DealOurs(Int id)
	; PETPLAY-AI (0.40.2): здесь осталось ИМЯ ПЛАГИНА - SN_Rules.Replaces сверяет
	; имена правил-устройств, как их зовёт Petplay; переименованные правила (23,
	; 30) устройствами не являются
	Return SN_Rules.Replaces(DealName(id))
EndFunction

String[] Function MPN_DealCatalog()
	Setup()
	String[] rows = Utility.CreateStringArray(0)
	Int id = 1
	While id <= NUM_DEALS
		If id != STRIP_DEAL && !DealInstant(id) && !MPN_DealOurs(id) && MPN_DealOffered(id)
			String one = MPN_DealOneLiner(id)
			If one == ""
				one = MPN_OneLineDeal(OfferText(id))
			EndIf
			; PETPLAY-AI (0.40.2): имя строки - какое видит владелец (MPN_RuleName)
			String nm = MPN_RuleName(id)
			String line = nm + " - " + one
			rows = Utility.ResizeStringArray(rows, rows.Length + 1)
			rows[rows.Length - 1] = MPN_Blocks.Row(nm, MPN_DealTags(id), MPN_DealBlockReason(id), line)
			; PETPLAY-AI (0.41.1): требование сделки модом - объявляется ядру (пустое имя стирает ключ)
			MPN_Blocks.Requires("rule", nm, MPN_DealMissing(id))
		EndIf
		id += 1
	EndWhile
	Return rows
EndFunction

; PETPLAY-AI (0.21.0): КАТАЛОГ трюков - мгновенные сделки MP (DealInstant:
; Sex with your spouse, Solo show). Для владельца это не правила, а разовые
; действия вида trick: происходят сразу и слота не занимают. Формат строк и
; причина блока - те же, что у правил (MPN_DealBlockReason: вес MCM, DealUsable);
; тегов нет. Стартует трюк тот же ApplyDealAI.
; PETPLAY-AI (0.40.0): имя строки - какое видит владелец (MPN_TrickName:
; "Sex with your spouse" в списках - "Sex")
String[] Function MPN_TrickCatalog()
	Setup()
	String[] rows = Utility.CreateStringArray(0)
	Int id = 1
	While id <= NUM_DEALS
		If DealInstant(id)
			String one = MPN_DealOneLiner(id)
			If one == ""
				one = MPN_OneLineDeal(OfferText(id))
			EndIf
			String nm = MPN_TrickName(id)
			String line = nm + " - " + one
			rows = Utility.ResizeStringArray(rows, rows.Length + 1)
			rows[rows.Length - 1] = MPN_Blocks.Row(nm, "", MPN_DealBlockReason(id), line)
		EndIf
		id += 1
	EndWhile
	Return rows
EndFunction

; PETPLAY-AI (0.22.0): КОНТРАКТ НАСТРОЕК. Панель ServitudeNet (вкладка
; Settings на вкладке MP) правит ТЕ ЖЕ значения, что и MCM MP: свойства этого
; скрипта, его слотов и pp_config - вторых копий не заводится. Ядру
; внутренние имена MP не нужны: оно рисует каталог, шлёт id + значение и
; получает назад строки изменившихся настроек. Побочные эффекты MCM
; повторяем - взаимное ограничение "минимум не больше максимума" (в MCM после
; него ForcePageReset).
; Строка настройки, 10 полей через "|": категория (заголовок на панели), id,
; тип (toggle / num / choice / head), подпись, значение, минимум, максимум,
; единица, варианты выбора через "~", условие показа "id=значение" (пусто -
; показывать всегда). Подписи - дословно из MCM MP. Каталог отдаёт живые
; значения; у панели они целые (0.22.0 - решение пользователя, слайдеры позже).
; 0.22.1: добавлены Walkies (у MP часы дробные, 0,5-6 - у нас поле целое 1-6:
; текущее значение показывается округлённым, ввод пишется целым), Registration
; и Laws (массивы законов читаются и пишутся после SetupLaws(); "Relieving
; yourself in public" - строки только при установленном Private Needs).
; Тип head - подзаголовок внутри категории (заголовки MCM "Laws for a Pet" /
; "Laws for a Person"): строки без значения, страницу интересует только подпись.

; Порядок настроек на панели
; PETPLAY-AI (0.42.2): +13 строк - настройки MCM MP, которые формируют наши ивенты и лежали
; только в его MCM (аудит 2026-12-26, решение пользователя): Walkies - "No fast travel";
; категория Rules - "Carry your weight: clients" (число клиентов правила Sell yourself);
; категория Errands - страница Pet Quests без весов (веса - дело правки AI-режима)
String[] Function MPN_SettingIds()
	String[] ids = Utility.CreateStringArray(45)
	ids[0] = "waitmode"
	ids[1] = "timescale"
	ids[2] = "pillories"
	ids[3] = "lockmin"
	ids[4] = "lockmax"
	ids[5] = "reward"
	ids[6] = "goldmin"
	ids[7] = "goldmax"
	ids[8] = "walkmin"
	ids[9] = "walkmax"
	ids[10] = "travel"
	ids[11] = "observe"
	ids[12] = "clients"
	ids[13] = "pqdevhead"
	ids[14] = "pqdev"
	ids[15] = "pqdevmax"
	ids[16] = "pqkeep"
	ids[17] = "pqgoldhead"
	ids[18] = "pqgoldmin"
	ids[19] = "pqgoldmax"
	ids[20] = "pqtome"
	ids[21] = "pqjewel"
	ids[22] = "pqbreedhead"
	ids[23] = "pqpair"
	ids[24] = "lawson"
	ids[25] = "lawheadpet"
	ids[26] = "petlaw0"
	ids[27] = "petlaw1"
	ids[28] = "petlaw2"
	ids[29] = "petlaw3"
	ids[30] = "petlaw4"
	ids[31] = "petlaw5"
	ids[32] = "petlaw6"
	ids[33] = "peepet"
	ids[34] = "lawheadperson"
	ids[35] = "personlaw0"
	ids[36] = "personlaw1"
	ids[37] = "personlaw2"
	ids[38] = "personlaw3"
	ids[39] = "personlaw4"
	ids[40] = "personlaw5"
	ids[41] = "personlaw6"
	ids[42] = "peeperson"
	ids[43] = "lawinterval"
	ids[44] = "lawwarn"
	Return ids
EndFunction

; Вариант wait mode словами ($PP_c_wait0..2 из переводов MP)
String Function MPN_WaitModeName(Int i)
	If i == 1
		Return "Adjust timescale"
	ElseIf i == 2
		Return "No fast forward"
	EndIf
	Return "Jump forward"
EndFunction

; Дробные часы MP (0,5-6) для целого поля: ближайшее целое, не меньше 1
String Function MPN_HoursText(Float h)
	Float fl = Math.Floor(h + 0.5)
	Int n = fl as Int
	Int m = PapyrusUtil.ClampInt(n, 1, 6)
	Return m as String
EndFunction

; id закона по индексу: 0..6 - законы питомца, 7..13 - человека
String Function MPN_LawId(Int c)
	If c < 7
		Return "petlaw" + (c as String)
	EndIf
	Return "personlaw" + ((c - 7) as String)
EndFunction

; Индекс закона по id настройки; -1 - это не закон
Int Function MPN_LawIndex(String id)
	Int c = 0
	While c < 14
		If id == MPN_LawId(c)
			Return c
		EndIf
		c += 1
	EndWhile
	Return -1
EndFunction

; PETPLAY-AI (0.23.0): ПАУЗА МОДА (тумблер "Suspend the mod" на панели). Пока
; она включена, все законы стоят на "allowed" - награда 0: именно ноль считают
; разрешением LawTick (b > 0) и досье законов. Прежние значения - в StorageUtil
; ("MPN_SUSLAW|<id настройки>", флаг MPN_SUSLAW); повторный вызов при
; включённой паузе (загрузка сейва) копию не затирает. Снятие паузы возвращает
; значения и сносит ключи. Категория Laws на время паузы не отдаётся каталогом
; настроек, запись закона в это время ничего не пишет.

; Награда закона по индексу контракта (0..6 - питомец, 7..13 - человек)
Int Function MPN_LawBounty(Int li)
	If li < 7
		Return PetBounty[li]
	EndIf
	Return PersonBounty[li - 7]
EndFunction

Function MPN_LawBountySet(Int li, Int v)
	If li < 7
		PetBounty[li] = v
	Else
		PersonBounty[li - 7] = v
	EndIf
EndFunction

; PETPLAY-AI (0.32.0): законы стоят на "allowed" копией (пауза мода, 0.23.0, или
; тумблер "Laws and registration mechanic"): живые награды - нули, копия держит значения
; игрока. Пока копия есть, строка каталога показывает значение копии - то, что
; вернётся при включении, - и правка пишется в копию (MPN_SetSetting). Копии
; нет (законы действуют) - живое значение.
Bool Function MPN_LawsCopied()
	Return StorageUtil.GetIntValue(None, "MPN_SUSLAW", 0) == 1
EndFunction

Int Function MPN_LawShown(Int li)
	If MPN_LawsCopied()
		Return StorageUtil.GetIntValue(None, "MPN_SUSLAW|" + MPN_LawId(li), MPN_LawBounty(li))
	EndIf
	Return MPN_LawBounty(li)
EndFunction

Int Function MPN_PeeShown(String key, Int live)
	If MPN_LawsCopied() && StorageUtil.HasIntValue(None, "MPN_SUSLAW|" + key)
		Return StorageUtil.GetIntValue(None, "MPN_SUSLAW|" + key, live)
	EndIf
	Return live
EndFunction

; Все законы - на "allowed", прежние значения - в копию (только первый раз)
Function MPN_LawsSuspend()
	Setup()
	SetupLaws()
	Bool first = StorageUtil.GetIntValue(None, "MPN_SUSLAW", 0) != 1
	Int li = 0
	While li < 14
		If first
			StorageUtil.SetIntValue(None, "MPN_SUSLAW|" + MPN_LawId(li), MPN_LawBounty(li))
		EndIf
		MPN_LawBountySet(li, 0)
		li += 1
	EndWhile
	If pc_PNO.Installed()
		If first
			StorageUtil.SetIntValue(None, "MPN_SUSLAW|peepet", PeeBountyPet)
			StorageUtil.SetIntValue(None, "MPN_SUSLAW|peeperson", PeeBountyPerson)
		EndIf
		PeeBountyPet = 0
		PeeBountyPerson = 0
	EndIf
	StorageUtil.SetIntValue(None, "MPN_SUSLAW", 1)
EndFunction

; Законы - назад из копии; нет копии (паузы не было) - ничего не делает
Function MPN_LawsRestore()
	Setup()
	SetupLaws()
	If StorageUtil.GetIntValue(None, "MPN_SUSLAW", 0) != 1
		Return
	EndIf
	Int li = 0
	While li < 14
		String k = "MPN_SUSLAW|" + MPN_LawId(li)
		If StorageUtil.HasIntValue(None, k)
			MPN_LawBountySet(li, StorageUtil.GetIntValue(None, k, 0))
			StorageUtil.UnSetIntValue(None, k)
		EndIf
		li += 1
	EndWhile
	If StorageUtil.HasIntValue(None, "MPN_SUSLAW|peepet")
		PeeBountyPet = StorageUtil.GetIntValue(None, "MPN_SUSLAW|peepet", 0)
		StorageUtil.UnSetIntValue(None, "MPN_SUSLAW|peepet")
	EndIf
	If StorageUtil.HasIntValue(None, "MPN_SUSLAW|peeperson")
		PeeBountyPerson = StorageUtil.GetIntValue(None, "MPN_SUSLAW|peeperson", 0)
		StorageUtil.UnSetIntValue(None, "MPN_SUSLAW|peeperson")
	EndIf
	StorageUtil.UnSetIntValue(None, "MPN_SUSLAW")
EndFunction

String Function MPN_SetRow(String cat, String id, String type, String label, String value, String lo, String hi, String unit, String opts, String cond)
	Return cat + "|" + id + "|" + type + "|" + label + "|" + value + "|" + lo + "|" + hi + "|" + unit + "|" + opts + "|" + cond
EndFunction

; Текущая строка настройки по id; "" = объекта настройки нет
; PETPLAY-AI (0.39.0): объекты настройки (конфиг, три слота, PNO) разбирает MPN_SetRowFor. Каталог
; (MPN_SettingsCatalog) спрашивает их один раз и передаёт; эта функция спрашивает их сама - для
; одиночной строки (MPN_SetSetting возвращает изменившиеся строки)
; 0.42.2: так же и поручения (PQ) - категория Errands
String Function MPN_SetRowById(String id)
	pp_config c = None
	If lib
		c = lib.config
	EndIf
	Return MPN_SetRowFor(id, c, PillorySlot(), WalkSlot(), JarlSlot(), pc_PNO.Installed(), PQ())
EndFunction

; PETPLAY-AI (0.39.0): строка настройки по готовым объектам настройки - тело прежнего MPN_SetRowById.
; До 0.39.0 каталог звал MPN_SetRowById на каждой из 32 строк, и та каждый раз искала квесты Petplay
; по файлу (Game.GetFormFromFile в WalkSlot / PillorySlot) - 64 поиска за одно открытие панели,
; секунды под паузой (лог пользователя 23.12: настройки 1,6-2,6 с из посылки 4-6,5 с). Строкам
; законов слоты не нужны вовсе
; 0.42.2: шестой объект - поручения (pc_PetQuests, категория Errands); без них строк категории нет
String Function MPN_SetRowFor(String id, pp_config c, ppc_customEvent08 pe, ppc_customEvent06 wk, ppc_customEvent09 jr, Bool pno, pc_PetQuests pq)
	Int oh = 0            ; часы у двора - значение MCM показывает через Hrs()
	Int li = MPN_LawIndex(id)
	If li >= 0
		SetupLaws()
		If li < 7
			Return MPN_SetRow("Laws", id, "num", CrimeName(li, True), MPN_LawShown(li) as String, "0", "1000", "gold", "", "")
		EndIf
		Return MPN_SetRow("Laws", id, "num", CrimeName(li - 7, False), MPN_LawShown(li) as String, "0", "1000", "gold", "", "")
	ElseIf id == "waitmode" && c
		Return MPN_SetRow("Waiting", id, "choice", "Wait mode", c.selectedWaitMode as String, "", "", "", MPN_WaitModeName(0) + "~" + MPN_WaitModeName(1) + "~" + MPN_WaitModeName(2), "")
	ElseIf id == "timescale" && c
		Return MPN_SetRow("Waiting", id, "num", "Adjusted timescale", c.waitTimescale as String, "21", "300", "", "", "waitmode=1")
	ElseIf id == "pillories" && pe
		Return MPN_SetRow("Time in the pillory", id, "toggle", "Pillories only", (MPN_Blocks.Flag(pe.PilloriesOnly)) as String, "", "", "", "", "")
	ElseIf id == "lockmin" && pe
		Return MPN_SetRow("Time in the pillory", id, "num", "Locked in for at least", pe.MinHours as String, "1", "12", "hours", "", "")
	ElseIf id == "lockmax" && pe
		Return MPN_SetRow("Time in the pillory", id, "num", "Locked in for at most", pe.MaxHours as String, "1", "12", "hours", "", "")
	ElseIf id == "reward"
		Return MPN_SetRow("Reward after an event", id, "toggle", "Reward the pet", (MPN_Blocks.Flag(EventReward)) as String, "", "", "", "", "")
	ElseIf id == "goldmin"
		Return MPN_SetRow("Reward after an event", id, "num", "Gold at least", RewardGoldMin as String, "0", "500", "gold", "", "reward=1")
	ElseIf id == "goldmax"
		Return MPN_SetRow("Reward after an event", id, "num", "Gold at most", RewardGoldMax as String, "0", "500", "gold", "", "reward=1")
	ElseIf id == "walkmin" && wk
		Return MPN_SetRow("Walkies", id, "num", "Walk at least", MPN_HoursText(wk.MinHours), "1", "6", "hours", "", "")
	ElseIf id == "walkmax" && wk
		Return MPN_SetRow("Walkies", id, "num", "Walk at most", MPN_HoursText(wk.MaxHours), "1", "6", "hours", "", "")
	ElseIf id == "travel"
		Return MPN_SetRow("Walkies", id, "toggle", "No fast travel on the leash / errands", (MPN_Blocks.Flag(LeashBlocksTravel)) as String, "", "", "", "", "")
	ElseIf id == "observe" && jr
		oh = jr.Hrs()
		Return MPN_SetRow("Registration", id, "num", "Time on display at court", oh as String, "1", "12", "hours", "", "")
	ElseIf id == "clients"
		Return MPN_SetRow("Rules", id, "num", "Sell yourself: clients", SellTarget as String, "1", "10", "", "", "")
	; 0.42.2: категория Errands - страница Pet Quests MCM MP (подписи дословно оттуда), без весов
	ElseIf id == "pqdevhead" && pq
		Return MPN_SetRow("Errands", id, "head", "Dressed for the job", "", "", "", "", "", "")
	ElseIf id == "pqdev" && pq
		Return MPN_SetRow("Errands", id, "num", "Chance of devices", pq.DeviceChance as String, "0", "100", "%", "", "")
	ElseIf id == "pqdevmax" && pq
		Return MPN_SetRow("Errands", id, "num", "Devices at most", pq.MaxDevices as String, "1", "6", "", "", "")
	ElseIf id == "pqkeep" && pq
		Return MPN_SetRow("Errands", id, "toggle", "Devices stay on afterwards", (MPN_Blocks.Flag(pq.KeepDevices)) as String, "", "", "", "", "")
	ElseIf id == "pqgoldhead" && pq
		Return MPN_SetRow("Errands", id, "head", "Reward", "", "", "", "", "", "")
	ElseIf id == "pqgoldmin" && pq
		Return MPN_SetRow("Errands", id, "num", "Gold at least", pq.GoldMin as String, "0", "1000", "gold", "", "")
	ElseIf id == "pqgoldmax" && pq
		Return MPN_SetRow("Errands", id, "num", "Gold at most", pq.GoldMax as String, "0", "1000", "gold", "", "")
	ElseIf id == "pqtome" && pq
		Return MPN_SetRow("Errands", id, "num", "Spell tome chance", pq.BookChance as String, "0", "100", "%", "", "")
	ElseIf id == "pqjewel" && pq
		Return MPN_SetRow("Errands", id, "num", "Jewelry chance", pq.JewelChance as String, "0", "100", "%", "", "")
	ElseIf id == "pqbreedhead" && pq
		Return MPN_SetRow("Errands", id, "head", "Breeding", "", "", "", "", "", "")
	ElseIf id == "pqpair" && pq
		Return MPN_SetRow("Errands", id, "num", "Wolves / dogs as a pair", pq.PairChance as String, "0", "100", "%", "", "")
	ElseIf id == "lawson"
		Return MPN_SetRow("Laws", id, "toggle", "Laws enforced by guards", (MPN_Blocks.Flag(LawsOn)) as String, "", "", "", "", "")
	ElseIf id == "lawheadpet"
		Return MPN_SetRow("Laws", id, "head", "Laws for a Pet", "", "", "", "", "", "")
	ElseIf id == "lawheadperson"
		Return MPN_SetRow("Laws", id, "head", "Laws for a Person", "", "", "", "", "", "")
	ElseIf id == "peepet" && pno
		Return MPN_SetRow("Laws", id, "num", "Relieving yourself in public", MPN_PeeShown("peepet", PeeBountyPet) as String, "0", "1000", "gold", "", "")
	ElseIf id == "peeperson" && pno
		Return MPN_SetRow("Laws", id, "num", "Relieving yourself in public", MPN_PeeShown("peeperson", PeeBountyPerson) as String, "0", "1000", "gold", "", "")
	ElseIf id == "lawinterval"
		Return MPN_SetRow("Laws", id, "num", "Guards check every", LawInterval as String, "4", "300", "seconds", "", "")
	ElseIf id == "lawwarn"
		Return MPN_SetRow("Laws", id, "toggle", "Warning before the bounty", (MPN_Blocks.Flag(LawWarn)) as String, "", "", "", "", "")
	EndIf
	Return ""
EndFunction

String[] Function MPN_SetAdd(String[] rows, String row)
	rows = Utility.ResizeStringArray(rows, rows.Length + 1)
	rows[rows.Length - 1] = row
	Return rows
EndFunction

; Каталог настроек панели: по строке на каждую настройку, значения живые.
String[] Function MPN_SettingsCatalog()
	Setup()
	SetupLaws()
	; PETPLAY-AI (0.23.0): на паузе мода законы не действуют - категорию Laws не отдаём.
	; PETPLAY-AI (0.32.0): при выключенных законах и регистрации (тумблер "Laws and
	; registration" на Settings, ключ MPN_LawsOn) категории остаются на месте (решение
	; пользователя 2026-12-19): награды показывают сохранённую копию и правятся в неё
	Bool susp = StorageUtil.GetIntValue(None, "MPN_Suspend", 0) == 1
	String[] rows = Utility.CreateStringArray(0)
	String[] ids = MPN_SettingIds()
	; PETPLAY-AI (0.39.0): объекты настройки - ОДИН раз на весь каталог (см. MPN_SetRowFor)
	pp_config c = None
	If lib
		c = lib.config
	EndIf
	ppc_customEvent08 pe = PillorySlot()
	ppc_customEvent06 wk = WalkSlot()
	ppc_customEvent09 jr = JarlSlot()
	Bool pno = pc_PNO.Installed()
	pc_PetQuests pq = PQ()      ; 0.42.2: категория Errands
	Int i = 0
	While i < ids.Length
		String r = MPN_SetRowFor(ids[i], c, pe, wk, jr, pno, pq)
		If susp && StringUtil.Find(r, "Laws|") == 0
			r = ""
		EndIf
		If r != ""
			rows = MPN_SetAdd(rows, r)
		EndIf
		i += 1
	EndWhile
	Return rows
EndFunction

; Записать настройку (то же свойство, что пишет Accept в MCM MP) и вернуть
; строки изменившихся настроек: саму и вторую половину пары "минимум /
; максимум", если та подтянулась. Неизвестный id - пусто.
String[] Function MPN_SetSetting(String id, Float v)
	Setup()
	SetupLaws()
	String[] out = Utility.CreateStringArray(0)
	pp_config c = None
	If lib
		c = lib.config
	EndIf
	ppc_customEvent08 pe = PillorySlot()
	ppc_customEvent06 wk = WalkSlot()
	ppc_customEvent09 jr = JarlSlot()
	Bool pno = pc_PNO.Installed()
	pc_PetQuests pq = PQ()      ; 0.42.2: категория Errands
	Int n = 0            ; целое значение в пределах поля
	Int li = MPN_LawIndex(id)
	; PETPLAY-AI (0.23.0): на паузе мода законы стоят на "allowed" - запись закона ничего не пишет.
	; PETPLAY-AI (0.32.0): законы, выключенные тумблером, тоже стоят на "allowed" копией:
	; правка пишется в копию и вернётся при включении (MPN_LawsCopied)
	Bool susp = StorageUtil.GetIntValue(None, "MPN_Suspend", 0) == 1
	If li >= 0 && !susp
		n = PapyrusUtil.ClampInt(v as Int, 0, 1000)
		If MPN_LawsCopied()
			StorageUtil.SetIntValue(None, "MPN_SUSLAW|" + MPN_LawId(li), n)
		Else
			MPN_LawBountySet(li, n)
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "waitmode" && c
		c.selectedWaitMode = PapyrusUtil.ClampInt(v as Int, 0, 2)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "timescale" && c
		c.waitTimescale = PapyrusUtil.ClampInt(v as Int, 21, 300)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pillories" && pe
		pe.PilloriesOnly = v != 0.0
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "lockmin" && pe
		pe.MinHours = PapyrusUtil.ClampInt(v as Int, 1, 12)
		If pe.MaxHours < pe.MinHours
			pe.MaxHours = pe.MinHours
			out = MPN_SetAdd(out, MPN_SetRowById("lockmax"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "lockmax" && pe
		pe.MaxHours = PapyrusUtil.ClampInt(v as Int, 1, 12)
		If pe.MinHours > pe.MaxHours
			pe.MinHours = pe.MaxHours
			out = MPN_SetAdd(out, MPN_SetRowById("lockmin"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "reward"
		EventReward = v != 0.0
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "goldmin"
		RewardGoldMin = PapyrusUtil.ClampInt(v as Int, 0, 500)
		If RewardGoldMax < RewardGoldMin
			RewardGoldMax = RewardGoldMin
			out = MPN_SetAdd(out, MPN_SetRowById("goldmax"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "goldmax"
		RewardGoldMax = PapyrusUtil.ClampInt(v as Int, 0, 500)
		If RewardGoldMin > RewardGoldMax
			RewardGoldMin = RewardGoldMax
			out = MPN_SetAdd(out, MPN_SetRowById("goldmin"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "walkmin" && wk
		n = PapyrusUtil.ClampInt(v as Int, 1, 6)
		wk.MinHours = n as Float
		If wk.MaxHours < wk.MinHours
			wk.MaxHours = wk.MinHours
			out = MPN_SetAdd(out, MPN_SetRowById("walkmax"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "walkmax" && wk
		n = PapyrusUtil.ClampInt(v as Int, 1, 6)
		wk.MaxHours = n as Float
		If wk.MinHours > wk.MaxHours
			wk.MinHours = wk.MaxHours
			out = MPN_SetAdd(out, MPN_SetRowById("walkmin"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "observe" && jr
		jr.ObserveHours = PapyrusUtil.ClampInt(v as Int, 1, 12)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	; 0.42.2: те же свойства и те же пределы, что пишут Accept / PQSet в MCM MP
	ElseIf id == "travel"
		LeashBlocksTravel = v != 0.0
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "clients"
		SellTarget = PapyrusUtil.ClampInt(v as Int, 1, 10)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqdev" && pq
		pq.DeviceChance = PapyrusUtil.ClampInt(v as Int, 0, 100)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqdevmax" && pq
		pq.MaxDevices = PapyrusUtil.ClampInt(v as Int, 1, 6)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqkeep" && pq
		pq.KeepDevices = v != 0.0
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqgoldmin" && pq
		n = PapyrusUtil.ClampInt(v as Int, 0, 1000)
		pq.GoldMin = n
		If pq.GoldMax < n
			pq.GoldMax = n
			out = MPN_SetAdd(out, MPN_SetRowById("pqgoldmax"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqgoldmax" && pq
		n = PapyrusUtil.ClampInt(v as Int, 0, 1000)
		pq.GoldMax = n
		If pq.GoldMin > n
			pq.GoldMin = n
			out = MPN_SetAdd(out, MPN_SetRowById("pqgoldmin"))
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqtome" && pq
		pq.BookChance = PapyrusUtil.ClampInt(v as Int, 0, 100)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqjewel" && pq
		pq.JewelChance = PapyrusUtil.ClampInt(v as Int, 0, 100)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "pqpair" && pq
		pq.PairChance = PapyrusUtil.ClampInt(v as Int, 0, 100)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "lawson"
		LawsOn = v != 0.0
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "peepet" && pno && !susp
		n = PapyrusUtil.ClampInt(v as Int, 0, 1000)
		If MPN_LawsCopied()
			StorageUtil.SetIntValue(None, "MPN_SUSLAW|peepet", n)
		Else
			PeeBountyPet = n
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "peeperson" && pno && !susp
		n = PapyrusUtil.ClampInt(v as Int, 0, 1000)
		If MPN_LawsCopied()
			StorageUtil.SetIntValue(None, "MPN_SUSLAW|peeperson", n)
		Else
			PeeBountyPerson = n
		EndIf
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "lawinterval"
		LawInterval = PapyrusUtil.ClampInt(v as Int, 4, 300)
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	ElseIf id == "lawwarn"
		LawWarn = v != 0.0
		out = MPN_SetAdd(out, MPN_SetRowById(id))
	EndIf
	Return out
EndFunction

; PETPLAY-AI (0.42.2): ЧТО ЕЩЁ СТАВИТ ПРАВКА AI-РЕЖИМА ("Fix other MP settings", она же
; выполняется при каждой загрузке с AI-режимом и по "Re-apply AI mode"). Аудит MCM MP
; 2026-12-26: кроме весов, шансов и разговоров (мост, ActivateAIMode) нашим ивентам мешали
; шесть настроек собственного MCM MP, которых не было ни на нашей панели, ни под кнопкой:
;  - Allow adultery - его читает наш шлюз сцен pp_eventManager.MPN_CanStartAI: выключенный,
;    он держал четыре сцены "busy" при любом нашем переключателе контента;
;  - лимиты возбуждения на сцену (StorageUtil pc_arousal_*) - тот же шлюз, тот же "busy";
;  - пауза самого MP (Debug -> "Pause Mothra's Petplay"): правила замирали, сцены "busy";
;  - Default Pet Gear (cuffs / belt / plug): MP сам запирал свои устройства и занимал слоты
;    наших правил;
;  - potty breaks (Private Needs) и утренний разговор с похмелья (MI Survival) - стартовали сами.
; Прежние значения игрока запоминаются один раз (MPN_CH_*, как "Deals at the same time") и
; возвращаются при выключении AI-режима (мост -> MPN_FixRestore). Пауза не возвращается:
; MP остаётся распаущен. Приостановку, которую держит другой мод (em.suspender, dhlp-suspend),
; не трогаем. Ушки и хвост - не трогаем (слово пользователя). Вызовы - только из моста.

; Запомнить прежние значения - один раз за период AI-режима
Function MPN_FixSave(pp_eventManager em)
	If lib && lib.config && !StorageUtil.HasIntValue(None, "MPN_CH_allowCheating")
		StorageUtil.SetIntValue(None, "MPN_CH_allowCheating", (lib.config.allowCheating) as Int)
	EndIf
	If !StorageUtil.HasIntValue(None, "MPN_CH_cuffs")
		StorageUtil.SetIntValue(None, "MPN_CH_cuffs", PetCuffs as Int)
	EndIf
	If !StorageUtil.HasIntValue(None, "MPN_CH_belt")
		StorageUtil.SetIntValue(None, "MPN_CH_belt", ChastityBelt as Int)
	EndIf
	If !StorageUtil.HasIntValue(None, "MPN_CH_plug")
		StorageUtil.SetIntValue(None, "MPN_CH_plug", PetPlug as Int)
	EndIf
	If !StorageUtil.HasIntValue(None, "MPN_CH_peeWalks")
		StorageUtil.SetIntValue(None, "MPN_CH_peeWalks", PeeWalks as Int)
	EndIf
	If !StorageUtil.HasIntValue(None, "MPN_CH_hangover")
		StorageUtil.SetIntValue(None, "MPN_CH_hangover", HangoverTalk as Int)
	EndIf
	If em && em.eventList
		Int i = 0
		While i < em.eventList.Length && em.eventList[i]
			String n = em.eventList[i].eventName
			MPN_ArousalKeep("pc_arousal_minPet_" + n)
			MPN_ArousalKeep("pc_arousal_maxPet_" + n)
			MPN_ArousalKeep("pc_arousal_minSpouse_" + n)
			i += 1
		EndWhile
	EndIf
EndFunction

; Лимит возбуждения, который у игрока стоит, - под его же именем в копию (только первый раз).
; Ключа нет - "без лимита" (так читает arousalAllows) - и запоминать нечего
Function MPN_ArousalKeep(String key)
	If StorageUtil.HasIntValue(None, key) && !StorageUtil.HasIntValue(None, "MPN_CH_ar|" + key)
		StorageUtil.SetIntValue(None, "MPN_CH_ar|" + key, StorageUtil.GetIntValue(None, key, 0))
	EndIf
EndFunction

; Поставить всё как надо нашим ивентам - при каждом включении AI-режима
Function MPN_FixApply(pp_eventManager em)
	; Allow adultery - включён: блок таких сцен теперь в ядре, решает наш переключатель контента
	If lib && lib.config
		lib.config.allowCheating = True
	EndIf
	; лимиты возбуждения - "без ограничений" (так arousalAllows отвечает сразу true);
	; трогаем только те, что стоят, - отсутствующий ключ и так значит "без лимита"
	If em && em.eventList
		Int i = 0
		While i < em.eventList.Length && em.eventList[i]
			String n = em.eventList[i].eventName
			MPN_ArousalNeutral("pc_arousal_minPet_" + n, 0)
			MPN_ArousalNeutral("pc_arousal_maxPet_" + n, 100)
			MPN_ArousalNeutral("pc_arousal_minSpouse_" + n, 0)
			i += 1
		EndWhile
	EndIf
	; пауза самого MP - снять тем же путём, что её снимает MCM (SetPetCollarPaused):
	; SetPaused(False) сдвигает концы сделок на время паузы и делает тик, тикер брака
	; запускается снова. Флаг em.suspended - только наш (suspender пуст): чужой мод держит свой
	If Paused
		SetPaused(False)
		If lib && lib.marriage && lib.marriage.IsRunning() && lib.marriage.ticker
			lib.marriage.ticker.startTicker()
		EndIf
	EndIf
	If em && em.suspended && !em.suspender
		em.suspended = False
	EndIf
	; Default Pet Gear, potty breaks, утренний разговор с похмелья - выкл
	PetCuffs = False
	ChastityBelt = False
	PetPlug = False
	PeeWalks = False
	HangoverTalk = False
EndFunction

Function MPN_ArousalNeutral(String key, Int v)
	If StorageUtil.HasIntValue(None, key)
		StorageUtil.SetIntValue(None, key, v)
	EndIf
EndFunction

; AI-режим выключен - вернуть игроку его значения, копии снести. Пауза не возвращается
Function MPN_FixRestore(pp_eventManager em)
	If StorageUtil.HasIntValue(None, "MPN_CH_allowCheating")
		If lib && lib.config
			lib.config.allowCheating = StorageUtil.GetIntValue(None, "MPN_CH_allowCheating", 1) != 0
		EndIf
		StorageUtil.UnSetIntValue(None, "MPN_CH_allowCheating")
	EndIf
	If StorageUtil.HasIntValue(None, "MPN_CH_cuffs")
		PetCuffs = StorageUtil.GetIntValue(None, "MPN_CH_cuffs", 0) != 0
		StorageUtil.UnSetIntValue(None, "MPN_CH_cuffs")
	EndIf
	If StorageUtil.HasIntValue(None, "MPN_CH_belt")
		ChastityBelt = StorageUtil.GetIntValue(None, "MPN_CH_belt", 0) != 0
		StorageUtil.UnSetIntValue(None, "MPN_CH_belt")
	EndIf
	If StorageUtil.HasIntValue(None, "MPN_CH_plug")
		PetPlug = StorageUtil.GetIntValue(None, "MPN_CH_plug", 0) != 0
		StorageUtil.UnSetIntValue(None, "MPN_CH_plug")
	EndIf
	If StorageUtil.HasIntValue(None, "MPN_CH_peeWalks")
		PeeWalks = StorageUtil.GetIntValue(None, "MPN_CH_peeWalks", 0) != 0
		StorageUtil.UnSetIntValue(None, "MPN_CH_peeWalks")
	EndIf
	If StorageUtil.HasIntValue(None, "MPN_CH_hangover")
		HangoverTalk = StorageUtil.GetIntValue(None, "MPN_CH_hangover", 0) != 0
		StorageUtil.UnSetIntValue(None, "MPN_CH_hangover")
	EndIf
	If em && em.eventList
		Int i = 0
		While i < em.eventList.Length && em.eventList[i]
			String n = em.eventList[i].eventName
			MPN_ArousalBack("pc_arousal_minPet_" + n)
			MPN_ArousalBack("pc_arousal_maxPet_" + n)
			MPN_ArousalBack("pc_arousal_minSpouse_" + n)
			i += 1
		EndWhile
	EndIf
EndFunction

Function MPN_ArousalBack(String key)
	If StorageUtil.HasIntValue(None, "MPN_CH_ar|" + key)
		StorageUtil.SetIntValue(None, key, StorageUtil.GetIntValue(None, "MPN_CH_ar|" + key, 0))
		StorageUtil.UnSetIntValue(None, "MPN_CH_ar|" + key)
	EndIf
EndFunction

; ===========================================================================
; MCM helpers
; ===========================================================================
String Function SlotText(Int i)
	Int id = slotDeal[i]
	If id <= 0
		Return ""
	EndIf
	If slotPhase[i] == 2
		Return "done - waiting for your spouse"
	ElseIf slotPhase[i] == 3
		Return "broken - waiting for your spouse"
	EndIf
	Float h = (slotEnd[i] - Utility.GetCurrentGameTime()) * 24.0
	String t = (Math.Ceiling(h) as String) + " h left"
	If DealKind(id) == 6
		t += ", " + slotLeft[i] + " to drink"
	ElseIf DealKind(id) == 5
		t += ", " + slotLeft[i] + " clients to go"
	EndIf
	Return t
EndFunction

Int Function SlotDeal(Int i)
	Return slotDeal[i]
EndFunction

; PETPLAY-AI (0.19.0): фаза правила в слоте - 0 = слот пуст, иначе как у MP:
; 1 идёт, 2 выдержано (ждёт слова владельца), 3 сорвано (ждёт слова). Читает
; мост для списка правил на питомце (MPN_Blocks.RulesNowAdd): карточка
; правила и блок "Active rules" панели Magelight. Тексты статусов мост
; составляет сам - здесь только число.
Int Function MPN_SlotPhase(Int i)
	If i < 0 || i >= MAX_SLOTS || slotDeal[i] <= 0
		Return 0
	EndIf
	Return slotPhase[i]
EndFunction

; PETPLAY-AI (0.20.0): нарушается ли правило в слоте прямо сейчас - только в
; AI-режиме: счётчик Strike насчитал три провала подряд, а сделка осталась
; идущей (фаза 1). Ложь вне AI-режима, для пустого и для уже не идущего
; слота (истёкшее правило MP больше не проверяет). Читает мост для списка
; "нарушаемых" (MPN_Blocks.RulesViolatedAdd) - "тик нарушения" правила.
Bool Function MPN_SlotViolated(Int i)
	If i < 0 || i >= MAX_SLOTS || slotDeal[i] <= 0
		Return False
	EndIf
	Return MPN_AIOn() && slotPhase[i] == 1 && slotStrikes[i] >= 3
EndFunction
