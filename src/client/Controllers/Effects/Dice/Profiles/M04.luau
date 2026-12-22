--!strict
-- M04 Twin Void (Mythic, World 4), schema 2, identity build (docs/DICE_IDENTITY_VFX.md M04, docs/DICE_IDENTITY_VFX_BUILD_MYTHIC.md).
-- Indigo and rose satellites orbit above a diamond path. Collision flashes violet.
-- Rift and the evolved Collapse scar use the server zone, independent of enemy movement.
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local em = B.em

local M04 = {}

local BLU, RED, VIO, ICE, PINK, NAVY, PALEV =
	"#695AFF", "#F32677", "#B845F0", "#C1C9FF", "#F25FB5", "#281263", "#FDE4FC"
local BLUES = { ICE, BLU, NAVY }
local REDS = { PINK, RED, "#7A1020" }
local VIOS = { PALEV, VIO, "#3A1A80" }
local WHITEV = { "#FFFFFF", PALEV, VIO }
local SHELL = { ICE, BLU, VIO }

-- Orbiting orb: a neon Fx_Orb on a clip track (motion baked in ClipData/M04); `halo` = glow size around it (FxAnimPlayer).
local function orb(id: string, color: string)
	return {
		id = id,
		role = "CORE",
		kind = "mesh",
		tier = "low",
		start_ms = 0,
		dur_ms = 2000,
		curves = { size = "snap", alpha = "snap" },
		colors = { color },
		size_studs = { 1.7, 1.7, 1.7 },
		count = 0,
		mesh = "Fx_Orb",
		clip_track = id,
		halo = 4.2,
	}
end

local function hit(sfx: string, k: number, chips: number)
	return H.hit("m04", sfx, k, chips, {
		flash = "StarFine",
		chip = "CrystalShard",
		chipNeon = true,
		hot = WHITEV,
		ramp = VIOS,
		third = function(s, kk)
			return em(
				"m04_hit_star" .. s,
				"CORE",
				"M04_DiamondBurst2",
				"low",
				0,
				300,
				4.7 * kk,
				VIOS,
				"outCubic",
				"decay",
				{
					count = 1,
					lifetime = 0.3,
					size_start = 1.2 * kk,
					rot_speed = { 40, 90 },
					neon = true,
				}
			)
		end,
	})
end

-- A camera-facing orb pop of one colour.
local function orbPop(id: string, at: number, life: number, size: number, colors: { string }, o: { [string]: any }?)
	local l: { [string]: any } = { count = 1, lifetime = life / 1000, size_start = size * 0.4, neon = true }
	for k, v in o or {} do
		l[k] = v
	end
	return em(id, "CORE", "L10_Orb3", "full", at, life, size, colors, "outCubic", "decay", l)
end

