--!strict
-- The Stage 02 boss, the Desert Anubis: building it, and its walk, idle and attack poses.
-- An Egyptian jackal warrior with a Nemes headdress, winged left bracer and glowing staff, on 13 joints.

local RigTypes = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("RigTypes"))
local BossParts = require(script.Parent:WaitForChild("BossParts"))

local DesertAnubisRig = {}

function DesertAnubisRig.Build(name: string, scale: number?): RigTypes.ArticulatedRig
	local s = scale or 1.0
	local model = Instance.new("Model")
	model.Name = name

	local skinMain   = Color3.fromRGB(118, 78, 48)
	local skinLight  = Color3.fromRGB(144, 98, 62)
	local skinDark   = Color3.fromRGB(84, 54, 32)
	local skinDeep   = Color3.fromRGB(50, 32, 20)
	local earInner   = Color3.fromRGB(178, 128, 72)
	local navyMain   = Color3.fromRGB(32, 58, 112)
	local navyDark   = Color3.fromRGB(20, 38, 78)
	local slateArmor = Color3.fromRGB(48, 70, 78)
	local goldBright = Color3.fromRGB(246, 188, 40)
	local goldRich   = Color3.fromRGB(216, 152, 24)
	local staffWood  = Color3.fromRGB(116, 78, 46)
	local runeCyan   = Color3.fromRGB(62, 242, 236)
	local runeCore   = Color3.fromRGB(168, 255, 250)

	local root = BossParts.make(model, "Root", Vector3.new(1, 1, 1), skinMain, Enum.Material.SmoothPlastic, false)
	root.Transparency = 1
	model.PrimaryPart = root

	local nodes: { [string]: BossParts.Node } = {}
	local order = {
		"Pelvis", "Tail", "Torso", "Head",
		"UpperArmL", "ForearmL",
		"UpperArmR", "ForearmR", "Weapon",
		"ThighL", "ShinL", "ThighR", "ShinR",
	}

	local function defineNode(id: string, parentName: string?, pivotOffset: CFrame): BossParts.Node
		local n: BossParts.Node = { parentName = parentName, pivotOffset = pivotOffset, parts = {} }
		nodes[id] = n
		return n
	end

	local function addPart(node: BossParts.Node, partName: string, size: Vector3, localCF: CFrame, color: Color3, mat: Enum.Material?, studs: boolean?): Part
		local p = BossParts.make(model, partName, size * s, color, mat or Enum.Material.Plastic, studs == true)
		table.insert(node.parts, { part = p, localCF = CFrame.new(localCF.Position * s) * (localCF - localCF.Position) })
		return p
	end

	-- 1. PELVIS (Hip center at Y = 5.55*s; Egyptian Gold/Cyan Belt + Navy & Gold Kilt/Tabard!)
	local pelvis = defineNode("Pelvis", nil, CFrame.new(0, 0, 0))
	addPart(pelvis, "PelvisCore", Vector3.new(3.0, 1.35, 2.05), CFrame.new(0, 0, 0), skinDark, Enum.Material.Plastic, true)
	addPart(pelvis, "BeltGoldTop", Vector3.new(3.32, 0.24, 2.34), CFrame.new(0, 0.72, 0), goldBright, Enum.Material.Metal, false)
	addPart(pelvis, "BeltSlate",   Vector3.new(3.26, 0.64, 2.28), CFrame.new(0, 0.34, 0), slateArmor, Enum.Material.Plastic, true)
	addPart(pelvis, "BeltGoldBot", Vector3.new(3.32, 0.24, 2.34), CFrame.new(0, -0.04, 0), goldBright, Enum.Material.Metal, false)
	addPart(pelvis, "BuckleFrame", Vector3.new(1.02, 1.02, 0.32), CFrame.new(0, 0.34, -1.24), goldBright, Enum.Material.Metal, false)
	addPart(pelvis, "BuckleRune",  Vector3.new(0.68, 0.68, 0.38), CFrame.new(0, 0.34, -1.28), runeCyan, Enum.Material.Neon, false)
	for _, bx in ipairs({ -1.05, 1.05 }) do
		addPart(pelvis, "BeltRuneF", Vector3.new(0.55, 0.32, 0.16), CFrame.new(bx, 0.34, -1.16), runeCyan, Enum.Material.Neon, false)
		addPart(pelvis, "BeltRuneB", Vector3.new(0.62, 0.32, 0.16), CFrame.new(bx * 0.85, 0.34, 1.16), runeCyan, Enum.Material.Neon, false)
	end
	addPart(pelvis, "BeltRuneBackC", Vector3.new(0.55, 0.32, 0.16), CFrame.new(0, 0.34, 1.16), runeCyan, Enum.Material.Neon, false)

	for _, fz in ipairs({ -1.18, 1.18 }) do
		local dir = (fz < 0) and -1 or 1
		addPart(pelvis, "TabardGold", Vector3.new(1.42, 2.45, 0.22), CFrame.new(0, -1.35, fz), goldBright, Enum.Material.Plastic, false)
		addPart(pelvis, "TabardNavy", Vector3.new(1.06, 2.35, 0.26), CFrame.new(0, -1.30, fz + dir * 0.03), navyMain, Enum.Material.Plastic, true)
		addPart(pelvis, "TabardV",    Vector3.new(0.42, 1.75, 0.30), CFrame.new(0, -1.20, fz + dir * 0.05), goldRich, Enum.Material.Metal, false)
		addPart(pelvis, "TabardTipG", Vector3.new(0.98, 0.98, 0.22), CFrame.new(0, -2.55, fz) * CFrame.Angles(0, 0, math.rad(45)), goldBright, Enum.Material.Plastic, false)
		addPart(pelvis, "TabardTipN", Vector3.new(0.68, 0.68, 0.28), CFrame.new(0, -2.45, fz + dir * 0.04) * CFrame.Angles(0, 0, math.rad(45)), navyMain, Enum.Material.Plastic, false)
	end
	for _, side in ipairs({ -1, 1 }) do
		local tCF = CFrame.new(side * 1.62, -1.15, 0) * CFrame.Angles(0, 0, math.rad(-side * 15))
		addPart(pelvis, "TassetGold", Vector3.new(0.28, 2.25, 2.25), tCF, goldBright, Enum.Material.Plastic, false)
		addPart(pelvis, "TassetNavy", Vector3.new(0.32, 2.00, 1.88), tCF * CFrame.new(side * 0.04, 0.06, 0), navyMain, Enum.Material.Plastic, true)
		addPart(pelvis, "TassetDiag", Vector3.new(0.34, 1.90, 0.32), tCF * CFrame.new(side * 0.06, 0.0, -0.52), navyDark, Enum.Material.Plastic, false)
	end

	-- 2. TAIL
	local tail = defineNode("Tail", "Pelvis", CFrame.new(0, -0.35 * s, 1.15 * s))
	addPart(tail, "TailSeg1", Vector3.new(0.64, 1.65, 0.64), CFrame.new(0, -0.68, 0.34) * CFrame.Angles(math.rad(-26), 0, 0), skinDark, Enum.Material.Plastic, true)
	addPart(tail, "TailSeg2", Vector3.new(0.54, 1.75, 0.54), CFrame.new(0, -1.96, 1.10) * CFrame.Angles(math.rad(-34), 0, 0), skinMain, Enum.Material.Plastic, true)
	addPart(tail, "TailTip",  Vector3.new(0.42, 1.25, 0.42), CFrame.new(0, -3.02, 1.94) * CFrame.Angles(math.rad(-44), 0, 0), skinDeep, Enum.Material.Plastic, true)

	-- 3. TORSO
	local torso = defineNode("Torso", "Pelvis", CFrame.new(0, 1.05 * s, 0))
	local chestCore = addPart(torso, "TorsoCore", Vector3.new(3.75, 2.95, 2.15), CFrame.new(0, 1.85, 0), skinMain, Enum.Material.Plastic, true)
	addPart(torso, "TorsoWaist", Vector3.new(2.75, 1.25, 1.85), CFrame.new(0, 0.45, 0), skinDark, Enum.Material.Plastic, true)
	for _, side in ipairs({ -1, 1 }) do
		addPart(torso, "Pec",      Vector3.new(1.62, 1.28, 0.52), CFrame.new(side * 0.92, 2.15, -1.05) * CFrame.Angles(math.rad(-6), math.rad(-side * 8), 0), skinLight, Enum.Material.Plastic, true)
		addPart(torso, "PecGold",  Vector3.new(1.52, 0.28, 0.58), CFrame.new(side * 0.92, 1.52, -1.08) * CFrame.Angles(0, math.rad(-side * 8), math.rad(side * 6)), goldRich, Enum.Material.Metal, false)
		addPart(torso, "AbBlock1", Vector3.new(0.95, 0.55, 0.36), CFrame.new(side * 0.54, 0.98, -0.96), skinLight, Enum.Material.Plastic, true)
		addPart(torso, "AbBlock2", Vector3.new(0.88, 0.52, 0.34), CFrame.new(side * 0.50, 0.36, -0.94), skinMain, Enum.Material.Plastic, true)
		addPart(torso, "BackLat",  Vector3.new(1.65, 1.75, 0.52), CFrame.new(side * 0.95, 2.15, 1.04), skinDark, Enum.Material.Plastic, true)
	end
	addPart(torso, "SpinePlate", Vector3.new(0.75, 2.55, 0.38), CFrame.new(0, 1.65, 1.14), skinDeep, Enum.Material.Plastic, true)
	addPart(torso, "NeckColumn", Vector3.new(1.55, 0.95, 1.55), CFrame.new(0, 3.65, -0.05), skinDark, Enum.Material.Plastic, true)

	addPart(torso, "CollarBase", Vector3.new(4.85, 0.52, 3.15), CFrame.new(0, 3.22, -0.05), goldRich, Enum.Material.Metal, false)
	addPart(torso, "CollarRim",  Vector3.new(5.25, 0.34, 3.45), CFrame.new(0, 3.05, -0.05), goldBright, Enum.Material.Plastic, true)
	addPart(torso, "CollarTop",  Vector3.new(3.85, 0.42, 2.65), CFrame.new(0, 3.55, -0.05), goldBright, Enum.Material.Metal, false)
	for _, cg in ipairs({
		{ x =  0.00, z = -1.64, yaw =   0 },
		{ x = -1.05, z = -1.56, yaw = -16 },
		{ x =  1.05, z = -1.56, yaw =  16 },
		{ x = -2.02, z = -1.24, yaw = -42 },
		{ x =  2.02, z = -1.24, yaw =  42 },
		{ x = -1.95, z =  1.18, yaw =  42 },
		{ x =  1.95, z =  1.18, yaw = -42 },
		{ x = -0.95, z =  1.48, yaw =  14 },
		{ x =  0.95, z =  1.48, yaw = -14 },
		{ x =  0.00, z =  1.54, yaw =   0 },
	}) do
		addPart(torso, "CollarGem", Vector3.new(0.56, 0.56, 0.24),
			CFrame.new(cg.x, 3.24, cg.z) * CFrame.Angles(math.rad(-14), math.rad(cg.yaw), 0),
			runeCyan, Enum.Material.Neon, false)
	end

	local aura = Instance.new("ParticleEmitter")
	aura.Name = "AnubisDesertAura"
	aura.Color = ColorSequence.new(runeCyan, goldBright)
	aura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.34 * s),
		NumberSequenceKeypoint.new(1, 0),
	})
	aura.Lifetime = NumberRange.new(1.4, 2.4)
	aura.Rate = 10
	aura.Speed = NumberRange.new(0.7, 2.0)
	aura.SpreadAngle = Vector2.new(180, 180)
	aura.LightEmission = 1
	aura.Parent = chestCore

	-- 4. HEAD (Jackal Snout + Glowing Cyan Eyes + Tall Upright Ears + Navy/Gold Nemes)
	local head = defineNode("Head", "Torso", CFrame.new(0, 3.85 * s, -0.15 * s))
	addPart(head, "Skull",      Vector3.new(2.22, 2.08, 2.15), CFrame.new(0, 1.15, 0.05), skinMain, Enum.Material.Plastic, true)
	addPart(head, "SnoutUpper", Vector3.new(1.16, 0.88, 2.05), CFrame.new(0, 0.82, -1.68) * CFrame.Angles(math.rad(-4), 0, 0), skinLight, Enum.Material.Plastic, true)
	addPart(head, "SnoutTip",   Vector3.new(0.92, 0.66, 0.82), CFrame.new(0, 0.78, -2.70), skinMain, Enum.Material.Plastic, true)
	addPart(head, "NoseBlack",  Vector3.new(0.62, 0.42, 0.40), CFrame.new(0, 0.94, -3.08), skinDeep, Enum.Material.SmoothPlastic, false)
	addPart(head, "LowerJaw",   Vector3.new(1.02, 0.44, 1.82), CFrame.new(0, 0.28, -1.62), skinDark, Enum.Material.Plastic, true)
	addPart(head, "BrowRidge",  Vector3.new(2.28, 0.44, 0.78), CFrame.new(0, 1.76, -0.96), skinDark, Enum.Material.Plastic, true)
	for _, side in ipairs({ -1, 1 }) do
		addPart(head, "CheekBone",  Vector3.new(0.55, 0.82, 1.25), CFrame.new(side * 1.00, 0.74, -0.82), skinDark, Enum.Material.Plastic, true)
		addPart(head, "EyeSocket",  Vector3.new(0.82, 0.48, 0.34), CFrame.new(side * 0.74, 1.44, -1.12) * CFrame.Angles(0, math.rad(-side * 18), math.rad(side * 15)), skinDeep, Enum.Material.SmoothPlastic, false)
		addPart(head, "EyeGlow",    Vector3.new(0.66, 0.32, 0.38), CFrame.new(side * 0.76, 1.44, -1.18) * CFrame.Angles(0, math.rad(-side * 18), math.rad(side * 15)), runeCyan, Enum.Material.Neon, false)
	end
	for _, side in ipairs({ -1, 1 }) do
		local eCF = CFrame.new(side * 0.82, 2.25, -0.05) * CFrame.Angles(math.rad(-4), math.rad(-side * 8), math.rad(-side * 5))
		addPart(head, "EarBase",  Vector3.new(0.76, 1.45, 0.65), eCF * CFrame.new(0, 0.65, 0), skinDark, Enum.Material.Plastic, true)
		addPart(head, "EarMid",   Vector3.new(0.58, 1.15, 0.52), eCF * CFrame.new(0, 1.80, 0), skinMain, Enum.Material.Plastic, true)
		addPart(head, "EarTip",   Vector3.new(0.36, 0.85, 0.38), eCF * CFrame.new(0, 2.68, 0), skinDeep, Enum.Material.Plastic, true)
		addPart(head, "EarInGroove", Vector3.new(0.36, 1.95, 0.16), eCF * CFrame.new(0, 1.25, -0.28), earInner, Enum.Material.Plastic, false)
	end
	addPart(head, "NemesForeGold", Vector3.new(1.55, 0.42, 0.58), CFrame.new(0, 2.08, -0.96), goldBright, Enum.Material.Metal, false)
	addPart(head, "NemesForeGem",  Vector3.new(0.55, 0.46, 0.28), CFrame.new(0, 2.12, -1.24), runeCyan, Enum.Material.Neon, false)
	for tier = 0, 5 do
		local col = (tier % 2 == 0) and navyMain or goldBright
		addPart(head, "NemesBackTier", Vector3.new(2.65 + tier * 0.34, 0.48, 1.45), CFrame.new(0, 2.18 - tier * 0.46, 0.72 + tier * 0.14), col, Enum.Material.Plastic, true)
	end
	for _, side in ipairs({ -1, 1 }) do
		for tier = 0, 4 do
			local col = (tier % 2 == 0) and navyMain or goldBright
			addPart(head, "NemesSideWing", Vector3.new(0.88, 0.46, 1.55), CFrame.new(side * (1.25 + tier * 0.14), 1.65 - tier * 0.46, 0.15) * CFrame.Angles(0, 0, math.rad(-side * 10)), col, Enum.Material.Plastic, true)
		end
		addPart(head, "NemesLappet",    Vector3.new(0.86, 1.45, 0.65), CFrame.new(side * 1.48, -0.55, -0.62), navyMain, Enum.Material.Plastic, true)
		addPart(head, "NemesLappetBar", Vector3.new(0.90, 0.30, 0.68), CFrame.new(side * 1.48, -0.35, -0.62), goldBright, Enum.Material.Metal, false)
		addPart(head, "NemesLappetEnd", Vector3.new(0.90, 0.32, 0.68), CFrame.new(side * 1.48, -1.18, -0.62), goldBright, Enum.Material.Metal, false)
	end

	-- 5. ARMS
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local upper = defineNode("UpperArm" .. tag, "Torso", CFrame.new(side * 2.55 * s, 3.05 * s, 0))
		addPart(upper, "Deltoid_" .. tag, Vector3.new(1.48, 1.45, 1.48), CFrame.new(side * 0.25, -0.15, 0), skinLight, Enum.Material.Plastic, true)
		addPart(upper, "Bicep_" .. tag,   Vector3.new(1.26, 1.75, 1.28), CFrame.new(side * 0.32, -1.35, 0), skinMain, Enum.Material.Plastic, true)
		addPart(upper, "ArmBand_" .. tag, Vector3.new(1.42, 0.52, 1.44), CFrame.new(side * 0.32, -1.25, 0), goldBright, Enum.Material.Metal, false)
		addPart(upper, "Elbow_" .. tag,   Vector3.new(1.05, 0.62, 1.05), CFrame.new(side * 0.34, -2.28, 0), skinDark, Enum.Material.Plastic, true)

		local fore = defineNode("Forearm" .. tag, "UpperArm" .. tag, CFrame.new(side * 0.34 * s, -2.35 * s, 0))
		addPart(fore, "BracerCore_" .. tag,  Vector3.new(1.36, 1.95, 1.38), CFrame.new(0, -1.15, -0.05), slateArmor, Enum.Material.Plastic, true)
		addPart(fore, "BracerGoldT_" .. tag, Vector3.new(1.48, 0.32, 1.50), CFrame.new(0, -0.22, -0.05), goldBright, Enum.Material.Metal, false)
		addPart(fore, "BracerGoldB_" .. tag, Vector3.new(1.48, 0.32, 1.50), CFrame.new(0, -2.08, -0.05), goldBright, Enum.Material.Metal, false)
		addPart(fore, "BracerRune1_" .. tag, Vector3.new(0.18, 0.85, 0.42), CFrame.new(side * 0.72, -1.15, -0.08), runeCyan, Enum.Material.Neon, false)
		addPart(fore, "BracerRune2_" .. tag, Vector3.new(0.42, 0.75, 0.18), CFrame.new(0, -1.15, -0.78), runeCyan, Enum.Material.Neon, false)

		if side < 0 then
			for wi, wt in ipairs({
				{ y = -0.30, x = -1.05, len = 1.55, h = 0.48, ang = -28, col = goldRich },
				{ y =  0.15, x = -1.35, len = 2.05, h = 0.46, ang = -38, col = goldBright },
				{ y =  0.65, x = -1.58, len = 2.35, h = 0.44, ang = -48, col = goldBright },
				{ y =  1.15, x = -1.72, len = 2.10, h = 0.40, ang = -58, col = Color3.fromRGB(255, 218, 78) },
			}) do
				addPart(fore, "BracerWing_" .. wi, Vector3.new(wt.len, wt.h, 0.28),
					CFrame.new(wt.x, wt.y, 0.08) * CFrame.Angles(0, 0, math.rad(wt.ang)),
					wt.col, Enum.Material.Metal, false)
			end
			addPart(fore, "HandPalm_L", Vector3.new(1.12, 1.05, 0.96), CFrame.new(0, -2.68, -0.10), skinMain, Enum.Material.Plastic, true)
			addPart(fore, "Thumb_L",    Vector3.new(0.38, 0.65, 0.42), CFrame.new(0.58, -2.85, -0.45) * CFrame.Angles(0, 0, math.rad(28)), skinLight, Enum.Material.Plastic, false)
			for fi, fz in ipairs({ -0.36, 0.0, 0.36 }) do
				addPart(fore, "FingerL_" .. fi, Vector3.new(0.34, 0.72, 0.28), CFrame.new(-0.18, -3.42, fz - 0.12) * CFrame.Angles(0, 0, math.rad(16)), skinDark, Enum.Material.Plastic, false)
			end
		else
			addPart(fore, "HandGrip_R",    Vector3.new(1.22, 1.12, 1.18), CFrame.new(0, -2.68, -0.16), skinMain, Enum.Material.Plastic, true)
			addPart(fore, "HandKnucklesR", Vector3.new(1.28, 0.88, 0.48), CFrame.new(0.08, -2.72, -0.72), skinLight, Enum.Material.Plastic, true)
			addPart(fore, "HandThumbR",    Vector3.new(0.45, 0.48, 0.75), CFrame.new(-0.56, -2.55, -0.52), skinLight, Enum.Material.Plastic, false)
		end
	end

	-- 6. ARTICULATED WEAPON NODE: ANUBIS GOLDEN CRYSTAL SPEAR-STAFF
	local weapon = defineNode("Weapon", "ForearmR", CFrame.new(0, -2.68 * s, -0.22 * s))
	addPart(weapon, "StaffShaftMain", Vector3.new(0.58, 10.6, 0.58), CFrame.new(0, 0.4, 0), staffWood, Enum.Material.Plastic, true)
	for _, ry in ipairs({ -3.8, -1.5, 1.6, 3.8, 5.1 }) do
		addPart(weapon, "StaffRingG", Vector3.new(0.84, 0.44, 0.84), CFrame.new(0, ry, 0), goldBright, Enum.Material.Metal, false)
		if ry == -1.5 or ry == 3.8 then
			addPart(weapon, "StaffRingGem", Vector3.new(0.92, 0.24, 0.92), CFrame.new(0, ry, 0), runeCyan, Enum.Material.Neon, false)
		end
	end
	addPart(weapon, "PommelCollar", Vector3.new(0.92, 0.48, 0.92), CFrame.new(0, -4.72, 0), goldRich, Enum.Material.Metal, false)
	addPart(weapon, "PommelDiaG",   Vector3.new(1.12, 1.12, 0.58), CFrame.new(0, -5.45, 0) * CFrame.Angles(0, 0, math.rad(45)), goldBright, Enum.Material.Metal, false)
	addPart(weapon, "PommelDiaC",   Vector3.new(0.62, 0.62, 0.68), CFrame.new(0, -5.45, 0) * CFrame.Angles(0, 0, math.rad(45)), runeCyan, Enum.Material.Neon, false)
	addPart(weapon, "HeadBaseCollar", Vector3.new(1.18, 0.65, 0.92), CFrame.new(0, 5.45, 0), goldRich, Enum.Material.Metal, false)
	addPart(weapon, "CrossguardBar",  Vector3.new(3.15, 0.62, 0.62), CFrame.new(0, 5.95, 0), goldBright, Enum.Material.Metal, false)
	for _, side in ipairs({ -1, 1 }) do
		addPart(weapon, "GuardScrollA",  Vector3.new(0.68, 1.05, 0.56), CFrame.new(side * 1.48, 5.55, 0) * CFrame.Angles(0, 0, math.rad(side * 18)), goldRich, Enum.Material.Metal, false)
		addPart(weapon, "TridentBlade1", Vector3.new(0.68, 1.75, 0.48), CFrame.new(side * 1.18, 6.85, 0) * CFrame.Angles(0, 0, math.rad(-side * 18)), goldBright, Enum.Material.Metal, false)
		addPart(weapon, "TridentBlade2", Vector3.new(0.58, 1.85, 0.44), CFrame.new(side * 1.08, 8.25, 0) * CFrame.Angles(0, 0, math.rad( side * 14)), goldBright, Enum.Material.Metal, false)
		addPart(weapon, "TridentTip",    Vector3.new(0.42, 0.95, 0.36), CFrame.new(side * 0.78, 9.25, 0) * CFrame.Angles(0, 0, math.rad( side * 24)), Color3.fromRGB(255, 224, 86), Enum.Material.Metal, false)
	end
	addPart(weapon, "StaffGemLow", Vector3.new(0.88, 1.12, 0.52), CFrame.new(0, 6.62, 0) * CFrame.Angles(0, 0, math.rad(45)), runeCyan, Enum.Material.Neon, false)
	local staffCrystal = addPart(weapon, "StaffCrystalMain", Vector3.new(1.18, 1.85, 0.72), CFrame.new(0, 8.15, 0), runeCyan, Enum.Material.Neon, false)
	addPart(weapon, "StaffCrystalTip",  Vector3.new(0.75, 0.95, 0.56), CFrame.new(0, 9.15, 0) * CFrame.Angles(0, 0, math.rad(45)), runeCore, Enum.Material.Neon, false)
	addPart(weapon, "StaffCrystalCore", Vector3.new(0.68, 1.35, 0.82), CFrame.new(0, 8.15, 0), runeCore, Enum.Material.Neon, false)

	local staffLight = Instance.new("PointLight")
	staffLight.Name = "StaffGlowLight"
	staffLight.Color = runeCyan
	staffLight.Brightness = 0.28
	staffLight.Range = 8 * s
	staffLight.Parent = staffCrystal

	local staffSparks = Instance.new("ParticleEmitter")
	staffSparks.Name = "StaffMagicSparks"
	staffSparks.Color = ColorSequence.new(runeCore, runeCyan)
	staffSparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, 0.42 * s),
		NumberSequenceKeypoint.new(1, 0),
	})
	staffSparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	staffSparks.Lifetime = NumberRange.new(0.6, 1.3)
	staffSparks.Rate = 12
	staffSparks.Speed = NumberRange.new(1.0, 2.8)
	staffSparks.SpreadAngle = Vector2.new(180, 180)
	staffSparks.LightEmission = 1
	staffSparks.Parent = staffCrystal

	-- 7. LEGS
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local thigh = defineNode("Thigh" .. tag, "Pelvis", CFrame.new(side * 1.15 * s, -0.55 * s, 0))
		addPart(thigh, "ThighMuscle_" .. tag, Vector3.new(1.42, 2.25, 1.52), CFrame.new(side * 0.08, -1.05, 0), skinMain, Enum.Material.Plastic, true)
		addPart(thigh, "KneeJoint_" .. tag,   Vector3.new(1.18, 0.72, 1.24), CFrame.new(side * 0.08, -2.25, -0.08), skinDark, Enum.Material.Plastic, true)

		local shin = defineNode("Shin" .. tag, "Thigh" .. tag, CFrame.new(side * 0.08 * s, -2.35 * s, 0))
		addPart(shin, "KneeGold_" .. tag,    Vector3.new(1.48, 1.12, 0.52), CFrame.new(0, 0.08, -0.78), goldBright, Enum.Material.Metal, false)
		addPart(shin, "KneeSlate_" .. tag,   Vector3.new(1.12, 0.82, 0.56), CFrame.new(0, 0.08, -0.82), slateArmor, Enum.Material.Plastic, false)
		addPart(shin, "KneeRune_" .. tag,    Vector3.new(0.62, 0.52, 0.60), CFrame.new(0, 0.08, -0.85), runeCyan, Enum.Material.Neon, false)
		addPart(shin, "GreaveCore_" .. tag,  Vector3.new(1.38, 1.72, 1.46), CFrame.new(0, -1.18, 0.05), slateArmor, Enum.Material.Plastic, true)
		addPart(shin, "GreaveGoldT_" .. tag, Vector3.new(1.50, 0.28, 1.56), CFrame.new(0, -0.42, 0.05), goldBright, Enum.Material.Metal, false)
		addPart(shin, "GreaveGoldB_" .. tag, Vector3.new(1.50, 0.28, 1.56), CFrame.new(0, -1.94, 0.05), goldBright, Enum.Material.Metal, false)
		addPart(shin, "GreaveRune_" .. tag,  Vector3.new(0.46, 0.92, 0.18), CFrame.new(0, -1.18, -0.72), runeCyan, Enum.Material.Neon, false)
		addPart(shin, "PawBase_" .. tag,     Vector3.new(1.58, 0.62, 2.05), CFrame.new(0, -2.34, -0.25), skinMain, Enum.Material.Plastic, true)
		for _, tx in ipairs({ -0.52, 0, 0.52 }) do
			addPart(shin, "PawToe_" .. tag,  Vector3.new(0.40, 0.52, 0.68), CFrame.new(tx, -2.39, -1.42), skinLight, Enum.Material.Plastic, true)
			addPart(shin, "PawClaw_" .. tag, Vector3.new(0.24, 0.34, 0.42), CFrame.new(tx, -2.48, -1.86), skinDeep, Enum.Material.SmoothPlastic, false)
		end
	end

	local rig: any = {
		model = model,
		root = root,
		bodyParts = {},
		joints = {},
		baseHipHeight = 5.55 * s,
		scale = s,
		isAnubis = true,
		anubisNodes = nodes,
		anubisOrder = order,
		staffLight = staffLight,
		staffSparks = staffSparks,
	}
	return rig :: RigTypes.ArticulatedRig
