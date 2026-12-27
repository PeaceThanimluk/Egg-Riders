-- Pet world actions: mounting, holding, pen placement, feeding, training, and recovery.
-- Stateless: operates on the shared `world` state passed by Phase1.
-- Pure pet record math remains in Services/Pets.luau; boss combat damage (hurtPet) remains in BossCombat.luau.
local Config = require(script.Parent.Parent.Parent.Data.Phase1Config)
local Pets = require(script.Parent.Parent.Pets)

local PetService = {}

local reach = {
    Fennec = 4.85, Puppy = 5, Cat = 5, Bunny = 5, Fox = 5.65, Wolf = 6, Bear = 6,
    GoldenLion = 6.65, FrostWolf = 6.1, BabyDragon = 6.65, Phoenix = 6,
    SunFox = 5.65, DawnStag = 6.65, FrostFang = 6.1,
    SandJackal = 6, DuneScorpion = 6.5, OasisCobra = 5.5, SunScarab = 5.65, SolarFalcon = 6,
}

local function near(a, b, radius)
    return a ~= nil and b ~= nil and (a - b).Magnitude <= radius
end

-- Each placed pet has its own payout clock. Moving it never backdates its earnings.
function PetService.place(world, p, timer, pet, placed, now, drop)
    world.pay(p, timer, now)
    pet.InPen, pet.DropAt = placed, drop
    timer.income[pet.Id] = placed and { since = now, rate = pet.IncomePerSecond } or nil
end

function PetService.stepRecovery(p, timer, now)
    local recovered = false
    for petId, deadline in timer.recover do
        if now >= deadline then
            local pet = Pets.find(p, petId)
            pet.HP = pet.MaxHP
            timer.recover[petId] = nil
            recovered = true
        end
    end
    return recovered
end

-- The host calls this only after validating the current character and travel.
-- clicked: true = the player's own click, "auto" = the server's steady rhythm.
-- AUTO TRAINING IS AN OWNER REQUIREMENT: a session must keep striking with no clicks at all.
function PetService.stepTraining(world, id, now, pos, clicked)
    local p, t = world.players[id], world.timers[id]
    local session = p and p.Training
    if not session then return end
    local pet = Pets.find(p, p.MountedPetId)
    if not pet or pet.HP <= 0 or pet.InPen or p.CarriedEggId or not pos
        or ((pos - session.Spot) * Vector3.new(1, 0, 1)).Magnitude > 1.6
        or math.abs(pos.Y - session.Spot.Y) > 5 then
        p.Training = nil
        world:markChanged()
        return
    end
    if not clicked then return end
    local auto = clicked == "auto"
    if auto and now < session.Started + .5 then return end
    local wait = auto and Config.AutoStrikeInterval or session.Interval
    if t.lastStrike and now + 1e-6 < t.lastStrike + wait then return end
    t.lastStrike = now
    t.biteAt, t.biteTarget = now, session.Target
    pet.TrainingHits = (pet.TrainingHits or 0) + 1
    session.LastGain = session.Gain
    Pets.improve(pet, session.LastGain, pet.TrainingHits % Config.BonusEvery == 0
        and pet.Training < Config.MaxBonuses)
    world:markChanged()
    return true
end

function PetService.strikeDummy(world, id, p, now, pos)
    if not p.Training or not p.Training.Manual then return "NOT_TRAINING" end
    if PetService.stepTraining(world, id, now, pos, true) then return "OK" end
    return p.Training and "COOLDOWN" or "NOT_TRAINING"
end

function PetService.mountPet(p, petId)
    if p.CarriedEggId then return "CARRYING" end
    local pet = Pets.find(p, petId)
    if not pet then return "NO_PET" end
    if pet.InPen or pet.HP <= 0 then return "PET_BUSY" end
    p.Training, p.HeldPetId = nil, nil
    p.MountedPetId = pet.Id
    return "OK"
end

