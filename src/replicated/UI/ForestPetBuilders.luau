--!strict
-- Egg Riders Bespoke Forest Egg Pet Builders (Articulated Roblox Stud-Voxel Edition)
-- Hand-crafted distinct anatomy for all 10 Stage 01 Forest Egg species:
--   Common:    Puppy, Cat
--   Uncommon:  Bunny, Fox
--   Rare:      Wolf, Bear
--   Epic:      GoldenLion, FrostWolf
--   Legendary: BabyDragon, Phoenix (true 2-legged firebird)
-- Fully compatible with ModelFactory.AnimateRig, ModelFactory.Mutate, and RiderPose.

local ForestPetBuilders = {}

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
local ANG = function(rx: number, ry: number, rz: number): CFrame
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
					-- Dark recessed socket + glowing neon iris for Rare/Epic/Legendary beasts
					local sock = makePart(model, "EyeSocket" .. tag, V3(sz * 1.38, sz * 1.12, 0.16) * s, Color3.fromRGB(24, 24, 30), Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = sock, localCF = scaleCF(CF(side * x, y, z + 0.02)) })
					local iris = makePart(model, "Eye" .. tag, V3(sz * 1.05, sz * 0.72, 0.16) * s, eyeColor, Enum.Material.Neon, false)
					table.insert(j.parts, { part = iris, localCF = scaleCF(CF(side * x, y - sz * 0.05, z - 0.04)) })
					local glint = makePart(model, "EyeGlint" .. tag, V3(sz * 0.34, sz * 0.34, 0.10) * s, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = glint, localCF = scaleCF(CF(side * x - sz * 0.18, y + sz * 0.08, z - 0.09)) })
				else
					-- Glossy cute dark voxel eye + crisp white SmoothPlastic pixel glint
					local eye = makePart(model, "Eye" .. tag, V3(sz, sz * 1.08, 0.16) * s, eyeColor, Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = eye, localCF = scaleCF(CF(side * x, y, z)) })
					local glint = makePart(model, "EyeGlint" .. tag, V3(sz * 0.38, sz * 0.38, 0.10) * s, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
					table.insert(j.parts, { part = glint, localCF = scaleCF(CF(side * x - sz * 0.2, y + sz * 0.22, z - 0.06)) })
				end
				if browColor then
					-- Positive Z rotates (-X) down and (+X) up; for -Z-facing heads, tilt = +side angles inner brow DOWN (fierce/determined!)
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
			if kind == "Fire" then
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.12 * s),
					NumberSequenceKeypoint.new(0.45, 0.48 * s),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Lifetime = NumberRange.new(0.6, 1.15)
				emitter.Rate = 18
				emitter.Speed = NumberRange.new(1.8, 3.8)
				emitter.Acceleration = V3(0, 4.5, 0)
			elseif kind == "Ice" then
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.4, 0.34 * s),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Lifetime = NumberRange.new(1.0, 1.8)
				emitter.Rate = 13
				emitter.Speed = NumberRange.new(0.8, 2.0)
				emitter.Acceleration = V3(0, -1.2, 0)
			elseif kind == "Gold" then
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.35, 0.36 * s),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Lifetime = NumberRange.new(0.8, 1.45)
				emitter.Rate = 13
				emitter.Speed = NumberRange.new(1.0, 2.4)
				emitter.Acceleration = V3(0, 1.8, 0)
			else
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.4, 0.26 * s),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Lifetime = NumberRange.new(0.9, 1.5)
				emitter.Rate = 7
				emitter.Speed = NumberRange.new(0.6, 1.4)
			end
			emitter.Parent = parent

			if kind == "Fire" or kind == "Ice" or kind == "Gold" then
				local glow = Instance.new("PointLight")
				glow.Color = color
				glow.Brightness = (kind == "Fire") and 1.15 or 0.75
				glow.Range = 9 * s
				glow.Parent = parent
			end
		end,
	}

	return ctx
end

local BUILDERS: { [string]: (name: string) -> ArticulatedRig } = {}

----------------------------------------------------------------------
-- #1 PUPPY (Common) — Golden-caramel stud puppy, floppy brown ears,
-- red collar + gold bone tag, cream chest/paws, stubby wagging tail
----------------------------------------------------------------------
BUILDERS.Puppy = function(name: string): ArticulatedRig
	-- Torso bottom = -0.72, legs extend from pivot -0.58 down 1.34 => bottom -1.92
	local c = createCtx(name, 0.96, 1.92)
	local fur = Color3.fromRGB(222, 162, 86)
	local furLight = Color3.fromRGB(238, 184, 110)
	local earBrown = Color3.fromRGB(134, 78, 38)
	local cream = Color3.fromRGB(248, 234, 204)
	local collarRed = Color3.fromRGB(214, 46, 42)
	local tagGold = Color3.fromRGB(242, 202, 68)
	local noseBlack = Color3.fromRGB(28, 24, 22)

	-- Torso + stepped cream chest fluff + red collar + gold bone tag
	c.body("Torso", V3(2.05, 1.44, 2.72), CF(0, 0, 0), fur)
	c.body("Belly", V3(1.55, 0.34, 2.1), CF(0, -0.66, 0.04), cream)
	c.body("ChestFluffA", V3(1.42, 0.92, 0.36), CF(0, -0.14, -1.42), cream)
	c.body("ChestFluffB", V3(0.92, 0.56, 0.28), CF(0, -0.34, -1.56), cream)
	c.body("CollarNeck", V3(1.78, 0.38, 1.52), CF(0, 0.62, -1.08), collarRed, Enum.Material.SmoothPlastic, false)
	c.body("CollarFront", V3(1.56, 0.34, 0.42), CF(0, 0.42, -1.45), collarRed, Enum.Material.SmoothPlastic, false)
	-- Cute miniature gold bone tag
	c.body("CollarTagRing", V3(0.14, 0.24, 0.14), CF(0, 0.22, -1.66), tagGold, Enum.Material.Metal, false)
	c.body("CollarTagBar", V3(0.52, 0.18, 0.14), CF(0, 0.04, -1.68), tagGold, Enum.Material.Metal, false)
	c.body("CollarTagEndL", V3(0.18, 0.32, 0.14), CF(-0.24, 0.04, -1.68), tagGold, Enum.Material.Metal, false)
	c.body("CollarTagEndR", V3(0.18, 0.32, 0.14), CF(0.24, 0.04, -1.68), tagGold, Enum.Material.Metal, false)

	-- 4 Sturdy Puppy Legs with cream paws
	local legs = {
		{ k = "FL", x = -0.78, z = -0.92 },
		{ k = "FR", x =  0.78, z = -0.92 },
		{ k = "BL", x = -0.78, z =  0.96 },
		{ k = "BR", x =  0.78, z =  0.96 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.58, lg.z))
		c.part(j, "Shoulder_" .. lg.k, V3(0.68, 0.54, 0.78), CF(0, -0.14, 0), furLight)
		c.part(j, "Leg_" .. lg.k, V3(0.62, 0.78, 0.64), CF(0, -0.68, 0), fur)
		c.part(j, "Hoof_" .. lg.k, V3(0.72, 0.36, 0.84), CF(0, -1.16, -0.1), cream)
	end

	-- Expressive Puppy Head + Floppy Dark-Brown Ears + Cream Muzzle & Smile
	local head = c.joint("Head", V3(0, 0.68, -1.24))
	c.part(head, "HeadMain", V3(2.08, 1.62, 1.78), CF(0, 0.82, -0.26), fur)
	c.part(head, "HeadCrown", V3(1.72, 0.24, 1.48), CF(0, 1.68, -0.26), furLight)
	c.part(head, "Muzzle", V3(1.06, 0.72, 0.68), CF(0, 0.44, -1.34), cream)
	c.part(head, "Nose", V3(0.46, 0.32, 0.24), CF(0, 0.66, -1.72), noseBlack, Enum.Material.SmoothPlastic, false)
	c.part(head, "MouthVert", V3(0.09, 0.24, 0.10), CF(0, 0.42, -1.68), noseBlack, Enum.Material.SmoothPlastic, false)
	c.part(head, "MouthSmile", V3(0.62, 0.09, 0.10), CF(0, 0.30, -1.68), noseBlack, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.52, 0.96, -1.16, 0.38, noseBlack, false)
	-- Floppy dark-brown ears hanging cleanly on both sides
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "EarTop_" .. tag, V3(0.38, 0.44, 0.78), CF(side * 1.12, 1.24, -0.22) * ANG(0, 0, side * -12), earBrown)
		c.part(head, "EarFlap_" .. tag, V3(0.34, 0.92, 0.84), CF(side * 1.22, 0.66, -0.22) * ANG(0, 0, side * -6), earBrown)
	end

	-- Happy Stubby Wagging Tail curving up
	local tail = c.joint("Tail", V3(0, 0.36, 1.32))
	c.part(tail, "TailBase", V3(0.48, 0.48, 0.64), CF(0, 0.22, 0.28) * ANG(28, 0, 0), fur)
	c.part(tail, "TailTip", V3(0.44, 0.54, 0.42), CF(0, 0.58, 0.52) * ANG(12, 0, 0), furLight)

	return c.rig
