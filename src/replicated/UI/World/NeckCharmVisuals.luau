-- The neck charm each rider wears: a pendant on a cord, resting on the chest.
-- Welded to the character on each client from Snapshot.Riders, so it follows every animation, hides in
-- first person and goes away with the character.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ui = script.Parent.Parent
local Models = require(ui:WaitForChild("Models"):WaitForChild("CharmModels"))
local FX = require(ui:WaitForChild("FX"):WaitForChild("AttackFX"))
local Sfx = require(ui:WaitForChild("Core"):WaitForChild("Sfx"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CharmCatalog"))
local Necks = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles

local SIZE = .5 -- against the pendant on the shop shelf
local NEAR = 140 -- pendants further from the camera than this stay still
local SPARKLES = { Epic = 3, Legendary = 5, Mythic = 9 } -- per second

local worn = {} -- [UserId] = { id, fresh, tryAt, torso, weld, rest, x, z, wx, wz, velocity }
local synced = false

-- Welds a part where it is.
local function hang(to, part)
    local w = Instance.new("Weld")
    w.Part0, w.Part1, w.C0 = to, part, to.CFrame:ToObjectSpace(part.CFrame)
    w.Parent = part
    part.Anchored, part.Massless = false, true
    return w
end

local function attach(n, character)
    local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    local item = Catalog.get(n.id)
    if not item or not torso or not torso:IsA("BasePart") then return end
    local tone = Models.Rarity[item.Rarity]
    local half = torso.Size / 2
    local rest = cf(0, half.Y * .34, -half.Z - .13)
    local model = Models.build(n.id)
    model.Name = "NeckCharm"
    model:ScaleTo(SIZE)
    model:PivotTo(torso.CFrame * rest)
    local bail = model.PrimaryPart
    for _, p in model:GetChildren() do
        if p ~= bail then hang(bail, p) end
    end
    -- A loop around the neck: over the shoulders, down the chest to the bail.
    local x = math.min(.52, half.X * .5)
    local loop = {
        V(-x * .7, half.Y + .02, half.Z * .5), V(-x, half.Y + .04, -half.Z * .35), V(-x * .84, half.Y - .16, -half.Z - .05), rest.Position,
        V(x * .84, half.Y - .16, -half.Z - .05), V(x, half.Y + .04, -half.Z * .35), V(x * .7, half.Y + .02, half.Z * .5),
    }
    for i, from in loop do
        local to = loop[i % #loop + 1]
        local cord = Instance.new("Part")
        cord.Name, cord.Size = "Cord", V(.1, .1, (to - from).Magnitude + .05)
        cord.Color, cord.Material = Color3.fromHex(tone.cord), Enum.Material.SmoothPlastic
        cord.CanCollide, cord.CanQuery, cord.CanTouch, cord.CastShadow = false, false, false, false
        cord.CFrame = torso.CFrame * CFrame.lookAt((from + to) / 2, to)
        hang(torso, cord)
        cord.Parent = model
    end
    if SPARKLES[item.Rarity] then
        local spark = Instance.new("ParticleEmitter")
        spark.Texture, spark.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex(tone.accent))
        spark.Size, spark.Lifetime = NumberSequence.new(.22, 0), NumberRange.new(.4, .8)
        spark.Rate, spark.Speed, spark.SpreadAngle, spark.LightEmission = SPARKLES[item.Rarity], NumberRange.new(.6, 1.6), Vector2.new(180, 180), 1
        spark.Parent = bail
    end
    n.torso, n.rest, n.weld = torso, rest, hang(torso, bail)
    n.x, n.z, n.wx, n.wz, n.velocity = 0, 0, 0, 0, Vector3.zero
    model.Parent = character
    if n.fresh then
        n.fresh = false
        FX.poof((torso.CFrame * rest).Position, Color3.fromHex(tone.accent))
        Sfx.at(torso.Position, "pop", 1.35, .45)
    end
end

local function drop(n)
    if n.weld and n.weld.Parent then n.weld.Parent.Parent:Destroy() end -- weld -> bail -> model
end

-- riders: Snapshot.Riders. A charm put on later pops in; the ones worn at join are simply there.
function Necks.sync(riders)
    local here = {}
    for _, rider in riders or {} do
        here[rider.UserId] = true
        local n = worn[rider.UserId]
        if (n and n.id) ~= rider.NeckCharm then
            if n then drop(n) end
            worn[rider.UserId] = rider.NeckCharm and { id = rider.NeckCharm, fresh = synced, tryAt = 0 } or nil
        end
    end
    for userId, n in worn do
        if not here[userId] then
            drop(n)
            worn[userId] = nil
        end
    end
    synced = true
end

RunService.Heartbeat:Connect(function(dt)
    dt = math.min(dt, 1 / 30)
    local camera = workspace.CurrentCamera
    local beat = os.clock() * 9
    for userId, n in worn do
        if not n.weld or not n.weld.Parent or not n.torso:IsDescendantOf(workspace) then
            -- No character yet, a new one after a respawn, or one that streamed out.
            if os.clock() >= n.tryAt then
                n.tryAt = os.clock() + .4
                local who = Players:GetPlayerByUserId(userId)
                if who and who.Character and who.Character:IsDescendantOf(workspace) then attach(n, who.Character) end
            end
        elseif camera and (camera.CFrame.Position - n.torso.Position).Magnitude < NEAR then
            -- Two damped springs: out from the chest, and side to side. The pendant lags behind the body.
            local v = n.torso.CFrame:VectorToObjectSpace(n.torso.AssemblyLinearVelocity)
            local push = v - n.velocity
            n.velocity = v
            n.wx += (-n.x * 95 - n.wx * 7) * dt + math.clamp(push.Z * .14 + math.abs(push.Y) * .05, -3, 3)
            n.wz += (-n.z * 95 - n.wz * 7) * dt - math.clamp(push.X * .14, -3, 3)
            n.x, n.z = math.clamp(n.x + n.wx * dt, 0, .9), math.clamp(n.z + n.wz * dt, -.6, .6)
            if n.x == 0 and n.wx < 0 then n.wx = 0 end -- the chest is in the way
            local run = math.min(V(v.X, 0, v.Z).Magnitude / 16, 1)
            n.weld.C0 = n.rest * rot(n.x + math.abs(math.sin(beat)) * .14 * run, 0, n.z + math.sin(beat) * .1 * run)
        end
    end
end)

return Necks
