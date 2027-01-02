-- The Charm Shop's keepers: a round red panda and a round raccoon.
-- Shopkeeper.new builds one behind its counter and returns
--   greet(text), bye(text)  a jump and a wave, or a slow wave goodbye, each with a speech bubble
--   serve(on)               leans over the counter while its window is open
--   update(t, dt, target)   one frame; target is the position to look at, or nil
-- CharmShop decides when each of those happens. Purely visual, built on each client.
local TweenService = game:GetService("TweenService")
local modulesRoot = script.Parent.Parent.Parent.Parent
local Models = require(modulesRoot:WaitForChild("Models"):WaitForChild("Props"):WaitForChild("CharmModels"))
local Sfx = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("Sfx"))
local Keeper = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local INK = "1E1626"

-- patch: the fur around the eyes. hat: which of the two hats below.
local COATS = {
    { fur = "D9703A", dark = "6B3426", pale = "FFF1DC", patch = "FFF1DC", apron = "2FA84A", scarf = "FFD34D", hat = "bowler" }, -- red panda
    { fur = "98A2B5", dark = "4A5266", pale = "F4F6FA", patch = "4A5266", apron = "E0A32E", scarf = "FF6F7F", hat = "beret" }, -- raccoon
}
local GREET, BYE = 2.4, 2.8 -- seconds

