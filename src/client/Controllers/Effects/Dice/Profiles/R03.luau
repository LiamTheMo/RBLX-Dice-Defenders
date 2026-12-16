--!strict
-- TEMPORARY profile for R03 Swarmer: a copy of the old R04 profile until this die gets its own VFX pass.
-- R03 Venom (Rare), schema 2, EMITTER-FIRST (W-155/W-180): look only, the server owns every number (poison, stacks, spread).
-- Source: _work_vfx\dice\R03\study.json + emitter_build.md. Zero meshes: the glossy orb is HardGlow under SoftGlow, bubbles are
-- the Bubble texture (ring + highlight, the 3D read from 2D), droplets are small HardGlow dots with gravity, the splat is
-- three random-roll Spike emitters (an irregular unequal burst), smoke is a short dark Wisp2 hit. Rare cap: 4 roles per beat.
-- Palette (note hex, no white): #B9FF57 highlight, #55D20A body, #0B5A00 shadow; flashes start on a pale lime, not white.
local R03 = {}

local HI, BODY, MIDG, DARK = "#B9FF57", "#55D20A", "#2E8F07", "#0B5A00"
local RAMP = { HI, BODY, BODY } -- glow / orb: bright lime over body green
local FLASH = { BODY, BODY, MIDG } -- fix 5: saturated lime, the pale first stop read as a cream disc
local SMOKE = { BODY, MIDG, DARK } -- dark under the additive layers (bright-ground read)
local BUBBLE = { HI, BODY, MIDG }
local RIM = { HI, BODY, DARK } -- rings keep one bright SOFT stop (never dark on dark)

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

local DROP_DOWN = { 0, -30, 0 } -- gravity for droplets (studs/s^2, schema limit 60)
local ALPHA_GLOW = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } }

-- Droplet burst: small round dots that fall back (study: speed 6-12, gravity down). s = peak size.
local function drops(id: string, tier: string, at: number, dur: number, s: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.3,
		speed_range = { 5, 11 },
		spread = 180,
		accel = DROP_DOWN,
		drag = 1,
		squash = 0,
		size_keys = { { 0, s }, { 0.5, 0.7 * s }, { 1, 0.25 * s } },
		alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "HardGlow", tier, at, dur, s, RAMP, "linearOut", "linearOut", t)
end

-- Bubble burst (rising, glossy ring + highlight sprite).
local function bubbles(id: string, tier: string, at: number, dur: number, s: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.45,
		speed_range = { 2, 5 },
		spread = 180,
		accel = { 0, 8, 0 },
		drag = 1,
		size_keys = { { 0, 0.55 * s }, { 0.4, s }, { 1, 0.9 * s } },
		alpha_keys = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
		rot = { 0, 360 },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Bubble", tier, at, dur, s, BUBBLE, "outCubic", "linearOut", t)
end

-- Hit beat; k = 1 normal, 1.4 heavy, 1.8 boss (study W-051). Roles: FLASH, SPARKS, SMOKE-DUST, GLOW. Splat = 3-5 Spike
-- emitters with random roll in one emitter (unequal arms, jittered), droplets + bubbles ride the same SPARKS layer.
local function hit(sfx: string, durMs: number, k: number, nSplat: number, nDrop: number, nBub: number, nCloud: number)
	local splat = 3.2 * k -- gpt3: Splat2 sprite, ~2.2 studs on a normal hit
	return {
		dur_ms = durMs,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "SoftGlow", "low", 0, 100, 2.0 * k ^ 0.75, FLASH, "easeOut", "decay", {
				count = 1,
				lifetime = 0.12,
				size_start = 0.7,
				alpha_keys = { { 0, 0.85 }, { 0.4, 0.9 }, { 1, 1 } }, -- fix8: lime, not a cream disc
				neon = true,
			}),
			em(
				"hit_splat" .. sfx,
				"SPARKS",
				"R04_Smear4", -- r16: soft wide lime smear
				"low",
				0,
				250,
				splat,
				{ HI, HI, BODY },
				"outCubic",
				"linearOut",
				{
					count = 2, -- gpt3: Splat2 sprite (mask, dark rim: neon off)
					lifetime = 0.25,
					speed = 0.01,
					spread = 0,
					squash = 0,
					rot = { 0, 360 },
					rot_speed = { 0, 0 },
					size_keys = { { 0, 0.5 * splat }, { 0.35, splat }, { 1, 0.65 * splat } },
					alpha_keys = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } },
					neon = true, -- r13c: Smear3 is a luma sprite (additive)
				}
			),
			drops("hit_drops" .. sfx, "low", 0, 300, 0.8 * k, nDrop, { lifetime = 0.3 + 0.03 * (k - 1) }),
			bubbles("hit_bubbles" .. sfx, "full", 0, 300, 0.8 * k, nBub, nil),
			em("hit_cloud" .. sfx, "SMOKE-DUST", "Wisp2", "full", 100, 300, 2.6 * k, SMOKE, "outCubic", "linearOut", {
				count = nCloud,
				lifetime = 0.3,
				speed_range = { 0.5, 2.5 },
				spread = 180,
				rot = { 0, 360 },
				rot_speed = { -60, 60 },
				size_start = 1.6 * k,
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = false,
			}),
			em(
				"hit_mist" .. sfx,
				"GLOW",
				"SoftGlow",
				"full",
				200,
				300 + 50 * (k - 1),
				3.4 * k,
				RAMP,
				"easeOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.35,
					size_start = 1.5 * k,
					alpha_keys = ALPHA_GLOW,
					neon = true,
				}
			),
		},
	}
