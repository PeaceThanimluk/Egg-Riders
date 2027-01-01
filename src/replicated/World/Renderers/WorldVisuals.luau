--!strict
-- Egg Riders Client-Side 3D Visuals Renderer (Articulated Stud-Voxel Edition)
-- Driven by Snapshot (Boss, Field Nest, Egg, Riders, Nest) + Front-Yard Per-Player Training Dummies
-- with Over-the-Right-Shoulder Training Camera, Left-Click Pet Strike & 3D Straw Burst VFX.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local worldRoot = script.Parent.Parent
local modulesRoot = worldRoot.Parent
local interactablesDir = worldRoot:WaitForChild("Interactables")
local uiKitDir = modulesRoot:WaitForChild("UI"):WaitForChild("Kit")
local netDir = modulesRoot:WaitForChild("Net")
local modelsDir = modulesRoot:WaitForChild("Models")
local fxDir = modulesRoot:WaitForChild("FX")
local sharedMathDir = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math")

local UITheme = require(uiKitDir:WaitForChild("UITheme"))
local ModelFactory = require(modelsDir:WaitForChild("ModelFactory"))
local NetworkAdapter = require(netDir:WaitForChild("NetworkAdapter"))

local EggWeight = require(sharedMathDir:WaitForChild("EggWeight"))
local FieldNest = require(modelsDir:WaitForChild("FieldNest"))
local Pose = require(modelsDir:WaitForChild("RiderPose"))
local Bite = require(fxDir:WaitForChild("BiteFX"))
local FX = require(fxDir:WaitForChild("AttackFX"))
local Sfx = require(uiKitDir:WaitForChild("Sfx"))
local House = require(script.Parent:WaitForChild("HouseVisuals"))
local HouseSign = require(interactablesDir:WaitForChild("HouseSign"))
local Gates = require(script.Parent:WaitForChild("StageGates"))
local DummyStyles = require(modelsDir:WaitForChild("DummyStyles"))
local TrainRing = require(interactablesDir:WaitForChild("TrainRing"))
local PlaceGuide = require(interactablesDir:WaitForChild("PlaceGuide"))
local DummySign = require(interactablesDir:WaitForChild("DummySign"))
local BossPath = require(sharedMathDir:WaitForChild("BossPath"))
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
local trainingDummyGroup = Instance.new("Folder")
trainingDummyGroup.Name = "TrainingDummyGroup"
trainingDummyGroup.Parent = container
House.setup(container)
HouseSign.setup(container, NetworkAdapter.UpgradeHouse)
Gates.setup(container)
TrainRing.setup(trainingDummyGroup)
DummySign.setup(container, NetworkAdapter.UpgradeDummy)

local function makeBillboard(adornee: BasePart, offset: Vector3, text: string, color: Color3): (BillboardGui, TextLabel)
	local bb = Instance.new("BillboardGui")
	bb.Adornee = adornee
	bb.StudsOffset = offset
	bb.Size = UDim2.fromOffset(180, 40)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 450
	bb.Parent = adornee

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = UITheme.Colors.PanelBg
	bg.BackgroundTransparency = 0.18
	bg.Parent = bb
	UITheme.AddCorner(bg, 8)
	UITheme.AddStroke(bg, color, 2)

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = UITheme.Fonts.Heading
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextScaled = true
	lbl.Parent = bg
	UITheme.AddTextConstraint(lbl, 11, 16)

	return bb, lbl
end

local function setModelVisible(model: Model, visible: boolean)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Root" and d.Name ~= "EggCore" then
			local baseTr = (d:GetAttribute("BaseTransparency") :: number?) or 0
			d.Transparency = visible and baseTr or 1
		elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = visible
		end
	end
end

----------------------------------------------------------------------
-- 1-3. ONE BOSS, NEST AND FIELD EGG PER STAGE
----------------------------------------------------------------------
local HATCH_PROMPT_DISTANCE = 16
local EGG_PICKUP_DISTANCE = 13
local READY_BILLBOARD_MAX_DISTANCE = 50
local EGG_READY_COLOR = Color3.fromRGB(70, 245, 70)
local EGG_HATCHING_COLOR = Color3.fromRGB(205, 210, 218)
local MUTATION_COLORS: { [string]: Color3 } = {
	Silver = Color3.fromHex("E0EEFF"),
	Gold = Color3.fromHex("FFDA47"),
	Diamond = Color3.fromHex("67FFFF"),
	Rainbow = Color3.fromHex("FF8EEF"),
}

local BOSS_LOOK: { [number]: any } = {
	{ species = "ForestGolem", name = "Forest Golem", tag = Vector3.new(0, 9.4, 0), color = Color3.fromRGB(78, 255, 148), fx = Color3.fromRGB(78, 255, 148) },
	{ species = "DesertAnubis", name = "Anubis Guardian", tag = Vector3.new(0, 11.4, 0), color = Color3.fromRGB(74, 248, 240), fx = Color3.fromRGB(255, 206, 62) },
}
type ActiveBossStrike = {
	key: string,
	round: number,
	startAt: number,
	impactAt: number,
	reach: number,
	skill: string,
	userId: number?,
	impacted: boolean,
	warn: any?,
}
type StageVisual = {
	rig: ModelFactory.ArticulatedRig, species: string, look: any,
	hp: number?, recoil: number, alive: boolean, shown: boolean?, pos: Vector3,
	body: Vector3, yaw: number, dying: any?,
	activeStrike: ActiveBossStrike?, seenStrikeKey: string?,
	stepIdx: number?,
	nest: Model,
	nestOrigBounds: Vector3,
	nestAppliedScale: number,
	respawnAnchor: BasePart,
	respawnGui: BillboardGui,
	respawnName: TextLabel,
	respawnTimer: TextLabel,
}
type FieldEggVisual = {
	id: string, stage: number, eggType: string?, slotIndex: number?,
	model: Model, billboard: BillboardGui, titleLabel: TextLabel, weightLabel: TextLabel,
	pickUpBillboard: BillboardGui, pickUpLabel: TextLabel, pickUpStroke: UIStroke, pickUpScale: UIScale,
	pickUpShown: boolean, pickUpTweens: { Tween },
	highlight: Highlight, sparkles: ParticleEmitter, shellParts: { BasePart }, shellShown: boolean, prompt: ProximityPrompt,
	bottomOffset: number, topOffset: number, bounds: Vector3, weight: number, factor: number, appliedScale: number, shown: boolean?,
}
type SiteBaseOrig = {
	isModel: boolean,
	origBounds: Vector3,
	origScale: number,
	origPivot: CFrame,
	bottomY: number,
	pivotAboveBottom: number,
	appliedFactor: number,
}
local stageVisuals: { [number]: StageVisual } = {}
local fieldEggs: { [string]: FieldEggVisual } = {}
local forestSiteOrig: { [Instance]: SiteBaseOrig } = setmetatable({} :: any, { __mode = "k" })
local fallbackSiteNests: { [string]: { model: Model, origBounds: Vector3, appliedFactor: number, pos: Vector3 } } = {}
local cachedEggSitesFolders: { [number]: Instance } = {}

local function eggDisplayInfo(stage: number, eggType: string?): (string, Color3)
	local meta = eggType and ModelFactory.EGG_META[eggType]
	if meta then
		return meta.label, meta.color
	end
	if stage == 2 then
		return "Desert Egg", Color3.fromRGB(255, 224, 108)
	end
	return "Egg", Color3.new(1, 1, 1)
end

local STAGE_DECOR_NAMES: { [number]: string } = {
	[1] = "ForestDecor",
	[2] = "DesertDecor",
}

local function getEggSpawnSitesFolder(stage: number): Instance?
	local cached = cachedEggSitesFolders[stage]
	if cached and cached.Parent then
		return cached
	end
	local decorName = STAGE_DECOR_NAMES[stage]
	if not decorName then
		return nil
	end
	local map = Workspace:FindFirstChild("Map")
	local decor = map and map:FindFirstChild(decorName)
	local sites = decor and decor:FindFirstChild("EggSpawnSites")
	if sites then
		cachedEggSitesFolders[stage] = sites
	end
	return sites
end

local function resolveSiteTarget(child: Instance): Instance?
	if child:IsA("Model") or child:IsA("BasePart") then
		return child
	end
	return child:FindFirstChildOfClass("Model") or child:FindFirstChildWhichIsA("BasePart")
end

local function getStageSiteBySlot(stage: number, slotIndex: number): (Instance?, number)
	local folder = getEggSpawnSitesFolder(stage)
	if not folder then
		return nil, 0.45
	end
	local fallbackMatch: Instance? = nil
	local fallbackSeatY = 0.45
	for _, child in ipairs(folder:GetChildren()) do
		local seatY = child:GetAttribute("SeatY")
		local resolvedSeatY = if type(seatY) == "number" then seatY else 0.45
		if child:GetAttribute("SlotIndex") == slotIndex then
			return resolveSiteTarget(child), resolvedSeatY
		end
		if not fallbackMatch then
			local num = tonumber(child.Name:match("(%d+)$"))
			if num == slotIndex then
				fallbackMatch = resolveSiteTarget(child)
				fallbackSeatY = resolvedSeatY
			end
		end
	end
	return fallbackMatch, fallbackSeatY
end

local function ensureSiteOrig(target: Instance): SiteBaseOrig?
	local existing = forestSiteOrig[target]
	if existing then
		return existing
	end
	if target:IsA("Model") then
		local ok, bbCF, bbSize = pcall(function()
			return target:GetBoundingBox()
		end)
		if not ok or bbSize.Magnitude <= 0.001 then
			return nil
		end
		local origPivot = target:GetPivot()
		local origScale = target:GetScale()
		local bottomY = bbCF.Position.Y - bbSize.Y * 0.5
		local info: SiteBaseOrig = {
			isModel = true,
			origBounds = bbSize,
			origScale = origScale,
			origPivot = origPivot,
			bottomY = bottomY,
			pivotAboveBottom = origPivot.Position.Y - bottomY,
			appliedFactor = 1,
		}
		forestSiteOrig[target] = info
		return info
	elseif target:IsA("BasePart") then
		local origPivot = target.CFrame
		local bbSize = target.Size
		local bottomY = origPivot.Position.Y - bbSize.Y * 0.5
		local info: SiteBaseOrig = {
			isModel = false,
			origBounds = bbSize,
			origScale = 1,
			origPivot = origPivot,
			bottomY = bottomY,
			pivotAboveBottom = origPivot.Position.Y - bottomY,
			appliedFactor = 1,
		}
		forestSiteOrig[target] = info
		return info
	end
	return nil
