--!strict
-- TEMPORARY profile for S04 Sanguine (Secret): a copy of the old E14 profile until this die gets its own VFX pass.
-- S04 Surge (Epic), schema 2, EMITTER-FIRST (W-155): look only, the server owns the cycle, target choice and speed.
-- Source: _work_vfx\dice\S04\study.json + emitter_build.md. Zero meshes, zero beams: the lightning is the jagged FxTex_Bolt
-- sprite (upright, flickered / tilted, two sizes = main bolt + fork) over a soft gold glow, streak sparks, flat RingDash /
-- Shockwave rings and Ember motes. Overgrowth recipe: pale cream head over gold glow over amber body, unequal sizes /
-- rot / speed, never a white stop (flash ramps start cream), no Star8 / Flare flashes (SoftGlow), no long fog.
-- Palette (study): bolt #FFE066, ring / flash #FFF3B0, body / strike ring #F2A900, DEEP is a shade of the amber.
-- Epic cap: 5 layers, 6 emitters per beat. Dropped study layers (no schema-2 equivalent or cap pressure): every LIGHT,
-- the strike SCREEN nudge, the Highlight outline, the cooldown BADGE fill (R15), the die-drop mesh, the beam chains (a
-- beam needs from / to parts the wiring does not pass; the Bolt column carries the strike instead).
local S04 = {}

local HI, MID, BASE, DEEP, SMOKE, DUST = "#FFF3B0", "#FFE066", "#F2A900", "#B8730A", "#9AA0A8", "#9AA0A8" -- sheet neutral grey smoke #9AA0A8
local BOLTC = { HI, MID, BASE } -- bolt / head: cream -> gold -> amber
local GLOWC = { MID, BASE, BASE }
local RINGC = { HI, MID, BASE }
local EMB = { MID, MID, BASE } -- sparks, motes
local WARNC = { BASE, DEEP, DEEP }
local DUSTY = { SMOKE, DUST, DUST }
local FLASHC = { HI, MID }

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

