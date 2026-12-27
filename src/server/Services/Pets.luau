-- Pure operations on the owner's pet records. Only the server chooses rolls.
local EggWeight = require(game:GetService("ReplicatedStorage").Shared.EggWeight)
local Pets = {}
local Sale = require(script.Parent.Parent.Data.Phase1Config).Sale
-- Keep IDs monotonic across removals, without sending a counter to clients.
local serials = setmetatable({}, {__mode = "k"})
-- Stats before gear. pet.MaxHP, pet.Damage and pet.Speed always hold the final values.
local bases = setmetatable({}, {__mode = "k"})
local function boosted(value, percent)
    return math.floor(value * (100 + (percent or 0)) / 100 + .5)
end
local function applyStats(pet)
    local base, bonus = bases[pet], pet.Bonus or {}
    pet.MaxHP, pet.Damage = boosted(base.HP, bonus.HP), boosted(base.Damage, bonus.Damage)
    pet.Speed = boosted(base.Speed, bonus.Speed)
end
-- bonus = { HP, Damage, Speed } in percent, nil for none. Health keeps its proportion, so
-- putting gear on and off never heals.
function Pets.setBonus(pet, bonus)
    local before = pet.MaxHP
    pet.Bonus = bonus
    applyStats(pet)
    if pet.MaxHP ~= before and pet.HP > 0 then
        pet.HP = math.clamp(math.floor(pet.HP / before * pet.MaxHP), 1, pet.MaxHP)
    end
end
function Pets.price(pet)
    if pet.OriginStage == 0 then return 0 end
    return pet.IncomePerSecond * Sale.IncomeSeconds
        + (pet.Level - 1) * Sale.PerLevel + pet.Training * Sale.PerBonus
end
local species = {
    { "Fennec", "Starter", 30, 20, 100, 1 },
    -- Stage 2 retains its original records and odds.
    { "SunFox", "Rare", 35, 26, 125, 3 },
    { "DawnStag", "Epic", 38, 30, 145, 5 },
    { "FrostFang", "Legendary", 41, 40, 175, 12 },
    { "Puppy", "Common", 32, 22, 110, 2 },
    { "Cat", "Common", 32, 22, 110, 2 },
    { "Bunny", "Uncommon", 33, 24, 115, 3 },
    { "Fox", "Uncommon", 33, 24, 115, 3 },
    { "Wolf", "Rare", 35, 26, 125, 4 },
    { "Bear", "Rare", 35, 26, 125, 4 },
    { "GoldenLion", "Epic", 38, 30, 145, 5 },
    { "FrostWolf", "Epic", 38, 30, 145, 5 },
    { "BabyDragon", "Legendary", 41, 40, 175, 12 },
    { "Phoenix", "Legendary", 41, 40, 175, 12 },
}
-- Integer weights for free boss eggs. Mutation rolls stay independent.
local pools = {
    { {5,55},{6,55},{7,28},{8,28},{9,12},{10,12},{11,4},{12,4},{13,1},{14,1} },
    { {2,70}, {3,25}, {4,5} },
    -- Plain nest eggs of stage 1: the same animals, but the good ones are rarer than in the boss egg.
    -- Out of 400: Common 30% each, Uncommon 14%, Rare 4.5%, Epic 1.25%, Legendary 0.25%.
    Nest1 = { {5,120},{6,120},{7,56},{8,56},{9,18},{10,18},{11,5},{12,5},{13,1},{14,1} },
}
function Pets.nestPool(stage)
    local key = "Nest" .. stage
    return pools[key] and key or stage
end
local totals = {}
for stage, pool in pools do
    local sum = 0
    for _, entry in pool do sum += entry[2] end
    totals[stage] = sum
end
-- Luck (percent) makes every species rarer than the pool's most common tier weigh more.
-- Without luck the tickets are exactly the published weights.
local function weight(pool, row, luck)
    if luck <= 0 then return row[2] end
    return row[2] * (row[2] < pool[1][2] and 100 + luck or 100)
end
function Pets.ticketCount(stage, luck)
    local pool = assert(pools[stage], "Unknown stage")
    luck = luck or 0
    if luck <= 0 then return totals[stage] end
    local sum = 0
    for _, row in pool do sum += weight(pool, row, luck) end
    return sum
end
local incomeMultiplier = {Silver=2, Gold=4, Diamond=8, Rainbow=16}
local variants = {
    { "Rainbow", 1000000 }, { "Diamond", 10000 }, { "Gold", 250 }, { "Silver", 25 },
}
local function variant(ticket, luck)
    if not ticket then return nil end
    for _, row in variants do
        ticket -= 1000000 / row[2] * (1 + (luck or 0) / 100)
        if ticket <= 0 then return row[1], row[2] end
    end
    return nil
