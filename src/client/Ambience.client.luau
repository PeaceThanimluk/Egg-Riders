--!strict
-- WorldAmbience: Client-side 6-Zone Dynamic Atmosphere Engine (Lobby <-> Forest <-> Desert <-> Jungle <-> Snow <-> Sakura)!
-- Features:
--   * Smooth per-zone Lighting, Atmosphere Haze, SunRays, Bloom & ColorCorrection transitions
--   * Stage 01 Forest: sunlit golden pollen, gentle green breeze petals, meadow butterflies, emerald shrine crystals
--   * Stage 02 Desert: warm Saharan amber lighting, light breathing sandstorm veil & blowing sand grains,
--     mini ground-hugging dust devils, golden desert god-rays, soaring desert hawks & animated Sanctuary crystals!
--   * Stage 03 Jungle: dense shaded rainforest canopy, dim smoky-sage mist, subtle emerald-green cast, drifting fog, fireflies & tropical macaws!
--   * Stage 04 Snow: Aurora Twilight Nordic atmosphere paired with SnowDecor.SnowAmbienceVFX snowfall & aurora ribbons!
--   * Stage 05 Sakura: Warm golden-pink spring sunset paired with SakuraDecor.SakuraAmbienceVFX drifting cherry blossom petals!

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local FOREST_ENTRY_Z = -188.5
local DESERT_ENTRY_Z = -660.0
local JUNGLE_ENTRY_Z = -984.0
local SNOW_ENTRY_Z   = -1308.0
local SAKURA_ENTRY_Z = -1644.5
local SAKURA_EXIT_Z  = -1968.5

-- ============================================================
-- 1. LIGHTING & POST-PROCESSING REFERENCES + 5 ZONE PRESETS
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

type ZonePreset = {
	ClockTime: number, Brightness: number, ExposureCompensation: number,
	Ambient: Color3, OutdoorAmbient: Color3,
	ColorShift_Top: Color3, ColorShift_Bottom: Color3,
	ShadowSoftness: number, GeographicLatitude: number,
	AtmDensity: number, AtmOffset: number, AtmColor: Color3,
	AtmDecay: Color3, AtmGlare: number, AtmHaze: number,
	SunIntensity: number, SunSpread: number,
	BloomIntensity: number, BloomSize: number, BloomThreshold: number,
	CCBright: number, CCContrast: number, CCSat: number, CCTint: Color3,
	DofFar: number, DofFocus: number, DofRadius: number,
}

