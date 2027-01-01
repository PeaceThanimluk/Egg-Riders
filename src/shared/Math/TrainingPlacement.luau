--!strict
local Workspace=game:GetService("Workspace")
local function computeFrontYardPlacement(penId: string): (Vector3?, Vector3?, Vector3?)
	local lobby = Workspace:FindFirstChild("HollowLobby")
	local paddocks = lobby and lobby:FindFirstChild("Paddocks")
	local pen = paddocks and paddocks:FindFirstChild(penId)
	if not pen then
		return nil, nil, nil
	end
	local entrance = pen:FindFirstChild("Entrance")
	local pasture = pen:FindFirstChild("Pasture")
	if not (entrance and pasture) then
		return nil, nil, nil
	end
	local eCF = entrance:IsA("Model") and entrance:GetBoundingBox() or (entrance:IsA("BasePart") and entrance.CFrame)
	local pCF = pasture:IsA("Model") and pasture:GetBoundingBox() or (pasture:IsA("BasePart") and pasture.CFrame)
	if not (eCF and pCF) then
		return nil, nil, nil
	end

	-- Outward points from house pasture straight through Entrance gate toward lobby road
	local outVec = Vector3.new(eCF.Position.X - pCF.Position.X, 0, eCF.Position.Z - pCF.Position.Z)
	if outVec.Magnitude < 0.01 then
		return nil, nil, nil
	end
	local outward = outVec.Unit
	local inward = -outward
	-- Looking at the house gate along `inward`, screen-right is `inward:Cross(Y)` (exact mouse cursor spot in ref image!)
	local screenRight = inward:Cross(Vector3.yAxis).Unit

	local dummyPos = Vector3.new(eCF.Position.X, 0.28, eCF.Position.Z) + screenRight * 23 + outward * 10
	local riderSpot = dummyPos + outward * 8.6
	return dummyPos, outward, riderSpot
end

return computeFrontYardPlacement
