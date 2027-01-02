-- Egg Riders Stud HUD | real v0.5.0 actions via the existing client adapter
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local gui=playerGui:WaitForChild("EggRidersHUD",30) or playerGui:WaitForChild("EggRidersHUD")
local modules=RS:WaitForChild("Modules")
local ui=modules:WaitForChild("UI")
local uiKit=ui:WaitForChild("Kit")
local uiHUD=ui:WaitForChild("HUD")
local uiScreens=ui:WaitForChild("Screens")
local uiCutscenes=ui:WaitForChild("Cutscenes")
local uiManagers=ui:WaitForChild("Managers")
local netDir=modules:WaitForChild("Net")
local worldDir=modules:WaitForChild("World")
local worldRenderers=worldDir:WaitForChild("Renderers")
local worldInteractables=worldDir:WaitForChild("Interactables")
local fxDir=modules:WaitForChild("FX")
local D=require(uiKit:WaitForChild("Draw"))
local WindowManager=require(uiManagers:WaitForChild("WindowManager"))
local panels=require(uiScreens:WaitForChild("CollectionPanels"))
local GrowingEgg=require(uiScreens:WaitForChild("GrowingEgg"))
local PetsDrawer=require(uiScreens:WaitForChild("PetsDrawer"))
local hatchShow=require(uiCutscenes:WaitForChild("HatchShow"))
local TutorialPanel=require(uiScreens:WaitForChild("TutorialPanel"))
local RideButton=require(uiHUD:WaitForChild("RideButton"))
local BossHealthBar=require(uiHUD:WaitForChild("BossHealthBar"))
local Toast=require(uiHUD:WaitForChild("Toast"))
local Resources=require(uiHUD:WaitForChild("Resources"))
local Hotbar=require(uiHUD:WaitForChild("Hotbar"))
local net=require(netDir:WaitForChild("NetworkAdapter"))
local world=require(worldRenderers:WaitForChild("WorldVisuals"))
local theme=require(uiKit:WaitForChild("UITheme"))
local promptAnimator=require(uiHUD:WaitForChild("PromptAnimator"))
local zoneBanner=require(uiHUD:WaitForChild("ZoneBanner"))
local bossPath=require(RS:WaitForChild("Shared"):WaitForChild("Math"):WaitForChild("BossPath"))
local adminPanel=require(uiHUD:WaitForChild("AdminPanel"))
local topbarController=require(uiHUD:WaitForChild("TopbarController"))
local attackFX=require(fxDir:WaitForChild("AttackFX"))
local diceShow=require(uiCutscenes:WaitForChild("DiceShow"))
local charmShop=require(worldInteractables:WaitForChild("CharmShop"))
local neckCharms=require(worldRenderers:WaitForChild("Charms"):WaitForChild("NeckCharmVisuals"))
local U,A=UDim2.fromOffset,Vector2.new
local box,tile,txt,icon,button,bar=D.box,D.tile,D.text,D.icon,D.button,D.bar
gui.ResetOnSpawn=false gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
local root=box(gui,"StudHUD",0,0,0,0,1)
root.Size=UDim2.fromScale(1,1)
-- Layers, back to front. Every piece of UI goes into one of them; a ZIndex only matters inside its own layer.
local function layer(name,order)
    local f=box(root,name,0,0,0,0,order)
    f.Size=UDim2.fromScale(1,1)
    return f
end
local hud=layer("HUD",1)
local drawers=layer("Drawers",2)
local windowLayer=layer("Windows",3)
local overlays=layer("Overlays",4)
local cutscenes=layer("Cutscenes",5)
zoneBanner.Start(overlays)
promptAnimator.Start()
local groups={}
local function group(name,w,h,ax,ay,x,y)
    local g=box(hud,name,0,0,w,h,2)
    g.AnchorPoint=A(ax,ay) g.Position=UDim2.new(ax,x,ay,y)
    local scale=Instance.new("UIScale",g)
    groups[g]=scale
    return g
end
local snap=net.GetSnapshot()
local selected,dummyGuide=nil,false
local showHints,alerts,compact=true,true,false
local windows,render,layout,refresh
local revealing,pendingHatch=false,nil
local function petById(id)
    for _,v in snap.Player.Pets do if v.Id==id then return v end end
