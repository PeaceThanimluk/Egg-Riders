-- Craft window: boss parts in, gear out. Wearing it happens in the Equip window (EquipPanel).
-- Drawn from the snapshot only. Every button is a request that the server checks again.
local D = require(script.Parent:WaitForChild("Draw"))
local U = require(script.Parent:WaitForChild("GearUtil"))
local Gear = require(script.Parent.Parent:WaitForChild("GearModels"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearCatalog"))
local tile, txt, button = D.tile, D.text, D.button
local P = {}
local tab, setIndex = "Rider", 1
local choice = { Rider = "Helmet", Pet = "Helm" }

-- Pieces that could be crafted for the first time right now. Shown as a badge on the menu button.
function P.ready(p)
    local count = 0
    for id, piece in Catalog.Pieces do
        if U.owned(p, id) == 0 and Catalog.canPay(p.Materials, piece.Cost) then count += 1 end
    end
    return count
end

-- The window is redrawn when this text changes.
function P.key(p, species)
    local keys = { "Craft", tab, setIndex, choice.Rider, choice.Pet, species or "" }
    for _, key in Catalog.MaterialOrder do table.insert(keys, tostring(p.Materials and p.Materials[key])) end
    for _, set in Catalog.SetOrder do
        for _, slots in { Catalog.RiderSlots, Catalog.PetSlots } do
            for _, slot in slots do table.insert(keys, tostring(U.owned(p, (Catalog.pieceFor(set, slot))))) end
        end
    end
    return table.concat(keys, "/")
end

local function recipe(body, p, id, piece, species, net, equip)
    local card = tile(body, "Details", 349, 46, 224, 256, "dark", 3)
    txt(card, "Name", piece.Name, 8, 5, 206, 25, "FFF283")
    local picture = tile(card, "Picture", 8, 32, 84, 80, "teal", 3)
    Gear.view(picture, Gear.piece(id, species), 3, 1, 76)
    local y = 34
    local function line(text, color)
        txt(card, "Line" .. y, text, 97, y, 120, 18, color)
        y += 20
    end
    for _, text in U.effect(p, piece) do line(text, U.GOOD) end
    local count = U.owned(p, id)
    line(count > 0 and "You have " .. count or "Not crafted yet", count > 0 and "white" or U.DIM)

    local i = 0
    for _, key in Catalog.MaterialOrder do
        local need = piece.Cost[key]
        if not need then continue end
        local have, info = p.Materials and p.Materials[key] or 0, Catalog.Materials[key]
        local cell = tile(card, key, 8 + i % 2 * 105, 119 + math.floor(i / 2) * 42, 102, 38, have >= need and "2F6B4A" or "4A3140", 3)
        Gear.view(cell, Gear.material(key), 2, 1, 31, nil, 2.9)
        txt(cell, "Part", info.Name, 34, 1, 65, 15, "white")
        txt(cell, "Count", have .. " / " .. need, 34, 15, 65, 18, have >= need and U.GOOD or "FF9770")
        i += 1
    end

    local can = Catalog.canPay(p.Materials, piece.Cost)
    local function action(name, label, x, w, color, callback)
        local b = button(card, name, label, x, 206, w, 43, color, function() if callback then callback() end end)
        b.Interactable = callback ~= nil
    end
    local craft = can and function() net.CraftGear(id) end or nil
    if count == 0 then
        action("Craft", can and "CRAFT!" or "Need more parts", 8, 207, can and "gold" or "64677A", craft)
    elseif piece.For == "Rider" then
        action("Equip", "Go wear it", 8, 207, "green", function() equip("Rider") end)
    else
        action("Craft", can and "Craft 1 more" or "Need parts", 8, 110, can and "gold" or "64677A", craft)
        action("Equip", "Go wear it", 122, 93, "green", function() equip("Pet") end)
    end
end

-- species: the active pet, so pet pieces are shown in its shape. equip(page) opens the other window.
function P.render(body, p, species, rerender, net, equip)
    species = species or "Fox"
    U.tabs(body, { { "Rider", "For you" }, { "Pet", "For pets" } }, tab, function(name) tab = name rerender() end)
    local set = Catalog.SetOrder[setIndex]
    local info = Catalog.Sets[set]
    txt(body, "Tip", string.format("%s parts drop from the Stage %02d boss", info.Name, info.Stage), 268, 11, 304, 21, "ice")

    local bag = tile(body, "Parts", 13, 46, 152, 256, "dark", 3)
    txt(bag, "Caption", "BOSS PARTS", 6, 5, 138, 23, "FFF283")
    for i, key in Catalog.MaterialOrder do
        local row = tile(bag, key, 7, 31 + (i - 1) * 46, 136, 42, "435D81", 3)
        Gear.view(row, Gear.material(key), 3, 1, 35, nil, 2.7)
        txt(row, "Part", Catalog.Materials[key].Name, 41, 2, 91, 16, "white", true)
        txt(row, "Count", "x" .. (p.Materials and p.Materials[key] or 0), 41, 17, 91, 19, "FFF681", true)
    end
    if #Catalog.SetOrder > 1 then
        button(bag, "NextSet", "Next set", 22, 220, 108, 28, "blue", function()
            setIndex = setIndex % #Catalog.SetOrder + 1
            rerender()
        end)
    end

    local slots = tab == "Rider" and Catalog.RiderSlots or Catalog.PetSlots
    for i, slot in slots do
        local id, piece = Catalog.pieceFor(set, slot)
        if not id then continue end
        local count, can = U.owned(p, id), Catalog.canPay(p.Materials, piece.Cost)
        local status, color, back = "Need parts", U.DIM, "252C43"
        if count > 0 then status, color, back = piece.For == "Pet" and "Crafted x" .. count or "Crafted", U.GOOD, "435D81"
        elseif can then status, color, back = "Can craft!", "FFF16D", "3E8A4C" end
        local row = tile(body, "Row" .. slot, 172, 46 + (i - 1) * 52, 170, 48, back, 3, function()
            choice[tab] = slot
            rerender()
        end)
        Gear.view(row, Gear.piece(id, species), 4, 1, 41)
        txt(row, "Slot", piece.For == "Pet" and "Pet " .. slot:lower() or slot, 50, 3, 114, 21, "white", true)
        txt(row, "Status", status, 50, 23, 114, 18, color, true)
        U.outline(row, slot == choice[tab])
    end
    local id, piece = Catalog.pieceFor(set, choice[tab])
    if id then recipe(body, p, id, piece, species, net, equip) end
end
return P
