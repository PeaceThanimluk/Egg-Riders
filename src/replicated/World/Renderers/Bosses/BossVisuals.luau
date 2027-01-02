--!strict
-- The boss of each stage: walking and chasing, attack warnings and hits, crumbling when beaten,
-- and the respawn countdown. WorldVisuals calls sync on every snapshot and step on every frame.

local Workspace = game:GetService("Workspace")

local renderersDir = script.Parent.Parent
local modulesRoot = renderersDir.Parent.Parent
local modelsDir = modulesRoot:WaitForChild("Models")
local uiKitDir = modulesRoot:WaitForChild("UI"):WaitForChild("Kit")

local UITheme = require(uiKitDir:WaitForChild("UITheme"))
local Sfx = require(uiKitDir:WaitForChild("Sfx"))
local ModelFactory = require(modelsDir:WaitForChild("ModelFactory"))
local FieldNest = require(modelsDir:WaitForChild("Eggs"):WaitForChild("FieldNest"))
local FX = require(modulesRoot:WaitForChild("FX"):WaitForChild("AttackFX"))
local BossPath = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Math"):WaitForChild("BossPath"))
local VisualShared = require(renderersDir:WaitForChild("Common"):WaitForChild("VisualShared"))

local Bosses = {}

local BOSS_LOOK: { [number]: any } = {
	{ species = "ForestGolem", name = "Forest Golem", tag = Vector3.new(0, 9.4, 0), color = Color3.fromRGB(78, 255, 148), fx = Color3.fromRGB(78, 255, 148) },
	{ species = "DesertAnubis", name = "Anubis Guardian", tag = Vector3.new(0, 11.4, 0), color = Color3.fromRGB(74, 248, 240), fx = Color3.fromRGB(255, 206, 62) },
}
type ActiveBossStrike = {
	key: string,
	round: number,
	startAt: number,
	impactAt: number,
	reach: number,
	skill: string,
	userId: number?,
	impacted: boolean,
	warn: any?,
}
type StageVisual = {
	rig: ModelFactory.ArticulatedRig, species: string, look: any,
	hp: number?, recoil: number, alive: boolean, shown: boolean?, pos: Vector3,
	body: Vector3, yaw: number, dying: any?,
	activeStrike: ActiveBossStrike?, seenStrikeKey: string?,
	stepIdx: number?,
	nest: Model,
	nestOrigBounds: Vector3,
	nestAppliedScale: number,
	respawnAnchor: BasePart,
	respawnGui: BillboardGui,
	respawnName: TextLabel,
	respawnTimer: TextLabel,
}
local stageVisuals: { [number]: StageVisual } = {}
local container: Instance

function Bosses.setup(parent: Instance)
	container = parent
end

-- Stage 2's single older-style nest, which EggSites resizes when an egg arrives without a slot.
function Bosses.legacyNest(): StageVisual?
	return stageVisuals[2]
end

-- Whether a point is on a boss, so a hit lands up on its body instead of at its feet.
function Bosses.isAt(point: Vector3): boolean
	for _, stage in stageVisuals do
		if (stage.body - point).Magnitude < 6 then
			return true
		end
	end
	return false
end

local function guardRingCenterTop(stage: number, fallback: Vector3): Vector3
	local decorName = VisualShared.StageDecorNames[stage]
	local encName = if stage == 1 then "ForestBossEnclosure" elseif stage == 2 then "DesertBossEnclosure" else nil
	if decorName and encName then
		local map = Workspace:FindFirstChild("Map")
		local decor = map and map:FindFirstChild(decorName)
		local enc = decor and decor:FindFirstChild(encName)
		local ring = enc and enc:FindFirstChild("BossGuardRing")
		if ring and ring:IsA("Model") then
			local cf, sz = ring:GetBoundingBox()
			return Vector3.new(cf.Position.X, cf.Position.Y + sz.Y * 0.5, cf.Position.Z)
		elseif ring and ring:IsA("BasePart") then
			return Vector3.new(ring.Position.X, ring.Position.Y + ring.Size.Y * 0.5, ring.Position.Z)
		end
	end
	return fallback
end

local function clearBossStrike(entry: StageVisual)
	local act = entry.activeStrike
	if act then
		if act.warn then
			act.warn.cancel()
		end
		entry.activeStrike = nil
	end
