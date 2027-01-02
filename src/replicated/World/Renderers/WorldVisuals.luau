--!strict
-- Egg Riders client-side 3D visuals. Passes each snapshot and every frame on to the modules beside this one;
-- nest eggs are still drawn here.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local worldRoot = script.Parent.Parent
local modulesRoot = worldRoot.Parent
local interactablesDir = worldRoot:WaitForChild("Interactables")
local uiKitDir = modulesRoot:WaitForChild("UI"):WaitForChild("Kit")
local netDir = modulesRoot:WaitForChild("Net")
local modelsDir = modulesRoot:WaitForChild("Models")
local sharedMathDir = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math")

local UITheme = require(uiKitDir:WaitForChild("UITheme"))
local ModelFactory = require(modelsDir:WaitForChild("ModelFactory"))
local NetworkAdapter = require(netDir:WaitForChild("NetworkAdapter"))

local EggWeight = require(sharedMathDir:WaitForChild("EggWeight"))
local House = require(script.Parent:WaitForChild("HouseVisuals"))
local HouseSign = require(interactablesDir:WaitForChild("HouseSign"))
local Gates = require(script.Parent:WaitForChild("StageGates"))
local PenLayout = require(script.Parent:WaitForChild("PenLayout"))
local PenPets = require(script.Parent:WaitForChild("PenPetVisuals"))
local FieldEggs = require(script.Parent:WaitForChild("FieldEggVisuals"))
local Bosses = require(script.Parent:WaitForChild("BossVisuals"))
local Training = require(script.Parent:WaitForChild("TrainingMode"))
local Mounts = require(script.Parent:WaitForChild("MountVisuals"))
local VisualShared = require(script.Parent:WaitForChild("VisualShared"))
local PlaceGuide = require(interactablesDir:WaitForChild("PlaceGuide"))
local DummySign = require(interactablesDir:WaitForChild("DummySign"))
local WorldVisuals = {}

local existingRoot = Workspace:FindFirstChild("EggRidersClientVisuals")
if existingRoot then
	existingRoot:Destroy()
end
local container = Instance.new("Folder")
container.Name = "EggRidersClientVisuals"
container.Parent = Workspace
local layers = require(script.Parent:WaitForChild("VisibilityLayers")).new(container, Players.LocalPlayer.UserId)
function WorldVisuals.SetLayerVisible(key: string, visible: boolean)
	layers.set(key, visible)
end
House.setup(container)
HouseSign.setup(container, NetworkAdapter.UpgradeHouse)
Gates.setup(container)
PenPets.setup(container, layers)
FieldEggs.setup(container, layers)
Bosses.setup(container)
Training.setup(container)
Mounts.setup(layers)
DummySign.setup(container, NetworkAdapter.UpgradeDummy)

-- Calls that other scripts make through this module.
WorldVisuals.SetTrainDummyCallback = Training.SetTrainDummyCallback
WorldVisuals.SetTrainZoneCallback = Training.SetTrainZoneCallback
WorldVisuals.SetTrainingStateCallback = Training.SetTrainingStateCallback
WorldVisuals.IsInTrainingMode = Training.IsInTrainingMode
WorldVisuals.GetLocalDummyPosition = Training.GetLocalDummyPosition
WorldVisuals.HitTrainingDummy = Training.HitTrainingDummy
WorldVisuals.IsPointingAtOwnDummy = Training.IsPointingAtOwnDummy
WorldVisuals.TryClickOwnDummy = Training.TryClickOwnDummy
WorldVisuals.CancelPendingFirstStrike = Training.CancelPendingFirstStrike
WorldVisuals.EnterTrainingMode = Training.EnterTrainingMode
WorldVisuals.ExitTrainingMode = Training.ExitTrainingMode
WorldVisuals.StrikeTrainingDummy = Training.StrikeTrainingDummy
WorldVisuals.Swing = Mounts.Swing

function WorldVisuals.SetNotifyCallback(cb: (string, boolean?) -> ())
	Training.SetNotifyCallback(cb)
	Mounts.SetNotifyCallback(cb)
end

----------------------------------------------------------------------
-- NEST EGG LABELS
----------------------------------------------------------------------
local HATCH_PROMPT_DISTANCE = 16
local EGG_READY_COLOR = Color3.fromRGB(70, 245, 70)
local EGG_HATCHING_COLOR = Color3.fromRGB(205, 210, 218)

