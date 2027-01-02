-- ForestGolem Special Skill: HeavyStrike
-- Focused single-target strike against the locked rider within strike reach.
local HeavyStrike = {}
HeavyStrike.Id = "HeavyStrike"

function HeavyStrike.execute(ctx)
    local player = ctx.world.players[ctx.targetId]
    local pet = player and ctx.findPet(player, player.MountedPetId)
    if pet and not player.Training and ctx.near(ctx.spots[ctx.targetId], ctx.bossPos, ctx.strikeReach) then
        ctx.hurtPet(player, pet, ctx.tuning.Hit)
        return true
    end
    return false
end

return table.freeze(HeavyStrike)
