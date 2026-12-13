Scriptname MPN_Blocks Hidden
{Блоки и скоуп ивентов - ядро (0.14.0). У каждого ивента (kind|name) одно из
трёх состояний: В СКОУПЕ (доступен и вытянут выборкой), СКРЫТ (доступен, но
не вытянут), БЛОКНУТ (в скоуп не попадает вообще, действие отказывает).

Разделение слоёв: ядро решает по kind/тегу/классу локации и не знает, что
такое Mothra's Petplay; источник ивентов (плагин либо собственная сцена
ядра) отдаёт правду о своей механике ОДНОЙ функцией "code|текст" - её зовут
и каталог, и действие. Дублей "пул + гейт" больше нет.

ИНВАРИАНТ ЯДРА (0.13.0): ноль ссылок на pc_/pp_/ppc_* и MothrasPetplay.esp.

Контракт (StorageUtil, всё на None):
- строка каталога источника: "name|tags|code|text|desc" - пустой code =
  доступен, text = строка для промпта; иначе code причины и честный текст
  отказа; desc = описание ивента как в промпте - всегда, у блокнутого тоже
  (0.15.0, читает интерфейс);
- список статусов по КАЖДОМУ ивенту: "kind|name|state|code|text|desc|tags".
  Первые пять полей - как раньше (их читают меню промпта и MCM-диагностика),
  desc и tags (0.15.0) - панель Magelight. С 0.15.2 список живёт в ДВУХ
  буферах ("MPN_Status" / "MPN_StatusB"): тик собирает новый в свободном и
  в конце делает его живым одним присваиванием (Begin / Commit / LiveKey) -
  MCM и панель никогда не видят недостроенный список;
- флаги для eligibilityRules действий слоя: "MPN_CanScene" (сцены плагина),
  "MPN_CanOwnScene" (сцены ядра), "MPN_CanErrand", "MPN_CourtOpen" - 1 = в
  категории есть неблокнутое, 0 = действие владельцу не показывается;
- фейлы: FormList "MPN_Failed|<имя сцены>" (Location-формы, где сцена умерла
  при старте) + журнал "MPN_FailedLog" ("имя|место|день");
- кулдауны (0.16.0, см. секцию "Кулдауны и сцены"): "MPN_CD|<kind>|<name>"
  (собственный кулдаун ивента, игровых дней; нет ключа = 0 = выкл),
  "MPN_CDGlobal" (глобальный кулдаун, игровых часов; 0 = выкл),
  "MPN_CDAt|<kind>|<name>" / "MPN_CDGlobalAt" (игровое время, когда кулдаун
  начался);
- сцена (0.16.0): "MPN_SceneOn" (1 = сцена идёт: все ивенты блокнуты),
  "MPN_SceneKey" ("kind|name" идущей сцены), "MPN_SceneName" (имя для
  отказов и панели).

kind: d - сделка Mothra's Petplay (владельцу, в панели и в MCM она
называется RULE - 0.17.0, решение пользователя; буква "d" оставлена: она в
ключах настроек игрока в сейвах - MPN_Off|d|…, MPN_CD|d|…), e - сцена
плагина, o - собственная сцена ядра ("A night on display"; с 0.17.0
обозначена как scene везде: группа Scenes панели, список Scenes промпта),
r - поручение, c - визит к двору. state: avail (доступен, выборка ещё не прошла), scope,
hidden, blocked.

Причины блока. Ядро (CoreBlock): off (выключен игроком), failed (умерла при
старте в этом месте - до ручного включения), busy (с 0.16.0: идёт сцена -
пока она идёт, не начинается ничего), cooldown (0.16.0: не остыл - свой
кулдаун ивента либо глобальный), dungeon (правило данжа: тег heavy в данже),
sense (тег town вне города/дома). Источник: place (механически не начнётся),
busy (занято), repeat (окно повторов "последние N приказов"), off (выключен
собственным MCM источника).

Ключи настроек (пишет панель Magelight - MPN_UI, с 0.15.0):
"MPN_Off|<kind>|<name>" (1 = выключен игроком), "MPN_Rule|dungeon" (1 =
правило данжа включено, по умолчанию 1), "MPN_Rule|sense" (1 = правило
смысла включено, по умолчанию 1); с 0.16.0 - "MPN_CD|<kind>|<name>" (0-30
игровых дней) и "MPN_CDGlobal" (0-100 игровых часов), оба по умолчанию 0.

РЕГИСТР (уточнено 0.15.2 по исходнику SKSE, skse64/PapyrusStringUtil.cpp).
Papyrus хранит строки без учёта регистра: побеждает первое написание,
встреченное игрой, и короткое слово (kind из одной буквы) может приехать из
игры в другом регистре, чем написано здесь. Сравнение "==" и StringUtil.Find
регистр не различают - внутри скриптов всё работало. Регистр различает
только страница панели (JS, строгие сравнения) - она приводит служебные
поля к нижнему регистру сама (MPN_UI / index.html).

