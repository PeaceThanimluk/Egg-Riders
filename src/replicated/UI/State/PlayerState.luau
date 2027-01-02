-- What the client knows right now: the last server snapshot, the chosen pet, and questions about them.
-- Main writes `snap` and `selected`; everything here only reads them.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local bossPath = require(RS:WaitForChild("Shared"):WaitForChild("Math"):WaitForChild("BossPath"))
local net = require(script.Parent.Parent.Parent:WaitForChild("Net"):WaitForChild("NetworkAdapter"))
local player = Players.LocalPlayer

local RIVAL_REACH = 11

local PlayerState = {
	snap = net.GetSnapshot() :: any,
	selected = nil :: string?, -- id of the pet the player picked last
}

function PlayerState.petById(id: string?): any?
	for _, pet in PlayerState.snap.Player.Pets do
		if pet.Id == id then
			return pet
		end
	end
	return nil
end

-- The pet that rides, trains and shows on the ride button: mounted, held, chosen, or the first healthy one in the bag.
function PlayerState.activePet(): any?
	local me = PlayerState.snap.Player
	local inUse = PlayerState.petById(me.MountedPetId) or PlayerState.petById(me.HeldPetId)
	if inUse then
		return inUse
	end
	local choice = PlayerState.petById(PlayerState.selected)
	if choice and not choice.InPen and choice.HP > 0 then
		return choice
	end
	for _, pet in me.Pets do
		if not pet.InPen and pet.HP > 0 then
			return pet
		end
	end
	return choice or me.Pets[1]
end

-- Studs from the player's body; endless when either side is missing.
function PlayerState.distanceTo(position: Vector3?): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and position and (position - root.Position).Magnitude or math.huge
end

-- Bosses walk around, so this uses the body, not the arena centre.
function PlayerState.bossDistance(boss: any): number
	return PlayerState.distanceTo((bossPath.at(boss, workspace:GetServerTimeNow())))
end

-- The boss whose egg the player carries, or else the closest one they can reach.
function PlayerState.focusBoss(): any?
	local snap = PlayerState.snap
	local me = snap.Player
	if me.CarriedEggId then
		for _, egg in snap.Eggs do
			if egg.Id == me.CarriedEggId then
				return snap.Bosses[egg.Stage]
			end
		end
	end
	local best, near = snap.Bosses[1], math.huge
	for stage, boss in snap.Bosses do
		local d = PlayerState.distanceTo(boss.Position)
		if stage <= me.StagesCleared + 1 and d < near then
			best, near = boss, d
		end
	end
	return best
end

-- The egg of the closest rival in reach who carries one.
function PlayerState.rivalEgg(): any?
	local best, near = nil, RIVAL_REACH
	for _, egg in PlayerState.snap.Eggs do
		if egg.Status == "Carried" and egg.CarrierUserId and egg.CarrierUserId ~= player.UserId then
			local rival = Players:GetPlayerByUserId(egg.CarrierUserId)
			local root = rival and rival.Character and rival.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local d = root and PlayerState.distanceTo(root.Position) or math.huge
			if d <= near then
				best, near = egg, d
			end
		end
	end
	return best
end

-- The ready egg in the lowest nest slot.
function PlayerState.readyEgg(): any?
	local best
	for _, egg in PlayerState.snap.Player.Nest.Eggs or {} do
		if egg.Ready and (not best or (egg.Slot or 0) < (best.Slot or 0)) then
			best = egg
		end
	end
	return best
end

-- How many pets work in the player's pen.
function PlayerState.penCount(): number
	local snap = PlayerState.snap
	for _, rider in snap.Riders or {} do
		if rider.UserId == player.UserId and rider.PenIncome then
			return #rider.PenIncome
		end
	end
	local count = 0
	for _, pet in snap.Player.Pets do
		if pet.InPen then
			count += 1
		end
	end
	return count
end

return PlayerState