end

----------------------------------------------------------------------
-- #2 CAT (Common) — Orange-ginger tabby cat with forehead/back stripes,
-- pink inner ears & nose, white whiskers, white socks, tall curved tail
----------------------------------------------------------------------
BUILDERS.Cat = function(name: string): ArticulatedRig
	local c = createCtx(name, 0.95, 1.98)
	local ginger = Color3.fromRGB(238, 168, 96)
	local stripe = Color3.fromRGB(198, 114, 46)
	local white = Color3.fromRGB(248, 248, 250)
	local muzzleCream = Color3.fromRGB(250, 224, 194)
	local pink = Color3.fromRGB(246, 148, 174)
	local eyeBlack = Color3.fromRGB(24, 22, 26)

	-- Slender Tabby Torso + 3 Tabby Back Stripes + Fluffy White Bib
	c.body("Torso", V3(1.86, 1.38, 2.74), CF(0, 0, 0), ginger)
	c.body("Belly", V3(1.36, 0.28, 2.2), CF(0, -0.64, 0), white)
	c.body("ChestBibA", V3(1.34, 1.02, 0.38), CF(0, -0.06, -1.42), white)
	c.body("ChestBibB", V3(0.92, 0.56, 0.26), CF(0, -0.28, -1.56), white)
	for i, sz in ipairs({ -0.62, 0.08, 0.78 }) do
		c.body("StripeBack_" .. i, V3(1.92, 0.22, 0.34), CF(0, 0.62, sz), stripe, Enum.Material.Plastic, false)
	end

	-- 4 Slender Ginger Legs with Tabby Bands & White Socks
	local legs = {
		{ k = "FL", x = -0.68, z = -0.94 },
		{ k = "FR", x =  0.68, z = -0.94 },
		{ k = "BL", x = -0.68, z =  0.98 },
		{ k = "BR", x =  0.68, z =  0.98 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.56, lg.z))
		c.part(j, "UpperLeg_" .. lg.k, V3(0.58, 0.68, 0.64), CF(0, -0.24, 0), ginger)
		c.part(j, "StripeLeg_" .. lg.k, V3(0.60, 0.20, 0.58), CF(0, -0.64, 0), stripe, Enum.Material.Plastic, false)
		c.part(j, "LowerLeg_" .. lg.k, V3(0.54, 0.38, 0.56), CF(0, -0.84, 0), ginger)
		c.part(j, "Hoof_" .. lg.k, V3(0.62, 0.44, 0.74), CF(0, -1.20, -0.08), white)
	end

	-- Cute Tabby Cat Head + Triangular Pink-Lined Ears + Whiskers + Forehead M-Stripes
	local head = c.joint("Head", V3(0, 0.68, -1.24))
	c.part(head, "HeadMain", V3(2.08, 1.54, 1.66), CF(0, 0.78, -0.22), ginger)
	-- Forehead tabby stripes
	c.part(head, "ForeheadStripeC", V3(0.22, 0.58, 0.14), CF(0, 1.24, -1.04), stripe, Enum.Material.Plastic, false)
	c.part(head, "ForeheadStripeL", V3(0.18, 0.44, 0.14), CF(-0.36, 1.28, -1.04), stripe, Enum.Material.Plastic, false)
	c.part(head, "ForeheadStripeR", V3(0.18, 0.44, 0.14), CF(0.36, 1.28, -1.04), stripe, Enum.Material.Plastic, false)
	-- Cheek stripes
	c.part(head, "CheekStripeL", V3(0.34, 0.14, 0.12), CF(-0.88, 0.58, -1.04), stripe, Enum.Material.Plastic, false)
	c.part(head, "CheekStripeR", V3(0.34, 0.14, 0.12), CF(0.88, 0.58, -1.04), stripe, Enum.Material.Plastic, false)
	-- Muzzle + cute pink triangle nose + 4 crisp white whiskers
	c.part(head, "MuzzleL", V3(0.46, 0.44, 0.38), CF(-0.22, 0.36, -1.16), muzzleCream, Enum.Material.Plastic, false)
	c.part(head, "MuzzleR", V3(0.46, 0.44, 0.38), CF(0.22, 0.36, -1.16), muzzleCream, Enum.Material.Plastic, false)
	c.part(head, "Nose", V3(0.34, 0.24, 0.22), CF(0, 0.54, -1.30), pink, Enum.Material.SmoothPlastic, false)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "WhiskerTop_" .. tag, V3(0.58, 0.10, 0.10), CF(side * 0.94, 0.46, -1.14) * ANG(0, 0, side * 12), white, Enum.Material.SmoothPlastic, false)
		c.part(head, "WhiskerBot_" .. tag, V3(0.54, 0.10, 0.10), CF(side * 0.92, 0.28, -1.14) * ANG(0, 0, side * -10), white, Enum.Material.SmoothPlastic, false)
		-- Pointed cat ears with pink interior
		c.part(head, "EarBase_" .. tag, V3(0.64, 0.54, 0.46), CF(side * 0.68, 1.78, -0.18), ginger)
		c.part(head, "EarTip_" .. tag, V3(0.38, 0.36, 0.36), CF(side * 0.66, 2.16, -0.18), ginger)
		c.part(head, "EarInner_" .. tag, V3(0.36, 0.44, 0.14), CF(side * 0.68, 1.82, -0.38), pink, Enum.Material.SmoothPlastic, false)
	end
	c.eyes(head, 0.52, 0.86, -1.06, 0.40, eyeBlack, false)

	-- Tall Gracefully Arched Ringed Cat Tail with White Tip
	local tail = c.joint("Tail", V3(0, 0.42, 1.32))
	c.part(tail, "Tail1", V3(0.42, 0.68, 0.42), CF(0, 0.28, 0.22) * ANG(26, 0, 0), ginger)
	c.part(tail, "Tail2", V3(0.40, 0.64, 0.40), CF(0, 0.84, 0.46) * ANG(16, 0, 0), stripe)
	c.part(tail, "Tail3", V3(0.38, 0.64, 0.38), CF(0, 1.40, 0.60) * ANG(6, 0, 0), ginger)
	c.part(tail, "Tail4", V3(0.36, 0.56, 0.36), CF(0, 1.92, 0.68) * ANG(-8, 0, 0), stripe)
	c.part(tail, "TailTip", V3(0.38, 0.46, 0.38), CF(0, 2.34, 0.62) * ANG(-22, 0, 0), white)

	return c.rig
end