УРОК РАЗБОРА СТРОК (0.15.2, главный баг 0.14.0-0.15.1). StringUtil.Substring
с длиной 0 возвращает ОСТАТОК строки, а не пустое поле: в SKSE это
"len ? substr(start, len) : substr(start)". Поэтому пустое поле читалось
как хвост строки: у каждого ДОСТУПНОГО ивента поле "код причины" пустое -
оно превращалось в его же текст описания, ивент получал поддельный код и
помечался "blocked" ("not available"). С 0.14.0 владелец не видел ни одного
ивента ("0 из 0"). Все срезы строк - только через Slice, никогда
Substring с вычисленной длиной.}

; ===========================================================================
; Строки каталога: сборка и разбор
; ===========================================================================

; Строка каталога источника. block = "" (доступен, line уходит в промпт) или
; "code|текст отказа". line - описание ивента (строка промпта) - уходит в
; строку всегда: блокнутому ивенту интерфейс тоже показывает описание.
String Function Row(String name, String tags, String block, String line) Global
    If block == ""
        Return name + "|" + tags + "||" + line + "|" + line
    EndIf
    Return name + "|" + tags + "|" + block + "|" + line
EndFunction

; Подстрока s[start:stop). Пустой диапазон или начало за концом строки - "".
; Напрямую StringUtil.Substring так не умеет: длина 0 для него - "до конца
; строки" (см. "УРОК РАЗБОРА СТРОК" в шапке).
String Function Slice(String s, Int start, Int stop) Global
    Int len = stop - start
    If len <= 0 || start >= StringUtil.GetLength(s)
        Return ""
    EndIf
    Return StringUtil.Substring(s, start, len)
EndFunction

; n-е поле строки (счёт с нуля), разделитель "|". Нет поля или поле пусто - "".
String Function Field(String s, Int n) Global
    Int start = 0
    Int i = 0
    While i < n
        Int bar0 = StringUtil.Find(s, "|", start)
        If bar0 < 0
            Return ""
        EndIf
        start = bar0 + 1
        i += 1
    EndWhile
    Int stop = StringUtil.GetLength(s)
    Int bar = StringUtil.Find(s, "|", start)
    If bar >= 0
        stop = bar
    EndIf
    Return Slice(s, start, stop)
EndFunction

String Function RowName(String row) Global
    Return Field(row, 0)
EndFunction

String Function RowTags(String row) Global
    Return Field(row, 1)
EndFunction

; Код причины каталога-строки ("" = доступен).
String Function RowCode(String row) Global
    Return Field(row, 2)
EndFunction

; Текст каталога-строки: строка промпта, если доступен; иначе текст отказа.
String Function RowText(String row) Global
    Return Field(row, 3)
EndFunction

; Описание каталога-строки для интерфейса (строка промпта) - всегда.
String Function RowDesc(String row) Global
    Return Field(row, 4)
EndFunction

; "code|текст" от источника.
String Function BlockCode(String block) Global
    Return Field(block, 0)
EndFunction

String Function BlockText(String block) Global
    Return Field(block, 1)
EndFunction

; ===========================================================================
; Правила ядра
; ===========================================================================

; Есть ли тег в списке "town,heavy" (сравнение по целому тегу, не подстроке).
Bool Function HasTag(String tags, String tag) Global
    Int start = 0
    Int len = StringUtil.GetLength(tags)
    While start <= len
        Int comma = StringUtil.Find(tags, ",", start)
        Int stop = len
        If comma >= 0
            stop = comma
        EndIf
        If Slice(tags, start, stop) == tag
            Return True
        EndIf
        If comma < 0
            Return False
        EndIf
        start = comma + 1
    EndWhile
    Return False
EndFunction

; Причина блока ЯДРА ("" = ядро не против). Решает только по kind, тегам и
; классу локации ("MPN_LocClass" публикует мост ДО этого вызова: 0 -
; город/дом/обычный интерьер, 1 - данж, 2 - wilderness). Первая сработавшая
; причина выигрывает - на исход это не влияет, только на диагностику.
; PETPLAY-AI (0.16.0): добавлены busy (идёт сцена) и cooldown - оба проверяет
; та же функция, что строит статус, значит действие отказывает тем же текстом,
; с которым ивент исчез из списков.
String Function CoreBlock(String kind, String name, String tags) Global
    ; выключен игроком (тумблер панели Magelight, MPN_UI; ключ см. ниже)
    If StorageUtil.GetIntValue(None, "MPN_Off|" + kind + "|" + name, 0) == 1
        Return "off"
    EndIf
    ; сцена умерла при старте в этом месте - до ручного включения
    If FailedHere(name)
        Return "failed"
    EndIf
    ; PETPLAY-AI (0.16.0): идёт сцена - не начинается ничего (решение
    ; пользователя): ни сделка, ни поручение, ни вторая сцена
    If SceneOn()
        Return "busy"
    EndIf
    ; PETPLAY-AI (0.16.0): кулдаун ивента либо глобальный ещё не истёк
    If CdLeft(kind, name) > 0.0
        Return "cooldown"
    EndIf
    Int locClass = StorageUtil.GetIntValue(None, "MPN_LocClass", 0)
    ; правило данжа: сильно ограничивающие ивенты не мешают игроку в данже
    If locClass == 1 && HasTag(tags, "heavy") && StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1
        Return "dungeon"
    EndIf
    ; правило смысла: городскому ивенту здесь нечего делать
    If locClass != 0 && HasTag(tags, "town") && StorageUtil.GetIntValue(None, "MPN_Rule|sense", 1) == 1
        Return "sense"
    EndIf
    Return ""