local presetLobby: ZonePreset = {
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

local presetForest: ZonePreset = {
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

-- Warm Golden Sahara Desert + Light Dusty Horizon Haze (distinct from Forest, crisp combat visibility!)
local presetDesert: ZonePreset = {
	ClockTime = 16.35, Brightness = 2.94, ExposureCompensation = 0.07,
	Ambient = Color3.fromRGB(128, 108, 84), OutdoorAmbient = Color3.fromRGB(168, 140, 106),
	ColorShift_Top = Color3.fromRGB(255, 222, 152), ColorShift_Bottom = Color3.fromRGB(146, 104, 62),
	ShadowSoftness = 0.28, GeographicLatitude = 28,
	AtmDensity = 0.30, AtmOffset = 0.16, AtmColor = Color3.fromRGB(244, 214, 156),
	AtmDecay = Color3.fromRGB(210, 154, 88), AtmGlare = 0.56, AtmHaze = 2.15,
	SunIntensity = 0.20, SunSpread = 0.82,
	BloomIntensity = 0.30, BloomSize = 24, BloomThreshold = 1.44,
	CCBright = 0.02, CCContrast = 0.11, CCSat = 0.24, CCTint = Color3.fromRGB(255, 244, 216),
	DofFar = 0.14, DofFocus = 64, DofRadius = 108,
}


-- Dense Shaded Ancient Rainforest Canopy (balanced dim canopy shade, misty smoky-sage haze, subtle greenish cast!)
local presetJungle: ZonePreset = {
	ClockTime = 16.25, Brightness = 1.92, ExposureCompensation = -0.04,
	Ambient = Color3.fromRGB(64, 80, 66), OutdoorAmbient = Color3.fromRGB(88, 108, 90),
	ColorShift_Top = Color3.fromRGB(214, 232, 204), ColorShift_Bottom = Color3.fromRGB(48, 66, 52),
	ShadowSoftness = 0.62, GeographicLatitude = 24,
	AtmDensity = 0.44, AtmOffset = 0.08, AtmColor = Color3.fromRGB(164, 182, 160),
	AtmDecay = Color3.fromRGB(98, 118, 96), AtmGlare = 0.14, AtmHaze = 5.60,
	SunIntensity = 0.10, SunSpread = 0.90,
	BloomIntensity = 0.36, BloomSize = 25, BloomThreshold = 1.28,
	CCBright = -0.01, CCContrast = 0.10, CCSat = 0.02, CCTint = Color3.fromRGB(238, 248, 236),
	DofFar = 0.20, DofFocus = 56, DofRadius = 88,
}

-- Nordic Viking Snow Outpost (Soft Aurora Twilight — smooth creamy snow fill, zero harsh light rings, vivid sky aurora!)
local presetSnow: ZonePreset = {
	ClockTime = 18.02, Brightness = 1.72, ExposureCompensation = -0.05,
	Ambient = Color3.fromRGB(108, 126, 158), OutdoorAmbient = Color3.fromRGB(134, 154, 188),
	ColorShift_Top = Color3.fromRGB(182, 220, 255), ColorShift_Bottom = Color3.fromRGB(84, 102, 136),
	ShadowSoftness = 0.78, GeographicLatitude = 62,
	AtmDensity = 0.34, AtmOffset = 0.16, AtmColor = Color3.fromRGB(118, 154, 206),
	AtmDecay = Color3.fromRGB(40, 62, 110), AtmGlare = 0.10, AtmHaze = 3.20,
	SunIntensity = 0.05, SunSpread = 0.85,
	BloomIntensity = 0.20, BloomSize = 32, BloomThreshold = 1.72,
	CCBright = 0.00, CCContrast = 0.04, CCSat = 0.06, CCTint = Color3.fromRGB(236, 243, 255),
	DofFar = 0.14, DofFocus = 68, DofRadius = 104,
}

-- Stage 05 Sakura Shrine & Bamboo Valley (Warm Golden-Pink Spring Sunset — silky warm light, zero lantern hot spots!)
local presetSakura: ZonePreset = {
	ClockTime = 17.15, Brightness = 2.45, ExposureCompensation = 0.00,
	Ambient = Color3.fromRGB(132, 114, 128), OutdoorAmbient = Color3.fromRGB(168, 142, 152),
	ColorShift_Top = Color3.fromRGB(255, 214, 186), ColorShift_Bottom = Color3.fromRGB(138, 108, 134),
	ShadowSoftness = 0.62, GeographicLatitude = 35,
	AtmDensity = 0.28, AtmOffset = 0.18, AtmColor = Color3.fromRGB(255, 206, 198),
	AtmDecay = Color3.fromRGB(218, 144, 166), AtmGlare = 0.42, AtmHaze = 2.10,
	SunIntensity = 0.14, SunSpread = 0.80,
	BloomIntensity = 0.22, BloomSize = 28, BloomThreshold = 1.66,
	CCBright = 0.01, CCContrast = 0.05, CCSat = 0.14, CCTint = Color3.fromRGB(255, 240, 244),
	DofFar = 0.13, DofFocus = 68, DofRadius = 108,
}

local function lerpNum(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function blendPreset(a: ZonePreset, b: ZonePreset, t: number): ZonePreset
	if t <= 0.001 then return a end
	if t >= 0.999 then return b end
	return {
		ClockTime = lerpNum(a.ClockTime, b.ClockTime, t),
		Brightness = lerpNum(a.Brightness, b.Brightness, t),
		ExposureCompensation = lerpNum(a.ExposureCompensation, b.ExposureCompensation, t),
		Ambient = a.Ambient:Lerp(b.Ambient, t),
		OutdoorAmbient = a.OutdoorAmbient:Lerp(b.OutdoorAmbient, t),
		ColorShift_Top = a.ColorShift_Top:Lerp(b.ColorShift_Top, t),
		ColorShift_Bottom = a.ColorShift_Bottom:Lerp(b.ColorShift_Bottom, t),
		ShadowSoftness = lerpNum(a.ShadowSoftness, b.ShadowSoftness, t),
		GeographicLatitude = lerpNum(a.GeographicLatitude, b.GeographicLatitude, t),
		AtmDensity = lerpNum(a.AtmDensity, b.AtmDensity, t),
		AtmOffset = lerpNum(a.AtmOffset, b.AtmOffset, t),
		AtmColor = a.AtmColor:Lerp(b.AtmColor, t),
		AtmDecay = a.AtmDecay:Lerp(b.AtmDecay, t),
		AtmGlare = lerpNum(a.AtmGlare, b.AtmGlare, t),
		AtmHaze = lerpNum(a.AtmHaze, b.AtmHaze, t),
		SunIntensity = lerpNum(a.SunIntensity, b.SunIntensity, t),
		SunSpread = lerpNum(a.SunSpread, b.SunSpread, t),
		BloomIntensity = lerpNum(a.BloomIntensity, b.BloomIntensity, t),
		BloomSize = lerpNum(a.BloomSize, b.BloomSize, t),
		BloomThreshold = lerpNum(a.BloomThreshold, b.BloomThreshold, t),
		CCBright = lerpNum(a.CCBright, b.CCBright, t),
		CCContrast = lerpNum(a.CCContrast, b.CCContrast, t),
		CCSat = lerpNum(a.CCSat, b.CCSat, t),
		CCTint = a.CCTint:Lerp(b.CCTint, t),
		DofFar = lerpNum(a.DofFar, b.DofFar, t),
		DofFocus = lerpNum(a.DofFocus, b.DofFocus, t),
		DofRadius = lerpNum(a.DofRadius, b.DofRadius, t),
	}
end

local function applyZoneLighting(forestT: number, desertT: number, jungleT: number, snowT: number, sakuraT: number)
	local base = blendPreset(presetLobby, presetForest, forestT)
	local withDesert = blendPreset(base, presetDesert, desertT)
	local withJungle = blendPreset(withDesert, presetJungle, jungleT)
	local withSnow = blendPreset(withJungle, presetSnow, snowT)
	local p = blendPreset(withSnow, presetSakura, sakuraT)

	Lighting.ClockTime = p.ClockTime
	Lighting.Brightness = p.Brightness
	Lighting.ExposureCompensation = p.ExposureCompensation
	Lighting.Ambient = p.Ambient
	Lighting.OutdoorAmbient = p.OutdoorAmbient
	Lighting.ColorShift_Top = p.ColorShift_Top
	Lighting.ColorShift_Bottom = p.ColorShift_Bottom
	Lighting.ShadowSoftness = p.ShadowSoftness
	Lighting.GeographicLatitude = p.GeographicLatitude

	atm.Density = p.AtmDensity
	atm.Offset = p.AtmOffset
	atm.Color = p.AtmColor
	atm.Decay = p.AtmDecay
	atm.Glare = p.AtmGlare
	atm.Haze = p.AtmHaze

	sun.Enabled = true
	sun.Intensity = p.SunIntensity
	sun.Spread = p.SunSpread

	bloom.Enabled = true
	bloom.Intensity = p.BloomIntensity
	bloom.Size = p.BloomSize
	bloom.Threshold = p.BloomThreshold

	if cc then
		cc.Enabled = true
		cc.Brightness = p.CCBright
		cc.Contrast = p.CCContrast
		cc.Saturation = p.CCSat
		cc.TintColor = p.CCTint
	end

	dof.Enabled = true
	dof.FarIntensity = p.DofFar
	dof.FocusDistance = p.DofFocus
	dof.InFocusRadius = p.DofRadius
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

-- 2B. Player-Following Forest Pollen/Petals + Stage 02 Desert Light Sandstorm Bubble!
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

-- Player-Following Light Desert Sandstorm Veil & Windblown Sand Grains (active ONLY in Stage 2 Desert!)
local sandstormAnchor = Instance.new("Part")
sandstormAnchor.Name = "DesertSandstormBubble"
sandstormAnchor.Anchored = true
sandstormAnchor.CanCollide = false
sandstormAnchor.CanQuery = false
sandstormAnchor.CanTouch = false
sandstormAnchor.Transparency = 1
sandstormAnchor.Size = Vector3.new(86, 24, 86)
sandstormAnchor.CFrame = CFrame.new(0.5, 11, -834.5)
sandstormAnchor.Parent = fx

local desertSandGrains = Instance.new("ParticleEmitter")
desertSandGrains.Name = "SandstormGrains"
desertSandGrains.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 234, 168)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(238, 198, 122)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(204, 156, 86)),
})
desertSandGrains.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.08),
	NumberSequenceKeypoint.new(0.35, 0.22),
	NumberSequenceKeypoint.new(0.8, 0.14),
	NumberSequenceKeypoint.new(1, 0.04),
})
desertSandGrains.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.92),
	NumberSequenceKeypoint.new(0.2, 0.28),
	NumberSequenceKeypoint.new(0.8, 0.42),
	NumberSequenceKeypoint.new(1, 1.0),
})
desertSandGrains.Lifetime = NumberRange.new(1.4, 2.8)
desertSandGrains.Rate = 0
desertSandGrains.Speed = NumberRange.new(18, 30)
desertSandGrains.EmissionDirection = Enum.NormalId.Right
desertSandGrains.SpreadAngle = Vector2.new(16, 10)
desertSandGrains.Acceleration = Vector3.new(10.0, -2.0, 3.6)
desertSandGrains.LightEmission = 0.25
desertSandGrains.Parent = sandstormAnchor

