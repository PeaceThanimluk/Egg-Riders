-- Forest Golem. Render from server timestamps, including for late snapshots.
local Players = game:GetService("Players")
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local FX = require(script.Parent:WaitForChild("AttackFX"))
local player = Players.LocalPlayer
local V, CF, rot = Vector3.new, CFrame.new, CFrame.Angles
local red, gold = Color3.fromHex("FF243B"), Color3.fromHex("FFC341")
local active, banner
local Skills = {}

local function block(parent, name, size, color, material)
    local part = Instance.new("Part")
    part.Name, part.Size, part.Color = name, size, color
    part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
    part.CastShadow = false
    part.Material = material or Enum.Material.Neon
    part.Parent = parent
    return part
end

local function label(parent)
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1,1)
    text.BackgroundTransparency = 1
    text.Font = Enum.Font.GothamBlack
    text.TextScaled, text.TextStrokeTransparency = true, 0.1
    text.TextColor3 = Color3.new(1,1,1)
    text.Parent = parent
    return text
end

local function alert(message, color, pulse)
    if not message then
        if banner then banner.Visible = false end
        return
    end
    if not banner or not banner.Parent then
        local gui = Instance.new("ScreenGui")
        gui.Name, gui.DisplayOrder, gui.ResetOnSpawn = "GolemWarning", 40, false
        gui.Parent = player:FindFirstChildOfClass("PlayerGui")
        banner = label(gui)
        banner.AnchorPoint = Vector2.new(.5,.5)
        banner.BackgroundTransparency = .12
        banner.BackgroundColor3 = Color3.fromHex("300E1B")
        banner.Size = UDim2.fromScale(.78,.072)
        local bounds = Instance.new("UISizeConstraint")
        bounds.MaxSize = Vector2.new(460,48)
        bounds.Parent = banner
        local padding = Instance.new("UIPadding")
        padding.PaddingLeft, padding.PaddingRight = UDim.new(0,12), UDim.new(0,12)
        padding.PaddingTop, padding.PaddingBottom = UDim.new(0,5), UDim.new(0,5)
        padding.Parent = banner
        Instance.new("UICorner",banner).CornerRadius = UDim.new(0,9)
        Instance.new("UIStroke",banner).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    end
    banner.Visible, banner.Text = true, message
    banner.Position = UDim2.new(.5, math.round(pulse*2), .23, 0)
    banner.UIStroke.Color, banner.UIStroke.Thickness = color, 3 + pulse
end

local function start(parent, rig, cast)
    local f = Instance.new("Folder")
    f.Name, f.Parent = "Golem_" .. cast.Kind, parent
    local center = cast.Center + V(0,.14,0)
    local r = cast.Radius
    local a = {folder=f, at=cast.StartAt, center=center, rocks={}, tick=-1}
    active = a
    local disc = block(f,"Danger",V(.07,r*2,r*2), red)
    disc.Shape = Enum.PartType.Cylinder
    disc.CFrame = CF(center) * rot(0,0,math.pi/2)
    a.disc = disc
    -- The fixed rim is the hit boundary. The inner fill grows towards it.
    local fill = block(f,"Countdown",disc.Size,Color3.fromHex("FF7343"))
    fill.Shape, fill.CFrame, fill.Transparency = disc.Shape, disc.CFrame + V(0,.055,0), .6
    a.fill = fill
    for i=1,32 do
        local edge = block(disc,"Rim",V(r*.193,.11,.32), i%4 == 0 and gold or red)
        edge.CFrame = CF(center)*rot(0,i*math.pi/16,0)*CF(0,.08,r-.16)
    end
    if cast.Kind == "Boulder" then
        local mark = Instance.new("BillboardGui")
        mark.Name, mark.Adornee, mark.AlwaysOnTop = "Incoming", rig.root, true
        mark.MaxDistance, mark.Size = 110, UDim2.fromOffset(76,86)
        mark.StudsOffsetWorldSpace = V(0,14,0)
        mark.Parent = f
        local text = label(mark)
        text.Text, text.TextColor3 = "!", gold
        text.TextStrokeColor3 = Color3.fromHex("A91022")
        a.mark = mark
        a.left, a.right = rig.model:FindFirstChild("FistMain_L"), rig.model:FindFirstChild("FistMain_R")
        a.stone = Instance.new("Model")
        a.stone.Name, a.stone.Parent = "Boulder", f
        local core = block(a.stone,"Granite",V(4.7,4.7,4.7),Color3.fromHex("635950"),Enum.Material.Slate)
        core.Shape = Enum.PartType.Ball
        a.stone.PrimaryPart = core
        for i=1,5 do
            local chunk = block(a.stone,"Facet",V(3.8,3.9,3.7),Color3.fromHex(i%2 == 0 and "746962" or "524A47"),Enum.Material.Slate)
            chunk.CFrame = rot(i*.7,i*1.2,i*.42)
        end
        local seam = block(a.stone,"Rune",V(.24,4.86,4.86),gold)
        seam.Shape = Enum.PartType.Cylinder
    end
