--!strict
-- Eggs out in the field: resting in a stage nest, riding behind a player, or dropped on the ground.
-- WorldVisuals calls step every frame; EggSites sizes the nests underneath.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local renderersDir = script.Parent.Parent
local modulesRoot = renderersDir.Parent.Parent
local EggModel = require(modulesRoot:WaitForChild("Models"):WaitForChild("Eggs"):WaitForChild("EggModel"))
local NetworkAdapter = require(modulesRoot:WaitForChild("Net"):WaitForChild("NetworkAdapter"))
local EggWeight = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math"):WaitForChild("EggWeight"))
local EggSites = require(script.Parent:WaitForChild("EggSites"))
local VisualShared = require(renderersDir:WaitForChild("Common"):WaitForChild("VisualShared"))

local FieldEggs = {}

local EGG_PICKUP_DISTANCE = 13

type FieldEggVisual = {
	id: string, stage: number, eggType: string?, slotIndex: number?,
	model: Model, billboard: BillboardGui, titleLabel: TextLabel, weightLabel: TextLabel,
	pickUpBillboard: BillboardGui, pickUpLabel: TextLabel, pickUpStroke: UIStroke, pickUpScale: UIScale,
	pickUpShown: boolean, pickUpTweens: { Tween },
	highlight: Highlight, sparkles: ParticleEmitter, shellParts: { BasePart }, shellShown: boolean, prompt: ProximityPrompt,
	bottomOffset: number, topOffset: number, bounds: Vector3, weight: number, factor: number, appliedScale: number, shown: boolean?,
}
local fieldEggs: { [string]: FieldEggVisual } = {}
local container: Instance
local layers: any = nil

function FieldEggs.setup(parent: Instance, visibilityLayers: any)
	container = parent
	layers = visibilityLayers
	EggSites.setup(parent)
end

local overheadRayParams = RaycastParams.new()
overheadRayParams.FilterType = Enum.RaycastFilterType.Exclude
overheadRayParams.RespectCanCollide = true

local function raycastSolidOverhead(origin: Vector3, maxDist: number): RaycastResult?
	local exclude: { Instance } = { container }
	local fxFolder = Workspace:FindFirstChild("EggRidersFX")
	if fxFolder then table.insert(exclude, fxFolder) end
	local ambFolder = Workspace:FindFirstChild("EggRidersAmbienceFX")
	if ambFolder then table.insert(exclude, ambFolder) end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	overheadRayParams.FilterDescendantsInstances = exclude
	return Workspace:Raycast(origin, Vector3.new(0, maxDist, 0), overheadRayParams)
end

