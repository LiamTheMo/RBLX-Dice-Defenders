--!strict
-- Grasp's cyan atom motif flares into a collapsing well. Preserve the base pull clock and boss slow.
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.1, 0 }
local E07 = {}

local PALE, ACC, DEEP = "#D3FCFF", "#40F0FF", "#105668"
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
	local layers = {
		em(
			"hit_core" .. sfx,
			"FLASH",
			"SoftGlow",
			"low",
			0,
			200,
			4.5 * k ^ 0.75,
			{ PALE, PALE, ACC }, -- fix13b: no white stop
			"easeOut",
			"decay",
			{
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1, 0 },
				size_start = 3.3 * k ^ 0.75, -- fix13d: big, visible at t0
				alpha_keys = { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } },
				neon = true,
			}
		),
		-- flat teal residual glow
		em("hit_glow" .. sfx, "GLOW", "SoftGlow", "low", 0, 300, 2.4 * r, HALO, "outCubic", "linearOut", {
			count = 1,
			flat = true,
			lifetime = 0.3,
			att_offset = { 0, 0.8, 0 },
			alpha_keys = { { 0, 0.15 }, { 0.5, 0.25 }, { 1, 1 } },
			neon = true,
		}),
		-- two flat rings of different size: inner pale Ripple, outer teal Shockwave (the small ground shockwave)
		disc("ripple_1" .. sfx, "SPARKS", "Ripple", "full", 0, 260, 3.0 * r, { PALE, "#A56BFF", ACC }, "outCubic", {
			count = 1,
			lifetime = 0.26,
			att_offset = { 0, 0.8, 0 },
			upright = false, -- fix13b: camera-facing ring; the edge-on flat disc rendered as a 1 px hairline
			orient = "FacingCamera",
			squash = 0,
			size_start = 0.8,
			alpha_keys = { { 0, 0.0 }, { 0.6, 0.15 }, { 1, 1 } },
		}),
		disc("ripple_2" .. sfx, "SPARKS", "Shockwave", "low", 0, 300, 5.0 * k ^ 0.57, { "#A56BFF", "#A56BFF", ACC }, "outCubic", {
			count = 1,
			lifetime = 0.3,
			att_offset = { 0, 0.8, 0 },
			upright = false, -- fix13b: camera-facing ring (no hairline)
			orient = "FacingCamera",
			squash = 0,
			size_start = 1.0,
			alpha_keys = { { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } },
		}),
	}
	if n > 0 then -- sheet: inward motes on heavy / boss only
		table.insert(layers, motes("hit_motes" .. sfx, "full", 20, 300, 0.9, { count = n, speed_range = { 5, 10 } }))
	end
	return { dur_ms = durMs, layers = layers }
end

E07.muzzleOffset = TIP
E07.moveBeats = { rescue = { 5 }, grip = { 6 }, well = { 7, 8 }, throw = { 9 } }
E07.schema = 2
E07.id = "E07"
E07.name = "Grasp"
E07.palette = { hot = PALE, mid = ACC, cool = DEEP }
E07.pullFxMs = 1200 -- Timers PULL_FX (client info)
E07.bossSlowMs = 1500 -- Config\Dice bossSlowFor; DiceWiring passes it as ctx.statusMs

