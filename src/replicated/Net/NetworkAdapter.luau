--!strict
-- Egg Riders Client NetworkAdapter — synced to ReplicatedStorage/Shared/NetworkNames v0.14.0
-- Remotes live in ReplicatedStorage/Shared/Remotes (created by server at runtime).
-- All timestamps use Workspace:GetServerTimeNow().
-- Falls back to Mock Mode only if the server Remotes folder is unavailable.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
local NetworkNames = require(sharedFolder:WaitForChild("Net"):WaitForChild("NetworkNames"))

export type EggType = NetworkNames.EggType
export type PetData = NetworkNames.PetData
export type NestEgg = NetworkNames.NestEgg
export type NestData = NetworkNames.NestData
export type IndexEntry = NetworkNames.IndexEntry
export type TutorialOption = NetworkNames.TutorialOption
export type TutorialState = NetworkNames.TutorialState
export type PlayerData = NetworkNames.PlayerData
export type BossData = NetworkNames.BossData
export type EggData = NetworkNames.EggData
export type Rider = NetworkNames.Rider
export type Snapshot = NetworkNames.Snapshot
export type Result = NetworkNames.Result

local NetworkAdapter = {}

local localPlayer = Players.LocalPlayer
local remotesFolder: Folder? = nil
local isMockMode = false
local reqCounter = 0

local function nextRequestId(): string
	return HttpService:GenerateGUID(false)
end

local function getC2SEvent(key: string): RemoteEvent?
	if not remotesFolder then
		return nil
	end
	local name = (NetworkNames.Events.ClientToServer :: any)[key]
	if not name then
		return nil
	end
	local inst = remotesFolder:FindFirstChild(name)
	if inst and inst:IsA("RemoteEvent") then
		return inst
	end
	return nil
end

local function getS2CEvent(key: string): RemoteEvent?
	if not remotesFolder then
		return nil
	end
	local name = (NetworkNames.Events.ServerToClient :: any)[key]
	if not name then
		return nil
	end
	local inst = remotesFolder:FindFirstChild(name)
	if inst and inst:IsA("RemoteEvent") then
		return inst
	end
	return nil
end

local function getC2SFunction(key: string): RemoteFunction?
	if not remotesFolder then
		return nil
	end
	local name = (NetworkNames.Functions.ClientToServer :: any)[key]
	if not name then
		return nil
	end
	local inst = remotesFolder:FindFirstChild(name)
	if inst and inst:IsA("RemoteFunction") then
		return inst
	end
	return nil
end

-- Event emitter for UI controller
local listeners: { [string]: { (...any) -> () } } = {}

function NetworkAdapter.On(eventName: string, callback: (...any) -> ())
	if not listeners[eventName] then
		listeners[eventName] = {}
	end
	table.insert(listeners[eventName], callback)
end

local function emit(eventName: string, ...: any)
	local list = listeners[eventName]
	if not list then
		return
	end
	for _, fn in ipairs(list) do
		task.spawn(fn, ...)
	end
end

