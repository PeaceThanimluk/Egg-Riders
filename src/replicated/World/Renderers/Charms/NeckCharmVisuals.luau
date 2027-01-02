-- The neck charm each rider wears: a pendant on a cord, resting on the chest.
-- Welded to the character on each client from Snapshot.Riders, so it follows every animation, hides in
-- first person and goes away with the character.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local modulesRoot = script.Parent.Parent.Parent.Parent
local Models = require(modulesRoot:WaitForChild("Models"):WaitForChild("Props"):WaitForChild("CharmModels"))
local FX = require(modulesRoot:WaitForChild("FX"):WaitForChild("AttackFX"))
local CharmFX = require(modulesRoot:WaitForChild("FX"):WaitForChild("CharmFX"))
local Sfx = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("Sfx"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Catalog"):WaitForChild("CharmCatalog"))
local Necks = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles

local SIZE = .54 -- against the pendant on the shop shelf
local NEAR = 140 -- pendants further from the camera than this stay still
local FANFARE = { Epic = true, Legendary = true, Mythic = true } -- these ring when they are put on
local METAL = { Rare = true, Epic = true, Legendary = true, Mythic = true } -- a chain with beads instead of a leather cord

local worn = {} -- [UserId] = { id, fresh, tryAt, torso, weld, rest, x, z, wx, wz, velocity, fx }
local synced = false

local function piece(shape, name, size, at, color)
    local p = Instance.new("Part")
    p.Name, p.Shape, p.Size, p.CFrame = name, shape, size, at
    p.Color, p.Material = Color3.fromHex(color), Enum.Material.SmoothPlastic
    p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
    return p
end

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
    local model = Models.build(n.id)
    model.Name = "NeckCharm"
    model:ScaleTo(SIZE)
    -- Round charms hang further out, so they are not half inside the chest.
    local depth = math.min(model:GetExtentsSize().Z / 2, .45)
    local rest = cf(0, half.Y * .34, -half.Z - .02 - depth * .8)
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
    local metal = METAL[item.Rarity]
    for i, from in loop do
        local to = loop[i % #loop + 1]
        local cord = piece(Enum.PartType.Cylinder, "Cord", V((to - from).Magnitude, .1, .1),
            torso.CFrame * CFrame.lookAt((from + to) / 2, to) * rot(0, math.pi / 2, 0), tone.cord)
        cord.Reflectance = metal and .2 or 0
        hang(torso, cord)
        cord.Parent = model
        -- A ball in every bend keeps the cord round there; metal ones carry beads down the chest too.
        local beads = { { from, metal and .17 or .1, tone.cord } }
        if metal and (i == 3 or i == 4) then
            table.insert(beads, { from:Lerp(to, .36), .19, tone.accent })
            table.insert(beads, { from:Lerp(to, .68), .19, tone.accent })
        end
        for _, bead in beads do
            local p = piece(Enum.PartType.Ball, "Bead", Vector3.one * bead[2], torso.CFrame * cf(bead[1]), bead[3])
            hang(torso, p)
            p.Parent = model
        end
    end
    n.fx = CharmFX.attach(model, bail, torso, item, hang)
    n.torso, n.rest, n.weld = torso, rest, hang(torso, bail)
    n.x, n.z, n.wx, n.wz, n.velocity = 0, 0, 0, 0, Vector3.zero
    model.Parent = character
    if n.fresh then
        n.fresh = false
        FX.poof((torso.CFrame * rest).Position, Color3.fromHex(tone.accent))
        n.fx.burst()
        Sfx.at(torso.Position, "pop", 1.35, .45)
        if FANFARE[item.Rarity] then Sfx.chime(torso.Position, .28, 1.1) end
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
    local now = os.clock()
    local beat = now * 9
    for userId, n in worn do
        if not n.weld or not n.weld.Parent or not n.torso:IsDescendantOf(workspace) then
            -- No character yet, a new one after a respawn, or one that streamed out.
            if os.clock() >= n.tryAt then
                n.tryAt = os.clock() + .4
                local who = Players:GetPlayerByUserId(userId)
                if who and who.Character and who.Character:IsDescendantOf(workspace) then attach(n, who.Character) end
            end
        elseif camera and (camera.CFrame.Position - n.torso.Position).Magnitude < NEAR then
            n.fx.step(now, (camera.CFrame.Position - n.torso.Position).Magnitude < 2.6)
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
