-- Player join/leave lifecycle, pen slot allocation, rider reset, and pen bounds check.
-- Stateless: operates on the shared `world` state passed by Phase1.
local Config = require(script.Parent.Parent.Parent.Data.Phase1Config)
local Pets = require(script.Parent.Parent.Pets)
local Charms = require(script.Parent.Parent.Charms)
local NeckCharms = require(script.Parent.Parent.NeckCharms)

local PlayerService = {}

local function near(a, b, radius)
    return a ~= nil and b ~= nil and (a - b).Magnitude <= radius
end

function PlayerService.insidePen(world, id, pos)
    local timer = world.timers[id]
    if not pos or not timer then return false end
    local pen = world.pens[timer.slot]
    if not pen.Bounds then return near(pos, pen.Position, Config.NestRange) end
    local localPos = pen.Bounds:PointToObjectSpace(pos)
    return math.abs(localPos.X) <= pen.Size.X * .5 - 1 and math.abs(localPos.Z) <= pen.Size.Z * .5 - 1
        and localPos.Y >= -5 and localPos.Y <= 12
end

function PlayerService.join(world, id, now)
    if world.players[id] then return world.players[id] end
    for i = 1, Config.MaxPlayers do
        local pen = world.pens[i]
        if pen and not world.slots[i] then
            local p = {
                UserId = id, PenId = pen.Id, Coins = 0, Food = 0,
                Pets = {}, StagesCleared = 0,
                BossDamage = table.create(#world.stages, 0), BossDamagePercent = table.create(#world.stages, 0),
                Nest = { Eggs = {}, Capacity = 1, DummyLevel = 1, PenId = pen.Id, Position = pen.Position, DummyPosition = pen.Target or pen.Position + Config.TrainOffset, Status = "Empty" },
            }
            world.prices(p)
            Charms.setup(p)
            NeckCharms.setup(p)
            Pets.initIndex(p)
            p.IsAdmin = Config.DevUsers[id] == true
            world.players[id], world.slots[i] = p, id
            world.timers[id] = { slot = i, attack = 0, train = 0, feed = 0, income = {}, recover = {} }
            world:markChanged()
            return p
        end
    end
    return nil, "FULL"
end

function PlayerService.resetRider(world, id, position, now)
    local p = world.players[id]
    if not p then return end
    world:drop(id, position, now)
    if p.MountedPetId or p.HeldPetId then
        p.Training = nil
        p.MountedPetId = nil
        p.HeldPetId = nil
        world:markChanged()
    end
end

function PlayerService.leave(world, id, position, now)
    if not world.players[id] then return end
    PlayerService.resetRider(world, id, position, now)
    world.slots[world.timers[id].slot] = nil
    world.timers[id], world.players[id] = nil, nil
    for _, st in world.stages do st.credits[id] = nil end
    world:markChanged()
end

return table.freeze(PlayerService)
