-- Stud UI skin from the supplied kit.
local rgb = Color3.fromRGB
local function F(name: string, w: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", w or Enum.FontWeight.Bold)
end

local Skins = {}

Skins.Base = {
	color = {
		ink = rgb(20, 20, 28), panel = rgb(245, 245, 250), panelTop = rgb(255, 255, 255), card = rgb(230, 232, 240),
		text = rgb(30, 32, 44), textDim = rgb(110, 114, 130), title = rgb(30, 32, 44), textStroke = rgb(255, 255, 255),
		accent = rgb(60, 130, 255), good = rgb(40, 190, 90), bad = rgb(235, 70, 70), money = rgb(240, 170, 20),
		premium = rgb(130, 80, 240), disabled = rgb(170, 174, 186), tabOn = rgb(60, 130, 255), tabOff = rgb(200, 205, 220),
		dim = rgb(0, 0, 0), dimTransparency = 0.5, track = rgb(210, 214, 226), buttonText = rgb(255, 255, 255),
		buttonEdge = rgb(255, 255, 255),
	},
	font = { title = F("BuilderSans", Enum.FontWeight.ExtraBold), body = F("BuilderSans", Enum.FontWeight.Bold), button = F("BuilderSans", Enum.FontWeight.ExtraBold) },
	panel = { style = "flat", corner = 14, stroke = 2, strokeTransparency = 0, transparency = 0, shadow = 6 },
	card = { corner = 10, stroke = 0, strokeTransparency = 0, transparency = 0 },
	button = { style = "flat", corner = UDim.new(0.25, 0), stroke = 0, lip = 0, shine = 0.15, shade = 0.1, hover = 1.05, press = 0.94 },
	title = { place = "inside" },
	close = { style = "square", place = "inside" },
	text = { stroke = { title = 0, head = 0, body = 0, small = 0, price = 0 }, strokeTransparency = 0, gradient = false },
	motion = { open = "fade", time = 0.2 },
	sound = { Click = "", Open = "", Toast = "", Error = "", Banner = "", Burst = "", Coin = "", Reward = "", Tick = "" },
	icon = { Money = "" },
	hud = { moneyPanel = true, tileCols = 1, tileSize = 0.085, tileCorner = 12, tileShine = false },
	-- effect sprites (white PNGs from scripts/make_textures.py; "" = plain shapes): sparkle, glow, ring, raysLight,
	-- wheel slices wedge6 / wedge8
	texture = { image = "", tile = 28, transparency = 0, rays = "", sparkle = "", glow = "", ring = "", raysLight = "", wedge6 = "", wedge8 = "", pointer = "", wheelOverlay = "", wheelRim = "", wheelPointer = "", wheelHub = "", wheelStand = "", spinnerArrow = "", machines = {} },
	toast = { style = "pill" },
}

-- CANDY: cream panels, pink and mint, round pill buttons with a white edge, the window drops in and bounces
Skins.Stud = {
	color = {
		ink = rgb(22, 24, 32), panel = rgb(62, 68, 82), panelTop = rgb(62, 68, 82), card = rgb(0, 140, 255),
		text = rgb(255, 255, 255), textDim = rgb(190, 198, 214), title = rgb(255, 255, 255), textStroke = rgb(18, 18, 24),
		accent = rgb(255, 20, 60), good = rgb(50, 225, 20), bad = rgb(255, 25, 50), money = rgb(255, 225, 0),
		premium = rgb(60, 200, 90), disabled = rgb(118, 122, 132), tabOn = rgb(255, 205, 0), tabOff = rgb(96, 104, 122),
		dim = rgb(0, 0, 0), dimTransparency = 0.75, track = rgb(36, 40, 50), buttonText = rgb(255, 255, 255),
		buttonEdge = rgb(22, 24, 32), knob = rgb(40, 170, 255), badge = rgb(80, 230, 90), inputBack = rgb(34, 38, 48),
	},
	font = { title = F("FredokaOne", Enum.FontWeight.Regular), body = F("BuilderSans", Enum.FontWeight.Heavy), button = F("FredokaOne", Enum.FontWeight.Regular) },
	panel = { style = "flat", corner = 6, stroke = 4, transparency = 0, shadow = false },
	card = { corner = 6, stroke = 3, transparency = 0, texture = true, bevel = { lip = 5, rim = 0.4 }, -- Claude 2026-12-08 frame v2: thick toy-tile edge
		vivid = { top = { 1.25, 1.22 }, bottom = { 1.3, 1.0 } } }, -- Claude 2026-12-08: owner said colours were "จืด"; HSV push, no white wash
	button = { style = "block", corner = UDim.new(0, 5), stroke = 3, texture = false, shine = 0.12, shade = 0.12, hover = 1.05, press = 0.94 },
	title = { place = "bar", barScreen = 0.1 }, -- bar = 10% of the screen height on every window
	close = { style = "square", place = "bar", edge = rgb(255, 255, 255), edgePx = 3 },
	text = { stroke = { title = 3, head = 2.5, body = 2, small = 1.5, price = 2.5 }, strokeTransparency = 0, gradient = false },
	motion = { open = "pop", time = 0.16, blur = 16 },
	hud = { moneyPanel = false, moneyColor = rgb(235, 255, 225), tileCols = 2, tileSize = 0.12, tileCorner = 6, tileStroke = 3,
		tileGapY = 1.12, captionInside = true, floatSize = 0.15, tileShine = 5 },
	-- put the uploaded ids here (assets/textures: stud_square, rays, sparkle, glow, ring, rays_light, wedge_6, wedge_8)
	texture = { image = "", tile = 22, transparency = 0.4, rays = "", sparkle = "", glow = "", ring = "", raysLight = "", wedge6 = "", wedge8 = "", pointer = "", wheelOverlay = "", wheelRim = "", wheelPointer = "", wheelHub = "", wheelStand = "", spinnerArrow = "", machines = {} },
	toast = { style = "strip" },
}

return Skins
