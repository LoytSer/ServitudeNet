Scriptname SN_CollarWatch extends ReferenceAlias
{Часть ServitudeNet (третий скрипт на алиасе игрока квеста MPN_Quest). Держит
ошейник, выбранный в категории Devices панели (0.27.0): пока у мода есть
владелец и выбран ошейник Devious Devices, мод следит, чтобы он был надет
(SN_Collar.Watch). До 0.27.0 проверку подгонял тик Mothra's Petplay (патч
pc_DealsQuest.CollarWatch) - теперь мод делает это сам, и Petplay для этого
не нужен.

Таймер у всех скриптов алиаса один: SN_Furniture будит его каждую секунду
безусловно, а каждая новая регистрация заменяет прежнюю. Поэтому скрипт
считает не секунды, а срабатывания: каждое четвёртое (около 4 с) - проверка.
ЯДРО: без типов Mothra's Petplay - "есть ли владелец" спрашивается по нашему
алиасу (MPN_State.Owner).}

MPN_Bridge Property Bridge Auto

Int tick = 0

Event OnInit()
    RegisterForSingleUpdate(4.0)
EndEvent

Event OnPlayerLoadGame()
    tick = 0
    RegisterForSingleUpdate(4.0)
EndEvent

Event OnUpdate()
    RegisterForSingleUpdate(1.0)
    tick += 1
    If tick < 4
        Return
    EndIf
    tick = 0
    ; 0.34.0: собственные правила ядра (SN_Rules), отправленные на снятие при
    ; открытом меню (Release: AI-режим выключен, конец отношений, смена
    ; владельца), - снимаем, когда меню закрыто: тик моста в открытом меню не
    ; идёт, а вне AI-режима его и вовсе нет. Молча - игроку уже сказано
    If SN_Rules.Pending() && !Utility.IsInMenuMode()
        SN_Rules.ReleaseNow()
    EndIf
    If !SN_Collar.Active()
        Return
    EndIf
    ; наш владелец следует за Petplay (уход или смена через его диалог):
    ; алиас отстаёт от него до 10 с тиком моста, а при выключенном AI-режиме
    ; до открытия панели - здесь он должен быть актуален, иначе ошейник
    ; вернулся бы уже после конца отношений
    If Bridge
        Bridge.OwnerSync()
    EndIf
    If !MPN_State.Owner()
        Return
    EndIf
    Actor pl = GetReference() as Actor
    SN_Collar.Watch(pl, SN_Collar.Animating(pl))
EndEvent