end
local function active()
    local mount=petById(snap.Player.MountedPetId)
    if mount then return mount end
    local held=petById(snap.Player.HeldPetId)
    if held then return held end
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
    local rounded=math.round(value*100)/100
    local whole=math.floor(rounded)
    local frac=rounded-whole
    local digits=tostring(whole):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    if frac>0 then return "≈ 1 in "..digits..string.format("%.2f",frac):sub(2) end
    if math.abs(value-whole)>1e-6 then return "≈ 1 in "..digits end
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
-- Closest available/dropped egg on this stage (preferring within 9 studs per v0.13.1).
local function eggOf(stage)
    local now=workspace:GetServerTimeNow()
    local bestNear,nearDist=nil,math.huge
    local bestAny,anyDist=nil,math.huge
    for _,e in snap.Eggs do
        if e.Stage==stage and (e.Status=="Available" or e.Status=="Dropped")
            and e.Position and (e.PickupAt==nil or now>=e.PickupAt) then
            local d=dist(e.Position)
            if d<=9 and d<nearDist then bestNear,nearDist=e,d end
            if d<anyDist then bestAny,anyDist=e,d end
        end
    end
    return bestNear or bestAny
end
local function focus()
    local p=snap.Player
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
-- Closest rival within reach who is carrying any egg.
local function rivalInReach()
    local best,near=nil,11
    for _,e in snap.Eggs do
        if e.Status=="Carried" and e.CarrierUserId and e.CarrierUserId~=player.UserId then
            local who=Players:GetPlayerByUserId(e.CarrierUserId)
            local hrp=who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
            local d=hrp and dist(hrp.Position) or math.huge
            if d<=near then best,near=e,d end
        end
    end
    return best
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
local toast=Toast.new(overlays)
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
local function notify(msg,fail)
    if alerts or fail then toast.show(msg) end
end
local resources=Resources.new(hud)
groups[resources.group]=resources.scale
local menu=group("Menu",176,112,0,.5,14,0)
menu.Position=UDim2.new(0,14,.4,0)
local menuLayout=Instance.new("UIListLayout",menu)
menuLayout.FillDirection=Enum.FillDirection.Vertical
menuLayout.HorizontalAlignment=Enum.HorizontalAlignment.Left
menuLayout.VerticalAlignment=Enum.VerticalAlignment.Center
menuLayout.SortOrder=Enum.SortOrder.LayoutOrder
menuLayout.Padding=UDim.new(0,10)

local function buildStudMenuBtn(name: string, order: number, labelText: string, gradSeq: ColorSequence, rimColor: Color3, onActivated: (() -> ())?)
    local btn=Instance.new("TextButton")
    btn.Name=name
    btn.LayoutOrder=order
    btn.Size=U(174,50)
    btn.BackgroundColor3=Color3.new(1,1,1)
    btn.BorderSizePixel=0
    btn.Text=""
    btn.AutoButtonColor=false
    btn.ZIndex=3
    btn.Parent=menu
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,8)

    local outerStroke=Instance.new("UIStroke",btn)
    outerStroke.Color=rimColor
    outerStroke.Thickness=3.5
    outerStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

    -- Inner clipped face holding gradient, subtle stud grid, and inner highlight rim
    local face=Instance.new("Frame",btn)
    face.Name="Face"
    face.Size=UDim2.fromScale(1,1)
    face.BackgroundColor3=Color3.new(1,1,1)
    face.BorderSizePixel=0
    face.ClipsDescendants=true
    face.ZIndex=3
    Instance.new("UICorner",face).CornerRadius=UDim.new(0,8)
    local grad=Instance.new("UIGradient",face)
    grad.Rotation=90
    grad.Color=gradSeq

    -- Crisp bright inner border rim matching the reference buttons
    local innerRim=Instance.new("Frame",face)
    innerRim.Name="InnerRim"
    innerRim.Size=UDim2.new(1,-4,1,-4)
    innerRim.Position=U(2,2)
    innerRim.BackgroundTransparency=1
    innerRim.BorderSizePixel=0
    innerRim.ZIndex=5
    Instance.new("UICorner",innerRim).CornerRadius=UDim.new(0,6)
    local innerStroke=Instance.new("UIStroke",innerRim)
    innerStroke.Color=Color3.new(1,1,1)
    innerStroke.Transparency=0.45
    innerStroke.Thickness=2
    innerStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

    local lbl=Instance.new("TextLabel",btn)
    lbl.Name="Label"
    lbl.Position=U(50,5)
    lbl.Size=U(114,38)
    lbl.BackgroundTransparency=1
    lbl.Font=Enum.Font.FredokaOne
    lbl.Text=labelText
    lbl.TextColor3=Color3.new(1,1,1)
    lbl.TextXAlignment=Enum.TextXAlignment.Left
    lbl.TextScaled=true
    lbl.ZIndex=7
    local lblStroke=Instance.new("UIStroke",lbl)
    lblStroke.Color=rimColor
    lblStroke.Thickness=3.5
    lblStroke.LineJoinMode=Enum.LineJoinMode.Round

    local btnScale=Instance.new("UIScale",btn)
    btn.MouseEnter:Connect(function() btnScale.Scale=1.035 end)
    btn.MouseLeave:Connect(function() btnScale.Scale=1 end)
    btn.MouseButton1Down:Connect(function() btnScale.Scale=0.96 end)
    btn.MouseButton1Up:Connect(function() btnScale.Scale=1 end)
    if onActivated then
        btn.Activated:Connect(function() btnScale.Scale=1 onActivated() end)
    end
    return btn
