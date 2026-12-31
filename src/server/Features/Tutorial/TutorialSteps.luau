-- Static Tutorial Step definitions and ordering. No gameplay logic.
return table.freeze({
    -- Ordered list of Tutorial Step IDs.
    Order = table.freeze({
        "ChooseStarterPet",
    }),

    -- Step metadata keyed by Step ID.
    Steps = table.freeze({
        ChooseStarterPet = table.freeze({
            Id = "ChooseStarterPet",
            Title = "Choose your animal!",
            Description = "Choose one of the three starter animals to begin your adventure.",
            CompletionCondition = "StarterPetSelected",
        }),
    }),
})