end

local function applySiteBaseScale(target: Instance, factor: number): SiteBaseOrig?
	local orig = ensureSiteOrig(target)
	if not orig then
		return nil
	end
	local f = if factor > 0 then factor else 1
	if math.abs(orig.appliedFactor - f) <= 0.002 then
		return orig
	end
	orig.appliedFactor = f
	local p = orig.origPivot.Position
	local rot = orig.origPivot - p
	local newCF = CFrame.new(p.X, orig.bottomY + orig.pivotAboveBottom * f, p.Z) * rot
	if orig.isModel and target:IsA("Model") then
		local targetScale = orig.origScale * f
		if targetScale > 0 then
			target:ScaleTo(targetScale)
			target:PivotTo(newCF)
		end
	elseif target:IsA("BasePart") then
		target.Size = orig.origBounds * f
		target.CFrame = newCF
	end
	return orig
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

local function guardRingCenterTop(stage: number, fallback: Vector3): Vector3
	local decorName = STAGE_DECOR_NAMES[stage]
	local encName = if stage == 1 then "ForestBossEnclosure" elseif stage == 2 then "DesertBossEnclosure" else nil
	if decorName and encName then
		local map = Workspace:FindFirstChild("Map")
		local decor = map and map:FindFirstChild(decorName)
		local enc = decor and decor:FindFirstChild(encName)
		local ring = enc and enc:FindFirstChild("BossGuardRing")
		if ring and ring:IsA("Model") then
			local cf, sz = ring:GetBoundingBox()
			return Vector3.new(cf.Position.X, cf.Position.Y + sz.Y * 0.5, cf.Position.Z)
		elseif ring and ring:IsA("BasePart") then
			return Vector3.new(ring.Position.X, ring.Position.Y + ring.Size.Y * 0.5, ring.Position.Z)
		end
	end
	return fallback
end

local MOUNT_HP_GRAD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(248, 78, 78)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(228, 48, 48)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(182, 26, 32)),
})

local function formatSpeciesName(species: string): string
	return (species:gsub("(%l)(%u)", "%1 %2"))
end

local function buildMountHealthBar(rig: ModelFactory.ArticulatedRig, species: string, mutation: string?)
	local headMain = rig.model:FindFirstChild("HeadMain", true)
	local adornee: BasePart = if headMain and headMain:IsA("BasePart")
		then headMain
		else ((rig :: any).head or rig.root)
	local petScale = rig.petScale or 1

	local bb = Instance.new("BillboardGui")
	bb.Name = "MountHealthBillboard"
	bb.Adornee = adornee
	bb.AlwaysOnTop = true
	bb.StudsOffset = Vector3.new(0, 3.2 * petScale, 0)
	bb.Size = UDim2.fromScale(4.6, 1.55)
	bb.MaxDistance = READY_BILLBOARD_MAX_DISTANCE
	bb.Parent = adornee

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = bb

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "PetName"
	nameLabel.LayoutOrder = 1
	nameLabel.Size = UDim2.new(1, 0, 0.48, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.Text = (if mutation and mutation ~= "" then (mutation .. " ") else "") .. formatSpeciesName(species)
	nameLabel.TextColor3 = (mutation and MUTATION_COLORS[mutation]) or Color3.new(1, 1, 1)
	nameLabel.TextScaled = true
	nameLabel.Parent = bb
	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color = Color3.new(0, 0, 0)
	nameStroke.Thickness = 3
	nameStroke.LineJoinMode = Enum.LineJoinMode.Round
	nameStroke.Parent = nameLabel

	local barTrack = Instance.new("Frame")
	barTrack.Name = "BarTrack"
	barTrack.LayoutOrder = 2
	barTrack.Size = UDim2.new(0.92, 0, 0.46, 0)
	barTrack.BackgroundColor3 = Color3.fromRGB(48, 16, 20)
	barTrack.BorderSizePixel = 0
	barTrack.Parent = bb
	Instance.new("UICorner", barTrack).CornerRadius = UDim.new(0, 10)
	local barStroke = Instance.new("UIStroke")
	barStroke.Color = Color3.new(0, 0, 0)
	barStroke.Thickness = 3
	barStroke.LineJoinMode = Enum.LineJoinMode.Round
	barStroke.Parent = barTrack

	local barClip = Instance.new("Frame")
	barClip.Name = "BarClip"
	barClip.Size = UDim2.fromScale(1, 1)
	barClip.BackgroundTransparency = 1
	barClip.ClipsDescendants = true
	barClip.Parent = barTrack
	Instance.new("UICorner", barClip).CornerRadius = UDim.new(0, 10)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = barClip
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 8)
	local grad = Instance.new("UIGradient", fill)
	grad.Color = MOUNT_HP_GRAD
	grad.Rotation = 90

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Name = "HPLabel"
	hpLabel.Size = UDim2.fromScale(1, 1)
	hpLabel.BackgroundTransparency = 1
	hpLabel.Font = Enum.Font.FredokaOne
	hpLabel.Text = ""
	hpLabel.TextColor3 = Color3.new(1, 1, 1)
	hpLabel.TextScaled = true
	hpLabel.ZIndex = 3
	hpLabel.Parent = barTrack
	local hpPad = Instance.new("UIPadding", hpLabel)
	hpPad.PaddingTop = UDim.new(0, 2)
	hpPad.PaddingBottom = UDim.new(0, 2)
	local hpStroke = Instance.new("UIStroke")
	hpStroke.Color = Color3.new(0, 0, 0)
	hpStroke.Thickness = 2.5
	hpStroke.LineJoinMode = Enum.LineJoinMode.Round
	hpStroke.Parent = hpLabel

	return {
		gui = bb,
		fill = fill,
		hpLabel = hpLabel,
		lastRatio = -1,
	}
end

local function updateMountHealthBar(bar: any, hpVal: number?, maxHpVal: number?)
	if not bar or not maxHpVal or maxHpVal <= 0 then
		return
	end
	local maxHp = math.max(1, math.floor(maxHpVal + 0.5))
	local hp = math.clamp(math.floor((hpVal or maxHp) + 0.5), 0, maxHp)
	bar.gui.Enabled = hp > 0
	if hp <= 0 then
		return
	end
	local text = string.format("%d / %d HP", hp, maxHp)
	if bar.hpLabel.Text ~= text then
		bar.hpLabel.Text = text
	end
	local ratio = math.clamp(hp / maxHp, 0, 1)
	if math.abs(ratio - bar.lastRatio) > 0.0005 then
		bar.lastRatio = ratio
		bar.fill.Size = UDim2.fromScale(ratio, 1)
	end
end

local RARITY_GRADIENTS: { [string]: ColorSequence } = {
	Starter = ColorSequence.new(Color3.fromRGB(110, 225, 255), Color3.fromRGB(40, 155, 255)),
	Common = ColorSequence.new(Color3.fromRGB(235, 240, 248), Color3.fromRGB(175, 185, 200)),
	Uncommon = ColorSequence.new(Color3.fromRGB(105, 255, 125), Color3.fromRGB(30, 195, 70)),
	Rare = ColorSequence.new(Color3.fromRGB(65, 200, 255), Color3.fromRGB(25, 100, 255)),
	Epic = ColorSequence.new(Color3.fromRGB(220, 125, 255), Color3.fromRGB(145, 55, 245)),
	Legendary = ColorSequence.new(Color3.fromRGB(255, 235, 90), Color3.fromRGB(255, 145, 25)),
}

local function buildPenPetBillboard(root: BasePart, rarity: string, species: string, rate: number, petScale: number?, mutation: string?): (BillboardGui, TextLabel)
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
	nameLabel.Text = (if mutation and mutation ~= "" then (mutation .. " ") else "") .. formatSpeciesName(species)
	nameLabel.TextColor3 = (mutation and MUTATION_COLORS[mutation]) or Color3.new(1, 1, 1)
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

local function clearBossStrike(entry: StageVisual)
	local act = entry.activeStrike
	if act then
		if act.warn then
			act.warn.cancel()
		end
		entry.activeStrike = nil
	end
end

local function resolveBossSpecies(stage: number, bossId: string?): string
	local look = BOSS_LOOK[stage] or BOSS_LOOK[1]
	if type(bossId) == "string" and bossId ~= "" and bossId ~= "FrostDragon" then
		return bossId
	end
	return look.species
end

