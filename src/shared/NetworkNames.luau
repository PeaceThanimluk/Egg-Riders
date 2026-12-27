--!strict
-- v0.13.0 | ReplicatedStorage/Shared/Remotes (created by the server)
-- All times are seconds on Workspace:GetServerTimeNow(), distances in studs.
-- IDs are opaque. No Player, position, amount, damage or result supplied by clients.
-- Free Stage 01 Forest egg, per species before the independent mutation roll:
-- Common Puppy/Cat 27.5% each; Uncommon Bunny/Fox 14% each; Rare Wolf/Bear 6% each;
-- Epic GoldenLion/FrostWolf 2% each; Legendary BabyDragon/Phoenix 0.5% each.
-- SpeciesOdds is the inverse per-species probability. OriginStage=0 starter, 1 Forest, 2 unchanged.
-- OWNER REQUIREMENT: training strikes by itself every 0.75 s without clicks. Clicks only speed it up.
-- Training.Manual always true. Play one strike per fresh Rider.BiteAt towards BiteTarget.
-- PenIncome[i] includes mutation; align with PenPetIds, PenSpecies, PenDrops and PenMutations.
export type TrainingData = {
    Manual: boolean?, LastGain: number?, Started: number, Interval: number, Gain: number, Target: Vector3, Spot: Vector3,
}
-- WeightKg is set by the server once on spawn and retained across all transfers.
-- Final stats already include weight. Never multiply them again on the client.
export type PetData = {
    WeightKg: number, -- integer kg, 1 for starter and non-egg grants
    SellPrice: number, -- coins quoted by the server, 0 for starter; only sell idle pets in bag
    DevSample: boolean?, Mutation: string?, SpeciesOdds: number?, MutationOdds: number?, Odds: number?,
    Id: string, Species: string, Rarity: string, OriginStage: number, Level: number,
    XP: number, NextXP: number, Damage: number, HP: number, MaxHP: number, DropAt: Vector3?,
    Bonus: {HP: number, Damage: number, Speed: number}?, -- percent from gear, already inside MaxHP, Damage and Speed
    Helm: string?, Saddle: string?, -- worn piece ids, see Shared.GearCatalog
    Speed: number, Training: number, TrainingHits: number?, IncomePerSecond: number, InPen: boolean,
}
export type NestData = {
    PenId: string, Position: Vector3, DummyPosition: Vector3?, Status: "Empty" | "Incubating",
    EggId: string?, HatchAt: number?, Capacity: number?, DummyLevel: number?,
    Eggs: {{Id: string, WeightKg: number, HatchAt: number, Slot: number, Stage: number, Ready: boolean?}}?,
}
export type IndexEntry = {
    Species: string, Rarity: string, Stage: number, Income: number,
    Coins: number, Food: number, Unlocked: boolean, Claimed: boolean,
}
export type PlayerData = {
    PetIndex: {IndexEntry}, -- per species, remains unlocked after sale, current session
    UserId: number, PenId: string, Coins: number, Food: number,
    HouseCost: number?, DummyCost: number?, DummyGain: number?, NextGain: number?,
    SamplesGranted: boolean?, IsAdmin: boolean?,
    Training: TrainingData?, Pets: {PetData}, MountedPetId: string?, HeldPetId: string?, CarriedEggId: string?,
    Charms: {{Rarity: string, Luck: number, Count: number, Worn: number}}, Luck: number, -- percent, from the one worn charm (Worn = 1)
    LastCharm: {Id: number, Rarity: string, Luck: number, Stage: number, Arena: boolean?}?, -- newest drop, Id grows by one
    Materials: {[string]: number}, -- boss parts by GearCatalog key
    Gear: {Owned: {[string]: number}, Worn: {[string]: string}}, -- piece id -> copies, rider slot -> piece id
    LastLoot: {Id: number, Stage: number, Arena: boolean, Items: {{Key: string, Count: number}}}?, -- newest boss parts, Id grows by one
    BlockUntil: number?, -- server clock, guard is up until then
    Arena: {Stage: number, Level: string, Center: Vector3, Boss: BossData}?, -- private fight, nil outside
    StunUntil: number?, -- server clock, ignored after this deadline
    StagesCleared: number, -- bosses beaten so far, opens the gate behind each one
    BossDamage: {number}, BossDamagePercent: {number}, Nest: NestData, -- damage indexed by stage
}
export type BossData = {
    Stage: number, Round: number, Position: Vector3, HP: number, MaxHP: number,
    Status: "Alive" | "Defeated", CageOpen: boolean, RespawnAt: number?,
    FoodThresholdPercent: number,
    Path: {From: Vector3, To: Vector3, StartAt: number, EndAt: number}, -- body position, read with Shared.BossPath
    StrikeAt: number?, StrikeUserId: number?, -- wind-up start; the blow lands 0.55 s later
    Skill: {Kind: "Slam" | "Boulder", TargetId: number, Aim: Vector3, Radius: number,
        Center: Vector3, StartAt: number, ReleaseAt: number, HitAt: number}?,
}
export type EggData = {
    WeightKg: number, -- field, dropped and carried eggs
    Boss: boolean, -- true: caged until its boss is beaten, better odds. false: plain egg from a nest, free to take
    Id: string, Stage: number, Status: "Locked" | "Available" | "Carried" | "Dropped",
    Position: Vector3?, CarrierUserId: number?, PickupAt: number?,
}
export type Rider = {
    BiteAt: number?, BiteTarget: Vector3?, PenIncome: {number}?, FaintAt: number?, -- mounted pet ran out of HP
    HeldSpecies: string?, HeldMutation: string?, PenPetIds: {string}?, PenDrops: {any}?,
    Gear: {[string]: string}?, PenHelms: {string}?, PenSaddles: {string}?, -- "" = none, aligned with PenPetIds
    BlockUntil: number?, BlockedAt: number?, BlockPerfect: boolean?, -- BlockedAt: last boss hit taken on the guard
    MountHelm: string?, MountSaddle: string?, HeldHelm: string?, HeldSaddle: string?,
    UserId: number, PenId: string, Training: TrainingData?, MountMutation: string?, PenMutations: {string}?, MountSpecies: string?, PenSpecies: {string}, Nest: NestData,
}
export type Snapshot = {
    Version: string, Revision: number, ServerTime: number, Player: PlayerData,
    Bosses: {BossData}, Eggs: {EggData}, Riders: {Rider}, -- one boss per stage, only live eggs
}
export type Result = { Action: string, RequestId: string, Ok: boolean, Code: string, CoinsEarned: number?, FoodEarned: number? }
-- RequestId is a fresh 1..48 byte ASCII token [A-Za-z0-9_-] per command.
-- C2S RemoteEvents use positional arguments, not a payload table.
local C2S = table.freeze({
    AdminCommand = "AdminCommand", -- (requestId: string, op: string, arg: string, n: number) Config.DevUsers only, see Services.Admin
    MountPet = "MountPet",         -- (requestId: string, petId: string) own healthy unplaced pet
    DismountPet = "DismountPet", -- (requestId: string) no egg
    AttackBoss = "AttackBoss",   -- (requestId: string, stage: number, round: number) current round of an unlocked stage
    PickUpEgg = "PickUpEgg",     -- (requestId: string, eggId: string) available/dropped egg
    AttackCarrier = "AttackCarrier", -- (requestId: string, targetUserId: number, eggId: string)
    PlaceEgg = "PlaceEgg",       -- (requestId: string, eggId: string) inside own pen, never automatic
    FeedPet = "FeedPet",         -- (requestId: string, petId: string) spend one food
    TrainPet = "TrainPet",       -- (requestId: string, petId: string) alias for TrainManual
    TrainManual = "TrainManual", -- (requestId: string, petId: string) toggle riding session within 15 studs of own dummy
    StrikeDummy = "StrikeDummy", -- (requestId: string) optional extra click in session, min 0.45 s since the last strike
    HatchEgg = "HatchEgg", -- requestId, incubated boss egg ID
    UpgradeHouse = "UpgradeHouse", -- requestId, current capacity
    UpgradeDummy = "UpgradeDummy", -- requestId, current level
    EquipCharm = "EquipCharm", -- (requestId: string, tier: number) wear one owned charm, 0 takes it off
    CraftGear = "CraftGear", -- (requestId: string, pieceId: string) spend boss parts, a new rider piece fills an empty slot
    WearGear = "WearGear", -- (requestId: string, pieceId: string, on: boolean) rider piece on or off
    DressPet = "DressPet", -- (requestId: string, petId: string, pieceId: string, on: boolean) helm or saddle of one own pet
    Block = "Block", -- (requestId: string) raise the guard for about a second
    EnterArena = "EnterArena", -- (requestId: string, stage: number, level: "Easy" | "Normal" | "Hard") again after a win for a rematch
    LeaveArena = "LeaveArena", -- (requestId: string) back to where the player came from
    HoldPet = "HoldPet",         -- (requestId: string, petId: string) lift own pet; a penned pet needs the owner in the pen
    PlaceHeld = "PlaceHeld",     -- (requestId: string, x10: number, z10: number) put the held pet down at that point of own pen
    StowPet = "StowPet",         -- (requestId: string) held pet back to the bag
    ClaimIndex = "ClaimIndex", -- (requestId: string, species: string or "All") pays once, Result.CoinsEarned + FoodEarned
    SellPet = "SellPet", -- (requestId: string, petId: string) one owned bag pet; OK returns Result.CoinsEarned
    SetPetInPen = "SetPetInPen", -- (requestId: string, petId: string, placed: boolean)
})
local S2C = table.freeze({
    StateChanged = "StateChanged", -- (snapshot: Snapshot) per-recipient replacement
    ActionResult = "ActionResult", -- (result: Result) caller only, codes in MAP_PLAN.md
})
local NetworkNames = {
    Version = "0.13.0",
    FolderName = "Remotes", -- sibling of NetworkNames
    Events = table.freeze({ ClientToServer = C2S, ServerToClient = S2C }),
    Functions = table.freeze({
        ClientToServer = table.freeze({
            GetSnapshot = "GetSnapshot", -- () -> (Snapshot?, string?) error only on failure
        }),
    }),
}
export type Contract = typeof(NetworkNames)
return table.freeze(NetworkNames)
