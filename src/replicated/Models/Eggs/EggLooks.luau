-- Eggs that look like the pet inside: same colours, markings, ears, wings as ForestPetBuilders.
-- Client only, purely visual. The server decides which species an egg holds.
-- Every egg is centred on EggCore, about 3 wide and 3.9 tall at scale 1. The front is -Z.
local Looks = {}
local V, cf, rad = Vector3.new, CFrame.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end
local hex = Color3.fromHex
local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic

-- y, width, height of the nine shell rings, bottom to top
local RINGS = {
    { -1.50, 1.6, .42 }, { -1.10, 2.4, .44 }, { -.68, 2.9, .46 }, { -.22, 3.1, .48 }, { .24, 2.95, .46 },
    { .68, 2.6, .44 }, { 1.10, 2.05, .42 }, { 1.48, 1.4, .38 }, { 1.82, .85, .32 },
}

-- Each look: shell = nine ring colours, extra = the pet's own features.
-- put(size, cframe, colour, material, smooth) adds one block. both(fn) calls fn(-1) and fn(1).
local function both(fn) fn(-1) fn(1) end
local function belly(put, color, h)
    put(V(1.5, h or 1.5, .3), cf(0, -.3, -1.46), color)
    put(V(1.05, (h or 1.5) + .5, .3), cf(0, -.3, -1.42), color)
end
local function pointedEars(put, color, inner, tip, tall)
    both(function(s)
        local base = cf(s * .72, 1.72, 0) * rot(0, 0, -s * 14)
        put(V(.66, .7, .4), base, color)
        put(V(.42, .5 * (tall or 1), .34), base * cf(0, .5 + .06 * (tall or 1), 0), tip or color)
        put(V(.34, .5, .1), base * cf(0, -.02, -.22), inner, nil, true)
    end)
end
local function plume(put, color, tip)
    put(V(.6, .6, .7), cf(0, -.75, 1.6) * rot(-20), color)
    put(V(.75, .75, .8), cf(0, -.25, 2.05) * rot(-45), color)
    put(V(.52, .52, .6), cf(0, .3, 2.3) * rot(-70), tip)
end

