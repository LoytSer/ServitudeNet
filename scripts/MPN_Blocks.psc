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
  (0.15.0, читает интерфейс). tags - через запятую без пробелов: служебные
  пометки ядра (town - блок "не в городе" и место в строке "Conditions" - до
  0.41.1 "Where it starts", instant -
  свободное место в лимите правил; HasTag сравнивает слово целиком) и метки
  игрока (0.41.0: device, heavy, adultery, creature, long - их рисует
  карточка панели строкой "Tags"). Ядро читает из них три: device - лимит
  девайсовых правил (0.41.0), creature и adultery - тумблеры контента
  (0.41.0, ContentBlock); heavy и long пока только на карточке;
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
  правила блокнуты кодом "limit". С 0.41.0 источник отдаёт RulesNowAdd и
  теги правила (четвёртый аргумент; строка списка та же), ядро держит рядом
  счётчик девайсовых правил ("MPN_DeviceRulesOn") и настройку
  "MPN_MaxDeviceRules" (0-10, нет ключа = 10): достигнут - остальные правила
  с тегом device блокнуты кодом "devlimit", прочие свободны. Список "MPN_RulesViolated" (0.20.0) - имена
  правил из него, которые нарушаются прямо сейчас ("тик нарушения": читает
  MPN_Bridge.CheckRuleViolations); "MPN_ViolRepeat" (0.39.2) - пауза между
  словами владельцу о нарушаемом праве, целые минуты РЕАЛЬНОГО времени 1-5
  (нет ключа = 3; ViolationMinutes);
- фейлы: FormList "MPN_Failed|<имя сцены>" (Location-формы, где сцена умерла
  при старте) + журнал "MPN_FailedLog" ("имя|место|день");
- кулдауны (0.16.0, см. секцию "Кулдауны и сцены"): "MPN_CD|<kind>|<name>"
  (собственный кулдаун ивента, игровых дней; нет ключа = 0 = выкл),
  "MPN_CDGlobal" (глобальный кулдаун, игровых часов; 0 = выкл),
  "MPN_CDAt|<kind>|<name>" / "MPN_CDGlobalAt" (игровое время, когда кулдаун
  начался), "MPN_RulesSeen" (0.31.0: имена правил, стоявших на питомце на
  прошлом тике, - по их уходу начинается собственный кулдаун правила);
- сцена (0.16.0): "MPN_SceneOn" (1 = сцена идёт: все ивенты блокнуты),
  "MPN_SceneKey" ("kind|name" идущей сцены), "MPN_SceneName" (имя для
  отказов и панели).

kind (0.18.0) - ВИД события, одно слово на весь массив: rule - правило,
scene - сцена (сцены плагина, собственная сцена ядра "A time on display" и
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
sense (тег town вне города/дома); 0.41.0: creature / adultery (контент
выключен на под-вкладке Content - по тегу, для ивента любого источника и
вида), devlimit (лимит девайсовых правил), suspend (0.23.0), limit (0.19.0),
active (0.19.0); 0.41.1: missing (событию не хватает мода - карточка серая,
«Requires <мод>»; ключ "MPN_Req|<kind>|<name>" пишет источник, Requires);
0.42.0: repeat (окно повторов "последние N приказов" - ОДНА проверка ядра
для ивента любого источника и вида; до 0.42.0 она была написана пять раз -
SN_Rules, MPN_Scenes и три патча Petplay; последняя из причин: уступает
причинам ядра и опережает причины источника).
Источник: place (механически не начнётся), hour (0.41.1: сцена вне своих
часов - место и час делит источник, pp_eventManager.MPN_EventBlockReason),
busy (занято), off (выключен собственным MCM источника).

Ключи настроек (пишет панель Magelight - MPN_UI, с 0.15.0):
"MPN_Off|<kind>|<name>" (1 = выключен игроком), "MPN_Rule|dungeon" (1 =
правило данжа включено, по умолчанию 1), "MPN_Rule|sense" (1 = правило
смысла включено, по умолчанию 1); с 0.16.0 - "MPN_CD|<kind>|<name>" (0-30
игровых дней) и "MPN_CDGlobal" (0-100 игровых часов), оба по умолчанию 0.
0.41.0: "MPN_Content|creature" и "MPN_Content|adultery" (1 = контент
разрешён; ключа нет = выключено - по слову пользователя оба off по
умолчанию). 0.41.1: "MPN_Req|<kind>|<name>" - имя мода, которого не хватает
событию (пишет ИСТОЧНИК своим каталогом - MPN_Blocks.Requires; пустое имя
стирает ключ): событие стоит серым, "Requires <мод>". 0.41.1:
"MPN_Cond|<kind>|<name>" - условия события словами источника (место и часы,
строка "Conditions" карточки; пишет источник - MPN_Blocks.Conditions).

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
Substring с вычисленной длиной. С 0.39.0 строка с известным числом полей
разбирается немногими вызовами игры (SplitFields): одним, если ответ игры
годится, иначе своим проходом - поиск на границу полей; строку иного формата
разбирает Field.}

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