EndFunction

; Причина словами - для интерфейса (MCM сейчас, Magelight позже).
String Function ReasonText(String code) Global
    If code == "off"
        Return "switched off by you"
    ElseIf code == "failed"
        Return "failed to start here - re-enable to try again"
    ElseIf code == "cooldown"
        Return "not again so soon"
    ElseIf code == "dungeon"
        Return "restricting events stay out of dungeons"
    ElseIf code == "sense"
        Return "needs a town or a home"
    ElseIf code == "place"
        Return "it does not begin here"
    ElseIf code == "busy"
        Return "something else is already going on"
    ElseIf code == "repeat"
        Return "made not long ago"
    EndIf
    Return "not available"
EndFunction

; Причина словами для интерфейса, а для кулдауна - со сроком: пока блокует
; глобальный кулдаун, говорим "глобальный" (иначе игрок ищет слайдер ивента).
; PETPLAY-AI (0.16.0).
String Function ReasonOf(String kind, String name, String code) Global
    If code == "cooldown"
        If CdByGlobal(kind, name)
            Return "global cooldown - back in " + CdWhen(kind, name)
        EndIf
        Return "on cooldown - back in " + CdWhen(kind, name)
    ElseIf code == "busy" && SceneOn()
        Return "the '" + SceneName() + "' scene is still going on"
    EndIf
    Return ReasonText(code)
EndFunction

; Честный отказ владельцу при причине ЯДРА. Тексты согласованы с
; пользователем (2026-12-10). Принцип пользователя: владелец понимает
; ХАРАКТЕР блока - временный ("потом") или жёсткий ("системный") - и никогда
; не слышит про игрока (нет путаницы между игроком и персонажем игрока).
; Для dungeon/sense - прежние отказы гейта локации дословно; для cooldown
; - "было недавно, вернётся через N" (срок); для busy - "идёт такая-то сцена,
; дай ей кончиться" (0.16.0). Тексты cooldown и busy согласованы с
; пользователем 2026-12-12: визит к двору (kind "c") получает текст СЦЕНЫ -
; двор тоже сцена; в refusal для kind "c" имя передаёт MPN_Actions.VisitCourt
; ("Meeting with the Jarl" - как владелец знает его по строке Lately).
String Function Refusal(String kind, String name, String code) Global
    If code == "failed"
        Return "The '" + name + "' scene found no footing in this place before - it is off the table here. Try another scene, or have your way with your pet."
    ElseIf code == "busy"
        String scene = SceneName()
        If scene == ""
            scene = "scene"
        EndIf
        If kind == "d"
            Return "No rule while '" + scene + "' is still going on - it can wait until the scene is over."
        ElseIf kind == "r"
            Return "No errand while '" + scene + "' is still going on - your pet is not yours to send off until it is over."
        EndIf
        ; сцена плагина, своя сцена ядра и визит к двору - один текст (двор
        ; тоже сцена - решение пользователя 2026-12-12)
        Return "No second scene while '" + scene + "' is still going on - let it finish first."
    ElseIf code == "cooldown"
        String when = CdWhen(kind, name)
        If CdByGlobal(kind, name)
            Return "Nothing new begins between you two just yet - your pet has had their fill of late. The next rule, errand or scene can start in " + when + "; your words are always yours."
        ElseIf kind == "d"
            Return "The rule '" + name + "' was set not long ago - it comes round again in " + when + ". Reach for something else this time."
        ElseIf kind == "r"
            Return "The '" + name + "' errand was given not long ago - it comes round again in " + when + ". Reach for something else this time."
        EndIf
        ; сцены и визит к двору - один текст (решение пользователя 2026-12-12)
        Return "The '" + name + "' scene was held not long ago - it comes round again in " + when + ". Reach for something else this time."
    ElseIf code == "off"
        If kind == "d"
            Return "The rule '" + name + "' is closed to you - it is not yours to set. Reach for something else this time."
        ElseIf kind == "r"
            Return "The '" + name + "' errand is closed to you - it is not yours to give. Reach for something else this time."
        ElseIf kind == "c"
            Return "This visit to the court is closed to you - it is not yours to make. Reach for something else this time."
        EndIf
        Return "The '" + name + "' scene is closed to you - it is not yours to call. Reach for something else this time."
    ElseIf code == "dungeon" || code == "sense"
        If kind == "r"
            Return "Errands need people around - a town or a home. Out here you still have your rules - and your words."
        ElseIf kind == "d"
            Return "The rule '" + name + "' cannot start: " + ReasonText(code) + "."
        ElseIf kind == "c"
            Return "There is no court to visit here - this is decided inside the walls of a hold capital."
        EndIf
        Return "That needs a town or a home. Out here you still have your rules - and your words."
    EndIf
    Return "The '" + name + "' is not available right now - pick from your current lists."