----------------------------------------------------------------------
-- #3 BUNNY (Uncommon) — Snowy-white meadow bunny, tall pink-striped ears,
-- cute daisy flower, pastel pink/mint toes, huge fluffy cotton-ball tail
----------------------------------------------------------------------
BUILDERS.Bunny = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.0, 1.84)
	local snow = Color3.fromRGB(250, 250, 254)
	local softGray = Color3.fromRGB(234, 238, 246)
	local pink = Color3.fromRGB(248, 168, 198)
	local mint = Color3.fromRGB(162, 232, 196)
	local cream = Color3.fromRGB(248, 234, 208)
	local daisyYellow = Color3.fromRGB(255, 214, 62)
	local eyeBlack = Color3.fromRGB(22, 22, 26)

	-- Plump White Bunny Body + Rounded Haunches + Chest Fluff
	c.body("Torso", V3(2.08, 1.54, 2.72), CF(0, 0, 0), snow)
	c.body("HaunchL", V3(0.36, 1.18, 1.38), CF(-1.12, -0.14, 0.52), softGray)
	c.body("HaunchR", V3(0.36, 1.18, 1.38), CF(1.12, -0.14, 0.52), softGray)
	c.body("ChestFluff", V3(1.52, 1.02, 0.42), CF(0, -0.12, -1.42), snow)

	-- 4 Bunny Legs with Cute Pastel Pink-Mint-Pink Toes
	local legs = {
		{ k = "FL", x = -0.74, z = -0.88, footZ = 0.86 },
		{ k = "FR", x =  0.74, z = -0.88, footZ = 0.86 },
		{ k = "BL", x = -0.78, z =  0.94, footZ = 1.02 },
		{ k = "BR", x =  0.78, z =  0.94, footZ = 1.02 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.56, lg.z))
		c.part(j, "Leg_" .. lg.k, V3(0.64, 0.94, 0.68), CF(0, -0.44, 0), snow)
		c.part(j, "Hoof_" .. lg.k, V3(0.74, 0.36, lg.footZ), CF(0, -1.10, -0.14), softGray)
		-- Pastel 3-toe accents (pink, mint, pink)
		c.part(j, "ToeA_" .. lg.k, V3(0.20, 0.24, 0.16), CF(-0.22, -1.15, -0.14 - lg.footZ * 0.5), pink, Enum.Material.SmoothPlastic, false)
		c.part(j, "ToeB_" .. lg.k, V3(0.22, 0.24, 0.16), CF(0, -1.15, -0.14 - lg.footZ * 0.5), mint, Enum.Material.SmoothPlastic, false)
		c.part(j, "ToeC_" .. lg.k, V3(0.20, 0.24, 0.16), CF(0.22, -1.15, -0.14 - lg.footZ * 0.5), pink, Enum.Material.SmoothPlastic, false)
	end

	-- Adorable Bunny Head + Very Tall Upright Pink-Lined Ears + Daisy Flower
	local head = c.joint("Head", V3(0, 0.64, -1.20))
	c.part(head, "HeadMain", V3(2.12, 1.66, 1.78), CF(0, 0.82, -0.22), snow)
	c.part(head, "CheekL", V3(0.30, 0.72, 1.15), CF(-1.14, 0.56, -0.26), snow)
	c.part(head, "CheekR", V3(0.30, 0.72, 1.15), CF(1.14, 0.56, -0.26), snow)
	c.part(head, "Muzzle", V3(0.92, 0.58, 0.44), CF(0, 0.46, -1.24), cream, Enum.Material.Plastic, false)
	c.part(head, "Nose", V3(0.38, 0.26, 0.22), CF(0, 0.62, -1.48), pink, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.54, 0.94, -1.12, 0.38, eyeBlack, false)

	-- Very tall upright stepped white ears with bright pink inner strips
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local tiltZ = side * -9
		c.part(head, "EarShaft_" .. tag, V3(0.56, 2.18, 0.42), CF(side * 0.56, 2.66, -0.16) * ANG(-6, 0, tiltZ), snow)
		c.part(head, "EarTip_" .. tag, V3(0.42, 0.46, 0.38), CF(side * 0.74, 3.86, -0.02) * ANG(-6, 0, tiltZ), snow)
		c.part(head, "EarInner_" .. tag, V3(0.28, 1.88, 0.14), CF(side * 0.58, 2.68, -0.34) * ANG(-6, 0, tiltZ), pink, Enum.Material.SmoothPlastic, false)
	end

	-- Cute Blocky Daisy Flower at base of right ear
	c.part(head, "DaisyCenter", V3(0.28, 0.28, 0.18), CF(0.88, 1.66, -0.84) * ANG(0, -18, 0), daisyYellow, Enum.Material.SmoothPlastic, false)
	c.part(head, "DaisyPetalsH", V3(0.68, 0.24, 0.14), CF(0.88, 1.66, -0.80) * ANG(0, -18, 0), snow, Enum.Material.SmoothPlastic, false)
	c.part(head, "DaisyPetalsV", V3(0.24, 0.68, 0.14), CF(0.88, 1.66, -0.80) * ANG(0, -18, 0), snow, Enum.Material.SmoothPlastic, false)

	-- Oversized Fluffy Round Stepped-Voxel Cotton-Ball Tail
	local tail = c.joint("Tail", V3(0, 0.42, 1.34))
	c.part(tail, "CottonCore", V3(1.16, 1.16, 1.16), CF(0, 0.36, 0.52), snow)
	c.part(tail, "CottonWide", V3(1.42, 0.84, 0.84), CF(0, 0.36, 0.52), snow)
	c.part(tail, "CottonTall", V3(0.84, 1.42, 0.84), CF(0, 0.36, 0.52), softGray)
	c.part(tail, "CottonBack", V3(0.84, 0.84, 1.42), CF(0, 0.36, 0.52), snow)

	return c.rig
end

----------------------------------------------------------------------
-- #4 FOX (Uncommon) — Vibrant orange forest fox, white cheek tufts,
-- black-tipped ears & black sock paws, huge white-tipped bushy tail
----------------------------------------------------------------------
BUILDERS.Fox = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.04, 2.02)
	local orange = Color3.fromRGB(238, 114, 34)
	local orangeHi = Color3.fromRGB(252, 146, 56)
	local white = Color3.fromRGB(250, 250, 252)
	local charcoal = Color3.fromRGB(42, 38, 38)
	local earPeach = Color3.fromRGB(242, 192, 146)

	-- Sleek Orange Body + Crisp White Chest Bib & Belly
	c.body("Torso", V3(1.92, 1.42, 2.96), CF(0, 0, 0), orange)
	c.body("Belly", V3(1.32, 0.28, 2.3), CF(0, -0.66, 0), white)
	c.body("ChestBibA", V3(1.36, 1.06, 0.42), CF(0, -0.06, -1.52), white)
	c.body("ChestBibB", V3(0.92, 0.68, 0.32), CF(0, -0.26, -1.66), white)

	-- 4 Sleek Fox Legs with Charcoal-Black Socks
	local legs = {
		{ k = "FL", x = -0.70, z = -1.04 },
		{ k = "FR", x =  0.70, z = -1.04 },
		{ k = "BL", x = -0.70, z =  1.06 },
		{ k = "BR", x =  0.70, z =  1.06 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.56, lg.z))
		c.part(j, "UpperLeg_" .. lg.k, V3(0.56, 0.72, 0.62), CF(0, -0.26, 0), orange)
		c.part(j, "Sock_" .. lg.k, V3(0.52, 0.68, 0.56), CF(0, -0.88, 0), charcoal)
		c.part(j, "Hoof_" .. lg.k, V3(0.58, 0.32, 0.74), CF(0, -1.30, -0.10), charcoal)
	end

	-- Expressive Fox Head + Fluffy White Cheek Tufts + Pointed Snout + Black-Tipped Ears
	local head = c.joint("Head", V3(0, 0.66, -1.36))
	c.part(head, "HeadMain", V3(2.04, 1.56, 1.68), CF(0, 0.78, -0.22), orange)
	-- Fluffy stepped white cheek fur flares
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "CheekFluffA_" .. tag, V3(0.46, 0.76, 1.06), CF(side * 1.12, 0.48, -0.44), white)
		c.part(head, "CheekFluffB_" .. tag, V3(0.32, 0.46, 0.64), CF(side * 1.36, 0.42, -0.46), white)
		-- Pointed orange ears with peach interior & charcoal-black tips
		c.part(head, "EarBase_" .. tag, V3(0.58, 0.62, 0.46), CF(side * 0.68, 1.82, -0.18) * ANG(0, 0, side * -6), orange)
		c.part(head, "EarInner_" .. tag, V3(0.34, 0.52, 0.16), CF(side * 0.68, 1.86, -0.36) * ANG(0, 0, side * -6), earPeach, Enum.Material.SmoothPlastic, false)
		c.part(head, "EarTip_" .. tag, V3(0.44, 0.48, 0.40), CF(side * 0.74, 2.30, -0.18) * ANG(0, 0, side * -6), charcoal)
	end
	-- Sleek pointed fox snout (orange bridge over crisp white jaw + black nose)
	c.part(head, "SnoutTop", V3(0.84, 0.42, 0.94), CF(0, 0.54, -1.36), orangeHi)
	c.part(head, "SnoutJaw", V3(0.92, 0.30, 0.88), CF(0, 0.24, -1.34), white)
	c.part(head, "Nose", V3(0.38, 0.28, 0.24), CF(0, 0.54, -1.86), charcoal, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.50, 0.92, -1.08, 0.38, charcoal, false)

	-- HUGE Lush Multi-Layered Stepped-Voxel Orange Bushy Tail with Bright White Tip!
	local tail = c.joint("Tail", V3(0, 0.36, 1.42))
	c.part(tail, "TailBase", V3(0.86, 0.86, 0.88), CF(0, 0.32, 0.38) * ANG(32, 0, 0), orange)
	c.part(tail, "TailMidA", V3(1.26, 1.18, 1.12), CF(0, 0.92, 0.96) * ANG(40, 0, 0), orange)
	c.part(tail, "TailMidB", V3(1.12, 1.06, 0.92), CF(0, 1.54, 1.48) * ANG(44, 0, 0), orangeHi)
	c.part(tail, "TailWhiteA", V3(0.96, 0.92, 0.86), CF(0, 2.08, 1.94) * ANG(46, 0, 0), white)
	c.part(tail, "TailWhiteTip", V3(0.62, 0.62, 0.68), CF(0, 2.52, 2.34) * ANG(48, 0, 0), white)

	return c.rig
end

