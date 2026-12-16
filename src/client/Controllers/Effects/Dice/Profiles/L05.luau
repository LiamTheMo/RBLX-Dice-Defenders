--!strict
-- TEMPORARY profile for L05 Gigabot: a copy of the old L07 profile until this die gets its own VFX pass.
-- L05 Sunder (Legendary), schema 2, EMITTER-FIRST (W-155/W-186): look only, the server owns every number (chunk, counter).
-- Source: _work_vfx\dice\L05\study.json + emitter_build.md. ZERO meshes (the held Fx_L07_* meshes are not used): the slash is
-- a red Spike + a shorter cream Streak on one rising diagonal, the crack is a vertical Spike plus Crack decals, the pips
-- are HardGlow dots, rings are Shockwave decals, the god-rays are Streak particles. Every ramp is 3-colour (cream ->
-- orange -> red), white is never a colour stop, flashes are SoftGlow. Legendary cap: 6 layers per beat (emitters of one
-- role are one layer), <= 6 emitters, live <= 100.
-- Palette (brief hexes): red #8C1D18, cream #F5E6C8, orange #FF6B35, smoke #9AA0A8.
-- Not expressible (see emitter_build.md): the chunk badge (LegendaryFx gui keeps the HP-bar drain), orbiting pips (the
-- loop beat has 5 static pips), decal rotation (one fissure decal, not two), hit-stop.
local L05 = {}

local CREAM, ORANGE, RED, DEEP, SMOKE, DUSK = "#F5E6C8", "#FF6B35", "#8C1D18", "#3A0F0C", "#9AA0A8", "#4A3A3A"
local HOT = { CREAM, ORANGE, RED }
local BODY = { ORANGE, RED, DEEP }
local DUSTY = { SMOKE, DUSK, DEEP }

L05.schema = 2
L05.id = "L05"
L05.name = "Gigabot"
L05.palette = { hot = CREAM, mid = ORANGE, cool = RED }
L05.every = 5 -- Config\Dice L05 pctHit.every; the live value comes from the record

-- Share of the enemy's max HP the server removed (chunk / maxHp), clamped; 0 when either is missing (DiceWiring proc ctx).
function L05.chunkFraction(chunk: number?, maxHp: number?): number
	if chunk == nil or maxHp == nil or chunk <= 0 or maxHp <= 0 then
		return 0
	end
	return math.clamp(chunk / maxHp, 0, 1)
end

local SLANT = -55 -- roll about Z: the slash rises ~35 degrees (draft p8)
local PX, PY = -0.574, 0.819 -- unit vector across the slash (perpendicular to the slant)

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

-- Decal (ground / die top / enemy): one colour, size grows by the size curve, opacity by the alpha curve.
local function dc(
	id: string,
	role: string,
	tex: string,
	tier: string,
	anchor: string,
	at: number,
	dur: number,
	size: number,
	color: string,
	sizeC: string,
	alphaC: string
)
	return {
		id = id,
		role = role,
		kind = "decal",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = { color },
		size_studs = { size, 1, size },
		count = 0,
		anchor = anchor,
	}
end

-- PointLight pulse: range, peak brightness; brightness follows the alpha curve.
local function lt(id: string, at: number, dur: number, range: number, peak: number, alphaC: string, anchor: string?)
	return {
		id = id,
		role = "LIGHT",
		kind = "light",
		tier = "full",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "snap", alpha = alphaC },
		colors = { ORANGE },
		size_studs = { range, peak, 1 },
		count = 0,
		anchor = anchor,
	}
end

-- Screen tint (<= 0.25) + FOV nudge degrees (<= 3).
local function sc(id: string, at: number, dur: number, tint: number, nudge: number)
	return {
		id = id,
		role = "SCREEN",
		kind = "screen",
		tier = "full",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "decay", alpha = "decay" },
		colors = { ORANGE },
		size_studs = { tint, nudge, 1 },
		count = 0,
	}
end

-- One slash blade on the rising diagonal, offset across it by s studs (Spike red body or Streak cream core).
local function blade(
	id: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	s: number,
	life: number,
	colors: { string },
	o: { [string]: any }?
)
	local l = em(id, "CORE", tex, tier, at, dur, size, colors, "outCubic", "linearOut", {
		count = 1,
		lifetime = life,
		speed = 3,
		spread = 0,
		squash = -0.4,
		rot = { 0, 0 },
		orient = "VelocityParallel",
		att_angles = { 0, 0, SLANT },
		att_offset = { PX * s, 1 + PY * s, 0 },
		size_keys = { { 0, size * 0.5 }, { 0.4, size }, { 1, size * 0.75 } },
		alpha_keys = { { 0, 0.1 }, { 0.6, 0.15 }, { 1, 1 } },
		neon = true,
	})
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

