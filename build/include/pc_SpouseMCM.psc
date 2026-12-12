Scriptname pc_SpouseMCM extends SKI_ConfigBase
{Mothra's Petplay - Spouse page. Pick which NPC is your spouse (any NPC, or any MARAS
 spouse), see where the marriage quest is, and start it without waiting a day.
 Also keeps pc_MarasSpouseFaction in sync with MARAS (MARAS itself is optional).}

Faction Property PPM_ChosenSpouseFaction Auto   ; the chosen NPC is in this faction
GlobalVariable Property PPM_ChosenSet Auto       ; 1 = someone was chosen (only they count)
Faction Property pc_MarasSpouseFaction Auto     ; every NPC MARAS has as married
pc_DealsQuest Property Deals Auto                ; the Deals page
Quest Property PPLibQuest Auto                   ; PetProject pp_libs (script pp_lib)
Quest Property PPMarriageQuest Auto              ; PetProject pp_marriageMain (alias 0 = Spouse)

Actor Property ChosenActor Auto Hidden
Int Property ChooseKey = -1 Auto Hidden

Actor[] MenuActors
Bool StartPending = False

Int oidSpouse
Int oidQuest
Int oidFound
Int oidMaras
Int oidChosen
Int oidPick
Int oidKey
Int oidClear
Int oidStart

; ---------------------------------------------------------------------------
; Setup
; ---------------------------------------------------------------------------
; Petplay's release number (also in VERSION.txt and the export's file name)
String Function PCVersion()
	Return "5.16.2"
EndFunction

Int Function GetVersion()
	Return 12
EndFunction

Event OnVersionUpdate(Int a_version)
	If a_version >= 2
		SetPages()
	EndIf
EndEvent

Function SetPages()
	Pages = new String[10]
	Pages[0] = "Owner"
	Pages[1] = "Relationship"
	Pages[2] = "Events"
	Pages[3] = "Deals"
	Pages[4] = "Pet Quests"
	Pages[5] = "Pet Life"
	Pages[6] = "Registration"
	Pages[7] = "Laws & Jail"
	Pages[8] = "Integrations"
	Pages[9] = "Debug"
EndFunction

Event OnConfigInit()
	ModName = "Mothra's Petplay - Spouse"
	SetPages()
EndEvent

Event OnGameReload()
	Parent.OnGameReload()
	SyncMaras()
	If ChooseKey > 0
		RegisterForKey(ChooseKey)
	EndIf
	If ChosenActor && !ChosenActor.IsInFaction(PPM_ChosenSpouseFaction)
		ChosenActor.AddToFaction(PPM_ChosenSpouseFaction)
	EndIf
EndEvent

; ---------------------------------------------------------------------------
; MARAS (optional)
; ---------------------------------------------------------------------------
String Property MARAS_LIST = "pc_marasSpouses" AutoReadOnly

Bool Function MarasInstalled()
	Return Game.GetModByName("TT_MARAS.esp") != 255
EndFunction

; Puts every NPC MARAS has as married into pc_MarasSpouseFaction (and takes
; divorced ones out). The Spouse alias accepts members of that faction.
Bool marasRetry = False
Int marasTries = 0

Function SyncMaras()
	marasRetry = False
	If !MarasInstalled()
		Return
	EndIf
	Actor[] married = MARAS.GetNPCsByStatus("married")
	; MARAS not ready yet (this runs early on load) - keep everyone as they are and look again
	; later, rather than dropping the spouse from the faction (that hid the spouse dialogue)
	If !married || married.Length == 0
		If StorageUtil.FormListCount(self, MARAS_LIST) > 0 && marasTries < 5
			marasTries += 1
			marasRetry = True
			RegisterForSingleUpdate(30.0)
			Return
		EndIf
	EndIf
	marasTries = 0
	Actor keep = PPSpouse()
	Int i = StorageUtil.FormListCount(self, MARAS_LIST)
	While i > 0
		i -= 1
		Actor old = StorageUtil.FormListGet(self, MARAS_LIST, i) as Actor
		If old && old != keep && (!married || married.Find(old) < 0)
			old.RemoveFromFaction(pc_MarasSpouseFaction)
		EndIf
	EndWhile
	StorageUtil.FormListClear(self, MARAS_LIST)
	If !married
		Return
	EndIf
	i = 0
	While i < married.Length
		If married[i]
			married[i].AddToFaction(pc_MarasSpouseFaction)
			StorageUtil.FormListAdd(self, MARAS_LIST, married[i], False)
		EndIf
		i += 1
	EndWhile
EndFunction

Int Function MarasCount()
	If !MarasInstalled()
		Return 0
	EndIf
	Return MARAS.GetStatusCount("married")
EndFunction

; ---------------------------------------------------------------------------
; Mothra's Petplay state
; ---------------------------------------------------------------------------
Actor Function PPSpouse()
	ReferenceAlias a = PPMarriageQuest.GetAlias(0) as ReferenceAlias
	If a
		Return a.GetActorRef()
	EndIf
	Return None
EndFunction

; True once the player has answered the spouse's offer (stage 100+).
Bool Function PPAccepted()
	Return PPMarriageQuest.IsRunning() && PPMarriageQuest.GetStage() >= 100
EndFunction

String Function NameOf(Actor a)
	If a
		Return a.GetDisplayName()
	EndIf
	Return "None"
EndFunction

String Function QuestText()
	If !PPMarriageQuest.IsRunning()
		Return "Not running"
	EndIf
	Int st = PPMarriageQuest.GetStage()
	If st >= 100
		Return "Accepted (stage " + st + ")"
	EndIf
	Return "Waiting for offer (stage " + st + ")"
EndFunction

Int Function FlagIf(Bool abEnabled)
	If abEnabled
		Return OPTION_FLAG_NONE
	EndIf
	Return OPTION_FLAG_DISABLED
EndFunction

; ---------------------------------------------------------------------------
; Choosing
; ---------------------------------------------------------------------------
Bool Function Choose(Actor akActor)
	If !akActor
		Return False
	EndIf
	If PPAccepted() && PPSpouse() != akActor
		Debug.MessageBox("Mothra's Petplay has already started with " + NameOf(PPSpouse()) + ". The spouse can't be changed now.")
		Return False
	EndIf
	If ChosenActor && ChosenActor != akActor
		ChosenActor.RemoveFromFaction(PPM_ChosenSpouseFaction)
	EndIf
	akActor.AddToFaction(PPM_ChosenSpouseFaction)
	ChosenActor = akActor
	PPM_ChosenSet.SetValue(1.0)
	; Mothra's Petplay waiting with a different spouse (offer not accepted yet): let it pick again.
	If PPMarriageQuest.IsRunning() && !PPAccepted() && PPSpouse() != akActor
		PPMarriageQuest.Stop()
		(PPLibQuest as pp_lib).marriageStarted = False
	EndIf
	Return True
EndFunction

Function ClearChoice()
	If ChosenActor
		ChosenActor.RemoveFromFaction(PPM_ChosenSpouseFaction)
	EndIf
	ChosenActor = None
	PPM_ChosenSet.SetValue(0.0)
EndFunction

; Asks Mothra's Petplay to look for its spouse now instead of waiting up to a day.
; Petplay's check waits a couple of seconds, so this never runs inside a menu.
Function StartPetProject()
	StartPending = False
	pp_lib lib = PPLibQuest as pp_lib
	If PPMarriageQuest.IsRunning() && PPSpouse()
		Debug.Notification("Mothra's Petplay already has a spouse: " + NameOf(PPSpouse()))
		Return
	EndIf
	lib.marriageStarted = False
	lib.checkMarriage()   ; syncs MARAS first
	If PPMarriageQuest.IsRunning() && PPSpouse()
		Debug.Notification("Mothra's Petplay spouse: " + NameOf(PPSpouse()) + ". They'll talk to you at home.")
	Else
		Debug.Notification("Mothra's Petplay couldn't find the spouse. Stand near them and try again.")
	EndIf
EndFunction

Event OnUpdate()
	If marasRetry
		SyncMaras()
	EndIf
	If PendingAction > 0
		RunPendingAction()
		Return
	EndIf
	If StartPending
		StartPetProject()
	EndIf
EndEvent

Event OnConfigClose()
	If PendingAction > 0
		RegisterForSingleUpdate(0.5)
		Return
	EndIf
	If StartPending
		RegisterForSingleUpdate(0.5)
	EndIf
EndEvent

Event OnKeyDown(Int keyCode)
	If keyCode != ChooseKey || Utility.IsInMenuMode()
		Return
	EndIf
	Actor a = Game.GetCurrentCrosshairRef() as Actor
	If !a || a == Game.GetPlayer() || a.IsDead()
		Debug.Notification("Mothra's Petplay: look at an NPC, then press the key.")
		Return
	EndIf
	If Choose(a)
		Debug.Notification("Mothra's Petplay spouse chosen: " + NameOf(a))
		StartPetProject()
	EndIf
EndEvent

; ---------------------------------------------------------------------------
; Page
; ---------------------------------------------------------------------------
; Option ids are only unique within one page: forget every other page's ids,
; or a click on one page can be mistaken for an option on another.
Function ClearOptionIds()
	oidStyle = None
	oidEvW = None
	oidEvTrig = None
	oidEvShortCD = -2
	oidEvLongCD = -2
	oidEvWait = -2
	oidEvTimescale = -2
	oidStyleHidden = -2
	oidStyleRescan = -2
	oidStyleApply = -2
	oidStylePlain = -2
	oidEvCuffs = -2
	oidEvCityPet = -2
	oidMSex = -2
	oidMCheat = -2
	oidMArousal = -2
	oidMBeds = -2
	oidMTax = -2
	oidMPrefs = None
	oidDbLog = -2
	oidTone = None
	oidBond = -2
	oidStartF = -2
	oidStartS = -2
	oidBoost = -2
	oidPDrop = -2
	oidPLoss = -2
	oidPGold = -2
	oidPPct = -2
	oidPMin = -2
	oidPMax = -2
	oidLFame = -2
	oidLTravel = -2
	oidLCollar = -2
	oidLEars = -2
	oidLTail = -2
	oidLWornEars = -2
	oidLRwReset = -2
	oidLPlug = -2
	oidLBelt = -2
	oidLCuffs = -2
	oidLSolOn = -2
	oidLSolChance = -2
	oidLSolMin = -2
	oidLSolMax = -2
	oidLSolXP = -2
	oidLWornTail = -2
	oidLToll = -2
	oidLPee = -2
	oidLPeeAt = -2
	oidPeeBPet = -2
	oidPeeBPerson = -2
	oidLHang = -2
	oidLWalkMin = -2
	oidLWalkMax = -2
	oidDbWalk = -2
	oidPQKeep = -2
	oidPQReset = -2
	oidDbPQTarget = -2
	oidDbPQAbandon = -2
	pqOID = None
	oidOwnTitle = -2
	oidOwnPron = -2
	oidTextTalk = -2
	oidRewOn = -2
	oidRewMin = -2
	oidRewMax = -2
	oidDbDrink = -2
	oidLawInterval = -2
	oidLawWarn = -2
	oidPilOnly = -2
	oidPilMin = -2
	oidPilMax = -2
	oidDbPillory = -2
	oidJailOn = -2
	oidJailVanilla = -2
	oidJailPillory = -2
	oidJailWhore = -2
	oidJailChoose = -2
	oidJailHours = -2
	oidJailMaxHours = -2
	oidJailWhoreAt = -2
	oidJailPrisonAt = -2
	lawPetOID = None
	lawPersonOID = None
	oidLawsOn = -2
	oidSpouse = -2
	oidQuest = -2
	oidFound = -2
	oidMaras = -2
	oidChosen = -2
	oidPick = -2
	oidKey = -2
	oidClear = -2
	oidStart = -2
	dealOID = Utility.CreateIntArray(1, -2)
	oidTrigHome = -2
	oidTrigCity = -2
	oidTrigOther = -2
	oidTrigPoll = -2
	oidWeight = -2
	oidArTalk = -2
	oidSell = -2
	oidSkinnyH = -2
	oidFatH = -2
	oidArH = -2
	oidMaxDeals = -2
	oidPunish = -2
	oidEndAll = -2
	oidArEvent = -2
	oidArMinPet = -2
	oidArMaxPet = -2
	oidArMinSpouse = -2
	oidArClear = -2
	oidDbPause = -2
	oidDbRemovePC = -2
	oidDbRemoveAll = -2
	oidDbFree = -2
	oidDbSpouseAI = -2
	oidDbCooldown = -2
	oidDbRestart = -2
	oidDbOffer = -2
	oidDbWhy = -2
	oidDbRepair = -2
	oidDbStuck = -2
	oidDbMood = -2
	oidDbKennel = -2
	oidDbSkipOffer = -2
	oidLeashUse = -2
	oidJarlChance = -2
	oidJarlHours = -2
	oidJarlSkip = -2
	oidJarlText = -2
	oidJarlStory = -2
	oidJarlStart = -2
	jarlOID = None
	oidLeashStyle = -2
EndFunction

Event OnPageReset(String a_page)
	ClearOptionIds()
	SetCursorFillMode(TOP_TO_BOTTOM)
	If a_page == "Events"
		EventsPage()
		Return
	ElseIf a_page == "Deals"
		DealsPage()
		Return
	ElseIf a_page == "Registration"
		RegistrationPage()
		Return
	ElseIf a_page == "Relationship"
		RelationshipPage()
		Return
	ElseIf a_page == "Laws & Jail"
		LawsJailPage()
		Return
	ElseIf a_page == "Integrations"
		IntegrationsPage()
		Return
	ElseIf a_page == "Pet Quests"
		PetQuestPage()
		Return
	ElseIf a_page == "Pet Life"
		PetLifePage()
		Return
	ElseIf a_page == "Debug"
		DebugPage()
		Return
	EndIf
	OwnerPage()                 ; "" (first open) and "Owner"
EndEvent

Event OnOptionMenuOpen(Int a_option)
	If EvMenuOpen(a_option)
		Return
	EndIf
	If a_option == oidLEars || a_option == oidLTail
		String[] gm
		If pc_Inari.Installed()
			gm = new String[2]
			gm[0] = "None"
			If a_option == oidLTail
				gm[1] = "Inari tail - hair color with bright tip"
			Else
				gm[1] = "Inari ears - hair color with bright tip"
			EndIf
		Else
			gm = new String[1]
			gm[0] = "None"
		EndIf
		SetMenuDialogOptions(gm)
		SetMenuDialogStartIndex(0)
		SetMenuDialogDefaultIndex(0)
		Return
	EndIf
	Int tr = ToneIndex(a_option)
	If tr >= 0
		pc_Owner ow = OwnerQ()
		Int tc = ow.ToneCount()
		String[] tn = Utility.CreateStringArray(tc)
		Int ti = 0
		While ti < tc
			tn[ti] = ow.ToneName(ti)
			ti += 1
		EndWhile
		SetMenuDialogOptions(tn)
		SetMenuDialogStartIndex(ow.ToneForRank[tr])
		SetMenuDialogDefaultIndex(ow.DefaultTone(tr))
		Return
	EndIf
	If a_option == oidOwnTitle || a_option == oidOwnPron
		Bool isTitle = a_option == oidOwnTitle
		String[] oc = new String[3]
		oc[0] = OwnerChoiceName(0, isTitle)
		oc[1] = OwnerChoiceName(1, isTitle)
		oc[2] = OwnerChoiceName(2, isTitle)
		SetMenuDialogOptions(oc)
		If isTitle
			SetMenuDialogStartIndex(Deals.OwnerTitleSetting)
		Else
			SetMenuDialogStartIndex(Deals.OwnerPronounSetting)
		EndIf
		SetMenuDialogDefaultIndex(0)
		Return
	EndIf
	If a_option == oidJailChoose
		String[] jc = new String[3]
		jc[0] = JailChooseName(0)
		jc[1] = JailChooseName(1)
		jc[2] = JailChooseName(2)
		SetMenuDialogOptions(jc)
		SetMenuDialogStartIndex(JailChoose)
		SetMenuDialogDefaultIndex(0)
		Return
	EndIf
	If a_option == oidLeashStyle
		String[] ls = new String[3]
		ls[0] = Deals.ChainStyleName(0)
		ls[1] = Deals.ChainStyleName(1)
		ls[2] = Deals.ChainStyleName(2)
		SetMenuDialogOptions(ls)
		SetMenuDialogStartIndex(Deals.ChainStyle)
		SetMenuDialogDefaultIndex(0)
		Return
	EndIf
	If a_option == oidDbKennel
		String[] c = new String[6]
		c[0] = "Here (the city I'm in)"
		c[1] = "Whiterun"
		c[2] = "Solitude"
		c[3] = "Markarth"
		c[4] = "Windhelm"
		c[5] = "Riften"
		SetMenuDialogOptions(c)
		SetMenuDialogStartIndex(0)
		SetMenuDialogDefaultIndex(0)
		Return
	EndIf
	If a_option == oidArEvent
		ArousalMenuOpen()
		Return
	EndIf
	If a_option == oidPick
		MenuActors = None
		If MarasInstalled()
			MenuActors = MARAS.GetNPCsByStatus("married")
		EndIf
		Int n = 0
		If MenuActors
			n = MenuActors.Length
		EndIf
		String[] names
		If n == 0
			names = new String[1]
			names[0] = "(no MARAS spouses)"
		Else
			names = Utility.CreateStringArray(n)
			Int i = 0
			While i < n
				names[i] = NameOf(MenuActors[i])
				i += 1
			EndWhile
		EndIf
		SetMenuDialogOptions(names)
		SetMenuDialogStartIndex(0)
		SetMenuDialogDefaultIndex(0)
	EndIf
EndEvent