local desertSandVeil = Instance.new("ParticleEmitter")
desertSandVeil.Name = "SandstormVeil"
desertSandVeil.Texture = "rbxasset://textures/particles/smoke_main.dds"
desertSandVeil.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(244, 214, 152)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(228, 188, 122)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(208, 164, 102)),
})
desertSandVeil.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 10.0),
	NumberSequenceKeypoint.new(0.5, 18.0),
	NumberSequenceKeypoint.new(1, 23.0),
})
desertSandVeil.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1.0),
	NumberSequenceKeypoint.new(0.28, 0.85),
	NumberSequenceKeypoint.new(0.72, 0.88),
	NumberSequenceKeypoint.new(1, 1.0),
})
desertSandVeil.Lifetime = NumberRange.new(2.6, 4.4)
desertSandVeil.Rate = 0
desertSandVeil.Speed = NumberRange.new(14, 22)
desertSandVeil.EmissionDirection = Enum.NormalId.Right
desertSandVeil.SpreadAngle = Vector2.new(12, 6)
desertSandVeil.Acceleration = Vector3.new(6.0, -0.45, 2.2)
desertSandVeil.RotSpeed = NumberRange.new(-28, 28)
desertSandVeil.Rotation = NumberRange.new(0, 360)
desertSandVeil.Parent = sandstormAnchor

