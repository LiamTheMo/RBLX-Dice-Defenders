--!strict
-- R05 Haze (Rare), schema 2, EMITTER-FIRST (W-155/W-180): look only, the server owns every number. Source:
-- _work_vfx\dice\R05\study.json + emitter_build.md. Zero meshes: the crystal fan is Spike emitters, shards are Chip kites,
-- the snowflake is three Spike arms 60 degrees apart (chunky, floating above the enemy), the freeze dome is a translucent
-- HardGlow disc with Spike ribs and a RingThick rim, rings are RingThin/RingDash, tails are locked Streaks.
-- Rare cap: 4 layers per beat (same-role emitters are one layer), 6 emitters per effect, live <= 60.
-- Palette: pale ice, #7FEFFF light, #00D9FF cyan, deep blue under-glow; white only on flashes.
local R05 = {}
local G = require(script.Parent.Parent.W1EpicRareFx)

-- Keep the bright ice attack separate from the muted blue-grey mist in the Haze icon.
local WHITE, PALE, LIGHT, CYAN, UNDER = "#E6FDFF", "#BFF6FF", "#7FEFFF", "#00D9FF", "#6187A1"
local BODY = { PALE, LIGHT, CYAN }
local HALO = { PALE, "#9FC6D9", UNDER }
local SHARD = { PALE, LIGHT, CYAN }
local GLINT = { PALE, LIGHT, CYAN }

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

-- A fixed-angle Spike (double-ended soft streak); fans and snowflake arms are several of these at different rot.
local function spike(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	rot: { number },
	o: { [string]: any }
)
	local t: { [string]: any } = { speed = 0.01, spread = 0, squash = -0.45, rot = rot, neon = true }
	for k, v in o do
		t[k] = v
	end
	return em(id, role, "Spike", tier, at, dur, size, BODY, "outCubic", "linearOut", t)
end

-- Hit beat; k grows flash / crystal fan / shards / glow with the enemy (normal 1, heavy 1.4, boss 1.9).
local function hit(sfx: string, durMs: number, k: number, shards: number, lifeS: number)
	local centre, fan = 2.0 * k, 2.6 * k
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_core_flash" .. sfx,
				"FLASH",
				"HardGlow",
				"low",
				0,
				90,
				1.3 * k ^ 0.75,
				{ CYAN, CYAN, CYAN }, -- fix8: pure cyan (stacked additive LIGHT clipped to cream)
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.14,
					alpha_keys = { { 0, 0.05 }, { 0.4, 0.3 }, { 1, 1 } }, -- fix13b: full strength from frame 1 (hit was ~70 ms late)
					neon = true,
				}
			),
			-- centre crystal: grows to full by ~150 ms, gone by ~230 (draft impact @50/@150)
			spike("hit_sparks" .. sfx, "CORE", "low", 0, 240, centre, { -3, 3 }, {
				colors = { CYAN, CYAN, CYAN },
				count = 1,
				lifetime = 0.24,
				att_offset = { 0, 0.9 * k, 0 },
				size_keys = { { 0, 0.7 * centre }, { 0.6, centre }, { 1, 0.5 * centre } },
				alpha_keys = { { 0, 0.15 }, { 0.65, 0.3 }, { 1, 1 } },
			}),
			-- four fanned crystals at random angles up to ~75 degrees, unequal sizes (no equal-armed star)
			spike("hit_fan" .. sfx, "CORE", "full", 20, 240, fan, { -78, 78 }, {
				texture = "FxTex_R01_IceShard2", -- gpt3: crossed ice shards = the hit star
				colors = { LIGHT, LIGHT, LIGHT },
				squash = 0,
				count = if k > 1.5 then 3 else 2,
				lifetime = 0.3,
				att_offset = { 0, 0.7 * k, 0 },
				size_keys = { { 0, 0.7 * fan }, { 0.55, fan }, { 1, 0.4 * fan } },
				alpha_keys = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
			}),
			em("hit_glow" .. sfx, "GLOW", "SoftGlow", "low", 0, 300, 3.4 * k, HALO, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 0.5, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			-- loose kite crystals thrown out and cooling (study shards: 30..330 ms, speed 6-12)
			em("hit_shards" .. sfx, "SPARKS", "Chip", "full", 30, 300, 1.0 * k, SHARD, "linearOut", "linearOut", {
				count = shards,
				lifetime = lifeS,
				speed_range = { 6, 12 },
				spread = 180,
				squash = 0.35,
				rot = { 0, 70 },
				rot_speed = { -240, 240 },
				accel = { 0, -9, 0 },
				drag = 2,
				att_offset = { 0, 0.6, 0 },
				neon = false,
			}),
			em(
				"hit_flare" .. sfx,
				"FLASH",
				"Flare",
				"full",
				0,
				120,
				2.2 * k,
				{ PALE, LIGHT, CYAN },
				"easeOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.12,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	}
end

R05.schema = 2
R05.id = "R05"
R05.name = "Haze"
R05.muzzleOffset = { 0, 2.05, 0 }
R05.moveBeats = { brittle = { 3 }, rime = { 4 }, patch = { 5 }, fog = { 6, 7 } }
R05.palette = { hot = PALE, mid = CYAN, cool = UNDER }

-- Slow mark lifetime: the server's SlowUntil remainder in seconds when the caller knows it, else the sheet's 2.5 s.
function R05.statusMs(slowSeconds: number?): number
	local s = if type(slowSeconds) == "number" and slowSeconds > 0 then slowSeconds else 2.5
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 10000)
end

-- Freeze shell length: the server's freeze seconds when known (FrozenUntil), else the sheet's 0.6 s.
function R05.freezeMs(freezeSeconds: number?): number
	local s = if type(freezeSeconds) == "number" and freezeSeconds > 0 then freezeSeconds else 0.6
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 2000)
end

