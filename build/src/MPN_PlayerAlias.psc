Scriptname MPN_PlayerAlias extends ReferenceAlias
{Алиас игрока на квесте MPN_Quest: старт и каждая загрузка сейва -
перерегистрация событий моста и повторное применение AI-режима.
(Схемы событий больше не регистрируем: события уходят готовым текстом.)}

MPN_Bridge Property Bridge Auto

Event OnInit()
    OnGameLoaded()
EndEvent

Event OnPlayerLoadGame()
    OnGameLoaded()
EndEvent

Function OnGameLoaded()
    If Bridge
        Bridge.OnGameLoaded()
    EndIf
EndFunction
