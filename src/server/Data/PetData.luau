-- Static pet configuration and balancing data. No gameplay logic.
-- Uses descriptive named fields (dictionary-based) with separate order arrays
-- where deterministic evaluation or catalog ordering is required.
return table.freeze({
    -- Preserves PetIndex catalog order (index 1 = Starter/Stage 0, 2-4 = legacy Stage 2, 5-14 = Forest, then Desert).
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
        "SandJackal", "DuneScorpion", "OasisCobra", "SunScarab", "SolarFalcon",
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
        SandJackal = table.freeze({Rarity="Rare", Speed=41, Damage=34, HP=155, IncomePerSecond=7}),
        DuneScorpion = table.freeze({Rarity="Epic", Speed=42, Damage=40, HP=185, IncomePerSecond=10}),
        OasisCobra = table.freeze({Rarity="Epic", Speed=43, Damage=42, HP=175, IncomePerSecond=11}),
        SunScarab = table.freeze({Rarity="Legendary", Speed=45, Damage=48, HP=225, IncomePerSecond=17}),
        SolarFalcon = table.freeze({Rarity="Legendary", Speed=47, Damage=50, HP=210, IncomePerSecond=18}),
    }),

    -- Roll a type at spawn. Numeric pool [2] is exclusively for saved untyped eggs.
    DesertOrder = table.freeze({"DuneEgg","OasisEgg","SolarEgg"}),
    DesertWeights = table.freeze({DuneEgg=60, OasisEgg=35, SolarEgg=5}),
    ForestOrder = table.freeze({"MeadowEgg", "FrostwoodEgg", "DragonEgg", "PhoenixEgg"}),
    ForestWeights = table.freeze({MeadowEgg=52, FrostwoodEgg=43, DragonEgg=3, PhoenixEgg=2}),
    PoolOrder = table.freeze({
        DuneEgg = table.freeze({"SunFox","SandJackal","DuneScorpion"}),
        OasisEgg = table.freeze({"DawnStag","OasisCobra","SunScarab"}),
        SolarEgg = table.freeze({"SolarFalcon"}),
        MeadowEgg = table.freeze({"Puppy","Bunny","Bear","GoldenLion"}),
        FrostwoodEgg = table.freeze({"Cat","Fox","Wolf","FrostWolf"}),
        DragonEgg = table.freeze({"BabyDragon"}),
        PhoenixEgg = table.freeze({"Phoenix"}),
        [2] = table.freeze({"SunFox","DawnStag","FrostFang"}),
    }),
    Pools = table.freeze({
        DuneEgg = table.freeze({SunFox=70, SandJackal=25, DuneScorpion=5}),
        OasisEgg = table.freeze({DawnStag=70, OasisCobra=25, SunScarab=5}),
        SolarEgg = table.freeze({SolarFalcon=100}),
        MeadowEgg = table.freeze({Puppy=55, Bunny=28, Bear=13, GoldenLion=4}),
        FrostwoodEgg = table.freeze({Cat=55, Fox=28, Wolf=13, FrostWolf=4}),
        DragonEgg = table.freeze({BabyDragon=100}),
        PhoenixEgg = table.freeze({Phoenix=100}),
        [2] = table.freeze({SunFox=70, DawnStag=25, FrostFang=5}),
    }),

    -- One independent roll per hatch, rarest first. Unused tickets are None.
    VariantOrder = table.freeze({"Rainbow","Diamond","Gold","Silver"}),
    Variants = table.freeze({
        Rainbow = table.freeze({Tickets=5000, HP=3.20, Damage=3, Income=10}),
        Diamond = table.freeze({Tickets=20000, HP=2.20, Damage=2, Income=5}),
        Gold = table.freeze({Tickets=100000, HP=1.60, Damage=1.50, Income=2.5}),
        Silver = table.freeze({Tickets=300000, HP=1.25, Damage=1.20, Income=1.5}),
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

    MutationTicket = table.freeze({Rainbow=1, Diamond=6000, Gold=26000, Silver=126000}),
    Samples = table.freeze({
        table.freeze({Mutation="Rainbow", Species="GoldenLion"}),
        table.freeze({Mutation="Diamond", Species="FrostWolf"}),
        table.freeze({Mutation="Gold", Species="Fox"}),
        table.freeze({Mutation="Silver", Species="Puppy"}),
    }),
})
