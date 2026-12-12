Scriptname SexLabFramework extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал — SexLab Framework. Члены восстановлены по вызовам из pp_lib,
pp_marriageMain, pc_DealsQuest и pc_PetQuests; сигнатуры сверены с
настоящим исходником "Skyrim mods\SexLab\scripts\Source".}

sslThreadController function GetController(Int tid)
  return none
endFunction

; SexLabFramework.psc:139 (реальный исходник)
sslThreadController function QuickStart(Actor Actor1, Actor Actor2 = none, Actor Actor3 = none, Actor Actor4 = none, Actor Actor5 = none, Actor Victim = none, String Hook = "", String AnimationTags = "")
  return none
endFunction

bool function hadSex(Actor akActor)
  return false
endFunction

Int function GetSkill(Actor akActor, String skill)
  return 0
endFunction

Int function getGender(Actor akActor)
  return -1
endFunction
