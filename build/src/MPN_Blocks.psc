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
- список статусов по КАЖДОМУ ивенту:
  "kind|name|state|code|text|desc|tags|source". Первые пять полей - как
  раньше (их читают меню промпта и MCM-диагностика), desc и tags (0.15.0) -
  панель Magelight, source (0.18.0) - источник ивента ("core" / "mp"): по
  нему маршрутизатор моста (MPN_Bridge) решает, чей скрипт стартует событие.
  С 0.15.2 список живёт в ДВУХ
  буферах ("MPN_Status" / "MPN_StatusB"): тик собирает новый в свободном и
  в конце делает его живым одним присваиванием (Begin / Commit / LiveKey) -
  MCM и панель никогда не видят недостроенный список;
- флаги для eligibilityRules действий слоя: "MPN_CanScene" (сцены любого
  источника), "MPN_CanErrand" - 1 = в виде есть неблокнутое, 0 = действие
  владельцу не показывается. Лежат на None и зеркалом на актере-владельце -
  действия читают зеркало (см. MPN_Bridge.PublishKindFlags);
- правила на питомце и лимит (0.19.0, секция "Правила на питомце и лимит
  правил"): список "MPN_RulesNow" ("имя|статус игроку|статус владельцу" по
  каждому правилу, публикуют источники до сборки статусов) и настройка
  "MPN_MaxRules" (0-10). Правило из списка блокнуто кодом "active" - на
  карточке его статус; когда правил на питомце не меньше лимита, остальные
  правила блокнуты кодом "limit". Список "MPN_RulesViolated" (0.20.0) - имена
  правил из него, которые нарушаются прямо сейчас ("тик нарушения": читает
  MPN_Bridge.CheckRuleViolations);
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

kind (0.18.0) - ВИД события, одно слово на весь массив: rule - правило,
scene - сцена (сцены плагина, собственная сцена ядра "A night on display" и
визит к двору "Meeting with the Jarl" - один массив), errand - поручение.
Откуда событие, говорит не вид, а поле source строки. Событие определяется
парой "вид|имя" (ключи выборки, кулдаунов и выключений) - в массиве может
стоять сколько угодно событий; имена в пределах вида общие для всех
источников (одноимённое ядро не добавляет - строка в лог). До 0.18.0 видом
была буква источника (d, e, o, r, c); настройки игрока со старых ключей
переносятся при первой сборке (LegacyKind / MigrateKeys). state: avail
(доступен, выборка ещё не прошла), scope, hidden, blocked.

Причины блока. Ядро (CoreBlock): off (выключен игроком), failed (умерла при
старте в этом месте - до ручного включения), busy (с 0.16.0: идёт сцена -
пока она идёт, не начинается ничего), cooldown (0.16.0: не остыл - свой
кулдаун ивента либо глобальный), dungeon (правило данжа: в данже блокнуто
всё - 0.20.1; прежде только тег heavy),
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
    ; PETPLAY-AI (0.19.0): правило уже стоит на питомце - идёт, выдержано или
    ; сорвано, место занимает любое. Блокнут, пока владелец не снимет его
    ; своим словом; на карточке - его статус из списка пула
    If kind == "rule" && OnPetRow(name) != ""
        Return "active"
    EndIf
    ; PETPLAY-AI (0.23.0): мод на паузе (тумблер "Suspend the mod" на Core
    ; панели) - не начинается ничего из любого источника. Настройки ивентов
    ; не тронуты: после снятия каждый пересчитывается сам. Выше остались
    ; выключенное игроком ("switched off by you") и идущее правило
    If StorageUtil.GetIntValue(None, "MPN_Suspend", 0) == 1
        Return "suspend"
    EndIf
    ; PETPLAY-AI (0.19.0): лимит одновременных правил - настройка ядра
    ; (MPN_MaxRules, вкладка Core панели). Считаются все правила пула на
    ; питомце, из любого источника. Мгновенные правила (тег instant) слота
    ; не занимают и под лимит не попадают
    If kind == "rule" && !HasTag(tags, "instant") && RulesOn() >= MaxRules()
        Return "limit"
    EndIf
    ; PETPLAY-AI (0.16.0): идёт сцена - не начинается ничего (решение
    ; пользователя): ни сделка, ни поручение, ни вторая сцена
    If SceneOn()
        Return "busy"
    EndIf
    Int locClass = StorageUtil.GetIntValue(None, "MPN_LocClass", 0)
    ; PETPLAY-AI (0.20.1): правило данжа - в данже блокнуто ВСЁ (решение
    ; пользователя; до 0.20.1 сюда попадал только тег heavy). Проверка раньше
    ; кулдауна: в данже каждая плитка называет данж, кулдауны возвращаются
    ; после выхода. Идущее не трогает - блокнут только новые старты
    If locClass == 1 && StorageUtil.GetIntValue(None, "MPN_Rule|dungeon", 1) == 1
        Return "dungeon"
    EndIf
    ; PETPLAY-AI (0.16.0): кулдаун ивента либо глобальный ещё не истёк
    If CdLeft(kind, name) > 0.0
        Return "cooldown"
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
        Return "currently in a dungeon"
    ElseIf code == "sense"
        Return "needs a town or a home"
    ElseIf code == "place"
        Return "it does not begin here"
    ElseIf code == "busy"
        Return "something else is already going on"
    ElseIf code == "repeat"
        Return "happened recently"
    ElseIf code == "active"
        Return "already on your pet"
    ElseIf code == "limit"
        Return LimitText()
    ; PETPLAY-AI (0.23.0): пауза мода
    ElseIf code == "suspend"
        Return "the mod is suspended"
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
    ; PETPLAY-AI (0.19.0): правило на питомце - его статус из списка пула
    ; ("Active - 5 h left" и т. п.), текст составляет источник
    ElseIf code == "active" && OnPetToPlayer(name) != ""
        Return OnPetToPlayer(name)
    EndIf
    Return ReasonText(code)
