	--!strict
-- The training dummies in every front yard, and training on your own: stepping into the circle or
-- clicking the dummy, the over-the-shoulder camera, the movement lock, and the strikes.
-- WorldVisuals calls sync on every snapshot and step on every frame.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local worldRoot = script.Parent.Parent.Parent
local modulesRoot = worldRoot.Parent
local modelsDir = modulesRoot:WaitForChild("Models")
local sharedMathDir = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math")

local ModelFactory = require(modelsDir:WaitForChild("ModelFactory"))
local DummyStyles = require(modelsDir:WaitForChild("DummyStyles"))
local NetworkAdapter = require(modulesRoot:WaitForChild("Net"):WaitForChild("NetworkAdapter"))
local FX = require(modulesRoot:WaitForChild("FX"):WaitForChild("AttackFX"))
local Sfx = require(modulesRoot:WaitForChild("UI"):WaitForChild("Kit"):WaitForChild("Sfx"))
local TrainRing = require(worldRoot:WaitForChild("Interactables"):WaitForChild("TrainRing"))
local sharedFrontYardPlacement = require(sharedMathDir:WaitForChild("TrainingPlacement"))
local PenLayout = require(script.Parent:WaitForChild("PenLayout"))

local Training = {}

export type DummyEntry = {
	penId: string,
	rig: ModelFactory.TrainingDummyRig,
	baseCF: CFrame,
	pos: Vector3,
	outward: Vector3,
	riderSpot: Vector3,
	wobbleAmp: number,
	wobblePhase: number,
	isOwner: boolean,
}

local container: Instance
local trainingDummyGroup: Folder
local latestSnapshot: any = nil
local lastSession: number? = nil
local trainingDummies: { [string]: DummyEntry } = {}
local trainDummyCallback: (() -> ())? = nil
local trainingStateChangedCallback: ((boolean) -> ())? = nil
local localTrainingActive = false
local localTrainingPenId: string? = nil
local lastStrikeAt = 0
local lastCameraTween: Tween? = nil
local priorCamera: Enum.CameraType? = nil
local savedCF: CFrame? = nil
local pendingFirstStrike = false

local function computeFrontYardPlacement(penId: string): (Vector3?, Vector3?, Vector3?)
	local d, o, r = sharedFrontYardPlacement(penId)
	local fb = PenLayout.Pens[penId]
	if not fb then
		return d, o, r
	end
	local outward = Vector3.new(fb.entrance.X - fb.pasture.X, 0, fb.entrance.Z - fb.pasture.Z).Unit
	local screenRight = (-outward):Cross(Vector3.yAxis).Unit
	local dummyPos = Vector3.new(fb.entrance.X, 0.28, fb.entrance.Z) + screenRight * 23 + outward * 10
	-- A gate that has only partly streamed in measures wrong, so trust it only when it agrees with the map.
	if d and o and r and (d - dummyPos).Magnitude < 1.5 then
		return d, o, r
	end
	return dummyPos, outward, dummyPos + outward * 8.6
end

local function ensureAllFrontYardDummies(localPenId: string?, localDummyLevel: number?)
	for i = 1, 7 do
		local penId = string.format("Pen_%02d", i)
		local isOwner = (localPenId ~= nil and penId == localPenId)
		local entry = trainingDummies[penId]
		if not entry then
			local dummyPos, outward, riderSpot = computeFrontYardPlacement(penId)
			if dummyPos and outward and riderSpot then
				local baseCF = CFrame.lookAt(dummyPos, dummyPos + outward)
				local rig = ModelFactory.BuildTrainingDummy("TrainingDummy_" .. penId)
				rig.model.Parent = trainingDummyGroup
				ModelFactory.AnimateTrainingDummy(rig, baseCF, 0, 0)

				entry = {
					penId = penId,
					rig = rig,
					baseCF = baseCF,
					pos = dummyPos,
					outward = outward,
					riderSpot = riderSpot,
					wobbleAmp = 0,
					wobblePhase = 0,
					isOwner = false,
				}
				trainingDummies[penId] = entry
			end
		end

		if entry then
			local anchor = entry.rig.promptPart
			local prompt = anchor:FindFirstChildOfClass("ProximityPrompt")
			local sign = anchor:FindFirstChildOfClass("BillboardGui")

			-- No prompt or name billboard: the owner just steps into the training circle (TrainRing).
			if prompt then
				prompt:Destroy()
			end
			if sign then
				sign:Destroy()
			end
			entry.isOwner = isOwner
		end
	end
