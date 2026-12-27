--!strict
-- WorldAmbience: Client-side vibrant lighting transitions, drifting fluffy sky clouds,
-- sunlit pollen motes, soft god-rays, animated butterflies, soaring birds, brazier embers & shrine crystal motion.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local FOREST_ENTRY_Z = -188.5

-- ============================================================
-- 1. LIGHTING & POST-PROCESSING REFERENCES + ZONE PRESETS
-- ============================================================
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
local sun = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect", Lighting)
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", Lighting)
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect") or Instance.new("DepthOfFieldEffect", Lighting)
local cc = Lighting:FindFirstChild("WorldColorCorrection") :: ColorCorrectionEffect?
if not cc then
	cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "WorldColorCorrection"
	cc.Parent = Lighting
end

local presetLobby = {
	ClockTime = 15.55, Brightness = 2.85, ExposureCompensation = 0.06,
	Ambient = Color3.fromRGB(98, 114, 134), OutdoorAmbient = Color3.fromRGB(130, 148, 162),
	ColorShift_Top = Color3.fromRGB(255, 240, 206), ColorShift_Bottom = Color3.fromRGB(94, 120, 112),
	ShadowSoftness = 0.34, GeographicLatitude = 36,
	AtmDensity = 0.22, AtmOffset = 0.24, AtmColor = Color3.fromRGB(196, 232, 255),
	AtmDecay = Color3.fromRGB(122, 182, 240), AtmGlare = 0.34, AtmHaze = 1.20,
	SunIntensity = 0.13, SunSpread = 0.72,
	BloomIntensity = 0.26, BloomSize = 22, BloomThreshold = 1.48,
	CCBright = 0.025, CCContrast = 0.09, CCSat = 0.20, CCTint = Color3.fromRGB(255, 251, 242),
	DofFar = 0.11, DofFocus = 70, DofRadius = 120,
}

local presetForest = {
	ClockTime = 15.85, Brightness = 2.78, ExposureCompensation = 0.05,
	Ambient = Color3.fromRGB(88, 114, 118), OutdoorAmbient = Color3.fromRGB(118, 146, 140),
	ColorShift_Top = Color3.fromRGB(255, 236, 194), ColorShift_Bottom = Color3.fromRGB(78, 124, 96),
	ShadowSoftness = 0.38, GeographicLatitude = 38,
	AtmDensity = 0.25, AtmOffset = 0.22, AtmColor = Color3.fromRGB(186, 238, 224),
	AtmDecay = Color3.fromRGB(116, 184, 214), AtmGlare = 0.40, AtmHaze = 1.40,
	SunIntensity = 0.15, SunSpread = 0.76,
	BloomIntensity = 0.28, BloomSize = 22, BloomThreshold = 1.48,
	CCBright = 0.02, CCContrast = 0.10, CCSat = 0.24, CCTint = Color3.fromRGB(252, 255, 244),
	DofFar = 0.13, DofFocus = 66, DofRadius = 110,
}

