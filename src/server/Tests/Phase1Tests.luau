-- Run on the Server during Studio Play. No real players or data stores required.
local core = script.Parent.Parent
local Game = require(core.Services.Phase1)
local Guard = require(core.Network.Guard)
local Config = require(core.Data.Phase1Config)
local BossData = require(core.Data.BossData)
local Pets = require(core.Services.Pets)
local V = Vector3.new

-- Combat fixtures need a predictable protected pet. Live joins wait for ChooseStarterPet.
local function joinWithPet(w,id,now)
    local player = w:join(id,now)
    if #player.Pets == 0 then Pets.add(player) end
    if player.IsAdmin then Pets.grantSamples(player) end
    return player
end

local function setup(weightDraw)
    local pens, positions = {}, {}
    for i = 1,7 do
        pens[i] = { Id = string.format("Pen_%02d",i), Position = V(i*40,0,120) }
    end
    local w = Game.new(pens, V(0,0,0), function(limit) return limit end, weightDraw or function() return .8 end)
    local function at(id) return positions[id] end
    local function cmd(id, time, action, ...)
        return w:command(id, action, time, at, ...)
    end
    for id = 1,7 do
        joinWithPet(w,id,0)
        positions[id] = V(0,0,0)
        assert(cmd(id,0,"MountPet","pet_1") == "OK")
    end
    return w, positions, cmd
end
local function won()
    local w, pos, cmd = setup()
    for j = 1,15 do assert(cmd(1,j,"AttackBoss",1,1) == "OK") end
    assert(w.stages[1].boss.HP == 0 and w.stages[1].boss.CageOpen)
    pos[1], pos[2] = w.stages[1].eggs[1].Position, w.stages[1].eggs[1].Position
    return w,pos,cmd
