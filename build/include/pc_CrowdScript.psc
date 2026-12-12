Scriptname pc_CrowdScript extends Quest
{Mothra's Petplay - "draw a crowd" (pc_Crowd, 0x1A0830). Gather() picks up to eight nearby people
 (not children, followers, the dead or anyone fighting), walks them over to the player (alias
 package pc_CrowdWatch) and has them stare, clap, laugh and point - with a remark now and then.
 Disperse() lets them go back to their day. Used by the Crown Pet coronation. Same design as
 A Pet's Training's crowd; the two don't depend on each other.}

Keyword Property ActorTypeNPC Auto
Faction Property FollowerFaction Auto
Idle[] Property Reactions Auto

Int Property CrowdSize = 6 Auto Hidden        ; MCM, 0 = off
Bool Property CrowdGuards = False Auto Hidden   ; guards may join
Bool Property CrowdComments = True Auto Hidden
Float Property CrowdRadius = 3000.0 Auto Hidden

Bool active = False
Float nextFill = 0.0
Float nextRemark = 0.0
String crowdMood = "crown"                    ; crown, pillory, letter, show

Int Function Slots()
	Return 8
EndFunction

ReferenceAlias Function Slot(Int i)
	Return GetAlias(i) as ReferenceAlias
EndFunction

Bool Function Gathered()
	Return active
EndFunction

; mood: what they're gathering for - "crown", "pillory", "letter" or "show" (changes the remarks)
Function Gather(String mood = "pillory")
	If CrowdSize <= 0
		Return
	EndIf
	crowdMood = mood
	If !IsRunning()
		Start()
		Utility.Wait(0.5)
	EndIf
	active = True
	Fill()
	nextRemark = Utility.GetCurrentRealTime() + 4.0
	RegisterForSingleUpdate(2.0)
EndFunction

Function Fill()
	Actor pl = Game.GetPlayer()
	Actor[] near = MiscUtil.ScanCellNPCs(pl, CrowdRadius, ActorTypeNPC, True)
	Int want = CrowdSize
	If want > Slots()
		want = Slots()
	EndIf
	Int have = 0
	Int i = 0
	While i < Slots()
		If Slot(i).GetActorReference()
			have += 1
		EndIf
		i += 1
	EndWhile
	Int k = 0
	While k < near.Length && have < want
		Actor a = near[k]
		If Usable(a, pl) && !InCrowd(a)
			Int s = FreeSlot()
			If s >= 0
				Slot(s).ForceRefTo(a)
				a.EvaluatePackage()
				have += 1
			EndIf
		EndIf
		k += 1
	EndWhile
	nextFill = Utility.GetCurrentRealTime() + 20.0
EndFunction

Bool Function Usable(Actor a, Actor pl)
	If !a || a == pl || a.IsDead() || a.IsDisabled() || a.IsChild() || a.IsInCombat()
		Return False
	ElseIf a.IsHostileToActor(pl) || a.IsPlayerTeammate() || (FollowerFaction && a.IsInFaction(FollowerFaction))
		Return False
	ElseIf !CrowdGuards && a.IsGuard()
		Return False
	ElseIf a.GetCurrentScene() || a.IsOnMount()
		Return False
	EndIf
	Faction anim = None
	SexLabFramework sl = Game.GetFormFromFile(0x00000D62, "SexLab.esm") as SexLabFramework
	If sl
		anim = sl.AnimatingFaction
	EndIf
	If anim && a.IsInFaction(anim)
		Return False
	EndIf
	; A Pet's Training's trainers and pets stay at their posts
	Faction camp = None
	If Game.GetModByName("A Pet's Training.esp") != 255
		camp = Game.GetFormFromFile(0x00003889, "A Pet's Training.esp") as Faction
	EndIf
	If camp && a.IsInFaction(camp)
		Return False
	EndIf
	; the pet's owner watches from where they are
	pc_DealsQuest d = Game.GetFormFromFile(0x00199B4A, "MothrasPetplay.esp") as pc_DealsQuest
	If d && a.IsInFaction(d.pc_DealSpouseFaction)
		Return False
	EndIf
	Return True
EndFunction

Bool Function InCrowd(Actor a)
	Int i = 0
	While i < Slots()
		If Slot(i).GetActorReference() == a
			Return True
		EndIf
		i += 1
	EndWhile
	Return False
EndFunction

Int Function FreeSlot()
	Int i = 0
	While i < Slots()
		If !Slot(i).GetActorReference()
			Return i
		EndIf
		i += 1
	EndWhile
	Return -1
EndFunction

Event OnUpdate()
	If !active
		Return
	EndIf
	Actor pl = Game.GetPlayer()
	Float rt = Utility.GetCurrentRealTime()
	If rt >= nextFill
		Fill()
	EndIf
	Int i = 0
	While i < Slots()
		Actor a = Slot(i).GetActorReference()
		If a
			If a.IsDead() || a.IsInCombat() || a.GetDistance(pl) > 4000.0
				a.ClearLookAt()
				Slot(i).Clear()
				a.EvaluatePackage()
			ElseIf a.GetDistance(pl) < 450.0
				a.SetLookAt(pl, True)
				If Reactions && Reactions.Length > 0 && Utility.RandomInt(0, 99) < 18
					a.PlayIdle(Reactions[Utility.RandomInt(0, Reactions.Length - 1)])
				EndIf
				If CrowdComments && rt >= nextRemark && Utility.RandomInt(0, 99) < 25
					nextRemark = rt + Utility.RandomFloat(6.0, 12.0)
					Debug.Notification(a.GetDisplayName() + ": \"" + Remark() + "\"")
				EndIf
			EndIf
		EndIf
		i += 1
	EndWhile
	RegisterForSingleUpdate(3.0)
EndEvent

String Function Remark()
	Int v = Utility.RandomInt(0, 9)
	If crowdMood == "crown"
		If v == 0
			Return "That's the Thane. On display. Before the Jarl's own seat."
		ElseIf v == 1
			Return "A Thane AND a pet? I didn't know you could be both."
		ElseIf v == 2
			Return "Crown Pet, they're saying. The hold's own."
		ElseIf v == 3
			Return "Look how still it keeps. That's a pledge being kept."
		ElseIf v == 4
			Return "My father won't believe this. I hardly do."
		ElseIf v == 5
			Return "Mind your manners - that one outranks you, technically."
		ElseIf v == 6
			Return "So this is what the court does when it's bored."
		EndIf
		Return "Best seat in the hall, and it's not even sitting."
	ElseIf crowdMood == "letter"
		If v == 0
			Return "Did she just say 'property'?"
		ElseIf v == 1
			Return "Read that last part again!"
		ElseIf v == 2
			Return "The Jarl's blushing. The JARL."
		ElseIf v == 3
			Return "Lucia... isn't that the woman out past Rorikstead?"
		ElseIf v == 4
			Return "And the pet just stands there and takes it."
		EndIf
		Return "I've never heard a letter like it."
	ElseIf crowdMood == "show"
		If v == 0
			Return "In the Jarl's own hall!"
		ElseIf v == 1
			Return "Somebody fetch the steward. No - wait. Let it finish."
		ElseIf v == 2
			Return "I paid good coin to sit this close."
		ElseIf v == 3
			Return "Is that... allowed?"
		ElseIf v == 4
			Return "Headmistress Lucia does put on a show."
		ElseIf v == 5
			Return "Don't look away, you'll miss the best part."
		EndIf
		Return "Gods. I'll be telling my grandchildren about this."
	EndIf
	If v == 0
		Return "Look at that one!"
	ElseIf v == 1
		Return "Is that... a pet?"
	ElseIf v == 2
		Return "Shameless. Absolutely shameless."
	ElseIf v == 3
		Return "Somebody's been very naughty."
	ElseIf v == 4
		Return "I'd wager that's one of Headmistress Lucia's."
	ElseIf v == 5
		Return "Don't stare, dear. ...Alright, stare a little."
	ElseIf v == 6
		Return "How long do you think they'll leave it there?"
	ElseIf v == 7
		Return "Mm. Not a bad view, honestly."
	ElseIf v == 8
		Return "You'd think it would at least look ashamed."
	EndIf
	Return "Best thing I've seen in this town all week."
EndFunction

Function Disperse()
	active = False
	UnregisterForUpdate()
	Int i = 0
	While i < Slots()
		Actor a = Slot(i).GetActorReference()
		If a
			a.ClearLookAt()
			Slot(i).Clear()
			a.EvaluatePackage()
		EndIf
		i += 1
	EndWhile
	If IsRunning()
		Stop()
	EndIf
EndFunction
