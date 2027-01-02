--!strict
-- The training dummy: building it, wobbling it when hit, and the straw that flies off.
-- DummyStyles recolours it by part name when it is upgraded, so keep the part names.

local RunService = game:GetService("RunService")

local commonDir = script.Parent.Parent:WaitForChild("Common")
local RigTypes = require(commonDir:WaitForChild("RigTypes"))
local makeStudPart = require(commonDir:WaitForChild("StudPart"))

local TrainingDummyModel = {}

export type Rig = {
	model: Model,
	basePart: BasePart,
	pivotOffset: CFrame,
	upperParts: { RigTypes.JointPart },
	promptPart: BasePart,
}

function TrainingDummyModel.Build(name: string): Rig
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
	local upperParts: { RigTypes.JointPart } = {}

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

function TrainingDummyModel.Animate(dummy: Rig, baseCF: CFrame, wobbleAngleX: number, wobbleAngleZ: number)
	dummy.model:PivotTo(baseCF)
	local pivotCF = baseCF * dummy.pivotOffset * CFrame.Angles(wobbleAngleX, 0, wobbleAngleZ)
	for _, up in ipairs(dummy.upperParts) do
		up.part.CFrame = pivotCF * up.localCF
	end
end

----------------------------------------------------------------------
-- 3D FLYING STRAW DEBRIS & IMPACT PUFF VFX (Training Dummy Hit)
----------------------------------------------------------------------
function TrainingDummyModel.SpawnStrawBurst(parent: Instance, origin: Vector3, pushDir: Vector3)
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

return TrainingDummyModel
