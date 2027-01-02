--!strict
-- The shape of a built pet or boss: its parts, and the joints that move them.

export type JointPart = {
	part: BasePart,
	localCF: CFrame, -- offset relative to joint pivot
}

export type Joint = {
	pivotOffset: CFrame, -- pivot relative to root
	parts: { JointPart },
}

export type ArticulatedRig = {
	model: Model,
	root: BasePart,
	bodyParts: { JointPart },
	joints: { [string]: Joint }, -- "FL", "FR", "BL", "BR", "Head", "Tail"
	baseHipHeight: number,
	groundHipHeight: number?,
	hoverHeight: number?,
	hoverAmp: number?,
	hoverFreq: number?,
	rainbow: { BasePart }?,
	hueTick: number?,
	scale: number,
	petScale: number?,
	isBird: boolean?,
	isWinged: boolean?,
	_origScaleData: any?,
}

return {}
