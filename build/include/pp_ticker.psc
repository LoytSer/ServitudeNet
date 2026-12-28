Scriptname pp_ticker extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project 2.2.2 поставляется лишь в виде .pex. Члены восстановлены
по вызовам из pp_marriageMain и pc_Owner (Stop/UnregisterForUpdate — нативные
от Quest, поэтому базовый класс именно Quest). lastTimeHome (0.26.0) - по
вызову из pp_lib: свойство Float, чтение и запись (сверено с .pex).}

Float property lastTimeHome auto hidden

function start()
endFunction

function startTicker()
endFunction

function stopTicker()
endFunction
