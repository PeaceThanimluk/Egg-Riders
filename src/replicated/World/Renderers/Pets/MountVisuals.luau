--!strict
-- The pets players ride and the pets they hold overhead: models, poses, health bars and bites, and the
-- farewell when a ridden pet faints.
-- WorldVisuals calls sync on every snapshot and step on every frame.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local renderersDir = script.Parent.Parent
local modulesRoot = renderersDir.Parent.Parent
local modelsDir = modulesRoot:WaitForChild("Models")
local fxDir = modulesRoot:WaitForChild("FX")
local sharedMathDir = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math")

local ModelFactory = require(modelsDir:WaitForChild("ModelFactory"))
local Pose = require(modelsDir:WaitForChild("Pets"):WaitForChild("RiderPose"))
local EggWeight = require(sharedMathDir:WaitForChild("EggWeight"))
local Bite = require(fxDir:WaitForChild("BiteFX"))
local FX = require(fxDir:WaitForChild("AttackFX"))
local Sfx = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("Sfx"))
local PetLabels = require(script.Parent:WaitForChild("PetLabels"))
local Bosses = require(renderersDir:WaitForChild("Bosses"):WaitForChild("BossVisuals"))
local Training = require(renderersDir:WaitForChild("Pens"):WaitForChild("TrainingMode"))
local VisualShared = require(renderersDir:WaitForChild("Common"):WaitForChild("VisualShared"))

local Mounts = {}

local layers: any
local latestSnapshot: any = nil
local mountRigs: { [number]: any } = {}
local heldRigs: { [number]: any } = {}
local lastHeldCF: { [number]: CFrame } = {}
local fainted: { any } = {}
local faintSeen: { [number]: number } = {}
local lastMount: { id: string, hp: number }? = nil
local animatedBites: { [number]: number } = {}
local notifyCallback: ((string, boolean?) -> ())? = nil

-- By UserId. Other modules read these: the rig each player rides, and where their held pet was last drawn.
Mounts.rigs = mountRigs
Mounts.heldCFs = lastHeldCF

function Mounts.SetNotifyCallback(cb: (string, boolean?) -> ())
	notifyCallback = cb
end

local MOUNT_HP_GRAD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(248, 78, 78)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(228, 48, 48)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(182, 26, 32)),
})

local function buildMountHealthBar(rig: ModelFactory.ArticulatedRig, species: string, mutation: string?)
	local headMain = rig.model:FindFirstChild("HeadMain", true)
	local adornee: BasePart = if headMain and headMain:IsA("BasePart")
		then headMain
		else ((rig :: any).head or rig.root)
	local petScale = rig.petScale or 1

	local bb = Instance.new("BillboardGui")
	bb.Name = "MountHealthBillboard"
	bb.Adornee = adornee
	bb.AlwaysOnTop = true
	bb.StudsOffset = Vector3.new(0, 3.2 * petScale, 0)
	bb.Size = UDim2.fromScale(4.6, 1.55)
	bb.MaxDistance = VisualShared.LabelMaxDistance
	bb.Parent = adornee

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = bb

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "PetName"
	nameLabel.LayoutOrder = 1
	nameLabel.Size = UDim2.new(1, 0, 0.48, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.Text = (if mutation and mutation ~= "" then (mutation .. " ") else "") .. PetLabels.speciesName(species)
	nameLabel.TextColor3 = (mutation and PetLabels.MutationColors[mutation]) or Color3.new(1, 1, 1)
	nameLabel.TextScaled = true
	nameLabel.Parent = bb
	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color = Color3.new(0, 0, 0)
	nameStroke.Thickness = 3
	nameStroke.LineJoinMode = Enum.LineJoinMode.Round
	nameStroke.Parent = nameLabel

	local barTrack = Instance.new("Frame")
	barTrack.Name = "BarTrack"
	barTrack.LayoutOrder = 2
	barTrack.Size = UDim2.new(0.92, 0, 0.46, 0)
	barTrack.BackgroundColor3 = Color3.fromRGB(48, 16, 20)
	barTrack.BorderSizePixel = 0
	barTrack.Parent = bb
	Instance.new("UICorner", barTrack).CornerRadius = UDim.new(0, 10)
	local barStroke = Instance.new("UIStroke")
	barStroke.Color = Color3.new(0, 0, 0)
	barStroke.Thickness = 3
	barStroke.LineJoinMode = Enum.LineJoinMode.Round
	barStroke.Parent = barTrack

	local barClip = Instance.new("Frame")
	barClip.Name = "BarClip"
	barClip.Size = UDim2.fromScale(1, 1)
	barClip.BackgroundTransparency = 1
	barClip.ClipsDescendants = true
	barClip.Parent = barTrack
	Instance.new("UICorner", barClip).CornerRadius = UDim.new(0, 10)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = barClip
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 8)
	local grad = Instance.new("UIGradient", fill)
	grad.Color = MOUNT_HP_GRAD
	grad.Rotation = 90

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Name = "HPLabel"
	hpLabel.Size = UDim2.fromScale(1, 1)
	hpLabel.BackgroundTransparency = 1
	hpLabel.Font = Enum.Font.FredokaOne
	hpLabel.Text = ""
	hpLabel.TextColor3 = Color3.new(1, 1, 1)
	hpLabel.TextScaled = true
	hpLabel.ZIndex = 3
	hpLabel.Parent = barTrack
	local hpPad = Instance.new("UIPadding", hpLabel)
	hpPad.PaddingTop = UDim.new(0, 2)
	hpPad.PaddingBottom = UDim.new(0, 2)
	local hpStroke = Instance.new("UIStroke")
	hpStroke.Color = Color3.new(0, 0, 0)
	hpStroke.Thickness = 2.5
	hpStroke.LineJoinMode = Enum.LineJoinMode.Round
	hpStroke.Parent = hpLabel

	return {
		gui = bb,
		fill = fill,
		hpLabel = hpLabel,
		lastRatio = -1,
	}
