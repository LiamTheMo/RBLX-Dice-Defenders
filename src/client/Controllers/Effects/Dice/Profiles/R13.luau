--!strict
-- Hemobow: crimson piercing shots, blood pools and a falling comet.
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local red = { "#F1C5BF", "#C42D42", "#530C21" }
local config = { ramp = red, glint = "#F1C5BF", ring = "RingThin", mote = "BloodBead" }

local function arrow()
	local beat = F.flight("ArrowStreak", "ThinStreak", "BloodBead", red, 0, 0.28)
	local tip = beat.layers[1]
	tip.aim, tip.emit_dir, tip.spread, tip.orient = true, "Front", 0, "VelocityParallel"
	tip.speed, tip.squash = 0.2, -0.42
	return beat
end

local function shot(name: string, size: number, width: number)
	return F.beat(name, 400, {
		F.link(name .. "_line", red, width, 320),
		G.flash(name .. "_tip", "Star4", "low", 0, size, red),
		G.burst(
			name .. "_drops",
			"PipFangDrops",
			"full",
			40,
			0.35,
			4,
			5,
			0.45,
			red,
			{ emit_dir = "Bottom", spread = 50, accel = { 0, -18, 0 }, drag = 2, neon = false }
		),
	})
end

local R13 = {
	schema = 2,
	id = "R13",
	name = "Hemobow",
	palette = { hot = red[1], mid = red[2], cool = red[3] },
	moveBeats = { beam = { 1, 2 }, charge = { 3 }, pool = { 4 }, comet = { 5, 6 } },
	beats = {
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.stream(
					"idle_embers",
					"SPARKS",
					"Chip",
					"low",
					0,
					2000,
					1.5,
					0.4,
					0.36,
					red,
					{ lifetime = 1, emit_dir = "Top", att_offset = { 0, 1.7, 0 }, neon = false }
				),
				G.plate(
					"idle_oath",
					"RingThin",
					"low",
					0,
					1600,
					5.1,
					red,
					40,
					{ rate = 0.6, count = 0, att_offset = { 0, -1.8, 0 } }
				),
			},
		},
		fire = F.beat("fire", 250, {
			G.flash("fire_tip", "Star4", "low", 0, 1.9, red, { att_offset = { 0, 1.4, 0 } }),
			G.burst("fire_flecks", "Chip", "full", 0, 0.25, 3, 3, 0.3, red),
		}),
		flight = arrow(),
		hit = F.hits("Star4", "RingThin", "PipFangDrops", red),
		ability = {
			shot("piercing_arrow", 2.4, 0.24),
			shot("piercing_follow", 1.9, 0.18),
			shot("charged_arrow", 3.8, 0.48),
			F.zone(
				"blood_pool",
				"RingThin",
				"RingDash",
				red,
				3000,
				32,
				G.stream(
					"pool_drops",
					"SPARKS",
					"BloodBead",
					"full",
					0,
					3000,
					3,
					0.6,
					0.45,
					red,
					{ emit_dir = "Top", lifetime = 0.6 }
				)
			),
			F.beat("comet_launch", 550, {
				G.ring("comet_charge", "RingThick", "low", 0, 450, 6.2, red),
				G.flash("comet_flare", "Flare", "low", 140, 4.4, red),
				G.burst("comet_fragments", "BloodBead", "full", 100, 0.45, 8, 9, 0.65, red),
			}),
			shot("comet_hit", 4.2, 0.45),
		},
		merge = G.merge("r13", "R", config),
		summon = G.summon("r13", "R", config),
	},
}
return R13