local function lerpNum(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function applyZoneLighting(t: number)
	local a, b = presetLobby, presetForest
	Lighting.ClockTime = lerpNum(a.ClockTime, b.ClockTime, t)
	Lighting.Brightness = lerpNum(a.Brightness, b.Brightness, t)
	Lighting.ExposureCompensation = lerpNum(a.ExposureCompensation, b.ExposureCompensation, t)
	Lighting.Ambient = a.Ambient:Lerp(b.Ambient, t)
	Lighting.OutdoorAmbient = a.OutdoorAmbient:Lerp(b.OutdoorAmbient, t)
	Lighting.ColorShift_Top = a.ColorShift_Top:Lerp(b.ColorShift_Top, t)
	Lighting.ColorShift_Bottom = a.ColorShift_Bottom:Lerp(b.ColorShift_Bottom, t)
	Lighting.ShadowSoftness = lerpNum(a.ShadowSoftness, b.ShadowSoftness, t)
	Lighting.GeographicLatitude = lerpNum(a.GeographicLatitude, b.GeographicLatitude, t)

	atm.Density = lerpNum(a.AtmDensity, b.AtmDensity, t)
	atm.Offset = lerpNum(a.AtmOffset, b.AtmOffset, t)
	atm.Color = a.AtmColor:Lerp(b.AtmColor, t)
	atm.Decay = a.AtmDecay:Lerp(b.AtmDecay, t)
	atm.Glare = lerpNum(a.AtmGlare, b.AtmGlare, t)
	atm.Haze = lerpNum(a.AtmHaze, b.AtmHaze, t)

	sun.Enabled = true
	sun.Intensity = lerpNum(a.SunIntensity, b.SunIntensity, t)
	sun.Spread = lerpNum(a.SunSpread, b.SunSpread, t)

	bloom.Enabled = true
	bloom.Intensity = lerpNum(a.BloomIntensity, b.BloomIntensity, t)
	bloom.Size = lerpNum(a.BloomSize, b.BloomSize, t)
	bloom.Threshold = lerpNum(a.BloomThreshold, b.BloomThreshold, t)

	if cc then
		cc.Enabled = true
		cc.Brightness = lerpNum(a.CCBright, b.CCBright, t)
		cc.Contrast = lerpNum(a.CCContrast, b.CCContrast, t)
		cc.Saturation = lerpNum(a.CCSat, b.CCSat, t)
		cc.TintColor = a.CCTint:Lerp(b.CCTint, t)
	end

	dof.Enabled = true
	dof.FarIntensity = lerpNum(a.DofFar, b.DofFar, t)
	dof.FocusDistance = lerpNum(a.DofFocus, b.DofFocus, t)
	dof.InFocusRadius = lerpNum(a.DofRadius, b.DofRadius, t)
	dof.NearIntensity = 0
end

-- ============================================================
-- 2. CLIENT AMBIENCE VFX CONTAINER
-- ============================================================
local oldFX = workspace:FindFirstChild("EggRidersAmbienceFX")
if oldFX then oldFX:Destroy() end

local fx = Instance.new("Folder")
fx.Name = "EggRidersAmbienceFX"
fx.Parent = workspace

-- 2A. Collect permanent Workspace.Map.SkyClouds for gentle Client-side breeze drift
type CloudEntry = {
	x: number, y: number, z: number,
	speed: number, bobPhase: number, bobAmp: number,
	parts: { { part: BasePart, rel: Vector3, rot: CFrame } },
}
local cloudList: { CloudEntry } = {}
local registeredClouds: { [Instance]: boolean } = {}
local function registerCloud(m: Instance)
	if not m:IsA("Model") or registeredClouds[m] then return end
	local origin = m:GetAttribute("OriginPos")
	if typeof(origin) ~= "Vector3" then
		local ok, bbCF = pcall(function() return m:GetBoundingBox() end)
		if not ok then return end
		origin = bbCF.Position
	end
	local entry: CloudEntry = {
		x = origin.X,
		y = origin.Y,
		z = origin.Z,
		speed = (m:GetAttribute("DriftSpeed") :: number?) or 1.8,
		bobPhase = (m:GetAttribute("BobPhase") :: number?) or 0,
		bobAmp = (m:GetAttribute("BobAmp") :: number?) or 0.8,
		parts = {},
	}
	local function addPuff(d: Instance)
		if d:IsA("BasePart") then
			table.insert(entry.parts, { part = d, rel = d.Position - origin, rot = d.CFrame - d.Position })
		end
	end
	for _, d in ipairs(m:GetChildren()) do addPuff(d) end
	m.ChildAdded:Connect(addPuff)
	registeredClouds[m] = true
	table.insert(cloudList, entry)
end

local mapFolder = workspace:WaitForChild("Map", 15)
task.spawn(function()
	local skyClouds = mapFolder and mapFolder:WaitForChild("SkyClouds", 15)
	if skyClouds then
		for _, m in ipairs(skyClouds:GetChildren()) do registerCloud(m) end
		skyClouds.ChildAdded:Connect(registerCloud)
	end
end)

-- 2B. Player-Following Sunlit Golden Pollen & Gentle Breeze Petals
local moteAnchor = Instance.new("Part")
moteAnchor.Name = "SunMotesBubble"
moteAnchor.Anchored = true
moteAnchor.CanCollide = false
moteAnchor.CanQuery = false
moteAnchor.CanTouch = false
moteAnchor.Transparency = 1
moteAnchor.Size = Vector3.new(68, 22, 68)
moteAnchor.CFrame = CFrame.new(0, 14, -150)
moteAnchor.Parent = fx

local moteEmitter = Instance.new("ParticleEmitter")
moteEmitter.Name = "GoldenMotes"
moteEmitter.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 184)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 224)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 255, 198)),
})
moteEmitter.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.04),
	NumberSequenceKeypoint.new(0.35, 0.20),
	NumberSequenceKeypoint.new(0.75, 0.14),
	NumberSequenceKeypoint.new(1, 0),
})
moteEmitter.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.25, 0.22),
	NumberSequenceKeypoint.new(0.75, 0.35),
	NumberSequenceKeypoint.new(1, 1),
})
moteEmitter.Lifetime = NumberRange.new(3.5, 6.5)
moteEmitter.Rate = 26
moteEmitter.Speed = NumberRange.new(0.6, 1.8)
moteEmitter.SpreadAngle = Vector2.new(180, 180)
moteEmitter.Acceleration = Vector3.new(0.4, 0.35, -0.3)
moteEmitter.LightEmission = 0.9
moteEmitter.Parent = moteAnchor

