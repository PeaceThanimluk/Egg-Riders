--!strict
-- Egg Riders Client UI Controller (Glossy 3D Icon Edition — NetworkNames v0.2.0)
-- Responsive for PC & Mobile using Scale + Constraints + UserInputService.PreferredInput

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local hudGui = playerGui:WaitForChild("EggRidersHUD") :: ScreenGui

local modulesRoot = ReplicatedStorage:WaitForChild("Modules")
local UITheme = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("UITheme"))
local NetworkAdapter = require(modulesRoot:WaitForChild("Net"):WaitForChild("NetworkAdapter"))
local WorldVisuals = require(modulesRoot:WaitForChild("World"):WaitForChild("Renderers"):WaitForChild("WorldVisuals"))

for _, child in ipairs(hudGui:GetChildren()) do
	child:Destroy()
end

local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Size = UDim2.fromScale(1, 1)
root.Parent = hudGui
UITheme.AddPadding(root, 44, 14, 14, 14)

-- Keybind hints controlled by UserInputService.PreferredInput
local keyHintLabels: { TextLabel } = {}
local function registerKeyHint(label: TextLabel)
	table.insert(keyHintLabels, label)
end

local function applyPreferredInput()
	local showKeys = (UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse)
	for _, lbl in ipairs(keyHintLabels) do
		lbl.Visible = showKeys
	end
end

-- Glossy text button (for modals & standard actions)
local function createButton(props: {
	name: string,
	text: string,
	color: Color3,
	size: UDim2,
	parent: Instance,
	keyHint: string?,
	iconKey: string?,
	layoutOrder: number?,
}): (TextButton, ImageLabel?, TextLabel?)
	local btn = Instance.new("TextButton")
	btn.Name = props.name
	btn.Size = props.size
	btn.BackgroundColor3 = props.color
	btn.AutoButtonColor = false
	btn.Text = props.iconKey and "" or props.text
	btn.Font = UITheme.Fonts.Heading
	btn.TextColor3 = UITheme.Colors.TextPrimary
	btn.TextScaled = true
	btn.LayoutOrder = props.layoutOrder or 0
	btn.Parent = props.parent
	UITheme.AddCorner(btn, 12)
	UITheme.AddStroke(btn, UITheme.Colors.StrokeDark, 2.5)
	UITheme.AddGlossGradient(btn, Color3.new(1, 1, 1), Color3.fromRGB(215, 222, 235))
	UITheme.BindButtonFeedback(btn)

	local iconImg: ImageLabel? = nil
	local textLbl: TextLabel? = nil

	if props.iconKey then
		UITheme.AddPadding(btn, 5, 5, 8, 8)
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromScale(1, 1)
		row.Parent = btn

		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Padding = UDim.new(0, 6)
		layout.Parent = row

		iconImg = UITheme.CreateIcon(props.iconKey, UDim2.fromOffset(30, 30), row)
		iconImg.LayoutOrder = 1

		textLbl = Instance.new("TextLabel")
		textLbl.Name = "Label"
		textLbl.BackgroundTransparency = 1
		textLbl.Size = UDim2.new(1, -38, 1, 0)
		textLbl.Font = UITheme.Fonts.Heading
		textLbl.Text = props.text
		textLbl.TextColor3 = UITheme.Colors.TextPrimary
		textLbl.TextStrokeTransparency = 0.35
		textLbl.TextScaled = true
		textLbl.LayoutOrder = 2
		textLbl.Parent = row
		UITheme.AddTextConstraint(textLbl, 12, 18)
	else
		UITheme.AddPadding(btn, 6, 6, 10, 10)
		UITheme.AddTextConstraint(btn, 11, 17)
	end

	if props.keyHint then
		local badge = Instance.new("TextLabel")
		badge.Name = "KeyHint"
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, 5, 0, -5)
		badge.Size = UDim2.fromOffset(22, 22)
		badge.BackgroundColor3 = UITheme.Colors.PanelBg
		badge.Font = UITheme.Fonts.Bold
		badge.Text = props.keyHint
		badge.TextColor3 = UITheme.Colors.Gold
		badge.TextSize = 12
		badge.ZIndex = btn.ZIndex + 2
		badge.Parent = btn
		UITheme.AddCorner(badge, 7)
		UITheme.AddStroke(badge, UITheme.Colors.StrokeGold, 1.8)
		registerKeyHint(badge)
	end

	return btn, iconImg, textLbl
end

-- Glossy Square Icon Sidebar Button (Simulator Style)
local function createIconTile(props: {
	name: string,
	label: string,
	iconKey: string,
	topColor: Color3,
	bottomColor: Color3,
	parent: Instance,
	layoutOrder: number,
}): (TextButton, TextLabel?)
	local btn = Instance.new("TextButton")
	btn.Name = props.name
	btn.Size = UDim2.fromOffset(66, 66)
	btn.BackgroundColor3 = props.topColor
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.LayoutOrder = props.layoutOrder
	btn.Parent = props.parent
	UITheme.AddCorner(btn, 14)
	UITheme.AddStroke(btn, UITheme.Colors.StrokeDark, 2.5)
	UITheme.AddGlossGradient(btn, Color3.new(1, 1, 1), props.bottomColor)
	UITheme.BindButtonFeedback(btn)

	local icon = UITheme.CreateIcon(props.iconKey, UDim2.fromOffset(42, 42), btn)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 4)

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Caption"
	lbl.AnchorPoint = Vector2.new(0.5, 1)
	lbl.Position = UDim2.new(0.5, 0, 1, -2)
	lbl.Size = UDim2.new(1, -6, 0, 18)
	lbl.BackgroundTransparency = 1
	lbl.Font = UITheme.Fonts.Heading
	lbl.Text = props.label
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeTransparency = 0.25
	lbl.TextScaled = true
	lbl.Parent = btn
	UITheme.AddTextConstraint(lbl, 10, 14)

	local countBadge = Instance.new("TextLabel")
	countBadge.Name = "CountBadge"
	countBadge.AnchorPoint = Vector2.new(1, 0)
	countBadge.Position = UDim2.new(1, 5, 0, -5)
	countBadge.Size = UDim2.fromOffset(24, 20)
	countBadge.BackgroundColor3 = UITheme.Colors.Coral
	countBadge.Font = UITheme.Fonts.Bold
	countBadge.Text = "0"
	countBadge.TextColor3 = Color3.new(1, 1, 1)
	countBadge.TextSize = 11
	countBadge.Visible = false
	countBadge.ZIndex = 5
	countBadge.Parent = btn
	UITheme.AddCorner(countBadge, 8)
	UITheme.AddStroke(countBadge, UITheme.Colors.StrokeDark, 1.8)

	return btn, countBadge
end

----------------------------------------------------------------------
-- 1. TOP-LEFT RESOURCE BAR & GLOSSY ICON SIDEBAR
----------------------------------------------------------------------
local topLeft = Instance.new("Frame")
topLeft.Name = "TopLeft"
topLeft.BackgroundTransparency = 1
topLeft.Size = UDim2.new(0.35, 0, 0.55, 0)
topLeft.Parent = root