end

local function resolveBossSpecies(stage: number, bossId: string?): string
	local look = BOSS_LOOK[stage] or BOSS_LOOK[1]
	if type(bossId) == "string" and bossId ~= "" and bossId ~= "FrostDragon" then
		return bossId
	end
	return look.species
end

local function ensureStage(stage: number, bossId: string?): StageVisual
	local look = BOSS_LOOK[stage] or BOSS_LOOK[1]
	local wantSpecies = resolveBossSpecies(stage, bossId)
	local found = stageVisuals[stage]
	if found then
		if found.species ~= wantSpecies then
			clearBossStrike(found)
			found.rig.model:Destroy()
			local newRig = ModelFactory.BuildAnimalRig(string.format("Stage%02dBossVisual", stage), wantSpecies)
			newRig.model.Parent = container
			found.rig = newRig
			found.species = wantSpecies
			found.shown = nil
		end
		return found
	end
	local rig = ModelFactory.BuildAnimalRig(string.format("Stage%02dBossVisual", stage), wantSpecies)
	rig.model.Parent = container
	local nest = FieldNest.build(stage)
	local _, nestOrigBounds = nest:GetBoundingBox()

	local respawnAnchor = Instance.new("Part")
	respawnAnchor.Name = string.format("Stage%02dRespawnAnchor", stage)
	respawnAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
	respawnAnchor.Transparency = 1
	respawnAnchor.Anchored = true
	respawnAnchor.CanCollide = false
	respawnAnchor.CanQuery = false
	respawnAnchor.CanTouch = false
	respawnAnchor.Parent = container

	local respawnGui = Instance.new("BillboardGui")
	respawnGui.Name = "BossRespawnBillboard"
	respawnGui.Adornee = respawnAnchor
	respawnGui.AlwaysOnTop = true
	respawnGui.StudsOffset = Vector3.new(0, 6.5, 0)
	respawnGui.Size = UDim2.fromScale(12, 5.2)
	respawnGui.MaxDistance = 120
	respawnGui.Enabled = false
	respawnGui.Parent = respawnAnchor

	local respawnLayout = Instance.new("UIListLayout")
	respawnLayout.FillDirection = Enum.FillDirection.Vertical
	respawnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	respawnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	respawnLayout.SortOrder = Enum.SortOrder.LayoutOrder
	respawnLayout.Padding = UDim.new(0, -4)
	respawnLayout.Parent = respawnGui

	local respawnName = Instance.new("TextLabel")
	respawnName.Name = "BossNameLabel"
	respawnName.LayoutOrder = 1
	respawnName.Size = UDim2.new(1, 0, 0.58, 0)
	respawnName.BackgroundTransparency = 1
	respawnName.Font = Enum.Font.FredokaOne
	respawnName.Text = look.name or ("Stage " .. tostring(stage) .. " Boss")
	respawnName.TextColor3 = Color3.fromRGB(255, 55, 55)
	respawnName.TextScaled = true
	respawnName.Parent = respawnGui
	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color = Color3.new(0, 0, 0)
	nameStroke.Thickness = 3.5
	nameStroke.LineJoinMode = Enum.LineJoinMode.Round
	nameStroke.Parent = respawnName

	local respawnTimer = Instance.new("TextLabel")
	respawnTimer.Name = "RespawnTimerLabel"
	respawnTimer.LayoutOrder = 2
	respawnTimer.Size = UDim2.new(1, 0, 0.42, 0)
	respawnTimer.BackgroundTransparency = 1
	respawnTimer.Font = Enum.Font.FredokaOne
	respawnTimer.Text = ""
	respawnTimer.TextColor3 = Color3.new(1, 1, 1)
	respawnTimer.TextScaled = true
	respawnTimer.Parent = respawnGui
	local timerStroke = Instance.new("UIStroke")
	timerStroke.Color = Color3.new(0, 0, 0)
	timerStroke.Thickness = 3.5
	timerStroke.LineJoinMode = Enum.LineJoinMode.Round
	timerStroke.Parent = respawnTimer

	local entry: StageVisual = {
		rig = rig, species = wantSpecies, look = look,
		hp = nil, recoil = 0, alive = true, shown = nil, pos = Vector3.zero,
		body = Vector3.zero, yaw = math.pi, dying = nil,
		activeStrike = nil, seenStrikeKey = nil,
		stepIdx = nil,
		nest = nest,
		nestOrigBounds = nestOrigBounds,
		nestAppliedScale = 1,
		respawnAnchor = respawnAnchor,
		respawnGui = respawnGui,
		respawnName = respawnName,
		respawnTimer = respawnTimer,
	}
	stageVisuals[stage] = entry
	return entry
