-- Static boss configuration and balancing data. No gameplay logic.
-- Server-only: lives under ServerScriptService so clients cannot read it.
-- Boss visuals (species model, colours, name tag) are client-side in
-- ReplicatedStorage/Modules/World/Renderers/Bosses/BossVisuals (BOSS_LOOK) and are not duplicated here.
--
-- Boss entry fields:
--   Id          : unique boss identifier (matches Features/Boss/Skills/<Id>/)
--   DisplayName : user-facing boss name
--   Stage       : playable stage index (matches RunwayValley.Stages.Stage_01, ...)
--   HP          : boss max health
--   Hit / Damage: basic attack damage dealt to the mounted pet when a strike lands
--   StrikeDelay / AttackRate : seconds between attacks
--   XP          : XP budget shared by each participant's pets, split by damage dealt
--   Food        : food granted to each participant who passes Rewards.FoodPercent
--   SkillChance : percent (0..100) chance to pick a Special Skill instead of Basic Attack
--   Skills      : contiguous array of { Id: string, Cooldown: number, ... }; TotalSkill is derived from #Skills

local ForestGolem = table.freeze({
    Id = "ForestGolem",
    DisplayName = "Forest Golem",
    Stage = 1,
    HP = 300,
    Hit = 10,
    Damage = 10,
    StrikeDelay = 1.7,
    AttackRate = 1.7,
    XP = 40,
    Food = 1,
    SkillChance = 40,
    Skills = table.freeze({
        table.freeze({
            Id = "HeavyStrike",
            Cooldown = 6,
        }),
        table.freeze({
            Id = "GroundSmash",
            Cooldown = 10,
        }),
    }),
})

local DesertAnubis = table.freeze({
    Id = "DesertAnubis",
    DisplayName = "Anubis Guardian",
    Stage = 2,
    HP = 1800,
    Hit = 26,
    Damage = 26,
    StrikeDelay = 1.8,
    AttackRate = 1.8,
    XP = 180,
    Food = 4,
    SkillChance = 50,
    Skills = table.freeze({
        table.freeze({
            Id = "StaffSlam",
            Cooldown = 6,
            Windup = 0.85,
            Reach = 17,
            Damage = 46,
        }),
        table.freeze({
            Id = "SandCleave",
            Cooldown = 10,
            Windup = 1.05,
            Reach = 18,
            Damage = 32,
        }),
    }),
})

return table.freeze({
    -- Boss configurations keyed by boss Id.
    Bosses = table.freeze({
        ForestGolem = ForestGolem,
        DesertAnubis = DesertAnubis,
    }),

    -- Stage-indexed view of the exact same frozen boss entries (single source of truth).
    Stages = table.freeze({
        [1] = ForestGolem,
        [2] = DesertAnubis,
    }),

    -- Idle wandering inside the boss ring (studs, studs per second).
    Movement = table.freeze({
        Roam = 18,        -- max wander radius from the arena centre
        Pace = 5,         -- walking speed while wandering
        CageKeepOut = 10, -- clearance kept around the egg cage
    }),

    -- Targeting and strikes (studs, seconds).
    Combat = table.freeze({
        Aggro = 10,       -- picks a fresh target (no damage dealt yet) within this distance
        Range = 16,       -- player attack reach to the boss; also re-target reach for players who already hit it
        Windup = 0.55,    -- delay between strike start and the blow landing
        StrikeReach = 17, -- target must still be within this distance when the blow lands
    }),

    -- Stage 01 Forest pursuit (studs, studs per second, seconds).
    ForestChase = table.freeze({
        Enter = 48,    -- starts chasing a rider within this distance of the arena centre
        Leave = 56,    -- keeps chasing the current target until it is beyond this distance
        Limit = 30,    -- never chases further than this from the arena centre
        Speed = 10.5,  -- chase speed
        Stop = 8,      -- stops this far short of the target
        Replan = 0.3,  -- seconds between pursuit re-plans
    }),

    -- Stage 02 Desert pursuit: stays cleanly inside the 36-stud DesertBossEnclosure.
    DesertChase = table.freeze({
        Enter = 34,
        Leave = 36,
        Limit = 30,
        Speed = 12,
        Stop = 8,
        Replan = 0.2,
    }),

    -- Reward thresholds, as percent of boss MaxHP dealt by one player.
    Rewards = table.freeze({
        FoodPercent = 10,   -- grants Stages[i].Food
        UnlockPercent = 10, -- clears the stage and rolls a charm drop
    }),

    -- Seconds after the stage egg is finished before the boss respawns.
    RespawnSeconds = 12,
})
