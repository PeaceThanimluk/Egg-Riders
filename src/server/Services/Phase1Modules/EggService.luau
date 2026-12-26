-- Egg lifecycle, nest incubation, pickup/drop/steal, hatching, and expiry handling.
-- Stateless: operates on the shared `world` state passed by Phase1.
local Config = require(script.Parent.Parent.Parent.Data.Phase1Config)
local BossData = require(script.Parent.Parent.Parent.Data.BossData)
local Pets = require(script.Parent.Parent.Pets)

local EggService = {}

local function near(a, b, radius)
    return a ~= nil and b ~= nil and (a - b).Magnitude <= radius
end

function EggService.eggStage(world, eggId)
    for _, st in world.stages do
        if st.egg and st.egg.Id == eggId then return st end
    end
    return nil
end

function EggService.updateNest(nest)
    local first = nest.Eggs[1]
    nest.Status = first and "Incubating" or "Empty"
    nest.EggId, nest.HatchAt = first and first.Id, first and first.HatchAt
end

function EggService.finishEgg(world, st, now)
    if st.egg and st.egg.CarrierUserId then
        local carrier = world.players[st.egg.CarrierUserId]
        if carrier then carrier.CarriedEggId = nil end
    end
    st.egg, st.eggExpiry = nil, nil
    st.boss.CageOpen = false
    if not st.boss.RespawnAt then
        st.boss.RespawnAt = now + BossData.RespawnSeconds
    end
end

function EggService.deposit(world, id, now, pos, eggId)
    local p = world.players[id]
    local picked = world.pickedEggs and world.pickedEggs[eggId]
    local st = not picked and EggService.eggStage(world, eggId) or nil
    local egg = picked and picked.egg or (st and st.egg)
    if not p or not egg or egg.CarrierUserId ~= id or p.CarriedEggId ~= eggId then
        return "NOT_CARRIER"
    end
    local expiry = picked and picked.expiry or (st and st.eggExpiry)
    if expiry and now >= expiry then world:advance(now) return "EGG_UNAVAILABLE" end
    if not world:insidePen(id, pos) then return "TOO_FAR" end
    local nest, used = p.Nest, {}
    for _, item in nest.Eggs do used[item.Slot] = true end
    for i = 1, nest.Capacity do
        if not used[i] then
            local stageIdx = picked and picked.stage or st.index
            table.insert(nest.Eggs, { Id = egg.Id, WeightKg = egg.WeightKg, Slot = i, Stage = stageIdx, HatchAt = now + Config.HatchSeconds })
            EggService.updateNest(nest)
            if picked then
                p.CarriedEggId = nil
                world.pickedEggs[eggId] = nil
            else
                EggService.finishEgg(world, st, now)
            end
            world:markChanged()
            return "OK"
        end
    end
    return "NEST_BUSY"
end

function EggService.drop(world, id, position, now)
    local p = world.players[id]
    local eggId = p and p.CarriedEggId
    local picked = eggId and world.pickedEggs and world.pickedEggs[eggId]
    local st = not picked and eggId and EggService.eggStage(world, eggId) or nil
    local egg = picked and picked.egg or (st and st.egg)
    if not egg or egg.CarrierUserId ~= id then return end
    local expiry = picked and picked.expiry or (st and st.eggExpiry)
    -- PlayerRemoving and CharacterRemoving can run before the next update.
    if expiry and now >= expiry then
        if picked then
            p.CarriedEggId = nil
            world.pickedEggs[eggId] = nil
        else
            EggService.finishEgg(world, st, st.eggExpiry)
        end
        world:markChanged()
        return
    end
    p.CarriedEggId, egg.CarrierUserId = nil, nil
    egg.Status, egg.PickupAt = "Dropped", now + Config.DropDelay
    egg.Position = position or (picked and picked.center) or (st and st.center)
    if picked then
        picked.expiry = now + Config.IdleEggSeconds
    else
        st.eggExpiry = now + Config.IdleEggSeconds
    end
    world:markChanged()
end