end

local function updateMountHealthBar(bar: any, hpVal: number?, maxHpVal: number?)
	if not bar or not maxHpVal or maxHpVal <= 0 then
		return
	end
	local maxHp = math.max(1, math.floor(maxHpVal + 0.5))
	local hp = math.clamp(math.floor((hpVal or maxHp) + 0.5), 0, maxHp)
	bar.gui.Enabled = hp > 0
	if hp <= 0 then
		return
	end
	local text = string.format("%d / %d HP", hp, maxHp)
	if bar.hpLabel.Text ~= text then
		bar.hpLabel.Text = text
	end
	local ratio = math.clamp(hp / maxHp, 0, 1)
	if math.abs(ratio - bar.lastRatio) > 0.0005 then
		bar.lastRatio = ratio
		bar.fill.Size = UDim2.fromScale(ratio, 1)
	end
end

function Mounts.Swing()
	local entry = mountRigs[Players.LocalPlayer.UserId]
	if entry then
		entry.pose.biteAt = Workspace:GetServerTimeNow()
		entry.pose.target = nil
	end
end

-- Everything a hit needs to look like it came from this rider's pet.
local function strikeStyle(entry: any, userId: number, big: boolean?): any
	local own = userId == Players.LocalPlayer.UserId
	local text: string? = nil
	if own and latestSnapshot then
		for _, pet in latestSnapshot.Player.Pets do
			if pet.Id == latestSnapshot.Player.MountedPetId then
				text = tostring(pet.Damage) .. (big and "!" or "")
			end
		end
	end
	return { color = FX.colorOf(entry.species, entry.mutation), own = own, big = big, text = text }
end

-- Own pet took a blow: number, red pulse, shake.
local function showBlow(owner: any, synced: boolean)
	local mounted = nil
	for _, pet in ipairs(owner.Pets) do
		if pet.Id == owner.MountedPetId then mounted = pet end
	end
	local prior = lastMount
	if prior and synced then
		for _, pet in ipairs(owner.Pets) do
			local root = VisualShared.rootOf(owner.UserId)
			if pet.Id == prior.id and pet.HP < prior.hp and root then
				FX.number(root.Position + Vector3.new(0, 3.4, 0), "-" .. (prior.hp - pet.HP), Color3.fromRGB(255, 70, 70), 1.3, 1)
				FX.hurt(1)
				FX.shake(0.9, 0.3)
			end
		end
	end
	lastMount = mounted and { id = mounted.Id, hp = mounted.HP } or nil
