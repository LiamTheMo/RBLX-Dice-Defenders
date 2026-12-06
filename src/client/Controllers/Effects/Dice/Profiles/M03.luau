--!strict
-- M03 Gavel (Mythic, Cursed King boss die), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number
-- (lock count and time, the double damage and +60% speed, the Gv marker). Nothing here gates a reward or damage.
-- Source: spec M03-gavel.md + _work_vfx\dice\M03\study.json, emitter_build.md. Zero meshes: the hammer head is a hard `square`
-- particle squashed to a 2:1 slab that flips thin / wide as it turns (squash_keys), the face is a small lit square, plates and
-- shards are `square`, the padlock is a square body under a RingThin shackle, the crown is a square band under a Spike fan,
-- stamps / rings / the decree wave are flat emitters, chains are ChainLink, glows SoftGlow.
-- Palette: #1A1424 iron / #7A2FD0 purple / #C58BFF lilac. No white stop anywhere (flashes start on a pale lilac); iron layers
-- are normal-blend (neon false) so they read dark on bright ground, one bright SOFT stop stays in every additive ramp.
-- Mythic: <= 6 layers (roles) and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, extras tier = full.
local M03 = {}

local IRON, IRON2, IRON3 = "#1A1424", "#2E2244", "#4A3A68"
local PURPLE, DEEP, LILAC, PALE = "#7A2FD0", "#4A1A8A", "#C58BFF", "#E4CFFF"
local GLOWR = { LILAC, PURPLE, DEEP } -- soft glow: ends deep purple so it reads on bright ground
local PLATE = { LILAC, PURPLE, IRON3 } -- plates, shards: lilac edge to iron
local FACER = { LILAC, PURPLE, PURPLE } -- lit face
local FLASHR = { PALE, LILAC, PURPLE }
local RING = { LILAC, PURPLE, PURPLE }
local SMOKE = { IRON2, IRON, IRON }

M03.schema = 2
M03.id = "M03"
M03.name = "Gavel"
M03.palette = { hot = LILAC, mid = PURPLE, cool = IRON }

-- Emitter layer. tex is an FxTex_ key, or a built-in key (lower case: square, dot).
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
		texture = if tex:sub(1, 1):match("%l") then tex else "FxTex_" .. tex,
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

-- Non-emitter layer (light, screen).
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
		{ PURPLE },
		"easeInOut",
		alphaC,
		{ anchor = anchor }
	)
end

-- Soft glow pop / halo.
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
		{ count = 1, lifetime = dur / 1000, size_start = 0.35 * s, alpha_keys = SOFT(0.4, 0.6, 1), neon = true }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow tinted to the die colour, alpha capped ~0.7.
local function flash(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } =
		{ count = 1, lifetime = 0.12, size_start = 0.33 * s, alpha_keys = SOFT(0.55, 0.65, 1), neon = true }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "FLASH", "SoftGlow", tier, at, dur, s * 0.65, FLASHR, "easeOut", "decay", t)
end

-- A hard square plate / shard: squash > 0 makes it a thin slab (R17), unequal rot so it never reads as a plus.
local function plate(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	sizeC: string,
	o: { [string]: any }
)
	local t: { [string]: any } = {
		squash = 0.2,
		rot = { 12, 68 },
		rot_speed = { -160, 160 },
		alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
		neon = false,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, role, "square", tier, at, dur, s, colors, sizeC, "linearOut", t)
end

-- Flat square stamp or ring lying on the floor (upright + VelocityPerpendicular + speed 0.01, R4).
local function flat(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	sizeC: string,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.2 * s,
		upright = true,
		orient = "VelocityPerpendicular",
		speed = 0.01,
		spread = 0,
		att_offset = { 0, 0.6, 0 },
		alpha_keys = SOFT(0.25, 0.4, 1),
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, role, tex, tier, at, dur, s, colors, sizeC, "linearOut", t)
end

-- Hammer-mark stamp: a flat tilted square (diamond on the floor), purple fading to iron.
local function stamp(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = { squash = 0.3, rot = { 18, 40 }, colors = nil, alpha_keys = SOFT(0.5, 0.6, 1) }
	for k, v in o or {} do
		t[k] = v
	end
	return flat(id, "CORE", "square", tier, at, dur, s, { LILAC, PURPLE, IRON3 }, "backOut", t)
end

-- Padlock: a lit square body (the shackle ring below sits over its top edge). Two layers, one role each pair.
local function lockBody(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.4 * s,
		squash = 0.1,
		rot = { -3, 3 },
		alpha_keys = SOFT(0.1, 0.2, 0.35),
		neon = false,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, role, "square", tier, at, dur, s, FACER, "backOut", "linearOut", t)
end

local function lockArc(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.4 * s,
		alpha_keys = SOFT(0.15, 0.25, 0.4),
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, role, "RingThin", tier, at, dur, s, { LILAC, LILAC, PURPLE }, "backOut", "linearOut", t)
end

-- Crown glyph: a square band under a small fan of Spike tines (not a star, not a ring).
local function crownBand(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.3 * s,
		squash = 0.85,
		rot = { -2, 2 },
		alpha_keys = SOFT(0.2, 0.3, 0.5),
		neon = false,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "square", tier, at, dur, s, FACER, "backOut", "linearOut", t)
end

-- One pointed tine. A crown = three of these (roll -30 / 0 / +30, centre taller): att_angles is per layer, so one layer
-- cannot fan itself. R18: Streak, not Spike (hair-thin needle). o.y = tine base height, o.x = lateral offset.
local function tine(id: string, tier: string, at: number, dur: number, s: number, roll: number, o: { [string]: any })
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.8 * s,
		speed_range = { 1.2, 1.6 },
		spread = 0,
		emit_dir = "Top",
		orient = "VelocityParallel",
		squash = -0.8,
		att_angles = { 0, 0, roll },
		alpha_keys = SOFT(0.05, 0.1, 0.6),
		neon = true,
	}
	local y, x = o.y, o.x
	t.att_offset = { x, y, 0 }
	o.x, o.y = nil, nil
	for k, v in o do
		t[k] = v
	end
	return em(id, "CORE", "Streak", tier, at, dur, s, { PALE, LILAC, LILAC }, "outCubic", "linearOut", t)
