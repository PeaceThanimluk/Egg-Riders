-- The Charm Shop: a market stall on the sun in the middle of the plaza (HollowLobby.VillageGreen), built from the
-- same studded blocks and oak as the pen gates. People reach the plaza from every side, so it has two fronts, back to back.
-- Built on each client like the houses and gates. Walking into a dashed square opens the shop window;
-- buying is checked by the server, so nothing in here has to be trusted.
-- The keepers live in World/Shopkeeper; this file only tells them when somebody comes or goes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local worldRoot = script.Parent.Parent
local modulesRoot = worldRoot.Parent
local Models = require(modulesRoot:WaitForChild("Models"):WaitForChild("CharmModels"))
local Keeper = require(worldRoot:WaitForChild("Renderers"):WaitForChild("Shopkeeper"))
local Price = require(modulesRoot:WaitForChild("Models"):WaitForChild("UpgradeSign")).price
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Catalog"):WaitForChild("CharmCatalog"))
local Shop = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }

local CENTER = V(0, .72, 0) -- top of the sun, which is also where LobbySpawn sits
local HALF_W, DEPTH = 8.4, 5.2 -- half the counter width, and centre wall to counter
local ROOF_W, ROOF_D, EAVE, STRIPES = 20.3, 16.4, 10.9, 7
local ZONE = { x = 6.6, near = DEPTH + 1.6, far = DEPTH + 7.6 } -- dashed square, measured from the centre
local DWELL = .18 -- seconds inside before the window opens, so riders can cut across
local NEAR = 120 -- the stall only moves for someone this close
local HELLO, FORGET = 30, 40 -- a keeper greets someone this close, and lets them go this far away
local AGAIN = 8 -- seconds before the same keeper says hello again

local GREEN, DARKGREEN, CREAM, INK = "2FA84A", "1F7A36", "F6EBD0", "372C3D"
local OAK, FOOT, RAIL, CAP, SIGN, TRIM = "A75C33", "73442E", "D9904A", "FFC979", "653825", "FFC479" -- the pen gates' colours

local WELCOME = { "Hi, %s!", "Welcome, %s!", "Hey %s! Feeling lucky?" }
local BACK = { "Back again? Yay!", "Forgot something?" }
local GOODBYE = { "Bye bye, %s!", "See you soon, %s!", "Good luck out there!" }

---------------------------------------------------------------- pieces
-- Same building blocks as the pen gates and houses: bare wood for timber, studded plastic for the rest.
local function block(m, name, size, at, color, material, solid)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame, p.Color = name, size, at, Color3.fromHex(color)
    p.Material = material or M.Plastic
    for _, face in FACES do p[face] = material and Enum.SurfaceType.Smooth or Enum.SurfaceType.Studs end
    p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery = true, false, solid == true, solid == true
    p.CastShadow = math.max(size.X, size.Y, size.Z) > 1.6
    p.Parent = m
    return p
end
local function wood(m, name, size, at, color, solid) return block(m, name, size, at, color, M.Wood, solid) end
local function flat(m, name, size, at, color) return block(m, name, size, at, color, M.SmoothPlastic) end

local function write(board, text, font, color, position, size)
    local gui = board:FindFirstChildOfClass("SurfaceGui")
    if not gui then
        gui = Instance.new("SurfaceGui")
        gui.Face, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Front, .4, 330
        gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
        gui.Parent = board
    end
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency, t.TextScaled, t.Font = 1, true, font
    t.Text, t.TextColor3 = text, Color3.fromHex(color)
    t.Position, t.Size = position or UDim2.fromScale(.06, .08), size or UDim2.fromScale(.88, .84)
    t.Parent = gui
    return t
end

-- Things that move every frame are collected here and moved in one go.
local function mover() return { parts = {}, frames = {}, offsets = {} } end
local function carry(rig, item, pivot)
    for _, p in item:GetChildren() do
        local i = #rig.parts + 1
        rig.parts[i], rig.offsets[i], rig.frames[i] = p, pivot:ToObjectSpace(p.CFrame), p.CFrame
    end
