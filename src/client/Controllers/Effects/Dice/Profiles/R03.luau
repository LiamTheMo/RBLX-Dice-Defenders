--!strict
-- R03 Swarmer (Rare, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/R03_Swarmer/BRIEF.md).
-- Look only: the server owns every number. Palette (icon): body #6E212C, chitin #AB383D, crimson #E74D51, glint #F9C9CB. The ant drone hovers
-- at ORN (orn.json hover_roblox_die_local, die-local). Rare caps: <= 3 roles per beat, live <= 30 (Low 15), idle <= 5. Zero meshes and no figure
-- rows: at most ONE small ant silhouette sprite (FxTex_AntSilhouette, <= 0.9 stud) per beat; every bite is the FxTex_MandibleCrescent pair.
-- Kit effects copied structurally: KingAnt_Wind01 + KingAnt_Tornado01 (a dust stream of CurlSmoke along the lane: colony), CrimsonKnight_Pull
-- (speed-line burst of chevrons: frenzy). The brief's beats were PLACEHOLDERS; this profile maps them to the REAL moveset ids (Shared/Movesets/Rare.luau
-- R03, docs/DICE_MOVESETS_W1_NEW.md 5.1): brood (pip 3 kill: two ants bite), gnaw (pip 3 every 5th hit: bite the two behind), frenzy (pip 5
-- summon: +25% speed 4 s, played as a LOOP the wiring stops), colony (capstone every 10 s: eight ants bite). chitin is a passive (no beat).
-- Beat table (ability index = order below): [1] brood 400 ms (flight: play on a projectile part from the corpse to a second enemy, 0.25 s travel
-- + 0.15 s flash), [2] brood_bite 250 ms (at that enemy), [3] gnaw 400 ms (lane, aimed), [4] frenzy 800 ms LOOP (die), [5] colony 900 ms (lane, aimed).
-- The "second ant" of the core every 3rd attack is the hit.normal beat played at the second target (no move id).
local B = require(script.Parent.Parent.W1RaresBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local R03 = {}

local ACC, CHITIN, BODY, GLINT, DUST = "#E74D51", "#AB383D", "#6E212C", "#F9C9CB", "#C25A5E"
local HOT = { GLINT, ACC, CHITIN }
local RAMP = { ACC, CHITIN, BODY }
local ORN = { 0, 2.0, -1.98 } -- center of the baked mandible pair on the upper front edge

-- Impact (0.25 s): two mandible crescents close on the target, a small crimson ring, 4 / 6 / 8 chips. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return {
		dur_ms = 400,
		layers = {
			em("hit_jaws" .. sfx, "FLASH", "MandibleCrescent", "low", 0, 320, 3.4 * k, HOT, "linearOut", "decay", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.2, 0 },
				size_keys = { { 0, 4.4 * k }, { 1, 2.2 * k } },
				neon = true,
				light_emission = 0.3,
			}),
			em("hit_ring" .. sfx, "RING", "RingThin", "low", 0, 300, 2.8 * k, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.7 * k,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			}),
			em("hit_chips" .. sfx, "SPARKS", "Chip", "full", 0, 350, 0.35, RAMP, "snap", "linearOut", {
				count = chips,
				lifetime = 0.3,
				speed = 16, drag = 5,
				spread = 180,
				squash = 0.4,
				rot = { 0, 90 },
				rot_speed = { 90, 260 },
				neon = false,
			}),
		},
	}
end

local function merge()
	local beat = G.merge("r03", "R", { ramp = RAMP, glint = GLINT, ring = "R03_HaloRing", mote = "Chip" })
	local halo = beat.layers[1]
	halo.speed, halo.att_offset = 0.01, { 0, -1.85, 0 }
	halo.size_studs = { 5.4, 5.4, 5.4 }
	-- Both hooked edges clamp onto the new die before the chips scatter.
	for side = -1, 1, 2 do
		local angle = if side == -1 then 0 else 180
		table.insert(beat.layers, em(if side == -1 then "merge_left" else "merge_right",
			"FLASH", "MandibleCrescent", "low", 0, 300, 3.3, HOT, "easeIn", "linearOut", {
				count = 1, lifetime = 0.3, size_start = 4.2, rot = { angle, angle },
				att_offset = { side * 2.5, 0.8, 0 }, emit_dir = if side == -1 then "Right" else "Left",
				speed = 3.6, light_emission = 0.35, alpha_keys = { { 0, 0.3 }, { 0.6, 0.05 }, { 1, 1 } },
			}))
	end
	return beat
end

