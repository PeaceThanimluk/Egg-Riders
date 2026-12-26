-- Settings for this client. Build once so a snapshot cannot interrupt a drag.
local D = require(script.Parent.Parent:WaitForChild("Stud"):WaitForChild("Draw"))
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local U = UDim2.fromOffset
local Panel = {}
local function solid(parent, name, x,y,w,h,color,z,radius,stroke)
    local f=D.box(parent,name,x,y,w,h,z)
    f.BackgroundColor3=D.color(color)
    f.BackgroundTransparency=0
    if radius then Instance.new("UICorner",f).CornerRadius=UDim.new(0,radius) end
    if stroke then
        local line=Instance.new("UIStroke",f)
        line.Color=D.color("10111D")
        line.Thickness=stroke
    end
    return f
end
local function fade(f,a,b)
    local gradient=Instance.new("UIGradient",f)
    gradient.Color=ColorSequence.new(D.color(a),D.color(b))
    gradient.Rotation=90
end
local function title(parent,name,value,x,y,w,h)
    local t=D.text(parent,name,value,x,y,w,h,"FFFFFF",true)
    t.KitStroke.Thickness=math.clamp(h*.085,1.8,3.4)
    return t
end

function Panel.new(root, close, audio, world)
    local win=D.tile(root,"SettingsWindow",0,0,586,530,"30364C",12)
    win.AnchorPoint=Vector2.new(.5,.5)
    win.Position=UDim2.fromScale(.5,.5)
    win.Active=true
    win.Visible=false
    local scale=Instance.new("UIScale",win)
    local head=D.tile(win,"Heading",0,0,586,73,"A8C4E7",3)
    local gradient=head.Face:FindFirstChildOfClass("UIGradient")
    if gradient then
        gradient.Rotation=32
        local function stop(t,c) return ColorSequenceKeypoint.new(t,D.color(c)) end
        gradient.Color=ColorSequence.new({
            stop(0,"FFFFFF"),stop(.27,"D9E4F7"),stop(.47,"91AFD7"),stop(.49,"AFC8EB"),
            stop(.58,"91ACD2"),stop(.582,"6989BD"),stop(.61,"6989BD"),
            stop(.612,"B4C9EC"),stop(.82,"D1DEF1"),stop(1,"FFFFFF")
        })
    end
    title(head,"Title","Settings",13,6,400,51)
    D.button(head,"Close","X",522,5,55,54,"red",close)
    local list=D.box(win,"Options",11,76,564,442,4)
    local count=0
    local function row(key)
        local f=D.tile(list,key,6,5+count*88,552,80,"405273",2)
        local g=f.Face:FindFirstChildOfClass("UIGradient")
        if g then g.Color=ColorSequence.new(D.color("465979"),D.color("303C54")) end
        count+=1
        return f
    end

    local drag=nil
    local api={window=win, scale=scale, sliders={}, switches={}}
    local function slider(name,description,value,onChange)
        local f=row(name)
        title(f,"Label",name,12,7,232,37)
        title(f,"Subtitle",description,13,43,228,21)
        local hit=D.box(f,"Slider",248,6,295,62,5,"TextButton")
        hit.Active=true
        local track=solid(hit,"Rail",3,19,289,24,"1A2535",2,4,3)
        local fill=solid(track,"Fill",0,0,289,24,"FFF08A",2,4)
        local knob=solid(track,"Handle",0,-2,27,28,"FFFFFF",4,4,3)
        fade(knob,"FFFDE5","FFE20C")
        local readout=D.text(f,"Percent","",178,13,57,25,"FFEB68")
        local function set(fraction)
            value=math.clamp(math.round(fraction*100),0,100)/100
            fill.Size=UDim2.fromScale(value,1)
            knob.Position=UDim2.new(value,-27*value,0,-2)
            readout.Text=tostring(math.round(value*100)).."%"
            onChange(value)
        end
        local function fromX(x)
            local width=track.AbsoluteSize.X
            if width<=0 then return end
            local half=knob.AbsoluteSize.X*.5
            set((x-track.AbsolutePosition.X-half)/math.max(1,width-2*half))
        end
        hit.InputBegan:Connect(function(input)
            if drag or (input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch) then return end
            drag={source=input,update=fromX}
            fromX(input.Position.X)
        end)
        hit.InputBegan:Connect(function(input)
            if input.KeyCode==Enum.KeyCode.DPadRight then set(value+.05)
            elseif input.KeyCode==Enum.KeyCode.DPadLeft then set(value-.05) end
        end)
        api.sliders[name]=set
        set(value)
    end
    local function stopDrag()
        drag=nil
    end
    local changed=Input.InputChanged:Connect(function(input)
        if not drag then return end
        if input==drag.source or (drag.source.UserInputType==Enum.UserInputType.MouseButton1
            and input.UserInputType==Enum.UserInputType.MouseMovement) then
            drag.update(input.Position.X)
        end
    end)
    local ended=Input.InputEnded:Connect(function(input)
        if drag and (input==drag.source or (input.UserInputType==Enum.UserInputType.MouseButton1
            and drag.source.UserInputType==Enum.UserInputType.MouseButton1)) then stopDrag() end
    end)
    local focus=Input.WindowFocusReleased:Connect(stopDrag)
    win:GetPropertyChangedSignal("Visible"):Connect(function()
        stopDrag()
    end)
    win.Destroying:Connect(function()
        changed:Disconnect() ended:Disconnect() focus:Disconnect()
    end)
    local function switch(key,label,enabled,apply)
        local f=row(key)
        title(f,"Label",label,12,19,347,36)
        local hit=D.box(f,"Switch",361,4,187,66,5,"TextButton")
        local state=D.text(hit,"Value","",2,17,61,31)
        local track=solid(hit,"Track",75,10,101,46,"1C2838",3,6,4)
        local thumb=solid(track,"Handle",5,5,46,36,"FFFFFF",4,4,2)
        fade(thumb,"D7FF00","36F600")
        local g=thumb:FindFirstChildOfClass("UIGradient")
        local function paint(animate)
            state.Text=enabled and "ON" or "OFF"
            g.Color=enabled and ColorSequence.new(D.color("D7FF00"),D.color("32FA00"))
                or ColorSequence.new(D.color("FF8D6E"),D.color("F92B3D"))
            local pos=U(enabled and 50 or 5,5)
            if animate and D.Motion then
                Tween:Create(thumb,TweenInfo.new(.12,Enum.EasingStyle.Quad),{Position=pos}):Play()
            else thumb.Position=pos end
        end
        local function toggle()
            enabled=not enabled
            apply(enabled)
            paint(true)
        end
        api.switches[key]=toggle
        hit.Activated:Connect(toggle)
        paint(false)
    end
    slider("Music","Background Music!",audio.MusicVolume,audio.setMusicVolume)
    slider("SFX","Sound Effects!",audio.EffectsVolume,audio.setEffectsVolume)
    for _,opt in {{"OtherPets","View Other's Pets"},{"OwnPets","View Your Pets"},{"OtherEggs","View Other's Eggs"}} do
        local key=opt[1]
        switch(key,opt[2],true,function(on) world.SetLayerVisible(key,on) end)
    end
    return api
end
return Panel