Event OnOptionMenuAccept(Int a_option, Int a_index)
	If EvMenuAccept(a_option, a_index)
		Return
	EndIf
	If a_option == oidLEars || a_option == oidLTail
		GearMenuAccept(a_option, (a_option == oidLTail) as Int, a_index)
		Return
	EndIf
	Int tra = ToneIndex(a_option)
	If tra >= 0
		If a_index >= 0
			OwnerQ().ToneForRank[tra] = a_index
			SetMenuOptionValue(a_option, OwnerQ().ToneName(a_index))
		EndIf
		Return
	EndIf
	If (a_option == oidOwnTitle || a_option == oidOwnPron) && a_index >= 0
		If a_option == oidOwnTitle
			Deals.OwnerTitleSetting = a_index
			Deals.SyncOwnerTitle()
		Else
			Deals.OwnerPronounSetting = a_index
		EndIf
		SetMenuOptionValue(a_option, OwnerChoiceName(a_index, a_option == oidOwnTitle))
		Return
	EndIf
	If a_option == oidJailChoose
		If a_index >= 0
			JailChoose = a_index
			ForcePageReset()
		EndIf
		Return
	EndIf
	If a_option == oidLeashStyle
		If a_index >= 0 && a_index <= 2
			Deals.ChainStyle = a_index
			SetMenuOptionValue(a_option, Deals.ChainStyleName(a_index))
		EndIf
		Return
	EndIf
	If a_option == oidDbKennel
		If a_index >= 0
			kennelPick = a_index
			PendingAction = 11
			SetMenuOptionValue(a_option, "Close the menu")
		EndIf
		Return
	EndIf
	If a_option == oidArEvent
		If a_index >= 0
			arEventIndex = a_index
		EndIf
		ForcePageReset()
		Return
	EndIf
	If a_option == oidPick && MenuActors && a_index >= 0 && a_index < MenuActors.Length
		If Choose(MenuActors[a_index])
			StartPending = True
			ShowMessage(NameOf(MenuActors[a_index]) + " is now Petplay's spouse. Mothra's Petplay will look for them when you close this menu - be near them.", False)
		EndIf
		ForcePageReset()
	EndIf
EndEvent

Event OnOptionSelect(Int a_option)
	If EvSelect(a_option)
		Return
	EndIf
	If DealsSelect(a_option) || ArousalSelect(a_option) || DebugSelect(a_option) || RegistrationSelect(a_option)
		Return
	EndIf
	If a_option == oidLawsOn
		Deals.LawsOn = !Deals.LawsOn
		SetToggleOptionValue(a_option, Deals.LawsOn)
		Return
	EndIf
	If JailSelect(a_option)
		Return
	EndIf
	If a_option == oidPDrop
		OwnerQ().PunishDropRank = !OwnerQ().PunishDropRank
		SetToggleOptionValue(a_option, OwnerQ().PunishDropRank)
		Return
	ElseIf a_option == oidPGold
		OwnerQ().PunishTakeGold = !OwnerQ().PunishTakeGold
		ForcePageReset()
		Return
	EndIf
	If a_option == oidLeashUse
		Deals.UseChainLeash = !Deals.UseChainLeash
		SetToggleOptionValue(a_option, Deals.UseChainLeash)
		SetOptionFlags(oidLeashStyle, FlagIf(Deals.UseChainLeash))
		Return
	EndIf
	If a_option == oidClear
		ClearChoice()
		ForcePageReset()
	ElseIf a_option == oidStart
		StartPending = True
		ShowMessage("Mothra's Petplay will look for its spouse when you close this menu. Be near them.", False)
	EndIf
EndEvent

Event OnOptionKeyMapChange(Int a_option, Int a_keyCode, String a_conflictControl, String a_conflictName)
	If a_option == oidKey
		If ChooseKey > 0
			UnregisterForKey(ChooseKey)
		EndIf
		ChooseKey = a_keyCode
		If ChooseKey > 0
			RegisterForKey(ChooseKey)
		EndIf
		SetKeyMapOptionValue(a_option, a_keyCode)
	EndIf
EndEvent

Event OnOptionHighlight(Int a_option)
	If EvHighlight(a_option)
		Return
	EndIf
	If DealsHighlight(a_option) || ArousalHighlight(a_option) || DebugHighlight(a_option) || RegistrationHighlight(a_option)
		Return
	EndIf
	If JailHighlight(a_option)
		Return
	EndIf
	Int lc = LawIndex(a_option)
	If lc >= 0
		If lc < 7
			SetInfoText("Pet law: bounty added to the hold's crime gold when a guard sees you doing this in a hold where you are a Pet. 0 = allowed. Each crime counts at most once every 2 game hours.")
		Else
			SetInfoText("Person law: bounty added to the hold's crime gold when a guard sees you doing this in a hold where you are a Person. 0 = allowed. Each crime counts at most once every 2 game hours.")
		EndIf
		Return
	ElseIf a_option == oidLawsOn
		SetInfoText("Petplay's laws in the nine hold capitals: guards add a bounty (vanilla crime gold) when they see you break them. Not while a Mothra's Petplay / Pet Project event or a SexLab scene of an event is running, not in player homes, not during fights, and not for nudity while a deal makes you go naked.")
		Return
	EndIf
	If a_option == oidLeashUse
		SetInfoText("Whenever Mothra's Petplay or Pet Project puts you on a leash (A Day in the City, Time in the Kennel, scenes where you follow your spouse), a real chain runs from their hand to your neck and LeashFramework does the pulling. Off: Pet Project's invisible leash. Taken off during fights.")
	ElseIf a_option == oidLeashStyle
		SetInfoText("Chain length. Longer chains give you more slack before you're pulled.")
	ElseIf a_option == oidSpouse
		SetInfoText("Who Mothra's Petplay currently has as your spouse. 'None' means it hasn't found one yet.")
	ElseIf a_option == oidQuest
		SetInfoText("Petplay's main quest. 'Waiting for offer' means your spouse should come and talk to you in a player home.")
	ElseIf a_option == oidFound
		SetInfoText("Whether Petplay's own check has found the spouse. It checks once a day by itself.")
	ElseIf a_option == oidMaras
		SetInfoText("How many spouses MARAS has as married.")
	ElseIf a_option == oidChosen
		SetInfoText("If you choose someone, only they count. Otherwise your spouse (vanilla or MARAS) is used.")
	ElseIf a_option == oidPick
		SetInfoText("Choose one of your MARAS spouses. Can't be changed after you've accepted the offer.")
	ElseIf a_option == oidKey
		SetInfoText("Look at any NPC and press this key to make them Petplay's spouse - married or not.")
	ElseIf a_option == oidClear
		SetInfoText("Go back to letting Mothra's Petplay use your spouse (vanilla or MARAS).")
	ElseIf a_option == oidStart
		SetInfoText("Make Mothra's Petplay look for its spouse now instead of waiting up to a day. Stand near them.")
	EndIf
EndEvent

; ---------------------------------------------------------------------------
; Deals page
; ---------------------------------------------------------------------------
Int[] dealOID
Int oidTrigHome = -2
Int oidTrigCity = -2
Int oidTrigOther = -2
Int oidTrigPoll = -2
Int oidWeight = -2
Int oidArTalk = -2
Int oidSell = -2
Int oidSkinnyH = -2
Int oidFatH = -2
Int oidArH = -2
Int oidMaxDeals
Int oidPunish
Int oidEndAll

Function DealsPage()
	Deals.Setup()
	dealOID = Utility.CreateIntArray(Deals.NUM_DEALS + 1, -1)
	AddHeaderOption("Deals")
	oidMaxDeals = AddSliderOption("Deals at the same time", Deals.MaxActive, "{0}")
	AddEmptyOption()
	AddHeaderOption("Active deals")
	Int i = 0
	Int shown = 0
	While i < Deals.MAX_SLOTS
		Int id = Deals.SlotDeal(i)
		If id > 0
			AddTextOption(Deals.DealName(id), Deals.SlotText(i), OPTION_FLAG_DISABLED)
			shown += 1
		EndIf
		i += 1
	EndWhile
	If shown == 0
		AddTextOption("None", "", OPTION_FLAG_DISABLED)
	EndIf
	String punish = "No"
	If Deals.PunishPending
		punish = "Yes - any moment now"
	EndIf
	oidPunish = AddTextOption("Punishment waiting", punish)
	oidEndAll = AddTextOption("End all deals now", "End")
	AddEmptyOption()
	AddHeaderOption("Chance of a deal")
	oidTrigHome = AddSliderOption("Entering a home", Deals.ChanceHome, "{0}%")
	oidTrigCity = AddSliderOption("Entering a city or town", Deals.ChanceCity, "{0}%")
	oidTrigOther = AddSliderOption("Entering any other location", Deals.ChanceOther, "{0}%")
	oidTrigPoll = AddSliderOption("Every game hour, anywhere", Deals.ChancePoll, "{0}%")
	oidSell = AddSliderOption("Carry your weight: clients", Deals.SellTarget, "{0}")
	AddEmptyOption()
	AddHeaderOption("Body weight")
	oidWeight = AddToggleOption("Spouse comments on your weight", Deals.WeightTalks)
	oidSkinnyH = AddSliderOption("Skinny: food at most every", Deals.SkinnyHours, "{0} h")
	oidFatH = AddSliderOption("Fat: food taken at most every", Deals.FatHours, "{0} h")
	oidArTalk = AddToggleOption("Spouse reacts to your arousal", Deals.ArousalTalks)
	oidArH = AddSliderOption("Arousal talk at most every", Deals.ArousalHours, "{0} h")

	SetCursorPosition(1)
	AddHeaderOption("How often each deal comes up (0 = never)")
	Int id2 = 1
	While id2 <= Deals.NUM_DEALS
		String req = Deals.MissingRequirement(id2)
		If id2 == 21
			; crawl deal removed
		ElseIf req != ""
			dealOID[id2] = AddSliderOption(Deals.DealName(id2), 0, "{0}", OPTION_FLAG_DISABLED)
		Else
			dealOID[id2] = AddSliderOption(Deals.DealName(id2), Deals.DealWeight[id2], "{0}")
		EndIf
		id2 += 1
	EndWhile
EndFunction

Int Function DealIndex(Int a_option)
	If !dealOID
		Return -1
	EndIf
	Return dealOID.Find(a_option)
EndFunction

Bool Function DealsSelect(Int a_option)
	If a_option == oidPunish && Deals.PunishPending
		Deals.PunishPending = False
		SetTextOptionValue(a_option, "No")
		Return True
	ElseIf a_option == oidWeight
		Deals.WeightTalks = !Deals.WeightTalks
		SetToggleOptionValue(a_option, Deals.WeightTalks)
		Return True
	ElseIf a_option == oidArTalk
		Deals.ArousalTalks = !Deals.ArousalTalks
		SetToggleOptionValue(a_option, Deals.ArousalTalks)
		Return True
	ElseIf a_option == oidEndAll
		If ShowMessage("End every active deal now? Devices are unlocked and nobody gets punished.", True)
			Deals.EndAllDeals()
			ForcePageReset()
		EndIf
		Return True
	EndIf
	Return False
EndFunction

Bool Function DealsHighlight(Int a_option)
	Int id = DealIndex(a_option)
	If id > 0
		String req = Deals.MissingRequirement(id)
		If req != ""
			SetInfoText(Deals.DealName(id) + ": " + req)
		Else
			SetInfoText(Deals.DealName(id) + ": how often it comes up compared to the others (50 = normal, 100 = twice as often, 0 = never). Heavy bondage deals (armbinder, elbowbinder, yoke, pet suit, straitjacket) pause other Mothra's Petplay events while worn.")
		EndIf
		Return True
	ElseIf a_option == oidMaxDeals
		SetInfoText("How many deals can run at the same time (up to 10). A new deal is only offered while there's room. When nothing else fits, your spouse falls back to a drink deal, or strips you naked for twelve hours.")
		Return True
	ElseIf a_option == oidPunish
		SetInfoText("You broke a deal: your owner punishes you as soon as nothing else is going on (Owner page: Punishments). Click to forgive it.")
		Return True
	ElseIf a_option == oidEndAll
		SetInfoText("Ends all deals immediately (for testing or if something got stuck).")
		Return True
	ElseIf a_option == oidArTalk
		SetInfoText("Arousal (SLO Aroused NG) below 10: 'It is time to spice up your life, my little dumb pet.' and your plug vibrates (with the pet plug on). 90-100: 'Aren't you a horny little monster. Control yourself, slut.' and your plug teases you (pet plug on). How often: the slider below.")
		Return True
	ElseIf a_option == oidWeight
		SetInfoText("Body weight 0-20: your spouse gives you food. Body weight 80-100: they take all your food (favorited food is left alone). How often: the sliders below. Not a deal.")
		Return True
	ElseIf a_option == oidTrigHome || a_option == oidTrigCity || a_option == oidTrigOther || a_option == oidTrigPoll
		SetInfoText("Deals run on their own, next to Petplay's events: these are the chances that your spouse offers one (with your spouse nearby and no event running). 0 = never.")
		Return True
	ElseIf a_option == oidSell
		SetInfoText("Carry your weight: how many different people you have to sell yourself to (any SexLab scene with someone new who isn't your spouse counts).")
		Return True
	ElseIf a_option == oidSkinnyH || a_option == oidFatH || a_option == oidArH
		SetInfoText("Game hours between two of these talks.")
		Return True
	EndIf
	Return False
EndFunction

Event OnOptionSliderOpen(Int a_option)
	If EvSliderOpen(a_option)
		Return
	EndIf
	If ArousalSliderOpen(a_option) || DealsSliderOpen(a_option)
		Return
	EndIf
	If JailSliderOpen(a_option)
		Return
	EndIf
	Int lc = LawIndex(a_option)
	If lc >= 0
		Deals.SetupLaws()
		If lc < 7
			SetSliderDialogStartValue(Deals.PetBounty[lc])
		Else
			SetSliderDialogStartValue(Deals.PersonBounty[lc - 7])
		EndIf
		SetSliderDialogDefaultValue(0)
		SetSliderDialogRange(0, 1000)
		SetSliderDialogInterval(10)
		Return
	EndIf
	If a_option == oidJarlHours
		SetSliderDialogStartValue(Deals.JarlSlot().Hrs())
		SetSliderDialogDefaultValue(4)
		SetSliderDialogRange(1, 12)
		SetSliderDialogInterval(1)
		Return
	EndIf
	If a_option == oidJarlChance
		SetSliderDialogStartValue(Deals.JarlSlot().JarlChance)
		SetSliderDialogDefaultValue(30)
		SetSliderDialogRange(0, 100)
		SetSliderDialogInterval(5)
		Return
	EndIf
	Int dealId = DealIndex(a_option)
	If dealId > 0
		SetSliderDialogStartValue(Deals.DealWeight[dealId])
		SetSliderDialogDefaultValue(Deals.DefaultWeight(dealId))
		SetSliderDialogRange(0, 100)
		SetSliderDialogInterval(5)
		Return
	EndIf
	If a_option == oidMaxDeals
		SetSliderDialogStartValue(Deals.MaxActive)
		SetSliderDialogDefaultValue(10)
		SetSliderDialogRange(1, 10)
		SetSliderDialogInterval(1)
	EndIf
EndEvent

Event OnOptionSliderAccept(Int a_option, Float a_value)
	If EvSliderAccept(a_option, a_value)
		Return
	EndIf
	If ArousalSliderAccept(a_option, a_value) || DealsSliderAccept(a_option, a_value)
		Return
	EndIf
	If JailSliderAccept(a_option, a_value)
		Return
	EndIf
	Int lc = LawIndex(a_option)
	If lc >= 0
		If lc < 7
			Deals.PetBounty[lc] = a_value as Int
		Else
			Deals.PersonBounty[lc - 7] = a_value as Int
		EndIf
		SetSliderOptionValue(a_option, a_value, BountyFmt(a_value as Int))
		Return
	EndIf
	If a_option == oidJarlHours
		Deals.JarlSlot().ObserveHours = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0} h")
		Return
	EndIf
	If a_option == oidJarlChance
		Deals.JarlSlot().JarlChance = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}%")
		Return
	EndIf
	Int dealId = DealIndex(a_option)
	If dealId > 0
		Deals.DealWeight[dealId] = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}")
		Return
	EndIf
	If a_option == oidMaxDeals
		Deals.MaxActive = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}")
	EndIf
EndEvent

; ---------------------------------------------------------------------------
; Arousal page (SLO Aroused NG)
; ---------------------------------------------------------------------------
Int oidArEvent = -2
Int oidArMinPet = -2
Int oidArMaxPet = -2
Int oidArMinSpouse = -2
Int oidArClear = -2
Int arEventIndex = 0

String[] Function EventNames()
	pp_eventManager em = (PPLibQuest as pp_lib).em
	Int n = 0
	While em.eventList && n < em.eventList.Length && em.eventList[n]
		n += 1
	EndWhile
	If n == 0
		String[] none1 = new String[1]
		none1[0] = "(no events registered yet)"
		Return none1
	EndIf
	String[] names = Utility.CreateStringArray(n)
	Int i = 0
	While i < n
		names[i] = em.eventList[i].eventName
		i += 1
	EndWhile
	Return names
EndFunction

String Function ArEvent()
	String[] names = EventNames()
	If arEventIndex >= names.Length
		arEventIndex = 0
	EndIf
	Return names[arEventIndex]
EndFunction

Int Function ArGet(String what, String ev, Int def)
	Return StorageUtil.GetIntValue(None, "pc_arousal_" + what + "_" + ev, def)
EndFunction

Function ArSet(String what, String ev, Int v, Int def)
	If v == def
		StorageUtil.UnsetIntValue(None, "pc_arousal_" + what + "_" + ev)
	Else
		StorageUtil.SetIntValue(None, "pc_arousal_" + what + "_" + ev, v)
	EndIf
EndFunction


Function ArousalMenuOpen()
	SetMenuDialogOptions(EventNames())
	SetMenuDialogStartIndex(arEventIndex)
	SetMenuDialogDefaultIndex(0)
EndFunction

Bool Function ArousalSliderOpen(Int a_option)
	String ev = ArEvent()
	Float cur = -1.0
	Float def = 0.0
	If a_option == oidArMinPet
		cur = ArGet("minPet", ev, 0)
	ElseIf a_option == oidArMaxPet
		cur = ArGet("maxPet", ev, 100)
		def = 100.0
	ElseIf a_option == oidArMinSpouse
		cur = ArGet("minSpouse", ev, 0)
	Else
		Return False
	EndIf
	SetSliderDialogStartValue(cur)
	SetSliderDialogDefaultValue(def)
	SetSliderDialogRange(0, 100)
	SetSliderDialogInterval(5)
	Return True
EndFunction

Bool Function ArousalSliderAccept(Int a_option, Float a_value)
	String ev = ArEvent()
	Int v = a_value as Int
	If a_option == oidArMinPet
		ArSet("minPet", ev, v, 0)
	ElseIf a_option == oidArMaxPet
		ArSet("maxPet", ev, v, 100)
	ElseIf a_option == oidArMinSpouse
		ArSet("minSpouse", ev, v, 0)
	Else
		Return False
	EndIf
	SetSliderOptionValue(a_option, a_value, "{0}")
	Return True