R05.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_orbit", "RING", "RingDash", "low", 0, 2000, 4.45, HALO, "snap", "linearOut", {
				rate = 0.5, lifetime = 2, att_offset = { 0, -1.9, 0 }, orient = "VelocityPerpendicular", emit_dir = "Top",
				speed = 0.01, rot_speed = { 15, 15 }, alpha_keys = { { 0, 1 }, { 0.2, 0.65 }, { 0.8, 0.65 }, { 1, 1 } }, light_emission = 0.3,
				hold = true,
			}),
			em("idle_glow", "SMOKE-DUST", "W2ColdMist", "low", 0, 2000, 1.6, HALO, "easeOut", "linearOut", {
				rate = 1.5, lifetime = 1.6, speed = 0.4, spread = 45, emit_dir = "Top", att_offset = { 0, 2, 0 },
				alpha_keys = { { 0, 1 }, { 0.35, 0.48 }, { 0.75, 0.6 }, { 1, 1 } }, neon = false, hold = true,
			}),
			em("idle_motes", "SPARKS", "W2Snowflake", "full", 0, 2000, 0.45, GLINT, "snap", "linearOut", {
				rate = 0.9, lifetime = 1.2, speed = 0.8, spread = 55, emit_dir = "Top", att_offset = { 0, 2, 0 },
				rot_speed = { -40, 40 }, light_emission = 0.3, hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 200,
		layers = {
			-- cold glow collapses onto the die, flecks close in, a small crystal forms at the front
			em("fire_glow", "GLOW", "SoftGlow", "low", 0, 120, 2.8, HALO, "easeIn", "linearOut", {
				count = 1,
				lifetime = 0.12,
				size_start = 2.8,
				att_offset = { 0, 2.05, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_flecks", "SPARKS", "Sparkle4", "low", 40, 160, 0.9, GLINT, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.15,
				speed_range = { 3, 7 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 2.05, 0 },
				rot = { 0, 70 },
				neon = true,
			}),
			spike("fire_crystal", "CORE", "full", 20, 180, 2.2, { -5, 5 }, {
				count = 1,
				lifetime = 0.17,
				att_offset = { 0, 2.05, 0 },
				size_keys = { { 0, 0.4 }, { 0.5, 2.2 }, { 1, 1.4 } },
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
		},
	},
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_core", "CORE", "CrystalShard", "low", 0, 400, 1.3, BODY, "snap", "linearOut", {
				count = 1, lifetime = 0.4, speed = 0.05, orient = "VelocityParallel", emit_dir = "Front",
				locked_to_part = true, aim = true, light_emission = 0.3,
				alpha_keys = { { 0, 0.05 }, { 0.8, 0.12 }, { 1, 1 } },
			}),
			{
				id = "fl_trail", role = "TRAIL", kind = "trail", tier = "low", start_ms = 0, dur_ms = 400,
				lifetime = 0.15, curves = { size = "linearOut", alpha = "linearOut" }, colors = { LIGHT, CYAN },
				size_studs = { 0.42, 1, 1 }, count = 0,
			},
			em("fl_motes", "SMOKE-DUST", "W2ColdMist", "full", 0, 400, 0.75, HALO, "easeOut", "linearOut", {
				count = 1, rate = 8, lifetime = 0.25, speed = 0.7, emit_dir = "Back", spread = 20,
				alpha_keys = { { 0, 0.45 }, { 0.6, 0.65 }, { 1, 1 } }, neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 400, 1, 3, 0.5),
		heavy = hit("_heavy", 450, 1.4, 4, 0.55),
		boss = hit("_boss", 500, 1.9, 5, 0.6),
	},
	ability = {
		-- [1] freeze (every Nth hit, non-boss): ability[1] is what DiceWiring's "proc" call plays
		{
			name = "freeze",
			dur_ms = 650,
			layers = {
				em("freeze_tele", "FLASH", "HardGlow", "low", 0, 30, 2.4, { WHITE, PALE, LIGHT }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.08,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				-- the dome: a translucent ice disc (backOut pop), geodesic ribs over it, a flat rim at the base
				em(
					"freeze_shell",
					"CORE",
					"HardGlow",
					"low",
					30,
					600,
					2.6,
					{ LIGHT, CYAN, UNDER },
					"backOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.6,
						size_start = 1.7,
						att_offset = { 0, 1.2, 0 },
						squash = 0,
						size_keys = { { 0, 2.2 }, { 0.17, 3.2 }, { 0.75, 3.0 }, { 1, 2.0 } },
						alpha_keys = { { 0, 0.55 }, { 0.2, 0.42 }, { 0.8, 0.48 }, { 1, 1 } },
						neon = false,
					}
				),
				spike("freeze_ribs", "CORE", "full", 30, 600, 2.0, { -70, 70 }, {
					count = 3,
					lifetime = 0.55,
					att_offset = { 0, 1.2, 0 },
					size_keys = { { 0, 1.2 }, { 0.2, 2.0 }, { 0.8, 1.9 }, { 1, 1.1 } },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.6 }, { 1, 1 } },
				}),
				em("freeze_crystals", "SPARKS", "Chip", "full", 30, 340, 0.9, SHARD, "linearOut", "linearOut", {
					count = 4,
					lifetime = 0.6,
					speed_range = { 4, 9 },
					spread = 180,
					squash = 0.35,
					rot = { 0, 70 },
					rot_speed = { -200, 200 },
					accel = { 0, -8, 0 },
					drag = 3,
					att_offset = { 0, 1.2, 0 },
					neon = false,
				}),
				em("freeze_glow", "GLOW", "SoftGlow", "low", 30, 600, 2.8, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.6,
					size_start = 2.4,
					att_offset = { 0, 0.6, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"freeze_rim",
					"GLOW",
					"RingThick",
					"full",
					30,
					600,
					2.8,
					{ PALE, LIGHT, CYAN },
					"backOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.6,
						upright = true,
						orient = "VelocityPerpendicular",
						speed = 0.01,
						spread = 0,
						squash = 0.3,
						att_offset = { 0, 0.4, 0 },
						alpha_keys = { { 0, 0.45 }, { 0.7, 0.5 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
		-- [2] slow proc (hit that applied a slow): needs an h.Play(id, "ability", { abilityIndex = 2 }) call (see wiring needs)
		{
			name = "slow",
			dur_ms = 360,
			layers = {
				em("slow_flecks", "SPARKS", "Chip", "low", 0, 320, 0.7, SHARD, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.45,
					speed_range = { 2.5, 5 },
					spread = 35,
					emit_dir = "Top",
					accel = { 0, 1, 0 },
					squash = 0.35,
					rot = { 0, 70 },
					rot_speed = { -180, 180 },
					att_offset = { 0, 0.6, 0 },
					neon = false,
				}),
				em("slow_glow", "GLOW", "SoftGlow", "low", 0, 300, 2.6, HALO, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "brittle", dur_ms = 4000,
			layers = {
				em("brittle_crack", "CORE", "W2CrackVein", "low", 0, 4000, 3.5, BODY, "easeOut", "linearOut", {
					count = 1, rate = 0.5, lifetime = 2, size_start = 3, speed = 0.01, anchor = "enemy", att_offset = { 0, 0.85, 0 },
					locked_to_part = true, z_offset = 1.5,
					alpha_keys = { { 0, 0.35 }, { 0.12, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }, light_emission = 0.7,
				}),
			},
		},
		{
			name = "rime", dur_ms = 1000,
			layers = {
				G.plate("rime_crown", "PipSnowflake", "low", 0, 850, 3.7, BODY, 25, { anchor = "ground", light_emission = 0.3 }),
				G.burst("rime_ice", "CrystalShard", "low", 0, 0.8, 6, 4, 0.55, BODY, { emit_dir = "Top", spread = 75, neon = false }),
			},
		},
		{
			name = "patch", dur_ms = 1000, loop = true,
			layers = {
				em("patch_ring", "RING", "W2FrostRing", "low", 0, 1000, 12, HALO, "snap", "linearOut", {
					rate = 1, lifetime = 1, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
					alpha_keys = { { 0, 0.65 }, { 0.5, 0.48 }, { 1, 0.7 } }, light_emission = 0.3, hold = true,
				}),
				em("patch_mist", "SMOKE-DUST", "W2ColdMist", "low", 0, 1000, 5, HALO, "easeOut", "linearOut", {
					rate = 4, lifetime = 1.2, emit_dir = "Top", speed = 2, spread = 120,
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.45 }, { 1, 1 } }, neon = false, hold = true,
				}),
				em("patch_fog", "GLOW", "W2GroundFrost", "full", 0, 1000, 11, HALO, "snap", "linearOut", {
					rate = 0.5, lifetime = 2, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
					alpha_keys = { { 0, 1 }, { 0.2, 0.83 }, { 0.8, 0.83 }, { 1, 1 } }, neon = false, hold = true,
				}),
			},
		},
		{
			name = "fog", dur_ms = 800,
			layers = {
				G.plate("fog_cast", "W2FrostRing", "low", 0, 800, 8, BODY, 80, { att_offset = { 0, -1.9, 0 }, light_emission = 0.35 }),
				G.burst("fog_wisps", "W2ColdMist", "full", 0, 0.7, 5, 5, 2.2, HALO, { emit_dir = "Top", spread = 150, neon = false }),
			},
		},
		{
			name = "fog_victim", dur_ms = 1000, loop = true,
			layers = {
				em("fog_mark", "RING", "W2Snowflake", "low", 0, 1000, 2.8, BODY, "snap", "linearOut", {
					count = 1, rate = 1, lifetime = 1, anchor = "enemy", att_offset = { 0, 3, 0 },
					locked_to_part = true, orient = "FacingCameraWorldUp", rot_speed = { 35, 35 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.3 }, { 1, 0.6 } }, hold = true,
				}),
				em("fog_mist", "SMOKE-DUST", "W2ColdMist", "full", 0, 1000, 3.5, HALO, "easeOut", "linearOut", {
					rate = 2, lifetime = 1.2, speed = 0.4, emit_dir = "Top", anchor = "enemy",
					alpha_keys = { { 0, 1 }, { 0.3, 0.4 }, { 0.8, 0.6 }, { 1, 1 } }, neon = false, hold = true,
				}),
			},
		},
	},
	status = {
		-- Held slow, ~2.5 s: a floating six-arm snowflake (three Spike arms, chunky), glow, orbiting motes, base arc.
		start = {
			dur_ms = 2650,
			layers = {
				spike("snow_start", "CORE", "low", 150, 2500, 1.1, { -2, 2 }, {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 1.1,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				spike("snow_arm_b", "CORE", "full", 150, 2500, 1.1, { 58, 62 }, {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 1.1,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				spike("snow_arm_c", "CORE", "full", 150, 2500, 1.1, { 118, 122 }, {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 1.1,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				em(
					"snow_loop",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					2650,
					1.4,
					{ LIGHT, CYAN, UNDER },
					"outCubic",
					"linearOut",
					{
						count = 1,
						rate = 1.5,
						lifetime = 2,
						size_start = 1.0,
						att_offset = { 0, 2.2, 0 },
						alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
						neon = true,
					}
				),
				em("snow_motes", "SPARKS", "Sparkle4", "full", 150, 2500, 0.8, GLINT, "linearOut", "linearOut", {
					rate = 2,
					lifetime = 1.5,
					speed_range = { 0.5, 1.4 },
					spread = 180,
					att_offset = { 0, 2.0, 0 },
					rot = { 0, 70 },
					rot_speed = { -60, 60 },
					neon = true,
				}),
				{
					id = "snow_arc",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_RingThin",
					start_ms = 150,
					dur_ms = 2500,
					curves = { size = "outCubic", alpha = "snap" },
					alpha_keys = { { 0, 0.5 }, { 0.06, 0.5 }, { 0.9, 0.6 }, { 1, 1 } },
					colors = { CYAN },
					size_studs = { 4, 1, 4 },
					count = 0,
					anchor = "ground",
				},
			},
		},
		-- Extended slow (SlowUntil moved later after the 2.65 s start beat): the same flake, held; no re-pop, always >= 1 live.
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				spike("snow_loop_a", "CORE", "low", 0, 2000, 1.1, { -2, 2 }, {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 1.1,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				spike("snow_loop_b", "CORE", "full", 0, 2000, 1.0, { 58, 62 }, {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 1.0,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				spike("snow_loop_c", "CORE", "full", 0, 2000, 0.9, { 118, 122 }, {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 0.9,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				em("snow_loop_glow", "GLOW", "SoftGlow", "full", 0, 2000, 1.4, HALO, "outCubic", "linearOut", {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					size_start = 1.0,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				em("snow_loop_motes", "SPARKS", "Sparkle4", "full", 0, 2000, 0.8, GLINT, "linearOut", "linearOut", {
					count = 1,
					rate = 2,
					lifetime = 1.5,
					speed_range = { 0.5, 1.4 },
					spread = 180,
					att_offset = { 0, 2.0, 0 },
					rot = { 0, 70 },
					rot_speed = { -60, 60 },
					neon = true,
				}),
				{
					id = "snow_loop_arc",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_RingThin",
					start_ms = 0,
					dur_ms = 2000,
					curves = { size = "snap", alpha = "snap" },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.6 }, { 1, 0.55 } },
					colors = { CYAN },
					size_studs = { 4, 1, 4 },
					count = 0,
					anchor = "ground",
				},
			},
		},
		-- End of the slow (clock-based, not played by DiceWiring yet): the flake puffs out, the arc fades.
		stop = {
			dur_ms = 250,
			layers = {
				em("snow_end", "CORE", "SoftGlow", "low", 0, 240, 2.8, HALO, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 2.0,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				{
					id = "snow_arc_end",
					role = "DECAL",
					kind = "decal",
					tier = "full",
					texture = "FxTex_RingThin",
					start_ms = 0,
					dur_ms = 200,
					curves = { size = "linearOut", alpha = "snap" },
					alpha_keys = { { 0, 0.5 }, { 0.3, 0.6 }, { 1, 1 } },
					colors = { CYAN },
					size_studs = { 4, 1, 4 },
					count = 0,
					anchor = "ground",
				},
			},
		},
	},
	merge = {
		dur_ms = 500,
		layers = {
			em("mg_ring", "RING", "W2FrostRing", "low", 0, 350, 5.4, { PALE, LIGHT, CYAN }, "outCubic", "linearOut", {
				count = 1, lifetime = 0.35, size_start = 2,
				speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular", att_offset = { 0, -1.85, 0 },
				neon = true,
			}),
			em("mg_stars", "SPARKS", "Star4", "low", 0, 300, 1.6, GLINT, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.4,
				speed_range = { 6, 10 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				rot = { 0, 70 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
			em("mg_flare", "FLASH", "W2Snowflake", "full", 0, 200, 3.0, { LIGHT, LIGHT, CYAN }, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			-- rising spiral of motes, spinning (study mg_motes: 8, rotSpeed 120)
			em(
				"mg_motes",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				500,
				0.8,
				{ LIGHT, CYAN, UNDER },
				"linearOut",
				"linearOut",
				{
					count = 4,
					lifetime = 0.7,
					speed_range = { 1, 3 },
					spread = 60,
					emit_dir = "Top",
					att_offset = { 0, 1, 0 },
					rot = { 0, 70 },
					rot_speed = { 100, 140 },
					neon = true,
				}
			),
			em("mg_glow", "GLOW", "W2ColdMist", "full", 0, 300, 4.1, HALO, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 500,
		layers = {
			em("sm_core", "CORE", "HardGlow", "low", 0, 150, 2.0, BODY, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.15,
				size_start = 0.8,
				att_offset = { 0, 1, 0 },
				squash = 0,
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.35 }, { 1, 1 } },
				neon = false,
			}),
			em(
				"sm_spiral",
				"SPARKS",
				"Sparkle4",
				"low",
				150,
				300,
				0.9,
				{ LIGHT, PALE, CYAN },
				"linearOut",
				"linearOut",
				{
					count = 3,
					lifetime = 0.5,
					speed_range = { 1, 3 },
					spread = 60,
					emit_dir = "Top",
					att_offset = { 0, 1, 0 },
					rot = { 0, 70 },
					rot_speed = { 100, 160 },
					neon = true,
				}
			),
			em("sm_flare", "FLASH", "Flare", "full", 0, 150, 2.4, { PALE, LIGHT, CYAN }, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.15,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.3, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("sm_ring", "RING", "W1WindRing", "full", 0, 300, 5.4, HALO, "outCubic", "linearOut", {
				rot_speed = { 180, 180 }, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
				count = 1, lifetime = 0.3, att_offset = { 0, -1.85, 0 },
				neon = true,
			}),
		},
	},
}

return R05
