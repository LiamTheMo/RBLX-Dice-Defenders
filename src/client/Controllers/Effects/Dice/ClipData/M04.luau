--!strict
-- M04_idle: a red and a blue orb chase each other along a figure-8 around the die, one 3 s lap (FxAnimLogic dense clip, looping).
-- Computed once at require. Pos is relative to the idle anchor (4-stud die; FxAnimPlayer scales by dieSize / 4): 4.4 studs of reach, 0.4 up.
local FRAMES, FPS = 90, 30

-- A lemniscate (figure-8) in the ground plane, 3 s per lap, `phase` radians along it. The two orbs sit half a lap apart, so they mirror
-- each other through the centre and cross exactly over the die twice a lap. `bob` lifts / sinks the orb a little (a breathing path).
local function eight(reach: number, centerY: number, bob: number, phase: number): { number }
	local pos = table.create(FRAMES * 3)
	for i = 0, FRAMES - 1 do
		local a = phase + 2 * math.pi * i / FRAMES
		local den = 1 + math.sin(a) ^ 2
		table.insert(pos, reach * math.cos(a) / den)
		table.insert(pos, centerY + bob * math.sin(2 * a))
		table.insert(pos, reach * math.sin(a) * math.cos(a) / den * 1.4)
	end
	return pos
end

return {
	["M04_idle"] = {
		Fps = FPS,
		Frames = FRAMES,
		Duration = FRAMES / FPS,
		Loop = true,
		Events = {},
		Tracks = {
			orb_red = { Pos = eight(4.4, 0.4, 0.5, 0) },
			orb_blue = { Pos = eight(4.4, 0.4, 0.5, math.pi) },
		},
	},
}
