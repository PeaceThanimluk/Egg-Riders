--!strict
-- Egg Riders Zone Entry Banner (Grasslands-style translucent ribbon + bold gradient text + full-color emoji)
-- Rule: Each zone banner shows ONLY ONCE per excursion, and resets ONLY upon returning to Safe Zone (Lobby).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

export type ZoneDef = {
	id: string,
	nameText: string,
	emoji: string,
	zMax: number,
	zMin: number,
	gradStart: Color3,
	gradMid: Color3,
	gradEnd: Color3,
}

local ZoneBanner = {}

-- Safe Zone boundary: Z > -188.5 is HollowLobby Safe Zone (front of Forest Archway)
ZoneBanner.SAFE_ZONE_Z = -188.5

-- Extensible zone registry (add Stages 02..07 here cleanly later!)
ZoneBanner.ZONES = {
	{
		id = "Forest",
		nameText = "Forest",
		emoji = "🌲",
		zMax = -188.5,
		zMin = -672.5,
		gradStart = Color3.fromRGB(40, 178, 42),
		gradMid = Color3.fromRGB(178, 255, 92),
		gradEnd = Color3.fromRGB(46, 196, 46),
	},
	{
		id = "Desert",
		nameText = "Desert",
		emoji = "🏜️",
		zMax = -672.5,
		zMin = -996.5,
		gradStart = Color3.fromRGB(238, 168, 38),
		gradMid = Color3.fromRGB(255, 238, 128),
		gradEnd = Color3.fromRGB(228, 148, 32),
	},
	{
		id = "Jungle",
		nameText = "Jungle",
		emoji = "🌴",
		zMax = -996.5,
		zMin = -1320.5,
		gradStart = Color3.fromRGB(22, 142, 54),
		gradMid = Color3.fromRGB(118, 252, 134),
		gradEnd = Color3.fromRGB(26, 168, 70),
	},
	{
		id = "Snow",
		nameText = "Snow",
		emoji = "❄️",
		zMax = -1320.5,
		zMin = -1644.5,
		gradStart = Color3.fromRGB(48, 132, 236),
		gradMid = Color3.fromRGB(236, 248, 255),
		gradEnd = Color3.fromRGB(96, 198, 255),
	},
	{
		id = "Sakura",
		nameText = "Sakura",
		emoji = "🌸",
		zMax = -1644.5,
		zMin = -1968.5,
		gradStart = Color3.fromRGB(238, 92, 148),
		gradMid = Color3.fromRGB(255, 224, 238),
		gradEnd = Color3.fromRGB(246, 132, 178),
	},
}

local shownZones: { [string]: boolean } = {}
local triggerCounts: { [string]: number } = {}
local bannerFrame: Frame? = nil
local bannerRow: Frame? = nil
local nameLabel: TextLabel? = nil
local emojiLabel: TextLabel? = nil
local bannerGradient: UIGradient? = nil
local nameStroke: UIStroke? = nil
local bannerScale: UIScale? = nil
local playToken = 0
local started = false

local function buildBanner(parent: Instance)
	if bannerFrame and bannerFrame.Parent then
		return
	end

	local ribbon = Instance.new("Frame")
	ribbon.Name = "ZoneBannerRibbon"
	ribbon.AnchorPoint = Vector2.new(0.5, 0)
	ribbon.Position = UDim2.new(0.5, 0, 0.16, 0)
	ribbon.Size = UDim2.new(1, 0, 0, 78)
	ribbon.BackgroundColor3 = Color3.fromRGB(220, 236, 255)
	ribbon.BackgroundTransparency = 1
	ribbon.BorderSizePixel = 0
	ribbon.Visible = false
	ribbon.ZIndex = 28
	ribbon.Parent = parent

	local ribbonGrad = Instance.new("UIGradient")
	ribbonGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.72),
		NumberSequenceKeypoint.new(0.15, 0.08),
		NumberSequenceKeypoint.new(0.85, 0.08),
		NumberSequenceKeypoint.new(1, 0.72),
	})
	ribbonGrad.Parent = ribbon

	local topLine = Instance.new("Frame")
	topLine.Name = "TopHairline"
	topLine.Size = UDim2.new(1, 0, 0, 2)
	topLine.BackgroundColor3 = Color3.new(1, 1, 1)
	topLine.BackgroundTransparency = 0.72
	topLine.BorderSizePixel = 0
	topLine.ZIndex = 29
	topLine.Parent = ribbon

	local bottomLine = Instance.new("Frame")
	bottomLine.Name = "BottomHairline"
	bottomLine.AnchorPoint = Vector2.new(0, 1)
	bottomLine.Position = UDim2.new(0, 0, 1, 0)
	bottomLine.Size = UDim2.new(1, 0, 0, 2)
	bottomLine.BackgroundColor3 = Color3.new(1, 1, 1)
	bottomLine.BackgroundTransparency = 0.78
	bottomLine.BorderSizePixel = 0
	bottomLine.ZIndex = 29
	bottomLine.Parent = ribbon

	local row = Instance.new("Frame")
	row.Name = "ContentRow"
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.5)
	row.Size = UDim2.new(0.9, 0, 0.88, 0)
	row.BackgroundTransparency = 1
	row.ZIndex = 30
	row.Parent = ribbon

	local sc = Instance.new("UIScale")
	sc.Scale = 1
	sc.Parent = row

	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lay.VerticalAlignment = Enum.VerticalAlignment.Center
	lay.Padding = UDim.new(0, 12)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.Name = "ZoneTitle"
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.Size = UDim2.new(0, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = "Forest"
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextTransparency = 1
	lbl.TextSize = 58
	lbl.LayoutOrder = 1
	lbl.ZIndex = 31
	lbl.Parent = row

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(10, 14, 10)
	stroke.Thickness = 4.2
	stroke.Transparency = 1
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = lbl

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 178, 42)),
		ColorSequenceKeypoint.new(0.48, Color3.fromRGB(178, 255, 92)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(46, 196, 46)),
	})
	grad.Parent = lbl

	-- Separate full-color Emoji label (no green UIGradient tinting!)
	local emo = Instance.new("TextLabel")
	emo.Name = "ZoneEmoji"
	emo.AutomaticSize = Enum.AutomaticSize.X
	emo.Size = UDim2.new(0, 0, 1, 0)
	emo.BackgroundTransparency = 1
	emo.Font = Enum.Font.FredokaOne
	emo.Text = "🌲"
	emo.TextColor3 = Color3.new(1, 1, 1)
	emo.TextTransparency = 1
	emo.TextSize = 54
	emo.LayoutOrder = 2
	emo.ZIndex = 31
	emo.Parent = row

	bannerFrame = ribbon
	bannerRow = row
	nameLabel = lbl
	emojiLabel = emo
	bannerGradient = grad
	nameStroke = stroke
	bannerScale = sc
