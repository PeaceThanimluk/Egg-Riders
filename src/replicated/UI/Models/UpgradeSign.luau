-- Studded navy signpost: title, "Level 1 > Level 2" and a green price button.
-- Model only. The button is a real TextButton named "Buy" but nothing listens to it yet.
local Sign = {}
local V, cf = Vector3.new, CFrame.new
local U = UDim2.fromScale
local INK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local NAVY, NAVY_POST = Color3.fromHex("16264A"), Color3.fromHex("13213F")
local BOARD = V(6.6, 3.9, .9)

-- 950 -> $950, 1000 -> $1K, 4500 -> $4.5K, 1000000 -> $1M
function Sign.price(coins)
    for _, unit in { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
        if coins >= unit[1] then
            return "$" .. string.format("%.1f", math.floor(coins / unit[1] * 10) / 10):gsub("%.0$", "") .. unit[2]
        end
    end
    return "$" .. coins
end

local function block(model, name, size, at, color)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame, p.Color = name, size, at, color
    p.Material = Enum.Material.Plastic
    for _, face in { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" } do
        p[face] = Enum.SurfaceType.Studs
    end
    p.Anchored, p.CanTouch = true, false
    p.Parent = model
    return p
end

local function text(parent, name, value, position, size, color, outline)
    local t = Instance.new("TextLabel")
    t.Name, t.Text = name, value
    t.AnchorPoint, t.Position, t.Size = Vector2.new(.5, .5), position, size
    t.BackgroundTransparency, t.TextScaled, t.TextColor3 = 1, true, color
    t.Font = Enum.Font.FredokaOne
    local s = Instance.new("UIStroke")
    s.Color, s.Thickness = INK, outline
    s.Parent = t
    t.Parent = parent
    return t
end

-- Four arrows pointing outwards, drawn twice: a black outline with the white shape on top.
local function expandIcon(parent, position, size)
    local icon = Instance.new("Frame")
    icon.Name, icon.BackgroundTransparency = "Icon", 1
    icon.AnchorPoint, icon.Position, icon.Size = Vector2.new(.5, .5), position, size
    Instance.new("UIAspectRatioConstraint").Parent = icon
    local function bar(x, y, w, h, turn, grow, color, z)
        local f = Instance.new("Frame")
        f.AnchorPoint, f.Position, f.Size = Vector2.new(.5, .5), U(x, y), U(w + grow, h + grow)
        f.Rotation, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = turn, color, 0, z
        f.Parent = icon
    end
    for layer, look in { { .1, INK }, { 0, WHITE } } do
        for _, sx in { -1, 1 } do
            for _, sy in { -1, 1 } do
                local function add(dx, dy, w, h, turn) bar(.5 + sx * dx, .5 + sy * dy, w, h, turn, look[1], look[2], layer + 1) end
                add(.3, .42, .26, .1, 0)
                add(.42, .3, .1, .26, 0)
                add(.27, .27, .36, .12, sx * sy * 45)
            end
        end
    end
    icon.Parent = parent
end

-- info: Name, Title, Level, NextLevel, Price (coins). The front of the sign is -Z, feet at Y = 0.
function Sign.build(info)
    local model = Instance.new("Model")
    model.Name = info.Name
    local board = block(model, "Board", BOARD, cf(0, 2.1 + BOARD.Y / 2, 0), NAVY)
    block(model, "Post", V(1.6, 2.1, 1), cf(0, 1.05, 0), NAVY_POST)
    -- No PrimaryPart: it would move the pivot to the middle of the board and sink the sign.
    model.WorldPivot = CFrame.identity

    local gui = Instance.new("SurfaceGui")
    gui.Name, gui.Face, gui.LightInfluence = "Display", Enum.NormalId.Front, 0
    gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 80
    gui.MaxDistance, gui.ZIndexBehavior = 120, Enum.ZIndexBehavior.Sibling
    text(gui, "Title", info.Title, U(.5, .18), U(.86, .25), WHITE, 7)
    text(gui, "Level", string.format("Level %d > Level %d", info.Level, info.NextLevel), U(.5, .435), U(.8, .17), Color3.fromHex("5CF65A"), 6)

    local buy = Instance.new("TextButton")
    buy.Name, buy.Text, buy.AutoButtonColor = "Buy", "", false
    buy.AnchorPoint, buy.Position, buy.Size = Vector2.new(.5, .5), U(.5, .745), U(.78, .33)
    buy.BackgroundColor3, buy.BorderSizePixel = WHITE, 0
    local shade = Instance.new("UIGradient")
    shade.Color, shade.Rotation = ColorSequence.new(Color3.fromHex("8CF58C"), Color3.fromHex("1FD91F")), 90
    shade.Parent = buy
    local edge = Instance.new("UIStroke")
    edge.Color, edge.Thickness, edge.ApplyStrokeMode = INK, 9, Enum.ApplyStrokeMode.Border
    edge.LineJoinMode = Enum.LineJoinMode.Miter
    edge.Parent = buy
    expandIcon(buy, U(.14, .5), U(.2, .68))
    text(buy, "Price", Sign.price(info.Price), U(.57, .5), U(.62, .72), WHITE, 7)
    buy.Parent = gui
    gui.Parent = board
    return model
end

return table.freeze(Sign)
