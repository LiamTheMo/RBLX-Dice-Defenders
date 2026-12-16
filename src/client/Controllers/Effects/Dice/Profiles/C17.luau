--!strict
-- TEMPORARY profile for C17 Hushword: a copy of the old C11 profile until this die gets its own VFX pass.
-- C17 Blast (Common), schema 2, EMITTER-FIRST (W-155). Look only: the server owns every number (splash radius 8 is a
-- visual constant, the dashed marker is the die's identity). Source: _work_vfx\dice\C17\study.json + emitter_build.md.
-- Zero meshes: the orb is a locked HardGlow ball + hot core + Streak tail, the star is a SoftGlow burst under a small
-- Star4 glint (SoftGlow, not Star8, for flashes), radial sparks are Spike teardrops, embers are Ember dots, the marker
-- is the C11_DashRing decal. Common cap: <= 3 roles per beat, live <= 30. No white stops (hot = #FFE2A8).
local C17 = {}

local HOT, YELLOW, ORANGE, BODY, DEEP = "#FFE2A8", "#FFD166", "#FF8C42", "#D9622B", "#7A3414"
local SMOKE, SMOKE2, SMOKE3 = "#C9C9C4", "#8F8F8C", "#55524F"
local SPARK = { HOT, ORANGE, DEEP } -- hot -> orange -> burnt end
local GLOW = { YELLOW, ORANGE, BODY }
local FLASHC = { YELLOW, ORANGE, BODY } -- flashes start gold: HOT stacked additively reads white
local STAR = { YELLOW, ORANGE, DEEP }
local ORB = { ORANGE, BODY, DEEP }
local DUSTY = { SMOKE, SMOKE2, SMOKE3 }
local DROP = { squash = -0.7, orient = "VelocityParallel", spread = 180 } -- Spike streak thrown outward
local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies on the floor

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

-- Dashed splash marker on the ground (16 studs = the visual radius-8 splash).
local function marker(id: string, tier: string, at: number, dur: number, alphaKeys: { { number } })
	return {
		id = id,
		role = "DECAL",
		kind = "decal",
		tier = tier,
		texture = "FxTex_C11_DashRing",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "snap", alpha = "snap" }, -- decal ignores alpha_keys: hold opaque gold, fade only in the last 15%
		colors = { YELLOW, YELLOW, YELLOW },
		size_studs = { 16, 1, 16 },
		count = 0,
		anchor = "ground",
		alpha_keys = alphaKeys,
	}
end

-- One hit beat. k grows the star / glow with the enemy (normal 1, heavy 1.45, boss 2.0); sparks + embers counts are the
-- study's (12/4, 18/6, 20/8 trimmed so flash 2 + sparks + embers stays <= 30).
local function hit(sfx: string, k: number, sparks: number, embers: number, speed: number)
	return {
		dur_ms = 800, -- sheet: marker held to 680 ms, gone by 800
		layers = {
			-- Fireball: a big soft burst that blooms fast (the explosion body).
			em("hit_star" .. sfx, "FLASH", "SoftGlow", "low", 0, 300, 5 * k, FLASHC, "outExpo", "linearOut", {
				count = 1,
				lifetime = 0.35,
				size_start = 1.5 * k,
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			-- Shockwave: a flat ring that races out to the dashed marker's edge (16 studs) so the splash reach reads as a blast.
			em(
				"hit_shock" .. sfx,
				"FLASH",
				"RingThick",
				"full",
				0,
				350,
				13,
				{ YELLOW, ORANGE, DEEP },
				"outExpo",
				"linearOut",
				{
					count = 1,
					lifetime = 0.35,
					size_start = 2,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					att_offset = { 0, 0.3, 0 },
					alpha_keys = { { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
			em("hit_sparks" .. sfx, "SPARKS", "Spike", "low", 0, 400, 1.3, SPARK, "linearOut", "linearOut", {
				count = sparks,
				lifetime = 0.5,
				speed_range = { speed * 0.4, speed * 0.8 },
				drag = 2,
				size_keys = { { 0, 1.3 }, { 1, 0.2 } },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = true,
				squash = DROP.squash,
				orient = DROP.orient,
				spread = DROP.spread,
			}),
			marker("hit_decal" .. sfx, "low", 0, 800, { { 0, 0.1 }, { 0.85, 0.15 }, { 1, 1 } }),
		},
	}
end

C17.schema = 2
C17.id = "C17"
C17.name = "Hushword"
C17.palette = { hot = HOT, mid = ORANGE, cool = BODY }
C17.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2400, 2.2, ORB, "easeOut", "snap", {
				rate = 1.5,
				lifetime = 2,
				size_start = 1.4,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.8 }, { 0.4, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_motes", "SPARKS", "Ember", "full", 0, 2400, 0.6, SPARK, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				speed_range = { 0.4, 1 },
				spread = 40,
				emit_dir = "Top",
				att_offset = { 0, 1, 0 },
				neon = true,
			}),
		},
	},
	fire = {
		-- Charge: glow swells on the die top, motes are sucked inward, a small muzzle pop at 160-240 ms.
		dur_ms = 250,
		layers = {
			em("fire_glow", "GLOW", "SoftGlow", "low", 0, 200, 3.4, FLASHC, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.2,
				size_start = 1.4,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_motes", "SPARKS", "Ember", "low", 0, 200, 0.9, STAR, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.35,
				speed_range = { 4, 6 },
				rot = { 13, 71 },
				rot_speed = { -200, 260 },
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.8 }, { 1, 0.15 } },
				neon = true,
			}),
			em("fire_muzzle", "FLASH", "SoftGlow", "full", 160, 90, 1.8, FLASHC, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.1,
				size_start = 0.6,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- Orb: orange ball + hot core + halo + a short orange comet tail; everything rides the part (locked).
		dur_ms = 300,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			-- hot centre = anchor; orange ball ~1.1 studs + halo + fat ember comet on SPARKS
			em("flight_hot", "CORE", "HardGlow", "low", 0, 300, 1.44, { HOT, YELLOW, ORANGE }, "snap", "linearOut", {
				count = 1, -- r13b: orb present on the first frames
				rate = 0,
				lifetime = 0.3,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_orb", "SPARKS", "HardGlow", "full", 0, 300, 3.8, ORB, "snap", "linearOut", {
				count = 1,
				rate = 0,
				lifetime = 0.3,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.35 }, { 1, 1 } },
				neon = false,
			}),
			em(
				"flight_streak",
				"SPARKS",
				"StreakClean",
				"low",
				83,
				217,
				4.4,
				{ ORANGE, BODY, DEEP },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 0,
					lifetime = 0.3,
					locked_to_part = true,
					att_offset = { 0, 0, 4.57 },
					speed_range = { 0.2, 0.5 },
					spread = 6,
					squash = -0.25,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					alpha_keys = { { 0, 0.2 }, { 1, 1 } },
					neon = true,
				}
			),
			em("flight_halo", "SPARKS", "SoftGlow", "full", 0, 300, 4.2, GLOW, "snap", "linearOut", {
				count = 1,
				rate = 0,
				lifetime = 0.3,
				locked_to_part = true,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 6, 4, 14),
		heavy = hit("_heavy", 1.45, 9, 6, 16),
		boss = hit("_boss", 2.0, 10, 8, 15),
	},
	-- Splash (server radius 8): 1 telegraph marker on the shot's target, 2 spark fan on each nearby victim.
	ability = {
		{
			name = "splash_victim",
			dur_ms = 300,
			layers = {
				em(
					"proc_victim_sparks",
					"SPARKS",
					"Spike",
					"low",
					0,
					200,
					1.3,
					{ YELLOW, ORANGE, DEEP },
					"linearOut",
					"linearOut",
					{
						count = 2,
						lifetime = 0.35,
						speed_range = { 5, 9 },
						emit_dir = "Top",
						spread = 30,
						squash = DROP.squash,
						orient = DROP.orient,
						size_keys = { { 0, 1.3 }, { 1, 0.2 } },
						alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
						neon = true,
					}
				),
				em("proc_victim_glow", "FLASH", "SoftGlow", "full", 0, 150, 2.2, GLOW, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.2,
					size_start = 0.8,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.25 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "splash_telegraph",
			dur_ms = 300,
			layers = {
				-- the dashed ring now appears WITH the explosion (hit beat); the launch-time telegraph is only a small glow at the aim point
				em("proc_telegraph", "FLASH", "SoftGlow", "low", 0, 250, 1.6, FLASHC, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.25,
					size_start = 0.6,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "RingThick", "low", 0, 300, 5, DUSTY, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.8,
				att_offset = { 0, 1.4, 0 },
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_stars", "SPARKS", "Star4", "low", 0, 300, 1.6, STAR, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.5,
				speed_range = { 6, 10 },
				spread = 180,
				rot = { 11, 70 },
				rot_speed = { -250, 250 },
				size_keys = { { 0, 1.6 }, { 0.5, 1 }, { 1, 0.2 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 400,
		layers = {
			em("summon_glow", "GLOW", "SoftGlow", "low", 0, 300, 3, GLOW, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"summon_star",
				"CORE",
				"Star4",
				"full",
				150,
				150,
				2.2,
				STAR, -- not HOT: stacked additively it read white
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.2,
					size_start = 0.8,
					rot = { 13, 41 },
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em("summon_sparks", "SPARKS", "Star4", "low", 150, 250, 0.9, SPARK, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.4,
				speed_range = { 3, 6 },
				spread = 60,
				emit_dir = "Top",
				rot = { 9, 63 },
				rot_speed = { -200, 200 },
				att_offset = { 0, 0.8, 0 },
				size_keys = { { 0, 0.9 }, { 1, 0.15 } },
				neon = true,
			}),
		},
	},
}

return C17
