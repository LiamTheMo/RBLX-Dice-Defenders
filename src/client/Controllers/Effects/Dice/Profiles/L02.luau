--!strict
-- TEMPORARY profile for L02 Warchant: a copy of the old L05 profile until this die gets its own VFX pass.
-- L02 Mosaic (Legendary), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (+60% damage, +25%
-- speed and the 15-cell board-full test are server-side; nothing here gates a reward or damage). Source: spec L02-mosaic.md +
-- _work_vfx\dice\L02\study.json, emitter_build.md. Zero meshes: the tile is a flat HardGlow card (squash_keys flip it edge over
-- edge, a four-colour ramp flickers its face), shatter = tile chunks (HardGlow, unequal), ripple and rings = flat Shockwave /
-- RingDash emitters, the snake is a spinning gold RingDash, flashes are SoftGlow (tinted, alpha capped).
-- Palette (note hex, no white): indigo #3B3FA8 base, gold #F2C14E, teal #2EC4B6 glow, magenta #D63A9A accent, smoke #9AA0A8.
-- Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, trails that stay behind are unlocked and
-- Back-only, locked_to_part only on emitters riding the tile.
local L02 = {}

local PT, PG = "#9FE8DF", "#F7D98A" -- teal-tinted / gold-tinted flash starts (never near-white)
local TEAL, MAG, GOLD, BASE, SMK = "#2EC4B6", "#D63A9A", "#F2C14E", "#3B3FA8", "#9AA0A8"
local TILE = { TEAL, BASE, MAG, GOLD } -- solid (non-neon) tile bodies: all four tile colours over one life
local GOLD_C = "#CCC14E" -- gold with channels clamped to #CC (no near-white add-up)
local TILE_F = { TEAL, MAG, GOLD_C, BASE } -- flight head: no pale stop (white blowout)
local GLINT = { TEAL, MAG, GOLD } -- additive glints: no indigo (it would vanish)
local HEAT = { TEAL, TEAL, BASE } -- teal glow that ends indigo so it reads on bright ground
local HOT = { MAG, MAG, SMK } -- heavy / boss glow: ends neutral grey
local SNAKE = { GOLD, GOLD, MAG }

L02.schema = 2
L02.id = "L02"
L02.name = "Warchant"
L02.palette = { hot = GOLD, mid = TEAL, cool = BASE }

-- Floating text label (schema-2 text layer): static text, or the server value from ctx.badgeText when text is nil.
local function tx(
	id: string,
	at: number,
	dur: number,
	text: string?,
	color: string,
	anchor: string,
	rise: number,
	w: number?
)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full", -- Low keeps <= 2 non-flash layers: the label is dropped on Low
		start_ms = at,
		dur_ms = dur,
		curves = { size = "backOut", alpha = "snap" },
		colors = { color },
		size_studs = { w or 2.4, rise, w or 2.4 },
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

-- Non-emitter layer (decal, light, screen): size = size_studs, anchor optional.
local function plain(
	id: string,
	role: string,
	kind: string,
	tier: string,
	at: number,
	dur: number,
	size: { number },
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: { [string]: any }?
): { [string]: any }
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = kind,
		tier = tier,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = size,
		count = 0,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies on the floor

-- Light on the die or the projectile: range, peak brightness.
local function light(
	id: string,
	tier: string,
	at: number,
	dur: number,
	range: number,
	peak: number,
	alphaC: string,
	anchor: string,
	color: string?
)
	return plain(
		id,
		"LIGHT",
		"light",
		tier,
		at,
		dur,
		{ range, peak, 1 },
		{ color or TEAL },
		"easeInOut",
		alphaC,
		{ anchor = anchor }
	)
end

local function glow(
	id: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } =
		{ count = 1, lifetime = dur / 1000, size_start = 0.35 * s, alpha_keys = SOFT(0.4, 0.6, 1) }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow (never a Star), tinted to the die colour, alpha capped ~0.65.
local function flash(id: string, at: number, dur: number, s: number, colors: { string }?)
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, colors or { PT, TEAL }, "easeOut", "decay", {
		count = 1,
		lifetime = 0.1,
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.35, 0.5, 1),
	})
