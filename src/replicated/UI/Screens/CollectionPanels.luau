-- Index uses the server's collection, not the current bag.
local D=require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local box,tile,txt,button,icon=D.box,D.tile,D.text,D.button,D.icon
local P={}
local choice,scrollY=nil,0
local colors={Starter="58C4EA",Common="8D95A6",Uncommon="5EDC2F",Rare="249CFF",Epic="B82AFF",Legendary="FFAE16"}
local names={[0]="Starter","Forest","Desert"}
local stageAccents={[0]="B343FE",[1]="3DC44B",[2]="F0A830"}

local function scenery(parent,stageId,y,h)
    local v=box(parent,"Landscape",6,y,64,h,3,"ViewportFrame")
    v.BackgroundTransparency=0
    local desert=stageId==2
    local starter=stageId==0
    v.BackgroundColor3=D.color(desert and "72C8FF" or starter and "79D8FF" or "60CBFF")
    v.Ambient=D.color(desert and "E4D2B4" or "C4CCD0")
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
    if desert then
        -- Sunlit Desert Dunes, Stepped Pyramid, Oasis Pool & Desert Palms
        part(0,-.3,0,24,.6,24,"E4C67E")
        part(0,.02,4,2.0,.06,12,"D4A85C",.08)
        part(-1.8,.03,2.4,3.4,.08,2.6,"2EC8E6",.2)
        for step=1,5 do
            local w=6.8-step*1.15
            part(1.4,(step-.5)*.9,-5.2,w,.9,w,step==5 and "FFD24A" or "D2A458")
        end
        for i=-3,2 do
            part(i*2.1,.4,-6.2,3.4,1.8+math.abs(i)*.4,3.8,"C8964E",i*.2)
        end
        for _,a in {{-2.2,1.1,1},{2.0,-.6,.8}} do
            local x,z,s=a[1],a[2],a[3]
            part(x,1.6*s,z,.55*s,3.2*s,.55*s,"8A562C")
            for f=0,3 do
                local ang=f*math.pi*.5+.4
                part(x+math.cos(ang)*1.1*s,3.2*s,z+math.sin(ang)*1.1*s,2.0*s,.35*s,.7*s,"4EB23C",ang)
            end
        end
        part(1.9,1.0,3.2,.55,2.0,.55,"3C9E3A")
        part(2.3,1.2,3.2,.45,.35,.35,"3C9E3A")
    else
        part(0,-.3,0,24,.6,24,starter and "9BE84E" or "8EDF39")
        part(0,.02,4,1.5,.06,12,starter and "FFE08A" or "F5CB76",.1)
        for i=-3,3 do
            part(i*2,0,-5,3,4+math.abs(i),4,starter and "67C77C" or "75BD70",i)
        end
        for _,a in {{-1.8,1,1},{1.9,-.8,.76},{.5,-3,.47}} do
            local x,z,s=a[1],a[2],a[3]
            part(x,1.5*s,z,.56*s,3*s,.6*s,"894C31")
            for i=1,3 do
                local w=(4.2-i*.85)*s
                local foliage=starter and ({"2EA34E","62CE40","B8F24B"})[i]
                    or ({"248843","54BC36","AAE83B"})[i]
                part(x,(1.7+i*1.06)*s,z,w,1.45*s,w,foliage,i*.32)
            end
        end
        for i=1,7 do part((i%2==0 and -1 or 1)*(1+i*.13),.18,1+i*.65,.25,.4,.25,i%3==0 and "FFFFFF" or "FFB520") end
    end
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
    for _,v in p.PetIndex or {} do table.insert(keys,v.Claimed and "C" or v.Unlocked and "U" or "L") end
    return table.concat(keys,"/")
end
function P.index(body,p,rerender,claim)
    local indexList=p.PetIndex or {}
    if not indexList[1] then txt(body,"Loading","Loading collection...",36,95,514,48) return end

    local byStage,stageKeys,hasStarter={},{},false
    local available,totalUnlocked,totalSpecies=0,0,0
    for _,v in indexList do
        if v.Unlocked and not v.Claimed then available+=1 end
        if v.LegacyOnly then
            if v.Unlocked then
                local k=v.Stage
                if not byStage[k] then
                    byStage[k]={}
                    if k==0 then hasStarter=true else table.insert(stageKeys,k) end
                end
                table.insert(byStage[k],v)
            end
        else
            totalSpecies+=1
            if v.Unlocked then totalUnlocked+=1 end
            local k=v.Stage
            if not byStage[k] then
                byStage[k]={}
                if k==0 then hasStarter=true else table.insert(stageKeys,k) end
            end
            table.insert(byStage[k],v)
        end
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
        txt(info,"Rarity",entry.LegacyOnly and (entry.Rarity.." • Legacy") or entry.Rarity,6,122,160,20,colors[entry.Rarity])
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
        local found,stageTotal=0,0
        for _,v in list do
            if not v.LegacyOnly then
                stageTotal+=1
                if v.Unlocked then found+=1 end
            end
        end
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

        D.bar(section,"Found",116,5,237,19,"green")(found,math.max(1,stageTotal),found.." / "..stageTotal)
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
return P
