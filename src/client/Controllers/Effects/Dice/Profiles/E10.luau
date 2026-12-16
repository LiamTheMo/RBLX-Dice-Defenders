--!strict
-- TEMPORARY profile for E10 Shadowpack: a copy of the old E11 profile until this die gets its own VFX pass.
-- E10 Reaper (Epic), schema 2, EMITTER-FIRST (W-155): look only, the server owns every number (chunk, ring count, HP).
-- Source: _work_vfx\dice\E10\study.json + emitter_build.md. Zero meshes: the scythe slash is a thin diagonal Streak
-- (squash -0.85, rot 35) with a fanned aimed Streak for the open arc, souls are Wisp1 emitters, the counter ring is a flat
-- RingDash (broken ring) plus a RingThick ground decal, the swirl is a flat Spiral. Overgrowth recipe: pale head over
-- teal glow over desaturated smoke, unequal sizes / rot / speed, white only on flashes. Epic cap: 5 layers, 6 emitters.
-- Palette (study): base #1F1B2E (fade only), steel #A0A8C0, teal #7CF5D0, flash #E8FFF8; DEEP and PALE are shades of
-- the teal so a neon ramp never ends in the near-black base.
-- Dropped study layers (no schema-2 equivalent or cap pressure): lights, screen nudges, the chunk badge (badges do
-- not show in captures, R15), the chunk Highlight, the summon die_scale, the ring segment counter n/4 (see notes).
local E10 = {}

local FLASHC, PALE, TEAL, DEEP, STEEL, BASE = "#E8FFF8", "#E8FFF8", "#7CF5D0", "#A0A8C0", "#A0A8C0", "#1F1B2E" -- sheet palette only
local HEAD = { PALE, TEAL, DEEP } -- slash / head: pale -> teal -> deep teal
local GLOWC = { TEAL, TEAL, DEEP }
local SOUL = { STEEL, TEAL, BASE } -- wisps: desaturated steel -> teal -> the sheet base #1F1B2E
local SHARD = { PALE, TEAL, STEEL }
local RINGC = { STEEL, TEAL, DEEP }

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

-- Floating label (schema-2 text layer): ctx.badgeText when the wiring passes it, else the static text (nil = nothing).
local function tx(id: string, at: number, dur: number, text: string?, color: string, anchor: string, rise: number)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full",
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

