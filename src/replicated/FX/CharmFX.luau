-- What a worn neck charm gives off. The rarity decides how much, the charm itself decides what:
--   every charm      a slowly turning star of light behind the pendant and its own little particles
--   Rare and up      a light on the chest
--   Epic and up      glowing motes circling the rider like little comets
--   Legendary and up an aura rising from the feet
-- Everything lives inside the pendant's model, so it goes away together with the charm.
local FX = {}
local V, cf = Vector3.new, CFrame.new
local TAU = math.pi * 2
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local TIERS = {
    Common = { rate = 3, halo = .7, motes = 0 },
    Uncommon = { rate = 4, halo = .62, motes = 0 },
    Rare = { rate = 6, halo = .52, motes = 0, light = .7 },
    Epic = { rate = 8, halo = .44, motes = 2, light = 1 },
    Legendary = { rate = 10, halo = .36, motes = 3, light = 1.4, aura = 9 },
    Mythic = { rate = 12, halo = .28, motes = 4, light = 1.8, aura = 15 },
}
-- from, to: particle colors. fall: studs/s² downward, negative rises. flutter: side to side spread in degrees.
local THEMES = {
    LuckyAcorn = { from = "FFD38A", to = "C9762B", fall = 3 },
    PawTag = { from = "FFFFFF", to = "6FA0FF" },
    CatBell = { from = "FFF6C8", to = "FFC52E" },
    CloverLeaf = { from = "D8FFC8", to = "3CCF5B", fall = 1.6 },
    LuckyBone = { from = "FFFFFF", to = "FFD9A8" },
    SpeckledEgg = { from = "FF9CC8", to = "6CC8FF" },
    Horseshoe = { from = "FFFFFF", to = "B9CBEC" },
    HoneyComb = { from = "FFE58A", to = "FFA51F", fall = 4 },
    SeaShell = { from = "FFFFFF", to = "FF8FBE", fall = -2 },
    FrostFlake = { from = "FFFFFF", to = "8FE3FF", fall = 1.8, size = .4 },
    StormBolt = { from = "FFFFFF", to = "FFE438", quick = true },
    MoonCrescent = { from = "FFFFFF", to = "FFE08A", fall = -.8 },
    MysticEye = { from = "FFB8FA", to = "2FC4FF", fall = -1.4 },
    NovaStar = { from = "FFFFFF", to = "FF5FE6" },
    GolemHeart = { from = "D9FFE6", to = "4EFF94", fall = -1.6 },
    SunCrest = { from = "FFFFFF", to = "FFC61F", fall = -1 },
    PhoenixPlume = { from = "FFE45A", to = "F2402F", fall = -5, flame = true },
    DragonSoul = { from = "FFB0A0", to = "FF1F3F", fall = -5, flame = true },
}

-- A pale flash that settles into the charm's own color.
local function colors(a, b)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex(a)), ColorSequenceKeypoint.new(.25, Color3.fromHex(b)),
        ColorSequenceKeypoint.new(1, Color3.fromHex(b)),
    })
end
local function fade(peak) -- in, hold, out
    return NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.25, peak),
        NumberSequenceKeypoint.new(.6, peak), NumberSequenceKeypoint.new(1, 1),
    })
end
local function emitter(parent, texture, color, rate)
    local e = Instance.new("ParticleEmitter")
    -- Mostly not additive: the plaza is so bright that additive particles disappear into it.
    e.Texture, e.Color, e.Rate, e.LightEmission, e.LightInfluence = texture, color, rate, .25, 0
    e.Brightness = 1.6
    e.SpreadAngle = Vector2.new(180, 180)
    e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
    e.Parent = parent
    return e
end

