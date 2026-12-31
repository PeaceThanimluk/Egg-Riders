-- Main server-side controller for the Egg Riders Tutorial System.
-- Independent of Phase1.luau; communicates with existing systems via their public APIs.
local StarterPetData = require(script.Parent.Parent.Parent.Data.StarterPetData)
local PetData = require(script.Parent.Parent.Parent.Data.PetData)
local Pets = require(script.Parent.Parent.Pets.Pets)
local TutorialSteps = require(script.Parent.TutorialSteps)
local TutorialProgress = require(script.Parent.TutorialProgress)

local TutorialService = {}
local progress = TutorialProgress.new()

-- Validates StarterPetData against PetData.Species on load so invalid references fail fast.
for _, species in StarterPetData.Order do
    assert(StarterPetData.Choices[species] ~= nil, "Missing StarterPetData choice: " .. tostring(species))
    assert(PetData.Species[species] ~= nil, "StarterPetData references unknown PetData.Species: " .. tostring(species))
end

-- Returns resolved starter pet options using live stats from PetData.Species (no duplication).
function TutorialService.getStarterOptions()
    local options = {}
    local map = StarterPetData.StatMapping
    for i, species in StarterPetData.Order do
        local choice = StarterPetData.Choices[species]
        local stats = PetData.Species[species]
        options[i] = table.freeze({
            Species = choice.Species,
            DisplayName = choice.DisplayName,
            Rarity = stats.Rarity,
            Speed = stats.Speed,
            HP = stats[map.HP],
            ATK = stats[map.ATK],
            Money = stats[map.Money],
        })
    end
    return options
end

function TutorialService.isValidStarter(species)
    return type(species) == "string"
        and StarterPetData.Choices[species] ~= nil
        and PetData.Species[species] ~= nil
end

function TutorialService.initPlayer(userId, alreadyCompleted)
    return progress:init(userId, alreadyCompleted)
end

function TutorialService.start(userId)
    return progress:init(userId, false)
end

function TutorialService.stop(userId)
    return progress:stop(userId)
end

function TutorialService.removePlayer(userId)
    progress:remove(userId)
end

function TutorialService.getState(userId)
    local record = progress:get(userId)
    if not record then return nil end
    local stepId = record.CurrentStepId
    return {
        Active = record.Active,
        Completed = record.Completed,
        CurrentStepId = stepId,
        CurrentStep = stepId and TutorialSteps.Steps[stepId] or nil,
        CompletedSteps = table.clone(record.CompletedSteps),
    }
end

function TutorialService.getCurrentStep(userId)
    local stepId = progress:getCurrentStepId(userId)
    return stepId and TutorialSteps.Steps[stepId] or nil
end

function TutorialService.getClientState(userId)
    local record = progress:get(userId)
    if not record then return nil end
    local stepId = record.CurrentStepId
    local step = stepId and TutorialSteps.Steps[stepId] or nil
    return {
        Active = record.Active,
        Completed = record.Completed,
        CurrentStepId = stepId,
        Title = step and step.Title or nil,
        Description = step and step.Description or nil,
        StarterOptions = if stepId == "ChooseStarterPet" then TutorialService.getStarterOptions() else nil,
    }
end

-- Server-authoritative step completion: only advances when the server verifies the matching condition.
function TutorialService.completeCurrentStep(userId, condition)
    local step = TutorialService.getCurrentStep(userId)
    if not step then return false, "NO_ACTIVE_STEP" end
    if condition ~= step.CompletionCondition then return false, "CONDITION_MISMATCH" end
    local nextStepId, finished = progress:advance(userId)
    return true, nextStepId, finished
end

-- Server-authoritative handler for ChooseStarterPet:
-- Validates tutorial state, step, species, and duplicate selection, then replaces Fennec with the chosen starter.
function TutorialService.chooseStarterPet(world, userId, species)
    local p = world and world.players[userId]
    if not p then return "NOT_READY" end
    local record = progress:get(userId)
    if not record then return "TUTORIAL_INACTIVE" end
    if record.Completed or progress:isStepCompleted(userId, "ChooseStarterPet") then
        return "ALREADY_SELECTED"
    end
    if not record.Active or record.CurrentStepId ~= "ChooseStarterPet" then
        return "INVALID_STEP"
    end
    if not TutorialService.isValidStarter(species) then
        return "INVALID_STARTER"
    end
    local pet = Pets.replaceStarter(p, species)
    if not pet then return "INVALID_STARTER" end
    local ok = TutorialService.completeCurrentStep(userId, "StarterPetSelected")
    if not ok then return "INVALID_STEP" end
    world:markChanged(userId)
    return "OK"
end

function TutorialService.reset(userId)
    return progress:reset(userId)
end

return table.freeze(TutorialService)
