-- Economy operations: upgrade pricing, pen income payout, boss defeat rewards,
-- PetIndex reward claims, pet selling, and house/dummy upgrades.
-- Stateless: operates on the shared `world` state passed by Phase1.
local Config = require(script.Parent.Parent.Parent.Data.Phase1Config)
local BossData = require(script.Parent.Parent.Parent.Data.BossData)
local Pets = require(script.Parent.Parent.Pets)
local Charms = require(script.Parent.Parent.Charms)

local EconomyService = {}

function EconomyService.prices(p)
    p.HouseCost = Config.HousePrices[p.Nest.Capacity]
    p.DummyCost = Config.DummyPrices[p.Nest.DummyLevel]
    p.DummyGain = Config.DummyGains[p.Nest.DummyLevel]
    p.NextGain = Config.DummyGains[p.Nest.DummyLevel + 1]
    if p.Training then p.Training.Gain = p.DummyGain end
end

function EconomyService.pay(p, timer, now)
    local earned = 0
    for _, slot in timer.income do
        local seconds = math.floor(now - slot.since)
        if seconds >= 1 then
            slot.since += seconds
            earned += seconds * slot.rate
        end
    end
    p.Coins += earned
    return earned > 0
end

function EconomyService.reward(world, st, now)
    st.boss.Status, st.boss.CageOpen = "Defeated", true
    st.boss.RespawnAt = now + BossData.RespawnSeconds
    st.egg.Status = "Available"
    st.eggExpiry = now + Config.IdleEggSeconds
    for id, byPet in st.credits do
        local owner = world.players[id]
        if owner then
            local dealt = owner.BossDamage[st.index]
            if dealt * 100 >= BossData.Rewards.FoodPercent * st.boss.MaxHP then
                owner.Food += st.tuning.Food
            end
            if dealt * 100 >= BossData.Rewards.UnlockPercent * st.boss.MaxHP then
                owner.StagesCleared = math.max(owner.StagesCleared, st.index)
                Charms.drop(owner, st.index, world.roll)
            end
            -- A single XP budget per participant, split by their pets' real damage.
            for petId, amount in byPet do
                local pet = Pets.find(owner, petId)
                Pets.improve(pet, math.floor(st.tuning.XP * amount / dealt), false)
            end
        end
    end
end

function EconomyService.claimIndex(world, id, p, speciesKey)
    local code, coins, food = Pets.claim(p, speciesKey)
    if code == "OK" then world:markChanged(id) end
    return code, coins, food
end

function EconomyService.sellPet(world, id, p, t, petId)
    local pet = Pets.find(p, petId)
    if not pet then return "NO_PET" end
    if pet.OriginStage == 0 or #p.Pets <= 1 then return "PET_PROTECTED" end
    if pet.InPen or p.MountedPetId == petId or p.HeldPetId == petId then return "PET_BUSY" end
    local coins = Pets.price(pet)
    -- Keep the player's contribution for unlocks and food, but drop the
    -- sold pet's pending XP and recovery. No yield between check and payout.
    for _, stage in world.stages do
        local ledger = stage.credits[id]
        if ledger then ledger[petId] = nil end
    end
    t.recover[petId], t.income[petId] = nil, nil
    table.remove(p.Pets, table.find(p.Pets, pet))
    p.Coins += coins
    world:markChanged(id)
    return "OK", coins
end

function EconomyService.upgrade(p, action, expectedLevel)
    local house = action == "UpgradeHouse"
    local key = house and "Capacity" or "DummyLevel"
    if expectedLevel ~= p.Nest[key] then return "UNCHANGED" end
    local cost = if house then p.HouseCost else p.DummyCost
    if not cost then return "MAX_LEVEL" end
    if p.Coins < cost then return "NO_COINS" end
    p.Coins -= cost
    p.Nest[key] += 1
    EconomyService.prices(p)
    return "OK"
end

return table.freeze(EconomyService)
