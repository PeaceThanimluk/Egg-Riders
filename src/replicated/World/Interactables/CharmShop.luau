-- The Charm Shop: a round-edged market stall on the sun in the middle of the plaza (HollowLobby.VillageGreen).
-- People reach the plaza from every side, so the stall has two identical fronts, back to back.
-- Built on each client like the houses and gates. Walking into a dashed square opens the shop window;
-- buying is checked by the server, so nothing in here has to be trusted.
-- The keepers live in World/Shopkeeper; this file only tells them when somebody comes or goes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local worldRoot = script.Parent.Parent
local modulesRoot = worldRoot.Parent
local Models = require(modulesRoot:WaitForChild("Models"):WaitForChild("Props"):WaitForChild("CharmModels"))
local Keeper = require(worldRoot:WaitForChild("Renderers"):WaitForChild("Charms"):WaitForChild("Shopkeeper"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Catalog"):WaitForChild("CharmCatalog"))
local Shop = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local UP = rot(0, 0, math.pi / 2) -- stands a cylinder up
local OUT = rot(0, math.pi / 2, 0) -- turns a cylinder's flat side to the front

local CENTER = V(0, .72, 0) -- top of the sun, which is also where LobbySpawn sits
local HALF_W, DEPTH = 8.4, 5.2 -- half the counter width, and centre wall to counter
local ZONE = { x = 6.6, near = DEPTH + 1.6, far = DEPTH + 7.6 } -- dashed square, measured from the centre
local DWELL = .18 -- seconds inside before the window opens, so riders can cut across
local NEAR = 120 -- the stall only moves for someone this close
local HELLO, FORGET = 30, 40 -- a keeper greets someone this close, and lets them go this far away
local AGAIN = 8 -- seconds before the same keeper says hello again

local GREEN, DARKGREEN, CREAM, GOLD = "35B352", "23853B", "FFF8EA", "FFC52E"
local LOG, PLANK, PLANK2, BOARD, TRIM = "7A4C2C", "C08F58", "AE7E4A", "E3BE86", "8A5F36"

local WELCOME = { "Hi, %s!", "Welcome, %s!", "Hey %s! Feeling lucky?" }
local BACK = { "Back again? Yay!", "Forgot something?" }
local GOODBYE = { "Bye bye, %s!", "See you soon, %s!", "Good luck out there!" }

---------------------------------------------------------------- pieces
local function part(m, name, size, at, color, material, solid, shape)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame, p.Color = name, size, at, Color3.fromHex(color)
    p.Shape = shape or Enum.PartType.Block
    p.Material = material or M.SmoothPlastic
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery = true, false, solid == true, solid == true
    p.CastShadow = math.max(size.X, size.Y, size.Z) > 1.6
    p.Parent = m
    return p
end
local function studs(p) -- keeps the floor in the same family as the rest of the map
    p.Material, p.TopSurface = M.Plastic, Enum.SurfaceType.Studs
    return p
end
-- Cylinder along the X axis of `at`.
local function rod(m, name, long, dia, at, color, material, solid)
    return part(m, name, V(long, dia, dia), at, color, material, solid, Enum.PartType.Cylinder)
end
local function ball(m, name, dia, at, color, material)
    return part(m, name, V(dia, dia, dia), at, color, material, false, Enum.PartType.Ball)
end
local function oval(m, name, w, h, d, at, color)
    local p = part(m, name, V(w, h, d), at, color)
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
    return p
end
-- Board with a round front edge and round ends.
local function board(m, name, w, h, d, at, color, solid)
    part(m, name, V(w - h, h, d - h / 2), at * cf(0, 0, h / 4), color, nil, solid)
    rod(m, name .. "Edge", w - h, h, at * cf(0, 0, -d / 2 + h / 2), color)
    for _, s in { -1, 1 } do
        rod(m, name .. "End", d - h / 2, h, at * cf(s * (w - h) / 2, 0, h / 4) * OUT, color)
        ball(m, name .. "Corner", h, at * cf(s * (w - h) / 2, 0, -d / 2 + h / 2), color)
    end
end
local function shine(p, amount) p.Reflectance = amount or .05 return p end

-- Things that move every frame are collected here and moved in one go.
local function mover() return { parts = {}, frames = {}, offsets = {}, owner = {} } end
local function carry(rig, item, owner, pivot)
    for _, p in item:IsA("Model") and item:GetChildren() or { item } do
        local i = #rig.parts + 1
        rig.parts[i], rig.owner[i], rig.offsets[i], rig.frames[i] = p, owner, pivot:ToObjectSpace(p.CFrame), p.CFrame
    end
end
local function flush(rig, at) -- at[owner]: where each pivot is now
    for i, owner in rig.owner do rig.frames[i] = at[owner] * rig.offsets[i] end
    workspace:BulkMoveTo(rig.parts, rig.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- set dressing
local function post(model, at, tall, vine)
    rod(model, "Post", tall, 1.15, at * cf(0, tall / 2, 0) * UP, LOG, nil, true)
    rod(model, "PostFoot", .7, 1.75, at * cf(0, .35, 0) * UP, "A9A39A")
    rod(model, "PostFootTop", .22, 1.5, at * cf(0, .78, 0) * UP, "C4BEB3")
    shine(rod(model, "PostRing", .26, 1.36, at * cf(0, tall - 1.5, 0) * UP, GOLD))
    if not vine then return end
    for i = 0, 8 do
        local turn = at * rot(0, i * .95, 0) * cf(0, 1.3 + i * .82, -.6)
        oval(model, "Leaf", .62, .4, .2, turn * rot(-.3, 0, i % 2 == 0 and .5 or -.4), i % 3 == 0 and "5BD267" or "3DB554")
        if i % 4 == 1 then
            ball(model, "Blossom", .4, turn * cf(.22, .3, -.02), i == 1 and "FF9CC8" or "FFFFFF")
            ball(model, "Pollen", .18, turn * cf(.22, .3, -.2), GOLD)
        end
    end
end

local function barrel(model, at)
    rod(model, "Barrel", 2, 1.8, at * cf(0, 1.1, 0) * UP, PLANK2, nil, true)
    rod(model, "BarrelBelly", 1.1, 2.04, at * cf(0, 1.1, 0) * UP, PLANK)
    for _, y in { .45, 1.75 } do shine(rod(model, "Hoop", .2, 1.98, at * cf(0, y, 0) * UP, "7C8698"), .1) end
    oval(model, "CoinHeap", 1.6, .9, 1.6, at * cf(0, 2.08, 0), "F0A41C")
    for i = 0, 6 do
        local a = i * 2.4
        local r = i == 0 and 0 or .3 + i * .05
        shine(rod(model, "Coin", .12, .58, at * cf(math.cos(a) * r, 2.5 - r * .34, math.sin(a) * r) * rot(math.sin(a) * .5, a, -math.cos(a) * .4) * UP, GOLD))
    end
end

local function planter(model, at)
    rod(model, "Pot", 1.1, 1.5, at * cf(0, .55, 0) * UP, "D9774A", nil, true)
    rod(model, "PotRim", .3, 1.76, at * cf(0, 1.1, 0) * UP, "EE9160")
    for i, puff in { { 0, 1.85, 0, 1.7 }, { -.55, 1.6, .25, 1.2 }, { .55, 1.62, -.2, 1.25 }, { .1, 2.45, .1, 1.15 } } do
        ball(model, "Bush", puff[4], at * cf(puff[1], puff[2], puff[3]), i % 2 == 0 and "4CC95D" or "38AF4E")
    end
    for i, bud in { { -.5, 2, -.62, "FF9CC8" }, { .5, 2.2, -.52, "FFFFFF" }, { .02, 2.86, -.36, "FFD34D" }, { .72, 1.6, -.62, "FF9CC8" } } do
        ball(model, "Bud" .. i, .36, at * cf(bud[1], bud[2], bud[3]), bud[4])
    end
end

---------------------------------------------------------------- one front
-- o looks out of the stall along -Z. side: 1 has the cheaper half of the catalog, 2 the better half.
local function front(model, o, side)
    local rig, spots = mover(), {}

    -- Posts, low walls and the counter. Only these stop a player.
    for _, s in { -1, 1 } do
        post(model, o * cf(s * HALF_W, .5, -DEPTH), 10.2, true)
        part(model, "SideWall", V(.6, 2.7, DEPTH - .5), o * cf(s * HALF_W, 1.9, -DEPTH / 2 - .1), PLANK, nil, true)
        for i = 0, 2 do rod(model, "SideStave", 2.6, .84, o * cf(s * HALF_W, 1.9, -1.2 - i * 1.45) * UP, i % 2 == 0 and PLANK or PLANK2) end
        rod(model, "SideRail", DEPTH - .6, .56, o * cf(s * HALF_W, 3.4, -DEPTH / 2) * OUT, BOARD)
    end
    local wide = HALF_W * 2 - 1
    part(model, "Counter", V(wide, 2.7, .7), o * cf(0, 1.9, -DEPTH), TRIM, nil, true)
    local staves = 12
    for i = 1, staves do -- half-round staves, so the counter catches the light like a row of logs
        rod(model, "Stave", 2.7, wide / staves + .06, o * cf((i - (staves + 1) / 2) * wide / staves, 1.9, -DEPTH - .22) * UP, i % 2 == 0 and PLANK or PLANK2)
    end
    rod(model, "CounterFoot", wide, .6, o * cf(0, .8, -DEPTH - .72), TRIM)
    board(model, "CounterTop", HALF_W * 2 - .5, .5, 2.2, o * cf(0, 3.42, -DEPTH - .2), BOARD, true)

    -- Clover medallion in the middle of the counter.
    local crest = o * cf(0, 1.95, -DEPTH - .95)
    shine(rod(model, "CrestRim", .3, 2.3, crest * OUT, GOLD))
    rod(model, "Crest", .4, 1.95, crest * OUT, CREAM)
    for i = 0, 3 do
        for _, s in { -1, 1 } do
            local a = math.rad(45 + i * 90 + s * 14)
            oval(model, "CrestLeaf", .44, .8, .26, crest * cf(math.cos(a) * .42, math.sin(a) * .42, -.2) * rot(0, 0, a - math.pi / 2), GREEN)
        end
    end
    shine(ball(model, "CrestGem", .34, crest * cf(0, 0, -.28), GOLD))

    -- Awning: it swoops down from the ridge, with piping on the seams and a scalloped edge.
    local curve = { V(0, 14, 0), V(0, 12.3, -2.5), V(0, 11, -5.2), V(0, 10.25, -8.2) }
    local stripes = 7
    local band = (HALF_W * 2 + 2.4) / stripes
    for k = 1, #curve - 1 do
        local a, b = curve[k], curve[k + 1]
        local slope = o * CFrame.lookAt((a + b) / 2, b)
        local long = (b - a).Magnitude + .12
        for i = 1, stripes do
            part(model, "Stripe", V(band, .4, long), slope * cf((i - (stripes + 1) / 2) * band, 0, 0), i % 2 == 1 and GREEN or CREAM)
        end
        for i = 0, stripes do
            rod(model, "Piping", long, .5, slope * cf((i - stripes / 2) * band, .08, 0) * OUT, i % (stripes) == 0 and DARKGREEN or "E9F3DF")
        end
    end
    local eave = o * cf(0, curve[4].Y, curve[4].Z)
    rod(model, "EavePiping", HALF_W * 2 + 2.6, .56, eave * cf(0, .02, 0), DARKGREEN)
    for _, s in { -1, 1 } do ball(model, "EaveKnob", .86, eave * cf(s * (HALF_W + 1.3), .02, 0), GOLD) end
    for i = 1, stripes * 2 do
        local color = math.ceil(i / 2) % 2 == 1 and GREEN or CREAM
        local at = eave * cf((i - stripes - .5) * band / 2, -.42, -.04)
        part(model, "Flap", V(band / 2, .7, .22), at, color)
        rod(model, "Scallop", .22, band / 2, at * cf(0, -.35, 0) * OUT, color)
    end

    -- A string of lights under the awning.
    local bulbs = {}
    local hang = {}
    for i = 0, 10 do
        local x = -1 + i / 5
        hang[i] = V(x * (HALF_W - .5), 9.3 + x * x * .8 - math.abs(math.sin(i * math.pi / 2)) * .12, -DEPTH - .75)
    end
    for i = 0, 9 do
        local a, b = hang[i], hang[i + 1]
        rod(model, "LightWire", (b - a).Magnitude, .08, o * CFrame.lookAt((a + b) / 2, b) * OUT, "3A3344")
        if i > 0 then
            local tone = ({ "FFA91F", "FF4F9A", "2FB0FF", "62D936" })[i % 4 + 1]
            table.insert(bulbs, ball(model, "Bulb", .36, o * cf(a - V(0, .22, 0)), tone, M.Neon))
        end
    end

    -- Shelves with the real charms, each on its own cushion. The best one of the side is shown on the counter.
    local each = math.ceil(#Catalog.List / 2)
    local first = (side - 1) * each
    local row = math.ceil((each - 1) / 2)
    for shelf = 0, 1 do
        local y = 4.5 + shelf * 2.7
        board(model, "Shelf", HALF_W * 2 - 1.2, .32, 1.7, o * cf(0, y, -1.1), BOARD)
        for _, s in { -1, 1 } do oval(model, "Bracket", .3, .9, 1.1, o * cf(s * (HALF_W - 2.6), y - .3, -.75), TRIM) end
        local count = shelf == 0 and row or each - 1 - row
        for i = 1, count do
            local item = Catalog.List[first + shelf * row + i]
            if item and first + shelf * row + i < first + each then
                -- Room for the shopkeeper in the middle, and a little more behind his back.
                local n = i - (count + 1) / 2
                local gap = shelf == 0 and 1.3 or .75
                local x = n * 3.3 + (n > 0 and gap or -gap)
                rod(model, "Cushion", .24, 1.36, o * cf(x, y + .26, -1.25) * UP, Models.Rarity[item.Rarity].bottom)
                rod(model, "CushionTop", .14, 1.14, o * cf(x, y + .4, -1.25) * UP, Models.Rarity[item.Rarity].accent)
                local charm = Models.build(item.Id)
                charm:ScaleTo(.84)
                charm:PivotTo(o * cf(x, y + 2.52, -1.3) * rot(-.06, 0, 0))
                charm.Parent = model
            end
        end
    end

    -- Star of the show: floats and turns over a stand on the counter.
    local best = Catalog.List[math.min(first + each, #Catalog.List)]
    local stand = o * cf(4.75, 3.67, -DEPTH - .1)
    rod(model, "Stand", .22, 1.7, stand * cf(0, .11, 0) * UP, GOLD)
    rod(model, "StandTop", .3, 1.4, stand * cf(0, .3, 0) * UP, Models.Rarity[best.Rarity].bottom)
    local prize = Models.build(best.Id)
    prize:ScaleTo(.88)
    local prizeAt = stand * cf(0, 2.85, 0)
    prize:PivotTo(prizeAt)
    carry(rig, prize, "prize", prizeAt * cf(0, -1.2, 0))
    prize.Parent = model
    spots.prize = prizeAt * cf(0, -1.2, 0)
    local twinkle = Instance.new("ParticleEmitter")
    twinkle.Texture, twinkle.Rate, twinkle.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", 5, 1
    twinkle.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex(Models.Rarity[best.Rarity].accent))
    twinkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.3, .45), NumberSequenceKeypoint.new(1, 0) })
    twinkle.Lifetime, twinkle.Speed, twinkle.SpreadAngle = NumberRange.new(.7, 1.3), NumberRange.new(.6, 1.6), Vector2.new(180, 180)
    twinkle.Parent = prize.PrimaryPart

    -- Coin jar and a counter bell on the other end.
    local jar = o * cf(-6.1, 3.67, -DEPTH - .1)
    local glass = rod(model, "Jar", 1.3, 1.3, jar * cf(0, .7, 0) * UP, "DDF4FF")
    glass.Transparency = .72
    rod(model, "JarCoins", .8, 1.12, jar * cf(0, .46, 0) * UP, "F0A41C")
    oval(model, "JarHeap", 1.1, .4, 1.1, jar * cf(0, .86, 0), "FFB71F")
    rod(model, "JarLid", .22, 1.42, jar * cf(0, 1.44, 0) * UP, TRIM)
    local bell = o * cf(-4.4, 3.67, -DEPTH - .5)
    rod(model, "BellFoot", .14, .95, bell * cf(0, .07, 0) * UP, LOG)
    shine(oval(model, "Bell", .82, .9, .82, bell * cf(0, .22, 0), GOLD), .08)
    ball(model, "BellButton", .2, bell * cf(0, .72, 0), CREAM)

    -- Round lanterns that sway a little.
    for i, s in { -1, 1 } do
        local hook = o * cf(s * (HALF_W + .2), 9.9, -DEPTH - 1.7)
        local owner = "lantern" .. i
        spots[owner] = hook
        local glow = ball(model, "Lantern", 1.05, hook * cf(0, -1.45, 0), "FFA83A", M.Neon)
        local light = Instance.new("PointLight")
        light.Color, light.Range, light.Brightness, light.Parent = Color3.fromHex("FFD98A"), 12, .9, glow
        for _, p in {
            glow,
            rod(model, "LanternCord", .95, .1, hook * cf(0, -.45, 0) * UP, "3A3344"),
            rod(model, "LanternCap", .2, .82, hook * cf(0, -.96, 0) * UP, LOG),
            rod(model, "LanternBase", .2, .66, hook * cf(0, -1.95, 0) * UP, LOG),
            rod(model, "LanternBand", .1, 1.1, hook * cf(0, -1.45, 0) * UP, LOG),
        } do carry(rig, p, owner, hook) end
    end

    barrel(model, o * cf(-HALF_W - 2.7, 0, -DEPTH + 1.5))
    planter(model, o * cf(HALF_W + 2.6, 0, -DEPTH + 1.5))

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

    return {
        frame = o, dashes = dashes, bulbs = bulbs, rig = rig, spots = spots, at = {}, glow = 0, beat = 0,
        keeper = Keeper.new(model, o * cf(0, 2.35, -DEPTH + 2.2), side, side == 1 and "CloverLeaf" or "SunCrest"),
        near = false, met = -AGAIN, waved = false,
    }
end

local fronts = {}
local crown = nil -- the big clover on the roof
local function build(parent)
    local model = Instance.new("Model")
    model.Name = "CharmShop"
    local o = cf(CENTER)
    -- Floor with a rounded rim.
    local w, d = HALF_W * 2 + 3, DEPTH * 2 + 2.6
    studs(part(model, "Deck", V(w, .7, d), o * cf(0, .2, 0), BOARD, nil, true))
    for _, s in { -1, 1 } do
        rod(model, "DeckEdge", w, .8, o * cf(0, .12, s * d / 2), TRIM)
        rod(model, "DeckEdge", d, .8, o * cf(s * w / 2, .12, 0) * OUT, TRIM)
        for _, k in { -1, 1 } do ball(model, "DeckCorner", 1, o * cf(s * w / 2, .12, k * d / 2), LOG) end
    end
    -- Shared by both fronts. Not solid: LobbySpawn is right here, and the counters already close the stall.
    local boards = 9
    for i = 1, boards do
        local span = HALF_W * 2 / boards
        part(model, "Wall", V(span - .06, 12.6, i % 2 == 0 and .4 or .56), o * cf((i - (boards + 1) / 2) * span, 6.8, 0), i % 2 == 0 and PLANK2 or PLANK)
    end
    for _, s in { -1, 1 } do rod(model, "RidgePost", 13.4, 1.1, o * cf(s * HALF_W, 7.2, 0) * UP, LOG) end
    rod(model, "Ridge", HALF_W * 2 + 2.8, 1.1, o * cf(0, 14.1, 0), DARKGREEN)
    for _, s in { -1, 1 } do shine(ball(model, "RidgeKnob", 1.6, o * cf(s * (HALF_W + 1.5), 14.1, 0), GOLD)) end
    fronts[1] = front(model, o, 1) -- faces the forest road
    fronts[2] = front(model, o * rot(0, math.pi, 0), 2)

    -- A big clover turns on the roof, so the stall is easy to spot from the pens.
    shine(rod(model, "CrownFoot", .7, 1.9, o * cf(0, 14.7, 0) * UP, GOLD))
    local clover = Models.build("CloverLeaf")
    clover:ScaleTo(1.7)
    local mid = o * cf(0, 17.2, 0)
    clover:PivotTo(mid * cf(0, 1.24 * 1.7, 0))
    crown = { rig = mover(), at = {}, mid = mid }
    carry(crown.rig, clover, "crown", mid)
    clover.Parent = model

    local anchor = part(model, "Sign", V(.2, .2, .2), o * cf(0, 22, 0), "FFFFFF")
    anchor.Transparency = 1
    local gui = Instance.new("BillboardGui")
    gui.Name, gui.Size, gui.MaxDistance = "Title", UDim2.fromScale(18, 4.6), 330
    gui.LightInfluence, gui.Brightness = 0, 1.2
    gui.Parent = anchor
    local title = Instance.new("TextLabel")
    title.Size, title.BackgroundTransparency, title.TextScaled = UDim2.fromScale(1, 1), 1, true
    title.Font, title.Text, title.TextColor3 = Enum.Font.FredokaOne, "Charm Shop", Color3.new(1, 1, 1)
    title.Parent = gui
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

local function line(list)
    local text = list[math.random(#list)]
    return (string.gsub(text, "%%s", function() return Players.LocalPlayer.DisplayName end))
end

-- Hello when the player comes up to this front, goodbye when they leave: straight after the dashed square,
-- or on the way out if they never stepped into it.
local function hello(f)
    f.near, f.met, f.waved = true, os.clock(), false
    f.keeper.greet(line(WELCOME))
end
local function goodbye(f)
    f.waved = true
    f.keeper.bye(line(GOODBYE))
end
local function mind(f, position)
    local at = f.frame:PointToObjectSpace(position)
    local far = V(at.X, 0, at.Z).Magnitude
    if not f.near then
        if far < HELLO and at.Z < -DEPTH and os.clock() - f.met > AGAIN then hello(f) end
    elseif far > FORGET or at.Z > 0 then
        f.near = false
        if not f.waved then goodbye(f) end
    end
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
            local left = inside and fronts[inside]
            if open then leave() end
            if left then
                left.keeper.serve(false)
                if open and position then goodbye(left) end
            end
            inside, dwell, open = now, 0, false
        elseif now and not open then
            dwell += dt
            if dwell >= DWELL then
                open = enter() ~= false
                if open then
                    local f = fronts[now]
                    if f.waved then f.keeper.greet(line(BACK)) end
                    f.near, f.waved = true, false
                    f.keeper.serve(true)
                end
            end
        end
        if not position then
            for _, f in fronts do f.near = false end
            return
        end
        if (position - CENTER).Magnitude > NEAR then return end
        local t = os.clock()
        local camera = workspace.CurrentCamera
        for i, f in fronts do
            mind(f, position)
            f.glow += ((i == inside and 1 or 0) - f.glow) * math.min(1, dt * 8)
            local shade = .12 + .22 * (.5 + .5 * math.sin(t * 2.6)) * (1 - f.glow)
            local color = Color3.new(1, 1, 1):Lerp(Color3.fromHex("8CFF7A"), f.glow)
            for _, d in f.dashes do d.Transparency, d.Color = shade, color end
            -- The far side of the stall stands still, nobody can see it.
            if camera and f.frame:PointToObjectSpace(camera.CFrame.Position).Z < 3 then
                f.keeper.update(t, dt, f.near and position or nil)
                f.at.prize = f.spots.prize * cf(0, math.sin(t * 1.8) * .16, 0) * rot(0, t * 1.1, 0)
                for n = 1, 2 do
                    f.at["lantern" .. n] = f.spots["lantern" .. n] * rot(math.sin(t * 1.3 + n) * .05, 0, math.sin(t * 1.1 + n * 2) * .07)
                end
                flush(f.rig, f.at)
                local beat = math.floor(t * 3)
                if beat ~= f.beat then
                    f.beat = beat
                    for n, bulb in f.bulbs do bulb.Transparency = (n + beat) % 3 == 0 and .55 or 0 end
                end
            end
        end
        crown.at.crown = crown.mid * cf(0, math.sin(t * 1.2) * .18, 0) * rot(0, t * .7, 0)
        flush(crown.rig, crown.at)
    end)
end

return Shop