function PetService.dismountPet(p, mount)
    if p.CarriedEggId then return "CARRYING" end
    if not mount then return "NOT_MOUNTED" end
    p.Training = nil
    p.MountedPetId = nil
    return "OK"
end

function PetService.holdPet(world, id, p, t, pos, now, petId)
    if p.CarriedEggId then return "CARRYING" end
    local pet = Pets.find(p, petId)
    if not pet then return "NO_PET" end
    if p.HeldPetId == pet.Id then return "UNCHANGED" end
    if pet.InPen then
        if not world:insidePen(id, pos) then return "TOO_FAR" end
        PetService.place(world, p, t, pet, false, now, nil)
    end
    p.Training, p.MountedPetId = nil, nil
    p.HeldPetId = pet.Id
    return "OK"
end

function PetService.placeHeld(world, id, p, t, pos, now, x10, z10)
    local pet = Pets.find(p, p.HeldPetId)
    if not pet then return "NOT_HOLDING" end
    if not world:insidePen(id, pos) then return "NOT_IN_PEN" end
    -- x10, z10: clicked ground point in tenths of a stud. Checked like any other position.
    local spot = x10 and z10 and Vector3.new(x10 / 10, pos.Y, z10 / 10) or pos
    if not world:insidePen(id, spot) then return "NOT_IN_PEN" end
    local count = 0
    for _, other in p.Pets do if other.InPen then count += 1 end end
    if count >= Config.PenCapacity then return "PEN_FULL" end
    PetService.place(world, p, t, pet, true, now, spot)
    p.HeldPetId = nil
    return "OK"
end

function PetService.stowPet(p)
    if not p.HeldPetId then return "NOT_HOLDING" end
    p.HeldPetId = nil
    return "OK"
end

function PetService.feedPet(p, t, now, petId)
    local pet = Pets.find(p, petId)
    if not pet then return "NO_PET" end
    if p.Food < 1 then return "NO_FOOD" end
    if now < t.feed then return "COOLDOWN" end
    t.feed = now + Config.FeedDelay
    p.Food -= 1
    Pets.improve(pet, 25, false)
    pet.HP = math.min(pet.MaxHP, pet.HP + 35)
    t.recover[pet.Id] = nil
    return "OK"
end

function PetService.trainPet(world, p, t, mount, pos, now, petId)
    local pet = Pets.find(p, petId)
    if not pet then return "NO_PET" end
    if p.CarriedEggId then return "CARRYING" end
    if pet.HP <= 0 or pet.InPen then return "PET_BUSY" end
    if not mount or mount.Id ~= pet.Id then return "NOT_MOUNTED" end
    if p.Training then
        p.Training = nil
    else
        if now < t.train then return "COOLDOWN" end
        if not near(pos, p.Nest.DummyPosition, Config.DummyRange) then return "TOO_FAR" end
        t.train = now + Config.TrainDelay
        local target = p.Nest.DummyPosition
        local outward = world.pens[t.slot].Outward or -Vector3.xAxis
        p.Training = {
            Started = now, Manual = true, Interval = Config.StrikeInterval, Gain = p.DummyGain,
            Target = target, Spot = target + outward * (reach[pet.Species] or 5),
        }
    end
    return "OK"
end

function PetService.setPetInPen(world, p, t, now, petId, placed)
    local pet = Pets.find(p, petId)
    if not pet then return "NO_PET" end
    if pet.Id == p.MountedPetId then return "PET_BUSY" end
    if pet.InPen == placed then return "UNCHANGED" end
    if placed then
        local count = 0
        for _, other in p.Pets do if other.InPen then count += 1 end end
        if count >= Config.PenCapacity then return "PEN_FULL" end
    end
    PetService.place(world, p, t, pet, placed, now, nil)
    if p.HeldPetId == pet.Id then p.HeldPetId = nil end
    return "OK"
end

return table.freeze(PetService)
