Scriptname pp_libPreferences extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project 2.2.2 поставляется лишь в виде .pex. Члены восстановлены
по вызовам из pp_marriageMain, pp_config и pc_SpouseMCM.}

Int property numPrefs = 0 auto hidden

function initActor(Actor akActor)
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
