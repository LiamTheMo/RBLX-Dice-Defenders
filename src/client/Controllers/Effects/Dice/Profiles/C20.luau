--!strict
-- Poppet: pale nails and hammer blows, with a burgundy threaded curse.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#E9E3D0", "#B8864A", "#6B1E2A"
local STEEL = { HOT, "#BDB5A4", "#665D50" }
local THREAD = { "#EDA4A1", "#C84953", COOL }

local function strike(id: string, size: number, n: number)
	return M.pop(id, "StarBurst", STEEL, size, "ThinStreak", THREAD, n)
end

local function hammer()
	local beat = M.pop("hammer", "M03_Hammer2", STEEL, 3.2, "ThinStreak", THREAD, 4)
	table.insert(beat.layers, em("hammer_floor", "RING", "Crack", "low", 60, 290, 3.5, { HOT, MID, COOL }, "outCubic", "linearOut", {
		count = 1, lifetime = 0.29, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
		anchor = "ground", neon = true,
	}))
	return beat
end

local function curse(id: string, size: number)
	local beat = {
		name = id,
		dur_ms = 950,
		layers = {
			em(id .. "_sigil", "RING", "GlyphRing", "low", 0, 950, size, THREAD, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.95,
				size_start = size * 0.65,
				anchor = "ground", speed = 0.01, orient = "VelocityPerpendicular", emit_dir = "Top",
				neon = true,
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } },
			}),
			em(id .. "_thread", "CORE", if id == "spread" then "Spiral" else "CounterX", "low", 100, 750, size, THREAD, "easeIn", "linearOut", {
				count = 1,
				lifetime = 0.75, size_start = size * 1.4,
				rot_speed = if id == "spread" then { 230, 230 } else nil,
				neon = true,
			}),
		},
	}
	if id == "rain_target" then
		table.insert(beat.layers, em("rain_nail", "TRAIL", "R03_Lance", "low", 0, 240, 2.6, STEEL, "snap", "linearOut", {
			count = 1, lifetime = 0.24, att_offset = { 0, 4, 0 }, speed = 18, emit_dir = "Bottom",
			orient = "VelocityParallel", squash = -0.4, neon = true,
			alpha_keys = { { 0, 0.1 }, { 0.8, 0 }, { 1, 1 } },
		}))
		beat.layers[2].start_ms, beat.layers[2].tier = 200, "full"
	end
	return beat
end

return {
	schema = 2,
	id = "C20",
	name = "Poppet",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { curse = { 1 }, hammer = { 2 }, spread = { 3 }, rain = { 4, 5 } },
	beats = {
		idle = M.idle("R03_Lance", STEEL, 1.1, { texture = "W1WindRing", radius = 4.65, height = 0, spin = -60, colors = THREAD }, true),
		fire = M.fire("R03_Lance", STEEL, 1.4),
		flight = M.flight("R03_Lance", "ThinStreak", STEEL, THREAD, 1.35, 2.1, 0.22),
		hit = { normal = strike("normal", 1.5, 2), heavy = strike("heavy", 2, 3), boss = strike("boss", 2.6, 4) },
		ability = {
			curse("curse", 2.1),
			hammer(),
			curse("spread", 2.4),
			M.signal("rain_cast", "GlyphRing", THREAD, 4, "R03_Lance", STEEL, 5),
			curse("rain_target", 2.7),
		},
		merge = B.merge("c20", THREAD, HOT, "ThinStreak", "GlyphRing"),
		summon = B.summon("c20", STEEL, "Spiral", "CounterX"),
	},
}
