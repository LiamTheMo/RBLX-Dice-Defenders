--!strict
-- L05 Gigabot (Legendary, World 3), schema 2, LEG_B identity pass (brief: docs/DICE_IDENTITY_VFX.md L05, build: docs/DICE_IDENTITY_VFX_BUILD_LEG_B.md).
-- Look only: the server owns every number. Signature idle "radar and thump": a radar sweep wedge turning above the die (the one
-- steady element), steam puffing off a side vent, blinking panel lights and a tiny dust thump at the feet. Legendary: <= 3 roles per beat
-- (4 on the rampage ultimate), <= 6 layers, idle live <= 20. Kit shapes copied structurally (docs/VFX_KIT_ATLAS.md): Tech Sphere (hex
-- plate under the scan), Explosion-01 (steam / dust puff), MageOrc_Meteor impact structure (stomp). Moveset: src/shared/Movesets/Legendary.luau L05.
-- Beat table (ability index): [1] stomp (tgt) [2] tremor (die) [3] roar (die, boss spawn) [4] aftershock (tgt, kill) [5] muster (die, 20 s)
-- [6] missiles (tgt, Evo 1) [7] rampage_fist (tgt, Tap beat 1) [8] rampage_slam (tgt, beat 2) [9] rampage_mark (tgt, boss red mark).
local K = require(script.Parent.Parent.LegBBuild)
local G, em, B = K.G, K.em, K.B

local L05 = {}

local VIOLET, LILAC, DEEP, UV, RED = "#A24BFF", "#D9B9FF", "#411983", "#B26BFF", "#FF4A3A"
local RAMP = { LILAC, VIOLET, DEEP }
local HOT = { "#F6EEFF", LILAC, VIOLET }
local PLASMA = { "#F0E1FF", UV, "#6F45DF" }
local REDR = { "#FFD0C8", RED, "#8C1D18" }
local STEAM = { "#EFFFF9", "#A8B0C4", "#555574" }
local DUST = { "#B7C9C4", "#6E8A84", "#2F4541" }

L05.schema = 2
L05.muzzleOffset = { 0, 1.6, -2.08 }
L05.id = "L05"
L05.name = "Gigabot"
L05.palette = { hot = "#F6EEFF", mid = VIOLET, cool = DEEP }
L05.moveBeats = {
	stomp = { 1 },
	tremor = { 2 },
	roar = { 3 },
	aftershock = { 4 },
	muster = { 5 },
	missiles = { 6 },
	rampage = { 7, 8, 9 },
}

local function hit(sfx: string, k: number, chips: number, level: number)
	return K.hit("l05", {
		flash = "M03_Hammer3",
		chip = "Spike",
		ring = "Shockwave",
		hot = HOT,
		ramp = RAMP,
		heavy = function(s, _kk)
			return G.burst("l05_hit_dust" .. s, "Dust", "full", 0, 350, 8, 4, 9, DUST, { size_start = 1, neon = false })
		end,
		boss = function(s, kk)
			return G.flat(
				"l05_hit_crack" .. s,
				"W2GroundCrack",
				"full",
				0,
				450,
				9 * kk,
				RAMP,
				3,
				0,
				{ count = 1, lifetime = 0.45 }
			)
		end,
	}, sfx, k, chips, level)
end

