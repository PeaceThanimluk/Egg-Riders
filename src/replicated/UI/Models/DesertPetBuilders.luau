--!strict
-- Egg Riders Bespoke Stage 02 Desert Pet Builders (Articulated Roblox Stud-Voxel Edition)
-- Hand-crafted distinct anatomy for all Stage 02 Desert species + Legacy FrostFang:
--   DuneEgg:  SunFox (Rare), SandJackal (Rare), DuneScorpion (Epic)
--   OasisEgg: DawnStag (Epic), OasisCobra (Epic), SunScarab (Legendary)
--   SolarEgg: SolarFalcon (Legendary — winged raptor with 2-segment flapping wings!)
--   Legacy:   FrostFang (Legendary — Stage 2 legacy save companion)
-- Fully compatible with ModelFactory.AnimateRig, ModelFactory.ScaleRig, ModelFactory.Mutate, and RiderPose.

local DesertPetBuilders = {}

export type JointPart = {
	part: BasePart,
	localCF: CFrame,
}

export type Joint = {
	parent: string?,
	pivotOffset: CFrame,
	parts: { JointPart },
}

export type ArticulatedRig = {
	model: Model,
	root: BasePart,
	bodyParts: { JointPart },
	joints: { [string]: Joint },
	baseHipHeight: number,
	groundHipHeight: number?,
	hoverHeight: number?,
	hoverAmp: number?,
	hoverFreq: number?,
	rainbow: { BasePart }?,
	hueTick: number?,
	scale: number,
	isBird: boolean?,
	isWinged: boolean?,
}

local V3 = Vector3.new
local CF = CFrame.new
local function ANG(rx: number, ry: number, rz: number): CFrame
	return CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
end

local function makePart(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material?, studs: boolean?, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.Plastic
	if studs ~= false then
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Studs
		p.FrontSurface = Enum.SurfaceType.Studs
		p.BackSurface = Enum.SurfaceType.Studs
		p.LeftSurface = Enum.SurfaceType.Studs
		p.RightSurface = Enum.SurfaceType.Studs
	else
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.FrontSurface = Enum.SurfaceType.Smooth
		p.BackSurface = Enum.SurfaceType.Smooth
		p.LeftSurface = Enum.SurfaceType.Smooth
		p.RightSurface = Enum.SurfaceType.Smooth
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = true
	p.Transparency = transparency or 0
	p.Parent = parent
	return p
end

type BuilderCtx = {
	rig: ArticulatedRig,
	model: Model,
	s: number,
	body: (name: string, size: Vector3, localCF: CFrame, color: Color3, mat: Enum.Material?, studs: boolean?, tr: number?) -> Part,
	joint: (key: string, pivotPos: Vector3, parentKey: string?) -> Joint,
	part: (j: Joint, name: string, size: Vector3, localCF: CFrame, color: Color3, mat: Enum.Material?, studs: boolean?, tr: number?) -> Part,
	eyes: (j: Joint, x: number, y: number, z: number, sz: number, eyeColor: Color3, isNeon: boolean?, browColor: Color3?, browTiltDeg: number?) -> (),
	aura: (parent: BasePart, kind: string, color: Color3) -> (),
}

local function createCtx(name: string, scale: number, hipHeight: number, isBird: boolean?, hoverHeight: number?, hoverAmp: number?, hoverFreq: number?): BuilderCtx
	local s = scale
	local model = Instance.new("Model")
	model.Name = name

	local root = makePart(model, "Root", V3(0.5, 0.5, 0.5), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false, 1)
	model.PrimaryPart = root

	local extraHover = hoverHeight or 0
	local rig: ArticulatedRig = {
		model = model,
		root = root,
		bodyParts = {},
		joints = {},
		baseHipHeight = (hipHeight + extraHover) * s,
		groundHipHeight = hipHeight * s,
		hoverHeight = extraHover * s,
		hoverAmp = hoverAmp,
		hoverFreq = hoverFreq,
		scale = s,
		isBird = isBird,
		isWinged = extraHover > 0,
	}

	local function scaleCF(c: CFrame): CFrame
		return CF(c.Position * s) * (c - c.Position)
	end

	local ctx: BuilderCtx = {
		rig = rig,
		model = model,
		s = s,
		body = function(pName, size, localCF, color, mat, studs, tr)
			local p = makePart(model, pName, size * s, color, mat, studs, tr)
			table.insert(rig.bodyParts, { part = p, localCF = scaleCF(localCF) })
			return p
		end,
		joint = function(key, pivotPos, parentKey)
			local j: Joint = {
				parent = parentKey,
				pivotOffset = CF(pivotPos * s),
				parts = {},
			}
			rig.joints[key] = j
			return j
		end,
		part = function(j, pName, size, localCF, color, mat, studs, tr)
			local p = makePart(model, pName, size * s, color, mat, studs, tr)
			table.insert(j.parts, { part = p, localCF = scaleCF(localCF) })
			return p
		end,
		eyes = function(j, x, y, z, sz, eyeColor, isNeon, browColor, browTiltDeg)
			for _, side in ipairs({ -1, 1 }) do
				local tag = (side < 0) and "L" or "R"
				if isNeon then
					local sock = makePart(model, "EyeSocket" .. tag, V3(sz * 1.38, sz * 1.12, 0.16) * s, Color3.fromRGB(24, 24, 30), Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = sock, localCF = scaleCF(CF(side * x, y, z + 0.02)) })
					local iris = makePart(model, "Eye" .. tag, V3(sz * 1.05, sz * 0.72, 0.16) * s, eyeColor, Enum.Material.Neon, false)
					table.insert(j.parts, { part = iris, localCF = scaleCF(CF(side * x, y - sz * 0.05, z - 0.04)) })
					local glint = makePart(model, "EyeGlint" .. tag, V3(sz * 0.34, sz * 0.34, 0.10) * s, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = glint, localCF = scaleCF(CF(side * x - sz * 0.18, y + sz * 0.08, z - 0.09)) })
				else
					local eye = makePart(model, "Eye" .. tag, V3(sz, sz * 1.08, 0.16) * s, eyeColor, Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = eye, localCF = scaleCF(CF(side * x, y, z)) })
					local glint = makePart(model, "EyeGlint" .. tag, V3(sz * 0.38, sz * 0.38, 0.10) * s, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = glint, localCF = scaleCF(CF(side * x - sz * 0.2, y + sz * 0.22, z - 0.06)) })
				end
				if browColor then
					local tilt = (browTiltDeg or 12) * side
					local brow = makePart(model, "EyeBrow" .. tag, V3(sz * 1.48, sz * 0.40, 0.28) * s, browColor, Enum.Material.Plastic, false)
					table.insert(j.parts, { part = brow, localCF = scaleCF(CF(side * x, y + sz * 0.72, z - 0.05) * ANG(0, 0, tilt)) })
				end
			end
		end,
		aura = function(parent, kind, color)
			local emitter = Instance.new("ParticleEmitter")
			emitter.Name = "RarityAura"
			emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
			emitter.LightEmission = 1
			emitter.SpreadAngle = Vector2.new(180, 180)
			if kind == "Solar" then
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.08 * s),
					NumberSequenceKeypoint.new(0.4, 0.40 * s),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Lifetime = NumberRange.new(0.7, 1.3)
				emitter.Rate = 16
				emitter.Speed = NumberRange.new(1.4, 3.2)
				emitter.Acceleration = V3(0, 3.0, 0)
			elseif kind == "Ice" then
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.4, 0.34 * s),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Lifetime = NumberRange.new(1.0, 1.7)
				emitter.Rate = 13
				emitter.Speed = NumberRange.new(0.8, 2.0)
				emitter.Acceleration = V3(0, -1.0, 0)
			else
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.35, 0.34 * s),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Lifetime = NumberRange.new(0.8, 1.45)
				emitter.Rate = 11
				emitter.Speed = NumberRange.new(1.0, 2.2)
				emitter.Acceleration = V3(0, 1.8, 0)
			end
			emitter.Parent = parent
		end,
	}
	return ctx
