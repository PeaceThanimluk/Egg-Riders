-- Boss gear drawn from blocks: rider outfit, pet helm, saddle, and the boss parts they are made of.
-- Rider pieces scale with each limb, so any avatar fits. The pet helm is measured from the head it sits on,
-- so every species gets its own shape with its own ears, horns or crest showing.
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearCatalog"))
local ModelFactory = require(script.Parent:WaitForChild("ModelFactory"))
local Gear = {}
local V, cf = Vector3.new, CFrame.new
local function ang(x, y, z) return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end
local hex = Color3.fromHex
local SOLID, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon

local C = {
    sand = hex("DEC796"), sandLight = hex("EBD9B0"), sandDark = hex("BFA372"),
    moss = hex("8FD62A"), mossDark = hex("69AE20"), stone = hex("8C8FA0"),
    leather = hex("7A4027"), leatherDark = hex("4B3029"), cloth = hex("4E3A33"),
    rune = hex("22EAF2"), dark = hex("241F22"), brass = hex("E2C078"), sole = hex("6B4B3E"),
}

local function newPart(name, size, color, material)
    local p = Instance.new("Part")
    p.Name, p.Size, p.Color, p.Material = "Gear" .. name, size, color, material or SOLID
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, material ~= NEON
    return p
end

-- A square spiral made of neon bars, drawn in the XY plane of `at` and facing its -Z.
local function rune(put, at, size, flip)
    local t = size * .2
    local f = flip and -1 or 1
    for _, bar in {
        { 0, .4, 1, 1 }, { -.4 * f, -.05, 2, .9 }, { .4 * f, .2, 2, .6 },
        { .12 * f, -.02, 1, .56 }, { -.12 * f, -.4, 1, .4 },
    } do
        local long = bar[4] * size
        put("Rune", bar[3] == 1 and V(long, t, .08) or V(t, long, .08), at * cf(bar[1] * size, bar[2] * size, 0), C.rune, NEON)
    end
end
-- Uneven moss tufts over a w x d area whose centre top is `at`.
local function moss(put, at, w, d, h)
    for i, m in {
        { -.28, .05, .46, .62, 1 }, { .22, -.1, .5, .56, 1.35 }, { .02, .3, .4, .4, 1.1 },
        { -.05, -.32, .38, .36, .8 }, { .42, .24, .24, .42, .7 }, { .05, .02, .3, .34, 2 },
    } do
        put("Moss", V(m[3] * w, m[5] * h, m[4] * d), at * cf(m[1] * w, m[5] * h * .5 - .03, m[2] * d), i % 2 == 0 and C.moss or C.mossDark)
    end
end

----------------------------------------------------------------------
-- RIDER PIECES. draw(put, size): put(limb, name, size, cframe, color, material), size[limb] = limb size.
----------------------------------------------------------------------
local sides = { { "Left", -1 }, { "Right", 1 } }
local function on(put, limb)
    return function(...) put(limb, ...) end
end
local riderDraw = {}

function riderDraw.GolemHelmet(put, size)
    local h = size.Head.Y
    local p = on(put, "Head")
    p("Dome", V(1.42, .5, 1.42) * h, cf(0, .5 * h, 0), C.sand)
    p("DomeTop", V(1.14, .16, 1.14) * h, cf(0, .8 * h, 0), C.sandLight)
    p("Back", V(1.42, .96, .24) * h, cf(0, -.18 * h, .59 * h), C.sandDark)
    p("Brow", V(1.5, .24, .2) * h, cf(0, .36 * h, -.66 * h), C.sandLight)
    p("Visor", V(1.2, .34, .1) * h, cf(0, .09 * h, -.59 * h), C.dark)
    p("Jaw", V(1.46, .2, .22) * h, cf(0, -.17 * h, -.64 * h), C.sandLight)
    for _, s in { -1, 1 } do
        p("Eye", V(.24, .22, .08) * h, cf(s * .27 * h, .09 * h, -.645 * h), C.rune, NEON)
        p("Side", V(.22, .98, 1.1) * h, cf(s * .61 * h, -.17 * h, .08 * h), C.sand)
        p("Guard", V(.34, .42, .34) * h, cf(s * .57 * h, -.42 * h, -.52 * h), C.sandDark)
        p("Bolt", V(.14, .26, .28) * h, cf(s * .77 * h, .1 * h, -.1 * h), C.stone)
    end
    moss(p, cf(-.08 * h, .87 * h, .02 * h), 1.0 * h, 1.0 * h, .15 * h)
    p("Moss", V(.3, .12, .34) * h, cf(.55 * h, .8 * h, .35 * h), C.moss)
