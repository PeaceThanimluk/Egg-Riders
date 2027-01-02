-- Hatch reveal. The server has already awarded the pet; nothing in here rolls anything.
-- Beats: egg drops -> rattles and cracks -> odds slam in one digit at a time -> shell bursts -> pet.
-- Only the SKIP button skips: players click all the time, because a click is also their attack.
local D=require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local EggModel=require(script.Parent.Parent.Parent:WaitForChild("Models"):WaitForChild("Eggs"):WaitForChild("EggModel"))
local Sfx=require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Sfx"))
local Run=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local U,A=UDim2.fromOffset,Vector2.new
local cf,rot,V=CFrame.new,CFrame.Angles,Vector3.new
local function clamp(t) return math.clamp(t,0,1) end
local function ease(t) return 1-(1-t)^3 end
local function tween(o,t,goal,style,dir)
    local tw=TweenService:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,dir or Enum.EasingDirection.Out),goal)
    tw:Play()
    return tw
end
-- The number heats up as it gets longer.
local HEAT={"6DFFD0","6FC2FF","B98CFF","FFD441","FF8B3D","FF4D6D","FF6BF0","FF6BF0","FF6BF0"}

local function run(layer,pet,name,odds)
    local rainbow=pet.Mutation=="Rainbow"
    local gold=D.color("FFD441")
    local accent=({Silver=D.color("D8EAFF"),Gold=gold,Diamond=D.color("58FFFF"),Rainbow=D.color("FF91F8")})[pet.Mutation]
        or ({Common=D.color("47FFCC"),Uncommon=D.color("7DFF6B"),Rare=D.color("72BFFF"),Epic=D.color("C48BFF"),Legendary=gold})[pet.Rarity] or gold

    -- Reach past the HUD's safe area so the top bar strip is covered too.
    layer.Position=U(0,-80) layer.Size=UDim2.new(1,0,1,160)
    layer.Active=true
    layer.BackgroundColor3=D.color("0D0A2B")
    local stage=D.box(layer,"Reveal",0,0,660,420,3)
    stage.AnchorPoint=A(.5,.5) stage.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",stage)

    local halo=D.box(stage,"Sunburst",330,196,0,0,1)
    local rays={}
    for i=1,18 do
        local angle=i*math.pi/9
        local ray=D.box(halo,"Ray",math.cos(angle)*470,math.sin(angle)*470,940,70,1)
        ray.AnchorPoint=A(.5,.5) ray.Rotation=math.deg(angle)
        ray.BackgroundColor3=D.color("725BFF")
        local fade=Instance.new("UIGradient",ray)
        fade.Transparency=NumberSequence.new(0,1)
        rays[i]=ray
    end
    local glow=D.box(stage,"Glow",330,196,300,300,2)
    glow.AnchorPoint=A(.5,.5) glow.BackgroundColor3=Color3.new(1,1,1)
    Instance.new("UICorner",glow).CornerRadius=UDim.new(1,0)
    local glowFade=Instance.new("UIGradient",glow)
    glowFade.Transparency=NumberSequence.new(.35,.85) glowFade.Rotation=90

    -- Egg, split into top and bottom shells along the crack line (matches the 4 Forest Egg types!).
    local eggType=pet.EggType or EggModel.InferEggType(pet.Species,pet.OriginStage)
    local eggKey=eggType and ("Egg:"..eggType) or (pet.OriginStage==2 and "Egg2" or "Egg")
    local egg=D.icon(stage,eggKey,165,26,330,false)
    local model=egg:FindFirstChildOfClass("Model")
    local parts,cracks={},{}
    for _,piece in model:GetChildren() do
        if piece:IsA("BasePart") and piece~=model.PrimaryPart then
            local p=piece.Position
            table.insert(parts,{obj=piece,base=piece.CFrame,dir=p.Y>.2 and 1 or -1,
                fly=V(p.X*1.6+(math.random()-.5)*2,p.Y*1.5+math.random()*1.5,p.Z*1.2),spin=(math.random()-.5)*5})
        end
    end
    -- Jagged glowing crack around the shell. The camera sits at (-.68,.32,-1), so it starts there.
    local front=math.atan2(-1,-.68)
    local SEG=16
    for i=0,SEG-1 do
        local side=(i%2==0 and 1 or -1)*math.ceil(i/2)
        local a0,a1=front+side*2*math.pi/SEG,front+(side+1)*2*math.pi/SEG
        local up=side%2==0
        local p0=V(math.cos(a0)*1.8,up and .02 or .56,math.sin(a0)*1.8)
        local p1=V(math.cos(a1)*1.8,up and .56 or .02,math.sin(a1)*1.8)
        local c=Instance.new("Part")
        c.Anchored,c.Material,c.Color=true,Enum.Material.Neon,Color3.fromRGB(255,250,214)
        c.Size=V(.13,.13,(p1-p0).Magnitude+.12)
        c.CFrame=CFrame.lookAt((p0+p1)/2,p1)
        c.Transparency=1
        c.Parent=model
        cracks[i+1]={obj=c,base=c.CFrame,dir=side%2==0 and 1 or -1,fly=V(0,0,0),spin=0}
    end

    local portrait=D.icon(stage,"Pet:"..pet.Species,183,39,294,false,pet.Mutation)
    portrait.Visible=false
    local animal=portrait:FindFirstChildOfClass("Model")
    local origin=animal:GetPivot()

    local heading=D.text(stage,"Banner","HATCHING...",20,-6,620,46,"FFF085")
    local rarity=D.text(stage,"Rarity","",20,44,620,34,"FFFFFF")
    local line=D.box(stage,"Odds",0,324,660,84,6)
    local list=Instance.new("UIListLayout",line)
    list.FillDirection=Enum.FillDirection.Horizontal
    list.HorizontalAlignment=Enum.HorizontalAlignment.Center
    list.VerticalAlignment=Enum.VerticalAlignment.Center
    list.SortOrder=Enum.SortOrder.LayoutOrder
    local flash=D.box(layer,"Flash",0,0,0,0,9)
    flash.Size=UDim2.fromScale(1,1) flash.BackgroundColor3=D.color("FFFBE6")

    local pieces={}
    for i=1,54 do
        local p=D.box(stage,"Spark",330,196,i%3==0 and 12 or 8,i%3==0 and 12 or 18,5)
        p.AnchorPoint=A(.5,.5)
        p.BackgroundColor3=({gold,accent,D.color("FFFFFF"),D.color("70FFFF")})[i%4+1]
        pieces[i]=p
    end

    local S={shake=0,kick=0,heat=0,crack=0,burst=nil,reveal=nil,skip=false,born=os.clock(),color=D.color("725BFF")}
    local skip=D.button(layer,"Skip","SKIP",0,0,104,42,"navy",function() S.skip=true end)
    skip.AnchorPoint=A(1,1) skip.Position=UDim2.new(1,-22,1,-104) skip.ZIndex=12

    local function pop(strength) flash.BackgroundTransparency=1-strength tween(flash,.28,{BackgroundTransparency=1}) end
    local function ring(color,size)
        local r=D.box(stage,"Ring",330,196,60,60,4)
        r.AnchorPoint=A(.5,.5)
        Instance.new("UICorner",r).CornerRadius=UDim.new(1,0)
        local st=Instance.new("UIStroke",r) st.Color=color st.Thickness=14
        tween(r,.55,{Size=U(size,size)},Enum.EasingStyle.Quart)
        tween(st,.55,{Thickness=0,Transparency=1})
        task.delay(.6,r.Destroy,r)
    end
    local function glyph(char,color,size,order,slam)
        local holder=D.box(line,"Glyph",0,0,size*(char==" " and .75 or char:match("[%.,1]") and .42 or #char>1 and #char*.56 or .62),84,6)
        holder.LayoutOrder=order
        if char==" " then return end
        local t=Instance.new("TextLabel")
        t.BackgroundTransparency=1 t.AnchorPoint=A(.5,.5) t.Position=UDim2.fromScale(.5,.5) t.Size=U(180,96)
        t.Font=Enum.Font.FredokaOne t.Text=char t.TextSize=size t.TextColor3=color t.ZIndex=7
        t.Parent=holder
        local st=Instance.new("UIStroke",t) st.Thickness=4 st.Color=D.color("1A1230")
        local sc=Instance.new("UIScale",t)
        if slam then
            sc.Scale=3.4 t.TextTransparency=.5
            tween(sc,.16,{Scale=1},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
            tween(t,.12,{TextTransparency=0})
        else
            sc.Scale=0 tween(sc,.25,{Scale=1},Enum.EasingStyle.Back)
        end
        return t
    end
    local function wait_(seconds)
        local stop=os.clock()+seconds
        while os.clock()<stop and not S.skip and layer.Parent do Run.Heartbeat:Wait() end
        return not S.skip
    end

    local function frame(dt)
        local now=os.clock()
        local t=now-S.born
        scale.Scale=math.min(layer.AbsoluteSize.X/690,(layer.AbsoluteSize.Y-160)/450,1.9)
        layer.BackgroundTransparency=1-.93*clamp(t*4)
        S.kick=math.max(0,S.kick-dt*4.2)
        S.shake=math.max(0,S.shake-dt*1.4)
        local jolt=S.kick*13+S.shake*5
        stage.Position=UDim2.new(.5,math.noise(now*31,1)*jolt*2,.5,math.noise(now*31,9)*jolt*2)
        halo.Rotation+=dt*(14+S.heat*120)
        local tone=rainbow and S.reveal and Color3.fromHSV(now*.5%1,.6,1) or S.color
        for i,ray in rays do
            ray.BackgroundColor3=i%2==0 and tone or D.color("4A37C8")
            ray.BackgroundTransparency=.9-S.heat*.34
        end
        local breathe=1+math.sin(now*(5+S.heat*14))*.05
        glow.Size=U((190+S.heat*210)*breathe,(190+S.heat*210)*breathe)
        glow.BackgroundColor3=tone
        glow.BackgroundTransparency=.82-S.heat*.42

        if not S.reveal then
            local drop=ease(clamp(t/.42))
            local squash=t<.42 and 0 or math.sin(clamp((t-.42)/.2)*math.pi)*.1
            local rattle=math.sin(now*62)*S.shake*.17+math.sin(now*9)*S.heat*.03
            local pose=cf(0,(1-drop)*6-squash,0)*rot(math.sin(now*51)*S.shake*.06,math.sin(now*1.1)*.16,rattle)
            local split=S.burst and clamp((now-S.burst)/.32) or 0
            for _,group in {parts,cracks} do
                for _,s in group do
                    local gap=s.dir*S.crack*.09
                    s.obj.CFrame=pose*cf(s.fly*ease(split)*2.2)*cf(0,gap,0)*rot(split*s.spin,0,split*s.spin)*s.base
                end
            end
        else
            local r=clamp((now-S.reveal)/.5)
            local spring=1+2.7*(r-1)^3+1.7*(r-1)^2
            animal:PivotTo(cf(0,math.sin(now*3.2)*.09,0)*rot(0,(1-ease(r))*5.5+math.sin(now*1.3)*.28,0)*origin)
            local size=math.max(1,306*spring)
            portrait.Size=U(size,size) portrait.Position=U(330-size/2,190-size/2)
            if rainbow then heading.TextColor3=Color3.fromHSV(now*.7%1,.52,1) end
        end
        for i,p in pieces do
            local angle=i*2.4
            if S.reveal then
                local e=now-S.reveal
                local radius=(150+(i%9)*46)*ease(clamp(e/.7))
                p.Position=U(330+math.cos(angle)*radius,196+math.sin(angle)*radius*.8+math.max(0,e-.35)^2*210)
                p.BackgroundTransparency=clamp((e-1.1)/.8)
            else
                -- Energy is sucked into the egg while it charges up.
                local k=(now*(.35+S.heat*.9)+i/#pieces)%1
                local radius=(1-k)*(330+(i%5)*22)
                p.Position=U(330+math.cos(angle+k*1.6)*radius,196+math.sin(angle+k*1.6)*radius*.8)
                p.BackgroundTransparency=1-S.heat*math.sin(k*math.pi)*.85
            end
            p.Rotation=now*160+i*31
        end
    end
    local link=Run.RenderStepped:Connect(frame)
    layer.Destroying:Once(function() link:Disconnect() end)

    local function sequence()
        flash.BackgroundTransparency=1
        if not wait_(.42) then return end
        Sfx.play("thud",.8,.7) S.kick=.7
        if not wait_(.45) then return end
        -- Three rattles, each one opens more of the crack.
        for i=1,3 do
            heading.Text=({"CRACK...","CRACK! CRACK!","IT'S HATCHING!"})[i]
            for j=1,i+1 do
                Sfx.play("crack",.72+i*.12+j*.06,.75)
                S.shake=.75+i*.12 S.kick=.18+i*.12
                for k=1,math.floor(SEG*((i-1)+j/(i+1))/3+.5) do cracks[k].obj.Transparency=0 end
                S.crack=((i-1)+j/(i+1))/3
                if not wait_(.17) then return end
            end
            S.heat=i*.13
            ring(D.color("FFF3B0"),260+i*70)
            if not wait_(.42-i*.06) then return end
        end
        -- Odds, one glyph at a time.
        heading.Text="THE ODDS ARE..."
        Sfx.play("ping",.7,.5)
        local number=odds:match("1 in (.+)$")
        if not number then return end
        glyph("1 in",Color3.new(1,1,1),50,1) glyph(" ",Color3.new(),50,2)
        if not wait_(.62) then return end
        local digits=select(2,number:gsub("%d",""))
        local seen,order=0,3
        for char in number:gmatch(".") do
            order+=1
            if char:match("%d") then
                seen+=1
                local last=seen==digits
                if last and digits>1 then
                    -- Hold the breath before the last digit.
                    S.shake=1
                    if not wait_(.55) then return end
                end
                local hot=D.color(HEAT[math.min(seen,#HEAT)])
                S.color=hot
                glyph(char,hot,64,order,true)
                if not wait_(.15) then return end
                Sfx.play("bass",.75+seen*.13,.55) Sfx.play("crack",.8+seen*.1,.6)
                S.kick=math.min(1.4,.45+seen*.16) S.shake=math.min(1.2,.5+seen*.12)
                S.heat=math.min(1,.4+seen*.12)
                pop(math.min(.4,.1+seen*.05)) ring(hot,300+seen*60)
                if not wait_(math.max(.2,.36-seen*.02)) then return end
            else
                glyph(char,Color3.new(1,1,1),58,order)
                if char=="." then Sfx.play("tick",1,.4) if not wait_(.12) then return end end
            end
        end
        wait_(.35)
    end
    sequence()
    if not layer.Parent then return end

    -- Shell bursts, then the pet.
    S.heat,S.shake,S.crack=1,1.2,1
    for _,c in cracks do c.obj.Transparency=0 end
    S.burst=os.clock()
    Sfx.play("pop",.85,.5) Sfx.chime(nil,.3,1.05)
    flash.BackgroundTransparency=1
    tween(flash,.2,{BackgroundTransparency=0},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
    task.wait(.24)
    egg.Visible=false portrait.Visible=true
    S.reveal,S.color,S.kick,S.heat=os.clock(),accent,1.4,.85
    tween(flash,.55,{BackgroundTransparency=1})
    ring(accent,900) task.delay(.12,ring,Color3.new(1,1,1),700) task.delay(.24,ring,accent,1100)
    Sfx.play("win",1,.38)
    heading.Text=name heading.TextColor3=accent
    rarity.Text=(pet.Mutation and pet.Mutation:upper().."  •  " or "")..pet.Rarity:upper()
    for _,g in line:GetChildren() do if g:IsA("GuiObject") then g:Destroy() end end
    local final=glyph(odds,rainbow and D.color("FF9BF3") or gold,58,1)
    if final then final.Size=U(620,90) end
    S.skip=false
    local stop=os.clock()+2.6
    while os.clock()<stop and not S.skip and layer.Parent do Run.Heartbeat:Wait() end
end

return function(root,pet,name,odds)
    if not D.Motion then return end
    local layer=D.box(root,"HatchShow",0,0,0,0,45,"TextButton")
    local ok,err=pcall(run,layer,pet,name,odds)
    layer:Destroy()
    if not ok then warn("HatchShow",err) end
end