end

local function pick(stage, ticket, luck)
    luck = luck or 0
    local pool = pools[stage]
    local tickets, total = Pets.ticketCount(stage, luck), totals[stage]
    assert(ticket >= 1 and ticket <= tickets and ticket % 1 == 0, "Invalid egg ticket")
    for _, row in pool do
        ticket -= weight(pool, row, luck)
        -- Shown odds stay the published base odds, luck or not.
        if ticket <= 0 then return row[1], total/row[2] end
    end
    local last = pool[#pool]
    return last[1], total/last[2]
end

-- The collection outlives individual pets, including sales and duplicates.
local rewards = {Starter={25,1}, Common={50,1}, Uncommon={80,2}, Rare={150,3}, Epic={300,5}, Legendary={600,10}}
local function catalog()
    local entries = {}
    for i, s in species do
        local reward = rewards[s[2]]
        entries[i] = {
            Species=s[1], Rarity=s[2], Stage=if i==1 then 0 elseif i<=4 then 2 else 1,
            Income=s[6], Coins=reward[1], Food=reward[2], Unlocked=false, Claimed=false,
        }
    end
    return entries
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

-- pool: which odds the ticket was drawn from, the boss egg of that stage by default.
function Pets.add(player, roll, mutationRoll, stage, luck, weightKg, pool)
    local index, speciesOdds = 1, nil
    if roll then index, speciesOdds = pick(pool or stage or 1, roll, luck) end
    local mutation, odds = variant(roll and mutationRoll, luck)
    local s = species[index]
    serials[player] = (serials[player] or 0) + 1
    local pet = {
        Mutation = mutation, MutationOdds = odds, SpeciesOdds = speciesOdds,
        Odds = speciesOdds and speciesOdds * (odds or 1),
        Id = "pet_" .. serials[player], Species = s[1], Rarity = s[2],
        OriginStage = roll and (stage or 1) or 0, Level = 1, XP = 0, NextXP = 50,
        Damage = s[4], HP = s[5], MaxHP = s[5], Speed = s[3],
        Training = 0, IncomePerSecond = s[6] * (incomeMultiplier[mutation] or 1), InPen = false,
    }
    pet.WeightKg = weightKg or 1
    if pet.WeightKg > 1 then
        local factor = EggWeight.multiplier(pet.WeightKg)
        pet.MaxHP = math.ceil(pet.MaxHP * factor)
        pet.HP = pet.MaxHP
        pet.Damage = math.ceil(pet.Damage * factor)
        pet.IncomePerSecond = math.ceil(pet.IncomePerSecond * factor)
    end
    bases[pet] = { HP = pet.MaxHP, Damage = pet.Damage, Speed = pet.Speed }
    pet.SellPrice = Pets.price(pet)
    player.PetIndex = player.PetIndex or catalog()
    player.PetIndex[index].Unlocked = true
    table.insert(player.Pets, pet)
    return pet
end


-- These are the same species/variant records as real hatches. No privileged client remote.
function Pets.grantSamples(player)
    if player.SamplesGranted then return end
    player.SamplesGranted = true
    for _, tickets in {{191,1},{195,2},{139,102},{1,4102}} do
        local pet = Pets.add(player,tickets[1],tickets[2])
        pet.DevSample = true
    end
end

-- Exactly the record a hatch would give for this species and mutation (nil for an unknown species).
local mutationTicket = { Rainbow = 1, Diamond = 2, Gold = 102, Silver = 4102 }
function Pets.grant(player, name, mutation)
    for index, s in species do
        if s[1] == name then
            for stage, pool in ipairs(pools) do
                local before = 0
                for _, row in pool do
                    if row[1] == index then return Pets.add(player, before + 1, mutationTicket[mutation] or 1000000, stage) end
                    before += row[2]
                end
            end
            return Pets.add(player)
        end
    end
    return nil
end

function Pets.find(player, id)
    if not id then return nil end
    for _, pet in player.Pets do
        if pet.Id == id then return pet end
    end
    return nil
end

function Pets.improve(pet, xp, training)
    local base = bases[pet]
    if training then
        pet.Training += 1
        base.Damage += 1
        base.HP += 5
        local before = pet.MaxHP
        applyStats(pet)
        pet.HP += pet.MaxHP - before
    end
    pet.XP += xp
    while pet.XP >= pet.NextXP do
        pet.XP -= pet.NextXP
        pet.Level += 1
        pet.NextXP += 20
        base.HP += 10
        base.Damage += 2
        applyStats(pet)
        pet.HP = pet.MaxHP
    end
    pet.SellPrice = Pets.price(pet)
end

return table.freeze(Pets)