end

function riderDraw.GolemArmor(put, size)
    local t = size.UpperTorso
    local p = on(put, "UpperTorso")
    p("Plate", V(t.X * 1.08, t.Y * .92, t.Z * 1.26), cf(0, t.Y * .03, 0), C.sand)
    p("Breast", V(t.X * .72, t.Y * .66, .2), cf(0, t.Y * .1, -t.Z * .66), C.sandLight)
    p("Abs", V(t.X * .6, t.Y * .2, .16), cf(0, -t.Y * .34, -t.Z * .65), C.sandDark)
    p("BackPlate", V(t.X * .8, t.Y * .7, .2), cf(0, t.Y * .08, t.Z * .66), C.sandDark)
    local gem = math.min(t.X * .34, t.Y * .42) * .72
    p("Gem", V(gem, gem, .1), cf(0, t.Y * .12, -t.Z * .66 - .12) * ang(0, 0, 45), C.rune, NEON)
    for _, s in { -1, 1 } do
        p("Strap", V(t.X * .12, t.Y * 1.0, t.Z * 1.36), cf(s * t.X * .43, t.Y * .06, 0), C.leather)
        p("Buckle", V(t.X * .15, t.Y * .1, t.Z * 1.42), cf(s * t.X * .43, t.Y * .28, 0), C.brass)
    end
    p("Band", V(t.X * 1.12, t.Y * .14, t.Z * 1.32), cf(0, -t.Y * .48, 0), C.leather)
    for _, side in sides do
        local limb, s = side[1] .. "UpperArm", side[2]
        local a = size[limb]
        local q = on(put, limb)
        q("Pad", V(a.X * 1.5, a.Y * .62, a.Z * 1.5), cf(s * a.X * .12, a.Y * .26, 0) * ang(0, 0, s * -6), C.sand)
        q("PadRim", V(a.X * 1.62, a.Y * .18, a.Z * 1.6), cf(s * a.X * .13, -a.Y * .06, 0) * ang(0, 0, s * -6), C.sandDark)
        q("Bolt", V(a.X * .26, a.Y * .24, .14), cf(s * a.X * .2, a.Y * .24, -a.Z * .8) * ang(0, 0, 14), C.stone)
        moss(q, cf(s * a.X * .12, a.Y * .56, 0) * ang(0, 0, s * -6), a.X * 1.5, a.Z * 1.45, a.Y * .16)
        q("MossDrip", V(a.X * .4, a.Y * .3, .12), cf(s * a.X * .45, a.Y * .42, -a.Z * .77), C.moss)
    end
end

function riderDraw.GolemGloves(put, size)
    for _, side in sides do
        local s = side[2]
        local a, h = size[side[1] .. "LowerArm"], size[side[1] .. "Hand"]
        local p, q = on(put, side[1] .. "LowerArm"), on(put, side[1] .. "Hand")
        p("Cuff", V(a.X * 1.28, a.Y * .16, a.Z * 1.28), cf(0, a.Y * .46, 0), C.leather)
        p("Gauntlet", V(a.X * 1.62, a.Y * .86, a.Z * 1.62), cf(s * a.X * .16, -a.Y * .06, 0), C.sand)
        p("Rim", V(a.X * 1.72, a.Y * .16, a.Z * 1.72), cf(s * a.X * .16, a.Y * .34, 0), C.sandLight)
        rune(p, cf(s * a.X * .99, -a.Y * .1, 0) * ang(0, s * -90, 0), a.Y * .58, s < 0)
        rune(p, cf(s * a.X * .16, -a.Y * .1, -a.Z * .83), a.Y * .5, s < 0)
        p("Bolt", V(a.X * .24, a.Y * .2, .12), cf(s * a.X * -.55, -a.Y * .32, -a.Z * .83), C.stone)
        q("Fist", V(h.X * 1.34, a.Y * .5, h.Z * 1.34), cf(s * h.X * .14, -h.Y * .2, 0), C.sandDark)
        q("Knuckle", V(h.X * 1.06, a.Y * .3, .16), cf(s * h.X * .14, -h.Y * .3, -h.Z * .7), C.sandLight)
    end
end

