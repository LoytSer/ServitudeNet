Scriptname NiOverride Hidden
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал — NetImmerse Override (поставляется с RaceMenu): нативные
глобальные функции. Объявлены только вызовы из pp_lib (каблуки: сдвиг корня
"NPC" - disableHeels / enableHeels, hasNiOverride). Сигнатуры сняты с
настоящего nioverride.pex из игры командой "papyrus read" (компилятор из
туториала SkyrimNet), 2026-12-18: имена, типы и порядок параметров - как
там. Тела заглушки ни на что не влияют: в игре стоит настоящий скрипт.}

Int Function GetScriptVersion() Global
  Return 8
EndFunction

Bool Function HasNodeTransformPosition(ObjectReference akRef, Bool firstPerson, Bool isFemale, String nodeName, String key) Global
  Return False
EndFunction

Function UpdateNodeTransform(ObjectReference akRef, Bool firstPerson, Bool isFemale, String nodeName) Global
EndFunction

Float[] Function GetNodeTransformPosition(ObjectReference akRef, Bool firstPerson, Bool isFemale, String nodeName, String key) Global
  Return None
EndFunction

Function AddNodeTransformPosition(ObjectReference akRef, Bool firstPerson, Bool isFemale, String nodeName, String key, Float[] pos) Global
EndFunction

Bool Function RemoveNodeTransformPosition(ObjectReference akRef, Bool firstPerson, Bool isFemale, String nodeName, String key) Global
  Return False
EndFunction
