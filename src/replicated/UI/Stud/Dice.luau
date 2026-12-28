-- Lucky dice and clovers, drawn with plain frames (no uploads).
-- Everything sits on a 16-unit pixel grid in Scale, so a die is squashed, stretched or flipped edge-on
-- simply by resizing its frame.
local Dice = {}
local INK = Color3.fromHex("14121F")
local function hex(c) return Color3.fromHex(c) end
local function blend(...)
    local stops = { ... }
    local keys = {}
    for i, c in stops do keys[i] = ColorSequenceKeypoint.new((i - 1) / (#stops - 1), hex(c)) end
    return ColorSequence.new(keys)
end

local LOOK = {
    White = { body = blend("FFFFFF", "E6EBF7", "B9C3D9"), turn = 90, side = "8A95B2", light = "FFFFFF", pip = "353B54" },
    Gold = { body = blend("FFEB6B", "FFC731", "F19A1A"), turn = 90, side = "B4600E", light = "FFFAD2", pip = "5A3208" },
    Rainbow = { body = blend("FF5FA8", "FFB13B", "F6F04A", "54E86B", "39C6FF", "9A5BFF"), turn = 45, side = "5B2BB0", light = "FFFFFF", pip = "2A1D47" },
}
-- Result colours, x1 to x6. x6 is painted as a moving rainbow by the show.
Dice.Values = { hex("C9D2E6"), hex("8EE66B"), hex("6FAEFF"), hex("FFC64A"), hex("C584FF"), hex("5FF0FF") }

local SPOT = { a = { 4.5, 4 }, b = { 11.5, 4 }, c = { 4.5, 7.2 }, d = { 8, 7.2 }, e = { 11.5, 7.2 }, f = { 4.5, 10.4 }, g = { 11.5, 10.4 } }
local FACE = { "d", "ag", "adg", "abfg", "abdfg", "abcefg" }

local function px(parent, x, y, w, h, color, z, transparency)
    local f = Instance.new("Frame")
    f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = color, transparency or 0, 0
    f.Position, f.Size = UDim2.fromScale(x / 16, y / 16), UDim2.fromScale(w / 16, h / 16)
    f.ZIndex = z
    f.Parent = parent
    return f
end
local function holder(parent, size)
    local f = Instance.new("Frame")
    f.Name = "Die"
    f.BackgroundTransparency, f.BorderSizePixel = 1, 0
    f.Size = UDim2.fromOffset(size, size)
    f.Parent = parent
    return f
end
local function shell(f, look)
    px(f, 1, 0, 14, 16, INK, 1)
    px(f, 0, 1, 16, 14, INK, 1)
    local body = px(f, 1, 1, 14, 14, Color3.new(1, 1, 1), 2)
    local g = Instance.new("UIGradient")
    g.Color, g.Rotation = look.body, look.turn
    g.Parent = body
    px(f, 1, 13, 14, 2, hex(look.side), 3)
end

-- Small still die showing its six, for the shop cards.
function Dice.mini(parent, kind, size)
    local look = LOOK[kind]
    local f = holder(parent, size)
    shell(f, look)
    for spot in FACE[6]:gmatch(".") do
        px(f, SPOT[spot][1] - 1.2, SPOT[spot][2] - 1.2, 2.4, 2.4, hex(look.pip), 4)
    end
    return f
end

-- Full die for the show: die.frame, die.face(1..6), die.flash(0..1), die.shine(0..1).
function Dice.new(parent, kind, size)
    local look = LOOK[kind]
    local f = holder(parent, size)
    f.AnchorPoint = Vector2.new(.5, .5)
    shell(f, look)
    px(f, 1, 2, 1, 11, hex(look.light), 3, .1)
    px(f, 2, 1, 12, 1, hex(look.light), 3, .3)
    for _, x in { 1, 14 } do for _, y in { 1, 14 } do px(f, x, y, 1, 1, INK, 4) end end
    local pips = {}
    for spot, at in SPOT do
        pips[spot] = { px(f, at[1] - 1.3, at[2] - .8, 2.6, 1.6, hex(look.pip), 5), px(f, at[1] - .8, at[2] - 1.3, 1.6, 2.6, hex(look.pip), 5) }
    end
    local glint = px(f, 0, 0, 2.6, 2.6, Color3.new(1, 1, 1), 6, 1)
    glint.Rotation = 45
    local white = px(f, 1, 1, 14, 14, Color3.new(1, 1, 1), 7, 1)
    local die = { frame = f }
    function die.face(n)
        for spot, pair in pips do
            local on = FACE[n]:find(spot, 1, true) ~= nil
            pair[1].Visible, pair[2].Visible = on, on
        end
    end
    function die.flash(k) white.BackgroundTransparency = 1 - k end
    function die.shine(k)
        glint.BackgroundTransparency = 1 - math.sin(k * math.pi)
        glint.Position = UDim2.fromScale((2 + k * 9) / 16, (2 + k * 8) / 16)
    end
    die.face(1)
    return die
end

-- Four-leaf clover. paint(colour) recolours the leaves.
function Dice.clover(parent, size)
    local f = holder(parent, size)
    f.Name = "Clover"
    local leaves = {}
    local function leaf(x, y, w, h, color, z)
        local l = px(f, x, y, w, h, color, z)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(.3, 0)
        c.Parent = l
        return l
    end
    px(f, 7, 9, 3.4, 7, INK, 1).Rotation = -14
    for _, x in { 0, 7.4 } do for _, y in { 0, 6.4 } do
        leaf(x, y, 8.6, 8.2, INK, 1)
        table.insert(leaves, leaf(x + 1.3, y + 1.3, 6, 5.6, Color3.new(1, 1, 1), 2))
        px(f, x + 2.6, y + 2.4, 1.8, 1.4, Color3.new(1, 1, 1), 4, .35)
    end end
    table.insert(leaves, px(f, 6, 5.4, 4, 4, Color3.new(1, 1, 1), 3))
    table.insert(leaves, px(f, 8, 10, 1.4, 5, Color3.new(1, 1, 1), 2))
    leaves[#leaves].Rotation = -14
    local function paint(color) for _, l in leaves do l.BackgroundColor3 = color end end
    paint(hex("6BEB57"))
    return f, paint
end

return Dice
