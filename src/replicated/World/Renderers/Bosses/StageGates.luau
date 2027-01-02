-- Doors and barriers behind each boss. The cliffs are in the map (RunwayValley.BossGates);
-- the doors are per player, because everyone clears stages on their own. The server enforces the lock.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local modulesRoot = script.Parent.Parent.Parent.Parent
local FX = require(modulesRoot:WaitForChild("FX"):WaitForChild("AttackFX"))
local Sfx = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("Sfx"))
local Gates = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles

local function gateZ(index, fallback)
    local rv = workspace:FindFirstChild("RunwayValley")
    local gates = rv and rv:FindFirstChild("BossGates")
    local gate = gates and gates:FindFirstChild(string.format("Gate_%02d", index))
    local z = gate and gate:GetAttribute("GateZ")
    return (type(z) == "number") and z or fallback
end

local PLACES = {
    { x = .5, z = -660, wood = "8A4F2B", woodDark = "633519", iron = "FFC12E", glow = "FF3B52" },
    { x = .5, z = -984, wood = "5C6352", woodDark = "3F4638", iron = "E8B931", glow = "26F282" },
    { x = .5, z = -1308, wood = "4A3222", woodDark = "382418", iron = "9CB6CC", glow = "5AD4FF" },
    { x = .5, z = -1644, wood = "A62A24", woodDark = "6E1B18", iron = "EAB948", glow = "FF8EC2" },
}
local WIDTH, HEIGHT = 25, 24
local built, container = {}, nil

local function part(parent, name, size, frame, color, material, solid)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame, p.Color = name, size, frame, Color3.fromHex(color)
    p.Material = material or Enum.Material.Plastic
    if not material then p.FrontSurface, p.BackSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Studs end
    p.Anchored, p.CanTouch, p.CanCollide = true, false, solid == true
    p.CanQuery = solid == true
    p.Parent = parent
    return p
end

local function build(index)
    local info = PLACES[index]
    local z = gateZ(index, info.z)
    local o = cf(info.x, 0, z)
    local model = Instance.new("Model")
    model.Name = "GateDoors_" .. index
    local g = { model = model, origin = o, z = z, info = info, doors = {}, open = false }
    for _, side in { -1, 1 } do
        local leaf = Instance.new("Model")
        leaf.Name = "Leaf"
        local w = WIDTH / 2
        local center = o * cf(side * w / 2, HEIGHT / 2, 0)
        for i = 0, 3 do
            part(leaf, "Plank", V(w / 4 - .08, HEIGHT, 2), center * cf((i - 1.5) * w / 4, 0, 0), i % 2 == 0 and info.wood or info.woodDark, nil, true)
        end
        for _, y in { -8.5, 0, 8.5 } do
            part(leaf, "Iron", V(w - .2, 1.4, 2.6), center * cf(0, y, 0), info.iron, Enum.Material.Metal)
            for _, x in { -4.4, 0, 4.4 } do
                part(leaf, "Rivet", V(.8, .8, 3), center * cf(x, y, 0) * rot(0, 0, math.pi / 4), "FFF2C2", Enum.Material.Metal)
            end
        end
        leaf.WorldPivot = o * cf(side * w, 0, -1)
        leaf.Parent = model
        table.insert(g.doors, { leaf = leaf, side = side, closed = leaf.WorldPivot })
    end
    g.barrier = part(model, "Barrier", V(WIDTH, HEIGHT, .5), o * cf(0, HEIGHT / 2, 2.4), info.glow, Enum.Material.ForceField, true)
    g.barrier.Transparency = .1
    local lock = Instance.new("Model")
    lock.Name = "Lock"
    local at = o * cf(0, 11.5, 3.4)
    local body = part(lock, "Body", V(5, 4.2, 1.6), at, info.iron, Enum.Material.Metal)
    part(lock, "Keyhole", V(1, 1, 1.8), at * cf(0, .4, 0) * rot(0, 0, math.pi / 4), "221A30", Enum.Material.SmoothPlastic)
    part(lock, "Keyhole", V(.6, 1.6, 1.8), at * cf(0, -.7, 0), "221A30", Enum.Material.SmoothPlastic)
    for _, x in { -1.5, 1.5 } do part(lock, "Shackle", V(.8, 3, .9), at * cf(x, 3.2, 0), "DDE6F2", Enum.Material.Metal) end
    part(lock, "Shackle", V(3.8, .8, .9), at * cf(0, 4.9, 0), "DDE6F2", Enum.Material.Metal)
    lock.PrimaryPart = body
    lock.Parent = model
    g.lock, g.lockAt = lock, at
    part(lock, "BoardTrim", V(21.4, 4, .6), o * cf(0, 5.4, 3.2), info.iron, Enum.Material.Metal)
    local board = part(lock, "Board", V(20.6, 3.2, .8), o * cf(0, 5.4, 3.3), "2A2140", Enum.Material.SmoothPlastic)
    local bb = Instance.new("SurfaceGui")
    bb.Face, bb.LightInfluence = Enum.NormalId.Back, 0
    bb.SizingMode, bb.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
    bb.Parent = board
    local t = Instance.new("TextLabel")
    t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
    t.Font, t.TextColor3 = Enum.Font.FredokaOne, Color3.new(1, 1, 1)
    t.Parent = bb
    local s = Instance.new("UIStroke") s.Thickness, s.Color = 3, Color3.fromRGB(26, 20, 38) s.Parent = t
    g.label = t
    model.Parent = container
    built[index] = g
    return g