-- Fallback mock snapshot (used only if Server Remotes aren't running)
local currentSnapshot: Snapshot = {
	Version = NetworkNames.Version,
	Revision = 0,
	ServerTime = Workspace:GetServerTimeNow(),
	Player = {
		PetIndex = {},
		NeckCharms = {},
		UserId = localPlayer and localPlayer.UserId or 1,
		PenId = "Pen_01",
		Coins = 0,
		Food = 0,
		Pets = {},
		MountedPetId = nil,
		CarriedEggId = nil,
		StagesCleared = 0,
		BossDamage = { 0, 0 },
		BossDamagePercent = { 0, 0 },
		Nest = {
			PenId = "Pen_01",
			Position = Vector3.zero,
			Status = "Empty",
			EggId = nil,
			HatchAt = nil,
		},
	},
	Bosses = ({
		{ BossId = "ForestGolem", DisplayName = "Forest Golem", Stage = 1, Round = 1, Position = Vector3.new(0.5, 0, -430.5), Path = { From = Vector3.new(0.5, 0, -430.5), To = Vector3.new(0.5, 0, -430.5), StartAt = 0, EndAt = 0 }, HP = 300, MaxHP = 300, Status = "Alive", CageOpen = false, FoodThresholdPercent = 10 },
		{ BossId = "DesertAnubis", DisplayName = "Anubis Guardian", Stage = 2, Round = 1, Position = Vector3.new(0.5, 0, -834.5), Path = { From = Vector3.new(0.5, 0, -834.5), To = Vector3.new(0.5, 0, -834.5), StartAt = 0, EndAt = 0 }, HP = 1800, MaxHP = 1800, Status = "Alive", CageOpen = false, FoodThresholdPercent = 10 },
	} :: any),
	Eggs = {},
	Riders = {},
}

local knownPetIds: { [string]: boolean } = {}
local hasInitializedPets = false

local function applySnapshot(snapshot: Snapshot)
	-- Detect newly hatched pets after initial load
	if hasInitializedPets then
		for _, pet in ipairs(snapshot.Player.Pets) do
			if not knownPetIds[pet.Id] then
				knownPetIds[pet.Id] = true
				emit("PetHatched", pet)
			end
		end
	else
		for _, pet in ipairs(snapshot.Player.Pets) do
			knownPetIds[pet.Id] = true
		end
		hasInitializedPets = true
	end

	currentSnapshot = snapshot
	emit("StateChanged", currentSnapshot)
end

function NetworkAdapter.GetSnapshot(): Snapshot
	return currentSnapshot
end

function NetworkAdapter.IsMockMode(): boolean
	return isMockMode
end

function NetworkAdapter.Init()
	local folderName = NetworkNames.FolderName or "Remotes"
	local found = sharedFolder:WaitForChild(folderName, 5)
	if found and found:IsA("Folder") then
		remotesFolder = found
		isMockMode = false
	else
		isMockMode = true
		emit("Notification", "Warning", "Server Remotes not found — running offline preview.")
		emit("StateChanged", currentSnapshot)
		return
	end

	local stateChanged = getS2CEvent("StateChanged")
	if stateChanged then
		stateChanged.OnClientEvent:Connect(function(snapshot: Snapshot)
			if typeof(snapshot) == "table" and snapshot.Player then
				applySnapshot(snapshot)
			end
		end)
	end

	local actionResult = getS2CEvent("ActionResult")
	if actionResult then
		actionResult.OnClientEvent:Connect(function(result: Result)
			if typeof(result) == "table" then
				emit("ActionResult", result)
			end
		end)
	end

	local getSnapshotFn = getC2SFunction("GetSnapshot")
	if getSnapshotFn then
		task.spawn(function()
			for _ = 1, 8 do
				if hasInitializedPets then
					return
				end
				local ok, snap, err = pcall(function()
					return getSnapshotFn:InvokeServer()
				end)
				if ok and typeof(snap) == "table" and snap.Player then
					applySnapshot(snap)
					return
				end
				if err ~= "NOT_READY" and err ~= nil then
					emit("Notification", "Warning", tostring(err))
				end
				task.wait(0.6)
			end
		end)
	end
end

-- C2S Commands (strictly positional arguments per NetworkNames v0.14.0)
function NetworkAdapter.TrainManual(petId: string)
	local ev=getC2SEvent("TrainManual")
	if ev then ev:FireServer(nextRequestId(),petId) end
end
function NetworkAdapter.StrikeDummy()
	local ev=getC2SEvent("StrikeDummy")
	if ev then ev:FireServer(nextRequestId()) end
end
function NetworkAdapter.HatchEgg(eggId: string)
	local ev = getC2SEvent("HatchEgg")
	if ev then ev:FireServer(nextRequestId(),eggId) end
end
function NetworkAdapter.GrowAllEggs()
	local ev = getC2SEvent("GrowAllEggs")
	if ev then ev:FireServer(nextRequestId()) end
end

function NetworkAdapter.UpgradeHouse(level: number)
	local ev = getC2SEvent("UpgradeHouse")
	if ev then ev:FireServer(nextRequestId(),level) end
end
function NetworkAdapter.UpgradeDummy(level: number)
	local ev = getC2SEvent("UpgradeDummy")
	if ev then ev:FireServer(nextRequestId(),level) end
end
-- Plaza Charm Shop, ids from Shared.CharmCatalog. A bought charm is put on right away.
function NetworkAdapter.BuyNeckCharm(charmId: string)
	local ev = getC2SEvent("BuyNeckCharm")
	if ev then ev:FireServer(nextRequestId(), charmId) end
end
function NetworkAdapter.EquipNeckCharm(charmId: string)
	local ev = getC2SEvent("EquipNeckCharm")
	if ev then ev:FireServer(nextRequestId(), charmId) end
end

function NetworkAdapter.MountPet(petId: string)
	local ev = getC2SEvent("MountPet")
	if ev then
		ev:FireServer(nextRequestId(), petId)
	end
end

function NetworkAdapter.DismountPet()
	local ev = getC2SEvent("DismountPet")
	if ev then
		ev:FireServer(nextRequestId())
	end
end

function NetworkAdapter.AttackBoss(stage: number, round: number)
	local ev = getC2SEvent("AttackBoss")
	if ev then
		ev:FireServer(nextRequestId(), stage, round)
	end
end

function NetworkAdapter.AdminCommand(op: string, arg: string?, n: number?)
	local ev = getC2SEvent("AdminCommand")
	if ev then
		ev:FireServer(nextRequestId(), op, arg or "-", n or 0)
	end
end

function NetworkAdapter.HoldPet(petId: string)
	local ev = getC2SEvent("HoldPet")
	if ev then
		ev:FireServer(nextRequestId(), petId)
	end
end

function NetworkAdapter.PlaceHeld(spot: Vector3)
	local ev = getC2SEvent("PlaceHeld")
	if ev then
		ev:FireServer(nextRequestId(), math.round(spot.X * 10), math.round(spot.Z * 10))
	end
end

function NetworkAdapter.StowPet()
	local ev = getC2SEvent("StowPet")
	if ev then
		ev:FireServer(nextRequestId())
	end
end

function NetworkAdapter.AttackCarrier(targetUserId: number, eggId: string)
	local ev = getC2SEvent("AttackCarrier")
	if ev then
		ev:FireServer(nextRequestId(), targetUserId, eggId)
	end
end

function NetworkAdapter.PickUpEgg(eggId: string)
	local ev = getC2SEvent("PickUpEgg")
	if ev then
		ev:FireServer(nextRequestId(), eggId)
	end
end

function NetworkAdapter.PlaceEgg(eggId: string)
	local ev = getC2SEvent("PlaceEgg")
	if ev then
		ev:FireServer(nextRequestId(), eggId)
	end
end

function NetworkAdapter.FeedPet(petId: string)
	local ev = getC2SEvent("FeedPet")
	if ev then
		ev:FireServer(nextRequestId(), petId)
	end
end

function NetworkAdapter.TrainPet(petId: string)
	local ev = getC2SEvent("TrainPet")
	if ev then
		ev:FireServer(nextRequestId(), petId)
	end
end

function NetworkAdapter.SetPetInPen(petId: string, placed: boolean)
	local ev = getC2SEvent("SetPetInPen")
	if ev then
		ev:FireServer(nextRequestId(), petId, placed)
	end
end

function NetworkAdapter.SellPet(petId: string): boolean
	local ev = getC2SEvent("SellPet")
	if ev then
		ev:FireServer(nextRequestId(), petId)
		return true
	end
	return false
end

function NetworkAdapter.ClaimIndex(key: string): boolean
    local ev = getC2SEvent("ClaimIndex")
    if not ev then return false end
    ev:FireServer(nextRequestId(),key)
    return true
end

function NetworkAdapter.ChooseStarterPet(species: string): boolean
    local ev = getC2SEvent("ChooseStarterPet")
    if not ev then return false end
    ev:FireServer(nextRequestId(), species)
    return true
end
return NetworkAdapter

