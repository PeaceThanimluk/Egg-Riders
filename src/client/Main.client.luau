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
local netDir=modules:WaitForChild("Net")
local worldDir=modules:WaitForChild("World")
local worldRenderers=worldDir:WaitForChild("Renderers")
local worldInteractables=worldDir:WaitForChild("Interactables")
local fxDir=modules:WaitForChild("FX")
local D=require(uiKit:WaitForChild("Draw"))
local panels=require(uiScreens:WaitForChild("CollectionPanels"))
local GrowingEgg=require(uiScreens:WaitForChild("GrowingEgg"))
local hatchShow=require(uiCutscenes:WaitForChild("HatchShow"))
local TutorialPanel=require(uiScreens:WaitForChild("TutorialPanel"))
local RideButton=require(uiHUD:WaitForChild("RideButton"))
local BossHealthBar=require(uiHUD:WaitForChild("BossHealthBar"))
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
local neckCharms=require(worldRenderers:WaitForChild("NeckCharmVisuals"))
local U,A=UDim2.fromOffset,Vector2.new
local box,tile,txt,icon,button,bar=D.box,D.tile,D.text,D.icon,D.button,D.bar
gui.ResetOnSpawn=false gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
local root=box(gui,"StudHUD",0,0,0,0,1)
root.Size=UDim2.fromScale(1,1)
zoneBanner.Start(root)
promptAnimator.Start()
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
local selected,modal,dummyGuide=nil,nil,false
local showHints,alerts,compact=true,true,false
local open,render,layout,refresh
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
local toast=Instance.new("Frame")
toast.Name="Toast"
toast.AnchorPoint=A(.5,0)
toast.Position=UDim2.new(.5,0,0,18)
toast.Size=UDim2.new(1,0,0,38)
toast.BackgroundColor3=Color3.fromRGB(14,18,24)
toast.BackgroundTransparency=1
toast.BorderSizePixel=0
toast.Active=false
toast.Visible=false
toast.ZIndex=30
toast.Parent=root
do
    local tg=Instance.new("UIGradient",toast)
    tg.Rotation=0
    tg.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(0.12,0.76),
        NumberSequenceKeypoint.new(0.5,0.68),
        NumberSequenceKeypoint.new(0.88,0.76),
        NumberSequenceKeypoint.new(1,1),
    })
end
local toastLabel=Instance.new("TextLabel")
toastLabel.Name="Message"
toastLabel.AnchorPoint=A(.5,.5)
toastLabel.Position=UDim2.fromScale(.5,.5)
toastLabel.Size=UDim2.new(.86,0,.78,0)
toastLabel.BackgroundTransparency=1
toastLabel.Font=Enum.Font.FredokaOne
toastLabel.Text=""
toastLabel.TextColor3=Color3.new(1,1,1)
toastLabel.TextTransparency=1
toastLabel.TextScaled=true
toastLabel.ZIndex=31
toastLabel.Parent=toast
local toastConstraint=Instance.new("UITextSizeConstraint",toastLabel)
toastConstraint.MaxTextSize=26
toastConstraint.MinTextSize=12
local toastStroke=Instance.new("UIStroke",toastLabel)
toastStroke.Color=Color3.new(0,0,0)
toastStroke.Thickness=1.5
toastStroke.Transparency=1
toastStroke.LineJoinMode=Enum.LineJoinMode.Round
local toastTextScale=Instance.new("UIScale",toastLabel)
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
local toastActive=false
local toastLastMsg=""
local toastCount=0
local toastTweens: {Tween} = {}
local function clearToastTweens()
    for _,tw in toastTweens do tw:Cancel() end
    table.clear(toastTweens)
