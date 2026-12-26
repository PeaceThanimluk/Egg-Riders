-- Stud UI kit, reduced to shared rendering helpers for Egg Riders.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Skins = require(script.Parent:WaitForChild("KitSkins")) :: any

local K = {}
K.ROBUX = utf8.char(0xE002) -- the Robux sign in Roblox fonts

local S: any = nil -- the skin in use

local function merge(base: any, over: any): any
	local out = {}
	for k, v in base do
		out[k] = v
	end
	if type(over) == "table" then
		for k, v in over do
			out[k] = if type(v) == "table" and type(out[k]) == "table" then merge(out[k], v) else v
		end
	end
	return out
end

-- K.use("Candy") / K.use("Candy", { color = { accent = Color3... } }) / K.use(fullSkinTable)
function K.use(skin: any, changes: any?)
	local base = if type(skin) == "string" then Skins[skin] else skin
	assert(type(base) == "table", "KitUI.use: unknown skin " .. tostring(skin))
	S = merge(merge(Skins.Base, base), changes or {})
	return S
end
function K.skin(): any
	return S
end
-- Claude 2026-12-08: the 99 ready styles (KitSkins.style); returns changes for K.use("Stud", ...), palette, name
K.style = Skins.style
K.styleCount = Skins.styleCount
K.themes = Skins.themes

local function tw(o: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	x:Play()
	return x
end
K.tween = tw

function K.make(class: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(class)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(inst :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local make = K.make

local function corner(p: Instance, c: any)
	if c == nil then
		return
	end
	make("UICorner", { CornerRadius = if typeof(c) == "UDim" then c elseif c >= 1 then UDim.new(0, c) else UDim.new(c, 0), Parent = p })
end
local function stroke(p: Instance, px: number, color: Color3, transp: number?, border: boolean?): UIStroke?
	if not px or px <= 0 then
		return nil
	end
	return make("UIStroke", {
		Thickness = px, Color = color, Transparency = transp or 0, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual, Parent = p,
	})
end
local function grad(p: Instance, a: Color3, b: Color3, rot: number?)
	make("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90, Parent = p })
end
local function lighten(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end
local function darken(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

-- a tiled pattern (S.texture.image, e.g. studs) laid over a coloured surface; does nothing if the skin has none
function K.studs(f: GuiObject, transparency: number?): ImageLabel?
	local T = S.texture
	if not T or not T.image then
		return nil
	end
	local old = f:FindFirstChild("Studs")
	if old then
		old:Destroy()
	end
	local img = make("ImageLabel", {
		Name = "Studs", BackgroundTransparency = 1, ImageContent = T.image, ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(T.tile, T.tile), ImageTransparency = transparency or T.transparency or 0,
		Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex, Parent = f,
	}) :: ImageLabel
	local c = f:FindFirstChildOfClass("UICorner")
	if c then
		c:Clone().Parent = img
	end
	return img
end
local function rainbow(p: Instance, rot: number?)
	make("UIGradient", { Name = "Rainbow", Rotation = rot or 35, Parent = p, Color = ColorSequence.new({
		-- Claude 2026-12-08: purer hues, the owner found the UI "จืด"
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 30, 40)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 140, 0)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 230, 0)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(40, 220, 40)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(20, 140, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 40, 255)),
	}) })
end
K.rainbow = rainbow
-- push a colour toward a purer, brighter hue (HSV saturation x ks, value x kv)
local function vivid(c: Color3, ks: number, kv: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * ks), math.clamp(v * kv, 0, 1))
end
K.vivid = vivid
-- a coloured block (tile, cell, header): colour or "rainbow", ink edge, studs on top
local function block(f: GuiObject, color: any, cornerPx: any, strokePx: number?)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 0
	corner(f, cornerPx)
	local sp = strokePx or S.card.stroke
	local B = S.card.bevel
	local face: GuiObject = f
	if B and sp > 0 then
		-- Claude 2026-12-08 frame v2 (owner: "กรอบมันไม่สวยเลย"): a thick toy tile. f itself is the dark side of the
		-- tile, a "Face" child sits on top and leaves B.lip px of side showing at the bottom, a soft white rim lights
		-- the face's top edge. The ink outline stays on f, so code that recolours f's UIStroke still works.
		local base = if color == "rainbow" then Color3.fromRGB(90, 60, 160) else color
		grad(f, darken(vivid(base, 1.2, 1), 0.38), darken(vivid(base, 1.2, 1), 0.55))
		face = make("Frame", {
			Name = "Face", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, -(B.lip or 5)),
			ZIndex = math.max(1, f.ZIndex - 1), Parent = f,
		}) :: Frame
		corner(face, cornerPx)
		local rim = make("Frame", {
			Name = "Rim", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -5, 1, -5), ZIndex = face.ZIndex, Parent = face,
		})
		corner(rim, cornerPx)
		local rs = stroke(rim, 2, B.rimColor or Color3.new(1, 1, 1), B.rim or 0.4, true) -- rimColor: theme tint (Claude 2026-12-08)
		if rs then
			make("UIGradient", { Rotation = 90, Parent = rs, Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(1, 1),
			}) })
		end
	end
	if color == "rainbow" then
		rainbow(face)
	elseif S.card.vivid then
		-- Claude 2026-12-08: saturated gradient (no white wash) so blocks look as bright as the clip
		local V = S.card.vivid
		grad(face, vivid(color, V.top[1], V.top[2]), vivid(color, V.bottom[1], V.bottom[2]))
	else
		grad(face, lighten(color, 0.18), darken(color, 0.12))
	end
	stroke(f, sp, S.color.ink, 0, true)
	K.studs(face)
end
K.block = block

local function roleFont(role: string): Font
	return if role == "title" or role == "head" then S.font.title else S.font.body
end
function K.text(t: TextLabel | TextButton | TextBox, role: string?, color: Color3?)
	local r = role or "body"
	t.FontFace = roleFont(r)
	t.TextScaled = true
	t.RichText = true
	t.BackgroundTransparency = 1
	t.TextColor3 = color or (if r == "small" then S.color.textDim elseif r == "price" then S.color.money
		elseif r == "title" then S.color.title else S.color.text)
	local old = t:FindFirstChild("KitStroke")
	if old then
		old:Destroy()
	end
	local px = S.text.stroke[r] or S.text.stroke.body
	local st = stroke(t, px, S.color.textStroke, S.text.strokeTransparency)
	if st then
		st.Name = "KitStroke"
	end
	local oldG = t:FindFirstChild("KitTextGradient")
	if oldG then
		oldG:Destroy()
	end
	if S.text.gradient and (r == "title" or r == "head") then
		local g = make("UIGradient", {
			Name = "KitTextGradient", Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1):Lerp(Color3.fromRGB(150, 150, 150), S.text.gradient)),
			Parent = t,
		})
		_ = g
	end
	if not t:FindFirstChildOfClass("UITextSizeConstraint") then
		make("UITextSizeConstraint", { MaxTextSize = if r == "title" then 72 elseif r == "small" then 22 else 40, MinTextSize = 8, Parent = t })
	end
end
function K.label(parent: Instance?, text: string, size: UDim2, role: string?, color: Color3?): TextLabel
	local l = make("TextLabel", { Text = text, Size = size, BackgroundTransparency = 1, Parent = parent }) :: TextLabel
	K.text(l, role, color)
	return l
end
return K
