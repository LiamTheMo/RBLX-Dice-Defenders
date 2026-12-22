--!strict
-- L01 Carapax (Legendary, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/L01_Carapax/BRIEF.md).
-- The gold seams of the rear shell collect devour motes. Shots leave from its upper edge.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md): KingAnt_Tornado01 / Wind01Beams (wing ribbon streaks: fl_tail,
-- wingslash, apex), KingAnt_BloodPunch01 (crater recoloured gold-black: hit, dive), KingAnt HealAoe (plus + ring: molt).
-- REAL moveset (src/shared/Movesets/Legendary.luau, docs/DICE_MOVESETS_W1_NEW.md 5.4): dive (every 5th attack), gorge, gorgebrute (kills
-- fill devour), molt (life back), brood (wave start, free die), feast (extra damage per devour), wingslash (every 3rd hit),
-- capstone brood2 and apex (Tap). The brief's pip 3 / 5 / 7 beats are mapped onto them.
-- Beat table (ability index = order below): [1] dive 600 ms (at the target), [2] gorge 500 ms (on the die), [3] gorgebrute 700 ms
-- (on the die), [4] molt 400 ms (on the die), [5] brood 800 ms (on the die), [6] brood_drop 500 ms (at each empty cell that gets a
-- free die), [7] wingslash 500 ms (behind the target), [8] apex 600 ms (at the front enemy), [9] apex_burst 500 ms (on the die),
-- [10] apex_aura loop 2000 ms (on the die while the empower lasts: play it, cancel it with the status).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local em = B.em

local L01 = {}

local GOLD, CRIM, DEEP, HOT, CHAR = "#F6C344", "#7C2836", "#431715", "#FFE9A6", "#333034"
local RAMP = { HOT, GOLD, CRIM }
local DARK = { GOLD, CRIM, DEEP }
local HOTS = { HOT, GOLD, GOLD }
local WINGS = { 0, 2.55, 1.87 } -- crown of the rear shell
local SEAM = { 0, 0.44, 2.24 } -- luminous centre of the split carapace
L01.muzzleOffset = WINGS

-- Impact: a gold-black crater, eight chips, a short crack. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number, tier: number)
	local b = H.hit("l01", sfx, k, chips, {
		chip = "Chip",
		hot = HOTS,
		ramp = DARK,
		third = function(s, kk)
			return em("hit_ring" .. s, "RING", "Shockwave", "low", 0, 400, 4 * kk, DARK, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.4,
				size_start = 1.0 * kk,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			})
		end,
	})
	table.insert(b.layers, B.decal("hit_crack" .. sfx, "Crack", "low", 400, 2.4 * k, 2.4 * k, GOLD))
	if tier >= 2 then -- heavy: a carapace scale ring spreads under the crater
		table.insert(
			b.layers,
			G.flat(
				"hit_scales" .. sfx,
				"ShellScales",
				"full",
				0,
				400,
				5 * k,
				RAMP,
				1.2,
				60,
				{ count = 1, lifetime = 0.4 }
			)
		)
	end
	if tier >= 3 then -- boss: and gold sparkles flicker up out of it
		table.insert(b.layers, G.burst("hit_glints" .. sfx, "Sparkle4", "full", 0, 400, 8, 6, 14, HOTS, { drag = 3 }))
	end
	return b
end

-- Devour orb flying into the die from a short way off (3 = bigger, brighter on a Brute / Boss kill).
local function gorge(name: string, dur: number, orbs: number, size: number)
	return {
		name = name,
		dur_ms = dur,
		layers = {
			em(name .. "_orb", "CORE", "DevourOrb", "low", 0, 400, size, HOTS, "linearOut", "linearOut", {
				count = orbs,
				lifetime = 0.4,
				speed_range = { 8, 10 },
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = SEAM,
				neon = true,
			}),
			em(name .. "_trail", "TRAIL", "ThinStreak", "full", 0, 400, 1.2, DARK, "linearOut", "linearOut", {
				count = orbs * 2,
				lifetime = 0.3,
				speed_range = { 8, 10 },
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				orient = "VelocityParallel",
				squash = -0.6,
				att_offset = SEAM,
				neon = true,
			}),
			em(name .. "_light", "GLOW", "SoftGlow", "low", dur - 320, 300, 1.4, HOTS, "easeOut", "decay", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.5,
				att_offset = SEAM,
				neon = true,
			}),
		},
	}