end

local function syncHeldPets(riders: { any }, synced: boolean)
	local wanted: { [number]: boolean } = {}
	for _, r in ipairs(riders) do
		if r.HeldSpecies then
			wanted[r.UserId] = true
			local heldScale = r.HeldScale or (r.HeldWeightKg and EggWeight.petScale(r.HeldWeightKg)) or 1
			local entry = heldRigs[r.UserId]
			if entry and (entry.species ~= r.HeldSpecies or entry.mutation ~= r.HeldMutation or math.abs((entry.scale or 1) - heldScale) > 0.005) then
				Pose.release(entry.pose)
				entry.rig.model:Destroy()
				entry = nil
			end
			if not entry then
				local rig = ModelFactory.BuildAnimalRig("Held_" .. r.UserId, r.HeldSpecies)
				ModelFactory.ScaleRig(rig, heldScale)
				ModelFactory.Mutate(rig, r.HeldMutation)
				rig.model.Parent = layers.pets(r.UserId)
				heldRigs[r.UserId] = {
					species = r.HeldSpecies, mutation = r.HeldMutation, scale = heldScale, rig = rig, since = os.clock(),
					pose = { joints = {} },
				}
				local plr = Players:GetPlayerByUserId(r.UserId)
				local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if synced and layers.pets(r.UserId).Parent and root and root:IsA("BasePart") then
					FX.poof(root.Position + Vector3.new(0, 3.5, 0), FX.colorOf(r.HeldSpecies, r.HeldMutation))
					Sfx.at(root.Position, "pop", 1.2, 0.45)
				end
			end
		end
	end
	for userId, entry in pairs(heldRigs) do
		if not wanted[userId] then
			Pose.release(entry.pose)
			entry.rig.model:Destroy()
			heldRigs[userId] = nil
		end
	end
end

-- Riders whose pet just ran out of HP: keep the rig for its farewell.
local function syncFainted(riders: { any }, synced: boolean)
	for _, rider in ipairs(riders) do
		local stamp = rider.FaintAt
		if stamp and faintSeen[rider.UserId] ~= stamp then
			faintSeen[rider.UserId] = stamp
			local mount = mountRigs[rider.UserId]
			if synced and mount and not rider.MountSpecies then
				Pose.release(mount.pose)
				if mount.hpBar and mount.hpBar.gui then
					mount.hpBar.gui:Destroy()
				end
				mountRigs[rider.UserId] = nil
				local halo = Instance.new("Part")
				halo.Name, halo.Shape, halo.Size = "Halo", Enum.PartType.Cylinder, Vector3.new(0.16, 1.9, 1.9)
				halo.Color, halo.Material, halo.Transparency = Color3.fromRGB(255, 236, 140), Enum.Material.Neon, 1
				halo.Anchored, halo.CanCollide, halo.CanQuery, halo.CanTouch = true, false, false, false
				halo.Parent = mount.rig.model
				local parts = {}
				for _, p in ipairs(mount.rig.model:GetDescendants()) do
					if p:IsA("BasePart") and p ~= halo and p ~= mount.rig.root and p.Transparency < 1 then
						table.insert(parts, { part = p, color = p.Color })
					end
				end
				mount.rig.rainbow = nil
				table.insert(fainted, { rig = mount.rig, base = mount.rig.root.CFrame, at = os.clock(), parts = parts, halo = halo })
				local spot = mount.rig.root.Position
				FX.impact(spot, { color = Color3.fromRGB(255, 90, 90), power = 1.2 })
				Sfx.at(spot, "thud", 0.7, 0.55)
				if rider.UserId == Players.LocalPlayer.UserId then
					FX.hurt(1.6)
					FX.shake(1.3, 0.5)
					if notifyCallback then notifyCallback("Your " .. PetLabels.speciesName(mount.species) .. " fainted! It wakes up in a few seconds", true) end
				end
			end
		end
	end
end

