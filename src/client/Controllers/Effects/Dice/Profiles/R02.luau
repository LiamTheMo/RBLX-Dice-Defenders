--!strict
-- R02 Bounty (Rare, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/R02_Bounty/BRIEF.md).
-- Look only: the server owns every number. Palette (icon): body #6B33A0, gold #F9BC20, deep #351949, glint #F9E9AF. The coin trio hovers at
-- ORN (orn.json hover_roblox_die_local, die-local); the chest keyhole plate and the two hinge straps sit on the front face lower band
-- (y -1.51, z -2.1, Blender -Y = Roblox -Z), the three strap pips of the capstone light there. Rare caps: <= 3 roles per beat, live <= 30
-- (Low 15), idle <= 6. Zero meshes; coins are the FxTex_C09_CoinEmblem / E13_Coin3 sprites, the scroll is FxTex_ScrollRibbon.
-- Kit effects copied structurally: HealAoe (disc + double ring + rising needles, recoloured gold: the payout rings and wash) and the Golden
-- Particle Pack coin burst (a fixed EmitCount of coins thrown up under gravity: bounty, bounty_boss, jackpot). Ability beats follow the REAL
-- moveset ids of Shared/Movesets/Rare.luau R02: stipend (pip 3, wave MP), bounty (pip 3, Brute/Boss kill MP), freebie (pip 5, free summon
-- every 10 kills), spoils (capstone, MP every 20 s), jackpot (capstone Tap, 3 free summons). The brief's "kill payout" = bounty,
-- "boss payout" = bounty_boss (play it instead of bounty when the kill was a Boss), "free-summon tap" = jackpot_cast + jackpot.
-- Beat table (ability index = order below): [1] stipend 450 ms, [2] bounty 800 ms, [3] bounty_boss 1200 ms (0.8 s fountain + 0.4 s ribbon),
-- [4] freebie 500 ms, [5] spoils 700 ms, [6] jackpot_cast 900 ms (7a: three strap pips light in turn), [7] jackpot 1200 ms (7b coin shower, <= 29 coins).
local B = require(script.Parent.Parent.W1RaresBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local R02 = {}

local ACC, BODY, DEEP, GLINT, PALE, BRASS = "#F9BC20", "#6B33A0", "#351949", "#F9E9AF", "#FBD65C", "#B8800F"
local HOT = { GLINT, PALE, ACC }
local GOLD = { PALE, ACC, BRASS }
local RAMP = { ACC, BODY, DEEP }
local ORN = { 0, 0.5, -2.1 } -- front panel of the simplified die
local CROWN = { 0, 2.15, 0 }
local PIPS = { { -1.17, 0.9, -2.15 }, { 0, 1.95, 0 }, { 1.17, -0.9, -2.15 } } -- front pips and top pip

-- Impact: gold star flash 0.25 s, three coins thrown 1.5 studs (3 / 4 / 6), a small ring. k grows with the enemy.
local function hit(sfx: string, k: number, coins: number)
	return {
		dur_ms = 400,
		layers = {
			em("hit_star" .. sfx, "FLASH", "R02_Starburst", "low", 0, 250, 2.6 * k, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.0 * k,
				neon = true,
			}),
			em("hit_coins" .. sfx, "SPARKS", "C09_CoinEmblem", "low", 0, 400, 0.5, GOLD, "snap", "linearOut", {
				count = coins,
				lifetime = 0.35,
				speed_range = { 8, 12 }, drag = 5,
				spread = 180,
				rot = { 0, 360 },
				rot_speed = { 180, 420 },
				neon = false,
			}),
			em("hit_ring" .. sfx, "RING", "RingThin", "low", 0, 300, 2.6 * k, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.8 * k,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			}),
		},
	}
end

