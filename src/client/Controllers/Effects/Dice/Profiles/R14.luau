--!strict
-- Duskveil: violet seals and layered shadow fields around the actual zone.
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local dusk = { "#C6B7FF", "#6E5BD4", "#231337" }
local config = { ramp = dusk, glint = "#C6B7FF", ring = "RingDash", mote = "Sparkle4" }

local function seal(name: string, size: number)
	return F.beat(name, 650, {
		G.plate(name .. "_seal", "RingDash", "low", 0, 600, size, dusk, 75, { anchor = "ground" }),
		G.flash(name .. "_star", "Star4", "low", 40, size * 0.5, dusk),
		G.burst(name .. "_flecks", "Sparkle4", "full", 80, 0.4, 4, 4, 0.45, dusk),
	})
end
local function field(name: string, dur: number)
	return F.zone(
		name,
		"RingThin",
		"RingDash",
		dusk,
		dur,
		-35,
		G.stream(
			name .. "_mist",
			"GLOW",
			"CurlSmoke1",
			"full",
			0,
			dur,
			3,
			1.2,
			3.6,
			dusk,
			{
				emit_dir = "Top",
				lifetime = 0.9,
				spread = 90,
				rot_speed = { -30, 40 },
				shape = "Disc",
				shape_style = "Surface",
				alpha_keys = { { 0, 0.6 }, { 0.4, 0.4 }, { 1, 1 } },
			}
		)
	)
end
local R14 = {
	schema = 2,
	id = "R14",
	name = "Duskveil",
	palette = { hot = dusk[1], mid = dusk[2], cool = dusk[3] },
	moveBeats = { drop = { 1 }, hush = { 2 }, dim = { 3 }, fold = { 4 }, wide = { 5 }, nightfall = { 6, 7 } },
	beats = {
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.stream(
					"idle_dust",
					"SPARKS",
					"Sparkle4",
					"low",
					0,
					2000,
					1.4,
					0.4,
					0.35,
					dusk,
					{ lifetime = 1, emit_dir = "Top", att_offset = { 0, 1.6, 0 } }
				),
				G.plate(
					"idle_shadow",
					"RingDash",
					"full",
					0,
					1700,
					3.6,
					dusk,
					-25,
					{ rate = 0.6, count = 0, att_offset = { 0, -1.8, 0 } }
				),
			},
		},
		fire = seal("fire", 1.8),
		flight = F.flight("SoftGlow", "ThinStreak", "Sparkle4", dusk, 0, 0.34),
		hit = F.hits("Star4", "RingDash", "Sparkle4", dusk),
		ability = {
			field("drop", 3000),
			seal("hush", 4.2),
			seal("dim", 4.5),
			seal("fold", 3.6),
			field("wide", 4000),
			seal("nightfall_cast", 6.2),
			field("nightfall_field", 8000),
		},
		merge = G.merge("r14", "R", config),
		summon = G.summon("r14", "R", config),
	},
}
return R14
