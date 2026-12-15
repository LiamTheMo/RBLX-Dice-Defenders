--!strict
-- L04 Pillar (Legendary), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (+15% speed, +100% vs
-- Brutes and Bosses, the column-full test; nothing here gates a reward or damage). Source: spec L04-pillar.md +
-- _work_vfx\dice\L04\study.json, emitter_build.md. Zero meshes: the column bolt is an upright Streak (VelocityParallel, emit Top),
-- the stone cap and chips are squashed HardGlow, rays are vertical Streaks, rings are flat RingThin / ground decals, the column
-- line is a beam. Palette: stone #DDE6EE, blue #9CC8EA, glow #D6F2FF, shadow #5F86A8, smoke #9AA0A8 (never #FFFFFF).
-- Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, flight head locked_to_part only.
local L04 = {}

local STONE, HI, GLOW, SHADOW, SMOKE = "#DDE6EE", "#9CC8EA", "#D6F2FF", "#5F86A8", "#9AA0A8"
local RAMP = { GLOW, HI, SHADOW } -- glints
local CHIP = { STONE, HI, SHADOW } -- stone chips and the cap
local BEAM = { GLOW, HI, HI } -- vertical streaks
local HEAT = { GLOW, HI, SHADOW } -- glow: ends deep blue so it reads on bright ground
local HOT = { GLOW, HI, SMOKE } -- heavy / boss glow: ends neutral grey (stands in for the dropped smoke)

L04.schema = 2
L04.id = "L04"
L04.name = "Sky Spire"
L04.palette = { hot = GLOW, mid = HI, cool = SHADOW }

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

-- The column line: ONE beam from ctx.from to ctx.to (the two column ends; the wiring passes cap-height points). Width in studs,
-- sizeC pulse (appears and fades), outCubic (rises, then holds: pair with hold) or linearOut (drops). No ends = plays nothing.
local function beam(
	id: string,
	tier: string,
	at: number,
	dur: number,
	w: number,
	color: string,
	sizeC: string,
	hold: boolean?
)
	return plain(id, "TRAIL", "beam", tier, at, dur, { w, w, w }, { color }, sizeC, "snap", { hold = hold })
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
local function flash(id: string, at: number, dur: number, s: number)
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, { HI, HI }, "easeOut", "decay", {
		count = 1,
		lifetime = 0.1,
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.65, 0.75, 1),
	})
end