end

local function impact(a, cast, distance)
    a.landed = true
    a.disc:Destroy()
    a.fill:Destroy()
    if a.stone then a.stone:Destroy() end
    if a.mark then a.mark:Destroy() end
    local slam = cast.Kind == "Slam"
    FX.impact(a.center, {color=gold, big=true, power=slam and 2 or 1.4})
    Sfx.at(a.center,"thud",slam and .48 or .68,.95)
    if distance < 36 then FX.shake((1-distance/36)*(slam and 1.6 or 1),.32) end
    -- Two staggered rings of non-colliding slabs, rising from inside out.
    for i=1,(slam and 24 or 10) do
        local inner = slam and i <= 8
        local angle = i * 2*math.pi / (inner and 8 or slam and 16 or 10)
        local base = CF(a.center)*rot(0,angle,0)*CF(0,-2.35,cast.Radius*(inner and .32 or .76))
        local size = slam and V(5.6,4,6.3) or V(3.1,4,3)
        local slab = block(a.folder,"Uplift",size,Color3.fromHex(i%2==0 and "66574C" or "544842"),Enum.Material.Slate)
        table.insert(a.rocks,{part=slab, base=base, delay=inner and 0 or .09, lift=2.3+(i%4)*.42})
    end
end

function Skills.step(parent, rig, cast, now, root, stunUntil)
    if active and (not cast or active.at ~= cast.StartAt) then
        active.folder:Destroy()
        active = nil
    end
    local stunned = (stunUntil or 0) - now
    if stunned > 0 then alert(string.format("STUNNED   %.1fs",stunned), gold, 0)
    end
    if not cast then
        if stunned <= 0 then alert(nil) end
        return
    end
    if not active then start(parent,rig,cast) end
    local a = active
    local distance = root and ((root.Position - a.center)*V(1,0,1)).Magnitude or math.huge
    local rock = cast.Kind == "Boulder"
    local remaining, release = cast.HitAt-now, cast.ReleaseAt-now
    local warn = root and (distance <= cast.Radius+12 or cast.TargetId == player.UserId)
    if stunned <= 0 and (not warn or remaining <= 0) then alert(nil) end
    if remaining > 0 and not a.landed then
        local pulse = math.sin((now-cast.StartAt)*15)
        local progress = math.clamp((now-cast.StartAt)/(cast.HitAt-cast.StartAt),.001,1)
        local width = 2*progress*cast.Radius
        a.disc.Transparency = .67 + .09*pulse
        a.fill.Size = V(.05,width,width)
        if a.mark then
            a.mark.Enabled = release > 0
            a.mark.StudsOffsetWorldSpace = V(0,14+.45*pulse,0)
        end
        if warn then
            local message = rock and (release > 0 and "!!  BOULDER  /  MOVE!" or "!!  DODGE OR BLOCK!") or "GROUND SLAM  /  RUN OR BLOCK!"
            alert(string.format("%s    %.1fs",message,remaining),rock and gold or red,pulse)
            local beat = math.floor(progress*4)
            if beat ~= a.tick then
                a.tick = beat
                Sfx.play(rock and "ping" or "tick",1+beat*.16,.48)
            end
        end
    else
        if not a.landed then impact(a,cast,distance) end
        for _,rockData in a.rocks do
            local u = math.clamp((-remaining-rockData.delay)/.68,0,1)
            local lift = math.min(1,u*5) * (1-math.max(0,(u-.46)/.54)^2)
            rockData.part.CFrame = rockData.base * CF(0,lift*rockData.lift,0) * rot(-.36*lift,0,.12*lift)
            rockData.part.Transparency = u >= 1 and 1 or 0
        end
    end
    -- Blend the existing two-handed skeleton into charge, release and recovery.
    local drop = math.clamp(1-(release + (rock and .12 or 0))/.22,0,1)
    local wind = math.clamp((now-cast.StartAt)/.55,0,1)*(1-drop)
    local strike = drop*math.clamp(1+release/.64,0,1)
    return cast.Aim, wind, strike
end

-- Sample both animated hands after posing. The projectile never homes in after release.
function Skills.afterPose(cast, now, rig)
    local a = active
    if not a or not a.stone or a.landed then return end
    local point = rig.root.Position + V(0,9,0)
    if a.left and a.right then point = (a.left.Position + a.right.Position)*.5 end
    local pos = point
    if now >= cast.ReleaseAt then
        if not a.launched then
            a.launched = a.held or (rig.root.Position + V(0,8,0))
            Sfx.at(pos,"lunge",.69,.85)
        end
        local u = math.clamp((now-cast.ReleaseAt)/(cast.HitAt-cast.ReleaseAt),0,1)
        pos = a.launched:Lerp(a.center+V(0,1,0),u) + V(0,4*12*u*(1-u),0)
    else
        a.held = point
    end
    local spin = math.max(0,now-cast.ReleaseAt)*7
    a.stone:PivotTo(CF(pos)*rot(-spin,.4+spin*.35,.7))
end

return Skills