local function buildFieldEggVisual(id: string, stage: number, eggType: string?): FieldEggVisual
	local model, core = EggModel.Build("FieldEgg_" .. id, 1.0, stage, eggType)
	local shellCF, shellSize = model:GetBoundingBox()
	local pivotY = model:GetPivot().Position.Y
	local bottomOffset = pivotY - (shellCF.Position.Y - shellSize.Y * 0.5)
	local topOffset = (shellCF.Position.Y + shellSize.Y * 0.5) - pivotY
	local eggLabelText, eggLabelColor = VisualShared.eggDisplayInfo(stage, eggType)

	local bb = Instance.new("BillboardGui")
	bb.Name = "FieldEggBillboard"
	bb.Adornee = core
	bb.AlwaysOnTop = true
	bb.StudsOffset = Vector3.new(0, topOffset + 1.35, 0)
	bb.Size = UDim2.fromScale(7.8, 3.6)
	bb.MaxDistance = VisualShared.LabelMaxDistance
	bb.Enabled = false
	bb.Parent = core

	local bbLayout = Instance.new("UIListLayout")
	bbLayout.FillDirection = Enum.FillDirection.Vertical
	bbLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	bbLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bbLayout.Padding = UDim.new(0, -2)
	bbLayout.Parent = bb

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "TitleLabel"
	titleLabel.LayoutOrder = 1
	titleLabel.Size = UDim2.new(1, 0, 0.46, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.Text = eggLabelText
	titleLabel.TextColor3 = eggLabelColor
	titleLabel.TextScaled = true
	titleLabel.Parent = bb
	local titleStroke = Instance.new("UIStroke")
	titleStroke.Color = Color3.new(0, 0, 0)
	titleStroke.Thickness = 3
	titleStroke.LineJoinMode = Enum.LineJoinMode.Round
	titleStroke.Parent = titleLabel

	local weightLabel = Instance.new("TextLabel")
	weightLabel.Name = "WeightLabel"
	weightLabel.LayoutOrder = 2
	weightLabel.Size = UDim2.new(1, 0, 0.54, 0)
	weightLabel.BackgroundTransparency = 1
	weightLabel.Font = Enum.Font.FredokaOne
	weightLabel.Text = ""
	weightLabel.TextColor3 = Color3.new(1, 1, 1)
	weightLabel.TextScaled = true
	weightLabel.Parent = bb
	local weightStroke = Instance.new("UIStroke")
	weightStroke.Color = Color3.new(0, 0, 0)
	weightStroke.Thickness = 3.5
	weightStroke.LineJoinMode = Enum.LineJoinMode.Round
	weightStroke.Parent = weightLabel

	local pickUpBB = Instance.new("BillboardGui")
	pickUpBB.Name = "PickUpBillboard"
	pickUpBB.Adornee = core
	pickUpBB.AlwaysOnTop = true
	pickUpBB.StudsOffset = Vector3.new(0, topOffset + 5.1, 0)
	pickUpBB.Size = UDim2.fromScale(8, 7.5)
	pickUpBB.MaxDistance = 250
	pickUpBB.Enabled = false
	pickUpBB.Parent = core

	local pickUpLabel = Instance.new("TextLabel")
	pickUpLabel.Name = "PickUpLabel"
	pickUpLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	pickUpLabel.Position = UDim2.fromScale(0.5, 0.85)
	pickUpLabel.Size = UDim2.fromScale(1, 1)
	pickUpLabel.BackgroundTransparency = 1
	pickUpLabel.Font = Enum.Font.FredokaOne
	pickUpLabel.Text = "!"
	pickUpLabel.TextColor3 = Color3.fromRGB(255, 35, 35)
	pickUpLabel.TextTransparency = 1
	pickUpLabel.TextScaled = true
	pickUpLabel.Parent = pickUpBB
	local pickUpScale = Instance.new("UIScale")
	pickUpScale.Scale = 0.6
	pickUpScale.Parent = pickUpLabel
	local pickUpStroke = Instance.new("UIStroke")
	pickUpStroke.Color = Color3.new(1, 1, 1)
	pickUpStroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	pickUpStroke.Thickness = 0.08
	pickUpStroke.Transparency = 1
	pickUpStroke.LineJoinMode = Enum.LineJoinMode.Round
	pickUpStroke.Parent = pickUpLabel

	local highlight = Instance.new("Highlight")
	highlight.Name = "PickUpHighlight"
	highlight.Adornee = model
	highlight.FillColor = Color3.fromRGB(255, 60, 60)
	highlight.FillTransparency = 0.86
	highlight.OutlineColor = Color3.fromRGB(255, 30, 30)
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = model

	-- Neon Red Outer Shell (~1.08x scaled voxel aura) for a thick glowing 3D red border
	local shellFolder = Instance.new("Folder")
	shellFolder.Name = "RedShell"
	local shellParts: { BasePart } = {}
	local shellCenter = shellCF.Position
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= core and d.Name ~= "EggCore" and d.Transparency < 1 then
			local sp = Instance.new("Part")
			sp.Name = "Shell_" .. d.Name
			sp.Shape = if d:IsA("Part") then d.Shape else Enum.PartType.Block
			sp.Size = d.Size * 1.1
			local offset = (d.Position - shellCenter) * 1.07
			sp.CFrame = CFrame.new(shellCenter + offset) * d.CFrame.Rotation
			sp.Material = Enum.Material.Neon
			sp.Color = Color3.fromRGB(255, 35, 35)
			sp.Transparency = 1
			sp.CastShadow = false
			sp.Anchored = true
			sp.CanCollide = false
			sp.CanQuery = false
			sp.CanTouch = false
			sp:SetAttribute("BaseTransparency", 1)
			sp.Parent = shellFolder
			table.insert(shellParts, sp)
		end
	end
	shellFolder.Parent = model

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "PickUpSparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 195, 195), Color3.fromRGB(255, 25, 25))
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.25, 0.75),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.7, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparkles.Lifetime = NumberRange.new(0.7, 1.3)
	sparkles.Speed = NumberRange.new(1.5, 3.8)
	sparkles.Rate = 14
	sparkles.Acceleration = Vector3.new(0, 3.5, 0)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.LightEmission = 1
	sparkles.Enabled = false
	sparkles.Parent = core

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickUpPrompt"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = eggLabelText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = EGG_PICKUP_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = core
	prompt.Triggered:Connect(function()
		NetworkAdapter.PickUpEgg(id)
	end)
	VisualShared.setModelVisible(model, false)
	return {
		id = id, stage = stage, eggType = eggType, slotIndex = nil,
		model = model, billboard = bb, titleLabel = titleLabel, weightLabel = weightLabel,
		pickUpBillboard = pickUpBB, pickUpLabel = pickUpLabel, pickUpStroke = pickUpStroke, pickUpScale = pickUpScale,
		pickUpShown = false, pickUpTweens = {},
		highlight = highlight, sparkles = sparkles, shellParts = shellParts, shellShown = false, prompt = prompt,
		bottomOffset = bottomOffset, topOffset = topOffset, bounds = shellSize, weight = 0, factor = 1, appliedScale = 1, shown = false,
	}
