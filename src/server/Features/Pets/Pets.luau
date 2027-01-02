-- Pure operations on the owner's pet records. Only the server chooses rolls.
local EggWeight = require(game:GetService("ReplicatedStorage").Shared.Math.EggWeight)
local PetLimits = require(game:GetService("ReplicatedStorage").Shared.Catalog.PetLimits)
local PetData = require(script.Parent.Parent.Parent.Data.PetData)
local Pets = {}
local Sale = require(script.Parent.Parent.Parent.Data.Phase1Config).Sale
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

function Pets.rollEgg(stage, ticket)
    local stageCfg = PetData.getStage(stage)
    assert(stageCfg and stageCfg.EggMode == "Typed", "Unknown typed egg stage: " .. tostring(stage))
    assert(ticket >= 1 and ticket <= stageCfg.EggWeightTotal and ticket % 1 == 0)
    for _, kind in stageCfg.EggOrder do
        ticket -= stageCfg.Eggs[kind].Weight
        if ticket <= 0 then return kind end
    end
    error("Incomplete egg weights for stage " .. tostring(stage))
end

function Pets.forestEgg(ticket)
    return Pets.rollEgg(1, ticket)
end

function Pets.validEgg(stage, kind)
    return kind ~= nil and PetData.getStageForEgg(kind) == stage
end

function Pets.eggOdds(kind)
    local tickets, total = PetData.getEggWeight(kind)
    return tickets and total / tickets
end

local function resolvePool(stage, kind)
    local stageCfg = PetData.getStage(stage)
    assert(stageCfg ~= nil, "Unknown stage")
    if stageCfg.EggMode == "Direct" then
        return stageCfg.DirectPool, stageCfg.SpeciesWeightTotal
    end
    if kind == nil and stageCfg.LegacyPool ~= nil then
        return stageCfg.LegacyPool, stageCfg.LegacyPool.WeightTotal
    end
    local pool = PetData.getEggConfig(stage, kind)
    assert(pool ~= nil, "Unknown egg")
    return pool, pool.WeightTotal or stageCfg.SpeciesWeightTotal
end

local function weight(pool, amount, luck)
    if not luck or luck <= 0 then return amount end
    local common = pool.SpeciesWeights[pool.SpeciesOrder[1]]
    return amount * (amount < common and 100 + luck or 100)
end

function Pets.ticketCount(stage, luck, kind)
    local pool = resolvePool(stage, kind)
    local sum = 0
    for _, amount in pool.SpeciesWeights do sum += weight(pool, amount, luck) end
    return sum
end

-- Only the None share funds Luck bonuses. Silver stays at 30% even at maximum Luck.
-- boost: the neck charm's dice, on top of Luck. Rarest first, so an extreme throw runs out of None
-- and then eats into Silver, never into the rare end.
local function variant(ticket, luck, boost)
    if not ticket then return nil end
    local bonus = math.clamp(luck or 0, 0, 100)
    for _, name in PetData.VariantOrder do
        local row = PetData.Variants[name]
        ticket -= name == "Silver" and row.Tickets
            or math.round((row.Tickets + math.round(row.Tickets * bonus / 100)) * (boost or 1))
        if ticket <= 0 then return name, 1000000 / row.Tickets end
    end
    return nil
end

local function pick(stage, ticket, luck, kind)
    local pool, total = resolvePool(stage, kind)
    assert(ticket >= 1 and ticket%1 == 0, "Invalid egg ticket")
    for _, name in pool.SpeciesOrder do
        local amount = pool.SpeciesWeights[name]
        ticket -= weight(pool, amount, luck)
        if ticket <= 0 then return name, total / amount end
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
            Species = speciesName, Rarity = s.Rarity, Stage = PetData.getStageForSpecies(speciesName),
            LegacyOnly = PetData.isLegacySpecies(speciesName) or nil,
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

function Pets.add(player, roll, mutationRoll, stage, luck, weightKg, eggType, mutationBoost)
    local resolvedStage = stage or 1
    local stageCfg = roll and PetData.getStage(resolvedStage) or nil
    if not roll then
        eggType = nil
    elseif stageCfg and stageCfg.EggMode == "Typed" then
        if eggType == nil and stageCfg.LegacyPool == nil then
            eggType = stageCfg.DefaultEggType
        end
    else
        eggType = nil
    end
    local eggOdds = Pets.eggOdds(eggType)
    local speciesName, speciesOdds = PetData.getDefaultStarterSpecies(), nil
    if roll then speciesName, speciesOdds = pick(resolvedStage, roll, luck, eggType) end
    local mutation, odds = variant(roll and mutationRoll, luck, mutationBoost)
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


-- True when the player owns as many pets as allowed. Check it before anything that gives a pet.
function Pets.isFull(player)
    return #player.Pets >= PetLimits.MaxPets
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
    local stageId, eggType, pool = PetData.findSpeciesSource(name)
    if pool then
        local before = 0
        for _, speciesName in pool.SpeciesOrder do
            if speciesName == name then
                return Pets.add(player, before + 1, mutationTicket[mutation] or 1000000,
                    stageId, 0, 1, eggType)
            end
            before += pool.SpeciesWeights[speciesName]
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
