local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Names = require(Shared.NetworkNames)
local placement = require(Shared.TrainingPlacement)
local Core = script.Parent.Parent
local Config = require(Core.Data.Phase1Config)
local Game = require(Core.Services.Phase1)
local Pets = require(Core.Services.Pets)
local Guard = require(script.Parent.Guard)
local Admin = require(Core.Services.Admin)
local ArenaMap = require(Core.Services.ArenaMap)

local Host = {}
local function clock()
    return workspace:GetServerTimeNow()
end

local function readMap()
    local pens = {}
    local paddocks = workspace.HollowLobby.Paddocks
    for i = 1, Config.MaxPlayers do
        local pen = paddocks:FindFirstChild(string.format("Pen_%02d", i))
        assert(pen and pen:FindFirstChild("NestSite"), "Missing Pen/NestSite " .. i)
        local bounds,size = pen.Fence:GetBoundingBox()
        local target,outward=placement(pen.Name)
        pens[i] = { Target=target, Outward=outward, Id = pen.Name, Position = pen.NestSite:GetPivot().Position, Bounds = bounds, Size = size }
    end
    local centers, gates = {}, {}
    for i in Config.Stages do
        centers[i] = workspace.RunwayValley.Stages:FindFirstChild(string.format("Stage_%02d", i)):GetBoundingBox().Position
        gates[i] = workspace.RunwayValley.BossGates:FindFirstChild(string.format("Gate_%02d", i)):GetAttribute("GateZ")
    end
    -- The woven nests around the first boss, in SlotIndex order. No folder, no plain eggs.
    local nests = {}
    local map = workspace:FindFirstChild("Map")
    local decor = map and map:FindFirstChild("ForestDecor")
    local sites = decor and decor:FindFirstChild("EggSpawnSites")
    if sites then
        local list = sites:GetChildren()
        table.sort(list, function(a, b) return (a:GetAttribute("SlotIndex") or 0) < (b:GetAttribute("SlotIndex") or 0) end)
        nests[1] = {}
        for _, site in list do
            local spot = site:GetAttribute("CenterPos")
            if typeof(spot) ~= "Vector3" and site:IsA("PVInstance") then spot = site:GetPivot().Position * Vector3.new(1, 0, 1) end
            if typeof(spot) == "Vector3" then table.insert(nests[1], spot) end
        end
    end
    return pens, centers, gates, nests
end

local function create(folder, className, name)
    assert(not folder:FindFirstChild(name), "Duplicate Phase 1 remote: " .. name)
    local remote = Instance.new(className)
    remote.Name = name
    remote.Parent = folder
    return remote
end

