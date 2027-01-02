-- The neck charms as little brick-built pendants, one builder per Shared.CharmCatalog id.
-- Used by the shop cards, the Charm Shop, the riders' necks and the dice show.
-- Every pendant hangs from the origin: the gold bail is at (0,0,0), the charm reaches down to about
-- y = -2.4, is about 2 studs wide and faces -Z, the same way a character does.
-- Blocks only, like the shop: bricks carry pegs, small and thin pieces are plain. The pegs are real parts, because
-- surface studs stay one stud wide and would not shrink with a charm that is scaled down to fit a neck.
local Models = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon
local PITCH, PEG, BUMP = .5, .3, .07 -- distance between pegs, their width, and how far they stick out
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD, AMBER = "FFC52E", "E8981C"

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
    p.Shape, p.Size, p.CFrame, p.Color = shape, size, at, color
    p.Material = material or Enum.Material.SmoothPlastic
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.Parent = m
    return p
end
-- Plain piece, turned by `deg` in the plane of the pendant. d is its thickness; everything is centred front to back,
-- so a thicker piece shows on both sides.
local function tile(m, x, y, w, h, d, color, deg, material)
    return part(m, Enum.PartType.Block, V(w, h, d), cf(x, y, 0) * rot(0, 0, math.rad(deg or 0)), Color3.fromHex(color), material)
end
-- Pegs are a shade off their brick, or they would vanish when seen from the front.
local function raised(color)
    local c = Color3.fromHex(color)
    if c.R + c.G + c.B > 2.3 then return c:Lerp(BLACK, .1) end
    return c:Lerp(WHITE, .2)
end
-- One peg goes right through the piece and comes out on both sides.
local function peg(m, at, d, color, material)
    return part(m, Enum.PartType.Cylinder, V(d + BUMP * 2, PEG, PEG), at * rot(0, math.pi / 2, 0), color, material)
end
-- Piece with a peg on every half stud.
local function brick(m, x, y, w, h, d, color, deg, material)
    local p = tile(m, x, y, w, h, d, color, deg, material)
    local tone = raised(color)
    local cols, rows = math.floor(w / PITCH + .01), math.floor(h / PITCH + .01)
    for i = 1, cols do
        for j = 1, rows do
            peg(m, p.CFrame * cf((i - (cols + 1) / 2) * PITCH, (j - (rows + 1) / 2) * PITCH, 0), d, tone, material)
        end
    end
    return p
end

local BUILD = {}
function BUILD.LuckyAcorn(m)
    tile(m, 0, -.52, .26, .4, .26, "5E3A20", -8)
    tile(m, .46, -.5, .66, .3, .3, "4FB545", 24)
    tile(m, 0, -.8, 1.3, .3, 1.1, "6B4023")
    brick(m, 0, -1.15, 1.9, .5, 1.5, "8A5630")
    brick(m, 0, -1.65, 1.5, .5, 1.2, "E2A04F")
    tile(m, 0, -2.04, 1, .3, .85, "D08C3C")
    tile(m, 0, -2.27, .4, .2, .4, "A8672B")
end
function BUILD.PawTag(m)
    tile(m, 0, -1.35, 2, 1.5, .3, GOLD)
    tile(m, 0, -1.35, 1.5, 2, .3, GOLD)
    tile(m, 0, -1.35, 1.74, 1.24, .38, "F4F1E6")
    tile(m, 0, -1.35, 1.24, 1.74, .38, "F4F1E6")
    tile(m, 0, -1.44, .56, .2, .54, "3A6FE0")
    brick(m, 0, -1.78, 1, .5, .54, "3A6FE0")
    for _, s in { -1, 1 } do
        tile(m, s * .21, -.88, .28, .42, .54, "3A6FE0")
        tile(m, s * .62, -1.2, .28, .38, .54, "3A6FE0")
    end
