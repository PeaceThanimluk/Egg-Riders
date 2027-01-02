--!strict
-- What both bosses are built from: one block, and the joint (node) that blocks hang on.

local RigTypes = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("RigTypes"))

local BossParts = {}

export type Node = {
	parentName: string?, -- nil means attached to Root/Pelvis
	pivotOffset: CFrame, -- offset relative to parent pivot
	parts: { RigTypes.JointPart },
}

function BossParts.make(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material?, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.Slate
	if studs == true then
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Studs
		p.FrontSurface = Enum.SurfaceType.Studs
		p.BackSurface = Enum.SurfaceType.Studs
		p.LeftSurface = Enum.SurfaceType.Studs
		p.RightSurface = Enum.SurfaceType.Studs
	else
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = true
	p.Parent = parent
	return p
end

return BossParts