; PETPLAY-AI (0.39.0): строка с ИЗВЕСТНЫМ числом полей, разобранная немногими
; вызовами игры - для дорог, где строк много: записи панели
; (MPN_UI.EventRecord), список статусов (Unpack), каталоги (AddKind). До 0.39.0
; каждое поле искало свой разделитель с начала строки (Field): восемь полей
; строки статуса - около шестидесяти вызовов на строку, а вызов игры в
; профиле пользователя стоит доли миллисекунды - две посылки записей и
; пересборка списков ели секунды под паузой панели (его лог 23.12: посылка
; 4-6,5 с, из них вызовы страницы 0,2 с; пересборка 2,5-4 с и вне паузы).
; Три дороги. (1) Один вызов игры (StringUtil.Split) - ответ берётся, когда в
; нём ровно want полей. (2) PETPLAY-AI (0.39.1): ответ не годится - свой
; проход: один поиск разделителя на границу полей и один срез на непустое поле
; (около двадцати вызовов на восемь полей вместо шестидесяти). Эта дорога
; нужна потому, что игра ОПУСКАЕТ пустые поля из ответа Split (прогон
; пользователя 24.12 на 0.39.0: из 22 строк одна прошла первым вызовом - та,
; у которой пустых полей нет; у каждого доступного ивента поле кода пусто).
; (3) Пустой массив - и спрашивающий разбирает строку прежним путём (Field):
; полей не столько, сколько нужно (строка старого формата, "|" в тексте).
; На любом ответе игры поля выходят те же (гейт: оба ответа)
String[] Function SplitFields(String s, Int want) Global
    String[] empty = Utility.CreateStringArray(0)
    If s == "" || want < 1
        Return empty
    EndIf
    String[] p = StringUtil.Split(s, "|")
    If p
        If p.Length == want
            Return p
        EndIf
    EndIf
    String[] f = Utility.CreateStringArray(want)
    Int start = 0
    Int i = 0
    While i < want - 1
        Int bar = StringUtil.Find(s, "|", start)
        If bar < 0
            Return empty        ; полей меньше, чем нужно
        EndIf
        If bar > start
            f[i] = StringUtil.Substring(s, start, bar - start)
        EndIf
        start = bar + 1
        i += 1
    EndWhile
    ; последнее поле - до конца строки; ещё один разделитель в нём - полей
    ; больше, чем нужно
    If StringUtil.Find(s, "|", start) >= 0
        Return empty
    EndIf
    If start < StringUtil.GetLength(s)
        f[want - 1] = StringUtil.Substring(s, start)
    EndIf
    Return f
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
    ; PETPLAY-AI (0.41.1): событию не хватает мода (ключ "MPN_Req|kind|имя"
    ; пишет источник своим каталогом - Requires). Серым, "Requires <мод>" - выше
    ; всяких временных причин и тумблеров контента: блок не снимется, пока
    ; игрок не поставит мод, а контент имеет смысл только при моду. Ниже
    ; собственного тумблера: выбор игрока первее
    String lacking = Required(kind, name)
    If lacking != ""
        Return "missing"
    EndIf
    ; PETPLAY-AI (0.41.0): контент выключен игроком - тумблеры под-вкладки
    ; Content ("Allow creature content" / "Allow adultery content"). Блок ЯДРА
    ; по тегу строки - для ивента любого источника и вида, пока тег не
    ; разрешён; стоит сразу после собственного тумблера ивента
    String content = ContentBlock(tags)
    If content != ""
        Return content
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
    ; PETPLAY-AI (0.41.0): лимит девайсовых правил - "Maximum device rules" на
    ; Blocks (слово пользователя 25.12.2026: правил не про девайсы меньше, пусть
    ; им легче попасть в выборку владельца). Считаются правила на питомце с
    ; тегом device (DeviceRulesOn), блокнут тоже только правила с тегом - прочие
    ; свободны. Общий лимит стоит выше: достигнуты оба - карточка назовёт общий.
    ; Слово device ищем в поле тегов одним вызовом игры (Find без регистра), а не
    ; HasTag: та разбирает строку по словам на каждой из проверок, а та идёт по
    ; каждой строке на каждой сборке списков
    If kind == "rule" && StringUtil.Find(tags, "device") >= 0 && DeviceRulesOn() >= MaxDeviceRules()
        Return "devlimit"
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
    ; PETPLAY-AI (0.42.0): окно повторов (слайдер "Don't repeat past" на
    ; Blocks, ключ MPN_NoRepeat; список "MPN_Barred" из истории владельца
    ; MPN_Hist строит мост) - одна проверка ядра для ивента любого источника
    ; и вида (слово пользователя 25.12.2026: новый плагин получает её сам, её
    ; не пишут руками в каждом). Последняя из причин: уступает собственным
    ; причинам ядра (кулдаун, данж, занято...) и опережает причины источника
    ; (AddKind ставит в строку код ядра первым). Окно выключено (0) - список
    ; не спрашивается вовсе
    If StorageUtil.GetIntValue(None, "MPN_NoRepeat", 0) > 0 && StorageUtil.StringListFind(None, "MPN_Barred", HistWord(kind) + "|" + name) >= 0
        Return "repeat"
    EndIf
    Return ""
EndFunction

; PETPLAY-AI (0.42.0): каким словом вид ивента записан в истории владельца
; (MPN_Hist - "kind|what|время") и в списке окна повторов MPN_Barred.
; Правило - "deal" (слово истории правил Petplay, его же пишет ядро для
; своих правил), сцена - "event", поручение и трюк - своими словами
String Function HistWord(String kind) Global
    If kind == "rule"
        Return "deal"
    ElseIf kind == "scene"
        Return "event"
    EndIf
    Return kind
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
    ; PETPLAY-AI (0.41.1): сцена вне своих часов - код ИСТОЧНИКА (слово
    ; пользователя 25.12.2026: причина "не здесь" делится на место и час)
    ElseIf code == "hour"
        Return "it does not begin at this hour"
    ElseIf code == "busy"
        Return "something else is already going on"
    ; PETPLAY-AI (0.42.0): окно повторов - теперь причина ЯДРА (CoreBlock); слова прежние
    ElseIf code == "repeat"
        Return "happened recently"
    ElseIf code == "active"
        Return "already on your pet"
    ElseIf code == "limit"
        Return LimitText()
    ; PETPLAY-AI (0.41.0): лимит девайсовых правил; контент, выключенный на под-вкладке Content (код - имя тега)
    ElseIf code == "devlimit"
        Return DeviceLimitText()
    ElseIf IsContentCode(code)
        Return code + " content is off"
    ; PETPLAY-AI (0.41.1): событию не хватает мода - имя мода называет ReasonOf;
    ; без ключа (такого не бывает) - общая строка
    ElseIf code == "missing"
        Return "requires a mod that is not installed"
    ; PETPLAY-AI (0.23.0): пауза мода
    ElseIf code == "suspend"
        Return "the mod is suspended"
    ; PETPLAY-AI (0.32.0): законы и регистрация выключены (тумблер на Settings вкладки Petplay) - код строки визита к двору
    ElseIf code == "laws"
        Return "laws and registration are switched off"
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
    ; PETPLAY-AI (0.41.1): событию не хватает мода - "requires <мод>"; страница
    ; пишет первую букву заглавной, буквы имени мода - как их написал источник
    ElseIf code == "missing"
        Return "requires " + Required(kind, name)
    EndIf
    Return ReasonText(code)
EndFunction