local L = {}
L.Puppy = { shell = { "f8eacc", "f8eacc", "dea256", "dea256", "d62e2a", "dea256", "dea256", "eeb86e", "eeb86e" }, extra = function(put)
    belly(put, hex("f8eacc"), .9)
    both(function(s) -- floppy ears
        put(V(.34, .4, .8), cf(s * 1.12, 1.42, 0) * rot(0, 0, s * -28), hex("864e26"))
        put(V(.3, 1.1, .92), cf(s * 1.48, .72, 0) * rot(0, 0, s * 8), hex("864e26"))
    end)
    put(V(.42, .42, .16), cf(0, .02, -1.66) * rot(0, 0, 45), hex("f2ca44"), SMOOTH, true) -- collar tag
    put(V(.32, .32, .7), cf(0, -.7, 1.7) * rot(-35), hex("dea256"))
end }
L.Cat = { shell = { "f8f8fa", "eea860", "c6722e", "eea860", "eea860", "c6722e", "eea860", "c6722e", "eea860" }, extra = function(put)
    belly(put, hex("f8f8fa"), 1.3)
    pointedEars(put, hex("eea860"), hex("f694ae"))
    for i = 1, 3 do -- raised tabby tail
        put(V(.32, .62, .32), cf(0, -.6 + i * .6, 1.62 + math.sin(i) * .16), hex(i == 2 and "c6722e" or "eea860"))
    end
    put(V(.34, .34, .34), cf(0, 1.65, 1.66), hex("f8f8fa"))
end }
L.Bunny = { shell = { "eaeef6", "fafafe", "fafafe", "f8a8c6", "fafafe", "fafafe", "fafafe", "fafafe", "fafafe" }, extra = function(put)
    both(function(s) -- tall ears
        local base = cf(s * .42, 2.5, 0) * rot(0, 0, -s * 9)
        put(V(.5, 1.9, .36), base, hex("fafafe"))
        put(V(.28, 1.4, .1), base * cf(0, -.05, -.2), hex("f8a8c6"), nil, true)
    end)
    put(V(.95, .95, .8), cf(0, -.55, 1.7), hex("fafafe")) -- cotton tail
    for i = 0, 3 do put(V(.24, .24, .12), cf(-.95, 1.05, -.86) * rot(0, 0, i * 90) * cf(.2, 0, 0), hex("ffffff"), SMOOTH, true) end
    put(V(.2, .2, .18), cf(-.95, 1.05, -.88), hex("ffd63e"), SMOOTH, true) -- daisy
end }
L.Fox = { shell = { "2a2626", "2a2626", "ee7222", "ee7222", "ee7222", "ee7222", "ee7222", "fc9238", "ee7222" }, extra = function(put)
    belly(put, hex("fafafc"), 1.35)
    both(function(s) put(V(.3, .55, .5), cf(s * 1.05, .3, -1.12) * rot(0, s * -35), hex("fafafc")) end)
    pointedEars(put, hex("ee7222"), hex("f2c092"), hex("2a2626"))
    plume(put, hex("ee7222"), hex("fafafc"))
end }
L.Wolf = { shell = { "363c46", "48505c", "768290", "768290", "768290", "ccd6e0", "768290", "48505c", "48505c" }, extra = function(put)
    belly(put, hex("ccd6e0"), 1.2)
    for i = 0, 9 do -- jagged ruff
        local a = i * 36
        put(V(.5, .72, .3), rot(0, a) * cf(0, .5, -1.42) * rot(-16, 0, i % 2 == 0 and 12 or -12), hex(i % 2 == 0 and "e0e8f0" or "ccd6e0"))
    end
    pointedEars(put, hex("768290"), hex("e0e8f0"), hex("48505c"), 1.3)
    plume(put, hex("768290"), hex("e0e8f0"))
end }
L.Bear = { shell = { "542e18", "542e18", "7c4a2a", "7c4a2a", "3a863e", "7c4a2a", "7c4a2a", "7c4a2a", "98603a" }, extra = function(put)
    belly(put, hex("e4c094"), 1.1)
    both(function(s) -- round ears
        put(V(.72, .66, .42), cf(s * .88, 1.62, 0) * rot(0, 0, -s * 20), hex("542e18"))
        put(V(.4, .36, .12), cf(s * .88, 1.62, -.22) * rot(0, 0, -s * 20), hex("e4c094"), nil, true)
    end)
    put(V(.5, .5, .18), cf(0, .24, -1.6), hex("ffd03e"), SMOOTH, true) -- buckle
    for x = -1, 1 do both(function(s) put(V(.14, .16, .26), cf(s * .62 + x * .2, -1.62, -.82), hex("f0e6cc"), nil, true) end) end
    put(V(.6, .6, .4), cf(0, -.7, 1.62), hex("542e18"))
end }
L.GoldenLion = { shell = { "724218", "f6b82c", "f6b82c", "f6b82c", "f6b82c", "f6b82c", "ffd652", "ffde42", "ffd652" }, extra = function(put)
    belly(put, hex("fae2b2"), 1)
    for i = 0, 11 do -- mane
        local a = i * 30
        put(V(.78, .95, .42), rot(0, a) * cf(0, .66, -1.44) * rot(-24, 0, 0), hex(i % 2 == 0 and "da861c" or "a85816"))
    end
    for i = 0, 7 do -- crown
        put(V(.34, i % 2 == 0 and .74 or .44, .16), rot(0, i * 45) * cf(0, i % 2 == 0 and 1.94 or 1.8, -.74), hex("ffde42"), Enum.Material.Metal, true)
    end
    put(V(.26, .26, .14), cf(0, 1.86, -.86) * rot(0, 0, 45), hex("fff8b2"), NEON, true)
    put(V(.26, 1.2, .26), cf(0, -.2, 1.72) * rot(14), hex("f6b82c"))
    put(V(.56, .56, .56), cf(0, .55, 1.95), hex("a85816"))
end }
L.FrostWolf = { shell = { "28569e", "7ab2e0", "7ab2e0", "7ab2e0", "badaf4", "eef8ff", "badaf4", "badaf4", "eef8ff" }, extra = function(put)
    belly(put, hex("eef8ff"), 1.3)
    for i = 0, 9 do
        put(V(.58, .7, .34), rot(0, i * 36) * cf(0, .42, -1.44) * rot(-14, 0, i % 2 == 0 and 9 or -9), hex(i % 2 == 0 and "eef8ff" or "badaf4"))
    end
    pointedEars(put, hex("7ab2e0"), hex("eef8ff"), hex("74f4ff"), 1.4)
    both(function(s) -- ice crystals
        put(V(.34, 1.25, .34), cf(s * 1.38, .95, .35) * rot(10, 45, -s * 28), hex("74f4ff"), NEON, true)
        put(V(.24, .8, .24), cf(s * 1.55, .45, -.2) * rot(0, 45, -s * 46), hex("d6feff"), NEON, true)
    end)
    for i = 1, 3 do put(V(.28, 1.05 - i * .16, .28), cf(0, 1.95 - i * .62, .55 + i * .36) * rot(34 + i * 8, 45), hex(i == 2 and "d6feff" or "74f4ff"), NEON, true) end
end }
L.BabyDragon = { shell = { "186036", "186036", "2a9456", "2a9456", "2a9456", "40b86c", "2a9456", "40b86c", "186036" }, extra = function(put)
    for i = 0, 3 do -- belly plates
        put(V(1.35 - math.abs(i - 1.3) * .22, .36, .34), cf(0, -1.0 + i * .42, i == 0 and -1.28 or -1.48), hex("f6ca4a"))
    end
    both(function(s)
        local horn = cf(s * .55, 1.95, .1) * rot(14, 0, -s * 18)
        put(V(.34, .7, .34), horn, hex("f2e09c"))
        put(V(.2, .55, .2), horn * cf(0, .58, .06) * rot(12), hex("fff3c4"))
        local wing = cf(s * 1.45, .55, .45) * rot(0, s * -18, s * -30)
        put(V(.26, 1.7, .3), wing * cf(s * .1, .55, 0), hex("186036"))
        put(V(1.15, 1.0, .16), wing * cf(s * .72, .72, 0), hex("f6ca4a"))
        put(V(.95, .5, .18), wing * cf(s * .72, 1.35, 0), hex("2a9456"))
        put(V(.6, .55, .16), wing * cf(s * 1.15, .1, 0), hex("f6ca4a"))
    end)
    for i = 0, 3 do -- flame spine
        put(V(.28, .66, .5), cf(0, 1.75 - i * .72, ({ .62, 1.2, 1.56, 1.5 })[i + 1]) * rot(28 + i * 22), hex("ff7622"), NEON, true)
    end
    put(V(.3, .7, .3), cf(0, 2.2, 0), hex("ff7622"), NEON, true)
    put(V(.18, .4, .2), cf(0, 2.62, 0), hex("ffe252"), NEON, true)
end }
L.Phoenix = { shell = { "ffc630", "fc881e", "fc881e", "ee4c22", "ee4c22", "d02c1e", "d02c1e", "d02c1e", "ee4c22" }, extra = function(put)
    put(V(1.5, .5, .32), cf(0, .1, -1.44), hex("ffc630"))
    put(V(1.15, .5, .32), cf(0, -.34, -1.5), hex("fc881e"))
    put(V(.75, .5, .32), cf(0, -.76, -1.42), hex("ffc630"))
    both(function(s) -- wings, three feathers each
        for i = 0, 3 do
            local f = cf(s * 1.3, .1 + i * .18, .3) * rot(0, s * -16, -s * (88 - i * 22))
            put(V(.46, 1.35, .22), f * cf(0, .75, i * .06), hex(({ "d02c1e", "ee4c22", "d02c1e", "ee4c22" })[i + 1]))
            put(V(.36, .5, .2), f * cf(0, 1.6, i * .06), hex("fc881e"))
            put(V(.26, .3, .2), f * cf(0, 1.96, i * .06), hex("ffee60"), NEON, true)
        end
        put(V(.26, .85, .26), cf(s * .42, 2.2, 0) * rot(0, 0, -s * 22), hex("fc881e"), NEON, true)
    end)
    put(V(.34, 1.1, .34), cf(0, 2.35, 0), hex("ff7622"), NEON, true)
    put(V(.2, .5, .2), cf(0, 3.0, 0), hex("ffee60"), NEON, true)
    for x = -1, 1 do -- tail feathers
        put(V(.4, .24, 1.3), cf(x * .5, -.75, 1.75) * rot(-18, x * 16), hex(x == 0 and "ffc630" or "ee4c22"))
        put(V(.3, .2, .4), cf(x * .74, -.5, 2.5) * rot(-18, x * 16), hex("ffee60"), NEON, true)
    end
end }
-- Stage 02
L.SunFox = { shell = { "482e24", "ee742a", "ee742a", "ffd448", "ee742a", "ee742a", "ffd448", "ee742a", "ffd448" }, extra = function(put)
    belly(put, hex("fff2d6"), 1.1)
    pointedEars(put, hex("ee742a"), hex("fff2d6"), hex("ffd448"), 1.3)
    for i = 0, 7 do -- sun rays
        put(V(.24, .62, .2), rot(0, i * 45 + 22) * cf(0, .75, -1.5) * rot(-48), hex("ffd448"), NEON, true)
    end
    plume(put, hex("ee742a"), hex("ffd448"))
end }
L.DawnStag = { shell = { "402c1e", "cc863e", "cc863e", "cc863e", "cc863e", "ffeab8", "cc863e", "cc863e", "cc863e" }, extra = function(put)
    belly(put, hex("ffeab8"), 1.3)
    both(function(s) -- golden antlers
        local stem = cf(s * .5, 2.35, 0) * rot(0, 0, -s * 24)
        put(V(.24, 1.5, .24), stem, hex("ffd644"), NEON, true)
        put(V(.2, .75, .2), stem * cf(s * .28, .35, 0) * rot(0, 0, -s * 48), hex("ffd644"), NEON, true)
        put(V(.18, .55, .18), stem * cf(-s * .2, .55, 0) * rot(0, 0, s * 40), hex("ffd644"), NEON, true)
        put(V(.6, .3, .3), cf(s * 1.15, 1.45, 0) * rot(0, 0, s * 18), hex("cc863e"))
    end)
    for i = 0, 6 do put(V(.24, .24, .12), rot(0, 90 + i * 30) * cf(0, i % 2 == 0 and .3 or -.35, -1.58), hex("ffeab8"), nil, true) end
    put(V(.5, .5, .4), cf(0, -.5, 1.66), hex("ffeab8"))
end }
L.FrostFang = { shell = { "2c3a68", "78b0ec", "78b0ec", "78b0ec", "f0faff", "78b0ec", "78b0ec", "78b0ec", "f0faff" }, extra = function(put)
    belly(put, hex("f0faff"), 1.1)
    pointedEars(put, hex("78b0ec"), hex("f0faff"), hex("2c3a68"), 1.2)
    both(function(s) -- fangs
        put(V(.3, .72, .26), cf(s * .42, -.05, -1.74) * rot(-6), hex("ffffff"), SMOOTH, true)
        put(V(.18, .3, .2), cf(s * .42, -.5, -1.78) * rot(-6), hex("7ef0ff"), NEON, true)
    end)
    for i = 0, 6 do -- icicle back
        put(V(.3, i % 2 == 0 and 1.15 or .75, .3), rot(0, 90 + i * 30) * cf(0, .75, -1.35) * rot(-34, 45), hex(i % 2 == 0 and "7ef0ff" or "d6feff"), NEON, true)
    end
    plume(put, hex("78b0ec"), hex("f0faff"))
end }