end

-- Shop button (top, bright green; UI frame & button only)
local SHOP_RIM=Color3.fromRGB(10,56,12)
local shopBtn=buildStudMenuBtn("Shop",1,"Shop",ColorSequence.new({
    ColorSequenceKeypoint.new(0,Color3.fromRGB(112,255,82)),
    ColorSequenceKeypoint.new(0.45,Color3.fromRGB(42,222,36)),
    ColorSequenceKeypoint.new(1,Color3.fromRGB(16,174,20)),
}),SHOP_RIM,nil)
local shopIcon=icon(shopBtn,"shop",5,4,42)
if shopIcon then shopIcon.ZIndex=7 end

-- Index button (below Shop, sky-blue stud plate matching reference image)
local INDEX_RIM=Color3.fromRGB(10,38,72)
local indexBtn=buildStudMenuBtn("Index",2,"Index",ColorSequence.new({
    ColorSequenceKeypoint.new(0,Color3.fromRGB(115,228,255)),
    ColorSequenceKeypoint.new(0.45,Color3.fromRGB(34,176,255)),
    ColorSequenceKeypoint.new(1,Color3.fromRGB(14,124,240)),
}),INDEX_RIM,function() windows.open("Index") end)
local bookHolder=box(indexBtn,"BookIcon",11,9,32,32,7)
do
    local cover=Instance.new("Frame",bookHolder)
    cover.Name="Cover"
    cover.Size=U(24,28)
    cover.Position=U(4,2)
    cover.BackgroundColor3=Color3.new(1,1,1)
    cover.BorderSizePixel=0
    cover.ZIndex=7
    Instance.new("UICorner",cover).CornerRadius=UDim.new(0,4)
    local cg=Instance.new("UIGradient",cover) cg.Rotation=90 cg.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(205,222,238))
    local cs=Instance.new("UIStroke",cover)
    cs.Color=INDEX_RIM
    cs.Thickness=2.4
    local spine=Instance.new("Frame",cover)
    spine.Name="Spine"
    spine.Size=U(5,28)
    spine.Position=U(0,0)
    spine.BackgroundColor3=Color3.fromRGB(190,214,236)
    spine.BorderSizePixel=0
    spine.ZIndex=8
    Instance.new("UICorner",spine).CornerRadius=UDim.new(0,3)
    local line1=Instance.new("Frame",cover)
    line1.Size=U(12,3) line1.Position=U(8,7)
    line1.BackgroundColor3=Color3.fromRGB(58,86,118)
    line1.BorderSizePixel=0 line1.ZIndex=8
    Instance.new("UICorner",line1).CornerRadius=UDim.new(1,0)
    local line2=Instance.new("Frame",cover)
    line2.Size=U(12,3) line2.Position=U(8,13)
    line2.BackgroundColor3=Color3.fromRGB(58,86,118)
    line2.BorderSizePixel=0 line2.ZIndex=8
    Instance.new("UICorner",line2).CornerRadius=UDim.new(1,0)
    local line3=Instance.new("Frame",cover)
    line3.Size=U(9,3) line3.Position=U(8,19)
    line3.BackgroundColor3=Color3.fromRGB(58,86,118)
    line3.BorderSizePixel=0 line3.ZIndex=8
    Instance.new("UICorner",line3).CornerRadius=UDim.new(1,0)
end

