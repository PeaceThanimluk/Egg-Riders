-- Egg Riders Stud HUD | real v0.5.0 actions via the existing client adapter
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local gui=playerGui:WaitForChild("EggRidersHUD",30) or playerGui:WaitForChild("EggRidersHUD")
local ui=RS:WaitForChild("Modules"):WaitForChild("UI")
local D=require(ui:WaitForChild("Stud"):WaitForChild("Draw"))
local panels=require(ui.Stud:WaitForChild("CollectionPanels"))
local forge=require(ui.Stud:WaitForChild("ForgePanel"))
local equipPanel=require(ui.Stud:WaitForChild("EquipPanel"))
local bossPanel=require(ui.Stud:WaitForChild("BossPanel"))
local gearCatalog=require(RS:WaitForChild("Shared"):WaitForChild("GearCatalog"))
local hatchShow=require(ui.Stud:WaitForChild("HatchShow"))
local net=require(ui:WaitForChild("NetworkAdapter"))
local world=require(ui:WaitForChild("WorldVisuals"))
local theme=require(ui:WaitForChild("UITheme"))
local zoneBanner=require(ui:WaitForChild("ZoneBanner"))
local bossPath=require(RS:WaitForChild("Shared"):WaitForChild("BossPath"))
local adminPanel=require(ui:WaitForChild("AdminPanel"))
local U,A=UDim2.fromOffset,Vector2.new
local box,tile,txt,icon,button,bar=D.box,D.tile,D.text,D.icon,D.button,D.bar
gui.ResetOnSpawn=false gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
local root=box(gui,"StudHUD",0,0,0,0,1)
root.Size=UDim2.fromScale(1,1)
zoneBanner.Start(root)
local hud=box(root,"Game",0,0,0,0,1)
hud.Size=UDim2.fromScale(1,1)
local groups={}
local function group(name,w,h,ax,ay,x,y)
    local g=box(hud,name,0,0,w,h,2)
    g.AnchorPoint=A(ax,ay) g.Position=UDim2.new(ax,x,ay,y)
    local scale=Instance.new("UIScale",g)
    groups[g]=scale
    return g
end
local snap=net.GetSnapshot()
local selected,modal,homeGuide,dummyGuide=nil,nil,false,false
local showHints,alerts,compact=true,true,false
local open,render,layout,refresh
local revealing,pendingHatch=false,nil
local function petById(id)
    for _,v in snap.Player.Pets do if v.Id==id then return v end end
end
local function active()
    local mount=petById(snap.Player.MountedPetId)
    if mount then return mount end
    local choice=petById(selected)
    if choice and not choice.InPen and choice.HP>0 then return choice end
    for _,v in snap.Player.Pets do
        if not v.InPen and v.HP>0 then return v end
    end
    return choice or snap.Player.Pets[1]
end
local function fullName(pet)
    return (pet.Mutation and pet.Mutation.." " or "")..pet.Species
end
local shades={Silver="E0EEFF",Gold="FFDA47",Diamond="67FFFF",Rainbow="FF8EEF"}
local function odds(value)
    if not value then return "Starter" end
    local whole=math.floor(value)
    local digits=tostring(whole):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    if value~=whole then return "≈ 1 in "..digits..string.format("%.2f",value-whole):sub(2) end
    return "1 in "..digits
end
local function dist(pos)
    local ch=player.Character local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
    return hrp and pos and (pos-hrp.Position).Magnitude or math.huge
end
-- Bosses walk around, so distances use the body, not the arena centre.
local function bossDistance(b)
    return dist((bossPath.at(b,workspace:GetServerTimeNow())))
end
-- The boss this player cares about right now, and that stage's egg.
local function eggOf(stage)
    for _,e in snap.Eggs do if e.Stage==stage and e.Boss~=false and e.Id:find("_"..snap.Bosses[stage].Round.."$") then return e end end
end
local function focus()
    local p=snap.Player
    if p.Arena then return p.Arena.Boss end
    if p.CarriedEggId then
        for _,e in snap.Eggs do if e.Id==p.CarriedEggId then return snap.Bosses[e.Stage],e end end
    end
    local best,near=snap.Bosses[1],math.huge
    for i,b in snap.Bosses do
        local d=dist(b.Position)
        if i<=p.StagesCleared+1 and d<near then best,near=b,d end
    end
    return best,eggOf(best.Stage)
end
-- A rival within reach who is carrying any egg.
local function rivalInReach()
    for _,e in snap.Eggs do
        local who=e.CarrierUserId and e.CarrierUserId~=player.UserId and Players:GetPlayerByUserId(e.CarrierUserId)
        local hrp=who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
        if hrp and dist(hrp.Position)<=11 then return e end
    end
end
local function income()
    local sum,count=0,0
    if snap.Riders then
        for _,r in snap.Riders do
            if r.UserId==player.UserId and r.PenIncome then
                for _,v in r.PenIncome do sum+=v count+=1 end
                return sum,count
            end
        end
    end
    for _,p in snap.Player.Pets do if p.InPen then sum+=p.IncomePerSecond count+=1 end end
    return sum,count
end
local toast=txt(root,"Toast","",0,0,480,32,"white")
toast.Position=UDim2.fromScale(.5,.14) toast.AnchorPoint=A(.5,0) toast.ZIndex=30
local TweenService=game:GetService("TweenService")
local gainLabel=txt(hud,"TrainingGain","",0,0,168,32,"FFF16D")
gainLabel.AnchorPoint=A(.5,.5)
gainLabel.Visible=false
local lastSession,lastHits,lastLevel
local function displayHit(session,pet)
    if not session or not pet then
        gainLabel.Visible=false
        lastSession=nil
        return
    end
    local hits=pet.TrainingHits or 0
    if lastSession==session.Started and hits>lastHits then
        local leveled=pet.Level>lastLevel
        local size=math.clamp(math.min(root.AbsoluteSize.X/900,root.AbsoluteSize.Y/500),.6,1.25)
        gainLabel.Size=U((leveled and 240 or 112)*size,32*size)
        gainLabel.Text=(leveled and "LEVEL UP!  " or "").."+"..((hits-lastHits)*(session.LastGain or session.Gain)).." XP"
        gainLabel.TextColor3=D.color(leveled and "82FF87" or "FFDE52")
        gainLabel.TextTransparency=0 gainLabel.KitStroke.Transparency=0
        gainLabel.Visible=true
        local x=math.clamp(.5+root.AbsoluteSize.Y*.39/root.AbsoluteSize.X,.62,.79)
        gainLabel.Position=UDim2.fromScale(x,.43)
        local fade=TweenInfo.new(session.Interval*.92,Enum.EasingStyle.Quart,Enum.EasingDirection.In)
        TweenService:Create(gainLabel,TweenInfo.new(session.Interval*.92),{Position=UDim2.fromScale(x,.29)}):Play()
        TweenService:Create(gainLabel,fade,{TextTransparency=1}):Play()
        TweenService:Create(gainLabel.KitStroke,fade,{Transparency=1}):Play()
    end
    lastSession,lastHits,lastLevel=session.Started,hits,pet.Level
end
local toastId=0
local function notify(msg,fail)
    if not alerts and not fail then return end
    toastId+=1 local id=toastId
    toast.Text=msg toast.TextColor3=D.color(fail and "FF9770" or "FFF369")
    task.delay(2.1,function() if toastId==id then toast.Text="" end end)
