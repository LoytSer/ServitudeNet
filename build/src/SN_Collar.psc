Scriptname SN_Collar Hidden
{Ошейник питомца - выбор игрока (0.26.0). ЯДРО: только Devious Devices, без
типов Mothra's Petplay. Только глобальные функции.

Что делает мод, когда в категории Devices панели выбран один из ошейников
DD (Choice > 0):
- при старте отношений выбранный надевается (зовёт патч pc_Owner.Begin ->
  MPN_CollarOn -> PutOn с force: надетый ошейник заменяется выбранным; без
  Mothra's Petplay (0.28.0) надевает само ядро - MPN_Bridge.ApplyOwnerChange,
  а смену выбора ведёт SN_Collar.Apply);
- пока есть владелец, мод следит: НИКАКОГО ошейника нет (чужой надет - не
  трогаем) - через несколько секунд выбранный возвращается. Игроку -
  короткое уведомление, владельцу (LLM) - ничего. Проверку подгоняет
  собственный тик мода (SN_CollarWatch, скрипт на алиасе игрока, каждые
  4 с; тик квеста MPN_Quest общий у пяти скриптов, свой таймер там не
  заводить). "Есть владелец" - наш алиас (MPN_State.Owner): сторож сам
  подводит его к Petplay перед проверкой (0.27.0 - до этого проверку гнал
  тик Mothra's Petplay и владельца спрашивали у него же);
- конец отношений - выбранный снимается (патч pc_Owner.EndOwnership).
Choice = 0 - "No collar" (0.28.1): ошейника нет вовсе. Ошейник самого
Mothra's Petplay при этом тоже не надевается (патчи: pp_lib.equipPetCollar
молчит, pc_DealsQuest.CollarWatch его снимает, закон "Out of your collar" не
нарушается) - ошейником ведает только мод, при любом AI-режиме. По умолчанию
(0.30.0) выбран 1 - Black Leather (см. DefaultChoice).

Устройство DD - два предмета: инвентарный (лежит в инвентаре; его принимает
LockDevice) и надеваемый (на нём ключевое слово zad_DeviousCollar).
Идентификаторы - базовые FormID (без индекса загрузки), сверены по файлам
DD NG 2026-12-18: Integration.esm, Expansion.esm, Assets.esm (надеваемые
формы кожаного и стального). В старом DD те же записи.

Ловушки DD (из его исходников): LockDevice с force = False при уже надетом
устройстве того же типа - холостая, но возвращает True; SwapDevices (force
= True) отказывает, если надет предмет с zad_QuestItem - ошейник самого
Petplay такой; в открытом инвентаре DD показывает меню устройства. }

; --- состояние ---

; 0 = "No collar" (ошейника нет), 1..6 = наш список. PETPLAY-AI (0.30.0):
; по умолчанию, пока игрок ничего не выбрал (ключа ещё нет), - 1, Black
; Leather; без Devious Devices наших ошейников нет, и умолчание - 0. Сделанный
; выбор всегда важнее умолчания: в сейвах, где выбор уже стоит, он и остаётся.
Int Function Choice() Global
    Int c = StorageUtil.GetIntValue(None, MPN_State.KeyCollar(), -1)
    If c < 0
        c = DefaultChoice()
    EndIf
    Return c
EndFunction

; Выбор без выбора игрока: 1 с Devious Devices, иначе 0
Int Function DefaultChoice() Global
    If PO3_SKSEFunctions.IsPluginFound("Devious Devices - Integration.esm")
        Return 1
    EndIf
    Return 0
EndFunction

; Выбран наш ошейник
Bool Function Active() Global
    Return Choice() > 0
EndFunction

; Реальное время, когда замечено, что ошейника нет (0 = ошейник надет)
String Function KeyMissing() Global
    Return "MPN_CollarMissingRT"
EndFunction

; --- Devious Devices ---

; Библиотека Devious Devices. None без DD: файл спрашивается молча
; (IsPluginFound) - GetFormFromFile по отсутствующему файлу пишет ошибку в
; лог на каждом вызове, а эту функцию зовёт каждый тик сторожа
zadLibs Function DD() Global
    If !PO3_SKSEFunctions.IsPluginFound("Devious Devices - Integration.esm")
        Return None
    EndIf
    ; PETPLAY-AI (0.36.0): форма - один раз за сеанс (MPN_State.CachedForm): каталог правил звал этот поиск на каждом правиле
    Return MPN_State.CachedForm(0x0000F624, "Devious Devices - Integration.esm", "DD") as zadLibs
EndFunction

