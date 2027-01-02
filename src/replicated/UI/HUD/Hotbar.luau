-- Bottom-center carry hotbar: one slot per bag pet (not in the pen, not mounted), picked with a click or the number keys.
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local InventoryState = require(script.Parent.Parent:WaitForChild("State"):WaitForChild("InventoryState"))
local U, A = UDim2.fromOffset, Vector2.new

local MAX_SLOTS = InventoryState.MAX_HOTBAR_SLOTS
local SLOT_SIZE = 70
local SLOT_GAP = 8
local HOTBAR_WIDTH = MAX_SLOTS * SLOT_SIZE + (MAX_SLOTS - 1) * SLOT_GAP
local BOUNCE_WINDOW = 1.2 -- seconds after a pickup in which a new slot still bounces in
local BACKPACK_DISABLE_RETRIES = 20
local BACKPACK_DISABLE_INTERVAL = 0.25

local Hotbar = {}
Hotbar.Width = HOTBAR_WIDTH
local disablingDefaultBackpack = false

local function tryDisableDefaultBackpack(): boolean
	local setOk = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
	if not setOk then
		return false
	end
	local getOk, isEnabled = pcall(function()
		return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
	end)
	return getOk and isEnabled == false
end

-- Disables Roblox's built-in Backpack CoreGui so `~` (Backquote) and the custom inventory never collide with it.
function Hotbar.disableDefaultBackpack()
	if not RunService:IsClient() or disablingDefaultBackpack then
		return
	end
	disablingDefaultBackpack = true
	if tryDisableDefaultBackpack() then
		return
	end
	task.spawn(function()
		for _ = 1, BACKPACK_DISABLE_RETRIES do
			task.wait(BACKPACK_DISABLE_INTERVAL)
			if tryDisableDefaultBackpack() then
				return
			end
		end
	end)
end

export type DragHooks = {
	onBeginDrag: ((slotIndex: number, pet: any, input: InputObject) -> ())?,
	shouldIgnoreClick: (() -> boolean)?,
}

local DROP_HIGHLIGHT_COLOR = Color3.fromRGB(110, 225, 255)
local HELD_GOLD = Color3.fromRGB(255, 214, 56)

