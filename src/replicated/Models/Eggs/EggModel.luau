--!strict
-- The eggs: their names and colours, which egg a pet comes from, and the stud-block model.
-- Stage 01 Forest has 4 bespoke Egg Types:
--   MeadowEgg    (Puppy, Bunny, Bear, GoldenLion)
--   FrostwoodEgg (Cat, Fox, Wolf, FrostWolf)
--   DragonEgg    (Legendary — 100% BabyDragon)
--   PhoenixEgg   (Legendary — 100% Phoenix)
-- Every Stage 02 egg uses the one Ice Egg look.

local makeStudPart = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("StudPart"))

local EggModel = {}

EggModel.EGG_META = {
	MeadowEgg = { label = "Meadow Egg", color = Color3.fromRGB(124, 224, 92), stage = 1, legendary = false },
	FrostwoodEgg = { label = "Frostwood Egg", color = Color3.fromRGB(116, 232, 255), stage = 1, legendary = false },
	DragonEgg = { label = "Dragon Egg", color = Color3.fromRGB(68, 226, 124), stage = 1, legendary = true },
	PhoenixEgg = { label = "Phoenix Egg", color = Color3.fromRGB(255, 168, 48), stage = 1, legendary = true },
	DuneEgg = { label = "Dune Egg", color = Color3.fromRGB(246, 194, 88), stage = 2, legendary = false },
	OasisEgg = { label = "Oasis Egg", color = Color3.fromRGB(64, 224, 214), stage = 2, legendary = false },
	SolarEgg = { label = "Solar Egg", color = Color3.fromRGB(255, 226, 68), stage = 2, legendary = true },
}

local SPECIES_TO_FOREST_EGG: { [string]: string } = {
	Puppy = "MeadowEgg",
	Bunny = "MeadowEgg",
	Bear = "MeadowEgg",
	GoldenLion = "MeadowEgg",
	Cat = "FrostwoodEgg",
	Fox = "FrostwoodEgg",
	Wolf = "FrostwoodEgg",
	FrostWolf = "FrostwoodEgg",
	BabyDragon = "DragonEgg",
	Phoenix = "PhoenixEgg",
}

function EggModel.InferEggType(species: string?, stage: number?): string?
	if stage == 2 then
		return nil
	end
	if species and SPECIES_TO_FOREST_EGG[species] then
		return SPECIES_TO_FOREST_EGG[species]
	end
	return "MeadowEgg"
end

