--!strict
-- Egg Riders client-side 3D visuals. Passes each snapshot and every frame on to the modules in these folders,
-- and works out where a held pet or a carried egg can be put down in the own pen.
--   Pets    ridden, held and pen pets
--   Eggs    eggs in the field, on a rider and in the nests
--   Bosses  the bosses and the gates behind them
--   Pens    each player's house, yard and training dummy
--   Charms  neck charms and the Charm Shop's keepers
--   Common  helpers the others share

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local worldRoot = script.Parent.Parent
local modulesRoot = worldRoot.Parent
local interactablesDir = worldRoot:WaitForChild("Interactables")
local netDir = modulesRoot:WaitForChild("Net")

local NetworkAdapter = require(netDir:WaitForChild("NetworkAdapter"))
local House = require(script.Parent:WaitForChild("Pens"):WaitForChild("HouseVisuals"))
local HouseSign = require(interactablesDir:WaitForChild("HouseSign"))
local Gates = require(script.Parent:WaitForChild("Bosses"):WaitForChild("StageGates"))
local PenLayout = require(script.Parent:WaitForChild("Pens"):WaitForChild("PenLayout"))
local PenPets = require(script.Parent:WaitForChild("Pets"):WaitForChild("PenPetVisuals"))
local FieldEggs = require(script.Parent:WaitForChild("Eggs"):WaitForChild("FieldEggVisuals"))
local Bosses = require(script.Parent:WaitForChild("Bosses"):WaitForChild("BossVisuals"))
local Training = require(script.Parent:WaitForChild("Pens"):WaitForChild("TrainingMode"))
local Mounts = require(script.Parent:WaitForChild("Pets"):WaitForChild("MountVisuals"))
local NestEggs = require(script.Parent:WaitForChild("Eggs"):WaitForChild("NestEggVisuals"))
local VisualShared = require(script.Parent:WaitForChild("Common"):WaitForChild("VisualShared"))
local PlaceGuide = require(interactablesDir:WaitForChild("PlaceGuide"))
local DummySign = require(interactablesDir:WaitForChild("DummySign"))
local WorldVisuals = {}

local existingRoot = Workspace:FindFirstChild("EggRidersClientVisuals")
if existingRoot then
	existingRoot:Destroy()
end
local container = Instance.new("Folder")
container.Name = "EggRidersClientVisuals"
container.Parent = Workspace
local layers = require(script.Parent:WaitForChild("Common"):WaitForChild("VisibilityLayers")).new(container, Players.LocalPlayer.UserId)
function WorldVisuals.SetLayerVisible(key: string, visible: boolean)
	layers.set(key, visible)
end
House.setup(container)
HouseSign.setup(container, NetworkAdapter.UpgradeHouse)
Gates.setup(container)
PenPets.setup(container, layers)
FieldEggs.setup(container, layers)
Bosses.setup(container)
Training.setup(container)
Mounts.setup(layers)
NestEggs.setup(layers)
DummySign.setup(container, NetworkAdapter.UpgradeDummy)

-- Calls that other scripts make through this module.
WorldVisuals.SetTrainDummyCallback = Training.SetTrainDummyCallback
WorldVisuals.SetTrainZoneCallback = Training.SetTrainZoneCallback
WorldVisuals.SetTrainingStateCallback = Training.SetTrainingStateCallback
WorldVisuals.IsInTrainingMode = Training.IsInTrainingMode
WorldVisuals.GetLocalDummyPosition = Training.GetLocalDummyPosition
WorldVisuals.HitTrainingDummy = Training.HitTrainingDummy
WorldVisuals.IsPointingAtOwnDummy = Training.IsPointingAtOwnDummy
WorldVisuals.TryClickOwnDummy = Training.TryClickOwnDummy
WorldVisuals.CancelPendingFirstStrike = Training.CancelPendingFirstStrike
WorldVisuals.EnterTrainingMode = Training.EnterTrainingMode
WorldVisuals.ExitTrainingMode = Training.ExitTrainingMode
WorldVisuals.StrikeTrainingDummy = Training.StrikeTrainingDummy
WorldVisuals.Swing = Mounts.Swing

function WorldVisuals.SetNotifyCallback(cb: (string, boolean?) -> ())
	Training.SetNotifyCallback(cb)
	Mounts.SetNotifyCallback(cb)
end

----------------------------------------------------------------------
-- SHARED STATE AND PEN PLACEMENT
----------------------------------------------------------------------
local latestSnapshot: any = nil
local synced = false

local Net = NetworkAdapter