end

-- Over-the-right-shoulder cinematic camera (matches Reference Image 2!)
local function setOverShoulderCamera(riderPos: Vector3, dummyPos: Vector3, animate: boolean)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if not priorCamera then
		priorCamera, savedCF = camera.CameraType, camera.CFrame.Rotation
	end
	camera.CameraType = Enum.CameraType.Scriptable

	local flatDir = Vector3.new(dummyPos.X - riderPos.X, 0, dummyPos.Z - riderPos.Z)
	local toDummy = (flatDir.Magnitude > 0.01) and flatDir.Unit or -Vector3.zAxis
	local rightVec = toDummy:Cross(Vector3.yAxis).Unit

	-- Camera sits behind & to the right of rider's shoulder, framing rider on bottom-right & dummy on left-center!
	local lookTarget = riderPos:Lerp(dummyPos,.55) + Vector3.new(0,3.45,0)
	local zoom = math.clamp(camera.ViewportSize.Y/math.max(1,camera.ViewportSize.X)*.88,1,2)
	local camPos = riderPos - toDummy * 6.6 + rightVec * 8 + Vector3.new(0,5.6,0)
	camPos = lookTarget+(camPos-lookTarget)*zoom
	local targetCF = CFrame.lookAt(camPos, lookTarget)

	if lastCameraTween then
		lastCameraTween:Cancel()
		lastCameraTween = nil
	end
	camera.Focus = CFrame.new(lookTarget)
	if animate then
		lastCameraTween = TweenService:Create(camera, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = targetCF,
		})
		lastCameraTween:Play()
	else
		camera.CFrame = targetCF
	end
end

local savedTrainHum: Humanoid? = nil
local basePlayerWalk = 16
local savedTrainJumpPower = 50
local savedTrainJumpHeight = 7.2
local lastSyncedMountedId: string? = nil

local function expectedWalkSpeed(owner: any): number
	if owner and owner.MountedPetId and owner.Pets then
		for _, pet in ipairs(owner.Pets) do
			if pet.Id == owner.MountedPetId and typeof(pet.Speed) == "number" and pet.Speed > 0 then
				return pet.Speed
			end
		end
	end
	return basePlayerWalk
end

local function setTrainingMovementLocked(locked: boolean, owner: any)
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if locked then
		if hum then
			if savedTrainHum ~= hum then
				savedTrainHum = hum
				savedTrainJumpPower = hum.JumpPower > 0 and hum.JumpPower or 50
				savedTrainJumpHeight = hum.JumpHeight > 0 and hum.JumpHeight or 7.2
			end
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.JumpHeight = 0
			hum.Jump = false
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		end
		if hrp and hrp:IsA("BasePart") then
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	else
		local targetHum = hum or savedTrainHum
		if targetHum and targetHum.Parent then
			targetHum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			targetHum.WalkSpeed = expectedWalkSpeed(owner)
			targetHum.JumpPower = savedTrainJumpPower
			targetHum.JumpHeight = savedTrainJumpHeight
		end
		savedTrainHum = nil
	end
end

local function restoreCamera()
	local camera = Workspace.CurrentCamera
	if lastCameraTween then
		lastCameraTween:Cancel()
		lastCameraTween = nil
	end
	if camera and priorCamera then
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if savedCF and root and root:IsA("BasePart") then
			camera.CFrame = CFrame.new(root.Position + Vector3.new(0, 1.5, 0)) * savedCF * CFrame.new(0, 0, 12)
		end
		camera.CameraType = priorCamera
		priorCamera, savedCF = nil, nil
	end
end

function Training.SetTrainDummyCallback(cb: () -> ())
	trainDummyCallback = cb
end

local trainZoneCallback: (() -> boolean?)? = nil
function Training.SetTrainZoneCallback(cb: () -> boolean?)
	trainZoneCallback = cb
end

function Training.SetTrainingStateCallback(cb: (boolean) -> ())
	trainingStateChangedCallback = cb
end

function Training.IsInTrainingMode(): boolean
	return localTrainingActive
end

