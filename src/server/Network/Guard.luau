local Config = require(script.Parent.Parent.Data.Phase1Config)
local Guard = {}
Guard.__index = Guard
local signatures = {
    AdminCommand = "ssn", MountPet = "s", SellPet = "s", ClaimIndex = "s", DismountPet = "", AttackBoss = "nn", PickUpEgg = "s",
    AttackCarrier = "ns", PlaceEgg = "s", FeedPet = "s", TrainPet = "s",
    TrainManual = "s", StrikeDummy = "", HatchEgg = "s", SetPetInPen = "sb", HoldPet = "s", PlaceHeld = "nn", EquipCharm = "n", CraftGear = "s", Block = "", EnterArena = "ns", LeaveArena = "", WearGear = "sb", DressPet = "ssb", StowPet = "", UpgradeHouse = "n", UpgradeDummy = "n",
}
local function token(value)
    return type(value) == "string" and #value > 0 and #value <= 48
        and string.match(value, "^[%w_%-]+$") ~= nil
end
function Guard.new()
    return setmetatable({ sessions = {} }, Guard)
end
function Guard:forget(id)
    self.sessions[id] = nil
end
function Guard:check(id, now, action, request, ...)
    local session = self.sessions[id]
    if not session then
        session = { tokens = Config.ActionBurst, at = now, seen = {}, requests = {}, index = 1 }
        self.sessions[id] = session
    end
    session.tokens = math.min(Config.ActionBurst, session.tokens + (now - session.at) * Config.ActionsPerSecond)
    session.at = now
    if session.tokens < 1 then return "RATE_LIMIT" end
    session.tokens -= 1
    local signature = signatures[action]
    if not signature or not token(request) or select("#", ...) ~= #signature then return "BAD_REQUEST" end
    if session.seen[request] then return "DUPLICATE" end
    for i = 1, #signature do
        local kind, v = signature:sub(i,i), select(i,...)
        if kind == "s" and not token(v) then return "BAD_REQUEST" end
        if kind == "n" and (type(v) ~= "number" or math.abs(v) > 9007199254740991 or v % 1 ~= 0) then
            return "BAD_REQUEST"
        end
        if kind == "b" and type(v) ~= "boolean" then return "BAD_REQUEST" end
    end
    local old = session.requests[session.index]
    if old then session.seen[old] = nil end
    session.seen[request] = true
    session.requests[session.index] = request
    session.index = session.index % 128 + 1
    return "OK"
end
return Guard
