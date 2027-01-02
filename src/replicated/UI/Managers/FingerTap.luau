--!strict
-- Tells when a finger taps the game itself, not a button or a panel.
-- Every finger counts by itself, so a tap also works while another finger walks or turns the camera.

local UserInputService = game:GetService("UserInputService")

local MAX_TIME = 0.3 -- seconds on the screen; longer is a hold
local MAX_MOVE = 14 -- pixels; further is walking, turning the camera or swiping

type Press = { position: Vector3, time: number }

local FingerTap = {}

-- onTap gets the position on the screen, without the top bar.
function FingerTap.new(onTap: (position: Vector2) -> ())
	local presses: { [InputObject]: Press } = {}

	UserInputService.TouchStarted:Connect(function(touch: InputObject, processed: boolean)
		if not processed then
			presses[touch] = { position = touch.Position, time = os.clock() }
		end
	end)

	UserInputService.TouchEnded:Connect(function(touch: InputObject)
		local press = presses[touch]
		presses[touch] = nil
		if press and os.clock() - press.time <= MAX_TIME and (touch.Position - press.position).Magnitude <= MAX_MOVE then
			onTap(Vector2.new(touch.Position.X, touch.Position.Y))
		end
	end)
end

return FingerTap