----------------------------------------------------------------------
-- #5 WOLF (Rare) — Noble silver-slate timber wolf, fluffy layered pale-silver
-- neck ruff, fierce glowing ice-blue eyes, charcoal dorsal stripe & bushy tail
----------------------------------------------------------------------
BUILDERS.Wolf = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.15, 2.26)
	local slate = Color3.fromRGB(118, 130, 144)
	local slateDark = Color3.fromRGB(72, 80, 92)
	local silver = Color3.fromRGB(204, 214, 224)
	local silverLight = Color3.fromRGB(224, 232, 240)
	local pawDark = Color3.fromRGB(54, 60, 70)
	local iceEye = Color3.fromRGB(142, 228, 255)

	-- Athletic Slate Torso + Dark Dorsal Stripe + Multi-Layered Silver Neck Ruff!
	local torso = c.body("Torso", V3(2.04, 1.54, 3.36), CF(0, 0, 0), slate)
	c.body("Belly", V3(1.48, 0.30, 2.55), CF(0, -0.68, 0.04), silver)
	c.body("DorsalStripeA", V3(1.16, 0.24, 1.85), CF(0, 0.78, 0.42), slateDark)
	c.body("DorsalStripeB", V3(0.76, 0.20, 0.85), CF(0, 0.80, -0.65), slateDark)
	-- Fluffy stepped pale-silver mane ruff around chest & shoulders
	c.body("RuffChestA", V3(1.76, 1.48, 0.78), CF(0, 0.04, -1.62), silverLight)
	c.body("RuffChestB", V3(1.24, 1.02, 0.56), CF(0, -0.22, -1.96), silver)
	c.body("RuffCollarTop", V3(2.22, 0.72, 1.18), CF(0, 0.84, -1.16) * ANG(12, 0, 0), silver)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.body("RuffFlank_" .. tag, V3(0.56, 1.24, 1.18), CF(side * 1.14, 0.24, -1.24) * ANG(0, side * -12, 0), silverLight)
		c.body("RuffSpike_" .. tag, V3(0.42, 0.68, 0.64), CF(side * 1.28, 0.58, -0.96) * ANG(-16, 0, side * -14), silver)
	end
	c.aura(torso, "Soft", iceEye)

	-- 4 Tall Athletic Wolf Legs with Dark Charcoal Paws
	local legs = {
		{ k = "FL", x = -0.74, z = -1.12 },
		{ k = "FR", x =  0.74, z = -1.12 },
		{ k = "BL", x = -0.76, z =  1.22 },
		{ k = "BR", x =  0.76, z =  1.22 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.56, lg.z))
		c.part(j, "Thigh_" .. lg.k, V3(0.64, 0.86, 0.78), CF(0, -0.32, 0), slate)
		c.part(j, "Shin_" .. lg.k, V3(0.54, 0.86, 0.58), CF(0, -1.04, 0.04), slateDark)
		c.part(j, "Hoof_" .. lg.k, V3(0.66, 0.36, 0.84), CF(0, -1.52, -0.10), pawDark)
	end

	-- Angular Noble Wolf Head + Fierce Glowing Ice-Blue Eyes + Sharp Stepped Ears
	local head = c.joint("Head", V3(0, 0.84, -1.52))
	c.part(head, "HeadMain", V3(1.96, 1.56, 1.82), CF(0, 0.78, -0.26), slate)
	c.part(head, "HeadCrown", V3(1.58, 0.26, 1.48), CF(0, 1.62, -0.22), slateDark)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "CheekRuff_" .. tag, V3(0.42, 0.86, 1.05), CF(side * 1.06, 0.44, -0.28), silverLight)
		c.part(head, "EarBase_" .. tag, V3(0.52, 0.68, 0.44), CF(side * 0.62, 1.86, -0.18) * ANG(0, 0, side * -5), slate)
		c.part(head, "EarTip_" .. tag, V3(0.34, 0.48, 0.34), CF(side * 0.66, 2.38, -0.18) * ANG(0, 0, side * -5), slateDark)
		c.part(head, "EarInner_" .. tag, V3(0.28, 0.58, 0.14), CF(side * 0.62, 1.92, -0.36) * ANG(0, 0, side * -5), silverLight, Enum.Material.SmoothPlastic, false)
	end
	-- Longer tapered wolf muzzle
	c.part(head, "SnoutTop", V3(0.92, 0.50, 1.16), CF(0, 0.56, -1.54), slate)
	c.part(head, "SnoutJaw", V3(0.84, 0.30, 1.04), CF(0, 0.22, -1.48), silver)
	c.part(head, "Nose", V3(0.42, 0.30, 0.26), CF(0, 0.60, -2.14), pawDark, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.48, 0.96, -1.16, 0.34, iceEye, true, silverLight, 14)

	-- Long Proud Stepped Wolf Tail (charcoal top, silver underside)
	local tail = c.joint("Tail", V3(0, 0.34, 1.62))
	c.part(tail, "TailBase", V3(0.76, 0.72, 0.92), CF(0, -0.06, 0.44) * ANG(-16, 0, 0), slateDark)
	c.part(tail, "TailMid", V3(0.84, 0.78, 1.12), CF(0, -0.34, 1.24) * ANG(-24, 0, 0), slate)
	c.part(tail, "TailUnder", V3(0.68, 0.36, 1.15), CF(0, -0.62, 1.32) * ANG(-24, 0, 0), silver)
	c.part(tail, "TailTip", V3(0.56, 0.54, 0.86), CF(0, -0.58, 2.02) * ANG(-12, 0, 0), silverLight)

	return c.rig
end

----------------------------------------------------------------------
-- #6 BEAR (Rare) — Big chunky chocolate-brown grizzly bear, shoulder hump,
-- pale-tan muzzle & chest, ivory claws, forest-green adventurer harness + gold buckle
----------------------------------------------------------------------
BUILDERS.Bear = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.22, 2.12)
	local brown = Color3.fromRGB(124, 74, 42)
	local brownDark = Color3.fromRGB(84, 46, 24)
	local brownWarm = Color3.fromRGB(152, 96, 58)
	local tan = Color3.fromRGB(228, 192, 148)
	local ivory = Color3.fromRGB(240, 230, 204)
	local harnessGreen = Color3.fromRGB(58, 134, 62)
	local buckleGold = Color3.fromRGB(255, 208, 62)
	local noseBlack = Color3.fromRGB(26, 20, 18)

	-- Massive Broad Grizzly Torso + Shoulder Hump + Forest Harness & Gold Buckle
	local torso = c.body("Torso", V3(2.62, 1.88, 3.44), CF(0, 0, 0), brown)
	c.body("ShoulderHump", V3(2.74, 0.72, 1.72), CF(0, 1.04, -0.56), brownDark)
	c.body("ChestFluff", V3(1.82, 1.34, 0.52), CF(0, -0.14, -1.78), tan)
	c.body("Belly", V3(1.88, 0.40, 2.38), CF(0, -0.92, 0.04), tan)
	c.body("CollarStrap", V3(2.78, 0.42, 0.48), CF(0, 0.14, -1.46), harnessGreen)
	c.body("CollarChest", V3(0.56, 1.62, 0.42), CF(0, 0.16, -1.72), harnessGreen)
	c.body("CollarBuckle", V3(0.72, 0.58, 0.28), CF(0, 0.04, -1.92), buckleGold, Enum.Material.Metal, false)
	c.aura(torso, "Soft", Color3.fromRGB(255, 212, 118))

	-- 4 Thick Powerful Bear Legs with Dark Paws & 3 Crisp Ivory Claws!
	local legs = {
		{ k = "FL", x = -0.92, z = -1.08 },
		{ k = "FR", x =  0.92, z = -1.08 },
		{ k = "BL", x = -0.94, z =  1.16 },
		{ k = "BR", x =  0.94, z =  1.16 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.62, lg.z))
		c.part(j, "UpperLeg_" .. lg.k, V3(0.96, 1.08, 1.04), CF(0, -0.42, 0), brown)
		c.part(j, "Hoof_" .. lg.k, V3(1.04, 0.58, 1.18), CF(0, -1.21, -0.08), brownDark)
		for ci, cx in ipairs({ -0.28, 0, 0.28 }) do
			c.part(j, string.format("Claw%d_%s", ci, lg.k), V3(0.18, 0.24, 0.28), CF(cx, -1.36, -0.74), ivory, Enum.Material.SmoothPlastic, false)
		end
	end

	-- Big Expressive Boxy Grizzly Head + Round Ears + Tan Muzzle + Crisp Eyes
	local head = c.joint("Head", V3(0, 0.78, -1.66))
	c.part(head, "HeadMain", V3(2.34, 1.92, 2.02), CF(0, 0.88, -0.34), brown)
	c.part(head, "CheekL", V3(0.32, 0.88, 1.24), CF(-1.24, 0.62, -0.26), brownWarm)
	c.part(head, "CheekR", V3(0.32, 0.88, 1.24), CF(1.24, 0.62, -0.26), brownWarm)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "EarOuter_" .. tag, V3(0.70, 0.68, 0.46), CF(side * 0.90, 1.98, -0.22), brownDark)
		c.part(head, "EarInner_" .. tag, V3(0.38, 0.38, 0.18), CF(side * 0.90, 1.96, -0.40), tan, Enum.Material.SmoothPlastic, false)
	end
	c.part(head, "Muzzle", V3(1.24, 0.82, 0.78), CF(0, 0.50, -1.56), tan)
	c.part(head, "Nose", V3(0.58, 0.38, 0.28), CF(0, 0.76, -1.96), noseBlack, Enum.Material.SmoothPlastic, false)
	c.part(head, "MouthLine", V3(0.62, 0.10, 0.12), CF(0, 0.26, -1.94), brownDark, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.62, 1.12, -1.36, 0.38, noseBlack, false, brownDark, 8)

	-- Cute Round Stubby Bear Tail
	local tail = c.joint("Tail", V3(0, 0.26, 1.68))
	c.part(tail, "TailPuff", V3(0.76, 0.76, 0.68), CF(0, 0.14, 0.30), brownDark)

	return c.rig
