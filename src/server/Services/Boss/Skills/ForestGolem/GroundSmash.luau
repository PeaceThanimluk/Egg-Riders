-- ForestGolem Special Skill: GroundSmash
-- Area slam around the boss hitting mounted, non-training riders within strike reach.
local GroundSmash = {}
GroundSmash.Id = "GroundSmash"

function GroundSmash.execute(ctx)
    local hitAny = false
    for id, pos in ctx.spots do
        local player = ctx.world.players[id]
        local pet = player and ctx.findPet(player, player.MountedPetId)
        if pet and not player.Training and ctx.near(pos, ctx.bossPos, ctx.strikeReach) then
            ctx.hurtPet(player, pet, ctx.tuning.Hit)
            hitAny = true
        end
    end
    return hitAny
end

return table.freeze(GroundSmash)