end
local function notify(msg,fail)
    if not alerts and not fail then return end
    toastId+=1 local id=toastId
    clearToastTweens()
    local repeated=toastActive and msg==toastLastMsg
    if repeated then
        toastCount+=1
    else
        toastLastMsg=msg
        toastCount=1
    end
    toastActive=true
    toastLabel.Text=toastCount>1 and (msg.." [X"..toastCount.."]") or msg
    toastLabel.TextColor3=Color3.new(1,1,1)
    toast.Visible=true
    if repeated then
        toast.BackgroundTransparency=0
        toastLabel.TextTransparency=0
        toastStroke.Transparency=0
        toastTextScale.Scale=1.08
        local pop=TweenService:Create(toastTextScale,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1})
        table.insert(toastTweens,pop)
        pop:Play()
    else
        toast.BackgroundTransparency=0.6
        toastLabel.TextTransparency=0.5
        toastStroke.Transparency=0.5
        toastTextScale.Scale=0.92
        local info=TweenInfo.new(.15,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
        local t1=TweenService:Create(toast,info,{BackgroundTransparency=0})
        local t2=TweenService:Create(toastLabel,info,{TextTransparency=0})
        local t3=TweenService:Create(toastStroke,info,{Transparency=0})
        local t4=TweenService:Create(toastTextScale,TweenInfo.new(.18,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1})
        table.insert(toastTweens,t1) table.insert(toastTweens,t2) table.insert(toastTweens,t3) table.insert(toastTweens,t4)
        t1:Play() t2:Play() t3:Play() t4:Play()
    end
    task.delay(2.3,function()
        if toastId~=id then return end
        clearToastTweens()
        local outInfo=TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
        local f1=TweenService:Create(toast,outInfo,{BackgroundTransparency=1})
        local f2=TweenService:Create(toastLabel,outInfo,{TextTransparency=1})
        local f3=TweenService:Create(toastStroke,outInfo,{Transparency=1})
        table.insert(toastTweens,f1) table.insert(toastTweens,f2) table.insert(toastTweens,f3)
        f1.Completed:Once(function()
            if toastId==id then
                toast.Visible=false
                toastActive=false
                toastLastMsg=""
                toastCount=0
            end
        end)
        f1:Play() f2:Play() f3:Play()
    end)
end
local resources2=group("Resourse(2)",320,124,0,1,14,-14)
local res2Layout=Instance.new("UIListLayout",resources2)
res2Layout.FillDirection=Enum.FillDirection.Vertical
res2Layout.HorizontalAlignment=Enum.HorizontalAlignment.Left
res2Layout.VerticalAlignment=Enum.VerticalAlignment.Bottom
res2Layout.SortOrder=Enum.SortOrder.LayoutOrder
res2Layout.Padding=UDim.new(0,4)
local food2=box(resources2,"Food",0,0,260,52,2)
food2.LayoutOrder=1
local foodLayout=Instance.new("UIListLayout",food2)
foodLayout.FillDirection=Enum.FillDirection.Horizontal
foodLayout.VerticalAlignment=Enum.VerticalAlignment.Center
foodLayout.SortOrder=Enum.SortOrder.LayoutOrder
foodLayout.Padding=UDim.new(0,8)
local foodIconHolder=box(food2,"Icon",0,0,50,50,3)
foodIconHolder.LayoutOrder=1
icon(foodIconHolder,"meat",0,0,50)
local food=Instance.new("TextLabel")
food.Name="Count"
food.LayoutOrder=2
food.Size=U(200,46)
food.BackgroundTransparency=1
food.Font=Enum.Font.FredokaOne
food.Text="0"
food.TextColor3=Color3.fromRGB(255,195,55)
food.TextXAlignment=Enum.TextXAlignment.Left
food.TextScaled=true
food.ZIndex=3
food.Parent=food2
local foodStroke=Instance.new("UIStroke",food)
foodStroke.Color=Color3.new(0,0,0)
foodStroke.Thickness=3.4
foodStroke.LineJoinMode=Enum.LineJoinMode.Round

local wallet2=box(resources2,"Wallet",0,0,320,66,2)
wallet2.LayoutOrder=2
local walletLayout=Instance.new("UIListLayout",wallet2)
walletLayout.FillDirection=Enum.FillDirection.Horizontal
walletLayout.VerticalAlignment=Enum.VerticalAlignment.Center
walletLayout.SortOrder=Enum.SortOrder.LayoutOrder
walletLayout.Padding=UDim.new(0,10)
local cashIconHolder=box(wallet2,"Icon",0,0,64,64,3)
cashIconHolder.LayoutOrder=1
icon(cashIconHolder,"cash",0,0,64)
local cash=Instance.new("TextLabel")
cash.Name="Coins"
cash.LayoutOrder=2
cash.Size=U(244,58)
cash.BackgroundTransparency=1
cash.Font=Enum.Font.FredokaOne
cash.Text="$0"
cash.TextColor3=Color3.fromRGB(0,245,50)
cash.TextXAlignment=Enum.TextXAlignment.Left
cash.TextScaled=true
cash.ZIndex=3
cash.Parent=wallet2
local cashStroke=Instance.new("UIStroke",cash)
cashStroke.Color=Color3.new(0,0,0)
cashStroke.Thickness=3.4
cashStroke.LineJoinMode=Enum.LineJoinMode.Round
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
}),INDEX_RIM,function() open("Index") end)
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
    local f=tile(sideBar,name,0,0,80,80,m[3],3,function() open(name) end)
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
    if pet and pet.InPen then open("Pets") else ride(pet) end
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
local shade=box(root,"Shade",0,0,0,0,10,"TextButton")
shade.Size=UDim2.fromScale(1,1) shade.BackgroundColor3=Color3.new() shade.BackgroundTransparency=.45 shade.Visible=false
local win=tile(root,"index_body",0,0,586,377,"navy",11)
win.AnchorPoint=A(.5,.5) win.Position=UDim2.fromScale(.5,.5) win.Visible=false win.Active=true
local winScale=Instance.new("UIScale",win)
local header=tile(win,"Header",-3,-6,592,63,"blue",5)
local heading=txt(header,"Title","",19,6,467,43,"white",true)
local body=box(win,"Body",0,60,586,310,3)
local animalsWin, renderHotbar, settingsPanel, shopPanel, growingEggsPanel, setPetsDrawer
local function close()
    settingsPanel.window.Visible=false
    shopPanel.setVisible(false)
    local wasPets=(modal=="Pets")
    local wasEggs=(modal=="Eggs")
    modal=nil shade.Visible=false win.Visible=false
    topbarController.setSettingsOpen(false)
    if setPetsDrawer then setPetsDrawer(false, not wasPets) elseif animalsWin then animalsWin.Visible=false end
    if growingEggsPanel then growingEggsPanel.setVisible(false, not wasEggs) end
    hud.Visible=true
    sideBar.Visible=true
    if renderHotbar then renderHotbar() end
    layout()
    refresh(snap)
