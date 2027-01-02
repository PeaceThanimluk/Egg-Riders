--!strict
-- The eggs hatching in each player's nest: model, weight and timer label, hatch prompt, and the glow when ready.
-- WorldVisuals calls sync on every snapshot and step on every frame.

local Players = game:GetService("Players")

local renderersDir = script.Parent.Parent
local modulesRoot = renderersDir.Parent.Parent
local sharedMathDir = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math")

local UITheme = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("UITheme"))
local EggModel = require(modulesRoot:WaitForChild("Models"):WaitForChild("Eggs"):WaitForChild("EggModel"))
local NetworkAdapter = require(modulesRoot:WaitForChild("Net"):WaitForChild("NetworkAdapter"))
local EggWeight = require(sharedMathDir:WaitForChild("EggWeight"))
local VisualShared = require(renderersDir:WaitForChild("Common"):WaitForChild("VisualShared"))

local NestEggs = {}

local HATCH_PROMPT_DISTANCE = 16
local EGG_READY_COLOR = Color3.fromRGB(70, 245, 70)
local EGG_HATCHING_COLOR = Color3.fromRGB(205, 210, 218)

type NestEgg = {
	model: Model, core: BasePart, prompt: ProximityPrompt, readyGui: BillboardGui,
	eggLabel: TextLabel, statusLabel: TextLabel, highlight: Highlight, ownerId: number,
	pos: Vector3, deadline: number, ready: boolean, weight: number,
	height: number, eggId: string, eggType: string?, eggName: string,
}

local layers: any
-- By pen and slot, as in Pen_01_2.
local nestEggs: { [string]: NestEgg } = {}

-- A nest with room for one egg holds it in the middle; bigger nests hold them in a ring.
local function slotPosition(nest: any, slot: number): Vector3
	local capacity = nest.Capacity or 1
	if capacity <= 1 then return nest.Position end
	local angle = (slot - 1) * 2 * math.pi / capacity + math.pi * 0.25
	return nest.Position + Vector3.new(math.cos(angle) * 3.65, 0, math.sin(angle) * 3.65)
end

-- The slot the server will use for the next egg.
function NestEggs.nextSpot(nest: any): Vector3
	local used = {}
	for _, item in nest.Eggs or {} do used[item.Slot] = true end
	for slot = 1, nest.Capacity or 1 do
		if not used[slot] then return slotPosition(nest, slot) end
	end
	return nest.Position
end

local function buildNestEgg(key: string, item: any, eggType: string?, weight: number, ownerId: number, pos: Vector3): NestEgg
	local m, core = EggModel.Build("NestEgg_" .. key, 1.0, item.Stage, eggType)
	local eggCF, bounds = m:GetBoundingBox()
	local pivotY = m:GetPivot().Position.Y
	local bottomOffset = pivotY - (eggCF.Position.Y - bounds.Y * 0.5)
	local topOffset = (eggCF.Position.Y + bounds.Y * 0.5) - pivotY
	local size = EggWeight.scale(weight, bounds)
	if size <= 0 then
		size = 1
	end
	m:ScaleTo(size)
	m.Parent = layers.eggs(ownerId)
	local eggName = VisualShared.eggDisplayInfo(item.Stage, eggType)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HatchPrompt"
	prompt.ActionText = "Hatch!"
	prompt.ObjectText = eggName
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = HATCH_PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = core
	local hatchEggId = item.Id
	prompt.Triggered:Connect(function()
		NetworkAdapter.HatchEgg(hatchEggId)
	end)

	local readyGui = Instance.new("BillboardGui")
	readyGui.Name = "ReadyBillboard"
	readyGui.Adornee = core
	readyGui.AlwaysOnTop = true
	readyGui.StudsOffset = Vector3.new(0, topOffset * size + 1.2, 0)
	readyGui.Size = UDim2.fromScale(5.6, 2.4)
	readyGui.MaxDistance = VisualShared.LabelMaxDistance
	readyGui.Enabled = false
	readyGui.Parent = core

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, -4)
	layout.Parent = readyGui

	local eggMsg = Instance.new("TextLabel")
	eggMsg.Name = "EggLabel"
	eggMsg.LayoutOrder = 1
	eggMsg.Size = UDim2.new(1, 0, 0.5, 0)
	eggMsg.BackgroundTransparency = 1
	eggMsg.Font = Enum.Font.FredokaOne
	eggMsg.Text = tostring(weight) .. " kg"
	eggMsg.TextColor3 = Color3.fromRGB(70, 245, 70)
	eggMsg.TextScaled = true
	eggMsg.Parent = readyGui
	local eggStroke = Instance.new("UIStroke")
	eggStroke.Color = Color3.new(0, 0, 0)
	eggStroke.Thickness = 3.5
	eggStroke.LineJoinMode = Enum.LineJoinMode.Round
	eggStroke.Parent = eggMsg

	local readyMsg = Instance.new("TextLabel")
	readyMsg.Name = "ReadyLabel"
	readyMsg.LayoutOrder = 2
	readyMsg.Size = UDim2.new(1, 0, 0.5, 0)
	readyMsg.BackgroundTransparency = 1
	readyMsg.Font = Enum.Font.FredokaOne
	readyMsg.Text = "Ready!"
	readyMsg.TextColor3 = Color3.new(1, 1, 1)
	readyMsg.TextScaled = true
	readyMsg.Parent = readyGui
	local readyStroke = Instance.new("UIStroke")
	readyStroke.Color = Color3.new(0, 0, 0)
	readyStroke.Thickness = 3.5
	readyStroke.LineJoinMode = Enum.LineJoinMode.Round
	readyStroke.Parent = readyMsg

	local highlight = Instance.new("Highlight")
	highlight.Name = "ReadyHighlight"
	highlight.Adornee = m
	highlight.FillColor = Color3.fromRGB(255, 65, 65)
	highlight.FillTransparency = 0.85
	highlight.OutlineColor = Color3.fromRGB(255, 35, 35)
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = m

	return {
		model = m, core = core, prompt = prompt, readyGui = readyGui,
		eggLabel = eggMsg, statusLabel = readyMsg, highlight = highlight,
		ownerId = ownerId, pos = pos, deadline = item.HatchAt,
		ready = item.Ready == true, weight = weight,
		height = 0.44 + bottomOffset * size, eggId = item.Id,
		eggType = eggType, eggName = eggName,
	}
