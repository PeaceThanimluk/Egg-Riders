-- FrostDragon Special Skill: IceProjectile
-- Ranged ice strike aimed at the locked rider within strike reach.
local IceProjectile = {}
IceProjectile.Id = "IceProjectile"

function IceProjectile.execute(ctx)
    local player = ctx.world.players[ctx.targetId]
    local pet = player and ctx.findPet(player, player.MountedPetId)
    if pet and not player.Training and ctx.near(ctx.spots[ctx.targetId], ctx.bossPos, ctx.strikeReach) then
        ctx.hurtPet(player, pet, ctx.tuning.Hit)
        return true
    end
    return false
end

return table.freeze(IceProjectile)