function Hotbar.new(parent: Instance, onActivated: (any) -> (), dragHooks: DragHooks?)
	Hotbar.disableDefaultBackpack()
	local container = Instance.new("Frame")
	container.Name = "Hotbar"
	container.AnchorPoint = A(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -10)
	container.Size = U(HOTBAR_WIDTH, 74)
	container.BackgroundTransparency = 1
	container.ZIndex = 14
	container.Parent = parent
	local groupScale = Instance.new("UIScale", container)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, SLOT_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	local wasInPen: { [string]: boolean } = {}
	local pickedUpAt: { [string]: number } = {}
	local slotMap: { [number]: any } = {}
	local slotFrames: { [number]: GuiObject } = {}
	local slotStrokes: { [number]: UIStroke } = {}
	local slotHeld: { [number]: boolean } = {}
	local highlightedSlot: number? = nil
	local lastKey = ""

	local function applySlotStroke(index: number)
		local stroke = slotStrokes[index]
		if not stroke then
			return
		end
		if highlightedSlot == index then
			stroke.Color = DROP_HIGHLIGHT_COLOR
			stroke.Thickness = 2.8
			stroke.Transparency = 0
		elseif slotHeld[index] then
			stroke.Color = HELD_GOLD
			stroke.Thickness = 2.5
			stroke.Transparency = 0
		else
			stroke.Color = Color3.new(1, 1, 1)
			stroke.Thickness = 2.5
			stroke.Transparency = 1
		end
	end

	local function buildEmptySlot(index: number)
		local slot = Instance.new("Frame")
		slot.Name = "Slot_" .. index
		slot.Size = U(SLOT_SIZE, SLOT_SIZE)
		slot.BackgroundColor3 = Color3.fromRGB(24, 26, 30)
		slot.BackgroundTransparency = 0.42
		slot.BorderSizePixel = 0
		slot.LayoutOrder = index
		slot.ZIndex = 15
		slot.Parent = container
		Instance.new("UICorner", slot).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke", slot)
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 2.5
		stroke.Transparency = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		local number = Instance.new("TextLabel")
		number.Name = "Num"
		number.Position = U(6, 4)
		number.Size = U(18, 18)
		number.BackgroundTransparency = 1
		number.Font = Enum.Font.GothamBold
		number.Text = tostring(index)
		number.TextColor3 = Color3.new(1, 1, 1)
		number.TextXAlignment = Enum.TextXAlignment.Left
		number.TextScaled = true
		number.ZIndex = 17
		number.Parent = slot

		slotFrames[index] = slot
		slotStrokes[index] = stroke
		slotHeld[index] = false
		applySlotStroke(index)
	end

	local function buildSlot(index: number, pet: any, isHeld: boolean, bounce: boolean)
		local slot = Instance.new("TextButton")
		slot.Name = "Slot_" .. index
		slot.Size = U(SLOT_SIZE, SLOT_SIZE)
		slot.BackgroundColor3 = Color3.fromRGB(24, 26, 30)
		slot.BackgroundTransparency = 0.42
		slot.AutoButtonColor = false
		slot.Text = ""
		slot.LayoutOrder = index
		slot.ZIndex = 15
		slot.Parent = container
		Instance.new("UICorner", slot).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", slot)
		stroke.Color = isHeld and HELD_GOLD or Color3.new(1, 1, 1)
		stroke.Thickness = 2.5
		stroke.Transparency = isHeld and 0 or 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		D.icon(slot, "Pet:" .. pet.Species, 5, 8, 60, false, pet.Mutation)

		-- Top-left slot number, matching the Roblox hotbar
		local number = Instance.new("TextLabel")
		number.Name = "Num"
		number.Position = U(6, 4)
		number.Size = U(18, 18)
		number.BackgroundTransparency = 1
		number.Font = Enum.Font.GothamBold
		number.Text = tostring(index)
		number.TextColor3 = Color3.new(1, 1, 1)
		number.TextXAlignment = Enum.TextXAlignment.Left
		number.TextScaled = true
		number.ZIndex = 17
		number.Parent = slot

		-- Top-right income
		local income = D.text(slot, "Inc", "$" .. pet.IncomePerSecond .. "/s", 20, 2, 46, 18, "62FF62")
		income.TextXAlignment = Enum.TextXAlignment.Right
		income.ZIndex = 17

		local slotScale = Instance.new("UIScale", slot)
		slot.InputBegan:Connect(function(input)
			if dragHooks and dragHooks.onBeginDrag then
				dragHooks.onBeginDrag(index, pet, input)
			end
		end)
		slot.Activated:Connect(function()
			if dragHooks and dragHooks.shouldIgnoreClick and dragHooks.shouldIgnoreClick() then
				return
			end
			onActivated(pet)
		end)
		if bounce then
			slotScale.Scale = 0.12
			TweenService:Create(slotScale, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end

		slotFrames[index] = slot
		slotStrokes[index] = stroke
		slotHeld[index] = isHeld
		applySlotStroke(index)
	end

	local api = {
		group = container,
		scale = groupScale,
	}

	-- Call with every new pet list. Returns the id of a pet that just left the pen, if any.
	function api.trackPickups(pets: { any }): string?
		local picked: string? = nil
		for _, pet in pets do
			if wasInPen[pet.Id] and not pet.InPen then
				picked = pet.Id
				pickedUpAt[pet.Id] = os.clock()
			end
			wasInPen[pet.Id] = pet.InPen
		end
		return picked
	end

	-- Slots are rebuilt only when their content changes. bounceId forces a rebuild and bounces that pet's slot.
	-- When showEmptySlots is true (e.g. Custom Backpack is open), renders all numbered slots, also the empty ones.
	function api.render(player: any, selectedId: string?, allowed: boolean, bounceId: string?, showEmptySlots: boolean?)
		slotMap = InventoryState.hotbarSlotMap(player)
		local expand = showEmptySlots == true
		local hasAny = false

		local keys = {
			tostring(InventoryState.version()),
			player.MountedPetId or "",
			player.HeldPetId or "",
			selectedId or "",
			bounceId or "",
			expand and "E" or "C",
		}
		for index = 1, MAX_SLOTS do
			local pet = slotMap[index]
			if pet then
				hasAny = true
				table.insert(keys, index .. "=" .. pet.Id .. ":" .. pet.IncomePerSecond .. ":" .. (pet.Mutation or ""))
			else
				table.insert(keys, index .. "=")
			end
		end
		local key = table.concat(keys, "|")
		container.Visible = allowed and (expand or hasAny)
		if key == lastKey and not bounceId then
			return
		end
		lastKey = key

		table.clear(slotFrames)
		table.clear(slotStrokes)
		table.clear(slotHeld)
		for _, child in container:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index = 1, MAX_SLOTS do
			local pet = slotMap[index]
			if pet then
				local pickedAt = pickedUpAt[pet.Id]
				local bounce = pet.Id == bounceId or (pickedAt ~= nil and os.clock() - pickedAt < BOUNCE_WINDOW)
				if bounce then
					pickedUpAt[pet.Id] = nil
				end
				buildSlot(index, pet, player.HeldPetId == pet.Id, bounce)
			elseif expand then
				buildEmptySlot(index)
			end
		end
	end

	function api.petAt(index: number): any?
		if index < 1 or index > MAX_SLOTS then
			return nil
		end
		return slotMap[index]
	end

	function api.slotIndexAtPoint(x: number, y: number): number?
		if not container.Visible then
			return nil
		end
		local margin = 4
		for index = 1, MAX_SLOTS do
			local frame = slotFrames[index]
			if frame and frame.Parent then
				local pos = frame.AbsolutePosition
				local size = frame.AbsoluteSize
				if x >= pos.X - margin and x <= pos.X + size.X + margin
					and y >= pos.Y - margin and y <= pos.Y + size.Y + margin then
					return index
				end
			end
		end
		return nil
	end

	function api.setDropHighlight(slotIndex: number?)
		if highlightedSlot == slotIndex then
			return
		end
		local prev = highlightedSlot
		highlightedSlot = slotIndex
		if prev then
			applySlotStroke(prev)
		end
		if slotIndex then
			applySlotStroke(slotIndex)
		end
	end

	return api
end

return Hotbar
