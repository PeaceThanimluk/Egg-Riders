--!strict
-- One integer kg roll at spawn. No authored kg cap. No remote accepts this value.
local EggWeight = {}
-- Only newly spawned eggs use this minimum. Saved eggs keep their original kg.
EggWeight.MinKg = 10
local spreadKg = 15
local rng = Random.new()
function EggWeight.roll(draw: (() -> number)?): number
    local u = if draw then draw() else rng:NextNumber()
    while u == 0 do
        u = if draw then draw() else rng:NextNumber()
    end
    -- P(kg >= k) = 15 / (k + 5) for integer k >= 10. Median is 25 kg.
    return math.floor(EggWeight.MinKg + (spreadKg / u - spreadKg))
end

function EggWeight.multiplier(kg: number): number
    return 1 + .15 * math.log(math.max(1,kg),2)
end

-- Presentation only. All dimensions come from the same kg, independent of stat bonuses.
-- Normalize sqrt(kg) so differences remain visible at 10-1000 kg without an abrupt cutoff.
local function growth(kg: number): number
    local root = math.sqrt(math.max(1, kg))
    return (root - 1) / (root + 9)
end

EggWeight.MaxHeight = 7.45
EggWeight.MaxDiameter = 9.20
EggWeight.MaxBaseDiameter = 13.1
EggWeight.MaxPetScale = 2.25

function EggWeight.shellFraction(kg: number): number
    return .5 + .5 * growth(kg)
end

function EggWeight.baseDiameter(kg: number): number
    return EggWeight.MaxBaseDiameter * EggWeight.shellFraction(kg)
end

function EggWeight.petScale(kg: number): number
    return 1 + (EggWeight.MaxPetScale - 1) * growth(kg)
end

-- Multipliers relative to the original model. Use unscaled bounds, never last frame's size.
-- The six authored bases differ in width, so normalize the larger horizontal axis.
function EggWeight.baseScale(kg: number, bounds: Vector3): number
    local span = math.max(bounds.X, bounds.Z)
    if span <= 0 then return 1 end
    return EggWeight.baseDiameter(kg) / span
end

-- Optional clearance is the usable vertical space above the saddle after reserving bob.
-- Zero means insufficient clearance. Never pass zero to Model:ScaleTo.
function EggWeight.scale(kg: number, bounds: Vector3, clearance: number?): number
    local diagonal = math.sqrt(bounds.X^2 + bounds.Z^2)
    if bounds.Y <= 0 or diagonal <= 0 then return 0 end
    local ceiling = math.min(EggWeight.MaxHeight / bounds.Y, EggWeight.MaxDiameter / diagonal)
    local factor = ceiling * EggWeight.shellFraction(kg)
    if clearance ~= nil then factor = math.min(factor, math.max(0, clearance) / bounds.Y) end
    return factor
end
return table.freeze(EggWeight)