local breezeEmitter = Instance.new("ParticleEmitter")
breezeEmitter.Name = "BreezePetals"
breezeEmitter.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 245)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(186, 246, 148)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 232, 168)),
})
breezeEmitter.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.26),
	NumberSequenceKeypoint.new(0.5, 0.34),
	NumberSequenceKeypoint.new(1, 0.12),
})
breezeEmitter.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.8),
	NumberSequenceKeypoint.new(0.2, 0.15),
	NumberSequenceKeypoint.new(0.85, 0.25),
	NumberSequenceKeypoint.new(1, 1),
})
breezeEmitter.Lifetime = NumberRange.new(5.0, 9.0)
breezeEmitter.Rate = 10
breezeEmitter.Speed = NumberRange.new(2.2, 4.5)
breezeEmitter.EmissionDirection = Enum.NormalId.Right
breezeEmitter.SpreadAngle = Vector2.new(25, 20)
breezeEmitter.Acceleration = Vector3.new(1.2, -0.75, -0.4)
breezeEmitter.RotSpeed = NumberRange.new(-90, 90)
breezeEmitter.Rotation = NumberRange.new(0, 360)
breezeEmitter.Parent = moteAnchor

-- 2C. Ultra-Soft Slanted God-Ray Sunbeams
for i, gr in ipairs({
	{ pos = Vector3.new(0.5, 0, -172),   w0 = 6,  w1 = 18, col = Color3.fromRGB(255, 244, 198) },
	{ pos = Vector3.new(-56, 0, -304),   w0 = 7,  w1 = 20, col = Color3.fromRGB(214, 255, 236) },
	{ pos = Vector3.new(55, 0, -308),    w0 = 6,  w1 = 18, col = Color3.fromRGB(168, 255, 224) },
	{ pos = Vector3.new(0.5, 0, -430.5), w0 = 10, w1 = 28, col = Color3.fromRGB(255, 242, 194) },
	{ pos = Vector3.new(-56, 0, -555),   w0 = 7,  w1 = 20, col = Color3.fromRGB(196, 255, 234) },
	{ pos = Vector3.new(56, 0, -560),    w0 = 6,  w1 = 18, col = Color3.fromRGB(255, 238, 188) },
}) do
	local holder = Instance.new("Part")
	holder.Name = "GodRay_" .. i
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1, 1, 1)
	holder.CFrame = CFrame.new(gr.pos)
	holder.Parent = fx

	local a0 = Instance.new("Attachment", holder)
	a0.Position = Vector3.new(-28, 72, 18)
	local a1 = Instance.new("Attachment", holder)
	a1.Position = Vector3.new(0, -1, 0)

	local beam = Instance.new("Beam", holder)
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Color = ColorSequence.new(gr.col)
	beam.Width0 = gr.w0
	beam.Width1 = gr.w1
	beam.FaceCamera = true
	beam.LightEmission = 0.85
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.0),
		NumberSequenceKeypoint.new(0.28, 0.945),
		NumberSequenceKeypoint.new(0.70, 0.935),
		NumberSequenceKeypoint.new(1, 1.0),
	})
