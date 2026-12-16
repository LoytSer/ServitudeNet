Scriptname MPN_MCM extends SKI_ConfigBase
{MCM-страница "ServitudeNet" (до 0.18.3 - "Mothra's Petplay AI"): включение AI-режима, статус и отладка.

Страницы и их механики (пределы повторов, бюджет выборки, диагностика
меню) - ядро; строки-статусы (связь, сделки, законы, двор) - чтение
данных MP-интеграции (MP PLUGIN SECTION по инварианту 0.13.0: при
выделении MP в отдельный плагин переезжают с ним; MCM в целом по роадмапу
заменяется на Magelight UI). Карта - docs/PATCH_NOTES.md, 0.13.0.}

MPN_Bridge Property Bridge Auto

Int oidAIOn
Int oidOwnerInfo
Int oidBondInfo
Int oidDealsInfo
Int oidPendingInfo
Int oidReapply
Int oidTestOffense
Int oidTestNudge
Int oidClearOffense
Int oidInitiative
Int oidNoDungeon
Int oidStoryBoxes
Int oidNoRepeat
Int oidOfferCount
Int oidResample
Int oidReenable
Int oidRefresh
Int oidUIKey

Event OnConfigInit()
    ; PETPLAY-AI (0.18.3): имя мода в списке MCM - ServitudeNet (прежде
    ; "Mothra's Petplay AI"). Настройки мода живут в его ключах StorageUtil,
    ; не под именем MCM, - переименование их не трогает.
    ModName = "ServitudeNet"
    Pages = new String[3]
    Pages[0] = "AI Owner"
    Pages[1] = "Owner Limits"
    Pages[2] = "What the Owner Sees"
    ; пульс: MCM инициализируется при каждой загрузке игры - подтягиваем мост
    ; (регистрации ModEvent не переживают загрузку, OnInit квеста - только первый запуск)
    If Bridge
        Bridge.OnGameLoaded()
    Else
        Debug.Trace("[Petplay AI] MPN_MCM: property Bridge is not bound - reinstall the mod, its esp/Scripts must win over Petplay")
    EndIf
EndEvent

Int Function GetVersion()
    Return 3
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
Function MPN_EnsurePages()
    CheckVersion()
    ModName = "ServitudeNet"
    Pages = new String[3]
    Pages[0] = "AI Owner"
    Pages[1] = "Owner Limits"
    Pages[2] = "What the Owner Sees"
    Debug.Trace("[Petplay AI] MCM pages ensured on load")
EndFunction

Event OnVersionUpdate(Int a_version)
    If a_version >= 2
        Debug.Trace("[Petplay AI] MCM updated to v" + a_version + " - pages rebuilt")
    EndIf
    If a_version >= 3
        Debug.Trace("[Petplay AI] MCM updated to v" + a_version + " - the mod is named ServitudeNet in the mod list")
    EndIf
EndEvent

Event OnPageReset(String a_page)
    SetCursorFillMode(TOP_TO_BOTTOM)
    If a_page == "" || a_page == "AI Owner"
        RenderPage()
    ElseIf a_page == "Owner Limits"
        RenderLimitsPage()
    ElseIf a_page == "What the Owner Sees"
        RenderOfferPage()
    EndIf
EndEvent