end

local BUILDERS: { [string]: (string) -> ArticulatedRig } = {}

----------------------------------------------------------------------
-- 1. SUN FOX (Rare • DuneEgg — Sleek Golden-Orange Fennec Fox with Radiant Sun Mane)
----------------------------------------------------------------------
BUILDERS.SunFox = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.0, 1.92)
	local furMain = Color3.fromRGB(238, 126, 42)
	local furDark = Color3.fromRGB(162, 74, 24)
	local cream   = Color3.fromRGB(255, 240, 206)
	local sunGold = Color3.fromRGB(255, 214, 62)
	local pawDark = Color3.fromRGB(72, 46, 36)

	local torso = c.body("Torso", V3(1.88, 1.42, 3.05), CF(0, 0.16, 0.05), furMain)
	c.body("ChestFluff", V3(1.52, 1.24, 0.85), CF(0, 0.04, -1.35), cream)
	c.body("Belly", V3(1.38, 0.34, 2.45), CF(0, -0.52, 0.08), cream)
	-- Radiant solar neck ruff
	for i = 0, 5 do
		local a = (i / 6) * 360 + 30
		c.body("SunRay_" .. i, V3(0.32, 0.72, 0.24), ANG(0, a, 0) * CF(0, 0.62, -1.25) * ANG(-38, 0, 0), sunGold, Enum.Material.Neon, false)
	end
	c.aura(torso, "Gold", sunGold)

	local head = c.joint("Head", V3(0, 0.56, -1.42))
	c.part(head, "HeadMain", V3(1.76, 1.48, 1.62), CF(0, 0.42, -0.52), furMain)
	c.part(head, "Muzzle", V3(0.88, 0.66, 0.92), CF(0, 0.14, -1.52), cream)
	c.part(head, "Nose", V3(0.34, 0.24, 0.22), CF(0, 0.32, -1.98), pawDark, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.52, 0.52, -1.34, 0.34, sunGold, true, furDark, 10)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "Ear_" .. tag, V3(0.58, 1.42, 0.38), CF(side * 0.66, 1.56, -0.35) * ANG(-6, 0, -side * 16), furMain)
		c.part(head, "EarInner_" .. tag, V3(0.34, 1.05, 0.14), CF(side * 0.66, 1.48, -0.54) * ANG(-6, 0, -side * 16), cream, Enum.Material.SmoothPlastic, false)
		c.part(head, "EarTip_" .. tag, V3(0.36, 0.42, 0.34), CF(side * 0.84, 2.24, -0.32) * ANG(-6, 0, -side * 16), sunGold, Enum.Material.Neon, false)
	end

	for _, leg in ipairs({
		{ key = "FL", x = -0.68, z = -0.96 }, { key = "FR", x = 0.68, z = -0.96 },
		{ key = "BL", x = -0.68, z = 0.98 },  { key = "BR", x = 0.68, z = 0.98 },
	}) do
		local j = c.joint(leg.key, V3(leg.x, -0.36, leg.z))
		c.part(j, "Leg_" .. leg.key, V3(0.54, 1.24, 0.54), CF(0, -0.62, 0), furMain)
		c.part(j, "Paw_" .. leg.key, V3(0.58, 0.44, 0.68), CF(0, -1.36, -0.06), pawDark)
	end

	local tail = c.joint("Tail", V3(0, 0.30, 1.52))
	c.part(tail, "TailBase", V3(0.74, 0.74, 1.15), CF(0, 0.18, 0.56) * ANG(22, 0, 0), furMain)
	c.part(tail, "TailMid", V3(0.96, 0.96, 1.24), CF(0, 0.58, 1.44) * ANG(34, 0, 0), furMain)
	c.part(tail, "TailTip", V3(0.72, 0.72, 0.95), CF(0, 1.05, 2.15) * ANG(44, 0, 0), sunGold, Enum.Material.Neon, false)
	return c.rig
