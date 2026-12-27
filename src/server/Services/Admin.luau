-- Developer test tools. Every call is checked here against Config.DevUsers (three accounts);
-- hiding the panel on the client is only cosmetic. All commands act on the caller's own progress,
-- except the boss ones, which touch the shared arena.
local Config = require(script.Parent.Parent.Data.Phase1Config)
local Pets = require(script.Parent.Pets)
local Charms = require(script.Parent.Charms)
local Gear = require(script.Parent.Gear)
local Catalog = require(game:GetService("ReplicatedStorage").Shared.GearCatalog)
local Admin = {}
local MAX_COINS, MAX_FOOD, MAX_PETS = 1e12, 1e6, 80
local MUTATIONS = { "Silver", "Gold", "Diamond", "Rainbow" }

local commands = {}
function commands.coins(ctx, arg, n)
    ctx.p.Coins = math.clamp(arg == "set" and n or ctx.p.Coins + n, 0, MAX_COINS)
end
function commands.food(ctx, arg, n)
    ctx.p.Food = math.clamp(arg == "set" and n or ctx.p.Food + n, 0, MAX_FOOD)
end
-- arg = species, n = 0 for plain or an index into MUTATIONS
function commands.pet(ctx, arg, n)
    if #ctx.p.Pets >= MAX_PETS then return "PET_LIMIT" end
    if n ~= 0 and not MUTATIONS[n] then return "BAD_REQUEST" end
    local pet = Pets.grant(ctx.p, arg, MUTATIONS[n])
    if not pet then return "NO_PET" end
    pet.DevSample = true -- no hatch show for a granted pet
    Gear.refresh(ctx.p)
end
-- Everything except the starter.
function commands.clearpets(ctx)
    local p, t = ctx.p, ctx.t
    if p.CarriedEggId then return "CARRYING" end
    p.Training, p.MountedPetId, p.HeldPetId = nil, nil, nil
    for i = #p.Pets, 1, -1 do
        local pet = p.Pets[i]
        if pet.OriginStage ~= 0 then
            for _, st in ctx.world.stages do
                if st.credits[ctx.id] then st.credits[ctx.id][pet.Id] = nil end
            end
            t.recover[pet.Id], t.income[pet.Id] = nil, nil
            table.remove(p.Pets, i)
        end
    end
end
function commands.petheal(ctx, arg)
    local pet = Pets.find(ctx.p, arg)
    if not pet then return "NO_PET" end
    pet.HP, ctx.t.recover[pet.Id] = pet.MaxHP, nil
end
function commands.petlevel(ctx, arg, n)
    local pet = Pets.find(ctx.p, arg)
    if not pet then return "NO_PET" end
    for _ = 1, math.clamp(n, 1, 50) do Pets.improve(pet, pet.NextXP - pet.XP, false) end
end
function commands.petfaint(ctx)
    local pet = Pets.find(ctx.p, ctx.p.MountedPetId)
    if not pet then return "NOT_MOUNTED" end
    if ctx.p.CarriedEggId then return "CARRYING" end
    ctx.world:hurtPet(ctx.p, pet, pet.HP, ctx.now)
end
function commands.egg(ctx, _, n)
    local nest = ctx.p.Nest
    if not ctx.world.stages[n] then return "BAD_REQUEST" end
    local used = {}
    for _, item in nest.Eggs do used[item.Slot] = true end
    for slot = 1, nest.Capacity do
        if not used[slot] then
            ctx.t.adminEggs = (ctx.t.adminEggs or 0) + 1
            table.insert(nest.Eggs, { Id = "admin_" .. ctx.t.adminEggs, Slot = slot, Stage = n, Boss = true, WeightKg = ctx.world:rollWeight(), HatchAt = ctx.now })
            ctx.world.updateNest(nest)
            return
        end
    end
    return "NEST_BUSY"