-- Same rectangle the server checks before it accepts a placed pet.
function WorldVisuals.InsideOwnPen(): boolean
	local owner = latestSnapshot and latestSnapshot.Player
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not owner or not root or not root:IsA("BasePart") then
		return false
	end
	local center, outward, across = PenLayout.frame(owner.PenId)
	if not center or not outward or not across then
		return false
	end
	local offset = root.Position - center
	return math.abs(offset:Dot(across)) <= 41 and math.abs(offset:Dot(outward)) <= 35
end

PlaceGuide.setup(container, function()
	local owner = latestSnapshot and latestSnapshot.Player
	if owner and owner.CarriedEggId then Net.PlaceEgg(owner.CarriedEggId) end
end)

-- Ground point of the own pen under a screen position, and whether a pet fits there.
function WorldVisuals.PenPointAt(position: Vector2, isTouch: boolean?): (Vector3?, boolean)
	local camera = Workspace.CurrentCamera
	local owner = latestSnapshot and latestSnapshot.Player
	local center, outward, across = nil, nil, nil
	if owner then center, outward, across = PenLayout.frame(owner.PenId) end
	if not camera or not center or not outward or not across then return nil, false end
	-- Touch positions leave out the top bar, GetMouseLocation includes it.
	local ray = if isTouch then camera:ScreenPointToRay(position.X, position.Y) else camera:ViewportPointToRay(position.X, position.Y)
	if ray.Direction.Y > -0.02 then return nil, false end
	local distance = (center.Y - ray.Origin.Y) / ray.Direction.Y
	if distance > 220 then return nil, false end
	local point = ray.Origin + ray.Direction * distance
	local side, front = (point - center):Dot(across), (point - center):Dot(outward)
	local fits = math.abs(side) <= 39 and math.abs(front) <= 33
		and ((point - owner.Nest.Position) * Vector3.new(1, 0, 1)).Magnitude > 8.5
		and not (math.abs(side - 27) < 10 and math.abs(front + 20) < 9)
	return point, fits
end

function WorldVisuals.Sync(snapshot: any)
	latestSnapshot = snapshot
	Training.sync(snapshot, synced)
	Mounts.sync(snapshot, synced)
	if not snapshot then
		return
	end

	local owner = snapshot.Player

	local yard = owner and Training.dummyAt(owner.PenId)
	if yard then
		HouseSign.sync(owner, yard.pos, yard.outward)
		DummySign.sync(owner, yard.pos, yard.outward)
	end

	Bosses.sync(snapshot, synced)
	Gates.sync(owner and owner.StagesCleared or 0, #snapshot.Bosses, synced)

	-- Pen pets and houses
	if snapshot.Riders then
		PenPets.sync(snapshot.Riders, owner, if synced then Mounts.heldCFs else nil)
		local occupied: { [string]: boolean } = {}
		for _, rider in ipairs(snapshot.Riders) do
			occupied[rider.PenId] = true
			local center, outward, across = PenLayout.frame(rider.PenId)
			if center and outward and across and rider.Nest then
				local spot = center - outward * 20 + across * 27
				local plr = Players:GetPlayerByUserId(rider.UserId)
				House.sync(rider.PenId, rider.Nest.Capacity, CFrame.lookAt(spot, spot + outward), synced, rider.UserId, plr and plr.DisplayName or nil)
			end
		end
		House.keep(occupied)
	end
	NestEggs.sync(snapshot.Riders)
	synced = true
end

RunService.RenderStepped:Connect(function(dt: number)
	if not latestSnapshot then
		return
	end
	local t, now = os.clock(), Workspace:GetServerTimeNow()

	local myRoot = VisualShared.rootOf(Players.LocalPlayer.UserId)

	Bosses.step(latestSnapshot, myRoot, dt, t, now)
	FieldEggs.step(latestSnapshot, myRoot, Mounts.rigs, Bosses.legacyNest(), t, now)
	NestEggs.step(latestSnapshot, t, now)
	Mounts.step(t, now)
	Training.step(myRoot, dt)
	PenPets.step(dt, t)

	-- Placement guides: nest arrow for a carried egg, mouse circle for a held pet
	local me = latestSnapshot.Player
	if me then
		PlaceGuide.egg(me.CarriedEggId ~= nil, NestEggs.nextSpot(me.Nest), myRoot)
		local point, fits = nil, false
		if me.HeldPetId and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and WorldVisuals.InsideOwnPen() then
			point, fits = WorldVisuals.PenPointAt(UserInputService:GetMouseLocation())
		end
		PlaceGuide.pet(point, fits)
	end
end)

return WorldVisuals