-- One jagged lightning sprite, upright (turns with the camera only about the world up axis), tilted by `rot`.
local function bolt(
	id: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	count: number,
	o: { [string]: any }
)
	local t: { [string]: any } = {
		count = count,
		lifetime = dur / 1000,
		speed = 0.01,
		spread = 0,
		orient = "FacingCameraWorldUp",
		rot = { -14, 14 },
		size_keys = { { 0, 0.7 * size }, { 0.3, size }, { 1, 0.9 * size } },
		alpha_keys = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	local tex = t.tex or "Bolt"
	t.tex = nil
	return em(id, "CORE", tex, tier, at, dur, size, BOLTC, "outCubic", "linearOut", t)
end

-- A flat spinning RingDash lying just above the top face (E11 recipe: flat carrier, rot not 0 / 90).
local function ring(id: string, tier: string, at: number, dur: number, size: number, o: { [string]: any })
	local t: { [string]: any } = {
		flat = true,
		att_offset = { 0, 0.4, 0 },
		rot = { 20, 22 },
		alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "RING", "RingDash", tier, at, dur, size, RINGC, "snap", "linearOut", t)
end

-- Hit beat; k grows bolt / glow / ring with the enemy (normal 1, heavy 1.4, boss 1.9). Boss swaps the glow for a
-- tall bolt column (6-emitter cap): the flash carries two puffs instead.
local function hit(sfx: string, k: number, streaks: number, smoke: number, boss: boolean)
	local s = k ^ 0.85
	local layers = {
		em(
			"hit_flash" .. sfx,
			"FLASH",
			"SoftGlow",
			"low",
			0,
			110,
			1.9 * s * (if boss then 0.56 elseif k > 1 then 0.6 else 0.55),
			FLASHC,
			"easeOut",
			"decay",
			{
				count = 1,
				lifetime = if boss then 0.2 else 0.12,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}
		),
		bolt("hit_bolt" .. sfx, "low", 0, 220, 2.0 * s, 1, {
			tex = "Star8", -- sheet: 8-point starburst core (not the jagged bolt)
			orient = "FacingCamera",
			squash = 0, -- r13: round starburst, not an hourglass
			rot = { 10, 70 },
			size_keys = { { 0, 1.4 * s }, { 0.4, 2.4 * s }, { 1, 1.9 * s } }, -- fix13c: round and big at t0
			colors = { MID, MID, BASE }, -- fix13c: #FFE066 star (was cream)
		}),
		em(
			"hit_streaks" .. sfx,
			"SPARKS",
			"Streak",
			"low",
			25, -- fix13c: not at t0 (the pile of parallel streaks read as a squashed hourglass)
			305,
			3 * s * (if k > 1 then 0.7 else 0.65),
			EMB,
			"linearOut",
			"linearOut",
			{
				count = streaks,
				lifetime = 0.3,
				alpha_keys = { { 0, 0.25 }, { 0.5, 0.45 }, { 1, 1 } },
				speed_range = { 6, 15 },
				spread = 180,
				squash = -0.5, -- fix13b: fatter streaks
				orient = "VelocityParallel",
				neon = true,
			}
		),
		em(
			"hit_ring" .. sfx,
			"RING",
			"Shockwave",
			"full",
			0,
			260,
			if boss then 4.5 else 3.0 * s, -- fix13b: 2.0 -> 3.0 ring reads around the burst
			RINGC,
			"outCubic",
			"linearOut",
			{
				count = 1,
				lifetime = 0.25,
				flat = true,
				att_offset = { 0, 0.6, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.25 }, { 1, 1 } },
				neon = true,
			}
		),
	}
	if boss then
		table.insert(
			layers,
			bolt("hit_column" .. sfx, "full", 0, 200, 4.8, 1, {
				att_offset = { 0, 2.2, 0 },
				rot = { -6, 6 },
			})
		)
		-- boss: a second, later ring (sheet ring B 1.0 -> 3.6 at +120 ms); the grey dust is dropped for the 6-emitter cap
		table.insert(
			layers,
			em("hit_ring_b" .. sfx, "RING", "Shockwave", "full", 120, 260, 3.6, RINGC, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				flat = true,
				att_offset = { 0, 0.5, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.35 }, { 1, 1 } },
				neon = true,
			})
		)
	else
		table.insert(
			layers,
			em("hit_glow" .. sfx, "FLASH", "SoftGlow", "full", 40, 280, 4.6 * s, GLOWC, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				alpha_keys = { { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			})
		)
	end
	if smoke > 0 then -- short puffs only: lifetime <= 0.3, end size <= 1.0
		table.insert(
			layers,
			em("hit_dust" .. sfx, "SMOKE-DUST", "Smoke2", "full", 20, 320, 1.0, DUSTY, "outCubic", "linearOut", {
				count = smoke,
				lifetime = 0.3,
				speed_range = { 1, 3 },
				spread = 180,
				neon = false,
			})
		)
	end
	return { dur_ms = 520, layers = layers }
end

S04.schema = 2
S04.id = "S04"
S04.name = "Sanguine"
S04.palette = { hot = HI, mid = MID, cool = BASE }

-- Server cycle (Dice.luau every 8, duration 6; Epics.luau SURGE_DELAY 0.4); DiceWiring reads these.
S04.CYCLE_MS = 8000
S04.TELEGRAPH_MS = 300
S04.STRIKE_MS = 100
S04.BUFF_MS = 6000
S04.WARN_MS = 500
S04.IDLE_MS = 1600 -- CYCLE - TELEGRAPH - STRIKE - BUFF (server wins over the sheet's 2000)

-- Buff label from the server value (0.5 + 0.01 per class step from class 5).
function S04.buffText(speed: number?): string?
	if type(speed) ~= "number" or speed <= 0 then
		return nil
	end
	return ("+%d%%"):format(math.floor(speed * 100 + 0.5))
end

S04.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2400, 3.2, GLOWC, "easeOut", "snap", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.4, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"idle_sparkles",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				2400,
				0.9,
				{ HI, MID, BASE },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 2,
					lifetime = 1.5,
					att_offset = { 0, 1, 0 },
					speed_range = { 0.3, 1 },
					spread = 180,
					rot = { 10, 70 },
					alpha_keys = { { 0, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			-- three orbiter balls at 120 degree spacing (sheet), radius 1.6
			em("idle_orbit", "CORE", "HardGlow", "full", 0, 2400, 0.9, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				speed_range = { 0.2, 0.5 },
				spread = 30,
				att_offset = { 0, 1, 1.6 },
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_orbit2", "CORE", "HardGlow", "full", 0, 2400, 0.9, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				speed_range = { 0.2, 0.5 },
				spread = 30,
				att_offset = { 1.4, 1, -0.8 },
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_orbit3", "CORE", "HardGlow", "full", 0, 2400, 0.9, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				speed_range = { 0.2, 0.5 },
				spread = 30,
				att_offset = { -1.4, 1, -0.8 },
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_orbit_tail", "TRAIL", "Streak", "full", 0, 2400, 1.1, BOLTC, "linearOut", "linearOut", {
				count = 1,
				rate = 2,
				lifetime = 1.5,
				att_offset = { 0, 1, 0 },
				speed_range = { 1, 2.5 },
				spread = 180,
				squash = -0.8,
				orient = "VelocityParallel",
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 300,
		layers = {
			em("fire_halo", "GLOW", "SoftGlow", "low", 0, 200, 1.8, GLOWC, "outCubic", "linearOut", {
				count = 2,
				lifetime = 0.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_converge", "RING", "RingThin", "full", 0, 250, 2.6, RINGC, "linearOut", "linearOut", {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 1, 0 },
				orient = "VelocityPerpendicular",
				speed = 0.01,
				spread = 0,
				size_keys = { { 0, 2.6 }, { 1, 0.7 } },
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_inflow", "SPARKS", "HardGlow", "low", 0, 220, 0.7, EMB, "linearOut", "linearOut", {
				count = 5,
				lifetime = 0.2,
				speed_range = { 5, 9 },
				att_offset = { 0, 1, 0 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				squash = 0,
				neon = true,
			}),
			bolt("fire_arc", "full", 140, 130, 1.45, 1, { att_offset = { 0, 1.8, 0 } }),
			em("fire_flash", "FLASH", "SoftGlow", "full", 150, 50, 1.5, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.08,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- every rate emitter rides the head (locked_to_part); live ~31
		dur_ms = 300,
		layers = {
			bolt("flight_bolt", "low", 0, 300, 4.2, 1, {
				tex = "E14_Bolt3", -- gpt2: straightened sprite, tip right, rot 0
				role = "SPARKS",
				colors = { MID, BASE, BASE }, -- orange edge so the bolt reads bold
				alpha_keys = { { 0, 0 }, { 0.6, 0.15 }, { 1, 0.5 } }, -- big bolt rides SPARKS: Layers.travelScale pins non-spark sizes to ~1.2
				rate = 14,
				lifetime = 0.26,
				locked_to_part = true,
				rot = { 90, 90 }, -- fix12: UNVERIFIED lay the zigzag along the flight line, tip forward
				orient = "VelocityParallel",
				aim = true,
			}),
			em("flight_core", "CORE", "HardGlow", "full", 0, 300, 1.2, { HI, MID, BASE }, "snap", "linearOut", {
				count = 1,
				rate = 16,
				lifetime = 0.3,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_trail", "SPARKS", "CometTail", "low", 0, 300, 1.9, { BASE, DEEP, DEEP }, "snap", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.5,
				att_offset = { 0, 0, 2.11 }, -- fix8: +z is behind the head; 0.95 left a gap to the bolt
				emit_dir = "Front",
				speed_range = { 0.3, 1 },
				spread = 3,
				squash = -0.35,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_shed", "SPARKS", "Ember", "full", 0, 300, 0.7, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 16,
				lifetime = 0.8,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 2, 5 },
				spread = 40,
				neon = true,
			}),
			em("flight_halo", "SPARKS", "SoftGlow", "full", 0, 300, 2.4, GLOWC, "snap", "linearOut", {
				count = 1,
				rate = 8,
				lifetime = 0.5,
				locked_to_part = true,
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 6, 0, false),
		heavy = hit("_heavy", 1.4, 8, 2, false),
		boss = hit("_boss", 1.9, 11, 0, true),
	},
	-- ability[1] = the strike on the target die (DiceWiring plays "proc"); ability[2] = its telegraph (wiring "pre", needs
	-- abilityIndex = 2); ability[3] = the last-500-ms warn pulse (wiring "warn", abilityIndex = 3).
	ability = {
		{
			name = "strike",
			dur_ms = 400,
			layers = {
				bolt("strike_bolt", "low", 0, 160, 8.5, 1, { att_offset = { 0, 4.4, 0 }, rot = { -6, 6 } }),
				em("strike_flash", "FLASH", "SoftGlow", "full", 0, 70, 2.0, FLASHC, "easeOut", "decay", {
					count = 1,
					lifetime = 0.1,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}),
				em("strike_glow", "FLASH", "SoftGlow", "full", 30, 300, 5, GLOWC, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.3,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"strike_ring",
					"RING",
					"Shockwave",
					"full",
					60,
					260,
					3.1,
					{ MID, BASE, BASE },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.25,
						att_offset = { 0, 0.6, 0 },
						alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
						neon = true,
					}
				),
				em("strike_sparks", "SPARKS", "Ember", "low", 0, 330, 0.8, EMB, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.5,
					speed_range = { 5, 13 },
					spread = 180,
					att_offset = { 0, 0.8, 0 },
					neon = true,
				}),
			},
		},
		{
			name = "telegraph",
			dur_ms = 300,
			layers = {
				em("tele_glow", "GLOW", "SoftGlow", "low", 0, 300, 3.4, { HI, MID, BASE }, "outCubic", "linearOut", {
					rate = 5,
					lifetime = 0.4,
					size_start = 1.2,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				em("tele_ring", "RING", "RingThin", "full", 0, 300, 4.6, RINGC, "outCubic", "linearOut", {
					rate = 5,
					lifetime = 0.45,
					att_offset = { 0, 1, 0 },
					orient = "VelocityPerpendicular",
					speed = 0.01,
					spread = 0,
					size_keys = { { 0, 1 }, { 1, 4.6 } },
					alpha_keys = { { 0, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"tele_sparks",
					"SPARKS",
					"Sparkle4",
					"low",
					0,
					300,
					0.9,
					{ HI, MID, BASE },
					"linearOut",
					"linearOut",
					{
						rate = 8,
						lifetime = 0.5,
						att_offset = { 0, 1, 0 },
						speed_range = { 1, 3 },
						spread = 180,
						rot = { 10, 70 },
						alpha_keys = { { 0, 0.3 }, { 1, 1 } },
						neon = true,
					}
				),
				em("tele_mote", "CORE", "HardGlow", "full", 0, 300, 0.8, EMB, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.45,
					emit_dir = "Top",
					speed_range = { 2, 4 },
					spread = 15,
					att_offset = { 0, 1.2, 0 },
					squash = 0,
					neon = true,
				}),
				bolt("tele_bolt", "full", 60, 220, 2.6, 0, {
					rate = 4,
					lifetime = 0.3,
					att_offset = { 0, 3, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.6, 0.6 }, { 1, 1 } },
				}),
			},
		},
		{
			name = "warn",
			dur_ms = 500,
			layers = {
				ring("warn_ring", "low", 0, 500, 3.1, {
					rate = 6,
					lifetime = 0.2,
					alpha_keys = { { 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 } },
				}),
				em("warn_glow", "GLOW", "SoftGlow", "low", 0, 500, 2.8, WARNC, "outCubic", "linearOut", {
					rate = 6,
					lifetime = 0.2,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("warn_sparks", "SPARKS", "Ember", "full", 0, 500, 0.6, WARNC, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.5,
					att_offset = { 0, 0.8, 0 },
					speed_range = { 0.5, 2 },
					spread = 180,
					neon = true,
				}),
			},
		},
	},
	status = {
		-- Ring pop, held speed ring + lines, fade. The 450 deg/s spin is rot_speed on the RingDash carrier.
		start = {
			dur_ms = 300,
			layers = {
				em("status_flash", "FLASH", "SoftGlow", "full", 0, 250, 1.8, { HI, MID, BASE }, "backOut", "decay", {
					count = 2,
					lifetime = 0.25,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				ring("status_ring_pop", "low", 0, 250, 2.2, {
					count = 1,
					lifetime = 0.25,
					size_keys = { { 0, 0.7 }, { 0.6, 2.5 }, { 1, 2.2 } },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					rot_speed = { 300, 450 },
				}),
				em("status_burst", "SPARKS", "Streak", "low", 0, 220, 2.2, BOLTC, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.3,
					speed_range = { 4, 9 },
					spread = 180,
					att_offset = { 0, 0.9, 0 },
					squash = -0.8,
					orient = "VelocityParallel",
					neon = true,
				}),
				bolt("status_crackle", "full", 20, 200, 2.4, 1, { att_offset = { 0, 1.5, 0 }, rot = { -30, 30 } }),
			},
		},
		loop = {
			dur_ms = 950,
			loop = true,
			layers = {
				ring("status_speed_ring", "low", 0, 950, 3.1, {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					rot_speed = { 330, 450 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
				-- four speed-line emitters on a radius-2.0 square (sheet: 4 orbiting trails), tangent emission
				em("status_lines", "TRAIL", "Streak", "full", 0, 950, 2, BOLTC, "linearOut", "linearOut", {
					count = 1,
					rate = 3,
					lifetime = 1.0,
					speed_range = { 3, 6 },
					spread = 8,
					emit_dir = "Front",
					att_offset = { 2.0, 0.6, 0 },
					squash = -0.8,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("status_lines2", "TRAIL", "Streak", "full", 0, 950, 2, BOLTC, "linearOut", "linearOut", {
					count = 1,
					rate = 3,
					lifetime = 1.0,
					speed_range = { 3, 6 },
					spread = 8,
					emit_dir = "Right",
					att_offset = { 0, 0.6, 2.0 },
					squash = -0.8,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("status_lines3", "TRAIL", "Streak", "full", 0, 950, 2, BOLTC, "linearOut", "linearOut", {
					count = 1,
					rate = 3,
					lifetime = 1.0,
					speed_range = { 3, 6 },
					spread = 8,
					emit_dir = "Back",
					att_offset = { -2.0, 0.6, 0 },
					squash = -0.8,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("status_lines4", "TRAIL", "Streak", "full", 0, 950, 2, BOLTC, "linearOut", "linearOut", {
					count = 1,
					rate = 3,
					lifetime = 1.0,
					speed_range = { 3, 6 },
					spread = 8,
					emit_dir = "Left",
					att_offset = { 0, 0.6, -2.0 },
					squash = -0.8,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("status_glow", "GLOW", "SoftGlow", "low", 0, 950, 2.6, GLOWC, "outCubic", "linearOut", {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		stop = {
			dur_ms = 350,
			layers = {
				ring("status_end_ring", "low", 0, 250, 3.1, {
					count = 1,
					lifetime = 0.2,
					alpha_keys = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } },
				}),
				em("status_end_glow", "GLOW", "SoftGlow", "full", 0, 300, 3, GLOWC, "easeOut", "linearOut", {
					count = 2,
					lifetime = 0.3,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				{
					id = "status_scorch",
					role = "DECAL",
					kind = "decal",
					tier = "full",
					texture = "FxTex_SoftGlow",
					start_ms = 0,
					dur_ms = 300,
					curves = { size = "outCubic", alpha = "linearOut" },
					alpha_keys = { { 0, 0.4 }, { 1, 1 } },
					colors = { BASE },
					size_studs = { 2, 1, 2 },
					count = 0,
					anchor = "ground",
				},
			},
		},
	},
	merge = {
		dur_ms = 650,
		layers = {
			em("merge_dust", "SMOKE-DUST", "Smoke2", "full", 0, 320, 1.0, DUSTY, "outCubic", "linearOut", {
				count = 2,
				lifetime = 0.3,
				speed_range = { 1, 3 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				neon = false,
			}),
			em("merge_sparks", "SPARKS", "Ember", "low", 0, 500, 0.7, EMB, "linearOut", "linearOut", {
				count = 12,
				lifetime = 0.6,
				speed_range = { 4, 10 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("merge_flare", "FLASH", "SoftGlow", "full", 0, 220, 2.3, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_motes", "CORE", "HardGlow", "low", 80, 570, 0.8, EMB, "linearOut", "linearOut", {
				count = 5,
				lifetime = 0.8,
				speed_range = { 1.5, 3.5 },
				spread = 60,
				emit_dir = "Top",
				accel = { 0, 2, 0 },
				att_offset = { 0, 1.4, 0 },
				squash = 0,
				neon = true,
			}),
			em("merge_ring", "RING", "Shockwave", "full", 0, 400, 3.5, { MID, BASE, BASE }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.4,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 500,
		layers = {
			em("summon_flash", "FLASH", "SoftGlow", "low", 300, 100, 1.8, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("summon_ring", "RING", "Shockwave", "low", 300, 200, 3, RINGC, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("summon_sparks", "SPARKS", "Ember", "full", 300, 200, 0.7, EMB, "linearOut", "linearOut", {
				count = 7,
				lifetime = 0.3,
				speed_range = { 3, 9 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				neon = true,
			}),
			bolt("summon_bolt", "full", 300, 180, 2.1, 1, { att_offset = { 0, 1, 0 }, rot = { -8, 8 } }),
			em("summon_glow", "GLOW", "SoftGlow", "full", 300, 200, 3.5, GLOWC, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

return S04
