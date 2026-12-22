--!strict
-- M06 Growth (Mythic, World 3), schema 2: living seed. Two broad leaves unfurl from the die, leaves and gold pollen climb
-- off it. `merge` is also the board transform beat (the 30 s sprout into a new die with one more pip).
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
		flare = {
			every = 10,
			beat = {
				em("idle_flare_bloom", "CORE", "BladeRose", "low", 0, 700, 4.2, GOLDS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.7,
					size_start = 0.8,
					att_offset = { 0, 2.8, 0 },
					rot_speed = { 45, 45 },
					neon = true,
				}),
			},
		},
		layers = {
			M.steady("idle_leaf_l", "CORE", "C08_Leaf3", "low", 4.6, LEAVES, { -2.3, 1.1, 0.6 }, 0.15, false, 0, {
				rot = { 35, 35 },
			}),
			M.steady("idle_leaf_r", "CORE", "C08_Leaf3", "full", 4.6, LEAVES, { 2.3, 1.1, 0.6 }, 0.15, false, 0, {
				rot = { -35, -35 },
			}),
			M.stream("idle_leaves", "SPARKS", "Leaf", "low", 0.9, LEAVES, 5, 1.4, 2.4, {
				spread = 40,
				rot_speed = { -90, 90 },
				att_offset = { 0, 0.4, 0 },
			}),
			M.stream("idle_pollen", "SPARKS", "ManaMote", "full", 0.8, GOLDS, 6, 1.4, 1.6, {
				spread = 90,
				att_offset = { 0, 0.8, 0 },
			}),
			M.stream("idle_petals", "CORE", "BladeRose", "full", 1.1, GOLDS, 2, 1.5, 1.2, {
				spread = 30,
				att_offset = { 0, 2.2, 0 },
			}),
			M.pool("idle_pool", 9, ROOTS),
		},
	},
	fire = M.fire("m06", LEAVES, "Leaf", M06.muzzleOffset),
	flight = M.flight("m06", "C08_Leaf3", "L01_SpeedBundle2", "Leaf", LEAVES, GOLDS),
	hit = {
		normal = hit("", 1, 8),
		heavy = hit("_heavy", 1.25, 10),
		boss = hit("_boss", 1.7, 12),
	},
	ability = {
		{ -- [1] thorn (RING + SPARKS, 0.55 s): a thorn ring bites the ground around the target
			name = "thorn",
			dur_ms = 550,
			layers = {
				G.flat("th_ring", "KA_ThornRing", "low", 0, 500, 14, LEAVES, 3, 60, { att_offset = { 0, 0.2, 0 } }),
				G.burst("th_thorns", "Spike", "full", 0, 400, 10, 8, 16, LEAVES, { att_offset = { 0, 0.4, 0 } }),
			},
		},
		{ -- [2] spore (GLOW + SPARKS, 0.8 s): a fat seed pod pops into a pollen cloud
			name = "spore",
			dur_ms = 800,
			layers = {
				pop("sp_cloud", "GLOW", "CurlSmoke1", 0, 750, 14, LEAVES, { att_offset = { 0, 1.4, 0 } }),
				G.burst(
					"sp_pollen",
					"ManaMote",
					"full",
					0,
					700,
					20,
					6,
					18,
					GOLDS,
					{ drag = 3, att_offset = { 0, 1.4, 0 } }
				),
			},
		},
		{ -- [3] wildbloom a (CORE + RING, 0.7 s): the die roots and throws open a flower
			name = "wildbloom",
			dur_ms = 700,
			layers = {
				pop(
					"wb_flower",
					"CORE",
					"BladeRose",
					0,
					650,
					8,
					GOLDS,
					{ rot_speed = { 90, 90 }, att_offset = { 0, 2.6, 0 } }
				),
				G.flat("wb_roots", "KA_CrackNet", "low", 0, 650, 11, ROOTS, 3, 0, { att_offset = { 0, -1, 0 } }),
			},
		},
		{ -- [4] wildbloom b (CORE + SPARKS, 0.55 s): blooms on every enemy hit (small: many can play at once)
			name = "wildbloom_hit",
			dur_ms = 550,
			layers = {
				pop("wh_bud", "CORE", "BladeRose", 0, 450, 3.6, LEAVES, { att_offset = { 0, 1, 0 } }),
				G.burst("wh_leaves", "Leaf", "full", 80, 420, 5, 5, 12, LEAVES, { att_offset = { 0, 1, 0 } }),
			},
		},
		{ -- [5] harvest a (CORE + SPARKS + RING, 0.8 s): ULTIMATE, pollen is drawn into the die
			name = "harvest_gather",
			dur_ms = 800,
			layers = {
				G.pull(
					"hg_pull",
					"SPARKS",
					"ManaMote",
					"full",
					0,
					700,
					1.2,
					GOLDS,
					20,
					8,
					16,
					{ att_offset = { 0, 1.4, 0 } }
				),
				pop("hg_seed", "CORE", "SoftGlow", 200, 550, 6, GOLDS, { att_offset = { 0, 1.4, 0 } }),
				G.flat("hg_ring", "KA_ThornRing", "low", 0, 700, 9, ROOTS, 2, 200, { att_offset = { 0, -1, 0 } }),
			},
		},
		{ -- [6] harvest b (TRAIL + SPARKS, 0.9 s): ULTIMATE, vines and leaves rush down the lane
			name = "harvest_vines",
			dur_ms = 900,
			layers = {
				em("hv_vine", "TRAIL", "L01_SpeedBundle2", "low", 0, 800, 9, LEAVES, "outCubic", "linearOut", {
					count = 1,
					rate = 24,
					lifetime = 0.35,
					speed = 50,
					size_start = 4,
					squash = -0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.4, -1 },
					neon = true,
				}),
				G.burst("hv_leaves", "Leaf", "full", 0, 800, 18, 18, 36, LEAVES, {
					emit_dir = "Front",
					spread = 30,
					att_offset = { 0, 0.8, -1 },
				}),
			},
		},
		{ -- [7] harvest c (CORE + SPARKS + FLASH + RING, 0.9 s): ULTIMATE, the whole lane bursts into bloom
			name = "harvest_bloom",
			dur_ms = 900,
			layers = {
				pop(
					"hb_flower",
					"CORE",
					"BladeRose",
					0,
					850,
					14,
					GOLDS,
					{ rot_speed = { 60, 60 }, att_offset = { 0, 4, 0 } }
				),
				G.burst(
					"hb_petals",
					"C08_Leaf3",
					"full",
					0,
					850,
					22,
					14,
					30,
					LEAVES,
					{ drag = 3, att_offset = { 0, 3, 0 } }
				),
				pop("hb_flash", "FLASH", "StarBurst", 0, 260, 9, GOLDS, { att_offset = { 0, 3, 0 } }),
				G.flat("hb_thorns", "KA_ThornRing", "low", 0, 750, 20, LEAVES, 4, 40, { att_offset = { 0, 0.2, 0 } }),
			},
		},
	},
	-- Transform / merge: a shoot bursts up out of the die and leaves fall off the new one.
	merge = {
		dur_ms = 700,
		layers = {
			pop(
				"mg_bloom",
				"CORE",
				"BladeRose",
				150,
				450,
				5.4,
				GOLDS,
				{ rot_speed = { 200, 200 }, att_offset = { 0, 2.2, 0 } }
			),
			G.burst("mg_shoots", "Leaf", "full", 0, 500, 14, 10, 20, LEAVES, {
				emit_dir = "Top",
				spread = 35,
				att_offset = { 0, 0.2, 0 },
			}),
			G.flat("mg_ring", "KA_ThornRing", "low", 0, 500, 8, LEAVES, 2, 180, { att_offset = { 0, -1, 0 } }),
		},
	},
	summon = {
		dur_ms = 600,
		layers = {
			pop("sm_seed", "CORE", "C08_Leaf3", 0, 550, 6, LEAVES, { att_offset = { 0, 2, 0 } }),
			G.burst("sm_pollen", "ManaMote", "full", 0, 500, 10, 4, 10, GOLDS, { att_offset = { 0, 0.6, 0 } }),
			G.flat("sm_roots", "KA_CrackNet", "low", 0, 550, 7, ROOTS, 2, 0, { att_offset = { 0, -1, 0 } }),
		},
	},
}

M.fit(M06)

return M06
