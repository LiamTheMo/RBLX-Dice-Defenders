--!strict
-- TEMPORARY profile for L08 Arbiter: a copy of the old L02 profile until this die gets its own VFX pass.
-- L08 Forge (Legendary), schema 2, EMITTER-FIRST (W-155/W-186): look only, the server owns every number (the free pip-1
-- die, the forge cadence and all damage are the server's; nothing here gates a reward). Source: _work_vfx\dice\L08\study.json
-- + emitter_build.md. Zero meshes: the gold diamond is a Star4 emitter, molten drops are Spike teardrops, embers are Ember
-- dots, heat is a SoftGlow under a dark amber ramp, smoke is short Smoke1, rings/scorch/puddles are decals on the ground.
-- Palette: pale gold core -> #FFD34D -> #FF8A00 -> #E65100, dark amber #8B4A00 only as the under-layer; no white stops.
-- Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, flight emitters locked_to_part.
local L08 = {}

local HOT, GOLD, MOLTEN, BASE, DARK = "#FFE48A", "#FFD34D", "#FF8A00", "#E65100", "#8B4A00"
local RAMP = { HOT, GOLD, MOLTEN } -- core / diamond
local BODY = { GOLD, MOLTEN, BASE } -- drops, embers
local HEAT = { GOLD, MOLTEN, DARK } -- glow: ends dark amber so it reads on bright ground
local SMOKE = { "#7A5A48", "#4A3A32", "#2A2420" }

L08.schema = 2
L08.id = "L08"
L08.name = "Arbiter"
L08.palette = { hot = GOLD, mid = MOLTEN, cool = BASE }

-- Emitter layer. o = extra fields (count, rate, lifetime, speed, spread, squash, rot, orient, att_offset, ...).
-- Floating text label (schema-2 text layer): the text is ctx.badgeText (server pip count), none without it.
local function tx(id: string, at: number, dur: number, color: string, rise: number)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full", -- Low keeps <= 2 non-flash layers: the label is dropped on Low
		start_ms = at,
		dur_ms = dur,
		curves = { size = "backOut", alpha = "snap" },
		colors = { color },
		size_studs = { 2.0, rise, 2.0 },
		count = 0,
		anchor = "die",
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

-- Flat decal on the ground (ring, puddle, scorch).
local function dc(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	alphaC: string,
	o: { [string]: any }?
)
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = "decal",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = at,
		dur_ms = dur,
		curves = { size = "outCubic", alpha = alphaC },
		colors = colors,
		size_studs = { size, 1, size },
		count = 0,
		anchor = "ground",
	}
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies on the floor
local DROP = { squash = -0.6, orient = "VelocityParallel", spread = 180 } -- Spike teardrop thrown outward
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

local function flash(id: string, at: number, dur: number, s: number)
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, RAMP, "easeOut", "decay", {
		count = 1,
		lifetime = 0.1,
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.35, 0.5, 1),
	})
end

-- The gold diamond: a Star4 with unequal spin so it never reads as an equal-armed plus.
local function diamond(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000 + 0.05,
		size_start = 0.4 * s,
		rot = { 6, 34 },
		rot_speed = { -60, -25 },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "Star4", tier, at, dur, s, RAMP, "outCubic", "linearOut", t)
end

local function drops(id: string, at: number, dur: number, n: number, speed: { number }, o: { [string]: any }?)
	local t: { [string]: any } =
		{ count = math.max(1, math.ceil(n * 0.5)), lifetime = 0.4, speed_range = speed, size_start = 0.3 }
	for k, v in DROP do
		t[k] = v
	end
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Spike", "full", at, dur, 0.55, BODY, "linearOut", "linearOut", t)
end

