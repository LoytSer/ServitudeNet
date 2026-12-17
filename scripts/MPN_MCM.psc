Scriptname MPN_MCM extends SKI_ConfigBase
{MCM-страница "ServitudeNet" (до 0.18.3 - "Mothra's Petplay AI"): включение
AI-режима, состояние установки, клавиша панели и служебные кнопки.

PETPLAY-AI (0.23.6): вкладка одна. Все настройки, списки и состояние владельца
живут в панели Magelight UI (клавиша её открытия - здесь); вкладки "Owner
Limits" и "What the Owner Sees" и дублирующие строки главной вкладки убраны
по решению пользователя. Карта - docs/PATCH_NOTES.md, секция 0.23.6.}

MPN_Bridge Property Bridge Auto

Int oidAIOn
Int oidReapply
Int oidTestOffense
Int oidTestNudge
Int oidClearOffense
Int oidUIKey

Event OnConfigInit()
    ; PETPLAY-AI (0.18.3): имя мода в списке MCM - ServitudeNet (прежде
    ; "Mothra's Petplay AI"). Настройки мода живут в его ключах StorageUtil,
    ; не под именем MCM, - переименование их не трогает.
    ModName = "ServitudeNet"
    Pages = new String[1]
    Pages[0] = "AI Owner"
    ; пульс: MCM инициализируется при каждой загрузке игры - подтягиваем мост
    ; (регистрации ModEvent не переживают загрузку, OnInit квеста - только первый запуск)
    If Bridge
        Bridge.OnGameLoaded()
    Else
        Debug.Trace("[ServitudeNet] MPN_MCM: property Bridge is not bound - reinstall the mod, its esp/Scripts must win over Petplay")
    EndIf
EndEvent

Int Function GetVersion()
    Return 4
EndFunction

