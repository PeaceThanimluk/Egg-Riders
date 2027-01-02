-- Egg lifecycle, nest incubation, pickup/drop/steal, hatching, and expiry handling.
-- Stateless: operates on the shared `world` state passed by Phase1.
local Config = require(script.Parent.Parent.Parent.Data.Phase1Config)
local BossData = require(script.Parent.Parent.Parent.Data.BossData)
local Pets = require(script.Parent.Parent.Pets.Pets)
local NeckCharms = require(script.Parent.Parent.NeckCharms.NeckCharms)

local EggWeight = require(game:GetService("ReplicatedStorage").Shared.Math.EggWeight)
local Catalog = require(game:GetService("ReplicatedStorage").Shared.Catalog.CharmCatalog)
local EggService = {}

local function near(a, b, radius)
    return a ~= nil and b ~= nil and (a - b).Magnitude <= radius
end

local nestOffsets = {
    Vector3.new(-15,0,22), Vector3.new(15,0,22), Vector3.new(-27,0,0),
    Vector3.new(27,0,0), Vector3.new(-15,0,-22), Vector3.new(15,0,-22),
}
local desertOffsets = {
    Vector3.new(-15,0,21.5), Vector3.new(15,0,21.5), Vector3.new(-25.5,0,0),
    Vector3.new(25.5,0,0), Vector3.new(-15,0,-21.5), Vector3.new(15,0,-21.5),
}
local function resolveStageSites(stageIndex, sites)
    if type(sites) ~= "table" then return nil end
    local perStage = sites[stageIndex]
    if type(perStage) == "table" then return perStage end
    if stageIndex == 1 then
        for _, v in sites do
            if typeof(v) == "Vector3" then return sites end
        end
    end
    return nil
end

function EggService.initStage(st, sites)
    st.eggs, st.sites, st.expiry, st.refill, st.serial = {}, {}, {}, {}, 0
    local authored = resolveStageSites(st.index, sites)
    if st.index == 1 or st.index == 2 then
        local offsets = st.index == 2 and desertOffsets or nestOffsets
        for i, offset in offsets do
            st.sites[i] = (authored and authored[i]) or st.center + offset
        end
    else
        st.sites[1] = st.center + Vector3.new(0,1,-9)
    end
end

-- Recompute from server kg, including restored nest records. Never persist derived dimensions.
local function sizeEgg(egg)
    egg.ShellFraction = EggWeight.shellFraction(egg.WeightKg)
    egg.BaseDiameter = EggWeight.baseDiameter(egg.WeightKg)
end

-- Each site has one live egg at most, including while it is carried or stolen.
local function refillStage(world, st, now)
    if not st.closeAt or now >= st.closeAt then return end
    for slot, position in st.sites do
        if not st.eggs[slot] and now >= (st.refill[slot] or 0) then
            st.serial += 1
            local isForest = (st.index == 1)
            local kind = Pets.rollEgg(st.index, world.roll(100))
            local prefix = isForest and "forest_" or string.format("stage%02d_", st.index)
            st.eggs[slot] = {
                Id = prefix .. st.serial, Stage = st.index, SlotIndex = slot,
                Position = position, EggType = kind, EggOdds = Pets.eggOdds(kind),
                WeightKg = world:rollWeight(), Status = "Available",
            }
            sizeEgg(st.eggs[slot])
            st.expiry[slot], st.refill[slot] = st.closeAt, nil
            world:markChanged()
        end
    end
end

-- Multi-nest arenas (Stage 1 Forest & Stage 2 Desert) keep each slot reserved through carries/steals
-- and spawn all 6 nest eggs when their boss is defeated.
function EggService.resetField(world, st)
    st.closeAt = nil
    table.clear(st.refill)
    for slot, egg in st.eggs do
        if egg.Status == "Available" or egg.Status == "Locked" then
            st.eggs[slot], st.expiry[slot] = nil, nil
        end
    end
    if st.index ~= 1 and st.index ~= 2 then
        st.eggs[1] = {
            Id = string.format("stage%02d_%d", st.index, st.round), Stage = st.index,
            Status = "Locked", WeightKg = world:rollWeight(), Position = st.sites[1],
        }
        sizeEgg(st.eggs[1])
    end
