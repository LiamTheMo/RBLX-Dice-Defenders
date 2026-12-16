--!strict
-- TEMPORARY profile for R12 Brolly: a copy of the old R07 profile until this die gets its own VFX pass.
-- R12 Tithe (Rare), schema 2, EMITTER-FIRST (W-155/W-193): look only, the server owns every number (the extra kill MP
-- and the paying seat come from the kill record; nothing here gates a reward). Source: _work_vfx\dice\R12\study.json.
-- Zero meshes: the coin is a flat HardGlow oval (squash) in gold fading to deep gold, flashes are SoftGlow, the 8-ray
-- starburst is a tilted Star4 over radial Streak rays, rings are RingThin, glints are Star4. Gold only, no white stops.
-- Rare cap: 4 layers per beat (same-role emitters are one layer), 6 emitters per effect, live <= 60.
local R12 = {}

-- Sheet gold set: coin #FFD700, body #B8860B, accent glints #F7E7A1 (the #FFF6D0 flash is kept at #F7E7A1: no near-white stops).
local CREAM, PALE, GOLD, DEEP = "#F7E7A1", "#F7E7A1", "#FFD700", "#B8860B"
local COIN = { GOLD, GOLD, DEEP } -- coin / spill: bright face, deep rim by the end of life
local HALO = { GOLD, GOLD, DEEP }
local FLASH = { "#F2B900", "#F2B900", "#F2B900" } -- fix 5: saturated gold (the cream first stop read as a white starburst)
local GLINT = { GOLD, GOLD, GOLD } -- fix6: no cream stop
local SOFTGLINT = { PALE, PALE, GOLD }
local RING = { GOLD, GOLD, GOLD } -- fix6: stays gold, no olive fade

local function em(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: { [string]: any }
)
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = "emitter",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = { size, size, size },
		count = 0,
	}
	for k, v in o do
		l[k] = v
	end
	return l
end

-- Darker gold rim behind a coin (same role CORE = one layer): copies the coin, 15% bigger, deep gold.
local function rim(id: string, coin: { [string]: any })
	local l: { [string]: any } = table.clone(coin)
	l.id = id
	l.tier = "full" -- dropped on Low, keeps the Low coin legible
	l.colors = { DEEP, DEEP, DEEP }
	l.alpha_keys = { { 0, 0.05 }, { 0.7, 0.15 }, { 1, 1 } }
	local z = coin.size_studs
	l.size_studs = { z[1] * 1.3, z[2] * 1.3, z[3] * 1.3 }
	if coin.size_start then
		l.size_start = coin.size_start * 1.3
	end
	return l
end

