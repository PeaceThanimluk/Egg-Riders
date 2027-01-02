-- Bottom-center carry hotbar: one slot per bag pet (not in the pen, not mounted), picked with a click or keys 1-9.
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local U, A = UDim2.fromOffset, Vector2.new

local MAX_SLOTS = 9
local BOUNCE_WINDOW = 1.2 -- seconds after a pickup in which a new slot still bounces in
local BACKPACK_DISABLE_RETRIES = 20
local BACKPACK_DISABLE_INTERVAL = 0.25

local Hotbar = {}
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

function Hotbar.new(parent: Instance, onActivated: (any) -> ())
	Hotbar.disableDefaultBackpack()
	local container = Instance.new("Frame")
	container.Name = "Hotbar"
	container.AnchorPoint = A(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -10)
	container.Size = U(420, 74)
	container.BackgroundTransparency = 1
	container.ZIndex = 14
	container.Parent = parent
	local groupScale = Instance.new("UIScale", container)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	local wasInPen: { [string]: boolean } = {}
	local pickedUpAt: { [string]: number } = {}
	local carried = {}
	local lastKey = ""

	local function buildSlot(index: number, pet: any, isHeld: boolean, bounce: boolean)
		local slot = Instance.new("TextButton")
		slot.Name = "Slot_" .. index
		slot.Size = U(70, 70)
		slot.BackgroundColor3 = Color3.fromRGB(24, 26, 30)
		slot.BackgroundTransparency = 0.42
		slot.AutoButtonColor = false
		slot.Text = ""
		slot.LayoutOrder = index
		slot.ZIndex = 15
		slot.Parent = container
		Instance.new("UICorner", slot).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", slot)
		stroke.Color = isHeld and Color3.fromRGB(255, 214, 56) or Color3.new(1, 1, 1)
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
		slot.Activated:Connect(function()
			onActivated(pet)
		end)
		if bounce then
			slotScale.Scale = 0.12
			TweenService:Create(slotScale, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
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
	function api.render(player: any, selectedId: string?, allowed: boolean, bounceId: string?)
		carried = {}
		for _, pet in player.Pets do
			if not pet.InPen and pet.Id ~= player.MountedPetId then
				table.insert(carried, pet)
			end
		end

		local keys = { player.MountedPetId or "", player.HeldPetId or "", selectedId or "", bounceId or "" }
		for _, pet in carried do
			table.insert(keys, pet.Id .. ":" .. pet.IncomePerSecond .. ":" .. (pet.Mutation or ""))
		end
		local key = table.concat(keys, "|")
		container.Visible = allowed and #carried > 0
		if key == lastKey and not bounceId then
			return
		end
		lastKey = key

		for _, child in container:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index = 1, math.min(#carried, MAX_SLOTS) do
			local pet = carried[index]
			local pickedAt = pickedUpAt[pet.Id]
			local bounce = pet.Id == bounceId or (pickedAt ~= nil and os.clock() - pickedAt < BOUNCE_WINDOW)
			if bounce then
				pickedUpAt[pet.Id] = nil
			end
			buildSlot(index, pet, player.HeldPetId == pet.Id, bounce)
		end
	end

	function api.petAt(index: number): any?
		return carried[index]
	end

	return api
end

return Hotbar