function riderDraw.GolemPants(put, size)
    local w = size.LowerTorso
    local p = on(put, "LowerTorso")
    local tall = math.max(w.Y, .38 * w.X * .5)
    p("Waist", V(w.X * 1.05, tall * 1.1, w.Z * 1.1), cf(0, -tall * .05, 0), C.cloth)
    p("Belt", V(w.X * 1.12, tall * .62, w.Z * 1.2), cf(0, tall * .2, 0), C.leather)
    p("BuckleOut", V(w.X * .3, tall * .86, .12), cf(0, tall * .2, -w.Z * .62), C.brass)
    p("BuckleIn", V(w.X * .17, tall * .46, .14), cf(0, tall * .2, -w.Z * .625), C.leatherDark)
    for _, side in sides do
        local s = side[2]
        local u, l = size[side[1] .. "UpperLeg"], size[side[1] .. "LowerLeg"]
        local a, b = on(put, side[1] .. "UpperLeg"), on(put, side[1] .. "LowerLeg")
        a("Cloth", V(u.X * 1.06, u.Y * 1.0, u.Z * 1.08), cf(0, 0, 0), C.cloth)
        a("Thigh", V(u.X * .78, u.Y * .56, .2), cf(s * u.X * .12, u.Y * .1, -u.Z * .6) * ang(0, 0, s * -7), C.sand)
        a("Hip", V(.2, u.Y * .5, u.Z * .8), cf(s * u.X * .6, u.Y * .12, 0), C.sandDark)
        a("Moss", V(u.X * .4, u.Y * .16, .14), cf(s * u.X * -.08, u.Y * .36, -u.Z * .68), C.moss)
        a("StrapLeg", V(u.X * 1.14, u.Y * .14, u.Z * 1.16), cf(0, -u.Y * .38, 0), C.leather)
        b("Cloth", V(l.X * 1.05, l.Y * .7, l.Z * 1.06), cf(0, l.Y * .16, 0), C.cloth)
        b("Knee", V(l.X * .86, l.Y * .42, .32), cf(0, l.Y * .34, -l.Z * .62), C.sandLight)
        b("KneeCap", V(l.X * .56, l.Y * .24, .16), cf(0, l.Y * .34, -l.Z * .62 - .2), C.sand)
    end
end

function riderDraw.GolemBoots(put, size)
    for _, side in sides do
        local s = side[2]
        local l, f = size[side[1] .. "LowerLeg"], size[side[1] .. "Foot"]
        local p, q = on(put, side[1] .. "LowerLeg"), on(put, side[1] .. "Foot")
        local x = s * l.X * .11 -- pushed outwards, so left and right never share a face
        p("Shaft", V(l.X * 1.18, l.Y * .52, l.Z * 1.26), cf(x, -l.Y * .24, 0), C.sand)
        p("ShaftRim", V(l.X * 1.21, l.Y * .13, l.Z * 1.4), cf(x, 0, 0), C.sandLight)
        p("MossRing", V(l.X * 1.2, l.Y * .16, l.Z * 1.44), cf(x, -l.Y * .29, 0), C.mossDark)
        for i, m in { { -.34, .3, .22 }, { .02, .36, .17 }, { .38, .28, .25 } } do
            p("Moss", V(l.X * m[2], l.Y * m[3], .1), cf(x + l.X * m[1], -l.Y * (.25 + i % 2 * .03), -l.Z * .73), C.moss)
        end
        p("Moss", V(.1, l.Y * .24, l.Z * .7), cf(x + s * l.X * .62, -l.Y * .26, l.Z * .1), C.moss)
        p("Bolt", V(l.X * .22, l.Y * .16, .12), cf(x + s * l.X * .3, -l.Y * .1, -l.Z * .68), C.stone)
        local base = l.X * .34
        q("Toe", V(f.X * 1.18, base, f.Z * 1.62), cf(x, -f.Y * .5 + base * .8, -f.Z * .16), C.sand)
        q("ToeCap", V(f.X * 1.0, base * .6, f.Z * .5), cf(x, -f.Y * .5 + base * 1.3, -f.Z * .56), C.sandLight)
        q("Sole", V(f.X * 1.2, base * .5, f.Z * 1.74), cf(x, -f.Y * .5 + base * .2, -f.Z * .16), C.sole)
    end
end

