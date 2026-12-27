-- Client-only combat effects: claw slashes, shock ring, sparks, damage numbers and camera punch.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Sfx = require(script.Parent.Parent:WaitForChild("Core"):WaitForChild("Sfx"))
local FX = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local SIGHT = 260

local folder = workspace:FindFirstChild("EggRidersFX") or Instance.new("Folder")
folder.Name = "EggRidersFX"
folder.Parent = workspace

local palette = {
    ForestGolem = "4EFF94",
    DesertAnubis = "FFD24A",
    Puppy = "E8B468", Cat = "FFB88C", Bunny = "FFA6D2", Fox = "FF7E38",
    Wolf = "92C4FF", Bear = "D4925A", GoldenLion = "FFD438", FrostWolf = "7AEBFF",
    BabyDragon = "58E88C", Phoenix = "FF6434",
    SunFox = "FF9C3B", SandJackal = "E8B458", DuneScorpion = "FF8426",
    DawnStag = "FFE066", OasisCobra = "36E8D8", SunScarab = "FFD848",
    SolarFalcon = "FFDE4A", FrostFang = "7AEBFF",
    Silver = "DCEBFF", Gold = "FFC21F", Diamond = "58F4FF",
}
function FX.colorOf(species, mutation)
    if mutation == "Rainbow" then return Color3.fromHSV(os.clock() * .9 % 1, .65, 1) end
    return Color3.fromHex(palette[mutation or ""] or palette[species or ""] or "FFD75A")
end

local function visible(position)
    local camera = workspace.CurrentCamera
    return camera and (camera.CFrame.Position - position).Magnitude < SIGHT
end

local function anchor(position, life)
    local p = Instance.new("Part")
    p.Name = "FX"
    p.Size, p.CFrame, p.Transparency = V(.2, .2, .2), cf(position), 1
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.Parent = folder
    task.delay(life, p.Destroy, p)
    return p
end

local function tween(obj, t, goal, style, dir)
    TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal):Play()
end

-- Three curved claw marks facing the viewer.
local function slashes(position, color, power)
    local camera = workspace.CurrentCamera
    local base = anchor(position, .5)
    base.CFrame = CFrame.lookAt(position, camera.CFrame.Position) * rot(0, 0, math.rad(math.random(-24, 24)))
    local flip = math.random() < .5 and -1 or 1
    for i = -1, 1 do
        local a, b = Instance.new("Attachment"), Instance.new("Attachment")
        local reach = (2.7 - math.abs(i) * .5) * power
        -- Marks run along (flip, 1) and are spread across it, so they stay three separate claws.
        local along, across = V(flip, 1, 0).Unit, V(-flip, 1, 0).Unit * (i * 1.25 * power)
        local tilt = math.rad(flip > 0 and 225 or -45)
        a.CFrame = cf(along * reach * 1.35 + across + V(0, 0, -.6)) * rot(0, 0, tilt)
        b.CFrame = cf(along * -reach * 1.35 + across + V(0, 0, -.6)) * rot(0, 0, tilt)
        a.Parent, b.Parent = base, base
        for layer = 1, 2 do
            local beam = Instance.new("Beam")
            beam.Attachment0, beam.Attachment1 = a, b
            beam.CurveSize0, beam.CurveSize1 = 1.5 * power, 1.5 * power
            beam.Segments, beam.FaceCamera, beam.LightEmission, beam.LightInfluence = 14, true, layer == 1 and .25 or .9, 0
            beam.Color = ColorSequence.new(layer == 1 and color or Color3.new(1, 1, 1))
            beam.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.3, .1),
                NumberSequenceKeypoint.new(.7, .1), NumberSequenceKeypoint.new(1, 1),
            })
            beam.ZOffset = layer * .2
            local w = (layer == 1 and .72 or .17) * power
            beam.Width0, beam.Width1 = 0, 0
            beam.Parent = base
            task.delay((i + 1) * .035, function()
                beam.Width0, beam.Width1 = w, w
                tween(beam, .27, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
            end)
        end
    end
end

local function ring(position, color, power)
    local base = anchor(position, .55)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromScale(1.2 * power, 1.2 * power)
    bb.LightInfluence, bb.Brightness = 0, 2
    bb.Parent = base
    local f = Instance.new("Frame")
    f.Size, f.Position = UDim2.fromScale(.8, .8), UDim2.fromScale(.1, .1)
    f.BackgroundColor3, f.BackgroundTransparency = color, .6
    f.Parent = bb
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = f
    local s = Instance.new("UIStroke") s.Color, s.Thickness = color, 9 s.Parent = f
    tween(bb, .38, { Size = UDim2.fromScale(10 * power, 10 * power) }, Enum.EasingStyle.Quart)
    tween(f, .16, { BackgroundTransparency = 1 })
    tween(s, .38, { Thickness = 0, Transparency = 1 })
end

local function burst(position, color, count, power)
    local base = anchor(position, 1.3)
    local spark = Instance.new("ParticleEmitter")
    spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    spark.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
    spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, .95 * power), NumberSequenceKeypoint.new(1, 0) })
    spark.Lifetime = NumberRange.new(.3, .75)
    spark.Speed = NumberRange.new(14 * power, 30 * power)
    spark.SpreadAngle = Vector2.new(180, 180)
    spark.Acceleration, spark.Drag = V(0, -36, 0), 2.5
    spark.LightEmission, spark.Rate = 1, 0
    spark.Parent = base
    spark:Emit(count)
    local smoke = Instance.new("ParticleEmitter")
    smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
    smoke.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), .55))
    smoke.Size = NumberSequence.new(1.2 * power, 3.6 * power)
    smoke.Transparency = NumberSequence.new(.55, 1)
    smoke.Lifetime, smoke.Speed = NumberRange.new(.35, .7), NumberRange.new(4, 9)
    smoke.SpreadAngle, smoke.Rate, smoke.Drag = Vector2.new(180, 180), 0, 3
    smoke.Parent = base
    smoke:Emit(math.floor(count / 3))
    local light = Instance.new("PointLight")
    light.Color, light.Range, light.Brightness = color, 16 * power, 5
    light.Parent = base
    tween(light, .3, { Brightness = 0 })
