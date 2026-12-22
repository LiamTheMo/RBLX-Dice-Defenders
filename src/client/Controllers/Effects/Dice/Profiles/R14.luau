--!strict
-- Duskveil: violet seals and layered shadow fields around the actual zone.
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local dusk = { "#D5AFFF", "#8C40DF", "#231337" }
local config = { ramp = dusk, glint = "#C6B7FF", ring = "RingDash", mote = "Sparkle4" }

local function seal(name: string, size: number)
	return F.beat(name, 650, {
		G.plate(name .. "_seal", "DiamondSigil", "low", 0, 600, size, dusk, 75, { anchor = "ground" }),
		G.flash(name .. "_star", "Star4", "low", 40, size * 0.5, dusk),
		G.burst(name .. "_flecks", "ThinStreak", "full", 80, 0.4, 4, 8, 0.7, dusk, {
			emit_dir = "Top", spread = 18, orient = "VelocityParallel", squash = -0.5, rot = { 0, 0 }, rot_speed = { 0, 0 },
		}),
	})
end
local function field(name: string, dur: number)
	local beat = F.zone(
		name,
		"RingThin",
		"DiamondSigil",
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
	if name == "nightfall_field" then
		-- A second counter-rotating veil keeps the field readable after the crest fades.
		table.insert(beat.layers, G.plate("nightfall_veil", "W1WindRing", "full", 180, 1800, 11.7, dusk, 65, {
			dur_ms = dur - 180, rate = 0.72, size_start = 8.5, speed = 0.01,
			alpha_keys = { { 0, 1 }, { 0.23, 0.48 }, { 0.78, 0.62 }, { 1, 1 } },
		}))
	end
	return beat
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
					"E02_MirrorDiamond2",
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
					"W1WindRing",
					"low",
					0,
					1700,
					4.9,
					dusk,
					-25,
					{ rate = 0.6, count = 0, att_offset = { 0, -1.8, 0 } }
				),
				G.stream("idle_mist", "SMOKE-DUST", "CurlSmoke1", "full", 0, 2000, 1.6, 0.7, 2.3, dusk, {
					lifetime = 1.1, spread = 65, emit_dir = "Top", att_offset = { 0, -1.65, 0 },
					shape = "Disc", shape_style = "Surface", rot_speed = { -35, 35 },
					alpha_keys = { { 0, 1 }, { 0.35, 0.52 }, { 1, 1 } },
				}),
			},
		},
		fire = seal("fire", 1.8),
		flight = F.flight("SoftGlow", "Wisp2", "RingThin", dusk, 0, 0.34),
		hit = F.hits("DiamondSigil", "W1WindRing", "ThinStreak", dusk),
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