-- Limb boxes of a real character. part = what the pieces are welded to, at = box centre in that part.
local R6 = {
    UpperTorso = { "Torso", V(0, .1, 0), V(1, .8, 1) }, LowerTorso = { "Torso", V(0, -.4, 0), V(1, .2, 1) },
}
for _, name in { "Left", "Right" } do
    R6[name .. "UpperArm"] = { name .. " Arm", V(0, .22, 0), V(1, .56, 1) }
    R6[name .. "LowerArm"] = { name .. " Arm", V(0, -.2, 0), V(1, .44, 1) }
    R6[name .. "Hand"] = { name .. " Arm", V(0, -.43, 0), V(1, .14, 1) }
    R6[name .. "UpperLeg"] = { name .. " Leg", V(0, .25, 0), V(1, .5, 1) }
    R6[name .. "LowerLeg"] = { name .. " Leg", V(0, -.14, 0), V(1, .5, 1) }
    R6[name .. "Foot"] = { name .. " Leg", V(0, -.43, 0), V(1, .14, 1) }
end
local LIMBS = { "Head", "UpperTorso", "LowerTorso" }
for _, name in { "Left", "Right" } do
    for _, limb in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do table.insert(LIMBS, name .. limb) end
end

-- nil until every limb has loaded.
function Gear.frames(character)
    local frames = {}
    local r6 = character:FindFirstChild("Torso") ~= nil
    for _, limb in LIMBS do
        local map = r6 and R6[limb]
        local part = character:FindFirstChild(map and map[1] or limb)
        if not part or not part:IsA("BasePart") then return nil end
        local size, at = part.Size, V(0, 0, 0)
        if limb == "Head" then
            -- The classic head is a 2x1x1 block that shows a smaller, rounder mesh.
            local mesh = part:FindFirstChildOfClass("SpecialMesh")
            local side = mesh and mesh.MeshType == Enum.MeshType.Head and size.Y * 1.2 or math.max(size.Y, math.min(size.X, size.Z))
            size = V(side, side, side)
        elseif map then
            at, size = size * map[2], size * map[3]
        end
        frames[limb] = { part = part, at = cf(at), size = size }
    end
    return frames
end

-- Hair, hats and glasses would poke through a helmet.
local UNDER_HELMET = { "HairAttachment", "HatAttachment", "FaceFrontAttachment", "FaceCenterAttachment" }
function Gear.underHelmet(part)
    if part.Name ~= "Handle" or not part.Parent or not part.Parent:IsA("Accessory") then return false end
    for _, name in UNDER_HELMET do
        if part:FindFirstChild(name) then return true end
    end
    return false
end

-- A standing block figure for menus, feet at Y = 0.
function Gear.mannequinFrames()
    local frames = {
        Head = { at = cf(0, 5.0, 0), size = V(1.2, 1.2, 1.2) },
        UpperTorso = { at = cf(0, 3.55, 0), size = V(2, 1.6, 1) },
        LowerTorso = { at = cf(0, 2.6, 0), size = V(2, .4, 1) },
    }
    for _, side in sides do
        local s = side[2]
        local lean = cf(s * 1.02, 4.2, 0) * ang(0, 0, s * 9)
        frames[side[1] .. "UpperArm"] = { at = lean * cf(s * .5, -.5, 0), size = V(1, 1.17, 1) }
        frames[side[1] .. "LowerArm"] = { at = lean * cf(s * .5, -1.45, 0), size = V(1, 1.05, 1) }
        frames[side[1] .. "Hand"] = { at = lean * cf(s * .5, -2.1, 0), size = V(1, .3, 1) }
        local stance = cf(s * .52, 2.42, 0) * ang(0, 0, s * 5)
        frames[side[1] .. "UpperLeg"] = { at = stance * cf(0, -.55, 0), size = V(1, 1.2, 1) }
        frames[side[1] .. "LowerLeg"] = { at = stance * cf(0, -1.5, 0), size = V(1, 1.2, 1) }
        frames[side[1] .. "Foot"] = { at = stance * cf(0, -2.25, 0), size = V(1, .3, 1) }
    end
    return frames
end

-- worn: slot -> piece id. place(part, frame, offset) attaches one finished block.
function Gear.drawRider(worn, frames, parent, place)
    local size = {}
    for limb, frame in frames do size[limb] = frame.size end
    for _, slot in Catalog.RiderSlots do
        local draw = riderDraw[worn[slot] or ""]
        if draw then
            draw(function(limb, name, partSize, offset, color, material)
                local p = newPart(name, partSize, color, material)
                place(p, frames[limb], frames[limb].at * offset)
                p.Parent = parent
            end, size)
        end
    end
