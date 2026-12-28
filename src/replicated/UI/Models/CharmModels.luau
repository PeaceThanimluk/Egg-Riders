-- The neck charms as little 3D pendants, one builder per Shared.CharmCatalog id.
-- Used by the shop cards, the booth shelves, the riders' necks and the dice show.
-- Every pendant hangs from the origin: the gold bail is at (0,0,0), the charm reaches down to about
-- y = -2.2, is about 2 studs wide and faces -Z, the same way a character does.
local Models = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon
local BLOCK, BALL, CYLINDER = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local GOLD = "FFC52E"

-- Card gradient (top, bottom) and accent per rarity.
Models.Rarity = {
    Common = { top = "AEB9DC", bottom = "4C5674", accent = "D5DEF5", cord = "8A5A33" },
    Uncommon = { top = "4FEE66", bottom = "14752B", accent = "7DFF8C", cord = "6B4A2C" },
    Rare = { top = "3BBBFF", bottom = "1233B4", accent = "6CC8FF", cord = "D7E2F4" },
    Epic = { top = "B044FA", bottom = "4510A0", accent = "D08BFF", cord = "D7E2F4" },
    Legendary = { top = "FFD634", bottom = "A84C08", accent = "FFD541", cord = "FFC52E" },
    Mythic = { top = "FF3B4B", bottom = "76020F", accent = "FF6A76", cord = "FFC52E" },
}

local function part(m, shape, size, at, color, material)
    local p = Instance.new("Part")
    p.Shape, p.Size, p.CFrame, p.Color = shape, size, at, Color3.fromHex(color)
    p.Material = material or Enum.Material.SmoothPlastic
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.Parent = m
    return p
end
-- Block turned by `deg` in the plane of the pendant. d is its thickness front to back.
local function box(m, x, y, z, w, h, d, color, deg, material)
    return part(m, BLOCK, V(w, h, d), cf(x, y, z) * rot(0, 0, math.rad(deg or 0)), color, material)
end
-- Round plate facing the viewer.
local function disc(m, x, y, z, dia, d, color, material)
    return part(m, CYLINDER, V(d, dia, dia), cf(x, y, z) * rot(0, math.pi / 2, 0), color, material)
end
-- Upright round slice. Stacked slices make acorns and eggs.
local function slice(m, y, h, dia, color)
    return part(m, CYLINDER, V(h, dia, dia), cf(0, y, 0) * rot(0, 0, math.pi / 2), color)
end
local function ball(m, x, y, z, dia, color, material)
    return part(m, BALL, V(dia, dia, dia), cf(x, y, z), color, material)
end
-- Eight-pointed star out of two squares.
local function star(m, y, size, d, color, turn, material)
    for i = 0, 1 do box(m, 0, y, 0, size, size, d, color, (turn or 0) + i * 45, material) end
end

local BUILD = {}
function BUILD.LuckyAcorn(m)
    slice(m, -.46, .3, .3, "6E4424")
    slice(m, -.74, .32, 1.15, "8A5A33")
    slice(m, -1, .34, 1.55, "734725")
    ball(m, 0, -1.42, 0, 1.34, "E3A04A")
    ball(m, 0, -1.9, 0, .62, "C98235")
    ball(m, .3, -1.34, -.52, .26, "FFE0AE")
end
function BUILD.PawTag(m)
    disc(m, 0, -1.3, 0, 1.9, .26, "8FA3C4")
    disc(m, 0, -1.3, 0, 1.66, .34, "EEF4FF")
    disc(m, 0, -1.52, 0, .7, .46, "3F78F0")
    for _, toe in { { -.52, -1.12 }, { -.19, -.86 }, { .19, -.86 }, { .52, -1.12 } } do
        disc(m, toe[1], toe[2], 0, .34, .46, "3F78F0")
    end
