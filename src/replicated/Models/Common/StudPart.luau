--!strict
-- Makes one stud-covered block: anchored, no collision, not clickable.
-- Used by the eggs, the training dummy, and pets built from a mesh asset.

return function(props: {
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	studs: boolean?,
	parent: Instance,
	transparency: number?,
}): Part
	local p = Instance.new("Part")
	p.Name = props.name
	p.Size = props.size
	p.Color = props.color
	p.Material = props.material or Enum.Material.Plastic
	if props.studs ~= false then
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
	p.Transparency = props.transparency or 0
	p.Parent = props.parent
	return p
end