----------------------------------------------------------------------
-- SHARED STATE AND PEN PLACEMENT
----------------------------------------------------------------------
local latestSnapshot: any = nil
local synced = false
local nestEggs: { [string]: { model: Model, core: BasePart, prompt: ProximityPrompt, readyGui: BillboardGui, eggLabel: TextLabel, statusLabel: TextLabel, highlight: Highlight, ownerId: number, pos: Vector3, deadline: number, ready: boolean, weight: number, height: number, eggId: string, eggType: string?, eggName: string } } = {}

local Net = NetworkAdapter

-- Same rectangle the server checks before it accepts a placed pet.
function WorldVisuals.InsideOwnPen(): boolean
	local owner = latestSnapshot and latestSnapshot.Player
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not owner or not root or not root:IsA("BasePart") then
		return false
	end
	local center, outward, across = PenLayout.frame(owner.PenId)
	if not center or not outward or not across then
		return false
	end
	local offset = root.Position - center
	return math.abs(offset:Dot(across)) <= 41 and math.abs(offset:Dot(outward)) <= 35
end

PlaceGuide.setup(container, function()
	local owner = latestSnapshot and latestSnapshot.Player
	if owner and owner.CarriedEggId then Net.PlaceEgg(owner.CarriedEggId) end
end)

local function nestSlot(nest: any, slot: number): Vector3
	local capacity = nest.Capacity or 1
	if capacity <= 1 then return nest.Position end
	local angle = (slot - 1) * 2 * math.pi / capacity + math.pi * 0.25
	return nest.Position + Vector3.new(math.cos(angle) * 3.65, 0, math.sin(angle) * 3.65)
end

-- The slot the server will use for the next egg.
local function nextEggSpot(nest: any): Vector3
	local used = {}
	for _, item in nest.Eggs or {} do used[item.Slot] = true end
	for slot = 1, nest.Capacity or 1 do
		if not used[slot] then return nestSlot(nest, slot) end
	end
	return nest.Position
end

-- Ground point of the own pen under a screen position, and whether a pet fits there.
function WorldVisuals.PenPointAt(position: Vector2, isTouch: boolean?): (Vector3?, boolean)
	local camera = Workspace.CurrentCamera
	local owner = latestSnapshot and latestSnapshot.Player
	local center, outward, across = nil, nil, nil
	if owner then center, outward, across = PenLayout.frame(owner.PenId) end
	if not camera or not center or not outward or not across then return nil, false end
	-- Touch positions leave out the top bar, GetMouseLocation includes it.
	local ray = if isTouch then camera:ScreenPointToRay(position.X, position.Y) else camera:ViewportPointToRay(position.X, position.Y)
	if ray.Direction.Y > -0.02 then return nil, false end
	local distance = (center.Y - ray.Origin.Y) / ray.Direction.Y
	if distance > 220 then return nil, false end
	local point = ray.Origin + ray.Direction * distance
	local side, front = (point - center):Dot(across), (point - center):Dot(outward)
	local fits = math.abs(side) <= 39 and math.abs(front) <= 33
		and ((point - owner.Nest.Position) * Vector3.new(1, 0, 1)).Magnitude > 8.5
		and not (math.abs(side - 27) < 10 and math.abs(front + 20) < 9)
	return point, fits
end

