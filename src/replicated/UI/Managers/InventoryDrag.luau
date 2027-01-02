--!strict
-- Drag-and-drop coordinator between BackpackPanel and the 9-slot Hotbar (active only while Backpack is open).
-- Supports:
--   * Backpack -> Hotbar slot (assigns into empty slot or swaps displaced pet back to Backpack)
--   * Hotbar slot -> Hotbar slot (moves into empty slot or swaps two slots)
--   * Hotbar slot -> Backpack panel (moves pet out of Hotbar into Backpack)
-- Preserves short clicks (< DRAG_THRESHOLD px movement) so normal click-to-hold stays responsive.
-- On touch, a Backpack pet must be held for HOLD_TO_DRAG seconds first; a finger that moves sooner scrolls the grid.
-- (Dragging down to the Hotbar and scrolling look the same, so the direction can't tell them apart.)

local UserInputService = game:GetService("UserInputService")
local ui = script.Parent.Parent
local D = require(ui:WaitForChild("Kit"):WaitForChild("Draw"))
local InventoryState = require(ui:WaitForChild("State"):WaitForChild("InventoryState"))

local U, A = UDim2.fromOffset, Vector2.new
local DRAG_THRESHOLD = 8
local HOLD_TO_DRAG = 0.25
local GHOST_SIZE = 78

export type Options = {
	overlay: GuiObject,
	isBackpackOpen: () -> boolean,
	getPlayer: () -> any,
	hotbarSlotAt: (x: number, y: number) -> number?,
	isOverBackpack: (x: number, y: number) -> boolean,
	setHotbarDropHighlight: (slotIndex: number?) -> (),
	setBackpackDropHighlight: (active: boolean) -> (),
	setBackpackScrolling: (enabled: boolean) -> (),
	onChanged: () -> (),
}

type PendingDrag = {
	source: "backpack" | "hotbar",
	pet: any,
	fromSlot: number?,
	inputType: Enum.UserInputType,
	inputObject: InputObject,
	startPos: Vector2,
	needsHold: boolean,
	-- pressed: may still become a click. scrolling: the finger moves the grid, so nothing else may happen.
	state: "pressed" | "dragging" | "scrolling",
	moved: boolean,
}

local InventoryDrag = {}

-- True when a mouse button or finger goes down on a pet. A finger that slides onto another pet also fires
-- InputBegan there, but with the state Change; starting a drag from that would replace the one in progress.
local function isNewPress(input: InputObject): boolean
	return input.UserInputState == Enum.UserInputState.Begin
		and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch)
end

