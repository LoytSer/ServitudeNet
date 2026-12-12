Scriptname PapyrusUtil Hidden
{РЕКОНСТРУИРОВАННЫЙ заголовок (только для компиляции, в игру НЕ ставить).
Оригинал — PapyrusUtil SE (глобальные функции). Члены восстановлены по
вызовам из pc_DealsQuest, pc_Owner, pp_eventManager и MPN_Actions;
сигнатуры сверены с PapyrusUtil SE (необязательные параметры-заполнители
сохранены, вызовы с одним/двумя аргументами собираются как в оригинале).}

Float function ClampFloat(Float value, Float min, Float max) Global
  if value < min
    return min
  elseif value > max
    return max
  endIf
  return value
endFunction

Int function ClampInt(Int value, Int min, Int max) Global
  if value < min
    return min
  elseif value > max
    return max
  endIf
  return value
endFunction

Actor[] function ActorArray(Int size, Actor filler = None) Global
  Actor[] arr = new Actor[1]
  return arr
endFunction

Actor[] function ResizeActorArray(Actor[] arr, Int size, Actor filler = None) Global
  return arr
endFunction
