-- One house per pen. It rebuilds itself for every house level and restyles the fence and gate to match.
local RunService = game:GetService("RunService")
local modulesRoot = script.Parent.Parent.Parent.Parent
local FX = require(modulesRoot:WaitForChild("FX"):WaitForChild("AttackFX"))
local Sfx = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("Sfx"))
local House = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local container
local entries = {}
local NAMES = { "Straw Hut", "Stone Cottage", "Royal Manor", "Crystal Castle" }
local TAGS = { "E8C27A", "7CC4FF", "D49BFF", "7DF6FF" }

local M = Enum.Material
local function part(model, name, size, frame, color, material, solid)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame, p.Color = name, size, frame, Color3.fromHex(color)
    p.Material = material or M.Plastic
    if not material then
        for _, face in { "TopSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" } do p[face] = Enum.SurfaceType.Studs end
    end
    p.Anchored, p.CanTouch, p.CanCollide = true, false, solid == true
    p.CanQuery = solid == true
    p.Parent = model
    return p
end

-- Stepped gable roof, ridge along X. Front of every house is -Z.
local function gable(model, y, w, d, steps, rise, colorA, colorB, material)
    for i = 0, steps - 1 do
        part(model, "Roof", V(w - i * .5, rise, d * (1 - i / steps)), cf(0, y + rise * (i + .5), 0), i % 2 == 0 and colorA or colorB, material)
    end
    return y + rise * steps
end
-- Stepped pyramid for towers.
local function spire(model, at, w, steps, rise, colorA, colorB, material)
    for i = 0, steps - 1 do
        local s = w * (1 - i / steps)
        part(model, "Spire", V(s, rise, s), cf(at + V(0, rise * (i + .5), 0)), i % 2 == 0 and colorA or colorB, material)
    end
    return at + V(0, rise * steps, 0)
end
local function window(model, x, y, z, w, h, frame, glass)
    part(model, "Frame", V(w + .7, h + .7, .5), cf(x, y, z), frame, M.SmoothPlastic)
    part(model, "Glass", V(w, h, .7), cf(x, y, z), glass, M.Neon)
    part(model, "Bar", V(.22, h, .85), cf(x, y, z), frame, M.SmoothPlastic)
    part(model, "Bar", V(w, .22, .85), cf(x, y, z), frame, M.SmoothPlastic)
end
local function door(model, y, z, w, h, frame, wood, knob)
    part(model, "DoorFrame", V(w + 1, h + .6, .6), cf(0, y + h / 2 + .2, z), frame, M.SmoothPlastic)
    part(model, "Door", V(w, h, .8), cf(0, y + h / 2, z), wood)
    part(model, "Knob", V(.4, .4, 1.2), cf(w * .32, y + h * .45, z), knob, M.Neon)
end
local function smoke(p)
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxasset://textures/particles/smoke_main.dds"
    e.Color = ColorSequence.new(Color3.fromRGB(240, 244, 255))
    e.Size, e.Transparency = NumberSequence.new(.8, 2.6), NumberSequence.new(.55, 1)
    e.Lifetime, e.Rate, e.Speed = NumberRange.new(2, 3), 4, NumberRange.new(2, 3)
    e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(9, 9)
    e.Parent = p
end
local function sparkle(p, color, rate)
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    e.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex(color))
    e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.4, .7), NumberSequenceKeypoint.new(1, 0) })
    e.Lifetime, e.Rate, e.Speed = NumberRange.new(1, 1.8), rate, NumberRange.new(2, 5)
    e.SpreadAngle, e.LightEmission = Vector2.new(180, 180), 1
    e.Parent = p
end
local function glow(p, color, range, brightness)
    local l = Instance.new("PointLight")
    l.Color, l.Range, l.Brightness = Color3.fromHex(color), range, brightness or 1.4
    l.Parent = p
end

local BUILD = {}
BUILD[1] = function(m)
    part(m, "Floor", V(13, .8, 10.5), cf(0, .4, 0), "8A5A33", nil, true)
    part(m, "Walls", V(11, 5.4, 8.4), cf(0, 3.4, 0), "D9A868", nil, true)
    for _, x in { -5.4, 5.4 } do for _, z in { -4.1, 4.1 } do part(m, "Post", V(1.1, 6.2, 1.1), cf(x, 3.5, z), "7A4A28") end end
    local top = gable(m, 6.1, 13.4, 11.4, 5, .95, "F3CB55", "D9A636")
    part(m, "Ridge", V(12, .7, 1.4), cf(0, top + .2, 0), "B98327")
    door(m, .8, -4.2, 2.6, 4, "7A4A28", "A86B3A", "FFD257")
    window(m, 3.6, 3.7, -4.2, 1.6, 1.6, "7A4A28", "FFE9A0")
    return top + 1
