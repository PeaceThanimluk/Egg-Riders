-- Neck charms from the plaza Charm Shop. The server owns them, charges for them and rolls their dice.
-- Independent of Services/Charms (boss drops, Luck %): a player can use one of each.
local Catalog = require(game:GetService("ReplicatedStorage").Shared.CharmCatalog)
local NeckCharms = {}

function NeckCharms.setup(player)
    player.NeckCharms, player.NeckCharm, player.LastRoll = {}, nil, nil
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
    if not table.find(player.NeckCharms, id) then return "NO_CHARM" end
    if player.NeckCharm == id then return "UNCHANGED" end
    player.NeckCharm = id
    return "OK"
end

-- One throw of the worn charm's dice, nil without a charm.
-- roll(limit) is the world's own dice, 1..limit.
function NeckCharms.roll(player, roll)
    local item = Catalog.get(player.NeckCharm)
    if not item then return nil end
    local values = {}
    for i, kind in item.Dice do
        local die = Catalog.Dice[kind]
        values[i] = die.Min - 1 + roll(die.Max - die.Min + 1)
    end
    return { CharmId = item.Id, Values = values, Luck = Catalog.luck(values) }
end

return table.freeze(NeckCharms)