EndFunction

Bool Function ArousalSelect(Int a_option)
	If a_option == oidArClear
		String ev = ArEvent()
		ArSet("minPet", ev, 0, 0)
		ArSet("maxPet", ev, 100, 100)
		ArSet("minSpouse", ev, 0, 0)
		ForcePageReset()
		Return True
	EndIf
	Return False
EndFunction

Bool Function ArousalHighlight(Int a_option)
	If a_option == oidArEvent
		SetInfoText("Pick an event (the same list as Petplay's events page) to give it arousal limits.")
	ElseIf a_option == oidArMinPet || a_option == oidArMaxPet
		SetInfoText("The event only starts while your SLO Aroused arousal is in this range. 0 and 100 = no limit.")
	ElseIf a_option == oidArMinSpouse
		SetInfoText("The event only starts while your spouse's arousal is at least this. 0 = no limit.")
	ElseIf a_option == oidArClear
		SetInfoText("Back to no arousal limits for this event.")
	Else
		Return False
	EndIf
	Return True
EndFunction

; ---------------------------------------------------------------------------
; Debug page
; ---------------------------------------------------------------------------
Int oidDbPause = -2
Int oidDbRemovePC = -2
Int oidDbRemoveAll = -2
Int oidDbFree = -2
Int oidDbSpouseAI = -2
Int oidDbCooldown = -2
Int oidDbRestart = -2
Int oidDbOffer = -2
Int oidDbWhy = -2
Int oidDbRepair = -2
Int oidDbStuck = -2
Int oidDbMood = -2
Int oidDbKennel = -2
Int oidDbSkipOffer = -2
Int oidLeashUse = -2
Int oidJarlChance = -2
Int oidJarlHours = -2
Int oidJarlSkip = -2
Int oidJarlText = -2
Int oidJarlStory = -2
Int oidJarlStart = -2
Int[] jarlOID
Int oidLeashStyle = -2
Int kennelPick = 0
Int Property PendingAction = 0 Auto Hidden

Function DebugPage()
	pp_lib lib = PPLibQuest as pp_lib
	pp_eventManager em = lib.em
	AddHeaderOption("Pause")
	oidDbPause = AddToggleOption("Pause Mothra's Petplay", Deals.Paused)
	oidDbLog = AddMenuOption("Pet Project log level", lib.config.LogLevelNames()[lib.logLevel])
	AddEmptyOption()
	AddHeaderOption("Devices (run when you close the menu)")
	oidDbRemovePC = AddTextOption("Remove Mothra's Petplay devices", "Remove")
	oidDbRemoveAll = AddTextOption("Unlock every other DD device", "Unlock")
	AddEmptyOption()
	AddHeaderOption("Fixes (run when you close the menu)")
	oidDbFree = AddTextOption("Free me (controls, AI, furniture)", "Free")
	oidDbSpouseAI = AddTextOption("Reset spouse AI packages", "Reset")
	oidDbCooldown = AddTextOption("Reset event cooldowns", "Reset")
	oidDbRestart = AddTextOption("Restart the event system", "Restart")
	oidDbRepair = AddTextOption("Repair spouse links", "Repair")
	oidDbStuck = AddTextOption("Clear stuck event", "Clear")
	oidDbMood = AddTextOption("Check weight / arousal now", "Check")
	oidDbOffer = AddTextOption("Offer a deal now", "Offer")
	oidDbKennel = AddMenuOption("Start Time in the Kennel", "Choose")
	oidDbPillory = AddTextOption("Start Time in the Pillory (here)", "Start")
	oidDbDrink = AddTextOption("Start I Need a Drink (here)", "Start")
	oidDbWalk = AddTextOption("Start Walkies (here)", "Start")
	oidDbPQTarget = AddTextOption("Pet quest: pick a new person", "Pick", FlagIf(PQ().Active()))
	oidDbPQAbandon = AddTextOption("Pet quest: abandon", "Abandon", FlagIf(PQ().Active()))
	oidDbSkipOffer = AddTextOption("Skip the offer (stage 10 -> 200)", "Skip", FlagIf(PPMarriageQuest.IsRunning() && PPMarriageQuest.GetStage() < 200))

	SetCursorPosition(1)
	AddHeaderOption("Status")
	AddTextOption("Mothra's Petplay version", PCVersion(), OPTION_FLAG_DISABLED)
	oidSpouse = AddTextOption("Spouse", NameOf(PPSpouse()), OPTION_FLAG_DISABLED)
	oidQuest = AddTextOption("Marriage quest", QuestText(), OPTION_FLAG_DISABLED)
	String found = "No"
	If lib.marriageStarted
		found = "Yes"
	EndIf
	oidFound = AddTextOption("Spouse found", found, OPTION_FLAG_DISABLED)
	If MarasInstalled()
		oidMaras = AddTextOption("MARAS spouses", MarasCount(), OPTION_FLAG_DISABLED)
	Else
		oidMaras = AddTextOption("MARAS spouses", "MARAS not installed", OPTION_FLAG_DISABLED)
	EndIf

	AddTextOption("Paused", Deals.Paused, OPTION_FLAG_DISABLED)
	AddTextOption("Events suspended", em.suspended, OPTION_FLAG_DISABLED)
	If em.eventRunning
		Float hrs = Deals.RunningEventHours()
		String ht = ""
		If hrs >= 0.0
			ht = " (" + (Math.Floor(hrs) as String) + " h)"
		EndIf
		AddTextOption("Event running", Deals.RunningEventName() + ht, OPTION_FLAG_DISABLED)
	Else
		AddTextOption("Event running", "none", OPTION_FLAG_DISABLED)
	EndIf
	AddTextOption("Current event id", em.currentEvent, OPTION_FLAG_DISABLED)
	AddTextOption("An event can start", em.canStartEvent, OPTION_FLAG_DISABLED)
	AddTextOption("Spouse nearby", em.spouse && em.isSpouseNearby(), OPTION_FLAG_DISABLED)
	AddTextOption("Active deals", Deals.ActiveCount() + " of " + Deals.MaxActive, OPTION_FLAG_DISABLED)
	String why = Deals.WhyNoDeal(True)
	If why == ""
		why = "ready (waits for a trigger + chance)"
	EndIf
	oidDbWhy = AddTextOption("Deals", why, OPTION_FLAG_DISABLED)
	AddTextOption("Deal talk waiting", Deals.pc_DealTalkMode.GetValueInt(), OPTION_FLAG_DISABLED)
	AddTextOption("Body weight", Deals.WeightStatus(), OPTION_FLAG_DISABLED)
	AddTextOption("Your arousal", Deals.ArousalStatus(), OPTION_FLAG_DISABLED)
	String moodWhy = Deals.WhyNoMoodTalk()
	If moodWhy == ""
		moodWhy = "ready"
	EndIf
	AddTextOption("Weight/arousal talks", moodWhy, OPTION_FLAG_DISABLED)
	String pk = "ok"
	If Deals.PackageBlocked
		pk = "REPLACED by another mod - see README (MARAS)"
	EndIf
	AddTextOption("Spouse force greet package", pk, OPTION_FLAG_DISABLED)
	AddTextOption("Kennel event", Deals.KennelSlot().StatusText(), OPTION_FLAG_DISABLED)
	AddTextOption("Pillory event", Deals.PillorySlot().StatusText(), OPTION_FLAG_DISABLED)
	AddTextOption("Drink event", Deals.DrinkSlot().StatusText(), OPTION_FLAG_DISABLED)
	AddTextOption("Walkies", Deals.WalkSlot().StatusText(), OPTION_FLAG_DISABLED)
	AddTextOption("Pet quest", PQ().StatusText(), OPTION_FLAG_DISABLED)
	AddTextOption("Deal from location change", Deals.PendingOfferText(), OPTION_FLAG_DISABLED)
	If Deals.Jail()
		AddTextOption("Jail", Deals.Jail().StatusText(), OPTION_FLAG_DISABLED)
	EndIf
	AddTextOption("Jarl meeting", Deals.JarlSlot().StatusText(), OPTION_FLAG_DISABLED)
EndFunction

; ---------------------------------------------------------------------------
; Laws page: two columns of bounties - Pet holds and Person holds
; ---------------------------------------------------------------------------
Int[] lawPetOID
Int[] lawPersonOID
Int oidLawsOn = -2

String Function BountyFmt(Int b)
	If b <= 0
		Return "allowed"
	EndIf
	Return (b as String) + " gold"
EndFunction

Int Function LawIndex(Int a_option)
	If lawPetOID
		Int i = lawPetOID.Find(a_option)
		If i >= 0
			Return i
		EndIf
	EndIf
	If lawPersonOID
		Int k = lawPersonOID.Find(a_option)
		If k >= 0
			Return k + 7
		EndIf
	EndIf
	Return -1
EndFunction


; ---------------------------------------------------------------------------
; Jail page (template): what happens when you submit to a guard. Settings only for
; now - the jail system that uses them comes later.
; ---------------------------------------------------------------------------
Bool Property JailReplace = False Auto Hidden        ; replace the vanilla jail when you submit
Bool Property JailAllowVanilla = True Auto Hidden    ; keep the vanilla prison as an outcome
Bool Property JailAllowPillory = True Auto Hidden    ; time in the town's pillory
Bool Property JailAllowWhore = False Auto Hidden     ; sold to the town as its public whore (Public Whore)
Int Property JailChoose = 0 Auto Hidden              ; 0 ask me, 1 by bounty, 2 random
Float Property JailHoursPer100 = 1.0 Auto Hidden     ; pillory hours per 100 gold bounty
Float Property JailMaxHours = 24.0 Auto Hidden       ; pillory cap
Int Property JailWhoreAt = 1000 Auto Hidden          ; by bounty: from this bounty on - public whore
Int Property JailPrisonAt = 3000 Auto Hidden         ; by bounty: from this bounty on - vanilla prison

Int oidJailOn = -2
Int[] oidTone
Int oidBond = -2
Int oidStartF = -2
Int oidStartS = -2
Int oidBoost = -2
Int oidPDrop = -2
Int oidPLoss = -2
Int oidPGold = -2
Int oidPPct = -2
Int oidPMin = -2
Int oidPMax = -2

pc_Owner Function OwnerQ()
	Return Game.GetFormFromFile(0x00199C27, "MothrasPetplay.esp") as pc_Owner
EndFunction

Int Function ToneIndex(Int a_option)
	If !oidTone
		Return -1
	EndIf
	Return oidTone.Find(a_option)
EndFunction

String Function MaxGoldFmt(Int v)
	If v <= 0
		Return "no cap"
	EndIf
	Return "{0} gold"
EndFunction

Int oidLFame = -2
Int oidLTravel = -2
Int oidLCollar = -2
Int oidLEars = -2
Int oidLTail = -2
Int oidLWornEars = -2
Int oidLRwReset = -2
Int oidLPlug = -2
Int oidLBelt = -2
Int oidLCuffs = -2
Int oidLSolOn = -2
Int oidLSolChance = -2
Int oidLSolMin = -2
Int oidLSolMax = -2
Int oidLSolXP = -2
Int oidLWornTail = -2
Int oidLToll = -2

; ---- pet ears & tail (any armor; GR Inari EarsTails listed when installed) ----
Int Function GearSlotMask(Int slot)
	If slot == 1
		Return 0x00000400    ; body slot 40 - tails
	EndIf
	Return 0x00002000        ; body slot 43 - ears
EndFunction

String Function GearName(Armor a)
	If !a
		Return "None"
	EndIf
	Return a.GetName()
EndFunction


; click: lock whatever ears (slot 43) or tail (slot 40) you have on - any mod
Function LockWorn(Int slot)
	Actor pl = Game.GetPlayer()
	Armor a = pl.GetWornForm(GearSlotMask(slot)) as Armor
	String what = "ears (body slot 43)"
	If slot == 1
		what = "tail (body slot 40)"
	EndIf
	If !a
		ShowMessage("You aren't wearing any " + what + " right now. Put them on, then click this again.", False)
		Return
	EndIf
	Keyword kw = Keyword.GetKeyword("zad_Lockable")
	If kw && a.HasKeyword(kw)
		ShowMessage(a.GetName() + " is a Devious Device - it already locks itself.", False)
		Return
	EndIf
	Deals.SetPetGear(slot, a)
	ShowMessage("Your " + what + ": " + a.GetName() + ". Your owner will lock it on when you close the menu.", False)
	ForcePageReset()
EndFunction

Function GearMenuAccept(Int a_option, Int slot, Int idx)
	If idx < 0
		Return
	EndIf
	Armor a = None
	If idx >= 1
		If slot == 1
			a = pc_Inari.Tail()
		Else
			a = pc_Inari.Ears()
		EndIf
		If !a
			ShowMessage("Mothra's Petplay couldn't load that piece from GR Inari EarsTails SMP.esp. Spawn it, wear it and click 'Lock the ... I'm wearing' instead.", False)
			Return
		EndIf
	EndIf
	Deals.SetPetGear(slot, a)
	SetMenuOptionValue(a_option, GearName(a))
EndFunction
Int oidLPee = -2
Int oidLPeeAt = -2
Int oidPeeBPet = -2
Int oidPeeBPerson = -2
Int oidLHang = -2
Int oidLWalkMin = -2
Int oidLWalkMax = -2
Int oidDbWalk = -2

String Function HungerName(Int t)
	String[] n = new String[6]
	n[0] = "Starving"
	n[1] = "Very Hungry"
	n[2] = "Hungry"
	n[3] = "Peckish"
	n[4] = "Fed"
	n[5] = "Stuffed"
	If t < 0 || t > 5
		Return "-"
	EndIf
	Return n[t]
EndFunction

String Function DrunkName(Int t)
	String[] n = new String[4]
	n[0] = "Sober"
	n[1] = "Tipsy"
	n[2] = "Drunk"
	n[3] = "Wasted"
	If t < 0 || t > 3
		Return "-"
	EndIf
	Return n[t]
EndFunction

Function OwnerPage()
	pc_Owner ow = OwnerQ()
	ow.SetupTones()
	oidTone = Utility.CreateIntArray(5, -2)
	AddHeaderOption("Your owner")
	AddTextOption("Owner", ow.OwnerName(), OPTION_FLAG_DISABLED)
	If ow.HasOwner()
		AddTextOption("Rank", ow.RankName(ow.Rank()), OPTION_FLAG_DISABLED)
		oidBond = AddSliderOption("Bond", ow.Bond, "{0}")
		AddTextOption("Tone now", ow.ToneName(ow.ChosenTone()), OPTION_FLAG_DISABLED)
		AddTextOption("Spouse too", ow.IsSpouse(ow.Owner()), OPTION_FLAG_DISABLED)
	Else
		AddTextOption("", "Ask a follower or spouse:", OPTION_FLAG_DISABLED)
		AddTextOption("", "\"Would you, perhaps, be my owner?\"", OPTION_FLAG_DISABLED)
	EndIf
	AddEmptyOption()
	AddHeaderOption("Choose the owner (or ask them in dialogue)")
	String chosenText = "Your spouse"
	If MarasInstalled()
		chosenText = "Any spouse (vanilla or MARAS)"
	EndIf
	If ChosenActor
		chosenText = NameOf(ChosenActor)
	EndIf
	oidChosen = AddTextOption("Chosen", chosenText, OPTION_FLAG_DISABLED)
	oidPick = AddMenuOption("Pick a MARAS spouse", "Choose", FlagIf(!PPAccepted() && MarasInstalled()))
	oidKey = AddKeyMapOption("Hotkey: NPC under crosshair", ChooseKey, OPTION_FLAG_WITH_UNMAP)
	oidClear = AddTextOption("Clear choice", "Clear", FlagIf(ChosenActor != None && !PPAccepted()))
	oidStart = AddTextOption("Start Mothra's Petplay now", "Start", FlagIf(!(PPMarriageQuest.IsRunning() && PPSpouse())))
	AddEmptyOption()
	AddHeaderOption("Leash")
	If Deals.LeashFrameworkInstalled()
		oidLeashUse = AddToggleOption("Visible chain (LeashFramework)", Deals.UseChainLeash)
		oidLeashStyle = AddMenuOption("Chain", Deals.ChainStyleName(Deals.ChainStyle), FlagIf(Deals.UseChainLeash))
	Else
		AddTextOption("Visible chain", "LeashFramework not installed", OPTION_FLAG_DISABLED)
	EndIf

	SetCursorPosition(1)
	AddHeaderOption("Default Pet Gear")
	AddTextOption("Collar", "always on", OPTION_FLAG_DISABLED)
	oidLCuffs = AddToggleOption("Arm and leg cuffs", Deals.PetCuffs)
	oidLBelt = AddToggleOption("Chastity belt", Deals.ChastityBelt)
	oidLPlug = AddToggleOption("Plug (vibrations, shocks)", Deals.PetPlug)
	oidLEars = AddTextOption("Ears: " + GearName(Deals.PetEars), "Lock worn")
	oidLWornEars = AddTextOption("    unlock the ears", "Unlock", FlagIf(Deals.PetEars != None))
	oidLTail = AddTextOption("Tail: " + GearName(Deals.PetTail), "Lock worn")
	oidLWornTail = AddTextOption("    unlock the tail", "Unlock", FlagIf(Deals.PetTail != None))
	AddTextOption("Ears / tail: spawn them yourself,", "", OPTION_FLAG_DISABLED)
	AddTextOption("  put them on, click Lock worn", "", OPTION_FLAG_DISABLED)
	oidLCollar = AddToggleOption("Owner puts collar, ears & tail back on", Deals.RecollarOn)
	AddEmptyOption()
	StylesSection()
EndFunction

