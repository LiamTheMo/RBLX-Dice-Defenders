--!strict
-- E01 Umbra (Epic, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/E01_Umbra/BRIEF.md).
-- Look only: the server owns every number. Violet shadow die; floating ornament = two diamond cards at the rear (OrnamentData E01,
-- hover die-local (0, 3.05, 1.6)); the swap (yaw turn) and the blink are the clip, the layers below are sprites.
-- Epic caps: <= 3 roles per beat, <= 5 layers, live <= 30 (Low 15), idle live <= 8. Colours from palette.json.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md): CrimsonKnight_AstralCopy (translucent copy of a thing flickering over
-- it: surge_echo, echo_ghost), CrimsonKnight_Shadow (smoke pack pouring along the ground: rise_smoke, extract_pour).
-- REAL moveset (src/shared/Movesets/Epic.luau): echo (Hit proc), rise (Summon), surge (MergeA), extract (capstone Tap, pick Cell);
-- the brief's pip 3 swap / pip 5 repeat / pip 7 copy are mapped onto them. Beat table (ability index = order below):
-- [1] echo 350 ms (at the target), [2] rise 600 ms (on the summoned die), [3] surge 400 ms (on the die), [4] extract 600 ms
-- (on the die; the integrator may play it again at the picked die: mirrored sigil), [5] extract_ring loop 1500 ms (over the
-- copying die, play it for the copy duration and cancel it).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local E01 = {}

local ACC, BODY, DEEP, GLINT = "#C091F5", "#7D30D5", "#331451", "#DABBF7"
local RAMP = { ACC, BODY, DEEP }
local HOT = { GLINT, ACC, BODY }
local DARK = { BODY, DEEP, DEEP }
local CARD = { 0, 2.2, 1.6 } -- die-top anchor (charm removed, O-030), die-local

-- Impact: star flash, mirror-shard chips and a dark violet wipe sheet along the target. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return H.hit("e01", sfx, k, chips, {
		flash = "Star4",
		chip = "E02_MirrorDiamond2",
		hot = HOT,
		ramp = RAMP,
		third = function(s, kk)
			return em(
				"hit_wipe" .. s,
				"TRAIL",
				"StreakClean",
				"low",
				0,
				300,
				3.2 * kk,
				DARK,
				"linearOut",
				"linearOut",
				{
					rate = 14,
					lifetime = 0.25,
					speed = 14,
					spread = 2,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = false,
				}
			)
		end,
	})
end

