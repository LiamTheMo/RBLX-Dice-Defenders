--!strict
-- C11 Blast (Common), schema 2, EMITTER-FIRST (W-155). Look only: the server owns every number (splash radius 8 is a
-- visual constant, the dashed marker is the die's identity). Source: _work_vfx\dice\C11\study.json + emitter_build.md.
-- Zero meshes: the orb is a locked HardGlow ball + hot core + Streak tail, the star is a SoftGlow burst under a small
-- Star4 glint (SoftGlow, not Star8, for flashes), radial sparks are Spike teardrops, embers are Ember dots, the marker
-- is the C11_DashRing decal. Common cap: <= 3 roles per beat, live <= 30. No white stops (hot = #FFE2A8).
local C11 = {}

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
		dur_ms = 700,
		layers = {
			em("hit_star" .. sfx, "FLASH", "SoftGlow", "low", 0, 250, 4.2 * k, FLASHC, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.4 * k,
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("hit_star_in" .. sfx, "FLASH", "Star4", "full", 0, 160, 2.6 * k, STAR, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.2,
				size_start = 0.8 * k,
				rot = { 11, 37 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("hit_sparks" .. sfx, "SPARKS", "Spike", "low", 0, 350, 1.3, SPARK, "linearOut", "linearOut", {
				count = sparks,
				lifetime = 0.3,
				speed_range = { speed * 0.55, speed },
				drag = 4,
				size_keys = { { 0, 1.3 }, { 1, 0.2 } },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = true,
				squash = DROP.squash,
				orient = DROP.orient,
				spread = DROP.spread,
			}),
			em("hit_embers" .. sfx, "SPARKS", "Ember", "full", 60, 600, 0.7, SPARK, "linearOut", "linearOut", {
				count = embers,
				lifetime = 0.6,
				speed_range = { 2, 6 },
				spread = 180,
				accel = { 0, 3, 0 },
				neon = true,
			}),
			marker("hit_decal" .. sfx, "low", 0, 350, { { 0, 0.1 }, { 0.5, 0.15 }, { 1, 1 } }),
		},
	}
end

C11.schema = 2
C11.id = "C11"
C11.name = "Blast"
C11.palette = { hot = HOT, mid = ORANGE, cool = BODY }
C11.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2400, 2.2, ORB, "easeOut", "snap", {
				rate = 3,
				lifetime = 1.6,
				size_start = 1.4,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.8 }, { 0.4, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_motes", "SPARKS", "Ember", "full", 0, 2400, 0.6, SPARK, "linearOut", "linearOut", {
				rate = 2,
				lifetime = 1.4,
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
				count = 6,
				lifetime = 0.2,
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
			em("flight_orb", "CORE", "HardGlow", "low", 0, 300, 1.5, ORB, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.2,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.3 }, { 0.7, 0.45 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_hot", "CORE", "HardGlow", "full", 0, 300, 0.9, { HOT, YELLOW, ORANGE }, "snap", "linearOut", {
				rate = 20,
				lifetime = 0.1,
				locked_to_part = true,
				att_offset = { 0.1, 0.15, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_streak", "TRAIL", "Streak", "low", 83, 217, 3.4, { ORANGE, BODY, DEEP }, "snap", "linearOut", {
				rate = 40,
				lifetime = 0.16,
				emit_dir = "Back", -- not locked: a locked streak has no velocity, so VelocityParallel drew it centred on the orb
				speed_range = { 2, 4 },
				spread = 0,
				squash = -0.5,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.25 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_halo", "GLOW", "SoftGlow", "full", 0, 300, 2.4, GLOW, "snap", "linearOut", {
				rate = 18,
				lifetime = 0.2,
				locked_to_part = true,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 12, 4, 14),
		heavy = hit("_heavy", 1.45, 16, 6, 16),
		boss = hit("_boss", 2.0, 18, 8, 15),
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
						count = 3,
						lifetime = 0.2,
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
				marker("proc_telegraph", "low", 0, 300, { { 0, 0.3 }, { 0.5, 0.2 }, { 1, 0.5 } }),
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
				count = 6,
				lifetime = 0.3,
				speed_range = { 6, 10 },
				spread = 180,
				rot = { 11, 70 },
				rot_speed = { -250, 250 },
				size_keys = { { 0, 1.6 }, { 0.5, 1 }, { 1, 0.2 } },
				neon = true,
			}),
			em("merge_glow", "GLOW", "SoftGlow", "full", 0, 300, 3, FLASHC, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.2,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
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
				{ HOT, YELLOW, ORANGE },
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
				count = 6,
				lifetime = 0.25,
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

return C11