function InventoryDrag.new(options: Options)
	local current: PendingDrag? = nil
	local ghost: Frame? = nil
	local suppressClickUntil = 0

	local function clearHighlights()
		options.setHotbarDropHighlight(nil)
		options.setBackpackDropHighlight(false)
	end

	local function destroyGhost()
		if ghost then
			ghost:Destroy()
			ghost = nil
		end
	end

	local function positionGhost(screenX: number, screenY: number)
		if not ghost then
			return
		end
		local origin = options.overlay.AbsolutePosition
		ghost.Position = U(screenX - origin.X, screenY - origin.Y)
	end

	local function createGhost(pet: any, screenX: number, screenY: number)
		destroyGhost()
		local f = Instance.new("Frame")
		f.Name = "InventoryDragGhost"
		f.AnchorPoint = A(0.5, 0.5)
		f.Size = U(GHOST_SIZE, GHOST_SIZE)
		f.BackgroundColor3 = Color3.fromRGB(22, 26, 34)
		f.BackgroundTransparency = 0.22
		f.BorderSizePixel = 0
		f.Active = false
		f.ZIndex = 45
		f.Parent = options.overlay
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(110, 225, 255)
		stroke.Thickness = 2.4
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = f

		local portrait = D.icon(f, "Pet:" .. tostring(pet.Species), 7, 2, GHOST_SIZE - 14, false, pet.Mutation)
		if portrait then
			portrait.ZIndex = 46
		end

		local lbl = Instance.new("TextLabel")
		lbl.Name = "Label"
		lbl.Position = U(3, GHOST_SIZE - 22)
		lbl.Size = U(GHOST_SIZE - 6, 19)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.Text = InventoryState.petDisplayName(pet)
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.TextScaled = true
		lbl.ZIndex = 47
		lbl.Parent = f
		local c = Instance.new("UITextSizeConstraint")
		c.MinTextSize = 8
		c.MaxTextSize = 11
		c.Parent = lbl
		local s = Instance.new("UIStroke")
		s.Color = Color3.new(0, 0, 0)
		s.Thickness = 1.6
		s.Parent = lbl

		ghost = f
		positionGhost(screenX, screenY)
	end

	local function updateHoverTargets(screenX: number, screenY: number)
		local drag = current
		if not drag or drag.state ~= "dragging" then
			return
		end
		local slot = options.hotbarSlotAt(screenX, screenY)
		if slot then
			options.setHotbarDropHighlight(slot)
			options.setBackpackDropHighlight(false)
			return
		end
		options.setHotbarDropHighlight(nil)
		if drag.source == "hotbar" and options.isOverBackpack(screenX, screenY) then
			options.setBackpackDropHighlight(true)
		else
			options.setBackpackDropHighlight(false)
		end
	end

	local function cancel()
		if current and current.state == "dragging" then
			options.setBackpackScrolling(true)
		end
		current = nil
		destroyGhost()
		clearHighlights()
	end

	local function startDragging(drag: PendingDrag, pos: Vector2)
		drag.state = "dragging"
		options.setBackpackScrolling(false)
		createGhost(drag.pet, pos.X, pos.Y)
	end

	local function begin(drag: PendingDrag)
		cancel()
		current = drag
		if drag.needsHold then
			task.delay(HOLD_TO_DRAG, function()
				if current == drag and drag.state == "pressed" and options.isBackpackOpen() then
					startDragging(drag, drag.startPos)
				end
			end)
		end
	end

	local function finish(screenX: number, screenY: number)
		local drag = current
		if not drag then
			return
		end
		cancel()
		-- Without movement it is a click, even after a long press.
		if drag.moved then
			suppressClickUntil = os.clock() + 0.18
		end
		if drag.moved and drag.state == "dragging" then
			if not options.isBackpackOpen() then
				return
			end
			local player = options.getPlayer()
			if not player then
				return
			end
			local changed = false
			local targetSlot = options.hotbarSlotAt(screenX, screenY)
			if targetSlot then
				if drag.source == "backpack" then
					changed = InventoryState.assignToHotbar(player, tostring(drag.pet.Id), targetSlot)
				elseif drag.source == "hotbar" and drag.fromSlot then
					changed = InventoryState.swapHotbarSlots(player, drag.fromSlot, targetSlot)
				end
			elseif drag.source == "hotbar" and drag.fromSlot and options.isOverBackpack(screenX, screenY) then
				changed = InventoryState.moveHotbarSlotToBackpack(player, drag.fromSlot)
			end
			if changed then
				options.onChanged()
			end
		end
	end

	UserInputService.InputChanged:Connect(function(input)
		local drag = current
		if not drag then
			return
		end
		if drag.inputType == Enum.UserInputType.MouseButton1 then
			if input.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
		elseif drag.inputType == Enum.UserInputType.Touch then
			if input ~= drag.inputObject then
				return
			end
		else
			return
		end

		if not options.isBackpackOpen() then
			cancel()
			return
		end

		local pos = Vector2.new(input.Position.X, input.Position.Y)
		if (pos - drag.startPos).Magnitude >= DRAG_THRESHOLD then
			drag.moved = true
		end
		if drag.state == "pressed" and drag.moved then
			if drag.needsHold then
				drag.state = "scrolling"
			else
				startDragging(drag, pos)
			end
		end
		if drag.state ~= "dragging" then
			return
		end
		positionGhost(pos.X, pos.Y)
		updateHoverTargets(pos.X, pos.Y)
	end)

	UserInputService.InputEnded:Connect(function(input)
		local drag = current
		if not drag then
			return
		end
		if drag.inputType == Enum.UserInputType.MouseButton1 then
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
		elseif drag.inputType == Enum.UserInputType.Touch then
			if input ~= drag.inputObject then
				return
			end
		else
			return
		end
		finish(input.Position.X, input.Position.Y)
	end)

	local api = {}

	function api.beginFromBackpack(pet: any, input: InputObject)
		if not options.isBackpackOpen() or not isNewPress(input) or not pet then
			return
		end
		begin({
			source = "backpack",
			pet = pet,
			fromSlot = nil,
			inputType = input.UserInputType,
			inputObject = input,
			startPos = Vector2.new(input.Position.X, input.Position.Y),
			needsHold = input.UserInputType == Enum.UserInputType.Touch,
			state = "pressed",
			moved = false,
		})
	end

	function api.beginFromHotbar(slotIndex: number, pet: any, input: InputObject)
		if not options.isBackpackOpen() or not isNewPress(input) or not pet then
			return
		end
		begin({
			source = "hotbar",
			pet = pet,
			fromSlot = slotIndex,
			inputType = input.UserInputType,
			inputObject = input,
			startPos = Vector2.new(input.Position.X, input.Position.Y),
			needsHold = false, -- the Hotbar does not scroll
			state = "pressed",
			moved = false,
		})
	end

	function api.shouldIgnoreClick(): boolean
		return (current ~= nil and current.moved) or os.clock() < suppressClickUntil
	end

	function api.isDragging(): boolean
		return current ~= nil and current.state == "dragging"
	end

	api.cancel = cancel

	return api
end

return InventoryDrag
