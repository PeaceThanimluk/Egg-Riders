-- Declarative Stage configuration builder, validator, and deep-freeze utility.
-- Pure static data tooling: no gameplay logic, no Service dependencies, no PetData/init require.
local DefaultSpeciesData = require(script.Parent:WaitForChild("SpeciesData"))

local MAX_SPECIES_PER_STAGE = 6

-- Temporary legacy compatibility: Stage 1 (Forest, 10 species) and Stage 2 (Desert, 7 active + 1 legacy FrostFang).
local LEGACY_STAGE_MAX_SPECIES = table.freeze({
    [1] = 10,
    [2] = 8,
})

local EGG_MODES = table.freeze({
    None = "None",
    Typed = "Typed",
    Direct = "Direct",
})

local WEIGHT_POLICIES = table.freeze({
    Percentage = "Percentage",
    Ticket = "Ticket",
})

local DEFAULT_PERCENTAGE_TOTAL = 100

local StageBuilder = {
    MAX_SPECIES_PER_STAGE = MAX_SPECIES_PER_STAGE,
    LEGACY_STAGE_MAX_SPECIES = LEGACY_STAGE_MAX_SPECIES,
    EGG_MODES = EGG_MODES,
    WEIGHT_POLICIES = WEIGHT_POLICIES,
}

local function countKeys(dict)
    local n = 0
    for _ in dict do
        n += 1
    end
    return n
end

local function assertArray(tbl, label)
    assert(type(tbl) == "table", label .. " must be a table")
    local len = #tbl
    assert(countKeys(tbl) == len, label .. " must be a contiguous array without extra or sparse keys")
end

local function assertValidWeight(value, label)
    assert(type(value) == "number", "Weight must be a number in " .. label)
    assert(value == value, "Weight must not be NaN in " .. label)
    assert(math.abs(value) < math.huge, "Weight must be finite in " .. label)
    assert(value > 0, "Weight must be positive in " .. label)
    assert(value % 1 == 0, "Weight must be a positive integer in " .. label)
end

local function assertValidPolicy(policy, expectedTotal, label)
    assert(
        policy == WEIGHT_POLICIES.Percentage or policy == WEIGHT_POLICIES.Ticket,
        "Unsupported weight policy in " .. label .. ": " .. tostring(policy)
    )
    if policy == WEIGHT_POLICIES.Percentage then
        local target = if expectedTotal ~= nil then expectedTotal else DEFAULT_PERCENTAGE_TOTAL
        assertValidWeight(target, label .. " expected percentage total")
        return policy, target
    end
    assert(expectedTotal == nil, "Ticket weight policy must not set expected total in " .. label)
    return policy, nil
end

local function assertWeightTotalMatchesPolicy(total, policy, expectedTotal, label)
    assert(total > 0, "Weight total must be positive in " .. label)
    if policy == WEIGHT_POLICIES.Percentage then
        assert(
            total == expectedTotal,
            string.format(
                "Percentage weight total mismatch in %s: expected %d, got %d",
                label,
                expectedTotal,
                total
            )
        )
    end
end

function StageBuilder.getMaxSpeciesForStage(stageId)
    return LEGACY_STAGE_MAX_SPECIES[stageId] or MAX_SPECIES_PER_STAGE
end

local function deepFreezeInner(tbl, visited)
    if visited[tbl] then return tbl end
    visited[tbl] = true
    for _, v in tbl do
        if type(v) == "table" then
            deepFreezeInner(v, visited)
        end
    end
    return if table.isfrozen(tbl) then tbl else table.freeze(tbl)
end

function StageBuilder.deepFreeze(tbl)
    assert(type(tbl) == "table", "deepFreeze expects a table")
    return deepFreezeInner(tbl, {})
end

local function assertDeepFrozenInner(value, path, visited)
    if type(value) ~= "table" or visited[value] then return end
    visited[value] = true
    assert(table.isfrozen(value), "Unfrozen static data table: " .. path)
    for k, v in value do
        assertDeepFrozenInner(v, path .. "." .. tostring(k), visited)
    end
end

function StageBuilder.assertDeepFrozen(value, path)
    assertDeepFrozenInner(value, path or "root", {})
end

