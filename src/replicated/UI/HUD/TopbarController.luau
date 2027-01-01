--!strict
-- Client-only TopbarPlus v3.5.0 integration for Egg-Riders.
-- Manages Topbar icons independently from screen/panel UI modules and synchronizes
-- the Settings button state cleanly with the existing SettingsPanel modal.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type TopbarCallbacks = {
	canOpen: (() -> boolean)?,
	onOpen: () -> (),
	onClose: () -> (),
}

local TopbarController = {}

local initialized = false
local syncing = false
local settingsIcon: any = nil
local activeCallbacks: TopbarCallbacks? = nil

-- Center-hole colors matched to IconSpot/IconButton fill across icon states.
local HOLE_COLOR_DESELECTED = Color3.fromRGB(18, 18, 21)
local HOLE_COLOR_VIEWING = Color3.fromRGB(33, 34, 39)
local HOLE_COLOR_SELECTED = Color3.fromRGB(60, 62, 72)

local function buildFlatGear(icon: any)
	local iconSpot = icon:getInstance("IconSpot")
	if not iconSpot then
		return
	end

	local existingGear = iconSpot:FindFirstChild("SettingsGear")
	if existingGear then
		existingGear:Destroy()
	end

	local gear = Instance.new("Frame")
	gear.Name = "SettingsGear"
	gear.AnchorPoint = Vector2.new(0.5, 0.5)
	gear.Position = UDim2.fromScale(0.5, 0.5)
	gear.Size = UDim2.fromScale(0.62, 0.62)
	gear.BackgroundTransparency = 1
	gear.BorderSizePixel = 0
	gear.Active = false
	gear.ZIndex = 15

	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Name = "GearRatio"
	ratio.AspectRatio = 1
	ratio.Parent = gear

	-- 6 flat white teeth at 0°, 60°, 120°, 180°, 240°, 300° via 3 crossing rounded bars.
	for index, angle in { 0, 60, 120 } do
		local tooth = Instance.new("Frame")
		tooth.Name = "GearTooth" .. tostring(index)
		tooth.AnchorPoint = Vector2.new(0.5, 0.5)
		tooth.Position = UDim2.fromScale(0.5, 0.5)
		tooth.Size = UDim2.fromScale(0.28, 1)
		tooth.Rotation = angle
		tooth.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		tooth.BorderSizePixel = 0
		tooth.Active = false
		tooth.ZIndex = 1

		local toothCorner = Instance.new("UICorner")
		toothCorner.Name = "GearToothCorner" .. tostring(index)
		toothCorner.CornerRadius = UDim.new(0.22, 0)
		toothCorner.Parent = tooth

		tooth.Parent = gear
	end

	local ring = Instance.new("Frame")
	ring.Name = "GearRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.72, 0.72)
	ring.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	ring.BorderSizePixel = 0
	ring.Active = false
	ring.ZIndex = 2

	local ringCorner = Instance.new("UICorner")
	ringCorner.Name = "GearRingCorner"
	ringCorner.CornerRadius = UDim.new(1, 0)
	ringCorner.Parent = ring
	ring.Parent = gear

	local hole = Instance.new("Frame")
	hole.Name = "GearHole"
	hole.AnchorPoint = Vector2.new(0.5, 0.5)
	hole.Position = UDim2.fromScale(0.5, 0.5)
	hole.Size = UDim2.fromScale(0.35, 0.35)
	hole.BackgroundColor3 = HOLE_COLOR_DESELECTED
	hole.BorderSizePixel = 0
	hole.Active = false
	hole.ZIndex = 3

	local holeCorner = Instance.new("UICorner")
	holeCorner.Name = "GearHoleCorner"
	holeCorner.CornerRadius = UDim.new(1, 0)
	holeCorner.Parent = hole
	hole.Parent = gear

	gear.Parent = iconSpot

	local function syncHoleColor()
		if icon.isSelected then
			hole.BackgroundColor3 = HOLE_COLOR_SELECTED
		elseif icon.isViewing then
			hole.BackgroundColor3 = HOLE_COLOR_VIEWING
		else
			hole.BackgroundColor3 = HOLE_COLOR_DESELECTED
		end
	end

	if icon.janitor then
		icon.janitor:add(icon.stateChanged:Connect(syncHoleColor))
		icon.janitor:add(icon.viewingStarted:Connect(syncHoleColor))
		icon.janitor:add(icon.viewingEnded:Connect(syncHoleColor))
	else
		icon.stateChanged:Connect(syncHoleColor)
		icon.viewingStarted:Connect(syncHoleColor)
		icon.viewingEnded:Connect(syncHoleColor)
	end
	syncHoleColor()
end

local function createSettingsIcon(Icon: any): any
	-- Reuse an existing icon if one already exists under TopbarPlus to guarantee zero duplicates.
	local existing = Icon.getIcon("Settings")
	if existing then
		return existing
	end

	local icon = Icon.new()
	icon:setName("Settings")
	icon:align("Left")
	icon:modifyTheme({
		{ "IconImage", "Image", "" },
		{ "IconImage", "Visible", false },
		{ "IconSpot", "BackgroundColor3", Color3.fromRGB(255, 255, 255), "Deselected" },
		{ "IconSpot", "BackgroundTransparency", 1, "Deselected" },
		{ "IconSpot", "BackgroundColor3", Color3.fromRGB(208, 217, 251), "Selected" },
		{ "IconSpot", "BackgroundTransparency", 0.78, "Selected" },
	})
	buildFlatGear(icon)
	icon:setCaption("Settings")
	icon:autoDeselect(true)
	-- Main.client.luau runs once in StarterPlayerScripts (ResetOnSpawn = false), so preserve icon across respawns.
	icon:setDestroyOnRespawn(false)

	icon.selected:Connect(function()
		if syncing then
			return
		end
		local cb = activeCallbacks
		if cb and cb.canOpen and not cb.canOpen() then
			syncing = true
			icon:deselect("Blocked", icon)
			syncing = false
			return
		end
		if cb then
			cb.onOpen()
		end
	end)

	icon.deselected:Connect(function()
		if syncing then
			return
		end
		local cb = activeCallbacks
		if cb then
			cb.onClose()
		end
	end)

	return icon
end

function TopbarController.init(callbacks: TopbarCallbacks)
	assert(RunService:IsClient(), "TopbarController must only be initialized on the client")
	activeCallbacks = callbacks
	if initialized and settingsIcon and not settingsIcon.isDestroyed then
		return settingsIcon
	end
	initialized = true

	local iconModule = ReplicatedStorage:WaitForChild("Icon")
	local Icon = require(iconModule) :: any
	settingsIcon = createSettingsIcon(Icon)
	return settingsIcon
end

function TopbarController.setSettingsOpen(isOpen: boolean)
	if not settingsIcon or settingsIcon.isDestroyed then
		return
	end
	if settingsIcon.isSelected == isOpen then
		return
	end
	syncing = true
	if isOpen then
		settingsIcon:select("ExternalSync", settingsIcon)
	else
		settingsIcon:deselect("ExternalSync", settingsIcon)
	end
	syncing = false
end

function TopbarController.getSettingsIcon(): any
	return settingsIcon
end

return TopbarController