local desertGoldDust = Instance.new("ParticleEmitter")
desertGoldDust.Name = "DesertGoldDust"
desertGoldDust.Color = ColorSequence.new(Color3.fromRGB(255, 242, 160), Color3.fromRGB(255, 198, 72))
desertGoldDust.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.04),
	NumberSequenceKeypoint.new(0.4, 0.18),
	NumberSequenceKeypoint.new(1, 0),
})
desertGoldDust.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0.25),
	NumberSequenceKeypoint.new(1, 1),
})
desertGoldDust.Lifetime = NumberRange.new(2.2, 4.2)
desertGoldDust.Rate = 0
desertGoldDust.Speed = NumberRange.new(4, 10)
desertGoldDust.EmissionDirection = Enum.NormalId.Right
desertGoldDust.SpreadAngle = Vector2.new(45, 35)
desertGoldDust.Acceleration = Vector3.new(4.0, 0.6, 1.4)
desertGoldDust.LightEmission = 0.9
desertGoldDust.Parent = sandstormAnchor

-- Player-Following Dense Jungle Mist & Soft Bioluminescent Spores (active ONLY in Stage 3 Jungle!)
local jungleMistAnchor = Instance.new("Part")
jungleMistAnchor.Name = "JungleMistBubble"
jungleMistAnchor.Anchored = true
jungleMistAnchor.CanCollide = false
jungleMistAnchor.CanQuery = false
jungleMistAnchor.CanTouch = false
jungleMistAnchor.Transparency = 1
jungleMistAnchor.Size = Vector3.new(78, 20, 78)
jungleMistAnchor.CFrame = CFrame.new(0.5, 10, -1158.5)
jungleMistAnchor.Parent = fx

local jungleMistVeil = Instance.new("ParticleEmitter")
jungleMistVeil.Name = "JungleMistVeil"
jungleMistVeil.Texture = "rbxasset://textures/particles/smoke_main.dds"
jungleMistVeil.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(132, 158, 130)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(104, 132, 106)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(76, 104, 84)),
})
jungleMistVeil.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 12.0),
	NumberSequenceKeypoint.new(0.5, 20.0),
	NumberSequenceKeypoint.new(1, 26.0),
})
jungleMistVeil.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1.0),
	NumberSequenceKeypoint.new(0.30, 0.85),
	NumberSequenceKeypoint.new(0.72, 0.88),
	NumberSequenceKeypoint.new(1, 1.0),
})
jungleMistVeil.Lifetime = NumberRange.new(4.5, 7.5)
jungleMistVeil.Rate = 0
jungleMistVeil.Speed = NumberRange.new(1.4, 3.2)
jungleMistVeil.SpreadAngle = Vector2.new(180, 25)
jungleMistVeil.Acceleration = Vector3.new(0.6, 0.12, -0.35)
jungleMistVeil.RotSpeed = NumberRange.new(-12, 12)
jungleMistVeil.Rotation = NumberRange.new(0, 360)
jungleMistVeil.Parent = jungleMistAnchor

local jungleSpores = Instance.new("ParticleEmitter")
jungleSpores.Name = "JungleSpores"
jungleSpores.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(206, 255, 146)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(138, 248, 158)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(92, 224, 152)),
})
jungleSpores.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.04),
	NumberSequenceKeypoint.new(0.4, 0.18),
	NumberSequenceKeypoint.new(0.8, 0.12),
	NumberSequenceKeypoint.new(1, 0),
})
jungleSpores.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.28, 0.18),
	NumberSequenceKeypoint.new(0.76, 0.30),
	NumberSequenceKeypoint.new(1, 1),
})
jungleSpores.Lifetime = NumberRange.new(3.2, 6.0)
jungleSpores.Rate = 0
jungleSpores.Speed = NumberRange.new(0.4, 1.4)
jungleSpores.SpreadAngle = Vector2.new(180, 180)
jungleSpores.Acceleration = Vector3.new(0.25, 0.32, -0.2)
jungleSpores.LightEmission = 0.95
jungleSpores.Parent = jungleMistAnchor