local topLeftLayout = Instance.new("UIListLayout")
topLeftLayout.FillDirection = Enum.FillDirection.Vertical
topLeftLayout.SortOrder = Enum.SortOrder.LayoutOrder
topLeftLayout.Padding = UDim.new(0, 10)
topLeftLayout.Parent = topLeft

-- Resource Pill with CashStack + CashBill icons
local resourceBar = Instance.new("Frame")
resourceBar.Name = "ResourceBar"
resourceBar.Size = UDim2.new(0, 265, 0, 46)
resourceBar.BackgroundColor3 = UITheme.Colors.PanelBg
resourceBar.BackgroundTransparency = 0.06
resourceBar.LayoutOrder = 1
resourceBar.Parent = topLeft
UITheme.AddCorner(resourceBar, 14)
UITheme.AddStroke(resourceBar, UITheme.Colors.StrokeGold, 2.5)
UITheme.AddPadding(resourceBar, 5, 5, 8, 8)

local resLayout = Instance.new("UIListLayout")
resLayout.FillDirection = Enum.FillDirection.Horizontal
resLayout.VerticalAlignment = Enum.VerticalAlignment.Center
resLayout.Padding = UDim.new(0, 6)
resLayout.Parent = resourceBar

local cashIcon = UITheme.CreateIcon("CashStack", UDim2.fromOffset(30, 30), resourceBar)
cashIcon.LayoutOrder = 1

local coinsLabel = Instance.new("TextLabel")
coinsLabel.Name = "CoinsLabel"
coinsLabel.BackgroundTransparency = 1
coinsLabel.Size = UDim2.new(0, 74, 1, 0)
coinsLabel.Font = UITheme.Fonts.Heading
coinsLabel.Text = "0"
coinsLabel.TextColor3 = UITheme.Colors.Gold
coinsLabel.TextStrokeTransparency = 0.4
coinsLabel.TextXAlignment = Enum.TextXAlignment.Left
coinsLabel.TextScaled = true
coinsLabel.LayoutOrder = 2
coinsLabel.Parent = resourceBar
UITheme.AddTextConstraint(coinsLabel, 14, 22)

local billIcon = UITheme.CreateIcon("CashBill", UDim2.fromOffset(22, 22), resourceBar)
billIcon.LayoutOrder = 3

local rateLabel = Instance.new("TextLabel")
rateLabel.Name = "RateLabel"
rateLabel.BackgroundTransparency = 1
rateLabel.Size = UDim2.new(0, 48, 1, 0)
rateLabel.Font = UITheme.Fonts.Bold
rateLabel.Text = "+0/s"
rateLabel.TextColor3 = UITheme.Colors.Emerald
rateLabel.TextXAlignment = Enum.TextXAlignment.Left
rateLabel.TextScaled = true
rateLabel.LayoutOrder = 4
rateLabel.Parent = resourceBar
UITheme.AddTextConstraint(rateLabel, 11, 15)

local penBadge = Instance.new("TextLabel")
penBadge.Name = "PenBadge"
penBadge.Size = UDim2.new(0, 56, 0, 28)
penBadge.BackgroundColor3 = UITheme.Colors.CardBg
penBadge.Font = UITheme.Fonts.Heading
penBadge.Text = "Pen 01"
penBadge.TextColor3 = UITheme.Colors.TextPrimary
penBadge.TextScaled = true
penBadge.LayoutOrder = 5
penBadge.Parent = resourceBar
UITheme.AddCorner(penBadge, 8)
UITheme.AddStroke(penBadge, UITheme.Colors.StrokeLight, 1.5)
UITheme.AddTextConstraint(penBadge, 10, 13)

-- Glossy Square Icon Sidebar
local menuCol = Instance.new("Frame")
menuCol.Name = "MenuCol"
menuCol.BackgroundTransparency = 1
menuCol.Size = UDim2.new(0, 72, 0, 220)
menuCol.LayoutOrder = 2
menuCol.Parent = topLeft

local menuLayout = Instance.new("UIListLayout")
menuLayout.FillDirection = Enum.FillDirection.Vertical
menuLayout.Padding = UDim.new(0, 10)
menuLayout.SortOrder = Enum.SortOrder.LayoutOrder
menuLayout.Parent = menuCol

local petsBtn, petsCountBadge = createIconTile({
	name = "PetsBtn",
	label = "Pets",
	iconKey = "Chest",
	topColor = Color3.fromRGB(52, 156, 245),
	bottomColor = Color3.fromRGB(175, 215, 255),
	parent = menuCol,
	layoutOrder = 1,
})

local foodBtn, foodCountBadge = createIconTile({
	name = "FoodBtn",
	label = "Food",
	iconKey = "Potion",
	topColor = Color3.fromRGB(48, 198, 112),
	bottomColor = Color3.fromRGB(175, 245, 200),
	parent = menuCol,
	layoutOrder = 2,
})

local trainBtnMenu = createIconTile({
	name = "TrainBtn",
	label = "Train",
	iconKey = "Trophy",
	topColor = Color3.fromRGB(245, 168, 36),
	bottomColor = Color3.fromRGB(255, 224, 155),
	parent = menuCol,
	layoutOrder = 3,
})

----------------------------------------------------------------------
-- 2. TOP-CENTER BOSS HUD & EGG CHASE BANNER
----------------------------------------------------------------------
local topCenter = Instance.new("Frame")
topCenter.Name = "TopCenter"
topCenter.AnchorPoint = Vector2.new(0.5, 0)
topCenter.Position = UDim2.new(0.5, 0, 0, 0)
topCenter.Size = UDim2.new(0.36, 0, 0, 136)
topCenter.BackgroundTransparency = 1
topCenter.Parent = root

local topCenterConstraint = Instance.new("UISizeConstraint")
topCenterConstraint.MinSize = Vector2.new(250, 100)
topCenterConstraint.MaxSize = Vector2.new(480, 150)
topCenterConstraint.Parent = topCenter

local topCenterLayout = Instance.new("UIListLayout")
topCenterLayout.FillDirection = Enum.FillDirection.Vertical
topCenterLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
topCenterLayout.SortOrder = Enum.SortOrder.LayoutOrder
topCenterLayout.Padding = UDim.new(0, 8)
topCenterLayout.Parent = topCenter

local bossPanel = Instance.new("Frame")
bossPanel.Name = "BossPanel"
bossPanel.Size = UDim2.new(1, 0, 0, 86)
bossPanel.BackgroundColor3 = UITheme.Colors.PanelBg
bossPanel.BackgroundTransparency = 0.06
bossPanel.LayoutOrder = 1
bossPanel.Parent = topCenter
UITheme.AddCorner(bossPanel, 14)
UITheme.AddStroke(bossPanel, UITheme.Colors.Coral, 2.5)
UITheme.AddPadding(bossPanel, 8, 8, 10, 10)

local bossHeader = Instance.new("Frame")
bossHeader.BackgroundTransparency = 1
bossHeader.Size = UDim2.new(1, 0, 0, 24)
bossHeader.Parent = bossPanel

local bossIcon = UITheme.CreateIcon("Torch", UDim2.fromOffset(22, 22), bossHeader)
bossIcon.Position = UDim2.new(0, 0, 0, 1)

