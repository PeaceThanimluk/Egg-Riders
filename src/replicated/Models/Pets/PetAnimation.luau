--!strict
-- How pets move: walking, idling, flying, biting, and the Rainbow colour cycle.

local RigTypes = require(script.Parent.Parent:WaitForChild("Common"):WaitForChild("RigTypes"))

local PetAnimation = {}

-- Shared aerodynamic hover lift helper so PetAnimation.Animate and RiderPose stay 100% locked in sync!
function PetAnimation.SampleFlightLift(rig: RigTypes.ArticulatedRig, t: number, moveSpeed: number): number
	local r = rig :: any
	if not r.isWinged then
		local isMoving = moveSpeed > 1.5
		local speedFactor = math.clamp(moveSpeed / 22, 0.5, 2.0)
		return isMoving and math.abs(math.sin(t * 11 * speedFactor)) * 0.28 * rig.scale or math.sin(t * 2.6) * 0.08 * rig.scale
	end
	local isMoving = moveSpeed > 1.5
	local speedFactor = math.clamp(moveSpeed / 24, 0.7, 1.75)
	local baseFreq = r.hoverFreq or 4.5
	local wingFreq = isMoving and (baseFreq * 1.48 * speedFactor) or baseFreq
	local phase = t * wingFreq
	local amp = (r.hoverAmp or 0.40) * rig.scale * (isMoving and 1.15 or 1.0)
	-- Body rises smoothly RIGHT AFTER the power downstroke (phase-lagged aerodynamic lift!)
	return -math.sin(phase - 0.72) * amp
end