local sideBar=group("SideBar",82,174,1,.5,-14,0)
sideBar.Position=UDim2.new(1,-14,.4,0)
local sideBarLayout=Instance.new("UIListLayout",sideBar)
sideBarLayout.FillDirection=Enum.FillDirection.Vertical
sideBarLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
sideBarLayout.VerticalAlignment=Enum.VerticalAlignment.Center
sideBarLayout.SortOrder=Enum.SortOrder.LayoutOrder
sideBarLayout.Padding=UDim.new(0,12)
local sideBarList={{"Eggs","eggIcon","gold"},{"Pets","paw","blue"}}
for i,m in sideBarList do
    local name=m[1]
    local f=tile(sideBar,name,0,0,80,80,m[3],3,function() windows.open(name) end)
    f.LayoutOrder=i
    icon(f,m[2],11,0,58,true)
    txt(f,"Caption",name,2,50,76,23)
end
local function ride(pet)
    if not pet then return end
    if snap.Player.MountedPetId==pet.Id then net.DismountPet()
    elseif pet.InPen then notify("Take this pet out of the pen first",true)
    else selected=pet.Id net.MountPet(pet.Id) end
end
local function toggleMount()
    local pet=active()
    if pet and pet.InPen then windows.open("Pets") else ride(pet) end
end
local function toggleHoldPet(pet)
    if not pet then return end
    if snap.Player.HeldPetId==pet.Id then
        net.StowPet()
    else
        if snap.Player.CarriedEggId then notify("Place your egg before holding a pet",true) return end
        selected=pet.Id
        net.HoldPet(pet.Id)
    end
end
local biteReady=0
local function doAttack()
    local p=snap.Player
    local b=focus()
    if not p.MountedPetId or p.Training or os.clock()<biteReady then return end
    biteReady=os.clock()+.65
    local ch=player.Character
    local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
    if hrp then
        attackFX.hitbox(hrp,16,Color3.fromRGB(115,244,255),0.45)
    end
    local e=rivalInReach()
    if e then net.AttackCarrier(e.CarrierUserId,e.Id)
    elseif b.Status=="Alive" and bossDistance(b)<=16 then net.AttackBoss(b.Stage,b.Round)
    else world.Swing() end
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
local rideUI=RideButton.new(hud,toggleMount)
local mount=rideUI.group
groups[mount]=rideUI.scale
local bossBar=BossHealthBar.new(hud)
groups[bossBar.group]=bossBar.scale
local shade=box(windowLayer,"Shade",0,0,0,0,10,"TextButton")
shade.Size=UDim2.fromScale(1,1) shade.BackgroundColor3=Color3.new() shade.BackgroundTransparency=.45 shade.Visible=false
local win=tile(windowLayer,"PageWindow",0,0,586,377,"navy",11)
win.AnchorPoint=A(.5,.5) win.Position=UDim2.fromScale(.5,.5) win.Visible=false win.Active=true
local winScale=Instance.new("UIScale",win)
local header=tile(win,"Header",-3,-6,592,63,"blue",5)
local heading=txt(header,"Title","",19,6,467,43,"white",true)
local body=box(win,"Body",0,60,586,310,3)
local hotbar
local function renderHotbar(bounceId)
    local p=snap.Player
    local allowed=not revealing and not p.Training and not world.IsInTrainingMode() and not windows.coversHud()
    hotbar.render(p,selected,allowed,bounceId)
end
windows=WindowManager.new({
    shade=shade,
    hud=hud,
    sideBar=sideBar,
    canOpen=function() return not revealing end,
    onChanged=function(name,previous)
        if name and not previous and name~="Hatch" then local pet=active() selected=pet and pet.Id end
        renderHotbar()
        layout()
        if name then render() else refresh(snap) end
    end,
})
button(header,"Close","X",529,4,53,50,"red",windows.close)
shade.Activated:Connect(windows.close)
local settingsPanel=require(uiScreens:WaitForChild("SettingsPanel")).new(windowLayer,windows.close,require(uiKit:WaitForChild("Sfx")),world)
local shopPanel=require(uiScreens:WaitForChild("CharmShopPanel")).new(windowLayer,{buy=net.BuyNeckCharm,equip=net.EquipNeckCharm,close=windows.close})
local growingEggsPanel=GrowingEgg.new(drawers,{close=windows.close,hatch=hatch,growAll=function() net.GrowAllEggs() end,notify=notify})
local petsDrawer=PetsDrawer.new(drawers,{
    close=windows.close,
    notify=notify,
    getPlayer=function() return snap.Player end,
    select=function(petId) selected=petId end,
    setInPen=net.SetPetInPen,
    dismount=net.DismountPet,
})
windows.register("Pets",{kind="drawer",setVisible=petsDrawer.setVisible})
windows.register("Eggs",{kind="drawer",setVisible=growingEggsPanel.setVisible})
windows.register("CharmShop",{kind="window",setVisible=shopPanel.setVisible})
windows.register("Settings",{kind="window",setVisible=function(visible)
    settingsPanel.window.Visible=visible
    topbarController.setSettingsOpen(visible)
end})
-- The Index and the hatch result are two pages of the same frame.
local page={kind="window",setVisible=function(visible) win.Visible=visible end}
windows.register("Index",page)
windows.register("Hatch",page)
local function holdFromHotbar(pet)
    toggleHoldPet(pet)
    refresh(snap)
