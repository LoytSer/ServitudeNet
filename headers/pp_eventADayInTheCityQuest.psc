Scriptname pp_eventADayInTheCityQuest extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал — Pet Project, квест "A Day in the City" (pp_eventADayInTheCityQuest,
поставляется только как .pex). Члены восстановлены по вызовам из
ppc_customEvent09 (cityFeesDone) и pp_eventADayInTheCity (start/isStarting/
isRunning - нативные члены Quest; eventRunning, executeEvent, cleanup).}

GlobalVariable property cityFeesDone auto

Bool property eventRunning = False auto hidden

function executeEvent(pp_baseEvent evt, Bool extended)
endFunction

function cleanup()
endFunction
