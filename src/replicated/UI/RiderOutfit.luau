-- Dresses every rider's real character in the crafted pieces they wear. Each client builds its own blocks
-- and welds them to the limbs, nothing is replicated. Hair and hats step aside for a helmet.
local Players = game:GetService("Players")
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearCatalog"))
local Gear = require(script.Parent:WaitForChild("GearModels"))
local Outfit = {}
local wanted, dressed = {}, {}
local UNDER_HELMET = { "HairAttachment", "HatAttachment", "FaceFrontAttachment", "FaceCenterAttachment" }

local function undress(userId)
    local entry = dressed[userId]
    if not entry then return end
    dressed[userId] = nil
    entry.model:Destroy()
    for handle, transparency in entry.hidden do
        if handle.Parent then handle.Transparency = transparency end
    end
end

-- Accessories can load after the helmet went on, so this runs again and again.
local function hideHair(entry)
    if not entry.helmet then return end
    for _, accessory in entry.character:GetChildren() do
        local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") and entry.hidden[handle] == nil then
            for _, name in UNDER_HELMET do
                if handle:FindFirstChild(name) then
                    entry.hidden[handle] = handle.Transparency
                    handle.Transparency = 1
                    break
                end
            end
        end
    end
end

local function dress(userId, character, worn, key)
    local frames = Gear.frames(character)
    if not frames then return end
    local model = Instance.new("Model")
    model.Name = "BossGear"
    -- Inside the character, so first person hides it together with the body.
    model.Parent = character
    Gear.drawRider(worn, frames, model, function(part, frame, offset)
        part.Massless = true
        part.CFrame = frame.part.CFrame * offset
        local weld = Instance.new("Weld")
        weld.Name, weld.Part0, weld.Part1, weld.C0 = "GearWeld", frame.part, part, offset
        weld.Parent = part
    end)
    dressed[userId] = {
        character = character, key = key, frames = frames, model = model, hidden = {}, helmet = worn.Helmet ~= nil,
    }
end

-- The avatar can swap or rescale limbs after spawning.
local function stillFits(entry, character, key)
    if entry.character ~= character or entry.key ~= key or entry.model.Parent ~= character then return false end
    for _, frame in entry.frames do
        if not frame.part:IsDescendantOf(character) then return false end
        frame.first = frame.first or frame.part.Size
        if (frame.part.Size - frame.first).Magnitude > .02 then return false end
    end
    return true
end

function Outfit.sync(riders)
    table.clear(wanted)
    for _, rider in riders do
        local parts = {}
        for i, slot in Catalog.RiderSlots do parts[i] = rider.Gear and rider.Gear[slot] or "" end
        local key = table.concat(parts, "|")
        if #key >= #parts then wanted[rider.UserId] = { key = key, worn = rider.Gear } end
    end
    Outfit.step(true)
end

local nextCheck = 0
function Outfit.step(now)
    if not now and os.clock() < nextCheck then return end
    nextCheck = os.clock() + .35
    for userId in dressed do
        if not wanted[userId] then undress(userId) end
    end
    for userId, want in wanted do
        local player = Players:GetPlayerByUserId(userId)
        local character = player and player.Character
        local entry = dressed[userId]
        if entry and (not character or not stillFits(entry, character, want.key)) then
            undress(userId)
            entry = nil
        end
        if character and character.Parent and not entry then dress(userId, character, want.worn, want.key) end
        if dressed[userId] then hideHair(dressed[userId]) end
    end
end
return Outfit