EndFunction

; Диагностика: какой вызов отбил блок (Papyrus-лог).
Function Trace(String kind, String name, String code) Global
    Debug.Trace("[Petplay AI] blocked (" + code + "): " + kind + "|" + name)
EndFunction

; ===========================================================================
; Состояние ивентов: список статусов в двух буферах
; ===========================================================================
; PETPLAY-AI (0.15.2): тик собирает новый список в СВОБОДНОМ буфере (Begin
; возвращает его ключ и чистит), в конце одним присваиванием делает его
; живым (Commit). Читатели - MCM и панель Magelight - берут живой (LiveKey) и
; всегда видят цельную картину. Прежде список чистился и собирался у них на
; глазах, а при открытом меню (игра на паузе) Papyrus работает в сотни раз
; медленнее: сборка тянулась до полуторы минуты, и MCM с панелью показывали
; недостроенный список ("0 из 0").
;
; Функции списка принимают необязательный ключ буфера: "" = живой (для
; читателей); мост во время сборки передаёт ключ своего буфера.

; Ключ живого - собранного до конца - списка.
String Function LiveKey() Global
    Return StorageUtil.GetStringValue(None, "MPN_StatusLive", "MPN_Status")
EndFunction

; Номер сборки: растёт на каждом Commit. Панель по нему понимает, что
; пришедшие данные уже учитывают её изменения.
Int Function Generation() Global
    Return StorageUtil.GetIntValue(None, "MPN_StatusGen", 0)
EndFunction

; Начало тика: ключ свободного буфера (очищен) - в него пишется новый
; список. "" = другая сборка ещё идёт, эту пропускаем (её результат и так
; станет живым). Признак "сборка идёт" не переживает загрузку сейва (мост
; снимает его в OnGameLoaded), а висящим дольше двух минут не считается.
String Function Begin() Global
    Float now = Utility.GetCurrentRealTime()
    If StorageUtil.GetIntValue(None, "MPN_StatusBusy", 0) == 1
        Float age = now - StorageUtil.GetFloatValue(None, "MPN_StatusBusyAt", 0.0)
        If age > 0.0 && age < 120.0
            Return ""
        EndIf
    EndIf
    String work = "MPN_Status"
    If LiveKey() == "MPN_Status"
        work = "MPN_StatusB"
    EndIf
    StorageUtil.StringListClear(None, work)
    StorageUtil.SetIntValue(None, "MPN_StatusBusy", 1)
    StorageUtil.SetFloatValue(None, "MPN_StatusBusyAt", now)
    Return work
EndFunction

; Конец тика: собранный буфер становится живым. work = "" - только снять
; признак "сборка идёт" (загрузка сейва).
Function Commit(String work) Global
    If work != ""
        StorageUtil.SetStringValue(None, "MPN_StatusLive", work)
        StorageUtil.SetIntValue(None, "MPN_StatusGen", Generation() + 1)
    EndIf
    StorageUtil.UnSetIntValue(None, "MPN_StatusBusy")
    StorageUtil.UnSetFloatValue(None, "MPN_StatusBusyAt")
EndFunction

