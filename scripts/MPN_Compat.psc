Scriptname MPN_Compat Hidden
{Проверки наличия и версии SkyrimNet. Только глобальные функции.}

; Минимальная версия SkyrimNet, с которой работает мост. Держать в согласии
; с min_skyrimnet_version в manifest.json слоя.
String Function MinimumVersion() Global
    Return "0.25.0"
EndFunction

; SkyrimNet загружен вообще (DLL на месте).
Bool Function IsSkyrimNetLoaded() Global
    Return SKSE.GetPluginVersion("SkyrimNet") != -1
EndFunction

; SkyrimNet загружен и достаточно свежий.
Bool Function IsSkyrimNetCompatible() Global
    If !IsSkyrimNetLoaded()
        Return False
    EndIf
    Return CompareVersions(SkyrimNetApi.GetBuildVersion(), MinimumVersion()) >= 0
EndFunction

; Посимвольное сравнение точёных версий: -1 (a старее), 0, 1 (a новее).
Int Function CompareVersions(String a, String b) Global
    Int i = 0
    While i < 4
        Int partA = VersionPart(a, i)
        Int partB = VersionPart(b, i)
        If partA < partB
            Return -1
        ElseIf partA > partB
            Return 1
        EndIf
        i += 1
    EndWhile
    Return 0
EndFunction

Int Function VersionPart(String version, Int index) Global
    Int start = 0
    Int skipped = 0
    While skipped < index
        Int nextDot = StringUtil.Find(version, ".", start)
        If nextDot < 0
            Return 0
        EndIf
        start = nextDot + 1
        skipped += 1
    EndWhile

    Int endDot = StringUtil.Find(version, ".", start)
    If endDot < 0
        Return StringUtil.Substring(version, start) as Int
    EndIf
    Return StringUtil.Substring(version, start, endDot - start) as Int
EndFunction
