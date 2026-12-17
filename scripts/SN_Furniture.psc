Scriptname SN_Furniture extends ReferenceAlias
{Part of ServitudeNet (second script on the player alias of MPN_Quest). Reports contraption and
 bondage furniture lock-ins and releases to SkyrimNet as quiet persistent events, so nearby NPCs
 know who is locked into which device and who got out. Devious Devices NG contraptions are
 covered for every actor through the DDC_DeviceEvent mod event. ZaZ Animation Pack furniture is
 plain keyword-tagged furniture with no scripts and no events, so the furniture the player
 occupies is polled instead; NPCs placed into ZAP furniture by other mods are not detected.
 The reports go whenever SkyrimNet is ready - also with the AI owner off and with the mod
 suspended (the user's decision): they are facts about the player, not the owner's business.}

bool skyrimNetReady = false

; Resolved by editor id on every game load. None when powerofthree's Papyrus Extender or ZaZ
; Animation Pack is not installed.
Keyword zapFurnitureKeyword

; Player-side furniture bookkeeping. DD NG's own StorageUtil bookkeeping covers every actor;
; these variables only keep the player's furniture poll from reporting anything twice.
ObjectReference polledFurniture   ; furniture the poll last saw the player occupy (any furniture)
ObjectReference reportedFurniture  ; furniture whose lock-in this script's poller reported
ObjectReference ddcFurniture       ; player's device whose lock-in DDC_DeviceEvent reported

Event OnInit()
    OnGameLoaded()
EndEvent

Event OnPlayerLoadGame()
    OnGameLoaded()
EndEvent

Function OnGameLoaded()
    skyrimNetReady = MPN_Compat.IsSkyrimNetCompatible()
    if !skyrimNetReady
        Debug.Trace("[ServitudeNet] furniture: SkyrimNet missing or older than " + MPN_Compat.MinimumVersion() + "; contraption events are not reported")
        return
    endif
    ; Mod event registrations do not survive a load, so re-register every time.
    RegisterForModEvent("DDC_DeviceEvent", "OnDDCDeviceEvent")
    ; ZaZ Animation Pack furniture carries the "zbfFurniture" keyword on its base form and has
    ; nothing else observable: no script, no mod event. Resolving the keyword by editor id
    ; keeps ZaZAnimationPack.esm off the plugin's master list - when the pack is absent the
    ; lookup returns None and ZAP furniture simply is not reported.
    ; The lookup is a native of powerofthree's Papyrus Extender (po3_PapyrusExtender.dll). A
    ; native whose plugin is missing cannot bind, so the call is guarded: without the plugin
    ; ZAP furniture is not reported, and the DD NG contraptions still are.
    if SKSE.GetPluginVersion("po3_PapyrusExtender") > 0
        zapFurnitureKeyword = PO3_SKSEFunctions.GetFormFromEditorID("zbfFurniture") as Keyword
        if zapFurnitureKeyword == None
            Debug.Trace("[ServitudeNet] furniture: Keyword zbfFurniture not found; ZaZ furniture is not reported")
        endif
    else
        zapFurnitureKeyword = None
        Debug.Trace("[ServitudeNet] furniture: powerofthree's Papyrus Extender is not installed; ZaZ furniture is not reported")
    endif
    ; Adopt the live furniture state instead of trusting variables saved with an older save, so
    ; a load never emits a phantom "gets out of" event. A furniture occupied before the load is
    ; adopted silently: its later exit is still reported, with the name read from the device.
    Actor player = Game.GetPlayer()
    polledFurniture = player.GetFurnitureReference()
    ddcFurniture = StorageUtil.GetFormValue(player, "DDC_DeviceUsed", None) as ObjectReference
    if polledFurniture != None && polledFurniture != ddcFurniture && IsZapFurniture(polledFurniture)
        reportedFurniture = polledFurniture
    else
        reportedFurniture = None
    endif
    RegisterForSingleUpdate(1.0)
    Debug.Trace("[ServitudeNet] furniture: Listening for DDC_DeviceEvent; watching the player's furniture")
EndFunction

Event OnUpdate()
    RegisterForSingleUpdate(1.0)
    if skyrimNetReady
        WatchPlayerFurniture()
    endif
EndEvent

; Devious Devices NG's zadcFurnitureScript fires DDC_DeviceEvent with three pushed arguments:
; the locked actor, the contraption reference, and a lock status bool (true = locked in,
; false = released). SKSE delivers mod event arguments to the callback positionally - each
; parameter takes the next pushed value - so the callback mirrors the push order exactly. The
; classic (eventName, strArg, numArg, sender) signature does not fit this event: the game log
; rejects it with "Incorrect number of arguments ... Expected 4, got 3" and the event is lost.
Event OnDDCDeviceEvent(Form akActor, Form akDevice, Bool abLocked)
    if !skyrimNetReady
        return
    endif
    Actor subject = akActor as Actor
    if !subject
        Debug.Trace("[ServitudeNet] furniture: DDC_DeviceEvent from non-actor " + akActor + "; ignored")
        return
    endif
    ObjectReference device = akDevice as ObjectReference
    if device == None
        Debug.Trace("[ServitudeNet] furniture: DDC_DeviceEvent without a device reference; ignored")
        return
    endif
    if abLocked
        ReportLocked(subject, device)
        if subject == Game.GetPlayer()
            ; Remember the covered device so the furniture poll below does not report the same
            ; entry again (relevant only for furniture that is both DD-scripted and pollable).
            ddcFurniture = device
        endif
    else
        ReportReleased(subject, device)
        if subject == Game.GetPlayer()
            ddcFurniture = None
            polledFurniture = None
            reportedFurniture = None
        endif
    endif
EndEvent

; ZaZ furniture reports nothing when used, so the player's occupied furniture is polled once a
; second and lock/release inferred from changes. Only furniture whose base form carries the ZAP
; keyword is reported: sitting on an ordinary chair stays silent, and DD NG contraptions never
; appear here (they are activators, not furniture) and stay covered by DDC_DeviceEvent alone.
Function WatchPlayerFurniture()
    Actor player = Game.GetPlayer()
    ObjectReference current = player.GetFurnitureReference()
    if current == polledFurniture
        return
    endif
    ; Leaving the previously occupied furniture. Report the exit only when this script reported
    ; the entry itself: when DDC_DeviceEvent covered the entry, its release event covers the
    ; exit, and a plain chair was never reported at all.
    if reportedFurniture != None && reportedFurniture == polledFurniture
        ReportReleased(player, reportedFurniture)
    endif
    reportedFurniture = None
    polledFurniture = current
    if current != None && current != ddcFurniture && IsZapFurniture(current)
        ReportLocked(player, current)
        reportedFurniture = current
    endif
EndFunction

bool Function IsZapFurniture(ObjectReference furniture)
    if zapFurnitureKeyword == None
        return false
    endif
    Form baseForm = furniture.GetBaseObject()
    return baseForm != None && baseForm.HasKeyword(zapFurnitureKeyword)
EndFunction

Function ReportLocked(Actor subject, ObjectReference device)
    string devicePhrase = "a devious contraption"
    string deviceName = device.GetDisplayName()
    if deviceName != ""
        devicePhrase = "the " + deviceName
    endif
    SendEvent(subject, subject.GetDisplayName() + " is locked into " + devicePhrase + ".")
EndFunction

Function ReportReleased(Actor subject, ObjectReference device)
    string devicePhrase = "a devious contraption"
    if device != None
        string deviceName = device.GetDisplayName()
        if deviceName != ""
            devicePhrase = "the " + deviceName
        endif
    endif
    SendEvent(subject, subject.GetDisplayName() + " gets out of " + devicePhrase + ".")
EndFunction

; RegisterPersistentEvent stores the text in the originator's (and nearby actors') history without
; forcing an NPC reaction - quiet context.
Function SendEvent(Actor subject, string text)
    int result = SkyrimNetApi.RegisterPersistentEvent(text, subject, None)
    if result != 0
        Debug.Trace("[ServitudeNet] furniture: RegisterPersistentEvent failed (" + result + "): " + text)
    else
        Debug.Trace("[ServitudeNet] furniture: " + text)
    endif
EndFunction
