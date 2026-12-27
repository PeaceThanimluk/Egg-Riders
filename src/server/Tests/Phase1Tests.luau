-- Run on the Server during Studio Play. No real players or data stores required.
local core = script.Parent.Parent
local Game = require(core.Services.Phase1)
local Guard = require(core.Network.Guard)
local Config = require(core.Data.Phase1Config)
local V = Vector3.new

-- Mechanics are tested on a fixed tuning, so balancing the game never breaks them.
local function fixture()
    return { rules = {
        Stages = {
            { HP = 300, Hit = 10, StrikeDelay = 1.7, XP = 40, Food = 1 },
            { HP = 1200, Hit = 22, StrikeDelay = 1.5, XP = 120, Food = 3 },
        },
        RespawnSeconds = 12, IdleEggSeconds = 90, StrikeHalt = 2.2, HitHalt = 2.5, BossPace = 5,
        ForestChase = { Enter = 48, Leave = 56, Limit = 30, Speed = 10.5, Stop = 8, Replan = 0.3 },
        Golem = {
            FirstDelay = 1.5, Rest = 2.5, Recovery = 0.9, Height = 14,
            Slam = { Windup = 3, Flight = 0, Radius = 18, Damage = 20, Stun = 1.25 },
            Boulder = { Windup = 1.6, Flight = 0.85, Radius = 8, Damage = 16 },
        },
    } }
end

local function setup(weightDraw, options)
    local pens, positions = {}, {}
    for i = 1,7 do
        pens[i] = { Id = string.format("Pen_%02d",i), Position = V(i*40,0,120) }
    end
    local w = Game.new(pens, V(0,0,0), function(limit) return limit end, weightDraw or function() return .8 end, options or fixture())
    local function at(id) return positions[id] end
    local function cmd(id, time, action, ...)
        return w:command(id, action, time, at, ...)
    end
    for id = 1,7 do
        w:join(id,0)
        positions[id] = V(0,0,0)
        assert(cmd(id,0,"MountPet","pet_1") == "OK")
    end
    return w, positions, cmd
end
local function won()
    local w, pos, cmd = setup()
    for j = 1,15 do assert(cmd(1,j,"AttackBoss",1,1) == "OK") end
    assert(w.stages[1].boss.HP == 0 and w.stages[1].boss.CageOpen)
    pos[1], pos[2] = w.stages[1].egg.Position, w.stages[1].egg.Position
    return w,pos,cmd
end
local cases = {}
local Pets = require(core.Services.Pets)
function cases.weightLifecycle()
    local count=0
    local w,pos,cmd=setup(function() count+=1 return count==1 and .125 or .5 end)
    local egg=w.stages[1].egg
    assert(egg.WeightKg==8 and count==1)
    for i=1,15 do assert(cmd(1,i,"AttackBoss",1,1)=="OK") end
    pos[1],pos[2]=egg.Position,egg.Position
    assert(cmd(1,16,"PickUpEgg",egg.Id)=="OK")
    assert(cmd(2,17,"AttackCarrier",1,egg.Id)=="OK")
    assert(egg.WeightKg==8 and egg.Status=="Dropped")
    assert(cmd(2,18,"PickUpEgg",egg.Id)=="OK")
    local p=w.players[2]
    pos[2]=p.Nest.Position
    assert(cmd(2,19,"PlaceEgg",egg.Id)=="OK")
    assert(p.Nest.Eggs[1].WeightKg==8)
    w:advance(35)
    assert(w.stages[1].egg.WeightKg==2 and count==2)
    assert(cmd(2,35,"HatchEgg",egg.Id)=="OK")
    local a=p.Pets[2]
    assert(a.WeightKg==8 and a.Speed==41 and a.MaxHP==254 and a.HP==254)
    assert(a.Damage==58 and a.IncomePerSecond==18)
    assert(cmd(2,36,"SetPetInPen",a.Id,true)=="OK")
    w:advance(38)
    assert(p.Coins==36)
end
function cases.weightBonuses()
    local Weight=require(game.ReplicatedStorage.Shared.EggWeight)
    local prev=0
    for _,kg in {1,2,4,10,100,1000000,1000000000} do
        local size=Weight.scale(kg,V(3.565,4.75,3.565))
        assert(size>prev and size*4.75<=Weight.MaxHeight)
        prev=size
    end
    local a=Pets.add({Pets={}},1,4102,1,0,4)
    assert(a.Speed==32 and a.Damage==29 and a.IncomePerSecond==6 and a.MaxHP==143)
    assert(Pets.price(a)==a.SellPrice)
    Pets.improve(a,10,true)
    assert(a.Damage==30 and a.MaxHP==148 and a.WeightKg==4 and a.Speed==32)
    local b=Pets.add({Pets={}},100,1000000,2,0,1)
    assert(b.Speed==41 and b.MaxHP==175 and b.Damage==40 and b.IncomePerSecond==12)
