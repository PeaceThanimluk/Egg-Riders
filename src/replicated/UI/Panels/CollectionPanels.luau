-- Inventory reads the nest slots. The index uses the server's collection, not the current bag.
local D=require(script.Parent.Parent:WaitForChild("Stud"):WaitForChild("Draw"))
local Models=require(script.Parent.Parent:WaitForChild("Models"):WaitForChild("ModelFactory"))
local box,tile,txt,button,icon=D.box,D.tile,D.text,D.button,D.icon
local CharmDrop=require(script.Parent.Parent:WaitForChild("FX"):WaitForChild("CharmDrop"))
local P={}
local stage,choice=1,nil
local tab="Eggs" -- inventory page: "Eggs" or "Charms"
function P.openTab(name) tab=name end
local colors={Starter="58C4EA",Common="8D95A6",Uncommon="5EDC2F",Rare="249CFF",Epic="B82AFF",Legendary="FFAE16"}
local names={[0]="Starter","Forest","Stage 02"}

local function scenery(parent)
    local v=box(parent,"Landscape",7,47,73,146,3,"ViewportFrame")
    v.BackgroundTransparency=0
    v.BackgroundColor3=D.color(stage==2 and "A9D5FF" or "60CBFF")
    v.Ambient=D.color("C4CCD0")
    v.LightDirection=Vector3.new(-1,-1,-.5)
    Instance.new("UICorner",v).CornerRadius=UDim.new(0,6)
    local camera=Instance.new("Camera",v)
    camera.FieldOfView=39
    camera.CFrame=CFrame.lookAt(Vector3.new(0,5,14),Vector3.new(0,3,0))
    v.CurrentCamera=camera
    local function part(x,y,z,w,h,d,c,rot)
        local p=Instance.new("Part")
        p.Anchored=true p.Size=Vector3.new(w,h,d) p.Color=D.color(c)
        p.CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,rot or 0,0)
        p.Parent=v
    end
    local snow=stage==2
    part(0,-.3,0,24,.6,24,snow and "D3EEFF" or "8EDF39")
    part(0,.02,4,1.5,.06,12,"F5CB76",.1)
    for i=-3,3 do
        part(i*2,0,-5,3,4+math.abs(i),4,snow and "6EB8E5" or "75BD70",i)
    end
    for _,a in {{-1.8,1,1},{1.9,-.8,.76},{.5,-3,.47}} do
        local x,z,s=a[1],a[2],a[3]
        part(x,1.5*s,z,.56*s,3*s,.6*s,"894C31")
        for i=1,3 do
            local w=(4.2-i*.85)*s
            part(x,(1.7+i*1.06)*s,z,w,1.45*s,w,snow and ({"3572BC","81CFFF","FFFFFF"})[i] or ({"248843","54BC36","AAE83B"})[i],i*.32)
        end
    end
    for i=1,7 do part((i%2==0 and -1 or 1)*(1+i*.13),.18,1+i*.65,.25,.4,.25,i%3==0 and "FFFFFF" or "FFB520") end
end

local function model(parent,entry,x,y,size)
    local picture=icon(parent,"Pet:"..entry.Species,x,y,size,entry.Unlocked)
    if not entry.Unlocked then picture.ImageColor3=Color3.new(0,0,0) end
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
    local list,available,found={},0,0
    local current
    for _,v in p.PetIndex or {} do
        if v.Unlocked and not v.Claimed then available+=1 end
        if v.Stage==stage then
            table.insert(list,v)
            if v.Unlocked then found+=1 end
            if v.Species==choice then current=v end
        end
    end
    if not list[1] then txt(body,"Loading","Loading collection...",36,95,514,48) return end
    if not current then
        for _,v in list do if v.Unlocked and not v.Claimed then current=v break end end
    end
    current=current or list[1]
    choice=current.Species
    local panel=tile(body,"Collection",10,8,385,231,"1C1929",3)
    for i,k in {1,2,0} do
        button(panel,"Tab"..k,names[k],7+124*(i-1),5,117,35,k==stage and "B343FE" or "515877",function()
            stage=k choice=nil rerender()
        end)
    end
    scenery(panel)
    local details=box(body,"Details",403,8,172,287,4)
    local highlight=box(panel,"Selection",0,0,59,73,2)
    highlight.BackgroundColor3=D.color("FFF588") highlight.BackgroundTransparency=0
    Instance.new("UICorner",highlight).CornerRadius=UDim.new(0,10)
    local function selectEntry(entry,i)
        choice=entry.Species
        highlight.Position=UDim2.fromOffset(84+59*((i-1)%5),46+76*math.floor((i-1)/5))
        details:ClearAllChildren()
        local info=tile(details,"Profile",0,0,172,171,"D6D8E7",3)
        local photo=tile(info,"Photo",38,6,96,91,entry.Unlocked and colors[entry.Rarity] or "52515A",2)
        model(photo,entry,4,0,87)
        txt(info,"Name",label(entry),3,98,166,25)
        txt(info,"Rarity",entry.Rarity,6,122,160,20,colors[entry.Rarity])
        txt(info,"Income","$"..entry.Income.."/s",8,142,156,21,"66FF54")
        local rewards=tile(details,"Rewards",0,178,172,109,"201E31",3)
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
    for i,entry in list do
        local x,y=88+59*((i-1)%5),50+76*math.floor((i-1)/5)
        local card=tile(panel,"Slot"..i,x,y,51,65,colors[entry.Rarity],4,function() selectEntry(entry,i) end)
        model(card,entry,2,13,47)
        txt(card,"Species",label(entry),1,1,49,16)
        if entry.Unlocked then
            if entry.Claimed then icon(card,"check",32,44,20)
            else icon(card,"gift",30,40,23) end
        end
        if entry==current then selectEntry(entry,i) end
    end
    D.bar(panel,"Found",8,199,368,21,"green")(found,#list,found.." / "..#list)
    local all=button(body,"ClaimAll","Claim all!  ("..available..")",10,246,385,49,available>0 and "blue" or "59617B",function()
        if available>0 then claim("All") end
    end)
    all.Interactable=available>0
    icon(all,"gift",6,-2,48)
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