R02.schema = 2
R02.id = "R02"
R02.name = "Bounty"
R02.palette = { hot = GLINT, mid = ACC, cool = DEEP }
-- Beat id of each moveset move -> ability list index (ProfileMap for the integrator; the profile never reads it).
R02.moveBeats = { stipend = { 1 }, bounty = { 2, 3 }, freebie = { 4 }, spoils = { 5 }, jackpot = { 6, 7 } }
R02.beats = {
	-- Grand idle (O-031, Rare cap 8 live, 8 here): a ring of eight coins turns over the die, coins and gold glints climb, a warm gold pulse
	-- breathes on the top pips (kit Golden Particle Pack coin emitters + HealAoe).
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			G.plate("idle_ring", "RingDash", "low", 0, 2000, 4.8, { PALE, ACC, BRASS }, 40, {
				rate = 1,
				count = 0,
				att_offset = { 0, -1.95, 0 },
				alpha_keys = { { 0, 1 }, { 0.25, 0.3 }, { 0.75, 0.3 }, { 1, 1 } },
				hold = true,
			}),
			em("idle_coins", "SPARKS", "C09_CoinEmblem", "low", 0, 3000, 0.55, GOLD, "easeOut", "linearOut", {
				rate = 1.2,
				lifetime = 1.6,
				speed = 0.9,
				spread = 25,
				emit_dir = "Top",
				att_offset = CROWN,
				rot_speed = { -180, 180 },
				neon = true,
				hold = true,
			}),
			em("idle_glints", "SPARKS", "Sparkle4", "full", 0, 3000, 0.35, { GLINT, ACC, DEEP }, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 1,
				speed = 0.6,
				spread = 90,
				att_offset = ORN,
				neon = true,
				hold = true,
			}),
			em("idle_pulse", "SPARKS", "SoftGlow", "full", 0, 3000, 2.2, { PALE, ACC, BRASS }, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 1.1,
				att_offset = ORN,
				alpha_keys = { { 0, 1 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			G.flash("fire_glint", "R02_Starburst", "low", 0, 1.65, HOT, { lifetime = 0.15, att_offset = ORN }),
			G.burst("fire_coin", "E13_Coin3", "low", 0, 0.25, 3, 5, 0.5, GOLD, { att_offset = ORN, emit_dir = "Front", spread = 22, rot_speed = { -300, 300 } }),
		},
	},
	-- A spinning gold coin with a fat gold comet tail and coin glitter.
	flight = G.flight({
		head = "C09_CoinEmblem",
		headSize = 1.05,
		headSpin = 360,
		tail = "StreakClean",
		tailSize = 3.8,
		tailOffset = 5.3,
		mote = "E13_Coin3",
		moteSize = 0.35,
		hot = { GLINT, PALE, ACC },
		ramp = { ACC, BRASS, DEEP },
	}),
	hit = {
		normal = hit("", 1, 3),
		heavy = hit("_heavy", 1.25, 4),
		boss = hit("_boss", 1.7, 6),
	},
	ability = {
		{ -- [1] stipend (RING + SPARKS 0.45 s; kit HealAoe plus stream): a wide soft ring pulses on the die and gold plus signs and two coins rise
			name = "stipend",
			dur_ms = 450,
			layers = {
				G.ring("st_ring", "RingDash", "low", 0, 400, 5.3, GOLD, { att_offset = { 0, -1.95, 0 } }),
				em("st_plus", "SPARKS", "KA_Plus", "low", 0, 450, 0.7, { GLINT, ACC, BRASS }, "linearOut", "linearOut", {
					count = 4,
					lifetime = 0.45,
					speed_range = { 3, 5 },
					spread = 25,
					emit_dir = "Top",
					neon = true,
				}),
				G.burst("st_coins", "E13_Coin3", "full", 50, 0.4, 3, 6, 0.6, GOLD, { emit_dir = "Top", att_offset = CROWN, spread = 35, accel = { 0, -9, 0 }, rot_speed = { -420, 420 } }),
			},
		},
		{ -- [2] bounty (RING + SPARKS + FLASH 0.8 s; kit Golden Particle Pack coin burst): six emblem coins pop and flutter down, a coin ring spreads on the floor, the scroll ribbon flashes once
			name = "bounty",
			dur_ms = 800,
			layers = {
				G.ring("bo_ring", "RingDash", "low", 0, 600, 6, GOLD, { att_offset = { 0, -1.95, 0 }, alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } } }),
				G.burst("bo_coins", "C09_CoinEmblem", "low", 0, 0.8, 6, 11, 0.7, GOLD, { emit_dir = "Top", att_offset = CROWN, spread = 40, drag = 1.5, accel = { 0, -9, 0 }, rot_speed = { -420, 420 } }),
				G.flash("bo_ribbon", "ScrollRibbon", "full", 80, 3.0, HOT, { lifetime = 0.25, att_offset = { 0, 2.8, 0 } }),
			},
		},
		{ -- [3] bounty_boss (SPARKS + GLOW + CORE 1.2 s): twelve coins fountain in two sizes, a gold wash lights the die, the scroll unfurls and holds
			name = "bounty_boss",
			dur_ms = 1200,
			layers = {
				G.burst("bb_coins", "E13_Coin3", "low", 0, 0.8, 12, 13, 0.75, GOLD, { emit_dir = "Top", att_offset = CROWN, spread = 45, drag = 1.5, accel = { 0, -9, 0 }, rot_speed = { -540, 540 } }),
				G.burst("bb_emblem", "C09_CoinEmblem", "full", 60, 0.8, 5, 9, 0.9, { GLINT, PALE, ACC }, { emit_dir = "Top", att_offset = CROWN, spread = 30, drag = 2.0, accel = { 0, -9, 0 }, rot_speed = { -420, 420 } }),
				G.plate("bb_wash", "RingDash", "full", 0, 800, 6.0, { PALE, ACC, BRASS }, -60, { att_offset = { 0, -1.95, 0 } }),
				em("bb_scroll", "CORE", "ScrollRibbon", "low", 400, 800, 3.6, HOT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.8,
					size_start = 1.4,
					att_offset = { 0, 2.8, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [4] freebie (CORE + RING + SPARKS 0.5 s): one coin flips up over the die, a thick ring, three plus tokens rise (the free die)
			name = "freebie",
			dur_ms = 500,
			layers = {
				em("fb_coin", "CORE", "C09_CoinEmblem", "low", 0, 500, 1.6, HOT, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 0.8,
					speed = 4,
					emit_dir = "Top",
					rot_speed = { 540, 540 },
					att_offset = { 0, 1.5, 0 },
					neon = true,
				}),
				G.ring("fb_ring", "CoinRing", "low", 0, 450, 4.0, GOLD, { att_offset = CROWN }),
				em("fb_plus", "SPARKS", "ScrollRibbon", "full", 100, 400, 2.7, { GLINT, ACC, BRASS }, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.4,
					speed = 2,
					spread = 25,
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [5] spoils (RING + GLOW + SPARKS 0.7 s; kit HealAoe disc): a turning coin ring spreads flat under the die, a soft gold wash, eight coins thrown up
			name = "spoils",
			dur_ms = 700,
			layers = {
				G.plate("sp_disc", "RingDash", "low", 0, 700, 7, { PALE, ACC, BRASS }, 60, { att_offset = { 0, -1.9, 0 } }),
				G.flash("sp_wash", "ScrollRibbon", "full", 0, 3.8, { PALE, ACC, BRASS }, { lifetime = 0.45, att_offset = CROWN }),
				G.burst("sp_coins", "E13_Coin3", "low", 0, 0.7, 8, 10, 0.6, GOLD, { emit_dir = "Top", att_offset = CROWN, spread = 55, drag = 1.5, accel = { 0, -9, 0 }, rot_speed = { -420, 420 } }),
			},
		},
		{ -- [6] jackpot_cast (Tap 7a, FLASH + GLOW 0.9 s): three pips light in turn culminating in a gold burst
			name = "jackpot_cast",
			dur_ms = 900,
			layers = {
				G.flash("jc_pip1", "Sparkle4", "low", 0, 1.65, HOT, { att_offset = PIPS[1] }),
				G.flash("jc_pip2", "Sparkle4", "low", 260, 1.65, HOT, { att_offset = PIPS[3] }),
				G.flash("jc_key", "R02_Starburst", "low", 520, 2.65, HOT, { att_offset = PIPS[2] }),
				em("jc_glow", "GLOW", "SoftGlow", "low", 0, 900, 1.6, { PALE, ACC, BRASS }, "easeOut", "linearOut", {
					rate = 3,
					lifetime = 0.5,
					size_start = 0.8,
					att_offset = PIPS[2],
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [7] jackpot (Tap 7b, SPARKS + GLOW + RING 1.2 s; kit Golden Particle Pack rain): a coin shower over the board (live <= 24, Low 12), glitter in it, a turning coin ring and a soft gold wash on the die
			name = "jackpot",
			dur_ms = 1200,
			layers = {
				em("jp_rain", "SPARKS", "C09_CoinEmblem", "low", 0, 1200, 0.7, GOLD, "easeOut", "linearOut", {
					rate = 18,
					lifetime = 0.9,
					speed = 2.5,
					spread = 85,
					emit_dir = "Bottom",
					att_offset = { 0, 5.0, 0 },
					accel = { 0, -6, 0 },
					rot_speed = { -540, 540 },
					neon = true,
				}),
				em("jp_glitter", "SPARKS", "Sparkle4", "full", 0, 1200, 0.4, { GLINT, ACC, DEEP }, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.6,
					speed = 2,
					spread = 120,
					att_offset = { 0, 2.5, 0 },
					neon = true,
				}),
				G.glow("jp_wash", "L04_Column3", "full", 0, 1000, 6.5, { GLINT, ACC, BODY }, { att_offset = { 0, 0.4, 0 } }),
				G.plate("jp_ring", "RingDash", "low", 0, 1200, 6.8, { GLINT, ACC, BRASS }, 80, { att_offset = { 0, -1.95, 0 } }),
			},
		},
	},
	merge = G.merge("r02", "R", { ramp = RAMP, glint = GLINT, ring = "CoinRing", mote = "E13_Coin3" }),
	summon = {
		dur_ms = 420,
		layers = {
			G.plate("r02_sm_glow", "CoinRing", "low", 0, 380, 5.2, HOT, 140, {
				speed = 0.01, att_offset = { 0, -1.85, 0 }, light_emission = 0.35,
			}),
			G.burst("r02_sm_motes", "E13_Coin3", "low", 20, 0.4, 3, 6, 0.6, RAMP, {
				att_offset = { 0, 1.95, 0 }, emit_dir = "Top", spread = 65, drag = 5,
			}),
		},
	},
}

return R02