; Фракция "идёт анимация SexLab" (SexLabAnimatingFaction; базовый FormID сверен
; по байтам SexLab.esm 2026-12-18). None без SexLab - по той же причине.
; PETPLAY-AI (0.36.0): форма - один раз за сеанс
Faction Function AnimatingFaction() Global
    If !PO3_SKSEFunctions.IsPluginFound("SexLab.esm")
        Return None
    EndIf
    Return MPN_State.CachedForm(0x00E50F, "SexLab.esm", "SLFaction") as Faction
EndFunction

; Идёт ли анимация SexLab с этим актёром
Bool Function Animating(Actor pl) Global
    Faction f = AnimatingFaction()
    Return pl != None && f != None && pl.IsInFaction(f)
EndFunction

; Инвентарный предмет выбора (None - не найден)
Armor Function Device(Int idx) Global
    If idx == 1
        Return Game.GetFormFromFile(0x032745, "Devious Devices - Integration.esm") as Armor    ; zad_cuffsLeatherCollarInventory
    ElseIf idx == 2
        Return Game.GetFormFromFile(0x00F01D, "Devious Devices - Expansion.esm") as Armor      ; zadx_WTLcuffsLCollarInventory
    ElseIf idx == 3
        Return Game.GetFormFromFile(0x00D4DF, "Devious Devices - Expansion.esm") as Armor      ; zadx_cuffs_EboniteCollarInventory
    ElseIf idx == 4
        Return Game.GetFormFromFile(0x00F020, "Devious Devices - Expansion.esm") as Armor      ; zadx_WTECuffsECollarInventory
    ElseIf idx == 5
        Return Game.GetFormFromFile(0x01E687, "Devious Devices - Expansion.esm") as Armor      ; zadx_HR_IronCollarInventory
    ElseIf idx == 6
        Return Game.GetFormFromFile(0x01775C, "Devious Devices - Integration.esm") as Armor    ; zad_cuffsPaddedCollarInventory
    EndIf
    Return None
EndFunction

; Надеваемая форма выбора (None - не найдена)
Armor Function DeviceRendered(Int idx) Global
    If idx == 1
        Return Game.GetFormFromFile(0x001C7F1, "Devious Devices - Assets.esm") as Armor        ; zad_cuffsLeatherCollar_scriptInstance
    ElseIf idx == 2
        Return Game.GetFormFromFile(0x00F01C, "Devious Devices - Expansion.esm") as Armor      ; zadx_WTLcuffsLCollar_scriptInstance
    ElseIf idx == 3
        Return Game.GetFormFromFile(0x00D4DE, "Devious Devices - Expansion.esm") as Armor      ; zadx_cuffs_EboniteCollar_scriptInstance
    ElseIf idx == 4
        Return Game.GetFormFromFile(0x00F01F, "Devious Devices - Expansion.esm") as Armor      ; zadx_WTECuffsECollar_scriptInstance
    ElseIf idx == 5
        Return Game.GetFormFromFile(0x01E686, "Devious Devices - Expansion.esm") as Armor      ; zadx_HR_IronCollarRendered
    ElseIf idx == 6
        Return Game.GetFormFromFile(0x0048C6, "Devious Devices - Assets.esm") as Armor        ; zad_cuffsPaddedCollar_scriptInstance
    EndIf
    Return None
EndFunction

; --- действия ---

; Надеть выбранный. force = True - надетый ошейник заменяется выбранным (так
; владелец надевает его при старте отношений и при смене выбора); force =
; False - только когда ошейника нет (периодическая проверка): предмет сам
; кладётся в инвентарь, если его там нет. Выбранные ошейники - обычные
; устройства DD (без zad_BlockGeneric и zad_QuestItem, сверен по файлам DD),
; поэтому DD даёт снять и заменить любой из них.
Bool Function PutOn(Actor pl, Bool force) Global
    zadLibs dd = DD()
    Armor inv = Device(Choice())
    If !pl || !dd || !inv
        Return False
    EndIf
    Bool ok = dd.LockDevice(pl, inv, force)
    If ok
        Debug.Trace("[ServitudeNet] collar: put on (choice " + Choice() + ", force " + (force as Int) + ")")
    Else
        ; замена отказала: надет ошейник с zad_QuestItem (самого Petplay) или защищённый DD (zad_BlockGeneric)
        Debug.Trace("[ServitudeNet] collar: FAILED to put on (choice " + Choice() + ", force " + (force as Int) + ")")
    EndIf
    Return ok
EndFunction