local function showBite(rider: any, current: any, owner: any)
	animatedBites[rider.UserId] = rider.BiteAt
	current.stamp = rider.BiteAt
	local nowServer = Workspace:GetServerTimeNow()
	local age = nowServer - rider.BiteAt
	local isFresh = (age >= -0.25 and age <= 0.45)
	current.pose.biteAt = isFresh and math.max(rider.BiteAt, nowServer - 0.08) or nil
	current.pose.target = rider.BiteTarget

	if current.pose.biteAt and rider.Training and rider.Training.Manual then
		local validStart = rider.BiteAt >= (rider.Training.Started - 0.05)
		local targetMatch = (rider.BiteTarget ~= nil and rider.Training.Target ~= nil)
			and ((rider.BiteTarget - rider.Training.Target).Magnitude <= 3.0)
		if validStart and targetMatch then
			local pen = rider.PenId
			local gainXP = (rider.UserId == Players.LocalPlayer.UserId and owner and owner.Training and owner.Training.LastGain) or nil
			local impactDelay = math.clamp(0.18 - math.max(0, age), 0.04, 0.18)
			task.delay(impactDelay, function()
				if current.session and current.session.Manual then
					local style = strikeStyle(current, rider.UserId)
					style.text = gainXP and ("+" .. tostring(gainXP) .. " XP") or nil
					Training.HitTrainingDummy(pen, style)
				end
			end)
		end
	elseif current.pose.biteAt and rider.BiteTarget and not rider.Training then
		-- Boss or rival hit: land the effect on the near side of the target.
		local plr = Players:GetPlayerByUserId(rider.UserId)
		local target = rider.BiteTarget :: Vector3
		current.combo = (current.combo or 0) + 1
		local big = current.combo % 5 == 0
		task.delay(.2, function()
			local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local toward = root and (root.Position - target) * Vector3.new(1, 0, 1) or Vector3.zAxis
			local reach = 1
			local height = 0.5
			if Bosses.isAt(target) then
				reach, height = 5.5, 5
			end
			local spot = target + Vector3.new(0, height, 0) + (toward.Magnitude > 0.1 and toward.Unit * math.min(reach, toward.Magnitude) or Vector3.zero)
			local style = strikeStyle(current, rider.UserId, big)
			style.text, style.power = nil, 1.35
			FX.impact(spot, style)
		end)
	end
end

local function syncMounts(riders: { any }, owner: any)
	local activeRiders: { [number]: boolean } = {}
	for _, rider in ipairs(riders) do
		if rider.MountSpecies then
			activeRiders[rider.UserId] = true
			local mountScale = rider.MountScale or (rider.MountWeightKg and EggWeight.petScale(rider.MountWeightKg)) or 1
			local existing = mountRigs[rider.UserId]
			if not existing
				or existing.species ~= rider.MountSpecies
				or existing.mutation ~= rider.MountMutation
				or math.abs((existing.scale or 1) - mountScale) > 0.005 then
				if existing then
					Pose.release(existing.pose)
					existing.rig.model:Destroy()
				end
				local rig = ModelFactory.BuildAnimalRig("Mount_" .. tostring(rider.UserId), rider.MountSpecies)
				ModelFactory.ScaleRig(rig, mountScale)
				ModelFactory.Mutate(rig, rider.MountMutation)
				rig.model.Parent = layers.pets(rider.UserId)
				local hpBar = buildMountHealthBar(rig, rider.MountSpecies, rider.MountMutation)
				mountRigs[rider.UserId] = {
					species = rider.MountSpecies,
					rig = rig,
					pose = Pose.attach(rig),
					mutation = rider.MountMutation,
					scale = mountScale,
					hpBar = hpBar,
				}
			end
			local current = mountRigs[rider.UserId]
			updateMountHealthBar(current.hpBar, rider.MountHP, rider.MountMaxHP)
			current.session, current.pen = rider.Training, rider.PenId
			if rider.BiteAt and animatedBites[rider.UserId] ~= rider.BiteAt then
				showBite(rider, current, owner)
			end
			if not rider.Training then
				current.hit = 0
			end
		end
	end
	for userId, entry in pairs(mountRigs) do
		if not activeRiders[userId] then
			Pose.release(entry.pose)
			entry.rig.model:Destroy()
			mountRigs[userId] = nil
		end
	end
end

