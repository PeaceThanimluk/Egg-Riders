-- Pure operations on the owner's pet records. Only the server chooses rolls.
local EggWeight = require(game:GetService("ReplicatedStorage").Shared.EggWeight)
local PetData = require(script.Parent.Parent.Data.PetData)
local Pets = {}
local Sale = require(script.Parent.Parent.Data.Phase1Config).Sale
-- Keep IDs monotonic across removals, without sending a counter to clients.
local serials = setmetatable({}, {__mode = "k"})
function Pets.price(pet)
    if pet.OriginStage == 0 then return 0 end
    return pet.IncomePerSecond * Sale.IncomeSeconds
        + (pet.Level - 1) * Sale.PerLevel + pet.Training * Sale.PerBonus
end
local species = PetData.Species
local speciesOrder = PetData.SpeciesOrder
local speciesIndex = {}
for i, name in speciesOrder do
    speciesIndex[name] = i
end
local pools = PetData.Pools
local poolOrder = PetData.PoolOrder
local orders = {PetData.ForestOrder, PetData.DesertOrder}
local weights = {PetData.ForestWeights, PetData.DesertWeights}
local eggStages, sources = {}, {}
for stage, order in orders do
    local total = 0
    for _, kind in order do
        assert(not eggStages[kind], "Duplicate egg type")
        eggStages[kind] = stage
        total += weights[stage][kind]
        local count = 0
        for _, name in poolOrder[kind] do
            assert(species[name] and not sources[name], "Invalid or duplicate species: "..name)
            sources[name] = kind
            count += pools[kind][name]
        end
        assert(count == 100, "Invalid pool: "..kind)
    end
    assert(total == 100, "Invalid stage weights")
end

function Pets.rollEgg(stage, ticket)
    assert(ticket >= 1 and ticket <= 100 and ticket%1 == 0)
    for _, kind in orders[stage] do
        ticket -= weights[stage][kind]
        if ticket <= 0 then return kind end
    end
    error("Incomplete egg weights")
end

function Pets.forestEgg(ticket)
    return Pets.rollEgg(1, ticket)
end

function Pets.validEgg(stage, kind)
    return kind ~= nil and eggStages[kind] == stage
end

function Pets.eggOdds(kind)
    local stage = eggStages[kind]
    if stage then return 100 / weights[stage][kind] end
    return nil
end

local function poolKey(stage, kind)
    if stage == 2 and kind == nil then return 2 end
    if stage == 1 and kind == nil then return "MeadowEgg" end
    assert(Pets.validEgg(stage,kind), "Unknown egg for stage")
    return kind
end

local function weight(key, amount, luck)
    if not luck or luck <= 0 then return amount end
    local common = pools[key][poolOrder[key][1]]
    return amount * (amount < common and 100 + luck or 100)
end

function Pets.ticketCount(stage, luck, kind)
    local key = poolKey(stage, kind)
    local sum = 0
    for _, amount in pools[key] do sum += weight(key, amount, luck) end
    return sum
end

-- Only the None share funds Luck bonuses. Silver stays at 30% even at maximum Luck.
local function variant(ticket, luck)
    if not ticket then return nil end
    local bonus = math.clamp(luck or 0, 0, 100)
    for _, name in PetData.VariantOrder do
        local row = PetData.Variants[name]
        ticket -= row.Tickets + (name == "Silver" and 0 or math.round(row.Tickets * bonus / 100))
        if ticket <= 0 then return name, 1000000 / row.Tickets end
    end
    return nil
end

local function pick(stage, ticket, luck, kind)
    local key = poolKey(stage, kind)
    assert(ticket >= 1 and ticket%1 == 0, "Invalid egg ticket")
    for _, name in poolOrder[key] do
        local amount = pools[key][name]
        ticket -= weight(key, amount, luck)
        if ticket <= 0 then return name, 100 / amount end
    end
    error("Invalid egg ticket")
end

-- The collection outlives individual pets, including sales and duplicates.
local rewards = PetData.Rewards
local function catalog()
    local entries = {}
    for i, speciesName in speciesOrder do
        local s = species[speciesName]
        local reward = rewards[s.Rarity]
        entries[i] = {
            Species = speciesName, Rarity = s.Rarity,
            Stage = if i == 1 then 0 else (eggStages[sources[speciesName]] or 2),
            LegacyOnly = speciesName == "FrostFang" or nil,
            Income = s.IncomePerSecond, Coins = reward.Coins, Food = reward.Food, Unlocked = false, Claimed = false,
        }
    end
    return entries
end

function Pets.initIndex(player)
    player.PetIndex = player.PetIndex or catalog()
    return player.PetIndex
end

function Pets.claim(player, key)
    local coins,food=0,0
    local found=key=="All"
    for _, entry in player.PetIndex do
        if key=="All" or entry.Species==key then
            found=true
            if key~="All" and not entry.Unlocked then return "INDEX_LOCKED" end
            if entry.Unlocked and not entry.Claimed then
                entry.Claimed=true
                coins+=entry.Coins
                food+=entry.Food
            end
        end
    end
    if not found then return "BAD_REQUEST" end
    if coins==0 then return "ALREADY_CLAIMED" end
    player.Coins+=coins
    player.Food+=food
    return "OK",coins,food