; PETPLAY-AI (0.40.2): тяжёлый бондаж на питомце мешает сценам PETPLAY - единый
; отказ для них (pp_eventManager.MPN_EventBlockReason, MPN_Actions.StartEvent).
; Сам плагин при нём не начинает ни одной своей сцены, а владелец до 0.40.2
; читал безликое "it cannot start right now" (слово пользователя 25.12.2026:
; «блокировать такие сцены с понятным описанием "heavy bondage prevents
; this scene"»). Сцену ЯДРА тяжёлый бондаж не блокирует - она снимает его на
; время (MPN_Scenes.ExecuteNight, его слово того же дня). Блок временный:
; снимается, когда питомца освободят. Признак тяжёлого - SN_Rules.HeavyWorn
String Function HeavySceneBlock() Global
    Return "busy|Heavy bondage prevents this scene - free your pet of it first"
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
    ; PETPLAY-AI (0.42.0): окно повторов - ивент был среди последних приказов
    ; владельца. Семейство текстов кулдауна, но без срока: окно измеряется
    ; приказами, а не часами. Тексты - черновики плана 0.42.0, утверждённого
    ; пользователем 25.12.2026 без правок; визит к двору получает текст сцены
    ElseIf code == "repeat"
        If kind == "rule"
            Return "The rule '" + name + "' was set not long ago - reach for something else this time."
        ElseIf kind == "errand"
            Return "The '" + name + "' errand was given not long ago - reach for something else this time."
        ElseIf kind == "trick"
            Return "The '" + name + "' trick was had not long ago - reach for something else this time."
        EndIf
        Return "The '" + name + "' scene was held not long ago - reach for something else this time."
    ; 0.41.0: тот же отказ слышит владелец о контенте, выключенном на под-вкладке
    ; Content (коды creature / adultery): событие для него закрыто - почему, знает игрок
    ; 0.41.1: и о событии, которому не хватает мода (код missing) - о модах владелец не слышит
    ElseIf code == "off" || IsContentCode(code) || code == "missing"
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
    ; PETPLAY-AI (0.41.0): лимит девайсовых правил - та же форма, имя лимита другое
    ElseIf code == "devlimit"
        Return "No new device rule now - your pet already carries all the device rules you allow at once (" + DeviceRulesOn() + " of " + MaxDeviceRules() + ")."
    EndIf
    Return "The '" + name + "' is not available right now - pick from your current lists."
EndFunction

; Диагностика: какой вызов отбил блок (Papyrus-лог).
Function Trace(String kind, String name, String code) Global
    Debug.Trace("[ServitudeNet] blocked (" + code + "): " + kind + "|" + name)
EndFunction

; ===========================================================================
; Состояние ивентов: список статусов в двух буферах
; ===========================================================================
; PETPLAY-AI (0.15.2): тик собирает новый список в СВОБОДНОМ буфере (Begin
; возвращает его ключ и чистит), в конце одним присваиванием делает его
; живым (Commit). Читатели - MCM и панель Magelight - берут живой (LiveKey) и
; всегда видят цельную картину. Прежде список чистился и собирался у них на
; глазах, а при открытом меню (игра на паузе) сборка шла 20-100 с (прогон
; 0.15.1). (Причиной была не пауза, а ожидание внутри вызванной функции
; каталога плагина - найдено в 0.35.1; с 0.36.0 панель сама просит тик моста
; пересобрать списки и получает готовый список - MPN_UI.)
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
; станет живым). Дверь не переживает загрузку сейва (мост отпускает её в
; OnGameLoaded), а занятой дольше двух минут - вскрывается.
; PETPLAY-AI (0.36.3): ДВЕРЬ - ОДИН ВЫЗОВ. До 0.36.2 признак "сборка идёт"
; ставился ДВУМЯ записями (занято, затем время), а читался до них: два стека
; мода, начавшие сборку в один момент (открытие панели в ту же секунду, когда
; тик моста кончил свою сборку), оба проходили - и писали в ОДИН буфер.
; Лог пользователя 2026-12-20: 10 ошибок "Mismatched types assigning to
; ::temp32" / "Cannot cast from None to String[]" за сеанс, списки 0/0 и
; панель с 51 карточкой вместо 52. Papyrus исполняет стеки поочерёдно и
; переключает их между любыми инструкциями - "прочитал, потом записал" не
; атомарно. Атомарен один native-вызов: StorageUtil.IntListAdd без дубликатов
; возвращает -1, когда элемент уже есть (исходник StorageUtil, Data.cpp
; Lists<T,S>::ListAdd), и не добавляет второй. Дверь - список из одного
; элемента: взять = добавить; занята = -1; отпустить = очистить список
String Function DoorKey() Global
    Return "MPN_StatusDoor"
EndFunction

Bool Function TakeDoor() Global
    If StorageUtil.IntListAdd(None, DoorKey(), 1, False) < 0
        ; занята: живой сборкой - или той, чей стек погиб (загрузка, стоп).
        ; Живая - от 0 секунд (только что: время ещё не поставлено либо поставлено
        ; в этот же миг) до двух минут. "Возраст больше нуля" здесь было дырой
        ; (так же писалось до 0.36.3): сборка возрастом ровно 0 читалась как
        ; мёртвая - нашёл тест на скомпилированном коде
        Float stamp = StorageUtil.GetFloatValue(None, "MPN_StatusBusyAt", 0.0)
        Float age = Utility.GetCurrentRealTime() - stamp
        If stamp <= 0.0 || (age >= 0.0 && age < 120.0)
            Return False
        EndIf
        ; мёртвая: вскрыть и взять самому - одна попытка (могли успеть раньше)
        StorageUtil.IntListClear(None, DoorKey())
        If StorageUtil.IntListAdd(None, DoorKey(), 1, False) < 0
            Return False
        EndIf
    EndIf
    Return True
EndFunction

String Function Begin() Global
    If !TakeDoor()
        Return ""
    EndIf
    String work = "MPN_Status"
    If LiveKey() == "MPN_Status"
        work = "MPN_StatusB"
    EndIf
    StorageUtil.StringListClear(None, work)
    ; PETPLAY-AI (0.36.0): ключи "kind|name" строк этого буфера - по ним AddKind
    ; узнаёт дубль одним поиском (см. KeysKey)
    StorageUtil.StringListClear(None, KeysKey(work))
    ; PETPLAY-AI (0.36.3): номер сборки - уникален (счётчик одним вызовом:
    ; AdjustIntValue прибавляет и возвращает новое значение). Его помнит
    ; сборка (BuildId): если дверь у неё отобрали (ServePanel решил, что она
    ; погибла, и вскрыл), она не публикует список и не отпускает чужую дверь
    Int id = StorageUtil.AdjustIntValue(None, "MPN_StatusSeq", 1)
    StorageUtil.SetIntValue(None, "MPN_StatusOwner", id)
    StorageUtil.SetFloatValue(None, "MPN_StatusBusyAt", Utility.GetCurrentRealTime())
    Return work
EndFunction