function Training.GetLocalDummyPosition(): Vector3?
	if not latestSnapshot or not latestSnapshot.Player then
		return nil
	end
	local entry = trainingDummies[latestSnapshot.Player.PenId]
	return entry and entry.pos or nil
end

function Training.dummyAt(penId: string): DummyEntry?
	return trainingDummies[penId]
end

-- The way the local player's pet faces while training, or nil when not training.
function Training.facing(): Vector3?
	local d = if localTrainingActive and localTrainingPenId then trainingDummies[localTrainingPenId] else nil
	return if d then d.pos - d.riderSpot else nil
end

function Training.HitTrainingDummy(penId: string, style: any?)
	local entry = trainingDummies[penId]
	if not entry then
		return
	end
	entry.wobbleAmp = (style and style.big) and 1.5 or 1.0
	entry.wobblePhase = 0

	local outline = entry.rig.model:FindFirstChildOfClass("Highlight")
	if outline then
		outline.FillColor = style and style.color or Color3.fromRGB(255, 206, 72)
		outline.FillTransparency = 0.2
		TweenService:Create(outline, TweenInfo.new(0.22), { FillTransparency = 1 }):Play()
	end

	local hitOrigin = entry.pos + Vector3.new(0, 3.6, 0)
	if style then
		FX.impact(hitOrigin + entry.outward * 1.1, style)
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - hitOrigin).Magnitude < 160 then
		ModelFactory.SpawnStrawBurst(container, hitOrigin, -entry.outward)
	end
end

local dummyNotifyCallback: ((string, boolean?) -> ())? = nil

function Training.SetNotifyCallback(cb: (string, boolean?) -> ())
	dummyNotifyCallback = cb
end

function Training.CancelPendingFirstStrike()
	pendingFirstStrike = false
end

function Training.IsPointingAtOwnDummy(screenPos: Vector2): boolean
	local owner = latestSnapshot and latestSnapshot.Player
	if not owner then return false end
	local entry = trainingDummies[owner.PenId]
	local cam = Workspace.CurrentCamera
	if not (entry and entry.rig and entry.rig.model and cam) then return false end
	local ray = cam:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { entry.rig.model }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 180, params)
	return hit ~= nil
end

function Training.TryClickOwnDummy(screenPos: Vector2): boolean
	if not Training.IsPointingAtOwnDummy(screenPos) then
		return false
	end
	local owner = latestSnapshot and latestSnapshot.Player
	if not owner then return false end
	if owner.Training and owner.Training.Manual then
		Training.StrikeTrainingDummy()
		return true
	end
	if owner.CarriedEggId then
		if dummyNotifyCallback then dummyNotifyCallback("Place your egg before training", true) end
		return true
	end
	if not owner.MountedPetId then
		if dummyNotifyCallback then dummyNotifyCallback("Mount your pet first! (Press R)", true) end
		return true
	end
	local dummyPos = (owner.Nest and owner.Nest.DummyPosition) or Training.GetLocalDummyPosition()
	local char = Players.LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if dummyPos and hrp and hrp:IsA("BasePart") then
		if (hrp.Position - dummyPos).Magnitude > 15 then
			if dummyNotifyCallback then dummyNotifyCallback("Move within 15 studs of your Training Dummy", true) end
			return true
		end
	end
	pendingFirstStrike = true
	NetworkAdapter.TrainManual(owner.MountedPetId)
	return true
end

-- Both camera modes follow server-approved positions. Manual click-to-strike only (v0.6.0).
function Training.EnterTrainingMode()
	if not localTrainingActive and trainDummyCallback then trainDummyCallback() end
end

function Training.ExitTrainingMode()
	pendingFirstStrike = false
	local p = latestSnapshot and latestSnapshot.Player
	if p and p.Training and p.MountedPetId then
		NetworkAdapter.TrainManual(p.MountedPetId)
	end
end

function Training.StrikeTrainingDummy(): boolean
	local p = latestSnapshot and latestSnapshot.Player
	local session = p and p.Training
	if not (session and session.Manual) then return false end
	local minInterval = math.max(0.45, session.Interval or 0.45)
	if os.clock() - lastStrikeAt < minInterval then return false end
	lastStrikeAt = os.clock()
	NetworkAdapter.StrikeDummy()
	return true
end

