--!strict
-- L06 Phantom (Legendary, World 3), schema 2, LEG_B identity pass (brief: docs/DICE_IDENTITY_VFX.md L06, build: docs/DICE_IDENTITY_VFX_BUILD_LEG_B.md).
-- Look only: the server owns every number. Signature idle "the slipping double": a translucent ghost cube (the one steady element) hangs
-- beside the die, a thread of motes runs die -> ghost, soul wisps rise off the ghost, a pale glow breathes under the die. Legendary: <= 3
-- roles per beat (4 on the outofbody ultimate), <= 6 layers, idle live <= 20. Kit shapes copied structurally: Astral Copy (disc + shards:
-- the ghost body), Sasuke aura (wisps). Moveset: src/shared/Movesets/Legendary.luau L06.
-- Beat table (ability index): [1] echo (tgt) [2] slip (die, 6 s) [3] strike (tgt) [4] pact (die, wave) [5] twin (tgt, Evo 1)
-- [6] outofbody_hollow (die, Tap beat 1) [7] outofbody_orbit (die, Tap beat 2).
local K = require(script.Parent.Parent.LegBBuild)
local G, em = K.G, K.em

local L06 = {}

local PALE, MINT, DEEP = "#8CFFD8", "#40FFC0", "#12765E"
local RAMP = { "#F1FFCD", PALE, MINT }
local COOL = { PALE, MINT, DEEP }
local DARK = { "#16324D", "#0A1A2A", "#0A1A2A" }
local GHOSTOFF = { 2.1, 1.65, 1.45 } -- the ghost hangs beside the die

L06.schema = 2
L06.muzzleOffset = { 0, 1.6, -2.08 }
L06.id = "L06"
L06.name = "Phantom"
L06.palette = { hot = "#F1FFCD", mid = MINT, cool = DEEP }
L06.moveBeats = {
	echo = { 1 },
	slip = { 2 },
	strike = { 3 },
	pact = { 4 },
	twin = { 5 },
	outofbody = { 6, 7 },
}

local function hit(sfx: string, k: number, chips: number, level: number)
	return K.hit("l06", {
		flash = "E02_MirrorDiamond2",
		chip = "CrystalShard",
		ring = "RingThin",
		hot = RAMP,
		ramp = COOL,
		heavy = function(s, _kk)
			return G.burst("l06_hit_wisps" .. s, "SoulWisp", "full", 0, 400, 6, 3, 8, RAMP, { size_start = 0.9 })
		end,
		boss = function(s, kk)
			return G.pop("l06_hit_ghost" .. s, "FLASH", "GhostCube", "full", 0, 400, 7 * kk, COOL, 2.5)
		end,
	}, sfx, k, chips, level)
end

