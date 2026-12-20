--!strict
-- Compact emitter layers for the Common dice whose motifs are carried by flat sprites.
local B = require(script.Parent.W1CommonsBuild)
local em = B.em
local Common = {}

function Common.idle(tex: string, colors: { string }, size: number, orbit: { texture: string, radius: number, height: number, spin: number, colors: { string }? }?, lift: boolean?)
	local beat = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_motif", "GLOW", tex, "low", 0, 2000, size, colors, "snap", "linearOut", {
				rate = 0.8,
				lifetime = 1.25,
				speed = 0.5,
				emit_dir = "Top",
				spread = 15,
				att_offset = { 0, if lift then 2.2 else 1.5, 0 },
				rot_speed = { -30, 30 },
				neon = lift == true,
				hold = lift == true,
				alpha_keys = { { 0, 1 }, { 0.2, 0.32 }, { 0.75, 0.35 }, { 1, 1 } },
			}),
		},
	}
	if orbit then
		table.insert(beat.layers, em("idle_orbit", "RING", orbit.texture, "low", 0, 2000, orbit.radius, orbit.colors or colors, "snap", "snap", {
			rate = 0.75,
			lifetime = 1.5,
			size_start = orbit.radius,
			orient = "VelocityPerpendicular",
			emit_dir = "Top",
			speed = 0.01,
			att_offset = { 0, orbit.height, 0 },
			rot_speed = { orbit.spin, orbit.spin },
			alpha_keys = { { 0, 1 }, { 0.2, 0.4 }, { 0.75, 0.5 }, { 1, 1 } },
			neon = true,
			hold = true,
		}))
	end
	return beat
end

function Common.fire(tex: string, colors: { string }, size: number)
	return {
		dur_ms = 180,
		layers = {
			em("fire_motif", "FLASH", tex, "low", 0, 180, size, colors, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.18,
				size_start = size * 0.5,
				att_offset = { 0, 1.5, 0 },
				neon = true,
			}),
		},
	}
end

function Common.flight(
	head: string,
	trail: string,
	colors: { string },
	trailColors: { string },
	width: number,
	length: number,
	ribbonWidth: number?
)
	local beat = {
		dur_ms = 400,
		layers = {
			em("flight_head", "CORE", head, "low", 0, 400, width, colors, "snap", "linearOut", {
				count = 1,
				lifetime = 0.4,
				locked_to_part = true,
				emit_dir = "Front",
				aim = true,
				orient = "VelocityParallel",
				speed = 0.1,
				neon = false,
				alpha_keys = { { 0, 0 }, { 0.75, 0.05 }, { 1, 0.2 } },
			}),
			em("flight_trace", "TRAIL", trail, "full", 0, 400, length, trailColors, "linearOut", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.15,
				speed = 0.4,
				emit_dir = "Front",
				aim = true,
				orient = "VelocityParallel",
				-- The negative squash lengthens the streak along its travel axis.
				att_offset = { 0, 0, math.min(6, length * 1.225) },
				neon = true,
				squash = -0.5,
			}),
		},
	}
	if ribbonWidth then
		table.insert(beat.layers, B.flightRibbon("motif", trailColors, ribbonWidth))
	end
	return beat
end

function Common.pop(
	id: string,
	tex: string,
	colors: { string },
	size: number,
	chipsTex: string,
	chipColors: { string },
	chips: number
)
	return {
		name = id,
		dur_ms = 350,
		layers = {
			em(id .. "_shape", "FLASH", tex, "low", 0, 220, size, colors, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.22,
				size_start = size * 0.45,
				neon = true,
			}),
			em(id .. "_motifs", "SPARKS", chipsTex, "full", 0, 320, 0.65, chipColors, "snap", "linearOut", {
				count = chips,
				lifetime = 0.32,
				speed_range = { 3, 8 },
				spread = 140,
				drag = 4,
				rot = { -45, 45 },
				rot_speed = { -120, 120 },
				neon = false,
			}),
		},
	}
end

function Common.signal(
	id: string,
	tex: string,
	colors: { string },
	size: number,
	mote: string,
	moteColors: { string },
	chips: number
)
	return {
		name = id,
		dur_ms = 550,
		layers = {
			em(id .. "_pulse", "RING", tex, "low", 0, 400, size, colors, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.4,
				size_start = size * 0.45,
				speed = 0.01,
				emit_dir = "Top",
				orient = "VelocityPerpendicular",
				neon = true,
			}),
			em(id .. "_motifs", "SPARKS", mote, "full", 100, 350, 0.8, moteColors, "snap", "linearOut", {
				count = chips,
				lifetime = 0.35,
				speed_range = { 3, 6 },
				emit_dir = "Top",
				spread = 120,
				rot_speed = { -100, 100 },
				neon = true,
			}),
		},
	}
end

return Common