end

-- Flat ring on the floor (Shockwave / RingThin / RingDash), count 1.
local function ring(
	id: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.25 * s,
		orient = FLAT.orient,
		speed = FLAT.speed,
		spread = FLAT.spread,
		att_offset = { 0, 0.2, 0 },
		alpha_keys = { { 0, 0.25 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "RING", tex, tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Tile chunks: flat HardGlow cards, four tile colours, unequal size / speed / spin (R2).
local function tiles(
	id: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	n: number,
	speed: { number },
	life: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = math.max(1, math.ceil(n * 0.55)),
		lifetime = life * 1.3,
		speed_range = speed,
		spread = 180,
		squash_keys = { { 0, 0.9 }, { 0.5, 0.9 }, { 1, 0.9 } },
		size_keys = { { 0, s }, { 0.6, 0.8 * s }, { 1, 0.3 * s } },
		alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
		rot = { 0, 360 },
		rot_speed = { -220, 220 },
		accel = { 0, -10, 0 },
		drag = 2,
		neon = false,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "L04_Chip4", tier, at, dur, s, TILE, "snap", "linearOut", t) -- r13c: plain Chip squares take the four tile colours (Tile2 art is all blue)
end

local function glints(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	speed: { number },
	life: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = math.max(1, math.ceil(n * 0.55)),
		lifetime = life * 1.4,
		speed_range = speed,
		spread = 180,
		rot = { 8, 52 },
		rot_speed = { -90, 90 },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Sparkle4", tier, at, dur, 0.5, { GOLD, GOLD, TEAL }, "linearOut", "linearOut", t)
end

-- One fixed mosaic tile slot: count 1, speed 0.01 (no drift), own att_offset, short stagger (deterministic, no random disc).
local function slot(id: string, tier: string, at: number, x: number, z: number, s: number, life: number)
	return em(id, "CORE", "HardGlow", tier, at, 300, s, TILE, "backOut", "linearOut", {
		count = 1,
		lifetime = life,
		size_start = 0.7 * s,
		speed = 0.01,
		spread = 0,
		emit_dir = "Top",
		squash = 0,
		rot = { 11, 37 },
		att_offset = { x, 1.6, z },
		alpha_keys = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } },
		neon = false,
	})
end

-- Merge row (shortcut: 9 fixed slots would be 9 emitters, cap is 6): ONE layer per row at its own z, three tiles fanned along X
-- by speed (Right, 1.5-6 studs/s, no drag) from x = -2: a 3 wide line per row, the three rows stack into the 3x3 block.
local function mrow(id: string, tier: string, at: number, z: number)
	return em(id, "CORE", "HardGlow", tier, at, 500, 1.5, TILE, "backOut", "linearOut", {
		count = 3,
		lifetime = 0.5,
		size_start = 1.0,
		speed_range = { 1.5, 6 },
		spread = 0,
		emit_dir = "Right",
		squash = 0,
		rot = { 11, 37 },
		att_offset = { -2, 1.6, z },
		alpha_keys = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } },
		neon = false,
	})
end

