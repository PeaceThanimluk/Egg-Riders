--!strict
-- Global ProximityPrompt Presentation & Animation Controller (Egg Riders)
-- Automatically upgrades all existing and dynamically created ProximityPrompts in Workspace
-- to Custom style and renders a unified Egg Riders prompt card with smooth Pop-up and Fade-out
-- TweenService animations, hold progress bar, and full Keyboard / Gamepad / Touch support.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local PromptAnimator = {}

-- Animation timings & easing styles
local SHOW_FADE_INFO = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SHOW_SCALE_INFO = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HIDE_FADE_INFO = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local HIDE_SCALE_INFO = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local HOLD_RESET_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local SHOW_START_SCALE = 0.85
local HIDE_END_SCALE = 0.90

local CARD_HEIGHT = 56
local CARD_MIN_WIDTH = 152
local CARD_MAX_WIDTH = 280
local BILLBOARD_PAD_X = 24
local BILLBOARD_PAD_Y = 20

-- Clean labels for common Gamepad KeyCodes
local GAMEPAD_LABELS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.ButtonX] = "X",
	[Enum.KeyCode.ButtonY] = "Y",
	[Enum.KeyCode.ButtonA] = "A",
	[Enum.KeyCode.ButtonB] = "B",
	[Enum.KeyCode.ButtonL1] = "LB",
	[Enum.KeyCode.ButtonR1] = "RB",
	[Enum.KeyCode.ButtonL2] = "LT",
	[Enum.KeyCode.ButtonR2] = "RT",
	[Enum.KeyCode.ButtonL3] = "L3",
	[Enum.KeyCode.ButtonR3] = "R3",
	[Enum.KeyCode.DPadUp] = "UP",
	[Enum.KeyCode.DPadDown] = "DN",
	[Enum.KeyCode.DPadLeft] = "LT",
	[Enum.KeyCode.DPadRight] = "RT",
}

local KEYBOARD_SHORT_NAMES: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Space] = "SPC",
	[Enum.KeyCode.Return] = "ENT",
	[Enum.KeyCode.LeftShift] = "SHF",
	[Enum.KeyCode.RightShift] = "SHF",
	[Enum.KeyCode.LeftControl] = "CTL",
	[Enum.KeyCode.RightControl] = "CTL",
	[Enum.KeyCode.Tab] = "TAB",
	[Enum.KeyCode.Backspace] = "BS",
}

type PromptEntry = {
	prompt: ProximityPrompt,
	billboard: BillboardGui,
	canvas: CanvasGroup,
	scale: UIScale,
	keyBadge: Frame,
	keyLabel: TextLabel,
	touchIcon: Frame,
	objectLabel: TextLabel,
	actionLabel: TextLabel,
	holdTrack: Frame,
	holdFill: Frame,
	hitButton: TextButton,
	visible: boolean,
	token: number,
	holding: boolean,
	inputType: Enum.ProximityPromptInputType,
	activeTweens: { Tween },
	holdTween: Tween?,
	connections: { RBXScriptConnection },
}

local started = false
local rootGui: ScreenGui? = nil
local customParentOverride: Instance? = nil
local activeEntries: { [ProximityPrompt]: PromptEntry } = {}
local globalConnections: { RBXScriptConnection } = {}

local function cancelTweens(tweens: { Tween })
	for i = #tweens, 1, -1 do
		local tw = tweens[i]
		tw:Cancel()
		tweens[i] = nil
	end
end

local function cancelHoldTween(entry: PromptEntry)
	if entry.holdTween then
		entry.holdTween:Cancel()
		entry.holdTween = nil
	end
end

local function ensureRootGui(): ScreenGui?
	if rootGui and rootGui.Parent then
		return rootGui
	end
	local hostParent: Instance? = customParentOverride
	if not hostParent then
		local player = Players.LocalPlayer
		if not player then
			return nil
		end
		hostParent = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
	end
	if not hostParent then
		return nil
	end
	local existing = hostParent:FindFirstChild("EggRidersPrompts")
	if existing and existing:IsA("ScreenGui") then
		existing:Destroy()
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "EggRidersPrompts"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 45
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = hostParent
	rootGui = sg
	return sg
