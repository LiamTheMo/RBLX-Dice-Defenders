--!strict
-- L06 Pantheon (Legendary), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (+10% damage and +4%
-- speed per distinct die type, max 5; nothing here gates a reward or damage). Source: spec L06-pantheon.md +
-- _work_vfx\dice\L06\study.json, emitter_build.md. Zero meshes: the gem-in-ring bolt is a HardGlow gem under a squashed
-- RingThick, gem shards are neon squashed HardGlow, the halo is a RingThin plus three gem-coloured twinkle emitters, the
-- backdrop star is the flat C09_Star5 texture, ground rings are decals or flat RingThin. The ability is a count of distinct die
-- types (1..5): one beat per gem colour, count_up_<n> / count_down_<n>, so the wiring plays the beat by name (no tint override).
-- Palette: base #14204F, gold #E8B84A, glow #FFD36B, gems red / blue / green / yellow / purple, smoke #9AA0A8 (never #FFFFFF).
-- Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, flight head locked_to_part only.
local L06 = {}

local GOLD, GLOW, DEEP, SMOKE = "#E8B84A", "#FFD36B", "#A87420", "#9AA0A8"
local RED, BLUE, GREEN, YELLOW, PURPLE = "#E5484D", "#3E7BFA", "#3FCB6B", "#F5D547", "#A25CE8"
local DEEPRED = "#8A2230"
local GEMS = { RED, BLUE, GREEN, YELLOW, PURPLE }
local RAMP = { GLOW, GOLD, DEEP } -- gold body, ends deep gold so it reads on bright ground
local HOT = { GLOW, GOLD, DEEP } -- heavy / boss glow ends neutral grey (stands in for the dropped smoke)
local RED_GLOW = { GLOW, RED, DEEPRED }
local ARM_A = { RED, YELLOW, GREEN } -- shard clusters: together they show all five gem hues
local ARM_B = { BLUE, PURPLE, RED } -- green here so normal / heavy hits show all five hues
local ARM_C = { GREEN, GREEN, GOLD }

L06.schema = 2
L06.id = "L06"
L06.name = "Pantheon"
L06.palette = { hot = GLOW, mid = GOLD, cool = "#14204F" }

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
local HALO_Y = 1.8 -- gem arc height above the die (study)

-- Gold backdrop star (idle + set_held). alpha_keys are TRANSPARENCY: the old 0.9 read as a grey ghost; neon keeps it gold.
local function starLayer(id: string, dur: number)
	return em(id, "GLOW", "C09_Star5", "full", 0, dur, 1.6, { GOLD, GOLD, DEEP }, "easeInOut", "pulse", {
		count = 1,
		rate = 2,
		lifetime = 1.6,
		size_start = 1.3,
		rot = { 11, 37 },
		rot_speed = { -14, -9 },
		orient = FLAT.orient,
		speed = FLAT.speed,
		spread = FLAT.spread,
		att_offset = { 0, -1.8, 0 },
		alpha_keys = SOFT(0.45, 0.3, 0.45),
		neon = true,
	})
end

-- Three halo gems (left / centre / right), each cycling two hues. burst at 0 + rate*lifetime = 4 keeps >= 3 always lit.
local function haloGems(prefix: string, dur: number)
	local out = {}
	local spec = {
		{ "c", { GREEN, YELLOW, GREEN }, 0, 0, "low" },
		{ "l", { RED, BLUE, RED }, -1.0, -0.3, "full" },
		{ "r", { PURPLE, YELLOW, PURPLE }, 1.0, -0.3, "full" },
	}
	for _, g in spec do
		table.insert(
			out,
			em(prefix .. g[1], "CORE", "HardGlow", g[5], 0, dur, 0.9, g[2], "easeInOut", "pulse", {
				count = 1,
				rate = 2.5,
				lifetime = 1.6,
				size_start = 0.75,
				squash = 0,
				att_offset = { g[3], HALO_Y + g[4], 0 },
				alpha_keys = SOFT(0.25, 0.1, 0.25),
				neon = true,
			})
		)
	end
	return out
end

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
	local t: { [string]: any } = { count = 1, lifetime = 0.08, size_start = 0.5 * s, alpha_keys = SOFT(0.5, 0.65, 1) }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, { "#FFF4D8", GOLD }, "easeOut", "decay", t)
