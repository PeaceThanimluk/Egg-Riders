-- One reusable jaw per mounted rig. Sparks and fang arcs are allocated on first use.
local Bite = {}
local cf,rot,V = CFrame.new,CFrame.Angles,Vector3.new
local function part(parent,name,size,color,neon)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
    p.Size=size p.Color=Color3.fromHex(color)
    p.Material=neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
    p.Transparency=1 p.Parent=parent
    return p
end

local function build(rig)
    local head=rig.model:FindFirstChild("head") or rig.model:FindFirstChild("Snout")
    if not head then return end
    local mesh=head:IsA("MeshPart")
    local s=mesh and head.Size.Z/1.71 or rig.scale
    local folder=Instance.new("Folder")
    folder.Name="BiteFX" folder.Parent=rig.model
    local a={head=head, folder=folder, scale=s, sparks={}, arcs={}, teeth={},
        hinge=mesh and cf(0,-.59*s,-.29*s) or cf(0,-.25*s,.24*s)}
    a.jaw=part(folder,"Jaw",V(.67,.18,.72)*s,"FFE2B0")
    a.tongue=part(folder,"Tongue",V(.53,.08,.61)*s,"E54961")
    for i=1,4 do a.teeth[i]=part(folder,"Fang",V(.105,.18,.115)*s,"FFFBE6") end
    for i=1,10 do
        a.sparks[i]=part(folder,"Impact",V(.075,.075,.46)*s,i%2==0 and "FFC72E" or "FFFAAB",true)
    end
    for i=1,2 do
        local arc=part(folder,"Snap",V(.12,.085,.84)*s,"FFF4CB",true)
        arc.Shape=Enum.PartType.Ball
        a.arcs[i]=arc
    end
    return a
end

function Bite.update(state,now)
    local phase=state.bitePhase
    if not phase or phase<-.32 or phase>.28 then
        if state.showing then
            for _,p in state.mouth.folder:GetChildren() do p.Transparency=1 end
            state.showing=false
        end
        return
    end
    if not state.mouth then state.mouth=build(state.rig) end
    local a=state.mouth
    if not a then return end
    state.showing=true
    local s=a.scale
    local pivot=a.head.CFrame*a.hinge
    local open=math.clamp(math.min((phase+.32)/.15,-phase/.085),0,1)
    local jaw=pivot*rot(-open*1.0,0,0)
    local hidden=1-math.clamp(open*4,0,1)
    a.jaw.CFrame=jaw*cf(0,-.12*s,-.32*s)
    a.tongue.CFrame=jaw*cf(0,-.025*s,-.32*s)
    a.jaw.Transparency=hidden a.tongue.Transparency=hidden
    for i,tooth in a.teeth do
        local top=i<3
        tooth.CFrame=(top and pivot or jaw)*cf((i%2==0 and .235 or -.235)*s,(top and -.08 or .06)*s,-.55*s)
        tooth.Transparency=hidden
    end
    if phase<=0 then
        a.contact=nil
    elseif not a.contact or now-(a.contactAt or 0)>.45 then
        a.contact=pivot*cf(0,0,-.86*s)
        a.contactAt=now
    end
    local anchor=a.contact or pivot*cf(0,0,-.86*s)
    local t=math.clamp(phase/.28,0,1)
    for i,ray in a.sparks do
        ray.Transparency=phase<0 and 1 or t*t
        if phase>=0 then
            local angle=math.pi*2*i/#a.sparks
            local dir=V(math.cos(angle),math.sin(angle),.58*math.cos(3*angle)).Unit
            local point=anchor:PointToWorldSpace(dir*(.18+1.24*(1-(1-t)^2))*s)
            ray.CFrame=CFrame.lookAt(point,point+anchor:VectorToWorldSpace(dir))
        end
    end
    for i,arc in a.arcs do
        local sign=i==1 and 1 or -1
        arc.Transparency=math.clamp(math.abs(phase+.036)/.14,0,1)
        arc.CFrame=anchor*cf(0,sign*open*.65*s,-.08*s)*rot(-sign*.7*open,0,0)
    end
end
return Bite
