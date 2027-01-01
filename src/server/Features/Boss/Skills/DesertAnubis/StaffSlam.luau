-- DesertAnubis Special Skill: StaffSlam
-- A committed single-target blow. A missed strike never retargets another rider.
local StaffSlam = { Id = "StaffSlam" }

function StaffSlam.execute(ctx)
    local p = ctx.world.players[ctx.targetId]
    local pet = p and ctx.findPet(p, p.MountedPetId)
    if not pet or p.Training or p.CarriedEggId or p.StagesCleared < ctx.stage.index - 1 then
        return false
    end
    if not ctx.near(ctx.spots[ctx.targetId], ctx.bossPos, ctx.strikeReach) then
        return false
    end
    ctx.hurtPet(p, pet, ctx.skill.Damage or ctx.tuning.Hit)
    return true
end

return table.freeze(StaffSlam)