end

-- Beaten bosses crumble into light from the feet up.
local DISSOLVE = 2.8
local function startDissolve(entry: StageVisual)
	local parts = {}
	local low, high = math.huge, -math.huge
	for _, p in ipairs(entry.rig.model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= entry.rig.root then
			low, high = math.min(low, p.Position.Y), math.max(high, p.Position.Y)
			table.insert(parts, { part = p, color = p.Color, y = p.Position.Y, gate = 0, drift = Vector3.new(math.random() - 0.5, 1, math.random() - 0.5) })
		end
	end
	local emitters = {}
	for i, item in ipairs(parts) do
		item.gate = 0.62 * (item.y - low) / math.max(0.1, high - low) + 0.2 * math.random()
		if i % 4 == 1 then
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(Color3.new(1, 1, 1), entry.look.fx)
			e.Size = NumberSequence.new(0.9, 0)
			e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.8, 1.6), NumberRange.new(2, 5), 14
			e.Acceleration, e.SpreadAngle, e.LightEmission = Vector3.new(0, 7, 0), Vector2.new(180, 180), 1
			e.Parent = item.part
			table.insert(emitters, e)
		end
	end
	entry.dying = { at = os.clock(), parts = parts, emitters = emitters }
end
local function endDissolve(entry: StageVisual)
	local d = entry.dying
	if not d then return end
	entry.dying = nil
	for _, item in ipairs(d.parts) do item.part.Color = item.color end
	for _, e in ipairs(d.emitters) do e:Destroy() end
end
local function stepDissolve(entry: StageVisual, t: number)
	local d = entry.dying
	local k = (t - d.at) / DISSOLVE
	if k >= 1 then
		VisualShared.setModelVisible(entry.rig.model, false)
		endDissolve(entry)
		return
	end
	for _, item in ipairs(d.parts) do
		local a = math.clamp((k * 1.02 - item.gate) / 0.2, 0, 1)
		item.part.Transparency = a
		if a > 0 then
			item.part.Color = item.color:Lerp(entry.look.fx, a)
			item.part.CFrame += item.drift * (a * a * 3.4)
		end
	end
	if k > 0.72 then
		for _, e in ipairs(d.emitters) do e.Enabled = false end
	end
end

local function syncLegacyNest(entry: StageVisual, stage: number, boss: any, eggs: { any }?)
	-- Stage 01 (Forest) & Stage 02 (Desert) use their 6 permanent authored nests in EggSpawnSites (and per-SlotIndex fallbacks);
	-- only show legacy single FieldNest for stages without 6 authored nests (or if an unslotted site egg spawns at boss.Position - 9Z)
	local useLegacyNest = (stage ~= 1 and stage ~= 2)
	local site = boss.Position + Vector3.new(0, 0, -9)
	if stage == 1 or stage == 2 then
		for _, e in ipairs(eggs or {}) do
			if e.Stage == stage
				and e.SlotIndex == nil
				and (e.Status == "Available" or e.Status == "Locked")
				and e.Position
				and ((e.Position - site) * Vector3.new(1, 0, 1)).Magnitude < 3.5 then
				useLegacyNest = true
				break
			end
		end
	end
	if useLegacyNest then
		if not entry.nest.Parent or entry.nest:GetPivot().Position ~= site then
			entry.nest:PivotTo(CFrame.new(site))
			entry.nest.Parent = container
		end
	elseif entry.nest.Parent then
		entry.nest.Parent = nil
	end
end