L05.beats = {
	-- Radar wedge turning above the die (steady CORE, 4 s a turn), steam off a vent, blinking panel lights, dust thump. Live ~13 (cap 20).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			K.steady("idle_radar", "CORE", "RadarSweep", "low", 6, { LILAC, LILAC, VIOLET }, 90, { 0, 3.4, 0 }, 0.3),
			K.stream(
				"idle_steam",
				"SMOKE-DUST",
				"CurlSmoke1",
				"full",
				1.6,
				STEAM,
				5,
				1.2,
				2,
				25,
				{ 1.5, 2.25, 0.65 },
				{ neon = false, rot_speed = { 32, 70 }, accel = { -0.9, 1.8, 0 } }
			),
			K.stream(
				"idle_lights",
				"SPARKS",
				"Sparkle4",
				"low",
				0.5,
				{ UV, LILAC, UV },
				2.5,
				2,
				0.2,
				180,
				{ 0, 1.0, 0 }
			),
			K.stream(
				"idle_thump",
				"SMOKE-DUST",
				"Dust",
				"full",
				3,
				DUST,
				0.3,
				1.6,
				0.8,
				180,
				{ 0, -1.8, 0 },
				{ neon = false }
			),
		},
	},
	fire = K.fire("l05", HOT, RAMP, "C05_Reticle", "Spike", L05.muzzleOffset),
	flight = K.flight("l05", "R03_Lance2", "L01_SpeedBundle2", RAMP, STEAM),
	hit = { normal = hit("", 1, 8, 1), heavy = hit("_heavy", 1.25, 10, 2), boss = hit("_boss", 1.7, 12, 3) },
	ability = {
		{ -- [1] stomp (DECAL + SMOKE-DUST + RING, 0.7 s): a footfall, teal crack lines on the floor, a dust blast
			name = "stomp",
			dur_ms = 700,
			layers = {
				B.decal("st_crack", "W2GroundCrack", "low", 700, 9, 9, VIOLET),
				G.burst("st_dust", "Dust", "low", 0, 500, 12, 6, 14, DUST, { size_start = 1.2, neon = false }),
				G.flat("st_ring", "Shockwave", "full", 0, 450, 10, RAMP, 2, 0, { count = 1, lifetime = 0.45 }),
			},
		},
		{ -- [2] tremor (RING + SPARKS + SMOKE-DUST, 0.9 s): the lane shudders, knock-back chevrons run outward
			name = "tremor",
			dur_ms = 900,
			layers = {
				G.flat(
					"tr_ring",
					"RingDash",
					"low",
					0,
					800,
					18,
					HOT,
					3,
					40,
					{ count = 1, lifetime = 0.8, att_offset = { 0, -1.9, 0 } }
				),
				G.rise(
					"tr_chev",
					"SPARKS",
					"KA_Chevron",
					"low",
					0,
					700,
					1.2,
					RAMP,
					14,
					5,
					9,
					0.6,
					{ spread = 70, att_offset = { 0, -1.5, 0 } }
				),
				G.burst(
					"tr_rubble",
					"Smoke2",
					"full",
					0,
					500,
					8,
					3,
					8,
					DUST,
					{ neon = false, att_offset = { 0, -1.5, 0 } }
				),
			},
		},
		{ -- [3] roar (CORE + GLOW + RING, 1.0 s): the radar flares red and a siren sweep spins across the lane
			name = "roar",
			dur_ms = 1000,
			layers = {
				em("ro_sweep", "CORE", "RadarSweep", "low", 0, 900, 11, REDR, "easeOut", "decay", {
					count = 1,
					lifetime = 0.9,
					size_start = 5,
					rot_speed = { 360, 360 },
					att_offset = { 0, 3.4, 0 },
					neon = true,
				}),
				G.pop("ro_glow", "GLOW", "SoftGlow", "full", 0, 700, 7, REDR, 2, { att_offset = { 0, 3.4, 0 } }),
				G.flat(
					"ro_ring",
					"TickRing",
					"low",
					100,
					800,
					14,
					REDR,
					4,
					-60,
					{ count = 1, lifetime = 0.8, att_offset = { 0, -1.9, 0 } }
				),
			},
		},
		{ -- [4] aftershock (SPARKS + SMOKE-DUST + FLASH, 0.5 s): a small dust and spark pop at the corpse
			name = "aftershock",
			dur_ms = 500,
			layers = {
				G.burst(
					"af_sparks",
					"ThinStreak",
					"low",
					0,
					350,
					10,
					8,
					16,
					HOT,
					{ orient = "VelocityParallel", squash = -0.5 }
				),
				em(
					"af_puff",
					"SMOKE-DUST",
					"CurlSmoke1",
					"full",
					0,
					450,
					5,
					DUST,
					"outCubic",
					"linearOut",
					{ count = 2, lifetime = 0.45, size_start = 1.5, neon = false }
				),
				G.pop("af_flash", "FLASH", "Star4", "low", 0, 200, 3.4, PLASMA, 1),
			},
		},
		{ -- [5] muster (RING + SPARKS + FLASH, 1.1 s): hex panels sweep the board, a gear clank pops on the die
			name = "muster",
			dur_ms = 1100,
			layers = {
				G.flat(
					"mu_hex",
					"HexMark",
					"low",
					0,
					900,
					22,
					HOT,
					4,
					25,
					{ count = 1, lifetime = 0.9, att_offset = { 0, -1.9, 0 } }
				),
				G.burst(
					"mu_panels",
					"Sparkle4",
					"full",
					0,
					700,
					14,
					6,
					16,
					{ UV, LILAC, VIOLET },
					{ size_start = 0.6 }
				),
				G.pop("mu_gear", "FLASH", "GearPair", "low", 0, 500, 4.2, HOT, 1.4, { att_offset = { 0, 1.8, 0 } }),
			},
		},
		{ -- [6] missiles (SPARKS + SMOKE-DUST + FLASH, 0.8 s): one missile per selected target trailing smoke
			name = "missiles",
			dur_ms = 800,
			layers = {
				em("mi_rockets", "SPARKS", "ArrowStreak", "low", 0, 500, 1.6, PLASMA, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.45,
					speed_range = { 9, 11 },
					accel = { 0, -30, 0 },
					spread = 5,
					emit_dir = "Bottom",
					orient = "VelocityParallel",
					att_offset = { 0, 6, 0 },
					neon = true,
				}),
				em("mi_trail", "SMOKE-DUST", "Smoke2", "full", 0, 600, 1.6, STEAM, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 0.5,
					speed = 1,
					spread = 20,
					emit_dir = "Top",
					att_offset = { 0, 4, 0 },
					neon = false,
				}),
				G.pop("mi_boom", "FLASH", "S01_FlamePuff", "low", 450, 350, 6, PLASMA, 1.5),
			},
		},
		{ -- [7] rampage 1 (CORE + GLOW + SPARKS, 0.5 s): ULTIMATE, the mech raises a fist (hammer sprite climbs, ember sparks)
			name = "rampage_fist",
			dur_ms = 500,
			layers = {
				em("rf_fist", "CORE", "M03_Hammer", "low", 0, 500, 7, HOT, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 3,
					speed = 9,
					emit_dir = "Top",
					att_offset = { 0, 1, 0 },
					neon = true,
				}),
				G.pop("rf_glow", "GLOW", "HardGlow", "full", 0, 450, 4.5, RAMP, 1.5, { alpha_keys = { { 0, 0.64 }, { 1, 1 } }, att_offset = { 0, 3, 0 } }),
				G.rise("rf_embers", "SPARKS", "Ember", "full", 0, 450, 0.5, PLASMA, 20, 8, 14, 0.4, { spread = 25 }),
				B.light("rf_reactor", "full", 80, 420, 12, 1.35, UV),
			},
		},
		{ -- [8] rampage 2 (RING + DECAL + SMOKE-DUST + SPARKS, 0.7 s): ULTIMATE, the slam, 20 studs of cracks and stun stars
			name = "rampage_slam",
			dur_ms = 700,
			layers = {
				G.flat("rs_ring", "Shockwave", "low", 0, 650, 12, RAMP, 3, 0, { count = 1, lifetime = 0.65, alpha_keys = { { 0, 0.36 }, { 0.42, 0.58 }, { 1, 1 } } }),
				B.decal("rs_cracks", "CK_CrackWeb", "low", 700, 13, 13, VIOLET),
				G.burst("rs_dust", "CurlSmoke2", "full", 0, 600, 14, 8, 18, DUST, { size_start = 2, neon = false }),
				G.burst(
					"rs_stars",
					"Star8",
					"full",
					100,
					600,
					10,
					4,
					10,
					PLASMA,
					{ size_start = 0.9, accel = { 0, 6, 0 } }
				),
			},
		},
		{ -- [9] rampage 3 (DECAL + FLASH + SPARKS, 0.7 s, with the slam): ULTIMATE finish, a red targeting mark stamps on the boss
			name = "rampage_mark",
			dur_ms = 700,
			layers = {
				B.decal("rm_mark", "C05_Reticle", "low", 700, 8, 8, RED),
				G.pop("rm_flash", "FLASH", "Flare", "low", 0, 300, 4, REDR, 1.5),
				G.burst("rm_chips", "Chip", "full", 0, 500, 8, 6, 14, REDR, { size_start = 0.8 }),
			},
		},
	},
	-- Merge: two gears snap together over the die, a spark ring.
	merge = K.sting(550, {
		G.pop("mg_gear", "FLASH", "GearPair", "low", 0, 450, 5, HOT, 1.5, { att_offset = { 0, 1.5, 0 } }),
		G.flat("mg_ring", "RingThick", "low", 0, 450, 8, RAMP, 2, 90, { att_offset = { 0, -1.9, 0 } }),
		G.burst("mg_sparks", "Sparkle4", "full", 0, 400, 8, 4, 10, { UV, LILAC, VIOLET }, { size_start = 0.5 }),
	}),
	-- Summon: a drop-in thud, dust ring and a radar blip.
	summon = K.sting(500, {
		G.burst(
			"sm_dust",
			"Dust",
			"low",
			0,
			450,
			12,
			4,
			10,
			DUST,
			{ size_start = 1.4, neon = false, att_offset = { 0, -1.8, 0 } }
		),
		G.flat("sm_ring", "Shockwave", "low", 0, 400, 9, RAMP, 1.5, 0, { att_offset = { 0, -1.9, 0 } }),
		em(
			"sm_blip",
			"FLASH",
			"RadarSweep",
			"full",
			0,
			400,
			5,
			HOT,
			"outCubic",
			"decay",
			{
				count = 1,
				lifetime = 0.4,
				size_start = 2,
				rot_speed = { 300, 300 },
				att_offset = { 0, 3.4, 0 },
				neon = true,
			}
		),
	}),
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(L05, {
	summon = { { "ring", "rise", 6, L05.palette.mid }, { "ring", "rise", 5, L05.palette.hot, 0, 0.16 } },
	merge = { { "frame", "lens", 6, L05.palette.mid }, { "gem", "rise", 1.7, L05.palette.hot } },
	flight = { { "gem", "skim", 1.3, L05.palette.hot } },
	hit = { { "rock", "scatter", 1, L05.palette.cool } },
	stomp = { { "rock", "scatter", 1, L05.palette.cool }, { "rock", "scatter", 1.3, L05.palette.mid, 180, 0.07 } },
	tremor = { { "ring", "flare", 7, L05.palette.mid }, { "rock", "scatter", 1.2, L05.palette.cool, 115 } },
	roar = { { "ring", "rise", 5, L05.palette.mid } },
	aftershock = { { "rock", "scatter", 1.4, L05.palette.cool } },
	muster = { { "ring", "rise", 6, L05.palette.hot }, { "ring", "rise", 6, L05.palette.mid, 0, 0.19 } },
	missiles = { { "spear", "fall", 0.75, L05.palette.mid, 30 }, { "spear", "fall", 0.78, L05.palette.hot, 150, 0.14 }, { "spear", "fall", 0.75, L05.palette.mid, 270, 0.27 } },
	rampage_fist = { { "die", "fall", 3, L05.palette.mid }, { "frame", "flare", 6, L05.palette.hot, 0, 0.4 } },
	rampage_slam = { { "helix", "coil", 7, L05.palette.mid }, { "rock", "scatter", 1.6, L05.palette.cool, 240 } },
	rampage_mark = { { "ring", "lens", 5, L05.palette.mid } },
})

return L05