end

----------------------------------------------------------------------
-- 2. SAND JACKAL (Rare • DuneEgg — Sleek Egyptian Desert Jackal with Gold Collar)
----------------------------------------------------------------------
BUILDERS.SandJackal = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.04, 2.02)
	local furMain = Color3.fromRGB(146, 102, 58)
	local furDark = Color3.fromRGB(82, 54, 32)
	local furLight = Color3.fromRGB(194, 146, 92)
	local gold    = Color3.fromRGB(246, 192, 46)
	local cyan    = Color3.fromRGB(64, 238, 232)

	local torso = c.body("Torso", V3(1.82, 1.46, 3.18), CF(0, 0.20, 0.05), furMain)
	c.body("BackStripe", V3(0.92, 0.24, 2.75), CF(0, 0.94, 0.08), furDark)
	c.body("Belly", V3(1.36, 0.34, 2.45), CF(0, -0.52, 0.08), furLight)
	c.body("CollarGold", V3(1.94, 0.38, 0.62), CF(0, 0.32, -1.32) * ANG(16, 0, 0), gold, Enum.Material.Metal, false)
	c.body("CollarGem", V3(0.46, 0.46, 0.24), CF(0, 0.24, -1.66) * ANG(0, 0, 45), cyan, Enum.Material.Neon, false)
	c.aura(torso, "Gold", cyan)

	local head = c.joint("Head", V3(0, 0.68, -1.48))
	c.part(head, "HeadMain", V3(1.66, 1.46, 1.62), CF(0, 0.44, -0.54), furMain)
	c.part(head, "Muzzle", V3(0.84, 0.64, 1.18), CF(0, 0.14, -1.72), furDark)
	c.part(head, "Nose", V3(0.34, 0.24, 0.24), CF(0, 0.32, -2.32), Color3.fromRGB(28, 22, 18), Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.50, 0.54, -1.35, 0.34, cyan, true, furDark, 14)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "Ear_" .. tag, V3(0.50, 1.56, 0.38), CF(side * 0.56, 1.66, -0.34) * ANG(-4, 0, -side * 8), furDark)
		c.part(head, "EarInner_" .. tag, V3(0.28, 1.12, 0.14), CF(side * 0.56, 1.56, -0.52) * ANG(-4, 0, -side * 8), furLight, Enum.Material.SmoothPlastic, false)
		c.part(head, "EarRing_" .. tag, V3(0.56, 0.18, 0.44), CF(side * 0.59, 1.84, -0.34) * ANG(-4, 0, -side * 8), gold, Enum.Material.Metal, false)
	end

	for _, leg in ipairs({
		{ key = "FL", x = -0.66, z = -1.04 }, { key = "FR", x = 0.66, z = -1.04 },
		{ key = "BL", x = -0.66, z = 1.06 },  { key = "BR", x = 0.66, z = 1.06 },
	}) do
		local j = c.joint(leg.key, V3(leg.x, -0.36, leg.z))
		c.part(j, "Leg_" .. leg.key, V3(0.52, 1.36, 0.52), CF(0, -0.66, 0), furMain)
		c.part(j, "Bracer_" .. leg.key, V3(0.58, 0.30, 0.58), CF(0, -0.96, 0), gold, Enum.Material.Metal, false)
		c.part(j, "Paw_" .. leg.key, V3(0.56, 0.42, 0.68), CF(0, -1.46, -0.06), furDark)
	end

	local tail = c.joint("Tail", V3(0, 0.24, 1.58))
	c.part(tail, "TailBase", V3(0.54, 0.54, 1.35), CF(0, -0.14, 0.62) * ANG(-22, 0, 0), furDark)
	c.part(tail, "TailTip", V3(0.62, 0.62, 1.15), CF(0, -0.54, 1.62) * ANG(-12, 0, 0), furMain)
	return c.rig
end

