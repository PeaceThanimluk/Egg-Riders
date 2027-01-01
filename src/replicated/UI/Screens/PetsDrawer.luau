-- Pets slide-out right drawer.
-- Lists every pet (penned first, then by income) with its rarity glow, mutation, income and an Equip / Unequip
-- button, plus an "Equip Best" button that fills the pen with the highest earners.
local TweenService = game:GetService("TweenService")
local kit = script.Parent.Parent:WaitForChild("Kit")
local D = require(kit:WaitForChild("Draw"))
local StudKit = require(kit:WaitForChild("StudKit"))
local theme = require(kit:WaitForChild("UITheme"))

local U, A = UDim2.fromOffset, Vector2.new
local BUTTON_STYLE = { style = "pets" }
local MAX_ACTIVE = 4

local PANEL_W = 460
local PANEL_H = 396
local HEADER_H = 54
local ROW_W = PANEL_W - 32
local TEXT_W = ROW_W - 228
local OPEN_POS = UDim2.new(1, -14, 0.5, 0)
local CLOSED_POS = UDim2.new(1, PANEL_W + 90, 0.5, 0)

local function gradient(top: string, mid: string, bottom: string): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(top)),
		ColorSequenceKeypoint.new(0.45, Color3.fromHex(mid)),
		ColorSequenceKeypoint.new(1, Color3.fromHex(bottom)),
	})
end

local RARITY_GRADIENTS: { [string]: ColorSequence } = {
	Starter = gradient("E2F9FF", "68D4FF", "1E82CC"),
	Common = gradient("F6F8FC", "BCC6D8", "6C768C"),
	Uncommon = gradient("DEFFD8", "60EE3A", "1A9E24"),
	Rare = gradient("DCF2FF", "3AAEFF", "1456D6"),
	Epic = gradient("F6DEFF", "C85EFF", "7620C8"),
	Legendary = gradient("FFF4C8", "FFBE2B", "D96B08"),
	Mythic = gradient("FFDCE2", "FF465C", "A80E22"),
}

local MUTATION_COLORS: { [string]: Color3 } = {
	Silver = Color3.fromHex("E0EEFF"),
	Gold = Color3.fromHex("FFDA47"),
	Diamond = Color3.fromHex("67FFFF"),
	Rainbow = Color3.fromHex("FF8EEF"),
}

local INCOME_GRADIENT = ColorSequence.new(Color3.fromRGB(165, 255, 148), Color3.fromRGB(68, 236, 72))

local function byIncome(a, b): boolean
	if a.IncomePerSecond ~= b.IncomePerSecond then
		return a.IncomePerSecond > b.IncomePerSecond
	end
	return a.Level > b.Level
end

type RowText = {
	name: string,
	text: string,
	y: number,
	height: number,
	color: Color3,
	minSize: number,
	maxSize: number,
	stroke: number,
	gradient: ColorSequence?,
}

