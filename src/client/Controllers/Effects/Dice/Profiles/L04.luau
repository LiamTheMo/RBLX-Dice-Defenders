--!strict
-- L04 Dream Rail (Legendary, World 2, glacial cyan): the lullaby train (docs/DICE_IDENTITY_VFX.md, LEG_A build in
-- docs/DICE_IDENTITY_VFX_BUILD_LEG_A.md). Schema 2, authored on the die CENTRE (DiceOverhaul.MoveRouted). Look only: the server owns
-- every number. Legendary caps: <= 3 roles per beat, <= 6 layers, idle live <= 20, Low keeps 2 non-flash layers. Front is -Z.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md): Portal-01 swirl (dream tunnel), Heal aoe mist (drowse), Summoning hub (rails).
-- Beat table: [1] line_open 900 (row-complete beam, DiceWiring.l03Rows: at the die that completed the row, from/to = row ends),
-- [2] line_cell 700 (each die of the full row, staggered 100 ms), [3] line_held loop 1800 (each die while the row stays full),
-- [4] line_break 600 (a gap in the row), [5] train 1100 (lane), [6] train_hit 450 (each enemy), [7] doze 1500 (target),
-- [8] sync 800 (die), [9] fullbeam 650 (lane: the pip-7 ULTIMATE, 4 roles), [10] fullbeam_hit 400 (each enemy, 350 ms later; 2 beats, 0.75 s).
-- `line` (passive) is board-derived [1]-[4]; there is no Tap on this die, the pip-7 fullbeam is its peak.
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local em = B.em

local L04 = {}

local CYAN, PALE, DEEP, NIGHT, GOLD = "#46E5E7", "#DAFAFF", "#174F88", "#091933", "#FFD98A"
local RAMP = { PALE, CYAN, DEEP }
local SOFT = { PALE, CYAN, CYAN }
local WIN = { GOLD, PALE, CYAN } -- lit windows

local function beam(id: string, at: number, dur: number, color: string, w: number): { [string]: any }
	return {
		id = id,
		role = "TRAIL",
		kind = "beam",
		tier = "low",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "linearOut", alpha = "snap" },
		colors = { color },
		size_studs = { w, w, w },
		count = 0,
	}
end

local function hit(sfx: string, k: number, chips: number, tier: number)
	local b = H.hit("l04", sfx, k, chips, {
		flash = "Star4",
		chip = "Bubble",
		chipNeon = true,
		hot = SOFT,
		ramp = RAMP,
	})
	if tier >= 2 then -- heavy: a z glyph drifts up off the target
		table.insert(
			b.layers,
			em("l04_hit_zz" .. sfx, "CORE", "DreamZz", "full", 0, 400, 2.6 * k, SOFT, "outCubic", "decay", {
				count = 1,
				lifetime = 0.4,
				size_start = 1 * k,
				speed = 2,
				emit_dir = "Top",
				neon = true,
			})
		)
	end
	return b
end