end

function DesertAnubisRig.Animate(rig: any, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?, skill: string?)
	local isMoving = moveSpeed > 0.8
	local sAmt = math.clamp(strike or 0, 0, 1)
	local wAmt = math.clamp(wind or 0, 0, 1)
	local rec = math.clamp(recoil or 0, 0, 1)
	local s = rig.scale or 1

	local isCleave = (skill == "SandCleave")
	local isSlam = (skill == "StaffSlam")

	local atkEnergy = math.clamp(wAmt * 1.15 + sAmt * 1.5, 0, 1.5)
	if rig.staffLight then
		rig.staffLight.Brightness = 0.26 + atkEnergy * 0.85 + math.sin(t * 3.2) * 0.05
		rig.staffLight.Color = isCleave and Color3.fromRGB(255, 206, 62) or Color3.fromRGB(62, 242, 236)
	end
	if rig.staffSparks then
		rig.staffSparks.Rate = 10 + math.floor(atkEnergy * 28)
	end

	local atkBlend = math.clamp(wAmt + sAmt, 0, 1)
	local walkMask = 1 - atkBlend

	local freq = isMoving and 6.2 or 2.0
	local phase = t * freq
	local walkSin = math.sin(phase)
	local walkCos = math.cos(phase)

	local strideBob = isMoving and (math.abs(walkCos) * 0.36 * s * walkMask) or (math.sin(t * 2.1) * 0.09 * s * walkMask)
	local hipSway   = isMoving and (walkSin * 0.24 * s * walkMask) or 0
	local hipRoll   = isMoving and (walkSin * math.rad(3.8) * walkMask) or 0
	local crouchY   = -(wAmt * (isSlam and 0.56 or 0.42) + sAmt * (isSlam and 1.12 or 0.78)) * s
	local lungeZ    = isCleave and (-sAmt * 0.65 * s) or (-(sAmt * (isSlam and 2.35 or 1.85) - wAmt * 0.65) * s)
	local cleaveSpin = isCleave and (-wAmt * math.rad(48) + sAmt * math.rad(165)) or 0

	local pelvisCF = rootCF * CFrame.new(hipSway, strideBob + crouchY, lungeZ) * CFrame.Angles(0, cleaveSpin, hipRoll)
	rig.root.CFrame = pelvisCF

	local legSwingL = isMoving and (walkSin * math.rad(36) * walkMask) or 0
	local legSwingR = isMoving and (-walkSin * math.rad(36) * walkMask) or 0
	local kneeBendL = isMoving and (-math.max(0, walkCos) * math.rad(50) * walkMask) or math.rad(-7)
	local kneeBendR = isMoving and (-math.max(0, -walkCos) * math.rad(50) * walkMask) or math.rad(-7)
	local atkThighL = wAmt * math.rad(16) + sAmt * math.rad(32)
	local atkShinL  = -(wAmt * math.rad(24) + sAmt * math.rad(42))
	local atkThighR = wAmt * math.rad(-14) + sAmt * math.rad(-18)
	local atkShinR  = -(wAmt * math.rad(18) + sAmt * math.rad(22))

	local torsoBreath = math.sin(t * 2.1) * math.rad(2.2) * walkMask
	local torsoWalkPitch = isMoving and math.rad(-8) * walkMask or 0
	local torsoWalkYaw   = isMoving and (-walkSin * math.rad(11) * walkMask) or (math.sin(t * 1.2) * math.rad(4) * walkMask)
	local torsoAtkPitch  = if isCleave
		then (wAmt * math.rad(8) - sAmt * math.rad(20))
		elseif isSlam then (wAmt * math.rad(26) - sAmt * math.rad(40))
		else (wAmt * math.rad(16) - sAmt * math.rad(28))
	local torsoAtkYaw    = if isCleave
		then (-wAmt * math.rad(42) + sAmt * math.rad(52))
		else (-wAmt * math.rad(18) + sAmt * math.rad(22))

	local armLWalkPitch = (isMoving and (-walkSin * math.rad(32)) or math.rad(8)) * walkMask
	local armLWalkRoll  = math.rad(-10) * walkMask
	local elbowLWalk    = (isMoving and (math.rad(24) + math.max(0, -walkSin) * math.rad(24)) or math.rad(28)) * walkMask
	local armLAtkPitch  = wAmt * math.rad(isSlam and 112 or 68) - sAmt * math.rad(34)
	local armLAtkRoll   = -wAmt * math.rad(isCleave and 36 or 18) - sAmt * math.rad(24)
	local elbowLAtk     = wAmt * math.rad(42) + sAmt * math.rad(18)

	local armRIdlePitch = (isMoving and (math.rad(24) + walkSin * math.rad(12)) or (math.rad(14) + math.sin(t * 2.1) * math.rad(2))) * walkMask
	local armRIdleRoll  = (isMoving and math.rad(12) or math.rad(9)) * walkMask
	local elbowRIdle    = (isMoving and (math.rad(46) + walkCos * math.rad(8)) or math.rad(62)) * walkMask
	local staffIdlePitch = (isMoving and (math.rad(-102) + walkSin * math.rad(6)) or math.rad(-76)) * walkMask
	local staffIdleRoll  = (isMoving and math.rad(-10) or math.rad(-4)) * walkMask

	local armRAtkPitch, armRAtkYaw, armRAtkRoll, elbowRAtk, staffAtkPitch, staffAtkYaw, staffAtkRoll
	if isCleave then
		armRAtkPitch  = wAmt * math.rad(72)  + sAmt * math.rad(88)
		armRAtkYaw    = -wAmt * math.rad(36) + sAmt * math.rad(56)
		armRAtkRoll   = wAmt * math.rad(64)  - sAmt * math.rad(34)
		elbowRAtk     = wAmt * math.rad(24)  + sAmt * math.rad(14)
		staffAtkPitch = -wAmt * math.rad(66) - sAmt * math.rad(186)
		staffAtkYaw   = -wAmt * math.rad(26) + sAmt * math.rad(42)
		staffAtkRoll  = wAmt * math.rad(48)  - sAmt * math.rad(68)
	elseif isSlam then
		armRAtkPitch  = wAmt * math.rad(160) + sAmt * math.rad(58)
		armRAtkYaw    = -wAmt * math.rad(10) + sAmt * math.rad(14)
		armRAtkRoll   = wAmt * math.rad(14)  - sAmt * math.rad(6)
		elbowRAtk     = wAmt * math.rad(24)  + sAmt * math.rad(14)
		staffAtkPitch = -wAmt * math.rad(136) - sAmt * math.rad(206)
		staffAtkYaw   = 0
		staffAtkRoll  = wAmt * math.rad(6)   - sAmt * math.rad(8)
	else
		armRAtkPitch  = wAmt * math.rad(118) + sAmt * math.rad(68)
		armRAtkYaw    = -wAmt * math.rad(16) + sAmt * math.rad(22)
		armRAtkRoll   = wAmt * math.rad(20)  - sAmt * math.rad(10)
		elbowRAtk     = wAmt * math.rad(32)  + sAmt * math.rad(18)
		staffAtkPitch = -wAmt * math.rad(108) - sAmt * math.rad(194)
		staffAtkYaw   = 0
		staffAtkRoll  = wAmt * math.rad(10)  - sAmt * math.rad(14)
	end

	local headYaw   = (isMoving or atkBlend > 0.05) and (-torsoAtkYaw * 0.55) or (math.sin(t * 0.95) * math.rad(16))
	local headPitch = wAmt * math.rad(12) - sAmt * math.rad(8) + rec * math.rad(12)
	local tailYaw   = isMoving and (-walkSin * math.rad(22) * walkMask) or (math.sin(t * 1.8) * math.rad(14) * walkMask) - torsoAtkYaw * 0.4
	local tailPitch = (isMoving and math.rad(14) * walkMask or 0) + sAmt * math.rad(26)

	local localRot: { [string]: CFrame } = {
		Pelvis    = CFrame.identity,
		Tail      = CFrame.Angles(tailPitch, tailYaw, 0),
		Torso     = CFrame.Angles(torsoWalkPitch + torsoBreath + torsoAtkPitch + rec * math.rad(12), torsoWalkYaw + torsoAtkYaw, 0),
		Head      = CFrame.Angles(headPitch, headYaw, 0),
		UpperArmL = CFrame.Angles(armLWalkPitch + armLAtkPitch, 0, armLWalkRoll + armLAtkRoll),
		ForearmL  = CFrame.Angles(elbowLWalk + elbowLAtk, 0, 0),
		UpperArmR = CFrame.Angles(armRIdlePitch + armRAtkPitch + rec * math.rad(16), armRAtkYaw, armRIdleRoll + armRAtkRoll),
		ForearmR  = CFrame.Angles(elbowRIdle + elbowRAtk, 0, 0),
		Weapon    = CFrame.Angles(staffIdlePitch + staffAtkPitch, staffAtkYaw, staffIdleRoll + staffAtkRoll),
		ThighL    = CFrame.Angles(legSwingL + atkThighL, 0, math.rad(-4)),
		ShinL     = CFrame.Angles(kneeBendL + atkShinL, 0, 0),
		ThighR    = CFrame.Angles(legSwingR + atkThighR, 0, math.rad(4)),
		ShinR     = CFrame.Angles(kneeBendR + atkShinR, 0, 0),
	}

	local worldPivot: { [string]: CFrame } = {}
	for _, id in ipairs(rig.anubisOrder) do
		local node: BossParts.Node = rig.anubisNodes[id]
		local parentCF = node.parentName and worldPivot[node.parentName] or pelvisCF
		local pivotCF = parentCF * node.pivotOffset * (localRot[id] or CFrame.identity)
		worldPivot[id] = pivotCF
		for _, jp in ipairs(node.parts) do
			jp.part.CFrame = pivotCF * jp.localCF
		end
	end
end

return DesertAnubisRig