end

local function getKeyDisplay(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): (string, boolean)
	if inputType == Enum.ProximityPromptInputType.Touch then
		return "", true
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		local mapped = GAMEPAD_LABELS[prompt.GamepadKeyCode]
		if mapped then
			return mapped, false
		end
		local raw = prompt.GamepadKeyCode.Name:gsub("^Button", "")
		return raw, false
	else
		local short = KEYBOARD_SHORT_NAMES[prompt.KeyboardKeyCode]
		if short then
			return short, false
		end
		local localized = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
		if localized and localized ~= "" then
			return string.upper(localized), false
		end
		return string.upper(prompt.KeyboardKeyCode.Name), false
	end
end

local function buildTouchIcon(parent: Instance): Frame
	local holder = Instance.new("Frame")
	holder.Name = "TouchIcon"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(22, 22)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.ZIndex = 4
	holder.Parent = parent

	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(18, 18)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 4
	ring.Parent = holder
	Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
	local ringStroke = Instance.new("UIStroke", ring)
	ringStroke.Color = Color3.new(1, 1, 1)
	ringStroke.Thickness = 2

	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(8, 8)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.BorderSizePixel = 0
	dot.ZIndex = 5
	dot.Parent = holder
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

	return holder
end

local function updateEntryContent(entry: PromptEntry, inputType: Enum.ProximityPromptInputType)
	local prompt = entry.prompt
	local actionText = prompt.ActionText or ""
	local objectText = prompt.ObjectText or ""

	local hasObject = objectText ~= ""
	local hasAction = actionText ~= ""

	entry.objectLabel.Text = objectText
	entry.objectLabel.Visible = hasObject
	entry.actionLabel.Text = if hasAction then actionText else (if hasObject then objectText else "Interact")
	entry.actionLabel.Visible = true

	if hasObject then
		entry.objectLabel.Position = UDim2.fromOffset(54, 6)
		entry.objectLabel.Size = UDim2.new(1, -64, 0, 17)
		entry.actionLabel.Position = UDim2.fromOffset(54, 22)
		entry.actionLabel.Size = UDim2.new(1, -64, 0, 24)
	else
		entry.actionLabel.Position = UDim2.fromOffset(54, 0)
		entry.actionLabel.Size = UDim2.new(1, -64, 1, -4)
	end

	local longest = math.max(#entry.actionLabel.Text, if hasObject then math.floor(#objectText * 0.8) else 0)
	local cardWidth = math.clamp(68 + longest * 11, CARD_MIN_WIDTH, CARD_MAX_WIDTH)
	entry.canvas.Size = UDim2.fromOffset(cardWidth, CARD_HEIGHT)
	entry.billboard.Size = UDim2.fromOffset(cardWidth + BILLBOARD_PAD_X, CARD_HEIGHT + BILLBOARD_PAD_Y)

	local offset = prompt.UIOffset
	entry.canvas.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)

	local keyText, isTouch = getKeyDisplay(prompt, inputType)
	entry.keyLabel.Text = keyText
	entry.keyLabel.Visible = not isTouch
	entry.touchIcon.Visible = isTouch

	entry.holdTrack.Visible = prompt.HoldDuration > 0
	entry.hitButton.Active = prompt.ClickablePrompt or isTouch
	entry.hitButton.Visible = prompt.ClickablePrompt or isTouch
end

local function destroyEntry(prompt: ProximityPrompt)
	local entry = activeEntries[prompt]
	if not entry then
		return
	end
	activeEntries[prompt] = nil
	entry.token += 1
	entry.visible = false
	cancelTweens(entry.activeTweens)
	cancelHoldTween(entry)
	for _, conn in ipairs(entry.connections) do
		conn:Disconnect()
	end
	table.clear(entry.connections)
	if entry.billboard and entry.billboard.Parent then
		entry.billboard:Destroy()
	end
