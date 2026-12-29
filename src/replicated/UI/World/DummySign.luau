-- The dummy upgrade sign beside the local player's own training dummy, on the gate side.
-- Hold E beside it, or click its button, to buy the next dummy level. The server owns the price and
-- the purchase; this only shows what the snapshot says and sends the request.
local Players = game:GetService("Players")
local UpgradeSign = require(script.Parent.Parent:WaitForChild("Models"):WaitForChild("UpgradeSign"))
local DummySign = {}

local RIGHT = 6 -- studs from the dummy towards the gate, outside the training circle
local REACH, CLICK_REACH = 10, 24
local COOLDOWN = .6 -- a double click must not buy two levels
local sign, prompt, level, spot, shown
local open = false -- something to buy, and not training
local nextBuy = 0

-- onBuy(level): asks the server for the upgrade from this level.
function DummySign.setup(container, onBuy)
    local player = Players.LocalPlayer
    sign = UpgradeSign.build({ Name = "DummySign", Title = "Upgrade Dummy", GuiParent = player:WaitForChild("PlayerGui") })
    -- Above the board, so the prompt card does not cover the price, and off to the gate side,
    -- so it does not run into the name tag over the dummy.
    local top = Instance.new("Attachment")
    top.Name, top.Position = "PromptSpot", Vector3.new(1.3, sign.Board.Size.Y / 2 + 1.1, 0)
    top.Parent = sign.Board
    prompt = Instance.new("ProximityPrompt")
    prompt.Name = "UpgradeDummyPrompt"
    prompt.KeyboardKeyCode, prompt.HoldDuration = Enum.KeyCode.E, .3
    prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.Enabled = REACH, false, false
    prompt.Parent = top

    local function buy()
        if not open or os.clock() < nextBuy then return end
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
function DummySign.sync(owner, dummyPosition, outward)
    if not sign then return end
    if spot ~= dummyPosition then
        spot = dummyPosition
        local feet = Vector3.new(spot.X, 0, spot.Z) + outward:Cross(Vector3.yAxis) * RIGHT
        sign.Model:PivotTo(CFrame.lookAt(feet, feet + outward))
    end
    level = owner.Nest.DummyLevel or 1
    local cost = owner.DummyCost -- nil on the last level
    -- Closed while training: fast clicking at the dummy must not spend coins on a sign right beside it.
    open = cost ~= nil and owner.Training == nil
    prompt.Enabled = open
    -- A closed button lets clicks through, so a strike clicked over the sign still counts.
    for _, side in sign.Sides do side.Buy.Interactable = open end
    local look = if not cost then "Max" elseif owner.Coins >= cost then "Ready" else "Short"
    local state = level .. look .. (cost or "")
    if state == shown then return end
    shown = state
    if cost then
        local price = UpgradeSign.price(cost)
        UpgradeSign.set(sign, string.format("Level %d > Level %d", level, level + 1), price, look)
        prompt.ActionText = "Upgrade " .. price
        prompt.ObjectText = string.format("+%d XP per hit", owner.NextGain or 0)
    else
        UpgradeSign.set(sign, "Level " .. level, "MAX", look)
    end
end

return DummySign
