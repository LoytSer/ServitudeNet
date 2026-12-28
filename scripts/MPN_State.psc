Scriptname MPN_State Hidden
{Ключи StorageUtil и резолверы квестов Mothra's Petplay. Только глобальные
функции; все ключи мода начинаются с MPN_ и лежат на None, кроме MPN_IsOwner
(на актере-владельце). Наш владелец - актёр алиаса OwnerAlias квеста
MPN_Quest (Owner, 0.25.0); владелец по данным Petplay - MPOwner.
С 0.28.0 мод работает и без Mothra's Petplay: файл спрашивается молча
(PetplayInstalled -> PO3_SKSEFunctions.IsPluginFound), резолверы без него
отдают None, обёртки - пустое. }

; --- ключи StorageUtil ---
String Function KeyAI() Global
    Return "MPN_AI"
EndFunction

String Function KeyIsOwner() Global              ; на актере-владельце
    Return "MPN_IsOwner"
EndFunction

String Function KeyIsGuard() Global              ; на актере-страже рядом (мост помечает)
    Return "MPN_IsGuard"
EndFunction

String Function KeySavedChances() Global         ; 1 = ванильные шансы сохранены
    Return "MPN_ChancesSaved"
EndFunction

String Function KeySuspend() Global             ; 1 = мод на паузе (0.23.0)
    Return "MPN_Suspend"
EndFunction

String Function KeyCollar() Global              ; 0 = ошейник самого Petplay, 1..6 = наш список (0.26.0; см. SN_Collar)
    Return "MPN_Collar"
EndFunction

String Function KeyPetplay() Global             ; 1 = Mothra's Petplay установлен и готов (0.28.0; на None и зеркалом на владельце)
    Return "MPN_Petplay"
EndFunction

String Function KeyLawsOn() Global              ; 1 = законы и регистрация включены, 0 = выключены (0.32.0, тумблер "Laws and registration mechanic" на Settings; имя тумблера - с 0.38.0); ключа нет = включены
    Return "MPN_LawsOn"
EndFunction

String Function KeyPatch() Global              ; наши файлы для Petplay: 1 на месте, 0 их нет, 2 квеста Petplay нет; не задан - ещё не спрашивали (0.28.1; см. PatchOk)
    Return "MPN_PatchOk"
EndFunction

String Function KeyPatchAsk() Global           ; 0.28.2: число вопроса моста патчу Petplay (см. PatchOk)
    Return "MPN_PatchAsk"
EndFunction

String Function KeyPatchAnswer() Global        ; 0.28.2: ответ патча - KeyPatchAsk * 10 + уровень (см. PatchOk)
    Return "MPN_PatchAnswer"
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

; --- наш квест (ServitudeNet.esp; мод с флагом ESL - локальный FormID) ---
Int Function FormIDQuest() Global
    Return 0x000800     ; MPN_Quest (сверено: spriggit/ServitudeNet/Quests)
EndFunction

; PETPLAY-AI (0.36.0): форма из чужого файла - один раз за сеанс игры, дальше
; из памяти (ключ "MPN_Form|<tag>"). GetFormFromFile в большом load order
; стоит десятки миллисекунд, а каталоги правил звали его около семидесяти
; раз за каждую сборку списков (каждое наше правило искало библиотеку Devious
; Devices и списки устройств, каждая сделка Petplay - списки устройств).
; Найденное запоминается в StorageUtil; не найденное - нет (у отсутствующего
; файла его и не спрашивают - IsPluginFound у вызывающего). При загрузке
; кэш снимается (ForgetForms): load order мог измениться, формы ищутся заново
Form Function CachedForm(Int id, String esp, String tag) Global
    String key = "MPN_Form|" + tag
    Form f = StorageUtil.GetFormValue(None, key, None)
    If !f
        f = Game.GetFormFromFile(id, esp)
        If f
            StorageUtil.SetFormValue(None, key, f)
        EndIf
    EndIf
    Return f
