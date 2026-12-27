-- Pose the visual skeleton after the Animator, leaving the Humanoid free to run.
local Pose = {}
local ModelFactory = require(script.Parent:WaitForChild("ModelFactory"))
local cf, rot = CFrame.new, CFrame.Angles
local function groundHeight(hum, root, char)
    local leg = char:FindFirstChild("Left Leg")
    return hum.HipHeight + root.Size.Y/2 + (leg and leg.Size.Y or 0)
end

function Pose.attach(rig)
    local torso = rig.model:FindFirstChild("body") or rig.model:FindFirstChild("Torso")
    local width = torso and torso.Size.X or 1.5
    local back = torso and torso.Size.Y/2 or .8
    for _, piece in rig.bodyParts do
        if piece.part == torso then back += piece.localCF.Y end
    end
    -- The mesh includes the neck. The actual back sits below its bounding box.
    local mesh = rig.model:FindFirstChild("body")
    if mesh then back -= .39 end
    local z = mesh and .58 or .16
    local function pad(name,y,w,length,color)
        local part = Instance.new("Part")
        part.Name = name
        part.Size = Vector3.new(w,.16,length)
        part.Color = Color3.fromHex(color)
        part.Material = Enum.Material.SmoothPlastic
        part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery = true,false,false,false
        part.Parent = rig.model
        table.insert(rig.bodyParts,{part=part,localCF=cf(0,y,z)})
    end
    pad("SaddleTrim",back-.04,width+.16,1.43,"ECA345")
    pad("Saddle",back+.075,width+.06,1.28,"67362A")
    return {rig=rig, seatZ=z, seatY=back+.17, width=width, joints={}}
end

function Pose.release(state)
    for _,j in state.joints do
        if j.Parent then j.Transform = CFrame.identity end
    end
    state.joints = {}
    state.char = nil
end

local function jointsFor(state,char)
    if state.char ~= char or not state.joints.Root or not state.joints.Root.Parent
        or not state.joints.RightHip then
        Pose.release(state)
        state.char = char
        for _,j in char:GetDescendants() do
            if j:IsA("AnimationConstraint") or j:IsA("Motor6D") then
                local name = j.Name:gsub(" ","")
                if name == "RootJoint" then name = "Root" end
                if name == "Root" or name == "Waist" or name == "Neck" or name:match("Hip$")
                    or name:match("Knee$") or name:match("Ankle$") or name:match("Elbow$")
                    or name:match("Shoulder$") or name:match("Wrist$") then
                    state.joints[name] = j
                end
            end
        end
    end
    return state.joints
end

-- Both hands up under a carried pet. The Humanoid keeps walking underneath.
function Pose.carry(state,char,t)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local joints = jointsFor(state,char)
    local r6 = hum.RigType==Enum.HumanoidRigType.R6
    local function set(name,value)
        local j = joints[name]
        if not j then return end
        if r6 and j:IsA("Motor6D") then
            value = j.C0.Rotation:Inverse()*value*j.C0.Rotation
        end
        j.Transform = value
    end
    local sway = math.sin(t*7)*.05
    for _,side in {"Left","Right"} do
        local sign = side=="Left" and -1 or 1
        set(side.."Shoulder",rot(2.95+sway,0,sign*.12))
        set(side.."Elbow",rot(.12,0,0))
        set(side.."Wrist",rot(-.5,0,0))
    end
end

function Pose.sample(state,char,root,session,t,now)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local joints = jointsFor(state,char)
    local height = groundHeight(hum,root,char)
    local v = root.AssemblyLinearVelocity
    local speed = session and 0 or Vector3.new(v.X,0,v.Z).Magnitude
    local phase = session and math.max(0,(now-session.Started)/session.Interval) or 0
    local wind, strike = 0,0
    if session then
        local u = phase%1
        wind = math.max(0,1-math.abs(u-.68)/.29)^2
        if phase>.5 then strike = math.max(0,1-math.min(u/.35,(1-u)/.24))^1.4 end
    end
    state.bitePhase = nil
    state.aim = nil
    if session then
        if phase>.5 then state.bitePhase = (phase-math.floor(phase+.5))*session.Interval end
    elseif state.biteAt then
        local elapsed = now-state.biteAt
        if elapsed>=0 and elapsed<.57 then
            local d=elapsed-.265
            state.bitePhase=d
            wind=math.clamp(1-math.abs(d+.14)/.13,0,1)
            strike=math.clamp(1-math.abs(d)/.18,0,1)
            if state.target then
                local diff=(state.target-root.Position)*Vector3.new(1,0,1)
                if diff.Magnitude>.05 then
                    local face=CFrame.lookAt(Vector3.zero,diff)
                    state.aim=root.CFrame.Rotation:Lerp(face,math.clamp(math.min(elapsed,.57-elapsed)/.11,0,1))
                end
            end
        end
    end
    local advance = strike*1.06-wind*.32
    local lean = wind*.14-strike*.11
    local rig = state.rig
    state.speed, state.strike, state.wind = speed, strike, wind
    state.offset = cf(0,rig.baseHipHeight-height+wind*.13+strike*.07,-state.seatZ-advance)*rot(lean,0,0)
    local bob = ModelFactory.SampleFlightLift(rig, t, speed)
    local seat = (state.offset * cf(0,state.seatY+(rig.seatLift or 0)+bob,state.seatZ)).Position
    local r6 = hum.RigType==Enum.HumanoidRigType.R6
    local function set(name,value)
        local j = joints[name]
        if not j then return end
        if r6 and j:IsA("Motor6D") then
            value = j.C0.Rotation:Inverse()*value*j.C0.Rotation
        end
        j.Transform = value
    end
    local joint = joints.Root
    if not joint then return end
    local base = joint:IsA("Motor6D") and joint.C0 or joint.Attachment0 and joint.Attachment0.CFrame
    if not base then return end
    local lift = r6 and 1 or .14
    -- Keep the rider on the same heading even with camera-relative controls.
    local aim = state.aim and root.CFrame.Rotation:Inverse()*state.aim or CFrame.identity
    if session then
        aim = root.CFrame.Rotation:Inverse()*CFrame.lookAt(session.Spot,session.Target).Rotation
    end
    set("Root",aim*cf(0,seat.Y+lift-base.Y,seat.Z+.08)*rot(lean-.05,0,0))
    set("Waist",rot(-.09-.21*strike+.09*wind,0,0))
    set("Neck",rot(.1+.14*strike,0,0))
    for _,side in {"Left","Right"} do
        local sign = side=="Left" and -1 or 1
        local spread = math.max(.08,state.width*.47-.50)
        set(side.."Hip",cf(sign*spread,0,0)*rot(r6 and .88 or 1.22,0,sign*.54))
        set(side.."Knee",rot(-1.34,0,0))
        set(side.."Ankle",rot(.13,0,0))
        set(side.."Shoulder",rot(.47+strike*.23,sign*.15,sign*.07))
        set(side.."Elbow",rot(.60,0,0))
        set(side.."Wrist",CFrame.identity)
    end
    return math.floor(phase)
end
return Pose