function WorldVisuals.Sync(snapshot: any)
	latestSnapshot = snapshot
	Training.sync(snapshot, synced)
	Mounts.sync(snapshot, synced)
	if not snapshot then
		return
	end

	local owner = snapshot.Player

	local yard = owner and Training.dummyAt(owner.PenId)
	if yard then
		HouseSign.sync(owner, yard.pos, yard.outward)
		DummySign.sync(owner, yard.pos, yard.outward)
	end

	Bosses.sync(snapshot, synced)
	Gates.sync(owner and owner.StagesCleared or 0, #snapshot.Bosses, synced)

	-- Riders: Pen Pets, Houses, Incubating Nest Eggs
	local activePens: { [string]: boolean } = {}
	if snapshot.Riders then
		PenPets.sync(snapshot.Riders, owner, if synced then Mounts.heldCFs else nil)
		local occupied: { [string]: boolean } = {}
		for _, rider in ipairs(snapshot.Riders) do
			occupied[rider.PenId] = true
			local center, outward, across = PenLayout.frame(rider.PenId)
			if center and outward and across and rider.Nest then
				local spot = center - outward * 20 + across * 27
				local plr = Players:GetPlayerByUserId(rider.UserId)
				House.sync(rider.PenId, rider.Nest.Capacity, CFrame.lookAt(spot, spot + outward), synced, rider.UserId, plr and plr.DisplayName or nil)
			end
		end
		House.keep(occupied)
		for _, rider in ipairs(snapshot.Riders) do
			local nest = rider.Nest
			if nest and nest.Eggs then
				for _, item in nest.Eggs do
					local key = nest.PenId .. "_" .. item.Slot
					activePens[key] = true
					local offset = Vector3.zero
					if nest.Capacity and nest.Capacity > 1 then
						local angle = (item.Slot - 1) * 2 * math.pi / nest.Capacity + math.pi * 0.25
						offset = Vector3.new(math.cos(angle) * 3.65, 0, math.sin(angle) * 3.65)
					end
					local eggType = item.EggType or (item.Stage == 1 and "MeadowEgg" or nil)
					local weight = item.WeightKg or 1
					local entry = nestEggs[key]
					if entry and (entry.eggId ~= item.Id or entry.eggType ~= eggType or entry.weight ~= weight) then
						entry.model:Destroy()
						entry = nil :: any
					end
					if not entry then
						local m, core = ModelFactory.BuildVoxelEgg("NestEgg_" .. key, 1.0, item.Stage, eggType)
						local eggCF, bounds = m:GetBoundingBox()
						local pivotY = m:GetPivot().Position.Y
						local bottomOffset = pivotY - (eggCF.Position.Y - bounds.Y * 0.5)
						local topOffset = (eggCF.Position.Y + bounds.Y * 0.5) - pivotY
						local size = EggWeight.scale(weight, bounds)
						if size <= 0 then
							size = 1
						end
						m:ScaleTo(size)
						m.Parent = layers.eggs(rider.UserId)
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

						entry = {
							model = m, core = core, prompt = prompt, readyGui = readyGui,
							eggLabel = eggMsg, statusLabel = readyMsg, highlight = highlight,
							ownerId = rider.UserId, pos = nest.Position, deadline = item.HatchAt,
							ready = item.Ready == true, weight = weight,
							height = 0.44 + bottomOffset * size, eggId = item.Id,
							eggType = eggType, eggName = eggName,
						}
						nestEggs[key] = entry
					end
					entry.pos = nest.Position + offset
					entry.deadline = item.HatchAt
					entry.ready = item.Ready == true
				end
			end
		end
	end

	for penId, entry in pairs(nestEggs) do
		if not activePens[penId] then
			entry.model:Destroy()
			nestEggs[penId] = nil
		end
	end
	synced = true
end

RunService.RenderStepped:Connect(function(dt: number)
	if not latestSnapshot then
		return
	end
	local t, now = os.clock(), Workspace:GetServerTimeNow()

	local myRoot = VisualShared.rootOf(Players.LocalPlayer.UserId)

	-- 1. Bosses
	Bosses.step(latestSnapshot, myRoot, dt, t, now)

	-- 2. Field and carried eggs, and the nests they sit in
	FieldEggs.step(latestSnapshot, myRoot, Mounts.rigs, Bosses.legacyNest(), t, now)

	-- 3. Incubating Nest Eggs
	local localUserId = Players.LocalPlayer and Players.LocalPlayer.UserId
	local lp = latestSnapshot.Player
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

	Mounts.step(t, now)
	Training.step(myRoot, dt)

	local me = latestSnapshot.Player
	-- 4d. Placement guides: nest arrow for a carried egg, mouse circle for a held pet
	if me then
		PlaceGuide.egg(me.CarriedEggId ~= nil, nextEggSpot(me.Nest), myRoot)
		local point, fits = nil, false
		if me.HeldPetId and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and WorldVisuals.InsideOwnPen() then
			point, fits = WorldVisuals.PenPointAt(UserInputService:GetMouseLocation())
		end
		PlaceGuide.pet(point, fits)
	end

	-- 6. Pen Pets
	PenPets.step(dt, t)
end)

return WorldVisuals