Function RelationshipPage()
	pc_Owner ow = OwnerQ()
	ow.SetupTones()
	oidTone = Utility.CreateIntArray(5, -2)
	AddHeaderOption("Tone for each rank")
	Int r = 0
	While r < 5
		oidTone[r] = AddMenuOption(ow.RankName(r), ow.ToneName(ow.ToneForRank[r]))
		r += 1
	EndWhile
	AddEmptyOption()
	AddHeaderOption("Starting bond")
	oidStartF = AddSliderOption("A follower", ow.FollowerStartBond, "{0}")
	oidStartS = AddSliderOption("A spouse", ow.SpouseStartBond, "{0}")
	oidBoost = AddSliderOption("Follower-owner marries you", ow.MarriageBoost, "+{0}")
	AddEmptyOption()
	AddHeaderOption("Event talks")
	oidTextTalk = AddToggleOption("As story boxes", Deals.TextBoxTalks)
	oidOwnTitle = AddMenuOption("You call your spouse", OwnerChoiceName(Deals.OwnerTitleSetting, True))
	oidOwnPron = AddMenuOption("Your spouse is", OwnerChoiceName(Deals.OwnerPronounSetting, False))
	AddEmptyOption()
	AddHeaderOption("Playmates nearby (coming)")
	Actor[] pm = ow.PlaymatesNearby()
	If pm.Length == 0
		AddTextOption("", "none", OPTION_FLAG_DISABLED)
	EndIf
	Int k = 0
	While k < pm.Length && k < 8
		AddTextOption(pm[k].GetDisplayName(), "fondness " + (ow.Fondness(pm[k]) as Int), OPTION_FLAG_DISABLED)
		k += 1
	EndWhile

	SetCursorPosition(1)
	ow.PunishDefaults()
	AddHeaderOption("Punishments")
	oidPDrop = AddToggleOption("Drop a whole bond rank", ow.PunishDropRank)
	oidPLoss = AddSliderOption("Bond lost (at least)", ow.PunishBondLoss, "{0}")
	oidPGold = AddToggleOption("Owner takes gold as compensation", ow.PunishTakeGold)
	Int gf = FlagIf(ow.PunishTakeGold)
	oidPPct = AddSliderOption("Share of your gold", ow.PunishGoldPct, "{0}%", gf)
	oidPMin = AddSliderOption("At least", ow.PunishGoldMin, "{0} gold", gf)
	oidPMax = AddSliderOption("At most", ow.PunishGoldMax, MaxGoldFmt(ow.PunishGoldMax), gf)
	AddTextOption("Right now that would be", ow.PunishGoldFor(Game.GetPlayer().GetGoldAmount()) + " gold", OPTION_FLAG_DISABLED)
	AddTextOption("Punishments so far", ow.PunishCount, OPTION_FLAG_DISABLED)
	AddTextOption("Gold taken so far", ow.PunishGoldTaken, OPTION_FLAG_DISABLED)
	AddTextOption("Last offense", StorageUtil.GetStringValue(None, "pc_lastOffense", "-"), OPTION_FLAG_DISABLED)
	MarriageSection()
EndFunction

Function LawsJailPage()
	Deals.SetupLaws()
	ppc_customEvent09 j = Deals.JarlSlot()
	lawPetOID = Utility.CreateIntArray(7, -2)
	lawPersonOID = Utility.CreateIntArray(7, -2)
	Int here = j.HoldHere()
	Bool pno = pc_PNO.Installed()
	Bool pw = ModLoaded("Public Whore.esp")
	AddHeaderOption("Laws for a Pet")
	Int c = 0
	While c < 7
		lawPetOID[c] = AddSliderOption(Deals.CrimeName(c, True), Deals.PetBounty[c], BountyFmt(Deals.PetBounty[c]))
		c += 1
	EndWhile
	oidPeeBPet = AddSliderOption("Relieving yourself in public", Deals.PeeBountyPet, BountyFmt(Deals.PeeBountyPet), FlagIf(pno))
	AddEmptyOption()
	oidLawsOn = AddToggleOption("Laws enforced by guards", Deals.LawsOn)
	AddEmptyOption()
	AddHeaderOption("Which laws apply where")
	Int i = 0
	While i < j.NUM_HOLDS
		String t = j.LawsLabel(i)
		If i == here
			t = t + "  (you are here)"
		EndIf
		AddTextOption(j.HoldName(i), t, OPTION_FLAG_DISABLED)
		i += 1
	EndWhile
	AddEmptyOption()
	AddHeaderOption("Submitting to a guard")
	oidJailOn = AddToggleOption("Replace the vanilla jail", JailReplace)
	oidJailChoose = AddMenuOption("Outcome is chosen", JailChooseName(JailChoose), FlagIf(JailReplace))
	AddEmptyOption()
	AddHeaderOption("Possible outcomes")
	oidJailVanilla = AddToggleOption("Vanilla prison", JailAllowVanilla, FlagIf(JailReplace))
	oidJailPillory = AddToggleOption("Time in the pillory", JailAllowPillory, FlagIf(JailReplace))
	oidJailWhore = AddToggleOption("Sold as the town's public whore", JailAllowWhore && pw, FlagIf(JailReplace && pw))
	If !pw
		AddTextOption("", "needs Public Whore", OPTION_FLAG_DISABLED)
	EndIf
	SetCursorPosition(1)
	AddHeaderOption("Laws for a Person")
	c = 0
	While c < 7
		lawPersonOID[c] = AddSliderOption(Deals.CrimeName(c, False), Deals.PersonBounty[c], BountyFmt(Deals.PersonBounty[c]))
		c += 1
	EndWhile
	oidPeeBPerson = AddSliderOption("Relieving yourself in public", Deals.PeeBountyPerson, BountyFmt(Deals.PeeBountyPerson), FlagIf(pno))
	If pno && pc_PNO.CrimeLevel() > 0
		AddTextOption("Private Needs' own crime is ON", "turn it off in its MCM", OPTION_FLAG_DISABLED)
	EndIf
	AddEmptyOption()
	String now = "outside the hold capitals - no Mothra's Petplay laws"
	If here >= 0
		now = j.HoldName(here) + ": " + j.LawsLabel(here)
	EndIf
	AddTextOption("Now", now, OPTION_FLAG_DISABLED)
	AddEmptyOption()
	AddHeaderOption("Guards")
	oidLawInterval = AddSliderOption("Guards check every", Deals.LawInterval, "{0} s")
	oidLawWarn = AddToggleOption("Warning before the bounty", Deals.LawWarn)
	AddEmptyOption()
	AddHeaderOption("Jail: pillory")
	oidJailHours = AddSliderOption("Hours per 100 gold bounty", JailHoursPer100, "{1} h", FlagIf(JailReplace && JailAllowPillory))
	oidJailMaxHours = AddSliderOption("At most", JailMaxHours, "{0} h", FlagIf(JailReplace && JailAllowPillory))
	AddEmptyOption()
	AddHeaderOption("Chosen by bounty")
	oidJailWhoreAt = AddSliderOption("Public whore from", JailWhoreAt, "{0} gold", FlagIf(JailReplace && JailChoose == 1))
	oidJailPrisonAt = AddSliderOption("Vanilla prison from", JailPrisonAt, "{0} gold", FlagIf(JailReplace && JailChoose == 1))
	AddTextOption("Below both", "the pillory", OPTION_FLAG_DISABLED)
	AddEmptyOption()
	pc_Jail jl = Deals.Jail()
	If jl
		AddTextOption("Status", jl.StatusText(), OPTION_FLAG_DISABLED)
	EndIf
	AddTextOption("Turn yourself in", "talk to any guard", OPTION_FLAG_DISABLED)
EndFunction

Function PetLifePage()
	ppc_customEvent06 wk = Deals.WalkSlot()
	AddHeaderOption("Pet Bowl")
	oidLFame = AddToggleOption("Pet Bowl in public: Submissive fame", Deals.PetBowlFame, FlagIf(pc_Fame.Installed()))
	AddEmptyOption()
	AddHeaderOption("Travel")
	oidLTravel = AddToggleOption("No fast travel on the leash / errands", Deals.LeashBlocksTravel)
	AddEmptyOption()
	AddHeaderOption("Walkies")
	oidLWalkMin = AddSliderOption("Walk at least", wk.MinHours, "{1} h")
	oidLWalkMax = AddSliderOption("Walk at most", wk.MaxHours, "{1} h")
	AddEmptyOption()
	AddHeaderOption("Solicitation")
	oidLSolOn = AddToggleOption("Allowed (ask your owner)", Deals.SolicitOn())
	oidLSolChance = AddSliderOption("Chance they say yes", Deals.SolicitChance, "{0}%")
	oidLSolMin = AddSliderOption("Gold at least", Deals.SolicitGoldMin, "{0}")
	oidLSolMax = AddSliderOption("Gold at most", Deals.SolicitGoldMax, "{0}")
	oidLSolXP = AddSliderOption("Speech XP when they say yes", Deals.SolicitXP, "{0}")
	AddTextOption("Asked / said yes", Deals.SolicitAsked + " / " + Deals.SolicitYes, OPTION_FLAG_DISABLED)
	AddTextOption("Earned", Deals.SolicitEarned + " gold", OPTION_FLAG_DISABLED)
	SetCursorPosition(1)
	AddHeaderOption("Rewards earned")
	AddTextOption("Times rewarded", Deals.RwCount, OPTION_FLAG_DISABLED)
	AddTextOption("Gold", Deals.RwGold + " gold", OPTION_FLAG_DISABLED)
	AddTextOption("Items", Deals.RwItems + " (worth " + Deals.RwItemValue + " gold)", OPTION_FLAG_DISABLED)
	AddTextOption("Pet Bowls", Deals.RwBowls, OPTION_FLAG_DISABLED)
	AddTextOption("Total value", (Deals.RwGold + Deals.RwItemValue) + " gold", OPTION_FLAG_DISABLED)
	Int rs = 0
	While rs < 7
		If Deals.RwSourceValue(rs) > 0
			AddTextOption("  from " + Deals.RwSourceName(rs), Deals.RwSourceValue(rs) + " gold", OPTION_FLAG_DISABLED)
		EndIf
		rs += 1
	EndWhile
	oidLRwReset = AddTextOption("Reset the reward counters", "Reset")
EndFunction

Bool Function LifeSelect(Int a_option)
	If a_option == oidLRwReset
		If ShowMessage("Reset all reward counters to zero?", True)
			Deals.ResetRewards()
			ForcePageReset()
		EndIf
		Return True
	EndIf
	If a_option == oidLEars || a_option == oidLTail
		LockWorn((a_option == oidLTail) as Int)
		Return True
	ElseIf a_option == oidLWornEars || a_option == oidLWornTail
		Deals.SetPetGear((a_option == oidLWornTail) as Int, None)
		ForcePageReset()
		Return True
	EndIf
	If a_option == oidLFame
		Deals.PetBowlFame = !Deals.PetBowlFame
	ElseIf a_option == oidLTravel
		Deals.LeashBlocksTravel = !Deals.LeashBlocksTravel
	ElseIf a_option == oidLCollar
		Deals.RecollarOn = !Deals.RecollarOn
	ElseIf a_option == oidLPlug
		Deals.PetPlug = !Deals.PetPlug
	ElseIf a_option == oidLBelt
		Deals.ChastityBelt = !Deals.ChastityBelt
	ElseIf a_option == oidLCuffs
		Deals.PetCuffs = !Deals.PetCuffs
	ElseIf a_option == oidLSolOn
		Deals.SolicitSet(!Deals.SolicitOn())
	ElseIf a_option == oidLToll
		Deals.PetTollFree = !Deals.PetTollFree
	ElseIf a_option == oidLHang
		Deals.HangoverTalk = !Deals.HangoverTalk
	ElseIf a_option == oidLPee
		Deals.PeeWalks = !Deals.PeeWalks
	Else
		Return False
	EndIf
	ForcePageReset()
	Return True
EndFunction
Int[] pqOID
Int oidPQKeep = -2
Int oidPQReset = -2
Int oidDbPQTarget = -2
Int oidDbPQAbandon = -2

pc_PetQuests Function PQ()
	Return Game.GetFormFromFile(0x00199C0E, "MothrasPetplay.esp") as pc_PetQuests
EndFunction

; slider rows of the Pet Quests page: 0-3 weights, 4 device chance, 5 max devices,
; 6/7 gold, 8 tome chance, 9 jewelry chance
String Function PQName(Int i)
	String[] n = new String[11]
	n[10] = "Wolves / dogs as a pair"
	n[0] = "Deliver a package"
	n[1] = "Fetch a package"
	n[2] = "Promised to someone"
	n[3] = "Breeding"
	n[4] = "Chance of devices"
	n[5] = "Devices at most"
	n[6] = "Gold at least"
	n[7] = "Gold at most"
	n[8] = "Spell tome chance"
	n[9] = "Jewelry chance"
	Return n[i]
EndFunction

Int Function PQValue(Int i)
	pc_PetQuests q = PQ()
	If i == 0
		Return q.WDeliver
	ElseIf i == 1
		Return q.WFetch
	ElseIf i == 2
		Return q.WSolicit
	ElseIf i == 3
		Return q.WBreed
	ElseIf i == 4
		Return q.DeviceChance
	ElseIf i == 5
		Return q.MaxDevices
	ElseIf i == 6
		Return q.GoldMin
	ElseIf i == 7
		Return q.GoldMax
	ElseIf i == 8
		Return q.BookChance
	ElseIf i == 10
		Return q.PairChance
	EndIf
	Return q.JewelChance
EndFunction

Function PQSet(Int i, Int v)
	pc_PetQuests q = PQ()
	If i == 0
		q.WDeliver = v
	ElseIf i == 1
		q.WFetch = v
	ElseIf i == 2
		q.WSolicit = v
	ElseIf i == 3
		q.WBreed = v
	ElseIf i == 4
		q.DeviceChance = v
	ElseIf i == 5
		q.MaxDevices = v
	ElseIf i == 6
		q.GoldMin = v
		If q.GoldMax < v
			q.GoldMax = v
		EndIf
	ElseIf i == 7
		q.GoldMax = v
		If q.GoldMin > v
			q.GoldMin = v
		EndIf
	ElseIf i == 8
		q.BookChance = v
	ElseIf i == 10
		q.PairChance = v
	Else
		q.JewelChance = v
	EndIf
EndFunction

String Function PQFmt(Int i)
	If i <= 3
		Return "{0}"
	ElseIf i == 5
		Return "{0}"
	ElseIf i == 6 || i == 7
		Return "{0} gold"
	EndIf
	Return "{0}%"
EndFunction

Int Function PQIndex(Int a_option)
	If !pqOID
		Return -1
	EndIf
	Return pqOID.Find(a_option)
EndFunction

Function PetQuestPage()
	pc_PetQuests q = PQ()
	pqOID = Utility.CreateIntArray(11, -2)
	AddHeaderOption("What your owner asks for (0 = never)")
	Int i = 0
	While i < 4
		pqOID[i] = AddSliderOption(PQName(i), PQValue(i), PQFmt(i))
		i += 1
	EndWhile
	AddEmptyOption()
	AddHeaderOption("Dressed for the job")
	pqOID[4] = AddSliderOption(PQName(4), PQValue(4), PQFmt(4))
	pqOID[5] = AddSliderOption(PQName(5), PQValue(5), PQFmt(5))
	oidPQKeep = AddToggleOption("Devices stay on afterwards", q.KeepDevices)
	AddEmptyOption()
	AddHeaderOption("Breeding")
	pqOID[10] = AddSliderOption(PQName(10), PQValue(10), PQFmt(10))
	SetCursorPosition(1)
	AddHeaderOption("Reward")
	i = 6
	While i < 10
		pqOID[i] = AddSliderOption(PQName(i), PQValue(i), PQFmt(i))
		i += 1
	EndWhile
	AddTextOption("Always", "a cooked meal", OPTION_FLAG_DISABLED)
	AddEmptyOption()
	AddHeaderOption("Now")
	AddTextOption("Errand", q.StatusText(), OPTION_FLAG_DISABLED)
	AddTextOption("Ask your spouse", "Mistress... > give me a task", OPTION_FLAG_DISABLED)
	AddEmptyOption()
	AddHeaderOption("Record")
	String[] ck = q.CountKeys()
	String[] cl = q.CountLabels()
	Int c = 0
	While c < ck.Length
		AddTextOption(cl[c], q.GetCount(ck[c]), OPTION_FLAG_DISABLED)
		c += 1
	EndWhile
	oidPQReset = AddTextOption("Reset the record", "Reset")
EndFunction
Int oidPilOnly = -2
Int oidRewOn = -2
Int oidTextTalk = -2
Int oidOwnTitle = -2
Int oidOwnPron = -2

String Function OwnerChoiceName(Int i, Bool title)
	If i == 1
		If title
			Return "Mistress"
		EndIf
		Return "she / her"
	ElseIf i == 2
		If title
			Return "Master"
		EndIf
		Return "he / his"
	EndIf
	Return "By the spouse's sex"
EndFunction
Int oidRewMin = -2
Int oidRewMax = -2
Int oidDbDrink = -2
Int oidLawInterval = -2
Int oidLawWarn = -2
Int oidPilMin = -2
Int oidPilMax = -2
Int oidDbPillory = -2
Int oidJailVanilla = -2
Int oidJailPillory = -2
Int oidJailWhore = -2
Int oidJailChoose = -2
Int oidJailHours = -2
Int oidJailMaxHours = -2
Int oidJailWhoreAt = -2
Int oidJailPrisonAt = -2

String Function JailChooseName(Int i)
	If i == 1
		Return "By bounty"
	ElseIf i == 2
		Return "Random"
	EndIf
	Return "Ask me"
EndFunction


Bool Function JailSelect(Int a_option)
	If LifeSelect(a_option)
		Return True
	EndIf
	If a_option == oidPQReset
		If ShowMessage("Reset all pet quest counters to 0?", True)
			PQ().ResetCounts()
			ForcePageReset()
		EndIf
		Return True
	ElseIf a_option == oidPQKeep
		PQ().KeepDevices = !PQ().KeepDevices
		SetToggleOptionValue(a_option, PQ().KeepDevices)
		Return True
	ElseIf a_option == oidDbPQTarget
		String pw = PQ().DebugNewTarget()
		If pw != ""
			ShowMessage("Can't pick a new person: " + pw + ".", False)
		Else
			SetTextOptionValue(a_option, "Done")
		EndIf
		Return True
	ElseIf a_option == oidDbPQAbandon
		If ShowMessage("Abandon the current pet quest (no reward)?", True)
			PQ().DebugAbandon()
			SetTextOptionValue(a_option, "Done")
		EndIf
		Return True
	EndIf
	If a_option == oidTextTalk
		Deals.TextBoxTalks = !Deals.TextBoxTalks
		SetToggleOptionValue(a_option, Deals.TextBoxTalks)
		Return True
	EndIf
	If a_option == oidRewOn
		Deals.EventReward = !Deals.EventReward
		ForcePageReset()
		Return True
	EndIf
	If a_option == oidLawWarn
		Deals.LawWarn = !Deals.LawWarn
		SetToggleOptionValue(a_option, Deals.LawWarn)
		Return True
	EndIf
	If a_option == oidPilOnly
		ppc_customEvent08 pe = Deals.PillorySlot()
		pe.PilloriesOnly = !pe.PilloriesOnly
		SetToggleOptionValue(a_option, pe.PilloriesOnly)
		Return True
	EndIf
	If a_option == oidJailOn
		JailReplace = !JailReplace
	ElseIf a_option == oidJailVanilla
		JailAllowVanilla = !JailAllowVanilla
	ElseIf a_option == oidJailPillory
		JailAllowPillory = !JailAllowPillory
	ElseIf a_option == oidJailWhore
		JailAllowWhore = !JailAllowWhore
	Else
		Return False
	EndIf
	ForcePageReset()
	Return True
