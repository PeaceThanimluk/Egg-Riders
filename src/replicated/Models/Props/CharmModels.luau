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
-- Polished surface, for metal and gems.
local function shine(p, amount)
    p.Reflectance = amount or .06
    return p
end
-- Block turned by `deg` in the plane of the pendant. d is its thickness front to back.
local function box(m, x, y, z, w, h, d, color, deg, material)
    return part(m, BLOCK, V(w, h, d), cf(x, y, z) * rot(0, 0, math.rad(deg or 0)), color, material)
end
-- Stretched ball, the soft shape most of the charms are made of. Same arguments as box.
local function oval(m, x, y, z, w, h, d, color, deg)
    local p = box(m, x, y, z, w, h, d, color, deg)
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.Sphere
    mesh.Parent = p
    return p
end
-- Round plate facing the viewer.
local function disc(m, x, y, z, dia, d, color, material)
    return part(m, CYLINDER, V(d, dia, dia), cf(x, y, z) * rot(0, math.pi / 2, 0), color, material)
end
-- Round stick. deg 0 stands up.
local function stick(m, x, y, z, long, dia, color, deg)
    return part(m, CYLINDER, V(long, dia, dia), cf(x, y, z) * rot(0, 0, math.rad((deg or 0) + 90)), color)
end
local function ball(m, x, y, z, dia, color, material)
    return part(m, BALL, V(dia, dia, dia), cf(x, y, z), color, material)
end
-- Eight-pointed star out of two squares.
local function star(m, x, y, size, d, color, turn, material)
    for i = 0, 1 do box(m, x, y, 0, size, size, d, color, (turn or 0) + i * 45, material) end
end
-- Soft highlight on the front and back of a rounded shape.
local function glint(m, x, y, z, w, h, deg)
    for _, s in { -1, 1 } do oval(m, x * -s, y, z * s, w, h, .1, "FFFFFF", deg * -s) end
end

local BUILD = {}
function BUILD.LuckyAcorn(m)
    stick(m, 0, -.42, 0, .4, .22, "5E3A20", -10)
    oval(m, 0, -1.5, 0, 1.4, 1.62, 1.4, "E9A64C")
    ball(m, 0, -2.26, 0, .26, "B87430")
    oval(m, 0, -.92, 0, 1.62, .96, 1.62, "7C4B29")
    oval(m, 0, -1.12, 0, 1.76, .4, 1.76, "996138")
    oval(m, .46, -.42, 0, .74, .38, .2, "57C84D", 28)
    glint(m, .28, -1.56, .62, .24, .5, 14)
end
function BUILD.PawTag(m)
    shine(disc(m, 0, -1.3, 0, 1.98, .3, GOLD))
    disc(m, 0, -1.3, 0, 1.7, .38, "F4F8FF")
    oval(m, 0, -1.56, 0, .84, .68, .62, "3F78F0")
    for _, toe in { { -.52, -1.18, 22 }, { -.2, -.88, 8 }, { .2, -.88, -8 }, { .52, -1.18, -22 } } do
        oval(m, toe[1], toe[2], 0, .32, .44, .6, "3F78F0", toe[3])
    end
end
function BUILD.CatBell(m)
    shine(ball(m, 0, -1.4, 0, 1.5, GOLD))
    shine(oval(m, 0, -1.42, 0, 1.66, .26, 1.66, "F0A41C"))
    for _, z in { -.6, .6 } do
        ball(m, 0, -1.72, z, .3, "4A2A10")
        oval(m, 0, -1.92, z * .86, .14, .46, .3, "4A2A10")
    end
    glint(m, .3, -1.02, .6, .2, .34, 24)
    for _, s in { -1, 1 } do
        oval(m, s * .46, -.56, 0, .86, .62, .5, "FF4B5F", s * 14)
        oval(m, s * .42, -.56, 0, .42, .24, .56, "D32A40", s * 14)
    end
    ball(m, 0, -.56, 0, .42, "FF7383")