end

-- 2D. Animated 3D Wing-Flapping Meadow Butterflies (10) & High-Altitude Soaring Birds (6)
local butterflies = {}
for i, sp in ipairs({
	{ center = Vector3.new(-14, 5.2, -162), rx = 12, rz = 9,  speed = 0.65, phase = 0.0, col = Color3.fromRGB(255, 218, 62) },
	{ center = Vector3.new( 18, 4.8, -168), rx = 11, rz = 8,  speed = 0.72, phase = 2.1, col = Color3.fromRGB(108, 224, 255) },
	{ center = Vector3.new(-54, 4.2, -302), rx = 10, rz = 10, speed = 0.78, phase = 1.2, col = Color3.fromRGB(255, 138, 198) },
	{ center = Vector3.new(-48, 5.6, -310), rx = 8,  rz = 12, speed = 0.62, phase = 3.8, col = Color3.fromRGB(132, 255, 196) },
	{ center = Vector3.new( 48, 5.4, -306), rx = 11, rz = 9,  speed = 0.68, phase = 4.5, col = Color3.fromRGB(255, 232, 96) },
	{ center = Vector3.new(  0, 5.0,  -28), rx = 18, rz = 16, speed = 0.55, phase = 0.9, col = Color3.fromRGB(255, 168, 88) },
	{ center = Vector3.new(-24, 5.2, -242), rx = 14, rz = 11, speed = 0.70, phase = 2.9, col = Color3.fromRGB(142, 236, 255) },
	{ center = Vector3.new( 26, 4.9, -248), rx = 13, rz = 10, speed = 0.64, phase = 5.2, col = Color3.fromRGB(255, 148, 186) },
	{ center = Vector3.new(-46, 5.4, -552), rx = 12, rz = 11, speed = 0.68, phase = 1.7, col = Color3.fromRGB(122, 255, 218) },
	{ center = Vector3.new( 44, 5.1, -558), rx = 12, rz = 10, speed = 0.66, phase = 4.1, col = Color3.fromRGB(255, 214, 96) },
}) do
	local bm = Instance.new("Model")
	bm.Name = "Butterfly_" .. i
	local body = Instance.new("Part", bm)
	body.Anchored = true; body.CanCollide = false; body.CanQuery = false; body.CanTouch = false; body.CastShadow = false
	body.Size = Vector3.new(0.18, 0.18, 0.58)
	body.Color = Color3.fromRGB(48, 34, 28)
	body.Material = Enum.Material.SmoothPlastic
	local function mkWing(): Part
		local w = Instance.new("Part", bm)
		w.Anchored = true; w.CanCollide = false; w.CanQuery = false; w.CanTouch = false; w.CastShadow = false
		w.Size = Vector3.new(0.68, 0.06, 0.58)
		w.Color = sp.col
		w.Material = Enum.Material.Neon
		w.Transparency = 0.08
		return w
	end
	local wl, wr = mkWing(), mkWing()
	bm.Parent = fx
	table.insert(butterflies, { body = body, wl = wl, wr = wr, spec = sp })
end

