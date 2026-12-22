--!strict
-- E03 Rimelord (Epic, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/E03_Rimelord/BRIEF.md).
-- Rime gathers along the glowing ridge on the rear rim. A short crown eruption leaves a four-second ice zone.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md): MageOrc_ForceField01 / Shield01 (translucent shell held, rime_shell,
-- deepwinter_shell), KingAnt_ShieldBreak01 / MageOrc_ShieldBreak01 (shell shatter into shards, rime_break / rime_shards).
-- REAL moveset (src/shared/Movesets/Epic.luau, docs/DICE_MOVESETS_W1_NEW.md 5.3): spikes (Nth hit, zone), rime (crit freeze),
-- coldsnap (hits on slowed), holdline (boss spawn seal), ricochet (capstone chain), deepwinter (capstone Tap freeze all); chill is passive.
-- Beat table (ability index = order below): [1] spikes 4000 ms (at the target, 8 stud zone), [2] rime 1200 ms (at the frozen enemy),
-- [3] coldsnap 300 ms (at a slowed target), [4] holdline 800 ms (at the boss), [5] ricochet 500 ms (on the die, arrow streak),
-- [6] ricochet_hit 300 ms (at each chain victim), [7] deepwinter 900 ms (on the die, fog sheet down the lane), [8] deepwinter_snow
-- 1200 ms (at the lane centre, <= 24 flakes), [9] deepwinter_shell 1200 ms (at each enemy: shell and freeze flash).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local E03 = {}

local ICE, BODY, DEEP, GLINT, WHITE = "#7FD6F8", "#13588D", "#051D31", "#B5E5F5", "#EAF8FF"
local HOT = { GLINT, WHITE, ICE }
local RAMP = { GLINT, ICE, BODY }
local FOG = { WHITE, GLINT, ICE }
local SHARDS = { 0.59, 2.19, 1.4 } -- centre of the luminous frost ridge
E03.muzzleOffset = SHARDS

-- Impact: star flash, six crystal shards and a slow snowflake ring (0.4 s). k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return H.hit("e03", sfx, k, chips, {
		flash = "Star4",
		chip = "CrystalShard",
		hot = HOT,
		ramp = RAMP,
		third = function(s, kk)
			return em("hit_ring" .. s, "RING", "W2FrostRing", "low", 0, 400, 3.2 * kk, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.4,
				size_start = 0.8 * kk,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			})
		end,
	})
end

