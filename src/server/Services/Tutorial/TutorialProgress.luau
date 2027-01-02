-- In-memory Tutorial progress tracker per player.
-- DataStore persistence is intentionally deferred to a later step.
local TutorialSteps = require(script.Parent.TutorialSteps)

local TutorialProgress = {}
TutorialProgress.__index = TutorialProgress

function TutorialProgress.new()
    return setmetatable({
        records = {},
    }, TutorialProgress)
end

function TutorialProgress:init(userId, alreadyCompleted)
    local completed = alreadyCompleted == true
    local firstStep = if completed then nil else TutorialSteps.Order[1]
    local record = {
        Active = not completed and firstStep ~= nil,
        Completed = completed,
        CurrentStepIndex = if firstStep then 1 else nil,
        CurrentStepId = firstStep,
        CompletedSteps = {},
    }
    self.records[userId] = record
    return record
end

function TutorialProgress:get(userId)
    return self.records[userId]
end

function TutorialProgress:getCurrentStepId(userId)
    local record = self.records[userId]
    return record and record.CurrentStepId or nil
end

function TutorialProgress:isCompleted(userId)
    local record = self.records[userId]
    return record ~= nil and record.Completed == true
end

function TutorialProgress:isStepCompleted(userId, stepId)
    local record = self.records[userId]
    return record ~= nil and record.CompletedSteps[stepId] == true
end

function TutorialProgress:advance(userId)
    local record = self.records[userId]
    if not record or not record.Active or not record.CurrentStepId then
        return nil, false
    end
    record.CompletedSteps[record.CurrentStepId] = true
    local nextIndex = (record.CurrentStepIndex or 0) + 1
    local nextStepId = TutorialSteps.Order[nextIndex]
    if nextStepId then
        record.CurrentStepIndex = nextIndex
        record.CurrentStepId = nextStepId
        return nextStepId, false
    end
    record.Active = false
    record.Completed = true
    record.CurrentStepIndex = nil
    record.CurrentStepId = nil
    return nil, true
end

function TutorialProgress:stop(userId)
    local record = self.records[userId]
    if not record then return false end
    record.Active = false
    return true
end

function TutorialProgress:reset(userId)
    return self:init(userId, false)
end

function TutorialProgress:remove(userId)
    self.records[userId] = nil
end

return TutorialProgress
