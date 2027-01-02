-- The lucky dice throw before a hatch. The server has already thrown them; this only plays Player.LastRoll.
-- Beats: Luck x1 pops in -> the charm's dice drop into a row -> each one jumps, spins and lands on its face ->
-- the xN labels fly up and multiply the Luck -> the total swells in the middle -> on to HatchShow.
-- Everything on screen is a function of one clock, so CLICK TO SKIP just moves the clock to the total.
local RunService = game:GetService("RunService")
local ui = script.Parent.Parent
local modulesRoot = ui.Parent
local kit = ui:WaitForChild("Kit")
local D = require(kit:WaitForChild("Draw"))
local Dice = require(kit:WaitForChild("Dice"))
local Models = require(modulesRoot:WaitForChild("Models"):WaitForChild("Props"):WaitForChild("CharmModels"))
local Sfx = require(kit:WaitForChild("Sfx"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Catalog"):WaitForChild("CharmCatalog"))
local U, A = UDim2.fromOffset, Vector2.new
local WHITE = Color3.new(1, 1, 1)
local INK = D.color("14121F")
local GREEN, PURPLE = D.color("7DFF6B"), D.color("C584FF")
local W, H = 960, 440 -- design size of the stage
local SIZE, GAP = 58, 13 -- one die and the space between dice
local ROW, TOP = 322, 40 -- height of the dice row and of the Luck line
local FLY = .44 -- seconds a die spends in the air
local PAD = 80 -- the layer reaches this far past the HUD's safe area

local function clamp(x) return math.clamp(x, 0, 1) end
local function lerp(a, b, k) return a + (b - a) * k end
local function out(k) return 1 - (1 - k) ^ 3 end
-- Text is only shown at sizes that are a multiple of 5%. A new size every frame would flood the glyph cache.
local function grid(x) return math.max(.05, math.round(x * 20) / 20) end
local function back(k) return 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2 end -- overshoots, then settles
local function commas(n)
    local text = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return "x" .. (text:gsub("^,", ""))
end
local function short(n)
    return n >= 10 and commas(math.round(n)) or "x" .. (string.format("%.1f", n):gsub("%.0$", ""))
end
local function rainbow(t)
    local keys = {}
    for i = 0, 6 do keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6 * .8 - t * .55) % 1, .72, 1)) end
    return ColorSequence.new(keys)
end
local function label(parent, text, size, color, stroke, z)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency, t.AnchorPoint, t.Size = 1, A(.5, .5), U(0, size * 1.15)
    t.AutomaticSize = Enum.AutomaticSize.X
    t.Font, t.Text, t.TextSize, t.TextColor3, t.ZIndex = Enum.Font.FredokaOne, text, size, color, z or 6
    local s = Instance.new("UIStroke")
    s.StrokeSizingMode, s.Thickness = Enum.StrokeSizingMode.ScaledSize, stroke / size
    s.Color, s.LineJoinMode = INK, Enum.LineJoinMode.Round
    s.Parent = t
    local scale = Instance.new("UIScale", t)
    t.Parent = parent
    return { frame = t, stroke = s, scale = scale }
end
local function fade(l, transparency) l.frame.TextTransparency, l.stroke.Transparency = transparency, transparency end
-- Colour of the running total: green, then purple, then a moving rainbow.
local function tint(l, luck, t)
    local g = l.frame:FindFirstChildOfClass("UIGradient")
    if luck >= 100 then
        g = g or Instance.new("UIGradient", l.frame)
        g.Enabled, g.Color = true, rainbow(t)
        l.frame.TextColor3 = WHITE
    else
        if g then g.Enabled = false end
        l.frame.TextColor3 = luck >= 5 and PURPLE or GREEN
    end
end