end
function BUILD.CatBell(m)
    tile(m, 0, -.9, 1, .24, .9, GOLD)
    brick(m, 0, -1.27, 1.56, .5, 1.3, GOLD)
    tile(m, 0, -1.6, 1.8, .18, 1.5, AMBER)
    tile(m, 0, -1.87, 1.56, .36, 1.3, GOLD)
    tile(m, 0, -2.15, 1, .2, .9, GOLD)
    tile(m, 0, -1.88, .9, .14, 1.34, "4A2A10") -- the slit it rings through
    tile(m, 0, -1.88, .28, .28, 1.38, "4A2A10")
    for _, s in { -1, 1 } do brick(m, s * .5, -.56, .62, .52, .5, "E8485A", s * 14) end
    tile(m, 0, -.56, .32, .32, .62, "B92E42")
end
function BUILD.CloverLeaf(m)
    tile(m, .14, -2.1, .18, .6, .2, "1F7A36", 16)
    for _, sx in { -1, 1 } do
        for _, sy in { -1, 1 } do -- each leaf has its corners cut, so four of them read as a clover
            local x, y = sx * .5, -1.24 + sy * .5
            tile(m, x, y, .9, .6, .4, "3DBE57")
            tile(m, x, y, .6, .9, .4, "3DBE57")
            peg(m, cf(x + sx * .1, y + sy * .1, 0), .4, raised("3DBE57"))
        end
    end
    for _, deg in { 0, 90 } do tile(m, 0, -1.24, 1, .18, .48, "23853B", deg) end
    tile(m, 0, -1.24, .34, .34, .56, GOLD)
end
function BUILD.LuckyBone(m)
    local tilt = math.rad(38)
    local function put(make, x, y, w, h, d, color)
        make(m, x * math.cos(tilt) - y * math.sin(tilt), -1.27 + x * math.sin(tilt) + y * math.cos(tilt), w, h, d, color, 38)
    end
    put(tile, 0, 0, .5, 1.3, .44, "F3E3BF")
    for _, s in { -1, 1 } do
        for _, side in { -1, 1 } do put(brick, side * .29, s * .78, .56, .56, .56, "FFF6DF") end
    end
    put(tile, 0, 0, .62, .4, .56, "D9404F")
    put(tile, 0, 0, .24, .24, .66, GOLD)
end
function BUILD.SpeckledEgg(m)
    for i, row in { { -.68, .7, .24 }, { -.95, 1.1, .3 }, { -1.27, 1.4, .34 }, { -1.69, 1.6, .5 }, { -2.06, 1.3, .24 }, { -2.24, .8, .12 } } do
        tile(m, 0, row[1], row[2], row[3], row[2] * .9, i > 4 and "F0DDB4" or "FFF3D6")
    end
    tile(m, 0, -.5, .44, .2, .44, GOLD)
    for _, dot in { { -.28, -.98, .99, "4FA9F0" }, { .42, -1.3, 1.26, "F0709F" }, { -.48, -1.66, 1.44, "6CC94C" }, { .14, -1.72, 1.44, "F2B61F" } } do
        peg(m, cf(dot[1], dot[2], 0), dot[3], Color3.fromHex(dot[4])) -- the speckles are the pegs
    end
end
function BUILD.Horseshoe(m)
    local nails = Color3.fromHex("56688F")
    tile(m, 0, -.66, 1.1, .46, .4, "B9C4D8")
    for _, x in { -.3, .3 } do peg(m, cf(x, -.68, 0), .4, nails) end
    for _, s in { -1, 1 } do
        tile(m, s * .68, -.98, .5, .64, .4, "B9C4D8")
        tile(m, s * .8, -1.5, .46, .62, .4, "B9C4D8")
        peg(m, cf(s * .7, -1.02, 0), .4, nails)
        peg(m, cf(s * .8, -1.48, 0), .4, nails)
        tile(m, s * .62, -1.98, .56, .4, .5, GOLD)
    end
end
function BUILD.HoneyComb(m)
    local function cell(x, y, honey)
        for i = 0, 2 do tile(m, x, y, 1, .577, .4, "C9781A", i * 60) end -- three blocks make a hexagon
        brick(m, x, y, .56, .56, .54, honey)
    end
    cell(0, -.9, "FFB52B")
    cell(-.52, -1.77, "FFCF50")
    cell(.52, -1.77, "FFB52B")
    tile(m, .52, -2.24, .2, .36, .2, "FFB52B")
    -- A bee having a look.
    tile(m, -.6, -1.04, .5, .34, .66, "FFDC3C", 14)
    tile(m, -.6, -1.04, .12, .36, .68, "33220F", 14)
    tile(m, -.54, -.8, .24, .2, .5, "EAF6FF", 14)