end

local function swing(g, k)
    for _, d in g.doors do
        d.leaf:PivotTo(d.closed * rot(0, d.side * -math.rad(104) * k, 0))
    end
end

local function release(g)
    g.barrier.CanCollide = false
    for _, d in g.doors do
        for _, p in d.leaf:GetChildren() do p.CanCollide = false p.CanQuery = false end
    end
end

local function openGate(g, instant)
    g.open = true
    release(g)
    if instant then
        g.barrier.Transparency = 1
        if g.lock and g.lock.Parent then g.lock:Destroy() end
        swing(g, 1)
        return
    end
    task.spawn(function()
        local color = Color3.fromHex(g.info.iron)
        for i = 1, 5 do
            if not g.model.Parent then return end
            Sfx.at(g.lockAt.Position, "crack", .8 + i * .12, .6, 260)
            if g.lock and g.lock.Parent then
                g.lock:PivotTo(g.lockAt * rot(0, 0, (i % 2 == 0 and 1 or -1) * .16))
            end
            task.wait(.11)
        end
        if not g.model.Parent then return end
        FX.explode(g.lockAt.Position, color, 2.2)
        if g.lock and g.lock.Parent then g.lock:Destroy() end
        TweenService:Create(g.barrier, TweenInfo.new(.7), { Transparency = 1 }):Play()
        task.wait(.35)
        if not g.model.Parent then return end
        Sfx.at(g.lockAt.Position, "gate", .55, .8, 260)
        local start = os.clock()
        repeat
            if not g.model.Parent then return end
            local x = math.clamp((os.clock() - start) / 1.7, 0, 1)
            swing(g, 1 - (1 - x) ^ 3)
            RunService.RenderStepped:Wait()
        until x >= 1
        if not g.model.Parent then return end
        for _, side in { -1, 1 } do FX.explode((g.origin * cf(side * 9, 5, 8)).Position, color, 1.3) end
        Sfx.play("win", 1, .5)
    end)
end

function Gates.setup(parent) container = parent end

-- cleared: stages this player has beaten. stageCount: stages that exist, so the last gate stays shut.
function Gates.sync(cleared, stageCount, ready)
    for index = 1, math.min(#PLACES, stageCount) do
        local info = PLACES[index]
        local wantZ = gateZ(index, info.z)
        local old = built[index]
        local zChanged = old ~= nil and math.abs((old.z or info.z) - wantZ) > 0.5
        if old and ((old.open and cleared < index) or zChanged) then
            old.model:Destroy()
            built[index] = nil
            old = nil
        end
        local fresh = old == nil
        local g = built[index] or build(index)
        if not g.open then
            g.label.Text = string.format("DEFEAT THE STAGE %02d BOSS", index)
        end
        if not g.open and cleared >= index then openGate(g, fresh or not ready) end
    end
end

local lastZCheck = 0
RunService.RenderStepped:Connect(function()
    local t = os.clock()
    local checkStreamed = (t - lastZCheck) >= 1.0
    if checkStreamed then lastZCheck = t end
    for index, g in built do
        if checkStreamed then
            local info = PLACES[index]
            local wantZ = info and gateZ(index, info.z)
            if wantZ and math.abs((g.z or info.z) - wantZ) > 0.5 then
                local wasOpen = g.open
                local labelText = g.label and g.label.Text or ""
                g.model:Destroy()
                built[index] = nil
                local rebuilt = build(index)
                if rebuilt.label then rebuilt.label.Text = labelText end
                if wasOpen then openGate(rebuilt, true) end
                continue
            end
        end
        if not g.open then g.barrier.Transparency = .12 + math.sin(t * 2.2) * .1 end
    end
end)

return Gates
