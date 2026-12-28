Scriptname MiscUtil Hidden
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал — PapyrusUtil (глобальные нативные функции). Сигнатуры сверены с
настоящим исходником "Skyrim mods\SexLab\scripts\Source\MiscUtil.psc"
(в скобках - строки там). ScanCellObjects, ScanCellNPCsByFaction и
PrintConsole (0.26.0) нужны pp_lib.}

Actor[] function ScanCellNPCs(ObjectReference CenterOn, Float radius = 0.0, Keyword HasKeyword = None, Bool IgnoreDead = True) Global
  Actor[] empty = new Actor[1]
  return empty
endFunction

ObjectReference[] function ScanCellObjects(int formType, ObjectReference CenterOn, float radius = 0.0, Keyword HasKeyword = none) Global
  ObjectReference[] empty = new ObjectReference[1]
  return empty
endFunction

Actor[] function ScanCellNPCsByFaction(Faction FindFaction, ObjectReference CenterOn, float radius = 0.0, int minRank = 0, int maxRank = 127, bool IgnoreDead = true) Global
  Actor[] empty = new Actor[1]
  return empty
endFunction

function PrintConsole(string text) Global
endFunction
