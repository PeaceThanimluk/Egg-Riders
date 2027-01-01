--!strict
-- Shared studded surfaces and buttons for the slide-out drawers (Pets, Growing Eggs).
-- Each style keeps its own corner, stud and color settings, so both drawers keep their look.
local TweenService = game:GetService("TweenService")

local U = UDim2.fromOffset
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

export type Palette = { outer: Color3, inner: Color3, stud: Color3, grad: ColorSequence }
type Style = {
	corner: number,
	rimCorner: number,
	rimTransparency: number,
	studPitch: number,
	studSize: number,
	studTransparency: number,
	palettes: { [string]: Palette },
}
-- style: "eggs" (default) or "pets". noStuds: plain gradient face.
export type ButtonOptions = { style: string?, noStuds: boolean? }

local function gradient(top: Color3, mid: Color3, bottom: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.5, mid),
		ColorSequenceKeypoint.new(1, bottom),
	})
end

local STYLES: { [string]: Style } = {
	eggs = {
		corner = 6,
		rimCorner = 4,
		rimTransparency = 0.25,
		studPitch = 20,
		studSize = 11,
		studTransparency = 0.56,
		palettes = {
			silverMuted = {
				outer = Color3.fromRGB(30, 34, 42),
				inner = Color3.fromRGB(228, 232, 240),
				stud = Color3.fromRGB(124, 130, 140),
				grad = gradient(Color3.fromRGB(214, 218, 226), Color3.fromRGB(178, 182, 192), Color3.fromRGB(142, 146, 158)),
			},
			green = {
				outer = Color3.fromRGB(8, 52, 8),
				inner = Color3.fromRGB(176, 255, 138),
				stud = Color3.fromRGB(18, 164, 8),
				grad = gradient(Color3.fromRGB(116, 255, 58), Color3.fromRGB(50, 240, 24), Color3.fromRGB(22, 206, 10)),
			},
			red = {
				outer = Color3.fromRGB(20, 8, 8),
				inner = Color3.fromRGB(255, 146, 142),
				stud = Color3.fromRGB(165, 10, 10),
				grad = gradient(Color3.fromRGB(255, 62, 54), Color3.fromRGB(238, 28, 24), Color3.fromRGB(204, 16, 16)),
			},
		},
	},
	pets = {
		corner = 7,
		rimCorner = 5,
		rimTransparency = 0.2,
		studPitch = 18,
		studSize = 10,
		studTransparency = 0.62,
		palettes = {
			green = {
				outer = Color3.fromRGB(14, 34, 10),
				inner = Color3.fromRGB(190, 255, 160),
				stud = Color3.fromRGB(18, 152, 8),
				grad = gradient(Color3.fromRGB(116, 255, 62), Color3.fromRGB(58, 240, 28), Color3.fromRGB(28, 206, 12)),
			},
			red = {
				outer = Color3.fromRGB(36, 8, 8),
				inner = Color3.fromRGB(255, 146, 142),
				stud = Color3.fromRGB(165, 10, 10),
				grad = gradient(Color3.fromRGB(255, 62, 54), Color3.fromRGB(238, 28, 24), Color3.fromRGB(204, 16, 16)),
			},
		},
	},
}

local function styleOf(name: string?): Style
	local style = STYLES[name or "eggs"]
	assert(style, "StudKit: unknown style " .. tostring(name))
	return style
end

local function paletteOf(style: Style, key: string): Palette
	local palette = style.palettes[key]
	assert(palette, "StudKit: unknown palette " .. tostring(key))
	return palette
