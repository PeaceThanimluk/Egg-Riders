-- Craft window: rider set, pet gear and lucky charms in one place.
-- Drawn from the snapshot only. Every button is a request that the server checks again.
local D = require(script.Parent:WaitForChild("Draw"))
local UI = script.Parent.Parent
local Gear = require(UI:WaitForChild("GearModels"))
local CharmDrop = require(UI:WaitForChild("CharmDrop"))
local ModelFactory = require(UI:WaitForChild("ModelFactory"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearCatalog"))
local tile, txt, button, icon = D.tile, D.text, D.button, D.icon
local P = {}

local TABS = { { "Rider", "Rider set" }, { "Pet", "Pet gear" }, { "Charms", "Charms" } }
local tab, setIndex = "Rider", 1
local choice = { Rider = "Helmet", Pet = "Helm" } -- selected slot on each page
local petChoice, petScroll = nil, 0
local GOOD, DIM = "82FF87", "8088A8"

function P.openTab(name) tab = name end
local function currentSet() return Catalog.SetOrder[setIndex] end
local function owned(p, id) return p.Gear and p.Gear.Owned[id] or 0 end
local function worn(p) return p.Gear and p.Gear.Worn or {} end

local function chosenPet(p, fallback)
    local found
    for _, pet in p.Pets do
        if pet.Id == petChoice then return pet end
        if pet.Id == fallback then found = pet end
    end
    return found or p.Pets[1]
end
local function petName(pet)
    return (pet.Mutation and pet.Mutation .. " " or "") .. pet.Species:gsub("(%l)(%u)", "%1 %2")
end

-- Pieces that could be crafted for the first time right now. Shown as a badge on the menu button.
function P.ready(p)
    local count = 0
    for id, piece in Catalog.Pieces do
        if owned(p, id) == 0 and Catalog.canPay(p.Materials, piece.Cost) then count += 1 end
    end
    return count
end

-- The window is redrawn when this text changes.
function P.key(p, activeId)
    local keys = { "Craft", tab, setIndex, choice.Rider, choice.Pet, petChoice or activeId or "", p.Luck or 0 }
    local function add(value) table.insert(keys, tostring(value)) end
    for _, key in Catalog.MaterialOrder do add(p.Materials and p.Materials[key]) end
    for _, set in Catalog.SetOrder do
        for _, slots in { Catalog.RiderSlots, Catalog.PetSlots } do
            for _, slot in slots do add(owned(p, (Catalog.pieceFor(set, slot)))) end
        end
    end
    for _, slot in Catalog.RiderSlots do add(worn(p)[slot]) end
    if tab == "Pet" then
        for _, pet in p.Pets do
            add(table.concat({ pet.Id, pet.Level, pet.MaxHP, pet.Damage, pet.Speed, pet.Helm or "", pet.Saddle or "" }, ":"))
        end
    elseif tab == "Charms" then
        for _, c in p.Charms or {} do add(c.Count .. ":" .. c.Worn) end
    end
    return table.concat(keys, "/")
end

local function outline(f, on)
    local stroke = f:FindFirstChildOfClass("UIStroke")
    if stroke and on then stroke.Color, stroke.Thickness = D.color("FFF16D"), 4 end
end
local function bonusText(bonus)
    local parts = {}
    for _, row in { { "HP", "HP" }, { "Damage", "attack" }, { "Speed", "speed" } } do
        if bonus and bonus[row[1]] then table.insert(parts, "+" .. bonus[row[1]] .. "% " .. row[2]) end
    end
    return parts
end

-- Right-hand card shared by both gear pages: what the piece does, its recipe, and the buttons.
local function details(body, p, id, piece, pet, net)
    local card = tile(body, "Details", 349, 46, 224, 256, "dark", 3)
    txt(card, "Name", piece.Name, 8, 5, 206, 25, "FFF283")
    local picture = tile(card, "Picture", 8, 32, 84, 80, "teal", 3)
    Gear.view(picture, Gear.piece(id, pet and pet.Species or "Puppy"), 3, 1, 76)
    local count, y = owned(p, id), 33
    local function line(text, color)
        txt(card, "Line" .. y, text, 98, y, 118, 19, color)
        y += 20
    end
    if piece.For == "Rider" then
        local steps, on = {}, Catalog.countWorn(worn(p), piece.Set)
        for need in Catalog.Sets[piece.Set].Bonus do table.insert(steps, need) end
        table.sort(steps)
        line("All your pets:", "ice")
        for _, need in steps do
            line(need .. " worn  " .. bonusText(Catalog.Sets[piece.Set].Bonus[need])[1], on >= need and GOOD or DIM)
        end
        line(on .. " / " .. #Catalog.RiderSlots .. " worn", "white")
    else
        for _, text in bonusText(piece.Bonus) do line(text, GOOD) end
        line("Owned  x" .. count, "white")
        for _, other in p.Pets do
            if other[piece.Slot] == id and y < 95 then line("On " .. petName(other), "ice") end
        end
    end

    local i = 0
    for _, key in Catalog.MaterialOrder do
        local need = piece.Cost[key]
        if not need then continue end
        local have, info = p.Materials and p.Materials[key] or 0, Catalog.Materials[key]
        local cell = tile(card, key, 8 + i % 2 * 105, 119 + math.floor(i / 2) * 42, 102, 38, have >= need and "2F6B4A" or "4A3140", 3)
        Gear.view(cell, Gear.material(key), 2, 1, 31, nil, 2.9)
        txt(cell, "Part", info.Name, 34, 1, 65, 15, "white")
        txt(cell, "Count", have .. " / " .. need, 34, 15, 65, 18, have >= need and GOOD or "FF9770")
        i += 1
    end

    local can = Catalog.canPay(p.Materials, piece.Cost)
    local function action(name, label, x, w, color, callback)
        local b = button(card, name, label, x, 206, w, 43, color, function() if callback then callback() end end)
        b.Interactable = callback ~= nil
    end
    if count == 0 then
        action("Craft", can and "CRAFT!" or "Need more parts", 8, 207, can and "gold" or "64677A", can and function() net.CraftGear(id) end or nil)
    elseif piece.For == "Rider" then
        local on = worn(p)[piece.Slot] == id
        action("Wear", on and "Take off" or "Wear", 8, 207, on and "red" or "green", function() net.WearGear(id, not on) end)
    else
        local on = pet and pet[piece.Slot] == id
        action("Craft", "+1", 8, 58, can and "gold" or "64677A", can and function() net.CraftGear(id) end or nil)
        action("Wear", on and "Take off" or "Put on", 71, 144, on and "red" or "green", function() net.DressPet(pet.Id, id, not on) end)
    end
end

local function statusOf(p, id, piece, isOn)
    if isOn then return "Worn", GOOD, "1678C1" end
    if owned(p, id) > 0 then return "Owned", "white", "435D81" end
    if Catalog.canPay(p.Materials, piece.Cost) then return "Can craft!", "FFF16D", "3E8A4C" end
    return "Not crafted", DIM, "252C43"
end

local function riderPage(body, p, rerender, net, skin)
    local set = currentSet()
    local info = Catalog.Sets[set]
    local left = tile(body, "Preview", 13, 46, 152, 256, "teal", 3)
    Gear.view(left, Gear.mannequin(worn(p), skin), 3, 3, Vector2.new(146, 178), Vector3.new(-.34, .12, -1), 2.05)
    local on = Catalog.countWorn(worn(p), set)
    txt(left, "Set", info.Name .. "  " .. on .. "/" .. #Catalog.RiderSlots, 6, 182, 140, 20, "FFF283")
    local active = Catalog.setBonus(set, on)
    txt(left, "Bonus", active and "Pets " .. table.concat(bonusText(active), "  ") or "Wear 3 for a bonus", 6, 203, 140, 20, active and GOOD or "ice")
    if #Catalog.SetOrder > 1 then
        button(left, "NextSet", "Next set", 22, 224, 108, 27, "blue", function()
            setIndex = setIndex % #Catalog.SetOrder + 1
            rerender()
        end)
    end
    for i, slot in Catalog.RiderSlots do
        local id, piece = Catalog.pieceFor(set, slot)
        if not id then continue end
        local status, color, back = statusOf(p, id, piece, worn(p)[slot] == id)
        local row = tile(body, "Row" .. slot, 172, 46 + (i - 1) * 52, 170, 48, back, 3, function()
            choice.Rider = slot
            rerender()
        end)
        Gear.view(row, Gear.piece(id), 4, 1, 41)
        txt(row, "Slot", slot, 50, 3, 114, 21, "white", true)
        txt(row, "Status", status, 50, 23, 114, 18, color, true)
        outline(row, slot == choice.Rider)
    end
    local id, piece = Catalog.pieceFor(set, choice.Rider)
    if id then details(body, p, id, piece, nil, net) end
end

local function petPage(body, p, activeId, rerender, net)
    local pet = chosenPet(p, activeId)
    if not pet then txt(body, "Empty", "Waiting for your starter pet...", 100, 140, 380, 34) return end
    petChoice = pet.Id
    -- Left: every pet, tap to choose who gets dressed.
    local list = Instance.new("ScrollingFrame")
    list.Name, list.Position, list.Size = "PetList", UDim2.fromOffset(13, 46), UDim2.fromOffset(86, 256)
    list.BackgroundTransparency, list.BorderSizePixel, list.ScrollBarThickness = 1, 0, 5
    list.ScrollingDirection, list.ZIndex = Enum.ScrollingDirection.Y, 3
    list.CanvasSize = UDim2.fromOffset(0, #p.Pets * 72 + 4)
    list.Parent = body
    for i, other in p.Pets do
        local selected = other.Id == pet.Id
        local slot = tile(list, "Pet" .. i, 4, 4 + (i - 1) * 72, 70, 64, selected and "1678C1" or "435D81", 4, function()
            petChoice = other.Id
            rerender()
        end)
        icon(slot, "Pet:" .. other.Species, 11, 0, 48, false, other.Mutation)
        txt(slot, "Level", "Lv." .. other.Level, 2, 43, 66, 16)
        if other.Helm or other.Saddle then icon(slot, "check", 50, 0, 18) end
        outline(slot, selected)
    end
    list.CanvasPosition = Vector2.new(0, petScroll)
    list:GetPropertyChangedSignal("CanvasPosition"):Connect(function() petScroll = list.CanvasPosition.Y end)

    -- Middle: the chosen pet in its gear, with final stats.
    local mid = tile(body, "Preview", 105, 46, 160, 256, "teal", 3)
    local rig = ModelFactory.BuildAnimalRig("Dressed", pet.Species)
    ModelFactory.Mutate(rig, pet.Mutation)
    Gear.dress(rig, pet.Species, pet.Helm, pet.Saddle)
    ModelFactory.AnimateRig(rig, CFrame.new(), 0, 0, 0)
    Gear.view(mid, rig.model, 3, 3, Vector2.new(154, 148), Vector3.new(-.8, .34, -1), 1.75)
    txt(mid, "Name", petName(pet), 5, 153, 150, 22, "FFF283")
    for i, row in { { "HP", "HP", pet.MaxHP }, { "Damage", "Attack", pet.Damage }, { "Speed", "Speed", pet.Speed } } do
        local bonus = pet.Bonus and pet.Bonus[row[1]] or 0
        local y = 155 + i * 23
        txt(mid, row[1], row[2], 9, y, 50, 19, "ice", true)
        txt(mid, row[1] .. "Value", tostring(row[3]), 60, y, 44, 19)
        txt(mid, row[1] .. "Bonus", bonus > 0 and "+" .. bonus .. "%" or "-", 106, y, 46, 19, bonus > 0 and GOOD or DIM)
    end

    local set = currentSet()
    for i, slot in Catalog.PetSlots do
        local id, piece = Catalog.pieceFor(set, slot)
        if not id then continue end
        local status, color, back = statusOf(p, id, piece, pet[slot] == id)
        local card = tile(body, "Slot" .. slot, 271, 46 + (i - 1) * 131, 72, 125, back, 3, function()
            choice.Pet = slot
            rerender()
        end)
        txt(card, "Slot", slot, 2, 3, 68, 20)
        Gear.view(card, Gear.piece(id, pet.Species), 3, 26, 66)
        txt(card, "Status", status, 2, 95, 68, 18, color)
        outline(card, slot == choice.Pet)
    end
    local id, piece = Catalog.pieceFor(set, choice.Pet)
    if id then details(body, p, id, piece, pet, net) end
end

local function charmPicture(parent, rarity, x, y, size, isOwned)
    local m = CharmDrop.build(CharmDrop.Colors[rarity])
    m:PivotTo(CFrame.Angles(0, math.rad(-24), 0))
    local v = Gear.view(parent, m, x, y, size, Vector3.new(0, 0, 1), 2)
    v.LightDirection = Vector3.new(-1, -2, -2)
    if not isOwned then v.ImageColor3 = Color3.fromRGB(62, 64, 84) end
end
-- One charm is worn at a time. equip(0) takes it off.
local function charmPage(body, p, equip)
    local wearing
    for _, c in p.Charms or {} do if c.Worn > 0 then wearing = c end end
    local left = tile(body, "Wearing", 13, 46, 178, 256, "dark", 3)
    txt(left, "Caption", "WEARING", 8, 6, 160, 24, "FFF283")
    if wearing then
        charmPicture(left, wearing.Rarity, 29, 32, 118, true)
        txt(left, "Rarity", wearing.Rarity, 8, 150, 160, 26, CharmDrop.Colors[wearing.Rarity]:ToHex())
        txt(left, "Luck", "Luck +" .. wearing.Luck .. "%", 8, 176, 160, 24, "FFF681")
        button(left, "Remove", "Take off", 14, 205, 148, 40, "red", function() equip(0) end)
    else
        txt(left, "None", "No charm", 8, 92, 160, 30, "BFC4DB")
        txt(left, "Tip", "Pick one on the right", 8, 124, 160, 20, "ice")
    end
    for i = 1, 5 do
        local tier = 6 - i
        local c = (p.Charms or {})[tier]
        if c then
            local has, on = c.Count > 0, c.Worn > 0
            local row = tile(body, "Row" .. tier, 199, 46 + (i - 1) * 52, 374, 48, on and "1678C1" or has and "435D81" or "252C43", 3)
            charmPicture(row, c.Rarity, 5, 2, 40, has)
            txt(row, "Rarity", c.Rarity, 50, 10, 104, 24, has and CharmDrop.Colors[c.Rarity]:ToHex() or DIM, true)
            txt(row, "Luck", "Luck +" .. c.Luck .. "%", 156, 11, 86, 21, has and "FFF681" or DIM)
            txt(row, "Count", "x" .. c.Count, 244, 11, 36, 21)
            local b = button(row, "Wear", on and "Worn" or has and "Wear" or "None", 284, 4, 82, 37, on and "teal" or has and "green" or "64677A", function()
                if has and not on then equip(tier) end
            end)
            b.Interactable = has and not on
        end
    end
end

-- activeId: the pet the HUD shows, preselected on the pet page.
function P.render(body, p, activeId, rerender, net, skin)
    for i, info in TABS do
        button(body, "Tab" .. info[1], info[2], 13 + (i - 1) * 124, 4, 118, 36, info[1] == tab and "gold" or "515877", function()
            tab = info[1]
            rerender()
        end)
    end
    txt(body, "Tip", tab == "Charms" and "Wear one to hatch rarer pets" or string.format("Parts drop from the Stage %02d boss", Catalog.Sets[currentSet()].Stage), 388, 11, 186, 21, "ice")
    if tab == "Charms" then
        charmPage(body, p, net.EquipCharm)
    elseif tab == "Pet" then
        petPage(body, p, activeId, rerender, net)
    else
        riderPage(body, p, rerender, net, skin)
    end
end
-- Forget the pet picked last time, so the window opens on the active one.
function P.opened() petChoice, petScroll = nil, 0 end
return P
