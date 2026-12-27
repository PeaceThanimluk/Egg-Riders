-- Lucky charms dropped by bosses. Only the server rolls them.
-- The player picks one to wear in the inventory; only that one gives luck.
local Charms = {}
local tiers = {
    { "Common", 5 }, { "Uncommon", 10 }, { "Rare", 20 }, { "Epic", 35 }, { "Legendary", 60 },
}
-- Chance is per eligible player per kill. Pool entries are {tier, weight out of 100}: tougher boss, better charms.
local drops = {
    { Chance = 65, Pool = { {1,70}, {2,25}, {3,5} } },
    { Chance = 85, Pool = { {2,45}, {3,35}, {4,16}, {5,4} } },
}

function Charms.setup(player)
    player.Charms, player.Luck = {}, 0
    for i, t in tiers do player.Charms[i] = { Rarity = t[1], Luck = t[2], Count = 0, Worn = 0 } end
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

-- roll(limit) is the world's own dice. loot (0..1) lowers the chance in private arenas.
function Charms.drop(player, stage, roll, loot)
    local info = drops[stage]
    if not info or roll(100) > info.Chance * (loot or 1) then return end
    local ticket = roll(100)
    for _, row in info.Pool do
        ticket -= row[2]
        if ticket <= 0 then
            Charms.give(player, row[1], stage)
            player.LastCharm.Arena = loot ~= nil
            return
        end
    end
end
return table.freeze(Charms)
