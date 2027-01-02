--!strict
-- Custom Roblox Backpack / Inventory overlay anchored directly above the 9-slot Hotbar.
-- Opened/closed via `~` (Backquote) and future Topbar Backpack icon (two-way synced via WindowManager).
-- Caches 3D ViewportFrame pet cards per pet Id + visual signature so search & tab switching never rebuild rigs.

local TweenService = game:GetService("TweenService")
local ui = script.Parent.Parent
local D = require(ui:WaitForChild("Kit"):WaitForChild("Draw"))
local InventoryState = require(ui:WaitForChild("State"):WaitForChild("InventoryState"))

local U, A = UDim2.fromOffset, Vector2.new

-- 5 columns and 2 full rows of cards: small enough to sit between the side buttons.
local PANEL_W = 584
local PANEL_H = 328
local TAB_W = 70
local TAB_H = 74
local TAB_GAP = 8
local CARD_W = 100
local CARD_H = 118 -- the pet, two lines for its name and one for its weight
local CARD_GAP = 10

local BG_COLOR = Color3.fromRGB(22, 24, 28)
local CARD_BG = Color3.fromRGB(16, 18, 22)
local HELD_GOLD = Color3.fromRGB(255, 214, 56)

local RARITY_COLORS: { [string]: Color3 } = {
	Starter = Color3.fromHex("74D8FF"),
	Common = Color3.fromHex("E6ECF5"),
	Uncommon = Color3.fromHex("52F25C"),
	Rare = Color3.fromHex("38A8FF"),
	Epic = Color3.fromHex("D452FF"),
	Legendary = Color3.fromHex("FFAE16"),
	Mythic = Color3.fromHex("FF465C"),
}

local MUTATION_COLORS: { [string]: Color3 } = {
	Silver = Color3.fromHex("E0EEFF"),
	Gold = Color3.fromHex("FFDA47"),
	Diamond = Color3.fromHex("67FFFF"),
	Rainbow = Color3.fromHex("FF8EEF"),
}

type CardEntry = {
	button: TextButton,
	stroke: UIStroke,
	label: TextLabel,
	weight: TextLabel,
	visualKey: string,
	pet: any,
	hovered: boolean,
}

type TabEntry = {
	id: InventoryState.CategoryId,
	button: TextButton,
	stroke: UIStroke,
}

export type Callbacks = {
	onSelectPet: (pet: any) -> (),
	onBeginDrag: ((pet: any, input: InputObject) -> ())?,
	shouldIgnoreClick: (() -> boolean)?,
}

local BackpackPanel = {}
BackpackPanel.Width = PANEL_W
BackpackPanel.Height = PANEL_H
BackpackPanel.TabsWidth = TAB_W + TAB_GAP -- sticks out on the left
BackpackPanel.ShiftRight = (CARD_W + CARD_GAP) / 2 -- half a column: there is more free room on the right

local function resolvePetTextColor(pet: any): Color3
	if pet.Mutation and MUTATION_COLORS[pet.Mutation] then
		return MUTATION_COLORS[pet.Mutation]
	end
	return RARITY_COLORS[pet.Rarity] or Color3.fromRGB(235, 240, 248)
end

local function petVisualKey(pet: any): string
	return tostring(pet.Species or "") .. "|" .. tostring(pet.Mutation or "")
end