-- weld(to, part) fastens a part where it is. torso and bail already stand at their final places.
-- Returns fx.step(t), called every frame, and fx.burst() for a charm that was just put on.
function FX.attach(model, bail, torso, item, weld)
    local tier, theme = TIERS[item.Rarity], THEMES[item.Id]
    local tone = colors(theme.from, theme.to)
    local toggles, motes = {}, {}
    local heart = Instance.new("Attachment")
    heart.Name, heart.CFrame = "Heart", bail.CFrame:ToObjectSpace(bail.CFrame * cf(0, -.7, 0))
    heart.Parent = bail

    local halo = emitter(heart, SPARKLE, ColorSequence.new(Color3.fromHex(theme.to)), 3)
    halo.Name, halo.Size, halo.Lifetime = "Halo", NumberSequence.new(2, 2.8), NumberRange.new(1, 1.2)
    halo.Speed, halo.Transparency = NumberRange.new(0), fade(tier.halo)
    halo.LockedToPart, halo.ZOffset, halo.RotSpeed = true, -.4, NumberRange.new(20, 45)
    table.insert(toggles, halo)

    local spark = emitter(heart, SPARKLE, tone, tier.rate)
    local size = theme.size or .46
    spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.3, size), NumberSequenceKeypoint.new(1, 0) })
    spark.Lifetime = theme.quick and NumberRange.new(.18, .4) or NumberRange.new(.8, 1.4)
    spark.Speed = theme.quick and NumberRange.new(3, 6) or NumberRange.new(.8, 2)
    spark.Acceleration = V(0, -(theme.fall or 0), 0)
    spark.ZOffset = .3
    table.insert(toggles, spark)

    if theme.flame then
        local flame = emitter(heart, FIRE, tone, 16)
        flame.Size, flame.Lifetime = NumberSequence.new(1.3, .2), NumberRange.new(.45, .8)
        flame.Speed, flame.Acceleration, flame.Transparency = NumberRange.new(.4, 1), V(0, 5, 0), fade(.2)
        flame.ZOffset = -.2
        table.insert(toggles, flame)
    end
    if tier.light then
        local light = Instance.new("PointLight")
        light.Color, light.Range, light.Brightness = Color3.fromHex(theme.to), 6, tier.light
        light.Shadows, light.Parent = false, bail
    end
    if tier.aura then
        local foot = Instance.new("Attachment")
        foot.Name, foot.Position = "CharmAura", V(0, -2.6, 0)
        foot.Parent = torso
        model.Destroying:Once(function() foot:Destroy() end)
        local aura = emitter(foot, SPARKLE, tone, tier.aura)
        aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.2, .7), NumberSequenceKeypoint.new(1, 0) })
        aura.Lifetime, aura.Speed = NumberRange.new(1, 1.7), NumberRange.new(1.6, 2.6)
        aura.Acceleration, aura.Drag = V(0, 3.4, 0), .8
        table.insert(toggles, aura)
    end

    for i = 1, tier.motes do
        local mote = Instance.new("Part")
        mote.Name, mote.Shape, mote.Size = "Mote", Enum.PartType.Ball, V(.26, .26, .26)
        mote.Color, mote.Material = Color3.fromHex(i % 2 == 0 and theme.from or theme.to), Enum.Material.Neon
        mote.CanCollide, mote.CanQuery, mote.CanTouch, mote.CastShadow = false, false, false, false
        mote.CFrame = torso.CFrame
        local comet = emitter(mote, SPARKLE, tone, 24)
        comet.Name, comet.Size, comet.Lifetime = "Comet", NumberSequence.new(.62, .08), NumberRange.new(.45, .6)
        comet.Speed, comet.Transparency = NumberRange.new(0, .2), NumberSequence.new(.05, .8)
        table.insert(toggles, comet)
        motes[i] = { weld = weld(torso, mote), phase = i / tier.motes * TAU }
        mote.Parent = model
    end

    local fx, shown = {}, true
    -- close: the camera is inside the head, where all of this would only be in the way.
    function fx.step(t, close)
        if shown == close then
            shown = not close
            for _, thing in toggles do thing.Enabled = shown end
        end
        for i, mote in motes do
            local a = t * 2.1 + mote.phase
            mote.weld.C0 = cf(math.cos(a) * 1.95, .1 + math.sin(t * 1.7 + i * 2) * .55, math.sin(a) * 1.75)
        end
    end
    function fx.burst()
        spark:Emit(10 + math.floor(tier.rate * 3))
        halo:Emit(3)
    end
    return fx
end

return FX
