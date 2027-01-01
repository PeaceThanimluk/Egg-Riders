-- Static central pet species statistics and global balancing tables. No gameplay logic.
-- Single source of truth for species stats; Stage modules reference species by name only.
return table.freeze({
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
            Rarity = "Common",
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

        -- Stage 2 (Desert) species
        SandJackal = table.freeze({
            Rarity = "Rare",
            Speed = 41,
            Damage = 34,
            HP = 155,
            IncomePerSecond = 7,
        }),

        DuneScorpion = table.freeze({
            Rarity = "Epic",
            Speed = 42,
            Damage = 40,
            HP = 185,
            IncomePerSecond = 10,
        }),

        OasisCobra = table.freeze({
            Rarity = "Epic",
            Speed = 43,
            Damage = 42,
            HP = 175,
            IncomePerSecond = 11,
        }),

        SunScarab = table.freeze({
            Rarity = "Legendary",
            Speed = 45,
            Damage = 48,
            HP = 225,
            IncomePerSecond = 17,
        }),

        SolarFalcon = table.freeze({
            Rarity = "Legendary",
            Speed = 47,
            Damage = 50,
            HP = 210,
            IncomePerSecond = 18,
        }),
    }),

    -- One independent roll per hatch, rarest first. Unused tickets are None.
    VariantOrder = table.freeze({ "Rainbow", "Diamond", "Gold", "Silver" }),
    Variants = table.freeze({
        Rainbow = table.freeze({ Tickets = 5000, HP = 3.20, Damage = 3, Income = 10 }),
        Diamond = table.freeze({ Tickets = 20000, HP = 2.20, Damage = 2, Income = 5 }),
        Gold = table.freeze({ Tickets = 100000, HP = 1.60, Damage = 1.50, Income = 2.5 }),
        Silver = table.freeze({ Tickets = 300000, HP = 1.25, Damage = 1.20, Income = 1.5 }),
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

    MutationTicket = table.freeze({ Rainbow = 1, Diamond = 6000, Gold = 26000, Silver = 126000 }),
    Samples = table.freeze({
        table.freeze({ Mutation = "Rainbow", Species = "GoldenLion" }),
        table.freeze({ Mutation = "Diamond", Species = "FrostWolf" }),
        table.freeze({ Mutation = "Gold", Species = "Fox" }),
        table.freeze({ Mutation = "Silver", Species = "Puppy" }),
    }),
})
