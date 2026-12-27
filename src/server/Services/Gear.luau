-- Boss parts and crafted gear. Only the server rolls drops, spends parts and works out bonuses.
local Catalog = require(game:GetService("ReplicatedStorage").Shared.GearCatalog)
local Pets = require(script.Parent.Pets)
local Gear = {}

function Gear.setup(player)
    player.Materials, player.Gear = {}, { Owned = {}, Worn = {} }
    for _, key in Catalog.MaterialOrder do player.Materials[key] = 0 end
    for _, pet in player.Pets do
        pet.Helm, pet.Saddle = nil, nil
        Pets.setBonus(pet, nil)
    end
end

-- Everything that currently boosts this pet, in percent.
local function bonusFor(player, pet)
    local total = { HP = 0, Damage = 0, Speed = 0 }
    local function add(bonus)
        for stat, value in bonus or {} do total[stat] += value end
    end
    for _, set in Catalog.SetOrder do
        add(Catalog.setBonus(set, Catalog.countWorn(player.Gear.Worn, set)))
    end
    for _, slot in Catalog.PetSlots do
        local piece = Catalog.Pieces[pet[slot] or ""]
        add(piece and piece.Bonus)
    end
    return total
end

-- Call after anything changes: worn pieces, dressed pets, or a new pet in the bag.
function Gear.refresh(player)
    for _, pet in player.Pets do Pets.setBonus(pet, bonusFor(player, pet)) end
end

function Gear.craft(player, id)
    local piece = Catalog.Pieces[id]
    if not piece then return "BAD_REQUEST" end
    local owned = player.Gear.Owned[id] or 0
    if piece.For == "Rider" and owned > 0 then return "ALREADY_OWNED" end
    if owned >= Catalog.MaxPetCopies then return "GEAR_LIMIT" end
    if not Catalog.canPay(player.Materials, piece.Cost) then return "NO_MATERIALS" end
    for key, amount in piece.Cost do player.Materials[key] -= amount end
    player.Gear.Owned[id] = owned + 1
    -- A fresh rider piece goes straight on when that slot is empty.
    if piece.For == "Rider" and not player.Gear.Worn[piece.Slot] then
        player.Gear.Worn[piece.Slot] = id
        Gear.refresh(player)
    end
    return "OK"
end

function Gear.wear(player, id, on)
    local piece = Catalog.Pieces[id]
    if not piece or piece.For ~= "Rider" then return "BAD_REQUEST" end
    if (player.Gear.Owned[id] or 0) < 1 then return "NOT_CRAFTED" end
    local worn = player.Gear.Worn
    if (worn[piece.Slot] == id) == on then return "UNCHANGED" end
    worn[piece.Slot] = on and id or nil
    Gear.refresh(player)
    return "OK"
end

-- Each crafted copy fits one pet. With no copy to spare it moves over from the pet wearing it.
function Gear.dress(player, petId, id, on)
    local pet, piece = Pets.find(player, petId), Catalog.Pieces[id]
    if not pet then return "NO_PET" end
    if not piece or piece.For ~= "Pet" then return "BAD_REQUEST" end
    local owned = player.Gear.Owned[id] or 0
    if owned < 1 then return "NOT_CRAFTED" end
    if (pet[piece.Slot] == id) == on then return "UNCHANGED" end
    if on then
        local used, wearer = 0, nil
        for _, other in player.Pets do
            if other[piece.Slot] == id then
                used += 1
                wearer = wearer or other
            end
        end
        if used >= owned then wearer[piece.Slot] = nil end
        pet[piece.Slot] = id
    else
        pet[piece.Slot] = nil
    end
    Gear.refresh(player)
    return "OK"
end

-- roll(limit) is the world's own dice. loot (0..1) thins the drops out in private arenas:
-- smaller amounts, and a lower chance for everything that is not guaranteed.
function Gear.drop(player, stage, roll, loot)
    local rows = Catalog.Drops[stage]
    if not rows then return end
    local items = {}
    for _, row in rows do
        local chance = row.Chance >= 100 and 100 or row.Chance * (loot or 1)
        if roll(100) <= chance then
            local count = row.Min
            if row.Max > row.Min then count += roll(row.Max - row.Min + 1) - 1 end
            count = math.max(1, math.floor(count * (loot or 1) + .5))
            player.Materials[row.Key] += count
            table.insert(items, { Key = row.Key, Count = count })
        end
    end
    if #items > 0 then
        player.LastLoot = { Id = (player.LastLoot and player.LastLoot.Id or 0) + 1, Stage = stage, Arena = loot ~= nil, Items = items }
    end
end

return table.freeze(Gear)
