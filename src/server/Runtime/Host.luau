local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Names = require(Shared.Net.NetworkNames)
local placement = require(Shared.Math.TrainingPlacement)
local Core = script.Parent.Parent
local Config = require(Core.Data.Phase1Config)
local BossData = require(Core.Data.BossData)
local Game = require(Core.World.Phase1)
local Pets = require(Core.Features.Pets.Pets)
local Guard = require(Core.Network.Guard)
local Admin = require(Core.Features.Admin.Admin)
local NestStore = require(Core.Persistence.NestStore)
local TutorialService = require(Core.Features.Tutorial.TutorialService)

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
        local spawnPos = eCF and basePos - dir * 8 or basePos
        local spawnCF = CFrame.lookAt(spawnPos, spawnPos + dir)
        pens[i] = { Target=target, Outward=outward, SpawnCFrame=spawnCF, Id = pen.Name, Position = pen.NestSite:GetPivot().Position, Bounds = bounds, Size = size }
    end
    local centers, gates = {}, {}
    for i in BossData.Stages do
        centers[i] = workspace.RunwayValley.Stages:FindFirstChild(string.format("Stage_%02d", i)):GetBoundingBox().Position
        gates[i] = workspace.RunwayValley.BossGates:FindFirstChild(string.format("Gate_%02d", i)):GetAttribute("GateZ")
    end
    local stageSites = {}
    local map = workspace:FindFirstChild("Map")
    local function readEggSites(decorName)
        local decor = map and map:FindFirstChild(decorName)
        local folder = decor and decor:FindFirstChild("EggSpawnSites")
        if not folder then return nil end
        local found = {}
        for _, site in folder:GetChildren() do
            local slot, pos = site:GetAttribute("SlotIndex"), site:GetAttribute("CenterPos")
            if type(slot) == "number" and slot%1 == 0 and slot >= 1 and slot <= 6 and typeof(pos) == "Vector3" then
                found[slot] = pos
            end
        end
        return next(found) ~= nil and found or nil
    end
    stageSites[1] = readEggSites("ForestDecor")
    stageSites[2] = readEggSites("DesertDecor")
    return pens, centers, gates, stageSites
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
    local pens, centers, gates, sites = readMap()
    local rng = Random.new()
    local world = Game.new(pens, centers, function(limit) return rng:NextInteger(1,limit) end, nil, sites)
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
            client.jumpPower, client.jumpHeight = hum.JumpPower, hum.JumpHeight
            client.lockedTraining = false
            client.last, client.budget = root.Position, 12
        end
        local pet = Pets.find(p, p.MountedPetId)
        local speed = pet and pet.Speed or client.walk
        if p.Training ~= nil then
            if hum.WalkSpeed ~= 0 then hum.WalkSpeed = 0 end
            if hum.JumpPower ~= 0 then hum.JumpPower = 0 end
            if hum.JumpHeight ~= 0 then hum.JumpHeight = 0 end
            client.lockedTraining = true
        elseif client.lockedTraining then
            client.lockedTraining = false
            hum.WalkSpeed = speed
            hum.JumpPower = client.jumpPower
            hum.JumpHeight = client.jumpHeight
        elseif pet or client.riding then
            if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
        end
        client.riding = pet ~= nil
        local pos = root.Position
        if not (pos.Magnitude < 10000 and pos.Y > -8) then
            world:resetRider(id, client.last, now)
            return nil
        end
        -- The gate doors are local visuals, so the server owns the actual lock.
        -- Defeating each stage boss unlocks that stage's exit gate.
        local blocked, gateZ = world:blockedGate(id, pos.Z, gates)
        if blocked then
            local back = Vector3.new(math.clamp(pos.X, -9, 10), 4, gateZ + 14)
            world:resetRider(id, back, now)
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = CFrame.new(back) * root.CFrame.Rotation
            client.last, client.at, client.budget = back, now, 12
            return nil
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

    -- Never use production data in Studio, even with Studio API access enabled.
    local db = not RunService:IsStudio() and game:GetService("DataStoreService"):GetDataStore("EggRiders_Nest_v1")
    local closing, pending = false, 0
    local function saveNest(c, release)
        if not c.store or c.releasing then return end
        if release then c.releasing = true end
        pending += 1
        task.spawn(function()
            while c.saving do task.wait() end
            c.saving = true
            local saved = false
            for attempt=1,3 do
                if NestStore.save(c.store, c.nest, clock(), release) then saved=true break end
                if attempt<3 then task.wait(attempt) end
            end
            if not saved then warn("Nest save failed", c.player.UserId) end
            c.saving = false
            pending -= 1
        end)
    end
    if db then
        game:BindToClose(function()
            closing = true
            for _, c in clients do saveNest(c,true) end
            while pending>0 do task.wait() end
        end)
    end

    local function attach(player)
        if connections[player] then return end
        local loading = false
        local function ready()
            if player.Parent ~= Players or clients[player.UserId] then return end
            if player.Presence ~= Enum.PlayerPresence.Connected then return end
            if loading or closing then return end
            loading = true
            local handle
            if db then
                pending += 1
                local token = game:GetService("HttpService"):GenerateGUID(false)
                for attempt=1,4 do
                    handle = NestStore.open(db, player.UserId, token, clock())
                    if handle or closing or player.Parent ~= Players then break end
                    if attempt<4 then task.wait(attempt) end
                end
                pending -= 1
                if not handle then
                    if player.Parent==Players then player:Kick("Could not safely load your nest. Please rejoin.") end
                    return
                end
                if closing or player.Parent~=Players or not connections[player] then
                    saveNest({store=handle, nest=handle.initial, player=player},true)
                    return
                end
            end
            local p = world:join(player.UserId, clock())
            if not p then
                if handle then saveNest({store=handle, nest=handle.initial, player=player},true) end
                player:Kick("All seven pens are occupied.")
                return
            end
            if handle then
                p.Nest.Capacity, p.Nest.Eggs = handle.initial.Capacity, handle.initial.Eggs
                world.updateNest(p.Nest)
                world.prices(p)
            end
            TutorialService.initPlayer(player.UserId, false)
            local c = {player = player, queryAt = 0, store=handle, nest=p.Nest, saveAt=clock()+40}
            clients[player.UserId] = c
            local spawn = pens[world.timers[player.UserId].slot].SpawnCFrame
            local function atHome(char)
                task.defer(function()
                    local root = char:WaitForChild("HumanoidRootPart", 10)
                    if not root or player.Character ~= char or clients[player.UserId] ~= c then return end
                    if not char.Parent then
                        local deadline = clock() + 5
                        repeat task.wait() until char.Parent or player.Character ~= char or clock() >= deadline
                    end
                    if clients[player.UserId] ~= c or player.Character ~= char or not root:IsDescendantOf(workspace) then return end
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health <= 0 then return end
                    root.CFrame = spawn
                    root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
                    c.last, c.at, c.budget = spawn.Position, clock(), 12
                end)
            end
            c.added = player.CharacterAdded:Connect(atHome)
            if player.Character then atHome(player.Character) end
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
            saveNest(c, true)
            world:leave(id, c.last, clock())
            TutorialService.removePlayer(id)
            clients[id] = nil
        end
        if connections[player] then connections[player]:Disconnect() end
        connections[player] = nil
        guard:forget(id)
    end)
    for _, player in Players:GetPlayers() do task.spawn(attach,player) end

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
            if closing then return end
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
                        if action=="PlaceEgg" or action=="HatchEgg" or action=="GrowAllEggs" or action=="UpgradeHouse" or action=="AdminCommand" then
                            c.saveAt = math.min(c.saveAt, now+5)
                        end
                        local session = world.players[id].Training
                        if (action == "TrainPet" or action == "TrainManual") and session then
                            local root = player.Character.HumanoidRootPart
                            local hum = player.Character:FindFirstChildOfClass("Humanoid")
                            local spot = session.Spot + Vector3.new(0, 3, 0)
                            root.AssemblyLinearVelocity = Vector3.zero
                            root.AssemblyAngularVelocity = Vector3.zero
                            root.CFrame = CFrame.lookAt(spot, session.Target + Vector3.new(0,3,0))
                            if hum then
                                hum.WalkSpeed = 0
                                hum.JumpPower = 0
                                hum.JumpHeight = 0
                                c.lockedTraining = true
                            end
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
            if c.store and now>=c.saveAt and not c.saving then
                c.saveAt = now+40
                saveNest(c,false)
            end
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