end
local cases = {}
function cases.forestSixSites()
    local w,pos,cmd=won()
    local st=w.stages[1]
    local seen={}
    local eggs=w:snapshot(7,15).Eggs
    assert(#eggs==6)
    for i,e in eggs do
        assert(e.Stage==1 and e.SlotIndex==i and e.Position==st.sites[i])
        assert(e.EggType=="PhoenixEgg" and e.EggOdds==50 and e.Status=="Available")
        assert(not seen[e.Id])
        seen[e.Id]=true
        pos[i]=e.Position
        assert(cmd(i,16,"PickUpEgg",e.Id)=="OK")
        assert(cmd(i,16,"PickUpEgg",eggs[1].Id)=="CARRYING")
    end
    assert(#w:snapshot(7,17).Eggs==6)
    for i=1,5 do
        pos[i]=w.players[i].Nest.Position
        assert(cmd(i,17,"PlaceEgg",eggs[i].Id)=="OK")
    end
    w:advance(16+Config.ForestRefillSeconds-.01)
    assert(#w:snapshot(7,27).Eggs==1)
    w:advance(16+Config.ForestRefillSeconds)
    local fresh=w:snapshot(7,28).Eggs
    assert(#fresh==6 and fresh[6].CarrierUserId==6)
    for i=1,5 do assert(not seen[fresh[i].Id] and fresh[i].Position==st.sites[i]) end
    w:advance(15+Config.IdleEggSeconds+BossData.RespawnSeconds)
    assert(st.boss.Status=="Alive" and st.boss.Round==2 and #w:snapshot(7,118).Eggs==1)
    pos[6]=w.players[6].Nest.Position
    assert(cmd(6,119,"PlaceEgg",eggs[6].Id)=="OK")
    assert(not st.boss.RespawnAt and not next(st.eggs))
end

function cases.forestReroll()
    local w,pos,cmd=setup()
    local tickets={1,52,53,95,96,99,100}
    local ix=0
    w.roll=function(limit)
        if limit==100 and ix<7 then ix+=1 return tickets[ix] end
        return limit
    end
    w.stages[1].sites[1]=V(10,0,12)
    w:reward(w.stages[1],0)
    local eggs=w:snapshot(1,0).Eggs
    for i,kind in {"MeadowEgg","MeadowEgg","FrostwoodEgg","FrostwoodEgg","DragonEgg","PhoenixEgg"} do
        assert(eggs[i].EggType==kind)
    end
    pos[1]=V(10,0,12)
    assert(cmd(1,1,"PickUpEgg",eggs[1].Id)=="OK")
    pos[1]=w.players[1].Nest.Position
    assert(cmd(1,2,"PlaceEgg",eggs[1].Id)=="OK")
    w:advance(15)
    assert(w.stages[1].eggs[1].EggType=="PhoenixEgg")
    assert(w.players[1].Nest.Eggs[1].EggType=="MeadowEgg")
    assert(cmd(1,18,"HatchEgg",eggs[1].Id)=="OK")
    assert(w.players[1].Pets[2].Species=="GoldenLion")
end

function cases.nestStorage()
    local Store = require(core.Data.NestStore)
    local db = {}
    function db:UpdateAsync(key,transform)
        local record=transform(self[key])
        if record then self[key]=record end
        return record
    end
    local handle=Store.open(db,14,"A",10)
    local nest={Capacity=2,Eggs={
        {Slot=1,Stage=1,EggType="DragonEgg",WeightKg=8,HatchAt=22},
        {Slot=2,Stage=2,WeightKg=1,HatchAt=31},
    }}
    assert(Store.save(handle,nest,12,false))
    assert(not Store.open(db,14,"B",14))
    assert(Store.save(handle,nest,15,true))
    local nextSession=Store.open(db,14,"B",24)
    local n=nextSession.initial
    assert(n.Capacity==2 and n.Eggs[1].Ready and not n.Eggs[2].Ready)
    assert(n.Eggs[1].EggType=="DragonEgg" and n.Eggs[1].WeightKg==8 and not n.Eggs[2].EggType)
    assert(not Store.save(handle,nest,25,true))
    local w,pos,cmd=setup()
    local p=w.players[1]
    p.Nest.Eggs=n.Eggs
    w.updateNest(p.Nest)
    assert(n.Eggs[1].BaseDiameter>n.Eggs[2].BaseDiameter and n.Eggs[1].ShellFraction>n.Eggs[2].ShellFraction)
    assert(cmd(1,26,"HatchEgg",n.Eggs[1].Id)=="OK")
    assert(p.Pets[2].Species=="BabyDragon" and p.Pets[2].WeightKg==8)
    assert(Store.save(nextSession,n,27,true))
    assert(#Store.open(db,14,"C",29).initial.Eggs==1)
    db.u_15={Capacity=1,Eggs={{Slot=1,Stage=1,EggType="BAD",WeightKg=1,HatchAt=1}}}
    assert(not Store.open(db,15,"D",30) and db.u_15.Eggs[1].EggType=="BAD")
end

function cases.weightDimensions()
    local W=require(game.ReplicatedStorage.Shared.EggWeight)
    local prevPet,prevD,prevShell = 0,0,0
    local bounds = V(3.565,4.75,3.565)
    for _,kg in {1,2,9,10,25,100,1000,1000000,1000000000} do
        local scale, d, f = W.petScale(kg), W.baseDiameter(kg), W.shellFraction(kg)
        assert(scale>prevPet and scale<=W.MaxPetScale and d>prevD and d<=W.MaxBaseDiameter and f>prevShell and f<=1)
        assert(math.abs(W.baseScale(kg,V(7,1,9))*9-d)<1e-6)
        assert(math.abs(W.baseScale(kg,V(10,1,8))*10-d)<1e-6)
        local shell = W.scale(kg,bounds)
        assert(shell*bounds.Y<=W.MaxHeight and shell*math.sqrt(bounds.X^2+bounds.Z^2)<=W.MaxDiameter)
        assert(W.scale(kg,bounds,2)*bounds.Y<=2.00001 and W.scale(kg,bounds,0)==0)
        prevPet,prevD,prevShell = scale,d,f
    end
    assert(W.petScale(1)==1 and W.scale(10,V(0,0,0))==0)
end

function cases.weightVisualTargets()
    local W=require(game.ReplicatedStorage.Shared.EggWeight)
    assert(W.MaxHeight==7.45 and W.MaxDiameter==9.20)
    assert(W.MaxBaseDiameter==13.1 and W.MaxPetScale==2.25)
    local body=V(3.565,4.75,3.565)
    local tall=W.scale(100,body)*body.Y
    assert(math.abs(tall-5.49)<.01 and math.abs(W.baseDiameter(100)-9.65)<.01)
    assert(math.abs(W.petScale(100)-1.59)<.005 and math.abs(W.petScale(1000)-1.94)<.005)
    local wide=V(8,4,6)
    assert(math.abs(W.scale(100,wide)*10-9.20*W.shellFraction(100))<1e-6)
    assert(math.abs(W.scale(100,body,3.5)*body.Y-3.5)<1e-6)
end

function cases.weightReplication()
    local W=require(game.ReplicatedStorage.Shared.EggWeight)
    local w,pos,cmd=setup()
    local p=w.players[1]
    local a=Pets.add(p,1,1000000,1,0,10,"MeadowEgg")
    local b=Pets.add(p,1,1000000,1,0,1000,"MeadowEgg")
    assert(a.Species==b.Species and a.Speed==b.Speed and a.PetScale<b.PetScale)
    local function other() return w:snapshot(2,10).Riders[1] end
    assert(other().MountScale==1 and not other().HeldScale)
    assert(cmd(1,1,"MountPet",b.Id)=="OK")
    assert(other().MountScale==b.PetScale and other().MountWeightKg==1000)
    assert(cmd(1,2,"HoldPet",b.Id)=="OK")
    assert(other().HeldScale==b.PetScale and other().HeldWeightKg==1000 and not other().MountScale)
    pos[1]=p.Nest.Position
    assert(cmd(1,3,"PlaceHeld")=="OK" and not other().HeldScale)
    assert(cmd(1,4,"SetPetInPen",a.Id,true)=="OK")
    local r=other()
    assert(r.PenPetIds[1]==a.Id and r.PenPetIds[2]==b.Id)
    assert(r.PenScales[1]==a.PetScale and r.PenScales[2]==b.PetScale)
    assert(r.PenWeightKg[1]==10 and r.PenWeightKg[2]==1000)
    assert(cmd(1,5,"SetPetInPen",a.Id,false)=="OK")
    assert(#other().PenScales==1 and other().PenScales[1]==W.petScale(1000))
end

function cases.newEggWeights()
    local Weight = require(game.ReplicatedStorage.Shared.EggWeight)
    local u = 1
    local function draw() return u end
    assert(Weight.MinKg == 10 and Weight.roll(draw) == 10)
    u = .5
    assert(Weight.roll(draw) == 25)
    u = .000001
    assert(Weight.roll(draw) > 10000000)
    local zero = true
    assert(Weight.roll(function()
        if zero then zero = false return 0 end
        return 1
    end) == 10)
    -- Deterministic quantiles of a uniform draw. Check cumulative rates to within one ticket.
    local counts = {[20]=0,[50]=0,[100]=0,[1000]=0}
    local n = 10000
    for i=1,n do
        u = (i-.5)/n
        local kg = Weight.roll(draw)
        assert(kg >= 10 and kg%1 == 0)
        for k in counts do
            if kg >= k then counts[k] += 1 end
        end
    end
    for k, count in counts do assert(math.abs(count - n*15/(k+5)) <= 1) end
end

function cases.weightLifecycle()
    local count=0
    local w,pos,cmd=setup(function() count+=1 return count==1 and .125 or .5 end)
    assert(count==0 and #w:snapshot(1,0).Eggs==0)
    for i=1,15 do assert(cmd(1,i,"AttackBoss",1,1)=="OK") end
    local egg=w.stages[1].eggs[1]
    local W=require(game.ReplicatedStorage.Shared.EggWeight)
    assert(egg.BaseDiameter==W.baseDiameter(115) and egg.ShellFraction==W.shellFraction(115))
    assert(egg.WeightKg==115 and count==6 and egg.EggType=="PhoenixEgg")
    pos[1],pos[2]=egg.Position,egg.Position
    assert(cmd(1,16,"PickUpEgg",egg.Id)=="OK")
    assert(cmd(2,17,"AttackCarrier",1,egg.Id)=="OK")
    assert(egg.WeightKg==115 and egg.Status=="Dropped")
    assert(cmd(2,18,"PickUpEgg",egg.Id)=="OK")
    local p=w.players[2]
    pos[2]=p.Nest.Position
    assert(cmd(2,19,"PlaceEgg",egg.Id)=="OK")
    assert(p.Nest.Eggs[1].WeightKg==115 and w:snapshot(1,19).Riders[2].Nest.Eggs[1].EggType==egg.EggType)
    w:advance(35)
    assert(w.stages[1].eggs[1].WeightKg==25 and count==7)
    assert(w.stages[1].eggs[1].BaseDiameter<egg.BaseDiameter)
    local stored=w:snapshot(1,35).Riders[2].Nest.Eggs[1]
    assert(stored.ShellFraction==egg.ShellFraction and stored.BaseDiameter==egg.BaseDiameter)
    assert(cmd(2,35,"HatchEgg",egg.Id)=="OK")
    local a=p.Pets[2]
    assert(a.EggType==egg.EggType and a.WeightKg==115 and a.Speed==41 and a.MaxHP==355 and a.HP==355)
    assert(a.PetScale==W.petScale(115))
    assert(a.Damage==82 and a.IncomePerSecond==25 and a.SellPrice==1500)
    assert(cmd(2,36,"SetPetInPen",a.Id,true)=="OK")
    w:advance(38)
    assert(p.Coins==50)
end
function cases.weightBonuses()
    local Weight=require(game.ReplicatedStorage.Shared.EggWeight)
    local prev=0
    for _,kg in {1,2,4,10,100,1000000,1000000000} do
        local size=Weight.scale(kg,V(3.565,4.75,3.565))
        assert(size>prev and size*4.75<=Weight.MaxHeight)
        prev=size
    end
    local a=Pets.add({Pets={}},1,126000,1,0,4)
    assert(a.Speed==32 and a.Damage==34 and a.IncomePerSecond==4 and a.MaxHP==180)
    assert(Pets.price(a)==a.SellPrice)
    Pets.improve(a,10,true)
    assert(a.Damage==35 and a.MaxHP==185 and a.WeightKg==4 and a.Speed==32)
    local b=Pets.add({Pets={}},100,1000000,2,0,1)
    assert(b.Speed==41 and b.MaxHP==175 and b.Damage==40 and b.IncomePerSecond==12)
end
function cases.indexClaims()
    local w,pos,cmd=setup()
    local p=w.players[1]
    assert(#p.PetIndex==19 and p.PetIndex[1].Unlocked)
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
    Pets.add(p,1,1000000,1,0,1,"PhoenixEgg")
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
    local b=Pets.add(p,1,1000000,1,0,1,"PhoenixEgg")
    assert(a.SellPrice==120 and b.SellPrice==720)
    assert(cmd(2,1,"SellPet",a.Id)=="NO_PET")
    local rev=w.revision
    local code,gain=cmd(1,1,"SellPet",a.Id)
    assert(code=="OK" and gain==120 and p.Coins==120 and #p.Pets==2)
    assert(w:needsSnapshot(1,rev) and not w:needsSnapshot(2,rev))
    local nextPet=Pets.add(p,83,1000000,1)
    assert(nextPet.Id~=a.Id and nextPet.Id~=b.Id)
    assert(cmd(1,2,"SellPet",a.Id)=="NO_PET" and p.Coins==120)
    assert(Pets.find(p,b.Id)==b and w.players[2].Coins==0)
end
function cases.sellBusy()
    local w,pos,cmd=setup()
    local p=w.players[1]
    local pet=Pets.add(p,56,1000000,1)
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
    local pet=Pets.add(p,100,126000,2)
    assert(pet.Mutation=="Silver" and pet.SellPrice==1080)
    Pets.improve(pet,50,true)
    assert(pet.SellPrice==1095)
    local guard=Guard.new()
    assert(guard:check(1,1,"SellPet","r",pet.Id,9000)=="BAD_REQUEST")
    assert(guard:check(1,1,"SellPet","s",pet.Id)=="OK")
    assert(guard:check(1,1,"SellPet","s",pet.Id)=="DUPLICATE")
    assert(cmd(1,2,"SellPet",pet.Id)=="OK" and p.Coins==1095)
end
function cases.saleDuringBoss()
    local w,pos,cmd=setup()
    local p=w.players[1]
    local pet=Pets.add(p,1,1000000,1,0,1,"DragonEgg")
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
    local counts = {}
    for i=1,100 do
        local kind = Pets.forestEgg(i)
        counts[kind] = (counts[kind] or 0)+1
    end
    for kind, expected in {MeadowEgg=52,FrostwoodEgg=43,DragonEgg=3,PhoenixEgg=2} do
        assert(counts[kind]==expected)
    end
    for kind, expected in {
        MeadowEgg={Puppy=55,Bunny=28,Bear=13,GoldenLion=4},
        FrostwoodEgg={Cat=55,Fox=28,Wolf=13,FrostWolf=4},
        DragonEgg={BabyDragon=100}, PhoenixEgg={Phoenix=100},
    } do
        assert(Pets.ticketCount(1,0,kind)==100)
        for ticket=1,100 do
            local pet=Pets.add({Pets={}},ticket,1000000,1,0,1,kind)
            assert(pet.EggType==kind and pet.EggOdds==100/counts[kind])
            assert(pet.Odds==pet.SpeciesOdds*pet.EggOdds and not pet.Mutation)
            expected[pet.Species]-=1
        end
        for _, n in expected do assert(n==0) end
    end
    local starter=Pets.add({Pets={}})
    assert(not starter.Odds and not starter.Mutation and not starter.EggType)
    assert(Pets.ticketCount(2)==100)
end

function cases.mutationBoundaries()
    for _,row in {
        {1,5000,"Rainbow",200,560,120,120},
        {5001,25000,"Diamond",50,385,80,60},
        {25001,125000,"Gold",10,280,60,30},
        {125001,425000,"Silver",10/3,219,48,18},
        {425001,1000000,nil,nil,175,40,12},
    } do
        for _,ticket in {row[1],row[2]} do
            local pet=Pets.add({Pets={}},1,ticket,1,0,1,"PhoenixEgg")
            assert(pet.Mutation==row[3] and pet.MutationOdds==row[4])
            assert(pet.HP==row[5] and pet.MaxHP==pet.HP and pet.Damage==row[6])
            assert(pet.Speed==41 and pet.IncomePerSecond==row[7] and pet.SellPrice==row[7]*60)
            assert(pet.SpeciesOdds==1 and pet.Odds==50*(row[4] or 1))
        end
    end
end

function cases.forestIncome()
    local w,pos,cmd=won()
    local p=w.players[1]
    local id=w.stages[1].eggs[1].Id
    assert(cmd(1,16,"PickUpEgg",id)=="OK")
    pos[1]=p.Nest.Position
    assert(cmd(1,17,"PlaceEgg",id)=="OK")
    w:advance(32)
    assert(cmd(1,32,"HatchEgg",id)=="OK")
    local pet=p.Pets[2]
    assert(pet.Species=="Phoenix" and pet.WeightKg==13 and pet.IncomePerSecond==19 and not pet.InPen)
    assert(cmd(1,32.75,"SetPetInPen",pet.Id,true)=="OK")
    assert(cmd(1,32.8,"SetPetInPen",pet.Id,true)=="UNCHANGED")
    w:advance(33)
    assert(p.Coins==0 and w.players[2].Coins==0)
    w:advance(35.75)
    assert(p.Coins==57 and w:snapshot(2,35.75).Riders[1].PenIncome[1]==19)
    assert(cmd(1,36,"SetPetInPen",pet.Id,false)=="OK")
    w:advance(40)
    assert(p.Coins==57)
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

function cases.upgradeDummy()
    local w,pos,cmd=setup()
    local p=w.players[1]
    assert(cmd(1,0,"UpgradeHouse",1)=="NO_COINS")
    p.Coins=10000
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,0,"TrainPet","pet_1")=="OK")
    assert(cmd(1,0,"UpgradeDummy",1)=="OK" and p.Coins==9940)
    assert(cmd(1,0,"UpgradeDummy",1)=="UNCHANGED" and p.Coins==9940)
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
    p.Coins=2500
    local pen=w.pens[1]
    pen.Bounds=CFrame.new(pen.Position)*CFrame.Angles(0,.77,0)
    pen.Size=V(86,5,74)
    assert(cmd(1,16,"UpgradeHouse",1)=="OK" and p.Coins==2400)
    assert(cmd(1,16,"UpgradeHouse",1)=="UNCHANGED" and p.Coins==2400)
    local first=w.stages[1].eggs[1].Id
    assert(cmd(1,16,"PickUpEgg",first)=="OK")
    assert(cmd(1,16,"TrainPet","pet_1")=="CARRYING")
    assert(w:deposit(1,17,pen.Bounds:PointToWorldSpace(V(0,0,39)),first)=="TOO_FAR")
    assert(w:deposit(1,18,pen.Bounds:PointToWorldSpace(V(0,0,35)),first)=="OK")
    assert(w:deposit(1,18,pen.Position,first)=="NOT_CARRIER")
    w:advance(34)
    assert(p.Nest.Eggs[1].Ready and #p.Pets==1)
    local second=w.stages[1].eggs[1].Id
    pos[1]=w.stages[1].eggs[1].Position
    assert(cmd(1,35,"PickUpEgg",second)=="OK")
    assert(w:deposit(1,36,pen.Position,second)=="OK" and #p.Nest.Eggs==2)
    w:advance(48)
    assert(cmd(1,48,"PickUpEgg",w.stages[1].eggs[1].Id)=="NEST_BUSY")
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
        local p=joinWithPet(w,id,0)
        assert(#p.Pets==5 and #w:join(id,1).Pets==5 and p.Pets[2].Mutation=="Rainbow")
        local function at() return V(0,0,0) end
        for i=2,5 do assert(w:command(id,"SetPetInPen",1,at,"pet_"..i,true)=="OK") end
        assert(w:command(id,"SetPetInPen",1,at,"pet_1",true)=="PEN_FULL")
        w:advance(3)
        assert(p.Coins==2*(50+25+8+3))
        assert(w:command(id,"SetPetInPen",3,at,"pet_2",false)=="OK")
        w:advance(4)
        assert(p.Coins==208)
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
    local id = w.stages[1].eggs[1].Id
    assert(cmd(1,16,"PickUpEgg",id) == "OK")
    assert(cmd(2,16,"PickUpEgg",id) == "EGG_UNAVAILABLE")
    assert(cmd(1,16,"DismountPet") == "CARRYING")
    assert(cmd(1,16,"AttackCarrier",1,id) == "BAD_TARGET")
    pos[2] = V(90,0,0)
    assert(cmd(2,16,"AttackCarrier",1,id) == "TOO_FAR")
    pos[2] = pos[1]
    assert(cmd(2,17,"AttackCarrier",1,id) == "OK")
    assert(not w.players[1].CarriedEggId and w.stages[1].eggs[1].Status == "Dropped")
    assert(cmd(2,17,"PickUpEgg",id) == "COOLDOWN")
    assert(cmd(2,18,"PickUpEgg",id) == "OK")
    pos[2] = w.players[1].Nest.Position
    assert(cmd(2,19,"PlaceEgg",id) == "TOO_FAR")
    pos[2] = w.players[2].Nest.Position
    assert(cmd(2,20,"PlaceEgg",id) == "OK")
    assert(cmd(2,20,"PlaceEgg",id) == "NOT_CARRIER")
    assert(not w.stages[1].eggs[1] and not w.players[2].CarriedEggId)
    w:advance(32)
    assert(w.stages[1].boss.Round == 1 and w.stages[1].eggs[1].Id ~= id and w.stages[1].eggs[1].Status == "Available")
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
    assert(cmd(1,16,"PickUpEgg",w.stages[1].eggs[1].Id) == "OK")
    w:leave(1,pos[1],17)
    assert(w.stages[1].eggs[1].Status == "Dropped" and not w.stages[1].eggs[1].CarrierUserId)
    assert(cmd(2,18,"PickUpEgg",w.stages[1].eggs[1].Id) == "OK")
    w:advance(18+Config.CarrySeconds)
    assert(not w.players[2].CarriedEggId and not w.stages[1].eggs[1])
    w:advance(18+Config.CarrySeconds+BossData.RespawnSeconds)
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
    assert(cmd(1,0,"PickUpEgg","forest_1") == "EGG_UNAVAILABLE")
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
        local eggId = w.stages[1].eggs[1].Id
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
        w:advance(deadline+1)
        assert(not w.stages[1].eggs[1] and not w.stages[1].boss.CageOpen, mode)
        assert(w.stages[1].boss.Status=="Alive", mode)
        assert(cmd(2,deadline+2,"PickUpEgg",eggId) == "EGG_UNAVAILABLE")
        w:advance(deadline + BossData.RespawnSeconds)
        assert(w.stages[1].boss.Round == 2 and not w:eggStage(eggId))
    end
end

function cases.dropJustBeforeDeadline()
    local w,pos,cmd = won()
    local eggId = w.stages[1].eggs[1].Id
    assert(cmd(1,16,"PickUpEgg",eggId) == "OK")
    local stamp = 16 + Config.CarrySeconds - 0.01
    w:resetRider(1,pos[1],stamp)
    w:leave(1,pos[1],stamp+0.01)
    w:advance(stamp+0.02)
    assert(w.stages[1].eggs[1].Status == "Dropped" and w.stages[1].eggs[1].Id == eggId)
    assert(w.stages[1].expiry[1] == stamp + Config.IdleEggSeconds)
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
    assert(cmd(1,18,"PickUpEgg",w.stages[1].eggs[1].Id) == "OK")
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
    local eggId = w.stages[1].eggs[1].Id
    for i = 1,7 do
        assert(w.players[i].Food == 1 and w.players[i].Pets[1].XP == 40)
        pos[i] = w.stages[1].eggs[1].Position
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
    w:advance(7+BossData.RespawnSeconds)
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
    assert(#w:snapshot(7,24).Eggs==6 and not w:eggStage(eggId))
    w:advance(3+Config.IdleEggSeconds+BossData.RespawnSeconds)
    assert(w.stages[1].boss.Round==2 and not next(w.stages[1].eggs))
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
    assert(last.X>28 and (last-pos[1]).Magnitude < BossData.Combat.Range)
    pos[2]=st.center
    assert(cmd(2,3.5,"AttackBoss",1,1)=="TOO_FAR")
    assert(cmd(1,3.5,"AttackBoss",1,1)=="OK")
    assert(st.boss.HP==280 and w.timers[1].biteTarget==last)
    assert(w:snapshot(1,3.5).Bosses[1].Path.To==w:snapshot(2,3.5).Bosses[1].Path.To)
    assert(not next(st.eggs) and st.sites[1]==st.center+V(-15,0,22))
    w:stepBoss(st,3.6,pos)
    assert(st.boss.StrikeUserId==1)
    w:stepBoss(st,4.2,pos)
    assert(w.players[1].Pets[1].HP==90 and w.players[2].Pets[1].HP==100)
end

function cases.golemCrossesFormerCage()
    local w,pos,cmd=setup()
    local st=w.stages[1]
    local spots={[1]=V(0,3,-42)}
    for i=0,60 do
        w:stepBoss(st,i/10,spots)
        assert(math.abs(w:bossAt(st,i/10).X)<.01)
    end
    assert(w:bossAt(st,6).Z < -27)
    w:stepBoss(st,6.5,{})
    assert(not st.pursuit)
end

function cases.bossWalksAndStrikes()
    local seed=Random.new(7)
    local w=Game.new({{Id="Pen_01",Position=V(500,0,0)}},V(0,0,0),function(limit) return seed:NextInteger(1,limit) end)
    local st=w.stages[1]
    local moved=0
    local last=w:bossAt(st,0)
    for i=1,1200 do
        local now=i*.1
        w:stepBoss(st,now,{})
        local at=w:bossAt(st,now)
        moved+=(at-last).Magnitude
        assert((at-last).Magnitude<1 and at.Magnitude<=BossData.Movement.Roam+.01)
        last=at
    end
    assert(moved>60)
    local p=joinWithPet(w,1,120)
    local function near() return w:bossAt(st,130)+V(5,0,0) end
    assert(w:command(1,"MountPet",121,near,"pet_1")=="OK")
    assert(w:command(1,"AttackBoss",130,near,1,1)=="OK" and p.Pets[1].HP==100)
    w:stepBoss(st,130.1,{near()})
    assert(st.boss.StrikeUserId==1 and p.Pets[1].HP==100)
    w:stepBoss(st,130.7,{near()+V(60,0,0)})
    assert(p.Pets[1].HP==100)
    w:stepBoss(st,132,{near()})
    w:stepBoss(st,132.6,{near()})
    assert(p.Pets[1].HP==100-BossData.Stages[1].Hit)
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
    assert(Pets.ticketCount(1)==100 and Pets.ticketCount(1,100)==55*100+45*200)
    local pet=Pets.add({Pets={}},Pets.ticketCount(1,100),1000000,1,100)
    assert(pet.Species=="GoldenLion" and pet.SpeciesOdds==25)
    for _,luck in {0,60,100,10000} do
        local boundary=125000+1250*math.min(luck,100)
        local function draw(ticket) return Pets.add({Pets={}},1,ticket,1,luck).Mutation end
        assert(draw(boundary)=="Gold" and draw(boundary+1)=="Silver")
        assert(draw(boundary+300000)=="Silver" and draw(boundary+300001)==nil)
    end
end

function cases.adminTools()
    local Admin=require(core.Services.Admin)
    local dev=2417311913
    local w=Game.new({{Id="Pen_01",Position=V(0,0,120)},{Id="Pen_02",Position=V(40,0,120)}},{V(0,0,0),V(0,0,-160)},function(limit) return limit end)
    local p,guest=joinWithPet(w,dev,0),joinWithPet(w,5,0)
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
    for _,kind in {"DuneEgg","OasisEgg","SolarEgg"} do
        assert(run(dev,"egg",kind,1)=="BAD_REQUEST")
        assert(run(dev,"egg",kind,2)=="OK")
        local egg=p.Nest.Eggs[1]
        assert(egg.EggType==kind and egg.EggOdds==Pets.eggOdds(kind) and egg.WeightKg>=10)
        assert(w:command(dev,"HatchEgg",11,function() return V(0,0,0) end,egg.Id)=="OK")
        assert(p.Pets[#p.Pets].EggType==kind)
    end
    for _=1,4 do assert(run(dev,"egg","-",2)=="OK") end
    assert(p.Nest.Eggs[1].EggType=="SolarEgg")
    assert(run(dev,"egg","-",1)=="NEST_BUSY")
    assert(w:command(dev,"HatchEgg",11,function() return V(0,0,0) end,p.Nest.Eggs[1].Id)=="OK")
    assert(run(dev,"egg","DragonEgg",2)=="BAD_REQUEST" and run(dev,"egg","Other",1)=="BAD_REQUEST")
    for _,kind in {"MeadowEgg","FrostwoodEgg","DragonEgg","PhoenixEgg"} do
        assert(run(dev,"egg",kind,1)=="OK")
        local egg=p.Nest.Eggs[4]
        assert(egg.BaseDiameter>0 and egg.ShellFraction>0)
        assert(egg.WeightKg>=10 and egg.EggType==kind and egg.EggOdds==Pets.eggOdds(kind))
        assert(w:command(dev,"HatchEgg",11,function() return V(0,0,0) end,egg.Id)=="OK")
        assert(p.Pets[#p.Pets].EggType==kind)
    end
    assert(run(dev,"charm","-",5)=="OK" and p.Luck==0)
    assert(w:command(dev,"EquipCharm",11,function() return V(0,0,0) end,5)=="OK" and p.Luck==60)
    assert(run(dev,"tp","boss2",0)=="STAGE_LOCKED" and run(dev,"stage","-",1)=="OK" and run(dev,"tp","boss2",0)=="OK" and moved.Z==-133)
    assert(run(dev,"bosshp","-",2)=="OK" and w.stages[2].boss.HP==1)
    assert(run(dev,"bossrespawn","-",2)=="OK" and w.stages[2].boss.HP==1800 and w.stages[2].boss.Round==2)
    assert(run(dev,"clearpets","-",0)=="OK")
    for _,pet in p.Pets do assert(pet.OriginStage==0) end
    assert(run(dev,"reset","-",0)=="OK" and p.StagesCleared==0 and p.Luck==0 and p.Nest.Capacity==1 and #p.Nest.Eggs==0)
    assert(run(dev,"nonsense","-",0)=="BAD_REQUEST")
end

local function desertWorld()
    local pens, positions = {}, {}
    for i=1,7 do pens[i]={Id="Pen_0"..i, Position=V(i*40,0,120)} end
    local w=Game.new(pens,{V(0,0,0),V(.5,0,-834.5)},function(n) return n end,function() return .5 end)
    local stage=w.stages[2]
    local function at(id) return positions[id] end
    local function cmd(id,t,action,...) return w:command(id,action,t,at,...) end
    for i=1,7 do
        local player=joinWithPet(w,i,0)
        player.StagesCleared=1
        positions[i]=stage.center + V(i,0,0)
        assert(cmd(i,0,"MountPet","pet_1")=="OK")
    end
    return w,stage,positions,cmd
end

function cases.anubisSandCleave()
    local w,st,pos=desertWorld()
    pos[2]=st.center+V(18,0,0)
    pos[3]=st.center+V(18.1,0,0)
    w.players[4].Training={Manual=true}
    w.players[5].MountedPetId=nil
    w.players[6].CarriedEggId="test"
    w.players[7].StagesCleared=0
    w.roll=function(n) return n==2 and 2 or 1 end
    w:stepBoss(st,1,pos)
    local b=st.boss
    assert(b.StrikeSkill=="SandCleave" and b.StrikeReach==18 and b.StrikeImpactAt==2.05)
    w:stepBoss(st,2,pos)
    assert(w.players[1].Pets[1].HP==100)
    w:stepBoss(st,2.1,pos)
    w:stepBoss(st,2.2,pos)
    for id=1,7 do assert(w.players[id].Pets[1].HP==(id<=2 and 68 or 100)) end
    assert(not w:isSkillReady(st,"SandCleave",10.99) and w:isSkillReady(st,"SandCleave",11))
    w:stepBoss(st,3,pos)
    assert(b.StrikeSkill=="StaffSlam" and b.StrikeUserId==1)
    pos[1]=st.center+V(17.1,0,0)
    w:stepBoss(st,4,pos)
    assert(w.players[1].Pets[1].HP==68 and w.players[2].Pets[1].HP==68)
    pos[1]=st.center
    w:stepBoss(st,5,pos)
    assert(b.StrikeSkill=="BasicAttack" and b.StrikeImpactAt==5+BossData.Combat.Windup)
    w:stepBoss(st,6,pos)
    assert(w.players[1].Pets[1].HP==42)
end

function cases.anubisDefeatCancelsStrike()
    local w,st,pos,cmd=desertWorld()
    w.roll=function() return 1 end
    w:stepBoss(st,1,pos)
    assert(st.boss.StrikeSkill=="StaffSlam")
    w.players[1].Pets[1].Damage=st.boss.MaxHP
    assert(cmd(1,1.25,"AttackBoss",2,1)=="OK")
    assert(not st.strike and not st.boss.StrikeSkill and not st.boss.StrikeImpactAt)
    w:stepBoss(st,2,pos)
    assert(w.players[2].Pets[1].HP==100)
    w:advance(1.25+Config.IdleEggSeconds+BossData.RespawnSeconds)
    assert(st.boss.Round==2 and not st.boss.StrikeAt and w:isSkillReady(st,"StaffSlam",2))
end

function cases.anubisLeash()
    local w,st=desertWorld()
    local c=st.center
    local spots={[1]=c+V(0,0,-34)}
    local last=c
    for i=0,85 do
        local t=i/10
        if i==23 then spots[1]=c+V(0,0,-36) end
        if i==45 then spots[1]=c+V(0,0,-160) end
        w:stepBoss(st,t,spots)
        local at=w:bossAt(st,t)
        assert((at-last).Magnitude<=1.21 and (st.boss.Path.To-c).Magnitude<=30.01)
        assert((at-c).Magnitude<=30.01 and at.Z > -984)
        if i==21 then assert(at.Z<c.Z-20 and st.pursuit==1) end
        if i>=45 then assert(not st.pursuit) end
        last=at
    end
    assert(BossData.ForestChase.Enter==48 and BossData.DesertChase.Leave==36)
end

function cases.personalGate02()
    local w,st,pos,cmd=desertWorld()
    local gates={-418,-984}
    assert(w:blockedGate(1,-990,gates)==2 and not w:blockedGate(1,-988,gates))
    w.players[4].StagesCleared=0
    assert(w:blockedGate(4,-990,gates)==1)
    assert(cmd(4,1,"AttackBoss",2,1)=="STAGE_LOCKED")
    local threshold=st.boss.MaxHP*BossData.Rewards.UnlockPercent/100
    w.players[1].Pets[1].Damage=threshold-1
    w.players[2].Pets[1].Damage=threshold
    w.players[3].Pets[1].Damage=st.boss.MaxHP
    for i=1,3 do assert(cmd(i,i,"AttackBoss",2,1)=="OK") end
    assert(w.players[1].StagesCleared==1 and w.players[1].Food==0)
    assert(w.players[2].StagesCleared==2 and w.players[2].Food==4)
    assert(w.players[2].Pets[1].Level==3 and w.players[2].Pets[1].XP==60)
    assert(w:blockedGate(1,-990,gates)==2 and not w:blockedGate(2,-990,gates))
    assert(not w:blockedGate(3,-990,gates) and w:blockedGate(5,-990,gates)==2)
    pos[4]=st.eggs[1].Position
    assert(cmd(4,4,"PickUpEgg",st.eggs[1].Id)=="STAGE_LOCKED")
    w:advance(3+Config.IdleEggSeconds+BossData.RespawnSeconds)
    assert(st.boss.Round==2 and not w:blockedGate(2,-990,gates))
    assert(w:blockedGate(1,-990,gates)==2)
end

function cases.desertEggPools()
    local counts={}
    for t=1,100 do
        local kind=Pets.rollEgg(2,t)
        counts[kind]=(counts[kind] or 0)+1
    end
    assert(counts.DuneEgg==60 and counts.OasisEgg==35 and counts.SolarEgg==5)
    for kind, expected in {
        DuneEgg={SunFox=70,SandJackal=25,DuneScorpion=5},
        OasisEgg={DawnStag=70,OasisCobra=25,SunScarab=5},
        SolarEgg={SolarFalcon=100},
    } do
        assert(Pets.ticketCount(2,0,kind)==100)
        for ticket=1,100 do
            local p=Pets.add({Pets={}},ticket,125001,2,0,25,kind)
            expected[p.Species]-=1
            assert(p.EggType==kind and p.OriginStage==2 and p.Mutation=="Silver")
            assert(p.EggOdds==100/counts[kind] and p.Odds==p.EggOdds*p.SpeciesOdds*p.MutationOdds)
        end
        for _,remaining in expected do assert(remaining==0) end
    end
    local p=Pets.add({Pets={}},100,1,2,0,100,"SolarEgg")
    assert(p.Odds==4000 and p.Mutation=="Rainbow" and p.Speed==47 and p.WeightKg==100)
    assert(p.PetScale>1.59 and p.HP==p.MaxHP and p.IncomePerSecond>180)
    assert(not pcall(Pets.ticketCount,1,0,"SolarEgg") and not pcall(Pets.ticketCount,2,0,"DragonEgg"))
end

function cases.desertSixRiders()
    local w,st,pos,cmd=desertWorld()
    local rolls={1,60,61,95,96,100,61,1,100,1,95,61}
    local ix=0
    w.roll=function(n)
        if n==100 and ix<#rolls then ix+=1 return rolls[ix] end
        return n
    end
    w:reward(st,1)
    local eggs=w:snapshot(7,1).Eggs
    assert(#eggs==6)
    local ids={}
    for i,kind in {"DuneEgg","DuneEgg","OasisEgg","OasisEgg","SolarEgg","SolarEgg"} do
        local e=eggs[i]
        assert(not ids[e.Id] and e.Stage==2 and e.EggType==kind and e.SlotIndex==i)
        assert(e.Position==st.sites[i] and e.WeightKg==25)
        ids[e.Id]=true
        pos[i]=e.Position
        assert(cmd(i,2,"PickUpEgg",e.Id)=="OK")
    end
    pos[7]=pos[1]
    assert(cmd(7,3,"AttackCarrier",1,eggs[1].Id)=="OK")
    assert(cmd(7,4,"PickUpEgg",eggs[1].Id)=="OK")
    for i=1,6 do
        local id=i==1 and 7 or i
        pos[id]=w.players[id].Nest.Position
        assert(cmd(id,5,"PlaceEgg",eggs[i].Id)=="OK")
        local saved=w:snapshot(1,5).Riders[id].Nest.Eggs[1]
        assert(saved.EggType==eggs[i].EggType and saved.WeightKg==25)
    end
    w:advance(13.9)
    assert(#w:snapshot(1,13.9).Eggs==0)
    w:advance(14)
    local fresh=w:snapshot(1,14).Eggs
    assert(#fresh==6 and fresh[1].EggType=="OasisEgg")
    for _, e in fresh do assert(not ids[e.Id]) end
    w:advance(20)
    assert(cmd(7,20,"HatchEgg",eggs[1].Id)=="OK")
    assert(w.players[7].Pets[2].Species=="DuneScorpion" and w.players[7].Pets[2].EggType=="DuneEgg")
end

function cases.desertSavesAndLegacy()
    local Store=require(core.Data.NestStore)
    local db={u_1={Capacity=4,Eggs={{Slot=1,Stage=2,WeightKg=3,HatchAt=9}}}}
    function db:UpdateAsync(key,fn)
        local data=fn(self[key])
        if data then self[key]=data end
        return data
    end
    local session=Store.open(db,1,"old",10)
    assert(session and not session.initial.Eggs[1].EggType)
    local nest=session.initial
    for i,kind in {"DuneEgg","OasisEgg","SolarEgg"} do
        table.insert(nest.Eggs,{Stage=2,Slot=i+1,EggType=kind,WeightKg=i*25,HatchAt=9})
    end
    assert(Store.save(session,nest,11,true))
    local restored=Store.open(db,1,"new",12).initial
    local w,_,_,cmd=desertWorld()
    local p=w.players[1]
    p.Nest.Eggs=restored.Eggs
    w.updateNest(p.Nest)
    for i,name in {"FrostFang","DuneScorpion","SunScarab","SolarFalcon"} do
        local egg=p.Nest.Eggs[1]
        assert(egg.Ready and cmd(1,13,"HatchEgg",egg.Id)=="OK")
        local pet=p.Pets[i+1]
        assert(pet.Species==name and pet.EggType==egg.EggType and pet.WeightKg==egg.WeightKg)
    end
    assert(not p.Pets[2].EggOdds and p.Pets[2].Odds==20)
    local legacy={}
    for i=1,100 do
        local name=Pets.add({Pets={}},i,1000000,2,0,1,nil).Species
        legacy[name]=(legacy[name] or 0)+1
    end
    assert(legacy.SunFox==70 and legacy.DawnStag==25 and legacy.FrostFang==5)
    db.u_2={Capacity=1,Eggs={{Stage=2,Slot=1,EggType="DragonEgg",WeightKg=10,HatchAt=9}}}
    assert(not Store.open(db,2,"bad",12) and db.u_2.Eggs[1].EggType=="DragonEgg")
end

function cases.stageTwoGate()
    local pens = {}
    for i = 1,7 do pens[i] = { Id = string.format("Pen_%02d",i), Position = V(i*40,0,120) } end
    local w = Game.new(pens, {V(0,0,0), V(0,0,-160)}, function(limit) return limit end)
    local pos = {}
    local function cmd(id, time, action, ...) return w:command(id, action, time, function(k) return pos[k] end, ...) end
    for id = 1,2 do
        joinWithPet(w,id,0)
        pos[id] = V(0,0,-160)
        assert(cmd(id,0,"MountPet","pet_1") == "OK")
    end
    assert(cmd(1,1,"AttackBoss",2,1) == "STAGE_LOCKED" and cmd(1,1,"AttackBoss",3,1) == "BAD_TARGET")
    pos[1] = V(0,0,0)
    for j = 1,15 do assert(cmd(1,j,"AttackBoss",1,1) == "OK") end
    assert(w.players[1].StagesCleared == 1 and w.players[2].StagesCleared == 0)
    assert(cmd(2,20,"AttackBoss",2,1) == "STAGE_LOCKED")
    pos[1] = V(0,0,-160)
    w.players[1].Pets[1].Damage = BossData.Stages[2].HP-1
    assert(cmd(1,20,"AttackBoss",2,1) == "OK" and w.stages[2].boss.HP == 1)
    assert(cmd(1,21,"AttackBoss",2,1) == "OK" and w.stages[2].boss.CageOpen and w.players[1].StagesCleared == 2)
    assert(w.players[1].Food == 5 and w.stages[1].eggs[1].Status == "Available")
    for slot = 1, 6 do
        assert(w.stages[2].eggs[slot] and w.stages[2].eggs[slot].Status == "Available" and w.stages[2].eggs[slot].SlotIndex == slot)
    end
    assert(w.stages[2].eggs[1].BaseDiameter>0 and w.stages[2].eggs[1].ShellFraction>0)
    pos[1] = w.stages[2].eggs[1].Position
    assert(cmd(1,22,"PickUpEgg","stage02_1") == "OK" and w.stages[1].eggs[1].Status == "Available")
    assert(w:deposit(1,23,w.players[1].Nest.Position,"stage02_1") == "OK")
    assert(w.players[1].Nest.Eggs[1].Stage == 2 and w.players[1].Nest.Eggs[1].WeightKg >= 10)
    -- Stage 2 now follows the same 6-nest refill & close/respawn lifecycle as Stage 1
    assert(not w.stages[2].boss.RespawnAt and w.stages[2].closeAt == 21 + Config.IdleEggSeconds)
    w:advance(22 + Config.ForestRefillSeconds)
    assert(w.stages[2].eggs[1] and w.stages[2].eggs[1].Id == "stage02_7" and w.stages[2].eggs[1].Status == "Available")
    w:advance(23+Config.HatchSeconds)
    assert(cmd(1,23+Config.HatchSeconds,"HatchEgg","stage02_1") == "OK")
    local pet = w.players[1].Pets[2]
    assert(pet.Species == "SolarFalcon" and pet.EggType=="SolarEgg" and pet.Odds == 20 and pet.OriginStage == 2)
    w:advance(21 + Config.IdleEggSeconds)
    assert(not w.stages[2].boss.CageOpen and w.stages[2].boss.RespawnAt == 21 + Config.IdleEggSeconds + BossData.RespawnSeconds)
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

function cases.bossSkillSelectionAndCooldowns()
    -- TotalSkill derivation and contiguous validation
    assert(Game.totalSkills(BossData.Bosses.ForestGolem) == 2)
    assert(Game.totalSkills(BossData.Bosses.DesertAnubis) == 2)
    assert(Game.totalSkills({ Id = "Empty", Skills = {} }) == 0)
    assert(Game.totalSkills({ Id = "None" }) == 0)
    assert(not pcall(Game.totalSkills, { Skills = { [1] = { Id = "A", Cooldown = 1 }, [3] = { Id = "B", Cooldown = 1 } } }))
    assert(not pcall(Game.totalSkills, { Skills = { { Id = "", Cooldown = 1 } } }))
    assert(not pcall(Game.totalSkills, { Skills = { { Id = "A", Cooldown = -1 } } }))

    -- Deterministic dice queue for two-stage selection tests
    local queue, qIdx = {}, 0
    local function setRolls(...)
        queue, qIdx = { ... }, 0
    end
    local function nextRoll(limit)
        qIdx += 1
        local v = queue[qIdx] or limit
        assert(v >= 1 and v <= limit, "roll out of bounds")
        return v
    end
    local pens = { { Id = "Pen_01", Position = V(0, 0, 120) } }
    local w = Game.new(pens, { V(0, 0, 0), V(0, 0, -160) }, nextRoll)
    local st = w.stages[1]

    -- Stage 1: SkillChance = 40 -> 41..100 picks Basic Attack (nil), 1..40 picks Special Skill
    setRolls(41)
    assert(w:selectBossAttack(st, 10) == nil)
    setRolls(100)
    assert(w:selectBossAttack(st, 10) == nil)

    -- Pick skill #1 (HeavyStrike, cd=6) at t=10 -> HeavyStrike on cd until 16, GroundSmash still ready
    setRolls(40, 1)
    local first = w:selectBossAttack(st, 10)
    assert(first and first.Id == "HeavyStrike")
    assert(not w:isSkillReady(st, "HeavyStrike", 15.9))
    assert(w:isSkillReady(st, "GroundSmash", 10))

    -- At t=12, only GroundSmash is available -> Stage 2 picks GroundSmash (cd=10, ready at 22)
    setRolls(1, 1)
    local second = w:selectBossAttack(st, 12)
    assert(second and second.Id == "GroundSmash")
    assert(not w:isSkillReady(st, "GroundSmash", 21.9))

    -- At t=14, both skills are on cooldown -> immediate Basic Attack fallback, no reroll
    setRolls(1)
    assert(w:selectBossAttack(st, 14) == nil and qIdx == 1)

    -- At t=16, HeavyStrike cooldown expires -> can be selected again while GroundSmash is still on cd
    assert(w:isSkillReady(st, "HeavyStrike", 16) and not w:isSkillReady(st, "GroundSmash", 16))
    setRolls(25, 1)
    local third = w:selectBossAttack(st, 16)
    assert(third and third.Id == "HeavyStrike")

    -- Consecutive use of the same skill allowed once its cooldown expires (t=22 -> both ready, pick #1 = HeavyStrike)
    setRolls(10, 1)
    local fourth = w:selectBossAttack(st, 22)
    assert(fourth and fourth.Id == "HeavyStrike")

    -- Zero-skill boss safely falls back to Basic Attack without consuming rolls
    local emptyStage = { tuning = { Id = "NoSkillBoss", SkillChance = 100, Skills = {} }, skillCooldowns = {} }
    setRolls(1)
    assert(w:selectBossAttack(emptyStage, 30) == nil and qIdx == 0)

    -- Equal probability check across available skills (Stage 2 pick index 1 vs 2)
    st.skillCooldowns = {}
    setRolls(1, 2)
    local picked2 = w:selectBossAttack(st, 100)
    assert(picked2 and picked2.Id == "GroundSmash")
end

function cases.bossSkillExecution()
    local queue, qIdx = {}, 0
    local function setRolls(...)
        queue, qIdx = { ... }, 0
    end
    local function nextRoll(limit)
        qIdx += 1
        local v = queue[qIdx] or limit
        return math.clamp(v, 1, limit)
    end
    local pens = {
        { Id = "Pen_01", Position = V(40, 0, 120) },
        { Id = "Pen_02", Position = V(80, 0, 120) },
    }
    local w = Game.new(pens, { V(0, 0, 0), V(0, 0, -160) }, nextRoll)
    joinWithPet(w,1,0)
    joinWithPet(w,2,0)
    local spots = { [1] = V(0, 0, 6), [2] = V(3, 0, 6) }
    local function at(id) return spots[id] end
    assert(w:command(1, "MountPet", 0, at, "pet_1") == "OK")
    assert(w:command(2, "MountPet", 0, at, "pet_1") == "OK")

    -- ForestGolem GroundSmash hits both riders within strike reach
    local st1 = w.stages[1]
    setRolls(1, 2) -- Stage 1: Special Skill (1<=40), Stage 2: #2 GroundSmash
    w:stepBoss(st1, 1, spots)
    assert(st1.lastAttack == "GroundSmash" and st1.boss.StrikeUserId == 1)
    w:stepBoss(st1, 1.6, spots)
    assert(w.players[1].Pets[1].HP == 100 - BossData.Bosses.ForestGolem.Hit)
    assert(w.players[2].Pets[1].HP == 100 - BossData.Bosses.ForestGolem.Hit)

    -- ForestGolem HeavyStrike hits only the locked target (player 1)
    setRolls(1, 1) -- Only HeavyStrike is off cooldown at t=3
    w:stepBoss(st1, 3, spots)
    assert(st1.lastAttack == "HeavyStrike")
    w:stepBoss(st1, 3.6, spots)
    assert(w.players[1].Pets[1].HP == 100 - BossData.Bosses.ForestGolem.Hit * 2)
    assert(w.players[2].Pets[1].HP == 100 - BossData.Bosses.ForestGolem.Hit)

    -- Stage 2 locks on to a single rider. Wind-up and impact share the same skill ID.
    local st2 = w.stages[2]
    w.players[1].StagesCleared, w.players[2].StagesCleared = 1, 1
    local spots2 = { [1]=V(0,0,-154), [2]=V(8,0,-160) }
    setRolls(1,1)
    w:stepBoss(st2,1,spots2)
    local boss=w:snapshot(2,1).Bosses[2]
    assert(boss.BossId=="DesertAnubis" and boss.DisplayName=="Anubis Guardian")
    assert(boss.StrikeSkill=="StaffSlam" and boss.StrikeUserId==1 and boss.StrikeReach==17)
    assert(boss.StrikeImpactAt==1.85 and boss.StrikeAt==1)
    local hp, hp2=w.players[1].Pets[1].HP,w.players[2].Pets[1].HP
    w:stepBoss(st2,1.8,spots2)
    assert(w.players[1].Pets[1].HP==hp)
    w:stepBoss(st2,1.9,spots2)
    assert(w.players[1].Pets[1].HP==hp-46 and w.players[2].Pets[1].HP==hp2)
end

function cases.stageTwoCarryAcrossRounds()
    local pen = {Id="Pen_01", Position=V(0,0,100)}
    local s2Sites = {[1]=V(-14.5,0,-138.5), [6]=V(15.5,0,-181.5)}
    local w = Game.new({pen}, {V(0,0,0), V(0,0,-160)}, function(n) return n end, function() return .5 end, {[2]=s2Sites})
    local p = joinWithPet(w,1,0)
    local stage = w.stages[2]
    p.StagesCleared=1
    assert(not next(stage.eggs))
    w:reward(stage,1)
    assert(stage.eggs[1].Position == s2Sites[1] and stage.eggs[6].Position == s2Sites[6])
    local egg = stage.eggs[1]
    local pos = egg.Position
    local function at() return pos end
    assert(w:command(1,"MountPet",0,at,"pet_1")=="OK")
    assert(w:command(1,"PickUpEgg",2,at,egg.Id)=="OK")
    -- Carrying across arena close & boss respawn preserves the carried egg
    w:advance(1 + Config.IdleEggSeconds + BossData.RespawnSeconds)
    assert(stage.boss.Round==2 and p.CarriedEggId==egg.Id and egg.EggType=="SolarEgg")
    local snap=w:snapshot(1, 1 + Config.IdleEggSeconds + BossData.RespawnSeconds)
    assert(#snap.Eggs==1 and snap.Eggs[1].Id==egg.Id and snap.Eggs[1].Status=="Carried")
    pos=pen.Position
    local placeTime = 2 + Config.IdleEggSeconds + BossData.RespawnSeconds
    assert(w:command(1,"PlaceEgg",placeTime,at,egg.Id)=="OK")
    assert(#w:snapshot(1,placeTime).Eggs==0 and p.Nest.Eggs[1].WeightKg==25)
    assert(w:command(1,"HatchEgg",placeTime + Config.HatchSeconds,at,egg.Id)=="OK")
    assert(p.Pets[2].Species=="SolarFalcon" and p.Pets[2].EggType=="SolarEgg" and p.Pets[2].Odds==20)
end

function cases.forestSiteOverrides()
    local sites={[2]=V(20,0,-279), [5]=V(-12,0,-335)}
    local center=V(.5,0,-309.5)
    local w=Game.new({},center,function(n) return n end,function() return 1 end,sites)
    local st=w.stages[1]
    assert(w:bossAt(st,0)==center and not next(st.eggs))
    w:reward(st,1)
    assert(st.eggs[2].Position==sites[2] and st.eggs[5].Position==sites[5])
    assert(st.eggs[3].Position==center+V(-27,0,0))
    assert(st.eggs[3].WeightKg==10)
    w:advance(1+Config.IdleEggSeconds)
    assert(not next(st.eggs) and not st.boss.CageOpen)
end

function cases.starterChoiceAndForest()
    local tutorial = require(core.Services.Tutorial.TutorialService)
    local w=Game.new({{Id="Pen_01",Position=V(0,0,0)}},V(0,0,-100),function(n) return n end)
    local id=-7001
    local p=w:join(id,0)
    assert(#p.Pets==0)
    tutorial.initPlayer(id,false)
    assert(tutorial.chooseStarterPet(w,id,"Phoenix")=="INVALID_STARTER")
    assert(tutorial.chooseStarterPet(w,id,"Cat")=="OK")
    assert(p.Pets[1].Species=="Cat" and p.Pets[1].OriginStage==0 and p.Pets[1].PetScale==1)
    assert(tutorial.chooseStarterPet(w,id,"Puppy")=="ALREADY_SELECTED")
    local pet=Pets.add(p,1,1,1,0,100,"DragonEgg")
    assert(pet.Species=="BabyDragon" and pet.Mutation=="Rainbow" and pet.PetScale>1)
    assert(#p.Pets==2 and p.Pets[1].SellPrice==0)
    tutorial.removePlayer(id)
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

