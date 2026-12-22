--!strict
-- Mender: mint sparks, plus signs and a clock ring for timer restoration.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#F4FFF8", "#6FD6A0", "#2E5A46"
local RAMP = { HOT, MID, COOL }

local function spark(id: string, size: number, n: number)
	return M.pop(id, "Sparkle4", RAMP, size, "ManaMote", RAMP, n)
end

local function restore(id: string, size: number, symbol: string)
	local beat = {
		name = id,
		dur_ms = 650,
		layers = {
			em(id .. "_ring", "RING", "TickRing", "low", 0, 430, size, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.43,
				size_start = size * 0.35,
				emit_dir = "Top", speed = 0.01, att_offset = { 0, -1.85, 0 },
				orient = "VelocityPerpendicular",
				neon = true,
			}),
			{
				id = id .. "_plus",
				role = "BADGE",
				kind = "text",
				tier = "low",
				start_ms = 0,
				dur_ms = 650,
				curves = { size = "backOut", alpha = "linearOut" },
				colors = { HOT, MID },
				size_studs = { 2, 1.2, 2 },
				count = 0,
				text = symbol,
				anchor = "die",
			},
		},
	}
	if id == "patch" then
		table.insert(beat.layers, em("patch_haste", "SPARKS", "PipChevrons", "full", 50, 500, 1.6, RAMP, "outCubic", "linearOut", {
			count = 1, lifetime = 0.5, att_offset = { 0, 2.05, 0 }, speed = 2.5, emit_dir = "Top", neon = true,
		}))
	elseif id == "reversal" then
		table.insert(beat.layers, em("reversal_hands", "RING", "SwirlArrow", "full", 0, 600, 3.6, RAMP, "snap", "linearOut", {
			count = 1, lifetime = 0.6, size_start = 3.6, rot_speed = { -360, -360 },
			att_offset = { 0, 2.2, 0 }, neon = true,
		}))
	end
	return beat
end

local function merge()
	local beat = B.merge("c19", RAMP, HOT, "KA_Plus", "RingDash")
	table.insert(beat.layers, em("c19_merge_cross", "FLASH", "KA_Plus", "low", 30, 320, 5.1, RAMP, "outCubic", "linearOut", {
		count = 1, lifetime = 0.32, size_start = 2, att_offset = { 0, -1.8, 0 },
		orient = "VelocityPerpendicular", emit_dir = "Top", speed = 0.01, neon = true,
	}))
	return beat
end

return {
	schema = 2,
	id = "C19",
	name = "Mender",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { patch = { 1 }, reverse = { 2 }, mend = { 3 }, reversal = { 4 }, stitch = { 5 } },
	beats = {
		idle = M.idle("KA_Plus", RAMP, 1.15, nil, true),
		fire = M.fire("KA_Plus", RAMP, 1.4),
		flight = M.flight("Sparkle4", "ThinStreak", RAMP, RAMP, 1.4, 1.8, 0.28),
		hit = { normal = spark("normal", 1.3, 2), heavy = spark("heavy", 1.7, 3), boss = spark("boss", 2.3, 4) },
		ability = {
			restore("patch", 3.1, "+"),
			M.signal("reverse", "Ripple", RAMP, 4.5, "KA_Plus", RAMP, 4),
			restore("mend", 3.9, "+1"),
			restore("reversal", 4.5, "↶"),
			M.signal("stitch", "TickRing", RAMP, 4.7, "KA_Plus", RAMP, 5),
		},
		merge = merge(),
		summon = B.summon("c19", RAMP, "ManaMote", "KA_Plus"),
	},
}
