-- Static Stage 2 (Winter/Ice) pet and direct egg configuration. No gameplay logic.
-- References species by name only; central statistics live in PetData/SpeciesData.luau.
-- Stage 2 uses a direct/untyped egg pool (EggType = nil, EggOdds = nil).
local StageBuilder = require(script.Parent.Parent:WaitForChild("StageBuilder"))

return StageBuilder.create({
    Stage = 2,
    Id = "Stage02",
    Name = "Stage 02",
    EggMode = "Direct",
    WeightPolicy = "Percentage",

    SpeciesOrder = {
        "SunFox",
        "DawnStag",
        "FrostFang",
    },

    Pool = {
        { Species = "SunFox", Weight = 70 },
        { Species = "DawnStag", Weight = 25 },
        { Species = "FrostFang", Weight = 5 },
    },
})
