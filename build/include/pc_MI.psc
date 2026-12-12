Scriptname pc_MI Hidden
{Mothra's Petplay - bridge to MI Survival (MI_Survival.esp). Everything here is safe without
 MI Survival: Installed() is False and every value comes back as "unknown" (-1).
 MI Survival is never required.}

String Function Plugin() Global
	Return "MI_Survival.esp"
EndFunction

Bool Function Installed() Global
	Return Game.GetModByName("MI_Survival.esp") != 255 || Game.GetLightModByName("MI_Survival.esp") != 65535
EndFunction

Quest Function MainQuest() Global
	If !Installed()
		Return None
	EndIf
	Return Game.GetFormFromFile(0x800, "MI_Survival.esp") as Quest
EndFunction

; ---- hunger: 0 starving .. 100 stuffed; tiers 0 Starving, 1 Very Hungry, 2 Hungry,
;      3 Peckish, 4 Fed, 5 Stuffed. -1 = no MI Survival ----
Float Function Hunger() Global
	MI_Survival_Hunger h = MainQuest() as MI_Survival_Hunger
	If !h
		Return -1.0
	EndIf
	Return h.Hunger
EndFunction

Int Function HungerTier() Global
	MI_Survival_Hunger h = MainQuest() as MI_Survival_Hunger
	If !h
		Return -1
	EndIf
	Return h.GetTier()
EndFunction

; feed the player (hunger points, like a meal = 30). Without MI Survival: nothing.
Function Feed(Float points) Global
	MI_Survival_Food f = MainQuest() as MI_Survival_Food
	If f
		f.GiveFood(points)
	EndIf
EndFunction

; ---- alcohol: tiers 0 Sober, 1 Tipsy, 2 Drunk, 3 Wasted ----
MI_Survival_Substances Function Substances() Global
	If !Installed()
		Return None
	EndIf
	Return Game.GetFormFromFile(0x857, "MI_Survival.esp") as MI_Survival_Substances
EndFunction

Int Function DrunkTier() Global
	MI_Survival_Substances s = Substances()
	If !s
		Return -1
	EndIf
	Return s.GetDrunkTier()
EndFunction

Bool Function HasHangover() Global
	MI_Survival_Substances s = Substances()
	Return s && s.HangoverSpell && Game.GetPlayer().HasSpell(s.HangoverSpell)
EndFunction

; ---- tolls ----
MI_Survival_Tolls Function Tolls() Global
	If !Installed()
		Return None
	EndIf
	Return Game.GetFormFromFile(0x81E, "MI_Survival.esp") as MI_Survival_Tolls
EndFunction

Bool Function GrantPassage(String city, String why) Global
	MI_Survival_Tolls t = Tolls()
	If !t || !t.Enabled
		Return False
	EndIf
	Return t.GrantPassageByName(city, why, 0.0)
EndFunction