; PETPLAY-AI (0.36.3): номер сборки, которой принадлежит дверь (0 - дверь
; свободна). Сборка запоминает его сразу после Begin и спрашивает Mine перед
; тем, что пишет в общие ключи (Finish) и в Commit
Int Function BuildId() Global
    If StorageUtil.IntListCount(None, DoorKey()) == 0
        Return 0
    EndIf
    Return StorageUtil.GetIntValue(None, "MPN_StatusOwner", 0)
EndFunction

Bool Function Mine(Int id) Global
    Return id != 0 && StorageUtil.IntListCount(None, DoorKey()) > 0 && (StorageUtil.GetIntValue(None, "MPN_StatusOwner", 0) == id)
EndFunction

; PETPLAY-AI (0.36.0): ключ списка "kind|name" строк буфера key - дубль ищется
; по нему, а не просмотром самого буфера со разбором каждой строки
String Function KeysKey(String key) Global
    Return key + "Keys"
EndFunction

; Конец тика: собранный буфер становится живым. work = "" - только отпустить
; дверь (загрузка сейва).
; PETPLAY-AI (0.36.3): id - номер сборки (BuildId). Дверь за это время
; отобрали - сборка ничего не публикует и чужую дверь не трогает: её дописанные
; строки в буфер пропускаются как дубли (список ключей буфера), а меню
; владельца она не пишет (Mine проверяется перед Finish)
Function Commit(String work, Int id = 0) Global
    If work != "" && id != 0 && !Mine(id)
        Return
    EndIf
    If work != ""
        StorageUtil.SetStringValue(None, "MPN_StatusLive", work)
        StorageUtil.SetIntValue(None, "MPN_StatusGen", Generation() + 1)
    EndIf
    StorageUtil.IntListClear(None, DoorKey())
    StorageUtil.UnSetIntValue(None, "MPN_StatusOwner")
    StorageUtil.UnSetFloatValue(None, "MPN_StatusBusyAt")
    StorageUtil.UnSetIntValue(None, "MPN_StatusBusy")     ; признак версий до 0.36.3 - в их сейвах
EndFunction

; PETPLAY-AI (0.36.2): сколько секунд назад началась сборка, держащая дверь
; (Begin); -1 - дверь свободна, 0 - занята, но время ещё не поставлено.
; Читает мост, когда списки просят из открытой панели (MPN_Bridge.ServePanel)
; и когда панель закрывают (MPN_UI.ClosePanel)
Float Function BusyAge() Global
    If StorageUtil.IntListCount(None, DoorKey()) == 0
        Return -1.0
    EndIf
    Float stamp = StorageUtil.GetFloatValue(None, "MPN_StatusBusyAt", 0.0)
    Float age = Utility.GetCurrentRealTime() - stamp
    If stamp <= 0.0 || age < 0.0
        Return 0.0
    EndIf
    Return age
EndFunction

; Добавить ивенты источника в статус. Прошедшие правила ядра и не блокнутые
; источником получают state "avail" (из них мост выбирает скоуп), sampled =
; False - источник вне выборки (визит к двору, пока включён его тумблер -
; 0.38.0): доступное сразу "scope".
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
        ; PETPLAY-AI (0.39.0): строка каталога разбирается немногими вызовами игры
        ; (SplitFields) - пять полей по очереди (RowName, RowTags, RowCode, RowText,
        ; RowDesc) искали разделитель с начала строки раз тридцать на каждую.
        ; PETPLAY-AI (0.39.1): блокнутая строка каталога несёт четыре поля - без
        ; описания (так пишет Row): её место занимает текст. Строка старого
        ; формата и строка, где в тексте встретился "|", разбираются как прежде
        String[] p = SplitFields(rows[i], 5)
        Int got = p.Length
        If got != 5
            p = SplitFields(rows[i], 4)
            got = p.Length
        EndIf
        String name
        String tags
        String scode
        String text
        String desc
        If got == 5 || got == 4
            name = p[0]
            tags = p[1]
            scode = p[2]
            text = p[3]
            ; объявление локальной не сбрасывает её: без этой строки строка без
            ; описания получила бы описание предыдущей строки (поймано гейтом)
            desc = ""
            If got == 5
                desc = p[4]
            EndIf
        Else
            name = RowName(rows[i])
            tags = RowTags(rows[i])
            scode = RowCode(rows[i])
            text = RowText(rows[i])
            desc = RowDesc(rows[i])
        EndIf
        If name != ""
            If oldKind != ""
                MigrateKeys(oldKind, oldName, kind, name)
            EndIf
            ; PETPLAY-AI (0.36.0): дубль - по списку ключей этого буфера (один
            ; поиск). Прежде каждая строка просматривала весь уже собранный
            ; список, разбирая каждую: на 50 строк - около 1300 чтений с
            ; разбором за сборку
            String kn = kind + "|" + name
            If StorageUtil.StringListFind(None, KeysKey(key), kn) >= 0
                Debug.Trace("[ServitudeNet] duplicate event " + kn + " - the first one stays, '" + source + "' is not added")
            Else
                String code = CoreBlock(kind, name, tags)
                If code == ""
                    code = scode
                EndIf
                String st = "avail"
                If code != ""
                    st = "blocked"
                ElseIf !sampled
                    st = "scope"
                EndIf
                ; PETPLAY-AI (0.15.0): desc и tags - панели Magelight; у строки
                ; старого формата (без 5-го поля) описания нет - берём text
                If desc == ""
                    desc = text
                EndIf
                StorageUtil.StringListAdd(None, KeysKey(key), kn, False)
                StorageUtil.StringListAdd(None, key, kn + "|" + st + "|" + code + "|" + text + "|" + desc + "|" + tags + "|" + source, False)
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
        Debug.Trace("[ServitudeNet] settings moved to the new keys: " + old + " -> " + now + " (" + moved + ")")
    EndIf
EndFunction

