Scriptname pp_eventShopAssistant extends pp_baseEvent
{РЕКОНСТРУКЦИЯ (заголовок только для компиляции, в игру НЕ ставить).
Оригинал Pet Project поставляется лишь как .pex (5.16.2; прочитан
дизассемблятором, shouldTrigger прогнан в симуляторе гейта на всех входах).
Объявлено то, что зовёт pp_eventManager (MPN_ShopAssistantStartsHere и
MPN_StartShopAssistantQuest): esaq - квест сцены, pp_storeLocation - тип
локации лавки. В оригинале есть ещё LocTypeStore (Keyword, auto) и
shouldTrigger(Location oldLocation, Location newLocation) - не проверка, а
запуск квеста с ожиданием; наш код её НЕ ЗОВЁТ.}

pp_eventShopAssistantQuest property esaq auto
LocationRefType property pp_storeLocation auto
