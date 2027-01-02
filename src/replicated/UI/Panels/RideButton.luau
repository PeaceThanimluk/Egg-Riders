-- Custom Stud-styled RIDE! / UNMOUNT! button (center bottom) matching PC (R) & Mobile (Touch) layouts.
local D = require(script.Parent.Parent:WaitForChild("Stud"):WaitForChild("Draw"))
local TweenService = game:GetService("TweenService")
local U, A = UDim2.fromOffset, Vector2.new

local RideButton = {}

local BLUE_GRAD = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromHex("7CE7FF")),
    ColorSequenceKeypoint.new(0.16, Color3.fromHex("2FB8FF")),
    ColorSequenceKeypoint.new(0.82, Color3.fromHex("118BFF")),
    ColorSequenceKeypoint.new(1, Color3.fromHex("0A6AD4")),
})
local BLUE_LIP = Color3.fromHex("084F9E")
local BLUE_BADGE = Color3.fromHex("0C4B7E")

local RED_GRAD = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromHex("FF8599")),
    ColorSequenceKeypoint.new(0.16, Color3.fromHex("FF3856")),
    ColorSequenceKeypoint.new(0.82, Color3.fromHex("EB1436")),
    ColorSequenceKeypoint.new(1, Color3.fromHex("B80A26")),
})
local RED_LIP = Color3.fromHex("8A081E")
local RED_BADGE = Color3.fromHex("6E0A1B")

local function addStudRow(parent: Instance, yOffset: number)
    for i = 0, 11 do
        local s = Instance.new("Frame")
        s.Name = "Stud"
        s.Size = U(12, 12)
        s.Position = U(14 + i * 21, yOffset)
        s.BackgroundColor3 = Color3.new(1, 1, 1)
        s.BackgroundTransparency = 0.84
        s.BorderSizePixel = 0
        s.ZIndex = 2
        s.Parent = parent
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 3)
        c.Parent = s
        local st = Instance.new("UIStroke")
        st.Color = Color3.new(0, 0, 0)
        st.Transparency = 0.82
        st.Thickness = 1
        st.Parent = s
    end
end

local function buildTouchIcon(parent: Instance)
    local holder = Instance.new("Frame")
    holder.Name = "TouchIcon"
    holder.AnchorPoint = A(0.5, 0.5)
    holder.Position = UDim2.fromScale(0.5, 0.5)
    holder.Size = U(30, 30)
    holder.BackgroundTransparency = 1
    holder.ZIndex = 6
    holder.Visible = false
    holder.Parent = parent

    -- Outer tap ripple ring
    local ring1 = Instance.new("Frame")
    ring1.AnchorPoint = A(0.5, 0.5)
    ring1.Position = UDim2.fromScale(0.42, 0.36)
    ring1.Size = U(18, 18)
    ring1.BackgroundTransparency = 1
    ring1.ZIndex = 6
    ring1.Parent = holder
    Instance.new("UICorner", ring1).CornerRadius = UDim.new(1, 0)
    local s1 = Instance.new("UIStroke", ring1)
    s1.Color = Color3.new(1, 1, 1)
    s1.Thickness = 2

    -- Inner tap dot
    local dot = Instance.new("Frame")
    dot.AnchorPoint = A(0.5, 0.5)
    dot.Position = UDim2.fromScale(0.42, 0.36)
    dot.Size = U(8, 8)
    dot.BackgroundColor3 = Color3.new(1, 1, 1)
    dot.BorderSizePixel = 0
    dot.ZIndex = 6
    dot.Parent = holder
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    -- Pointer finger stem
    local finger = Instance.new("Frame")
    finger.AnchorPoint = A(0.5, 0.5)
    finger.Position = UDim2.fromScale(0.58, 0.66)
    finger.Size = U(10, 14)
    finger.Rotation = -28
    finger.BackgroundColor3 = Color3.new(1, 1, 1)
    finger.BorderSizePixel = 0
    finger.ZIndex = 7
    finger.Parent = holder
    Instance.new("UICorner", finger).CornerRadius = UDim.new(0, 4)

    return holder
end

