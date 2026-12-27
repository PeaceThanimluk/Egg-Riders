-- A beaten boss shudders while it cries out, then falls apart: its own blocks fly out, bounce, lie on the
-- ground for a while and fade. Purely visual and silent, the cry is played by WorldVisuals.
local Debris = {}
local V, cf = Vector3.new, CFrame.new
local GRAVITY, FADE = 78, 1
Debris.SHUDDER, Debris.LIE = .6, 4.2

local function dust(position, color, parent)
    local base = Instance.new("Part")
    base.Name, base.Size, base.CFrame, base.Transparency = "BossDust", V(6, 1, 6), cf(position), 1
    base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch = true, false, false, false
    base.Parent = parent
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxasset://textures/particles/smoke_main.dds"
    e.Color = ColorSequence.new(color)
    e.Size, e.Transparency = NumberSequence.new(3, 8), NumberSequence.new(.45, 1)
    e.Lifetime, e.Speed, e.Drag = NumberRange.new(.9, 1.7), NumberRange.new(5, 13), 3
    e.SpreadAngle, e.Rate = Vector2.new(75, 75), 0
    e.Parent = base
    e:Emit(22)
    task.delay(2, base.Destroy, base)
end

function Debris.start(rig)
    return { at = os.clock(), rig = rig, pieces = nil }
end

local function burst(d, ground, color, parent)
    local rig = d.rig
    local pieces, center = {}, rig.root.Position
    for _, p in rig.model:GetDescendants() do
        if p:IsA("BasePart") and p ~= rig.root and p.Transparency < 1 then
            local out = (p.Position - center) * V(1, 0, 1) + V(math.random() - .5, 0, math.random() - .5) * 3
            out = out.Magnitude > .1 and out.Unit or V(0, 0, 1)
            -- Big stones stay close, chips fly far.
            local light = math.clamp(2.2 / math.max(p.Size.X, p.Size.Y, p.Size.Z), .55, 1.5)
            table.insert(pieces, {
                part = p, pos = p.Position, rot = p.CFrame.Rotation, clear = p.Transparency,
                vel = out * (4 + math.random() * 7) * light + V(0, 12 + math.random() * 20 * light, 0),
                spin = V(math.random() - .5, math.random() - .5, math.random() - .5) * 15,
                gone = Debris.LIE - .9 + math.random() * .9, rest = nil,
            })
        elseif p:IsA("ParticleEmitter") or p:IsA("PointLight") then
            p.Enabled = false
        end
    end
    d.pieces, d.ground = pieces, ground
    dust(V(center.X, ground + 1.5, center.Z), color, parent)
end

-- Turn the block's most upright axis to exactly vertical, so it ends up lying flat.
local function settle(piece)
    local r, size = piece.rot, piece.part.Size
    local axis, height = r.RightVector, size.X
    if math.abs(r.UpVector.Y) > math.abs(axis.Y) then axis, height = r.UpVector, size.Y end
    if math.abs(r.LookVector.Y) > math.abs(axis.Y) then axis, height = r.LookVector, size.Z end
    local up = V(0, axis.Y >= 0 and 1 or -1, 0)
    local hinge = axis:Cross(up)
    piece.rest, piece.from = 0, r
    piece.flat = hinge.Magnitude > 1e-3 and CFrame.fromAxisAngle(hinge.Unit, math.asin(math.min(1, hinge.Magnitude))) * r or r
    piece.fromY, piece.flatY = piece.pos.Y, height / 2
end

-- Returns true while there is something left to show. d.pieces exists once the body has come apart.
function Debris.step(d, dt, ground, color, parent)
    local age = os.clock() - d.at
    if not d.pieces then
        if age < Debris.SHUDDER then return true end
        burst(d, ground, color, parent)
    end
    age -= Debris.SHUDDER
    if age > Debris.LIE + FADE then return false end
    dt = math.min(dt, .05)
    for _, piece in d.pieces do
        local part = piece.part
        if not piece.rest then
            piece.vel -= V(0, GRAVITY * dt, 0)
            piece.pos += piece.vel * dt
            local turn = piece.spin * dt
            piece.rot = CFrame.Angles(turn.X, turn.Y, turn.Z) * piece.rot
            local radius = math.min(part.Size.X, part.Size.Y, part.Size.Z) / 2
            if piece.pos.Y < d.ground + radius and piece.vel.Y < 0 then
                piece.pos = V(piece.pos.X, d.ground + radius, piece.pos.Z)
                piece.vel, piece.spin = piece.vel * V(.55, -.34, .55), piece.spin * .5
                if piece.vel.Y < 5 then settle(piece) end
            end
            part.CFrame = cf(piece.pos) * piece.rot
        elseif piece.rest < 1 then
            piece.rest = math.min(1, piece.rest + dt / .22)
            local y = piece.fromY + (d.ground + piece.flatY - piece.fromY) * piece.rest
            piece.pos += piece.vel * V(1, 0, 1) * dt * (1 - piece.rest)
            part.CFrame = cf(piece.pos.X, y, piece.pos.Z) * piece.from:Lerp(piece.flat, piece.rest)
        end
        if age > piece.gone then
            part.Transparency = math.max(piece.clear, math.min(1, (age - piece.gone) / FADE))
        end
    end
    return true
end
return Debris
