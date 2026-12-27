-- Phase 1 test tuning. No dependency on live services.
local Bosses = require(game:GetService("ReplicatedStorage").Shared.BossCatalog)
return table.freeze({
    MaxPlayers = 7, FoodPercent = 10, UnlockPercent = 10,
    -- One entry per playable stage. Clearing a stage opens the gate behind its boss.
    Stages = Bosses.Stages, Levels = Bosses.Levels, -- tuned in Shared.BossCatalog
    -- Guard: lasts Hold seconds, takes Cut off every hit and stops stuns. Raised at most Perfect
    -- seconds before the hit lands, it takes all of it and the pet can strike back at once.
    Block = table.freeze({ Hold = 1.1, Cooldown = 1.2, Perfect = .35, Cut = .75 }),
    -- Boss body: walks inside its own ring, keeps clear of the cage, strikes riders who come close.
    BossRoam = 18, BossPace = 6.5, CageKeepOut = 10, BossAggro = 10, BossWindup = 0.55, BossStrikeReach = 17,
    ForestChase = table.freeze({ Enter = 48, Leave = 56, Limit = 30, Speed = 14, Stop = 8, Replan = 0.3 }),
    Golem = table.freeze({
        FirstDelay = 1.1, Rest = 1.7, Recovery = 0.7, Height = 14,
        Slam = table.freeze({ Windup = 2.2, Flight = 0, Radius = 18, Damage = 40, Stun = 1.25 }),
        Boulder = table.freeze({ Windup = 1.25, Flight = 0.7, Radius = 8, Damage = 32 }),
    }),
    BossRange = 16, PvPRange = 11, PickupRange = 9, NestRange = 14,
    AttackDelay = 0.65, TrainDelay = 0.85, StrikeInterval = 0.45, AutoStrikeInterval = 0.75, DummyRange = 15, TrainOffset = Vector3.new(13,-.81,9), FeedDelay = 0.5,
    HatchSeconds = 15, DropDelay = 0.65,
    RespawnSeconds = 90, -- world boss, counted from the moment it dies: time for two or three arena fights
    NestEggSeconds = 45, -- an emptied nest around the first boss gets a new plain egg
    IdleEggSeconds = 80, CarrySeconds = 120, RecoverySeconds = 8,
    BonusEvery = 5, MaxBonuses = 30, PenCapacity = 4,
    Sale = table.freeze({ IncomeSeconds = 60, PerLevel = 10, PerBonus = 5 }),
    HousePrices = {400, 800, 1600},
    DummyPrices = {200, 400, 800, 1600},
    DummyGains = {5, 8, 12, 18, 26},
    DevUsers = { [394135916]=true, [2417311913]=true, [888485988]=true },
    ActionBurst = 12, ActionsPerSecond = 6, QueryDelay = 0.5,
})