function Host.start()
    assert(not Shared:FindFirstChild(Names.FolderName), "Shared.Remotes is already in use")
    local pens, centers, gates, nests = readMap()
    local rng = Random.new()
    local world = Game.new(pens, centers, function(limit) return rng:NextInteger(1,limit) end, nil,
        { nests = nests, arenas = ArenaMap.build(Config.MaxPlayers) })
    local guard, connections, clients = Guard.new(), {}, {}
    world.hitOnFoot = function(id, amount)
        local c = clients[id]
        local hum = c and c.hum
        if hum and hum.Parent == c.player.Character and hum.Health > 0 then
            hum:TakeDamage(amount)
        end
    end
    local folder = Instance.new("Folder")
    folder.Name = Names.FolderName
    local state = create(folder, "RemoteEvent", Names.Events.ServerToClient.StateChanged)
    local result = create(folder, "RemoteEvent", Names.Events.ServerToClient.ActionResult)
    local query = create(folder, "RemoteFunction", Names.Functions.ClientToServer.GetSnapshot)
    local function snapshot(id, now)
        local s = world:snapshot(id, now)
        s.Version = Names.Version
        return s
    end

    local function track(client, now)
        local char = client.player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local id = client.player.UserId
        local p = world.players[id]
        if not p then return nil end
        if not hum or not root or hum.Health <= 0 or char.Parent == nil then
            world:leaveArena(id)
            world:resetRider(id, client.last, now)
            client.hum = nil
            return nil
        end
        if hum ~= client.hum then
            world:leaveArena(id)
            world:resetRider(id, client.last, now)
            client.hum, client.walk, client.at = hum, hum.WalkSpeed, now
            client.last, client.budget = root.Position, 12
        end
        local pet = Pets.find(p, p.MountedPetId)
        local speed = pet and pet.Speed or client.walk
        if now < (p.StunUntil or 0) then
            if not client.stun or client.stun.hum ~= hum then
                client.stun = { hum = hum, power = hum.JumpPower, height = hum.JumpHeight, at = client.last }
            end
            local lock = client.stun.at
            hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
            hum.Jump = false
            speed = 0
            -- Keep gravity working even when the slam catches a jumping rider.
            local drift = (root.Position - lock) * Vector3.new(1,0,1)
            if drift.Magnitude > 0.15 then root.CFrame = root.CFrame - drift end
            root.AssemblyLinearVelocity *= Vector3.new(0,1,0)
        elseif client.stun then
            if client.stun.hum == hum then
                hum.JumpPower, hum.JumpHeight = client.stun.power, client.stun.height
                hum.WalkSpeed = speed
            end
            client.stun = nil
        end
        if pet or client.riding then
            if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
        end
        client.riding = pet ~= nil
        local pos = root.Position
        if not (pos.Magnitude < 10000 and pos.Y > -8) then
            world:resetRider(id, client.last, now)
            return nil
        end
        -- The gate doors are local visuals, so the server owns the actual lock.
        -- The last gate has nothing built behind it yet and never opens.
        for i, gateZ in gates do
            if pos.Z < gateZ - 4 and (i == #gates or p.StagesCleared < i) then
                local back = Vector3.new(math.clamp(pos.X, -9, 10), 4, gateZ + 14)
                world:resetRider(id, back, now)
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = CFrame.new(back) * root.CFrame.Rotation
                client.last, client.at, client.budget = back, now, 12
                return nil
            end
        end
        -- Server-observed travel budget; excess displacement can't trigger rewards.
        local dt = math.max(0, now - client.at)
        client.at = now
        local distance = ((pos - client.last) * Vector3.new(1,0,1)).Magnitude
        local allowance = client.budget + dt * (speed * 1.25 + 2)
        if distance > allowance then
            if now < (client.grace or 0) then
                -- An old position sent before our own teleport arrived. Not the player's fault.
                root.CFrame = CFrame.new(client.last) * root.CFrame.Rotation
                return client.last
            end
            world:resetRider(id, client.last, now)
            client.budget = math.min(allowance, 24)
            if client.last then root.CFrame = CFrame.new(client.last) * root.CFrame.Rotation end
            return nil
        end
        client.budget = math.min(12, allowance - distance)
        client.last = pos
        return pos
    end

    -- The server moved this character itself, so the travel check starts over from there.
    local function teleport(client, now, spot, look)
        local char = client.player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return "NO_CHARACTER" end
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.lookAt(spot, look)
        client.last, client.at, client.budget = spot, now, 24
        client.grace = now + 1.5
        return "OK"
    end

    local function attach(player)
        if connections[player] then return end
        local function ready()
            if player.Parent ~= Players or clients[player.UserId] then return end
            if player.Presence ~= Enum.PlayerPresence.Connected then return end
            local p = world:join(player.UserId, clock())
            if not p then player:Kick("All seven pens are occupied.") return end
            local c = {player = player, queryAt = 0}
            clients[player.UserId] = c
            c.removing = player.CharacterRemoving:Connect(function()
                world:leaveArena(player.UserId)
                world:resetRider(player.UserId, c.last, clock())
                c.hum = nil
            end)
        end
        connections[player] = player:GetPropertyChangedSignal("Presence"):Connect(ready)
        ready()
    end
    Players.PlayerAdded:Connect(attach)
    Players.PlayerRemoving:Connect(function(player)
        local id = player.UserId
        local c = clients[id]
        if c then
            c.removing:Disconnect()
            world:leave(id, c.last, clock())
            clients[id] = nil
        end
        if connections[player] then connections[player]:Disconnect() end
        connections[player] = nil
        guard:forget(id)
    end)
    for _, player in Players:GetPlayers() do attach(player) end

    query.OnServerInvoke = function(player, ...)
        local c, now = clients[player.UserId], clock()
        if not c then return nil, "NOT_READY" end
        if now < c.queryAt then return nil, "RATE_LIMIT" end
        c.queryAt = now + Config.QueryDelay
        if select("#", ...) ~= 0 then return nil, "BAD_REQUEST" end
        world:advance(now)
        return snapshot(player.UserId, now), nil
    end
    for _, action in Names.Events.ClientToServer do
        local event = create(folder, "RemoteEvent", action)
        event.OnServerEvent:Connect(function(player, request, ...)
            local id, now = player.UserId, clock()
            local c = clients[id]
            local coinsEarned, foodEarned
            local code = guard:check(id, now, action, request, ...)
            if code == "RATE_LIMIT" then
                if not c or now < (c.warnAt or 0) then return end
                c.warnAt = now + 1
            elseif code == "OK" then
                if not c then
                    code = "NOT_READY"
                else
                    world:advance(now)
                    local function position(userId)
                        local target = clients[userId]
                        return target and track(target, now)
                    end
                    if action == "AdminCommand" then
                        code = Admin.run(world, id, now, function(spot, look)
                            return track(c, now) and teleport(c, now, spot, look) or "NO_CHARACTER"
                        end, ...)
                        if code == "OK" then print("[Admin]", player.Name, ...) end
                    else
                        local away = world.arenas[id] ~= nil
                        code, coinsEarned, foodEarned = world:command(id, action, now, position, ...)
                        if code == "OK" and action == "EnterArena" then
                            -- Come back to the same place afterwards.
                            if not away then c.home = c.last end
                            local center = world.arenas[id].center
                            teleport(c, now, center + ArenaMap.Entry, center + Vector3.new(0, ArenaMap.Entry.Y, 0))
                        elseif code == "OK" and action == "LeaveArena" then
                            local spot = c.home or Vector3.new(0, 4, 14)
                            teleport(c, now, spot + Vector3.new(0, 1, 0), spot + Vector3.new(0, 1, -10))
                        end
                    end
                    if code == "OK" then
                        local session = world.players[id].Training
                        if (action == "TrainPet" or action == "TrainManual") and session then
                            local root = player.Character.HumanoidRootPart
                            local spot = session.Spot + Vector3.new(0, 3, 0)
                            root.AssemblyLinearVelocity = Vector3.zero
                            root.AssemblyAngularVelocity = Vector3.zero
                            root.CFrame = CFrame.lookAt(spot, session.Target + Vector3.new(0,3,0))
                            c.last, c.at, c.budget = spot, now, 12
                        end
                        track(c, now)
                    end
                end
            end
            result:FireClient(player, {
                RequestId = type(request) == "string" and #request <= 48 and request or "",
                Action = action, Code = code, Ok = code == "OK",
                CoinsEarned = (action == "SellPet" or action == "ClaimIndex") and code == "OK" and coinsEarned or nil,
                FoodEarned = action == "ClaimIndex" and code == "OK" and foodEarned or nil,
            })
        end)
    end

    local sent, nextTick = -1, 0
    RunService.Heartbeat:Connect(function()
        local now = clock()
        if now < nextTick then return end
        nextTick = now + 0.1
        world:advance(now)
        local spots = {}
        for id, c in clients do
            local pos = track(c, now)
            spots[id] = pos
            world:stepTraining(id, now, pos, "auto")
        end
        for _, stage in world.stages do world:stepBoss(stage, now, spots) end
        for id, arena in world.arenas do world:stepBoss(arena, now, { [id] = spots[id] }) end
        if sent == world.revision then return end
        -- The same flush may contain a public change and several private ones.
        local previous = sent
        sent = world.revision
        for id, c in clients do
            if world:needsSnapshot(id, previous) then
                state:FireClient(c.player, snapshot(id, now))
            end
        end
    end)
    folder.Parent = Shared
    return true
end

return table.freeze(Host)

