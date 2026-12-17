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
local ORN = { 1.6, 2.2, 1.69 } -- die-top anchor (charm removed, O-030), die-local

-- Impact (0.25 s): two mandible crescents close on the target, a small crimson ring, 4 / 6 / 8 chips. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return {
		dur_ms = 400,
		layers = {
			em("hit_jaws" .. sfx, "FLASH", "MandibleCrescent", "low", 0, 220, 3.4 * k, HOT, "linearOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_keys = { { 0, 4.4 * k }, { 1, 2.2 * k } },
				neon = true,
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

R03.schema = 2
R03.id = "R03"
R03.name = "Swarmer"
R03.palette = { hot = GLINT, mid = ACC, cool = BODY }
-- Beat id of each moveset move -> ability list index (ProfileMap for the integrator; the profile never reads it).
R03.moveBeats = { brood = { 1, 2 }, gnaw = { 3 }, frenzy = { 4 }, colony = { 5 } }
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
				att_offset = { 0, 1.2, 0 },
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
				att_offset = { 0, 2.0, 0 },
				alpha_keys = { { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			G.flash("fire_jaws", "MandibleCrescent", "low", 0, 1.5, HOT, { lifetime = 0.15, att_offset = ORN }),
			G.burst("fire_chips", "Chip", "full", 0, 0.25, 3, 4, 0.3, RAMP, { att_offset = ORN, emit_dir = "Front", spread = 30, neon = false }),
		},
	},
	-- One small ant sprite leads, its tail a line of ant beads; crimson embers shed.
	flight = G.flight({
		head = "AntSilhouette",
		headSize = 0.7,
		headOrient = "VelocityParallel",
		tail = "AntTrail",
		tailSize = 2.8,
		tailSq = -0.2,
		mote = "Ember",
		hot = { GLINT, ACC, BODY },
		ramp = { ACC, CHITIN, BODY },
	}),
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
					rate = 20,
					lifetime = 0.25,
					speed = 1.5,
					emit_dir = "Front",
					orient = "VelocityParallel",
					locked_to_part = true,
					aim = true,
					alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
					neon = false,
				}),
				em("br_tail", "TRAIL", "AntTrail", "low", 0, 400, 2.6, { ACC, CHITIN, BODY }, "linearOut", "linearOut", {
					count = 1,
					rate = 20,
					lifetime = 0.35,
					speed = 0.4,
					size_start = 1.8,
					squash = -0.2,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0, 3.3 },
					locked_to_part = true,
					aim = true,
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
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
		{ -- [3] gnaw (TRAIL + SPARKS + FLASH 0.4 s; kit Slash Example line): a line of ant beads and a crimson streak chew down the lane, chips spray from it, a last bite flashes at the end
			name = "gnaw",
			dur_ms = 400,
			layers = {
				em("gn_beads", "TRAIL", "AntTrail", "low", 0, 350, 2.8, { GLINT, ACC, CHITIN }, "linearOut", "linearOut", {
					rate = 20,
					lifetime = 0.3,
					speed = 30,
					spread = 3,
					squash = -0.2,
					emit_dir = "Front",
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				G.burst("gn_chips", "Chip", "full", 0, 0.35, 6, 14, 0.4, RAMP, { emit_dir = "Front", spread = 35, neon = false }),
				G.flash("gn_bite", "MandibleCrescent", "low", 160, 2.6, HOT, { att_offset = { 0, 0, -3 } }),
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
		{ -- [5] capstone colony (SMOKE-DUST + CORE + FLASH 0.9 s): a crimson dust stream sweeps the lane (Wind01 / Tornado01), ONE ant leads it, up to 6 tiny bite flashes along it
			name = "colony",
			dur_ms = 900,
			layers = {
				-- kit Tornado-01 Windspin1/5: spiral sprites, VelocityPerpendicular, spin 250 deg/s, LE 0.75, growing as they travel
				em("co_spin", "SMOKE-DUST", "Spiral", "full", 0, 800, 3.4, { DUST, CHITIN, BODY }, "linearOut", "linearOut", {
					rate = 12,
					lifetime = 0.5,
					speed = 26,
					spread = 6,
					size_start = 0.6,
					orient = "VelocityPerpendicular",
					emit_dir = "Front",
					rot_speed = { 250, 250 },
					alpha_keys = { { 0, 0.1 }, { 0.8, 0.1 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"co_dust",
					"SMOKE-DUST",
					"CurlSmoke1",
					"low",
					0,
					800,
					3.2,
					{ DUST, CHITIN, BODY },
					"easeOut",
					"linearOut",
					{
						rate = 22,
						lifetime = 0.6,
						speed_range = { 26, 34 },
						spread = 6,
						size_start = 1.4,
						emit_dir = "Front",
						rot = { 0, 360 },
						rot_speed = { -90, 90 },
						alpha_keys = { { 0, 0.55 }, { 0.4, 0.6 }, { 1, 1 } },
						neon = false,
					}
				),
				em(
					"co_ant",
					"CORE",
					"AntSilhouette",
					"low",
					0,
					800,
					0.9,
					{ GLINT, ACC, CHITIN },
					"snap",
					"linearOut",
					{
						count = 1,
						lifetime = 0.8,
						speed = 36,
						spread = 1,
						emit_dir = "Front",
						orient = "VelocityParallel",
						alpha_keys = { { 0, 0.15 }, { 0.8, 0.2 }, { 1, 1 } },
						neon = false,
					}
				),
				em("co_bites", "FLASH", "MandibleCrescent", "low", 40, 800, 1.2, HOT, "linearOut", "decay", {
					rate = 7,
					lifetime = 0.16,
					speed_range = { 24, 32 },
					spread = 4,
					size_start = 1.8,
					emit_dir = "Front",
					neon = true,
				}),
			},
		},
	},
	merge = G.merge("r03", "R", { ramp = RAMP, glint = GLINT, ring = "R03_HaloRing", mote = "AntSilhouette" }),
	summon = G.summon("r03", "R", { ramp = RAMP, mote = "Ember" }),
}

return R03