E01.schema = 2
E01.id = "E01"
E01.name = "Umbra"
E01.palette = { hot = GLINT, mid = ACC, cool = DEEP }
E01.moveBeats = { echo = { 1 }, rise = { 2 }, surge = { 3 }, extract = { 4, 5 } }
E01.beats = {
	-- Grand idle (O-031, Epic cap 12 live, 11 here): a ring of six shadow diamonds orbits above the die (turning plate), a counter-turning
	-- diamond sigil under it, dark smoke peels off the front edge, shadow cards drift up and the top pips pulse (kit RNG-Aura-01 ring +
	-- SasukeCurseAura smoke, recoloured violet).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			G.plate("idle_orbit", "OrbitDiamonds", "low", 0, 2000, 6.2, { GLINT, ACC, BODY }, 55, {
				rate = 1,
				count = 0,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 1 }, { 0.25, 0.25 }, { 0.75, 0.25 }, { 1, 1 } },
				hold = true,
			}),
			G.plate("idle_seal", "DiamondSigil", "full", 0, 2000, 5.4, { ACC, BODY, DEEP }, -25, {
				rate = 1,
				count = 0,
				att_offset = { 0, -1.9, 0 },
				hold = true,
			}),
			em("idle_smoke", "SMOKE-DUST", "CurlSmoke1", "low", 0, 2000, 1.4, DARK, "easeOut", "linearOut", {
				rate = 2,
				lifetime = 2,
				speed = 0.4,
				spread = 30,
				size_start = 0.8,
				emit_dir = "Top",
				att_offset = { 0, 1.9, -1.9 },
				alpha_keys = { { 0, 0.8 }, { 0.4, 0.6 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_cards", "SPARKS", "UmbraCard", "full", 0, 2000, 0.8, HOT, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				speed = 0.7,
				spread = 25,
				emit_dir = "Top",
				att_offset = { 0, 1.2, 0 },
				rot = { -20, 20 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_pips", "SPARKS", "SoftGlow", "full", 0, 2000, 2.4, RAMP, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 1.2,
				att_offset = { 0, 2.0, 0 },
				alpha_keys = { { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	-- Windup 0.1 s: a violet card flashes and a ghost copy slips forward of it.
	fire = {
		dur_ms = 250,
		layers = {
			G.flash("fire_card", "UmbraCard", "low", 0, 1.8, HOT, { lifetime = 0.14, att_offset = CARD }),
			G.glow("fire_bloom", "SoftGlow", "low", 0, 160, 2.0, RAMP, { att_offset = CARD }),
			G.burst("fire_ghost", "E02_MirrorDiamond2", "full", 0, 0.25, 2, 3, 0.5, HOT, { emit_dir = "Front", spread = 25, att_offset = CARD }),
		},
	},
	-- Diamond shadow bolt with a shadow-wipe tail and trailing ghost cards; every layer rides the bolt, aimed Front with the
	-- trail offset behind the head (memory vfx-trail-orientation-rule).
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "E02_MirrorDiamond2", "low", 0, 400, 1.2, { GLINT, ACC, BODY }, "snap", "linearOut", {
				count = 1,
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
			em("fl_tail", "TRAIL", "StreakClean", "low", 0, 400, 2.6, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.6,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.3 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_ghosts", "SPARKS", "UmbraCard", "full", 0, 400, 0.9, DARK, "outExpo", "linearOut", {
				rate = 10,
				lifetime = 0.4,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.6 }, { 1, 1 } },
				neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 5),
		heavy = hit("_heavy", 1.25, 7),
		boss = hit("_boss", 1.7, 9),
	},
	ability = {
		{ -- [1] echo (the repeated hit, FLASH + TRAIL + SPARKS, 0.35 s; kit Astral Copy): two shadow-card ghosts flicker over the target one after the other, a wipe sheet, shards
			name = "echo",
			dur_ms = 350,
			layers = {
				G.flash("echo_ghost", "UmbraCard", "low", 0, 3.2, HOT, {
					lifetime = 0.25,
					size_start = 1.8,
					alpha_keys = { { 0, 0.8 }, { 0.2, 0.3 }, { 0.4, 0.7 }, { 0.6, 0.3 }, { 1, 1 } },
				}),
				G.flash("echo_ghost2", "UmbraCard", "full", 110, 3.8, { ACC, BODY, DEEP }, {
					lifetime = 0.25,
					size_start = 2.2,
					alpha_keys = { { 0, 0.9 }, { 0.3, 0.4 }, { 0.6, 0.8 }, { 1, 1 } },
				}),
				em("echo_wipe", "TRAIL", "StreakClean", "low", 0, 300, 2.6, DARK, "linearOut", "linearOut", {
					rate = 16,
					lifetime = 0.25,
					speed = 12,
					spread = 2,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = false,
				}),
				G.burst("echo_chips", "E02_MirrorDiamond2", "full", 0, 0.3, 5, 14, 0.4, RAMP, { neon = false }),
			},
		},
		{ -- [2] rise (the shadow summoned, SMOKE-DUST + RING + SPARKS, 0.6 s; kit shadow pack + Summoning Free): smoke pours up over a turning sigil, an orbit of diamonds widens, two shadow cards peel off
			name = "rise",
			dur_ms = 600,
			layers = {
				em("rise_smoke", "SMOKE-DUST", "CurlSmoke1", "low", 0, 500, 1.8, DARK, "outCubic", "linearOut", {
					rate = 24,
					lifetime = 0.5,
					speed = 5,
					spread = 30,
					size_start = 0.9,
					emit_dir = "Top",
					att_offset = { 0, 1.0, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = false,
				}),
				G.plate("rise_sigil", "DiamondSigil", "low", 0, 600, 4.2, { HOT[1], ACC, ACC }, 60, { anchor = "ground" }),
				G.ring("rise_orbit", "OrbitDiamonds", "full", 60, 540, 7, HOT, { rot_speed = { 120, 120 }, att_offset = { 0, 0.4, 0 } }),
				em("rise_cards", "SPARKS", "UmbraCard", "full", 0, 600, 1.0, HOT, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.55,
					speed = 3.5,
					spread = 35,
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [3] surge (the merge surge, FLASH + SPARKS + RING, 0.4 s; kit Astral Copy ring + Gravity inward pull): motes are pulled into the die, then an echo outline flares and a ring pulses
			name = "surge",
			dur_ms = 400,
			layers = {
				G.burst("surge_in", "Sparkle4", "low", 0, 0.25, 10, 5, 0.45, HOT, {
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					drag = 0,
				}),
				G.flash("surge_echo", "DiamondSigil", "low", 180, 4.4, HOT, {
					lifetime = 0.22,
					size_start = 3.4,
					alpha_keys = { { 0, 0.8 }, { 0.2, 0.3 }, { 0.4, 0.7 }, { 0.6, 0.3 }, { 1, 1 } },
				}),
				G.ring("surge_ring", "RingThin", "full", 180, 220, 5, RAMP, { att_offset = { 0, 1.9, 0 } }),
			},
		},
		{ -- [4] extract 7a (Tap spectacle, SMOKE-DUST + TRAIL + RING, 0.6 s; kit shadow pack pour + Summoning Free + RNG-Aura ring): a violet smoke wave pours along the lane floor over a turning sigil, an orbit of diamonds expands, shadow cards fire ahead
			name = "extract",
			dur_ms = 600,
			layers = {
				em("ex_smoke", "SMOKE-DUST", "CurlSmoke1", "low", 0, 500, 1.8, DARK, "outCubic", "linearOut", {
					rate = 22,
					lifetime = 0.5,
					speed = 12,
					spread = 15,
					size_start = 1.0,
					emit_dir = "Front",
					att_offset = { 0, -1.5, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = false,
				}),
				em("ex_wipe", "TRAIL", "StreakClean", "full", 0, 450, 2.4, RAMP, "linearOut", "linearOut", {
					rate = 16,
					lifetime = 0.3,
					speed = 28,
					spread = 2,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, -1.5, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("ex_cards", "TRAIL", "UmbraCard", "full", 100, 400, 1.2, HOT, "linearOut", "linearOut", {
					rate = 12,
					lifetime = 0.3,
					speed = 22,
					spread = 10,
					emit_dir = "Front",
					att_offset = { 0, -0.5, 0 },
					neon = true,
				}),
				G.plate("ex_sigil", "DiamondSigil", "low", 0, 600, 4.6, { HOT[1], ACC, BODY }, 80, { anchor = "ground" }),
				G.ring("ex_orbit", "OrbitDiamonds", "full", 0, 600, 8, RAMP, { rot_speed = { -160, -160 }, att_offset = { 0, -1.5, 0 } }),
			},
		},
		{ -- [5] extract 7b loop (RING + SPARKS, 1.5 s per cycle): a diamond ring over the copying die shrinks as the copy runs down, a small orbit turns inside it; the caller cancels it with the status
			name = "extract_ring",
			dur_ms = 1500,
			loop = true,
			layers = {
				em("exr_ring", "RING", "DiamondSigil", "low", 0, 1500, 1.6, RAMP, "linearOut", "linearOut", {
					rate = 0.7,
					lifetime = 1.5,
					size_start = 3.4,
					att_offset = { 0, 2.6, 0 },
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					alpha_keys = { { 0, 1 }, { 0.2, 0.4 }, { 0.8, 0.5 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
				G.plate("exr_orbit", "OrbitDiamonds", "full", 0, 1500, 3.2, HOT, 140, {
					rate = 0.7,
					count = 0,
					att_offset = { 0, 2.6, 0 },
					hold = true,
				}),
				em("exr_motes", "SPARKS", "Sparkle4", "full", 0, 1500, 0.35, HOT, "linearOut", "linearOut", {
					rate = 3,
					lifetime = 1,
					speed = 0.8,
					spread = 60,
					emit_dir = "Top",
					att_offset = { 0, 2.4, 0 },
					neon = true,
					hold = true,
				}),
			},
		},
	},
	merge = G.merge("e01", "E", { ramp = RAMP, glint = GLINT, ring = "DiamondSigil", mote = "UmbraCard" }),
	summon = G.summon("e01", "E", { ramp = RAMP, ring = "DiamondSigil", mote = "UmbraCard" }),
}

return E01