; PETPLAY-AI (0.40.0): ПЕРЕИМЕНОВАНИЕ события. MigrateKeys переносит только
; ключи "выключен" и кулдаунов - а событие помнят ещё и историей "недавних
; активностей" (MPN_Hist: "histKind|имя|время"; из неё мост строит MPN_Barred -
; окно "не повторять" и строку "недавнего" владельцу). Здесь записи со старого
; имени переименовываются; histKind - вид записи в истории (у всех сцен -
; "event", у трюков - "trick", у правил - "deal"; см. MPN_Actions.NoteActivity).
; Идемпотентно: после переноса старых записей не остаётся. Возвращает число
; перенесённых записей. Записи о провалах (MPN_Failed) не трогает: старое имя
; там никому не мешает - на новое имя блок не действует, снимет его кнопка
; "Re-enable all failed scenes".
Int Function MigrateHistory(String histKind, String oldName, String newName) Global
    String old = histKind + "|" + oldName + "|"
    Int moved = 0
    Int i = 0
    Int n = StorageUtil.StringListCount(None, "MPN_Hist")
    While i < n
        String e = StorageUtil.StringListGet(None, "MPN_Hist", i)
        If e != "" && StringUtil.Find(e, old) == 0
            StorageUtil.StringListSet(None, "MPN_Hist", i, histKind + "|" + newName + "|" + StringUtil.Substring(e, StringUtil.GetLength(old)))
            moved += 1
        EndIf
        i += 1
    EndWhile
    If moved > 0
        Debug.Trace("[ServitudeNet] history moved to the new name: " + old + " -> " + histKind + "|" + newName + " (" + moved + ")")
    EndIf
    Return moved
EndFunction

; PETPLAY-AI (0.40.0): переименование одним вызовом - "выключен", кулдауны и
; история. pair - "старое имя|новое имя" (его держит источник события).
Function RenameEvent(String kind, String histKind, String pair) Global
    Int bar = StringUtil.Find(pair, "|")
    String oldName = StringUtil.Substring(pair, 0, bar)
    String newName = StringUtil.Substring(pair, bar + 1)
    MigrateKeys(kind, oldName, kind, newName)
    MigrateHistory(histKind, oldName, newName)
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
    Return CodesText(codes, counts)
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
; Один проход по списку (0.36.0)
; ===========================================================================
; Сборка списков читала собранный список снова и снова: на каждый вопрос
; (сколько строк вида доступно, тексты в скоупе, число скрытых, коды блоков,
; заблокирована ли запись истории) - отдельный проход, и в нём каждая строка
; читалась из StorageUtil и разбиралась заново. На 50 строк выходило около 75
; проходов (ещё поиск дублей в AddKind просматривал весь список) - 5-7 секунд
; каждой сборки в полном профиле пользователя. Теперь список читается и
; разбирается ОДИН раз (Unpack), а все вопросы отвечает один проход по
; разобранному - без чтений из хранилища и без разбора полей.

; Номер вида в таблице прохода: 0 rule, 1 scene, 2 errand, 3 trick; прочий -1.
Int Function KindIndex(String kind) Global
    If kind == "rule"
        Return 0
    ElseIf kind == "scene"
        Return 1
    ElseIf kind == "errand"
        Return 2
    ElseIf kind == "trick"
        Return 3
    EndIf
    Return -1
EndFunction

; Номер состояния: 0 avail, 1 blocked, 2 scope, 3 hidden; прочее -1.
Int Function StateIndex(String st) Global
    If st == "avail"
        Return 0
    ElseIf st == "blocked"
        Return 1
    ElseIf st == "scope"
        Return 2
    ElseIf st == "hidden"
        Return 3
    EndIf
    Return -1
EndFunction

; Шаг разобранного списка - шесть записей на строку: kind, name, state, code,
; text и сама строка списка (число стоит в коде проходов)

; Весь список, прочитанный и разобранный один раз: на строку шесть записей
; (kind, name, state, code, text, строка). Прочие поля интерфейс достаёт сам
; из живого списка
String[] Function Unpack(String key = "") Global
    If key == ""
        key = LiveKey()
    EndIf
    Int n = StorageUtil.StringListCount(None, key)
    String[] f = Utility.CreateStringArray(n * 6)
    Int i = 0
    While i < n
        String r = StorageUtil.StringListGet(None, key, i)
        Int a = i * 6
        ; PETPLAY-AI (0.39.0): строка статуса (восемь полей) разбирается немногими
        ; вызовами игры (SplitFields) - прежде четыре поля по очереди искали
        ; разделитель с начала строки, двадцать с лишним вызовов на строку.
        ; Строка не в восемь полей (старый формат, "|" в тексте) - как прежде
        String[] p = SplitFields(r, 8)
        If p.Length == 8
            f[a] = p[0]
            f[a + 1] = p[1]
            f[a + 2] = p[2]
            f[a + 3] = p[3]
            f[a + 4] = p[4]
        Else
            f[a] = StKind(r)
            f[a + 1] = StName(r)
            f[a + 2] = StState(r)
            f[a + 3] = StCode(r)
            f[a + 4] = StText(r)
        EndIf
        f[a + 5] = r
        i += 1
    EndWhile
    Return f
EndFunction

; Сколько строк каждого вида стоит в каждом состоянии: Int[16], вид * 4 +
; состояние (KindIndex, StateIndex). Строки прочих видов и состояний не считаются
Int[] Function Tally(String[] f) Global
    Int[] t = Utility.CreateIntArray(16)
    Int a = 0
    While a < f.Length
        Int k = KindIndex(f[a])
        Int s = StateIndex(f[a + 2])
        If k >= 0 && s >= 0
            t[k * 4 + s] = t[k * 4 + s] + 1
        EndIf
        a += 6
    EndWhile
    Return t
EndFunction

; Ключи "kind|name" доступных строк (выборка ещё не прошла) - пул выборки.
; kinds - набор видов через запятую, "" = любые; порядок - как в списке
String[] Function AvailKeysOf(String[] f, String kinds = "") Global
    Int n = 0
    Int a = 0
    While a < f.Length
        If f[a + 2] == "avail" && KindMatch(kinds, f[a])
            n += 1
        EndIf
        a += 6
    EndWhile
    String[] keys = Utility.CreateStringArray(n)
    Int i = 0
    a = 0
    While i < n
        If f[a + 2] == "avail" && KindMatch(kinds, f[a])
            keys[i] = f[a] + "|" + f[a + 1]
            i += 1
        EndIf
        a += 6
    EndWhile
    Return keys
EndFunction

; Номер строки вида с этим именем (точное совпадение) или -1. kinds - как выше
Int Function FindIn(String[] f, String kinds, String name) Global
    Int a = 0
    Int i = 0
    While a < f.Length
        If KindMatch(kinds, f[a]) && f[a + 1] == name
            Return i
        EndIf
        a += 6
        i += 1
    EndWhile
    Return -1
EndFunction

; Состояние строки вида с этим именем; "" - строки нет.
String Function StateOf(String[] f, String kinds, String name) Global
    Int at = FindIn(f, kinds, name)
    If at < 0
        Return ""
    EndIf
    Return f[at * 6 + 2]
EndFunction

; Блокнута ли строка "kind|name" (фильтр истории): строки нет - False.
Bool Function BlockedIn(String[] f, String kinds, String name) Global
    Return StateOf(f, kinds, name) == "blocked"