local bossTitle = Instance.new("TextLabel")
bossTitle.Name = "BossTitle"
bossTitle.BackgroundTransparency = 1
bossTitle.Position = UDim2.new(0, 26, 0, 0)
bossTitle.Size = UDim2.new(0.62, -26, 1, 0)
bossTitle.Font = UITheme.Fonts.Heading
bossTitle.Text = "Stage 01 Boss"
bossTitle.TextColor3 = UITheme.Colors.TextPrimary
bossTitle.TextXAlignment = Enum.TextXAlignment.Left
bossTitle.TextScaled = true
bossTitle.Parent = bossHeader
UITheme.AddTextConstraint(bossTitle, 12, 18)

local bossHpText = Instance.new("TextLabel")
bossHpText.Name = "BossHpText"
bossHpText.BackgroundTransparency = 1
bossHpText.AnchorPoint = Vector2.new(1, 0)
bossHpText.Position = UDim2.new(1, 0, 0, 0)
bossHpText.Size = UDim2.new(0.36, 0, 1, 0)
bossHpText.Font = UITheme.Fonts.Bold
bossHpText.Text = "300 / 300"
bossHpText.TextColor3 = UITheme.Colors.TextSecondary
bossHpText.TextXAlignment = Enum.TextXAlignment.Right
bossHpText.TextScaled = true
bossHpText.Parent = bossHeader
UITheme.AddTextConstraint(bossHpText, 10, 14)

local bossHpBg = Instance.new("Frame")
bossHpBg.Name = "BossHpBg"
bossHpBg.Position = UDim2.new(0, 0, 0, 28)
bossHpBg.Size = UDim2.new(1, 0, 0, 16)
bossHpBg.BackgroundColor3 = UITheme.Colors.StrokeDark
bossHpBg.Parent = bossPanel
UITheme.AddCorner(bossHpBg, 8)

local bossHpFill = Instance.new("Frame")
bossHpFill.Name = "Fill"
bossHpFill.Size = UDim2.fromScale(1, 1)
bossHpFill.BackgroundColor3 = UITheme.Colors.Coral
bossHpFill.Parent = bossHpBg
UITheme.AddCorner(bossHpFill, 8)
UITheme.AddGlossGradient(bossHpFill, Color3.new(1, 1, 1), Color3.fromRGB(210, 175, 175))

local dmgRow = Instance.new("Frame")
dmgRow.Name = "DamageRow"
dmgRow.BackgroundTransparency = 1
dmgRow.Position = UDim2.new(0, 0, 0, 48)
dmgRow.Size = UDim2.new(1, 0, 0, 22)
dmgRow.Parent = bossPanel

local foodGoalIcon = UITheme.CreateIcon("Potion", UDim2.fromOffset(18, 18), dmgRow)
foodGoalIcon.Position = UDim2.new(0, 0, 0, 2)

local dmgLabel = Instance.new("TextLabel")
dmgLabel.Name = "DmgLabel"
dmgLabel.BackgroundTransparency = 1
dmgLabel.Position = UDim2.new(0, 22, 0, 0)
dmgLabel.Size = UDim2.new(0.46, -22, 1, 0)
dmgLabel.Font = UITheme.Fonts.Bold
dmgLabel.Text = "Food: 0% / 10%"
dmgLabel.TextColor3 = UITheme.Colors.Amber
dmgLabel.TextXAlignment = Enum.TextXAlignment.Left
dmgLabel.TextScaled = true
dmgLabel.Parent = dmgRow
UITheme.AddTextConstraint(dmgLabel, 10, 13)

local dmgBarBg = Instance.new("Frame")
dmgBarBg.Name = "DmgBarBg"
dmgBarBg.AnchorPoint = Vector2.new(1, 0.5)
dmgBarBg.Position = UDim2.new(1, 0, 0.5, 0)
dmgBarBg.Size = UDim2.new(0.5, 0, 0, 10)
dmgBarBg.BackgroundColor3 = UITheme.Colors.StrokeDark
dmgBarBg.Parent = dmgRow
UITheme.AddCorner(dmgBarBg, 5)

local dmgBarFill = Instance.new("Frame")
dmgBarFill.Name = "Fill"
dmgBarFill.Size = UDim2.fromScale(0, 1)
dmgBarFill.BackgroundColor3 = UITheme.Colors.Amber
dmgBarFill.Parent = dmgBarBg
UITheme.AddCorner(dmgBarFill, 5)

local eggBanner = Instance.new("Frame")
eggBanner.Name = "EggBanner"
eggBanner.Size = UDim2.new(0.95, 0, 0, 38)
eggBanner.BackgroundColor3 = UITheme.Colors.PanelBgLight
eggBanner.Visible = false
eggBanner.LayoutOrder = 2
eggBanner.Parent = topCenter
UITheme.AddCorner(eggBanner, 12)
UITheme.AddStroke(eggBanner, UITheme.Colors.Gold, 2.5)
UITheme.AddPadding(eggBanner, 4, 4, 10, 10)

local eggBannerIcon = UITheme.CreateIcon("Key", UDim2.fromOffset(26, 26), eggBanner)
eggBannerIcon.AnchorPoint = Vector2.new(0, 0.5)
eggBannerIcon.Position = UDim2.new(0, 0, 0.5, 0)

local eggBannerLabel = Instance.new("TextLabel")
eggBannerLabel.Name = "Label"
eggBannerLabel.BackgroundTransparency = 1
eggBannerLabel.Position = UDim2.new(0, 32, 0, 0)
eggBannerLabel.Size = UDim2.new(1, -32, 1, 0)
eggBannerLabel.Font = UITheme.Fonts.Heading
eggBannerLabel.Text = ""
eggBannerLabel.TextColor3 = UITheme.Colors.Gold
eggBannerLabel.TextXAlignment = Enum.TextXAlignment.Left
eggBannerLabel.TextScaled = true
eggBannerLabel.Parent = eggBanner
UITheme.AddTextConstraint(eggBannerLabel, 11, 15)

----------------------------------------------------------------------
-- 3. BOTTOM-LEFT ACTIVE COMPANION CARD
----------------------------------------------------------------------
local petCard = Instance.new("Frame")
petCard.Name = "ActivePetCard"
petCard.AnchorPoint = Vector2.new(0, 1)
petCard.Position = UDim2.new(0, 0, 1, 0)
petCard.Size = UDim2.new(0.28, 0, 0, 98)
petCard.BackgroundColor3 = UITheme.Colors.PanelBg
petCard.BackgroundTransparency = 0.06
petCard.Parent = root
UITheme.AddCorner(petCard, 14)
local petCardStroke = UITheme.AddStroke(petCard, UITheme.Colors.StrokeLight, 2.5)
UITheme.AddPadding(petCard, 8, 8, 10, 10)

local petCardConstraint = Instance.new("UISizeConstraint")
petCardConstraint.MinSize = Vector2.new(215, 90)
petCardConstraint.MaxSize = Vector2.new(315, 106)
petCardConstraint.Parent = petCard

local petNameLabel = Instance.new("TextLabel")
petNameLabel.BackgroundTransparency = 1
petNameLabel.Size = UDim2.new(0.68, 0, 0, 22)
petNameLabel.Font = UITheme.Fonts.Heading
petNameLabel.Text = "Loading..."
petNameLabel.TextColor3 = UITheme.Colors.TextPrimary
petNameLabel.TextXAlignment = Enum.TextXAlignment.Left
petNameLabel.TextScaled = true
petNameLabel.Parent = petCard
UITheme.AddTextConstraint(petNameLabel, 13, 19)

