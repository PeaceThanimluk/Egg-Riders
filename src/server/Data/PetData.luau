-- Static pet configuration and balancing data. No gameplay logic.
-- Uses descriptive named fields (dictionary-based) with separate order arrays
-- where deterministic evaluation or catalog ordering is required.
return table.freeze({
    -- Preserves PetIndex catalog order (index 1 = Starter/Stage 0, 2-4 = Stage 2, 5-14 = Stage 1).
    SpeciesOrder = table.freeze({
        "Fennec",
        "SunFox",
        "DawnStag",
        "FrostFang",
        "Puppy",
        "Cat",
        "Bunny",
        "Fox",
        "Wolf",
        "Bear",
        "GoldenLion",
        "FrostWolf",
        "BabyDragon",
        "Phoenix",
    }),

    Species = table.freeze({
        Fennec = table.freeze({
            Rarity = "Starter",
            Speed = 30,
            Damage = 20,
            HP = 100,
            IncomePerSecond = 1,
        }),

        -- Stage 2 retains its original records and odds.
        SunFox = table.freeze({
            Rarity = "Rare",
            Speed = 35,
            Damage = 26,
            HP = 125,
            IncomePerSecond = 3,
        }),

        DawnStag = table.freeze({
            Rarity = "Epic",
            Speed = 38,
            Damage = 30,
            HP = 145,
            IncomePerSecond = 5,
        }),

        FrostFang = table.freeze({
            Rarity = "Legendary",
            Speed = 41,
            Damage = 40,
            HP = 175,
            IncomePerSecond = 12,
        }),

        Puppy = table.freeze({
            Rarity = "Common",
            Speed = 32,
            Damage = 22,
            HP = 110,
            IncomePerSecond = 2,
        }),

        Cat = table.freeze({
            Rarity = "Common",
            Speed = 32,
            Damage = 22,
            HP = 110,
            IncomePerSecond = 2,
        }),

        Bunny = table.freeze({
            Rarity = "Uncommon",
            Speed = 33,
            Damage = 24,
            HP = 115,
            IncomePerSecond = 3,
        }),

        Fox = table.freeze({
            Rarity = "Uncommon",
            Speed = 33,
            Damage = 24,
            HP = 115,
            IncomePerSecond = 3,
        }),

        Wolf = table.freeze({
            Rarity = "Rare",
            Speed = 35,
            Damage = 26,
            HP = 125,
            IncomePerSecond = 4,
        }),

        Bear = table.freeze({
            Rarity = "Rare",
            Speed = 35,
            Damage = 26,
            HP = 125,
            IncomePerSecond = 4,
        }),

        GoldenLion = table.freeze({
            Rarity = "Epic",
            Speed = 38,
            Damage = 30,
            HP = 145,
            IncomePerSecond = 5,
        }),

        FrostWolf = table.freeze({
            Rarity = "Epic",
            Speed = 38,
            Damage = 30,
            HP = 145,
            IncomePerSecond = 5,
        }),

        BabyDragon = table.freeze({
            Rarity = "Legendary",
            Speed = 41,
            Damage = 40,
            HP = 175,
            IncomePerSecond = 12,
        }),

        Phoenix = table.freeze({
            Rarity = "Legendary",
            Speed = 41,
            Damage = 40,
            HP = 175,
            IncomePerSecond = 12,
        }),
    }),

    -- Preserves exact ticket-to-species evaluation order per stage pool.
    PoolOrder = table.freeze({
        [1] = table.freeze({
            "Puppy",
            "Cat",
            "Bunny",
            "Fox",
            "Wolf",
            "Bear",
            "GoldenLion",
            "FrostWolf",
            "BabyDragon",
            "Phoenix",
        }),
        [2] = table.freeze({
            "SunFox",
            "DawnStag",
            "FrostFang",
        }),
    }),

    -- Integer weights for free boss eggs. Mutation rolls stay independent.
    Pools = table.freeze({
        [1] = table.freeze({
            Puppy = 55,
            Cat = 55,
            Bunny = 28,
            Fox = 28,
            Wolf = 12,
            Bear = 12,
            GoldenLion = 4,
            FrostWolf = 4,
            BabyDragon = 1,
            Phoenix = 1,
        }),
        [2] = table.freeze({
            SunFox = 70,
            DawnStag = 25,
            FrostFang = 5,
        }),
    }),

    IncomeMultiplier = table.freeze({
        Silver = 2,
        Gold = 4,
        Diamond = 8,
        Rainbow = 16,
    }),

    -- Exact mutation evaluation order (never rely on dictionary iteration order).
    VariantOrder = table.freeze({
        "Rainbow",
        "Diamond",
        "Gold",
        "Silver",
    }),

    -- Inverse mutation rates (1 in N).
    Variants = table.freeze({
        Rainbow = 1000000,
        Diamond = 10000,
        Gold = 250,
        Silver = 25,
    }),

    -- Collection index rewards by rarity.
    Rewards = table.freeze({
        Starter = table.freeze({ Coins = 25, Food = 1 }),
        Common = table.freeze({ Coins = 50, Food = 1 }),
        Uncommon = table.freeze({ Coins = 80, Food = 2 }),
        Rare = table.freeze({ Coins = 150, Food = 3 }),
        Epic = table.freeze({ Coins = 300, Food = 5 }),
        Legendary = table.freeze({ Coins = 600, Food = 10 }),
    }),

    -- Fixed tickets used by Pets.grant to force a specific mutation.
    MutationTicket = table.freeze({
        Rainbow = 1,
        Diamond = 2,
        Gold = 102,
        Silver = 4102,
    }),

    -- Fixed sample grants used by Pets.grantSamples (order preserved).
    SampleTickets = table.freeze({
        table.freeze({ Mutation = "Rainbow", Ticket = 191 }),
        table.freeze({ Mutation = "Diamond", Ticket = 195 }),
        table.freeze({ Mutation = "Gold", Ticket = 139 }),
        table.freeze({ Mutation = "Silver", Ticket = 1 }),
    }),
})