end

function Pets.add(player, roll, mutationRoll, stage, luck, weightKg, eggType)
    if not roll then eggType = nil
    elseif (stage or 1) == 1 and eggType == nil then eggType = "MeadowEgg" end
    local eggOdds = Pets.eggOdds(eggType)
    local speciesName, speciesOdds = speciesOrder[1], nil
    if roll then speciesName, speciesOdds = pick(stage or 1, roll, luck, eggType) end
    local mutation, odds = variant(roll and mutationRoll, luck)
    local s = species[speciesName]
    local m = PetData.Variants[mutation]
    local hp = math.round(s.HP * (m and m.HP or 1))
    serials[player] = (serials[player] or 0) + 1
    local pet = {
        EggType = eggType, EggOdds = eggOdds,
        Mutation = mutation, MutationOdds = odds, SpeciesOdds = speciesOdds,
        Odds = speciesOdds and speciesOdds * (eggOdds or 1) * (odds or 1),
        Id = "pet_" .. serials[player], Species = speciesName, Rarity = s.Rarity,
        OriginStage = roll and (stage or 1) or 0, Level = 1, XP = 0, NextXP = 50,
        Damage = math.round(s.Damage * (m and m.Damage or 1)), HP = hp, MaxHP = hp, Speed = s.Speed,
        Training = 0, IncomePerSecond = math.round(s.IncomePerSecond * (m and m.Income or 1)), InPen = false,
    }
    pet.WeightKg = weightKg or 1
    pet.PetScale = EggWeight.petScale(pet.WeightKg)
    if pet.WeightKg > 1 then
        local factor = EggWeight.multiplier(pet.WeightKg)
        pet.MaxHP = math.ceil(pet.MaxHP * factor)
        pet.HP = pet.MaxHP
        pet.Damage = math.ceil(pet.Damage * factor)
        pet.IncomePerSecond = math.ceil(pet.IncomePerSecond * factor)
    end
    pet.SellPrice = Pets.price(pet)
    player.PetIndex = player.PetIndex or catalog()
    player.PetIndex[speciesIndex[speciesName]].Unlocked = true
    table.insert(player.Pets, pet)
    return pet
end


-- These are the same species/variant records as real hatches. No privileged client remote.
function Pets.grantSamples(player)
    if player.SamplesGranted then return end
    player.SamplesGranted = true
    for _, sample in PetData.Samples do
        local pet = Pets.grant(player, sample.Species, sample.Mutation)
        pet.DevSample = true
    end
end

-- Exactly the record a hatch would give for this species and mutation (nil for an unknown species).
local mutationTicket = PetData.MutationTicket
function Pets.grant(player, name, mutation)
    if not species[name] then return nil end
    if name == speciesOrder[1] then return Pets.add(player) end
    local kind = sources[name]
    local key = kind or 2
    local before = 0
    for _, speciesName in poolOrder[key] do
        if speciesName == name then
            return Pets.add(player, before+1, mutationTicket[mutation] or 1000000,
                eggStages[kind] or 2, 0, 1, kind)
        end
        before += pools[key][speciesName]
    end
    return nil
end

-- Replaces the auto-granted OriginStage=0 starter (Fennec) with a chosen starter species.
-- Preserves unrelated pets, sets OriginStage=0 (protected starter, SellPrice=0), and unlocks PetIndex.
function Pets.replaceStarter(player, name)
    local s = species[name]
    if not s then return nil end
    for i = #player.Pets, 1, -1 do
        local existing = player.Pets[i]
        if existing.OriginStage == 0 then
            if player.MountedPetId == existing.Id then
                player.MountedPetId = nil
                player.Training = nil
            end
            if player.HeldPetId == existing.Id then
                player.HeldPetId = nil
            end
            table.remove(player.Pets, i)
        end
    end
    serials[player] = (serials[player] or 0) + 1
    local pet = {
        Id = "pet_" .. serials[player], Species = name, Rarity = s.Rarity,
        OriginStage = 0, Level = 1, XP = 0, NextXP = 50,
        Damage = s.Damage, HP = s.HP, MaxHP = s.HP, Speed = s.Speed,
        Training = 0, IncomePerSecond = s.IncomePerSecond, InPen = false,
        WeightKg = 1, PetScale = EggWeight.petScale(1),
    }
    pet.SellPrice = Pets.price(pet)
    player.PetIndex = player.PetIndex or catalog()
    player.PetIndex[speciesIndex[name]].Unlocked = true
    table.insert(player.Pets, 1, pet)
    return pet
end

function Pets.find(player, id)
    if not id then return nil end
    for _, pet in player.Pets do
        if pet.Id == id then return pet end
    end
    return nil
end

function Pets.improve(pet, xp, training)
    if training then
        pet.Training += 1
        pet.Damage += 1
        pet.MaxHP += 5
        pet.HP += 5
    end
    pet.XP += xp
    while pet.XP >= pet.NextXP do
        pet.XP -= pet.NextXP
        pet.Level += 1
        pet.NextXP += 20
        pet.MaxHP += 10
        pet.Damage += 2
        pet.HP = pet.MaxHP
    end
    pet.SellPrice = Pets.price(pet)
end

return table.freeze(Pets)
