--!strict
-- Sanguine. The marker-driven blade paths and oath meter live in OathBlades.
-- This profile handles local accents, the duel mark and the four Crimson Vow phases.
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local em = B.em
local Lms = require(script.Parent.Parent.LmsSecretBuild)

local S04 = {}

local BODY, BRIGHT, PALE, DEEP = "#920823", "#D81D3F", "#F3D7DE", "#590216"
local HOT = { PALE, PALE, BRIGHT }
local RAMP = { PALE, BRIGHT, BODY }
local DARK = { BRIGHT, BODY, DEEP }
local HELM = { 0, 2.5, 0 } -- die-top anchor (charm removed, O-030), die-local
local VISOR = { 1.0, 1.9, -2.0 } -- die front top edge (die-body anchor)
local PLUME = { 1.0, 2.5, 1.9 } -- above the die top rear (die-body anchor)
local GEM_F = { 0, 1.8, -2.0 } -- front side gem, on the top chamfer

-- Impact 0.4 s: a twelve-point crimson flash, blood-bead chips and the thin white parry cross that marks a clean cut. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return H.hit("s04", sfx, k, chips, {
		flash = "CK_Burst8",
		chip = "BloodBead",
		chipNeon = true,
		hot = HOT,
		ramp = DARK,
		third = function(s, kk)
			return em("hit_cross" .. s, "CORE", "CounterX", "low", 0, 250, 4 * kk, HOT, "outCubic", "snap", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.2 * kk,
				neon = true,
			})
		end,
	})
end