-- Hit beat: normal / heavy / boss grow by layers (smoke on heavy, ring B on boss) and size, never size alone.
local function hit(kind: string): { [string]: any }
	if kind == "normal" then
		return {
			dur_ms = 500,
			layers = {
				flash("hit_flash", 0, 50, 4.2, { "#FFF0F8", MAG }),
				-- r13d: one colour per emitter (a ramp blends one hue per life); hit_sparks / left_tiles traded for the cap
				tiles("hit_core", "low", 0, 500, 0.5, 5, { 6, 11 }, 0.5, { colors = { TEAL, TEAL, TEAL } }),
				tiles("hit_core_b", "full", 0, 500, 0.5, 5, { 6, 11 }, 0.5, { colors = { GOLD, GOLD, GOLD } }),
				tiles("hit_core_c", "full", 0, 500, 0.5, 5, { 6, 11 }, 0.5, { colors = { MAG, MAG, MAG } }),
				glow("hit_glow", "low", 0, 300, 3.2, { MAG, MAG, BASE }),
				-- ground decal (the edge-on emitter ring drew a horizontal needle)
				plain(
					"hit_ring",
					"RING",
					"decal",
					"full",
					0,
					220,
					{ 4.1, 1, 4.1 },
					{ TEAL, TEAL, TEAL },
					"outCubic",
					"linearOut",
					{ texture = "FxTex_Shockwave", anchor = "ground", alpha_keys = { { 0, 0.1 }, { 1, 0.9 } } }
				),
			},
		}
	elseif kind == "heavy" then
		return {
			dur_ms = 450,
			layers = {
				flash("hit_flash_heavy", 0, 60, 3.0, { PT, TEAL }),
				tiles("hit_core_heavy", "low", 0, 450, 0.7, 20, { 4, 9 }, 0.5),
				glints("hit_sparks_heavy", "full", 0, 450, 14, { 4, 9 }, 0.4),
				glow("hit_glow_heavy", "low", 0, 350, 4.2, HOT),
				ring("hit_ring_heavy", "Shockwave", "full", 0, 260, 3.4, { TEAL, TEAL, TEAL }),
				em(
					"hit_smoke",
					"SMOKE-DUST",
					"Smoke2",
					"full",
					0,
					300,
					1.0,
					{ SMK, SMK, BASE },
					"outExpo",
					"linearOut",
					{
						count = 2,
						lifetime = 0.5,
						speed = { 0.6, 1.6 },
						spread = 180,
						size_start = 0.5,
						att_offset = { 0, 0.8, 0 },
						neon = false,
					}
				),
			},
		}
	end
	return {
		dur_ms = 650,
		layers = {
			flash("hit_flash_boss", 0, 80, 4.0, { PT, TEAL }),
			tiles("hit_core_boss", "low", 0, 600, 0.9, 26, { 4, 10 }, 0.6),
			glints("hit_sparks_boss", "full", 0, 500, 30, { 4, 10 }, 0.5),
			glow("hit_glow_boss", "low", 0, 450, 5.2, HOT),
			ring("hit_rings", "Shockwave", "full", 0, 300, 6.4, { TEAL, TEAL, TEAL }),
			ring("hit_rings_b", "Shockwave", "full", 180, 300, 6.4, { MAG, MAG, MAG }),
			plain(
				"left_tiles_boss",
				"DECAL",
				"decal",
				"full",
				0,
				600,
				{ 3.2, 1, 3.2 },
				{ TEAL, MAG, GOLD },
				"outCubic",
				"linearOut",
				{
					texture = "FxTex_HardGlow",
					anchor = "ground",
				}
			),
		},
	}
end