end

----------------------------------------------------------------------
-- #7 GOLDEN LION (Epic) — Regal golden lion, massive multi-layered sunlit-gold
-- & burnt-amber radial stud mane, miniature golden royal crown, tufted tail
----------------------------------------------------------------------
BUILDERS.GoldenLion = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.26, 2.26)
	local goldBody = Color3.fromRGB(246, 184, 44)
	local goldLight = Color3.fromRGB(255, 214, 82)
	local amberMid = Color3.fromRGB(218, 134, 28)
	local amberDark = Color3.fromRGB(168, 88, 22)
	local cream = Color3.fromRGB(250, 226, 178)
	local bronze = Color3.fromRGB(114, 66, 24)
	local crownGold = Color3.fromRGB(255, 222, 66)
	local eyeGold = Color3.fromRGB(255, 232, 92)

	-- Regal Muscular Golden Body + Huge Outer Radial Mane Collar!
	local torso = c.body("Torso", V3(2.24, 1.68, 3.44), CF(0, 0, 0), goldBody)
	c.body("Belly", V3(1.62, 0.34, 2.5), CF(0, -0.74, 0.06), cream)
	c.body("ManeChestCore", V3(2.54, 2.12, 0.98), CF(0, 0.32, -1.52), amberMid)
	-- Outer radial mane petals (10 layered golden & deep-amber stud tufts fanning around chest/shoulders!)
	local outerAngles = { -150, -115, -80, -45, -15, 15, 45, 80, 115, 150 }
	for i, deg in ipairs(outerAngles) do
		local rad = math.rad(deg)
		local mx = math.sin(rad) * 1.66
		local my = 0.68 + math.cos(rad) * 1.50
		local col = (i % 2 == 0) and amberDark or amberMid
		c.body("ManeOuter_" .. i, V3(0.92, 1.02, 1.08), CF(mx, my, -1.40) * ANG(0, 0, -deg), col)
	end
	c.aura(torso, "Gold", crownGold)

	-- 4 Muscular Golden Legs with Dark-Bronze Clawed Paws
	local legs = {
		{ k = "FL", x = -0.82, z = -1.12 },
		{ k = "FR", x =  0.82, z = -1.12 },
		{ k = "BL", x = -0.82, z =  1.22 },
		{ k = "BR", x =  0.82, z =  1.22 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.58, lg.z))
		c.part(j, "UpperLeg_" .. lg.k, V3(0.76, 0.94, 0.84), CF(0, -0.38, 0), goldBody)
		c.part(j, "LowerLeg_" .. lg.k, V3(0.66, 0.72, 0.68), CF(0, -1.06, 0), goldLight)
		c.part(j, "Hoof_" .. lg.k, V3(0.82, 0.42, 0.98), CF(0, -1.47, -0.14), bronze)
	end

	-- Proud Golden Lion Head + Dynamic Inner Sunburst Mane + Royal Gold Crown!
	local head = c.joint("Head", V3(0, 0.88, -1.66))
	c.part(head, "HeadMain", V3(2.04, 1.76, 1.78), CF(0, 0.72, -0.34), goldBody)
	-- Inner golden mane halo attached to Head joint so it turns with the face
	local innerAngles = { -160, -120, -80, -40, 0, 40, 80, 120, 160 }
	for i, deg in ipairs(innerAngles) do
		local rad = math.rad(deg)
		local mx = math.sin(rad) * 1.28
		local my = 0.72 + math.cos(rad) * 1.18
		local col = (i % 2 == 0) and goldLight or amberMid
		c.part(head, "ManeInner_" .. i, V3(0.76, 0.84, 0.74), CF(mx, my, -0.16) * ANG(0, 0, -deg), col)
	end
	-- Round lion ears peeking out of the golden mane
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "EarOuter_" .. tag, V3(0.56, 0.56, 0.44), CF(side * 0.84, 1.66, -0.44), goldBody)
		c.part(head, "EarInner_" .. tag, V3(0.30, 0.30, 0.16), CF(side * 0.84, 1.64, -0.60), amberDark, Enum.Material.SmoothPlastic, false)
	end
	-- Gleaming Miniature Blocky Golden Royal Crown perched between ears!
	c.part(head, "CrownBand", V3(1.06, 0.30, 0.92), CF(0, 2.22, -0.24), crownGold, Enum.Material.Metal, false)
	for ci, cx in ipairs({ -0.40, 0, 0.40 }) do
		local h = (cx == 0) and 0.46 or 0.34
		c.part(head, "CrownPeakF_" .. ci, V3(0.24, h, 0.22), CF(cx, 2.38 + h * 0.35, -0.60), crownGold, Enum.Material.Metal, false)
	end
	c.part(head, "CrownGem", V3(0.20, 0.20, 0.14), CF(0, 2.24, -0.72), Color3.fromRGB(255, 248, 178), Enum.Material.Neon, false)
	-- Cream Lion Muzzle + Dark Bronze Nose + Glowing Golden Eyes
	c.part(head, "Muzzle", V3(1.06, 0.74, 0.66), CF(0, 0.40, -1.42), cream)
	c.part(head, "Nose", V3(0.50, 0.30, 0.24), CF(0, 0.64, -1.78), bronze, Enum.Material.SmoothPlastic, false)
	c.part(head, "MouthVert", V3(0.08, 0.24, 0.10), CF(0, 0.38, -1.76), bronze, Enum.Material.SmoothPlastic, false)
	c.part(head, "MouthLine", V3(0.54, 0.09, 0.10), CF(0, 0.24, -1.76), bronze, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.50, 0.96, -1.24, 0.36, eyeGold, true, goldLight, 14)

	-- Long Slender Arched Lion Tail with Fluffy Burnt-Amber Tuft!
	local tail = c.joint("Tail", V3(0, 0.42, 1.66))
	c.part(tail, "Tail1", V3(0.32, 0.32, 0.88), CF(0, 0.16, 0.40) * ANG(22, 0, 0), goldBody)
	c.part(tail, "Tail2", V3(0.30, 0.84, 0.30), CF(0, 0.66, 0.84) * ANG(16, 0, 0), goldBody)
	c.part(tail, "Tail3", V3(0.28, 0.76, 0.28), CF(0, 1.38, 1.02) * ANG(10, 0, 0), goldLight)
	c.part(tail, "TailTuftA", V3(0.68, 0.72, 0.68), CF(0, 1.96, 1.24) * ANG(26, 0, 0), amberMid)
	c.part(tail, "TailTuftB", V3(0.48, 0.56, 0.48), CF(0, 2.42, 1.46) * ANG(28, 0, 0), amberDark)

	return c.rig
end

