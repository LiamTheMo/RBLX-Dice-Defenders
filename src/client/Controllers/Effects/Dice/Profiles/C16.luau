--!strict
-- Echo Fist: cream impact then an offset warm orange afterimage.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#E8E3D6", "#E0592A", "#2A2438"
local IMPACT = { "#FFF0D5", HOT, MID }
local ECHO = { "#FFBF93", MID, COOL }

local function punch(id: string, size: number, n: number)
	local beat = M.pop(id, "M03_ImpactBurst2", IMPACT, size, "ThinStreak", ECHO, n)
	table.insert(beat.layers, em(id .. "_knuckles", "FLASH", "EchoKnuckles", "low", 0, 245, size * 1.4, IMPACT, "outCubic", "linearOut", {
		count = 1, lifetime = 0.245, size_start = size * 0.7, att_offset = { 0, 0.6, 0.1 },
		z_offset = 1, neon = true,
	}))
	return beat
end

local function echo(id: string, size: number, delay: number)
	return {
		name = id,
		dur_ms = delay + 230,
		layers = {
			em(id .. "_impact", "FLASH", "M03_ImpactBurst2", "low", 0, 190, size, IMPACT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.19,
				neon = true,
			}),
			em(id .. "_rebound", "FLASH", "EchoKnuckles", "low", delay, 230, size * 1.4, ECHO, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.23,
				att_offset = { 0, 0.6, 0.1 },
				z_offset = 1,
				neon = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.6 }, { 1, 1 } },
			}),
		},
	}
end

local function drum()
	local beat = echo("drum", 2.5, 90)
	beat.dur_ms = 420
	table.insert(beat.layers, em("drum_third", "RING", "Ripple", "full", 180, 240, 3.6, ECHO, "outCubic", "linearOut", {
		count = 1, lifetime = 0.24, size_start = 1.4, anchor = "ground", emit_dir = "Top",
		speed = 0.01, orient = "VelocityPerpendicular", neon = true,
	}))
	return beat
end

local function flight()
	local beat = M.flight("EchoKnuckles", "ThinStreak", IMPACT, ECHO, 1.4, 2.2, 0.28)
	beat.layers[1].orient = "FacingCameraWorldUp"
	return beat
end

local function afterglow()
	local beat = M.signal("afterglow", "RingDash", ECHO, 3.3, "ThinStreak", IMPACT, 3)
	table.insert(beat.layers, em("afterglow_knuckles", "FLASH", "EchoKnuckles", "low", 0, 420, 2.5, IMPACT, "outCubic", "linearOut", {
		count = 1, lifetime = 0.42, size_start = 1.3, att_offset = { 0, 2.35, 0 },
		orient = "FacingCameraWorldUp", neon = true,
	}))
	return beat
end

return {
	schema = 2,
	id = "C16",
	name = "Echo Fist",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { echo = { 1 }, ghost = { 2 }, drum = { 3 }, afterglow = { 4 }, chorus = { 5 } },
	beats = {
		idle = M.idle("Sparkle4", ECHO, 0.95, { texture = "RingThin", radius = 4.7, height = -1.9, spin = 0 }, true),
		fire = M.fire("EchoKnuckles", IMPACT, 1.8),
		flight = flight(),
		hit = { normal = punch("normal", 1.5, 2), heavy = punch("heavy", 2, 3), boss = punch("boss", 2.6, 4) },
		ability = {
			echo("echo", 1.5, 350),
			echo("ghost", 2.25, 120),
			drum(),
			afterglow(),
			echo("chorus", 3.1, 130),
		},
		merge = B.merge("c16", ECHO, HOT, "ThinStreak", "Ripple"),
		summon = B.summon("c16", IMPACT, "Sparkle4", "EchoKnuckles"),
	},
}
