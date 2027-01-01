-- Growing Eggs slide-out right drawer.
-- Displays incubating/ready nest eggs with egg-colored studded cards, egg-colored names,
-- mutation / lime-green "(Ready)" status, green studded "Open" button (or live progress bar),
-- and a header "Grow All" button (currently free; structured for future Robux monetization).
local TweenService = game:GetService("TweenService")
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local Models = require(script.Parent.Parent.Parent:WaitForChild("Models"):WaitForChild("ModelFactory"))

local U, A = UDim2.fromOffset, Vector2.new
local DEFAULT_HATCH_SECONDS = 15
local STAGE_NAMES = { [0] = "Starter Egg", [1] = "Forest Egg", [2] = "Desert Egg" }
local STAGE_COLORS = {
	[0] = Color3.fromRGB(120, 214, 255),
	[1] = Color3.fromRGB(124, 224, 92),
	[2] = Color3.fromRGB(246, 194, 88),
}

local MUTATION_COLORS: { [string]: Color3 } = {
	Silver = Color3.fromHex("E0EEFF"),
	Gold = Color3.fromHex("FFDA47"),
	Diamond = Color3.fromHex("67FFFF"),
	Rainbow = Color3.fromHex("FF8EEF"),
}

local LIME_READY = Color3.fromRGB(110, 255, 62)

local PANEL_W = 460
local PANEL_H = 396
local OPEN_POS = UDim2.new(1, -14, 0.5, 0)
local CLOSED_POS = UDim2.new(1, PANEL_W + 90, 0.5, 0)

local GrowingEgg = {}

local function formatDuration(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	if s <= 0 then
		return "Ready!"
	end
	if s >= 60 then
		local mins = math.floor(s / 60)
		local rem = s % 60
		return string.format("%dm %ds", mins, rem)
	end
	return string.format("%ds", s)
end

local function lighten(c: Color3, alpha: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), alpha)
end

local function darken(c: Color3, alpha: number): Color3
	return c:Lerp(Color3.fromRGB(28, 20, 14), alpha)
end

local function addStudGrid(parent: Frame, w: number, h: number, pitch: number, sqSize: number, color: Color3, transp: number, z: number)
	local cols = math.max(1, math.floor(w / pitch))
	local rows = math.max(1, math.floor(h / pitch))
	local startX = math.floor((w - cols * pitch) * 0.5 + (pitch - sqSize) * 0.5)
	local startY = math.floor((h - rows * pitch) * 0.5 + (pitch - sqSize) * 0.5)
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local sq = Instance.new("Frame")
			sq.Name = "Stud"
			sq.Size = U(sqSize, sqSize)
			sq.Position = U(startX + c * pitch, startY + r * pitch)
			sq.BackgroundColor3 = color
			sq.BackgroundTransparency = transp
			sq.BorderSizePixel = 0
			sq.ZIndex = z
			sq.Parent = parent
			Instance.new("UICorner", sq).CornerRadius = UDim.new(0, 2)
		end
	end
end

local BUTTON_PALETTES = {
	gold = {
		outer = Color3.fromRGB(28, 18, 4),
		inner = Color3.fromRGB(255, 246, 170),
		stud = Color3.fromRGB(196, 108, 0),
		grad = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 52)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 184, 16)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(235, 136, 0)),
		}),
	},
	silverMuted = {
		outer = Color3.fromRGB(30, 34, 42),
		inner = Color3.fromRGB(228, 232, 240),
		stud = Color3.fromRGB(124, 130, 140),
		grad = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(214, 218, 226)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(178, 182, 192)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(142, 146, 158)),
		}),
	},
	green = {
		outer = Color3.fromRGB(8, 52, 8),
		inner = Color3.fromRGB(176, 255, 138),
		stud = Color3.fromRGB(18, 164, 8),
		grad = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(116, 255, 58)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(50, 240, 24)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(22, 206, 10)),
		}),
	},
	red = {
		outer = Color3.fromRGB(20, 8, 8),
		inner = Color3.fromRGB(255, 146, 142),
		stud = Color3.fromRGB(165, 10, 10),
		grad = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 62, 54)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(238, 28, 24)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(204, 16, 16)),
		}),
	},
}

