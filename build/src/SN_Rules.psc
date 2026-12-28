Scriptname SN_Rules Hidden
{Собственные правила ядра (0.34.0) - правила-устройства: надеть устройство
Devious Devices на срок и снять его. Первое - Gag (0.34.0); с 0.34.2 - все
правила-девайсы Mothra's Petplay, которые работали (20 строк таблицы; Nipple
clamps не переносилось - у Petplay для него нет списка устройств). С 0.37.0 -
первое правило-задача, Naked (строка без устройства), и проверка нарушений
своих правил - в ядре. ЯДРО:
только Devious Devices и ванильные формы, без типов Mothra's Petplay. Только
глобальные функции.

ТАБЛИЦА: одно правило - по строке в Name / KeywordOf / Group / Other /
OneLiner (срок и тег - Heavy). Новое правило-устройство - по строке в каждой
из них, логика общая. Правило-задача (Task: Naked, 0.37.0) - строка без
устройства: жизненный цикл тот же, надевать и снимать нечего, зато оно
нарушается, пока питомец делает запретное (см. раздел «Нарушения»). Другие
правила-задачи (еда, crawl) - потом, по слову пользователя. Имена -
единообразные (решение пользователя, 0.34.2); Replaces знает прежние имена
Petplay.

Как живёт правило (поведение Petplay, теперь - без него):
- старт: маршрутизатор моста (MPN_Bridge.StartRule) по полю источника "core"
  строки вида "rule" -> Start: случайное устройство из групп списков
  случайных устройств DD, которые правило называет; годится только девайс
  самого DD и только своего типа (0.34.1, см. Pick); LockDevice; фаза 1,
  конец = сейчас + часы (игровое время; ожидание и сон считаются);
- тяжёлый бондаж (Armbinder, Elbowbinder, Yoke, Pet suit, Straitjacket; тег
  heavy, 4 часа) - как у Petplay: не поверх уже надетого тяжёлого и только в
  городе, посёлке или дома; последнее - правило игрока на Core («Disable
  heavy bondage outside towns», по умолчанию включено, ключ "MPN_Rule|heavy");
- списки: PublishOnPet пишет правило в список пула (MPN_RulesNow) - отсюда
  лимит правил, код "active" его строки каталога и "Active rules" на панели;
  DealsText - строка "Rules on your pet right now" промпта;
- срок вышел (Tick, зовёт тик моста): фаза 2 - устройство остаётся, событие
  "kept" и реплика владельцу "no longer in effect ... ServitudeNetCompleteRule";
- слово владельца: Complete (фаза 2) или End (фаза 1) - устройство снято;
  три игровых часа без слова - снимается само (событие "closed");
- AI-режим выключен, конец отношений, смена владельца: Release - всё
  снимается молча.
Уведомление игроку - ровно одно на снятие, по причине: владелец снял
("takes the ... off"), само ("is over - the ... comes off"), Release - ничего.

Число часов - настройка игрока (карточка правила, поле "Lasts"; ключ
"MPN_Hours|rule|<имя>"), по умолчанию - DefaultHours (тяжёлый бондаж - 4,
остальное - 12). Когда владелец начнёт выбирать время сам, его выбор ляжет
на то же число.

Состояние - ключи на None по имени правила (переживает сейв): "MPN_CRule|P|
<имя>" фаза (0 нет, 1 идёт, 2 истекло - ждёт слова, 3 снять), "MPN_CRule|E|
<имя>" конец (игровое время, дни), "MPN_CRule|I|<имя>" и "MPN_CRule|R|<имя>" -
инвентарный и надеваемый предметы, "MPN_CRule|W|<имя>" - реальное время, когда
взведено слово владельцу (0 - не взведено).

Устройство DD - два предмета: инвентарный (его принимает LockDevice) и
надеваемый (на нём ключевое слово). Снимаем как Petplay: UnlockDevice с
destroyDevice = True - предмет уничтожается, в сумке не остаётся. Ловушки DD
(из его исходников): LockDevice при уже надетом устройстве того же типа -
холостая, но возвращает True (проверяем до надевания и после); в открытом
инвентаре DD показывает меню устройства. Вторая ловушка (0.34.3): GetWornDevice
ищет предмет только по ГЛАВНОМУ слову его скрипта - у части правил оно не слово
правила (см. OnPet).}

; ===========================================================================
; Таблица правил
; ===========================================================================

Int Function Count() Global
    Return 21
EndFunction

; Порядок строк - сверху вниз по телу, лёгкие, затем тяжёлые; последней -
; правило-задача (0.37.0)
String Function Name(Int i) Global
    If i == 0
        Return "Gag"
    ElseIf i == 1
        Return "Blindfold"
    ElseIf i == 2
        Return "Hood"
    ElseIf i == 3
        Return "Arm cuffs"
    ElseIf i == 4
        Return "Leg cuffs"
    ElseIf i == 5
        Return "Bondage gloves"
    ElseIf i == 6
        Return "Bondage mittens"
    ElseIf i == 7
        Return "Bondage boots"
    ElseIf i == 8
        Return "Harness"
    ElseIf i == 9
        Return "Corset"
    ElseIf i == 10
        Return "Nipple piercings"
    ElseIf i == 11
        Return "Vaginal piercings"
    ElseIf i == 12
        Return "Anal plug"
    ElseIf i == 13
        Return "Hobble skirt"
    ElseIf i == 14
        Return "Ankle shackles"
    ElseIf i == 15
        Return "Armbinder"
    ElseIf i == 16
        Return "Elbowbinder"
    ElseIf i == 17
        Return "Yoke"
    ElseIf i == 18
        Return "Pet suit"
    ElseIf i == 19
        Return "Straitjacket"
    ElseIf i == 20
        Return "Naked"
    EndIf
    Return ""
EndFunction

; Номер правила в таблице (-1 = такого имени нет)
Int Function Index(String name) Global
    Int i = 0
    While i < Count()
        If Name(i) == name
            Return i
        EndIf
        i += 1
    EndWhile
    Return -1
EndFunction