end

function FX.number(position, text, color, size, life, strokeThickness, strokeColor)
    if not visible(position) then return end
    life = life or .85
    local base = anchor(position + V((math.random() - .5) * 2.4, 0, (math.random() - .5) * 2.4), life + .1)
    local bb = Instance.new("BillboardGui")
    bb.Size, bb.AlwaysOnTop, bb.MaxDistance = UDim2.fromOffset(210, 64), true, 170
    bb.Parent = base
    local t = Instance.new("TextLabel")
    t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    t.AnchorPoint, t.Position = Vector2.new(.5, .5), UDim2.fromScale(.5, .5)
    t.Font, t.Text, t.TextColor3, t.TextSize = Enum.Font.FredokaOne, text, color, 28 * (size or 1)
    t.Parent = bb
    local s = Instance.new("UIStroke")
    s.Thickness, s.Color = strokeThickness or 3, strokeColor or Color3.fromRGB(26, 20, 38)
    s.LineJoinMode = Enum.LineJoinMode.Round
    s.Parent = t
    local scale = Instance.new("UIScale") scale.Scale = .35 scale.Parent = t
    tween(scale, .2, { Scale = 1 }, Enum.EasingStyle.Back)
    tween(base, life, { CFrame = base.CFrame + V(0, 3.4, 0) })
    task.delay(life * .55, function()
        tween(t, life * .45, { TextTransparency = 1 })
        tween(s, life * .45, { Transparency = 1 })
    end)
end

-- Camera feedback only for the local player's own hits.
local shakeUntil, shakePower, restFov = 0, 0, nil
RunService:BindToRenderStep("EggRidersShake", Enum.RenderPriority.Camera.Value + 1, function()
    local camera = workspace.CurrentCamera
    local left = shakeUntil - os.clock()
    if not camera then return end
    if left <= 0 then
        if restFov then camera.FieldOfView = restFov restFov = nil end
        return
    end
    local k = shakePower * math.min(1, left / .22)
    restFov = restFov or camera.FieldOfView
    camera.FieldOfView = restFov - 5 * k
    if camera.CameraType ~= Enum.CameraType.Scriptable then
        local t = os.clock() * 46
        camera.CFrame *= cf(math.noise(t, 1) * k * .6, math.noise(t, 7) * k * .6, 0) * rot(0, 0, math.noise(t, 13) * k * .03)
    end
end)
function FX.shake(power, duration)
    shakePower = power
    shakeUntil = math.max(shakeUntil, os.clock() + (duration or .22))
end