end

local function applyFieldEggScale(fe: FieldEggVisual, factor: number)
	if factor <= 0 then
		return
	end
	fe.factor = factor
	if math.abs(fe.appliedScale - factor) > 0.002 then
		fe.appliedScale = factor
		fe.model:ScaleTo(factor)
		local topY = fe.topOffset * factor
		fe.billboard.StudsOffset = Vector3.new(0, topY + 1.35, 0)
		fe.billboard.MaxDistance = VisualShared.LabelMaxDistance
		fe.pickUpBillboard.StudsOffset = Vector3.new(0, topY + 5.1, 0)
		fe.pickUpBillboard.MaxDistance = 250
	end
end

local function showFieldEgg(entry: FieldEggVisual, visible: boolean)
	if entry.shown ~= visible then
		entry.shown = visible
		VisualShared.setModelVisible(entry.model, visible)
	end
end

local function cancelPickUpTweens(fe: FieldEggVisual)
	for i = #fe.pickUpTweens, 1, -1 do
		fe.pickUpTweens[i]:Cancel()
		fe.pickUpTweens[i] = nil
	end
end

local function destroyFieldEgg(fe: FieldEggVisual)
	cancelPickUpTweens(fe)
	fe.model:Destroy()
end

-- The one egg whose pick-up prompt is on: the closest in reach, else the closest eligible one.
local function choosePickup(snapshot: any, myRoot: BasePart?, now: number, maxUnlockedStage: number): string?
	local focusStage: number? = nil
	if myRoot and snapshot.Bosses then
		local bestBossDist = math.huge
		for _, b in ipairs(snapshot.Bosses) do
			if b.Stage <= maxUnlockedStage and b.Position then
				local bd = (b.Position - myRoot.Position).Magnitude
				if bd < bestBossDist then
					bestBossDist = bd
					focusStage = b.Stage
				end
			end
		end
	end

	local closestInRangeId: string? = nil
	local closestInRangeDist = math.huge
	local closestAnyId: string? = nil
	local closestAnyDist = math.huge
	for _, egg in ipairs(snapshot.Eggs) do
		local eStage = egg.Stage or 1
		if (egg.Status == "Available" or egg.Status == "Dropped")
			and egg.Position ~= nil
			and (egg.PickupAt == nil or now >= egg.PickupAt) then
			local unlocked = (egg.Status == "Dropped") or (eStage <= maxUnlockedStage)
			local stageOk = unlocked and (if focusStage ~= nil and egg.Status == "Available" then (eStage == focusStage) else true)
			if stageOk then
				local eid = tostring(egg.Id or ("stage_" .. tostring(eStage)))
				local d = if myRoot then (egg.Position - myRoot.Position).Magnitude else math.huge
				if d <= EGG_PICKUP_DISTANCE and d < closestInRangeDist then
					closestInRangeDist = d
					closestInRangeId = eid
				end
				if d < closestAnyDist then
					closestAnyDist = d
					closestAnyId = eid
				end
			end
		end
	end
	if not closestInRangeId and myRoot then
		for _, egg in ipairs(snapshot.Eggs) do
			local eStage = egg.Stage or 1
			local unlocked = (egg.Status == "Dropped") or (eStage <= maxUnlockedStage)
			if unlocked
				and (egg.Status == "Available" or egg.Status == "Dropped")
				and egg.Position ~= nil
				and (egg.PickupAt == nil or now >= egg.PickupAt) then
				local eid = tostring(egg.Id or ("stage_" .. tostring(eStage)))
				local d = (egg.Position - myRoot.Position).Magnitude
				if d <= EGG_PICKUP_DISTANCE and d < closestInRangeDist then
					closestInRangeDist = d
					closestInRangeId = eid
				end
			end
		end
	end
	return closestInRangeId or closestAnyId
