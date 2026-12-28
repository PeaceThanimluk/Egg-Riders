-- Central Stage-based PetData registry (CoreSystems.Data.PetData).
-- Aggregates static SpeciesData and Stage modules, validates static integrity,
-- and exposes a read-only deep-frozen configuration API. No gameplay logic.
local SpeciesData = require(script:WaitForChild("SpeciesData"))
local StagesFolder = script:WaitForChild("Stages")

local Stage0 = require(StagesFolder:WaitForChild("Stage0"))
local Stage1 = require(StagesFolder:WaitForChild("Stage1"))
local Stage2 = require(StagesFolder:WaitForChild("Stage2"))

local function assertDeepFrozen(value, path)
    if type(value) ~= "table" then return end
    assert(table.isfrozen(value), "Unfrozen static data table: " .. path)
    for k, v in value do
        assertDeepFrozen(v, path .. "." .. tostring(k))
    end
end

local function deepFreeze(tbl)
    for _, v in tbl do
        if type(v) == "table" and not table.isfrozen(v) then
            deepFreeze(v)
        end
    end
    return if table.isfrozen(tbl) then tbl else table.freeze(tbl)
end

local function countKeys(dict)
    local n = 0
    for _ in dict do
        n += 1
    end
    return n
end

local function validatePool(pool, stageId, poolLabel, expectedTotal, stageSpeciesSet)
    assert(type(pool) == "table", "Missing pool config: " .. poolLabel)
    assert(type(pool.SpeciesOrder) == "table" and #pool.SpeciesOrder > 0, "Empty SpeciesOrder: " .. poolLabel)
    assert(type(pool.SpeciesWeights) == "table", "Missing SpeciesWeights: " .. poolLabel)

    local seen = {}
    local weightSum = 0
    for _, speciesName in pool.SpeciesOrder do
        assert(not seen[speciesName], "Duplicate species in pool " .. poolLabel .. ": " .. tostring(speciesName))
        seen[speciesName] = true
        assert(SpeciesData.Species[speciesName] ~= nil, "Pool " .. poolLabel .. " references unknown species: " .. tostring(speciesName))
        assert(stageSpeciesSet[speciesName] == true, "Pool " .. poolLabel .. " species not assigned to stage " .. tostring(stageId) .. ": " .. tostring(speciesName))
        local w = pool.SpeciesWeights[speciesName]
        assert(type(w) == "number" and w > 0 and w % 1 == 0, "Invalid species weight in " .. poolLabel .. ": " .. tostring(speciesName))
        weightSum += w
    end

    assert(countKeys(pool.SpeciesWeights) == #pool.SpeciesOrder, "SpeciesWeights keys do not match SpeciesOrder in " .. poolLabel)
    assert(weightSum == expectedTotal, "Species weight total mismatch in " .. poolLabel .. ": expected " .. tostring(expectedTotal) .. ", got " .. tostring(weightSum))
end

-- Verify all source static modules are deep-frozen before aggregation.
assertDeepFrozen(SpeciesData, "SpeciesData")
assertDeepFrozen(Stage0, "Stage0")
assertDeepFrozen(Stage1, "Stage1")
assertDeepFrozen(Stage2, "Stage2")

-- StageOrder preserves numeric progression; CatalogStageOrder preserves exact legacy PetIndex order (1..14).
local StageOrder = table.freeze({ 0, 1, 2 })
local CatalogStageOrder = table.freeze({ 0, 2, 1 })
local Stages = table.freeze({
    [0] = Stage0,
    [1] = Stage1,
    [2] = Stage2,
})

local SpeciesStage = {}
local EggStage = {}
local EggWeights = {}
local SpeciesSource = {}

-- Validate every Stage module and build deterministic lookup tables.
for _, stageId in StageOrder do
    local stageCfg = Stages[stageId]
    assert(type(stageCfg) == "table" and stageCfg.Stage == stageId, "Invalid stage config for stage " .. tostring(stageId))
    assert(type(stageCfg.SpeciesOrder) == "table" and #stageCfg.SpeciesOrder > 0, "Stage missing SpeciesOrder: " .. tostring(stageId))

    local stageSpeciesSet = {}
    for _, speciesName in stageCfg.SpeciesOrder do
        assert(SpeciesData.Species[speciesName] ~= nil, "Stage " .. tostring(stageId) .. " references unknown species: " .. tostring(speciesName))
        assert(SpeciesStage[speciesName] == nil, "Duplicate stage assignment for species: " .. tostring(speciesName))
        SpeciesStage[speciesName] = stageId
        stageSpeciesSet[speciesName] = true
    end

    local mode = stageCfg.EggMode
    if mode == "None" then
        assert(#stageCfg.EggOrder == 0 and countKeys(stageCfg.Eggs) == 0, "Stage " .. tostring(stageId) .. " EggMode=None must not define eggs")
        assert(stageCfg.DirectPool == nil, "Stage " .. tostring(stageId) .. " EggMode=None must not define DirectPool")
        assert(type(stageCfg.DefaultStarterSpecies) == "string" and stageSpeciesSet[stageCfg.DefaultStarterSpecies], "Stage 0 DefaultStarterSpecies must belong to Stage 0")
    elseif mode == "Typed" then
        assert(#stageCfg.EggOrder > 0, "Typed stage missing EggOrder: " .. tostring(stageId))
        assert(countKeys(stageCfg.Eggs) == #stageCfg.EggOrder, "Stage " .. tostring(stageId) .. " Eggs keys do not match EggOrder")
        assert(stageCfg.DirectPool == nil, "Typed stage must not define DirectPool: " .. tostring(stageId))

        local seenEggs = {}
        local eggWeightSum = 0
        local coveredSpecies = {}
        for _, eggType in stageCfg.EggOrder do
            assert(not seenEggs[eggType], "Duplicate egg type in EggOrder: " .. tostring(eggType))
            seenEggs[eggType] = true
            assert(EggStage[eggType] == nil, "Egg type assigned to multiple stages: " .. tostring(eggType))

            local eggCfg = stageCfg.Eggs[eggType]
            assert(type(eggCfg) == "table", "Missing egg config: " .. tostring(eggType))
            assert(type(eggCfg.Weight) == "number" and eggCfg.Weight > 0 and eggCfg.Weight % 1 == 0, "Invalid egg weight: " .. tostring(eggType))
            eggWeightSum += eggCfg.Weight

            validatePool(eggCfg, stageId, "Stage" .. tostring(stageId) .. "." .. eggType, stageCfg.SpeciesWeightTotal, stageSpeciesSet)

            EggStage[eggType] = stageId
            EggWeights[eggType] = eggCfg.Weight
            for _, speciesName in eggCfg.SpeciesOrder do
                coveredSpecies[speciesName] = true
                if SpeciesSource[speciesName] == nil then
                    SpeciesSource[speciesName] = table.freeze({
                        Stage = stageId,
                        EggType = eggType,
                        Pool = eggCfg,
                    })
                end
            end
        end

        assert(eggWeightSum == stageCfg.EggWeightTotal, "Stage " .. tostring(stageId) .. " egg weight total mismatch: expected " .. tostring(stageCfg.EggWeightTotal) .. ", got " .. tostring(eggWeightSum))
        if stageCfg.DefaultEggType ~= nil then
            assert(stageCfg.Eggs[stageCfg.DefaultEggType] ~= nil, "Stage " .. tostring(stageId) .. " DefaultEggType not in Eggs: " .. tostring(stageCfg.DefaultEggType))
        end
        for _, speciesName in stageCfg.SpeciesOrder do
            assert(coveredSpecies[speciesName], "Stage " .. tostring(stageId) .. " species missing from all egg pools: " .. tostring(speciesName))
        end
    elseif mode == "Direct" then
        assert(#stageCfg.EggOrder == 0 and countKeys(stageCfg.Eggs) == 0, "Direct stage " .. tostring(stageId) .. " must not define typed eggs")
        assert(stageCfg.DefaultEggType == nil, "Direct stage " .. tostring(stageId) .. " must not define DefaultEggType")
        validatePool(stageCfg.DirectPool, stageId, "Stage" .. tostring(stageId) .. ".DirectPool", stageCfg.SpeciesWeightTotal, stageSpeciesSet)
        local coveredSpecies = {}
        for _, speciesName in stageCfg.DirectPool.SpeciesOrder do
            coveredSpecies[speciesName] = true
            SpeciesSource[speciesName] = table.freeze({
                Stage = stageId,
                EggType = nil,
                Pool = stageCfg.DirectPool,
            })
        end
        for _, speciesName in stageCfg.SpeciesOrder do
            assert(coveredSpecies[speciesName], "Stage " .. tostring(stageId) .. " species missing from DirectPool: " .. tostring(speciesName))
        end
    else
        error("Unsupported EggMode in stage " .. tostring(stageId) .. ": " .. tostring(mode))
    end
end

-- Explicitly verify Stage 2 stays direct/untyped as required.
assert(Stage2.EggMode == "Direct" and #Stage2.EggOrder == 0 and countKeys(Stage2.Eggs) == 0, "Stage 2 must remain direct/untyped")

-- Verify every species in SpeciesData belongs to exactly one Stage.
for speciesName in SpeciesData.Species do
    assert(SpeciesStage[speciesName] ~= nil, "SpeciesData species not assigned to any stage: " .. tostring(speciesName))
end

-- Build exact PetIndex catalog ordering (Fennec, SunFox..FrostFang, Puppy..Phoenix).
local SpeciesOrder = {}
for _, stageId in CatalogStageOrder do
    for _, speciesName in Stages[stageId].SpeciesOrder do
        table.insert(SpeciesOrder, speciesName)
    end
end
assert(#SpeciesOrder == countKeys(SpeciesData.Species), "SpeciesOrder length does not match SpeciesData.Species count")

-- Derived legacy-compatible views built from Stage modules (zero duplicated values).
local ForestWeights = {}
local PoolOrder = {}
local Pools = {}

for _, eggType in Stage1.EggOrder do
    local eggCfg = Stage1.Eggs[eggType]
    ForestWeights[eggType] = eggCfg.Weight
    PoolOrder[eggType] = eggCfg.SpeciesOrder
    Pools[eggType] = eggCfg.SpeciesWeights
end
PoolOrder[2] = Stage2.DirectPool.SpeciesOrder
Pools[2] = Stage2.DirectPool.SpeciesWeights

table.freeze(SpeciesStage)
table.freeze(EggStage)
table.freeze(EggWeights)
table.freeze(SpeciesSource)
table.freeze(SpeciesOrder)
table.freeze(ForestWeights)
table.freeze(PoolOrder)
table.freeze(Pools)

local PetData = {
    -- Central species & global tables (exact legacy keys preserved)
    SpeciesOrder = SpeciesOrder,
    Species = SpeciesData.Species,
    SpeciesStage = SpeciesStage,
    VariantOrder = SpeciesData.VariantOrder,
    Variants = SpeciesData.Variants,
    Rewards = SpeciesData.Rewards,
    MutationTicket = SpeciesData.MutationTicket,
    Samples = SpeciesData.Samples,

    -- Stage Registry tables
    StageOrder = StageOrder,
    CatalogStageOrder = CatalogStageOrder,
    Stages = Stages,
    EggStage = EggStage,
    EggWeights = EggWeights,

    -- Derived Stage 1 / Stage 2 compatibility tables (zero duplication)
    ForestOrder = Stage1.EggOrder,
    ForestWeights = ForestWeights,
    PoolOrder = PoolOrder,
    Pools = Pools,
}

function PetData.getStage(stageId)
    return Stages[stageId]
end

function PetData.getSpecies(speciesName)
    return SpeciesData.Species[speciesName]
end

function PetData.getStageForSpecies(speciesName)
    return SpeciesStage[speciesName]
end

function PetData.getStageSpeciesOrder(stageId)
    local stageCfg = Stages[stageId]
    return stageCfg and stageCfg.SpeciesOrder or nil
end

function PetData.getStageEggOrder(stageId)
    local stageCfg = Stages[stageId]
    return stageCfg and stageCfg.EggOrder or nil
end

function PetData.getStageForEgg(eggType)
    return EggStage[eggType]
end

function PetData.getEggWeight(eggType)
    local weight = EggWeights[eggType]
    if not weight then return nil, nil end
    local stageCfg = Stages[EggStage[eggType]]
    return weight, stageCfg.EggWeightTotal
end

function PetData.getEggConfig(stageId, eggType)
    local stageCfg = Stages[stageId]
    if not stageCfg then return nil, nil end
    if stageCfg.EggMode == "Direct" then
        return stageCfg.DirectPool, nil
    elseif stageCfg.EggMode == "Typed" then
        local resolvedType = eggType or stageCfg.DefaultEggType
        local eggCfg = resolvedType and stageCfg.Eggs[resolvedType] or nil
        if not eggCfg then return nil, nil end
        return eggCfg, resolvedType
    end
    return nil, nil
end

function PetData.getDefaultStarterSpecies()
    return Stage0.DefaultStarterSpecies
end

function PetData.findSpeciesSource(speciesName)
    local source = SpeciesSource[speciesName]
    if not source then return nil, nil, nil end
    return source.Stage, source.EggType, source.Pool
end

return deepFreeze(PetData)