local petTagLabel = Instance.new("TextLabel")
petTagLabel.BackgroundTransparency = 1
petTagLabel.AnchorPoint = Vector2.new(1, 0)
petTagLabel.Position = UDim2.new(1, 0, 0, 0)
petTagLabel.Size = UDim2.new(0.32, 0, 0, 22)
petTagLabel.Font = UITheme.Fonts.Bold
petTagLabel.Text = "--"
petTagLabel.TextColor3 = UITheme.Colors.Gold
petTagLabel.TextXAlignment = Enum.TextXAlignment.Right
petTagLabel.TextScaled = true
petTagLabel.Parent = petCard
UITheme.AddTextConstraint(petTagLabel, 11, 14)

local petStatsLabel = Instance.new("TextLabel")
petStatsLabel.BackgroundTransparency = 1
petStatsLabel.Position = UDim2.new(0, 0, 0, 24)
petStatsLabel.Size = UDim2.new(1, 0, 0, 18)
petStatsLabel.Font = UITheme.Fonts.Regular
petStatsLabel.Text = ""
petStatsLabel.TextColor3 = UITheme.Colors.TextSecondary
petStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
petStatsLabel.TextScaled = true
petStatsLabel.Parent = petCard
UITheme.AddTextConstraint(petStatsLabel, 10, 13)

local petHpBg = Instance.new("Frame")
petHpBg.Position = UDim2.new(0, 0, 0, 49)
petHpBg.Size = UDim2.new(1, 0, 0, 13)
petHpBg.BackgroundColor3 = UITheme.Colors.StrokeDark
petHpBg.Parent = petCard
UITheme.AddCorner(petHpBg, 6)

local petHpFill = Instance.new("Frame")
petHpFill.Size = UDim2.fromScale(1, 1)
petHpFill.BackgroundColor3 = UITheme.Colors.Emerald
petHpFill.Parent = petHpBg
UITheme.AddCorner(petHpFill, 6)
UITheme.AddGlossGradient(petHpFill, Color3.new(1, 1, 1), Color3.fromRGB(190, 235, 205))

local petExpBg = Instance.new("Frame")
petExpBg.Position = UDim2.new(0, 0, 0, 67)
petExpBg.Size = UDim2.new(1, 0, 0, 9)
petExpBg.BackgroundColor3 = UITheme.Colors.StrokeDark
petExpBg.Parent = petCard
UITheme.AddCorner(petExpBg, 4)

local petExpFill = Instance.new("Frame")
petExpFill.Size = UDim2.fromScale(0, 1)
petExpFill.BackgroundColor3 = UITheme.Colors.Sky
petExpFill.Parent = petExpBg
UITheme.AddCorner(petExpFill, 4)

----------------------------------------------------------------------
-- 4. BOTTOM-RIGHT GLOSSY ACTION BAR (PC + MOBILE TOUCH)
----------------------------------------------------------------------
local actionBar = Instance.new("Frame")
actionBar.Name = "ActionBar"
actionBar.AnchorPoint = Vector2.new(1, 1)
actionBar.Position = UDim2.new(1, 0, 1, 0)
actionBar.Size = UDim2.new(0.5, 0, 0, 62)
actionBar.BackgroundTransparency = 1
actionBar.Parent = root

local actionLayout = Instance.new("UIListLayout")
actionLayout.FillDirection = Enum.FillDirection.Horizontal
actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
actionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
actionLayout.Padding = UDim.new(0, 10)
actionLayout.SortOrder = Enum.SortOrder.LayoutOrder
actionLayout.Parent = actionBar

local eggActionBtn, eggActionIcon, eggActionLbl = createButton({
	name = "EggActionBtn",
	text = "Grab Egg",
	color = Color3.fromRGB(238, 168, 28),
	size = UDim2.new(0, 126, 0, 52),
	parent = actionBar,
	keyHint = "E",
	iconKey = "Key",
	layoutOrder = 1,
})
eggActionBtn.Visible = false

local mountBtn, _mountIcon, mountLbl = createButton({
	name = "MountBtn",
	text = "Mount",
	color = Color3.fromRGB(48, 146, 240),
	size = UDim2.new(0, 118, 0, 52),
	parent = actionBar,
	keyHint = "R",
	iconKey = "Sneaker",
	layoutOrder = 2,
})

local attackBtn, _attackIcon, attackLbl = createButton({
	name = "AttackBtn",
	text = "Attack",
	color = Color3.fromRGB(232, 66, 66),
	size = UDim2.new(0, 118, 0, 52),
	parent = actionBar,
	keyHint = "F",
	iconKey = "Torch",
	layoutOrder = 3,
})

----------------------------------------------------------------------
-- 5. TOP-RIGHT TOAST NOTIFICATIONS
----------------------------------------------------------------------
local toastContainer = Instance.new("Frame")
toastContainer.Name = "ToastContainer"
toastContainer.AnchorPoint = Vector2.new(1, 0)
toastContainer.Position = UDim2.new(1, 0, 0, 0)
toastContainer.Size = UDim2.new(0.28, 0, 0.45, 0)
toastContainer.BackgroundTransparency = 1
toastContainer.Parent = root

local toastLayout = Instance.new("UIListLayout")
toastLayout.FillDirection = Enum.FillDirection.Vertical
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
toastLayout.Padding = UDim.new(0, 6)
toastLayout.Parent = toastContainer

