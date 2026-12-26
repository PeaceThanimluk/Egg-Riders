--!strict
-- A shallow wooden bowl with staggered courses and loose split twigs.
-- All coordinates are relative to ground level at the egg site.
local Nest = {}
local V = Vector3.new
local frame = CFrame.new
local turn = CFrame.Angles
local tau = 2 * math.pi
local palette = {
    Color3.fromHex("803219"), Color3.fromHex("A4431F"), Color3.fromHex("BC5426"),
    Color3.fromHex("D7672F"), Color3.fromHex("E48142"), Color3.fromHex("F39A52"),
}

function Nest.build(stage: number): Model
    local rng = Random.new(6173 + stage * 97)
    local model = Instance.new("Model")
    model.Name = string.format("FieldNest_%02d", stage)
    local function stick(name: string, cf: CFrame, size: Vector3, shade: number)
        local part = Instance.new("Part")
        part.Name = name
        part.Size = size
        part.CFrame = cf
        part.Color = palette[shade]
        part.Material = Enum.Material.Wood
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = name ~= "Straw"
        part.Parent = model
    end
    -- Chords fill the floor, with a second layer of split wood laid across it.
    for i = -6,6 do
        local z = i * .52
        local span = 2 * math.sqrt(3.55^2 - z*z)
        stick("Bed",frame(0,.145,z),V(span,.30,.56),rng:NextInteger(1,3))
    end
    for i = -7,7 do
        local z = i*.42
        local span = 2 * math.sqrt(3.22^2-z*z)
        stick("Lining", turn(0,.7,0) * frame(0,.327,z) * turn(0,rng:NextNumber(-.045,.045),0),
            V(span,.155,.475),rng:NextInteger(3,5))
    end
    -- Overlap the ends of every course, offsetting seams and lifting the outer lip.
    for layer = 0,3 do
        local radius = 3.03 + layer*.23
        for i = 1,16 do
            local a = tau*(i + layer*.47)/16
            local y = .28 + layer*.35 + math.sin(3*a+.6)*.085
            local arched = turn(0,a,0) * frame(0,y,radius+rng:NextNumber(-.07,.07))
            local twist = turn(-.19,rng:NextNumber(-.105,.105),rng:NextNumber(-.105,.105))
            stick("WovenRim",arched*twist,V(rng:NextNumber(1.88,2.44),.44,.65),
                rng:NextInteger(2,if layer==3 then 5 else 4))
        end
    end
    -- Uneven bark strips tucked into the outside, with short forked ends.
    for i=1,27 do
        local a=tau*i/27 + rng:NextNumber(-.045,.045)
        local y=rng:NextNumber(.40,1.26)
        local stem=turn(0,a,0)*frame(0,y,3.37+.51*y)
            *turn(0,rng:NextNumber(-.30,.30),rng:NextNumber(-.21,.21))
        local length=rng:NextNumber(1.6,2.85)
        stick("Twig",stem,V(length,.20,.25),rng:NextInteger(2,5))
        if i%3==0 then
            stick("Fork",stem*frame(length*.28,.06,.13)*turn(0,-.46,.15),
                V(1.04,.135,.165),rng:NextInteger(3,5))
        end
    end
    for i=1,21 do
        local a=tau*i/21
        local cf=turn(0,a,0)*frame(0,.457,rng:NextNumber(1.45,2.62))
        stick("Straw",cf*turn(0,rng:NextNumber(-.6,.6),.065),
            V(rng:NextNumber(.52,1.28),.09,.12),rng:NextInteger(3,6))
    end
    model.WorldPivot = CFrame.identity
    return model
end
return table.freeze(Nest)