; Вкладка "Owner Limits": что владельцу механически недоступно. Настройка
; остаётся за игроком - 0 означает "владелец свободен" (принцип мода).
Function RenderLimitsPage()
    SetCursorPosition(0)
    AddHeaderOption("Owner Limits")
    Int nr = StorageUtil.GetIntValue(None, "MPN_NoRepeat", 0)
    oidNoRepeat = AddSliderOption("Don't repeat past", nr, NoRepeatFmt(nr))
    AddTextOption("", "Hidden from the owner's lists and refused until newer orders push them out of the window.", OPTION_FLAG_DISABLED)
    Int oc = StorageUtil.GetIntValue(None, "MPN_OfferCount", 12)
    oidOfferCount = AddSliderOption("The owner sees at most", oc, OfferCountFmt(oc))
    AddTextOption("", "One shared random sample: this many rules, scenes and errands TOGETHER in the prompt, in any mix (headers say 'x of y').", OPTION_FLAG_DISABLED)
    ; что сейчас в барьере (диагностика): "deal|Gag, event|Walkies"
    Int bn = StorageUtil.StringListCount(None, "MPN_Barred")
    String barred = ""
    Int i = 0
    While i < bn
        String e = StorageUtil.StringListGet(None, "MPN_Barred", i)
        If barred != ""
            barred = barred + ", "
        EndIf
        Int p = StringUtil.Find(e, "|")
        If p > 0
            String kind = StringUtil.Substring(e, 0, p)
            String what = StringUtil.Substring(e, p + 1)
            If kind == "deal"
                barred = barred + "the '" + what + "' rule"
            ElseIf kind == "event"
                barred = barred + "the '" + what + "' scene"
            Else
                barred = barred + "a " + what + " errand"
            EndIf
        EndIf
        i += 1
    EndWhile
    If barred == ""
        barred = "nothing"
    EndIf
    AddTextOption("Barred right now:", barred)
EndFunction

; Вкладка "What the Owner Sees": выборка (x из y), которая прямо сейчас
; уходит владельцу в промпт, плюс контекст остальных действий. Списки
; публикует мост (StorageUtil StringList "MPN_Sample*") - читаем их
; напрямую, без разрезания строк.
Function RenderOfferPage()
    SetCursorPosition(0)
    AddHeaderOption("What the owner sees right now")

    pc_DealsQuest d = MPN_State.Deals()
    If !d
        AddTextOption("", "Mothra's Petplay is not installed.", OPTION_FLAG_DISABLED)
        Return
    EndIf

    ; активные сделки - цели для Complete / End
    String[] act = d.MPN_DealLines()
    AddHeaderOption("Rules on the pet (complete / end)")
    If act.Length == 0
        AddTextOption("", "none")
    Else
        Int i = 0
        While i < act.Length
            AddTextOption("", act[i])
            i += 1
        EndWhile
    EndIf

    ; фильтр локации (публикует мост)
    String loc = "none (full choice)"
    Int lc = StorageUtil.GetIntValue(None, "MPN_LocClass", 0)
    If lc == 1
        loc = "dungeon: no events"
    ElseIf lc == 2
        loc = "the wild: no scenes, no errands"
    EndIf
    AddTextOption("Location filter:", loc)

    If !MPN_State.IsOn()
        AddTextOption("", "AI mode is off - the owner is not being sent any lists.", OPTION_FLAG_DISABLED)
    Else
        oidResample = AddTextOption("Redraw the sample (debug)", "Redraw")
        AddSampleSection("Rules shown to the owner", "MPN_SampleDeals", "MPN_DealShown", "MPN_DealTotal")
        AddSampleSection("Scenes shown to the owner", "MPN_SampleEvents", "MPN_EventShown", "MPN_EventTotal")
        AddSampleSection("Errands shown to the owner", "MPN_SampleErrands", "MPN_ErrandShown", "MPN_ErrandTotal")
        ; PETPLAY-AI (0.21.0): трюки - разовые действия
        AddSampleSection("Tricks shown to the owner", "MPN_SampleTricks", "MPN_TrickShown", "MPN_TrickTotal")
        AddBlockedSection()
        AddFailedSection()
    EndIf

    ; PETPLAY-AI (0.18.0): отдельной секции "Court matters" нет - визит к двору
    ; стоит строкой "Meeting with the Jarl" в списках сцен владельца

    ; висящее нарушение (Punish / Forgive)
    If StorageUtil.GetIntValue(None, "MPN_OffensePending", 0) > 0
        AddHeaderOption("Awaiting the owner's decision")
        AddTextOption("", StorageUtil.GetStringValue(None, "MPN_LastOffense", ""))
    EndIf
EndFunction