end
function BUILD.CatBell(m)
    ball(m, 0, -1.36, 0, 1.5, GOLD)
    slice(m, -1.32, .16, 1.6, "D98612")
    box(m, 0, -1.92, -.42, .14, .36, .44, "4A2A10", 0)
    ball(m, 0, -1.66, -.62, .28, "4A2A10")
    box(m, .34, -.96, -.56, .2, .3, .12, "FFF1B8", 20)
    for _, s in { -1, 1 } do box(m, s * .44, -.52, -.06, .62, .44, .34, "FF4B5F", s * 16) end
    box(m, 0, -.52, -.1, .28, .36, .44, "C6263B")
end
function BUILD.CloverLeaf(m)
    for i = 0, 3 do
        local deg = 45 + i * 90
        local x, y = math.cos(math.rad(deg)), math.sin(math.rad(deg))
        -- Each leaf is a heart: a square with two round lobes on its outer end.
        box(m, x * .46, -1.28 + y * .46, 0, .58, .58, .34, "35C552")
        for _, s in { -1, 1 } do
            disc(m, x * .62 - y * s * .22, -1.28 + y * .62 + x * s * .22, 0, .58, .37, "46DD63")
        end
        box(m, x * .5, -1.28 + y * .5, 0, .1, .62, .44, "1F9A3D", deg - 90)
    end
    box(m, .2, -2.1, 0, .16, .7, .24, "1F9A3D", 18)
    disc(m, 0, -1.28, 0, .34, .5, "B9FF9A")
end
function BUILD.LuckyBone(m)
    local tilt = math.rad(38)
    local function at(x, y) return x * math.cos(tilt) - y * math.sin(tilt), -1.32 + x * math.sin(tilt) + y * math.cos(tilt) end
    box(m, 0, -1.32, 0, .48, 1.3, .4, "FFF3D2", 38)
    for _, s in { -1, 1 } do
        for _, side in { -1, 1 } do
            local x, y = at(side * .28, s * .74)
            disc(m, x, y, 0, .64, .44, "FFF9E6")
        end
    end
    box(m, 0, -1.32, 0, .62, .3, .5, "F0495C", 38)
end
function BUILD.SpeckledEgg(m)
    ball(m, 0, -1.5, 0, 1.5, "FFF4DA")
    ball(m, 0, -1.2, 0, 1.3, "FFF4DA")
    ball(m, 0, -.92, 0, .98, "FFF4DA")
    for _, side in { -1, 1 } do
        ball(m, -.34 * side, -1.06, .42 * side, .36, "58B8FF")
        ball(m, .32 * side, -1.5, .56 * side, .44, "FF7FB2")
        ball(m, -.28 * side, -1.82, .5 * side, .32, "7CDD55")
        ball(m, .24 * side, -.8, .28 * side, .26, "FFC52E")
    end
end
function BUILD.Horseshoe(m)
    for i = 0, 8 do
        local a = math.rad(-132 + i * 33)
        local x, y = math.sin(a) * .7, -1.32 + math.cos(a) * .78
        box(m, x, y, 0, .52, .42, .34, i % 2 == 0 and "D7E1F2" or "BCC9E0", -math.deg(a))
        if i % 2 == 1 then box(m, x, y, 0, .14, .2, .42, "56688F", -math.deg(a)) end
    end
    for _, s in { -1, 1 } do box(m, s * .5, -1.98, 0, .5, .24, .42, GOLD, s * -20) end
end
function BUILD.HoneyComb(m)
    local function cell(x, y, honey)
        for i = 0, 2 do
            box(m, x, y, 0, 1.02, .59, .3, "C06E0C", i * 60)
            box(m, x, y, 0, .76, .44, .4, honey, i * 60)
        end
    end
    cell(0, -.94, "FFB52B")
    cell(-.5, -1.8, "FFD45C")
    cell(.5, -1.8, "FFB52B")
    ball(m, .5, -2.3, 0, .3, "FFC43A")
end
function BUILD.SeaShell(m)
    for i = -2, 2 do
        local a = math.rad(i * 25)
        local x, y = math.sin(a), math.cos(a)
        local tone = i % 2 == 0 and "FF8FBE" or "FFC4DC"
        local d = .3 + (2 - math.abs(i)) * .06
        box(m, x * .62, -1.84 + y * .62, 0, .44, 1.2, d, tone, -math.deg(a))
        disc(m, x * 1.18, -1.84 + y * 1.18, 0, .46, d + .02, tone)
    end
    box(m, 0, -1.88, 0, .8, .3, .5, "E9689F")
    ball(m, 0, -1.56, -.24, .46, "FFFFFF")