end

-- The visual for an egg, built or rebuilt when needed and kept in the right visibility layer.
local function ensureFieldEgg(egg: any, id: string, stage: number): FieldEggVisual
	local wantEggType = egg.EggType or (stage == 1 and "MeadowEgg" or nil)
	local ownerId = if egg.Status == "Carried" then egg.CarrierUserId else nil
	local destination = layers.eggs(ownerId)

	local fe = fieldEggs[id]
	if not fe or fe.eggType ~= wantEggType or fe.stage ~= stage then
		if fe then
			destroyFieldEgg(fe)
		end
		fe = buildFieldEggVisual(id, stage, wantEggType)
		fe.model.Parent = destination
		fieldEggs[id] = fe
	end
	fe.slotIndex = egg.SlotIndex
	if fe.model.Parent ~= destination then
		fe.model.Parent = destination
	end
	local eggKg = egg.WeightKg or 1
	if fe.weight ~= eggKg then
		fe.weight = eggKg
		fe.weightLabel.Text = tostring(fe.weight) .. " kg"
		local eggName = VisualShared.eggDisplayInfo(stage, wantEggType)
		fe.prompt.ObjectText = eggName .. " • " .. tostring(fe.weight) .. " kg"
	end
	return fe
end

-- Behind the rider, shrunk when there is a low ceiling overhead.
local function carriedCFrame(fe: FieldEggVisual, egg: any, mountRigs: { [number]: any }, t: number): CFrame?
	local carrier = Players:GetPlayerByUserId(egg.CarrierUserId)
	local char = carrier and carrier.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if carrier and hrp and hrp:IsA("BasePart") then
		fe.billboard.Enabled = true
		local mount = mountRigs[egg.CarrierUserId]
		local seatPos = mount and mount.pose and mount.pose.seatPos
		local saddleLocalY = if seatPos then seatPos.Y else -0.35
		local saddleLocalZ = if seatPos then seatPos.Z else 0
		local bob = math.sin(t * 4) * 0.09
		local bobReserve = 0.2
		local saddleWorld = (hrp.CFrame * CFrame.new(0, saddleLocalY, saddleLocalZ)).Position
		local ceilingHit = raycastSolidOverhead(saddleWorld, EggWeight.MaxHeight + 1.5)
		local clearance = if ceilingHit then ((ceilingHit.Position.Y - saddleWorld.Y) - bobReserve) else nil
		local targetFactor = EggWeight.scale(fe.weight, fe.bounds, clearance)
		local dropOffset = 0
		if targetFactor <= 0 then
			dropOffset = math.clamp(saddleLocalY + 0.75, 0.5, 2.8)
			local loweredWorld = (hrp.CFrame * CFrame.new(0, saddleLocalY - dropOffset, saddleLocalZ)).Position
			local lowHit = raycastSolidOverhead(loweredWorld, EggWeight.MaxHeight + 1.5)
			local lowClearance = if lowHit then ((lowHit.Position.Y - loweredWorld.Y) - bobReserve) else nil
			targetFactor = EggWeight.scale(fe.weight, fe.bounds, lowClearance)
			if targetFactor <= 0 then
				targetFactor = EggWeight.scale(fe.weight, fe.bounds)
			end
		end
		applyFieldEggScale(fe, targetFactor)
		local eggRadius = math.max(fe.bounds.X, fe.bounds.Z) * 0.5 * fe.factor
		local backZ = saddleLocalZ + 0.95 + eggRadius
		local liftY = (saddleLocalY - dropOffset) + fe.bottomOffset * fe.factor - 0.15 + bob
		return hrp.CFrame * CFrame.new(0, liftY, backZ) * CFrame.Angles(0, t * 1.6, 0)
	end
	return nil
