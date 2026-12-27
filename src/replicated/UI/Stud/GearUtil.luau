-- Small helpers shared by the Craft, Equip and Boss windows.
local D = require(script.Parent:WaitForChild("Draw"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearCatalog"))
local Util = { GOOD = "82FF87", DIM = "8088A8" }

function Util.owned(p, id) return p.Gear and p.Gear.Owned[id] or 0 end
function Util.worn(p) return p.Gear and p.Gear.Worn or {} end
function Util.petName(pet)
    return (pet.Mutation and pet.Mutation .. " " or "") .. pet.Species:gsub("(%l)(%u)", "%1 %2")
end
-- { "+15% HP", "+15% attack" }
function Util.bonusText(bonus)
    local parts = {}
    for _, row in { { "HP", "HP" }, { "Damage", "attack" }, { "Speed", "speed" } } do
        if bonus and bonus[row[1]] then table.insert(parts, "+" .. bonus[row[1]] .. "% " .. row[2]) end
    end
    return parts
end
-- What a piece is good for, as short lines. Rider pieces work through their set.
function Util.effect(p, piece)
    if piece.For == "Pet" then return Util.bonusText(piece.Bonus) end
    local steps, lines = {}, {}
    for need in Catalog.Sets[piece.Set].Bonus do table.insert(steps, need) end
    table.sort(steps)
    for _, need in steps do
        table.insert(lines, need .. " worn: pets " .. Util.bonusText(Catalog.Sets[piece.Set].Bonus[need])[1])
    end
    return lines
end
-- The pet picked in a window, else the one the HUD shows.
function Util.pet(p, id, fallback)
    local found
    for _, pet in p.Pets do
        if pet.Id == id then return pet end
        if pet.Id == fallback then found = pet end
    end
    return found or p.Pets[1]
end
function Util.outline(f, on, color)
    local stroke = f:FindFirstChildOfClass("UIStroke")
    if stroke and on then stroke.Color, stroke.Thickness = D.color(color or "FFF16D"), 4 end
end
function Util.tabs(body, tabs, current, pick)
    for i, info in tabs do
        D.button(body, "Tab" .. info[1], info[2], 13 + (i - 1) * 124, 4, 118, 36, info[1] == current and "gold" or "515877", function() pick(info[1]) end)
    end
end
function Util.scroll(parent, name, x, y, w, h, horizontal, z)
    local list = Instance.new("ScrollingFrame")
    list.Name, list.Position, list.Size = name, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
    list.BackgroundTransparency, list.BorderSizePixel, list.ScrollBarThickness = 1, 0, 5
    list.ScrollingDirection = horizontal and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
    list.ZIndex = z or 4
    list.Parent = parent
    return list
end
return Util
