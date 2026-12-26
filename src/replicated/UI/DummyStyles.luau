-- Training dummy looks. Levels 2-4 use the same colours as the house of the same level (HouseVisuals).
local Styles = {}
local M = Enum.Material
local looks = {
    [2] = { dark = "5C6779", light = "97A3B5", main = "2F8DEB", soft = "7CC4FF", strap = "E8F3FF", metal = "FFFFFF", eye = "14141A" },
    [3] = { dark = "3A2A5E", light = "B9A2E6", main = "8A3FFC", soft = "DCC4FF", strap = "FFC52E", metal = "FFE27A", eye = "2A1650", strapMaterial = M.Metal },
    [4] = { dark = "161B36", light = "3D4884", main = "2B3360", soft = "3D4884", strap = "45F0FF", metal = "FFC52E", eye = "7DF6FF", strapMaterial = M.Neon, eyeMaterial = M.Neon },
    -- The house stops at 4, so the last dummy level gets its own look.
    [5] = { dark = "2A0C12", light = "7A1F2B", main = "C9202F", soft = "FF5A4D", strap = "FFC52E", metal = "FFE27A", eye = "FFE27A", strapMaterial = M.Neon, eyeMaterial = M.Neon },
}
local role = {
    PedestalBase = "dark", PedestalPlinth = "dark", SupportPost = "dark", DummyNeck = "dark",
    PedestalTop = "light", LowerTorso = "main", UpperTorso = "main", Shoulders = "soft", DummyHead = "soft",
    Belt = "strap", HarnessStrap = "strap", VStrap = "strap",
    CornerBracket = "metal", BeltBuckle = "metal", HarnessClasp = "metal", EyeX = "eye",
}
local originals = setmetatable({}, { __mode = "k" })
local current = setmetatable({}, { __mode = "k" })

-- Returns true when the dummy went up a level since the last call.
function Styles.apply(rig, level)
    level = math.clamp(level or 1, 1, 5)
    local before = current[rig]
    if before == level then return false end
    current[rig] = level
    local look = looks[level]
    for _, p in rig.model:GetDescendants() do
        local r = p:IsA("BasePart") and role[p.Name]
        if r then
            local old = originals[p]
            if not old then
                old = { Color = p.Color, Material = p.Material }
                originals[p] = old
            end
            p.Color, p.Material = old.Color, old.Material
            if look then
                p.Color = Color3.fromHex(look[r])
                p.Material = r == "strap" and look.strapMaterial or r == "eye" and look.eyeMaterial or old.Material
            end
        end
    end
    return before ~= nil and level > before
end
return Styles