L06.beats = {
	-- Ghost cube beside the die (steady CORE), thread of motes die -> ghost, wisps off the ghost, glow breath. Live ~12 (cap 20).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			K.steady("idle_ghost", "CORE", "GhostCube", "low", 5.2, RAMP, 0, GHOSTOFF, 0.5),
			K.stream(
				"idle_thread",
				"SPARKS",
				"ManaMote",
				"full",
				0.4,
				{ PALE, "#C0E83A", PALE },
				5,
				0.6,
				3.2,
				4,
				{ 0.5, 0.6, 0 },
				{ emit_dir = "Right" }
			),
			K.stream("idle_wisps", "SPARKS", "SoulWisp", "low", 0.9, RAMP, 4, 2, 1.4, 38, GHOSTOFF, { rot_speed = { -45, 45 } }),
			K.steady("idle_glow", "GLOW", "SoftGlow", "full", 5, COOL, 0, { 0, 0.4, 0 }, 0.6),
		},
	},
	fire = K.fire("l06", RAMP, COOL, "GhostCube", "SoulWisp", L06.muzzleOffset),
	flight = K.flight("l06", "SoulWisp", "Wisp2", COOL, { "#8CFFD8", "#40FFC0", "#12765E" }),
	hit = { normal = hit("", 1, 8, 1), heavy = hit("_heavy", 1.25, 10, 2), boss = hit("_boss", 1.7, 12, 3) },
	ability = {
		{ -- [1] echo (CORE + SPARKS + FLASH, 0.6 s): the ghost mirrors the hit, a pale copy flicks 0.15 s later
			name = "echo",
			dur_ms = 600,
			layers = {
				em(
					"ec_ghost",
					"CORE",
					"GhostCube",
					"low",
					150,
					400,
					4.5,
					RAMP,
					"outCubic",
					"decay",
					{ count = 1, lifetime = 0.4, size_start = 2, neon = true }
				),
				G.burst("ec_wisps", "SoulWisp", "low", 150, 400, 6, 3, 8, COOL, { size_start = 0.8 }),
				G.pop("ec_flash", "FLASH", "Star4", "full", 150, 200, 2.6, RAMP, 1),
			},
		},
		{ -- [2] slip (CORE + SPARKS + FLASH, 0.9 s): the ghost darts out, speed chevrons, snaps back
			name = "slip",
			dur_ms = 900,
			layers = {
				em("sl_out", "CORE", "GhostCube", "low", 0, 350, 4, RAMP, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.35,
					speed = 26,
					emit_dir = "Front",
					att_offset = GHOSTOFF,
					neon = true,
				}),
				em("sl_back", "CORE", "GhostCube", "low", 400, 350, 4, COOL, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.35,
					speed = 20,
					emit_dir = "Back",
					att_offset = { 2.4, 0.6, -6 },
					neon = true,
				}),
				G.burst(
					"sl_chev",
					"SpeedChevron",
					"full",
					0,
					500,
					8,
					8,
					18,
					RAMP,
					{ emit_dir = "Front", spread = 25, orient = "VelocityParallel", att_offset = { 0, 0.6, 0 } }
				),
				G.pop("sl_flare", "FLASH", "SoftGlow", "full", 0, 400, 6, RAMP, 2),
			},
		},
		{ -- [3] strike (CORE + SPARKS + FLASH, 0.6 s): the ghost teleports onto the enemy and cuts it with a pale slash
			name = "strike",
			dur_ms = 600,
			layers = {
				em(
					"sk_ghost",
					"CORE",
					"GhostCube",
					"low",
					0,
					300,
					5,
					COOL,
					"easeOut",
					"decay",
					{ count = 1, lifetime = 0.3, size_start = 7, neon = true }
				),
				em(
					"sk_slash",
					"CORE",
					"CK_SlashSheet",
					"low",
					100,
					350,
					9,
					RAMP,
					"outCubic",
					"decay",
					{ count = 1, lifetime = 0.35, size_start = 3, rot = { -35, -35 }, neon = true }
				),
				G.burst("sk_stars", "Star4", "full", 100, 400, 8, 6, 14, RAMP, { size_start = 0.7 }),
			},
		},
		{ -- [4] pact (RING + GLOW + SPARKS, 1.0 s): the thread pulses, a soft blue rim lights the die
			name = "pact",
			dur_ms = 1000,
			layers = {
				G.flat(
					"pa_ring",
					"RingThin",
					"low",
					0,
					900,
					12,
					COOL,
					3,
					0,
					{ count = 1, lifetime = 0.9, att_offset = { 0, -1.9, 0 } }
				),
				G.pop("pa_rim", "GLOW", "SoftGlow", "low", 0, 800, 6, COOL, 2, { att_offset = { 0, 0.4, 0 } }),
				G.rise("pa_motes", "SPARKS", "ManaMote", "full", 0, 800, 0.5, RAMP, 14, 2, 4, 0.8, { spread = 40 }),
			},
		},
		{ -- [5] twin (SPARKS + FLASH + SMOKE-DUST, 0.6 s): the ghost fires a second pale bolt at the strongest enemy
			name = "twin",
			dur_ms = 600,
			layers = {
				em("tw_bolt", "SPARKS", "Bolt", "low", 0, 300, 3, RAMP, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.3,
					speed_range = { 14, 22 },
					accel = { 0, -50, 0 },
					emit_dir = "Top",
					spread = 10,
					orient = "VelocityParallel",
					att_offset = { 0, 6, 0 },
					neon = true,
				}),
				G.pop("tw_flash", "FLASH", "Star8", "low", 200, 250, 4, RAMP, 1),
				G.burst("tw_wisps", "Wisp2", "full", 200, 400, 6, 3, 9, COOL, { size_start = 1, neon = false }),
			},
		},
		{ -- [6] outofbody 1 (GLOW + SPARKS, 0.4 s): ULTIMATE, the die goes dark and hollow, wisps pour in
			name = "outofbody_hollow",
			dur_ms = 400,
			layers = {
				em(
					"oh_dark",
					"GLOW",
					"SoftGlow",
					"low",
					0,
					350,
					6,
					DARK,
					"easeOut",
					"linearOut",
					{ count = 1, lifetime = 0.35, size_start = 3, neon = false, att_offset = { 0, 0.4, 0 } }
				),
				G.pull(
					"oh_pull",
					"SPARKS",
					"SoulWisp",
					"full",
					0,
					350,
					0.9,
					RAMP,
					12,
					8,
					12,
					{ att_offset = { 0, 0.4, 0 } }
				),
			},
		},
		{ -- [7] outofbody 2 (CORE + RING + SPARKS + GLOW, 0.85 s): ULTIMATE, the bright ghost circles the die at speed, lightning arcs
			name = "outofbody_orbit",
			dur_ms = 850,
			layers = {
				em(
					"ob_ghost",
					"CORE",
					"GhostCube",
					"low",
					0,
					800,
					5.4,
					COOL,
					"easeOut",
					"decay",
					{ count = 1, lifetime = 0.8, size_start = 3, rot_speed = { 350, 350 }, neon = false }
				),
				G.flat(
					"ob_spiral",
					"W1WindRing",
					"low",
					0,
					800,
					8.2,
					COOL,
					4.2,
					360,
					{ count = 1, lifetime = 0.8, alpha_keys = { { 0, 0.52 }, { 0.6, 0.72 }, { 1, 1 } }, att_offset = { 0, 0, 0 } }
				),
				G.burst(
					"ob_arcs",
					"E14_Bolt2",
					"full",
					100,
					600,
					10,
					5,
					12,
					RAMP,
					{ size_start = 1.4, att_offset = { 0, 0.6, 0 } }
				),
				G.pop("ob_glow", "GLOW", "SoftGlow", "full", 0, 800, 4.2, { MINT, DEEP, DEEP }, 1.5, { alpha_keys = { { 0, 0.75 }, { 1, 1 } } }),
			},
		},
	},
	-- Merge: ghost and die overlap, flash, split again.
	merge = K.sting(550, {
		em(
			"mg_ghost",
			"CORE",
			"GhostCube",
			"low",
			0,
			500,
			5,
			RAMP,
			"outCubic",
			"decay",
			{ count = 1, lifetime = 0.5, size_start = 3, neon = true, att_offset = { 1.5, 0.4, 0 } }
		),
		G.pop("mg_flash", "FLASH", "Star12", "low", 150, 300, 5, RAMP, 1.5),
		G.burst(
			"mg_wisps",
			"SoulWisp",
			"full",
			0,
			450,
			8,
			3,
			9,
			COOL,
			{ size_start = 0.9, att_offset = { 0, 0.8, 0 } }
		),
	}),
	-- Summon: the ghost steps out of the die.
	summon = K.sting(500, {
		em(
			"sm_step",
			"CORE",
			"GhostCube",
			"low",
			0,
			450,
			4.5,
			RAMP,
			"linearOut",
			"decay",
			{ count = 1, lifetime = 0.45, size_start = 3.5, speed = 5, emit_dir = "Right", neon = true }
		),
		G.pop("sm_glow", "GLOW", "SoftGlow", "low", 0, 400, 5, COOL, 1.5),
		G.rise("sm_motes", "SPARKS", "ManaMote", "full", 0, 400, 0.5, RAMP, 12, 2, 5, 0.6, { spread = 60 }),
	}),
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(L06, {
	summon = { { "die", "orbit", 2, L06.palette.mid }, { "streak", "sweep", 5, L06.palette.hot } },
	merge = { { "die", "pull", 2.4, L06.palette.mid }, { "orb", "pull", 1, L06.palette.hot, 180 } },
	flight = { { "orb", "skim", 0.95, L06.palette.mid } },
	hit = { { "streak", "sweep", 4, L06.palette.hot } },
	echo = { { "die", "orbit", 2.1, L06.palette.mid } },
	slip = { { "streak", "dash", 5, L06.palette.mid, 90 }, { "die", "dash", 1.9, L06.palette.hot, 90, 0.11 } },
	strike = { { "streak", "sweep", 5, L06.palette.mid } },
	pact = { { "orb", "rise", 1.4, L06.palette.hot }, { "helix", "coil", 4.4, L06.palette.mid } },
	twin = { { "die", "orbit", 2, L06.palette.mid }, { "die", "orbit", 2, L06.palette.hot, 180 } },
	outofbody_hollow = { { "die", "rise", 2.5, L06.palette.mid } },
	outofbody_orbit = { { "die", "orbit", 1.65, "#22B18C" }, { "die", "orbit", 1.65, "#52D7BF", 180 } },
})

return L06