end
function cases.indexClaims()
    local w,pos,cmd=setup()
    local p=w.players[1]
    assert(#p.PetIndex==14 and p.PetIndex[1].Unlocked)
    assert(cmd(1,1,"ClaimIndex","Phoenix")=="INDEX_LOCKED")
    assert(cmd(1,1,"ClaimIndex","Unknown")=="BAD_REQUEST")
    local before=w.revision
    local code,c,f=cmd(1,1,"ClaimIndex","Fennec")
    assert(code=="OK" and c==25 and f==1 and p.Coins==25 and p.Food==1)
    assert(not w:needsSnapshot(2,before))
    assert(cmd(1,2,"ClaimIndex","Fennec")=="ALREADY_CLAIMED")
    assert(cmd(1,2,"ClaimIndex","All")=="ALREADY_CLAIMED")
    assert(w.players[2].Coins==0 and not w.players[2].PetIndex[1].Claimed)
    local g=Guard.new()
    assert(g:check(1,0,"ClaimIndex","a","All",999)=="BAD_REQUEST")
    assert(g:check(1,0,"ClaimIndex","b","All")=="OK")
end
function cases.indexSaleDuplicate()
    local w,pos,cmd=setup()
    local p=w.players[1]
    local a=Pets.add(p,1,1000000,1)
    assert(cmd(1,1,"SellPet",a.Id)=="OK")
    assert(cmd(1,2,"ClaimIndex","Puppy")=="OK")
    Pets.add(p,1,1,1)
    assert(cmd(1,3,"ClaimIndex","Puppy")=="ALREADY_CLAIMED")
    Pets.add(p,200,1000000,1)
    local code,c,f=cmd(1,4,"ClaimIndex","All")
    assert(code=="OK" and c==625 and f==11)
    assert(cmd(1,5,"ClaimIndex","Phoenix")=="ALREADY_CLAIMED")
    assert(p.Coins==795 and p.Food==12)
end
function cases.sellOnce()
    local w,pos,cmd=setup()
    local p=w.players[1]
    assert(p.Pets[1].SellPrice==0 and cmd(1,0,"SellPet","pet_1")=="PET_PROTECTED")
    local a=Pets.add(p,1,1000000,1)
    local b=Pets.add(p,200,1000000,1)
    assert(a.SellPrice==120 and b.SellPrice==720)
    assert(cmd(2,1,"SellPet",a.Id)=="NO_PET")
    local rev=w.revision
    local code,gain=cmd(1,1,"SellPet",a.Id)
    assert(code=="OK" and gain==120 and p.Coins==120 and #p.Pets==2)
    assert(w:needsSnapshot(1,rev) and not w:needsSnapshot(2,rev))
    local nextPet=Pets.add(p,166,1000000,1)
    assert(nextPet.Id~=a.Id and nextPet.Id~=b.Id)
    assert(cmd(1,2,"SellPet",a.Id)=="NO_PET" and p.Coins==120)
    assert(Pets.find(p,b.Id)==b and w.players[2].Coins==0)
end
function cases.sellBusy()
    local w,pos,cmd=setup()
    local p=w.players[1]
    local pet=Pets.add(p,111,1000000,1)
    pos[1]=p.Nest.Position
    assert(cmd(1,1,"MountPet",pet.Id)=="OK")
    assert(cmd(1,1,"SellPet",pet.Id)=="PET_BUSY")
    assert(cmd(1,2,"HoldPet",pet.Id)=="OK")
    assert(cmd(1,2,"SellPet",pet.Id)=="PET_BUSY")
    assert(cmd(1,3,"PlaceHeld")=="OK")
    assert(cmd(1,3,"SellPet",pet.Id)=="PET_BUSY" and p.Coins==0)
    assert(cmd(1,5,"SetPetInPen",pet.Id,false)=="OK")
    assert(cmd(1,5,"SellPet",pet.Id)=="OK")
    w:advance(10)
    assert(p.Coins==186)
end
function cases.sellBonusAndGuard()
    local w,pos,cmd=setup()
    local p=w.players[1]
    local pet=Pets.add(p,100,4102,2)
    assert(pet.Mutation=="Silver" and pet.SellPrice==1440)
    Pets.improve(pet,50,true)
    assert(pet.SellPrice==1455)
    local guard=Guard.new()
    assert(guard:check(1,1,"SellPet","r",pet.Id,9000)=="BAD_REQUEST")
    assert(guard:check(1,1,"SellPet","s",pet.Id)=="OK")
    assert(guard:check(1,1,"SellPet","s",pet.Id)=="DUPLICATE")
    assert(cmd(1,2,"SellPet",pet.Id)=="OK" and p.Coins==1455)
end
function cases.saleDuringBoss()
    local w,pos,cmd=setup()
    local p=w.players[1]
    local pet=Pets.add(p,199,1000000,1)
    pet.HP=1
    assert(cmd(1,1,"MountPet",pet.Id)=="OK")
    assert(cmd(1,1,"AttackBoss",1,1)=="OK" and p.MountedPetId==pet.Id)
    w:stepBoss(w.stages[1],1.1,{[1]=pos[1]})
    w:stepBoss(w.stages[1],1.7,{[1]=pos[1]})
    assert(not p.MountedPetId and pet.HP==0 and w:snapshot(2,1.7).Riders[1].FaintAt==1.7)
    assert(cmd(1,2,"SellPet",pet.Id)=="OK")
    local fresh=Pets.add(p,1,1000000,1)
    w.players[2].Pets[1].Damage=999
    assert(cmd(2,3,"AttackBoss",1,1)=="OK")
    w:advance(12)
    assert(p.Food==1 and fresh.XP==0 and p.Coins==720)
end
function cases.trainingLoop()
    local w,pos,cmd = setup()
    local p = w.players[1]
    local a = p.Pets[1]
    assert(cmd(1,0,"DismountPet")=="OK")
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,1,"TrainPet",a.Id)=="NOT_MOUNTED")
    assert(cmd(1,1,"TrainManual",a.Id)=="NOT_MOUNTED")
    assert(cmd(1,1,"MountPet",a.Id)=="OK")
    assert(cmd(1,1,"TrainPet",a.Id)=="OK" and p.Training.Manual)
    local s = p.Training
    pos[1] = s.Spot
    w:stepTraining(1,1.2,s.Spot)
    assert(a.XP==0 and cmd(1,1.2,"AttackBoss",1,1)=="TRAINING_ACTIVE")
    for i=1,10 do
        local now = 1+i*s.Interval+.01
        assert(cmd(1,now,"StrikeDummy")=="OK")
        assert(cmd(1,now,"StrikeDummy")=="COOLDOWN")
        assert(a.TrainingHits==i)
    end
    assert(a.Level==2 and a.XP==0 and a.NextXP==70 and a.Training==2)
    assert(cmd(1,10,"TrainPet",a.Id)=="OK" and not p.Training)
    w:stepTraining(1,11,s.Spot)
    assert(a.TrainingHits==10 and cmd(1,11,"TrainPet",a.Id)=="OK")
    w:stepTraining(1,12,s.Spot+V(3,0,0))
    assert(not p.Training and a.TrainingHits==10)
    assert(cmd(1,13,"TrainPet",a.Id)=="OK")
    w:resetRider(1,pos[1],14)
    assert(not p.Training and not p.MountedPetId)
    assert(cmd(1,15,"SetPetInPen",a.Id,true)=="OK")
    assert(cmd(1,16,"TrainPet",a.Id)=="PET_BUSY")
end

function cases.hatchOdds()
    local Pets=require(core.Services.Pets)
    local function roll(a,b) return Pets.add({Pets={}},a,b) end
    assert(not roll().Odds and not roll().Mutation)
    assert(Pets.ticketCount(1)==200 and Pets.ticketCount(2)==100)
    local counts = {}
    for i=1,200 do
        local p=roll(i,44102)
        assert(not p.Mutation and p.OriginStage==1)
        counts[p.Species]=(counts[p.Species] or 0)+1
    end
    for name,expected in {Puppy=55,Cat=55,Bunny=28,Fox=28,Wolf=12,Bear=12,GoldenLion=4,FrostWolf=4,BabyDragon=1,Phoenix=1} do
        assert(counts[name]==expected,name)
    end
    assert(roll(199,44101).Odds==5000 and roll(199,4102).Mutation=="Silver")
    assert(roll(199,4101).Mutation=="Gold" and roll(199,102).Odds==50000)
    assert(roll(200,101).Mutation=="Diamond" and roll(200,2).Odds==2000000)
    assert(roll(200,1).Mutation=="Rainbow" and roll(200,1).Odds==200000000)
end

function cases.forestIncome()
    local w,pos,cmd=won()
    local p=w.players[1]
    local id=w.stages[1].egg.Id
    assert(cmd(1,16,"PickUpEgg",id)=="OK")
    pos[1]=p.Nest.Position
    assert(cmd(1,17,"PlaceEgg",id)=="OK")
    w:advance(32)
    assert(cmd(1,32,"HatchEgg",id)=="OK")
    local pet=p.Pets[2]
    assert(pet.Species=="Phoenix" and pet.IncomePerSecond==12 and not pet.InPen)
    assert(cmd(1,32.75,"SetPetInPen",pet.Id,true)=="OK")
    assert(cmd(1,32.8,"SetPetInPen",pet.Id,true)=="UNCHANGED")
    w:advance(33)
    assert(p.Coins==0 and w.players[2].Coins==0)
    w:advance(35.75)
    assert(p.Coins==36 and w:snapshot(2,35.75).Riders[1].PenIncome[1]==12)
    assert(cmd(1,36,"SetPetInPen",pet.Id,false)=="OK")
    w:advance(40)
    assert(p.Coins==36)
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,41,"TrainManual",pet.Id)=="NOT_MOUNTED")
end

function cases.manualTraining()
    local w,pos,cmd=setup()
    local p=w.players[1]
    assert(cmd(1,1,"TrainManual","pet_1")=="TOO_FAR")
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,2,"TrainManual","pet_1")=="OK")
    pos[1]=p.Training.Spot
    w:stepTraining(1,4,pos[1])
    assert(p.Pets[1].XP==0 and cmd(1,4,"StrikeDummy")=="OK")
    assert(cmd(1,4.1,"StrikeDummy")=="COOLDOWN")
    assert(cmd(1,4.2,"BoostTraining")=="BAD_REQUEST" and cmd(1,4.6,"StrikeDummy")=="OK")
    assert(p.Pets[1].XP==10 and cmd(1,5,"TrainPet","pet_1")=="OK")
    assert(cmd(1,6,"StrikeDummy")=="NOT_TRAINING")
end

