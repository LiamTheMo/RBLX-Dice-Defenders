--!strict
-- E03 Gravity (Epic), schema 2, EMITTER-FIRST (W-155): look only, the server owns every number (pull, boss slow).
-- Source: _work_vfx\dice\E03\study.json + emitter_build.md. Zero meshes: the planet-and-vortex read is a flat Spiral
-- disc (one rotation sign, never a pinwheel) + an orbiting RingDash + SoftGlow core; moons are two unequal SoftGlow
-- dots; the stopwatch is a camera-facing RingThick + one short sweeping Spike hand.
-- Epic cap: 5 layers per beat (same-role emitters are one layer), 6 emitters per effect, live <= 100.
-- Palette: pale lilac #E5C8FF, violet #7A3BFF, deep #4B0EA8; no white stops.
local E03 = {}

local PALE, ACC, DEEP = "#E5C8FF", "#7A3BFF", "#4B0EA8"
local BODY = { PALE, ACC, DEEP }
local HALO = { ACC, DEEP, DEEP }
local FLASH = { PALE, PALE, ACC }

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

-- A flat disc lying on the floor plane (R4): upright carrier + VelocityPerpendicular + speed 0.01, squashed for 3/4 view.
local function disc(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	sizeC: string,
	o: { [string]: any }
)
	local t: { [string]: any } = {
		upright = true,
		orient = "VelocityPerpendicular",
		speed = 0.01,
		spread = 0,
		squash = 0.3,
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, role, tex, tier, at, dur, size, colors, sizeC, "linearOut", t)
end

-- Inward-flowing motes (the "sphere" read): a Disc shape emitting toward the centre.
local function motes(id: string, tier: string, at: number, dur: number, size: number, o: { [string]: any })
	local t: { [string]: any } = {
		lifetime = 0.3,
		speed_range = { 4, 8 },
		shape = "Disc",
		shape_style = "Surface",
		shape_in_out = "Inward",
		att_offset = { 0, 1, 0 },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "SPARKS", "SoftGlow", tier, at, dur, size, { PALE, ACC, DEEP }, "linearOut", "linearOut", t)
end

-- Hit beat; k grows glow / spiral / rings with the enemy (normal 1, heavy 1.35, boss 1.8). Ring sizes grow slower.
local function hit(sfx: string, durMs: number, k: number, n: number)
	local r = k ^ 0.8
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_core" .. sfx,
				"FLASH",
				"SoftGlow",
				"low",
				0,
				100,
				1.4 * k ^ 0.75,
				{ ACC, ACC, DEEP },
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.1,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.45 }, { 0.4, 0.5 }, { 1, 1 } },
					neon = true,
				}
			),
			-- the gravity well collapsing: a spiral disc that spins up and fades
			disc("hit_spiral" .. sfx, "CORE", "Spiral", "full", 0, 300, 4.4 * r, BODY, "outCubic", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 0.9, 0 },
				rot = { 11, 37 },
				rot_speed = { 300, 380 },
				size_keys = { { 0, 1.6 * r }, { 0.5, 4.4 * r }, { 1, 3.8 * r } },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } },
			}),
			em("hit_glow" .. sfx, "GLOW", "SoftGlow", "low", 0, 300, 2.4 * r, HALO, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 0.8, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.35 }, { 1, 1 } },
				neon = true,
			}),
			-- two flat rings of different size: inner pale Ripple, outer violet Shockwave (the small ground shockwave)
			disc("ripple_1" .. sfx, "RING", "Ripple", "full", 0, 260, 3.6 * r, { PALE, ACC, DEEP }, "outCubic", {
				count = 1,
				lifetime = 0.26,
				att_offset = { 0, 0.5, 0 },
				squash = 0.35,
			}),
			disc("ripple_2" .. sfx, "RING", "Shockwave", "low", 0, 300, 4.0 * r, { ACC, ACC, DEEP }, "outCubic", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 0.4, 0 },
				squash = 0.3,
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } },
			}),
			motes("hit_motes" .. sfx, "full", 20, 300, 0.9, { count = n, speed_range = { 5, 10 } }),
		},
	}
end