end
BUILD[2] = function(m)
    part(m, "Floor", V(15, 1.2, 12), cf(0, .6, 0), "7C8798", nil, true)
    part(m, "StoneBase", V(13.2, 2.4, 10.2), cf(0, 2.2, 0), "97A3B5", nil, true)
    part(m, "Walls", V(12.4, 5.2, 9.4), cf(0, 5.8, 0), "FFF6E4", nil, true)
    for _, x in { -6.1, 6.1 } do for _, z in { -4.6, 4.6 } do part(m, "Beam", V(1, 7.6, 1), cf(x, 4.9, z), "5B6E9C") end end
    part(m, "Beam", V(12.8, .8, .8), cf(0, 8.1, -4.6), "5B6E9C")
    local top = gable(m, 8.5, 15.2, 12.6, 6, 1, "2F8DEB", "1F6BC2")
    part(m, "Ridge", V(14, .8, 1.5), cf(0, top + .2, 0), "E8F3FF")
    local ch = part(m, "Chimney", V(2, 6, 2), cf(4.4, 12.2, 1.8), "97A3B5")
    part(m, "ChimneyCap", V(2.7, .7, 2.7), cf(4.4, 15.4, 1.8), "5C6779")
    smoke(ch)
    door(m, 1.2, -5, 3, 4.8, "5B6E9C", "2F8DEB", "FFD257")
    part(m, "Step", V(5, .8, 2), cf(0, .4, -6.4), "97A3B5", nil, true)
    for _, x in { -4.2, 4.2 } do
        window(m, x, 5.6, -4.8, 2, 2.2, "5B6E9C", "FFF1A8")
        part(m, "FlowerBox", V(3.2, .8, 1), cf(x, 3.9, -5.4), "8A5A33")
        for i = -1, 1 do part(m, "Flower", V(.7, .7, .7), cf(x + i, 4.6, -5.4), ({ "FF6B8A", "FFFFFF", "FFD84A" })[i + 2], M.SmoothPlastic) end
    end
    return top + 1
end
BUILD[3] = function(m)
    part(m, "Floor", V(16, 1.4, 13), cf(0, .7, 0), "4B3A73", nil, true)
    part(m, "FloorTrim", V(16.4, .4, 13.4), cf(0, 1.3, 0), "FFC52E", M.Metal)
    part(m, "Lower", V(13.6, 6.2, 10.4), cf(0, 4.5, 0), "F1E4FF", nil, true)
    part(m, "Trim", V(14.4, .8, 11.2), cf(0, 7.9, 0), "FFC52E", M.Metal)
    part(m, "Upper", V(11.6, 5, 8.8), cf(0, 10.8, 0), "DCC4FF", nil, true)
    for _, x in { -6.6, 6.6 } do for _, z in { -5.1, 5.1 } do part(m, "Pillar", V(1.3, 6.4, 1.3), cf(x, 4.6, z), "7C3FE0") end end
    local top = gable(m, 13.3, 14, 11.6, 6, 1.1, "8A3FFC", "6A25D6")
    part(m, "Ridge", V(13, .9, 1.6), cf(0, top + .2, 0), "FFC52E", M.Metal)
    door(m, 1.4, -5.5, 3.6, 5, "FFC52E", "6A25D6", "FFF3B0")
    for i = 0, 1 do part(m, "Step", V(6 - i, .7, 2.4 - i), cf(0, .35 + i * .7, -7.4 + i * .5), "B9A2E6", nil, true) end
    for _, x in { -4.6, 4.6 } do
        window(m, x, 4.8, -5.3, 2, 2.8, "FFC52E", "FFE68A")
        part(m, "Banner", V(1.8, 4.6, .3), cf(x, 11, -4.6), "8A3FFC", M.Fabric)
        part(m, "BannerGem", V(.9, .9, .5), cf(x, 11.4, -4.65) * rot(0, 0, math.pi / 4), "FFD84A", M.Neon)
        part(m, "LampPost", V(.6, 5, .6), cf(x * 1.5, 2.5, -7.2), "3A2A5E", M.SmoothPlastic)
        glow(part(m, "Lamp", V(1.3, 1.5, 1.3), cf(x * 1.5, 5.6, -7.2), "FFE27A", M.Neon), "FFD76A", 14)
    end
    window(m, 0, 10.8, -4.5, 2.6, 2.6, "FFC52E", "FFE68A")
    local tip = spire(m, V(0, top + .4, 0), 2.4, 3, 1, "FFC52E", "FFE68A", M.Metal)
    sparkle(part(m, "Star", V(1.2, 1.2, 1.2), cf(tip + V(0, .8, 0)) * rot(0, 0, math.pi / 4), "FFF3B0", M.Neon), "FFD84A", 6)
    return top + 5