E07.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			G.plate(
				"orbit_ring",
				"RingDash",
				"low",
				0,
				2000,
				3.8,
				BODY,
				55,
				{ count = 0, rate = 1, hold = true, att_offset = TIP, squash = 0.24 }
			),
			G.stream(
				"idle_planet",
				"CORE",
				"E03_Shell",
				"low",
				0,
				2000,
				1,
				0.16,
				1.3,
				BODY,
				{ lifetime = 2, size_start = 1.2, hold = true, att_offset = { 0, 2.95, 0 }, emit_dir = "Top" }
			),
			G.stream(
				"moons",
				"SPARKS",
				"HardGlow",
				"full",
				0,
				2000,
				2,
				0.5,
				0.44,
				FLASH,
				{ lifetime = 1.5, hold = true, att_offset = { -1.64, 2.27, 0.6 }, emit_dir = "Top" }
			),
			G.stream(
				"idle_moon2",
				"SPARKS",
				"Star4",
				"full",
				0,
				2000,
				2,
				0.65,
				0.56,
				BODY,
				{ lifetime = 1.35, hold = true, att_offset = { 1.72, 2.16, -0.4 }, emit_dir = "Top" }
			),
		},
	},
	fire = {
		dur_ms = 320,
		layers = {
			G.plate("fire_collapse", "GravitySpoke", "low", 0, 240, 0.95, BODY, 440, { size_start = 4.1, att_offset = TIP }),
			G.flash("flare", "Star8", "low", 85, 2.3, FLASH, { att_offset = TIP }),
			G.burst(
				"gather",
				"SoftGlow",
				"full",
				0,
				0.25,
				6,
				5,
				0.55,
				BODY,
				{ shape = "Sphere", shape_style = "Surface", shape_in_out = "Inward", att_offset = TIP }
			),
		},
	},
	flight = F.flight("E03_Shell", "StreakClean", "HardGlow", BODY, 280),
	hit = {
		normal = hit("", 340, 1, 0),
		heavy = hit("_heavy", 400, 1.35, 5),
		boss = hit("_boss", 450, 1.8, 8),
	},
	ability = {
		-- [1] pull: DiceWiring plays this once per pulled enemy at its ground point (the server stamps PullIds only)
		{
			name = "pull",
			dur_ms = 1200,
			layers = {
				-- the vortex: one big flat spiral disc, one sign, pops open then settles
				disc("vortex", "CORE", "Spiral", "full", 0, 1100, 5.6, BODY, "backOut", {
					rate = 2.5,
					lifetime = 1.2,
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
					rate = 1.5,
					lifetime = 1.2,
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
					rate = 10,
					lifetime = 0.5,
					speed_range = { 5, 9 },
					att_offset = { 0, 0.8, 0 },
				}),
				em("pull_flash", "FLASH", "SoftGlow", "full", 0, 200, 1.4, { ACC, ACC, DEEP }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.2,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("pull_glow", "GLOW", "SoftGlow", "full", 0, 1100, 2.0, HALO, "outCubic", "linearOut", {
					rate = 2,
					lifetime = 1.2,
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
					rate = 1.5,
					lifetime = 2,
					size_start = 5.6,
					att_offset = { 0, 0.6, 0 },
					rot = { 11, 37 },
					rot_speed = { 22, 28 },
					squash = 0.35,
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } },
				}),
				disc("fill_ring_b", "RING", "RingDash", "full", 2200, 4400, 5.2, BODY, "snap", {
					count = 1,
					rate = 2.5,
					lifetime = 1.6,
					size_start = 5.2,
					att_offset = { 0, 0.6, 0 },
					rot = { 13, 41 },
					rot_speed = { 24, 32 },
					squash = 0.35,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
				disc("fill_ring_c", "RING", "RingDash", "full", 4400, 2200, 4.8, BODY, "snap", {
					count = 1,
					rate = 4,
					lifetime = 1.2,
					size_start = 4.8,
					att_offset = { 0, 0.6, 0 },
					rot = { 17, 43 },
					rot_speed = { 26, 36 },
					squash = 0.35,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				em("fill_moon", "SPARKS", "SoftGlow", "full", 0, 6600, 0.55, { PALE, ACC, DEEP }, "linearOut", "linearOut", {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					speed_range = { 0.4, 0.8 },
					spread = 20,
					accel = { 0, 1.2, 0 },
					att_offset = { 1.4, 1, 0.6 },
					neon = true,
				}),
				em("fill_glow", "GLOW", "SoftGlow", "low", 0, 6600, 2.6, HALO, "linearOut", "snap", {
					count = 1,
					rate = 1.5,
					lifetime = 2,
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
					count = 1,
					lifetime = 0.4,
					size_start = 1.2,
					flat = true,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				motes("tele_motes", "full", 0, 400, 0.7, { count = 4, lifetime = 0.4, speed_range = { 3, 6 } }),
			},
		},
		-- [4] boss_rim (0.4 s at each boss in range, at its ground point): a faint teal rim tying the telegraph to the target.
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
					count = 1,
					lifetime = 0.4,
					size_start = 1.4,
					flat = true,
					att_offset = { 0, 0.7, 0 },
					alpha_keys = { { 0, 0.65 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		F.beat("rescue", 620, {
			G.plate("rescue_pull", "Spiral", "low", 0, 490, 1.7, BODY, -400, { size_start = 6.9, anchor = "ground" }),
			G.flash("rescue_pop", "Star8", "low", 330, 2.9, FLASH),
			G.burst("rescue_trace", "ThinStreak", "full", 50, 0.4, 8, 13, 1.5, BODY, { orient = "VelocityParallel" }),
		}),
		F.beat("grip", 1500, {
			G.plate("grip_helix", "ArcCircle", "full", 85, 1320, 3.8, FLASH, 210, {
				anchor = "enemy", size_start = 5.6, att_offset = { 0, 0.35, 0 }, speed = 0.4,
			}),
			G.glow("grip_lock", "CK_Lock", "low", 0, 1350, 1.8, FLASH, { anchor = "enemy", att_offset = { 0, 2.6, 0 } }),
			G.plate("grip_bands", "ArcCircle", "low", 0, 1500, 3, BODY, -150, { anchor = "ground", size_start = 5.3 }),
		}),
		F.zone(
			"well",
			"GravitySpoke",
			"Spiral",
			BODY,
			3000,
			-230,
			G.stream(
				"well_traces",
				"SPARKS",
				"ThinStreak",
				"full",
				0,
				3000,
				10,
				12,
				1.6,
				FLASH,
				{
					shape = "Disc", shape_style = "Surface", shape_in_out = "Inward",
					orient = "VelocityParallel", lifetime = 0.47, squash = -0.5,
				}
			)
		),
		F.beat("well_root", 1850, {
			G.glow("well_shell", "E03_Shell", "low", 0, 1800, 4.3, BODY, { anchor = "enemy", size_start = 5.6 }),
			G.flash("well_lock", "CK_Lock", "low", 100, 2.1, FLASH, { att_offset = { 0, 2.8, 0 } }),
		}),
		F.beat("throw", 760, {
			F.link("throw_tether", FLASH, 0.34, 360),
			G.plate("throw_pull", "GravitySpoke", "low", 0, 380, 1.7, BODY, 450, { size_start = 8 }),
			G.ring("throw_release", "Shockwave", "full", 310, 430, 10.5, FLASH, { anchor = "ground" }),
			G.flash("throw_burst", "Star8", "low", 315, 5.4, FLASH),
		}),
	},
	status = {
		-- Boss slow, ~1.5 s: a stopwatch floating over the boss (ring + sweeping hand + glow + streaks) and a ground arc.
		start = {
			dur_ms = 1650,
			layers = {
				em("face", "RING", "RingThick", "low", 0, 1650, 2.2, { PALE, ACC, DEEP }, "backOut", "snap", {
					count = 1,
					lifetime = 1.65,
					size_start = 1.8,
					att_offset = { 0, 2.6, 0 },
					size_keys = { { 0, 1.6 }, { 0.2, 2.2 }, { 1, 2.0 } },
					alpha_keys = { { 0, 0.45 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				-- one short sweeping hand (360 deg per 1.5 s = 240 deg/s, one sign); lifetime keeps a single hand live
				em("hands", "CORE", "Spike", "low", 0, 1650, 1.2, { ACC, ACC, DEEP }, "snap", "linearOut", {
					count = 1,
					lifetime = 1.65,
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
					count = 1,
					lifetime = 1.65,
					size_start = 1.0,
					att_offset = { 0, 2.6, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("streaks", "SPARKS", "Streak", "full", 0, 1650, 1.2, { PALE, ACC, DEEP }, "linearOut", "linearOut", {
					rate = 8,
					lifetime = 0.4,
					speed_range = { 2, 4 },
					spread = 180,
					squash = -0.6,
					orient = "VelocityParallel",
					att_offset = { 0, 2.6, 0 },
					neon = true,
				}),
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
				em("status_end", "GLOW", "SoftGlow", "low", 0, 240, 1.4, HALO, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.24,
					size_start = 1.2,
					att_offset = { 0, 2.6, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = false,
				}),
				em("status_end_ring", "RING", "RingThick", "full", 0, 240, 2.0, { PALE, ACC, DEEP }, "linear", "linearOut", {
					count = 1,
					lifetime = 0.24,
					att_offset = { 0, 2.6, 0 },
					size_keys = { { 0, 2.0 }, { 1, 0.8 } },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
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
				count = 4,
				lifetime = 0.3,
				speed_range = { 5, 10 },
				spread = 180,
				att_offset = { 0, 1.2, 0 },
				rot = { 5, 80 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
			em("mg_motes", "SPARKS", "HardGlow", "full", 80, 570, 0.6, { PALE, ACC, DEEP }, "linearOut", "linearOut", {
				count = 5,
				lifetime = 0.8,
				speed_range = { 1.5, 3.5 },
				spread = 60,
				emit_dir = "Top",
				accel = { 0, 2, 0 },
				att_offset = { 0, 1.2, 0 },
				squash = 0,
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
			motes("sm_motes", "full", 100, 300, 0.9, { count = 4 }),
		},
	},
}

return E07
