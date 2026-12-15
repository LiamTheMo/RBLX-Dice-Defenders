--!strict
-- M01_idle: a red and a blue orb orbit the die, one 3 s turn (FxAnimLogic dense clip, looping). Computed once at require
-- (circles need no Blender export). Pos is relative to the idle anchor = the die TOP (4-stud die; FxAnimPlayer scales by dieSize / 4).
-- Red rides a high orbit tilted +24 deg, blue a low one tilted -14 deg, half a turn apart (never in the same place).
local FRAMES, FPS = 90, 30

local function orbit(radius: number, centerY: number, tiltDeg: number, phase: number): { number }
	local pos = table.create(FRAMES * 3)
	local tilt = math.rad(tiltDeg)
	for i = 0, FRAMES - 1 do
		local a = phase + 2 * math.pi * i / FRAMES
		local x, z = math.cos(a) * radius, math.sin(a) * radius
		table.insert(pos, x)
		table.insert(pos, centerY - z * math.sin(tilt)) -- rotate the circle about X
		table.insert(pos, z * math.cos(tilt))
	end
	return pos
end

return {
	["M01_idle"] = {
		Fps = FPS,
		Frames = FRAMES,
		Duration = FRAMES / FPS,
		Loop = true,
		Events = {},
		Tracks = {
			orb_red = { Pos = orbit(3.6, 0.2, 24, 0) },
			orb_blue = { Pos = orbit(3.9, -2.5, -14, math.pi) },
		},
	},
}
