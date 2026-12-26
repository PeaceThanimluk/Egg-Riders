-- The training circle on the ground beside the player's own dummy. Standing in it starts training,
-- no key needed. After training stops the player has to step out once before it can start again.
local Ring = {}
Ring.Radius = 3.4
local DWELL, RETRY = .3, .7
local GOLD, GREEN = Color3.fromHex("FFD23F"), Color3.fromHex("6DFF7C")
local part, circle, stroke, fill, label
local armed, dwell, nextTry = true, 0, 0

local function round(parent, size, color, transparency)
    local f = Instance.new("Frame")
    f.AnchorPoint, f.Position, f.Size = Vector2.new(.5, .5), UDim2.fromScale(.5, .5), UDim2.fromScale(size, size)
    f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = color, transparency, 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
    f.Parent = parent
    return f
end

function Ring.setup(container)
    part = Instance.new("Part")
    part.Name = "TrainingCircle"
    part.Size = Vector3.new(Ring.Radius * 2.3, .1, Ring.Radius * 2.3)
    part.Transparency, part.Anchored = 1, true
    part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
    local gui = Instance.new("SurfaceGui")
    gui.Face, gui.LightInfluence, gui.Brightness = Enum.NormalId.Top, 0, 1.3
    gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
    gui.Parent = part
    circle = round(gui, .87, Color3.fromRGB(26, 20, 38), .55)
    circle.Rotation = 90 -- readable for someone walking up to the dummy
    stroke = Instance.new("UIStroke")
    stroke.Thickness, stroke.Color = 18, GOLD
    stroke.Parent = circle
    fill = round(circle, 0, GREEN, .35)
    label = Instance.new("TextLabel")
    label.AnchorPoint, label.Position, label.Size = Vector2.new(.5, .5), UDim2.fromScale(.5, .5), UDim2.fromScale(.78, .34)
    label.BackgroundTransparency, label.TextScaled, label.ZIndex = 1, true, 3
    label.Font, label.Text, label.TextColor3 = Enum.Font.FredokaOne, "TRAIN", Color3.new(1, 1, 1)
    label.Parent = circle
    local outline = Instance.new("UIStroke")
    outline.Thickness, outline.Color = 6, Color3.fromRGB(26, 20, 38)
    outline.Parent = label
    local light = Instance.new("PointLight")
    light.Color, light.Range, light.Brightness = GOLD, 9, .8
    light.Parent = part
    part.Parent = container
end

-- start() asks to begin and returns false when it makes no sense to keep asking.
function Ring.step(rootPosition, dummyPosition, outward, training, dt, start)
    if not part then return end
    local center = Vector3.new(dummyPosition.X, .12, dummyPosition.Z) + outward * 6
    part.CFrame = CFrame.lookAt(center, center - outward)
    local t = os.clock()
    local offset = rootPosition and rootPosition - center
    local inside = offset ~= nil and Vector3.new(offset.X, 0, offset.Z).Magnitude <= Ring.Radius and math.abs(offset.Y) < 7
    if training then
        armed, dwell = false, 0
    elseif not inside then
        armed, dwell = true, 0
    elseif armed then
        dwell += dt
        if dwell >= DWELL and t >= nextTry then
            nextTry = t + RETRY
            if start() == false then armed = false end
        end
    end
    local k = training and 1 or math.clamp(dwell / DWELL, 0, 1)
    fill.Size = UDim2.fromScale(k, k)
    stroke.Color = (training or inside) and GREEN or GOLD
    label.Text = training and "AUTO" or "TRAIN"
    local pulse = .87 + math.sin(t * 3) * .025
    circle.Size = UDim2.fromScale(pulse, pulse)
end
return Ring