EndFunction

Bool Function JailSliderOpen(Int a_option)
	pc_Owner owq = OwnerQ()
	If a_option == oidPLoss
		SetSliderDialogStartValue(owq.PunishBondLoss)
		SetSliderDialogDefaultValue(10)
		SetSliderDialogRange(0, 50)
		SetSliderDialogInterval(1)
		Return True
	ElseIf a_option == oidPPct
		SetSliderDialogStartValue(owq.PunishGoldPct)
		SetSliderDialogDefaultValue(10)
		SetSliderDialogRange(0, 100)
		SetSliderDialogInterval(1)
		Return True
	ElseIf a_option == oidPMin
		SetSliderDialogStartValue(owq.PunishGoldMin)
		SetSliderDialogDefaultValue(50)
		SetSliderDialogRange(0, 5000)
		SetSliderDialogInterval(10)
		Return True
	ElseIf a_option == oidPMax
		SetSliderDialogStartValue(owq.PunishGoldMax)
		SetSliderDialogDefaultValue(1000)
		SetSliderDialogRange(0, 50000)
		SetSliderDialogInterval(50)
		Return True
	EndIf
	If a_option == oidBond || a_option == oidStartF || a_option == oidStartS || a_option == oidBoost
		If a_option == oidBond
			SetSliderDialogStartValue(owq.Bond)
			SetSliderDialogDefaultValue(owq.FollowerStartBond)
			SetSliderDialogRange(-25.0, 100.0)
			SetSliderDialogInterval(1.0)
			Return True
		ElseIf a_option == oidStartF
			SetSliderDialogStartValue(owq.FollowerStartBond)
			SetSliderDialogDefaultValue(10.0)
		ElseIf a_option == oidStartS
			SetSliderDialogStartValue(owq.SpouseStartBond)
			SetSliderDialogDefaultValue(55.0)
		Else
			SetSliderDialogStartValue(owq.MarriageBoost)
			SetSliderDialogDefaultValue(35.0)
		EndIf
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(1.0)
		Return True
	EndIf
	If a_option == oidLSolChance
		SetSliderDialogStartValue(Deals.SolicitChance)
		SetSliderDialogDefaultValue(50)
		SetSliderDialogRange(0, 100)
		SetSliderDialogInterval(5)
		Return True
	ElseIf a_option == oidLSolMin || a_option == oidLSolMax
		If a_option == oidLSolMin
			SetSliderDialogStartValue(Deals.SolicitGoldMin)
			SetSliderDialogDefaultValue(5)
		Else
			SetSliderDialogStartValue(Deals.SolicitGoldMax)
			SetSliderDialogDefaultValue(25)
		EndIf
		SetSliderDialogRange(0, 500)
		SetSliderDialogInterval(5)
		Return True
	ElseIf a_option == oidLSolXP
		SetSliderDialogStartValue(Deals.SolicitXP)
		SetSliderDialogDefaultValue(50)
		SetSliderDialogRange(0, 200)
		SetSliderDialogInterval(10)
		Return True
	EndIf
	If a_option == oidLPeeAt
		SetSliderDialogStartValue(Deals.PeeAt)
		SetSliderDialogDefaultValue(80)
		SetSliderDialogRange(40, 150)
		SetSliderDialogInterval(5)
		Return True
	ElseIf a_option == oidLWalkMin || a_option == oidLWalkMax
		ppc_customEvent06 wk = Deals.WalkSlot()
		If a_option == oidLWalkMin
			SetSliderDialogStartValue(wk.MinHours)
			SetSliderDialogDefaultValue(1.0)
		Else
			SetSliderDialogStartValue(wk.MaxHours)
			SetSliderDialogDefaultValue(2.0)
		EndIf
		SetSliderDialogRange(0.5, 6.0)
		SetSliderDialogInterval(0.5)
		Return True
	EndIf
	Int pi = PQIndex(a_option)
	If pi >= 0
		SetSliderDialogStartValue(PQValue(pi))
		If pi <= 3
			SetSliderDialogDefaultValue(25)
			SetSliderDialogRange(0, 100)
			SetSliderDialogInterval(5)
		ElseIf pi == 4
			SetSliderDialogDefaultValue(40)
			SetSliderDialogRange(0, 100)
			SetSliderDialogInterval(5)
		ElseIf pi == 5
			SetSliderDialogDefaultValue(2)
			SetSliderDialogRange(1, 6)
			SetSliderDialogInterval(1)
		ElseIf pi == 6 || pi == 7
			SetSliderDialogDefaultValue(50 + 50 * (pi - 6))
			SetSliderDialogRange(0, 1000)
			SetSliderDialogInterval(5)
		ElseIf pi == 10
			SetSliderDialogDefaultValue(25)
			SetSliderDialogRange(0, 100)
			SetSliderDialogInterval(5)
		Else
			SetSliderDialogDefaultValue(5 - 3 * (pi - 8))
			SetSliderDialogRange(0, 100)
			SetSliderDialogInterval(1)
		EndIf
		Return True
	EndIf
	If a_option == oidRewMin || a_option == oidRewMax
		If a_option == oidRewMin
			SetSliderDialogStartValue(Deals.RewardGoldMin)
			SetSliderDialogDefaultValue(10)
		Else
			SetSliderDialogStartValue(Deals.RewardGoldMax)
			SetSliderDialogDefaultValue(50)
		EndIf
		SetSliderDialogRange(0, 500)
		SetSliderDialogInterval(5)
		Return True
	EndIf
	If a_option == oidPeeBPet || a_option == oidPeeBPerson
		If a_option == oidPeeBPet
			SetSliderDialogStartValue(Deals.PeeBountyPet)
			SetSliderDialogDefaultValue(0)
		Else
			SetSliderDialogStartValue(Deals.PeeBountyPerson)
			SetSliderDialogDefaultValue(40)
		EndIf
		SetSliderDialogRange(0, 1000)
		SetSliderDialogInterval(10)
		Return True
	EndIf
	If a_option == oidLawInterval
		SetSliderDialogStartValue(Deals.LawInterval)
		SetSliderDialogDefaultValue(30)
		SetSliderDialogRange(4, 300)
		SetSliderDialogInterval(1)
		Return True
	EndIf
	If a_option == oidPilMin || a_option == oidPilMax
		ppc_customEvent08 pe = Deals.PillorySlot()
		If a_option == oidPilMin
			SetSliderDialogStartValue(pe.MinHours)
			SetSliderDialogDefaultValue(2)
		Else
			SetSliderDialogStartValue(pe.MaxHours)
			SetSliderDialogDefaultValue(4)
		EndIf
		SetSliderDialogRange(1, 12)
		SetSliderDialogInterval(1)
	ElseIf a_option == oidJailHours
		SetSliderDialogStartValue(JailHoursPer100)
		SetSliderDialogDefaultValue(1.0)
		SetSliderDialogRange(0.5, 12.0)
		SetSliderDialogInterval(0.5)
	ElseIf a_option == oidJailMaxHours
		SetSliderDialogStartValue(JailMaxHours)
		SetSliderDialogDefaultValue(24.0)
		SetSliderDialogRange(1.0, 72.0)
		SetSliderDialogInterval(1.0)
	ElseIf a_option == oidJailWhoreAt
		SetSliderDialogStartValue(JailWhoreAt)
		SetSliderDialogDefaultValue(1000)
		SetSliderDialogRange(100, 10000)
		SetSliderDialogInterval(100)
	ElseIf a_option == oidJailPrisonAt
		SetSliderDialogStartValue(JailPrisonAt)
		SetSliderDialogDefaultValue(3000)
		SetSliderDialogRange(100, 20000)
		SetSliderDialogInterval(100)
	Else
		Return False
	EndIf
	Return True
EndFunction

Bool Function JailSliderAccept(Int a_option, Float a_value)
	pc_Owner owa = OwnerQ()
	If a_option == oidPLoss
		owa.PunishBondLoss = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}")
		Return True
	ElseIf a_option == oidPPct || a_option == oidPMin || a_option == oidPMax
		If a_option == oidPPct
			owa.PunishGoldPct = a_value as Int
		ElseIf a_option == oidPMin
			owa.PunishGoldMin = a_value as Int
		Else
			owa.PunishGoldMax = a_value as Int
		EndIf
		ForcePageReset()
		Return True
	EndIf
	If a_option == oidBond
		owa.SetBond(a_value)
		ForcePageReset()
		Return True
	ElseIf a_option == oidStartF
		owa.FollowerStartBond = a_value
		SetSliderOptionValue(a_option, a_value, "{0}")
		Return True
	ElseIf a_option == oidStartS
		owa.SpouseStartBond = a_value
		SetSliderOptionValue(a_option, a_value, "{0}")
		Return True
	ElseIf a_option == oidBoost
		owa.MarriageBoost = a_value
		SetSliderOptionValue(a_option, a_value, "+{0}")
		Return True
	EndIf
	If a_option == oidLSolChance
		Deals.SolicitChance = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}%")
		Return True
	ElseIf a_option == oidLSolMin
		Deals.SolicitGoldMin = a_value as Int
		If Deals.SolicitGoldMax < Deals.SolicitGoldMin
			Deals.SolicitGoldMax = Deals.SolicitGoldMin
		EndIf
		ForcePageReset()
		Return True
	ElseIf a_option == oidLSolMax
		Deals.SolicitGoldMax = a_value as Int
		If Deals.SolicitGoldMin > Deals.SolicitGoldMax
			Deals.SolicitGoldMin = Deals.SolicitGoldMax
		EndIf
		ForcePageReset()
		Return True
	ElseIf a_option == oidLSolXP
		Deals.SolicitXP = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}")
		Return True
	EndIf
	If a_option == oidLPeeAt
		Deals.PeeAt = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}%")
		Return True
	ElseIf a_option == oidLWalkMin || a_option == oidLWalkMax
		ppc_customEvent06 wk = Deals.WalkSlot()
		If a_option == oidLWalkMin
			wk.MinHours = a_value
			If wk.MaxHours < a_value
				wk.MaxHours = a_value
			EndIf
		Else
			wk.MaxHours = a_value
			If wk.MinHours > a_value
				wk.MinHours = a_value
			EndIf
		EndIf
		ForcePageReset()
		Return True
	EndIf
	Int pi = PQIndex(a_option)
	If pi >= 0
		PQSet(pi, a_value as Int)
		ForcePageReset()
		Return True
	EndIf
	If a_option == oidRewMin
		Deals.RewardGoldMin = a_value as Int
		If Deals.RewardGoldMax < Deals.RewardGoldMin
			Deals.RewardGoldMax = Deals.RewardGoldMin
		EndIf
		ForcePageReset()
		Return True
	ElseIf a_option == oidRewMax
		Deals.RewardGoldMax = a_value as Int
		If Deals.RewardGoldMin > Deals.RewardGoldMax
			Deals.RewardGoldMin = Deals.RewardGoldMax
		EndIf
		ForcePageReset()
		Return True
	EndIf
	If a_option == oidPeeBPet || a_option == oidPeeBPerson
		If a_option == oidPeeBPet
			Deals.PeeBountyPet = a_value as Int
		Else
			Deals.PeeBountyPerson = a_value as Int
		EndIf
		SetSliderOptionValue(a_option, a_value, BountyFmt(a_value as Int))
		Return True
	EndIf
	If a_option == oidLawInterval
		Deals.LawInterval = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0} s")
		Return True
	EndIf
	If a_option == oidPilMin || a_option == oidPilMax
		ppc_customEvent08 pe = Deals.PillorySlot()
		If a_option == oidPilMin
			pe.MinHours = a_value as Int
			If pe.MaxHours < pe.MinHours
				pe.MaxHours = pe.MinHours
			EndIf
		Else
			pe.MaxHours = a_value as Int
			If pe.MinHours > pe.MaxHours
				pe.MinHours = pe.MaxHours
			EndIf
		EndIf
		ForcePageReset()
	ElseIf a_option == oidJailHours
		JailHoursPer100 = a_value
		SetSliderOptionValue(a_option, a_value, "{1} h")
	ElseIf a_option == oidJailMaxHours
		JailMaxHours = a_value
		SetSliderOptionValue(a_option, a_value, "{0} h")
	ElseIf a_option == oidJailWhoreAt
		JailWhoreAt = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0} gold")
	ElseIf a_option == oidJailPrisonAt
		JailPrisonAt = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0} gold")
	Else
		Return False
	EndIf
	Return True
EndFunction

