-- Where to put things down: an arrow, a trail and the E prompt at the nest while carrying an egg,
-- and a circle under the mouse while holding a pet.
local Guide = {}
local V, cf = Vector3.new, CFrame.new
local GREEN, RED = Color3.fromHex("5DFF7A"), Color3.fromHex("FF5D5D")
local anchor, prompt, arrow, trail, spotPart, spotRing, spotFill
local arrowParts = {}

local function part(parent, name, size, color, transparency)
    local p = Instance.new("Part")
    p.Name, p.Size, p.Transparency = name, size, transparency or 0
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    if color then p.Color, p.Material = color, Enum.Material.Neon end
    p.Parent = parent
    return p
end

function Guide.setup(container, onPlaceEgg)
    anchor = part(container, "EggSpot", V(.4, .4, .4), nil, 1)
    prompt = Instance.new("ProximityPrompt")
    prompt.ActionText, prompt.ObjectText = "Place egg", "Your nest"
    prompt.KeyboardKeyCode, prompt.HoldDuration = Enum.KeyCode.E, 0
    prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.Enabled = 16, false, false
    prompt.Parent = anchor
    prompt.Triggered:Connect(onPlaceEgg)
    arrow = Instance.new("Model")
    arrow.Name = "EggArrow"
    for i, w in { 1.1, 2.2, 3.3 } do
        arrowParts[i] = { p = part(arrow, "Head", V(w, .8, w), GREEN), y = (i - 1) * .8 }
    end
    arrowParts[4] = { p = part(arrow, "Shaft", V(1.2, 2.6, 1.2), GREEN), y = 4.1 }
    arrow.Parent = container
    trail = Instance.new("Beam")
    local a = Instance.new("Attachment", anchor)
    trail.Attachment0, trail.FaceCamera, trail.Segments = a, true, 12
    trail.Width0, trail.Width1, trail.LightEmission, trail.LightInfluence = 1.1, .35, .6, 0
    trail.Color, trail.Transparency = ColorSequence.new(GREEN), NumberSequence.new(.25, .7)
    trail.Enabled = false
    trail.Parent = anchor

    spotPart = part(container, "PetSpot", V(6, .1, 6), nil, 1)
    local gui = Instance.new("SurfaceGui")
    gui.Face, gui.LightInfluence = Enum.NormalId.Top, 0
    gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
    gui.Parent = spotPart
    spotFill = Instance.new("Frame")
    spotFill.AnchorPoint, spotFill.Position = Vector2.new(.5, .5), UDim2.fromScale(.5, .5)
    spotFill.BackgroundTransparency, spotFill.BorderSizePixel = .6, 0
    Instance.new("UICorner", spotFill).CornerRadius = UDim.new(1, 0)
    spotRing = Instance.new("UIStroke", spotFill)
    spotRing.Thickness = 14
    spotFill.Parent = gui
end

function Guide.egg(carrying, spot, root)
    if not anchor then return end
    prompt.Enabled = carrying
    trail.Enabled = carrying and root ~= nil
    local t = os.clock()
    if not carrying then
        for _, a in arrowParts do a.p.Transparency = 1 end
        return
    end
    anchor.CFrame = cf(spot + V(0, 1.6, 0))
    local hand = root and (root:FindFirstChild("RootRigAttachment") or root:FindFirstChildOfClass("Attachment"))
    trail.Attachment1 = hand
    local base = cf(spot + V(0, 4.6 + math.sin(t * 5) * .9, 0)) * CFrame.Angles(0, t * 1.6, 0)
    for _, a in arrowParts do
        a.p.Transparency = 0
        a.p.CFrame = base * cf(0, a.y, 0)
    end
end

-- point: ground position under the mouse, or nil to hide the circle.
function Guide.pet(point, valid)
    if not spotPart then return end
    spotFill.Visible = point ~= nil
    if not point then return end
    spotPart.CFrame = cf(point.X, .2, point.Z)
    local k = .78 + math.sin(os.clock() * 6) * .05
    spotFill.Size = UDim2.fromScale(k, k)
    spotFill.BackgroundColor3 = valid and GREEN or RED
    spotRing.Color = valid and GREEN or RED
end
return Guide