----------------------------------------------------------------------
-- 3. DUNE SCORPION (Epic • DuneEgg — Armored Amber-Gold Desert Scorpion with Pincers & Venom Stinger!)
----------------------------------------------------------------------
BUILDERS.DuneScorpion = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.06, 1.65)
	local carapace = Color3.fromRGB(186, 98, 28)
	local shellDark = Color3.fromRGB(118, 52, 16)
	local goldTrim  = Color3.fromRGB(246, 184, 42)
	local venomGlow = Color3.fromRGB(255, 198, 38)

	local torso = c.body("Torso", V3(2.38, 1.18, 3.05), CF(0, 0.12, 0.05), carapace)
	-- Layered armored dorsal carapace plates
	for i, z in ipairs({ -0.82, 0.05, 0.92 }) do
		c.body("Plate_" .. i, V3(2.48 - math.abs(i - 2) * 0.22, 0.36, 0.86), CF(0, 0.72, z), (i % 2 == 1) and shellDark or goldTrim)
	end
	c.body("Belly", V3(1.88, 0.30, 2.65), CF(0, -0.46, 0.05), shellDark)
	c.aura(torso, "Solar", venomGlow)

	-- Forward armored head & twin articulated pincer claws!
	local head = c.joint("Head", V3(0, 0.16, -1.42))
	c.part(head, "HeadMain", V3(1.88, 0.96, 1.18), CF(0, 0.14, -0.46), carapace)
	c.eyes(head, 0.54, 0.34, -1.06, 0.28, venomGlow, true, shellDark, 14)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "PincerArm_" .. tag, V3(0.56, 0.48, 1.25), CF(side * 1.18, 0.05, -0.96) * ANG(0, -side * 22, 0), shellDark)
		c.part(head, "ClawMain_" .. tag, V3(0.86, 0.62, 1.22), CF(side * 1.38, 0.10, -2.02) * ANG(0, side * 14, 0), carapace)
		c.part(head, "ClawOuter_" .. tag, V3(0.32, 0.44, 0.86), CF(side * 1.62, 0.12, -2.86) * ANG(0, side * 26, 0), goldTrim, Enum.Material.Metal, false)
		c.part(head, "ClawInner_" .. tag, V3(0.28, 0.38, 0.74), CF(side * 1.06, 0.12, -2.76) * ANG(0, -side * 18, 0), goldTrim, Enum.Material.Metal, false)
	end

	-- 4 armored scorpion legs (each joint holds paired spider-style splayed legs!)
	for _, leg in ipairs({
		{ key = "FL", x = -1.16, z = -0.78, s = -1 }, { key = "FR", x = 1.16, z = -0.78, s = 1 },
		{ key = "BL", x = -1.16, z = 0.78,  s = -1 }, { key = "BR", x = 1.16, z = 0.78,  s = 1 },
	}) do
		local j = c.joint(leg.key, V3(leg.x, -0.18, leg.z))
		c.part(j, "LegUpper_" .. leg.key, V3(0.95, 0.38, 0.42), CF(leg.s * 0.42, -0.14, 0) * ANG(0, 0, -leg.s * 24), shellDark)
		c.part(j, "LegLower_" .. leg.key, V3(0.38, 1.28, 0.38), CF(leg.s * 0.84, -0.82, 0) * ANG(0, 0, leg.s * 10), carapace)
		c.part(j, "ClawFoot_" .. leg.key, V3(0.34, 0.28, 0.46), CF(leg.s * 0.92, -1.42, -0.05), goldTrim)
	end

	-- Iconic curving segmented scorpion tail arching overhead with glowing venom stinger!
	local tail = c.joint("Tail", V3(0, 0.42, 1.48))
	c.part(tail, "TailSeg1", V3(0.96, 0.78, 0.98), CF(0, 0.38, 0.48) * ANG(34, 0, 0), carapace)
	c.part(tail, "TailSeg2", V3(0.80, 0.72, 0.96), CF(0, 1.18, 0.96) * ANG(68, 0, 0), shellDark)
	c.part(tail, "TailSeg3", V3(0.68, 0.66, 0.96), CF(0, 2.08, 0.84) * ANG(112, 0, 0), carapace)
	c.part(tail, "TailSeg4", V3(0.58, 0.58, 0.92), CF(0, 2.66, 0.16) * ANG(156, 0, 0), goldTrim)
	c.part(tail, "StingerBulb", V3(0.72, 0.68, 0.82), CF(0, 2.74, -0.68), venomGlow, Enum.Material.Neon, false)
	c.part(tail, "StingerTip",  V3(0.28, 0.32, 0.72), CF(0, 2.46, -1.28) * ANG(-38, 0, 0), Color3.fromRGB(255, 246, 152), Enum.Material.Neon, false)
	return c.rig
end

