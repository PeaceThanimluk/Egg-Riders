-- Egg Riders Stud HUD | real v0.5.0 actions via the existing client adapter
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local gui=playerGui:WaitForChild("EggRidersHUD",30) or playerGui:WaitForChild("EggRidersHUD")
local ui=RS:WaitForChild("Modules"):WaitForChild("UI")
local uiCore=ui:WaitForChild("Core")
local uiStud=ui:WaitForChild("Stud")
local uiPanels=ui:WaitForChild("Panels")
local uiWorld=ui:WaitForChild("World")
local uiFX=ui:WaitForChild("FX")
local uiTutorial=ui:WaitForChild("Tutorial")
local D=require(uiStud:WaitForChild("Draw"))
local panels=require(uiPanels:WaitForChild("CollectionPanels"))
local hatchShow=require(uiPanels:WaitForChild("HatchShow"))
local TutorialPanel=require(uiTutorial:WaitForChild("TutorialPanel"))
local RideButton=require(uiPanels:WaitForChild("RideButton"))
local BossHealthBar=require(uiPanels:WaitForChild("BossHealthBar"))
local net=require(uiCore:WaitForChild("NetworkAdapter"))
local world=require(uiWorld:WaitForChild("WorldVisuals"))
local theme=require(uiCore:WaitForChild("UITheme"))
local promptAnimator=require(uiCore:WaitForChild("PromptAnimator"))
local zoneBanner=require(uiPanels:WaitForChild("ZoneBanner"))
local bossPath=require(RS:WaitForChild("Shared"):WaitForChild("BossPath"))
local adminPanel=require(uiPanels:WaitForChild("AdminPanel"))
local attackFX=require(uiFX:WaitForChild("AttackFX"))
local diceShow=require(uiPanels:WaitForChild("DiceShow"))
local charmShop=require(uiWorld:WaitForChild("CharmShop"))
local neckCharms=require(uiWorld:WaitForChild("NeckCharmVisuals"))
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

local luckGroup=group("Luck",186,44,1,0,-12,8)
local luck2=Instance.new("Frame")
luck2.Name="LuckFrame"
luck2.Size=UDim2.fromScale(1,1)
luck2.BackgroundTransparency=1
luck2.BorderSizePixel=0
luck2.ZIndex=2
luck2.Parent=luckGroup
local luckLayout=Instance.new("UIListLayout",luck2)
luckLayout.FillDirection=Enum.FillDirection.Horizontal
luckLayout.HorizontalAlignment=Enum.HorizontalAlignment.Right
luckLayout.VerticalAlignment=Enum.VerticalAlignment.Center
luckLayout.SortOrder=Enum.SortOrder.LayoutOrder
luckLayout.Padding=UDim.new(0,6)
local luckIconHolder=box(luck2,"Icon",0,0,30,30,4)
luckIconHolder.LayoutOrder=1
do
    local leaves={
        {dx=-1,dy=-1},
        {dx=1,dy=-1},
        {dx=-1,dy=1},
        {dx=1,dy=1},
    }
    local leafGradColor=ColorSequence.new(Color3.fromRGB(128,255,108),Color3.fromRGB(32,165,42))
    local outlineCol=Color3.fromRGB(10,46,18)
    for i,lf in ipairs(leaves) do
        local cx,cy=15+lf.dx*5,13+lf.dy*5
        local a=Instance.new("Frame",luckIconHolder)
        a.Name="Leaf"..i.."A"
        a.AnchorPoint=A(0.5,0.5)
        a.Size=U(10,10)
        a.Position=U(cx-lf.dx*1.8,cy+lf.dy*1.2)
        a.BackgroundColor3=Color3.new(1,1,1)
        a.BorderSizePixel=0
        a.ZIndex=5
        Instance.new("UICorner",a).CornerRadius=UDim.new(1,0)
        local ga=Instance.new("UIGradient",a) ga.Rotation=90 ga.Color=leafGradColor
        local sa=Instance.new("UIStroke",a) sa.Color=outlineCol sa.Thickness=1.6

        local b=Instance.new("Frame",luckIconHolder)
        b.Name="Leaf"..i.."B"
        b.AnchorPoint=A(0.5,0.5)
        b.Size=U(10,10)
        b.Position=U(cx+lf.dx*1.2,cy-lf.dy*1.8)
        b.BackgroundColor3=Color3.new(1,1,1)
        b.BorderSizePixel=0
        b.ZIndex=5
        Instance.new("UICorner",b).CornerRadius=UDim.new(1,0)
        local gb=Instance.new("UIGradient",b) gb.Rotation=90 gb.Color=leafGradColor
        local sb=Instance.new("UIStroke",b) sb.Color=outlineCol sb.Thickness=1.6

        local mid=Instance.new("Frame",luckIconHolder)
        mid.Name="Leaf"..i.."Mid"
        mid.AnchorPoint=A(0.5,0.5)
        mid.Size=U(8,8)
        mid.Position=U(15+lf.dx*3.2,13+lf.dy*3.2)
        mid.Rotation=45
        mid.BackgroundColor3=Color3.fromRGB(64,212,68)
        mid.BorderSizePixel=0
        mid.ZIndex=6
    end
    local stem=Instance.new("Frame",luckIconHolder)
    stem.Name="Stem"
    stem.AnchorPoint=A(0.5,0)
    stem.Size=U(3,10)
    stem.Position=U(15,18)
    stem.Rotation=-18
    stem.BackgroundColor3=Color3.fromRGB(36,160,44)
    stem.BorderSizePixel=0
    stem.ZIndex=4
    Instance.new("UICorner",stem).CornerRadius=UDim.new(1,0)
    local ss=Instance.new("UIStroke",stem) ss.Color=outlineCol ss.Thickness=1.4
