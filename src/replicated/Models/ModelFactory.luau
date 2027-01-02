--!strict
-- Egg Riders Articulated Stud-Voxel ModelFactory
-- Builds charming stud-textured animals with real moving joints (4 legs, head/neck, tail)
-- matching the game's bright stud-fantasy art style.

local ModelFactory = {}
local ForestPetBuilders = require(script.Parent:WaitForChild("ForestPetBuilders"))
local DesertPetBuilders = require(script.Parent:WaitForChild("DesertPetBuilders"))
local bossesDir = script.Parent:WaitForChild("Bosses")
local ForestGolemRig = require(bossesDir:WaitForChild("ForestGolemRig"))
local DesertAnubisRig = require(bossesDir:WaitForChild("DesertAnubisRig"))
local commonDir = script.Parent:WaitForChild("Common")
local RigTypes = require(commonDir:WaitForChild("RigTypes"))
local makeStudPart = require(commonDir:WaitForChild("StudPart"))

export type Joint = RigTypes.Joint
export type ArticulatedRig = RigTypes.ArticulatedRig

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
	local modulesRoot = script.Parent and script.Parent.Parent
	local uiFolder = modulesRoot and modulesRoot:FindFirstChild("UI")
	local uiAssets = uiFolder and uiFolder:FindFirstChild("Assets")
	local rootAssets = modulesRoot and modulesRoot:FindFirstChild("Assets")
	local assetTemplate = (uiAssets and uiAssets:FindFirstChild(species))
		or (rootAssets and rootAssets:FindFirstChild(species))
	if assetTemplate and assetTemplate:IsA("Model") then
		return buildFromSegmentedAsset(name, assetTemplate)
	end
	if species == "ForestGolem" then
		return ForestGolemRig.Build(name, 1.0)
	end
	if species == "DesertAnubis" then
		return DesertAnubisRig.Build(name, 1.0)
	end
	if ForestPetBuilders.Has(species) then
		return ForestPetBuilders.Build(name, species)
	end
	if DesertPetBuilders.Has(species) then
		return DesertPetBuilders.Build(name, species)
	end
	-- Safe fallback for any unknown species name to our bespoke Puppy builder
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

function ModelFactory.AnimateRig(rig: ArticulatedRig, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?, skill: string?)
	if (rig :: any).isGolem then
		ForestGolemRig.Animate(rig, rootCF, t, moveSpeed, recoil, strike, wind, skill)
		return
	end
	if (rig :: any).isAnubis then
		DesertAnubisRig.Animate(rig, rootCF, t, moveSpeed, recoil, strike, wind, skill)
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

return ModelFactory
