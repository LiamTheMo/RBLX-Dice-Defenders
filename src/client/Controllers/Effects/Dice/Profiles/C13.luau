--!strict
-- Paper Tag: parchment strips, dark ink and vermilion seal rings.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#E0C88C", "#AB382D", "#1A4A38"
local PAPER = { "#FFF0CB", HOT, "#A38757" }
local INK = { "#FFA890", MID, "#6F2925" }

local function paper(id: string, size: number, n: number)
	return M.pop(id, "SealTag", PAPER, size, "SealTag", PAPER, n)
end

local function seal(id: string, size: number, duration: number)
	local beat = {
		name = id,
		dur_ms = duration,
		layers = {
			em(id .. "_paper", "CORE", "SealTag", "low", 0, duration, size * 0.5, PAPER, "snap", "linearOut", {
				count = 1,
				lifetime = duration / 1000,
				locked_to_part = true,
				neon = false,
				alpha_keys = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
			}),
			em(id .. "_stamp", "RING", "GlyphRing", "full", 0, duration, size, INK, "outCubic", "linearOut", {
				count = 1,
				lifetime = duration / 1000,
				size_start = size * 0.5,
				neon = true,
			}),
		},
	}
	local stamp = beat.layers[2]
	stamp.anchor = "ground"
	stamp.emit_dir, stamp.orient, stamp.speed = "Top", "VelocityPerpendicular", 0.01
	stamp.rot_speed = { -48, -48 }
	if id == "rain_tag" then
		-- A separate falling slip lands on each marked enemy before its seal.
		table.insert(beat.layers, em("rain_slip", "CORE", "SealTag", "low", 0, 280, 1.45, PAPER, "snap", "linearOut", {
			count = 1, lifetime = 0.28, att_offset = { 0, 3.4, 0 }, emit_dir = "Bottom", speed = 12,
			rot = { -18, 18 }, rot_speed = { -70, 70 }, neon = false,
			alpha_keys = { { 0, 0.2 }, { 0.85, 0 }, { 1, 1 } },
		}))
		for i = 1, 2 do
			local layer = beat.layers[i]
			layer.start_ms, layer.dur_ms, layer.lifetime = 230, duration - 230, (duration - 230) / 1000
		end
	end
	return beat
end

return {
	schema = 2,
	id = "C13",
	name = "Paper Tag",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { tag = { 1 }, scribe = { 2 }, scatter = { 3 }, seal = { 4 }, rain = { 5, 6 } },
	beats = {
		idle = M.idle("SealTag", PAPER, 1.3, nil, true),
		fire = M.fire("SealTag", PAPER, 1.1),
		flight = M.flight("SealTag", "ThinStreak", PAPER, INK, 1.45, 1.8, 0.22),
		hit = { normal = paper("normal", 1.4, 2), heavy = paper("heavy", 1.8, 3), boss = paper("boss", 2.1, 4) },
		ability = {
			seal("tag", 1.8, 1000),
			M.signal("scribe", "TickRing", INK, 2.6, "SealTag", PAPER, 3),
			paper("scatter", 2.1, 3),
			seal("seal", 3.4, 1400),
			M.signal("rain_cast", "GlyphRing", INK, 4, "SealTag", PAPER, 5),
			seal("rain_tag", 2.5, 1000),
		},
		merge = B.merge("c13", INK, HOT, "SealTag", "GlyphRing"),
		summon = B.summon("c13", PAPER, "SealTag", "SealTag"),
	},
}
