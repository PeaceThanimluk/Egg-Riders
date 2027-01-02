--!strict
-- Small helpers used by more than one of the world renderers.

local Players = game:GetService("Players")

local modulesRoot = script.Parent.Parent.Parent.Parent
local EggModel = require(modulesRoot:WaitForChild("Models"):WaitForChild("Eggs"):WaitForChild("EggModel"))

local VisualShared = {}

-- Labels over eggs and mounts disappear past this many studs.
VisualShared.LabelMaxDistance = 50
VisualShared.StageDecorNames = {
	[1] = "ForestDecor",
	[2] = "DesertDecor",
} :: { [number]: string }

function VisualShared.setModelVisible(model: Model, visible: boolean)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Root" and d.Name ~= "EggCore" then
			local baseTr = (d:GetAttribute("BaseTransparency") :: number?) or 0
			d.Transparency = visible and baseTr or 1
		elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = visible
		end
	end
end

function VisualShared.eggDisplayInfo(stage: number, eggType: string?): (string, Color3)
	local meta = eggType and EggModel.EGG_META[eggType]
	if meta then
		return meta.label, meta.color
	end
	if stage == 2 then
		return "Desert Egg", Color3.fromRGB(255, 224, 108)
	end
	return "Egg", Color3.new(1, 1, 1)
end

-- A player's HumanoidRootPart, if their character is loaded.
function VisualShared.rootOf(userId: number?): BasePart?
	local plr = userId and Players:GetPlayerByUserId(userId)
	local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

return VisualShared