S04.schema = 2
S04.id = "S04"
S04.name = "Sanguine"
S04.palette = { hot = PALE, mid = BRIGHT, cool = DEEP }
S04.moveBeats = {
	slash = { 1 },
	bladeoath = { 2 },
	flyingblade = { 3 },
	oathedge = { 4 },
	challenge = { 5, 6 },
	retort = { 7 },
	second = { 13 },
	bladestorm = { 8 },
	crimsonvow = { 9, 10, 11, 12 },
}
S04.beats = {
	-- Identity idle (docs/DICE_IDENTITY_VFX.md S04, owner exception: the two-ring idle the owner liked is KEPT as the base): the blade-glyph circle
	-- and the counter-turning oath seal on the ground, drifting crimson petals and a subdued ground light pool.
	-- The separate oath-blade meshes supply the dimensional blade silhouettes; the idle does not add a flat sprite fan over them.
	-- Flare every 8 s: the blades cross in an X flash (CounterX) with a crimson burst.
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 8,
			beat = {
				Lms.burst("xf_cross", "CORE", "CounterX", "full", 0, 500, 3.2, RAMP, { size_start = 1.2, att_offset = { 0, 3.5, 2.2 }, alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } } }),
				Lms.flash("xf_flash", "CK_Burst8", 0, 250, 2.5, RAMP, { att_offset = { 0, 3.5, 2.2 } }),
				Lms.burst("xf_beads", "SPARKS", "BloodBead", "full", 0, 450, 0.5, RAMP, { count = 5, lifetime = 0.45, speed_range = { 6, 10 }, spread = 180, att_offset = { 0, 3.5, 2.2 } }),
			},
		},
		layers = {
			Lms.steady("idle_glyph", "RING", "KA_RuneRing", "low", 6.6, DARK, { ground = true, rot_speed = { 24, 24 }, vis = 0.7 }),
			Lms.steady("idle_seal", "RING", "CK_OathSeal", "full", 5.6, RAMP, { ground = true, rot_speed = { -48, -48 }, vis = 0.75, att_offset = { 0, -1.88, 0 } }),
			Lms.stream("idle_petals", "SPARKS", "BloodBead", "full", 0.9, { PALE, BRIGHT, BRIGHT }, {
				rate = 9,
				lifetime = 1.4,
				speed = 1.7,
				spread = 140,
				accel = { 0, -3.4, 0 },
				rot_speed = { -120, 120 },
				emit_dir = "Top",
				att_offset = { 0, 2.6, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
			}),
			Lms.steady("idle_pool", "GLOW", "SoftGlow", "full", 8, { BRIGHT, BODY, DEEP }, { ground = true, pool = true, vis = 0.88 }),
		},
	},
	-- Windup 0.15 s: the visor slit flares white-pink, the plume snaps back (the clip) with three embers, a gem flares.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_visor", "FLASH", "Star4", "low", 0, 150, 1.4, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 0.6,
				att_offset = VISOR,
				neon = true,
			}),
			em("fire_gem", "FLASH", "Sparkle4", "full", 0, 200, 0.8, { PALE, BRIGHT, BRIGHT }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 0.3,
				att_offset = GEM_F,
				neon = true,
			}),
			em("fire_embers", "SPARKS", "BloodBead", "full", 0, 250, 0.3, RAMP, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.25,
				speed = 2.5,
				spread = 50,
				emit_dir = "Back",
				att_offset = PLUME,
				neon = true,
			}),
		},
	},
	-- Tapered crimson crescent: bright leading edge, thin comet tail, embers; every layer rides the bolt, aimed Front.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CK_Crescent", "low", 0, 400, 3.1, { PALE, BRIGHT, BODY }, "snap", "linearOut", {
				count = 1,
				size_start = 2.65,
				z_offset = 0.5,
				rate = 20,
				lifetime = 0.25,
				speed = 1.5,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			B.flightRibbon("s04", { BRIGHT, BODY }, 1.08),
			em("fl_tail", "TRAIL", "CometTail", "full", 0, 400, 2.65, DARK, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.4,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.2 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_embers", "SPARKS", "BloodBead", "full", 0, 400, 0.45, DARK, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 6),
		heavy = hit("_heavy", 1.25, 8),
		boss = hit("_boss", 1.7, 10),
	},
	ability = {
		{ -- [1] slash (pip 1; TRAIL + SPARKS + FLASH, 0.3 s): kit Slash Example, ONE flipbook crescent sheet and a fast spec burst, nothing else
			name = "slash",
			dur_ms = 300,
			layers = {
				em("sl_crescent", "TRAIL", "CK_SlashSheet", "low", 0, 250, 4.5, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 1.2,
					flipbook = { layout = "Grid4x4", mode = "OneShot", fps = 50 },
					neon = true,
				}),
				em("sl_specs", "SPARKS", "Sparkle4", "full", 40, 250, 0.3, HOT, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.3,
					speed_range = { 14, 18 },
					drag = 13,
					spread = 180,
					neon = true,
				}),
				em("sl_flash", "FLASH", "Star4", "low", 0, 150, 1.6, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.15,
					size_start = 0.7,
					neon = true,
				}),
				-- A delayed, darker second cut gives the bright leading crescent a blood-red wake.
				em("sl_aftercut", "TRAIL", "CK_Crescent", "full", 60, 240, 3.4, DARK, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.24,
					size_start = 1,
					rot_speed = { -100, -100 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [2] bladeoath (pip 3; SPARKS + TRAIL + GLOW, 0.5 s): kit vampiric Meteor pack drain, blood beads are pulled out of the fallen enemy into the helm
			name = "bladeoath",
			dur_ms = 500,
			layers = {
				em(
					"bo_beads",
					"SPARKS",
					"BloodBead",
					"low",
					0,
					400,
					0.75,
					{ PALE, BRIGHT, BODY },
					"linearOut",
					"linearOut",
					{
						count = 4,
						lifetime = 0.4,
						speed_range = { 8, 10 },
						shape = "Sphere",
						shape_style = "Surface",
						shape_in_out = "Inward",
						att_offset = HELM,
						neon = true,
					}
				),
				em("bo_trail", "TRAIL", "ThinStreak", "full", 0, 400, 1.2, DARK, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.3,
					speed_range = { 8, 10 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					orient = "VelocityParallel",
					squash = -0.6,
					att_offset = HELM,
					neon = true,
				}),
				em("bo_glow", "GLOW", "SoftGlow", "low", 180, 300, 1.8, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.3,
					size_start = 0.6,
					att_offset = HELM,
					neon = true,
				}),
			},
		},
		{ -- [3] flyingblade (pip 3; TRAIL + SMOKE-DUST + FLASH, 0.6 s): kit Slashes S-curve, ONE spinning blade sprite down the lane over a blood-mist wake
			name = "flyingblade",
			dur_ms = 600,
			layers = {
				em("fb_spin", "TRAIL", "SpinBlade", "low", 0, 250, 1, RAMP, "linearOut", "linearOut", { count = 1, lifetime = 0.25, rot_speed = { 600, 600 }, att_offset = HELM, neon = true }),
				em(
					"fb_wake",
					"SMOKE-DUST",
					"CurlSmoke2",
					"full",
					0,
					500,
					1.6,
					{ BRIGHT, BODY, DEEP },
					"easeOut",
					"linearOut",
					{
						rate = 8,
						lifetime = 0.4,
						speed = 6,
						spread = 14,
						size_start = 0.6,
						emit_dir = "Front",
						att_offset = HELM,
						neon = false,
					}
				),
				em("fb_flash", "FLASH", "CK_Burst8", "low", 0, 150, 2.2, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.15,
					size_start = 0.8,
					att_offset = HELM,
					neon = true,
				}),
				-- Thin forward streak follows the flying blade; individual chain hits still use their own target beats.
				em("fb_streak", "TRAIL", "CometTail", "full", 40, 450, 2.4, DARK, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.3,
					speed = 10,
					spread = 3,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.7,
					att_offset = HELM,
					neon = true,
				}),
			},
		},
		{ -- [4] Oath Edge brightens the held blades, with one glint above the die.
			name = "oathedge",
			dur_ms = 200,
			layers = {
				em("oe_glow", "GLOW", "CK_Chevron", "low", 0, 200, 2.2, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 0.8,
					att_offset = HELM,
					neon = true,
				}),
			},
		},
		{ -- [5] challenge (pip 5; CORE + RING + DECAL, 0.8 s): kit TargetCircle + Block, duel brackets slam shut round the boss, a dash ring, one crossed-swords mark
			name = "challenge",
			dur_ms = 800,
			layers = {
				em("ch_brackets", "CORE", "DuelBrackets", "low", 0, 600, 4.5, HOT, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.6,
					size_start = 6,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					anchor = "ground",
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				em("ch_ring", "RING", "CK_DashRing", "full", 0, 600, 6, RAMP, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.6,
					size_start = 6,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { 90, 90 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				B.decal("ch_lock", "CK_Lock", "low", 800, 6, 6, BRIGHT),
				em("ch_crossed", "CORE", "CrossSwords", "full", 80, 600, 1, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.6,
					size_start = 0.45,
					att_offset = { 0, 3, 0 },
					neon = true,
				}),
			},
		},
		{ -- [6] challenge_hold (pip 5; DECAL + CORE, loop 2 s, HANG beat): the brackets breathe over the boss, ONE crossed-swords sprite above
			name = "challenge_hold",
			dur_ms = 2000,
			loop = true,
			layers = {
				B.decal("chh_duel", "RingThin", "low", 2000, 6, 6, BRIGHT),
				em("chh_swords", "CORE", "CrossSwords", "low", 0, 2000, 1.0, RAMP, "easeOut", "snap", {
					rate = 0.5,
					lifetime = 2,
					size_start = 0.9,
					att_offset = { 0, 2.6, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.25 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [7] retort (pip 5; CORE + RING + SPARKS, 0.5 s): kit Parry burst, a thin white parry X snaps on the die, a counter ring and deflected sparks
			name = "retort",
			dur_ms = 500,
			layers = {
				em("rt_x", "CORE", "CounterX", "low", 0, 300, 6.5, HOT, "outCubic", "snap", {
					count = 1,
					lifetime = 0.3,
					size_start = 1.5,
					att_offset = { 0, 1.2, 0 },
					neon = true,
				}),
				em("rt_ring", "RING", "Shockwave", "low", 60, 400, 11, DARK, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
				em("rt_sparks", "SPARKS", "Sparkle4", "full", 0, 300, 0.35, HOT, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.3,
					speed_range = { 20, 28 },
					drag = 8,
					spread = 180,
					att_offset = { 0, 1.2, 0 },
					neon = true,
				}),
			},
		},
		{ -- [8] Bladestorm launch seal. The swords travel to the marked enemies.
			name = "bladestorm",
			dur_ms = 700,
			layers = {
				em("bs_fan", "CORE", "BladeFan", "low", 0, 500, 4, HOT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 1.4,
					att_offset = { 1.0, 3.0, 1.69 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("bs_ring", "RING", "KA_ThornRing", "full", 100, 500, 9, DARK, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { 200, 200 },
					att_offset = { 0, -1.2, 0 },
					neon = true,
				}),
			},
		},
		{ -- [9] Crimson Vow closes the rose around the strongest target.
			name = "crimsonvow",
			dur_ms = 800,
			layers = {
				em("cv_rose", "RING", "BladeRose", "low", 0, 800, 6.5, HOT, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.8,
					size_start = 16,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					anchor = "ground",
					rot_speed = { -120, -120 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"cv_beads",
					"SPARKS",
					"BloodBead",
					"full",
					200,
					600,
					0.6,
					{ PALE, BRIGHT, BRIGHT },
					"linearOut",
					"linearOut",
					{
						count = 12,
						lifetime = 0.5,
						speed_range = { 14, 20 },
						shape = "Sphere",
						shape_style = "Surface",
						shape_in_out = "Inward",
						neon = true,
					}
				),
				em("cv_core", "GLOW", "HardGlow", "full", 300, 500, 6, { BRIGHT, BODY, DEEP }, "easeIn", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 0.5,
					neon = true,
				}),
			},
		},
		{ -- [10] The bloom opens into a second ring and falling beads.
			name = "crimsonvow_strike",
			dur_ms = 600,
			layers = {
				-- A vertical bloom above the horizontal oath seal keeps the strike legible at lane height.
				Lms.burst("cs_bloom", "FLASH", "BladeRose", "full", 60, 480, 9, DARK, {
					size_start = 2.5,
					att_offset = { 0, 1.6, 0 },
					rot_speed = { 65, 65 },
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.28 }, { 1, 1 } },
				}),
				em("cs_flash", "FLASH", "CK_Burst12", "low", 0, 220, 6, { BRIGHT, BODY, DEEP }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.22,
					size_start = 2.5,
					neon = true,
				}),
				em("cs_ring", "RING", "Shockwave", "low", 0, 550, 9, DARK, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.55,
					size_start = 2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
				em("cs_crack", "RING", "KA_CrackNet", "full", 0, 600, 10, DARK, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.6,
					size_start = 3,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					anchor = "ground",
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				-- The lingering oath circle separates the converging blades from the impact flash.
				em("cs_oath", "RING", "CK_OathSeal", "full", 100, 500, 9, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 3,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					anchor = "ground",
					rot_speed = { -90, -90 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"cs_beads",
					"SPARKS",
					"BloodBead",
					"full",
					0,
					450,
					0.7,
					{ PALE, BRIGHT, BODY },
					"snap",
					"linearOut",
					{
						count = 16,
						lifetime = 0.45,
						speed_range = { 18, 28 },
						drag = 6,
						spread = 180,
						neon = true,
					}
				),

			},
		},
		{ -- [11] crimsonvow_sigil (pip 7 TAP, SIGIL; RING + GLOW + SPARKS, 0.9 s): kit RNG-Aura-01, the oath sigil blooms under the die while the helm blazes
			name = "crimsonvow_sigil",
			dur_ms = 900,
			layers = {
				em("sg_seal", "RING", "CK_OathSeal", "low", 0, 900, 11, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.9,
					size_start = 1,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { 70, 70 },
					att_offset = { 0, -1.88, 0 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.15 }, { 0.7, 0.15 }, { 1, 1 } },
					neon = true,
				}),
				em("sg_helm", "GLOW", "HardGlow", "low", 0, 800, 5, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.8,
					size_start = 1.5,
					att_offset = HELM,
					neon = true,
				}),
				em("sg_embers", "SPARKS", "Ember", "full", 0, 800, 0.4, RAMP, "linearOut", "linearOut", {
					count = 14,
					lifetime = 0.8,
					speed_range = { 3, 6 },
					spread = 30,
					emit_dir = "Top",
					att_offset = { 0, -1.5, 0 },
					neon = true,
				}),
			},
		},
		{ -- [12] Cool the seal and release petals without inventing new oaths.
			name = "crimsonvow_after",
			dur_ms = 1000,
			layers = {
				Lms.burst("af_fan", "CORE", "CK_OathSeal", "low", 0, 900, 6, HOT, { size_start = 2, ground = true, alpha_keys = { { 0, 0.9 }, { 0.5, 0.15 }, { 1, 0.5 } } }),
				Lms.burst("af_petals", "SPARKS", "Wisp1", "full", 0, 1000, 0.9, RAMP, { count = 16, lifetime = 1, speed = 1.5, spread = 70, shape = "Disc", emit_dir = "Bottom", att_offset = { 0, 5, 0 }, rot_speed = { -90, 90 } }),
				Lms.burst("af_glow", "GLOW", "SoftGlow", "low", 0, 900, 14, DARK, { size_start = 14, ground = true, alpha_keys = { { 0, 0.4 }, { 1, 1 } } }),
			},
		},
		{ -- [13] Second Vow quickens the caster. A single glint rises off the front gem.
			name = "second",
			dur_ms = 400,
			layers = {
				Lms.burst("second_gem", "CORE", "StarFine", "low", 0, 400, 1.3, RAMP, {
					att_offset = GEM_F,
					size_start = 0.4,
					speed = 2,
					emit_dir = "Top",
					alpha_keys = { { 0, 0.35 }, { 0.35, 0.1 }, { 1, 1 } },
				}),
			},
		},
	},
	-- Secret grandeur: merge = a small blade rose closes over the die with a seal and a blood-bead burst; summon = the blade fan opens
	-- above the die over a rising crimson glow.
	merge = {
		dur_ms = 450,
		layers = {
			em("s04_merge_rose", "RING", "BladeRose", "low", 0, 450, 4, HOT, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 8,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				rot_speed = { -150, -150 },
				att_offset = { 0, 1.8, 0 },
				neon = true,
			}),
			em("s04_merge_beads", "SPARKS", "BloodBead", "low", 150, 300, 0.5, RAMP, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.4,
				speed = 7,
				spread = 180,
				neon = true,
			}),
			em("s04_merge_flash", "FLASH", "CounterX", "low", 150, 200, 3, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 1,
				att_offset = { 0, 1.8, 0 },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 500,
		layers = {
			em("s04_sum_fan", "CORE", "BladeFan", "low", 0, 500, 3.2, HOT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.5,
				size_start = 1,
				att_offset = { 0, 2.6, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("s04_sum_glow", "GLOW", "SoftGlow", "low", 0, 450, 4, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 1,
				alpha_keys = { { 0, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("s04_sum_embers", "SPARKS", "Ember", "full", 0, 450, 0.3, RAMP, "linearOut", "linearOut", {
				count = 8,
				lifetime = 0.5,
				speed = 4,
				spread = 40,
				emit_dir = "Top",
				neon = true,
			}),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(S04, {
	summon = { { "sickle", "crown", 5, S04.palette.mid }, { "sickle", "crown", 5, S04.palette.hot, 180 } },
	merge = { { "spear", "pull", 0.9, S04.palette.mid }, { "spear", "pull", 0.9, S04.palette.hot, 180 } },
	flight = { { "sickle", "skim", 2, S04.palette.mid } },
	hit = { { "sickle", "sweep", 4, S04.palette.mid } },
	slash = { { "sickle", "sweep", 6, S04.palette.hot } },
	bladeoath = { { "shard", "rise", 1.4, S04.palette.mid } },
	flyingblade = { { "sickle", "dash", 5, S04.palette.mid, 90 } },
	challenge = { { "ring", "lens", 6, S04.palette.mid } },
	retort = { { "sickle", "sweep", 6, S04.palette.mid }, { "sickle", "sweep", 6, S04.palette.hot, 180, 0.09 } },
	bladestorm = { { "sickle", "crown", 5, S04.palette.mid }, { "sickle", "crown", 5, S04.palette.hot, 120 }, { "sickle", "crown", 5, S04.palette.mid, 240 } },
	crimsonvow = { { "spear", "pull", 1.1, S04.palette.mid }, { "spear", "pull", 1.1, S04.palette.hot, 120 }, { "spear", "pull", 1.1, S04.palette.mid, 240 } },
	crimsonvow_strike = { { "spear", "erupt", 1.4, S04.palette.mid }, { "spear", "erupt", 1.4, S04.palette.hot, 120 }, { "spear", "erupt", 1.4, S04.palette.mid, 240 } },
	crimsonvow_sigil = { { "sickle", "crown", 6, S04.palette.mid }, { "sickle", "crown", 6, S04.palette.hot, 180 } },
	crimsonvow_after = { { "shard", "scatter", 1, S04.palette.mid }, { "shard", "scatter", 0.9, S04.palette.hot, 180 } },
})

return S04
