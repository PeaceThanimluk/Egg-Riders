--!strict
-- Egg Riders Articulated Stud-Voxel ModelFactory
-- Builds charming stud-textured animals with real moving joints (4 legs, head/neck, tail)
-- and stepped stud-voxel eggs matching the game's bright stud-fantasy art style.

local ModelFactory = {}
local ForestPetBuilders = require(script.Parent:WaitForChild("ForestPetBuilders"))

export type JointPart = {
	part: BasePart,
	localCF: CFrame, -- offset relative to joint pivot
}

export type Joint = {
	pivotOffset: CFrame, -- pivot relative to root
	parts: { JointPart },
}

export type ArticulatedRig = {
	model: Model,
	root: BasePart,
	bodyParts: { JointPart },
	joints: { [string]: Joint }, -- "FL", "FR", "BL", "BR", "Head", "Tail"
	baseHipHeight: number,
	groundHipHeight: number?,
	hoverHeight: number?,
	hoverAmp: number?,
	hoverFreq: number?,
	rainbow: { BasePart }?,
	hueTick: number?,
	scale: number,
	petScale: number?,
	isBird: boolean?,
	isWinged: boolean?,
	_origScaleData: any?,
}

local function makeStudPart(props: {
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	studs: boolean?,
	parent: Instance,
	transparency: number?,
}): Part
	local p = Instance.new("Part")
	p.Name = props.name
	p.Size = props.size
	p.Color = props.color
	p.Material = props.material or Enum.Material.Plastic
	if props.studs ~= false then
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Studs
		p.FrontSurface = Enum.SurfaceType.Studs
		p.BackSurface = Enum.SurfaceType.Studs
		p.LeftSurface = Enum.SurfaceType.Studs
		p.RightSurface = Enum.SurfaceType.Studs
	else
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = true
	p.Transparency = props.transparency or 0
	p.Parent = props.parent
	return p
end

local function addToBody(rig: ArticulatedRig, part: BasePart, offset: CFrame)
	table.insert(rig.bodyParts, { part = part, localCF = offset })
end

local function createJoint(rig: ArticulatedRig, name: string, pivotOffset: CFrame): Joint
	local j: Joint = {
		pivotOffset = pivotOffset,
		parts = {},
	}
	rig.joints[name] = j
	return j
end

local function addToJoint(joint: Joint, part: BasePart, offsetFromPivot: CFrame)
	table.insert(joint.parts, { part = part, localCF = offsetFromPivot })
end


local SEGMENT_TO_JOINT: { [string]: string } = {
	["front left leg"] = "FL",
	["front right leg"] = "FR",
	["back left leg"] = "BL",
	["back right leg"] = "BR",
	["head"] = "Head",
	["tail"] = "Tail",
}

local function computeJointPivot(segName: string, localCF: CFrame, partSize: Vector3): CFrame
	local p = localCF.Position
	if segName == "head" then
		-- Neck base pivot
		return CFrame.new(p + Vector3.new(0, -partSize.Y * 0.34, partSize.Z * 0.34))
	elseif segName == "tail" then
		-- Tail base pivot
		return CFrame.new(p + Vector3.new(0, -partSize.Y * 0.25, -partSize.Z * 0.42))
	else
		-- Leg hip/shoulder pivot near top of leg
		return CFrame.new(p + Vector3.new(0, partSize.Y * 0.42, 0))
	end
end

local function buildFromSegmentedAsset(name: string, template: Model): ArticulatedRig
	local clone = template:Clone()
	clone.Name = name
	local root = clone:FindFirstChild("Root") :: BasePart
	if not root then
		local cf = clone:GetBoundingBox()
		root = makeStudPart({
			name = "Root",
			size = Vector3.new(0.5, 0.5, 0.5),
			color = Color3.new(1, 1, 1),
			studs = false,
			transparency = 1,
			parent = clone,
		})
		root.CFrame = CFrame.new(cf.Position)
		clone.PrimaryPart = root
	end

	local factor = 1
	if factor ~= 1 then clone:ScaleTo(clone:GetScale()*factor) end
	local rootCF = root.CFrame
	local baseHipHeight = (template:GetAttribute("BaseHipHeight") :: number?) or 2.1
	local modelScale = (template:GetAttribute("ModelScale") :: number?) or 1.2

	local rig: ArticulatedRig = {
		model = clone,
		root = root,
		bodyParts = {},
		joints = {},
		baseHipHeight = baseHipHeight*factor,
		scale = modelScale*factor,
	}

	for _, child in ipairs(clone:GetChildren()) do
		if child:IsA("BasePart") and child ~= root then
			local relCF = rootCF:ToObjectSpace(child.CFrame)
			local jointKey = SEGMENT_TO_JOINT[string.lower(child.Name)]
			if jointKey then
				local pivotCF = computeJointPivot(string.lower(child.Name), relCF, child.Size)
				local j = createJoint(rig, jointKey, pivotCF)
				addToJoint(j, child, pivotCF:ToObjectSpace(relCF))
			else
				addToBody(rig, child, relCF)
			end
		end
	end

	return rig
end

function ModelFactory.BuildAnimalRig(name: string, species: string): ArticulatedRig
	local assets = script.Parent and script.Parent.Parent and script.Parent.Parent:FindFirstChild("Assets")
	local assetTemplate = assets and assets:FindFirstChild(species)
	if assetTemplate and assetTemplate:IsA("Model") then
		return buildFromSegmentedAsset(name, assetTemplate)
	end
	if species == "ForestGolem" then
		return ModelFactory.BuildForestGolemRig(name, 1.0)
	end
	if species == "DesertAnubis" then
		return ModelFactory.BuildDesertAnubisRig(name, 1.0)
	end
	if ForestPetBuilders.Has(species) then
		return ForestPetBuilders.Build(name, species)
	end
	-- Safe fallback for any legacy species name to our bespoke Puppy builder
	return ForestPetBuilders.Build(name, "Puppy")
end

-- Scale an ArticulatedRig relative to its original unscaled geometry (idempotent, never compounds).
local function scaleLocalCF(c: CFrame, factor: number): CFrame
	return CFrame.new(c.Position * factor) * (c - c.Position)
end

