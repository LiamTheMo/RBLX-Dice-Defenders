--!strict
-- Glaive: long steel thrusts edged green, with a paired crescent spin.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#EDE9DC", "#8A9097", "#2F7A4E"
local STEEL = { HOT, MID, "#525960" }
local GREEN = { "#B8F0AE", "#58AC6E", COOL }

local function thrust(id: string, size: number, n: number)
	local beat = M.pop(id, "CK_Crescent", GREEN, size, "ThinStreak", GREEN, n)
	beat.layers[1].rot_speed = { 190, 190 }
	if id == "throw" then
		local points = beat.layers[2]
		points.texture = "FxTex_R03_Lance"
		points.colors = STEEL
		points.speed_range = { 8, 14 }
		points.orient = "VelocityParallel"
		points.rot_speed, points.rot = { 0, 0 }, { 0, 0 }
	end
	return beat
end

return {
	schema = 2,
	id = "C18",
	name = "Glaive",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { throw = { 1 }, momentum = { 2 }, spin = { 3, 4 } },
	beats = {
		idle = M.idle("Sparkle4", GREEN, 1.05, nil, true),
		fire = M.fire("R03_Lance", STEEL, 1.5),
		flight = M.flight("R03_Lance", "ThinStreak", STEEL, GREEN, 1.4, 3, 0.22),
		hit = { normal = thrust("normal", 1.6, 2), heavy = thrust("heavy", 2.15, 3), boss = thrust("boss", 2.65, 4) },
		ability = {
			thrust("throw", 2.6, 3),
			M.signal("momentum", "RingDash", GREEN, 3.1, "SpeedChevron", STEEL, 3),
			{
				name = "spin",
				dur_ms = 430,
				layers = {
					em("spin_first", "FLASH", "CK_Crescent", "low", 0, 280, 4, STEEL, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.28,
						rot = { -30, -30 }, rot_speed = { 450, 450 },
						orient = "VelocityPerpendicular", emit_dir = "Top", speed = 0.01,
						neon = true,
					}),
					em("spin_second", "FLASH", "CK_Crescent", "low", 100, 280, 4.2, GREEN, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.28,
						rot = { 195, 195 }, rot_speed = { 450, 450 },
						orient = "VelocityPerpendicular", emit_dir = "Top", speed = 0.01,
						neon = true,
					}),
				},
			},
			thrust("spin_hit", 2.3, 3),
		},
		merge = B.merge("c18", GREEN, HOT, "ThinStreak", "W1WindRing"),
		summon = B.summon("c18", STEEL, "Sparkle4", "R03_Lance"),
	},
}
