-- Static lucky charm configuration and drop data. No gameplay logic.
-- Uses descriptive named fields (dictionary-based) with separate order arrays
-- where deterministic indexing or drop evaluation order is required.
return table.freeze({
    -- Preserves tier indexing 1..5 on player.Charms (tier 0 = unequipped).
    TierOrder = table.freeze({
        "Common",
        "Uncommon",
        "Rare",
        "Epic",
        "Legendary",
    }),

    -- Charm tier stats keyed by rarity name.
    Tiers = table.freeze({
        Common = table.freeze({
            Tier = 1,
            Luck = 5,
        }),

        Uncommon = table.freeze({
            Tier = 2,
            Luck = 10,
        }),

        Rare = table.freeze({
            Tier = 3,
            Luck = 20,
        }),

        Epic = table.freeze({
            Tier = 4,
            Luck = 35,
        }),

        Legendary = table.freeze({
            Tier = 5,
            Luck = 60,
        }),
    }),

    -- Upper bound passed to the world's dice roller for drop chance and pool tickets.
    RollMax = 100,

    -- Drop tables indexed by stage number.
    -- Chance is percent per eligible player per boss kill (1..RollMax).
    -- PoolOrder preserves exact ticket evaluation order; Pool weights sum to RollMax.
    Drops = table.freeze({
        [1] = table.freeze({
            Chance = 65,
            PoolOrder = table.freeze({
                "Common",
                "Uncommon",
                "Rare",
            }),
            Pool = table.freeze({
                Common = 70,
                Uncommon = 25,
                Rare = 5,
            }),
        }),

        [2] = table.freeze({
            Chance = 85,
            PoolOrder = table.freeze({
                "Uncommon",
                "Rare",
                "Epic",
                "Legendary",
            }),
            Pool = table.freeze({
                Uncommon = 45,
                Rare = 35,
                Epic = 16,
                Legendary = 4,
            }),
        }),
    }),
})