-- 3 Subtle Swirling Ground-Hugging Mini Desert Dust Devils (along outer valley margins, clear of road & boss ring!)
local dustDevils = {}
for i, ddSpec in ipairs({
	{ center = Vector3.new(-34, 0.8, -704), rx = 5.5, rz = 4.5, speed = 0.36, phase = 0.0 },
	{ center = Vector3.new( 36, 0.8, -798), rx = 5.0, rz = 6.0, speed = 0.32, phase = 2.1 },
	{ center = Vector3.new(-28, 0.8, -888), rx = 5.5, rz = 5.0, speed = 0.38, phase = 4.2 },
}) do
	local p = Instance.new("Part")
	p.Name = "DesertDustDevil_" .. i
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(2.4, 1.0, 2.4)
	p.CFrame = CFrame.new(ddSpec.center)
	p.Parent = fx

	local swirl = Instance.new("ParticleEmitter", p)
	swirl.Texture = "rbxasset://textures/particles/smoke_main.dds"
	swirl.Color = ColorSequence.new(Color3.fromRGB(238, 204, 140), Color3.fromRGB(214, 174, 108))
	swirl.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.6),
		NumberSequenceKeypoint.new(0.45, 3.8),
		NumberSequenceKeypoint.new(1, 5.8),
	})
	swirl.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92),
		NumberSequenceKeypoint.new(0.35, 0.78),
		NumberSequenceKeypoint.new(0.8, 0.86),
		NumberSequenceKeypoint.new(1, 1.0),
	})
	swirl.Lifetime = NumberRange.new(1.2, 2.0)
	swirl.Rate = 8
	swirl.Speed = NumberRange.new(5.5, 9.0)
	swirl.EmissionDirection = Enum.NormalId.Top
	swirl.SpreadAngle = Vector2.new(18, 18)
	swirl.RotSpeed = NumberRange.new(180, 280)
	swirl.Rotation = NumberRange.new(0, 360)
	swirl.Acceleration = Vector3.new(2.0, 2.2, 0.8)

	table.insert(dustDevils, { part = p, spec = ddSpec })
end

-- 2C. Ultra-Soft Slanted God-Ray Sunbeams (Stage 01 Forest + Stage 02 Desert!)
for i, gr in ipairs({
	-- Stage 01 Forest
	{ pos = Vector3.new(0.5, 0, -172),   w0 = 6,  w1 = 18, col = Color3.fromRGB(255, 244, 198) },
	{ pos = Vector3.new(-56, 0, -304),   w0 = 7,  w1 = 20, col = Color3.fromRGB(214, 255, 236) },
	{ pos = Vector3.new(55, 0, -308),    w0 = 6,  w1 = 18, col = Color3.fromRGB(168, 255, 224) },
	{ pos = Vector3.new(0.5, 0, -430.5), w0 = 10, w1 = 28, col = Color3.fromRGB(255, 242, 194) },
	{ pos = Vector3.new(-56, 0, -555),   w0 = 7,  w1 = 20, col = Color3.fromRGB(196, 255, 234) },
	{ pos = Vector3.new(56, 0, -560),    w0 = 6,  w1 = 18, col = Color3.fromRGB(255, 238, 188) },
	-- Stage 02 Desert (Warm Sahara Golden Sunbeams!)
	{ pos = Vector3.new(-33.5, 0, -751), w0 = 8,  w1 = 22, col = Color3.fromRGB(255, 234, 162) },
	{ pos = Vector3.new(33.2, 0, -751),  w0 = 7,  w1 = 20, col = Color3.fromRGB(186, 255, 246) },
	{ pos = Vector3.new(0.5, 0, -834.5), w0 = 11, w1 = 30, col = Color3.fromRGB(255, 226, 138) },
	{ pos = Vector3.new(30.5, 0, -912),  w0 = 8,  w1 = 24, col = Color3.fromRGB(255, 220, 128) },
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
		NumberSequenceKeypoint.new(0.28, 0.942),
		NumberSequenceKeypoint.new(0.70, 0.932),
		NumberSequenceKeypoint.new(1, 1.0),
	})
end