end

-- Vertical streak (light shaft).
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
	return em(id, role, "Streak", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Gem shards: neon squashed HardGlow facets thrown outward (unequal rot, never exactly 0 / 90). Positive squash = thin (R17).
local function shards(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	s: number,
	colors: { string },
	speed: { number },
	life: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = n,
		lifetime = life,
		speed_range = speed,
		spread = 180,
		squash_keys = { { 0, 0.35 }, { 0.5, 0.45 }, { 1, 0.3 } },
		size_keys = { { 0, s }, { 1, 0.4 * s } },
		rot = { 11, 300 },
		rot_speed = { -120, 160 },
		alpha_keys = { { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "HardGlow", tier, at, dur, s, colors, "snap", "linearOut", t)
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
		count = n,
		lifetime = life,
		speed_range = speed,
		spread = 180,
		rot = { 8, 52 },
		rot_speed = { -90, 90 },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Sparkle4", tier, at, dur, 0.55, { GLOW, GOLD, DEEP }, "linearOut", "linearOut", t)
end

local function smoke(id: string, at: number, dur: number, n: number, s: number)
	return em(id, "SMOKE-DUST", "Smoke2", "full", at, dur, s, { SMOKE, SMOKE, SMOKE }, "outCubic", "linearOut", {
		count = n,
		lifetime = 0.45,
		size_start = 0.7 * s,
		speed = { 0.5, 1.5 },
		spread = 70,
		alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
		neon = false,
	})
end

local function hit(kind: string): { [string]: any }
	if kind == "normal" then
		return {
			dur_ms = 500,
			layers = {
				flash("hit_flash", 0, 50, 1.8),
				-- r13d: one layer per gem; a 3-stop ramp over the life blended red -> yellow into orange
				shards(
					"hit_core",
					"low",
					0,
					500,
					2,
					0.7,
					{ RED, RED, RED },
					{ 6, 11 },
					0.5,
					{ texture = "FxTex_Chip", neon = false }
				),
				shards(
					"hit_core_b",
					"full",
					0,
					450,
					2,
					0.7,
					{ BLUE, BLUE, BLUE },
					{ 4, 9 },
					0.45,
					{ texture = "FxTex_Chip", neon = false }
				),
				shards(
					"hit_core_c",
					"full",
					0,
					450,
					2,
					0.7,
					{ GREEN, GREEN, GREEN },
					{ 4, 9 },
					0.45,
					{ texture = "FxTex_Chip", neon = false }
				),
				shards(
					"hit_core_e",
					"full",
					0,
					450,
					2,
					0.7,
					{ PURPLE, PURPLE, PURPLE },
					{ 4, 9 },
					0.45,
					{ texture = "FxTex_Chip", neon = false }
				),
				glow("hit_glow", "low", 0, 300, 3.4, RED_GLOW),
				dc("hit_ring", "RING", "Shockwave", "full", 0, 220, 4.2, { GOLD, GOLD, GOLD }, "linearOut", {
					alpha_keys = { { 0, 0.0 }, { 0.7, 0.1 }, { 1, 1 } },
				}),
				dc("mark_decal", "DECAL", "Star4", "full", 0, 500, 1.8, { RED, RED, DEEPRED }, "linearOut"),
			},
		}
	elseif kind == "heavy" then
		return {
			dur_ms = 500,
			layers = {
				flash("heavy_flash", 0, 60, 3.0),
				shards("heavy_core", "low", 0, 500, 12, 1.3, ARM_A, { 4, 9 }, 0.5, { neon = false }),
				shards("heavy_core_b", "full", 0, 450, 10, 1.1, ARM_B, { 4, 9 }, 0.5, { neon = false }),
				glints("heavy_sparks", "full", 0, 450, 14, { 4, 9 }, 0.4),
				smoke("heavy_smoke", 0, 450, 6, 1.8),
				glow("heavy_glow", "low", 0, 350, 4.6, HOT),
				dc("heavy_ring", "RING", "Shockwave", "full", 0, 260, 5.0, { GLOW, GOLD, GOLD }, "linearOut", {
					alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				}),
			},
		}
	end
	return {
		dur_ms = 650,
		layers = {
			flash("boss_flash", 0, 70, 2.4, { lifetime = 0.06, alpha_keys = SOFT(0.65, 0.8, 1) }),
			shards("boss_core", "low", 0, 550, 10, 1.6, ARM_A, { 4, 10 }, 0.6, { neon = false }),
			shards("boss_core_b", "full", 0, 550, 8, 1.5, ARM_B, { 4, 10 }, 0.6, { neon = false }),
			shards("boss_core_c", "full", 0, 500, 7, 1.4, ARM_C, { 4, 10 }, 0.55, { neon = false }),
			glints("boss_sparks", "full", 0, 500, 30, { 4, 10 }, 0.5),
			glow("boss_glow", "low", 0, 450, 4.8, { GOLD, GOLD, SMOKE }, { alpha_keys = SOFT(0.65, 0.75, 1) }),
			dc("boss_rings", "RING", "Shockwave", "full", 0, 300, 6.5, { GLOW, GOLD, GOLD }, "linearOut", {
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
			}),
			dc("boss_ring_b", "RING", "Shockwave", "full", 180, 300, 7.5, { GOLD, GOLD, DEEP }, "linearOut", {
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
			}),
		},
	}
end

-- Count up (700): gem n lights. Gold spark rises to the halo, gem n pops, flare, ground pulse ring, glow; tint at n = 3 and 5.
local function countUp(n: number): { [string]: any }
	local c = GEMS[n]
	local layers: { { [string]: any } } = {
		glints("up_spark_" .. n, "full", 0, 250, 12, { 6, 9 }, 0.25, {
			emit_dir = "Top",
			spread = 25,
			att_offset = { 0, 0.4, 0 },
			size_start = 0.9,
			alpha_keys = { { 0, 0.05 }, { 0.5, 0.2 }, { 1, 1 } },
		}),
		em("up_core_" .. n, "CORE", "HardGlow", "low", 250, 300, 2.2, { c, c, c }, "snap", "linearOut", {
			count = 1,
			lifetime = 0.3,
			size_keys = { { 0, 1.4 }, { 0.5, 2.8 }, { 1, 2.0 } },
			squash = 0,
			att_offset = { 0, HALO_Y, 0 },
			alpha_keys = { { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } },
			neon = true,
		}),
		em("up_flash_" .. n, "FLASH", "SoftGlow", "low", 250, 300, 3.4, { GLOW, c, c }, "easeOut", "decay", {
			count = 1,
			lifetime = 0.3,
			size_start = 0.6,
			att_offset = { 0, HALO_Y, 0 },
			alpha_keys = SOFT(0.35, 0.5, 1),
		}),
		em("up_ring_" .. n, "RING", "RingThin", "full", 250, 350, 2.2, { c, c, c }, "outCubic", "linearOut", {
			count = 1,
			lifetime = 0.35,
			orient = FLAT.orient,
			speed = FLAT.speed,
			spread = FLAT.spread,
			att_offset = { 0, 0.2, 0 },
		}),
		glow("up_glow_" .. n, "full", 250, 450, 3.6, { GLOW, c, DEEP }, { att_offset = { 0, 0.9, 0 } }),
	}
	if n == 5 then -- full set: a gold second ring so it differs from 1..4 (emitter cap 6)
		table.insert(
			layers,
			em("up_ring2_5", "RING", "RingThin", "full", 350, 300, 3.5, { GOLD, GOLD, DEEP }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				att_offset = { 0, 0.2, 0 },
			})
		)
	end
	if n == 3 or n == 5 then
		table.insert(
			layers,
			plain("up_screen_" .. n, "SCREEN", "screen", "full", 250, 250, { 0.25, 0.1, 0.25 }, { c }, "pulse", "pulse")
		)
	end
	if n == 3 or n == 5 then -- Legendary cap 6: the tint beats trade their muzzle sparks for the tag
		table.remove(layers, 1)
	end
	table.insert(layers, tx("up_tag_" .. n, 0, 700, ("%d TYPES"):format(n), c, "die", 0.8))
	return { name = "count_up_" .. n, dur_ms = 700, layers = layers }
end

-- Count down (400): gem n dims. Core fades, sparks fall off the gem, a ring shrinks, glow drops.
local function countDown(n: number): { [string]: any }
	local c = GEMS[n]
	return {
		name = "count_down_" .. n,
		dur_ms = 400,
		layers = {
			em("down_core_" .. n, "CORE", "HardGlow", "low", 0, 300, 1.2, { c, c, DEEPRED }, "snap", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_keys = { { 0, 1.1 }, { 1, 0.7 } },
				squash = 0,
				att_offset = { 0, HALO_Y, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			glints("down_sparks_" .. n, "full", 0, 400, 6, { 0.5, 1.5 }, 0.4, {
				accel = { 0, -8, 0 },
				spread = 90,
				att_offset = { 0, HALO_Y, 0 },
			}),
			em("down_ring_" .. n, "RING", "RingThin", "full", 0, 300, 3.2, { c, c, c }, "linearOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_keys = { { 0, 3.2 }, { 1, 1.2 } },
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				att_offset = { 0, 0.2, 0 },
			}),
			glow("down_glow_" .. n, "low", 0, 400, 3.2, { GLOW, c, DEEP }, { att_offset = { 0, 0.9, 0 } }),
		},
	}
end

local ability = {}
for n = 1, 5 do
	table.insert(ability, countUp(n))
end
for n = 1, 5 do
	table.insert(ability, countDown(n))
end
-- Full set held (loop 2400): the backdrop star breathes behind a fan of five clearly readable gems, one per hue.
local heldGems = {
	{ "loop_gem_l2", BLUE, -2.1, -0.7, "full" },
	{ "loop_gem_l", RED, -1.05, -0.25, "low" },
	{ "loop_gem_c", GREEN, 0, 0.05, "low" },
	{ "loop_gem_r", PURPLE, 1.05, -0.25, "full" },
	{ "loop_gem_r2", YELLOW, 2.1, -0.7, "full" },
}
local heldLayers = { starLayer("loop_star", 2400) }
for _, g in heldGems do
	-- R19: burst at 0 + rate*lifetime = 4 keeps every gem lit; single hue, no GLOW stop, so nothing washes to cream
	table.insert(
		heldLayers,
		em(g[1], "CORE", "HardGlow", g[5], 0, 2400, 1.7, { g[2], g[2], g[2] }, "easeInOut", "pulse", {
			count = 1,
			rate = 2.5,
			lifetime = 1.6,
			size_start = 1.4,
			squash = 0,
			att_offset = { g[3], HALO_Y + g[4], 0 },
			alpha_keys = SOFT(0.2, 0.05, 0.2),
			neon = true,
		})
	)
end
table.insert(ability, { name = "set_held", dur_ms = 2400, loop = true, layers = heldLayers })

-- Per-gem shot beats (Beat 2-4): the shot cycles red / blue / green / yellow / purple. Appended after set_held, so indices 12-26:
-- gem_fire_n (muzzle accent at the die), gem_flight_n (on the projectile part for the flight window, like boost_shot),
-- gem_hit_n (impact accent at the enemy, on top of the normal / heavy / boss hit). n = gem 1..5. Look only.
for n = 1, 5 do
	local c = GEMS[n]
	local tint = { GLOW, c, c }
	local sparks = glints("gf_sparks_" .. n, "full", 0, 220, 10, { 4, 7 }, 0.25, {
		size_start = 0.9,
		spread = 14,
		emit_dir = "Bottom",
		att_offset = { 0, HALO_Y, 0 },
	})
	sparks.colors = tint
	table.insert(ability, {
		name = "gem_fire_" .. n,
		dur_ms = 250,
		layers = {
			glow("gf_glow_" .. n, "low", 0, 220, 3.6, { GLOW, c, DEEP }, { att_offset = { 0, HALO_Y, 0 } }),
			em("gf_core_" .. n, "CORE", "HardGlow", "low", 0, 220, 1.6, { c, c, c }, "snap", "linearOut", {
				count = 1,
				lifetime = 0.22,
				size_keys = { { 0, 1.0 }, { 0.5, 1.8 }, { 1, 1.2 } },
				squash = 0,
				att_offset = { 0, HALO_Y, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"gf_ring_" .. n,
				"RING",
				"RingThick",
				"full",
				0,
				200,
				1.8,
				{ GLOW, GOLD, DEEP },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.25,
					size_start = 1.0,
					speed = { 6, 7 },
					spread = 0,
					emit_dir = "Bottom",
					att_offset = { 0, HALO_Y, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
				}
			),
			sparks,
			flash("gf_flash_" .. n, 150, 80, 2.4),
		},
	})
	table.insert(ability, {
		name = "gem_flight_" .. n,
		dur_ms = 333,
		layers = {
			em("gl_head_" .. n, "CORE", "HardGlow", "low", 0, 333, 1.1, { c, c, DEEPRED }, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.14,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.15 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("gl_trail_" .. n, "TRAIL", "Streak", "full", 0, 333, 1.7, { c, c, DEEP }, "linearOut", "linearOut", {
				rate = 26,
				lifetime = 0.35,
				speed = { 0.5, 1.5 },
				spread = 4,
				squash = -0.5,
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Back",
				alpha_keys = { { 0, 0.25 }, { 1, 1 } },
			}),
		},
	})
	table.insert(ability, {
		name = "gem_hit_" .. n,
		dur_ms = 350,
		layers = {
			em("gh_flash_" .. n, "FLASH", "SoftGlow", "low", 0, 100, 2.4, tint, "easeOut", "decay", {
				count = 1,
				lifetime = 0.1,
				size_start = 0.8,
				alpha_keys = SOFT(0.35, 0.5, 1),
			}),
			shards("gh_shards_" .. n, "full", 0, 350, 5, 0.9, { c, c, DEEP }, { 4, 8 }, 0.35),
			em("gh_ring_" .. n, "RING", "RingThin", "full", 0, 300, 3.0, { c, c, c }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.8,
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				att_offset = { 0, 0.2, 0 },
			}),
		},
	})
end

local idleGems = haloGems("idle_gem_", 3000)
L06.beats = {
	-- Idle (3000 loop): warm light, a faint turning five-point star, a gold halo ring over the die and three gem-coloured twinkles.
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 3000, 3.5, 0.45, "pulse", "die"),
			em("idle_glow", "GLOW", "SoftGlow", "full", 0, 3000, 3.2, RAMP, "easeOut", "snap", {
				count = 1,
				rate = 2,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 1 }, { 0.4, 0.55 }, { 1, 1 } },
				neon = false,
			}),
			starLayer("idle_star", 3000),
			em("idle_halo", "CORE", "RingThin", "low", 0, 3000, 1.25, { GLOW, GOLD, DEEP }, "easeInOut", "pulse", {
				count = 1,
				rate = 0.8,
				lifetime = 1.2, -- one ring at a time
				size_start = 1.05,
				att_offset = { 0, HALO_Y + 0.5, 0 },
				alpha_keys = SOFT(0.35, 0.2, 0.35),
			}),
			idleGems[1],
			idleGems[2],
			idleGems[3],
		},
	},
	-- Fire (250): a gem flares on the halo, the gold ring drops to the muzzle, light streams down, launch flash at 200-250.
	fire = {
		dur_ms = 250,
		layers = {
			light("fire_light", "full", 0, 200, 3.0, 1.2, "easeIn", "die"),
			em("fire_ring", "CORE", "RingThick", "low", 0, 200, 1.6, { GLOW, GOLD, DEEP }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.0,
				speed = { 6, 7 },
				spread = 0,
				emit_dir = "Bottom",
				att_offset = { 0, HALO_Y, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
			em("fire_glow", "GLOW", "SoftGlow", "low", 0, 200, 2.0, RED_GLOW, "easeIn", "linear", {
				count = 2,
				lifetime = 0.2,
				size_start = 0.8,
				att_offset = { 0, HALO_Y, 0 },
				alpha_keys = SOFT(0.5, 0.6, 1),
			}),
			glints("fire_sparks", "full", 0, 200, 0, { 5, 8 }, 0.2, {
				rate = 100,
				spread = 12,
				emit_dir = "Bottom",
				att_offset = { 0, HALO_Y, 0 },
			}),
			flash("fire_flash", 200, 50, 1.8),
		},
	},
	-- Flight (200 -> 533): faceted red gem (Chip diamond) inside a tumbling gold ring, red glow, a red -> gold streak left
	-- behind, gold glints. Windows 0 -> beat; non-spark sizes <= 1.8 (head-size rule, Layers.travelScale).
	flight = {
		dur_ms = 533,
		layers = {
			em("flight_core", "CORE", "L06_Gem3", "low", 0, 533, 1.4, { RED, RED, DEEPRED }, "snap", "linearOut", {
				count = 1,
				rate = 30,
				lifetime = 0.2,
				size_start = 1.4,
				locked_to_part = true,
				squash = 0, -- r14: upright symmetric kite sprite (long axis vertical), no tilt
				rot = { 0, 0 },
				alpha_keys = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_ring", "CORE", "RingThick", "full", 0, 533, 0.7, { GOLD, GOLD, DEEP }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.18,
				locked_to_part = true,
				squash = 0, -- r13c: full round ring around the gem, not a tilted spinning ellipse
				rot = { 0, 0 },
				alpha_keys = { { 0, 0.15 }, { 0.7, 0.25 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_trail", "SPARKS", "Streak", "low", 0, 533, 2.4, { RED, GOLD, GLOW }, "linearOut", "linearOut", {
				count = 2,
				rate = 60,
				lifetime = 0.35,
				size_start = 2.4,
				speed = { 0.5, 1.5 },
				spread = 4,
				squash = -0.6,
				att_offset = { 0, 0, 3.1 },
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Front",
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
			em(
				"flight_glow",
				"GLOW",
				"SoftGlow",
				"full",
				0,
				533,
				1.4,
				{ RED, RED, DEEPRED },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 20,
					lifetime = 0.2,
					size_start = 1.1,
					locked_to_part = true,
					alpha_keys = SOFT(0.25, 0.4, 1),
					neon = true,
				}
			),
			glints("flight_sparks", "full", 0, 533, 3, { 1, 3 }, 0.35, {
				rate = 20,
				size_start = 0.5,
				spread = 25,
				emit_dir = "Back",
			}),
			light("flight_light", "full", 0, 533, 3.0, 0.6, "easeInOut", "projectile"),
		},
	},
	hit = { normal = hit("normal"), heavy = hit("heavy"), boss = hit("boss") },
	ability = ability,
	-- Merge (800): the gems fly out, flare, ground ring, a light pillar, tint (dust dropped: layer cap).
	merge = {
		dur_ms = 800,
		layers = {
			glints("merge_sparks", "full", 0, 500, 14, { 3, 7 }, 0.5),
			flash("merge_flare", 0, 200, 3.4),
			shards("merge_core", "low", 0, 600, 3, 1.1, ARM_A, { 5, 8 }, 0.5),
			shards("merge_gems_b", "full", 0, 600, 3, 1.0, ARM_B, { 4, 7 }, 0.5),
			column("merge_pillar", "GLOW", "low", 0, 800, 4.4, { GLOW, GOLD, GOLD }, {
				lifetime = 0.6,
				speed = { 3, 6 },
				spread = 0,
				size_start = 1.6,
				att_offset = { 0, 0.4, 0 },
			}),
			dc("merge_ring", "RING", "Shockwave", "full", 0, 400, 6.0, { GLOW, GOLD, GOLD }, "linearOut"),
			plain("merge_tint", "SCREEN", "screen", "full", 0, 250, { 0.25, 0.05, 0.25 }, { GLOW }, "pulse", "pulse"),
		},
	},
	-- Summon (400): the halo ring drops onto the die, ring, sparks, light.
	summon = {
		dur_ms = 400,
		layers = {
			em("summon_halo", "CORE", "RingThick", "low", 0, 400, 2.2, { GLOW, GOLD, DEEP }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.4,
				size_keys = { { 0, 0.8 }, { 0.6, 2.2 }, { 1, 1.8 } },
				speed = { 2.5, 3 },
				spread = 0,
				emit_dir = "Bottom",
				att_offset = { 0, HALO_Y + 1.2, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
			dc("summon_ring", "RING", "Shockwave", "full", 0, 400, 3.6, { GLOW, GOLD, GOLD }, "linearOut"),
			glints("summon_sparks", "full", 0, 400, 8, { 2, 5 }, 0.4),
			light("summon_light", "full", 0, 400, 3.0, 1.2, "linearOut", "die"),
		},
	},
}

return L06