end
BUILD[4] = function(m)
    part(m, "Floor", V(17, 1.6, 13.6), cf(0, .8, 0), "1B2140", nil, true)
    part(m, "FloorGlow", V(17.3, .4, 13.9), cf(0, 1.3, 0), "45F0FF", M.Neon)
    part(m, "Keep", V(11, 12, 9), cf(0, 7.6, 0), "2B3360", nil, true)
    part(m, "KeepTrim", V(11.6, .7, 9.6), cf(0, 7.4, 0), "FFC52E", M.Metal)
    part(m, "KeepTop", V(12.4, 1.4, 10.4), cf(0, 14.2, 0), "3D4884")
    for _, x in { -5.2, -1.8, 1.8, 5.2 } do part(m, "Crenel", V(1.7, 1.8, 1.7), cf(x, 15.8, -4.2), "3D4884") part(m, "Crenel", V(1.7, 1.8, 1.7), cf(x, 15.8, 4.2), "3D4884") end
    for _, x in { -7, 7 } do
        part(m, "Turret", V(4.4, 16, 4.4), cf(x, 9, -3.4), "38427A", nil, true)
        part(m, "TurretRing", V(5, .8, 5), cf(x, 12.6, -3.4), "45F0FF", M.Neon)
        part(m, "TurretTop", V(5.4, 1.2, 5.4), cf(x, 17.4, -3.4), "FFC52E", M.Metal)
        local tip = spire(m, V(x, 18, -3.4), 5, 5, 1.2, "FFC52E", "FFE27A", M.Metal)
        glow(part(m, "Orb", V(1.3, 1.3, 1.3), cf(tip + V(0, .7, 0)) * rot(0, 0, math.pi / 4), "B9FBFF", M.Neon), "45F0FF", 16)
        window(m, x, 8, -5.7, 1.3, 3.2, "FFC52E", "7DF6FF")
        part(m, "Banner", V(2, 5, .3), cf(x * .47, 10.8, -4.7), "0FB7E8", M.Fabric)
    end
    door(m, 1.6, -4.7, 3.8, 5.6, "FFC52E", "161B36", "45F0FF")
    window(m, 0, 11, -4.6, 2, 2.6, "FFC52E", "7DF6FF")
    for i = 0, 1 do part(m, "Step", V(7 - i, .8, 2.4 - i), cf(0, .4 + i * .8, -7.4 + i * .5), "3D4884", nil, true) end
    local crystal = part(m, "Crystal", V(2.8, 5.4, 2.8), cf(0, 21.5, 0) * rot(0, math.pi / 4, 0), "7DF6FF", M.Neon)
    part(m, "CrystalRing", V(6, .35, 6), cf(0, 21.5, 0), "FFC52E", M.Metal)
    glow(crystal, "45F0FF", 34, 2.2)
    sparkle(crystal, "45F0FF", 18)
    return 26
end

-- Fence and gate colours by level. Level 1 keeps the map's own look.
local STYLES = {
    [2] = { Eaves = "2F8DEB", Band = "2F8DEB", Ridge = "E8F3FF", Rail = "C9D6EA", HoneyEdge = "FFFFFF", Cap = "2F8DEB", OakPost = "7C8798", Crossbeam = "7C8798", Trim = "E8F3FF", Peg = "E8F3FF", Lamp = "BFE4FF", Foot = "5C6779", Brace = "7C8798" },
    [3] = { Eaves = "8A3FFC", Band = "FFC52E", Ridge = "FFC52E", Rail = "DCC4FF", HoneyEdge = "FFC52E", Cap = "FFC52E", OakPost = "6A25D6", Crossbeam = "6A25D6", Trim = "FFC52E", Peg = "FFE68A", Lamp = "FFE27A", Foot = "3A2A5E", Brace = "6A25D6" },
    [4] = { Eaves = "FFC52E", Band = "45F0FF", Ridge = "45F0FF", Rail = "3D4884", HoneyEdge = "45F0FF", Cap = "FFC52E", OakPost = "2B3360", Crossbeam = "2B3360", Trim = "45F0FF", Peg = "7DF6FF", Lamp = "7DF6FF", Foot = "161B36", Brace = "2B3360", neon = { HoneyEdge = true, Band = true, Trim = true } },
}
local originals = setmetatable({}, { __mode = "k" })
local function restyle(entry, p)
    if not p:IsA("BasePart") then return end
    local parent = p.Parent and p.Parent.Name
    if parent ~= "Fence" and parent ~= "Entrance" then return end
    local before = originals[p]
    if before then p.Color, p.Material = before.Color, before.Material end
    local style = STYLES[entry.level]
    local color = style and style[p.Name]
    if color then
        if not before then originals[p] = { Color = p.Color, Material = p.Material } end
        p.Color = Color3.fromHex(color)
        if style.neon and style.neon[p.Name] then p.Material = M.Neon end
    end
