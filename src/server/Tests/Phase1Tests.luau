-- Run on the Server during Studio Play. No real players or data stores required.
local core = script.Parent.Parent
local Game = require(core.World.Phase1)
local Guard = require(core.Network.Guard)
local Config = require(core.Data.Phase1Config)
local BossData = require(core.Data.BossData)
local Pets = require(core.Features.Pets.Pets)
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
    local Store = require(core.Persistence.NestStore)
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
    local W=require(game.ReplicatedStorage.Shared.Math.EggWeight)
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
    local W=require(game.ReplicatedStorage.Shared.Math.EggWeight)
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
    local W=require(game.ReplicatedStorage.Shared.Math.EggWeight)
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
    local Weight = require(game.ReplicatedStorage.Shared.Math.EggWeight)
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
    local W=require(game.ReplicatedStorage.Shared.Math.EggWeight)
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
    local Weight=require(game.ReplicatedStorage.Shared.Math.EggWeight)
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
    local price=Config.DummyPrices
    assert(#price==#Config.DummyGains-1)
    for i=2,#price do assert(price[i]>price[i-1]) end
    p.Coins=price[1]-1
    assert(cmd(1,0,"UpgradeDummy",1)=="NO_COINS" and p.Nest.DummyLevel==1)
    p.Coins=price[1]+price[2]+price[3]+price[4]
    local left=p.Coins-price[1]
    pos[1]=p.Nest.DummyPosition
    assert(cmd(1,0,"TrainPet","pet_1")=="OK")
    assert(cmd(1,0,"UpgradeDummy",1)=="OK" and p.Coins==left)
    assert(cmd(1,0,"UpgradeDummy",1)=="UNCHANGED" and p.Coins==left)
    pos[1]=p.Training.Spot
    assert(cmd(1,.9,"StrikeDummy")=="OK")
    assert(p.Pets[1].XP==8)
    assert(cmd(1,10.25,"StrikeDummy")=="OK")
    assert(p.Pets[1].XP==16)
    for i=2,4 do assert(cmd(1,31,"UpgradeDummy",i)=="OK") end
    assert(p.Coins==0 and p.DummyGain==26 and not p.NextGain and cmd(1,32,"UpgradeDummy",5)=="MAX_LEVEL")
end

function cases.penBoundaryAndSlots()
    local w,pos,cmd=won()
    local p=w.players[1]
    local price=Config.HousePrices
    assert(#price==3 and price[1]<price[2] and price[2]<price[3])
    p.Coins=price[1]-1
    assert(cmd(1,16,"UpgradeHouse",1)=="NO_COINS" and p.Nest.Capacity==1)
    p.Coins=price[1]+price[2]+price[3]
    local pen=w.pens[1]
    pen.Bounds=CFrame.new(pen.Position)*CFrame.Angles(0,.77,0)
    pen.Size=V(86,5,74)
    assert(cmd(1,16,"UpgradeHouse",1)=="OK" and p.Coins==price[2]+price[3])
    assert(cmd(1,16,"UpgradeHouse",1)=="UNCHANGED" and p.Coins==price[2]+price[3])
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
    assert(p.Nest.Capacity==4 and p.Coins==0 and cmd(1,52,"UpgradeHouse",4)=="MAX_LEVEL")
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

function cases.petsLuckMath()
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

function cases.neckCharmCatalog()
    local Catalog=require(game.ReplicatedStorage.Shared.Catalog.CharmCatalog)
    local seen,price,strength={},0,0
    for _,item in Catalog.List do
        -- Ids travel through the Guard, so they must be plain tokens.
        assert(not seen[item.Id] and Guard.new():check(1,0,"BuyNeckCharm","r",item.Id)=="OK")
        seen[item.Id]=true
        assert(Catalog.get(item.Id)==item and item.Price>price)
        local expected=0
        for _,kind in item.Dice do
            local die=Catalog.Dice[kind]
            local sum=0
            for face=die.Min,die.Max do sum+=face end
            expected+=math.log(sum/(die.Max-die.Min+1))
        end
        -- Paying more always buys better dice.
        assert(expected>strength,item.Id)
        price,strength=item.Price,expected
    end
    assert(not Catalog.get("Nope") and not Catalog.get(nil))
    assert(Catalog.luck({6,6,4,3,2,3,5,3})==38880)
    assert(Catalog.weightBoost(1)==1 and Catalog.mutationBoost(1)==1)
    assert(Catalog.weightBoost(144)==12 and math.abs(Catalog.mutationBoost(36)-2)<1e-9)
end

function cases.neckCharmShop()
    local w,_,cmd=setup()
    local p=w.players[1]
    assert(#p.NeckCharms==0 and not p.NeckCharm)
    assert(cmd(1,1,"BuyNeckCharm","LuckyAcorn")=="NO_COINS" and #p.NeckCharms==0)
    p.Coins=260
    assert(cmd(1,1,"BuyNeckCharm","Nope")=="BAD_REQUEST" and p.Coins==260)
    assert(cmd(1,1,"EquipNeckCharm","PawTag")=="NO_CHARM")
    local before=w.revision
    assert(cmd(1,1,"BuyNeckCharm","PawTag")=="OK" and p.Coins==160 and p.NeckCharm=="PawTag")
    -- Everyone sees the neck, nobody else sees the wallet or the collection.
    assert(w:needsSnapshot(2,before))
    local other=w:snapshot(2,1)
    assert(other.Riders[1].NeckCharm=="PawTag" and not other.Riders[1].NeckCharms and #other.Player.NeckCharms==0)
    assert(cmd(1,2,"BuyNeckCharm","PawTag")=="ALREADY_OWNED" and p.Coins==160)
    assert(cmd(1,2,"BuyNeckCharm","LuckyAcorn")=="OK" and p.Coins==110 and w:snapshot(1,2).Player.NeckCharm=="LuckyAcorn")
    assert(cmd(1,3,"EquipNeckCharm","LuckyAcorn")=="UNCHANGED")
    assert(cmd(1,3,"EquipNeckCharm","PawTag")=="OK" and p.NeckCharm=="PawTag" and #p.NeckCharms==2 and p.Coins==110)
    local g=Guard.new()
    assert(g:check(1,0,"BuyNeckCharm","a","PawTag",0)=="BAD_REQUEST" and g:check(1,0,"BuyNeckCharm","b",7)=="BAD_REQUEST")
    assert(g:check(1,0,"EquipNeckCharm","c",{})=="BAD_REQUEST" and g:check(1,0,"EquipNeckCharm","d","PawTag")=="OK")
end

function cases.neckCharmDice()
    local Catalog=require(game.ReplicatedStorage.Shared.Catalog.CharmCatalog)
    local NeckCharms=require(core.Features.NeckCharms.NeckCharms)
    -- Every die covers exactly its own faces.
    for _,row in {{"LuckyAcorn",1,6},{"PawTag",2,6}} do
        local faces={}
        for ticket=1,row[3]-row[2]+1 do
            local throw=NeckCharms.roll({NeckCharm=row[1]},function(limit)
                assert(limit==row[3]-row[2]+1)
                return ticket
            end)
            assert(#throw.Values==1 and throw.Luck==throw.Values[1])
            faces[throw.Values[1]]=true
        end
        for face=1,6 do assert((faces[face]==true)==(face>=row[2] and face<=row[3])) end
    end
    local lowest=NeckCharms.roll({NeckCharm="DragonSoul"},function() return 1 end)
    assert(#lowest.Values==8 and lowest.Luck==4*4*2^6 and lowest.CharmId=="DragonSoul")
    assert(not NeckCharms.roll({},function() error("no charm, no throw") end))
    -- Dice widen the Gold+ tickets, Silver keeps its 30%.
    for _,luck in {1,36,38880} do
        local boost=Catalog.mutationBoost(luck)
        local edge=math.round(5000*boost)+math.round(20000*boost)+math.round(100000*boost)
        local function draw(ticket) return Pets.add({Pets={}},1,ticket,1,0,1,"PhoenixEgg",boost).Mutation end
        assert(draw(edge)=="Gold" and draw(edge+1)=="Silver" and draw(math.round(5000*boost))=="Rainbow")
        assert(draw(edge+300000)=="Silver" and draw(edge+300001)==nil)
    end
    -- Past 100% only the common end is squeezed out.
    assert(Pets.add({Pets={}},1,1000000,1,100,1,"PhoenixEgg",5).Mutation=="Gold")
end

function cases.neckCharmHatch()
    local Catalog=require(game.ReplicatedStorage.Shared.Catalog.CharmCatalog)
    local w,_,cmd=setup()
    local p=w.players[1]
    local function hatch(now)
        p.Nest.Eggs={{Id="egg_"..now,Slot=1,Stage=1,EggType="PhoenixEgg",EggOdds=50,WeightKg=25,HatchAt=0}}
        assert(cmd(1,now,"HatchEgg","egg_"..now)=="OK")
        return p.Pets[#p.Pets]
    end
    local plain=hatch(1)
    assert(plain.WeightKg==25 and not p.LastRoll and not plain.Mutation)
    p.Coins=350
    assert(cmd(1,2,"BuyNeckCharm","CloverLeaf")=="OK")
    -- The fixture always rolls the top face: 6 x 6.
    local lucky=hatch(3)
    assert(p.LastRoll.PetId==lucky.Id and p.LastRoll.CharmId=="CloverLeaf" and p.LastRoll.Luck==36)
    assert(#p.LastRoll.Values==2 and p.LastRoll.Values[1]==6)
    assert(lucky.WeightKg==25*Catalog.weightBoost(36) and lucky.PetScale>plain.PetScale)
    assert(lucky.IncomePerSecond>plain.IncomePerSecond and lucky.Speed==plain.Speed)
    assert(lucky.Odds==plain.Odds and w:snapshot(1,3).Player.LastRoll==p.LastRoll)
    -- Private to the owner.
    assert(not w:snapshot(2,3).Riders[1].LastRoll and not w:snapshot(2,3).Player.LastRoll)
end

function cases.petLimit()
    local max=require(game.ReplicatedStorage.Shared.Catalog.PetLimits).MaxPets
    local w,_,cmd=setup()
    local p=w.players[1]
    while #p.Pets<max-1 do Pets.add(p) end
    p.Nest.Eggs={
        {Id="egg_a",Slot=1,Stage=1,EggType="PhoenixEgg",EggOdds=50,WeightKg=1,HatchAt=0},
        {Id="egg_b",Slot=2,Stage=1,EggType="PhoenixEgg",EggOdds=50,WeightKg=1,HatchAt=0},
    }
    assert(cmd(1,1,"HatchEgg","egg_a")=="OK" and #p.Pets==max)
    -- Full: the egg stays in the nest, and no dice are thrown for it.
    p.NeckCharm="CloverLeaf"
    assert(cmd(1,2,"HatchEgg","egg_b")=="PET_LIMIT" and #p.Pets==max)
    assert(#p.Nest.Eggs==1 and p.Nest.Eggs[1].Id=="egg_b" and not p.LastRoll)
    p.NeckCharm=nil
    -- Another player is not affected, and room for one pet is enough.
    w.players[2].Nest.Eggs={{Id="egg_c",Slot=1,Stage=1,EggType="PhoenixEgg",EggOdds=50,WeightKg=1,HatchAt=0}}
    assert(cmd(2,2,"HatchEgg","egg_c")=="OK")
    table.remove(p.Pets)
    assert(cmd(1,3,"HatchEgg","egg_b")=="OK" and #p.Pets==max and #p.Nest.Eggs==0)
end

function cases.adminTools()
    local Admin=require(core.Features.Admin.Admin)
    local dev=2417311913
    local w=Game.new({{Id="Pen_01",Position=V(0,0,120)},{Id="Pen_02",Position=V(40,0,120)}},{V(0,0,0),V(0,0,-160)},function(limit) return limit end)
    local p,guest=joinWithPet(w,dev,0),joinWithPet(w,5,0)
    local moved
    local function run(who,...) return Admin.run(w,who,10,function(spot) moved=spot return "OK" end,...) end
    -- Guests get nothing from any command.
    for _,op in {"coins","food","pet","egg","house","dummy","stage","bosshp","bossrespawn","tp","reset","clearpets"} do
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
    assert(run(dev,"egg","DragonEgg",2)=="BAD_REQUEST" and run(dev,"egg","Other",1)=="BAD_REQUEST")
    for _,kind in {"MeadowEgg","FrostwoodEgg","DragonEgg","PhoenixEgg"} do
        assert(run(dev,"egg",kind,1)=="OK")
        local egg=p.Nest.Eggs[4]
        assert(egg.BaseDiameter>0 and egg.ShellFraction>0)
        assert(egg.WeightKg>=10 and egg.EggType==kind and egg.EggOdds==Pets.eggOdds(kind))
        assert(w:command(dev,"HatchEgg",11,function() return V(0,0,0) end,egg.Id)=="OK")
        assert(p.Pets[#p.Pets].EggType==kind)
    end
    assert(run(dev,"tp","boss2",0)=="STAGE_LOCKED" and run(dev,"stage","-",1)=="OK" and run(dev,"tp","boss2",0)=="OK" and moved.Z==-133)
    assert(run(dev,"bosshp","-",2)=="OK" and w.stages[2].boss.HP==1)
    assert(run(dev,"bossrespawn","-",2)=="OK" and w.stages[2].boss.HP==1200 and w.stages[2].boss.Round==2)
    assert(run(dev,"clearpets","-",0)=="OK")
    for _,pet in p.Pets do assert(pet.OriginStage==0) end
    p.Coins=100
    assert(w:command(dev,"BuyNeckCharm",12,function() return V(0,0,0) end,"PawTag")=="OK" and p.NeckCharm=="PawTag")
    assert(run(dev,"reset","-",0)=="OK" and p.StagesCleared==0 and p.Nest.Capacity==1 and #p.Nest.Eggs==0)
    assert(#p.NeckCharms==0 and not p.NeckCharm)
    assert(run(dev,"nonsense","-",0)=="BAD_REQUEST")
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
    w.players[1].Pets[1].Damage = 1199
    assert(cmd(1,20,"AttackBoss",2,1) == "OK" and w.stages[2].boss.HP == 1)
    assert(cmd(1,21,"AttackBoss",2,1) == "OK" and w.stages[2].boss.CageOpen and w.players[1].StagesCleared == 2)
    assert(w.players[1].Food == 4 and w.stages[1].eggs[1].Status == "Available")
    assert(w.stages[2].eggs[1].BaseDiameter>0 and w.stages[2].eggs[1].ShellFraction>0)
    pos[1] = w.stages[2].eggs[1].Position
    assert(cmd(1,22,"PickUpEgg","stage02_1") == "OK" and w.stages[1].eggs[1].Status == "Available")
    assert(w:deposit(1,23,w.players[1].Nest.Position,"stage02_1") == "OK")
    assert(w.players[1].Nest.Eggs[1].Stage == 2 and w.players[1].Nest.Eggs[1].WeightKg >= 10)
    assert(w.stages[2].boss.RespawnAt == 21+BossData.RespawnSeconds and w.stages[1].boss.RespawnAt == 15+Config.IdleEggSeconds+BossData.RespawnSeconds)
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

function cases.bossSkillSelectionAndCooldowns()
    -- TotalSkill derivation and contiguous validation
    assert(Game.totalSkills(BossData.Bosses.ForestGolem) == 2)
    assert(Game.totalSkills(BossData.Bosses.FrostDragon) == 1)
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

    -- FrostDragon (Stage 2) IceProjectile executes cleanly
    local st2 = w.stages[2]
    local spots2 = { [1] = V(0, 0, -154) }
    setRolls(1, 1) -- Stage 1: Special Skill, Stage 2: #1 IceProjectile
    w:stepBoss(st2, 1, spots2)
    assert(st2.lastAttack == "IceProjectile")
    local hpBefore = w.players[1].Pets[1].HP
    w:stepBoss(st2, 1.6, spots2)
    assert(w.players[1].Pets[1].HP == hpBefore - BossData.Bosses.FrostDragon.Hit)
end

function cases.stageTwoCarryAcrossRounds()
    local pen = {Id="Pen_01", Position=V(0,0,100)}
    local w = Game.new({pen}, {V(0,0,0), V(0,0,-160)}, function(n) return n end, function() return .5 end)
    local p = joinWithPet(w,1,0)
    local stage = w.stages[2]
    local egg = stage.eggs[1]
    local pos = egg.Position
    local function at() return pos end
    assert(w:command(1,"MountPet",0,at,"pet_1")=="OK")
    w:reward(stage,1)
    assert(w:command(1,"PickUpEgg",2,at,egg.Id)=="OK")
    w:advance(1+BossData.RespawnSeconds)
    assert(stage.boss.Round==2 and stage.eggs[1].Id~=egg.Id and stage.eggs[1].Status=="Locked")
    local snap=w:snapshot(1,14)
    assert(#snap.Eggs==2 and p.CarriedEggId==egg.Id and not egg.EggType)
    pos=pen.Position
    assert(w:command(1,"PlaceEgg",15,at,egg.Id)=="OK")
    assert(#w:snapshot(1,15).Eggs==1 and p.Nest.Eggs[1].WeightKg==25)
    assert(w:command(1,"HatchEgg",30,at,egg.Id)=="OK")
    assert(p.Pets[2].Species=="FrostFang" and not p.Pets[2].EggType and p.Pets[2].Odds==20)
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
    local tutorial = require(core.Features.Tutorial.TutorialService)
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

function cases.modularPetDataRegistry()
    local PetData = require(core.Data.PetData)
    local SpeciesData = require(core.Data.PetData.SpeciesData)
    local Stage0 = require(core.Data.PetData.Stages.Stage0)
    local Stage1 = require(core.Data.PetData.Stages.Stage1)
    local Stage2 = require(core.Data.PetData.Stages.Stage2)
    local TutorialService = require(core.Features.Tutorial.TutorialService)

    -- 1. Exact SpeciesOrder and PetIndex catalog ordering (1..14)
    local expectedOrder = {
        "Fennec", "SunFox", "DawnStag", "FrostFang",
        "Puppy", "Cat", "Bunny", "Fox", "Wolf", "Bear",
        "GoldenLion", "FrostWolf", "BabyDragon", "Phoenix",
    }
    assert(#PetData.SpeciesOrder == #expectedOrder)
    for i, name in expectedOrder do
        assert(PetData.SpeciesOrder[i] == name, "SpeciesOrder mismatch at " .. i)
    end
    local idxPlayer = { Pets = {} }
    local catalog = Pets.initIndex(idxPlayer)
    assert(#catalog == #expectedOrder)
    local expectedStages = {
        Fennec = 0,
        SunFox = 2, DawnStag = 2, FrostFang = 2,
        Puppy = 1, Cat = 1, Bunny = 1, Fox = 1, Wolf = 1, Bear = 1,
        GoldenLion = 1, FrostWolf = 1, BabyDragon = 1, Phoenix = 1,
    }
    for i, name in expectedOrder do
        assert(catalog[i].Species == name, "PetIndex order mismatch at " .. i)
        assert(catalog[i].Stage == expectedStages[name], "PetIndex stage mismatch for " .. name)
        assert(PetData.getStageForSpecies(name) == expectedStages[name], "Stage mapping mismatch for " .. name)
    end

    -- 2. No missing or duplicate species assignments across stages
    local assigned = {}
    local assignedCount = 0
    for _, stageId in PetData.StageOrder do
        local st = PetData.getStage(stageId)
        assert(st ~= nil and st.Stage == stageId)
        for _, name in st.SpeciesOrder do
            assert(SpeciesData.Species[name] ~= nil, "Missing in SpeciesData: " .. name)
            assert(assigned[name] == nil, "Duplicate stage species: " .. name)
            assigned[name] = stageId
            assignedCount += 1
        end
    end
    local totalSpeciesData = 0
    for name in SpeciesData.Species do
        assert(assigned[name] ~= nil, "Unassigned species: " .. name)
        totalSpeciesData += 1
    end
    assert(assignedCount == 14 and totalSpeciesData == 14)

    -- 3. Forest (Stage 1) egg spawn and species hatch probabilities
    assert(Stage1.EggMode == "Typed" and Stage1.EggWeightTotal == 100 and Stage1.SpeciesWeightTotal == 100)
    local expectedForestWeights = { MeadowEgg = 52, FrostwoodEgg = 43, DragonEgg = 3, PhoenixEgg = 2 }
    local forestSum = 0
    for i, eggType in { "MeadowEgg", "FrostwoodEgg", "DragonEgg", "PhoenixEgg" } do
        assert(Stage1.EggOrder[i] == eggType and PetData.ForestOrder[i] == eggType)
        local w, total = PetData.getEggWeight(eggType)
        assert(w == expectedForestWeights[eggType] and total == 100)
        assert(PetData.ForestWeights[eggType] == expectedForestWeights[eggType])
        assert(PetData.getStageForEgg(eggType) == 1)
        forestSum += w
    end
    assert(forestSum == 100)
    local expectedForestPools = {
        MeadowEgg = { order = { "Puppy", "Bunny", "Bear", "GoldenLion" }, weights = { Puppy = 55, Bunny = 28, Bear = 13, GoldenLion = 4 } },
        FrostwoodEgg = { order = { "Cat", "Fox", "Wolf", "FrostWolf" }, weights = { Cat = 55, Fox = 28, Wolf = 13, FrostWolf = 4 } },
        DragonEgg = { order = { "BabyDragon" }, weights = { BabyDragon = 100 } },
        PhoenixEgg = { order = { "Phoenix" }, weights = { Phoenix = 100 } },
    }
    for eggType, exp in expectedForestPools do
        local cfg, resolved = PetData.getEggConfig(1, eggType)
        assert(cfg ~= nil and resolved == eggType)
        local poolSum = 0
        assert(#cfg.SpeciesOrder == #exp.order)
        for i, sp in exp.order do
            assert(cfg.SpeciesOrder[i] == sp and cfg.SpeciesWeights[sp] == exp.weights[sp])
            poolSum += cfg.SpeciesWeights[sp]
        end
        assert(poolSum == 100)
    end

    -- 4. Stage 2 direct/untyped egg behavior (EggType == nil, EggOdds == nil, exact Luck weights)
    assert(Stage2.EggMode == "Direct" and #Stage2.EggOrder == 0 and next(Stage2.Eggs) == nil)
    local s2Pool, s2Type = PetData.getEggConfig(2, nil)
    assert(s2Pool == Stage2.DirectPool and s2Type == nil)
    assert(s2Pool.SpeciesOrder[1] == "SunFox" and s2Pool.SpeciesOrder[2] == "DawnStag" and s2Pool.SpeciesOrder[3] == "FrostFang")
    assert(s2Pool.SpeciesWeights.SunFox == 70 and s2Pool.SpeciesWeights.DawnStag == 25 and s2Pool.SpeciesWeights.FrostFang == 5)
    assert(Pets.ticketCount(2, 0) == 100 and Pets.ticketCount(2, 50) == 70 * 100 + 25 * 150 + 5 * 150)
    local s2Counts = { SunFox = 0, DawnStag = 0, FrostFang = 0 }
    for ticket = 1, 100 do
        local rolled = Pets.add({ Pets = {} }, ticket, 1000000, 2, 0, 1)
        assert(rolled.OriginStage == 2 and rolled.EggType == nil and rolled.EggOdds == nil)
        s2Counts[rolled.Species] += 1
    end
    assert(s2Counts.SunFox == 70 and s2Counts.DawnStag == 25 and s2Counts.FrostFang == 5)
    local grantedS2 = Pets.grant({ Pets = {} }, "FrostFang", nil)
    assert(grantedS2.Species == "FrostFang" and grantedS2.OriginStage == 2 and grantedS2.EggType == nil and grantedS2.EggOdds == nil and grantedS2.Odds == 20)

    -- 5. Starter Fennec & Tutorial selectable starters
    assert(Stage0.EggMode == "None" and PetData.getDefaultStarterSpecies() == "Fennec")
    local fennec = Pets.add({ Pets = {} })
    assert(fennec.Species == "Fennec" and fennec.OriginStage == 0 and fennec.SellPrice == 0 and fennec.EggType == nil and fennec.Odds == nil)
    local starterOpts = TutorialService.getStarterOptions()
    assert(#starterOpts == 3 and starterOpts[1].Species == "Puppy" and starterOpts[2].Species == "Cat" and starterOpts[3].Species == "Bunny")
    assert(starterOpts[1].HP == 110 and starterOpts[1].ATK == 22 and starterOpts[1].Money == 2)
    assert(starterOpts[3].HP == 115 and starterOpts[3].ATK == 24 and starterOpts[3].Money == 3)

    -- 6. Mutations, Rewards, MutationTicket, and Samples unchanged
    assert(PetData.VariantOrder[1] == "Rainbow" and PetData.VariantOrder[4] == "Silver")
    assert(PetData.Variants.Rainbow.Tickets == 5000 and PetData.Variants.Rainbow.HP == 3.20 and PetData.Variants.Rainbow.Income == 10)
    assert(PetData.Variants.Diamond.Tickets == 20000 and PetData.Variants.Gold.Tickets == 100000 and PetData.Variants.Silver.Tickets == 300000)
    assert(PetData.MutationTicket.Rainbow == 1 and PetData.MutationTicket.Diamond == 6000 and PetData.MutationTicket.Gold == 26000 and PetData.MutationTicket.Silver == 126000)
    assert(PetData.Rewards.Starter.Coins == 25 and PetData.Rewards.Starter.Food == 1)
    assert(PetData.Rewards.Common.Coins == 50 and PetData.Rewards.Uncommon.Coins == 80 and PetData.Rewards.Rare.Coins == 150)
    assert(PetData.Rewards.Epic.Coins == 300 and PetData.Rewards.Legendary.Coins == 600 and PetData.Rewards.Legendary.Food == 10)
    assert(#PetData.Samples == 4 and PetData.Samples[1].Species == "GoldenLion" and PetData.Samples[4].Species == "Puppy")

    -- 7. Deep-freeze verification across registry and leaf static modules
    local function assertFrozenRecursive(tbl, label)
        assert(table.isfrozen(tbl), "Not frozen: " .. label)
        for k, v in tbl do
            if type(v) == "table" then
                assertFrozenRecursive(v, label .. "." .. tostring(k))
            end
        end
    end
    assertFrozenRecursive(PetData, "PetData")
    assertFrozenRecursive(SpeciesData, "SpeciesData")
    assertFrozenRecursive(Stage0, "Stage0")
    assertFrozenRecursive(Stage1, "Stage1")
    assertFrozenRecursive(Stage2, "Stage2")
    assert(not pcall(function() (PetData :: any).Injected = true end))
    assert(not pcall(function() (Stage1.Eggs.MeadowEgg.SpeciesWeights :: any).Puppy = 99 end))
    assert(not pcall(function() (SpeciesData.Species.Fennec :: any).HP = 999 end))
end

function cases.stageBuilderAndValidation()
    local PetData = require(core.Data.PetData)
    local SpeciesData = require(core.Data.PetData.SpeciesData)
    local StageBuilder = require(core.Data.PetData.StageBuilder)
    local Stage0 = require(core.Data.PetData.Stages.Stage0)
    local Stage1 = require(core.Data.PetData.Stages.Stage1)
    local Stage2 = require(core.Data.PetData.Stages.Stage2)

    local function cloneSpeciesData(extraNames)
        local map = {}
        for k, v in SpeciesData.Species do map[k] = v end
        for _, name in extraNames or {} do
            map[name] = table.freeze({ Rarity = "Common", Speed = 30, Damage = 20, HP = 100, IncomePerSecond = 2 })
        end
        return table.freeze({ Species = table.freeze(map) })
    end

    local function makePool(names, total)
        local target = total or 100
        local base = math.floor(target / #names)
        local rem = target - base * #names
        local pool = {}
        for i, name in names do
            table.insert(pool, { Species = name, Weight = base + (i == 1 and rem or 0) })
        end
        return pool
    end

    -- 1-6. Typed, Direct, and No-Egg Stage generation + automatic EggOrder, SpeciesWeights, WeightTotal
    local typedInput = {
        Stage = 3,
        Id = "Canyon",
        Name = "Canyon",
        EggMode = "Typed",
        DefaultEggType = "AlphaEgg",
        WeightPolicy = "Percentage",
        SpeciesOrder = { "MockC", "MockA", "MockD", "MockB" }, -- deliberately different from Egg pool order
        Eggs = {
            {
                Id = "AlphaEgg",
                Weight = 65,
                Pool = {
                    { Species = "MockA", Weight = 75 },
                    { Species = "MockB", Weight = 25 },
                },
            },
            {
                Id = "BetaEgg",
                Weight = 35,
                Pool = {
                    { Species = "MockC", Weight = 40 },
                    { Species = "MockD", Weight = 60 },
                },
            },
        },
    }
    local mockSp4 = cloneSpeciesData({ "MockA", "MockB", "MockC", "MockD" })
    local builtTyped = StageBuilder.create(typedInput, { speciesData = mockSp4 })
    assert(builtTyped.Stage == 3 and builtTyped.Id == "Canyon" and builtTyped.Name == "Canyon")
    assert(builtTyped.EggMode == "Typed" and builtTyped.DefaultEggType == "AlphaEgg")
    assert(builtTyped.EggWeightTotal == 100 and builtTyped.SpeciesWeightTotal == 100)
    assert(builtTyped.EggOrder[1] == "AlphaEgg" and builtTyped.EggOrder[2] == "BetaEgg" and #builtTyped.EggOrder == 2)
    assert(builtTyped.Eggs.AlphaEgg.Weight == 65 and builtTyped.Eggs.AlphaEgg.WeightTotal == 100)
    assert(builtTyped.Eggs.AlphaEgg.SpeciesOrder[1] == "MockA" and builtTyped.Eggs.AlphaEgg.SpeciesOrder[2] == "MockB")
    assert(builtTyped.Eggs.AlphaEgg.SpeciesWeights.MockA == 75 and builtTyped.Eggs.AlphaEgg.SpeciesWeights.MockB == 25)
    assert(builtTyped.Eggs.BetaEgg.Weight == 35 and builtTyped.Eggs.BetaEgg.WeightTotal == 100)
    assert(builtTyped.Eggs.BetaEgg.SpeciesWeights.MockC == 40 and builtTyped.Eggs.BetaEgg.SpeciesWeights.MockD == 60)
    -- 7. Explicit SpeciesOrder preserved verbatim (not derived from Egg pool sequence)
    assert(builtTyped.SpeciesOrder[1] == "MockC" and builtTyped.SpeciesOrder[2] == "MockA" and builtTyped.SpeciesOrder[3] == "MockD" and builtTyped.SpeciesOrder[4] == "MockB")
    -- Source input table must NOT be mutated or frozen by StageBuilder.create
    assert(not table.isfrozen(typedInput) and not table.isfrozen(typedInput.Eggs) and not table.isfrozen(typedInput.SpeciesOrder))
    -- 16. Generated Typed Stage is recursively deep-frozen
    StageBuilder.assertDeepFrozen(builtTyped, "builtTyped")
    assert(not pcall(function() (builtTyped.Eggs.AlphaEgg.SpeciesWeights :: any).MockA = 1 end))
    assert(not pcall(function() (builtTyped.EggOrder :: any)[3] = "Extra" end))

    -- Direct / Untyped Stage generation
    local builtDirect = StageBuilder.create({
        Stage = 4,
        Id = "Tundra",
        Name = "Tundra",
        EggMode = "Direct",
        WeightPolicy = "Percentage",
        SpeciesOrder = { "MockA", "MockB" },
        Pool = {
            { Species = "MockA", Weight = 80 },
            { Species = "MockB", Weight = 20 },
        },
    }, { speciesData = mockSp4 })
    assert(builtDirect.EggMode == "Direct" and builtDirect.DefaultEggType == nil and builtDirect.EggWeightTotal == nil)
    assert(#builtDirect.EggOrder == 0 and next(builtDirect.Eggs) == nil)
    assert(builtDirect.SpeciesWeightTotal == 100 and builtDirect.DirectPool.WeightTotal == 100)
    assert(builtDirect.DirectPool.SpeciesOrder[1] == "MockA" and builtDirect.DirectPool.SpeciesWeights.MockA == 80 and builtDirect.DirectPool.SpeciesWeights.MockB == 20)
    StageBuilder.assertDeepFrozen(builtDirect, "builtDirect")

    -- No-Egg Stage generation
    local builtNone = StageBuilder.create({
        Stage = 0,
        Id = "Starter",
        Name = "Starter",
        EggMode = "None",
        DefaultStarterSpecies = "Fennec",
        SpeciesOrder = { "Fennec", "MockA" },
    }, { speciesData = mockSp4 })
    assert(builtNone.EggMode == "None" and builtNone.DefaultStarterSpecies == "Fennec" and builtNone.DirectPool == nil)
    assert(#builtNone.EggOrder == 0 and next(builtNone.Eggs) == nil and builtNone.EggWeightTotal == nil and builtNone.SpeciesWeightTotal == nil)
    StageBuilder.assertDeepFrozen(builtNone, "builtNone")

    -- Omitted SpeciesOrder must be rejected
    local okNoOrder = pcall(StageBuilder.create, {
        Stage = 3, Id = "Bad", Name = "Bad", EggMode = "Direct",
        Pool = { { Species = "MockA", Weight = 100 } },
    }, { speciesData = mockSp4 })
    assert(not okNoOrder, "Omitted SpeciesOrder must be rejected")

    -- 8. Duplicate Egg ID rejected
    local okDupEgg = pcall(StageBuilder.create, {
        Stage = 3, Id = "DupEgg", Name = "DupEgg", EggMode = "Typed", WeightPolicy = "Percentage",
        SpeciesOrder = { "MockA", "MockB" },
        Eggs = {
            { Id = "SameEgg", Weight = 50, Pool = { { Species = "MockA", Weight = 100 } } },
            { Id = "SameEgg", Weight = 50, Pool = { { Species = "MockB", Weight = 100 } } },
        },
    }, { speciesData = mockSp4 })
    assert(not okDupEgg, "Duplicate Egg ID must be rejected")

    -- 9. Duplicate Species rejected (in SpeciesOrder, in Pool, and across Stages)
    local okDupOrder = pcall(StageBuilder.create, {
        Stage = 3, Id = "DupSp", Name = "DupSp", EggMode = "Direct",
        SpeciesOrder = { "MockA", "MockA" },
        Pool = { { Species = "MockA", Weight = 100 } },
    }, { speciesData = mockSp4 })
    assert(not okDupOrder, "Duplicate SpeciesOrder entry must be rejected")

    local okDupPool = pcall(StageBuilder.create, {
        Stage = 3, Id = "DupPool", Name = "DupPool", EggMode = "Direct",
        SpeciesOrder = { "MockA", "MockB" },
        Pool = { { Species = "MockA", Weight = 50 }, { Species = "MockA", Weight = 50 } },
    }, { speciesData = mockSp4 })
    assert(not okDupPool, "Duplicate species in Pool must be rejected")

    local crossStageDup = StageBuilder.create({
        Stage = 3, Id = "CrossDup", Name = "CrossDup", EggMode = "Direct",
        SpeciesOrder = { "Puppy" },
        Pool = { { Species = "Puppy", Weight = 100 } },
    }, { speciesData = SpeciesData })
    local okCrossStageDup = pcall(
        PetData.validateRegistry,
        SpeciesData,
        table.freeze({ [0] = Stage0, [1] = Stage1, [2] = Stage2, [3] = crossStageDup }),
        table.freeze({ 0, 1, 2, 3 }),
        table.freeze({ 0, 2, 1, 3 })
    )
    assert(not okCrossStageDup, "Species assigned to multiple Stages must be rejected by validateRegistry")

    -- 10. Unknown Species rejected (in SpeciesOrder and in Pool)
    local okUnknownOrder = pcall(StageBuilder.create, {
        Stage = 3, Id = "Unk", Name = "Unk", EggMode = "Direct",
        SpeciesOrder = { "GhostPet" },
        Pool = { { Species = "GhostPet", Weight = 100 } },
    }, { speciesData = SpeciesData })
    assert(not okUnknownOrder, "Unknown species in SpeciesOrder must be rejected")

    local okUnknownPool = pcall(StageBuilder.create, {
        Stage = 3, Id = "UnkPool", Name = "UnkPool", EggMode = "Direct",
        SpeciesOrder = { "MockA" },
        Pool = { { Species = "MockA", Weight = 50 }, { Species = "GhostPet", Weight = 50 } },
    }, { speciesData = mockSp4 })
    assert(not okUnknownPool, "Unknown species in Pool must be rejected")

    -- 11. Cross-Stage Species rejected (Pool referencing a valid SpeciesData species owned by another Stage)
    local okCrossPool = pcall(StageBuilder.create, {
        Stage = 3, Id = "CrossPool", Name = "CrossPool", EggMode = "Typed",
        SpeciesOrder = { "MockA" },
        Eggs = {
            {
                Id = "BadEgg",
                Weight = 100,
                Pool = {
                    { Species = "MockA", Weight = 50 },
                    { Species = "SunFox", Weight = 50 }, -- SunFox belongs to Stage 2, not Stage 3
                },
            },
        },
    }, { speciesData = mockSp4 })
    assert(not okCrossPool, "Cross-Stage species in Egg Pool must be rejected")

    -- 12. Invalid weights rejected (negative, zero, decimal, NaN, +inf, -inf, non-number)
    for _, badWeight in { -5, 0, 12.5, 0 / 0, math.huge, -math.huge, "50" :: any } do
        local okBadPoolW = pcall(StageBuilder.create, {
            Stage = 3, Id = "BadW", Name = "BadW", EggMode = "Direct", WeightPolicy = "Ticket",
            SpeciesOrder = { "MockA" },
            Pool = { { Species = "MockA", Weight = badWeight } },
        }, { speciesData = mockSp4 })
        assert(not okBadPoolW, "Invalid pool weight must be rejected: " .. tostring(badWeight))

        local okBadEggW = pcall(StageBuilder.create, {
            Stage = 3, Id = "BadEW", Name = "BadEW", EggMode = "Typed", WeightPolicy = "Ticket",
            SpeciesOrder = { "MockA" },
            Eggs = { { Id = "E1", Weight = badWeight, Pool = { { Species = "MockA", Weight = 10 } } } },
        }, { speciesData = mockSp4 })
        assert(not okBadEggW, "Invalid egg weight must be rejected: " .. tostring(badWeight))
    end

    -- 13. Incorrect percentage total rejected when Percentage policy is enabled
    local okBadPctEggs, errBadPctEggs = pcall(StageBuilder.create, {
        Stage = 3, Id = "BadPctE", Name = "BadPctE", EggMode = "Typed", WeightPolicy = "Percentage",
        SpeciesOrder = { "MockA", "MockB" },
        Eggs = {
            { Id = "E1", Weight = 60, Pool = { { Species = "MockA", Weight = 100 } } },
            { Id = "E2", Weight = 30, Pool = { { Species = "MockB", Weight = 100 } } },
        },
    }, { speciesData = mockSp4 })
    assert(not okBadPctEggs and string.find(tostring(errBadPctEggs), "expected 100, got 90") ~= nil, "Bad percentage egg total must be rejected")

    local okBadPctPool, errBadPctPool = pcall(StageBuilder.create, {
        Stage = 3, Id = "BadPctP", Name = "BadPctP", EggMode = "Direct", WeightPolicy = "Percentage",
        SpeciesOrder = { "MockA", "MockB" },
        Pool = { { Species = "MockA", Weight = 50 }, { Species = "MockB", Weight = 30 } },
    }, { speciesData = mockSp4 })
    assert(not okBadPctPool and string.find(tostring(errBadPctPool), "expected 100, got 80") ~= nil, "Bad percentage pool total must be rejected")

    -- 14. Arbitrary positive ticket totals accepted when Ticket policy is enabled
    local builtTicketUniform = StageBuilder.create({
        Stage = 3, Id = "TicketUniform", Name = "TicketUniform", EggMode = "Direct", WeightPolicy = "Ticket",
        SpeciesOrder = { "MockA", "MockB" },
        Pool = { { Species = "MockA", Weight = 75 }, { Species = "MockB", Weight = 175 } },
    }, { speciesData = mockSp4 })
    assert(builtTicketUniform.DirectPool.WeightTotal == 250 and builtTicketUniform.SpeciesWeightTotal == 250)

    local builtTicketTyped = StageBuilder.create({
        Stage = 3, Id = "TicketTyped", Name = "TicketTyped", EggMode = "Typed", WeightPolicy = "Ticket",
        DefaultEggType = "CommonCrate",
        SpeciesOrder = { "MockA", "MockB", "MockC", "MockD" },
        Eggs = {
            { Id = "CommonCrate", Weight = 70, Pool = { { Species = "MockA", Weight = 3 }, { Species = "MockB", Weight = 7 } } },
            { Id = "RareCrate", Weight = 180, Pool = { { Species = "MockC", Weight = 12 }, { Species = "MockD", Weight = 38 } } },
        },
    }, { speciesData = mockSp4 })
    assert(builtTicketTyped.EggWeightTotal == 250)
    assert(builtTicketTyped.Eggs.CommonCrate.WeightTotal == 10 and builtTicketTyped.Eggs.RareCrate.WeightTotal == 50)
    assert(builtTicketTyped.SpeciesWeightTotal == nil) -- non-uniform per-egg totals

    -- 15. Maximum Species-per-Stage validation (6 default, temporary 10 for Stage 1)
    assert(PetData.MAX_SPECIES_PER_STAGE == 6 and StageBuilder.MAX_SPECIES_PER_STAGE == 6)
    assert(PetData.getMaxSpeciesForStage(0) == 6 and PetData.getMaxSpeciesForStage(1) == 10 and PetData.getMaxSpeciesForStage(2) == 6 and PetData.getMaxSpeciesForStage(3) == 6)

    -- Stage 0 accepts 6, rejects 7
    local s0SixNames = { "Fennec", "S0A", "S0B", "S0C", "S0D", "S0E" }
    local okS0Six = pcall(StageBuilder.create, {
        Stage = 0, Id = "Starter", Name = "Starter", EggMode = "None", DefaultStarterSpecies = "Fennec", SpeciesOrder = s0SixNames,
    }, { speciesData = cloneSpeciesData({ "S0A", "S0B", "S0C", "S0D", "S0E" }) })
    assert(okS0Six, "Stage 0 should accept 6 species")

    local s0SevenNames = { "Fennec", "S0A", "S0B", "S0C", "S0D", "S0E", "S0F" }
    local okS0Seven, errS0Seven = pcall(StageBuilder.create, {
        Stage = 0, Id = "Starter", Name = "Starter", EggMode = "None", DefaultStarterSpecies = "Fennec", SpeciesOrder = s0SevenNames,
    }, { speciesData = cloneSpeciesData({ "S0A", "S0B", "S0C", "S0D", "S0E", "S0F" }) })
    assert(not okS0Seven and string.find(tostring(errS0Seven), "Stage 0 %(Starter%).*got 7, max 6") ~= nil)

    -- Stage 1 accepts 10 (live Stage1), rejects 11
    assert(#Stage1.SpeciesOrder == 10)
    local s1ElevenNames = { "Puppy", "Cat", "Bunny", "Fox", "Wolf", "Bear", "GoldenLion", "FrostWolf", "BabyDragon", "Phoenix", "ExtraF" }
    local okS1Eleven, errS1Eleven = pcall(StageBuilder.create, {
        Stage = 1, Id = "Forest", Name = "Forest", EggMode = "Typed", DefaultEggType = "MeadowEgg",
        SpeciesOrder = s1ElevenNames,
        Eggs = {
            { Id = "MeadowEgg", Weight = 100, Pool = makePool(s1ElevenNames, 100) },
        },
    }, { speciesData = cloneSpeciesData({ "ExtraF" }) })
    assert(not okS1Eleven and string.find(tostring(errS1Eleven), "Stage 1 %(Forest%).*got 11, max 10") ~= nil)

    -- Stage 2 accepts 6, rejects 7
    local s2SixNames = { "SunFox", "DawnStag", "FrostFang", "IceA", "IceB", "IceC" }
    local okS2Six = pcall(StageBuilder.create, {
        Stage = 2, Id = "Stage02", Name = "Stage 02", EggMode = "Direct",
        SpeciesOrder = s2SixNames, Pool = makePool(s2SixNames, 100),
    }, { speciesData = cloneSpeciesData({ "IceA", "IceB", "IceC" }) })
    assert(okS2Six, "Stage 2 should accept 6 species")

    local s2SevenNames = { "SunFox", "DawnStag", "FrostFang", "IceA", "IceB", "IceC", "IceD" }
    local okS2Seven, errS2Seven = pcall(StageBuilder.create, {
        Stage = 2, Id = "Stage02", Name = "Stage 02", EggMode = "Direct",
        SpeciesOrder = s2SevenNames, Pool = makePool(s2SevenNames, 100),
    }, { speciesData = cloneSpeciesData({ "IceA", "IceB", "IceC", "IceD" }) })
    assert(not okS2Seven and string.find(tostring(errS2Seven), "Stage 2 %(Stage 02%).*got 7, max 6") ~= nil)

    -- Future Stage 3 accepts 6, rejects 7
    local s3SixNames = { "F1", "F2", "F3", "F4", "F5", "F6" }
    local okS3Six = pcall(StageBuilder.create, {
        Stage = 3, Id = "Stage03", Name = "Stage 03", EggMode = "Direct",
        SpeciesOrder = s3SixNames, Pool = makePool(s3SixNames, 100),
    }, { speciesData = cloneSpeciesData(s3SixNames) })
    assert(okS3Six, "Future Stage 3 should accept 6 species")

    local s3SevenNames = { "F1", "F2", "F3", "F4", "F5", "F6", "F7" }
    local okS3Seven, errS3Seven = pcall(StageBuilder.create, {
        Stage = 3, Id = "Stage03", Name = "Stage 03", EggMode = "Direct",
        SpeciesOrder = s3SevenNames, Pool = makePool(s3SevenNames, 100),
    }, { speciesData = cloneSpeciesData(s3SevenNames) })
    assert(not okS3Seven and string.find(tostring(errS3Seven), "Stage 3 %(Stage 03%).*got 7, max 6") ~= nil)

    -- 17. Existing live Stages & PetIndex ordering preserved identically
    local liveOk, liveRes = pcall(PetData.validateRegistry, SpeciesData, PetData.Stages, PetData.StageOrder, PetData.CatalogStageOrder)
    assert(liveOk and #liveRes.SpeciesOrder == 14)
    assert(liveRes.SpeciesOrder[1] == "Fennec" and liveRes.SpeciesOrder[2] == "SunFox" and liveRes.SpeciesOrder[5] == "Puppy" and liveRes.SpeciesOrder[14] == "Phoenix")
    assert(Stage0.EggMode == "None" and Stage1.EggMode == "Typed" and Stage2.EggMode == "Direct")
    assert(Stage1.Eggs.MeadowEgg.WeightTotal == 100 and Stage1.Eggs.FrostwoodEgg.WeightTotal == 100 and Stage1.Eggs.DragonEgg.WeightTotal == 100 and Stage1.Eggs.PhoenixEgg.WeightTotal == 100)
    assert(Stage2.DirectPool.WeightTotal == 100)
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

