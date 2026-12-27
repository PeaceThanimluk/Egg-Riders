--!strict
-- v0.14.0 | ReplicatedStorage/Shared/Remotes (created by the server)
-- All times are seconds on Workspace:GetServerTimeNow(), distances in studs.
-- IDs are opaque. No Player, position, amount, damage or result supplied by clients.
-- Free Forest drops per site: MeadowEgg 52%, FrostwoodEgg 43%, DragonEgg 3%, PhoenixEgg 2%.
-- Meadow: Puppy/Bunny/Bear/GoldenLion 55/28/13/4. Frostwood: Cat/Fox/Wolf/FrostWolf same.
-- Dragon: BabyDragon only. Phoenix: Phoenix only. Desert: DuneEgg 60%, OasisEgg 35%, SolarEgg 5%.
-- Dune: SunFox/SandJackal/DuneScorpion 70/25/5. Oasis: DawnStag/OasisCobra/SunScarab 70/25/5.
-- Solar: SolarFalcon only. Untyped Stage 2 saves keep SunFox/DawnStag/FrostFang 70/25/5.
-- Base inverse odds (before Luck): Odds = EggOdds * SpeciesOdds (conditional) * MutationOdds.
-- Missing factors count as 1. None=nil 57.5%, Silver 30%, Gold 10%, Diamond 2%, Rainbow 0.5%.
-- Luck increases Gold and above at the expense of None. Speed is unchanged.
-- AdminCommand(requestId, "egg", eggType or "-", stage). "-" rolls normally. Named eggs must match the stage.
-- OWNER REQUIREMENT: training strikes by itself every 0.75 s without clicks. Clicks only speed it up.
-- Training.Manual always true. Play one strike per fresh Rider.BiteAt towards BiteTarget.
-- PenIncome[i] includes mutation; align with PenPetIds, PenSpecies, PenDrops and PenMutations.
export type TrainingData = {
    Manual: boolean?, LastGain: number?, Started: number, Interval: number, Gain: number, Target: Vector3, Spot: Vector3,
}
-- WeightKg is rolled once on spawn and retained across transfers. New eggs start at 10 kg.
-- For integer k >= 10, P(WeightKg >= k) = 15/(k+5). Saved eggs may still have 1-9 kg.
-- Use the supplied kg even when below EggWeight.MinKg. No change to speed or mutation odds.
-- Visual factors are server-derived. BaseDiameter is the desired largest horizontal span in studs.
-- ShellFraction is the share of the safe envelope, already included in EggWeight.scale(kg, originalBounds).
-- PetScale multiplies the model's original scale, before context-specific sizing such as a held miniature.
-- Final stats already include weight. Never multiply them again on the client.
export type EggType = "MeadowEgg" | "FrostwoodEgg" | "DragonEgg" | "PhoenixEgg"
    | "DuneEgg" | "OasisEgg" | "SolarEgg"