end
function BUILD.CloverLeaf(m)
    oval(m, .2, -2.02, 0, .17, .84, .2, "1F9A3D", 20)
    for i = 0, 3 do
        local deg = 45 + i * 90
        -- Each leaf is a heart: two lobes leaning apart.
        for _, s in { -1, 1 } do
            local a = math.rad(deg + s * 17)
            oval(m, math.cos(a) * .55, -1.24 + math.sin(a) * .55, 0, .58, .96, .4, s == 1 and "3CCF5B" or "4BE06A", deg + s * 17 - 90)
        end
        local a = math.rad(deg)
        oval(m, math.cos(a) * .5, -1.24 + math.sin(a) * .5, 0, .08, .66, .48, "C6FFB4", deg - 90)
    end
    shine(ball(m, 0, -1.24, 0, .46, GOLD))
end
function BUILD.LuckyBone(m)
    local tilt = math.rad(38)
    local function at(x, y) return x * math.cos(tilt) - y * math.sin(tilt), -1.32 + x * math.sin(tilt) + y * math.cos(tilt) end
    stick(m, 0, -1.32, 0, 1.5, .5, "FFF3D2", 38)
    for _, s in { -1, 1 } do
        for _, side in { -1, 1 } do
            local x, y = at(side * .27, s * .76)
            ball(m, x, y, 0, .66, "FFF9E6")
        end
    end
    stick(m, 0, -1.32, 0, .34, .62, "F0495C", 38)
    shine(ball(m, 0, -1.32, -.3, .28, GOLD))
    shine(ball(m, 0, -1.32, .3, .28, GOLD))
end
function BUILD.SpeckledEgg(m)
    oval(m, 0, -1.4, 0, 1.56, 1.96, 1.56, "FFF4DA")
    oval(m, 0, -1.86, 0, 1.36, 1, 1.36, "FFE6BC")
    for i, dot in { { -.34, -.94, .36 }, { .36, -1.32, .46 }, { -.3, -1.7, .4 }, { .16, -.7, .24 }, { .28, -1.98, .3 } } do
        local x, y = dot[1], dot[2]
        local z = .78 * math.sqrt(math.max(0, 1 - (x / .78) ^ 2 - ((y + 1.4) / .98) ^ 2))
        for _, s in { -1, 1 } do oval(m, x * -s, y, z * s * .95, dot[3], dot[3] * 1.1, .2, ({ "58B8FF", "FF7FB2", "7CDD55", "FFC52E", "B58CFF" })[i]) end
    end
    shine(oval(m, 0, -.46, 0, .74, .3, .74, GOLD))
end
function BUILD.Horseshoe(m)
    for i = 0, 12 do -- round plates close enough together to read as one bent bar
        local a = math.rad(-138 + i * 23)
        shine(disc(m, math.sin(a) * .7, -1.3 + math.cos(a) * .76, 0, .5, .38, "CAD6EC"))
    end
    for i = 0, 4 do
        local a = math.rad(-92 + i * 46)
        disc(m, math.sin(a) * .7, -1.3 + math.cos(a) * .76, 0, .19, .46, "56688F")
    end
    for _, s in { -1, 1 } do shine(oval(m, s * .47, -1.94, 0, .66, .36, .54, GOLD, s * -20)) end
end
function BUILD.HoneyComb(m)
    local function cell(x, y, honey)
        for i = 0, 2 do box(m, x, y, 0, 1.02, .59, .3, "D07D12", i * 60) end
        oval(m, x, y, 0, .84, .84, .56, honey)
    end
    cell(0, -.94, "FFB52B")
    cell(-.5, -1.8, "FFD45C")
    cell(.5, -1.8, "FFB52B")
    oval(m, .52, -2.3, 0, .26, .56, .26, "FFC43A")
    -- A small bee having a look.
    for _, z in { -.42, .42 } do
        oval(m, -.32, -1.3, z, .5, .36, .32, "FFE14A", 16)
        oval(m, -.32, -1.3, z, .13, .39, .35, "33220F", 16)
        oval(m, -.24, -1.06, z, .2, .36, .1, "F2FBFF", -24)
    end
