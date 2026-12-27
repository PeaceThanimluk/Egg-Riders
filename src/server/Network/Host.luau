local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Names = require(Shared.NetworkNames)
local placement = require(Shared.TrainingPlacement)
local Core = script.Parent.Parent
local Config = require(Core.Data.Phase1Config)
local BossData = require(Core.Data.BossData)
local Game = require(Core.Services.Phase1)
local Pets = require(Core.Services.Pets)
local Guard = require(script.Parent.Guard)
local Admin = require(Core.Services.Admin)
local TutorialService = require(Core.Services.Tutorial.TutorialService)
local UpgradeSigns = require(Core.Services.UpgradeSigns)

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
        local ent = pen:FindFirstChild("Entrance")
        local eCF = ent and (ent:IsA("Model") and ent:GetBoundingBox() or (ent:IsA("BasePart") and ent.CFrame))
        local dir = outward or Vector3.zAxis
        local basePos = eCF and Vector3.new(eCF.Position.X, 4, eCF.Position.Z) or Vector3.new(pen.NestSite:GetPivot().Position.X, 4, pen.NestSite:GetPivot().Position.Z)
        local spawnPos = basePos + dir * 12
        local spawnCF = CFrame.lookAt(spawnPos, spawnPos + dir)
        pens[i] = { Target=target, Outward=outward, SpawnCFrame=spawnCF, Id = pen.Name, Position = pen.NestSite:GetPivot().Position, Bounds = bounds, Size = size }
    end
    local centers, gates = {}, {}
    for i in BossData.Stages do
        centers[i] = workspace.RunwayValley.Stages:FindFirstChild(string.format("Stage_%02d", i)):GetBoundingBox().Position
        gates[i] = workspace.RunwayValley.BossGates:FindFirstChild(string.format("Gate_%02d", i)):GetAttribute("GateZ")
    end
    return pens, centers, gates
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
    local pens, centers, gates = readMap()
    local signs = UpgradeSigns.build(pens)
    local rng = Random.new()
    local world = Game.new(pens, centers, function(limit) return rng:NextInteger(1,limit) end)
    local guard, connections, clients = Guard.new(), {}, {}
    local folder = Instance.new("Folder")
    folder.Name = Names.FolderName
    local state = create(folder, "RemoteEvent", Names.Events.ServerToClient.StateChanged)
    local result = create(folder, "RemoteEvent", Names.Events.ServerToClient.ActionResult)
    local query = create(folder, "RemoteFunction", Names.Functions.ClientToServer.GetSnapshot)
    local function snapshot(id, now)
        local s = world:snapshot(id, now)
        s.Version = Names.Version
        if s.Player then
            s.Player.Tutorial = TutorialService.getClientState(id)
        end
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
            world:resetRider(id, client.last, now)
            client.hum = nil
            return nil
        end
        if hum ~= client.hum then
            world:resetRider(id, client.last, now)
            client.hum, client.walk, client.at = hum, hum.WalkSpeed, now
            client.last, client.budget = root.Position, 12
        end
        local pet = Pets.find(p, p.MountedPetId)
        local speed = pet and pet.Speed or client.walk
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
            world:resetRider(id, client.last, now)
            client.budget = math.min(allowance, 24)
            if client.last then root.CFrame = CFrame.new(client.last) * root.CFrame.Rotation end
            return nil
        end
        client.budget = math.min(12, allowance - distance)
        client.last = pos
        return pos
    end

    local function attach(player)
        if connections[player] then return end
        local function ready()
            if player.Parent ~= Players or clients[player.UserId] then return end
            if player.Presence ~= Enum.PlayerPresence.Connected then return end
            local p = world:join(player.UserId, clock())
            if not p then player:Kick("All seven pens are occupied.") return end
            signs.show(p.PenId)
            TutorialService.initPlayer(player.UserId, false)
            local c = {player = player, queryAt = 0}
            clients[player.UserId] = c
            local slot = world.timers[player.UserId].slot
            local spawnCF = pens[slot] and pens[slot].SpawnCFrame
            local function placeAtPaddock(char)
                if not spawnCF or not char then return end
                task.spawn(function()
                    local root = char:WaitForChild("HumanoidRootPart", 5)
                    if not root or not root:IsA("BasePart") or char.Parent == nil or clients[player.UserId] ~= c then return end
                    task.wait()
                    if not root.Parent or clients[player.UserId] ~= c then return end
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    root.CFrame = spawnCF
                    c.last, c.at, c.budget = spawnCF.Position, clock(), 24
                end)
            end
            c.added = player.CharacterAdded:Connect(placeAtPaddock)
            if player.Character then placeAtPaddock(player.Character) end
            c.removing = player.CharacterRemoving:Connect(function()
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
            if c.added then c.added:Disconnect() end
            c.removing:Disconnect()
            signs.hide(world.players[id].PenId)
            world:leave(id, c.last, clock())
            TutorialService.removePlayer(id)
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
                            local root = track(c, now) and player.Character:FindFirstChild("HumanoidRootPart")
                            if not root then return "NO_CHARACTER" end
                            root.AssemblyLinearVelocity = Vector3.zero
                            root.CFrame = CFrame.lookAt(spot, look)
                            c.last, c.at, c.budget = spot, now, 24
                            return "OK"
                        end, ...)
                        if code == "OK" then print("[Admin]", player.Name, ...) end
                    elseif action == "ChooseStarterPet" then
                        code = TutorialService.chooseStarterPet(world, id, ...)
                    else
                        code, coinsEarned, foodEarned = world:command(id, action, now, position, ...)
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