function ModelFactory.ScaleRig(rig: ArticulatedRig, factor: number)
	local f = if typeof(factor) == "number" and factor > 0 then factor else 1
	local orig = rig._origScaleData
	if not orig then
		local origBodyParts = table.create(#rig.bodyParts)
		for i, bp in ipairs(rig.bodyParts) do
			origBodyParts[i] = { size = bp.part.Size, localCF = bp.localCF }
		end
		local origJoints: { [string]: { pivotOffset: CFrame, parts: { { size: Vector3, localCF: CFrame } } } } = {}
		for key, j in pairs(rig.joints) do
			local jpOrig = table.create(#j.parts)
			for i, jp in ipairs(j.parts) do
				jpOrig[i] = { size = jp.part.Size, localCF = jp.localCF }
			end
			origJoints[key] = { pivotOffset = j.pivotOffset, parts = jpOrig }
		end
		local origLights = {}
		local origEmitters = {}
		for _, desc in ipairs(rig.model:GetDescendants()) do
			if desc:IsA("PointLight") then
				table.insert(origLights, { light = desc, range = desc.Range })
			elseif desc:IsA("ParticleEmitter") then
				table.insert(origEmitters, { emitter = desc, size = desc.Size })
			end
		end
		orig = {
			baseHipHeight = rig.baseHipHeight,
			groundHipHeight = rig.groundHipHeight,
			hoverHeight = rig.hoverHeight,
			scale = rig.scale,
			bodyParts = origBodyParts,
			joints = origJoints,
			lights = origLights,
			emitters = origEmitters,
			applied = 1,
		}
		rig._origScaleData = orig
	end

	if math.abs(orig.applied - f) <= 0.0005 then
		rig.petScale = f
		return
	end
	orig.applied = f
	rig.petScale = f
	rig.baseHipHeight = orig.baseHipHeight * f
	if orig.groundHipHeight ~= nil then
		rig.groundHipHeight = orig.groundHipHeight * f
	end
	if orig.hoverHeight ~= nil then
		rig.hoverHeight = orig.hoverHeight * f
	end
	rig.scale = orig.scale * f

	for i, bp in ipairs(rig.bodyParts) do
		local ob = orig.bodyParts[i]
		if ob then
			bp.part.Size = ob.size * f
			bp.localCF = scaleLocalCF(ob.localCF, f)
		end
	end
	for key, j in pairs(rig.joints) do
		local oj = orig.joints[key]
		if oj then
			j.pivotOffset = scaleLocalCF(oj.pivotOffset, f)
			for i, jp in ipairs(j.parts) do
				local op = oj.parts[i]
				if op then
					jp.part.Size = op.size * f
					jp.localCF = scaleLocalCF(op.localCF, f)
				end
			end
		end
	end
	for _, item in ipairs(orig.lights) do
		if item.light.Parent then
			item.light.Range = item.range * f
		end
	end
	for _, item in ipairs(orig.emitters) do
		if item.emitter.Parent then
			local kps = {}
			for _, kp in ipairs(item.size.Keypoints) do
				table.insert(kps, NumberSequenceKeypoint.new(kp.Time, kp.Value * f, kp.Envelope * f))
			end
			item.emitter.Size = NumberSequence.new(kps)
		end
	end
end

-- Update all articulated joints for a rig at world rootCF
local finishes: {[string]:Color3} = {
	Silver = Color3.fromRGB(180,202,225), Gold = Color3.fromRGB(255,174,27),
	Diamond = Color3.fromRGB(59,227,255), Rainbow = Color3.fromRGB(255,82,173),
}
function ModelFactory.Mutate(rig: ArticulatedRig, mutation: string?)
	if not mutation or not finishes[mutation] then return end
	local parts = {}
	for _,part in rig.model:GetChildren() do
		if part:IsA("BasePart") and part ~= rig.root
			and not part.Name:find("Eye") and not part.Name:find("Glint")
			and not part.Name:find("Socket") and not part.Name:find("Nose")
			and not part.Name:find("Mouth") and not part.Name:find("Nostril")
			and not part.Name:find("Whisker") and not part.Name:find("Collar")
			and not part.Name:find("CrownGem") and not part.Name:find("Hoof")
			and not part.Name:find("Claw") then
			local color = finishes[mutation]
			if part.Name:find("Belly") or part.Name:find("Chest") or part.Name:find("Tip") or part.Name:find("Inner") or part.Name:find("Muzzle") or part.Name:find("Flame") or part.Name:find("Crystal") then
				color = color:Lerp(Color3.new(1,1,1),.48)
			end
			part.Material = mutation == "Diamond" and Enum.Material.Glass or Enum.Material.Metal
			part.Reflectance = .13
			part.Color = color
			if mutation == "Rainbow" then
				table.insert(parts,part)
				part.Color = Color3.fromHSV((#parts*.083)%1,.77,1)
			end
		end
	end
	if #parts>0 then rig.rainbow = parts end
	rig.model:SetAttribute("Mutation",mutation)
end

----------------------------------------------------------------------
-- ARTICULATED BIPEDAL FOREST GOLEM BOSS (12-Joint Hierarchical Skeleton)
-- Matches the Mossy Stone Golem with Glowing Emerald Runes & Shoulder Mushrooms
----------------------------------------------------------------------
export type GolemNode = {
	parentName: string?, -- nil means attached to Root/Pelvis
	pivotOffset: CFrame, -- offset relative to parent pivot
	parts: { JointPart },
}

local function makeGolemPart(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material?, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.Slate
	if studs == true then
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Studs
		p.FrontSurface = Enum.SurfaceType.Studs
		p.BackSurface = Enum.SurfaceType.Studs
		p.LeftSurface = Enum.SurfaceType.Studs
		p.RightSurface = Enum.SurfaceType.Studs
	else
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = true
	p.Parent = parent
	return p
end

function ModelFactory.BuildForestGolemRig(name: string, scale: number?): ArticulatedRig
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

	local root = makeGolemPart(model, "Root", Vector3.new(1, 1, 1), stoneMain, Enum.Material.SmoothPlastic, false)
	root.Transparency = 1
	model.PrimaryPart = root

	local nodes: { [string]: GolemNode } = {}
	local order = { "Pelvis", "Torso", "Head", "UpperArmL", "ForearmL", "UpperArmR", "ForearmR", "ThighL", "ShinL", "ThighR", "ShinR" }

	local function defineNode(id: string, parentName: string?, pivotOffset: CFrame): GolemNode
		local n: GolemNode = { parentName = parentName, pivotOffset = pivotOffset, parts = {} }
		nodes[id] = n
		return n
	end

	local function addPart(node: GolemNode, partName: string, size: Vector3, localCF: CFrame, color: Color3, mat: Enum.Material?, studs: boolean?): Part
		local p = makeGolemPart(model, partName, size * s, color, mat, studs)
		table.insert(node.parts, { part = p, localCF = CFrame.new(localCF.Position * s) * (localCF - localCF.Position) })
		return p
	end

	local function addMushroomOn(node: GolemNode, basePos: Vector3, ms: number)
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
	return rig :: ArticulatedRig
end

local function animateGolemRig(rig: any, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?)
	local isMoving = moveSpeed > 0.8
	local sAmt = math.clamp(strike or 0, 0, 1)
	local wAmt = math.clamp(wind or 0, 0, 1)
	local rec = math.clamp(recoil or 0, 0, 1)
	local s = rig.scale or 1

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
	local crouchY = -(wAmt * 0.35 + sAmt * 1.05) * s
	local lungeZ = -(sAmt * 1.95 - wAmt * 0.55) * s

	local pelvisCF = rootCF * CFrame.new(hipSway, stompBob + crouchY, lungeZ) * CFrame.Angles(0, 0, hipRoll)
	rig.root.CFrame = pelvisCF

	-- Hierarchical local joint rotations!
	local legSwingL = isMoving and (walkSin * math.rad(34) * walkMask) or 0
	local legSwingR = isMoving and (-walkSin * math.rad(34) * walkMask) or 0
	-- Real knee flexion on the lifted swinging leg (always bends backward <= 0)!
	local kneeBendL = isMoving and (-math.max(0, walkCos) * math.rad(46) * walkMask) or math.rad(-6)
	local kneeBendR = isMoving and (-math.max(0, -walkCos) * math.rad(46) * walkMask) or math.rad(-6)

	-- Torso breathing, walk counter-twist, attack windup lean-back & slam forward!
	local torsoPitch = (isMoving and math.rad(-6) * walkMask or 0) + wAmt * math.rad(16) - sAmt * math.rad(36) + rec * math.rad(14)
	local torsoYaw = isMoving and (-walkSin * math.rad(9) * walkMask) or (math.sin(t * 1.1) * math.rad(5) * walkMask)

	-- Arms: counter-swing while walking; BOTH massive arms raise overhead (+154°) & SLAM DOWN IN FRONT (+56° local -> crashes into ground!)
	local armWalkL = (isMoving and (-walkSin * math.rad(28)) or math.rad(4)) * walkMask
	local armWalkR = (isMoving and (walkSin * math.rad(28)) or math.rad(4)) * walkMask
	local elbowWalkL = (isMoving and (math.rad(18) + math.max(0, -walkSin) * math.rad(26)) or math.rad(20)) * walkMask
	local elbowWalkR = (isMoving and (math.rad(18) + math.max(0, walkSin) * math.rad(26)) or math.rad(20)) * walkMask

	local atkArmPitch = wAmt * math.rad(154) + sAmt * math.rad(56)
	local atkArmFlare = wAmt * math.rad(16) - sAmt * math.rad(6)
	local atkElbowFlex = wAmt * math.rad(34) + sAmt * math.rad(12)

	local headYaw = (isMoving or atkBlend > 0.05) and 0 or (math.sin(t * 0.9) * math.rad(18))
	local headPitch = wAmt * math.rad(14) - sAmt * math.rad(10) + rec * math.rad(12)

	local localRot: { [string]: CFrame } = {
		Pelvis = CFrame.identity,
		Torso = CFrame.Angles(torsoPitch, torsoYaw, 0),
		Head = CFrame.Angles(headPitch, headYaw, 0),
		UpperArmL = CFrame.Angles(armWalkL + atkArmPitch, 0, math.rad(-8) - atkArmFlare),
		ForearmL = CFrame.Angles(elbowWalkL + atkElbowFlex, 0, 0),
		UpperArmR = CFrame.Angles(armWalkR + atkArmPitch, 0, math.rad(8) + atkArmFlare),
		ForearmR = CFrame.Angles(elbowWalkR + atkElbowFlex, 0, 0),
		ThighL = CFrame.Angles(legSwingL + wAmt * math.rad(14) + sAmt * math.rad(24), 0, math.rad(-4)),
		ShinL = CFrame.Angles(kneeBendL - wAmt * math.rad(22) - sAmt * math.rad(36), 0, 0),
		ThighR = CFrame.Angles(legSwingR + wAmt * math.rad(14) + sAmt * math.rad(24), 0, math.rad(4)),
		ShinR = CFrame.Angles(kneeBendR - wAmt * math.rad(22) - sAmt * math.rad(36), 0, 0),
	}

	local worldPivot: { [string]: CFrame } = {}
	for _, id in ipairs(rig.golemOrder) do
		local node: GolemNode = rig.golemNodes[id]
		local parentCF = node.parentName and worldPivot[node.parentName] or pelvisCF
		local pivotCF = parentCF * node.pivotOffset * (localRot[id] or CFrame.identity)
		worldPivot[id] = pivotCF
		for _, jp in ipairs(node.parts) do
			jp.part.CFrame = pivotCF * jp.localCF
		end
	end
end

----------------------------------------------------------------------
-- ARTICULATED BIPEDAL DESERT ANUBIS GUARDIAN BOSS (14-Joint Skeleton + Staff)
-- Matches the Egyptian Jackal Warrior with Nemes Headdress, Winged Left Bracer & Glowing Staff
----------------------------------------------------------------------
function ModelFactory.BuildDesertAnubisRig(name: string, scale: number?): ArticulatedRig
	local s = scale or 1.0
	local model = Instance.new("Model")
	model.Name = name

	-- Faithful Egyptian Stud-Voxel Palette (warm chocolate-bronze fur + royal gold + navy + glowing cyan!)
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
	local goldDeep   = Color3.fromRGB(162, 108, 18)
	local staffWood  = Color3.fromRGB(116, 78, 46)
	local runeCyan   = Color3.fromRGB(62, 242, 236)
	local runeCore   = Color3.fromRGB(168, 255, 250)

	local root = makeGolemPart(model, "Root", Vector3.new(1, 1, 1), skinMain, Enum.Material.SmoothPlastic, false)
	root.Transparency = 1
	model.PrimaryPart = root

	local nodes: { [string]: GolemNode } = {}
	local order = {
		"Pelvis", "Tail", "Torso", "Head",
		"UpperArmL", "ForearmL",
		"UpperArmR", "ForearmR", "Weapon",
		"ThighL", "ShinL", "ThighR", "ShinR",
	}

	local function defineNode(id: string, parentName: string?, pivotOffset: CFrame): GolemNode
		local n: GolemNode = { parentName = parentName, pivotOffset = pivotOffset, parts = {} }
		nodes[id] = n
		return n
	end

	local function addPart(node: GolemNode, partName: string, size: Vector3, localCF: CFrame, color: Color3, mat: Enum.Material?, studs: boolean?): Part
		local p = makeGolemPart(model, partName, size * s, color, mat or Enum.Material.Plastic, studs == true)
		table.insert(node.parts, { part = p, localCF = CFrame.new(localCF.Position * s) * (localCF - localCF.Position) })
		return p
	end

	-- 1. PELVIS (Hip center at Y = 5.55*s; Egyptian Gold/Cyan Belt + Navy & Gold Kilt/Tabard!)
	local pelvis = defineNode("Pelvis", nil, CFrame.new(0, 0, 0))
	addPart(pelvis, "PelvisCore", Vector3.new(3.0, 1.35, 2.05), CFrame.new(0, 0, 0), skinDark, Enum.Material.Plastic, true)
	-- Ornate Royal Egyptian Belt with Glowing Cyan Hieroglyph Band & Central Square Buckle!
	addPart(pelvis, "BeltGoldTop", Vector3.new(3.32, 0.24, 2.34), CFrame.new(0, 0.72, 0), goldBright, Enum.Material.Metal, false)
	addPart(pelvis, "BeltSlate",   Vector3.new(3.26, 0.64, 2.28), CFrame.new(0, 0.34, 0), slateArmor, Enum.Material.Plastic, true)
	addPart(pelvis, "BeltGoldBot", Vector3.new(3.32, 0.24, 2.34), CFrame.new(0, -0.04, 0), goldBright, Enum.Material.Metal, false)
	-- Belt buckle (front square gold frame + glowing cyan hieroglyph core!)
	addPart(pelvis, "BuckleFrame", Vector3.new(1.02, 1.02, 0.32), CFrame.new(0, 0.34, -1.24), goldBright, Enum.Material.Metal, false)
	addPart(pelvis, "BuckleRune",  Vector3.new(0.68, 0.68, 0.38), CFrame.new(0, 0.34, -1.28), runeCyan, Enum.Material.Neon, false)
	-- Belt cyan side & back rune accents
	for _, bx in ipairs({ -1.05, 1.05 }) do
		addPart(pelvis, "BeltRuneF", Vector3.new(0.55, 0.32, 0.16), CFrame.new(bx, 0.34, -1.16), runeCyan, Enum.Material.Neon, false)
		addPart(pelvis, "BeltRuneB", Vector3.new(0.62, 0.32, 0.16), CFrame.new(bx * 0.85, 0.34, 1.16), runeCyan, Enum.Material.Neon, false)
	end
	addPart(pelvis, "BeltRuneBackC", Vector3.new(0.55, 0.32, 0.16), CFrame.new(0, 0.34, 1.16), runeCyan, Enum.Material.Neon, false)

	-- Royal Navy & Gold Front Center Tabard (pointed diamond tip) + Back Tabard!
	for _, fz in ipairs({ -1.18, 1.18 }) do
		local dir = (fz < 0) and -1 or 1
		addPart(pelvis, "TabardGold", Vector3.new(1.42, 2.45, 0.22), CFrame.new(0, -1.35, fz), goldBright, Enum.Material.Plastic, false)
		addPart(pelvis, "TabardNavy", Vector3.new(1.06, 2.35, 0.26), CFrame.new(0, -1.30, fz + dir * 0.03), navyMain, Enum.Material.Plastic, true)
		addPart(pelvis, "TabardV",    Vector3.new(0.42, 1.75, 0.30), CFrame.new(0, -1.20, fz + dir * 0.05), goldRich, Enum.Material.Metal, false)
		addPart(pelvis, "TabardTipG", Vector3.new(0.98, 0.98, 0.22), CFrame.new(0, -2.55, fz) * CFrame.Angles(0, 0, math.rad(45)), goldBright, Enum.Material.Plastic, false)
		addPart(pelvis, "TabardTipN", Vector3.new(0.68, 0.68, 0.28), CFrame.new(0, -2.45, fz + dir * 0.04) * CFrame.Angles(0, 0, math.rad(45)), navyMain, Enum.Material.Plastic, false)
	end
	-- Flared Side Kilt Tassets (Navy plates with golden trim bordering hips!)
	for _, side in ipairs({ -1, 1 }) do
		local tCF = CFrame.new(side * 1.62, -1.15, 0) * CFrame.Angles(0, 0, math.rad(-side * 15))
		addPart(pelvis, "TassetGold", Vector3.new(0.28, 2.25, 2.25), tCF, goldBright, Enum.Material.Plastic, false)
		addPart(pelvis, "TassetNavy", Vector3.new(0.32, 2.00, 1.88), tCF * CFrame.new(side * 0.04, 0.06, 0), navyMain, Enum.Material.Plastic, true)
		addPart(pelvis, "TassetDiag", Vector3.new(0.34, 1.90, 0.32), tCF * CFrame.new(side * 0.06, 0.0, -0.52), navyDark, Enum.Material.Plastic, false)
	end

	-- 2. TAIL (Child of Pelvis — 3 connected jackal tail segments draping smoothly backward along +Z!)
	local tail = defineNode("Tail", "Pelvis", CFrame.new(0, -0.35 * s, 1.15 * s))
	addPart(tail, "TailSeg1", Vector3.new(0.64, 1.65, 0.64), CFrame.new(0, -0.68, 0.34) * CFrame.Angles(math.rad(-26), 0, 0), skinDark, Enum.Material.Plastic, true)
	addPart(tail, "TailSeg2", Vector3.new(0.54, 1.75, 0.54), CFrame.new(0, -1.96, 1.10) * CFrame.Angles(math.rad(-34), 0, 0), skinMain, Enum.Material.Plastic, true)
	addPart(tail, "TailTip",  Vector3.new(0.42, 1.25, 0.42), CFrame.new(0, -3.02, 1.94) * CFrame.Angles(math.rad(-44), 0, 0), skinDeep, Enum.Material.Plastic, true)

	-- 3. TORSO (Child of Pelvis — Athletic Muscular V-Tapered Jackal Torso + Broad Golden & Turquoise Usekh Collar!)
	local torso = defineNode("Torso", "Pelvis", CFrame.new(0, 1.05 * s, 0))
	local chestCore = addPart(torso, "TorsoCore", Vector3.new(3.75, 2.95, 2.15), CFrame.new(0, 1.85, 0), skinMain, Enum.Material.Plastic, true)
	addPart(torso, "TorsoWaist", Vector3.new(2.75, 1.25, 1.85), CFrame.new(0, 0.45, 0), skinDark, Enum.Material.Plastic, true)
	-- Sculpted muscular pecs + golden under-pec armor trim + 6-pack abs + sculpted back lats!
	for _, side in ipairs({ -1, 1 }) do
		addPart(torso, "Pec",      Vector3.new(1.62, 1.28, 0.52), CFrame.new(side * 0.92, 2.15, -1.05) * CFrame.Angles(math.rad(-6), math.rad(-side * 8), 0), skinLight, Enum.Material.Plastic, true)
		addPart(torso, "PecGold",  Vector3.new(1.52, 0.28, 0.58), CFrame.new(side * 0.92, 1.52, -1.08) * CFrame.Angles(0, math.rad(-side * 8), math.rad(side * 6)), goldRich, Enum.Material.Metal, false)
		addPart(torso, "AbBlock1", Vector3.new(0.95, 0.55, 0.36), CFrame.new(side * 0.54, 0.98, -0.96), skinLight, Enum.Material.Plastic, true)
		addPart(torso, "AbBlock2", Vector3.new(0.88, 0.52, 0.34), CFrame.new(side * 0.50, 0.36, -0.94), skinMain, Enum.Material.Plastic, true)
		addPart(torso, "BackLat",  Vector3.new(1.65, 1.75, 0.52), CFrame.new(side * 0.95, 2.15, 1.04), skinDark, Enum.Material.Plastic, true)
	end
	addPart(torso, "SpinePlate", Vector3.new(0.75, 2.55, 0.38), CFrame.new(0, 1.65, 1.14), skinDeep, Enum.Material.Plastic, true)
	addPart(torso, "NeckColumn", Vector3.new(1.55, 0.95, 1.55), CFrame.new(0, 3.65, -0.05), skinDark, Enum.Material.Plastic, true)

	-- Iconic Broad Egyptian Usekh Collar (Wide stepped gold ring studded with 7 glowing turquoise gems!)
	addPart(torso, "CollarBase", Vector3.new(4.85, 0.52, 3.15), CFrame.new(0, 3.22, -0.05), goldRich, Enum.Material.Metal, false)
	addPart(torso, "CollarRim",  Vector3.new(5.25, 0.34, 3.45), CFrame.new(0, 3.05, -0.05), goldBright, Enum.Material.Plastic, true)
	addPart(torso, "CollarTop",  Vector3.new(3.85, 0.42, 2.65), CFrame.new(0, 3.55, -0.05), goldBright, Enum.Material.Metal, false)
	-- Glowing turquoise jewel inlays wrapping front & back of the broad collar!
	local collarGems = {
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
	}
	for _, cg in ipairs(collarGems) do
		addPart(torso, "CollarGem", Vector3.new(0.56, 0.56, 0.24),
			CFrame.new(cg.x, 3.24, cg.z) * CFrame.Angles(math.rad(-14), math.rad(cg.yaw), 0),
			runeCyan, Enum.Material.Neon, false)
	end

	-- Subtle desert-gold & cyan magic motes drifting around Anubis!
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

	-- 4. HEAD (Child of Torso — Sculpted Jackal Head, Piercing Glowing Cyan Eyes, Tall Upright Ears & Navy-Gold Nemes Headdress!)
	local head = defineNode("Head", "Torso", CFrame.new(0, 3.85 * s, -0.15 * s))
	-- Cranium & Angular Sculpted Jackal Snout (extending forward along -Z!)
	addPart(head, "Skull",      Vector3.new(2.22, 2.08, 2.15), CFrame.new(0, 1.15, 0.05), skinMain, Enum.Material.Plastic, true)
	addPart(head, "SnoutUpper", Vector3.new(1.16, 0.88, 2.05), CFrame.new(0, 0.82, -1.68) * CFrame.Angles(math.rad(-4), 0, 0), skinLight, Enum.Material.Plastic, true)
	addPart(head, "SnoutTip",   Vector3.new(0.92, 0.66, 0.82), CFrame.new(0, 0.78, -2.70), skinMain, Enum.Material.Plastic, true)
	addPart(head, "NoseBlack",  Vector3.new(0.62, 0.42, 0.40), CFrame.new(0, 0.94, -3.08), skinDeep, Enum.Material.SmoothPlastic, false)
	addPart(head, "LowerJaw",   Vector3.new(1.02, 0.44, 1.82), CFrame.new(0, 0.28, -1.62), skinDark, Enum.Material.Plastic, true)
	addPart(head, "BrowRidge",  Vector3.new(2.28, 0.44, 0.78), CFrame.new(0, 1.76, -0.96), skinDark, Enum.Material.Plastic, true)
	-- Cheek fur ridges & Fierce Glowing Cyan Jackal Eyes clearly visible from front AND side!
	for _, side in ipairs({ -1, 1 }) do
		addPart(head, "CheekBone",  Vector3.new(0.55, 0.82, 1.25), CFrame.new(side * 1.00, 0.74, -0.82), skinDark, Enum.Material.Plastic, true)
		addPart(head, "EyeSocket",  Vector3.new(0.82, 0.48, 0.34), CFrame.new(side * 0.74, 1.44, -1.12) * CFrame.Angles(0, math.rad(-side * 18), math.rad(side * 15)), skinDeep, Enum.Material.SmoothPlastic, false)
		addPart(head, "EyeGlow",    Vector3.new(0.66, 0.32, 0.38), CFrame.new(side * 0.76, 1.44, -1.18) * CFrame.Angles(0, math.rad(-side * 18), math.rad(side * 15)), runeCyan, Enum.Material.Neon, false)
	end

	-- Tall Pointed Upright Jackal Ears (Left & Right — iconic Anubis silhouette!)
	for _, side in ipairs({ -1, 1 }) do
		local eCF = CFrame.new(side * 0.82, 2.25, -0.05) * CFrame.Angles(math.rad(-4), math.rad(-side * 8), math.rad(-side * 5))
		addPart(head, "EarBase",  Vector3.new(0.76, 1.45, 0.65), eCF * CFrame.new(0, 0.65, 0), skinDark, Enum.Material.Plastic, true)
		addPart(head, "EarMid",   Vector3.new(0.58, 1.15, 0.52), eCF * CFrame.new(0, 1.80, 0), skinMain, Enum.Material.Plastic, true)
		addPart(head, "EarTip",   Vector3.new(0.36, 0.85, 0.38), eCF * CFrame.new(0, 2.68, 0), skinDeep, Enum.Material.Plastic, true)
		addPart(head, "EarInGroove", Vector3.new(0.36, 1.95, 0.16), eCF * CFrame.new(0, 1.25, -0.28), earInner, Enum.Material.Plastic, false)
	end

	-- Iconic Royal Navy & Gold Striped Nemes Headdress (Crown + Sweeping Side Wings + Front Lappets + Back Cascade!)
	addPart(head, "NemesForeGold", Vector3.new(1.55, 0.42, 0.58), CFrame.new(0, 2.08, -0.96), goldBright, Enum.Material.Metal, false)
	addPart(head, "NemesForeGem",  Vector3.new(0.55, 0.46, 0.28), CFrame.new(0, 2.12, -1.24), runeCyan, Enum.Material.Neon, false)
	-- Striped Back & Crown Nemes Fan (6 alternating navy & gold horizontal tiers!)
	for tier = 0, 5 do
		local col = (tier % 2 == 0) and navyMain or goldBright
		local w = 2.65 + tier * 0.34
		local y = 2.18 - tier * 0.46
		local z = 0.72 + tier * 0.14
		addPart(head, "NemesBackTier", Vector3.new(w, 0.48, 1.45), CFrame.new(0, y, z), col, Enum.Material.Plastic, true)
	end
	-- Sweeping Front Side Nemes Wings & Chest Lappets!
	for _, side in ipairs({ -1, 1 }) do
		for tier = 0, 4 do
			local col = (tier % 2 == 0) and navyMain or goldBright
			local x = side * (1.25 + tier * 0.14)
			local y = 1.65 - tier * 0.46
			addPart(head, "NemesSideWing", Vector3.new(0.88, 0.46, 1.55), CFrame.new(x, y, 0.15) * CFrame.Angles(0, 0, math.rad(-side * 10)), col, Enum.Material.Plastic, true)
		end
		-- Front hanging striped chest lappets
		addPart(head, "NemesLappet",    Vector3.new(0.86, 1.45, 0.65), CFrame.new(side * 1.48, -0.55, -0.62), navyMain, Enum.Material.Plastic, true)
		addPart(head, "NemesLappetBar", Vector3.new(0.90, 0.30, 0.68), CFrame.new(side * 1.48, -0.35, -0.62), goldBright, Enum.Material.Metal, false)
		addPart(head, "NemesLappetEnd", Vector3.new(0.90, 0.32, 0.68), CFrame.new(side * 1.48, -1.18, -0.62), goldBright, Enum.Material.Metal, false)
	end

	-- 5. LEFT & RIGHT 2-SEGMENT ARMS (Golden Armbands, Slate-Teal Rune Bracers, Left Golden Wing Crest, Right Staff Grip!)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local upper = defineNode("UpperArm" .. tag, "Torso", CFrame.new(side * 2.55 * s, 3.05 * s, 0))
		addPart(upper, "Deltoid_" .. tag,  Vector3.new(1.48, 1.45, 1.48), CFrame.new(side * 0.25, -0.15, 0), skinLight, Enum.Material.Plastic, true)
		addPart(upper, "Bicep_" .. tag,    Vector3.new(1.26, 1.75, 1.28), CFrame.new(side * 0.32, -1.35, 0), skinMain, Enum.Material.Plastic, true)
		-- Golden Upper-Arm Band!
		addPart(upper, "ArmBand_" .. tag,  Vector3.new(1.42, 0.52, 1.44), CFrame.new(side * 0.32, -1.25, 0), goldBright, Enum.Material.Metal, false)
		addPart(upper, "Elbow_" .. tag,    Vector3.new(1.05, 0.62, 1.05), CFrame.new(side * 0.34, -2.28, 0), skinDark, Enum.Material.Plastic, true)

		local fore = defineNode("Forearm" .. tag, "UpperArm" .. tag, CFrame.new(side * 0.34 * s, -2.35 * s, 0))
		-- Slate-Teal & Gold Egyptian Bracer with Glowing Cyan Runes!
		addPart(fore, "BracerCore_" .. tag,  Vector3.new(1.36, 1.95, 1.38), CFrame.new(0, -1.15, -0.05), slateArmor, Enum.Material.Plastic, true)
		addPart(fore, "BracerGoldT_" .. tag, Vector3.new(1.48, 0.32, 1.50), CFrame.new(0, -0.22, -0.05), goldBright, Enum.Material.Metal, false)
		addPart(fore, "BracerGoldB_" .. tag, Vector3.new(1.48, 0.32, 1.50), CFrame.new(0, -2.08, -0.05), goldBright, Enum.Material.Metal, false)
		addPart(fore, "BracerRune1_" .. tag, Vector3.new(0.18, 0.85, 0.42), CFrame.new(side * 0.72, -1.15, -0.08), runeCyan, Enum.Material.Neon, false)
		addPart(fore, "BracerRune2_" .. tag, Vector3.new(0.42, 0.75, 0.18), CFrame.new(0, -1.15, -0.78), runeCyan, Enum.Material.Neon, false)

		if side < 0 then
			-- LEFT ARM: Iconic Sweeping Golden Feather Wing Crest on Outer Forearm Bracer (matching 3-view sheet!)
			local wingTiers = {
				{ y = -0.30, x = -1.05, len = 1.55, h = 0.48, ang = -28, col = goldRich },
				{ y =  0.15, x = -1.35, len = 2.05, h = 0.46, ang = -38, col = goldBright },
				{ y =  0.65, x = -1.58, len = 2.35, h = 0.44, ang = -48, col = goldBright },
				{ y =  1.15, x = -1.72, len = 2.10, h = 0.40, ang = -58, col = Color3.fromRGB(255, 218, 78) },
			}
			for wi, wt in ipairs(wingTiers) do
				addPart(fore, "BracerWing_" .. wi, Vector3.new(wt.len, wt.h, 0.28),
					CFrame.new(wt.x, wt.y, 0.08) * CFrame.Angles(0, 0, math.rad(wt.ang)),
					wt.col, Enum.Material.Metal, false)
			end
			-- Open clawed combat hand (spread thumb + 3 curved claws)
			addPart(fore, "HandPalm_L", Vector3.new(1.12, 1.05, 0.96), CFrame.new(0, -2.68, -0.10), skinMain, Enum.Material.Plastic, true)
			addPart(fore, "Thumb_L",    Vector3.new(0.38, 0.65, 0.42), CFrame.new(0.58, -2.85, -0.45) * CFrame.Angles(0, 0, math.rad(28)), skinLight, Enum.Material.Plastic, false)
			for fi, fz in ipairs({ -0.36, 0.0, 0.36 }) do
				addPart(fore, "FingerL_" .. fi, Vector3.new(0.34, 0.72, 0.28), CFrame.new(-0.18, -3.42, fz - 0.12) * CFrame.Angles(0, 0, math.rad(16)), skinDark, Enum.Material.Plastic, false)
			end
		else
			-- RIGHT ARM: Clenched Hand gripping the Anubis Staff firmly!
			addPart(fore, "HandGrip_R",    Vector3.new(1.22, 1.12, 1.18), CFrame.new(0, -2.68, -0.16), skinMain, Enum.Material.Plastic, true)
			addPart(fore, "HandKnucklesR", Vector3.new(1.28, 0.88, 0.48), CFrame.new(0.08, -2.72, -0.72), skinLight, Enum.Material.Plastic, true)
			addPart(fore, "HandThumbR",    Vector3.new(0.45, 0.48, 0.75), CFrame.new(-0.56, -2.55, -0.52), skinLight, Enum.Material.Plastic, false)
		end
	end

	-- 6. DEDICATED ARTICULATED WEAPON NODE: ANUBIS GOLDEN CRYSTAL SPEAR-STAFF (Child of ForearmR!)
	-- Pivot sits cleanly inside the Right Hand grip! Staff pole extends along local Y (-5.35 pommel .. +8.45 glowing trident tip!)
	local weapon = defineNode("Weapon", "ForearmR", CFrame.new(0, -2.68 * s, -0.22 * s))
	-- Sculpted Brown Timber Shaft + Gold/Cyan Ferrule Collars!
	addPart(weapon, "StaffShaftMain", Vector3.new(0.58, 10.6, 0.58), CFrame.new(0, 0.4, 0), staffWood, Enum.Material.Plastic, true)
	for _, ry in ipairs({ -3.8, -1.5, 1.6, 3.8, 5.1 }) do
		addPart(weapon, "StaffRingG", Vector3.new(0.84, 0.44, 0.84), CFrame.new(0, ry, 0), goldBright, Enum.Material.Metal, false)
		if ry == -1.5 or ry == 3.8 then
			addPart(weapon, "StaffRingGem", Vector3.new(0.92, 0.24, 0.92), CFrame.new(0, ry, 0), runeCyan, Enum.Material.Neon, false)
		end
	end
	-- Bottom Pointed Golden Diamond Pommel inlaid with glowing cyan crystal!
	addPart(weapon, "PommelCollar", Vector3.new(0.92, 0.48, 0.92), CFrame.new(0, -4.72, 0), goldRich, Enum.Material.Metal, false)
	addPart(weapon, "PommelDiaG",   Vector3.new(1.12, 1.12, 0.58), CFrame.new(0, -5.45, 0) * CFrame.Angles(0, 0, math.rad(45)), goldBright, Enum.Material.Metal, false)
	addPart(weapon, "PommelDiaC",   Vector3.new(0.62, 0.62, 0.68), CFrame.new(0, -5.45, 0) * CFrame.Angles(0, 0, math.rad(45)), runeCyan, Enum.Material.Neon, false)

	-- Iconic Grand Egyptian Winged-Lotus Trident Staff Head (Y = +5.3 .. +8.8)!
	-- Curved golden scroll crossguard horns
	addPart(weapon, "HeadBaseCollar", Vector3.new(1.18, 0.65, 0.92), CFrame.new(0, 5.45, 0), goldRich, Enum.Material.Metal, false)
	addPart(weapon, "CrossguardBar",  Vector3.new(3.15, 0.62, 0.62), CFrame.new(0, 5.95, 0), goldBright, Enum.Material.Metal, false)
	for _, side in ipairs({ -1, 1 }) do
		addPart(weapon, "GuardScrollA", Vector3.new(0.68, 1.05, 0.56), CFrame.new(side * 1.48, 5.55, 0) * CFrame.Angles(0, 0, math.rad(side * 18)), goldRich, Enum.Material.Metal, false)
		-- Sweeping outer golden crescent trident blades framing the floating crystal!
		addPart(weapon, "TridentBlade1", Vector3.new(0.68, 1.75, 0.48), CFrame.new(side * 1.18, 6.85, 0) * CFrame.Angles(0, 0, math.rad(-side * 18)), goldBright, Enum.Material.Metal, false)
		addPart(weapon, "TridentBlade2", Vector3.new(0.58, 1.85, 0.44), CFrame.new(side * 1.08, 8.25, 0) * CFrame.Angles(0, 0, math.rad( side * 14)), goldBright, Enum.Material.Metal, false)
		addPart(weapon, "TridentTip",    Vector3.new(0.42, 0.95, 0.36), CFrame.new(side * 0.78, 9.25, 0) * CFrame.Angles(0, 0, math.rad( side * 24)), Color3.fromRGB(255, 224, 86), Enum.Material.Metal, false)
	end
	-- Lower diamond focus crystal + Large Glowing Floating Top Crystal Spire!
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

	-- 7. LEFT & RIGHT 2-SEGMENT ATHLETIC JACKAL LEGS (Golden Rune Knee Guards + Slate Greaves + 3-Clawed Jackal Paws!)
	for _, side in ipairs({ -1, 1 }) do
		local tag = (side < 0) and "L" or "R"
		local thigh = defineNode("Thigh" .. tag, "Pelvis", CFrame.new(side * 1.15 * s, -0.55 * s, 0))
		addPart(thigh, "ThighMuscle_" .. tag, Vector3.new(1.42, 2.25, 1.52), CFrame.new(side * 0.08, -1.05, 0), skinMain, Enum.Material.Plastic, true)
		addPart(thigh, "KneeJoint_" .. tag,   Vector3.new(1.18, 0.72, 1.24), CFrame.new(side * 0.08, -2.25, -0.08), skinDark, Enum.Material.Plastic, true)

		local shin = defineNode("Shin" .. tag, "Thigh" .. tag, CFrame.new(side * 0.08 * s, -2.35 * s, 0))
		-- Golden Framed Knee Guard with Glowing Cyan Hieroglyph!
		addPart(shin, "KneeGold_" .. tag,   Vector3.new(1.48, 1.12, 0.52), CFrame.new(0, 0.08, -0.78), goldBright, Enum.Material.Metal, false)
		addPart(shin, "KneeSlate_" .. tag,  Vector3.new(1.12, 0.82, 0.56), CFrame.new(0, 0.08, -0.82), slateArmor, Enum.Material.Plastic, false)
		addPart(shin, "KneeRune_" .. tag,   Vector3.new(0.62, 0.52, 0.60), CFrame.new(0, 0.08, -0.85), runeCyan, Enum.Material.Neon, false)
		-- Armored Slate-Teal & Gold Shin Greave with Glowing Cyan Hieroglyph!
		addPart(shin, "GreaveCore_" .. tag,  Vector3.new(1.38, 1.72, 1.46), CFrame.new(0, -1.18, 0.05), slateArmor, Enum.Material.Plastic, true)
		addPart(shin, "GreaveGoldT_" .. tag, Vector3.new(1.50, 0.28, 1.56), CFrame.new(0, -0.42, 0.05), goldBright, Enum.Material.Metal, false)
		addPart(shin, "GreaveGoldB_" .. tag, Vector3.new(1.50, 0.28, 1.56), CFrame.new(0, -1.94, 0.05), goldBright, Enum.Material.Metal, false)
		addPart(shin, "GreaveRune_" .. tag,  Vector3.new(0.46, 0.92, 0.18), CFrame.new(0, -1.18, -0.72), runeCyan, Enum.Material.Neon, false)
		-- Sculpted 3-Clawed Jackal Paw resting flush at local Y = -2.65 -> World Y = 0.00!
		addPart(shin, "PawBase_" .. tag, Vector3.new(1.58, 0.62, 2.05), CFrame.new(0, -2.34, -0.25), skinMain, Enum.Material.Plastic, true)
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
		comboIdx = 0,
		wasWinding = false,
	}
	return rig :: ArticulatedRig
end

local function animateAnubisRig(rig: any, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?)
	local isMoving = moveSpeed > 0.8
	local sAmt = math.clamp(strike or 0, 0, 1)
	local wAmt = math.clamp(wind or 0, 0, 1)
	local rec = math.clamp(recoil or 0, 0, 1)
	local s = rig.scale or 1

	-- Alternate smoothly between 2 realistic martial polearm attacks on each new windup:
	-- Combo 0 (Even): Grand Overhead Staff Slam | Combo 1 (Odd): Sweeping Diagonal Cross-Body Staff Cleave
	if wAmt > 0.08 and not rig.wasWinding then
		rig.wasWinding = true
		rig.comboIdx = ((rig.comboIdx or 0) + 1) % 2
	elseif wAmt <= 0.02 and sAmt <= 0.02 then
		rig.wasWinding = false
	end
	local isCleave = (rig.comboIdx == 1)

	-- Flare staff crystal brightness & sparkle rate gently during windup/strike (never tinting idle bronze fur!)
	local atkEnergy = math.clamp(wAmt * 1.15 + sAmt * 1.4, 0, 1.4)
	if rig.staffLight then
		rig.staffLight.Brightness = 0.26 + atkEnergy * 0.72 + math.sin(t * 3.2) * 0.05
	end
	if rig.staffSparks then
		rig.staffSparks.Rate = 10 + math.floor(atkEnergy * 26)
	end

	local atkBlend = math.clamp(wAmt + sAmt, 0, 1)
	local walkMask = 1 - atkBlend

	-- Athletic predatory bipedal stride
	local freq = isMoving and 6.2 or 2.0
	local phase = t * freq
	local walkSin = math.sin(phase)
	local walkCos = math.cos(phase)

	-- Pelvis weight shift, martial crouch on windup, explosive forward lunge on strike!
	local strideBob = isMoving and (math.abs(walkCos) * 0.36 * s * walkMask) or (math.sin(t * 2.1) * 0.09 * s * walkMask)
	local hipSway   = isMoving and (walkSin * 0.24 * s * walkMask) or 0
	local hipRoll   = isMoving and (walkSin * math.rad(3.8) * walkMask) or 0
	local crouchY   = -(wAmt * 0.45 + sAmt * 0.92) * s
	local lungeZ    = -(sAmt * 2.15 - wAmt * 0.65) * s

	local pelvisCF = rootCF * CFrame.new(hipSway, strideBob + crouchY, lungeZ) * CFrame.Angles(0, 0, hipRoll)
	rig.root.CFrame = pelvisCF

	-- Legs: athletic stride + warrior lunge stance during attack!
	local legSwingL = isMoving and (walkSin * math.rad(36) * walkMask) or 0
	local legSwingR = isMoving and (-walkSin * math.rad(36) * walkMask) or 0
	local kneeBendL = isMoving and (-math.max(0, walkCos) * math.rad(50) * walkMask) or math.rad(-7)
	local kneeBendR = isMoving and (-math.max(0, -walkCos) * math.rad(50) * walkMask) or math.rad(-7)
	local atkThighL = wAmt * math.rad(16) + sAmt * math.rad(32)
	local atkShinL  = -(wAmt * math.rad(24) + sAmt * math.rad(42))
	local atkThighR = wAmt * math.rad(-14) + sAmt * math.rad(-18)
	local atkShinR  = -(wAmt * math.rad(18) + sAmt * math.rad(22))

	-- Torso: rhythmic breathing, martial counter-twist, and full-body rotational power into every staff blow!
	local torsoBreath = math.sin(t * 2.1) * math.rad(2.2) * walkMask
	local torsoWalkPitch = isMoving and math.rad(-8) * walkMask or 0
	local torsoWalkYaw   = isMoving and (-walkSin * math.rad(11) * walkMask) or (math.sin(t * 1.2) * math.rad(4) * walkMask)
	local torsoAtkPitch  = if isCleave
		then (wAmt * math.rad(10) - sAmt * math.rad(24))
		else (wAmt * math.rad(20) - sAmt * math.rad(34))
	local torsoAtkYaw    = if isCleave
		then (-wAmt * math.rad(38) + sAmt * math.rad(36))
		else (-wAmt * math.rad(20) + sAmt * math.rad(22))

	-- Left Winged-Bracer Arm (balance swing during walk; forward targeting guard on windup; whip-back on strike!)
	local armLWalkPitch = (isMoving and (-walkSin * math.rad(32)) or math.rad(8)) * walkMask
	local armLWalkRoll  = math.rad(-10) * walkMask
	local elbowLWalk    = (isMoving and (math.rad(24) + math.max(0, -walkSin) * math.rad(24)) or math.rad(28)) * walkMask
	local armLAtkPitch  = wAmt * math.rad(68) - sAmt * math.rad(34)
	local armLAtkRoll   = -wAmt * math.rad(18) - sAmt * math.rad(22)
	local elbowLAtk     = wAmt * math.rad(42) + sAmt * math.rad(18)

	-- Right Weapon-Wielding Arm + Independent Staff Wrist Articulation!
	-- Note on Weapon local +Y (glowing spearhead): negative X pitch tilts spearhead FORWARD (-Z); positive X tilts BACKWARD (+Z).
	-- Idle: planted vertical guardian staff stance | Walk: forward martial spear carry | Attack: Overhead Slam OR Diagonal Cleave!
	local armRIdlePitch = (isMoving and (math.rad(24) + walkSin * math.rad(12)) or (math.rad(14) + math.sin(t * 2.1) * math.rad(2))) * walkMask
	local armRIdleRoll  = (isMoving and math.rad(12) or math.rad(9)) * walkMask
	local elbowRIdle    = (isMoving and (math.rad(46) + walkCos * math.rad(8)) or math.rad(62)) * walkMask
	local staffIdlePitch = (isMoving and (math.rad(-102) + walkSin * math.rad(6)) or math.rad(-76)) * walkMask
	local staffIdleRoll  = (isMoving and math.rad(-10) or math.rad(-4)) * walkMask

	local armRAtkPitch, armRAtkYaw, armRAtkRoll, elbowRAtk, staffAtkPitch, staffAtkYaw, staffAtkRoll
	if isCleave then
		-- Sweeping Diagonal Cross-Body Staff Cleave (spearhead arcs horizontally forward-left across target!)
		armRAtkPitch  = wAmt * math.rad(64)  + sAmt * math.rad(86)
		armRAtkYaw    = -wAmt * math.rad(28) + sAmt * math.rad(48)
		armRAtkRoll   = wAmt * math.rad(50)  - sAmt * math.rad(26)
		elbowRAtk     = wAmt * math.rad(34)  + sAmt * math.rad(18)
		staffAtkPitch = -wAmt * math.rad(58) - sAmt * math.rad(194)
		staffAtkYaw   = -wAmt * math.rad(22) + sAmt * math.rad(36)
		staffAtkRoll  = wAmt * math.rad(26)  - sAmt * math.rad(52)
	else
		-- High Overhead Two-Phase Staff Slam:
		-- Windup: arm +146+28=+174, weapon -124 => spearhead cocked HIGH & BACK (+50°)!
		-- Strike: arm +66+18=+84, weapon -198 => spearhead slams VIOLENTLY FORWARD & DOWN (-114°) into target/ground!
		armRAtkPitch  = wAmt * math.rad(146) + sAmt * math.rad(66)
		armRAtkYaw    = -wAmt * math.rad(12) + sAmt * math.rad(16)
		armRAtkRoll   = wAmt * math.rad(18)  - sAmt * math.rad(6)
		elbowRAtk     = wAmt * math.rad(28)  + sAmt * math.rad(18)
		staffAtkPitch = -wAmt * math.rad(124) - sAmt * math.rad(198)
		staffAtkYaw   = 0
		staffAtkRoll  = wAmt * math.rad(8)   - sAmt * math.rad(10)
	end

	-- Jackal Head & Tail dynamics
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
		local node: GolemNode = rig.anubisNodes[id]
		local parentCF = node.parentName and worldPivot[node.parentName] or pelvisCF
		local pivotCF = parentCF * node.pivotOffset * (localRot[id] or CFrame.identity)
		worldPivot[id] = pivotCF
		for _, jp in ipairs(node.parts) do
			jp.part.CFrame = pivotCF * jp.localCF
		end
	end
end

-- Shared aerodynamic hover lift helper so ModelFactory.AnimateRig and RiderPose stay 100% locked in sync!
function ModelFactory.SampleFlightLift(rig: ArticulatedRig, t: number, moveSpeed: number): number
	local r = rig :: any
	if not r.isWinged then
		local isMoving = moveSpeed > 1.5
		local speedFactor = math.clamp(moveSpeed / 22, 0.5, 2.0)
		return isMoving and math.abs(math.sin(t * 11 * speedFactor)) * 0.28 * rig.scale or math.sin(t * 2.6) * 0.08 * rig.scale
	end
	local isMoving = moveSpeed > 1.5
	local speedFactor = math.clamp(moveSpeed / 24, 0.7, 1.75)
	local baseFreq = r.hoverFreq or 4.5
	local wingFreq = isMoving and (baseFreq * 1.48 * speedFactor) or baseFreq
	local phase = t * wingFreq
	local amp = (r.hoverAmp or 0.40) * rig.scale * (isMoving and 1.15 or 1.0)
	-- Body rises smoothly RIGHT AFTER the power downstroke (phase-lagged aerodynamic lift!)
	return -math.sin(phase - 0.72) * amp
end

function ModelFactory.AnimateRig(rig: ArticulatedRig, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?)
	if (rig :: any).isGolem then
		animateGolemRig(rig, rootCF, t, moveSpeed, recoil, strike, wind)
		return
	end
	if (rig :: any).isAnubis then
		animateAnubisRig(rig, rootCF, t, moveSpeed, recoil, strike, wind)
		return
	end
	if rig.rainbow and rig.hueTick ~= math.floor(t*15) then
		rig.hueTick = math.floor(t*15)
		for i, part in rig.rainbow do part.Color = Color3.fromHSV((t*.19+i*.083)%1,.76,1) end
	end
	local r = rig :: any
	local isMoving = moveSpeed > 1.5
	local speedFactor = math.clamp(moveSpeed / 22, 0.5, 2.0)
	local isBird = r.isBird == true
	local isWinged = r.isWinged == true or (rig.joints.WingL ~= nil)

	-- Expressive Pet Attack Animation driven by wind (windup) and strike (lunge + strike!)
	local sAmt = math.clamp(strike or 0, 0, 1)
	local wAmt = math.clamp(wind or 0, 0, 1)
	local recoilTilt = recoil and (recoil * math.rad(-14)) or 0

	if isWinged then
		-- REALISTIC AERODYNAMIC FLIGHT ANIMATION (Asymmetric downstroke, 3-axis feathering, 2-segment outer wing whip!)
		local flyFactor = math.clamp(moveSpeed / 24, 0.7, 1.75)
		local baseFreq = r.hoverFreq or 4.5
		local wingFreq = isMoving and (baseFreq * 1.48 * flyFactor) or baseFreq
		local phase = t * wingFreq

		-- Asymmetric wingbeat: crisp fast power downstroke, smooth graceful recovery upstroke
		local wingUp = math.sin(phase) - 0.24 * math.sin(2 * phase)
		local wingVel = math.cos(phase) - 0.48 * math.cos(2 * phase) -- >0 rising (upstroke), <0 power downstroke!

		-- Phase-lagged body lift synced with RiderPose.sample!
		local bob = ModelFactory.SampleFlightLift(rig, t, moveSpeed)
		local lungeZ = -sAmt * 1.75 * rig.scale + wAmt * 0.50 * rig.scale
		local lungeY = (sAmt * 0.35 + wAmt * 0.42) * rig.scale
		local atkPitch = wAmt * math.rad(16) - sAmt * math.rad(20)

		-- Forward flight tilts nose sleekly down; hovering tilts chest proudly upward
		local cruisePitch = isMoving
			and (math.rad(-9 - math.min(6, moveSpeed * 0.14)) + wingVel * math.rad(3.2))
			or (math.rad(isBird and 8 or 5) + wingVel * math.rad(4.2))
		local bankRoll = isMoving
			and (math.sin(t * 2.4) * math.rad(5.5))
			or (math.sin(t * 1.5) * math.rad(2.4))

		local finalRoot = rootCF * CFrame.new(0, bob + lungeY, lungeZ) * CFrame.Angles(cruisePitch + recoilTilt + atkPitch, 0, bankRoll)
		rig.root.CFrame = finalRoot
		for _, bp in ipairs(rig.bodyParts) do
			bp.part.CFrame = finalRoot * bp.localCF
		end

		-- Inner Wing 3-Axis Flight Motion (Flap Z, Feathering Twist X, Figure-8 Rowing Sweep Y)
		local flapAmp = math.rad(isMoving and 36 or 28)
		local restDihedral = math.rad(isMoving and 6 or 14)
		local innerUpRad = restDihedral + wingUp * flapAmp + wAmt * math.rad(34) - sAmt * math.rad(42)
		-- Feathering: nose-up on recovery upstroke (+X), flat/scooping down on power downstroke (-X)
		local featherX = wingVel * math.rad(isMoving and 14 or 18) + wAmt * math.rad(14) - sAmt * math.rad(16)
		-- Rowing sweep: pull slightly forward on downstroke, sweep gently back on upstroke
		local sweepFwd = (-wingVel * math.rad(isMoving and 12 or 15)) - wAmt * math.rad(16) + sAmt * math.rad(28)

		-- Outer Wingtip Joint (WingTipL/R): Delayed flexible wrist lag + upstroke fold + crisp downstroke whip!
		local tipLagWave = math.sin(phase - 0.68) - 0.22 * math.sin(2 * (phase - 0.68))
		local upstrokeFold = math.max(0, wingVel)
		local downstrokeWhip = math.max(0, -wingVel)
		-- Fold softly downward on upstroke; snap straight/splayed upward on power downstroke
		local tipUpRad = (tipLagWave - wingUp) * math.rad(26) - upstrokeFold * math.rad(20) + downstrokeWhip * math.rad(10) - sAmt * math.rad(12) + wAmt * math.rad(14)
		local tipSweepBack = upstrokeFold * math.rad(16)
		local tipTwistX = wingVel * math.rad(10)

		-- Legs: tuck sleekly backward in flight, relax/dangle softly while hovering, rake forward on strike!
		local legSway = math.sin(phase - 0.45) * math.rad(isMoving and 6 or 8)
		local legBaseF = isMoving and math.rad(isBird and -48 or -42) or math.rad(isBird and -18 or -14)
		local legBaseB = isMoving and math.rad(-54) or math.rad(-20)
		local legStrikeF = wAmt * math.rad(22) + sAmt * math.rad(isBird and 58 or 66)

		-- Head stabilizes horizontally against wingbeat pitch like a real bird/dragon!
		local headStabPitch = -cruisePitch * 0.62 + math.sin(phase - 0.35) * math.rad(2.5) + wAmt * math.rad(18) - sAmt * math.rad(isBird and 26 or 20)
		local headYaw = (isMoving or sAmt > 0 or wAmt > 0) and 0 or (math.sin(t * 1.15) * math.rad(12))

		-- Tail streams smoothly as an aerodynamic counter-balance rudder!
		local tailPitch = math.rad(isMoving and -4 or -12) - wingVel * math.rad(10) + sAmt * math.rad(18)
		local tailYaw = math.sin(t * (isMoving and 4.2 or 2.2)) * math.rad(isMoving and 9 or 13)

		local angles: { [string]: CFrame } = {
			FL = CFrame.Angles(legBaseF + legSway + legStrikeF, 0, 0),
			FR = CFrame.Angles(legBaseF - legSway * 0.7 + legStrikeF * 0.92, 0, 0),
			BL = CFrame.Angles(legBaseB - legSway * 0.8 - sAmt * math.rad(20), 0, 0),
			BR = CFrame.Angles(legBaseB + legSway * 0.8 - sAmt * math.rad(20), 0, 0),
			Head = CFrame.Angles(headStabPitch, headYaw, -bankRoll * 0.45),
			WingL = CFrame.Angles(featherX, -sweepFwd, -innerUpRad),
			WingR = CFrame.Angles(featherX,  sweepFwd,  innerUpRad),
			WingTipL = CFrame.Angles(tipTwistX,  tipSweepBack, -tipUpRad),
			WingTipR = CFrame.Angles(tipTwistX, -tipSweepBack,  tipUpRad),
			Tail = CFrame.Angles(tailPitch, tailYaw, 0),
		}

		-- Apply hierarchical 2-pass joint transforms (root joints first, then child joints like WingTipL/R)
		local worldPivot: { [string]: CFrame } = {}
		for jointName, joint in pairs(rig.joints) do
			if not (joint :: any).parent then
				local rot = angles[jointName] or CFrame.identity
				local pivotCF = finalRoot * joint.pivotOffset * rot
				worldPivot[jointName] = pivotCF
				for _, jp in ipairs(joint.parts) do
					jp.part.CFrame = pivotCF * jp.localCF
				end
			end
		end
		for jointName, joint in pairs(rig.joints) do
			local parentName = (joint :: any).parent
			if parentName then
				local parentCF = worldPivot[parentName] or finalRoot
				local rot = angles[jointName] or CFrame.identity
				local pivotCF = parentCF * joint.pivotOffset * rot
				worldPivot[jointName] = pivotCF
				for _, jp in ipairs(joint.parts) do
					jp.part.CFrame = pivotCF * jp.localCF
				end
			end
		end
		return
	end

	-- Grounded 4-Legged Pet Animation
	local bob = isMoving and math.abs(math.sin(t * 11 * speedFactor)) * 0.28 * rig.scale or math.sin(t * 2.6) * 0.08 * rig.scale
	local pitch = isMoving and math.sin(t * 11 * speedFactor) * math.rad(5) or 0
	local lungeZ = -sAmt * 1.65 * rig.scale + wAmt * 0.45 * rig.scale
	local lungeY = sAmt * 0.48 * rig.scale - wAmt * 0.14 * rig.scale
	local atkPitch = wAmt * math.rad(14) - sAmt * math.rad(16)
	local frontSlash = sAmt * math.rad(64) - wAmt * math.rad(24)
	local backPush = -sAmt * math.rad(38) + wAmt * math.rad(12)
	local headStrike = wAmt * math.rad(16) - sAmt * math.rad(24)
	local tailWhip = sAmt * math.rad(26)

	local finalRoot = rootCF * CFrame.new(0, bob + lungeY, lungeZ) * CFrame.Angles(pitch + recoilTilt + atkPitch, 0, 0)
	rig.root.CFrame = finalRoot

	for _, bp in ipairs(rig.bodyParts) do
		bp.part.CFrame = finalRoot * bp.localCF
	end

	local strideAmp = isMoving and math.rad(36) or math.rad(2)
	local freq = isMoving and (11 * speedFactor) or 2.6

	local angles: { [string]: CFrame } = {
		FL = CFrame.Angles(math.sin(t * freq) * strideAmp + frontSlash, 0, 0),
		FR = CFrame.Angles(math.sin(t * freq + math.pi) * strideAmp + frontSlash * 0.88, 0, 0),
		BL = CFrame.Angles(math.sin(t * freq + math.pi * 0.85) * strideAmp + backPush, 0, 0),
		BR = CFrame.Angles(math.sin(t * freq - math.pi * 0.15) * strideAmp + backPush, 0, 0),
		Head = CFrame.Angles(
			(isMoving and math.sin(t * freq) * math.rad(6) or math.sin(t * 2.1) * math.rad(5)) + headStrike,
			(isMoving and 0 or math.sin(t * 1.3) * math.rad(10)) * (1 - sAmt),
			0
		),
		Tail = CFrame.Angles(
			math.sin(t * (isMoving and 12 or 4.2)) * math.rad(10) + tailWhip,
			math.sin(t * (isMoving and 9 or 5.5)) * math.rad(22),
			0
		),
	}

	if strike and wind and (strike>0 or wind>0) then
		angles.Head = CFrame.Angles(wind*.38 - strike*.24,0,0)
		angles.FL = CFrame.Angles(wind*.58 + strike*.72,0,0)
		angles.FR = CFrame.Angles(wind*.46 + strike*.84,0,0)
		angles.BL = CFrame.Angles(-strike*.37,0,0)
		angles.BR = angles.BL
	end
	for jointName, joint in pairs(rig.joints) do
		local rot = angles[jointName] or CFrame.identity
		local pivotCF = finalRoot * joint.pivotOffset * rot
		for _, jp in ipairs(joint.parts) do
			jp.part.CFrame = pivotCF * jp.localCF
		end
	end
end

----------------------------------------------------------------------
-- STEPPED STUD-VOXEL FANTASY EGG MODELS
-- Stage 01 Forest has 4 bespoke Egg Types:
--   MeadowEgg    (Puppy, Bunny, Bear, GoldenLion)
--   FrostwoodEgg (Cat, Fox, Wolf, FrostWolf)
--   DragonEgg    (Legendary — 100% BabyDragon)
--   PhoenixEgg   (Legendary — 100% Phoenix)
-- Stage 02 keeps its Ice Egg visual cleanly.
----------------------------------------------------------------------
ModelFactory.EGG_META = {
	MeadowEgg = { label = "Meadow Egg", color = Color3.fromRGB(124, 224, 92), stage = 1, legendary = false },
	FrostwoodEgg = { label = "Frostwood Egg", color = Color3.fromRGB(116, 232, 255), stage = 1, legendary = false },
	DragonEgg = { label = "Dragon Egg", color = Color3.fromRGB(68, 226, 124), stage = 1, legendary = true },
	PhoenixEgg = { label = "Phoenix Egg", color = Color3.fromRGB(255, 168, 48), stage = 1, legendary = true },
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

function ModelFactory.InferEggType(species: string?, stage: number?): string?
	if stage == 2 then
		return nil
	end
	if species and SPECIES_TO_FOREST_EGG[species] then
		return SPECIES_TO_FOREST_EGG[species]
	end
	return "MeadowEgg"
end

function ModelFactory.BuildVoxelEgg(name: string, scale: number?, stage: number?, eggType: string?): (Model, BasePart)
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

----------------------------------------------------------------------
-- ORNATE GOLDEN CAGE MODEL (with animated lifting bars)
----------------------------------------------------------------------
function ModelFactory.BuildGoldenCage(name: string): (Model, { BasePart }, BasePart)
	local model = Instance.new("Model")
	model.Name = name

	local base = makeStudPart({
		name = "Base",
		size = Vector3.new(7.0, 0.8, 7.0),
		color = Color3.fromRGB(218, 162, 36),
		material = Enum.Material.Metal,
		parent = model,
	})
	model.PrimaryPart = base

	local trim = makeStudPart({
		name = "BaseTrim",
		size = Vector3.new(7.6, 0.4, 7.6),
		color = Color3.fromRGB(168, 118, 24),
		material = Enum.Material.Metal,
		parent = model,
	})
	trim.CFrame = base.CFrame * CFrame.new(0, -0.35, 0)

	local gateParts: { BasePart } = {}
	local barPositions = {
		Vector3.new(-3.0, 3.6, -3.0),
		Vector3.new(3.0, 3.6, -3.0),
		Vector3.new(-3.0, 3.6, 3.0),
		Vector3.new(3.0, 3.6, 3.0),
		Vector3.new(-1.0, 3.6, -3.0),
		Vector3.new(1.0, 3.6, -3.0),
		Vector3.new(-1.0, 3.6, 3.0),
		Vector3.new(1.0, 3.6, 3.0),
		Vector3.new(-3.0, 3.6, -1.0),
		Vector3.new(-3.0, 3.6, 1.0),
		Vector3.new(3.0, 3.6, -1.0),
		Vector3.new(3.0, 3.6, 1.0),
	}
	for i, pos in ipairs(barPositions) do
		local bar = makeStudPart({
			name = "Bar_" .. tostring(i),
			size = Vector3.new(0.32, 6.6, 0.32),
			color = Color3.fromRGB(255, 214, 72),
			material = Enum.Material.Metal,
			studs = false,
			parent = model,
		})
		bar.CFrame = base.CFrame * CFrame.new(pos)
		table.insert(gateParts, bar)
	end

	local roof = makeStudPart({
		name = "Roof",
		size = Vector3.new(7.2, 0.7, 7.2),
		color = Color3.fromRGB(230, 178, 42),
		material = Enum.Material.Metal,
		parent = model,
	})
	roof.CFrame = base.CFrame * CFrame.new(0, 7.0, 0)

	local finial = makeStudPart({
		name = "Finial",
		size = Vector3.new(1.6, 1.4, 1.6),
		color = Color3.fromRGB(255, 224, 96),
		material = Enum.Material.Neon,
		parent = model,
	})
	finial.CFrame = base.CFrame * CFrame.new(0, 8.0, 0)

	return model, gateParts, base
end


----------------------------------------------------------------------
-- ARTICULATED STUD-VOXEL TRAINING DUMMY (matches Reference Image)
----------------------------------------------------------------------
export type TrainingDummyRig = {
	model: Model,
	basePart: BasePart,
	pivotOffset: CFrame,
	upperParts: { JointPart },
	promptPart: BasePart,
}

function ModelFactory.BuildTrainingDummy(name: string): TrainingDummyRig
	local model = Instance.new("Model")
	model.Name = name

	local woodDark = Color3.fromRGB(108, 66, 36)
	local woodLight = Color3.fromRGB(224, 198, 152)
	local metalSilver = Color3.fromRGB(184, 204, 224)
	local strawMain = Color3.fromRGB(204, 174, 114)
	local strawLight = Color3.fromRGB(222, 196, 138)
	local leather = Color3.fromRGB(118, 64, 30)
	local blackEye = Color3.fromRGB(20, 20, 24)

	-- Static Pedestal Base
	local base = makeStudPart({
		name = "PedestalBase",
		size = Vector3.new(4.6, 0.55, 4.6),
		color = woodDark,
		parent = model,
	})
	model.PrimaryPart = base

	local baseTop = makeStudPart({
		name = "PedestalTop",
		size = Vector3.new(4.2, 0.45, 4.2),
		color = woodLight,
		parent = model,
	})
	baseTop.CFrame = base.CFrame * CFrame.new(0, 0.45, 0)

	local basePlinth = makeStudPart({
		name = "PedestalPlinth",
		size = Vector3.new(2.8, 0.35, 2.8),
		color = woodDark,
		parent = model,
	})
	basePlinth.CFrame = base.CFrame * CFrame.new(0, 0.82, 0)

	-- 4 Silver Metal Corner Brackets on Pedestal
	for _, cx in ipairs({ -2.15, 2.15 }) do
		for _, cz in ipairs({ -2.15, 2.15 }) do
			local corner = makeStudPart({
				name = "CornerBracket",
				size = Vector3.new(0.55, 0.65, 0.55),
				color = metalSilver,
				material = Enum.Material.Metal,
				parent = model,
			})
			corner.CFrame = base.CFrame * CFrame.new(cx, 0.1, cz)
		end
	end

	-- Articulated Upper Dummy (pivots from base of post so it wobbles when hit!)
	local pivotOffset = CFrame.new(0, 0.95, 0)
	local upperParts: { JointPart } = {}

	local function addUpper(part: BasePart, localCF: CFrame)
		table.insert(upperParts, { part = part, localCF = localCF })
	end

	-- Wooden support post
	local post = makeStudPart({
		name = "SupportPost",
		size = Vector3.new(0.9, 1.1, 0.9),
		color = woodDark,
		parent = model,
	})
	addUpper(post, CFrame.new(0, 0.55, 0))

	-- Stepped Burlap Torso (tapered lower -> wide chest -> stubby shoulders)
	local lowerTorso = makeStudPart({
		name = "LowerTorso",
		size = Vector3.new(2.1, 1.2, 1.5),
		color = strawMain,
		parent = model,
	})
	addUpper(lowerTorso, CFrame.new(0, 1.6, 0))

	local upperTorso = makeStudPart({
		name = "UpperTorso",
		size = Vector3.new(2.8, 1.85, 1.75),
		color = strawMain,
		parent = model,
	})
	addUpper(upperTorso, CFrame.new(0, 2.95, 0))

	local shoulders = makeStudPart({
		name = "Shoulders",
		size = Vector3.new(4.1, 0.95, 1.55),
		color = strawLight,
		parent = model,
	})
	addUpper(shoulders, CFrame.new(0, 3.55, 0))

	-- Leather Belt + Silver Buckle
	local belt = makeStudPart({
		name = "Belt",
		size = Vector3.new(2.35, 0.34, 1.7),
		color = leather,
		studs = false,
		parent = model,
	})
	addUpper(belt, CFrame.new(0, 1.9, 0))

	local beltBuckle = makeStudPart({
		name = "BeltBuckle",
		size = Vector3.new(0.55, 0.42, 1.82),
		color = metalSilver,
		material = Enum.Material.Metal,
		studs = false,
		parent = model,
	})
	addUpper(beltBuckle, CFrame.new(0, 1.9, 0))

	-- Vertical Leather Harness Straps & V-Collar + Silver Clasps
	for _, sx in ipairs({ -0.82, 0.82 }) do
		local strap = makeStudPart({
			name = "HarnessStrap",
			size = Vector3.new(0.32, 2.15, 1.88),
			color = leather,
			studs = false,
			parent = model,
		})
		addUpper(strap, CFrame.new(sx, 2.95, 0))

		local clasp = makeStudPart({
			name = "HarnessClasp",
			size = Vector3.new(0.42, 0.32, 1.96),
			color = metalSilver,
			material = Enum.Material.Metal,
			studs = false,
			parent = model,
		})
		addUpper(clasp, CFrame.new(sx, 3.25, 0))

		local vStrap = makeStudPart({
			name = "VStrap",
			size = Vector3.new(0.32, 1.25, 1.92),
			color = leather,
			studs = false,
			parent = model,
		})
		addUpper(vStrap, CFrame.new(sx * 0.6, 3.55, 0) * CFrame.Angles(0, 0, math.rad(sx > 0 and -34 or 34)))
	end

	-- Neck & Blocky Burlap Head
	local neck = makeStudPart({
		name = "DummyNeck",
		size = Vector3.new(1.3, 0.45, 1.1),
		color = woodDark,
		parent = model,
	})
	addUpper(neck, CFrame.new(0, 4.15, 0))

	local head = makeStudPart({
		name = "DummyHead",
		size = Vector3.new(2.35, 1.95, 1.95),
		color = strawLight,
		parent = model,
	})
	addUpper(head, CFrame.new(0, 5.25, 0))

	-- Bold Black "X X" Stitched Eyes on Front (-Z face)
	for _, ex in ipairs({ -0.56, 0.56 }) do
		for _, rot in ipairs({ 45, -45 }) do
			local bar = makeStudPart({
				name = "EyeX",
				size = Vector3.new(0.76, 0.2, 0.14),
				color = blackEye,
				studs = false,
				parent = model,
			})
			addUpper(bar, CFrame.new(ex, 5.3, -0.98) * CFrame.Angles(0, 0, math.rad(rot)))
		end
	end

	-- Crisp Black Toon Outline (just like reference image!)
	local outline = Instance.new("Highlight")
	outline.Name = "DummyOutline"
	outline.Adornee = model
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(16, 16, 20)
	outline.OutlineTransparency = 0
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model

	-- Enable CanQuery on dummy hitbox parts so Raycast click-to-train works cleanly (v0.6.0)
	for _, p in ipairs({ base, baseTop, lowerTorso, upperTorso, shoulders, head }) do
		p.CanQuery = true
	end

	return {
		model = model,
		basePart = base,
		pivotOffset = pivotOffset,
		upperParts = upperParts,
		promptPart = upperTorso,
	}
end

function ModelFactory.AnimateTrainingDummy(dummy: TrainingDummyRig, baseCF: CFrame, wobbleAngleX: number, wobbleAngleZ: number)
	dummy.model:PivotTo(baseCF)
	local pivotCF = baseCF * dummy.pivotOffset * CFrame.Angles(wobbleAngleX, 0, wobbleAngleZ)
	for _, up in ipairs(dummy.upperParts) do
		up.part.CFrame = pivotCF * up.localCF
	end
end

----------------------------------------------------------------------
-- 3D FLYING STRAW DEBRIS & IMPACT PUFF VFX (Training Dummy Hit)
----------------------------------------------------------------------
local RunService = game:GetService("RunService")

function ModelFactory.SpawnStrawBurst(parent: Instance, origin: Vector3, pushDir: Vector3)
	local strawColors = {
		Color3.fromRGB(242, 208, 108),
		Color3.fromRGB(218, 178, 82),
		Color3.fromRGB(252, 232, 152),
		Color3.fromRGB(194, 148, 64),
	}

	-- Golden dust & straw-spark puff at impact point
	local flashPart = Instance.new("Part")
	flashPart.Name = "StrawImpactFlash"
	flashPart.Size = Vector3.new(0.4, 0.4, 0.4)
	flashPart.CFrame = CFrame.new(origin)
	flashPart.Anchored = true
	flashPart.CanCollide = false
	flashPart.CanTouch = false
	flashPart.CanQuery = false
	flashPart.Transparency = 1
	flashPart.Parent = parent

	local puff = Instance.new("ParticleEmitter")
	puff.Color = ColorSequence.new(Color3.fromRGB(255, 238, 148), Color3.fromRGB(214, 166, 68))
	puff.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.4, 0.95),
		NumberSequenceKeypoint.new(1, 0),
	})
	puff.Transparency = NumberSequence.new(0.1, 1)
	puff.Lifetime = NumberRange.new(0.28, 0.55)
	puff.Speed = NumberRange.new(8, 18)
	puff.SpreadAngle = Vector2.new(120, 120)
	puff.Acceleration = Vector3.new(0, -24, 0)
	puff.Rate = 0
	puff.Parent = flashPart
	puff:Emit(18)
	task.delay(0.7, function()
		if flashPart.Parent then
			flashPart:Destroy()
		end
	end)

	-- 14 tumbling 3D straw splinters flying outward from dummy torso
	local pieces = {}
	local baseDir = (pushDir.Magnitude > 0.01) and pushDir.Unit or Vector3.new(0, 0, -1)
	for _ = 1, 14 do
		local p = Instance.new("Part")
		p.Name = "StrawPiece"
		local len = 0.5 + math.random() * 0.65
		local thick = 0.12 + math.random() * 0.08
		p.Size = Vector3.new(thick, thick, len)
		p.Color = strawColors[math.random(1, #strawColors)]
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		local startPos = origin + Vector3.new((math.random() - 0.5) * 1.9, (math.random() - 0.5) * 2.1, (math.random() - 0.5) * 1.5)
		p.CFrame = CFrame.new(startPos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		p.Parent = parent

		local spread = Vector3.new((math.random() - 0.5) * 15, 6 + math.random() * 10, (math.random() - 0.5) * 15)
		local vel = baseDir * (6 + math.random() * 9) + spread
		local spin = Vector3.new((math.random() - 0.5) * 18, (math.random() - 0.5) * 18, (math.random() - 0.5) * 18)
		table.insert(pieces, { part = p, pos = startPos, vel = vel, spin = spin, rot = Vector3.new(math.random() * 6, math.random() * 6, math.random() * 6) })
	end

	local elapsed = 0
	local duration = 0.62
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		local alpha = elapsed / duration
		if alpha >= 1 then
			conn:Disconnect()
			for _, item in ipairs(pieces) do
				if item.part.Parent then
					item.part:Destroy()
				end
			end
			return
		end
		for _, item in ipairs(pieces) do
			if item.part.Parent then
				item.vel += Vector3.new(0, -34 * dt, 0)
				item.pos += item.vel * dt
				item.rot += item.spin * dt
				item.part.CFrame = CFrame.new(item.pos) * CFrame.Angles(item.rot.X, item.rot.Y, item.rot.Z)
				if alpha > 0.55 then
					item.part.Transparency = (alpha - 0.55) / 0.45
				end
			end
		end
	end)
end

return ModelFactory
