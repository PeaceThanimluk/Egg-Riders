-- Central Stage-based PetData registry (CoreSystems.Data.PetData).
-- Aggregates static SpeciesData and Stage modules, validates static integrity,
-- and exposes a read-only deep-frozen configuration API. No gameplay logic.
local SpeciesData = require(script:WaitForChild("SpeciesData"))
local StagesFolder = script:WaitForChild("Stages")

local Stage0 = require(StagesFolder:WaitForChild("Stage0"))
local Stage1 = require(StagesFolder:WaitForChild("Stage1"))
local Stage2 = require(StagesFolder:WaitForChild("Stage2"))

local MAX_SPECIES_PER_STAGE = 6

-- Temporary legacy compatibility: Stage 1 (Forest) predates the 6-species cap
-- and retains its 10 existing species/egg pools until a dedicated rebalance PR.
-- Do NOT add other Stages to this table.
local LEGACY_STAGE_MAX_SPECIES = table.freeze({
    [1] = 10,
})

local function getMaxSpeciesForStage(stageId)
    return LEGACY_STAGE_MAX_SPECIES[stageId] or MAX_SPECIES_PER_STAGE
end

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

local function validatePool(speciesMap, pool, stageId, poolLabel, expectedTotal, stageSpeciesSet)
    assert(type(pool) == "table", "Missing pool config: " .. poolLabel)
    assert(type(pool.SpeciesOrder) == "table" and #pool.SpeciesOrder > 0, "Empty SpeciesOrder: " .. poolLabel)
    assert(type(pool.SpeciesWeights) == "table", "Missing SpeciesWeights: " .. poolLabel)

    local seen = {}
    local weightSum = 0
    for _, speciesName in pool.SpeciesOrder do
        assert(not seen[speciesName], "Duplicate species in pool " .. poolLabel .. ": " .. tostring(speciesName))
        seen[speciesName] = true
        assert(speciesMap[speciesName] ~= nil, "Pool " .. poolLabel .. " references unknown species: " .. tostring(speciesName))
        assert(stageSpeciesSet[speciesName] == true, "Pool " .. poolLabel .. " species not assigned to stage " .. tostring(stageId) .. ": " .. tostring(speciesName))
        local w = pool.SpeciesWeights[speciesName]
        assert(type(w) == "number" and w > 0 and w % 1 == 0, "Invalid species weight in " .. poolLabel .. ": " .. tostring(speciesName))
        weightSum += w
    end

    assert(countKeys(pool.SpeciesWeights) == #pool.SpeciesOrder, "SpeciesWeights keys do not match SpeciesOrder in " .. poolLabel)
    assert(weightSum == expectedTotal, "Species weight total mismatch in " .. poolLabel .. ": expected " .. tostring(expectedTotal) .. ", got " .. tostring(weightSum))
end

-- Reusable pure validation function shared by module initialization and automated tests.
local function validateRegistry(speciesData, stages, stageOrder, catalogStageOrder)
    assertDeepFrozen(speciesData, "SpeciesData")
    assert(type(speciesData.Species) == "table", "Missing SpeciesData.Species")
    assert(type(stages) == "table", "Missing stages table")
    assert(type(stageOrder) == "table" and #stageOrder > 0, "Missing stageOrder")
    assert(type(catalogStageOrder) == "table" and #catalogStageOrder == #stageOrder, "catalogStageOrder length must match stageOrder")

    local speciesMap = speciesData.Species
    local speciesStage = {}
    local eggStage = {}
    local eggWeights = {}
    local speciesSource = {}
    local seenStageIds = {}

    for _, stageId in stageOrder do
        assert(not seenStageIds[stageId], "Duplicate stageId in stageOrder: " .. tostring(stageId))
        seenStageIds[stageId] = true

        local stageCfg = stages[stageId]
        assert(type(stageCfg) == "table" and stageCfg.Stage == stageId, "Invalid stage config for stage " .. tostring(stageId))
        assertDeepFrozen(stageCfg, "Stage" .. tostring(stageId))
        assert(type(stageCfg.SpeciesOrder) == "table" and #stageCfg.SpeciesOrder > 0, "Stage missing SpeciesOrder: " .. tostring(stageId))

        local stageName = tostring(stageCfg.Name or stageCfg.Id or "Unknown")
        local stageSpeciesSet = {}
        local uniqueCount = 0
        for _, speciesName in stageCfg.SpeciesOrder do
            assert(speciesMap[speciesName] ~= nil, "Stage " .. tostring(stageId) .. " (" .. stageName .. ") references unknown species: " .. tostring(speciesName))
            assert(stageSpeciesSet[speciesName] == nil, "Duplicate species in stage " .. tostring(stageId) .. " (" .. stageName .. "): " .. tostring(speciesName))
            assert(speciesStage[speciesName] == nil, "Duplicate stage assignment for species: " .. tostring(speciesName))
            speciesStage[speciesName] = stageId
            stageSpeciesSet[speciesName] = true
            uniqueCount += 1
        end

        local maxAllowed = getMaxSpeciesForStage(stageId)
        assert(
            uniqueCount <= maxAllowed,
            string.format(
                "Stage %s (%s) exceeds maximum allowed species: got %d, max %d",
                tostring(stageId),
                stageName,
                uniqueCount,
                maxAllowed
            )
        )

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
                assert(eggStage[eggType] == nil, "Egg type assigned to multiple stages: " .. tostring(eggType))

                local eggCfg = stageCfg.Eggs[eggType]
                assert(type(eggCfg) == "table", "Missing egg config: " .. tostring(eggType))
                assert(type(eggCfg.Weight) == "number" and eggCfg.Weight > 0 and eggCfg.Weight % 1 == 0, "Invalid egg weight: " .. tostring(eggType))
                eggWeightSum += eggCfg.Weight

                validatePool(speciesMap, eggCfg, stageId, "Stage" .. tostring(stageId) .. "." .. eggType, stageCfg.SpeciesWeightTotal, stageSpeciesSet)

                eggStage[eggType] = stageId
                eggWeights[eggType] = eggCfg.Weight
                for _, speciesName in eggCfg.SpeciesOrder do
                    coveredSpecies[speciesName] = true
                    if speciesSource[speciesName] == nil then
                        speciesSource[speciesName] = table.freeze({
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
            validatePool(speciesMap, stageCfg.DirectPool, stageId, "Stage" .. tostring(stageId) .. ".DirectPool", stageCfg.SpeciesWeightTotal, stageSpeciesSet)
            local coveredSpecies = {}
            for _, speciesName in stageCfg.DirectPool.SpeciesOrder do
                coveredSpecies[speciesName] = true
                speciesSource[speciesName] = table.freeze({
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

    assert(countKeys(stages) == #stageOrder, "Stages table keys do not match stageOrder")

    -- Explicitly verify Stage 2 stays direct/untyped whenever Stage 2 is present.
    local stage2Cfg = stages[2]
    if stage2Cfg ~= nil then
        assert(stage2Cfg.EggMode == "Direct" and #stage2Cfg.EggOrder == 0 and countKeys(stage2Cfg.Eggs) == 0, "Stage 2 must remain direct/untyped")
    end

    -- Verify every species in SpeciesData belongs to exactly one Stage.
    for speciesName in speciesMap do
        assert(speciesStage[speciesName] ~= nil, "SpeciesData species not assigned to any stage: " .. tostring(speciesName))
    end

    -- Build deterministic catalog ordering and verify every registered species appears once.
    local seenCatalogStages = {}
    local speciesOrder = {}
    local seenCatalogSpecies = {}
    for _, stageId in catalogStageOrder do
        assert(seenStageIds[stageId] and not seenCatalogStages[stageId], "Invalid catalogStageOrder entry: " .. tostring(stageId))
        seenCatalogStages[stageId] = true
        for _, speciesName in stages[stageId].SpeciesOrder do
            assert(not seenCatalogSpecies[speciesName], "Duplicate species in catalog: " .. tostring(speciesName))
            seenCatalogSpecies[speciesName] = true
            table.insert(speciesOrder, speciesName)
        end
    end
    assert(#speciesOrder == countKeys(speciesMap), "SpeciesOrder length does not match SpeciesData.Species count")

    return {
        SpeciesStage = table.freeze(speciesStage),
        EggStage = table.freeze(eggStage),
        EggWeights = table.freeze(eggWeights),
        SpeciesSource = table.freeze(speciesSource),
        SpeciesOrder = table.freeze(speciesOrder),
    }
end

-- StageOrder preserves numeric progression; CatalogStageOrder preserves exact legacy PetIndex order (1..14).
local StageOrder = table.freeze({ 0, 1, 2 })
local CatalogStageOrder = table.freeze({ 0, 2, 1 })
local Stages = table.freeze({
    [0] = Stage0,
    [1] = Stage1,
    [2] = Stage2,
})

local validated = validateRegistry(SpeciesData, Stages, StageOrder, CatalogStageOrder)
local SpeciesStage = validated.SpeciesStage
local EggStage = validated.EggStage
local EggWeights = validated.EggWeights
local SpeciesSource = validated.SpeciesSource
local SpeciesOrder = validated.SpeciesOrder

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

table.freeze(ForestWeights)
table.freeze(PoolOrder)
table.freeze(Pools)

local PetData = {
    -- Species limits
    MAX_SPECIES_PER_STAGE = MAX_SPECIES_PER_STAGE,
    LEGACY_STAGE_MAX_SPECIES = LEGACY_STAGE_MAX_SPECIES,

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

PetData.getMaxSpeciesForStage = getMaxSpeciesForStage
PetData.validateRegistry = validateRegistry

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