----------------------------------------------------------------------
-- 4. DAWN STAG (Epic • OasisEgg — Regal Golden-Antlered Desert Oasis Stag)
----------------------------------------------------------------------
BUILDERS.DawnStag = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.06, 2.38)
	local coatMain  = Color3.fromRGB(204, 134, 62)
	local coatLight = Color3.fromRGB(252, 232, 184)
	local hoofDark  = Color3.fromRGB(64, 44, 30)
	local antlerGlow = Color3.fromRGB(255, 214, 68)
	local oasisGem  = Color3.fromRGB(62, 242, 224)

	local torso = c.body("Torso", V3(1.88, 1.56, 3.24), CF(0, 0.30, 0.05), coatMain)
	c.body("ChestFluff", V3(1.56, 1.38, 0.86), CF(0, 0.18, -1.42), coatLight)
	c.body("Belly", V3(1.42, 0.36, 2.55), CF(0, -0.44, 0.05), coatLight)
	for i, sp in ipairs({ V3(-0.96, 0.54, 0.55), V3(0.96, 0.42, 0.25), V3(-0.96, 0.36, -0.35), V3(0.96, 0.58, 0.82) }) do
		c.body("Spot_" .. i, V3(0.14, 0.34, 0.34), CF(sp), coatLight, Enum.Material.SmoothPlastic, false)
	end
	c.aura(torso, "Gold", antlerGlow)

	local head = c.joint("Head", V3(0, 0.82, -1.38))
	c.part(head, "Neck", V3(0.96, 1.48, 0.96), CF(0, 0.62, -0.22) * ANG(16, 0, 0), coatMain)
	c.part(head, "HeadMain", V3(1.44, 1.24, 1.62), CF(0, 1.46, -0.78), coatMain)
	c.part(head, "Muzzle", V3(0.84, 0.64, 0.88), CF(0, 1.22, -1.72), coatLight)
	c.part(head, "Nose", V3(0.36, 0.24, 0.22), CF(0, 1.38, -2.16), hoofDark, Enum.Material.SmoothPlastic, false)
	c.part(head, "CrownGem", V3(0.42, 0.42, 0.20), CF(0, 1.88, -1.60) * ANG(0, 0, 45), oasisGem, Enum.Material.Neon, false)
	c.eyes(head, 0.56, 1.52, -1.56, 0.30, oasisGem, true)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "Ear_" .. tag, V3(0.76, 0.34, 0.34), CF(side * 0.94, 1.84, -0.48) * ANG(0, 0, side * 24), coatMain)
		-- Branching Glowing Golden Dawn Antlers!
		c.part(head, "AntlerMain_" .. tag, V3(0.24, 1.75, 0.24), CF(side * 0.54, 2.74, -0.58) * ANG(-8, 0, -side * 24), antlerGlow, Enum.Material.Neon, false)
		c.part(head, "AntlerOut_" .. tag,  V3(0.20, 0.92, 0.20), CF(side * 1.12, 3.16, -0.62) * ANG(-6, 0, -side * 54), antlerGlow, Enum.Material.Neon, false)
		c.part(head, "AntlerIn_" .. tag,   V3(0.18, 0.72, 0.18), CF(side * 0.36, 3.22, -0.76) * ANG(12, 0, side * 32), antlerGlow, Enum.Material.Neon, false)
	end

	for _, leg in ipairs({
		{ key = "FL", x = -0.68, z = -1.06 }, { key = "FR", x = 0.68, z = -1.06 },
		{ key = "BL", x = -0.68, z = 1.06 },  { key = "BR", x = 0.68, z = 1.06 },
	}) do
		local j = c.joint(leg.key, V3(leg.x, -0.34, leg.z))
		c.part(j, "Leg_" .. leg.key, V3(0.46, 1.66, 0.46), CF(0, -0.82, 0), coatMain)
		c.part(j, "Hoof_" .. leg.key, V3(0.52, 0.42, 0.58), CF(0, -1.78, -0.04), hoofDark)
	end

	local tail = c.joint("Tail", V3(0, 0.46, 1.62))
	c.part(tail, "TailFluff", V3(0.68, 0.74, 0.72), CF(0, 0.14, 0.34) * ANG(26, 0, 0), coatLight)
	return c.rig
end