-- synced is false for the first snapshot, so nothing already in the world plays an effect.
function Bosses.sync(snapshot: any, synced: boolean)
	for stage, boss in ipairs(snapshot.Bosses) do
		local entry = ensureStage(stage, boss.BossId)
		entry.pos = boss.Position
		local alive = boss.Status == "Alive"
		local before = entry.hp
		if synced and before and boss.HP < before then
			entry.recoil = 1.0
			local spot = entry.body + Vector3.new(0, stage == 2 and 9.5 or 7.5, 0)
			local loss = before - boss.HP
			task.delay(0.2, function()
				FX.number(spot, "-" .. loss, Color3.fromRGB(255, 92, 84), 1.25, 1)
			end)
			if not alive then
				Sfx.chime(entry.body, 0.32, 0.75)
			end
		end
		entry.hp, entry.alive = boss.HP, alive
		if not alive or not boss.StrikeAt then
			clearBossStrike(entry)
		elseif entry.activeStrike and entry.activeStrike.round ~= boss.Round then
			clearBossStrike(entry)
		end
		if entry.shown ~= alive then
			entry.shown = alive
			entry.stepIdx = nil
			clearBossStrike(entry)
			if alive then
				endDissolve(entry)
				entry.yaw = math.pi
				VisualShared.setModelVisible(entry.rig.model, true)
				if synced then FX.poof(boss.Position + Vector3.new(0, 4, 6), entry.look.fx) end
			elseif synced then
				startDissolve(entry)
			else
				VisualShared.setModelVisible(entry.rig.model, false)
			end
		end
		syncLegacyNest(entry, stage, boss, snapshot.Eggs)
	end
end

-- Put a warning on the ground when the server announces a new strike.
local function trackStrike(entry: StageVisual, boss: any, stage: number, now: number)
	if entry.alive and boss.StrikeAt then
		local strikeKey = string.format("%d:%d:%.4f", stage, boss.Round or 0, boss.StrikeAt)
		if entry.activeStrike and entry.activeStrike.key ~= strikeKey then
			clearBossStrike(entry)
		end
		if entry.seenStrikeKey ~= strikeKey then
			entry.seenStrikeKey = strikeKey
			local impactAt = boss.StrikeImpactAt or (boss.StrikeAt + 0.55)
			if now < impactAt then
				local skill = boss.StrikeSkill or "BasicAttack"
				local reach = boss.StrikeReach or 17
				local warnColor = if skill == "SandCleave" then Color3.fromRGB(255, 198, 52)
					elseif skill == "StaffSlam" then Color3.fromRGB(72, 244, 236)
					elseif skill == "GroundSmash" then Color3.fromRGB(78, 255, 148)
					elseif skill == "HeavyStrike" then Color3.fromRGB(255, 128, 62)
					else Color3.fromRGB(255, 168, 72)
				local warn = FX.telegraph(reach, warnColor, boss.StrikeAt, impactAt, skill)
				entry.activeStrike = {
					key = strikeKey,
					round = boss.Round or 0,
					startAt = boss.StrikeAt,
					impactAt = impactAt,
					reach = reach,
					skill = skill,
					userId = boss.StrikeUserId,
					impacted = false,
					warn = warn,
				}
			end
		end
	else
		clearBossStrike(entry)
	end
end

-- How far into its current strike the boss is: wind-up, swing, skill, and which way the target is.
local function strikePose(entry: StageVisual, boss: any, at: Vector3, walking: boolean, now: number, myRoot: BasePart?): (number, number, string?, Vector3?)
	local wind, strike = 0, 0
	local activeSkill: string? = nil
	local face: Vector3? = nil
	local act = entry.activeStrike
	if act then
		if not entry.alive or not boss.StrikeAt or act.round ~= (boss.Round or 0) then
			clearBossStrike(entry)
			act = nil
		else
			activeSkill = act.skill
			local victim = VisualShared.rootOf(act.userId)
			if victim and (not walking or now < act.impactAt + 0.35) then
				face = victim.Position - at
			end
			local windupDur = math.max(0.12, act.impactAt - act.startAt)
			if now < act.impactAt then
				local p = math.clamp((now - act.startAt) / windupDur, 0, 1)
				wind = math.sin(math.min(1, p / 0.85) * math.pi * 0.5)
				if p > 0.88 then
					local snap = (p - 0.88) / 0.12
					wind *= (1 - snap * 0.65)
					strike = snap * 0.65
				end
				if act.warn then
					act.warn.update(at, victim and victim.Position or nil, now)
				end
			else
				if not act.impacted then
					act.impacted = true
					if act.warn then
						act.warn.cancel()
						act.warn = nil
					end
					FX.bossSkillImpact(act.skill, at, victim and victim.Position or nil, entry.yaw, act.reach, entry.look.fx, myRoot)
				end
				local after = now - act.impactAt
				if after < 0.42 then
					if after < 0.12 then
						strike = 0.65 + (after / 0.12) * 0.35
					else
						strike = 1 - math.clamp((after - 0.12) / 0.30, 0, 1)
					end
				else
					clearBossStrike(entry)
				end
			end
		end
	end
	return wind, strike, activeSkill, face
