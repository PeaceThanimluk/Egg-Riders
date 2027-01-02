--!strict
-- The nests field eggs sit in: each grows or shrinks to fit the egg on it.
-- Stages 1 and 2 use the six nests authored in the map; a spare nest is built for any slot the map lacks.

local Workspace = game:GetService("Workspace")

local renderersDir = script.Parent.Parent
local modulesRoot = renderersDir.Parent.Parent
local FieldNest = require(modulesRoot:WaitForChild("Models"):WaitForChild("Eggs"):WaitForChild("FieldNest"))
local EggWeight = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math"):WaitForChild("EggWeight"))
local VisualShared = require(renderersDir:WaitForChild("Common"):WaitForChild("VisualShared"))

local EggSites = {}

export type SiteInfo = { bottomY: number, baseFactor: number, seatY: number }
-- The single older-style nest a stage owns, used only when an egg arrives without a slot.
export type LegacyNest = { nest: Model, nestOrigBounds: Vector3, nestAppliedScale: number, pos: Vector3 }
type SiteBaseOrig = {
	isModel: boolean,
	origBounds: Vector3,
	origScale: number,
	origPivot: CFrame,
	bottomY: number,
	pivotAboveBottom: number,
	appliedFactor: number,
}
local forestSiteOrig: { [Instance]: SiteBaseOrig } = setmetatable({} :: any, { __mode = "k" })
local fallbackSiteNests: { [string]: { model: Model, origBounds: Vector3, appliedFactor: number, pos: Vector3 } } = {}
local cachedEggSitesFolders: { [number]: Instance } = {}
local container: Instance

function EggSites.setup(parent: Instance)
	container = parent
end

local function getEggSpawnSitesFolder(stage: number): Instance?
	local cached = cachedEggSitesFolders[stage]
	if cached and cached.Parent then
		return cached
	end
	local decorName = VisualShared.StageDecorNames[stage]
	if not decorName then
		return nil
	end
	local map = Workspace:FindFirstChild("Map")
	local decor = map and map:FindFirstChild(decorName)
	local sites = decor and decor:FindFirstChild("EggSpawnSites")
	if sites then
		cachedEggSitesFolders[stage] = sites
	end
	return sites
end

local function resolveSiteTarget(child: Instance): Instance?
	if child:IsA("Model") or child:IsA("BasePart") then
		return child
	end
	return child:FindFirstChildOfClass("Model") or child:FindFirstChildWhichIsA("BasePart")
end

local function getStageSiteBySlot(stage: number, slotIndex: number): (Instance?, number)
	local folder = getEggSpawnSitesFolder(stage)
	if not folder then
		return nil, 0.45
	end
	local fallbackMatch: Instance? = nil
	local fallbackSeatY = 0.45
	for _, child in ipairs(folder:GetChildren()) do
		local seatY = child:GetAttribute("SeatY")
		local resolvedSeatY = if type(seatY) == "number" then seatY else 0.45
		if child:GetAttribute("SlotIndex") == slotIndex then
			return resolveSiteTarget(child), resolvedSeatY
		end
		if not fallbackMatch then
			local num = tonumber(child.Name:match("(%d+)$"))
			if num == slotIndex then
				fallbackMatch = resolveSiteTarget(child)
				fallbackSeatY = resolvedSeatY
			end
		end
	end
	return fallbackMatch, fallbackSeatY
end

local function ensureSiteOrig(target: Instance): SiteBaseOrig?
	local existing = forestSiteOrig[target]
	if existing then
		return existing
	end
	if target:IsA("Model") then
		local ok, bbCF, bbSize = pcall(function()
			return target:GetBoundingBox()
		end)
		if not ok or bbSize.Magnitude <= 0.001 then
			return nil
		end
		local origPivot = target:GetPivot()
		local origScale = target:GetScale()
		local bottomY = bbCF.Position.Y - bbSize.Y * 0.5
		local info: SiteBaseOrig = {
			isModel = true,
			origBounds = bbSize,
			origScale = origScale,
			origPivot = origPivot,
			bottomY = bottomY,
			pivotAboveBottom = origPivot.Position.Y - bottomY,
			appliedFactor = 1,
		}
		forestSiteOrig[target] = info
		return info
	elseif target:IsA("BasePart") then
		local origPivot = target.CFrame
		local bbSize = target.Size
		local bottomY = origPivot.Position.Y - bbSize.Y * 0.5
		local info: SiteBaseOrig = {
			isModel = false,
			origBounds = bbSize,
			origScale = 1,
			origPivot = origPivot,
			bottomY = bottomY,
			pivotAboveBottom = origPivot.Position.Y - bottomY,
			appliedFactor = 1,
		}
		forestSiteOrig[target] = info
		return info
	end
	return nil
end

