-- Snapshot and revision tracking for the Phase 1 world state.
-- Stateless: operates on the shared `world` state passed by Phase1.
local Pets = require(script.Parent.Parent.Features.Pets.Pets)

local SnapshotService = {}

-- Keep the wire revision global. A player's coins, XP and HP are private.
function SnapshotService.markChanged(world, ownerId)
    world.revision += 1
    if ownerId then
        world.timers[ownerId].privateRevision = world.revision
    else
        world.publicRevision = world.revision
    end
end

function SnapshotService.needsSnapshot(world, id, lastSent)
    local t = world.timers[id]
    return t ~= nil and (world.publicRevision > lastSent or (t.privateRevision or 0) > lastSent)
end

function SnapshotService.snapshot(world, id, now)
    local riders = {}
    for _, owner in world.players do
        local pet = Pets.find(owner, owner.MountedPetId)
        local held = Pets.find(owner, owner.HeldPetId)
        local placed, mutations, rates, ids, drops, rarities, weights = {}, {}, {}, {}, {}, {}, {}
        local scales = {}
        local timer = world.timers[owner.UserId]
        for _, animal in owner.Pets do
            if animal.InPen then
                table.insert(placed, animal.Species)
                table.insert(ids, animal.Id)
                table.insert(drops, animal.DropAt or false)
                table.insert(rates, animal.IncomePerSecond)
                table.insert(mutations, animal.Mutation or "")
                table.insert(rarities, animal.Rarity or "Common")
                table.insert(weights, animal.WeightKg or 1)
                table.insert(scales, animal.PetScale)
            end
        end
        table.insert(riders, {
            UserId = owner.UserId, PenId = owner.PenId, Nest = owner.Nest,
            PenIncome = rates, BiteAt = timer.biteAt, BiteTarget = timer.biteTarget, FaintAt = timer.faintAt,
            MountWeightKg = pet and pet.WeightKg, MountScale = pet and pet.PetScale,
            HeldWeightKg = held and held.WeightKg, HeldScale = held and held.PetScale,
            PenWeightKg = weights, PenScales = scales,
            MountSpecies = pet and pet.Species, MountHP = pet and pet.HP, MountMaxHP = pet and pet.MaxHP,
            PenSpecies = placed, PenPetIds = ids, PenDrops = drops, PenRarities = rarities, PenWeights = weights,
            HeldSpecies = held and held.Species, HeldMutation = held and held.Mutation,
            NeckCharm = owner.NeckCharm,
            Training = owner.Training, MountMutation = pet and pet.Mutation, PenMutations = mutations,
        })
    end
    table.sort(riders, function(a,b) return a.PenId < b.PenId end)
    local bosses, eggs = {}, {}
    for i, st in world.stages do
        bosses[i] = st.boss
        for slot = 1, #st.sites do
            if st.eggs[slot] then table.insert(eggs, st.eggs[slot]) end
        end
    end
    if world.pickedEggs then
        for _, entry in pairs(world.pickedEggs) do
            table.insert(eggs, entry.egg)
        end
    end
    return {
        Revision = world.revision, ServerTime = now, Player = world.players[id],
        Riders = riders, Bosses = bosses, Eggs = eggs,
    }
end

return table.freeze(SnapshotService)