local function pushToast(kind: string, message: string)
	local accent = UITheme.Colors.Sky
	local iconKey = "Bell"
	if kind == "Success" then
		accent = UITheme.Colors.Emerald
		iconKey = "Check"
	elseif kind == "Warning" then
		accent = UITheme.Colors.Amber
		iconKey = "Timer"
	elseif kind == "Error" then
		accent = UITheme.Colors.Coral
		iconKey = "Torch"
	else
		iconKey = "CrystalBall"
	end

	local toast = Instance.new("Frame")
	toast.Size = UDim2.new(1, 0, 0, 38)
	toast.BackgroundColor3 = UITheme.Colors.PanelBg
	toast.BackgroundTransparency = 0.06
	toast.Parent = toastContainer
	UITheme.AddCorner(toast, 10)
	UITheme.AddStroke(toast, accent, 2)
	UITheme.AddPadding(toast, 5, 5, 8, 10)

	local tIcon = UITheme.CreateIcon(iconKey, UDim2.fromOffset(22, 22), toast)
	tIcon.AnchorPoint = Vector2.new(0, 0.5)
	tIcon.Position = UDim2.new(0, 0, 0.5, 0)

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.new(0, 28, 0, 0)
	lbl.Size = UDim2.new(1, -28, 1, 0)
	lbl.Font = UITheme.Fonts.Bold
	lbl.Text = message
	lbl.TextColor3 = UITheme.Colors.TextPrimary
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextScaled = true
	lbl.Parent = toast
	UITheme.AddTextConstraint(lbl, 11, 14)

	UITheme.PopIn(toast)
	task.delay(3.0, function()
		if toast.Parent then
			local fade = TweenService:Create(toast, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
			TweenService:Create(lbl, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
			TweenService:Create(tIcon, TweenInfo.new(0.25), { ImageTransparency = 1 }):Play()
			fade:Play()
			fade.Completed:Wait()
			toast:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- 6. MODALS (PETS / FOOD / TRAIN / HATCH REVEAL)
----------------------------------------------------------------------
local backdrop = Instance.new("TextButton")
backdrop.Name = "ModalBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
backdrop.BackgroundTransparency = 0.45
backdrop.Text = ""
backdrop.AutoButtonColor = false
backdrop.Visible = false
backdrop.ZIndex = 20
backdrop.Parent = hudGui

local modalFrame = Instance.new("Frame")
modalFrame.Name = "ModalFrame"
modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
modalFrame.Position = UDim2.fromScale(0.5, 0.5)
modalFrame.Size = UDim2.fromScale(0.64, 0.72)
modalFrame.BackgroundColor3 = UITheme.Colors.PanelBg
modalFrame.Visible = false
modalFrame.ZIndex = 25
modalFrame.Parent = hudGui
UITheme.AddCorner(modalFrame, 16)
UITheme.AddStroke(modalFrame, UITheme.Colors.StrokeGold, 3)
UITheme.AddPadding(modalFrame, 14, 14, 16, 16)

local modalConstraint = Instance.new("UISizeConstraint")
modalConstraint.MinSize = Vector2.new(320, 260)
modalConstraint.MaxSize = Vector2.new(680, 480)
modalConstraint.Parent = modalFrame

local modalIcon = UITheme.CreateIcon("Chest", UDim2.fromOffset(32, 32), modalFrame)
modalIcon.ZIndex = 26

local modalTitle = Instance.new("TextLabel")
modalTitle.Name = "Title"
modalTitle.BackgroundTransparency = 1
modalTitle.Position = UDim2.new(0, 40, 0, 0)
modalTitle.Size = UDim2.new(0.85, -40, 0, 32)
modalTitle.Font = UITheme.Fonts.Heading
modalTitle.Text = "My Pets"
modalTitle.TextColor3 = UITheme.Colors.Gold
modalTitle.TextXAlignment = Enum.TextXAlignment.Left
modalTitle.TextScaled = true
modalTitle.ZIndex = 26
modalTitle.Parent = modalFrame
UITheme.AddTextConstraint(modalTitle, 16, 24)

local closeBtn = createButton({
	name = "CloseBtn",
	text = "X",
	color = UITheme.Colors.CoralDark,
	size = UDim2.fromOffset(34, 34),
	parent = modalFrame,
})
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, 0, 0, 0)
closeBtn.ZIndex = 26

local modalBody = Instance.new("ScrollingFrame")
modalBody.Name = "Body"
modalBody.Position = UDim2.new(0, 0, 0, 44)
modalBody.Size = UDim2.new(1, 0, 1, -44)
modalBody.BackgroundTransparency = 1
modalBody.BorderSizePixel = 0
modalBody.ScrollBarThickness = 6
modalBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
modalBody.CanvasSize = UDim2.fromOffset(0, 0)
modalBody.ZIndex = 26
modalBody.Parent = modalFrame

local bodyLayout = Instance.new("UIListLayout")
bodyLayout.FillDirection = Enum.FillDirection.Vertical
bodyLayout.Padding = UDim.new(0, 10)
bodyLayout.Parent = modalBody

local activeModal: string? = nil
local preferredPetId: string? = nil

local function getDisplayPet(snap: NetworkAdapter.Snapshot): NetworkAdapter.PetData?
	local player = snap.Player
	if player.MountedPetId then
		for _, p in ipairs(player.Pets) do
			if p.Id == player.MountedPetId then
				return p
			end
		end
	end
	if preferredPetId then
		for _, p in ipairs(player.Pets) do
			if p.Id == preferredPetId and not p.InPen then
				return p
			end
		end
	end
	for _, p in ipairs(player.Pets) do
		if not p.InPen then
			return p
		end
	end
	return player.Pets[1]
end

local function closeModal()
	activeModal = nil
	backdrop.Visible = false
	modalFrame.Visible = false
end

local function clearModalBody()
	for _, child in ipairs(modalBody:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function renderModalContent()
	if not activeModal then
		return
	end
	clearModalBody()
	local snap = NetworkAdapter.GetSnapshot()
	local pdata = snap.Player

	if activeModal == "Pets" then
		UITheme.SetIcon(modalIcon, "Chest")
		modalTitle.Text = "Companions & Stable (" .. tostring(#pdata.Pets) .. ")"
		for _, pet in ipairs(pdata.Pets) do
			local isMounted = (pdata.MountedPetId == pet.Id)
			local card = Instance.new("Frame")
			card.Size = UDim2.new(1, -8, 0, 76)
			card.BackgroundColor3 = isMounted and UITheme.Colors.CardBgSelected or UITheme.Colors.CardBg
			card.ZIndex = 27
			card.Parent = modalBody
			UITheme.AddCorner(card, 12)
			UITheme.AddStroke(card, UITheme.GetRarityColor(pet.Rarity), 2)
			UITheme.AddPadding(card, 8, 8, 12, 12)

			local title = Instance.new("TextLabel")
			title.BackgroundTransparency = 1
			title.Size = UDim2.new(0.58, 0, 0, 24)
			title.Font = UITheme.Fonts.Heading
			title.Text = pet.Species .. "  [" .. pet.Rarity .. "]"
			title.TextColor3 = UITheme.GetRarityColor(pet.Rarity)
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.TextScaled = true
			title.ZIndex = 28
			title.Parent = card
			UITheme.AddTextConstraint(title, 12, 18)

			local info = Instance.new("TextLabel")
			info.BackgroundTransparency = 1
			info.Position = UDim2.new(0, 0, 0, 28)
			info.Size = UDim2.new(0.6, 0, 0, 28)
			info.Font = UITheme.Fonts.Regular
			info.Text = string.format(
				"S%d • Lv.%d • DMG %d • HP %d/%d • SPD %d • +%d/s",
				pet.OriginStage,
				pet.Level,
				pet.Damage,
				pet.HP,
				pet.MaxHP,
				pet.Speed,
				pet.IncomePerSecond
			)
			info.TextColor3 = UITheme.Colors.TextSecondary
			info.TextXAlignment = Enum.TextXAlignment.Left
			info.TextScaled = true
			info.ZIndex = 28
			info.Parent = card
			UITheme.AddTextConstraint(info, 10, 13)

			local btnRow = Instance.new("Frame")
			btnRow.BackgroundTransparency = 1
			btnRow.AnchorPoint = Vector2.new(1, 0.5)
			btnRow.Position = UDim2.new(1, 0, 0.5, 0)
			btnRow.Size = UDim2.new(0.38, 0, 0, 38)
			btnRow.ZIndex = 28
			btnRow.Parent = card

			local rowLayout = Instance.new("UIListLayout")
			rowLayout.FillDirection = Enum.FillDirection.Horizontal
			rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
			rowLayout.Padding = UDim.new(0, 6)
			rowLayout.Parent = btnRow

			local eqBtn = createButton({
				name = "MountPetBtn",
				text = isMounted and "Dismount" or "Mount",
				color = isMounted and UITheme.Colors.EmeraldDark or UITheme.Colors.SkyDark,
				size = UDim2.new(0.48, 0, 1, 0),
				parent = btnRow,
			})
			eqBtn.ZIndex = 29
			eqBtn.Activated:Connect(function()
				preferredPetId = pet.Id
				if isMounted then
					NetworkAdapter.DismountPet()
				else
					NetworkAdapter.MountPet(pet.Id)
				end
			end)

			local penBtn = createButton({
				name = "PenBtn",
				text = pet.InPen and "In Pen" or "To Pen",
				color = pet.InPen and UITheme.Colors.GoldDark or UITheme.Colors.PanelBgLight,
				size = UDim2.new(0.48, 0, 1, 0),
				parent = btnRow,
			})
			penBtn.ZIndex = 29
			penBtn.Activated:Connect(function()
				NetworkAdapter.SetPetInPen(pet.Id, not pet.InPen)
			end)
		end

	elseif activeModal == "Food" then
		UITheme.SetIcon(modalIcon, "Potion")
		modalTitle.Text = "Feed Pets  (Boss Food: " .. tostring(pdata.Food) .. ")"
		for _, pet in ipairs(pdata.Pets) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 62)
			row.BackgroundColor3 = UITheme.Colors.CardBg
			row.ZIndex = 27
			row.Parent = modalBody
			UITheme.AddCorner(row, 12)
			UITheme.AddStroke(row, UITheme.Colors.Emerald, 1.5)
			UITheme.AddPadding(row, 8, 8, 12, 12)

			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.Size = UDim2.new(0.68, 0, 1, 0)
			lbl.Font = UITheme.Fonts.Bold
			lbl.Text = string.format("%s  (Lv.%d • XP %d/%d)", pet.Species, pet.Level, pet.XP, pet.NextXP)
			lbl.TextColor3 = UITheme.Colors.TextPrimary
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextScaled = true
			lbl.ZIndex = 28
			lbl.Parent = row
			UITheme.AddTextConstraint(lbl, 11, 16)

			local feedBtn = createButton({
				name = "FeedBtn",
				text = (pdata.Food > 0) and "Feed (1)" or "No Food",
				color = (pdata.Food > 0) and UITheme.Colors.EmeraldDark or UITheme.Colors.PanelBgLight,
				size = UDim2.new(0.28, 0, 0.85, 0),
				parent = row,
			})
			feedBtn.AnchorPoint = Vector2.new(1, 0.5)
			feedBtn.Position = UDim2.new(1, 0, 0.5, 0)
			feedBtn.ZIndex = 29
			feedBtn.Activated:Connect(function()
				NetworkAdapter.FeedPet(pet.Id)
			end)
		end

	elseif activeModal == "Train" then
		UITheme.SetIcon(modalIcon, "Trophy")
		modalTitle.Text = "Train Pets at Home (" .. pdata.PenId .. ")"
		for _, pet in ipairs(pdata.Pets) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 68)
			row.BackgroundColor3 = UITheme.Colors.CardBg
			row.ZIndex = 27
			row.Parent = modalBody
			UITheme.AddCorner(row, 12)
			UITheme.AddStroke(row, UITheme.Colors.Gold, 1.5)
			UITheme.AddPadding(row, 8, 8, 12, 12)

			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.Size = UDim2.new(0.68, 0, 1, 0)
			lbl.Font = UITheme.Fonts.Bold
			lbl.Text = string.format(
				"%s  (Lv.%d • Trained %d/30)\nDMG %d  |  HP %d  |  +%d Coins/s",
				pet.Species,
				pet.Level,
				pet.Training,
				pet.Damage,
				pet.MaxHP,
				pet.IncomePerSecond
			)
			lbl.TextColor3 = UITheme.Colors.TextPrimary
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextScaled = true
			lbl.ZIndex = 28
			lbl.Parent = row
			UITheme.AddTextConstraint(lbl, 11, 15)

			local tBtn = createButton({
				name = "TrainPetBtn",
				text = "Train",
				color = UITheme.Colors.GoldDark,
				size = UDim2.new(0.28, 0, 0.78, 0),
				parent = row,
			})
			tBtn.AnchorPoint = Vector2.new(1, 0.5)
			tBtn.Position = UDim2.new(1, 0, 0.5, 0)
			tBtn.ZIndex = 29
			tBtn.Activated:Connect(function()
				NetworkAdapter.TrainPet(pet.Id)
			end)
		end
	end
end

local function openModal(kind: string)
	if activeModal == kind then
		closeModal()
		return
	end
	activeModal = kind
	backdrop.Visible = true
	renderModalContent()
	UITheme.PopIn(modalFrame)
end

local function showHatchReveal(newPet: NetworkAdapter.PetData)
	activeModal = "HatchReveal"
	clearModalBody()
	UITheme.SetIcon(modalIcon, "CrystalBall")
	modalTitle.Text = "Egg Hatched!"
	backdrop.Visible = true

	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -8, 0, 210)
	card.BackgroundColor3 = UITheme.Colors.CardBg
	card.ZIndex = 27
	card.Parent = modalBody
	UITheme.AddCorner(card, 14)
	UITheme.AddStroke(card, UITheme.GetRarityColor(newPet.Rarity), 3)
	UITheme.AddPadding(card, 14, 14, 16, 16)

	local revealIcon = UITheme.CreateIcon("Gift", UDim2.fromOffset(52, 52), card)
	revealIcon.AnchorPoint = Vector2.new(0.5, 0)
	revealIcon.Position = UDim2.new(0.5, 0, 0, 0)
	revealIcon.ZIndex = 28

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Position = UDim2.new(0, 0, 0, 56)
	text.Size = UDim2.new(1, 0, 0, 80)
	text.Font = UITheme.Fonts.Heading
	text.Text = string.format(
		"%s  [%s • S%d]\nDMG %d  |  HP %d  |  SPD %d",
		newPet.Species,
		newPet.Rarity,
		newPet.OriginStage,
		newPet.Damage,
		newPet.MaxHP,
		newPet.Speed
	)
	text.TextColor3 = UITheme.GetRarityColor(newPet.Rarity)
	text.TextScaled = true
	text.ZIndex = 28
	text.Parent = card
	UITheme.AddTextConstraint(text, 14, 22)

	local okBtn = createButton({
		name = "AwesomeBtn",
		text = "Awesome!",
		color = UITheme.Colors.EmeraldDark,
		size = UDim2.new(0.45, 0, 0, 40),
		parent = card,
		iconKey = "Check",
	})
	okBtn.AnchorPoint = Vector2.new(0.5, 1)
	okBtn.Position = UDim2.new(0.5, 0, 1, 0)
	okBtn.ZIndex = 29
	okBtn.Activated:Connect(closeModal)

	UITheme.PopIn(modalFrame)
end

----------------------------------------------------------------------
-- 7. 3D HOME WAYFINDER BEAM (WHEN CARRYING EGG)
----------------------------------------------------------------------
local wayfinderBeam: Beam? = nil
local wayfinderCharAtt: Attachment? = nil
local wayfinderDestAtt: Attachment? = nil

local function clearWayfinder()
	if wayfinderBeam then wayfinderBeam:Destroy(); wayfinderBeam = nil end
	if wayfinderCharAtt then wayfinderCharAtt:Destroy(); wayfinderCharAtt = nil end
	if wayfinderDestAtt then wayfinderDestAtt:Destroy(); wayfinderDestAtt = nil end
end

local function updateWayfinder(penId: string, active: boolean)
	if not active then
		clearWayfinder()
		return
	end
	if wayfinderBeam and wayfinderBeam.Parent then
		return
	end
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local lobby = Workspace:FindFirstChild("HollowLobby")
	local paddocks = lobby and lobby:FindFirstChild("Paddocks")
	local pen = paddocks and paddocks:FindFirstChild(penId)
	local nest = pen and pen:FindFirstChild("NestSite")
	local destPart: BasePart? = nil
	if nest then
		destPart = nest:IsA("BasePart") and nest or nest:FindFirstChildWhichIsA("BasePart", true)
	end
	if not (hrp and hrp:IsA("BasePart") and destPart) then
		return
	end
	wayfinderCharAtt = Instance.new("Attachment")
	wayfinderCharAtt.Name = "EggWayfinderStart"
	wayfinderCharAtt.Parent = hrp

	wayfinderDestAtt = Instance.new("Attachment")
	wayfinderDestAtt.Name = "EggWayfinderEnd"
	wayfinderDestAtt.Position = Vector3.new(0, 4, 0)
	wayfinderDestAtt.Parent = destPart

	wayfinderBeam = Instance.new("Beam")
	wayfinderBeam.Name = "EggHomeWayfinder"
	wayfinderBeam.Attachment0 = wayfinderCharAtt
	wayfinderBeam.Attachment1 = wayfinderDestAtt
	wayfinderBeam.Color = ColorSequence.new(UITheme.Colors.Gold, UITheme.Colors.Emerald)
	wayfinderBeam.Width0 = 1.2
	wayfinderBeam.Width1 = 2.0
	wayfinderBeam.FaceCamera = true
	wayfinderBeam.LightEmission = 0.8
	wayfinderBeam.Parent = hrp
end

----------------------------------------------------------------------
-- 8. REFRESH UI FROM LIVE SNAPSHOT
----------------------------------------------------------------------
local function refreshAll()
	local snap = NetworkAdapter.GetSnapshot()
	WorldVisuals.Sync(snap)
	local pdata = snap.Player
	local boss = snap.Boss
	local egg = snap.Egg
	local now = Workspace:GetServerTimeNow()

	local incomePerSec = 0
	for _, pet in ipairs(pdata.Pets) do
		if pet.InPen then
			incomePerSec += pet.IncomePerSecond
		end
	end

	coinsLabel.Text = UITheme.FormatNumber(pdata.Coins)
	rateLabel.Text = "+" .. UITheme.FormatNumber(incomePerSec) .. "/s"
	penBadge.Text = string.gsub(pdata.PenId, "_", " ")

	if petsCountBadge then
		petsCountBadge.Text = tostring(#pdata.Pets)
		petsCountBadge.Visible = (#pdata.Pets > 0)
		petsCountBadge.BackgroundColor3 = UITheme.Colors.SkyDark
	end
	if foodCountBadge then
		foodCountBadge.Text = tostring(pdata.Food)
		foodCountBadge.Visible = (pdata.Food > 0)
		foodCountBadge.BackgroundColor3 = UITheme.Colors.Coral
	end

	-- Active Companion Card
	local pet = getDisplayPet(snap)
	if pet then
		petNameLabel.Text = pet.Species
		petTagLabel.Text = string.format("Lv.%d • S%d", pet.Level, pet.OriginStage)
		petStatsLabel.Text = string.format("%s  |  DMG %d  |  SPD %d", pet.Rarity, pet.Damage, pet.Speed)
		petCardStroke.Color = UITheme.GetRarityColor(pet.Rarity)
		petHpFill.Size = UDim2.fromScale(math.clamp(pet.HP / math.max(1, pet.MaxHP), 0, 1), 1)
		petExpFill.Size = UDim2.fromScale(math.clamp(pet.XP / math.max(1, pet.NextXP), 0, 1), 1)
	else
		petNameLabel.Text = "No Pet"
		petTagLabel.Text = "--"
		petStatsLabel.Text = "Waiting for starter companion..."
		petCardStroke.Color = UITheme.Colors.StrokeLight
		petHpFill.Size = UDim2.fromScale(0, 1)
		petExpFill.Size = UDim2.fromScale(0, 1)
	end

	if mountLbl then
		mountLbl.Text = pdata.MountedPetId and "Dismount" or "Mount"
	end

	-- Boss HUD
	bossTitle.Text = string.format("Stage %02d Boss (R%d)", boss.Stage, boss.Round)
	local hpRatio = math.clamp(boss.HP / math.max(1, boss.MaxHP), 0, 1)
	bossHpFill.Size = UDim2.fromScale(hpRatio, 1)
	if boss.Status == "Alive" then
		UITheme.SetIcon(bossIcon, "Torch")
		bossHpText.Text = UITheme.FormatNumber(boss.HP) .. " / " .. UITheme.FormatNumber(boss.MaxHP)
	elseif boss.RespawnAt then
		UITheme.SetIcon(bossIcon, "Timer")
		bossHpText.Text = UITheme.FormatTime(boss.RespawnAt - now)
	else
		UITheme.SetIcon(bossIcon, "Timer")
		bossHpText.Text = "DEFEATED"
	end

	local threshold = math.max(1, boss.FoodThresholdPercent)
	local dmgPct = pdata.BossDamagePercent or 0
	local qualified = dmgPct >= threshold
	UITheme.SetIcon(foodGoalIcon, qualified and "Check" or "Potion")
	dmgLabel.Text = string.format("Food: %.0f%% / %.0f%%", dmgPct, threshold)
	dmgLabel.TextColor3 = qualified and UITheme.Colors.Emerald or UITheme.Colors.Amber
	dmgBarFill.BackgroundColor3 = qualified and UITheme.Colors.Emerald or UITheme.Colors.Amber
	dmgBarFill.Size = UDim2.fromScale(math.clamp(dmgPct / threshold, 0, 1), 1)

	local otherCarrier = (egg ~= nil and egg.Status == "Carried" and egg.CarrierUserId ~= nil and egg.CarrierUserId ~= localPlayer.UserId)
	if attackLbl then
		attackLbl.Text = otherCarrier and "Intercept" or "Attack"
	end

	-- Egg & Nest Banner + Contextual [E] Button
	local carryingOwnEgg = (pdata.CarriedEggId ~= nil)
	updateWayfinder(pdata.PenId, carryingOwnEgg)

	if pdata.Nest.Status == "Incubating" and pdata.Nest.HatchAt then
		eggBanner.Visible = true
		UITheme.SetIcon(eggBannerIcon, "CrystalBall")
		eggBannerLabel.Text = "Hatching in " .. pdata.PenId .. " (" .. UITheme.FormatTime(pdata.Nest.HatchAt - now) .. ")"
		eggActionBtn.Visible = false
	elseif carryingOwnEgg then
		eggBanner.Visible = true
		UITheme.SetIcon(eggBannerIcon, "CrystalBall")
		eggBannerLabel.Text = "Carrying Egg! Return to " .. pdata.PenId .. " Nest!"
		eggActionBtn.Visible = true
		if eggActionIcon then UITheme.SetIcon(eggActionIcon, "CrystalBall") end
		if eggActionLbl then eggActionLbl.Text = "Place Egg" end
	elseif egg and (egg.Status == "Available" or egg.Status == "Dropped") then
		eggBanner.Visible = true
		UITheme.SetIcon(eggBannerIcon, "Key")
		eggBannerLabel.Text = (egg.Status == "Dropped") and "Egg Dropped! Grab it!" or "Cage Open! Grab the Egg!"
		eggActionBtn.Visible = true
		if eggActionIcon then UITheme.SetIcon(eggActionIcon, "Key") end
		if eggActionLbl then eggActionLbl.Text = "Grab Egg" end
	elseif otherCarrier then
		eggBanner.Visible = true
		UITheme.SetIcon(eggBannerIcon, "Torch")
		eggBannerLabel.Text = "Another rider has the Egg! Intercept!"
		eggActionBtn.Visible = false
	else
		eggBanner.Visible = false
		eggActionBtn.Visible = false
	end

	if activeModal and activeModal ~= "HatchReveal" then
		renderModalContent()
	end
end

----------------------------------------------------------------------
-- 9. WIRE INPUTS, BUTTONS & RESPONSIVE LAYOUT
----------------------------------------------------------------------
petsBtn.Activated:Connect(function() openModal("Pets") end)
foodBtn.Activated:Connect(function() openModal("Food") end)
trainBtnMenu.Activated:Connect(function() openModal("Train") end)
closeBtn.Activated:Connect(closeModal)
backdrop.Activated:Connect(closeModal)

local function doMountToggle()
	local snap = NetworkAdapter.GetSnapshot()
	if snap.Player.MountedPetId then
		NetworkAdapter.DismountPet()
	else
		local pet = getDisplayPet(snap)
		if pet then
			NetworkAdapter.MountPet(pet.Id)
		else
			pushToast("Warning", "No available pet to mount!")
		end
	end
end

local function doTrainActivePet()
	local snap = NetworkAdapter.GetSnapshot()
	local pet = getDisplayPet(snap)
	if pet then
		NetworkAdapter.TrainPet(pet.Id)
	else
		pushToast("Warning", "No pet available to train!")
	end
end

WorldVisuals.SetTrainDummyCallback(doTrainActivePet)

local function doAttack()
	local snap = NetworkAdapter.GetSnapshot()
	local egg = snap.Egg
	if egg and egg.Status == "Carried" and egg.CarrierUserId and egg.CarrierUserId ~= localPlayer.UserId then
		NetworkAdapter.AttackCarrier(egg.CarrierUserId, egg.Id)
		return
	end
	local dummyPos = WorldVisuals.GetLocalDummyPosition()
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if dummyPos and hrp and hrp:IsA("BasePart") and (hrp.Position - dummyPos).Magnitude <= 12 then
		doTrainActivePet()
		return
	end
	NetworkAdapter.AttackBoss()
end

local function doEggAction()
	local snap = NetworkAdapter.GetSnapshot()
	if snap.Player.CarriedEggId then
		NetworkAdapter.PlaceEgg(snap.Player.CarriedEggId)
	elseif snap.Egg and (snap.Egg.Status == "Available" or snap.Egg.Status == "Dropped") then
		NetworkAdapter.PickUpEgg(snap.Egg.Id)
	end
end

mountBtn.Activated:Connect(doMountToggle)
attackBtn.Activated:Connect(doAttack)
eggActionBtn.Activated:Connect(doEggAction)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		doMountToggle()
	elseif input.KeyCode == Enum.KeyCode.F then
		doAttack()
	elseif input.KeyCode == Enum.KeyCode.E and eggActionBtn.Visible then
		doEggAction()
	elseif input.KeyCode == Enum.KeyCode.Escape and activeModal then
		closeModal()
	end
end)

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyPreferredInput)
applyPreferredInput()

local function updateResponsiveLayout()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	if vp.X < 920 then
		topCenter.Position = UDim2.new(0.56, 0, 0, 56)
		topCenter.Size = UDim2.new(0.46, 0, 0, 136)
	else
		topCenter.Position = UDim2.new(0.5, 0, 0, 0)
		topCenter.Size = UDim2.new(0.36, 0, 0, 136)
	end
end

local function bindCameraViewport()
	local cam = Workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout)
		updateResponsiveLayout()
	end
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCameraViewport)
bindCameraViewport()

