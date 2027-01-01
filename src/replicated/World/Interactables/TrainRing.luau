-- The training circle centered on the player's TrainingDummy (inside TrainingDummyGroup).
-- Dashed glowing white Neon ring (no text). Touching the circle starts training immediately;
-- after training stops, the player must step out once before touching it again.
local Ring = {}
Ring.Radius = 5.5

local DASH_COUNT = 12
local DASH_SIZE = Vector3.new(1.65, 0.1, 0.54)
local RETRY = 0.25
local SPIN_SPEED = 0.35
local WHITE = Color3.new(1, 1, 1)

local model, dashes, lightPart
local armed, nextTry = true, 0

function Ring.setup(container)
    model = Instance.new("Model")
    model.Name = "TrainingCircle"
    dashes = {}

    for i = 1, DASH_COUNT do
        local p = Instance.new("Part")
        p.Name = "Dash_" .. i
        p.Size = DASH_SIZE
        p.Color = WHITE
        p.Material = Enum.Material.Neon
        p.Anchored = true
        p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
        p.Parent = model
        dashes[i] = p
    end

    lightPart = Instance.new("Part")
    lightPart.Name = "GlowCenter"
    lightPart.Size = Vector3.new(0.2, 0.2, 0.2)
    lightPart.Transparency = 1
    lightPart.Anchored = true
    lightPart.CanCollide, lightPart.CanQuery, lightPart.CanTouch, lightPart.CastShadow = false, false, false, false
    local light = Instance.new("PointLight")
    light.Color, light.Range, light.Brightness = WHITE, 10, 0.65
    light.Parent = lightPart
    lightPart.Parent = model

    model.Parent = container
end

-- start() asks to begin and returns false when it makes no sense to keep asking.
function Ring.step(rootPosition, dummyPosition, _outward, training, _dt, start)
    if not model or not dashes then return end
    local center = Vector3.new(dummyPosition.X, 0.08, dummyPosition.Z)
    local t = os.clock()
    local spin = t * SPIN_SPEED
    local radius = Ring.Radius

    if lightPart then
        lightPart.CFrame = CFrame.new(dummyPosition.X, dummyPosition.Y, dummyPosition.Z)
    end

    for i = 1, DASH_COUNT do
        local angle = ((i - 1) / DASH_COUNT) * math.pi * 2 + spin
        local x = center.X + math.cos(angle) * radius
        local z = center.Z + math.sin(angle) * radius
        -- Orient each rectangular dash tangent to the circle on the ground.
        local tangentYaw = -angle + math.pi * 0.5
        dashes[i].CFrame = CFrame.new(x, center.Y, z) * CFrame.Angles(0, tangentYaw, 0)
    end

    local offset = rootPosition and rootPosition - center
    local inside = offset ~= nil and Vector3.new(offset.X, 0, offset.Z).Magnitude <= Ring.Radius and math.abs(offset.Y) < 7

    if training then
        armed = false
    elseif not inside then
        armed = true
    elseif armed and t >= nextTry then
        -- Instant trigger on touch (zero dwell delay).
        nextTry = t + RETRY
        if start() == false then
            armed = false
        end
    end
end

return Ring