end

-- Held loop tine: births spread over the 1000 ms beat, lifetime 2 s, so the glyph is alive to 2000 ms+ (R19).
local function loopTine(id: string, s: number, roll: number, x: number, y: number)
	return tine(id, "full", 0, 1000, s, roll, {
		x = x,
		y = y,
		rate = 3,
		lifetime = 2,
		speed_range = { 0.1, 0.2 },
		alpha_keys = SOFT(0.1, 0.15, 0.4),
	})
end

-- Hit beat. p = { dur, fl, sp, core, glow, gl, chips, cs, cl, ring, rg, smoke }: normal / heavy / boss grow clearly.
local function hit(sfx: string, p: { [string]: any }): { [string]: any }
	return {
		dur_ms = p.dur,
		layers = {
			-- the lilac spike fan over the stamp (draft p2: a fan of spikes and one tall arrow)
			em(
				"hit_spikes" .. sfx,
				"FLASH",
				"Spike",
				"low",
				0,
				p.fl,
				p.sp,
				{ LILAC, LILAC, PURPLE },
				"easeOut",
				"decay",
				{
					count = p.nsp,
					lifetime = p.fl / 1000 + 0.04,
					size_start = 0.5 * p.sp,
					speed_range = { 6, 11 },
					spread = 70,
					emit_dir = "Top",
					orient = "VelocityParallel",
					squash = -0.3,
					alpha_keys = { { 0, 0.5 }, { 0.6, 0.6 }, { 1, 1 } },
					neon = true,
				}
			),
			flat("hit_core" .. sfx, "CORE", "square", "full", 0, 120, p.core, { LILAC, LILAC, PURPLE }, "outCubic", {
				squash = 0.3,
				rot = { 18, 40 },
				size_start = 0.5 * p.core,
				alpha_keys = SOFT(0.5, 0.6, 1),
			}),
			glow("hit_glow" .. sfx, "low", 20, p.gl, p.glow, GLOWR, { att_offset = { 0, 0.8, 0 } }),
			plate("hit_chips" .. sfx, "SPARKS", "low", 20, p.cl, p.chips, { LILAC, PURPLE, IRON3 }, "linearOut", {
				count = p.nch,
				lifetime = p.cl / 1000,
				speed_range = p.cs,
				spread = 70,
				emit_dir = "Top",
				accel = { 0, -16, 0 },
				drag = 2,
				att_offset = { 0, 0, 0 },
				size_start = 0.15,
				squash = 0.3,
				rot = { 0, 360 },
				rot_speed = { -420, 420 },
			}),
			flat("hit_ring" .. sfx, "RING", "Shockwave", "full", 40, p.rg, p.ring, RING, "outCubic", {
				lifetime = p.rg / 1000,
				size_start = 0.5,
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
			}),
			em("hit_smoke" .. sfx, "SMOKE-DUST", "Smoke2", "full", 50, 280, 1.0, SMOKE, "outCubic", "linearOut", {
				count = p.nsm,
				lifetime = 0.28,
				size_start = 0.5,
				speed_range = { 0.5, 1.5 },
				spread = 120,
				att_offset = { 0, 0.8, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.6, 0.75 }, { 1, 1 } },
				neon = false,
			}),
		},
	}
end

