--!strict
-- M06 Growth (Mythic, World 3), schema 2: living seed. Two broad leaves beat behind the die, vines wind round it and grass and
-- flowers grow at its foot (props: tools/gen_joker_growth_props.py, motion: ClipData/M06, mockups: Assets/Models/Dice/_overhaul_v3/
-- W3/M06_Growth/vfx_concept*.png). `merge` is also the board transform beat (the 30 s sprout into a new die with one more pip).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local em = B.em

local M06 = {}

local GREEN, PALE, DEEP, DARK, GOLD = "#4FD16A", "#E5FFC9", "#14662F", "#0B2E17", "#FFD45A"
local LEAVES = { PALE, GREEN, DEEP }
local GOLDS = { "#FFF4CF", GOLD, "#A8701A" }
local ROOTS = { GREEN, DEEP, DARK }
local LIMES = { "#F6FFD8", "#C6F556", GREEN }

local function pop(
	id: string,
	role: string,
	tex: string,
	at: number,
	life: number,
	size: number,
	ramp: { string },
	o: { [string]: any }?
)
	return G.pop(id, role, tex, "full", at, life, size, ramp, size * 0.3, o)
end

local function hit(sfx: string, k: number, chips: number)
	return H.hit("m06", sfx, k, chips, {
		flash = "StarFine",
		chip = "Leaf",
		chipNeon = true,
		hot = GOLDS,
		ramp = LEAVES,
		third = function(s, kk)
			return em(
				"m06_hit_thorns" .. s,
				"CORE",
				"KA_SpikeFan",
				"low",
				0,
				300,
				4.4 * kk,
				LEAVES,
				"outCubic",
				"decay",
				{
					count = 1,
					lifetime = 0.3,
					size_start = 1.2 * kk,
					neon = true,
				}
			)
		end,
	})
end