export type PetData = {
    PetScale: number, -- 1 at 1 kg, approaches 2.25
    EggType: EggType?, EggOdds: number?,
    WeightKg: number, -- integer kg, 1 for starter and non-egg grants
    SellPrice: number, -- coins quoted by the server, 0 for starter; only sell idle pets in bag
    DevSample: boolean?, Mutation: string?, SpeciesOdds: number?, MutationOdds: number?, Odds: number?,
    Id: string, Species: string, Rarity: string, OriginStage: number, Level: number,
    XP: number, NextXP: number, Damage: number, HP: number, MaxHP: number, DropAt: Vector3?,
    Speed: number, Training: number, TrainingHits: number?, IncomePerSecond: number, InPen: boolean,
}
-- Shared by Player.Nest and Riders[i].Nest. Slot is the home slot, independent of SlotIndex.
export type NestEgg = {
    ShellFraction: number, BaseDiameter: number,
    Id: string, WeightKg: number, EggType: EggType?, EggOdds: number?,
    HatchAt: number, Slot: number, Stage: number, Ready: boolean?,
}
export type NestData = {
    PenId: string, Position: Vector3, DummyPosition: Vector3?, Status: "Empty" | "Incubating",
    EggId: string?, HatchAt: number?, Capacity: number?, DummyLevel: number?,
    Eggs: {NestEgg}?,
}
export type IndexEntry = {
    LegacyOnly: boolean?, -- exclude from current completion totals; still claimable if owned
    Species: string, Rarity: string, Stage: number, Income: number,
    Coins: number, Food: number, Unlocked: boolean, Claimed: boolean,
}
export type TutorialOption = {
    Species: string, DisplayName: string, Rarity: string, Speed: number,
    HP: number, ATK: number, Money: number,
}
export type TutorialState = {
    Active: boolean, Completed: boolean, CurrentStepId: string?,
    Title: string?, Description: string?, StarterOptions: {TutorialOption}?,
}
export type PlayerData = {
    Tutorial: TutorialState?,
    PetIndex: {IndexEntry}, -- per species, remains unlocked after sale, current session
    UserId: number, PenId: string, Coins: number, Food: number,
    HouseCost: number?, DummyCost: number?, DummyGain: number?, NextGain: number?,
    SamplesGranted: boolean?, IsAdmin: boolean?,
    Training: TrainingData?, Pets: {PetData}, MountedPetId: string?, HeldPetId: string?, CarriedEggId: string?,
    Charms: {{Rarity: string, Luck: number, Count: number, Worn: number}}, Luck: number, -- percent, from the one worn charm (Worn = 1)
    LastCharm: {Id: number, Rarity: string, Luck: number, Stage: number}?, -- newest drop, Id grows by one
    StagesCleared: number, -- personal gate state. Show Gate_02 open at >= 2 (10% damage on Anubis defeat).
    BossDamage: {number}, BossDamagePercent: {number}, Nest: NestData, -- damage indexed by stage
}
-- Animate each (Stage, Round, StrikeAt) once. Use Path for the body, not Position.
-- StrikeAt and StrikeImpactAt are absolute server times. StrikeReach is the radius in studs.
-- DesertAnubis: aim StaffSlam at StrikeUserId. SandCleave hits around the boss, not around that user.
-- Skip expired wind-ups. A cleared strike on defeat cancels pending effects.
export type BossData = {
    BossId: "ForestGolem" | "DesertAnubis", DisplayName: string,
    Stage: number, Round: number, Position: Vector3, HP: number, MaxHP: number,
    Status: "Alive" | "Defeated", CageOpen: boolean, RespawnAt: number?,
    FoodThresholdPercent: number,
    Path: {From: Vector3, To: Vector3, StartAt: number, EndAt: number}, -- body position, read with Shared.BossPath
    StrikeAt: number?, StrikeUserId: number?, StrikeImpactAt: number?, StrikeReach: number?,
    StrikeSkill: ("BasicAttack" | "GroundSmash" | "HeavyStrike" | "StaffSlam" | "SandCleave")?,
}
-- Desert requires StagesCleared >= 1 for Available pickups. Untyped older nest eggs stay untyped.
-- Key visuals by Id. Forest and Desert SlotIndex 1..6 is the source site. Position is absent while carried.
export type EggData = {
    ShellFraction: number, BaseDiameter: number, -- draw base only at its site, never under the carrier
    SlotIndex: number?, EggType: EggType?, EggOdds: number?,
    WeightKg: number, -- field, dropped and carried eggs
    Id: string, Stage: number, Status: "Locked" | "Available" | "Carried" | "Dropped",
    Position: Vector3?, CarrierUserId: number?, PickupAt: number?,
}
export type Rider = {
    MountHP: number?, MountMaxHP: number?, PenRarities: {string}?, PenWeights: {number}?,
    MountWeightKg: number?, MountScale: number?, HeldWeightKg: number?, HeldScale: number?,
    PenWeightKg: {number}, PenScales: {number}, -- same indices as PenPetIds, including duplicates of a species
    BiteAt: number?, BiteTarget: Vector3?, PenIncome: {number}?, FaintAt: number?, -- mounted pet ran out of HP
    HeldSpecies: string?, HeldMutation: string?, PenPetIds: {string}?, PenDrops: {any}?,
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
    ChooseStarterPet = "ChooseStarterPet", -- (requestId: string, species: string) one protected tutorial pet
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
    Version = "0.14.0",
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
