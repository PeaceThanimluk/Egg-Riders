-- Inventory reads the nest slots. The index uses the server's collection, not the current bag.
local D=require(script.Parent.Parent:WaitForChild("Stud"):WaitForChild("Draw"))
local Models=require(script.Parent.Parent:WaitForChild("Models"):WaitForChild("ModelFactory"))
local box,tile,txt,button,icon=D.box,D.tile,D.text,D.button,D.icon
local CharmDrop=require(script.Parent.Parent:WaitForChild("FX"):WaitForChild("CharmDrop"))
local P={}
local choice,scrollY=nil,0
local tab="Eggs" -- inventory page: "Eggs" or "Charms"
function P.openTab(name) tab=name end
local colors={Starter="58C4EA",Common="8D95A6",Uncommon="5EDC2F",Rare="249CFF",Epic="B82AFF",Legendary="FFAE16"}
local names={[0]="Starter","Forest","Stage 02"}
local stageAccents={[0]="B343FE",[1]="3DC44B",[2]="2CA6FF"}

local function scenery(parent,stageId,y,h)
    local v=box(parent,"Landscape",6,y,64,h,3,"ViewportFrame")
    v.BackgroundTransparency=0
    local snow=stageId==2
    local starter=stageId==0
    v.BackgroundColor3=D.color(snow and "A9D5FF" or starter and "79D8FF" or "60CBFF")
    v.Ambient=D.color("C4CCD0")
    v.LightDirection=Vector3.new(-1,-1,-.5)
    Instance.new("UICorner",v).CornerRadius=UDim.new(0,6)
    local camera=Instance.new("Camera",v)
    camera.FieldOfView=39
    camera.CFrame=CFrame.lookAt(Vector3.new(0,5,14),Vector3.new(0,3,0))
    v.CurrentCamera=camera
    local function part(x,py,z,w,ph,d,c,rot)
        local p=Instance.new("Part")
        p.Anchored=true p.Size=Vector3.new(w,ph,d) p.Color=D.color(c)
        p.CFrame=CFrame.new(x,py,z)*CFrame.Angles(0,rot or 0,0)
        p.Parent=v
    end
    part(0,-.3,0,24,.6,24,snow and "D3EEFF" or starter and "9BE84E" or "8EDF39")
    part(0,.02,4,1.5,.06,12,starter and "FFE08A" or "F5CB76",.1)
    for i=-3,3 do
        part(i*2,0,-5,3,4+math.abs(i),4,snow and "6EB8E5" or starter and "67C77C" or "75BD70",i)
    end
    for _,a in {{-1.8,1,1},{1.9,-.8,.76},{.5,-3,.47}} do
        local x,z,s=a[1],a[2],a[3]
        part(x,1.5*s,z,.56*s,3*s,.6*s,"894C31")
        for i=1,3 do
            local w=(4.2-i*.85)*s
            local foliage=snow and ({"3572BC","81CFFF","FFFFFF"})[i]
                or starter and ({"2EA34E","62CE40","B8F24B"})[i]
                or ({"248843","54BC36","AAE83B"})[i]
            part(x,(1.7+i*1.06)*s,z,w,1.45*s,w,foliage,i*.32)
        end
    end
    for i=1,7 do part((i%2==0 and -1 or 1)*(1+i*.13),.18,1+i*.65,.25,.4,.25,i%3==0 and "FFFFFF" or "FFB520") end
end

local function model(parent,entry,x,y,size,noBurst)
    local picture=icon(parent,"Pet:"..entry.Species,x,y,size,entry.Unlocked and not noBurst)
    if not entry.Unlocked then picture.ImageColor3=Color3.new(0,0,0) end
end
local function stripStuds(frame)
    local face=frame:FindFirstChild("Face")
    if not face then return nil end
    for _,child in face:GetChildren() do
        if child.Name=="Stud" then child:Destroy() end
    end
    return face
end
local function label(e)
    return e.Unlocked and e.Species:gsub("(%l)(%u)","%1 %2") or "???"