local function addRowText(card: Instance, spec: RowText)
	local label = Instance.new("TextLabel", card)
	label.Name = spec.name
	label.Position = U(94, spec.y)
	label.Size = U(TEXT_W, spec.height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = spec.text
	label.TextColor3 = spec.color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextScaled = true
	label.ZIndex = 16
	local constraint = Instance.new("UITextSizeConstraint", label)
	constraint.MaxTextSize = spec.maxSize
	constraint.MinTextSize = spec.minSize
	if spec.gradient then
		local fill = Instance.new("UIGradient", label)
		fill.Rotation = 90
		fill.Color = spec.gradient
	end
	local stroke = Instance.new("UIStroke", label)
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = spec.stroke
	stroke.LineJoinMode = Enum.LineJoinMode.Round
end

-- Dark rounded card with the rarity-gradient square that sits behind the pet portrait.
local function buildCard(list: Instance, petId: string, order: number, rarityGradient: ColorSequence): Frame
	local card = Instance.new("Frame")
	card.Name = "Row_" .. petId
	card.Size = U(ROW_W, 90)
	card.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.LayoutOrder = order
	card.ZIndex = 14
	card.Parent = list
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
	local cardStroke = Instance.new("UIStroke", card)
	cardStroke.Color = Color3.fromRGB(224, 230, 242)
	cardStroke.Thickness = 2.2
	cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local cardGradient = Instance.new("UIGradient", card)
	cardGradient.Rotation = 90
	cardGradient.Color = ColorSequence.new(Color3.fromRGB(26, 28, 38), Color3.fromRGB(16, 18, 24))

	local glow = Instance.new("Frame", card)
	glow.Name = "Glow"
	glow.Position = U(9, 8)
	glow.Size = U(74, 74)
	glow.BackgroundColor3 = Color3.new(1, 1, 1)
	glow.BorderSizePixel = 0
	glow.ClipsDescendants = true
	glow.ZIndex = 15
	Instance.new("UICorner", glow).CornerRadius = UDim.new(0, 14)
	local glowStroke = Instance.new("UIStroke", glow)
	glowStroke.Color = Color3.fromRGB(10, 12, 18)
	glowStroke.Thickness = 2
	glowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local glowGradient = Instance.new("UIGradient", glow)
	glowGradient.Rotation = 90
	glowGradient.Color = rarityGradient
	for i = 0, 2 do
		local stripe = Instance.new("Frame", glow)
		stripe.Name = "Stripe" .. i
		stripe.Position = U(8 + i * 24, 0)
		stripe.Size = U(12, 74)
		stripe.BackgroundColor3 = Color3.new(1, 1, 1)
		stripe.BackgroundTransparency = 0.88
		stripe.BorderSizePixel = 0
		stripe.ZIndex = 15
	end
	return card
end

export type Callbacks = {
	close: () -> (),
	notify: (string, boolean?) -> (),
	getPlayer: () -> any, -- newest snapshot.Player
	select: (string) -> (), -- makes this the pet the HUD is showing
	setInPen: (string, boolean) -> (),
	dismount: () -> (),
}

local PetsDrawer = {}

-- Changes whenever the drawer has to be rendered again.
function PetsDrawer.key(p): string
	local keys = { "Pets", p.MountedPetId or "", p.HeldPetId or "", tostring(p.CarriedEggId) }
	for _, pet in p.Pets do
		table.insert(keys, pet.Id .. ":" .. (pet.InPen and "1" or "0") .. ":" .. pet.IncomePerSecond .. ":" .. pet.Level .. ":" .. (pet.Mutation or ""))
	end
	return table.concat(keys, "/")
end

function PetsDrawer.new(root: Instance, callbacks: Callbacks)
	-- Transparent container; the close tab and "Equip Best" float outside the panel.
	local frame = Instance.new("Frame")
	frame.Name = "PetsDrawer"
	frame.AnchorPoint = A(1, 0.5)
	frame.Position = CLOSED_POS
	frame.Size = U(PANEL_W, PANEL_H)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Active = false
	frame.ZIndex = 12
	frame.Parent = root
	local scale = Instance.new("UIScale", frame)

	-- Red ">" collapse tab attached on the left outside edge
	local closeTab = StudKit.button(frame, "CloseTab", ">", U(-58, math.floor(PANEL_H * 0.5 - 24)), U(48, 48), "red", 15, callbacks.close, BUTTON_STYLE)
	local closeCap = closeTab:FindFirstChild("Caption")
	if closeCap and closeCap:IsA("TextLabel") then
		closeCap.Position = U(2, 1)
		closeCap.Size = UDim2.new(1, -4, 1, -2)
	end

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Position = U(0, 0)
	panel.Size = U(PANEL_W, PANEL_H)
	panel.BackgroundColor3 = Color3.fromRGB(50, 52, 64)
	panel.BorderSizePixel = 0
	panel.ClipsDescendants = true
	panel.Active = true
	panel.ZIndex = 12
	panel.Parent = frame
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
	local panelStroke = Instance.new("UIStroke", panel)
	panelStroke.Color = Color3.fromRGB(16, 18, 24)
	panelStroke.Thickness = 3.5
	panelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	-- Dark recessed stud grid across the panel body
	local bodyStuds = Instance.new("Frame")
	bodyStuds.Name = "BodyStuds"
	bodyStuds.Position = U(0, HEADER_H)
	bodyStuds.Size = U(PANEL_W, PANEL_H - HEADER_H)
	bodyStuds.BackgroundTransparency = 1
	bodyStuds.BorderSizePixel = 0
	bodyStuds.ClipsDescendants = true
	bodyStuds.ZIndex = 12
	bodyStuds.Parent = panel
	StudKit.grid(bodyStuds, PANEL_W, PANEL_H - HEADER_H, 24, 12, Color3.fromRGB(34, 36, 46), 0.34, 12)

	-- Warm peach header with studs and a diagonal gloss streak
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = U(0, 0)
	header.Size = U(PANEL_W, HEADER_H)
	header.BackgroundColor3 = Color3.new(1, 1, 1)
	header.BorderSizePixel = 0
	header.ClipsDescendants = true
	header.ZIndex = 13
	header.Parent = panel
	local headerGradient = Instance.new("UIGradient", header)
	headerGradient.Rotation = 82
	headerGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(252, 222, 182)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(242, 190, 138)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(216, 158, 112)),
	})
	StudKit.grid(header, PANEL_W, HEADER_H, 22, 11, Color3.fromRGB(190, 132, 84), 0.8, 13)
	local gloss = Instance.new("Frame", header)
	gloss.Name = "Gloss"
	gloss.Position = U(64, -24)
	gloss.Size = U(84, 110)
	gloss.Rotation = 24
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.82
	gloss.BorderSizePixel = 0
	gloss.ZIndex = 14
	local divider = Instance.new("Frame", header)
	divider.Name = "Divider"
	divider.Position = U(0, HEADER_H - 3)
	divider.Size = U(PANEL_W, 3)
	divider.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	divider.BorderSizePixel = 0
	divider.ZIndex = 15

	local countLabel = Instance.new("TextLabel")
	countLabel.Name = "ActiveCount"
	countLabel.Position = U(14, 8)
	countLabel.Size = U(290, 36)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = Enum.Font.GothamBlack
	countLabel.Text = "0/" .. MAX_ACTIVE .. " Active"
	countLabel.TextColor3 = Color3.new(1, 1, 1)
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.TextScaled = true
	countLabel.ZIndex = 15
	countLabel.Parent = header
	local countStroke = Instance.new("UIStroke", countLabel)
	countStroke.Color = Color3.new(0, 0, 0)
	countStroke.Thickness = 3.2
	countStroke.LineJoinMode = Enum.LineJoinMode.Round

	local list = Instance.new("ScrollingFrame")
	list.Name = "AnimalsList"
	list.Position = U(10, HEADER_H + 8)
	list.Size = U(PANEL_W - 20, PANEL_H - HEADER_H - 18)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = Color3.fromRGB(190, 198, 214)
	list.ScrollBarImageTransparency = 0.25
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = U(0, 0)
	list.ZIndex = 13
	list.Parent = panel
	local pad = Instance.new("UIPadding", list)
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 6)
	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.Padding = UDim.new(0, 8)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list

	local function equipBest()
		local player = callbacks.getPlayer()
		local pets = player.Pets
		if #pets == 0 then
			return
		end
		local sorted = table.clone(pets)
		table.sort(sorted, byIncome)
		local desired = {}
		local picked = 0
		for _, pet in sorted do
			if picked >= MAX_ACTIVE then
				break
			end
			-- A rider carrying an egg cannot dismount, so the mounted pet has to stay out.
			if player.MountedPetId == pet.Id and player.CarriedEggId then
				continue
			end
			desired[pet.Id] = true
			picked += 1
		end

		local freed = false
		for _, pet in pets do
			if pet.InPen and not desired[pet.Id] then
				callbacks.setInPen(pet.Id, false)
				freed = true
			end
		end
		if player.MountedPetId and desired[player.MountedPetId] then
			callbacks.dismount()
			freed = true
		end
		local toEquip = {}
		for _, pet in sorted do
			if desired[pet.Id] and not pet.InPen then
				table.insert(toEquip, pet.Id)
			end
		end
		if not freed and #toEquip == 0 then
			callbacks.notify("Best pets are already active!")
			return
		end
		-- Give the server time to free the slots first.
		task.delay(freed and 0.18 or 0.02, function()
			for _, petId in toEquip do
				callbacks.setInPen(petId, true)
			end
		end)
		callbacks.notify("Equipped best income pets!")
	end
	StudKit.button(frame, "EquipBest", "Equip Best", U(PANEL_W - 194, PANEL_H + 10), U(194, 48), "green", 14, equipBest, BUTTON_STYLE)

	-- Slide open/close, same motion as the Growing Eggs drawer
	local slideTween: Tween? = nil
	local isOpen = false
	local function setVisible(show: boolean, instant: boolean?)
		isOpen = show
		if slideTween then
			slideTween:Cancel()
			slideTween = nil
		end
		if show then
			frame.Visible = true
			if instant or not D.Motion then
				frame.Position = OPEN_POS
			else
				slideTween = TweenService:Create(frame, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = OPEN_POS })
				slideTween:Play()
			end
		else
			if instant or not D.Motion or not frame.Visible then
				frame.Position = CLOSED_POS
				frame.Visible = false
			else
				local tw = TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = CLOSED_POS })
				slideTween = tw
				tw.Completed:Once(function()
					if not isOpen and slideTween == tw then
						frame.Visible = false
					end
				end)
				tw:Play()
			end
		end
	end

	local function toggleEquip(player: any, pet: any)
		callbacks.select(pet.Id)
		if pet.InPen then
			callbacks.setInPen(pet.Id, false)
		elseif player.MountedPetId == pet.Id then
			if player.CarriedEggId then
				callbacks.notify("Place your egg before equipping this pet", true)
				return
			end
			callbacks.dismount()
			task.delay(0.14, function()
				callbacks.setInPen(pet.Id, true)
			end)
		else
			callbacks.setInPen(pet.Id, true)
		end
	end

	local function buildRow(player: any, pet: any, order: number)
		local rarityGradient = RARITY_GRADIENTS[pet.Rarity] or RARITY_GRADIENTS.Common
		local card = buildCard(list, pet.Id, order, rarityGradient)
		local portrait = D.icon(card, "Pet:" .. pet.Species, 11, 10, 70, false, pet.Mutation)
		portrait.ZIndex = 16

		local hasMutation = pet.Mutation ~= nil and pet.Mutation ~= ""
		if hasMutation then
			addRowText(card, {
				name = "Mutation",
				text = string.upper(pet.Mutation),
				y = 7,
				height = 19,
				color = MUTATION_COLORS[pet.Mutation] or MUTATION_COLORS.Gold,
				minSize = 10,
				maxSize = 16,
				stroke = 2.4,
			})
		end
		local displayName = pet.Species:gsub("(%l)(%u)", "%1 %2")
		addRowText(card, {
			name = "PetName",
			text = displayName,
			y = hasMutation and 27 or 16,
			height = 30,
			color = Color3.new(1, 1, 1),
			minSize = 13,
			maxSize = 24,
			stroke = 2.8,
			gradient = rarityGradient,
		})
		local rate = theme.FormatNumber(pet.IncomePerSecond):gsub("%.0(%a)$", "%1")
		addRowText(card, {
			name = "Income",
			text = "$" .. rate .. "/s",
			y = hasMutation and 58 or 49,
			height = 24,
			color = Color3.fromRGB(98, 255, 90),
			minSize = 12,
			maxSize = 21,
			stroke = 2.6,
			gradient = INCOME_GRADIENT,
		})

		StudKit.button(card, "ToggleEquip", pet.InPen and "Unequip" or "Equip", U(ROW_W - 124, 20), U(114, 50), pet.InPen and "red" or "green", 16, function()
			toggleEquip(player, pet)
		end, BUTTON_STYLE)
	end

	local function render(player: any, activeCount: number)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		countLabel.Text = activeCount .. "/" .. MAX_ACTIVE .. " Active"
		if #player.Pets == 0 then
			D.text(list, "Empty", "Waiting for your starter pet...", 10, 40, 330, 36)
			return
		end
		local ordered = table.clone(player.Pets)
		table.sort(ordered, function(a, b)
			if a.InPen ~= b.InPen then
				return a.InPen
			end
			return byIncome(a, b)
		end)
		for order, pet in ordered do
			buildRow(player, pet, order)
		end
	end

	return {
		frame = frame,
		scale = scale,
		setVisible = setVisible,
		render = render,
	}
end

return PetsDrawer