----------------------------------------------------------------------
-- 5. OASIS COBRA (Epic • OasisEgg — Royal Emerald-Teal Hooded Desert Cobra with Gold Crown!)
----------------------------------------------------------------------
BUILDERS.OasisCobra = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.06, 1.38)
	local scaleTeal = Color3.fromRGB(22, 168, 154)
	local scaleDark = Color3.fromRGB(14, 96, 102)
	local bellyGold = Color3.fromRGB(244, 212, 114)
	local goldCrown = Color3.fromRGB(252, 198, 46)
	local glowAqua  = Color3.fromRGB(82, 255, 236)

	-- Coiled serpentine saddle body
	local torso = c.body("Torso", V3(2.12, 1.12, 3.12), CF(0, 0.08, 0.15), scaleTeal)
	c.body("Belly", V3(1.62, 0.34, 2.75), CF(0, -0.44, 0.15), bellyGold)
	for i, z in ipairs({ -0.85, 0.0, 0.85 }) do
		c.body("CoilStripe_" .. i, V3(2.20, 0.24, 0.42), CF(0, 0.54, z), (i == 2) and goldCrown or scaleDark)
	end
	c.aura(torso, "Gold", glowAqua)

	-- Iconic Flared Cobra Hood + Glowing Aqua Markings + Golden Pharaoh Crest!
	local head = c.joint("Head", V3(0, 0.42, -1.32))
	c.part(head, "NeckColumn", V3(1.06, 1.88, 0.96), CF(0, 0.92, -0.32) * ANG(12, 0, 0), scaleTeal)
	c.part(head, "NeckBelly",  V3(0.76, 1.72, 0.26), CF(0, 0.88, -0.78) * ANG(12, 0, 0), bellyGold)
	-- Wide Flared Royal Cobra Hood!
	c.part(head, "HoodBase", V3(2.85, 1.78, 0.46), CF(0, 1.24, -0.18) * ANG(12, 0, 0), scaleDark)
	c.part(head, "HoodTrim", V3(2.48, 1.46, 0.52), CF(0, 1.24, -0.22) * ANG(12, 0, 0), goldCrown, Enum.Material.Metal, false)
	c.part(head, "HoodInner", V3(2.04, 1.24, 0.56), CF(0, 1.24, -0.24) * ANG(12, 0, 0), scaleTeal)
	for _, side in ipairs({ -1, 1 }) do
		c.part(head, "HoodRune_" .. side, V3(0.36, 0.72, 0.62), CF(side * 0.76, 1.24, -0.24) * ANG(12, 0, 0), glowAqua, Enum.Material.Neon, false)
	end
	-- Sleek Viper Head + Glowing Slit Eyes + Fangs
	c.part(head, "HeadMain", V3(1.38, 0.92, 1.66), CF(0, 1.84, -0.96), scaleTeal)
	c.part(head, "CrownGold", V3(0.62, 0.44, 0.28), CF(0, 2.38, -1.04) * ANG(0, 0, 45), goldCrown, Enum.Material.Metal, false)
	c.part(head, "CrownGem",  V3(0.32, 0.32, 0.34), CF(0, 2.38, -1.08) * ANG(0, 0, 45), glowAqua, Enum.Material.Neon, false)
	c.eyes(head, 0.46, 1.94, -1.78, 0.28, Color3.fromRGB(255, 224, 62), true, scaleDark, 16)
	for _, side in ipairs({ -1, 1 }) do
		c.part(head, "Fang_" .. side, V3(0.14, 0.38, 0.14), CF(side * 0.30, 1.32, -1.68), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
	end

	-- Low slithering side scale fins (animated smoothly by gait joints so cobra undulates!)
	for _, leg in ipairs({
		{ key = "FL", x = -1.04, z = -0.82 }, { key = "FR", x = 1.04, z = -0.82 },
		{ key = "BL", x = -1.04, z = 0.88 },  { key = "BR", x = 1.04, z = 0.88 },
	}) do
		local j = c.joint(leg.key, V3(leg.x, -0.32, leg.z))
		c.part(j, "ScalePad_" .. leg.key, V3(0.46, 0.72, 0.86), CF(0, -0.34, 0), scaleDark)
	end

	-- Long sweeping golden-banded serpentine tail!
	local tail = c.joint("Tail", V3(0, -0.05, 1.62))
	c.part(tail, "TailSeg1", V3(1.18, 0.78, 1.24), CF(0, -0.08, 0.56), scaleTeal)
	c.part(tail, "TailSeg2", V3(0.82, 0.62, 1.28), CF(0, -0.14, 1.68), goldCrown)
	c.part(tail, "TailTip",  V3(0.48, 0.44, 1.15), CF(0, -0.04, 2.74) * ANG(14, 0, 0), glowAqua, Enum.Material.Neon, false)
	return c.rig
end

----------------------------------------------------------------------
-- 6. SUN SCARAB (Legendary • OasisEgg — Royal Jeweled Egyptian Golden Scarab Beetle!)
----------------------------------------------------------------------
BUILDERS.SunScarab = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.10, 1.62)
	local goldShell = Color3.fromRGB(246, 192, 42)
	local goldDeep  = Color3.fromRGB(184, 126, 20)
	local lapisBlue = Color3.fromRGB(28, 72, 146)
	local cyanGlow  = Color3.fromRGB(68, 248, 240)
	local sunCore   = Color3.fromRGB(255, 234, 96)

	-- Domed jeweled Egyptian scarab elytra carapace!
	local torso = c.body("Torso", V3(2.68, 1.38, 3.12), CF(0, 0.24, 0.08), goldShell, Enum.Material.Metal, true)
	c.body("ElytraSeam", V3(0.24, 1.48, 2.86), CF(0, 0.30, 0.16), lapisBlue)
	for _, side in ipairs({ -1, 1 }) do
		c.body("ElytraInlay_" .. side, V3(0.92, 0.32, 2.24), CF(side * 0.74, 0.96, 0.24) * ANG(0, 0, -side * 12), lapisBlue)
		c.body("ElytraGem_" .. side,   V3(0.46, 0.36, 0.96), CF(side * 0.74, 1.04, 0.24) * ANG(0, 0, -side * 12), cyanGlow, Enum.Material.Neon, false)
	end
	c.body("Belly", V3(2.15, 0.34, 2.68), CF(0, -0.44, 0.08), lapisBlue)
	c.aura(torso, "Solar", sunCore)

	-- Armored Scarab Head holding a Floating Glowing Miniature Sun Disk between Golden Mandible Horns!
	local head = c.joint("Head", V3(0, 0.16, -1.48))
	c.part(head, "HeadMain", V3(1.86, 1.06, 1.24), CF(0, 0.14, -0.52), lapisBlue)
	c.part(head, "HeadCrest", V3(1.96, 0.34, 1.32), CF(0, 0.66, -0.52), goldShell, Enum.Material.Metal, false)
	c.eyes(head, 0.62, 0.26, -1.16, 0.30, cyanGlow, true)
	for _, side in ipairs({ -1, 1 }) do
		c.part(head, "Horn_" .. side, V3(0.32, 0.36, 1.28), CF(side * 0.68, 0.22, -1.62) * ANG(8, side * 16, 0), goldShell, Enum.Material.Metal, false)
	end
	-- Iconic Floating Solar Orb held in front of scarab horns!
	c.part(head, "SolarOrb", V3(0.86, 0.86, 0.86), CF(0, 0.42, -2.26) * ANG(0, 45, 45), sunCore, Enum.Material.Neon, false)

	for _, leg in ipairs({
		{ key = "FL", x = -1.26, z = -0.82, s = -1 }, { key = "FR", x = 1.26, z = -0.82, s = 1 },
		{ key = "BL", x = -1.26, z = 0.86,  s = -1 }, { key = "BR", x = 1.26, z = 0.86,  s = 1 },
	}) do
		local j = c.joint(leg.key, V3(leg.x, -0.18, leg.z))
		c.part(j, "LegUpper_" .. leg.key, V3(0.84, 0.40, 0.46), CF(leg.s * 0.36, -0.14, 0) * ANG(0, 0, -leg.s * 22), goldDeep, Enum.Material.Metal, false)
		c.part(j, "LegLower_" .. leg.key, V3(0.42, 1.24, 0.42), CF(leg.s * 0.72, -0.80, 0), lapisBlue)
		c.part(j, "LegFoot_" .. leg.key,  V3(0.46, 0.30, 0.54), CF(leg.s * 0.76, -1.38, -0.06), goldShell, Enum.Material.Metal, false)
	end

	local tail = c.joint("Tail", V3(0, 0.22, 1.62))
	c.part(tail, "TailGem", V3(0.74, 0.46, 0.74), CF(0, 0.04, 0.36) * ANG(0, 45, 0), cyanGlow, Enum.Material.Neon, false)
	return c.rig
