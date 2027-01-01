-- Top-center message strip. A repeated message pops and counts up ("... [X2]") instead of stacking.
local TweenService = game:GetService("TweenService")
local A = Vector2.new

local HOLD_SECONDS = 2.3

local Toast = {}

function Toast.new(parent: Instance)
	local frame = Instance.new("Frame")
	frame.Name = "Toast"
	frame.AnchorPoint = A(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 18)
	frame.Size = UDim2.new(1, 0, 0, 38)
	frame.BackgroundColor3 = Color3.fromRGB(14, 18, 24)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Visible = false
	frame.ZIndex = 30
	frame.Parent = parent
	local fadeEdges = Instance.new("UIGradient", frame)
	fadeEdges.Rotation = 0
	fadeEdges.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0.76),
		NumberSequenceKeypoint.new(0.5, 0.68),
		NumberSequenceKeypoint.new(0.88, 0.76),
		NumberSequenceKeypoint.new(1, 1),
	})

	local label = Instance.new("TextLabel")
	label.Name = "Message"
	label.AnchorPoint = A(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.new(0.86, 0, 0.78, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = ""
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 1
	label.TextScaled = true
	label.ZIndex = 31
	label.Parent = frame
	local constraint = Instance.new("UITextSizeConstraint", label)
	constraint.MaxTextSize = 26
	constraint.MinTextSize = 12
	local stroke = Instance.new("UIStroke", label)
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 1.5
	stroke.Transparency = 1
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	local textScale = Instance.new("UIScale", label)

	local showId = 0
	local active = false
	local lastMsg = ""
	local count = 0
	local tweens: { Tween } = {}

	local function clearTweens()
		for _, tween in tweens do
			tween:Cancel()
		end
		table.clear(tweens)
	end

	local function play(target: Instance, info: TweenInfo, goal: { [string]: any }): Tween
		local tween = TweenService:Create(target, info, goal)
		table.insert(tweens, tween)
		tween:Play()
		return tween
	end

	local function fadeOut(id: number)
		clearTweens()
		local info = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local fade = play(frame, info, { BackgroundTransparency = 1 })
		play(label, info, { TextTransparency = 1 })
		play(stroke, info, { Transparency = 1 })
		fade.Completed:Once(function()
			if showId == id then
				frame.Visible = false
				active = false
				lastMsg = ""
				count = 0
			end
		end)
	end

	local api = {
		frame = frame,
	}

	function api.show(msg: string)
		showId += 1
		local id = showId
		clearTweens()
		local repeated = active and msg == lastMsg
		if repeated then
			count += 1
		else
			lastMsg = msg
			count = 1
		end
		active = true
		label.Text = count > 1 and (msg .. " [X" .. count .. "]") or msg
		frame.Visible = true
		if repeated then
			frame.BackgroundTransparency = 0
			label.TextTransparency = 0
			stroke.Transparency = 0
			textScale.Scale = 1.08
			play(textScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
		else
			frame.BackgroundTransparency = 0.6
			label.TextTransparency = 0.5
			stroke.Transparency = 0.5
			textScale.Scale = 0.92
			local info = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			play(frame, info, { BackgroundTransparency = 0 })
			play(label, info, { TextTransparency = 0 })
			play(stroke, info, { Transparency = 0 })
			play(textScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		end
		task.delay(HOLD_SECONDS, function()
			if showId == id then
				fadeOut(id)
			end
		end)
	end

	-- y and height are in pixels from the top of the HUD.
	function api.place(y: number, height: number)
		frame.Size = UDim2.new(1, 0, 0, height)
		frame.Position = UDim2.new(0.5, 0, 0, y)
	end

	return api
end

return Toast
