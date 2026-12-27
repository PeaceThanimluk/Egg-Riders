local Config = require(script.Parent.Parent.Data.Phase1Config)
local Pets = require(script.Parent.Pets)
local Charms = require(script.Parent.Charms)
local Gear = require(script.Parent.Gear)
local BossPath = require(game:GetService("ReplicatedStorage").Shared.BossPath)
local EggWeight = require(game:GetService("ReplicatedStorage").Shared.EggWeight)
local Game = {}
Game.__index = Game

local function near(a, b, radius)
    return a ~= nil and b ~= nil and (a - b).Magnitude <= radius
end

-- centers: one boss position per stage (a single Vector3 is a one-stage world).
-- options.nests[stage] = positions of the plain egg nests, options.arenas[slot] = private arena centres,
-- options.rules = replacements for single Config entries (tests use a fixed tuning).
function Game.new(pens, centers, roll, weightDraw, options)
    if typeof(centers) == "Vector3" then centers = {centers} end
    options = options or {}
    local self = setmetatable({
        pens = pens, roll = roll, weightDraw = weightDraw, revision = 0, stages = {},
        players = {}, slots = {}, timers = {},
        rules = setmetatable(options.rules or {}, { __index = Config }),
        -- Every live egg: eggs[id] = { egg = wire record, st = its boss, nest = its nest, expiry = deadline }.
        eggs = {}, nests = {}, arenas = {}, arenaSpots = options.arenas or {},
    }, Game)
    for i, center in centers do
        local st = {
            index = i, center = center, cage = center + Vector3.new(0, 0, -9), power = 1,
            tuning = self.rules.Stages[i], round = 0, credits = {},
        }
        self.stages[i] = st
        self:spawnBoss(st)
    end
    for stage, spots in options.nests or {} do
        for i, spot in spots do
            local nest = { stage = stage, index = i, position = spot, serial = 0 }
            table.insert(self.nests, nest)
            self:layEgg(nest)
        end
    end
    return self
end

-- A plain egg in a nest beside the arena. Anyone may take it, no boss fight needed.
function Game:layEgg(nest)
    nest.serial += 1
    nest.readyAt = nil
    local egg = {
        WeightKg = self:rollWeight(), Boss = false, Stage = nest.stage, Status = "Available",
        Id = string.format("nest%02d_%d_%d", nest.stage, nest.index, nest.serial),
        Position = nest.position + Vector3.new(0, 1, 0),
    }
    self.eggs[egg.Id] = { egg = egg, nest = nest }
    self:markChanged()
end

-- A private arena only concerns its owner.
function Game:bossChanged(st)
    self:markChanged(st.owner)
end

-- Keep the wire revision global. A player's coins, XP and HP are private.
function Game:markChanged(ownerId)
    self.revision += 1
    if ownerId then
        self.timers[ownerId].privateRevision = self.revision
    else
        self.publicRevision = self.revision
    end
end

function Game:needsSnapshot(id, lastSent)
    local t = self.timers[id]
    return t ~= nil and (self.publicRevision > lastSent or (t.privateRevision or 0) > lastSent)
end

function Game:rollWeight()
    return EggWeight.roll(self.weightDraw)
end

function Game:spawnBoss(st)
    -- An egg still lying in the cage goes with the old boss. One that is on its way home stays.
    if st.egg and st.egg.Status == "Available" then self:finishEgg(st.egg.Id) end
    st.round += 1
    st.credits = {}
    st.pursuit, st.replan = nil, 0
    st.skillReady, st.nextSkill, st.skillLanded = nil, nil, false
    st.strike, st.nextStrike, st.restUntil = nil, 0, 0
    local start = st.center + Vector3.new(0, 0, st.owner and -8 or 6)
    st.boss = {
        -- Position is the arena centre (cage, guides). Path is where the body walks, see Shared.BossPath.
        Path = { From = start, To = start, StartAt = 0, EndAt = 0 },
        Stage = st.index, Round = st.round, Position = st.center, HP = st.maxHP or st.tuning.HP,
        MaxHP = st.maxHP or st.tuning.HP, Status = "Alive", CageOpen = false,
        FoodThresholdPercent = Config.FoodPercent,
    }
    if st.owner then self:bossChanged(st) return end -- no egg in a private arena
    st.egg = {
        WeightKg = self:rollWeight(), Boss = true,
        Id = string.format("stage%02d_%d", st.index, st.round), Stage = st.index, Status = "Locked",
        Position = st.center + Vector3.new(0, 1, -9),
    }
    self.eggs[st.egg.Id] = { egg = st.egg, st = st }
    for _, p in self.players do
        p.BossDamage[st.index], p.BossDamagePercent[st.index] = 0, 0
    end
    self:markChanged()
end

function Game:bossAt(st, now)
    return (BossPath.at(st.boss, now))
end

