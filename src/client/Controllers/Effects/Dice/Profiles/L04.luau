--!strict
-- L04 Meridian (Legendary), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (the +40% damage,
-- +15% speed and the row-full test are server-side; nothing here gates a reward or damage). Source: spec L04-meridian.md +
-- _work_vfx\dice\L04\study.json, emitter_build.md. Zero meshes: the horizon blade is an aimed Streak, the diamond is a Star4,
-- horizon lines are camera-facing Streaks (horizontal), rings/bars/leftover are ground decals, the row line is a beam.
-- Palette: champagne body #F4E9C8, gold #E8B93C, glow #FFD76A, pale spark #FFF6D8 (never #FFFFFF), deep gold under-layer.
-- Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, flight head locked_to_part only.
local L04 = {}

local PALE, GLOW, GOLD, DEEP, ASH = "#FFF6D8", "#FFD76A", "#E8B93C", "#A8741A", "#9AA0A8"
local RAMP = { PALE, GLOW, GOLD } -- core / diamond / sparks
local LINE = { GLOW, GOLD, GOLD } -- horizon streaks
local HEAT = { GLOW, GOLD, DEEP } -- glow: ends deep gold so it reads on bright ground
local HOT = { GLOW, GOLD, ASH } -- heavy / boss glow: ends warm grey (stands in for the dropped smoke)

L04.schema = 2
L04.id = "L04"
L04.name = "Dream Rail"
L04.palette = { hot = GLOW, mid = GOLD, cool = DEEP }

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

-- Non-emitter layer (decal, beam, light, screen): size = size_studs, anchor optional.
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
)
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

local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies flat

-- Flat ground decal (ring, bar, leftover line).
local function dc(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	alphaC: string,
	o: { [string]: any }?
)
	local t: { [string]: any } = { texture = "FxTex_" .. tex, anchor = "ground" }
	for k, v in o or {} do
		t[k] = v
	end
	return plain(id, role, "decal", tier, at, dur, { s, 1, s }, colors, "outCubic", alphaC, t)
end