Looks.Colors = {
    Common = hex("E8F1FF"), Uncommon = hex("7DFF6B"), Rare = hex("72BFFF"), Epic = hex("D49BFF"), Legendary = hex("FFD441"),
}
-- Rarer eggs stand taller in the boss nests.
Looks.Scale = { Common = 1.1, Uncommon = 1.18, Rare = 1.3, Epic = 1.45, Legendary = 1.65 }

function Looks.title(species)
    return (species:gsub("(%l)(%u)", "%1 %2"))
end

-- rarity (optional) adds a glow, and sparkles from Rare up.
function Looks.build(name, species, scale, rarity)
    local look, s = L[species] or L.Puppy, scale or 1
    local model = Instance.new("Model")
    model.Name = name
    local core
    local function put(size, at, color, material, smooth)
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
        p.Size, p.CFrame = size * s, cf(at.Position * s) * at.Rotation
        p.Color, p.Material = color, material or Enum.Material.Plastic
        local surface = smooth and Enum.SurfaceType.Smooth or Enum.SurfaceType.Studs
        p.TopSurface, p.BottomSurface, p.FrontSurface = surface, surface, surface
        p.BackSurface, p.LeftSurface, p.RightSurface = surface, surface, surface
        p.Parent = model
        return p
    end
    core = put(V(1, 1, 1), cf(), Color3.new(1, 1, 1), nil, true)
    core.Name, core.Transparency = "EggCore", 1
    model.PrimaryPart = core
    for i, ring in RINGS do
        local color = hex(look.shell[i])
        put(V(ring[2], ring[3], ring[2] * .72), cf(0, ring[1], 0), color)
        put(V(ring[2] * .72, ring[3], ring[2]), cf(0, ring[1], 0), color)
    end
    look.extra(put)
    local tint = rarity and Looks.Colors[rarity]
    if tint and rarity ~= "Common" then
        local light = Instance.new("PointLight")
        light.Color, light.Brightness, light.Range = tint, rarity == "Legendary" and 2.2 or 1.1, 8 * s
        light.Parent = core
    end
    if rarity == "Rare" or rarity == "Epic" or rarity == "Legendary" then
        local e = Instance.new("ParticleEmitter")
        e.Texture, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", 1
        e.Color, e.Size = ColorSequence.new(Color3.new(1, 1, 1), tint), NumberSequence.new(.35 * s, 0)
        e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(.8, 1.5), NumberRange.new(1.5, 3), Vector2.new(180, 180)
        e.Rate = rarity == "Legendary" and 16 or rarity == "Epic" and 9 or 5
        e.Parent = core
    end
    return model, core
