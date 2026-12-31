-- Stud HUD | local vector artwork, no uploads or editable image permissions
local Symbols={}
local U=UDim2.fromScale
local function layer(parent,name,x,y,w,h,z,turn)
    local f=Instance.new("Frame")
    f.Name=name
    f.Size=U(w/100,h/100)
    f.Position=U(x/100,y/100)
    f.AnchorPoint=Vector2.new(.5,.5)
    f.BorderSizePixel=0
    f.BackgroundTransparency=1
    f.Rotation=turn or 0
    f.ZIndex=z or 2
    f.Parent=parent
    return f
end
local function edge(f,width,color)
    local stroke=Instance.new("UIStroke")
    stroke.Color=Color3.fromHex(color or "211733")
    stroke.Thickness=width
    stroke.Parent=f
end
local function round(f,r)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(r,0)
    c.Parent=f
end
local function shine(f,a,b)
    local g=Instance.new("UIGradient")
    g.Color=ColorSequence.new(Color3.fromHex(a),Color3.fromHex(b))
    g.Rotation=90 g.Parent=f
end
function Symbols.draw(frame,key,size)
    local factor=math.clamp(size/55,.82,2.5)
    local function shape(p,x,y,w,h,c,d,r,rot,outline,z)
        local f=layer(p,"Detail",x,y,w,h,z,rot)
        f.BackgroundColor3=d and Color3.new(1,1,1) or Color3.fromHex(c)
        f.BackgroundTransparency=0
        if d then shine(f,c,d) end
        if r then round(f,r) end
        if outline then edge(f,outline*factor) end
        return f
    end
    if key=="burst" then
        for i=1,8 do
            local ray=shape(frame,50,50,9,93,"FFFFFF",nil,.45,i*22.5)
            ray.BackgroundTransparency=.81
        end
    elseif key=="cash" then
        local coin=layer(frame,"Gold",50,50,100,100,3,-12)
        shape(coin,50,53,73,76,"FFDB20","E87904",.5,0,2.8)
        shape(coin,50,48,73,73,"FFFF89","FFA600",.5,0,2.3)
        shape(coin,50,48,56,56,"E77800","FFCF12",.5)
        local sign=Instance.new("TextLabel")
        sign.BackgroundTransparency=1 sign.Size=U(.55,.55) sign.Position=U(.225,.19)
        sign.Text="$" sign.TextColor3=Color3.fromHex("FFF48C")
        sign.Font=Enum.Font.FredokaOne sign.TextScaled=true sign.ZIndex=4 sign.Parent=coin
        edge(sign,1.4,"A33D00")
        shape(coin,28,26,16,6,"FFFFFF",nil,.5,-35,nil,5)
    elseif key=="basket" then
        local food=layer(frame,"Drumstick",50,50,100,100,3,40)
        shape(food,50,69,17,38,"FEF6DC","FFE499",.5,0,2)
        for _,x in {42,58} do shape(food,x,85,21,20,"FFFFFF","FFE3AD",.5,0,2.1) end
        shape(food,50,80,19,16,"FFF3D9",nil,.45)
        shape(food,50,36,65,57,"FFCE37","D43611",.5,0,2.6)
        shape(food,50,48,47,40,"FA881E","BE2413",.45)
        shape(food,36,25,20,9,"FFF687",nil,.5,-31)
        shape(food,63,42,8,9,"9C2819",nil,.5)
    elseif key=="chest" then
        local house=layer(frame,"Cottage",50,51,95,95,3,-5)
        shape(house,72,30,14,33,"FFDF8B","C46322",.14,0,2)
        shape(house,50,62,65,52,"FFF7BD","FFB336",.1,0,2.6)
        shape(house,50,46,41,41,"FFF2AC",nil,0,45)
        shape(house,50,70,24,36,"BE6025","6F3215",.15,0,1.9)
        shape(house,56,70,5,6,"FFED48",nil,.5)
        for _,s in {-1,1} do
            shape(house,50+s*19,32,59,16,"FF9260","EF233A",.3,s*37,2.5)
            shape(house,50+s*24,62,11,17,"B5FFFF","04B3F3",.14,0,1.4)
        end
        shape(house,50,33,13,13,"96FFFF","10BDFE",.5,0,1.7)
        shape(house,50,88,74,6,"ADFA29","44CB19",.5,0,1.7)
    elseif key=="sneaker" then
        local weight=layer(frame,"Dumbbell",50,50,99,99,2,-32)
        shape(weight,50,50,99,14,"FFFEFC","6488AD",.4,0,2.4)
        for _,s in {-1,1} do
            shape(weight,50+s*25,50,18,60,"718BC4","19284B",.2,0,2.5)
            shape(weight,50+s*38,50,12,42,"BDD2FD","324574",.2,0,2)
            shape(weight,50+s*25,28,10,5,"D2EFFF",nil,.5)
        end
    elseif key=="gear" then
        for i=1,4 do shape(frame,50,50,22,82,"CBDDF8",nil,.18,i*45,2) end
        shape(frame,50,50,60,60,"F6FFFF","8DAAD7",.5,0,2)
        shape(frame,50,50,25,25,"3B4863","6B7B99",.5,0,2)
    end
end
-- A single beveled gradient per stud. Keep large panels sparse.
local bevel=ColorSequence.new({
    ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
    ColorSequenceKeypoint.new(.18,Color3.new(1,1,1)),
    ColorSequenceKeypoint.new(.19,Color3.fromRGB(165,165,165)),
    ColorSequenceKeypoint.new(.8,Color3.fromRGB(150,150,150)),
    ColorSequenceKeypoint.new(.81,Color3.new(0,0,0)),
    ColorSequenceKeypoint.new(1,Color3.new(0,0,0)),
})
function Symbols.studs(face)
    local w,h=face.Parent.Size.X.Offset,face.Parent.Size.Y.Offset-5
    local pitch=math.max(18,math.sqrt(w*h/120))
    local cols,rows=math.max(1,math.floor(w/pitch)),math.max(1,math.floor(h/pitch))
    local side=math.floor(pitch*.57)
    local tile=Instance.new("Frame")
    tile.Name="Stud" tile.AnchorPoint=Vector2.new(.5,.5)
    tile.BackgroundColor3=Color3.new(1,1,1)
    tile.BackgroundTransparency=.84 tile.BorderSizePixel=0
    tile.Size=UDim2.fromOffset(side,side)
    local g=Instance.new("UIGradient")
    g.Color=bevel g.Rotation=90 g.Parent=tile
    for i=1,cols do for j=1,rows do
        local f=tile:Clone()
        f.Position=U((i-.5)/cols,(j-.5)/rows)
        f.Parent=face
    end end
    tile:Destroy()
end
return Symbols