end

local function placeStill(part, _, at)
    part.Anchored = true
    part.CFrame = at
end

-- Block figure wearing `worn`. bare = only the pieces, no body.
function Gear.mannequin(worn, skin, bare)
    local model = Instance.new("Model")
    model.Name = "GearFigure"
    local frames = Gear.mannequinFrames()
    if not bare then
        for limb, frame in frames do
            local leg, arm = limb:find("Leg") or limb:find("Foot") or limb == "LowerTorso", limb:find("Arm") or limb:find("Hand") or limb == "Head"
            local body = newPart("Body", frame.size, arm and (skin or hex("F0BE92")) or leg and hex("3C4A66") or hex("5B7FB8"))
            body.Name = "Body" .. limb
            placeStill(body, nil, frame.at)
            body.Parent = model
            if limb == "Head" then
                local face = Instance.new("Decal")
                face.Texture, face.Face = "rbxasset://textures/face.png", Enum.NormalId.Front
                face.Parent = body
            end
        end
    end
    Gear.drawRider(worn, frames, model, placeStill)
    return model
end

----------------------------------------------------------------------
-- PET HELM AND SADDLE
----------------------------------------------------------------------
-- Heads that need room for a mane, horns or a crest. All in head units:
-- back = how far back the shell reaches (1 = whole head), lift = extra height, wide = extra width.
-- side = the same for the temples and cheek guards, so hanging ears stay free.
local HEADS = {
    Puppy = { side = .3 }, Fennec = { side = .3 },
    GoldenLion = { back = .34, wide = .02, lift = .06, nape = false, hide = { "CrownBand", "CrownPeakF_1", "CrownPeakF_2", "CrownPeakF_3", "CrownGem", "ManeInner_5" } },
    BabyDragon = { back = .62, nape = false, hide = { "CrownFlameC", "CrownFlameTip" } },
    Phoenix = { back = .5, nape = false },
    Bunny = { back = .8 }, Bear = { wide = -.1 },
}
local petDraw = {}

-- Measures the head: main box, eye line and full width, all relative to the Head joint.
local function measureHead(joint)
    local main, eyeTop, half, top = nil, nil, 0, nil
    for _, jp in joint.parts do
        if jp.part.Name == "HeadMain" then main = jp end
    end
    if not main then return nil end
    local at, size = main.localCF.Position, main.part.Size
    half, top = size.X / 2, at.Y + size.Y / 2
    for _, jp in joint.parts do
        local n, pos, s = jp.part.Name, jp.localCF.Position, jp.part.Size
        if n:find("^Eye") then eyeTop = math.max(eyeTop or -math.huge, pos.Y + s.Y / 2) end
        if n:find("^Cheek[LR]") or n:find("^CheekRuff") or n:find("^HeadCheek") then half = math.max(half, math.abs(pos.X) + s.X / 2) end
        if n == "HeadCrown" then top = math.max(top, pos.Y + s.Y / 2) end
    end
    return { at = at, size = size, half = half, top = top, eyeTop = eyeTop or at.Y + size.Y * .2 }
end

