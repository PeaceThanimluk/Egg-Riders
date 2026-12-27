-- Equip window: what you and your pets wear, picked from inventory cells. Lucky charms live here too.
-- Drawn from the snapshot only. Every button is a request that the server checks again.
local D = require(script.Parent:WaitForChild("Draw"))
local U = require(script.Parent:WaitForChild("GearUtil"))
local UI = script.Parent.Parent
local Gear = require(UI:WaitForChild("GearModels"))
local Figure = require(UI:WaitForChild("PlayerFigure"))
local CharmDrop = require(UI:WaitForChild("CharmDrop"))
local ModelFactory = require(UI:WaitForChild("ModelFactory"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearCatalog"))
local box, tile, txt, button, icon = D.box, D.tile, D.text, D.button, D.icon
local P = {}
local tab = "Rider"
local filter = nil       -- slot whose items are shown, nil = everything
local picked = {}        -- tab -> key of the selected item
local petChoice, petScroll, bagScroll = nil, 0, 0
local CHARM = "Charm"

function P.openTab(name, slot)
    tab, filter = name, slot
    if slot then picked[name] = nil end
end
-- Forget the pet picked last time, so the window opens on the active one.
function P.opened() petChoice, petScroll, bagScroll = nil, 0, 0 end

function P.key(p, activeId)
    local keys = { "Equip", tab, filter or "", tostring(picked[tab]), petChoice or activeId or "", p.Luck or 0 }
    local function add(value) table.insert(keys, tostring(value)) end
    for id in Catalog.Pieces do add(id .. U.owned(p, id)) end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, slot in Catalog.RiderSlots do add(U.worn(p)[slot]) end
    if tab == "Pet" then
        for _, pet in p.Pets do
            add(table.concat({ pet.Id, pet.Level, pet.MaxHP, pet.Damage, pet.Speed, pet.Helm or "", pet.Saddle or "" }, ":"))
        end
    else
        for _, c in p.Charms or {} do add(c.Count .. ":" .. c.Worn) end
    end
    return table.concat(keys, "/")
end

local function charmView(parent, rarity, x, y, size)
    local m = CharmDrop.build(CharmDrop.Colors[rarity])
    m:PivotTo(CFrame.Angles(0, math.rad(-24), 0))
    local v = Gear.view(parent, m, x, y, size, Vector3.new(0, 0, 1), 2)
    v.LightDirection = Vector3.new(-1, -2, -2)
end

-- Every wearable thing the player owns on this page:
-- { key, slot, name, lines, count, on, color, draw(parent, x, y, size), wear(on) }
local function items(p, pet, net)
    local list = {}
    for _, set in Catalog.SetOrder do
        for _, slot in tab == "Rider" and Catalog.RiderSlots or Catalog.PetSlots do
            local id, piece = Catalog.pieceFor(set, slot)
            local count = id and U.owned(p, id) or 0
            if count > 0 then
                table.insert(list, {
                    key = id, slot = slot, name = piece.Name, lines = U.effect(p, piece), count = count, color = "435D81",
                    on = tab == "Rider" and U.worn(p)[slot] == id or pet ~= nil and pet[slot] == id,
                    draw = function(...) Gear.view((...), Gear.piece(id, pet and pet.Species or "Fox"), select(2, ...)) end,
                    wear = function(on)
                        if tab == "Rider" then net.WearGear(id, on) elseif pet then net.DressPet(pet.Id, id, on) end
                    end,
                })
            end
        end
    end
    if tab == "Rider" then
        for tier = #(p.Charms or {}), 1, -1 do
            local c = p.Charms[tier]
            if c.Count > 0 then
                table.insert(list, {
                    key = CHARM .. tier, slot = CHARM, name = c.Rarity .. " charm", lines = { "+" .. c.Luck .. "% luck", "Hatch rarer pets" },
                    count = c.Count, on = c.Worn > 0, color = "3B2A5C",
                    draw = function(parent, x, y, size) charmView(parent, c.Rarity, x, y, size) end,
                    wear = function(on) net.EquipCharm(on and tier or 0) end,
                })
            end
        end
    end
    return list
end

-- A worn-gear slot: shows the piece, or its name while empty. Tapping it filters the bag.
local function slotCell(body, slot, item, x, y, rerender)
    local cell = tile(body, "Slot" .. slot, x, y, 58, 58, item and "1678C1" or "2A3350", 3, function()
        filter = filter ~= slot and slot or nil
        if filter and item then picked[tab] = item.key end
        bagScroll = 0
        rerender()
    end)
    if item then item.draw(cell, 5, 2, 48) else txt(cell, "Empty", slot, 3, 18, 52, 17, U.DIM) end
    U.outline(cell, filter == slot)
end

local function bag(body, list, x, y, columns, rows, rerender, openCraft)
    local shown = {}
    for _, item in list do
        if not filter or item.slot == filter then table.insert(shown, item) end
    end
    local w = columns * 52
    local head = tile(body, "BagHead", x, y, w - 2, 27, "gold", 3)
    txt(head, "Caption", filter and filter:upper() .. "  (tap the slot again for all)" or "INVENTORY", 6, 2, w - 14, 18)
    local grid = U.scroll(body, "Bag", x, y + 31, w + 4, rows * 52, false, 3)
    local cells = math.max(columns * rows, math.ceil(#shown / columns) * columns)
    grid.CanvasSize = UDim2.fromOffset(0, cells / columns * 52)
    local selected
    for _, item in shown do if item.key == picked[tab] then selected = item end end
    if not selected then
        for _, item in shown do if item.on then selected = item break end end
        selected = selected or shown[1]
    end
    for i = 1, cells do
        local cx, cy = (i - 1) % columns * 52 + 2, math.floor((i - 1) / columns) * 52 + 2
        local item = shown[i]
        if item then
            local cell = tile(grid, "Item" .. i, cx, cy, 47, 47, item.on and "1678C1" or item.color, 4, function()
                picked[tab] = item.key
                rerender()
            end)
            item.draw(cell, 3, 0, 41)
            if item.count > 1 then txt(cell, "Count", "x" .. item.count, 19, 27, 26, 15) end
            if item.on then icon(cell, "check", 29, -2, 18) end
            U.outline(cell, item == selected)
        else
            local empty = box(grid, "Empty" .. i, cx, cy, 47, 47, 3)
            empty.BackgroundTransparency, empty.BackgroundColor3 = .35, D.color("1B2236")
            Instance.new("UICorner", empty).CornerRadius = UDim.new(0, 9)
        end
    end
    if #shown == 0 then
        local note = txt(body, "BagEmpty", filter and "Nothing for this slot yet" or "Nothing to wear yet", x + 8, y + 58, w - 16, 24, "ice")
        note.ZIndex = 8
        local go = button(body, "OpenCraft", "Open Craft", x + w / 2 - 62, y + 90, 124, 38, "gold", openCraft)
        go.ZIndex = 8
    end
    grid.CanvasPosition = Vector2.new(0, bagScroll)
    grid:GetPropertyChangedSignal("CanvasPosition"):Connect(function() bagScroll = grid.CanvasPosition.Y end)
    return selected
end

local function infoBar(body, item, x, y, w, h, note)
    local card = tile(body, "Info", x, y, w, h, "dark", 3)
    if not item then
        txt(card, "Hint", "Beat bosses, craft gear, wear it here", 8, h / 2 - 14, w - 16, 20, "ice")
        return
    end
    txt(card, "Name", item.name, 9, 4, w - 112, 21, "FFF283", true)
    for i, line in item.lines do txt(card, "Line" .. i, line, 9, 8 + i * 18, w - 112, 17, U.GOOD, true) end
    if note then txt(card, "Note", note, 9, 8 + (#item.lines + 1) * 18, w - 112, 16, "ice", true) end
    button(card, "Wear", item.on and "Take off" or "Wear", w - 99, h / 2 - 24, 90, 42, item.on and "red" or "green", function() item.wear(not item.on) end)
end

local function find(list, slot)
    for _, item in list do if item.slot == slot and item.on then return item end end
    return nil
end

local function riderPage(body, p, rerender, net, openCraft)
    local list = items(p, nil, net)
    local left = tile(body, "Preview", 13, 46, 160, 256, "teal", 3)
    Gear.view(left, Figure.build(U.worn(p)), 3, 4, Vector2.new(154, 240), Vector3.new(-.34, .1, -1), 2.7)
    for i, slot in { "Helmet", "Armor", "Gloves", "Pants", "Boots", CHARM } do
        slotCell(body, slot, find(list, slot), 181 + (i - 1) % 2 * 62, 46 + math.floor((i - 1) / 2) * 63, rerender)
    end
    local set = Catalog.SetOrder[1]
    for _, other in Catalog.SetOrder do
        if Catalog.countWorn(U.worn(p), other) > Catalog.countWorn(U.worn(p), set) then set = other end
    end
    local on = Catalog.countWorn(U.worn(p), set)
    local active = Catalog.setBonus(set, on)
    local bonus = tile(body, "SetBonus", 181, 236, 120, 66, "dark", 3)
    txt(bonus, "Set", "Set  " .. on .. " / " .. #Catalog.RiderSlots, 5, 3, 110, 18, "FFF283")
    txt(bonus, "Pets", active and "Pets " .. U.bonusText(active)[1] or "No set bonus", 5, 21, 110, 17, active and U.GOOD or U.DIM)
    txt(bonus, "Luck", "Luck +" .. (p.Luck or 0) .. "%", 5, 39, 110, 17, "FFF681")
    local selected = bag(body, list, 311, 46, 5, 3, rerender, openCraft)
    infoBar(body, selected, 311, 236, 262, 66)
end

local function petPage(body, p, activeId, rerender, net, openCraft)
    local pet = U.pet(p, petChoice, activeId)
    if not pet then txt(body, "None", "Waiting for your starter pet...", 100, 140, 380, 34) return end
    petChoice = pet.Id
    local left = tile(body, "Preview", 13, 46, 160, 256, "teal", 3)
    local rig = ModelFactory.BuildAnimalRig("Dressed", pet.Species)
    ModelFactory.Mutate(rig, pet.Mutation)
    Gear.dress(rig, pet.Species, pet.Helm, pet.Saddle)
    ModelFactory.AnimateRig(rig, CFrame.new(), 0, 0, 0)
    Gear.view(left, rig.model, 3, 3, Vector2.new(154, 150), Vector3.new(-.8, .34, -1), 1.75)
    txt(left, "Name", U.petName(pet), 5, 153, 150, 22, "FFF283")
    for i, row in { { "HP", "HP", pet.MaxHP }, { "Damage", "Attack", pet.Damage }, { "Speed", "Speed", pet.Speed } } do
        local bonus = pet.Bonus and pet.Bonus[row[1]] or 0
        local y = 155 + i * 23
        txt(left, row[1], row[2], 9, y, 50, 19, "ice", true)
        txt(left, row[1] .. "Value", tostring(row[3]), 60, y, 44, 19)
        txt(left, row[1] .. "Bonus", bonus > 0 and "+" .. bonus .. "%" or "-", 106, y, 46, 19, bonus > 0 and U.GOOD or U.DIM)
    end

    -- Every pet in one strip, tap to choose who gets dressed.
    local strip = U.scroll(body, "PetList", 181, 44, 392, 62, true, 3)
    strip.CanvasSize = UDim2.fromOffset(#p.Pets * 56 + 4, 0)
    for i, other in p.Pets do
        local cell = tile(strip, "Pet" .. i, 3 + (i - 1) * 56, 3, 50, 50, other == pet and "1678C1" or "435D81", 4, function()
            petChoice = other.Id
            rerender()
        end)
        icon(cell, "Pet:" .. other.Species, 5, 1, 40, false, other.Mutation)
        if other.Helm or other.Saddle then icon(cell, "check", 33, -2, 17) end
        U.outline(cell, other == pet)
    end
    strip.CanvasPosition = Vector2.new(petScroll, 0)
    strip:GetPropertyChangedSignal("CanvasPosition"):Connect(function() petScroll = strip.CanvasPosition.X end)

    local list = items(p, pet, net)
    for i, slot in Catalog.PetSlots do slotCell(body, slot, find(list, slot), 181 + (i - 1) * 62, 113, rerender) end
    txt(body, "SlotHint", "Pick a pet above, then", 181, 178, 122, 17, "ice")
    txt(body, "SlotHint2", "wear a helm or saddle", 181, 195, 122, 17, "ice")
    local selected = bag(body, list, 311, 110, 5, 2, rerender, openCraft)
    local note
    if selected then
        local used = {}
        for _, other in p.Pets do if other[selected.slot] == selected.key then table.insert(used, U.petName(other)) end end
        note = #used > 0 and "On " .. table.concat(used, ", ") or nil
    end
    infoBar(body, selected, 181, 236, 392, 66, note)
end

-- activeId: the pet the HUD shows, preselected on the pet page.
function P.render(body, p, activeId, rerender, net, openCraft)
    U.tabs(body, { { "Rider", "You" }, { "Pet", "Pets" } }, tab, function(name)
        tab, filter, bagScroll = name, nil, 0
        rerender()
    end)
    txt(body, "Tip", tab == "Rider" and "Your set makes all your pets stronger" or "Helm: HP and attack.  Saddle: speed", 268, 11, 304, 21, "ice")
    if tab == "Pet" then petPage(body, p, activeId, rerender, net, openCraft) else riderPage(body, p, rerender, net, openCraft) end
end
return P