-- A thin diagonal slash: a Streak squashed flat and turned `rot` degrees (never a star or cross).
local function slash(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	rot: number,
	o: { [string]: any },
	tex: string?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000 + 0.04,
		speed = 0.01,
		spread = 0,
		squash = -0.85,
		rot = { rot, rot + 2 },
		size_keys = { { 0, 0.5 * size }, { 0.35, size }, { 1, 0.85 * size } },
		alpha_keys = { { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, role, tex or "Streak", tier, at, dur, size, HEAD, "outCubic", "linearOut", t)
end

-- Hit beat; k grows slash / glow / shards with the enemy (normal 1, heavy 1.4, boss 1.9).
local function hit(sfx: string, k: number, shards: number, arcs: number)
	local layers = {
		em(
			"hit_flash" .. sfx,
			"FLASH",
			"SoftGlow",
			"low",
			0,
			90,
			3.6 * k ^ 0.6,
			{ FLASHC, TEAL },
			"easeOut",
			"decay",
			{
				count = 1,
				lifetime = 0.12,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}
		),
		slash("hit_streak" .. sfx, "FLASH", "low", 0, 160, 7 * k ^ 0.9, 0, { squash = 0 }, "E11_HitShards2"),
		em("hit_shards" .. sfx, "SPARKS", "Chip", "low", 30, 300, 1.1 * k, SHARD, "linearOut", "linearOut", {
			count = shards,
			lifetime = 0.3,
			speed_range = { 5, 10 },
			spread = 180,
			squash = 0.35,
			rot = { 0, 70 },
			rot_speed = { -240, 240 },
			neon = false,
		}),
		em("hit_glow" .. sfx, "GLOW", "SoftGlow", "full", 60, 250, 5 * k, GLOWC, "easeOut", "linearOut", {
			count = 1,
			lifetime = 0.3,
			alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			neon = true,
		}),
		em("hit_wisps" .. sfx, "SMOKE-DUST", "Wisp1", "full", 120, 500, 2.4 * k, SOUL, "outCubic", "linearOut", {
			count = 2,
			lifetime = 0.5,
			speed_range = { 0.6, 1.6 },
			spread = 70,
			accel = { 0, 2, 0 },
			rot = { 0, 360 },
			alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
			neon = true,
		}),
	}
	if arcs > 0 then -- heavy / boss: fast streaks fanned outward (study inner_arc)
		table.insert(
			layers,
			em("hit_inner_arc" .. sfx, "SPARKS", "Streak", "full", 40, 180, 3, HEAD, "linearOut", "linearOut", {
				count = arcs,
				lifetime = 0.14,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				speed_range = { 14, 26 },
				spread = 48,
				emit_dir = "Right", -- one-direction fan along the slash (sheet: inner arc, not a radial burst)
				squash = -0.8,
				orient = "VelocityParallel",
				neon = true,
			})
		)
	end
	return { dur_ms = 620, layers = layers }
end

E10.schema = 2
E10.id = "E10"
E10.name = "Shadowpack"
E10.palette = { hot = FLASHC, mid = TEAL, cool = DEEP }

-- Server-fed helpers kept from the first profile (DiceWiring ~1132): the ring has 4 steps (Config\Dice pctHit.every).
E10.CHUNK_EVERY = 4
E10.WINDUP_MS = 250
E10.DRAIN_MS = 400
E10.RESET_MS = 150

-- Fraction of the enemy's max HP the server tore off (chunk / maxHp), clamped; 0 when either is missing.
function E10.chunkFraction(chunk: number?, maxHp: number?): number
	if chunk == nil or maxHp == nil or chunk <= 0 or maxHp <= 0 then
		return 0
	end
	return math.clamp(chunk / maxHp, 0, 1)
end

-- "-N%" for floating text: one decimal at most, nil for no chunk.
function E10.chunkText(frac: number?): string?
	if frac == nil or frac <= 0 then
		return nil
	end
	return ("-%s%%"):format(tostring(math.floor(frac * 1000 + 0.5) / 10))
end

-- Data for the caller's HP-bar ghost (own gui, never parented to the enemy); reduced motion flashes it 150 ms.
function E10.ghostFor(chunk: number?, maxHp: number?, reduced: boolean?): { [string]: any }?
	local frac = E10.chunkFraction(chunk, maxHp)
	if frac <= 0 then
		return nil
	end
	return {
		fraction = frac,
		color = FLASHC,
		drainMs = if reduced then 150 else E10.DRAIN_MS,
		easing = if reduced then "linear" else "quadOut",
		sparks = not reduced,
	}
end

E10.beats = {
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			em("idle_rim_glow", "GLOW", "SoftGlow", "low", 0, 3000, 2.4, GLOWC, "easeOut", "snap", {
				rate = 1.5,
				lifetime = 2,
				size_start = 1.6,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_soul_wisps", "SMOKE-DUST", "Wisp1", "low", 0, 3000, 1.1, SOUL, "outCubic", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				speed_range = { 0.3, 0.8 },
				spread = 40,
				accel = { 0, 0.8, 0 },
				att_offset = { 0, 1, 0 },
				rot = { 0, 360 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"idle_edge_glint",
				"FLASH",
				"HardGlow",
				"full",
				0,
				3000,
				0.9,
				{ FLASHC, TEAL, DEEP },
				"linearOut",
				"linearOut",
				{
					rate = 1,
					lifetime = 1.2,
					att_offset = { 0, 1, 0 },
					speed_range = { 0.2, 0.6 },
					spread = 180,
					squash = 0,
					alpha_keys = { { 0, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
			em("idle_ring", "RING", "RingDash", "full", 0, 3000, 5.6, RINGC, "snap", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				flat = true,
				att_offset = { 0, 0.4, 0 },
				rot = { 20, 22 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 190,
		layers = {
			em("fire_gather", "SPARKS", "HardGlow", "low", 0, 100, 0.7, GLOWC, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.1,
				speed_range = { 4, 8 },
				att_offset = { 0, 1, 0 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				squash = 0,
				neon = true,
			}),
			em("fire_flare", "FLASH", "SoftGlow", "full", 70, 120, 2.2, { FLASHC, TEAL }, "backOut", "decay", {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- every rate emitter rides the head (locked_to_part) except the wisp tail left in the world; live ~34
		dur_ms = 400,
		layers = {
			em(
				"flight_core",
				"CORE",
				"HardGlow",
				"low",
				0,
				400,
				1.0,
				{ "#E8FFF8", "#7CF5D0", TEAL },
				"snap",
				"linearOut",
				{ -- fix13c: bright cream point head
					rate = 16,
					lifetime = 0.3,
					locked_to_part = true,
					squash = 0,
					alpha_keys = { { 0, 0.25 }, { 0.7, 0.4 }, { 1, 1 } }, -- fix13c; fix13b: smaller + dimmer so the head is jade not near-white; fix12: less over-exposed, reads teal not white
					neon = true,
				}
			),
			em(
				"flight_trail",
				"SPARKS",
				"CometTail",
				"low",
				0,
				400,
				1.4, -- fix13c: wider, wide end on the head
				{ TEAL, TEAL, "#1F6B58" },
				"snap",
				"linearOut",
				{
					rate = 32,
					lifetime = 0.7,
					att_offset = { 0, 0, 1.72 }, -- 1.4*(0.85+0.375), fix13e squash -0.5
					emit_dir = "Front",
					speed_range = { 0.1, 0.4 },
					spread = 2,
					squash = -0.5,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.85 }, { 0.5, 0.9 }, { 1, 1 } }, -- fix13d: fainter wedge so the arc leads from t=0
					neon = true,
				}
			),
			-- open tapered arc: the main smear behind the head
			em(
				"flight_arc_fan",
				"SPARKS",
				"E11_ScytheArc2",
				"full",
				0,
				400,
				3.2, -- fix13e: hooks overlap into one smear; fix13c: bolder open arc (fix12: one arc, not a fan of copies)
				{ TEAL, TEAL, STEEL },
				"linearOut",
				"linearOut",
				{
					rate = 12, -- fix13g: overlapping short copies make one continuous smear
					lifetime = 0.3,
					att_offset = { 0, 0, 0.2 }, -- crescent smear, curls one way, head on the core
					emit_dir = "Back",
					speed_range = { 0.1, 0.8 },
					spread = 14,
					squash = 0,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }, -- fix13h: arc visible at slow_02
					neon = true,
				}
			),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 400, 2.2, GLOWC, "snap", "linearOut", {
				count = 1,
				rate = 8,
				lifetime = 0.45,
				locked_to_part = true,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_wisp_tail", "SPARKS", "Wisp1", "full", 0, 400, 0.9, SOUL, "outCubic", "linearOut", {
				count = 1,
				rate = 16,
				lifetime = 0.5,
				speed_range = { 0.2, 0.8 },
				spread = 40,
				accel = { 0, 1.5, 0 },
				rot = { 0, 360 },
				alpha_keys = { { 0, 0.45 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 3, 0),
		heavy = hit("_heavy", 1.4, 5, 4),
		boss = hit("_boss", 2.7, 7, 4),
	},
	-- ability[1] = the 4th-hit chunk (DiceWiring plays "proc"); ability[2] = its windup (needs abilityIndex = 2, see notes)
	ability = {
		{
			name = "chunk",
			dur_ms = 800,
			layers = {
				tx("chunk_text", 150, 600, nil, TEAL, "enemy", 1.6), -- "-N%": needs ctx.badgeText = E10.chunkText(chunkFrac)
				slash("chunk_sweep_arc", "CORE", "low", 0, 250, 9, 28, { squash = 0 }, "E11_ScytheArc2"),
				slash("chunk_sweep_arc2", "CORE", "full", 20, 230, 7, 52, { squash = 0 }, "E11_ScytheArc2"),
				em(
					"chunk_wash",
					"GLOW",
					"SoftGlow",
					"low",
					60,
					300,
					4.4,
					{ PALE, TEAL, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.3,
						alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
						neon = true,
					}
				),
				em("chunk_flash", "FLASH", "SoftGlow", "full", 150, 60, 1.4, { "#7CF5D0", TEAL }, "backOut", "decay", {
					count = 1,
					lifetime = 0.1,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("chunk_inner", "SPARKS", "Streak", "full", 40, 180, 1.8, HEAD, "linearOut", "linearOut", {
					count = 4,
					lifetime = 0.16,
					speed_range = { 14, 28 },
					spread = 48,
					emit_dir = "Right",
					squash = -0.8,
					orient = "VelocityParallel",
					neon = true,
				}),
				em("chunk_tear", "SPARKS", "Streak", "full", 180, 400, 1.6, SHARD, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.4,
					speed_range = { 5, 12 },
					spread = 70,
					emit_dir = "Right",
					squash = -0.8,
					orient = "VelocityParallel",
					neon = true,
				}),
			},
		},
		{
			name = "windup",
			dur_ms = 250,
			layers = {
				em(
					"windup_gather",
					"SPARKS",
					"HardGlow",
					"full",
					0,
					250,
					0.7,
					{ TEAL, STEEL, DEEP },
					"linearOut",
					"linearOut",
					{
						count = 6,
						lifetime = 0.25,
						speed_range = { 5, 9 },
						att_offset = { 0, 1, 0 },
						shape = "Disc",
						shape_style = "Surface",
						shape_in_out = "Inward",
						squash = 0,
						neon = true,
					}
				),
				em("windup_pulse", "GLOW", "SoftGlow", "low", 0, 250, 3.6, GLOWC, "outCubic", "linearOut", {
					rate = 6,
					lifetime = 0.4,
					size_start = 1.2,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				-- the arc cocks back (mirrored diagonal) before the sweep
				em(
					"windup_ring",
					"RING",
					"RingDash",
					"full",
					0,
					250,
					5.6,
					{ TEAL, STEEL, DEEP },
					"snap",
					"linearOut",
					{
						rate = 6,
						lifetime = 0.4,
						flat = true,
						att_offset = { 0, 0.4, 0 },
						rot = { 20, 22 },
						rot_speed = { 90, 140 },
						alpha_keys = { { 0, 0.5 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
	},
	status = {
		-- Ring step pop, held lit ring, fade. The study's 1..4 lit segments (n/4) are not expressible: see notes.
		start = {
			dur_ms = 250,
			layers = {
				em(
					"status_pop",
					"FLASH",
					"SoftGlow",
					"full",
					0,
					250,
					2.6,
					{ FLASHC, TEAL, DEEP },
					"backOut",
					"decay",
					{
						count = 2,
						lifetime = 0.25,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
						neon = true,
					}
				),
				em("status_pop_rays", "SPARKS", "Streak", "full", 0, 200, 2.2, HEAD, "linearOut", "linearOut", {
					count = 5,
					lifetime = 0.2,
					speed_range = { 4, 8 },
					spread = 55,
					emit_dir = "Top",
					att_offset = { 0, 0.9, 0 },
					squash = -0.8,
					orient = "VelocityParallel",
					neon = true,
				}),
				em("status_segment_pop", "CORE", "RingDash", "low", 0, 200, 5.6, RINGC, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.25,
					flat = true,
					att_offset = { 0, 0.4, 0 },
					rot = { 20, 22 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		loop = {
			dur_ms = 950,
			loop = true,
			layers = {
				em(
					"status_segments_lit",
					"CORE",
					"RingDash",
					"low",
					0,
					950,
					5.6,
					{ TEAL, TEAL, DEEP },
					"snap",
					"linearOut",
					{
						rate = 1.5,
						lifetime = 2,
						flat = true,
						att_offset = { 0, 0.4, 0 },
						rot = { 20, 22 },
						alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
						neon = true,
					}
				),
				em("status_lit_motes", "SPARKS", "HardGlow", "full", 0, 950, 0.8, SHARD, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.8,
					speed_range = { 0.5, 1.6 },
					spread = 180,
					att_offset = { 0, 0.6, 0 },
					squash = 0,
					neon = true,
				}),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 950, 2.2, GLOWC, "outCubic", "linearOut", {
					rate = 1.5,
					lifetime = 2,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				{
					id = "status_ring_mark",
					role = "DECAL",
					kind = "decal",
					tier = "full",
					texture = "FxTex_RingThick",
					start_ms = 0,
					dur_ms = 950,
					curves = { size = "outCubic", alpha = "snap" },
					alpha_keys = { { 0, 0.4 }, { 0.1, 0.35 }, { 0.9, 0.45 }, { 1, 1 } },
					colors = { TEAL },
					size_studs = { 5.6, 1, 5.6 },
					count = 0,
					anchor = "ground",
				},
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				em("status_end_ring", "CORE", "RingDash", "low", 0, 250, 5.6, RINGC, "snap", "linearOut", {
					count = 1,
					lifetime = 0.2,
					flat = true,
					att_offset = { 0, 0.4, 0 },
					rot = { 20, 22 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("status_end_glow", "GLOW", "SoftGlow", "full", 0, 300, 3, GLOWC, "easeOut", "linearOut", {
					count = 2,
					lifetime = 0.3,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 650,
		layers = {
			-- soul swirl: a flat spinning Spiral, wisps rising out of it
			em("merge_swirl", "RING", "Spiral", "low", 30, 620, 6, RINGC, "outCubic", "linearOut", {
				rate = 3,
				lifetime = 0.8,
				flat = true,
				att_offset = { 0, 1.4, 0 },
				rot = { 20, 200 },
				rot_speed = { -320, -240 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_shock", "RING", "Shockwave", "full", 0, 250, 3, GLOWC, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_stars", "SPARKS", "HardGlow", "low", 0, 300, 0.8, SHARD, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.3,
				speed_range = { 3, 7 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				squash = 0,
				neon = true,
			}),
			em("merge_motes", "SPARKS", "Wisp1", "full", 80, 570, 1.0, SOUL, "outCubic", "linearOut", {
				count = 5,
				lifetime = 0.9,
				speed_range = { 1, 3 },
				spread = 180,
				accel = { 0, 2, 0 },
				att_offset = { 0, 1.4, 0 },
				rot = { 0, 360 },
				neon = true,
			}),
			em("merge_flare", "FLASH", "SoftGlow", "full", 0, 120, 2.6, { FLASHC, TEAL, DEEP }, "backOut", "decay", {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_glow", "GLOW", "SoftGlow", "full", 0, 400, 4, GLOWC, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.4,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			-- ground arc: one flat broken ring, unequal ends via RingDash
			em(
				"summon_ground_arc",
				"RING",
				"ArcCircle", -- open arc, not a closed circle
				"low",
				0,
				200,
				3.5,
				{ PALE, TEAL, STEEL },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.25,
					flat = true,
					att_offset = { 0, 0.6, 0 },
					rot = { 20, 22 },
					rot_speed = { -40, -30 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
			em("summon_ground_sparks", "SPARKS", "Streak", "low", 0, 200, 1.6, SHARD, "linearOut", "linearOut", {
				count = 7,
				lifetime = 0.3,
				speed_range = { 3, 8 },
				spread = 75,
				emit_dir = "Top",
				att_offset = { 0, 0.6, 0 },
				squash = -0.8,
				orient = "VelocityParallel",
				neon = true,
			}),
			em("summon_flare", "FLASH", "SoftGlow", "full", 0, 100, 1, { FLASHC, TEAL, DEEP }, "backOut", "decay", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("summon_wisps", "SMOKE-DUST", "Wisp1", "full", 60, 340, 1.4, SOUL, "outCubic", "linearOut", {
				count = 3,
				lifetime = 0.6,
				speed_range = { 0.6, 1.6 },
				spread = 80,
				accel = { 0, 1.5, 0 },
				att_offset = { 0, 1, 0 },
				rot = { 0, 360 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

return E10