local birds = {}
for i, sp in ipairs({
	{ center = Vector3.new(-15, 68, -260), r = 68, speed = 0.22, phase = 0.0, alt = 6 },
	{ center = Vector3.new( 15, 74, -410), r = 74, speed = 0.19, phase = 1.8, alt = 5 },
	{ center = Vector3.new(  0, 62, -110), r = 64, speed = 0.24, phase = 3.2, alt = 4 },
	{ center = Vector3.new(-25, 80, -560), r = 82, speed = 0.17, phase = 4.6, alt = 7 },
	{ center = Vector3.new( 20, 66, -340), r = 56, speed = 0.26, phase = 5.4, alt = 5 },
	{ center = Vector3.new( 10, 76, -630), r = 72, speed = 0.20, phase = 2.7, alt = 6 },
}) do
	local m = Instance.new("Model")
	m.Name = "SkyBird_" .. i
	local body = Instance.new("Part", m)
	body.Anchored = true; body.CanCollide = false; body.CanQuery = false; body.CanTouch = false; body.CastShadow = false
	body.Size = Vector3.new(0.6, 0.45, 2.2)
	body.Color = Color3.fromRGB(248, 250, 255)
	body.Material = Enum.Material.SmoothPlastic
	local function mkWing(): Part
		local w = Instance.new("Part", m)
		w.Anchored = true; w.CanCollide = false; w.CanQuery = false; w.CanTouch = false; w.CastShadow = false
		w.Size = Vector3.new(2.4, 0.14, 0.9)
		w.Color = Color3.fromRGB(236, 242, 252)
		w.Material = Enum.Material.SmoothPlastic
		return w
	end
	local wl, wr = mkWing(), mkWing()
	m.Parent = fx
	table.insert(birds, { body = body, wl = wl, wr = wr, spec = sp })
end

-- 2E. Streaming-safe Brazier Embers + AncientEmeraldShrine Crystal Animation
local shrineAnimParts = {}
local shrineSeen: { [Instance]: boolean } = {}
local brazierSeen: { [string]: boolean } = {}

local function attachBrazier(br: Instance)
	if not br:IsA("Model") or brazierSeen[br.Name] then return end
	if br.Name ~= "EntranceBrazier_1" and br.Name ~= "EntranceBrazier_2" then return end
	brazierSeen[br.Name] = true
	local ok, cf = pcall(function() return br:GetBoundingBox() end)
	if not ok then return end
	local ep = Instance.new("Part", fx)
	ep.Name = "BrazierEmbers_" .. br.Name
	ep.Anchored = true; ep.CanCollide = false; ep.CanQuery = false; ep.CanTouch = false; ep.Transparency = 1
	ep.Size = Vector3.new(1.8, 0.5, 1.8)
	ep.CFrame = CFrame.new(cf.Position + Vector3.new(0, 2.2, 0))
	local em = Instance.new("ParticleEmitter", ep)
	em.Color = ColorSequence.new(Color3.fromRGB(255, 224, 96), Color3.fromRGB(255, 92, 28))
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.24), NumberSequenceKeypoint.new(1, 0.04) })
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	em.Lifetime = NumberRange.new(1.2, 2.4)
	em.Rate = 16
	em.Speed = NumberRange.new(2.2, 4.8)
	em.SpreadAngle = Vector2.new(26, 26)
	em.Acceleration = Vector3.new(0, 1.8, 0)
	em.LightEmission = 1
end

local function attachShrinePart(ch: Instance)
	if not ch:IsA("BasePart") or shrineSeen[ch] then return end
	if ch.Name:match("^FloatingCrystal") or ch.Name == "OrbitShard" then
		shrineSeen[ch] = true
		table.insert(shrineAnimParts, { part = ch, baseCF = ch.CFrame, isOrbit = (ch.Name == "OrbitShard") })
	end
end

task.spawn(function()
	local fd = mapFolder and mapFolder:WaitForChild("ForestDecor", 15)
	if not fd then return end
	task.spawn(function()
		local enc = fd:WaitForChild("ForestBossEnclosure", 15)
		if enc then
			for _, ch in ipairs(enc:GetChildren()) do attachBrazier(ch) end
			enc.ChildAdded:Connect(attachBrazier)
		end
	end)
	task.spawn(function()
		local lw = fd:WaitForChild("ForestLivingWorld", 15)
		local shrine = lw and lw:WaitForChild("AncientEmeraldShrine", 15)
		if shrine then
			for _, ch in ipairs(shrine:GetChildren()) do attachShrinePart(ch) end
			shrine.ChildAdded:Connect(attachShrinePart)
		end
	end)
end)