end

function ZoneBanner.Show(zone: ZoneDef, holdOverride: number?)
	if not (bannerFrame and nameLabel and emojiLabel and bannerGradient and nameStroke and bannerScale) then
		return
	end
	playToken += 1
	local token = playToken

	nameLabel.Text = zone.nameText
	emojiLabel.Text = zone.emoji
	bannerGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, zone.gradStart),
		ColorSequenceKeypoint.new(0.48, zone.gradMid),
		ColorSequenceKeypoint.new(1, zone.gradEnd),
	})

	bannerFrame.Visible = true
	bannerFrame.BackgroundTransparency = 1
	nameLabel.TextTransparency = 1
	emojiLabel.TextTransparency = 1
	nameStroke.Transparency = 1
	bannerScale.Scale = 0.78

	-- Smooth pop & fade in
	TweenService:Create(bannerFrame, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.64,
	}):Play()
	TweenService:Create(nameLabel, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 0,
	}):Play()
	TweenService:Create(emojiLabel, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 0,
	}):Play()
	TweenService:Create(nameStroke, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 0,
	}):Play()
	TweenService:Create(bannerScale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()

	local holdTime = holdOverride or 2.2
	task.delay(holdTime, function()
		if playToken ~= token or not bannerFrame or not nameLabel or not emojiLabel or not nameStroke then
			return
		end
		local fadeOut = TweenService:Create(bannerFrame, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			BackgroundTransparency = 1,
		})
		TweenService:Create(nameLabel, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
		}):Play()
		TweenService:Create(emojiLabel, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
		}):Play()
		TweenService:Create(nameStroke, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Transparency = 1,
		}):Play()
		fadeOut:Play()
		fadeOut.Completed:Connect(function()
			if playToken == token and bannerFrame then
				bannerFrame.Visible = false
			end
		end)
	end)
end

-- Core rule evaluator: resets shownZones ONLY when returning to Safe Zone (z > SAFE_ZONE_Z)
function ZoneBanner.EvaluateZ(z: number): string?
	if z > ZoneBanner.SAFE_ZONE_Z then
		table.clear(shownZones)
		return nil
	end
	for _, zone in ipairs(ZoneBanner.ZONES) do
		if z <= zone.zMax and z >= zone.zMin then
			if not shownZones[zone.id] then
				shownZones[zone.id] = true
				triggerCounts[zone.id] = (triggerCounts[zone.id] or 0) + 1
				ZoneBanner.Show(zone)
				return zone.id
			end
			return nil
		end
	end
	return nil
end

function ZoneBanner.GetTriggerCount(zoneId: string): number
	return triggerCounts[zoneId] or 0
end

function ZoneBanner.Start(hudRoot: Instance)
	buildBanner(hudRoot)
	if started then
		return
	end
	started = true
	local localPlayer = Players.LocalPlayer
	RunService.Heartbeat:Connect(function()
		local char = localPlayer and localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			ZoneBanner.EvaluateZ(hrp.Position.Z)
		end
	end)
end

return ZoneBanner

