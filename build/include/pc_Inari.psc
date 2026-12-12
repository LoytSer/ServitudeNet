ScriptName pc_Inari Hidden
{Mothra's Petplay - optional: GR Inari EarsTails SMP (ears and a tail a pet's owner locks on).
The MCM offers one ears and one tail piece (hair color with the bright tip). Any other
Inari piece - or ears / tails from another mod - is worn first and locked with
'Lock the ears / tail I'm wearing'. Nothing here is required: without the plugin
every lookup is None.}

String Function Plugin() Global
	Return "GR Inari EarsTails SMP.esp"
EndFunction

; the plugin is ESL-flagged (a light plugin): GetModByName alone never finds it
Bool Function Installed() Global
	Return Game.GetModByName(Plugin()) != 255 || Game.GetLightModByName(Plugin()) != 65535
EndFunction

; 00_InariEarsHairTipWhite - "Inari Ears - Hair Color with Tips (White)"
Armor Function Ears() Global
	If !Installed()
		Return None
	EndIf
	Return Game.GetFormFromFile(0x00081B, Plugin()) as Armor
EndFunction

; 00_InariTailHairTipWhite - "Inari 1 Tail - Hair Color with Tip (White)"
Armor Function Tail() Global
	If !Installed()
		Return None
	EndIf
	Return Game.GetFormFromFile(0x00081C, Plugin()) as Armor
EndFunction