end
local resources=group("Resources",196,92,0,0,12,8)
local wallet=tile(resources,"Wallet",0,0,190,48,"teal",2)
icon(wallet,"cash",-3,-5,54)
local cash=txt(wallet,"Coins","0",53,3,74,34,"white",true)
local rate=txt(wallet,"Rate","+0/s",127,11,56,21,"FFF681")
local pouch=tile(resources,"Food",0,56,137,40,"gold",2)
icon(pouch,"meat",2,-3,42)
local food=txt(pouch,"Count","0 Food",46,5,84,25)
local luckTile=tile(resources,"Luck",143,56,126,40,"purple",2,function() equipPanel.openTab("Rider","Charm") open("Equip") end)
icon(luckTile,"crystal",1,-3,42)
local luckText=txt(luckTile,"Percent","Luck +0%",42,8,79,21,"FFF681")
local menu=group("Menu",173,278,0,.5,14,0)
local menuList={{"Pets","paw","blue"},{"Inventory","eggIcon","gold"},{"Home","house","green"},{"Index","trophy","purple"}}
for i,m in menuList do
    local name=m[1]
    local f=tile(menu,name,(i-1)%2*90,math.floor((i-1)/2)*89,80,80,m[3],3,function() open(name) end)
    icon(f,m[2],11,0,58,true)
    txt(f,"Caption",name,2,50,76,23)
end
local craftTile=tile(menu,"Craft",0,178,80,46,"dark",3,function() open("Craft") end)
local equipTile=tile(menu,"Equip",90,178,80,46,"teal",3,function() open("Equip") end)
local bossTile=tile(menu,"Boss",0,230,116,46,"red",3,function() open("Boss") end)
do
    local gearModels=require(ui:WaitForChild("GearModels"))
    gearModels.view(craftTile,gearModels.material("GolemCore"),1,2,34,nil,2.6)
    txt(craftTile,"Label","Craft",32,9,46,21)
    gearModels.view(equipTile,gearModels.piece("GolemHelmet"),1,1,35)
    txt(equipTile,"Label","Equip",33,9,45,21)
    local models=require(ui:WaitForChild("ModelFactory"))
    local rig=models.BuildAnimalRig("BossIcon","ForestGolem")
    models.AnimateRig(rig,CFrame.new(),0,0,0)
    gearModels.view(bossTile,rig.model,3,0,41,nil,1.8)
    txt(bossTile,"Label","Boss",46,6,66,27)
end
-- How many pieces can be crafted right now.
local craftBadge=txt(craftTile,"Ready","",60,-10,26,23,"FFF16D")
local options=tile(menu,"Settings",122,230,48,46,"navy",3,function() open("Settings") end)
icon(options,"gear",3,-1,41)
local status=group("Objective",356,81,.5,0,0,5)
local title=txt(status,"Title","Loading...",0,0,356,29,"FFF075")
local life=bar(status,"BossHP",8,32,340,22,"red")
local progress=bar(status,"TrainingXP",8,32,340,25,"purple",true)
status.TrainingXP.Visible=false
local hint=txt(status,"Details","",0,57,356,22)
local guide=txt(hud,"Direction","",0,0,300,25,"FFEC74")
guide.AnchorPoint=A(.5,.5) guide.Position=UDim2.fromScale(.5,.72)
local companion=group("Companion",276,88,.5,1,0,-12)
local card=tile(companion,"PetCard",0,0,276,88,"dark",2,function() open("Pets") end)
local thumb=box(card,"Thumb",4,2,75,75,3)
local petName=txt(card,"NameLevel","",81,5,185,24,"white",true)
local hp=bar(card,"HP",81,31,184,19,"red")
local xp=bar(card,"XP",81,54,184,18,"blue",true)
local speed=txt(card,"Speed","",3,60,75,19,"FFF075")
local acts=group("Actions",162,180,1,1,-17,-14)
local function ride(pet)
    if not pet then return end
    if snap.Player.MountedPetId==pet.Id then net.DismountPet()
    elseif pet.InPen then notify("Take this pet out of the pen first",true)
    else selected=pet.Id net.MountPet(pet.Id) end
end
local function toggleMount()
    local pet=active()
    if snap.Player.HeldPetId then net.StowPet() return end
    if pet and pet.InPen then open("Pets") else ride(pet) end
end
-- Lift the active pet. It is put down with a click on the ground of the own pen.
local function doHold()
    local p=snap.Player
    if p.CarriedEggId or p.Training or p.HeldPetId then return end
    local pet=active()
    if not pet then return end
    if pet.InPen then open("Pets") return end
    selected=pet.Id
    net.HoldPet(pet.Id)
end
local biteReady=0
local function doAttack()
    local p=snap.Player
    local b=focus()
    if not p.MountedPetId or p.Training or os.clock()<biteReady then return end
    biteReady=os.clock()+.65
    local e=rivalInReach()
    if e then net.AttackCarrier(e.CarrierUserId,e.Id)
    elseif b.Status=="Alive" and bossDistance(b)<=16 then net.AttackBoss(b.Stage,b.Round)
    else world.Swing() end
end
local function doEgg()
    if snap.Player.CarriedEggId then return end
    for _,e in snap.Eggs do
        if (e.Status=="Available" or e.Status=="Dropped") and dist(e.Position)<=9 then net.PickUpEgg(e.Id) return end
    end
end
local function placePetAt(position,isTouch)
    if not world.InsideOwnPen() then notify("Carry your pet into your pen first",true) return end
    local spot,fits=world.PenPointAt(position,isTouch)
    if spot and fits then net.PlaceHeld(spot) else notify("Click an empty spot inside your pen",true) end
end
local function findReadyEgg()
    local eggs=table.clone(snap.Player.Nest.Eggs or {})
    table.sort(eggs,function(a,b) return (a.Slot or 0)<(b.Slot or 0) end)
    for _,item in eggs do
        if item.Ready then return item end
    end
    return nil
end
local function hatch(item)
    local readyEgg=type(item)=="table" and item.Ready and item or findReadyEgg()
    if not readyEgg or pendingHatch or revealing then return end
    pendingHatch=readyEgg.Id
    net.HatchEgg(readyEgg.Id)
    task.delay(5,function() if pendingHatch==readyEgg.Id then pendingHatch=nil end end)
end
local mount,mountText=button(acts,"Ride","Ride",0,126,162,54,"green",toggleMount)
local attack,attackText=button(acts,"Attack","Attack",0,63,162,54,"red",doAttack)
local egg,eggText=button(acts,"Egg","Pick up",0,0,162,54,"gold",doEgg)
local hold,holdText=button(acts,"Hold","Hold",0,63,162,54,"blue",doHold)
-- Guard against boss hits. The server owns the timing, this only keeps the button from being spammed.
local guardRule={Hold=1.1,Cooldown=1.2}
local guardReady=0
local function doBlock()
    local p=snap.Player
    if p.Training or p.CarriedEggId or os.clock()<guardReady then return end
    guardReady=os.clock()+guardRule.Hold+guardRule.Cooldown
    net.Block()
end
local guard,guardText=button(acts,"Guard","Block",-96,63,88,54,"teal",doBlock)
local shade=box(root,"Shade",0,0,0,0,10,"TextButton")
shade.Size=UDim2.fromScale(1,1) shade.BackgroundColor3=Color3.new() shade.BackgroundTransparency=.45 shade.Visible=false
local win=tile(root,"Window",0,0,586,377,"navy",11)
win.AnchorPoint=A(.5,.5) win.Position=UDim2.fromScale(.5,.5) win.Visible=false win.Active=true
local winScale=Instance.new("UIScale",win)
local header=tile(win,"Header",-3,-6,592,63,"blue",5)
local heading=txt(header,"Title","",19,6,467,43,"white",true)
local body=box(win,"Body",0,60,586,310,3)
local animalsWin, renderHotbar, settingsPanel
local function close()
    settingsPanel.window.Visible=false
    modal=nil shade.Visible=false win.Visible=false if animalsWin then animalsWin.Visible=false end hud.Visible=true; if renderHotbar then renderHotbar() end
    layout()
    refresh(snap)
