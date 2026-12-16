--!strict
-- TEMPORARY profile for S02 Ruinshrine: a copy of the old S02 profile until this die gets its own VFX pass.
-- S02 Doomsday (Secret), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (the 30 s period, the
-- 10% / 2.5% chunk, the drain); nothing here gates a reward or damage. Source: spec S02-doomsday.md + _work_vfx\dice\S02\study.json,
-- emitter_build.md. Zero meshes: the navy cracked rock is a dark non-neon HardGlow with cyan SoftGlow / Sparkle4 veins, spikes and
-- ticks are Streaks (VelocityParallel), every ring is a flat RingThin emitter, flashes are SoftGlow (never a Star), smoke is short.
-- Palette (note hex, no white stop): #101628 navy (body / dark tails), #C8DBE6 silver (hot stop), #32D9E6 cyan (the colour),
-- #6A86BC blue-violet (tail mid, W-114), #4A4A52 smoke. No red, no violet accent, no skull or glyph (W-113).
-- Secret: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers.
-- Staging: ability[1] telegraph (1000 ms, on the activating die's ground point, played Dm - 1 s), ability[2] strike (at Dm),
-- ability[3] drain (per victim); status start / loop / stop is the die countdown (see emitter_build.md for the wiring needs).
local S02 = {}

local NAVY, SILVER, CYAN, MIDB, SMK = "#101628", "#C8DBE6", "#32D9E6", "#6A86BC", "#4A4A52"
local ROCK = "#22305A" -- navy body lifted just enough to read on the dark board
local RAMP = { SILVER, CYAN, MIDB } -- streaks, motes, sparkles
local GLOWC = { CYAN, MIDB, NAVY } -- glows: bright soft start, navy tail
local RIM = { SILVER, CYAN, CYAN } -- rings keep one bright SOFT stop
local DEEP = { CYAN, MIDB, NAVY } -- strike glow ends navy
local SMOKE = { SMK, NAVY, NAVY } -- dark under the additive layers (bright-ground read)
local FLASHC = { CYAN, MIDB }

S02.schema = 2
S02.id = "S02"
S02.name = "Ruinshrine"
S02.palette = { hot = SILVER, mid = CYAN, cool = NAVY }
S02.EVERY = 30 -- Config\Dice S02 doom.every; the live value is passed in

-- Server period in seconds (the server `every` wins over the sheet's 31.85 s).
function S02.periodSeconds(every: number?): number
	if type(every) == "number" and every > 0 then
		return every
	end
	return S02.EVERY
end

-- Countdown quarter 0..4 (sheet fills at 0/25/50/75/100%).
function S02.quarter(elapsedS: number, periodS: number): number
	if periodS <= 0 then
		return 0
	end
	return math.clamp(math.floor(elapsedS / periodS * 4), 0, 4)
end

-- Floating text label (schema-2 text layer): the server value from ctx.badgeText when set, else `text`.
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

-- Non-emitter layer (light, screen): size = size_studs, anchor optional.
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

local function light(
	id: string,
	tier: string,
	at: number,
	dur: number,
	range: number,
	peak: number,
	alphaC: string,
	anchor: string?
)
	return plain(id, "LIGHT", "light", tier, at, dur, { range, peak, 1 }, { CYAN }, "easeInOut", alphaC, {
		anchor = anchor or "die",
	})
end

-- Flash: SoftGlow (never a Star), tinted to the die colour, transparency never below ~0.35.
local function flash(id: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.5, 0.6, 1),
	}
	local tex = "SoftGlow"
	for k, v in o or {} do
		t[k] = v
	end
	if t.tex then -- o.tex swaps the sprite (burst flashes use the batch-7 starburst)
		tex = t.tex
		t.tex = nil
		t.neon, t.rot, t.rot_speed = true, { 0, 360 }, { -30, 30 }
	end
	return em(id, "FLASH", tex, "low", at, dur, s, FLASHC, "easeOut", "decay", t)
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
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_keys = { { 0, 0.4 * s }, { 0.4, 0.9 * s }, { 1, s } },
		alpha_keys = SOFT(0.45, 0.6, 1),
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flat ring lying on the ground plane (flat RingThin emitter, lifted so it does not sink into the floor plate).
local function ring(
	id: string,
	tier: string,
	at: number,
	dur: number,
	s0: number,
	s1: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		orient = FLAT.orient,
		speed = FLAT.speed,
		spread = FLAT.spread,
		size_keys = { { 0, s0 }, { 1, s1 } },
		alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
		att_offset = { 0, 0.6, 0 },
	}
	for k, v in o or {} do
		t[k] = v
	end
	if t.facing then -- camera-facing ring (a flat one reads edge-on from the board camera)
		t.orient, t.speed, t.spread, t.facing = nil, nil, nil, nil
	end
	return em(id, "RING", "RingThin", tier, at, dur, math.max(s0, s1), colors, "outCubic", "linearOut", t)
end

-- A burst of thin streaks (VelocityParallel = the pointed spike, squash -0.85 = long and thin).
local function spikes(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	size: number,
	speed: { number },
	life: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = n,
		lifetime = life,
		speed_range = speed,
		spread = 180,
		drag = 4,
		squash = -0.85,
		orient = "VelocityParallel",
		size_keys = { { 0, size }, { 0.5, 0.7 * size }, { 1, 0.15 * size } },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
		att_offset = { 0, 0.6, 0 },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Streak", tier, at, dur, size, colors, "linearOut", "linearOut", t)
end

-- Hit beat; k = 1 normal, 1.35 heavy, 1.7 boss (boss > heavy > normal). Normal keeps the second spike group; heavy / boss swap it
-- for the flat ring's bigger sweep + dark smoke and drop the light / flare / nudge (6-layer cap).
local function hit(
	sfx: string,
	durMs: number,
	k: number,
	flashS: number,
	spikeS: number,
	speed: { number },
	a: number,
	ticks: number,
	tickS: number,
	ringS: number,
	withSmoke: boolean
)
	local layers = {
		flash(
			"hit_flash" .. sfx,
			0,
			80 + 10 * math.floor((k - 1) * 3),
			flashS,
			{ tex = "S02_Starburst2", att_offset = { 0, 0.6, 0 } }
		),
		spikes("hit_spikes_a" .. sfx, "low", 0, 260 + math.floor(50 * (k - 1) + 0.5), a, spikeS, speed, 0.4, RAMP),
		spikes(
			"hit_ticks" .. sfx,
			"full",
			40,
			360 + math.floor(100 * (k - 1) + 0.5),
			ticks,
			tickS,
			{ 14 * k, 22 * k },
			0.5,
			RAMP
		),
		glow("hit_glow" .. sfx, "low", 30, 220 + math.floor(150 * (k - 1) + 0.5), 3.6 * k, GLOWC, {
			size_start = 2.8,
			alpha_keys = SOFT(0.1, 0.25, 1),
		}),
		ring("hit_ring" .. sfx, "full", 0, 300 + math.floor(100 * (k - 1) + 0.5), 0.4, ringS, RIM, {
			facing = true,
			alpha_keys = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } }, -- r13d opaque start, camera-facing
		}),
	}
	if withSmoke then
		table.insert(
			layers,
			em("hit_smoke" .. sfx, "SMOKE-DUST", "Smoke2", "full", 40, 300, 1.8 * k, SMOKE, "outCubic", "linearOut", {
				count = if k > 1.5 then 2 else 1,
				lifetime = 0.45,
				speed_range = { 0.3, 1.2 },
				spread = 180,
				rot = { 0, 360 },
				size_keys = { { 0, 0.8 * k }, { 0.5, 1.8 * k }, { 1, 1.0 } },
				alpha_keys = { { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } },
				neon = false,
			})
		)
	else
		table.insert(
			layers,
			spikes("hit_spikes_b" .. sfx, "full", 20, 180, 3, 1.0, { 6, 12 }, 0.3, { SILVER, CYAN, MIDB })
		)
	end
	return { dur_ms = durMs, layers = layers }