-- Stop on the spot for a moment, e.g. to fight.
function Game:haltBoss(st, now, seconds)
    st.restUntil = math.max(st.restUntil, now + seconds)
    if st.boss.Path.EndAt > now then
        local at = self:bossAt(st, now)
        st.boss.Path = { From = at, To = at, StartAt = now, EndAt = now }
        self:bossChanged(st)
    end
end

function Game:hurtPet(p, pet, amount, now)
    pet.HP = math.max(0, pet.HP - amount)
    if pet.HP == 0 then
        local t = self.timers[p.UserId]
        p.MountedPetId, p.Training = nil, nil
        t.recover[pet.Id] = now + Config.RecoverySeconds
        t.faintAt = now
    end
    self:markChanged()
end

-- One boss blow on one rider, mounted or on foot. A raised guard softens or cancels it.
function Game:strikeRider(id, amount, now, stun)
    local p, t = self.players[id], self.timers[id]
    if p.BlockUntil and now <= p.BlockUntil then
        local block = self.rules.Block
        local perfect = now - t.blockAt <= block.Perfect
        t.blockedAt, t.blockPerfect = now, perfect
        amount = perfect and 0 or math.ceil(amount * (1 - block.Cut))
        stun = nil
        if perfect then t.attack, t.blockReady = now, now end
        self:markChanged()
    end
    if stun then p.StunUntil = now + stun end
    if amount <= 0 then return end
    local pet = Pets.find(p, p.MountedPetId)
    if pet then
        self:hurtPet(p, pet, amount, now)
    elseif self.hitOnFoot then
        self.hitOnFoot(id, amount)
    end
end