task.spawn(function()
	while true do
		task.wait(0.5)
		local snap = NetworkAdapter.GetSnapshot()
		if snap.Player.Nest.Status == "Incubating" or snap.Boss.Status == "Defeated" then
			refreshAll()
		end
	end
end)

local RESULT_MESSAGES: { [string]: string } = {
	NOT_READY = "Server is still loading — please wait",
	NO_CHARACTER = "Character not ready yet",
	TOO_FAR = "Too far! Move closer to target or your Nest",
	COOLDOWN = "On cooldown — wait a moment",
	NO_PET = "Pet not found",
	PET_BUSY = "Remove pet from Pen or dismount first",
	NOT_MOUNTED = "Mount your pet first! (Press R)",
	BOSS_INACTIVE = "Boss is defeated — wait for respawn",
	EGG_UNAVAILABLE = "Egg is not available yet",
	CARRYING = "Cannot do that while carrying an egg",
	BAD_TARGET = "Target is not carrying the egg",
	NOT_CARRIER = "You are not carrying that egg",
	NEST_BUSY = "Your nest is already incubating an egg",
	NO_FOOD = "No Boss Food! Deal 10%+ boss damage to earn food",
	TRAINING_MAX = "Pet reached max training (30/30)",
	PEN_FULL = "Pen is full (max 4 pets)",
	RATE_LIMIT = "Slow down — sending actions too fast",
}