end

-- In its nest, or bobbing on the ground after a drop.
local function restingCFrame(fe: FieldEggVisual, egg: any, stage: number, siteInfoByStageSlot: { [number]: { [number]: EggSites.SiteInfo } }, legacyNest: EggSites.LegacyNest?, t: number): CFrame
	fe.billboard.Enabled = true
	applyFieldEggScale(fe, EggWeight.scale(fe.weight, fe.bounds))
	if egg.Status == "Dropped" then
		local dropY = if egg.Position.Y >= 0 and egg.Position.Y < 1.5 then egg.Position.Y else 0
		return CFrame.new(egg.Position.X, dropY + fe.bottomOffset * fe.factor + 0.35 + math.sin(t * 3) * 0.22, egg.Position.Z) * CFrame.Angles(0, t * 1.1, 0)
	else
		local raised = if egg.Status == "Available" then 0.35 + 0.14 * math.sin(t * 3) else 0
		local stageSitesInfo = siteInfoByStageSlot[stage]
		local siteInfo = if stageSitesInfo and egg.SlotIndex then stageSitesInfo[egg.SlotIndex] else nil
		local baseGroundY = if siteInfo then siteInfo.bottomY else 0
		local baseFactor = if siteInfo then siteInfo.baseFactor elseif stage == 2 and legacyNest then legacyNest.nestAppliedScale else 1
		local seatY = if siteInfo then siteInfo.seatY else 0.45
		local nestBedY = baseGroundY + seatY * baseFactor
		return CFrame.new(egg.Position.X, nestBedY + fe.bottomOffset * fe.factor + raised, egg.Position.Z) * CFrame.Angles(0, t * 0.62, 0)
	end
end

