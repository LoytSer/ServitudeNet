Scriptname pp_mpBedDeny extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project 2.2.2 поставляется лишь в виде .pex. Настоящий родитель
- pp_marriageProgressionBase (потомок Quest); здесь Quest, потому что pp_lib
приводит к этому типу квест (marriage.mp as Quest) и больше ничего от
наследования не нужно. Объявлен только вызов из pp_lib (обновление сейва
до 2.0.0: resetBeds) - по .pex (papyrus read): None, без параметров.}

function resetBeds()
endFunction
