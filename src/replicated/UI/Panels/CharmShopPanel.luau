-- The Charm Shop window: a green market header over a sideways row of cards, one per neck charm.
-- Renders Shared.CharmCatalog and the server's snapshot. Every button only sends a request.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ui = script.Parent.Parent
local D = require(ui:WaitForChild("Stud"):WaitForChild("Draw"))
local Models = require(ui:WaitForChild("Models"):WaitForChild("CharmModels"))
local Sfx = require(ui:WaitForChild("Core"):WaitForChild("Sfx"))
local theme = require(ui:WaitForChild("Core"):WaitForChild("UITheme"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CharmCatalog"))
local Panel = {}
local U, A = UDim2.fromOffset, Vector2.new
local INK = Color3.fromHex("0D0F14")
local WHITE = Color3.new(1, 1, 1)
local CARD_W, CARD_H, GAP = 188, 270, 11
Panel.Width, Panel.Height = 664, 410

-- Button faces: top, bottom.
local FACE = {
    equip = { "FFFFFF", "C6CEDF" }, equipped = { "7BE6FF", "2F8FF2" },
    afford = { "9BF573", "25B53A" }, poor = { "FF8F98", "EE1F3E" }, wait = { "8D96AB", "5B6377" },
}

local function round(f, px) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, px) c.Parent = f end
local function edge(f, px, color, transparency)
    local s = Instance.new("UIStroke")
    s.Thickness, s.Color, s.Transparency = px, color, transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = f
    return s
end
local function fill(f, top, bottom)
    f.BackgroundColor3, f.BackgroundTransparency = WHITE, 0
    local g = f:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
    g.Rotation = 90
    g.Color = ColorSequence.new(Color3.fromHex(top), Color3.fromHex(bottom))
    g.Parent = f
end
-- Slanted shine across a clipped surface.
local function gloss(f, x, w, h)
    local bar = D.box(f, "Gloss", x, -20, w, h + 40, 2)
    bar.BackgroundColor3, bar.BackgroundTransparency, bar.Rotation = WHITE, .88, 22
end
local function price(n)
    return "$" .. (theme.FormatNumber(n):gsub("%.0(%a)$", "%1"))
end
-- Four-leaf clover drawn with plain frames for the Luck bonus badges and shop hint.
local function makeClover(parent, size)
    local f = Instance.new("Frame")
    f.Name = "Clover"
    f.BackgroundTransparency, f.BorderSizePixel, f.ZIndex = 1, 0, 6
    f.Size = U(size, size)
    f.Parent = parent
    local function px(x, y, w, h, color, z, transparency)
        local p = Instance.new("Frame")
        p.BackgroundColor3, p.BackgroundTransparency, p.BorderSizePixel = color, transparency or 0, 0
        p.Position, p.Size = UDim2.fromScale(x / 16, y / 16), UDim2.fromScale(w / 16, h / 16)
        p.ZIndex = z
        p.Parent = f
        return p
    end
    local function leaf(x, y, w, h, color, z)
        local l = px(x, y, w, h, color, z)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(.3, 0)
        c.Parent = l
        return l
    end
    local green = Color3.fromHex("6BEB57")
    px(7, 9, 3.4, 7, INK, 1).Rotation = -14
    for _, x in { 0, 7.4 } do for _, y in { 0, 6.4 } do
        leaf(x, y, 8.6, 8.2, INK, 1)
        leaf(x + 1.3, y + 1.3, 6, 5.6, green, 2)
        px(x + 2.6, y + 2.4, 1.8, 1.4, WHITE, 4, .35)
    end end
    px(6, 5.4, 4, 4, green, 3)
    px(8, 10, 1.4, 5, green, 2).Rotation = -14
    return f
end
local function pressable(button, action)
    local scale = Instance.new("UIScale", button)
    local function to(v) TweenService:Create(scale, TweenInfo.new(.08), { Scale = v }):Play() end
    button.MouseEnter:Connect(function() to(1.04) end)
    button.MouseLeave:Connect(function() to(1) end)
    button.MouseButton1Down:Connect(function() to(.94) end)
    button.MouseButton1Up:Connect(function() to(1) end)
    button.Activated:Connect(function() to(1) action() end)
end

-- actions: buy(id), equip(id), close()
function Panel.new(root, actions)
    -- The holder is sized to the screen by the controller; the window inside it pops open.
    local holder = D.box(root, "CharmShop", 0, 0, Panel.Width, Panel.Height, 12)
    holder.AnchorPoint, holder.Position, holder.Visible = A(.5, .5), UDim2.fromScale(.5, .5), false
    local scale = Instance.new("UIScale", holder)
    local win = D.box(holder, "Window", Panel.Width / 2, Panel.Height / 2, Panel.Width, Panel.Height, 1)
    win.AnchorPoint, win.Active = A(.5, .5), true
    win.BackgroundColor3, win.BackgroundTransparency = Color3.fromHex("12161A"), .06
    round(win, 16) edge(win, 4, INK)
    local pop = Instance.new("UIScale", win)

    local head = D.box(win, "Header", 0, 0, Panel.Width, 58, 2)
    fill(head, "5CC453", "2E8F36")
    head.ClipsDescendants = true
    round(head, 14)
    gloss(head, 318, 34, 58) gloss(head, 372, 18, 58)
    local line = D.box(win, "HeaderLine", 0, 54, Panel.Width, 4, 3) -- squares off the header's lower corners
    line.BackgroundColor3, line.BackgroundTransparency = INK, 0
    local title = D.text(win, "Title", "Charm Shop", 20, 9, 260, 38, "white", true)
    title.KitStroke.Thickness = 3
    local purse = D.box(win, "Purse", 420, 10, 176, 36, 4)
    purse.BackgroundColor3, purse.BackgroundTransparency = Color3.fromHex("10331A"), .35
    round(purse, 18)
    D.icon(purse, "cash", 3, -1, 38)
    local coins = D.text(purse, "Coins", "$0", 44, 5, 124, 26, "8DFF6E", true)
    local x = D.box(win, "Close", 608, 7, 44, 42, 5, "TextButton")
    fill(x, "FF9A3D", "F0383A")
    round(x, 9) edge(x, 3, INK)
    D.text(x, "X", "X", 6, 5, 32, 32, "white")
    pressable(x, actions.close)

    local list = Instance.new("ScrollingFrame")
    list.Name = "Charms"
    list.Position, list.Size = U(12, 66), U(Panel.Width - 24, CARD_H + 26)
    list.BackgroundTransparency, list.BorderSizePixel, list.ZIndex = 1, 0, 3
    list.ScrollingDirection, list.ElasticBehavior = Enum.ScrollingDirection.X, Enum.ElasticBehavior.WhenScrollable
    list.ScrollBarThickness, list.ScrollBarImageColor3, list.ScrollBarImageTransparency = 7, Color3.fromHex("AEB6C2"), .25
    list.CanvasSize = U(#Catalog.List * (CARD_W + GAP) + 6, 0)
    list.Parent = win

    local hint = D.box(win, "Hint", 0, 372, Panel.Width, 30, 3)
    local clover = makeClover(hint, 21)
    clover.Position = U(124, 3)
    D.text(hint, "Text", "Better charms = bigger pets & better mutations!", 152, 4, 412, 21, "white", true)

    local cards = {}
    local state: any = { Coins = 0, NeckCharms = {} }
    local waiting: string? = nil -- the card whose request is on its way

    local function paint(card)
        local item = card.item
        local owned = table.find(state.NeckCharms or {}, item.Id) ~= nil
        local worn = state.NeckCharm == item.Id
        card.rim.Color, card.rim.Thickness = worn and WHITE or INK, worn and 4 or 3
        local look = waiting == item.Id and "wait" or worn and "equipped" or owned and "equip"
            or state.Coins >= item.Price and "afford" or "poor"
        if card.look ~= look then
            card.look = look
            fill(card.button, FACE[look][1], FACE[look][2])
            card.label.Text = look == "wait" and "..." or worn and "EQUIPPED" or owned and "EQUIP" or price(item.Price)
        end
    end
    local function paintAll() for _, card in cards do paint(card) end end

    local function press(item)
        if waiting or state.NeckCharm == item.Id then return end
        waiting = item.Id
        Sfx.play("tick", 1.1, .4)
        if table.find(state.NeckCharms or {}, item.Id) then actions.equip(item.Id) else actions.buy(item.Id) end
        paintAll()
        task.delay(3, function() if waiting == item.Id then waiting = nil paintAll() end end)
    end

    local function build(i, item)
        local tone = Models.Rarity[item.Rarity]
        local f = D.box(list, item.Id, 3 + (i - 1) * (CARD_W + GAP), 4, CARD_W, CARD_H, 3)
        fill(f, tone.top, tone.bottom)
        round(f, 13)
        local card = { frame = f, item = item, rim = edge(f, 3, INK) }
        card.pop = Instance.new("UIScale", f)
        local face = D.box(f, "Face", 3, 3, CARD_W - 6, CARD_H - 6, 1)
        face.ClipsDescendants = true
        round(face, 11) edge(face, 2, WHITE, .72)
        for col = 1, 6 do for row = 1, 8 do
            local stud = D.box(face, "Stud", col * 30 - 21, row * 32 - 22, 11, 11, 1)
            stud.BackgroundColor3, stud.BackgroundTransparency = WHITE, .93
            round(stud, 3)
        end end
        gloss(face, 96, 30, CARD_H) gloss(face, 142, 14, CARD_H)
        D.text(f, "Name", item.Name, 8, 10, CARD_W - 16, 27, "white").KitStroke.Thickness = 2.6
        D.text(f, "Rarity", item.Rarity, 8, 36, CARD_W - 16, 19, "white")
        local glow = D.box(f, "Glow", CARD_W / 2, 122, 128, 128, 2)
        glow.AnchorPoint = A(.5, .5)
        glow.BackgroundColor3, glow.BackgroundTransparency = WHITE, .86
        round(glow, 64)
        local core = D.box(glow, "Core", 64, 64, 84, 84, 1)
        core.AnchorPoint = A(.5, .5)
        core.BackgroundColor3, core.BackgroundTransparency = WHITE, .84
        round(core, 42)
        local _, orbit = Models.view(f, item.Id, (CARD_W - 142) / 2, 53, 142)
        card.orbit = orbit
        local badge = D.box(f, "LuckBadge", 10, 189, CARD_W - 20, 26, 5)
        badge.BackgroundColor3, badge.BackgroundTransparency = Color3.new(), .58
        round(badge, 9) edge(badge, 2, INK)
        local badgeIcon = makeClover(badge, 16)
        badgeIcon.Position = U(12, 5)
        D.text(badge, "Luck", string.format("+%d%% Luck", item.Luck), 32, 3, CARD_W - 64, 20, "7DFF6B")
        card.button = D.box(f, "Action", CARD_W / 2, 243, CARD_W - 20, 38, 5, "TextButton")
        card.button.AnchorPoint = A(.5, .5)
        round(card.button, 11) edge(card.button, 3, INK)
        card.label = D.text(card.button, "Caption", "", 8, 5, CARD_W - 36, 28, "white")
        card.label.KitStroke.Thickness = 2.6
        pressable(card.button, function() press(item) end)
        cards[i] = card
        paint(card)
    end

    -- The plaza goes out of focus behind the window.
    local blur = Instance.new("BlurEffect")
    blur.Name, blur.Size, blur.Enabled = "CharmShopBlur", 0, false
    blur.Parent = Lighting
    local function setBlur(on)
        blur.Enabled = true
        local tween = TweenService:Create(blur, TweenInfo.new(.2), { Size = on and 14 or 0 })
        tween.Completed:Once(function() if not holder.Visible then blur.Enabled = false end end)
        tween:Play()
    end
    local spin: RBXScriptConnection? = nil

    local api = { window = holder, scale = scale }
    function api.sync(player)
        -- Any answer from the server that changes what is worn or owned ends the wait.
        if waiting and (player.NeckCharm ~= state.NeckCharm or #(player.NeckCharms or {}) ~= #(state.NeckCharms or {})) then waiting = nil end
        state = player
        if not holder.Visible then return end
        coins.Text = price(player.Coins)
        paintAll()
    end
    function api.unlock() waiting = nil paintAll() end

    function api.setVisible(on)
        if holder.Visible == on then return end
        holder.Visible = on
        setBlur(on)
        if spin then spin:Disconnect() spin = nil end
        if not on then return end
        coins.Text = price(state.Coins)
        -- Start at the next charm to buy, one card in so the last one stays in sight.
        local nextUp = #Catalog.List
        for i, item in Catalog.List do
            if not table.find(state.NeckCharms or {}, item.Id) then nextUp = i break end
        end
        local start = math.max(0, (nextUp - 2) * (CARD_W + GAP))
        paintAll()
        local first = math.max(1, nextUp - 1)
        task.spawn(function()
            -- The cards in sight are built at once, the rest one a frame.
            for n = 0, #Catalog.List - 1 do
                local i = (first - 1 + n) % #Catalog.List + 1
                if not cards[i] then
                    if n >= 4 then RunService.Heartbeat:Wait() end
                    build(i, Catalog.List[i])
                end
            end
        end)
        if D.Motion then
            pop.Scale = .6
            TweenService:Create(pop, TweenInfo.new(.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            for n = 0, 3 do
                local card = cards[first + n]
                if card then
                    card.pop.Scale = .55
                    TweenService:Create(card.pop, TweenInfo.new(.22 + n * .05, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
            end
        end
        Sfx.play("pop", 1.15, .4)
        local opened = os.clock()
        spin = RunService.RenderStepped:Connect(function()
            local t = os.clock()
            -- CanvasPosition is in screen pixels, so it follows the window while that grows.
            if t - opened < .3 then list.CanvasPosition = A(start * win.AbsoluteSize.X / Panel.Width, 0) end
            for i, card in cards do
                -- Only turn the charms that are in sight.
                local at = card.frame.AbsolutePosition.X - list.AbsolutePosition.X
                if at > -card.frame.AbsoluteSize.X and at < list.AbsoluteSize.X then card.orbit(math.sin(t * 1.3 + i * .7) * .8) end
            end
        end)
    end
    return api
end

return Panel
