--!strict
-- Opens and closes every HUD window. At most one is open at a time.
--   "drawer": slides in beside the game. The HUD stays, only the side buttons make room for it.
--   "window": sits in the middle over a dark shade, with the HUD hidden.
-- To add a window, register it once; nothing else has to know about it to hide it.

export type Window = {
	kind: "drawer" | "window",
	-- For a drawer that leaves room for the side buttons, so they stay while it is open.
	keepsSideButtons: boolean?,
	-- instant: skip the closing / opening animation, if the window has one
	setVisible: (visible: boolean, instant: boolean?) -> (),
}
export type Options = {
	shade: GuiObject,
	hud: GuiObject,
	sideBar: GuiObject,
	canOpen: () -> boolean,
	-- Runs after a window opened (name) or everything closed (nil). previous is what was open before.
	onChanged: (name: string?, previous: string?) -> (),
}

local WindowManager = {}

function WindowManager.new(options: Options)
	local windows: { [string]: Window } = {}
	local current: string? = nil

	local function hideAllExcept(keep: Window?, animated: Window?)
		for _, window in windows do
			if window ~= keep then
				window.setVisible(false, window ~= animated)
			end
		end
	end

	local manager = {}

	-- Two names may share one window table when they draw into the same frame.
	function manager.register(name: string, window: Window)
		assert(not windows[name], "WindowManager: " .. name .. " is already registered")
		windows[name] = window
	end

	function manager.current(): string?
		return current
	end

	-- True while a centered window (not a drawer) hides the HUD.
	function manager.coversHud(): boolean
		return current ~= nil and windows[current].kind == "window"
	end

	function manager.close()
		local previous = current
		current = nil
		hideAllExcept(nil, previous and windows[previous])
		options.shade.Visible = false
		options.hud.Visible = true
		options.sideBar.Visible = true
		options.onChanged(nil, previous)
	end

	-- Opening a drawer that is already open closes it.
	function manager.open(name: string)
		local window = windows[name]
		assert(window, "WindowManager: unknown window " .. name)
		if not options.canOpen() then
			return
		end
		local isDrawer = window.kind == "drawer"
		if isDrawer and current == name then
			manager.close()
			return
		end
		local previous = current
		current = name
		hideAllExcept(window)
		window.setVisible(true)
		options.shade.Visible = not isDrawer
		options.hud.Visible = isDrawer
		options.sideBar.Visible = not isDrawer or window.keepsSideButtons == true
		options.onChanged(name, previous)
	end

	-- Clears the screen for a cutscene: no window and no HUD until the next open() or close().
	function manager.hideAll()
		current = nil
		hideAllExcept(nil)
		options.shade.Visible = false
		options.hud.Visible = false
		options.sideBar.Visible = true
	end

	return manager
end

return WindowManager
