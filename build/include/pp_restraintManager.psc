Scriptname pp_restraintManager extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project 2.2.2 поставляется лишь в виде .pex. Члены восстановлены
по вызовам из pc_DealsQuest, pc_Owner, pp_config и ppc_customEvent08/09.}

Bool property isCuffed = False auto hidden

bool function isRunning()
  return false
endFunction

function endCuffPeriod()
endFunction

function startMonitor()
endFunction

function stopMonitor()
endFunction

function breakAdjust(float breakDuration)
endFunction

Armor function equipRandomGag()
  return none
endFunction

function removeGag(Armor usedGag)
endFunction

function equipPreferenceOutiftFromSpouse()
endFunction

function removePreferenceOutift()
endFunction