end
button(header,"Close","X",529,4,53,50,"red",close)
shade.Activated:Connect(close)
settingsPanel=require(uiScreens:WaitForChild("SettingsPanel")).new(root,close,require(uiKit:WaitForChild("Sfx")),world)
shopPanel=require(uiScreens:WaitForChild("CharmShopPanel")).new(root,{buy=net.BuyNeckCharm,equip=net.EquipNeckCharm,close=close})
growingEggsPanel=GrowingEgg.new(root,{close=close,hatch=hatch,growAll=function() net.GrowAllEggs() end,notify=notify})

----------------------------------------------------------------------
-- MY ANIMALS SLIDE-OUT RIGHT SIDEBAR & BOTTOM CARRY HOTBAR
----------------------------------------------------------------------
local PETS_W, PETS_PANEL_H = 460, 396
local PETS_OPEN_POS = UDim2.new(1, -14, .5, 0)
local PETS_CLOSED_POS = UDim2.new(1, PETS_W + 90, .5, 0)

local rarityGradients = {
    Starter = { top = Color3.fromHex("E2F9FF"), mid = Color3.fromHex("68D4FF"), bottom = Color3.fromHex("1E82CC") },
    Common = { top = Color3.fromHex("F6F8FC"), mid = Color3.fromHex("BCC6D8"), bottom = Color3.fromHex("6C768C") },
    Uncommon = { top = Color3.fromHex("DEFFD8"), mid = Color3.fromHex("60EE3A"), bottom = Color3.fromHex("1A9E24") },
    Rare = { top = Color3.fromHex("DCF2FF"), mid = Color3.fromHex("3AAEFF"), bottom = Color3.fromHex("1456D6") },
    Epic = { top = Color3.fromHex("F6DEFF"), mid = Color3.fromHex("C85EFF"), bottom = Color3.fromHex("7620C8") },
    Legendary = { top = Color3.fromHex("FFF4C8"), mid = Color3.fromHex("FFBE2B"), bottom = Color3.fromHex("D96B08") },
    Mythic = { top = Color3.fromHex("FFDCE2"), mid = Color3.fromHex("FF465C"), bottom = Color3.fromHex("A80E22") },
}

local function addStudGrid(parent: Frame, w: number, h: number, pitch: number, sqSize: number, color: Color3, transp: number, z: number)
    local cols = math.max(1, math.floor(w / pitch))
    local rows = math.max(1, math.floor(h / pitch))
    local startX = math.floor((w - cols * pitch) * .5 + (pitch - sqSize) * .5)
    local startY = math.floor((h - rows * pitch) * .5 + (pitch - sqSize) * .5)
    for r = 0, rows - 1 do
        for c = 0, cols - 1 do
            local s = Instance.new("Frame")
            s.Name = "Stud"
            s.Size = U(sqSize, sqSize)
            s.Position = U(startX + c * pitch, startY + r * pitch)
            s.BackgroundColor3 = color
            s.BackgroundTransparency = transp
            s.BorderSizePixel = 0
            s.ZIndex = z
            s.Parent = parent
            local cr = Instance.new("UICorner")
            cr.CornerRadius = UDim.new(0, 2)
            cr.Parent = s
        end
    end
end

local function makeStudActionBtn(parent: Instance, name: string, labelText: string, pos: UDim2, size: UDim2, palette: string, z: number, onClick: () -> ())
    local isGreen = (palette == "green")
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Position = pos
    btn.Size = size
    btn.BackgroundColor3 = Color3.new(1, 1, 1)
    btn.BorderSizePixel = 0
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = z
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

    local outer = Instance.new("UIStroke", btn)
    outer.Color = isGreen and Color3.fromRGB(14, 34, 10) or Color3.fromRGB(36, 8, 8)
    outer.Thickness = 2.8
    outer.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

    local face = Instance.new("Frame", btn)
    face.Name = "Face"
    face.Size = UDim2.fromScale(1, 1)
    face.BackgroundColor3 = Color3.new(1, 1, 1)
    face.BorderSizePixel = 0
    face.ClipsDescendants = true
    face.ZIndex = z
    Instance.new("UICorner", face).CornerRadius = UDim.new(0, 7)

    local grad = Instance.new("UIGradient", face)
    grad.Rotation = 90
    grad.Color = isGreen and ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(116, 255, 62)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(58, 240, 28)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 206, 12)),
    }) or ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 62, 54)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(238, 28, 24)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(204, 16, 16)),
    })

    addStudGrid(face, size.X.Offset, size.Y.Offset, 18, 10,
        isGreen and Color3.fromRGB(18, 152, 8) or Color3.fromRGB(165, 10, 10), 0.62, z + 1)

    local innerRim = Instance.new("Frame", face)
    innerRim.Name = "InnerRim"
    innerRim.Size = UDim2.new(1, -4, 1, -4)
    innerRim.Position = U(2, 2)
    innerRim.BackgroundTransparency = 1
    innerRim.BorderSizePixel = 0
    innerRim.ZIndex = z + 2
    Instance.new("UICorner", innerRim).CornerRadius = UDim.new(0, 5)
    local innerStroke = Instance.new("UIStroke", innerRim)
    innerStroke.Color = isGreen and Color3.fromRGB(190, 255, 160) or Color3.fromRGB(255, 146, 142)
    innerStroke.Transparency = 0.2
    innerStroke.Thickness = 1.8
    innerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

    local lbl = Instance.new("TextLabel", btn)
    lbl.Name = "Caption"
    lbl.Position = U(6, 4)
    lbl.Size = UDim2.new(1, -12, 1, -8)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBlack
    lbl.Text = labelText
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextScaled = true
    lbl.ZIndex = z + 3
    local lblStroke = Instance.new("UIStroke", lbl)
    lblStroke.Color = Color3.new(0, 0, 0)
    lblStroke.Thickness = 2.8
    lblStroke.LineJoinMode = Enum.LineJoinMode.Round

    local btnScale = Instance.new("UIScale", btn)
    local function toScale(v)
        TweenService:Create(btnScale, TweenInfo.new(.08), { Scale = v }):Play()
    end
    btn.MouseEnter:Connect(function() toScale(1.035) end)
    btn.MouseLeave:Connect(function() toScale(1) end)
    btn.MouseButton1Down:Connect(function() toScale(0.95) end)
    btn.MouseButton1Up:Connect(function() toScale(1) end)
    btn.Activated:Connect(function() toScale(1) onClick() end)
    return btn
