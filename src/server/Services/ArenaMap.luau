-- Ground and walls of the private boss arenas, one per pen, far away from the valley.
-- Persistent models are always sent to every client, so nobody falls through a floor that has not
-- streamed in yet. Trees, ice and lights are drawn by each client, see UI.ArenaScene.
local ArenaMap = {}
ArenaMap.Entry = Vector3.new(0, 4, 26) -- where the rider lands, seen from the centre
local HALF, HEIGHT = 46, 46

function ArenaMap.build(count)
    local folder = Instance.new("Folder")
    folder.Name = "BossArenas"
    local centers = {}
    for i = 1, count do
        local center = Vector3.new(1300, 0, (i - 1) * 220)
        centers[i] = center
        local model = Instance.new("Model")
        model.Name = string.format("Arena_%02d", i)
        model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
        local function part(name, size, offset, visible)
            local p = Instance.new("Part")
            p.Name, p.Size, p.Anchored = name, size, true
            p.CFrame = CFrame.new(center + offset)
            p.Color, p.Material = Color3.fromRGB(96, 142, 70), Enum.Material.Grass
            p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
            p.Transparency = visible and 0 or 1
            p.CanQuery = visible
            p.Parent = model
        end
        part("Floor", Vector3.new(HALF * 2 + 14, 4, HALF * 2 + 14), Vector3.new(0, -2, 0), true)
        for _, side in { -1, 1 } do
            part("WallX", Vector3.new(4, HEIGHT, HALF * 2 + 8), Vector3.new(side * (HALF + 2), HEIGHT / 2, 0), false)
            part("WallZ", Vector3.new(HALF * 2 + 8, HEIGHT, 4), Vector3.new(0, HEIGHT / 2, side * (HALF + 2)), false)
        end
        model.Parent = folder
    end
    folder.Parent = workspace
    return centers
end
return table.freeze(ArenaMap)
