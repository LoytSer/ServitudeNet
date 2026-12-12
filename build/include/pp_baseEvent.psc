Scriptname pp_baseEvent extends ReferenceAlias
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project 2.2.2 поставляется лишь в виде .pex. Члены восстановлены
по использованию в pp_eventManager, ppc_eventSlot, pp_eventADayInTheCity
и pc_DealsQuest. Свойство lib у базового класса ОТСУТСТВУЕТ (ppc_eventSlot
объявляет своё — переопределение в Papyrus запрещено, значит в родителе его нет).}

; --- параметры события (заполняются в describe()) ---
String property eventName = "" auto      ; уникальное имя события
Int property weight = 50 auto            ; вес выбора, 0 = выключено
Bool property shortEvent = true auto     ; короткий или длинный откат
Bool property adultery = false auto      ; требует разрешения на измену
String property infoText = "" auto       ; описание для MCM

; --- ссылка на менеджер событий (заполняется квестом) ---
pp_eventManager property em auto

; --- жизненный цикл события ---
function eventStart()
endFunction

function eventDone()
endFunction

function execute()
endFunction

function onLoadGame()
endFunction

bool function shouldTriggerEnterCity(Location cityLocation)
  return false
endFunction

bool function shouldTriggerEnterLocation(Location oldLocation, Location newLocation)
  return false
endFunction

bool function shouldTriggerWakeUp(float daysSlept, bool interrupted)
  return false
endFunction

bool function shouldTriggerPoll()
  return false
endFunction
