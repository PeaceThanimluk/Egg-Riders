--!strict
-- Egg Riders UI Theme, Glossy 3D Icon Sheet & Reusable Styling Helpers

local TweenService = game:GetService("TweenService")

local UITheme = {}

UITheme.Colors = {
	PanelBg = Color3.fromRGB(26, 33, 46),
	PanelBgLight = Color3.fromRGB(38, 48, 66),
	CardBg = Color3.fromRGB(46, 58, 78),
	CardBgSelected = Color3.fromRGB(56, 76, 102),
	StrokeDark = Color3.fromRGB(16, 20, 30),
	StrokeGold = Color3.fromRGB(255, 208, 72),
	StrokeLight = Color3.fromRGB(120, 144, 178),

	TextPrimary = Color3.fromRGB(250, 252, 255),
	TextSecondary = Color3.fromRGB(190, 204, 224),
	TextDark = Color3.fromRGB(28, 32, 42),

	Gold = Color3.fromRGB(255, 204, 51),
	GoldDark = Color3.fromRGB(214, 152, 18),
	Emerald = Color3.fromRGB(54, 208, 122),
	EmeraldDark = Color3.fromRGB(29, 148, 84),
	Sky = Color3.fromRGB(64, 174, 255),
	SkyDark = Color3.fromRGB(36, 120, 204),
	Coral = Color3.fromRGB(244, 86, 86),
	CoralDark = Color3.fromRGB(186, 48, 48),
	Amber = Color3.fromRGB(255, 166, 48),
	Purple = Color3.fromRGB(168, 108, 255),
}

UITheme.RarityColors = {
	Starter = Color3.fromRGB(196, 208, 224),
	Common = Color3.fromRGB(180, 192, 206),
	Uncommon = Color3.fromRGB(74, 214, 128),
	Rare = Color3.fromRGB(72, 176, 255),
	Epic = Color3.fromRGB(188, 108, 255),
	Legendary = Color3.fromRGB(255, 196, 46),
}

UITheme.Fonts = {
	Heading = Enum.Font.FredokaOne,
	Bold = Enum.Font.GothamBold,
	Regular = Enum.Font.GothamMedium,
}

UITheme.IconSheetId = "rbxassetid://94210815996375"
UITheme.IconCellSize = 256

-- (col, row) 0-indexed on 4x4 1024x1024 transparent spritesheet
UITheme.Icons = {
	Shop = Vector2.new(0, 0),
	Gift = Vector2.new(1, 0),
	Calendar = Vector2.new(2, 0),
	Check = Vector2.new(3, 0),
	Wheel = Vector2.new(0, 1),
	Timer = Vector2.new(1, 1),
	Potion = Vector2.new(2, 1),
	Sneaker = Vector2.new(3, 1),
	CashStack = Vector2.new(0, 2),
	Key = Vector2.new(1, 2),
	Chest = Vector2.new(2, 2),
	Torch = Vector2.new(3, 2),
	CrystalBall = Vector2.new(0, 3),
	Gear = Vector2.new(1, 3),
	CashBill = Vector2.new(2, 3),
	Trophy = Vector2.new(3, 3),
}

function UITheme.GetRarityColor(rarity: string?): Color3
	if rarity and UITheme.RarityColors[rarity] then
		return UITheme.RarityColors[rarity]
	end
	return UITheme.RarityColors.Common
end

function UITheme.FormatNumber(n: number): string
	local absN = math.abs(n)
	if absN >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif absN >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif absN >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(math.floor(n + 0.5))
end

function UITheme.FormatTime(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	local mins = math.floor(s / 60)
	local secs = s % 60
	return string.format("%02d:%02d", mins, secs)
end

-- "1 in 1,250", with ≈ in front when the number is rounded. A pet without odds is a starter.
function UITheme.FormatOdds(value: number?): string
	if not value then
		return "Starter"
	end
	local rounded = math.round(value * 100) / 100
	local whole = math.floor(rounded)
	local frac = rounded - whole
	local digits = tostring(whole):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	if frac > 0 then
		return "≈ 1 in " .. digits .. string.format("%.2f", frac):sub(2)
	end
	return (if math.abs(value - whole) > 1e-6 then "≈ 1 in " else "1 in ") .. digits
end

-- "Gold Baby Dragon", or just "Baby Dragon" without a mutation.
function UITheme.FormatPetName(pet: any): string
	local species = pet.Species:gsub("(%l)(%u)", "%1 %2")
	return (pet.Mutation and pet.Mutation .. " " or "") .. species
end

function UITheme.CreateIcon(iconKey: string, size: UDim2, parent: Instance): ImageLabel
	local cell = UITheme.Icons[iconKey] or UITheme.Icons.Trophy
	local img = Instance.new("ImageLabel")
	img.Name = "Icon_" .. iconKey
	img.BackgroundTransparency = 1
	img.Size = size
	img.Image = UITheme.IconSheetId
	img.ImageRectSize = Vector2.new(UITheme.IconCellSize, UITheme.IconCellSize)
	img.ImageRectOffset = Vector2.new(cell.X * UITheme.IconCellSize, cell.Y * UITheme.IconCellSize)
	img.ScaleType = Enum.ScaleType.Fit
	img.Parent = parent
	return img
end

function UITheme.SetIcon(img: ImageLabel, iconKey: string)
	local cell = UITheme.Icons[iconKey] or UITheme.Icons.Trophy
	img.ImageRectOffset = Vector2.new(cell.X * UITheme.IconCellSize, cell.Y * UITheme.IconCellSize)
end

function UITheme.AddGlossGradient(parent: Instance, topColor: Color3, bottomColor: Color3): UIGradient
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(topColor, bottomColor)
	grad.Rotation = 90
	grad.Parent = parent
	return grad
end

function UITheme.AddCorner(parent: Instance, radiusPx: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radiusPx)
	c.Parent = parent
	return c
end

function UITheme.AddStroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UITheme.AddPadding(parent: Instance, top: number, bottom: number, left: number, right: number): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top)
	p.PaddingBottom = UDim.new(0, bottom)
	p.PaddingLeft = UDim.new(0, left)
	p.PaddingRight = UDim.new(0, right)
	p.Parent = parent
	return p
end

function UITheme.AddTextConstraint(parent: Instance, minSize: number, maxSize: number): UITextSizeConstraint
	local c = Instance.new("UITextSizeConstraint")
	c.MinTextSize = minSize
	c.MaxTextSize = maxSize
	c.Parent = parent
	return c
end

function UITheme.BindButtonFeedback(button: GuiButton)
	local baseColor = button.BackgroundColor3
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = baseColor:Lerp(Color3.new(1, 1, 1), 0.14),
		}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = baseColor,
		}):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = baseColor:Lerp(Color3.new(0, 0, 0), 0.14),
		}):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = baseColor,
		}):Play()
	end)
end

function UITheme.PopIn(frame: GuiObject)
	frame.Visible = true
	local uiScale = frame:FindFirstChildOfClass("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Parent = frame
	end
	uiScale.Scale = 0.88
	TweenService:Create(uiScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
end

return UITheme
