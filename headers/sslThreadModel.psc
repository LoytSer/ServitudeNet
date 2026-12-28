Scriptname sslThreadModel extends Quest Hidden
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал — SexLab Framework (поток сцены). Объявлены только вызовы из
pp_lib (startKissScene); сигнатуры сверены с настоящим исходником
"Skyrim mods\SexLab\scripts\Source\sslThreadModel.psc" (строки 312-1555).
Тела заглушки возвращают "пусто": в игре стоит настоящий скрипт.}

Bool function AddActors(Actor[] ActorList, Actor VictimActor = none)
  return false
endFunction

function SetStrip(Actor ActorRef, bool[] StripSlots)
endFunction

function SetAnimations(sslBaseAnimation[] AnimationList)
endFunction

function DisableBedUse(bool disabling = true)
endFunction

function CenterOnObject(ObjectReference CenterOn, bool resync = true)
endFunction

function SetHook(string AddHooks)
endFunction

sslThreadController function StartThread()
  return none
endFunction
