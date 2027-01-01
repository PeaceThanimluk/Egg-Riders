-- Bottom-left food and coin counters.
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local theme = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("UITheme"))
local U, A = UDim2.fromOffset, Vector2.new

type Row = {
	name: string,
	order: number,
	width: number,
	height: number,
	gap: number,
	icon: string,
	iconSize: number,
	labelName: string,
	labelSize: UDim2,
	text: string,
	color: Color3,
}

local FOOD: Row = {
	name = "Food",
	order = 1,
	width = 260,
	height = 52,
	gap = 8,
	icon = "meat",
	iconSize = 50,
	labelName = "Count",
	labelSize = U(200, 46),
	text = "0",
	color = Color3.fromRGB(255, 195, 55),
}
local WALLET: Row = {
	name = "Wallet",
	order = 2,
	width = 320,
	height = 66,
	gap = 10,
	icon = "cash",
	iconSize = 64,
	labelName = "Coins",
	labelSize = U(244, 58),
	text = "$0",
	color = Color3.fromRGB(0, 245, 50),
}

local function buildRow(parent: Instance, row: Row): TextLabel
	local holder = D.box(parent, row.name, 0, 0, row.width, row.height, 2)
	holder.LayoutOrder = row.order
	local layout = Instance.new("UIListLayout", holder)
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, row.gap)

	local iconHolder = D.box(holder, "Icon", 0, 0, row.iconSize, row.iconSize, 3)
	iconHolder.LayoutOrder = 1
	D.icon(iconHolder, row.icon, 0, 0, row.iconSize)

	local label = Instance.new("TextLabel")
	label.Name = row.labelName
	label.LayoutOrder = 2
	label.Size = row.labelSize
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = row.text
	label.TextColor3 = row.color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextScaled = true
	label.ZIndex = 3
	label.Parent = holder
	local stroke = Instance.new("UIStroke", label)
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 3.4
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	return label
end

local Resources = {}

function Resources.new(parent: Instance)
	local container = D.box(parent, "Resourse(2)", 0, 0, 320, 124, 2)
	container.AnchorPoint = A(0, 1)
	container.Position = UDim2.new(0, 14, 1, -14)
	local groupScale = Instance.new("UIScale", container)
	local layout = Instance.new("UIListLayout", container)
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)

	local foodLabel = buildRow(container, FOOD)
	local coinsLabel = buildRow(container, WALLET)

	local api = {
		group = container,
		scale = groupScale,
	}

	function api.update(coins: number, food: number)
		coinsLabel.Text = "$" .. theme.FormatNumber(coins)
		foodLabel.Text = theme.FormatNumber(food)
	end

	return api
end

return Resources