-- Vertical streak: orient VelocityParallel + emit Top stands the sprite up (a column of light).
local function column(
	id: string,
	role: string,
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
		speed = { 3, 5 },
		spread = 8,
		squash = -0.5,
		orient = "VelocityParallel",
		emit_dir = "Top",
		size_start = 0.4 * s,
		alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	local tex = t.tex or "Streak"
	t.tex = nil
	return em(id, role, tex, tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Stone chips: chunky squashed HardGlow, thrown up and falling (unequal rot, never exactly 0 / 90).
local function chips(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	s: number,
	speed: { number },
	life: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = math.max(1, math.ceil(n * 0.55)),
		lifetime = life * 1.3,
		speed_range = speed,
		spread = 70,
		emit_dir = "Top",
		accel = { 0, -22, 0 },
		drag = 1,
		squash_keys = { { 0, 0.25 }, { 0.5, 0.35 }, { 1, 0.2 } },
		size_keys = { { 0, s }, { 1, 0.35 * s } },
		rot = { 11, 300 },
		alpha_keys = { { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } },
		neon = false,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "L04_Chip4", tier, at, dur, s, CHIP, "snap", "linearOut", t) -- r13c: square chip, the HardGlow oval read as a cream blob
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

-- Hit beat: normal / heavy / boss grow clearly (rays only on Brute and Boss, never on a Grunt).
local function hit(kind: string): { [string]: any }
	if kind == "normal" then
		return {
			dur_ms = 500,
			layers = {
				flash("hit_flash", 0, 50, 0.5),
				chips(
					"hit_core",
					"low",
					0,
					450,
					7,
					0.4,
					{ 9, 14 },
					0.5,
					{ drag = 0.6, colors = { HI, HI, SHADOW }, squash_keys = { { 0, 0.8 }, { 0.5, 0.8 }, { 1, 0.8 } } }
				),
				glints("hit_sparks", "full", 0, 350, 8, { 3, 8 }, 0.35),
				glow("hit_glow", "low", 0, 300, 3.4, HEAT),
				dc("hit_ring", "RING", "Shockwave", "full", 0, 220, 4.2, { HI, HI, HI }, "linearOut", {
					alpha_keys = { { 0, 0.2 }, { 1, 1 } },
				}),
				column(
					"hit_spike_n",
					"GLOW",
					"full",
					0,
					220,
					1.2,
					{ HI, HI, HI },
					{ count = 2, speed = { 4, 8 }, spread = 30 }
				), -- sheet: blue light spike on every hit
			},
		}
	elseif kind == "heavy" then
		return {
			dur_ms = 500,
			layers = {
				flash("hit_flash_heavy", 0, 60, 3.0),
				column(
					"hit_spike",
					"GLOW",
					"low",
					0,
					300,
					1.8,
					{ HI, HI, HI },
					{ count = 4, speed = { 4, 8 }, spread = 14 }
				),
				chips("hit_core_heavy", "low", 0, 500, 14, 1.4, { 5, 9 }, 0.5),
				glints("hit_sparks_heavy", "full", 0, 450, 14, { 4, 9 }, 0.4),
				dc(
					"hit_ring_heavy",
					"RING",
					"Shockwave",
					"full",
					0,
					260,
					4.2,
					{ HI, HI, HI },
					"linearOut",
					{ alpha_keys = { { 0, 0.3 }, { 1, 1 } } }
				),
				glow("hit_glow_heavy", "full", 0, 350, 4.6, HOT),
			},
		}
	end
	return {
		dur_ms = 650,
		layers = {
			flash("hit_flash_boss", 0, 80, 4.0),
			column(
				"hit_spike_boss",
				"GLOW",
				"low",
				0,
				350,
				2.4,
				{ HI, HI, HI },
				{ count = 4, speed = { 5, 10 }, spread = 24 }
			),
			chips("hit_core_boss", "low", 0, 550, 24, 1.7, { 4, 9 }, 0.6),
			glints("hit_sparks_boss", "full", 0, 500, 30, { 4, 10 }, 0.5),
			dc("hit_rings", "RING", "Shockwave", "full", 0, 480, 7.0, { HI, HI, HI }, "linearOut", {
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
			}),
			glow("hit_glow_boss", "full", 0, 450, 5.6, HOT),
		},
	}
end

L04.beats = {
	-- Idle (2800 loop): the groove glows faintly, the stone cap floats 1.8 above the top, a light streak rises, faint dust.
	idle = {
		dur_ms = 2800,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 2800, 4.0, 0.55, "pulse", "die"),
			em("idle_cap", "CORE", "HardGlow", "low", 0, 2800, 1.2, { HI, HI, SHADOW }, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 1.0,
				squash = 0.45,
				rot = { 0, 0 },
				rot_speed = { 0, 0 },
				att_offset = { 0, 1.8, 0 },
				alpha_keys = SOFT(0.35, 0.2, 0.35),
				neon = false,
			}),
			column("idle_groove", "GLOW", "low", 0, 2800, 1.8, BEAM, {
				rate = 1.5,
				lifetime = 2,
				speed = 0.01,
				spread = 0,
				size_start = 1.4,
				att_offset = { 0, 0.3, 0 },
				alpha_keys = SOFT(0.8, 0.55, 0.8),
			}),
			column("idle_beamlet", "SPARKS", "full", 0, 2800, 1.0, BEAM, {
				rate = 1.5,
				lifetime = 2,
				speed = { 1.2, 1.8 },
				size_start = 0.8,
				att_offset = { 0, 0.4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			em(
				"idle_dust",
				"SMOKE-DUST",
				"Dust",
				"full",
				0,
				2800,
				1.0,
				{ HI, SHADOW, SHADOW },
				"linearOut",
				"linearOut",
				{
					rate = 1.5,
					lifetime = 2,
					speed = { 0.2, 0.5 },
					spread = 60,
					size_start = 0.5,
					att_offset = { 0, -1.4, 0 },
					alpha_keys = { { 0, 0.85 }, { 0.5, 0.9 }, { 1, 1 } },
					neon = false,
				}
			),
		},
	},
	-- Fire (250): the groove blazes upward, the cap drops onto the die, inflow motes rise, flash at launch (200-250).
	fire = {
		dur_ms = 250,
		layers = {
			light("fire_light", "full", 0, 200, 3.0, 1.2, "easeIn", "die"),
			column("fire_groove", "GLOW", "low", 0, 200, 2.6, BEAM, {
				lifetime = 0.25,
				speed = 0.01,
				spread = 0,
				size_start = 1.2,
				att_offset = { 0, 0.3, 0 },
			}),
			em("fire_cap", "CORE", "HardGlow", "low", 0, 200, 1.4, CHIP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.0,
				squash = 0.3,
				rot = { 0, 0 },
				speed = { 1.4, 1.8 },
				spread = 0,
				emit_dir = "Bottom",
				att_offset = { 0, 1.8, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			em("fire_rise", "SPARKS", "Sparkle4", "full", 0, 200, 0.45, RAMP, "linearOut", "linearOut", {
				rate = 35,
				lifetime = 0.3,
				speed = { 3, 6 },
				spread = 10,
				emit_dir = "Top",
				rot = { 8, 52 },
				att_offset = { 0, -0.5, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			}),
			flash("fire_flash", 200, 50, 1.8),
		},
	},
	-- Flight (200 -> 533): an upright column of light on the head over a stone body, trail left behind (unlocked, Back only),
	-- falling chips, soft halo. The Bm > 1 motes live in the boost_shot ability.
	flight = {
		dur_ms = 533,
		layers = {
			column("flight_core", "CORE", "low", 0, 533, 0.93, { HI, HI, HI }, {
				rate = 20,
				lifetime = 0.14,
				size_start = 0.9,
				speed = { 0.2, 0.6 },
				spread = 3,
				tex = "StreakClean", -- gpt2: plain Streak drew a vertical needle ahead of the head
				squash = -0.2,
				locked_to_part = true,
				alpha_keys = { { 0, 0.97 }, { 0.7, 0.98 }, { 1, 1 } }, -- near-clear: a solid tick hid the body's groove
			}),
			em(
				"flight_body",
				"CORE",
				"L04_Column3",
				"low",
				0,
				533,
				2.0,
				{ STONE, STONE, STONE },
				"snap",
				"linearOut",
				{
					rate = 14,
					count = 1, -- full body from t = 0 (it popped in at ~90 ms)
					lifetime = 0.2,
					size_start = 2.0,
					squash = 0,
					rot = { 0, 0 }, -- r13c: frames showed rot 90 lying flat (dumbbell); 0 stands the hex pillar upright
					emit_dir = "Front", -- gpt1: column length along travel (sprite faces +X)
					speed = 1.5,
					spread = 0,
					orient = "VelocityParallel",
					aim = true,
					locked_to_part = true,
					alpha_keys = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
					neon = false,
				}
			),
			em(
				"flight_trail",
				"SPARKS",
				"StreakClean",
				"full",
				0,
				533,
				2.0,
				{ HI, HI, SHADOW },
				"linearOut",
				"linearOut",
				{
					rate = 40, -- a long blue ribbon behind the pillar (HI, not cream)
					count = 1,
					lifetime = 0.6,
					size_start = 3.0,
					speed = { 0.4, 1 },
					spread = 4,
					squash = 0,
					att_offset = { 0, 0, 0.9 },
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					alpha_keys = { { 0, 0.6 }, { 1, 1 } },
					neon = false,
				}
			),
			column("flight_groove", "CORE", "full", 0, 533, 0.4, { HI, HI, HI }, { -- the blue groove down the prism
				rate = 14,
				lifetime = 0.14,
				size_start = 0.2,
				speed = { 0.2, 0.6 },
				spread = 2,
				tex = "StreakClean",
				squash = -0.8,
				locked_to_part = true,
				alpha_keys = { { 0, 0.92 }, { 1, 1 } }, -- r13c: near-clear, the solid white tick through the head
			}),
			em(
				"flight_glow",
				"SPARKS",
				"SoftGlow",
				"full",
				0,
				533,
				2.2,
				{ "#5CC8FF", "#5CC8FF", SHADOW },
				"linearOut",
				"linear",
				{
					rate = 10,
					lifetime = 0.3,
					size_start = 1.2,
					locked_to_part = true,
					alpha_keys = SOFT(0.6, 0.7, 1),
				}
			),
			chips("flight_chips", "full", 0, 533, 1, 0.35, { 1, 2.5 }, 0.45, {
				rate = 7,
				colors = { HI, HI, SHADOW },
				spread = 40,
				emit_dir = "Bottom",
				accel = { 0, -18, 0 },
			}),
			light("flight_light", "full", 0, 533, 3.0, 0.6, "easeInOut", "projectile"),
		},
	},
	hit = { normal = hit("normal"), heavy = hit("heavy"), boss = hit("boss") },
	-- Abilities (column fill). All are wired from the board (no server event): see emitter_build.md.
	ability = {
		-- 1 column_activate: played once at the die that completed the column (ctx.from/to = the column ends for the beam).
		{
			name = "column_activate",
			dur_ms = 900,
			layers = {
				tx("act_tag", 0, 900, "+15% SPD", GLOW, "die", 0.8, 3.6),
				flash("act_flash", 0, 90, 6.5),
				beam("act_run", "low", 0, 700, 0.8, GLOW, "pulse"), -- fix 5: joins the whole column (replaces the act_run streak; cap 6)
				column("act_pillar_up", "GLOW", "low", 100, 600, 4.4, BEAM, {
					count = 2,
					lifetime = 0.6,
					speed = { 4, 7 },
					spread = 6,
					size_start = 1.4,
					rot = { 0, 0 },
					att_offset = { 0, 0.4, 0 },
				}),
				em("act_ring", "RING", "RingThin", "full", 100, 500, 5.0, { GLOW, HI, HI }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.5,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					att_offset = { 0, 0.2, 0 },
				}),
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
		-- 2 column_cell: played on EACH of the 3 dice, staggered 150 ms by the wiring (the head reaching it): glow pop, light
		-- pillar on the die, halo ring over it.
		{
			name = "column_cell",
			dur_ms = 700,
			layers = {
				glow("act_peak_glow", "low", 0, 500, 3.6, HEAT, { count = 1, att_offset = { 0, 0.9, 0 } }),
				column("act_pillar", "GLOW", "full", 0, 500, 4.0, BEAM, {
					rot = { 0, 0 },
					lifetime = 0.5,
					speed = { 3, 5 },
					att_offset = { 0, 0.4, 0 },
				}),
				em("act_halo", "RING", "RingThin", "full", 150, 500, 4.4, { GLOW, HI, HI }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.5,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					att_offset = { 0, 1.8, 0 },
				}),
			},
		},
		-- 3 column_held (loop 2000): each buffed die: run line up the column, light, groove glows, rising motes, base ring.
		{
			name = "column_held",
			dur_ms = 2000,
			loop = true,
			layers = {
				light("held_light", "full", 0, 2000, 3.5, 0.8, "pulse", "die"),
				beam("held_beam", "low", 0, 2000, 0.4, HI, "outCubic", true), -- the column line, held until cancelled (middle die carries from / to)
				column("held_run", "TRAIL", "full", 0, 2000, 3.0, { HI, HI, HI }, {
					hold = true, -- fix 5: the loop beat is not replayed for 30 s: layers must hold to the cancel
					rot = { 0, 0 },
					count = 1,
					rate = 1.5,
					lifetime = 2,
					speed = 0.01,
					spread = 0,
					size_start = 2.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = SOFT(0.3, 0.5, 0.9),
				}),
				column("held_groove", "GLOW", "low", 0, 2000, 3.6, BEAM, {
					hold = true,
					rot = { 0, 0 },
					count = 1,
					rate = 1.5,
					lifetime = 2,
					speed = 0.01,
					spread = 0,
					size_start = 2.8,
					att_offset = { 0, 0.3, 0 },
					alpha_keys = SOFT(0.7, 0.4, 0.7),
				}),
				glints("held_motes", "full", 0, 2000, 4, { 0.6, 1.2 }, 1.0, {
					hold = true,
					rate = 3,
					size_start = 1.8,
					spread = 20,
					emit_dir = "Top",
					rot = { 6, 40 },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 0.9 } },
				}),
				em("held_ring", "GLOW", "RingThin", "full", 0, 2000, 4.0, { GLOW, HI, HI }, "outCubic", "linearOut", {
					hold = true,
					count = 1,
					rate = 1.5,
					lifetime = 2,
					size_start = 2.4,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					att_offset = { 0, -1.2, 0 },
					alpha_keys = SOFT(0.3, 0.5, 0.9),
				}),
			},
		},
		-- 4 column_break: a die in the column was sold or merged (ctx.from/to = the two halves' ends); the line drops, chips fall.
		{
			name = "column_break",
			dur_ms = 450,
			layers = {
				glow("deact_light", "low", 0, 300, 3.0, HEAT, { lifetime = 0.35 }),
				beam("deact_beam", "full", 0, 350, 0.5, HI, "linearOut"), -- the column line drops (ends = the column ends)
				column(
					"deact_run",
					"TRAIL",
					"full",
					0,
					300,
					2.0,
					{ GLOW, HI, HI },
					{ rot = { 0, 0 }, lifetime = 0.3, speed = { 2, 4 }, emit_dir = "Bottom", spread = 3 }
				),
				column("deact_fall", "GLOW", "full", 0, 350, 3.5, BEAM, {
					rot = { 0, 0 },
					lifetime = 0.35,
					speed = { 2, 4 },
					emit_dir = "Bottom",
					size_start = 1.2,
					att_offset = { 0, 1.2, 0 },
				}),
				chips("deact_chips", "low", 0, 350, 8, 2.0, { 1, 3 }, 0.5, { emit_dir = "Bottom", spread = 90 }),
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
					5.0,
					{ HI, HI, SHADOW },
					"linearOut",
					"linear",
					{ -- fix 5: HI body, no near-white core
						count = 1,
						rate = 14,
						lifetime = 0.3,
						size_start = 2.0,
						locked_to_part = true,
						alpha_keys = SOFT(0.55, 0.65, 1),
					}
				),
				-- upright pillar streaks (Top) like flight_core: a sideways emit_dir made them lie flat along the ground
				column("flight_motes", "SPARKS", "low", 0, 333, 3.0, { HI, HI, HI }, {
					count = 1,
					rate = 24,
					lifetime = 0.35,
					speed = { 0.2, 0.6 },
					spread = 6,
					size_start = 2.4,
					locked_to_part = true,
					alpha_keys = { { 0, 0.2 }, { 1, 0.9 } },
				}),
				column("flight_motes_b", "SPARKS", "full", 0, 333, 2.4, { HI, HI, HI }, {
					count = 1,
					rate = 10,
					lifetime = 0.35,
					speed = { 0.2, 0.6 },
					spread = 10,
					size_start = 1.8,
					locked_to_part = true,
					alpha_keys = { { 0, 0.2 }, { 1, 0.9 } },
				}),
			},
		},
	},
	-- Merge (800): sparks, flare, ground ring, a stone column rising through the die, a light pillar, tint (dust, light dropped: cap).
	merge = {
		dur_ms = 800,
		layers = {
			glints("merge_sparks", "full", 0, 500, 14, { 3, 7 }, 0.5),
			flash("merge_flare", 0, 200, 3.4),
			dc("merge_ring", "RING", "Shockwave", "low", 0, 400, 6.0, { GLOW, HI, HI }, "linearOut"),
			column("merge_core", "CORE", "low", 0, 500, 3.4, { STONE, HI, SHADOW }, {
				lifetime = 0.5,
				speed = { 3, 5 },
				spread = 0,
				size_start = 0.8,
				att_offset = { 0, 0.4, 0 },
				neon = false,
			}),
			column("merge_pillar", "GLOW", "full", 0, 800, 4.4, BEAM, {
				lifetime = 0.8,
				speed = { 3, 6 },
				spread = 0,
				size_start = 1.6,
				att_offset = { 0, 0.4, 0 },
			}),
			plain("merge_tint", "SCREEN", "screen", "full", 0, 250, { 0.25, 0.05, 0.25 }, { GLOW }, "pulse", "pulse"),
		},
	},
	-- Summon (450): a short column pushes up out of the die top, the cap drops onto it, ring, glints, light.
	summon = {
		dur_ms = 450,
		layers = {
			column("sum_column", "CORE", "low", 0, 300, 2.4, { STONE, HI, SHADOW }, {
				lifetime = 0.3,
				speed = { 3, 4 },
				spread = 0,
				size_start = 0.6,
				att_offset = { 0, 0.4, 0 },
				neon = false,
			}),
			em("sum_cap", "CORE", "HardGlow", "full", 150, 300, 1.3, CHIP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.0,
				squash = 0.3,
				rot = { 14, 38 },
				speed = { 5, 6 },
				spread = 0,
				emit_dir = "Bottom",
				att_offset = { 0, 2.6, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			dc("sum_ring", "RING", "Shockwave", "full", 0, 400, 5.0, { GLOW, HI, HI }, "linearOut"),
			glints("sum_sparks", "full", 0, 400, 8, { 2, 5 }, 0.4),
			light("sum_light", "full", 0, 450, 3.0, 1.2, "linearOut", "die"),
		},
	},
}

return L04