end

local function createEntry(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): PromptEntry?
	local gui = ensureRootGui()
	if not gui then
		return nil
	end
	local adornee = prompt.Parent
	if not adornee then
		return nil
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "Prompt_" .. prompt.Name
	bb.Adornee = adornee
	bb.AlwaysOnTop = true
	bb.Active = true
	bb.ResetOnSpawn = false
	bb.LightInfluence = 0
	bb.MaxDistance = math.max(prompt.MaxActivationDistance + 8, 24)
	bb.Size = UDim2.fromOffset(CARD_MIN_WIDTH + BILLBOARD_PAD_X, CARD_HEIGHT + BILLBOARD_PAD_Y)
	bb.Parent = gui

	-- CanvasGroup lets one tween fade background, borders, icon, and text uniformly
	local canvas = Instance.new("CanvasGroup")
	canvas.Name = "Card"
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromOffset(CARD_MIN_WIDTH, CARD_HEIGHT)
	canvas.BackgroundColor3 = Color3.fromRGB(24, 31, 46)
	canvas.BackgroundTransparency = 0.08
	canvas.GroupTransparency = 1
	canvas.BorderSizePixel = 0
	canvas.Parent = bb
	Instance.new("UICorner", canvas).CornerRadius = UDim.new(0, 12)

	local cardGrad = Instance.new("UIGradient", canvas)
	cardGrad.Rotation = 90
	cardGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 52, 76)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 26, 40)),
	})

	local cardStroke = Instance.new("UIStroke", canvas)
	cardStroke.Color = Color3.fromRGB(10, 12, 18)
	cardStroke.Thickness = 3
	cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local uiScale = Instance.new("UIScale", canvas)
	uiScale.Scale = SHOW_START_SCALE

	-- Keycap / Touch indicator badge on the left
	local keyBadge = Instance.new("Frame")
	keyBadge.Name = "KeyBadge"
	keyBadge.AnchorPoint = Vector2.new(0, 0.5)
	keyBadge.Position = UDim2.new(0, 9, 0.5, -1)
	keyBadge.Size = UDim2.fromOffset(36, 36)
	keyBadge.BackgroundColor3 = Color3.fromRGB(36, 48, 72)
	keyBadge.BorderSizePixel = 0
	keyBadge.ZIndex = 3
	keyBadge.Parent = canvas
	Instance.new("UICorner", keyBadge).CornerRadius = UDim.new(0, 9)

	local badgeStroke = Instance.new("UIStroke", keyBadge)
	badgeStroke.Color = Color3.fromRGB(235, 244, 255)
	badgeStroke.Thickness = 2.4
	badgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local keyLabel = Instance.new("TextLabel")
	keyLabel.Name = "KeyText"
	keyLabel.Size = UDim2.fromScale(1, 1)
	keyLabel.BackgroundTransparency = 1
	keyLabel.Font = Enum.Font.FredokaOne
	keyLabel.Text = "E"
	keyLabel.TextColor3 = Color3.new(1, 1, 1)
	keyLabel.TextScaled = true
	keyLabel.ZIndex = 4
	keyLabel.Parent = keyBadge
	local keyPad = Instance.new("UIPadding", keyLabel)
	keyPad.PaddingTop = UDim.new(0, 4)
	keyPad.PaddingBottom = UDim.new(0, 4)
	keyPad.PaddingLeft = UDim.new(0, 3)
	keyPad.PaddingRight = UDim.new(0, 3)
	local keyStroke = Instance.new("UIStroke", keyLabel)
	keyStroke.Color = Color3.fromRGB(12, 16, 26)
	keyStroke.Thickness = 2

	local touchIcon = buildTouchIcon(keyBadge)

	-- Object name (smaller top line)
	local objectLabel = Instance.new("TextLabel")
	objectLabel.Name = "ObjectText"
	objectLabel.Position = UDim2.fromOffset(54, 6)
	objectLabel.Size = UDim2.new(1, -64, 0, 17)
	objectLabel.BackgroundTransparency = 1
	objectLabel.Font = Enum.Font.FredokaOne
	objectLabel.Text = ""
	objectLabel.TextColor3 = Color3.fromRGB(186, 212, 240)
	objectLabel.TextXAlignment = Enum.TextXAlignment.Left
	objectLabel.TextScaled = true
	objectLabel.ZIndex = 4
	objectLabel.Parent = canvas
	local objStroke = Instance.new("UIStroke", objectLabel)
	objStroke.Color = Color3.fromRGB(10, 14, 22)
	objStroke.Thickness = 1.8

	-- Action text (bold main line)
	local actionLabel = Instance.new("TextLabel")
	actionLabel.Name = "ActionText"
	actionLabel.Position = UDim2.fromOffset(54, 22)
	actionLabel.Size = UDim2.new(1, -64, 0, 24)
	actionLabel.BackgroundTransparency = 1
	actionLabel.Font = Enum.Font.FredokaOne
	actionLabel.Text = ""
	actionLabel.TextColor3 = Color3.new(1, 1, 1)
	actionLabel.TextXAlignment = Enum.TextXAlignment.Left
	actionLabel.TextScaled = true
	actionLabel.ZIndex = 4
	actionLabel.Parent = canvas
	local actStroke = Instance.new("UIStroke", actionLabel)
	actStroke.Color = Color3.fromRGB(10, 14, 22)
	actStroke.Thickness = 2.4

	-- Hold progress bar along bottom of card (shown when HoldDuration > 0)
	local holdTrack = Instance.new("Frame")
	holdTrack.Name = "HoldTrack"
	holdTrack.AnchorPoint = Vector2.new(0.5, 1)
	holdTrack.Position = UDim2.new(0.5, 0, 1, -4)
	holdTrack.Size = UDim2.new(1, -16, 0, 5)
	holdTrack.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	holdTrack.BorderSizePixel = 0
	holdTrack.ClipsDescendants = true
	holdTrack.Visible = false
	holdTrack.ZIndex = 5
	holdTrack.Parent = canvas
	Instance.new("UICorner", holdTrack).CornerRadius = UDim.new(1, 0)

	local holdFill = Instance.new("Frame")
	holdFill.Name = "HoldFill"
	holdFill.Size = UDim2.fromScale(0, 1)
	holdFill.BackgroundColor3 = Color3.fromRGB(92, 245, 128)
	holdFill.BorderSizePixel = 0
	holdFill.ZIndex = 6
	holdFill.Parent = holdTrack
	Instance.new("UICorner", holdFill).CornerRadius = UDim.new(1, 0)
	local holdGrad = Instance.new("UIGradient", holdFill)
	holdGrad.Color = ColorSequence.new(Color3.fromRGB(78, 235, 255), Color3.fromRGB(92, 245, 128))

	-- Full-card touch / mouse click hit area for Mobile & ClickablePrompt
	local hitButton = Instance.new("TextButton")
	hitButton.Name = "HitArea"
	hitButton.Size = UDim2.fromScale(1, 1)
	hitButton.BackgroundTransparency = 1
	hitButton.Text = ""
	hitButton.AutoButtonColor = false
	hitButton.ZIndex = 10
	hitButton.Parent = canvas

	local entry: PromptEntry = {
		prompt = prompt,
		billboard = bb,
		canvas = canvas,
		scale = uiScale,
		keyBadge = keyBadge,
		keyLabel = keyLabel,
		touchIcon = touchIcon,
		objectLabel = objectLabel,
		actionLabel = actionLabel,
		holdTrack = holdTrack,
		holdFill = holdFill,
		hitButton = hitButton,
		visible = false,
		token = 0,
		holding = false,
		inputType = inputType,
		activeTweens = {},
		holdTween = nil,
		connections = {},
	}

	-- Touch / click hold bridge into native Roblox ProximityPrompt lifecycle
	table.insert(entry.connections, hitButton.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			if not entry.holding then
				entry.holding = true
				prompt:InputHoldBegin()
			end
		end
	end))

	table.insert(entry.connections, hitButton.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			if entry.holding then
				entry.holding = false
				prompt:InputHoldEnd()
			end
		end
	end))

	-- Hold progress bar animation driven cleanly by TweenService (zero Heartbeat/RenderStepped loops)
	table.insert(entry.connections, prompt.PromptButtonHoldBegan:Connect(function()
		if prompt.HoldDuration <= 0 then
			return
		end
		cancelHoldTween(entry)
		entry.holdTrack.Visible = true
		entry.holdFill.Size = UDim2.fromScale(0, 1)
		local tw = TweenService:Create(
			entry.holdFill,
			TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear),
			{ Size = UDim2.fromScale(1, 1) }
		)
		entry.holdTween = tw
		tw:Play()
	end))

	table.insert(entry.connections, prompt.PromptButtonHoldEnded:Connect(function()
		entry.holding = false
		cancelHoldTween(entry)
		local tw = TweenService:Create(entry.holdFill, HOLD_RESET_INFO, { Size = UDim2.fromScale(0, 1) })
		entry.holdTween = tw
		tw:Play()
	end))

	table.insert(entry.connections, prompt.Triggered:Connect(function()
		entry.holding = false
		cancelHoldTween(entry)
		entry.holdFill.Size = UDim2.fromScale(0, 1)
	end))

	-- Keep UI synced if prompt properties change while visible
	table.insert(entry.connections, prompt.Changed:Connect(function(prop: string)
		if prop == "ActionText" or prop == "ObjectText" or prop == "KeyboardKeyCode"
			or prop == "GamepadKeyCode" or prop == "HoldDuration"
			or prop == "UIOffset" or prop == "ClickablePrompt" then
			updateEntryContent(entry, entry.inputType)
		elseif prop == "MaxActivationDistance" then
			entry.billboard.MaxDistance = math.max(prompt.MaxActivationDistance + 8, 24)
		elseif prop == "Parent" then
			if prompt.Parent then
				entry.billboard.Adornee = prompt.Parent
			else
				destroyEntry(prompt)
			end
		end
	end))

	-- Clean up immediately if the prompt is removed or destroyed
	table.insert(entry.connections, prompt.AncestryChanged:Connect(function(_, parent)
		if not parent or not prompt:IsDescendantOf(game) then
			destroyEntry(prompt)
		end
	end))

	table.insert(entry.connections, prompt.Destroying:Connect(function()
		destroyEntry(prompt)
	end))

	updateEntryContent(entry, inputType)
	activeEntries[prompt] = entry
	return entry