; PETPLAY-AI (0.37.0): правило-задача - строка таблицы без устройства: ничего
; не надевается, а нарушается, пока питомец делает то, что правило запрещает
; (первое - Naked, вместо «Naked in town» Mothra's Petplay). Жизненный цикл
; тот же (фазы 1-2-3), только без предмета
Bool Function Task(String name) Global
    Return name == "Naked"
EndFunction

; Тяжёлый бондаж (тег heavy): руки за спиной или всё тело
Bool Function Heavy(String name) Global
    Return name == "Armbinder" || name == "Elbowbinder" || name == "Yoke" || name == "Pet suit" || name == "Straitjacket"
EndFunction

; Теги правила - поле тегов его строки каталога. PETPLAY-AI (0.41.0): device -
; правило надевает устройство Devious Devices (вся таблица, кроме
; правила-задачи), heavy - тяжёлый бондаж (Heavy). Эти два слова читает
; карточка игрока (MPN_UI.EventRecord несёт теги странице); ядру из тегов
; принадлежат только town и instant (MPN_Blocks.CoreBlock / WhereText)
String Function Tags(String name) Global
    If Task(name)
        Return ""
    ElseIf Heavy(name)
        Return "device,heavy"
    EndIf
    Return "device"
EndFunction

; Правило из таблицы (и его устройства DD в этой сборке доступны).
; PETPLAY-AI (0.37.0): правило-задача устройства не надевает - идёт всегда,
; без Devious Devices тоже
Bool Function Owns(String name) Global
    If Task(name)
        Return True
    EndIf
    Return KeywordOf(name) && Group(Lists(), name, 0)
EndFunction

; Имя, под которым правило знал Mothra's Petplay, - своё или прежнее (0.34.2):
; так его копия уходит из каталога Petplay (MPN_Bridge.WithoutCoreRules).
; "Vaginal piercing" - теперь Vaginal piercings; "Arm and leg cuffs" - теперь
; два правила, Arm cuffs и Leg cuffs.
; PETPLAY-AI (0.37.0): "Naked in town" Petplay - теперь правило-задача Naked
; (проверка везде, а не только в городе; без его предупреждения и его льготы
; по закону о наготе - ту читает его модуль из факта ядра MPN_PetNaked)
; PETPLAY-AI (0.36.0): своё имя ищется в одной строке таблицы (NamesLine) -
; одним поиском; каталог Petplay спрашивает это о каждой своей сделке ещё до
; того, как считать её строку
Bool Function Replaces(String name) Global
    If name == "Vaginal piercing" || name == "Arm and leg cuffs" || name == "Naked in town"
        Return True
    EndIf
    Return StringUtil.Find(NamesLine(), "|" + name + "|") >= 0
EndFunction

; Все имена таблицы одной строкой, каждое между "|": так целое имя ищется
; одним поиском (Replaces). Держится равной Name(0)..Name(Count() - 1)
String Function NamesLine() Global
    Return "|Gag|Blindfold|Hood|Arm cuffs|Leg cuffs|Bondage gloves|Bondage mittens|Bondage boots|Harness|Corset|Nipple piercings|Vaginal piercings|Anal plug|Hobble skirt|Ankle shackles|Armbinder|Elbowbinder|Yoke|Pet suit|Straitjacket|Naked|"
EndFunction

; Ключевое слово DD - тип устройства правила. None без Devious Devices
Keyword Function KeywordOf(String name) Global
    zadLibs dd = SN_Collar.DD()
    If !dd
        Return None
    EndIf
    If name == "Gag"
        Return dd.zad_DeviousGag
    ElseIf name == "Blindfold"
        Return dd.zad_DeviousBlindfold
    ElseIf name == "Hood"
        Return dd.zad_DeviousHood
    ElseIf name == "Arm cuffs"
        Return dd.zad_DeviousArmCuffs
    ElseIf name == "Leg cuffs"
        Return dd.zad_DeviousLegCuffs
    ElseIf name == "Bondage gloves"
        Return dd.zad_DeviousGloves
    ElseIf name == "Bondage mittens"
        Return dd.zad_DeviousBondageMittens
    ElseIf name == "Bondage boots"
        Return dd.zad_DeviousBoots
    ElseIf name == "Harness"
        Return dd.zad_DeviousHarness
    ElseIf name == "Corset"
        Return dd.zad_DeviousCorset
    ElseIf name == "Nipple piercings"
        Return dd.zad_DeviousPiercingsNipple
    ElseIf name == "Vaginal piercings"
        Return dd.zad_DeviousPiercingsVaginal
    ElseIf name == "Anal plug"
        Return dd.zad_DeviousPlugAnal
    ElseIf name == "Hobble skirt"
        Return dd.zad_DeviousHobbleSkirt
    ElseIf name == "Ankle shackles"
        Return dd.zad_DeviousAnkleShackles
    ElseIf name == "Armbinder"
        Return dd.zad_DeviousArmbinder
    ElseIf name == "Elbowbinder"
        Return dd.zad_DeviousArmbinderElbow
    ElseIf name == "Yoke"
        Return dd.zad_DeviousYoke
    ElseIf name == "Pet suit"
        Return dd.zad_DeviousPetSuit
    ElseIf name == "Straitjacket"
        Return dd.zad_DeviousStraitJacket
    EndIf
    Return None
EndFunction

; Типы DD, с которыми устройство правила - уже не только оно: надеваемая
; часть с таким словом не годится. Повязка-капюшон, harness с поясом
; целомудрия / ошейником / корсетом, straitjacket с hobble skirt; для Gag -
; капюшон и повязка. Ключевые слова, которые DD даёт самому девайсу правила,
; сюда не попадают (митенки несут и Gloves, кандалы - и LegCuffs). None без
; Devious Devices или больше нет
Keyword Function Other(zadLibs dd, String name, Int i) Global
    If !dd
        Return None
    EndIf
    If name == "Gag"
        If i == 0
            Return dd.zad_DeviousHood
        ElseIf i == 1
            Return dd.zad_DeviousBlindfold
        EndIf
    ElseIf name == "Blindfold"
        If i == 0
            Return dd.zad_DeviousHood
        EndIf
    ElseIf name == "Harness"
        If i == 0
            Return dd.zad_DeviousBelt
        ElseIf i == 1
            Return dd.zad_DeviousCollar
        ElseIf i == 2
            Return dd.zad_DeviousCorset
        EndIf
    ElseIf name == "Straitjacket"
        If i == 0
            Return dd.zad_DeviousHobbleSkirt
        EndIf
    EndIf
    Return None
EndFunction

; Списки случайных устройств DD (квест zadDeviceLists в Expansion.esm; FormID -
; из исходника Petplay, где он сверен). None без Devious Devices.
; PETPLAY-AI (0.36.0): форма ищется в файле один раз за сеанс (MPN_State.CachedForm) - каталог звал этот поиск на каждом из двадцати правил
zadDeviceLists Function Lists() Global
    If !PO3_SKSEFunctions.IsPluginFound("Devious Devices - Expansion.esm")
        Return None
    EndIf
    Return MPN_State.CachedForm(0x0000CA01, "Devious Devices - Expansion.esm", "DDLists") as zadDeviceLists
EndFunction

; Сколько групп списков DD правило называет
Int Function GroupCount(String name) Global
    zadDeviceLists d = Lists()
    Int n = 0
    While Group(d, name, n)
        n += 1
    EndWhile
    Return n
EndFunction

; Список DD, у которого нет свойства на квесте zadDeviceLists, - по базовому
; FormID в Expansion.esm (сверено по файлу DD NG; так же берёт список костюма
; питомца Mothra's Petplay). PETPLAY-AI (0.36.0): тоже один раз за сеанс
LeveledItem Function ListById(Int base) Global
    Return MPN_State.CachedForm(base, "Devious Devices - Expansion.esm", "DDList" + base) as LeveledItem
EndFunction

; I-я группа списков случайных устройств DD, из которых правило берёт
; устройство - только те группы DD, что и есть само правило (0.34.2, по
; разбору Expansion.esm): общий список не используем, в нём бывают чуждые
; правилу группы и другие моды могут добавить в него своё. Gag - шар,
; кольцо, панель, верёвка, металл, намордник (седьмая группа - маски на всё
; лицо); Bondage boots - без пони-ботов; Armbinder - без верёвочной группы
; (там elbow binder'ы); Corset - без верёвочной (там harness); Straitjacket -
; single и catsuit (платья и legbinder - с hobble skirt). None нет группы
LeveledItem Function Group(zadDeviceLists d, String name, Int i) Global
    If !d
        Return None
    EndIf
    If name == "Gag"
        If i == 0
            Return d.zad_dev_gags_ball
        ElseIf i == 1
            Return d.zad_dev_gags_ring
        ElseIf i == 2
            Return d.zad_dev_gags_panel
        ElseIf i == 3
            Return d.zad_dev_gags_rope
        ElseIf i == 4
            Return d.zad_dev_gags_metal
        ElseIf i == 5
            Return d.zad_dev_gags_muzzle
        EndIf
    ElseIf name == "Blindfold"
        If i == 0
            Return d.zad_dev_blindfolds_leather
        ElseIf i == 1
            Return d.zad_dev_blindfolds_ebonite
        ElseIf i == 2
            Return ListById(0x05469A)
        EndIf
    ElseIf name == "Hood"
        If i == 0
            Return d.zad_dev_hoods
        EndIf
    ElseIf name == "Arm cuffs"
        If i == 0
            Return d.zad_dev_armcuffs_leather
        ElseIf i == 1
            Return d.zad_dev_armcuffs_ebonite
        ElseIf i == 2
            Return d.zad_dev_armcuffs_metal
        ElseIf i == 3
            Return d.zad_dev_armcuffs_rope
        EndIf
    ElseIf name == "Leg cuffs"
        If i == 0
            Return d.zad_dev_legcuffs_leather
        ElseIf i == 1
            Return d.zad_dev_legcuffs_ebonite
        ElseIf i == 2
            Return d.zad_dev_legcuffs_metal
        ElseIf i == 3
            Return d.zad_dev_legcuffs_rope
        EndIf
    ElseIf name == "Bondage gloves"
        If i == 0
            Return d.zad_dev_gloves_leather
        ElseIf i == 1
            Return d.zad_dev_gloves_ebonite
        EndIf
    ElseIf name == "Bondage mittens"
        If i == 0
            Return d.zad_dev_mittens_ebonite
        ElseIf i == 1
            Return d.zad_dev_mittens_leather
        EndIf
    ElseIf name == "Bondage boots"
        If i == 0
            Return d.zad_dev_boots_leather
        ElseIf i == 1
            Return d.zad_dev_boots_ebonite
        ElseIf i == 2
            Return d.zad_dev_boots_metal
        EndIf
    ElseIf name == "Harness"
        If i == 0
            Return d.zad_dev_harnesses_leather
        ElseIf i == 1
            Return d.zad_dev_harnesses_ebonite
        ElseIf i == 2
            Return d.zad_dev_harnesses_rope
        ElseIf i == 3
            Return d.zad_dev_harnesses_metal
        EndIf
    ElseIf name == "Corset"
        If i == 0
            Return ListById(0x0546A6)
        ElseIf i == 1
            Return ListById(0x0546A7)
        EndIf
    ElseIf name == "Nipple piercings"
        If i == 0
            Return d.zad_dev_piercings_nipple
        EndIf
    ElseIf name == "Vaginal piercings"
        If i == 0
            Return d.zad_dev_piercings_vaginal
        EndIf
    ElseIf name == "Anal plug"
        If i == 0
            Return d.zad_dev_plugs_anal
        EndIf
    ElseIf name == "Hobble skirt"
        If i == 0
            Return ListById(0x0038CC)
        ElseIf i == 1
            Return d.zad_dev_suits_hobbledresses_leather
        ElseIf i == 2
            Return d.zad_dev_suits_hobbledresses_ebonite
        EndIf
    ElseIf name == "Ankle shackles"
        If i == 0
            Return d.zad_dev_ankleshackles
        EndIf
    ElseIf name == "Armbinder"
        If i == 0
            Return d.zad_dev_armbinders_leather
        ElseIf i == 1
            Return d.zad_dev_armbinders_ebonite
        EndIf
    ElseIf name == "Elbowbinder"
        If i == 0
            Return d.zad_dev_elbowbinders_leather
        ElseIf i == 1
            Return d.zad_dev_elbowbinders_rope
        ElseIf i == 2
            Return d.zad_dev_elbowbinders_ebonite
        EndIf
    ElseIf name == "Yoke"
        If i == 0
            Return d.zad_dev_yokes
        EndIf
    ElseIf name == "Pet suit"
        If i == 0
            Return ListById(0x000022ED)
        EndIf
    ElseIf name == "Straitjacket"
        If i == 0
            Return d.zad_dev_suits_straitjackets_single
        ElseIf i == 1
            Return d.zad_dev_suits_straitjackets_catsuit
        EndIf
    EndIf
    Return None
EndFunction

; Срок по умолчанию, игровых часов (решение пользователя, 0.34.2): тяжёлый
; бондаж - 4, остальное - 12. Настройка игрока "Lasts" на карточке правила и
; будущее время от владельца ложатся поверх
Int Function DefaultHours(String name) Global
    If Heavy(name)
        Return 4
    EndIf
    Return 12
EndFunction

; ===========================================================================
; Срок: настройка игрока
; ===========================================================================

String Function KeyHours(String name) Global
    Return "MPN_Hours|rule|" + name
EndFunction

; Границы срока на карточке (поле "Lasts")
Int Function MinHours() Global
    Return 1
EndFunction

Int Function MaxHours() Global
    Return 48
EndFunction

Int Function Hours(String name) Global
    Return PapyrusUtil.ClampInt(StorageUtil.GetIntValue(None, KeyHours(name), DefaultHours(name)), MinHours(), MaxHours())
EndFunction

Function SetHours(String name, Int h) Global
    StorageUtil.SetIntValue(None, KeyHours(name), PapyrusUtil.ClampInt(h, MinHours(), MaxHours()))
EndFunction

String Function HoursText(Int h) Global
    If h == 1
        Return "1 hour"
    EndIf
    Return (h as String) + " hours"
EndFunction

; ===========================================================================
; Каталог и причина блока
; ===========================================================================

; Однострочник голосом владельца (строка списка "Имя - ..."); тексты
; согласованы с пользователем (0.34.0, 0.34.2, 0.37.0, 0.40.0)
; PETPLAY-AI (0.40.0): формулировки пользователя - наручники и браслеты на
; ноги ничего не сковывают ("non-restrictive"), пет-костюм запирается
; PETPLAY-AI (0.40.1): каждая подсказка начинается с заглавной буквы (слово
; пользователя 25.12.2026); срок - числом, как и был
String Function OneLiner(String name) Global
    String h = HoursText(Hours(name))
    If name == "Gag"
        Return "Silence your pet with a gag for " + h
    ElseIf name == "Blindfold"
        Return "Blindfold your pet for " + h
    ElseIf name == "Hood"
        Return "Hood your pet for " + h
    ElseIf name == "Arm cuffs"
        Return "Put non-restrictive cuffs on your pet's wrists for " + h
    ElseIf name == "Leg cuffs"
        Return "Put non-restrictive cuffs on your pet's ankles for " + h
    ElseIf name == "Bondage gloves"
        Return "Lock gloves on your pet's hands for " + h
    ElseIf name == "Bondage mittens"
        Return "Lock mittens on your pet's hands for " + h
    ElseIf name == "Bondage boots"
        Return "Lock bondage boots on your pet's feet for " + h
    ElseIf name == "Harness"
        Return "Strap a harness on your pet for " + h
    ElseIf name == "Corset"
        Return "Lace a corset on your pet for " + h
    ElseIf name == "Nipple piercings"
        Return "Lock piercings on your pet's nipples for " + h
    ElseIf name == "Vaginal piercings"
        Return "Lock piercings between your pet's legs for " + h
    ElseIf name == "Anal plug"
        Return "Put an anal plug in your pet for " + h
    ElseIf name == "Hobble skirt"
        Return "Hobble your pet with a tight skirt for " + h
    ElseIf name == "Ankle shackles"
        Return "Shackle your pet's ankles for " + h
    ElseIf name == "Armbinder"
        Return "Bind your pet's arms in an armbinder for " + h
    ElseIf name == "Elbowbinder"
        Return "Bind your pet's elbows together for " + h
    ElseIf name == "Yoke"
        Return "Lock a yoke on your pet for " + h
    ElseIf name == "Pet suit"
        Return "Lock a pet suit on your pet for " + h
    ElseIf name == "Straitjacket"
        Return "Strap your pet into a straitjacket for " + h
    ElseIf name == "Naked"
        ; PETPLAY-AI (0.37.0): формулировка пользователя (моё пояснение про девайсы он снял)
        ; PETPLAY-AI (0.40.1): подсказки всех событий начинаются с заглавной
        ; буквы (слово пользователя 25.12.2026)
        Return "Keep your pet naked for " + h
    EndIf
    Return ""
EndFunction

; Устройство того же типа уже надето (любое - наше, Petplay, чужое)
Bool Function Worn(String name) Global
    Keyword kw = KeywordOf(name)
    Return kw != None && Game.GetPlayer().WornHasKeyword(kw)
EndFunction

; Единая правда о блоке правила - "" = можно ставить прямо сейчас, иначе
; "code|текст отказа". Эту же функцию зовут каталог (Catalog) и старт (Start).
; Правила ядра (выключено, лимит, данж, кулдаун, уже стоит на питомце) перед
; стартом проверяет маршрутизатор моста - той же CoreBlock, что строит статус.
; PETPLAY-AI (0.42.0): окно повторов - тоже причина ядра (MPN_Blocks.CoreBlock,
; код repeat); собственная проверка правила убрана - до 0.42.0 такая была
; написана в каждом источнике
String Function BlockReason(String name) Global
    ; устройство того же типа уже надето - DD его не заменит
    If Worn(name)
        Return "busy|your pet already wears something of that kind"
    EndIf
    ; тяжёлый бондаж - как у Petplay: не поверх уже надетого тяжёлого и
    ; только в городе, посёлке или дома. Второе - правило игрока (Core,
    ; "Disable heavy bondage outside towns"): выключено - доступно везде
    If Heavy(name)
        If HeavyWorn()
            Return "busy|your pet is already in heavy bondage"
        EndIf
        If HeavyOutOn() && StorageUtil.GetIntValue(None, "MPN_LocClass", 0) != 0
            Return "place|heavy bondage only in a city, town or home"
        EndIf
    EndIf
    Return ""
EndFunction

; PETPLAY-AI (0.40.2): на питомце тяжёлый бондаж - тот же признак, что у
; Petplay (слово Devious Devices zad_DeviousHeavyBondage: армбиндер, ярмо,
; куртка, одежда питомца, локтевой биндер). Спрашивают правило тяжёлого
; девайса (BlockReason) и сцены (MPN_Blocks.HeavySceneBlock)
Bool Function HeavyWorn() Global
    zadLibs dd = SN_Collar.DD()
    Return dd && Game.GetPlayer().WornHasKeyword(dd.zad_DeviousHeavyBondage)
EndFunction

; Правило игрока "Disable heavy bondage outside towns" (тумблер Core, 0.34.2;
; ключ "MPN_Rule|heavy", 1 = включено). Класс места - "MPN_LocClass" моста:
; 0 город, посёлок или дом, 1 данж, 2 дикое место
Bool Function HeavyOutOn() Global
    Return StorageUtil.GetIntValue(None, "MPN_Rule|heavy", 1) == 1
EndFunction

; Каталог правил ядра для списка владельца (строки - MPN_Blocks.Row). Без
; Devious Devices правил-девайсов с 0.41.1 в каталоге не становится меньше:
; они стоят серыми, "Requires Devious Devices" (слово пользователя
; 25.12.2026: скрытые без доп. требований события - серыми) - строка та же,
; без собственного блока: ничего из Devious Devices не спрашивается, отказ
; пишет ядро по объявленному требованию (MPN_Blocks.Requires). Правило-задача
; (0.37.0) идёт всегда. Устройство, которого нет в этой сборке DD (нет
; списка), по-прежнему уходит из каталога: мод есть, назвать нечего.
; Тег heavy - у тяжёлых (как у Petplay: правило данжа), городских нет
String[] Function Catalog() Global
    String[] rows = Utility.CreateStringArray(0)
    Bool noDD = !SN_Collar.DD()
    Int i = 0
    While i < Count()
        String nm = Name(i)
        If Owns(nm)
            rows = Utility.ResizeStringArray(rows, rows.Length + 1)
            rows[rows.Length - 1] = MPN_Blocks.Row(nm, Tags(nm), BlockReason(nm), nm + " - " + OneLiner(nm))
            MPN_Blocks.Requires("rule", nm, "")
        ElseIf !Task(nm) && noDD
            rows = Utility.ResizeStringArray(rows, rows.Length + 1)
            rows[rows.Length - 1] = MPN_Blocks.Row(nm, Tags(nm), "", nm + " - " + OneLiner(nm))
            MPN_Blocks.Requires("rule", nm, "Devious Devices")
        EndIf
        i += 1
    EndWhile
    Return rows
EndFunction

; ===========================================================================
; Состояние
; ===========================================================================

; Фаза правила: 0 нет, 1 идёт, 2 истекло - ждёт слова владельца, 3 снять
Int Function Phase(String name) Global
    Return StorageUtil.GetIntValue(None, "MPN_CRule|P|" + name, 0)
EndFunction

Function SetPhase(String name, Int p) Global
    If p == 0
        StorageUtil.UnsetIntValue(None, "MPN_CRule|P|" + name)
    Else
        StorageUtil.SetIntValue(None, "MPN_CRule|P|" + name, p)
    EndIf
EndFunction

; Стоит ли правило на питомце (идёт или ждёт слова)
Bool Function Has(String name) Global
    Return Phase(name) == 1 || Phase(name) == 2
EndFunction

; Ждёт ли что-то снятия (Release в открытом меню)
Bool Function Pending() Global
    Int i = 0
    While i < Count()
        If Phase(Name(i)) == 3
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

String Function KeyEnd(String name) Global
    Return "MPN_CRule|E|" + name
EndFunction

String Function KeyInv(String name) Global
    Return "MPN_CRule|I|" + name
EndFunction

String Function KeyRend(String name) Global
    Return "MPN_CRule|R|" + name
EndFunction

String Function KeyWord(String name) Global
    Return "MPN_CRule|W|" + name
EndFunction

; PETPLAY-AI (0.40.2): тяжёлый бондаж снят НА ВРЕМЯ сцены ядра «A time on
; display» (слово пользователя 25.12.2026: тяжёлый бондаж не блокирует сцену, а
; снимается перед ней - без нарушения правила - и надевается обратно, если срок
; правила ещё не вышел). 1 = девайс этого правила снят сценой; правило идёт и
; проверкой нарушений не занимается (BrokenNow). Снимает HideHeavy, возвращает
; UnhideHeavy
String Function KeyHidden(String name) Global
    Return "MPN_CRule|H|" + name
EndFunction

; PETPLAY-AI (0.37.0): реальное время старта правила-задачи - отсчёт отсрочки
; до первой строки игроку о нарушении (NakedGrace). 0 - отсрочки нет
String Function KeyStart(String name) Global
    Return "MPN_CRule|S|" + name
EndFunction

; ===========================================================================
; Старт
; ===========================================================================

; Случайное устройство для правила: группа DD выбирается наугад из тех, что
; называет правило, устройство - из неё (так распределён и общий список DD).
; До 12 попыток; устройство, которое не годится (Plain), пропускается.
; None = не нашлось
Armor Function Pick(String name) Global
    zadDeviceLists d = Lists()
    zadLibs dd = SN_Collar.DD()
    Int groups = GroupCount(name)
    If !d || !dd || !groups
        Return None
    EndIf
    Armor inv = None
    Int tries = 0
    While !inv && tries < 12
        LeveledItem l = Group(d, name, Utility.RandomInt(0, groups - 1))
        If l
            inv = d.GetRandomDevice(l)
            If inv && !Plain(name, inv)
                inv = None
            EndIf
        EndIf
        tries += 1
    EndWhile
    Return inv
EndFunction

; Устройство годится для правила: не квестное и не защищённое; определено самим
; Devious Devices, а не другим модом; надеваемая часть - именно этот тип и
; только (для Gag - не капюшон и не повязка). 0.34.1: в сборке игрока с Devious
; Lore на кляп выпала маска - девайс самого DD, переименованный тем модом
Bool Function Plain(String name, Armor inv) Global
    zadLibs dd = SN_Collar.DD()
    If !inv || !dd
        Return False
    EndIf
    If inv.HasKeyword(dd.zad_QuestItem) || inv.HasKeyword(dd.zad_BlockGeneric)
        Return False
    EndIf
    Armor rend = dd.GetRenderedDevice(inv)
    Keyword kw = KeywordOf(name)
    If !rend || !kw
        Return False
    EndIf
    If !rend.HasKeyword(kw) || !FromDD(inv)
        Return False
    EndIf
    Int i = 0
    Keyword other = Other(dd, name, i)
    While other
        If rend.HasKeyword(other)
            Return False
        EndIf
        i += 1
        other = Other(dd, name, i)
    EndWhile
    Return True
EndFunction

; Устройство определено самим Devious Devices - в Integration.esm или
; Expansion.esm, где лежат все его инвентарные девайсы (проверено по файлам
; DD NG), а не другим модом: старший байт FormID - номер файла, который
; определяет форму, в порядке загрузки (у форм из облегчённых плагинов 0xFE)
Bool Function FromDD(Armor inv) Global
    zadDeviceLists d = Lists()
    zadLibs dd = SN_Collar.DD()
    Int file = Math.RightShift(inv.GetFormID(), 24)
    Return file == Math.RightShift(d.GetFormID(), 24) || file == Math.RightShift(dd.GetFormID(), 24)
EndFunction

; Надет именно наш предмет. 0.34.3: dd.GetWornDevice находит предмет только по
; ГЛАВНОМУ слову его скрипта (свойство zad_DeviousDevice), а оно у части правил
; не слово правила (проверено по файлам DD NG): у тяжёлых (Armbinder, Elbowbinder,
; Yoke, Pet suit, Straitjacket) - zad_DeviousHeavyBondage, у митенок - Gloves, у
; кандалов на лодыжки - LegCuffs, у юбки - Suit. До 0.34.3 проверка после
; LockDevice спрашивала словом правила: DD надевал предмет, проверка его не
; находила за 5 секунд, правило не ставилось, а предмет оставался на питомце
; без правила (прогон пользователя 2026-12-20). Верный признак - надета
; надеваемая часть именно нашего предмета (так проверяет Petplay);
; dd.GetWornDevice остался для предметов, у которых слово правила и есть главное
Bool Function OnPet(Actor pl, zadLibs dd, Keyword kw, Armor inv, Armor rend) Global
    If rend && pl.IsEquipped(rend)
        Return True
    EndIf
    If !kw
        Return False
    EndIf
    Return dd.GetWornDevice(pl, kw) == inv
EndFunction

; Поставить правило. "" = поставлено, иначе - причина отказа владельцу (его
; проверяет та же функция, что строит каталог). owner - кому уходит событие.
; PETPLAY-AI (0.37.0): правило-задача ставится без устройства (StartTask); общие
; для обоих - отказы каталога (BlockReason), поэтому они спрашиваются до DD
String Function Start(Actor owner, String name) Global
    Actor pl = Game.GetPlayer()
    If !pl
        Return "you have no such device at hand"
    EndIf
    String why = BlockReason(name)
    If why != ""
        Return MPN_Blocks.BlockText(why)
    EndIf
    If Task(name)
        Return StartTask(owner, name, pl)
    EndIf
    zadLibs dd = SN_Collar.DD()
    If !dd
        Return "you have no such device at hand"
    EndIf
    Armor inv = Pick(name)
    If !inv
        Return "you have no such device at hand"
    EndIf
    String nofit = "the device would not go on your pet - something already occupies that place. Pick another rule (or none)"
    If !dd.LockDevice(pl, inv)
        Debug.Trace("[ServitudeNet] rule " + name + ": LockDevice refused")
        Return nofit
    EndIf
    ; DD запирает устройство не мгновенно: ждём, пока надетым окажется именно этот предмет
    Armor rend = dd.GetRenderedDevice(inv)
    Keyword kw = KeywordOf(name)
    Int waited = 0
    While waited < 10 && !OnPet(pl, dd, kw, inv, rend)
        Utility.Wait(0.5)
        waited += 1
    EndWhile
    If !OnPet(pl, dd, kw, inv, rend)
        Debug.Trace("[ServitudeNet] rule " + name + ": the device did not go on")
        Return nofit
    EndIf
    StorageUtil.SetFormValue(None, KeyInv(name), inv)
    StorageUtil.SetFormValue(None, KeyRend(name), rend)
    StorageUtil.SetFloatValue(None, KeyEnd(name), Utility.GetCurrentGameTime() + (Hours(name) as Float) / 24.0)
    StorageUtil.UnsetFloatValue(None, KeyWord(name))
    SetPhase(name, 1)
    MPN_Events.SendDealEvent("offered", name, "locked on the pet for " + HoursText(Hours(name)), owner, pl)
    MPN_Blocks.StartGlobalCooldown("rule", name)
    Debug.Notification("[ServitudeNet] " + name + " - " + HoursText(Hours(name)) + ".")
    Debug.Trace("[ServitudeNet] rule " + name + ": on the pet for " + (Hours(name) as String) + " h")
    Return ""
EndFunction

; PETPLAY-AI (0.37.0): поставить правило-задачу - без устройства и без единого
; обращения к Devious Devices: срок (игровое время, как у девайсов), реальное
; время старта (отсрочка проверки, NakedGrace), фаза 1, событие "offered" с
; "for 12 hours" (не "locked on the pet"). Случай нарушения с прошлого раза
; (правило уже стояло) забывается
String Function StartTask(Actor owner, String name, Actor pl) Global
    StorageUtil.SetFloatValue(None, KeyEnd(name), Utility.GetCurrentGameTime() + (Hours(name) as Float) / 24.0)
    StorageUtil.SetFloatValue(None, KeyStart(name), Utility.GetCurrentRealTime())
    StorageUtil.UnsetFloatValue(None, KeyWord(name))
    StorageUtil.UnsetFloatValue(None, KeyWarn(name))
    StorageUtil.UnsetStringValue(None, KeyHow(name))
    SetPhase(name, 1)
    MPN_Events.SendDealEvent("offered", name, "for " + HoursText(Hours(name)), owner, pl)
    MPN_Blocks.StartGlobalCooldown("rule", name)
    Debug.Notification("[ServitudeNet] " + name + " - " + HoursText(Hours(name)) + ".")
    Debug.Trace("[ServitudeNet] rule " + name + ": on the pet for " + (Hours(name) as String) + " h")
    PublishFacts()
    Return ""
EndFunction

; ===========================================================================
; Списки владельца и панели
; ===========================================================================

; Сколько игровых часов правилу осталось (0 = срок вышел)
Float Function LeftHours(String name) Global
    Float left = (StorageUtil.GetFloatValue(None, KeyEnd(name), 0.0) - Utility.GetCurrentGameTime()) * 24.0
    If left < 0.0
        left = 0.0
    EndIf
    Return left
EndFunction

; Остаток словами: "12 h left" (меньше часа - "1 h left")
String Function LeftText(String name) Global
    Int n = Math.Ceiling(LeftHours(name)) as Int
    If n < 1
        n = 1
    EndIf
    Return (n as String) + " h left"
EndFunction

; Строка промпта "Rules on your pet right now" - все правила ядра на питомце
String Function DealsText() Global
    String t = ""
    Int i = 0
    While i < Count()
        String nm = Name(i)
        If Has(nm)
            If t != ""
                t += "; "
            EndIf
            If Phase(nm) == 2
                t += nm + " - no longer in effect, awaiting your word"
            Else
                t += nm + " - " + LeftText(nm)
            EndIf
        EndIf
        i += 1
    EndWhile
    Return t
EndFunction

; Правила ядра - в список пула (зовёт мост в начале сборки статусов): имя,
; статус игроку, статус владельцу
; PETPLAY-AI (0.37.0): идущее правило, которое нарушается прямо сейчас (стоит в
; списке MPN_RulesViolated - ставит туда SN_Rules.CheckBroken), получает ту же
; пометку, что и правила Petplay
; PETPLAY-AI (0.41.0): четвёртым идёт поле тегов правила (Tags) - по тегу
; device ядро считает девайсовые правила для "Maximum device rules"
Function PublishOnPet() Global
    Int i = 0
    While i < Count()
        String nm = Name(i)
        Int p = Phase(nm)
        If p == 2
            MPN_Blocks.RulesNowAdd(nm, "Over - waiting for your owner's word", "no longer in effect, awaiting your word", Tags(nm))
        ElseIf p == 1
            String toPlayer = "Active - " + LeftText(nm)
            String toOwner = "active, " + LeftText(nm)
            If StorageUtil.StringListFind(None, "MPN_RulesViolated", nm) >= 0
                toPlayer = toPlayer + " - being violated"
                toOwner = toOwner + ", being violated right now"
            EndIf
            MPN_Blocks.RulesNowAdd(nm, toPlayer, toOwner, Tags(nm))
        EndIf
        i += 1
    EndWhile
EndFunction

; ===========================================================================
; Снятие
; ===========================================================================

String Function DeviceName(String name) Global
    Armor inv = StorageUtil.GetFormValue(None, KeyInv(name), None) as Armor
    If inv
        Return inv.GetName()
    EndIf
    Return "device"
EndFunction

; Снять устройство правила (как Petplay своё): DD снимает и уничтожает предмет -
; в сумке не остаётся. Чужое устройство не трогается: снимаем, только если
; надет именно наш предмет. Состояние правила забывается
Function RemoveDevice(String name) Global
    Actor pl = Game.GetPlayer()
    zadLibs dd = SN_Collar.DD()
    Armor inv = StorageUtil.GetFormValue(None, KeyInv(name), None) as Armor
    Armor rend = StorageUtil.GetFormValue(None, KeyRend(name), None) as Armor
    If pl && dd && inv
        Keyword kw = KeywordOf(name)
        Bool worn = OnPet(pl, dd, kw, inv, rend)
        If worn
            ; слово - ГЛАВНОЕ слово самого предмета (из его скрипта): DD по нему
            ; снимает свои эффекты (тяжёлый бондаж и прочие); слово правила у
            ; части правил другое (см. OnPet)
            Keyword main = dd.GetDeviceKeyword(inv)
            If !main
                main = kw
            EndIf
            dd.UnlockDevice(pl, inv, rend, main, True)
            Int w = 0
            While w < 10 && pl.IsEquipped(inv)
                Utility.Wait(0.3)
                w += 1
            EndWhile
        EndIf
        ; предмет, оставшийся в сумке не надетым, - тоже убирается
        If pl.GetItemCount(inv) > 0 && !pl.IsEquipped(inv)
            pl.RemoveItem(inv, 1, True)
        EndIf
    EndIf
    StorageUtil.UnsetFormValue(None, KeyInv(name))
    StorageUtil.UnsetFormValue(None, KeyRend(name))
    StorageUtil.UnsetFloatValue(None, KeyEnd(name))
    StorageUtil.UnsetFloatValue(None, KeyWord(name))
    ; PETPLAY-AI (0.37.0): правило-задача приходит сюда с пустым предметом -
    ; устройством не занимается, только забывается
    StorageUtil.UnsetFloatValue(None, KeyStart(name))
    ; PETPLAY-AI (0.40.2): пометка «девайс снят сценой» - тоже прошлые (предмет,
    ; лежащий в сумке не надетым, забрала строка выше)
    StorageUtil.UnsetIntValue(None, KeyHidden(name))
    If Task(name)
        Debug.Trace("[ServitudeNet] rule " + name + ": off")
    Else
        Debug.Trace("[ServitudeNet] rule " + name + ": device off")
    EndIf
EndFunction

; PETPLAY-AI (0.40.2): снять тяжёлый бондаж НАШИХ правил на время сцены ядра
; (MPN_Scenes.ExecuteNight). Каждое идущее правило из тяжёлых (Heavy), чей девайс
; надет, снимается тем же путём, что и при снятии правила, - но предмет остаётся
; в сумке игрока обычным предметом, а правило НЕ кончается: оно помечено (KeyHidden) и для
; проверки нарушений его нет (BrokenNow). Обратно - UnhideHeavy. Отвечает число
; снятых. Чужой тяжёлый бондаж (не наше правило) здесь не трогается: его на время
; позы держит сам Devious Devices (zadcLibs.StoreBondage / RestoreBondage)
Int Function HideHeavy(Actor pl) Global
    zadLibs dd = SN_Collar.DD()
    Int n = 0
    Int i = 0
    While i < Count()
        String nm = Name(i)
        If Heavy(nm) && Phase(nm) == 1 && StorageUtil.GetIntValue(None, KeyHidden(nm), 0) == 0 && DeviceOnPet(pl, nm)
            Armor inv = StorageUtil.GetFormValue(None, KeyInv(nm), None) as Armor
            Armor rend = StorageUtil.GetFormValue(None, KeyRend(nm), None) as Armor
            If dd && pl && inv && rend
                ; слово - ГЛАВНОЕ слово самого предмета (как в RemoveDevice): DD по нему снимает свои эффекты
                Keyword main = dd.GetDeviceKeyword(inv)
                If !main
                    main = KeywordOf(nm)
                EndIf
                dd.UnlockDevice(pl, inv, rend, main, False)
                Int w = 0
                While w < 10 && pl.IsEquipped(inv)
                    Utility.Wait(0.3)
                    w += 1
                EndWhile
                StorageUtil.SetIntValue(None, KeyHidden(nm), 1)
                n += 1
                Debug.Trace("[ServitudeNet] rule " + nm + ": taken off for the time on display - it goes back on when the scene is over")
            EndIf
        EndIf
        i += 1
    EndWhile
    Return n
EndFunction

; PETPLAY-AI (0.40.2): конец сцены ядра - снять пометку и надеть девайс обратно,
; ЕСЛИ правило ещё идёт (фаза 1: срок не вышел, владелец его не снял). Истёкшее
; за время сцены правило ждёт слова владельца, как всегда, - его девайс остаётся
; снятым и лежит в сумке предметом (Complete и закрытие сами его уберут).
; Надевает тем же путём, что и постановка правила (Start): LockDevice и ожидание,
; пока надетым окажется именно наш предмет. Отвечает число надетых обратно
Int Function UnhideHeavy(Actor pl) Global
    zadLibs dd = SN_Collar.DD()
    Int n = 0
    Int i = 0
    While i < Count()
        String nm = Name(i)
        If StorageUtil.GetIntValue(None, KeyHidden(nm), 0) == 1
            StorageUtil.UnsetIntValue(None, KeyHidden(nm))
            Armor inv = StorageUtil.GetFormValue(None, KeyInv(nm), None) as Armor
            Armor rend = StorageUtil.GetFormValue(None, KeyRend(nm), None) as Armor
            Keyword kw = KeywordOf(nm)
            If Phase(nm) == 1 && dd && pl && inv && rend && !OnPet(pl, dd, kw, inv, rend)
                If dd.LockDevice(pl, inv)
                    Int waited = 0
                    While waited < 10 && !OnPet(pl, dd, kw, inv, rend)
                        Utility.Wait(0.5)
                        waited += 1
                    EndWhile
                EndIf
                If OnPet(pl, dd, kw, inv, rend)
                    n += 1
                Else
                    Debug.Trace("[ServitudeNet] rule " + nm + ": the device did not go back on after the time on display")
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    Return n
EndFunction

; Снятие словом владельца: устройство снято, правило забыто, игроку - одна строка
; PETPLAY-AI (0.37.0): lifted - правило снято досрочно (ServitudeNetEndRule);
; правило-задача снимает нечего - игроку "ends" / "lifts the 'Naked' rule"
Function Off(String name, Actor owner, Bool lifted = False) Global
    String who = "Your owner"
    If owner
        who = owner.GetDisplayName()
    EndIf
    String line = ""
    If Task(name)
        String verb = "ends"
        If lifted
            verb = "lifts"
        EndIf
        line = "[ServitudeNet] " + who + " " + verb + " the '" + name + "' rule."
    Else
        line = "[ServitudeNet] " + who + " takes the " + DeviceName(name) + " off."
    EndIf
    RemoveDevice(name)
    SetPhase(name, 0)
    PublishFacts()
    Debug.Notification(line)
EndFunction

; ServitudeNetCompleteRule: правило истекло - снять устройство. Вознаграждения
; своё правило не даёт (0.34.0, решение пользователя); идущее не завершается -
; его снимает End. "" = снято, иначе - причина отказа владельцу
String Function Complete(Actor owner, String name) Global
    If !Has(name)
        Return "no rule of ours in that name"
    EndIf
    If Phase(name) == 1
        Return "it is still running - ServitudeNetEndRule lifts it early"
    EndIf
    Off(name, owner)
    MPN_Events.SendDealEvent("freed", name, "", owner, Game.GetPlayer())
    Return ""
EndFunction

; ServitudeNetEndRule: снять идущее правило по решению самого владельца.
; Истёкшее ждёт слова (Complete). "" = снято, иначе - причина отказа
String Function End(Actor owner, String name, String reason) Global
    If !Has(name)
        Return "no rule of ours in that name"
    EndIf
    If Phase(name) == 2
        Return "it is already over - it waits for your word (ServitudeNetCompleteRule), not an end"
    EndIf
    Off(name, owner, True)
    MPN_Events.SendDealEvent("ended", name, reason, owner, Game.GetPlayer())
    Return ""
EndFunction

; ===========================================================================
; Срок: тик моста
; ===========================================================================

; Зовёт тик моста (каждые 10 с, в AI-режиме) ДО сборки списков. Срок вышел -
; фаза 2: событие "kept", слово владельцу взведено. Три игровых часа без
; слова - снимается само (событие "closed"). На паузе мода и без владельца
; событие и слово не идут (статус в списках скажет сам). Снять устройство в
; открытом меню нельзя - ждём закрытия. Слово ждёт готового мира (владелец
; подгружен, нет меню и боя) не дольше минуты.
Function Tick(Actor owner) Global
    Bool quiet = !owner || MPN_State.IsSuspended()
    Actor pl = Game.GetPlayer()
    Float now = Utility.GetCurrentGameTime()
    Float rt = Utility.GetCurrentRealTime()
    Int i = 0
    While i < Count()
        String nm = Name(i)
        Int p = Phase(nm)
        If p == 1 && LeftHours(nm) <= 0.0
            SetPhase(nm, 2)
            ; PETPLAY-AI (0.37.0): истёкшее правило не проверяется - ждавшее предупреждение игроку не нужно
            StorageUtil.UnsetFloatValue(None, KeyWarn(nm))
            If !quiet
                MPN_Events.SendDealEvent("kept", nm, "", owner, pl)
                StorageUtil.SetFloatValue(None, KeyWord(nm), rt)
            EndIf
            Debug.Trace("[ServitudeNet] rule " + nm + ": time is up - it waits for the owner's word")
        ElseIf p == 2 && now >= StorageUtil.GetFloatValue(None, KeyEnd(nm), 0.0) + 3.0 / 24.0 && !Utility.IsInMenuMode()
            String dev = DeviceName(nm)
            RemoveDevice(nm)
            SetPhase(nm, 0)
            PublishFacts()
            If !quiet
                MPN_Events.SendDealEvent("closed", nm, "", owner, pl)
            EndIf
            ; PETPLAY-AI (0.37.0): правилу без устройства снимать нечего
            If Task(nm)
                Debug.Notification("[ServitudeNet] The '" + nm + "' rule is over.")
            Else
                Debug.Notification("[ServitudeNet] The '" + nm + "' rule is over - the " + dev + " comes off.")
            EndIf
        EndIf
        ; слово об истёкшем сроке
        Float armed = StorageUtil.GetFloatValue(None, KeyWord(nm), 0.0)
        If armed > 0.0
            If rt - armed > 60.0
                StorageUtil.UnsetFloatValue(None, KeyWord(nm))
            ElseIf !quiet && owner.Is3DLoaded() && !Utility.IsInMenuMode() && !owner.IsInCombat() && !pl.IsInCombat()
                StorageUtil.UnsetFloatValue(None, KeyWord(nm))
                ; PETPLAY-AI (0.37.0): правилу без устройства «снять» нечего - только принять завершение
                String line = "The rule '" + nm + "' on your pet " + MPN_State.PetName() + " is no longer in effect. The devices stay on until you free them - ServitudeNetCompleteRule."
                If Task(nm)
                    line = "The rule '" + nm + "' on your pet " + MPN_State.PetName() + " is no longer in effect - ServitudeNetCompleteRule closes it."
                EndIf
                SkyrimNetApi.DirectNarration(line, owner, pl)
                Debug.Trace("[ServitudeNet] rule " + nm + ": the owner is told the time is up")
            EndIf
        EndIf
        i += 1
    EndWhile
EndFunction

; ===========================================================================
; Всё снять
; ===========================================================================

; AI-режим выключен, конец отношений, смена владельца: свои правила больше
; некому закрыть - устройства снимаются, молча (игроку и владельцу ничего не
; идёт: там и так сказано "The devices come off"). Открыто меню - снимет тик
; алиаса (SN_CollarWatch), когда меню закроется
Function Release() Global
    Int i = 0
    While i < Count()
        Int p = Phase(Name(i))
        If p == 1 || p == 2
            SetPhase(Name(i), 3)
        EndIf
        i += 1
    EndWhile
    If !Utility.IsInMenuMode()
        ReleaseNow()
    EndIf
EndFunction

Function ReleaseNow() Global
    Int i = 0
    While i < Count()
        String nm = Name(i)
        If Phase(nm) == 3
            RemoveDevice(nm)
            SetPhase(nm, 0)
            PublishFacts()
        EndIf
        i += 1
    EndWhile
EndFunction

; ===========================================================================
; Нарушения (0.37.0)
; ===========================================================================
; Проверка нарушений - в ядре, для всех правил ядра (решение пользователя:
; «Проверка нарушений - суть ядра нашего мода, а не плагина»). На каждой
; сборке списков (MPN_Bridge.PublishRulesNow) ядро спрашивает каждое своё
; идущее правило, как оно нарушается прямо сейчас (BrokenNow). Впервые в этом
; случае - сначала ИГРОКУ (WarnPlayer), и только если через WarnDelay секунд
; всё ещё нарушено - отметка в списке нарушаемых (MPN_Blocks.RulesViolatedAdd);
; её читает MPN_Bridge.CheckRuleViolations и говорит владельцу (первое -
; замечание на словах, повтор не раньше чем через три реальные минуты -
; наказание). Успел исправиться за эти секунды - предупреждение забыто,
; владелец не узнаёт. Само правило идёт до конца срока (0.20.0).
; Ключи по имени правила: "MPN_WarnAt|<имя>" - реальное время предупреждения
; игроку (нет - не предупреждали), "MPN_ViolHow|<имя>" - как нарушается, для
; строки владельцу. Правила Mothra's Petplay проверяет его модуль: для
; правила-девайса он зовёт WarnPlayer сам, отметку ставит после трёх своих
; проверок, как прежде.

String Function KeyWarn(String name) Global
    Return "MPN_WarnAt|" + name
EndFunction

String Function KeyHow(String name) Global
    Return "MPN_ViolHow|" + name
EndFunction

; Между строкой игроку и отметкой нарушения: столько секунд даётся питомцу
Float Function WarnDelay() Global
    Return 5.0
EndFunction

; Правилу Naked после приказа даётся столько реальных секунд, прежде чем
; появится первая строка игроку (питомец должен успеть раздеться)
Float Function NakedGrace() Global
    Return 60.0
EndFunction

; Маска слота для Actor.GetWornForm - слоты правила Naked (решение
; пользователя: броня, перчатки, поножи и плащ): 0 тело 32, 1 кисти 33,
; 2 предплечья 34, 3 стопы 35, 4 голени 36, 5 плащ 46 (1 << (46 - 30) =
; 0x10000; в слоте 46 сидит и тяжёлый бондаж DD - армбиндер, ярмо - поэтому
; признак «не девайс DD», а не слот). 0 за пределами
Int Function NakedSlot(Int k) Global
    If k == 0
        Return 0x00000004
    ElseIf k == 1
        Return 0x00000008
    ElseIf k == 2
        Return 0x00000010
    ElseIf k == 3
        Return 0x00000020
    ElseIf k == 4
        Return 0x00000040
    ElseIf k == 5
        Return 0x00010000
    EndIf
    Return 0
EndFunction

; Предмет - девайс Devious Devices: тот же признак, каким его узнаёт сам DD
; (zadPlayerScript.isDeviousDevice) и правило о наготе Mothra's Petplay - слова
; zad_Lockable (надеваемая часть) и zad_InventoryDevice (инвентарный предмет).
; Без DD девайсов нет
Bool Function Device(Armor a, zadLibs dd) Global
    Return dd && a && (a.HasKeyword(dd.zad_Lockable) || a.HasKeyword(dd.zad_InventoryDevice))
EndFunction

; Что надето на питомце из запретного для Naked - броня или одежда в слотах
; тела, кистей, предплечий, стоп, голеней, плаща, всё, что не девайс DD, -
; именами через запятую. "" = нагой. Предмет в двух слотах не повторяется
String Function Dressed() Global
    String s = ""
    Actor pl = Game.GetPlayer()
    If !pl
        Return s
    EndIf
    zadLibs dd = SN_Collar.DD()
    Int k = 0
    While k < 6
        Armor a = pl.GetWornForm(NakedSlot(k)) as Armor
        If a && !Device(a, dd)
            String nm = a.GetName()
            If StringUtil.Find("|" + s + "|", "|" + nm + "|") < 0
                If s != ""
                    s += ", "
                EndIf
                s += nm
            EndIf
        EndIf
        k += 1
    EndWhile
    Return s
EndFunction

; Устройство идущего правила-девайса надето - тот же признак, что после
; LockDevice (OnPet). Без предмета проверять нечего
Bool Function DeviceOnPet(Actor pl, String name) Global
    zadLibs dd = SN_Collar.DD()
    Armor inv = StorageUtil.GetFormValue(None, KeyInv(name), None) as Armor
    If !pl || !dd || !inv
        Return True
    EndIf
    Armor rend = StorageUtil.GetFormValue(None, KeyRend(name), None) as Armor
    If OnPet(pl, dd, KeywordOf(name), inv, rend)
        Return True
    EndIf
    ; PETPLAY-AI (0.40.2): девайс, который Devious Devices сам спрятал на время
    ; позы мебели, считается надетым (HiddenByDD) - иначе любая мебельная сцена
    ; превращала бы правило в ложное нарушение
    Return HiddenByDD(pl, rend, KeywordOf(name))
EndFunction

; PETPLAY-AI (0.40.2): DD прячет девайс, мешающий позе мебели: zadcLibs.
; StoreBondage снимает его и держит в списке "DDC_StoredBondage" НА АКТОРЕ до
; UnlockActor (RestoreBondage надевает обратно и чистит список). Наш предмет
; в этом списке = правило не тронуто. Сверено по исходникам DD NG (StoreBondage
; кладёт в список надетую форму). rend - надеваемая часть нашего предмета (как
; правило известна); без неё признаём по слову правила
Bool Function HiddenByDD(Actor pl, Armor rend, Keyword kw) Global
    If !pl
        Return False
    EndIf
    Int n = StorageUtil.FormListCount(pl, "DDC_StoredBondage")
    Int i = 0
    While i < n
        Armor f = StorageUtil.FormListGet(pl, "DDC_StoredBondage", i) as Armor
        If f && (f == rend || (kw && f.HasKeyword(kw)))
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

; Как правило нарушается прямо сейчас - словами для строки владельцу
; ("wearing Steel Armor, Leather Boots"; "the Ebonite Ball Gag is off");
; "" = порядок или правило не идёт.
; Правило-девайс: наш предмет не надет (снят, заменён другим).
; Naked: в запретных слотах есть не-девайс DD; первые NakedGrace секунд после
; приказа не считается (0 старта - отсрочки нет)
String Function BrokenNow(String name) Global
    If Phase(name) != 1
        Return ""
    EndIf
    ; PETPLAY-AI (0.40.2): девайс снят самой сценой ядра на время (HideHeavy) - правило это не нарушает
    If StorageUtil.GetIntValue(None, KeyHidden(name), 0) == 1
        Return ""
    EndIf
    Actor pl = Game.GetPlayer()
    If Task(name)
        Float started = StorageUtil.GetFloatValue(None, KeyStart(name), 0.0)
        If started > 0.0 && Utility.GetCurrentRealTime() - started < NakedGrace()
            Return ""
        EndIf
        String worn = Dressed()
        If worn == ""
            Return ""
        EndIf
        Return "wearing " + worn
    EndIf
    If DeviceOnPet(pl, name)
        Return ""
    EndIf
    Return "the " + DeviceName(name) + " is off"
EndFunction

; PETPLAY-AI (0.37.0): предупредить ИГРОКА, что правило нарушается, и запомнить
; случай: время предупреждения и «как» - для строки владельцу, если питомец не
; исправится. Зовут ядро (CheckBroken) и модуль Mothra's Petplay для своих
; правил-девайсов. toPlayer - строка после "[ServitudeNet] "
Function WarnPlayer(String name, String toPlayer, String toOwner) Global
    Debug.Notification("[ServitudeNet] " + toPlayer)
    StorageUtil.SetFloatValue(None, KeyWarn(name), Utility.GetCurrentRealTime())
    StorageUtil.SetStringValue(None, KeyHow(name), toOwner)
    Debug.Trace("[ServitudeNet] rule " + name + ": the player is warned")
EndFunction

; PETPLAY-AI (0.37.0): проверка своих правил - зовёт мост в начале сборки
; списков, до PublishOnPet. True - игрок только что предупреждён: мосту
; проснуться через WarnDelay секунд
Bool Function CheckBroken() Global
    Bool warned = False
    Float now = Utility.GetCurrentRealTime()
    Int i = 0
    While i < Count()
        String nm = Name(i)
        If Phase(nm) == 1
            String how = BrokenNow(nm)
            Float at = StorageUtil.GetFloatValue(None, KeyWarn(nm), -1.0)
            If how != ""
                If at < 0.0
                    ; PETPLAY-AI (0.37.1): без «Your owner will hear of it» - решение пользователя (прогон 21.12)
                    String what = "you are " + how + " - take them off"
                    If !Task(nm)
                        what = how
                    EndIf
                    WarnPlayer(nm, "Rule '" + nm + "': " + what + ".", how)
                    warned = True
                ElseIf now - at >= WarnDelay()
                    StorageUtil.SetStringValue(None, KeyHow(nm), how)
                    MPN_Blocks.RulesViolatedAdd(nm)
                EndIf
            ElseIf at >= 0.0
                ; исправился до того, как узнал владелец, - предупреждение забыто
                StorageUtil.UnsetFloatValue(None, KeyWarn(nm))
                StorageUtil.UnsetStringValue(None, KeyHow(nm))
            EndIf
        EndIf
        i += 1
    EndWhile
    Return warned
EndFunction

; ===========================================================================
; Факты ядра и загрузка (0.37.0)
; ===========================================================================
; PETPLAY-AI (0.37.0): факты ядра для других модов - ядро само никого о них не
; спрашивает. MPN_PetNaked: 1, пока правило Naked идёт, - закон о наготе
; Mothra's Petplay читает его в модуле Petplay и не штрафует питомца (прежде
; льготу давала его же сделка «Naked in town»). Пишется на старте правила и
; когда оно уходит с питомца
Function PublishFacts() Global
    Int naked = 0
    If Phase("Naked") == 1
        naked = 1
    EndIf
    StorageUtil.SetIntValue(None, "MPN_PetNaked", naked)
EndFunction

; PETPLAY-AI (0.37.0): загрузка сейва. Реальное время нового запуска игры
; меньше записанного в старом сейве - отсрочка правила-задачи и ждавшее
; предупреждение сбрасываются: правило, поставленное в прошлом сеансе,
; отсрочки не имеет, а первый же запрет даёт строку игроку заново.
; Зовёт MPN_Bridge.OnGameLoaded
Function Loaded() Global
    Int i = 0
    While i < Count()
        String nm = Name(i)
        StorageUtil.UnsetFloatValue(None, KeyStart(nm))
        StorageUtil.UnsetFloatValue(None, KeyWarn(nm))
        i += 1
    EndWhile
EndFunction