function RideButton.new(parent: Instance, onActivated: () -> ())
    local container = Instance.new("Frame")
    container.Name = "RideGroup"
    container.AnchorPoint = A(0.5, 1)
    container.Position = UDim2.new(0.5, 0, 1, -14)
    container.Size = U(286, 70)
    container.BackgroundTransparency = 1
    container.ZIndex = 15
    container.Parent = parent

    local groupScale = Instance.new("UIScale", container)

    -- Drop shadow
    local shadow = Instance.new("Frame")
    shadow.Name = "Shadow"
    shadow.Size = U(274, 62)
    shadow.Position = U(6, 7)
    shadow.BackgroundColor3 = Color3.new(0, 0, 0)
    shadow.BackgroundTransparency = 0.72
    shadow.BorderSizePixel = 0
    shadow.ZIndex = 1
    shadow.Parent = container
    Instance.new("UICorner", shadow).CornerRadius = UDim.new(0, 15)

    -- Main clickable pill button
    local btn = Instance.new("TextButton")
    btn.Name = "RideButton"
    btn.Size = U(274, 62)
    btn.Position = U(6, 3)
    btn.BackgroundColor3 = Color3.new(1, 1, 1)
    btn.BorderSizePixel = 0
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ClipsDescendants = false
    btn.ZIndex = 2
    btn.Parent = container
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 15)

    local btnScale = Instance.new("UIScale", btn)
    local outerStroke = Instance.new("UIStroke", btn)
    outerStroke.Color = Color3.fromRGB(16, 18, 26)
    outerStroke.Thickness = 4
    outerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

    -- Inner clipped face for gradient, stud rows, gloss & bottom bevel lip
    local face = Instance.new("Frame")
    face.Name = "Face"
    face.Size = UDim2.fromScale(1, 1)
    face.BackgroundColor3 = Color3.new(1, 1, 1)
    face.BorderSizePixel = 0
    face.ClipsDescendants = true
    face.ZIndex = 2
    face.Parent = btn
    Instance.new("UICorner", face).CornerRadius = UDim.new(0, 14)

    local grad = Instance.new("UIGradient", face)
    grad.Rotation = 90
    grad.Color = BLUE_GRAD

    -- Top bright highlight bar
    local shine = Instance.new("Frame")
    shine.Name = "Shine"
    shine.Size = UDim2.new(1, -12, 0, 7)
    shine.Position = U(6, 4)
    shine.BackgroundColor3 = Color3.new(1, 1, 1)
    shine.BackgroundTransparency = 0.62
    shine.BorderSizePixel = 0
    shine.ZIndex = 3
    shine.Parent = face
    Instance.new("UICorner", shine).CornerRadius = UDim.new(0, 4)

    -- Bottom dark bevel lip
    local lip = Instance.new("Frame")
    lip.Name = "Lip"
    lip.AnchorPoint = A(0, 1)
    lip.Position = UDim2.fromScale(0, 1)
    lip.Size = UDim2.new(1, 0, 0, 10)
    lip.BackgroundColor3 = BLUE_LIP
    lip.BorderSizePixel = 0
    lip.ZIndex = 3
    lip.Parent = face

    addStudRow(face, 7)
    addStudRow(face, 41)

    -- Left 3D Pet Portrait overlapping the left edge (shown on RIDE!, hidden on UNMOUNT!)
    local petHolder = Instance.new("Frame")
    petHolder.Name = "PetPortrait"
    petHolder.Size = U(82, 82)
    petHolder.Position = U(-14, -12)
    petHolder.BackgroundTransparency = 1
    petHolder.ZIndex = 7
    petHolder.Parent = btn

    -- Center bold label (RIDE! / UNMOUNT!)
    local label = Instance.new("TextLabel")
    label.Name = "Caption"
    label.BackgroundTransparency = 1
    label.Position = U(68, 6)
    label.Size = U(146, 48)
    label.Font = Enum.Font.FredokaOne
    label.Text = "RIDE!"
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextScaled = true
    label.ZIndex = 6
    label.Parent = btn
    local labelStroke = Instance.new("UIStroke", label)
    labelStroke.Color = Color3.fromRGB(16, 18, 26)
    labelStroke.Thickness = 3.5

    -- Right Keycap / Touch Badge
    local badge = Instance.new("Frame")
    badge.Name = "KeyBadge"
    badge.AnchorPoint = A(1, 0.5)
    badge.Position = UDim2.new(1, -12, 0.5, -1)
    badge.Size = U(42, 42)
    badge.BackgroundColor3 = BLUE_BADGE
    badge.BorderSizePixel = 0
    badge.ZIndex = 6
    badge.Parent = btn
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 10)

    local keyText = Instance.new("TextLabel")
    keyText.Name = "KeyText"
    keyText.Size = UDim2.fromScale(1, 1)
    keyText.BackgroundTransparency = 1
    keyText.Font = Enum.Font.FredokaOne
    keyText.Text = "R"
    keyText.TextColor3 = Color3.new(1, 1, 1)
    keyText.TextScaled = true
    keyText.ZIndex = 7
    keyText.Parent = badge
    local pad = Instance.new("UIPadding", keyText)
    pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)

    local touchIcon = buildTouchIcon(badge)

    -- Hover / press motion
    local function tweenScale(target: number, dur: number)
        if D.Motion then
            TweenService:Create(btnScale, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = target }):Play()
        else
            btnScale.Scale = target
        end
    end
    btn.MouseEnter:Connect(function() tweenScale(1.04, 0.09) end)
    btn.MouseLeave:Connect(function() tweenScale(1, 0.08) end)
    btn.MouseButton1Down:Connect(function() tweenScale(0.95, 0.06) end)
    btn.MouseButton1Up:Connect(function() tweenScale(1, 0.08) end)
    btn.Activated:Connect(function()
        btnScale.Scale = 1
        onActivated()
    end)

    local lastPetKey = ""

    local api = {
        group = container,
        button = btn,
        scale = groupScale,
    }

    -- state: "ride" | "unmount" | "stow" | "pets"
    function api.update(mode: string, pet: any?, isTouch: boolean)
        local isUnmount = (mode == "unmount")
        if isUnmount then
            grad.Color = RED_GRAD
            lip.BackgroundColor3 = RED_LIP
            badge.BackgroundColor3 = RED_BADGE
            label.Text = "UNMOUNT!"
            label.Position = U(16, 6)
            label.Size = U(198, 48)
            petHolder.Visible = false
        else
            grad.Color = BLUE_GRAD
            lip.BackgroundColor3 = BLUE_LIP
            badge.BackgroundColor3 = BLUE_BADGE
            label.Text = mode == "pets" and "MY PETS" or "RIDE!"
            local hasPet = pet ~= nil and pet.Species ~= nil
            petHolder.Visible = hasPet
            if hasPet then
                label.Position = U(66, 6)
                label.Size = U(148, 48)
                local key = pet.Species .. ":" .. tostring(pet.Mutation or "")
                if key ~= lastPetKey then
                    lastPetKey = key
                    petHolder:ClearAllChildren()
                    D.icon(petHolder, "Pet:" .. pet.Species, 0, 0, 82, false, pet.Mutation)
                end
            else
                label.Position = U(16, 6)
                label.Size = U(198, 48)
            end
        end

        keyText.Visible = not isTouch
        touchIcon.Visible = isTouch
    end

    return api
end

return RideButton