function cases.upgradePriceProgression()
    local function check(action, costKey, levelKey, price, maxLevel)
        local w, _, cmd = setup()
        local p = w.players[1]
        for level = 1, maxLevel - 1 do
            assert(p[costKey] == price and p.Nest[levelKey] == level)
            p.Coins = price - 1
            assert(cmd(1,level,action,level) == "NO_COINS")
            assert(p.Coins == price - 1 and p.Nest[levelKey] == level)
            p.Coins = price
            assert(cmd(1,level,action,level) == "OK")
            assert(p.Coins == 0 and p.Nest[levelKey] == level + 1)
            price *= 2
        end
        assert(p[costKey] == nil and cmd(1,maxLevel,action,maxLevel) == "MAX_LEVEL")
    end
    check("UpgradeHouse", "HouseCost", "Capacity", 400, 4)
    check("UpgradeDummy", "DummyCost", "DummyLevel", 200, 5)
end

function cases.upgradeDummy()
    local w,pos,cmd=setup()
    local p=w.players[1]
    assert(cmd(1,0,"UpgradeHouse",1)=="NO_COINS")
    p.Coins=10000
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,0,"TrainPet","pet_1")=="OK")
    assert(cmd(1,0,"UpgradeDummy",1)=="OK" and p.Coins==9800)
    assert(cmd(1,0,"UpgradeDummy",1)=="UNCHANGED" and p.Coins==9800)
    pos[1]=p.Training.Spot
    assert(cmd(1,.9,"StrikeDummy")=="OK")
    assert(p.Pets[1].XP==8)
    assert(cmd(1,10.25,"StrikeDummy")=="OK")
    assert(p.Pets[1].XP==16)
    for i=2,4 do assert(cmd(1,31,"UpgradeDummy",i)=="OK") end
    assert(p.DummyGain==26 and not p.NextGain and cmd(1,32,"UpgradeDummy",5)=="MAX_LEVEL")
end