----------------------------------------------------------------------
-- #8 FROST WOLF (Epic) — Glacial icy-blue & snow-white wolf with spiky frost mane,
-- jagged glowing cyan ice crystal spikes on shoulders/back/tail, neon-cyan eyes
----------------------------------------------------------------------
BUILDERS.FrostWolf = function(name: string): ArticulatedRig
	local c = createCtx(name, 1.25, 2.30)
	local frostBlue = Color3.fromRGB(122, 178, 224)
	local frostPale = Color3.fromRGB(186, 218, 244)
	local snow = Color3.fromRGB(238, 248, 255)
	local sapphire = Color3.fromRGB(40, 86, 158)
	local iceCyan = Color3.fromRGB(116, 244, 255)
	local iceCore = Color3.fromRGB(214, 254, 255)

	-- Sleek Icy Wolf Torso + Spiky Snow Mane + Jagged Translucent Glowing Ice Crystals!
	local torso = c.body("Torso", V3(2.10, 1.56, 3.44), CF(0, 0, 0), frostBlue)
	c.body("Belly", V3(1.52, 0.32, 2.6), CF(0, -0.68, 0), snow)
	c.body("ManeChestA", V3(1.86, 1.52, 0.82), CF(0, 0.04, -1.66), snow)
	c.body("ManeChestB", V3(1.32, 1.04, 0.54), CF(0, -0.24, -2.02), frostPale)
	c.body("ManeCollar", V3(2.26, 0.78, 1.22), CF(0, 0.82, -1.16) * ANG(12, 0, 0), snow)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.body("ManeFlank_" .. tag, V3(0.54, 1.22, 1.18), CF(side * 1.16, 0.26, -1.26) * ANG(0, side * -12, 0), snow)
		-- Jagged glowing cyan shoulder ice crystal clusters!
		c.body("CrystalShA_" .. tag, V3(0.42, 1.48, 0.42), CF(side * 1.18, 1.12, -0.78) * ANG(-22, 0, side * -26), iceCyan, Enum.Material.Neon, false, 0.14)
		c.body("CrystalShB_" .. tag, V3(0.32, 0.96, 0.32), CF(side * 1.38, 0.82, -0.44) * ANG(-16, 0, side * -38), iceCore, Enum.Material.Neon, false, 0.22)
	end
	-- Dramatic jagged glowing ice crystal spines erupting along the neck & back!
	c.body("CrystalSpine1", V3(0.48, 1.92, 0.48), CF(0, 1.54, -0.76) * ANG(-24, 45, 0), iceCyan, Enum.Material.Neon, false, 0.12)
	c.body("CrystalSpine2", V3(0.38, 1.44, 0.38), CF(-0.34, 1.28, -0.24) * ANG(-28, 25, 14), iceCore, Enum.Material.Neon, false, 0.20)
	c.body("CrystalSpine3", V3(0.38, 1.36, 0.38), CF(0.34, 1.24, -0.08) * ANG(-26, -25, -14), iceCyan, Enum.Material.Neon, false, 0.16)
	c.body("CrystalSpine4", V3(0.34, 1.02, 0.34), CF(0, 1.08, 0.72) * ANG(-30, 45, 0), iceCyan, Enum.Material.Neon, false, 0.16)
	c.body("CrystalSpine5", V3(0.28, 0.78, 0.28), CF(0, 0.96, 1.24) * ANG(-34, 45, 0), iceCore, Enum.Material.Neon, false, 0.22)
	c.aura(torso, "Ice", iceCyan)

	-- 4 Athletic Frost Wolf Legs with Royal Sapphire Frozen Paws
	local legs = {
		{ k = "FL", x = -0.76, z = -1.16 },
		{ k = "FR", x =  0.76, z = -1.16 },
		{ k = "BL", x = -0.78, z =  1.24 },
		{ k = "BR", x =  0.78, z =  1.24 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.56, lg.z))
		c.part(j, "Thigh_" .. lg.k, V3(0.66, 0.88, 0.78), CF(0, -0.34, 0), frostBlue)
		c.part(j, "Shin_" .. lg.k, V3(0.56, 0.88, 0.58), CF(0, -1.06, 0.04), snow)
		c.part(j, "Hoof_" .. lg.k, V3(0.70, 0.38, 0.88), CF(0, -1.55, -0.10), sapphire)
	end

	-- Fierce Glacial Wolf Head + Blazing Neon-Cyan Eyes + Frost-Tipped Ears
	local head = c.joint("Head", V3(0, 0.86, -1.56))
	c.part(head, "HeadMain", V3(2.02, 1.58, 1.84), CF(0, 0.78, -0.26), frostPale)
	c.part(head, "HeadCrown", V3(1.64, 0.26, 1.48), CF(0, 1.64, -0.22), snow)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "CheekRuff_" .. tag, V3(0.46, 0.88, 1.06), CF(side * 1.10, 0.44, -0.28), snow)
		c.part(head, "EarBase_" .. tag, V3(0.52, 0.68, 0.44), CF(side * 0.64, 1.88, -0.18) * ANG(0, 0, side * -5), frostBlue)
		c.part(head, "EarTip_" .. tag, V3(0.36, 0.50, 0.34), CF(side * 0.68, 2.40, -0.18) * ANG(0, 0, side * -5), iceCyan, Enum.Material.Neon, false, 0.12)
		c.part(head, "EarInner_" .. tag, V3(0.28, 0.56, 0.14), CF(side * 0.64, 1.92, -0.36) * ANG(0, 0, side * -5), snow, Enum.Material.SmoothPlastic, false)
	end
	c.part(head, "SnoutTop", V3(0.92, 0.50, 1.18), CF(0, 0.56, -1.56), frostPale)
	c.part(head, "SnoutJaw", V3(0.84, 0.30, 1.06), CF(0, 0.22, -1.50), snow)
	c.part(head, "Nose", V3(0.42, 0.30, 0.26), CF(0, 0.60, -2.16), sapphire, Enum.Material.SmoothPlastic, false)
	c.eyes(head, 0.48, 0.96, -1.18, 0.36, iceCyan, true, snow, 16)

	-- Crystal-Tipped Frost Wolf Tail!
	local tail = c.joint("Tail", V3(0, 0.36, 1.66))
	c.part(tail, "TailBase", V3(0.78, 0.74, 0.92), CF(0, -0.02, 0.44) * ANG(-8, 0, 0), frostBlue)
	c.part(tail, "TailMid", V3(0.86, 0.80, 1.06), CF(0, -0.14, 1.24) * ANG(4, 0, 0), snow)
	c.part(tail, "TailCrystalC", V3(0.46, 0.46, 1.16), CF(0, 0.10, 2.04) * ANG(16, 0, 45), iceCyan, Enum.Material.Neon, false, 0.12)
	c.part(tail, "TailCrystalL", V3(0.32, 0.32, 0.84), CF(-0.34, 0.04, 1.88) * ANG(12, -18, 45), iceCore, Enum.Material.Neon, false, 0.20)
	c.part(tail, "TailCrystalR", V3(0.32, 0.32, 0.84), CF(0.34, 0.04, 1.88) * ANG(12, 18, 45), iceCore, Enum.Material.Neon, false, 0.20)

	return c.rig
end

