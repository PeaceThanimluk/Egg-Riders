-- The "+8 XP" that floats up beside the pet on every training hit, green with "LEVEL UP!" on a new level.
local TweenService = game:GetService("TweenService")
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))

local TrainingGain = {}

function TrainingGain.new(hud: GuiObject)
	local label = D.text(hud, "TrainingGain", "", 0, 0, 168, 32, "FFF16D")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Visible = false
	local lastSession, lastHits, lastLevel

	local function pop(text: string, leveled: boolean, interval: number)
		local screen = hud.AbsoluteSize
		local size = math.clamp(math.min(screen.X / 900, screen.Y / 500), 0.6, 1.25)
		label.Size = UDim2.fromOffset((leveled and 240 or 112) * size, 32 * size)
		label.Text = text
		label.TextColor3 = D.color(leveled and "82FF87" or "FFDE52")
		label.TextTransparency = 0
		label.KitStroke.Transparency = 0
		label.Visible = true
		-- Right of the pet, which stands in the middle of the screen.
		local x = math.clamp(0.5 + screen.Y * 0.39 / screen.X, 0.62, 0.79)
		label.Position = UDim2.fromScale(x, 0.43)
		local time = interval * 0.92
		local fade = TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		TweenService:Create(label, TweenInfo.new(time), { Position = UDim2.fromScale(x, 0.29) }):Play()
		TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
		TweenService:Create(label.KitStroke, fade, { Transparency = 1 }):Play()
	end

	local api = {}

	-- Call with every snapshot; `session` is nil when the player is not training.
	function api.update(session: any?, pet: any?)
		if not session or not pet then
			label.Visible = false
			lastSession = nil
			return
		end
		local hits = pet.TrainingHits or 0
		if lastSession == session.Started and hits > lastHits then
			local leveled = pet.Level > lastLevel
			local xp = (hits - lastHits) * (session.LastGain or session.Gain)
			pop((leveled and "LEVEL UP!  " or "") .. "+" .. xp .. " XP", leveled, session.Interval)
		end
		lastSession, lastHits, lastLevel = session.Started, hits, pet.Level
	end

	return api
end

return TrainingGain