end
function BUILD.FrostFlake(m)
    for i = 0, 5 do
        local a = math.rad(i * 60)
        local x, y = math.sin(a), math.cos(a)
        box(m, x * .5, -1.32 + y * .5, 0, .2, 1, .26, "BDF1FF", -i * 60)
        for _, s in { -1, 1 } do
            local bx, by = x * .62 + y * s * .15, y * .62 - x * s * .15
            box(m, bx, -1.32 + by, 0, .13, .42, .22, "7FDCFF", -i * 60 - s * 50)
        end
    end
    box(m, 0, -1.32, 0, .48, .48, .4, "FFFFFF", 45, NEON)
end
function BUILD.StormBolt(m)
    disc(m, 0, -1.32, 0, 1.94, .2, "7C9BFF")
    disc(m, 0, -1.32, 0, 1.72, .28, "24347F")
    for _, z in { -.18, .18 } do -- the lower half starts to the side of the upper one, which makes the zigzag
        box(m, -.06, -.96, z, .34, .84, .14, "FFE438", -24, NEON)
        box(m, 0, -1.32, z, .8, .24, .16, "FFE438", -8, NEON)
        box(m, .08, -1.68, z, .28, .84, .14, "FFE438", -24, NEON)
    end
end
function BUILD.MoonCrescent(m)
    for i = -5, 5 do
        local a = math.rad(180 + i * 27)
        local w = .14 + .42 * math.cos(math.rad(i * 16))
        box(m, math.cos(a) * .66, -1.34 + math.sin(a) * .74, 0, w, .44, .2 + w * .3, i % 2 == 0 and "FFE9A0" or "FFDC7A", i * 27)
    end
    for _, s in { { .3, -1.3, .42 }, { .62, -.84, .22 }, { .56, -1.82, .18 } } do
        for turn = 0, 1 do box(m, s[1], s[2], 0, s[3], s[3], .3, "FFFFFF", turn * 45, NEON) end
    end
end
function BUILD.MysticEye(m)
    box(m, 0, -1.34, 0, 1.36, 1.36, .24, GOLD, 45)
    box(m, 0, -1.34, 0, 1.14, 1.14, .32, "5A1FC4", 45)
    disc(m, 0, -1.34, 0, 1.02, .42, "FFFFFF")
    disc(m, 0, -1.34, 0, .7, .5, "2FC4FF", NEON)
    disc(m, 0, -1.34, 0, .36, .58, "120D22")
    disc(m, .13, -1.2, 0, .15, .66, "FFFFFF")
    for i = 0, 3 do
        local a = math.rad(i * 90)
        ball(m, math.cos(a) * .96, -1.34 + math.sin(a) * .96, 0, .3, "FF6BF0", NEON)
    end
end
function BUILD.NovaStar(m)
    star(m, -1.34, 1.34, .2, "6E2CF0")
    star(m, -1.34, 1.06, .3, "FF5FE6", 22.5)
    star(m, -1.34, .66, .42, "FFE0FF", 0, NEON)
    ball(m, 0, -1.34, 0, .56, "FFFFFF", NEON)
end
function BUILD.GolemHeart(m)
    box(m, 0, -1.42, 0, 1.12, 1.12, .5, "7F8A9C", 45)
    for _, s in { -1, 1 } do
        disc(m, s * .42, -1, 0, 1.02, .54, "8E99AB")
        box(m, s * .56, -.55, 0, .52, .2, .6, "58C24A", s * -22)
        box(m, s * .88, -.84, 0, .2, .4, .6, "45A83A", s * 6)
    end
    for _, z in { -.28, .28 } do
        box(m, 0, -1.26, z, .5, .5, .12, "4EFF94", 45, NEON)
        box(m, -.42, -1.06, z, .1, .4, .06, "4EFF94", 52, NEON)
        box(m, .44, -1.36, z, .1, .4, .06, "4EFF94", 40, NEON)
        box(m, .06, -1.78, z, .1, .34, .06, "4EFF94", -12, NEON)
    end