end
local luckText=Instance.new("TextLabel")
luckText.Name="Percent"
luckText.LayoutOrder=2
luckText.Size=U(0,30)
luckText.AutomaticSize=Enum.AutomaticSize.X
luckText.BackgroundTransparency=1
luckText.Font=Enum.Font.FredokaOne
luckText.RichText=true
luckText.Text='<font color="#FFFFFF">LUCK </font><font color="#7DFF6B">+0%</font>'
luckText.TextColor3=Color3.new(1,1,1)
luckText.TextXAlignment=Enum.TextXAlignment.Left
luckText.TextSize=23
luckText.ZIndex=4
luckText.Parent=luck2
local luckStroke=Instance.new("UIStroke",luckText)
luckStroke.Color=Color3.fromRGB(10,38,16)
luckStroke.Thickness=3
luckStroke.LineJoinMode=Enum.LineJoinMode.Round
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
local sideBarList={{"Inventory","eggIcon","gold"},{"Pets","paw","blue"}}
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
local animalsWin, renderHotbar, settingsPanel, shopPanel
local function close()
    settingsPanel.window.Visible=false
    shopPanel.setVisible(false)
    modal=nil shade.Visible=false win.Visible=false if animalsWin then animalsWin.Visible=false end hud.Visible=true; if renderHotbar then renderHotbar() end
    layout()
    refresh(snap)
