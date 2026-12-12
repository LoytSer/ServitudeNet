Scriptname pc_Fame Hidden
{Mothra's Petplay - read-only bridge to SLSF Reloaded (SexLab Sexual Fame) 4.1.x.
 Only reads fame; no features use it yet. Every function is safe without SLSF:
 it returns 0 / "" / None when SLSF Reloaded.esp isn't loaded.
 Fame types (SLSF's own order, 0-28):
  0 Whore, 1 Slut, 2 Exhibitionist, 3 Oral, 4 Anal, 5 Nasty, 6 Pregnant,
  7 Dominant, 8 Submissive, 9 Sadist, 10 Masochist, 11 Gentle, 12 Likes Men,
  13 Likes Women, 14-23 Likes <race> (Altmer, Argonian, Bosmer, Breton, Dunmer,
  Imperial, Khajiit, Nord, Orc, Redguard), 24 Bestiality, 25 Group, 26 Bound,
  27 Tattoo, 28 Cum Dump, 29 Unfaithful, 30 Cuck, 31 Airhead}

Bool Function Installed() Global
	Return Game.GetModByName("SLSF Reloaded.esp") != 255 || Game.GetLightModByName("SLSF Reloaded.esp") != 65535
EndFunction

; SLSF's name for where the player is ("" outside its fame locations)
String Function CurrentLocation() Global
	If !Installed()
		Return ""
	EndIf
	Return SLSF_Reloaded_LocationManager.GetCurrentFameLocationName()
EndFunction

; all fame values for a location name (SLSF's names, e.g. "Whiterun"); None if unavailable
Int[] Function LocationFame(String locationName) Global
	If !Installed() || locationName == ""
		Return None
	EndIf
	Return SLSF_Reloaded_FameManager.GetLocationFameValues(locationName)
EndFunction

; one fame value at a location (0 if unavailable)
Int Function Fame(String locationName, Int fameType) Global
	Int[] v = LocationFame(locationName)
	If !v || fameType < 0 || fameType >= v.Length
		Return 0
	EndIf
	Return v[fameType]
EndFunction

; one fame value where the player is now
Int Function FameHere(Int fameType) Global
	Return Fame(CurrentLocation(), fameType)
EndFunction

String Function FameName(Int fameType) Global
	String[] n = new String[32]
	n[0] = "Whore"
	n[1] = "Slut"
	n[2] = "Exhibitionist"
	n[3] = "Oral"
	n[4] = "Anal"
	n[5] = "Nasty"
	n[6] = "Pregnant"
	n[7] = "Dominant"
	n[8] = "Submissive"
	n[9] = "Sadist"
	n[10] = "Masochist"
	n[11] = "Gentle"
	n[12] = "Likes Men"
	n[13] = "Likes Women"
	n[14] = "Likes Altmer"
	n[15] = "Likes Argonian"
	n[16] = "Likes Bosmer"
	n[17] = "Likes Breton"
	n[18] = "Likes Dunmer"
	n[19] = "Likes Imperial"
	n[20] = "Likes Khajiit"
	n[21] = "Likes Nord"
	n[22] = "Likes Orc"
	n[23] = "Likes Redguard"
	n[24] = "Bestiality"
	n[25] = "Group"
	n[26] = "Bound"
	n[27] = "Tattoo"
	n[28] = "Cum Dump"
	n[29] = "Unfaithful"
	n[30] = "Cuck"
	n[31] = "Airhead"
	If fameType < 0 || fameType > 31
		Return "?"
	EndIf
	Return n[fameType]
EndFunction
