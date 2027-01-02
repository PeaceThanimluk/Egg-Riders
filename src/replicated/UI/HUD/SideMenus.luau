-- The buttons at the screen edges: Shop and Index on the left, Eggs and Pets on the right.
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local U = UDim2.fromOffset

local WHITE = Color3.new(1, 1, 1)
local BOOK_LINE = Color3.fromRGB(58, 86, 118)

type LeftButton = {
	name: string,
	order: number,
	rim: Color3,
	face: ColorSequence,
}

local function gradient(top: Color3, middle: Color3, bottom: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.45, middle),
		ColorSequenceKeypoint.new(1, bottom),
	})
end

local SHOP: LeftButton = {
	name = "Shop",
	order = 1,
	rim = Color3.fromRGB(10, 56, 12),
	face = gradient(Color3.fromRGB(112, 255, 82), Color3.fromRGB(42, 222, 36), Color3.fromRGB(16, 174, 20)),
}
local INDEX: LeftButton = {
	name = "Index",
	order = 2,
	rim = Color3.fromRGB(10, 38, 72),
	face = gradient(Color3.fromRGB(115, 228, 255), Color3.fromRGB(34, 176, 255), Color3.fromRGB(14, 124, 240)),
}
-- name (also the window it opens), icon, color
local RIGHT = { { "Eggs", "eggIcon", "gold" }, { "Pets", "paw", "blue" } }

-- A filled box. D.box alone is see-through.
local function plate(parent: Instance, name: string, x: number, y: number, w: number, h: number, z: number, color: Color3, kind: string?)
	local f = D.box(parent, name, x, y, w, h, z, kind)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	return f
end

local function round(parent: Instance, radius: UDim)
	Instance.new("UICorner", parent).CornerRadius = radius
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke", parent)
	s.Color = color
	s.Thickness = thickness
	return s
end

-- A column of buttons at the left (side 0) or right (side 1) edge.
local function column(hud: Instance, name: string, w: number, h: number, side: number, margin: number, gap: number, align: Enum.HorizontalAlignment)
	local frame = D.box(hud, name, 0, 0, w, h, 2)
	frame.AnchorPoint = Vector2.new(side, 0.5)
	frame.Position = UDim2.new(side, margin, 0.4, 0)
	local scale = Instance.new("UIScale", frame)
	local list = Instance.new("UIListLayout", frame)
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = align
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	return frame, scale
end

local function leftButton(menu: Instance, look: LeftButton, onActivated: (() -> ())?)
	local btn = plate(menu, look.name, 0, 0, 174, 50, 3, WHITE, "TextButton")
	btn.LayoutOrder = look.order
	round(btn, UDim.new(0, 8))
	stroke(btn, look.rim, 3.5).ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	-- The face cuts off the gradient and the bright inner rim at the rounded corners.
	local face = plate(btn, "Face", 0, 0, 0, 0, 3, WHITE)
	face.Size = UDim2.fromScale(1, 1)
	face.ClipsDescendants = true
	round(face, UDim.new(0, 8))
	local shade = Instance.new("UIGradient", face)
	shade.Rotation = 90
	shade.Color = look.face
	local rim = D.box(face, "InnerRim", 2, 2, 0, 0, 5)
	rim.Size = UDim2.new(1, -4, 1, -4)
	round(rim, UDim.new(0, 6))
	local shine = stroke(rim, WHITE, 2)
	shine.Transparency = 0.45
	shine.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local label = Instance.new("TextLabel", btn)
	label.Name = "Label"
	label.Position = U(50, 5)
	label.Size = U(114, 38)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = look.name
	label.TextColor3 = WHITE
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextScaled = true
	label.ZIndex = 7
	stroke(label, look.rim, 3.5).LineJoinMode = Enum.LineJoinMode.Round

	local scale = Instance.new("UIScale", btn)
	btn.MouseEnter:Connect(function() scale.Scale = 1.035 end)
	btn.MouseLeave:Connect(function() scale.Scale = 1 end)
	btn.MouseButton1Down:Connect(function() scale.Scale = 0.96 end)
	btn.MouseButton1Up:Connect(function() scale.Scale = 1 end)
	if onActivated then
		btn.Activated:Connect(function()
			scale.Scale = 1
			onActivated()
		end)
	end
	return btn
end

local function bookIcon(parent: Instance, rim: Color3)
	local holder = D.box(parent, "BookIcon", 11, 9, 32, 32, 7)
	local cover = plate(holder, "Cover", 4, 2, 24, 28, 7, WHITE)
	round(cover, UDim.new(0, 4))
	local shade = Instance.new("UIGradient", cover)
	shade.Rotation = 90
	shade.Color = ColorSequence.new(WHITE, Color3.fromRGB(205, 222, 238))
	stroke(cover, rim, 2.4)
	round(plate(cover, "Spine", 0, 0, 5, 28, 8, Color3.fromRGB(190, 214, 236)), UDim.new(0, 3))
	for i, width in { 12, 12, 9 } do
		round(plate(cover, "Frame", 8, 1 + 6 * i, width, 3, 8, BOOK_LINE), UDim.new(1, 0))
	end
end

local SideMenus = {}

-- `open` gets the name of the window whose button was clicked.
function SideMenus.new(hud: Instance, open: (name: string) -> ())
	local menu, menuScale = column(hud, "Menu", 176, 112, 0, 14, 10, Enum.HorizontalAlignment.Left)
	-- There is no shop window yet, so this button does nothing when clicked.
	local shop = leftButton(menu, SHOP, nil)
	D.icon(shop, "shop", 5, 4, 42).ZIndex = 7
	local index = leftButton(menu, INDEX, function() open("Index") end)
	bookIcon(index, INDEX.rim)

	local sideBar, sideBarScale = column(hud, "SideBar", 82, 174, 1, -14, 12, Enum.HorizontalAlignment.Center)
	for i, item in RIGHT do
		local name, icon, color = item[1], item[2], item[3]
		local btn = D.tile(sideBar, name, 0, 0, 80, 80, color, 3, function() open(name) end)
		btn.LayoutOrder = i
		D.icon(btn, icon, 11, 0, 58, true)
		D.text(btn, "Caption", name, 2, 50, 76, 23)
	end

	return {
		menu = menu,
		menuScale = menuScale,
		sideBar = sideBar,
		sideBarScale = sideBarScale,
	}
end

return SideMenus
