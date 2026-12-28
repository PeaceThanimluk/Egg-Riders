-- Static Stage 0 (Starter) pet configuration. No gameplay logic.
-- References species by name only; central statistics live in PetData/SpeciesData.luau.
return table.freeze({
    Stage = 0,
    Id = "Starter",
    Name = "Starter",
    EggMode = "None",
    DefaultStarterSpecies = "Fennec",
    SpeciesOrder = table.freeze({
        "Fennec",
    }),
    EggOrder = table.freeze({}),
    Eggs = table.freeze({}),
})