M03.beats = {
	-- Idle (4000 loop): the curse glow breathes at the base, three plates drift round the die, lilac motes rise, light pulses.
	idle = {
		dur_ms = 4000,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 4000, 5.0, 0.4, "pulse", "die"),
			em(
				"idle_cracks",
				"GLOW",
				"SoftGlow",
				"low",
				0,
				4000,
				3.6,
				{ PURPLE, PURPLE, DEEP },
				"easeInOut",
				"pulse",
				{
					count = 1,
					rate = 3,
					lifetime = 2,
					size_start = 2.8,
					att_offset = { 0, -1.0, 0 },
					alpha_keys = SOFT(0.8, 0.6, 0.8),
					neon = true,
				}
			),
			plate("idle_chips", "RING", "low", 0, 4000, 0.35, { LILAC, PURPLE, PURPLE }, "linearOut", {
				count = 2,
				rate = 2,
				lifetime = 2,
				size_start = 0.3,
				speed_range = { 0.2, 0.5 },
				shape = "Disc",
				shape_style = "Surface",
				att_offset = { 0, 0.8, 0 },
				rot = { 14, 50 },
				rot_speed = { 80, 100 },
				alpha_keys = SOFT(0.3, 0.4, 0.8),
			}),
			em(
				"idle_motes",
				"SPARKS",
				"HardGlow",
				"full",
				0,
				4000,
				0.35,
				{ LILAC, PURPLE, PURPLE },
				"linearOut",
				"linearOut",
				{
					count = 2,
					rate = 3,
					lifetime = 1.2,
					speed_range = { 0.5, 1.0 },
					spread = 20,
					emit_dir = "Top",
					accel = { 0, 0.5, 0 },
					att_offset = { 0, 0.5, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	-- Fire (180): plates gather inward on the hammer face, a flare on the face, light; the bolt leaves at 120.
	fire = {
		dur_ms = 180,
		layers = {
			plate("fire_gather", "SPARKS", "low", 0, 120, 0.9, PLATE, "linearOut", {
				count = 8,
				lifetime = 0.12,
				speed_range = { 5, 9 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				squash = 0.25,
				alpha_keys = { { 0, 0.5 }, { 0.6, 0.6 }, { 1, 1 } },
			}),
			flash("fire_flare", "low", 60, 120, 2.6, { att_offset = { 0, 1, 0 } }),
			glow("fire_face", "full", 0, 150, 1.8, GLOWR, {
				count = 2,
				size_start = 0.7,
				alpha_keys = SOFT(0.5, 0.65, 1),
				att_offset = { 0, 1, 0 },
			}),
			light("fire_light", "full", 0, 150, 5.0, 1.6, "linearOut", "die"),
		},
	},
	-- Flight (300, timing follows the server flight stamp): a spinning 2:1 iron slab with a lit face, purple halo, plates shed
	-- behind and a streak trail left behind (unlocked, Back only). head / face / glow ride the projectile.
	flight = {
		dur_ms = 300,
		layers = {
			em(
				"flight_head",
				"SPARKS",
				"M03_Hammer",
				"low",
				0,
				300,
				2.4,
				{ "#7A728C", "#7A728C", "#7A728C" },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 30,
					lifetime = 0.15,
					locked_to_part = true,
					size_start = 2.4,
					rot = { 30, 30 },
					rot_speed = { 560, 560 },
					squash = 0,
					alpha_keys = { { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } },
					neon = false,
				}
			),
			-- lit lilac strike glow at the hammer head: the brightest element (CORE)
			em("flight_face", "CORE", "SoftGlow", "full", 0, 300, 1.2, FACER, "snap", "linearOut", {
				count = 1,
				rate = 30,
				lifetime = 0.15,
				locked_to_part = true,
				size_start = 1.2,
				alpha_keys = { { 0, 0.75 }, { 0.6, 0.8 }, { 1, 1 } },
				neon = true,
			}),
			-- sheet: 4-5 ghost copies of the hammer tumbling in the world behind the head
			em(
				"flight_ghost",
				"SPARKS",
				"M03_Hammer",
				"full",
				0,
				300,
				2.4,
				{ LILAC, PURPLE, DEEP },
				"linear",
				"linearOut",
				{
					count = 4,
					rate = 40,
					lifetime = 0.2,
					rot = { 30, 30 },
					rot_speed = { 560, 560 },
					squash = 0,
					alpha_keys = { { 0, 0.65 }, { 1, 1 } },
					neon = true,
					att_offset = { 0, 0, 3.2 },
					emit_dir = "Back",
					speed_range = { 2, 4 },
					spread = 8,
				}
			),
			em(
				"flight_glow",
				"SPARKS",
				"SoftGlow",
				"full",
				0,
				300,
				4.4,
				{ PURPLE, PURPLE, DEEP },
				"easeOut",
				"linear",
				{
					count = 2,
					rate = 20,
					lifetime = 0.25,
					size_start = 3.4,
					locked_to_part = true,
					alpha_keys = SOFT(0.12, 0.3, 1),
					neon = true,
				}
			),
			plate("flight_sheds", "SPARKS", "full", 0, 300, 0.45, PLATE, "linearOut", {
				count = 6,
				rate = 40,
				lifetime = 0.45,
				speed_range = { 0.3, 1.2 },
				spread = 20,
				emit_dir = "Back",
				accel = { 0, -8, 0 },
				squash = 0.25,
				rot = { 10, 80 },
				rot_speed = { -200, 200 },
			}),
			em(
				"flight_trail",
				"SPARKS",
				"Streak",
				"low",
				0,
				300,
				2.4,
				{ LILAC, PURPLE, DEEP },
				"linearOut",
				"linearOut",
				{
					count = 2,
					rate = 60,
					lifetime = 0.35,
					speed_range = { 1, 3 },
					spread = 4,
					squash = -0.8,
					orient = "VelocityParallel",
					aim = true,
					att_offset = { 0, 0, 1.4 },
					emit_dir = "Back",
					alpha_keys = { { 0, 0.15 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", {
			dur = 400,
			fl = 90,
			nsp = 7,
			sp = 1.5,
			core = 1.7,
			glow = 3.2,
			gl = 300,
			chips = 0.52,
			nch = 8,
			cs = { 7, 13 },
			cl = 300,
			ring = 2.2,
			rg = 300,
			nsm = 2,
		}),
		heavy = hit("_heavy", {
			dur = 450,
			fl = 100,
			nsp = 9,
			sp = 2.2,
			core = 2.4,
			glow = 4.2,
			gl = 320,
			chips = 0.65,
			nch = 8,
			cs = { 6, 11 },
			cl = 300,
			ring = 3.0,
			rg = 330,
			nsm = 3,
		}),
		boss = hit("_boss", {
			dur = 650,
			fl = 110,
			nsp = 11,
			sp = 2.5,
			core = 3.2,
			glow = 4.6,
			gl = 400,
			chips = 0.78,
			nch = 14,
			cs = { 5, 9 },
			cl = 350,
			ring = 3.8,
			rg = 410,
			nsm = 3,
		}),
	},
	-- Abilities (merge of two Gavels; all wired from the Gv marker, see emitter_build.md for the wiring list).
	ability = {
		-- [1] duel_telegraph (D1, on the merged die, 0-300): hammer-mark stamp, two plates charge up, chain links, suck, light.
		{
			name = "duel_telegraph",
			dur_ms = 300,
			layers = {
				stamp("d1_stamp", "low", 0, 300, 3.0, { size_start = 1.2 }),
				plate("d1_plate_charge", "CORE", "full", 0, 300, 1.2, { LILAC, PURPLE, PURPLE }, "outCubic", {
					count = 2,
					lifetime = 0.3,
					size_start = 0.4,
					speed_range = { 1, 2 },
					emit_dir = "Top",
					spread = 20,
					att_offset = { -0.5, 1.4, 0 },
					squash = 0.15,
				}),
				em(
					"d1_chain",
					"SPARKS",
					"ChainLink",
					"full",
					0,
					300,
					0.7,
					{ LILAC, PURPLE, IRON3 },
					"linearOut",
					"linearOut",
					{
						count = 6,
						lifetime = 0.3,
						speed_range = { 1, 3 },
						spread = 60,
						emit_dir = "Top",
						accel = { 0, -4, 0 },
						att_offset = { 0, 1.2, 0 },
						rot = { 10, 80 },
						rot_speed = { -120, 120 },
					}
				),
				em(
					"d1_suck",
					"SPARKS",
					"HardGlow",
					"low",
					0,
					300,
					0.4,
					{ LILAC, PURPLE, PURPLE },
					"linearOut",
					"linearOut",
					{
						count = 20,
						lifetime = 0.25,
						speed_range = { 6, 14 },
						shape = "Disc",
						shape_style = "Surface",
						shape_in_out = "Inward",
						att_offset = { 0, 0.8, 0 },
						squash = 0,
						alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
						neon = true,
					}
				),
				light("d1_light", "full", 0, 300, 7.0, 3.0, "easeIn", "die"),
			},
		},
		-- [2] duel_plate (D2, one per locked die: the client plate carrier flies the arc, 650 ms): the carrier is the
		-- projectile part, so everything but the trail / chain rides it.
		{
			name = "duel_plate",
			dur_ms = 650,
			layers = {
				plate("d2_plate", "CORE", "low", 0, 650, 1.8, { LILAC, PURPLE, PURPLE }, "snap", {
					rate = 20,
					lifetime = 0.1,
					locked_to_part = true,
					size_start = 1.6,
					squash = 0.12,
					rot = { 10, 40 },
					rot_speed = { 200, 420 },
					alpha_keys = { { 0, 0.05 }, { 0.7, 0.15 }, { 1, 1 } },
				}),
				em("d2_key", "CORE", "HardGlow", "full", 0, 650, 0.5, { IRON2, IRON, IRON }, "snap", "linearOut", {
					rate = 20,
					lifetime = 0.1,
					locked_to_part = true,
					squash = 0,
					alpha_keys = { { 0, 0.05 }, { 0.7, 0.2 }, { 1, 1 } },
					neon = false,
				}),
				em("d2_glow", "GLOW", "SoftGlow", "full", 0, 650, 2.8, { PURPLE, PURPLE, DEEP }, "easeOut", "linear", {
					rate = 12,
					lifetime = 0.25,
					size_start = 1.4,
					locked_to_part = true,
					alpha_keys = SOFT(0.5, 0.65, 1),
					neon = true,
				}),
				em(
					"d2_trail",
					"TRAIL",
					"Streak",
					"low",
					0,
					650,
					2.4,
					{ LILAC, PURPLE, DEEP },
					"linearOut",
					"linearOut",
					{
						rate = 40,
						lifetime = 0.35,
						speed_range = { 0, 1 },
						spread = 4,
						squash = -0.5,
						orient = "VelocityParallel",
						aim = true,
						emit_dir = "Back",
						alpha_keys = { { 0, 0.2 }, { 1, 1 } },
						neon = true,
					}
				),
				em(
					"d2_chain",
					"SPARKS",
					"ChainLink",
					"full",
					0,
					650,
					0.6,
					{ LILAC, PURPLE, IRON3 },
					"linearOut",
					"linearOut",
					{
						rate = 25,
						lifetime = 0.4,
						speed_range = { 0.5, 2 },
						spread = 40,
						emit_dir = "Back",
						accel = { 0, -6, 0 },
						rot = { 10, 80 },
						rot_speed = { -200, 200 },
					}
				),
				light("d2_light", "full", 0, 650, 5.0, 1.0, "linear", "projectile"),
			},
		},
		-- [3] duel_slam (D3, on each locked die, 600): flash, padlock glyph slams down (backOut), shockwave, chains snap on, iron smoke.
		{
			name = "duel_slam",
			dur_ms = 600,
			layers = {
				flash("d3_flash", "low", 0, 160, 3.2, { att_offset = { 0, 1, 0 } }),
				lockBody("d3_slam", "CORE", "low", 0, 300, 3.0, {
					lifetime = 0.45,
					att_offset = { 0, 2.2, 0 },
					size_keys = { { 0, 4.4 }, { 0.5, 2.0 }, { 1, 2.2 } },
				}),
				lockArc("d3_shackle", "RING", "full", 0, 300, 2.0, {
					lifetime = 0.45,
					att_offset = { 0, 3.3, 0 },
					size_keys = { { 0, 3.2 }, { 0.5, 1.5 }, { 1, 1.6 } },
				}),
				flat("d3_ring", "RING", "Shockwave", "low", 0, 400, 4.6, RING, "outCubic", {
					lifetime = 0.4,
					size_start = 0.6,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
				}),
				em(
					"d3_chains",
					"SPARKS",
					"ChainLink",
					"full",
					20,
					380,
					1.3,
					{ LILAC, PURPLE, IRON3 },
					"linearOut",
					"linearOut",
					{
						count = 10,
						lifetime = 0.35,
						speed_range = { 6, 12 },
						spread = 180,
						accel = { 0, -10, 0 },
						att_offset = { 0, 0.8, 0 },
						rot = { 10, 80 },
						rot_speed = { -300, 300 },
					}
				),
				em("d3_smoke", "SMOKE-DUST", "Smoke2", "full", 20, 400, 1.0, SMOKE, "outCubic", "linearOut", {
					count = 3,
					lifetime = 0.28,
					size_start = 0.5,
					speed_range = { 0.5, 1.5 },
					spread = 120,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } },
					neon = false,
				}),
			},
		},
		-- [4] coop_telegraph (C1, 0-300): the same stamp and suck, a crown-and-hammer glyph (square band + spike tines) charges.
		{
			name = "coop_telegraph",
			dur_ms = 300,
			layers = {
				stamp("c1_stamp", "low", 0, 300, 3.0, { size_start = 1.2 }),
				crownBand("c1_glyph", "full", 0, 300, 1.8, { att_offset = { 0, 2.4, 0 }, lifetime = 0.3 }),
				tine("c1_tine_l", "full", 0, 300, 1.4, -30, { x = -0.55, y = 2.8 }),
				tine("c1_tine_c", "full", 0, 300, 1.9, 0, { x = 0, y = 2.8 }),
				tine("c1_tine_r", "full", 0, 300, 1.4, 30, { x = 0.55, y = 2.8 }),
				em(
					"c1_suck",
					"SPARKS",
					"HardGlow",
					"low",
					0,
					300,
					0.4,
					{ LILAC, PURPLE, PURPLE },
					"linearOut",
					"linearOut",
					{
						count = 20,
						lifetime = 0.25,
						speed_range = { 6, 14 },
						shape = "Disc",
						shape_style = "Surface",
						shape_in_out = "Inward",
						att_offset = { 0, 0.8, 0 },
						squash = 0,
						alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
		-- [5] coop_wave (C2, the full-lane moment, 1100): two flat rings sweep the board, a thin bright edge, iron dim cloud, sparks.
		{
			name = "coop_wave",
			dur_ms = 1100,
			layers = {
				flat(
					"c2_wave",
					"RING",
					"RingThin",
					"low",
					0,
					800,
					18,
					{ PURPLE, PURPLE, DEEP },
					"outCubic",
					{ lifetime = 0.8, size_start = 1.0, alpha_keys = { { 0, 0.55 }, { 0.4, 0.7 }, { 1, 1 } } }
				),
				flat(
					"c2_wave2",
					"RING",
					"RingThin",
					"full",
					100,
					800,
					13,
					{ PURPLE, PURPLE, DEEP },
					"outCubic",
					{ lifetime = 0.8, size_start = 1.0, alpha_keys = { { 0, 0.6 }, { 0.4, 0.75 }, { 1, 1 } } }
				),
				flat(
					"c2_edge",
					"TRAIL",
					"RingThin",
					"low",
					0,
					800,
					15,
					{ LILAC, PURPLE, DEEP },
					"outCubic",
					{ lifetime = 0.75, size_start = 1.0, alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } } }
				),
				em(
					"c2_dim",
					"SMOKE-DUST",
					"SoftGlow",
					"full",
					0,
					800,
					8,
					{ IRON2, IRON, IRON },
					"easeInOut",
					"pulse",
					{
						rate = 3,
						lifetime = 0.9,
						size_start = 6,
						att_offset = { 0, 0.4, 0 },
						alpha_keys = { { 0, 0.92 }, { 0.5, 0.85 }, { 1, 1 } },
						neon = false,
					}
				),
				em(
					"c2_sparks",
					"SPARKS",
					"Sparkle4",
					"full",
					0,
					900,
					0.7,
					{ LILAC, PURPLE, PURPLE },
					"linearOut",
					"linearOut",
					{
						rate = 60,
						lifetime = 0.4,
						speed_range = { 4, 10 },
						spread = 180,
						rot = { 8, 52 },
						rot_speed = { -90, 90 },
						att_offset = { 0, 0.6, 0 },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					}
				),
				light("c2_die_light", "full", 0, 1100, 6.0, 1.6, "pulse", "die"),
			},
		},
		-- [6] coop_peak (C3, on EACH die as the wave passes, 500): crown glyph pops, rim ring, flare, shards, one board tint.
		{
			name = "coop_peak",
			dur_ms = 500,
			layers = {
				crownBand("c3_crown", "low", 0, 500, 2.6, { att_offset = { 0, 2.4, 0 }, lifetime = 0.5 }),
				tine("c3_tine_l", "full", 0, 500, 1.6, -30, { x = -0.6, y = 2.9 }),
				tine("c3_tine_c", "full", 0, 500, 2.2, 0, { x = 0, y = 2.9 }),
				tine("c3_tine_r", "full", 0, 500, 1.6, 30, { x = 0.6, y = 2.9 }),
				flat("c3_rim", "RING", "RingThick", "low", 0, 400, 4.6, RING, "outCubic", {
					lifetime = 0.4,
					size_start = 3.0,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.4 }, { 1, 1 } },
				}),
				flash("c3_flare", "low", 0, 160, 3.0, { att_offset = { 0, 1, 0 } }),
			},
		},
		-- [7] decree_held (loop 1000, on each decreed die for Gv.Until): purple rim breathes, a small crown badge, motes, glow.
		{
			name = "decree_held",
			dur_ms = 1000,
			loop = true,
			layers = {
				em(
					"dec_rim_loop",
					"RING",
					"RingThick",
					"low",
					0,
					1000,
					4.4,
					{ PURPLE, LILAC, PURPLE },
					"easeInOut",
					"pulse",
					{
						count = 1,
						rate = 3,
						lifetime = 2,
						size_keys = { { 0, 4.0 }, { 0.5, 4.5 }, { 1, 4.0 } },
						upright = true,
						orient = "VelocityPerpendicular",
						speed = 0.01,
						spread = 0,
						att_offset = { 0, 0.4, 0 },
						alpha_keys = SOFT(0.6, 0.45, 0.6),
						neon = true,
					}
				),
				crownBand("dec_badge", "low", 0, 1000, 1.1, {
					count = 1,
					rate = 3,
					lifetime = 2,
					size_start = 1.0,
					att_offset = { 0, 2.6, 0 },
					alpha_keys = SOFT(0.4, 0.3, 0.4),
				}),
				loopTine("dec_tine_l", 0.9, -30, -0.35, 3.0),
				loopTine("dec_tine_c", 1.2, 0, 0, 3.0),
				loopTine("dec_tine_r", 0.9, 30, 0.35, 3.0),
				em(
					"dec_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					1000,
					3.4,
					{ PURPLE, PURPLE, DEEP },
					"easeInOut",
					"pulse",
					{
						count = 1,
						rate = 3,
						lifetime = 2,
						size_start = 2.8,
						att_offset = { 0, 0.4, 0 },
						alpha_keys = SOFT(0.8, 0.65, 0.8),
						neon = true,
					}
				),
			},
		},
		-- [8] decree_end (500, at Gv.Until): one soft purple ring across the board, a per-die ring; badge and rim simply stop.
		{
			name = "decree_end",
			dur_ms = 500,
			layers = {
				flat(
					"end_ring",
					"RING",
					"RingThin",
					"low",
					0,
					500,
					14,
					{ PURPLE, PURPLE, DEEP },
					"outCubic",
					{ lifetime = 0.5, size_start = 1.0, alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } } }
				),
				flat("dec_end_ring", "RING", "RingThin", "full", 0, 400, 3.2, RING, "outCubic", {
					lifetime = 0.4,
					size_start = 2.8,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
			},
		},
		-- [9] boss_extra (650, played WITH the boss hit beat on the same anchor): the second ring at +60 ms, a purple light
		-- and a light screen tint, all dropped from hit.boss for the 6-layer cap.
		{
			name = "boss_extra",
			dur_ms = 650,
			layers = {
				flat("hit_ring2_boss", "RING", "Shockwave", "full", 60, 400, 4.0, RING, "outCubic", {
					lifetime = 0.4,
					size_start = 0.8,
					alpha_keys = { { 0, 0.35 }, { 1, 1 } },
				}),
				light("hit_light_boss", "full", 0, 400, 7, 2.5, "linearOut", "die"),
				plain(
					"hit_tint_boss",
					"SCREEN",
					"screen",
					"full",
					0,
					300,
					{ 0.15, 0.06, 0.15 },
					{ PURPLE },
					"pulse",
					"pulse"
				),
			},
		},
		-- [10] decree_shot (260, once per decreed shot (rec.Bm) on the firing die, cosmetic only): a quick lilac rim pulse
		-- plus a crown glint, so each +100% shot reads without the held loop changing.
		{
			name = "decree_shot",
			dur_ms = 260,
			layers = {
				flat("dec_shot_rim", "RING", "RingThin", "low", 0, 260, 3.6, RING, "outCubic", {
					lifetime = 0.26,
					size_start = 2.6,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
				}),
				glow(
					"dec_shot_glow",
					"full",
					0,
					220,
					2.6,
					GLOWR,
					{ att_offset = { 0, 1.0, 0 }, size_start = 1.4, alpha_keys = SOFT(0.5, 0.6, 1) }
				),
			},
		},
	},
	-- Status: the padlock on a locked (opponent) die. Plays at ctx.cf, so everything is lifted; the die is never covered.
	status = {
		start = {
			dur_ms = 300,
			layers = {
				lockBody("lock_slam", "CORE", "low", 0, 300, 2.2, {
					alpha_keys = SOFT(0.4, 0.5, 0.6),
					lifetime = 0.3,
					att_offset = { 0, 2.8, 0 },
					size_keys = { { 0, 4.4 }, { 0.5, 1.5 }, { 1, 1.7 } },
				}),
				lockArc("lock_shackle", "RING", "full", 0, 300, 2.0, {
					lifetime = 0.3,
					att_offset = { 0, 3.7, 0 },
					size_keys = { { 0, 3.0 }, { 0.5, 1.2 }, { 1, 1.3 } },
				}),
				em(
					"lock_chains",
					"SPARKS",
					"ChainLink",
					"low",
					0,
					300,
					0.8,
					{ LILAC, PURPLE, IRON3 },
					"linearOut",
					"linearOut",
					{
						count = 6,
						lifetime = 0.3,
						speed_range = { 4, 9 },
						spread = 180,
						att_offset = { 0, 1.0, 0 },
						rot = { 10, 80 },
						rot_speed = { -300, 300 },
					}
				),
				em(
					"lock_dim",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					300,
					2.6,
					{ IRON2, IRON, IRON },
					"easeOut",
					"linearOut",
					{
						count = 3,
						lifetime = 0.3,
						size_start = 1.4,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = SOFT(0.75, 0.75, 1),
						neon = false,
					}
				),
			},
		},
		loop = {
			dur_ms = 1000,
			loop = true,
			layers = {
				lockBody("lock_padlock", "CORE", "low", 0, 1000, 1.7, {
					count = 1,
					rate = 3,
					lifetime = 2,
					size_start = 1.6,
					att_offset = { 0, 2.8, 0 },
					alpha_keys = SOFT(0.2, 0.4, 0.2),
					upright = true,
				}),
				lockArc("lock_padlock_arc", "RING", "full", 0, 1000, 1.3, {
					count = 1,
					rate = 3,
					lifetime = 2,
					size_start = 1.2,
					att_offset = { 0, 3.7, 0 },
					alpha_keys = SOFT(0.3, 0.45, 0.3),
				}),
				em(
					"lock_chain_ring",
					"RING",
					"RingDash",
					"low",
					0,
					1000,
					2.0,
					{ PURPLE, LILAC, PURPLE },
					"linear",
					"linearOut",
					{
						count = 1,
						rate = 3,
						lifetime = 2,
						size_start = 2.0,
						upright = true,
						orient = "VelocityPerpendicular",
						speed = 0.01,
						spread = 0,
						rot = { 11, 37 },
						rot_speed = { 36, 44 },
						att_offset = { 0, 0.9, 0 },
						squash = 0.25,
						alpha_keys = SOFT(0.3, 0.3, 0.3),
						neon = true,
					}
				),
				em(
					"lock_dim_loop",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					1000,
					2.4,
					{ IRON2, IRON, IRON },
					"easeInOut",
					"pulse",
					{
						count = 1,
						rate = 3,
						lifetime = 2,
						size_start = 2.0,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = SOFT(0.6, 0.5, 0.6),
						neon = false,
					}
				),
				em(
					"lock_glint",
					"SPARKS",
					"Sparkle4",
					"full",
					0,
					1000,
					0.8,
					{ PALE, LILAC, PURPLE },
					"linearOut",
					"linearOut",
					{
						count = 1,
						rate = 6,
						lifetime = 0.5,
						speed_range = { 0.5, 1.5 },
						spread = 180,
						rot = { 8, 52 },
						rot_speed = { -90, 90 },
						att_offset = { 0, 1.0, 0 },
						alpha_keys = { { 0, 0.2 }, { 0.5, 0.45 }, { 1, 1 } },
					}
				),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				plate("lock_break", "SPARKS", "low", 0, 300, 0.7, { PURPLE, PURPLE, IRON3 }, "linearOut", {
					count = 6,
					lifetime = 0.3,
					speed_range = { 4, 9 },
					spread = 180,
					accel = { 0, -14, 0 },
					att_offset = { 0, 2.8, 0 },
					squash = 0.3,
					alpha_keys = { { 0, 0.7 }, { 0.6, 0.7 }, { 1, 1 } },
				}),
				em(
					"lock_chains_fall",
					"SPARKS",
					"ChainLink",
					"low",
					0,
					300,
					0.8,
					{ PURPLE, PURPLE, IRON3 },
					"linearOut",
					"linearOut",
					{
						count = 4,
						lifetime = 0.3,
						speed_range = { 2, 4 },
						spread = 120,
						accel = { 0, -16, 0 },
						att_offset = { 0, 1.0, 0 },
						alpha_keys = { { 0, 0.7 }, { 0.6, 0.7 }, { 1, 1 } },
						rot = { 10, 80 },
						rot_speed = { -300, 300 },
					}
				),
				glow(
					"lock_undim",
					"full",
					0,
					300,
					2.0,
					{ PURPLE, PURPLE, DEEP },
					{ count = 1, size_start = 0.8, alpha_keys = SOFT(0.8, 0.85, 1), att_offset = { 0, 0.9, 0 } }
				),
			},
		},
	},
	-- Merge (1500, the signature): an iron slab hammer drops (200-300), impact flash at 300, the stamp holds, ground ring,
	-- cracks radiate, pillar of light rises (200-800), purple screen tint. The lane stage is ability [1]/[2]/[3] or [4]-[6].
	merge = {
		dur_ms = 1500,
		layers = {
			em("md_hammer", "CORE", "square", "low", 180, 140, 2.6, { IRON3, IRON2, IRON2 }, "snap", "linearOut", {
				count = 3,
				lifetime = 0.14,
				size_start = 2.4,
				emit_dir = "Bottom",
				speed_range = { 24, 28 },
				spread = 0,
				att_offset = { 0, 5.9, 0 },
				squash_keys = { { 0, 0.5 }, { 1, 0.5 } },
				rot = { 8, 14 },
				alpha_keys = { { 0, 0.05 }, { 0.7, 0.15 }, { 1, 1 } },
				neon = false,
			}),
			flash("md_impact", "low", 300, 150, 4.6, { att_offset = { 0, 1, 0 } }),
			stamp("md_stamp", "full", 300, 1200, 3.5, {
				lifetime = 1.2,
				size_start = 1.5,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			}),
			plate("md_cracks", "SPARKS", "full", 300, 400, 1.0, PLATE, "linearOut", {
				count = 12,
				lifetime = 0.4,
				speed_range = { 10, 20 },
				spread = 180,
				emit_dir = "Top",
				att_offset = { 0, 0.6, 0 },
				squash = 0.45,
				rot = { 0, 360 },
				rot_speed = { -200, 200 },
			}),
			flat("mb_ring", "RING", "Shockwave", "low", 0, 500, 6.0, RING, "outCubic", {
				lifetime = 0.5,
				size_start = 1.0,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
			em("mc_pillar", "GLOW", "Streak", "full", 200, 600, 2.2, { LILAC, PURPLE, DEEP }, "easeOut", "linearOut", {
				count = 4,
				lifetime = 0.6,
				speed_range = { 2, 5 },
				spread = 10,
				squash = -0.5,
				orient = "VelocityParallel",
				emit_dir = "Top",
				att_offset = { 0, 0.8, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.35 }, { 1, 1 } },
				neon = true,
			}),
			plain("mc_tint", "SCREEN", "screen", "full", 200, 600, { 0.25, 0.1, 0.25 }, { PURPLE }, "pulse", "pulse"),
		},
	},
	-- Summon (550): a hammer-mark stamps the floor (backOut), three plates spiral out, lilac glints, light.
	summon = {
		dur_ms = 550,
		layers = {
			stamp("summon_stamp", "low", 0, 450, 3.6, { lifetime = 0.45, size_start = 1.0 }),
			plate("summon_chips", "SPARKS", "low", 0, 400, 0.8, { LILAC, PURPLE, PURPLE }, "linearOut", {
				count = 3,
				lifetime = 0.4,
				speed_range = { 4, 8 },
				spread = 180,
				att_offset = { 0, 1.0, 0 },
				squash = 0.2,
			}),
			em(
				"summon_sparks",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				350,
				0.9,
				{ LILAC, PURPLE, PURPLE },
				"linearOut",
				"linearOut",
				{
					count = 8,
					lifetime = 0.35,
					speed_range = { 6, 12 },
					spread = 180,
					rot = { 8, 52 },
					rot_speed = { -120, 120 },
					att_offset = { 0, 1.0, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
				}
			),
			light("summon_light", "full", 0, 500, 6.0, 2.0, "easeInOut", "die"),
		},
	},
}

return M03
