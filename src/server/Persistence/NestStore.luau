-- Only the owner's nest is durable. Do not serialize the current pen, rig or field eggs.
local Pets = require(script.Parent.Parent.Features.Pets.Pets)
local Store = {}
local leaseSeconds = 120

local function encode(nest)
    local data = {Capacity=nest.Capacity, Eggs={}}
    for _, egg in nest.Eggs do
        table.insert(data.Eggs, {
            Slot=egg.Slot, Stage=egg.Stage, EggType=egg.EggType,
            WeightKg=egg.WeightKg, HatchAt=egg.HatchAt,
        })
    end
    return data
end

local function finite(x)
    return type(x)=="number" and math.abs(x)<math.huge
end

local function decode(data, id, now)
    if type(data)~="table" or type(data.Eggs)~="table" then return nil end
    local n = data.Capacity
    if not finite(n) or n%1~=0 or n<1 or n>4 then return nil end
    local result, used = {Capacity=n,Eggs={}}, {}
    for _, egg in data.Eggs do
        if type(egg)~="table" then return nil end
        local slot, kg = egg.Slot, egg.WeightKg
        if not finite(slot) or slot%1~=0 or slot<1 or slot>n or used[slot] then return nil end
        if not finite(kg) or kg<1 or kg%1~=0 or not finite(egg.HatchAt) then return nil end
        if egg.Stage~=1 and egg.Stage~=2 then return nil end
        -- Preserve nil for old Stage 2 eggs. Never silently convert a typed save.
        local kind = egg.EggType
        if egg.Stage == 1 and kind == nil then kind = "MeadowEgg" end
        if kind ~= nil and not Pets.validEgg(egg.Stage, kind) then return nil end
        used[slot]=true
        table.insert(result.Eggs,{
            Id="saved_"..id.."_"..slot, Slot=slot, WeightKg=kg, Stage=egg.Stage,
            EggType=kind, EggOdds=Pets.eggOdds(kind),
            HatchAt=egg.HatchAt, Ready=egg.HatchAt<=now,
        })
    end
    return result
end

-- UpdateAsync's callback must be pure and non-yielding. A stale server cannot replace a newer session.
function Store.open(db, id, token, now)
    local key = "u_"..id
    local ok, data = pcall(function()
        return db:UpdateAsync(key, function(old)
            old = old or {Capacity=1,Eggs={}}
            if not decode(old,id,now) then return nil end
            if old.Session and old.Session~=token and (old.Until or 0)>now then return nil end
            local nextData = table.clone(old)
            nextData.Session, nextData.Until = token, now+leaseSeconds
            return nextData, {id}
        end)
    end)
    if not ok or not data or data.Session~=token then return nil end
    return {db=db,key=key,id=id,token=token,initial=decode(data,id,now)}
end

function Store.save(handle, nest, now, release)
    local record = encode(nest)
    if not release then record.Session, record.Until = handle.token, now+leaseSeconds end
    local ok, value = pcall(function()
        return handle.db:UpdateAsync(handle.key,function(old)
            if not old or old.Session~=handle.token then return nil end
            return record, {handle.id}
        end)
    end)
    return ok and value~=nil
end

return table.freeze(Store)
