-- Phase 1 test tuning. No dependency on live services.
-- Boss stats, movement, combat, chase, reward thresholds, and respawn live in BossData.luau.
return table.freeze({
    MaxPlayers = 7,
    PvPRange = 11, PickupRange = 13, NestRange = 14,
    AttackDelay = 0.65, TrainDelay = 0.85, StrikeInterval = 0.45, AutoStrikeInterval = 0.75, DummyRange = 15, TrainOffset = Vector3.new(13,-.81,9), FeedDelay = 0.5,
    ForestRefillSeconds = 12, HatchSeconds = 15, DropDelay = 0.65,
    IdleEggSeconds = 90, CarrySeconds = 120, RecoverySeconds = 8,
    BonusEvery = 5, MaxBonuses = 30, PenCapacity = 4,
    Sale = table.freeze({ IncomeSeconds = 60, PerLevel = 10, PerBonus = 5 }),
    -- Coins to leave house level 1, 2, 3. Aimed at roughly 4, 7 and 15 minutes into a session: the first
    -- forest round, a pen full of forest pets, then a long-term goal. Coins are not saved between sessions.
    HousePrices = {500, 5000, 25000},
   
    -- Coins to leave dummy level 1, 2, 3, 4. The first three cost half of the house upgrade of the same
    -- level (500, 5000, 25000), so the two take turns; the last one has no house level beside it.
    DummyPrices = {250, 2500, 12500, 30000},
    DummyGains = {5, 8, 12, 18, 26},
    DevUsers = { [394135916]=true, [2417311913]=true, [888485988]=true },
    ActionBurst = 12, ActionsPerSecond = 6, QueryDelay = 0.5,
})