end
function BUILD.SeaShell(m)
    for i = -2, 2 do
        local a = math.rad(i * 26)
        oval(m, math.sin(a) * .82, -1.94 + math.cos(a) * .82, 0, .56, 1.6, .62 - math.abs(i) * .07, i % 2 == 0 and "FF8FBE" or "FFC4DC", -i * 26)
    end
    oval(m, 0, -1.98, 0, 1, .42, .6, "E9689F")
    for _, z in { -.32, .32 } do shine(ball(m, 0, -1.62, z, .46, "FFFFFF"), .1) end
end
function BUILD.FrostFlake(m)
    for i = 0, 5 do
        local a = math.rad(i * 60)
        local x, y = math.sin(a), math.cos(a)
        oval(m, x * .52, -1.3 + y * .52, 0, .24, 1.12, .3, "C8F4FF", -i * 60)
        for _, s in { -1, 1 } do
            oval(m, x * .62 + y * s * .17, -1.3 + y * .62 - x * s * .17, 0, .16, .52, .22, "7FDCFF", -i * 60 - s * 50)
        end
    end
    box(m, 0, -1.3, 0, .46, .46, .42, "FFFFFF", 45, NEON)
end
function BUILD.StormBolt(m)
    shine(disc(m, 0, -1.34, 0, 1.96, .26, "8FA9FF"))
    disc(m, 0, -1.34, 0, 1.7, .34, "24347F")
    for _, z in { -.2, .2 } do -- the lower half starts to the side of the upper one, which makes the zigzag
        box(m, -.06, -1.06, z, .32, .72, .16, "FFE438", -24, NEON)
        box(m, 0, -1.38, z, .76, .22, .18, "FFE438", -8, NEON)
        box(m, .08, -1.72, z, .26, .76, .16, "FFE438", -24, NEON)
    end
    for _, puff in { { -.42, -.66, .6 }, { .42, -.68, .56 }, { 0, -.54, .72 } } do oval(m, puff[1], puff[2], 0, puff[3] * 1.15, puff[3] * .86, .66, "EAF1FF") end
end
function BUILD.MoonCrescent(m)
    for i = -6, 6 do -- plates that swell toward the middle
        local a = math.rad(180 + i * 21)
        shine(disc(m, math.cos(a) * .62, -1.34 + math.sin(a) * .74, 0, .2 + .5 * math.cos(math.rad(i * 13.5)), .24 + .2 * math.cos(math.rad(i * 14)), "FFE08A"), .08)
    end
    star(m, .3, -1.3, .42, .3, "FFFFFF", 0, NEON)
    star(m, .64, -.82, .2, .26, "FFF3C4", 0, NEON)
    star(m, .58, -1.84, .18, .26, "FFF3C4", 0, NEON)
end
function BUILD.MysticEye(m)
    shine(oval(m, 0, -1.34, 0, 2.2, 1.6, .5, GOLD))
    oval(m, 0, -1.34, 0, 1.92, 1.28, .62, "5A1FC4")
    oval(m, 0, -1.34, 0, 1.56, .98, .74, "FFFFFF")
    disc(m, 0, -1.34, 0, .74, .78, "2FC4FF", NEON)
    disc(m, 0, -1.34, 0, .4, .84, "120D22")
    for _, z in { -.43, .43 } do ball(m, z < 0 and .13 or -.13, -1.2, z, .16, "FFFFFF") end
    for i = -1, 1 do ball(m, i * .56, -.6 + math.abs(i) * -.12, 0, .3, "FF6BF0", NEON) end
    oval(m, 0, -2.24, 0, .24, .44, .24, "FF6BF0")
end
function BUILD.NovaStar(m)
    for i = 0, 4 do
        oval(m, math.sin(math.rad(i * 72 + 36)) * .46, -1.32 + math.cos(math.rad(i * 72 + 36)) * .46, 0, .4, 1.02, .3, "6E2CF0", -(i * 72 + 36))
    end
    for i = 0, 4 do
        oval(m, math.sin(math.rad(i * 72)) * .48, -1.32 + math.cos(math.rad(i * 72)) * .48, 0, .6, 1.14, .44, "FF5FE6", -i * 72)
        oval(m, math.sin(math.rad(i * 72)) * .44, -1.32 + math.cos(math.rad(i * 72)) * .44, 0, .24, .74, .54, "FFC0F6", -i * 72)
    end
    ball(m, 0, -1.32, 0, .58, "FFFFFF", NEON)