Bool Function JailHighlight(Int a_option)
	If ToneIndex(a_option) >= 0
		SetInfoText("How your owner talks to you at this bond rank: Cruel, Apathetic, Teasing (the original texts), Wholesome or Adoring. Defaults: Disgraced Cruel, New Owner Apathetic, Trusted and Devoted Teasing, Bonded Adoring. Story boxes without a version for that tone fall back to Teasing.")
		Return True
	ElseIf a_option == oidBond
		SetInfoText("Your bond with your owner (-25 to 100). Ranks: Disgraced -25 to 0, New Owner 1-24, Trusted 25-49, Devoted 50-74, Bonded 75-100. Kept deals, errands, events and good behaviour raise it; offenses and the punishments you receive lower it.")
		Return True
	ElseIf a_option == oidStartF || a_option == oidStartS || a_option == oidBoost
		SetInfoText("Bond when a follower or a spouse becomes your owner, and the jump when a follower-owner marries you (vanilla or MARAS-style marriage).")
		Return True
	ElseIf a_option == oidPDrop
		SetInfoText("When your owner punishes you (a broken deal, being arrested...), your bond drops at least to the top of the next lower rank - Bonded becomes Devoted, Devoted becomes Trusted, and so on. Off: only the 'Bond lost' amount.")
		Return True
	ElseIf a_option == oidPLoss
		SetInfoText("Bond lost per punishment. With 'Drop a whole bond rank' on, you always lose at least this much and at least one rank.")
		Return True
	ElseIf a_option == oidPGold || a_option == oidPPct || a_option == oidPMin || a_option == oidPMax
		SetInfoText("Your owner takes this share of the gold you carry as compensation when punishing you - never less than 'At least' (if you have it) and never more than 'At most' (0 = no cap). The gold goes to your owner.")
		Return True
	EndIf
	If a_option == oidLFame
		SetInfoText("SLSF Reloaded: kneeling to eat from your Pet Bowl in town with people around adds a little Submissive fame there.")
		Return True
	ElseIf a_option == oidLCollar
		SetInfoText("If your collar (or your pet ears / tail) comes off (a scene stripping you, another mod) and your owner is with you, they lock it back on after a few seconds. Guards also give you a grace period: the 'out of your collar' law only counts after a minute without it, and never during or right after a sex scene. The Debug page device removals switch this off for a day.")
		Return True
	ElseIf a_option == oidLSolOn || a_option == oidLSolChance || a_option == oidLSolMin || a_option == oidLSolMax || a_option == oidLSolXP
		SetInfoText("Ask your owner 'Would it be okay if I made us some money?' to start (or tick here). Then anyone in town - not your owner, not a child - can be asked 'Would you like to use this pet?' once a day. They say yes (or no) in a text box, at the chance set here: you get the Speech XP, a SexLab scene, then a random amount of gold between the two values. Tell your owner you'd like to stop, or untick, to end it.")
		Return True
	ElseIf a_option == oidLCuffs
		SetInfoText("Off (default): no pet cuffs. On: your owner locks Pet Project's arm and leg cuffs on (while you're a pet), in the style chosen below, and puts them back if they go missing (checked every 30 s - not during events or scenes). Cuffs from a deal are Devious Devices cuffs in a random style and are never swapped out. Pet Project's old cuffing event is gone.")
		Return True
	ElseIf a_option == oidLBelt
		SetInfoText("Off (default): no chastity belt. On: Pet Project's chastity belt is locked on a few seconds after you close the menu; events take it off and put it back as in Pet Project, and if it's still missing afterwards your owner locks it back on (checked every 30 s). Switching it off takes it off again. Note: a belt blocks some sex scenes (solicitation, errands) the way Devious Devices belts do.")
		Return True
	ElseIf a_option == oidLPlug
		SetInfoText("Off (default): no pet plug - Pet Project's plug is taken out and never put back, the arousal talks come without vibrations, and the deal reward is never a shock. On: the plug goes in a few seconds after you close the menu and vibrates and shocks as before. Plugs from deals and events are separate (deal weights on the Deals page).")
		Return True
	ElseIf a_option == oidLRwReset
		SetInfoText("Rewards earned counts everything your owner gives you for being good - gold, Pet Bowls, potions, Lactacid, clothes, jewelry and tomes from deals, events, pet quests, begging, walkies and the owner's care (food, the catsuit). Item value is the items' base gold value. Reset sets the counters back to zero.")
		Return True
	ElseIf a_option == oidLEars || a_option == oidLTail || a_option == oidLWornEars || a_option == oidLWornTail
		SetInfoText("Pet ears and a tail your owner locks on, like the collar: you can't take them off yourself while you're a pet. Spawn them yourself (GR Inari EarsTails or any other mod - console: help inari, then player.additem <id> 1, or AddItemMenu), put them on, and click 'Lock worn'. They're fitted a few seconds after you close the menu and put back on after scenes. Unlock = nothing locked. Pausing or ending the ownership unlocks them.")
		Return True
	ElseIf a_option == oidLTravel
		SetInfoText("No fast travel while you're on the leash or on an owner's errand - pets walk.")
		Return True
	ElseIf a_option == oidLToll
		SetInfoText("MI Survival tolls: in a city where you're a registered Pet, walking up with your owner gets you through the gate free - you're property, not a visitor.")
		Return True
	ElseIf a_option == oidLPee
		SetInfoText("Private Needs - Orgasm: when your bladder fills up and you're with your owner in a city, town, inn or home, your owner calls a quick potty break - PNO's own pee sequence plays, no hotkey needed.")
		Return True
	ElseIf a_option == oidLPeeAt
		SetInfoText("How full your bladder gets before your owner calls the potty break (PNO: 100% = full, it can go past that). At most once an hour.")
		Return True
	ElseIf a_option == oidPeeBPet || a_option == oidPeeBPerson
		SetInfoText("Private Needs - Orgasm: a guard sees you relieve yourself outdoors in a hold capital. Petplay's own law - turn off the crime option in Private Needs' MCM so you aren't fined twice. Potty breaks your owner calls are never a crime.")
		Return True
	ElseIf a_option == oidLHang
		SetInfoText("MI Survival: when a hangover sets in and your owner is around, you get a (teasing) morning-after story box.")
		Return True
	ElseIf a_option == oidLWalkMin || a_option == oidLWalkMax
		SetInfoText("Walkies: how long your owner walks you around town on the leash - along the town guards' patrol routes through the streets, with a visit to a shop or two to chat with the shopkeeper.")
		Return True
	ElseIf a_option == oidDbWalk
		SetInfoText("Starts Walkies right away (no time or chance check). You must be outdoors inside a walled city: Whiterun, Solitude, Markarth, Windhelm or Riften.")
		Return True
	EndIf
	Int pi = PQIndex(a_option)
	If pi >= 0
		If pi <= 3
			SetInfoText("How often your owner picks this errand when you ask \"I want you to give me a task\" - relative to the others. 0 = never. Deliver / fetch / promised need someone nearby; breeding brings its own tame partner (wolf, ice wolf, dog, chaurus, sabre cat, flame atronach, or horse).")
		ElseIf pi == 10
			SetInfoText("When the breeding partner is a wolf, ice wolf or dog: chance that two of them come (a three-actor SexLab scene; if there's no such animation, only one stays).")
		ElseIf pi <= 5
			SetInfoText("Chance that your owner locks some Devious Devices on you before the errand (cuffs, gag, blindfold, gloves, boots, corset, clamps, armbinder - never collar, plug or belt), and how many at most. They come off when the errand is done.")
		Else
			SetInfoText("Reward for a finished errand: gold between the two values and a cooked meal, a rare chance of a novice / apprentice spell tome and a rarer chance of jewelry.")
		EndIf
		Return True
	ElseIf a_option == oidPQKeep
		SetInfoText("Leave the errand's devices on when it's done (otherwise your owner takes them off again).")
		Return True
	ElseIf a_option == oidDbPQTarget
		SetInfoText("The errand picked someone you can't reach (locked away, gone, wandered off)? Pick another person nearby.")
		Return True
	ElseIf a_option == oidDbPQAbandon
		SetInfoText("End the current pet quest without a reward. Its devices come off, the package is taken away.")
		Return True
	EndIf
	If a_option == oidOwnTitle
		SetInfoText("Mistress or Master - in the story boxes and in your dialogue replies (\"Yes, Mistress.\"). By default it follows your spouse's sex.")
		Return True
	ElseIf a_option == oidOwnPron
		SetInfoText("How the story boxes refer to your spouse: she / her or he / his. By default it follows your spouse's sex.")
		Return True
	EndIf
	If a_option == oidTextTalk
		SetInfoText("Time in the Kennel, Time in the Pillory, I Need a Drink and Meeting with the Jarl tell their conversations in story boxes; closing a box moves the event on. Untick for spoken dialogue (force greets). Deal offers and weight / arousal talks are always dialogue.")
		Return True
	EndIf
	If a_option == oidRewOn || a_option == oidRewMin || a_option == oidRewMax
		SetInfoText("Every time an event ends (short or long), your spouse gives you some gold (between these), 1 or 2 Lactacid (Milk Mod Economy, if installed) and a sweet roll.")
		Return True
	EndIf
	If a_option == oidLawInterval
		SetInfoText("How often guards look for law breaking. A spell or shout counts if it was cast since the last check. Lower = faster bounties.")
		Return True
	ElseIf a_option == oidLawWarn
		SetInfoText("The first time a guard sees you break a law you only get a warning. If he still sees it at the next check, the bounty is added.")
		Return True
	EndIf
	If a_option == oidPilOnly
		SetInfoText("Time in the Pillory builds a random Devious Devices contraption (pillories, bondage chair, crosses, gallows and torture poles, wooden horse, restraint post). Tick to use only the two pillories. Also used for the observation in Meeting with the Jarl.")
		Return True
	ElseIf a_option == oidPilMin || a_option == oidPilMax
		SetInfoText("How long your spouse is away: a random number of hours between these. The contraption's timed release is set to the same time.")
		Return True
	EndIf
	If a_option == oidJailOn
		SetInfoText("When you yield to a guard and choose to go to jail, Mothra's Petplay takes over instead of the vanilla prison and picks one of the outcomes below. Works when a guard arrests you for one of Petplay's laws, and when you tell any guard 'I want to turn myself in.' Vanilla's own 'Stop right there, criminal scum' arrests are not changed.")
	ElseIf a_option == oidJailChoose
		SetInfoText("Ask me: a message box with the enabled outcomes. By bounty: the thresholds on the right. Random: any enabled outcome.")
	ElseIf a_option == oidJailVanilla
		SetInfoText("The normal Skyrim prison stays possible.")
	ElseIf a_option == oidJailPillory
		SetInfoText("Locked in the town's pillory for a time based on your bounty (sliders on the right). The bounty is cleared when you're let out.")
	ElseIf a_option == oidJailWhore
		SetInfoText("The guards hand you to the Thane and you become the town's public whore (Public Whore). The bounty is cleared.")
	ElseIf a_option == oidJailHours || a_option == oidJailMaxHours
		SetInfoText("Pillory time: hours per 100 gold of bounty, up to the maximum.")
	ElseIf a_option == oidJailWhoreAt || a_option == oidJailPrisonAt
		SetInfoText("With 'By bounty': below the public whore threshold you get the pillory, from it the public whore, from the prison threshold the vanilla prison (falls back to the next enabled outcome).")
	Else
		Return False
	EndIf
	Return True
EndFunction

; ---------------------------------------------------------------------------
; Integrations page: which supported mods are loaded
; ---------------------------------------------------------------------------
Bool Function ModLoaded(String fileName)
	Return Game.GetModByName(fileName) != 255 || Game.GetLightModByName(fileName) != 65535
EndFunction

Function IntegrationLine(String label, String fileName)
	String s = "not installed"
	If ModLoaded(fileName)
		s = "ACTIVE"
	EndIf
	AddTextOption(label, s, OPTION_FLAG_DISABLED)
EndFunction

Function IntegrationsPage()
	AddHeaderOption("Integrations")
	IntegrationLine("Devious Cursed Loot", "Deviously Cursed Loot.esp")
	IntegrationLine("SexLab Aroused (SLO NG)", "SexLabAroused.esm")
	IntegrationLine("MI Survival", "MI_Survival.esp")
	IntegrationLine("MARAS", "TT_MARAS.esp")
	IntegrationLine("Public Whore", "Public Whore.esp")
	IntegrationLine("SLSF Reloaded (fame)", "SLSF Reloaded.esp")
	IntegrationLine("Private Needs - Orgasm", "Private Needs - Orgasm.esp")
	AddEmptyOption()
	AddHeaderOption("Also used when installed")
	IntegrationLine("LeashFramework", "Leash.esm")
	IntegrationLine("Milk Mod Economy", "MilkModNEW.esp")
	IntegrationLine("RaceMenu", "RaceMenu.esp")
	IntegrationLine("GR Inari EarsTails", "GR Inari EarsTails SMP.esp")
	SetCursorPosition(1)
	AddHeaderOption("Required")
	IntegrationLine("SexLab", "SexLab.esm")
	IntegrationLine("Devious Devices", "Devious Devices - Integration.esm")
	IntegrationLine("ZaZ Animation Pack", "ZaZAnimationPack.esm")
	AddEmptyOption()
	AddHeaderOption("What they do")
	AddTextOption("Devious Cursed Loot", "quiets its follower talk in events", OPTION_FLAG_DISABLED)
	AddTextOption("SL Aroused", "arousal limits, arousal talks", OPTION_FLAG_DISABLED)
	AddTextOption("MARAS", "spouses, package rules", OPTION_FLAG_DISABLED)
	AddTextOption("Public Whore", "Thanes, city whore = Pet", OPTION_FLAG_DISABLED)
	AddTextOption("MI Survival", "detected (SFW survival partner)", OPTION_FLAG_DISABLED)
	AddTextOption("SLSF Reloaded", "fame is read (no features yet)", OPTION_FLAG_DISABLED)
	AddTextOption("Private Needs", "potty breaks, pets aren't criminals", OPTION_FLAG_DISABLED)
	AddTextOption("GR Inari EarsTails", "pet ears & tail (Owner page)", OPTION_FLAG_DISABLED)
	If pc_Fame.Installed()
		AddEmptyOption()
		String fl = pc_Fame.CurrentLocation()
		If fl == ""
			AddHeaderOption("Fame here: not in a fame location")
		Else
			AddHeaderOption("Fame in " + fl)
			Int[] fv = pc_Fame.LocationFame(fl)
			Int[] show = new Int[6]
			show[0] = 0
			show[1] = 1
			show[2] = 2
			show[3] = 8
			show[4] = 10
			show[5] = 26
			Int k = 0
			While k < 6
				Int val = 0
				If fv && show[k] < fv.Length
					val = fv[show[k]]
				EndIf
				AddTextOption(pc_Fame.FameName(show[k]), val, OPTION_FLAG_DISABLED)
				k += 1
			EndWhile
		EndIf
	EndIf
	AddEmptyOption()
	Bool mi = pc_MI.Installed()
	AddHeaderOption("MI Survival")
	If !mi
		AddTextOption("MI Survival", "not installed", OPTION_FLAG_DISABLED)
	Else
		AddTextOption("Hunger", HungerName(pc_MI.HungerTier()), OPTION_FLAG_DISABLED)
		AddTextOption("Drunkenness", DrunkName(pc_MI.DrunkTier()), OPTION_FLAG_DISABLED)
	EndIf
	oidLToll = AddToggleOption("Registered pets pass city tolls free", Deals.PetTollFree, FlagIf(mi))
	oidLHang = AddToggleOption("Morning-after talk when hungover", Deals.HangoverTalk, FlagIf(mi))
	AddEmptyOption()
	Bool pno = pc_PNO.Installed()
	AddHeaderOption("Private Needs")
	If !pno
		AddTextOption("Private Needs - Orgasm", "not installed", OPTION_FLAG_DISABLED)
	Else
		Float bl = pc_PNO.Bladder()
		If bl < 0.0
			AddTextOption("Bladder", "not tracked", OPTION_FLAG_DISABLED)
		Else
			AddTextOption("Bladder", (bl as Int) + "%", OPTION_FLAG_DISABLED)
		EndIf
	EndIf
	oidLPee = AddToggleOption("Owner gives you potty breaks", Deals.PeeWalks, FlagIf(pno))
	oidLPeeAt = AddSliderOption("Potty break at bladder", Deals.PeeAt, "{0}%", FlagIf(pno && Deals.PeeWalks))
	If pno
		String peeWhy = Deals.PeeWhyNot()
		If peeWhy == ""
			peeWhy = "ready - starts in a few seconds"
		EndIf
		AddTextOption("Potty break", peeWhy, OPTION_FLAG_DISABLED)
	EndIf
	If pno && pc_PNO.CrimeLevel() > 0
		AddTextOption("Turn OFF Private Needs' crime", "(Laws & Jail page has ours)", OPTION_FLAG_DISABLED)
	EndIf

EndFunction

; ---------------------------------------------------------------------------
; Registration page: Meeting with the Jarl + "Pet Registered" per hold
; ---------------------------------------------------------------------------
String Function HoldPledgeName(ppc_customEvent09 j, Int h)
	Return j.HoldName(h)
EndFunction

Function RegistrationPage()
	ppc_customEvent09 j = Deals.JarlSlot()
	AddHeaderOption("Meeting with the Jarl")
	oidJarlChance = AddSliderOption("Chance on arriving in a hold capital", j.JarlChance, "{0}%")
	oidJarlHours = AddSliderOption("Time on display at court", j.Hrs(), "{0} h")
	oidJarlSkip = AddToggleOption("Skip holds where I'm registered", j.SkipRegistered)
	oidJarlText = AddToggleOption("Show the conversation as text", j.ShowAsText)
	oidJarlStory = AddToggleOption("Story text boxes", j.ShowStory)
	String who = "the Jarl"
	If Game.GetModByName("Public Whore.esp") != 255
		who = "Public Whore's Thane (Jarl if missing)"
	EndIf
	AddTextOption("Register kept by", who, OPTION_FLAG_DISABLED)
	oidJarlStart = AddTextOption("Start a meeting now", "Start")
	AddTextOption("Status", j.StatusText(), OPTION_FLAG_DISABLED)
	SetCursorPosition(1)
	AddHeaderOption("Pet or Person in each hold")
	jarlOID = Utility.CreateIntArray(j.NUM_HOLDS, -2)
	Int i = 0
	Int n = 0
	While i < j.NUM_HOLDS
		If j.IsRegistered(i)
			n += 1
		EndIf
		jarlOID[i] = AddTextOption(j.HoldName(i), j.HoldState(i))
		i += 1
	EndWhile
	AddTextOption("Pet in", (n as String) + " of " + (j.NUM_HOLDS as String), OPTION_FLAG_DISABLED)
	AddEmptyOption()
	AddHeaderOption("Crown Pet")
	Int cp = 0
	i = 0
	While i < j.NUM_HOLDS
		If j.IsCrownPet(i)
			AddTextOption(j.CrownTitle(i), "every law allowed here", OPTION_FLAG_DISABLED)
			cp += 1
		ElseIf j.CrownPending(i)
			AddTextOption(HoldPledgeName(j, i), "pledge due - see the " + j.RegistrarWord(), OPTION_FLAG_DISABLED)
			cp += 1
		EndIf
		i += 1
	EndWhile
	If cp == 0
		AddTextOption("None yet", "", OPTION_FLAG_DISABLED)
	EndIf
	AddTextOption("Thane + registered Pet: your owner", "", OPTION_FLAG_DISABLED)
	AddTextOption("  takes you to court to pledge yourself.", "", OPTION_FLAG_DISABLED)
	AddTextOption("  Crowned, no Pet or Person law", "", OPTION_FLAG_DISABLED)
	AddTextOption("  applies in that hold.", "", OPTION_FLAG_DISABLED)

EndFunction

Int Function JarlIndex(Int a_option)
	If !jarlOID
		Return -1
	EndIf
	Return jarlOID.Find(a_option)
EndFunction

Bool Function RegistrationSelect(Int a_option)
	ppc_customEvent09 j = Deals.JarlSlot()
	Int h = JarlIndex(a_option)
	If h >= 0
		Bool now = j.IsRegistered(h)
		String q = "Mark your pet as registered in " + j.HoldName(h) + "?"
		If now
			q = "Mark your pet as NOT registered in " + j.HoldName(h) + "? (The Jarl will want the observation again.)"
		EndIf
		If ShowMessage(q, True)
			j.SetRegistered(h, !now)
			If now
				j.ResetAsked(h)        ; unregistered: the first-visit question comes back
			EndIf
			ForcePageReset()
		EndIf
		Return True
	ElseIf a_option == oidJarlSkip
		j.SkipRegistered = !j.SkipRegistered
		SetToggleOptionValue(a_option, j.SkipRegistered)
		Return True
	ElseIf a_option == oidJarlText
		j.ShowAsText = !j.ShowAsText
		SetToggleOptionValue(a_option, j.ShowAsText)
		Return True
	ElseIf a_option == oidJarlStory
		j.ShowStory = !j.ShowStory
		SetToggleOptionValue(a_option, j.ShowStory)
		Return True
	ElseIf a_option == oidJarlStart
		PendingAction = 12
		SetTextOptionValue(a_option, "Close the menu")
		Return True
	EndIf
	Return False
EndFunction

Bool Function RegistrationHighlight(Int a_option)
	ppc_customEvent09 j = Deals.JarlSlot()
	Int h = JarlIndex(a_option)
	If h >= 0
		SetInfoText(j.HoldName(h) + ": " + j.HoldInfo(h) + " Click to change the registration by hand.")
	ElseIf a_option == oidJarlHours
		SetInfoText("How long an unregistered pet stays tied up on display at court (beside the Thane or the throne) while your owner is away. Time passes faster while you wait. Default 4 hours.")
	ElseIf a_option == oidJarlChance
		SetInfoText("Chance that your spouse takes you to the Jarl when you arrive in Solitude, Whiterun, Markarth, Riften, Windhelm, Dawnstar, Falkreath, Morthal or Winterhold together. 100% = every time, 0% = never. Unregistered pets are tied beside the Thane (Public Whore) or the throne for an observation (Time on display at court, 4 hours by default) and your spouse pays the 3000 gold fee.")
	ElseIf a_option == oidJarlStory
		SetInfoText("A short text box at each step of the meeting (leashed, entering the hall, the register, tied up, the return, registered) that tells the story.")
	ElseIf a_option == oidJarlText
		SetInfoText("Shows what your spouse and the Jarl say to each other as notifications (top left), in pieces. Petplay's lines have no voice, so without Fuz Ro D-oh the spoken subtitles flash by or don't show at all. Turn off if you see every line twice.")
	ElseIf a_option == oidJarlSkip
		SetInfoText("On: no meeting in holds where you're registered already. Off: your spouse still checks in with the Jarl ('Yes, you are all set').")
	ElseIf a_option == oidJarlStart
		SetInfoText("Starts the meeting right away in the hold capital you're in (no chance roll). Your spouse must be with you and no other event may be running.")
	Else
		Return False
	EndIf
	Return True
EndFunction

