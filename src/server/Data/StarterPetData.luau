-- Static starter pet selection configuration for the Tutorial System. No gameplay logic.
-- References existing species keys in Data/PetData.luau without duplicating stats.
-- Field mapping to PetData.Species[species]:
--   HP    -> HP
--   ATK   -> Damage
--   Money -> IncomePerSecond (passive pen income, not starting player Coins)
return table.freeze({
    -- Preserves the 3-column display order in the Starter Animal selection UI.
    Order = table.freeze({
        "Puppy",
        "Cat",
        "Bunny",
    }),

    -- Selectable starter pets keyed by existing PetData.Species identifier.
    Choices = table.freeze({
        Puppy = table.freeze({
            Species = "Puppy",
            DisplayName = "Puppy",
        }),
        Cat = table.freeze({
            Species = "Cat",
            DisplayName = "Cat",
        }),
        Bunny = table.freeze({
            Species = "Bunny",
            DisplayName = "Bunny",
        }),
    }),

    -- Explicit mapping from Tutorial display attributes to PetData.Species fields.
    StatMapping = table.freeze({
        HP = "HP",
        ATK = "Damage",
        Money = "IncomePerSecond",
    }),
})