; Одна секция выборки: заголовок "название (x из y)", строки выборки,
; сколько осталось в пуле. Для сделок при пустой выборке показываем
; причину из WhyNoDeal.
Function AddSampleSection(String title, String listKey, String shownKey, String totalKey)
    Int shown = StorageUtil.GetIntValue(None, shownKey, 0)
    Int total = StorageUtil.GetIntValue(None, totalKey, 0)
    AddHeaderOption(title + " (" + shown + " of " + total + ")")
    Int n = StorageUtil.StringListCount(None, listKey)
    If n == 0
        String why = ""
        If listKey == "MPN_SampleDeals"
            why = StorageUtil.GetStringValue(None, "MPN_WhyNoDeal", "")
        EndIf
        If why != ""
            AddTextOption("", "(none: " + why + ")")
        Else
            AddTextOption("", "(none right now)")
        EndIf
    Else
        Int i = 0
        While i < n
            AddTextOption("", StorageUtil.StringListGet(None, listKey, i))
            i += 1
        EndWhile
    EndIf
    Int inPool = total - shown
    If inPool > 0
        AddTextOption("", "(" + inPool + " more in the pool, not drawn this time)")
    EndIf
EndFunction

; PETPLAY-AI (0.14.0): что из каталога НЕ в списках владельца прямо сейчас -
; диагностический вид модели блоков. Статусы публикует MPN_Blocks каждый тик
; ("kind|name|state|code|text"): blocked - с причиной, hidden - доступен, но
; не вытянут выборкой. Те же данные покажет интерфейс Magelight. Сначала
; блокнутые, потом скрытые; не более 50 строк.
; PETPLAY-AI (0.15.2): читаем ЖИВОЙ список (MPN_Blocks.LiveKey) - собранный
; до конца; новый в это время может собираться в другом буфере.
Function AddBlockedSection()
    String sk = MPN_Blocks.LiveKey()
    Int bn = MPN_Blocks.Count("", "blocked", sk)
    Int hn = MPN_Blocks.Count("", "hidden", sk)
    AddHeaderOption("Not in the owner's lists right now")
    If bn + hn == 0
        AddTextOption("", "nothing - every available event is in the lists", OPTION_FLAG_DISABLED)
        Return
    EndIf
    Int n = StorageUtil.StringListCount(None, sk)
    Int shown = 0
    Int pass = 0
    While pass < 2 && shown < 50
        String want = "hidden"
        If pass == 0
            want = "blocked"
        EndIf
        Int i = 0
        While i < n && shown < 50
            String r = StorageUtil.StringListGet(None, sk, i)
            If MPN_Blocks.StState(r) == want
                If want == "blocked"
                    ; PETPLAY-AI (0.16.0): причина через ReasonOf - у кулдауна со сроком
                    AddTextOption("", MPN_Blocks.StName(r) + " - blocked: " + MPN_Blocks.ReasonOf(MPN_Blocks.StKind(r), MPN_Blocks.StName(r), MPN_Blocks.StCode(r)))
                Else
                    AddTextOption("", MPN_Blocks.StName(r) + " - available, not drawn this time")
                EndIf
                shown += 1
            EndIf
            i += 1
        EndWhile
        pass += 1
    EndWhile
EndFunction

; PETPLAY-AI (0.14.0): сцены, умершие при старте (журнал "MPN_FailedLog":
; "имя|место|день"). Такая сцена блокнута в этом месте до ручного
; включения; кнопка снимает все блоки разом (по одному - интерфейс Magelight
; позже). Показаны последние 8 записей.
Function AddFailedSection()
    AddHeaderOption("Failed scenes on record")
    Int n = StorageUtil.StringListCount(None, "MPN_FailedLog")
    If n == 0
        AddTextOption("", "none")
        Return
    EndIf
    Int first = n - 8
    If first < 0
        first = 0
    EndIf
    Int i = first
    While i < n
        String e = StorageUtil.StringListGet(None, "MPN_FailedLog", i)
        AddTextOption("", MPN_Blocks.Field(e, 0) + " - failed in " + MPN_Blocks.Field(e, 1) + " (day " + MPN_Blocks.Field(e, 2) + ")")
        i += 1
    EndWhile
    oidReenable = AddTextOption("Re-enable failed scenes", "Re-enable")
EndFunction

String Function NoRepeatFmt(Int n)
    If n <= 0
        Return "off"
    EndIf
    Return (n as String) + " events"
EndFunction

String Function OfferCountFmt(Int n)
    Return (n as String) + " at a time"