E03.schema = 2
E03.id = "E03"
E03.name = "Gravity"
E03.palette = { hot = PALE, mid = ACC, cool = DEEP }
E03.pullFxMs = 1200 -- Timers PULL_FX (client info)
E03.bossSlowMs = 1500 -- Config\Dice bossSlowFor; DiceWiring passes it as ctx.statusMs

E03.beats = {
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			em("rim_glow", "GLOW", "SoftGlow", "low", 0, 3000, 2.6, HALO, "linearOut", "snap", {
				rate = 3,
				lifetime = 1.6,
				size_start = 2.4,
				flat = true,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			-- tilted orbit ring, one turn per ~13 s (25 deg/s, one sign)
			disc("orbit_ring", "RING", "RingDash", "low", 0, 3000, 5.6, BODY, "snap", {
				rate = 1.5,
				lifetime = 1.6,
				size_start = 5.6,
				att_offset = { 0, 0.6, 0 },
				rot = { 11, 37 },
				rot_speed = { 22, 28 },
				squash = 0.35,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
			}),
			-- the planet: a slow spiral disc inside the ring
			disc("idle_spiral", "CORE", "Spiral", "full", 0, 3000, 2.6, BODY, "snap", {
				rate = 2,
				lifetime = 1.6,
				size_start = 2.6,
				att_offset = { 0, 1, 0 },
				rot = { 11, 37 },
				rot_speed = { 30, 40 },
				squash = 0.3,
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			-- two unequal moons, not opposite each other (two emitters, different size and speed)
			em("moons", "SPARKS", "SoftGlow", "full", 0, 3000, 0.55, { PALE, ACC, DEEP }, "linearOut", "linearOut", {
				rate = 2,
				lifetime = 1.5,
				speed_range = { 0.2, 0.6 },
				spread = 180,
				att_offset = { 1.4, 1, 0.6 },
				neon = true,
			}),
			em(
				"idle_moon2",
				"SPARKS",
				"SoftGlow",
				"full",
				0,
				3000,
				0.35,
				{ PALE, ACC, DEEP },
				"linearOut",
				"linearOut",
				{
					rate = 2,
					lifetime = 1.3,
					speed_range = { 0.3, 0.8 },
					spread = 180,
					att_offset = { -1.8, 1.1, -0.2 },
					neon = true,
				}
			),
		},
	},
	fire = {
		dur_ms = 200,
		layers = {
			-- violet glow collapses onto the die, lilac flecks close in, a spiral spins up, a flare at the front
			em("fire_glow", "GLOW", "SoftGlow", "low", 0, 120, 3.0, HALO, "easeIn", "linearOut", {
				count = 1,
				lifetime = 0.12,
				size_start = 3.0,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			motes("gather", "low", 0, 110, 0.9, { count = 6, lifetime = 0.1 }),
			disc("fire_spiral", "CORE", "Spiral", "full", 0, 180, 3.4, BODY, "outCubic", {
				count = 1,
				lifetime = 0.17,
				att_offset = { 0, 1, 0 },
				rot = { 11, 37 },
				rot_speed = { 250, 330 },
				size_keys = { { 0, 1.2 }, { 0.5, 3.4 }, { 1, 2.6 } },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
			em("flare", "FLASH", "SoftGlow", "full", 60, 120, 2.0, FLASH, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- every emitter rides the shot (locked_to_part); roles CORE x3, GLOW, TRAIL, SPARKS = 4 layers. Live ~35.
		dur_ms = 300,
		layers = {
			em("shell", "CORE", "HardGlow", "low", 0, 300, 2.6, { ACC, DEEP, DEEP }, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.2,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.7, 0.4 }, { 1, 1 } },
				neon = false,
			}),
			em("core", "CORE", "SoftGlow", "full", 0, 300, 1.4, { PALE, PALE, ACC }, "snap", "linearOut", {
				rate = 20,
				lifetime = 0.15,
				locked_to_part = true,
				alpha_keys = { { 0, 0.3 }, { 0.7, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			-- a small spinning spiral disc riding the orb: the gravity well
			em("fl_spiral", "CORE", "Spiral", "full", 0, 300, 2.8, BODY, "snap", "linearOut", {
				rate = 24,
				lifetime = 0.2,
				locked_to_part = true,
				rot = { 11, 37 },
				rot_speed = { 280, 360 },
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("glow", "GLOW", "SoftGlow", "low", 0, 300, 3.0, HALO, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.2,
				locked_to_part = true,
				alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			em("speed_lines", "TRAIL", "Streak", "full", 0, 300, 1.8, { PALE, ACC, DEEP }, "snap", "linearOut", {
				rate = 40,
				lifetime = 0.12,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 3, 6 },
				spread = 14,
				squash = -0.75,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_sparks", "SPARKS", "SoftGlow", "full", 0, 300, 0.8, { PALE, ACC, DEEP }, "linearOut", "linearOut", {
				rate = 30,
				lifetime = 0.25,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 1, 3 },
				spread = 40,
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 340, 1, 6),
		heavy = hit("_heavy", 400, 1.35, 8),
		boss = hit("_boss", 450, 1.8, 12),
	},
	ability = {
		-- [1] pull: DiceWiring plays this once per pulled enemy at its ground point (the server stamps PullIds only)
		{
			name = "pull",
			dur_ms = 1200,
			layers = {
				-- the vortex: one big flat spiral disc, one sign, pops open then settles
				disc("vortex", "CORE", "Spiral", "full", 0, 1100, 5.6, BODY, "backOut", {
					rate = 6,
					lifetime = 0.9,
					size_start = 1.6,
					att_offset = { 0, 0.6, 0 },
					rot = { 11, 37 },
					rot_speed = { 260, 320 },
					squash = 0.32,
					size_keys = { { 0, 1.6 }, { 0.15, 5.6 }, { 0.85, 5.2 }, { 1, 2.0 } },
					alpha_keys = { { 0, 0.35 }, { 0.2, 0.4 }, { 0.8, 0.5 }, { 1, 1 } },
				}),
				-- dashed turning ring over it (300 deg/s, same sign)
				disc("turn", "RING", "RingDash", "low", 0, 1100, 6.4, { PALE, ACC, DEEP }, "outCubic", {
					rate = 2,
					lifetime = 1.0,
					size_start = 3.2,
					att_offset = { 0, 0.8, 0 },
					rot = { 11, 37 },
					rot_speed = { 280, 320 },
					size_keys = { { 0, 3.2 }, { 0.5, 5.8 }, { 1, 6.4 } },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
				disc("ground_ring", "RING", "Shockwave", "full", 0, 300, 4.6, { ACC, ACC, DEEP }, "outCubic", {
					count = 1,
					lifetime = 0.3,
					att_offset = { 0, 0.4, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } },
				}),
				motes("motes", "full", 100, 800, 0.9, {
					rate = 24,
					lifetime = 0.35,
					speed_range = { 5, 9 },
					att_offset = { 0, 0.8, 0 },
				}),
				em(
					"pull_flash",
					"FLASH",
					"SoftGlow",
					"full",
					0,
					200,
					1.4,
					{ ACC, ACC, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.2,
						att_offset = { 0, 1, 0 },
						alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
						neon = true,
					}
				),
				em("pull_glow", "GLOW", "SoftGlow", "full", 0, 1100, 2.0, HALO, "outCubic", "linearOut", {
					rate = 3,
					lifetime = 0.9,
					size_start = 1.4,
					att_offset = { 0, 0.7, 0 },
					flat = true,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		-- [2] fill (0-6.6 s on the die, one pull cycle): the orbit ring charges up in three steps (rate 2 -> 7 -> 19) while a
		-- moon drifts up and the glow keeps burning. Not a loop: play once per cycle at the die.
		{
			name = "fill",
			dur_ms = 6600,
			layers = {
				disc("fill_ring_a", "RING", "RingDash", "low", 0, 6600, 5.6, BODY, "snap", {
					count = 1,
					rate = 2,
					lifetime = 1.6,
					size_start = 5.6,
					att_offset = { 0, 0.6, 0 },
					rot = { 11, 37 },
					rot_speed = { 22, 28 },
					squash = 0.35,
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } },
				}),
				disc("fill_ring_b", "RING", "RingDash", "full", 2200, 4400, 5.2, BODY, "snap", {
					count = 1,
					rate = 5,
					lifetime = 1.2,
					size_start = 5.2,
					att_offset = { 0, 0.6, 0 },
					rot = { 13, 41 },
					rot_speed = { 24, 32 },
					squash = 0.35,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
				disc("fill_ring_c", "RING", "RingDash", "full", 4400, 2200, 4.8, BODY, "snap", {
					count = 1,
					rate = 12,
					lifetime = 1.0,
					size_start = 4.8,
					att_offset = { 0, 0.6, 0 },
					rot = { 17, 43 },
					rot_speed = { 26, 36 },
					squash = 0.35,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				em(
					"fill_moon",
					"SPARKS",
					"SoftGlow",
					"full",
					0,
					6600,
					0.55,
					{ PALE, ACC, DEEP },
					"linearOut",
					"linearOut",
					{
						count = 1,
						rate = 2,
						lifetime = 1.5,
						speed_range = { 0.4, 0.8 },
						spread = 20,
						accel = { 0, 1.2, 0 },
						att_offset = { 1.4, 1, 0.6 },
						neon = true,
					}
				),
				em("fill_glow", "GLOW", "SoftGlow", "low", 0, 6600, 2.6, HALO, "linearOut", "snap", {
					count = 1,
					rate = 3,
					lifetime = 1.6,
					size_start = 2.2,
					flat = true,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		-- [3] telegraph (6.6-7.0 s on the die): a small flat spiral fades in (0.3 -> 0.6 of the pull vortex), motes close in.
		{
			name = "telegraph",
			dur_ms = 400,
			layers = {
				disc("tele_vortex", "CORE", "Spiral", "low", 0, 400, 3.4, BODY, "outCubic", {
					count = 1,
					lifetime = 0.4,
					att_offset = { 0, 0.6, 0 },
					rot = { 11, 37 },
					rot_speed = { 240, 300 },
					size_keys = { { 0, 1.7 }, { 1, 3.4 } },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.55 }, { 1, 0.4 } },
				}),
				em("tele_glow", "GLOW", "SoftGlow", "full", 0, 400, 2.4, HALO, "outCubic", "linearOut", {
					count = 2,
					lifetime = 0.4,
					size_start = 1.2,
					flat = true,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				motes("tele_motes", "full", 0, 400, 0.7, { count = 6, lifetime = 0.4, speed_range = { 3, 6 } }),
			},
		},
		-- [4] boss_rim (0.4 s at each boss in range, at its ground point): a faint violet rim tying the telegraph to the target.
		{
			name = "boss_rim",
			dur_ms = 400,
			layers = {
				disc("rim_ring", "RING", "RingThick", "low", 0, 400, 5.0, { PALE, ACC, DEEP }, "outCubic", {
					count = 1,
					lifetime = 0.4,
					att_offset = { 0, 0.5, 0 },
					rot = { 11, 37 },
					size_keys = { { 0, 3.6 }, { 1, 5.0 } },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.6 }, { 1, 1 } },
				}),
				em("bossrim_glow", "GLOW", "SoftGlow", "low", 0, 400, 3.0, HALO, "outCubic", "linearOut", {
					count = 2,
					lifetime = 0.4,
					size_start = 1.4,
					flat = true,
					att_offset = { 0, 0.7, 0 },
					alpha_keys = { { 0, 0.65 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	status = {
		-- Boss slow, ~1.5 s: a stopwatch floating over the boss (ring + sweeping hand + glow + streaks) and a ground arc.
		start = {
			dur_ms = 1650,
			layers = {
				em("face", "RING", "RingThick", "low", 0, 1650, 2.2, { PALE, ACC, DEEP }, "backOut", "snap", {
					rate = 3,
					lifetime = 0.9,
					size_start = 1.8,
					att_offset = { 0, 2.6, 0 },
					size_keys = { { 0, 1.6 }, { 0.2, 2.2 }, { 1, 2.0 } },
					alpha_keys = { { 0, 0.45 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				-- one short sweeping hand (360 deg per 1.5 s = 240 deg/s, one sign); lifetime keeps a single hand live
				em("hands", "CORE", "Spike", "low", 0, 1650, 1.2, { ACC, ACC, DEEP }, "snap", "linearOut", {
					rate = 2.2,
					lifetime = 0.35,
					size_start = 1.2,
					att_offset = { 0, 2.6, 0 },
					speed = 0.01,
					spread = 0,
					squash = -0.75,
					rot = { 10, 14 },
					rot_speed = { 240, 250 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } },
					neon = true,
				}),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 1650, 1.4, HALO, "outCubic", "linearOut", {
					rate = 3,
					lifetime = 1.0,
					size_start = 1.0,
					att_offset = { 0, 2.6, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"streaks",
					"SPARKS",
					"Streak",
					"full",
					0,
					1650,
					1.2,
					{ PALE, ACC, DEEP },
					"linearOut",
					"linearOut",
					{
						rate = 20,
						lifetime = 0.25,
						speed_range = { 2, 4 },
						spread = 180,
						squash = -0.6,
						orient = "VelocityParallel",
						att_offset = { 0, 2.6, 0 },
						neon = true,
					}
				),
				{
					id = "status_mark",
					role = "DECAL",
					kind = "decal",
					tier = "full",
					texture = "FxTex_RingThin",
					start_ms = 0,
					dur_ms = 1600,
					curves = { size = "outCubic", alpha = "snap" },
					alpha_keys = { { 0, 0.5 }, { 0.08, 0.5 }, { 0.9, 0.6 }, { 1, 1 } },
					colors = { ACC },
					size_studs = { 5, 1, 5 },
					count = 0,
					anchor = "ground",
				},
			},
		},
		-- End of the slow (clock-based, not played by DiceWiring yet): the face shrinks out in a puff.
		stop = {
			dur_ms = 250,
			layers = {
				em("status_end", "GLOW", "SoftGlow", "low", 0, 240, 1.8, HALO, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.24,
					size_start = 1.2,
					att_offset = { 0, 2.6, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"status_end_ring",
					"RING",
					"RingThick",
					"full",
					0,
					240,
					2.0,
					{ PALE, ACC, DEEP },
					"linear",
					"linearOut",
					{
						count = 1,
						lifetime = 0.24,
						att_offset = { 0, 2.6, 0 },
						size_keys = { { 0, 2.0 }, { 1, 0.8 } },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
	},
	merge = {
		dur_ms = 650,
		layers = {
			-- collapse ring closes in, then the ground shockwave goes out
			disc("gravity_collapse", "RING", "Shockwave", "low", 0, 300, 2.4, { ACC, ACC, DEEP }, "easeIn", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.2, 0 },
				size_keys = { { 0, 2.4 }, { 1, 0.8 } },
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
			}),
			disc("ground_shockwave", "RING", "Shockwave", "full", 150, 350, 5.0, BODY, "outCubic", {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 0.5, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } },
			}),
			em("stars", "SPARKS", "Star4", "low", 0, 300, 1.4, { ACC, ACC, DEEP }, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.3,
				speed_range = { 5, 10 },
				spread = 180,
				att_offset = { 0, 1.2, 0 },
				rot = { 5, 80 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
			em("mg_flare", "FLASH", "SoftGlow", "full", 0, 120, 1.6, { ACC, ACC, DEEP }, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 1.2, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			-- spiral that winds in and blooms out: the merged die's gravity well
			disc("mg_spiral", "CORE", "Spiral", "full", 0, 500, 4.2, BODY, "outCubic", {
				count = 1,
				lifetime = 0.5,
				att_offset = { 0, 1.0, 0 },
				rot = { 11, 37 },
				rot_speed = { 260, 340 },
				size_keys = { { 0, 1.0 }, { 0.4, 4.2 }, { 1, 3.2 } },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } },
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			em("sm_flare", "FLASH", "SoftGlow", "low", 0, 100, 1.8, FLASH, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			disc("sm_ring", "RING", "Ripple", "low", 0, 250, 4.0, { PALE, ACC, DEEP }, "outCubic", {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 0.6, 0 },
			}),
			motes("sm_motes", "full", 100, 300, 0.9, { count = 6 }),
			disc("sm_spiral", "CORE", "Spiral", "full", 0, 300, 3.2, BODY, "backOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 0.9, 0 },
				rot = { 11, 37 },
				rot_speed = { 240, 320 },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } },
			}),
		},
	},
}

return E03