function petDraw.GolemPetHelm(rig, species, add)
    local joint = rig.joints.Head
    local m = joint and measureHead(joint)
    if not m then return end
    local style = HEADS[species] or {}
    local u = m.size.X / 2.1
    local function put(...) add(joint, ...) end
    local half = m.half + (.08 + (style.wide or 0)) * u
    local front, depth = m.at.Z - m.size.Z / 2, m.size.Z * (style.back or .92)
    local mid = front + depth / 2
    local side = m.size.Z * (style.side or style.back or .92)
    local cheek = math.min(m.size.Z * .44, side * .92)
    local cheekZ = front + math.min(m.size.Z * .3, side * .5)
    local low = m.eyeTop + .02 * u
    local high = math.max(m.top + (.14 + (style.lift or 0)) * u, low + .42 * u)
    local band = high - low
    -- Brow band with the gem plate, stepped top, temples and cheek guards.
    put("Brow", V(half * 2 + .3 * u, band, .3 * u), cf(0, low + band / 2, front - .08 * u), C.sand)
    put("BrowRim", V(half * 2 + .4 * u, band * .3, .22 * u), cf(0, low + band * .15, front - .2 * u), C.sandLight)
    put("Crest", V(.98 * u, band + .3 * u, .24 * u), cf(0, low + band / 2 + .12 * u, front - .22 * u), C.sandLight)
    put("Gem", V(.4, .4, .12) * u, cf(0, low + band / 2 + .14 * u, front - .37 * u) * ang(0, 0, 45), C.rune, NEON)
    put("Top", V(half * 2 + .14 * u, .22 * u, depth), cf(0, high - .02 * u, mid), C.sand)
    put("TopStep", V(half * 1.1, .16 * u, depth * .7), cf(0, high + .14 * u, mid - depth * .06), C.sandLight)
    local tall = m.size.Y * .56
    for _, s in { -1, 1 } do
        local x = s * (half + .1 * u)
        put("Temple", V(.24 * u, band * .9, side), cf(x, low + band * .5, front + side / 2), C.sand)
        put("Cheek", V(.26 * u, tall, cheek), cf(x + s * .02 * u, low - tall * .42, cheekZ), C.sand)
        put("CheekTip", V(.3 * u, tall * .42, cheek * .7), cf(x + s * .02 * u, low - tall * .92, cheekZ - cheek * .12), C.sandDark)
        put("Bolt", V(.14, .28, .28) * u, cf(x + s * .16 * u, low + band * .45, front + .3 * u), C.stone)
    end
    if style.nape ~= false then
        put("Nape", V(half * 1.8, m.size.Y * .5, .2 * u), cf(0, high - m.size.Y * .3, m.at.Z + m.size.Z / 2 + .04 * u), C.sandDark)
    end
    moss(put, cf(0, high + .2 * u, mid - depth * .02), .86 * u, depth * .62, .16 * u)
    put("MossEdge", V(.5, .22, .16) * u, cf(-half * .72, high - .02 * u, front - .22 * u), C.moss)
    put("MossEdge", V(.3, .3, .14) * u, cf(-half * .9, high - .08 * u, front - .24 * u), C.mossDark)
    for _, jp in joint.parts do
        if style.hide and table.find(style.hide, jp.part.Name) then rig.gearHidden[jp.part] = jp.part.Transparency end
    end
end

local SEAT_LIFT = .2 -- how much higher the rider sits than on the plain saddle
function petDraw.GolemSaddle(rig, _, add)
    local torso, spot
    for _, bp in rig.bodyParts do
        if bp.part.Name == "Torso" or bp.part.Name == "body" then torso, spot = bp.part, bp.localCF.Position end
    end
    if not torso then return end
    local W, z = torso.Size.X, .16
    local back = spot.Y + torso.Size.Y / 2
    local lift = SEAT_LIFT
    for _, bp in rig.bodyParts do
        local n = bp.part.Name
        -- Plumage and stripes lie on the back, spikes under the rider would poke through the seat.
        if n == "BackPlumage" then lift = math.max(lift, bp.localCF.Position.Y + bp.part.Size.Y / 2 - back + .06) end
        if (n:find("^SpineFlame") or n:find("^CrystalSpine")) and math.abs(bp.localCF.Position.Z - z) < 1.75 then
            rig.gearHidden[bp.part] = bp.part.Transparency
        end
    end
    rig.seatLift = lift
    local function put(...) add(nil, ...) end
    local y = back + lift -- top of the seat is y + .155, where RiderPose puts the rider
    local girthY, girthH = spot.Y - .02, torso.Size.Y + .14
    put("Girth", V(W + .12, girthH, .34), cf(0, girthY, z - .1), C.leatherDark)
    put("Blanket", V(W + .16, .14 + lift, 2.5), cf(0, back + lift / 2 - .02, z + .1), C.leatherDark)
    put("Seat", V(W * .6, .2, 1.5), cf(0, y + .055, z), C.leather)
    put("SeatBack", V(W * .56, .5, .2), cf(0, y + .36, z + .84) * ang(-24, 0, 0), C.leather)
    put("Pommel", V(W * .62, .34, .46), cf(0, y + .16, z - .98), C.sand)
    put("PommelPost", V(.42, .5, .36), cf(0, y + .5, z - .98), C.sandLight)
    put("PommelKnob", V(.86, .22, .5), cf(0, y + .84, z - .98), C.sand)
    put("Rest", V(W * .94, .72, .42), cf(0, y + .34, z + 1.2), C.sand)
    put("RestTop", V(W * .72, .42, .38), cf(0, y + .86, z + 1.26), C.sandLight)
    moss(put, cf(0, y + 1.06, z + 1.26), W * .74, .46, .13)
    for _, s in { -1, 1 } do
        put("Rail", V(W * .17, .3, 1.72), cf(s * W * .39, y + .06, z + .04), C.sand)
        local x = s * (W / 2 + .13)
        put("Flap", V(.24, .74, 1.0), cf(x, back - .2, z - .62), C.sandLight)
        put("Flap", V(.24, .74, 1.0), cf(x, back - .16, z + .84), C.sandLight)
        put("FlapMid", V(.2, .5, .5), cf(x, back - .06, z + .1), C.sandDark)
        rune(put, cf(x + s * .14, back - .18, z - .62) * ang(0, s * -90, 0), .44, s < 0)
        rune(put, cf(x + s * .14, back - .14, z + .84) * ang(0, s * -90, 0), .44, s > 0)
        for i = 0, 3 do
            put("MossTrim", V(.3, .15 + i % 2 * .08, .46), cf(x + s * .01, back - .5 - i % 2 * .03, z - .56 + i * .42), i % 2 == 0 and C.moss or C.mossDark)
        end
        put("Bolt", V(.12, .2, .2), cf(x + s * .13, back + .1, z + .14), C.stone)
        for _, dz in { -.34, .52 } do
            put("StrapLong", V(.1, .8, .22), cf(x + s * .08, back - .82, z + dz), C.leather)
            put("StirrupTop", V(.12, .1, .34), cf(x + s * .08, back - 1.22, z + dz), C.brass)
            put("StirrupSide", V(.12, .36, .09), cf(x + s * .08, back - 1.4, z + dz - .17) * ang(10, 0, 0), C.brass)
            put("StirrupSide", V(.12, .36, .09), cf(x + s * .08, back - 1.4, z + dz + .17) * ang(-10, 0, 0), C.brass)
            put("StirrupBase", V(.18, .1, .48), cf(x + s * .08, back - 1.6, z + dz), C.brass)
        end
    end
