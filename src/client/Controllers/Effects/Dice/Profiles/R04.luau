--!strict
-- R04 Gate Hound (Rare, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/R04_GateHound/BRIEF.md).
-- Look only: the server owns every number. Palette (icon): body #335A9A, deep #1F3B6C, ice blue #77AEEE, glint #C6DFF2. The keystone with three
-- eye notches hovers at ORN (orn.json hover_roblox_die_local, die-local); the eyes sit in a row along x on its camera side (z - 0.32).
-- Rare caps: <= 3 roles per beat, live <= 30 (Low 15), idle <= 5. Zero meshes, NO hound silhouette and no leaping figure: the head cues are the
-- three eye glints (Star4 / SoftGlow), CK_Crescent bites and the FxTex_ThreeEyes sprite over the boss.
-- Kit effects copied structurally: CrimsonKnight_Pull (starburst + speed lines: hellbite_sweep), CrimsonKnight_ChainAura (flat chain ground
-- ring + chain links + light: lockjaw). Ability beats follow the REAL moveset ids of Shared/Movesets/Rare.luau R04 (rewritten 2026-12-16, docs/DICE_MOVESETS_W1_EXTRA.md 4):
-- triplebite (pip 3 every 3rd attack, three bleeding bites), lockjaw (pip 3 crit root), glare (pip 5 boss spawn), packhowl (pip 5 kill haste),
-- fangstorm (capstone: 6 random fangs), hellbite (capstone Tap: three 400% bites + bleed). ward is a passive (no beat). The brief's "pip 3 heavy
-- triple bite / crit root / pip 5 glare / pip 7 crescent tap" map 1:1; fangstorm and packhowl are new.
-- Beat table (ability index = order below): [1] triplebite 400 ms (play at EACH of the three victims), [2] lockjaw 1500 ms (anchor enemy, feet),
-- [3] glare 350 ms (die, the three eyes brighten), [4] glare_hang 2000 ms LOOP (anchor enemy, the wiring loops it for the 8 s mark), [5] packhowl 500 ms,
-- [6] fangstorm 350 ms (play once per fang at its target), [7] hellbite_sweep 500 ms (7a lane arc), [8] hellbite 300 ms (7b, at each of the three victims).
local B = require(script.Parent.Parent.W1RaresBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local R04 = {}

local ACC, BODY, DEEP, GLINT, WHITE = "#77AEEE", "#335A9A", "#1F3B6C", "#C6DFF2", "#FFFFFF"
local HOT = { WHITE, GLINT, ACC }
local RAMP = { ACC, BODY, DEEP }
local BLEED = { BODY, DEEP, DEEP } -- dark blue drips
local ORN = { 0, 1.85, -2.22 } -- baked keystone at the upper front gate arch
local EYES = { { -0.42, 1.85, -2.22 }, ORN, { 0.42, 1.85, -2.22 } } -- three eye glints on the die top front edge (die-body anchor)

local function victimBeam(id: string, width: number, dur: number)
	return {
		id = id,
		role = "TRAIL",
		kind = "beam",
		tier = "low",
		start_ms = 0,
		dur_ms = dur,
		curves = { size = "linearOut", alpha = "linearOut" },
		colors = { ACC, DEEP },
		size_studs = { width, 1, 1 },
		count = 0,
	}
end

-- Impact (0.15 s): a blue-white bite crescent closes on the target, three claw-slash marks, a small ring. k grows with the enemy.
local function hit(sfx: string, k: number)
	return {
		dur_ms = 400,
		layers = {
			em("hit_jaws" .. sfx, "FLASH", "CK_Crescent", "low", 0, 320, 3.4 * k, HOT, "linearOut", "decay", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.2, 0 },
				size_keys = { { 0, 4.4 * k }, { 1, 2.2 * k } },
				neon = true,
				light_emission = 0.35,
			}),
			em(
				"hit_claws" .. sfx,
				"SPARKS",
				"ThinStreak",
				"low",
				0,
				300,
				2.4 * k,
				{ WHITE, ACC, BODY },
				"linearOut",
				"linearOut",
				{
					count = 3,
					lifetime = 0.3,
					speed = 0.01,
					spread = 0,
					rot = { -40, 40 },
					rot_speed = { 0, 0 },
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em("hit_ring" .. sfx, "RING", "RingThin", "full", 0, 300, 2.8 * k, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.7 * k,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			}),
		},
	}
