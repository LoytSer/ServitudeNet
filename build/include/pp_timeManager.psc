Scriptname pp_timeManager extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project 2.2.2 поставляется лишь в виде .pex. Объявлены только
вызовы, используемые в патче; тела не нужны. Сигнатуры сверены с .pex:
Papyrus проверяет типы аргументов в рантайме, ошибка в объявлении гасит
весь вызов (см. 0.6.4 в ROADMAP: waitGameTimeNoJump с Form вместо Message
молча отключал ускорение времени у ярла).}

; real .pex: waitGameTimeNoJump(float Hours, string callback, Message jumpMsg,
;                               bool speedup, int maxSeedupTimeScale)
function waitGameTimeNoJump(float hours, string callback, Message jumpMsg, bool speedup, int maxSeedupTimeScale)
endFunction