end

-- Outer transparent container ("Pets") matching GrowingEggs size; "Equip Best" & "CloseTab" float outside it.
animalsWin=Instance.new("Frame")
animalsWin.Name="Pets"
animalsWin.AnchorPoint=A(1,.5)
animalsWin.Position=PETS_CLOSED_POS
animalsWin.Size=U(PETS_W,PETS_PANEL_H)
animalsWin.BackgroundTransparency=1
animalsWin.BorderSizePixel=0
animalsWin.Visible=false
animalsWin.Active=false
animalsWin.ZIndex=12
animalsWin.Parent=root
local animalsScale=Instance.new("UIScale",animalsWin)

-- Red ">" collapse tab attached on the left outside edge (matches GrowingEggs CloseTab).
local petsCloseTab=makeStudActionBtn(animalsWin,"CloseTab",">",U(-58,math.floor(PETS_PANEL_H*.5-24)),U(48,48),"red",15,close)
local petsCloseCap=petsCloseTab:FindFirstChild("Caption")
if petsCloseCap and petsCloseCap:IsA("TextLabel") then
    petsCloseCap.Position=U(2,1)
    petsCloseCap.Size=UDim2.new(1,-4,1,-2)
end

local animalsTween: Tween? = nil
setPetsDrawer=function(show: boolean, instant: boolean?)
    if animalsTween then animalsTween:Cancel() animalsTween=nil end
    if show then
        animalsWin.Visible=true
        if instant or not D.Motion then
            animalsWin.Position=PETS_OPEN_POS
        else
            animalsTween=TweenService:Create(animalsWin,TweenInfo.new(.24,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=PETS_OPEN_POS})
            animalsTween:Play()
        end
    else
        if instant or not D.Motion or not animalsWin.Visible then
            animalsWin.Position=PETS_CLOSED_POS
            animalsWin.Visible=false
        else
            local tw=TweenService:Create(animalsWin,TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=PETS_CLOSED_POS})
            animalsTween=tw
            tw.Completed:Once(function()
                if modal~="Pets" and animalsTween==tw then
                    animalsWin.Visible=false
                end
            end)
            tw:Play()
        end
    end
end

local animalsPanel=Instance.new("Frame")
animalsPanel.Name="Panel"
animalsPanel.Position=U(0,0)
animalsPanel.Size=U(PETS_W,PETS_PANEL_H)
animalsPanel.BackgroundColor3=Color3.fromRGB(50,52,64)
animalsPanel.BorderSizePixel=0
animalsPanel.ClipsDescendants=true
animalsPanel.Active=true
animalsPanel.ZIndex=12
animalsPanel.Parent=animalsWin
do
    Instance.new("UICorner",animalsPanel).CornerRadius=UDim.new(0,8)
    local st=Instance.new("UIStroke",animalsPanel)
    st.Color=Color3.fromRGB(16,18,24)
    st.Thickness=3.5
    st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
end

-- Dark recessed stud grid across the sidebar body (matches reference image).
local bodyStuds=Instance.new("Frame")
bodyStuds.Name="BodyStuds"
bodyStuds.Position=U(0,54)
bodyStuds.Size=U(PETS_W,PETS_PANEL_H-54)
bodyStuds.BackgroundTransparency=1
bodyStuds.BorderSizePixel=0
bodyStuds.ClipsDescendants=true
bodyStuds.ZIndex=12
bodyStuds.Parent=animalsPanel
addStudGrid(bodyStuds,PETS_W,PETS_PANEL_H-54,24,12,Color3.fromRGB(34,36,46),0.34,12)