local function bubble(adornee)
    local board = Instance.new("BillboardGui")
    board.Name, board.Size = "Speech", UDim2.fromScale(7.6, 2.3)
    -- Pulled toward the camera, so it floats in front of the awning instead of inside it.
    board.StudsOffsetWorldSpace, board.StudsOffset, board.MaxDistance = V(0, 3.4, 0), V(0, 0, 6.5), 90
    board.LightInfluence, board.Enabled = 0, false
    board.Adornee, board.Parent = adornee, adornee
    local holder = Instance.new("Frame")
    holder.Size, holder.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    holder.Parent = board
    local scale = Instance.new("UIScale")
    scale.Scale = 0
    scale.Parent = holder
    local tail = Instance.new("Frame")
    tail.AnchorPoint, tail.Position, tail.Size = Vector2.new(.5, .5), UDim2.fromScale(.5, .74), UDim2.fromScale(.24, .24)
    tail.SizeConstraint, tail.Rotation = Enum.SizeConstraint.RelativeYY, 45
    tail.BackgroundColor3, tail.BorderSizePixel = Color3.new(1, 1, 1), 0
    tail.Parent = holder
    local body = Instance.new("Frame")
    body.Position, body.Size = UDim2.fromScale(.04, .06), UDim2.fromScale(.92, .7)
    body.BackgroundColor3, body.BorderSizePixel, body.ZIndex = Color3.new(1, 1, 1), 0, 2
    body.Parent = holder
    local corner = Instance.new("UICorner")
    corner.CornerRadius, corner.Parent = UDim.new(.45, 0), body
    local label = Instance.new("TextLabel")
    label.AnchorPoint, label.Position, label.Size = Vector2.new(.5, .5), UDim2.fromScale(.5, .5), UDim2.fromScale(.88, .64)
    label.BackgroundTransparency, label.TextScaled, label.ZIndex = 1, true, 3
    label.Font, label.TextColor3 = Enum.Font.FredokaOne, Color3.fromHex("2A2233")
    label.Parent = body
    local turn = 0
    return function(text, life)
        turn += 1
        local mine = turn
        label.Text, board.Enabled, scale.Scale = text, true, .3
        TweenService:Create(scale, TweenInfo.new(.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        task.delay(life, function()
            if mine ~= turn then return end
            TweenService:Create(scale, TweenInfo.new(.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
            task.wait(.18)
            if mine == turn then board.Enabled = false end
        end)
    end
end

-- at: his feet. He faces -Z like everything else in the shop.
function Keeper.new(parent, at, side, charmId)
    local C = COATS[side]
    local m = Instance.new("Model")
    m.Name = "Shopkeeper"
    local parts, frames, groupOf, offsets = {}, {}, {}, {}
    local function track(group, p, offset)
        local i = #parts + 1
        parts[i], groupOf[i], offsets[i], frames[i] = p, group, offset, at
        return p
    end
    local function add(group, name, shape, size, offset, color)
        local p = Instance.new("Part")
        p.Name, p.Size, p.Color, p.Material = name, size, Color3.fromHex(color), Enum.Material.SmoothPlastic
        p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
        p.CastShadow = size.X > 1.4
        if shape == "disc" then
            p.Shape = Enum.PartType.Cylinder
        else
            local mesh = Instance.new("SpecialMesh")
            mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
        end
        p.Parent = m
        return track(group, p, offset)
    end
    local function oval(group, name, w, h, d, offset, color) return add(group, name, "oval", V(w, h, d), offset, color) end
    -- Upright round plate, for hats.
    local function disc(group, name, dia, h, offset, color) return add(group, name, "disc", V(h, dia, dia), offset * rot(0, 0, math.pi / 2), color) end

    ------------------------------------------------ body
    oval("body", "Body", 2.6, 3.1, 2.2, cf(0, 1.45, 0), C.fur)
    oval("body", "Belly", 1.9, 2.3, 1, cf(0, 1.4, -.72), C.pale)
    oval("body", "Apron", 2.3, 2, 1.3, cf(0, .75, -.62), C.apron)
    for _, s in { -1, 1 } do oval("body", "Strap", .3, 1.7, .3, cf(s * .72, 1.75, -.86) * rot(-.28, 0, s * .12), C.apron) end
    oval("body", "Scarf", 2.1, .62, 1.9, cf(0, 2.5, -.05), C.scarf)
    for _, s in { -1, 1 } do
        local arm = s < 0 and "left" or "right"
        oval(arm, "Arm", .82, 1.75, .82, cf(0, -.62, 0), C.dark)
        oval(arm, "Paw", .92, .84, .92, cf(0, -1.42, 0), C.dark)
        oval(arm, "Pad", .44, .4, .16, cf(0, -1.46, .42), "FF9DB0")
        for i = -1, 1 do oval(arm, "Bean", .16, .18, .12, cf(i * .22, -1.72 + math.abs(i) * .07, .32), "FF9DB0") end
    end
    for i = 1, 6 do
        local wide = ({ .8, 1.05, 1.22, 1.28, 1.16, .82 })[i]
        oval("tail" .. i, "Tail", wide, .92, wide, cf(), i % 2 == 0 and (side == 1 and i < 6 and C.pale or C.dark) or C.fur)
    end

    ------------------------------------------------ head
    local skull = oval("head", "Head", 3.4, 2.8, 2.7, cf(0, 1.2, 0), C.fur)
    for _, s in { -1, 1 } do
        oval("head", "Fluff", 1.25, 1.1, 1.1, cf(s * 1.08, .62, -.55) * rot(0, 0, s * .3), C.pale)
        oval("head", "Muzzle", .86, .72, .8, cf(s * .27, .6, -1.14), C.pale)
        oval("head", "Patch", side == 1 and 1.02 or 1.5, side == 1 and 1.12 or 1.16, side == 1 and .5 or .62, cf(s * (side == 1 and .68 or .8), 1.22, -.98) * rot(0, s * -.36, s * .22), C.patch)
        oval("head", "Brow", .4, .24, .24, cf(s * .7, 2.02, -.98) * rot(0, 0, s * .2), C.pale)
        oval("head", "Blush", .5, .3, .16, cf(s * 1.12, .74, -1.03) * rot(0, s * -.6, 0), "FF8FA3")
        oval("ear" .. (s < 0 and "L" or "R"), "Ear", 1.1, 1.2, .6, cf(0, .3, 0), side == 1 and C.fur or C.dark)
        oval("ear" .. (s < 0 and "L" or "R"), "InnerEar", .68, .78, .36, cf(0, .26, -.18), side == 1 and C.pale or "FFB4C2")
    end
    oval("head", "Nose", .42, .3, .3, cf(0, .88, -1.5), INK)
    oval("head", "NoseShine", .14, .08, .08, cf(-.07, .95, -1.63), "FFFFFF")

    -- Two sets of eyes and two mouths. face() shows one of each.
    local open, shut, smile, talk = {}, {}, {}, {}
    for _, s in { -1, 1 } do
        local eye = cf(s * .66, 1.26, -1.2) * rot(0, s * -.3, 0)
        table.insert(open, oval("head", "EyeWhite", .72, .9, .3, eye, "FFFFFF"))
        table.insert(open, oval("head", "Pupil", .58, .76, .3, eye * cf(s * -.03, -.02, -.06), INK))
        table.insert(open, oval("head", "Iris", .4, .32, .12, eye * cf(s * -.03, -.2, -.17), side == 1 and "A5642E" or "4C8FD6"))
        table.insert(open, oval("head", "Glint", .24, .28, .1, eye * cf(-.12, .17, -.19), "FFFFFF"))
        table.insert(open, oval("head", "GlintSmall", .1, .12, .08, eye * cf(.12, -.14, -.23), "FFFFFF"))
        local lid = side == 1 and INK or "FFFFFF"
        for _, k in { -1, 1 } do
            table.insert(shut, oval("head", "Lid", .42, .15, .2, eye * cf(k * .14, 0, -.1) * rot(0, 0, k * -.62), lid))
        end
        table.insert(smile, oval("head", "Smile", .28, .1, .12, cf(s * .12, .54, -1.52) * rot(0, 0, s * .4), INK))
    end
    table.insert(talk, oval("head", "Mouth", .5, .46, .3, cf(0, .46, -1.42), "7A2230"))
    table.insert(talk, oval("head", "Tongue", .32, .2, .2, cf(0, .36, -1.52), "FF8FA3"))

    if C.hat == "bowler" then
        local tip = cf(.42, 2.56, -.1) * rot(0, 0, -.2)
        disc("head", "Brim", 1.75, .14, tip, "238A3B")
        disc("head", "Band", 1.2, .24, tip * cf(0, .16, 0), "FFF1B8")
        oval("head", "Hat", 1.24, 1.2, 1.24, tip * cf(0, .3, 0), "2FA84A")
        for i = 0, 3 do
            local a = math.rad(45 + i * 90)
            oval("head", "Clover", .26, .26, .12, tip * cf(math.cos(a) * .12, .36 + math.sin(a) * .12, -.6), "9BF573")
        end
    else
        local tip = cf(-.36, 2.5, 0) * rot(0, 0, .22)
        oval("head", "Beret", 2.2, .76, 2, tip, "E0A32E")
        disc("head", "Band", 1.3, .2, tip * cf(.08, -.24, 0), "B97F1E")
        oval("head", "Stalk", .2, .4, .2, tip * cf(0, .42, 0), "B97F1E")
    end
    m.Parent = parent

    -- He wears what he sells.
    local charm = Models.build(charmId)
    charm:ScaleTo(.5)
    for _, p in charm:GetChildren() do track("charm", p, charm:GetPivot():ToObjectSpace(p.CFrame)) end
    charm.Parent = m

    ------------------------------------------------ face
    local function show(list, on) for _, p in list do p.Transparency = on and 0 or 1 end end
    local closed, talking = nil, nil
    local function face(nowClosed, nowTalking)
        if nowClosed ~= closed then
            closed = nowClosed
            show(open, not closed) show(shut, closed)
        end
        if nowTalking ~= talking then
            talking = nowTalking
            show(smile, not talking) show(talk, talking)
        end
    end

    ------------------------------------------------ motion
    local say = bubble(skull)
    local keeper = {}
    local act, since, serving = nil, 0, false
    local blinkAt, twitchAt, twitchEar = 0, 0, 1
    local yaw, pitch, right, left, lean, tilt, droop = 0, 0, 0, 0, 0, 0, 0
    local pose = {}

    local function start(name, text, life, pitches)
        act, since = name, os.clock()
        say(text, life - .3)
        for i, speed in pitches do
            task.delay((i - 1) * .13, function() Sfx.at(at.Position, "pop", speed, .26, 70) end)
        end
    end
    function keeper.greet(text) start("greet", text, GREET, { 1.7, 2.1 }) end
    function keeper.bye(text) start("bye", text, BYE, { 1.9, 1.5 }) end
    function keeper.serve(on) serving = on end

    function keeper.update(t, dt, target)
        dt = math.min(dt, .1)
        local function ease(speed) return 1 - math.exp(-dt * speed) end
        local age = t - since
        if act and age > (act == "greet" and GREET or BYE) then act = nil end

        -- Where to look: at the player, or slowly around.
        local toYaw, toPitch = math.sin(t * .5) * .3, math.sin(t * .8) * .04
        if target then
            local seen = at:PointToObjectSpace(target)
            toYaw = math.clamp(math.atan2(-seen.X, -seen.Z), -1.05, 1.05)
            toPitch = math.clamp(math.atan2(seen.Y - 3.4, V(seen.X, 0, seen.Z).Magnitude), -.3, .3)
        end
        yaw += (toYaw - yaw) * ease(6)
        pitch += (toPitch - pitch) * ease(6)

        local hop, toRight, toLeft, toTilt, toDroop, happy, chat = 0, 0, 0, math.sin(t * .9) * .05, 0, false, false
        local swing = math.sin(t * 13) * .3
        if act == "greet" then
            if age < 1 then hop = math.abs(math.sin(age * math.pi * 2)) * (age < .5 and .62 or .34) end
            toRight, toLeft = age < GREET - .35 and 1 or 0, age < 1 and .9 or 0
            toTilt = math.sin(age * 6) * .1
            happy, chat = age < 1.5, age < 1.7 and math.sin(age * 19) > -.35
        elseif act == "bye" then
            swing = math.sin(t * 8.5) * .42
            toRight, toTilt = age < BYE - .4 and 1 or 0, .2
            happy, chat = age > .35 and age < 1.7, age < 1.3 and math.sin(age * 16) > -.2
            toDroop = age > 1.7 and 1 or 0 -- a little sad to see them go
        elseif serving then
            toTilt = math.sin(t * 1.3) * .12
        end
        right += (toRight - right) * ease(11)
        left += (toLeft - left) * ease(11)
        lean += ((serving and not act and 1 or 0) - lean) * ease(6)
        tilt += (toTilt - tilt) * ease(8)
        droop += (toDroop - droop) * ease(6)

        if t > blinkAt + .13 then blinkAt = t + 1.8 + math.random() * 3 end
        if t > twitchAt + .35 then twitchAt, twitchEar = t + 2.5 + math.random() * 4, math.random() < .5 and -1 or 1 end
        face(happy or t > blinkAt, chat)

        -- Paws down on the counter at rest.
        local breath = math.sin(t * 2.2) * .05
        local body = at * cf(0, breath + hop, lean * -.25) * rot(lean * -.14, yaw * .35, tilt * -.35)
        local head = body * cf(0, 2.45 + breath * .6 - math.max(0, .12 - hop) * .4, 0)
            * rot(pitch - lean * -.06, yaw * .65, 0) * rot(math.sin(t * 1.1) * .03, 0, tilt)
        pose.body, pose.head = body, head
        for _, s in { -1, 1 } do
            local up = s < 0 and left or right
            local arm = body * cf(s * 1.12, 2.05, -.25) * rot(1 + up * 1.62, 0, s * (.1 + up * (.72 + swing)))
            if s < 0 then pose.left = arm else pose.right = arm end
            local flick = (s == twitchEar and t > twitchAt) and math.sin((t - twitchAt) / .35 * math.pi * 3) * .16 or 0
            pose[s < 0 and "earL" or "earR"] = head * cf(s * 1.12, 2.02, .1) * rot(0, 0, s * (-.42 - droop * .5 + flick))
        end
        local link = body * cf(1.05, .7, .7) * rot(0, 0, -.95)
        local wag = act and 7 or 1.9
        for i = 1, 6 do
            pose["tail" .. i] = link
            link *= cf(0, .6, 0) * rot(0, 0, .24 + math.sin(t * wag - i * .5) * (act and .1 or .06))
        end
        pose.charm = body * cf(0, 2.28, -1.12) * rot(-.1, 0, math.sin(t * 2.2) * .08 + hop * .2)
        for i, group in groupOf do frames[i] = pose[group] * offsets[i] end
        workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end
    keeper.update(0, 0, nil)
    return keeper
end

return Keeper