Bool Function DebugSelect(Int a_option)
	Int act = 0
	If a_option == oidDbPause
		SetPetCollarPaused(!Deals.Paused)
		SetToggleOptionValue(a_option, Deals.Paused)
		Return True
	ElseIf a_option == oidDbRemovePC
		act = 1
	ElseIf a_option == oidDbRemoveAll
		If !ShowMessage("Unlock every Devious Device you wear, from any mod (quest-locked ones stay)?", True)
			Return True
		EndIf
		act = 2
	ElseIf a_option == oidDbFree
		act = 3
	ElseIf a_option == oidDbSpouseAI
		act = 4
	ElseIf a_option == oidDbCooldown
		act = 5
	ElseIf a_option == oidDbRestart
		act = 6
	ElseIf a_option == oidDbOffer
		act = 7
	ElseIf a_option == oidDbRepair
		act = 8
	ElseIf a_option == oidDbStuck
		act = 9
	ElseIf a_option == oidDbMood
		act = 10
	ElseIf a_option == oidDbPillory
		act = 14
	ElseIf a_option == oidDbDrink
		act = 15
	ElseIf a_option == oidDbWalk
		act = 16
	ElseIf a_option == oidDbSkipOffer
		If !ShowMessage("Skip your spouse's offer and start as their pet right away (collar goes on - and the pet plug if switched on - events start)?", True)
			Return True
		EndIf
		act = 13
	Else
		Return False
	EndIf
	PendingAction = act
	SetTextOptionValue(a_option, "Close the menu")
	Return True
EndFunction

Bool Function DebugHighlight(Int a_option)
	If a_option == oidDbPause
		SetInfoText("Stops all Mothra's Petplay events and deal timers (deals don't run out while paused). Devices stay on. Untick to continue.")
	ElseIf a_option == oidDbRemovePC
		SetInfoText("Takes off the pet collar, cuffs, plugs and armbinder, and ends all deals (no punishment). Events may put them back on later unless you pause.")
	ElseIf a_option == oidDbRemoveAll
		SetInfoText("Unlocks every normal Devious Device you wear, from any mod. Quest-locked devices from other mods are left alone.")
	ElseIf a_option == oidDbFree
		SetInfoText("Gives back controls, stops AI-driven movement, unties you from furniture and ends the leash.")
	ElseIf a_option == oidDbSpouseAI
		SetInfoText("Removes every extra AI package from your spouse (stuck force greets, following, sitting...).")
	ElseIf a_option == oidDbCooldown
		SetInfoText("Lets the next event start right away.")
	ElseIf a_option == oidDbRestart
		SetInfoText("Ends the current event state and restarts Petplay's event manager (same as Petplay's own Recover).")
	ElseIf a_option == oidDbMood
		SetInfoText("Runs the weight / arousal check right away instead of waiting for the next 15 game minutes (cooldowns still apply).")
	ElseIf a_option == oidDbStuck
		SetInfoText("Mothra's Petplay thinks an event is still running, so no new event (or deal) can start. If nothing is actually happening, clear it. Runs by itself after 28 game hours.")
	ElseIf a_option == oidDbRepair
		SetInfoText("Gives every running Mothra's Petplay quest (events, restraints, progression, greetings) the spouse from the marriage quest again. Use it when the Debug page says 'no spouse' but you have one. It also runs by itself every 15 game minutes.")
	ElseIf a_option == oidDbSkipOffer
		SetInfoText("While Mothra's Petplay waits for your spouse's offer (marriage quest stage 10), jump straight to stage 200: collar (and the pet plug, if on - Owner page) locked on, events, restraints and the daily ticker started - as if you'd said yes, without the scene. Your spouse must be set (Owner page).")
	ElseIf a_option == oidDbDrink
		SetInfoText("Starts I Need a Drink right away (any time of day). You must be inside an inn. The contraption is built beside you, a little ahead of where you stand, facing the way you face - so stand where you came in, facing into the room.")
	ElseIf a_option == oidDbPillory
		SetInfoText("Starts Time in the Pillory right away (no chance roll, no cooldown). You must be outdoors in one of the nine hold capitals. No other event may be running.")
	ElseIf a_option == oidDbKennel
		SetInfoText("Starts Time in the Kennel right away (no chance roll, no cooldown). 'Here' needs you outdoors in Whiterun, Solitude, Markarth, Windhelm or Riften. Picking a city takes you and your spouse to the street outside its kennel first. No other event may be running.")
	ElseIf a_option == oidDbOffer
		SetInfoText("Your spouse offers a deal right away (they must be nearby, and there must be room for another deal).")
	Else
		Return False
	EndIf
	Return True
EndFunction

Function SetPetCollarPaused(Bool on)
	pp_lib lib = PPLibQuest as pp_lib
	Deals.SetPaused(on)
	lib.em.suspended = on
	If lib.marriage.IsRunning() && lib.marriage.ticker
		If on
			lib.marriage.ticker.stopTicker()
		Else
			lib.marriage.ticker.startTicker()
		EndIf
	EndIf
EndFunction

Function RunPendingAction()
	Int act = PendingAction
	PendingAction = 0
	pp_lib lib = PPLibQuest as pp_lib
	Actor pl = lib.player
	If act == 1 || act == 2
		Deals.NoRecollarUntil = Utility.GetCurrentGameTime() + 1.0     ; you asked for them off
	EndIf
	If act == 1
		Deals.EndAllDeals()
		lib.unequipPetArmbinder()
		lib.unequipAllCommonItems()
		Debug.Notification("Mothra's Petplay devices removed.")
	ElseIf act == 2
		Keyword[] kws = AllDeviceKeywords(lib.zad)
		Int i = 0
		While i < kws.Length
			If kws[i] && pl.WornHasKeyword(kws[i])
				lib.zad.UnlockDeviceByKeyword(pl, kws[i], False)
			EndIf
			i += 1
		EndWhile
		Debug.Notification("Devious Devices unlocked.")
	ElseIf act == 3
		ObjectReference seat = pl.GetFurnitureReference()
		If seat
			lib.furn.freeActor(pl, seat, False)
		EndIf
		lib.unlockActor(pl)
		lib.endLeash()
		Game.SetPlayerAIDriven(False)
		lib.toggleControls(True)
		Game.EnablePlayerControls()
		lib.restoreNpcGreetings()
		lib.clearFollowerSandbox()
		Debug.SendAnimationEvent(pl, "IdleForceDefaultState")
		Debug.Notification("You're free.")
	ElseIf act == 4
		Actor sp = PPSpouse()
		If sp
			ActorUtil.ClearPackageOverride(sp)
			sp.EvaluatePackage()
			Debug.Notification(NameOf(sp) + "'s AI reset.")
		EndIf
	ElseIf act == 5
		lib.em.pp_lastShortEvent.SetValue(0.0)
		lib.em.pp_lastLongEvent.SetValue(0.0)
		Debug.Notification("Event cooldowns reset.")
	ElseIf act == 6
		lib.em.setEventRunning(False)
		lib.em.stop()
		lib.em.start()
		Utility.Wait(1.0)
		lib.em.registerEvents()
		lib.em.startEventPoll()
		Deals.RepairSpouseLinks()
		Debug.Notification("Mothra's Petplay events restarted.")
	ElseIf act == 8
		Actor msp = PPSpouse()
		If !msp
			Debug.MessageBox("The marriage quest has no spouse, so there is nothing to copy. Use the Owner page (Start Mothra's Petplay now) first.")
		Else
			Int fixedN = Deals.RepairSpouseLinks()
			Debug.MessageBox(NameOf(msp) + " set as spouse in " + fixedN + " Mothra's Petplay quest(s) that had lost them.")
		EndIf
	ElseIf act == 10
		If !Deals.CheckMoodTalks()
			String mw = Deals.WhyNoMoodTalk()
			If mw == ""
				mw = "weight " + Deals.WeightStatus() + ", arousal " + Deals.ArousalStatus()
			EndIf
			Debug.MessageBox("No weight/arousal talk now: " + mw)
		EndIf
	ElseIf act == 9
		If lib.em.eventRunning
			Deals.ClearStuckEvent()
			Debug.Notification("Stuck event cleared.")
		Else
			Debug.Notification("No event is running.")
		EndIf
	ElseIf act == 13
		String sw = (PPMarriageQuest as pp_marriageMain).debugSkipToPet()
		If sw != ""
			Debug.MessageBox("Can't skip the offer: " + sw)
		Else
			Debug.Notification("You are now your spouse's pet.")
		EndIf
	ElseIf act == 12
		String jw = Deals.JarlSlot().DebugStart()
		If jw != ""
			Debug.MessageBox("Meeting with the Jarl can't start: " + jw)
		EndIf
	ElseIf act == 16
		String ww = Deals.WalkSlot().DebugStart()
		If ww != ""
			Debug.MessageBox("Walkies can't start: " + ww)
		EndIf
	ElseIf act == 15
		String dw = Deals.DrinkSlot().DebugStart()
		If dw != ""
			Debug.MessageBox("I Need a Drink can't start: " + dw)
		EndIf
	ElseIf act == 14
		String pw = Deals.PillorySlot().DebugStart()
		If pw != ""
			Debug.MessageBox("Time in the Pillory can't start: " + pw)
		EndIf
	ElseIf act == 11
		String kw = Deals.KennelSlot().DebugStart(kennelPick - 1)
		If kw != ""
			Debug.MessageBox("Time in the Kennel can't start: " + kw)
		EndIf
	ElseIf act == 7
		String why = Deals.DebugOffer()
		If why != ""
			Debug.MessageBox("No deal now: " + why)
		Else
			Debug.Notification("Your spouse is coming to talk to you...")
		EndIf
	EndIf
EndFunction

Keyword[] Function AllDeviceKeywords(zadLibs z)
	Keyword[] k = new Keyword[26]
	k[0] = z.zad_DeviousGag
	k[1] = z.zad_DeviousArmCuffs
	k[2] = z.zad_DeviousLegCuffs
	k[3] = z.zad_DeviousPiercingsNipple
	k[4] = z.zad_DeviousPiercingsVaginal
	k[5] = z.zad_DeviousBlindfold
	k[6] = z.zad_DeviousBoots
	k[7] = z.zad_DeviousGloves
	k[8] = z.zad_DeviousBondageMittens
	k[9] = z.zad_DeviousHarness
	k[10] = z.zad_DeviousCorset
	k[11] = z.zad_DeviousHood
	k[12] = z.zad_DeviousClamps
	k[13] = z.zad_DeviousPlugAnal
	k[14] = z.zad_DeviousPlugVaginal
	k[15] = z.zad_DeviousHobbleSkirt
	k[16] = z.zad_DeviousAnkleShackles
	k[17] = z.zad_DeviousArmbinder
	k[18] = z.zad_DeviousArmbinderElbow
	k[19] = z.zad_DeviousYoke
	k[20] = z.zad_DeviousPetSuit
	k[21] = z.zad_DeviousStraitJacket
	k[22] = z.zad_DeviousCollar
	k[23] = z.zad_DeviousBelt
	k[24] = z.zad_DeviousBra
	k[25] = z.zad_DeviousSuit
	Return k
EndFunction

; ---- Deals page sliders ----
Bool Function DealsSliderOpen(Int a_option)
	Float cur
	Float def
	Float lo = 0.0
	Float hi = 100.0
	Float stepv = 5.0
	If a_option == oidTrigHome
		cur = Deals.ChanceHome
		def = 30.0
	ElseIf a_option == oidTrigCity
		cur = Deals.ChanceCity
		def = 40.0
	ElseIf a_option == oidTrigOther
		cur = Deals.ChanceOther
		def = 25.0
	ElseIf a_option == oidTrigPoll
		cur = Deals.ChancePoll
		def = 10.0
	ElseIf a_option == oidSell
		cur = Deals.SellTarget
		def = 3.0
		lo = 1.0
		hi = 10.0
		stepv = 1.0
	ElseIf a_option == oidSkinnyH
		cur = Deals.SkinnyHours
		def = 12.0
		lo = 1.0
		hi = 48.0
		stepv = 1.0
	ElseIf a_option == oidFatH
		cur = Deals.FatHours
		def = 10.0
		lo = 1.0
		hi = 72.0
		stepv = 1.0
	ElseIf a_option == oidArH
		cur = Deals.ArousalHours
		def = 8.0
		lo = 1.0
		hi = 48.0
		stepv = 1.0
	Else
		Return False
	EndIf
	SetSliderDialogStartValue(cur)
	SetSliderDialogDefaultValue(def)
	SetSliderDialogRange(lo, hi)
	SetSliderDialogInterval(stepv)
	Return True
EndFunction

Bool Function DealsSliderAccept(Int a_option, Float a_value)
	String fmt = "{0}"
	If a_option == oidTrigHome
		Deals.ChanceHome = a_value as Int
		fmt = "{0}%"
	ElseIf a_option == oidTrigCity
		Deals.ChanceCity = a_value as Int
		fmt = "{0}%"
	ElseIf a_option == oidTrigOther
		Deals.ChanceOther = a_value as Int
		fmt = "{0}%"
	ElseIf a_option == oidTrigPoll
		Deals.ChancePoll = a_value as Int
		fmt = "{0}%"
	ElseIf a_option == oidSell
		Deals.SellTarget = a_value as Int
	ElseIf a_option == oidSkinnyH
		Deals.SkinnyHours = a_value
		fmt = "{0} h"
	ElseIf a_option == oidFatH
		Deals.FatHours = a_value
		fmt = "{0} h"
	ElseIf a_option == oidArH
		Deals.ArousalHours = a_value
		fmt = "{0} h"
	Else
		Return False
	EndIf
	SetSliderOptionValue(a_option, a_value, fmt)
	Return True
EndFunction