end

----------------------------------------------------------------------
-- 7. SOLAR FALCON (Legendary • SolarEgg — Winged Egyptian Horus Sun-Falcon!)
----------------------------------------------------------------------
BUILDERS.SolarFalcon = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.12, 1.98, true, 1.95, 0.44, 4.4)
	local goldMain  = Color3.fromRGB(248, 192, 42)
	local goldRich  = Color3.fromRGB(208, 134, 22)
	local royalNavy = Color3.fromRGB(28, 56, 112)
	local cream     = Color3.fromRGB(255, 246, 214)
	local solarGlow = Color3.fromRGB(255, 232, 74)
	local cyanGlow  = Color3.fromRGB(72, 246, 238)

	local torso = c.body("Torso", V3(1.94, 1.56, 2.92), CF(0, 0.26, 0.02), goldMain)
	c.body("ChestPlumage", V3(1.62, 1.38, 0.96), CF(0, 0.16, -1.24), cream)
	c.body("BackPlumage", V3(1.86, 0.36, 2.38), CF(0, 1.04, 0.12), royalNavy)
	c.body("UsekhCollar", V3(2.04, 0.34, 0.76), CF(0, 0.56, -1.16) * ANG(16, 0, 0), cyanGlow, Enum.Material.Neon, false)
	c.aura(torso, "Solar", solarGlow)

	local head = c.joint("Head", V3(0, 0.96, -1.24))
	c.part(head, "Neck", V3(1.06, 1.02, 1.02), CF(0, 0.42, -0.18), cream)
	c.part(head, "HeadMain", V3(1.52, 1.32, 1.54), CF(0, 1.12, -0.52), goldMain)
	c.part(head, "BeakUpper", V3(0.62, 0.54, 0.94), CF(0, 0.98, -1.56) * ANG(10, 0, 0), goldRich, Enum.Material.Metal, false)
	c.part(head, "BeakHook",  V3(0.44, 0.44, 0.42), CF(0, 0.76, -1.96) * ANG(34, 0, 0), Color3.fromRGB(72, 46, 24), Enum.Material.SmoothPlastic, false)
	-- Iconic Egyptian Horus Solar Disk Crown!
	c.part(head, "SunCrownRing", V3(1.24, 1.24, 0.28), CF(0, 2.28, -0.44), goldRich, Enum.Material.Metal, false)
	c.part(head, "SunCrownOrb",  V3(0.92, 0.92, 0.36), CF(0, 2.28, -0.44), solarGlow, Enum.Material.Neon, false)
	c.eyes(head, 0.56, 1.18, -1.28, 0.32, cyanGlow, true, royalNavy, 16)

	-- 2-legged golden raptor talons
	for _, leg in ipairs({ { key = "FL", x = -0.62 }, { key = "FR", x = 0.62 } }) do
		local j = c.joint(leg.key, V3(leg.x, -0.48, 0.14))
		c.part(j, "Thigh_" .. leg.key, V3(0.56, 0.72, 0.58), CF(0, -0.34, 0), cream)
		c.part(j, "Shin_" .. leg.key,  V3(0.32, 0.88, 0.32), CF(0, -0.96, 0.04), goldRich, Enum.Material.Metal, false)
		c.part(j, "Talon_" .. leg.key, V3(0.56, 0.26, 0.74), CF(0, -1.42, -0.16), goldMain, Enum.Material.Metal, false)
	end

	-- 2-Segment Articulated Sweeping Golden Horus Wings (fully animated by ModelFactory.AnimateRig!)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local wj = c.joint("Wing" .. tag, V3(side * 0.96, 0.66, -0.22))
		c.part(wj, "WingBase_" .. tag,  V3(1.78, 1.18, 0.44), CF(side * 0.86, 0.24, 0.08) * ANG(0, 0, side * 18), royalNavy)
		c.part(wj, "WingGold_" .. tag,  V3(1.66, 0.72, 0.48), CF(side * 0.86, 0.46, 0.06) * ANG(0, 0, side * 18), goldMain, Enum.Material.Metal, false)

		local wt = c.joint("WingTip" .. tag, V3(side * 1.58, 0.54, 0.12), "Wing" .. tag)
		c.part(wt, "WingMid_" .. tag, V3(1.62, 1.02, 0.36), CF(side * 0.48, 0.22, 0.02) * ANG(0, 0, side * 24), goldMain)
		for fi, f in ipairs({
			{ x = 1.24, y = 0.96, len = 1.68, rot = 34 },
			{ x = 1.48, y = 0.40, len = 1.78, rot = 18 },
			{ x = 1.38, y = -0.18, len = 1.64, rot = 4 },
			{ x = 0.98, y = -0.68, len = 1.42, rot = -14 },
		}) do
			c.part(wt, string.format("Feather%d_%s", fi, tag), V3(f.len, 0.50, 0.26), CF(side * f.x, f.y, 0.04 + fi * 0.02) * ANG(0, 0, side * f.rot), (fi % 2 == 1) and royalNavy or goldRich)
			local rad = math.rad(f.rot)
			local tx = f.x + math.cos(rad) * (f.len * 0.52)
			local ty = f.y + math.sin(rad) * (f.len * 0.52)
			c.part(wt, string.format("FeatherTip%d_%s", fi, tag), V3(0.72, 0.44, 0.22), CF(side * tx, ty, 0.04 + fi * 0.02) * ANG(0, 0, side * f.rot), solarGlow, Enum.Material.Neon, false)
		end
	end

	-- Fanned Golden & Lapis Solar Tail Plumes
	local tail = c.joint("Tail", V3(0, 0.18, 1.44))
	for _, x in ipairs({ -0.62, 0, 0.62 }) do
		c.part(tail, "TailPlume", V3(0.60, 0.28, 1.68), CF(x, -0.18, 0.86) * ANG(-12, x * 24, 0), (x == 0) and royalNavy or goldMain)
		c.part(tail, "TailTip",   V3(0.46, 0.24, 0.72), CF(x * 1.28, -0.34, 1.94) * ANG(-12, x * 24, 0), solarGlow, Enum.Material.Neon, false)
	end
	return c.rig