local function applySiteBaseScale(target: Instance, factor: number): SiteBaseOrig?
	local orig = ensureSiteOrig(target)
	if not orig then
		return nil
	end
	local f = if factor > 0 then factor else 1
	if math.abs(orig.appliedFactor - f) <= 0.002 then
		return orig
	end
	orig.appliedFactor = f
	local p = orig.origPivot.Position
	local rot = orig.origPivot - p
	local newCF = CFrame.new(p.X, orig.bottomY + orig.pivotAboveBottom * f, p.Z) * rot
	if orig.isModel and target:IsA("Model") then
		local targetScale = orig.origScale * f
		if targetScale > 0 then
			target:ScaleTo(targetScale)
			target:PivotTo(newCF)
		end
	elseif target:IsA("BasePart") then
		target.Size = orig.origBounds * f
		target.CFrame = newCF
	end
	return orig
end
-- Resize every nest for the eggs on it now. Returns where each egg should rest, by stage and slot.
function EggSites.fit(eggs: { any }, legacyNest: LegacyNest?): { [number]: { [number]: SiteInfo } }
	local slottedSiteEggs: { [number]: { [number]: any } } = { [1] = {}, [2] = {} }
	local stage2LegacySiteEgg: any = nil
	for _, egg in ipairs(eggs) do
		local eStage = egg.Stage or 1
		if (egg.Status == "Available" or egg.Status == "Locked") and egg.Position ~= nil then
			if (eStage == 1 or eStage == 2) and egg.SlotIndex ~= nil then
				slottedSiteEggs[eStage][egg.SlotIndex] = egg
			elseif eStage == 2 then
				stage2LegacySiteEgg = egg
			end
		end
	end

	local siteInfoByStageSlot: { [number]: { [number]: SiteInfo } } = { [1] = {}, [2] = {} }
	local activeFallbackKeys: { [string]: boolean } = {}
	for stageIdx = 1, 2 do
		for slotIndex = 1, 6 do
			local siteEgg = slottedSiteEggs[stageIdx][slotIndex]
			local siteTarget, seatY = getStageSiteBySlot(stageIdx, slotIndex)
			if siteTarget then
				local orig = ensureSiteOrig(siteTarget)
				if orig then
					local factor = if siteEgg then EggWeight.baseScale(siteEgg.WeightKg or 1, orig.origBounds) else 1
					local updated = applySiteBaseScale(siteTarget, factor)
					if updated then
						siteInfoByStageSlot[stageIdx][slotIndex] = { bottomY = updated.bottomY, baseFactor = updated.appliedFactor, seatY = seatY }
					end
				end
			elseif siteEgg and siteEgg.Position then
				local fbKey = tostring(stageIdx) .. "_" .. tostring(slotIndex)
				activeFallbackKeys[fbKey] = true
				local fb = fallbackSiteNests[fbKey]
				if not fb then
					local m = FieldNest.build(stageIdx)
					local _, ob = m:GetBoundingBox()
					m.Parent = container
					fb = { model = m, origBounds = ob, appliedFactor = 1, pos = Vector3.new(siteEgg.Position.X, 0, siteEgg.Position.Z) }
					fallbackSiteNests[fbKey] = fb
				end
				local factor = EggWeight.baseScale(siteEgg.WeightKg or 1, fb.origBounds)
				if factor <= 0 then factor = 1 end
				local groundSite = Vector3.new(siteEgg.Position.X, 0, siteEgg.Position.Z)
				if math.abs(fb.appliedFactor - factor) > 0.002 or (fb.pos - groundSite).Magnitude > 0.1 then
					fb.appliedFactor = factor
					fb.pos = groundSite
					fb.model:ScaleTo(factor)
					fb.model:PivotTo(CFrame.new(groundSite))
				end
				siteInfoByStageSlot[stageIdx][slotIndex] = { bottomY = 0, baseFactor = fb.appliedFactor, seatY = 0.45 }
			end
		end
	end
	for fbKey, fb in pairs(fallbackSiteNests) do
		if not activeFallbackKeys[fbKey] then
			fb.model:Destroy()
			fallbackSiteNests[fbKey] = nil
		end
	end

	-- Scale legacy Stage 02 FieldNest only if an unslotted egg uses it
	if legacyNest and legacyNest.nest.Parent then
		local s2Factor = if stage2LegacySiteEgg then EggWeight.baseScale(stage2LegacySiteEgg.WeightKg or 1, legacyNest.nestOrigBounds) else 1
		if s2Factor <= 0 then s2Factor = 1 end
		local s2Site = if stage2LegacySiteEgg and stage2LegacySiteEgg.Position
			then Vector3.new(stage2LegacySiteEgg.Position.X, 0, stage2LegacySiteEgg.Position.Z)
			else Vector3.new(legacyNest.pos.X, 0, legacyNest.pos.Z - 9)
		if math.abs(legacyNest.nestAppliedScale - s2Factor) > 0.002 or (legacyNest.nest:GetPivot().Position - s2Site).Magnitude > 0.1 then
			legacyNest.nestAppliedScale = s2Factor
			legacyNest.nest:ScaleTo(s2Factor)
			legacyNest.nest:PivotTo(CFrame.new(s2Site))
		end
	end
	return siteInfoByStageSlot
end

return EggSites