end

L01.schema = 2
L01.id = "L01"
L01.name = "Carapax"
L01.palette = { hot = HOT, mid = GOLD, cool = CRIM }
L01.moveBeats = {
	dive = { 1 },
	gorge = { 2 },
	gorgebrute = { 3 },
	molt = { 4 },
	brood = { 5, 6 },
	brood2 = { 5, 6 },
	wingslash = { 7 },
	feast = { 12 },
	apex = { 8, 9, 10, 11 },
}
L01.beats = {
	-- IDLE "devour funnel" (LEG_A, docs/DICE_IDENTITY_VFX.md): a gold mandible crown hovers above and in front of the die (one steady
	-- element), gold orbs spiral inward from a short way out into the die, scale glints on the rear shingle seam, a gold halo behind.
	-- 3 roles (CORE / SPARKS / GLOW), 5 emitters, live ~13 (cap 20); Low keeps the jaws and the funnel.
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_jaws", "CORE", "MandibleCrescent", "low", 0, 2000, 4.35, HOTS, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				att_offset = { 0, 2.9, -0.45 },
				rot_speed = { 17, 17 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_funnel", "SPARKS", "DevourOrb", "low", 0, 2000, 0.7, HOTS, "linearOut", "linearOut", {
				rate = 5,
				lifetime = 1.2,
				speed_range = { 2, 3 },
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = SEAM,
				neon = true,
				hold = true,
			}),
			em("idle_seam", "GLOW", "ShellScales", "full", 0, 2000, 2.6, RAMP, "linearOut", "pulse", {
				rate = 1,
				lifetime = 2,
				att_offset = SEAM,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_halo", "GLOW", "SoftGlow", "full", 0, 2000, 5, DARK, "easeOut", "linearOut", {
				rate = 0.5,
				lifetime = 2,
				att_offset = { 0, 0.4, 0.8 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.35 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_dust", "SPARKS", "Sparkle4", "full", 0, 2000, 0.6, HOTS, "linearOut", "linearOut", {
				rate = 2,
				lifetime = 2,
				speed = 0.9,
				spread = 40,
				emit_dir = "Top",
				att_offset = WINGS,
				neon = true,
				hold = true,
			}),
		},
	},
	-- A mandible snaps at the crown of the shell, scattering scales.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "MandibleCrescent", "low", 0, 150, 2.4, HOTS, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 1.0,
				att_offset = WINGS,
				neon = true,
			}),
			em("fire_sparks", "SPARKS", "ShellScales", "full", 0, 250, 0.35, RAMP, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				speed = 4,
				spread = 180,
				att_offset = WINGS,
				neon = true,
			}),
		},
	},
	-- Gold-black comet: bright head, wing-ribbon tail, crimson embers; every layer rides the comet, aimed Front, tail offset
	-- behind the head (memory vfx-trail-orientation-rule). The arc up and the dive are the projectile's path.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "DevourOrb", "low", 0, 400, 2.1, { HOT, GOLD, CRIM }, "snap", "linearOut", {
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
			B.flightRibbon("l01", { GOLD, CRIM }, 0.6),
			em("fl_tail", "TRAIL", "WingRibbon", "full", 0, 400, 2.1, DARK, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.8,
				squash = -0.4,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 1.9 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_embers", "SPARKS", "Ember", "full", 0, 400, 0.3, { GOLD, CRIM, CHAR }, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = false,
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
		{ -- [1] dive (CORE + SMOKE-DUST + SPARKS, 0.6 s): descending spear and streaks, black disc and gold chips (pip 1)
			name = "dive",
			dur_ms = 600,
			layers = {
				em(
					"dv_fall",
					"CORE",
					"ThinStreak",
					"low",
					0,
					250,
					1.8,
					{ HOT, GOLD, CRIM },
					"linearOut",
					"linearOut",
					{
						rate = 40,
						lifetime = 0.25,
						speed_range = { 30, 44 },
						spread = 6,
						orient = "VelocityParallel",
						emit_dir = "Bottom",
						squash = -0.6,
						att_offset = { 0, 6, 0 },
						neon = true,
					}
				),
				G.flat("dv_disc", "Smoke2", "low", 150, 450, 7, { CHAR, DEEP, "#1B1517" }, 1, 0, {
					count = 2,
					role = "SMOKE-DUST",
					lifetime = 0.45,
					neon = false,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
				G.burst(
					"dv_chips",
					"Chip",
					"full",
					150,
					400,
					10,
					10,
					22,
					{ GOLD, CRIM, CHAR },
					{ neon = false, drag = 5, accel = { 0, -20, 0 } }
				),
			},
		},
		gorge("gorge", 500, 2, 1.3), -- [2] gorge (pip 3): two orbs pulled onto the die seam
		{ -- [3] gorgebrute (RING + CORE + TRAIL, 0.7 s): kit Mana charge, a scale ring shrinks onto the die while three big orbs are devoured (pip 3, bigger kill)
			name = "gorgebrute",
			dur_ms = 700,
			layers = {
				G.flat("gb_scales", "ShellScales", "low", 0, 550, 1.4, { GOLD, CRIM, DEEP }, 7, -60, {
					count = 1,
					lifetime = 0.55,
					att_offset = { 0, -1.8, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.6, 0.3 }, { 1, 1 } },
				}),
				G.pull(
					"gb_orb",
					"CORE",
					"DevourOrb",
					"low",
					0,
					500,
					2.0,
					HOTS,
					3,
					8,
					10,
					{ lifetime = 0.5, att_offset = SEAM }
				),
				G.pull("gb_trail", "TRAIL", "ThinStreak", "full", 0, 450, 1.4, DARK, 6, 8, 10, {
					lifetime = 0.35,
					orient = "VelocityParallel",
					squash = -0.6,
					att_offset = SEAM,
				}),
			},
		},
		{ -- [4] molt (RING + CORE + SPARKS, 0.5 s): kit Heal aoe, the old shell sheds as an expanding scale ring and a gold plus stream rises (pip 3)
			name = "molt",
			dur_ms = 500,
			layers = {
				G.flat("mo_shell", "ShellScales", "low", 0, 450, 7, { HOT, GOLD, CRIM }, 1.5, 70, {
					count = 1,
					lifetime = 0.45,
					att_offset = { 0, -1.8, 0 },
				}),
				G.rise("mo_rise", "CORE", "KA_Plus", "low", 0, 400, 0.9, { "#CFF7A8", GOLD, HOT }, 22, 3, 6, 0.5, {
					spread = 25,
					att_offset = { 0, 0.5, 0 },
				}),
				em("mo_needles", "SPARKS", "ThinStreak", "full", 0, 400, 1.2, HOTS, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 0.4,
					speed_range = { 5, 9 },
					spread = 15,
					orient = "VelocityParallel",
					emit_dir = "Top",
					squash = -0.5,
					neon = true,
				}),
			},
		},
		{ -- [5] brood (RING + CORE + FLASH, 0.8 s): kit Summoning, a spiked gear disc turns up under the die, two orbs lift off, the wings flare (pip 5)
			name = "brood",
			dur_ms = 800,
			layers = {
				G.flat("bd_gear", "MO_SpikeRing", "low", 0, 750, 7, { GOLD, CRIM, DEEP }, 1.5, 70, {
					count = 1,
					lifetime = 0.75,
					att_offset = { 0, -1.9, 0 },
					alpha_keys = { { 0, 1 }, { 0.25, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
				}),
				G.rise("bd_orbs", "CORE", "DevourOrb", "low", 100, 500, 1.4, HOTS, 6, 4, 7, 0.5, {
					spread = 20,
					att_offset = { 0, 1.2, 0 },
				}),
				G.pop("bd_wings", "FLASH", "SoftGlow", "low", 0, 250, 3.2, HOTS, 1.0, { att_offset = WINGS }),
			},
		},
		{ -- [6] brood_drop (SPARKS + RING + FLASH, 0.5 s): an orb falls onto the empty cell and lands in a small ring
			name = "brood_drop",
			dur_ms = 500,
			layers = {
				em("bd_orb", "SPARKS", "DevourOrb", "low", 0, 350, 1.0, HOTS, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.35,
					speed = 0,
					accel = { 0, -30, 0 },
					att_offset = { 0, 6, 0 },
					neon = true,
				}),
				em("bd_ring", "RING", "RingThin", "low", 330, 170, 3, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.17,
					size_start = 1,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
				em("bd_flash", "FLASH", "SoftGlow", "low", 330, 150, 2.4, HOTS, "easeOut", "decay", {
					count = 1,
					lifetime = 0.15,
					size_start = 1.0,
					neon = true,
				}),
			},
		},
		{ -- [7] wingslash (TRAIL + FLASH + SPARKS, 0.5 s): kit Wind awakening, a pair of wing ribbons sweeps out left and right across two crescents (pip 5)
			name = "wingslash",
			dur_ms = 500,
			layers = {
				em("ws_left", "TRAIL", "WingRibbon", "low", 0, 300, 3.6, DARK, "linearOut", "linearOut", {
					rate = 14,
					lifetime = 0.3,
					speed = 26,
					spread = 4,
					squash = -0.4,
					emit_dir = "Left",
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("ws_right", "TRAIL", "WingRibbon", "low", 65, 235, 3.6, RAMP, "linearOut", "linearOut", {
					rate = 14,
					lifetime = 0.3,
					speed = 26,
					spread = 4,
					squash = -0.4,
					emit_dir = "Right",
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				G.pop("ws_cres", "FLASH", "CK_Crescent", "low", 70, 220, 5, HOTS, 1.5, { rot = { -30, 30 }, count = 2 }),
				G.burst("ws_chips", "Chip", "full", 0, 350, 6, 12, 22, DARK, { neon = false, drag = 5 }),
			},
		},
		{ -- [8] apex 7a (RING + SMOKE-DUST + TRAIL + SPARKS, 0.6 s): ULTIMATE, kit Darkness ball + Yami aura, the swarm eclipses the target: a beetle disc spins down, black spreads, streaks drop
			name = "apex",
			dur_ms = 600,
			layers = {
				em("ap_swarm", "RING", "SwarmDisc", "low", 0, 550, 15, { HOT, GOLD, DEEP }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.55,
					size_start = 5,
					orient = "VelocityPerpendicular",
					emit_dir = "Bottom",
					speed = 13,
					rot_speed = { 360, 360 },
					att_offset = { 0, 6, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.7, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				G.flat("ap_eclipse", "Smoke2", "full", 250, 350, 15, { CHAR, "#1B1517", "#0B090B" }, 1, 0, {
					count = 2,
					role = "SMOKE-DUST",
					lifetime = 0.35,
					neon = false,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				em(
					"ap_fall",
					"TRAIL",
					"ThinStreak",
					"low",
					0,
					400,
					2.2,
					{ HOT, GOLD, CRIM },
					"linearOut",
					"linearOut",
					{
						rate = 32,
						lifetime = 0.3,
						speed_range = { 36, 52 },
						spread = 12,
						orient = "VelocityParallel",
						emit_dir = "Bottom",
						squash = -0.6,
						att_offset = { 0, 6, 0 },
						neon = true,
					}
				),
				G.burst(
					"ap_chips",
					"Chip",
					"full",
					250,
					350,
					10,
					14,
					28,
					{ GOLD, CRIM, CHAR },
					{ neon = true, drag = 5 }
				),
			},
		},
		{ -- [9] apex 7b (FLASH + RING + SPARKS, 0.5 s): ULTIMATE, kit Silva orbs, the devour lights flicker out of the die over an outgoing scale ring
			name = "apex_burst",
			dur_ms = 500,
			layers = {
				em("ab_bolts", "FLASH", "Bolt", "low", 0, 300, 3.4, HOTS, "easeOut", "decay", {
					rate = 20,
					lifetime = 0.15,
					size_start = 2,
					spread = 100,
					att_offset = SEAM,
					alpha_keys = { { 0, 0.2 }, { 0.3, 0.8 }, { 0.5, 0.2 }, { 0.75, 0.9 }, { 1, 1 } },
					neon = true,
				}),
				G.flat("ab_scales", "ShellScales", "low", 0, 450, 9, { HOT, GOLD, CRIM }, 2, -90, {
					count = 1,
					lifetime = 0.45,
					att_offset = { 0, -1.8, 0 },
				}),
				G.burst("ab_sparks", "Sparkle4", "full", 0, 450, 14, 8, 18, HOTS, { att_offset = SEAM, drag = 3 }),
			},
		},
		{ -- [10] apex_aura loop (GLOW + RING + SPARKS, 2 s per cycle): a gold aura and a slow ring of beetles round the die while the empower lasts; the caller cancels it with the status
			name = "apex_aura",
			dur_ms = 2000,
			loop = true,
			layers = {
				em("aa_glow", "GLOW", "SoftGlow", "full", 0, 2000, 5, DARK, "easeOut", "linearOut", {
					rate = 0.8,
					lifetime = 2,
					size_start = 2.5,
					att_offset = { 0, 0.4, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
				em(
					"aa_swarm",
					"RING",
					"SwarmDisc",
					"low",
					0,
					2000,
					7,
					{ GOLD, CRIM, DEEP },
					"linearOut",
					"linearOut",
					{
						rate = 0.5,
						lifetime = 2,
						size_start = 7,
						rot_speed = { 70, 70 },
						orient = "VelocityPerpendicular",
						emit_dir = "Top",
						att_offset = { 0, -1.8, 0 },
						alpha_keys = { { 0, 1 }, { 0.3, 0.4 }, { 0.7, 0.4 }, { 1, 1 } },
						neon = true,
						hold = true,
					}
				),
				em("aa_dust", "SPARKS", "Sparkle4", "low", 0, 2000, 0.25, HOTS, "linearOut", "linearOut", {
					rate = 4,
					lifetime = 1,
					speed = 1.2,
					spread = 100,
					emit_dir = "Top",
					att_offset = { 0, 0.6, 0 },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [11] apex_impact (RING + DECAL + SPARKS + FLASH, 0.8 s): ULTIMATE finish, kit Impact, two shock rings and a flash burst off a gold-black crater under the eclipse
			name = "apex_impact",
			dur_ms = 800,
			layers = {
				G.flat(
					"ai_ring1",
					"Shockwave",
					"low",
					0,
					500,
					10,
					{ HOT, GOLD, CRIM },
					1.5,
					0,
					{ count = 1, lifetime = 0.5 }
				),
				G.flat("ai_ring2", "RingThick", "full", 120, 500, 8, DARK, 1.5, 0, { count = 1, lifetime = 0.5 }),
				B.decal("ai_crater", "Crack", "low", 700, 6.5, 6.5, GOLD),
				G.burst(
					"ai_chips",
					"Chip",
					"full",
					0,
					450,
					14,
					16,
					32,
					{ GOLD, CRIM, CHAR },
					{ neon = true, drag = 5 }
				),
				G.pop(
					"ai_flash",
					"FLASH",
					"Star12",
					"low",
					0,
					220,
					6,
					{ "#FFF1C2", HOT, GOLD },
					1.5,
					{ att_offset = { 0, 1, 0 } }
				),
			},
		},
		{ -- [12] The jaws close on the victim of the additional devour hit.
			name = "feast",
			dur_ms = 320,
			layers = {
				G.pop("feast_jaws", "CORE", "MandibleCrescent", "low", 0, 320, 1.3, RAMP, 3, {
					rot = { -10, 10 },
				}),
			},
		},
	},
	-- Summon: the shell cracks open and a gold pop. Merge: the shingles ripple outward and the jaws snap once.
	summon = {
		dur_ms = 450,
		layers = {
			em("l01_sum_pop", "FLASH", "Star4", "low", 0, 300, 4, HOTS, "easeOut", "decay", {
				count = 1,
				lifetime = 0.3,
				size_start = 1,
				neon = true,
			}),
			em(
				"l01_sum_chips",
				"SPARKS",
				"Chip",
				"full",
				0,
				400,
				0.4,
				{ GOLD, CRIM, CHAR },
				"linearOut",
				"linearOut",
				{
					count = 8,
					lifetime = 0.4,
					speed_range = { 4, 9 },
					spread = 180,
					accel = { 0, -16, 0 },
					neon = false,
				}
			),
		},
	},
	merge = {
		dur_ms = 450,
		layers = {
			G.flat("l01_merge_scales", "ShellScales", "low", 0, 450, 7, RAMP, 1.5, 50, {
				count = 1,
				lifetime = 0.45,
				att_offset = { 0, -1.8, 0 },
			}),
			em("l01_merge_snap", "CORE", "MandibleCrescent", "low", 150, 300, 5.5, HOTS, "snap", "decay", {
				count = 1,
				lifetime = 0.3,
				size_start = 9,
				att_offset = { 0, 2.55, -0.45 },
				neon = true,
			}),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(L01, {
	summon = { { "sickle", "crown", 5, L01.palette.mid }, { "sickle", "crown", 4, L01.palette.hot, 180 } },
	merge = { { "sickle", "pull", 3, L01.palette.hot }, { "sickle", "pull", 3, L01.palette.mid, 180 } },
	flight = { { "sickle", "skim", 1.8, L01.palette.hot } },
	hit = { { "segment", "sweep", 3.8, L01.palette.mid } },
	dive = { { "spear", "fall", 1, L01.palette.hot }, { "ring", "flare", 7, L01.palette.mid, 0, 0.34 } },
	gorge = { { "orb", "pull", 1.4, L01.palette.hot }, { "orb", "pull", 1.2, L01.palette.mid, 120, 0.08 }, { "orb", "pull", 1.1, "#F4532C", 240, 0.14 } },
	gorgebrute = { { "sickle", "sweep", 6, L01.palette.hot }, { "sickle", "sweep", 6, L01.palette.mid, 180, 0.12 } },
	molt = { { "sickle", "scatter", 3, L01.palette.mid }, { "sickle", "scatter", 3, "#D12433", 180 } },
	brood = { { "die", "rise", 1.9, L01.palette.mid } },
	brood_drop = { { "die", "fall", 2, L01.palette.mid } },
	wingslash = { { "sickle", "sweep", 6.3, L01.palette.mid }, { "sickle", "sweep", 6.3, L01.palette.hot, 180, 0.11 } },
	apex = { { "orb", "rise", 3.5, "#140C22" }, { "ring", "wheel", 6, L01.palette.mid } },
	apex_burst = { { "sickle", "crown", 6, L01.palette.hot }, { "sickle", "crown", 6, "#E13C32", 120 }, { "sickle", "crown", 6, L01.palette.mid, 240 } },
	apex_impact = { { "spear", "fall", 1.5, L01.palette.hot }, { "helix", "coil", 7, L01.palette.mid, 0, 0.29 } },
})

return L01