EndFunction

; Строка списка с другим состоянием: меняется только третье поле, остальное
; не разбирается и не собирается заново
String Function WithState(String row, String st) Global
    Int p1 = StringUtil.Find(row, "|")
    Int p2 = StringUtil.Find(row, "|", p1 + 1)
    Int p3 = StringUtil.Find(row, "|", p2 + 1)
    If p1 < 0 || p2 < 0 || p3 < 0
        Return row
    EndIf
    Return StringUtil.Substring(row, 0, p2 + 1) + st + StringUtil.Substring(row, p3)
EndFunction

; Текст кодов блоков: "place 3, failed 1" ("" = блокнутых нет); код без имени
; виден как "no code N". Код, которого ядро не знает, показывается как есть
String Function CodesText(String[] codes, Int[] counts) Global
    String t = ""
    Int i = 0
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

; Коды блоков разобранного списка одной строкой - как BlockedCodes
String Function CodesOf(String[] f) Global
    String[] codes = Utility.CreateStringArray(0)
    Int[] counts = Utility.CreateIntArray(0)
    Int a = 0
    While a < f.Length
        If f[a + 2] == "blocked"
            String c = f[a + 3]
            Int at = codes.Find(c)
            If at < 0
                codes = Utility.ResizeStringArray(codes, codes.Length + 1)
                counts = Utility.ResizeIntArray(counts, counts.Length + 1)
                at = codes.Length - 1
                codes[at] = c
            EndIf
            counts[at] = counts[at] + 1
        EndIf
        a += 6
    EndWhile
    Return CodesText(codes, counts)
EndFunction

; Выборка отмечена, витрины написаны (0.36.0) - одним проходом по разобранному
; списку. Доступная строка из выборки - "scope" (в списке переписывается
; третье поле), прочие доступные - "hidden". Строки в скоупе уходят в меню
; вида ("MPN_<вид>Menu", через "\n") и в список образцов ("MPN_Sample<вид>");
; числа - "<вид>Shown" и "<вид>Total" (в скоупе и скрытые). Вместо MarkScope и
; шестнадцати проходов Menu / Count / Lines. Возвращает подсчёт после отметки
; (как Tally) - его пишут в строку диагностики
Int[] Function Finish(String key, String[] f, String[] sample) Global
    String[] names = Utility.CreateStringArray(4)
    names[0] = "MPN_Deal"
    names[1] = "MPN_Event"
    names[2] = "MPN_Errand"
    names[3] = "MPN_Trick"
    String[] lists = Utility.CreateStringArray(4)
    lists[0] = "MPN_SampleDeals"
    lists[1] = "MPN_SampleEvents"
    lists[2] = "MPN_SampleErrands"
    lists[3] = "MPN_SampleTricks"
    String[] menu = Utility.CreateStringArray(4)
    Int[] shown = Utility.CreateIntArray(4)
    Int[] t = Utility.CreateIntArray(16)
    ; PETPLAY-AI (0.37.2): ивент, закреплённый «Trigger now» вне выборки (ключ "kind|name" - пишет
    ; MPN_Bridge.DeliverTrigger), стоит в скоупе СВЕРХ выборки: его строка идёт в витрину вида и
    ; «N of M» выходит на единицу больше. Выборку он не занимает; держится, пока выборка держится (MPN_Bridge.PublishSnapshot
    ; снимает закрепление, когда набор доступных меняется).
    ; Доступной строки с таким ключом в этой сборке нет (ивент поставлен, блокнут) - закрепление снимается
    String pin = StorageUtil.GetStringValue(None, "MPN_TriggerPin", "")
    Bool pinThere = False
    Int c = 0
    While c < 4
        StorageUtil.StringListClear(None, lists[c])
        c += 1
    EndWhile
    Int a = 0
    Int i = 0
    While a < f.Length
        Int k = KindIndex(f[a])
        String st = f[a + 2]
        If st == "avail"
            st = "hidden"
            String kk = f[a] + "|" + f[a + 1]
            If sample.Find(kk) >= 0 || kk == pin
                st = "scope"
            EndIf
            If kk == pin
                pinThere = True
            EndIf
            StorageUtil.StringListSet(None, key, i, WithState(f[a + 5], st))
        EndIf
        Int s = StateIndex(st)
        If k >= 0 && s >= 0
            t[k * 4 + s] = t[k * 4 + s] + 1
            If s == 2
                If menu[k] != ""
                    menu[k] = menu[k] + "\n"
                EndIf
                menu[k] = menu[k] + f[a + 4]
                StorageUtil.StringListAdd(None, lists[k], f[a + 4])
                shown[k] = shown[k] + 1
            EndIf
        EndIf
        a += 6
        i += 1
    EndWhile
    c = 0
    While c < 4
        StorageUtil.SetStringValue(None, names[c] + "Menu", menu[c])
        StorageUtil.SetIntValue(None, names[c] + "Shown", shown[c])
        StorageUtil.SetIntValue(None, names[c] + "Total", shown[c] + t[c * 4 + 3])
        c += 1
    EndWhile
    If pin != "" && !pinThere
        StorageUtil.UnSetStringValue(None, "MPN_TriggerPin")
    EndIf
    Return t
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
; ввода игрока не вернётся (выключен, умерла при старте, контент выключен -
; 0.41.0; не хватает мода - 0.41.1).
String Function UiClass(String st, String code) Global
    If st == "scope"
        Return "g"
    ElseIf st == "hidden"
        Return "y"
    ElseIf code == "off" || code == "failed" || IsContentCode(code) || code == "missing"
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
    Debug.Trace("[ServitudeNet] scene '" + name + "' failed here (" + here.GetName() + ") - blocked until re-enabled")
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
        Debug.Trace("[ServitudeNet] failed scenes re-enabled (" + n + ")")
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
    Debug.Trace("[ServitudeNet] scene '" + name + "' re-enabled here (" + here.GetName() + ")")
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
; КОГДА кулдаун начинается (актуализировано пользователем 2026-12-19, 0.31.0):
; - СЦЕНА - оба кулдауна, когда она КОНЧИЛАСЬ (пока идёт сцена, ничего и так
;   не начинается, а после сцены игрок хочет перерыв);
; - ПРАВИЛО - глобальный в момент приказа, собственный - когда правило ушло
;   с питомца (RulesOffWatch): правило может длиться дольше своего кулдауна,
;   и тогда отдохнуть от него игрок не успевал бы;
; - ТРЮК и ПОРУЧЕНИЕ - оба в момент приказа (они начинаются сразу).
; Фальстарт и сорванная сцена кулдаун не запускают: их состоявшимися не
; считает и награда за ивент (30 с реального времени - гейт награды
; менеджера событий Pet Project, MPN_EventRewardDue).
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