; SkyUI хранит Pages (и CurrentVersion) В СЕЙВЕ: скрипт обновился, а старый
; сейв так и держит вкладки, собранные при первой установке. Штатный
; механизм обновления (OnVersionUpdate) запускается ТОЛЬКО вызовом
; CheckVersion() - обычно через SKI_PlayerLoadGameAlias на квесте, которого
; у нас нет. Поэтому мост (MPN_Bridge.OnGameLoaded, каждая загрузка) зовёт
; MPN_EnsurePages: CheckVersion по канону + БЕЗУСЛОВНАЯ пересборка - список
; вкладок всегда соответствует текущему скрипту, что бы ни лежало в сейве.
; При любом будущем изменении списка вкладок - дописать сюда (и в
; OnConfigInit), версию GetVersion() поднять.
; PETPLAY-AI (0.18.3): ModName лежит в сейве так же, как Pages, - имя мода
; ставится здесь тоже, безусловно: иначе на старом сейве в списке MCM
; осталась бы прежняя «Mothra's Petplay AI». Версия 3 - переименование.
; PETPLAY-AI (0.23.6): версия 4 - одна вкладка ("Owner Limits" и "What the
; Owner Sees" убраны): на старом сейве без пересборки они бы остались.
Function MPN_EnsurePages()
    CheckVersion()
    ModName = "ServitudeNet"
    Pages = new String[1]
    Pages[0] = "AI Owner"
    Debug.Trace("[ServitudeNet] MCM pages ensured on load")
EndFunction

Event OnVersionUpdate(Int a_version)
    If a_version >= 2
        Debug.Trace("[ServitudeNet] MCM updated to v" + a_version + " - pages rebuilt")
    EndIf
    If a_version >= 3
        Debug.Trace("[ServitudeNet] MCM updated to v" + a_version + " - the mod is named ServitudeNet in the mod list")
    EndIf
    If a_version >= 4
        Debug.Trace("[ServitudeNet] MCM updated to v" + a_version + " - one page: the settings live on the Magelight panel")
    EndIf
EndEvent

Event OnPageReset(String a_page)
    SetCursorFillMode(TOP_TO_BOTTOM)
    If a_page == "" || a_page == "AI Owner"
        RenderPage()
    EndIf
EndEvent

; Единственная вкладка: включение AI-режима, состояние установки, клавиша
; панели и служебные кнопки. PETPLAY-AI (0.23.6): хозяин, bond, правила на
; питомце, нарушение, законы, слайдеры и "Next urge" отсюда ушли - всё это
; показывает и настраивает панель Magelight. "Re-apply AI mode" и "Clear
; pending offense" остались: на панели их нет (решение пользователя).
Function RenderPage()
    SetCursorPosition(0)
    AddHeaderOption("AI Owner Mode")

    Bool canUse = MPN_State.PetplayInstalled() && MPN_Compat.IsSkyrimNetCompatible()
    Int flags = OPTION_FLAG_NONE
    If !canUse
        flags = OPTION_FLAG_DISABLED
    EndIf
    oidAIOn = AddToggleOption("Owner decided by AI", MPN_State.IsOn(), flags)

    String status = "SkyrimNet " + MPN_Compat.MinimumVersion() + "+ missing"
    If MPN_Compat.IsSkyrimNetCompatible()
        status = SkyrimNetApi.GetBuildVersion()
    EndIf
    AddTextOption("SkyrimNet version:", status)
    AddTextOption("Mothra's Petplay installed:", BoolText(MPN_State.PetplayInstalled()))
    AddTextOption("Bridge script:", BoolText(Bridge != None))

    SetCursorPosition(1)
    AddHeaderOption("Service")
    Int dbgFlags = OPTION_FLAG_NONE
    If !MPN_State.IsOn()
        dbgFlags = OPTION_FLAG_DISABLED
    EndIf
    oidReapply = AddTextOption("Re-apply AI mode", "Apply", dbgFlags)
    oidTestOffense = AddTextOption("Simulate an offense (debug)", "Fire", dbgFlags)
    oidTestNudge = AddTextOption("Nudge the owner now (debug)", "Fire", dbgFlags)
    oidClearOffense = AddTextOption("Clear pending offense (debug)", "Clear", dbgFlags)
    ; PETPLAY-AI (0.15.0): единственная строка MCM про панель Magelight -
    ; клавиша открытия. Сами функции панели в MCM не дублируются (решение
    ; пользователя).
    oidUIKey = AddKeyMapOption("Events panel key", StorageUtil.GetIntValue(None, MPN_UI.KeyKey(), MPN_UI.DefaultKey()), OPTION_FLAG_WITH_UNMAP)
EndFunction

String Function BoolText(Bool b)
    If b
        Return "Yes"
    EndIf
    Return "No"
EndFunction

Event OnOptionSelect(Int a_option)
    If a_option == oidAIOn
        Bool on = Bridge.SetAI(!MPN_State.IsOn())
        SetToggleOptionValue(oidAIOn, on)
        ForcePageReset()
    ElseIf a_option == oidReapply
        If MPN_State.IsOn()
            Bridge.ActivateAIMode(True)
            Debug.Notification("[ServitudeNet] Re-applied.")
        EndIf
    ElseIf a_option == oidTestOffense
        If MPN_State.IsOn() && Bridge
            ; напрямую через мост - без ModEvent (кнопка обязана работать всегда)
            Bridge.TestOffense()
        EndIf
    ElseIf a_option == oidTestNudge
        If MPN_State.IsOn() && Bridge
            Bridge.TestNudge()
        EndIf
    ElseIf a_option == oidClearOffense
        ; спасение сейва от "зависшего" нарушения (например, фантомного Debt
        ; от BreakDeal-милосердия в версиях до 0.6.6): то же, что ServitudeNetForgive,
        ; но решением игрока, без события
        pc_Owner ow = MPN_State.OwnerQ()
        pc_DealsQuest d = MPN_State.Deals()
        If ow
            ow.Debt = 0
        EndIf
        If d
            d.PunishPending = False
        EndIf
        Debug.Notification("[ServitudeNet] Pending offense cleared - the owner is free to take initiative again.")
        ForcePageReset()
    EndIf
EndEvent

; PETPLAY-AI (0.15.0): клавиша панели Magelight - единственная настройка
; панели в MCM. Код клавиши (DX scan code) хранится в StorageUtil и живёт в
; сейве; скрипт панели перевзводит регистрацию сразу.
Event OnOptionKeyMapChange(Int a_option, Int a_keyCode, String a_conflictControl, String a_conflictName)
    If a_option == oidUIKey
        SetKeyMapOptionValue(oidUIKey, a_keyCode, False)
        StorageUtil.SetIntValue(None, MPN_UI.KeyKey(), a_keyCode)
        MPN_UI ui = Self as MPN_UI
        If ui
            ui.BindKey()
        EndIf
    EndIf
EndEvent

Event OnOptionHighlight(Int a_option)
    If a_option == oidAIOn
        SetInfoText("In AI mode the mod's random rules, events and punishments are silent: the owner NPC decides everything through SkyrimNet. Vanilla settings are restored when off.")
    ElseIf a_option == oidReapply
        SetInfoText("Zero the random chances again (use if you changed Petplay's MCM sliders while AI mode was on).")
    ElseIf a_option == oidTestOffense
        SetInfoText("Sends a test offense event so you can watch the owner react and choose an action.")
    ElseIf a_option == oidTestNudge
        SetInfoText("Arms an urge: the owner gets a 'decide something new with your pet' thought as soon as you close this menu (a thought cannot be spoken while a menu is open).")
    ElseIf a_option == oidClearOffense
        SetInfoText("Drops the offense waiting for the owner's decision and unblocks initiative urges - use when it was recorded by mistake (e.g. a rule cancel by an older version) or you simply want it gone.")
    EndIf
EndEvent