local function makeStudBtn(parent: Instance, name: string, labelText: string, pos: UDim2, size: UDim2, paletteKey: string, z: number, onClick: () -> (), noStuds: boolean?)
	local pal = BUTTON_PALETTES[paletteKey] or BUTTON_PALETTES.green
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Position = pos
	btn.Size = size
	btn.BackgroundColor3 = Color3.new(1, 1, 1)
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = z
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	local outer = Instance.new("UIStroke", btn)
	outer.Name = "OuterStroke"
	outer.Color = pal.outer
	outer.Thickness = 2.8
	outer.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local face = Instance.new("Frame", btn)
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.ClipsDescendants = true
	face.ZIndex = z
	Instance.new("UICorner", face).CornerRadius = UDim.new(0, 6)

	local grad = Instance.new("UIGradient", face)
	grad.Name = "Grad"
	grad.Rotation = 90
	grad.Color = pal.grad

	if not noStuds then
		addStudGrid(face, size.X.Offset, size.Y.Offset, 20, 11, pal.stud, 0.56, z + 1)
	end

	local innerRim = Instance.new("Frame", face)
	innerRim.Name = "InnerRim"
	innerRim.Size = UDim2.new(1, -4, 1, -4)
	innerRim.Position = U(2, 2)
	innerRim.BackgroundTransparency = 1
	innerRim.BorderSizePixel = 0
	innerRim.ZIndex = z + 2
	Instance.new("UICorner", innerRim).CornerRadius = UDim.new(0, 4)
	local innerStroke = Instance.new("UIStroke", innerRim)
	innerStroke.Name = "InnerStroke"
	innerStroke.Color = pal.inner
	innerStroke.Transparency = 0.25
	innerStroke.Thickness = 1.8
	innerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local lbl = Instance.new("TextLabel", btn)
	lbl.Name = "Caption"
	lbl.Position = U(6, 4)
	lbl.Size = UDim2.new(1, -12, 1, -8)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.Text = labelText
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextScaled = true
	lbl.ZIndex = z + 3
	local lblStroke = Instance.new("UIStroke", lbl)
	lblStroke.Color = Color3.new(0, 0, 0)
	lblStroke.Thickness = 2.8
	lblStroke.LineJoinMode = Enum.LineJoinMode.Round

	local btnScale = Instance.new("UIScale", btn)
	local function toScale(v: number)
		TweenService:Create(btnScale, TweenInfo.new(0.08), { Scale = v }):Play()
	end
	btn.MouseEnter:Connect(function() toScale(1.035) end)
	btn.MouseLeave:Connect(function() toScale(1) end)
	btn.MouseButton1Down:Connect(function() toScale(0.95) end)
	btn.MouseButton1Up:Connect(function() toScale(1) end)
	btn.Activated:Connect(function()
		toScale(1)
		onClick()
	end)

	local function setPalette(nextKey: string)
		local nextPal = BUTTON_PALETTES[nextKey] or BUTTON_PALETTES.gold
		outer.Color = nextPal.outer
		grad.Color = nextPal.grad
		innerStroke.Color = nextPal.inner
		for _, child in face:GetChildren() do
			if child.Name == "Stud" and child:IsA("Frame") then
				child.BackgroundColor3 = nextPal.stud
			end
		end
	end

	return btn, setPalette
end

function GrowingEgg.key(p): string
	local nest = p and p.Nest
	local keys = { "Eggs", tostring(nest and nest.Capacity or 1) }
	for _, e in (nest and nest.Eggs) or {} do
		table.insert(keys, tostring(e.Id) .. ":" .. tostring(e.EggType or "") .. ":" .. tostring(e.WeightKg or 1) .. ":" .. tostring(e.Mutation or "") .. ":" .. tostring(e.Ready))
	end
	return table.concat(keys, "/")
end