L04.muzzleOffset = { 0, 1.9, -2.03 }
L04.schema = 2
L04.id = "L04"
L04.name = "Dream Rail"
L04.palette = { hot = PALE, mid = CYAN, cool = DEEP }
L04.moveBeats = {
	line = { 1, 2, 3, 4 },
	train = { 5, 6 },
	doze = { 7 },
	sync = { 8 },
	fullbeam = { 9, 10 },
}
L04.beats = {
	-- IDLE "ghost rails": two thin rails lie on the floor running 10 studs forward (one steady strip, not a ring), a ghost train (lit
	-- windows) slides along them every ~6 s, sleepy bubbles and z glyphs rise from the die, a cyan glow under it. Live ~10 (cap 20).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_rails", "RING", "RailTrack", "low", 0, 2000, 6.2, { PALE, CYAN, CYAN }, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				rot = { 0, 0 },
				att_offset = { 0, -1.9, -2.9 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_train", "SPARKS", "GhostTrain", "low", 0, 2000, 4.3, WIN, "linearOut", "linearOut", {
				rate = 0.28,
				lifetime = 2,
				speed = 3.2,
				emit_dir = "Right",
				att_offset = { -3.2, 0.5, -2.9 },
				alpha_keys = { { 0, 1 }, { 0.2, 0.45 }, { 0.8, 0.45 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_bubbles", "SPARKS", "Bubble", "full", 0, 2000, 0.8, SOFT, "outCubic", "linearOut", {
				rate = 2.5,
				lifetime = 2,
				speed = 1,
				spread = 25,
				emit_dir = "Top",
				att_offset = { 0, 1.6, 0 },
				neon = true,
				hold = true,
			}),
			em("idle_zz", "SPARKS", "DreamZz", "full", 0, 2000, 1.1, SOFT, "outCubic", "linearOut", {
				rate = 1,
				lifetime = 2,
				speed = 0.8,
				spread = 15,
				emit_dir = "Top",
				att_offset = { 0.6, 2, 0 },
				neon = true,
				hold = true,
			}),
			em("idle_glow", "GLOW", "SoftGlow", "full", 0, 2000, 4.5, { CYAN, DEEP, DEEP }, "easeInOut", "pulse", {
				rate = 0.5,
				lifetime = 2,
				att_offset = { 0, -0.8, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	-- Windup: a cyan bell flare over the die and a few bubbles lift off.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "Star8", "low", 0, 150, 2.6, SOFT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 1,
				att_offset = L04.muzzleOffset,
				neon = true,
			}),
			em("fire_bubbles", "SPARKS", "Bubble", "full", 0, 250, 0.4, SOFT, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				speed = 4,
				spread = 120,
				att_offset = L04.muzzleOffset,
				neon = true,
			}),
		},
	},
	-- A bubble bolt with a soft cyan tail (aimed Front, tail behind: memory vfx-trail-orientation-rule).
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "Star4", "low", 0, 400, 2.1, { PALE, CYAN, DEEP }, "snap", "linearOut", {
				count = 1,
				size_start = 2.1,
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
			B.flightRibbon("l04", { CYAN, DEEP }, 0.6),
			em("fl_tail", "TRAIL", "RailTrack", "full", 0, 400, 2.1, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.6,
				squash = -0.6,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 2.65 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_zz", "SPARKS", "DreamZz", "full", 0, 400, 0.7, SOFT, "linearOut", "linearOut", {
				count = 1,
				rate = 6,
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
		normal = hit("", 1, 8, 1),
		heavy = hit("_heavy", 1.25, 10, 2),
		boss = hit("_boss", 1.7, 12, 3),
	},
	ability = {
		{ -- [1] line_open (TRAIL + RING + GLOW, 0.9 s): the row's rails light end to end, a chevron-less pulse runs along the beam
			name = "line_open",
			dur_ms = 900,
			layers = {
				beam("lo_beam", 0, 800, PALE, 1.0),
				em("lo_pulse", "RING", "RailTrack", "full", 0, 800, 9, SOFT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.8,
					size_start = 5,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					att_offset = { 0, -1.9, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				em("lo_glow", "GLOW", "SoftGlow", "low", 0, 600, 5, SOFT, "outCubic", "decay", {
					count = 1,
					lifetime = 0.6,
					size_start = 1.5,
					neon = true,
				}),
			},
		},
		{ -- [2] line_cell (GLOW + SPARKS + CORE, 0.7 s): each die of the row lights as the head reaches it
			name = "line_cell",
			dur_ms = 700,
			layers = {
				em("lc_glow", "GLOW", "SoftGlow", "low", 0, 500, 5.6, SOFT, "outCubic", "decay", {
					count = 1,
					lifetime = 0.5,
					size_start = 2,
					neon = true,
				}),
				em("lc_bubbles", "SPARKS", "Bubble", "full", 0, 450, 0.6, SOFT, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.45,
					speed_range = { 2, 5 },
					spread = 60,
					emit_dir = "Top",
					neon = true,
				}),
				em("lc_zz", "CORE", "DreamZz", "low", 100, 500, 2.4, SOFT, "outCubic", "decay", {
					count = 1,
					lifetime = 0.5,
					size_start = 1,
					speed = 2,
					emit_dir = "Top",
					att_offset = { 0, 1.8, 0 },
					neon = true,
				}),
			},
		},
		{ -- [3] line_held (loop, GLOW + TRAIL, 1.8 s): while the row stays full, the die's rails glow and a faint run line stays lit
			name = "line_held",
			dur_ms = 1800,
			loop = true,
			layers = {
				beam("lh_beam", 0, 1800, CYAN, 0.8),
				em("lh_rail", "GLOW", "RailTrack", "low", 0, 1800, 9, { CYAN, CYAN, DEEP }, "linearOut", "pulse", {
					count = 1,
					lifetime = 1.8,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					att_offset = { 0, -1.9, -4 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [4] line_break (SPARKS + GLOW, 0.6 s): the lit rails snap off, motes drop where the row broke
			name = "line_break",
			dur_ms = 600,
			layers = {
				beam("lb_beam", 0, 300, DEEP, 0.8),
				em("lb_motes", "SPARKS", "ManaMote", "low", 0, 500, 0.4, RAMP, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.5,
					speed_range = { 2, 6 },
					spread = 180,
					accel = { 0, -10, 0 },
					neon = true,
				}),
				em("lb_dim", "GLOW", "SoftGlow", "full", 0, 400, 4, { DEEP, NIGHT, NIGHT }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.5,
					neon = false,
				}),
			},
		},
		{ -- [5] train (CORE + SPARKS + GLOW, 1.1 s): a whole ghost train crosses the lane, windows spilling cyan, a whistle puff at the nose
			name = "train",
			dur_ms = 1100,
			layers = {
				em("tr_train", "CORE", "GhostTrain", "low", 0, 1000, 12, WIN, "linearOut", "linearOut", {
					count = 1,
					lifetime = 1,
					speed = 14,
					emit_dir = "Front",
					att_offset = { 0, 0.4, -1 },
					alpha_keys = { { 0, 1 }, { 0.15, 0.3 }, { 0.8, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("tr_spill", "SPARKS", "Bubble", "low", 0, 900, 0.6, SOFT, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 0.5,
					speed_range = { 1, 3 },
					spread = 30,
					emit_dir = "Front",
					att_offset = { 0, 0.4, -1 },
					neon = true,
				}),
				em("tr_glow", "GLOW", "SoftGlow", "full", 0, 700, 6, SOFT, "outCubic", "decay", {
					count = 1,
					lifetime = 0.7,
					size_start = 2,
					att_offset = { 0, 0.4, -1 },
					neon = true,
				}),
			},
		},
		{ -- [6] train_hit (FLASH + SPARKS, 0.45 s): the train passes through each enemy, a cyan smear and a puff
			name = "train_hit",
			dur_ms = 450,
			layers = {
				em("th_flash", "FLASH", "CK_Burst8", "low", 0, 300, 6, WIN, "easeOut", "decay", {
					count = 1,
					lifetime = 0.3,
					size_start = 3,
					neon = true,
				}),
				em(
					"th_puff",
					"SPARKS",
					"Smoke2",
					"full",
					0,
					400,
					1.4,
					{ PALE, CYAN, NIGHT },
					"linearOut",
					"linearOut",
					{
						count = 5,
						lifetime = 0.4,
						speed_range = { 3, 8 },
						spread = 180,
						neon = false,
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					}
				),
			},
		},
		{ -- [7] doze (CORE + SPARKS + RING, 1.5 s): a bubble closes around the target, z glyphs drift up, it droops
			name = "doze",
			dur_ms = 1500,
			layers = {
				em("dz_bubble", "CORE", "Bubble", "low", 0, 1400, 4.2, SOFT, "outCubic", "decay", {
					count = 1,
					lifetime = 1.4,
					size_start = 7,
					att_offset = { 0, 1.8, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("dz_zz", "SPARKS", "DreamZz", "low", 150, 1300, 1.2, SOFT, "outCubic", "linearOut", {
					rate = 3,
					lifetime = 1,
					speed_range = { 1, 2 },
					spread = 20,
					emit_dir = "Top",
					att_offset = { 0, 2.4, 0 },
					neon = true,
				}),
				em("dz_ring", "RING", "Ripple", "full", 0, 700, 3.6, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.7,
					size_start = 1.2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [8] sync (RING + SPARKS + GLOW, 0.8 s): the rails light in sequence, speed chevron-free sparks ride them
			name = "sync",
			dur_ms = 800,
			layers = {
				em("sy_rails", "RING", "RailTrack", "low", 0, 750, 10, SOFT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.75,
					size_start = 4,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					att_offset = { 0, -1.9, -4.5 },
					alpha_keys = { { 0, 0.2 }, { 0.4, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("sy_riders", "SPARKS", "RecitalNote", "low", 0, 700, 0.5, RAMP, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.6,
					speed_range = { 8, 14 },
					spread = 4,
					emit_dir = "Front",
					att_offset = { 0, -1.4, 0 },
					neon = true,
				}),
				em("sy_glow", "GLOW", "SoftGlow", "full", 0, 500, 5, SOFT, "outCubic", "decay", {
					count = 1,
					lifetime = 0.5,
					size_start = 1.5,
					neon = true,
				}),
			},
		},
		{ -- [9] fullbeam (TRAIL + CORE + SPARKS + FLASH, 0.65 s, ULTIMATE): a double beam down the full row behind a charging ghost train
			name = "fullbeam",
			dur_ms = 650,
			layers = {
				em("fb_beam_a", "TRAIL", "ThinStreak", "low", 0, 600, 3, SOFT, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.45,
					speed_range = { 36, 52 },
					spread = 2,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.7,
					att_offset = { -0.8, 0, -1 },
					neon = true,
				}),
				em("fb_beam_b", "TRAIL", "ThinStreak", "low", 0, 600, 3, SOFT, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.45,
					speed_range = { 36, 52 },
					spread = 2,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.7,
					att_offset = { 0.8, 0, -1 },
					neon = true,
				}),
				em("fb_train", "CORE", "GhostTrain", "full", 0, 600, 14, WIN, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.6,
					speed = 22,
					emit_dir = "Front",
					att_offset = { 0, 0.4, -1 },
					alpha_keys = { { 0, 1 }, { 0.15, 0.3 }, { 0.8, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("fb_zz", "SPARKS", "DreamZz", "full", 0, 600, 1.2, SOFT, "outCubic", "linearOut", {
					rate = 10,
					lifetime = 0.6,
					speed_range = { 3, 8 },
					spread = 40,
					emit_dir = "Front",
					neon = true,
				}),
				em("fb_flash", "FLASH", "Star12", "low", 0, 220, 7, { PALE, CYAN, CYAN }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.22,
					size_start = 2,
					att_offset = { 0, 0.6, -1.5 },
					neon = true,
				}),
			},
		},
		{ -- [10] fullbeam_hit (FLASH + RING + SPARKS, 0.4 s, ULTIMATE): every enemy takes the beam, a mark flash (+20 percent) rings out
			name = "fullbeam_hit",
			dur_ms = 400,
			layers = {
				em("fh_flash", "FLASH", "Star4", "low", 0, 250, 5, { PALE, CYAN, CYAN }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.25,
					size_start = 1.6,
					att_offset = { 0, 2, 0 },
					neon = true,
				}),
				em("fh_ring", "RING", "Shockwave", "full", 0, 380, 5, SOFT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.38,
					size_start = 1.2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
				em("fh_motes", "SPARKS", "Bubble", "full", 0, 400, 0.5, SOFT, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.4,
					speed_range = { 4, 9 },
					spread = 180,
					neon = true,
				}),
			},
		},
	},
	-- Merge: the rails flash end to end and a bell of bubbles pops. Summon: a short train whistle puff, rails fade in.
	merge = {
		dur_ms = 450,
		layers = {
			em("l04_merge_rails", "RING", "RailTrack", "low", 0, 450, 8, SOFT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 4,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				att_offset = { 0, -1.9, -3 },
				neon = true,
			}),
			em("l04_merge_bubbles", "SPARKS", "Bubble", "full", 100, 350, 0.5, SOFT, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.4,
				speed = 6,
				spread = 180,
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 500,
		layers = {
			em("l04_sum_rails", "RING", "RailTrack", "low", 0, 500, 10, SOFT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.5,
				size_start = 6,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				att_offset = { 0, -1.9, -4.5 },
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"l04_sum_puff",
				"SPARKS",
				"Smoke2",
				"full",
				0,
				450,
				1.2,
				{ PALE, CYAN, NIGHT },
				"linearOut",
				"linearOut",
				{
					count = 4,
					lifetime = 0.45,
					speed = 3,
					spread = 40,
					emit_dir = "Top",
					att_offset = { 0, 1, -1.5 },
					neon = false,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				}
			),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(L04, {
	summon = { { "star", "rise", 3, L04.palette.hot }, { "ring", "flare", 6, L04.palette.mid } },
	merge = { { "star", "pull", 2, L04.palette.mid }, { "star", "pull", 2, L04.palette.hot, 180 } },
	flight = { { "star", "skim", 1.9, L04.palette.hot } },
	hit = { { "star", "flare", 4.6, L04.palette.mid } },
	line_open = { { "frame", "flare", 5.8, L04.palette.hot } },
	line_cell = { { "star", "rise", 2.3, L04.palette.mid } },
	line_break = { { "frame", "lens", 5, L04.palette.mid } },
	train = { { "streak", "dash", 6, L04.palette.mid, 90 }, { "streak", "dash", 5, L04.palette.hot, 90, 0.15, 0.85 } },
	train_hit = { { "star", "flare", 5, L04.palette.hot } },
	doze = { { "star", "orbit", 1.4, L04.palette.hot } },
	sync = { { "gem", "orbit", 1.3, L04.palette.hot }, { "gem", "orbit", 1.3, L04.palette.mid, 180 } },
	fullbeam = { { "streak", "dash", 8, L04.palette.hot, 90 }, { "streak", "dash", 8, L04.palette.mid, 90, 0, 1.2 } },
	fullbeam_hit = { { "star", "flare", 6, L04.palette.hot }, { "ring", "flare", 7, L04.palette.mid, 0, 0.12 } },
})

return L04
