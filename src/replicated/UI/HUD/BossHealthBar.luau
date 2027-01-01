-- Top-center Boss Health Bar HUD with circular 3D boss portrait, boss name, and rounded red HP bar.
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local TweenService = game:GetService("TweenService")
local U, A = UDim2.fromOffset, Vector2.new

local BossHealthBar = {}

local STAGE_META: { [number]: { name: string, species: string, bg: Color3 } } = {
	[1] = {
		name = "Forest Golem",
		species = "ForestGolem",
		bg = Color3.fromRGB(24, 76, 20),
	},
	[2] = {
		name = "Anubis Guardian",
		species = "DesertAnubis",
		bg = Color3.fromRGB(92, 62, 22),
	},
}

local FILL_GRAD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(248, 78, 78)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(228, 48, 48)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(182, 26, 32)),
})

function BossHealthBar.new(parent: Instance)
	local container = Instance.new("Frame")
	container.Name = "BossHealthBar"
	container.AnchorPoint = A(0.5, 0)
	container.Position = UDim2.new(0.5, 0, 0, 10)
	container.Size = U(470, 86)
	container.BackgroundTransparency = 1
	container.Visible = false
	container.ZIndex = 12
	container.Parent = parent

	local groupScale = Instance.new("UIScale", container)

	-- Boss Name above the HP bar
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "BossName"
	nameLabel.Position = U(72, 1)
	nameLabel.Size = U(386, 32)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.Text = "Forest Golem"
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextScaled = true
	nameLabel.ZIndex = 6
	nameLabel.Parent = container
	local nameStroke = Instance.new("UIStroke", nameLabel)
	nameStroke.Color = Color3.new(0, 0, 0)
	nameStroke.Thickness = 3.5
	nameStroke.LineJoinMode = Enum.LineJoinMode.Round

	-- Rounded HP bar outer frame (holds black border stroke)
	local barTrack = Instance.new("Frame")
	barTrack.Name = "BarTrack"
	barTrack.Position = U(56, 36)
	barTrack.Size = U(402, 38)
	barTrack.BackgroundColor3 = Color3.fromRGB(48, 16, 20)
	barTrack.BorderSizePixel = 0
	barTrack.ZIndex = 2
	barTrack.Parent = container
	Instance.new("UICorner", barTrack).CornerRadius = UDim.new(0, 16)
	local barStroke = Instance.new("UIStroke", barTrack)
	barStroke.Color = Color3.new(0, 0, 0)
	barStroke.Thickness = 4
	barStroke.LineJoinMode = Enum.LineJoinMode.Round

	-- Inner clipping frame so the red fill stays cleanly inside the rounded track
	local barClip = Instance.new("Frame")
	barClip.Name = "BarClip"
	barClip.Size = UDim2.fromScale(1, 1)
	barClip.BackgroundTransparency = 1
	barClip.ClipsDescendants = true
	barClip.ZIndex = 3
	barClip.Parent = barTrack
	Instance.new("UICorner", barClip).CornerRadius = UDim.new(0, 16)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.ZIndex = 3
	fill.Parent = barClip
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 14)
	local grad = Instance.new("UIGradient", fill)
	grad.Color = FILL_GRAD
	grad.Rotation = 90

	-- HP text centered in the visible portion of the bar
	local hpLabel = Instance.new("TextLabel")
	hpLabel.Name = "HPLabel"
	hpLabel.Position = U(24, 0)
	hpLabel.Size = UDim2.new(1, -28, 1, 0)
	hpLabel.BackgroundTransparency = 1
	hpLabel.Font = Enum.Font.FredokaOne
	hpLabel.Text = "300 / 300 HP"
	hpLabel.TextColor3 = Color3.new(1, 1, 1)
	hpLabel.TextScaled = true
	hpLabel.ZIndex = 5
	hpLabel.Parent = barTrack
	local hpPad = Instance.new("UIPadding", hpLabel)
	hpPad.PaddingTop = UDim.new(0, 4)
	hpPad.PaddingBottom = UDim.new(0, 4)
	local hpStroke = Instance.new("UIStroke", hpLabel)
	hpStroke.Color = Color3.new(0, 0, 0)
	hpStroke.Thickness = 3.5
	hpStroke.LineJoinMode = Enum.LineJoinMode.Round

	-- Circular 3D Boss Portrait overlapping the left side of the bar
	local portraitFrame = Instance.new("Frame")
	portraitFrame.Name = "Portrait"
	portraitFrame.Position = U(8, 6)
	portraitFrame.Size = U(76, 76)
	portraitFrame.BackgroundColor3 = STAGE_META[1].bg
	portraitFrame.BorderSizePixel = 0
	portraitFrame.ZIndex = 8
	portraitFrame.Parent = container
	Instance.new("UICorner", portraitFrame).CornerRadius = UDim.new(1, 0)
	local portraitStroke = Instance.new("UIStroke", portraitFrame)
	portraitStroke.Color = Color3.new(0, 0, 0)
	portraitStroke.Thickness = 4.5

	local portraitClip = Instance.new("Frame")
	portraitClip.Name = "Clip"
	portraitClip.Size = UDim2.fromScale(1, 1)
	portraitClip.BackgroundTransparency = 1
	portraitClip.ClipsDescendants = true
	portraitClip.ZIndex = 9
	portraitClip.Parent = portraitFrame
	Instance.new("UICorner", portraitClip).CornerRadius = UDim.new(1, 0)

	local lastPortraitKey: string? = nil
	local lastRatio = -1
	local fillTween: Tween? = nil

	local api = {
		group = container,
		scale = groupScale,
	}

	function api.update(boss: any?, visible: boolean)
		container.Visible = visible and boss ~= nil
		if not container.Visible or not boss then
			return
		end

		local stage = boss.Stage or 1
		local meta = STAGE_META[stage] or STAGE_META[1]
		local species = (type(boss.BossId) == "string" and boss.BossId ~= "" and boss.BossId ~= "FrostDragon" and boss.BossId) or meta.species
		local portraitKey = tostring(stage) .. ":" .. species
		if lastPortraitKey ~= portraitKey then
			lastPortraitKey = portraitKey
			portraitFrame.BackgroundColor3 = meta.bg
			portraitClip:ClearAllChildren()
			Instance.new("UICorner", portraitClip).CornerRadius = UDim.new(1, 0)
			D.icon(portraitClip, "Pet:" .. species, -6, -6, 88, false)
			lastRatio = -1
		end

		local displayName = (type(boss.DisplayName) == "string" and boss.DisplayName ~= "" and boss.DisplayName)
			or (type(boss.Name) == "string" and boss.Name ~= "" and boss.Name)
			or meta.name
		if nameLabel.Text ~= displayName then
			nameLabel.Text = displayName
		end

		local maxHp = math.max(1, math.floor((boss.MaxHP or 1) + 0.5))
		local hp = math.clamp(math.floor((boss.HP or 0) + 0.5), 0, maxHp)
		local text = string.format("%d / %d HP", hp, maxHp)
		if hpLabel.Text ~= text then
			hpLabel.Text = text
		end

		local ratio = math.clamp(hp / maxHp, 0, 1)
		if math.abs(ratio - lastRatio) > 0.0005 then
			lastRatio = ratio
			if fillTween then
				fillTween:Cancel()
				fillTween = nil
			end
			if D.Motion then
				fillTween = TweenService:Create(
					fill,
					TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Size = UDim2.fromScale(ratio, 1) }
				)
				fillTween:Play()
			else
				fill.Size = UDim2.fromScale(ratio, 1)
			end
		end
	end

	return api
end

return BossHealthBar
