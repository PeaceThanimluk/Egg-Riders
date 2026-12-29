-- The house upgrade sign on the grass outside the local player's own gate.
-- Hold E beside it, or click its button, to buy the next house level. The server owns the price and
-- the purchase; this only shows what the snapshot says and sends the request.
local Players = game:GetService("Players")
local UpgradeSign = require(script.Parent.Parent:WaitForChild("Models"):WaitForChild("UpgradeSign"))
local HouseSign = {}

-- Studs along (right when walking out of the gate, outwards), measured from the training dummy,
-- which stands 18 to the left of the gate and 10 in front of it (Shared/TrainingPlacement).
local OFFSET = Vector2.new(33, -2.5) -- right of the gate, on the house side, clear of the walkway
local REACH, CLICK_REACH = 12, 24
local COOLDOWN = .6 -- a double click must not buy two levels
local sign, prompt, level, spot, shown
local nextBuy = 0

-- onBuy(level): asks the server for the upgrade from this level.
function HouseSign.setup(container, onBuy)
    local player = Players.LocalPlayer
    sign = UpgradeSign.build({ Name = "HouseSign", Title = "Upgrade House", GuiParent = player:WaitForChild("PlayerGui") })
    -- Above the board, so the prompt card does not cover the price.
    local top = Instance.new("Attachment")
    top.Name, top.Position = "PromptSpot", Vector3.new(0, sign.Board.Size.Y / 2 + 1.1, 0)
    top.Parent = sign.Board
    prompt = Instance.new("ProximityPrompt")
    prompt.Name = "UpgradeHousePrompt"
    prompt.KeyboardKeyCode, prompt.HoldDuration = Enum.KeyCode.E, .3
    prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.Enabled = REACH, false, false
    prompt.Parent = top

    local function buy()
        if not level or not prompt.Enabled or os.clock() < nextBuy then return end
        nextBuy = os.clock() + COOLDOWN
        onBuy(level)
    end
    prompt.Triggered:Connect(buy)
    for _, side in sign.Sides do
        side.Buy.Activated:Connect(function()
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if root and (root.Position - sign.Board.Position).Magnitude <= CLICK_REACH then buy() end
        end)
    end
    sign.Model.Parent = container
end

-- owner: Snapshot.Player. dummyPosition, outward: front yard of the owner's pen.
function HouseSign.sync(owner, dummyPosition, outward)
    if not sign then return end
    if spot ~= dummyPosition then
        spot = dummyPosition
        local right = outward:Cross(Vector3.yAxis)
        local feet = Vector3.new(spot.X, 0, spot.Z) + right * OFFSET.X + outward * OFFSET.Y
        sign.Model:PivotTo(CFrame.lookAt(feet, feet + outward))
    end
    level = owner.Nest.Capacity or 1
    local cost = owner.HouseCost -- nil on the last level
    local look = if not cost then "Max" elseif owner.Coins >= cost then "Ready" else "Short"
    local state = level .. look .. (cost or "")
    if state == shown then return end
    shown = state
    prompt.Enabled = cost ~= nil
    if cost then
        local price = UpgradeSign.price(cost)
        UpgradeSign.set(sign, string.format("Level %d > Level %d", level, level + 1), price, look)
        prompt.ActionText = "Upgrade " .. price
        prompt.ObjectText = string.format("House Lv. %d, +1 egg slot", level + 1)
    else
        UpgradeSign.set(sign, "Level " .. level, "MAX", look)
    end
end

return HouseSign
