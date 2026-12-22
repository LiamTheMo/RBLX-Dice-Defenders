--!strict
-- L07 Sealcube (Legendary, World 4), schema 2, LEG_B identity pass (brief: docs/DICE_IDENTITY_VFX.md L07, build: docs/DICE_IDENTITY_VFX_BUILD_LEG_B.md).
-- Look only: the server owns every number. Signature idle "caged cube": a wire cube 1.6x the die (the one steady element) turns slowly
-- round it, paper seal tags drift on it, crystal glints flicker on the edges, a blue glow sits inside. Legendary: <= 3 roles per beat
-- (4 on the realm ultimate), <= 6 layers, idle live <= 20. Kit shapes copied structurally: Tech Sphere (hex wire), ForceField-01 (wire
-- sphere). The old Chrono / rift beats are gone with the old moveset (src/shared/Movesets/Legendary.luau L07).
-- Beat table (ability index): [1] seal (tgt, boss spawn) [2] lattice (tgt, every 8th hit) [3] panic (each enemy, life lost)
-- [4] realm_drop (centre, Tap beat 1) [5] realm_close (centre, Tap beat 2).
local K = require(script.Parent.Parent.LegBBuild)
local G, em, B = K.G, K.em, K.B

local L07 = {}

local BLUE, ICE, DEEP, RED = "#3A8CFF", "#7DB8FF", "#2E63D2", "#FF4A5A"
local RAMP = { "#E8F4FF", ICE, BLUE }
local COOL = { ICE, BLUE, DEEP }
local REDR = { "#FFD0D6", RED, "#7A1020" }
local PAPER = { "#FFFBE8", "#E6DFC0", "#8A8466" }

L07.schema = 2
L07.muzzleOffset = { 0, 1.6, -2.08 }
L07.id = "L07"
L07.name = "Sealcube"
L07.palette = { hot = "#E8F4FF", mid = BLUE, cool = DEEP }
L07.moveBeats = {
	seal = { 1 },
	lattice = { 2 },
	panic = { 3 },
	realm = { 4, 5 },
}

local function hit(sfx: string, k: number, chips: number, level: number)
	return K.hit("l07", {
		flash = "CK_OathSeal",
		chip = "CrystalShard",
		ring = "TickRing",
		hot = RAMP,
		ramp = COOL,
		heavy = function(s, _kk)
			return G.burst("l07_hit_tags" .. s, "SealTag", "full", 0, 400, 5, 3, 8, PAPER, { size_start = 1.2 })
		end,
		boss = function(s, kk)
			return G.pop("l07_hit_lock" .. s, "FLASH", "CK_Lock", "full", 0, 400, 4 * kk, RAMP, 1.5)
		end,
	}, sfx, k, chips, level)
end