end

local function onPromptShown(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	if not prompt:IsDescendantOf(game) then
		return
	end

	local entry = activeEntries[prompt]
	local isFresh = false
	if not entry then
		entry = createEntry(prompt, inputType)
		isFresh = true
	end
	if not entry then
		return
	end

	-- Cancel any in-progress fade-out or previous show tween and bump token
	entry.token += 1
	entry.visible = true
	entry.inputType = inputType
	cancelTweens(entry.activeTweens)
	updateEntryContent(entry, inputType)

	if isFresh then
		entry.canvas.GroupTransparency = 1
		entry.scale.Scale = SHOW_START_SCALE
	end
	entry.billboard.Enabled = true

	local fadeIn = TweenService:Create(entry.canvas, SHOW_FADE_INFO, { GroupTransparency = 0 })
	local popIn = TweenService:Create(entry.scale, SHOW_SCALE_INFO, { Scale = 1 })
	table.insert(entry.activeTweens, fadeIn)
	table.insert(entry.activeTweens, popIn)
	fadeIn:Play()
	popIn:Play()
end

local function onPromptHidden(prompt: ProximityPrompt)
	local entry = activeEntries[prompt]
	if not entry then
		return
	end

	if entry.holding then
		entry.holding = false
		pcall(function()
			prompt:InputHoldEnd()
		end)
	end

	entry.token += 1
	local hideToken = entry.token
	entry.visible = false
	cancelTweens(entry.activeTweens)
	cancelHoldTween(entry)

	local fadeOut = TweenService:Create(entry.canvas, HIDE_FADE_INFO, { GroupTransparency = 1 })
	local scaleDown = TweenService:Create(entry.scale, HIDE_SCALE_INFO, { Scale = HIDE_END_SCALE })
	table.insert(entry.activeTweens, fadeOut)
	table.insert(entry.activeTweens, scaleDown)

	fadeOut.Completed:Connect(function()
		-- Guard against rapid re-entry: only destroy if this hide is still the latest state
		if entry.token == hideToken and not entry.visible then
			destroyEntry(prompt)
		end
	end)

	fadeOut:Play()
	scaleDown:Play()
end

local function registerPrompt(inst: Instance)
	if inst:IsA("ProximityPrompt") and not inst:GetAttribute("SkipCustomPrompt") then
		if inst.Style ~= Enum.ProximityPromptStyle.Custom then
			inst.Style = Enum.ProximityPromptStyle.Custom
		end
	end
end

function PromptAnimator.Start(parentOverride: Instance?)
	if started then
		return
	end
	started = true
	customParentOverride = parentOverride

	ensureRootGui()

	-- Upgrade all existing ProximityPrompts in Workspace
	for _, desc in ipairs(Workspace:GetDescendants()) do
		registerPrompt(desc)
	end

	-- Automatically upgrade every newly created ProximityPrompt anywhere in Workspace
	table.insert(globalConnections, Workspace.DescendantAdded:Connect(registerPrompt))

	-- Drive global Pop-up & Fade-out animations via Roblox's native ProximityPromptService
	table.insert(globalConnections, ProximityPromptService.PromptShown:Connect(onPromptShown))
	table.insert(globalConnections, ProximityPromptService.PromptHidden:Connect(onPromptHidden))
end

function PromptAnimator.Stop()
	if not started then
		return
	end
	started = false

	for _, conn in ipairs(globalConnections) do
		conn:Disconnect()
	end
	table.clear(globalConnections)

	local pending: { ProximityPrompt } = {}
	for prompt in pairs(activeEntries) do
		table.insert(pending, prompt)
	end
	for _, prompt in ipairs(pending) do
		destroyEntry(prompt)
	end

	if rootGui then
		rootGui:Destroy()
		rootGui = nil
	end
	customParentOverride = nil
end

-- Exposed read-only config & test helpers for automated verification
PromptAnimator.Config = table.freeze({
	ShowFadeSeconds = SHOW_FADE_INFO.Time,
	ShowScaleSeconds = SHOW_SCALE_INFO.Time,
	HideFadeSeconds = HIDE_FADE_INFO.Time,
	HideScaleSeconds = HIDE_SCALE_INFO.Time,
	ShowStartScale = SHOW_START_SCALE,
	HideEndScale = HIDE_END_SCALE,
})

function PromptAnimator._activeCount(): number
	local n = 0
	for _ in pairs(activeEntries) do
		n += 1
	end
	return n
end

function PromptAnimator._getEntry(prompt: ProximityPrompt): any
	return activeEntries[prompt]
end

function PromptAnimator._simulateShow(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType?)
	onPromptShown(prompt, inputType or Enum.ProximityPromptInputType.Keyboard)
end

function PromptAnimator._simulateHide(prompt: ProximityPrompt)
	onPromptHidden(prompt)
end

return PromptAnimator
