-- Where a walking boss is right now. Server hit checks and client visuals both use this,
-- so the only thing on the wire is one straight leg at a time.
local BossPath = {}
function BossPath.at(boss, now)
    local path = boss.Path
    if not path then return boss.Position, false end
    local span = path.EndAt - path.StartAt
    if span <= 0 then return path.To, false end
    local k = math.clamp((now - path.StartAt) / span, 0, 1)
    return path.From:Lerp(path.To, k), k < 1
end
return table.freeze(BossPath)
