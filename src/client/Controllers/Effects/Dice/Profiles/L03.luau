--!strict
-- TEMPORARY profile for L03 Lunaris: a copy of the old L10 profile until this die gets its own VFX pass.
-- L03 Prism (Legendary), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (the relay cadence,
-- Pr.cells, the Eclipse lock and all damage are the server's; nothing here gates a reward). Source: _work_vfx\dice\L03\study.json
-- + emitter_build.md. Zero meshes: the faceted glass diamond is a Star4 emitter with unequal spin, rays are Spike emitters,
-- blooms are SoftGlow, rings are flat RingThin emitters, the refraction fan is three flat coloured beams (violet / pink /
-- lavender). Palette (note hex, no white stops): lavender #C9A8FF -> pink #FF8AF4 -> violet #7C4DFF, deep violet #2A1766
-- only as the under-layer; cyan #7FD8FF appears only on spectrum glints (the prism "split light" hint, no rainbow fan).
-- R-005 holds: no triangle outline, no stripes. Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash
-- layers, flight emitters on the orb are locked_to_part, the trail stays behind (unlocked, Back, offset).
-- Abilities: [1] proc (neighbour re-fire), [2] charge (Pq), [3] fan (beam per Pr.cells entry), [4] trigger (Pr.t accents).
local L03 = {}

local LAV, PINK, VIOLET, DEEP = "#C9A8FF", "#FF8AF4", "#7C4DFF", "#2A1766"
local RAMP = { LAV, PINK, VIOLET } -- diamond / core / rays: pale lavender -> pink -> violet
local HEAT = { PINK, VIOLET, DEEP } -- glow: ends deep violet so it reads on bright ground
local RIM = { PINK, VIOLET, VIOLET } -- rings keep one bright SOFT stop
local SPEC = { LAV, PINK, VIOLET } -- spectrum glints
local SMOKE = { "#6A5C94", "#4A4A52", DEEP } -- grey-violet cloud

L03.schema = 2
L03.id = "L03"
L03.name = "Lunaris"
L03.palette = { hot = PINK, mid = VIOLET, cool = DEEP }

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

-- Non-emitter layer (beam, light, screen, decal) with an explicit size triple.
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

local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies on the floor
local DROP = { squash = -0.6, orient = "VelocityParallel", spread = 180, drag = 3 } -- Spike ray thrown outward
local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

-- Soft bloom: the one glow every beat leans on. Peak size `s`, starts small so it grows.
local function glow(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.35 * s,
		alpha_keys = SOFT(0.4, 0.6, 1),
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, HEAT, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow tinted to the die colour, alpha capped near 0.65 (never a Star flare).
local function flash(id: string, at: number, dur: number, s: number)
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, RAMP, "easeOut", "decay", {
		count = 1,
		lifetime = 0.1,
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.35, 0.5, 1),
	})
end

-- The faceted glass diamond: a Star4 with unequal spin so it never reads as an equal-armed plus.
local function diamond(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000 + 0.05,
		size_start = 0.4 * s,
		rot = { 6, 34 },
		rot_speed = { -70, -30 },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "Star4", tier, at, dur, s, RAMP, "outCubic", "linearOut", t)
end

-- Spike rays / sparks thrown outward (unequal speeds = unequal lengths).
local function rays(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	s: number,
	speed: { number },
	o: { [string]: any }?
)
	local t: { [string]: any } = { count = n, lifetime = 0.25, speed_range = speed, size_start = 0.4 * s }
	for k, v in DROP do
		t[k] = v
	end
	local spec = o ~= nil and o.spectrum == true
	for k, v in o or {} do
		if k ~= "spectrum" then
			t[k] = v
		end
	end
	return em(id, "SPARKS", "Spike", tier, at, dur, s, if spec then SPEC else RAMP, "linearOut", "linearOut", t)
end

