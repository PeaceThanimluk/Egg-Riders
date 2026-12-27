-- A standing copy of the player's own avatar for menus, dressed in the gear from the snapshot.
local Players = game:GetService("Players")
local Gear = require(script.Parent:WaitForChild("GearModels"))
local Figure = {}

-- Straighten the copy: every joint goes back to its rest pose, whatever the real one is doing (riding, jumping).
local function rest(model, root)
    local links = {}
    local function link(a, b, offset)
        if not (a and b) then return end
        links[a], links[b] = links[a] or {}, links[b] or {}
        table.insert(links[a], { b, offset })
        table.insert(links[b], { a, offset:Inverse() })
    end
    for _, joint in model:GetDescendants() do
        if joint:IsA("JointInstance") then
            link(joint.Part0, joint.Part1, joint.C0 * joint.C1:Inverse())
        elseif joint:IsA("AnimationConstraint") then
            local a, b = joint.Attachment0, joint.Attachment1
            if a and b then link(a.Parent, b.Parent, a.CFrame * b.CFrame:Inverse()) end
        end
    end
    root.CFrame = CFrame.new()
    local placed, queue = { [root] = true }, { root }
    while #queue > 0 do
        local part = table.remove(queue)
        for _, entry in links[part] or {} do
            local other = entry[1]
            if not placed[other] then
                placed[other] = true
                other.CFrame = part.CFrame * entry[2]
                table.insert(queue, other)
            end
        end
    end
    for _, part in model:GetDescendants() do
        if part:IsA("BasePart") and not placed[part] then part:Destroy() end
    end
end

-- worn: slot -> piece id. Falls back to a block figure until the avatar has loaded.
function Figure.build(worn)
    local character = Players.LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not Gear.frames(character) then return Gear.mannequin(worn) end
    local before = character.Archivable
    character.Archivable = true
    local model = character:Clone()
    character.Archivable = before
    if not model then return Gear.mannequin(worn) end
    model.Name = "PlayerFigure"
    -- The live outfit is redrawn below from the newest snapshot, so the menu never lags behind.
    local live = model:FindFirstChild("BossGear")
    if live then live:Destroy() end
    for _, item in model:GetDescendants() do
        if item:IsA("LuaSourceContainer") or item:IsA("Tool") or item:IsA("Sound") or item:IsA("BillboardGui")
            or item:IsA("ForceField") or item:IsA("ParticleEmitter") then
            item:Destroy()
        end
    end
    rest(model, model.HumanoidRootPart)
    for _, part in model:GetDescendants() do
        if part:IsA("BasePart") then
            part.Anchored = true
            -- RiderOutfit notes the real transparency of hair it hides under a helmet.
            local real = part:GetAttribute("GearHidden")
            if real ~= nil then part.Transparency = worn.Helmet and 1 or real end
            if worn.Helmet and real == nil and Gear.underHelmet(part) then part.Transparency = 1 end
        end
    end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if humanoid then humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
    local frames = Gear.frames(model)
    if frames then
        local outfit = Instance.new("Model")
        outfit.Name = "Outfit"
        Gear.drawRider(worn, frames, outfit, function(part, frame, offset)
            part.Anchored = true
            part.CFrame = frame.part.CFrame * offset
        end)
        outfit.Parent = model
    end
    return model
end
return Figure
