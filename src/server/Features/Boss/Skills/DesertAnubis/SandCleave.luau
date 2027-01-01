-- DesertAnubis Special Skill: SandCleave
-- One area hit per eligible mount, measured from the body at impact.
local SandCleave = { Id = "SandCleave" }

function SandCleave.execute(ctx)
    local hit = false
    for id, pos in ctx.spots do
        local p = ctx.world.players[id]
        local pet = p and ctx.findPet(p, p.MountedPetId)
        if pet and not p.Training and not p.CarriedEggId and p.StagesCleared >= ctx.stage.index - 1
            and ctx.near(pos, ctx.bossPos, ctx.strikeReach) then
            ctx.hurtPet(p, pet, ctx.skill.Damage or ctx.tuning.Hit)
            hit = true
        end
    end
    return hit
end

return table.freeze(SandCleave)