end
button(header,"Close","X",529,4,53,50,"red",close)
shade.Activated:Connect(close)
settingsPanel=require(ui.Stud:WaitForChild("SettingsPanel")).new(root,close,require(ui:WaitForChild("Sfx")),world)

----------------------------------------------------------------------
-- MY ANIMALS PANEL (Image 1) & BOTTOM CARRY HOTBAR (Image 2)
----------------------------------------------------------------------
animalsWin=Instance.new("Frame")
animalsWin.Name="MyAnimalsWin"
animalsWin.AnchorPoint=A(.5,.46)
animalsWin.Position=UDim2.fromScale(.5,.46)
animalsWin.Size=U(396,470)
animalsWin.BackgroundColor3=Color3.fromRGB(16,18,24)
animalsWin.BorderSizePixel=0
animalsWin.Visible=false
animalsWin.Active=true
animalsWin.ZIndex=12
animalsWin.Parent=root
do
    local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,18) c.Parent=animalsWin
    local st=Instance.new("UIStroke") st.Color=Color3.fromRGB(10,12,18) st.Thickness=4 st.Parent=animalsWin
end
local animalsScale=Instance.new("UIScale",animalsWin)

local animalsHeader=tile(animalsWin,"Header",0,0,396,58,"gold",13)
txt(animalsHeader,"Title","My Animals",18,7,300,40,"white",true)
button(animalsHeader,"Close","X",336,5,50,46,"red",close)

local plotLabel=txt(animalsWin,"PlotLabel","ON YOUR PLOT",16,66,142,24,"white",true)
local plotCount=txt(animalsWin,"PlotCount","0/4",162,66,70,24,"63FF58",true)

local animalsList=Instance.new("ScrollingFrame")
animalsList.Name="AnimalsList"
animalsList.Position=U(12,96)
animalsList.Size=U(372,302)
animalsList.BackgroundTransparency=1
animalsList.BorderSizePixel=0
animalsList.ScrollBarThickness=5
animalsList.ScrollingDirection=Enum.ScrollingDirection.Y
animalsList.AutomaticCanvasSize=Enum.AutomaticSize.Y
animalsList.CanvasSize=U(0,0)
animalsList.ZIndex=13
animalsList.Parent=animalsWin
do
    local lay=Instance.new("UIListLayout")
    lay.FillDirection=Enum.FillDirection.Vertical
    lay.Padding=UDim.new(0,8)
    lay.SortOrder=Enum.SortOrder.LayoutOrder
    lay.Parent=animalsList
end

local equipBestBtn=button(animalsWin,"EquipBest","EQUIP BEST",14,406,368,52,"green",function()
    local pets=snap.Player.Pets
    if #pets==0 then return end
    -- Sort all pets by IncomePerSecond descending
    local sorted=table.clone(pets)
    table.sort(sorted,function(a,b)
        if a.IncomePerSecond~=b.IncomePerSecond then return a.IncomePerSecond>b.IncomePerSecond end
        return a.Level>b.Level
    end)
    local desired={}
    local maxPlot=4
    local pickedCount=0
    for _,p in sorted do
        if pickedCount>=maxPlot then break end
        -- Skip mounted pet if user is carrying an egg (cannot dismount with egg)
        if snap.Player.MountedPetId==p.Id and snap.Player.CarriedEggId then
            continue
        end
        desired[p.Id]=true
        pickedCount+=1
    end
    -- Remove any lower-income pet currently in pen first
    local ops=0
    for _,p in pets do
        if p.InPen and not desired[p.Id] then
            net.SetPetInPen(p.Id,false)
            ops+=1
        end
    end
    -- Dismount if one of our top-income pets is currently mounted
    if snap.Player.MountedPetId and desired[snap.Player.MountedPetId] then
        net.DismountPet()
    end
    task.delay(ops>0 and .18 or .04,function()
        for _,p in sorted do
            if desired[p.Id] and not p.InPen then
                net.SetPetInPen(p.Id,true)
            end
        end
    end)
    notify("Equipped best income pets to your plot!")
end)