-- Hit beat; k grows flash / star / rays / ring with the enemy (normal 1, heavy 1.5, boss 2.2).
local function hit(sfx: string, durMs: number, k: number, rays: number, glints: number, lifeS: number)
	local ray = 1.8 * k ^ 0.8 * (k > 2 and 1.1 or 1)
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_flash" .. sfx,
				"FLASH",
				"SoftGlow",
				"low",
				0,
				70,
				1.2 * math.min(k, 1.6) * (k > 2 and 0.8 or 1),
				FLASH,
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.1,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.4, 0.8 }, { 1, 1 } },
					neon = true,
				}
			),
			-- the 8-point read: one big tilted 4-point star under the radial rays
			em("hit_star" .. sfx, "FLASH", "R07_Glint2", "full", 0, 220, 4.0 * k, FLASH, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.22,
				att_offset = { 0, 0.9, 0 },
				rot = { 12, 33 },
				alpha_keys = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"hit_core" .. sfx,
				"CORE",
				"HardGlow",
				"low",
				0,
				150,
				0.6 * k,
				{ GOLD, GOLD, DEEP },
				"easeOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.15,
					att_offset = { 0, 0.9, 0 },
					size_start = 0.35 * k,
					alpha_keys = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}
			),
			-- radial rays, unequal lengths and speeds (no equal-armed star)
			em("hit_rays" .. sfx, "SPARKS", "Streak", "low", 0, 260, ray, { GOLD, GOLD, DEEP }, "snap", "linearOut", {
				count = rays,
				lifetime = lifeS,
				speed_range = { 7 * k ^ 0.5, 14 * k ^ 0.5 },
				spread = 180,
				squash = -0.7,
				orient = "VelocityParallel",
				att_offset = { 0, 0.9, 0 },
				size_keys = { { 0, ray }, { 1, 0.35 * ray } },
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"hit_glints" .. sfx,
				"SPARKS",
				"R07_Glint2",
				"full",
				40,
				220,
				1.4 * k ^ 0.5,
				GLINT,
				"linearOut",
				"linearOut",
				{
					count = glints,
					lifetime = 0.22,
					speed_range = { 3, 8 },
					spread = 180,
					rot = { 5, 80 },
					rot_speed = { -200, 200 },
					att_offset = { 0, 0.9, 0 },
					neon = true,
				}
			),
			-- thin ring, camera-facing, starts as the star fades (note 100 ms)
			em(
				"hit_ring" .. sfx,
				"RING",
				"RingThin",
				"full",
				80,
				durMs - 80,
				3.0 * k ^ 0.75,
				RING,
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = (durMs - 80) / 1000,
					att_offset = { 0, 1.2, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.25 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	}
end

R12.schema = 2
R12.id = "R12"
R12.name = "Brolly"
R12.palette = { hot = CREAM, mid = GOLD, cool = DEEP }

-- Server kill record: Tt = extra MP paid, Ts = paying seat. nil = nothing to show (no payout, cheap kill, other seat).
function R12.payoutAmount(tt: any, ts: any, localSeat: any): number?
	if type(tt) ~= "number" or tt <= 0 or ts ~= localSeat then
		return nil
	end
	return math.floor(tt)
end

function R12.shouldPlay(record: { [string]: any }?, localSeat: any): boolean
	return record ~= nil and R12.payoutAmount(record.Tt, record.Ts, localSeat) ~= nil
end

function R12.payoutText(tt: number?): string?
	if type(tt) ~= "number" or tt <= 0 then
		return nil
	end
	return ("+%d MP"):format(math.floor(tt))
end

R12.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2000, 1.6, HALO, "linearOut", "snap", {
				count = 1,
				rate = 0.5,
				lifetime = 2,
				size_start = 1.6,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.8 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
			-- glints drifting round the die
			em("idle_motes", "SPARKS", "Star4", "low", 0, 2000, 0.55, SOFTGLINT, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				speed_range = { 0.3, 0.9 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				rot = { 5, 80 },
				rot_speed = { -40, 40 },
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 100,
		layers = {
			-- the coin pops up from the bowl: flat gold oval, flips edge-on and back
			em("fire_coin", "CORE", "HardGlow", "low", 0, 100, 1.8, COIN, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.1,
				size_start = 1.0,
				att_offset = { 0, 1.2, 0 },
				squash_keys = { { 0, 0 }, { 0.5, 0.3 }, { 1, 0 } },
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			em("fire_gather", "SPARKS", "Star4", "low", 0, 100, 0.6, SOFTGLINT, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.1,
				speed_range = { 5, 9 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				rot = { 5, 80 },
				neon = true,
			}),
			em("fire_glow", "GLOW", "SoftGlow", "full", 0, 100, 3.2, HALO, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.1,
				size_start = 1.6,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- every emitter rides the shot (locked_to_part); the tail is aimed streaks emitted Back. Live ~27.
		dur_ms = 300,
		layers = {
			-- coin flip: ONE coin for the whole flight, face / three-quarter / edge-on / three-quarter-mirrored flipbook at 16 fps (~4.8 frames = 2.4 half flips in 0.3 s)
			em(
				"fl_coin",
				"CORE",
				"R07_CoinGrid",
				"low",
				0,
				300,
				1.44,
				{ "#FFE866", "#FFE04D", "#FFD700" },
				"snap",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					locked_to_part = true,
					flipbook = { layout = "Grid2x2", mode = "Loop", fps = 16 },
					alpha_keys = { { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } },
					neon = true, -- fix8: additive lifts the amber sprite to gold
				}
			),
			em(
				"fl_trail",
				"SPARKS",
				"Streak",
				"low",
				0,
				300,
				2.7,
				{ "#FFD84A", "#FFD84A", DEEP },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 20,
					lifetime = 0.5,
					locked_to_part = true,
					emit_dir = "Front",
					speed_range = { 0.2, 0.5 },
					spread = 4,
					squash = -0.75,
					orient = "VelocityParallel",
					aim = true,
					att_offset = { 0, 0, 3.81 }, -- clear of the coin: no forward spike
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.75 }, { 1, 1 } }, -- r12: dimmer so the coin face reads
					neon = true,
				}
			),
			em(
				"fl_sparks",
				"SPARKS",
				"R07_Glint2",
				"full",
				0,
				300,
				0.5,
				{ GOLD, GOLD, DEEP },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 8,
					lifetime = 0.5,
					locked_to_part = true,
					emit_dir = "Back",
					speed_range = { 1, 3 },
					spread = 40,
					rot = { 5, 80 },
					alpha_keys = { { 0, 0.6 }, { 1, 1 } },
					neon = true,
				}
			),
			em("fl_glow", "SPARKS", "SoftGlow", "full", 0, 300, 0.9, HALO, "snap", "linearOut", {
				count = 1,
				rate = 15,
				lifetime = 0.3,
				locked_to_part = true,
				alpha_keys = { { 0, 0.96 }, { 0.5, 0.97 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 300, 1, 4, 2, 0.3),
		heavy = hit("_heavy", 350, 1.5, 5, 3, 0.35),
		boss = hit("_boss", 400, 2.2, 6, 4, 0.4),
	},
	ability = {
		-- [1] payout: the paying kill (R12.shouldPlay). Coins spill up from the enemy; the "+N MP" label is a badge
		-- (R15: does not render) so it is dropped here and left to the HUD flight.
		{
			name = "payout",
			dur_ms = 1050,
			layers = {
				em("pay_tele", "GLOW", "RingThin", "low", 0, 60, 1.6, { PALE, PALE, GOLD }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.06,
					size_start = 0.8,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("pay_coins", "CORE", "HardGlow", "low", 60, 390, 1.1, COIN, "snap", "linearOut", {
					count = 3,
					lifetime = 0.4,
					speed_range = { 7, 12 },
					spread = 75,
					emit_dir = "Top",
					accel = { 0, -22, 0 },
					att_offset = { 0, 1, 0 },
					squash_keys = { { 0, 0 }, { 0.5, 0.3 }, { 1, 0 } },
					alpha_keys = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
					neon = false,
				}),
				-- the larger bonus coin
				em("pay_bonus", "CORE", "HardGlow", "full", 60, 390, 1.9, COIN, "snap", "linearOut", {
					count = 1,
					lifetime = 0.4,
					speed_range = { 8, 11 },
					spread = 20,
					emit_dir = "Top",
					accel = { 0, -22, 0 },
					att_offset = { 0, 1, 0 },
					squash_keys = { { 0, 0 }, { 0.5, 0.3 }, { 1, 0 } },
					alpha_keys = { { 0, 0.15 }, { 0.7, 0.3 }, { 1, 1 } },
					neon = false,
				}),
				em("pay_glints", "SPARKS", "Star4", "full", 80, 300, 0.9, GLINT, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.4,
					speed_range = { 3, 8 },
					spread = 180,
					rot = { 5, 80 },
					rot_speed = { -200, 200 },
					att_offset = { 0, 1, 0 },
					neon = true,
				}),
				em("pay_glow", "GLOW", "SoftGlow", "full", 60, 300, 3.0, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 1.4,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.8 }, { 1, 1 } },
					neon = true,
				}),
				{
					id = "pay_label",
					role = "BADGE",
					kind = "text",
					tier = "full",
					start_ms = 450,
					dur_ms = 600,
					curves = { size = "backOut", alpha = "linearOut" },
					colors = { CREAM, GOLD },
					size_studs = { 2.4, 1.0, 2.4 },
					text = "+25%", -- sheet string, static (server payout value is not wired)
					count = 0,
					anchor = "enemy",
				},
			},
		},
	},
	status = {
		-- Draft p10 is the hit tail: three glints falling for 0.4 s, over a small lifted glow (R12).
		start = {
			dur_ms = 400,
			layers = {
				em("tail_glints", "SPARKS", "Star4", "low", 0, 400, 0.9, GLINT, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.5,
					speed_range = { 0.5, 2 },
					spread = 60,
					emit_dir = "Top",
					accel = { 0, -9, 0 },
					att_offset = { 0, 1.2, 0 },
					rot = { 5, 80 },
					rot_speed = { -120, 120 },
					neon = true,
				}),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 400, 1.7, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.2,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.8 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 500,
		layers = {
			-- flat gold ring on the floor plane
			em("mg_ring", "RING", "RingThin", "low", 0, 350, 4.0, RING, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				upright = true,
				orient = "VelocityPerpendicular",
				speed = 0.01,
				spread = 0,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("mg_stars", "SPARKS", "Star4", "low", 0, 350, 1.2, { CREAM, GOLD, GOLD }, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.45,
				speed_range = { 5, 10 },
				spread = 180,
				att_offset = { 0, 1.2, 0 },
				rot = { 5, 80 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
			em("mg_flash", "FLASH", "SoftGlow", "full", 0, 200, 3.2, FLASH, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1.2, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.4, 0.65 }, { 1, 1 } },
				neon = true,
			}),
			-- motes spiralling in to the die, then gone (study radius 2 -> 0.5)
			em("mg_motes", "SPARKS", "Star4", "full", 0, 500, 0.8, GLINT, "linearOut", "linearOut", {
				rate = 8,
				lifetime = 0.7,
				speed_range = { 2, 4 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				rot = { 5, 80 },
				rot_speed = { 100, 160 },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			-- the coin drops onto the die top (falls ~4 studs in 0.25 s), flips as it falls
			em("sm_coin", "CORE", "HardGlow", "low", 0, 250, 1.7, COIN, "snap", "linearOut", {
				count = 1,
				lifetime = 0.25,
				speed_range = { 14, 16 },
				spread = 0,
				emit_dir = "Bottom",
				att_offset = { 0, 5, 0 },
				squash_keys = { { 0, 0 }, { 0.5, 0.3 }, { 1, 0 } },
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			em("sm_ring", "RING", "RingThin", "low", 200, 250, 3.0, RING, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 1.1, 0 },
				neon = true,
			}),
			em("sm_glints", "SPARKS", "Star4", "full", 230, 220, 0.8, GLINT, "linearOut", "linearOut", {
				count = 2,
				lifetime = 0.3,
				speed_range = { 2, 6 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				rot = { 5, 80 },
				neon = true,
			}),
			em("sm_glow", "GLOW", "SoftGlow", "full", 200, 200, 2.6, HALO, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.2,
				size_start = 1.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.8 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

-- Each coin gets a deeper gold rim layer right behind it (role CORE, so it shares the coin's layer slot).
local function addRim(layers: { any }, coinId: string, rimId: string)
	for i, l in layers do
		if l.id == coinId then
			table.insert(layers, i + 1, rim(rimId, l))
			return
		end
	end
end
addRim(R12.beats.fire.layers, "fire_coin", "fire_rim")
addRim(R12.beats.ability[1].layers, "pay_coins", "pay_rim")
addRim(R12.beats.summon.layers, "sm_coin", "sm_rim")

return R12