end

-- One short eye flare at eye i (SoftGlow bloom), start offset in ms.
local function eye(id: string, i: number, at: number, life: number, size: number, tier: string)
	return em(id, "FLASH", "Star4", tier, at, math.floor(life * 1000) + 20, size, HOT, "easeOut", "decay", {
		count = 1,
		lifetime = life,
		size_start = size * 0.3,
		att_offset = EYES[i],
		neon = true,
	})
end

R04.schema = 2
R04.id = "R04"
R04.name = "GateHound"
R04.muzzleOffset = ORN
R04.palette = { hot = GLINT, mid = ACC, cool = DEEP }
-- Beat id of each moveset move -> ability list index (ProfileMap for the integrator; the profile never reads it).
R04.moveBeats = {
	triplebite = { 1 },
	lockjaw = { 2 },
	glare = { 3, 4 },
	packhowl = { 5 },
	fangstorm = { 6 },
	hellbite = { 7, 8 },
}
R04.beats = {
	-- Grand idle (O-031, Rare cap 8 live, 7 here): a cold fang ring turns under the die, pale blue wisps rise, frost motes climb and the three eye
	-- glints pulse on the front edge (kit ChainAura ground ring + wisps recoloured).
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			G.plate("idle_fangs", "FangRing", "low", 0, 2000, 5.4, { WHITE, ACC, BODY }, -26, {
				rate = 1,
				count = 0,
				att_offset = { 0, -1.9, 0 },
				hold = true,
			}),
			em("idle_wisp", "SMOKE-DUST", "Wisp1", "low", 0, 3000, 0.9, { WHITE, ACC, DEEP }, "easeOut", "linearOut", {
				rate = 1.4,
				lifetime = 1.5,
				speed = 0.7,
				spread = 25,
				emit_dir = "Top",
				att_offset = { 0, 1.5, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_motes", "SPARKS", "Sparkle4", "full", 0, 3000, 0.3, HOT, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 1.4,
				speed = 0.9,
				spread = 60,
				emit_dir = "Top",
				att_offset = { 0, 1.2, 0 },
				neon = true,
				hold = true,
			}),
			em("idle_eyes", "SPARKS", "ThreeEyes", "full", 0, 3000, 1.6, { WHITE, ACC, BODY }, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 0.6,
				att_offset = EYES[2],
				alpha_keys = { { 0, 1 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			G.flash("fire_fang", "C04_FangFlash", "low", 0, 1.6, HOT, { lifetime = 0.14, att_offset = EYES[2] }),
			G.flash("fire_eyes", "Star4", "full", 0, 1.0, HOT, { att_offset = EYES[1] }),
			G.burst("fire_drops", "C04_Drop", "low", 0, 0.25, 2, 3, 0.3, BLEED, { att_offset = EYES[2], emit_dir = "Front", spread = 25 }),
		},
	},
	-- A white bite crescent leads, a long thin blue streak behind it, dark-blue bleed drips shed.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CK_Crescent", "low", 0, 400, 1.3, { GLINT, ACC, BODY }, "snap", "linearOut", {
				count = 1, lifetime = 0.4, speed = 0.05, emit_dir = "Front",
				orient = "VelocityParallel", locked_to_part = true, aim = true, light_emission = 0.35,
				alpha_keys = { { 0, 0.05 }, { 0.9, 0.1 }, { 1, 1 } },
			}),
			{
				id = "fl_tail", role = "TRAIL", kind = "trail", tier = "low",
				start_ms = 0, dur_ms = 400, lifetime = 0.12,
				curves = { size = "linearOut", alpha = "linearOut" },
				colors = { ACC, DEEP }, size_studs = { 0.4, 1, 1 }, count = 0,
			},
			em("fl_motes", "SPARKS", "C04_Drop", "full", 0, 400, 0.3, RAMP, "snap", "linearOut", {
				count = 1, rate = 8, lifetime = 0.25, speed = 1,
				emit_dir = "Back", spread = 20, light_emission = 0.25,
			}),
		},
	},
	hit = {
		normal = hit("", 1),
		heavy = hit("_heavy", 1.25),
		boss = hit("_boss", 1.7),
	},
	ability = {
		{ -- [1] pip 3 triple bite (FLASH + SPARKS 0.4 s, at each victim): a white flare, a big crescent bite and dark-blue bleed drips arcing out
			name = "triplebite",
			dur_ms = 400,
			layers = {
				victimBeam("tb_link", 0.2, 220),
				em("tb_flare", "FLASH", "SoftGlow", "low", 0, 200, 3.2, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 1.2,
					neon = true,
				}),
				em("tb_jaws", "FLASH", "CK_Crescent", "low", 0, 180, 3.8, HOT, "linearOut", "decay", {
					count = 1,
					lifetime = 0.16,
					size_keys = { { 0, 5.0 }, { 1, 2.4 } },
					neon = true,
				}),
				em("tb_drips", "SPARKS", "C04_Drop", "low", 40, 360, 0.45, BLEED, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.45,
					speed_range = { 5, 8 },
					spread = 70,
					emit_dir = "Top",
					accel = { 0, -22, 0 },
					neon = false,
				}),
			},
		},
		{ -- [2] pip 3 crit root (DECAL + RING + SPARKS 1.5 s, anchor enemy): a blue chain ring at the enemy's feet (ChainAura), a slow pulse ring and glinting links
			name = "lockjaw",
			dur_ms = 1500,
			layers = {
				(function()
					local d = B.decal("lj_chain", "CK_Chain", "low", 1500, 4, 4, ACC)
					d.anchor = "enemy"
					return d
				end)(),
				em("lj_pulse", "RING", "RingThick", "low", 0, 1500, 4, RAMP, "outCubic", "linearOut", {
					count = 1,
					rate = 1.4,
					lifetime = 0.7,
					size_start = 2.6,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					anchor = "ground",
					speed = 0.01,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("lj_links", "SPARKS", "ChainLink", "full", 0, 1500, 0.5, HOT, "linearOut", "linearOut", {
					rate = 5,
					lifetime = 0.8,
					anchor = "enemy",
					att_offset = { 0, -0.4, 0 },
					emit_dir = "Top",
					speed_range = { 0.6, 1.4 },
					spread = 50,
					rot = { 0, 360 },
					neon = true,
				}),
			},
		},
		{ -- [3] glare (FLASH + RING + GLOW 0.35 s, die side; kit Block pops): the three keystone eyes flash one after another, a cold fang ring leaves the die, a blue glow breathes
			name = "glare",
			dur_ms = 400,
			layers = {
				G.flash("gl_eye1", "Star4", "low", 0, 1.4, HOT, { att_offset = EYES[1] }),
				G.flash("gl_eye2", "Star4", "low", 70, 1.6, HOT, { att_offset = EYES[2] }),
				G.flash("gl_eye3", "Star4", "low", 140, 1.4, HOT, { att_offset = EYES[3] }),
				G.ring("gl_fangs", "FangRing", "low", 0, 350, 4.5, { WHITE, ACC, BODY }, { att_offset = { 0, 1.9, 0 } }),
				G.glow("gl_glow", "SoftGlow", "full", 0, 300, 2.2, RAMP, { att_offset = EYES[2] }),
			},
		},
		{ -- [4] pip 5 boss glare, hang (CORE + GLOW, loop 2 s): the three-eyes sprite over the boss with a cold glow (play with anchor = enemy until the mark ends)
			name = "glare_hang",
			dur_ms = 2000,
			loop = true,
			layers = {
				em("gh_eyes", "CORE", "ThreeEyes", "low", 0, 2000, 3.6, HOT, "easeOut", "linearOut", {
					rate = 0.5,
					lifetime = 2,
					size_start = 3.2,
					anchor = "enemy",
					att_offset = { 0, 4.8, 0 },
					speed = 0.01,
					orient = "FacingCamera",
					alpha_keys = { { 0, 0.7 }, { 0.15, 0.15 }, { 0.85, 0.2 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
				em("gh_glow", "GLOW", "SoftGlow", "full", 0, 2000, 4.2, { GLINT, ACC, DEEP }, "easeOut", "linearOut", {
					rate = 0.5,
					lifetime = 2,
					size_start = 3.4,
					anchor = "enemy",
					att_offset = { 0, 4.6, 0 },
					speed = 0.01,
					alpha_keys = { { 0, 0.85 }, { 0.2, 0.65 }, { 0.8, 0.65 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [5] packhowl (RING + SPARKS + FLASH 0.5 s; kit RNG-Aura ground ring): a wide fang ring howls out of the die base, a second thin ring chases it, frost motes rise, the eyes flare
			name = "packhowl",
			dur_ms = 520,
			layers = {
				G.ring("ph_fangs", "FangRing", "low", 0, 450, 9, { WHITE, ACC, BODY }, { att_offset = { 0, -1.8, 0 }, rot_speed = { 90, 90 } }),
				G.ring("ph_thin", "RingThin", "low", 120, 380, 11, RAMP, { att_offset = { 0, -1.8, 0 } }),
				em("ph_motes", "SPARKS", "SpeedChevron", "full", 0, 500, 1.0, HOT, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.5,
					speed_range = { 2, 4 },
					spread = 50,
					emit_dir = "Top",
					att_offset = { 0, 1.0, 0 },
					neon = true,
				}),
				G.flash("ph_eyes", "Star4", "low", 0, 1.8, HOT, { att_offset = EYES[2] }),
			},
		},
		{ -- [6] fangstorm (FLASH + SPARKS + RING 0.35 s, once per fang; kit Slash Example specs): a quick fang flash cuts the target, claw drips and chips fly, a tiny ring
			name = "fangstorm",
			dur_ms = 350,
			layers = {
				G.flash("fs_fang", "CK_Crescent", "low", 0, 2.8, { GLINT, ACC, BODY }, { lifetime = 0.2, light_emission = 0.3 }),
				G.burst("fs_drips", "C04_Drop", "low", 0, 0.3, 4, 12, 0.35, BLEED),
				victimBeam("fs_link", 0.18, 200),
			},
		},
		{ -- [7] capstone Tap 7a (TRAIL + FLASH + LIGHT 0.5 s): a starburst at the die and a speed-line arc sweeping the lane (Pull)
			name = "hellbite_sweep",
			dur_ms = 500,
			layers = {
				em("hs_burst", "FLASH", "StarBurst", "low", 0, 220, 4.2, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 1.4,
					att_offset = ORN,
					neon = true,
				}),
				em(
					"hs_lines",
					"TRAIL",
					"ThinStreak",
					"low",
					60,
					400,
					3.2,
					{ WHITE, ACC, BODY },
					"linearOut",
					"linearOut",
					{
						rate = 12,
						lifetime = 0.35,
						speed_range = { 16, 20 },
						spread = 14,
						squash = -0.6,
						emit_dir = "Front",
						orient = "VelocityParallel",
						alpha_keys = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } },
						neon = true,
					}
				),
				em(
					"hs_arc",
					"TRAIL",
					"CK_Crescent",
					"full",
					60,
					400,
					5.5,
					{ ACC, BODY, DEEP },
					"linearOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.4,
						speed = 15,
						spread = 3,
						squash = -0.1,
						emit_dir = "Front",
						orient = "VelocityParallel",
						alpha_keys = { { 0, 0.4 }, { 0.6, 0.6 }, { 1, 1 } },
						neon = true,
					}
				),
				G.plate("hs_fang", "FangRing", "low", 0, 500, 12, { WHITE, ACC, BODY }, 120, { att_offset = { 0, -1.9, 0 } }),
			},
		},
		{ -- [8] hellbite (FLASH + RING + SPARKS 0.3 s, at each of the three victims; kit Pull impact): a huge white crescent bite, a fang ring slams flat, a starburst and a heavy bleed burst
			name = "hellbite",
			dur_ms = 400,
			layers = {
				G.flash("hb_jaws", "CK_Crescent", "low", 0, 5.4, HOT, { lifetime = 0.2, size_keys = { { 0, 6.0 }, { 1, 3.2 } }, light_emission = 0.35 }),
				G.flash("hb_star", "StarBurst", "full", 0, 4.0, HOT),
				victimBeam("hb_link", 0.32, 220),
				G.burst("hb_bleed", "C04_Drop", "low", 40, 0.35, 10, 14, 0.5, BLEED),
			},
		},
	},
	merge = G.merge("r04", "R", { ramp = RAMP, glint = GLINT, ring = "FangRing", mote = "C04_Drop" }),
	summon = G.summon("r04", "R", { ramp = RAMP, mote = "C04_FangFlash" }),
}

return R04