end
function BUILD.SeaShell(m)
    for i = -2, 2 do -- ribs fanned out from the hinge, the middle one thickest
        local a = math.rad(i * 24)
        local x, y = math.sin(a), math.cos(a)
        local deep, color = .54 - math.abs(i) * .07, i % 2 == 0 and "F27FB0" or "FFC4DC"
        tile(m, x * .8, -1.92 + y * .8, .42, 1.4, deep, color, -i * 24)
        peg(m, cf(x * 1.24, -1.92 + y * 1.24, 0), deep, raised(color))
    end
    tile(m, 0, -1.98, .96, .34, .62, "D95C92")
    tile(m, 0, -1.64, .36, .36, .74, "FFFFFF")
end
function BUILD.FrostFlake(m)
    for i = 0, 2 do tile(m, 0, -1.32, .24, 2, .26, "BFEFFF", i * 60) end
    for i = 0, 5 do
        local a = math.rad(i * 60)
        local x, y = math.sin(a) * .68, -1.32 + math.cos(a) * .68
        tile(m, x, y, .56, .18, .34, "6FCBF2", -i * 60)
        peg(m, cf(x, y, 0), .34, WHITE)
    end
    tile(m, 0, -1.32, .5, .5, .44, "FFFFFF", 45, NEON)
end
function BUILD.StormBolt(m)
    brick(m, .12, -.5, 1.1, .5, .8, "DCE6FA")
    brick(m, 0, -.86, 2, .5, .9, "F4F7FF")
    -- The lower half starts to the side of the upper one, which makes the zigzag.
    tile(m, -.12, -1.26, .46, .7, .4, "FFD92E", -24, NEON)
    tile(m, .04, -1.56, 1, .26, .44, "FFD92E", -8, NEON)
    tile(m, .2, -1.94, .34, .84, .4, "FFD92E", -24, NEON)
end
function BUILD.MoonCrescent(m)
    tile(m, -.62, -1.34, .6, .8, .5, "FFDD82")
    for _, y in { -.25, .25 } do peg(m, cf(-.64, -1.34 + y, 0), .5, raised("FFDD82")) end
    for _, s in { -1, 1 } do
        brick(m, -.42, -1.34 + s * .58, .64, .5, .5, "FFDD82")
        tile(m, -.02, -1.34 + s * .8, .76, .36, .42, "FFDD82")
        tile(m, .44, -1.34 + s * .84, .36, .2, .34, "F2C65A")
    end
    for _, star in { { .22, -1.24, .6 }, { .72, -1.62, .32 } } do
        for _, deg in { 0, 90 } do tile(m, star[1], star[2], star[3], star[3] * .32, .3, "FFFFFF", deg, NEON) end
    end
end
function BUILD.MysticEye(m)
    tile(m, 0, -1.34, 2.2, .6, .34, GOLD)
    tile(m, 0, -1.34, 1.5, 1.3, .34, GOLD)
    tile(m, 0, -1.34, 1.9, .36, .44, "FFFFFF")
    tile(m, 0, -1.34, 1.24, .96, .44, "FFFFFF")
    tile(m, 0, -1.34, .7, .8, .56, "2FB4F0", 0, NEON)
    tile(m, 0, -1.34, .34, .46, .64, "17122A")
    tile(m, .16, -1.16, .18, .18, .7, "FFFFFF")
    for i = -1, 1 do tile(m, i * .5, -.58, .24, .3, .28, "8A45E0") end
    tile(m, 0, -2.14, .24, .34, .24, "8A45E0")