; Кулдауны начались СЕЙЧАС - оба (сцена: в момент честного конца; трюк и
; поручение: в момент приказа). Записывает только то, что включено:
; выключенные (0) кулдауны ключей не оставляют.
Function StartCooldowns(String kind, String name) Global
    StartOwnCooldown(kind, name)
    StartGlobalCooldown(kind, name)
EndFunction

; Собственный кулдаун ивента начался СЕЙЧАС. PETPLAY-AI (0.31.0): у правила -
; когда оно ушло с питомца (RulesOffWatch), а не в момент приказа.
Function StartOwnCooldown(String kind, String name) Global
    If name == "" || CdDays(kind, name) <= 0
        Return
    EndIf
    StorageUtil.SetFloatValue(None, "MPN_CDAt|" + kind + "|" + name, Utility.GetCurrentGameTime())
    Debug.Trace("[ServitudeNet] cooldown started: " + CdDays(kind, name) + " days for " + kind + "|" + name)
EndFunction

; Глобальный кулдаун начался СЕЙЧАС: сцена - когда кончилась, всё остальное
; (правило, трюк, поручение) - в момент приказа.
Function StartGlobalCooldown(String kind, String name) Global
    If CdGlobal() <= 0
        Return
    EndIf
    StorageUtil.SetFloatValue(None, "MPN_CDGlobalAt", Utility.GetCurrentGameTime())
    Debug.Trace("[ServitudeNet] global cooldown started: " + CdGlobal() + " h after " + kind + "|" + name)
EndFunction

; --- собственный кулдаун правила: с ухода с питомца (0.31.0) ---

; Имена правил, стоявших на питомце на прошлом тике ("видели")
String Function KeyRulesSeen() Global
    Return "MPN_RulesSeen"
EndFunction

; Правило ушло с питомца с прошлого тика - его собственный кулдаун
; начинается СЕЙЧАС, чем бы оно ни кончилось (истекло и закрылось, владелец
; снял или освободил его, кончились отношения). Зовёт тик моста после сборки
; списков. Правило считается стоящим, пока оно в списке пула - идёт, истекло
; и ждёт слова владельца или сорвано. Первый тик (списка "видели" ещё нет)
; только запоминает: что ушло до него, кулдаунов не получает.
Function RulesOffWatch() Global
    Int seen = StorageUtil.StringListCount(None, KeyRulesSeen())
    Int i = 0
    While i < seen
        String name = StorageUtil.StringListGet(None, KeyRulesSeen(), i)
        If name != "" && OnPetRow(name) == ""
            StartOwnCooldown("rule", name)
        EndIf
        i += 1
    EndWhile
    StorageUtil.StringListClear(None, KeyRulesSeen())
    Int on = RulesOn()
    i = 0
    While i < on
        StorageUtil.StringListAdd(None, KeyRulesSeen(), RowName(StorageUtil.StringListGet(None, "MPN_RulesNow", i)), False)
        i += 1
    EndWhile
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
        Debug.Trace("[ServitudeNet] scene on: " + key)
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
        Debug.Trace("[ServitudeNet] scene off: " + key + " (counted " + happened + ")")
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

; Начать список заново - зовёт мост в начале каждой сборки. 0.41.0: вместе со
; списком обнуляется счётчик девайсовых правил
Function RulesNowBegin() Global
    StorageUtil.StringListClear(None, "MPN_RulesNow")
    StorageUtil.SetIntValue(None, "MPN_DeviceRulesOn", 0)
EndFunction

; Добавить правило, стоящее на питомце. toPlayer - статус игроку (панель),
; toOwner - тому же статусу словами владельца (отказ действию).
; PETPLAY-AI (0.41.0): tags - теги правила, как в его строке каталога; строка
; списка та же (три поля - её читают панель и MCM), но правило с тегом device
; считается в "MPN_DeviceRulesOn" (лимит девайсовых правил; ключа нет = 0).
; Считает источник, а не ядро: у списка тегов нет, а каталоги спросили бы
; игру по каждому правилу на каждой сборке
Function RulesNowAdd(String name, String toPlayer, String toOwner, String tags = "") Global
    If name == ""
        Return
    EndIf
    StorageUtil.StringListAdd(None, "MPN_RulesNow", name + "|" + toPlayer + "|" + toOwner)
    If HasTag(tags, "device")
        StorageUtil.SetIntValue(None, "MPN_DeviceRulesOn", DeviceRulesOn() + 1)
    EndIf
EndFunction

; Сколько правил стоит на питомце - счётчик лимита
Int Function RulesOn() Global
    Return StorageUtil.StringListCount(None, "MPN_RulesNow")
EndFunction

; PETPLAY-AI (0.41.0): сколько из правил на питомце - девайсовые (тег device);
; счётчик лимита девайсовых правил (MaxDeviceRules)
Int Function DeviceRulesOn() Global
    Return StorageUtil.GetIntValue(None, "MPN_DeviceRulesOn", 0)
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

; PETPLAY-AI (0.39.2): пауза между словами владельцу о нарушаемом праве -
; настройка ядра: целые минуты РЕАЛЬНОГО времени, 1-5, ключ "MPN_ViolRepeat",
; поле на Core панели (MPN_UI.ApplySetting; 23-е поле записи Core); ключа
; нет = 3 - как было жёстко задано до 0.39.2 (180 секунд). Слово пользователя
; 24.12.2026: та же пауза стоит от первого замечания до требования наказать и
; между дальнейшими сообщениями по одному правилу; реальное время остаётся.
; Читает с обрезкой по пределам: значение в хранилище пишем только через
; SetViolationMinutes, но читает его и запись Core панели
Int Function ViolationMinutes() Global
    Int m = StorageUtil.GetIntValue(None, "MPN_ViolRepeat", 3)
    If m < 1
        m = 1
    ElseIf m > 5
        m = 5
    EndIf
    Return m
EndFunction

Function SetViolationMinutes(Int m) Global
    If m < 1
        m = 1
    ElseIf m > 5
        m = 5
    EndIf
    StorageUtil.SetIntValue(None, "MPN_ViolRepeat", m)
EndFunction

