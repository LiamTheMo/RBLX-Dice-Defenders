--!strict
-- Taiko: a red and gold drum impulse, timed shockwaves, and rhythmic row haste.
local B = require(script.Parent.Parent.W1CommonsBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em
local GOLD, ORANGE, RED = "#FFD36D", "#F2A347", "#C93D26"
local RAMP = { GOLD, ORANGE, RED }
local HOT = { GOLD, GOLD, ORANGE }
local FLOOR = { 0, -1.9, 0 }

local function pulse(id: string, tex: string, at: number, dur: number, size: number, ground: boolean?)
	return G.ring(id, tex, "low", at, dur, size, RAMP, {
		anchor = if ground then "ground" else nil, light_emission = 0.35,
	})
end

local function victim(id: string, size: number, n: number)
	return {
		name = id, dur_ms = 400,
		layers = {
			pulse(id .. "_ring", "Ripple", 0, 350, size, true),
			G.burst(id .. "_sparks", "Sparkle4", "full", 0, 0.3, n, 7, 0.4, RAMP, { neon = false }),
			G.flash(id .. "_hit", "Star4", "low", 0, size * 0.42, HOT, { light_emission = 0.4 }),
		},
	}
end

local function merge()
	local beat = G.merge("r07", "R", { ramp = RAMP, glint = GOLD, ring = "TickRing", mote = "Chip" })
	table.insert(beat.layers, G.flash("r07_merge_cross", "CounterX", "low", 60, 2.6, HOT, {
		att_offset = { 0, 2.25, 0 }, light_emission = 0.35,
	}))
	return beat
end

return {
	schema = 2, id = "R07", name = "Taiko",
	palette = { hot = GOLD, mid = ORANGE, cool = RED },
	muzzleOffset = { 0, 2.05, 0 },
	moveBeats = { bomb = { 1 }, finale = { 2, 3 }, cadence = { 4 }, encore = { 5 }, tempo = { 6 }, score = { 7, 8 } },
	beats = {
		idle = {
			dur_ms = 2000, loop = true,
			layers = {
				em("idle_ring", "RING", "RingDash", "low", 0, 2000, 4.5, RAMP, "snap", "linearOut", {
					rate = 0.5, lifetime = 2, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
					att_offset = FLOOR, alpha_keys = { { 0, 0.95 }, { 0.25, 0.55 }, { 0.75, 0.55 }, { 1, 0.95 } },
					hold = true, light_emission = 0.25,
				}),
				em("idle_pips", "SPARKS", "Star4", "low", 0, 2000, 0.4, HOT, "snap", "linearOut", {
					rate = 2, lifetime = 0.8, speed = 0.9, emit_dir = "Top", spread = 50,
					att_offset = { 0, 2, 0 }, alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					hold = true, light_emission = 0.3,
				}),
			},
		},
		fire = {
			dur_ms = 220, layers = {
				G.flash("fire_drum", "Star4", "low", 0, 1.8, HOT, { att_offset = { 0, 2.05, 0 }, light_emission = 0.4 }),
				pulse("fire_wave", "RingThin", 0, 180, 3.0, false),
			},
		},
		flight = {
			dur_ms = 400, layers = {
				em("fl_head", "CORE", "HardGlow", "low", 0, 400, 1.3, RAMP, "snap", "linearOut", {
					count = 1, lifetime = 0.4, locked_to_part = true, size_start = 1.3,
					alpha_keys = { { 0, 0.05 }, { 0.9, 0.08 }, { 1, 1 } }, light_emission = 0.3,
				}),
				{ id = "fl_trail", role = "TRAIL", kind = "trail", tier = "low", start_ms = 0, dur_ms = 400,
					lifetime = 0.10, curves = { size = "linearOut", alpha = "linearOut" },
					colors = { ORANGE, RED }, size_studs = { 0.5, 1, 1 }, count = 0 },
				em("fl_rim", "CORE", "WarChantRing", "full", 0, 400, 1.6, HOT, "snap", "linearOut", {
					count = 1, lifetime = 0.4, size_start = 1.6, locked_to_part = true, light_emission = 0.4,
					alpha_keys = { { 0, 0 }, { 0.85, 0.08 }, { 1, 1 } }, rot_speed = { 130, 130 },
				}),
				em("fl_beats", "SPARKS", "RingThin", "full", 0, 400, 1.4, RAMP, "snap", "linearOut", {
					count = 1, rate = 12, lifetime = 0.15, speed = 1, emit_dir = "Back", aim = true,
					orient = "VelocityPerpendicular", size_start = 0.9, light_emission = 0.35,
				}),
			},
		},
		hit = { normal = victim("normal", 3, 3), heavy = victim("heavy", 3.8, 5), boss = victim("boss", 5, 7) },
		ability = {
			{
				name = "bomb", dur_ms = 400, layers = {
					pulse("bomb_ring", "Ripple", 0, 350, 12, true),
					G.burst("bomb_chips", "Chip", "full", 0, 0.35, 5, 6, 0.5, RAMP, { neon = false }),
				},
			},
			{
				name = "finale", dur_ms = 650, layers = {
					pulse("finale_inner", "Shockwave", 0, 400, 24, true),
					pulse("finale_outer", "RingDash", 120, 480, 18, true),
					G.flash("finale_drum", "Star4", "full", 0, 3, HOT, { att_offset = { 0, 2, 0 }, light_emission = 0.3 }),
				},
			},
			victim("finale_victim", 3.5, 4),
			{
				name = "cadence", dur_ms = 550, layers = {
					G.flash("cadence_tick", "SpeedChevron", "low", 0, 1.6, HOT, { att_offset = { 0, 2.8, 0 }, light_emission = 0.35 }),
					G.burst("cadence_chips", "Sparkle4", "full", 0, 0.5, 4, 2, 0.35, RAMP, { att_offset = { 0, 2.1, 0 }, emit_dir = "Top" }),
				},
			},
			{
				name = "encore", dur_ms = 400, layers = {
					pulse("encore_ring", "TickRing", 0, 380, 12, true),
					G.flash("encore_tone", "Star4", "low", 0, 1.6, HOT, { light_emission = 0.3 }),
				},
			},
			{
				name = "tempo", dur_ms = 6000, layers = {
					em("tempo_chevrons", "SPARKS", "SpeedChevron", "low", 0, 6000, 2.0, HOT, "snap", "linearOut", {
						count = 1, rate = 1.2, lifetime = 1.2, speed = 0.5, emit_dir = "Top", att_offset = { 0, 4.0, -1.4 },
						alpha_keys = { { 0, 0.2 }, { 0.2, 0.1 }, { 0.8, 0.25 }, { 1, 1 } }, light_emission = 0.4,
					}),
				},
			},
			{
				name = "score", dur_ms = 850, layers = {
					pulse("score_first", "RingThin", 0, 350, 16, true),
					pulse("score_second", "RingDash", 200, 350, 19, true),
					G.ring("score_third", "Shockwave", "full", 400, 450, 22, RAMP, { anchor = "ground", light_emission = 0.3 }),
				},
			},
			{
				name = "score_victim", dur_ms = 700, layers = {
					G.flash("score_hit1", "Star4", "low", 0, 2.4, HOT),
					G.flash("score_hit2", "Star4", "low", 200, 2.6, HOT),
					G.flash("score_hit3", "StarBurst", "low", 400, 3.2, RAMP),
					G.burst("score_chip", "Chip", "full", 400, 0.3, 5, 4, 0.5, RAMP, { neon = false }),
				},
			},
		},
		merge = merge(),
		summon = G.summon("r07", "R", { ramp = RAMP, mote = "Sparkle4" }),
	},
}