-- Soft glow flash (FLASH role; the hit glow shares the role so one layer carries both).
local function flash(
	id: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	life: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = life,
		size_keys = { { 0, size * 0.6 }, { 1, size } },
		alpha_keys = { { 0, 0.5 }, { 0.4, 0.5 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "FLASH", "SoftGlow", tier, at, dur, size, colors, "easeOut", "decay", t)
end

local function glow(
	id: string,
	at: number,
	dur: number,
	size: number,
	count: number,
	life: number,
	o: { [string]: any }?
)
	local l = em(id, "FLASH", "SoftGlow", "low", at, dur, size, { ORANGE, RED, RED }, "easeOut", "linearOut", {
		count = count,
		lifetime = life,
		size_start = size * 0.5,
		alpha_keys = { { 0, 0.7 }, { 0.5, 0.8 }, { 1, 1 } },
		neon = true,
	})
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

local function embers(
	id: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	count: number,
	life: number,
	speed: { number },
	o: { [string]: any }?
)
	local l = em(id, "SPARKS", "Ember", tier, at, dur, size, HOT, "snap", "linearOut", {
		count = count,
		lifetime = life,
		speed_range = speed,
		spread = 180,
		accel = { 0, -10, 0 },
		drag = 2,
		rot = { 0, 360 },
		neon = true,
	})
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

-- Hit beat; k = 1 / 1.4 / 1.9 (normal / heavy / boss). Heavy and boss add a ground ring decal (6 layers); the study nudge is dropped.
local function hit(sfx: string, durMs: number, k: number, ring: string?)
	local s = math.sqrt(k)
	local life = 0.2 + 0.03 * (k - 1)
	local slashDur = durMs - 10
	local boss = k > 1.5
	local layers = {
		flash("hit_flash" .. sfx, "low", 0, 60, 2.8 * s, { "#FFF2D0", CREAM }, 0.1, { att_offset = { 0, 1, 0 } }),
		glow("hit_glow" .. sfx, 0, 200, 2.8 * k, 1, 0.3, { att_offset = { 0, 1, 0 } }),
		blade(
			"hit_slash" .. sfx,
			"L07_Blade4",
			"low",
			0,
			slashDur,
			3.0 * k,
			0,
			life,
			HOT,
			{ orient = "FacingCamera", squash = -0.5, rot = { -35, -35 } }
		), -- r14: crimson slash sprite on a rising diagonal; hit_slash2 crosses it
		-- r13d: second slash crosses the first at +35 (the X)
		blade(
			"hit_slash2" .. sfx,
			"L07_Blade4",
			"full",
			15,
			slashDur - 15,
			2.6 * k,
			0,
			life,
			HOT,
			{ orient = "FacingCamera", squash = -0.5, rot = { 35, 35 } }
		),
		embers("hit_sparks" .. sfx, "low", 0, 200, 0.6, math.floor(3 * k), 0.4 + 0.05 * (k - 1), { 4, 9 * s }, {
			colors = BODY,
			att_offset = { 0, 1, 0 },
			accel = { 0, 0, 0 },
			drag = 4,
			alpha_keys = { { 0, 0.7 }, { 1, 1 } },
		}),
		em("hit_smoke" .. sfx, "SMOKE-DUST", "Smoke2", "full", 0, 250, 1.0 * s, DUSTY, "outExpo", "linearOut", {
			count = math.floor(1.2 * k),
			lifetime = 0.4,
			speed = 0.8,
			spread = 80,
			att_offset = { 0, 0.9, 0 },
			neon = false,
		}),
	}
	if ring then
		table.insert(
			layers,
			dc(ring, "RING", "Shockwave", "full", "ground", 0, durMs - 10, 4.5 * k, ORANGE, "outCubic", "linearOut")
		)
	end
	table.insert(layers, lt("hit_light" .. sfx, 0, 200, 2.5 * s, 1.0, "decay", "enemy"))
	return { dur_ms = durMs, layers = layers }
end

-- Hit-5 crack beat (500 ms): vertical Spike crack, ember burst, ring + fissure decals, tint. k scales boss.
local function crack(sfx: string, k: number)
	local layers = {
		flash("ab_flash" .. sfx, "low", 0, 60, 2.4 * k, { CREAM, ORANGE }, 0.12),
		tx("ab_chunk" .. sfx, 0, 500, if sfx == "" then "2%" else "0.5%", ORANGE, "enemy", 1.0), -- sheet HP badge; ctx.badgeText wins
		glow("ab_glow" .. sfx, 0, 300, 3.8 * k, 1, 0.4),
		em("ab_crack" .. sfx, "CORE", "Spike", "low", 0, 300, 4.8 * k, HOT, "outCubic", "linearOut", {
			count = 1,
			lifetime = 0.35,
			speed = 0.5, -- emission up the attachment's Y; VelocityParallel lays the bar along it (vertical)
			spread = 0,
			squash = -0.6,
			orient = "VelocityParallel",
			att_offset = { 0, 1.2, 0 },
			size_keys = { { 0, 0.5 * k }, { 0.3, 2.4 * k }, { 1, 2.2 * k } },
			alpha_keys = { { 0, 0.05 }, { 0.6, 0.15 }, { 1, 1 } },
			neon = true,
		}),
		dc(
			"ab_ring" .. sfx,
			"RING",
			"Shockwave",
			"full",
			"ground",
			0,
			240,
			if k > 1 then 5 else 7 * k,
			ORANGE,
			"outCubic",
			"linearOut"
		),
		dc("ab_fissure" .. sfx, "DECAL", "Crack", "full", "ground", 0, 400, 8 * k, ORANGE, "outCubic", "snap"),
	}
	if k > 1 then -- boss: the crack is drawn twice, 0.3 apart
		table.insert(
			layers,
			3,
			em("ab_crack2" .. sfx, "CORE", "Spike", "full", 0, 300, 3.8 * k, BODY, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				speed = 0.5,
				spread = 0,
				squash = -0.6,
				orient = "VelocityParallel",
				att_offset = { 0.3, 1.2, 0 },
				size_keys = { { 0, 0.5 * k }, { 0.3, 2.4 * k }, { 1, 2.2 * k } },
				alpha_keys = { { 0, 0.05 }, { 0.6, 0.15 }, { 1, 1 } },
				neon = true,
			})
		)
	end
	table.insert(layers, sc("ab_tint" .. sfx, 0, 250, if k > 1 then 0.15 else 0.25, if k > 1 then 0.3 else 0.2))
	return { name = if k > 1 then "crack_boss" else "crack", dur_ms = 500, layers = layers }
end

L05.beats = {
	-- Idle: the die-top crack glows, a rare glint, a slow ember-orange pulse (PointLight + SoftGlow).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			lt("idle_light", 0, 2000, 3.5, 0.5, "pulse"),
			dc("idle_crack", "DECAL", "Crack", "low", "die", 0, 2000, 5, ORANGE, "snap", "snap"),
			em(
				"idle_glint",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				2000,
				1.0,
				{ CREAM, ORANGE, RED },
				"outCubic",
				"linearOut",
				{
					rate = 3,
					lifetime = 0.5,
					size_start = 0.6,
					att_offset = { 0, 1.6, 0 },
					rot = { 11, 37 },
					neon = true,
				}
			),
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2000, 3.2, { ORANGE, RED, RED }, "easeOut", "snap", {
				rate = 4,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 0.85 }, { 0.4, 0.7 }, { 1, 0.9 } },
				neon = false,
			}),
		},
	},
	-- Fire (hits 1-4): the idle crack re-brightens, specks flow in, orange flash over the die at 100 ms.
	fire = {
		dur_ms = 140,
		layers = {
			lt("fire_light", 0, 100, 3.0, 0.6, "decay"),
			dc("fire_crack", "DECAL", "Crack", "low", "die", 0, 100, 5, ORANGE, "snap", "snap"),
			embers("fire_specks", "full", 0, 100, 0.6, 3, 0.15, { 5, 8 }, {
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				accel = { 0, 0, 0 },
			}),
			flash("fire_flash", "low", 100, 40, 1.8, { CREAM, ORANGE }, 0.1),
			glow("fire_glow", 0, 100, 2.6, 1, 0.2, { att_offset = { 0, 0.9, 0 } }),
		},
	},
	-- Flight (server stamp ~333 ms; the beat now spans 450 ms so every rate layer covers the whole shot, it was 80 ms and the
	-- bolt vanished): tilted cream blade (Chip, 25 deg, neon) + two world-space Streak tails (cream -> red 1.5, orange -> red
	-- 1.0) + orange embers + orange halo. Non-spark sizes <= 1.5 (head-size rule, Layers.travelScale: the old 4.5-stud tail
	-- shrank the blade to a third).
	flight = {
		dur_ms = 450,
		layers = {
			em("flight_core", "CORE", "L07_Blade4", "low", 0, 450, 1.8, { CREAM, ORANGE, RED }, "snap", "linearOut", {
				rate = 26,
				count = 1,
				lifetime = 0.4,
				size_start = 4.6,
				rot = { -20, -20 },
				locked_to_part = true,
				squash = 0.5, -- r13f: FacingCamera shows the blade face
				speed_range = { 0.3, 0.8 },
				spread = 2,
				emit_dir = "Front",
				orient = "FacingCamera",
				alpha_keys = { { 0, 0.05 }, { 1, 0.05 } },
				neon = true,
			}),
			em(
				"flight_trail",
				"SPARKS",
				"StreakRev",
				"low",
				0,
				450,
				2.0,
				{ ORANGE, ORANGE, RED },
				"linearOut",
				"linearOut",
				{
					rate = 40,
					count = 1,
					lifetime = 0.2,
					size_keys = { { 0, 5.5 }, { 1, 0.5 } },
					emit_dir = "Front",
					att_offset = { 0, 0, 3.8 },
					speed_range = { 1, 3 },
					spread = 3,
					squash = 0.5,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"flight_trail2",
				"SPARKS",
				"Streak",
				"full",
				0,
				450,
				1.8,
				{ ORANGE, ORANGE, RED },
				"linearOut",
				"linearOut",
				{
					rate = 26,
					count = 1,
					lifetime = 0.4,
					size_start = 2.8,
					emit_dir = "Front",
					speed_range = { 1, 3 },
					spread = 3,
					squash = 0,
					orient = "VelocityParallel",
					aim = true,
					att_offset = { 0, -0.1, 0.8 },
					alpha_keys = { { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"flight_sparks",
				"SPARKS",
				"Ember",
				"full",
				0,
				450,
				0.5,
				{ ORANGE, ORANGE, RED },
				"linearOut",
				"linearOut",
				{
					rate = 14,
					count = 2,
					lifetime = 0.45,
					size_start = 0.5,
					emit_dir = "Back",
					speed_range = { 2, 4 },
					spread = 25,
					rot = { 0, 360 },
					neon = true,
				}
			),
			em("flight_halo", "GLOW", "SoftGlow", "full", 0, 450, 1.5, { ORANGE, RED, DEEP }, "snap", "linearOut", {
				rate = 14,
				count = 1,
				lifetime = 0.3,
				size_start = 1.4,
				locked_to_part = true,
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			lt("flight_glow", 0, 450, 3.0, 0.6, "snap", "projectile"),
		},
	},
	hit = {
		normal = hit("", 250, 1, "hit_ring_normal"),
		heavy = hit("_heavy", 250, 1.4, "hit_ring"),
		boss = hit("_boss", 300, 1.9, "hit_ring_boss"),
	},
	ability = {
		crack("", 1),
		crack("_boss", 1.9),
		-- hit-5 wind-up (study fire_hit5, 340 ms): crack grows on the die top, specks gather, flash at 300. NOT routed yet
		-- (DiceVfxLogic.resolveBeat has no "pre" phase): wiring plays ability index 3.
		{
			name = "windup",
			dur_ms = 340,
			layers = {
				lt("fire5_light", 0, 300, 4.0, 1.2, "decay"),
				dc("fire5_crack", "DECAL", "Crack", "low", "die", 0, 300, 6, ORANGE, "outCubic", "snap"),
				embers("fire5_specks", "full", 0, 300, 0.6, 6, 0.2, { 5, 8 }, {
					rate = 20,
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					accel = { 0, 0, 0 },
				}),
				glow("fire5_glow", 0, 300, 3.4, 1, 0.4, { att_offset = { 0, 0.9, 0 }, tier = "full" }),
				flash("fire5_flash", "low", 300, 40, 2.6, { CREAM, ORANGE }, 0.1),
			},
		},
	},
	-- Counter pips: one lights per hit land (start), five steady dots (loop), reset (stop). Wiring plays only start.
	status = {
		start = {
			dur_ms = 80,
			layers = {
				em("pip_core", "CORE", "Ember", "low", 0, 80, 0.5, { ORANGE, ORANGE, RED }, "easeOut", "linearOut", {
					count = 3,
					spread = 180,
					speed = 0.8,
					lifetime = 0.45,
					size_keys = { { 0, 0.3 }, { 1, 0.15 } },
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.3 }, { 1, 1 } },
					att_offset = { 0, 0.9, 0 },
					neon = true,
				}),
				em("pip_glow", "GLOW", "SoftGlow", "full", 0, 80, 1.8, { ORANGE, RED, RED }, "outCubic", "linearOut", {
					count = 2,
					lifetime = 0.5,
					size_start = 1,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		loop = {
			dur_ms = 4000,
			loop = true,
			layers = {
				em("pip_core_loop", "CORE", "Ember", "low", 0, 4000, 0.5, { ORANGE, ORANGE, RED }, "easeOut", "snap", {
					rate = 2,
					lifetime = 1.6,
					size_keys = { { 0, 0.3 }, { 1, 0.15 } },
					att_offset = { 0, 2, 0 },
					spread = 180,
					speed = 0.6,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"pip_glow_loop",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					4000,
					1.6,
					{ ORANGE, RED, RED },
					"easeOut",
					"snap",
					{
						count = 2,
						rate = 2,
						lifetime = 1.6,
						size_start = 1,
						att_offset = { 0, 2, 0 },
						alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
		stop = {
			dur_ms = 150,
			layers = {
				em("pip_reset", "CORE", "Ember", "low", 0, 150, 1.0, { ORANGE, ORANGE, RED }, "easeOut", "linearOut", {
					count = 3,
					spread = 180,
					speed = 1.2,
					lifetime = 0.4,
					size_keys = { { 0, 0.35 }, { 1, 0.15 } },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
					att_offset = { 0, 0.9, 0 },
					neon = true,
				}),
				em(
					"pip_glow_end",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					150,
					1.6,
					{ RED, RED, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 2,
						lifetime = 0.4,
						size_start = 1,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
	},
	-- Merge (800 ms, note departure from R-025: the study defines one): flare + flash, embers, three Streak god-rays, a
	-- big ground ring, the crack drawn across the die top, tint pulse.
	merge = {
		dur_ms = 800,
		layers = {
			em(
				"merge_flare",
				"FLASH",
				"SoftGlow",
				"low",
				0,
				200,
				3.4,
				{ CREAM, ORANGE, RED },
				"easeOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.35,
					size_keys = { { 0, 1.6 }, { 1, 3.4 } },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}
			),
			flash("merge_flash", "low", 200, 60, 4.2, { CREAM, ORANGE }, 0.12),
			embers("merge_sparks", "full", 0, 500, 0.7, 7, 0.9, { 3, 9 }, { accel = { 0, 4, 0 } }),
			em("merge_godrays", "GLOW", "Streak", "full", 0, 700, 4.2, HOT, "outCubic", "linearOut", {
				count = 2,
				lifetime = 0.8,
				emit_dir = "Top",
				speed_range = { 0.5, 1.5 },
				spread = 22,
				squash = 0.5,
				orient = "VelocityParallel",
				att_offset = { 0, 1.5, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			dc("merge_ring", "RING", "Shockwave", "full", "ground", 0, 400, 8, ORANGE, "outCubic", "linearOut"),
			dc("merge_core", "DECAL", "Crack", "low", "die", 0, 700, 4.2, CREAM, "outCubic", "snap"),
			sc("merge_tint", 0, 250, 0.25, 0.15),
		},
	},
	-- Summon (400 ms): pillar glow rising, flash at 200 with six outward Spike shards, embers, small ground ring.
	summon = {
		dur_ms = 400,
		layers = {
			flash("sum_flash", "low", 0, 60, 2.4, { CREAM, ORANGE }, 0.12),
			em("sum_shards", "CORE", "Spike", "low", 0, 200, 1.4, HOT, "snap", "linearOut", {
				count = 3,
				lifetime = 0.4,
				speed_range = { 3, 6 },
				spread = 180,
				squash = -0.3,
				orient = "VelocityParallel",
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } },
				att_offset = { 0, 0.9, 0 },
				neon = true,
			}),
			embers("sum_sparks", "full", 0, 200, 0.6, 4, 0.5, { 2, 6 }),
			dc("sum_ring", "RING", "Shockwave", "full", "ground", 0, 200, 5, ORANGE, "outCubic", "linearOut"),
			glow("sum_glow", 0, 300, 2.6, 1, 0.4, { att_offset = { 0, 0.9, 0 }, role = "GLOW", tier = "full" }),
		},
	},
}

return L05