function GrowingEgg.new(root: Instance, callbacks: { close: () -> (), hatch: (any) -> (), growAll: () -> (), notify: ((string, boolean?) -> ())? })
	-- Top-level slide-out container named "GrowingEggs"
	local frame = Instance.new("Frame")
	frame.Name = "GrowingEggs"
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
	local closeTab = makeStudBtn(frame, "CloseTab", ">", U(-58, math.floor(PANEL_H * 0.5 - 24)), U(48, 48), "red", 15, function()
		callbacks.close()
	end)
	local closeCap = closeTab:FindFirstChild("Caption")
	if closeCap and closeCap:IsA("TextLabel") then
		closeCap.Position = U(2, 1)
		closeCap.Size = UDim2.new(1, -4, 1, -2)
	end

	-- Main deep dark studded panel body (matches reference image)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Position = U(0, 0)
	panel.Size = U(PANEL_W, PANEL_H)
	panel.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
	panel.BorderSizePixel = 0
	panel.ClipsDescendants = true
	panel.Active = true
	panel.ZIndex = 12
	panel.Parent = frame
	do
		Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", panel)
		st.Color = Color3.fromRGB(8, 10, 14)
		st.Thickness = 3.5
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end

	-- Bright golden-amber studded header (matches reference image)
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = U(0, 0)
	header.Size = U(PANEL_W, 56)
	header.BackgroundColor3 = Color3.new(1, 1, 1)
	header.BorderSizePixel = 0
	header.ClipsDescendants = true
	header.ZIndex = 13
	header.Parent = panel
	do
		local hg = Instance.new("UIGradient", header)
		hg.Rotation = 90
		hg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 62)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(252, 184, 34)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(234, 144, 18)),
		})
		addStudGrid(header, PANEL_W, 56, 22, 11, Color3.fromRGB(204, 118, 12), 0.62, 13)
		local gloss = Instance.new("Frame", header)
		gloss.Name = "Gloss"
		gloss.Position = U(68, -24)
		gloss.Size = U(86, 112)
		gloss.Rotation = 24
		gloss.BackgroundColor3 = Color3.new(1, 1, 1)
		gloss.BackgroundTransparency = 0.84
		gloss.BorderSizePixel = 0
		gloss.ZIndex = 14
		local divider = Instance.new("Frame", header)
		divider.Name = "Divider"
		divider.Position = U(0, 53)
		divider.Size = U(PANEL_W, 3)
		divider.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
		divider.BorderSizePixel = 0
		divider.ZIndex = 15
	end

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Position = U(14, 9)
	title.Size = U(230, 36)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.Text = "Growing Eggs"
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextScaled = true
	title.ZIndex = 15
	title.Parent = header
	do
		local ts = Instance.new("UIStroke", title)
		ts.Color = Color3.new(0, 0, 0)
		ts.Thickness = 3.2
		ts.LineJoinMode = Enum.LineJoinMode.Round
	end

	local hasGrowingEggs = false
	local lastGrowClick = 0
	local _, setGrowPalette = makeStudBtn(header, "GrowAll", "Grow All", U(PANEL_W - 204, 7), U(192, 40), "green", 16, function()
		if os.clock() - lastGrowClick < 0.45 then return end
		lastGrowClick = os.clock()
		if not hasGrowingEggs then
			if callbacks.notify then
				callbacks.notify("No growing eggs right now", true)
			end
			return
		end
		callbacks.growAll()
	end)

	-- Scrolling list of growing/ready nest eggs
	local list = Instance.new("ScrollingFrame")
	list.Name = "EggsList"
	list.Position = U(12, 66)
	list.Size = U(PANEL_W - 24, PANEL_H - 76)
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
	do
		local pad = Instance.new("UIPadding", list)
		pad.PaddingTop = UDim.new(0, 2)
		pad.PaddingBottom = UDim.new(0, 6)
		pad.PaddingLeft = UDim.new(0, 2)
		pad.PaddingRight = UDim.new(0, 6)
		local lay = Instance.new("UIListLayout")
		lay.FillDirection = Enum.FillDirection.Vertical
		lay.Padding = UDim.new(0, 10)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = list
	end

	-- Slide open/close state (matches MyAnimalsWin drawer motion)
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
				local tw = TweenService:Create(frame, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = CLOSED_POS })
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

	-- Track initial duration per egg id so the green progress bar fills smoothly 0% -> 100%
	local durationById: { [string]: number } = {}
	local barRefs: { [string]: { fill: Frame, label: TextLabel, subLabel: TextLabel?, mut: string? } } = {}

	local function tick(p)
		local now = workspace:GetServerTimeNow()
		local nest = p and p.Nest
		local eggs = (nest and nest.Eggs) or {}
		local growingCount = 0
		for _, item in eggs do
			local remaining = math.max(0, (item.HatchAt or now) - now)
			local isReady = item.Ready == true or remaining <= 0
			if not isReady then
				growingCount += 1
			end
			local ref = barRefs[item.Id]
			if ref then
				local total = durationById[item.Id] or DEFAULT_HATCH_SECONDS
				if remaining > total then
					total = remaining
					durationById[item.Id] = total
				end
				local progress = isReady and 1 or math.clamp(1 - (remaining / math.max(1, total)), 0.04, 1)
				ref.fill.Size = UDim2.fromScale(progress, 1)
				local timeText = isReady and "Ready!" or formatDuration(remaining)
				ref.label.Text = timeText
				if ref.subLabel then
					if isReady then
						ref.subLabel.Text = ref.mut and (ref.mut .. " (Ready!)") or "(Ready)"
					else
						ref.subLabel.Text = ref.mut and (ref.mut .. " (" .. timeText .. ")") or ("Growing (" .. timeText .. ")")
					end
				end
			end
		end
		hasGrowingEggs = growingCount > 0
		setGrowPalette(hasGrowingEggs and "green" or "silverMuted")
	end

	local function render(p)
		for _, child in list:GetChildren() do
			if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
				child:Destroy()
			end
		end
		table.clear(barRefs)

		local nest = p and p.Nest
		local rawEggs = (nest and nest.Eggs) or {}
		local eggs = table.clone(rawEggs)
		table.sort(eggs, function(a, b)
			return (a.Slot or 0) < (b.Slot or 0)
		end)

		-- Prune duration cache for eggs no longer in nest
		local liveIds: { [string]: boolean } = {}
		local now = workspace:GetServerTimeNow()
		for _, e in eggs do
			liveIds[e.Id] = true
			if not durationById[e.Id] then
				local rem = math.max(0, (e.HatchAt or now) - now)
				durationById[e.Id] = math.max(DEFAULT_HATCH_SECONDS, rem)
			end
		end
		for id in durationById do
			if not liveIds[id] then
				durationById[id] = nil
			end
		end

		if #eggs == 0 then
			local emptyWrap = Instance.new("Frame")
			emptyWrap.Name = "EmptyState"
			emptyWrap.Size = U(PANEL_W - 36, 240)
			emptyWrap.BackgroundTransparency = 1
			emptyWrap.ZIndex = 14
			emptyWrap.Parent = list

			local emptyTitle = Instance.new("TextLabel", emptyWrap)
			emptyTitle.Name = "Heading"
			emptyTitle.Position = U(10, 74)
			emptyTitle.Size = U(PANEL_W - 56, 34)
			emptyTitle.BackgroundTransparency = 1
			emptyTitle.Font = Enum.Font.GothamBlack
			emptyTitle.Text = "No growing eggs"
			emptyTitle.TextColor3 = Color3.new(1, 1, 1)
			emptyTitle.TextScaled = true
			emptyTitle.ZIndex = 15
			local es = Instance.new("UIStroke", emptyTitle)
			es.Color = Color3.new(0, 0, 0)
			es.Thickness = 2.8

			local emptySub = Instance.new("TextLabel", emptyWrap)
			emptySub.Name = "Subtext"
			emptySub.Position = U(16, 114)
			emptySub.Size = U(PANEL_W - 68, 42)
			emptySub.BackgroundTransparency = 1
			emptySub.Font = Enum.Font.GothamBold
			emptySub.Text = "Place an egg in your nest to start growing it!"
			emptySub.TextColor3 = Color3.fromRGB(194, 204, 224)
			emptySub.TextWrapped = true
			emptySub.TextScaled = true
			emptySub.ZIndex = 15
			local sc = Instance.new("UITextSizeConstraint", emptySub)
			sc.MaxTextSize = 16
			sc.MinTextSize = 11

			tick(p)
			return
		end

		local cardW = PANEL_W - 36
		local actionW = 122
		local middleX = 82
		local middleW = cardW - middleX - actionW - 18

		for idx, e in eggs do
			local meta = e.EggType and Models.EGG_META[e.EggType]
			local eggName = meta and meta.label or (STAGE_NAMES[e.Stage] or "Egg")
			local eggColor = (meta and meta.color) or STAGE_COLORS[e.Stage] or Color3.fromRGB(255, 198, 72)

			local mut = (type(e.Mutation) == "string" and e.Mutation ~= "") and e.Mutation or nil
			local mutColor = mut and (MUTATION_COLORS[mut] or Color3.fromHex("FFDA47")) or LIME_READY

			local remaining = math.max(0, (e.HatchAt or now) - now)
			local isReady = e.Ready == true or remaining <= 0

			-- Full-card egg-colored studded banner matching reference image
			local rowCard = Instance.new("Frame")
			rowCard.Name = "Egg_" .. tostring(e.Id)
			rowCard.Size = U(cardW, 84)
			rowCard.BackgroundColor3 = Color3.new(1, 1, 1)
			rowCard.BorderSizePixel = 0
			rowCard.ClipsDescendants = true
			rowCard.LayoutOrder = idx
			rowCard.ZIndex = 14
			rowCard.Parent = list
			do
				Instance.new("UICorner", rowCard).CornerRadius = UDim.new(0, 6)
				local outerStroke = Instance.new("UIStroke", rowCard)
				outerStroke.Color = Color3.fromRGB(10, 12, 16)
				outerStroke.Thickness = 2.6
				outerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

				local bgGrad = Instance.new("UIGradient", rowCard)
				bgGrad.Rotation = 90
				bgGrad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, lighten(eggColor, 0.28)),
					ColorSequenceKeypoint.new(0.45, darken(eggColor, 0.14)),
					ColorSequenceKeypoint.new(1, darken(eggColor, 0.44)),
				})

				local innerRim = Instance.new("Frame", rowCard)
				innerRim.Name = "InnerRim"
				innerRim.Size = UDim2.new(1, -4, 1, -4)
				innerRim.Position = U(2, 2)
				innerRim.BackgroundTransparency = 1
				innerRim.BorderSizePixel = 0
				innerRim.ZIndex = 15
				Instance.new("UICorner", innerRim).CornerRadius = UDim.new(0, 4)
				local irs = Instance.new("UIStroke", innerRim)
				irs.Color = lighten(eggColor, 0.55)
				irs.Transparency = 0.45
				irs.Thickness = 1.4
				irs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			end

			-- Left: 3D Egg ViewportFrame directly over the studded banner
			local eggKey = e.EggType and ("Egg:" .. e.EggType) or (e.Stage == 2 and "Egg2" or "Egg")
			local vp = D.icon(rowCard, eggKey, 6, 6, 72, false)
			if vp then
				vp.ZIndex = 16
			end

			-- Top text: Egg Name colored to match this egg
			local nameLbl = Instance.new("TextLabel", rowCard)
			nameLbl.Name = "EggName"
			nameLbl.Position = U(middleX, 10)
			nameLbl.Size = U(middleW, 34)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.Text = eggName
			nameLbl.TextColor3 = Color3.new(1, 1, 1)
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.TextYAlignment = Enum.TextYAlignment.Center
			nameLbl.TextScaled = true
			nameLbl.ZIndex = 16
			do
				local nc = Instance.new("UITextSizeConstraint", nameLbl)
				nc.MaxTextSize = 26
				nc.MinTextSize = 14
				local ng = Instance.new("UIGradient", nameLbl)
				ng.Rotation = 90
				ng.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, lighten(eggColor, 0.48)),
					ColorSequenceKeypoint.new(0.45, eggColor),
					ColorSequenceKeypoint.new(1, darken(eggColor, 0.16)),
				})
				local ns = Instance.new("UIStroke", nameLbl)
				ns.Color = Color3.new(0, 0, 0)
				ns.Thickness = 3.2
				ns.LineJoinMode = Enum.LineJoinMode.Round
			end

			-- Bottom text:
			--   Ready + Mutation    -> "<Mutation> (Ready!)" in mutation color
			--   Ready + No Mutation -> "(Ready)" in green lime
			--   Growing             -> "<Mutation> (<time>)" or "Growing (<time>)"
			local subLbl = Instance.new("TextLabel", rowCard)
			subLbl.Name = "MutationStatus"
			subLbl.Position = U(middleX, 45)
			subLbl.Size = U(middleW, 26)
			subLbl.BackgroundTransparency = 1
			subLbl.Font = Enum.Font.GothamBlack
			subLbl.TextXAlignment = Enum.TextXAlignment.Left
			subLbl.TextYAlignment = Enum.TextYAlignment.Center
			subLbl.TextScaled = true
			subLbl.ZIndex = 16
			do
				local sc = Instance.new("UITextSizeConstraint", subLbl)
				sc.MaxTextSize = 21
				sc.MinTextSize = 12
				local ss = Instance.new("UIStroke", subLbl)
				ss.Color = Color3.new(0, 0, 0)
				ss.Thickness = 2.8
				ss.LineJoinMode = Enum.LineJoinMode.Round
			end

			if isReady then
				subLbl.Text = mut and (mut .. " (Ready!)") or "(Ready)"
				if mut == "Rainbow" then
					subLbl.TextColor3 = Color3.new(1, 1, 1)
					local rg = Instance.new("UIGradient", subLbl)
					rg.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 92, 118)),
						ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 226, 74)),
						ColorSequenceKeypoint.new(0.5, Color3.fromRGB(92, 255, 134)),
						ColorSequenceKeypoint.new(0.75, Color3.fromRGB(94, 212, 255)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(228, 122, 255)),
					})
				else
					subLbl.TextColor3 = mutColor
				end

				-- Right: bright green "Open" button (no stud background, no lock button)
				makeStudBtn(rowCard, "OpenBtn", "Open", U(cardW - actionW - 10, 15), U(actionW, 54), "green", 16, function()
					callbacks.hatch(e)
				end, true)
			else
				local timeText = formatDuration(remaining)
				subLbl.Text = mut and (mut .. " (" .. timeText .. ")") or ("Growing (" .. timeText .. ")")
				subLbl.TextColor3 = mut and mutColor or Color3.fromRGB(232, 242, 255)

				-- Right: dark-bordered green studded progress bar with live countdown
				local track = Instance.new("Frame", rowCard)
				track.Name = "ProgressBar"
				track.Position = U(cardW - actionW - 10, 20)
				track.Size = U(actionW, 44)
				track.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
				track.BorderSizePixel = 0
				track.ClipsDescendants = true
				track.ZIndex = 16
				Instance.new("UICorner", track).CornerRadius = UDim.new(0, 5)
				local trackStroke = Instance.new("UIStroke", track)
				trackStroke.Color = Color3.new(0, 0, 0)
				trackStroke.Thickness = 2.6
				trackStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

				local fill = Instance.new("Frame", track)
				fill.Name = "Fill"
				fill.Position = UDim2.fromScale(0, 0)
				fill.Size = UDim2.fromScale(0.05, 1)
				fill.BackgroundColor3 = Color3.new(1, 1, 1)
				fill.BorderSizePixel = 0
				fill.ClipsDescendants = true
				fill.ZIndex = 17
				local fillGrad = Instance.new("UIGradient", fill)
				fillGrad.Rotation = 90
				fillGrad.Color = BUTTON_PALETTES.green.grad

				local timeLbl = Instance.new("TextLabel", track)
				timeLbl.Name = "TimeLeft"
				timeLbl.Position = U(6, 5)
				timeLbl.Size = UDim2.new(1, -12, 1, -10)
				timeLbl.BackgroundTransparency = 1
				timeLbl.Font = Enum.Font.GothamBlack
				timeLbl.Text = timeText
				timeLbl.TextColor3 = Color3.new(1, 1, 1)
				timeLbl.TextScaled = true
				timeLbl.ZIndex = 19
				local tc = Instance.new("UITextSizeConstraint", timeLbl)
				tc.MaxTextSize = 22
				tc.MinTextSize = 12
				local ts = Instance.new("UIStroke", timeLbl)
				ts.Color = Color3.new(0, 0, 0)
				ts.Thickness = 2.8
				ts.LineJoinMode = Enum.LineJoinMode.Round

				barRefs[e.Id] = { fill = fill, label = timeLbl, subLabel = subLbl, mut = mut }
			end
		end

		tick(p)
	end

	return {
		frame = frame,
		scale = scale,
		setVisible = setVisible,
		render = render,
		tick = tick,
	}
end

return GrowingEgg
