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

String Function KeySuspend() Global             ; 1 = мод на паузе (0.23.0)
    Return "MPN_Suspend"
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
; (внутри MP это мгновенные сделки: происходят сразу, слота не занимают).
; PETPLAY-AI (0.23.5): Breeding снова поручение (pc_PetQuests.MPN_ErrandCatalog) -
; решением пользователя; каталог трюков - только сделки MP
String[] Function MPTrickCatalog() Global
    String[] rows = Utility.CreateStringArray(0)
    pc_DealsQuest d = Deals()
    If d
        rows = d.MPN_TrickCatalog()
    EndIf
    Return rows
EndFunction

; PETPLAY-AI (0.22.0): КОНТРАКТ НАСТРОЕК источника. Каталог - строки его
; настроек для вкладки Settings ("категория|id|тип|подпись|значение|мин|макс|
; единица|варианты|условие показа"); ядро их только рисует и не знает, что
; за ними стоит (0.22.1: тип head - подзаголовок внутри категории, строка
; без значения). Запись: id + значение уходят источнику, он правит ТЕ ЖЕ
; значения, что его собственный MCM, и возвращает строки изменившихся
; настроек (саму и вторую половину пары "минимум / максимум"). Нет MP -
; пустой массив.
String[] Function MPSettingsCatalog() Global
    pc_DealsQuest d = Deals()
    If !d
        Return Utility.CreateStringArray(0)
    EndIf
    Return d.MPN_SettingsCatalog()
EndFunction

String[] Function SetMPSetting(String id, Float value) Global
    pc_DealsQuest d = Deals()
    If !d
        Return Utility.CreateStringArray(0)
    EndIf
    Return d.MPN_SetSetting(id, value)
EndFunction

; PETPLAY-AI (0.23.0): пауза мода - законы MP на "allowed" и назад. Копию
; прежних значений держит и возвращает сам источник (pc_DealsQuest), ядро
; только зовёт. Нет MP - нечего делать.
Function MPLawsSuspend() Global
    pc_DealsQuest d = Deals()
    If d
        d.MPN_LawsSuspend()
    EndIf
EndFunction

Function MPLawsRestore() Global
    pc_DealsQuest d = Deals()
    If d
        d.MPN_LawsRestore()
    EndIf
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

; PETPLAY-AI (0.23.0): мод на паузе (тумблер "Suspend the mod" на Core
; панели). Не начинается ничего, владелец не получает ничего (позывы,
; уведомления, промпты, действия), законы MP стоят на "allowed"; идущее
; доходит само. Живёт в сейве.
Bool Function IsSuspended() Global
    Return StorageUtil.GetIntValue(None, KeySuspend(), 0) == 1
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

; PETPLAY-AI (0.23.4): bond владельца целым - так его видит владелец в
; промпте (мост публикует MPN_Bond тем же приведением). "" - владельца нет.
; Читает запись Core панели (MPN_UI.CoreRecord): число bond стоит на Core
; рядом с владельцем - то, что в MCM MP слайдер "Bond".
String Function OwnerBondText() Global
    pc_Owner ow = OwnerQ()
    If !ow || !ow.Owner()
        Return ""
    EndIf
    Return (ow.Bond as Int) as String
EndFunction

; Действие владельца может выполниться: AI-режим включён, SkyrimNet
; совместим, говорит владелец. PETPLAY-AI (0.18.0): одна общая проверка для
; маршрутизатора моста и стартов источников (прежде - две одинаковые копии
; GuardOk в MPN_Actions и MPN_Scenes). PETPLAY-AI (0.23.0): на паузе мода
; отказ тихий, как при выключенном AI-режиме, - владелец и не должен звать.
Bool Function GuardOk(Actor akActor) Global
    Return akActor != None && IsOn() && !IsSuspended() && MPN_Compat.IsSkyrimNetCompatible() && IsOwner(akActor)
EndFunction

; Имя питомца (игрока) для текстов событий.
String Function PetName() Global
    Return Game.GetPlayer().GetDisplayName()
EndFunction
