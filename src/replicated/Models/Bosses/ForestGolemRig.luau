--!strict
-- The Stage 01 boss, the Forest Golem: building it, and its walk, idle and attack poses.
-- A mossy stone golem with glowing emerald runes and shoulder mushrooms, on 11 joints.

local RigTypes = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("RigTypes"))
local BossParts = require(script.Parent:WaitForChild("BossParts"))

local ForestGolemRig = {}

function ForestGolemRig.Build(name: string, scale: number?): RigTypes.ArticulatedRig
	local s = scale or 1.0
	local model = Instance.new("Model")
	model.Name = name

	local stoneMain = Color3.fromRGB(102, 106, 100)
	local stoneLight = Color3.fromRGB(128, 132, 124)
	local stoneDark = Color3.fromRGB(68, 72, 68)
	local jointWood = Color3.fromRGB(76, 50, 28)
	local mossGreen = Color3.fromRGB(72, 138, 38)
	local mossBright = Color3.fromRGB(106, 174, 52)
	local runeEmerald = Color3.fromRGB(52, 255, 132)
	local capRed = Color3.fromRGB(224, 62, 42)
	local stemCream = Color3.fromRGB(242, 232, 206)

	local root = BossParts.make(model, "Root", Vector3.new(1, 1, 1), stoneMain, Enum.Material.SmoothPlastic, false)
	root.Transparency = 1
	model.PrimaryPart = root

	local nodes: { [string]: BossParts.Node } = {}
	local order = { "Pelvis", "Torso", "Head", "UpperArmL", "ForearmL", "UpperArmR", "ForearmR", "ThighL", "ShinL", "ThighR", "ShinR" }

	local function defineNode(id: string, parentName: string?, pivotOffset: CFrame): BossParts.Node
		local n: BossParts.Node = { parentName = parentName, pivotOffset = pivotOffset, parts = {} }
		nodes[id] = n
		return n
	end

	local function addPart(node: BossParts.Node, partName: string, size: Vector3, localCF: CFrame, color: Color3, mat: Enum.Material?, studs: boolean?): Part
		local p = BossParts.make(model, partName, size * s, color, mat, studs)
		table.insert(node.parts, { part = p, localCF = CFrame.new(localCF.Position * s) * (localCF - localCF.Position) })
		return p
	end

	local function addMushroomOn(node: BossParts.Node, basePos: Vector3, ms: number)
		addPart(node, "MushStem", Vector3.new(0.46, 0.78, 0.46) * ms, CFrame.new(basePos + Vector3.new(0, 0.39 * ms, 0)), stemCream, Enum.Material.SmoothPlastic, false)
		addPart(node, "MushCap", Vector3.new(1.38, 0.6, 1.38) * ms, CFrame.new(basePos + Vector3.new(0, 0.92 * ms, 0)), capRed, Enum.Material.Plastic, true)
		addPart(node, "MushSpotA", Vector3.new(0.32, 0.24, 0.32) * ms, CFrame.new(basePos + Vector3.new(0.38 * ms, 1.12 * ms, -0.28 * ms)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
		addPart(node, "MushSpotB", Vector3.new(0.26, 0.22, 0.26) * ms, CFrame.new(basePos + Vector3.new(-0.36 * ms, 1.10 * ms, 0.24 * ms)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, false)
	end

	-- 1. PELVIS (Root hip center at height ~4.8 studs above ground)
	local pelvis = defineNode("Pelvis", nil, CFrame.new(0, 0, 0))
	addPart(pelvis, "PelvisCore", Vector3.new(3.5, 1.5, 2.5), CFrame.new(0, 0, 0), stoneDark)
	addPart(pelvis, "BeltStone", Vector3.new(3.8, 0.65, 2.75), CFrame.new(0, 0.5, 0), stoneLight)
	addPart(pelvis, "WaistRoots", Vector3.new(2.7, 1.25, 2.0), CFrame.new(0, 1.15, 0), jointWood, Enum.Material.Wood)

	-- 2. TORSO (Child of Pelvis — massive broad mossy boulder chest + glowing emerald spiral runes!)
	local torso = defineNode("Torso", "Pelvis", CFrame.new(0, 1.55 * s, 0))
	local chestCore = addPart(torso, "ChestMain", Vector3.new(5.6, 3.8, 3.4), CFrame.new(0, 2.0, 0), stoneMain)
	addPart(torso, "ChestPecL", Vector3.new(2.45, 2.3, 0.85), CFrame.new(-1.35, 2.3, -1.65) * CFrame.Angles(math.rad(-8), math.rad(10), 0), stoneLight)
	addPart(torso, "ChestPecR", Vector3.new(2.45, 2.3, 0.85), CFrame.new(1.35, 2.3, -1.65) * CFrame.Angles(math.rad(-8), math.rad(-10), 0), stoneLight)
	addPart(torso, "ChestAbs", Vector3.new(3.6, 1.4, 2.9), CFrame.new(0, 0.7, -0.15), stoneDark)
	addPart(torso, "BackHump", Vector3.new(4.8, 3.0, 1.6), CFrame.new(0, 2.6, 1.45), stoneDark)
	-- Moss cap, hunched mossy shoulder traps & vine roots draped across upper chest/back
	addPart(torso, "TrapL", Vector3.new(2.2, 1.35, 2.5), CFrame.new(-1.85, 3.65, 0.15) * CFrame.Angles(0, 0, math.rad(18)), stoneLight)
	addPart(torso, "TrapR", Vector3.new(2.2, 1.35, 2.5), CFrame.new(1.85, 3.65, 0.15) * CFrame.Angles(0, 0, math.rad(-18)), stoneLight)
	addPart(torso, "TorsoMossL", Vector3.new(2.35, 0.55, 2.85), CFrame.new(-1.85, 4.3, 0.1) * CFrame.Angles(0, 0, math.rad(14)), mossGreen, Enum.Material.Plastic, true)
	addPart(torso, "TorsoMossR", Vector3.new(2.35, 0.55, 2.85), CFrame.new(1.85, 4.3, 0.1) * CFrame.Angles(0, 0, math.rad(-14)), mossBright, Enum.Material.Plastic, true)
	addPart(torso, "ChestVineL", Vector3.new(0.45, 2.4, 0.45), CFrame.new(-2.4, 2.2, -1.5) * CFrame.Angles(0, 0, math.rad(-16)), jointWood, Enum.Material.Wood)
	addPart(torso, "ChestVineR", Vector3.new(0.45, 2.4, 0.45), CFrame.new(2.4, 2.2, -1.5) * CFrame.Angles(0, 0, math.rad(16)), jointWood, Enum.Material.Wood)
	-- Small glowing forest sprouts on moss collar
	for _, sx in ipairs({ -1.35, 1.45 }) do
		addPart(torso, "SproutStem", Vector3.new(0.16, 0.65, 0.16), CFrame.new(sx, 4.65, -0.15), mossBright, Enum.Material.SmoothPlastic, false)
		addPart(torso, "SproutLeaf", Vector3.new(0.48, 0.22, 0.24), CFrame.new(sx + 0.18, 4.95, -0.15) * CFrame.Angles(0, 0, math.rad(25)), runeEmerald, Enum.Material.Neon, false)
	end

	-- Glowing Neon Emerald Spiral Runes on Left & Right Chest!
	for _, side in ipairs({ -1, 1 }) do
		local rx = side * 1.4
		addPart(torso, "RuneTop", Vector3.new(1.24, 0.3, 0.2), CFrame.new(rx, 2.88, -2.18), runeEmerald, Enum.Material.Neon)
		addPart(torso, "RuneOuter", Vector3.new(0.3, 1.24, 0.2), CFrame.new(rx + side * 0.48, 2.38, -2.18), runeEmerald, Enum.Material.Neon)
		addPart(torso, "RuneBot", Vector3.new(1.02, 0.3, 0.2), CFrame.new(rx + side * 0.08, 1.88, -2.18), runeEmerald, Enum.Material.Neon)
		addPart(torso, "RuneInner", Vector3.new(0.3, 0.72, 0.2), CFrame.new(rx - side * 0.35, 2.24, -2.18), runeEmerald, Enum.Material.Neon)
		addPart(torso, "RuneHook", Vector3.new(0.58, 0.26, 0.2), CFrame.new(rx - side * 0.08, 2.48, -2.18), runeEmerald, Enum.Material.Neon)
	end

	-- Cute Red-Spotted Mushrooms & Green Sprouts on Shoulders/Collar!
	addMushroomOn(torso, Vector3.new(-2.15, 4.45, -0.35), 1.05)
	addMushroomOn(torso, Vector3.new(-2.8, 4.05, 0.5), 0.68)
	addMushroomOn(torso, Vector3.new(2.15, 4.45, -0.25), 1.1)
	addMushroomOn(torso, Vector3.new(2.85, 4.05, 0.45), 0.65)

	-- Orbiting Emerald Forest Fireflies + Warm Emerald Glow!
	local aura = Instance.new("ParticleEmitter")
	aura.Name = "GolemForestFireflies"
	aura.Color = ColorSequence.new(runeEmerald, Color3.fromRGB(205, 255, 195))
	aura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.38 * s),
		NumberSequenceKeypoint.new(1, 0),
	})
	aura.Lifetime = NumberRange.new(1.5, 2.6)
	aura.Rate = 12
	aura.Speed = NumberRange.new(0.8, 2.2)
	aura.SpreadAngle = Vector2.new(180, 180)
	aura.LightEmission = 1
	aura.Parent = chestCore

	local gLight = Instance.new("PointLight")
	gLight.Color = runeEmerald
	gLight.Brightness = 0.65
	gLight.Range = 10 * s
	gLight.Parent = chestCore

	-- 3. HEAD (Child of Torso — bold sculpted granite head, furrowed brow, heavy jaw, glowing emerald eyes & forehead diamond rune!)
	local head = defineNode("Head", "Torso", CFrame.new(0, 3.95 * s, -0.45 * s))
	addPart(head, "Cranium", Vector3.new(3.3, 2.85, 2.95), CFrame.new(0, 1.3, 0), stoneMain)
	addPart(head, "BrowRidge", Vector3.new(3.5, 0.78, 0.85), CFrame.new(0, 1.92, -1.35), stoneLight)
	addPart(head, "Jaw", Vector3.new(3.15, 1.05, 2.85), CFrame.new(0, 0.25, -0.22), stoneLight)
	addPart(head, "MouthCrevice", Vector3.new(2.15, 0.18, 0.22), CFrame.new(0, 0.58, -1.64), Color3.fromRGB(40, 44, 42), Enum.Material.SmoothPlastic, false)
	addPart(head, "NoseBridge", Vector3.new(0.75, 0.75, 0.68), CFrame.new(0, 1.18, -1.52), stoneDark)
	addPart(head, "HeadMoss", Vector3.new(1.65, 0.42, 1.75), CFrame.new(-0.75, 2.78, 0.2), mossGreen, Enum.Material.Plastic, true)
	-- Dark Eye Sockets + Glowing Emerald Eyes!
	local socketDark = Color3.fromRGB(22, 28, 24)
	addPart(head, "EyeSocketL", Vector3.new(1.08, 0.62, 0.28), CFrame.new(-0.82, 1.44, -1.48) * CFrame.Angles(0, 0, math.rad(-10)), socketDark, Enum.Material.SmoothPlastic, false)
	addPart(head, "EyeSocketR", Vector3.new(1.08, 0.62, 0.28), CFrame.new(0.82, 1.44, -1.48) * CFrame.Angles(0, 0, math.rad(10)), socketDark, Enum.Material.SmoothPlastic, false)
	addPart(head, "EyeL", Vector3.new(0.86, 0.42, 0.24), CFrame.new(-0.82, 1.44, -1.58) * CFrame.Angles(0, 0, math.rad(-10)), runeEmerald, Enum.Material.Neon)
	addPart(head, "EyeR", Vector3.new(0.86, 0.42, 0.24), CFrame.new(0.82, 1.44, -1.58) * CFrame.Angles(0, 0, math.rad(10)), runeEmerald, Enum.Material.Neon)
	-- Glowing Emerald Forehead Diamond Rune!
	addPart(head, "ForeheadRune", Vector3.new(0.72, 0.72, 0.22), CFrame.new(0, 2.4, -1.54) * CFrame.Angles(0, 0, math.rad(45)), runeEmerald, Enum.Material.Neon)

	-- 4. LEFT & RIGHT 2-SEGMENT ARMS (Shoulder -> Elbow -> Massive Runed Gauntlet & Clenched Fist!)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local upper = defineNode("UpperArm" .. tag, "Torso", CFrame.new(side * 3.65 * s, 3.25 * s, 0))
		-- Massive mossy stone shoulder boulder
		addPart(upper, "Pauldron_" .. tag, Vector3.new(2.55, 2.35, 2.65), CFrame.new(side * 0.35, 0.25, 0) * CFrame.Angles(0, 0, math.rad(-side * 12)), stoneLight)
		addPart(upper, "PauldronMoss_" .. tag, Vector3.new(1.85, 0.45, 2.1), CFrame.new(side * 0.45, 1.45, 0), mossGreen, Enum.Material.Plastic, true)
		addMushroomOn(upper, Vector3.new(side * 0.7, 1.65, -0.2), 0.72)
		-- Stone upper arm + woody elbow joint
		addPart(upper, "Bicep_" .. tag, Vector3.new(1.85, 2.15, 1.9), CFrame.new(side * 0.5, -1.35, 0), stoneMain)
		addPart(upper, "ElbowWood_" .. tag, Vector3.new(1.3, 0.85, 1.3), CFrame.new(side * 0.55, -2.55, 0), jointWood, Enum.Material.Wood)

		-- Forearm (child of UpperArm — bends cleanly at the elbow!)
		local fore = defineNode("Forearm" .. tag, "UpperArm" .. tag, CFrame.new(side * 0.55 * s, -2.65 * s, 0))
		addPart(fore, "Gauntlet_" .. tag, Vector3.new(2.35, 2.65, 2.45), CFrame.new(0, -1.35, -0.1), stoneLight)
		addPart(fore, "GauntletMoss_" .. tag, Vector3.new(1.6, 0.45, 1.7), CFrame.new(side * 0.3, -0.25, 0.2), mossBright, Enum.Material.Plastic, true)
		-- Glowing Emerald Runes on outer & front forearm!
		addPart(fore, "ArmRuneA_" .. tag, Vector3.new(0.24, 1.05, 0.28), CFrame.new(side * 1.24, -1.25, -0.25) * CFrame.Angles(math.rad(16), 0, 0), runeEmerald, Enum.Material.Neon)
		addPart(fore, "ArmRuneB_" .. tag, Vector3.new(0.24, 0.72, 0.28), CFrame.new(side * 1.24, -1.35, 0.28) * CFrame.Angles(math.rad(-22), 0, 0), runeEmerald, Enum.Material.Neon)
		addPart(fore, "ArmRuneFront_" .. tag, Vector3.new(0.28, 1.02, 0.24), CFrame.new(0, -1.25, -1.32) * CFrame.Angles(0, 0, math.rad(side * 18)), runeEmerald, Enum.Material.Neon)
		-- Massive clenched stone fist + sculpted knuckles + thumb + knuckle rune
		addPart(fore, "FistMain_" .. tag, Vector3.new(2.45, 2.05, 2.35), CFrame.new(0, -3.55, -0.25), stoneMain)
		addPart(fore, "FistThumb_" .. tag, Vector3.new(0.85, 1.05, 1.05), CFrame.new(-side * 1.1, -3.5, -1.05), stoneLight)
		for fi, fz in ipairs({ -0.78, -0.1, 0.58 }) do
			addPart(fore, string.format("Finger%d_%s", fi, tag), Vector3.new(0.82, 0.85, 0.62), CFrame.new(-side * 0.52, -4.45, fz - 0.15) * CFrame.Angles(0, 0, math.rad(side * 18)), stoneLight)
		end
		addPart(fore, "FistRune_" .. tag, Vector3.new(0.2, 0.52, 0.52), CFrame.new(side * 1.26, -3.45, -0.25) * CFrame.Angles(math.rad(45), 0, 0), runeEmerald, Enum.Material.Neon)
	end

	-- 5. LEFT & RIGHT 2-SEGMENT LEGS (Hip -> Knee -> Heavy 3-Toed Mossy Stone Foot!)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local thigh = defineNode("Thigh" .. tag, "Pelvis", CFrame.new(side * 1.55 * s, -0.55 * s, 0))
		addPart(thigh, "ThighStone_" .. tag, Vector3.new(1.95, 2.35, 2.1), CFrame.new(side * 0.15, -1.1, 0), stoneLight)
		addPart(thigh, "ThighMoss_" .. tag, Vector3.new(1.4, 0.4, 1.4), CFrame.new(side * 0.2, -0.25, -0.7), mossGreen, Enum.Material.Plastic, true)
		addPart(thigh, "KneeWood_" .. tag, Vector3.new(1.35, 0.75, 1.35), CFrame.new(side * 0.18, -2.35, 0.05), jointWood, Enum.Material.Wood)

		-- Shin (child of Thigh — bends realistically at the knee!)
		local shin = defineNode("Shin" .. tag, "Thigh" .. tag, CFrame.new(side * 0.18 * s, -2.4 * s, 0.05 * s))
		addPart(shin, "KneeCap_" .. tag, Vector3.new(1.65, 1.15, 0.85), CFrame.new(0, 0.05, -0.95), stoneLight)
		addPart(shin, "ShinStone_" .. tag, Vector3.new(2.05, 1.95, 2.15), CFrame.new(0, -1.15, 0), stoneMain)
		addPart(shin, "FootBase_" .. tag, Vector3.new(2.35, 0.95, 2.95), CFrame.new(0, -2.35, -0.35), stoneDark)
		addPart(shin, "FootMoss_" .. tag, Vector3.new(2.1, 0.3, 1.6), CFrame.new(0, -1.85, -0.7), mossGreen, Enum.Material.Plastic, true)
		-- 3 sculpted stone toes
		for _, tx in ipairs({ -0.72, 0, 0.72 }) do
			addPart(shin, "Toe_" .. tag, Vector3.new(0.58, 0.65, 0.75), CFrame.new(tx, -2.5, -1.95), stoneLight)
		end
	end

	local rig: any = {
		model = model,
		root = root,
		bodyParts = {},
		joints = {},
		baseHipHeight = 5.75 * s,
		scale = s,
		isGolem = true,
		golemNodes = nodes,
		golemOrder = order,
	}
	return rig :: RigTypes.ArticulatedRig