end
local function dressPen(entry)
    local lobby = workspace:FindFirstChild("HollowLobby")
    local paddocks = lobby and lobby:FindFirstChild("Paddocks")
    local pen = paddocks and paddocks:FindFirstChild(entry.id)
    if not pen then return end
    if not entry.watch then
        entry.watch = pen.DescendantAdded:Connect(function(p) task.defer(restyle, entry, p) end)
    end
    for _, p in pen:GetDescendants() do restyle(entry, p) end
end

local function rebuild(entry, level, animate)
    if entry.model then entry.model:Destroy() end
    entry.level = level
    local model = Instance.new("Model")
    model.Name = "House_" .. entry.id
    model:SetAttribute("Level", level)
    local height = BUILD[level](model)
    entry.height = height
    model.WorldPivot = CFrame.identity
    model:PivotTo(entry.frame)
    local tagPart = part(model, "NameTag", V(.2, .2, .2), entry.frame * cf(0, height + 2.4, 0), "FFFFFF", M.SmoothPlastic)
    tagPart.Transparency = 1
    local bb = Instance.new("BillboardGui")
    bb.Size, bb.MaxDistance, bb.LightInfluence = UDim2.fromOffset(190, 34), 95, 0
    bb.Parent = tagPart
    local t = Instance.new("TextLabel")
    t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
    t.Font, t.TextColor3 = Enum.Font.FredokaOne, Color3.fromHex(TAGS[level])
    t.Text = NAMES[level] .. "  Lv. " .. level
    t.Parent = bb
    local s = Instance.new("UIStroke") s.Thickness, s.Color = 3, Color3.fromRGB(26, 20, 38) s.Parent = t
    entry.model = model
    entry.spin = level == 4 and { model:FindFirstChild("Crystal"), model:FindFirstChild("CrystalRing") } or nil
    if entry.spin then
        entry.spinBase = { entry.frame:ToObjectSpace(entry.spin[1].CFrame), entry.frame:ToObjectSpace(entry.spin[2].CFrame) }
    end
    model.Parent = container
    dressPen(entry)
    if not animate then return end
    entry.busy = true
    task.spawn(function()
        local color = Color3.fromHex(TAGS[level])
        local mid = (entry.frame * cf(0, 6, 0)).Position
        FX.explode(mid, color, 2.4)
        Sfx.chime(mid, .32, .9)
        local start = os.clock()
        repeat
            local x = math.clamp((os.clock() - start) / .75, 0, 1)
            if not model.Parent then return end
            local k = 1 + 2.4 * (x - 1) ^ 3 + 1.4 * (x - 1) ^ 2
            model:ScaleTo(math.max(.05, k))
            model:PivotTo(entry.frame)
            RunService.RenderStepped:Wait()
        until x >= 1
        model:ScaleTo(1)
        model:PivotTo(entry.frame)
        entry.busy = false
        FX.number((entry.frame * cf(0, height, 0)).Position, "HOUSE LV. " .. level .. "!", color, 1.5, 1.6)
    end)
end

function House.setup(parent) container = parent end

-- The gate board shows whose home this is; an empty pen gets its number back.
local function nameBoard(entry, text)
    local lobby = workspace:FindFirstChild("HollowLobby")
    local paddocks = lobby and lobby:FindFirstChild("Paddocks")
    local pen = paddocks and paddocks:FindFirstChild(entry.id)
    local board = pen and pen:FindFirstChild("PlotNumber", true)
    if not board then return end
    for _, label in board:GetDescendants() do
        if label:IsA("TextLabel") then
            if not label:GetAttribute("PlotText") then label:SetAttribute("PlotText", label.Text) end
            local want = text or label:GetAttribute("PlotText")
            if label.Text ~= want then label.Text = want end
        end
    end
end