-- opts: color, power, text, own (local player's hit), big
function FX.impact(position, opts)
    if not visible(position) then return end
    local power = (opts.power or 1) * (opts.big and 1.45 or 1)
    slashes(position, opts.color, power)
    ring(position, opts.color, power)
    burst(position, opts.color, opts.big and 26 or 14, power)
    if opts.text then FX.number(position + V(0, 1.6 * power, 0), opts.text, opts.big and Color3.fromHex("FFE14A") or Color3.new(1, 1, 1), opts.big and 1.4 or 1) end
    Sfx.at(position, "slash", .95 + math.random() * .25, .32)
    Sfx.at(position, opts.big and "bass" or "hit", opts.big and 1.25 or 1.1 + math.random() * .2, .3)
    if opts.own then FX.shake(opts.big and .95 or .5, opts.big and .3 or .18) end
end

function FX.explode(position, color, power)
    if not visible(position) then return end
    power = power or 2
    for i = 0, 2 do
        task.delay(i * .13, function()
            ring(position, i == 1 and Color3.new(1, 1, 1) or color, power * (1 + i * .35))
            burst(position + V(math.random(-3, 3), i * 1.6, math.random(-3, 3)), color, 34, power * .8)
        end)
    end
    Sfx.at(position, "bass", .7, .28, 170)
    FX.shake(.8, .4)
end

-- Red pulse when the local player's pet is hurt.
local Lighting = game:GetService("Lighting")
function FX.hurt(strength)
    local tint = Lighting:FindFirstChild("EggRidersHurt")
    if not tint then
        tint = Instance.new("ColorCorrectionEffect")
        tint.Name = "EggRidersHurt"
        tint.Parent = Lighting
    end
    tint.TintColor = Color3.new(1, 1 - .5 * strength, 1 - .5 * strength)
    tween(tint, .45, { TintColor = Color3.new(1, 1, 1) })
end

function FX.poof(position, color)
    if not visible(position) then return end
    ring(position, color, .55)
    burst(position, color, 10, .7)
end

-- Glowing circular attack hitbox ring on the ground (matches bright cyan/white aura style).
-- Accepts a BasePart (follows its position live) or a static Vector3.
function FX.hitbox(target, radius, color, duration)
    local isPart = typeof(target) == "Instance" and target:IsA("BasePart")
    local center = isPart and target.Position or target
    if not center or not visible(center) then return end
    radius = radius or 16
    color = color or Color3.fromRGB(115, 244, 255)
    duration = duration or 0.45

    local function groundYOf(pos)
        return pos.Y < 8 and 0.14 or (pos.Y - 2.8)
    end

    local pad = 1.6
    local size = (radius + pad) * 2
    local part = Instance.new("Part")
    part.Name = "AttackHitbox"
    part.Size = V(size, 0.1, size)
    part.CFrame = cf(center.X, groundYOf(center), center.Z)
    part.Transparency = 1
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Parent = folder

    local gui = Instance.new("SurfaceGui")
    gui.Face = Enum.NormalId.Top
    gui.LightInfluence = 0
    gui.Brightness = 2.2
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 32
    gui.Parent = part

    -- Outer soft cyan glow ring
    local frac = radius / (radius + pad)
    local outer = Instance.new("Frame")
    outer.Name = "GlowRing"
    outer.AnchorPoint = Vector2.new(0.5, 0.5)
    outer.Position = UDim2.fromScale(0.5, 0.5)
    outer.Size = UDim2.fromScale(frac, frac)
    outer.BackgroundColor3 = color
    outer.BackgroundTransparency = 0.92
    outer.BorderSizePixel = 0
    outer.Parent = gui
    Instance.new("UICorner", outer).CornerRadius = UDim.new(1, 0)

    local outerStroke = Instance.new("UIStroke", outer)
    outerStroke.Color = color
    outerStroke.Thickness = 22
    outerStroke.Transparency = 0.32

    -- Crisp bright white-cyan core ring
    local core = Instance.new("Frame")
    core.Name = "CoreRing"
    core.AnchorPoint = Vector2.new(0.5, 0.5)
    core.Position = UDim2.fromScale(0.5, 0.5)
    core.Size = UDim2.fromScale(1, 1)
    core.BackgroundTransparency = 1
    core.BorderSizePixel = 0
    core.Parent = outer
    Instance.new("UICorner", core).CornerRadius = UDim.new(1, 0)

    local coreStroke = Instance.new("UIStroke", core)
    coreStroke.Color = Color3.fromRGB(235, 253, 255)
    coreStroke.Thickness = 9
    coreStroke.Transparency = 0.05

    tween(outer, duration, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    tween(outerStroke, duration, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    tween(coreStroke, duration, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

    local conn = nil
    if isPart then
        conn = RunService.RenderStepped:Connect(function()
            if not part.Parent or not target.Parent then
                if conn then conn:Disconnect(); conn = nil end
                return
            end
            local pos = target.Position
            part.CFrame = cf(pos.X, groundYOf(pos), pos.Z)
        end)
    end

    task.delay(duration + 0.05, function()
        if conn then conn:Disconnect(); conn = nil end
        if part.Parent then part:Destroy() end
    end)
end

-- Ground telegraph for boss attacks using server StrikeReach and StrikeImpactAt.
-- Returns a handle with .update(bossPos, targetPos, now) and .cancel() so defeats/round changes clear it immediately.
function FX.telegraph(reach, color, startAt, impactAt, kind)
    reach = math.max(2, reach or 17)
    color = color or Color3.fromRGB(255, 198, 56)
    local duration = math.max(0.12, (impactAt or (startAt + 0.55)) - startAt)
    local isAoE = (kind == "SandCleave" or kind == "GroundSmash")
    local isSlam = (kind == "StaffSlam" or kind == "HeavyStrike")

    local pad = 1.4
    local span = (reach + pad) * 2
    local part = Instance.new("Part")
    part.Name = "BossTelegraph"
    part.Size = V(span, 0.12, span)
    part.Transparency = 1
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Parent = folder

    local gui = Instance.new("SurfaceGui")
    gui.Face = Enum.NormalId.Top
    gui.LightInfluence = 0
    gui.Brightness = 2.0
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 24
    gui.Parent = part

    local frac = reach / (reach + pad)
    local outer = Instance.new("Frame")
    outer.Name = "OuterDanger"
    outer.AnchorPoint = Vector2.new(0.5, 0.5)
    outer.Position = UDim2.fromScale(0.5, 0.5)
    outer.Size = UDim2.fromScale(frac, frac)
    outer.BackgroundColor3 = color
    outer.BackgroundTransparency = isAoE and 0.86 or 0.93
    outer.BorderSizePixel = 0
    outer.Parent = gui
    Instance.new("UICorner", outer).CornerRadius = UDim.new(1, 0)

    local outerStroke = Instance.new("UIStroke", outer)
    outerStroke.Color = color
    outerStroke.Thickness = isAoE and 18 or (isSlam and 14 or 10)
    outerStroke.Transparency = 0.15

    -- Inner progress disc expands from 0 -> 100% of StrikeReach right at StrikeImpactAt!
    local fill = Instance.new("Frame")
    fill.Name = "ProgressFill"
    fill.AnchorPoint = Vector2.new(0.5, 0.5)
    fill.Position = UDim2.fromScale(0.5, 0.5)
    fill.Size = UDim2.fromScale(0.05, 0.05)
    fill.BackgroundColor3 = color
    fill.BackgroundTransparency = isAoE and 0.68 or 0.80
    fill.BorderSizePixel = 0
    fill.Parent = outer
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local fillStroke = Instance.new("UIStroke", fill)
    fillStroke.Color = Color3.fromRGB(255, 250, 215)
    fillStroke.Thickness = isAoE and 8 or 5
    fillStroke.Transparency = 0.2

    -- Aim indicator line on the ground for targeted single-target skills (StaffSlam / HeavyStrike)
    local aimPart = nil
    if isSlam then
        aimPart = Instance.new("Part")
        aimPart.Name = "BossAimBeam"
        aimPart.Material = Enum.Material.Neon
        aimPart.Color = color
        aimPart.Transparency = 0.42
        aimPart.Anchored = true
        aimPart.CanCollide = false
        aimPart.CanQuery = false
        aimPart.CanTouch = false
        aimPart.CastShadow = false
        aimPart.Size = V(0.75, 0.12, 1)
        aimPart.Parent = folder
    end

    local cancelled = false
    local handle = {}
    function handle.update(bossPos, targetPos, now)
        if cancelled or not part.Parent then return end
        local y = (bossPos.Y < 8) and 0.16 or (bossPos.Y - 2.6)
        part.CFrame = cf(bossPos.X, y, bossPos.Z)
        local p = math.clamp((now - startAt) / duration, 0, 1)
        local easeP = 0.08 + 0.92 * p
        fill.Size = UDim2.fromScale(easeP, easeP)
        fill.BackgroundTransparency = (isAoE and 0.72 or 0.84) - p * 0.22
        outerStroke.Transparency = 0.25 - p * 0.20
        if aimPart and aimPart.Parent then
            if targetPos then
                local flatDir = V(targetPos.X - bossPos.X, 0, targetPos.Z - bossPos.Z)
                local dist = flatDir.Magnitude
                if dist > 0.5 then
                    local len = math.min(dist, reach)
                    local dir = flatDir.Unit
                    local mid = V(bossPos.X, y + 0.06, bossPos.Z) + dir * (len * 0.5)
                    aimPart.Size = V(0.65 + p * 0.45, 0.12, len)
                    aimPart.CFrame = CFrame.lookAt(mid, mid + dir)
                    aimPart.Transparency = 0.55 - p * 0.35
                else
                    aimPart.Transparency = 1
                end
            else
                aimPart.Transparency = 1
            end
        end
    end
    function handle.cancel()
        if cancelled then return end
        cancelled = true
        if part.Parent then part:Destroy() end
        if aimPart and aimPart.Parent then aimPart:Destroy() end
    end
    return handle
end

-- Skill-specific impact burst synced directly to server StrikeImpactAt.
function FX.bossSkillImpact(skill, bossPos, targetPos, yaw, reach, color, localRoot)
    if not visible(bossPos) then return end
    reach = reach or 17
    color = color or Color3.fromRGB(255, 206, 62)

    if skill == "SandCleave" or skill == "GroundSmash" then
        -- 360-degree AoE shockwave ring around bossPos at exact StrikeReach!
        local aoeColor = (skill == "SandCleave") and Color3.fromRGB(255, 198, 52) or Color3.fromRGB(78, 255, 148)
        local accentColor = (skill == "SandCleave") and Color3.fromRGB(72, 244, 236) or Color3.fromRGB(190, 255, 168)
        FX.hitbox(V(bossPos.X, 0.2, bossPos.Z), reach, aoeColor, 0.55)
        ring(bossPos + V(0, 2.2, 0), accentColor, 2.4)
        burst(bossPos + V(0, 1.4, 0), aoeColor, 38, 1.9)
        -- Radial sand/stone plumes around the boss sweep arc
        local count = (skill == "SandCleave") and 8 or 6
        for i = 1, count do
            local a = (i / count) * math.pi * 2
            local r = reach * 0.62
            local sp = V(bossPos.X + math.cos(a) * r, 1.1, bossPos.Z + math.sin(a) * r)
            burst(sp, i % 2 == 0 and accentColor or aoeColor, 8, 1.0)
        end
        Sfx.at(bossPos, "bass", skill == "SandCleave" and 0.85 or 0.62, 0.72, 220)
        Sfx.at(bossPos, "slash", 0.75, 0.55, 220)
        if localRoot and (localRoot.Position - bossPos).Magnitude <= reach + 10 then
            FX.shake(0.95, 0.34)
        end
        return
    end

    -- Single-target aimed strike (StaffSlam, HeavyStrike, BasicAttack): land at target if in reach, else in front of boss
    local front = cf(bossPos) * rot(0, yaw or 0, 0)
    local inReach = targetPos ~= nil and (targetPos - bossPos).Magnitude <= reach
    local spot = inReach and targetPos or (front * cf(0, 1.5, -8.5)).Position
    local isHeavy = (skill == "StaffSlam" or skill == "HeavyStrike")
    local impactColor = (skill == "StaffSlam") and Color3.fromRGB(72, 246, 238) or color

    FX.impact(spot, { color = impactColor, power = isHeavy and 2.15 or 1.65, big = true })
    FX.poof(V(spot.X, 0.6, spot.Z), color)
    if skill == "StaffSlam" then
        -- Vertical golden-cyan divine staff slam pillar & ground crater ring at impact spot!
        local pillar = Instance.new("Part")
        pillar.Name = "StaffSlamPillar"
        pillar.Shape = Enum.PartType.Cylinder
        pillar.Size = V(14, 2.6, 2.6)
        pillar.CFrame = cf(spot.X, 7.0, spot.Z) * rot(0, 0, math.pi / 2)
        pillar.Color = impactColor
        pillar.Material = Enum.Material.Neon
        pillar.Transparency = 0.25
        pillar.Anchored, pillar.CanCollide, pillar.CanQuery, pillar.CanTouch, pillar.CastShadow = true, false, false, false, false
        pillar.Parent = folder
        tween(pillar, 0.35, { Size = V(16, 0.1, 0.1), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        task.delay(0.38, pillar.Destroy, pillar)
        FX.hitbox(V(spot.X, 0.2, spot.Z), 6.5, color, 0.45)
        Sfx.at(spot, "bass", 0.72, 0.78, 220)
    end
    Sfx.at(spot, "thud", isHeavy and 0.54 or 0.64, isHeavy and 0.80 or 0.65, 220)
    if localRoot and (localRoot.Position - spot).Magnitude <= 26 then
        FX.shake(isHeavy and 0.85 or 0.55, isHeavy and 0.30 or 0.22)
    end
end

return FX