-- Red glow, sparkles and the bouncing "!" over an egg that can be picked up.
local function updatePickUpEffects(fe: FieldEggVisual, ready: boolean, t: number)
	fe.highlight.Enabled = ready
	fe.sparkles.Enabled = ready
	if ready then
		if not fe.pickUpShown then
			fe.pickUpShown = true
			cancelPickUpTweens(fe)
			fe.pickUpLabel.Position = UDim2.fromScale(0.5, 0.85)
			fe.pickUpLabel.TextTransparency = 1
			fe.pickUpStroke.Transparency = 1
			fe.pickUpScale.Scale = 0.6
			fe.pickUpBillboard.Enabled = true
			local bounceInfo = TweenInfo.new(0.6, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
			local fadeInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local twPos = TweenService:Create(fe.pickUpLabel, bounceInfo, { Position = UDim2.fromScale(0.5, 0.5) })
			local twScale = TweenService:Create(fe.pickUpScale, bounceInfo, { Scale = 1 })
			local twFade = TweenService:Create(fe.pickUpLabel, fadeInfo, { TextTransparency = 0 })
			local twStroke = TweenService:Create(fe.pickUpStroke, fadeInfo, { Transparency = 0 })
			table.insert(fe.pickUpTweens, twPos)
			table.insert(fe.pickUpTweens, twScale)
			table.insert(fe.pickUpTweens, twFade)
			table.insert(fe.pickUpTweens, twStroke)
			twPos:Play()
			twScale:Play()
			twFade:Play()
			twStroke:Play()
		end
		local shine = 0.5 + 0.5 * math.sin(t * 4.5)
		local redCol = Color3.fromRGB(255, 25, 25):Lerp(Color3.fromRGB(255, 135, 135), shine)
		fe.pickUpLabel.TextColor3 = redCol
		fe.highlight.OutlineColor = redCol
		fe.highlight.FillTransparency = 0.94 - shine * 0.16
		local shellTr = 0.78 - shine * 0.16
		for _, sp in ipairs(fe.shellParts) do
			sp.Color = redCol
			sp.Transparency = shellTr
		end
		fe.shellShown = true
	else
		if fe.pickUpShown then
			fe.pickUpShown = false
			cancelPickUpTweens(fe)
		end
		fe.pickUpBillboard.Enabled = false
		if fe.shellShown then
			for _, sp in ipairs(fe.shellParts) do
				sp.Transparency = 1
			end
			fe.shellShown = false
		end
	end
end

-- mountRigs gives the seat a carried egg rides behind; legacyNest is stage 2's single older-style nest.
function FieldEggs.step(snapshot: any, myRoot: BasePart?, mountRigs: { [number]: any }, legacyNest: EggSites.LegacyNest?, t: number, now: number)
	local lp = snapshot.Player
	local maxUnlockedStage = (lp and lp.StagesCleared or 0) + 1
	local chosenPickupId = choosePickup(snapshot, myRoot, now, maxUnlockedStage)
	local siteInfoByStageSlot = EggSites.fit(snapshot.Eggs, legacyNest)

	local seenFieldEggs: { [string]: boolean } = {}
	for _, egg in snapshot.Eggs do
		local id = tostring(egg.Id or ("stage_" .. tostring(egg.Stage)))
		seenFieldEggs[id] = true
		local stage = egg.Stage or 1
		local fe = ensureFieldEgg(egg, id, stage)

		local at: CFrame? = nil
		if egg.Status == "Carried" and egg.CarrierUserId then
			at = carriedCFrame(fe, egg, mountRigs, t)
		elseif egg.Position then
			at = restingCFrame(fe, egg, stage, siteInfoByStageSlot, legacyNest, t)
		end
		showFieldEgg(fe, at ~= nil)
		local unlockedForPickup = (egg.Status == "Dropped") or (stage <= maxUnlockedStage)
		local eggReadyForPickup = at ~= nil
			and unlockedForPickup
			and (egg.Status == "Available" or egg.Status == "Dropped")
			and (egg.PickupAt == nil or now >= egg.PickupAt)
		local canPickUp = eggReadyForPickup
			and lp ~= nil
			and lp.MountedPetId ~= nil
			and lp.CarriedEggId == nil
			and lp.Training == nil
			and id == chosenPickupId
		fe.prompt.Enabled = canPickUp
		updatePickUpEffects(fe, eggReadyForPickup, t)
		if at then
			fe.model:PivotTo(at)
		else
			fe.billboard.Enabled = false
		end
	end
	for id, fe in pairs(fieldEggs) do
		if not seenFieldEggs[id] then
			destroyFieldEgg(fe)
			fieldEggs[id] = nil
		end
	end
end

return FieldEggs
