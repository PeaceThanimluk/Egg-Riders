-- Static Stage 1 (Forest) pet and egg configuration. No gameplay logic.
-- References species by name only; central statistics live in PetData/SpeciesData.luau.
-- Server rolls a Forest egg type at spawn (total 100 tickets). Each species pool totals 100 tickets.
return table.freeze({
    Stage = 1,
    Id = "Forest",
    Name = "Forest",
    EggMode = "Typed",
    DefaultEggType = "MeadowEgg",
    EggWeightTotal = 100,
    SpeciesWeightTotal = 100,
    SpeciesOrder = table.freeze({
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
    EggOrder = table.freeze({
        "MeadowEgg",
        "FrostwoodEgg",
        "DragonEgg",
        "PhoenixEgg",
    }),
    Eggs = table.freeze({
        MeadowEgg = table.freeze({
            Weight = 52,
            SpeciesOrder = table.freeze({ "Puppy", "Bunny", "Bear", "GoldenLion" }),
            SpeciesWeights = table.freeze({ Puppy = 55, Bunny = 28, Bear = 13, GoldenLion = 4 }),
        }),
        FrostwoodEgg = table.freeze({
            Weight = 43,
            SpeciesOrder = table.freeze({ "Cat", "Fox", "Wolf", "FrostWolf" }),
            SpeciesWeights = table.freeze({ Cat = 55, Fox = 28, Wolf = 13, FrostWolf = 4 }),
        }),
        DragonEgg = table.freeze({
            Weight = 3,
            SpeciesOrder = table.freeze({ "BabyDragon" }),
            SpeciesWeights = table.freeze({ BabyDragon = 100 }),
        }),
        PhoenixEgg = table.freeze({
            Weight = 2,
            SpeciesOrder = table.freeze({ "Phoenix" }),
            SpeciesWeights = table.freeze({ Phoenix = 100 }),
        }),
    }),
})