L07.beats = {
	-- Wire cube turning round the die (steady CORE, 12 s a turn), drifting seal tags, edge glints, inner glow. Live ~11 (cap 20).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			K.steady("idle_cage", "CORE", "CubeWire", "low", 6.5, RAMP, 30, { 0, 0.4, 0 }, 0.35),
			K.stream(
				"idle_tags",
				"SPARKS",
				"SealTag",
				"low",
				1.1,
				PAPER,
				2,
				2,
				1.45,
				180,
				{ 0, 1.55, 0 },
				{ rot_speed = { -30, 30 } }
			),
			K.stream("idle_glint", "SPARKS", "CrystalShard", "full", 0.5, RAMP, 2.5, 2, 0.5, 180, { 0, 0.4, 0 }),
			K.steady("idle_glow", "GLOW", "SoftGlow", "full", 4.5, COOL, 0, { 0, 0.4, 0 }, 0.6),
		},
	},
	fire = K.fire("l07", RAMP, COOL, "CK_Lock", "CrystalShard", L07.muzzleOffset),
	flight = K.flight("l07", "SealTag", "W2Streak", COOL, { "#7DB8FF", "#3A8CFF", "#2E63D2" }),
	hit = { normal = hit("", 1, 8, 1), heavy = hit("_heavy", 1.25, 10, 2), boss = hit("_boss", 1.7, 12, 3) },
	ability = {
		{ -- [1] seal (CORE + SPARKS + GLOW, 0.8 s): a wire cube closes on the enemy, tags stamp, frost light
			name = "seal",
			dur_ms = 800,
			layers = {
				em("se_cube", "CORE", "CubeWire", "low", 0, 700, 8, RAMP, "easeOut", "decay", {
					count = 1,
					lifetime = 0.7,
					size_start = 10,
					size_keys = { { 0, 10 }, { 0.5, 5.5 }, { 1, 5 } },
					neon = true,
				}),
				G.burst("se_tags", "SealTag", "low", 350, 450, 6, 3, 8, PAPER, { size_start = 1.3 }),
				G.pop("se_glow", "GLOW", "CK_RuneSeal", "full", 300, 500, 7, COOL, 2),
			},
		},
		{ -- [2] lattice (DECAL + SPARKS + FLASH, 0.9 s): a flat grid of light snaps onto the target
			name = "lattice",
			dur_ms = 900,
			layers = {
				B.decal("la_grid", "GridLattice", "low", 900, 8, 8, BLUE),
				G.burst("la_shards", "CrystalShard", "low", 0, 450, 8, 4, 10, RAMP, { size_start = 0.8 }),
				G.pop("la_flash", "FLASH", "Star4", "full", 0, 250, 3.2, RAMP, 1),
			},
		},
		{ -- [3] panic (CORE + FLASH + SPARKS, 0.7 s): a small cube shell on every enemy, a red lock flash
			name = "panic",
			dur_ms = 700,
			layers = {
				em(
					"pn_shell",
					"CORE",
					"CubeWire",
					"low",
					0,
					600,
					4,
					REDR,
					"easeOut",
					"decay",
					{ count = 1, lifetime = 0.6, size_start = 6, neon = true }
				),
				G.pop("pn_lock", "FLASH", "CK_Lock", "low", 0, 350, 3, REDR, 1),
				G.burst("pn_chips", "Spike", "full", 0, 400, 6, 4, 10, REDR, { size_start = 0.7 }),
			},
		},
		{ -- [4] realm 1 (CORE + RING + SPARKS + GLOW, 0.7 s): ULTIMATE, a huge wire cube drops over the lane, a grid on the floor, tags fall
			name = "realm_drop",
			dur_ms = 700,
			layers = {
				em("rd_cube", "CORE", "CubeWire", "low", 0, 650, 13, COOL, "linearOut", "decay", {
					count = 1,
					lifetime = 0.65,
					size_start = 14,
					size_keys = { { 0, 14 }, { 1, 11 } },
					neon = true,
					att_offset = { 0, 3, 0 },
				}),
				G.flat("rd_grid", "GridLattice", "low", 100, 600, 12, COOL, 7, 0, { count = 1, lifetime = 0.6 }),
				em("rd_tags", "SPARKS", "SealTag", "full", 0, 650, 1.4, PAPER, "linearOut", "linearOut", {
					rate = 30,
					lifetime = 0.6,
					speed_range = { 6, 14 },
					accel = { 0, -24, 0 },
					spread = 180,
					emit_dir = "Top",
					att_offset = { 0, 6, 0 },
					neon = true,
				}),
				G.pop("rd_glow", "GLOW", "SoftGlow", "full", 0, 600, 14, COOL, 6, { att_offset = { 0, 2, 0 } }),
			},
		},
		{ -- [5] realm 2 (CORE + SPARKS + FLASH + RING, 0.7 s): ULTIMATE, the cube contracts and locks, shards pull in, a timer glyph spins
			name = "realm_close",
			dur_ms = 700,
			layers = {
				em("rc_cube", "CORE", "CubeWire", "low", 0, 650, 8, RAMP, "linearOut", "decay", {
					count = 1,
					lifetime = 0.65,
					size_start = 11,
					size_keys = { { 0, 11 }, { 0.6, 9 }, { 1, 8 } },
					neon = true,
					att_offset = { 0, 2, 0 },
				}),
				G.pull(
					"rc_pull",
					"SPARKS",
					"CrystalShard",
					"full",
					0,
					600,
					1.0,
					RAMP,
					18,
					9,
					14,
					{ att_offset = { 0, 2, 0 } }
				),
				G.pop("rc_flash", "FLASH", "Star12", "full", 400, 300, 6.5, COOL, 2, { att_offset = { 0, 2, 0 } }),
				G.flat("rc_clock", "TickRing", "low", 150, 550, 10, COOL, 4, 200, { count = 1, lifetime = 0.55 }),
			},
		},
	},
	-- Merge: the cube spins faster for a moment and clicks.
	merge = K.sting(600, {
		em(
			"mg_spin",
			"CORE",
			"CubeWire",
			"low",
			0,
			550,
			7,
			RAMP,
			"outCubic",
			"decay",
			{
				count = 1,
				lifetime = 0.55,
				size_start = 6,
				rot_speed = { 500, 500 },
				neon = true,
				att_offset = { 0, 0.4, 0 },
			}
		),
		G.pop("mg_click", "FLASH", "Star4", "low", 400, 200, 3, RAMP, 1),
		G.burst("mg_tags", "SealTag", "full", 0, 450, 4, 3, 8, PAPER, { size_start = 1.0 }),
	}),
	-- Summon: the faces slam into place.
	summon = K.sting(500, {
		em(
			"sm_cube",
			"CORE",
			"CubeWire",
			"low",
			0,
			450,
			6.5,
			RAMP,
			"easeOut",
			"decay",
			{
				count = 1,
				lifetime = 0.45,
				size_start = 14,
				size_keys = { { 0, 14 }, { 0.4, 6.5 }, { 1, 6.5 } },
				neon = true,
				att_offset = { 0, 0.4, 0 },
			}
		),
		G.flat("sm_ring", "RingThick", "low", 150, 350, 7, COOL, 2, 0, { att_offset = { 0, -1.9, 0 } }),
		G.burst("sm_shards", "CrystalShard", "full", 150, 350, 8, 3, 8, RAMP, { size_start = 0.6 }),
	}),
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(L07, {
	summon = { { "frame", "rise", 5, L07.palette.hot } },
	merge = { { "frame", "lens", 6, L07.palette.mid } },
	flight = { { "frame", "skim", 1.6, L07.palette.hot } },
	hit = { { "frame", "flare", 4, L07.palette.mid } },
	seal = { { "frame", "lens", 5, L07.palette.mid } },
	lattice = { { "chain", "orbit", 1.5, L07.palette.hot }, { "chain", "orbit", 1.5, "#FF4A5A", 180 } },
	realm_drop = { { "frame", "fall", 6, L07.palette.mid } },
	realm_close = { { "frame", "rise", 6, L07.palette.hot }, { "frame", "rise", 5, L07.palette.mid, 45, 0.15 } },
})

return L07
