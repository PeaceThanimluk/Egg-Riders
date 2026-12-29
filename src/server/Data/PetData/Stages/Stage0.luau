-- Static Stage 0 (Starter) pet configuration. No gameplay logic.
-- References species by name only; central statistics live in PetData/SpeciesData.luau.
local StageBuilder = require(script.Parent.Parent:WaitForChild("StageBuilder"))

return StageBuilder.create({
    Stage = 0,
    Id = "Starter",
    Name = "Starter",
    EggMode = "None",
    DefaultStarterSpecies = "Fennec",

    SpeciesOrder = {
        "Fennec",
    },
})