local function ensureStage(stage: number, bossId: string?): StageVisual
	local look = BOSS_LOOK[stage] or BOSS_LOOK[1]
	local wantSpecies = resolveBossSpecies(stage, bossId)
	local found = stageVisuals[stage]
	if found then
		if found.species ~= wantSpecies then
			clearBossStrike(found)
			found.rig.model:Destroy()
			local newRig = ModelFactory.BuildAnimalRig(string.format("Stage%02dBossVisual", stage), wantSpecies)
			newRig.model.Parent = container
			found.rig = newRig
			found.species = wantSpecies
			found.shown = nil
		end
		return found
	end
	local rig = ModelFactory.BuildAnimalRig(string.format("Stage%02dBossVisual", stage), wantSpecies)
	rig.model.Parent = container
	local nest = FieldNest.build(stage)
	local _, nestOrigBounds = nest:GetBoundingBox()

	local respawnAnchor = Instance.new("Part")
	respawnAnchor.Name = string.format("Stage%02dRespawnAnchor", stage)
	respawnAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
	respawnAnchor.Transparency = 1
	respawnAnchor.Anchored = true
	respawnAnchor.CanCollide = false
	respawnAnchor.CanQuery = false
	respawnAnchor.CanTouch = false
	respawnAnchor.Parent = container

	local respawnGui = Instance.new("BillboardGui")
	respawnGui.Name = "BossRespawnBillboard"
	respawnGui.Adornee = respawnAnchor
	respawnGui.AlwaysOnTop = true
	respawnGui.StudsOffset = Vector3.new(0, 6.5, 0)
	respawnGui.Size = UDim2.fromScale(12, 5.2)
	respawnGui.MaxDistance = 120
	respawnGui.Enabled = false
	respawnGui.Parent = respawnAnchor

	local respawnLayout = Instance.new("UIListLayout")
	respawnLayout.FillDirection = Enum.FillDirection.Vertical
	respawnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	respawnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	respawnLayout.SortOrder = Enum.SortOrder.LayoutOrder
	respawnLayout.Padding = UDim.new(0, -4)
	respawnLayout.Parent = respawnGui

	local respawnName = Instance.new("TextLabel")
	respawnName.Name = "BossNameLabel"
	respawnName.LayoutOrder = 1
	respawnName.Size = UDim2.new(1, 0, 0.58, 0)
	respawnName.BackgroundTransparency = 1
	respawnName.Font = Enum.Font.FredokaOne
	respawnName.Text = look.name or ("Stage " .. tostring(stage) .. " Boss")
	respawnName.TextColor3 = Color3.fromRGB(255, 55, 55)
	respawnName.TextScaled = true
	respawnName.Parent = respawnGui
	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color = Color3.new(0, 0, 0)
	nameStroke.Thickness = 3.5
	nameStroke.LineJoinMode = Enum.LineJoinMode.Round
	nameStroke.Parent = respawnName

	local respawnTimer = Instance.new("TextLabel")
	respawnTimer.Name = "RespawnTimerLabel"
	respawnTimer.LayoutOrder = 2
	respawnTimer.Size = UDim2.new(1, 0, 0.42, 0)
	respawnTimer.BackgroundTransparency = 1
	respawnTimer.Font = Enum.Font.FredokaOne
	respawnTimer.Text = ""
	respawnTimer.TextColor3 = Color3.new(1, 1, 1)
	respawnTimer.TextScaled = true
	respawnTimer.Parent = respawnGui
	local timerStroke = Instance.new("UIStroke")
	timerStroke.Color = Color3.new(0, 0, 0)
	timerStroke.Thickness = 3.5
	timerStroke.LineJoinMode = Enum.LineJoinMode.Round
	timerStroke.Parent = respawnTimer

	local entry: StageVisual = {
		rig = rig, species = wantSpecies, look = look,
		hp = nil, recoil = 0, alive = true, shown = nil, pos = Vector3.zero,
		body = Vector3.zero, yaw = math.pi, dying = nil,
		activeStrike = nil, seenStrikeKey = nil,
		stepIdx = nil,
		nest = nest,
		nestOrigBounds = nestOrigBounds,
		nestAppliedScale = 1,
		respawnAnchor = respawnAnchor,
		respawnGui = respawnGui,
		respawnName = respawnName,
		respawnTimer = respawnTimer,
	}
	stageVisuals[stage] = entry
	return entry
end

local function buildFieldEggVisual(id: string, stage: number, eggType: string?): FieldEggVisual
	local model, core = ModelFactory.BuildVoxelEgg("FieldEgg_" .. id, 1.0, stage, eggType)
	local shellCF, shellSize = model:GetBoundingBox()
	local pivotY = model:GetPivot().Position.Y
	local bottomOffset = pivotY - (shellCF.Position.Y - shellSize.Y * 0.5)
	local topOffset = (shellCF.Position.Y + shellSize.Y * 0.5) - pivotY
	local eggLabelText, eggLabelColor = eggDisplayInfo(stage, eggType)

	local bb = Instance.new("BillboardGui")
	bb.Name = "FieldEggBillboard"
	bb.Adornee = core
	bb.AlwaysOnTop = true
	bb.StudsOffset = Vector3.new(0, topOffset + 1.35, 0)
	bb.Size = UDim2.fromScale(7.8, 3.6)
	bb.MaxDistance = READY_BILLBOARD_MAX_DISTANCE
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
	setModelVisible(model, false)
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
		fe.billboard.MaxDistance = READY_BILLBOARD_MAX_DISTANCE
		fe.pickUpBillboard.StudsOffset = Vector3.new(0, topY + 5.1, 0)
		fe.pickUpBillboard.MaxDistance = 250
	end
end

-- Beaten bosses crumble into light from the feet up.
local DISSOLVE = 2.8
local function startDissolve(entry: StageVisual)
	local parts = {}
	local low, high = math.huge, -math.huge
	for _, p in ipairs(entry.rig.model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= entry.rig.root then
			low, high = math.min(low, p.Position.Y), math.max(high, p.Position.Y)
			table.insert(parts, { part = p, color = p.Color, y = p.Position.Y, gate = 0, drift = Vector3.new(math.random() - 0.5, 1, math.random() - 0.5) })
		end
	end
	local emitters = {}
	for i, item in ipairs(parts) do
		item.gate = 0.62 * (item.y - low) / math.max(0.1, high - low) + 0.2 * math.random()
		if i % 4 == 1 then
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(Color3.new(1, 1, 1), entry.look.fx)
			e.Size = NumberSequence.new(0.9, 0)
			e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.8, 1.6), NumberRange.new(2, 5), 14
			e.Acceleration, e.SpreadAngle, e.LightEmission = Vector3.new(0, 7, 0), Vector2.new(180, 180), 1
			e.Parent = item.part
			table.insert(emitters, e)
		end
	end
	entry.dying = { at = os.clock(), parts = parts, emitters = emitters }
end
local function endDissolve(entry: StageVisual)
	local d = entry.dying
	if not d then return end
	entry.dying = nil
	for _, item in ipairs(d.parts) do item.part.Color = item.color end
	for _, e in ipairs(d.emitters) do e:Destroy() end
end
local function stepDissolve(entry: StageVisual, t: number)
	local d = entry.dying
	local k = (t - d.at) / DISSOLVE
	if k >= 1 then
		setModelVisible(entry.rig.model, false)
		endDissolve(entry)
		return
	end
	for _, item in ipairs(d.parts) do
		local a = math.clamp((k * 1.02 - item.gate) / 0.2, 0, 1)
		item.part.Transparency = a
		if a > 0 then
			item.part.Color = item.color:Lerp(entry.look.fx, a)
			item.part.CFrame += item.drift * (a * a * 3.4)
		end
	end
	if k > 0.72 then
		for _, e in ipairs(d.emitters) do e.Enabled = false end
	end
end

local function showFieldEgg(entry: FieldEggVisual, visible: boolean)
	if entry.shown ~= visible then
		entry.shown = visible
		setModelVisible(entry.model, visible)
	end
end

----------------------------------------------------------------------
-- 4. FRONT-YARD PER-PLAYER TRAINING DUMMIES (Pen_01 .. Pen_07)
----------------------------------------------------------------------
local latestSnapshot: any = nil
local mountRigs: { [number]: any } = {}
local heldRigs: { [number]: any } = {}
local lastHeldCF: { [number]: CFrame } = {}
local synced = false
local fainted: { any } = {}
local faintSeen: { [number]: number } = {}
local lastMount: { id: string, hp: number }? = nil
local function rootOf(userId: number?): BasePart?
	local plr = userId and Players:GetPlayerByUserId(userId)
	local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end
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
local penPetHoverHighlight = Instance.new("Highlight")
penPetHoverHighlight.Name = "PenPetHoverHighlight"
penPetHoverHighlight.FillTransparency = 1
penPetHoverHighlight.OutlineColor = Color3.new(1, 1, 1)
penPetHoverHighlight.OutlineTransparency = 0
penPetHoverHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
penPetHoverHighlight.Enabled = false
penPetHoverHighlight.Parent = container
local penPetHoverParams = RaycastParams.new()
penPetHoverParams.FilterType = Enum.RaycastFilterType.Include
local penPetHoverWeightLabel: TextLabel? = nil
do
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
local nestEggs: { [string]: { model: Model, core: BasePart, prompt: ProximityPrompt, readyGui: BillboardGui, eggLabel: TextLabel, statusLabel: TextLabel, highlight: Highlight, ownerId: number, pos: Vector3, deadline: number, ready: boolean, weight: number, height: number, eggId: string, eggType: string?, eggName: string } } = {}
local lastPenSignature = ""

type DummyEntry = {
	penId: string,
	rig: ModelFactory.TrainingDummyRig,
	baseCF: CFrame,
	pos: Vector3,
	outward: Vector3,
	riderSpot: Vector3,
	wobbleAmp: number,
	wobblePhase: number,
	isOwner: boolean,
}

local trainingDummies: { [string]: DummyEntry } = {}
local trainDummyCallback: (() -> ())? = nil
local trainingStateChangedCallback: ((boolean) -> ())? = nil
local localTrainingActive = false
local localTrainingPenId: string? = nil
local lastStrikeAt = 0
local lastCameraTween: Tween? = nil
local priorCamera: Enum.CameraType? = nil
local savedCF: CFrame? = nil

local sharedFrontYardPlacement = require(game:GetService("ReplicatedStorage").Shared.Math.TrainingPlacement)
local FALLBACK_PENS: { [string]: { entrance: Vector3, pasture: Vector3 } } = {
	Pen_01 = { entrance = Vector3.new(-80.9, 0, -80.9), pasture = Vector3.new(-107.2, 0, -107.2) },
	Pen_02 = { entrance = Vector3.new(-114.3, 0, 0), pasture = Vector3.new(-151.5, 0, 0) },
	Pen_03 = { entrance = Vector3.new(-80.9, 0, 80.8), pasture = Vector3.new(-107.2, 0, 107.1) },
	Pen_04 = { entrance = Vector3.new(0, 0, 114.2), pasture = Vector3.new(0, 0, 151.5) },
	Pen_05 = { entrance = Vector3.new(80.8, 0, 80.8), pasture = Vector3.new(107.1, 0, 107.1) },
	Pen_06 = { entrance = Vector3.new(114.2, 0, -0.1), pasture = Vector3.new(151.5, 0, -0.1) },
	Pen_07 = { entrance = Vector3.new(80.8, 0, -80.9), pasture = Vector3.new(107.1, 0, -107.2) },
}
local function computeFrontYardPlacement(penId: string): (Vector3?, Vector3?, Vector3?)
	local d, o, r = sharedFrontYardPlacement(penId)
	local fb = FALLBACK_PENS[penId]
	if not fb then
		return d, o, r
	end
	local outward = Vector3.new(fb.entrance.X - fb.pasture.X, 0, fb.entrance.Z - fb.pasture.Z).Unit
	local screenRight = (-outward):Cross(Vector3.yAxis).Unit
	local dummyPos = Vector3.new(fb.entrance.X, 0.28, fb.entrance.Z) + screenRight * 23 + outward * 10
	-- A gate that has only partly streamed in measures wrong, so trust it only when it agrees with the map.
	if d and o and r and (d - dummyPos).Magnitude < 1.5 then
		return d, o, r
	end
	return dummyPos, outward, dummyPos + outward * 8.6
