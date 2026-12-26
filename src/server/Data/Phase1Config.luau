-- Phase 1 test tuning. No dependency on live services.
return table.freeze({
    MaxPlayers = 7, FoodPercent = 10, UnlockPercent = 10,
    -- One entry per playable stage. Clearing a stage opens the gate behind its boss.
    Stages = table.freeze({
        table.freeze({ HP = 300, Hit = 10, StrikeDelay = 1.7, XP = 40, Food = 1 }),
        table.freeze({ HP = 1200, Hit = 22, StrikeDelay = 1.5, XP = 120, Food = 3 }),
    }),
    -- Boss body: walks inside its own ring, keeps clear of the cage, strikes riders who come close.
    BossRoam = 18, BossPace = 5, CageKeepOut = 10, BossAggro = 10, BossWindup = 0.55, BossStrikeReach = 17,
    ForestChase = table.freeze({ Enter = 48, Leave = 56, Limit = 30, Speed = 10.5, Stop = 8, Replan = 0.3 }),
    Golem = table.freeze({
        FirstDelay = 1.5, Rest = 2.5, Recovery = 0.9, Height = 14,
        Slam = table.freeze({ Windup = 3, Flight = 0, Radius = 18, Damage = 20, Stun = 1.25 }),
        Boulder = table.freeze({ Windup = 1.6, Flight = 0.85, Radius = 8, Damage = 16 }),
    }),
    BossRange = 16, PvPRange = 11, PickupRange = 9, NestRange = 14,
    AttackDelay = 0.65, TrainDelay = 0.85, StrikeInterval = 0.45, AutoStrikeInterval = 0.75, DummyRange = 15, TrainOffset = Vector3.new(13,-.81,9), FeedDelay = 0.5,
    HatchSeconds = 15, RespawnSeconds = 12, DropDelay = 0.65,
    IdleEggSeconds = 90, CarrySeconds = 120, RecoverySeconds = 8,
    BonusEvery = 5, MaxBonuses = 30, PenCapacity = 4,
    Sale = table.freeze({ IncomeSeconds = 60, PerLevel = 10, PerBonus = 5 }),
    HousePrices = {400, 800, 1600},
    DummyPrices = {200, 400, 800, 1600},
    DummyGains = {5, 8, 12, 18, 26},
    DevUsers = { [394135916]=true, [2417311913]=true, [888485988]=true },
    ActionBurst = 12, ActionsPerSecond = 6, QueryDelay = 0.5,
})
