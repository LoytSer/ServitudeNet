Scriptname pc_PNO Hidden
{Mothra's Petplay - bridge to Private Needs - Orgasm (Private Needs - Orgasm.esp). Everything here is
 safe without it: Installed() is False and Bladder() comes back -1. Never required.}

String Function Plugin() Global
	Return "Private Needs - Orgasm.esp"
EndFunction

Bool Function Installed() Global
	Return Game.GetModByName("Private Needs - Orgasm.esp") != 255 || Game.GetLightModByName("Private Needs - Orgasm.esp") != 65535
EndFunction

PNO_ConfigScript Function Config() Global
	If !Installed()
		Return None
	EndIf
	Return Game.GetFormFromFile(0x87C, "Private Needs - Orgasm.esp") as PNO_ConfigScript
EndFunction

; bladder fullness in percent (100 = level 5, "full"; it can go up to 200), -1 = not tracked
Float Function Bladder() Global
	PNO_ConfigScript c = Config()
	If !c || !c.registerToggleVal || !c.bladdertoggleVal
		Return -1.0
	EndIf
	Return c.bladdercontent * 100.0 / 600.0
EndFunction

; PNO's own "relieve yourself" sequence (strip, squat, pee, redress) - no hotkey needed
Function Pee(Actor who) Global
	Int h = ModEvent.Create("PNO_ExcreteAnimStart")
	If h
		ModEvent.PushInt(h, 1)
		ModEvent.PushForm(h, who)
		ModEvent.PushForm(h, None)
		ModEvent.Send(h)
	EndIf
EndFunction

; PNO's own "public urination is a crime" level, read only (0 = off). Mothra's Petplay never changes
; PNO's settings - it has its own law (Laws page) and asks you to turn this one off.
Int Function CrimeLevel() Global
	PNO_ConfigScript c = Config()
	If !c
		Return 0
	EndIf
	Return c.CrimeSanitaryLv
EndFunction