end

----------------------------------------------------------------------
-- 8. FROST FANG (Legendary • Legacy Stage 2 Companion — Frost Saber-Wolf with Ice Fangs)
----------------------------------------------------------------------
BUILDERS.FrostFang = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.08, 2.15)
	local furBlue  = Color3.fromRGB(118, 176, 236)
	local furDeep  = Color3.fromRGB(44, 58, 106)
	local furSnow  = Color3.fromRGB(236, 248, 255)
	local iceGlow  = Color3.fromRGB(122, 242, 255)

	local torso = c.body("Torso", V3(2.04, 1.56, 3.24), CF(0, 0.26, 0.05), furBlue)
	c.body("ChestMane", V3(1.88, 1.44, 0.96), CF(0, 0.24, -1.36), furSnow)
	c.body("Belly", V3(1.48, 0.36, 2.52), CF(0, -0.48, 0.08), furSnow)
	for i, z in ipairs({ -0.78, 0.08, 0.94 }) do
		c.body("IceSpine_" .. i, V3(0.36, 1.08 - math.abs(i - 2) * 0.2, 0.36), CF(0, 1.28, z) * ANG(-26, 45, 0), iceGlow, Enum.Material.Neon, false)
	end
	c.aura(torso, "Ice", iceGlow)

	local head = c.joint("Head", V3(0, 0.72, -1.46))
	c.part(head, "HeadMain", V3(1.86, 1.54, 1.66), CF(0, 0.42, -0.54), furBlue)
	c.part(head, "Muzzle", V3(0.96, 0.70, 0.98), CF(0, 0.14, -1.58), furSnow)
	c.part(head, "Nose", V3(0.36, 0.24, 0.24), CF(0, 0.34, -2.08), furDeep, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.56, 0.54, -1.38, 0.34, iceGlow, true, furDeep, 16)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "Ear_" .. tag, V3(0.52, 1.18, 0.38), CF(side * 0.64, 1.48, -0.36) * ANG(-6, 0, -side * 12), furDeep)
		c.part(head, "SaberFang_" .. tag, V3(0.22, 0.74, 0.22), CF(side * 0.38, -0.22, -1.94) * ANG(-6, 0, 0), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
		c.part(head, "SaberTip_" .. tag,  V3(0.16, 0.32, 0.16), CF(side * 0.38, -0.66, -1.98) * ANG(-6, 0, 0), iceGlow, Enum.Material.Neon, false)
	end

	for _, leg in ipairs({
		{ key = "FL", x = -0.74, z = -1.04 }, { key = "FR", x = 0.74, z = -1.04 },
		{ key = "BL", x = -0.74, z = 1.06 },  { key = "BR", x = 0.74, z = 1.06 },
	}) do
		local j = c.joint(leg.key, V3(leg.x, -0.36, leg.z))
		c.part(j, "Leg_" .. leg.key, V3(0.58, 1.42, 0.58), CF(0, -0.70, 0), furBlue)
		c.part(j, "Paw_" .. leg.key, V3(0.64, 0.44, 0.74), CF(0, -1.52, -0.06), furDeep)
	end

	local tail = c.joint("Tail", V3(0, 0.32, 1.62))
	c.part(tail, "TailMain", V3(0.84, 0.84, 1.38), CF(0, 0.24, 0.66) * ANG(26, 0, 0), furBlue)
	c.part(tail, "TailTip",  V3(0.68, 0.68, 1.04), CF(0, 0.74, 1.58) * ANG(38, 0, 0), iceGlow, Enum.Material.Neon, false)
	return c.rig
end

function DesertPetBuilders.Has(species: string): boolean
	return BUILDERS[species] ~= nil
end

function DesertPetBuilders.Build(name: string, species: string): ArticulatedRig
	local fn = BUILDERS[species] or BUILDERS.SunFox
	return fn(name)
end

return DesertPetBuilders