end
local function flush(rig, at) -- at: where the pivot is now
    for i, offset in rig.offsets do rig.frames[i] = at * offset end
    workspace:BulkMoveTo(rig.parts, rig.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- set dressing
local function clover(m, at)
    wood(m, "PlaqueFrame", V(4, 4, .4), at * cf(0, 0, .12), TRIM)
    flat(m, "Plaque", V(3.5, 3.5, .4), at, CREAM)
    for i = 0, 3 do -- leaves point up, down and to the sides, two blocks each so they read as hearts
        local leaf = at * rot(0, 0, i * math.pi / 2) * cf(0, .82, -.3)
        flat(m, "Leaf", V(1.1, .62, .3), leaf * cf(0, .2, 0), GREEN)
        flat(m, "LeafTip", V(.62, .55, .3), leaf * cf(0, -.36, 0), GREEN)
    end
    flat(m, "Stem", V(.26, 1.1, .24), at * cf(.62, -1.02, -.28) * rot(0, 0, .7), DARKGREEN)
end

local function crate(m, at, s, solid)
    wood(m, "Crate", V(s, s, s), at * cf(0, s / 2, 0), RAIL, solid)
    for _, y in { .17, s - .17 } do wood(m, "CrateRim", V(s + .2, .34, s + .2), at * cf(0, y, 0), OAK) end
    wood(m, "CrateSlat", V(.34, s * 1.2, .14), at * cf(0, s / 2, -s / 2 - .04) * rot(0, 0, .8), OAK)
end

local function planter(m, at)
    block(m, "Pot", V(1.8, 1.2, 1.8), at * cf(0, .6, 0), "C4673F", nil, true)
    flat(m, "PotRim", V(2.1, .4, 2.1), at * cf(0, 1.25, 0), "DB7D50")
    block(m, "Bush", V(2, 1.3, 1.9), at * cf(0, 2.1, 0), "2F9E4A")
    block(m, "Bush", V(1.3, .9, 1.3), at * cf(.3, 3.05, .1), "46BE5C")
    for i, bud in { { -.6, 2.85, -.5 }, { .75, 2.3, -.95 }, { .35, 3.6, -.3 } } do
        flat(m, "Flower", V(.62, .62, .3), at * cf(bud[1], bud[2], bud[3]) * rot(-.3, 0, i), "FFFFFF")
        flat(m, "FlowerEye", V(.26, .26, .36), at * cf(bud[1], bud[2], bud[3]) * rot(-.3, 0, i), "F2B61F")
    end
end

local function sack(m, at, solid)
    block(m, "Sack", V(1.9, 1.9, 1.5), at * cf(0, .95, 0), "E8C27A", M.Fabric, solid)
    flat(m, "SackCord", V(1.05, .2, .95), at * cf(0, 1.98, 0), "8A5A33")
    block(m, "SackTop", V(1.3, .45, 1.1), at * cf(0, 2.28, 0), "F3D79B", M.Fabric)
end

local function barrel(m, at)
    for i = 0, 1 do -- two blocks a half turn apart make the round of a barrel
        local turn = at * rot(0, i * math.pi / 4, 0)
        wood(m, "Barrel", V(1.9, 2.4, 1.9), turn * cf(0, 1.2, 0), RAIL, i == 0)
        for _, y in { .5, 1.9 } do flat(m, "Hoop", V(2.02, .26, 2.02), turn * cf(0, y, 0), "59606E") end
    end
    flat(m, "Coins", V(1.5, .3, 1.5), at * cf(0, 2.5, 0) * rot(0, .3, 0), "E89B1C")
    flat(m, "Coin", V(.7, .16, .7), at * cf(.25, 2.72, -.2) * rot(.1, .5, .12), "FFC52E")
    flat(m, "Coin", V(.7, .16, .7), at * cf(-.4, 2.7, .2) * rot(-.1, 1.1, -.15), "FFC52E")
end

-- The same lamp as on the pen gates, on a bracket.
local function lantern(m, at)
    wood(m, "LampArm", V(.4, .4, 1.9), at * cf(0, 1.2, .75), FOOT)
    flat(m, "LampCap", V(1.5, .25, 1.5), at * cf(0, .82, 0), INK)
    flat(m, "LampBase", V(1.5, .2, 1.5), at * cf(0, -.72, 0), INK)
    for _, x in { -1, 1 } do for _, z in { -1, 1 } do flat(m, "LampRib", V(.18, 1.4, .18), at * cf(x * .6, .05, z * .6), INK) end end
    local glow = block(m, "Lamp", V(1.15, 1.3, 1.15), at * cf(0, .05, 0), "FFDC7A", M.Neon)
    local light = Instance.new("PointLight")
    light.Color, light.Range, light.Brightness, light.Parent = Color3.fromHex("FFD98A"), 12, .9, glow
end

-- Chalkboard with three things from this side and what they cost.
local function menu(m, at, items)
    wood(m, "MenuFrame", V(3, 3.9, .25), at * cf(0, 1.85, 0) * rot(.16, 0, 0), OAK)
    wood(m, "MenuLeg", V(2.6, 3.7, .2), at * cf(0, 1.75, 1.05) * rot(-.2, 0, 0), FOOT)
    local slate = flat(m, "MenuSlate", V(2.5, 3.1, .1), at * cf(0, 2, -.1) * rot(.16, 0, 0), "2C3331")
    write(slate, "Today's charms", Enum.Font.PatrickHand, "FFE48A", UDim2.fromScale(.06, .04), UDim2.fromScale(.88, .2))
    for i, item in items do
        write(slate, item.Name, Enum.Font.PatrickHand, "F4F4EC", UDim2.fromScale(.06, .06 + i * .22), UDim2.fromScale(.56, .17)).TextXAlignment = Enum.TextXAlignment.Left
        write(slate, Price(item.Price), Enum.Font.PatrickHand, "A8E89A", UDim2.fromScale(.64, .06 + i * .22), UDim2.fromScale(.3, .17)).TextXAlignment = Enum.TextXAlignment.Right
    end
end

---------------------------------------------------------------- one front
-- o looks out of the stall along -Z. side: 1 has the cheaper half of the catalog, 2 the better half.
-- The two fronts share the carpentry, but each keeper has his own clutter.
local function front(model, o, side)
    -- Posts, low walls and the counter. Only these stop a player.
    for _, s in { -1, 1 } do
        local foot = o * cf(s * HALF_W, .5, -DEPTH)
        wood(model, "Post", V(1.5, 9.9, 1.5), foot * cf(0, 4.95, 0), OAK, true)
        flat(model, "PostFoot", V(2, 1, 2), foot * cf(0, .5, 0), FOOT)
        flat(model, "PostBand", V(1.75, .5, 1.75), foot * cf(0, 7.4, 0), GREEN)
        wood(model, "Brace", V(.7, 2.7, .7), o * cf(s * (HALF_W - 1.5), 9, -DEPTH) * rot(0, 0, s * .78), OAK)
        wood(model, "SideWall", V(.6, 2.7, DEPTH - .5), o * cf(s * HALF_W, 1.9, -DEPTH / 2 - .1), RAIL, true)
        wood(model, "SideRail", V(1, .4, DEPTH - 1), o * cf(s * HALF_W, 3.4, -DEPTH / 2 + .1), CAP)
    end
    wood(model, "Beam", V(HALF_W * 2 + 2.2, 1.1, 1.2), o * cf(0, 10.3, -DEPTH), OAK)
    block(model, "Counter", V(HALF_W * 2 - 1, 2.7, .7), o * cf(0, 1.9, -DEPTH), FOOT, M.SmoothPlastic, true)
    wood(model, "CounterTop", V(HALF_W * 2 - .5, .5, 2.2), o * cf(0, 3.42, -DEPTH - .2), CAP, true)
    flat(model, "CounterFoot", V(HALF_W * 2 - 1.6, .5, .5), o * cf(0, .8, -DEPTH - .6), FOOT)
    -- Planks of whatever width was lying around.
    local x = -HALF_W + 1
    for i, w in side == 1 and { 3.3, 2.5, 3.5, 2.1, 3.4 } or { 2.2, 3.4, 2.9, 3.6, 2.7 } do
        wood(model, "Plank", V(w - .08, 2.45, i % 2 == 0 and .3 or .4), o * cf(x + w / 2, 1.95, -DEPTH - .5), i % 2 == 0 and "C67F3E" or RAIL)
        x += w
    end

    -- Pixel scallops along the edge of the roof.
    local band = ROOF_W / STRIPES
    for i = 1, STRIPES do
        local color = i % 2 == 1 and GREEN or CREAM
        local at = o * cf((i - (STRIPES + 1) / 2) * band, EAVE, -ROOF_D / 2 + .2)
        flat(model, "Flap", V(band, .8, .4), at * cf(0, -.4, 0), color)
        flat(model, "FlapTip", V(band * .56, .45, .4), at * cf(0, -1.02, 0), color)
    end

    -- Painted board, nailed up off-centre and not quite level.
    local sign = o * cf(1.9, EAVE + 3.1, -ROOF_D / 2 + 1.1) * rot(0, 0, side == 1 and .03 or -.025)
    for _, s in { -1, 1 } do wood(model, "SignLeg", V(.6, 1.6, .5), sign * cf(s * 3.2, -1.8, .2), FOOT) end
    wood(model, "SignFrame", V(10.2, 3.3, .6), sign * cf(0, 0, .15), TRIM)
    local face = flat(model, "SignBoard", V(9.6, 2.7, .6), sign, SIGN)
    write(face, "CHARMS", Enum.Font.FredokaOne, "FFF1C9", UDim2.fromScale(.05, .08), UDim2.fromScale(.74, .84))
    clover(model, sign * cf(-5.1, .1, -.5) * rot(0, 0, .1))

    -- A few real charms on hooks, boxes of stock on the shelf below.
    local each = math.ceil(#Catalog.List / 2)
    local first = (side - 1) * each
    wood(model, "HookRail", V(HALF_W * 2 - 1.4, .4, .4), o * cf(0, 9, -1.2), FOOT)
    for i, at in side == 1 and { -6.2, -3.3, 3.3 } or { -6.1, -3.2, 2.9 } do
        local charm = Models.build(Catalog.List[first + i * 2].Id)
        charm:ScaleTo(1.15)
        charm:PivotTo(o * cf(at, 8.55, -1.5) * rot(0, 0, (i - 2) * .05))
        charm.Parent = model
    end
    wood(model, "Shelf", V(HALF_W * 2 - 1.2, .4, 1.6), o * cf(0, 4.5, -1.1), CAP)
    for i, box in side == 1 and { { 6.5, 1.9, 1.5 }, { 4.7, 1.4, .9 }, { -6.3, 1.6, 1 } } or { { -6.6, 1.5, 1.1 }, { -5, 1.5, 1.6 }, { 5.2, 2.1, 1.1 } } do
        local at = o * cf(box[1], 4.7, -1.1) * rot(0, (i - 2) * .12, 0)
        flat(model, "Box", V(box[2], box[3], 1.2), at * cf(0, box[3] / 2, 0), "B58552")
        flat(model, "BoxLid", V(box[2] + .16, .32, 1.36), at * cf(0, box[3], 0), ({ GREEN, "D9534F", "F2B61F" })[i])
    end

    -- The best one of the side hangs on a stand on the counter.
    local rig = mover()
    local stand = o * cf(5.4, 3.67, -DEPTH - .2)
    wood(model, "Stand", V(2.1, .3, 1.5), stand * cf(.1, .15, 0), FOOT)
    wood(model, "StandPole", V(.35, 3.3, .35), stand * cf(.95, 1.9, .2), OAK)
    wood(model, "StandArm", V(1.7, .35, .35), stand * cf(.25, 3.4, .2), OAK)
    local hook = stand * cf(-.15, 3.05, .2)
    local prize = Models.build(Catalog.List[math.min(first + each, #Catalog.List)].Id)
    prize:ScaleTo(1.05)
    prize:PivotTo(hook)
    carry(rig, prize, hook)
    prize.Parent = model

    if side == 1 then
        wood(model, "Mend", V(3.4, .6, .14), o * cf(3.4, 2.1, -DEPTH - .74) * rot(0, 0, .2), CAP) -- somebody leaned on this one
        for _, s in { -1, 1 } do flat(model, "Nail", V(.18, .18, .1), o * cf(3.4, 2.1, -DEPTH - .84) * rot(0, 0, .2) * cf(s * 1.4, 0, 0), INK) end
        for i = 0, 2 do flat(model, "CoinPile", V(.7, .18, .7), o * cf(-5.2 + i * .05, 3.77 + i * .18, -DEPTH - .5) * rot(0, i * .5, 0), i == 1 and "E89B1C" or "FFC52E") end
        crate(model, o * cf(HALF_W + 3, -.15, -DEPTH + 1.6) * rot(0, .15, 0), 2.4, true)
        crate(model, o * cf(HALF_W + 2.8, 2.25, -DEPTH + 1.8) * rot(0, -.35, 0), 1.7)
        planter(model, o * cf(-HALF_W - 2.8, -.15, -DEPTH + 1.3) * rot(0, -.1, 0))
        lantern(model, o * cf(-HALF_W, 7.1, -DEPTH - 2.1))
        menu(model, o * cf(-HALF_W - 2.3, -.15, -DEPTH - 4.2) * rot(0, -.45, 0), { Catalog.List[first + 1], Catalog.List[first + 4], Catalog.List[first + 7] })
    else
        sack(model, o * cf(-HALF_W - 2.7, -.15, -DEPTH + 1.4) * rot(0, .25, 0), true)
        sack(model, o * cf(-HALF_W - 2.9, -.15, -DEPTH + 3.4) * rot(0, -.4, .1))
        barrel(model, o * cf(HALF_W + 2.8, -.15, -DEPTH + 1.3))
        wood(model, "Broom", V(.28, 5.4, .28), o * cf(-HALF_W + .1, 3.3, -DEPTH - 1.5) * rot(-.17, 0, .05), CAP)
        flat(model, "BroomHead", V(1.2, 1, .5), o * cf(-HALF_W + .2, .9, -DEPTH - 1.95) * rot(-.17, 0, .05), "E0B24C")
        lantern(model, o * cf(HALF_W, 7.1, -DEPTH - 2.1))
    end

    -- Glowing dashes around the spot that opens the window.
    local dashes = {}
    local function dash(dx, z, w, d)
        local p = block(model, "Dash", V(w, .1, d), o * cf(dx, .02, -z), "FFFFFF", M.Neon)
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
        frame = o, dashes = dashes, rig = rig, hook = hook, glow = 0,
        keeper = Keeper.new(model, o * cf(0, 2.35, -DEPTH + 2.2), side, side == 1 and "CloverLeaf" or "SunCrest"),
        near = false, met = -AGAIN, waved = false,
    }
end

local fronts = {}
local function build(parent)
    local model = Instance.new("Model")
    model.Name = "CharmShop"
    local o = cf(CENTER)
    local w, d = HALF_W * 2 + 3, DEPTH * 2 + 2.6
    block(model, "Deck", V(w, .7, d), o * cf(0, .2, 0), RAIL, nil, true)
    for _, s in { -1, 1 } do
        flat(model, "DeckEdge", V(w + .9, .9, .9), o * cf(0, .12, s * d / 2), FOOT)
        flat(model, "DeckEdge", V(.9, .9, d - .9), o * cf(s * w / 2, .12, 0), FOOT)
    end
    -- Shared by both fronts. Not solid: LobbySpawn is right here, and the counters already close the stall.
    local x = -HALF_W
    for i, wide in { 3.7, 2.8, 3.9, 3, 3.4 } do
        wood(model, "Wall", V(wide, EAVE - .5, i % 2 == 0 and .4 or .56), o * cf(x + wide / 2, EAVE / 2 + .25, 0), i % 2 == 0 and "B9743C" or "CB8546")
        x += wide
    end
    -- Stepped roof like the houses, painted in stripes. One slab covers both fronts.
    local band, steps, rise = ROOF_W / STRIPES, 5, .95
    for i = 1, STRIPES do
        for k = 0, steps - 1 do
            block(model, "Roof", V(band, rise, ROOF_D * (1 - k / steps)), o * cf((i - (STRIPES + 1) / 2) * band, EAVE + rise * (k + .5), 0), i % 2 == 1 and (k % 2 == 0 and GREEN or "2B9C44") or (k % 2 == 0 and CREAM or "EADDBD"))
        end
    end
    wood(model, "Ridge", V(ROOF_W + .9, .6, 1.5), o * cf(0, EAVE + rise * steps + .1, 0), "844427")
    -- Small boards under the eaves for people who come from the sides.
    for _, s in { -1, 1 } do
        wood(model, "RidgePost", V(1.2, EAVE - .5, 1.2), o * cf(s * HALF_W, EAVE / 2 + .25, 0), OAK)
        local at = o * rot(0, s * math.pi / 2, 0) * cf(0, EAVE - 1.9, -ROOF_W / 2 + .3)
        for _, k in { -1, 1 } do flat(model, "SideSignHook", V(.16, 1.2, .16), at * cf(k * 2, 1.3, 0), INK) end
        write(wood(model, "SideSign", V(5.4, 1.8, .4), at, SIGN), "CHARMS", Enum.Font.FredokaOne, "FFF1C9")
    end
    fronts[1] = front(model, o, 1) -- faces the forest road
    fronts[2] = front(model, o * rot(0, math.pi, 0), 2)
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
                flush(f.rig, f.hook * rot(0, math.sin(t * .9) * .35, math.sin(t * 1.4) * .06)) -- turns a little on its hook
            end
        end
    end)
end

return Shop