-- Does the flat segment a-b stay at least `radius` away from c?
local function clear(a, b, c, radius)
    local flat = Vector3.new(1, 0, 1)
    local ab, ac = (b - a) * flat, (c - a) * flat
    local k = math.clamp(ac:Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
    return (ac - ab * k).Magnitude >= radius
end

-- Reuse the replicated Path for pursuit. No local player can drag the
-- rendered body away from the point checked by AttackBoss.
local flat = Vector3.new(1,0,1)

local function chasePoint(chase, at, home, cage, target)
    local toward = (target-at)*flat
    if toward.Magnitude <= chase.Stop + .4 then return at end
    local offset = (target-home)*flat - toward.Unit*chase.Stop
    local goal = home + (offset.Magnitude > chase.Limit and offset.Unit*chase.Limit or offset)
    local radial = goal-cage
    local clearance = Config.CageKeepOut
    if radial.Magnitude < clearance+.25 then
        local side = radial.Magnitude > .01 and radial.Unit or (at-cage).Unit
        goal = cage + side*(clearance+.25)
    end
    if clear(at,goal,cage,clearance) then return goal end
    -- Take a short arc around the cage instead of crossing through it.
    local start = (at-cage).Unit
    local sign = start:Cross(goal-cage).Y >= 0 and 1 or -1
    local turn = CFrame.Angles(0,sign*math.rad(30),0)
    return cage + (turn*start)*(clearance+2)
end

local function pursue(world,st,now,spots,at)
    local chase=world.rules.ForestChase
    local previous=st.pursuit
    if previous and now < st.replan and spots[previous] then return true end
    local target,score
    for id,pos in spots do
        local p=world.players[id]
        if p and not p.Training and not p.CarriedEggId and math.abs(pos.Y-st.center.Y)<18
            and ((pos-st.center)*flat).Magnitude <= (id==previous and chase.Leave or chase.Enter) then
            local d=((pos-at)*flat).Magnitude + (p.MountedPetId and 0 or 100)
            if id==previous then d-=3 end
            if not score or d<score or (d==score and id<target) then target,score=id,d end
        end
    end
    if not target then
        if previous then
            st.pursuit=nil
            world:haltBoss(st,now,0)
            st.restUntil=now
        end
        return false
    end
    st.pursuit,st.replan=target,now+chase.Replan
    st.restUntil=now
    local goal=chasePoint(chase,at,st.center,st.cage,spots[target])
    local distance=(goal-at).Magnitude
    if distance<.4 then
        world:haltBoss(st,now,0)
    elseif st.boss.Path.EndAt<=now or (st.boss.Path.To-goal).Magnitude>.5 then
        st.boss.Path={From=at,To=goal,StartAt=now,EndAt=now+distance/chase.Speed}
        world:bossChanged(st)
    end
    return true
end

-- The server locks the warning circle once. Use fresh, validated positions at impact.
local function stepGolem(world, st, now, spots, at)
    local boss, cfg, chase = st.boss, world.rules.Golem, world.rules.ForestChase
    local cast = boss.Skill
    if cast then
        if now < cast.HitAt then return true end
        if not st.skillLanded then
            st.skillLanded = true
            local rule = cfg[cast.Kind]
            for id, pos in spots do
                local p = world.players[id]
                local delta = pos - cast.Center
                if p and not p.Training and not p.CarriedEggId and math.abs(delta.Y) <= cfg.Height
                    and (delta * flat).Magnitude <= cast.Radius then
                    world:strikeRider(id, math.ceil(rule.Damage * st.power), now, rule.Stun)
                end
            end
            st.skillReady = now + cfg.Rest
            st.nextStrike = now + cfg.Recovery
            world:markChanged()
        end
        if now < st.nextStrike then return true end
        boss.Skill = nil
        world:markChanged()
    end

    local target, best
    for id, pos in spots do
        local p = world.players[id]
        if p and not p.Training and not p.CarriedEggId and math.abs(pos.Y - at.Y) <= cfg.Height
            and ((pos - st.center) * flat).Magnitude <= chase.Leave then
            local d = ((pos - at) * flat).Magnitude
            if not best or d < best or (d == best and id < target) then
                target, best = id, d
            end
        end
    end
    if not target then
        st.skillReady, st.nextSkill = nil, nil
        return false
    end
    local kind = st.nextSkill or "Slam"
    local rule = cfg[kind]
    if kind == "Slam" and best > rule.Radius then return false end
    st.skillReady = st.skillReady or now + cfg.FirstDelay
    if now < st.skillReady then return false end

    local aim = (spots[target] - at) * flat
    local release = now + rule.Windup
    boss.Skill = {
        Kind = kind, TargetId = target, Aim = aim, Radius = rule.Radius,
        Center = kind == "Slam" and at or at + aim,
        StartAt = now, ReleaseAt = release, HitAt = release + rule.Flight,
    }
    st.nextSkill = kind == "Slam" and "Boulder" or "Slam"
    st.pursuit, st.replan = nil, 0 -- stand still, then reacquire after recovery
    st.skillLanded = false
    boss.StrikeAt, boss.StrikeUserId = nil, nil
    world:haltBoss(st, now, rule.Windup + rule.Flight + cfg.Recovery)
    world:markChanged()
    return true
end

-- One boss for one server tick. spots[userId] is a validated character position.
function Game:stepBoss(st, now, spots)
    local boss = st.boss
    if boss.Status ~= "Alive" or now < (st.wakeAt or 0) then return end
    local at = self:bossAt(st, now)
    local strike = st.strike
    if strike then
        -- The blow lands after the wind-up, so running out of reach dodges it.
        if now < strike.hitAt then return end
        st.strike = nil
        local p = self.players[strike.id]
        local pet = p and Pets.find(p, p.MountedPetId)
        if pet and not p.Training and near(spots[strike.id], at, Config.BossStrikeReach) then
            self:strikeRider(strike.id, math.ceil(st.tuning.Hit * st.power), now)
        elseif st.index == 1 and not st.nextSkill then
            -- A dodged opening punch breaks contact. Re-arm the first slam on re-entry.
            st.skillReady = nil
        end
        return
    end
    if st.index == 1 and stepGolem(self, st, now, spots, at) then return end
    if now >= st.nextStrike then
        local target, best
        for id, pos in spots do
            local p = self.players[id]
            if p and p.MountedPetId and not p.Training and not p.CarriedEggId then
                local d = (pos - at).Magnitude
                if d <= (st.credits[id] and Config.BossRange or Config.BossAggro) and (not best or d < best) then
                    target, best = id, d
                end
            end
        end
        if target then
            st.strike = { id = target, hitAt = now + Config.BossWindup }
            st.nextStrike = now + st.tuning.StrikeDelay
            boss.StrikeAt, boss.StrikeUserId = now, target
            self:haltBoss(st, now, self.rules.StrikeHalt or 1.7)
            self:bossChanged(st)
            return
        end
    end
    if (not boss.StrikeAt or now-boss.StrikeAt>=1)
        and pursue(self,st,now,spots,at) then return end
    if boss.Path.EndAt > now or now < st.restUntil then return end
    local cage = st.cage
    for _ = 1, 12 do
        local angle, radius = math.rad(self.roll(360)), Config.BossRoam * math.sqrt(self.roll(100) / 100)
        local to = st.center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
        local length = (to - at).Magnitude
        if length >= 6 and clear(at, to, cage, Config.CageKeepOut) then
            boss.Path = { From = at, To = to, StartAt = now, EndAt = now + length / self.rules.BossPace }
            st.restUntil = boss.Path.EndAt + .6 + self.roll(100) / 50
            self:bossChanged(st)
            return
        end
    end
    st.restUntil = now + 1
end

local function prices(p)
    p.HouseCost = Config.HousePrices[p.Nest.Capacity]
    p.DummyCost = Config.DummyPrices[p.Nest.DummyLevel]
    p.DummyGain = Config.DummyGains[p.Nest.DummyLevel]
    p.NextGain = Config.DummyGains[p.Nest.DummyLevel+1]
    if p.Training then p.Training.Gain = p.DummyGain end
end

local function updateNest(nest)
    local first = nest.Eggs[1]
    nest.Status = first and "Incubating" or "Empty"
    nest.EggId, nest.HatchAt = first and first.Id, first and first.HatchAt
end

-- Shared with Services.Admin.
Game.prices, Game.updateNest = prices, updateNest

function Game:insidePen(id,pos)
    local timer = self.timers[id]
    if not pos or not timer then return false end
    local pen = self.pens[timer.slot]
    if not pen.Bounds then return near(pos,pen.Position,Config.NestRange) end
    local localPos = pen.Bounds:PointToObjectSpace(pos)
    return math.abs(localPos.X) <= pen.Size.X*.5-1 and math.abs(localPos.Z) <= pen.Size.Z*.5-1
        and localPos.Y >= -5 and localPos.Y <= 12
end

function Game:deposit(id,now,pos,eggId)
    local p, entry = self.players[id], self.eggs[eggId]
    local egg = entry and entry.egg
    if not p or not egg or egg.CarrierUserId ~= id or p.CarriedEggId ~= eggId then
        return "NOT_CARRIER"
    end
    if now >= entry.expiry then self:advance(now) return "EGG_UNAVAILABLE" end
    if not self:insidePen(id,pos) then return "TOO_FAR" end
    local nest, used = p.Nest, {}
    for _,item in nest.Eggs do used[item.Slot] = true end
    for i=1,nest.Capacity do
        if not used[i] then
            table.insert(nest.Eggs,{Id=egg.Id,WeightKg=egg.WeightKg,Slot=i,Stage=egg.Stage,Boss=egg.Boss,HatchAt=now+Config.HatchSeconds})
            updateNest(nest)
            self:finishEgg(egg.Id)
            self:markChanged()
            return "OK"
        end
    end
    return "NEST_BUSY"
end

function Game:join(id, now)
    if self.players[id] then return self.players[id] end
    for i = 1, Config.MaxPlayers do
        local pen = self.pens[i]
        if pen and not self.slots[i] then
            local p = {
                UserId = id, PenId = pen.Id, Coins = 0, Food = 0,
                Pets = {}, StagesCleared = 0,
                BossDamage = table.create(#self.stages, 0), BossDamagePercent = table.create(#self.stages, 0),
                Nest = { Eggs = {}, Capacity = 1, DummyLevel = 1, PenId = pen.Id, Position = pen.Position, DummyPosition = pen.Target or pen.Position + Config.TrainOffset, Status = "Empty" },
            }
            prices(p)
            Charms.setup(p)
            Pets.add(p)
            p.IsAdmin = Config.DevUsers[id] == true
            if p.IsAdmin then Pets.grantSamples(p) end
            Gear.setup(p)
            self.players[id], self.slots[i] = p, id
            self.timers[id] = { slot = i, attack = 0, train = 0, feed = 0, income = {}, recover = {} }
            self:markChanged()
            return p
        end
    end
    return nil, "FULL"
end

function Game:drop(id, position, now)
    local p = self.players[id]
    local entry = p and self.eggs[p.CarriedEggId or ""]
    local egg = entry and entry.egg
    if not egg or egg.CarrierUserId ~= id then return end
    -- PlayerRemoving and CharacterRemoving can run before the next update.
    if now >= entry.expiry then
        self:finishEgg(egg.Id)
        self:markChanged()
        return
    end
    p.CarriedEggId, egg.CarrierUserId = nil, nil
    egg.Status, egg.PickupAt = "Dropped", now + Config.DropDelay
    egg.Position = position or self.stages[egg.Stage].center
    entry.expiry = now + self.rules.IdleEggSeconds
    self:markChanged()
end

function Game:resetRider(id, position, now)
    local p = self.players[id]
    if not p then return end
    if p.StunUntil then
        p.StunUntil = nil
        self:markChanged(id)
    end
    self:drop(id, position, now)
    if p.MountedPetId or p.HeldPetId then
        p.Training = nil
        p.MountedPetId = nil
        p.HeldPetId = nil
        self:markChanged()
    end
end

function Game:leave(id, position, now)
    if not self.players[id] then return end
    self:leaveArena(id)
    self:resetRider(id, position, now)
    self.slots[self.timers[id].slot] = nil
    self.timers[id], self.players[id] = nil, nil
    for _, st in self.stages do st.credits[id] = nil end
    self:markChanged()
end

-- Private arenas: one boss for one player, same rules as the world, scaled by difficulty.
function Game:enterArena(id, stage, levelName, now)
    local p, t = self.players[id], self.timers[id]
    local world, level = self.stages[stage], self.rules.Levels[levelName]
    if not world or not level then return "BAD_REQUEST" end
    if p.StagesCleared < stage - 1 then return "STAGE_LOCKED" end
    if p.CarriedEggId then return "CARRYING" end
    local old = self.arenas[id]
    if old and old.boss.Status == "Alive" then return "IN_ARENA" end
    local center = self.arenaSpots[t.slot] or Vector3.new(1300, 0, (t.slot - 1) * 220)
    t.arenaRound = (t.arenaRound or 0) + 1
    local st = {
        owner = id, index = stage, center = center, cage = center + Vector3.new(0, 0, -10000),
        tuning = world.tuning, maxHP = math.ceil(world.tuning.HP * level.HP), power = level.Power,
        loot = level.Loot, dealt = 0, round = t.arenaRound - 1, credits = {},
    }
    self:spawnBoss(st)
    -- A moment to look around before it moves.
    st.wakeAt = now + 2
    self.arenas[id] = st
    p.Training, p.HeldPetId, p.StunUntil, p.BlockUntil = nil, nil, nil, nil
    p.Arena = { Stage = stage, Level = levelName, Center = center, Boss = st.boss }
    self:markChanged()
    return "OK"
end

function Game:leaveArena(id)
    if not self.arenas[id] then return end
    self.arenas[id] = nil
    local p = self.players[id]
    p.Arena, p.StunUntil = nil, nil
    self:markChanged()
end

function Game:winArena(st, now)
    st.boss.Skill = nil
    st.boss.Status = "Defeated"
    local owner = self.players[st.owner]
    owner.Food += math.floor(st.tuning.Food * st.loot + .5)
    Charms.drop(owner, st.index, self.roll, st.loot)
    Gear.drop(owner, st.index, self.roll, st.loot)
    for petId, amount in st.credits[st.owner] do
        local pet = Pets.find(owner, petId)
        if pet then Pets.improve(pet, math.floor(st.tuning.XP * st.loot * amount / st.dealt), false) end
    end
end

function Game:reward(st, now)
    st.boss.Skill = nil -- cancel pending hits and client warnings on defeat
    st.boss.Status, st.boss.CageOpen = "Defeated", true
    st.boss.RespawnAt = now + self.rules.RespawnSeconds
    if st.egg then
        st.egg.Status = "Available"
        self.eggs[st.egg.Id].expiry = now + self.rules.IdleEggSeconds
    end
    for id, byPet in st.credits do
        local owner = self.players[id]
        if owner then
            local dealt = owner.BossDamage[st.index]
            if dealt * 100 >= Config.FoodPercent * st.boss.MaxHP then
                owner.Food += st.tuning.Food
            end
            if dealt * 100 >= Config.UnlockPercent * st.boss.MaxHP then
                owner.StagesCleared = math.max(owner.StagesCleared, st.index)
                Charms.drop(owner, st.index, self.roll)
                Gear.drop(owner, st.index, self.roll)
            end
            -- A single XP budget per participant, split by their pets' real damage.
            for petId, amount in byPet do
                local pet = Pets.find(owner, petId)
                Pets.improve(pet, math.floor(st.tuning.XP * amount / dealt), false)
            end
        end
    end
end

function Game:hitBoss(st, p, pet, now)
    local boss = st.boss
    local damage = math.min(boss.HP, pet.Damage)
    boss.HP -= damage
    if st.owner then
        st.dealt += damage
    else
        p.BossDamage[st.index] += damage
        p.BossDamagePercent[st.index] = p.BossDamage[st.index] * 100 / boss.MaxHP
    end
    local ledger = st.credits[p.UserId] or {}
    st.credits[p.UserId] = ledger
    ledger[pet.Id] = (ledger[pet.Id] or 0) + damage
    -- The boss answers on its own clock in stepBoss, not once per hit.
    self:haltBoss(st, now, self.rules.HitHalt or 1.6)
    if boss.HP == 0 then
        st.strike = nil
        if st.owner then self:winArena(st, now) else self:reward(st, now) end
    end
end

function Game:finishEgg(eggId)
    local entry = self.eggs[eggId]
    if not entry then return end
    self.eggs[eggId] = nil
    local carrier = self.players[entry.egg.CarrierUserId or 0]
    if carrier then carrier.CarriedEggId = nil end
    local st = entry.st
    if st and st.egg == entry.egg then
        st.egg, st.boss.CageOpen = nil, false
    end
end

local function pay(p, timer, now)
    local earned = 0
    for id, slot in timer.income do
        local seconds = math.floor(now - slot.since)
        if seconds >= 1 then
            slot.since += seconds
            earned += seconds * slot.rate
        end
    end
    p.Coins += earned
    return earned > 0
end

-- Each placed pet has its own payout clock. Moving it never backdates its earnings.
local function place(p, timer, pet, placed, now, drop)
    pay(p, timer, now)
    pet.InPen, pet.DropAt = placed, drop
    timer.income[pet.Id] = placed and {since = now, rate = pet.IncomePerSecond} or nil
end

function Game:advance(now)
    for eggId, entry in self.eggs do
        if entry.expiry and now >= entry.expiry then
            self:finishEgg(eggId)
            self:markChanged()
        end
    end
    for _, nest in self.nests do
        if nest.readyAt and now >= nest.readyAt then self:layEgg(nest) end
    end
    for _, st in self.stages do
        if st.boss.RespawnAt and now >= st.boss.RespawnAt then
            self:spawnBoss(st)
        end
    end
    for id, p in self.players do
        local t = self.timers[id]
        local privateChange = pay(p, t, now)
        local nest = p.Nest
        for _,item in nest.Eggs do
            if not item.Ready and now>=item.HatchAt then
                item.Ready=true
                self:markChanged()
            end
        end
        for petId, deadline in t.recover do
            if now >= deadline then
                local pet = Pets.find(p, petId)
                pet.HP = pet.MaxHP
                t.recover[petId] = nil
                privateChange = true
            end
        end
        if privateChange then self:markChanged(id) end
    end
end

-- The host calls this only after validating the current character and travel.
-- clicked: true = the player's own click, "auto" = the server's steady rhythm.
-- AUTO TRAINING IS AN OWNER REQUIREMENT: a session must keep striking with no clicks at all.
local reach = { Fennec = 4.85, Puppy=5, Cat=5, Bunny=5, Fox=5.65, Wolf=6, Bear=6, GoldenLion=6.65, FrostWolf=6.1, BabyDragon=6.65, Phoenix=6, SunFox = 5.65, DawnStag = 6.65, FrostFang = 6.1 }
function Game:stepTraining(id, now, pos, clicked)
    local p, t = self.players[id], self.timers[id]
    local session = p and p.Training
    if not session then return end
    local pet = Pets.find(p, p.MountedPetId)
    if not pet or pet.HP <= 0 or pet.InPen or p.CarriedEggId or not pos
        or ((pos - session.Spot) * Vector3.new(1,0,1)).Magnitude > 1.6
        or math.abs(pos.Y - session.Spot.Y) > 5 then
        p.Training = nil
        self:markChanged()
        return
    end
    if not clicked then return end
    local auto = clicked == "auto"
    if auto and now < session.Started + .5 then return end
    local wait = auto and Config.AutoStrikeInterval or session.Interval
    if t.lastStrike and now + 1e-6 < t.lastStrike + wait then return end
    t.lastStrike = now
    t.biteAt, t.biteTarget = now, session.Target
    pet.TrainingHits = (pet.TrainingHits or 0) + 1
    session.LastGain = session.Gain
    Pets.improve(pet, session.LastGain, pet.TrainingHits % Config.BonusEvery == 0
        and pet.Training < Config.MaxBonuses)
    self:markChanged()
    return true
end

-- positions is a server-only callback. All transitions below are non-yielding.
function Game:command(id, action, now, positions, a, b, c)
    local p, t = self.players[id], self.timers[id]
    if not p then return "NOT_READY" end
    local pos = positions(id)
    if not pos then return "NO_CHARACTER" end
    if now < (p.StunUntil or 0) and (action == "AttackBoss" or action == "AttackCarrier"
        or action == "PickUpEgg" or action == "MountPet" or action == "TrainPet"
        or action == "TrainManual" or action == "StrikeDummy" or action == "Block"
        or action == "EnterArena" or action == "LeaveArena") then return "STUNNED" end
    local mount = Pets.find(p, p.MountedPetId)
    if p.Training and (action == "AttackBoss" or action == "PickUpEgg" or action == "AttackCarrier") then
        return "TRAINING_ACTIVE"
    end
    if action == "ClaimIndex" then
        local code,coins,food = Pets.claim(p,a)
        if code=="OK" then self:markChanged(id) end
        return code,coins,food
    elseif action == "SellPet" then
        local pet = Pets.find(p, a)
        if not pet then return "NO_PET" end
        if pet.OriginStage == 0 or #p.Pets <= 1 then return "PET_PROTECTED" end
        if pet.InPen or p.MountedPetId == a or p.HeldPetId == a then return "PET_BUSY" end
        local coins = Pets.price(pet)
        -- Keep the player's contribution for unlocks and food, but drop the
        -- sold pet's pending XP and recovery. No yield between check and payout.
        for _, stage in self.stages do
            local ledger = stage.credits[id]
            if ledger then ledger[a] = nil end
        end
        t.recover[a], t.income[a] = nil, nil
        table.remove(p.Pets, table.find(p.Pets, pet))
        p.Coins += coins
        self:markChanged(id)
        return "OK", coins
    elseif action == "StrikeDummy" then
        if not p.Training or not p.Training.Manual then return "NOT_TRAINING" end
        if self:stepTraining(id,now,pos,true) then return "OK" end
        return p.Training and "COOLDOWN" or "NOT_TRAINING"
    elseif action == "HatchEgg" then
        local nest=p.Nest
        for index,item in nest.Eggs do
            if item.Id==a then
                if now<item.HatchAt then return "INCUBATING" end
                table.remove(nest.Eggs,index)
                updateNest(nest)
                local pool = item.Boss == false and Pets.nestPool(item.Stage) or item.Stage
                Pets.add(p,self.roll(Pets.ticketCount(pool,p.Luck)),self.roll(1000000),item.Stage,p.Luck,item.WeightKg,pool)
                Gear.refresh(p)
                self:markChanged()
                return "OK"
            end
        end
        return "EGG_UNAVAILABLE"
    elseif action == "EquipCharm" then
        local code = Charms.wear(p, a)
        if code == "OK" then self:markChanged(id) end
        return code
    elseif action == "Block" then
        if p.Training then return "TRAINING_ACTIVE" end
        if p.CarriedEggId then return "CARRYING" end
        if now < (t.blockReady or 0) then return "COOLDOWN" end
        local block = self.rules.Block
        t.blockAt, p.BlockUntil = now, now + block.Hold
        t.blockReady = p.BlockUntil + block.Cooldown
    elseif action == "EnterArena" then
        return self:enterArena(id, a, b, now)
    elseif action == "LeaveArena" then
        if not self.arenas[id] then return "NOT_IN_ARENA" end
        self:leaveArena(id)
    elseif action == "CraftGear" or action == "WearGear" or action == "DressPet" then
        local code
        if action == "CraftGear" then code = Gear.craft(p, a)
        elseif action == "WearGear" then code = Gear.wear(p, a, b)
        else code = Gear.dress(p, a, b, c) end
        if code == "OK" then self:markChanged() end -- everybody sees the outfit
        return code
    elseif action == "UpgradeHouse" or action == "UpgradeDummy" then
        local house = action == "UpgradeHouse"
        local key = house and "Capacity" or "DummyLevel"
        if a ~= p.Nest[key] then return "UNCHANGED" end
        local cost = if house then p.HouseCost else p.DummyCost
        if not cost then return "MAX_LEVEL" end
        if p.Coins < cost then return "NO_COINS" end
        p.Coins -= cost
        p.Nest[key] += 1
        prices(p)
    elseif action == "MountPet" then
        if p.CarriedEggId then return "CARRYING" end
        local pet = Pets.find(p, a)
        if not pet then return "NO_PET" end
        if pet.InPen or pet.HP <= 0 then return "PET_BUSY" end
        p.Training, p.HeldPetId = nil, nil
        p.MountedPetId = pet.Id
    elseif action == "DismountPet" then
        if p.CarriedEggId then return "CARRYING" end
        if not mount then return "NOT_MOUNTED" end
        p.Training = nil
        p.MountedPetId = nil
    elseif action == "AttackBoss" then
        if not mount then return "NOT_MOUNTED" end
        local st = self.arenas[id] or self.stages[a]
        if not st or st.index ~= a then return "BAD_TARGET" end
        if p.StagesCleared < a - 1 then return "STAGE_LOCKED" end
        if now < (p.BlockUntil or 0) and not (t.blockPerfect and t.blockedAt >= t.blockAt) then return "BLOCKING" end
        if b ~= st.round or st.boss.Status ~= "Alive" then return "BOSS_INACTIVE" end
        local body = self:bossAt(st, now)
        if not near(pos, body, Config.BossRange) then return "TOO_FAR" end
        if now < t.attack then return "COOLDOWN" end
        t.attack = now + Config.AttackDelay
        t.biteAt, t.biteTarget = now, body
        self:hitBoss(st, p, mount, now)
    elseif action == "PickUpEgg" then
        if not mount then return "NOT_MOUNTED" end
        local entry = self.eggs[a]
        local egg = entry and entry.egg
        if not egg or (egg.Status ~= "Available" and egg.Status ~= "Dropped") then
            return "EGG_UNAVAILABLE"
        end
        if egg.PickupAt and now < egg.PickupAt then return "COOLDOWN" end
        if not near(pos, egg.Position, Config.PickupRange) then return "TOO_FAR" end
        if #p.Nest.Eggs >= p.Nest.Capacity then return "NEST_BUSY" end
        egg.Status, egg.CarrierUserId, egg.Position, egg.PickupAt = "Carried", id, nil, nil
        p.CarriedEggId = egg.Id
        entry.expiry = now + Config.CarrySeconds
        if entry.nest then
            entry.nest.readyAt = now + self.rules.NestEggSeconds
            entry.nest = nil
        end
    elseif action == "AttackCarrier" then
        if not mount then return "NOT_MOUNTED" end
        local entry = self.eggs[b]
        if a == id or not entry or entry.egg.CarrierUserId ~= a then return "BAD_TARGET" end
        local target = positions(a)
        if not near(pos, target, Config.PvPRange) then return "TOO_FAR" end
        if now < t.attack then return "COOLDOWN" end
        t.attack = now + Config.AttackDelay
        t.biteAt, t.biteTarget = now, target
        self:drop(a, target, now)
    elseif action == "HoldPet" then
        if p.CarriedEggId then return "CARRYING" end
        local pet = Pets.find(p, a)
        if not pet then return "NO_PET" end
        if p.HeldPetId == pet.Id then return "UNCHANGED" end
        if pet.InPen then
            if not self:insidePen(id, pos) then return "TOO_FAR" end
            place(p, t, pet, false, now, nil)
        end
        p.Training, p.MountedPetId = nil, nil
        p.HeldPetId = pet.Id
    elseif action == "PlaceHeld" then
        local pet = Pets.find(p, p.HeldPetId)
        if not pet then return "NOT_HOLDING" end
        if not self:insidePen(id, pos) then return "NOT_IN_PEN" end
        -- a, b: clicked ground point in tenths of a stud. Checked like any other position.
        local spot = a and b and Vector3.new(a / 10, pos.Y, b / 10) or pos
        if not self:insidePen(id, spot) then return "NOT_IN_PEN" end
        local count = 0
        for _, other in p.Pets do if other.InPen then count += 1 end end
        if count >= Config.PenCapacity then return "PEN_FULL" end
        place(p, t, pet, true, now, spot)
        p.HeldPetId = nil
    elseif action == "StowPet" then
        if not p.HeldPetId then return "NOT_HOLDING" end
        p.HeldPetId = nil
    elseif action == "PlaceEgg" then
        return self:deposit(id, now, pos, a)
    elseif action == "FeedPet" or action == "TrainPet" or action == "TrainManual" or action == "SetPetInPen" then
        local pet = Pets.find(p, a)
        if not pet then return "NO_PET" end
        if action == "FeedPet" then
            if p.Food < 1 then return "NO_FOOD" end
            if now < t.feed then return "COOLDOWN" end
            t.feed = now + Config.FeedDelay
            p.Food -= 1
            Pets.improve(pet, 25, false)
            pet.HP = math.min(pet.MaxHP, pet.HP + 35)
            t.recover[pet.Id] = nil
        elseif action == "TrainPet" or action == "TrainManual" then
            if p.CarriedEggId then return "CARRYING" end
            if pet.HP <= 0 or pet.InPen then return "PET_BUSY" end
            if not mount or mount.Id ~= pet.Id then return "NOT_MOUNTED" end
            if p.Training then
                p.Training = nil
            else
                if now < t.train then return "COOLDOWN" end
                if not near(pos, p.Nest.DummyPosition, Config.DummyRange) then return "TOO_FAR" end
                t.train = now + Config.TrainDelay
                local target = p.Nest.DummyPosition
                local outward = self.pens[t.slot].Outward or -Vector3.xAxis
                p.Training = {
                    Started = now, Manual = true, Interval = Config.StrikeInterval, Gain = p.DummyGain,
                    Target = target, Spot = target + outward * (reach[pet.Species] or 5),
                }
            end
        else
            if pet.Id == p.MountedPetId then return "PET_BUSY" end
            if pet.InPen == b then return "UNCHANGED" end
            if b then
                local count = 0
                for _, other in p.Pets do if other.InPen then count += 1 end end
                if count >= Config.PenCapacity then return "PEN_FULL" end
            end
            place(p, t, pet, b, now, nil)
            if p.HeldPetId == pet.Id then p.HeldPetId = nil end
        end
    else
        return "BAD_REQUEST"
    end
    if action == "FeedPet" then
        self:markChanged(id)
    else
        self:markChanged()
    end
    return "OK"
end

function Game:snapshot(id, now)
    local riders = {}
    for _, owner in self.players do
        local pet = Pets.find(owner, owner.MountedPetId)
        local held = Pets.find(owner, owner.HeldPetId)
        local placed, mutations, rates, ids, drops, helms, saddles = {}, {}, {}, {}, {}, {}, {}
        local timer = self.timers[owner.UserId]
        for _, animal in owner.Pets do
            if animal.InPen then
                table.insert(placed, animal.Species)
                table.insert(ids, animal.Id)
                table.insert(drops, animal.DropAt or false)
                table.insert(rates, animal.IncomePerSecond)
                table.insert(mutations, animal.Mutation or "")
                table.insert(helms, animal.Helm or "")
                table.insert(saddles, animal.Saddle or "")
            end
        end
        table.insert(riders, {
            UserId = owner.UserId, PenId = owner.PenId, Nest = owner.Nest,
            PenIncome = rates, BiteAt = timer.biteAt, BiteTarget = timer.biteTarget, FaintAt = timer.faintAt,
            MountSpecies = pet and pet.Species, PenSpecies = placed, PenPetIds = ids, PenDrops = drops,
            HeldSpecies = held and held.Species, HeldMutation = held and held.Mutation,
            Training = owner.Training, MountMutation = pet and pet.Mutation, PenMutations = mutations,
            Gear = owner.Gear.Worn, PenHelms = helms, PenSaddles = saddles,
            BlockUntil = owner.BlockUntil, BlockedAt = timer.blockedAt, BlockPerfect = timer.blockPerfect,
            MountHelm = pet and pet.Helm, MountSaddle = pet and pet.Saddle,
            HeldHelm = held and held.Helm, HeldSaddle = held and held.Saddle,
        })
    end
    table.sort(riders, function(a,b) return a.PenId < b.PenId end)
    local bosses, eggs = {}, {}
    for i, st in self.stages do bosses[i] = st.boss end
    for _, entry in self.eggs do table.insert(eggs, entry.egg) end
    table.sort(eggs, function(a, b) return a.Id < b.Id end)
    return {
        Revision = self.revision, ServerTime = now, Player = self.players[id],
        Riders = riders, Bosses = bosses, Eggs = eggs,
    }
end

return Game

