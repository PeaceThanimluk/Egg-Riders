-- Static Stage 2 (Winter/Ice) pet and direct egg configuration. No gameplay logic.
-- References species by name only; central statistics live in PetData/SpeciesData.luau.
-- Stage 2 uses a direct/untyped egg pool (EggType = nil, EggOdds = nil, total 100 tickets).
return table.freeze({
    Stage = 2,
    Id = "Stage02",
    Name = "Stage 02",
    EggMode = "Direct",
    SpeciesWeightTotal = 100,
    SpeciesOrder = table.freeze({
        "SunFox",
        "DawnStag",
        "FrostFang",
    }),
    EggOrder = table.freeze({}),
    Eggs = table.freeze({}),
    DirectPool = table.freeze({
        SpeciesOrder = table.freeze({ "SunFox", "DawnStag", "FrostFang" }),
        SpeciesWeights = table.freeze({ SunFox = 70, DawnStag = 25, FrostFang = 5 }),
    }),
})
