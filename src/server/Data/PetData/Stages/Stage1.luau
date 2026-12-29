-- Static Stage 1 (Forest) pet and egg configuration. No gameplay logic.
-- References species by name only; central statistics live in PetData/SpeciesData.luau.
local StageBuilder = require(script.Parent.Parent:WaitForChild("StageBuilder"))

return StageBuilder.create({
    Stage = 1,
    Id = "Forest",
    Name = "Forest",
    EggMode = "Typed",
    DefaultEggType = "MeadowEgg",
    WeightPolicy = "Percentage",

    -- Explicit PetIndex/catalog ordering for Stage 1 (independent of Egg Pool order).
    SpeciesOrder = {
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
    },

    Eggs = {
        {
            Id = "MeadowEgg",
            Weight = 52,
            Pool = {
                { Species = "Puppy", Weight = 55 },
                { Species = "Bunny", Weight = 28 },
                { Species = "Bear", Weight = 13 },
                { Species = "GoldenLion", Weight = 4 },
            },
        },
        {
            Id = "FrostwoodEgg",
            Weight = 43,
            Pool = {
                { Species = "Cat", Weight = 55 },
                { Species = "Fox", Weight = 28 },
                { Species = "Wolf", Weight = 13 },
                { Species = "FrostWolf", Weight = 4 },
            },
        },
        {
            Id = "DragonEgg",
            Weight = 3,
            Pool = {
                { Species = "BabyDragon", Weight = 100 },
            },
        },
        {
            Id = "PhoenixEgg",
            Weight = 2,
            Pool = {
                { Species = "Phoenix", Weight = 100 },
            },
        },
    },
})
