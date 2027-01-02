-- Egg Riders | Stud UI drawing helpers, client only
local K = require(script.Parent:WaitForChild("KitUI"))
local Models = require(script.Parent.Parent.Parent:WaitForChild("Models"):WaitForChild("ModelFactory"))
local EggModel = require(script.Parent.Parent.Parent:WaitForChild("Models"):WaitForChild("Eggs"):WaitForChild("EggModel"))
local Symbols=require(script.Parent:WaitForChild("Symbols"))
local D={Motion=true}
local U,A=UDim2.fromOffset,Vector2.new
local skin=K.use("Stud",{texture={image=false}})
local ink = skin.color.ink
D.colors={blue="168DFF",teal="10C49D",purple="9752F9",gold="FFA914",red="FF3849",green="5DD927",dark="253351",navy="354765",white="FFFFFF",ice="9AEDFF"}
function D.color(c)
    return Color3.fromHex(D.colors[c] or c)
end
function D.box(parent,name,x,y,w,h,z,kind)
    local f=K.make(kind or "Frame",{Parent=parent,Name=name,Size=U(w,h),Position=U(x,y),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z or 2})
    if f:IsA("TextButton") then f.Text="" f.AutoButtonColor=false end
    return f
end
function D.tile(parent,n,x,y,w,h,c,z,click)
    local f=D.box(parent,n,x,y,w,h,z,click and "TextButton" or "Frame")
    K.block(f,D.color(c),9,3)
    f.Face.ZIndex=1
    Symbols.studs(f.Face)
    if click then
        local s=K.make("UIScale",{Parent=f})
        local function tween(v) if D.Motion then K.tween(s,.09,{Scale=v}) end end
        f.MouseEnter:Connect(function() tween(1.035) end)
        f.MouseLeave:Connect(function() K.tween(s,.08,{Scale=1}) end)
        f.MouseButton1Down:Connect(function() tween(.96) end)
        f.MouseButton1Up:Connect(function() K.tween(s,.08,{Scale=1}) end)
        f.Activated:Connect(function() s.Scale=1 click() end)
    end
    return f
end
function D.text(parent,n,value,x,y,w,h,c,left)
    local f=K.label(parent,value,U(w,h),"head",D.color(c or "white"))
    f.Name=n f.Position=U(x,y) f.ZIndex=6 f.RichText=false f.TextScaled=true
    f.KitStroke.Thickness=h<21 and 1.6 or 2.1
    if left then f.TextXAlignment=Enum.TextXAlignment.Left end
    return f
end
function D.button(parent,n,value,x,y,w,h,c,cb)
    local b=D.tile(parent,n,x,y,w,h,c,4,cb)
    local label=D.text(b,"Caption",value,7,5,w-14,h-14)
    return b,label
end
local SHEET_1 = "rbxassetid://94210815996375" -- 4x4 (256x256 cells)
local SHEET_2 = "rbxassetid://70596052456852" -- 2x2 (512x512 cells): meat, house, paw, egg

local ICON_MAP = {
    -- Sheet 2 (Custom Egg Riders button icons)
    meat = { sheet = SHEET_2, cell = 512, pos = Vector2.new(0, 0) },
    food = { sheet = SHEET_2, cell = 512, pos = Vector2.new(0, 0) },
    house = { sheet = SHEET_2, cell = 512, pos = Vector2.new(1, 0) },
    home = { sheet = SHEET_2, cell = 512, pos = Vector2.new(1, 0) },
    paw = { sheet = SHEET_2, cell = 512, pos = Vector2.new(0, 1) },
    pets = { sheet = SHEET_2, cell = 512, pos = Vector2.new(0, 1) },
    eggIcon = { sheet = SHEET_2, cell = 512, pos = Vector2.new(1, 1) },

    -- Sheet 1 (General 3D Simulator icons)
    basket = { sheet = SHEET_1, cell = 256, pos = Vector2.new(0, 0) },
    shop = { sheet = SHEET_1, cell = 256, pos = Vector2.new(0, 0) },
    gift = { sheet = SHEET_1, cell = 256, pos = Vector2.new(1, 0) },
    calendar = { sheet = SHEET_1, cell = 256, pos = Vector2.new(2, 0) },
    check = { sheet = SHEET_1, cell = 256, pos = Vector2.new(3, 0) },
    wheel = { sheet = SHEET_1, cell = 256, pos = Vector2.new(0, 1) },
    timer = { sheet = SHEET_1, cell = 256, pos = Vector2.new(1, 1) },
    potion = { sheet = SHEET_1, cell = 256, pos = Vector2.new(2, 1) },
    sneaker = { sheet = SHEET_1, cell = 256, pos = Vector2.new(3, 1) },
    speed = { sheet = SHEET_1, cell = 256, pos = Vector2.new(3, 1) },
    cash = { sheet = SHEET_1, cell = 256, pos = Vector2.new(0, 2) },
    coins = { sheet = SHEET_1, cell = 256, pos = Vector2.new(0, 2) },
    key = { sheet = SHEET_1, cell = 256, pos = Vector2.new(1, 2) },
    chest = { sheet = SHEET_1, cell = 256, pos = Vector2.new(2, 2) },
    torch = { sheet = SHEET_1, cell = 256, pos = Vector2.new(3, 2) },
    attack = { sheet = SHEET_1, cell = 256, pos = Vector2.new(3, 2) },
    crystal = { sheet = SHEET_1, cell = 256, pos = Vector2.new(0, 3) },
    orb = { sheet = SHEET_1, cell = 256, pos = Vector2.new(0, 3) },
    gear = { sheet = SHEET_1, cell = 256, pos = Vector2.new(1, 3) },
    settings = { sheet = SHEET_1, cell = 256, pos = Vector2.new(1, 3) },
    bill = { sheet = SHEET_1, cell = 256, pos = Vector2.new(2, 3) },
    trophy = { sheet = SHEET_1, cell = 256, pos = Vector2.new(3, 3) },
    train = { sheet = SHEET_1, cell = 256, pos = Vector2.new(3, 3) },
}

