-- Lucky charms dropped by bosses. Only the server rolls them.
-- The player picks one to wear in the inventory; only that one gives luck.
local CharmData = require(script.Parent.Parent.Data.CharmData)
local Charms = {}
local tiers = CharmData.Tiers
local tierOrder = CharmData.TierOrder
local drops = CharmData.Drops

function Charms.setup(player)
    player.Charms, player.Luck = {}, 0
    for i, rarity in tierOrder do
        player.Charms[i] = { Rarity = rarity, Luck = tiers[rarity].Luck, Count = 0, Worn = 0 }
    end
end

function Charms.give(player, tier, stage)
    local item = player.Charms[tier]
    item.Count += 1
    player.LastCharm = { Id = (player.LastCharm and player.LastCharm.Id or 0) + 1, Rarity = item.Rarity, Luck = item.Luck, Stage = stage }
end

-- tier 0 takes the charm off.
function Charms.wear(player, tier)
    local item = player.Charms[tier]
    if tier ~= 0 and (not item or item.Count < 1) then return "NO_CHARM" end
    for i, c in player.Charms do c.Worn = i == tier and 1 or 0 end
    player.Luck = item and item.Luck or 0
    return "OK"
end

-- roll(limit) is the world's own dice.
function Charms.drop(player, stage, roll)
    local info = drops[stage]
    if not info or roll(CharmData.RollMax) > info.Chance then return end
    local ticket = roll(CharmData.RollMax)
    for _, rarity in info.PoolOrder do
        ticket -= info.Pool[rarity]
        if ticket <= 0 then
            Charms.give(player, tiers[rarity].Tier, stage)
            return
        end
    end
end
return table.freeze(Charms)
