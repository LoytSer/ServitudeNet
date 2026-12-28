Scriptname pp_eventShopAssistantQuest extends Quest
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project - квест сцены "Shop assistant" (pp_eventShopAssistantQuest,
поставляется только как .pex). Нужен лишь как тип свойства esaq события
pp_eventShopAssistant. Зовутся нативные члены Quest: start, isStarting,
isRunning, getStage. PETPLAY-AI (0.42.3): объявлена startShopkeeperGreet -
то же, что зовёт реплика вступления сцены (ступень 20 и старт сцены; по
дизассембляции .pex 5.16.2 параметров нет). По pex события известны и другие
его члены (eventRunning, executeEvent, cleanup) - здесь не объявлены: наш
код их не зовёт.}

Function startShopkeeperGreet()
EndFunction