function cases.penBoundaryAndSlots()
    local w,pos,cmd=won()
    local p=w.players[1]
    p.Coins=2800
    local pen=w.pens[1]
    pen.Bounds=CFrame.new(pen.Position)*CFrame.Angles(0,.77,0)
    pen.Size=V(86,5,74)
    assert(cmd(1,16,"UpgradeHouse",1)=="OK" and p.Coins==2400)
    assert(cmd(1,16,"UpgradeHouse",1)=="UNCHANGED" and p.Coins==2400)
    local first=w.stages[1].egg.Id
    assert(cmd(1,16,"PickUpEgg",first)=="OK")
    assert(cmd(1,16,"TrainPet","pet_1")=="CARRYING")
    assert(w:deposit(1,17,pen.Bounds:PointToWorldSpace(V(0,0,39)),first)=="TOO_FAR")
    assert(w:deposit(1,18,pen.Bounds:PointToWorldSpace(V(0,0,35)),first)=="OK")
    assert(w:deposit(1,18,pen.Position,first)=="NOT_CARRIER")
    w:advance(34)
    assert(p.Nest.Eggs[1].Ready and #p.Pets==1)
    w:reward(w.stages[1],34)
    local second=w.stages[1].egg.Id
    pos[1]=w.stages[1].egg.Position
    assert(cmd(1,35,"PickUpEgg",second)=="OK")
    assert(w:deposit(1,36,pen.Position,second)=="OK" and #p.Nest.Eggs==2)
    w:advance(48)
    w:reward(w.stages[1],48)
    assert(cmd(1,48,"PickUpEgg",w.stages[1].egg.Id)=="NEST_BUSY")
    assert(cmd(1,49,"HatchEgg",first)=="OK" and p.Nest.EggId==second)
    assert(cmd(1,49,"HatchEgg",second)=="INCUBATING")
    w:advance(52)
    assert(cmd(1,52,"HatchEgg",second)=="OK" and #p.Pets==3)
    assert(cmd(1,52,"UpgradeHouse",2)=="OK" and cmd(1,52,"UpgradeHouse",3)=="OK")
    assert(p.Nest.Capacity==4 and cmd(1,52,"UpgradeHouse",4)=="MAX_LEVEL")
end

function cases.developerPen()
    for _,id in {394135916,2417311913,888485988} do
        local w=Game.new({{Id="Test",Position=V(0,0,0)}},V(0,0,0),function() return 1 end)
        local p=w:join(id,0)
        assert(#p.Pets==5 and #w:join(id,1).Pets==5 and p.Pets[2].Mutation=="Rainbow")
        local function at() return V(0,0,0) end
        for i=2,5 do assert(w:command(id,"SetPetInPen",1,at,"pet_"..i,true)=="OK") end
        assert(w:command(id,"SetPetInPen",1,at,"pet_1",true)=="PEN_FULL")
        w:advance(3)
        assert(p.Coins==2*(80+40+12+4))
        assert(w:command(id,"SetPetInPen",3,at,"pet_2",false)=="OK")
        w:advance(4)
        assert(p.Coins==328)
    end
end

function cases.sevenPens()
    local w = setup()
    local seen = {}
    for i = 1,7 do
        local p = w:join(i,1)
        assert(not seen[p.PenId] and #p.Pets == 1 and p.Pets[1].OriginStage == 0)
        seen[p.PenId] = true
    end
    local p,err = w:join(8,1)
    assert(not p and err == "FULL")
    w:leave(4,nil,2)
    assert(w:join(8,2).PenId == "Pen_04")
end
function cases.thresholdAndOverkill()
    local w, _, cmd = setup()
    -- Fixture only: 29, 30 and 241 actual HP out of 300.
    for id,damage in {29,30,999} do
        w.players[id].Pets[1].Damage = damage
        assert(cmd(id,1,"AttackBoss",1,1) == "OK")
    end
    assert(w.players[1].Food == 0 and w.players[1].Pets[1].XP > 0)
    assert(w.players[2].Food == 1 and w.players[2].BossDamagePercent[1] == 10)
    assert(w.players[3].BossDamage[1] == 241 and w.players[3].Food == 1)
    assert(w.players[4].Food == 0 and w.players[4].Pets[1].XP == 0)
    assert(cmd(3,2,"AttackBoss",1,1) == "BOSS_INACTIVE" and w.players[3].Food == 1)
end
function cases.oneEggAndPvP()
    local w,pos,cmd = won()
    local id = w.stages[1].egg.Id
    assert(cmd(1,16,"PickUpEgg",id) == "OK")
    assert(cmd(2,16,"PickUpEgg",id) == "EGG_UNAVAILABLE")
    assert(cmd(1,16,"DismountPet") == "CARRYING")
    assert(cmd(1,16,"AttackCarrier",1,id) == "BAD_TARGET")
    pos[2] = V(90,0,0)
    assert(cmd(2,16,"AttackCarrier",1,id) == "TOO_FAR")
    pos[2] = pos[1]
    assert(cmd(2,17,"AttackCarrier",1,id) == "OK")
    assert(not w.players[1].CarriedEggId and w.stages[1].egg.Status == "Dropped")
    assert(cmd(2,17,"PickUpEgg",id) == "COOLDOWN")
    assert(cmd(2,18,"PickUpEgg",id) == "OK")
    pos[2] = w.players[1].Nest.Position
    assert(cmd(2,19,"PlaceEgg",id) == "TOO_FAR")
    pos[2] = w.players[2].Nest.Position
    assert(cmd(2,20,"PlaceEgg",id) == "OK")
    assert(cmd(2,20,"PlaceEgg",id) == "NOT_CARRIER")
    assert(not w.stages[1].egg and not w.players[2].CarriedEggId)
    w:advance(32)
    assert(w.stages[1].boss.Round == 2 and w.stages[1].egg.Id ~= id and w.stages[1].egg.Status == "Locked")
    assert(cmd(1,33,"AttackBoss",1,1) == "BOSS_INACTIVE")
    assert(#w.players[2].Pets == 1)
    assert(cmd(2,34,"HatchEgg",id)=="INCUBATING")
    w:advance(35)
    assert(cmd(1,35,"HatchEgg",id)=="EGG_UNAVAILABLE")
    assert(cmd(2,35,"HatchEgg",id)=="OK")
    assert(cmd(2,35,"HatchEgg",id)=="EGG_UNAVAILABLE")
    w:advance(36)
    assert(#w.players[2].Pets == 2 and w.players[2].Pets[2].Species == "Phoenix")
    assert(w.players[2].Nest.Status == "Empty")
end
function cases.disconnectAndExpire()
    local w,pos,cmd = won()
    assert(cmd(1,16,"PickUpEgg",w.stages[1].egg.Id) == "OK")
    w:leave(1,pos[1],17)
    assert(w.stages[1].egg.Status == "Dropped" and not w.stages[1].egg.CarrierUserId)
    assert(cmd(2,18,"PickUpEgg",w.stages[1].egg.Id) == "OK")
    local id = w.players[2].CarriedEggId
    w:advance(18+Config.CarrySeconds)
    assert(not w.players[2].CarriedEggId and not w.eggs[id])
    assert(w.stages[1].boss.Round == 2)
end
function cases.progressAndIncome()
    local w,pos,cmd = won()
    local p = w.players[1]
    assert(cmd(1,16,"FeedPet","pet_1") == "OK")
    assert(cmd(1,17,"FeedPet","pet_1") == "NO_FOOD")
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,18,"TrainPet","pet_1") == "OK")
    pos[1] = p.Training.Spot
    assert(p.Pets[1].Damage == 22 and p.Pets[1].MaxHP == 110 and p.Pets[1].Level == 2)
    assert(cmd(1,18.9,"StrikeDummy")=="OK")
    assert(p.Pets[1].XP == 20 and p.Pets[1].TrainingHits == 1)
    assert(cmd(1,19,"SetPetInPen","pet_1",true) == "PET_BUSY")
    assert(cmd(1,19,"DismountPet") == "OK")
    assert(cmd(1,20,"SetPetInPen","pet_1",true) == "OK")
    assert(cmd(1,20,"MountPet","pet_1") == "PET_BUSY")
    w:advance(25)
    assert(p.Coins == 5)
    assert(cmd(1,25,"SetPetInPen","pet_1",false) == "OK")
    w:advance(30)
    assert(p.Coins == 5)
end
function cases.rangeAndLock()
    local w,pos,cmd = setup()
    assert(cmd(1,0,"PickUpEgg",w.stages[1].egg.Id) == "EGG_UNAVAILABLE")
    pos[1] = V(0,0,200)
    assert(cmd(1,1,"AttackBoss",1,1) == "TOO_FAR")
    pos[1] = V(0,0,0)
    assert(cmd(1,2,"AttackBoss",1,1) == "OK")
    assert(cmd(1,2,"AttackBoss",1,1) == "COOLDOWN")
    assert(w.stages[1].boss.HP == 280)
    local snap = w:snapshot(1,2)
    assert(#snap.Riders == 7 and not snap.Riders[2].Pets and not snap.Riders[2].Coins)
end
function cases.guard()
    local g = Guard.new()
    assert(g:check(1,0,"MountPet","M","pet_1") == "OK")
    assert(g:check(1,0,"MountPet","M","pet_1") == "DUPLICATE")
    assert(g:check(2,0,"MountPet","M","pet_1") == "OK")
    assert(g:check(1,0,"SetPetInPen","p","pet_1",1) == "BAD_REQUEST")
    assert(g:check(1,0,"AttackBoss","n",1,0/0) == "BAD_REQUEST")
    assert(g:check(1,0,"AttackBoss","b",1,1,500) == "BAD_REQUEST")
    assert(g:check(1,0,"FeedPet","d",{}) == "BAD_REQUEST")
    for j=1,12 do assert(g:check(3,0,"DismountPet","r"..j) == "OK") end
    assert(g:check(3,0,"DismountPet","blocked") == "RATE_LIMIT")
    assert(g:check(3,1,"DismountPet","new") == "OK")
end
function cases.leaveOnCarryDeadline()
    for _, mode in {"leave", "death", "late"} do
        local w,pos,cmd = won()
        local eggId = w.stages[1].egg.Id
        assert(cmd(1,16,"PickUpEgg",eggId) == "OK")
        local deadline = 16 + Config.CarrySeconds
        if mode == "leave" then
            w:leave(1,pos[1],deadline)
        elseif mode == "death" then
            w:resetRider(1,pos[1],deadline)
            assert(not w.players[1].CarriedEggId)
        else
            w:advance(deadline + 1)
        end
        assert(not w.eggs[eggId] and not w.stages[1].boss.CageOpen, mode)
        assert(cmd(2,deadline+2,"PickUpEgg",eggId) == "EGG_UNAVAILABLE")
        w:advance(deadline + 2)
        assert(w.stages[1].boss.Round == 2 and w.stages[1].egg.Id ~= eggId)
    end
end

function cases.dropJustBeforeDeadline()
    local w,pos,cmd = won()
    local eggId = w.stages[1].egg.Id
    assert(cmd(1,16,"PickUpEgg",eggId) == "OK")
    local stamp = 16 + Config.CarrySeconds - 0.01
    w:resetRider(1,pos[1],stamp)
    w:leave(1,pos[1],stamp+0.01)
    w:advance(stamp+0.02)
    assert(w.eggs[eggId].egg.Status == "Dropped" and w.eggs[eggId].expiry == stamp + 90)
    assert(cmd(2,stamp+Config.DropDelay,"PickUpEgg",eggId) == "OK")
end

function cases.privateAndPublicUpdates()
    local w,pos,cmd = won()
    local function recipients(since)
        local list = {}
        for i = 1,7 do
            if w:needsSnapshot(i,since) then table.insert(list,i) end
        end
        return table.concat(list,",")
    end
    local rev = w.revision
    assert(recipients(rev) == "")
    assert(cmd(1,16,"FeedPet","pet_1") == "OK")
    assert(recipients(rev) == "1")
    pos[2] = w.players[2].Nest.DummyPosition
    assert(cmd(2,16,"TrainPet","pet_1") == "OK")
    assert(recipients(rev) == "1,2,3,4,5,6,7")
    rev = w.revision
    pos[2]=w.players[2].Training.Spot
    assert(cmd(2,16.9,"StrikeDummy")=="OK")
    assert(w:snapshot(1,16.9).Riders[2].BiteAt==16.9)
    assert(recipients(rev) == "1,2,3,4,5,6,7")
    assert(cmd(2,17,"DismountPet") == "OK")
    assert(cmd(2,17,"SetPetInPen","pet_1",true) == "OK")
    assert(recipients(rev) == "1,2,3,4,5,6,7")
    rev = w.revision
    w:advance(18)
    assert(w.players[2].Coins == 1 and recipients(rev) == "2")
    rev = w.revision
    assert(cmd(1,18,"PickUpEgg",w.stages[1].egg.Id) == "OK")
    w:advance(19)
    assert(recipients(rev) == "1,2,3,4,5,6,7")
    assert(w:snapshot(2,19).Eggs[1].CarrierUserId == 1)
end

function cases.sevenRidersOneHatch()
    local w,pos,cmd = setup()
    for cycle = 1,2 do
        for id = 1,7 do assert(cmd(id,cycle,"AttackBoss",1,1) == "OK") end
    end
    assert(cmd(7,3,"AttackBoss",1,1) == "OK")
    local eggId = w.stages[1].egg.Id
    for i = 1,7 do
        assert(w.players[i].Food == 1 and w.players[i].Pets[1].XP == 40)
        pos[i] = w.stages[1].egg.Position
    end
    for id = 1,7 do
        assert(cmd(id,4,"PickUpEgg",eggId) == (id == 1 and "OK" or "EGG_UNAVAILABLE"))
    end
    for id = 2,7 do
        assert(cmd(id,5,"AttackCarrier",1,eggId) == (id == 2 and "OK" or "BAD_TARGET"))
    end
    for id = 7,1,-1 do
        assert(cmd(id,6,"PickUpEgg",eggId) == (id == 7 and "OK" or "EGG_UNAVAILABLE"))
    end
    pos[7] = w.players[7].Nest.Position
    assert(cmd(7,7,"PlaceEgg",eggId) == "OK")
    w:advance(7+Config.RespawnSeconds)
    local beforeHatch = w.revision
    w:advance(7+Config.HatchSeconds)
    assert(w.players[7].Nest.Eggs[1].Ready)
    assert(cmd(7,7+Config.HatchSeconds,"HatchEgg",eggId)=="OK")
    w:advance(8+Config.HatchSeconds)
    for id = 1,7 do
        assert(w:needsSnapshot(id,beforeHatch))
        assert(not w.players[id].CarriedEggId and w.players[id].Nest.Status == "Empty")
        assert(#w.players[id].Pets == (id == 7 and 2 or 1))
    end
    assert(w.stages[1].boss.Round == 2 and w.stages[1].egg.Status == "Locked")
end

function cases.autoTraining()
    local w,pos,cmd=setup()
    local p=w.players[1]
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,1,"TrainPet","pet_1")=="OK")
    pos[1]=p.Training.Spot
    w:stepTraining(1,1.2,pos[1],"auto")
    assert(p.Pets[1].TrainingHits==nil)
    for i=0,39 do w:stepTraining(1,1.5+i*.1,pos[1],"auto") end
    assert(p.Pets[1].TrainingHits==5 and p.Training)
    assert(cmd(1,5.4,"StrikeDummy")=="OK" or cmd(1,5.9,"StrikeDummy")=="OK")
end

function cases.golemSlamAndThrow()
    local w,pos,cmd = setup()
    local st, p = w.stages[1], w.players[1]
    local spots = {[1]=pos[1], [2]=V(12,3,6)}
    w:stepBoss(st,0,spots)
    assert(st.strike and not st.boss.Skill)
    w:stepBoss(st,.6,spots)
    w:stepBoss(st,1.5,spots)
    local slam = st.boss.Skill
    assert(slam and slam.Kind == "Slam" and slam.HitAt == 4.5)
    assert(w:snapshot(2,2).Bosses[1].Skill.Center == w:bossAt(st,2))
    spots[2] = slam.Center + V(slam.Radius+.1,3,0)
    w:stepBoss(st,4.49,spots)
    assert(not p.StunUntil and p.Pets[1].HP == 90)
    w:stepBoss(st,4.5,spots)
    w:stepBoss(st,4.6,spots)
    assert(p.Pets[1].HP == 70 and p.StunUntil == 5.75)
    assert(w.players[2].Pets[1].HP == 100 and not w.players[2].StunUntil)
    assert(cmd(1,5,"AttackBoss",1,1) == "STUNNED")
    assert(cmd(1,5.75,"AttackBoss",1,1) == "OK")
    w:stepBoss(st,7,spots)
    local rock = st.boss.Skill
    assert(rock.Kind == "Boulder" and rock.TargetId == 1 and rock.ReleaseAt < rock.HitAt)
    local landing = rock.Center
    spots[1], spots[2] = landing + V(rock.Radius+1,3,0), landing + V(0,3,0)
    w:stepBoss(st,rock.ReleaseAt,spots)
    assert(rock.Center == landing and w.players[2].Pets[1].HP == 100)
    w:stepBoss(st,rock.HitAt,spots)
    w:stepBoss(st,rock.HitAt+.2,spots)
    assert(p.Pets[1].HP == 70 and w.players[2].Pets[1].HP == 84)
    assert(not w.players[2].StunUntil)
end

function cases.golemCancelAndRespawn()
    local w,pos = setup()
    local st, hits = w.stages[1], 0
    w.players[1].MountedPetId = nil
    w.hitOnFoot = function(id, amount) assert(id == 1) hits += amount end
    local spots = {[1]=pos[1]}
    st.skillReady = 0
    w:stepBoss(st,1,spots)
    assert(st.boss.Skill.Kind == "Slam")
    w:reward(st,2)
    w:stepBoss(st,4,spots)
    assert(not st.boss.Skill and hits == 0)
    w:spawnBoss(st)
    assert(not st.skillReady and not st.nextSkill)
    w:stepBoss(st,5,spots)
    w:stepBoss(st,6.5,spots)
    w:stepBoss(st,9.5,spots)
    assert(hits == 20 and w.players[1].StunUntil > 9.5)
    w:resetRider(1,pos[1],9.6)
    assert(not w.players[1].StunUntil)
end

function cases.golemHitboxFollowsChase()
    local w,pos,cmd=setup()
    local st=w.stages[1]
    for id=2,7 do pos[id]=V(100,3,0) end
    pos[1]=V(42,3,0)
    local last=w:bossAt(st,0)
    for i=0,35 do
        local now=i/10
        w:stepBoss(st,now,pos)
        local at=w:bossAt(st,now)
        assert((at-last).Magnitude<=1.06 and at.Magnitude<=30.01)
        last=at
    end
    assert(last.X>28 and (last-pos[1]).Magnitude < Config.BossRange)
    pos[2]=st.center
    assert(cmd(2,3.5,"AttackBoss",1,1)=="TOO_FAR")
    assert(cmd(1,3.5,"AttackBoss",1,1)=="OK")
    assert(st.boss.HP==280 and w.timers[1].biteTarget==last)
    assert(w:snapshot(1,3.5).Bosses[1].Path.To==w:snapshot(2,3.5).Bosses[1].Path.To)
    assert(st.egg.Position==st.center+V(0,1,-9))
    w:stepBoss(st,3.6,pos)
    assert(st.boss.StrikeUserId==1)
    w:stepBoss(st,4.2,pos)
    assert(w.players[1].Pets[1].HP==90 and w.players[2].Pets[1].HP==100)
end

function cases.golemGoesAroundCage()
    local w,pos,cmd=setup()
    local st=w.stages[1]
    local spots={[1]=V(0,3,-42)}
    for i=0,60 do
        w:stepBoss(st,i/10,spots)
        assert((w:bossAt(st,i/10)-V(0,0,-9)).Magnitude>=Config.CageKeepOut-.01)
    end
    assert(w:bossAt(st,6).Z < -27)
    w:stepBoss(st,6.5,{})
    assert(not st.pursuit)
end

function cases.bossWalksAndStrikes()
    local seed=Random.new(7)
    local w=Game.new({{Id="Pen_01",Position=V(500,0,0)}},V(0,0,0),function(limit) return seed:NextInteger(1,limit) end,nil,fixture())
    local st=w.stages[1]
    local moved=0
    local last=w:bossAt(st,0)
    for i=1,1200 do
        local now=i*.1
        w:stepBoss(st,now,{})
        local at=w:bossAt(st,now)
        moved+=(at-last).Magnitude
        assert((at-last).Magnitude<1 and at.Magnitude<=Config.BossRoam+.01)
        assert((at-V(0,0,-9)).Magnitude>=Config.CageKeepOut-.01)
        last=at
    end
    assert(moved>60)
    local p=w:join(1,120)
    local function near() return w:bossAt(st,130)+V(5,0,0) end
    assert(w:command(1,"MountPet",121,near,"pet_1")=="OK")
    assert(w:command(1,"AttackBoss",130,near,1,1)=="OK" and p.Pets[1].HP==100)
    w:stepBoss(st,130.1,{near()})
    assert(st.boss.StrikeUserId==1 and p.Pets[1].HP==100)
    w:stepBoss(st,130.7,{near()+V(60,0,0)})
    assert(p.Pets[1].HP==100)
    w:stepBoss(st,132,{near()})
    w:stepBoss(st,132.6,{near()})
    assert(p.Pets[1].HP==90)
end

function cases.charmsAndLuck()
    local Charms=require(core.Services.Charms)
    local p={}
    Charms.setup(p)
    assert(p.Luck==0 and #p.Charms==5)
    Charms.drop(p,1,function() return 66 end)
    assert(not p.LastCharm)
    Charms.drop(p,1,function() return 1 end)
    assert(p.Luck==0 and p.LastCharm.Id==1 and p.LastCharm.Rarity=="Common" and p.Charms[1].Count==1)
    for _,tier in {5,3,3,2} do Charms.give(p,tier,2) end
    -- One charm at a time, only if owned.
    assert(p.Luck==0 and Charms.wear(p,4)=="NO_CHARM" and Charms.wear(p,9)=="NO_CHARM")
    assert(Charms.wear(p,3)=="OK" and p.Luck==20 and Charms.wear(p,5)=="OK" and p.Luck==60)
    assert(p.Charms[5].Worn==1 and p.Charms[3].Worn==0 and p.Charms[3].Count==2)
    assert(Charms.wear(p,0)=="OK" and p.Luck==0 and p.Charms[5].Worn==0)
    assert(Pets.ticketCount(1)==200 and Pets.ticketCount(1,0)==200)
    assert(Pets.ticketCount(1,100)==110*100+90*200)
    local pet=Pets.add({Pets={}},Pets.ticketCount(1,100),1000000,1,100)
    assert(pet.Species=="Phoenix" and pet.SpeciesOdds==200)
    assert(Pets.add({Pets={}},1,80000,1,100).Mutation=="Silver" and not Pets.add({Pets={}},1,80000,1).Mutation)
end

function cases.adminTools()
    local Admin=require(core.Services.Admin)
    local dev=2417311913
    local w=Game.new({{Id="Pen_01",Position=V(0,0,120)},{Id="Pen_02",Position=V(40,0,120)}},{V(0,0,0),V(0,0,-160)},function(limit) return limit end,nil,fixture())
    local p,guest=w:join(dev,0),w:join(5,0)
    local moved
    local function run(who,...) return Admin.run(w,who,10,function(spot) moved=spot return "OK" end,...) end
    -- Guests get nothing from any command.
    for _,op in {"coins","food","pet","egg","charm","house","dummy","stage","bosshp","bossrespawn","tp","reset","clearpets"} do
        assert(run(5,op,"add",1)=="NOT_ADMIN")
    end
    assert(guest.Coins==0 and not guest.IsAdmin and #guest.Pets==1 and w.stages[1].boss.HP==300)
    assert(p.IsAdmin and run(dev,"coins","add",5000)=="OK" and p.Coins==5000)
    assert(run(dev,"coins","add",-9000)=="OK" and p.Coins==0)
    local count=#p.Pets
    assert(run(dev,"pet","Phoenix",4)=="OK" and p.Pets[count+1].Mutation=="Rainbow" and p.Pets[count+1].Species=="Phoenix")
    assert(run(dev,"pet","FrostFang",0)=="OK" and p.Pets[count+2].OriginStage==2 and not p.Pets[count+2].Mutation)
    assert(run(dev,"pet","Nope",0)=="NO_PET" and run(dev,"pet","Fox",9)=="BAD_REQUEST")
    for _,entry in p.PetIndex do assert(run(dev,"pet",entry.Species,1)=="OK",entry.Species) end
    assert(run(dev,"petlevel",p.Pets[1].Id,10)=="OK" and p.Pets[1].Level==11)
    assert(run(dev,"house","-",4)=="OK" and p.Nest.Capacity==4 and not p.HouseCost)
    assert(run(dev,"dummy","-",99)=="OK" and p.Nest.DummyLevel==5 and p.DummyGain==26)
    for _=1,4 do assert(run(dev,"egg","-",2)=="OK") end
    assert(run(dev,"egg","-",1)=="NEST_BUSY")
    assert(w:command(dev,"HatchEgg",11,function() return V(0,0,0) end,p.Nest.Eggs[1].Id)=="OK")
    assert(run(dev,"charm","-",5)=="OK" and p.Luck==0)
    assert(w:command(dev,"EquipCharm",11,function() return V(0,0,0) end,5)=="OK" and p.Luck==60)
    assert(run(dev,"tp","boss2",0)=="STAGE_LOCKED" and run(dev,"stage","-",1)=="OK" and run(dev,"tp","boss2",0)=="OK" and moved.Z==-133)
    assert(run(dev,"bosshp","-",2)=="OK" and w.stages[2].boss.HP==1)
    assert(run(dev,"bossrespawn","-",2)=="OK" and w.stages[2].boss.HP==1200 and w.stages[2].boss.Round==2)
    assert(run(dev,"clearpets","-",0)=="OK")
    for _,pet in p.Pets do assert(pet.OriginStage==0) end
    assert(run(dev,"reset","-",0)=="OK" and p.StagesCleared==0 and p.Luck==0 and p.Nest.Capacity==1 and #p.Nest.Eggs==0)
    assert(run(dev,"nonsense","-",0)=="BAD_REQUEST")
end

function cases.stageTwoGate()
    local pens = {}
    for i = 1,7 do pens[i] = { Id = string.format("Pen_%02d",i), Position = V(i*40,0,120) } end
    local w = Game.new(pens, {V(0,0,0), V(0,0,-160)}, function(limit) return limit end, nil, fixture())
    local pos = {}
    local function cmd(id, time, action, ...) return w:command(id, action, time, function(k) return pos[k] end, ...) end
    for id = 1,2 do
        w:join(id,0)
        pos[id] = V(0,0,-160)
        assert(cmd(id,0,"MountPet","pet_1") == "OK")
    end
    assert(cmd(1,1,"AttackBoss",2,1) == "STAGE_LOCKED" and cmd(1,1,"AttackBoss",3,1) == "BAD_TARGET")
    pos[1] = V(0,0,0)
    for j = 1,15 do assert(cmd(1,j,"AttackBoss",1,1) == "OK") end
    assert(w.players[1].StagesCleared == 1 and w.players[2].StagesCleared == 0)
    assert(cmd(2,20,"AttackBoss",2,1) == "STAGE_LOCKED")
    pos[1] = V(0,0,-160)
    w.players[1].Pets[1].Damage = 1199
    assert(cmd(1,20,"AttackBoss",2,1) == "OK" and w.stages[2].boss.HP == 1)
    assert(cmd(1,21,"AttackBoss",2,1) == "OK" and w.stages[2].boss.CageOpen and w.players[1].StagesCleared == 2)
    assert(w.players[1].Food == 4 and w.stages[1].egg.Status == "Available")
    pos[1] = w.stages[2].egg.Position
    assert(cmd(1,22,"PickUpEgg","stage02_1") == "OK" and w.stages[1].egg.Status == "Available")
    assert(w:deposit(1,23,w.players[1].Nest.Position,"stage02_1") == "OK")
    assert(w.players[1].Nest.Eggs[1].Stage == 2)
    assert(w.stages[2].boss.RespawnAt == 33 and w.stages[1].boss.RespawnAt == 27)
    w:advance(23+Config.HatchSeconds)
    assert(cmd(1,23+Config.HatchSeconds,"HatchEgg","stage02_1") == "OK")
    local pet = w.players[1].Pets[2]
    assert(pet.Species == "FrostFang" and pet.Odds == 20 and pet.OriginStage == 2)
end

function cases.holdAndPlace()
    local w,pos,cmd = setup()
    local p = w.players[1]
    assert(cmd(1,1,"PlaceHeld") == "NOT_HOLDING")
    assert(cmd(1,1,"HoldPet","pet_9") == "NO_PET")
    assert(cmd(1,1,"HoldPet","pet_1") == "OK" and p.HeldPetId == "pet_1" and not p.MountedPetId)
    assert(cmd(1,1,"HoldPet","pet_1") == "UNCHANGED")
    assert(w:snapshot(2,1).Riders[1].HeldSpecies == "Fennec")
    assert(cmd(1,1,"PlaceHeld") == "NOT_IN_PEN")
    pos[1] = p.Nest.Position
    assert(cmd(1,2,"PlaceHeld",0,0) == "NOT_IN_PEN" and p.HeldPetId)
    assert(cmd(1,2,"PlaceHeld",pos[1].X*10,pos[1].Z*10) == "OK" and p.Pets[1].InPen and p.Pets[1].DropAt == pos[1] and not p.HeldPetId)
    w:advance(7)
    assert(p.Coins == 5)
    pos[1] = V(0,0,0)
    assert(cmd(1,7,"HoldPet","pet_1") == "TOO_FAR" and p.Pets[1].InPen)
    pos[1] = p.Nest.Position
    assert(cmd(1,7,"HoldPet","pet_1") == "OK" and not p.Pets[1].InPen)
    w:advance(12)
    assert(p.Coins == 5 and cmd(1,12,"StowPet") == "OK" and not p.HeldPetId)
    assert(cmd(1,12,"HoldPet","pet_1") == "OK" and cmd(1,12,"MountPet","pet_1") == "OK" and not p.HeldPetId)
    assert(cmd(1,13,"HoldPet","pet_1") == "OK")
    w:resetRider(1,pos[1],14)
    assert(not p.HeldPetId)
end

function cases.bossPartsDrop()
    local w = won() -- these dice always land on their highest number
    local p, other = w.players[1], w.players[2]
    assert(p.Materials.GolemShard==11 and p.Materials.GolemMoss==6)
    assert(p.Materials.GolemRune==0 and p.Materials.GolemCore==0)
    assert(p.LastLoot.Id==1 and p.LastLoot.Stage==1 and #p.LastLoot.Items==2)
    -- No damage, no parts.
    assert(other.Materials.GolemShard==0 and not other.LastLoot)
    local Gear=require(core.Services.Gear)
    Gear.drop(p,1,function() return 1 end)
    assert(p.Materials.GolemShard==18 and p.Materials.GolemRune==1 and p.Materials.GolemCore==1 and p.LastLoot.Id==2)
    Gear.drop(p,2,function() return 1 end)
    assert(p.LastLoot.Id==2)
end

function cases.craftRiderSet()
    local w,pos,cmd = setup()
    local p = w.players[1]
    local pet = p.Pets[1]
    local later = Pets.add(p,1,1000000,1)
    assert(cmd(1,1,"CraftGear","Nope")=="BAD_REQUEST" and cmd(1,1,"CraftGear","GolemHelmet")=="NO_MATERIALS")
    assert(cmd(1,1,"WearGear","GolemHelmet",true)=="NOT_CRAFTED")
    for key in p.Materials do p.Materials[key]=100 end
    assert(cmd(1,1,"CraftGear","GolemHelmet")=="OK" and p.Materials.GolemShard==94 and p.Materials.GolemCore==100)
    assert(p.Gear.Worn.Helmet=="GolemHelmet" and cmd(1,1,"CraftGear","GolemHelmet")=="ALREADY_OWNED")
    assert(p.Materials.GolemShard==94 and cmd(1,1,"CraftGear","GolemArmor")=="OK")
    assert(pet.MaxHP==100 and pet.HP==100)
    -- Three pieces +10%, five +20%, on every pet of the wearer.
    assert(cmd(1,1,"CraftGear","GolemGloves")=="OK" and pet.MaxHP==110 and pet.HP==110 and later.MaxHP==121)
    assert(cmd(1,1,"CraftGear","GolemPants")=="OK" and pet.MaxHP==110)
    assert(cmd(1,1,"CraftGear","GolemBoots")=="OK" and pet.MaxHP==120 and pet.Damage==20 and pet.Speed==30)
    assert(w.players[2].Pets[1].MaxHP==100 and w:snapshot(2,1).Riders[1].Gear.Boots=="GolemBoots")
    -- Swapping gear in a fight never heals.
    pet.HP=60
    for _=1,20 do
        assert(cmd(1,1,"WearGear","GolemBoots",false)=="OK" and pet.MaxHP==110)
        assert(cmd(1,1,"WearGear","GolemBoots",true)=="OK" and pet.MaxHP==120)
    end
    assert(pet.HP<=60 and pet.HP>0 and cmd(1,1,"WearGear","GolemBoots",true)=="UNCHANGED")
    -- Levels and training grow the stats underneath the bonus.
    Pets.improve(pet,pet.NextXP,false)
    assert(pet.MaxHP==132 and pet.HP==132 and pet.Damage==22)
    Pets.improve(pet,0,true)
    assert(pet.MaxHP==138 and pet.Damage==23)
    for _,slot in {"Helmet","Armor","Gloves","Pants","Boots"} do
        assert(cmd(1,2,"WearGear","Golem"..slot,false)=="OK")
    end
    assert(pet.MaxHP==115 and later.MaxHP==110 and next(p.Gear.Worn)==nil)
end

function cases.dressPets()
    local w,pos,cmd = setup()
    local p = w.players[1]
    local a, b = p.Pets[1], Pets.add(p,1,1000000,1)
    assert(cmd(1,1,"DressPet",a.Id,"GolemPetHelm",true)=="NOT_CRAFTED")
    for key in p.Materials do p.Materials[key]=100 end
    assert(cmd(1,1,"CraftGear","GolemPetHelm")=="OK" and cmd(1,1,"CraftGear","GolemSaddle")=="OK")
    assert(cmd(1,1,"DressPet","pet_99","GolemPetHelm",true)=="NO_PET")
    assert(cmd(1,1,"DressPet",a.Id,"GolemHelmet",true)=="BAD_REQUEST" and cmd(1,1,"WearGear","GolemSaddle",true)=="BAD_REQUEST")
    assert(cmd(1,1,"DressPet",a.Id,"GolemPetHelm",true)=="OK" and a.MaxHP==115 and a.HP==115 and a.Damage==23 and a.Speed==30)
    assert(cmd(1,1,"DressPet",a.Id,"GolemSaddle",true)=="OK" and a.Speed==35 and a.Damage==23)
    local r = w:snapshot(2,1).Riders[1]
    assert(r.MountHelm=="GolemPetHelm" and r.MountSaddle=="GolemSaddle")
    -- The only copy moves to the other pet, a second copy lets both wear one.
    assert(cmd(1,1,"DressPet",b.Id,"GolemPetHelm",true)=="OK" and not a.Helm and a.MaxHP==100 and b.MaxHP==127)
    assert(cmd(1,1,"CraftGear","GolemPetHelm")=="OK" and cmd(1,1,"DressPet",a.Id,"GolemPetHelm",true)=="OK")
    assert(a.Helm and b.Helm and p.Gear.Owned.GolemPetHelm==2)
    -- Selling the wearer frees its copy.
    assert(cmd(1,2,"SellPet",b.Id)=="OK")
    local c = Pets.add(p,1,1000000,1)
    assert(cmd(1,2,"DressPet",c.Id,"GolemPetHelm",true)=="OK" and a.Helm)
    assert(cmd(1,2,"DressPet",a.Id,"GolemPetHelm",false)=="OK" and not a.Helm and a.MaxHP==100)
    local g = Guard.new()
    assert(g:check(1,0,"DressPet","a","pet_1","GolemSaddle",true)=="OK" and g:check(1,0,"CraftGear","b",5)=="BAD_REQUEST")
    assert(g:check(1,0,"WearGear","c","GolemBoots","yes")=="BAD_REQUEST")
end

function cases.hatchGetsSetBonus()
    local w,pos,cmd = won()
    local p = w.players[1]
    for key in p.Materials do p.Materials[key]=100 end
    for _,slot in {"Helmet","Armor","Gloves","Pants","Boots"} do assert(cmd(1,16,"CraftGear","Golem"..slot)=="OK") end
    local id = w.stages[1].egg.Id
    assert(cmd(1,16,"PickUpEgg",id)=="OK")
    pos[1] = p.Nest.Position
    assert(cmd(1,17,"PlaceEgg",id)=="OK")
    w:advance(33)
    assert(cmd(1,33,"HatchEgg",id)=="OK" and p.Pets[2].MaxHP==210 and p.Pets[2].HP==210)
end

-- From here on the real game tuning is used.
function cases.worldBossTuning()
    local Bosses = require(game.ReplicatedStorage.Shared.BossCatalog)
    local w = setup(nil, {})
    assert(w.stages[1].boss.HP == 900 and w.stages[1].boss.MaxHP == 900)
    local last = 0
    for _, name in Bosses.LevelOrder do
        local level = Bosses.Levels[name]
        assert(level.HP > last and level.Loot < 1)
        last = level.HP
    end
    assert(Bosses.Levels.Hard.HP == 1 and Bosses.Levels.Hard.Power == 1)
end

function cases.respawnRunsFromDeath()
    local w,pos,cmd = setup(nil, {})
    w.players[1].Pets[1].Damage = 999
    assert(cmd(1,10,"AttackBoss",1,1) == "OK")
    local boss, id = w.stages[1].boss, w.stages[1].egg.Id
    assert(boss.RespawnAt == 10+Config.RespawnSeconds)
    pos[1] = w.stages[1].egg.Position
    assert(cmd(1,11,"PickUpEgg",id) == "OK")
    -- Somebody still carrying the old egg does not hold up the next fight, or lose the egg.
    w:advance(10+Config.RespawnSeconds)
    assert(w.stages[1].boss.Round == 2 and w.stages[1].egg.Id ~= id and w.players[1].CarriedEggId == id)
    pos[1] = w.players[1].Nest.Position
    assert(cmd(1,101,"PlaceEgg",id) == "OK" and w.stages[1].egg.Status == "Locked")
end

function cases.plainNestEggs()
    local options = fixture()
    options.nests = { { V(5,0,0), V(20,0,0) } }
    options.rules.NestEggSeconds = 45
    local w,pos,cmd = setup(nil, options)
    local id = "nest01_1_1"
    assert(#w:snapshot(1,0).Eggs == 3 and w.stages[1].egg.Boss and w.stages[1].egg.Status == "Locked")
    -- The boss is alive: its own egg is locked, the nests are not.
    assert(cmd(1,1,"PickUpEgg",w.stages[1].egg.Id) == "EGG_UNAVAILABLE" and cmd(1,1,"PickUpEgg",id) == "OK")
    assert(cmd(2,1,"PickUpEgg",id) == "EGG_UNAVAILABLE" and w.players[1].CarriedEggId == id)
    w:advance(45)
    assert(not w.eggs["nest01_1_2"])
    w:advance(46)
    assert(w.eggs["nest01_1_2"] and w.players[1].CarriedEggId == id)
    pos[1] = w.players[1].Nest.Position
    assert(cmd(1,47,"PlaceEgg",id) == "OK" and w.players[1].Nest.Eggs[1].Boss == false)
    w:advance(70)
    assert(cmd(1,70,"HatchEgg",id) == "OK")
    -- Same animals, rarer: the last ticket is a Phoenix at 1 in 400 instead of 1 in 200.
    local pet = w.players[1].Pets[2]
    assert(pet.Species == "Phoenix" and pet.SpeciesOdds == 400 and pet.OriginStage == 1)
    assert(Pets.ticketCount("Nest1",0) == 400 and Pets.nestPool(2) == 2)
end

function cases.blocking()
    local w,pos,cmd = setup()
    local p, t = w.players[1], w.timers[1]
    local pet = p.Pets[1]
    w:strikeRider(1,20,0,1)
    assert(pet.HP == 80 and p.StunUntil == 1)
    assert(cmd(1,.5,"Block") == "STUNNED" and cmd(1,2,"Block") == "OK")
    assert(cmd(1,2.1,"Block") == "COOLDOWN" and cmd(1,2.1,"AttackBoss",1,1) == "BLOCKING")
    -- Late in the guard: a quarter gets through, no stun.
    w:strikeRider(1,20,2.9,1)
    assert(pet.HP == 75 and p.StunUntil == 1 and t.blockedAt == 2.9 and not t.blockPerfect)
    w:strikeRider(1,20,3.5,1)
    assert(pet.HP == 55 and p.StunUntil == 4.5)
    -- Right before the hit: nothing gets through and the pet answers at once.
    assert(cmd(1,6,"Block") == "OK")
    w:strikeRider(1,20,6.2,1)
    assert(pet.HP == 55 and t.blockPerfect and cmd(1,6.3,"AttackBoss",1,1) == "OK")
    assert(cmd(1,6.4,"Block") == "OK" and w:snapshot(2,6.4).Riders[1].BlockUntil == p.BlockUntil)
end

function cases.privateArena()
    local w,pos,cmd = setup(nil, {})
    local p = w.players[1]
    local pet = p.Pets[1]
    assert(cmd(1,1,"EnterArena",2,"Easy") == "BAD_REQUEST" and cmd(1,1,"EnterArena",1,"Insane") == "BAD_REQUEST")
    local two = Game.new({{Id="A",Position=V(0,0,120)}},{V(0,0,0),V(0,0,-160)},function(limit) return limit end)
    two:join(1,0)
    assert(two:enterArena(1,2,"Easy",0) == "STAGE_LOCKED")
    two.players[1].StagesCleared = 1
    assert(two:enterArena(1,2,"Easy",0) == "OK" and two.arenas[1].boss.HP == 1080)
    assert(cmd(1,1,"LeaveArena") == "NOT_IN_ARENA" and cmd(1,1,"EnterArena",1,"Easy") == "OK")
    local st = w.arenas[1]
    assert(p.Arena.Boss == st.boss and st.boss.HP == 270 and p.MountedPetId and not w.players[2].Arena)
    assert(cmd(1,2,"EnterArena",1,"Hard") == "IN_ARENA")
    pos[1] = w:bossAt(st,2)
    assert(cmd(1,2,"AttackBoss",1,st.round) == "OK" and st.boss.HP == 250 and w.stages[1].boss.HP == 900)
    assert(p.BossDamage[1] == 0 and not st.egg)
    -- The boss only ever sees its own player, and hits half as hard on Easy.
    w:strikeRider(1,math.ceil(st.tuning.Hit*st.power),2)
    assert(pet.HP == 90)
    pet.Damage = 999
    assert(cmd(1,3,"AttackBoss",1,st.round) == "OK" and st.boss.Status == "Defeated")
    -- A win pays a share, opens no gate, and leaves the world boss alone.
    assert(p.StagesCleared == 0 and p.Materials.GolemShard == 3 and p.Materials.GolemMoss == 2 and p.LastLoot.Arena)
    assert(w.stages[1].boss.Status == "Alive" and p.Food == 1)
    assert(cmd(1,4,"EnterArena",1,"Hard") == "OK" and w.arenas[1].boss.HP == 900 and w.arenas[1].round == 2)
    assert(cmd(1,5,"LeaveArena") == "OK" and not p.Arena and not w.arenas[1])
    -- Two players never share an arena, and leaving the game closes it.
    assert(cmd(1,6,"EnterArena",1,"Normal") == "OK" and cmd(2,6,"EnterArena",1,"Normal") == "OK")
    assert((w.arenas[1].center - w.arenas[2].center).Magnitude > 150)
    w:leave(1,nil,7)
    assert(not w.arenas[1] and w.arenas[2])
end

function cases.arenaBossFights()
    local w,pos,cmd = setup(nil, {})
    assert(cmd(1,0,"EnterArena",1,"Easy") == "OK")
    local st = w.arenas[1]
    pos[1] = st.center + V(0,0,14)
    local slams, hurt = 0, false
    for i = 1,200 do
        local now = i*.1
        w:stepBoss(st,now,{[1]=pos[1]})
        if now < 2 then assert(st.boss.Path.EndAt == 0 and not st.boss.Skill) end
        if st.boss.Skill and st.boss.Skill.StartAt == now then slams += 1 end
        if w.players[1].Pets[1].HP < 100 then hurt = true end
        assert((w:bossAt(st,now)-st.center).Magnitude < 40)
    end
    assert(slams >= 3 and hurt)
end

return function()
    local passed, failures = 0, {}
    for name, test in cases do
        local ok, err = pcall(test)
        if ok then passed += 1 else table.insert(failures, name .. ": " .. tostring(err)) end
    end
    assert(#failures == 0, table.concat(failures,"\n"))
    return tostring(passed) .. " cases passed"
end

