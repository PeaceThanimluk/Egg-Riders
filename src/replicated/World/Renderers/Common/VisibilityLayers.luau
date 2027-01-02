-- Client-only visibility containers. Hiding a category never destroys a rig or edits server state.
-- OwnPets and OtherPets hold pen pets only; mounted (ridden) and held pets stay always visible in container.
local Layers = {}
function Layers.new(container, localId)
    local folders = {}
    for _,key in {"OwnPets","OtherPets","OtherEggs"} do
        local folder = Instance.new("Folder")
        folder.Name = key
        folder.Parent = container
        folders[key] = folder
    end
    local api = {}
    function api.set(key, visible)
        local folder = assert(folders[key],"Unknown visibility layer")
        folder.Parent = visible and container or nil
    end
    function api.pets(ownerId)
        return ownerId==localId and folders.OwnPets or folders.OtherPets
    end
    function api.eggs(ownerId)
        if ownerId==nil or ownerId==localId then return container end
        return folders.OtherEggs
    end
    function api.visible(key)
        return folders[key].Parent == container
    end
    container.Destroying:Connect(function()
        for _,folder in folders do if not folder.Parent then folder:Destroy() end end
    end)
    return api
end
return table.freeze(Layers)