end

-- Every block made here is named Gear..., nothing else on a rig is.
local function isGear(part) return part.Name:sub(1, 4) == "Gear" end
local function drop(list)
    for i = #list, 1, -1 do
        local part = list[i].part
        if isGear(part) then
            table.remove(list, i)
            part:Destroy()
        end
    end
end

-- Puts this helm and saddle on an animal rig, replacing what it wore. "" or nil takes the piece off.
-- Call it after ModelFactory.Mutate, so gear keeps its own colours on golden and rainbow pets.
function Gear.dress(rig, species, helm, saddle)
    local key = (helm or "") .. "|" .. (saddle or "")
    if (rig.gearKey or "|") == key then return end
    rig.gearKey = key
    if rig.gearHidden then
        drop(rig.bodyParts)
        for _, joint in rig.joints do drop(joint.parts) end
        for part, transparency in rig.gearHidden do part.Transparency = transparency end
    end
    rig.gearHidden, rig.seatLift = {}, nil
    local function add(joint, name, size, offset, color, material)
        local p = newPart(name, size, color, material)
        p.Anchored = true
        p.CFrame = rig.root.CFrame * (joint and joint.pivotOffset * offset or offset)
        p.Parent = rig.model
        table.insert(joint and joint.parts or rig.bodyParts, { part = p, localCF = offset })
    end
    for _, id in { helm or "", saddle or "" } do
        if petDraw[id] then petDraw[id](rig, species, add) end
    end
    for part in rig.gearHidden do part.Transparency = 1 end
    -- The plain leather pad belongs to RiderPose and steps aside for a crafted saddle.
    for _, name in { "Saddle", "SaddleTrim" } do
        local pad = rig.model:FindFirstChild(name)
        if pad then pad.Transparency = rig.seatLift and 1 or 0 end
    end
end

----------------------------------------------------------------------
-- BOSS PARTS (loot and recipe icons), about 1.5 studs big, centred on the primary part
----------------------------------------------------------------------
local materialDraw = {}
function materialDraw.GolemShard(put)
    put(V(1.05, .8, .85), ang(14, 24, 18), C.sand)
    put(V(.7, .62, .72), cf(.42, .3, .05) * ang(-10, 40, 30), C.sandLight)
    put(V(.62, .5, .66), cf(-.42, -.26, .1) * ang(30, 10, -20), C.sandDark)
    put(V(.3, .3, .3), cf(.1, -.42, -.4) * ang(20, 30, 0), C.stone)