end
function commands.hatchnow(ctx)
    for _, item in ctx.p.Nest.Eggs do item.HatchAt = math.min(item.HatchAt, ctx.now) end
    ctx.world.updateNest(ctx.p.Nest)
end
function commands.charm(ctx, _, n)
    if not ctx.p.Charms[n] then return "BAD_REQUEST" end
    Charms.give(ctx.p, n, 1)
end
-- LastCharm stays: its Id only ever grows, so the next drop still counts as new on the client.
function commands.clearcharms(ctx) Charms.setup(ctx.p) end
-- n of every boss part. LastLoot stays for the same reason as LastCharm.
function commands.parts(ctx, _, n)
    for _, key in Catalog.MaterialOrder do
        ctx.p.Materials[key] = math.clamp(ctx.p.Materials[key] + n, 0, 9999)
    end
end
function commands.cleargear(ctx) Gear.setup(ctx.p) end
function commands.house(ctx, _, n)
    ctx.p.Nest.Capacity = math.clamp(n, 1, #Config.HousePrices + 1)
    ctx.world.prices(ctx.p)
end
function commands.dummy(ctx, _, n)
    ctx.p.Nest.DummyLevel = math.clamp(n, 1, #Config.DummyGains)
    ctx.world.prices(ctx.p)
end
function commands.stage(ctx, _, n) ctx.p.StagesCleared = math.clamp(n, 0, #ctx.world.stages) end
-- Inside a private arena this hits the arena boss instead.
function commands.bosshp(ctx, _, n)
    local arena = ctx.world.arenas[ctx.id]
    local st = arena and arena.index == n and arena or ctx.world.stages[n]
    if not st then return "BAD_REQUEST" end
    if st.boss.Status ~= "Alive" then return "BOSS_INACTIVE" end
    st.boss.HP = 1
end
function commands.bossrespawn(ctx, _, n)
    local st = ctx.world.stages[n]
    if not st then return "BAD_REQUEST" end
    if st.egg then ctx.world:finishEgg(st.egg.Id) end
    ctx.world:spawnBoss(st)
end
function commands.tp(ctx, arg)
    ctx.world:leaveArena(ctx.id)
    local world, up, flat = ctx.world, Vector3.new(0, 4, 0), Vector3.new(1, 0, 1)
    if arg == "lobby" then return ctx.teleport(up + Vector3.new(0, 0, 14), up) end
    if arg == "home" then
        local pen = world.pens[ctx.t.slot]
        local nest = pen.Position * flat + up
        return ctx.teleport(nest + (pen.Outward or Vector3.zAxis) * 22, nest)
    end
    local n = arg == "boss1" and 1 or arg == "boss2" and 2
    local st = n and world.stages[n]
    if not st then return "BAD_REQUEST" end
    if ctx.p.StagesCleared < n - 1 then return "STAGE_LOCKED" end
    return ctx.teleport(st.center + Vector3.new(0, 4, 27), st.center + up)
end
function commands.reset(ctx)
    local p = ctx.p
    if p.CarriedEggId then return "CARRYING" end
    p.Coins, p.Food, p.StagesCleared = 0, 0, 0
    p.Nest.Capacity, p.Nest.DummyLevel = 1, 1
    table.clear(p.Nest.Eggs)
    ctx.world.updateNest(p.Nest)
    ctx.world.prices(p)
    Charms.setup(p)
    Gear.setup(p)
end

-- teleport(position, lookAt) is supplied by the host and returns a result code.
function Admin.run(world, id, now, teleport, op, arg, n)
    if not Config.DevUsers[id] then return "NOT_ADMIN" end
    local p, command = world.players[id], commands[op]
    if not p then return "NOT_READY" end
    if not command then return "BAD_REQUEST" end
    local code = command({ world = world, id = id, now = now, p = p, t = world.timers[id], teleport = teleport }, arg, n)
    if code and code ~= "OK" then return code end
    world:markChanged()
    return "OK"
end
return table.freeze(Admin)