M04.schema = 2
M04.muzzleOffset = { 0, 1.6, -2.08 } -- front gem on the upper bevel
M04.id = "M04"
M04.name = "Twin Void"
M04.palette = { hot = PALEV, mid = VIO, cool = NAVY }
M04.moveBeats = {
	gather = { 1 },
	red = { 2 },
	purple = { 3, 4 },
	rift = { 5 },
	collapse = { 6, 7, 8, 5 },
}
M04.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		clip = "M04_idle",
		flare = {
			every = 8,
			beat = {
				em("idle_flare_star", "CORE", "M04_DiamondBurst2", "low", 0, 500, 6, VIOS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.5,
					size_start = 1.5,
					att_offset = { 0, 0.4, 0 },
					rot_speed = { 50, 90 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		layers = {
			orb("orb_red", RED),
			orb("orb_blue", BLU),
			M.steady(
				"idle_path",
				"CORE",
				"InfinityLoop",
				"full",
				8.2,
				{ PALEV, VIO, VIO },
				{ 0, 0.4, 0 },
				0.42,
				true,
				0
			),
			M.stream("idle_inflow", "SPARKS", "ThinStreak", "full", 1.6, BLUES, 8, 1.2, 3, {
				spread = 180,
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				orient = "VelocityParallel",
				att_offset = { 0, 0.4, 0 },
			}),
			M.stream("idle_outflow", "SPARKS", "E02_MirrorDiamond2", "full", 0.5, REDS, 6, 1.2, 2.6, {
				spread = 180,
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Outward",
				att_offset = { 0, 0.4, 0 },
			}),
			M.steady("idle_shell", "GLOW", "KA_HexDome", "full", 7, SHELL, { 0, 0.4, 0 }, 0.78, false, -9),
			M.pool("idle_pool", 9, { PINK, VIO, NAVY }),
		},
	},
	fire = M.fire("m04", WHITEV, "M04_SuitDiamond", M04.muzzleOffset),
	flight = M.flight("m04", "L10_Orb3", "StreakRev", "M04_SuitDiamond", REDS, BLUES),
	hit = {
		normal = hit("", 1, 8),
		heavy = hit("_heavy", 1.25, 10),
		boss = hit("_boss", 1.7, 12),
	},
	ability = {
		{ -- [1] gather (RING + SPARKS + CORE, 0.6 s): the blue orb fires and vacuums the lane together: inward streaks over a turning gravity plate (pip 3)
			name = "gather",
			dur_ms = 600,
			layers = {
				G.flat("ga_plate", "GravitySpoke", "low", 0, 550, 7, BLUES, 1.5, -200, { att_offset = { 0, -1.0, 0 } }),
				G.pull("ga_pull", "SPARKS", "ThinStreak", "full", 0, 500, 1.4, BLUES, 14, 10, 18, {
					orient = "VelocityParallel",
					att_offset = { 0, 0.8, 0 },
				}),
				orbPop("ga_orb", 0, 500, 3.2, BLUES, { att_offset = { 0, 1, 0 } }),
			},
		},
		{ -- [2] red (CORE + SPARKS + FLASH, 0.5 s): the red orb fires, a red detonation with outward shards on the target
			name = "red",
			dur_ms = 500,
			layers = {
				em("rd_star", "CORE", "M04_DiamondBurst2", "low", 0, 400, 5, REDS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.4,
					rot_speed = { 30, 80 },
					att_offset = { 0, 1.2, 0 },
					neon = true,
				}),
				G.burst(
					"rd_shards",
					"CrystalShard",
					"full",
					0,
					450,
					12,
					12,
					24,
					REDS,
					{ drag = 4, att_offset = { 0, 1.2, 0 } }
				),
				G.pop("rd_flash", "FLASH", "CK_Burst8", "low", 0, 220, 4, REDS, 1, { att_offset = { 0, 1.2, 0 } }),
			},
		},
		{ -- [3] purple a (CORE + SPARKS, 0.5 s): the blue and red orbs collide in front of the die and merge into a violet orb
			name = "purple_cross",
			dur_ms = 500,
			layers = {
				orbPop("pc_blue", 0, 400, 2.6, BLUES, { tier = "low", emit_dir = "Right", speed = 14, att_offset = { -3, 1, -3 } }),
				orbPop("pc_red", 0, 400, 2.6, REDS, { tier = "low", emit_dir = "Left", speed = 14, att_offset = { 3, 1, -3 } }),
				orbPop("pc_violet", 280, 250, 4, VIOS, { att_offset = { 0, 1, -3 } }),
				G.burst("pc_sparks", "CrystalShard", "full", 250, 250, 10, 6, 14, VIOS, { att_offset = { 0, 1, -3 } }),
			},
		},
		{ -- [4] purple b (CORE + RING + SPARKS + FLASH, 0.7 s): the violet orb bursts on the target: a ring-less shock, a big star
			name = "purple_burst",
			dur_ms = 700,
			layers = {
				em("pb_star", "CORE", "M04_DiamondBurst2", "low", 0, 600, 10, WHITEV, "outCubic", "decay", {
					count = 1,
					lifetime = 0.6,
					size_start = 2,
					rot_speed = { 40, 90 },
					att_offset = { 0, 1.4, 0 },
					neon = true,
				}),
				G.flat("pb_shock", "Shockwave", "low", 0, 500, 14, VIOS, 2, 0, { att_offset = { 0, -1.0, 0 } }),
				G.burst(
					"pb_shards",
					"CrystalShard",
					"full",
					0,
					550,
					14,
					14,
					28,
					VIOS,
					{ drag = 4, att_offset = { 0, 1.4, 0 } }
				),
				G.pop("pb_flash", "FLASH", "M04_DiamondBurst2", "low", 0, 250, 6, WHITEV, 1.5, { att_offset = { 0, 1.4, 0 } }),
			},
		},
		{ -- [5] rift (CORE + SPARKS + GLOW, 2 s per cycle, held 4 s): a dark tear opens on the ground zone, a black split with a violet edge (Evo 1)
			name = "rift",
			dur_ms = 2000,
			loop = true,
			layers = {
				M.steady(
					"rf_tear",
					"CORE",
					"CK_CrackLine",
					"low",
					4.6,
					{ "#0A0414", "#0A0414", "#0A0414" },
					{ 0, 1.4, 0 },
					0.12,
					false,
					0,
					{ neon = false }
				),
				M.steady("rf_edge", "GLOW", "CK_CrackLine", "full", 5.6, VIOS, { 0, 1.4, 0 }, 0.22, false, 0),
				M.stream(
					"rf_sparks",
					"SPARKS",
					"M04_SuitDiamond",
					"full",
					0.5,
					VIOS,
					4,
					1,
					2,
					{ spread = 60, att_offset = { 0, 1.4, 0 } }
				),
			},
		},
		{ -- [6] collapse a (SPARKS + CORE + RING + GLOW, 0.7 s): ULTIMATE, both orbs spiral together above the die and fuse into one violet orb
			name = "collapse_fuse",
			dur_ms = 700,
			layers = {
				G.pull(
					"cf_pull",
					"SPARKS",
					"Streak",
					"full",
					0,
					650,
					1.6,
					VIOS,
					16,
					8,
					16,
					{ orient = "VelocityParallel", att_offset = { 0, 3, 0 } }
				),
				orbPop("cf_blue", 0, 600, 3, BLUES, { emit_dir = "Right", speed = 7, att_offset = { -3, 3, 0 } }),
				orbPop("cf_red", 0, 600, 3, REDS, { emit_dir = "Left", speed = 7, att_offset = { 3, 3, 0 } }),
				G.flat(
					"cf_spiral",
					"Spiral",
					"low",
					0,
					600,
					6,
					VIOS,
					1.5,
					480,
					{ att_offset = { 0, 3, 0 }, orient = "FacingCamera", emit_dir = "Front" }
				),
				em("cf_glow", "GLOW", "M05_Portal2", "low", 300, 400, 8, VIOS, "easeOut", "decay", {
					count = 1,
					lifetime = 0.4,
					size_start = 2,
					att_offset = { 0, 3, 0 },
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [7] collapse b (TRAIL + CORE + SPARKS + FLASH, 0.9 s): ULTIMATE, the full-lane violet beam
			name = "collapse_beam",
			dur_ms = 900,
			layers = {
				em("cb_beam", "TRAIL", "StreakRev", "low", 0, 800, 12, VIOS, "outCubic", "linearOut", {
					count = 1,
					rate = 40,
					lifetime = 0.35,
					speed = 64,
					size_start = 6,
					squash = -0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.8, -1 },
					neon = true,
				}),
				orbPop("cb_orb", 0, 800, 6, WHITEV, { att_offset = { 0, 1, -1.5 } }),
				G.burst(
					"cb_sparks",
					"HardGlow",
					"full",
					0,
					700,
					12,
					14,
					34,
					VIOS,
					{ emit_dir = "Front", spread = 25, att_offset = { 0, 0.8, -1 } }
				),
				G.pop("cb_flash", "FLASH", "Star12", "low", 0, 250, 9, WHITEV, 2, { att_offset = { 0, 1, -1.5 } }),
				B.light("cb_void_light", "full", 0, 650, 19, 2.2, VIO),
			},
		},
		{ -- [8] collapse c (RING + SPARKS + DECAL + CORE, 0.8 s): ULTIMATE, the stack crushes to a point (inward lines), a purple scar stays on the ground
			name = "collapse_crush",
			dur_ms = 800,
			layers = {
				G.flat("cc_spokes", "GravitySpoke", "low", 0, 700, 3, VIOS, 14, -300, {}),
				G.pull(
					"cc_lines",
					"SPARKS",
					"Streak",
					"full",
					0,
					650,
					1.8,
					VIOS,
					24,
					14,
					26,
					{ orient = "VelocityParallel", att_offset = { 0, 0.6, 0 } }
				),
				B.decal("cc_scar", "KA_CrackNet", "low", 2000, 8, 8, VIO),
				em("cc_star", "CORE", "M04_DiamondBurst2", "full", 450, 350, 7, WHITEV, "outCubic", "decay", {
					count = 1,
					lifetime = 0.35,
					size_start = 2,
					att_offset = { 0, 0.8, 0 },
					neon = true,
				}),
			},
		},
	},
	-- Merge sting: the orbs swap sides and flash violet.
	merge = {
		dur_ms = 550,
		layers = {
			orbPop("mg_blue", 0, 450, 2.6, BLUES, { emit_dir = "Right", speed = 9, att_offset = { -3, 1, 0 } }),
			orbPop("mg_red", 0, 450, 2.6, REDS, { emit_dir = "Left", speed = 9, att_offset = { 3, 1, 0 } }),
			G.pop(
				"mg_flash",
				"FLASH",
				"M04_DiamondBurst2",
				"low",
				250,
				300,
				6,
				VIOS,
				1.5,
				{ att_offset = { 0, 1, 0 } }
			),
		},
	},
	-- Summon sting: the two orbs spiral out of the die.
	summon = {
		dur_ms = 500,
		layers = {
			orbPop("sm_blue", 0, 450, 2.4, BLUES, { emit_dir = "Left", speed = 8, att_offset = { 0, 1, 0 } }),
			orbPop("sm_red", 0, 450, 2.4, REDS, { emit_dir = "Right", speed = 8, att_offset = { 0, 1, 0 } }),
			G.flat("sm_spiral", "Spiral", "low", 0, 450, 6, VIOS, 1.5, 360, { att_offset = { 0, -1.0, 0 } }),
		},
	},
}

M.fit(M04)

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(M04, {
	summon = { { "orb", "orbit", 1.7, "#4B94FF" }, { "orb", "orbit", 1.7, "#FD3756", 180 } },
	merge = { { "orb", "pull", 1.9, "#4B94FF" }, { "orb", "pull", 1.9, "#FD3756", 180 } },
	flight = { { "orb", "skim", 0.92, "#4B94FF" }, { "orb", "skim", 0.92, "#FD3756", 180 } },
	hit = { { "vortex", "flare", 4, M04.palette.mid } },
	gather = { { "orb", "pull", 2, "#4B94FF" }, { "orb", "pull", 2, "#FD3756", 180 } },
	red = { { "orb", "rise", 2.5, "#FD3756" } },
	purple_cross = { { "ring", "lens", 6, "#4B94FF" }, { "ring", "lens", 6, "#FD3756", 180 } },
	purple_burst = { { "vortex", "flare", 7, M04.palette.mid }, { "ring", "flare", 8, M04.palette.hot, 0, 0.09 } },
	collapse_fuse = { { "orb", "pull", 3, "#4B94FF" }, { "orb", "pull", 3, "#FD3756", 180 } },
	collapse_beam = { { "funnel", "coil", 7, M04.palette.mid } },
	collapse_crush = { { "orb", "lens", 4.5, "#140C22" }, { "vortex", "lens", 8, M04.palette.mid } },
})

return M04