EndFunction

; PETPLAY-AI (0.36.0): кэш форм - с нуля (зовёт мост при каждой загрузке)
Function ForgetForms() Global
    StorageUtil.ClearFormValuePrefix("MPN_Form|")
EndFunction

; --- резолверы ---
; 0.28.0: без Mothra's Petplay все четыре молча отдают None - файл не
; спрашивается вовсе (GetFormFromFile по отсутствующему файлу пишет ошибку в
; лог на каждом вызове). Обёртки ниже это уже умеют: нет квеста - пусто.
; PETPLAY-AI (0.28.1): "Petplay стоит, а файлов ServitudeNet для него нет"
; (мод поставили без модуля интеграции - или патчи старее, чем требует мост)
; - для всего мода то же, что "Petplay нет": наши функции на квестах Petplay
; отсутствуют, и вызов каждой был бы ошибкой движка. Отличает это PatchOk().
; PETPLAY-AI (0.28.3): две проверки ПОСЛЕДОВАТЕЛЬНЫЕ, каждая со своим EndIf. В 0.28.1-0.28.2 вторая стояла внутри первой (If / Return / If / EndIf / EndIf): при установленном Petplay первая перепрыгивала на возврат объекта, и PatchOk не спрашивался вовсе - мод шёл по пути «с Petplay» и звал несуществующие функции. Papyrus вложенность не показывает - проверять прыжками в дизассемблере.
pc_DealsQuest Function Deals() Global
    If !PetplayInstalled()
        Return None
    EndIf
    If !PatchOk()
        Return None
    EndIf
    Return Game.GetFormFromFile(FormIDDeals(), "MothrasPetplay.esp") as pc_DealsQuest
EndFunction

pc_Owner Function OwnerQ() Global
    If !PetplayInstalled()
        Return None
    EndIf
    If !PatchOk()
        Return None
    EndIf
    Return Game.GetFormFromFile(FormIDOwner(), "MothrasPetplay.esp") as pc_Owner
EndFunction

pp_eventManager Function Em() Global
    If !PetplayInstalled()
        Return None
    EndIf
    If !PatchOk()
        Return None
    EndIf
    Return Game.GetFormFromFile(FormIDEventManager(), "MothrasPetplay.esp") as pp_eventManager
EndFunction

pc_PetQuests Function PQ() Global
    If !PetplayInstalled()
        Return None
    EndIf
    If !PatchOk()
        Return None
    EndIf
    Return Game.GetFormFromFile(FormIDPetQuests(), "MothrasPetplay.esp") as pc_PetQuests
EndFunction

; PETPLAY-AI (0.28.1): на месте ли наши файлы для Mothra's Petplay - семь
; патчей (опция установщика "Mothra's Petplay integration"). Их версию
; отвечает pc_DealsQuest.MPN_PatchLevel; мосту нужна PatchLevel(). Спрашивается
; один раз за сеанс (StorageUtil, сброс в MPN_Bridge.OnGameLoaded): без наших
; файлов вызов MPN_PatchLevel - ошибка движки, она будет одной строкой на
; загрузку, а не на каждом тике. Ответ хранится в KeyPatch: 1 - наши файлы на
; месте; 0 - квест Petplay есть, наших файлов нет (PatchMissing); 2 - квеста
; Petplay нет (мод не стоит, либо его esp лежит, но выключен) - проверять
; нечего.
; 0.28.2: спрашиваем ЗАПИСЬЮ, не возвращаемым значением. Мост пишет случайное
; число (KeyPatchAsk) и зовёт pc_DealsQuest.MPN_PatchLevel; патч записывает
; KeyPatchAsk * 10 + уровень в KeyPatchAnswer. Совпало - наши файлы на месте.
; Функции нет - записи нет. Первый вариант (0.28.1: Int, сравнение ">= 1") в
; прогоне 2026-12-19 без наших файлов ответил "на месте", и в логе не было
; строки об отсутствующем методе. Моё чтение: неудавшийся вызов не записал в
; слот результата ничего, и сравнение прочитало остаток слота - туда же
; компилятор клал FormIDDeals (0x199B4A >= 1). Теперь от поведения движка не
; зависит ничего: случайное число из сейва не повторится, а "спрошено - нет"
; записывается ДО вызова - если вызов оборвёт и эту функцию, вопрос не
; повторится на каждом тике.
; Уровень держится в согласии с pc_DealsQuest.MPN_PatchLevel: 1 - 0.28.2..0.31.0;
; 2 - 0.32.0 (строки законов против копии значений тумблера "Laws and
; registration"); 3 - 0.33.0 (CompleteDealAI без +bond, bond самого Petplay
; заморожен в AI-режиме - pc_Owner.AddBond).
Int Function PatchLevel() Global
    Return 3