end

-- A woven twig nest, centred on the ground at `at`.
local WOOD = { { "6b3f22", "8a5530", "54301a", "a56a3c" }, { "5d7fae", "86aede", "46618f", "d8f2ff" } }
function Looks.nest(name, at, stage)
    local model, tones = Instance.new("Model"), WOOD[stage] or WOOD[1]
    model.Name = name
    local dice = Random.new(math.floor(at.X * 13 + at.Z * 7))
    local function stick(size, place, color)
        local p = Instance.new("Part")
        p.Name, p.Size, p.CFrame, p.Color, p.Material = "Twig", size, place, hex(color), Enum.Material.Wood
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
        p.Parent = model
    end
    local ground = cf(at)
    for i = 0, 2 do stick(V(4.6, .7, 4.6), ground * cf(0, .35, 0) * rot(0, i * 30), tones[3]) end
    for ring, info in { { 3.05, .45, 13, .62 }, { 2.85, 1.0, 12, .56 }, { 2.55, 1.45, 10, .46 } } do
        for i = 1, info[3] do
            local place = rot(0, i * 360 / info[3] + ring * 14 + dice:NextNumber(-6, 6)) * cf(0, info[2] + dice:NextNumber(-.12, .12), info[1])
            local thick = info[4] * dice:NextNumber(.8, 1.15)
            stick(V(dice:NextNumber(2, 2.9), thick, thick), ground * place * rot(dice:NextNumber(-25, 25), dice:NextNumber(-16, 16), dice:NextNumber(-13, 13)), tones[dice:NextInteger(1, 4)])
        end
    end
    return model
end

-- Loose sticks lying around the clearing.
function Looks.litter(name, center, stage, radius)
    local model, tones = Instance.new("Model"), WOOD[stage] or WOOD[1]
    model.Name = name
    local dice = Random.new(stage * 97)
    for _ = 1, 26 do
        local p = Instance.new("Part")
        p.Name, p.Material, p.Color = "Stick", Enum.Material.Wood, hex(tones[dice:NextInteger(1, 4)])
        p.Size = V(dice:NextNumber(1.2, 2.8), .22, .24)
        p.CFrame = cf(center) * rot(0, dice:NextNumber(0, 360)) * cf(0, .13, radius * math.sqrt(dice:NextNumber(.1, 1))) * rot(0, dice:NextNumber(0, 360))
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.Parent = model
    end
    return model
end

return Looks

