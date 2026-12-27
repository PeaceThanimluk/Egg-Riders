-- Boss gear: monster parts, craftable pieces, recipes and bonuses.
-- The server trusts only this table. The client reads the same one for its labels, so tune numbers here.
--
-- TO ADD THE NEXT BOSS: add its parts to Materials, a set to Sets, seven pieces to Pieces and a row to Drops,
-- then draw the set in UI.GearModels.
local Catalog = {}

Catalog.MaterialOrder = { "GolemShard", "GolemMoss", "GolemRune", "GolemCore" }
Catalog.Materials = {
    GolemShard = { Name = "Golem Shard", Color = "E3CDA0" },
    GolemMoss = { Name = "Living Moss", Color = "8FDB2E" },
    GolemRune = { Name = "Glowing Rune", Color = "2FE9F2" },
    GolemCore = { Name = "Golem Core", Color = "FFC42E" },
}

-- What one kill gives each player who dealt enough damage. Keyed by boss stage.
-- Chance is a percentage, Min..Max the amount when it drops. These are the world boss drops,
-- private arenas give a share of them (Phase1Config.Levels).
Catalog.Drops = {
    [1] = {
        { Key = "GolemShard", Chance = 100, Min = 7, Max = 11 },
        { Key = "GolemMoss", Chance = 100, Min = 3, Max = 6 },
        { Key = "GolemRune", Chance = 90, Min = 1, Max = 3 },
        { Key = "GolemCore", Chance = 45, Min = 1, Max = 1 },
    },
}

-- Bonus[n] applies to all of the wearer's pets while n or more rider pieces of the set are worn.
-- Only the highest reached step counts. All numbers are percent.
Catalog.SetOrder = { "Golem" }
Catalog.Sets = {
    Golem = { Name = "Forest Golem", Stage = 1, Bonus = { [3] = { HP = 10 }, [5] = { HP = 20 } } },
}

Catalog.RiderSlots = { "Helmet", "Armor", "Gloves", "Pants", "Boots" }
Catalog.PetSlots = { "Helm", "Saddle" }
-- For = "Rider" pieces are owned once. For = "Pet" pieces can be crafted again for another pet.
Catalog.Pieces = {
    GolemHelmet = { Set = "Golem", For = "Rider", Slot = "Helmet", Name = "Golem Helmet",
        Cost = { GolemShard = 6, GolemMoss = 3, GolemRune = 1 } },
    GolemArmor = { Set = "Golem", For = "Rider", Slot = "Armor", Name = "Golem Armor",
        Cost = { GolemShard = 10, GolemMoss = 4, GolemRune = 2, GolemCore = 1 } },
    GolemGloves = { Set = "Golem", For = "Rider", Slot = "Gloves", Name = "Golem Gloves",
        Cost = { GolemShard = 5, GolemMoss = 2, GolemRune = 1 } },
    GolemPants = { Set = "Golem", For = "Rider", Slot = "Pants", Name = "Golem Pants",
        Cost = { GolemShard = 8, GolemMoss = 3, GolemRune = 1 } },
    GolemBoots = { Set = "Golem", For = "Rider", Slot = "Boots", Name = "Golem Boots",
        Cost = { GolemShard = 5, GolemMoss = 3 } },
    GolemPetHelm = { Set = "Golem", For = "Pet", Slot = "Helm", Name = "Golem Pet Helm",
        Bonus = { HP = 15, Damage = 15 }, Cost = { GolemShard = 8, GolemMoss = 3, GolemRune = 2, GolemCore = 1 } },
    GolemSaddle = { Set = "Golem", For = "Pet", Slot = "Saddle", Name = "Golem Saddle",
        Bonus = { Speed = 15 }, Cost = { GolemShard = 8, GolemMoss = 4, GolemRune = 2, GolemCore = 1 } },
}
Catalog.MaxPetCopies = 20

function Catalog.pieceFor(set, slot)
    for id, piece in Catalog.Pieces do
        if piece.Set == set and piece.Slot == slot then return id, piece end
    end
    return nil
end

-- worn: slot -> piece id. Returns how many pieces of `set` are on.
function Catalog.countWorn(worn, set)
    local count = 0
    for _, slot in Catalog.RiderSlots do
        local piece = worn and Catalog.Pieces[worn[slot] or ""]
        if piece and piece.Set == set then count += 1 end
    end
    return count
end

-- The bonus of the highest step reached with `count` pieces, or nil.
function Catalog.setBonus(set, count)
    local best, bonus = 0, nil
    for need, value in Catalog.Sets[set].Bonus do
        if count >= need and need > best then best, bonus = need, value end
    end
    return bonus
end

function Catalog.canPay(materials, cost)
    for key, amount in cost do
        if (materials and materials[key] or 0) < amount then return false end
    end
    return true
end

return table.freeze(Catalog)