-- 2D. Animated 3D Wing-Flapping Meadow Butterflies (10) & High-Altitude Soaring Birds / Desert Hawks (10)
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
	-- Stage 03 Jungle Lotus Lagoon & Ancient Temple Tropical Butterflies
	{ center = Vector3.new(-35, 3.8, -1098), rx = 9,  rz = 10, speed = 0.74, phase = 0.6, col = Color3.fromRGB(72, 255, 198) },
	{ center = Vector3.new(-38, 4.6, -1114), rx = 8,  rz = 9,  speed = 0.68, phase = 2.8, col = Color3.fromRGB(255, 132, 206) },
	{ center = Vector3.new( 26, 4.4, -1068), rx = 10, rz = 9,  speed = 0.65, phase = 1.9, col = Color3.fromRGB(255, 232, 82) },
	{ center = Vector3.new( 16, 4.8, -1232), rx = 12, rz = 10, speed = 0.62, phase = 4.7, col = Color3.fromRGB(88, 255, 146) },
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
	-- Stage 01 Forest Sky Birds
	{ center = Vector3.new(-15, 68, -260), r = 68, speed = 0.22, phase = 0.0, alt = 6, bodyCol = Color3.fromRGB(248, 250, 255), wingCol = Color3.fromRGB(236, 242, 252) },
	{ center = Vector3.new( 15, 74, -410), r = 74, speed = 0.19, phase = 1.8, alt = 5, bodyCol = Color3.fromRGB(248, 250, 255), wingCol = Color3.fromRGB(236, 242, 252) },
	{ center = Vector3.new(  0, 62, -110), r = 64, speed = 0.24, phase = 3.2, alt = 4, bodyCol = Color3.fromRGB(248, 250, 255), wingCol = Color3.fromRGB(236, 242, 252) },
	{ center = Vector3.new(-25, 80, -560), r = 82, speed = 0.17, phase = 4.6, alt = 7, bodyCol = Color3.fromRGB(248, 250, 255), wingCol = Color3.fromRGB(236, 242, 252) },
	{ center = Vector3.new( 20, 66, -340), r = 56, speed = 0.26, phase = 5.4, alt = 5, bodyCol = Color3.fromRGB(248, 250, 255), wingCol = Color3.fromRGB(236, 242, 252) },
	{ center = Vector3.new( 10, 76, -630), r = 72, speed = 0.20, phase = 2.7, alt = 6, bodyCol = Color3.fromRGB(248, 250, 255), wingCol = Color3.fromRGB(236, 242, 252) },
	-- Stage 02 Soaring Golden-Brown Desert Hawks circling over Oasis, Arena & Sphinx!
	{ center = Vector3.new(-10, 64, -755), r = 54, speed = 0.23, phase = 0.8, alt = 5, bodyCol = Color3.fromRGB(134, 84, 42), wingCol = Color3.fromRGB(198, 144, 66) },
	{ center = Vector3.new( 12, 72, -835), r = 62, speed = 0.19, phase = 2.6, alt = 6, bodyCol = Color3.fromRGB(118, 72, 34), wingCol = Color3.fromRGB(218, 162, 74) },
	{ center = Vector3.new( 18, 66, -915), r = 52, speed = 0.22, phase = 4.4, alt = 5, bodyCol = Color3.fromRGB(134, 84, 42), wingCol = Color3.fromRGB(198, 144, 66) },
	{ center = Vector3.new(-18, 76, -880), r = 66, speed = 0.18, phase = 5.5, alt = 7, bodyCol = Color3.fromRGB(118, 72, 34), wingCol = Color3.fromRGB(218, 162, 74) },
	-- Stage 03 Soaring Tropical Rainforest Macaws circling high above the Jungle Canopy!
	{ center = Vector3.new(-12, 62, -1065), r = 52, speed = 0.25, phase = 0.4, alt = 5, bodyCol = Color3.fromRGB(228, 52, 42),  wingCol = Color3.fromRGB(42, 168, 242) },
	{ center = Vector3.new( 14, 68, -1158), r = 58, speed = 0.22, phase = 2.1, alt = 6, bodyCol = Color3.fromRGB(36, 198, 92),  wingCol = Color3.fromRGB(255, 214, 52) },
	{ center = Vector3.new(-16, 65, -1238), r = 54, speed = 0.24, phase = 3.9, alt = 5, bodyCol = Color3.fromRGB(242, 164, 34), wingCol = Color3.fromRGB(228, 58, 48) },
	{ center = Vector3.new( 18, 74, -1205), r = 62, speed = 0.20, phase = 5.1, alt = 6, bodyCol = Color3.fromRGB(38, 154, 238), wingCol = Color3.fromRGB(72, 236, 118) },
}) do
	local m = Instance.new("Model")
	m.Name = "SkyBird_" .. i
	local body = Instance.new("Part", m)
	body.Anchored = true; body.CanCollide = false; body.CanQuery = false; body.CanTouch = false; body.CastShadow = false
	body.Size = Vector3.new(0.6, 0.45, 2.2)
	body.Color = sp.bodyCol
	body.Material = Enum.Material.SmoothPlastic
	local function mkWing(): Part
		local w = Instance.new("Part", m)
		w.Anchored = true; w.CanCollide = false; w.CanQuery = false; w.CanTouch = false; w.CastShadow = false
		w.Size = Vector3.new(2.5, 0.14, 0.95)
		w.Color = sp.wingCol
		w.Material = Enum.Material.SmoothPlastic
		return w
	end
	local wl, wr = mkWing(), mkWing()
	m.Parent = fx
	table.insert(birds, { body = body, wl = wl, wr = wr, spec = sp })