EndFunction

; Честный отказ владельцу при причине ЯДРА. Тексты согласованы с
; пользователем (2026-12-10). Принцип пользователя: владелец понимает
; ХАРАКТЕР блока - временный ("потом") или жёсткий ("системный") - и никогда
; не слышит про игрока (нет путаницы между игроком и персонажем игрока).
; Для dungeon/sense - прежние отказы гейта локации дословно (0.20.1: данж -
; один текст на все виды, блокнуто всё); для cooldown
; - "было недавно, вернётся через N" (срок); для busy - "идёт такая-то сцена,
; дай ей кончиться" (0.16.0). Тексты cooldown и busy согласованы с
; пользователем 2026-12-12: визит к двору получает текст СЦЕНЫ - двор тоже
; сцена. PETPLAY-AI (0.18.0): двор стоит в массиве сцен под видом "scene" и
; именем "Meeting with the Jarl" (как владелец знает его по строке Lately),
; поэтому отдельных веток двора больше нет - он получает тексты сцен целиком.
String Function Refusal(String kind, String name, String code) Global
    If code == "failed"
        Return "The '" + name + "' scene found no footing in this place before - it is off the table here. Try another scene, or have your way with your pet."
    ElseIf code == "busy"
        String scene = SceneName()
        If scene == ""
            scene = "scene"
        EndIf
        If kind == "rule"
            Return "No rule while '" + scene + "' is still going on - it can wait until the scene is over."
        ElseIf kind == "errand"
            Return "No errand while '" + scene + "' is still going on - your pet is not yours to send off until it is over."
        ; PETPLAY-AI (0.21.0): трюк - разовое действие; текст сцены не годится
        ElseIf kind == "trick"
            Return "No trick while '" + scene + "' is still going on - it can wait until the scene is over."
        EndIf
        ; сцена плагина, сцена ядра и визит к двору - один текст (двор тоже
        ; сцена - решение пользователя 2026-12-12)
        Return "No second scene while '" + scene + "' is still going on - let it finish first."
    ElseIf code == "cooldown"
        String when = CdWhen(kind, name)
        If CdByGlobal(kind, name)
            Return "Nothing new begins between you two just yet - your pet has had their fill of late. The next rule, errand, trick or scene can start in " + when + "; your words are always yours."
        ElseIf kind == "rule"
            Return "The rule '" + name + "' was set not long ago - it comes round again in " + when + ". Reach for something else this time."
        ElseIf kind == "errand"
            Return "The '" + name + "' errand was given not long ago - it comes round again in " + when + ". Reach for something else this time."
        ElseIf kind == "trick"
            Return "The '" + name + "' trick was had not long ago - it comes round again in " + when + ". Reach for something else this time."
        EndIf
        ; сцены и визит к двору - один текст (решение пользователя 2026-12-12)
        Return "The '" + name + "' scene was held not long ago - it comes round again in " + when + ". Reach for something else this time."
    ElseIf code == "off"
        If kind == "rule"
            Return "The rule '" + name + "' is closed to you - it is not yours to set. Reach for something else this time."
        ElseIf kind == "errand"
            Return "The '" + name + "' errand is closed to you - it is not yours to give. Reach for something else this time."
        ElseIf kind == "trick"
            Return "The '" + name + "' trick is closed to you - it is not yours to have. Reach for something else this time."
        EndIf
        Return "The '" + name + "' scene is closed to you - it is not yours to call. Reach for something else this time."
    ; PETPLAY-AI (0.20.1): данж - блокнут все новые ивенты, один текст на все
    ; виды (текст пользователя: без "your words are still yours")
    ElseIf code == "dungeon"
        Return "Nothing begins between you two in a dungeon."
    ElseIf code == "sense"
        If kind == "errand"
            Return "Errands need people around - a town or a home. Out here you still have your rules - and your words."
        ElseIf kind == "rule"
            Return "The rule '" + name + "' cannot start: " + ReasonText(code) + "."
        EndIf
        Return "That needs a town or a home. Out here you still have your rules - and your words."
    ; PETPLAY-AI (0.19.0): правило уже на питомце - статус словами источника
    ; ("active, 5 h left" / "no longer in effect, awaiting your word" ...). Оба блока
    ; временные: правило снимается словом владельца
    ElseIf code == "active"
        String standing = OnPetToOwner(name)
        If standing == ""
            standing = "it is still on"
        EndIf
        Return "The rule '" + name + "' is already on your pet - " + standing + "."
    ElseIf code == "limit"
        Return "No new rule now - your pet already carries all you allow at once (" + RulesOn() + " of " + MaxRules() + ")."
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
; False - источник вне выборки (визит к двору): доступное сразу "scope".
; PETPLAY-AI (0.18.0): source - источник ивентов ("core" / "mp"), уходит 8-м
; полем строки. oldKind - буква вида до 0.18.0 (d/e/o/r/c): задана - настройки
; игрока этого ивента переносятся со старых ключей (MigrateKeys) ДО правил
; ядра; "" - перенос уже сделан. oldName - имя строки до 0.18.0, если менялось.
; Имя в пределах вида общее для всех источников: строка с уже занятым
; "kind|name" не добавляется, в лог - строка.
Function AddKind(String kind, String[] rows, Bool sampled = True, String key = "", String source = "", String oldKind = "", String oldName = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    Int i = 0
    While i < rows.Length
        String name = RowName(rows[i])
        If name != ""
            If oldKind != ""
                MigrateKeys(oldKind, oldName, kind, name)
            EndIf
            If StatusHas(kind, name, key)
                Debug.Trace("[Petplay AI] duplicate event " + kind + "|" + name + " - the first one stays, '" + source + "' is not added")
            Else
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
                StorageUtil.StringListAdd(None, key, kind + "|" + name + "|" + st + "|" + code + "|" + RowText(rows[i]) + "|" + desc + "|" + RowTags(rows[i]) + "|" + source, False)
            EndIf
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

; Источник ивента (0.18.0): "core" / "mp"; у строки старого формата - "".
String Function StSource(String row) Global
    Return Field(row, 7)
EndFunction

; kinds - набор видов через запятую ("scene", "scene,rule"); "" = любые.
; Сравниваем целое слово между запятыми - вид с 0.18.0 слово, не буква.
Bool Function KindMatch(String kinds, String kind) Global
    If kinds == ""
        Return True
    EndIf
    Return HasTag(kinds, kind)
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
            ; PETPLAY-AI (0.18.0): строка переписывается целиком - 8-е поле
            ; (источник) обязано уцелеть, иначе маршрутизатор потеряет событие
            StorageUtil.StringListSet(None, key, i, StKind(r) + "|" + StName(r) + "|" + st + "||" + StText(r) + "|" + StDesc(r) + "|" + StTags(r) + "|" + StSource(r))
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

; Доступен хотя бы один ивент категорий - любой неблокнутый: "avail" (выборка
; ещё не прошла), "scope" или "hidden". PETPLAY-AI (0.18.1): "avail" тоже
; считается. Флаги видов (MPN_Bridge.PublishKindFlags) читают эту функцию ДО
; выборки, когда прошедшие каталог строки ещё "avail"; пока считались только
; scope и hidden, флаг сцен и поручений оставался нулём, и SkyrimNet не
; предлагал владельцу действия вида, хотя сцены были доступны.
Bool Function AnyAvail(String kinds, String key = "") Global
    Return Count(kinds, "avail", key) + Count(kinds, "scope", key) + Count(kinds, "hidden", key) > 0
EndFunction

; Блокнут ли ивент по строкам статуса (фильтр строки "Lately" в 0350:
; принцип пользователя - блокнутое нигде не показывается). kinds - набор
; kinds - набор видов через запятую (напр. "scene"); True = среди строк этих видов есть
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

; Строка статуса по имени, как его назвал владелец (0.18.0, маршрутизатор
; моста). Сначала точное совпадение ("==" в Papyrus регистра не различает);
; затем - единственное имя вида, содержащее названное ("Kennel" -> "Time in
; the Kennel"). Несколько таких или ни одного - "": имени нет в массиве.
; Состояние любое: скрытое событие остаётся событием, а блокнутое отбивает
; сам маршрутизатор - правилами ядра и текстом отказа.
String Function FindRow(String kinds, String name, String key = "") Global
    If name == ""
        Return ""
    EndIf
    If key == ""
        key = LiveKey()
    EndIf
    Int n = StorageUtil.StringListCount(None, key)
    String r = ""
    Int i = 0
    While i < n
        r = StorageUtil.StringListGet(None, key, i)
        If KindMatch(kinds, StKind(r)) && StName(r) == name
            Return r
        EndIf
        i += 1
    EndWhile
    ; вхождение ищем только у длинного имени: короткий обрывок ("a", "the")
    ; слишком легко окажется единственным
    If StringUtil.GetLength(name) < 3
        Return ""
    EndIf
    String hit = ""
    Bool many = False
    i = 0
    While i < n
        r = StorageUtil.StringListGet(None, key, i)
        If KindMatch(kinds, StKind(r)) && StringUtil.Find(StName(r), name) >= 0
            If hit != ""
                many = True
            Else
                hit = r
            EndIf
        EndIf
        i += 1
    EndWhile
    If many
        Return ""
    EndIf
    Return hit
EndFunction

; ===========================================================================
; Перенос ключей настроек (0.18.0)
; ===========================================================================
; До 0.18.0 видом события была буква ИСТОЧНИКА (d - сделка MP, e - сцена MP,
; o - сцена ядра, r - поручение, c - визит к двору), и она стояла в ключах
; настроек игрока: "MPN_Off|<вид>|<имя>", "MPN_CD|<вид>|<имя>",
; "MPN_CDAt|<вид>|<имя>". Вид стал словом (rule / scene / errand) - старые
; ключи перекладываются под новые имена, иначе выключенные игроком события
; и их кулдауны на старом сейве потерялись бы.
;
; Перенос идёт в сборке статусов, по строкам каталога, ДО правил ядра этой
; строки (AddKind), и только пока у источника не стоит флаг
; "MPN_KeysMigrated|<source>". Флаг источника MP ставится лишь когда MP
; установлен - появился позже в том же сейве, его настройки тоже переедут.
; Идемпотентно: переносится только то, чего под новым ключом нет; старый
; ключ снимается.

; Старый вид для переноса: "" - переносить нечего (уже сделан).
String Function LegacyKind(String source, String oldKind) Global
    If oldKind == "" || StorageUtil.GetIntValue(None, "MPN_KeysMigrated|" + source, 0) == 1
        Return ""
    EndIf
    Return oldKind
EndFunction

; Перенос для источника сделан (зовёт мост, когда каталог источника обработан).
Function KeysMigrated(String source) Global
    StorageUtil.SetIntValue(None, "MPN_KeysMigrated|" + source, 1)
EndFunction

; Перенос настроек одного события. oldName - имя до 0.18.0, "" = имя прежнее.
Function MigrateKeys(String oldKind, String oldName, String kind, String name) Global
    If oldName == ""
        oldName = name
    EndIf
    String old = "|" + oldKind + "|" + oldName
    String now = "|" + kind + "|" + name
    Int moved = 0
    If StorageUtil.GetIntValue(None, "MPN_Off" + old, 0) == 1 && !IsOff(kind, name)
        StorageUtil.SetIntValue(None, "MPN_Off" + now, 1)
        moved += 1
    EndIf
    StorageUtil.UnSetIntValue(None, "MPN_Off" + old)
    Int days = StorageUtil.GetIntValue(None, "MPN_CD" + old, 0)
    If days > 0 && CdDays(kind, name) <= 0
        StorageUtil.SetIntValue(None, CdKey(kind, name), days)
        moved += 1
    EndIf
    StorageUtil.UnSetIntValue(None, "MPN_CD" + old)
    Float at = StorageUtil.GetFloatValue(None, "MPN_CDAt" + old, -1.0)
    If at >= 0.0 && StorageUtil.GetFloatValue(None, "MPN_CDAt" + now, -1.0) < 0.0
        StorageUtil.SetFloatValue(None, "MPN_CDAt" + now, at)
        moved += 1
    EndIf
    StorageUtil.UnSetFloatValue(None, "MPN_CDAt" + old)
    If moved > 0
        Debug.Trace("[Petplay AI] settings moved to the new keys: " + old + " -> " + now + " (" + moved + ")")
    EndIf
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
; правда правил ядра. PETPLAY-AI (0.20.1): пометки "kept out of dungeons" нет -
; в данже блокнуто всё, правило карточки не описывает.
String Function WhereText(String tags) Global
    String t = "Anywhere"
    If HasTag(tags, "town")
        t = "A town or a home"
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

; ===========================================================================
; Правила на питомце и лимит правил (0.19.0)
; ===========================================================================
; Список "MPN_RulesNow" - правила, стоящие на питомце прямо сейчас, из всех
; источников пула: строка "имя|статус игроку|статус владельцу" по каждому.
; Источник публикует список в начале сборки статусов (мост: RulesNowBegin,
; затем RulesNowAdd на каждое своё правило; пока источник один - MP). Ядро
; читает список в CoreBlock: правило из списка блокнуто кодом "active" (на
; карточке - его статус игроку), число строк - счётчик лимита. Панели список
; уходит как есть (MPN_UI.OnPetRecord).
; Тексты статусов - дело источника: какой-то статус уйдёт или появится
; новый - ядро и страница панели не меняются.
; Имена статусов в списке могут не совпадать с теми, что видит нейросеть в
; строке "Rules on the pet" (MPN_Deals): там - голосом владельца, здесь
; игроку и владельцу своими словами.

; Начать список заново - зовёт мост в начале каждой сборки
Function RulesNowBegin() Global
    StorageUtil.StringListClear(None, "MPN_RulesNow")
EndFunction

; Добавить правило, стоящее на питомце. toPlayer - статус игроку (панель),
; toOwner - тому же статусу словами владельца (отказ действию)
Function RulesNowAdd(String name, String toPlayer, String toOwner) Global
    If name == ""
        Return
    EndIf
    StorageUtil.StringListAdd(None, "MPN_RulesNow", name + "|" + toPlayer + "|" + toOwner)
EndFunction

; Сколько правил стоит на питомце - счётчик лимита
Int Function RulesOn() Global
    Return StorageUtil.StringListCount(None, "MPN_RulesNow")
EndFunction

; Строка списка для правила ("" = его на питомце нет)
String Function OnPetRow(String name) Global
    Int n = RulesOn()
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, "MPN_RulesNow", i)
        If Field(r, 0) == name
            Return r
        EndIf
        i += 1
    EndWhile
    Return ""
EndFunction

String Function OnPetToPlayer(String name) Global
    Return Field(OnPetRow(name), 1)
EndFunction

String Function OnPetToOwner(String name) Global
    Return Field(OnPetRow(name), 2)
EndFunction

; PETPLAY-AI (0.20.0): список "MPN_RulesViolated" - имена правил из списка
; выше, которые нарушаются прямо сейчас. "Тик нарушения" - состояние, а не
; событие: источник отмечает своё правило при публикации списка, ядро читает
; список в тике моста (MPN_Bridge.CheckRuleViolations) и само решает, когда и
; что сказать владельцу. Как источник узнаёт о нарушении - его дело: ядро про
; внутренний код правила не знает.

; Начать список заново - вместе со списком правил
Function RulesViolatedBegin() Global
    StorageUtil.StringListClear(None, "MPN_RulesViolated")
EndFunction

; Отметить правило как нарушаемое прямо сейчас (повтор не дублируется)
Function RulesViolatedAdd(String name) Global
    If name == ""
        Return
    EndIf
    StorageUtil.StringListAdd(None, "MPN_RulesViolated", name, False)
EndFunction

; Лимит одновременных правил - настройка ядра: 0-10, ключ "MPN_MaxRules",
; вкладка Core панели (MPN_UI.ApplySetting). До 0.19.0 лимит был слайдером
; Mothra's Petplay ("Deals at the same time"): мост переносит его значение
; сюда при первом включении AI-режима и держит лимит MP равным нашему, пока
; режим включён (MPN_Bridge.SaveChances / PublishSnapshot).
Int Function MaxRules() Global
    Return StorageUtil.GetIntValue(None, "MPN_MaxRules", 10)
EndFunction

Function SetMaxRules(Int n) Global
    If n < 0
        n = 0
    ElseIf n > 10
        n = 10
    EndIf
    StorageUtil.SetIntValue(None, "MPN_MaxRules", n)
EndFunction

; Лимит словами - для карточек правил, пока он держит
String Function LimitText() Global
    Int mx = MaxRules()
    If mx == 0
        Return "no rules are allowed (the limit is 0)"
    EndIf
    Return "the limit of rules is reached (" + RulesOn() + " of " + mx + ")"
EndFunction
