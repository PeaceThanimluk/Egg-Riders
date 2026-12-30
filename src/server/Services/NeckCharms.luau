-- Neck charms from the plaza Charm Shop. The server owns them, charges for them and computes their fixed Luck Bonus.
-- Independent of Services/Charms (boss drops, Luck %): a player can use one of each.
local Catalog = require(game:GetService("ReplicatedStorage").Shared.CharmCatalog)
local NeckCharms = {}

function NeckCharms.setup(player)
    player.NeckCharms, player.NeckCharm = {}, nil
end

-- A bought charm goes straight on the player's neck.
function NeckCharms.buy(player, id)
    local item = Catalog.get(id)
    if not item then return "BAD_REQUEST" end
    if table.find(player.NeckCharms, id) then return "ALREADY_OWNED" end
    if player.Coins < item.Price then return "NO_COINS" end
    player.Coins -= item.Price
    table.insert(player.NeckCharms, id)
    player.NeckCharm = id
    return "OK"
end

function NeckCharms.equip(player, id)
    if not Catalog.get(id) then return "BAD_REQUEST" end
    if not table.find(player.NeckCharms, id) then return "NO_CHARM" end
    if player.NeckCharm == id then return "UNCHANGED" end
    player.NeckCharm = id
    return "OK"
end

-- Fixed Luck Bonus percentage of the equipped neck charm (0 when unequipped or unknown/legacy).
function NeckCharms.getLuck(player): number
    local item = player and Catalog.get(player.NeckCharm)
    return item and item.Luck or 0
end

-- Luck multiplier = 1 + (Luck / 100), returning 1.0 when no valid charm is equipped.
function NeckCharms.getMultiplier(player): number
    return Catalog.multiplier(NeckCharms.getLuck(player))
end

return table.freeze(NeckCharms)
