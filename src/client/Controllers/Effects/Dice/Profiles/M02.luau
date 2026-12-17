--!strict
-- M02 Solstice (Mythic, World 2), schema 2, identity build (docs/DICE_IDENTITY_VFX.md M02, docs/DICE_IDENTITY_VFX_BUILD_MYTHIC.md).
-- Look only: the server owns every number. Amber die; the sun that never sets, danced in twelve steps. No creature, no figure.
-- IDLE "rising half-sun": a half-sun rising behind the die (HalfSun) with a slowly wheeling RayFan, twelve tick lights on the sun arc
-- (TwelveTicks, the hot one is the current step), a flame ribbon dancing around the die (S01_FlameStreak stream), rising embers and a
-- 9 stud amber ground light pool. Roles CORE / SPARKS / GLOW (3). Live: sun 1 + rays 1 + ticks 1 + ribbon 11 + embers 10 + pool 1 = 25
-- (Mythic cap 28). Low keeps sun + ribbon. Flare every 14 s: a corona flash (M02_CoronaRing2, 0.8 s).
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md), amber recolour: Fire-Aura-01 (half-sun + embers), Slashes ribbon (the dance
-- ribbon, step), Slash Example crescents (slash, twelve), Fireball jutsu burst (dawn).
-- REAL moveset (src/shared/Movesets/Mythic.luau M02): slash (hit: pierce 2 + burn), step (every 3rd attack: four front slashes), kindle
-- (kill: haste), twelve (every 12th attack: all enemies), radiance (passive: no beat), eight / clear (Evo 1 / 2), capstone dawn (Tap).
-- Beat table (ability index = order below): [1] slash 400 ms (at each enemy hit), [2] step 700 ms (down the lane), [3] kindle 500 ms (on
-- the die), [4] twelve 900 ms (on the die: the twelve ticks light), [5] twelve_cut 700 ms (at each enemy), [6] eight 600 ms (on the die:
-- a second shorter ribbon lap), [7] clear 500 ms (at the target: the thin white weak-point cross), [8] dawn 800 ms (ULTIMATE a, on the
-- die: the sun climbs), [9] dawn_corona 800 ms (ULTIMATE b, down the lane: corona + ray flash), [10] dawn_burn 700 ms (ULTIMATE c, at
-- each enemy: ember rain + burn pulse).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local em = B.em

local M02 = {}

local AMBER, GOLD, CREAM, DEEP, EMBER, RUST = "#FFB300", "#FFD866", "#FFF3CF", "#E8590C", "#8A3A06", "#B84A0A"
local FIRE = { GOLD, AMBER, EMBER }
local SUN = { CREAM, GOLD, AMBER }
local HOTS = { CREAM, GOLD, AMBER }
local DARK = { AMBER, DEEP, EMBER }

local function hit(sfx: string, k: number, chips: number)
	return H.hit("m02", sfx, k, chips, {
		flash = "Star12",
		chip = "Ember",
		chipNeon = true,
		hot = HOTS,
		ramp = FIRE,
		third = function(s, kk)
			return em("m02_hit_cres" .. s, "CORE", "CK_Crescent", "low", 0, 300, 3.4 * kk, HOTS, "outCubic", "decay", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.4 * kk,
				rot = { -30, 30 },
				neon = true,
			})
		end,
	})
end

