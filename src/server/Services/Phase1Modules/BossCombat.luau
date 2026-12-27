-- Boss combat, skill selection, cooldown tracking, and damage resolution.
-- Stateless: operates on the shared `world` state passed by Phase1.
local Config = require(script.Parent.Parent.Parent.Data.Phase1Config)
local BossData = require(script.Parent.Parent.Parent.Data.BossData)
local Pets = require(script.Parent.Parent.Pets)

local BossCombat = {}
local skillCache = {}

local function near(a, b, radius)
    return a ~= nil and b ~= nil and (a - b).Magnitude <= radius
end

local function loadSkill(bossId, skillId)
    local key = bossId .. "/" .. skillId
    local cached = skillCache[key]
    if cached ~= nil then return cached end
    local bossFolder = script.Parent.Parent:FindFirstChild("Boss")
    local skillsRoot = bossFolder and bossFolder:FindFirstChild("Skills")
    local folder = skillsRoot and skillsRoot:FindFirstChild(bossId)
    local mod = folder and folder:FindFirstChild(skillId)
    assert(mod and mod:IsA("ModuleScript"), "Missing Boss skill module: " .. key)
    local loaded = require(mod)
    assert(type(loaded) == "table" and type(loaded.execute) == "function", "Invalid Boss skill module: " .. key)
    skillCache[key] = loaded
    return loaded
end

-- Derives TotalSkill from bossConfig.Skills and validates contiguous valid entries.
function BossCombat.totalSkills(bossConfig)
    local skills = bossConfig and bossConfig.Skills
    if skills == nil then return 0 end
    assert(type(skills) == "table", "Boss Skills must be a table")
    local count = #skills
    local seen = 0
    for k, entry in skills do
        seen += 1
        assert(type(k) == "number" and k >= 1 and k <= count and k % 1 == 0, "Boss Skills must be a contiguous array")
        assert(type(entry) == "table" and type(entry.Id) == "string" and #entry.Id > 0, "Boss Skill entry needs a valid Id")
        assert(type(entry.Cooldown) == "number" and entry.Cooldown >= 0, "Boss Skill entry needs a non-negative Cooldown")
    end
    assert(seen == count, "Boss Skills array has gaps or non-array keys")
    return count
end

function BossCombat.isSkillReady(st, skillId, now)
    local readyAt = st.skillCooldowns and st.skillCooldowns[skillId]
    return readyAt == nil or now >= readyAt
end

-- Two-stage boss attack selection:
-- Stage 1: roll SkillChance (1..100 <= SkillChance) for Special Skill vs Basic Attack.
-- Stage 2: collect all off-cooldown skills and pick one with equal probability.
-- Falls back immediately to Basic Attack (nil) if no skills exist or none are off cooldown.
function BossCombat.selectBossAttack(world, st, now)
    local tuning = st.tuning
    local total = BossCombat.totalSkills(tuning)
    local chance = tuning and tuning.SkillChance or 0
    if total == 0 or chance <= 0 then return nil end
    if world.roll(100) > chance then return nil end
    local available = {}
    for _, skill in tuning.Skills do
        if BossCombat.isSkillReady(st, skill.Id, now) then
            table.insert(available, skill)
        end
    end
    if #available == 0 then return nil end
    local chosen = available[world.roll(#available)]
    st.skillCooldowns[chosen.Id] = now + chosen.Cooldown
    return chosen
end

function BossCombat.hurtPet(world, p, pet, amount, now)
    pet.HP = math.max(0, pet.HP - amount)
    if pet.HP == 0 then
        local t = world.timers[p.UserId]
        p.MountedPetId, p.Training = nil, nil
        t.recover[pet.Id] = now + Config.RecoverySeconds
        t.faintAt = now
    end
    world:markChanged()
end

-- Resolves an in-progress boss strike wind-up. Returns true while a strike is active.
function BossCombat.resolveStrike(world, st, now, spots, at)
    local strike = st.strike
    if not strike then return false end
    -- The blow lands after the wind-up, so running out of reach dodges it.
    if now < strike.hitAt then return true end
    st.strike = nil
    -- Match the server's impact frame to the declared wind-up, even if the target dodges.
    if strike.skill then
        local skillMod = loadSkill(st.tuning.Id, strike.skill.Id)
        skillMod.execute({
            world = world,
            stage = st,
            boss = st.boss,
            tuning = st.tuning,
            skill = strike.skill,
            targetId = strike.id,
            now = now,
            spots = spots,
            bossPos = at,
            near = near,
            findPet = Pets.find,
            strikeReach = strike.reach,
            hurtPet = function(player, pet, amount)
                BossCombat.hurtPet(world, player, pet, amount, now)
            end,
        })
    else
        local p = world.players[strike.id]
        local pet = p and Pets.find(p, p.MountedPetId)
        if pet and not p.Training and not p.CarriedEggId and near(spots[strike.id], at, strike.reach) then
            BossCombat.hurtPet(world, p, pet, st.tuning.Hit, now)
        end
    end
    return true
end

function BossCombat.startStrike(world, st, target, now)
    local skill = BossCombat.selectBossAttack(world, st, now)
    local windup = skill and skill.Windup or BossData.Combat.Windup
    local reach = skill and skill.Reach or BossData.Combat.StrikeReach
    st.strike = { id = target, hitAt = now + windup, skill = skill, reach = reach }
    st.lastAttack = skill and skill.Id or "BasicAttack"
    st.nextStrike = now + st.tuning.StrikeDelay
    st.boss.StrikeAt, st.boss.StrikeUserId = now, target
    st.boss.StrikeSkill = st.lastAttack
    st.boss.StrikeImpactAt, st.boss.StrikeReach = st.strike.hitAt, reach
    world:haltBoss(st, now, 2.2)
    world:markChanged()
end

function BossCombat.hitBoss(world, st, p, pet, now)
    local boss = st.boss
    local damage = math.min(boss.HP, pet.Damage)
    boss.HP -= damage
    p.BossDamage[st.index] += damage
    p.BossDamagePercent[st.index] = p.BossDamage[st.index] * 100 / boss.MaxHP
    local ledger = st.credits[p.UserId] or {}
    st.credits[p.UserId] = ledger
    ledger[pet.Id] = (ledger[pet.Id] or 0) + damage
    -- The boss answers on its own clock in stepBoss, not once per hit.
    world:haltBoss(st, now, 2.5)
    if boss.HP == 0 then
        st.strike = nil
        boss.StrikeAt, boss.StrikeUserId, boss.StrikeSkill = nil, nil, nil
        boss.StrikeImpactAt, boss.StrikeReach = nil, nil
        world:reward(st, now)
    end
end

function BossCombat.attackBoss(world, p, t, mount, pos, now, stageIdx, round)
    if not mount then return "NOT_MOUNTED" end
    local st = world.stages[stageIdx]
    if not st then return "BAD_TARGET" end
    if p.StagesCleared < stageIdx - 1 then return "STAGE_LOCKED" end
    if round ~= st.round or st.boss.Status ~= "Alive" then return "BOSS_INACTIVE" end
    local body = world:bossAt(st, now)
    if not near(pos, body, BossData.Combat.Range) then return "TOO_FAR" end
    if now < t.attack then return "COOLDOWN" end
    t.attack = now + Config.AttackDelay
    t.biteAt, t.biteTarget = now, body
    BossCombat.hitBoss(world, st, p, mount, now)
    return "OK"
end

return table.freeze(BossCombat)