EndFunction

Bool Function PatchOk() Global
    Int v = StorageUtil.GetIntValue(None, KeyPatch(), -1)
    If v < 0
        v = 2
        pc_DealsQuest d = Game.GetFormFromFile(FormIDDeals(), "MothrasPetplay.esp") as pc_DealsQuest
        If d
            v = 0
            StorageUtil.SetIntValue(None, KeyPatch(), v)
            Int ask = Utility.RandomInt(1, 100000000)
            StorageUtil.SetIntValue(None, KeyPatchAsk(), ask)
            d.MPN_PatchLevel()
            If StorageUtil.GetIntValue(None, KeyPatchAnswer(), 0) == ask * 10 + PatchLevel()
                v = 1
                StorageUtil.SetIntValue(None, KeyPatch(), v)
            EndIf
        Else
            StorageUtil.SetIntValue(None, KeyPatch(), v)
        EndIf
    EndIf
    Return v == 1
EndFunction

; Petplay стоит, а наших файлов для него нет (мост пишет об этом в лог)
Bool Function PatchMissing() Global
    Return StorageUtil.GetIntValue(None, KeyPatch(), -1) == 0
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

; PETPLAY-AI (0.32.0): законы и регистрация Petplay включены (тумблер "Laws and
; registration" на Settings вкладки Petplay). Выключенные действуют только в
; AI-режиме (см. MPN_Bridge.ApplyLaws): законы стоят на "allowed", визит к двору
; блокнут, владельцу и страже ничего о законах не идёт. Сама регистрация в
; памяти Petplay не трогается - включение возвращает всё как было.
Bool Function LawsOn() Global
    Return StorageUtil.GetIntValue(None, KeyLawsOn(), 1) == 1
EndFunction

; Ключевое слово ванильных данжей (пещеры, руины, шахты, форты).
Keyword Function DungeonKW() Global
    Return Game.GetFormFromFile(FormIDDungeonKW(), "Skyrim.esm") as Keyword
EndFunction

; Файл Mothra's Petplay есть в игре (0.28.0: мод работает и без него).
; Спрашивается молча - PO3_SKSEFunctions.IsPluginFound: GetFormFromFile по
; отсутствующему файлу писал ошибку в лог на каждом тике (26-27 строк за
; сеанс в прогоне без Petplay). Отвечает "да" и на esp, который лежит в Data,
; но выключен в load order; "квесты Petplay действительно находятся, и наши
; файлы на месте" - резолверы (PatchOk) и MPN_Bridge.MPReady, его спрашивают
; пути моста.
Bool Function PetplayInstalled() Global
    Return PO3_SKSEFunctions.IsPluginFound("MothrasPetplay.esp")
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

; Наш владелец (0.25.0): актёр из алиаса OwnerAlias нашего квеста MPN_Quest.
; None - владельца нет. Алиас держит NPC постоянным (он не выгрузится, пока
; игрок далеко) - так же держит владельца и сам Petplay (свой Alias_Spouse).
; Пишет алиас один мост (MPN_Bridge.SetOwner); с владельцем Petplay его сводит
; MPN_Bridge.OwnerSync. Выбор владельца - экран "Owner" панели.
ReferenceAlias Function OwnerAlias() Global
    Quest q = Game.GetFormFromFile(FormIDQuest(), "ServitudeNet.esp") as Quest
    If !q
        Return None
    EndIf
    Return q.GetAliasByName("OwnerAlias") as ReferenceAlias
EndFunction

Actor Function Owner() Global
    ReferenceAlias a = OwnerAlias()
    If a
        Return a.GetActorReference()
    EndIf
    Return None
EndFunction

; Владелец по данным Mothra's Petplay: актёр из алиаса "супруг" его квеста
; pp_marriageMain (квест идёт, стадия >= 200). Спрашивают только мост
; (OwnerSync, ApplyOwnerChange) - остальным владелец нужен наш (Owner).
Actor Function MPOwner() Global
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

; PETPLAY-AI (0.33.0): BOND - число ЯДРА, не Mothra's Petplay (решение
; пользователя 2026-12-19): целое 0..100, 10 на старте отношений, меняют его
; только действия владельца ServitudeNetAdjustBond и ServitudeNetPunishPet.
; Ключ MPN_Bond тот же, что до 0.33.0 нёс зеркало bond Petplay: на старом сейве
; это и есть стартовое число. Флаг MPN_BondSet (1 = число уже наше) отличает
; его от зеркала. Bond самого Petplay мод не читает и не пишет.
String Function KeyBond() Global
    Return "MPN_Bond"