E03.schema = 2
E03.id = "E03"
E03.name = "Rimelord"
E03.palette = { hot = GLINT, mid = ICE, cool = DEEP }
E03.moveBeats = {
	spikes = { 1 },
	rime = { 2 },
	coldsnap = { 3 },
	holdline = { 4 },
	ricochet = { 5, 6 },
	deepwinter = { 7, 8, 9 },
}
E03.beats = {
	-- Grand idle (O-031, Epic cap 12 live, 12 here): a twelve-spike frost crown turns over the die (kit ForceField-01 shimmer plate), a frost ring
	-- turns on the ground, cold vapour pools, snow climbs and the top pips glint.
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			G.plate("idle_crown", "FrostCrown", "low", 0, 2000, 3.9, { WHITE, ICE, BODY }, 35, {
				rate = 1,
				count = 0,
				att_offset = { 0, 2.13, 0 },
				alpha_keys = { { 0, 1 }, { 0.25, 0.35 }, { 0.75, 0.35 }, { 1, 1 } },
				hold = true,
			}),
			G.plate("idle_frost", "W2FrostRing", "full", 0, 2000, 3.7, { GLINT, ICE, BODY }, -20, {
				rate = 1,
				count = 0,
				att_offset = { 0, -1.9, 0 },
				hold = true,
			}),
			em("idle_mist", "SMOKE-DUST", "Mist", "low", 0, 2000, 1.6, FOG, "easeOut", "linearOut", {
				rate = 2,
				lifetime = 1.8,
				speed = 0.3,
				spread = 90,
				size_start = 0.9,
				emit_dir = "Bottom",
				att_offset = { 0, -1.8, 0 },
				alpha_keys = { { 0, 0.85 }, { 0.4, 0.7 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_snow", "SPARKS", "C06_Snowflake2", "full", 0, 2000, 0.3, FOG, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				speed = 0.5,
				spread = 30,
				emit_dir = "Top",
				att_offset = SHARDS,
				rot = { 0, 360 },
				neon = true,
				hold = true,
			}),
			em("idle_glint", "SPARKS", "Star4", "full", 0, 2000, 1.2, { GLINT, WHITE, ICE }, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 0.3,
				att_offset = SHARDS,
				alpha_keys = { { 0, 1 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	-- A flare along the ridge throws snow from its tips.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "Star4", "low", 0, 140, 1.6, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.12,
				size_start = 0.7,
				att_offset = SHARDS,
				neon = true,
			}),
			G.flash("fire_fan", "IcicleFan", "full", 25, 2.2, HOT, { lifetime = 0.16, att_offset = SHARDS }),
			em("fire_snow", "SPARKS", "C06_Snowflake2", "full", 0, 250, 0.3, FOG, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.25,
				speed = 1.5,
				spread = 60,
				att_offset = SHARDS,
				neon = true,
			}),
		},
	},
	-- Ice-blue arrow bolt: comet head, frost tail, snow motes; every layer rides the bolt, aimed Front.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CometHead", "low", 0, 400, 1.9, { WHITE, ICE, BODY }, "snap", "linearOut", {
				count = 1,
				size_start = 1.9,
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
			B.flightRibbon("e03", { ICE, BODY }, 0.46),
			em("fl_tail", "TRAIL", "CometTail", "full", 0, 400, 1.9, { GLINT, ICE, BODY }, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.6,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 1.6 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_snow", "SPARKS", "C06_Snowflake2", "full", 0, 400, 0.3, FOG, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = false,
				rot = { 0, 360 },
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
		{ -- [1] spikes (DECAL + RING + SPARKS, 0.6 s eruption + zone fade to 4 s; kit Meteor Spawn rings + Shield-Break shards): icicle fans erupt over a spike-ring decal, a turning frost crown marks the 8 stud zone
			name = "spikes",
			dur_ms = 4000,
			layers = {
				B.decal("sp_zone", "MO_SpikeRing", "low", 4000, 12, 12, ICE),
				G.plate("sp_crown", "FrostCrown", "low", 0, 1600, 10.5, { WHITE, ICE, BODY }, 25, { anchor = "ground" }),
				em("sp_icicles", "SPARKS", "IcicleFan", "full", 0, 600, 1.6, { WHITE, ICE, BODY }, "easeOut", "linearOut", {
					count = 5,
					lifetime = 0.9,
					speed = 6,
					spread = 70,
					emit_dir = "Top",
					size_start = 0.6,
					neon = true,
				}),
				G.burst("sp_chips", "Spike", "full", 135, 0.45, 7, 10, 0.5, { GLINT, ICE, BODY }, { emit_dir = "Top", spread = 60 }),
			},
		},
		{ -- [2] rime (GLOW + SPARKS + RING, 1.2 s; kit ForceField-01 shell then Shield-Break-01): a translucent ice shell holds 0.8 s, then shatters into glowing shards under an expanding crown
			name = "rime",
			dur_ms = 1200,
			layers = {
				em("ri_shell", "GLOW", "E03_Shell", "low", 0, 1200, 4.4, { GLINT, ICE, BODY }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.9,
					size_start = 2.6,
					rot_speed = { 200, 200 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.55 }, { 0.8, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				G.burst("ri_shards", "CrystalShard", "full", 800, 0.4, 16, 15, 0.6, { WHITE, ICE, BODY }, { spread = 180 }),
				G.ring("ri_crown", "FrostCrown", "low", 800, 400, 7, { WHITE, ICE, BODY }),
			},
		},
		{ -- [3] coldsnap (FLASH + SPARKS + CORE, 0.3 s; kit Shield-Break specs): an ice glint, four shards and one small icicle fan pop on a slowed target
			name = "coldsnap",
			dur_ms = 300,
			layers = {
				G.flash("cs_glint", "W2IceGlint", "low", 0, 2.4, HOT),
				G.burst("cs_shards", "CrystalShard", "full", 0, 0.3, 4, 12, 0.4, RAMP),
				em("cs_fan", "CORE", "IcicleFan", "low", 0, 300, 1.6, HOT, "outExpo", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 0.7,
					speed = 1,
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [4] holdline (DECAL + RING + SPARKS, 0.8 s; kit Block / Blocked + TargetCircle): a cyan rune seal and a crown close on the boss, ice motes pulled inward
			name = "holdline",
			dur_ms = 800,
			layers = {
				B.decal("hl_seal", "CK_RuneSeal", "low", 800, 5, 5, ICE),
				em("hl_crown", "RING", "FrostCrown", "low", 0, 800, 4.5, { WHITE, ICE, BODY }, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.8,
					size_start = 9,
					rot_speed = { 300, 300 },
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					alpha_keys = { { 0, 0.3 }, { 0.7, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				em("hl_motes", "SPARKS", "W2IceSpark", "full", 0, 700, 0.5, HOT, "linearOut", "linearOut", {
					count = 14,
					lifetime = 0.6,
					speed_range = { 4, 6 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					neon = true,
				}),
			},
		},
		{ -- [5] ricochet (TRAIL + FLASH + SPARKS, 0.5 s; kit Slash Example line): the arrow leaves a frost streak and a fast comet head down the lane, ice sparks fan behind it
			name = "ricochet",
			dur_ms = 500,
			layers = {
				em("rc_streak", "TRAIL", "StreakClean", "low", 0, 400, 2.6, RAMP, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 0.3,
					speed = 30,
					spread = 2,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("rc_head", "TRAIL", "CometHead", "full", 0, 300, 1.0, { WHITE, ICE, BODY }, "snap", "linearOut", {
					count = 2,
					lifetime = 0.3,
					speed = 38,
					emit_dir = "Front",
					orient = "VelocityParallel",
					neon = true,
				}),
				G.flash("rc_flash", "Star4", "low", 0, 2.0, HOT),
				G.burst("rc_sparks", "W2IceSpark", "full", 0, 0.4, 6, 8, 0.4, HOT, { emit_dir = "Back", spread = 40 }),
			},
		},
		{ -- [6] ricochet_hit (FLASH + SPARKS + RING, 0.3 s): a big ice cross flash, six shards and a thin frost ring at each chained enemy
			name = "ricochet_hit",
			dur_ms = 300,
			layers = {
				G.flash("rh_flash", "W2FrostBurst", "low", 0, 3.0, HOT),
				G.burst("rh_shards", "CrystalShard", "full", 0, 0.3, 6, 14, 0.4, RAMP),
				G.ring("rh_ring", "W2FrostRing", "low", 0, 280, 4, RAMP),
			},
		},
		{ -- [7] deepwinter 7a (Tap spectacle, SMOKE-DUST + TRAIL + RING, 0.9 s; kit Tornado-01 + ForceField-01): a pale fog sheet and ice sparks sweep the lane in front of the die while a huge frost crown turns under it
			name = "deepwinter",
			dur_ms = 900,
			layers = {
				em("dw_fog", "SMOKE-DUST", "CurlSmoke1", "low", 0, 800, 2.4, FOG, "outCubic", "linearOut", {
					rate = 20,
					lifetime = 0.6,
					speed = 14,
					spread = 12,
					size_start = 1.2,
					emit_dir = "Front",
					att_offset = { 0, -1.2, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = false,
				}),
				em("dw_streaks", "TRAIL", "ThinStreak", "full", 0, 800, 2.2, HOT, "linearOut", "linearOut", {
					rate = 22,
					lifetime = 0.4,
					speed = 30,
					spread = 6,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, -1.0, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				G.plate("dw_crown", "FrostCrown", "low", 0, 900, 6.5, { ICE, BODY, DEEP }, 60, { anchor = "ground" }),
				G.ring("dw_ring", "W2GroundFrost", "full", 120, 680, 7.5, { ICE, BODY, DEEP }, {
					anchor = "ground",
					alpha_keys = { { 0, 0.38 }, { 0.6, 0.65 }, { 1, 1 } },
				}),
			},
		},
		{ -- [8] deepwinter 7a snow (SPARKS + SMOKE-DUST, 1.2 s): a light snow rain, 22 flakes (Low 11), over the lane with a low cold mist
			name = "deepwinter_snow",
			dur_ms = 1200,
			layers = {
				em("dws_snow", "SPARKS", "C06_Snowflake2", "low", 0, 1200, 0.35, FOG, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 1.2,
					speed = 1.5,
					spread = 40,
					emit_dir = "Bottom",
					att_offset = { 0, 4.5, 0 },
					accel = { 0, -3, 0 },
					rot = { 0, 360 },
					neon = true,
				}),
				em("dws_mist", "SMOKE-DUST", "Mist", "full", 0, 1200, 2.0, FOG, "easeOut", "linearOut", {
					rate = 5,
					lifetime = 1.0,
					speed = 0.5,
					spread = 90,
					emit_dir = "Top",
					att_offset = { 0, -1.8, 0 },
					alpha_keys = { { 0, 0.8 }, { 0.4, 0.7 }, { 1, 1 } },
					neon = false,
				}),
			},
		},
		{ -- [9] deepwinter 7b (GLOW + FLASH + RING, 1.2 s; kit ForceField-01 + Shield-Break): an ice shell holds on each enemy with a freeze flash and a slow frost crown; shell turns
			name = "deepwinter_shell",
			dur_ms = 1200,
			layers = {
				em("dwh_shell", "GLOW", "E03_Shell", "low", 0, 1200, 4.2, { GLINT, ICE, BODY }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 1.0,
					size_start = 2.8,
					rot_speed = { -200, -200 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.5 }, { 0.8, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				G.flash("dwh_flash", "W2IceGlint", "low", 0, 3.2, HOT),
				G.ring("dwh_spires", "IcicleFan", "full", 90, 480, 4.6, HOT, {
					anchor = "ground", orient = "FacingCamera", speed = 2, size_start = 1.2,
					alpha_keys = { { 0, 1 }, { 0.24, 0.12 }, { 0.62, 0.26 }, { 1, 1 } },
				}),
				G.plate("dwh_crown", "FrostCrown", "low", 0, 1100, 5, { WHITE, ICE, BODY }, 90, { anchor = "ground" }),
			},
		},
	},
	merge = G.merge("e03", "E", { ramp = RAMP, glint = GLINT, ring = "W2FrostRing", plate = "FrostCrown", mote = "C06_Snowflake2" }),
	summon = G.summon("e03", "E", { ramp = RAMP, ring = "FrostCrown", mote = "W2IceSpark" }),
}

return E03
