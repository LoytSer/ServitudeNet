Scriptname SexlabUtil Hidden
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал — SexLab Framework (глобальные функции SKSE-скрипта). Члены
восстановлены по вызовам из pp_eventManager, pp_config и pc_DealsQuest.}

Int function IntIfElse(Bool b, Int vTrue, Int vFalse) Global
  if b
    return vTrue
  endIf
  return vFalse
endFunction

Float function FloatIfElse(Bool b, Float vTrue, Float vFalse) Global
  if b
    return vTrue
  endIf
  return vFalse
endFunction

String function StringIfElse(Bool b, String vTrue, String vFalse) Global
  if b
    return vTrue
  endIf
  return vFalse
endFunction
