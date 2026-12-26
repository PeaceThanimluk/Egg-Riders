--!strict
-- One integer kg roll at spawn. No authored kg cap. No remote accepts this value.
local EggWeight = {}
local rng = Random.new()
function EggWeight.roll(draw: (() -> number)?): number
    local u = if draw then draw() else rng:NextNumber()
    while u == 0 do
        u = if draw then draw() else rng:NextNumber()
    end
    return math.max(1, math.floor(1 / u))
end

function EggWeight.multiplier(kg: number): number
    return 1 + .15 * math.log(math.max(1,kg),2)
end

-- Lowest pen trim is at 9.14, lane lintels at 24. Reserve saddle,
-- ground variation and bob. The actual shell stays below this envelope.
EggWeight.MaxHeight = 5.45
EggWeight.MaxDiameter = 6.15
function EggWeight.scale(kg: number, bounds: Vector3): number
    local diagonal = math.sqrt(bounds.X^2 + bounds.Z^2)
    local ceiling = math.min(EggWeight.MaxHeight / bounds.Y, EggWeight.MaxDiameter / diagonal)
    -- 1 kg is 67% of the envelope. Large weights approach it smoothly.
    return ceiling * (1 - .33 / math.sqrt(math.max(1,kg)))
end
return table.freeze(EggWeight)
