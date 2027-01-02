-- Static Stage 2 (Desert) pet and typed egg configuration. No gameplay logic.
-- References species by name only; central statistics live in PetData/SpeciesData.luau.
-- Stage 2 spawns 6 Desert nests with 3 typed eggs (DuneEgg 60%, OasisEgg 35%, SolarEgg 5%),
-- and retains LegacyPool + FrostFang (LegacyOnly) for backward-compatible saved untyped Stage 2 eggs.
local StageBuilder = require(script.Parent.Parent:WaitForChild("StageBuilder"))

return StageBuilder.create({
    Stage = 2,
    Id = "Desert",
    Name = "Desert",
    EggMode = "Typed",
    DefaultEggType = "DuneEgg",
    WeightPolicy = "Percentage",

    SpeciesOrder = {
        "SunFox",
        "DawnStag",
        "FrostFang",
        "SandJackal",
        "DuneScorpion",
        "OasisCobra",
        "SunScarab",
        "SolarFalcon",
    },

    LegacySpecies = {
        "FrostFang",
    },

    LegacyPool = {
        { Species = "SunFox", Weight = 70 },
        { Species = "DawnStag", Weight = 25 },
        { Species = "FrostFang", Weight = 5 },
    },

    Eggs = {
        {
            Id = "DuneEgg",
            Weight = 60,
            Pool = {
                { Species = "SunFox", Weight = 70 },
                { Species = "SandJackal", Weight = 25 },
                { Species = "DuneScorpion", Weight = 5 },
            },
        },
        {
            Id = "OasisEgg",
            Weight = 35,
            Pool = {
                { Species = "DawnStag", Weight = 70 },
                { Species = "OasisCobra", Weight = 25 },
                { Species = "SunScarab", Weight = 5 },
            },
        },
        {
            Id = "SolarEgg",
            Weight = 5,
            Pool = {
                { Species = "SolarFalcon", Weight = 100 },
            },
        },
    },
})
