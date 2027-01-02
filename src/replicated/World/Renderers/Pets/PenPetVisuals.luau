--!strict
-- Pets living in the pens: they wander the pasture, pay out income and can be picked up by their owner.
-- WorldVisuals calls sync on every snapshot and step on every frame.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local renderersDir = script.Parent.Parent
local modulesRoot = renderersDir.Parent.Parent
local modelsDir = modulesRoot:WaitForChild("Models")
local fxDir = modulesRoot:WaitForChild("FX")
local uiKitDir = modulesRoot:WaitForChild("UI"):WaitForChild("Kit")
local sharedMathDir = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math")

local UITheme = require(uiKitDir:WaitForChild("UITheme"))
local Sfx = require(uiKitDir:WaitForChild("Sfx"))
local ModelFactory = require(modelsDir:WaitForChild("ModelFactory"))
local FX = require(fxDir:WaitForChild("AttackFX"))
local NetworkAdapter = require(modulesRoot:WaitForChild("Net"):WaitForChild("NetworkAdapter"))
local EggWeight = require(sharedMathDir:WaitForChild("EggWeight"))
local PenLayout = require(renderersDir:WaitForChild("Pens"):WaitForChild("PenLayout"))
local PetLabels = require(script.Parent:WaitForChild("PetLabels"))

local PenPets = {}

local WANDER_RADIUS = 22
local RARITY_GRADIENTS: { [string]: ColorSequence } = {
	Starter = ColorSequence.new(Color3.fromRGB(110, 225, 255), Color3.fromRGB(40, 155, 255)),
	Common = ColorSequence.new(Color3.fromRGB(235, 240, 248), Color3.fromRGB(175, 185, 200)),
	Uncommon = ColorSequence.new(Color3.fromRGB(105, 255, 125), Color3.fromRGB(30, 195, 70)),
	Rare = ColorSequence.new(Color3.fromRGB(65, 200, 255), Color3.fromRGB(25, 100, 255)),
	Epic = ColorSequence.new(Color3.fromRGB(220, 125, 255), Color3.fromRGB(145, 55, 245)),
	Legendary = ColorSequence.new(Color3.fromRGB(255, 235, 90), Color3.fromRGB(255, 145, 25)),
}

type PenPetAgent = {
	key: string,
	petId: string,
	mine: boolean,
	rate: number,
	weight: number,
	scale: number,
	billboard: BillboardGui,
	label: TextLabel,
	prompt: ProximityPrompt?,
	nextPay: number,
	hopFrom: Vector3?,
	hopAt: number,
	penId: string,
	rig: ModelFactory.ArticulatedRig,
	center: Vector3,
	nestPos: Vector3,
	groundY: number,
	pos: Vector3,
	yaw: number,
	target: Vector3,
	state: string, -- "Walk" | "Idle"
	waitTimer: number,
	walkSpeed: number,
	curSpeed: number,
	phase: number,
}
local penPetRigs: { PenPetAgent } = {}
local layers: any = nil

local penPetHoverHighlight = Instance.new("Highlight")
penPetHoverHighlight.Name = "PenPetHoverHighlight"
penPetHoverHighlight.FillTransparency = 1
penPetHoverHighlight.OutlineColor = Color3.new(1, 1, 1)
penPetHoverHighlight.OutlineTransparency = 0
penPetHoverHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
penPetHoverHighlight.Enabled = false
local penPetHoverParams = RaycastParams.new()
penPetHoverParams.FilterType = Enum.RaycastFilterType.Include
local penPetHoverWeightLabel: TextLabel? = nil

function PenPets.setup(container: Instance, visibilityLayers: any)
	layers = visibilityLayers
	penPetHoverHighlight.Parent = container

	local lp = Players.LocalPlayer
	local pgui = lp and lp:FindFirstChildOfClass("PlayerGui")
	if lp and not pgui then
		pgui = lp:WaitForChild("PlayerGui", 5) :: PlayerGui?
	end
	if pgui then
		local old = pgui:FindFirstChild("PenPetHoverGui")
		if old then old:Destroy() end
		local sg = Instance.new("ScreenGui")
		sg.Name = "PenPetHoverGui"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 50
		sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		sg.Parent = pgui

		local lbl = Instance.new("TextLabel")
		lbl.Name = "WeightLabel"
		lbl.AnchorPoint = Vector2.new(0, 1)
		lbl.Size = UDim2.fromOffset(0, 34)
		lbl.AutomaticSize = Enum.AutomaticSize.X
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextSize = 30
		lbl.Text = ""
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Visible = false
		lbl.Parent = sg
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Thickness = 2
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = lbl
		penPetHoverWeightLabel = lbl
	end
