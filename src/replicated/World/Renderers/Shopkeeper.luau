-- The Charm Shop's keepers: a red panda and a raccoon, in the same studded blocks as the pets.
-- Shopkeeper.new builds one behind its counter and returns
--   greet(text), bye(text)  a jump and a wave, or a slow wave goodbye, each with a speech bubble
--   serve(on)               leans over the counter while its window is open
--   update(t, dt, target)   one frame; target is the position to look at, or nil
-- CharmShop decides when each of those happens. Purely visual, built on each client.
local TweenService = game:GetService("TweenService")
local modulesRoot = script.Parent.Parent.Parent
local Models = require(modulesRoot:WaitForChild("Models"):WaitForChild("CharmModels"))
local Sfx = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("Sfx"))
local Keeper = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local INK = "1E1626"
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }

-- patch: the fur around the eyes. trim: pocket and hat trim.
local COATS = {
    { fur = "D9703A", dark = "6B3426", pale = "FFF1DC", patch = "FFF1DC", apron = "2FA84A", trim = "1F7A36", scarf = "FFD34D" }, -- red panda
    { fur = "98A2B5", dark = "4A5266", pale = "F4F6FA", patch = "4A5266", apron = "E0A32E", trim = "A86E1A", scarf = "E8596A" }, -- raccoon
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
    -- Studded blocks like the pets. plain: no studs, for small and thin pieces.
    local function box(group, name, w, h, d, offset, color, plain)
        local p = Instance.new("Part")
        p.Name, p.Size, p.Color = name, V(w, h, d), Color3.fromHex(color)
        p.Material = plain and Enum.Material.SmoothPlastic or Enum.Material.Plastic
        for _, face in FACES do p[face] = plain and Enum.SurfaceType.Smooth or Enum.SurfaceType.Studs end
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
        p.CastShadow = w > 1.4
        p.Parent = m
        return track(group, p, offset)
    end

    ------------------------------------------------ body
    box("body", "Torso", 2.4, 2.7, 1.7, cf(0, 1.35, 0), C.fur)
    box("body", "Chest", 1.5, .9, .2, cf(0, 2.1, -.86), C.pale, true)
    box("body", "Apron", 2, 1.7, .24, cf(0, .9, -.92), C.apron, true)
    box("body", "Pocket", .95, .6, .14, cf(.35, .75, -1.06), C.trim, true)
    for _, s in { -1, 1 } do box("body", "Strap", .3, 1.1, .24, cf(s * .78, 2.15, -.9), C.apron, true) end
    box("body", "Scarf", 2.6, .5, 1.95, cf(0, 2.52, 0), C.scarf, true)
    box("body", "ScarfEnd", .55, 1, .2, cf(-.72, 1.95, -1.04) * rot(0, 0, .14), C.scarf, true)
    for _, s in { -1, 1 } do
        local arm = s < 0 and "left" or "right"
        box(arm, "Sleeve", .8, .8, .84, cf(s * .28, -.25, 0), C.fur)
        box(arm, "Arm", .72, .8, .76, cf(s * .28, -.95, 0), C.dark)
        box(arm, "Paw", .84, .42, .9, cf(s * .28, -1.5, 0), C.dark, true)
    end
    for i = 1, 6 do
        local wide = ({ .8, 1, 1.15, 1.15, 1.05, .7 })[i]
        box("tail" .. i, "Tail", wide, .7, wide, cf(), i % 2 == 0 and (side == 1 and i < 6 and C.pale or C.dark) or C.fur)
    end

    ------------------------------------------------ head
    local skull = box("head", "Head", 3, 2.3, 2.3, cf(0, 1.2, 0), C.fur)
    for _, s in { -1, 1 } do
        box("head", "Cheek", .7, .72, .3, cf(s * 1.1, .58, -1.14), C.pale, true)
        local ear = "ear" .. (s < 0 and "L" or "R")
        box(ear, "Ear", .95, .85, .55, cf(0, .3, 0), side == 1 and C.fur or C.dark)
        box(ear, "InnerEar", .52, .5, .12, cf(0, .26, -.26), side == 1 and C.pale or "FFB4C2", true)
    end
    box("head", "Muzzle", 1.25, .74, .5, cf(0, .5, -1.32), C.pale, true)
    box("head", "Nose", .44, .28, .2, cf(0, .78, -1.58), INK, true)
    if side == 1 then
        for _, s in { -1, 1 } do
            box("head", "Brow", .56, .3, .2, cf(s * .8, 2.1, -1.1) * rot(0, 0, s * -.16), C.pale, true)
            box("head", "Stripe", .16, .8, .7, cf(s * 1.5, .8, -.72), C.dark, true)
        end
    else
        box("head", "Mask", 2.9, .74, .2, cf(0, 1.34, -1.12), C.patch, true)
        box("head", "Brow", 2.3, .26, .2, cf(0, 1.86, -1.12), C.pale, true)
    end

    -- Two sets of eyes and two mouths. face() shows one of each.
    local open, shut, smile, talk = {}, {}, {}, {}
    for _, s in { -1, 1 } do
        local eye = cf(s * .7, 1.36, -1.2)
        if side == 2 then table.insert(open, box("head", "EyeWhite", .56, .6, .14, eye, "FFFFFF", true)) end
        table.insert(open, box("head", "Eye", side == 1 and .5 or .38, side == 1 and .68 or .52, .16, eye * cf(0, 0, -.04), INK, true))
        table.insert(open, box("head", "Glint", .2, .2, .1, eye * cf(-.09, .16, -.1), "FFFFFF", true))
        table.insert(shut, box("head", "Lid", .56, .13, .14, eye * cf(0, -.06, -.02), side == 1 and INK or "FFFFFF", true))
        table.insert(smile, box("head", "SmileEnd", .12, .22, .1, cf(s * .32, .38, -1.55), INK, true))
    end
    table.insert(smile, box("head", "Smile", .56, .12, .1, cf(0, .27, -1.55), INK, true))
    table.insert(talk, box("head", "Mouth", .56, .36, .1, cf(0, .32, -1.55), "7A2230", true))
    table.insert(talk, box("head", "Tongue", .34, .14, .1, cf(0, .22, -1.58), "FF8FA3", true))

    if side == 1 then -- shop cap, pushed to one side
        local cap = cf(.22, 2.62, .05) * rot(0, .2, -.07)
        box("head", "Cap", 1.35, .7, 1.5, cap, C.apron)
        box("head", "CapPeak", 1.3, .16, .8, cap * cf(0, -.26, -1.05), C.trim, true)
    else -- beret, and a pencil behind the ear
        local beret = cf(-.3, 2.56, 0) * rot(0, 0, .1)
        box("head", "Beret", 1.5, .45, 1.7, beret, C.apron)
        box("head", "Stalk", .2, .3, .2, beret * cf(0, .35, 0), C.trim, true)
        box("head", "Pencil", .16, .16, 1.5, cf(1.56, 1.75, -.35) * rot(.12, 0, 0), "FFD34D", true)
        box("head", "PencilTip", .16, .16, .16, cf(1.56, 1.85, -1.17) * rot(.12, 0, 0), INK, true)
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