end

function NestEggs.setup(visibilityLayers: any)
	layers = visibilityLayers
end

-- Without riders every nest is cleared.
function NestEggs.sync(riders: { any }?)
	local activePens: { [string]: boolean } = {}
	for _, rider in ipairs(riders or {}) do
		local nest = rider.Nest
		if nest and nest.Eggs then
			for _, item in nest.Eggs do
				local key = nest.PenId .. "_" .. item.Slot
				activePens[key] = true
				local pos = slotPosition(nest, item.Slot)
				local eggType = item.EggType or (item.Stage == 1 and "MeadowEgg" or nil)
				local weight = item.WeightKg or 1
				local entry = nestEggs[key]
				if entry and (entry.eggId ~= item.Id or entry.eggType ~= eggType or entry.weight ~= weight) then
					entry.model:Destroy()
					entry = nil :: any
				end
				if not entry then
					entry = buildNestEgg(key, item, eggType, weight, rider.UserId, pos)
					nestEggs[key] = entry
				end
				entry.pos = pos
				entry.deadline = item.HatchAt
				entry.ready = item.Ready == true
			end
		end
	end

	for penId, entry in pairs(nestEggs) do
		if not activePens[penId] then
			entry.model:Destroy()
			nestEggs[penId] = nil
		end
	end
end

function NestEggs.step(snapshot: any, t: number, now: number)
	local localUserId = Players.LocalPlayer and Players.LocalPlayer.UserId
	local lp = snapshot.Player
	local localCarryingEgg = lp ~= nil and lp.CarriedEggId ~= nil
	for _, entry in pairs(nestEggs) do
		local seconds = math.max(0, math.ceil(entry.deadline - now))
		local isReady = entry.ready or seconds <= 0
		local isOwn = entry.ownerId == localUserId
		local eggWorldPos = entry.pos + Vector3.new(0, entry.height, 0)

		entry.prompt.Enabled = isOwn and isReady and not localCarryingEgg
		entry.readyGui.Enabled = isOwn
		if isOwn then
			local topText = tostring(entry.weight) .. " kg"
			if entry.eggLabel.Text ~= topText then
				entry.eggLabel.Text = topText
			end
			local targetColor = if isReady then EGG_READY_COLOR else EGG_HATCHING_COLOR
			if entry.eggLabel.TextColor3 ~= targetColor then
				entry.eggLabel.TextColor3 = targetColor
			end
			local statusText = if isReady then "Ready!" else UITheme.FormatTime(seconds)
			if entry.statusLabel.Text ~= statusText then
				entry.statusLabel.Text = statusText
			end
		end
		entry.highlight.Enabled = isOwn and isReady
		if entry.highlight.Enabled then
			local pulse = 0.5 + 0.5 * math.sin(t * 4.5)
			entry.highlight.OutlineColor = Color3.fromRGB(255, 25, 25):Lerp(Color3.fromRGB(255, 135, 135), pulse)
			entry.highlight.FillTransparency = 0.94 - pulse * 0.16
		end

		local wobble = math.sin(t * 5) * math.rad(7)
		entry.model:PivotTo(CFrame.new(eggWorldPos) * CFrame.Angles(0, t * 0.6, wobble))
	end
end

return NestEggs
