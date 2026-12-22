--!strict
-- Maleye: yellow slit-eye curse, violet mark and orange steam burst.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local R = require(script.Parent.Parent.W1RaresBuild)
local em = B.em
local HOT, MID, COOL = "#FFE066", "#7A1FA2", "#101820"
local EYE = { "#FFF3A6", HOT, "#C28A1E" }
local VIOLET = { "#E5ACFF", "#B349DD", MID }
local STEAM = { "#FFDF9A", "#F79253", "#732649" }

local function glare(id: string, size: number, n: number)
	local beat = M.pop(id, "PipEyeGlyph", EYE, size, "CrystalShard", VIOLET, n)
	beat.layers[1].dur_ms = 320
	beat.layers[1].lifetime = 0.32
	beat.layers[1].att_offset = { 0, 1.3, 0 }
	table.insert(
		beat.layers,
		em(
			id .. "_shade",
			"GLOW",
			"SoftGlow",
			"low",
			0,
			250,
			size * 1.1,
			VIOLET,
			"outCubic",
			"linearOut",
			{ count = 1, lifetime = 0.25, neon = true, alpha_keys = { { 0, 0.5 }, { 1, 1 } } }
		)
	)
	return beat
end

local function curse(id: string, size: number, duration: number)
	return {
		name = id,
		dur_ms = duration,
		layers = {
			em(
				id .. "_eye",
				"CORE",
				"PipEyeGlyph",
				"low",
				0,
				duration,
				size,
				EYE,
				"snap",
				"linearOut",
				{
					count = 1,
					lifetime = duration / 1000,
					locked_to_part = true,
					neon = true,
					alpha_keys = { { 0, 0.05 }, { 0.7, 0.15 }, { 1, 1 } },
				}
			),
			em(
				id .. "_hex",
				"RING",
				"HexMark",
				"low",
				0,
				duration,
				size * 1.2,
				VIOLET,
				"easeIn",
				"linearOut",
				{ count = 1, lifetime = duration / 1000, neon = true }
			),
		},
	}
end

local function eyeBolt()
	local beat = M.flight("PipEyeGlyph", "ThinStreak", EYE, VIOLET, 1.9, 2.6, 0.31)
	-- The pupil stays upright while the violet wake follows the shot.
	beat.layers[1].orient = nil
	return beat
end

local function omen()
	local beat = M.signal("omen_cast", "HexMark", VIOLET, 5, "CrystalShard", VIOLET, 5)
	table.insert(beat.layers, em("omen_eye", "CORE", "PipEyeGlyph", "low", 60, 480, 3.9, EYE, "outCubic", "linearOut", {
		count = 1, lifetime = 0.48, neon = true, att_offset = { 0, 3.6, 0 }, size_start = 0.75,
	}))
	return beat
end

return {
	schema = 2,
	id = "R10",
	name = "Maleye",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { gaze = { 1 }, scald = { 2 }, steam = { 3, 4 }, grudge = { 5 }, omen = { 6, 7 } },
	beats = {
		idle = R.idleMotif("PipEyeGlyph", EYE, 2.2),
		fire = M.fire("PipEyeGlyph", EYE, 2),
		flight = eyeBolt(),
		hit = { normal = glare("normal", 1.9, 3), heavy = glare("heavy", 2.5, 4), boss = glare("boss", 3.2, 5) },
		ability = {
			curse("gaze", 1.9, 900),
			M.pop("scald", "C07_EmberBloom2", STEAM, 2.9, "Ember", STEAM, 4),
			{
				name = "steam",
				dur_ms = 700,
				layers = {
					em(
						"steam_cloud",
						"SMOKE-DUST",
						"CurlSmoke1",
						"low",
						0,
						650,
						4.5,
						STEAM,
						"outCubic",
						"linearOut",
						{ count = 3, lifetime = 0.65, speed_range = { 1, 4 }, spread = 80, emit_dir = "Top", neon = false }
					),
					em(
						"steam_ring",
						"RING",
						"Ripple",
						"low",
						0,
						420,
						4.3,
						VIOLET,
						"outCubic",
						"linearOut",
						{ count = 1, lifetime = 0.42, neon = true, emit_dir = "Top", orient = "VelocityPerpendicular" }
					),
				},
			},
			M.pop("steam_target", "C07_EmberBloom2", STEAM, 2.45, "Ember", STEAM, 4),
			curse("grudge", 3.1, 1200),
			omen(),
			curse("omen_target", 3.8, 1600),
		},
		merge = B.merge("r10", VIOLET, HOT, "PipEyeGlyph"),
		summon = B.summon("r10", EYE, "CrystalShard"),
	},
}