end

-- 2E. Streaming-safe Brazier Embers + Forest Shrine & Desert Temple Crystal Animation!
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
	if fd then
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
	end
end)

task.spawn(function()
	local dd = mapFolder and mapFolder:WaitForChild("DesertDecor", 15)
	if dd then
		local temple = dd:WaitForChild("DesertTempleRuins", 15)
		if temple then
			for _, ch in ipairs(temple:GetDescendants()) do attachShrinePart(ch) end
			temple.DescendantAdded:Connect(attachShrinePart)
		end
	end
end)

-- Streaming-safe Stage 04 Snow Aurora Borealis gentle wave & ray shimmer animation!
type AuroraRibbonAnim = { beam: Beam, c0: number, c1: number, amp: number, phase: number }
type AuroraRayAnim = { beam: Beam, w0: number, w1: number, phase: number }
local auroraRibbons: { AuroraRibbonAnim } = {}
local auroraRays: { AuroraRayAnim } = {}
local auroraSeen: { [Instance]: boolean } = {}

local function registerAuroraBeam(inst: Instance)
	if not inst:IsA("Beam") or auroraSeen[inst] then return end
	local bc0 = inst:GetAttribute("BaseCurve0")
	local bc1 = inst:GetAttribute("BaseCurve1")
	if type(bc0) == "number" and type(bc1) == "number" then
		auroraSeen[inst] = true
		table.insert(auroraRibbons, {
			beam = inst,
			c0 = bc0,
			c1 = bc1,
			amp = (inst:GetAttribute("SwayAmp") :: number?) or 14,
			phase = (inst:GetAttribute("SwayPhase") :: number?) or 0,
		})
		return
	end
	local bw0 = inst:GetAttribute("BaseWidth0")
	local bw1 = inst:GetAttribute("BaseWidth1")
	if type(bw0) == "number" and type(bw1) == "number" then
		auroraSeen[inst] = true
		table.insert(auroraRays, {
			beam = inst,
			w0 = bw0,
			w1 = bw1,
			phase = (inst:GetAttribute("RayPhase") :: number?) or 0,
		})
	end
end

task.spawn(function()
	local sd = mapFolder and mapFolder:WaitForChild("SnowDecor", 30)
	if sd then
		local svfx = sd:WaitForChild("SnowAmbienceVFX", 30)
		if svfx then
			for _, d in ipairs(svfx:GetDescendants()) do registerAuroraBeam(d) end
			svfx.DescendantAdded:Connect(registerAuroraBeam)
		end
	end
end)

-- ============================================================
-- 3. MAIN RENDER LOOP
-- ============================================================
local forestBlend = 0.0
local desertBlend = 0.0
local jungleBlend = 0.0
local snowBlend = 0.0
local sakuraBlend = 0.0
applyZoneLighting(0, 0, 0, 0, 0)