end
function BUILD.GolemHeart(m)
    for _, s in { -1, 1 } do
        oval(m, s * .33, -1.3, 0, 1.04, 1.8, .72, s == 1 and "8E99AB" or "99A4B6", s * -36)
        oval(m, s * .5, -.6, 0, .82, .36, .72, "58C24A", s * -20)
        oval(m, s * .84, -.86, 0, .34, .56, .64, "45A83A", s * 6)
    end
    for _, z in { -.34, .34 } do
        box(m, 0, -1.26, z, .46, .46, .14, "4EFF94", 45, NEON)
        box(m, -.42, -1.06, z, .1, .38, .08, "4EFF94", 52, NEON)
        box(m, .42, -1.38, z, .1, .38, .08, "4EFF94", 40, NEON)
        box(m, .04, -1.74, z * .86, .1, .34, .08, "4EFF94", -12, NEON)
    end
end
function BUILD.SunCrest(m) -- the same sun as on the plaza floor
    for i = 0, 9 do
        local a = math.rad(i * 36)
        shine(oval(m, math.sin(a) * .84, -1.34 + math.cos(a) * .84, 0, .36, .62, .3, i % 2 == 0 and GOLD or "FF9F2E", -i * 36))
    end
    disc(m, 0, -1.34, 0, 1.56, .36, "FFF0C7")
    disc(m, 0, -1.34, 0, 1.36, .42, "22D6C4")
    star(m, 0, -1.34, .84, .48, "FFF8E2")
    disc(m, 0, -1.34, 0, .66, .58, "FFC61F", NEON)
end
function BUILD.PhoenixPlume(m)
    local tones = { "FFE45A", "FFB03A", "FF7E2B", "F6502F", "DB2440", "B0164C" }
    local reach = { .5, .68, .82, .84, .74, .54 }
    for i, tone in tones do
        local y = -.5 - i * .24
        for _, s in { -1, 1 } do
            oval(m, s * reach[i] * .46, y, 0, .4, reach[i] + .42, .34, tone, s * -52)
        end
    end
    oval(m, 0, -1.24, 0, .15, 1.9, .44, "FFF3B0")
    oval(m, 0, -2.02, 0, .74, .82, .44, "FF4F2A")
    disc(m, 0, -2.04, 0, .4, .5, "FFE45A", NEON)
    disc(m, 0, -2.04, 0, .18, .56, "E8263A")
end
function BUILD.DragonSoul(m)
    box(m, 0, -1.42, 0, .98, .98, .5, "FF1F3F", 45, NEON)
    box(m, 0, -1.42, 0, .6, .6, .62, "FF9A8A", 45, NEON)
    shine(oval(m, 0, -.52, 0, 1, .4, .62, GOLD))
    for _, s in { -1, 1 } do -- two claws holding the gem
        oval(m, s * .56, -.72, 0, .44, .8, .56, "2B2142", s * 48)
        oval(m, s * .86, -1.2, 0, .42, .96, .58, "3F3162", s * 6)
        oval(m, s * .7, -1.76, 0, .38, .8, .54, "2B2142", s * -36)
        shine(oval(m, s * .36, -2.1, 0, .26, .6, .4, GOLD, s * -62))
        shine(oval(m, s * .56, -.26, 0, .24, .66, .34, GOLD, s * -34))
        for _, z in { -.28, .28 } do ball(m, s * .86, -1.18, z, .2, "FF1F3F", NEON) end
    end
end

function Models.build(id)
    local m = Instance.new("Model")
    m.Name = "NeckCharm_" .. id
    local bail = shine(part(m, CYLINDER, V(.24, .5, .5), cf(), GOLD))
    bail.Name = "Bail"
    part(m, CYLINDER, V(.28, .24, .24), cf(), "9A6410") -- the hole of the ring
    shine(ball(m, 0, -.3, 0, .24, GOLD))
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
        p.Reflectance = 0 -- there is no sky in here to reflect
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