end
local Net = NetworkAdapter

-- Centre of a pen on the ground, the way out of it, and the axis across it.
local function penFrame(penId: string): (Vector3?, Vector3?, Vector3?)
	local fb = FALLBACK_PENS[penId]
	if not fb then
		return nil, nil, nil
	end
	local outward = Vector3.new(fb.entrance.X - fb.pasture.X, 0, fb.entrance.Z - fb.pasture.Z).Unit
	return Vector3.new(fb.pasture.X, 0.15, fb.pasture.Z), outward, outward:Cross(Vector3.yAxis)
end

-- Same rectangle the server checks before it accepts a placed pet.
function WorldVisuals.InsideOwnPen(): boolean
	local owner = latestSnapshot and latestSnapshot.Player
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not owner or not root or not root:IsA("BasePart") then
		return false
	end
	local center, outward, across = penFrame(owner.PenId)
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
	if owner then center, outward, across = penFrame(owner.PenId) end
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

local function ensureAllFrontYardDummies(localPenId: string?, localDummyLevel: number?)
	for i = 1, 7 do
		local penId = string.format("Pen_%02d", i)
		local isOwner = (localPenId ~= nil and penId == localPenId)
		local entry = trainingDummies[penId]
		if not entry then
			local dummyPos, outward, riderSpot = computeFrontYardPlacement(penId)
			if dummyPos and outward and riderSpot then
				local baseCF = CFrame.lookAt(dummyPos, dummyPos + outward)
				local rig = ModelFactory.BuildTrainingDummy("TrainingDummy_" .. penId)
				rig.model.Parent = trainingDummyGroup
				ModelFactory.AnimateTrainingDummy(rig, baseCF, 0, 0)

				entry = {
					penId = penId,
					rig = rig,
					baseCF = baseCF,
					pos = dummyPos,
					outward = outward,
					riderSpot = riderSpot,
					wobbleAmp = 0,
					wobblePhase = 0,
					isOwner = false,
				}
				trainingDummies[penId] = entry
			end
		end

		if entry then
			local anchor = entry.rig.promptPart
			local prompt = anchor:FindFirstChildOfClass("ProximityPrompt")
			local sign = anchor:FindFirstChildOfClass("BillboardGui")

			-- No prompt or name billboard: the owner just steps into the training circle (TrainRing).
			if prompt then
				prompt:Destroy()
			end
			if sign then
				sign:Destroy()
			end
			entry.isOwner = isOwner
		end
	end
end

-- Over-the-right-shoulder cinematic camera (matches Reference Image 2!)
local function setOverShoulderCamera(riderPos: Vector3, dummyPos: Vector3, animate: boolean)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if not priorCamera then
		priorCamera, savedCF = camera.CameraType, camera.CFrame.Rotation
	end
	camera.CameraType = Enum.CameraType.Scriptable

	local flatDir = Vector3.new(dummyPos.X - riderPos.X, 0, dummyPos.Z - riderPos.Z)
	local toDummy = (flatDir.Magnitude > 0.01) and flatDir.Unit or -Vector3.zAxis
	local rightVec = toDummy:Cross(Vector3.yAxis).Unit

	-- Camera sits behind & to the right of rider's shoulder, framing rider on bottom-right & dummy on left-center!
	local lookTarget = riderPos:Lerp(dummyPos,.55) + Vector3.new(0,3.45,0)
	local zoom = math.clamp(camera.ViewportSize.Y/math.max(1,camera.ViewportSize.X)*.88,1,2)
	local camPos = riderPos - toDummy * 6.6 + rightVec * 8 + Vector3.new(0,5.6,0)
	camPos = lookTarget+(camPos-lookTarget)*zoom
	local targetCF = CFrame.lookAt(camPos, lookTarget)

	if lastCameraTween then
		lastCameraTween:Cancel()
		lastCameraTween = nil
	end
	camera.Focus = CFrame.new(lookTarget)
	if animate then
		lastCameraTween = TweenService:Create(camera, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = targetCF,
		})
		lastCameraTween:Play()
	else
		camera.CFrame = targetCF
	end
end

local savedTrainHum: Humanoid? = nil
local basePlayerWalk = 16
local savedTrainJumpPower = 50
local savedTrainJumpHeight = 7.2
local lastSyncedMountedId: string? = nil

local function expectedWalkSpeed(owner: any): number
	if owner and owner.MountedPetId and owner.Pets then
		for _, pet in ipairs(owner.Pets) do
			if pet.Id == owner.MountedPetId and typeof(pet.Speed) == "number" and pet.Speed > 0 then
				return pet.Speed
			end
		end
	end
	return basePlayerWalk
end

local function setTrainingMovementLocked(locked: boolean, owner: any)
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if locked then
		if hum then
			if savedTrainHum ~= hum then
				savedTrainHum = hum
				savedTrainJumpPower = hum.JumpPower > 0 and hum.JumpPower or 50
				savedTrainJumpHeight = hum.JumpHeight > 0 and hum.JumpHeight or 7.2
			end
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.JumpHeight = 0
			hum.Jump = false
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		end
		if hrp and hrp:IsA("BasePart") then
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	else
		local targetHum = hum or savedTrainHum
		if targetHum and targetHum.Parent then
			targetHum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			targetHum.WalkSpeed = expectedWalkSpeed(owner)
			targetHum.JumpPower = savedTrainJumpPower
			targetHum.JumpHeight = savedTrainJumpHeight
		end
		savedTrainHum = nil
	end
end

local function restoreCamera()
	local camera = Workspace.CurrentCamera
	if lastCameraTween then
		lastCameraTween:Cancel()
		lastCameraTween = nil
	end
	if camera and priorCamera then
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if savedCF and root and root:IsA("BasePart") then
			camera.CFrame = CFrame.new(root.Position + Vector3.new(0, 1.5, 0)) * savedCF * CFrame.new(0, 0, 12)
		end
		camera.CameraType = priorCamera
		priorCamera, savedCF = nil, nil
	end
end

function WorldVisuals.SetTrainDummyCallback(cb: () -> ())
	trainDummyCallback = cb
end

local trainZoneCallback: (() -> boolean?)? = nil
function WorldVisuals.SetTrainZoneCallback(cb: () -> boolean?)
	trainZoneCallback = cb
end

function WorldVisuals.SetTrainingStateCallback(cb: (boolean) -> ())
	trainingStateChangedCallback = cb
end

function WorldVisuals.IsInTrainingMode(): boolean
	return localTrainingActive
end

function WorldVisuals.GetLocalDummyPosition(): Vector3?
	if not latestSnapshot or not latestSnapshot.Player then
		return nil
	end
	local entry = trainingDummies[latestSnapshot.Player.PenId]
	return entry and entry.pos or nil
end

function WorldVisuals.Swing()
	local entry = mountRigs[Players.LocalPlayer.UserId]
	if entry then
		entry.pose.biteAt = Workspace:GetServerTimeNow()
		entry.pose.target = nil
	end
end

-- Everything a hit needs to look like it came from this rider's pet.
local function strikeStyle(entry: any, userId: number, big: boolean?): any
	local own = userId == Players.LocalPlayer.UserId
	local text: string? = nil
	if own and latestSnapshot then
		for _, pet in latestSnapshot.Player.Pets do
			if pet.Id == latestSnapshot.Player.MountedPetId then
				text = tostring(pet.Damage) .. (big and "!" or "")
			end
		end
	end
	return { color = FX.colorOf(entry.species, entry.mutation), own = own, big = big, text = text }
end

function WorldVisuals.HitTrainingDummy(penId: string, style: any?)
	local entry = trainingDummies[penId]
	if not entry then
		return
	end
	entry.wobbleAmp = (style and style.big) and 1.5 or 1.0
	entry.wobblePhase = 0

	local outline = entry.rig.model:FindFirstChildOfClass("Highlight")
	if outline then
		outline.FillColor = style and style.color or Color3.fromRGB(255, 206, 72)
		outline.FillTransparency = 0.2
		TweenService:Create(outline, TweenInfo.new(0.22), { FillTransparency = 1 }):Play()
	end

	local hitOrigin = entry.pos + Vector3.new(0, 3.6, 0)
	if style then
		FX.impact(hitOrigin + entry.outward * 1.1, style)
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - hitOrigin).Magnitude < 160 then
		ModelFactory.SpawnStrawBurst(container, hitOrigin, -entry.outward)
	end
end

local pendingFirstStrike = false
local animatedBites: { [number]: number } = {}
local dummyNotifyCallback: ((string, boolean?) -> ())? = nil

function WorldVisuals.SetNotifyCallback(cb: (string, boolean?) -> ())
	dummyNotifyCallback = cb
end

function WorldVisuals.CancelPendingFirstStrike()
	pendingFirstStrike = false
end

function WorldVisuals.IsPointingAtOwnDummy(screenPos: Vector2): boolean
	local owner = latestSnapshot and latestSnapshot.Player
	if not owner then return false end
	local entry = trainingDummies[owner.PenId]
	local cam = Workspace.CurrentCamera
	if not (entry and entry.rig and entry.rig.model and cam) then return false end
	local ray = cam:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { entry.rig.model }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 180, params)
	return hit ~= nil
end