; ===========================================================================
; Events (own page) + styles (Owner page) + marriage settings (Spouse page) - moved here from
; the retired "Mothra's Petplay" MCM. Same data (the event manager, pp_config's globals); styles are
; saved by NAME and re-applied on every game load.
; ===========================================================================
Int[] oidStyle
Int[] oidEvW
Int[] oidEvTrig
Int oidEvShortCD = -2
Int oidEvLongCD = -2
Int oidEvWait = -2
Int oidEvTimescale = -2
Int oidStyleHidden = -2
Int oidStyleRescan = -2
Int oidStyleApply = -2
Int oidStylePlain = -2
Int oidEvCuffs = -2
Int oidEvCityPet = -2
Int oidMSex = -2
Int oidMCheat = -2
Int oidMArousal = -2
Int oidMBeds = -2
Int oidMTax = -2
Int[] oidMPrefs
Int oidDbLog = -2

pp_config Function PPConfig()
	Return (PPLibQuest as pp_lib).config
EndFunction

pp_eventManager Function PPEvents()
	Return (PPLibQuest as pp_lib).em
EndFunction

; kind: 0 collar, 1 belt, 2 cuffs
String Function StyleName(Int kind)
	String nm = StorageUtil.GetStringValue(None, "pc_style" + kind, "")
	If nm == ""
		pp_config c = PPConfig()
		If c
			nm = c.SelectedStyleName(kind)          ; once: carry over the old MCM's choice
		EndIf
		If nm == ""
			nm = "Steel"
		EndIf
		StorageUtil.SetStringValue(None, "pc_style" + kind, nm)
	EndIf
	Return nm
EndFunction

Function ApplyStyles()
	pp_config c = PPConfig()
	If !c
		Return
	ElseIf PlainGear()
		c.ApplyPlain()
	Else
		c.ApplyStyleNames(StyleName(0), StyleName(1), StyleName(2), True)
	EndIf
EndFunction

; Owner > Styles: "Devious Devices' own look" - no style swaps (UBE and other custom bodies)
Bool Function PlainGear()
	Return StorageUtil.GetIntValue(None, "pc_plainGear", 0) == 1
EndFunction

String Function StyleLabel(Int kind)
	If kind == 0
		Return "Collar"
	ElseIf kind == 1
		Return "Chastity belt"
	EndIf
	Return "Arm and leg cuffs"
EndFunction

String Function TriggerLabel(Int i)
	If i == 0
		Return "Waking up"
	ElseIf i == 1
		Return "Entering a home"
	ElseIf i == 2
		Return "Entering a city"
	ElseIf i == 3
		Return "Entering other locations"
	EndIf
	Return "Every so often (poll)"
EndFunction

Int Function TriggerValue(pp_eventManager em, Int i)
	If i == 0
		Return em.wakeUpChance
	ElseIf i == 1
		Return em.homeEnterChance
	ElseIf i == 2
		Return em.cityEnterChance
	ElseIf i == 3
		Return em.otherLocationChance
	EndIf
	Return em.pollChance
EndFunction

Function SetTrigger(pp_eventManager em, Int i, Int v)
	If i == 0
		em.wakeUpChance = v
	ElseIf i == 1
		em.homeEnterChance = v
	ElseIf i == 2
		em.cityEnterChance = v
	ElseIf i == 3
		em.otherLocationChance = v
	Else
		em.pollChance = v
	EndIf
EndFunction

Int Function TriggerDefault(Int i)
	If i == 0
		Return 25
	ElseIf i == 3
		Return 20
	ElseIf i == 4
		Return 15
	EndIf
	Return 30
EndFunction

String Function WaitModeName(Int i)
	If i == 0
		Return "$PP_c_wait0"
	ElseIf i == 1
		Return "$PP_c_wait1"
	EndIf
	Return "$PP_c_wait2"
EndFunction

; Owner page: what the pet wears (Pet Project's collar / belt / cuffs looks)
Function StylesSection()
	pp_config c = PPConfig()
	If !c
		Return
	EndIf
	AddHeaderOption("Styles")
	oidStylePlain = AddToggleOption("Devious Devices' own look (UBE etc.)", PlainGear())
	Int sf = FlagIf(!PlainGear())
	oidStyle = Utility.CreateIntArray(3, -2)
	oidStyle[0] = AddMenuOption(StyleLabel(0), StyleName(0), sf)
	oidStyle[2] = AddMenuOption(StyleLabel(2), StyleName(2), sf)
	oidStyle[1] = AddMenuOption(StyleLabel(1), StyleName(1), sf)
	oidStyleHidden = AddToggleOption("Show hidden styles", c.pp_showHiddenSkins.GetValueInt() == 1)
	oidStyleRescan = AddTextOption("Re-scan the style files", "Scan")
	oidStyleApply = AddTextOption("Re-apply the styles now", "Apply")
EndFunction

; Spouse page: Pet Project's marriage settings (were on the old MCM's Marriage + Stats pages)
Function MarriageSection()
	pp_lib lib = PPLibQuest as pp_lib
	pp_config c = PPConfig()
	If !c
		Return
	EndIf
	AddEmptyOption()
	AddHeaderOption("Marriage")
	oidMSex = AddTextOption("$PP_c_spouseSexuality", c.spouseSexualityStr)
	oidMCheat = AddToggleOption("$PP_c_allowAdultery", c.allowCheating)
	oidMArousal = AddToggleOption("$PP_c_spouseArousal", c.useSpouseArousal)
	If lib.marriage.IsRunning() && lib.marriage.mp.GetStage() >= 41
		oidMBeds = AddToggleOption("$PP_c_denyBed", c.denyBeds)
	EndIf
	If lib.marriage.IsRunning() && lib.marriage.mp.GetStage() >= 51
		oidMTax = AddMenuOption("$PP_c_goldLimit", c.TaxName(), FlagIf(!c.TaxLocked()))
	EndIf
	Actor sp = lib.marriage.spouse
	If lib.marriage.IsRunning() && sp && lib.prefs.isActorInitialized(sp)
		AddEmptyOption()
		AddHeaderOption("$PP_c_spousePrefHeader")
		Int n = lib.prefs.numPrefs
		oidMPrefs = Utility.CreateIntArray(n, -2)
		Int i = 0
		While i < n
			oidMPrefs[i] = AddSliderOption(lib.prefs.getPrefenceName(i), lib.prefs.getActorPrefenceWeight(sp, i), "{0}")
			i += 1
		EndWhile
	EndIf
	AddEmptyOption()
	AddHeaderOption("Marriage stats")
	AddTextOption("$PP_stats_status", c.MarriageStatus(), OPTION_FLAG_DISABLED)
	If lib.marriage.IsRunning()
		AddTextOption("$PP_stats_virgin", SexLabUtil.StringIfElse(lib.marriage.virginStart, "$PP_stats_yes", "$PP_stats_no"), OPTION_FLAG_DISABLED)
		AddTextOption("$PP_stats_daysAsPet", "$PP_stats_days{" + lib.toFixed(lib.marriage.mp.daysAsAPet) + "}", OPTION_FLAG_DISABLED)
		AddTextOption("$PP_stats_spouseLovers", lib.getSpouseLoverCount(), OPTION_FLAG_DISABLED)
		AddTextOption("$PP_stats_goldTaxed", c.GoldTaxed(), OPTION_FLAG_DISABLED)
	EndIf
EndFunction

Function EventsPage()
	pp_config c = PPConfig()
	pp_eventManager em = PPEvents()
	If !c || !em
		AddTextOption("Pet Project's settings", "not found", OPTION_FLAG_DISABLED)
		Return
	EndIf
	AddHeaderOption("Strangers")
	oidEvCityPet = AddToggleOption("$PP_c_cityPetEncounter", c.cityPetEncounter)
	AddEmptyOption()
	AddHeaderOption("Triggers (chance per trigger)")
	oidEvTrig = Utility.CreateIntArray(6, -2)
	Int t = 0
	While t < 5
		oidEvTrig[t] = AddSliderOption(TriggerLabel(t), TriggerValue(em, t), "{0}%")
		t += 1
	EndWhile
	oidEvTrig[5] = AddSliderOption("Poll every", em.pollInterval, "{2} h")
	AddEmptyOption()
	AddHeaderOption("Cooldowns and waiting")
	oidEvShortCD = AddSliderOption("After a short event", c.shortEventCD, "{1} h")
	oidEvLongCD = AddSliderOption("After a long event", c.longEventCD, "{1} h")
	oidEvWait = AddMenuOption("$PP_c_waitMode", WaitModeName(c.selectedWaitMode))
	oidEvTimescale = AddSliderOption("$PP_c_timescale", c.waitTimescale, "{0}")
	AddEmptyOption()
	AddHeaderOption("Time in the Pillory")
	ppc_customEvent08 pe = Deals.PillorySlot()
	oidPilOnly = AddToggleOption("Pillories only", pe.PilloriesOnly)
	oidPilMin = AddSliderOption("Locked in for at least", pe.MinHours, "{0} h")
	oidPilMax = AddSliderOption("Locked in for at most", pe.MaxHours, "{0} h")
	AddEmptyOption()
	AddHeaderOption("Reward after an event")
	oidRewOn = AddToggleOption("Reward the pet", Deals.EventReward)
	oidRewMin = AddSliderOption("Gold at least", Deals.RewardGoldMin, "{0}", FlagIf(Deals.EventReward))
	oidRewMax = AddSliderOption("Gold at most", Deals.RewardGoldMax, "{0}", FlagIf(Deals.EventReward))
	AddEmptyOption()
	AddHeaderOption("Arousal limits for one event")
	String evName = ArEvent()
	oidArEvent = AddMenuOption("Event", evName)
	oidArMinPet = AddSliderOption("Your arousal at least", ArGet("minPet", evName, 0), "{0}")
	oidArMaxPet = AddSliderOption("Your arousal at most", ArGet("maxPet", evName, 100), "{0}")
	oidArMinSpouse = AddSliderOption("Spouse's arousal at least", ArGet("minSpouse", evName, 0), "{0}")
	oidArClear = AddTextOption("Clear limits for this event", "Clear")
	SetCursorPosition(1)
	AddHeaderOption("Event weights (how often, 0 = never)")
	Int n = em.eventList.Length
	oidEvW = Utility.CreateIntArray(n, -2)
	Int i = 0
	While i < n && em.eventList[i]
		pp_baseEvent e = em.eventList[i]
		Int ef = OPTION_FLAG_NONE
		If e.adultery && !c.allowCheating
			ef = OPTION_FLAG_DISABLED
		EndIf
		String tag = " (long)"
		If e.shortEvent
			tag = " (short)"
		EndIf
		oidEvW[i] = AddSliderOption(e.eventName + tag, e.weight, "{0}", ef)
		i += 1
	EndWhile
	AddEmptyOption()
	AddHeaderOption("Arousal (SLO Aroused NG)")
	AddTextOption("You", Deals.PetArousal(), OPTION_FLAG_DISABLED)
	String sp = "-"
	If PPSpouse()
		sp = NameOf(PPSpouse()) + ": " + Deals.SpouseArousal()
	EndIf
	AddTextOption("Spouse", sp, OPTION_FLAG_DISABLED)
	AddEmptyOption()
	AddHeaderOption("Events with arousal limits")
	String[] names = EventNames()
	Int shown = 0
	Int ai = 0
	While ai < names.Length
		String ev = names[ai]
		Int a = ArGet("minPet", ev, 0)
		Int b = ArGet("maxPet", ev, 100)
		Int sc = ArGet("minSpouse", ev, 0)
		If a > 0 || b < 100 || sc > 0
			AddTextOption(ev, "you " + a + "-" + b + ", spouse " + sc + "+", OPTION_FLAG_DISABLED)
			shown += 1
		EndIf
		ai += 1
	EndWhile
	If shown == 0
		AddTextOption("None - every event ignores arousal", "", OPTION_FLAG_DISABLED)
	EndIf
EndFunction

Int Function IdxIn(Int[] arr, Int a_option)
	If !arr
		Return -1
	EndIf
	Return arr.Find(a_option)
EndFunction

Bool Function EvMenuOpen(Int a_option)
	pp_config c = PPConfig()
	Int k = IdxIn(oidStyle, a_option)
	If k >= 0 && c
		String[] l = c.StyleNames(k)
		SetMenuDialogOptions(l)
		Int cur = l.Find(StyleName(k))
		If cur < 0
			cur = 0
		EndIf
		SetMenuDialogStartIndex(cur)
		SetMenuDialogDefaultIndex(0)
		Return True
	ElseIf a_option == oidMTax && c
		SetMenuDialogOptions(c.TaxOptions())
		SetMenuDialogStartIndex(c.selectedTaxAmount)
		SetMenuDialogDefaultIndex(1)
		Return True
	ElseIf a_option == oidDbLog && c
		SetMenuDialogOptions(c.LogLevelNames())
		SetMenuDialogStartIndex((PPLibQuest as pp_lib).logLevel)
		SetMenuDialogDefaultIndex(1)
		Return True
	ElseIf a_option == oidEvWait && c
		String[] w = new String[3]
		w[0] = WaitModeName(0)
		w[1] = WaitModeName(1)
		w[2] = WaitModeName(2)
		SetMenuDialogOptions(w)
		SetMenuDialogStartIndex(c.selectedWaitMode)
		SetMenuDialogDefaultIndex(0)
		Return True
	EndIf
	Return False
EndFunction

Bool Function EvMenuAccept(Int a_option, Int a_index)
	pp_config c = PPConfig()
	Int k = IdxIn(oidStyle, a_option)
	If k >= 0 && c
		String[] l = c.StyleNames(k)
		If a_index >= 0 && a_index < l.Length
			StorageUtil.SetStringValue(None, "pc_style" + k, l[a_index])
			SetMenuOptionValue(a_option, l[a_index])
			If !PlainGear()
				c.ApplyStyleNames(StyleName(0), StyleName(1), StyleName(2), False)
			EndIf
		EndIf
		Return True
	ElseIf a_option == oidMTax && c
		If !c.SetTaxAmount(a_index)
			ShowMessage("Your spouse won't loosen the gold limit again so soon - wait a week since the last change.", False)
		EndIf
		SetMenuOptionValue(a_option, c.TaxName())
		Return True
	ElseIf a_option == oidDbLog && c
		If a_index >= 0 && a_index <= 3
			(PPLibQuest as pp_lib).logLevel = a_index
			SetMenuOptionValue(a_option, c.LogLevelNames()[a_index])
		EndIf
		Return True
	ElseIf a_option == oidEvWait && c
		c.selectedWaitMode = a_index
		SetMenuOptionValue(a_option, WaitModeName(a_index))
		Return True
	EndIf
	Return False
EndFunction

Bool Function EvSelect(Int a_option)
	pp_config c = PPConfig()
	If !c
		Return False
	EndIf
	If a_option == oidStylePlain
		StorageUtil.SetIntValue(None, "pc_plainGear", (!PlainGear()) as Int)
		SetTextOptionValue(a_option, "working...")
		ApplyStyles()
		ForcePageReset()
		Return True
	ElseIf a_option == oidStyleHidden
		If c.pp_showHiddenSkins.GetValueInt() == 1
			c.pp_showHiddenSkins.SetValueInt(0)
		Else
			c.pp_showHiddenSkins.SetValueInt(1)
		EndIf
		ApplyStyles()
		ForcePageReset()
		Return True
	ElseIf a_option == oidStyleRescan || a_option == oidStyleApply
		SetTextOptionValue(a_option, "working...")
		ApplyStyles()
		SetTextOptionValue(a_option, "done")
		Return True
	ElseIf a_option == oidEvCuffs
		c.allowCuffs = !c.allowCuffsSetting
		SetToggleOptionValue(a_option, c.allowCuffsSetting)
		Return True
	ElseIf a_option == oidEvCityPet
		c.cityPetEncounter = !c.cityPetEncounter
		SetToggleOptionValue(a_option, c.cityPetEncounter)
		Return True
	ElseIf a_option == oidMSex
		c.spouseSexuality = (c.spouseSexuality + 1) % 3
		SetTextOptionValue(a_option, c.spouseSexualityStr)
		Return True
	ElseIf a_option == oidMCheat
		c.allowCheating = !c.allowCheating
		SetToggleOptionValue(a_option, c.allowCheating)
		Return True
	ElseIf a_option == oidMArousal
		c.useSpouseArousal = !c.useSpouseArousal
		SetToggleOptionValue(a_option, c.useSpouseArousal)
		Return True
	ElseIf a_option == oidMBeds
		c.SetDenyBeds(!c.denyBeds)
		SetToggleOptionValue(a_option, c.denyBeds)
		Return True
	EndIf
	Return False
EndFunction

Bool Function EvSliderOpen(Int a_option)
	pp_config c = PPConfig()
	pp_eventManager em = PPEvents()
	If !c || !em
		Return False
	EndIf
	Int w = IdxIn(oidEvW, a_option)
	Int t = IdxIn(oidEvTrig, a_option)
	Int pf = IdxIn(oidMPrefs, a_option)
	If pf >= 0
		pp_lib lib = PPLibQuest as pp_lib
		SetSliderDialogStartValue(lib.prefs.getActorPrefenceWeight(lib.marriage.spouse, pf))
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(1.0)
	ElseIf w >= 0
		SetSliderDialogStartValue(em.eventList[w].weight)
		SetSliderDialogRange(0.0, 200.0)
		SetSliderDialogInterval(1.0)
	ElseIf t >= 0 && t < 5
		SetSliderDialogStartValue(TriggerValue(em, t))
		SetSliderDialogDefaultValue(TriggerDefault(t))
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(1.0)
	ElseIf t == 5
		SetSliderDialogStartValue(em.pollInterval)
		SetSliderDialogDefaultValue(0.7)
		SetSliderDialogRange(0.1, 24.0)
		SetSliderDialogInterval(0.05)
	ElseIf a_option == oidEvShortCD
		SetSliderDialogStartValue(c.shortEventCD)
		SetSliderDialogDefaultValue(6.0)
		SetSliderDialogRange(0.5, 72.0)
		SetSliderDialogInterval(0.5)
	ElseIf a_option == oidEvLongCD
		SetSliderDialogStartValue(c.longEventCD)
		SetSliderDialogDefaultValue(36.0)
		SetSliderDialogRange(0.5, 240.0)
		SetSliderDialogInterval(0.5)
	ElseIf a_option == oidEvTimescale
		SetSliderDialogStartValue(c.waitTimescale)
		SetSliderDialogDefaultValue(60.0)
		SetSliderDialogRange(21.0, 300.0)
		SetSliderDialogInterval(1.0)
	Else
		Return False
	EndIf
	Return True
EndFunction

Bool Function EvSliderAccept(Int a_option, Float a_value)
	pp_config c = PPConfig()
	pp_eventManager em = PPEvents()
	If !c || !em
		Return False
	EndIf
	Int w = IdxIn(oidEvW, a_option)
	Int t = IdxIn(oidEvTrig, a_option)
	Int pf = IdxIn(oidMPrefs, a_option)
	If pf >= 0
		pp_lib lib = PPLibQuest as pp_lib
		lib.prefs.setActorPreferenceWeight(lib.marriage.spouse, pf, a_value as Int)
		SetSliderOptionValue(a_option, lib.prefs.getActorPrefenceWeight(lib.marriage.spouse, pf), "{0}")
	ElseIf w >= 0
		em.eventList[w].weight = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}")
	ElseIf t >= 0 && t < 5
		SetTrigger(em, t, a_value as Int)
		SetSliderOptionValue(a_option, a_value, "{0}%")
	ElseIf t == 5
		em.pollInterval = a_value
		SetSliderOptionValue(a_option, a_value, "{2} h")
	ElseIf a_option == oidEvShortCD
		c.shortEventCD = a_value
		SetSliderOptionValue(a_option, a_value, "{1} h")
	ElseIf a_option == oidEvLongCD
		c.longEventCD = a_value
		SetSliderOptionValue(a_option, a_value, "{1} h")
	ElseIf a_option == oidEvTimescale
		c.waitTimescale = a_value as Int
		SetSliderOptionValue(a_option, a_value, "{0}")
	Else
		Return False
	EndIf
	Return True
EndFunction

Bool Function EvHighlight(Int a_option)
	If IdxIn(oidStyle, a_option) >= 0
		SetInfoText("The look of the pet collar, cuffs and chastity belt. The styles come from SKSE\\Plugins\\PetProject\\Lockables\\*.json for the mods you have installed. Saved by name and re-applied every time you load, so adding or removing mods no longer swaps them around.")
	ElseIf a_option == oidStylePlain
		SetInfoText("On: no style swaps - your collar, cuffs and belt look exactly like Devious Devices' own leather collar and cuffs and padded belt, using DD's meshes and textures. Use it if your pet gear shows up without textures (UBE or other custom bodies with their own DD patch). Off (default): the styles chosen below.")
	ElseIf a_option == oidStyleHidden
		SetInfoText("Also list the styles the Lockables files mark as hidden.")
	ElseIf a_option == oidStyleRescan || a_option == oidStyleApply
		SetInfoText("Reads the Lockables files again and re-applies your three styles (also happens on every game load). Use it if a device shows the wrong look.")
	ElseIf IdxIn(oidEvW, a_option) >= 0
		SetInfoText("How often this event is picked when one triggers (0 = never). Short events (red in Pet Project) are quick; long ones take hours. Adultery events need adultery allowed (Relationship page > Marriage).")
	ElseIf IdxIn(oidEvTrig, a_option) >= 0
		SetInfoText("The chance an event starts when this happens - waking up, entering a home, a city or another location, or every so often while you're together. 'Poll every' is how often (game hours) the 'every so often' roll is made.")
	ElseIf a_option == oidEvShortCD || a_option == oidEvLongCD
		SetInfoText("No new event for this long (game hours) after a short / long event ends.")
	ElseIf a_option == oidEvWait || a_option == oidEvTimescale
		SetInfoText("How waiting during long events works, and the timescale used while time passes faster in them.")
	ElseIf a_option == oidMSex
		SetInfoText("$PP_c_infoSpouseSexuality")
	ElseIf a_option == oidMCheat
		SetInfoText("$PP_c_infoCheating")
	ElseIf a_option == oidMArousal
		SetInfoText("$PP_c_infoSpouseArousal")
	ElseIf a_option == oidMBeds
		SetInfoText("$PP_c_infoDenyBeds")
	ElseIf a_option == oidMTax
		SetInfoText("$PP_c_infoTax")
	ElseIf a_option == oidDbLog
		SetInfoText("$PP_c_infoLogLevel")
	ElseIf IdxIn(oidMPrefs, a_option) >= 0
		Int pi = IdxIn(oidMPrefs, a_option)
		SetInfoText("$PP_c_infoPrefs{" + (PPLibQuest as pp_lib).prefs.getPrefenceName(pi) + "}")
	ElseIf a_option == oidEvCuffs || a_option == oidEvCityPet
		SetInfoText("Pet Project's own options: strangers in cities may treat you as a pet (city pet encounters).")
	Else
		Return False
	EndIf
	Return True
EndFunction
