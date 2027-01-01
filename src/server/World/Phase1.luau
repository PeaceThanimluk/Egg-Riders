local BossData = require(script.Parent.Parent.Data.BossData)
local Pets = require(script.Parent.Parent.Features.Pets.Pets)
local NeckCharms = require(script.Parent.Parent.Features.NeckCharms.NeckCharms)
local EggWeight = require(game:GetService("ReplicatedStorage").Shared.Math.EggWeight)
local SnapshotService = require(script.Parent.Parent.Network.SnapshotService)
local BossCombat = require(script.Parent.Parent.Features.Boss.BossCombat)
local BossService = require(script.Parent.Parent.Features.Boss.BossService)
local EggService = require(script.Parent.Parent.Features.Eggs.EggService)
local PlayerService = require(script.Parent.Parent.Features.Player.PlayerService)
local PetService = require(script.Parent.Parent.Features.Pets.PetService)
local EconomyService = require(script.Parent.Parent.Features.Economy.EconomyService)
local Game = {}
Game.__index = Game

Game.totalSkills = BossCombat.totalSkills

function Game:isSkillReady(st, skillId, now)
    return BossCombat.isSkillReady(st, skillId, now)
end

function Game:selectBossAttack(st, now)
    return BossCombat.selectBossAttack(self, st, now)
end

-- centers: one arena position per stage (a single Vector3 is a one-stage world).
function Game.new(pens, centers, roll, weightDraw, stageSites)
    if typeof(centers) == "Vector3" then centers = {centers} end
    local self = setmetatable({
        pens = pens, roll = roll, weightDraw = weightDraw, revision = 0, stages = {},
        players = {}, slots = {}, timers = {}, pickedEggs = {},
    }, Game)
    for i, center in centers do
        local st = { index = i, center = center, tuning = BossData.Stages[i], round = 0, credits = {} }
        EggService.initStage(st, stageSites)
        self.stages[i] = st
        self:spawnBoss(st)
    end
    return self
end

-- GateZ comes from the authored gate. The exit unlock is personal and survives boss respawns.
function Game:blockedGate(id, z, gates)
    local p = self.players[id]
    for index, gateZ in ipairs(gates) do
        if z < gateZ - 4 and (not p or p.StagesCleared < index) then
            return index, gateZ
        end
    end
    return nil
end

function Game:eggStage(eggId)
    return EggService.eggStage(self, eggId)
end

-- Keep the wire revision global. A player's coins, XP and HP are private.
function Game:markChanged(ownerId)
    SnapshotService.markChanged(self, ownerId)
end

function Game:needsSnapshot(id, lastSent)
    return SnapshotService.needsSnapshot(self, id, lastSent)
end

function Game:rollWeight()
    return EggWeight.roll(self.weightDraw)
end

function Game:spawnBoss(st)
    BossService.spawnBoss(self, st)
end

function Game:bossAt(st, now)
    return BossService.bossAt(st, now)
end

-- Stop on the spot for a moment, e.g. to fight.
function Game:haltBoss(st, now, seconds)
    BossService.haltBoss(self, st, now, seconds)
end

function Game:hurtPet(p, pet, amount, now)
    BossCombat.hurtPet(self, p, pet, amount, now)
end

-- One boss for one server tick. spots[userId] is a validated character position.
function Game:stepBoss(st, now, spots)
    BossService.stepBoss(self, st, now, spots)
end

-- Shared with Services.Admin and Phase1Modules.
Game.prices, Game.updateNest, Game.pay = EconomyService.prices, EggService.updateNest, EconomyService.pay

function Game:insidePen(id, pos)
    return PlayerService.insidePen(self, id, pos)
end

function Game:deposit(id, now, pos, eggId)
    return EggService.deposit(self, id, now, pos, eggId)
end

function Game:join(id, now)
    return PlayerService.join(self, id, now)
end

function Game:drop(id, position, now)
    EggService.drop(self, id, position, now)
end

function Game:resetRider(id, position, now)
    PlayerService.resetRider(self, id, position, now)
end

function Game:leave(id, position, now)
    PlayerService.leave(self, id, position, now)
end

