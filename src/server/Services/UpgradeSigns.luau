-- Puts the two upgrade signs beside every occupied pen: one for the house, one for the training dummy.
-- Display only for now: they show the first upgrade and do not react to clicks or level changes.
local Core = script.Parent.Parent
local Config = require(Core.Data.Phase1Config)
local HouseUpgrades = require(Core.Data.HouseUpgradeData)
local Sign = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules").UI.Models.UpgradeSign)
local Signs = {}

-- Both signs stand on the grass outside the fence, square to the gate and facing away from the pen.
-- Studs along (right when walking out of the gate, outwards), measured from the training dummy.
-- The dummy itself is 18 to the left of the gate and 10 in front of it (Shared/TrainingPlacement).
local HOUSE_SIGN = Vector2.new(33, -2.5) -- right of the gate, clear of the walkway
local DUMMY_SIGN = Vector2.new(6, 0) -- a rider facing the dummy sees it on the left

-- pens: the list Host.readMap makes. Returns show(penId) and hide(penId).
function Signs.build(pens)
    local folder = Instance.new("Folder")
    folder.Name = "UpgradeSigns"
    folder.Parent = workspace
    local house = HouseUpgrades.StartLevel
    local byPen = {}
    for _, pen in pens do
        local outward, dummy = pen.Outward, pen.Target
        if not (outward and dummy) then continue end
        local right = outward:Cross(Vector3.yAxis)
        local function stand(offset)
            local feet = Vector3.new(dummy.X, 0, dummy.Z) + right * offset.X + outward * offset.Y
            return CFrame.lookAt(feet, feet + outward)
        end
        local model = Instance.new("Model")
        model.Name = pen.Id

        local houseSign = Sign.build({
            Name = "HouseSign", Title = "Upgrade House", Level = house, NextLevel = house + 1,
            Price = HouseUpgrades.Levels[house].UpgradePrice,
        })
        houseSign:PivotTo(stand(HOUSE_SIGN))
        houseSign.Parent = model

        local dummySign = Sign.build({
            Name = "DummySign", Title = "Upgrade Dummy", Level = 1, NextLevel = 2, Price = Config.DummyPrices[1],
        })
        dummySign:PivotTo(stand(DUMMY_SIGN))
        dummySign.Parent = model
        byPen[pen.Id] = model
    end
    return {
        show = function(penId) if byPen[penId] then byPen[penId].Parent = folder end end,
        hide = function(penId) if byPen[penId] then byPen[penId].Parent = nil end end,
    }
end

return table.freeze(Signs)
