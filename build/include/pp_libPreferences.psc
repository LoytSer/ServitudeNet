Scriptname pp_libPreferences extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project 2.2.2 поставляется лишь в виде .pex (родитель -
pp_eventQuestBase). Члены восстановлены по вызовам из pp_marriageMain,
pp_config и pc_SpouseMCM; setup и reinitalizeAllActors (0.26.0) - по вызовам
из pp_lib, сверены с .pex (papyrus read): обе None, без параметров. initActor
в .pex: (Actor npc, Bool force); у force значение по умолчанию false (выпущенный
pp_lib.pex в update передаёт его явно), pp_lib так и зовёт.}

Int property numPrefs = 0 auto hidden

function initActor(Actor akActor, Bool force = False)
endFunction

function setup()
endFunction

function reinitalizeAllActors()
endFunction

bool function isActorInitialized(Actor akActor)
  return false
endFunction

String function getPrefenceName(Int index)
  return ""
endFunction

Int function getActorPrefenceWeight(Actor akActor, Int index)
  return 0
endFunction

function setActorPreferenceWeight(Actor akActor, Int index, Int value)
endFunction