function WorldVisuals.TryClickOwnDummy(screenPos: Vector2): boolean
	if not WorldVisuals.IsPointingAtOwnDummy(screenPos) then
		return false
	end
	local owner = latestSnapshot and latestSnapshot.Player
	if not owner then return false end
	if owner.Training and owner.Training.Manual then
		WorldVisuals.StrikeTrainingDummy()
		return true
	end
	if owner.CarriedEggId then
		if dummyNotifyCallback then dummyNotifyCallback("Place your egg before training", true) end
		return true
	end
	if not owner.MountedPetId then
		if dummyNotifyCallback then dummyNotifyCallback("Mount your pet first! (Press R)", true) end
		return true
	end
	local dummyPos = (owner.Nest and owner.Nest.DummyPosition) or WorldVisuals.GetLocalDummyPosition()
	local char = Players.LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if dummyPos and hrp and hrp:IsA("BasePart") then
		if (hrp.Position - dummyPos).Magnitude > 15 then
			if dummyNotifyCallback then dummyNotifyCallback("Move within 15 studs of your Training Dummy", true) end
			return true
		end
	end
	pendingFirstStrike = true
	Net.TrainManual(owner.MountedPetId)
	return true
end

-- Both camera modes follow server-approved positions. Manual click-to-strike only (v0.6.0).
function WorldVisuals.EnterTrainingMode()
	if not localTrainingActive and trainDummyCallback then trainDummyCallback() end
end

function WorldVisuals.ExitTrainingMode()
	pendingFirstStrike = false
	local p = latestSnapshot and latestSnapshot.Player
	if p and p.Training and p.MountedPetId then
		Net.TrainManual(p.MountedPetId)
	end
end

function WorldVisuals.StrikeTrainingDummy(): boolean
	local p = latestSnapshot and latestSnapshot.Player
	local session = p and p.Training
	if not (session and session.Manual) then return false end
	local minInterval = math.max(0.45, session.Interval or 0.45)
	if os.clock() - lastStrikeAt < minInterval then return false end
	lastStrikeAt = os.clock()
	Net.StrikeDummy()
	return true
end

-- Left-click / Touch-tap: while in Training Mode -> StrikeDummy; outside -> Raycast own Dummy to start & strike!
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	if localTrainingActive then
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			WorldVisuals.StrikeTrainingDummy()
		end
	else
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			WorldVisuals.TryClickOwnDummy(Vector2.new(input.Position.X, input.Position.Y))
		end
	end
end)

local function syncPenPets(riders: { any })
	local wanted: { [string]: boolean } = {}
	local index: { [string]: PenPetAgent } = {}
	for _, entry in ipairs(penPetRigs) do
		index[entry.key] = entry
	end
	local owner = latestSnapshot and latestSnapshot.Player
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
					local bb, label = buildPenPetBillboard(rig.root, rarity, species, rate, petScale, mutation)
					local fb = FALLBACK_PENS[r.PenId]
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
							Net.HoldPet(petId)
						end)
						prompt = pp
					end
					-- A pet that was just put down hops out of the player's hands.
					local hands = synced and drop and lastHeldCF[r.UserId]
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

local function syncHeldPets(riders: { any })
	local wanted: { [number]: boolean } = {}
	for _, r in ipairs(riders) do
		if r.HeldSpecies then
			wanted[r.UserId] = true
			local heldScale = r.HeldScale or (r.HeldWeightKg and EggWeight.petScale(r.HeldWeightKg)) or 1
			local entry = heldRigs[r.UserId]
			if entry and (entry.species ~= r.HeldSpecies or entry.mutation ~= r.HeldMutation or math.abs((entry.scale or 1) - heldScale) > 0.005) then
				Pose.release(entry.pose)
				entry.rig.model:Destroy()
				entry = nil
			end
			if not entry then
				local rig = ModelFactory.BuildAnimalRig("Held_" .. r.UserId, r.HeldSpecies)
				ModelFactory.ScaleRig(rig, heldScale)
				ModelFactory.Mutate(rig, r.HeldMutation)
				rig.model.Parent = layers.pets(r.UserId)
				heldRigs[r.UserId] = {
					species = r.HeldSpecies, mutation = r.HeldMutation, scale = heldScale, rig = rig, since = os.clock(),
					pose = { joints = {} },
				}
				local plr = Players:GetPlayerByUserId(r.UserId)
				local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if synced and layers.pets(r.UserId).Parent and root and root:IsA("BasePart") then
					FX.poof(root.Position + Vector3.new(0, 3.5, 0), FX.colorOf(r.HeldSpecies, r.HeldMutation))
					Sfx.at(root.Position, "pop", 1.2, 0.45)
				end
			end
		end
	end
	for userId, entry in pairs(heldRigs) do
		if not wanted[userId] then
			Pose.release(entry.pose)
			entry.rig.model:Destroy()
			heldRigs[userId] = nil
		end
	end
end

local lastSession: number? = nil

