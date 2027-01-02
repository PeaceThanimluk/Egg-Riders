--!strict
-- Builds a pet or boss by species name, resizes it, gives it a mutation finish, and animates it.
-- The work for each kind of model is in Pets and Bosses; this file picks the right one.

local ModelFactory = {}
local petsDir = script.Parent:WaitForChild("Pets")
local ForestPetBuilders = require(petsDir:WaitForChild("ForestPetBuilders"))
local DesertPetBuilders = require(petsDir:WaitForChild("DesertPetBuilders"))
local PetAnimation = require(petsDir:WaitForChild("PetAnimation"))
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

-- Update all articulated joints for a rig at world rootCF
function ModelFactory.AnimateRig(rig: ArticulatedRig, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?, skill: string?)
	if (rig :: any).isGolem then
		ForestGolemRig.Animate(rig, rootCF, t, moveSpeed, recoil, strike, wind, skill)
		return
	end
	if (rig :: any).isAnubis then
		DesertAnubisRig.Animate(rig, rootCF, t, moveSpeed, recoil, strike, wind, skill)
		return
	end
	PetAnimation.Animate(rig, rootCF, t, moveSpeed, recoil, strike, wind)
end

return ModelFactory