function PetAnimation.Animate(rig: RigTypes.ArticulatedRig, rootCF: CFrame, t: number, moveSpeed: number, recoil: number?, strike: number?, wind: number?)
	if rig.rainbow and rig.hueTick ~= math.floor(t*15) then
		rig.hueTick = math.floor(t*15)
		for i, part in rig.rainbow do part.Color = Color3.fromHSV((t*.19+i*.083)%1,.76,1) end
	end
	local r = rig :: any
	local isMoving = moveSpeed > 1.5
	local speedFactor = math.clamp(moveSpeed / 22, 0.5, 2.0)
	local isBird = r.isBird == true
	local isWinged = r.isWinged == true or (rig.joints.WingL ~= nil)

	-- Expressive Pet Attack Animation driven by wind (windup) and strike (lunge + strike!)
	local sAmt = math.clamp(strike or 0, 0, 1)
	local wAmt = math.clamp(wind or 0, 0, 1)
	local recoilTilt = recoil and (recoil * math.rad(-14)) or 0

	if isWinged then
		-- REALISTIC AERODYNAMIC FLIGHT ANIMATION (Asymmetric downstroke, 3-axis feathering, 2-segment outer wing whip!)
		local flyFactor = math.clamp(moveSpeed / 24, 0.7, 1.75)
		local baseFreq = r.hoverFreq or 4.5
		local wingFreq = isMoving and (baseFreq * 1.48 * flyFactor) or baseFreq
		local phase = t * wingFreq

		-- Asymmetric wingbeat: crisp fast power downstroke, smooth graceful recovery upstroke
		local wingUp = math.sin(phase) - 0.24 * math.sin(2 * phase)
		local wingVel = math.cos(phase) - 0.48 * math.cos(2 * phase) -- >0 rising (upstroke), <0 power downstroke!

		-- Phase-lagged body lift synced with RiderPose.sample!
		local bob = PetAnimation.SampleFlightLift(rig, t, moveSpeed)
		local lungeZ = -sAmt * 1.75 * rig.scale + wAmt * 0.50 * rig.scale
		local lungeY = (sAmt * 0.35 + wAmt * 0.42) * rig.scale
		local atkPitch = wAmt * math.rad(16) - sAmt * math.rad(20)

		-- Forward flight tilts nose sleekly down; hovering tilts chest proudly upward
		local cruisePitch = isMoving
			and (math.rad(-9 - math.min(6, moveSpeed * 0.14)) + wingVel * math.rad(3.2))
			or (math.rad(isBird and 8 or 5) + wingVel * math.rad(4.2))
		local bankRoll = isMoving
			and (math.sin(t * 2.4) * math.rad(5.5))
			or (math.sin(t * 1.5) * math.rad(2.4))

		local finalRoot = rootCF * CFrame.new(0, bob + lungeY, lungeZ) * CFrame.Angles(cruisePitch + recoilTilt + atkPitch, 0, bankRoll)
		rig.root.CFrame = finalRoot
		for _, bp in ipairs(rig.bodyParts) do
			bp.part.CFrame = finalRoot * bp.localCF
		end

		-- Inner Wing 3-Axis Flight Motion (Flap Z, Feathering Twist X, Figure-8 Rowing Sweep Y)
		local flapAmp = math.rad(isMoving and 36 or 28)
		local restDihedral = math.rad(isMoving and 6 or 14)
		local innerUpRad = restDihedral + wingUp * flapAmp + wAmt * math.rad(34) - sAmt * math.rad(42)
		-- Feathering: nose-up on recovery upstroke (+X), flat/scooping down on power downstroke (-X)
		local featherX = wingVel * math.rad(isMoving and 14 or 18) + wAmt * math.rad(14) - sAmt * math.rad(16)
		-- Rowing sweep: pull slightly forward on downstroke, sweep gently back on upstroke
		local sweepFwd = (-wingVel * math.rad(isMoving and 12 or 15)) - wAmt * math.rad(16) + sAmt * math.rad(28)

		-- Outer Wingtip Joint (WingTipL/R): Delayed flexible wrist lag + upstroke fold + crisp downstroke whip!
		local tipLagWave = math.sin(phase - 0.68) - 0.22 * math.sin(2 * (phase - 0.68))
		local upstrokeFold = math.max(0, wingVel)
		local downstrokeWhip = math.max(0, -wingVel)
		-- Fold softly downward on upstroke; snap straight/splayed upward on power downstroke
		local tipUpRad = (tipLagWave - wingUp) * math.rad(26) - upstrokeFold * math.rad(20) + downstrokeWhip * math.rad(10) - sAmt * math.rad(12) + wAmt * math.rad(14)
		local tipSweepBack = upstrokeFold * math.rad(16)
		local tipTwistX = wingVel * math.rad(10)

		-- Legs: tuck sleekly backward in flight, relax/dangle softly while hovering, rake forward on strike!
		local legSway = math.sin(phase - 0.45) * math.rad(isMoving and 6 or 8)
		local legBaseF = isMoving and math.rad(isBird and -48 or -42) or math.rad(isBird and -18 or -14)
		local legBaseB = isMoving and math.rad(-54) or math.rad(-20)
		local legStrikeF = wAmt * math.rad(22) + sAmt * math.rad(isBird and 58 or 66)

		-- Head stabilizes horizontally against wingbeat pitch like a real bird/dragon!
		local headStabPitch = -cruisePitch * 0.62 + math.sin(phase - 0.35) * math.rad(2.5) + wAmt * math.rad(18) - sAmt * math.rad(isBird and 26 or 20)
		local headYaw = (isMoving or sAmt > 0 or wAmt > 0) and 0 or (math.sin(t * 1.15) * math.rad(12))

		-- Tail streams smoothly as an aerodynamic counter-balance rudder!
		local tailPitch = math.rad(isMoving and -4 or -12) - wingVel * math.rad(10) + sAmt * math.rad(18)
		local tailYaw = math.sin(t * (isMoving and 4.2 or 2.2)) * math.rad(isMoving and 9 or 13)

		local angles: { [string]: CFrame } = {
			FL = CFrame.Angles(legBaseF + legSway + legStrikeF, 0, 0),
			FR = CFrame.Angles(legBaseF - legSway * 0.7 + legStrikeF * 0.92, 0, 0),
			BL = CFrame.Angles(legBaseB - legSway * 0.8 - sAmt * math.rad(20), 0, 0),
			BR = CFrame.Angles(legBaseB + legSway * 0.8 - sAmt * math.rad(20), 0, 0),
			Head = CFrame.Angles(headStabPitch, headYaw, -bankRoll * 0.45),
			WingL = CFrame.Angles(featherX, -sweepFwd, -innerUpRad),
			WingR = CFrame.Angles(featherX,  sweepFwd,  innerUpRad),
			WingTipL = CFrame.Angles(tipTwistX,  tipSweepBack, -tipUpRad),
			WingTipR = CFrame.Angles(tipTwistX, -tipSweepBack,  tipUpRad),
			Tail = CFrame.Angles(tailPitch, tailYaw, 0),
		}

		-- Apply hierarchical 2-pass joint transforms (root joints first, then child joints like WingTipL/R)
		local worldPivot: { [string]: CFrame } = {}
		for jointName, joint in pairs(rig.joints) do
			if not (joint :: any).parent then
				local rot = angles[jointName] or CFrame.identity
				local pivotCF = finalRoot * joint.pivotOffset * rot
				worldPivot[jointName] = pivotCF
				for _, jp in ipairs(joint.parts) do
					jp.part.CFrame = pivotCF * jp.localCF
				end
			end
		end
		for jointName, joint in pairs(rig.joints) do
			local parentName = (joint :: any).parent
			if parentName then
				local parentCF = worldPivot[parentName] or finalRoot
				local rot = angles[jointName] or CFrame.identity
				local pivotCF = parentCF * joint.pivotOffset * rot
				worldPivot[jointName] = pivotCF
				for _, jp in ipairs(joint.parts) do
					jp.part.CFrame = pivotCF * jp.localCF
				end
			end
		end
		return
	end

	-- Grounded 4-Legged Pet Animation
	local bob = isMoving and math.abs(math.sin(t * 11 * speedFactor)) * 0.28 * rig.scale or math.sin(t * 2.6) * 0.08 * rig.scale
	local pitch = isMoving and math.sin(t * 11 * speedFactor) * math.rad(5) or 0
	local lungeZ = -sAmt * 1.65 * rig.scale + wAmt * 0.45 * rig.scale
	local lungeY = sAmt * 0.48 * rig.scale - wAmt * 0.14 * rig.scale
	local atkPitch = wAmt * math.rad(14) - sAmt * math.rad(16)
	local frontSlash = sAmt * math.rad(64) - wAmt * math.rad(24)
	local backPush = -sAmt * math.rad(38) + wAmt * math.rad(12)
	local headStrike = wAmt * math.rad(16) - sAmt * math.rad(24)
	local tailWhip = sAmt * math.rad(26)

	local finalRoot = rootCF * CFrame.new(0, bob + lungeY, lungeZ) * CFrame.Angles(pitch + recoilTilt + atkPitch, 0, 0)
	rig.root.CFrame = finalRoot

	for _, bp in ipairs(rig.bodyParts) do
		bp.part.CFrame = finalRoot * bp.localCF
	end

	local strideAmp = isMoving and math.rad(36) or math.rad(2)
	local freq = isMoving and (11 * speedFactor) or 2.6

	local angles: { [string]: CFrame } = {
		FL = CFrame.Angles(math.sin(t * freq) * strideAmp + frontSlash, 0, 0),
		FR = CFrame.Angles(math.sin(t * freq + math.pi) * strideAmp + frontSlash * 0.88, 0, 0),
		BL = CFrame.Angles(math.sin(t * freq + math.pi * 0.85) * strideAmp + backPush, 0, 0),
		BR = CFrame.Angles(math.sin(t * freq - math.pi * 0.15) * strideAmp + backPush, 0, 0),
		Head = CFrame.Angles(
			(isMoving and math.sin(t * freq) * math.rad(6) or math.sin(t * 2.1) * math.rad(5)) + headStrike,
			(isMoving and 0 or math.sin(t * 1.3) * math.rad(10)) * (1 - sAmt),
			0
		),
		Tail = CFrame.Angles(
			math.sin(t * (isMoving and 12 or 4.2)) * math.rad(10) + tailWhip,
			math.sin(t * (isMoving and 9 or 5.5)) * math.rad(22),
			0
		),
	}

	if strike and wind and (strike>0 or wind>0) then
		angles.Head = CFrame.Angles(wind*.38 - strike*.24,0,0)
		angles.FL = CFrame.Angles(wind*.58 + strike*.72,0,0)
		angles.FR = CFrame.Angles(wind*.46 + strike*.84,0,0)
		angles.BL = CFrame.Angles(-strike*.37,0,0)
		angles.BR = angles.BL
	end
	for jointName, joint in pairs(rig.joints) do
		local rot = angles[jointName] or CFrame.identity
		local pivotCF = finalRoot * joint.pivotOffset * rot
		for _, jp in ipairs(joint.parts) do
			jp.part.CFrame = pivotCF * jp.localCF
		end
	end
end

return PetAnimation