function EggService.respawnFieldEgg(world, st, now)
    st.eggSeq = (st.eggSeq or 0) + 1
    st.egg = {
        WeightKg = world:rollWeight(),
        Id = string.format("stage%02d_%d_%d", st.index, st.round, st.eggSeq),
        Stage = st.index,
        Status = "Available",
        Position = st.center + Vector3.new(0, 1, -9),
    }
    st.eggExpiry = now + Config.IdleEggSeconds
end

function EggService.checkExpiry(world, st, now)
    if st.egg and st.eggExpiry and now >= st.eggExpiry then
        -- Unpicked field egg: respawn as a new field egg.
        EggService.respawnFieldEgg(world, st, now)
        world:markChanged()
    end
end

function EggService.checkPickedExpiry(world, now)
    if not world.pickedEggs then return end
    local changed = false
    for eggId, entry in pairs(world.pickedEggs) do
        if entry.expiry and now >= entry.expiry then
            if entry.egg.CarrierUserId then
                local carrier = world.players[entry.egg.CarrierUserId]
                if carrier and carrier.CarriedEggId == eggId then
                    carrier.CarriedEggId = nil
                end
            end
            world.pickedEggs[eggId] = nil
            changed = true
        end
    end
    if changed then
        world:markChanged()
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

function EggService.hatchEgg(world, p, now, eggId)
    local nest = p.Nest
    for index, item in nest.Eggs do
        if item.Id == eggId then
            if now < item.HatchAt then return "INCUBATING" end
            table.remove(nest.Eggs, index)
            EggService.updateNest(nest)
            Pets.add(p, world.roll(Pets.ticketCount(item.Stage, p.Luck)), world.roll(1000000), item.Stage, p.Luck, item.WeightKg)
            world:markChanged()
            return "OK"
        end
    end
    return "EGG_UNAVAILABLE"
end

function EggService.pickUpEgg(world, id, p, mount, pos, now, eggId)
    if not mount then return "NOT_MOUNTED" end
    local picked = world.pickedEggs and world.pickedEggs[eggId]
    local st = not picked and EggService.eggStage(world, eggId) or nil
    local egg = picked and picked.egg or (st and st.egg)
    if not egg or (egg.Status ~= "Available" and egg.Status ~= "Dropped") then
        return "EGG_UNAVAILABLE"
    end
    if egg.PickupAt and now < egg.PickupAt then return "COOLDOWN" end
    if not near(pos, egg.Position, Config.PickupRange) then return "TOO_FAR" end
    if #p.Nest.Eggs >= p.Nest.Capacity then return "NEST_BUSY" end
    egg.Status, egg.CarrierUserId, egg.Position, egg.PickupAt = "Carried", id, nil, nil
    p.CarriedEggId = egg.Id
    if picked then
        picked.expiry = now + Config.CarrySeconds
    else
        -- Detach from stage field egg so boss respawn spawns a separate new field egg.
        st.egg, st.eggExpiry = nil, nil
        st.boss.CageOpen = false
        world.pickedEggs[egg.Id] = {
            egg = egg,
            stage = st.index,
            center = st.center,
            expiry = now + Config.CarrySeconds,
        }
    end
    return "OK"
end

function EggService.attackCarrier(world, id, t, mount, pos, now, positions, targetUserId, eggId)
    if not mount then return "NOT_MOUNTED" end
    local picked = world.pickedEggs and world.pickedEggs[eggId]
    local st = not picked and EggService.eggStage(world, eggId) or nil
    local egg = picked and picked.egg or (st and st.egg)
    if targetUserId == id or not egg or egg.CarrierUserId ~= targetUserId then return "BAD_TARGET" end
    local target = positions(targetUserId)
    if not near(pos, target, Config.PvPRange) then return "TOO_FAR" end
    if now < t.attack then return "COOLDOWN" end
    t.attack = now + Config.AttackDelay
    t.biteAt, t.biteTarget = now, target
    EggService.drop(world, targetUserId, target, now)
    return "OK"
end

return table.freeze(EggService)