-- ============================================================
-- 3. MAIN RENDER LOOP
-- ============================================================
local forestBlend = 0.0
applyZoneLighting(0)

local t0 = os.clock()
RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock() - t0

	-- Focus point tracks player HRP (falls back to Camera)
	local cam = workspace.CurrentCamera
	local focusPos = cam and cam.CFrame.Position or Vector3.new(0, 10, -150)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then focusPos = hrp.Position end
	moteAnchor.CFrame = CFrame.new(focusPos.X, math.max(12, focusPos.Y + 8), focusPos.Z)

	-- Smooth Lobby <-> Forest ambient color transition
	local targetBlend = if focusPos.Z < FOREST_ENTRY_Z then 1.0 else 0.0
	if math.abs(forestBlend - targetBlend) > 0.002 then
		forestBlend += (targetBlend - forestBlend) * math.min(1, dt * 1.8)
		applyZoneLighting(forestBlend)
	end

	-- Gentle breeze drift on permanent SkyClouds
	for _, cl in ipairs(cloudList) do
		cl.x += cl.speed * dt
		if cl.x > 400 then cl.x = -400 end
		local by = cl.y + math.sin(t * 0.38 + cl.bobPhase) * cl.bobAmp
		local basePos = Vector3.new(cl.x, by, cl.z)
		for _, pp in ipairs(cl.parts) do
			pp.part.CFrame = CFrame.new(basePos + pp.rel) * pp.rot
		end
	end

	-- Animated 3D Butterflies
	for _, bf in ipairs(butterflies) do
		local sp = bf.spec
		local a = t * sp.speed + sp.phase
		local x = sp.center.X + math.sin(a) * sp.rx
		local z = sp.center.Z + math.sin(a * 2) * sp.rz * 0.55
		local y = sp.center.Y + math.sin(a * 3.1) * 1.15
		local cf = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x + math.cos(a) * sp.rx * sp.speed, y, z + math.cos(a * 2) * sp.rz * 1.1 * sp.speed))
		local flap = math.sin(t * 14 + sp.phase * 4) * 0.78
		bf.body.CFrame = cf
		bf.wl.CFrame = cf * CFrame.new(-0.34, 0.04, 0) * CFrame.Angles(0, 0, -flap)
		bf.wr.CFrame = cf * CFrame.new( 0.34, 0.04, 0) * CFrame.Angles(0, 0,  flap)
	end

	-- Animated Soaring Sky Birds
	for _, bd in ipairs(birds) do
		local sp = bd.spec
		local a = t * sp.speed + sp.phase
		local x = sp.center.X + math.cos(a) * sp.r
		local z = sp.center.Z + math.sin(a) * sp.r
		local y = sp.center.Y + math.sin(a * 2) * sp.alt
		local cf = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x - math.sin(a) * sp.r, y, z + math.cos(a) * sp.r))
		local flap = math.sin(t * 4.2 + sp.phase * 3) * 0.34
		bd.body.CFrame = cf
		bd.wl.CFrame = cf * CFrame.new(-1.35, 0.05, 0) * CFrame.Angles(0, 0, -flap)
		bd.wr.CFrame = cf * CFrame.new( 1.35, 0.05, 0) * CFrame.Angles(0, 0,  flap)
	end

	-- AncientEmeraldShrine floating crystal bob & golden ring orbit
	for i, item in ipairs(shrineAnimParts) do
		local bob = math.sin(t * 1.9 + i * 0.9) * 0.48
		local spinSpeed = if item.isOrbit then (if i % 2 == 0 then 1.1 else -1.1) else 0.55
		if item.part.Parent then item.part.CFrame = (item.baseCF + Vector3.new(0, bob, 0)) * CFrame.Angles(0, t * spinSpeed, 0) end
	end
end)