-- Warm peach/cream header with stud texture and glossy diagonal streak (no +1 Equip button).
local animalsHeader=Instance.new("Frame")
animalsHeader.Name="Header"
animalsHeader.Position=U(0,0)
animalsHeader.Size=U(PETS_W,54)
animalsHeader.BackgroundColor3=Color3.new(1,1,1)
animalsHeader.BorderSizePixel=0
animalsHeader.ClipsDescendants=true
animalsHeader.ZIndex=13
animalsHeader.Parent=animalsPanel
do
    local hg=Instance.new("UIGradient",animalsHeader)
    hg.Rotation=82
    hg.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(252,222,182)),
        ColorSequenceKeypoint.new(0.5,Color3.fromRGB(242,190,138)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(216,158,112)),
    })
    addStudGrid(animalsHeader,PETS_W,54,22,11,Color3.fromRGB(190,132,84),0.8,13)
    local shineBar=Instance.new("Frame",animalsHeader)
    shineBar.Name="Gloss"
    shineBar.Position=U(64,-24)
    shineBar.Size=U(84,110)
    shineBar.Rotation=24
    shineBar.BackgroundColor3=Color3.new(1,1,1)
    shineBar.BackgroundTransparency=0.82
    shineBar.BorderSizePixel=0
    shineBar.ZIndex=14
    local divider=Instance.new("Frame",animalsHeader)
    divider.Name="Divider"
    divider.Position=U(0,51)
    divider.Size=U(PETS_W,3)
    divider.BackgroundColor3=Color3.fromRGB(16,18,24)
    divider.BorderSizePixel=0
    divider.ZIndex=15
end

local plotCount=Instance.new("TextLabel")
plotCount.Name="ActiveCount"
plotCount.Position=U(14,8)
plotCount.Size=U(290,36)
plotCount.BackgroundTransparency=1
plotCount.Font=Enum.Font.GothamBlack
plotCount.Text="0/4 Active"
plotCount.TextColor3=Color3.new(1,1,1)
plotCount.TextXAlignment=Enum.TextXAlignment.Left
plotCount.TextScaled=true
plotCount.ZIndex=15
plotCount.Parent=animalsHeader
do
    local s=Instance.new("UIStroke",plotCount)
    s.Color=Color3.new(0,0,0)
    s.Thickness=3.2
    s.LineJoinMode=Enum.LineJoinMode.Round
end

local animalsList=Instance.new("ScrollingFrame")
animalsList.Name="AnimalsList"
animalsList.Position=U(10,62)
animalsList.Size=U(PETS_W-20,PETS_PANEL_H-72)
animalsList.BackgroundTransparency=1
animalsList.BorderSizePixel=0
animalsList.ScrollBarThickness=5
animalsList.ScrollBarImageColor3=Color3.fromRGB(190,198,214)
animalsList.ScrollBarImageTransparency=0.25
animalsList.ScrollingDirection=Enum.ScrollingDirection.Y
animalsList.AutomaticCanvasSize=Enum.AutomaticSize.Y
animalsList.CanvasSize=U(0,0)
animalsList.ZIndex=13
animalsList.Parent=animalsPanel
do
    local pad=Instance.new("UIPadding",animalsList)
    pad.PaddingTop=UDim.new(0,2)
    pad.PaddingBottom=UDim.new(0,6)
    pad.PaddingLeft=UDim.new(0,2)
    pad.PaddingRight=UDim.new(0,6)
    local lay=Instance.new("UIListLayout")
    lay.FillDirection=Enum.FillDirection.Vertical
    lay.Padding=UDim.new(0,8)
    lay.SortOrder=Enum.SortOrder.LayoutOrder
    lay.Parent=animalsList
end