end

function EggService.openField(world, st, now)
    if st.index == 1 or st.index == 2 then
        st.closeAt = now + Config.IdleEggSeconds
        st.boss.RespawnAt = st.closeAt + BossData.RespawnSeconds
        refillStage(world, st, now)
    else
        st.boss.RespawnAt = now + BossData.RespawnSeconds
        st.eggs[1].Status = "Available"
        st.expiry[1] = now + Config.IdleEggSeconds
    end
end

function EggService.eggStage(world, eggId)
    local pending = world.pickedEggs[eggId]
    if pending then return world.stages[pending.egg.Stage], pending.egg, pending.expiry end
    for _, st in world.stages do
        for slot, egg in st.eggs do
            if egg.Id == eggId then return st, egg, st.expiry[slot] end
        end
    end
    return nil
end

function EggService.updateNest(nest)
    for _, egg in nest.Eggs do sizeEgg(egg) end
    local first = nest.Eggs[1]
    nest.Status = first and "Incubating" or "Empty"
    nest.EggId, nest.HatchAt = first and first.Id, first and first.HatchAt
end

local function release(world, st, egg)
    local owner = world.players[egg.CarrierUserId]
    if owner and owner.CarriedEggId == egg.Id then owner.CarriedEggId = nil end
    if world.pickedEggs[egg.Id] then
        world.pickedEggs[egg.Id] = nil
    else
        local slot = egg.SlotIndex or 1
        st.eggs[slot], st.expiry[slot] = nil, nil
    end
    world:markChanged()
end

function EggService.deposit(world, id, now, pos, eggId)
    local p = world.players[id]
    local st, egg, expiry = EggService.eggStage(world, eggId)
    if not p or not egg or egg.CarrierUserId ~= id or p.CarriedEggId ~= eggId then
        return "NOT_CARRIER"
    end
    if now >= expiry then world:advance(now) return "EGG_UNAVAILABLE" end
    if not world:insidePen(id, pos) then return "TOO_FAR" end
    local nest, used = p.Nest, {}
    for _, item in nest.Eggs do used[item.Slot] = true end
    for i = 1, nest.Capacity do
        if not used[i] then
            table.insert(nest.Eggs, {
                Id=egg.Id, WeightKg=egg.WeightKg, Slot=i, Stage=egg.Stage,
                EggType=egg.EggType, EggOdds=egg.EggOdds, HatchAt=now + Config.HatchSeconds,
            })
            EggService.updateNest(nest)
            release(world, st, egg)
            return "OK"
        end
    end
    return "NEST_BUSY"
end

local function setExpiry(world, st, egg, deadline)
    if egg.SlotIndex then
        st.expiry[egg.SlotIndex] = deadline
    else
        world.pickedEggs[egg.Id].expiry = deadline
    end
end

function EggService.drop(world, id, position, now)
    local p = world.players[id]
    if not p or not p.CarriedEggId then return end
    local st, egg, expiry = EggService.eggStage(world, p.CarriedEggId)
    if not egg or egg.CarrierUserId ~= id then return end
    if now >= expiry then release(world, st, egg) return end
    p.CarriedEggId, egg.CarrierUserId = nil, nil
    egg.Status, egg.PickupAt = "Dropped", now + Config.DropDelay
    egg.Position = position or st.center
    setExpiry(world, st, egg, now + Config.IdleEggSeconds)
    world:markChanged()
end

function EggService.checkExpiry(world, st, now)
    for slot, deadline in st.expiry do
        if now >= deadline then release(world, st, st.eggs[slot]) end
    end
    if st.closeAt and now >= st.closeAt then
        st.boss.CageOpen = false
        st.boss.RespawnAt = st.closeAt + BossData.RespawnSeconds
        st.closeAt = nil
        world:markChanged()
    elseif st.closeAt then
        refillStage(world, st, now)
    end
end

function EggService.checkPickedExpiry(world, now)
    for _, entry in world.pickedEggs do
        if now >= entry.expiry then
            release(world, world.stages[entry.egg.Stage], entry.egg)
        end
    end