end
function materialDraw.GolemMoss(put)
    put(V(1.2, .3, 1), cf(0, -.35, 0), C.leather)
    put(V(1.24, .34, 1.04), cf(0, -.06, 0), C.mossDark)
    put(V(.62, .5, .6), cf(-.26, .22, .08), C.moss)
    put(V(.5, .72, .46), cf(.28, .28, -.12), C.moss)
    put(V(.34, .34, .3), cf(.05, .2, -.42), C.mossDark)
end
function materialDraw.GolemRune(put)
    put(V(1.05, 1.3, .36), ang(0, 0, 8), C.stone)
    put(V(.86, 1.1, .42), ang(0, 0, 8), C.sandDark)
    rune(function(_, size, at, color, material) put(size, at, color, material) end, ang(0, 0, 8) * cf(0, 0, -.24), .72)
end
function materialDraw.GolemCore(put)
    put(V(.86, .86, .86), ang(45, 0, 45), hex("FFB21E"), NEON)
    put(V(.5, .5, .5), ang(0, 45, 0) * cf(0, 0, 0), hex("FFF0A8"), NEON)
    for i = 0, 3 do
        put(V(.3, 1.4, .3), ang(0, i * 90 + 45, 0) * cf(0, 0, -.66) * ang(16, 0, 0), i % 2 == 0 and C.sand or C.sandDark)
    end
    put(V(.9, .24, .9), cf(0, -.68, 0), C.stone)
    put(V(.6, .2, .6), cf(0, .72, 0), C.stone)
end
function Gear.material(key)
    local model = Instance.new("Model")
    model.Name = key
    local draw = materialDraw[key]
    if draw then
        draw(function(size, at, color, material)
            local p = newPart(key, size, color, material)
            placeStill(p, nil, at)
            p.Parent = model
            model.PrimaryPart = model.PrimaryPart or p
        end)
    end
    -- Spin around the middle, whatever way the first block is turned.
    if model.PrimaryPart then model.PrimaryPart.PivotOffset = model.PrimaryPart.CFrame:Inverse() end
    return model
end

-- One piece on its own, for icons. A pet piece is cut to `species`, ears included.
function Gear.piece(id, species)
    local info = Catalog.Pieces[id]
    if info.For == "Rider" then return Gear.mannequin({ [info.Slot] = id }, nil, true) end
    local rig = ModelFactory.BuildAnimalRig("GearPiece", species)
    Gear.dress(rig, species, info.Slot == "Helm" and id or nil, info.Slot == "Saddle" and id or nil)
    ModelFactory.AnimateRig(rig, cf(), 0, 0, 0)
    for _, p in rig.model:GetDescendants() do
        if not p:IsA("BasePart") then continue end
        if not isGear(p) then
            local ear = info.Slot == "Helm" and (p.Name:find("^Ear") or p.Name:find("^Horn") or p.Name:find("^Crest"))
            if not ear then p:Destroy() end
        elseif p.Name == "GearGirth" then
            p:Destroy()
        end
    end
    return rig.model
end

-- Closed viewport picture of any model above.
function Gear.view(parent, model, x, y, size, look, zoom)
    local view = Instance.new("ViewportFrame")
    view.Name, view.BackgroundTransparency, view.BorderSizePixel = "GearView", 1, 0
    view.Position = UDim2.fromOffset(x, y)
    view.Size = type(size) == "number" and UDim2.fromOffset(size, size) or UDim2.fromOffset(size.X, size.Y)
    view.Ambient, view.LightColor = Color3.fromRGB(196, 198, 214), Color3.fromRGB(255, 246, 222)
    view.LightDirection = V(-1, -2, 1.4)
    view.ZIndex = 4
    model.Parent = view
    local at, box = model:GetBoundingBox()
    local camera = Instance.new("Camera")
    camera.FieldOfView = 30
    camera.CFrame = CFrame.lookAt(at.Position + (look or V(-.55, .28, -1)).Unit * math.max(box.X, box.Y, box.Z) * (zoom or 2.4), at.Position)
    camera.Parent = view
    view.CurrentCamera = camera
    view.Parent = parent
    return view
end

return table.freeze(Gear)
