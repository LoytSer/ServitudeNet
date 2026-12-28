Scriptname SexLabFramework extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал — SexLab Framework. Члены восстановлены по вызовам из pp_lib,
pp_marriageMain, pc_DealsQuest и pc_PetQuests; сигнатуры сверены с
настоящим исходником "Skyrim mods\SexLab\scripts\Source" (в скобках - строки
там; блок после 3300 - те же подписи в отключённом состоянии). Члены с
меткой 0.26.0 нужны pp_lib, с 0.26.0 он в наборе компиляции.}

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

; 0.26.0, pp_lib: NewThread (85), StartSex (103), StripActor (564),
; GetAnimationsByTags (1018), IsStraight (2395), IsBisexual (2405), IsGay (2415)
sslThreadModel function NewThread(float TimeOut = 30.0)
  return none
endFunction

int function StartSex(Actor[] Positions, sslBaseAnimation[] Anims, Actor Victim = none, ObjectReference CenterOn = none, bool AllowBed = true, string Hook = "")
  return -1
endFunction

Form[] function StripActor(Actor ActorRef, Actor VictimRef = none, bool DoAnimate = true, bool LeadIn = false)
  return none
endFunction

sslBaseAnimation[] function GetAnimationsByTags(int ActorCount, string Tags, string TagSuppress = "", bool RequireAll = true)
  return none
endFunction

bool function IsStraight(Actor ActorRef)
  return false
endFunction

bool function IsBisexual(Actor ActorRef)
  return false
endFunction

bool function IsGay(Actor ActorRef)
  return false
endFunction
