Scriptname pp_eventADayInTheCity extends pp_baseEvent

pp_eventADayInTheCityQuest property ditcq auto

bool property extended = false auto

bool function shouldTriggerEnterCity(Location cityLocation)
  return shouldTrigger(cityLocation)
endFunction

bool function shouldTrigger(Location newLocation)
  ; PETPLAY: "A Long Day in the City" (the pet registry / barracks complication) is
  ; replaced by Petplay's own registration (Meeting with the Jarl) - never start it.
  if extended
    return false
  endIf

  if !em.isSpouseNearby()
    return false
  endIf

  if (em.gameHour.getValue() < 9.00 || em.gameHour.getValue() > 16.00)
    return false
  endIf

  ditcq.start()
  Utility.wait(0.1)
  while(ditcq.isStarting())
    em.lib.log("Day in the city is starting...")
    Utility.wait(1.0)
  endWhile

  if (!ditcq.isRunning())
    em.lib.warn("Day in the city failed to start!")
    return false
  endIf

  registerForSingleUpdate(15.0)

  return true
endFunction

function execute()
  ; PETPLAY: never the registry complication
  ditcq.executeEvent(self, false)
endFunction

function onLoadGame()
  if extended
    weight = 0          ; PETPLAY: switched off
  endIf
endFunction

event onUpdate()
  if (ditcq.isRunning() && !ditcq.eventRunning)
    em.lib.log("Day in the city event not triggered, cleaning up running quest")
    ditcq.cleanup()
  endIf
endEvent
