-- Scenery of the player's own private arena, drawn only while they are inside.
-- The floor and the walls people bump into come from the server (Services.ArenaMap).
local Scene = {}
local V, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local hex = Color3.fromHex
local EDGE = 46
local themes = {
    { -- Forest Golem: ruined ring in a clearing
        floor = "6E9E48", floorMat = Enum.Material.Grass, path = "B9A47A", cliff = "5B4634",
        stone = "8A8C84", cap = "7FC22E", glow = "35F08A", trunk = "6B4326", leaves = { "3E8E3A", "57AC3C", "83CB3E" },
    },
    { -- Frost Wolf: ice bowl
        floor = "DCEEFA", floorMat = Enum.Material.Snow, path = "9CCBEA", cliff = "5E86AC",
        stone = "8FB6D8", cap = "FFFFFF", glow = "6CF0FF", trunk = "54708C", leaves = { "6FA9D6", "A6D5F2", "FFFFFF" },
    },
}
local current, builtFor

local function build(stage, center, parent)
    local look = themes[stage] or themes[1]
    local rng = Random.new(400 + stage)
    local model = Instance.new("Model")
    model.Name = "ArenaScene"
    local base = cf(center)
    local function part(name, size, offset, color, material, shape)
        local p = Instance.new("Part")
        p.Name, p.Size, p.Color, p.Material = name, size, hex(color), material or Enum.Material.SmoothPlastic
        if shape then p.Shape = shape end
        p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
        p.CFrame = base * offset
        p.Parent = model
        return p
    end
    part("Floor", V(108, .1, 108), cf(0, .01, 0), look.floor, look.floorMat)
    for i, d in { 84, 66, 26 } do
        part("Ring", V(.1, d, d), cf(0, .03 + i * .02, 0) * rot(0, 0, math.pi / 2), i % 2 == 1 and look.path or look.floor, i % 2 == 1 and Enum.Material.Slate or look.floorMat, Enum.PartType.Cylinder)
    end
    -- The arena is an island: stepped rock underneath hides the edge of the floor.
    for i = 0, 3 do
        local w = 108 - i * 19
        part("Cliff", V(w, 12, w), cf(0, -10 - i * 11, 0) * rot(0, i * .22, 0), look.cliff, Enum.Material.Slate)
    end
    -- Broken pillars with a glowing rune, the tall ones by the entrance.
    for i = 0, 11 do
        local turn = rot(0, i * math.pi / 6, 0)
        local tall = 7 + (i % 3) * 3.5
        local spot = turn * cf(0, 0, EDGE - 3)
        part("Plinth", V(6, 1.6, 6), spot * cf(0, .8, 0), look.stone, Enum.Material.Slate)
        part("Pillar", V(4.2, tall, 4.2), spot * cf(0, 1.6 + tall / 2, 0) * rot(0, (i % 2) * .12, 0), look.stone, Enum.Material.Slate)
        part("Cap", V(5, .9, 5), spot * cf(0, 2 + tall, 0), look.cap)
        part("CapDrip", V(1.6, 2.2, .5), spot * cf(1.1, 1.2 + tall, -2.3), look.cap)
        for _, bar in { { 0, .9, 1.8, .4 }, { -.7, 0, .4, 2.2 }, { .7, .5, .4, 1.2 }, { .2, -.1, 1, .4 } } do
            part("Rune", V(bar[3], bar[4], .15), spot * cf(bar[1], 1.6 + tall * .55 + bar[2], -2.2), look.glow, Enum.Material.Neon)
        end
        if i % 3 == 0 then
            local lamp = Instance.new("PointLight")
            lamp.Color, lamp.Range, lamp.Brightness = hex(look.glow), 30, 1.4
            lamp.Parent = part("Lamp", V(1.4, 1.4, 1.4), spot * cf(0, 4 + tall, 0) * rot(0, .78, 0), look.glow, Enum.Material.Neon)
        end
    end
    -- Trees between and behind the pillars.
    for i = 0, 11 do
        local size = rng:NextNumber(.85, 1.35)
        local spot = rot(0, (i + .5) * math.pi / 6, 0) * cf(0, 0, EDGE + 5)
        part("Trunk", V(1.8, 9, 1.8) * size, spot * cf(0, 4.5 * size, 0), look.trunk, Enum.Material.Wood)
        for j, color in look.leaves do
            local w = (11 - j * 2.7) * size
            part("Leaves", V(w, 4.4 * size, w), spot * cf(0, (6 + j * 3.4) * size, 0) * rot(0, j * .4 + i, 0), color)
        end
    end
    -- Loose stones and tufts, kept off the fighting ground.
    for i = 1, 22 do
        local angle, reach = rng:NextNumber(0, math.pi * 2), rng:NextNumber(33, 41)
        local s = rng:NextNumber(.7, 2)
        part("Rubble", V(s * 1.3, s, s), cf(math.cos(angle) * reach, s * .3, math.sin(angle) * reach) * rot(rng:NextNumber(-.3, .3), angle, .2),
            i % 3 == 0 and look.cap or look.stone, i % 3 == 0 and Enum.Material.SmoothPlastic or Enum.Material.Slate)
    end
    model.Parent = parent
    return model
end

-- arena: snapshot Player.Arena, nil outside.
function Scene.sync(arena, parent)
    local key = arena and arena.Stage .. "|" .. tostring(arena.Center)
    if key == builtFor then return end
    builtFor = key
    if current then current:Destroy() current = nil end
    if arena then current = build(arena.Stage, arena.Center, parent) end
end
return Scene