end

local function buildBillboard(root: BasePart, rarity: string, species: string, rate: number, petScale: number?, mutation: string?): (BillboardGui, TextLabel)
	local bb = Instance.new("BillboardGui")
	bb.Name = "PenPetBillboard"
	bb.Adornee = root
	bb.AlwaysOnTop = true
	bb.StudsOffset = Vector3.new(0, 4.4 * (petScale or 1), 0)
	bb.Size = UDim2.fromScale(6.8, 3.8)
	bb.MaxDistance = 55
	bb.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, -2)
	layout.Parent = bb

	local rarityLabel = Instance.new("TextLabel")
	rarityLabel.Name = "RarityLabel"
	rarityLabel.LayoutOrder = 1
	rarityLabel.Size = UDim2.new(1, 0, 0.42, 0)
	rarityLabel.BackgroundTransparency = 1
	rarityLabel.Font = Enum.Font.FredokaOne
	rarityLabel.Text = rarity
	rarityLabel.TextColor3 = Color3.new(1, 1, 1)
	rarityLabel.TextScaled = true
	rarityLabel.Parent = bb
	local rGrad = Instance.new("UIGradient", rarityLabel)
	rGrad.Rotation = 90
	rGrad.Color = RARITY_GRADIENTS[rarity] or RARITY_GRADIENTS.Common
	local rStroke = Instance.new("UIStroke", rarityLabel)
	rStroke.Color = Color3.new(0, 0, 0)
	rStroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	rStroke.Thickness = 0.08
	rStroke.LineJoinMode = Enum.LineJoinMode.Round

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "PetNameLabel"
	nameLabel.LayoutOrder = 2
	nameLabel.Size = UDim2.new(1, 0, 0.29, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.Text = (if mutation and mutation ~= "" then (mutation .. " ") else "") .. PetLabels.speciesName(species)
	nameLabel.TextColor3 = (mutation and PetLabels.MutationColors[mutation]) or Color3.new(1, 1, 1)
	nameLabel.TextScaled = true
	nameLabel.Parent = bb
	local nStroke = Instance.new("UIStroke", nameLabel)
	nStroke.Color = Color3.new(0, 0, 0)
	nStroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	nStroke.Thickness = 0.08
	nStroke.LineJoinMode = Enum.LineJoinMode.Round

	local incomeLabel = Instance.new("TextLabel")
	incomeLabel.Name = "IncomeLabel"
	incomeLabel.LayoutOrder = 3
	incomeLabel.Size = UDim2.new(1, 0, 0.29, 0)
	incomeLabel.BackgroundTransparency = 1
	incomeLabel.Font = Enum.Font.FredokaOne
	incomeLabel.Text = "$" .. UITheme.FormatNumber(rate) .. "/s"
	incomeLabel.TextColor3 = Color3.fromRGB(48, 240, 56)
	incomeLabel.TextScaled = true
	incomeLabel.Parent = bb
	local iStroke = Instance.new("UIStroke", incomeLabel)
	iStroke.Color = Color3.new(0, 0, 0)
	iStroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	iStroke.Thickness = 0.08
	iStroke.LineJoinMode = Enum.LineJoinMode.Round

	return bb, incomeLabel
end

-- owner is the local player's snapshot entry. heldCFs is where each player's held pet was last drawn;
-- leave it out on the first sync so pets already in the pen do not hop in.
function PenPets.sync(riders: { any }, owner: any, heldCFs: { [number]: CFrame }?)
	local wanted: { [string]: boolean } = {}
	local index: { [string]: PenPetAgent } = {}
	for _, entry in ipairs(penPetRigs) do
		index[entry.key] = entry
	end
	for _, r in ipairs(riders) do
		local nestPos = r.Nest and r.Nest.Position
		if nestPos and r.PenSpecies then
			for idx, species in ipairs(r.PenSpecies) do
				local petId = r.PenPetIds and r.PenPetIds[idx] or tostring(idx)
				local key = r.PenId .. "|" .. r.UserId .. "|" .. petId
				wanted[key] = true
				local existingPet = index[key]
				local weight = (r.PenWeightKg and r.PenWeightKg[idx]) or (r.PenWeights and r.PenWeights[idx]) or 1
				local petScale = (r.PenScales and r.PenScales[idx]) or EggWeight.petScale(weight)
				if existingPet then
					local rate = r.PenIncome and r.PenIncome[idx] or existingPet.rate
					if existingPet.rate ~= rate then
						existingPet.rate = rate
						existingPet.label.Text = "$" .. UITheme.FormatNumber(rate) .. "/s"
					end
					existingPet.weight = weight
					if math.abs(existingPet.scale - petScale) > 0.005 then
						existingPet.scale = petScale
						ModelFactory.ScaleRig(existingPet.rig, petScale)
						local newGroundY = existingPet.rig.baseHipHeight + 0.12
						existingPet.groundY = newGroundY
						existingPet.pos = Vector3.new(existingPet.pos.X, newGroundY, existingPet.pos.Z)
						existingPet.center = Vector3.new(existingPet.center.X, newGroundY, existingPet.center.Z)
						existingPet.nestPos = Vector3.new(existingPet.nestPos.X, newGroundY, existingPet.nestPos.Z)
						existingPet.billboard.StudsOffset = Vector3.new(0, 4.4 * petScale, 0)
						if existingPet.prompt then
							existingPet.prompt.MaxActivationDistance = math.max(12, 9 + 3 * petScale)
						end
					end
				else
					local mine = r.UserId == Players.LocalPlayer.UserId
					local rig = ModelFactory.BuildAnimalRig(r.PenId .. "_" .. petId, species)
					ModelFactory.ScaleRig(rig, petScale)
					local mutation = r.PenMutations and r.PenMutations[idx]
					ModelFactory.Mutate(rig, mutation)
					for _, part in ipairs(rig.model:GetDescendants()) do
						if part:IsA("BasePart") and part ~= rig.root then
							part.CanQuery = true
						end
					end
					rig.model.Parent = layers.pets(r.UserId)
					local rate = r.PenIncome and r.PenIncome[idx] or 0
					local rarity = r.PenRarities and r.PenRarities[idx] or "Common"
					local bb, label = buildBillboard(rig.root, rarity, species, rate, petScale, mutation)
					local fb = PenLayout.Pens[r.PenId]
					local pastureCenter = fb and fb.pasture or nestPos
					local groundY = rig.baseHipHeight + 0.12
					local angle = (idx / math.max(1, #r.PenSpecies)) * math.pi * 2 + 0.4
					local drop = r.PenDrops and r.PenDrops[idx]
					local startPos = Vector3.new(pastureCenter.X + math.cos(angle) * 12, groundY, pastureCenter.Z + math.sin(angle) * 12)
					if typeof(drop) == "Vector3" then
						startPos = Vector3.new(drop.X, groundY, drop.Z)
					else
						-- Ensure initial spawn isn't inside the straw nest
						local fromNest = Vector3.new(startPos.X - nestPos.X, 0, startPos.Z - nestPos.Z)
						local keepOut = 10.5 + (petScale - 1) * 2.0
						if fromNest.Magnitude < keepOut then
							local push = (fromNest.Magnitude > 0.1 and fromNest.Unit or Vector3.xAxis) * (keepOut + 1.5)
							startPos = Vector3.new(nestPos.X + push.X, groundY, nestPos.Z + push.Z)
						end
					end
					local prompt: ProximityPrompt? = nil
					if mine then
						local pp = Instance.new("ProximityPrompt")
						pp.ActionText = "Pick up"
						pp.ObjectText = (mutation and mutation ~= "" and mutation .. " " or "") .. species
						pp.KeyboardKeyCode = Enum.KeyCode.E
						pp.HoldDuration = 0
						pp.MaxActivationDistance = math.max(12, 9 + 3 * petScale)
						pp.RequiresLineOfSight = false
						pp.Parent = rig.root
						pp.Triggered:Connect(function()
							NetworkAdapter.HoldPet(petId)
						end)
						prompt = pp
					end
					-- A pet that was just put down hops out of the player's hands.
					local hands = heldCFs and drop and heldCFs[r.UserId]
					table.insert(penPetRigs, {
						key = key,
						petId = petId,
						mine = mine,
						rate = rate,
						weight = weight,
						scale = petScale,
						billboard = bb,
						label = label,
						prompt = prompt,
						nextPay = os.clock() + 1 + idx * 0.23,
						hopFrom = hands and hands.Position or nil,
						hopAt = os.clock(),
						penId = r.PenId,
						rig = rig,
						center = Vector3.new(pastureCenter.X, groundY, pastureCenter.Z),
						nestPos = Vector3.new(nestPos.X, groundY, nestPos.Z),
						groundY = groundY,
						pos = startPos,
						yaw = angle + math.pi,
						target = startPos,
						state = "Idle",
						waitTimer = 0.9 + math.random() * 1.4,
						walkSpeed = 6.8 + math.random() * 4.2,
						curSpeed = 0,
						phase = idx * 1.7 + math.random() * 2,
					})
				end
			end
		end
	end
	for i = #penPetRigs, 1, -1 do
		local entry = penPetRigs[i]
		if not wanted[entry.key] then
			entry.rig.model:Destroy()
			table.remove(penPetRigs, i)
		elseif entry.prompt then
			entry.prompt.Enabled = owner ~= nil and not owner.CarriedEggId and not owner.Training and not owner.HeldPetId
		end
	end
end

local function wander(i: number, entry: PenPetAgent, dt: number)
	local stepDt = math.min(dt, 0.1)
	local petScale = entry.scale or 1
	local nestKeepOut = 10.5 + (petScale - 1) * 2.0
	if entry.state == "Idle" then
		entry.curSpeed = math.max(0, entry.curSpeed - stepDt * 18)
		entry.waitTimer -= stepDt
		if entry.waitTimer <= 0 then
			-- Pick a fresh random waypoint inside the fence and clear of the straw nest
			local picked = entry.pos
			for _ = 1, 10 do
				local a = math.random() * math.pi * 2
				local rad = 5 + math.sqrt(math.random()) * (WANDER_RADIUS - 5)
				local cand = Vector3.new(
					entry.center.X + math.cos(a) * rad,
					entry.groundY,
					entry.center.Z + math.sin(a) * rad
				)
				local dNest = Vector3.new(cand.X - entry.nestPos.X, 0, cand.Z - entry.nestPos.Z).Magnitude
				local dSelf = Vector3.new(cand.X - entry.pos.X, 0, cand.Z - entry.pos.Z).Magnitude
				if dNest >= nestKeepOut and dSelf >= 6 then
					picked = cand
					break
				end
			end
			entry.target = picked
			entry.walkSpeed = 6.8 + math.random() * 4.4
			entry.state = "Walk"
		end
	else
		-- Steer smoothly toward waypoint while avoiding straw nest & sibling pets
		local toTarget = Vector3.new(entry.target.X - entry.pos.X, 0, entry.target.Z - entry.pos.Z)
		local distToTarget = toTarget.Magnitude
		if distToTarget < 1.25 then
			entry.state = "Idle"
			entry.waitTimer = 1.4 + math.random() * 2.8
		else
			local dir = toTarget.Unit

			-- Softly steer around the straw nest
			local awayNest = Vector3.new(entry.pos.X - entry.nestPos.X, 0, entry.pos.Z - entry.nestPos.Z)
			if awayNest.Magnitude < nestKeepOut and awayNest.Magnitude > 0.05 then
				dir = (dir + awayNest.Unit * 1.4).Unit
			end

			-- Soft separation from other pets in the same pen
			for j, other in ipairs(penPetRigs) do
				if i ~= j and other.penId == entry.penId then
					local away = Vector3.new(entry.pos.X - other.pos.X, 0, entry.pos.Z - other.pos.Z)
					local minSep = 4.8 * ((petScale + (other.scale or 1)) * 0.5)
					if away.Magnitude < minSep and away.Magnitude > 0.05 then
						dir = (dir + away.Unit * 0.9).Unit
					end
				end
			end

			-- Smooth yaw rotation (Roblox forward is -Z, so yaw = atan2(-dir.X, -dir.Z))
			local desiredYaw = math.atan2(-dir.X, -dir.Z)
			local deltaYaw = math.atan2(math.sin(desiredYaw - entry.yaw), math.cos(desiredYaw - entry.yaw))
			entry.yaw += deltaYaw * math.min(1, stepDt * 5.5)

			entry.curSpeed = math.min(entry.walkSpeed, entry.curSpeed + stepDt * 16)
			local moveFwd = Vector3.new(-math.sin(entry.yaw), 0, -math.cos(entry.yaw))
			local nextPos = entry.pos + moveFwd * (entry.curSpeed * stepDt)

			-- Clamp strictly inside the fenced pasture radius
			-- (a pet put down near the fence may start further out and walks in)
			local fromCenter = Vector3.new(nextPos.X - entry.center.X, 0, nextPos.Z - entry.center.Z)
			local limit = math.max(WANDER_RADIUS, Vector3.new(entry.pos.X - entry.center.X, 0, entry.pos.Z - entry.center.Z).Magnitude)
			if fromCenter.Magnitude > limit then
				fromCenter = fromCenter.Unit * limit
				nextPos = Vector3.new(entry.center.X + fromCenter.X, entry.groundY, entry.center.Z + fromCenter.Z)
				entry.state = "Idle"
				entry.waitTimer = 1.2 + math.random() * 1.8
			end
			entry.pos = nextPos
		end
	end
end

local function present(entry: PenPetAgent, t: number, eye: Vector3)
	local petScale = entry.scale or 1
	local where = entry.pos
	if entry.hopFrom then
		local k = math.clamp((t - entry.hopAt) / 0.42, 0, 1)
		where = entry.hopFrom:Lerp(entry.pos, k) + Vector3.new(0, math.sin(k * math.pi) * 2.2, 0)
		if k >= 1 then
			entry.hopFrom = nil
			if entry.rig.model:IsDescendantOf(Workspace) then
				FX.poof(entry.pos - Vector3.new(0, entry.groundY * 0.7, 0), Color3.fromRGB(150, 255, 140))
				Sfx.at(entry.pos, "thud", 1.2, 0.5)
			end
		end
	end
	if entry.mine and layers.visible("OwnPets") and t >= entry.nextPay then
		entry.nextPay = t + 1
		if (eye - entry.pos).Magnitude < 85 then
			FX.number(entry.pos + Vector3.new(0, 2.6 * petScale, 0), "+$" .. UITheme.FormatNumber(entry.rate), Color3.fromRGB(38, 255, 18), 0.9, 0.9, 2.3, Color3.new(0, 0, 0))
		end
	end
	local cf = CFrame.new(where) * CFrame.Angles(0, entry.yaw, 0)
	-- Boost visual stride speed slightly so little legs trot adorably
	local animSpeed = (entry.curSpeed > 0.5) and math.max(12, entry.curSpeed * 1.6) or 0
	ModelFactory.AnimateRig(entry.rig, cf, t + entry.phase, animSpeed, 0)
end

-- Outline the pet under the mouse and show its weight beside the cursor.
local function updateHover()
	local hoveredEntry: PenPetAgent? = nil
	local mousePos = UserInputService:GetMouseLocation()
	local cam = Workspace.CurrentCamera
	if cam and #penPetRigs > 0 then
		local filterModels = {}
		for _, entry in ipairs(penPetRigs) do
			if entry.rig.model:IsDescendantOf(Workspace) then
				table.insert(filterModels, entry.rig.model)
			end
		end
		if #filterModels > 0 then
			penPetHoverParams.FilterDescendantsInstances = filterModels
			local ray = cam:ViewportPointToRay(mousePos.X, mousePos.Y)
			local hit = Workspace:Raycast(ray.Origin, ray.Direction * 180, penPetHoverParams)
			if hit and hit.Instance then
				for _, entry in ipairs(penPetRigs) do
					if entry.rig.model:IsDescendantOf(Workspace) and hit.Instance:IsDescendantOf(entry.rig.model) then
						hoveredEntry = entry
						break
					end
				end
			end
		end
	end
	if hoveredEntry then
		if penPetHoverHighlight.Adornee ~= hoveredEntry.rig.model then
			penPetHoverHighlight.Adornee = hoveredEntry.rig.model
		end
		penPetHoverHighlight.Enabled = true
		if penPetHoverWeightLabel then
			local wtText = tostring(hoveredEntry.weight) .. "Kg"
			if penPetHoverWeightLabel.Text ~= wtText then
				penPetHoverWeightLabel.Text = wtText
			end
			penPetHoverWeightLabel.Position = UDim2.fromOffset(mousePos.X + 18, mousePos.Y - 12)
			penPetHoverWeightLabel.Visible = true
		end
	else
		penPetHoverHighlight.Enabled = false
		if penPetHoverHighlight.Adornee ~= nil then
			penPetHoverHighlight.Adornee = nil
		end
		if penPetHoverWeightLabel then
			penPetHoverWeightLabel.Visible = false
		end
	end
end

function PenPets.step(dt: number, t: number)
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position or Vector3.zero
	for i, entry in ipairs(penPetRigs) do
		wander(i, entry, dt)
		present(entry, t, eye)
	end
	updateHover()
end

return PenPets
