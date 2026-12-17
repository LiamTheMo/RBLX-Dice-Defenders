--!strict
-- A boss rig's joint as a world position. rig.motors holds Motor6Ds (they have a Part1); a skinned boss has Bones in rig.bones
-- (no part: the bone's own transformed frame is the joint). Both come from EnemyRig.New.

local RigJoint = {}

function RigJoint.Position(rig: any, name: string): Vector3?
	local motor = if rig and rig.motors then rig.motors[name] else nil
	if motor and motor.Part1 then
		return motor.Part1.Position
	end
	local bone = if rig and rig.bones then rig.bones[name] else nil
	return if bone then bone.TransformedWorldCFrame.Position else nil
end

return RigJoint
