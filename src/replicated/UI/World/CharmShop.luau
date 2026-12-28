-- The Charm Shop: a striped market stall on the sun in the middle of the plaza (HollowLobby.VillageGreen).
-- People reach the plaza from every side, so the stall has two identical fronts, back to back.
-- Built on each client like the houses and gates. Walking into a dashed square opens the shop window;
-- buying is checked by the server, so nothing in here has to be trusted.
local RunService = game:GetService("RunService")
local ui = script.Parent.Parent
local Models = require(ui:WaitForChild("Models"):WaitForChild("CharmModels"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CharmCatalog"))
local Shop = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material

local CENTER = V(0, .72, 0) -- top of the sun, which is also where LobbySpawn sits
local HALF_W, DEPTH = 8.4, 5.2 -- half the counter width, and centre wall to counter
local ZONE = { x = 6.6, near = DEPTH + 1.6, far = DEPTH + 7.6 } -- dashed square, measured from the centre
local DWELL = .18 -- seconds inside before the window opens, so riders can cut across
local NEAR = 120 -- the shopkeepers only move for someone this close

local GREEN, CREAM = "2FA84A", "F6F8F2"
local LOG, PLANK, BOARD, TRIM = "5E3B22", "A97B49", "D9B57E", "8A5F36"

local function part(m, name, size, at, color, material, solid)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame, p.Color = name, size, at, Color3.fromHex(color)
    p.Material = material or M.Plastic
    if not material then
        for _, face in { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" } do
            p[face] = Enum.SurfaceType.Studs
        end
    end
    p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery = true, false, solid == true, solid == true
    p.Parent = m
    return p
end

---------------------------------------------------------------- shopkeeper
-- Two coats, so the fronts do not share one twin. Faces -Z like everything else here.
local COATS = {
    { fur = "D9632B", dark = "4A2A22", pale = "FFF1DC", apron = "2FA84A" }, -- red panda
    { fur = "8C95A6", dark = "343A4A", pale = "F4F6FA", apron = "E0A32E" }, -- raccoon
}
local function keeper(model, at, coat, charmId)
    local m = Instance.new("Model")
    m.Name = "Shopkeeper"
    local pieces, C = {}, coat
    local function add(group, name, size, offset, color)
        local p = part(m, name, size, cf(), color, M.SmoothPlastic)
        table.insert(pieces, { part = p, group = group, offset = offset })
    end
    add("body", "Body", V(2.5, 2.7, 1.7), cf(0, 1.75, 0), C.fur)
    add("body", "Belly", V(1.7, 2, .3), cf(0, 1.7, -.8), C.pale)
    add("body", "Apron", V(2, 1.5, .2), cf(0, 1.15, -.98), C.apron)
    add("body", "Pocket", V(.9, .5, .16), cf(0, 1.15, -1.08), "FFF1B8")
    for _, s in { -1, 1 } do
        add("body", "Strap", V(.24, 1.5, .16), cf(s * .75, 2.45, -.92), C.apron)
        add(s < 0 and "left" or "right", "Arm", V(.72, 1.9, .8), cf(0, -.8, 0), C.dark)
        add(s < 0 and "left" or "right", "Paw", V(.78, .5, .86), cf(0, -1.75, 0), C.fur)
        add("head", "Ear", V(.72, .8, .4), cf(s * 1.02, 1.62, .1) * rot(0, 0, s * -.35), C.fur)
        add("head", "InnerEar", V(.4, .46, .2), cf(s * 1, 1.58, -.16) * rot(0, 0, s * -.35), C.pale)
        add("head", "Mask", V(.86, .62, .2), cf(s * .62, .72, -1.02) * rot(0, 0, s * .22), C.dark)
        add("head", "Eye", V(.24, .34, .14), cf(s * .56, .78, -1.14), "FFFFFF")
        add("head", "Pupil", V(.16, .24, .1), cf(s * .53, .76, -1.21), "14121F")
        add("head", "Cheek", V(.7, .5, .24), cf(s * .82, .2, -.96), C.pale)
    end
    add("head", "Head", V(2.5, 1.9, 2), cf(0, .72, 0), C.fur)
    add("head", "Snout", V(.94, .6, .6), cf(0, .3, -1.18), C.pale)
    add("head", "Nose", V(.36, .24, .2), cf(0, .5, -1.5), "14121F")
    add("head", "Brim", V(2.7, .2, 2.3), cf(0, 1.74, .05), "2FA84A")
    add("head", "Hat", V(1.7, .8, 1.5), cf(0, 2.2, .08), "2FA84A")
    add("head", "Band", V(1.78, .24, 1.58), cf(0, 1.94, .08), "FFF1B8")
    for i = 0, 2 do
        add("tail", "Tail", V(.9 - i * .12, .7, .9 - i * .12), cf(0, i * .6, i * .34), i % 2 == 0 and C.fur or C.dark)
    end
    m.Parent = model
    -- He wears what he sells.
    local charm = Models.build(charmId)
    charm:ScaleTo(.5)
    for _, p in charm:GetChildren() do
        table.insert(pieces, { part = p, group = "charm", offset = charm:GetPivot():ToObjectSpace(p.CFrame) })
    end
    charm.Parent = m
    local function pose(t, wave)
        local breath = math.sin(t * 2.2) * .05
        local groups = {
            body = at * cf(0, breath, 0),
            head = at * cf(0, 3.05 + breath * 1.6, 0) * rot(math.sin(t * 1.1) * .04, math.sin(t * .7) * .28, math.sin(t * 1.7) * .03),
            left = at * cf(-1.5, 2.8 + breath, -.1) * rot(.95, 0, -.12),
            right = at * cf(1.5, 2.8 + breath, -.1) * rot(.95 + wave * 1.7, 0, .12 + wave * (.45 + math.sin(t * 11) * .3)),
            tail = at * cf(.7, .8, 1) * rot(-.5, 0, math.sin(t * 1.9) * .3),
            charm = at * cf(0, 2.75 + breath, -1.02) * rot(-.12, 0, math.sin(t * 2.2) * .08),
        }
        for _, p in pieces do p.part.CFrame = groups[p.group] * p.offset end
    end
    pose(0, 0)
    return pose
end

---------------------------------------------------------------- one front
-- o looks out of the stall along -Z. first: index of the first charm on its shelves.
local function front(model, o, side)
    -- Posts, low walls and the counter. Only these stop a player.
    for _, s in { -1, 1 } do
        part(model, "Post", V(1.1, 9.5, 1.1), o * cf(s * HALF_W, 5.3, -DEPTH), LOG, nil, true)
        part(model, "SideWall", V(.6, 2.7, DEPTH - .5), o * cf(s * HALF_W, 1.9, -DEPTH / 2 - .1), PLANK, nil, true)
        part(model, "SideRail", V(1.2, .4, DEPTH), o * cf(s * HALF_W, 3.4, -DEPTH / 2), BOARD)
    end
    part(model, "Counter", V(HALF_W * 2 - 1, 2.7, .7), o * cf(0, 1.9, -DEPTH), PLANK, nil, true)
    part(model, "CounterTop", V(HALF_W * 2 - .6, .45, 1.8), o * cf(0, 3.45, -DEPTH - .1), BOARD, nil, true)
    part(model, "CounterFoot", V(HALF_W * 2 - 1, .35, .9), o * cf(0, .75, -DEPTH), TRIM)
    part(model, "Lintel", V(HALF_W * 2 + 1, .6, .7), o * cf(0, 9.7, -DEPTH), LOG)

    -- Striped awning, sloping from the ridge down over the counter.
    local a, b = V(0, 13, .1), V(0, 9.1, -DEPTH - 2.8)
    local stripes = 5
    local wide = (HALF_W * 2 + 2.2) / stripes
    local roof = o * CFrame.lookAt((a + b) / 2, b)
    for i = 1, stripes do
        local x = (i - (stripes + 1) / 2) * wide
        local color = i % 2 == 1 and GREEN or CREAM
        part(model, "Stripe", V(wide, .5, (b - a).Magnitude), roof * cf(x, 0, 0), color)
        part(model, "Flap", V(wide, .9, .24), o * cf(x, b.Y - .42, b.Z - .06), i % 2 == 1 and "238A3B" or "DDE3DA", M.SmoothPlastic)
    end
    part(model, "RoofEdge", V(HALF_W * 2 + 2.4, .16, .5), o * cf(0, b.Y - .86, b.Z - .06), CREAM, M.SmoothPlastic)

    -- Shelves with the real charms: the cheaper half on one front, the better half on the other.
    local each = math.ceil(#Catalog.List / 2)
    local row = math.ceil(each / 2)
    for shelf = 0, 1 do
        part(model, "Shelf", V(HALF_W * 2 - 1.4, .3, 1.5), o * cf(0, 4.3 + shelf * 2.6, -1.05), BOARD)
        local count = shelf == 0 and row or each - row
        for i = 1, count do
            local item = Catalog.List[(side - 1) * each + shelf * row + i]
            if item then
                -- The lower shelf leaves room for the shopkeeper in the middle.
                local spread = (HALF_W * 2 - 3.4) / (count - 1)
                local x = (i - (count + 1) / 2) * spread
                if shelf == 0 then x += (x > .1 and .5 or x < -.1 and -.5 or 0) end
                local charm = Models.build(item.Id)
                charm:ScaleTo(.86)
                charm:PivotTo(o * cf(x, 6.55 + shelf * 2.6, -1.25) * rot(-.1, 0, 0))
                charm.Parent = model
            end
        end
    end

    -- Glowing dashes around the spot that opens the window.
    local dashes = {}
    local function dash(x, z, w, d)
        local p = part(model, "Dash", V(w, .1, d), o * cf(x, .02, -z), "FFFFFF", M.Neon)
        p.CastShadow = false
        table.insert(dashes, p)
    end
    local deep = ZONE.far - ZONE.near
    for i = 0, 5 do dash(-ZONE.x + (i + .5) * ZONE.x / 3, ZONE.far, 1.6, .3) end
    for _, s in { -1, 1 } do
        for i = 0, 2 do dash(s * ZONE.x, ZONE.near + (i + .5) * deep / 3, .3, 1.5) end
        dash(s * (ZONE.x - .35), ZONE.far, 1, .3)
    end

    for _, s in { -1, 1 } do
        local lamp = part(model, "Lantern", V(.7, .9, .7), o * cf(s * (HALF_W - 1.6), 8.5, -DEPTH - .1), "FFE08A", M.Neon)
        part(model, "LanternCap", V(.9, .24, .9), o * cf(s * (HALF_W - 1.6), 9.05, -DEPTH - .1), LOG, M.SmoothPlastic)
        local light = Instance.new("PointLight")
        light.Color, light.Range, light.Brightness = Color3.fromHex("FFD98A"), 11, .9
        light.Parent = lamp
    end
    return {
        frame = o, dashes = dashes, glow = 0, wave = 0,
        pose = keeper(model, o * cf(0, 1.9, -DEPTH + 2.3), COATS[side], side == 1 and "CloverLeaf" or "SunCrest"),
    }
end

local fronts = {}
local function build(parent)
    local model = Instance.new("Model")
    model.Name = "CharmShop"
    local o = cf(CENTER)
    part(model, "Deck", V(HALF_W * 2 + 3, .7, DEPTH * 2 + 2.6), o * cf(0, .2, 0), BOARD, nil, true)
    part(model, "DeckTrim", V(HALF_W * 2 + 3.6, .36, DEPTH * 2 + 3.2), o * cf(0, 0, 0), TRIM)
    -- Shared by both fronts. Not solid: LobbySpawn is right here, and the counters already close the stall.
    part(model, "Wall", V(HALF_W * 2, 12, .5), o * cf(0, 6.5, 0), PLANK)
    for _, s in { -1, 1 } do part(model, "RidgePost", V(1.1, 12.6, 1.1), o * cf(s * HALF_W, 6.7, 0), LOG) end
    part(model, "Ridge", V(HALF_W * 2 + 2.6, .6, 1.1), o * cf(0, 13.2, 0), "238A3B")
    fronts[1] = front(model, o, 1) -- faces the forest road
    fronts[2] = front(model, o * rot(0, math.pi, 0), 2)

    local anchor = part(model, "Sign", V(.2, .2, .2), o * cf(0, 16.8, 0), "FFFFFF", M.SmoothPlastic)
    anchor.Transparency = 1
    local board = Instance.new("BillboardGui")
    board.Name, board.Size, board.MaxDistance = "Title", UDim2.fromScale(18, 4.6), 330
    board.LightInfluence, board.Brightness = 0, 1.2
    board.Parent = anchor
    local title = Instance.new("TextLabel")
    title.Size, title.BackgroundTransparency, title.TextScaled = UDim2.fromScale(1, 1), 1, true
    title.Font, title.Text, title.TextColor3 = Enum.Font.FredokaOne, "Charm Shop", Color3.new(1, 1, 1)
    title.Parent = board
    local g = Instance.new("UIGradient")
    g.Color, g.Rotation = ColorSequence.new(Color3.fromHex("7BE26B"), Color3.fromHex("2F9A45")), 90
    g.Parent = title
    local stroke = Instance.new("UIStroke")
    stroke.Color, stroke.LineJoinMode = Color3.fromHex("0D1510"), Enum.LineJoinMode.Round
    stroke.StrokeSizingMode, stroke.Thickness = Enum.StrokeSizingMode.ScaledSize, .1 -- thins out with distance like the letters
    stroke.Parent = title
    model.Parent = parent
end

-- Which front's dashed square holds this position, if any.
function Shop.zoneAt(position)
    for i, f in fronts do
        local at = f.frame:PointToObjectSpace(position)
        if math.abs(at.X) <= ZONE.x and -at.Z >= ZONE.near - .6 and -at.Z <= ZONE.far and at.Y > -2 and at.Y < 14 then return i end
    end
    return nil
end

-- root() returns the player's HumanoidRootPart. enter() is asked once per visit and may answer false
-- ("not now", tried again while they stay). leave() follows when they walk out of the square.
function Shop.start(root, enter, leave)
    build(workspace:FindFirstChild("EggRidersClientVisuals") or workspace)
    local inside, dwell, open = nil, 0, false
    RunService.Heartbeat:Connect(function(dt)
        local at = root()
        local position = at and at.Position
        local now = position and Shop.zoneAt(position)
        if now ~= inside then
            if open then leave() end
            inside, dwell, open = now, 0, false
        elseif now and not open then
            dwell += dt
            if dwell >= DWELL then open = enter() ~= false end
        end
        if not position or (position - CENTER).Magnitude > NEAR then return end
        local t = os.clock()
        for i, f in fronts do
            f.glow += ((i == inside and 1 or 0) - f.glow) * math.min(1, dt * 8)
            f.wave += ((i == inside and 1 or 0) - f.wave) * math.min(1, dt * 6)
            f.pose(t + i * 1.7, f.wave)
            local shade = .12 + .22 * (.5 + .5 * math.sin(t * 2.6)) * (1 - f.glow)
            local color = Color3.new(1, 1, 1):Lerp(Color3.fromHex("8CFF7A"), f.glow)
            for _, d in f.dashes do d.Transparency, d.Color = shade, color end
        end
    end)
end

return Shop