EndFunction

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

    Actor owner = MPN_State.Owner()
    AddTextOption("Owner:", OwnerName(owner))

    pc_Owner ow = MPN_State.OwnerQ()
    If ow && owner
        String bondText = (ow.Bond as Int) as String
        AddTextOption("Bond:", bondText + " (" + ow.RankName(ow.Rank()) + ", " + ow.ToneName(ow.Tone()) + ")")
    EndIf

    pc_DealsQuest d = MPN_State.Deals()
    If d
        ; PETPLAY-AI: сделки по одной на строку - в одну строку не влезают
        String[] dealLines = d.MPN_DealLines()
        If dealLines.Length == 0
            AddTextOption("Active rules:", "none")
        Else
            AddTextOption("Active rules:", dealLines.Length as String)
            Int j = 0
            While j < dealLines.Length
                AddTextOption("", dealLines[j])
                j += 1
            EndWhile
        EndIf
        AddTextOption("Full action lists:", "see the 'What the Owner Sees' page")
        String pending = StorageUtil.GetStringValue(None, "MPN_LastOffense", "")
        Int pend = StorageUtil.GetIntValue(None, "MPN_OffensePending", 0)
        If pending == "" && pend == 0
            pending = "none"
        ElseIf pend > 0
            pending = pending + " (awaiting your decision)"
        EndIf
        AddTextOption("Last offense:", pending)
        String lawsNow = StorageUtil.GetStringValue(None, "MPN_LawsNow", "")
        If lawsNow == ""
            lawsNow = "outside the hold capitals"
        EndIf
        AddTextOption("Laws now:", lawsNow)
    EndIf
    oidInitiative = AddSliderOption("Owner initiative: an urge every", StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0), InitiativeFmt(StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0)))
    oidNoDungeon = AddToggleOption("Block all events in dungeons", StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1)
    oidStoryBoxes = AddToggleOption("Show the mod's story boxes", StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) == 1)
    String urge = "see the bridge status"
    If Bridge
        urge = Bridge.WhyNoUrge(True)
    EndIf
    If urge == ""
        urge = "due any moment"
    EndIf
    AddTextOption("Next urge:", urge)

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
    oidRefresh = AddTextOption("Refresh", "Refresh")
    ; PETPLAY-AI (0.15.0): единственная строка MCM про панель Magelight -
    ; клавиша открытия. Сами функции панели в MCM не дублируются (решение
    ; пользователя); без Magelight её настройки остаются на страницах выше.
    oidUIKey = AddKeyMapOption("Events panel key", StorageUtil.GetIntValue(None, MPN_UI.KeyKey(), MPN_UI.DefaultKey()), OPTION_FLAG_WITH_UNMAP)
EndFunction

String Function InitiativeFmt(Float hours)
    If hours <= 0.0
        Return "off"
    EndIf
    Return "{0} game h"
EndFunction

String Function OwnerName(Actor owner)
    If owner
        Return owner.GetDisplayName()
    EndIf
    Return "nobody (no pet yet)"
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
            Debug.Notification("[Petplay AI] Re-applied.")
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
        Debug.Notification("[Petplay AI] Pending offense cleared - the owner is free to take initiative again.")
        ForcePageReset()
    ElseIf a_option == oidNoDungeon
        ; PETPLAY-AI (0.20.1): тот же ключ, что и переключатель панели, - в данже блокнуто всё
        Bool quiet = StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1
        If quiet
            StorageUtil.SetIntValue(None, "MPN_Rule|dungeon", 0)
        Else
            StorageUtil.SetIntValue(None, "MPN_Rule|dungeon", 1)
        EndIf
        SetToggleOptionValue(oidNoDungeon, !quiet)
    ElseIf a_option == oidStoryBoxes
        Bool boxes = StorageUtil.GetIntValue(None, "MPN_StoryBoxes", 0) == 1
        If boxes
            StorageUtil.SetIntValue(None, "MPN_StoryBoxes", 0)
        Else
            StorageUtil.SetIntValue(None, "MPN_StoryBoxes", 1)
        EndIf
        SetToggleOptionValue(oidStoryBoxes, !boxes)
    ElseIf a_option == oidRefresh
        ForcePageReset()
    ElseIf a_option == oidResample
        If MPN_State.IsOn() && Bridge
            Bridge.MPN_Resample()
            ForcePageReset()
        EndIf
    ElseIf a_option == oidReenable
        ; PETPLAY-AI (0.14.0): ручное включение сцен, умерших при старте
        If MPN_Blocks.ClearFailed() > 0
            Debug.Notification("[Petplay AI] Failed scenes re-enabled.")
        EndIf
        If MPN_State.IsOn() && Bridge
            Bridge.MPN_RefreshStatus()
        EndIf
        ForcePageReset()
    EndIf