function D.image(parent,key,x,y,size,z)
    local entry = ICON_MAP[key]
    if entry then
        local img = K.make("ImageLabel", {
            Parent = parent,
            Name = key,
            Size = U(size, size),
            Position = U(x, y),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = z or 4,
            Image = entry.sheet,
            ImageRectSize = Vector2.new(entry.cell, entry.cell),
            ImageRectOffset = Vector2.new(entry.pos.X * entry.cell, entry.pos.Y * entry.cell),
            ScaleType = Enum.ScaleType.Fit,
        })
        return img
    end
    local f=D.box(parent,key,x,y,size,size,z or 4)
    Symbols.draw(f,key,size)
    return f
end
function D.icon(parent,key,x,y,size,burst,mutation)
    if burst then
        local n=size*1.19
        D.image(parent,"burst",x-(n-size)/2,y-(n-size)/2,n,2)
        
    end
    local eggType=key:match("^Egg:(.+)$")
    local eggMeta=eggType and EggModel.EGG_META[eggType]
    local eggStage=key=="Egg" and 1 or key=="Egg2" and 2 or (eggMeta and eggMeta.stage) or (eggType and 1)
    if not eggStage and not key:match("^Pet:") then return D.image(parent,key,x,y,size,4) end
    local view=D.box(parent,"Portrait",x,y,size,size,4,"ViewportFrame")
    view.Ambient=Color3.fromRGB(202,203,222)
    view.LightColor=Color3.fromRGB(255,245,205)
    view.LightDirection=Vector3.new(-1,-2,1)
    local model
    if eggStage then
        model=EggModel.Build("Shell",1,eggStage,eggType)
    else
        local rig=Models.BuildAnimalRig("Pet",key:sub(5))
        Models.Mutate(rig,mutation)
        Models.AnimateRig(rig,CFrame.new(),0,0,0)
        model=rig.model
    end
    model.Parent=view
    local cf,sz=model:GetBoundingBox()
    local camera=Instance.new("Camera")
    camera.FieldOfView=34
    local delta=Vector3.new(-.68,.32,-1).Unit*math.max(sz.X,sz.Y,sz.Z)*1.88
    camera.CFrame=CFrame.lookAt(cf.Position+delta,cf.Position)
    camera.Parent=view view.CurrentCamera=camera
    return view
end
function D.bar(parent,name,x,y,w,h,c,animate)
    local bg=D.box(parent,name,x,y,w,h,4)
    bg.BackgroundColor3=ink bg.BackgroundTransparency=0
    K.make("UICorner",{CornerRadius=UDim.new(0,6),Parent=bg})
    local fill=D.box(bg,"Fill",2,2,w-4,h-4,2)
    fill.BackgroundTransparency=0 fill.BackgroundColor3=D.color(c)
    K.make("UICorner",{CornerRadius=UDim.new(0,4),Parent=fill})
    local t=D.text(bg,"Value","",3,-1,w-6,h+1)
    local last,previousMax
    return function(value,max,caption)
        local f=math.clamp(value/math.max(max,1),0,1)
        if last~=f or previousMax~=max then
            local target=U((w-4)*f,h-4)
            if animate and D.Motion and last then
                if previousMax~=max and f<last then fill.Size=U(0,h-4) end
                K.tween(fill,.22,{Size=target})
            else fill.Size=target end
            last,previousMax=f,max
        end
        t.Text=caption
    end
end
return D
