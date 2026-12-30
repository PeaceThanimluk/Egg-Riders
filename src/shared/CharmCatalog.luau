--!strict
-- Neck charms sold at the plaza Charm Shop, and the fixed Luck Bonus % each one grants.
-- Shared so the client can draw names, prices and Luck %. The server reads its own copy:
-- no price or Luck value is ever taken from a client.
-- Not the same as the boss-drop lucky charms in Data/CharmData. Those add Luck % to species and
-- mutation odds; a neck charm applies a fixed Luck Bonus multiplier (1 + Luck/100) to pet weight
-- and Gold+ mutation odds at every hatch.
export type Charm = { Id: string, Name: string, Rarity: string, Price: number, Luck: number }

local Catalog = {}

local function charm(id: string, name: string, rarity: string, price: number, luck: number): Charm
    return table.freeze({ Id = id, Name = name, Rarity = rarity, Price = price, Luck = luck }) :: Charm
end

-- Shop order. Price is in coins; Luck is a fixed bonus percentage (may exceed 100%).
Catalog.List = table.freeze({
    charm("LuckyAcorn", "Lucky Acorn", "Common", 50, 10),
    charm("CloverLeaf", "Clover Leaf", "Common", 350, 25),
    charm("LuckyBone", "Lucky Bone", "Uncommon", 600, 50),
    charm("HoneyComb", "Honeycomb", "Uncommon", 3000, 85),
    charm("SeaShell", "Sea Shell", "Rare", 5000, 130),
    charm("StormBolt", "Storm Bolt", "Rare", 15000, 180),
    charm("MoonCrescent", "Moon Crescent", "Epic", 27000, 240),
    charm("NovaStar", "Nova Star", "Epic", 80000, 290),
    charm("SunCrest", "Sun Crest", "Legendary", 250000, 320),
    charm("DragonSoul", "Dragon Soul", "Mythic", 800000, 350),
}) :: { Charm }

local byId: { [string]: Charm } = {}
for _, item in Catalog.List do byId[item.Id] = item end

function Catalog.get(id: string?): Charm?
    return if id then byId[id] else nil
end

-- Multiplier = 1 + (Luck / 100). Uncapped above 100%; missing/non-positive/invalid values return 1.0x.
function Catalog.multiplier(luck: number?): number
    if type(luck) ~= "number" or luck ~= luck or luck == math.huge or luck <= 0 then
        return 1
    end
    return 1 + luck / 100
end

return table.freeze(Catalog)