local equipBestBtn=makeStudActionBtn(animalsWin,"EquipBest","Equip Best",U(PETS_W-194,PETS_PANEL_H+10),U(194,48),"green",14,function()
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
    local ops=0
    for _,p in pets do
        if p.InPen and not desired[p.Id] then
            net.SetPetInPen(p.Id,false)
            ops+=1
        end
    end
    if snap.Player.MountedPetId and desired[snap.Player.MountedPetId] then
        net.DismountPet()
        ops+=1
    end
    local toEquip=0
    for _,p in sorted do
        if desired[p.Id] and not p.InPen then toEquip+=1 end
    end
    if ops==0 and toEquip==0 then
        notify("Best pets are already active!")
        return
    end
    task.delay(ops>0 and .18 or .02,function()
        for _,p in sorted do
            if desired[p.Id] and not p.InPen then
                net.SetPetInPen(p.Id,true)
            end
        end
    end)
    notify("Equipped best income pets!")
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
        if not v.InPen and v.Id~=p.MountedPetId then table.insert(carried,v) end
    end
    carriedPetsCache=carried

    local sigParts={p.MountedPetId or "", p.HeldPetId or "", selected or "", tostring(forceBounceId or "")}
    for _,v in carried do
        table.insert(sigParts,v.Id..":"..v.IncomePerSecond..":"..(v.Mutation or ""))
    end
    local sig=table.concat(sigParts,"|")
    local maxSlots=math.min(#carried,9)
    hotbarGroup.Visible=(maxSlots>0) and (not revealing) and (not p.Training) and (not world.IsInTrainingMode()) and (modal==nil or modal=="Pets" or modal=="Eggs")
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
        slot.BackgroundColor3=Color3.fromRGB(24,26,30)
        slot.BackgroundTransparency=0.42
        slot.AutoButtonColor=false
        slot.Text=""
        slot.LayoutOrder=i
        slot.ZIndex=15
        slot.Parent=hotbarGroup

        local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(0,8) corner.Parent=slot
        local stroke=Instance.new("UIStroke")
        stroke.Color=(isMounted or isHeld) and Color3.fromRGB(255,214,56) or Color3.new(1,1,1)
        stroke.Thickness=2.5
        stroke.Transparency=(isMounted or isHeld) and 0 or 1
        stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        stroke.Parent=slot

        -- 3D Pet Portrait centered
        icon(slot,"Pet:"..v.Species,5,8,60,false,v.Mutation)

        -- Top-left crisp white slot number (1, 2, 3...) matching Roblox hotbar style
        local num=Instance.new("TextLabel")
        num.Name="Num"
        num.Position=U(6,4)
        num.Size=U(18,18)
        num.BackgroundTransparency=1
        num.Font=Enum.Font.GothamBold
        num.Text=tostring(i)
        num.TextColor3=Color3.new(1,1,1)
        num.TextXAlignment=Enum.TextXAlignment.Left
        num.TextScaled=true
        num.ZIndex=17
        num.Parent=slot

        -- Top-right emerald "$X/s"
        local inc=txt(slot,"Inc","$"..v.IncomePerSecond.."/s",20,2,46,18,"62FF62")
        inc.TextXAlignment=Enum.TextXAlignment.Right
        inc.ZIndex=17

        local scObj=Instance.new("UIScale",slot)
        slot.Activated:Connect(function()
            toggleHoldPet(v)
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
local function guideToDummy()
    if modal then close() end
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
    if modal or revealing then return end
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
    if modal then close() end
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
    if modal=="Settings" or modal=="CharmShop" then return modal end
    local p=snap.Player local pet=petById(selected) or active()
    if modal=="Index" then return panels.key(modal,p) end
    if modal=="Eggs" then return GrowingEgg.key(p) end
    if modal=="Pets" then
        local keys={"Pets",p.MountedPetId or "",p.HeldPetId or "",tostring(p.CarriedEggId)}
        for _,v in p.Pets do
            table.insert(keys,v.Id..":"..(v.InPen and "1" or "0")..":"..v.IncomePerSecond..":"..v.Level..":"..(v.Mutation or ""))
        end
        return table.concat(keys,"/")
    end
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
        for _,c in animalsList:GetChildren() do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        plotCount.Text=tostring(count).."/4 Active"
        if #data.Pets==0 then
            txt(animalsList,"Empty","Waiting for your starter pet...",10,40,330,36)
            return
        end
        -- Sort: Active (in pen) pets first (highest $/s first), then inactive pets (highest $/s first)
        local ordered=table.clone(data.Pets)
        table.sort(ordered,function(a,b)
            if a.InPen~=b.InPen then return a.InPen end
            if a.IncomePerSecond~=b.IncomePerSecond then return a.IncomePerSecond>b.IncomePerSecond end
            return a.Level>b.Level
        end)

        for idx,v in ordered do
            local rStyle=rarityGradients[v.Rarity] or rarityGradients.Common
            local rSeq=ColorSequence.new({
                ColorSequenceKeypoint.new(0,rStyle.top),
                ColorSequenceKeypoint.new(0.45,rStyle.mid),
                ColorSequenceKeypoint.new(1,rStyle.bottom),
            })

            local rowCard=Instance.new("Frame")
            rowCard.Name="Row_"..v.Id
            rowCard.Size=U(PETS_W-32,90)
            rowCard.BackgroundColor3=Color3.fromRGB(20,22,30)
            rowCard.BorderSizePixel=0
            rowCard.ClipsDescendants=true
            rowCard.LayoutOrder=idx
            rowCard.ZIndex=14
            rowCard.Parent=animalsList
            do
                Instance.new("UICorner",rowCard).CornerRadius=UDim.new(0,14)
                local rs=Instance.new("UIStroke",rowCard)
                rs.Color=Color3.fromRGB(224,230,242)
                rs.Thickness=2.2
                rs.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

                local bgGrad=Instance.new("UIGradient",rowCard)
                bgGrad.Rotation=90
                bgGrad.Color=ColorSequence.new({
                    ColorSequenceKeypoint.new(0,Color3.fromRGB(26,28,38)),
                    ColorSequenceKeypoint.new(1,Color3.fromRGB(16,18,24)),
                })

                -- Rounded square rarity-gradient glow background behind the pet portrait (no rays).
                local glow=Instance.new("Frame",rowCard)
                glow.Name="Glow"
                glow.Position=U(9,8)
                glow.Size=U(74,74)
                glow.BackgroundColor3=Color3.new(1,1,1)
                glow.BorderSizePixel=0
                glow.ClipsDescendants=true
                glow.ZIndex=15
                Instance.new("UICorner",glow).CornerRadius=UDim.new(0,14)
                local glowStroke=Instance.new("UIStroke",glow)
                glowStroke.Color=Color3.fromRGB(10,12,18)
                glowStroke.Thickness=2
                glowStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border

                local glowGrad=Instance.new("UIGradient",glow)
                glowGrad.Rotation=90
                glowGrad.Color=rSeq

                -- Subtle vertical gloss stripes over the rarity gradient, matching reference image.
                for stripe=0,2 do
                    local barStripe=Instance.new("Frame",glow)
                    barStripe.Name="Stripe"..stripe
                    barStripe.Position=U(8+stripe*24,0)
                    barStripe.Size=U(12,74)
                    barStripe.BackgroundColor3=Color3.new(1,1,1)
                    barStripe.BackgroundTransparency=0.88
                    barStripe.BorderSizePixel=0
                    barStripe.ZIndex=15
                end
            end

            -- Left: 3D Pet ViewportFrame centered inside the rounded square rarity glow
            local port=icon(rowCard,"Pet:"..v.Species,11,10,70,false,v.Mutation)
            if port then port.ZIndex=16 end

            -- Middle: optional Mutation badge, Rarity-gradient Pet Name, and bright green $/s underneath
            local displayName=v.Species:gsub("(%l)(%u)","%1 %2")
            local hasMut=v.Mutation~=nil and v.Mutation~=""
            local textW=PETS_W-32-228 -- generous middle column width (200 px at PETS_W=460)

            if hasMut then
                local mutLbl=Instance.new("TextLabel",rowCard)
                mutLbl.Name="Mutation"
                mutLbl.Position=U(94,7)
                mutLbl.Size=U(textW,19)
                mutLbl.BackgroundTransparency=1
                mutLbl.Font=Enum.Font.GothamBlack
                mutLbl.Text=string.upper(v.Mutation)
                mutLbl.TextColor3=shades[v.Mutation] and D.color(shades[v.Mutation]) or Color3.fromHex("FFDA47")
                mutLbl.TextXAlignment=Enum.TextXAlignment.Left
                mutLbl.TextYAlignment=Enum.TextYAlignment.Center
                mutLbl.TextScaled=true
                mutLbl.ZIndex=16
                local mc=Instance.new("UITextSizeConstraint",mutLbl)
                mc.MaxTextSize=16
                mc.MinTextSize=10
                local ms=Instance.new("UIStroke",mutLbl)
                ms.Color=Color3.new(0,0,0)
                ms.Thickness=2.4
                ms.LineJoinMode=Enum.LineJoinMode.Round
            end

            local nameLbl=Instance.new("TextLabel",rowCard)
            nameLbl.Name="PetName"
            nameLbl.Position=U(94,hasMut and 27 or 16)
            nameLbl.Size=U(textW,30)
            nameLbl.BackgroundTransparency=1
            nameLbl.Font=Enum.Font.GothamBlack
            nameLbl.Text=displayName
            nameLbl.TextColor3=Color3.new(1,1,1)
            nameLbl.TextXAlignment=Enum.TextXAlignment.Left
            nameLbl.TextYAlignment=Enum.TextYAlignment.Center
            nameLbl.TextScaled=true
            nameLbl.ZIndex=16
            do
                local nc=Instance.new("UITextSizeConstraint",nameLbl)
                nc.MaxTextSize=24
                nc.MinTextSize=13
                local ng=Instance.new("UIGradient",nameLbl)
                ng.Rotation=90
                ng.Color=rSeq
                local ns=Instance.new("UIStroke",nameLbl)
                ns.Color=Color3.new(0,0,0)
                ns.Thickness=2.8
                ns.LineJoinMode=Enum.LineJoinMode.Round
            end

            local rateStr=theme.FormatNumber(v.IncomePerSecond):gsub("%.0(%a)$","%1")
            local moneyLbl=Instance.new("TextLabel",rowCard)
            moneyLbl.Name="Income"
            moneyLbl.Position=U(94,hasMut and 58 or 49)
            moneyLbl.Size=U(textW,24)
            moneyLbl.BackgroundTransparency=1
            moneyLbl.Font=Enum.Font.GothamBlack
            moneyLbl.Text="$"..rateStr.."/s"
            moneyLbl.TextColor3=Color3.fromRGB(98,255,90)
            moneyLbl.TextXAlignment=Enum.TextXAlignment.Left
            moneyLbl.TextYAlignment=Enum.TextYAlignment.Center
            moneyLbl.TextScaled=true
            moneyLbl.ZIndex=16
            do
                local ic=Instance.new("UITextSizeConstraint",moneyLbl)
                ic.MaxTextSize=21
                ic.MinTextSize=12
                local ig=Instance.new("UIGradient",moneyLbl)
                ig.Rotation=90
                ig.Color=ColorSequence.new(Color3.fromRGB(165,255,148),Color3.fromRGB(68,236,72))
                local is=Instance.new("UIStroke",moneyLbl)
                is.Color=Color3.new(0,0,0)
                is.Thickness=2.6
                is.LineJoinMode=Enum.LineJoinMode.Round
            end

            -- Right: Red "Unequip" (when Active in pen) or Green "Equip" (when inactive)
            local isActive=v.InPen==true
            makeStudActionBtn(rowCard,"ToggleEquip",isActive and "Unequip" or "Equip",U(PETS_W-32-124,20),U(114,50),isActive and "red" or "green",16,function()
                selected=v.Id
                if isActive then
                    net.SetPetInPen(v.Id,false)
                else
                    if data.MountedPetId==v.Id then
                        if data.CarriedEggId then
                            notify("Place your egg before equipping this pet",true)
                            return
                        end
                        net.DismountPet()
                        task.delay(.14,function()
                            net.SetPetInPen(v.Id,true)
                        end)
                    else
                        net.SetPetInPen(v.Id,true)
                    end
                end
            end)
        end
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
    if (name=="Pets" or name=="Eggs") and modal==name then close() return end
    if not modal and name~="Hatch" then local pet=active() selected=pet and pet.Id end
    modal=name
    local isPets=(name=="Pets")
    local isEggs=(name=="Eggs")
    local isDrawer=isPets or isEggs
    shade.Visible=not isDrawer
    shade.BackgroundTransparency=0.45
    settingsPanel.window.Visible=name=="Settings"
    topbarController.setSettingsOpen(name=="Settings")
    shopPanel.setVisible(name=="CharmShop")
    win.Visible=not isDrawer and name~="Settings" and name~="CharmShop"
    setPetsDrawer(isPets, not isPets)
    growingEggsPanel.setVisible(isEggs, not isEggs)
    hud.Visible=isDrawer
    sideBar.Visible=not isDrawer
    renderHotbar()
    layout()
    render()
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
    local hotbarLift=hotbarGroup.Visible and (math.floor(74*hotbarScale.Scale)+18) or 14
    mount.Position=UDim2.new(.5,0,1,-hotbarLift)
    local function distance(d) return d==math.huge and "..." or math.floor(d+.5).." studs" end
    stopGroup.Visible=(training~=nil or world.IsInTrainingMode())
    local dummyPos=(nest and nest.DummyPosition) or world.GetLocalDummyPosition()
    local dummyDist=dummyPos and dist(dummyPos) or math.huge
    if dummyGuide and (dummyDist<=15 or p.Training) then dummyGuide=false end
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
local syncAdmin=adminPanel.start(root,active,notify)
local tutorialPanel=TutorialPanel.new(root,function(species)
    net.ChooseStarterPet(species)
end)
topbarController.init({
    canOpen=function()
        return not revealing and not tutorialPanel.isOpen()
    end,
    onOpen=function()
        if modal~="Settings" then open("Settings") end
    end,
    onClose=function()
        if modal=="Settings" then close() end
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
    cash.Text="$"..theme.FormatNumber(p.Coins)
    food.Text=theme.FormatNumber(p.Food)
    local pet=active()
    displayHit(p.Training,pet)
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
    hotbarScale.Scale=math.clamp(s,0.72,1.08)
    local drawerScale=math.clamp(math.min((w-28)/680,(h-90)/520),.44,.80)
    animalsScale.Scale=drawerScale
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
    toast.Size=UDim2.new(1,0,0,toastH)
    local toastY=top+math.ceil(16*s)
    if modal and modal~="Pets" and modal~="Eggs" then
        local tall=modal=="CharmShop" and shopPanel.window.Size.Y.Offset*shopPanel.scale.Scale or 390*winScale.Scale
        toastY=math.max(0,math.floor((h-tall)*.5-toastH-6))
        win.Position=UDim2.new(.5,0,.5,toastY==0 and 6 or 0)
    end
    toast.Position=UDim2.new(.5,0,0,toastY)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
UIS.InputBegan:Connect(function(input,processed)
    if processed or revealing or UIS:GetFocusedTextBox() then return end
    local code=input.KeyCode
    if tutorialPanel.isOpen() then return end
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
    elseif code.Value>=Enum.KeyCode.One.Value and code.Value<=Enum.KeyCode.Nine.Value then
        local idx=(code.Value-Enum.KeyCode.One.Value)+1
        local targetPet=carriedPetsCache[idx]
        if targetPet then
            toggleHoldPet(targetPet)
            refresh(snap)
        end
    end
end)
UIS.TouchTap:Connect(function(positions,processed)
    if processed or revealing or tutorialPanel.isOpen() or modal or not snap.Player.HeldPetId then return end
    placePetAt(positions[1],true)
end)
net.On("StateChanged",refresh)
net.On("Notification",function(kind,msg) notify(msg,kind=="Warning") end)
net.On("PetHatched",function(pet)
    if pet.DevSample or pet.OriginStage==0 or revealing then return end
    revealing=true
    pendingHatch=nil
    task.defer(function()
        settingsPanel.window.Visible=false
        topbarController.setSettingsOpen(false)
        shopPanel.setVisible(false)
        modal=nil shade.Visible=false win.Visible=false setPetsDrawer(false,true) growingEggsPanel.setVisible(false,true) sideBar.Visible=true hud.Visible=false
        if renderHotbar then renderHotbar() end
        -- The neck charm's dice come first. The server threw them when it hatched the egg.
        local roll=snap.Player.LastRoll
        if roll and roll.PetId==pet.Id then diceShow(root,roll) end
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
    if modal or revealing or tutorialPanel.isOpen() or p.CarriedEggId or p.Training then return false end
    open("CharmShop")
    return true
end,function()
    if modal=="CharmShop" then close() end
end)
gui.Enabled=true
layout()
net.Init()
refresh(net.GetSnapshot())
while root.Parent do
    task.wait(.2)
    live()
end