; Снять выбор idx, если надет именно он (конец отношений; возврат к "No
; collar"). DD снимает его и предмет уничтожается - в инвентаре не остаётся,
; как Petplay убирает свой. Чужой ошейник не трогается; не надет - ничего.
Function TakeOff(Actor pl, Int idx) Global
    zadLibs dd = DD()
    Armor inv = Device(idx)
    If idx <= 0 || !pl || !dd || !inv
        Return
    EndIf
    If dd.GetWornDevice(pl, dd.zad_DeviousCollar) == inv
        dd.UnlockDevice(pl, inv, DeviceRendered(idx), dd.zad_DeviousCollar, True)
        Debug.Trace("[ServitudeNet] collar: taken off (choice " + idx + ")")
    EndIf
EndFunction

; Убрать из инвентаря предмет выбора idx (одну копию), если он не надет, -
; после смены выбора: замена Devious Devices (SwapDevices) снимает прежний
; ошейник, но оставляет его предмет.
Function Discard(Actor pl, Int idx) Global
    zadLibs dd = DD()
    Armor inv = Device(idx)
    If idx <= 0 || !pl || !dd || !inv
        Return
    EndIf
    If dd.GetWornDevice(pl, dd.zad_DeviousCollar) == inv || pl.IsEquipped(inv)
        Return
    EndIf
    If pl.GetItemCount(inv) > 0
        pl.RemoveItem(inv, 1, True)
        Debug.Trace("[ServitudeNet] collar: the replaced one removed from the inventory (choice " + idx + ")")
    EndIf
EndFunction

; Периодическая проверка (зовёт SN_CollarWatch каждые 4 с). Ошейника нет
; никакого: замечаем, даём 4 с (сцена, чужая замена устройства) и надеваем
; выбранный. В меню не надеваем: DD показал бы меню устройства поверх
; инвентаря. В анимации SexLab счётчик снят - начнётся после её конца.
; 0.39.1: уведомления на экран нет - игрок и так видит, что ошейник
; возвращается (слово пользователя 24.12); в лог пишется как прежде.
Function Watch(Actor pl, Bool animating) Global
    Float rt = Utility.GetCurrentRealTime()
    zadLibs dd = DD()
    If !pl || !dd
        Return
    EndIf
    If animating
        StorageUtil.SetFloatValue(None, KeyMissing(), 0.0)
        Return
    EndIf
    If pl.WornHasKeyword(dd.zad_DeviousCollar)
        StorageUtil.SetFloatValue(None, KeyMissing(), 0.0)
        Return
    EndIf
    Float since = StorageUtil.GetFloatValue(None, KeyMissing(), 0.0)
    ; since > rt: метка из прошлой сессии (реальное время идёт с запуска игры)
    If since <= 0.0 || since > rt
        StorageUtil.SetFloatValue(None, KeyMissing(), rt)
        Return
    EndIf
    If rt - since < 4.0 || Utility.IsInMenuMode()
        Return
    EndIf
    StorageUtil.SetFloatValue(None, KeyMissing(), 0.0)
    If PutOn(pl, False)
        Debug.Trace("[ServitudeNet] collar: put back on")
    EndIf
EndFunction

; --- панель ---

; Подписи кнопок категории Devices: 0 - "No collar", 1..6 = наш список
; (короткие имена; полное название предмета - в самой игре). PETPLAY-AI
; (0.28.1): первый пункт одинаков с Mothra's Petplay и без него - на Core нет
; ничего про Petplay; без Devious Devices наших ошейников нет - один пункт
; (панель тогда категорию не показывает: выбирать не из чего). PETPLAY-AI
; (0.30.0): номер - это значение выбора (его страница и шлёт); на панели
; ошейники стоят первыми, "No collar" - последним - порядок задаёт страница
String[] Function Names() Global
    Bool dd = PO3_SKSEFunctions.IsPluginFound("Devious Devices - Integration.esm")
    Int count = 1
    If dd
        count = 7
    EndIf
    String[] n = Utility.CreateStringArray(count)
    n[0] = "No collar"
    If dd
        n[1] = "Black Leather"
        n[2] = "White Leather"
        n[3] = "Black Ebonite"
        n[4] = "White Ebonite"
        n[5] = "Iron"
        n[6] = "Steel (Padded)"
    EndIf
    Return n
EndFunction

; --- смена выбора без Mothra's Petplay (0.28.0) ---

; Ядро само ведёт выбор, когда отношений с Petplay нет (старт отношений и
; смена выбора посреди них - MPN_Bridge.ApplyOwnerChange / CollarApplyNow).
; prev - что было надето (прежний выбор). Выбран 0 - ошейника нет: прежний
; наш снимается. Выбран 1..6 - надеть выбранный (надетый ошейник заменяется);
; после успешной замены предмет прежнего выбора, если он другой, убирается
; из сумки - как это делает с Petplay патч pc_Owner.MPN_CollarOn.
Function Apply(Int prev) Global
    Actor pl = Game.GetPlayer()
    Int now = Choice()
    If now <= 0
        TakeOff(pl, prev)
        Return
    EndIf
    If PutOn(pl, True) && prev > 0 && prev != now
        Discard(pl, prev)
    EndIf
EndFunction