; Добавить ивенты источника в статус. Прошедшие правила ядра и не блокнутые
; источником получают state "avail" (из них мост выбирает скоуп), sampled =
; False - категория вне выборки (визит к двору): доступное сразу "scope".
Function AddKind(String kind, String[] rows, Bool sampled = True, String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    Int i = 0
    While i < rows.Length
        String name = RowName(rows[i])
        If name != ""
            String code = CoreBlock(kind, name, RowTags(rows[i]))
            If code == ""
                code = RowCode(rows[i])
            EndIf
            String st = "avail"
            If code != ""
                st = "blocked"
            ElseIf !sampled
                st = "scope"
            EndIf
            ; PETPLAY-AI (0.15.0): desc и tags - панели Magelight; у строки
            ; старого формата (без 5-го поля) описания нет - берём text
            String desc = RowDesc(rows[i])
            If desc == ""
                desc = RowText(rows[i])
            EndIf
            StorageUtil.StringListAdd(None, key, kind + "|" + name + "|" + st + "|" + code + "|" + RowText(rows[i]) + "|" + desc + "|" + RowTags(rows[i]), False)
        EndIf
        i += 1
    EndWhile
EndFunction

String Function StKind(String row) Global
    Return Field(row, 0)
EndFunction

String Function StName(String row) Global
    Return Field(row, 1)
EndFunction

String Function StState(String row) Global
    Return Field(row, 2)
EndFunction

String Function StCode(String row) Global
    Return Field(row, 3)
EndFunction

String Function StText(String row) Global
    Return Field(row, 4)
EndFunction

; Описание ивента и его теги (0.15.0, читает панель Magelight).
String Function StDesc(String row) Global
    Return Field(row, 5)
EndFunction

String Function StTags(String row) Global
    Return Field(row, 6)
EndFunction

; kinds - набор kind одной строкой ("d", "eo", "r"); "" = любые. Каждый СИМВОЛ
; - отдельный kind; сравниваем целым символом через "==". Без Substring с
; длиной 0 и без предположений о регистре - см. шапку.
Bool Function KindMatch(String kinds, String kind) Global
    If kinds == ""
        Return True
    EndIf
    Int i = 0
    Int n = StringUtil.GetLength(kinds)
    While i < n
        If Slice(kinds, i, i + 1) == kind
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

; Ключи доступных ивентов, ещё не прошедших выборку, - пул выборки моста.
String[] Function AvailKeys(String kinds = "", String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    String[] keys = Utility.CreateStringArray(0)
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If StState(r) == "avail" && KindMatch(kinds, StKind(r))
            keys = Utility.ResizeStringArray(keys, keys.Length + 1)
            keys[keys.Length - 1] = StKind(r) + "|" + StName(r)
        EndIf
        i += 1
    EndWhile
    Return keys
EndFunction

; После выборки: доступенные, попавшие в выборку, - "scope", остальные -
; "hidden".
Function MarkScope(String[] sample, String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If StState(r) == "avail"
            String st = "hidden"
            If sample.Find(StKind(r) + "|" + StName(r)) >= 0
                st = "scope"
            EndIf
            StorageUtil.StringListSet(None, key, i, StKind(r) + "|" + StName(r) + "|" + st + "||" + StText(r) + "|" + StDesc(r) + "|" + StTags(r))
        EndIf
        i += 1
    EndWhile
EndFunction

Int Function Count(String kinds, String st, String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    Int total = 0
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If StState(r) == st && KindMatch(kinds, StKind(r))
            total += 1
        EndIf
        i += 1
    EndWhile
    Return total
EndFunction

; Доступен хотя бы один ивент категорий (в скоупе или скрыт).
Bool Function AnyAvail(String kinds, String key = "") Global
    Return Count(kinds, "scope", key) + Count(kinds, "hidden", key) > 0
EndFunction

; Блокнут ли ивент по строкам статуса (фильтр строки "Lately" в 0350:
; принцип пользователя - блокнутое нигде не показывается). kinds - набор
; kind одной строкой (напр. "eo"); True = среди строк этих категорий есть
; "name" в состоянии "blocked". Строки с этим именем нет вовсе - False:
; ивент вне текущего каталога, блок не подтверждён - показываем
; (исторический факт, не предложение).
Bool Function StatusBlocked(String kinds, String name, String key = "") Global
    If name == ""
        Return False
    EndIf
    If key == ""
        key = LiveKey()
    EndIf
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If KindMatch(kinds, StKind(r)) && StName(r) == name && StState(r) == "blocked"
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

; Есть ли ивент с этим именем в строках статуса - в любом состоянии.
; False = строки нет, значит имени нет в текущем каталоге владельца.
Bool Function StatusHas(String kinds, String name, String key = "") Global
    If name == ""
        Return False
    EndIf
    If key == ""
        key = LiveKey()
    EndIf
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If KindMatch(kinds, StKind(r)) && StName(r) == name
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

; Диагностика (0.15.2): сколько ивентов блокнуто и по каким кодам - одна
; строка вида "place 3, failed 1" ("" = блокнутых нет). Код, которого ядро
; не знает, виден как есть - так в логе заметно всё, что блокирует лишнее.
String Function BlockedCodes(String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    String[] codes = Utility.CreateStringArray(0)
    Int[] counts = Utility.CreateIntArray(0)
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If StState(r) == "blocked"
            String c = StCode(r)
            Int at = codes.Find(c)
            If at < 0
                codes = Utility.ResizeStringArray(codes, codes.Length + 1)
                counts = Utility.ResizeIntArray(counts, counts.Length + 1)
                at = codes.Length - 1
                codes[at] = c
            EndIf
            counts[at] = counts[at] + 1
        EndIf
        i += 1
    EndWhile
    String t = ""
    i = 0
    While i < codes.Length
        If i > 0
            t = t + ", "
        EndIf
        If codes[i] == ""
            t = t + "no code " + counts[i]
        Else
            t = t + codes[i] + " " + counts[i]
        EndIf
        i += 1
    EndWhile
    Return t
EndFunction

Int Function Flag(Bool on) Global
    If on
        Return 1
    EndIf
    Return 0
EndFunction

; Тексты ивентов категорий в данном состоянии через "\n" - меню для промпта.
String Function Menu(String kinds, String st, String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    String t = ""
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If StState(r) == st && KindMatch(kinds, StKind(r))
            If t != ""
                t = t + "\n"
            EndIf
            t = t + StText(r)
        EndIf
        i += 1
    EndWhile
    Return t
EndFunction

; То же массивом строк.
String[] Function Lines(String kinds, String st, String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    String[] texts = Utility.CreateStringArray(0)
    Int n = StorageUtil.StringListCount(None, key)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        If StState(r) == st && KindMatch(kinds, StKind(r))
            texts = Utility.ResizeStringArray(texts, texts.Length + 1)
            texts[texts.Length - 1] = StText(r)
        EndIf
        i += 1
    EndWhile
    Return texts
EndFunction

; ===========================================================================
; Для панели Magelight (0.15.0, MPN_UI): производные строки и ключ настроек
; "выключен игроком". Правила блока и классы цвета живут здесь - страница
; только рисует.
; ===========================================================================

; Выключен ли ивент игроком (ключ "MPN_Off|<kind>|<name>").
Bool Function IsOff(String kind, String name) Global
    Return StorageUtil.GetIntValue(None, "MPN_Off|" + kind + "|" + name, 0) == 1
EndFunction

; Выключить ивент игроком (on = False) или снять выключение. Ключ именно
; снимается, а не пишется нулём - так список настроек в сейве не растёт.
Function SetOff(String kind, String name, Bool on) Global
    If on
        StorageUtil.UnSetIntValue(None, "MPN_Off|" + kind + "|" + name)
    Else
        StorageUtil.SetIntValue(None, "MPN_Off|" + kind + "|" + name, 1)
    EndIf
EndFunction

; "Где начинается" для карточки ивента - по тегам. Точное место сцены стоит
; в её описании ("inn's common room", "walled city, daytime"); здесь - общая
; правда правил ядра. Правило данжа выключено - про данжи не упоминаем.
String Function WhereText(String tags) Global
    String t = "Anywhere"
    If HasTag(tags, "town")
        t = "A town or a home"
    EndIf
    If HasTag(tags, "heavy") && StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1
        t = t + ", kept out of dungeons"
    EndIf
    Return t
EndFunction

; Класс цвета панели: g - в скоупе; y - доступен, не вытянут; r - блокнут и
; вернётся сам (место, занято, повторы, правила ядра, кулдаун); x - без
; ввода игрока не вернётся (выключен, умерла при старте).
String Function UiClass(String st, String code) Global
    If st == "scope"
        Return "g"
    ElseIf st == "hidden"
        Return "y"
    ElseIf code == "off" || code == "failed"
        Return "x"
    EndIf
    Return "r"
EndFunction

; ===========================================================================
; Фейлы сцен: умерла при старте в этом месте - блокнута здесь до ручного
; включения (решение пользователя 2026-12-10). Место - Location игрока в
; момент провала; сам провал лечится отдельно (VISION, принцип 4), здесь
; только честная недоступность того, что здесь заведомо не стартует.
; ===========================================================================

String Function FailedKey(String name) Global
    Return "MPN_Failed|" + name
EndFunction

; Умирала ли эта сцена при старте в текущем месте.
Bool Function FailedHere(String name) Global
    If name == ""
        Return False
    EndIf
    Location here = Game.GetPlayer().GetCurrentLocation()
    If !here
        Return False
    EndIf
    ; PETPLAY-AI (0.15.2): спрашиваем через FormListHas, а не "индекс >= 0":
    ; для отсутствующего списка ответ - честное False при любой версии
    ; PapyrusUtil. Эта проверка стоит перед каждым ивентом каталога.
    Return StorageUtil.FormListHas(None, FailedKey(name), here)
EndFunction

; Записать провал сцены (зовет ветвь смерти в MPN_Actions и MPN_Scenes).
Function NoteFailed(String name) Global
    If name == ""
        Return
    EndIf
    Location here = Game.GetPlayer().GetCurrentLocation()
    If !here
        Return      ; приписать провал к месту нельзя - блока не будет
    EndIf
    If !StorageUtil.FormListHas(None, FailedKey(name), here)
        StorageUtil.FormListAdd(None, FailedKey(name), here, False)
    EndIf
    If !StorageUtil.StringListHas(None, "MPN_FailedKeys", name)
        StorageUtil.StringListAdd(None, "MPN_FailedKeys", name, False)
    EndIf
    StorageUtil.StringListAdd(None, "MPN_FailedLog", name + "|" + here.GetName() + "|" + (Utility.GetCurrentGameTime() as Int), False)
    While StorageUtil.StringListCount(None, "MPN_FailedLog") > 30
        StorageUtil.StringListRemoveAt(None, "MPN_FailedLog", 0)
    EndWhile
    Debug.Trace("[Petplay AI] scene '" + name + "' failed here (" + here.GetName() + ") - blocked until re-enabled")
EndFunction

; Ручное включение всех фейлов разом (кнопка MCM и панель Magelight): снимает
; блоки и журнал. Возвращает число разблокированных сцен.
Int Function ClearFailed() Global
    Int n = StorageUtil.StringListCount(None, "MPN_FailedKeys")
    Int i = 0
    While i < n
        StorageUtil.FormListClear(None, FailedKey(StorageUtil.StringListGet(None, "MPN_FailedKeys", i)))
        i += 1
    EndWhile
    StorageUtil.StringListClear(None, "MPN_FailedKeys")
    StorageUtil.StringListClear(None, "MPN_FailedLog")
    If n > 0
        Debug.Trace("[Petplay AI] failed scenes re-enabled (" + n + ")")
    EndIf
    Return n
EndFunction

; PETPLAY-AI (0.15.0): ручное включение ОДНОЙ сцены ЗДЕСЬ (кнопка "Try
; again here" в карточке ивента): текущее место уходит из списка её фейлов, в
; остальных местах блок остаётся. True = блок снят. Журнал не трогаем - это
; запись о прошлом.
Bool Function ReenableFailed(String name) Global
    Location here = Game.GetPlayer().GetCurrentLocation()
    If name == "" || !here
        Return False
    EndIf
    If !StorageUtil.FormListHas(None, FailedKey(name), here)
        Return False
    EndIf
    StorageUtil.FormListRemove(None, FailedKey(name), here)
    If StorageUtil.FormListCount(None, FailedKey(name)) == 0
        StorageUtil.StringListRemove(None, "MPN_FailedKeys", name)
    EndIf
    Debug.Trace("[Petplay AI] scene '" + name + "' re-enabled here (" + here.GetName() + ")")
    Return True
EndFunction

; ===========================================================================
; Кулдауны и сцены (0.16.0, ядро) - постановка пользователя 2026-12-12.
;
; Два кулдауна, оба в ИГРОВОМ времени (Utility.GetCurrentGameTime - дни):
; - ГЛОБАЛЬНЫЙ (слайдер Core, "MPN_CDGlobal", 0-100 ч): после ивента
;   владельца блокирует ВСЁ, пока не истечёт;
; - СОБСТВЕННЫЙ ивента (слайдер в карточке, "MPN_CD|kind|name", 0-30 дней):
;   блокирует только этот ивент.
; 0 = кулдауна нет (по умолчанию оба 0 - поведение как до 0.16.0).
;
; КОГДА кулдаун начинается: у сделки и поручения - в момент приказа (сделка
; надета, поручение выдано); у СЦЕНЫ - когда она КОНЧИЛАСЬ (сцена идёт часами,
; кулдаун считается от её конца - постановка пользователя). Фальстарт и
; сорванная сцена кулдаун не запускают: их состоявшимися не считает и награда
; за ивент (30 с реального времени - гейт награды менеджера событий Pet
; Project, MPN_EventRewardDue).
;
; Хранится МОМЕНТ СТАРТА кулдауна ("MPN_CDAt|kind|name" / "MPN_CDGlobalAt"),
; а не момент конца: игрок сдвинул слайдер - остаток пересчитался сразу,
; 0 снял кулдаун тут же.
;
; СЦЕНА ИДЁТ ("MPN_SceneOn"): пока идёт любая сцена, не начинается ни один
; ивент (CoreBlock -> busy) - постановка пользователя. Ядро не знает, что
; такое сцена: источник ставит флаг в момент старта (SceneBegan) и снимает в
; момент конца (SceneEnded). key - "kind|name" ивента каталога; "" = сцена не
; из приказов владельца (чужая) - флаг стоит, кулдаун не копится.
; ===========================================================================

; --- настройки ---

; Ключ собственного кулдауна ивента (имя зарезервировано с 0.14.0).
String Function CdKey(String kind, String name) Global
    Return "MPN_CD|" + kind + "|" + name
EndFunction

; Собственный кулдаун ивента в игровых днях (0 = нет).
Int Function CdDays(String kind, String name) Global
    Return StorageUtil.GetIntValue(None, CdKey(kind, name), 0)
EndFunction

Function SetCdDays(String kind, String name, Int days) Global
    If days <= 0
        StorageUtil.UnSetIntValue(None, CdKey(kind, name))
    Else
        StorageUtil.SetIntValue(None, CdKey(kind, name), days)
    EndIf
EndFunction

; Глобальный кулдаун в игровых часах (0 = нет).
Int Function CdGlobal() Global
    Return StorageUtil.GetIntValue(None, "MPN_CDGlobal", 0)
EndFunction

Function SetCdGlobal(Int hours) Global
    If hours <= 0
        StorageUtil.UnSetIntValue(None, "MPN_CDGlobal")
    Else
        StorageUtil.SetIntValue(None, "MPN_CDGlobal", hours)
    EndIf
EndFunction

; --- состояние ---

; Кулдауны начались СЕЙЧАС (зовёт integration-сторона в момент приказа либо
; честного конца сцены). Записывает только то, что включено: выключенные
; (0) кулдауны ключей не оставляют.
Function StartCooldowns(String kind, String name) Global
    Float now = Utility.GetCurrentGameTime()
    Bool any = False
    If name != "" && CdDays(kind, name) > 0
        StorageUtil.SetFloatValue(None, "MPN_CDAt|" + kind + "|" + name, now)
        any = True
    EndIf
    If CdGlobal() > 0
        StorageUtil.SetFloatValue(None, "MPN_CDGlobalAt", now)
        any = True
    EndIf
    If any
        Debug.Trace("[Petplay AI] cooldown started after " + kind + "|" + name + ": own " + CdDays(kind, name) + " days, global " + CdGlobal() + " h")
    EndIf
EndFunction

; Остаток собственного кулдауна в днях. 0 = кулдауна нет, он истёк или метки
; старта нет (кулдаун включили уже после ивента - задним числом не действует).
Float Function CdOwnLeft(String kind, String name) Global
    Int days = CdDays(kind, name)
    If days <= 0 || name == ""
        Return 0.0
    EndIf
    Float at = StorageUtil.GetFloatValue(None, "MPN_CDAt|" + kind + "|" + name, -1.0)
    If at < 0.0
        Return 0.0
    EndIf
    Float left = (days as Float) - (Utility.GetCurrentGameTime() - at)
    If left < 0.0
        Return 0.0
    EndIf
    Return left
EndFunction

; Остаток глобального кулдауна в днях (0 = нет).
Float Function CdGlobalLeft() Global
    Int hours = CdGlobal()
    If hours <= 0
        Return 0.0
    EndIf
    Float at = StorageUtil.GetFloatValue(None, "MPN_CDGlobalAt", -1.0)
    If at < 0.0
        Return 0.0
    EndIf
    Float left = (hours as Float) / 24.0 - (Utility.GetCurrentGameTime() - at)
    If left < 0.0
        Return 0.0
    EndIf
    Return left
EndFunction

; Сколько игровых дней ивент ещё блокнут кулдауном - своим либо глобальным,
; что дольше. 0 = кулдауна нет (проверяет CoreBlock). Быстрый выход при двух
; выключенных кулдаунах: CoreBlock зовётся на каждый ивент каждый тик.
Float Function CdLeft(String kind, String name) Global
    If CdDays(kind, name) <= 0 && CdGlobal() <= 0
        Return 0.0
    EndIf
    Float own = CdOwnLeft(kind, name)
    Float glob = CdGlobalLeft()
    If glob > own
        Return glob
    EndIf
    Return own
EndFunction

; Блокует ли именно глобальный кулдаун (его остаток не меньше собственного) -
; от этого зависит текст: игроку понятно, какой слайдер крутить.
Bool Function CdByGlobal(String kind, String name) Global
    Return CdGlobalLeft() >= CdOwnLeft(kind, name)
EndFunction

; Срок словами: "3 days" / "1 day" / "12 h" (вверх до целого; меньше часа -
; "1 h"). Для отказов владельцу и для панели.
String Function CdWhen(String kind, String name) Global
    Float h = CdLeft(kind, name) * 24.0
    If h >= 47.5
        Return ((Math.Ceiling(h / 24.0) as Int) as String) + " days"
    ElseIf h >= 23.5
        Return "1 day"
    EndIf
    Return ((Math.Ceiling(h) as Int) as String) + " h"
EndFunction

; --- сцена идёт ---

; Идёт ли прямо сейчас сцена (сцен плагина, визит к двору, собственная
; сцена ядра - ядро знает только флаг).
Bool Function SceneOn() Global
    Return StorageUtil.GetIntValue(None, "MPN_SceneOn", 0) == 1
EndFunction

; Имя идущей сцены - для отказов владельцу и карточек панели.
String Function SceneName() Global
    Return StorageUtil.GetStringValue(None, "MPN_SceneName", "")
EndFunction

; Сцена началась (зовёт источник в момент старта). key - "kind|name" ивента
; каталога, name - как её звать владельцу; оба пустые - сцена без ключа
; (см. шапку секции). Повторный вызов перезаписывает: для сцен и визита к
; двору Mothra's Petplay флаг ставит крючок менеджера событий Pet Project
; (setEventRunning), а MPN_Actions следом называет ключ.
Function SceneBegan(String key, String name) Global
    StorageUtil.SetIntValue(None, "MPN_SceneOn", 1)
    StorageUtil.SetStringValue(None, "MPN_SceneKey", key)
    StorageUtil.SetStringValue(None, "MPN_SceneName", name)
    If key != ""
        Debug.Trace("[Petplay AI] scene on: " + key)
    EndIf
EndFunction

; Сцена кончилась. happened = состоялась (не фальстарт и не срыв): кулдауны -
; глобальный и её собственный - начинаются СЕЙЧАС. Фальстарт, срыв и чужая
; сцена (без ключа) только гасят флаг. Вызов без стоящего флага ничего не
; делает - устаревший ключ не сработает.
Function SceneEnded(Bool happened) Global
    If !SceneOn()
        Return
    EndIf
    String key = StorageUtil.GetStringValue(None, "MPN_SceneKey", "")
    StorageUtil.UnSetIntValue(None, "MPN_SceneOn")
    StorageUtil.UnSetStringValue(None, "MPN_SceneKey")
    StorageUtil.UnSetStringValue(None, "MPN_SceneName")
    If happened && key != ""
        StartCooldowns(Field(key, 0), Field(key, 1))
    EndIf
    If key != ""
        Debug.Trace("[Petplay AI] scene off: " + key + " (counted " + happened + ")")
    EndIf
EndFunction