end
hotbar=Hotbar.new(hud,holdFromHotbar)
local function guideToDummy()
    if windows.current() then windows.close() end
    if snap.Player.Training and snap.Player.MountedPetId then
        net.TrainManual(snap.Player.MountedPetId)
        return
    end
    local dummyPos=(snap.Player.Nest and snap.Player.Nest.DummyPosition) or world.GetLocalDummyPosition()
    local far=not dummyPos or dist(dummyPos)>15
    dummyGuide=far
    notify(far and "Follow the guide, then step into the circle by your dummy" or "Step into the circle by your dummy")
end
local autoMountedForTraining=false
local function stopTraining()
    if snap.Player.Training and snap.Player.MountedPetId then
        net.TrainManual(snap.Player.MountedPetId)
        if autoMountedForTraining then
            autoMountedForTraining=false
            net.DismountPet()
        end
    end
end
local function petTrain(pet)
    if snap.Player.Training and snap.Player.MountedPetId then
        stopTraining()
        return
    end
    guideToDummy()
end
local stopGroup=group("Training",224,56,.5,1,0,-12)
local leave=button(stopGroup,"Leave","LEAVE",0,0,224,56,"red",stopTraining)
stopGroup.Visible=false
world.SetNotifyCallback(notify)
-- Standing in the training circle: mount a pet if needed, then train. Returning false waits for a step out and back in.
world.SetTrainZoneCallback(function()
    local p=snap.Player
    if windows.current() or revealing then return end
    if p.CarriedEggId then notify("Place your egg before training",true) return false end
    if p.HeldPetId then notify("Put your pet down before training",true) return false end
    local pet=active()
    if not pet or pet.InPen or pet.HP<=0 then notify("No healthy pet in your bag to train",true) return false end
    selected=pet.Id
    autoMountedForTraining=(p.MountedPetId==nil)
    if p.MountedPetId~=pet.Id then net.MountPet(pet.Id) end
    dummyGuide=false
    net.TrainManual(pet.Id)
    notify("Auto training!  Press LEAVE to stop")
end)
world.SetTrainDummyCallback(function()
    if snap.Player.CarriedEggId then notify("Place your egg before training",true) return end
    if not snap.Player.MountedPetId then notify("Mount your pet first! (Press R)",true) return end
    local pet = petById(snap.Player.MountedPetId)
    if not pet or pet.HP<=0 then notify("Wait for your pet to recover",true) return end
    local dummyPos=(snap.Player.Nest and snap.Player.Nest.DummyPosition) or world.GetLocalDummyPosition()
    if dummyPos and dist(dummyPos)>15 then notify("Move within 15 studs of your Training Dummy",true) return end
    selected = pet.Id
    if windows.current() then windows.close() end
    dummyGuide = false
    if snap.Player.Training then return end
    autoMountedForTraining = false
    net.TrainManual(pet.Id)
    notify("Auto training! Your pet attacks by itself  •  Press LEAVE to stop")
end)
world.SetTrainingStateCallback(function(inMode)
    stopGroup.Visible = inMode or (snap.Player.Training ~= nil)
end)
local petColors={Starter="blue",Common="teal",Uncommon="green",Rare="purple",Epic="gold",Legendary="red"}
local function setChoice(id) selected=id render() end
local lastKey=""
local function modalKey()
    local modal=windows.current()
    if modal=="Settings" or modal=="CharmShop" then return modal end
    local p=snap.Player local pet=petById(selected) or active()
    if modal=="Index" then return panels.key(modal,p) end
    if modal=="Eggs" then return GrowingEgg.key(p) end
    if modal=="Pets" then return PetsDrawer.key(p) end
    return table.concat({modal or "",tostring(selected),#p.Pets,p.Food,p.Nest.Status,
        p.MountedPetId or "",p.HeldPetId or "",tostring(p.CarriedEggId),tostring(pet and pet.InPen),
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
    local modal=windows.current()
    if not modal then return end
    lastKey=modalKey()
    if modal=="Settings" or modal=="CharmShop" then return end
    body:ClearAllChildren()
    local data=snap.Player local nest=data.Nest
    local pet=petById(selected) or active()
    local sum,count=income()
    heading.Text=({Pets="My pets",Eggs="Growing Eggs",Index="Index",Settings="Settings",Hatch="New companion!"})[modal]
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
    elseif modal=="Eggs" then
        growingEggsPanel.render(data)
    elseif modal=="Pets" then
        petsDrawer.render(data,count)
    else
        local key="chest" local color="green"
        if pet then key="Pet:"..pet.Species color=petColors[pet.Rarity] or "purple" end
        local slot=tile(body,"Artwork",20,24,199,206,color,3)
        icon(slot,key,12,11,175,true,pet and pet.Mutation)
        if modal=="Hatch" and pet then
            txt(body,"Species",fullName(pet),231,15,338,42,shades[pet.Mutation] or "FFF074")
            txt(body,"Odds",odds(pet.Odds),230,62,338,40,"FFF074")
            if pet.EggOdds and pet.EggType then
                local eggLabel=(pet.EggType:gsub("(%l)(%u)","%1 %2"))
                row(eggLabel,odds(pet.EggOdds),103)
                row(pet.Rarity,odds(pet.SpeciesOdds),129)
                row(pet.Mutation or "Mutation",pet.MutationOdds and odds(pet.MutationOdds) or "None",155)
            else
                row(pet.Rarity,odds(pet.SpeciesOdds),114)
                row(pet.Mutation or "Mutation",pet.MutationOdds and odds(pet.MutationOdds) or "None",154)
            end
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
                    windows.close()
                end)
                button(body,"HoldNew","Hold to place",405,184,155,44,"teal",function()
                    selected=pet.Id windows.close() net.HoldPet(pet.Id)
                end)
            end
            if waiting>0 then
                button(body,"Visit","My Animals",239,236,140,46,"blue",function() windows.open("Pets") end)
                button(body,"Next","NEXT EGG! ("..waiting..")",387,236,173,46,"gold",hatch)
            else
                button(body,"Visit","My Animals",239,236,321,46,"blue",function() windows.open("Pets") end)
            end
        end
        if modal~="Hatch" then button(body,"OpenPets","My pets",21,241,196,49,"blue",function() windows.open("Pets") end) end
    end
end
local function hintKey(k)
    return showHints and UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse and (" ["..k.."]") or ""
end
local function live()
    local p=snap.Player
    local b=focus()
    if not b then return end
    local holding=p.HeldPetId~=nil
    local inPen=world.InsideOwnPen()
    local nest=p.Nest
    local homeDist=dist(nest.Position)
    local carrying=p.CarriedEggId~=nil
    local rider=p.MountedPetId~=nil
    local picked=active()
    local training=p.Training
    local showBossBar=b.Status=="Alive" and bossDistance(b)<60 and not training and not world.IsInTrainingMode()
    bossBar.update(b,showBossBar)
    mount.Visible=not carrying and not training and not world.IsInTrainingMode() and (picked~=nil)
    local rideMode=rider and "unmount" or (picked and picked.InPen) and "pets" or "ride"
    rideUI.update(rideMode,picked,UIS.PreferredInput==Enum.PreferredInput.Touch)
    local hotbarLift=hotbar.group.Visible and (math.floor(hotbar.group.Size.Y.Offset*hotbar.scale.Scale)+18) or 14
    mount.Position=UDim2.new(.5,0,1,-hotbarLift)
    local function distance(d) return d==math.huge and "..." or math.floor(d+.5).." studs" end
    stopGroup.Visible=(training~=nil or world.IsInTrainingMode())
    local dummyPos=(nest and nest.DummyPosition) or world.GetLocalDummyPosition()
    local dummyDist=dummyPos and dist(dummyPos) or math.huge
    if dummyGuide and (dummyDist<=15 or p.Training) then dummyGuide=false end
    local modal=windows.current()
    if modal then
        if lastKey~=modalKey() then render() end
        if modal=="Eggs" then growingEggsPanel.tick(p) end
        local balance=body:FindFirstChild("Balance")
        if balance then balance.Text=theme.FormatNumber(p.Coins).." coins" end
        local counter=body:FindFirstChild("Timer")
        if counter then
            local timer=nest.HatchAt and theme.FormatTime(nest.HatchAt-workspace:GetServerTimeNow())
            counter.Text=timer or distance(homeDist)
        end
    end
end
-- With the drawers, so an open window still covers the admin button.
local syncAdmin=adminPanel.start(drawers,active,notify)
local tutorialPanel=TutorialPanel.new(overlays,function(species)
    net.ChooseStarterPet(species)
end)
topbarController.init({
    canOpen=function()
        return not revealing and not tutorialPanel.isOpen()
    end,
    onOpen=function()
        if windows.current()~="Settings" then windows.open("Settings") end
    end,
    onClose=function()
        if windows.current()=="Settings" then windows.close() end
    end,
})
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
    if before.HeldPetId and not nextSnap.Player.HeldPetId then
        for _,v in nextSnap.Player.Pets do
            if v.Id==before.HeldPetId and v.InPen then notify(fullName(v).." is farming +$"..v.IncomePerSecond.." / sec") end
        end
    end
    local p=snap.Player
    resources.update(p.Coins,p.Food)
    local pet=active()
    displayHit(p.Training,pet)
    local newlyPickedId=hotbar.trackPickups(p.Pets)
    if newlyPickedId then selected=newlyPickedId end
    live()
    renderHotbar(newlyPickedId)
    world.Sync(snap)
    neckCharms.sync(snap.Riders)
    shopPanel.sync(p)
    syncAdmin(snap)
    tutorialPanel.sync(snap.Player.Tutorial)
end

layout=function()
    local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
    if math.min(w,h)<1 then return end
    local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
    local s=math.clamp(math.min(w/980,h/620),.64,1.16)*(compact and .82 or 1)
    for _,scale in groups do scale.Scale=s end
    local narrow=w<535 and h>=400
    local top=narrow and 74 or 6
    if w<535 then groups[bossBar.group].Scale=math.min(s,(w-24)/470) end
    bossBar.group.Position=UDim2.new(.5,0,0,top)
    local menuScale=math.min(s,math.max(.49,(h-12-106*s-(touch and 98 or 12))/104))
    groups[menu].Scale=menuScale
    menu.Position=UDim2.new(0,14,.4,0)
    hotbar.scale.Scale=math.clamp(s,0.72,1.08)
    local drawerScale=math.clamp(math.min((w-28)/680,(h-90)/520),.44,.80)
    petsDrawer.scale.Scale=drawerScale
    growingEggsPanel.scale.Scale=drawerScale
    tutorialPanel.scale.Scale=math.min((w-24)/700,(h-24)/490,1.08)
    if w<535 then
        groups[stopGroup].Scale=math.min(.58,s)
        groups[mount].Scale=math.min(.78,s)
    end
    settingsPanel.scale.Scale=math.min((w-22)/590,(h-20)/536,1.2)
    shopPanel.scale.Scale=math.min((w-24)/680,(h-36)/430,1.5)
    winScale.Scale=math.min((w-24)/600,(h-36)/392,1.16)
    local toastH=math.max(28,math.round(38*s))
    local toastY=top+math.ceil(16*s)
    if windows.coversHud() then
        local tall=windows.current()=="CharmShop" and shopPanel.window.Size.Y.Offset*shopPanel.scale.Scale or 390*winScale.Scale
        toastY=math.max(0,math.floor((h-tall)*.5-toastH-6))
        win.Position=UDim2.new(.5,0,.5,toastY==0 and 6 or 0)
    end
    toast.place(toastY,toastH)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
UIS.InputBegan:Connect(function(input,processed)
    if processed or revealing or UIS:GetFocusedTextBox() then return end
    local code=input.KeyCode
    if tutorialPanel.isOpen() then return end
    if windows.current() then
        if code==Enum.KeyCode.P or code==Enum.KeyCode.ButtonB or code==Enum.KeyCode.X then windows.close() end
        return
    end
    if input.UserInputType==Enum.UserInputType.MouseButton1 then
        for _,element in playerGui:GetGuiObjectsAtPosition(input.Position.X,input.Position.Y) do
            if element:IsA("GuiButton") then return end
        end
        if snap.Player.HeldPetId then placePetAt(UIS:GetMouseLocation()) return end
        if not world.IsPointingAtOwnDummy(Vector2.new(input.Position.X,input.Position.Y)) then doAttack() end
    elseif code==Enum.KeyCode.P then windows.open("Pets")
    elseif code==Enum.KeyCode.R and mount.Visible then toggleMount()
    elseif code.Value>=Enum.KeyCode.One.Value and code.Value<=Enum.KeyCode.Nine.Value then
        local idx=(code.Value-Enum.KeyCode.One.Value)+1
        local targetPet=hotbar.petAt(idx)
        if targetPet then holdFromHotbar(targetPet) end
    end
end)
UIS.TouchTap:Connect(function(positions,processed)
    if processed or revealing or tutorialPanel.isOpen() or windows.current() or not snap.Player.HeldPetId then return end
    placePetAt(positions[1],true)
end)
net.On("StateChanged",refresh)
net.On("Notification",function(kind,msg) notify(msg,kind=="Warning") end)
net.On("PetHatched",function(pet)
    if pet.DevSample or pet.OriginStage==0 or revealing then return end
    revealing=true
    pendingHatch=nil
    task.defer(function()
        windows.hideAll()
        renderHotbar()
        -- The neck charm's dice come first. The server threw them when it hatched the egg.
        local roll=snap.Player.LastRoll
        if roll and roll.PetId==pet.Id then diceShow(cutscenes,roll) end
        hatchShow(cutscenes,pet,fullName(pet).."  •  "..(pet.WeightKg or 1).." kg",odds(pet.Odds))
        selected=pet.Id
        revealing=false
        windows.open("Hatch")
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
    NO_GROWING_EGGS = "No eggs are growing right now",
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
	ALREADY_OWNED = "You already own that charm",
	RATE_LIMIT = "Slow down — sending actions too fast",
	INVALID_STARTER = "Invalid starter animal",
	ALREADY_SELECTED = "You already chose your starter animal",
	TUTORIAL_INACTIVE = "Tutorial is not active",
	INVALID_STEP = "Cannot do that in this tutorial step",
	STARTER_PROTECTED = "Starter pet cannot be sold",
	CANNOT_SELL = "Cannot sell this pet right now",
	LAST_PET = "Cannot sell your last pet",
}


local success={
    PickUpEgg="Egg secured! Follow the trail and press E at the nest",
    UpgradeHouse="House upgraded! New look and an extra egg slot",
    UpgradeDummy="Dummy upgraded! More XP per hit",
    SetPetInPen="Pen updated",
    FeedPet="Fed pet! +25 XP, +35 HP",
    AdminCommand="Admin: done",
    BuyNeckCharm="New charm! Its dice roll every time you hatch an egg",
    EquipNeckCharm="Charm changed",
    AttackCarrier="Egg dropped!",
    ChooseStarterPet="Welcome! Your starter companion is ready!",
    GrowAllEggs="All eggs are ready to hatch!",
}
net.On("ActionResult",function(res)
    if res.Action=="ClaimIndex" then
        pendingClaim=nil
        if res.Ok then notify("+"..res.CoinsEarned.." coins   +"..res.FoodEarned.." food")
        else notify(res.Code=="INDEX_LOCKED" and "Pet locked" or res.Code=="ALREADY_CLAIMED" and "Already claimed" or res.Code,true) end
        return
    end
    if res.Action=="SellPet" and res.Ok then
        notify("Sold pet for +$"..theme.FormatNumber(res.CoinsEarned or 0))
        return
    end
    if not res.Ok then
        if res.Action=="StrikeDummy" and res.Code=="COOLDOWN" then return end
        if res.Action=="HatchEgg" then pendingHatch=nil end
        if res.Action=="ChooseStarterPet" then tutorialPanel.unlock() end
        if res.Action=="BuyNeckCharm" or res.Action=="EquipNeckCharm" then shopPanel.unlock() end
        if res.Action=="TrainManual" or res.Action=="TrainPet" then world.CancelPendingFirstStrike() end
        if res.Code~="UNCHANGED" then notify(RESULT_MESSAGES[res.Code] or res.Code,true) end
        return
    end
    if success[res.Action] then notify(success[res.Action]) end
end)
-- Walking up to the plaza stall opens its window, walking away closes it.
charmShop.start(function()
    return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end,function()
    local p=snap.Player
    if windows.current() or revealing or tutorialPanel.isOpen() or p.CarriedEggId or p.Training then return false end
    windows.open("CharmShop")
    return true
end,function()
    if windows.current()=="CharmShop" then windows.close() end
end)
gui.Enabled=true
layout()
net.Init()
refresh(net.GetSnapshot())
while root.Parent do
    task.wait(.2)
    live()
end