EndEvent

Event OnOptionSliderOpen(Int a_option)
    If a_option == oidInitiative
        SetSliderDialogStartValue(StorageUtil.GetFloatValue(None, "MPN_Initiative", 4.0))
        SetSliderDialogDefaultValue(4.0)
        SetSliderDialogRange(0.0, 24.0)
        SetSliderDialogInterval(1.0)
    ElseIf a_option == oidNoRepeat
        SetSliderDialogStartValue(StorageUtil.GetIntValue(None, "MPN_NoRepeat", 0))
        SetSliderDialogDefaultValue(0.0)
        SetSliderDialogRange(0.0, 10.0)
        SetSliderDialogInterval(1.0)
    ElseIf a_option == oidOfferCount
        SetSliderDialogStartValue(StorageUtil.GetIntValue(None, "MPN_OfferCount", 12))
        SetSliderDialogDefaultValue(12.0)
        SetSliderDialogRange(1.0, 20.0)
        SetSliderDialogInterval(1.0)
    EndIf
EndEvent

Event OnOptionSliderAccept(Int a_option, Float a_value)
    If a_option == oidInitiative
        StorageUtil.SetFloatValue(None, "MPN_Initiative", a_value)
        SetSliderOptionValue(oidInitiative, a_value, InitiativeFmt(a_value))
    ElseIf a_option == oidNoRepeat
        StorageUtil.SetIntValue(None, "MPN_NoRepeat", a_value as Int)
        SetSliderOptionValue(oidNoRepeat, a_value as Int, NoRepeatFmt(a_value as Int))
    ElseIf a_option == oidOfferCount
        StorageUtil.SetIntValue(None, "MPN_OfferCount", a_value as Int)
        SetSliderOptionValue(oidOfferCount, a_value as Int, OfferCountFmt(a_value as Int))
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
    ElseIf a_option == oidInitiative
        SetInfoText("How often the owner gets an urge to decide something new on his own (rules, scenes, or just words) while nothing else is going on. 0 = he only ever reacts.")
    ElseIf a_option == oidNoDungeon
        SetInfoText("While you are in a dungeon or another hostile interior, no new rule, errand or scene can start. What is already going on runs on.")
    ElseIf a_option == oidStoryBoxes
        SetInfoText("The mod tells some moments (walkies start and end, giving an errand, potty breaks, the wedding...) in pop-up story boxes with the owner's scripted lines. In AI mode they are off by default: the text goes to the AI as a quiet event and your character thinks about it instead. Turn this on to see the original boxes again - then nothing is sent to the AI about them.")
    ElseIf a_option == oidNoRepeat
        SetInfoText("The last N orders the owner gave - rules by name, scenes by name, errands by kind - are hidden from the owner's lists and refused if called, until newer orders push them out of the window (the order history covers two game days). 0 = the owner may repeat anything.")
    ElseIf a_option == oidOfferCount
        SetInfoText("From everything currently possible, the owner's three lists together show a random sample of up to this many entries - any mix of rules, scenes and errands (5 could be 5 rules, or 1 rule + 2 scenes + 2 errands...). The sample reshuffles only when the possibilities change. Location filters apply on top: dungeons hide scenes, errands and heavy bondage; the wild hides scenes and errands.")
    ElseIf a_option == oidResample
        SetInfoText("Throws the dice again: a fresh random sample from everything currently possible (the location filter, the repeat window and the slider stay as they are). Normally the sample holds still until the possibilities change. The owner is not told about the redraw - the next prompt simply shows the new lists.")
    EndIf
EndEvent
