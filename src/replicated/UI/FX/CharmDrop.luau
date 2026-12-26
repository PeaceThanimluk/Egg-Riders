-- A lucky charm pops out of a beaten boss, lands with a light beam, then flies to its owner.
-- Purely visual: the server has already stored the charm.
local RunService = game:GetService("RunService")
local FX = require(script.Parent:WaitForChild("AttackFX"))
local Sfx = require(script.Parent.Parent:WaitForChild("Core"):WaitForChild("Sfx"))
local Drop = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
Drop.Colors = {
    Common = Color3.fromHex("C9D6E6"), Uncommon = Color3.fromHex("6DFF7C"), Rare = Color3.fromHex("5DB4FF"),
    Epic = Color3.fromHex("C77BFF"), Legendary = Color3.fromHex("FFC42E"),
}
local function part(model, size, offset, color, material, shape)
    local p = Instance.new("Part")
    p.Size, p.Color, p.Material = size, color, material
    if shape then p.Shape = shape end
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.CFrame = offset
    p.Parent = model
    return p
end
function Drop.build(color)
    local m = Instance.new("Model")
    m.Name = "LuckyCharm"
    local gold = Color3.fromHex("FFC52E")
    m.PrimaryPart = part(m, V(1.1, 1.1, .5), cf() * rot(0, 0, math.pi / 4), color, Enum.Material.Neon)
    m.PrimaryPart.PivotOffset = rot(0, 0, -math.pi / 4)
    part(m, V(.35, 1.9, 1.9), rot(0, math.pi / 2, 0), gold, Enum.Material.Metal, Enum.PartType.Cylinder)
    part(m, V(.42, 1.55, 1.55), rot(0, math.pi / 2, 0), Color3.fromHex("5A2E8C"), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
    part(m, V(.3, .7, .3), cf(0, 1.2, 0), gold, Enum.Material.Metal)
    for _, x in { -1, 1 } do
        part(m, V(.18, 1.3, .18), cf(x * .42, 1.95, 0) * rot(0, 0, math.rad(x * -34)), Color3.fromHex("E23B45"), Enum.Material.Fabric)
        part(m, V(.28, .9, .28), cf(x * .55, -1.25, 0) * rot(0, 0, math.rad(x * 14)), color, Enum.Material.Neon)
    end
    return m
end

function Drop.play(from, charm, parent)
    local color = Drop.Colors[charm.Rarity] or Color3.new(1, 1, 1)
    local player = game:GetService("Players").LocalPlayer
    local function root() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
    task.spawn(function()
        local model = Drop.build(color)
        model.Parent = parent
        local beam = part(model, V(26, 1.2, 1.2), cf(), color, Enum.Material.Neon, Enum.PartType.Cylinder)
        beam.Transparency = 1
        local light = Instance.new("PointLight") light.Color, light.Range, light.Brightness = color, 18, 3 light.Parent = model.PrimaryPart
        local spark = Instance.new("ParticleEmitter")
        spark.Texture, spark.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(Color3.new(1, 1, 1), color)
        spark.Size, spark.Lifetime = NumberSequence.new(.7, 0), NumberRange.new(.5, 1)
        spark.Rate, spark.Speed, spark.SpreadAngle, spark.LightEmission = 26, NumberRange.new(2, 5), Vector2.new(180, 180), 1
        spark.Parent = model.PrimaryPart
        local r = root()
        local toward = r and (r.Position - from) * V(1, 0, 1) or V(0, 0, 1)
        local land = V(from.X, 2.4, from.Z) + (toward.Magnitude > .1 and toward.Unit or V(0, 0, 1)) * 5
        Sfx.at(from, "pop", .8, .5, 160)
        local start, landed, last = os.clock(), false, land
        while model.Parent do
            local e = os.clock() - start
            local spin = rot(0, e * 4, 0)
            if e < .75 then
                local k = e / .75
                last = from:Lerp(land, k) + V(0, math.sin(k * math.pi) * 7, 0)
            elseif e < 2.6 then
                if not landed then landed = true FX.poof(land, color) Sfx.chime(land, .28, 1.1) end
                last = land + V(0, math.abs(math.sin((e - .75) * 3.2)) * .8, 0)
                beam.Transparency = .55 + math.sin(e * 6) * .1
            else
                local target = root()
                local k = math.clamp((e - 2.6) / .45, 0, 1)
                beam.Transparency = 1
                if target then last = land:Lerp(target.Position + V(0, 1, 0), k * k) end
                if k >= 1 then break end
            end
            model:PivotTo(cf(last) * spin)
            beam.CFrame = cf(land + V(0, 11, 0)) * rot(0, 0, math.pi / 2)
            RunService.RenderStepped:Wait()
        end
        FX.poof(last, color)
        FX.number(last + V(0, 3, 0), "+" .. charm.Luck .. "% LUCK", color, 1.35, 1.6)
        Sfx.play("ping", 1.5, .3)
        model:Destroy()
    end)
end
return Drop
