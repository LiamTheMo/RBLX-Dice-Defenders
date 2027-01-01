--!strict
-- A boss rig's joint as a world position. rig.motors holds Motor6Ds (they have a Part1); a skinned boss has Bones in rig.bones
-- (no part: the bone's own transformed frame is the joint). Both come from EnemyRig.New.

local RigJoint = {}

-- Both a part and a bone can host an effect attachment. Use the joint's
-- transformed frame for world positions, never the local Bone.CFrame.
function RigJoint.Anchor(rig: any, name: string): (BasePart | Bone)?
	local motor = if rig and rig.motors then rig.motors[name] else nil
	if motor and motor.Part1 then
		return motor.Part1
	end
	return if rig and rig.bones then rig.bones[name] else nil
end

function RigJoint.Position(rig: any, name: string): Vector3?
	local motor = if rig and rig.motors then rig.motors[name] else nil
	if motor and motor.Part1 then
		return motor.Part1.Position
	end
	local bone = if rig and rig.bones then rig.bones[name] else nil
	return if bone then bone.TransformedWorldCFrame.Position else nil
end

return RigJoint
