--!strict
-- Feral: compact red and blue cuts based on its current model and move markers.
local B = require(script.Parent.Parent.W1CommonsBuild)
local em = B.em
local RED, LIGHT, BLUE = "#D83A4D", "#C9E8FF", "#3977A4"
local RAMP = { LIGHT, RED, BLUE }

local function cut(id: string, width: number, count: number)
	return {
		name = id,
		dur_ms = 350,
		layers = {
			em(id .. "_slash", "FLASH", "ThinStreak", "low", 0, 250, width, { LIGHT, RED, RED }, "outCubic", "linearOut", {
				count = 1, lifetime = 0.25, size_start = width * 0.55, rot = { 45, 45 }, z_offset = 3, neon = true,
				rot_speed = if id == "ambush" then { -250, -250 } else nil,
			}),
			em(id .. "_cross", "FLASH", "ThinStreak", "full", 30, 220, width * 0.8, { LIGHT, BLUE, BLUE }, "outCubic", "linearOut", {
				count = 1, lifetime = 0.22, size_start = width * 0.45, rot = { -45, -45 }, rot_speed = if id == "ambush" then { 250, 250 } else nil, z_offset = 3, neon = true,
			}),
			em(id .. "_chips", "SPARKS", "ThinStreak", "full", 20, 300, 0.8, RAMP, "linearOut", "linearOut", {
				count = count, lifetime = 0.3, speed_range = { 3, 7 }, spread = 120, drag = 4,
				orient = "VelocityParallel", neon = true,
			}),
		},
	}
end

local function charge()
	local beat = cut("charge", 3.2, 4)
	local streaks = beat.layers[3]
	streaks.texture = "FxTex_L01_SpeedBundle2"
	streaks.tier = "low"
	streaks.size_studs = { 2.7, 2.7, 2.7 }
	streaks.speed_range = { 9, 14 }
	streaks.spread = 16
	streaks.emit_dir = "Front"
	streaks.aim = true
	streaks.drag = 7
	return beat
end

local flightRibbon = B.flightRibbon("c08", { RED, LIGHT, BLUE }, 0.24)
flightRibbon.dur_ms = 300

local C08 = {
	schema = 2,
	id = "C08",
	name = "Feral",
	palette = { hot = LIGHT, mid = RED, cool = BLUE },
	moveBeats = { scissor = { 1 }, ambush = { 2 }, gore = { 3 }, charge = { 4 } },
	beats = {
		idle = {
			dur_ms = 2000, loop = true,
			layers = {
				em("idle_fang_arc", "RING", "W1WindRing", "low", 0, 2000, 4.75, { RED, BLUE, RED }, "snap", "snap", {
					rate = 0.7, lifetime = 1.4, size_start = 4.65, orient = "VelocityPerpendicular", emit_dir = "Top",
					speed = 0.01, att_offset = { 0, -1.9, 0 }, rot_speed = { 50, 50 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.35 }, { 0.7, 0.45 }, { 1, 1 } }, neon = true, hold = true,
				}),
				em("idle_glint", "GLOW", "SoftGlow", "low", 0, 2000, 1.0, RAMP, "easeOut", "snap", {
					rate = 0.8, lifetime = 1.5, att_offset = { 0, 2, 0 },
					alpha_keys = { { 0, 1 }, { 0.5, 0.65 }, { 1, 1 } }, neon = false,
				}),
			},
		},
		fire = {
			dur_ms = 200,
			layers = {
				em("fire_glint", "FLASH", "CounterX", "low", 0, 180, 1.2, RAMP, "outCubic", "linearOut", {
					count = 1, lifetime = 0.18, att_offset = { 0, 2, 0 }, neon = true,
				}),
			},
		},
		flight = {
			dur_ms = 300,
			layers = {
				em("flight_cut", "TRAIL", "ThinStreak", "low", 0, 300, 1.8, { LIGHT, RED, RED }, "linearOut", "linearOut", {
					count = 1, aim = true, rate = 16, lifetime = 0.15, speed = 0.5, emit_dir = "Front", orient = "VelocityParallel", locked_to_part = true, neon = true,
				}),
				em("flight_second_edge", "TRAIL", "ThinStreak", "full", 0, 300, 1.65, { LIGHT, BLUE, BLUE }, "linearOut", "linearOut", {
					count = 1, rate = 14, lifetime = 0.14, speed = 0.5, emit_dir = "Front", aim = true,
					orient = "VelocityParallel", att_offset = { 0, 0.36, 0 }, locked_to_part = true, neon = true,
				}),
				flightRibbon,
			},
		},
		hit = { normal = cut("hit", 2.0, 2), heavy = cut("heavy", 2.6, 3), boss = cut("boss", 3.0, 4) },
		ability = {
			cut("scissor", 2.3, 3),
			cut("ambush", 2.5, 3),
			{ name = "gore", dur_ms = 350, layers = {
					em("gore_marks", "FLASH", "ClawMark", "low", 0, 350, 2.7, { LIGHT, RED, RED }, "outCubic", "linearOut", { count = 1, lifetime = 0.35, size_start = 1.8, neon = true })
				} },
			charge(),
		},
		merge = B.merge("c08", RAMP, LIGHT, "ThinStreak", "W1WindRing"),
		summon = B.summon("c08", RAMP, "ThinStreak", "CrossSwords"),
	},
}

return C08