function Training.setup(parent: Instance)
	container = parent
	trainingDummyGroup = Instance.new("Folder")
	trainingDummyGroup.Name = "TrainingDummyGroup"
	trainingDummyGroup.Parent = parent
	TrainRing.setup(trainingDummyGroup)

	-- Left-click / Touch-tap: while in Training Mode -> StrikeDummy; outside -> Raycast own Dummy to start & strike!
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if localTrainingActive then
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				Training.StrikeTrainingDummy()
			end
		else
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				Training.TryClickOwnDummy(Vector2.new(input.Position.X, input.Position.Y))
			end
		end
	end)
end

local function syncDummyStyles(riders: { any }, synced: boolean)
	for penId, dummy in pairs(trainingDummies) do
		local level = 1
		for _, rider in ipairs(riders) do
			if rider.PenId == penId then level = rider.Nest.DummyLevel or 1 end
		end
		if DummyStyles.apply(dummy.rig, level) and synced then
			FX.explode(dummy.pos + Vector3.new(0, 3, 0), Color3.fromHex("FFE27A"), 1.4)
			Sfx.chime(dummy.pos, 0.3, 1)
		end
	end
end

-- Starts, updates or ends training to match the snapshot. A nil snapshot just clears the last one.
function Training.sync(snapshot: any, synced: boolean)
	latestSnapshot = snapshot
	if not snapshot then
		return
	end

	local owner = snapshot.Player
	local session = owner and owner.Training

	-- Keep all 7 front-yard dummies synced with per-player ownership
	ensureAllFrontYardDummies(owner and owner.PenId, owner and owner.Nest and owner.Nest.DummyLevel)

	local training = (session ~= nil and session.Manual == true)
	if localTrainingActive ~= training then
		localTrainingActive = training
		localTrainingPenId = if training then owner.PenId else nil
		setTrainingMovementLocked(training, owner)
		if trainingStateChangedCallback then trainingStateChangedCallback(training) end
	end
	if not training and owner then
		local char = Players.LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if owner.MountedPetId == nil and lastSyncedMountedId == nil and hum.WalkSpeed > 0 then
				basePlayerWalk = hum.WalkSpeed
			end
			if owner.MountedPetId ~= lastSyncedMountedId then
				hum.WalkSpeed = expectedWalkSpeed(owner)
			end
		end
		lastSyncedMountedId = owner.MountedPetId
	elseif training and owner then
		lastSyncedMountedId = owner.MountedPetId
	end
	if training and pendingFirstStrike then
		pendingFirstStrike = false
		lastStrikeAt = os.clock()
		NetworkAdapter.StrikeDummy()
	elseif not training and not owner.MountedPetId then
		pendingFirstStrike = false
	end
	if lastSession ~= (session and session.Started) then
		if session then setOverShoulderCamera(session.Spot,session.Target,true)
		else restoreCamera() end
	end
	lastSession = session and session.Started

	if snapshot.Riders then
		syncDummyStyles(snapshot.Riders, synced)
	end
end

function Training.step(myRoot: BasePart?, dt: number)
	if not latestSnapshot then
		return
	end
	local me = latestSnapshot.Player
	local ownDummy = me and trainingDummies[me.PenId]

	-- Something else may have reset the character's movement while it is locked.
	if localTrainingActive then
		local char = Players.LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if hum.WalkSpeed ~= 0 then hum.WalkSpeed = 0 end
			if hum.JumpPower ~= 0 then hum.JumpPower = 0 end
			if hum.JumpHeight ~= 0 then hum.JumpHeight = 0 end
			if hum.Jump then hum.Jump = false end
		end
	end

	if ownDummy then
		TrainRing.step(myRoot and myRoot.Position, ownDummy.pos, ownDummy.outward, me.Training ~= nil, dt, function()
			if trainZoneCallback then return trainZoneCallback() end
			return false
		end)
	end

	-- Springy wobble after a hit
	for _, entry in pairs(trainingDummies) do
		if entry.wobbleAmp > 0.005 then
			entry.wobblePhase += dt * 22
			entry.wobbleAmp = math.max(0, entry.wobbleAmp - dt * 2.2)
			local wx = math.sin(entry.wobblePhase) * math.rad(20) * entry.wobbleAmp
			local wz = math.cos(entry.wobblePhase * 0.7) * math.rad(11) * entry.wobbleAmp
			ModelFactory.AnimateTrainingDummy(entry.rig, entry.baseCF, wx, wz)
		end
	end
end

return Training