-- A crescent slash pop (rotated), delayed by `at` ms.
local function cres(id: string, at: number, size: number, rot: number, o: { [string]: any }?)
	local l: { [string]: any } = {
		count = 1,
		lifetime = 0.28,
		size_start = size * 0.4,
		rot = { rot, rot },
		neon = true,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return em(id, "CORE", "CK_Crescent", "full", at, 300, size, HOTS, "outCubic", "decay", l)
end

M02.schema = 2
M02.id = "M02"
M02.name = "Solstice"
M02.palette = { hot = CREAM, mid = AMBER, cool = DEEP }
M02.moveBeats = {
	slash = { 1 },
	step = { 2 },
	kindle = { 3 },
	twelve = { 4, 5 },
	eight = { 6 },
	clear = { 7 },
	dawn = { 8, 9, 10 },
}
M02.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 14,
			beat = {
				em("idle_flare_corona", "FLASH", "M02_CoronaRing2", "low", 0, 800, 11, HOTS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.8,
					size_start = 3,
					att_offset = { 0, 1.2, 1.5 },
					locked_to_part = true,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		layers = {
			M.steady("idle_sun", "CORE", "HalfSun", "low", 9, SUN, { 0, -0.2, 1.9 }, 0.35, false, 0),
			M.steady(
				"idle_rays",
				"CORE",
				"RayFan",
				"full",
				11,
				{ GOLD, AMBER, AMBER },
				{ 0, -0.2, 1.8 },
				0.55,
				false,
				6
			),
			M.steady(
				"idle_ticks",
				"CORE",
				"TwelveTicks",
				"full",
				7.5,
				{ CREAM, GOLD, GOLD },
				{ 0, 0.1, 1.7 },
				0.3,
				false,
				0
			),
			M.stream("idle_ribbon", "SPARKS", "S01_FlameStreak", "low", 1.8, FIRE, 6, 1.8, 3.6, {
				spread = 180,
				orient = "VelocityParallel",
				squash = -0.4,
				att_offset = { 0, 0.4, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			M.stream("idle_embers", "SPARKS", "Ember", "full", 0.6, FIRE, 5, 2, 1.8, {
				spread = 35,
				att_offset = { 0, 1.2, 0 },
			}),
			M.pool("idle_pool", 9, { AMBER, DEEP, EMBER }),
		},
	},
	fire = M.fire("m02", HOTS, "Ember", { 0, 1.2, 0 }),
	flight = M.flight("m02", "CometHead", "FlameStream", "Ember", { AMBER, GOLD, CREAM }, { CREAM, GOLD, AMBER }),
	hit = {
		normal = hit("", 1, 8),
		heavy = hit("_heavy", 1.25, 10),
		boss = hit("_boss", 1.7, 12),
	},
	ability = {
		{ -- [1] slash (CORE + SPARKS + FLASH, 0.4 s): a gold crescent pierces through, an ember burn mark is left (pip 1: smallest)
			name = "slash",
			dur_ms = 400,
			layers = {
				cres("sl_cres", 0, 5, 0, { size_start = 2, speed = 12, emit_dir = "Front", lifetime = 0.35 }),
				G.burst("sl_burn", "Ember", "full", 0, 400, 7, 4, 9, FIRE, { drag = 3, att_offset = { 0, 0.6, 0 } }),
				G.pop("sl_flash", "FLASH", "SoftGlow", "low", 0, 200, 2.6, HOTS, 1, { att_offset = { 0, 0.8, 0 } }),
			},
		},
		{ -- [2] step (CORE + SPARKS + RING, 0.7 s): four quick front slashes in an X-quad pattern, the ribbon loops once (pip 3)
			name = "step",
			dur_ms = 700,
			layers = {
				cres("st_a", 0, 5.5, 35),
				cres("st_b", 90, 5.5, -35),
				cres("st_c", 180, 5.5, 145),
				cres("st_d", 270, 5.5, -145),
				G.burst("st_loop", "S01_FlameStreak", "full", 0, 600, 8, 6, 12, FIRE, {
					spread = 180,
					orient = "VelocityParallel",
					squash = -0.4,
					size_start = 1.4,
					att_offset = { 0, 0.8, 0 },
				}),
				G.flat("st_ring", "RingThin", "low", 280, 400, 6, FIRE, 1.4, 0, { att_offset = { 0, -1.9, 0 } }),
			},
		},
		{ -- [3] kindle (SPARKS + FLASH, 0.5 s): an ember flies to the die, the tick advances, a brief speed shimmer
			name = "kindle",
			dur_ms = 500,
			layers = {
				G.pull(
					"kd_pull",
					"SPARKS",
					"Ember",
					"full",
					0,
					450,
					0.4,
					HOTS,
					8,
					8,
					14,
					{ att_offset = { 0, 0.6, 0 } }
				),
				G.pop("kd_flash", "FLASH", "SoftGlow", "low", 250, 250, 3.4, HOTS, 1, { att_offset = { 0, 0.6, 0 } }),
				em("kd_tick", "CORE", "TwelveTicks", "low", 250, 300, 3.4, HOTS, "easeOut", "decay", {
					count = 1,
					lifetime = 0.3,
					size_start = 1.6,
					att_offset = { 0, 2.8, 0 },
					neon = true,
				}),
			},
		},
		{ -- [4] twelve (RING + CORE + SPARKS, 0.9 s): all twelve ticks light, a full corona ring rolls out under the dance
			name = "twelve",
			dur_ms = 900,
			layers = {
				em("tw_ticks", "CORE", "TwelveTicks", "low", 0, 800, 8, { CREAM, CREAM, GOLD }, "outCubic", "decay", {
					count = 1,
					lifetime = 0.8,
					size_start = 5,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.1 }, { 1, 1 } },
					neon = true,
				}),
				G.flat(
					"tw_corona",
					"M02_CoronaRing2",
					"low",
					100,
					750,
					16,
					HOTS,
					3,
					120,
					{ att_offset = { 0, -1.9, 0 } }
				),
				G.burst(
					"tw_embers",
					"Ember",
					"full",
					0,
					800,
					14,
					4,
					12,
					FIRE,
					{ accel = { 0, 8, 0 }, att_offset = { 0, 1.2, 0 } }
				),
			},
		},
		{ -- [5] twelve_cut (CORE + SPARKS, 0.7 s): at every enemy, twelve crescents sweep in a circle sequence (here the circle of four, rotating)
			name = "twelve_cut",
			dur_ms = 700,
			layers = {
				cres("tc_a", 0, 4.5, 0),
				cres("tc_b", 120, 4.5, 90),
				cres("tc_c", 240, 4.5, 180),
				cres("tc_d", 360, 4.5, 270),
				G.burst("tc_sparks", "Ember", "full", 0, 600, 10, 8, 16, HOTS, { drag = 4, att_offset = { 0, 1, 0 } }),
			},
		},
		{ -- [6] eight (SPARKS + RING + CORE, 0.6 s): a second, shorter ribbon lap (a ribbon of flame loops round the die), tick resets (Evo 1)
			name = "eight",
			dur_ms = 600,
			layers = {
				G.burst("ei_lap", "S01_FlameStreak", "full", 0, 550, 10, 8, 14, { GOLD, AMBER, DEEP }, {
					spread = 180,
					orient = "VelocityParallel",
					squash = -0.4,
					size_start = 1.6,
					rot_speed = { 200, 320 },
					att_offset = { 0, 0.6, 0 },
				}),
				G.flat("ei_ring", "Spiral", "low", 0, 500, 5.5, FIRE, 1.2, 420, { att_offset = { 0, -1.9, 0 } }),
				em("ei_tick", "CORE", "TwelveTicks", "low", 0, 450, 3.6, HOTS, "easeOut", "decay", {
					count = 1,
					lifetime = 0.45,
					size_start = 1.2,
					att_offset = { 0, 2.6, 0 },
					neon = true,
				}),
			},
		},
		{ -- [7] clear (CORE + FLASH, 0.5 s): the weak point seen, a thin white cross on the target (Evo 2)
			name = "clear",
			dur_ms = 500,
			layers = {
				em(
					"cl_cross_a",
					"CORE",
					"ThinStreak",
					"low",
					0,
					450,
					3.4,
					{ CREAM, CREAM, GOLD },
					"outCubic",
					"decay",
					{
						count = 1,
						lifetime = 0.45,
						size_start = 1.4,
						rot = { 45, 45 },
						att_offset = { 0, 1.4, 0 },
						neon = true,
					}
				),
				em(
					"cl_cross_b",
					"CORE",
					"ThinStreak",
					"low",
					0,
					450,
					3.4,
					{ CREAM, CREAM, GOLD },
					"outCubic",
					"decay",
					{
						count = 1,
						lifetime = 0.45,
						size_start = 1.4,
						rot = { -45, -45 },
						att_offset = { 0, 1.4, 0 },
						neon = true,
					}
				),
				G.pop(
					"cl_flash",
					"FLASH",
					"Star4",
					"full",
					0,
					250,
					2.2,
					{ CREAM, CREAM, GOLD },
					0.8,
					{ att_offset = { 0, 1.4, 0 } }
				),
			},
		},
		{ -- [8] dawn a (CORE + GLOW + SPARKS + RING, 0.8 s): ULTIMATE, the sun climbs: a half-sun rises over the die with its ray fan, a swelling glow
			name = "dawn",
			dur_ms = 800,
			layers = {
				em("dw_sun", "CORE", "HalfSun", "low", 0, 750, 13, SUN, "outCubic", "decay", {
					count = 1,
					lifetime = 0.75,
					size_start = 5,
					speed = 3,
					emit_dir = "Top",
					att_offset = { 0, 0.4, 1.4 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.25 }, { 1, 1 } },
					neon = true,
				}),
				em("dw_rays", "CORE", "RayFan", "full", 0, 750, 16, HOTS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.75,
					size_start = 6,
					speed = 3,
					emit_dir = "Top",
					att_offset = { 0, 0.2, 1.3 },
					rot_speed = { 18, 18 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				em("dw_glow", "GLOW", "SoftGlow", "low", 0, 700, 9, HOTS, "easeOut", "decay", {
					count = 1,
					lifetime = 0.7,
					size_start = 3,
					att_offset = { 0, 2, 0 },
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				G.rise(
					"dw_embers",
					"SPARKS",
					"Ember",
					"full",
					0,
					600,
					0.5,
					FIRE,
					40,
					6,
					12,
					0.5,
					{ spread = 30, att_offset = { 0, 1, 0 } }
				),
				G.flat(
					"dw_ring",
					"M02_CoronaRing2",
					"full",
					150,
					600,
					14,
					FIRE,
					3,
					90,
					{ att_offset = { 0, -1.9, 0 } }
				),
			},
		},
		{ -- [9] dawn b (CORE + FLASH + RING + SPARKS, 0.8 s): ULTIMATE, the corona flash down the lane: a 14 stud corona, rays across all enemies, stun hold
			name = "dawn_corona",
			dur_ms = 800,
			layers = {
				em("dc_corona", "CORE", "M02_CoronaRing2", "low", 0, 750, 14, HOTS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.75,
					size_start = 5,
					att_offset = { 0, 1.5, 0 },
					rot_speed = { 40, 40 },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("dc_rays", "CORE", "RayFan", "full", 0, 700, 18, HOTS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.7,
					size_start = 8,
					emit_dir = "Front",
					att_offset = { 0, 0.6, 2 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				G.pop(
					"dc_flash",
					"FLASH",
					"Star12",
					"low",
					0,
					250,
					9,
					{ CREAM, CREAM, GOLD },
					2,
					{ att_offset = { 0, 1.5, 0 } }
				),
				G.flat("dc_ring", "Shockwave", "full", 100, 600, 22, HOTS, 3, 0, { att_offset = { 0, -1.9, 0 } }),
				G.burst(
					"dc_sparks",
					"Ember",
					"full",
					0,
					500,
					12,
					10,
					22,
					HOTS,
					{ drag = 4, att_offset = { 0, 1.5, 0 } }
				),
			},
		},
		{ -- [10] dawn c (SPARKS + RING + CORE, 0.7 s): ULTIMATE, ember rain and a burn pulse on every enemy
			name = "dawn_burn",
			dur_ms = 700,
			layers = {
				G.rise("db_rain", "SPARKS", "Ember", "full", 0, 650, 0.6, FIRE, 40, 10, 14, 0.6, {
					spread = 30,
					emit_dir = "Bottom",
					shape = "Cylinder",
					shape_style = "Surface",
					att_offset = { 0, 6, 0 },
				}),
				G.flat("db_pulse", "RingThick", "low", 0, 600, 7, DARK, 1.5, 0, {}),
				em("db_burn", "CORE", "S01_FlameTongue", "low", 100, 500, 2.2, FIRE, "outCubic", "decay", {
					count = 3,
					lifetime = 0.5,
					speed_range = { 4, 8 },
					spread = 20,
					emit_dir = "Top",
					att_offset = { 0, 0.4, 0 },
					neon = true,
				}),
			},
		},
	},
	-- Merge sting: the ribbon spins a full lap round the die and the ticks reset (twelve ticks pop).
	merge = {
		dur_ms = 550,
		layers = {
			em("mg_lap", "SPARKS", "S01_FlameStreak", "full", 0, 500, 1.8, FIRE, "linearOut", "linearOut", {
				count = 12,
				lifetime = 0.5,
				speed_range = { 6, 10 },
				spread = 180,
				drag = 2,
				orient = "VelocityParallel",
				squash = -0.4,
				att_offset = { 0, 0.4, 0 },
				neon = true,
			}),
			em("mg_ticks", "CORE", "TwelveTicks", "low", 0, 450, 6, HOTS, "outCubic", "decay", {
				count = 1,
				lifetime = 0.45,
				size_start = 3,
				att_offset = { 0, 2.2, 0 },
				neon = true,
			}),
			G.flat("mg_ring", "RingThick", "low", 0, 450, 7, FIRE, 1.5, 0, { att_offset = { 0, -1.9, 0 } }),
		},
	},
	-- Summon sting: sunrise, the half-sun pops up behind the die with its ray fan.
	summon = {
		dur_ms = 500,
		layers = {
			em("sm_sun", "CORE", "HalfSun", "low", 0, 450, 7, SUN, "outCubic", "decay", {
				count = 1,
				lifetime = 0.45,
				size_start = 2,
				speed = 2,
				emit_dir = "Top",
				att_offset = { 0, -0.4, 1.4 },
				neon = true,
			}),
			em("sm_rays", "CORE", "RayFan", "low", 0, 450, 9, HOTS, "outCubic", "decay", {
				count = 1,
				lifetime = 0.45,
				size_start = 3,
				att_offset = { 0, -0.4, 1.3 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			G.pop("sm_glow", "GLOW", "SoftGlow", "full", 150, 350, 5, HOTS, 1.5, { att_offset = { 0, 1, 0 } }),
		},
	},
}

M.fit(M02)

return M02
