-- Central Stage-based PetData registry (CoreSystems.Data.PetData).
-- Aggregates static SpeciesData and Stage modules built via StageBuilder,
-- validates cross-Stage integrity, and exposes a read-only deep-frozen API. No gameplay logic.
local SpeciesData = require(script:WaitForChild("SpeciesData"))
local StageBuilder = require(script:WaitForChild("StageBuilder"))
local StagesFolder = script:WaitForChild("Stages")

local Stage0 = require(StagesFolder:WaitForChild("Stage0"))
local Stage1 = require(StagesFolder:WaitForChild("Stage1"))
local Stage2 = require(StagesFolder:WaitForChild("Stage2"))

-- StageOrder preserves numeric progression; CatalogStageOrder preserves exact legacy PetIndex order (1..14).
local StageOrder = table.freeze({ 0, 1, 2 })
local CatalogStageOrder = table.freeze({ 0, 2, 1 })
local Stages = table.freeze({
    [0] = Stage0,
    [1] = Stage1,
    [2] = Stage2,
})

local validated = StageBuilder.validateRegistry(SpeciesData, Stages, StageOrder, CatalogStageOrder)
local SpeciesStage = validated.SpeciesStage
local EggStage = validated.EggStage
local EggWeights = validated.EggWeights
local SpeciesSource = validated.SpeciesSource
local SpeciesOrder = validated.SpeciesOrder
local LegacySpecies = validated.LegacySpecies

-- Derived legacy-compatible views built from Stage modules (zero duplicated values).
local ForestWeights = {}
local DesertWeights = {}
local PoolOrder = {}
local Pools = {}

for _, eggType in Stage1.EggOrder do
    local eggCfg = Stage1.Eggs[eggType]
    ForestWeights[eggType] = eggCfg.Weight
    PoolOrder[eggType] = eggCfg.SpeciesOrder
    Pools[eggType] = eggCfg.SpeciesWeights
end
for _, eggType in Stage2.EggOrder do
    local eggCfg = Stage2.Eggs[eggType]
    DesertWeights[eggType] = eggCfg.Weight
    PoolOrder[eggType] = eggCfg.SpeciesOrder
    Pools[eggType] = eggCfg.SpeciesWeights
end
local stage2Legacy = Stage2.LegacyPool or Stage2.DirectPool
if stage2Legacy then
    PoolOrder[2] = stage2Legacy.SpeciesOrder
    Pools[2] = stage2Legacy.SpeciesWeights
end

local PetData = {
    -- Species limits
    MAX_SPECIES_PER_STAGE = StageBuilder.MAX_SPECIES_PER_STAGE,
    LEGACY_STAGE_MAX_SPECIES = StageBuilder.LEGACY_STAGE_MAX_SPECIES,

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
    DesertOrder = Stage2.EggOrder,
    DesertWeights = DesertWeights,
    LegacySpecies = LegacySpecies,
    PoolOrder = PoolOrder,
    Pools = Pools,
}

PetData.getMaxSpeciesForStage = StageBuilder.getMaxSpeciesForStage
PetData.validateRegistry = StageBuilder.validateRegistry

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

function PetData.isLegacySpecies(speciesName)
    return LegacySpecies[speciesName] == true
end

function PetData.getEggConfig(stageId, eggType)
    local stageCfg = Stages[stageId]
    if not stageCfg then return nil, nil end
    if stageCfg.EggMode == "Direct" then
        return stageCfg.DirectPool, nil
    elseif stageCfg.EggMode == "Typed" then
        if eggType == nil and stageCfg.LegacyPool ~= nil then
            return stageCfg.LegacyPool, nil
        end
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

return StageBuilder.deepFreeze(PetData)