----------------------------------------------------------------------
-- #9 BABY DRAGON (Legendary) — Emerald-green stud dragon with golden belly
-- scales, curved ivory horns, fiery-orange spine spikes & spade tail, huge bat wings
----------------------------------------------------------------------
BUILDERS.BabyDragon = function(name: string): ArticulatedRig
	-- Hovers +1.15*s (~1.45 studs) cleanly above the ground with 2-segment folding dragon wings!
	local c = createCtx(name, 1.26, 2.14, false, 1.15, 0.36, 4.4)
	local emerald = Color3.fromRGB(42, 148, 86)
	local emeraldHi = Color3.fromRGB(64, 184, 108)
	local emeraldDark = Color3.fromRGB(24, 96, 54)
	local scaleGold = Color3.fromRGB(246, 202, 74)
	local hornIvory = Color3.fromRGB(242, 224, 156)
	local flameOrange = Color3.fromRGB(255, 118, 34)
	local flameYellow = Color3.fromRGB(255, 226, 82)

	-- Emerald Dragon Body + Segmented Golden Belly Plates + Glowing Orange Spine Spikes!
	local torso = c.body("Torso", V3(2.22, 1.66, 3.34), CF(0, 0, 0), emerald)
	-- Layered stepped golden belly armor plates wrapping chest & belly
	c.body("BellyPlate1", V3(1.56, 0.34, 2.48), CF(0, -0.78, 0.04), scaleGold)
	c.body("BellyPlate2", V3(1.48, 0.62, 0.44), CF(0, -0.44, -1.66), scaleGold)
	c.body("BellyPlate3", V3(1.36, 0.64, 0.44), CF(0, 0.14, -1.78), scaleGold)
	c.body("BellyPlate4", V3(1.16, 0.56, 0.40), CF(0, 0.68, -1.76), scaleGold)
	-- Glowing fiery-orange spine spikes along back
	for i, sz in ipairs({ -0.96, -0.22, 0.52, 1.22 }) do
		local h = (i == 2) and 0.62 or 0.50
		c.body("SpineFlame_" .. i, V3(0.32, h, 0.36), CF(0, 0.86 + h * 0.35, sz) * ANG(-12, 0, 0), flameOrange, Enum.Material.Neon, false)
	end
	c.aura(torso, "Fire", flameOrange)

	-- 4 Sturdy Clawed Emerald Dragon Legs with 3 Sharp Golden-Ivory Claws!
	local legs = {
		{ k = "FL", x = -0.84, z = -1.04 },
		{ k = "FR", x =  0.84, z = -1.04 },
		{ k = "BL", x = -0.88, z =  1.12 },
		{ k = "BR", x =  0.88, z =  1.12 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.58, lg.z))
		c.part(j, "Thigh_" .. lg.k, V3(0.84, 0.96, 0.92), CF(0, -0.36, 0), emerald)
		c.part(j, "Shin_" .. lg.k, V3(0.76, 0.66, 0.82), CF(0, -1.02, -0.04), emeraldDark)
		c.part(j, "Hoof_" .. lg.k, V3(0.86, 0.34, 1.02), CF(0, -1.39, -0.14), emeraldDark)
		for ci, cx in ipairs({ -0.26, 0, 0.26 }) do
			c.part(j, string.format("Claw%d_%s", ci, lg.k), V3(0.18, 0.24, 0.32), CF(cx, -1.44, -0.74), hornIvory, Enum.Material.SmoothPlastic, false)
		end
	end

	-- Expressive Upright Dragon Neck + Blocky Head + Curved Ivory Horns + Glowing Amber Eyes!
	local head = c.joint("Head", V3(0, 0.84, -1.52))
	c.part(head, "NeckCore", V3(1.24, 1.18, 1.18), CF(0, 0.56, -0.16), emerald)
	c.part(head, "NeckBelly", V3(0.96, 1.06, 0.32), CF(0, 0.52, -0.78), scaleGold)
	c.part(head, "HeadMain", V3(2.14, 1.66, 1.84), CF(0, 1.68, -0.34), emerald)
	c.part(head, "HeadCrown", V3(1.72, 0.24, 1.48), CF(0, 2.58, -0.30), emeraldHi)
	-- Boxy dragon snout + tiny nostrils
	c.part(head, "Snout", V3(1.24, 0.82, 0.96), CF(0, 1.38, -1.58), emeraldHi)
	c.part(head, "NostrilL", V3(0.18, 0.20, 0.14), CF(-0.34, 1.54, -2.06), emeraldDark, Enum.Material.SmoothPlastic, false)
	c.part(head, "NostrilR", V3(0.18, 0.20, 0.14), CF(0.34, 1.54, -2.06), emeraldDark, Enum.Material.SmoothPlastic, false)
	-- Glowing fiery forehead crest tuft
	c.part(head, "CrownFlameC", V3(0.28, 0.54, 0.34), CF(0, 2.86, -0.38) * ANG(-12, 0, 0), flameOrange, Enum.Material.Neon, false)
	c.part(head, "CrownFlameTip", V3(0.18, 0.32, 0.22), CF(0, 3.16, -0.32) * ANG(-16, 0, 0), flameYellow, Enum.Material.Neon, false)
	-- Smooth curved stepped golden-ivory dragon horns + cheek spikes!
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "HornBase_" .. tag, V3(0.46, 0.72, 0.46), CF(side * 0.72, 2.74, -0.08) * ANG(-18, 0, side * -14), hornIvory)
		c.part(head, "HornMid_" .. tag, V3(0.36, 0.66, 0.36), CF(side * 0.88, 3.24, 0.12) * ANG(-26, 0, side * -18), hornIvory)
		c.part(head, "HornTip_" .. tag, V3(0.24, 0.48, 0.24), CF(side * 1.02, 3.66, 0.36) * ANG(-34, 0, side * -16), hornIvory, Enum.Material.SmoothPlastic, false)
		-- Cute small side cheek horns
		c.part(head, "CheekHornA_" .. tag, V3(0.56, 0.28, 0.28), CF(side * 1.24, 1.92, 0.04) * ANG(0, side * -18, side * 14), hornIvory)
		c.part(head, "CheekHornB_" .. tag, V3(0.46, 0.24, 0.24), CF(side * 1.20, 1.48, 0.04) * ANG(0, side * -16, side * -6), hornIvory)
	end
	c.eyes(head, 0.54, 1.82, -1.26, 0.42, flameYellow, true, emeraldHi, 14)

	-- HUGE 2-Segment Articulated Folding Bat-Style Dragon Wings (WingL/R -> WingTipL/R elbow wrist!)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local wj = c.joint("Wing" .. tag, V3(side * 1.04, 0.68, -0.24))
		-- Inner wing arm bone & inner golden membrane
		c.part(wj, "WingArmIn_" .. tag, V3(1.52, 0.38, 0.40), CF(side * 0.72, 0.36, 0.06) * ANG(0, 0, side * 24), emeraldDark)
		c.part(wj, "WingMemA_" .. tag, V3(1.54, 1.24, 0.18), CF(side * 0.78, -0.18, 0.16) * ANG(0, 0, side * 8), scaleGold)
		c.part(wj, "WingFinger1_" .. tag, V3(1.26, 0.20, 0.24), CF(side * 1.22, -0.16, 0.16) * ANG(0, 0, side * -68), emeraldDark)

		-- Outer folding wingtip (child of WingL/R — bends & whips realistically at the wrist!)
		local wt = c.joint("WingTip" .. tag, V3(side * 1.36, 0.64, 0.08), "Wing" .. tag)
		c.part(wt, "WingTipClaw_" .. tag, V3(0.32, 0.46, 0.30), CF(0, 0.24, 0) * ANG(0, 0, side * -10), hornIvory, Enum.Material.SmoothPlastic, false)
		c.part(wt, "WingArmOut_" .. tag, V3(1.96, 0.34, 0.36), CF(side * 0.88, -0.12, 0.08) * ANG(0, 0, side * -12), emeraldDark)
		c.part(wt, "WingMemB_" .. tag, V3(1.52, 1.28, 0.18), CF(side * 0.56, -0.66, 0.12) * ANG(0, 0, side * -14), scaleGold)
		c.part(wt, "WingMemC_" .. tag, V3(1.06, 0.94, 0.18), CF(side * 1.40, -0.74, 0.16) * ANG(0, 0, side * -22), scaleGold)
		c.part(wt, "WingFinger2_" .. tag, V3(1.48, 0.20, 0.24), CF(side * 0.42, -0.62, 0.12) * ANG(0, 0, side * -44), emeraldDark)
		c.part(wt, "WingFinger3_" .. tag, V3(1.56, 0.20, 0.24), CF(side * 0.98, -0.54, 0.14) * ANG(0, 0, side * -24), emeraldDark)
	end

	-- Long Curved Dragon Tail with Glowing Orange Spine Spikes & Diamond Flame Spade Tip!
	local tail = c.joint("Tail", V3(0, 0.18, 1.64))
	c.part(tail, "Tail1", V3(0.96, 0.88, 1.02), CF(0, -0.06, 0.48) * ANG(-8, 0, 0), emerald)
	c.part(tail, "Tail2", V3(0.76, 0.72, 1.04), CF(0, 0.04, 1.36) * ANG(12, 0, 0), emerald)
	c.part(tail, "Tail3", V3(0.58, 0.56, 0.96), CF(0, 0.36, 2.18) * ANG(26, 0, 0), emeraldDark)
	c.part(tail, "Tail4", V3(0.44, 0.44, 0.84), CF(0, 0.82, 2.84) * ANG(38, 0, 0), emerald)
	-- Glowing spine spikes along tail
	c.part(tail, "TailSpike1", V3(0.24, 0.38, 0.26), CF(0, 0.44, 0.52), flameOrange, Enum.Material.Neon, false)
	c.part(tail, "TailSpike2", V3(0.22, 0.36, 0.24), CF(0, 0.50, 1.36), flameOrange, Enum.Material.Neon, false)
	c.part(tail, "TailSpike3", V3(0.20, 0.34, 0.22), CF(0, 0.78, 2.14), flameOrange, Enum.Material.Neon, false)
	-- Blazing diamond spade flame tip!
	c.part(tail, "TailFlameOuter", V3(0.86, 0.86, 0.28), CF(0, 1.38, 3.32) * ANG(40, 0, 45), flameOrange, Enum.Material.Neon, false)
	c.part(tail, "TailFlameCore", V3(0.46, 0.46, 0.34), CF(0, 1.38, 3.32) * ANG(40, 0, 45), flameYellow, Enum.Material.Neon, false)

	return c.rig
end