function Game:reward(st, now)
    EconomyService.reward(self, st, now)
end

function Game:hitBoss(st, p, pet, now)
    BossCombat.hitBoss(self, st, p, pet, now)
end

function Game:advance(now)
    for _, st in self.stages do
        EggService.checkExpiry(self, st, now)
        BossService.checkRespawn(self, st, now)
    end
    EggService.checkPickedExpiry(self, now)
    for id, p in self.players do
        local t = self.timers[id]
        local privateChange = EconomyService.pay(p, t, now)
        EggService.checkHatchReady(self, p.Nest, now)
        if PetService.stepRecovery(p, t, now) then
            privateChange = true
        end
        if privateChange then self:markChanged(id) end
    end
end

function Game:stepTraining(id, now, pos, clicked)
    return PetService.stepTraining(self, id, now, pos, clicked)
end

-- positions is a server-only callback. All transitions below are non-yielding.
function Game:command(id, action, now, positions, a, b)
    local p, t = self.players[id], self.timers[id]
    if not p then return "NOT_READY" end
    local pos = positions(id)
    if not pos then return "NO_CHARACTER" end
    local mount = Pets.find(p, p.MountedPetId)
    if p.Training and (action == "AttackBoss" or action == "PickUpEgg" or action == "AttackCarrier") then
        return "TRAINING_ACTIVE"
    end
    if action == "ClaimIndex" then
        return EconomyService.claimIndex(self, id, p, a)
    elseif action == "SellPet" then
        return EconomyService.sellPet(self, id, p, t, a)
    elseif action == "StrikeDummy" then
        return PetService.strikeDummy(self, id, p, now, pos)
    elseif action == "HatchEgg" then
        return EggService.hatchEgg(self, p, now, a)
    elseif action == "GrowAllEggs" then
        return EggService.growAll(self, p, now)
    elseif action == "BuyNeckCharm" or action == "EquipNeckCharm" then
        -- Everyone sees the charm on the neck, so this is a public change.
        local code
        if action == "BuyNeckCharm" then code = NeckCharms.buy(p, a) else code = NeckCharms.equip(p, a) end
        if code ~= "OK" then return code end
    elseif action == "UpgradeHouse" or action == "UpgradeDummy" then
        local code = EconomyService.upgrade(p, action, a)
        if code ~= "OK" then return code end
    elseif action == "MountPet" then
        local code = PetService.mountPet(p, a)
        if code ~= "OK" then return code end
    elseif action == "DismountPet" then
        local code = PetService.dismountPet(p, mount)
        if code ~= "OK" then return code end
    elseif action == "AttackBoss" then
        local code = BossCombat.attackBoss(self, p, t, mount, pos, now, a, b)
        if code ~= "OK" then return code end
    elseif action == "PickUpEgg" then
        local code = EggService.pickUpEgg(self, id, p, mount, pos, now, a)
        if code ~= "OK" then return code end
    elseif action == "AttackCarrier" then
        local code = EggService.attackCarrier(self, id, t, mount, pos, now, positions, a, b)
        if code ~= "OK" then return code end
    elseif action == "HoldPet" then
        local code = PetService.holdPet(self, id, p, t, pos, now, a)
        if code ~= "OK" then return code end
    elseif action == "PlaceHeld" then
        local code = PetService.placeHeld(self, id, p, t, pos, now, a, b)
        if code ~= "OK" then return code end
    elseif action == "StowPet" then
        local code = PetService.stowPet(p)
        if code ~= "OK" then return code end
    elseif action == "PlaceEgg" then
        return self:deposit(id, now, pos, a)
    elseif action == "FeedPet" then
        local code = PetService.feedPet(p, t, now, a)
        if code ~= "OK" then return code end
    elseif action == "TrainPet" or action == "TrainManual" then
        local code = PetService.trainPet(self, p, t, mount, pos, now, a)
        if code ~= "OK" then return code end
    elseif action == "SetPetInPen" then
        local code = PetService.setPetInPen(self, p, t, now, a, b)
        if code ~= "OK" then return code end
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
    return SnapshotService.snapshot(self, id, now)
end

return Game