end
function BUILD.NovaStar(m)
    for i = 0, 1 do
        tile(m, 0, -1.34, 1.7, .36, .3, "6E2CF0", 45 + i * 90)
        tile(m, 0, -1.34, 2.1, .28, .38, "F055D8", i * 90)
        tile(m, 0, -1.34, 1.5, .56, .46, "F055D8", i * 90)
        for _, s in { -1, 1 } do peg(m, cf(s * .56 * (1 - i), -1.34 + s * .56 * i, 0), .46, raised("F055D8")) end
    end
    tile(m, 0, -1.34, .6, .6, .54, "FFC0F4", 45)
    tile(m, 0, -1.34, .44, .44, .64, "FFFFFF", 0, NEON)
end
function BUILD.GolemHeart(m)
    for _, s in { -1, 1 } do
        brick(m, s * .52, -.8, .9, .5, .6, s > 0 and "8792A4" or "98A3B5")
        tile(m, s * .6, -.54, .8, .2, .7, "4FB04A") -- moss
        brick(m, s * .5, -1.3, 1, .5, .6, s > 0 and "98A3B5" or "8792A4")
    end
    tile(m, 0, -1.71, 1.4, .32, .6, "8792A4")
    tile(m, 0, -2.01, .8, .28, .6, "98A3B5")
    tile(m, 0, -2.24, .34, .18, .6, "8792A4")
    tile(m, .12, -1.14, .2, .4, .7, "4EFF94", 0, NEON) -- a crack with light behind it
    tile(m, -.04, -1.4, .44, .2, .7, "4EFF94", 0, NEON)
    tile(m, -.16, -1.66, .2, .4, .7, "4EFF94", 0, NEON)
end
function BUILD.SunCrest(m) -- the same sun as on the plaza floor
    for i = 0, 3 do tile(m, 0, -1.34, .4, 2.1, .3, i % 2 == 0 and GOLD or "F08F28", i * 45) end
    for i = 0, 1 do tile(m, 0, -1.34, 1.3, 1.3, .38, "FFF0C7", i * 45) end
    for i = 0, 1 do tile(m, 0, -1.34, 1.06, 1.06, .44, "22C4B4", i * 45) end
    brick(m, 0, -1.34, .62, .62, .56, "FFC61F", 0, NEON)
end
function BUILD.PhoenixPlume(m)
    local tilt = math.rad(32)
    for i, barb in { { .55, "FFD84A" }, { .8, "FFA836" }, { .95, "FF7E2B" }, { .92, "EC4A2C" }, { .7, "C42344" } } do
        local long = barb[1]
        for _, s in { -1, 1 } do -- just tall enough to touch the next one
            tile(m, s * math.cos(tilt) * long / 2, -.64 - i * .27 + math.sin(tilt) * long / 2, long, .228, .4, barb[2], s * 32)
        end
    end
    tile(m, 0, -1.2, .16, 1.7, .5, "FFF0B0")
    brick(m, 0, -2.06, .56, .56, .56, "FF8A2B")
end
function BUILD.DragonSoul(m)
    tile(m, 0, -1.4, .96, .96, .5, "F01C3C", 45, NEON)
    tile(m, 0, -1.4, .56, .56, .62, "FF8A7C", 45, NEON)
    tile(m, 0, -.52, .9, .3, .6, GOLD)
    for _, s in { -1, 1 } do -- two claws holding the gem
        tile(m, s * .5, -.3, .24, .5, .4, GOLD, s * -24)
        brick(m, s * .62, -.78, .56, .5, .56, "3F3162")
        brick(m, s * .86, -1.3, .5, .7, .56, "3F3162")
        brick(m, s * .68, -1.84, .5, .5, .56, "3F3162")
        tile(m, s * .34, -2.08, .36, .24, .46, GOLD)
    end
end

function Models.build(id)
    local m = Instance.new("Model")
    m.Name = "NeckCharm_" .. id
    local bail = part(m, Enum.PartType.Block, V(.24, .5, .5), cf(), Color3.fromHex(GOLD))
    bail.Name = "Bail"
    part(m, Enum.PartType.Block, V(.28, .22, .22), cf(), Color3.fromHex("8A5A12")) -- the hole of the ring
    tile(m, 0, -.33, .2, .24, .2, AMBER)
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
