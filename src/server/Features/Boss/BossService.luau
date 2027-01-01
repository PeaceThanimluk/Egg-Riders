-- Boss spawning, respawning, pathing, per-stage pursuit, and AI tick.
-- Stateless: operates on the shared `world` state passed by Phase1.
local BossData = require(script.Parent.Parent.Parent.Data.BossData)
local BossPath = require(game:GetService("ReplicatedStorage").Shared.Math.BossPath)
local BossCombat = require(script.Parent.BossCombat)

local EggService = require(script.Parent.Parent.Eggs.EggService)
local BossService = {}

local flat = Vector3.new(1, 0, 1)
local chases = { [1] = BossData.ForestChase, [2] = BossData.DesertChase }

local function canTarget(st, player, pos)
    if not player or not player.MountedPetId or player.Training or player.CarriedEggId then return false end
    if player.StagesCleared < st.index - 1 then return false end
    return st.index ~= 2 or ((pos - st.center) * flat).Magnitude <= BossData.DesertChase.Leave
end

-- Does the flat segment a-b stay at least `radius` away from c?
local function clear(a, b, c, radius)
    local ab, ac = (b - a) * flat, (c - a) * flat
    local k = math.clamp(ac:Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
    return (ac - ab * k).Magnitude >= radius
end

-- Reuse the replicated Path for pursuit. No local player can drag the
-- rendered body away from the point checked by AttackBoss.
local function chasePoint(at, home, target, chase)
    local toward = (target - at) * flat
    if toward.Magnitude <= chase.Stop + .4 then return at end
    local offset = (target - home) * flat - toward.Unit * chase.Stop
    local goal = home + (offset.Magnitude > chase.Limit and offset.Unit * chase.Limit or offset)
    return goal
end

function BossService.bossAt(st, now)
    return (BossPath.at(st.boss, now))
end

-- Stop on the spot for a moment, e.g. to fight.
function BossService.haltBoss(world, st, now, seconds)
    st.restUntil = math.max(st.restUntil, now + seconds)
    if st.boss.Path.EndAt > now then
        local at = BossService.bossAt(st, now)
        st.boss.Path = { From = at, To = at, StartAt = now, EndAt = now }
        world:markChanged()
    end
end

local function pursue(world, st, now, spots, at, chase)
    local previous = st.pursuit
    local prevPlayer = previous and world.players[previous]
    if now < st.replan and spots[previous] and canTarget(st, prevPlayer, spots[previous]) then
        return true
    end
    local target, score
    for id, pos in spots do
        local p = world.players[id]
        if canTarget(st, p, pos) and math.abs(pos.Y - st.center.Y) < 18
            and ((pos - st.center) * flat).Magnitude <= (id == previous and chase.Leave or chase.Enter) then
            local d = ((pos - at) * flat).Magnitude
            if id == previous then d -= 3 end
            if not score or d < score or (d == score and id < target) then target, score = id, d end
        end
    end
    if not target then
        if previous then
            st.pursuit = nil
            BossService.haltBoss(world, st, now, 0)
            st.restUntil = now
        end
        return false
    end
    st.pursuit, st.replan = target, now + chase.Replan
    st.restUntil = now
    local goal = chasePoint(at, st.center, spots[target], chase)
    local distance = (goal - at).Magnitude
    if distance < .4 then
        BossService.haltBoss(world, st, now, 0)
    elseif st.boss.Path.EndAt <= now or (st.boss.Path.To - goal).Magnitude > .5 then
        st.boss.Path = { From = at, To = goal, StartAt = now, EndAt = now + distance / chase.Speed }
        world:markChanged()
    end
    return true
end

function BossService.spawnBoss(world, st)
    st.round += 1
    st.credits = {}
    st.pursuit, st.replan = nil, 0
    st.strike, st.nextStrike, st.restUntil = nil, 0, 0
    st.skillCooldowns, st.lastAttack = {}, nil
    BossCombat.totalSkills(st.tuning)
    local start = (st.index == 1 or st.index == 2) and st.center or st.center + Vector3.new(0, 0, 6)
    st.boss = {
        -- Position is the arena centre (cage, guides). Path is where the body walks, see Shared.BossPath.
        Path = { From = start, To = start, StartAt = 0, EndAt = 0 },
        BossId = st.tuning.Id, DisplayName = st.tuning.DisplayName or "Forest Golem",
        Stage = st.index, Round = st.round, Position = st.center, HP = st.tuning.HP,
        MaxHP = st.tuning.HP, Status = "Alive", CageOpen = false,
        FoodThresholdPercent = BossData.Rewards.FoodPercent,
    }
    EggService.resetField(world, st)
    for _, p in world.players do
        p.BossDamage[st.index], p.BossDamagePercent[st.index] = 0, 0
    end
    world:markChanged()
end

function BossService.checkRespawn(world, st, now)
    if st.boss.RespawnAt and now >= st.boss.RespawnAt then
        BossService.spawnBoss(world, st)
    end
end

-- One boss for one server tick. spots[userId] is a validated character position.
function BossService.stepBoss(world, st, now, spots)
    local boss = st.boss
    if boss.Status ~= "Alive" then return end
    local at = BossService.bossAt(st, now)
    if st.index == 2 and st.pursuit then
        local id = st.pursuit
        if not spots[id] or not canTarget(st, world.players[id], spots[id]) then
            st.pursuit = nil
            BossService.haltBoss(world, st, now, 0)
        end
    end
    if BossCombat.resolveStrike(world, st, now, spots, at) then return end
    if now >= st.nextStrike then
        local target, best
        for id, pos in spots do
            local p = world.players[id]
            if canTarget(st, p, pos) then
                local d = (pos - at).Magnitude
                if d <= (st.credits[id] and BossData.Combat.Range or BossData.Combat.Aggro) and (not best or d < best) then
                    target, best = id, d
                end
            end
        end
        if target then
            BossCombat.startStrike(world, st, target, now)
            return
        end
    end
    local chase = chases[st.index]
    if chase and (not boss.StrikeAt or now - boss.StrikeAt >= 1)
        and pursue(world, st, now, spots, at, chase) then return end
    if boss.Path.EndAt > now or now < st.restUntil then return end
    local cage = st.center + Vector3.new(0, 0, -9)
    local roam = chase and math.min(chase.Limit, BossData.Movement.Roam) or BossData.Movement.Roam
    for _ = 1, 12 do
        local angle, radius = math.rad(world.roll(360)), roam * math.sqrt(world.roll(100) / 100)
        local to = st.center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
        local length = (to - at).Magnitude
        if length >= 6 and (st.index == 1 or st.index == 2 or clear(at, to, cage, BossData.Movement.CageKeepOut)) then
            boss.Path = { From = at, To = to, StartAt = now, EndAt = now + length / BossData.Movement.Pace }
            st.restUntil = boss.Path.EndAt + .6 + world.roll(100) / 50
            world:markChanged()
            return
        end
    end
    st.restUntil = now + 1
end

return table.freeze(BossService)