local function buildPool(poolEntries, speciesMap, stageId, stageName, stageSpeciesSet, policy, expectedTotal, poolLabel)
    assertArray(poolEntries, poolLabel .. ".Pool")
    assert(#poolEntries > 0, "Empty Pool in " .. poolLabel)

    local speciesOrder = {}
    local speciesWeights = {}
    local seen = {}
    local total = 0

    for i, entry in poolEntries do
        local entryLabel = poolLabel .. ".Pool[" .. tostring(i) .. "]"
        assert(type(entry) == "table", entryLabel .. " must be a table")

        local speciesName = entry.Species
        assert(type(speciesName) == "string" and #speciesName > 0, "Invalid Species in " .. entryLabel)
        assert(not seen[speciesName], "Duplicate species in pool " .. poolLabel .. ": " .. speciesName)
        assert(speciesMap[speciesName] ~= nil, "Pool " .. poolLabel .. " references unknown species: " .. speciesName)
        assert(
            stageSpeciesSet[speciesName] == true,
            string.format(
                "Pool %s references species '%s' not assigned to Stage %s (%s)",
                poolLabel,
                speciesName,
                tostring(stageId),
                stageName
            )
        )

        assertValidWeight(entry.Weight, entryLabel .. " (" .. speciesName .. ")")

        seen[speciesName] = true
        table.insert(speciesOrder, speciesName)
        speciesWeights[speciesName] = entry.Weight
        total += entry.Weight
    end

    assertWeightTotalMatchesPolicy(total, policy, expectedTotal, poolLabel)

    return {
        SpeciesOrder = speciesOrder,
        SpeciesWeights = speciesWeights,
        WeightTotal = total,
    }
end

-- Builds, validates, and deep-freezes a runtime Stage configuration without mutating input `config`.
-- Optional `options`: { speciesData = table? } allows tests to inject mock SpeciesData cleanly.
function StageBuilder.create(config, options)
    assert(type(config) == "table", "StageBuilder.create expects a config table")

    local speciesData = if options and options.speciesData ~= nil then options.speciesData else DefaultSpeciesData
    assert(type(speciesData) == "table" and type(speciesData.Species) == "table", "Invalid SpeciesData supplied to StageBuilder")
    local speciesMap = speciesData.Species

    local stageId = config.Stage
    assert(
        type(stageId) == "number" and stageId == stageId and math.abs(stageId) < math.huge and stageId >= 0 and stageId % 1 == 0,
        "Stage must be a non-negative integer"
    )
    assert(type(config.Id) == "string" and #config.Id > 0, "Stage " .. tostring(stageId) .. " requires a non-empty string Id")
    assert(type(config.Name) == "string" and #config.Name > 0, "Stage " .. tostring(stageId) .. " requires a non-empty string Name")

    local stageName = config.Name
    local mode = config.EggMode
    assert(
        mode == EGG_MODES.None or mode == EGG_MODES.Typed or mode == EGG_MODES.Direct,
        "Unsupported EggMode in Stage " .. tostring(stageId) .. " (" .. stageName .. "): " .. tostring(mode)
    )

    -- Preserve intentional SpeciesOrder explicitly (never derived from egg pools).
    assertArray(config.SpeciesOrder, "Stage " .. tostring(stageId) .. " (" .. stageName .. ").SpeciesOrder")
    assert(#config.SpeciesOrder > 0, "Stage " .. tostring(stageId) .. " (" .. stageName .. ") requires non-empty SpeciesOrder")

    local speciesOrder = {}
    local stageSpeciesSet = {}
    for i, speciesName in config.SpeciesOrder do
        assert(type(speciesName) == "string" and #speciesName > 0, "Invalid species name at SpeciesOrder[" .. tostring(i) .. "] in Stage " .. tostring(stageId))
        assert(speciesMap[speciesName] ~= nil, "Stage " .. tostring(stageId) .. " (" .. stageName .. ") references unknown species: " .. speciesName)
        assert(stageSpeciesSet[speciesName] == nil, "Duplicate species in Stage " .. tostring(stageId) .. " (" .. stageName .. "): " .. speciesName)
        stageSpeciesSet[speciesName] = true
        table.insert(speciesOrder, speciesName)
    end

    local maxAllowed = StageBuilder.getMaxSpeciesForStage(stageId)
    assert(
        #speciesOrder <= maxAllowed,
        string.format(
            "Stage %s (%s) exceeds maximum allowed species: got %d, max %d",
            tostring(stageId),
            stageName,
            #speciesOrder,
            maxAllowed
        )
    )

    local defaultPolicy = if config.WeightPolicy ~= nil then config.WeightPolicy else WEIGHT_POLICIES.Percentage
    local eggOrder = {}
    local eggs = {}
    local eggWeightTotal = nil
    local speciesWeightTotal = nil
    local directPool = nil
    local legacyPool = nil
    local legacySpecies = {}
    local defaultEggType = nil
    local defaultStarterSpecies = nil

    if mode == EGG_MODES.None then
        assert(config.Eggs == nil or (type(config.Eggs) == "table" and countKeys(config.Eggs) == 0), "Stage " .. tostring(stageId) .. " EggMode=None must not define Eggs")
        assert(config.Pool == nil and config.DirectPool == nil, "Stage " .. tostring(stageId) .. " EggMode=None must not define Pool/DirectPool")
        assert(config.DefaultEggType == nil, "Stage " .. tostring(stageId) .. " EggMode=None must not define DefaultEggType")
        if config.DefaultStarterSpecies ~= nil or stageId == 0 then
            assert(
                type(config.DefaultStarterSpecies) == "string" and stageSpeciesSet[config.DefaultStarterSpecies] == true,
                "Stage " .. tostring(stageId) .. " DefaultStarterSpecies must belong to this Stage"
            )
            defaultStarterSpecies = config.DefaultStarterSpecies
        end
    elseif mode == EGG_MODES.Typed then
        assert(config.Pool == nil and config.DirectPool == nil, "Typed Stage " .. tostring(stageId) .. " must not define top-level Pool/DirectPool")
        assertArray(config.Eggs, "Stage " .. tostring(stageId) .. " (" .. stageName .. ").Eggs")
        assert(#config.Eggs > 0, "Typed Stage " .. tostring(stageId) .. " (" .. stageName .. ") requires non-empty Eggs array")

        local eggPolicy, eggExpectedTotal = assertValidPolicy(
            if config.EggWeightPolicy ~= nil then config.EggWeightPolicy else defaultPolicy,
            config.ExpectedEggWeightTotal,
            "Stage" .. tostring(stageId) .. ".Eggs"
        )
        local stagePoolPolicy, stagePoolExpectedTotal = assertValidPolicy(
            if config.PoolWeightPolicy ~= nil then config.PoolWeightPolicy else defaultPolicy,
            config.ExpectedPoolWeightTotal,
            "Stage" .. tostring(stageId) .. ".Pool"
        )

        local seenEggIds = {}
        local coveredSpecies = {}
        local computedEggWeightTotal = 0
        local uniformPoolTotal = nil
        local poolsShareTotal = true

        for i, eggInput in config.Eggs do
            local eggLabel = "Stage" .. tostring(stageId) .. ".Eggs[" .. tostring(i) .. "]"
            assert(type(eggInput) == "table", eggLabel .. " must be a table")

            local eggId = eggInput.Id
            assert(type(eggId) == "string" and #eggId > 0, "Invalid egg Id in " .. eggLabel)
            assert(not seenEggIds[eggId], "Duplicate egg Id in Stage " .. tostring(stageId) .. " (" .. stageName .. "): " .. eggId)
            seenEggIds[eggId] = true

            local namedEggLabel = "Stage" .. tostring(stageId) .. "." .. eggId
            assertValidWeight(eggInput.Weight, namedEggLabel)
            computedEggWeightTotal += eggInput.Weight

            local poolPolicy, poolExpectedTotal
            if eggInput.WeightPolicy ~= nil or eggInput.ExpectedWeightTotal ~= nil then
                poolPolicy, poolExpectedTotal = assertValidPolicy(
                    if eggInput.WeightPolicy ~= nil then eggInput.WeightPolicy else stagePoolPolicy,
                    eggInput.ExpectedWeightTotal,
                    namedEggLabel
                )
            else
                poolPolicy, poolExpectedTotal = stagePoolPolicy, stagePoolExpectedTotal
            end

            local builtPool = buildPool(
                eggInput.Pool,
                speciesMap,
                stageId,
                stageName,
                stageSpeciesSet,
                poolPolicy,
                poolExpectedTotal,
                namedEggLabel
            )

            for _, sp in builtPool.SpeciesOrder do
                coveredSpecies[sp] = true
            end

            if uniformPoolTotal == nil then
                uniformPoolTotal = builtPool.WeightTotal
            elseif uniformPoolTotal ~= builtPool.WeightTotal then
                poolsShareTotal = false
            end

            table.insert(eggOrder, eggId)
            eggs[eggId] = {
                Weight = eggInput.Weight,
                WeightTotal = builtPool.WeightTotal,
                SpeciesOrder = builtPool.SpeciesOrder,
                SpeciesWeights = builtPool.SpeciesWeights,
            }
        end

        assertWeightTotalMatchesPolicy(computedEggWeightTotal, eggPolicy, eggExpectedTotal, "Stage" .. tostring(stageId) .. ".Eggs")
        eggWeightTotal = computedEggWeightTotal
        if poolsShareTotal then
            speciesWeightTotal = uniformPoolTotal
        end

        if config.DefaultEggType ~= nil then
            assert(
                type(config.DefaultEggType) == "string" and eggs[config.DefaultEggType] ~= nil,
                "Stage " .. tostring(stageId) .. " DefaultEggType not in Eggs: " .. tostring(config.DefaultEggType)
            )
            defaultEggType = config.DefaultEggType
        end

        if config.LegacySpecies ~= nil then
            assertArray(config.LegacySpecies, "Stage" .. tostring(stageId) .. ".LegacySpecies")
            for _, sp in config.LegacySpecies do
                assert(stageSpeciesSet[sp] == true, "LegacySpecies must belong to Stage " .. tostring(stageId) .. ": " .. tostring(sp))
                legacySpecies[sp] = true
            end
        end

        if config.LegacyPool ~= nil then
            legacyPool = buildPool(
                config.LegacyPool,
                speciesMap,
                stageId,
                stageName,
                stageSpeciesSet,
                stagePoolPolicy,
                stagePoolExpectedTotal,
                "Stage" .. tostring(stageId) .. ".LegacyPool"
            )
            for _, sp in legacyPool.SpeciesOrder do
                coveredSpecies[sp] = true
            end
        end

        for _, speciesName in speciesOrder do
            assert(coveredSpecies[speciesName], "Stage " .. tostring(stageId) .. " (" .. stageName .. ") species missing from all egg pools: " .. speciesName)
        end
    elseif mode == EGG_MODES.Direct then
        assert(config.Eggs == nil or (type(config.Eggs) == "table" and countKeys(config.Eggs) == 0), "Direct Stage " .. tostring(stageId) .. " must not define Eggs")
        assert(config.DefaultEggType == nil, "Direct Stage " .. tostring(stageId) .. " must not define DefaultEggType")
        assert(config.Pool ~= nil, "Direct Stage " .. tostring(stageId) .. " (" .. stageName .. ") requires Pool")

        local poolPolicy, poolExpectedTotal = assertValidPolicy(
            if config.PoolWeightPolicy ~= nil then config.PoolWeightPolicy else defaultPolicy,
            config.ExpectedPoolWeightTotal,
            "Stage" .. tostring(stageId) .. ".DirectPool"
        )

        directPool = buildPool(
            config.Pool,
            speciesMap,
            stageId,
            stageName,
            stageSpeciesSet,
            poolPolicy,
            poolExpectedTotal,
            "Stage" .. tostring(stageId) .. ".DirectPool"
        )
        speciesWeightTotal = directPool.WeightTotal

        local coveredSpecies = {}
        for _, speciesName in directPool.SpeciesOrder do
            coveredSpecies[speciesName] = true
        end
        for _, speciesName in speciesOrder do
            assert(coveredSpecies[speciesName], "Stage " .. tostring(stageId) .. " (" .. stageName .. ") species missing from DirectPool: " .. speciesName)
        end
    end

    local result = {
        Stage = stageId,
        Id = config.Id,
        Name = stageName,
        EggMode = mode,
        DefaultStarterSpecies = defaultStarterSpecies,
        DefaultEggType = defaultEggType,
        EggWeightTotal = eggWeightTotal,
        SpeciesWeightTotal = speciesWeightTotal,
        SpeciesOrder = speciesOrder,
        EggOrder = eggOrder,
        Eggs = eggs,
        DirectPool = directPool,
        LegacyPool = legacyPool,
        LegacySpecies = legacySpecies,
    }

    return StageBuilder.deepFreeze(result)
end

local function validateRuntimePool(speciesMap, pool, stageId, stageName, poolLabel, expectedTotal, stageSpeciesSet)
    assert(type(pool) == "table", "Missing pool config: " .. poolLabel)
    assert(type(pool.SpeciesOrder) == "table" and #pool.SpeciesOrder > 0, "Empty SpeciesOrder: " .. poolLabel)
    assert(type(pool.SpeciesWeights) == "table", "Missing SpeciesWeights: " .. poolLabel)

    local seen = {}
    local weightSum = 0
    for _, speciesName in pool.SpeciesOrder do
        assert(not seen[speciesName], "Duplicate species in pool " .. poolLabel .. ": " .. tostring(speciesName))
        seen[speciesName] = true
        assert(speciesMap[speciesName] ~= nil, "Pool " .. poolLabel .. " references unknown species: " .. tostring(speciesName))
        assert(
            stageSpeciesSet[speciesName] == true,
            string.format(
                "Pool %s references species '%s' not assigned to Stage %s (%s)",
                poolLabel,
                tostring(speciesName),
                tostring(stageId),
                stageName
            )
        )
        local w = pool.SpeciesWeights[speciesName]
        assertValidWeight(w, poolLabel .. "." .. tostring(speciesName))
        weightSum += w
    end

    assert(countKeys(pool.SpeciesWeights) == #pool.SpeciesOrder, "SpeciesWeights keys do not match SpeciesOrder in " .. poolLabel)
    local targetTotal = if pool.WeightTotal ~= nil then pool.WeightTotal else expectedTotal
    assertValidWeight(targetTotal, poolLabel .. ".WeightTotal")
    assert(weightSum == targetTotal, "Species weight total mismatch in " .. poolLabel .. ": expected " .. tostring(targetTotal) .. ", got " .. tostring(weightSum))
end

-- Validates a complete Stage registry and builds deterministic lookup tables.
-- Shared by PetData/init.luau initialization and automated tests.
function StageBuilder.validateRegistry(speciesData, stages, stageOrder, catalogStageOrder)
    StageBuilder.assertDeepFrozen(speciesData, "SpeciesData")
    assert(type(speciesData.Species) == "table", "Missing SpeciesData.Species")
    assert(type(stages) == "table", "Missing stages table")
    assert(type(stageOrder) == "table" and #stageOrder > 0, "Missing stageOrder")
    assert(type(catalogStageOrder) == "table" and #catalogStageOrder == #stageOrder, "catalogStageOrder length must match stageOrder")

    local speciesMap = speciesData.Species
    local speciesStage = {}
    local eggStage = {}
    local eggWeights = {}
    local speciesSource = {}
    local legacySpeciesMap = {}
    local seenStageIds = {}

    for _, stageId in stageOrder do
        assert(not seenStageIds[stageId], "Duplicate stageId in stageOrder: " .. tostring(stageId))
        seenStageIds[stageId] = true

        local stageCfg = stages[stageId]
        assert(type(stageCfg) == "table" and stageCfg.Stage == stageId, "Invalid stage config for stage " .. tostring(stageId))
        StageBuilder.assertDeepFrozen(stageCfg, "Stage" .. tostring(stageId))
        assert(type(stageCfg.SpeciesOrder) == "table" and #stageCfg.SpeciesOrder > 0, "Stage missing SpeciesOrder: " .. tostring(stageId))

        local stageName = tostring(stageCfg.Name or stageCfg.Id or "Unknown")
        local stageSpeciesSet = {}
        local uniqueCount = 0
        for _, speciesName in stageCfg.SpeciesOrder do
            assert(speciesMap[speciesName] ~= nil, "Stage " .. tostring(stageId) .. " (" .. stageName .. ") references unknown species: " .. tostring(speciesName))
            assert(stageSpeciesSet[speciesName] == nil, "Duplicate species in Stage " .. tostring(stageId) .. " (" .. stageName .. "): " .. tostring(speciesName))
            assert(speciesStage[speciesName] == nil, "Duplicate stage assignment for species: " .. tostring(speciesName))
            speciesStage[speciesName] = stageId
            stageSpeciesSet[speciesName] = true
            uniqueCount += 1
        end

        local maxAllowed = StageBuilder.getMaxSpeciesForStage(stageId)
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
        if mode == EGG_MODES.None then
            assert(#stageCfg.EggOrder == 0 and countKeys(stageCfg.Eggs) == 0, "Stage " .. tostring(stageId) .. " EggMode=None must not define eggs")
            assert(stageCfg.DirectPool == nil, "Stage " .. tostring(stageId) .. " EggMode=None must not define DirectPool")
            if stageId == 0 or stageCfg.DefaultStarterSpecies ~= nil then
                assert(type(stageCfg.DefaultStarterSpecies) == "string" and stageSpeciesSet[stageCfg.DefaultStarterSpecies], "Stage " .. tostring(stageId) .. " DefaultStarterSpecies must belong to this Stage")
            end
        elseif mode == EGG_MODES.Typed then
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
                assertValidWeight(eggCfg.Weight, "Stage" .. tostring(stageId) .. "." .. tostring(eggType))
                eggWeightSum += eggCfg.Weight

                validateRuntimePool(
                    speciesMap,
                    eggCfg,
                    stageId,
                    stageName,
                    "Stage" .. tostring(stageId) .. "." .. eggType,
                    stageCfg.SpeciesWeightTotal,
                    stageSpeciesSet
                )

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

            assertValidWeight(stageCfg.EggWeightTotal, "Stage" .. tostring(stageId) .. ".EggWeightTotal")
            assert(eggWeightSum == stageCfg.EggWeightTotal, "Stage " .. tostring(stageId) .. " egg weight total mismatch: expected " .. tostring(stageCfg.EggWeightTotal) .. ", got " .. tostring(eggWeightSum))
            if stageCfg.DefaultEggType ~= nil then
                assert(stageCfg.Eggs[stageCfg.DefaultEggType] ~= nil, "Stage " .. tostring(stageId) .. " DefaultEggType not in Eggs: " .. tostring(stageCfg.DefaultEggType))
            end
            if stageCfg.LegacySpecies ~= nil then
                for sp, flag in stageCfg.LegacySpecies do
                    if flag then legacySpeciesMap[sp] = true end
                end
            end
            if stageCfg.LegacyPool ~= nil then
                validateRuntimePool(
                    speciesMap,
                    stageCfg.LegacyPool,
                    stageId,
                    stageName,
                    "Stage" .. tostring(stageId) .. ".LegacyPool",
                    stageCfg.SpeciesWeightTotal,
                    stageSpeciesSet
                )
                for _, speciesName in stageCfg.LegacyPool.SpeciesOrder do
                    coveredSpecies[speciesName] = true
                    if speciesSource[speciesName] == nil then
                        speciesSource[speciesName] = table.freeze({
                            Stage = stageId,
                            EggType = nil,
                            Pool = stageCfg.LegacyPool,
                        })
                    end
                end
            end
            for _, speciesName in stageCfg.SpeciesOrder do
                assert(coveredSpecies[speciesName], "Stage " .. tostring(stageId) .. " species missing from all egg pools: " .. tostring(speciesName))
            end
        elseif mode == EGG_MODES.Direct then
            assert(#stageCfg.EggOrder == 0 and countKeys(stageCfg.Eggs) == 0, "Direct stage " .. tostring(stageId) .. " must not define typed eggs")
            assert(stageCfg.DefaultEggType == nil, "Direct stage " .. tostring(stageId) .. " must not define DefaultEggType")
            validateRuntimePool(
                speciesMap,
                stageCfg.DirectPool,
                stageId,
                stageName,
                "Stage" .. tostring(stageId) .. ".DirectPool",
                stageCfg.SpeciesWeightTotal,
                stageSpeciesSet
            )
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
        LegacySpecies = table.freeze(legacySpeciesMap),
    }
end

return table.freeze(StageBuilder)