EndFunction

String Function KeyBondSet() Global
    Return "MPN_BondSet"
EndFunction

Bool Function HasBond() Global
    Return StorageUtil.GetIntValue(None, KeyBondSet(), 0) == 1
EndFunction

Int Function Bond() Global
    If !HasBond()
        Return 0
    EndIf
    Return StorageUtil.GetIntValue(None, KeyBond(), 0)
EndFunction

Function BondSet(Int v) Global
    StorageUtil.SetIntValue(None, KeyBond(), PapyrusUtil.ClampInt(v, 0, 100))
    StorageUtil.SetIntValue(None, KeyBondSet(), 1)
EndFunction

; Владелец ушёл - число забывается (любое начало отношений - снова 10)
Function BondForget() Global
    StorageUtil.UnSetIntValue(None, KeyBond())
    StorageUtil.UnSetIntValue(None, KeyBondSet())
EndFunction

; Изменение с обрезкой по краям 0..100. Возвращает, на сколько число сдвинулось
; на деле (0 - упёрлось в край: уведомления игроку нет)
Int Function BondChange(Int delta) Global
    Int old = Bond()
    BondSet(old + delta)
    Return Bond() - old
EndFunction

; Перенос старого сейва (раз за сейв; повторный вызов ничего не делает): флага
; нет, а под ключом MPN_Bond лежит зеркало bond Petplay. Есть владелец - число
; остаётся, каким его видел игрок (в пределах 0..100; ключа не было - 10);
; владельца нет - забывается.
Function BondAdopt(Bool hasOwner) Global
    If HasBond()
        Return
    EndIf
    If hasOwner
        BondSet(StorageUtil.GetIntValue(None, KeyBond(), 10))
    Else
        BondForget()
    EndIf
EndFunction

; PETPLAY-AI (0.23.4): bond владельца целым - так его видит владелец в промпте
; и запись Core панели (MPN_UI.CoreRecord): число bond стоит на Core рядом с
; владельцем. "" - владельца нет.
; PETPLAY-AI (0.33.0): читает наше число (Bond); на старом сейве, пока мост не
; успел его перенести, переносит сам (BondAdopt) - панель не показывает ноль.
String Function OwnerBondText() Global
    If !Owner()
        Return ""
    EndIf
    BondAdopt(True)
    Return Bond() as String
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