R03.schema = 2
R03.id = "R03"
R03.name = "Swarmer"
R03.muzzleOffset = ORN
R03.palette = { hot = GLINT, mid = ACC, cool = BODY }
-- Beat id of each moveset move -> ability list index (ProfileMap for the integrator; the profile never reads it).
R03.moveBeats = { brood = { 1, 2 }, gnaw = { 3 }, frenzy = { 4 }, colony = { 5, 6 }, hatch = { 7 } }
R03.beats = {
	-- Grand idle (O-031, Rare cap 8 live, 8 here): a crimson halo plate turns under the die, wavy foraging lines of ant beads and embers climb,
	-- a low crimson dust curl and glowing eyes pulse on the top (kit Curse Aura wisps recoloured).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			G.plate("idle_halo", "R03_HaloRing", "low", 0, 2000, 5.0, { GLINT, ACC, BODY }, 30, {
				rate = 1,
				count = 0,
				att_offset = { 0, -1.9, 0 },
				hold = true,
			}),
			em("idle_trail", "SPARKS", "AntTrail", "full", 0, 2000, 1.6, { GLINT, ACC, CHITIN }, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 1.6,
				speed = 0.6,
				spread = 15,
				emit_dir = "Top",
				att_offset = ORN,
				rot = { -20, 20 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_ember", "SPARKS", "Ember", "low", 0, 2000, 0.3, { GLINT, ACC, BODY }, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 1,
				speed = 1.2,
				spread = 40,
				emit_dir = "Top",
				att_offset = { 0, 1.6, 0 },
				neon = true,
				hold = true,
			}),
			em("idle_dust", "SMOKE-DUST", "CurlSmoke1", "full", 0, 2000, 1.3, { DUST, CHITIN, BODY }, "easeOut", "linearOut", {
				rate = 1.2,
				lifetime = 1.2,
				speed = 0.4,
				spread = 80,
				size_start = 0.7,
				emit_dir = "Top",
				att_offset = { 0, -1.5, 0 },
				alpha_keys = { { 0, 0.8 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_eyes", "SPARKS", "SoftGlow", "full", 0, 2000, 1.4, { GLINT, ACC, CHITIN }, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 0.7,
				att_offset = ORN,
				alpha_keys = { { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			G.flash("fire_jaws", "MandibleCrescent", "low", 0, 1.8, { ACC, CHITIN, BODY }, { lifetime = 0.18, att_offset = ORN, light_emission = 0.35 }),
			G.burst("fire_chips", "Chip", "full", 0, 0.25, 3, 4, 0.3, RAMP, { att_offset = ORN, emit_dir = "Front", spread = 30, neon = false }),
		},
	},
	-- One small ant sprite leads, its tail a line of ant beads; crimson embers shed.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "AntSilhouette", "low", 0, 400, 1, { GLINT, ACC, CHITIN }, "snap", "linearOut", {
				count = 1, lifetime = 0.4, speed = 0.05, emit_dir = "Front",
				orient = "VelocityParallel", locked_to_part = true, aim = true, light_emission = 0.3,
				alpha_keys = { { 0, 0.05 }, { 0.9, 0.1 }, { 1, 1 } },
			}),
			{
				id = "fl_tail", role = "TRAIL", kind = "trail", tier = "low",
				start_ms = 0, dur_ms = 400, lifetime = 0.12,
				curves = { size = "linearOut", alpha = "linearOut" },
				colors = { ACC, BODY }, size_studs = { 0.42, 1, 1 }, count = 0,
			},
			em("fl_motes", "SPARKS", "Ember", "full", 0, 400, 0.3, RAMP, "snap", "linearOut", {
				count = 1, rate = 8, lifetime = 0.25, speed = 1,
				emit_dir = "Back", spread = 20, light_emission = 0.3,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 4),
		heavy = hit("_heavy", 1.25, 6),
		boss = hit("_boss", 1.7, 8),
	},
	ability = {
		{ -- [1] brood (CORE + TRAIL + FLASH 0.4 s; kit Pull speed line): ONE ant sprite flits from the corpse to a second enemy on a tail of ant beads, a bite flash at the start (play on a projectile part, aimed)
			name = "brood",
			dur_ms = 400,
			layers = {
				em("br_ant", "CORE", "AntSilhouette", "low", 0, 400, 0.9, { GLINT, ACC, CHITIN }, "snap", "linearOut", {
					count = 1,
					rate = 0,
					lifetime = 0.25,
					speed = 1.5,
					emit_dir = "Front",
					orient = "VelocityParallel",
					locked_to_part = true,
					aim = true,
					alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
					neon = false,
				}),
				{
					id = "br_tail", role = "TRAIL", kind = "beam", tier = "low",
					start_ms = 0, dur_ms = 250,
					curves = { size = "linearOut", alpha = "linearOut" },
					colors = { ACC, BODY }, size_studs = { 0.25, 1, 1 }, count = 0,
				},
				G.flash("br_bite", "MandibleCrescent", "low", 0, 2.2, HOT),
			},
		},
		{ -- [2] brood_bite (FLASH + SPARKS + RING 0.25 s; kit Shield-Break pop): the jaws snap shut on the second enemy, four chips and a small crimson ring
			name = "brood_bite",
			dur_ms = 250,
			layers = {
				G.flash("bb_jaws", "MandibleCrescent", "low", 0, 3.0, HOT, { size_keys = { { 0, 4.2 }, { 1, 2.0 } } }),
				G.burst("bb_chips", "Chip", "full", 0, 0.25, 4, 12, 0.4, RAMP, { neon = false }),
				G.ring("bb_ring", "RingThin", "low", 0, 240, 3, RAMP),
			},
		},
		{ -- [3] gnaw: compact bite on each damaged enemy behind the primary target, joined by a red line
			name = "gnaw",
			dur_ms = 400,
			layers = {
				{
					id = "gn_beads", role = "TRAIL", kind = "beam", tier = "low",
					start_ms = 0, dur_ms = 240,
					curves = { size = "linearOut", alpha = "linearOut" },
					colors = { ACC, CHITIN }, size_studs = { 0.18, 1, 1 }, count = 0,
				},
				G.burst("gn_chips", "Chip", "full", 0, 0.35, 5, 8, 0.3, RAMP, { spread = 120, neon = false }),
				G.flash("gn_bite", "MandibleCrescent", "low", 0, 3.0, { ACC, GLINT, BODY }, { light_emission = 0.3, size_keys = { { 0, 3.8 }, { 1, 1.5 } } }),
			},
		},
		{ -- [4] frenzy (RING + TRAIL + SPARKS, LOOP 0.8 s; kit Pull speed lines): a wing-buzz halo spins around the die, crimson speed chevrons stream out of it, embers buzz off
			name = "frenzy",
			dur_ms = 800,
			loop = true,
			layers = {
				em("fz_halo", "RING", "R03_HaloRing", "low", 0, 800, 4.6, { GLINT, ACC, BODY }, "linearOut", "linearOut", {
					rate = 1.25,
					lifetime = 0.8,
					size_start = 4.0,
					rot_speed = { 300, 300 },
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					att_offset = { 0, 0.5, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
				em("fz_chevrons", "TRAIL", "SpeedChevron", "low", 0, 800, 1.2, { GLINT, ACC, CHITIN }, "linearOut", "linearOut", {
					rate = 8,
					lifetime = 0.5,
					speed = 12,
					spread = 70,
					emit_dir = "Back",
					orient = "VelocityParallel",
					att_offset = { 0, 0.5, 0 },
					neon = true,
					hold = true,
				}),
				em("fz_embers", "SPARKS", "Ember", "full", 0, 800, 0.3, { GLINT, ACC, BODY }, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.4,
					speed = 3,
					spread = 180,
					att_offset = { 0, 0.5, 0 },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [5] colony: brief crimson wind at the die, then the selected population is bitten below
			name = "colony",
			dur_ms = 600,
			layers = {
				G.plate("co_spin", "R03_HaloRing", "low", 0, 600, 7, { ACC, CHITIN, BODY }, 210, { att_offset = { 0, -1.9, 0 }, light_emission = 0.3 }),
				em("co_dust", "SMOKE-DUST", "CurlSmoke1", "full", 0, 500, 2.1, { DUST, CHITIN, BODY }, "easeOut", "linearOut", {
					count = 5, lifetime = 0.5, speed = 6, spread = 150, emit_dir = "Top",
					att_offset = ORN, alpha_keys = { { 0, 0.3 }, { 0.5, 0.55 }, { 1, 1 } }, neon = false,
				}),
				G.flash("co_bites", "MandibleCrescent", "low", 0, 3.2, RAMP, { att_offset = ORN, light_emission = 0.3 }),
			},
		},
		{ -- [6] colony victim: each selected target has its own link and closing mandible pair
			name = "colony_bite",
			dur_ms = 400,
			layers = {
				{
					id = "co_link", role = "TRAIL", kind = "beam", tier = "low",
					start_ms = 0, dur_ms = 250,
					curves = { size = "linearOut", alpha = "linearOut" },
					colors = { ACC, BODY }, size_studs = { 0.2, 1, 1 }, count = 0,
				},
				G.flash("co_jaws", "MandibleCrescent", "low", 30, 3.4, RAMP, { light_emission = 0.35, size_keys = { { 0, 4.4 }, { 1, 2.0 } } }),
				G.burst("co_ant", "AntSilhouette", "full", 0, 0.3, 1, 5, 0.8, RAMP, { spread = 50, neon = false }),
			},
		},
		{
			name = "hatch",
			dur_ms = 550,
			layers = {
				G.plate("hatch_shell", "R03_HaloRing", "low", 0, 450, 4.8, RAMP, 130, { att_offset = { 0, -1.85, 0 } }),
				G.flash("hatch_drone", "AntSilhouette", "low", 80, 0.9, RAMP, { att_offset = { 0, 2.45, 0 }, neon = false }),
				G.burst("hatch_chips", "Chip", "full", 60, 0.32, 5, 8, 0.42, RAMP, { drag = 5, spread = 75 }),
			},
		},
	},
	merge = merge(),
	summon = {
		dur_ms = 420,
		layers = {
			G.plate("r03_sm_glow", "R03_HaloRing", "low", 0, 380, 5.2, HOT, 220, {
				speed = 0.01, att_offset = { 0, -1.85, 0 }, light_emission = 0.35,
			}),
			G.burst("r03_sm_motes", "Ember", "low", 20, 0.4, 3, 6, 0.6, RAMP, {
				att_offset = { 0, 1.95, 0 }, emit_dir = "Top", spread = 65, drag = 5,
			}),
		},
	},
}

return R03
