--!strict
-- TEMPORARY profile for L01 Carapax: a copy of the old L11 profile until this die gets its own VFX pass.
-- L01 Vault (Legendary), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (5% interest, the
-- 2 s window, the Power Up discount, all damage); nothing here gates a reward. Source: _work_vfx\dice\L01\study.json +
-- emitter_build.md. Zero meshes: the gold wedge bolt is an aimed Spike streak, coins are round HardGlow dots (blank, no glyph),
-- sparks are Spike / Ember, glints are Star4 with unequal spin, blooms are SoftGlow, rings are flat RingThin / DashRing.
-- Palette: pale gold #FFE9A0 -> gold #FFD34D -> dark gold #8A6414 (glow under-layer so it reads on bright ground), smoke grey
-- from #4A4A52; slate #3A4A5C is the die body only. No white stops. The "+N" / "-N%" labels were badges (never render): dropped.
-- Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, flight head locked_to_part.
local L01 = {}

local PALE, GOLD, DEEP = "#FFE9A0", "#FFD34D", "#8A6414"
local AMB = "#F5BF28" -- saturated head tint (no cream add-up)
local RAMP = { PALE, GOLD, GOLD } -- cores, sparks, coins
local HEAT = { GOLD, GOLD, DEEP } -- glows end dark gold

L01.schema = 2
L01.id = "L01"
L01.name = "Carapax"
L01.palette = { hot = PALE, mid = GOLD, cool = DEEP }

-- Floating text label (schema-2 text layer): static text, or the server value from ctx.badgeText when text is nil.
local function tx(id: string, at: number, dur: number, text: string?, color: string, anchor: string, rise: number)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full", -- Low keeps <= 2 non-flash layers: the label is dropped on Low
		start_ms = at,
		dur_ms = dur,
		curves = { size = "backOut", alpha = "snap" },
		colors = { color },
		size_studs = { 2.4, rise, 2.4 },
		count = 0,
		anchor = anchor,
		text = text,
	}
end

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

local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies on the floor
local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