end

S02.beats = {
	-- Idle (4000 loop): the navy wisp base ring turns at ~10 deg/s, cyan vein flecks twinkle, dust drifts, a soft cyan pulse.
	idle = {
		dur_ms = 4000,
		loop = true,
		layers = {
			em(
				"idle_basering",
				"RING",
				"RingThin",
				"low",
				0,
				4000,
				3.0,
				{ "#5A74B8", "#3A4E86", ROCK },
				"linearOut",
				"snap",
				{
					count = 1,
					rate = 0.5, -- ~1 long-lived ring, replaced as it ends
					lifetime = 2,
					size_start = 3.0,
					flat = true,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					rot = { 11, 37 },
					rot_speed = { 0, 0 },
					att_offset = { 0, 0.8, 0 },
					neon = false,
					alpha_keys = SOFT(0.1, 0.1, 0.1), -- transparency: opaque thin RingThin rim in lifted navy-blue so it reads as a ring, not a wash
				}
			),
			em("idle_veins", "SPARKS", "Sparkle4", "low", 0, 4000, 0.7, RAMP, "easeInOut", "pulse", {
				rate = 2,
				lifetime = 1.5,
				size_start = 0.5,
				rot = { 8, 52 },
				rot_speed = { -40, 40 },
				speed_range = { 0.2, 0.6 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				alpha_keys = SOFT(0.4, 0.25, 0.4),
			}),
			em("idle_dust", "SMOKE-DUST", "HardGlow", "full", 0, 4000, 0.4, RAMP, "linearOut", "linearOut", {
				rate = 2.5,
				lifetime = 1.5,
				speed_range = { 0.3, 0.8 },
				spread = 180,
				squash = 0,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.4 }, { 1, 0.1 } },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
			-- small dim cyan core: rate 2 x 2 s = 4 live, non-neon so overlaps never stack to white
			em("idle_glow", "GLOW", "SoftGlow", "full", 0, 4000, 0.9, { CYAN, MIDB, NAVY }, "linearOut", "snap", {
				count = 1,
				rate = 0.5,
				lifetime = 2.0,
				size_start = 0.9,
				att_offset = { 0, 1, 0 },
				neon = false,
				alpha_keys = SOFT(0.82, 0.8, 0.82),
			}),
			-- cyan veins in the cracked rock: flat Crack on the base ring
			em("idle_cracks", "SPARKS", "Crack", "full", 0, 4000, 1.5, { CYAN, CYAN, MIDB }, "linearOut", "snap", {
				count = 1,
				rate = 0.5,
				lifetime = 2.0,
				size_start = 1.5,
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				rot = { 11, 37 },
				rot_speed = { 0, 0 },
				att_offset = { 0, 0.9, 0 },
				alpha_keys = SOFT(0.55, 0.5, 0.55),
			}),
			light("idle_light", "full", 0, 4000, 5.0, 0.4, "pulse"),
		},
	},
	-- Fire (200): cyan motes gather inward (0-100), the rim glow swells, the flare peaks 70-170, the rock leaves.
	fire = {
		dur_ms = 200,
		layers = {
			em("fire_gather", "SPARKS", "HardGlow", "low", 0, 100, 0.45, RAMP, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.1,
				speed_range = { 3, 6 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				squash = 0,
				size_keys = { { 0, 0.45 }, { 1, 0.12 } },
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
			}),
			glow(
				"fire_rim",
				"low",
				0,
				120,
				3.0,
				GLOWC,
				{ att_offset = { 0, 1, 0 }, size_start = 1.2, lifetime = 0.12, count = 1 }
			),
			flash("fire_flare", 70, 100, 2.4, { att_offset = { 0, 1, 0 } }),
			light("fire_light", "full", 0, 150, 6.0, 1.0, "easeOut"),
		},
	},
	-- Flight (300): dark rock head + cyan halo + vein flecks on the part (locked), core streak + long blue tail left behind in
	-- the world (unlocked, aimed, Back, lifted behind the head).
	flight = {
		dur_ms = 300,
		layers = {
			em(
				"flight_rock",
				"SPARKS",
				"S02_Rock",
				"low",
				0,
				300,
				1.5,
				{ "#F4F8FF", "#F4F8FF", "#F4F8FF" },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 4,
					lifetime = 0.3,
					locked_to_part = true,
					rot = { 20, 20 },
					rot_speed = { 720, 720 }, -- one turn per flight; ~1 live copy, old one is transparent when the next spawns
					squash = 0,
					neon = false,
					size_start = 1.5,
					alpha_keys = { { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } },
				}
			),
			em("flight_veins", "CORE", "Sparkle4", "full", 0, 300, 1.0, { CYAN, CYAN, CYAN }, "snap", "linearOut", {
				count = 1,
				rate = 18,
				lifetime = 0.25,
				size_start = 0.5,
				locked_to_part = true,
				rot = { 8, 52 },
				rot_speed = { 90, 220 },
				alpha_keys = { { 0, 0.4 }, { 0.7, 0.5 }, { 1, 1 } },
			}),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 300, 2.0, { CYAN, CYAN, MIDB }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.3,
				size_keys = { { 0, 2.8 }, { 1, 0.8 } },
				locked_to_part = true,
				alpha_keys = SOFT(0.4, 0.5, 1),
			}),
			em(
				"flight_core",
				"SPARKS",
				"Streak",
				"full",
				0,
				300,
				1.6,
				{ CYAN, CYAN, "#1B2A5C" },
				"linearOut",
				"linearOut",
				{
					rate = 40,
					lifetime = 0.2,
					speed_range = { 1, 3 },
					spread = 0,
					squash = -0.8,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					att_offset = { 0, 0, 0.8 },
					alpha_keys = { { 0, 0.05 }, { 1, 1 } },
				}
			),
			em(
				"flight_tail",
				"SPARKS",
				"StreakRev",
				"low",
				0,
				300,
				3.2,
				{ CYAN, SILVER, "#1B2A5C" }, -- r13e cyan near the rock -> silver -> navy
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 36,
					lifetime = 0.4,
					speed_range = { 0.2, 0.5 },
					spread = 0,
					squash = 0,
					size_keys = { { 0, 5.2 }, { 1, 0.5 } }, -- live-tuned: fat at the rock, tapers to nothing
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					att_offset = { 0, 0, 4.5 },
					alpha_keys = { { 0, 0.45 }, { 1, 0.9 } },
				}
			),
		},
	},
	hit = {
		normal = hit("", 400, 1, 1.4, 1.0, { 8, 16 }, 4, 6, 0.9, 6.0, false),
		heavy = hit("_heavy", 450, 1.35, 1.9, 1.4, { 9, 18 }, 5, 7, 0.8, 6.5, true),
		boss = hit("_boss", 550, 1.7, 2.4, 1.7, { 10, 20 }, 5, 6, 1.0, 7.0, true),
	},
	ability = {
		-- [1] telegraph (1000, on the activating die): double flat ring draws in, long + short ticks, motes converge, core flash.
		{
			name = "telegraph",
			dur_ms = 1000,
			layers = {
				ring("tele_ring", "low", 0, 900, 3.0, 7.0, { SILVER, CYAN, MIDB }, {
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
				ring("tele_inner", "low", 0, 850, 1.5, 4.0, { CYAN, SILVER, NAVY }, {
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.4 }, { 1, 1 } },
				}),
				-- ticks sit on the ring edge: flat TickRing emitters (not Front-emitting spikes), uneven rot / spin
				em(
					"tele_ticks_long",
					"RING",
					"TickRing",
					"full",
					100,
					700,
					7.0,
					{ CYAN, MIDB, NAVY },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.7,
						orient = FLAT.orient,
						speed = FLAT.speed,
						spread = FLAT.spread,
						rot = { 11, 37 },
						rot_speed = { 20, 40 },
						size_keys = { { 0, 4.0 }, { 1, 7.0 } },
						alpha_keys = { { 0, 0.35 }, { 0.5, 0.45 }, { 1, 1 } },
						att_offset = { 0, 0.6, 0 },
					}
				),
				em(
					"tele_ticks_short",
					"RING",
					"TickRing",
					"full",
					100,
					700,
					4.0,
					{ SILVER, CYAN, NAVY },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.7,
						orient = FLAT.orient,
						speed = FLAT.speed,
						spread = FLAT.spread,
						rot = { 52, 71 },
						rot_speed = { -30, -15 },
						size_keys = { { 0, 2.0 }, { 1, 4.0 } },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
						att_offset = { 0, 0.6, 0 },
					}
				),
				em("tele_converge", "SPARKS", "HardGlow", "full", 200, 450, 0.8, RAMP, "linearOut", "linearOut", {
					rate = 10,
					lifetime = 0.45,
					speed_range = { 4, 9 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 0.6, 0 },
					squash = 0,
					size_keys = { { 0, 0.8 }, { 1, 0.2 } },
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				flash("tele_core", 800, 200, 4.0, { att_offset = { 0, 0.8, 0 } }),
			},
		},
		-- [2] strike (720, at Dm): flash, ground shock ring, 18 streaks, cyan glow, point light, one cyan tint (carries the nudge).
		-- The "-N%" label is a static badge (R15): the HP-bar chunk drain carries the number.
		{
			name = "strike",
			dur_ms = 720,
			layers = {
				flash("strike_flash", 0, 120, 5.0, { tex = "S02_Starburst2", att_offset = { 0, 0.8, 0 } }),
				ring("strike_ring", "low", 0, 450, 2.0, 16, RIM, { att_offset = { 0, 0.6, 0 } }),
				spikes("strike_sparks", "low", 0, 450, 10, 1.3, { 14, 30 }, 0.6, RAMP, { att_offset = { 0, 0.8, 0 } }),
				glow(
					"strike_glow",
					"full",
					0,
					600,
					9.0,
					DEEP,
					{ att_offset = { 0, 0.8, 0 }, alpha_keys = SOFT(0.3, 0.5, 1) }
				),
				light("strike_light", "full", 0, 350, 8.0, 1.4, "easeOut"),
				plain(
					"strike_tint",
					"SCREEN",
					"screen",
					"full",
					0,
					600,
					{ 0.25, 0.1, 0.25 },
					{ CYAN },
					"pulse",
					"pulse"
				),
			},
		},
		-- [3] drain (per victim, on the enemy part): cyan flash + point light, 160 ms.
		{
			name = "drain",
			dur_ms = 300,
			layers = {
				flash("drain_flash", 0, 250, 4.0, { att_offset = { 0, 0.8, 0 }, count = 1 }),
				ring("drain_ring", "full", 0, 250, 1.0, 3.5, RIM, { att_offset = { 0, 0.6, 0 } }),
				spikes("drain_spikes", "full", 0, 250, 3, 1.0, { 6, 12 }, 0.25, RAMP, { att_offset = { 0, 0.8, 0 } }),
				tx("drain_label", 120, 180, nil, CYAN, "enemy", 1.2),
				light("drain_hit", "low", 0, 120, 4.0, 1.0, "easeOut", "enemy"),
			},
		},
	},
	-- Status (die countdown): navy wisp under-ring + cyan flat ring + inward cyan fill motes + a soft core. The carrier plays at the
	-- die top (+1.6), so rings are upright flat and lifted; fill density is one steady rate (quarter steps: see emitter_build.md).
	status = {
		start = {
			dur_ms = 400,
			layers = {
				em("cd_under", "RING", "Wisp1", "low", 0, 400, 2.4, { ROCK, NAVY, NAVY }, "outCubic", "snap", {
					count = 1,
					lifetime = 0.4,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					upright = true,
					rot = { 11, 37 },
					rot_speed = { 8, 12 },
					att_offset = { 0, 0.2, 0 },
					neon = false,
					size_keys = { { 0, 1.2 }, { 1, 2.4 } },
					alpha_keys = SOFT(0.5, 0.45, 1),
				}),
				ring(
					"cd_ring",
					"low",
					0,
					400,
					1.2,
					2.0,
					{ CYAN, CYAN, MIDB },
					{ count = 1, upright = true, att_offset = { 0, 0.3, 0 } }
				),
				em("cd_fill", "SPARKS", "HardGlow", "full", 0, 400, 0.4, RAMP, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.5,
					speed_range = { 2, 4 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 0.4, 0 },
					squash = 0,
					size_keys = { { 0, 0.4 }, { 1, 0.1 } },
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				glow(
					"cd_core",
					"full",
					0,
					400,
					1.1,
					GLOWC,
					{ count = 1, size_start = 0.5, lifetime = 0.4, att_offset = { 0, 0.9, 0 } }
				),
			},
		},
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				em("cd_under_loop", "RING", "Wisp1", "low", 0, 2000, 3.2, { ROCK, NAVY, NAVY }, "linearOut", "snap", {
					count = 1, -- one long-lived layer for the whole 2 s loop
					lifetime = 2.0,
					size_start = 2.4,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					upright = true,
					rot = { 11, 37 },
					rot_speed = { 0, 0 },
					att_offset = { 0, 0.2, 0 },
					neon = false,
					alpha_keys = SOFT(0.5, 0.4, 0.5),
				}),
				em(
					"cd_ring_loop",
					"RING",
					"RingThin",
					"low",
					0,
					2000,
					2.0,
					{ CYAN, CYAN, MIDB },
					"linearOut",
					"snap",
					{
						count = 1,
						lifetime = 2.0,
						size_start = 2.0,
						orient = FLAT.orient,
						speed = FLAT.speed,
						spread = FLAT.spread,
						upright = true,
						rot = { 11, 37 },
						att_offset = { 0, 0.3, 0 },
						alpha_keys = SOFT(0.45, 0.4, 0.45),
					}
				),
				em("cd_fill_loop", "SPARKS", "HardGlow", "full", 0, 2000, 0.4, RAMP, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.5,
					speed_range = { 2, 4 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 0.4, 0 },
					squash = 0,
					size_keys = { { 0, 0.4 }, { 1, 0.1 } },
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				em("cd_core_loop", "GLOW", "SoftGlow", "full", 0, 2000, 1.8, GLOWC, "easeInOut", "pulse", {
					count = 1,
					lifetime = 2.0,
					size_start = 1.2,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = SOFT(0.7, 0.55, 0.7),
				}),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				ring(
					"cd_reset",
					"low",
					0,
					300,
					1.2,
					2.4,
					RIM,
					{ count = 1, upright = true, att_offset = { 0, 0.3, 0 } }
				),
				glow("cd_reset_glow", "full", 0, 300, 1.4, GLOWC, {
					count = 1,
					size_start = 0.7,
					lifetime = 0.3,
					att_offset = { 0, 0.9, 0 },
				}),
			},
		},
	},
	-- Merge (1400): a flat ring draws inward (0-500) while ticks fly out (150-500), flash at 500, motes rise 500-1400, glow 600-900,
	-- the echo ring (600-1400) sweeps out. MA / MB / MC stages are folded into the one 6-layer beat (dust, sparks, flare, light,
	-- pillar mesh, tint dropped).
	merge = {
		dur_ms = 1400,
		layers = {
			ring("md_ring_in", "low", 0, 500, 3.5, 1.0, RIM, { att_offset = { 0, 1.0, 0 } }),
			spikes("md_ticks", "full", 150, 350, 4, 0.9, { 6, 12 }, 0.6, RAMP, { att_offset = { 0, 1.0, 0 } }),
			flash("md_flash", 500, 120, 4.5, { tex = "S02_Starburst2", att_offset = { 0, 1.0, 0 } }),
			em("md_motes", "SPARKS", "HardGlow", "full", 500, 900, 0.5, RAMP, "linearOut", "linearOut", {
				rate = 4,
				lifetime = 1.4,
				speed_range = { 0.5, 1.5 },
				spread = 40,
				emit_dir = "Top",
				squash = 0,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.5 }, { 1, 0.12 } },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
			glow("md_glow", "low", 600, 300, 4.5, GLOWC, { att_offset = { 0, 1.0, 0 } }),
			ring("mb_ring", "full", 600, 800, 1.0, 6.5, { CYAN, MIDB, NAVY }, { att_offset = { 0, 0.6, 0 } }),
		},
	},
	-- Summon (550): flat stamp ring (0-400), ticks fly out (150-450), motes, flash at 350.
	summon = {
		dur_ms = 550,
		layers = {
			ring("summon_stamp", "low", 0, 400, 0.8, 3.8, RIM, { att_offset = { 0, 0.8, 0 } }),
			spikes("summon_ticks", "full", 150, 300, 4, 0.9, { 4, 8 }, 0.45, RAMP, { att_offset = { 0, 1.0, 0 } }),
			flash("summon_flash", 350, 150, 3.4, { tex = "S02_Starburst2", att_offset = { 0, 1.0, 0 } }),
			em("summon_motes", "SPARKS", "HardGlow", "full", 0, 500, 0.5, RAMP, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.7,
				speed_range = { 2, 6 },
				spread = 180,
				squash = 0,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.5 }, { 1, 0.1 } },
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
			}),
		},
	},
}

return S02
