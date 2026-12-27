-- The guard: a rune shield in front of the rider while it is up, a flash when it stops a boss hit.
local Players = game:GetService("Players")
local FX = require(script.Parent:WaitForChild("AttackFX"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Block = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local CYAN, GOLD = Color3.fromHex("35EAF5"), Color3.fromHex("FFE04A")
local guards, seen = {}, {}

local function build(parent)
    local model = Instance.new("Model")
    model.Name = "Guard"
    local pieces = {}
    local function part(size, at, color, material, transparency, shape)
        local p = Instance.new("Part")
        p.Name, p.Size, p.Color, p.Material, p.Transparency = "GuardPiece", size, color, material, transparency
        if shape then p.Shape = shape end
        p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
        p.Parent = model
        table.insert(pieces, { part = p, at = at, clear = transparency })
    end
    part(V(11, 11, 11), cf(), CYAN, Enum.Material.ForceField, 0, Enum.PartType.Ball)
    -- Five slabs bent around the front, with one big diamond rune.
    for i = -2, 2 do
        local bend = rot(0, i * -.36, 0)
        part(V(2, 4.6 - math.abs(i) * .7, .3), bend * cf(0, 0, -5.4), CYAN, Enum.Material.Neon, .72)
        part(V(1.5, .35, .4), bend * cf(0, 2.5 - math.abs(i) * .35, -5.4), Color3.fromHex("DEC796"), Enum.Material.SmoothPlastic, .1)
    end
    part(V(1.7, 1.7, .4), cf(0, 0, -5.6) * rot(0, 0, math.pi / 4), Color3.new(1, 1, 1), Enum.Material.Neon, .2)
    model.Parent = parent
    return { model = model, pieces = pieces, since = os.clock() }
end

local function rootOf(userId)
    local player = Players:GetPlayerByUserId(userId)
    return player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

function Block.sync(riders, parent, ready)
    for _, rider in riders do
        local id, root = rider.UserId, rootOf(rider.UserId)
        local up = rider.BlockUntil and rider.BlockUntil > workspace:GetServerTimeNow()
        if up and not guards[id] and root then
            guards[id] = build(parent)
            Sfx.at(root.Position, "lunge", 1.5, .3)
        end
        if guards[id] then guards[id].untilTime = rider.BlockUntil or 0 end
        if rider.BlockedAt and seen[id] ~= rider.BlockedAt then
            seen[id] = rider.BlockedAt
            if ready and root then
                local perfect = rider.BlockPerfect
                local spot = root.Position + root.CFrame.LookVector * 4 + V(0, 1.5, 0)
                FX.poof(spot, perfect and GOLD or CYAN)
                FX.number(root.Position + V(0, 5, 0), perfect and "PERFECT BLOCK!" or "BLOCK", perfect and GOLD or CYAN, perfect and 1.35 or 1.1, 1)
                Sfx.at(spot, "crack", perfect and 1.5 or .8, .55)
                if perfect then Sfx.at(spot, "ping", 1.6, .4) end
                if id == Players.LocalPlayer.UserId then FX.shake(perfect and .35 or .6, .18) end
                if guards[id] then guards[id].flash = os.clock() end
            end
        end
    end
end

function Block.step(now)
    for id, guard in guards do
        local root = rootOf(id)
        if not root or now > (guard.untilTime or 0) then
            guard.model:Destroy()
            guards[id] = nil
            continue
        end
        local age = os.clock() - guard.since
        local grow = math.min(1, age / .12)
        local fade = math.clamp((guard.untilTime - now) / .18, 0, 1)
        local flash = guard.flash and math.max(0, 1 - (os.clock() - guard.flash) / .25) or 0
        local base = root.CFrame * cf(0, .6, 0)
        for _, piece in guard.pieces do
            piece.part.CFrame = base * cf(piece.at.Position * (.6 + .4 * grow + flash * .12)) * piece.at.Rotation
            piece.part.Transparency = 1 - (1 - piece.clear * (1 - flash)) * fade
        end
    end
end
return Block