end

R03.schema = 2
R03.id = "R03"
R03.name = "Swarmer"
R03.palette = { hot = HI, mid = BODY, cool = DARK }

R03.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2400, 2.4, RAMP, "linearOut", "snap", {
				rate = 1.5,
				lifetime = 2,
				size_start = 2.4, -- flat: a slow lime halo, no growth
				flat = true,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_drips", "SPARKS", "HardGlow", "low", 0, 2400, 0.5, RAMP, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 1.2,
				speed_range = { 0.3, 0.8 },
				spread = 180,
				accel = { 0, -12, 0 }, -- drips off the top-face rim
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.5 }, { 1, 0.15 } },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.35 }, { 1, 1 } },
				squash = 0,
				neon = true,
			}),
			bubbles("idle_bubbles", "full", 0, 2400, 0.9, 0, {
				rate = 1,
				lifetime = 2,
				speed_range = { 0.3, 0.8 },
				spread = 40,
				accel = { 0, 1.5, 0 },
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.5 }, { 0.5, 0.9 }, { 1, 0.8 } },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
		},
	},
	fire = {
		dur_ms = 150,
		layers = {
			-- the orb swells at the die top, droplets fall back into it, a thin lime ring lies under it (draft p5)
			em("fire_core", "CORE", "HardGlow", "low", 0, 150, 1.7, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.15,
				size_start = 0.6,
				att_offset = { 0, 1, 0 },
				squash = 0,
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.2 }, { 1, 1 } },
				neon = false,
			}),
			em("fire_glow", "GLOW", "SoftGlow", "low", 0, 150, 3.0, RAMP, "easeOut", "linearOut", {
				count = 2,
				lifetime = 0.15,
				size_start = 1.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			drops("fire_drops", "full", 0, 150, 0.5, 5, {
				lifetime = 0.15,
				speed_range = { 4, 7 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				accel = { 0, 0, 0 },
				att_offset = { 0, 1, 0 },
			}),
			{
				id = "fire_base",
				role = "RING",
				kind = "decal",
				tier = "full",
				texture = "FxTex_RingThin",
				start_ms = 0,
				dur_ms = 150,
				curves = { size = "outCubic", alpha = "snap" },
				colors = { HI },
				size_studs = { 2.6, 1, 2.6 },
				count = 0,
				anchor = "die",
			},
		},
	},
	flight = {
		-- every emitter rides the orb (locked_to_part); roles CORE, GLOW, TRAIL, SPARKS. Live ~29.
		dur_ms = 200,
		layers = {
			em("fly_core", "CORE", "HardGlow", "low", 0, 200, 3.4, RAMP, "snap", "linearOut", {
				count = 1,
				rate = 25,
				size_start = 3.1, -- fix13c: bigger orb (sheet 0.8 stud)
				lifetime = 0.25,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
				neon = false,
			}),
			em("fly_glow", "SPARKS", "SoftGlow", "full", 0, 200, 3.0, RAMP, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.3,
				locked_to_part = true,
				alpha_keys = ALPHA_GLOW,
				neon = true,
			}),
			-- wide soft lime smear behind the orb (draft p6: several horizontal streaks, widest at the orb)
			em("fly_trail", "SPARKS", "R04_Smear4", "low", 0, 200, 3.4, { BODY, BODY, DARK }, "snap", "linearOut", {
				count = 1,
				size_keys = { { 0, 3.0 }, { 1, 2.0 } }, -- fix13e: Smear4 sprite, touches the orb
				rate = 25,
				lifetime = 0.6,
				locked_to_part = true,
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 5,
				squash = 0,
				orient = "VelocityParallel",
				aim = true,
				att_offset = { 0, 0, 2.0 }, -- fix13e: closes the gap to the orb
				alpha_keys = { { 0, 0.05 }, { 0.5, 0.25 }, { 1, 1 } },
				neon = true,
			}),
			drops("fly_drops", "full", 0, 200, 2.4, 0, {
				count = 1,
				rate = 18,
				lifetime = 0.6,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 1, 2 },
				spread = 40,
				accel = { 0, -12, 0 },
			}),
			bubbles("fly_bubbles", "full", 0, 200, 0.8, 0, {
				count = 1,
				rate = 6,
				lifetime = 0.45,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 0.5, 2 },
				spread = 40,
				accel = { 0, 2, 0 },
			}),
		},
	},
	hit = {
		normal = hit("", 600, 1, 1, 4, 2, 3), -- splat 1 (schema forbids count 0 without rate)
		heavy = hit("_heavy", 650, 1.4, 2, 6, 3, 3),
		boss = hit("_boss", 700, 1.8, 3, 7, 3, 4),
	},
	ability = {
		{
			-- [1] spread on death (Wiring.Kill plays "proc" = index 1): swell at the dead enemy, smoke, beam to the receiver.
			-- spr_nudge (screen) is refused for Rare. An emitter cannot link two enemies, so the beam is the thread.
			name = "spread",
			dur_ms = 800,
			layers = {
				bubbles("spr_swell", "full", 0, 200, 1.4, 2, {
					role = "CORE",
					lifetime = 0.3,
					speed_range = { 0.5, 1.5 },
					spread = 60,
					att_offset = { 0, 1, 0 },
				}),
				em("spr_head", "CORE", "HardGlow", "low", 400, 200, 1.8, RAMP, "outCubic", "linearOut", {
					count = 2,
					lifetime = 0.2,
					size_start = 0.8,
					squash = 0,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.25 }, { 0.6, 0.35 }, { 1, 1 } },
					neon = false,
				}),
				em("spr_puff", "SMOKE-DUST", "Wisp2", "full", 200, 200, 6.0, SMOKE, "outCubic", "linearOut", {
					count = 3,
					lifetime = 0.3,
					speed_range = { 0.5, 2 },
					spread = 180,
					rot = { 0, 360 },
					rot_speed = { -60, 60 },
					size_start = 2.4,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } },
					neon = false,
				}),
				{
					id = "spr_beam",
					role = "TRAIL",
					kind = "beam",
					tier = "low",
					start_ms = 400,
					dur_ms = 200,
					curves = { size = "linearOut", alpha = "linearOut" },
					colors = { BODY, HI },
					size_studs = { 0.05, 0.05, 0.05 }, -- visually removed (review: stray bar), id kept
					count = 0,
				},
				em("spr_glow", "GLOW", "SoftGlow", "full", 0, 400, 3.0, RAMP, "easeOut", "linearOut", {
					count = 1,
					rate = 2,
					lifetime = 0.4,
					size_start = 1.4,
					att_offset = { 0, 1, 0 },
					alpha_keys = ALPHA_GLOW,
					neon = true,
				}),
			},
		},
		{
			-- [2] poison stack changed: glow over the bubble row, a bubble pops in, droplets (wiring needs abilityIndex = 2)
			name = "stack",
			dur_ms = 300,
			layers = {
				em("stk_glow", "GLOW", "SoftGlow", "low", 0, 100, 2.2, RAMP, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.15,
					size_start = 1.0,
					att_offset = { 0, 1.2, 0 },
					alpha_keys = ALPHA_GLOW,
					neon = true,
				}),
				bubbles("stk_pop", "low", 60, 100, 1.4, 1, {
					lifetime = 0.2,
					speed_range = { 0.2, 0.6 },
					spread = 20,
					size_start = 0.4,
					att_offset = { 0, 1.4, 0 },
					accel = { 0, 0, 0 },
				}),
				drops(
					"stk_drops",
					"full",
					160,
					140,
					0.5,
					2,
					{ lifetime = 0.25, speed_range = { 2, 5 }, att_offset = { 0, 1.4, 0 } }
				),
			},
		},
	},
	status = {
		-- Held poison (v2Status: start on first PoisonUntil, loop for the remaining time, stop at expiry). The carrier plays at
		-- ctx.cf, so everything is lifted ~0.9-1.6 studs; stack count is not drawn (the server owns it).
		start = {
			dur_ms = 300,
			layers = {
				bubbles("st_start_bubbles", "low", 0, 200, 1.0, 2, {
					lifetime = 0.5,
					speed_range = { 0.3, 0.8 },
					spread = 60,
					att_offset = { 0, 0.9, 0 },
					accel = { 0, 1, 0 },
				}),
				em("st_start_ring", "GLOW", "SoftGlow", "low", 0, 250, 2.4, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 1.0,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = ALPHA_GLOW,
					neon = true,
				}),
				drops("st_start_drips", "full", 0, 250, 0.45, 2, {
					lifetime = 0.5,
					speed_range = { 0.5, 1.5 },
					att_offset = { 0, 1.4, 0 },
				}),
			},
		},
		loop = {
			dur_ms = 1000,
			loop = true,
			layers = {
				-- the bubble cluster: bubbles forming above the enemy and rising/popping (replaces the bobbing meshes)
				bubbles("st_loop_bob", "low", 0, 1000, 1.0, 0, {
					rate = 2,
					lifetime = 1.4,
					speed_range = { 0.2, 0.7 },
					spread = 50,
					accel = { 0, 1.2, 0 },
					att_offset = { 0, 1.6, 0 },
					size_keys = { { 0, 0.5 }, { 0.5, 1.0 }, { 1, 0.85 } },
					alpha_keys = { { 0, 0.45 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				drops("st_loop_drips", "low", 0, 1000, 0.45, 0, {
					rate = 1.5,
					lifetime = 1.2,
					speed_range = { 0.2, 0.6 },
					att_offset = { 0, 1.4, 0 },
					accel = { 0, -12, 0 },
				}),
				em("st_loop_glow", "GLOW", "SoftGlow", "full", 0, 1000, 2.2, RAMP, "outCubic", "linearOut", {
					rate = 1.5,
					lifetime = 1.5,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		stop = {
			dur_ms = 250,
			layers = {
				bubbles("st_end_pop", "low", 0, 200, 1.2, 2, {
					lifetime = 0.3,
					speed_range = { 0.5, 1.5 },
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } },
				}),
				drops("st_end_drips", "low", 0, 200, 0.45, 3, {
					lifetime = 0.25,
					speed_range = { 2, 5 },
					att_offset = { 0, 0.9, 0 },
				}),
				em("st_end_glow", "GLOW", "SoftGlow", "full", 0, 200, 1.6, RAMP, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.25,
					size_start = 1.0,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = ALPHA_GLOW,
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 500,
		layers = {
			em("mrg_ring", "RING", "RingThick", "low", 0, 350, 3.0, RIM, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				size_start = 1.0,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("mrg_flash", "FLASH", "SoftGlow", "low", 0, 200, 3.0, FLASH, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 1.2,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.4, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("mrg_stars", "SPARKS", "Star4", "low", 0, 350, 1.2, RAMP, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.4,
				speed_range = { 3, 7 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				rot = { 5, 70 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
			-- 8 glossy bubbles rising off the die, one per ~60 ms (study mrg_motes)
			bubbles("mrg_motes", "full", 0, 500, 1.0, 0, {
				rate = 8,
				lifetime = 0.7,
				speed_range = { 1, 3 },
				spread = 60,
				emit_dir = "Top",
				att_offset = { 0, 1, 0 },
				accel = { 0, 3, 0 },
			}),
			em("mrg_glow", "GLOW", "SoftGlow", "full", 0, 400, 3.2, RAMP, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.4,
				size_start = 1.4,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = ALPHA_GLOW,
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			-- a drop falls from above onto the cell (stretched along its fall), then a ripple, droplets and a glow
			em("sum_drop", "CORE", "HardGlow", "low", 0, 200, 1.6, RAMP, "snap", "linearOut", {
				count = 1,
				lifetime = 0.2,
				emit_dir = "Bottom",
				speed_range = { 22, 30 },
				spread = 0,
				att_offset = { 0, 4, 0 },
				squash = -0.5,
				orient = "VelocityParallel",
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = false, -- additive stacking read as a white blob; sheet drop is lime
			}),
			em("sum_splash", "RING", "Ripple", "low", 200, 250, 3.4, RIM, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.0,
				att_offset = { 0, 1.1, 0 },
				neon = true,
			}),
			drops(
				"sum_drops",
				"full",
				200,
				250,
				0.7,
				3,
				{ lifetime = 0.3, speed_range = { 3, 8 }, att_offset = { 0, 1, 0 } }
			),
			em("sum_glow", "GLOW", "SoftGlow", "full", 200, 250, 3.0, RAMP, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.2,
				att_offset = { 0, 1.1, 0 },
				alpha_keys = ALPHA_GLOW,
				neon = true,
			}),
		},
	},
}

-- Per-stack status looks (resolveBeat picks status beats by stage only, so these are extra ability[] entries, DiceWiring
-- plays them as held beats): ability[2 + n] = n bubbles (n 1..4), ability[6 + n] = the same for a boss (60 % bubbles, half
-- glow), ability[10 + n] = slot n pops (a stack was lost). Fixed slots: slot i sits at x = (i - 2.5) * 0.9 above the enemy.
local function slotX(i: number): number
	return (i - 2.5) * 0.9
end

local function stackRow(n: number, boss: boolean)
	local sfx = if boss then "_boss" else ""
	local k = if boss then 0.6 else 1
	local layers = {}
	for i = 1, n do
		table.insert(
			layers,
			bubbles(("stk%d_b%d%s"):format(n, i, sfx), if i <= 2 then "low" else "full", 0, 1000, 1.0 * k, 1, {
				count = 1,
				rate = 0.5,
				lifetime = 2,
				speed_range = { 0.1, 0.3 },
				spread = 20,
				accel = { 0, 0.4, 0 },
				att_offset = { slotX(i), 1.6, 0 },
				size_keys = { { 0, 0.7 * k }, { 0.5, 1.0 * k }, { 1, 0.9 * k } },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.3 }, { 1, 1 } },
			})
		)
	end
	table.insert(
		layers,
		em(("stk%d_glow%s"):format(n, sfx), "GLOW", "SoftGlow", "full", 0, 1000, 2.2, RAMP, "outCubic", "linearOut", {
			count = 1,
			rate = 1.5,
			lifetime = 1.5,
			size_start = 1.4,
			att_offset = { 0, 0.9, 0 },
			alpha_keys = if boss
				then { { 0, 0.8 }, { 0.5, 0.85 }, { 1, 1 } }
				else { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
			neon = true,
		})
	)
	return { name = ("stk%d%s"):format(n, sfx), dur_ms = 1000, loop = true, layers = layers }
end

local function stackPop(n: number)
	local at = { slotX(n), 1.6, 0 }
	return {
		name = ("pop%d"):format(n),
		dur_ms = 300,
		layers = {
			bubbles(("pop%d_pop"):format(n), "low", 0, 200, 1.2, 2, {
				lifetime = 0.3,
				speed_range = { 0.5, 1.5 },
				att_offset = at,
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			}),
			em(("pop%d_glow"):format(n), "GLOW", "SoftGlow", "low", 0, 200, 1.6, RAMP, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.0,
				att_offset = at,
				alpha_keys = ALPHA_GLOW,
				neon = true,
			}),
			drops(
				("pop%d_drops"):format(n),
				"full",
				0,
				250,
				0.45,
				2,
				{ lifetime = 0.25, speed_range = { 2, 5 }, att_offset = at }
			),
		},
	}
end

for _, boss in { false, true } do
	for n = 1, 4 do
		table.insert(R03.beats.ability, stackRow(n, boss))
	end
end
for n = 1, 4 do
	table.insert(R03.beats.ability, stackPop(n))
end

return R03