end
function BUILD.SunCrest(m) -- the same sun as on the plaza floor
    disc(m, 0, -1.34, 0, 2, .2, "B97F3F")
    disc(m, 0, -1.34, 0, 1.84, .26, "FFF0C7")
    disc(m, 0, -1.34, 0, 1.6, .32, "22D6C4")
    star(m, -1.34, 1.02, .4, "FFF8E2")
    disc(m, 0, -1.34, 0, .8, .5, "FFC61F", NEON)
end
function BUILD.PhoenixPlume(m)
    local tones = { "FFE45A", "FF9A2B", "FF6A2A", "F2402F", "DB2440", "B0164C" }
    local reach = { .4, .56, .68, .7, .6, .44 }
    for i, tone in tones do
        local y = -.44 - i * .25
        for _, s in { -1, 1 } do
            box(m, s * reach[i] * .5, y, 0, reach[i] + .16, .3, .22, tone, s * 34)
        end
    end
    box(m, 0, -1.26, 0, .12, 1.8, .32, "FFF3B0")
    disc(m, 0, -2.02, 0, .62, .34, "FF4F2A")
    disc(m, 0, -2.02, 0, .4, .42, "FFE45A", NEON)
    disc(m, 0, -2.02, 0, .18, .5, "E8263A")
end
function BUILD.DragonSoul(m)
    box(m, 0, -1.4, 0, 1.02, 1.02, .5, "FF1F3F", 45, NEON)
    box(m, 0, -1.4, 0, .62, .62, .62, "FF9A8A", 45, NEON)
    box(m, 0, -.5, 0, .84, .26, .52, GOLD)
    for _, s in { -1, 1 } do
        box(m, s * .54, -.68, 0, .3, .62, .46, "2B2142", s * 48)
        box(m, s * .84, -1.18, 0, .28, .74, .46, "3A2D58", s * 6)
        box(m, s * .7, -1.74, 0, .26, .6, .46, "2B2142", s * -34)
        box(m, s * .38, -2.06, 0, .2, .46, .4, GOLD, s * -62)
        box(m, s * .5, -.3, 0, .18, .46, .3, GOLD, s * -30)
        ball(m, s * .84, -1.18, -.2, .2, "FF1F3F", NEON)
    end
end

function Models.build(id)
    local m = Instance.new("Model")
    m.Name = "NeckCharm_" .. id
    local bail = part(m, CYLINDER, V(.26, .46, .46), cf(), GOLD)
    bail.Name = "Bail"
    box(m, 0, -.27, 0, .18, .32, .2, GOLD)
    BUILD[id](m)
    m.PrimaryPart = bail
    return m
end

-- A pendant in a ViewportFrame. orbit(angle) walks the camera around it, which costs one property a frame.
function Models.view(parent, id, x, y, size)
    local view = Instance.new("ViewportFrame")
    view.Name = "Charm"
    view.Position, view.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(size, size)
    view.BackgroundTransparency, view.BorderSizePixel, view.ZIndex = 1, 0, 4
    view.Ambient, view.LightColor = Color3.fromRGB(165, 167, 180), Color3.fromRGB(208, 203, 186)
    view.LightDirection = V(.6, -1.4, 1.6)
    local model = Models.build(id)
    for _, p in model:GetChildren() do
        -- Neon ignores the light in here and comes out about twice as bright, which turns green into cyan.
        if p.Material == NEON then p.Material = Enum.Material.SmoothPlastic end
    end
    model.Parent = view
    local camera = Instance.new("Camera")
    camera.FieldOfView = 28
    camera.Parent = view
    view.CurrentCamera = camera
    local focus = V(0, -1.12, 0)
    local function orbit(angle)
        camera.CFrame = CFrame.lookAt(focus + V(math.sin(angle) * 5.9, .7, -math.cos(angle) * 5.9), focus)
    end
    orbit(0)
    view.Parent = parent
    return view, orbit
end

return Models
