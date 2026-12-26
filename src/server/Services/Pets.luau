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
local totals = {}
for stage, pool in pools do
    local sum = 0
    for _, entryWeight in pool do sum += entryWeight end
    totals[stage] = sum
end
-- Luck (percent) makes every species rarer than the pool's most common tier weigh more.
-- Without luck the tickets are exactly the published weights.
local function weight(stage, entryWeight, luck)
    if luck <= 0 then return entryWeight end
    local pool = pools[stage]
    local commonWeight = pool[poolOrder[stage][1]]
    return entryWeight * (entryWeight < commonWeight and 100 + luck or 100)
end
function Pets.ticketCount(stage, luck)
    local pool = assert(pools[stage], "Unknown stage")
    luck = luck or 0
    if luck <= 0 then return totals[stage] end
    local sum = 0
    for _, speciesName in poolOrder[stage] do sum += weight(stage, pool[speciesName], luck) end
    return sum
end
local incomeMultiplier = PetData.IncomeMultiplier
local variants = PetData.Variants
local variantOrder = PetData.VariantOrder
local function variant(ticket, luck)
    if not ticket then return nil end
    for _, name in variantOrder do
        local rate = variants[name]
        ticket -= 1000000 / rate * (1 + (luck or 0) / 100)
        if ticket <= 0 then return name, rate end
    end
    return nil
end

local function pick(stage, ticket, luck)
    luck = luck or 0
    local pool = pools[stage]
    local order = poolOrder[stage]
    local tickets, total = Pets.ticketCount(stage, luck), totals[stage]
    assert(ticket >= 1 and ticket <= tickets and ticket % 1 == 0, "Invalid egg ticket")
    for _, speciesName in order do
        local entryWeight = pool[speciesName]
        ticket -= weight(stage, entryWeight, luck)
        -- Shown odds stay the published base odds, luck or not.
        if ticket <= 0 then return speciesName, total / entryWeight end
    end
    local last = order[#order]
    return last, total / pool[last]
end

-- The collection outlives individual pets, including sales and duplicates.
local rewards = PetData.Rewards
local function catalog()
    local entries = {}
    for i, speciesName in speciesOrder do
        local s = species[speciesName]
        local reward = rewards[s.Rarity]
        entries[i] = {
            Species = speciesName, Rarity = s.Rarity, Stage = if i == 1 then 0 elseif i <= 4 then 2 else 1,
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

function Pets.add(player, roll, mutationRoll, stage, luck, weightKg)
    local speciesName, speciesOdds = speciesOrder[1], nil
    if roll then speciesName, speciesOdds = pick(stage or 1, roll, luck) end
    local mutation, odds = variant(roll and mutationRoll, luck)
    local s = species[speciesName]
    serials[player] = (serials[player] or 0) + 1
    local pet = {
        Mutation = mutation, MutationOdds = odds, SpeciesOdds = speciesOdds,
        Odds = speciesOdds and speciesOdds * (odds or 1),
        Id = "pet_" .. serials[player], Species = speciesName, Rarity = s.Rarity,
        OriginStage = roll and (stage or 1) or 0, Level = 1, XP = 0, NextXP = 50,
        Damage = s.Damage, HP = s.HP, MaxHP = s.HP, Speed = s.Speed,
        Training = 0, IncomePerSecond = s.IncomePerSecond * (incomeMultiplier[mutation] or 1), InPen = false,
    }
    pet.WeightKg = weightKg or 1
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
    for _, sample in PetData.SampleTickets do
        local pet = Pets.add(player, sample.Ticket, PetData.MutationTicket[sample.Mutation])
        pet.DevSample = true
    end
end

-- Exactly the record a hatch would give for this species and mutation (nil for an unknown species).
local mutationTicket = PetData.MutationTicket
function Pets.grant(player, name, mutation)
    if not species[name] then return nil end
    for stage, order in poolOrder do
        local pool = pools[stage]
        local before = 0
        for _, speciesName in order do
            if speciesName == name then
                return Pets.add(player, before + 1, mutationTicket[mutation] or 1000000, stage)
            end
            before += pool[speciesName]
        end
    end
    return Pets.add(player)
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
        WeightKg = 1,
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
