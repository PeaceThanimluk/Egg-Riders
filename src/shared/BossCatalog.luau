-- Boss strength and arena difficulty, read by the server and by the Boss window.
local Catalog = {}
-- World bosses. HP is shared by everyone fighting, Hit is one normal blow, XP is split by damage.
Catalog.Stages = table.freeze({
    table.freeze({ Name = "Forest Golem", Species = "ForestGolem", HP = 900, Hit = 20, StrikeDelay = 1.35, XP = 120, Food = 2 }),
    table.freeze({ Name = "Frost Wolf", Species = "FrostWolf", HP = 3600, Hit = 44, StrikeDelay = 1.2, XP = 360, Food = 6 }),
})
-- Private arenas: HP and Power multiply the world boss, Loot multiplies its rewards.
-- Hard is the world boss itself with slightly poorer drops. No boss egg in any arena.
Catalog.LevelOrder = table.freeze({ "Easy", "Normal", "Hard" })
Catalog.Levels = table.freeze({
    Easy = table.freeze({ HP = .3, Power = .5, Loot = .3 }),
    Normal = table.freeze({ HP = .6, Power = .75, Loot = .55 }),
    Hard = table.freeze({ HP = 1, Power = 1, Loot = .85 }),
})
return table.freeze(Catalog)