-- Soft bloom, peak size s, starts small so it grows.
local function glow(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.35 * s,
		alpha_keys = SOFT(0.25, 0.5, 1),
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, HEAT, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow tinted gold, alpha floor 0.35 (never a Star flare).
local function flash(id: string, at: number, dur: number, s: number)
	return em(
		id,
		"FLASH",
		"SoftGlow",
		"low",
		at,
		dur,
		s,
		{ GOLD, GOLD, GOLD },
		"easeOut",
		"decay",
		{ count = 1, lifetime = 0.1, size_start = 0.5 * s, alpha_keys = SOFT(0.2, 0.45, 1) }
	)
end

-- Glint: Star4 with unequal spin (never an equal-armed plus).
local function glint(id: string, tier: string, at: number, dur: number, n: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.3,
		size_start = 0.4 * s,
		speed_range = { 2, 6 },
		spread = 90,
		drag = 2,
		rot = { 6, 40 },
		rot_speed = { -90, 90 },
		alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Star4", tier, at, dur, s, RAMP, "linearOut", "linearOut", t)
end

-- Spike sparks thrown outward (unequal speeds = unequal lengths).
local function sparks(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	s: number,
	speed: { number },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.22,
		size_start = 0.4 * s,
		speed_range = speed,
		spread = 180,
		drag = 4,
		squash = -0.6,
		orient = "VelocityParallel",
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Spike", tier, at, dur, s, RAMP, "linearOut", "linearOut", t)
end

-- Blank round gold coins (HardGlow dots, squash 0: round, never thin).
local function coins(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	s: number,
	speed: { number },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.35,
		size_start = 0.45 * s,
		speed_range = speed,
		spread = 140,
		drag = 1.5,
		accel = { 0, -8, 0 },
		squash = 0,
		neon = false,
		alpha_keys = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Chip", tier, at, dur, s, RAMP, "linearOut", "linearOut", t)
end

-- Short grey cloud under the glow (<= 0.3 s, end size about 1).
local function puff(id: string, at: number, dur: number, n: number, s: number)
	return em(id, "SMOKE-DUST", "Smoke1", "full", at, dur, s, { "#9AA0A8", "#4A4A52" }, "outExpo", "linearOut", {
		count = n + 1,
		lifetime = 0.6,
		size_start = 2.2,
		speed_range = { 0.5, 2 },
		spread = 90,
		rot = { 0, 360 },
		neon = false,
		alpha_keys = { { 0, 0.05 }, { 0.5, 0.5 }, { 1, 1 } },
	})
end

-- Flat gold ring decal on the ground (r13d: the edge-on emitter ring drew a horizontal line).
local function ring(id: string, tier: string, at: number, dur: number, size: number)
	return {
		id = id,
		role = "RING",
		kind = "decal",
		tier = tier,
		texture = "FxTex_RingThin",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "outCubic", alpha = "linearOut" },
		colors = { GOLD, GOLD, GOLD },
		size_studs = { size, 1, size },
		count = 0,
		anchor = "ground",
		alpha_keys = { { 0, 0.0 }, { 1, 1 } },
	}
end

-- Upward god-ray Streaks.
local function rays(id: string, tier: string, at: number, dur: number, n: number, s: number)
	return em(id, "GLOW", "Streak", tier, at, dur, s, { PALE, GOLD, DEEP }, "easeOut", "linearOut", {
		count = n,
		lifetime = dur / 1000,
		speed_range = { 3, 7 },
		spread = 16,
		squash = -0.5,
		orient = "VelocityParallel",
		emit_dir = "Top",
	})
end

-- Hit beat; k = 1 normal, 1.4 heavy, 1.9 boss. Normal draws no ring and no coins (sheet); heavy / boss add coins + a flat ring.
local function hit(sfx: string, durMs: number, k: number, nSpark: number, nSmoke: number)
	local function ms(v: number): number
		return math.floor(v + 0.5)
	end
	local layers = {
		flash("hit_flash" .. sfx, 0, ms(60 + 15 * (k - 1)), 3.6 * k ^ 0.75),
		sparks(
			"hit_burst" .. sfx,
			"low",
			0,
			ms(220 + 60 * (k - 1)),
			nSpark,
			1.2 * k ^ 0.8,
			{ 6 * k ^ 0.4, 12 * k ^ 0.4 },
			{
				lifetime = 0.34 + 0.05 * (k - 1),
			}
		),
		glow("hit_glow" .. sfx, "low", 30, ms(220 + 100 * (k - 1)), 2.2 * k, { lifetime = 0.10 + 0.1 * (k - 1) }),
		puff("hit_smoke" .. sfx, 40, ms(260 + 150 * (k - 1)), nSmoke, 1.6 + 0.1 * (k - 1)),
	}
	table.insert(
		layers,
		coins("hit_coins" .. sfx, "full", 40, ms(260 + 60 * (k - 1)), 5, 1.3, { 7, 13 }, { lifetime = 0.5 })
	)
	table.insert(layers, ring("hit_ring" .. sfx, "full", 0, ms(280 + 100 * (k - 1)), 4.0 * k))
	return { dur_ms = durMs, layers = layers }
end

L01.beats = {
	-- Idle (+ the floating vault wheel): soft rim glow at the die, a dotted flat rim turning slowly above it with a hub glow
	-- and exactly 3 unequal spokes (Front / Left / Right, never a 4-fold cross). Wheel sits ~4 studs over the die.
	idle = {
		dur_ms = 4000,
		loop = true,
		layers = {
			em("idle_rim_glow", "GLOW", "SoftGlow", "low", 0, 4000, 2.8, HEAT, "easeInOut", "pulse", {
				count = 1,
				rate = 1.6,
				lifetime = 2,
				size_start = 2.2,
				att_offset = { 0, 0.5, 0 },
				alpha_keys = SOFT(0.65, 0.4, 0.65),
			}),
			em("accent_rim", "RING", "C11_DashRing", "low", 0, 4000, 2.4, { PALE, GOLD, GOLD }, "easeInOut", "pulse", {
				count = 1,
				rate = 1.6,
				lifetime = 2,
				size_start = 2.0,
				rot = { 11, 37 },
				rot_speed = { 40, 50 },
				att_offset = { 0, 4.0, 0 },
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				alpha_keys = SOFT(0.6, 0.35, 0.6),
			}),
			em("accent_hub", "GLOW", "SoftGlow", "full", 0, 4000, 1.0, RAMP, "easeInOut", "pulse", {
				count = 1,
				rate = 1.6,
				lifetime = 2,
				size_start = 0.6,
				att_offset = { 0, 4.0, 0 },
				alpha_keys = SOFT(0.6, 0.3, 0.6),
			}),
			em("accent_spoke_a", "SPARKS", "Spike", "full", 0, 4000, 0.5, RAMP, "linearOut", "linearOut", {
				rate = 10,
				lifetime = 0.3,
				size_start = 0.4,
				speed = 3.6,
				spread = 0,
				emit_dir = "Front",
				squash = -0.6,
				orient = "VelocityParallel",
				att_offset = { 0, 4.0, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.2 }, { 1, 1 } },
			}),
			em("accent_spoke_b", "SPARKS", "Spike", "full", 0, 4000, 0.45, RAMP, "linearOut", "linearOut", {
				rate = 10,
				lifetime = 0.3,
				size_start = 0.35,
				speed = 3.0,
				spread = 0,
				emit_dir = "Left",
				squash = -0.6,
				orient = "VelocityParallel",
				att_offset = { 0, 4.0, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.2 }, { 1, 1 } },
			}),
			em("accent_spoke_c", "SPARKS", "Spike", "full", 0, 4000, 0.4, RAMP, "linearOut", "linearOut", {
				rate = 10,
				lifetime = 0.3,
				size_start = 0.3,
				speed = 2.4,
				spread = 0,
				emit_dir = "Right",
				squash = -0.6,
				orient = "VelocityParallel",
				att_offset = { 0, 4.0, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.2 }, { 1, 1 } },
			}),
		},
	},
	-- Fire (170): gold motes gather in, a glow swells, a flare at the launch (70-170).
	fire = {
		dur_ms = 170,
		layers = {
			em("fire_gather", "SPARKS", "HardGlow", "full", 0, 120, 0.55, RAMP, "linearOut", "linearOut", {
				count = 5,
				lifetime = 0.12,
				speed_range = { 4, 8 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				squash = 0,
				neon = false,
				alpha_keys = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
			}),
			glow("fire_glow", "low", 0, 150, 2.2, { att_offset = { 0, 1, 0 } }),
			em("fire_flare", "FLASH", "SoftGlow", "low", 70, 100, 1.6, RAMP, "easeOut", "decay", {
				count = 1,
				lifetime = 0.1,
				size_start = 1.0,
				att_offset = { 0, 1, 0 },
				alpha_keys = SOFT(0.5, 0.6, 1),
			}),
		},
	},
	-- Flight: solid gold arrow-head (Chip wedge, bigger) + glow ride the bolt (locked), a fat gold Streak tail stays behind
	-- (unlocked, Back), world-space specks leave a dotted gold line. Windows 0 -> 450. Non-spark sizes <= 1.5 (head-size
	-- rule, Layers.travelScale) so the wedge is not shrunk; the 2.8-stud tail is a long streak, not a bigger sprite.
	flight = {
		dur_ms = 450,
		layers = {
			em(
				"flight_wedge",
				"CORE",
				"L11_Arrow3",
				"low",
				0,
				450,
				2.2,
				{ "#FFD34D", "#FFD34D", "#FFD34D" },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 18,
					lifetime = 0.3,
					size_start = 2.2,
					squash = 0, -- r14: gold wedge sprite, nose right
					speed_range = { 0.3, 0.8 },
					spread = 2,
					emit_dir = "Front",
					orient = "VelocityParallel",
					aim = true,
					locked_to_part = true,
					alpha_keys = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
				}
			),
			em("flight_glow", "GLOW", "SoftGlow", "full", 0, 450, 1.4, { AMB, AMB, DEEP }, "snap", "linearOut", {
				count = 1,
				rate = 11,
				lifetime = 0.4,
				size_start = 0.9,
				locked_to_part = true,
				alpha_keys = SOFT(0.5, 0.6, 1),
			}),
			em(
				"flight_trail",
				"SPARKS",
				"StreakClean",
				"low",
				0,
				450,
				3.0,
				{ GOLD, DEEP, DEEP },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 36,
					lifetime = 0.5,
					size_start = 3.0,
					att_offset = { 0, 0, 2.4 },
					emit_dir = "Front",
					speed_range = { 3, 6 },
					spread = 4,
					squash = -0.65,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.35 }, { 0.7, 0.6 }, { 1, 1 } },
				}
			),
			em(
				"flight_specks",
				"SPARKS",
				"Ember",
				"full",
				0,
				450,
				2.4,
				{ GOLD, GOLD, DEEP },
				"linearOut",
				"linearOut",
				{
					count = 2,
					rate = 18,
					lifetime = 0.8,
					size_start = 2.4,
					alpha_keys = { { 0, 0.1 }, { 1, 1 } },
					speed_range = { 0.2, 0.8 },
					spread = 35,
					emit_dir = "Back",
					locked_to_part = false,
					rot = { 0, 360 },
				}
			),
		},
	},
	hit = {
		normal = hit("_normal", 380, 1, 5, 1),
		heavy = hit("_heavy", 450, 1.4, 7, 2),
		boss = hit("_boss", 560, 1.9, 7, 3),
	},
	-- Abilities: [1] interest payout at the die (server marker Va), [2] the 2 s cycle glow swell, [3] Power Up tag pulse (UI anchor).
	ability = {
		{
			name = "interest",
			dur_ms = 700,
			layers = {
				tx("interest_paid", 0, 700, nil, GOLD, "die", 1.0), -- "+N": the server's paid interest (ctx.badgeText)
				flash("pop", 0, 120, 2.4),
				coins("coins", "low", 0, 300, 3, 1.1, { 5, 9 }, { emit_dir = "Top", spread = 50, lifetime = 0.45 }),
				glow("proc_glow", "low", 0, 300, 3.0, { lifetime = 0.3 }),
				glint("glint", "full", 40, 360, 3, 0.9, { lifetime = 0.5 }),
				em("spark_fly", "SPARKS", "Ember", "full", 0, 500, 0.4, RAMP, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.6,
					speed_range = { 5, 9 },
					spread = 30,
					emit_dir = "Top",
					rot = { 0, 360 },
				}),
			},
		},
		{
			name = "cycle",
			dur_ms = 2000,
			layers = {
				em(
					"cycle_fill",
					"GLOW",
					"SoftGlow",
					"low",
					0,
					1700,
					2.4,
					{ PALE, GOLD, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 1,
						rate = 2,
						lifetime = 1.6,
						size_start = 2.0,
						att_offset = { 0, 1.4, 0 },
						alpha_keys = SOFT(0.45, 0.3, 1),
					}
				),
				glint("cycle_tele_glint", "full", 1700, 300, 2, 0.8, { att_offset = { 0, 0.9, 0 }, lifetime = 0.45 }),
			},
		},
		{
			name = "powerup_tag",
			dur_ms = 500,
			layers = {
				em(
					"pulse",
					"FLASH",
					"SoftGlow",
					"low",
					0,
					300,
					3.2,
					{ GOLD, GOLD, GOLD },
					"backOut",
					"decay",
					{ count = 1, lifetime = 0.3, size_start = 1.2, alpha_keys = SOFT(0.3, 0.5, 1) }
				),
				sparks("ticks", "low", 0, 250, 3, 0.9, { 4, 7 }, { lifetime = 0.3, spread = 35 }),
				tx("pt_label", 0, 500, nil, PALE, "die", 1.0), -- "-N%": the server's Power Up discount (ctx.badgeText)
			},
		},
	},
	-- Status (interest buff): soft under-glow breathing + a few Star4 glints around the die; all lifted off the floor (R12).
	status = {
		start = {
			dur_ms = 500,
			layers = {
				glow(
					"under_start",
					"low",
					0,
					500,
					1.5,
					{ alpha_keys = SOFT(0.55, 0.7, 1), count = 1, att_offset = { 0, 0.9, 0 } }
				),
				glint("stars_start", "low", 300, 200, 2, 0.5, { att_offset = { 0, 0.9, 0 }, lifetime = 0.4 }),
			},
		},
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				em("under_loop", "GLOW", "SoftGlow", "low", 0, 2000, 2.4, HEAT, "easeInOut", "pulse", {
					rate = 2,
					lifetime = 1.8,
					size_start = 1.8,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = SOFT(0.75, 0.5, 0.75),
				}),
				glint("stars_loop", "full", 0, 2000, 0, 0.45, {
					count = 1,
					rate = 2,
					lifetime = 1.6,
					speed_range = { 1.2, 2.2 },
					spread = 60,
					accel = { 0, 0.4, 0 },
					att_offset = { 0, 0.9, 0 },
				}),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				glow("under_end", "low", 0, 300, 1.5, { count = 1, att_offset = { 0, 0.9, 0 } }),
				glint("stars_end", "full", 0, 300, 1, 0.45, { att_offset = { 0, 0.9, 0 }, lifetime = 0.4 }),
			},
		},
	},
	-- Merge (800): dust, flash, flat gold ring, 8 coins out, Spike sparks, rising god-ray Streaks.
	merge = {
		dur_ms = 800,
		layers = {
			puff("merge_dust", 0, 350, 5, 1.0),
			flash("merge_flash", 0, 120, 3.2),
			ring("merge_ring", "low", 0, 600, 4.2),
			coins("merge_coins", "low", 0, 600, 5, 0.6, { 3, 7 }, {
				lifetime = 0.8,
				spread = 180,
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Outward",
				att_offset = { 0, 0.8, 0 },
			}),
			sparks("merge_sparks", "full", 0, 650, 5, 0.7, { 4, 9 }, { lifetime = 0.8, drag = 3 }),
			rays("merge_pillar", "full", 200, 600, 2, 2.6),
		},
	},
	-- Summon (550): a small rising coin pile in a light pillar, flare, sparks, glow.
	summon = {
		dur_ms = 550,
		layers = {
			coins("summon_stack", "low", 0, 400, 4, 0.6, { 1, 3 }, {
				lifetime = 0.6,
				spread = 25,
				emit_dir = "Top",
				accel = { 0, 0, 0 },
				att_offset = { 0, 0.8, 0 },
			}),
			rays("summon_pillar", "full", 0, 350, 2, 2.2),
			em("summon_flare", "FLASH", "SoftGlow", "low", 0, 200, 2.2, RAMP, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 1.0,
				att_offset = { 0, 0.8, 0 },
				alpha_keys = SOFT(0.5, 0.6, 1),
			}),
			sparks(
				"summon_sparks",
				"full",
				0,
				300,
				5,
				0.7,
				{ 4, 8 },
				{ lifetime = 0.45, emit_dir = "Top", spread = 60 }
			),
			glow("summon_glow", "low", 0, 350, 2.6, { att_offset = { 0, 0.8, 0 } }),
		},
	},
}

return L01