end
function P.key(modal,p)
    local keys={modal}
    if modal=="Index" then
        for _,v in p.PetIndex or {} do table.insert(keys,v.Claimed and "C" or v.Unlocked and "U" or "L") end
    else
        table.insert(keys,tab..(p.Luck or 0))
        for _,c in p.Charms or {} do table.insert(keys,c.Count..":"..c.Worn) end
        table.insert(keys,p.CarriedEggId or "")
        table.insert(keys,tostring(p.Nest.Capacity))
        for _,e in p.Nest.Eggs or {} do table.insert(keys,e.Id..":"..tostring(e.EggType or "")..":"..tostring(e.WeightKg or 1)..":"..tostring(e.Ready)) end
    end
    return table.concat(keys,"/")
end
function P.index(body,p,rerender,claim)
    local indexList=p.PetIndex or {}
    if not indexList[1] then txt(body,"Loading","Loading collection...",36,95,514,48) return end

    local byStage,stageKeys,hasStarter={},{},false
    local available,totalUnlocked,totalSpecies=0,0,#indexList
    for _,v in indexList do
        if v.Unlocked then
            totalUnlocked+=1
            if not v.Claimed then available+=1 end
        end
        local k=v.Stage
        if not byStage[k] then
            byStage[k]={}
            if k==0 then hasStarter=true else table.insert(stageKeys,k) end
        end
        table.insert(byStage[k],v)
    end
    table.sort(stageKeys)
    if hasStarter then table.insert(stageKeys,0) end

    local current,firstClaimable,firstAny=nil,nil,nil
    for _,k in stageKeys do
        for _,v in byStage[k] do
            if not firstAny then firstAny=v end
            if v.Species==choice then current=v end
            if not firstClaimable and v.Unlocked and not v.Claimed then firstClaimable=v end
        end
    end
    current=current or firstClaimable or firstAny
    choice=current.Species

    local panel=tile(body,"Collection",10,8,385,231,"1C1929",3)
    local scrollH=216
    local scroll=box(panel,"StageScroll",6,5,373,scrollH,3,"ScrollingFrame")
    scroll.ClipsDescendants=true
    scroll.ScrollingDirection=Enum.ScrollingDirection.Y
    scroll.ScrollBarThickness=6
    scroll.ScrollBarImageColor3=Color3.fromRGB(165,185,235)
    scroll.ScrollBarImageTransparency=0.1
    scroll.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable

    local details=box(body,"Details",403,8,172,287,4)
    local highlight=box(scroll,"Selection",0,0,55,68,2)
    highlight.BackgroundColor3=D.color("FFF588") highlight.BackgroundTransparency=0
    Instance.new("UICorner",highlight).CornerRadius=UDim.new(0,10)

    local function selectEntry(entry,section,x,y)
        choice=entry.Species
        highlight.Parent=section
        highlight.Position=UDim2.fromOffset(x-3,y-3)
        details:ClearAllChildren()
        local info=tile(details,"Profile",0,0,172,171,"2A2B30",3)
        local infoFace=stripStuds(info)
        if infoFace then
            infoFace.BackgroundColor3=Color3.new(1,1,1)
            local grad=infoFace:FindFirstChildOfClass("UIGradient")
            if grad then
                grad.Rotation=90
                grad.Color=ColorSequence.new({
                    ColorSequenceKeypoint.new(0,Color3.fromRGB(134,134,138)),
                    ColorSequenceKeypoint.new(0.45,Color3.fromRGB(98,99,102)),
                    ColorSequenceKeypoint.new(0.75,Color3.fromRGB(58,59,63)),
                    ColorSequenceKeypoint.new(1,Color3.fromRGB(36,37,40)),
                })
            end
        end
        local photo=box(info,"Photo",38,4,96,92,3)
        model(photo,entry,2,0,92,true)
        txt(info,"Name",label(entry),3,98,166,25)
        txt(info,"Rarity",entry.Rarity,6,122,160,20,colors[entry.Rarity])
        txt(info,"Income","$"..entry.Income.."/s",8,142,156,21,"66FF54")
        local rewards=tile(details,"Rewards",0,178,172,109,"201E31",3)
        stripStuds(rewards)
        txt(rewards,"Caption","Rewards",7,2,158,19,"FFEC73")
        icon(rewards,"cash",5,20,35)
        txt(rewards,"Coins","+"..entry.Coins,39,25,50,22)
        icon(rewards,"meat",92,20,35)
        txt(rewards,"Food","+"..entry.Food,124,25,41,22)
        local can=entry.Unlocked and not entry.Claimed
        local b=button(rewards,"Claim",can and "Claim!" or entry.Claimed and "Claimed" or "Locked",7,58,158,41,can and "green" or "64677A",function()
            if can then claim(entry.Species) end
        end)
        b.Interactable=can
    end

    local cursorY=3
    for _,k in stageKeys do
        local list=byStage[k]
        local found=0
        for _,v in list do if v.Unlocked then found+=1 end end
        local rows=math.max(1,math.ceil(#list/5))
        local sectionH=30+rows*71+4
        local section=tile(scroll,"Stage"..k,3,cursorY,359,sectionH,"26233A",2)

        local badge=box(section,"StageBadge",6,4,104,21,4)
        badge.BackgroundTransparency=0
        badge.BackgroundColor3=D.color(stageAccents[k] or "9752F9")
        Instance.new("UICorner",badge).CornerRadius=UDim.new(0,6)
        local badgeStroke=Instance.new("UIStroke",badge)
        badgeStroke.Color=D.color("211733")
        badgeStroke.Thickness=2
        badgeStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        txt(badge,"Label",names[k] or string.format("Stage %02d",k),4,1,96,19)

        D.bar(section,"Found",116,5,237,19,"green")(found,#list,found.." / "..#list)
        scenery(section,k,30,rows*71-9)

        for i,entry in list do
            local x,y=78+56*((i-1)%5),30+71*math.floor((i-1)/5)
            local card=tile(section,"Slot"..i,x,y,49,62,colors[entry.Rarity],4,function()
                selectEntry(entry,section,x,y)
            end)
            model(card,entry,3,13,43)
            txt(card,"Species",label(entry),1,1,47,14)
            if entry.Unlocked then
                if entry.Claimed then icon(card,"check",29,39,19)
                else icon(card,"gift",27,36,22) end
            end
            if entry==current then selectEntry(entry,section,x,y) end
        end
        cursorY+=sectionH+7
    end

    local totalH=cursorY-1
    scroll.CanvasSize=UDim2.fromOffset(0,totalH)
    local maxScroll=math.max(0,totalH-scrollH)
    scrollY=math.clamp(scrollY,0,maxScroll)
    scroll.CanvasPosition=Vector2.new(0,scrollY)
    scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        scrollY=scroll.CanvasPosition.Y
    end)

    local btnText=available>0 and ("Claim all!  ("..available..")") or ("Unlocked: "..totalUnlocked.."/"..totalSpecies)
    local all=button(body,"ClaimAll",btnText,10,246,385,49,available>0 and "blue" or "59617B",function()
        if available>0 then claim("All") end
    end)
    all.Interactable=available>0
    if available>0 then icon(all,"gift",6,-2,48) end
end

function P.tick(body,p)
    for _,item in p.Nest.Eggs or {} do
        local slot=body:FindFirstChild("Egg"..item.Slot)
        if slot and slot:FindFirstChild("TimeLeft") then
            local seconds=math.max(0,math.ceil(item.HatchAt-workspace:GetServerTimeNow()))
            slot.TimeLeft.Text=(item.Ready or seconds<=0) and "Ready!" or string.format("%02d:%02d",math.floor(seconds/60),seconds%60)
        end
    end
end
local function charmPicture(parent,rarity,x,y,size,owned)
    local v=box(parent,"Charm",x,y,size,size,4,"ViewportFrame")
    v.Ambient=Color3.fromRGB(190,190,205) v.LightDirection=Vector3.new(-1,-2,-2)
    if not owned then v.ImageColor3=Color3.fromRGB(62,64,84) end
    local m=CharmDrop.build(CharmDrop.Colors[rarity])
    m:PivotTo(CFrame.Angles(0,math.rad(-24),0))
    m.Parent=v
    local camera=Instance.new("Camera",v)
    camera.FieldOfView=30
    camera.CFrame=CFrame.lookAt(Vector3.new(0,.55,8.4),Vector3.new(0,.55,0))
    v.CurrentCamera=camera
end
-- One charm is worn at a time. equip(0) takes it off.
local function charmPage(body,p,equip)
    local worn
    for _,c in p.Charms or {} do if c.Worn>0 then worn=c end end
    local left=tile(body,"Wearing",13,46,178,256,"dark",3)
    txt(left,"Caption","WEARING",8,6,160,24,"FFF283")
    if worn then
        charmPicture(left,worn.Rarity,29,32,118,true)
        txt(left,"Rarity",worn.Rarity,8,150,160,26,CharmDrop.Colors[worn.Rarity]:ToHex())
        txt(left,"Luck","Luck +"..worn.Luck.."%",8,176,160,24,"FFF681")
        button(left,"Remove","Take off",14,205,148,40,"red",function() equip(0) end)
    else
        txt(left,"None","No charm",8,92,160,30,"BFC4DB")
        txt(left,"Tip","Pick one on the right",8,124,160,20,"ice")
    end
    for i=1,5 do
        local tier=6-i
        local c=(p.Charms or {})[tier]
        if c then
            local owned=c.Count>0
            local row=tile(body,"Row"..tier,199,46+(i-1)*52,374,48,c.Worn>0 and "1678C1" or owned and "435D81" or "252C43",3)
            charmPicture(row,c.Rarity,5,2,40,owned)
            txt(row,"Rarity",c.Rarity,50,10,104,24,owned and CharmDrop.Colors[c.Rarity]:ToHex() or "8088A8",true)
            txt(row,"Luck","Luck +"..c.Luck.."%",156,11,86,21,owned and "FFF681" or "8088A8")
            txt(row,"Count","x"..c.Count,244,11,36,21)
            local b=button(row,"Wear",c.Worn>0 and "Worn" or owned and "Wear" or "None",284,4,82,37,c.Worn>0 and "teal" or owned and "green" or "64677A",function()
                if owned and c.Worn==0 then equip(tier) end
            end)
            b.Interactable=owned and c.Worn==0
        end
    end
end
function P.inventory(body,p,hatch,goHome,rerender,equip)
    for i,name in {"Eggs","Charms"} do
        button(body,"Tab"..name,name,13+(i-1)*134,4,128,36,name==tab and "gold" or "515877",function() tab=name rerender() end)
    end
    if tab=="Charms" then
        txt(body,"Tip","Bosses drop charms. Wear one to hatch rarer pets.",286,11,290,21,"ice")
        charmPage(body,p,equip)
        return
    end
    local nest=p.Nest
    local slots={}
    for _,e in nest.Eggs or {} do slots[e.Slot]=e end
    local cap=nest.Capacity or 1
    txt(body,"Total","Eggs   "..#(nest.Eggs or {}).." / "..cap,290,8,112,27,"FFF283",true)
    txt(body,"Carry",p.CarriedEggId and "Take it to your nest" or "Stored in your nest",408,9,166,23,"ice")
    for i=1,4 do
        local e=slots[i]
        local card=tile(body,"Egg"..i,13+(i-1)*142,45,133,189,e and "1678C1" or i<=cap and "435D81" or "252C43",3)
        txt(card,"Slot","Slot "..i,7,4,119,22,"FFFFFF")
        if e then
            local eggKey=e.Stage==2 and "Egg2" or (e.EggType and ("Egg:"..e.EggType) or "Egg")
            local meta=e.EggType and Models.EGG_META[e.EggType]
            local eggName=meta and meta.label or (names[e.Stage] or "Egg")
            icon(card,eggKey,23,24,86,true)
            txt(card,"Stage",eggName.." • "..(e.WeightKg or 1).." kg",3,104,127,19,"FFF284")
            txt(card,"TimeLeft","",6,122,121,19)
            if e.Ready then
                button(card,"Hatch","Hatch!",7,144,119,36,"green",function() hatch(e) end)
            else
                txt(card,"Status","Hatching",6,147,121,25,"ice")
            end
        else
            icon(card,i<=cap and "eggIcon" or "key",31,48,71)
            txt(card,"Status",i<=cap and "Empty" or "Locked",5,131,123,28,i<=cap and "ice" or "BFC4DB")
        end
    end
    txt(body,"Help",p.CarriedEggId and "Follow the arrow, press E at the nest." or "Upgrade your home for more egg slots.",15,248,360,34)
    button(body,"Locate","Find my nest",387,245,184,46,"green",goHome)
    P.tick(body,p)
end
return P
