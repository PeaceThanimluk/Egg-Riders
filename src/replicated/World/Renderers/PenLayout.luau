--!strict
-- Where each player's pen sits on the map.

local PenLayout = {}

PenLayout.Pens = {
	Pen_01 = { entrance = Vector3.new(-80.9, 0, -80.9), pasture = Vector3.new(-107.2, 0, -107.2) },
	Pen_02 = { entrance = Vector3.new(-114.3, 0, 0), pasture = Vector3.new(-151.5, 0, 0) },
	Pen_03 = { entrance = Vector3.new(-80.9, 0, 80.8), pasture = Vector3.new(-107.2, 0, 107.1) },
	Pen_04 = { entrance = Vector3.new(0, 0, 114.2), pasture = Vector3.new(0, 0, 151.5) },
	Pen_05 = { entrance = Vector3.new(80.8, 0, 80.8), pasture = Vector3.new(107.1, 0, 107.1) },
	Pen_06 = { entrance = Vector3.new(114.2, 0, -0.1), pasture = Vector3.new(151.5, 0, -0.1) },
	Pen_07 = { entrance = Vector3.new(80.8, 0, -80.9), pasture = Vector3.new(107.1, 0, -107.2) },
} :: { [string]: { entrance: Vector3, pasture: Vector3 } }

-- Centre of a pen on the ground, the way out of it, and the axis across it.
function PenLayout.frame(penId: string): (Vector3?, Vector3?, Vector3?)
	local fb = PenLayout.Pens[penId]
	if not fb then
		return nil, nil, nil
	end
	local outward = Vector3.new(fb.entrance.X - fb.pasture.X, 0, fb.entrance.Z - fb.pasture.Z).Unit
	return Vector3.new(fb.pasture.X, 0.15, fb.pasture.Z), outward, outward:Cross(Vector3.yAxis)
end

return PenLayout
