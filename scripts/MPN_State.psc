Scriptname MPN_State Hidden
{Ключи StorageUtil и резолверы квестов Mothra's Petplay. Только глобальные
функции; все ключи мода начинаются с MPN_ и лежат на None, кроме MPN_IsOwner
(на актере-владельце). }

; --- ключи StorageUtil ---
String Function KeyAI() Global
    Return "MPN_AI"
EndFunction

String Function KeyIsOwner() Global              ; на актере-владельце
    Return "MPN_IsOwner"
EndFunction

String Function KeySavedChances() Global         ; 1 = ванильные шансы сохранены
    Return "MPN_ChancesSaved"
EndFunction

; --- FormID квестов MothrasPetplay.esp ---
Int Function FormIDDeals() Global
    Return 0x00199B4A    ; pc_DealsQuest
EndFunction

Int Function FormIDOwner() Global
    Return 0x00199C27    ; pc_Owner
EndFunction

Int Function FormIDEventManager() Global
    Return 0x015259      ; pp_eventManager
EndFunction

Int Function FormIDPetQuests() Global
    Return 0x00199C0E    ; pc_PetQuests (квест "Mothra's Petplay - Pet Quests")
EndFunction

Int Function FormIDDungeonKW() Global
    Return 0x000130DB    ; LocTypeDungeon (Skyrim.esm; сверен по дампу pp_baseEvents)
EndFunction

; --- резолверы ---
pc_DealsQuest Function Deals() Global
    Return Game.GetFormFromFile(FormIDDeals(), "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

pc_Owner Function OwnerQ() Global
    Return Game.GetFormFromFile(FormIDOwner(), "MothrasPetplay.esp") as pc_Owner
EndFunction

pp_eventManager Function Em() Global
    Return Game.GetFormFromFile(FormIDEventManager(), "MothrasPetplay.esp") as pp_eventManager
EndFunction

pc_PetQuests Function PQ() Global
    Return Game.GetFormFromFile(FormIDPetQuests(), "MothrasPetplay.esp") as pc_PetQuests
EndFunction

; --- каталоги источников (граница ядра, инвариант 0.13.0; с 0.14.0 источник
; отдаёт каталог, а не пул): ядро (MPN_Bridge) собирает ивенты из источников
; и не трогает квесты MP напрямую. Каталог - строка "name|tags|code|text" по
; КАЖДОМУ ивенту источника, включая блокнутый: правду о своей механике
; сообщает сам источник - той же функцией, что отказывает действию.
; Граница "ядро может звать плагин - никогда наоборот" проходит здесь: при
; выделении MP в отдельный плагин эти тела переедут в его скрипт, а вызовы
; ядра останутся. Нет MP - пустой каталог, ядро просто не покажет этих позиций.
String[] Function MPDealCatalog() Global
    pc_DealsQuest d = Deals()
    If !d
        Return Utility.CreateStringArray(0)
    EndIf
    Return d.MPN_DealCatalog()
EndFunction

String[] Function MPEventCatalog() Global
    pp_eventManager em = Em()
    If !em
        Return Utility.CreateStringArray(0)
    EndIf
    Return em.MPN_EventCatalog()
EndFunction

String[] Function MPErrandCatalog() Global
    pc_PetQuests pq = PQ()
    If !pq
        Return Utility.CreateStringArray(0)
    EndIf
    Return pq.MPN_ErrandCatalog()
EndFunction

; PETPLAY-AI (0.21.0): каталог трюков MP - разовые действия вида trick
; (внутри MP это мгновенные сделки: происходят сразу, слота не занимают)
String[] Function MPTrickCatalog() Global
    pc_DealsQuest d = Deals()
    If !d
        Return Utility.CreateStringArray(0)
    EndIf
    Return d.MPN_TrickCatalog()
EndFunction

; Ключевое слово ванильных данжей (пещеры, руины, шахты, форты).
Keyword Function DungeonKW() Global
    Return Game.GetFormFromFile(FormIDDungeonKW(), "Skyrim.esm") as Keyword
EndFunction

; Mothra's Petplay установлен и квест сделок доступен.
Bool Function PetplayInstalled() Global
    Return Deals() != None
EndFunction

; AI-режим включён (флаг читает и патч Petplay).
Bool Function IsOn() Global
    Return StorageUtil.GetIntValue(None, KeyAI(), 0) == 1
EndFunction

; Актуальный владелец (None, если питомца нет).
Actor Function Owner() Global
    pc_Owner ow = OwnerQ()
    If ow
        Return ow.Owner()
    EndIf
    Return None
EndFunction

; Это владелец?
Bool Function IsOwner(Actor akActor) Global
    Return akActor != None && akActor == Owner()
EndFunction

; Действие владельца может выполниться: AI-режим включён, SkyrimNet
; совместим, говорит владелец. PETPLAY-AI (0.18.0): одна общая проверка для
; маршрутизатора моста и стартов источников (прежде - две одинаковые копии
; GuardOk в MPN_Actions и MPN_Scenes).
Bool Function GuardOk(Actor akActor) Global
    Return akActor != None && IsOn() && MPN_Compat.IsSkyrimNetCompatible() && IsOwner(akActor)
EndFunction

; Имя питомца (игрока) для текстов событий.
String Function PetName() Global
    Return Game.GetPlayer().GetDisplayName()
EndFunction