-- Tiny glints beyond the rays (spectrum tinted).
local function flecks(id: string, tier: string, at: number, dur: number, n: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.45,
		speed_range = { 5, 11 },
		spread = 180,
		drag = 3,
		rot = { 6, 40 },
		rot_speed = { -120, 120 },
		alpha_keys = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Sparkle4", tier, at, dur, s, SPEC, "linearOut", "linearOut", t)
end

-- Short grey-violet cloud under the glow (<= 0.3 s, end size <= 1).
local function puff(id: string, at: number, dur: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.4,
		size_start = 0.5,
		speed_range = { 0.5, 2 },
		spread = 90,
		rot = { 0, 360 },
		neon = false,
		alpha_keys = { { 0, 0.5 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SMOKE-DUST", "Smoke2", "full", at, dur, 1.0, SMOKE, "outExpo", "linearOut", t)
end

-- Flat ring lying on the floor (stacked count = n).
local function ring(id: string, tier: string, at: number, dur: number, size: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = dur / 1000,
		size_start = 0.8,
		att_offset = { 0, 0.6, 0 },
		orient = FLAT.orient,
		speed = FLAT.speed,
		spread = FLAT.spread,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "RING", "RingThin", tier, at, dur, size, RIM, "outCubic", "linearOut", t)
end

-- Hit beat; k = 1 normal, 1.4 heavy, 1.9 boss (W-051). Normal: flash, diamond, rays + flecks, glow, smoke (5 layers, 6
-- emitters). Heavy / boss swap the flecks for the flat ring (6 emitters). Peaks stay die-relative, boss never fills the frame.
local function hit(
	sfx: string,
	durMs: number,
	k: number,
	nRays: number,
	nFlecks: number,
	nSmoke: number,
	ringSize: number
)
	local layers = {
		flash("hit_flash" .. sfx, 0, 90 + 10 * (k - 1), 3.0 * k ^ 0.75),
		diamond("hit_core" .. sfx, "low", 0, 90 + 20 * (k - 1), 2.0 * k ^ 0.8, { lifetime = 0.14 }),
		rays(
			"hit_rays" .. sfx,
			"low",
			0,
			250 + 50 * (k - 1),
			nRays,
			0.9 * k ^ 0.8,
			{ 7 * k ^ 0.4, 14 * k ^ 0.4 },
			{ lifetime = 0.34 + 0.05 * (k - 1) }
		),
		glow("hit_glow" .. sfx, "full", 40, 210 + 90 * (k - 1), 3.0 * k, { lifetime = 0.25 + 0.1 * (k - 1) }),
	}
	if ringSize > 0 then
		local rid = if sfx == "_heavy" then "" else sfx -- heavy keeps the study id hit_ring
		table.insert(layers, ring("hit_ring" .. rid, "full", 0, 250 + 100 * (k - 1), ringSize, 1))
	end
	if nFlecks > 0 then
		table.insert(layers, flecks("hit_flecks" .. sfx, "full", 0, 300, nFlecks, 0.4))
	end
	if nSmoke > 0 then
		table.insert(layers, puff("hit_smoke" .. sfx, 50, 250 + 50 * (k - 1), nSmoke))
	end
	return { dur_ms = durMs, layers = layers }
end

L03.beats = {
	-- Idle (+ the floating accent): a glass diamond hovers over the die in a violet halo with two small gems and slow glints,
	-- a thin flat rim breathes at the top face. Crystal / gems sit ~3 studs above the top, never larger than the fire orb.
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_rim", "RING", "RingThin", "low", 0, 2400, 2.0, RIM, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 1.3,
				att_offset = { 0, 0.5, 0 },
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				alpha_keys = SOFT(0.75, 0.5, 0.75),
			}),
			em("acc_crystal", "CORE", "Star4", "low", 0, 2400, 2.6, RAMP, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 2.0,
				rot = { 10, 40 },
				rot_speed = { 34, 46 },
				att_offset = { 0, 1.2, 0 },
				alpha_keys = SOFT(0.4, 0.2, 0.4),
			}),
			em("acc_glow", "GLOW", "SoftGlow", "full", 0, 2400, 1.9, HEAT, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 1.5,
				att_offset = { 0, 1.2, 0 },
				alpha_keys = SOFT(0.8, 0.55, 0.8),
			}),
			em("acc_gem_b", "CORE", "Star4", "full", 0, 2400, 1.2, { PINK, PINK, VIOLET }, "easeInOut", "pulse", {
				count = 1,
				rate = 1.9,
				lifetime = 1.6,
				size_start = 1.0,
				rot = { 20, 52 },
				rot_speed = { -30, -18 },
				att_offset = { 0.7, 1.0, 0.2 },
				alpha_keys = SOFT(0.5, 0.3, 0.5),
			}),
			em("acc_gem_c", "CORE", "Star4", "full", 0, 2400, 1.0, { LAV, LAV, PINK }, "easeInOut", "pulse", {
				count = 1,
				rate = 1.9,
				lifetime = 1.6,
				size_start = 0.8,
				rot = { 14, 64 },
				rot_speed = { 20, 34 },
				att_offset = { -0.7, 1.6, -0.2 },
				alpha_keys = SOFT(0.5, 0.3, 0.5),
			}),
			flecks("idle_glint", "full", 0, 2400, 1, 0.35, {
				rate = 3,
				lifetime = 2,
				speed_range = { 0.3, 0.8 },
				att_offset = { 0, 1.2, 0 },
				alpha_keys = SOFT(0.2, 0.4, 1),
			}),
		},
	},
	-- Fire (260): motes gather in, the glow swells over the die, a diamond and a flash at the launch (120-260).
	fire = {
		dur_ms = 260,
		layers = {
			em("fire_gather", "SPARKS", "HardGlow", "full", 0, 150, 0.45, SPEC, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.15,
				speed_range = { 4, 8 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				squash = 0,
				alpha_keys = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
			}),
			glow("fire_glow", "low", 0, 200, 2.4, { att_offset = { 0, 1, 0 } }),
			diamond("fire_core", "low", 60, 200, 1.25, { lifetime = 0.2, att_offset = { 0, 1, 0 } }),
			em("fire_flare", "FLASH", "SoftGlow", "low", 120, 140, 2.4, RAMP, "easeOut", "decay", {
				count = 1,
				lifetime = 0.12,
				size_start = 1.0,
				att_offset = { 0, 1, 0 },
				alpha_keys = SOFT(0.35, 0.5, 1),
			}),
		},
	},
	-- Flight: horizontal faceted diamond (Chip, long axis along travel) + white-hot pink centre + bright pink bloom ride the orb
	-- (locked), a fat soft streak stays behind (unlocked, Back, joined to the body), pink sparkles shed behind. Windows 0 -> 500.
	-- Non-spark sizes <= 1.5 (head-size rule, Layers.travelScale).
	flight = {
		dur_ms = 500,
		layers = {
			em("flight_core", "CORE", "L10_Diamond3", "low", 0, 500, 1.2, { LAV, LAV, VIOLET }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.3,
				size_start = 1.2,
				squash = 0,
				speed_range = { 0.3, 0.8 },
				spread = 2,
				emit_dir = "Front",
				orient = "VelocityParallel",
				aim = true,
				locked_to_part = true,
				alpha_keys = { { 0, 0.1 }, { 0.7, 0.15 }, { 1, 1 } },
			}),
			em("flight_orb", "GLOW", "L10_Orb3", "full", 0, 500, 1.2, { LAV, PINK, VIOLET }, "snap", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.3,
				size_start = 1.2,
				squash = 0,
				locked_to_part = true,
				alpha_keys = SOFT(0.7, 0.75, 1), -- faint secondary glow behind the gem head
			}),
			-- white-hot centre: a small bright-tint bead (no white stop)
			em(
				"flight_hot",
				"CORE",
				"HardGlow",
				"full",
				0,
				500,
				0.6,
				{ "#E8B8FF", "#FF8AF4", VIOLET },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 14,
					lifetime = 0.3,
					size_start = 0.6,
					squash = 0,
					locked_to_part = true,
					alpha_keys = { { 0, 0.95 }, { 0.7, 0.95 }, { 1, 1 } }, -- faint: the white-pink centre was the only blown part
				}
			),
			em("flight_glow", "GLOW", "SoftGlow", "full", 0, 500, 1.2, { PINK, PINK, VIOLET }, "snap", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.4,
				size_start = 1.2,
				locked_to_part = true,
				alpha_keys = SOFT(0.65, 0.75, 1),
			}),
			em(
				"flight_trail",
				"SPARKS",
				"Streak",
				"low",
				0,
				500,
				3.3,
				{ "#E8B8FF", PINK, VIOLET },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 26,
					lifetime = 0.4,
					size_start = 3.3,
					att_offset = { 0, 0, 3.55 },
					emit_dir = "Front",
					speed_range = { 1, 3 },
					spread = 3,
					squash = -0.3,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
				}
			),
			-- pink sparkles shed behind (the Spike rays were hair-thin and read as rays, not shimmer)
			em("flight_sparks", "SPARKS", "Sparkle4", "full", 0, 500, 0.7, SPEC, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.5,
				size_start = 0.7,
				speed_range = { 1, 3 },
				spread = 35,
				emit_dir = "Back",
				rot = { 8, 52 },
				rot_speed = { -90, 90 },
			}),
		},
	},
	hit = {
		normal = hit("", 350, 1, 6, 4, 1, 0),
		heavy = hit("_heavy", 500, 1.4, 8, 0, 1, 2.9),
		boss = hit("_boss", 600, 1.9, 10, 0, 2, 3.8),
	},
	-- Abilities (relay): [1] proc = a neighbour re-fires (Pr.t, per Pr.cells entry, at that die), [2] charge = Pq marker 550 ms
	-- before Pr.t at the source die, [3] fan = beam from the source to each neighbour (Pr.t - 150), [4] trigger = accents once
	-- at Pr.t.  [5] cycle_fill = the proposed vortex ring (loop).
	ability = {
		{
			name = "proc",
			dur_ms = 300,
			layers = {
				flash("proc_flash", 0, 100, 3.0),
				glow("proc_glow", "low", 40, 260, 3.4, { lifetime = 0.26 }),
				diamond("proc_diamond", "low", 0, 200, 2.0, { lifetime = 0.2 }),
				ring("proc_ring", "full", 50, 250, 3.5, 1),
				rays("proc_sparks", "full", 0, 300, 5, 0.8, { 6, 12 }, { lifetime = 0.4, spectrum = true }),
			},
		},
		{
			name = "charge",
			dur_ms = 400,
			layers = {
				em("charge_gather", "SPARKS", "HardGlow", "full", 0, 200, 0.45, SPEC, "linearOut", "linearOut", {
					rate = 10,
					lifetime = 0.25,
					speed_range = { 5, 9 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 1, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
				}),
				em("charge_glow", "GLOW", "SoftGlow", "low", 0, 400, 3.6, HEAT, "easeIn", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.5,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.8, 0.5 }, { 1, 1 } },
				}),
				diamond("charge_crystal", "low", 0, 400, 2.4, { lifetime = 0.4, att_offset = { 0, 1.4, 0 } }),
				ring("charge_bands", "full", 0, 400, 2.6, 1, {
					size_keys = { { 0, 2.6 }, { 1, 1.0 } },
					size_start = nil,
					alpha_keys = { { 0, 0.6 }, { 0.7, 0.4 }, { 1, 1 } },
				}),
			},
		},
		{
			-- the refraction fan: three flat coloured beams stacked (wide violet, pink edge, thin lavender core) + origin flash
			name = "fan",
			dur_ms = 150,
			layers = {
				plain(
					"fan_bloom",
					"TRAIL",
					"beam",
					"full",
					0,
					150,
					{ 0.6, 0.6, 0.6 },
					{ VIOLET },
					"outCubic",
					"linearOut"
				),
				plain(
					"fan_edge",
					"TRAIL",
					"beam",
					"low",
					0,
					150,
					{ 0.35, 0.35, 0.35 },
					{ PINK },
					"outCubic",
					"linearOut"
				),
				plain(
					"fan_core",
					"TRAIL",
					"beam",
					"low",
					0,
					150,
					{ 0.12, 0.12, 0.12 },
					{ LAV },
					"outCubic",
					"linearOut"
				),
				em("fan_origin", "FLASH", "SoftGlow", "low", 0, 150, 3.6, RAMP, "easeOut", "decay", {
					count = 1,
					lifetime = 0.15,
					size_start = 1.0,
					alpha_keys = SOFT(0.35, 0.5, 1),
				}),
			},
		},
		{
			name = "trigger",
			dur_ms = 500,
			layers = {
				em(
					"trig_flare",
					"FLASH",
					"SoftGlow",
					"low",
					0,
					120,
					7.2,
					RAMP,
					"easeOut",
					"decay",
					{ count = 1, lifetime = 0.12, size_start = 3.0, alpha_keys = SOFT(0.1, 0.3, 1) }
				),
				diamond("trig_pop", "low", 0, 300, 3.0, { lifetime = 0.3 }),
				plain(
					"trig_light",
					"LIGHT",
					"light",
					"full",
					0,
					300,
					{ 6, 3, 1 },
					{ PINK },
					"easeInOut",
					"linearOut",
					{
						anchor = "die",
					}
				),
				plain("trig_tint", "SCREEN", "screen", "full", 0, 500, { 0.2, 0.1, 0.1 }, { VIOLET }, "pulse", "pulse"),
			},
		},
		-- [5] cycle_fill (loop 1200, held on the source die from each Pr.t until the next Pq charge): the proposed violet vortex ring
		-- at the die base (transparency 0.85, spin 30 -> 120 deg/s) with a soft bloom and rising spectrum motes. The "N s" label is a badge.
		{
			name = "cycle_fill",
			dur_ms = 1200,
			loop = true,
			layers = {
				ring("cycle_fill", "low", 0, 1200, 2.4, 1, {
					rate = 2,
					lifetime = 1.6,
					size_start = 1.4,
					att_offset = { 0, 0.3, 0 },
					rot_speed = { 30, 120 },
					alpha_keys = SOFT(0.85, 0.8, 0.9),
				}),
				glow("cycle_fill_glow", "full", 0, 1200, 1.8, {
					rate = 2,
					lifetime = 1.6,
					size_start = 1.2,
					att_offset = { 0, 0.4, 0 },
					alpha_keys = SOFT(0.85, 0.75, 0.9),
				}),
				flecks("cycle_fill_motes", "full", 0, 1200, 1, 0.3, {
					rate = 2,
					lifetime = 1.6,
					speed_range = { 0.4, 1.2 },
					spread = 30,
					accel = { 0, 1, 0 },
					att_offset = { 0, 0.4, 0 },
				}),
			},
		},
	},
	-- Status: the lock on an Eclipse die, only when the server sent Pr.lk (the 'N s' label is a badge that never renders).
	status = {
		start = {
			dur_ms = 800,
			layers = {
				tx("lock_time", 0, 800, nil, PINK, "die", 0.8), -- "N s": the server lock window (ctx.badgeText)
				ring("lock_plate", "low", 0, 250, 1.45, 1),
				rays(
					"lock_motes",
					"low",
					0,
					250,
					2,
					0.3,
					{ 0.5, 1.5 },
					{ lifetime = 0.4, spectrum = true, spread = 180 }
				),
				glow("lock_glow", "full", 0, 250, 1.4, { count = 1, att_offset = { 0, 0.9, 0 } }),
			},
		},
		loop = {
			dur_ms = 1200,
			loop = true,
			layers = {
				ring(
					"lock_plate_loop",
					"low",
					0,
					1200,
					1.6,
					1,
					{ rate = 2.5, lifetime = 1.6, size_start = 1.2, alpha_keys = SOFT(0.6, 0.45, 0.6) }
				),
				flecks("lock_motes_loop", "low", 0, 1200, 1, 0.35, {
					rate = 2.5,
					lifetime = 1.6,
					speed_range = { 0.5, 1.5 },
					spread = 30,
					accel = { 0, 1, 0 },
					att_offset = { 0, 0.9, 0 },
				}),
				glow("lock_glow_loop", "full", 0, 1200, 2.0, {
					count = 1,
					rate = 2.5,
					lifetime = 1.6,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = SOFT(0.6, 0.65, 1),
				}),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				ring("lock_plate_end", "low", 0, 300, 1.8, 1),
				flecks(
					"lock_motes_end",
					"full",
					0,
					300,
					3,
					0.35,
					{ speed_range = { 2, 5 }, spread = 90, att_offset = { 0, 0.9, 0 } }
				),
			},
		},
	},
	-- Merge (800): flash + bloom + diamond rise, spectrum sparks and spiral motes, ground ring, god-ray streaks, a faint tint.
	merge = {
		dur_ms = 800,
		layers = {
			flash("ma_flare", 0, 120, 3.4),
			rays("md_spectrum", "full", 0, 400, 6, 0.7, { 4, 9 }, { lifetime = 0.6, spectrum = true }),
			em(
				"mb_motes",
				"SPARKS",
				"HardGlow",
				"full",
				0,
				650,
				0.4,
				{ PINK, VIOLET, VIOLET },
				"linearOut",
				"linearOut",
				{
					count = 5,
					lifetime = 0.7,
					speed_range = { 1.5, 4 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Outward",
					accel = { 0, 3, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
				}
			),
			em("mc_godrays", "GLOW", "Streak", "full", 200, 600, 2.1, { LAV, PINK, VIOLET }, "easeOut", "linearOut", {
				count = 2,
				lifetime = 0.8,
				speed_range = { 3, 7 },
				spread = 16,
				squash = -0.5,
				orient = "VelocityParallel",
				emit_dir = "Top",
			}),
			glow("mb_glow", "full", 0, 400, 3.6),
			diamond("mb_core", "low", 100, 500, 1.8, {
				lifetime = 0.5,
				speed_range = { 1, 2.5 },
				spread = 10,
				emit_dir = "Top",
			}),
			plain(
				"mb_ring",
				"RING",
				"decal",
				"low",
				0,
				500,
				{ 6, 1, 6 },
				RIM,
				"outCubic",
				"linearOut",
				{ anchor = "ground", texture = "FxTex_RingThin" }
			),
			plain("mc_tint", "SCREEN", "screen", "full", 200, 600, { 0.2, 0.1, 0.1 }, { VIOLET }, "pulse", "pulse"),
		},
	},
	-- Summon (550): a pale-violet diamond rises in a light pillar of Streaks, spectrum sparks, two stacked flat rings.
	summon = {
		dur_ms = 550,
		layers = {
			diamond("sm_diamond", "low", 0, 300, 1.4, {
				lifetime = 0.3,
				speed_range = { 1, 2.5 },
				spread = 8,
				emit_dir = "Top",
				att_offset = { 0, 0.8, 0 },
			}),
			rays("sm_sparks", "full", 0, 400, 5, 0.7, { 3, 8 }, { lifetime = 0.6, spectrum = true }),
			ring("sm_ring", "low", 80, 320, 3.0, 1),
			glow("sm_glow", "full", 0, 400, 3.2, { att_offset = { 0, 1, 0 } }),
			em("sm_pillar", "GLOW", "Streak", "full", 0, 400, 1.8, { LAV, PINK, VIOLET }, "easeOut", "linearOut", {
				count = 2,
				lifetime = 0.6,
				speed_range = { 3, 6 },
				spread = 8,
				squash = -0.6,
				orient = "VelocityParallel",
				emit_dir = "Top",
			}),
		},
	},
}

return L03