end

function ForestGolemRig.Animate(rig: any, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?, skill: string?)
	local isMoving = moveSpeed > 0.8
	local sAmt = math.clamp(strike or 0, 0, 1)
	local wAmt = math.clamp(wind or 0, 0, 1)
	local rec = math.clamp(recoil or 0, 0, 1)
	local s = rig.scale or 1
	local isSmash = (skill == "GroundSmash")
	local isHeavy = (skill == "HeavyStrike")

	-- Heavy rhythmic bipedal walk cycle
	local freq = isMoving and 5.6 or 1.8
	local phase = t * freq
	local walkSin = math.sin(phase)
	local walkCos = math.cos(phase)

	local atkBlend = math.clamp(wAmt + sAmt, 0, 1)
	local walkMask = 1 - atkBlend

	-- Pelvis weight shift & heavy footstep stomp bob
	local stompBob = isMoving and (math.abs(walkCos) * 0.42 * s * walkMask) or (math.sin(t * 1.9) * 0.1 * s * walkMask)
	local hipSway = isMoving and (walkSin * 0.28 * s * walkMask) or 0
	local hipRoll = isMoving and (walkSin * math.rad(4.5) * walkMask) or 0
	local crouchY = -(wAmt * (isSmash and 0.55 or 0.35) + sAmt * (isSmash and 1.38 or 1.05)) * s
	local lungeZ = -(sAmt * (isHeavy and 2.35 or 1.95) - wAmt * 0.55) * s

	local pelvisCF = rootCF * CFrame.new(hipSway, stompBob + crouchY, lungeZ) * CFrame.Angles(0, 0, hipRoll)
	rig.root.CFrame = pelvisCF

	-- Hierarchical local joint rotations!
	local legSwingL = isMoving and (walkSin * math.rad(34) * walkMask) or 0
	local legSwingR = isMoving and (-walkSin * math.rad(34) * walkMask) or 0
	-- Real knee flexion on the lifted swinging leg (always bends backward <= 0)!
	local kneeBendL = isMoving and (-math.max(0, walkCos) * math.rad(46) * walkMask) or math.rad(-6)
	local kneeBendR = isMoving and (-math.max(0, -walkCos) * math.rad(46) * walkMask) or math.rad(-6)

	-- Torso breathing, walk counter-twist, attack windup lean-back & slam forward!
	local torsoPitch = (isMoving and math.rad(-6) * walkMask or 0) + wAmt * math.rad(isSmash and 22 or 16) - sAmt * math.rad(isSmash and 42 or 36) + rec * math.rad(14)
	local heavyTwist = isHeavy and (-wAmt * math.rad(28) + sAmt * math.rad(32)) or 0
	local torsoYaw = (isMoving and (-walkSin * math.rad(9) * walkMask) or (math.sin(t * 1.1) * math.rad(5) * walkMask)) + heavyTwist

	-- Arms: counter-swing while walking; GroundSmash raises BOTH massive arms sky-high; HeavyStrike puts extra right-arm cleave!
	local armWalkL = (isMoving and (-walkSin * math.rad(28)) or math.rad(4)) * walkMask
	local armWalkR = (isMoving and (walkSin * math.rad(28)) or math.rad(4)) * walkMask
	local elbowWalkL = (isMoving and (math.rad(18) + math.max(0, -walkSin) * math.rad(26)) or math.rad(20)) * walkMask
	local elbowWalkR = (isMoving and (math.rad(18) + math.max(0, walkSin) * math.rad(26)) or math.rad(20)) * walkMask

	local atkArmPitchL = wAmt * math.rad(isSmash and 166 or (isHeavy and 92 or 154)) + sAmt * math.rad(isSmash and 48 or (isHeavy and 28 or 56))
	local atkArmPitchR = wAmt * math.rad(isSmash and 166 or (isHeavy and 164 or 154)) + sAmt * math.rad(isSmash and 48 or (isHeavy and 62 or 56))
	local atkArmFlare = wAmt * math.rad(isSmash and 24 or 16) - sAmt * math.rad(6)
	local atkElbowFlex = wAmt * math.rad(34) + sAmt * math.rad(12)

	local headYaw = (isMoving or atkBlend > 0.05) and (-heavyTwist * 0.4) or (math.sin(t * 0.9) * math.rad(18))
	local headPitch = wAmt * math.rad(14) - sAmt * math.rad(10) + rec * math.rad(12)

	local localRot: { [string]: CFrame } = {
		Pelvis = CFrame.identity,
		Torso = CFrame.Angles(torsoPitch, torsoYaw, 0),
		Head = CFrame.Angles(headPitch, headYaw, 0),
		UpperArmL = CFrame.Angles(armWalkL + atkArmPitchL, 0, math.rad(-8) - atkArmFlare),
		ForearmL = CFrame.Angles(elbowWalkL + atkElbowFlex, 0, 0),
		UpperArmR = CFrame.Angles(armWalkR + atkArmPitchR, 0, math.rad(8) + atkArmFlare),
		ForearmR = CFrame.Angles(elbowWalkR + atkElbowFlex, 0, 0),
		ThighL = CFrame.Angles(legSwingL + wAmt * math.rad(14) + sAmt * math.rad(24), 0, math.rad(-4)),
		ShinL = CFrame.Angles(kneeBendL - wAmt * math.rad(22) - sAmt * math.rad(36), 0, 0),
		ThighR = CFrame.Angles(legSwingR + wAmt * math.rad(14) + sAmt * math.rad(24), 0, math.rad(4)),
		ShinR = CFrame.Angles(kneeBendR - wAmt * math.rad(22) - sAmt * math.rad(36), 0, 0),
	}

	local worldPivot: { [string]: CFrame } = {}
	for _, id in ipairs(rig.golemOrder) do
		local node: BossParts.Node = rig.golemNodes[id]
		local parentCF = node.parentName and worldPivot[node.parentName] or pelvisCF
		local pivotCF = parentCF * node.pivotOffset * (localRot[id] or CFrame.identity)
		worldPivot[id] = pivotCF
		for _, jp in ipairs(node.parts) do
			jp.part.CFrame = pivotCF * jp.localCF
		end
	end
end

return ForestGolemRig