----------------------------------------------------------------------
-- #10 PHOENIX (Legendary) — TRUE 2-LEGGED MAJESTIC FIREBIRD!
-- Crimson-orange-gold bird body on 2 strong golden talons, curved golden beak,
-- 3-plume flame crest, HUGE layered fire wings, long cascading fire-feather tail
----------------------------------------------------------------------
BUILDERS.Phoenix = function(name: string): ArticulatedRig
	-- isBird = true, hovers +1.55*s (~2.0 studs) majestically above ground with 2-segment folding fire wings!
	local c = createCtx(name, 1.30, 2.48, true, 1.55, 0.44, 4.8)
	local crimson = Color3.fromRGB(208, 44, 30)
	local scarlet = Color3.fromRGB(238, 76, 34)
	local orange = Color3.fromRGB(252, 136, 30)
	local gold = Color3.fromRGB(255, 198, 48)
	local flameYellow = Color3.fromRGB(255, 238, 96)
	local beakGold = Color3.fromRGB(244, 186, 44)

	-- Sculpted Avian Firebird Torso ("Torso" kept cleanly horizontal for RiderPose saddle!)
	local torso = c.body("Torso", V3(2.04, 1.58, 2.92), CF(0, 0.14, 0.04), crimson)
	c.body("BackPlumage", V3(1.76, 0.42, 2.18), CF(0, 0.92, 0.18), scarlet)
	-- Proud stepped golden-amber & fiery-orange chest plumage thrust forward!
	c.body("ChestGoldA", V3(1.56, 1.24, 0.68), CF(0, 0.12, -1.48), gold)
	c.body("ChestGoldB", V3(1.16, 0.92, 0.56), CF(0, -0.08, -1.78), orange)
	c.body("ChestGoldC", V3(0.84, 0.66, 0.40), CF(0, 0.56, -1.66), gold)
	c.body("BellyPlumage", V3(1.52, 0.44, 2.12), CF(0, -0.68, 0.06), orange)
	c.aura(torso, "Fire", orange)

	-- 2 TRUE AVIAN LEGS (FL & FR ONLY — NO BL/BR!) with Feathered Thighs & Splayed Golden Talons!
	local legs = {
		{ k = "FL", x = -0.74 },
		{ k = "FR", x =  0.74 },
	}
	for _, lg in ipairs(legs) do
		local j = c.joint(lg.k, V3(lg.x, -0.56, 0.08))
		-- Feathered crimson drumstick thigh
		c.part(j, "Drumstick_" .. lg.k, V3(0.76, 0.86, 0.86), CF(0, -0.28, 0), crimson)
		-- Slender blocky golden bird leg shank
		c.part(j, "Shank_" .. lg.k, V3(0.38, 1.06, 0.42), CF(0, -1.16, 0.06) * ANG(-8, 0, 0), beakGold)
		-- Bird ankle + 3 forward-splayed golden talons + 1 rear spur claw (bottom flush at -1.92 below -0.56 = -2.48!)
		c.part(j, "TalonPad_" .. lg.k, V3(0.52, 0.30, 0.56), CF(0, -1.77, -0.02), beakGold)
		c.part(j, "ClawC_" .. lg.k, V3(0.24, 0.26, 0.72), CF(0, -1.79, -0.48), gold, Enum.Material.Plastic, false)
		c.part(j, "ClawL_" .. lg.k, V3(0.22, 0.24, 0.62), CF(-0.32, -1.79, -0.40) * ANG(0, 26, 0), gold, Enum.Material.Plastic, false)
		c.part(j, "ClawR_" .. lg.k, V3(0.22, 0.24, 0.62), CF(0.32, -1.79, -0.40) * ANG(0, -26, 0), gold, Enum.Material.Plastic, false)
		c.part(j, "ClawRear_" .. lg.k, V3(0.22, 0.24, 0.48), CF(0, -1.79, 0.38), gold, Enum.Material.Plastic, false)
	end

	-- Majestic Upright Firebird Neck + Eagle Head + Curved Golden Beak + Blazing 3-Plume Flame Crest!
	local head = c.joint("Head", V3(0, 0.78, -1.32))
	c.part(head, "NeckBase", V3(1.26, 0.96, 1.12), CF(0, 0.44, -0.14), scarlet)
	c.part(head, "NeckGold", V3(0.88, 0.88, 0.32), CF(0, 0.40, -0.66), gold)
	c.part(head, "HeadMain", V3(1.58, 1.38, 1.54), CF(0, 1.48, -0.24), scarlet)
	c.part(head, "HeadCheekL", V3(0.28, 0.68, 0.96), CF(-0.88, 1.30, -0.12), orange)
	c.part(head, "HeadCheekR", V3(0.28, 0.68, 0.96), CF(0.88, 1.30, -0.12), orange)
	-- Sculpted Curved Golden Eagle Beak!
	c.part(head, "BeakUpper", V3(0.68, 0.56, 0.88), CF(0, 1.38, -1.32), beakGold, Enum.Material.Plastic, false)
	c.part(head, "BeakHook", V3(0.50, 0.58, 0.42), CF(0, 1.08, -1.66) * ANG(-16, 0, 0), gold, Enum.Material.Plastic, false)
	c.part(head, "BeakLower", V3(0.52, 0.26, 0.62), CF(0, 1.08, -1.16), orange, Enum.Material.Plastic, false)
	-- Blazing 3-Plume Stepped Flame Head Crest sweeping up & back!
	c.part(head, "CrestMainA", V3(0.42, 0.88, 0.52), CF(0, 2.48, -0.12) * ANG(-26, 0, 0), orange)
	c.part(head, "CrestMainTip", V3(0.30, 0.68, 0.38), CF(0, 3.06, 0.16) * ANG(-34, 0, 0), flameYellow, Enum.Material.Neon, false)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(head, "CrestSideA_" .. tag, V3(0.32, 0.72, 0.42), CF(side * 0.46, 2.34, 0.04) * ANG(-32, 0, side * -18), orange)
		c.part(head, "CrestSideTip_" .. tag, V3(0.24, 0.56, 0.30), CF(side * 0.64, 2.78, 0.32) * ANG(-42, 0, side * -22), flameYellow, Enum.Material.Neon, false)
	end
	c.eyes(head, 0.46, 1.62, -1.02, 0.36, flameYellow, true, crimson, 16)

	-- HUGE 2-Segment Articulated Folding Firebird Wings (WingL/R -> WingTipL/R wrist whip!)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local wj = c.joint("Wing" .. tag, V3(side * 1.00, 0.64, -0.24))
		-- Inner crimson shoulder wing & secondary coverts
		c.part(wj, "WingBase_" .. tag, V3(1.78, 1.28, 0.46), CF(side * 0.84, 0.28, 0.10) * ANG(0, 0, side * 22), crimson)
		c.part(wj, "WingLower_" .. tag, V3(1.54, 0.94, 0.36), CF(side * 1.22, -0.26, 0.16) * ANG(0, 0, side * -6), crimson)
		-- Inner trailing feather attached to inner wing
		c.part(wj, "Feather5_" .. tag, V3(1.24, 0.54, 0.30), CF(side * 1.62, -0.56, 0.24) * ANG(0, 0, side * -22), orange)
		c.part(wj, "FeatherTip5_" .. tag, V3(0.72, 0.46, 0.24), CF(side * 2.22, -0.80, 0.24) * ANG(0, 0, side * -22), flameYellow, Enum.Material.Neon, false)

		-- Outer folding wingtip & 4 huge primary fire feathers (child of WingL/R — lags & whips on wingbeats!)
		local wt = c.joint("WingTip" .. tag, V3(side * 1.58, 0.60, 0.14), "Wing" .. tag)
		c.part(wt, "WingMid_" .. tag, V3(1.66, 1.18, 0.40), CF(side * 0.48, 0.24, 0.02) * ANG(0, 0, side * 26), scarlet)
		local featherSpecs = {
			{ x = 1.24, y = 1.06, len = 1.72, rot = 38, col = orange },
			{ x = 1.52, y = 0.48, len = 1.84, rot = 22, col = scarlet },
			{ x = 1.44, y = -0.14, len = 1.70, rot = 8, col = orange },
			{ x = 1.02, y = -0.68, len = 1.48, rot = -12, col = scarlet },
		}
		for fi, f in ipairs(featherSpecs) do
			c.part(wt, string.format("Feather%d_%s", fi, tag), V3(f.len, 0.56, 0.30), CF(side * f.x, f.y, 0.06 + fi * 0.025) * ANG(0, 0, side * f.rot), f.col)
			local rad = math.rad(f.rot)
			local tx = f.x + math.cos(rad) * (f.len * 0.52)
			local ty = f.y + math.sin(rad) * (f.len * 0.52)
			c.part(wt, string.format("FeatherTip%d_%s", fi, tag), V3(0.76, 0.48, 0.24), CF(side * tx, ty, 0.06 + fi * 0.025) * ANG(0, 0, side * f.rot), flameYellow, Enum.Material.Neon, false)
		end
	end

	-- 3 Long Cascading Layered Fire-Feather Tail Plumes!
	local tail = c.joint("Tail", V3(0, 0.12, 1.46))
	-- Center sweeping flame tail plume
	c.part(tail, "TailC1", V3(0.84, 0.42, 1.24), CF(0, -0.22, 0.56) * ANG(-22, 0, 0), crimson)
	c.part(tail, "TailC2", V3(0.68, 0.34, 1.28), CF(0, -0.68, 1.64) * ANG(-16, 0, 0), orange)
	c.part(tail, "TailCTip", V3(0.54, 0.28, 1.14), CF(0, -0.92, 2.74) * ANG(-4, 0, 0), flameYellow, Enum.Material.Neon, false)
	-- Left & right fanned cascading fire plumes
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		c.part(tail, "TailSide1_" .. tag, V3(0.56, 0.34, 1.12), CF(side * 0.64, -0.28, 0.58) * ANG(-20, side * 16, 0), scarlet)
		c.part(tail, "TailSide2_" .. tag, V3(0.46, 0.28, 1.16), CF(side * 1.06, -0.66, 1.58) * ANG(-14, side * 22, 0), orange)
		c.part(tail, "TailSideTip_" .. tag, V3(0.36, 0.24, 0.96), CF(side * 1.48, -0.84, 2.52) * ANG(-4, side * 26, 0), flameYellow, Enum.Material.Neon, false)
	end

	return c.rig
end

function ForestPetBuilders.Has(species: string): boolean
	return BUILDERS[species] ~= nil
end

function ForestPetBuilders.Build(name: string, species: string): ArticulatedRig
	local fn = BUILDERS[species] or BUILDERS.Puppy
	return fn(name)
end

return ForestPetBuilders