NetworkAdapter.On("StateChanged", refreshAll)
NetworkAdapter.On("Notification", pushToast)
NetworkAdapter.On("PetHatched", function(newPet: NetworkAdapter.PetData)
	showHatchReveal(newPet)
end)
NetworkAdapter.On("ActionResult", function(res: NetworkAdapter.Result)
	if not res.Ok then
		if res.Code == "UNCHANGED" then
			return
		end
		local msg = RESULT_MESSAGES[res.Code] or (res.Action .. ": " .. res.Code)
		pushToast("Warning", msg)
	elseif res.Action == "PickUpEgg" then
		pushToast("Success", "Grabbed the Egg! Rush back to your Nest!")
	elseif res.Action == "PlaceEgg" then
		pushToast("Success", "Egg placed in Nest — hatches in 15s!")
	elseif res.Action == "FeedPet" then
		pushToast("Success", "Fed pet (+25 XP, +35 HP)!")
	elseif res.Action == "TrainPet" then
		local snap = NetworkAdapter.GetSnapshot()
		WorldVisuals.HitTrainingDummy(snap.Player.PenId)
		pushToast("Success", "Trained pet (+10 XP, +1 DMG, +5 MaxHP)!")
	elseif res.Action == "AttackCarrier" then
		pushToast("Success", "Hit carrier — Egg dropped!")
	end
end)

NetworkAdapter.Init()
refreshAll()

