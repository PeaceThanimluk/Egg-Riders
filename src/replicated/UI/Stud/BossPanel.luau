-- Boss window: which bosses are unlocked, how the world boss is doing, and the way into a private arena.
local D = require(script.Parent:WaitForChild("Draw"))
local U = require(script.Parent:WaitForChild("GearUtil"))
local UI = script.Parent.Parent
local Gear = require(UI:WaitForChild("GearModels"))
local ModelFactory = require(UI:WaitForChild("ModelFactory"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Bosses = require(Shared:WaitForChild("BossCatalog"))
local Catalog = require(Shared:WaitForChild("GearCatalog"))
local tile, txt, button = D.tile, D.text, D.button
local P = {}
local chosen, level = 1, "Easy"
local LEVEL_COLOR = { Easy = "3FB950", Normal = "F09A1A", Hard = "E8394A" }

local function unlocked(p, stage) return p.StagesCleared >= stage - 1 end

function P.key(p, bosses)
    local keys = { "Boss", chosen, level, p.StagesCleared, p.CarriedEggId or "", p.Arena and p.Arena.Boss.Status or "" }
    for _, b in bosses do table.insert(keys, b.Status) end
    return table.concat(keys, "/")
end

local function clock(seconds)
    seconds = math.max(0, math.ceil(seconds))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end
local function worldText(b, now)
    if b.Status == "Alive" then return "World boss is up!", U.GOOD end
    return "World boss in " .. (b.RespawnAt and clock(b.RespawnAt - now) or "..."), "FFF16D"
end
-- Runs every moment while the window is open.
function P.tick(body, bosses)
    for i, b in bosses do
        local card = body:FindFirstChild("Boss" .. i)
        local label = card and card:FindFirstChild("World")
        if label then label.Text = worldText(b, workspace:GetServerTimeNow()) end
    end
end

local function portrait(parent, stage, x, y, w, h, open)
    local rig = ModelFactory.BuildAnimalRig("BossPortrait", Bosses.Stages[stage].Species)
    ModelFactory.AnimateRig(rig, CFrame.new(), 0, 0, 0)
    local view = Gear.view(parent, rig.model, x, y, Vector2.new(w, h), Vector3.new(-.5, .2, -1), 1.8)
    if not open then view.ImageColor3 = Color3.fromRGB(28, 30, 44) end
end

-- enter(stage, level) sends the request.
function P.render(body, p, bosses, rerender, enter)
    chosen = math.clamp(chosen, 1, #bosses)
    local now = workspace:GetServerTimeNow()
    for i, b in bosses do
        local info, open = Bosses.Stages[i], unlocked(p, i)
        local card = tile(body, "Boss" .. i, 13, 6 + (i - 1) * 100, 262, 94, open and (i == chosen and "1678C1" or "435D81") or "252C43", 3, function()
            chosen = i
            rerender()
        end)
        portrait(card, i, 4, 3, 86, 83, open)
        txt(card, "Name", open and info.Name or "???", 95, 6, 160, 25, open and "FFF283" or U.DIM, true)
        txt(card, "State", open and "UNLOCKED" or string.format("Beat the Stage %02d boss", i - 1), 95, 32, 160, 19, open and U.GOOD or "FF9770", true)
        if open then
            local text, color = worldText(b, now)
            txt(card, "World", text, 95, 55, 160, 19, color, true)
        end
        U.outline(card, i == chosen)
    end
    local more = tile(body, "Soon", 13, 6 + #bosses * 100, 262, 94, "252C43", 3)
    txt(more, "Text", "More bosses coming soon", 20, 32, 222, 24, U.DIM)

    local info, open = Bosses.Stages[chosen], unlocked(p, chosen)
    local card = tile(body, "Arena", 283, 6, 290, 296, "dark", 3)
    txt(card, "Title", "PRIVATE ARENA", 8, 5, 272, 24, "FFF283")
    txt(card, "Sub", open and "Just you against the " .. info.Name or "Locked", 8, 29, 272, 18, "ice")
    for i, name in Bosses.LevelOrder do
        local rule = Bosses.Levels[name]
        local row = tile(card, "Level" .. name, 10, 53 + (i - 1) * 48, 269, 44, name == level and LEVEL_COLOR[name] or "3A4562", 3, function()
            level = name
            rerender()
        end)
        txt(row, "Name", name, 9, 7, 70, 24, "white", true)
        txt(row, "Stats", string.format("HP %d   Hit %d", math.ceil(info.HP * rule.HP), math.ceil(info.Hit * rule.Power)), 84, 3, 176, 18, "white")
        txt(row, "Loot", string.format("Drops %d%% of the world boss", math.floor(rule.Loot * 100 + .5)), 84, 20, 176, 16, "FFF681")
        U.outline(row, name == level)
    end
    -- What can drop here at this level.
    local rows = Catalog.Drops[chosen]
    if rows then
        local loot = Bosses.Levels[level].Loot
        for i, row in rows do
            local cell = tile(card, "Drop" .. i, 10 + (i - 1) * 68, 200, 65, 42, "435D81", 3)
            Gear.view(cell, Gear.material(row.Key), 2, 1, 33, nil, 2.8)
            local function amount(n) return math.max(1, math.floor(n * loot + .5)) end
            local low, high = amount(row.Min), amount(row.Max)
            txt(cell, "Amount", low == high and "x" .. low or low .. "-" .. high, 34, 3, 29, 16)
            txt(cell, "Chance", row.Chance >= 100 and "100%" or math.floor(row.Chance * loot + .5) .. "%", 34, 19, 29, 15, "FFF681")
        end
    else
        txt(card, "NoParts", "Drops charms and XP", 10, 210, 269, 22, "FFF681")
    end
    local ready = open and not p.CarriedEggId
    local go = button(card, "Fight", open and (p.CarriedEggId and "Place your egg first" or "FIGHT  -  " .. level:upper()) or "LOCKED", 10, 247, 269, 42, ready and LEVEL_COLOR[level] or "64677A", function()
        if ready then enter(chosen, level) end
    end)
    go.Interactable = ready
end
return P