end

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function border(parent: Instance, name: string, color: Color3, thickness: number, transparency: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Name = name
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local StudKit = {}

function StudKit.palette(key: string, styleName: string?): Palette
	return paletteOf(styleOf(styleName), key)
end

-- Fills a w x h pixel area of parent with a centered grid of small rounded squares.
function StudKit.grid(parent: Instance, w: number, h: number, pitch: number, size: number, color: Color3, transparency: number, z: number)
	local cols = math.max(1, math.floor(w / pitch))
	local rows = math.max(1, math.floor(h / pitch))
	local startX = math.floor((w - cols * pitch) * 0.5 + (pitch - size) * 0.5)
	local startY = math.floor((h - rows * pitch) * 0.5 + (pitch - size) * 0.5)
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local stud = Instance.new("Frame")
			stud.Name = "Stud"
			stud.Size = U(size, size)
			stud.Position = U(startX + c * pitch, startY + r * pitch)
			stud.BackgroundColor3 = color
			stud.BackgroundTransparency = transparency
			stud.BorderSizePixel = 0
			stud.ZIndex = z
			round(stud, 2)
			stud.Parent = parent
		end
	end
end

-- size must be in pixels (Offset), because the stud grid is laid out from it.
-- Returns the button and a function that recolors it to another palette of the same style.
function StudKit.button(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, paletteKey: string, z: number, onClick: () -> (), options: ButtonOptions?): (TextButton, (string) -> ())
	local style = styleOf(options and options.style)
	local palette = paletteOf(style, paletteKey)

	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Position = position
	btn.Size = size
	btn.BackgroundColor3 = WHITE
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = z
	round(btn, style.corner)
	local outer = border(btn, "OuterStroke", palette.outer, 2.8, 0)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = WHITE
	face.BorderSizePixel = 0
	face.ClipsDescendants = true
	face.ZIndex = z
	face.Parent = btn
	round(face, style.corner)
	local grad = Instance.new("UIGradient")
	grad.Name = "Grad"
	grad.Rotation = 90
	grad.Color = palette.grad
	grad.Parent = face

	if not (options and options.noStuds) then
		StudKit.grid(face, size.X.Offset, size.Y.Offset, style.studPitch, style.studSize, palette.stud, style.studTransparency, z + 1)
	end

	local rim = Instance.new("Frame")
	rim.Name = "InnerRim"
	rim.Size = UDim2.new(1, -4, 1, -4)
	rim.Position = U(2, 2)
	rim.BackgroundTransparency = 1
	rim.BorderSizePixel = 0
	rim.ZIndex = z + 2
	rim.Parent = face
	round(rim, style.rimCorner)
	local inner = border(rim, "InnerStroke", palette.inner, 1.8, style.rimTransparency)

	local label = Instance.new("TextLabel")
	label.Name = "Caption"
	label.Position = U(6, 4)
	label.Size = UDim2.new(1, -12, 1, -8)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = text
	label.TextColor3 = WHITE
	label.TextScaled = true
	label.ZIndex = z + 3
	label.Parent = btn
	local labelStroke = Instance.new("UIStroke")
	labelStroke.Color = BLACK
	labelStroke.Thickness = 2.8
	labelStroke.LineJoinMode = Enum.LineJoinMode.Round
	labelStroke.Parent = label

	local scale = Instance.new("UIScale")
	scale.Parent = btn
	local function toScale(value: number)
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = value }):Play()
	end
	btn.MouseEnter:Connect(function() toScale(1.035) end)
	btn.MouseLeave:Connect(function() toScale(1) end)
	btn.MouseButton1Down:Connect(function() toScale(0.95) end)
	btn.MouseButton1Up:Connect(function() toScale(1) end)
	btn.Activated:Connect(function()
		toScale(1)
		onClick()
	end)
	btn.Parent = parent

	local function setPalette(key: string)
		local nextPalette = paletteOf(style, key)
		outer.Color = nextPalette.outer
		grad.Color = nextPalette.grad
		inner.Color = nextPalette.inner
		for _, child in face:GetChildren() do
			if child.Name == "Stud" and child:IsA("Frame") then
				child.BackgroundColor3 = nextPalette.stud
			end
		end
	end

	return btn, setPalette
end

return StudKit
