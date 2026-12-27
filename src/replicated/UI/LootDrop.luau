-- Boss parts pop out of the wreck, lie there for a moment, then fly to the player who earned them.
-- Purely visual: the server has already stored the parts.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local FX = require(script.Parent:WaitForChild("AttackFX"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Gear = require(script.Parent:WaitForChild("GearModels"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearCatalog"))
local Drop = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local EACH = 5 -- blocks shown per kind, however many were earned
local FLY, WAIT, PULL = .8, 2.1, .4

local function root()
    local character = Players.LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

-- ground: a point on the floor under the boss
function Drop.play(ground, loot, parent)
    local pieces = {}
    local r = root()
    local toward = r and (r.Position - ground) * V(1, 0, 1) or V(0, 0, 1)
    local heading = math.atan2(toward.X, toward.Z)
    for _, item in loot.Items do
        local info = Catalog.Materials[item.Key]
        if not info then continue end
        local color = Color3.fromHex(info.Color)
        for i = 1, math.min(EACH, item.Count) do
            local model = Gear.material(item.Key)
            local glow = Instance.new("PointLight")
            glow.Color, glow.Range, glow.Brightness = color, 8, 1.6
            glow.Parent = model.PrimaryPart
            -- Fan out on the player's side of the wreck.
            local angle, reach = heading + (math.random() - .5) * 2.6, 5 + math.random() * 6
            table.insert(pieces, {
                model = model, color = color, delay = #pieces * .05, turn = math.random() * 6,
                land = V(ground.X + math.sin(angle) * reach, ground.Y + 1.1, ground.Z + math.cos(angle) * reach),
                text = i == 1 and "+" .. item.Count .. " " .. info.Name or nil,
            })
            model.Parent = parent
        end
    end
    local from = ground + V(0, 4.5, 0)
    task.spawn(function()
        local start, left = os.clock(), #pieces
        while left > 0 do
            for _, piece in pieces do
                if piece.done then continue end
                local e = os.clock() - start - piece.delay
                local at, spin = from, rot(0, piece.turn + e * 2.2, 0)
                if e < 0 then
                    at = from
                elseif e < FLY then
                    local k = e / FLY
                    at = from:Lerp(piece.land, k) + V(0, math.sin(k * math.pi) * 6, 0)
                    spin = rot(e * 9, piece.turn, e * 6)
                elseif e < WAIT then
                    at = piece.land + V(0, math.abs(math.sin((e - FLY) * 3)) * .35, 0)
                else
                    local target = root()
                    local k = math.clamp((e - WAIT) / PULL, 0, 1)
                    at = target and piece.land:Lerp(target.Position, k * k) or piece.land
                    if k >= 1 then
                        piece.done = true
                        left -= 1
                        piece.model:Destroy()
                        Sfx.play("coin", 1.1 + math.random() * .3, .22)
                        if piece.text then FX.number(at + V(0, 2.5 + math.random() * 2, 0), piece.text, piece.color, 1.1, 1.7) end
                        continue
                    end
                end
                piece.model:PivotTo(cf(at) * spin)
            end
            RunService.RenderStepped:Wait()
        end
    end)
end
return Drop