-- Seats the riders and raises the arms of anyone holding a pet, after the Animator has run.
local function poseCharacters()
	local now, t = Workspace:GetServerTimeNow(), os.clock()
	for userId, entry in pairs(mountRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if char and root and root:IsA("BasePart") then
			local useSession = entry.session
			if useSession and useSession.Manual then useSession=nil end
			local hit = Pose.sample(entry.pose, char, root, useSession, t, now)
			if hit and hit > (entry.hit or 0) then
				Training.HitTrainingDummy(entry.pen, strikeStyle(entry, userId, hit % 5 == 0))
			end
			entry.hit = hit
		end
	end
	for userId, entry in pairs(heldRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		if char then
			Pose.carry(entry.pose, char, t)
		end
	end
end

function Mounts.setup(visibilityLayers: any)
	layers = visibilityLayers
	RunService.PreSimulation:Connect(poseCharacters)
end

-- A nil snapshot just clears the last one.
function Mounts.sync(snapshot: any, synced: boolean)
	latestSnapshot = snapshot
	if not snapshot then
		return
	end
	showBlow(snapshot.Player, synced)
	if snapshot.Riders then
		syncHeldPets(snapshot.Riders, synced)
		syncFainted(snapshot.Riders, synced)
		syncMounts(snapshot.Riders, snapshot.Player)
	end
end

-- Fainted pets keel over, then float away as a little ghost.
local function stepFainted(t: number)
	for i = #fainted, 1, -1 do
		local item = fainted[i]
		local e = t - item.at
		if e > 2.5 then
			item.rig.model:Destroy()
			table.remove(fainted, i)
		else
			local fall = math.clamp(e / 0.42, 0, 1) ^ 2
			local ghost = math.clamp((e - 0.95) / 1.4, 0, 1)
			local cf = item.base * CFrame.new(0, -item.rig.baseHipHeight * 0.55 * fall * (1 - ghost) + ghost * 6, 0) * CFrame.Angles(0, ghost * 1.5, fall * (1 - ghost) * math.rad(92))
			ModelFactory.AnimateRig(item.rig, cf, t, 0, 0)
			for _, p in ipairs(item.parts) do
				p.part.Color = p.color:Lerp(Color3.fromRGB(226, 240, 255), math.max(fall * 0.35, math.clamp(ghost * 2, 0, 1)))
				p.part.Transparency = ghost > 0 and 0.35 + ghost * 0.65 or 0
			end
			item.halo.Transparency = ghost > 0 and ghost or 1
			item.halo.CFrame = CFrame.new(cf.Position + Vector3.new(0, item.rig.baseHipHeight * 1.55, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
end

function Mounts.step(t: number, now: number)
	stepFainted(t)

	-- Ridden pets (gallop + Left-Click attack lunge + BiteFX!)
	for userId, entry in pairs(mountRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local pose = entry.pose
			if pose.offset then
				local forward = hrp.CFrame.LookVector
				if userId == Players.LocalPlayer.UserId and Training.IsInTrainingMode() then
					forward = Training.facing() or forward
				elseif entry.session then
					forward = entry.session.Target - entry.session.Spot
				end
				local flat = Vector3.new(forward.X, 0, forward.Z)
				local facing = CFrame.lookAt(hrp.Position, hrp.Position + (if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis))
				if pose.aim then
					facing = CFrame.new(hrp.Position) * pose.aim
				end
				ModelFactory.AnimateRig(entry.rig, facing * pose.offset, t, pose.speed, 0, pose.strike, pose.wind)
				Bite.update(pose, now)
			end
		end
	end

	-- Pets held overhead, legs paddling in the air
	for userId, entry in pairs(heldRigs) do
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local rise = math.clamp((t - entry.since) / 0.22, 0, 1)
			local holdHeight = (entry.rig :: any).groundHipHeight or entry.rig.baseHipHeight
			local lift = 2.0 + holdHeight * 0.62
			local cf = hrp.CFrame * CFrame.new(0, lift * (0.35 + 0.65 * rise), -0.1) * CFrame.Angles(0, math.rad(90), math.sin(t * 6) * 0.05)
			lastHeldCF[userId] = cf
			ModelFactory.AnimateRig(entry.rig, cf, t, 13, 0)
		end
	end
end

return Mounts