M06.schema = 2
M06.muzzleOffset = { 0, 1.6, -2.08 }
M06.id = "M06"
M06.name = "Growth"
M06.palette = { hot = PALE, mid = GREEN, cool = DEEP }
M06.moveBeats = {
	thorn = { 1 },
	spore = { 2 },
	wildbloom = { 3, 4 },
	harvest = { 5, 6, 7 },
}
M06.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		clip = "M06_idle",
		flare = {
			every = 10,
			beat = {
				em("idle_flare_bloom", "CORE", "BladeRose", "low", 0, 700, 4.2, GOLDS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.7,
					size_start = 0.8,
					att_offset = { 0, 3.2, 0 },
					rot_speed = { 45, 45 },
					neon = true,
				}),
			},
		},
		layers = {
			M.prop("idle", "wings", "CORE", "GrowWings", "low", 2000),
			M.prop("idle", "vines", "CORE", "GrowVines", "low", 2000),
			M.prop("idle", "garden", "CORE", "GrowGarden", "full", 2000),
			M.stream("idle_leaves", "SPARKS", "Leaf", "full", 0.8, LIMES, 4, 1.5, 2, {
				spread = 60,
				rot_speed = { -90, 90 },
				att_offset = { 0, 0.4, 0 },
			}),
			M.stream("idle_pollen", "SPARKS", "ManaMote", "full", 0.6, GOLDS, 5, 1.5, 1.6, {
				spread = 90,
				att_offset = { 0, -0.6, 0 },
			}),
			M.stream("idle_glints", "SPARKS", "Sparkle4", "full", 0.7, GOLDS, 3, 1.4, 1.8, {
				spread = 60,
				att_offset = { 0, 2.4, 0 },
			}),
			M.stream("idle_petals", "SPARKS", "C08_Leaf3", "full", 0.7, LIMES, 2, 1.5, 1.2, {
				spread = 120,
				rot_speed = { -60, 60 },
				att_offset = { 0, 1.2, 0 },
			}),
			M.pool("idle_pool", 9, { "#A6E84A", GREEN, DEEP }),
		},
	},
	fire = M.fire("m06", LEAVES, "Leaf", M06.muzzleOffset),
	flight = (function()
		local beat = M.flight("m06", "SoftGlow", "StreakRev", "Leaf", LIMES, GOLDS) :: { [string]: any }
		beat.clip = "M06_flight"
		beat.layers[1].tier = "full" -- Low keeps the seed itself
		table.insert(beat.layers, M.prop("fl", "seed", "CORE", "GrowBolt", "low", 350))
		table.insert(beat.layers, M.ribbon("fl", "seed", LIMES[2], GREEN, 0.6, 0.25, 350))
		return beat
	end)(),
	hit = {
		normal = hit("", 1, 8),
		heavy = hit("_heavy", 1.25, 10),
		boss = hit("_boss", 1.7, 12),
	},
	ability = {
		{ -- [1] thorn (CORE + RING + SPARKS, 0.9 s): a crown of thorns bursts out of the ground round the target
			name = "thorn",
			dur_ms = 900,
			clip = "M06_thorn",
			layers = {
				M.prop("th", "thorns", "CORE", "GrowThorns", "low", 900),
				G.flat("th_cracks", "KA_CrackNet", "low", 0, 800, 16, LIMES, 5, 0, { att_offset = { 0, 0.2, 0 } }),
				G.burst("th_leaves", "Leaf", "full", 60, 500, 12, 8, 18, LIMES, {
					size_studs = { 0.7, 0.7, 0.7 },
					att_offset = { 0, 1, 0 },
				}),
			},
		},
		{ -- [2] spore (CORE + GLOW + SPARKS, 1.1 s): a seed pod swells and pops over the target, sprouts come up under the pollen
			name = "spore",
			dur_ms = 1100,
			clip = "M06_spore",
			layers = {
				M.prop("sp", "pod", "CORE", "GrowPod", "low", 1100),
				M.prop("sp", "sprouts", "CORE", "GrowSprouts", "low", 1100),
				pop("sp_puff", "GLOW", "SoftGlow", 540, 450, 13, LIMES, { att_offset = { 0, 4, 0 } }),
				G.burst("sp_pollen", "ManaMote", "full", 560, 540, 22, 8, 20, GOLDS, {
					drag = 3,
					size_studs = { 0.6, 0.6, 0.6 },
					att_offset = { 0, 4, 0 },
				}),
			},
		},
		{ -- [3] wildbloom a (CORE + GLOW + SPARKS, 0.95 s): the die roots and opens as the heart of a flower
			name = "wildbloom",
			dur_ms = 950,
			clip = "M06_wildbloom",
			layers = {
				M.prop("wb", "bloom", "CORE", "GrowBlossom", "low", 950),
				M.prop("wb", "roots", "CORE", "GrowRoots", "low", 950),
				M.shaft("wb_shaft", "full", 0, 700, 13, LIMES, -1.9),
				G.burst("wb_pollen", "Sparkle4", "full", 200, 650, 12, 8, 18, GOLDS, { att_offset = { 0, 1.6, 0 } }),
			},
		},
		{ -- [4] wildbloom b (CORE + SPARKS, 0.7 s): a small flower opens under every enemy hit (many can play at once)
			name = "wildbloom_hit",
			dur_ms = 700,
			clip = "M06_wildbloom_hit",
			layers = {
				M.prop("wh", "bloom", "CORE", "GrowBlossom", "low", 700, { anchor = "ground" }),
				G.burst("wh_pollen", "ManaMote", "full", 100, 450, 5, 5, 12, GOLDS, { att_offset = { 0, 0.6, 0 } }),
			},
		},
		{ -- [5] harvest a (CORE + SPARKS + RING, 0.95 s): ULTIMATE, the die takes root and a seed of light forms over it
			name = "harvest_gather",
			dur_ms = 950,
			clip = "M06_harvest_gather",
			layers = {
				M.prop("hg", "roots", "CORE", "GrowRoots", "low", 950),
				M.prop("hg", "seed", "CORE", "GrowBud", "low", 950),
				M.prop("hg", "twist", "CORE", "GrowTwist", "full", 950),
				G.pull(
					"hg_pull",
					"SPARKS",
					"ManaMote",
					"full",
					0,
					800,
					1,
					GOLDS,
					20,
					8,
					16,
					{ att_offset = { 0, 4.6, 0 } }
				),
				M.shaft("hg_shaft", "full", 150, 750, 13, LIMES, -1.9),
			},
		},
		{ -- [6] harvest b (CORE + SPARKS + TRAIL, 1.1 s): ULTIMATE, a wave of thorned vines races down the lane
			name = "harvest_vines",
			dur_ms = 1100,
			clip = "M06_harvest_vines",
			layers = {
				M.prop("hv", "bramble", "CORE", "GrowBramble", "low", 1100, { anchor = "ground" }),
				M.prop("hv", "runner", "CORE", "GrowBramble", "full", 1100, { anchor = "ground" }),
				em("hv_streak", "TRAIL", "StreakRev", "full", 0, 700, 10, LIMES, "outCubic", "linearOut", {
					count = 1,
					rate = 22,
					lifetime = 0.35,
					speed = 60,
					size_start = 5,
					squash = -0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.4, -1 },
					neon = true,
				}),
				G.burst("hv_leaves", "Leaf", "low", 60, 850, 16, 20, 42, LIMES, {
					emit_dir = "Front",
					spread = 28,
					drag = 1.5,
					size_studs = { 0.9, 0.9, 0.9 },
					att_offset = { 0, 1, -1 },
				}),
			},
		},
		{ -- [7] harvest c (CORE + GLOW + RING + SPARKS, 1.4 s): ULTIMATE, one gigantic flower opens over the lane
			name = "harvest_bloom",
			dur_ms = 1400,
			clip = "M06_harvest_bloom",
			layers = {
				M.prop("hb", "flower", "CORE", "GrowBlossom", "low", 1400),
				M.prop("hb", "bud", "CORE", "GrowBud", "full", 1400),
				M.prop("hb", "sprouts", "CORE", "GrowSprouts", "full", 1400),
				M.shaft("hb_shaft", "full", 0, 1100, 17, LIMES, 0),
				G.flat("hb_seal", "BloomSeal", "low", 100, 1000, 30, LIMES, 6, 40, { att_offset = { 0, 0.25, 0 } }),
				G.burst("hb_petals", "C08_Leaf3", "full", 250, 1050, 24, 14, 30, LIMES, {
					drag = 3,
					size_studs = { 1.1, 1.1, 1.1 },
					att_offset = { 0, 6, 0 },
				}),
			},
		},
	},
	-- Transform / merge: two thick vines wind up round the die and a leaf crown opens over it.
	merge = {
		dur_ms = 950,
		clip = "M06_merge",
		layers = {
			M.prop("mg", "twist", "CORE", "GrowTwist", "low", 950),
			M.prop("mg", "bloom", "CORE", "GrowBlossom", "low", 950),
			M.shaft("mg_shaft", "full", 250, 600, 13, LIMES, -1.9),
			G.flat("mg_ring", "BloomSeal", "full", 100, 700, 10, GOLDS, 3, 90, { att_offset = { 0, -1.6, 0 } }),
			G.burst("mg_leaves", "Leaf", "full", 350, 550, 14, 8, 18, LIMES, {
				size_studs = { 0.7, 0.7, 0.7 },
				att_offset = { 0, 2.4, 0 },
			}),
		},
	},
	summon = {
		dur_ms = 1000,
		clip = "M06_summon",
		layers = {
			M.prop("sm", "seed", "CORE", "GrowSeed", "low", 1000),
			M.prop("sm", "bloom", "CORE", "GrowBlossom", "low", 1000),
			M.shaft("sm_shaft", "full", 150, 750, 14, LIMES, -1.9),
			G.burst("sm_leaves", "Leaf", "full", 250, 600, 12, 6, 14, LIMES, {
				size_studs = { 0.7, 0.7, 0.7 },
				att_offset = { 0, 0, 0 },
			}),
		},
	},
}

M.fit(M06)

return M06