function WorldVisuals.Sync(snapshot: any)
	latestSnapshot = snapshot
	if not snapshot then
		return
	end

	local owner = snapshot.Player
	local session = owner and owner.Training

	-- Keep all 7 front-yard dummies synced with per-player ownership
	ensureAllFrontYardDummies(owner and owner.PenId, owner and owner.Nest and owner.Nest.DummyLevel)
	local yard = owner and trainingDummies[owner.PenId]
	if yard then
		HouseSign.sync(owner, yard.pos, yard.outward)
	end

	local training = (session ~= nil and session.Manual == true)
	if localTrainingActive ~= training then
		localTrainingActive = training
		localTrainingPenId = if training then owner.PenId else nil
		setTrainingMovementLocked(training, owner)
		if trainingStateChangedCallback then trainingStateChangedCallback(training) end
	end
	if not training and owner then
		local char = Players.LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if owner.MountedPetId == nil and lastSyncedMountedId == nil and hum.WalkSpeed > 0 then
				basePlayerWalk = hum.WalkSpeed
			end
			if owner.MountedPetId ~= lastSyncedMountedId then
				hum.WalkSpeed = expectedWalkSpeed(owner)
			end
		end
		lastSyncedMountedId = owner.MountedPetId
	elseif training and owner then
		lastSyncedMountedId = owner.MountedPetId
	end
	if training and pendingFirstStrike then
		pendingFirstStrike = false
		lastStrikeAt = os.clock()
		Net.StrikeDummy()
	elseif not training and not owner.MountedPetId then
		pendingFirstStrike = false
	end
	if lastSession ~= (session and session.Started) then
		if session then setOverShoulderCamera(session.Spot,session.Target,true)
		else restoreCamera() end
	end
	lastSession = session and session.Started

	-- Boss & field nest for every stage
	for stage, boss in ipairs(snapshot.Bosses) do
		local entry = ensureStage(stage, boss.BossId)
		entry.pos = boss.Position
		local alive = boss.Status == "Alive"
		local before = entry.hp
		if synced and before and boss.HP < before then
			entry.recoil = 1.0
			local spot = entry.body + Vector3.new(0, stage == 2 and 9.5 or 7.5, 0)
			local loss = before - boss.HP
			task.delay(0.2, function()
				FX.number(spot, "-" .. loss, Color3.fromRGB(255, 92, 84), 1.25, 1)
			end)
			if not alive then
				Sfx.chime(entry.body, 0.32, 0.75)
			end
		end
		entry.hp, entry.alive = boss.HP, alive
		if not alive or not boss.StrikeAt then
			clearBossStrike(entry)
		elseif entry.activeStrike and entry.activeStrike.round ~= boss.Round then
			clearBossStrike(entry)
		end
		if entry.shown ~= alive then
			entry.shown = alive
			entry.stepIdx = nil
			clearBossStrike(entry)
			if alive then
				endDissolve(entry)
				entry.yaw = math.pi
				setModelVisible(entry.rig.model, true)
				if synced then FX.poof(boss.Position + Vector3.new(0, 4, 6), entry.look.fx) end
			elseif synced then
				startDissolve(entry)
			else
				setModelVisible(entry.rig.model, false)
			end
		end

		-- Stage 01 (Forest) & Stage 02 (Desert) use their 6 permanent authored nests in EggSpawnSites (and per-SlotIndex fallbacks);
		-- only show legacy single FieldNest for stages without 6 authored nests (or if an unslotted site egg spawns at boss.Position - 9Z)
		local useLegacyNest = (stage ~= 1 and stage ~= 2)
		local site = boss.Position + Vector3.new(0, 0, -9)
		if stage == 1 or stage == 2 then
			for _, e in ipairs(snapshot.Eggs or {}) do
				if e.Stage == stage
					and e.SlotIndex == nil
					and (e.Status == "Available" or e.Status == "Locked")
					and e.Position
					and ((e.Position - site) * Vector3.new(1, 0, 1)).Magnitude < 3.5 then
					useLegacyNest = true
					break
				end
			end
		end
		if useLegacyNest then
			if not entry.nest.Parent or entry.nest:GetPivot().Position ~= site then
				entry.nest:PivotTo(CFrame.new(site))
				entry.nest.Parent = container
			end
		elseif entry.nest.Parent then
			entry.nest.Parent = nil
		end
	end
	Gates.sync(owner and owner.StagesCleared or 0, #snapshot.Bosses, synced)
	local ownDummy = trainingDummies[owner.PenId]
	if ownDummy then
		DummySign.sync(owner, ownDummy.pos, ownDummy.outward)
	end

	-- Own pet took a blow: number, red pulse, shake.
	local mounted = nil
	for _, pet in ipairs(owner.Pets) do
		if pet.Id == owner.MountedPetId then mounted = pet end
	end
	local prior = lastMount
	if prior and synced then
		for _, pet in ipairs(owner.Pets) do
			local root = rootOf(owner.UserId)
			if pet.Id == prior.id and pet.HP < prior.hp and root then
				FX.number(root.Position + Vector3.new(0, 3.4, 0), "-" .. (prior.hp - pet.HP), Color3.fromRGB(255, 70, 70), 1.3, 1)
				FX.hurt(1)
				FX.shake(0.9, 0.3)
			end
		end
	end
	lastMount = mounted and { id = mounted.Id, hp = mounted.HP } or nil

	-- Riders: Mounts, Pen Pets, Incubating Nest Eggs
	local activePens: { [string]: boolean } = {}
	if snapshot.Riders then
		syncPenPets(snapshot.Riders)
		syncHeldPets(snapshot.Riders)
		local occupied: { [string]: boolean } = {}
		for _, rider in ipairs(snapshot.Riders) do
			occupied[rider.PenId] = true
			local center, outward, across = penFrame(rider.PenId)
			if center and outward and across and rider.Nest then
				local spot = center - outward * 20 + across * 27
				local plr = Players:GetPlayerByUserId(rider.UserId)
				House.sync(rider.PenId, rider.Nest.Capacity, CFrame.lookAt(spot, spot + outward), synced, rider.UserId, plr and plr.DisplayName or nil)
			end
		end
		House.keep(occupied)
		for penId, dummy in pairs(trainingDummies) do
			local level = 1
			for _, rider in ipairs(snapshot.Riders) do
				if rider.PenId == penId then level = rider.Nest.DummyLevel or 1 end
			end
			if DummyStyles.apply(dummy.rig, level) and synced then
				FX.explode(dummy.pos + Vector3.new(0, 3, 0), Color3.fromHex("FFE27A"), 1.4)
				Sfx.chime(dummy.pos, 0.3, 1)
			end
		end
		-- Riders whose pet just ran out of HP: keep the rig for its farewell.
		for _, rider in ipairs(snapshot.Riders) do
			local stamp = rider.FaintAt
			if stamp and faintSeen[rider.UserId] ~= stamp then
				faintSeen[rider.UserId] = stamp
				local mount = mountRigs[rider.UserId]
				if synced and mount and not rider.MountSpecies then
					Pose.release(mount.pose)
					if mount.hpBar and mount.hpBar.gui then
						mount.hpBar.gui:Destroy()
					end
					mountRigs[rider.UserId] = nil
					local halo = Instance.new("Part")
					halo.Name, halo.Shape, halo.Size = "Halo", Enum.PartType.Cylinder, Vector3.new(0.16, 1.9, 1.9)
					halo.Color, halo.Material, halo.Transparency = Color3.fromRGB(255, 236, 140), Enum.Material.Neon, 1
					halo.Anchored, halo.CanCollide, halo.CanQuery, halo.CanTouch = true, false, false, false
					halo.Parent = mount.rig.model
					local parts = {}
					for _, p in ipairs(mount.rig.model:GetDescendants()) do
						if p:IsA("BasePart") and p ~= halo and p ~= mount.rig.root and p.Transparency < 1 then
							table.insert(parts, { part = p, color = p.Color })
						end
					end
					mount.rig.rainbow = nil
					table.insert(fainted, { rig = mount.rig, base = mount.rig.root.CFrame, at = os.clock(), parts = parts, halo = halo })
					local spot = mount.rig.root.Position
					FX.impact(spot, { color = Color3.fromRGB(255, 90, 90), power = 1.2 })
					Sfx.at(spot, "thud", 0.7, 0.55)
					if rider.UserId == Players.LocalPlayer.UserId then
						FX.hurt(1.6)
						FX.shake(1.3, 0.5)
						if dummyNotifyCallback then dummyNotifyCallback("Your " .. mount.species .. " fainted! It wakes up in a few seconds", true) end
					end
				end
			end
		end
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
						local eggName = eggDisplayInfo(item.Stage, eggType)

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
						readyGui.MaxDistance = READY_BILLBOARD_MAX_DISTANCE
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

		local activeRiders: { [number]: boolean } = {}
		for _, rider in ipairs(snapshot.Riders) do
			if rider.MountSpecies then
				activeRiders[rider.UserId] = true
				local mountScale = rider.MountScale or (rider.MountWeightKg and EggWeight.petScale(rider.MountWeightKg)) or 1
				local existing = mountRigs[rider.UserId]
				if not existing
					or existing.species ~= rider.MountSpecies
					or existing.mutation ~= rider.MountMutation
					or math.abs((existing.scale or 1) - mountScale) > 0.005 then
					if existing then
						Pose.release(existing.pose)
						existing.rig.model:Destroy()
					end
					local rig = ModelFactory.BuildAnimalRig("Mount_" .. tostring(rider.UserId), rider.MountSpecies)
					ModelFactory.ScaleRig(rig, mountScale)
					ModelFactory.Mutate(rig, rider.MountMutation)
					rig.model.Parent = layers.pets(rider.UserId)
					local hpBar = buildMountHealthBar(rig, rider.MountSpecies, rider.MountMutation)
					mountRigs[rider.UserId] = {
						species = rider.MountSpecies,
						rig = rig,
						pose = Pose.attach(rig),
						mutation = rider.MountMutation,
						scale = mountScale,
						hpBar = hpBar,
					}
				end
				local current = mountRigs[rider.UserId]
				updateMountHealthBar(current.hpBar, rider.MountHP, rider.MountMaxHP)
				current.session, current.pen = rider.Training, rider.PenId
				if rider.BiteAt and animatedBites[rider.UserId] ~= rider.BiteAt then
					animatedBites[rider.UserId] = rider.BiteAt
					current.stamp = rider.BiteAt
					local nowServer = Workspace:GetServerTimeNow()
					local age = nowServer - rider.BiteAt
					local isFresh = (age >= -0.25 and age <= 0.45)
					current.pose.biteAt = isFresh and math.max(rider.BiteAt, nowServer - 0.08) or nil
					current.pose.target = rider.BiteTarget

					if current.pose.biteAt and rider.Training and rider.Training.Manual then
						local validStart = rider.BiteAt >= (rider.Training.Started - 0.05)
						local targetMatch = (rider.BiteTarget ~= nil and rider.Training.Target ~= nil)
							and ((rider.BiteTarget - rider.Training.Target).Magnitude <= 3.0)
						if validStart and targetMatch then
							local pen = rider.PenId
							local gainXP = (rider.UserId == Players.LocalPlayer.UserId and owner and owner.Training and owner.Training.LastGain) or nil
							local impactDelay = math.clamp(0.18 - math.max(0, age), 0.04, 0.18)
							task.delay(impactDelay, function()
								if current.session and current.session.Manual then
									local style = strikeStyle(current, rider.UserId)
									style.text = gainXP and ("+" .. tostring(gainXP) .. " XP") or nil
									WorldVisuals.HitTrainingDummy(pen, style)
								end
							end)
						end
					elseif current.pose.biteAt and rider.BiteTarget and not rider.Training then
						-- Boss or rival hit: land the effect on the near side of the target.
						local plr = Players:GetPlayerByUserId(rider.UserId)
						local target = rider.BiteTarget :: Vector3
						current.combo = (current.combo or 0) + 1
						local big = current.combo % 5 == 0
						task.delay(.2, function()
							local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
							local toward = root and (root.Position - target) * Vector3.new(1, 0, 1) or Vector3.zAxis
							local reach = 1
							local height = 0.5
							for _, stage in stageVisuals do
								if (stage.body - target).Magnitude < 6 then
									reach, height = 5.5, 5
								end
							end
							local spot = target + Vector3.new(0, height, 0) + (toward.Magnitude > 0.1 and toward.Unit * math.min(reach, toward.Magnitude) or Vector3.zero)
							local style = strikeStyle(current, rider.UserId, big)
							style.text, style.power = nil, 1.35
							FX.impact(spot, style)
						end)
					end
				end
				if not rider.Training then
					current.hit = 0
				end
			end
		end
		for userId, entry in pairs(mountRigs) do
			if not activeRiders[userId] then
				Pose.release(entry.pose)
				entry.rig.model:Destroy()
				mountRigs[userId] = nil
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

RunService.PreSimulation:Connect(function()
	local now, t = Workspace:GetServerTimeNow(), os.clock()
	for userId, entry in pairs(mountRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if char and root and root:IsA("BasePart") then
			local useSession = entry.session
			if useSession and useSession.Manual then useSession=nil end
			local hit = Pose.sample(entry.pose, char, root, useSession, t, now)
			if hit and hit > (entry.hit or 0) then
				WorldVisuals.HitTrainingDummy(entry.pen, strikeStyle(entry, userId, hit % 5 == 0))
			end
			entry.hit = hit
		end
	end
	for userId, entry in pairs(heldRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		if char then
			Pose.carry(entry.pose, char, t)
		end
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	if not latestSnapshot then
		return
	end
	local t, now = os.clock(), Workspace:GetServerTimeNow()

	-- 1. Bosses: stroll, chase via BossPath, skill-driven wind-up/telegraph/impact synced to StrikeImpactAt, crumble when beaten
	local myRoot = rootOf(Players.LocalPlayer.UserId)
	for stage, entry in stageVisuals do
		local boss = latestSnapshot.Bosses[stage]
		if boss and (entry.alive or entry.dying) then
			local at, walking = BossPath.at(boss, now)
			entry.recoil = math.max(0, entry.recoil - dt * 5.0)
			local face: Vector3? = walking and (boss.Path.To - boss.Path.From) or nil
			local wind, strike = 0, 0
			local activeSkill: string? = nil

			if entry.alive and boss.StrikeAt then
				local strikeKey = string.format("%d:%d:%.4f", stage, boss.Round or 0, boss.StrikeAt)
				if entry.activeStrike and entry.activeStrike.key ~= strikeKey then
					clearBossStrike(entry)
				end
				if entry.seenStrikeKey ~= strikeKey then
					entry.seenStrikeKey = strikeKey
					local impactAt = boss.StrikeImpactAt or (boss.StrikeAt + 0.55)
					if now < impactAt then
						local skill = boss.StrikeSkill or "BasicAttack"
						local reach = boss.StrikeReach or 17
						local warnColor = if skill == "SandCleave" then Color3.fromRGB(255, 198, 52)
							elseif skill == "StaffSlam" then Color3.fromRGB(72, 244, 236)
							elseif skill == "GroundSmash" then Color3.fromRGB(78, 255, 148)
							elseif skill == "HeavyStrike" then Color3.fromRGB(255, 128, 62)
							else Color3.fromRGB(255, 168, 72)
						local warn = FX.telegraph(reach, warnColor, boss.StrikeAt, impactAt, skill)
						entry.activeStrike = {
							key = strikeKey,
							round = boss.Round or 0,
							startAt = boss.StrikeAt,
							impactAt = impactAt,
							reach = reach,
							skill = skill,
							userId = boss.StrikeUserId,
							impacted = false,
							warn = warn,
						}
					end
				end
			else
				clearBossStrike(entry)
			end

			local act = entry.activeStrike
			if act then
				if not entry.alive or not boss.StrikeAt or act.round ~= (boss.Round or 0) then
					clearBossStrike(entry)
					act = nil
				else
					activeSkill = act.skill
					local victim = rootOf(act.userId)
					if victim and (not walking or now < act.impactAt + 0.35) then
						face = victim.Position - at
					end
					local windupDur = math.max(0.12, act.impactAt - act.startAt)
					if now < act.impactAt then
						local p = math.clamp((now - act.startAt) / windupDur, 0, 1)
						wind = math.sin(math.min(1, p / 0.85) * math.pi * 0.5)
						if p > 0.88 then
							local snap = (p - 0.88) / 0.12
							wind *= (1 - snap * 0.65)
							strike = snap * 0.65
						end
						if act.warn then
							act.warn.update(at, victim and victim.Position or nil, now)
						end
					else
						if not act.impacted then
							act.impacted = true
							if act.warn then
								act.warn.cancel()
								act.warn = nil
							end
							FX.bossSkillImpact(act.skill, at, victim and victim.Position or nil, entry.yaw, act.reach, entry.look.fx, myRoot)
						end
						local after = now - act.impactAt
						if after < 0.42 then
							if after < 0.12 then
								strike = 0.65 + (after / 0.12) * 0.35
							else
								strike = 1 - math.clamp((after - 0.12) / 0.30, 0, 1)
							end
						else
							clearBossStrike(entry)
						end
					end
				end
			end

			-- Patrol, pursuit and slams use one server path for every viewer.
			if (stage == 1 or stage == 2) and entry.alive and walking and myRoot and (myRoot.Position - at).Magnitude <= 56 then
				local stepRate = (stage == 2) and 6.2 or 5.6
				local stepIdx = math.floor(t * stepRate / math.pi)
				if entry.stepIdx ~= stepIdx then
					entry.stepIdx = stepIdx
					Sfx.at(at, "thud", stage == 2 and 0.56 or 0.46, 0.24)
				end
			end
			entry.body = at
			if face then
				local flat = (face :: Vector3) * Vector3.new(1, 0, 1)
				if flat.Magnitude > 0.1 then
					local want = math.atan2(-flat.X, -flat.Z)
					local delta = math.atan2(math.sin(want - entry.yaw), math.cos(want - entry.yaw))
					entry.yaw += delta * math.min(1, dt * 8)
				end
			end
			local slump = entry.dying and math.clamp((t - entry.dying.at) / 0.9, 0, 1) or 0
			local bossCF = CFrame.new(at + Vector3.new(0, entry.rig.baseHipHeight * (1 - slump * 0.25), 0))
				* CFrame.Angles(0, entry.yaw, 0) * CFrame.Angles(-slump * 0.2, 0, slump * 0.12)
			ModelFactory.AnimateRig(entry.rig, bossCF, t, walking and entry.alive and (stage == 2 and 12 or 9.5) or 0, entry.recoil, strike, wind, activeSkill)
			if entry.dying then stepDissolve(entry, t) end
		elseif entry.activeStrike then
			clearBossStrike(entry)
		end
		local showRespawn = boss ~= nil and not entry.alive and boss.RespawnAt ~= nil
		entry.respawnGui.Enabled = showRespawn
		if showRespawn and boss then
			local ringTop = guardRingCenterTop(stage, entry.pos)
			entry.respawnAnchor.CFrame = CFrame.new(ringTop)
			local displayName = (type(boss.DisplayName) == "string" and boss.DisplayName ~= "" and boss.DisplayName)
				or (type(boss.Name) == "string" and boss.Name ~= "" and boss.Name)
				or entry.look.name
				or ("Stage " .. tostring(stage) .. " Boss")
			if entry.respawnName.Text ~= displayName then
				entry.respawnName.Text = displayName
			end
			local timerText = UITheme.FormatTime(math.max(0, (boss.RespawnAt :: number) - now))
			if entry.respawnTimer.Text ~= timerText then
				entry.respawnTimer.Text = timerText
			end
		end
	end

	-- 1b. Fainted pets keel over, then float away as a little ghost
	for i = #fainted, 1, -1 do
		local item = fainted[i]
		local e = t - item.at
		if e > 2.5 then
			item.rig.model:Destroy()
			table.remove(fainted, i)
		else
			local fall = math.clamp(e / 0.42, 0, 1) ^ 2
			local ghost = math.clamp((e - 0.95) / 1.4, 0, 1)
			local cf = item.base * CFrame.new(0, -item.rig.baseHipHeight * 0.55 * fall * (1 - ghost) + ghost * 6, 0) * CFrame.Angles(0, ghost * 1.5, fall * (1 - ghost) * math.rad(92))
			ModelFactory.AnimateRig(item.rig, cf, t, 0, 0)
			for _, p in ipairs(item.parts) do
				p.part.Color = p.color:Lerp(Color3.fromRGB(226, 240, 255), math.max(fall * 0.35, math.clamp(ghost * 2, 0, 1)))
				p.part.Transparency = ghost > 0 and 0.35 + ghost * 0.65 or 0
			end
			item.halo.Transparency = ghost > 0 and ghost or 1
			item.halo.CFrame = CFrame.new(cf.Position + Vector3.new(0, item.rig.baseHipHeight * 1.55, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end

	-- 2. Field / Carried Voxel Eggs & Site Bases (keyed by egg.Id; Forest 6 sites scaled by SlotIndex, never under carrier)
	local lp = latestSnapshot.Player
	local maxUnlockedStage = (lp and lp.StagesCleared or 0) + 1
	local focusStage: number? = nil
	if myRoot and latestSnapshot.Bosses then
		local bestBossDist = math.huge
		for _, b in ipairs(latestSnapshot.Bosses) do
			if b.Stage <= maxUnlockedStage and b.Position then
				local bd = (b.Position - myRoot.Position).Magnitude
				if bd < bestBossDist then
					bestBossDist = bd
					focusStage = b.Stage
				end
			end
		end
	end

	-- Index eggs currently sitting on their spawn sites (Available / Locked only) & pick closest eligible pickup egg
	local slottedSiteEggs: { [number]: { [number]: any } } = { [1] = {}, [2] = {} }
	local stage2LegacySiteEgg: any = nil
	local closestInRangeId: string? = nil
	local closestInRangeDist = math.huge
	local closestAnyId: string? = nil
	local closestAnyDist = math.huge
	for _, egg in ipairs(latestSnapshot.Eggs) do
		local eStage = egg.Stage or 1
		if (egg.Status == "Available" or egg.Status == "Locked") and egg.Position ~= nil then
			if (eStage == 1 or eStage == 2) and egg.SlotIndex ~= nil then
				slottedSiteEggs[eStage][egg.SlotIndex] = egg
			elseif eStage == 2 then
				stage2LegacySiteEgg = egg
			end
		end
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
		for _, egg in ipairs(latestSnapshot.Eggs) do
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
	local chosenPickupId = closestInRangeId or closestAnyId

	-- Scale the 6 authored EggSpawnSites for BOTH Stage 01 (Forest) & Stage 02 (Desert), never under a carrier
	local siteInfoByStageSlot: { [number]: { [number]: { bottomY: number, baseFactor: number, seatY: number } } } = { [1] = {}, [2] = {} }
	local activeFallbackKeys: { [string]: boolean } = {}
	for stageIdx = 1, 2 do
		for slotIndex = 1, 6 do
			local siteEgg = slottedSiteEggs[stageIdx][slotIndex]
			local siteTarget, seatY = getStageSiteBySlot(stageIdx, slotIndex)
			if siteTarget then
				local orig = ensureSiteOrig(siteTarget)
				if orig then
					local factor = if siteEgg then EggWeight.baseScale(siteEgg.WeightKg or 1, orig.origBounds) else 1
					local updated = applySiteBaseScale(siteTarget, factor)
					if updated then
						siteInfoByStageSlot[stageIdx][slotIndex] = { bottomY = updated.bottomY, baseFactor = updated.appliedFactor, seatY = seatY }
					end
				end
			elseif siteEgg and siteEgg.Position then
				local fbKey = tostring(stageIdx) .. "_" .. tostring(slotIndex)
				activeFallbackKeys[fbKey] = true
				local fb = fallbackSiteNests[fbKey]
				if not fb then
					local m = FieldNest.build(stageIdx)
					local _, ob = m:GetBoundingBox()
					m.Parent = container
					fb = { model = m, origBounds = ob, appliedFactor = 1, pos = Vector3.new(siteEgg.Position.X, 0, siteEgg.Position.Z) }
					fallbackSiteNests[fbKey] = fb
				end
				local factor = EggWeight.baseScale(siteEgg.WeightKg or 1, fb.origBounds)
				if factor <= 0 then factor = 1 end
				local groundSite = Vector3.new(siteEgg.Position.X, 0, siteEgg.Position.Z)
				if math.abs(fb.appliedFactor - factor) > 0.002 or (fb.pos - groundSite).Magnitude > 0.1 then
					fb.appliedFactor = factor
					fb.pos = groundSite
					fb.model:ScaleTo(factor)
					fb.model:PivotTo(CFrame.new(groundSite))
				end
				siteInfoByStageSlot[stageIdx][slotIndex] = { bottomY = 0, baseFactor = fb.appliedFactor, seatY = 0.45 }
			end
		end
	end
	for fbKey, fb in pairs(fallbackSiteNests) do
		if not activeFallbackKeys[fbKey] then
			fb.model:Destroy()
			fallbackSiteNests[fbKey] = nil
		end
	end

	-- Scale legacy Stage 02 FieldNest only if an unslotted egg uses it
	local s2Stage = stageVisuals[2]
	if s2Stage and s2Stage.nest.Parent then
		local s2Factor = if stage2LegacySiteEgg then EggWeight.baseScale(stage2LegacySiteEgg.WeightKg or 1, s2Stage.nestOrigBounds) else 1
		if s2Factor <= 0 then s2Factor = 1 end
		local s2Site = if stage2LegacySiteEgg and stage2LegacySiteEgg.Position
			then Vector3.new(stage2LegacySiteEgg.Position.X, 0, stage2LegacySiteEgg.Position.Z)
			else Vector3.new(s2Stage.pos.X, 0, s2Stage.pos.Z - 9)
		if math.abs(s2Stage.nestAppliedScale - s2Factor) > 0.002 or (s2Stage.nest:GetPivot().Position - s2Site).Magnitude > 0.1 then
			s2Stage.nestAppliedScale = s2Factor
			s2Stage.nest:ScaleTo(s2Factor)
			s2Stage.nest:PivotTo(CFrame.new(s2Site))
		end
	end

	local seenFieldEggs: { [string]: boolean } = {}
	for _, egg in latestSnapshot.Eggs do
		local id = tostring(egg.Id or ("stage_" .. tostring(egg.Stage)))
		seenFieldEggs[id] = true
		local stage = egg.Stage or 1
		local wantEggType = egg.EggType or (stage == 1 and "MeadowEgg" or nil)
		local ownerId = if egg.Status == "Carried" then egg.CarrierUserId else nil
		local destination = layers.eggs(ownerId)

		local fe = fieldEggs[id]
		if not fe or fe.eggType ~= wantEggType or fe.stage ~= stage then
			if fe then
				for i = #fe.pickUpTweens, 1, -1 do
					fe.pickUpTweens[i]:Cancel()
					fe.pickUpTweens[i] = nil
				end
				fe.model:Destroy()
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
			local eggName = eggDisplayInfo(stage, wantEggType)
			fe.prompt.ObjectText = eggName .. " • " .. tostring(fe.weight) .. " kg"
		end

		local at: CFrame? = nil
		if egg.Status == "Carried" and egg.CarrierUserId then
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
				at = hrp.CFrame * CFrame.new(0, liftY, backZ) * CFrame.Angles(0, t * 1.6, 0)
			end
		elseif egg.Position then
			fe.billboard.Enabled = true
			applyFieldEggScale(fe, EggWeight.scale(fe.weight, fe.bounds))
			if egg.Status == "Dropped" then
				local dropY = if egg.Position.Y >= 0 and egg.Position.Y < 1.5 then egg.Position.Y else 0
				at = CFrame.new(egg.Position.X, dropY + fe.bottomOffset * fe.factor + 0.35 + math.sin(t * 3) * 0.22, egg.Position.Z) * CFrame.Angles(0, t * 1.1, 0)
			else
				local raised = if egg.Status == "Available" then 0.35 + 0.14 * math.sin(t * 3) else 0
				local stageSitesInfo = siteInfoByStageSlot[stage]
				local siteInfo = if stageSitesInfo and egg.SlotIndex then stageSitesInfo[egg.SlotIndex] else nil
				local baseGroundY = if siteInfo then siteInfo.bottomY else 0
				local baseFactor = if siteInfo then siteInfo.baseFactor elseif stage == 2 and s2Stage then s2Stage.nestAppliedScale else 1
				local seatY = if siteInfo then siteInfo.seatY else 0.45
				local nestBedY = baseGroundY + seatY * baseFactor
				at = CFrame.new(egg.Position.X, nestBedY + fe.bottomOffset * fe.factor + raised, egg.Position.Z) * CFrame.Angles(0, t * 0.62, 0)
			end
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
		fe.highlight.Enabled = eggReadyForPickup
		fe.sparkles.Enabled = eggReadyForPickup
		if eggReadyForPickup then
			if not fe.pickUpShown then
				fe.pickUpShown = true
				for i = #fe.pickUpTweens, 1, -1 do
					fe.pickUpTweens[i]:Cancel()
					fe.pickUpTweens[i] = nil
				end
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
				for i = #fe.pickUpTweens, 1, -1 do
					fe.pickUpTweens[i]:Cancel()
					fe.pickUpTweens[i] = nil
				end
			end
			fe.pickUpBillboard.Enabled = false
			if fe.shellShown then
				for _, sp in ipairs(fe.shellParts) do
					sp.Transparency = 1
				end
				fe.shellShown = false
			end
		end
		if at then
			fe.model:PivotTo(at)
		else
			fe.billboard.Enabled = false
			fe.pickUpBillboard.Enabled = false
			fe.pickUpShown = false
			fe.highlight.Enabled = false
			fe.sparkles.Enabled = false
			if fe.shellShown then
				for _, sp in ipairs(fe.shellParts) do
					sp.Transparency = 1
				end
				fe.shellShown = false
			end
		end
	end
	for id, fe in pairs(fieldEggs) do
		if not seenFieldEggs[id] then
			for i = #fe.pickUpTweens, 1, -1 do
				fe.pickUpTweens[i]:Cancel()
				fe.pickUpTweens[i] = nil
			end
			fe.model:Destroy()
			fieldEggs[id] = nil
		end
	end

	-- 3. Incubating Nest Eggs
	local localUserId = Players.LocalPlayer and Players.LocalPlayer.UserId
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

	-- 4. Mounted Companions (gallop + Left-Click attack lunge + BiteFX!)
	for userId, entry in pairs(mountRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local pose = entry.pose
			if pose.offset then
				local forward = hrp.CFrame.LookVector
				if userId == Players.LocalPlayer.UserId and localTrainingActive and localTrainingPenId then
					local d = trainingDummies[localTrainingPenId]
					if d then
						forward = d.pos - d.riderSpot
					end
				elseif entry.session then
					forward = entry.session.Target - entry.session.Spot
				end
				local flat = Vector3.new(forward.X, 0, forward.Z)
				local facing = CFrame.lookAt(hrp.Position, hrp.Position + (if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis))
				if pose.aim then
					facing = CFrame.new(hrp.Position) * pose.aim
				end
				ModelFactory.AnimateRig(entry.rig, facing * pose.offset, t, pose.speed, 0, pose.strike, pose.wind)
				Bite.update(pose, now)
			end
		end
	end

	-- 4b. Pets held overhead, legs paddling in the air
	for userId, entry in pairs(heldRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local rise = math.clamp((t - entry.since) / 0.22, 0, 1)
			local holdHeight = (entry.rig :: any).groundHipHeight or entry.rig.baseHipHeight
			local lift = 2.0 + holdHeight * 0.62
			local cf = hrp.CFrame * CFrame.new(0, lift * (0.35 + 0.65 * rise), -0.1) * CFrame.Angles(0, math.rad(90), math.sin(t * 6) * 0.05)
			lastHeldCF[userId] = cf
			ModelFactory.AnimateRig(entry.rig, cf, t, 13, 0)
		end
	end

	-- 4c. Step into the circle beside your own dummy to train
	local me = latestSnapshot.Player
	local ownDummy = me and trainingDummies[me.PenId]
	if localTrainingActive then
		local char = Players.LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if hum.WalkSpeed ~= 0 then hum.WalkSpeed = 0 end
			if hum.JumpPower ~= 0 then hum.JumpPower = 0 end
			if hum.JumpHeight ~= 0 then hum.JumpHeight = 0 end
			if hum.Jump then hum.Jump = false end
		end
	end

	if ownDummy then
		TrainRing.step(myRoot and myRoot.Position, ownDummy.pos, ownDummy.outward, me.Training ~= nil, dt, function()
			if trainZoneCallback then return trainZoneCallback() end
			return false
		end)
	end

	-- 4d. Placement guides: nest arrow for a carried egg, mouse circle for a held pet
	if me then
		PlaceGuide.egg(me.CarriedEggId ~= nil, nextEggSpot(me.Nest), myRoot)
		local point, fits = nil, false
		if me.HeldPetId and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and WorldVisuals.InsideOwnPen() then
			point, fits = WorldVisuals.PenPointAt(UserInputService:GetMouseLocation())
		end
		PlaceGuide.pet(point, fits)
	end

	-- 5. Training Dummies springy wobble
	for _, entry in pairs(trainingDummies) do
		if entry.wobbleAmp > 0.005 then
			entry.wobblePhase += dt * 22
			entry.wobbleAmp = math.max(0, entry.wobbleAmp - dt * 2.2)
			local wx = math.sin(entry.wobblePhase) * math.rad(20) * entry.wobbleAmp
			local wz = math.cos(entry.wobblePhase * 0.7) * math.rad(11) * entry.wobbleAmp
			ModelFactory.AnimateTrainingDummy(entry.rig, entry.baseCF, wx, wz)
		end
	end

	-- 6. Pen Pets playful wandering inside the fenced farm (walks, turns, rests & wags tail!)
	local wanderRadius = 22
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position or Vector3.zero
	for i, entry in ipairs(penPetRigs) do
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
					local rad = 5 + math.sqrt(math.random()) * (wanderRadius - 5)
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
				local limit = math.max(wanderRadius, Vector3.new(entry.pos.X - entry.center.X, 0, entry.pos.Z - entry.center.Z).Magnitude)
				if fromCenter.Magnitude > limit then
					fromCenter = fromCenter.Unit * limit
					nextPos = Vector3.new(entry.center.X + fromCenter.X, entry.groundY, entry.center.Z + fromCenter.Z)
					entry.state = "Idle"
					entry.waitTimer = 1.2 + math.random() * 1.8
				end
				entry.pos = nextPos
			end
		end

		local where = entry.pos
		if entry.hopFrom then
			local k = math.clamp((t - entry.hopAt) / 0.42, 0, 1)
			where = entry.hopFrom:Lerp(entry.pos, k) + Vector3.new(0, math.sin(k * math.pi) * 2.2, 0)
			if k >= 1 then
				entry.hopFrom = nil
				FX.poof(entry.pos - Vector3.new(0, entry.groundY * 0.7, 0), Color3.fromRGB(150, 255, 140))
				Sfx.at(entry.pos, "thud", 1.2, 0.5)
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

	-- 7. Base Pet Mouse Hover Highlight + Mouse-Following Weight Label
	local hoveredEntry: PenPetAgent? = nil
	local mousePos = UserInputService:GetMouseLocation()
	local cam = Workspace.CurrentCamera
	if cam and #penPetRigs > 0 then
		local filterModels = table.create(#penPetRigs)
		for idx, entry in ipairs(penPetRigs) do
			filterModels[idx] = entry.rig.model
		end
		penPetHoverParams.FilterDescendantsInstances = filterModels
		local ray = cam:ViewportPointToRay(mousePos.X, mousePos.Y)
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 180, penPetHoverParams)
		if hit and hit.Instance then
			for _, entry in ipairs(penPetRigs) do
				if hit.Instance:IsDescendantOf(entry.rig.model) then
					hoveredEntry = entry
					break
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
end)

return WorldVisuals