-- Bottom Carry Hotbar (Image 2 — shows picked-up pets with slot #, $X/s & bounce-in animation!)
local hotbarGroup=Instance.new("Frame")
hotbarGroup.Name="CarryHotbar"
hotbarGroup.AnchorPoint=A(.5,1)
hotbarGroup.Position=UDim2.new(.5,0,1,-10)
hotbarGroup.Size=U(420,74)
hotbarGroup.BackgroundTransparency=1
hotbarGroup.ZIndex=14
hotbarGroup.Parent=root
local hotbarScale=Instance.new("UIScale",hotbarGroup)
do
    local hl=Instance.new("UIListLayout")
    hl.FillDirection=Enum.FillDirection.Horizontal
    hl.HorizontalAlignment=Enum.HorizontalAlignment.Center
    hl.VerticalAlignment=Enum.VerticalAlignment.Bottom
    hl.Padding=UDim.new(0,8)
    hl.SortOrder=Enum.SortOrder.LayoutOrder
    hl.Parent=hotbarGroup
end

local prevInPenMap: {[string]: boolean} = {}
local justPickedUpIds: {[string]: number} = {}
local sellConfirmId: string? = nil
local sellConfirmUntil = 0
local lastHotbarSig = ""
local carriedPetsCache = {}

renderHotbar=function(forceBounceId: string?)
    local p=snap.Player
    local carried={}
    for _,v in p.Pets do
        if not v.InPen then table.insert(carried,v) end
    end
    carriedPetsCache=carried

    local sigParts={p.MountedPetId or "", p.HeldPetId or "", selected or "", tostring(forceBounceId or "")}
    for _,v in carried do
        table.insert(sigParts,v.Id..":"..v.IncomePerSecond..":"..(v.Mutation or ""))
    end
    local sig=table.concat(sigParts,"|")
    local maxSlots=math.min(#carried,9)
    hotbarGroup.Visible=(maxSlots>0) and (not revealing) and (not p.Training) and (not world.IsInTrainingMode()) and (modal==nil or modal=="Pets")
    if sig==lastHotbarSig and not forceBounceId then return end
    lastHotbarSig=sig

    for _,child in hotbarGroup:GetChildren() do
        if not child:IsA("UIListLayout") and not child:IsA("UIScale") then child:Destroy() end
    end


    for i=1,maxSlots do
        local v=carried[i]
        local isMounted=(p.MountedPetId==v.Id)
        local isHeld=(p.HeldPetId==v.Id)
        local isSelected=(selected==v.Id) or isMounted or isHeld
        local slot=Instance.new("TextButton")
        slot.Name="Slot_"..i
        slot.Size=U(70,70)
        slot.BackgroundColor3=Color3.fromRGB(22,58,22)
        slot.BackgroundTransparency=0.22
        slot.AutoButtonColor=false
        slot.Text=""
        slot.LayoutOrder=i
        slot.ZIndex=15
        slot.Parent=hotbarGroup

        local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(0,12) corner.Parent=slot
        local stroke=Instance.new("UIStroke")
        stroke.Color=(isMounted or isHeld) and Color3.fromRGB(255,214,56) or isSelected and Color3.fromRGB(115,245,125) or Color3.fromRGB(14,32,14)
        stroke.Thickness=isSelected and 3 or 2.2
        stroke.Parent=slot

        -- 3D Pet Portrait centered
        icon(slot,"Pet:"..v.Species,5,8,60,false,v.Mutation)

        -- Top-left slot number (1, 2, 3...)
        local num=txt(slot,"Num",tostring(i),5,2,20,20,"white",true)
        num.ZIndex=17

        -- Top-right emerald "$X/s"
        local inc=txt(slot,"Inc","$"..v.IncomePerSecond.."/s",20,2,46,18,"62FF62")
        inc.TextXAlignment=Enum.TextXAlignment.Right
        inc.ZIndex=17

        local scObj=Instance.new("UIScale",slot)
        slot.Activated:Connect(function()
            selected=v.Id
            if snap.Player.MountedPetId==v.Id then
                net.DismountPet()
            else
                net.MountPet(v.Id)
            end
            refresh(snap)
        end)

        -- Elastic bounce-in pop animation when pet was just PICKED UP from the farm!
        local pickedAt=justPickedUpIds[v.Id]
        if v.Id==forceBounceId or (pickedAt and os.clock()-pickedAt<1.2) then
            justPickedUpIds[v.Id]=nil
            scObj.Scale=0.12
            TweenService:Create(scObj,TweenInfo.new(0.42,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
        end
    end
end
local function goHome()
    homeGuide=dist(snap.Player.Nest.Position)>14
    close()
    notify(homeGuide and "Follow the directions to your nest" or "You are at your nest")
end
local function guideToDummy()
    if modal then close() end
    if snap.Player.Training and snap.Player.MountedPetId then
        net.TrainManual(snap.Player.MountedPetId)
        return
    end
    homeGuide=false
    local dummyPos=(snap.Player.Nest and snap.Player.Nest.DummyPosition) or world.GetLocalDummyPosition()
    local far=not dummyPos or dist(dummyPos)>15
    dummyGuide=far
    notify(far and "Follow the guide, then stand in the TRAIN circle by your dummy" or "Stand in the TRAIN circle by your dummy")
end
local function petTrain(pet)
    if snap.Player.Training and snap.Player.MountedPetId then
        net.TrainManual(snap.Player.MountedPetId)
        return
    end
    guideToDummy()
end
local stopGroup=group("Training",224,56,.5,1,0,-12)
local leave=button(stopGroup,"Leave","LEAVE",0,0,224,56,"red",function()
    if snap.Player.Training and snap.Player.MountedPetId then
        net.TrainManual(snap.Player.MountedPetId)
    end
end)
stopGroup.Visible=false
local readyGroup=group("ReadyEgg",170,52,.5,1,0,-110)
local readyButton,readyText=button(readyGroup,"Hatch","Hatch!",0,0,170,52,"gold",hatch)
readyGroup.Visible=false
-- Private arena: leave at any time, fight again after a win.
local arenaGroup=group("ArenaBar",352,52,.5,1,0,-110)
local arenaLeave=button(arenaGroup,"Leave","Leave arena",0,0,170,52,"navy",function() net.LeaveArena() end)
local arenaAgain=button(arenaGroup,"Again","Fight again!",182,0,170,52,"gold",function()
    local a=snap.Player.Arena
    if a then net.EnterArena(a.Stage,a.Level) end
end)
arenaGroup.Visible=false
world.SetNotifyCallback(notify)
-- Standing in the training circle: mount a pet if needed, then train. Returning false waits for a step out and back in.
world.SetTrainZoneCallback(function()
    local p=snap.Player
    if modal or revealing then return end
    if p.CarriedEggId then notify("Place your egg before training",true) return false end
    if p.HeldPetId then notify("Put your pet down before training",true) return false end
    local pet=active()
    if not pet or pet.InPen or pet.HP<=0 then notify("No healthy pet in your bag to train",true) return false end
    selected=pet.Id
    if p.MountedPetId~=pet.Id then net.MountPet(pet.Id) return end
    homeGuide,dummyGuide=false,false
    net.TrainManual(pet.Id)
    notify("Auto training!  Walk out of the circle or press LEAVE to stop")
end)
world.SetTrainDummyCallback(function()
    if snap.Player.CarriedEggId then notify("Place your egg before training",true) return end
    if not snap.Player.MountedPetId then notify("Mount your pet first! (Press R)",true) return end
    local pet = petById(snap.Player.MountedPetId)
    if not pet or pet.HP<=0 then notify("Wait for your pet to recover",true) return end
    local dummyPos=(snap.Player.Nest and snap.Player.Nest.DummyPosition) or world.GetLocalDummyPosition()
    if dummyPos and dist(dummyPos)>15 then notify("Move within 15 studs of your Training Dummy",true) return end
    selected = pet.Id
    if modal then close() end
    homeGuide = false
    dummyGuide = false
    if snap.Player.Training then return end
    net.TrainManual(pet.Id)
    notify("Auto training! Your pet attacks by itself  •  Walk away or press LEAVE to stop")
end)
world.SetTrainingStateCallback(function(inMode)
    stopGroup.Visible = inMode or (snap.Player.Training ~= nil)
end)
local petColors={Starter="blue",Common="teal",Uncommon="green",Rare="purple",Epic="gold",Legendary="red"}
local function setChoice(id) selected=id render() end
local lastKey=""
local function modalKey()
    if modal=="Settings" then return "Settings" end
    local p=snap.Player local pet=petById(selected) or active()
    if modal=="Index" or modal=="Inventory" then return panels.key(modal,p) end
    if modal=="Craft" then return forge.key(p,pet and pet.Species) end
    if modal=="Equip" then return equipPanel.key(p,pet and pet.Id) end
    if modal=="Boss" then return bossPanel.key(p,snap.Bosses) end
    if modal=="Home" then
        local first=(p.Nest.Eggs or {})[1]
        return table.concat({modal,p.Nest.Capacity or 1,p.Nest.DummyLevel or 1,#(p.Nest.Eggs or {}),
            tostring(first and first.Ready),p.CarriedEggId or "",tostring(select(2,income())),tostring(homeGuide)},"/")
    end
    return table.concat({modal or "",tostring(selected),#p.Pets,p.Food,p.Nest.Status,
        p.MountedPetId or "",tostring(p.CarriedEggId),tostring(pet and pet.InPen),
        pet and pet.XP or 0,pet and pet.HP or 0,pet and pet.Training or 0,
        tostring(dist(p.Nest.Position)<=14),tostring(select(2,income()))},"/")
end
local pendingClaim
local function claimIndex(key)
    if pendingClaim then return end
    pendingClaim=key
    if not net.ClaimIndex(key) then
        pendingClaim=nil notify("Collection is still loading",true) return
    end
    task.delay(5,function() if pendingClaim==key then pendingClaim=nil end end)
end
render=function()
    if not modal then return end
    lastKey=modalKey()
    if modal=="Settings" then return end
    body:ClearAllChildren()
    local data=snap.Player local nest=data.Nest
    local pet=petById(selected) or active()
    local sum,count=income()
    local home=dist(nest.Position)<=14
    heading.Text=({Pets="My pets",Inventory="Inventory",Index="Index",Settings="Settings",Home="My paddock",Craft="Craft",Equip="Equip",Boss="Boss fights",Hatch="New companion!"})[modal]
    local function row(name,value,y)
        txt(body,"Label",name,241,y,158,26,"ice",true)
        txt(body,"Value",value,400,y,162,26)
    end
    local gradient=header.Face:FindFirstChildOfClass("UIGradient")
    if gradient then
        gradient.Color=modal=="Index" and ColorSequence.new(D.color("FF8AFF"),D.color("C734FA"))
            or ColorSequence.new(D.color("26B5FF"),D.color("0076FA"))
    end
    if modal=="Index" then
        panels.index(body,data,render,claimIndex)
    elseif modal=="Inventory" then
        panels.inventory(body,data,hatch,goHome)
    elseif modal=="Craft" then
        forge.render(body,data,pet and pet.Species,render,net,function(page) equipPanel.openTab(page) open("Equip") end)
    elseif modal=="Equip" then
        equipPanel.render(body,data,pet and pet.Id,render,net,function() open("Craft") end)
    elseif modal=="Boss" then
        bossPanel.render(body,data,snap.Bosses,render,function(stage,level)
            close()
            net.EnterArena(stage,level)
        end)
    elseif modal=="Home" then
        local cap,level=nest.Capacity or 1,nest.DummyLevel or 1
        heading.Text="Home   •   "..data.PenId:gsub("_"," ")
        local function upgrade(x,id,symbol,label,desc,price,callback,c)
            local panel=tile(body,id,x,9,267,182,"dark",3)
            icon(panel,symbol,7,4,65,true)
            txt(panel,"Level",label,76,15,179,34,c,true)
            txt(panel,"Effect",desc,6,71,254,30,"white")
            button(panel,"Upgrade",price and ("Upgrade   •   "..theme.FormatNumber(price)) or "MAX LEVEL",12,111,243,55,price and "green" or "navy",function()
                if price then callback() end
            end)
        end
        upgrade(15,"House","house","House  Lv. "..cap,"Egg slots   "..cap..(data.HouseCost and "  →  "..(cap+1) or ""),data.HouseCost,function() net.UpgradeHouse(cap) end,"ice")
        upgrade(301,"Dummy","sneaker","Dummy  Lv. "..level,(data.DummyGain or 5)..(data.NextGain and "  →  "..data.NextGain or "").." XP / hit",data.DummyCost,function() net.UpgradeDummy(level) end,"FFCC51")
        txt(body,"Balance","",15,201,215,25,"FFF177",true)
        txt(body,"Income",count.." / 4 in pen   •   +"..sum.." coins / sec",226,201,339,25,"8FFFD0")
        button(body,"Pets","Manage pen",15,238,178,53,"teal",function() open("Pets") end)
        button(body,"Inventory","Inventory  "..#(nest.Eggs or {}).." / "..cap,203,238,176,53,"gold",function() open("Inventory") end)
        button(body,"Guide",homeGuide and "Hide marker" or "Find my pen",389,238,180,53,"blue",function() if homeGuide then homeGuide=false close() else goHome() end end)
    elseif modal=="Pets" then
        for _,c in animalsList:GetChildren() do
            if not c:IsA("UIListLayout") then c:Destroy() end
        end
        plotCount.Text=tostring(count).."/4"
        if #data.Pets==0 then
            txt(animalsList,"Empty","Waiting for your starter pet...",10,40,350,36)
            return
        end
        -- Sort: On-plot pets first (highest $/s first), then carried pets (highest $/s first)
        local ordered=table.clone(data.Pets)
        table.sort(ordered,function(a,b)
            if a.InPen~=b.InPen then return a.InPen end
            if a.IncomePerSecond~=b.IncomePerSecond then return a.IncomePerSecond>b.IncomePerSecond end
            return a.Level>b.Level
        end)

        for idx,v in ordered do
            local rowCard=Instance.new("Frame")
            rowCard.Name="Row_"..v.Id
            rowCard.Size=U(364,88)
            rowCard.BackgroundColor3=Color3.fromRGB(16,18,24)
            rowCard.BorderSizePixel=0
            rowCard.LayoutOrder=idx
            rowCard.ZIndex=14
            rowCard.Parent=animalsList
            do
                local rc=Instance.new("UICorner") rc.CornerRadius=UDim.new(0,14) rc.Parent=rowCard
                local rs=Instance.new("UIStroke") rs.Color=Color3.fromRGB(245,248,255) rs.Thickness=2.4 rs.Parent=rowCard
            end

            -- Left: Square 3D ViewportFrame portrait on rarity backdrop
            local bgCol=petColors[v.Rarity] or "blue"
            local portBox=tile(rowCard,"PortraitBg",8,8,72,72,bgCol,15,function()
                selected=v.Id
                if not v.InPen then ride(v) end
            end)
            icon(portBox,"Pet:"..v.Species,3,2,66,false,v.Mutation)

            -- Middle: Pet Name, Level/Mutation Tag, Bright Green "$X/s"
            local nameLbl=txt(rowCard,"Name",fullName(v),88,8,154,26,shades[v.Mutation] or (v.Rarity=="Rare" and "76C8FF" or v.Rarity=="Epic" and "FFD652" or v.Rarity=="Legendary" and "FF7A6B" or "72FF7A"),true)
            nameLbl.ZIndex=16
            local subText=(v.Mutation and (string.upper(v.Mutation).." • ") or "").."LV."..v.Level..(v.InPen and "" or (data.MountedPetId==v.Id and " • RIDING" or data.HeldPetId==v.Id and " • HELD" or " • BAG"))
            local subLbl=txt(rowCard,"Sub",subText,88,34,154,20,"FFFFFF",true)
            subLbl.ZIndex=16
            local incLbl=txt(rowCard,"Income","$"..v.IncomePerSecond.."/s  •  "..(v.WeightKg or 1).." kg",88,54,154,24,"5BFF6A",true)
            incLbl.ZIndex=16

            -- Right Top: Blue "PICK UP" (if in farm) or Green "PLACE" (if in bag)
            local isHeld=data.HeldPetId==v.Id
            local topLabel=v.InPen and "PICK UP" or isHeld and "PUT AWAY" or "HOLD"
            local topColor=v.InPen and "blue" or "green"
            local actionBtn=button(rowCard,"PickOrPlace",topLabel,248,8,106,33,topColor,function()
                if isHeld then net.StowPet() return end
                if data.CarriedEggId then notify("Place your egg before holding a pet",true) return end
                selected=v.Id
                if v.InPen and not world.InsideOwnPen() then
                    -- Too far to lift it by hand, so it goes straight to the bag.
                    justPickedUpIds[v.Id]=os.clock()
                    net.SetPetInPen(v.Id,false)
                    return
                end
                net.HoldPet(v.Id)
                close()
                notify("Walk into your pen and click where to place it")
            end)
            actionBtn.ZIndex=16

            -- Right Bottom: Red "SELL" button with quick safety double-click confirm
            local isConfirming=(sellConfirmId==v.Id and os.clock()<sellConfirmUntil)
            local sellBtn=button(rowCard,"Sell",isConfirming and "CONFIRM?" or "SELL",248,47,106,33,"red",function()
                if #data.Pets<=1 then
                    notify("Cannot sell your last pet!",true)
                    return
                end
                if v.InPen then
                    notify("Pick up this pet from your plot before selling",true)
                    return
                end
                if data.MountedPetId==v.Id then
                    notify("Dismount before selling this pet",true)
                    return
                end
                if sellConfirmId~=v.Id or os.clock()>=sellConfirmUntil then
                    sellConfirmId=v.Id
                    sellConfirmUntil=os.clock()+2.5
                    render()
                    notify("Click SELL again to confirm selling "..fullName(v))
                    return
                end
                sellConfirmId=nil
                local sent=net.SellPet(v.Id)
                if not sent then
                    notify("SellPet is awaiting Backend (GPT) to add SellPet to NetworkNames",true)
                end
            end)
            sellBtn.ZIndex=16
        end
    else
        local key="chest" local color="green"
        if modal~="Home" and pet then key="Pet:"..pet.Species color=petColors[pet.Rarity] or "purple" end
        local slot=tile(body,"Artwork",20,24,199,206,color,3)
        icon(slot,key,12,11,175,true,pet and pet.Mutation)
        if modal=="Hatch" and pet then
            txt(body,"Species",fullName(pet),231,15,338,42,shades[pet.Mutation] or "FFF074")
            txt(body,"Odds",odds(pet.Odds),230,62,338,40,"FFF074")
            row(pet.Rarity,odds(pet.SpeciesOdds),114)
            row(pet.Mutation or "Mutation",pet.MutationOdds and odds(pet.MutationOdds) or "None",154)
            txt(body,"Income","$"..pet.IncomePerSecond.."/s  •  "..(pet.WeightKg or 1).." kg",19,241,201,36,"ice")
            local waiting=0
            for _,item in nest.Eggs or {} do if item.Ready then waiting+=1 end end
            if not pet.InPen then
                button(body,"PlaceFarm","Place in Farm",239,184,158,44,"green",function()
                    selected=pet.Id
                    if data.MountedPetId==pet.Id then
                        net.DismountPet()
                        task.delay(.15,function() net.SetPetInPen(pet.Id,true) end)
                    else
                        net.SetPetInPen(pet.Id,true)
                    end
                    close()
                end)
                button(body,"HoldNew","Hold to place",405,184,155,44,"teal",function()
                    selected=pet.Id close() net.HoldPet(pet.Id)
                end)
            end
            if waiting>0 then
                button(body,"Visit","My Animals",239,236,140,46,"blue",function() open("Pets") end)
                button(body,"Next","NEXT EGG! ("..waiting..")",387,236,173,46,"gold",hatch)
            else
                button(body,"Visit","My Animals",239,236,321,46,"blue",function() open("Pets") end)
            end
        end
        if modal~="Hatch" then button(body,"OpenPets","My pets",21,241,196,49,"blue",function() open("Pets") end) end
    end
end
open=function(name)
    if revealing then return end
    if not modal and name~="Hatch" then local pet=active() selected=pet and pet.Id end
    if name=="Equip" and modal~="Equip" then equipPanel.opened() end
    modal=name shade.Visible=true; local isPets=(name=="Pets"); settingsPanel.window.Visible=name=="Settings"; win.Visible=not isPets and name~="Settings"; animalsWin.Visible=isPets; hud.Visible=false; renderHotbar()
    layout()
    render()
end
local function hintKey(k)
    return showHints and UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse and (" ["..k.."]") or ""
end
local portrait
local function live()
    local p=snap.Player
    local b,e=focus()
    if not b then return end
    local dealt=p.BossDamagePercent[b.Stage] or 0
    local holding=p.HeldPetId~=nil
    local inPen=world.InsideOwnPen()
    local now=workspace:GetServerTimeNow()
    local nest=p.Nest
    local homeDist=dist(nest.Position)
    local bossDist=bossDistance(b)
    local carrying=p.CarriedEggId~=nil
    local rider=p.MountedPetId~=nil
    local rival=e and e.CarrierUserId and e.CarrierUserId~=player.UserId and Players:GetPlayerByUserId(e.CarrierUserId)
    local target=rival and rival.Character and rival.Character:FindFirstChild("HumanoidRootPart")
    local pvp=rivalInReach()~=nil
    mount.Visible=not carrying
    local picked=active()
    mountText.Text=(holding and "Put away" or rider and "Dismount" or picked and picked.InPen and "My pets" or "Ride")..hintKey("R")
    attack.Visible=rider and (pvp or b.Status=="Alive" and bossDist<=16) or false
    attackText.Text=(pvp and "Strike" or "Attack")..hintKey("F")
    local loose=false
    for _,item in snap.Eggs do
        if (item.Status=="Available" or item.Status=="Dropped") and dist(item.Position)<=9 then loose=true end
    end
    egg.Visible=not carrying and rider and loose
    local arena=p.Arena
    local danger=b.Status=="Alive" and bossDist<=50 and not p.Training and not carrying
    guard.Visible=danger
    local wait=guardReady-os.clock()
    guardText.Text=wait>guardRule.Cooldown and "Blocking" or wait>0 and string.format("%.1f",wait) or "Block"..hintKey("Q")
    arenaGroup.Visible=arena~=nil and not p.Training
    arenaAgain.Visible=arena~=nil and arena.Boss.Status~="Alive"
    arenaLeave.Position=U(arenaAgain.Visible and 0 or 91,0)
    hold.Visible=not holding and not carrying and not attack.Visible and not egg.Visible and picked~=nil and not picked.InPen and (not rider or inPen)
    holdText.Text="Hold"..hintKey("G")
    eggText.Text="Pick up"..hintKey("E")
    egg.Position=U(0,attack.Visible and 0 or 63)
    local function distance(d) return d==math.huge and "..." or math.floor(d+.5).." studs" end
    local timer=nest.HatchAt and theme.FormatTime(nest.HatchAt-now)
    local eggs=nest.Eggs or {}
    local ready=0
    for _,item in eggs do if item.Ready then ready+=1 end end
    readyGroup.Visible=not arena and ready>0 and not revealing and not carrying and not homeGuide
    local above=p.Training and 70*groups[stopGroup].Scale or 103*groups[companion].Scale
    readyGroup.Position=UDim2.new(.5,0,1,-math.floor(above)-9)
    arenaGroup.Position=readyGroup.Position
    readyText.Text="HATCH!  ("..ready..")"
    if ready>0 then timer="READY" end
    local training=p.Training
    local farBoss=b.Status=="Alive" and bossDist>=60
    status.BossHP.Visible=not training and not farBoss
    status.TrainingXP.Visible=training~=nil
    stopGroup.Visible=(training~=nil or world.IsInTrainingMode())
    companion.Visible=picked~=nil and not training
    hint.Position=U(0,farBoss and 31 or 57)
    if training and picked then
        attack.Visible=false egg.Visible=false hold.Visible=false
        title.Text=fullName(picked).."   •   LV. "..picked.Level
        progress(picked.XP,picked.NextXP,picked.XP.." / "..picked.NextXP.." XP")
        hint.Text="AUTO ATTACK     •     NEXT  LV. "..(picked.Level+1).."     •     +"..training.Gain.." XP / HIT   •   DUMMY "..(nest.DummyLevel or 1)
        hint.Position=U(0,60)
    elseif arena then
        local won=b.Status~="Alive"
        title.Text=won and "VICTORY!" or "ARENA   •   "..arena.Level:upper()
        life(b.HP,b.MaxHP,b.HP.." / "..b.MaxHP.." HP")
        hint.Text=won and "Fight again, or leave and check the world boss" or not rider and "Ride your pet to attack!" or "Block right before a hit for a PERFECT BLOCK"
    elseif b.Status=="Alive" and not carrying then
        title.Text=string.format("STAGE %02d   •   ",b.Stage)..distance(bossDist)
        life(b.HP,b.MaxHP,b.HP.." / "..b.MaxHP.." HP")
        hint.Text=ready>0 and "Egg ready!  Tap HATCH" or timer and "Hatching in "..timer or holding and (inPen and "Click the ground to place your pet" or "Carry your pet to your pen") or bossDist<40 and string.format("Damage %.1f%%   /   Food + gate %d%%",dealt,b.FoodThresholdPercent) or p.StagesCleared>0 and p.StagesCleared<#snap.Bosses and "Gate open!  Stage 02 is behind the first arena" or "Reach the arena to fight the boss"
    else
        title.Text=carrying and (inPen and "PRESS E AT THE ARROW" or "RETURN TO YOUR NEST") or rival and "CHASE THE CARRIER" or e and "CLAIM THE EGG" or "BOSS DEFEATED"
        life(0,1,carrying and distance(homeDist) or b.RespawnAt and "Boss back in  "..theme.FormatTime(b.RespawnAt-now) or target and distance(dist(target.Position)) or e and e.Position and distance(dist(e.Position)) or "Egg in transit")
        hint.Text=ready>0 and "Egg ready!  Tap HATCH" or timer and "Hatching in "..timer or string.format("Your damage  %.1f%%",dealt)
    end
    local dummyPos=(nest and nest.DummyPosition) or world.GetLocalDummyPosition()
    local dummyDist=dummyPos and dist(dummyPos) or math.huge
    if homeGuide and homeDist<=14 then homeGuide=false end
    if dummyGuide and (dummyDist<=15 or p.Training) then dummyGuide=false end
    guide.Visible=homeGuide or dummyGuide or carrying or (holding and not inPen)
    if guide.Visible then
        local cam=workspace.CurrentCamera
        local targetPos=(dummyGuide and dummyPos) or nest.Position
        local targetDist=(dummyGuide and dummyDist) or homeDist
        local targetName=dummyGuide and "Your Dummy" or p.PenId:gsub("_"," ")
        local point=cam.CFrame:PointToObjectSpace(targetPos)
        local angle=math.atan2(point.X,-point.Z)
        local dir=math.abs(angle)<.35 and "Ahead" or math.abs(angle)>2.7 and "Behind" or angle<0 and "Left" or "Right"
        guide.Text=targetName.."  •  "..dir.."  •  "..distance(targetDist)
    end
    if modal then
        if lastKey~=modalKey() then render() end
        if modal=="Inventory" then panels.tick(body,p) end
        if modal=="Boss" then bossPanel.tick(body,snap.Bosses) end
        local balance=body:FindFirstChild("Balance")
        if balance then balance.Text=theme.FormatNumber(p.Coins).." coins" end
        local counter=body:FindFirstChild("Timer")
        if counter then counter.Text=timer or distance(homeDist) end
    end
end
local lastBossStatus={}
local syncAdmin=adminPanel.start(root,active,notify)
refresh=function(nextSnap)
    if nextSnap.Revision<snap.Revision then return end
    local deposited=snap.Player.CarriedEggId and not nextSnap.Player.CarriedEggId and #(nextSnap.Player.Nest.Eggs or {})>#(snap.Player.Nest.Eggs or {})
    local before=snap.Player
    snap=nextSnap
    if deposited then notify("Egg placed! Incubating...") end
    if nextSnap.Player.StagesCleared>before.StagesCleared then
        local cleared=nextSnap.Player.StagesCleared
        notify(cleared<#nextSnap.Bosses and string.format("STAGE %02d CLEARED!  The gate is opening",cleared) or string.format("STAGE %02d CLEARED!",cleared))
    end
    for i,b in nextSnap.Bosses do
        local old=lastBossStatus[i]
        if old=="Defeated" and b.Status=="Alive" and nextSnap.Player.StagesCleared>=i-1 then
            notify(string.format("The Stage %02d world boss is back!",i))
        end
        lastBossStatus[i]=b.Status
    end
    luckText.Text="Luck +"..(nextSnap.Player.Luck or 0).."%"
    local charm=nextSnap.Player.LastCharm
    if charm and before.Charms and charm.Id~=(before.LastCharm and before.LastCharm.Id or 0) then
        task.delay(4.2,function() notify(charm.Rarity.." charm!  Wear it in Equip for +"..charm.Luck.."% luck") end)
    end
    local loot=nextSnap.Player.LastLoot
    if loot and before.Materials and loot.Id~=(before.LastLoot and before.LastLoot.Id or 0) then
        local names={}
        for _,item in loot.Items do table.insert(names,item.Count.." "..(gearCatalog.Materials[item.Key] and gearCatalog.Materials[item.Key].Name or item.Key)) end
        task.delay(2.1,function() notify("Got "..table.concat(names,", ")) end)
    end
    local craftable=forge.ready(nextSnap.Player)
    craftBadge.Text=craftable>0 and tostring(craftable) or ""
    if before.HeldPetId and not nextSnap.Player.HeldPetId then
        for _,v in nextSnap.Player.Pets do
            if v.Id==before.HeldPetId and v.InPen then notify(fullName(v).." is farming +$"..v.IncomePerSecond.." / sec") end
        end
    end
    local p=snap.Player
    local sum=income()
    cash.Text=theme.FormatNumber(p.Coins)
    rate.Text="+"..theme.FormatNumber(sum).."/s"
    food.Text=theme.FormatNumber(p.Food).." Food"
    local pet=active()
    displayHit(p.Training,pet)
    companion.Visible=pet~=nil
    if pet then
        if portrait~=fullName(pet) then
            thumb:ClearAllChildren()
            icon(thumb,"Pet:"..pet.Species,2,0,68,true,pet.Mutation)
            portrait=fullName(pet)
        end
        petName.Text=fullName(pet).."  Lv."..pet.Level
        speed.Text=pet.Speed.." SPD"
        hp(pet.HP,pet.MaxHP,pet.HP.." / "..pet.MaxHP.." HP")
        xp(pet.XP,pet.NextXP,pet.XP.." / "..pet.NextXP.." XP")
    end
    local newlyPickedId: string? = nil
    for _,v in p.Pets do
        if prevInPenMap[v.Id]==true and not v.InPen then
            newlyPickedId=v.Id
            justPickedUpIds[v.Id]=os.clock()
            selected=v.Id
        end
        prevInPenMap[v.Id]=v.InPen
    end
    live()
    renderHotbar(newlyPickedId)
    world.Sync(snap)
    syncAdmin(snap)
end

layout=function()
    local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
    if math.min(w,h)<1 then return end
    local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
    local s=math.clamp(math.min(w/980,h/620),.64,1.16)*(compact and .82 or 1)
    for _,scale in groups do scale.Scale=s end
    local narrow=w<535 and h>=400
    local top=narrow and 74 or 6
    if w<535 and not narrow then groups[status].Scale=math.min(s,(w-160)/356) end
    status.Position=UDim2.new(.5,w<535 and not narrow and 66 or 0,0,top)
    local menuScale=math.min(s,math.max(.49,(h-12-106*s-(touch and 98 or 12))/278))
    groups[menu].Scale=menuScale
    menu.Position=UDim2.new(0,12,0,math.max(110*s+139*menuScale+7, h*(touch and .43 or .5)))
    local floating=touch or narrow
    if touch then groups[acts].Scale=math.max(.74,s) end
    acts.Position=UDim2.new(1,-12,floating and .5 or 1,floating and math.floor(57*s)-((touch and h<380) and 30 or 0) or -15)
    companion.AnchorPoint=A(0,1); companion.Position=UDim2.new(0,12,1,-10); hotbarScale.Scale=math.clamp(s,0.72,1.08); animalsScale.Scale=math.min((w-24)/410,(h-110)/480,1.08)
    if w<535 then
        groups[readyGroup].Scale=math.min(.62,s)
        groups[stopGroup].Scale=math.min(.58,s)
    end
    if narrow and touch then groups[companion].Scale=math.clamp((w-160)/276,.5,s) end
    settingsPanel.scale.Scale=math.min((w-22)/590,(h-20)/536,1.2)
    winScale.Scale=math.min((w-24)/600,(h-36)/392,1.16)
    guide.Position=UDim2.new(.5,0,1,-math.floor(115*s)-10)
    guide.Size=U(math.min(300*s,w-24),26*s)
    toast.Size=U(math.min(w-28,490*s),30*s)
    local toastY=top+math.ceil(87*s)
    if modal then
        toastY=math.max(0,math.floor((h-390*winScale.Scale)*.5-32*s-5))
        win.Position=UDim2.new(.5,0,.5,toastY==0 and 6 or 0)
    end
    toast.Position=U(w*.5,toastY)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
UIS.InputBegan:Connect(function(input,processed)
    if processed or revealing or UIS:GetFocusedTextBox() then return end
    local code=input.KeyCode
    if modal then
        if code==Enum.KeyCode.P or code==Enum.KeyCode.ButtonB or code==Enum.KeyCode.X then close() end
        return
    end
    if input.UserInputType==Enum.UserInputType.MouseButton1 then
        for _,element in playerGui:GetGuiObjectsAtPosition(input.Position.X,input.Position.Y) do
            if element:IsA("GuiButton") then return end
        end
        if snap.Player.HeldPetId then placePetAt(UIS:GetMouseLocation()) return end
        if not world.IsPointingAtOwnDummy(Vector2.new(input.Position.X,input.Position.Y)) then doAttack() end
    elseif code==Enum.KeyCode.P then open("Pets")
    elseif code==Enum.KeyCode.R and mount.Visible then toggleMount()
    elseif code==Enum.KeyCode.F and attack.Visible then doAttack()
    elseif code==Enum.KeyCode.E and egg.Visible then doEgg()
    elseif code==Enum.KeyCode.G and hold.Visible then doHold()
    elseif code==Enum.KeyCode.Q and guard.Visible then doBlock()
    elseif code.Value>=Enum.KeyCode.One.Value and code.Value<=Enum.KeyCode.Nine.Value then
        local idx=(code.Value-Enum.KeyCode.One.Value)+1
        local targetPet=carriedPetsCache[idx]
        if targetPet then
            selected=targetPet.Id
            if snap.Player.MountedPetId==targetPet.Id then net.DismountPet() else net.MountPet(targetPet.Id) end
            refresh(snap)
        end
    end
end)
UIS.TouchTap:Connect(function(positions,processed)
    if processed or revealing or modal or not snap.Player.HeldPetId then return end
    placePetAt(positions[1],true)
end)
net.On("StateChanged",refresh)
net.On("Notification",function(kind,msg) notify(msg,kind=="Warning") end)
net.On("PetHatched",function(pet)
    if pet.DevSample or revealing then return end
    revealing=true
    pendingHatch=nil
    task.defer(function()
        settingsPanel.window.Visible=false
        modal=nil shade.Visible=false win.Visible=false hud.Visible=false
        hatchShow(root,pet,fullName(pet).."  •  "..(pet.WeightKg or 1).." kg",odds(pet.Odds))
        selected=pet.Id
        revealing=false
        open("Hatch")
    end)
end)
local RESULT_MESSAGES: { [string]: string } = {
	NOT_READY = "Server is still loading — please wait",
	NO_CHARACTER = "Character not ready yet",
	TOO_FAR = "Too far! Move closer to target or your Nest",
	COOLDOWN = "On cooldown — wait a moment",
	NO_PET = "Pet not found",
	PET_BUSY = "Remove pet from Pen or dismount first",
	NOT_MOUNTED = "Mount your pet first! (Press R)",
	BOSS_INACTIVE = "Boss is defeated — wait for respawn",
	EGG_UNAVAILABLE = "Egg is not available yet",
	CARRYING = "Cannot do that while carrying an egg",
	BAD_TARGET = "Target is not carrying the egg",
	NOT_CARRIER = "You are not carrying that egg",
	NEST_BUSY = "Nest full! Hatch an egg or upgrade your house",
    INCUBATING = "This egg is still incubating",
    NO_COINS = "Not enough coins. Place pets in your pen!",
    MAX_LEVEL = "Already fully upgraded",
    NOT_TRAINING = "Start training first",
	NO_FOOD = "No Boss Food! Deal 10%+ boss damage to earn food",
	TRAINING_ACTIVE = "Leave training before attacking",
	PEN_FULL = "Pen is full (max 4 pets)",
	STAGE_LOCKED = "Beat the boss before this gate first",
	NOT_ADMIN = "Only the developers can use this",
	PET_LIMIT = "Too many pets. Remove some first",
	NOT_IN_PEN = "Walk into your own pen to place this pet",
	NOT_HOLDING = "You are not holding a pet",
	NO_CHARM = "You do not own that charm yet",
	STUNNED = "You are stunned!",
	IN_ARENA = "Finish or leave this arena first",
	NOT_IN_ARENA = "You are not in an arena",
	NO_MATERIALS = "Not enough boss parts. Beat the boss again!",
	ALREADY_OWNED = "You already have this piece",
	GEAR_LIMIT = "You have enough copies of this piece",
	NOT_CRAFTED = "Craft this piece first",
	RATE_LIMIT = "Slow down — sending actions too fast",
}


local success={
    PickUpEgg="Egg secured! Follow the trail and press E at the nest",
    UpgradeHouse="House upgraded! New look and an extra egg slot",
    UpgradeDummy="Dummy upgraded! More XP per hit",
    SetPetInPen="Pen updated",
    FeedPet="Fed pet! +25 XP, +35 HP",
    AdminCommand="Admin: done",
    EquipCharm="Charm changed",
    CraftGear="Crafted!",
    WearGear="Outfit changed",
    DressPet="Pet gear changed",
    EnterArena="Fight!",
    LeaveArena="Back to the world",
    AttackCarrier="Egg dropped!",
}
net.On("ActionResult",function(res)
    if res.Action=="ClaimIndex" then
        pendingClaim=nil
        if res.Ok then notify("+"..res.CoinsEarned.." coins   +"..res.FoodEarned.." food")
        else notify(res.Code=="INDEX_LOCKED" and "Pet locked" or res.Code=="ALREADY_CLAIMED" and "Already claimed" or res.Code,true) end
        return
    end
    if not res.Ok then
        if res.Action=="StrikeDummy" and res.Code=="COOLDOWN" then return end
        if res.Code=="BLOCKING" then return end
        if res.Action=="Block" then guardReady=os.clock()+.3 end
        if res.Action=="HatchEgg" then pendingHatch=nil end
        if res.Action=="TrainManual" or res.Action=="TrainPet" then world.CancelPendingFirstStrike() end
        if res.Code~="UNCHANGED" then notify(RESULT_MESSAGES[res.Code] or res.Code,true) end
        return
    end
    if res.Action=="CraftGear" then require(ui.Sfx).chime(nil,.3,1) end
    if success[res.Action] then notify(success[res.Action]) end
end)
gui.Enabled=true
layout()
net.Init()
refresh(net.GetSnapshot())
while root.Parent do
    task.wait(.2)
    live()
end