-- Small outlined text on a card. The name and the weight have their own, so a long name never hides the weight.
local function cardText(card: TextButton, name: string, y: number, height: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = U(0, y)
	label.Size = U(CARD_W, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextSize = 14 -- text is rounded down to whole pixels, so on phones 13 looks smaller
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.ZIndex = 17
	label.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 1.8
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	return label
end

function BackpackPanel.key(player: any): string
	return InventoryState.key(player)
end

function BackpackPanel.new(parent: Instance, callbacks: Callbacks)
	local outer = Instance.new("Frame")
	outer.Name = "Backpack"
	outer.AnchorPoint = A(0.5, 1)
	outer.Position = UDim2.new(0.5, 0, 1, -94)
	outer.Size = U(PANEL_W, PANEL_H)
	outer.BackgroundTransparency = 1
	outer.BorderSizePixel = 0
	outer.Visible = false
	outer.Active = false
	outer.ClipsDescendants = false
	outer.ZIndex = 13
	outer.Parent = parent

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = outer

	-- Main translucent dark panel, centered above the 9-slot Hotbar.
	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Size = UDim2.fromScale(1, 1)
	main.BackgroundColor3 = BG_COLOR
	main.BackgroundTransparency = 0.34
	main.BorderSizePixel = 0
	main.Active = true
	main.ZIndex = 13
	main.Parent = outer
	Instance.new("UICorner", main).CornerRadius = UDim.new(0, 14)

	local mainStroke = Instance.new("UIStroke")
	mainStroke.Color = Color3.fromRGB(10, 12, 16)
	mainStroke.Thickness = 1.6
	mainStroke.Transparency = 0.45
	mainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	mainStroke.Parent = main

	-- Header: "All Items" + category count on the left, live "search" bar on the right.
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Position = U(18, 8)
	titleLabel.Size = U(230, 28)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.Text = "All Items"
	titleLabel.TextColor3 = Color3.fromRGB(218, 224, 232)
	titleLabel.TextSize = 24
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.ZIndex = 15
	titleLabel.Parent = main
	local titleStroke = Instance.new("UIStroke")
	titleStroke.Color = Color3.new(0, 0, 0)
	titleStroke.Thickness = 1.5
	titleStroke.Transparency = 0.35
	titleStroke.Parent = titleLabel

	local countLabel = Instance.new("TextLabel")
	countLabel.Name = "Count"
	countLabel.Position = U(18, 36)
	countLabel.Size = U(230, 20)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = Enum.Font.GothamBold
	countLabel.Text = "Pets: 0"
	countLabel.TextColor3 = Color3.fromRGB(242, 245, 250)
	countLabel.TextSize = 15
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.ZIndex = 15
	countLabel.Parent = main
	local countStroke = Instance.new("UIStroke")
	countStroke.Color = Color3.new(0, 0, 0)
	countStroke.Thickness = 1.6
	countStroke.Parent = countLabel

	-- Search input pill (top-right).
	local searchHolder = Instance.new("Frame")
	searchHolder.Name = "Search"
	searchHolder.AnchorPoint = A(1, 0)
	searchHolder.Position = UDim2.new(1, -18, 0, 12)
	searchHolder.Size = U(184, 32)
	searchHolder.BackgroundColor3 = Color3.fromRGB(48, 52, 58)
	searchHolder.BackgroundTransparency = 0.38
	searchHolder.BorderSizePixel = 0
	searchHolder.ZIndex = 15
	searchHolder.Parent = main
	Instance.new("UICorner", searchHolder).CornerRadius = UDim.new(0, 8)

	local searchStroke = Instance.new("UIStroke")
	searchStroke.Color = Color3.new(1, 1, 1)
	searchStroke.Thickness = 1.2
	searchStroke.Transparency = 0.84
	searchStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	searchStroke.Parent = searchHolder

	local searchBox = Instance.new("TextBox")
	searchBox.Name = "Input"
	searchBox.Position = U(10, 0)
	searchBox.Size = UDim2.new(1, -34, 1, 0)
	searchBox.BackgroundTransparency = 1
	searchBox.Font = Enum.Font.GothamBold
	searchBox.PlaceholderText = "search"
	searchBox.PlaceholderColor3 = Color3.fromRGB(165, 172, 182)
	searchBox.Text = ""
	searchBox.TextColor3 = Color3.new(1, 1, 1)
	searchBox.TextSize = 16
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.ClearTextOnFocus = false
	searchBox.ZIndex = 16
	searchBox.Parent = searchHolder

	local clearBtn = Instance.new("TextButton")
	clearBtn.Name = "Clear"
	clearBtn.AnchorPoint = A(1, 0.5)
	clearBtn.Position = UDim2.new(1, -4, 0.5, 0)
	clearBtn.Size = U(24, 24)
	clearBtn.BackgroundTransparency = 1
	clearBtn.Font = Enum.Font.GothamBold
	clearBtn.Text = "×"
	clearBtn.TextColor3 = Color3.fromRGB(210, 216, 226)
	clearBtn.TextSize = 18
	clearBtn.Visible = false
	clearBtn.AutoButtonColor = false
	clearBtn.ZIndex = 16
	clearBtn.Parent = searchHolder

	-- 5-column scrollable grid of cached item cards.
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Grid"
	grid.Position = U(14, 62)
	grid.Size = U(PANEL_W - 28, PANEL_H - 72)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new(0, 0, 0, 0)
	grid.ScrollBarThickness = 5
	grid.ScrollBarImageColor3 = Color3.fromRGB(190, 198, 210)
	grid.ScrollBarImageTransparency = 0.35
	grid.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	grid.ZIndex = 14
	grid.Parent = main

	local gridPadding = Instance.new("UIPadding")
	gridPadding.PaddingTop = UDim.new(0, 4)
	gridPadding.PaddingBottom = UDim.new(0, 6)
	gridPadding.PaddingLeft = UDim.new(0, 4)
	gridPadding.PaddingRight = UDim.new(0, 8)
	gridPadding.Parent = grid

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = U(CARD_W, CARD_H)
	gridLayout.CellPadding = U(CARD_GAP, CARD_GAP)
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	gridLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid

	local emptyLabel = Instance.new("TextLabel")
	emptyLabel.Name = "Empty"
	emptyLabel.AnchorPoint = A(0.5, 0.5)
	emptyLabel.Position = UDim2.new(0.5, 0, 0.58, 0)
	emptyLabel.Size = U(PANEL_W - 80, 48)
	emptyLabel.TextWrapped = true
	emptyLabel.BackgroundTransparency = 1
	emptyLabel.Font = Enum.Font.GothamBold
	emptyLabel.Text = ""
	emptyLabel.TextColor3 = Color3.fromRGB(180, 188, 200)
	emptyLabel.TextSize = 16
	emptyLabel.Visible = false
	emptyLabel.ZIndex = 15
	emptyLabel.Parent = main

	-- Floating vertical category tabs outside the left edge (Pets / Eggs / Gear).
	local tabRail = Instance.new("Frame")
	tabRail.Name = "Tabs"
	tabRail.Position = U(-(TAB_W + TAB_GAP), 0)
	tabRail.Size = U(TAB_W, PANEL_H)
	tabRail.BackgroundTransparency = 1
	tabRail.BorderSizePixel = 0
	tabRail.ZIndex = 14
	tabRail.Parent = outer

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Vertical
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	tabLayout.Padding = UDim.new(0, TAB_GAP)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabRail

	local cardCache: { [string]: CardEntry } = {}
	local tabEntries: { TabEntry } = {}
	local lastPlayer: any = nil
	local isOpen = false

	local function styleCardStroke(entry: CardEntry, held: boolean)
		if held then
			entry.stroke.Color = HELD_GOLD
			entry.stroke.Thickness = 2.5
			entry.stroke.Transparency = 0
		elseif entry.hovered then
			entry.stroke.Color = Color3.new(1, 1, 1)
			entry.stroke.Thickness = 2
			entry.stroke.Transparency = 0.4
		else
			entry.stroke.Color = Color3.new(1, 1, 1)
			entry.stroke.Thickness = 1.4
			entry.stroke.Transparency = 0.86
		end
	end

	local function createPetCard(pet: any): CardEntry
		local card = Instance.new("TextButton")
		card.Name = "Pet_" .. tostring(pet.Id)
		card.Size = U(CARD_W, CARD_H)
		card.BackgroundColor3 = CARD_BG
		card.BackgroundTransparency = 0.36
		card.BorderSizePixel = 0
		card.AutoButtonColor = false
		card.Text = ""
		card.ZIndex = 15
		card.Parent = grid
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 1.4
		stroke.Transparency = 0.86
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = card

		local portrait = D.icon(card, "Pet:" .. tostring(pet.Species), 14, 1, 72, false, pet.Mutation)
		if portrait then
			portrait.ZIndex = 16
		end

		local lbl = cardText(card, "Label", 65, 34) -- room for two lines
		lbl.Text = InventoryState.petDisplayName(pet)
		lbl.TextColor3 = resolvePetTextColor(pet)
		local weight = cardText(card, "Weight", 98, 17)
		weight.Text = InventoryState.petWeightLabel(pet)

		local cardScale = Instance.new("UIScale")
		cardScale.Scale = 1
		cardScale.Parent = card

		local entry: CardEntry = {
			button = card,
			stroke = stroke,
			label = lbl,
			weight = weight,
			visualKey = petVisualKey(pet),
			pet = pet,
			hovered = false,
		}

		local function tweenScale(target: number)
			if D.Motion then
				TweenService:Create(cardScale, TweenInfo.new(0.08), { Scale = target }):Play()
			else
				cardScale.Scale = target
			end
		end

		card.MouseEnter:Connect(function()
			entry.hovered = true
			tweenScale(1.035)
			styleCardStroke(entry, InventoryState.isHeld(lastPlayer, entry.pet.Id))
		end)
		card.MouseLeave:Connect(function()
			entry.hovered = false
			tweenScale(1)
			styleCardStroke(entry, InventoryState.isHeld(lastPlayer, entry.pet.Id))
		end)
		card.InputBegan:Connect(function(input)
			if callbacks.onBeginDrag then
				callbacks.onBeginDrag(entry.pet, input)
			end
		end)
		card.MouseButton1Down:Connect(function()
			tweenScale(0.95)
		end)
		card.MouseButton1Up:Connect(function()
			tweenScale(1)
		end)
		card.Activated:Connect(function()
			tweenScale(1)
			if callbacks.shouldIgnoreClick and callbacks.shouldIgnoreClick() then
				return
			end
			callbacks.onSelectPet(entry.pet)
		end)

		return entry
	end

	local function refreshTabStyles()
		local activeCat = InventoryState.activeCategory
		for _, tab in tabEntries do
			local active = tab.id == activeCat
			tab.button.BackgroundTransparency = active and 0.20 or 0.40
			tab.stroke.Transparency = active and 0 or 1
		end
	end

	local function updateHeader(player: any)
		local activeCat = InventoryState.activeCategory
		local count, max = InventoryState.categoryCount(player, activeCat)
		countLabel.Text = `{activeCat}: {count}{if max then `/{max}` else ""}`
	end

	local function renderItems(player: any)
		lastPlayer = player
		refreshTabStyles()
		updateHeader(player)

		local activeCat = InventoryState.activeCategory
		local query = InventoryState.searchQuery

		if activeCat ~= "Pets" then
			for _, entry in cardCache do
				entry.button.Visible = false
			end
			emptyLabel.Text = "No eggs in backpack"
			emptyLabel.Visible = true
			return
		end

		-- Only display bag pets NOT currently assigned to Hotbar slots 1-9.
		local backpackPets = InventoryState.backpackPets(player)
		local aliveIds: { [string]: boolean } = {}
		local visibleCount = 0

		for index, pet in backpackPets do
			local id = tostring(pet.Id)
			aliveIds[id] = true

			local vKey = petVisualKey(pet)
			local entry = cardCache[id]
			if entry and entry.visualKey ~= vKey then
				entry.button:Destroy()
				entry = nil
				cardCache[id] = nil
			end
			if not entry then
				entry = createPetCard(pet)
				cardCache[id] = entry
			else
				entry.pet = pet
				entry.label.Text = InventoryState.petDisplayName(pet)
				entry.weight.Text = InventoryState.petWeightLabel(pet)
				entry.label.TextColor3 = resolvePetTextColor(pet)
			end

			local show = InventoryState.matchesSearch(pet, query)
			entry.button.LayoutOrder = index
			entry.button.Visible = show
			styleCardStroke(entry, InventoryState.isHeld(player, id))
			if show then
				visibleCount += 1
			end
		end

		-- Prune cards for pets that moved onto Hotbar, into pen, mounted, or were sold.
		for id, entry in cardCache do
			if not aliveIds[id] then
				entry.button:Destroy()
				cardCache[id] = nil
			end
		end

		if visibleCount == 0 then
			if query ~= "" then
				emptyLabel.Text = "No pets match your search"
			elseif #InventoryState.bagPets(player) > 0 then
				emptyLabel.Text = "All bag pets are in your hotbar — drag one here to store"
			else
				emptyLabel.Text = "No pets in your bag"
			end
			emptyLabel.Visible = true
		else
			emptyLabel.Visible = false
		end
	end

	for index, def in InventoryState.Categories do
		local tab = Instance.new("TextButton")
		tab.Name = "Tab_" .. def.id
		tab.LayoutOrder = index
		tab.Size = U(TAB_W, TAB_H)
		tab.BackgroundColor3 = BG_COLOR
		tab.BackgroundTransparency = 0.40
		tab.BorderSizePixel = 0
		tab.AutoButtonColor = false
		tab.Text = ""
		tab.ZIndex = 15
		tab.Parent = tabRail
		Instance.new("UICorner", tab).CornerRadius = UDim.new(0, 10)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 2.5
		stroke.Transparency = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = tab

		local tabLbl = Instance.new("TextLabel")
		tabLbl.Name = "Label"
		tabLbl.Position = U(4, 3)
		tabLbl.Size = U(TAB_W - 8, 18)
		tabLbl.BackgroundTransparency = 1
		tabLbl.Font = Enum.Font.GothamBlack
		tabLbl.Text = def.label
		tabLbl.TextColor3 = Color3.new(1, 1, 1)
		tabLbl.TextSize = 14
		tabLbl.ZIndex = 16
		tabLbl.Parent = tab
		local tabLblStroke = Instance.new("UIStroke")
		tabLblStroke.Color = Color3.new(0, 0, 0)
		tabLblStroke.Thickness = 1.6
		tabLblStroke.Parent = tabLbl

		local tabIcon = D.image(tab, def.iconKey, 13, 22, 44, 16)
		if tabIcon then
			tabIcon.ZIndex = 16
		end

		local tabScale = Instance.new("UIScale")
		tabScale.Scale = 1
		tabScale.Parent = tab

		tab.MouseEnter:Connect(function()
			if D.Motion then
				TweenService:Create(tabScale, TweenInfo.new(0.08), { Scale = 1.04 }):Play()
			end
		end)
		tab.MouseLeave:Connect(function()
			if D.Motion then
				TweenService:Create(tabScale, TweenInfo.new(0.08), { Scale = 1 }):Play()
			end
		end)
		tab.Activated:Connect(function()
			if InventoryState.setCategory(def.id) then
				grid.CanvasPosition = Vector2.zero
				if lastPlayer then
					renderItems(lastPlayer)
				else
					refreshTabStyles()
				end
			end
		end)

		table.insert(tabEntries, {
			id = def.id,
			button = tab,
			stroke = stroke,
		})
	end

	searchBox.Focused:Connect(function()
		searchStroke.Transparency = 0.25
	end)
	searchBox.FocusLost:Connect(function()
		searchStroke.Transparency = 0.84
	end)
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local text = searchBox.Text
		clearBtn.Visible = text ~= ""
		if InventoryState.setSearchQuery(text) and lastPlayer then
			renderItems(lastPlayer)
		end
	end)
	clearBtn.Activated:Connect(function()
		searchBox.Text = ""
	end)

	refreshTabStyles()

	local api = {
		group = outer,
		scale = panelScale,
	}

	function api.isOpen(): boolean
		return isOpen
	end

	function api.setVisible(visible: boolean, _instant: boolean?)
		isOpen = visible
		outer.Visible = visible
		if not visible and searchBox:IsFocused() then
			searchBox:ReleaseFocus()
		end
	end

	function api.render(player: any)
		renderItems(player)
	end

	function api.containsPoint(x: number, y: number): boolean
		if not outer.Visible then
			return false
		end
		local pos = main.AbsolutePosition
		local size = main.AbsoluteSize
		return x >= pos.X and x <= pos.X + size.X and y >= pos.Y and y <= pos.Y + size.Y
	end

	function api.setDropHighlight(active: boolean)
		if active then
			mainStroke.Color = Color3.fromRGB(110, 225, 255)
			mainStroke.Thickness = 2.6
			mainStroke.Transparency = 0
		else
			mainStroke.Color = Color3.fromRGB(10, 12, 16)
			mainStroke.Thickness = 1.6
			mainStroke.Transparency = 0.45
		end
	end

	function api.setScrollingEnabled(enabled: boolean)
		grid.ScrollingEnabled = enabled
	end

	return api
end

return BackpackPanel