L02.beats = {
	-- Idle (2800 loop): teal glow breathes (light + glow), a tile glints on the top, the gold snake ring glints, motes rise.
	idle = {
		dur_ms = 2800,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 2800, 3.5, 0.45, "pulse", "die"),
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2800, 3.0, HEAT, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 2,
				att_offset = { 0, 0.6, 0 },
				alpha_keys = SOFT(0.6, 0.4, 0.6),
			}),
			em("idle_glint", "CORE", "HardGlow", "low", 0, 2800, 0.9, GLINT, "easeInOut", "pulse", {
				count = 1,
				rate = 2,
				lifetime = 1.5,
				size_start = 0.6,
				squash = 0.2,
				rot = { 11, 37 },
				att_offset = { 0, 1.6, 0 },
				alpha_keys = SOFT(0.6, 0.35, 0.8),
			}),
			ring("idle_snake", "RingDash", "full", 0, 2800, 1.8, SNAKE, {
				rate = 1.5,
				count = 1,
				lifetime = 2,
				size_start = 1.5,
				rot = { 11, 37 },
				rot_speed = { 0, 0 },
				att_offset = { 0, 1.6, 0 },
				alpha_keys = SOFT(0.6, 0.35, 0.8),
			}),
			em(
				"idle_motes",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				2800,
				0.3,
				{ GOLD, GOLD, TEAL },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 1.5,
					lifetime = 2,
					speed = { 0.6, 1.2 },
					spread = 40,
					emit_dir = "Top",
					att_offset = { 0, 0.6, 0 },
					rot = { 6, 40 },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
				}
			),
		},
	},
	-- Fire (250): snake ring brightens (light + glow), a magenta tile forms above the top, teal sparks flow in, flash 200-250.
	fire = {
		dur_ms = 250,
		layers = {
			light("fire_light", "full", 0, 200, 3.0, 1.0, "easeIn", "die", GOLD),
			em("fire_core", "CORE", "HardGlow", "low", 0, 200, 2.2, { MAG, MAG, GOLD }, "backOut", "linearOut", {
				rate = 8,
				lifetime = 0.25,
				size_start = 0.7,
				squash = 0.5,
				speed = { 1.5, 2.5 },
				spread = 6,
				emit_dir = "Top",
				rot = { 11, 37 },
				att_offset = { 0, 1.6, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.6, 0.15 }, { 1, 0.7 } },
			}),
			em(
				"fire_sparks",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				200,
				0.5,
				{ TEAL, TEAL, GOLD },
				"linearOut",
				"linearOut",
				{
					rate = 16,
					lifetime = 0.3,
					speed = { 3, 5 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 1.0, 0 },
					rot = { 8, 52 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 0.7 } },
				}
			),
			glow(
				"fire_glow",
				"low",
				0,
				200,
				3.0,
				{ GOLD, GOLD, BASE },
				{ size_start = 1.0, att_offset = { 0, 1.0, 0 } }
			),
			flash("fire_flash", 200, 50, 1.8, { PG, GOLD }),
		},
	},
	-- Flight (200 -> 533): spinning four-colour Chip tile + gold rim, ribbon + tile chips left behind (unlocked, Back only),
	-- teal halo, gold glints. Windows 0 -> beat; non-spark sizes <= 1.6 (head-size rule, Layers.travelScale).
	flight = {
		dur_ms = 533,
		layers = {
			-- spinning tile (720 deg/s = 360 per 0.5 s) cycling teal -> magenta -> gold -> indigo
			-- Tile3 chevron is drawn tilted ~20 deg: rot -20 counter-rotates it so it points along the flight (VelocityParallel + aim)
			em("flight_core", "CORE", "L05_Tile4", "low", 0, 533, 1.0, { "#FFE3F2", "#FFE3F2" }, "snap", "linearOut", {
				count = 1,
				lifetime = 0.533,
				size_start = 1.0,
				squash = 0,
				speed_range = { 0.3, 0.8 },
				spread = 2,
				emit_dir = "Front",
				orient = "VelocityParallel",
				aim = true,
				locked_to_part = true,
				rot = { -25, -25 }, -- r13f: tilt ~25 deg like the sheet
				rot_speed = { 0, 0 },
				alpha_keys = { { 0, 0 }, { 0.7, 0 }, { 1, 0 } },
				neon = true, -- r13d: sprite carries its own colour; the old pink/gold ramp tinted the rim red
			}),
			em("flight_ribbon", "SPARKS", "StreakRev", "full", 0, 533, 2.6, GLINT, "linearOut", "linearOut", {
				rate = 40,
				count = 1,
				lifetime = 0.2,
				size_keys = { { 0, 3.4 }, { 1, 0.2 } },
				speed = { 1, 3 },
				spread = 4,
				squash = -0.45,
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Front",
				att_offset = { 0, 0, 2.9 },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			em("flight_scatter", "TRAIL", "Chip", "full", 0, 533, 0.45, { TEAL, TEAL, TEAL }, "snap", "linearOut", {
				rate = 16,
				count = 1,
				lifetime = 0.35,
				speed = { 0.4, 1.2 },
				spread = 30,
				emit_dir = "Back",
				squash = 0.1,
				rot = { 0, 360 },
				rot_speed = { -200, 200 },
				size_keys = { { 0, 0.45 }, { 1, 0.2 } },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_scatter_b", "TRAIL", "Chip", "full", 0, 533, 0.45, { MAG, GOLD, GOLD }, "snap", "linearOut", {
				rate = 16,
				count = 1,
				lifetime = 0.35,
				speed = { 0.4, 1.2 },
				spread = 30,
				emit_dir = "Back",
				squash = 0.1,
				rot = { 0, 360 },
				rot_speed = { -200, 200 },
				size_keys = { { 0, 0.6 }, { 1, 0.2 } },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_glow", "GLOW", "SoftGlow", "full", 0, 533, 1.3, { MAG, GOLD_C, BASE }, "linearOut", "linear", {
				rate = 10,
				count = 1,
				lifetime = 0.3,
				size_start = 1.0,
				locked_to_part = true,
				alpha_keys = SOFT(0.9, 0.9, 1),
			}),
			em(
				"flight_sparks",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				533,
				0.4,
				{ GOLD, GOLD, TEAL },
				"linearOut",
				"linearOut",
				{
					rate = 10,
					count = 1,
					lifetime = 0.4,
					speed = { 1.5, 3.5 },
					spread = 40,
					emit_dir = "Back",
					rot = { 8, 52 },
				}
			),
		},
	},
	hit = { normal = hit("normal"), heavy = hit("heavy"), boss = hit("boss") },
	-- Abilities (board full, 15 cells). All wired from the board (no server marker): see emitter_build.md.
	ability = {
		-- 1 board_on: played ONCE at the cell of the die that filled the board (board centre when unknown).
		{
			name = "board_on",
			dur_ms = 900,
			layers = {
				tx("on_tag", 0, 900, "+60% DMG", PG, "die", 0.8, 3.6),
				tx("on_tag2", 0, 900, "+25% SPD", PG, "die", 1.6, 3.6),
				flash("on_flash", 0, 150, 2.6),
				ring("on_ring", "Shockwave", "low", 0, 700, 9.0, { TEAL, TEAL, TEAL }, {
					size_start = 0.5,
					alpha_keys = { { 0, 0.2 }, { 1, 1 } },
				}),
				ring("on_snake", "RingDash", "full", 100, 700, 4.6, SNAKE, {
					size_start = 1.0,
					rot = { 11, 37 },
					rot_speed = { 90, 200 },
					att_offset = { 0, 0.4, 0 },
					alpha_keys = { { 0, 0.15 }, { 1, 0.8 } },
				}),
				glow("on_glow", "low", 0, 600, 3.6, HEAT, { att_offset = { 0, 0.9, 0 } }),
				plain("on_tint", "SCREEN", "screen", "full", 0, 250, { 0.25, 0.1, 0.25 }, { TEAL }, "pulse", "pulse"),
			},
		},
		-- 2 board_cell: played on EACH of the 15 dice, delayed by the wiring (distance from the trigger cell / 12 studs per s).
		{
			name = "board_cell",
			dur_ms = 700,
			layers = {
				light("cell_light", "full", 0, 600, 4.5, 1.8, "pulse", "die"),
				em("on_tiles", "CORE", "HardGlow", "low", 0, 500, 6.0, { TEAL, MAG, GOLD }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 4.0,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					att_offset = { 0, 0.3, 0 },
					alpha_keys = SOFT(0.15, 0.25, 1),
					neon = true,
				}),
				glow(
					"cell_glow",
					"low",
					0,
					500,
					5.2,
					HEAT,
					{ att_offset = { 0, 0.9, 0 }, alpha_keys = SOFT(0.1, 0.3, 1) }
				),
				glints("cell_sparks", "full", 0, 300, 12, { 2, 6 }, 0.3, { att_offset = { 0, 0.8, 0 } }),
			},
		},
		-- 3 board_held (loop 2000): on each die while the board is full; start once, cancel on board_off.
		{
			name = "board_held",
			dur_ms = 2000,
			loop = true,
			layers = {
				light("held_light", "full", 0, 2000, 3.5, 0.9, "pulse", "die"),
				em("held_glow", "GLOW", "SoftGlow", "low", 0, 2000, 2.6, HEAT, "easeInOut", "pulse", {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					size_start = 2.2,
					att_offset = { 0, 0.6, 0 },
					alpha_keys = SOFT(0.4, 0.3, 0.4),
				}),
				ring("held_edge", "RingThin", "low", 0, 2000, 3.6, { TEAL, MAG, TEAL }, {
					count = 1, -- burst at t=0 so the loop reads from frame 0 (rate alone starts ~330 ms late)
					rate = 1.5,
					lifetime = 2,
					size_start = 3.4,
					rot = { 11, 37 },
					neon = false, -- additive stacking blew the ring out to white
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.15 }, { 1, 0.3 } }, -- start == end: seamless wrap
				}),
				ring("held_snake", "RingDash", "full", 0, 2000, 2.4, SNAKE, {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					size_start = 1.8,
					rot = { 14, 44 },
					rot_speed = { 0, 0 },
					att_offset = { 0, 1.6, 0 },
					alpha_keys = SOFT(0.1, 0.2, 0.9),
				}),
				em(
					"held_motes",
					"SPARKS",
					"Sparkle4",
					"full",
					0,
					2000,
					0.3,
					{ GOLD, GOLD, TEAL },
					"linearOut",
					"linearOut",
					{
						count = 1,
						rate = 1.5,
						lifetime = 2,
						speed = { 0.6, 1.2 },
						spread = 30,
						emit_dir = "Top",
						att_offset = { 0, 0.6, 0 },
						rot = { 6, 40 },
						alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
					}
				),
			},
		},
		-- 4 board_off: played on each die when a cell empties (cancel board_held first): edge and glow fade, sparks fall.
		{
			name = "board_off",
			dur_ms = 450,
			layers = {
				light("off_light", "full", 0, 400, 3.5, 0.9, "linearOut", "die"),
				ring("off_edge", "RingThin", "low", 0, 420, 4.6, { TEAL, MAG, MAG }, {
					size_start = 3.2,
					alpha_keys = { { 0, 0.05 }, { 1, 1 } },
				}),
				glow(
					"off_glow",
					"low",
					0,
					420,
					3.6,
					HEAT,
					{ att_offset = { 0, 0.6, 0 }, alpha_keys = SOFT(0.15, 0.4, 1) }
				),
				glints(
					"off_sparks",
					"full",
					0,
					400,
					14,
					{ 1, 3 },
					0.4,
					{ accel = { 0, -8, 0 }, spread = 90, att_offset = { 0, 0.6, 0 } }
				),
			},
		},
	},
	-- Merge (800): nine tiles snap in to the top, sparks, flare, ground ring, light pillar of rays, teal tint (dust dropped: cap).
	merge = {
		dur_ms = 800,
		layers = {
			glints("merge_sparks", "full", 0, 500, 14, { 3, 7 }, 0.5),
			flash("merge_flare", 0, 200, 3.4, { PG, GOLD }),
			ring("merge_ring", "Shockwave", "low", 0, 400, 4.0, { TEAL, TEAL, GOLD }),
			mrow("merge_tiles", "low", 0, -1.7),
			mrow("merge_tiles_b", "full", 40, 0),
			mrow("merge_tiles_c", "full", 80, 1.7),
			plain("merge_tint", "SCREEN", "screen", "full", 0, 250, { 0.25, 0.05, 0.25 }, { TEAL }, "pulse", "pulse"),
		},
	},
	-- Summon (400): four corner tiles slide in and lock, ring, gold sparks, teal glow and light.
	summon = {
		dur_ms = 400,
		layers = {
			slot("sum_tiles", "low", 0, -1.1, -1.1, 1.4, 0.4),
			slot("sum_tiles_b", "full", 30, 1.1, -1.1, 1.4, 0.4),
			slot("sum_tiles_c", "full", 60, -1.1, 1.1, 1.4, 0.4),
			slot("sum_tiles_d", "full", 90, 1.1, 1.1, 1.4, 0.4),
			ring("sum_ring", "Shockwave", "full", 0, 400, 3.2, { TEAL, TEAL, GOLD }),
			glow("sum_glow", "low", 0, 400, 3.0, HEAT, { att_offset = { 0, 0.9, 0 } }),
		},
	},
}

return L02
