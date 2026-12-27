-- Static house upgrade configuration. No gameplay logic.
-- Server-only: lives under ServerScriptService so clients cannot read it.
-- The upgrade signs already show these prices. Buying still uses Phase1Config.HousePrices
-- (EconomyService) until the upgrade system is connected to this table.
--
-- Level entry fields:
--   DisplayName  : house name, matches NAMES in UI/World/HouseVisuals
--   EggSlots     : eggs the nest can incubate at the same time
--   UpgradePrice : coins to go from this level to the next one, nil on the last level
return table.freeze({
    StartLevel = 1,
    MaxLevel = 4,

    Levels = table.freeze({
        [1] = table.freeze({
            DisplayName = "Straw Hut",
            EggSlots = 1,
            UpgradePrice = 1000,
        }),

        [2] = table.freeze({
            DisplayName = "Stone Cottage",
            EggSlots = 2,
            UpgradePrice = 4500,
        }),

        [3] = table.freeze({
            DisplayName = "Royal Manor",
            EggSlots = 3,
            UpgradePrice = 15000,
        }),

        [4] = table.freeze({
            DisplayName = "Crystal Castle",
            EggSlots = 4,
            UpgradePrice = nil,
        }),
    }),
})