local function run(layer, roll)
    local item = Catalog.get(roll.CharmId)
    local n = #roll.Values
    layer.Position, layer.Size = U(0, -PAD), UDim2.new(1, 0, 1, PAD * 2)
    layer.BackgroundColor3, layer.Active = D.color("0D0A2B"), true

    -- Black bars like a film, the way out is written on the lower one.
    local bars = {}
    for i = 0, 1 do
        local bar = D.box(layer, "Bar", 0, 0, 0, 0, 20)
        bar.AnchorPoint, bar.Position = A(0, i), UDim2.fromScale(0, i)
        bar.BackgroundColor3, bar.BackgroundTransparency = Color3.new(), 0
        bars[i + 1] = bar
    end
    local skipText = label(bars[2], "CLICK TO SKIP", 19, WHITE, 0, 21)
    skipText.frame.Position = UDim2.new(.5, 0, 0, 24)

    local stage = D.box(layer, "Dice", 0, 0, W, H, 3)
    stage.AnchorPoint, stage.Position = A(.5, .5), UDim2.fromScale(.5, .5)
    local zoom = Instance.new("UIScale", stage)

    -- Speed lines and a swirl around the charm, behind everything.
    local streaks = {}
    for i = 1, 12 do
        local s = D.box(stage, "Streak", 0, 24 + (i * 137) % 390, 260 + (i * 61) % 240, 3 + i % 3 * 3, 1)
        s.BackgroundColor3 = WHITE
        local g = Instance.new("UIGradient", s)
        g.Transparency = NumberSequence.new(0, 1)
        streaks[i] = s
    end
    local rings = {}
    for i, r in { { 330, 30, "FFFFFF", .5 }, { 388, 20, "3A2F8C", .25 }, { 272, 10, "FFFFFF", .35 } } do
        local ring = D.box(stage, "Swirl", W / 2, 186, r[1], r[1], 1)
        ring.AnchorPoint = A(.5, .5)
        Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
        local s = Instance.new("UIStroke", ring)
        s.Thickness, s.Color, s.Transparency = r[2], D.color(r[3]), r[4]
        local g = Instance.new("UIGradient", s)
        g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, .1), NumberSequenceKeypoint.new(.42, .75), NumberSequenceKeypoint.new(.6, 1), NumberSequenceKeypoint.new(1, 1) })
        rings[i] = { frame = ring, stroke = s, base = r[4] }
    end
    local accent = D.color(Models.Rarity[item.Rarity].accent)
    local glow = {}
    for i, size in { 236, 176, 120 } do
        local g = D.box(stage, "Glow", W / 2, 186, size, size, 1)
        g.AnchorPoint, g.BackgroundColor3 = A(.5, .5), accent
        Instance.new("UICorner", g).CornerRadius = UDim.new(1, 0)
        glow[i] = g
    end
    local charm, orbit = Models.view(stage, roll.CharmId, W / 2, 186, 236)
    charm.AnchorPoint, charm.ZIndex = A(.5, .5), 2

    -- Luck line. The multiplier is its own label, so it can leave for the middle at the end.
    local luck = D.box(stage, "Luck", W / 2, TOP, 0, 0, 7)
    local luckScale = Instance.new("UIScale", luck)
    local leaves = {}
    for i = 1, 2 do
        local clover, paint = Dice.clover(luck, 30)
        clover.AnchorPoint = A(.5, .5)
        leaves[i] = { frame = clover, paint = paint }
    end
    local word = label(luck, "Luck", 34, GREEN, 4, 7)
    local mult = label(stage, "x1", 40, GREEN, 4, 9)

    -- Dice, their shadows and their labels.
    local left = W / 2 - (n * SIZE + (n - 1) * GAP) / 2 + SIZE / 2
    local dice = {}
    for i, value in roll.Values do
        local x = left + (i - 1) * (SIZE + GAP)
        local shade = D.box(stage, "Shadow", x, ROW + SIZE / 2 + 6, SIZE * .92, 6, 2)
        shade.AnchorPoint, shade.BackgroundColor3 = A(.5, .5), Color3.new()
        local die = Dice.new(stage, item.Dice[i], SIZE)
        die.frame.ZIndex = 4
        local tag = label(stage, "x" .. value, 36, Dice.Values[value], 4, 8)
        if value == 6 then Instance.new("UIGradient", tag.frame) tag.frame.TextColor3 = WHITE end
        dice[i] = { die = die, x = x, value = value, tag = tag, shade = shade, low = Catalog.Dice[item.Dice[i]].Min }
    end
    local flash = D.box(layer, "Flash", 0, 0, 0, 0, 15)
    flash.Size, flash.BackgroundColor3 = UDim2.fromScale(1, 1), WHITE

    local effect = label(stage, "", 27, WHITE, 3.5, 8)
    effect.frame.RichText = true
    effect.frame.Position = U(W / 2, ROW + 78)
    effect.frame.Text = roll.Luck > 1
        and string.format('WEIGHT <font color="#7DFF6B">%s</font>     GOLD+ MUTATION <font color="#FFD541">%s</font>', short(Catalog.weightBoost(roll.Luck)), short(Catalog.mutationBoost(roll.Luck)))
        or "Better luck next egg!"

    ---------------------------------------------------------------- clock
    local step = n <= 3 and .26 or .165 -- few dice can take their time
    local rowDone = .44 + (n - 1) * .06 + .36
    for i, d in dice do
        d.drop = .44 + (i - 1) * .06
        d.jump = rowDone + .1 + (i - 1) * step
        d.land = d.jump + .09 + FLY
        d.leave = d.land + .3
        d.arrive = d.leave + .24
    end
    local total = dice[n].arrive + .1 -- the number leaves for the middle
    local finish = total + 1.75
    local jumpTo, skipped = 0, false
    local born = os.clock()

    -- Sparks thrown at a moment, placed from their age alone.
    local bursts = {}
    local function burst(at, x, y, count, reach, colors)
        local b = { at = at, x = x, y = y, reach = reach, bits = {} }
        for k = 1, count do
            local bit = D.box(stage, "Spark", 0, 0, 5 + k % 3 * 2, 5 + k % 3 * 2, 8)
            bit.AnchorPoint, bit.BackgroundColor3 = A(.5, .5), colors[k % #colors + 1]
            bit.Visible = false
            b.bits[k] = bit
        end
        table.insert(bursts, b)
    end
    for _, d in dice do
        burst(d.land, d.x, ROW - 8, 7, 62, { WHITE, D.color("FFE45A") })
        burst(d.arrive, W / 2 + 40, TOP, 5, 54, { Dice.Values[d.value], WHITE })
    end
    burst(total + .3, W / 2, 190, 26, 330, { D.color("FF5FA8"), D.color("FFD541"), D.color("5FF0FF"), D.color("7DFF6B"), WHITE })

    local cues = { { 0, function() Sfx.play("pop", .9, .5) end } }
    for i, d in dice do
        table.insert(cues, { d.drop + .28, function() Sfx.play("tick", .8 + i * .03, .3) end })
        table.insert(cues, { d.land, function() Sfx.play("crack", .7 + d.value * .1, .55) if d.value == 6 then Sfx.play("ping", 1.5, .25) end end })
        table.insert(cues, { d.arrive, function() Sfx.play("ping", .7 + i * .11, .35) end })
    end
    table.insert(cues, { total + .12, function() Sfx.play("bass", .9, .5) Sfx.chime(nil, .25, 1.1) end })
    table.insert(cues, { total + 1.3, function() Sfx.play("pop", 1.3, .35) end })
    table.sort(cues, function(a, b) return a[1] < b[1] end)
    local cue = 1

    ---------------------------------------------------------------- one frame
    local function drawDie(d, i, t)
        local frame, die = d.die.frame, d.die
        local w, h, y, turn, big, white, face = 1, 1, 0, 0, 1, 0, d.low
        if t < d.drop then
            frame.Visible, d.shade.Visible = false, false
        else
            frame.Visible, d.shade.Visible = true, true
            local fall = clamp((t - d.drop) / .28)
            y = -(1 - fall ^ 2) * 330
            local settle = clamp((t - d.drop - .28) / .14)
            if fall >= 1 and settle < 1 then h = 1 - math.sin(settle * math.pi) * .22 w = 1 + math.sin(settle * math.pi) * .14 end
        end
        if t >= d.jump and t < d.jump + .09 then
            -- Crouch before the jump.
            local k = math.sin((t - d.jump) / .09 * math.pi * .5)
            h, w = 1 - .42 * k, 1 + .22 * k
        elseif t >= d.jump + .09 and t < d.land then
            local k = (t - d.jump - .09) / FLY
            local lift = math.sin(k * math.pi)
            y, big = -lift * 128, 1 + lift * .78
            turn = lerp(-58, 0, out(k)) + math.sin(k * 7 + i) * 16 * (1 - k)
            -- Three flips. The face changes each time the die is seen edge-on.
            local flip = k * 3
            w = math.max(.13, math.abs(math.cos(flip * math.pi)))
            local half = math.floor(flip + .5)
            face = half >= 3 and d.value or (d.value + half * 2 + i) % 6 + 1
        elseif t >= d.land then
            face = d.value
            local k = clamp((t - d.land) / .2)
            h, w = 1 - .5 * (1 - k) ^ 2, 1 + .3 * (1 - k) ^ 2
            white = 1 - clamp((t - d.land - .04) / .2)
        end
        die.face(face)
        die.flash(white)
        if y == 0 then die.shine((t * .55 + i * .37) % 1) else die.shine(0) end
        frame.Size = U(SIZE * w * big, SIZE * h * big)
        -- A squashed die keeps its foot on the ground.
        frame.Position = U(d.x, ROW + y + (y == 0 and SIZE * (1 - h) / 2 or 0))
        frame.Rotation = turn
        frame.ZIndex = y < 0 and 5 or 4
        d.shade.BackgroundTransparency = .62 + math.min(.3, -y / 420)
    end

    local function draw(t, now)
        local w, h = layer.AbsoluteSize.X, layer.AbsoluteSize.Y - PAD * 2
        local open = out(clamp(t / .2))
        local gone = clamp((t - finish + .18) / .18)
        local bar = math.max(30, h * .075)
        bars[1].Size = UDim2.new(1, 0, 0, (PAD + bar * .35) * open)
        bars[2].Size = UDim2.new(1, 0, 0, (PAD + bar) * open)
        skipText.frame.Position = UDim2.new(.5, 0, 0, bar / 2)
        skipText.frame.TextTransparency = .15 + .35 * (.5 + .5 * math.sin(now * 5))
        zoom.Scale = math.min(w / (W + 20), (h - bar * 1.5) / H, 1.7)
        -- Ends on the plain backdrop HatchShow opens with.
        layer.BackgroundTransparency = lerp(1 - .52 * open, 0, gone)

        for i, s in streaks do
            local k = (now * (.9 + i % 4 * .35) + i * .31) % 1
            s.Position = U(lerp(W + 160, -520, k), 24 + (i * 137) % 390)
            s.BackgroundTransparency = lerp(.72, 1, gone)
        end
        for i, r in rings do
            r.frame.Rotation = now * ({ 250, -170, 340 })[i]
            r.stroke.Transparency = lerp(r.base, 1, math.max(1 - open, gone))
        end
        local middle = clamp((t - total - .1) / .2) * (1 - clamp((t - total - 1.3) / .2)) -- the total is up front
        for i, g in glow do
            local size = ({ 236, 176, 120 })[i] * (1 + math.sin(now * 4 + i) * .05)
            g.Size = U(size, size)
            g.BackgroundTransparency = lerp(.86, 1, math.max(1 - open, gone))
        end
        orbit(math.sin(now * 2.2) * .9)
        charm.Rotation = math.sin(now * 3) * 7
        charm.ImageTransparency = math.max(1 - open, gone, middle * .6)

        -- Running total.
        local value, arrived = 1, 0
        for _, d in dice do if t >= d.arrive then value *= d.value arrived = d.arrive end end
        local pulse = 1 + .4 * (1 - clamp((t - arrived) / .18)) * (arrived > 0 and 1 or 0)
        local rise = out(clamp((t - .26) / .2))
        local y = lerp(200, TOP, rise)
        luck.Position = U(W / 2, y)
        luckScale.Scale = grid(lerp(2.1, 1, rise) * back(clamp(t / .14)))
        luck.Rotation = math.sin(now * 9) * 3 * (1 - rise)
        local text = commas(value)
        if mult.frame.Text ~= text then mult.frame.Text = text end
        tint(mult, value, now)
        tint(word, value, now)
        local hue = value >= 100 and Color3.fromHSV(now * .5 % 1, .7, 1) or value >= 5 and PURPLE or GREEN
        -- Lay the line out by hand: clover, Luck, multiplier, clover.
        local wide = #text * 19.5 - select(2, text:gsub(",", "")) * 11
        local span = 30 + 10 + 68 + 11 + wide + 11 + 30
        local at = -span / 2
        leaves[1].frame.Position = U(at + 15, 0)
        word.frame.Position = U(at + 74, 0)
        leaves[2].frame.Position = U(at + span - 15, 0)
        for i, l in leaves do l.paint(hue) l.frame.Rotation = math.sin(now * 5 + i) * 9 end
        local home = A(W / 2 + (at + 119 + wide / 2) * luckScale.Scale, y)

        -- The total swells in the middle, then goes back to its place.
        local leave = back(clamp((t - total) / .3)) * (1 - out(clamp((t - total - 1.28) / .2)))
        mult.frame.Position = U(lerp(home.X, W / 2, leave), lerp(home.Y, 190, leave))
        mult.scale.Scale = grid((luckScale.Scale + leave * 1.65) * lerp(pulse, 1, clamp(leave)))
        mult.frame.Rotation = math.sin(now * 4.2) * 3.5 * leave

        for i, d in dice do
            drawDie(d, i, t)
            local tag = d.tag
            local shown = t >= d.land and t < d.arrive
            tag.frame.Visible = shown
            if shown then
                local k = clamp((t - d.leave) / (d.arrive - d.leave)) ^ 1.7
                local pop = back(clamp((t - d.land) / .16))
                tag.frame.Position = U(lerp(d.x, home.X, k), lerp(ROW - 52 - 6 * pop, home.Y, k))
                tag.scale.Scale = grid(pop * lerp(1.12, .8, k))
                local g = tag.frame:FindFirstChildOfClass("UIGradient")
                if g then g.Color = rainbow(now + i * .2) end
            end
            d.shade.Visible = d.shade.Visible and gone < 1
        end

        for _, b in bursts do
            local age = t - b.at
            local live = age >= 0 and age < .55
            for k, bit in b.bits do
                bit.Visible = live
                if live then
                    local angle, speed = k * 2.4 + b.x, b.reach * (.55 + (k * 37 % 50) / 100)
                    local far = out(age / .55)
                    bit.Position = U(b.x + math.cos(angle) * speed * far, b.y + math.sin(angle) * speed * far * .8 + 210 * age * age)
                    bit.Rotation = now * 300 + k * 40
                    bit.BackgroundTransparency = clamp((age - .3) / .25)
                end
            end
        end

        fade(effect, 1 - clamp((t - total - .3) / .2) * (1 - gone))
        effect.scale.Scale = grid(back(clamp((t - total - .3) / .2)))
        -- White at the start, a wash of colour when the total lands.
        local blast = clamp((t - total) / .3)
        flash.BackgroundColor3 = t < total and WHITE or hue
        flash.BackgroundTransparency = t < total and .25 + .75 * clamp(t / .22) or 1 - .5 * (1 - blast)
        stage.Visible = gone < 1
    end

    layer.Activated:Connect(function()
        local t = os.clock() - born + jumpTo
        if t < .35 then return end -- the click that opened the egg
        if t < total then jumpTo += total - t skipped = true elseif t < finish - .2 then jumpTo += finish - .2 - t end
    end)
    while layer.Parent do
        local now = os.clock()
        local t = now - born + jumpTo
        if skipped then
            -- Jumped over the throw: its sounds are not played late.
            skipped = false
            while cues[cue] and cues[cue][1] < total do cue += 1 end
        end
        while cues[cue] and t >= cues[cue][1] do cues[cue][2]() cue += 1 end
        draw(math.min(t, finish), now)
        if t >= finish then return end
        RunService.RenderStepped:Wait()
    end
end

-- Yields until the throw has been shown. The empty backdrop stays a moment longer, under HatchShow's fade-in.
return function(root, roll)
    if not D.Motion or not Catalog.get(roll.CharmId) then return end
    local layer = D.box(root, "DiceShow", 0, 0, 0, 0, 44, "TextButton")
    local ok, err = pcall(run, layer, roll)
    if not ok then
        warn("DiceShow", err)
        layer:Destroy()
        return
    end
    task.delay(.35, layer.Destroy, layer)
end