end
button(header,"Close","X",529,4,53,50,"red",close)
shade.Activated:Connect(close)
settingsPanel=require(uiPanels:WaitForChild("SettingsPanel")).new(root,close,require(uiCore:WaitForChild("Sfx")),world)
shopPanel=require(uiPanels:WaitForChild("CharmShopPanel")).new(root,{buy=net.BuyNeckCharm,equip=net.EquipNeckCharm,close=close})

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
        if not v.InPen and v.Id~=p.MountedPetId then table.insert(carried,v) end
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
    if modal=="Settings" or modal=="CharmShop" then return modal end
    local p=snap.Player local pet=petById(selected) or active()
    if modal=="Index" or modal=="Inventory" then return panels.key(modal,p) end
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
    heading.Text=({Pets="My pets",Inventory="Inventory",Index="Index",Settings="Settings",Hatch="New companion!"})[modal]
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
        panels.inventory(body,data,hatch,goHome,render,net.EquipCharm)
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
                if not v.InPen then
                    toggleHoldPet(v)
                    close()
                end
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

            -- Right Bottom: Red "SELL" button with server-quoted SellPrice & safety double-click confirm
            local isStarter=(v.OriginStage==0) or (v.SellPrice~=nil and v.SellPrice<=0)
            local isConfirming=(sellConfirmId==v.Id and os.clock()<sellConfirmUntil)
            local sellText=isStarter and "STARTER" or isConfirming and "CONFIRM?" or (v.SellPrice and ("SELL $"..theme.FormatNumber(v.SellPrice)) or "SELL")
            local sellBtn=button(rowCard,"Sell",sellText,248,47,106,33,isStarter and "navy" or "red",function()
                if isStarter then
                    notify("Starter pet cannot be sold",true)
                    return
                end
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
                if data.HeldPetId==v.Id then
                    notify("Put away this pet before selling",true)
                    return
                end
                if sellConfirmId~=v.Id or os.clock()>=sellConfirmUntil then
                    sellConfirmId=v.Id
                    sellConfirmUntil=os.clock()+2.5
                    render()
                    local priceStr=v.SellPrice and (" for $"..theme.FormatNumber(v.SellPrice)) or ""
                    notify("Click again to sell "..fullName(v)..priceStr)
                    return
                end
                sellConfirmId=nil
                if not net.SellPet(v.Id) then
                    notify("Could not reach server to sell pet",true)
                end
            end)
            sellBtn.ZIndex=16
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
    if not modal and name~="Hatch" then local pet=active() selected=pet and pet.Id end
    modal=name shade.Visible=true; local isPets=(name=="Pets"); settingsPanel.window.Visible=name=="Settings"; shopPanel.setVisible(name=="CharmShop"); win.Visible=not isPets and name~="Settings" and name~="CharmShop"; animalsWin.Visible=isPets; hud.Visible=false; renderHotbar()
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
    if homeGuide and homeDist<=14 then homeGuide=false end
    if dummyGuide and (dummyDist<=15 or p.Training) then dummyGuide=false end
    if modal then
        if lastKey~=modalKey() then render() end
        if modal=="Inventory" then panels.tick(body,p) end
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
    luckText.Text='<font color="#FFFFFF">LUCK </font><font color="#7DFF6B">+'..(nextSnap.Player.Luck or 0)..'%</font>'
    local charm=nextSnap.Player.LastCharm
    if charm and before.Charms and charm.Id~=(before.LastCharm and before.LastCharm.Id or 0) then
        task.delay(4.2,function() notify(charm.Rarity.." charm!  Wear it in Inventory for +"..charm.Luck.."% luck") end)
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
    hotbarScale.Scale=math.clamp(s,0.72,1.08); animalsScale.Scale=math.min((w-24)/410,(h-110)/480,1.08)
    tutorialPanel.scale.Scale=math.min((w-24)/700,(h-24)/490,1.08)
    if w<535 then
        groups[stopGroup].Scale=math.min(.58,s)
        groups[mount].Scale=math.min(.78,s)
    end
    settingsPanel.scale.Scale=math.min((w-22)/590,(h-20)/536,1.2)
    shopPanel.scale.Scale=math.min((w-24)/680,(h-36)/430,1.5)
    winScale.Scale=math.min((w-24)/600,(h-36)/392,1.16)
    toast.Size=U(math.min(w-28,490*s),30*s)
    local toastY=top+math.ceil(16*s)
    if modal then
        local tall=modal=="CharmShop" and shopPanel.window.Size.Y.Offset*shopPanel.scale.Scale or 390*winScale.Scale
        toastY=math.max(0,math.floor((h-tall)*.5-32*s-5))
        win.Position=UDim2.new(.5,0,.5,toastY==0 and 6 or 0)
    end
    toast.Position=U(w*.5,toastY)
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
        shopPanel.setVisible(false)
        modal=nil shade.Visible=false win.Visible=false if animalsWin then animalsWin.Visible=false end hud.Visible=false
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
    EquipCharm="Charm changed",
    BuyNeckCharm="New charm! Its dice roll every time you hatch an egg",
    EquipNeckCharm="Charm changed",
    AttackCarrier="Egg dropped!",
    ChooseStarterPet="Welcome! Your starter companion is ready!",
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