end

local function animateBoss(entry: StageVisual, boss: any, stage: number, myRoot: BasePart?, dt: number, t: number, now: number)
	local at, walking = BossPath.at(boss, now)
	entry.recoil = math.max(0, entry.recoil - dt * 5.0)
	local face: Vector3? = walking and (boss.Path.To - boss.Path.From) or nil
	trackStrike(entry, boss, stage, now)
	local wind, strike, activeSkill, targetFace = strikePose(entry, boss, at, walking, now, myRoot)
	face = targetFace or face

	-- Patrol, pursuit and slams use one server path for every viewer.
	if (stage == 1 or stage == 2) and entry.alive and walking and myRoot and (myRoot.Position - at).Magnitude <= 56 then
		local stepRate = (stage == 2) and 6.2 or 5.6
		local stepIdx = math.floor(t * stepRate / math.pi)
		if entry.stepIdx ~= stepIdx then
			entry.stepIdx = stepIdx
			Sfx.at(at, "thud", stage == 2 and 0.56 or 0.46, 0.24)
		end
	end
	entry.body = at
	if face then
		local flat = (face :: Vector3) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.1 then
			local want = math.atan2(-flat.X, -flat.Z)
			local delta = math.atan2(math.sin(want - entry.yaw), math.cos(want - entry.yaw))
			entry.yaw += delta * math.min(1, dt * 8)
		end
	end
	local slump = entry.dying and math.clamp((t - entry.dying.at) / 0.9, 0, 1) or 0
	local bossCF = CFrame.new(at + Vector3.new(0, entry.rig.baseHipHeight * (1 - slump * 0.25), 0))
		* CFrame.Angles(0, entry.yaw, 0) * CFrame.Angles(-slump * 0.2, 0, slump * 0.12)
	ModelFactory.AnimateRig(entry.rig, bossCF, t, walking and entry.alive and (stage == 2 and 12 or 9.5) or 0, entry.recoil, strike, wind, activeSkill)
	if entry.dying then stepDissolve(entry, t) end
end

local function updateRespawnSign(entry: StageVisual, boss: any, stage: number, now: number)
	local showRespawn = boss ~= nil and not entry.alive and boss.RespawnAt ~= nil
	entry.respawnGui.Enabled = showRespawn
	if showRespawn and boss then
		local ringTop = guardRingCenterTop(stage, entry.pos)
		entry.respawnAnchor.CFrame = CFrame.new(ringTop)
		local displayName = (type(boss.DisplayName) == "string" and boss.DisplayName ~= "" and boss.DisplayName)
			or (type(boss.Name) == "string" and boss.Name ~= "" and boss.Name)
			or entry.look.name
			or ("Stage " .. tostring(stage) .. " Boss")
		if entry.respawnName.Text ~= displayName then
			entry.respawnName.Text = displayName
		end
		local timerText = UITheme.FormatTime(math.max(0, (boss.RespawnAt :: number) - now))
		if entry.respawnTimer.Text ~= timerText then
			entry.respawnTimer.Text = timerText
		end
	end
end

function Bosses.step(snapshot: any, myRoot: BasePart?, dt: number, t: number, now: number)
	for stage, entry in stageVisuals do
		local boss = snapshot.Bosses[stage]
		if boss and (entry.alive or entry.dying) then
			animateBoss(entry, boss, stage, myRoot, dt, t, now)
		elseif entry.activeStrike then
			clearBossStrike(entry)
		end
		updateRespawnSign(entry, boss, stage, now)
	end
end

return Bosses