; Лимит одновременных правил - настройка ядра: 0-10, ключ "MPN_MaxRules",
; вкладка Core панели (MPN_UI.ApplySetting). Со значениями Mothra's Petplay
; не связан (0.24.2): в AI-режиме мост ставит его слайдер "Deals at the same
; time" на 10 и возвращает прежнее значение при выключении режима
; (MPN_Bridge.ActivateAIMode / RestoreChances).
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

; PETPLAY-AI (0.41.0): лимит ДЕВАЙСОВЫХ правил - настройка ядра: 0-10, ключ
; "MPN_MaxDeviceRules", поле "Maximum device rules" на Blocks (MPN_UI.
; ApplySetting). Нет ключа = 10, как общий лимит: пока игрок его не снизит,
; ничего не меняется. Считаются правила на питомце с тегом device
; (DeviceRulesOn), блокнут тоже только они - код "devlimit" (CoreBlock);
; правило без тега свободно и при достигнутом лимите (слово пользователя
; 25.12.2026). Слайдером Mothra's Petplay «Deals at the same time» не связан
Int Function MaxDeviceRules() Global
    Return StorageUtil.GetIntValue(None, "MPN_MaxDeviceRules", 10)
EndFunction

Function SetMaxDeviceRules(Int n) Global
    If n < 0
        n = 0
    ElseIf n > 10
        n = 10
    EndIf
    StorageUtil.SetIntValue(None, "MPN_MaxDeviceRules", n)
EndFunction

; Лимит девайсовых правил словами - для карточек правил, пока он держит
String Function DeviceLimitText() Global
    Int mx = MaxDeviceRules()
    If mx == 0
        Return "no device rules are allowed (the limit is 0)"
    EndIf
    Return "the limit of device rules is reached (" + DeviceRulesOn() + " of " + mx + ")"
EndFunction

; PETPLAY-AI (0.41.0): КОНТЕНТ, выключенный игроком - под-вкладка Content на
; Core ("Allow creature content" / "Allow adultery content"). Блок ЯДРА по
; тегу строки: ивент любого источника и вида с тегом creature либо adultery
; блокнут, пока его тумблер не включён (CoreBlock - сразу после "выключен
; игроком"). Ключи "MPN_Content|creature" / "MPN_Content|adultery": 1 =
; разрешено, ключа нет = выключено - по слову пользователя 25.12.2026 оба
; off по умолчанию. Возвращает код причины - имя тега (его рисует карточка
; строки "creature content is off", серым, как "switched off by you"; отказ
; владельцу - тот же, что у выключенного события). Слово тега ищем в поле
; одним вызовом игры (Find без регистра), а не HasTag: та разбирает строку по
; словам, а проверка идёт по каждой строке на каждой сборке списков. Теги
; пишут свои источники, другого "creature" / "adultery" среди них нет.
; Собственный чекбокс Mothra's Petplay «Allow adultery» мод не пишет (слово
; пользователя): его читает сам плагин в своих условиях запуска сцен
String Function ContentBlock(String tags) Global
    If StringUtil.Find(tags, "creature") >= 0 && StorageUtil.GetIntValue(None, "MPN_Content|creature", 0) != 1
        Return "creature"
    ElseIf StringUtil.Find(tags, "adultery") >= 0 && StorageUtil.GetIntValue(None, "MPN_Content|adultery", 0) != 1
        Return "adultery"
    EndIf
    Return ""
EndFunction

; Код причины - контент, выключенный на под-вкладке Content
Bool Function IsContentCode(String code) Global
    Return code == "creature" || code == "adultery"
EndFunction

; PETPLAY-AI (0.41.1): СОБЫТИЕ, КОТОРОМУ НЕ ХВАТАЕТ МОДА, стоит в списках серым
; - "Requires <мод>" - а не прячется. Слово пользователя 25.12.2026: «вот у нас
; есть некоторые ивенты которые скрываются если не установлены доп требования.
; Например breeding, lactacid и т.д. Можно ли вместо скрытия их тоже делать
; серыми с комментарием вроде "Requires *pluginname*"? Если получится без
; проблем, то сделай так».
; Контракт: источник, строя свой каталог, объявляет требование КАЖДОГО своего
; события, которому может не хватать мода, - Requires("kind", "имя", "имя
; мода"), а когда мод есть - стирает пустым именем. Ядро читает ключ в
; CoreBlock сразу после собственного тумблера события и ДО тумблеров контента
; (недостающего мода переключателем не заменить): код missing, карточка серая
; (x), строка "requires <мод>" (страница пишет "Requires …"), владельцу - отказ
; закрытого события (Refusal): о модах он не слышит. Скрытое НЕ из-за мода
; (сделка, убранная автором; устройство без списка в этой сборке DD)
; источник в каталог не ставит - так и остаётся скрытым.
; Ключ - StorageUtil на None: "MPN_Req|<kind>|<name>" = имя мода
Function Requires(String kind, String name, String plugin) Global
    String key = "MPN_Req|" + kind + "|" + name
    If plugin == ""
        StorageUtil.UnsetStringValue(None, key)
    Else
        StorageUtil.SetStringValue(None, key, plugin)
    EndIf
EndFunction

; Мод, которого не хватает событию ("" = всего хватает). Один вызов игры на
; строку каждой сборки списков - как чтение любого другого поля состояния
String Function Required(String kind, String name) Global
    Return StorageUtil.GetStringValue(None, "MPN_Req|" + kind + "|" + name, "")
EndFunction

; PETPLAY-AI (0.41.1): УСЛОВИЯ события словами источника - строка "Conditions"
; карточки (слово пользователя 25.12.2026: «помимо места (уже выводится) также
; выводить точный временной промежуток (если его есть)»; строка называлась
; "Where it starts"). Источник, строя свой каталог, объявляет условие своего
; события - место и часы одной строкой, с маленькой буквы (она же стоит в отказе
; владельцу: "it begins in an inn, from 14:30 to 22:30"); сцена без объявления,
; правила и поручения показывают место по тегу (WhereText). Читает MPN_UI при
; сборке записи карточки - только у сцен: условия объявляют лишь они. В CoreBlock
; причина места и часа остаётся одной проверкой источника - код решает он
; ("place" либо "hour", 0.41.1)
Function Conditions(String kind, String name, String text) Global
    String key = "MPN_Cond|" + kind + "|" + name
    If text == ""
        StorageUtil.UnsetStringValue(None, key)
    Else
        StorageUtil.SetStringValue(None, key, text)
    EndIf
EndFunction

; Условия события словами источника ("" = не объявлены)
String Function ConditionsOf(String kind, String name) Global
    Return StorageUtil.GetStringValue(None, "MPN_Cond|" + kind + "|" + name, "")
EndFunction