-- Round avatar portrait floating high above the middle of the pen.
-- WorldVisuals puts the house 20 studs behind and 27 beside the pen centre, so step back by that.
local BADGE_AT, BADGE_SIZE = cf(-27, 62, -20), 26
local function portrait(entry)
    if entry.badge then entry.badge:Destroy() entry.badge = nil end
    if not entry.userId or not entry.model then return end
    local color = Color3.fromHex(TAGS[entry.level])
    local anchor = part(container, "OwnerBadge_" .. entry.id, V(.2, .2, .2), entry.frame * BADGE_AT, "FFFFFF", M.SmoothPlastic)
    anchor.Transparency = 1
    local bb = Instance.new("BillboardGui")
    bb.Size, bb.MaxDistance, bb.LightInfluence = UDim2.fromScale(BADGE_SIZE, BADGE_SIZE * 1.15), 0, 0
    bb.Parent = anchor
    local function circle(parent, size, c, z)
        local f = Instance.new("Frame")
        f.AnchorPoint, f.Position, f.Size = Vector2.new(.5, .5), UDim2.fromScale(.5, .5), UDim2.fromScale(size, size)
        f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = c, 0, z
        Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
        f.Parent = parent
        return f
    end
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency, holder.Size = 1, UDim2.fromScale(1, .78)
    Instance.new("UIAspectRatioConstraint", holder)
    holder.AnchorPoint, holder.Position = Vector2.new(.5, 0), UDim2.fromScale(.5, 0)
    holder.Parent = bb
    circle(holder, 1, Color3.fromRGB(26, 20, 38), 1)
    circle(holder, .94, color, 2)
    circle(holder, .82, Color3.fromRGB(238, 246, 255), 3)
    local image = Instance.new("ImageLabel")
    image.AnchorPoint, image.Position, image.Size = Vector2.new(.5, .5), UDim2.fromScale(.5, .5), UDim2.fromScale(.82, .82)
    image.BackgroundTransparency, image.ZIndex = 1, 4
    image.Image = "rbxthumb://type=AvatarHeadShot&id=" .. entry.userId .. "&w=150&h=150"
    Instance.new("UICorner", image).CornerRadius = UDim.new(1, 0)
    image.Parent = holder
    local t = Instance.new("TextLabel")
    t.Size, t.Position, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, .2), UDim2.fromScale(0, .8), 1, true
    t.Font, t.Text, t.TextColor3 = Enum.Font.FredokaOne, entry.owner or "", Color3.new(1, 1, 1)
    t.Parent = bb
    local s = Instance.new("UIStroke") s.Thickness, s.Color = 2.5, Color3.fromRGB(26, 20, 38) s.Parent = t
    entry.badge = anchor
end

-- frame: ground position of the house, front facing the pen gate.
function House.sync(penId, level, frame, ready, userId, owner)
    level = math.clamp(level or 1, 1, #BUILD)
    local entry = entries[penId]
    if not entry then
        entry = { id = penId, frame = frame }
        entries[penId] = entry
    end
    local stale = entry.level ~= level or entry.userId ~= userId or entry.owner ~= owner
    if entry.level ~= level then rebuild(entry, level, ready and entry.level ~= nil and level > entry.level) end
    if stale then
        entry.userId, entry.owner = userId, owner
        portrait(entry)
    end
    nameBoard(entry, owner)
end

-- The owner left: clear the plot and give the fence its original colours back.
function House.keep(occupied)
    for id, entry in entries do
        if not occupied[id] then
            if entry.model then entry.model:Destroy() end
            if entry.badge then entry.badge:Destroy() end
            nameBoard(entry, nil)
            entry.level = 1
            dressPen(entry)
            if entry.watch then entry.watch:Disconnect() end
            entries[id] = nil
        end
    end
end

RunService.RenderStepped:Connect(function()
    local t = os.clock()
    for _, entry in entries do
        if entry.badge then
            local at = entry.frame * BADGE_AT * cf(0, math.sin(t * 1.5) * 1.2, 0)
            entry.badge.CFrame = at
            -- Grow with distance so it never shrinks to a dot across the map.
            local camera, gui = workspace.CurrentCamera, entry.badge:FindFirstChildOfClass("BillboardGui")
            if camera and gui then
                local size = math.max(BADGE_SIZE, (camera.CFrame.Position - at.Position).Magnitude * .17)
                gui.Size = UDim2.fromScale(size, size * 1.15)
            end
        end
        if entry.spin and not entry.busy and entry.spin[1].Parent then
            entry.spin[1].CFrame = entry.frame * cf(0, math.sin(t * 1.6) * .6, 0) * entry.spinBase[1] * rot(0, t, 0)
            entry.spin[2].CFrame = entry.frame * entry.spinBase[2] * rot(math.sin(t) * .3, -t * .8, math.cos(t) * .3)
        end
    end
end)

return House