-- Light on the die or the projectile: range, peak brightness.
local function light(
	id: string,
	tier: string,
	at: number,
	dur: number,
	range: number,
	peak: number,
	alphaC: string,
	anchor: string
)
	return plain(
		id,
		"LIGHT",
		"light",
		tier,
		at,
		dur,
		{ range, peak, 1 },
		{ GLOW },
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
local function flash(id: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = { count = 1, lifetime = 0.1, size_start = 0.5 * s, alpha_keys = SOFT(0.35, 0.5, 1) }
	if id:sub(1, 4) == "hit_" then -- impact flash is the ray starburst (radial, symmetric: no orientation)
		t.texture, t.lifetime, t.size_start = "FxTex_L03_Rays2", 0.18, 0.8 * s
	end
	for k, v in o or {} do
		t[k] = v
	end
	return em(
		id,
		"FLASH",
		"SoftGlow",
		"low",
		at,
		dur,
		s,
		(t.colors or { PALE, GLOW }) :: { string },
		"easeOut",
		"decay",
		t
	)
end

-- The gold diamond: Star4 with unequal spin so it never reads as an equal-armed plus.
local function diamond(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000 + 0.05,
		size_start = 0.4 * s,
		rot = { 8, 38 },
		rot_speed = { -40, -15 },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "Star4", tier, at, dur, s, { GOLD, GOLD, DEEP }, "outCubic", "linearOut", t)
end

-- Horizon line burst: camera-facing Streaks are horizontal lines; they fly outward (dir = emit_dir or all around).
local function lines(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	size: number,
	speed: { number },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = math.max(1, math.ceil(n * 0.55)),
		lifetime = dur / 1000,
		speed_range = speed,
		spread = 180,
		squash = 0.35,
		size_start = 0.5 * size,
		alpha_keys = { { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "Streak", tier, at, dur, size, LINE, "outCubic", "linearOut", t)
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
	return em(id, "SPARKS", "Sparkle4", tier, at, dur, 0.5, RAMP, "linearOut", "linearOut", t)
end

-- Hit lines: thin (squash 0.5, R17) and X-only (emit_dir Left/Right, narrow spread): horizon lines, not confetti.
local HL = { squash = 0.5, spread = 8, emit_dir = "Left" }
local HR = { squash = 0.5, spread = 8, emit_dir = "Right" }

-- Hit beat. p = { dur, flash, flashMs, core, glow, glowMs, ring, sparks, sparksLife }: normal / heavy / boss grow clearly.
local function hit(kind: string): { [string]: any }
	if kind == "normal" then
		return {
			dur_ms = 500,
			layers = {
				flash("hit_flash", 0, 50, 2.0),
				lines("hit_core", "low", 0, 200, 3, 1.3, { 8, 12 }, HL),
				lines("hit_core_r", "full", 0, 200, 3, 1.3, { 8, 12 }, HR),
				glints("hit_sparks", "full", 0, 350, 5, { 3, 8 }, 0.35),
				glow("hit_glow", "low", 0, 300, 3.4, HEAT),
				dc("hit_ring", "RING", "Shockwave", "full", 0, 220, 3.4, { GLOW, GLOW, GLOW }, "linearOut", {
					alpha_keys = { { 0, 0.1 }, { 1, 1 } },
				}),
			},
		}
	elseif kind == "heavy" then
		return {
			dur_ms = 450,
			layers = {
				flash("hit_flash_heavy", 0, 60, 2.2),
				lines("hit_core_heavy", "low", 0, 220, 5, 1.8, { 6, 10 }, HL),
				lines("hit_core_heavy_r", "full", 0, 220, 5, 1.8, { 6, 10 }, HR),
				glints("hit_sparks_heavy", "full", 0, 450, 9, { 4, 9 }, 0.4),
				glow("hit_glow_heavy", "low", 0, 350, 4.6, HOT),
				dc("hit_ring_heavy", "RING", "Shockwave", "full", 0, 260, 5.0, { GLOW, GLOW, GLOW }, "linearOut", {
					alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				}),
			},
		}
	end
	return {
		dur_ms = 650,
		layers = {
			flash("hit_flash_boss", 0, 80, 2.8),
			lines("hit_sweep", "low", 0, 300, 7, 2.0, { 5, 10 }, { emit_dir = "Left", spread = 22, squash = 0.2 }),
			lines("hit_sweep_r", "low", 0, 300, 7, 2.0, { 5, 10 }, { emit_dir = "Right", spread = 22, squash = 0.2 }),
			glints("hit_sparks_boss", "full", 0, 500, 20, { 4, 10 }, 0.5),
			glow("hit_glow_boss", "full", 0, 450, 5.6, HOT),
			dc("hit_rings", "RING", "Shockwave", "full", 0, 480, 7.0, { GLOW, GLOW, GLOW }, "linearOut", {
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
			}),
			dc("hit_line_boss", "DECAL", "Streak", "full", 0, 300, 8.0, { GOLD, GOLD, GOLD }, "linearOut"),
		},
	}
end

L04.beats = {
	-- Idle (2600 loop): the band breathes (light + glow), the diamond floats 1.8 above the top, streaks drift, motes rise.
	idle = {
		dur_ms = 2600,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 2600, 4.0, 0.55, "pulse", "die"),
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2600, 3.0, { GOLD, GOLD, DEEP }, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 2,
				att_offset = { 0, -1.4, 0 },
				alpha_keys = SOFT(0.8, 0.55, 0.8),
			}),
			em("idle_diamond", "CORE", "Star4", "low", 0, 2600, 0.6, { GOLD, GOLD, DEEP }, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 0.5,
				rot = { 8, 38 },
				rot_speed = { 0, 0 },
				att_offset = { 0, 1.8, 0 },
				alpha_keys = SOFT(0.4, 0.25, 0.4),
			}),
			em("idle_streak", "SPARKS", "Streak", "full", 0, 2600, 1.6, LINE, "linearOut", "linearOut", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				speed = 2,
				spread = 4,
				squash = 0.35,
				emit_dir = "Right",
				att_offset = { -1.5, -1.4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			em("idle_motes", "SPARKS", "Sparkle4", "full", 0, 2600, 0.3, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				speed = { 0.6, 1.2 },
				spread = 20,
				emit_dir = "Top",
				att_offset = { 0, 0.3, 0 },
				rot = { 6, 40 },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
		},
	},
	-- Fire (250): band flares, the diamond stretches, a line of light gathers toward the front, flash at launch (200-250).
	fire = {
		dur_ms = 250,
		layers = {
			light("fire_light", "full", 0, 200, 3.0, 1.2, "easeIn", "die"),
			diamond("fire_diamond", "low", 0, 200, 0.9, { lifetime = 0.18, att_offset = { 0, 1.8, 0 } }),
			em("fire_gather", "SPARKS", "Streak", "full", 0, 200, 1.2, LINE, "linearOut", "linearOut", {
				rate = 20,
				lifetime = 0.3,
				speed = { 3, 5 },
				squash = 0.35,
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, -1.0, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 0.7 } },
			}),
			glow("fire_glow", "low", 0, 200, 3.0, HEAT, { size_start = 1.0, att_offset = { 0, -1.0, 0 } }),
			flash("fire_flash", 200, 50, 1.2, { colors = { GLOW, GOLD } }),
		},
	},
	-- Flight (200 -> 533): solid horizon-blade lozenge (aimed, stretched HardGlow) + continuous tapered gold trail (world space)
	-- + halo + glints at both sides. Windows 0 -> beat; non-spark sizes <= 1.5 (head-size rule, Layers.travelScale).
	flight = {
		dur_ms = 533,
		layers = {
			em("flight_core", "CORE", "L03_Blade2", "low", 0, 533, 1.5, { PALE, GLOW, GOLD }, "easeOut", "linearOut", {
				rate = 20,
				count = 1,
				lifetime = 0.14,
				size_start = 1.5, -- sprite is the lozenge (4.5:1, nose +X): no squash; head-size cap 1.5
				speed = { 0.3, 0.8 },
				spread = 2,
				squash = 0,
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Front",
				locked_to_part = true,
				alpha_keys = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			}),
			em("flight_trail", "SPARKS", "Streak", "low", 0, 533, 2.0, HEAT, "linearOut", "linearOut", {
				rate = 30,
				count = 1,
				lifetime = 0.5,
				size_start = 2.0,
				speed = { 1, 3 },
				spread = 3,
				squash = -0.1,
				att_offset = { 0, 0, 1.8 },
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Front",
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
			em("flight_glow", "GLOW", "SoftGlow", "full", 0, 533, 1.5, HEAT, "linearOut", "linear", {
				rate = 14,
				count = 1,
				lifetime = 0.3,
				size_start = 1.5,
				locked_to_part = true,
				alpha_keys = SOFT(0.45, 0.6, 1),
			}),
			em("flight_sparks", "SPARKS", "Streak", "full", 0, 533, 1.4, LINE, "linearOut", "linearOut", {
				rate = 18, -- side streaks above/below the lozenge (sheet)
				count = 1,
				lifetime = 0.4,
				size_start = 1.4,
				speed = { 0.8, 1.8 },
				spread = 6,
				squash = -0.9,
				att_offset = { 0, 0.25, 0 },
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Left",
				alpha_keys = { { 0, 0.5 }, { 0.6, 0.7 }, { 1, 1 } },
			}),
			em("flight_sparks_r", "SPARKS", "Streak", "full", 0, 533, 1.4, LINE, "linearOut", "linearOut", {
				rate = 18, -- side streaks above/below the lozenge (sheet)
				count = 1,
				lifetime = 0.4,
				size_start = 1.4,
				speed = { 0.8, 1.8 },
				spread = 6,
				squash = -0.9,
				att_offset = { 0, -0.25, 0 },
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Right",
				alpha_keys = { { 0, 0.5 }, { 0.6, 0.7 }, { 1, 1 } },
			}),
			light("flight_light", "full", 0, 533, 3.0, 0.6, "easeInOut", "projectile"),
		},
	},
	hit = { normal = hit("normal"), heavy = hit("heavy"), boss = hit("boss") },
	-- Abilities (row fill). All are wired from the board (no server event): see emitter_build.md.
	ability = {
		-- 1 row_activate: played once at the die that completed the row (ctx.from/to = the row ends for the beam).
		{
			name = "row_activate",
			dur_ms = 900,
			layers = {
				tx("act_tag", 0, 900, "+40% DMG", GLOW, "die", 0.8, 3.6),
				flash("act_flash", 0, 100, 3.6, { lifetime = 0.15 }),
				plain("act_run", "TRAIL", "beam", "low", 0, 800, { 1.0, 1.0, 1.0 }, { GLOW }, "linearOut", "snap"),
				em(
					"act_edge",
					"RING",
					"RingThin",
					"full",
					0,
					800,
					6.5,
					{ GLOW, GOLD, GOLD },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.8,
						orient = FLAT.orient,
						speed = FLAT.speed,
						spread = FLAT.spread,
						att_offset = { 0, 0.2, 0 },
					}
				),
				glow("act_glow", "low", 0, 700, 4.2, HEAT, { att_offset = { 0, 0.9, 0 } }),
				plain(
					"act_tint",
					"SCREEN",
					"screen",
					"full",
					300,
					250,
					{ 0.25, 0.1, 0.25 },
					{ GLOW },
					"pulse",
					"pulse"
				),
			},
		},
		-- 2 row_cell: played on EACH of the 5 dice, staggered 100 ms by the wiring (the head reaching it): glow pop, bar, glints.
		{
			name = "row_cell",
			dur_ms = 700,
			layers = {
				glow("act_peak_glow", "low", 0, 500, 5.8, HEAT, { count = 1, att_offset = { 0, 0.9, 0 } }),
				dc("act_peak", "DECAL", "SoftGlow", "low", 0, 500, 6.0, HEAT, "linearOut"),
				dc("act_bar", "RING", "Streak", "full", 200, 500, 5.0, { GOLD, GOLD, GOLD }, "linearOut"),
				glints("act_sparks", "full", 0, 450, 6, { 2, 5 }, 0.45, {
					size_start = 1.0,
					size_studs = { 1.2, 1.2, 1.2 },
					alpha_keys = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
					att_offset = { 0, 0.6, 0 },
				}),
			},
		},
		-- 3 row_held (loop 1800): each buffed die: run line along the row, light, two band studs pulse, rising motes.
		{
			name = "row_held",
			dur_ms = 1800,
			loop = true,
			layers = {
				plain("held_run", "TRAIL", "beam", "low", 0, 1800, { 1.2, 1.2, 1.2 }, { GLOW }, "pulse", "snap"),
				light("held_light", "full", 0, 1800, 3.5, 0.8, "pulse", "die"),
				em("held_studs", "CORE", "Star4", "low", 0, 1800, 2.4, { GLOW, GOLD, GOLD }, "outCubic", "linearOut", {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					size_start = 2.0,
					neon = false,
					rot = { 8, 38 },
					rot_speed = { 0, 0 },
					att_offset = { -1.6, 0.9, 0 },
					alpha_keys = SOFT(0.15, 0.1, 0.6),
				}),
				em(
					"held_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					1800,
					1.8,
					{ GLOW, GOLD, DEEP },
					"outCubic",
					"snap",
					{ count = 1, rate = 1.5, lifetime = 2, size_start = 1.8, alpha_keys = SOFT(0.4, 0.5, 0.7) }
				),
				em(
					"held_studs_r",
					"CORE",
					"Star4",
					"full",
					0,
					1800,
					2.4,
					{ GLOW, GOLD, GOLD },
					"outCubic",
					"linearOut",
					{
						count = 1,
						rate = 1.5,
						lifetime = 2,
						size_start = 2.0,
						neon = false,
						rot = { 14, 44 },
						rot_speed = { 0, 0 },
						att_offset = { 1.6, 0.9, 0 },
						alpha_keys = SOFT(0.15, 0.1, 0.6),
					}
				),
				em("held_motes", "SPARKS", "Sparkle4", "full", 0, 1800, 0.3, RAMP, "linearOut", "linearOut", {
					rate = 2,
					lifetime = 1.5,
					speed = { 0.6, 1.2 },
					spread = 20,
					emit_dir = "Top",
					rot = { 6, 40 },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
				}),
			},
		},
		-- 4 row_break: a die in the row was sold or merged (ctx.from/to = the two halves' ends); the line snaps, light dims.
		{
			name = "row_break",
			dur_ms = 450,
			layers = {
				plain("deact_run", "TRAIL", "beam", "low", 0, 300, { 0.5, 0.5, 0.5 }, { GOLD }, "linearOut", "snap"),
				light("deact_light", "full", 0, 300, 3.5, 0.8, "linearOut", "die"),
				flash("deact_flash", 0, 200, 2.2, { lifetime = 0.2, colors = { GLOW, GOLD } }),
				tx("deact_tag", 0, 450, "ROW", ASH, "die", 0.4),
				glints(
					"deact_sparks",
					"low",
					0,
					300,
					12,
					{ 1, 3 },
					0.35,
					{ accel = { 0, -8, 0 }, spread = 90, size_studs = { 2.5, 2.5, 2.5 } }
				),
			},
		},
		-- 5 boost_shot: a shot whose record carries Bm > 1 (wiring plays it on the projectile part for the flight window).
		{
			name = "boost_shot",
			dur_ms = 333,
			layers = {
				em(
					"boost_glow",
					"GLOW",
					"SoftGlow",
					"low",
					0,
					333,
					5.5,
					{ GLOW, GOLD, DEEP },
					"linearOut",
					"linearOut",
					{
						count = 1,
						rate = 14,
						lifetime = 0.35,
						size_start = 3.0,
						locked_to_part = true,
						neon = false,
						alpha_keys = SOFT(0.55, 0.65, 1),
					}
				),
				em(
					"flight_motes",
					"SPARKS",
					"Streak",
					"low",
					0,
					333,
					2.6,
					{ GLOW, GOLD, GOLD },
					"linearOut",
					"linearOut",
					{
						count = 1,
						rate = 14,
						lifetime = 0.4,
						size_start = 1.8,
						speed = { 3, 6 },
						spread = 8,
						squash = -0.8,
						orient = "VelocityParallel",
						emit_dir = "Left",
						neon = false,
						alpha_keys = { { 0, 0.2 }, { 1, 1 } },
					}
				),
				em(
					"flight_motes_r",
					"SPARKS",
					"Streak",
					"full",
					0,
					333,
					2.6,
					{ GLOW, GOLD, GOLD },
					"linearOut",
					"linearOut",
					{
						count = 1,
						rate = 14,
						lifetime = 0.4,
						size_start = 1.8,
						speed = { 3, 6 },
						spread = 8,
						squash = -0.8,
						orient = "VelocityParallel",
						emit_dir = "Right",
						neon = false,
						alpha_keys = { { 0, 0.2 }, { 1, 1 } },
					}
				),
			},
		},
	},
	-- Merge (800): sparks, flare, ground ring, horizon band sweeping out both sides, rising pillar rays, tint (dust dropped: cap).
	merge = {
		dur_ms = 800,
		layers = {
			glints("merge_sparks", "full", 0, 500, 14, { 3, 7 }, 0.5),
			flash("merge_flare", 0, 200, 3.4),
			dc("merge_ring", "RING", "Shockwave", "low", 0, 400, 6.0, { GLOW, GLOW, GOLD }, "linearOut"),
			lines("merge_band", "low", 0, 500, 2, 5.5, { 0.01, 0.02 }, {
				spread = 0,
				size_start = 0.8,
				att_offset = { 0, 0.8, 0 },
				size_keys = { { 0, 0.8 }, { 0.5, 5.5 }, { 1, 5.5 } },
			}),
			em("merge_pillar", "GLOW", "Streak", "full", 0, 800, 2.4, LINE, "easeOut", "linearOut", {
				count = 2,
				lifetime = 0.8,
				speed = { 2, 5 },
				spread = 14,
				squash = -0.5,
				orient = "VelocityParallel",
				emit_dir = "Top",
			}),
			plain("merge_tint", "SCREEN", "screen", "full", 0, 250, { 0.25, 0.05, 0.25 }, { GLOW }, "pulse", "pulse"),
		},
	},
	-- Summon (450): a line of gold draws across, the diamond drops into place (backOut), ring, glints, glow, light.
	summon = {
		dur_ms = 450,
		layers = {
			lines("sum_band", "low", 0, 280, 2, 4.0, { 0.01, 0.02 }, {
				spread = 0,
				lifetime = 0.28,
				att_offset = { 0, 0.8, 0 },
				size_keys = { { 0, 0.6 }, { 0.5, 4.0 }, { 1, 1.5 } },
			}),
			diamond("sum_diamond", "full", 100, 250, 1.6, { lifetime = 0.28, att_offset = { 0, 1.8, 0 } }),
			dc("sum_ring", "RING", "Shockwave", "full", 0, 320, 3.6, { GLOW, GLOW, GOLD }, "linearOut", {
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			glints("sum_sparks", "full", 0, 320, 8, { 2, 5 }, 0.32),
			glow("sum_glow", "low", 0, 350, 3.0, HEAT, { att_offset = { 0, 0.9, 0 } }),
			light("sum_light", "full", 0, 400, 3.0, 1.2, "linearOut", "die"),
		},
	},
}

return L04