local function embers(id: string, at: number, dur: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = math.max(1, math.ceil(n * 0.5)),
		lifetime = 0.7,
		speed_range = { 2, 5 },
		spread = 180,
		accel = { 0, -10, 0 },
		rot = { 0, 360 },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Ember", "full", at, dur, 0.35, BODY, "linearOut", "linearOut", t)
end

local function puff(id: string, at: number, dur: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = math.max(1, math.ceil(n * 0.5)),
		lifetime = 0.5,
		speed = { 0.5, 2 },
		spread = 90,
		neon = false,
		alpha_keys = { { 0, 0.5 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SMOKE-DUST", "Smoke1", "full", at, dur, 1.0, SMOKE, "outExpo", "linearOut", t)
end

-- Hit beat. p = { dur, flash, flashMs, core, coreMs, glow, glowMs, ring, ringMs, drops, embers, smoke, smokeMs } (peaks in
-- studs, ms integers); normal (ring = 0) is sheet-strict: no ring, no smoke, molten drops land at +200.
local function hit(sfx: string, p: { number })
	local layers = {
		flash("hit_flash" .. sfx, 0, p[3], p[2]),
		diamond(
			"hit_core" .. sfx,
			"low",
			0,
			if p[8] == 0 then 140 else p[5],
			p[4],
			if p[8] == 0 then { rot = { 40, 50 } } else nil
		),
		glow("hit_glow" .. sfx, "low", 0, if p[8] == 0 then 220 else p[7], if p[8] == 0 then 6.5 else p[6], {
			alpha_keys = if p[8] == 0 then SOFT(0.0, 0.2, 0.7) else SOFT(0.4, 0.6, 1),
			neon = true,
		}),
	}
	if p[8] == 0 then
		table.insert(
			layers,
			dc("hit_ring_normal", "RING", "RingThin", "full", 0, 280, 7, { MOLTEN, MOLTEN, BASE }, "linearOut", {
				alpha_keys = { { 0, 0.1 }, { 1, 1 } },
			})
		)
		table.insert(layers, drops("hit_drops", 40, 220, 16, { 6, 12 }, { lifetime = 0.3, size_start = 0.5 }))
		return { dur_ms = 300, layers = layers }
	end
	local id = if sfx == "_heavy" then "" else sfx -- heavy keeps the study ids hit_ring / hit_sparks / hit_smoke
	local ringColors = { MOLTEN, MOLTEN, BASE }
	table.insert(
		layers,
		dc(
			"hit_ring" .. id,
			"RING",
			"RingThin",
			"full",
			0,
			p[9],
			p[8],
			ringColors,
			"linearOut",
			{ alpha_keys = { { 0, 1 }, { 1, 0.5 } } }
		)
	)
	table.insert(layers, drops("hit_sparks" .. id, 0, p[1], p[10], { 4, 9 + (p[1] - 400) / 25 }, { lifetime = 0.4 }))
	table.insert(layers, embers("hit_embers" .. sfx, 0, p[1], p[11]))
	table.insert(layers, puff("hit_smoke" .. id, 0, p[13], p[12], { colors = { MOLTEN, BASE, DARK } }))
	return { dur_ms = p[1], layers = layers }
end

L08.beats = {
	-- Idle: the signature diamond hovers over the die in a soft heat halo, embers rise (badge pips and light dropped).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_halo", "GLOW", "SoftGlow", "low", 0, 2000, 1.8, { MOLTEN, MOLTEN, BASE }, "easeInOut", "pulse", {
				rate = 1.5,
				lifetime = 2,
				size_start = 1.5,
				alpha_keys = SOFT(0.8, 0.55, 0.8),
			}),
			em("idle_diamond", "CORE", "Star4", "low", 0, 2000, 1.2, { GOLD, MOLTEN, BASE }, "easeInOut", "pulse", {
				rate = 1.5,
				lifetime = 2,
				size_start = 0.9,
				rot = { 8, 38 },
				rot_speed = { 0, 0 },
				att_offset = { 0, 0.9, 0 },
				alpha_keys = SOFT(0.4, 0.25, 0.4),
			}),
			em("idle_embers", "SPARKS", "Ember", "full", 0, 2000, 0.24, BODY, "linearOut", "linearOut", {
				rate = 2,
				lifetime = 2,
				speed = { 0.8, 1.6 },
				spread = 25,
				emit_dir = "Top",
			}),
		},
	},
	-- Fire (250): diamond forms, flat heat ring, rising drops + a short puff, flash at the launch (200-250).
	fire = {
		dur_ms = 250,
		layers = {
			glow("fire_halo", "low", 0, 200, 2.2),
			diamond("fire_core", "low", 0, 200, 1.6, { lifetime = 0.25 }),
			em(
				"fire_ring",
				"RING",
				"RingThin",
				"full",
				0,
				200,
				2.6,
				{ GOLD, MOLTEN, MOLTEN },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.2,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					att_offset = { 0, 0.6, 0 },
				}
			),
			drops("fire_embers", 0, 200, 6, { 3, 6 }, { emit_dir = "Top", spread = 25, lifetime = 0.3 }),
			puff("fire_smoke", 0, 200, 3, { lifetime = 0.3 }),
			flash("fire_flash", 200, 50, 1.8),
		},
	},
	-- Flight (200 -> 533): solid gold diamond + orange halo + two fat world-space streaks + molten drops. Windows 0 -> beat.
	-- Non-spark sizes stay <= 1.5 (head-size rule, Layers.travelScale) so the diamond is not shrunk.
	flight = {
		dur_ms = 533,
		layers = {
			em(
				"flight_core",
				"CORE",
				"L02_Diamond2",
				"low",
				0,
				533,
				1.8,
				{ GOLD, GOLD, GOLD },
				"easeOut",
				"linearOut",
				{
					rate = 18,
					count = 1,
					lifetime = 0.2,
					size_start = 1.6,
					squash = 0,
					rot = { 0, 0 },
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					speed = 1.5,
					spread = 0,
					locked_to_part = true,
					alpha_keys = { { 0, 0.05 }, { 0.7, 0.15 }, { 1, 1 } },
				}
			),
			em(
				"flight_trail",
				"SPARKS",
				"Streak",
				"low",
				0,
				533,
				3.6,
				{ GOLD, GOLD, MOLTEN },
				"linearOut",
				"linearOut",
				{
					rate = 28,
					count = 1,
					lifetime = 0.35,
					size_start = 3.6,
					speed = { 1, 3 },
					spread = 5,
					squash = -0.6,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					att_offset = { 0, 0.1, 4.68 },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.45 }, { 1, 1 } },
				}
			),
			em(
				"flight_trail2",
				"SPARKS",
				"Streak",
				"full",
				0,
				533,
				3.2,
				{ MOLTEN, MOLTEN, BASE },
				"linearOut",
				"linearOut",
				{
					rate = 28,
					count = 1,
					lifetime = 0.35,
					size_start = 3.2,
					speed = { 1, 3 },
					spread = 5,
					squash = -0.6,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					att_offset = { 0, -0.1, 4.16 },
					alpha_keys = { { 0, 0.15 }, { 0.6, 0.5 }, { 1, 1 } },
				}
			),
			em(
				"flight_glow",
				"GLOW",
				"SoftGlow",
				"full",
				0,
				533,
				1.5,
				{ MOLTEN, MOLTEN, BASE },
				"linearOut",
				"linear",
				{
					rate = 12,
					count = 1,
					lifetime = 0.25,
					size_start = 1.2,
					locked_to_part = true,
					alpha_keys = SOFT(0.55, 0.7, 1),
				}
			),
			em("flight_sparks", "SPARKS", "Ember", "full", 0, 533, 0.8, BODY, "linearOut", "linearOut", {
				rate = 12,
				count = 1,
				lifetime = 0.5,
				size_start = 0.8,
				speed = { 1, 3 },
				spread = 30,
				emit_dir = "Back",
				accel = { 0, -8, 0 },
			}),
		},
	},
	hit = {
		normal = hit("", { 300, 2.6, 50, 2.4, 110, 4.4, 300, 0, 0, 0, 0, 0, 0 }),
		heavy = hit("_heavy", { 400, 2.6, 60, 3.4, 150, 4.4, 350, 7, 240, 14, 8, 6, 300 }),
		boss = hit("_boss", { 650, 4.5, 80, 5.4, 200, 6.5, 450, 8, 360, 30, 12, 8, 550 }),
	},
	-- Abilities: 1 pip fill, 2 telegraph on the empty cell, 3 the free die rises (gap bar dropped: it was a badge).
	ability = {
		{
			name = "pip_fill",
			dur_ms = 400,
			layers = {
				flash("pip_flash", 0, 60, 3.5),
				glow("pip_halo", "low", 0, 120, 5),
				drops("pip_drops", 0, 120, 10, { 6, 12 }, { emit_dir = "Top", spread = 30, lifetime = 0.25 }),
				tx("pip_count", 0, 400, HOT, 0.9), -- "n/4": the server's merge count toward the next free die
			},
		},
		{
			name = "telegraph",
			dur_ms = 250,
			layers = {
				dc("tele_puddle", "DECAL", "SoftGlow", "low", 0, 250, 3.2, HEAT, "linearOut"),
				dc("tele_ring", "RING", "RingThin", "low", 0, 250, 3.4, { GOLD, MOLTEN, MOLTEN }, "linearOut"),
				drops("tele_drops", 0, 250, 10, { 3, 7 }, { emit_dir = "Top", spread = 25, lifetime = 0.4 }),
				em(
					"tele_shafts",
					"CORE",
					"Streak",
					"full",
					0,
					250,
					2.2,
					{ GOLD, MOLTEN, BASE },
					"easeIn",
					"linearOut",
					{
						count = 2,
						lifetime = 0.35,
						speed = { 3, 6 },
						spread = 14,
						squash = -0.5,
						orient = "VelocityParallel",
						emit_dir = "Top",
					}
				),
			},
		},
		{
			name = "spawn",
			dur_ms = 600,
			layers = {
				flash("spawn_flash", 250, 60, 2.6),
				em(
					"spawn_core",
					"CORE",
					"HardGlow",
					"low",
					250,
					350,
					2.6,
					{ BASE, MOLTEN, DARK },
					"backOut",
					"linearOut",
					{
						count = 2,
						lifetime = 0.35,
						size_start = 0.6,
						speed = { 1, 2 },
						spread = 8,
						emit_dir = "Top",
						neon = false,
						alpha_keys = SOFT(0.45, 0.5, 1),
					}
				),
				em(
					"spawn_godrays",
					"CORE",
					"Streak",
					"full",
					250,
					350,
					3.0,
					{ GOLD, MOLTEN, BASE },
					"easeOut",
					"linearOut",
					{
						count = 3,
						lifetime = 0.5,
						speed = { 3, 7 },
						spread = 16,
						squash = -0.5,
						orient = "VelocityParallel",
						emit_dir = "Top",
					}
				),
				dc("spawn_ring", "RING", "Shockwave", "low", 250, 250, 5, { GOLD, MOLTEN, MOLTEN }, "linearOut"),
				drops("spawn_sparks", 250, 250, 20, { 6, 12 }, { lifetime = 0.5 }),
				puff("spawn_steam", 250, 250, 4, { lifetime = 0.3 }),
				{
					id = "spawn_tint",
					role = "SCREEN",
					kind = "screen",
					tier = "full",
					start_ms = 250,
					dur_ms = 250,
					curves = { size = "pulse", alpha = "pulse" },
					colors = { MOLTEN },
					size_studs = { 0.25, 0.25, 0.25 },
					count = 0,
				},
			},
		},
	},
	-- Status: scorch on the enemy base (start), steady heat glow (loop), a ready glint at the end (stop).
	-- Glows are full-tier SoftGlow bursts of 3, lifted (R12); the pip badges and lights are dropped (R15).
	status = {
		start = {
			dur_ms = 400,
			layers = {
				flash("pip_flash_start", 0, 60, 1.2),
				dc("scorch_disc", "DECAL", "SoftGlow", "low", 0, 400, 2.6, HEAT, "linearOut"),
				glow(
					"status_start_glow",
					"full",
					0,
					400,
					2.0,
					{ count = 1, att_offset = { 0, 0.9, 0 }, alpha_keys = SOFT(0.4, 0.5, 1) }
				),
				embers("status_start_embers", 0, 400, 6, { speed_range = { 1, 3 }, spread = 40, lifetime = 0.5 }),
			},
		},
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				em("loop_glow", "GLOW", "SoftGlow", "low", 0, 2000, 1.8, HEAT, "easeInOut", "pulse", {
					rate = 2,
					lifetime = 2,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = SOFT(0.7, 0.45, 0.7),
				}),
				em("loop_embers", "SPARKS", "Ember", "full", 0, 2000, 0.24, BODY, "linearOut", "linearOut", {
					rate = 2,
					lifetime = 1.5,
					speed = { 0.8, 1.6 },
					spread = 25,
					emit_dir = "Top",
					att_offset = { 0, 0.6, 0 },
				}),
			},
		},
		stop = {
			dur_ms = 650,
			layers = {
				flash("end_ready_glint", 500, 100, 1.0),
				glow("status_end_glow", "low", 0, 650, 2.0, { count = 1, att_offset = { 0, 0.9, 0 } }),
				embers("status_end_embers", 0, 650, 6, { speed_range = { 1, 3 }, spread = 40 }),
			},
		},
	},
	-- Merge (800): dust under a base-colour bloom, flare, ground shockwave, drops + rising mini diamonds, god-ray streaks.
	merge = {
		dur_ms = 800,
		layers = {
			puff("merge_dust", 0, 350, 6, { lifetime = 0.3, spread = 80, att_offset = { 0, 0.5, 0 } }),
			drops("merge_sparks", 0, 500, 14, { 4, 7 }, { lifetime = 0.5 }),
			flash("merge_flare", 0, 200, 3.0),
			dc("merge_ring", "RING", "Shockwave", "low", 0, 400, 8, { GOLD, GOLD, MOLTEN }, "linearOut"),
			em("merge_core", "CORE", "SoftGlow", "low", 0, 200, 3.0, { BASE, BASE, DARK }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.2,
				alpha_keys = SOFT(0.5, 0.35, 1),
			}),
			em("merge_diamonds", "CORE", "Star4", "full", 100, 500, 0.9, RAMP, "outCubic", "linearOut", {
				count = 2,
				lifetime = 0.7,
				size_start = 0.5,
				speed = { 3, 5 },
				spread = 25,
				emit_dir = "Top",
				rot = { 6, 40 },
				rot_speed = { -90, 90 },
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } },
			}),
			em(
				"merge_godrays",
				"GLOW",
				"Streak",
				"full",
				0,
				800,
				2.4,
				{ GOLD, MOLTEN, BASE },
				"easeOut",
				"linearOut",
				{
					count = 3,
					lifetime = 0.8,
					speed = { 2, 5 },
					spread = 18,
					squash = -0.5,
					orient = "VelocityParallel",
					emit_dir = "Top",
				}
			),
		},
	},
	-- Summon (400): the free pip-1 die appears (the die itself is the server's): puddle + ring, ghost rise, flash, drops.
	summon = {
		dur_ms = 400,
		layers = {
			dc("sm_puddle", "DECAL", "SoftGlow", "low", 0, 300, 3.2, HEAT, "linearOut"),
			em("sm_core", "CORE", "HardGlow", "low", 0, 400, 1.8, { BASE, MOLTEN, DARK }, "backOut", "linearOut", {
				count = 2,
				lifetime = 0.4,
				size_start = 0.5,
				speed = { 1, 2 },
				spread = 8,
				emit_dir = "Top",
				neon = false,
				alpha_keys = SOFT(0.45, 0.5, 1),
			}),
			flash("sm_flash", 200, 60, 2.2),
			drops("sm_sparks", 200, 200, 10, { 4, 8 }, { lifetime = 0.3 }),
			dc("sm_ring", "RING", "Shockwave", "full", 0, 400, 4.4, { GOLD, MOLTEN, MOLTEN }, "linearOut"),
			em("sm_pillar", "GLOW", "Streak", "full", 0, 400, 2.6, { GOLD, MOLTEN, BASE }, "easeOut", "linearOut", {
				count = 2,
				lifetime = 0.55,
				speed = { 3, 6 },
				spread = 8,
				squash = -0.6,
				orient = "VelocityParallel",
				emit_dir = "Top",
			}),
		},
	},
}

return L08