local t0 = os.clock()
RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock() - t0

	-- Focus point tracks player HRP (falls back to Camera)
	local cam = workspace.CurrentCamera
	local focusPos = cam and cam.CFrame.Position or Vector3.new(0, 10, -150)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then focusPos = hrp.Position end

	moteAnchor.CFrame = CFrame.new(focusPos.X, math.max(12, focusPos.Y + 8), focusPos.Z)
	sandstormAnchor.CFrame = CFrame.new(focusPos.X - 18, math.max(10, focusPos.Y + 6), focusPos.Z)
	jungleMistAnchor.CFrame = CFrame.new(focusPos.X, math.max(9, focusPos.Y + 5), focusPos.Z)

	-- Smooth 6-Zone transitions: Lobby (> -188.5) <-> Forest <-> Desert <-> Jungle <-> Snow (-1644.5..-1308) <-> Sakura (-1968.5..-1644.5)
	local inForest = (focusPos.Z < FOREST_ENTRY_Z and focusPos.Z >= DESERT_ENTRY_Z)
	local inDesert = (focusPos.Z < DESERT_ENTRY_Z and focusPos.Z >= JUNGLE_ENTRY_Z)
	local inJungle = (focusPos.Z < JUNGLE_ENTRY_Z and focusPos.Z >= SNOW_ENTRY_Z)
	local inSnow   = (focusPos.Z < SNOW_ENTRY_Z and focusPos.Z >= SAKURA_ENTRY_Z)
	local inSakura = (focusPos.Z < SAKURA_ENTRY_Z and focusPos.Z > SAKURA_EXIT_Z)
	local targetForest = if inForest then 1.0 else 0.0
	local targetDesert = if inDesert then 1.0 else 0.0
	local targetJungle = if inJungle then 1.0 else 0.0
	local targetSnow   = if inSnow then 1.0 else 0.0
	local targetSakura = if inSakura then 1.0 else 0.0

	local lightingDirty = false
	if math.abs(forestBlend - targetForest) > 0.002 then
		forestBlend += (targetForest - forestBlend) * math.min(1, dt * 1.8)
		lightingDirty = true
	elseif forestBlend ~= targetForest then
		forestBlend = targetForest
		lightingDirty = true
	end
	if math.abs(desertBlend - targetDesert) > 0.002 then
		desertBlend += (targetDesert - desertBlend) * math.min(1, dt * 1.6)
		lightingDirty = true
	elseif desertBlend ~= targetDesert then
		desertBlend = targetDesert
		lightingDirty = true
	end
	if math.abs(jungleBlend - targetJungle) > 0.002 then
		jungleBlend += (targetJungle - jungleBlend) * math.min(1, dt * 1.6)
		lightingDirty = true
	elseif jungleBlend ~= targetJungle then
		jungleBlend = targetJungle
		lightingDirty = true
	end
	if math.abs(snowBlend - targetSnow) > 0.002 then
		snowBlend += (targetSnow - snowBlend) * math.min(1, dt * 1.6)
		lightingDirty = true
	elseif snowBlend ~= targetSnow then
		snowBlend = targetSnow
		lightingDirty = true
	end
	if math.abs(sakuraBlend - targetSakura) > 0.002 then
		sakuraBlend += (targetSakura - sakuraBlend) * math.min(1, dt * 1.6)
		lightingDirty = true
	elseif sakuraBlend ~= targetSakura then
		sakuraBlend = targetSakura
		lightingDirty = true
	end
	if lightingDirty then
		applyZoneLighting(forestBlend, desertBlend, jungleBlend, snowBlend, sakuraBlend)
	end

	-- Modulate Forest vs Desert vs Jungle vs Snow vs Sakura particle rates smoothly
	-- (Stage 04 Snow & Stage 05 Sakura use permanent SnowAmbienceVFX / SakuraAmbienceVFX directly!)
	local meadowWeight = math.max(0, 1 - desertBlend - jungleBlend - snowBlend - sakuraBlend)
	moteEmitter.Rate = 26 * meadowWeight
	breezeEmitter.Rate = 10 * meadowWeight

	if desertBlend > 0.02 then
		local gust = 0.68 + 0.32 * math.sin(t * 0.44) + 0.12 * math.sin(t * 1.15)
		local strength = desertBlend * gust
		desertSandGrains.Rate = 64 * strength
		desertSandVeil.Rate = 11 * strength
		desertGoldDust.Rate = 16 * desertBlend
	else
		desertSandGrains.Rate = 0
		desertSandVeil.Rate = 0
		desertGoldDust.Rate = 0
	end

	if jungleBlend > 0.02 then
		local mistBreath = 0.80 + 0.20 * math.sin(t * 0.32)
		jungleMistVeil.Rate = 7 * jungleBlend * mistBreath
		jungleSpores.Rate = 18 * jungleBlend
	else
		jungleMistVeil.Rate = 0
		jungleSpores.Rate = 0
	end

	-- Drift mini desert dust devils smoothly in gentle loops
	for _, dv in ipairs(dustDevils) do
		local sp = dv.spec
		local a = t * sp.speed + sp.phase
		dv.part.CFrame = CFrame.new(
			sp.center.X + math.cos(a) * sp.rx,
			sp.center.Y,
			sp.center.Z + math.sin(a * 1.3) * sp.rz
		)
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

	-- Animated Soaring Sky Birds & Desert Hawks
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

	-- Forest Emerald Shrine & Desert Sun-Crystal Sanctuary floating crystal bob & orbit!
	for i, item in ipairs(shrineAnimParts) do
		local bob = math.sin(t * 1.9 + i * 0.9) * 0.48
		local spinSpeed = if item.isOrbit then (if i % 2 == 0 then 1.1 else -1.1) else 0.55
		if item.part.Parent then item.part.CFrame = (item.baseCF + Vector3.new(0, bob, 0)) * CFrame.Angles(0, t * spinSpeed, 0) end
	end

	-- Stage 04 Snow Aurora Borealis gentle undulating ribbon sway & breathing vertical curtain rays!
	if snowBlend > 0.02 then
		for _, r in ipairs(auroraRibbons) do
			if r.beam.Parent then
				local sway = math.sin(t * 0.34 + r.phase) * r.amp
				r.beam.CurveSize0 = r.c0 + sway
				r.beam.CurveSize1 = r.c1 - sway * 0.85
			end
		end
		for _, ray in ipairs(auroraRays) do
			if ray.beam.Parent then
				local breath = 1 + 0.14 * math.sin(t * 0.72 + ray.phase)
				ray.beam.Width0 = ray.w0 * breath
				ray.beam.Width1 = ray.w1 * breath
			end
		end
	end
end)
