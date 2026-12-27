-- Developer drawer (right side). Shown only when the server says Player.IsAdmin; the server checks
-- every command again, so this file grants nothing by itself.
local UIS = game:GetService("UserInputService")
local D = require(script.Parent.Parent:WaitForChild("Stud"):WaitForChild("Draw"))
local net = require(script.Parent.Parent:WaitForChild("Core"):WaitForChild("NetworkAdapter"))
local Panel = {}
local U, A = UDim2.fromOffset, Vector2.new
local WIDTH = 348
local MUTATIONS = { "None", "Silver", "Gold", "Diamond", "Rainbow" }
local rarityColor = { Starter = "blue", Common = "teal", Uncommon = "green", Rare = "purple", Epic = "gold", Legendary = "red" }

-- getPet() returns the pet the HUD is currently showing.
function Panel.start(root, getPet, notify)
    local built, open, snap = false, false, nil
    local toggle, drawer, scale, toggleScale, coins

    local function layout()
        if not built then return end
        local w, h = root.AbsoluteSize.X, root.AbsoluteSize.Y
        local s = math.clamp(math.min(w / 980, h / 620), .64, 1.1)
        toggleScale.Scale, scale.Scale = s, s
        -- Leave the action buttons in the bottom right corner free.
        drawer.Size = U(WIDTH, math.max(180, (h - 58 * s - 150 * s) / s))
    end

    local function build()
        built = true
        toggle = D.button(root, "AdminToggle", "ADMIN", 0, 0, 104, 40, "red", function()
            open = not open
            drawer.Visible = open
        end)
        toggle.ZIndex = 8
        toggle.AnchorPoint, toggle.Position = A(0, 0), UDim2.new(0, 12, 0, 8)
        toggleScale = Instance.new("UIScale")
        -- D.tile already owns one UIScale for its press animation, so size the button through a holder.
        local holder = D.box(root, "AdminToggleHolder", 0, 0, 104, 40, 8)
        holder.AnchorPoint, holder.Position = A(0, 0), UDim2.new(0, 12, 0, 8)
        toggle.Parent, toggle.AnchorPoint, toggle.Position = holder, A(0, 0), U(0, 0)
        toggleScale.Parent = holder

        drawer = D.box(root, "AdminDrawer", 0, 0, WIDTH, 300, 8, "TextButton")
        drawer.AnchorPoint, drawer.Position = A(0, 0), UDim2.new(0, 12, 0, 54)
        drawer.BackgroundColor3, drawer.BackgroundTransparency = D.color("dark"), .06
        drawer.Active, drawer.Visible = true, false
        Instance.new("UICorner", drawer).CornerRadius = UDim.new(0, 12)
        local edge = Instance.new("UIStroke", drawer)
        edge.Color, edge.Thickness, edge.ApplyStrokeMode = Color3.fromRGB(16, 18, 24), 4, Enum.ApplyStrokeMode.Border
        scale = Instance.new("UIScale", drawer)
        D.text(drawer, "Title", "Admin tools", 14, 7, 170, 27, "FFF075", true)
        coins = D.text(drawer, "Hint", "F2 = open / close", 190, 11, 144, 19, "ice")

        local list = Instance.new("ScrollingFrame")
        list.Name, list.Position, list.Size = "List", U(8, 40), UDim2.new(1, -14, 1, -48)
        list.BackgroundTransparency, list.BorderSizePixel, list.ScrollBarThickness = 1, 0, 6
        list.ScrollingDirection, list.ZIndex = Enum.ScrollingDirection.Y, 9
        list.Parent = drawer

        local y = 0
        local inner = WIDTH - 26
        local function title(text)
            D.text(list, "Section", text, 4, y + 4, inner - 8, 21, "9AEDFF", true)
            y += 28
        end
        -- items: { label, colour, callback }, `per` buttons on each row
        local function grid(items, per, height)
            height = height or 36
            local w = (inner - (per - 1) * 5) / per
            local made = {}
            for i, item in items do
                local col, row = (i - 1) % per, math.floor((i - 1) / per)
                local _, label = D.button(list, "B_" .. item[1]:gsub("%W", ""), item[1], col * (w + 5), y + row * (height + 5), w, height, item[2], item[3])
                made[i] = label
            end
            y += math.ceil(#items / per) * (height + 5) + 4
            return made
        end
        local function send(op, arg, n) return function() net.AdminCommand(op, arg, n) end end
        -- Destructive buttons need a second press within three seconds.
        local function confirm(text, op)
            local label, armed = nil, 0
            local made = grid({ { text, "red", function()
                if os.clock() < armed then
                    armed = 0 label.Text = text
                    net.AdminCommand(op)
                else
                    armed = os.clock() + 3
                    label.Text = "Press again to confirm"
                    task.delay(3, function() if os.clock() >= armed then label.Text = text end end)
                end
            end } }, 1)
            label = made[1]
        end
        local function withPet(op, n)
            return function()
                local pet = getPet()
                if pet then net.AdminCommand(op, pet.Id, n) else notify("No pet selected", true) end
            end
        end

        title("Coins and food")
        grid({
            { "+1K", "teal", send("coins", "add", 1000) }, { "+10K", "teal", send("coins", "add", 10000) },
            { "+100K", "teal", send("coins", "add", 100000) }, { "+1M", "teal", send("coins", "add", 1000000) },
            { "Coins 0", "navy", send("coins", "set", 0) }, { "+10 food", "gold", send("food", "add", 10) },
            { "+100 food", "gold", send("food", "add", 100) }, { "Food 0", "navy", send("food", "set", 0) },
        }, 4)

        title("Add pet: 1) mutation")
        local chosen, tags = 1, nil
        local picks = {}
        local function paint()
            for i, label in tags do
                label.TextColor3 = D.color(i == chosen and "FFF16D" or "white")
                label.Text = i == chosen and "> " .. MUTATIONS[i] .. " <" or MUTATIONS[i]
            end
        end
        for i, name in MUTATIONS do picks[i] = { name, "navy", function() chosen = i paint() end } end
        tags = grid(picks, 3, 32)
        paint()
        title("2) press a pet to add it")
        local pets = {}
        for _, entry in snap.Player.PetIndex or {} do
            table.insert(pets, { entry.Species, rarityColor[entry.Rarity] or "blue", function()
                net.AdminCommand("pet", entry.Species, chosen - 1)
            end })
        end
        grid(pets, 3)
        confirm("Remove all pets except starter", "clearpets")

        title("Current pet")
        grid({
            { "Heal", "green", withPet("petheal", 0) }, { "Level +1", "blue", withPet("petlevel", 1) },
            { "Level +10", "blue", withPet("petlevel", 10) }, { "Faint", "red", send("petfaint") },
        }, 4)

        title("Eggs (ready to hatch)")
        grid({
            { "Meadow", "green", send("egg", "MeadowEgg", 1) },
            { "Frostwood", "teal", send("egg", "FrostwoodEgg", 1) },
            { "Dragon", "purple", send("egg", "DragonEgg", 1) },
            { "Phoenix", "red", send("egg", "PhoenixEgg", 1) },
            { "Stage 1 rnd", "navy", send("egg", "-", 1) },
            { "Dune", "gold", send("egg", "DuneEgg", 2) },
            { "Oasis", "teal", send("egg", "OasisEgg", 2) },
            { "Solar", "red", send("egg", "SolarEgg", 2) },
            { "Stage 2 rnd", "blue", send("egg", "-", 2) },
        }, 3)
        grid({ { "Finish timers", "green", send("hatchnow") } }, 1)

        title("Lucky charms")
        local charms = {}
        for i, name in { "Common", "Uncommon", "Rare", "Epic", "Legendary" } do
            charms[i] = { name, rarityColor[name], send("charm", "-", i) }
        end
        charms[6] = { "Clear", "navy", send("clearcharms") }
        grid(charms, 3)

        title("House level")
        local house, dummy = {}, {}
        for i = 1, 4 do house[i] = { "Lv " .. i, "green", send("house", "-", i) } end
        for i = 1, 5 do dummy[i] = { "Lv " .. i, "purple", send("dummy", "-", i) } end
        grid(house, 4)
        title("Dummy level")
        grid(dummy, 5)

        title("Bosses (shared with everyone here)")
        grid({
            { "Boss 1: HP 1", "red", send("bosshp", "-", 1) }, { "Boss 1: respawn", "green", send("bossrespawn", "-", 1) },
            { "Boss 2: HP 1", "red", send("bosshp", "-", 2) }, { "Boss 2: respawn", "green", send("bossrespawn", "-", 2) },
        }, 2)
        title("Gate")
        grid({
            { "Stage 0", "navy", send("stage", "-", 0) },
            { "Stage 1", "green", send("stage", "-", 1) },
            { "Stage 2", "gold", send("stage", "-", 2) },
        }, 3)

        title("Teleport")
        grid({ { "Lobby", "teal", send("tp", "lobby") }, { "Home", "teal", send("tp", "home") }, { "Boss 1", "teal", send("tp", "boss1") }, { "Boss 2", "teal", send("tp", "boss2") } }, 4)

        title("Start over (keeps pets)")
        confirm("Reset coins, levels, eggs, charms", "reset")
        list.CanvasSize = U(0, y + 6)
        layout()
    end

    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    UIS.InputBegan:Connect(function(input, processed)
        if built and not processed and input.KeyCode == Enum.KeyCode.F2 then
            open = not open
            drawer.Visible = open
        end
    end)

    return function(snapshot)
        snap = snapshot
        if not built and snapshot.Player.IsAdmin == true and snapshot.Player.PetIndex then build() end
    end
end
return Panel