end

function EggService.checkHatchReady(world, nest, now)
    for _, item in nest.Eggs do
        if not item.Ready and now >= item.HatchAt then
            item.Ready = true
            world:markChanged()
        end
    end
end

-- Instantly finishes all incubating egg timers in the player's nest (marks them ready to hatch).
-- Future monetization: gate this behind a Robux Developer Product (MarketplaceService.ProcessReceipt).
function EggService.growAll(world, p, now)
    local nest = p.Nest
    local grew = 0
    for _, item in nest.Eggs do
        if not item.Ready or now < item.HatchAt then
            item.HatchAt = math.min(item.HatchAt, now)
            item.Ready = true
            grew += 1
        end
    end
    if grew == 0 then
        return "NO_GROWING_EGGS"
    end
    EggService.updateNest(nest)
    world:markChanged()
    return "OK"
end

function EggService.hatchEgg(world, p, now, eggId)
    local nest = p.Nest
    for index, item in nest.Eggs do
        if item.Id == eggId then
            if now < item.HatchAt then return "INCUBATING" end
            -- The egg stays in the nest until there is room.
            if Pets.isFull(p) then return "PET_LIMIT" end
            -- The neck charm's dice are thrown first. Without a charm nothing below changes.
            local throw = NeckCharms.roll(p, world.roll)
            local kg = throw and math.round(item.WeightKg * Catalog.weightBoost(throw.Luck)) or item.WeightKg
            local tickets = Pets.ticketCount(item.Stage, 0, item.EggType)
            local pet = Pets.add(p, world.roll(tickets), world.roll(1000000), item.Stage, 0, kg, item.EggType,
                throw and Catalog.mutationBoost(throw.Luck))
            if throw then
                throw.PetId = pet.Id
                p.LastRoll = throw
            end
            table.remove(nest.Eggs, index)
            EggService.updateNest(nest)
            world:markChanged()
            return "OK"
        end
    end
    return "EGG_UNAVAILABLE"
end

function EggService.pickUpEgg(world, id, p, mount, pos, now, eggId)
    if not mount then return "NOT_MOUNTED" end
    if p.CarriedEggId then return "CARRYING" end
    local st, egg, expiry = EggService.eggStage(world, eggId)
    if not egg or (egg.Status ~= "Available" and egg.Status ~= "Dropped") or now >= expiry then
        return "EGG_UNAVAILABLE"
    end
    if egg.Status == "Available" and p.StagesCleared < st.index - 1 then return "STAGE_LOCKED" end
    if egg.PickupAt and now < egg.PickupAt then return "COOLDOWN" end
    if not near(pos, egg.Position, Config.PickupRange) then return "TOO_FAR" end
    if #p.Nest.Eggs >= p.Nest.Capacity then return "NEST_BUSY" end
    if egg.Status == "Available" then
        if egg.SlotIndex then
            st.refill[egg.SlotIndex] = now + Config.ForestRefillSeconds
        else
            st.eggs[1], st.expiry[1] = nil, nil
            st.boss.CageOpen = false
            world.pickedEggs[egg.Id] = {egg=egg}
        end
    end
    egg.Status, egg.CarrierUserId, egg.Position, egg.PickupAt = "Carried", id, nil, nil
    p.CarriedEggId = egg.Id
    setExpiry(world, st, egg, now + Config.CarrySeconds)
    return "OK"
end

function EggService.attackCarrier(world, id, t, mount, pos, now, positions, targetUserId, eggId)
    if not mount then return "NOT_MOUNTED" end
    local _, egg, expiry = EggService.eggStage(world, eggId)
    if targetUserId == id or not egg or egg.CarrierUserId ~= targetUserId or now >= expiry then return "BAD_TARGET" end
    local target = positions(targetUserId)
    if not near(pos, target, Config.PvPRange) then return "TOO_FAR" end
    if now < t.attack then return "COOLDOWN" end
    t.attack = now + Config.AttackDelay
    t.biteAt, t.biteTarget = now, target
    EggService.drop(world, targetUserId, target, now)
    return "OK"
end

return table.freeze(EggService)