function EggModel.Build(name: string, scale: number?, stage: number?, eggType: string?): (Model, BasePart)
	local s = scale or 1.0
	local resolvedType = eggType
	if not resolvedType and (stage == nil or stage == 1) then
		resolvedType = "MeadowEgg"
	end

	local model = Instance.new("Model")
	model.Name = name

	local core = makeStudPart({
		name = "EggCore",
		size = Vector3.new(1, 1, 1) * s,
		color = Color3.fromRGB(255, 206, 62),
		studs = false,
		transparency = 1,
		parent = model,
	})
	model.PrimaryPart = core

	local function eggPart(pName: string, size: Vector3, localCF: CFrame, color: Color3, mat: Enum.Material?, studs: boolean?, tr: number?): Part
		local p = makeStudPart({
			name = pName,
			size = size * s,
			color = color,
			material = mat,
			studs = studs,
			transparency = tr,
			parent = model,
		})
		if tr and tr > 0 then
			p:SetAttribute("BaseTransparency", tr)
		end
		local pos = localCF.Position * s
		p.CFrame = core.CFrame * (CFrame.new(pos) * (localCF - localCF.Position))
		return p
	end

	local function ang(rx: number, ry: number, rz: number): CFrame
		return CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
	end

	local function buildSlices(palette: { Color3 })
		local slices = {
			{ y = -1.50, w = 1.66, h = 0.44, c = palette[1] },
			{ y = -1.08, w = 2.46, h = 0.45, c = palette[2] },
			{ y = -0.64, w = 2.94, h = 0.47, c = palette[3] },
			{ y = -0.18, w = 3.12, h = 0.48, c = palette[4] },
			{ y =  0.28, w = 2.96, h = 0.47, c = palette[5] },
			{ y =  0.72, w = 2.60, h = 0.45, c = palette[6] },
			{ y =  1.14, w = 2.05, h = 0.42, c = palette[7] },
			{ y =  1.52, w = 1.40, h = 0.38, c = palette[8] },
			{ y =  1.83, w = 0.84, h = 0.32, c = palette[9] },
		}
		for idx, sl in ipairs(slices) do
			eggPart("SliceA_" .. idx, Vector3.new(sl.w, sl.h, sl.w * 0.74), CFrame.new(0, sl.y, 0), sl.c)
			eggPart("SliceB_" .. idx, Vector3.new(sl.w * 0.74, sl.h, sl.w), CFrame.new(0, sl.y, 0), sl.c)
		end
	end

	local lightColor = Color3.fromRGB(255, 224, 118)
	local lightBright = 1.4
	local sparkA = Color3.fromRGB(255, 245, 160)
	local sparkB = Color3.fromRGB(160, 255, 195)
	local sparkRate = 10

	if resolvedType == "MeadowEgg" then
		-- Egg #1: Meadow Forest Egg (Warm Cream -> Meadow Green -> Leaf Emerald + Daisies + Leaf Sprout)
		local cream = Color3.fromRGB(246, 236, 202)
		local lime = Color3.fromRGB(134, 206, 86)
		local green = Color3.fromRGB(84, 174, 68)
		local leaf = Color3.fromRGB(54, 134, 52)
		local gold = Color3.fromRGB(248, 200, 66)
		local wood = Color3.fromRGB(138, 92, 48)
		local white = Color3.fromRGB(252, 252, 254)
		buildSlices({ cream, cream, lime, lime, green, green, leaf, leaf, wood })

		eggPart("VineBandA", Vector3.new(3.26, 0.32, 2.44), CFrame.new(0, -0.18, 0), gold, Enum.Material.Plastic, false)
		eggPart("VineBandB", Vector3.new(2.44, 0.32, 3.26), CFrame.new(0, -0.18, 0), gold, Enum.Material.Plastic, false)
		local daisies = {
			{ pos = Vector3.new(-0.84, -0.62, -1.32), ry = 28 },
			{ pos = Vector3.new(0.98, 0.32, -1.10), ry = -34 },
			{ pos = Vector3.new(-0.20, 0.72, -1.26), ry = 8 },
			{ pos = Vector3.new(0.74, -0.58, 1.24), ry = 150 },
		}
		for i, d in ipairs(daisies) do
			local base = CFrame.new(d.pos) * ang(0, d.ry, 0)
			eggPart("DaisyC_" .. i, Vector3.new(0.28, 0.28, 0.20), base * CFrame.new(0, 0, -0.05), gold, Enum.Material.SmoothPlastic, false)
			eggPart("DaisyH_" .. i, Vector3.new(0.68, 0.22, 0.14), base, white, Enum.Material.SmoothPlastic, false)
			eggPart("DaisyV_" .. i, Vector3.new(0.22, 0.68, 0.14), base, white, Enum.Material.SmoothPlastic, false)
		end
		eggPart("SproutStem", Vector3.new(0.24, 0.64, 0.24), CFrame.new(0, 2.22, 0), leaf)
		eggPart("LeafL", Vector3.new(0.82, 0.26, 0.38), CFrame.new(-0.42, 2.48, 0) * ang(0, 0, 26), lime)
		eggPart("LeafR", Vector3.new(0.82, 0.26, 0.38), CFrame.new(0.42, 2.48, 0) * ang(0, 0, -26), lime)
		eggPart("GoldBud", Vector3.new(0.38, 0.38, 0.38), CFrame.new(0, 2.66, 0) * ang(0, 45, 0), gold, Enum.Material.Neon, false)
		lightColor = Color3.fromRGB(168, 255, 134)
		sparkA, sparkB = Color3.fromRGB(255, 236, 128), Color3.fromRGB(134, 244, 124)

	elseif resolvedType == "FrostwoodEgg" then
		-- Egg #2: Frostwood Egg (Deep Pine Slate -> Frost Blue -> Snow White + Jagged Cyan Crystals!)
		local deepSlate = Color3.fromRGB(54, 78, 114)
		local midBlue = Color3.fromRGB(82, 134, 182)
		local frostBlue = Color3.fromRGB(134, 194, 232)
		local snow = Color3.fromRGB(228, 244, 255)
		local cyan = Color3.fromRGB(116, 244, 255)
		local cyanCore = Color3.fromRGB(212, 254, 255)
		local silverTrim = Color3.fromRGB(174, 198, 224)
		buildSlices({ deepSlate, deepSlate, midBlue, midBlue, frostBlue, frostBlue, snow, snow, deepSlate })

		eggPart("SilverBandA", Vector3.new(3.26, 0.26, 2.44), CFrame.new(0, -0.16, 0), silverTrim, Enum.Material.Metal, false)
		eggPart("SilverBandB", Vector3.new(2.44, 0.26, 3.26), CFrame.new(0, -0.16, 0), silverTrim, Enum.Material.Metal, false)
		local crystals = {
			{ pos = Vector3.new(-1.26, 0.44, -0.78), sz = Vector3.new(0.42, 1.32, 0.42), rot = Vector3.new(-16, 20, 32), col = cyan },
			{ pos = Vector3.new(-1.48, 0.08, -0.48), sz = Vector3.new(0.30, 0.86, 0.30), rot = Vector3.new(-12, 10, 46), col = cyanCore },
			{ pos = Vector3.new(1.22, -0.34, -0.92), sz = Vector3.new(0.38, 1.18, 0.38), rot = Vector3.new(-22, -25, -30), col = cyan },
			{ pos = Vector3.new(1.02, 0.82, -0.68), sz = Vector3.new(0.34, 1.04, 0.34), rot = Vector3.new(-14, -18, -24), col = cyanCore },
			{ pos = Vector3.new(-0.28, -0.68, -1.38), sz = Vector3.new(0.38, 0.90, 0.38), rot = Vector3.new(-34, 12, 12), col = cyan },
			{ pos = Vector3.new(0.84, 0.38, 1.12), sz = Vector3.new(0.38, 1.12, 0.38), rot = Vector3.new(18, 20, -28), col = cyan },
		}
		for i, cr in ipairs(crystals) do
			eggPart("IceCrystal_" .. i, cr.sz, CFrame.new(cr.pos) * ang(cr.rot.X, cr.rot.Y, cr.rot.Z), cr.col, Enum.Material.Neon, false, 0.14)
		end
		eggPart("CrownCenter", Vector3.new(0.42, 1.10, 0.42), CFrame.new(0, 2.38, 0) * ang(0, 45, 0), cyan, Enum.Material.Neon, false, 0.10)
		eggPart("CrownLeft", Vector3.new(0.30, 0.78, 0.30), CFrame.new(-0.48, 2.18, 0) * ang(0, 20, 26), cyanCore, Enum.Material.Neon, false, 0.18)
		eggPart("CrownRight", Vector3.new(0.30, 0.78, 0.30), CFrame.new(0.48, 2.18, 0) * ang(0, -20, -26), cyanCore, Enum.Material.Neon, false, 0.18)
		lightColor = cyan
		sparkA, sparkB = cyanCore, Color3.fromRGB(112, 224, 255)
		sparkRate = 12

	elseif resolvedType == "DragonEgg" then
		-- Egg #3: Legendary Dragon Egg (Emerald Scales + Gold Belly Plates + Magma + Ivory Horns + Mini Wings!)
		local darkEm = Color3.fromRGB(22, 86, 48)
		local midEm = Color3.fromRGB(40, 148, 84)
		local brightEm = Color3.fromRGB(64, 188, 108)
		local goldScale = Color3.fromRGB(246, 202, 74)
		local hornIvory = Color3.fromRGB(242, 224, 156)
		local magma = Color3.fromRGB(255, 118, 32)
		local flameY = Color3.fromRGB(255, 228, 86)
		buildSlices({ darkEm, darkEm, midEm, midEm, brightEm, midEm, darkEm, darkEm, darkEm })

		eggPart("ScaleFront1", Vector3.new(1.38, 0.40, 0.30), CFrame.new(0, -0.66, -1.46), goldScale)
		eggPart("ScaleFront2", Vector3.new(1.58, 0.42, 0.32), CFrame.new(0, -0.18, -1.55), goldScale)
		eggPart("ScaleFront3", Vector3.new(1.36, 0.40, 0.30), CFrame.new(0, 0.30, -1.46), goldScale)
		eggPart("ScaleFront4", Vector3.new(1.04, 0.38, 0.26), CFrame.new(0, 0.74, -1.28), goldScale)

		eggPart("MagmaVeinL", Vector3.new(0.22, 1.24, 0.22), CFrame.new(-1.00, 0.08, -1.18) * ang(0, 32, 24), magma, Enum.Material.Neon, false)
		eggPart("MagmaVeinR", Vector3.new(0.22, 1.24, 0.22), CFrame.new(1.00, 0.08, -1.18) * ang(0, -32, -24), magma, Enum.Material.Neon, false)
		eggPart("MagmaGem", Vector3.new(0.50, 0.50, 0.24), CFrame.new(0, 0.06, -1.64) * ang(0, 0, 45), magma, Enum.Material.Neon, false)
		eggPart("MagmaGemCore", Vector3.new(0.24, 0.24, 0.30), CFrame.new(0, 0.06, -1.66) * ang(0, 0, 45), flameY, Enum.Material.Neon, false)

		for _, side in ipairs({ -1, 1 }) do
			local tag = (side < 0) and "L" or "R"
			eggPart("HornBase_" .. tag, Vector3.new(0.42, 0.78, 0.42), CFrame.new(side * 0.94, 1.56, 0) * ang(-12, 0, side * -28), hornIvory)
			eggPart("HornMid_" .. tag, Vector3.new(0.32, 0.70, 0.32), CFrame.new(side * 1.28, 2.14, 0.14) * ang(-18, 0, side * -18), hornIvory)
			eggPart("HornTip_" .. tag, Vector3.new(0.22, 0.50, 0.22), CFrame.new(side * 1.38, 2.66, 0.28) * ang(-24, 0, side * -8), hornIvory, Enum.Material.SmoothPlastic, false)
			eggPart("SideWingArm_" .. tag, Vector3.new(0.86, 0.28, 0.32), CFrame.new(side * 1.66, 0.32, 0.12) * ang(0, 0, side * 34), darkEm)
			eggPart("SideWingMem_" .. tag, Vector3.new(0.86, 0.96, 0.18), CFrame.new(side * 1.74, -0.18, 0.20) * ang(0, 0, side * 14), goldScale)
		end
		eggPart("TopFlameA", Vector3.new(0.34, 0.74, 0.38), CFrame.new(0, 2.24, 0), magma, Enum.Material.Neon, false)
		eggPart("TopFlameB", Vector3.new(0.22, 0.50, 0.28), CFrame.new(0, 2.66, 0), flameY, Enum.Material.Neon, false)
		lightColor = magma
		lightBright = 1.85
		sparkA, sparkB = flameY, magma
		sparkRate = 16

	elseif resolvedType == "PhoenixEgg" then
		-- Egg #4: Legendary Solar Phoenix Egg (Crimson -> Orange -> Gold + Feather Wings + 3-Plume Fire Crown!)
		local crimson = Color3.fromRGB(198, 40, 28)
		local scarlet = Color3.fromRGB(238, 78, 32)
		local orange = Color3.fromRGB(252, 140, 28)
		local gold = Color3.fromRGB(255, 202, 48)
		local solar = Color3.fromRGB(255, 242, 112)
		buildSlices({ crimson, crimson, scarlet, scarlet, orange, orange, gold, gold, orange })

		eggPart("SolarEmblemOut", Vector3.new(0.82, 0.82, 0.24), CFrame.new(0, 0.02, -1.58) * ang(0, 0, 45), gold, Enum.Material.Metal, false)
		eggPart("SolarEmblemIn", Vector3.new(0.50, 0.50, 0.30), CFrame.new(0, 0.02, -1.62) * ang(0, 0, 45), solar, Enum.Material.Neon, false)
		eggPart("FlameRibbonL", Vector3.new(0.24, 1.04, 0.22), CFrame.new(-0.88, -0.40, -1.32) * ang(0, 24, -22), solar, Enum.Material.Neon, false)
		eggPart("FlameRibbonR", Vector3.new(0.24, 1.04, 0.22), CFrame.new(0.88, -0.40, -1.32) * ang(0, -24, 22), solar, Enum.Material.Neon, false)

		for _, side in ipairs({ -1, 1 }) do
			local tag = (side < 0) and "L" or "R"
			eggPart("EggWingBase_" .. tag, Vector3.new(0.78, 1.38, 0.46), CFrame.new(side * 1.64, -0.16, 0.08) * ang(0, 0, side * -12), crimson)
			eggPart("EggWingF1_" .. tag, Vector3.new(0.50, 1.28, 0.30), CFrame.new(side * 1.92, 0.74, 0.12) * ang(0, 0, side * -28), orange)
			eggPart("EggWingTip1_" .. tag, Vector3.new(0.42, 0.64, 0.24), CFrame.new(side * 2.18, 1.38, 0.12) * ang(0, 0, side * -28), solar, Enum.Material.Neon, false)
			eggPart("EggWingF2_" .. tag, Vector3.new(0.46, 1.10, 0.28), CFrame.new(side * 2.12, 0.02, 0.18) * ang(0, 0, side * -44), scarlet)
			eggPart("EggWingTip2_" .. tag, Vector3.new(0.38, 0.56, 0.22), CFrame.new(side * 2.54, 0.50, 0.18) * ang(0, 0, side * -44), solar, Enum.Material.Neon, false)
			eggPart("EggWingF3_" .. tag, Vector3.new(0.42, 0.92, 0.26), CFrame.new(side * 1.94, -0.66, 0.24) * ang(0, 0, side * -58), orange)
			eggPart("EggWingTip3_" .. tag, Vector3.new(0.34, 0.46, 0.20), CFrame.new(side * 2.36, -0.38, 0.24) * ang(0, 0, side * -58), solar, Enum.Material.Neon, false)
		end
		eggPart("PhoenixCrestC", Vector3.new(0.42, 1.02, 0.42), CFrame.new(0, 2.36, 0), orange)
		eggPart("PhoenixCrestCTip", Vector3.new(0.32, 0.70, 0.32), CFrame.new(0, 2.96, 0), solar, Enum.Material.Neon, false)
		eggPart("PhoenixCrestL", Vector3.new(0.32, 0.84, 0.32), CFrame.new(-0.58, 2.18, 0) * ang(0, 0, 26), orange)
		eggPart("PhoenixCrestLTip", Vector3.new(0.24, 0.56, 0.24), CFrame.new(-0.86, 2.68, 0) * ang(0, 0, 26), solar, Enum.Material.Neon, false)
		eggPart("PhoenixCrestR", Vector3.new(0.32, 0.84, 0.32), CFrame.new(0.58, 2.18, 0) * ang(0, 0, -26), orange)
		eggPart("PhoenixCrestRTip", Vector3.new(0.24, 0.56, 0.24), CFrame.new(0.86, 2.68, 0) * ang(0, 0, -26), solar, Enum.Material.Neon, false)
		lightColor = gold
		lightBright = 2.0
		sparkA, sparkB = solar, orange
		sparkRate = 18

	else
		-- Stage 02 Ice Egg (preserved intact)
		local shellDark = Color3.fromRGB(52, 78, 158)
		local shellMid = Color3.fromRGB(86, 146, 230)
		local shellGold = Color3.fromRGB(168, 226, 255)
		local crystalSky = Color3.fromRGB(196, 250, 255)
		local crownDark = Color3.fromRGB(28, 34, 78)
		buildSlices({ shellDark, shellDark, shellMid, shellMid, shellGold, shellGold, shellMid, shellDark, crownDark })
		local spots = {
			{ pos = Vector3.new(-1.15, 0.55, -0.75), size = Vector3.new(0.45, 0.75, 0.45), color = crystalSky },
			{ pos = Vector3.new(1.05, -0.15, 0.85), size = Vector3.new(0.45, 0.65, 0.45), color = crystalSky },
			{ pos = Vector3.new(0, 2.08, 0), size = Vector3.new(0.95, 0.35, 0.32), color = crownDark },
			{ pos = Vector3.new(-0.32, 2.30, 0), size = Vector3.new(0.24, 0.24, 0.28), color = shellGold },
			{ pos = Vector3.new(0.32, 2.30, 0), size = Vector3.new(0.24, 0.24, 0.28), color = shellGold },
		}
		for idx, sp in ipairs(spots) do
			eggPart("Accent_" .. idx, sp.size, CFrame.new(sp.pos), sp.color, (sp.color == crystalSky) and Enum.Material.Neon or Enum.Material.SmoothPlastic)
		end
		lightColor = Color3.fromRGB(120, 226, 255)
		sparkA, sparkB = Color3.fromRGB(205, 248, 255), Color3.fromRGB(112, 212, 255)
	end

	local light = Instance.new("PointLight")
	light.Color = lightColor
	light.Brightness = lightBright
	light.Range = 14 * s
	light.Parent = core

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "EggSparkles"
	sparkles.Color = ColorSequence.new(sparkA, sparkB)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, 0.45 * s),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Rate = sparkRate
	sparkles.Speed = NumberRange.new(1.5, 3.2)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.LightEmission = 1
	sparkles.Parent = core

	return model, core
end

return EggModel
