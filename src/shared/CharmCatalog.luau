--!strict
-- Neck charms sold at the plaza Charm Shop, and the lucky dice each one carries.
-- Shared so the client can draw names, prices and dice. The server reads its own copy:
-- no price, die or result is ever taken from a client.
-- Not the same as the boss-drop lucky charms in Data/CharmData. Those add Luck % to species odds;
-- a neck charm rolls its dice at every hatch for a bigger pet and a better mutation.
export type DieKind = "White" | "Gold" | "Rainbow"
export type Die = { Min: number, Max: number }
export type Charm = { Id: string, Name: string, Rarity: string, Price: number, Dice: { DieKind } }

local Catalog = {}

-- A better die never shows its lowest faces.
Catalog.Dice = table.freeze({
    White = table.freeze({ Min = 1, Max = 6 }),
    Gold = table.freeze({ Min = 2, Max = 6 }),
    Rainbow = table.freeze({ Min = 4, Max = 6 }),
}) :: { [string]: Die }

local function charm(id: string, name: string, rarity: string, price: number, rainbow: number, gold: number, white: number): Charm
    local dice: { DieKind } = {}
    for _ = 1, rainbow do table.insert(dice, "Rainbow") end
    for _ = 1, gold do table.insert(dice, "Gold") end
    for _ = 1, white do table.insert(dice, "White") end
    return table.freeze({ Id = id, Name = name, Rarity = rarity, Price = price, Dice = table.freeze(dice) }) :: Charm
end

-- Shop order. Price is in coins; the last three numbers are rainbow, gold and white dice.
Catalog.List = table.freeze({
    charm("LuckyAcorn", "Lucky Acorn", "Common", 50, 0, 0, 1),
    charm("PawTag", "Paw Tag", "Common", 150, 0, 1, 0),
    charm("CatBell", "Cat Bell", "Common", 350, 0, 1, 1),
    charm("CloverLeaf", "Clover Leaf", "Common", 700, 0, 2, 0),
    charm("LuckyBone", "Lucky Bone", "Uncommon", 1500, 0, 2, 1),
    charm("SpeckledEgg", "Speckled Egg", "Uncommon", 3000, 0, 3, 0),
    charm("Horseshoe", "Horseshoe", "Uncommon", 6000, 0, 3, 1),
    charm("HoneyComb", "Honeycomb", "Uncommon", 12000, 0, 4, 0),
    charm("SeaShell", "Sea Shell", "Rare", 25000, 0, 4, 1),
    charm("FrostFlake", "Frost Flake", "Rare", 50000, 0, 5, 0),
    charm("StormBolt", "Storm Bolt", "Rare", 100000, 0, 5, 1),
    charm("MoonCrescent", "Moon Crescent", "Epic", 200000, 0, 6, 0),
    charm("MysticEye", "Mystic Eye", "Epic", 400000, 0, 6, 1),
    charm("NovaStar", "Nova Star", "Epic", 800000, 0, 7, 0),
    charm("GolemHeart", "Golem Heart", "Legendary", 1600000, 0, 7, 1),
    charm("SunCrest", "Sun Crest", "Legendary", 3200000, 0, 8, 0),
    charm("PhoenixPlume", "Phoenix Plume", "Legendary", 6500000, 1, 7, 0),
    charm("DragonSoul", "Dragon Soul", "Mythic", 13000000, 2, 6, 0),
}) :: { Charm }

local byId: { [string]: Charm } = {}
for _, item in Catalog.List do byId[item.Id] = item end

function Catalog.get(id: string?): Charm?
    return if id then byId[id] else nil
end

-- Luck is every die multiplied together: 6, 6 and 4 make x144.
function Catalog.luck(values: { number }): number
    local total = 1
    for _, value in values do total *= value end
    return total
end

-- What Luck does to a hatch. Both are 1 at Luck 1, so no charm means no change.
-- Weight grows with the square root (x4 Luck doubles the kg). Size, HP, damage and income
-- follow the kg through EggWeight, which already flattens out for very heavy pets.
function Catalog.weightBoost(luck: number): number
    return math.sqrt(math.max(1, luck))
end

-- Multiplies the Gold, Diamond and Rainbow odds: +0.5 for every full six on the dice.
function Catalog.mutationBoost(luck: number): number
    return 1 + .5 * math.log(math.max(1, luck), 6)
end

return table.freeze(Catalog)
