--!strict
-- R01 Frost (Rare), schema 2, EMITTER-FIRST (W-155/W-180): look only, the server owns every number. Source:
-- _work_vfx\dice\R01\study.json + emitter_build.md. Zero meshes: the crystal fan is Spike emitters, shards are Chip kites,
-- the snowflake is three Spike arms 60 degrees apart (chunky, floating above the enemy), the freeze dome is a translucent
-- HardGlow disc with Spike ribs and a RingThick rim, rings are RingThin/RingDash, tails are locked Streaks.
-- Rare cap: 4 layers per beat (same-role emitters are one layer), 6 emitters per effect, live <= 60.
-- Palette: pale ice, #7FEFFF light, #00D9FF cyan, deep blue under-glow; white only on flashes.
local R01 = {}

-- UNDER (deep blue) is not on the sheet: it now equals CYAN so ramps stay #7FEFFF/#00D9FF/#E6FDFF-family.
local WHITE, PALE, LIGHT, CYAN, UNDER = "#E6FDFF", "#BFF6FF", "#7FEFFF", "#00D9FF", "#00D9FF"
local BODY = { PALE, LIGHT, CYAN }
local HALO = { LIGHT, CYAN, UNDER }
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
				count = if k > 1.5 then 6 else 4,
				lifetime = 0.22,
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

R01.schema = 2
R01.id = "R01"
R01.name = "Frost"
R01.palette = { hot = PALE, mid = CYAN, cool = UNDER }

-- Slow mark lifetime: the server's SlowUntil remainder in seconds when the caller knows it, else the sheet's 2.5 s.
function R01.statusMs(slowSeconds: number?): number
	local s = if type(slowSeconds) == "number" and slowSeconds > 0 then slowSeconds else 2.5
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 10000)
end

-- Freeze shell length: the server's freeze seconds when known (FrozenUntil), else the sheet's 0.6 s.
function R01.freezeMs(freezeSeconds: number?): number
	local s = if type(freezeSeconds) == "number" and freezeSeconds > 0 then freezeSeconds else 0.6
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 2000)
end

R01.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2000, 2.2, HALO, "linearOut", "snap", {
				rate = 3,
				lifetime = 1.6,
				size_start = 2.2,
				flat = true,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_motes", "SPARKS", "Sparkle4", "low", 0, 2000, 0.9, GLINT, "linearOut", "linearOut", {
				rate = 3,
				lifetime = 1.4,
				speed_range = { 0.3, 0.9 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				rot = { 0, 70 },
				rot_speed = { -40, 40 },
				neon = true,
			}),
			-- the orbit, one turn per 4 s, flat around the die (study idle_motes orbit radius 2.8)
			em("idle_orbit", "RING", "RingDash", "full", 0, 2000, 5.6, { PALE, LIGHT, CYAN }, "snap", "linearOut", {
				rate = 1.5,
				lifetime = 1.6,
				size_start = 5.6,
				flat = true,
				att_offset = { 0, 0.5, 0 },
				rot = { 0, 70 },
				rot_speed = { 85, 95 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			spike("idle_crystal", "CORE", "full", 0, 2000, 1.8, { -4, 4 }, {
				rate = 2,
				lifetime = 1.6,
				size_start = 1.8,
				att_offset = { 0, 1.8, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.55 }, { 1, 1 } },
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
				att_offset = { 0, 1, 0 },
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
				att_offset = { 0, 1, 0 },
				rot = { 0, 70 },
				neon = true,
			}),
			spike("fire_crystal", "CORE", "full", 20, 180, 2.2, { -5, 5 }, {
				count = 1,
				lifetime = 0.17,
				att_offset = { 0, 1.2, 0 },
				size_keys = { { 0, 0.4 }, { 0.5, 2.2 }, { 1, 1.4 } },
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
		},
	},
	flight = {
		-- Round 3: Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales every layer: CORE anchors stay <= 1.44 (round glow + camera-facing kite); halo and trails ride role SPARKS. 2 layers.
		dur_ms = 300,
		layers = {
			em("fl_core", "CORE", "HardGlow", "low", 0, 300, 0.4, { LIGHT, LIGHT, CYAN }, "snap", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.15,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.5 }, { 0.7, 0.6 }, { 1, 1 } }, -- r12: faint dot, the shard is the head
				neon = false,
			}),
			-- the skewed crystal facet: a kite on the ball (draft flight: parallelogram, long axis along travel)
			-- gpt3: IceShard2 sprite (luma) replaces the kite: nose leads along travel, notched tail trails
			em(
				"fl_crystal",
				"SPARKS",
				"R01_IceShard2",
				"full",
				0,
				300,
				1.4, -- fix13d: readable facets (13c had 1.0)
				{ LIGHT, CYAN, CYAN },
				"easeOut",
				"linearOut",
				{
					count = 1,
					rate = 30,
					lifetime = 0.3,
					locked_to_part = true,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					speed = 1.5,
					spread = 0,
					squash = 0,
					rot = { 0, 0 },
					rot_speed = { 0, 0 },
					alpha_keys = { { 0, 0 }, { 0.9, 0 }, { 1, 1 } }, -- fix13b: crystal held opaque to the hit
					neon = true,
				}
			),
			em("fl_core_halo", "SPARKS", "SoftGlow", "full", 0, 300, 1.4, HALO, "snap", "linearOut", {
				rate = 40,
				lifetime = 0.15,
				locked_to_part = true,
				alpha_keys = { { 0, 0.93 }, { 0.5, 0.95 }, { 1, 1 } }, -- fix13c: fainter halo (it added the cream)
				neon = true,
			}),
			-- cyan tail, two strands (bright + faint): aimed streaks trailing the shot
			em("fl_trail", "SPARKS", "Streak", "low", 0, 300, 2.5, { LIGHT, CYAN, UNDER }, "snap", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.45,
				locked_to_part = true,
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 4,
				squash = -0.75,
				orient = "VelocityParallel",
				aim = true,
				att_offset = { 0, 0, 3.53 }, -- gpt3: behind the 2.8-stud shard; fix8: further back, no tip ahead of the head
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.85 }, { 1, 1 } }, -- r12: thinner so the crystal face shows
				neon = true,
			}),
			em("fl_trail2", "SPARKS", "Streak", "full", 0, 300, 1.8, { LIGHT, CYAN, UNDER }, "snap", "linearOut", {
				count = 1,
				rate = 24,
				lifetime = 0.3,
				locked_to_part = true,
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 12,
				squash = -0.8,
				orient = "VelocityParallel",
				aim = true,
				att_offset = { 0, 0.12, 2.61 }, -- gpt3: behind the shard; fix8: fully behind the head (no forward spikes)
				alpha_keys = { { 0, 0.8 }, { 0.5, 0.9 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"fl_sparks",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				300,
				0.5,
				{ LIGHT, CYAN, CYAN },
				"linearOut",
				"linearOut",
				{
					rate = 6,
					lifetime = 0.3,
					locked_to_part = true,
					emit_dir = "Back",
					speed_range = { 1, 3 },
					spread = 40,
					rot = { 0, 70 },
					alpha_keys = { { 0, 0.2 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", 340, 1, 6, 0.28),
		heavy = hit("_heavy", 400, 1.4, 8, 0.32),
		boss = hit("_boss", 450, 1.9, 10, 0.36),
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
					count = 5,
					lifetime = 0.55,
					att_offset = { 0, 1.2, 0 },
					size_keys = { { 0, 1.2 }, { 0.2, 2.0 }, { 0.8, 1.9 }, { 1, 1.1 } },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.6 }, { 1, 1 } },
				}),
				em("freeze_crystals", "SPARKS", "Chip", "full", 30, 340, 0.9, SHARD, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.4,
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
					count = 2,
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
					count = 4,
					lifetime = 0.32,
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
					count = 3,
					lifetime = 0.3,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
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
					rate = 4,
					lifetime = 0.9,
					size_start = 1.1,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				spike("snow_arm_b", "CORE", "full", 150, 2500, 1.1, { 58, 62 }, {
					count = 1,
					rate = 4,
					lifetime = 0.9,
					size_start = 1.1,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
				}),
				spike("snow_arm_c", "CORE", "full", 150, 2500, 1.1, { 118, 122 }, {
					count = 1,
					rate = 4,
					lifetime = 0.9,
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
						count = 3,
						rate = 3,
						lifetime = 1.0,
						size_start = 1.0,
						att_offset = { 0, 2.2, 0 },
						alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
						neon = true,
					}
				),
				em("snow_motes", "SPARKS", "Sparkle4", "full", 150, 2500, 0.8, GLINT, "linearOut", "linearOut", {
					rate = 5,
					lifetime = 0.6,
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
					rate = 4,
					lifetime = 0.9,
					size_start = 1.1,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
					rot_speed = { 40, 50 },
				}),
				spike("snow_loop_b", "CORE", "full", 0, 2000, 1.0, { 58, 62 }, {
					count = 1,
					rate = 4,
					lifetime = 0.9,
					size_start = 1.0,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
					rot_speed = { 40, 50 },
				}),
				spike("snow_loop_c", "CORE", "full", 0, 2000, 0.9, { 118, 122 }, {
					count = 1,
					rate = 4,
					lifetime = 0.9,
					size_start = 0.9,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.45 }, { 1, 1 } },
					rot_speed = { 40, 50 },
				}),
				em("snow_loop_glow", "GLOW", "SoftGlow", "full", 0, 2000, 1.4, HALO, "outCubic", "linearOut", {
					count = 1,
					rate = 3,
					lifetime = 1.2,
					size_start = 1.0,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				em("snow_loop_motes", "SPARKS", "Sparkle4", "full", 0, 2000, 0.8, GLINT, "linearOut", "linearOut", {
					count = 1,
					rate = 5,
					lifetime = 0.6,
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
				em("snow_end", "CORE", "SoftGlow", "full", 0, 240, 2.8, HALO, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.24,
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
			em("mg_ring", "RING", "RingThin", "low", 0, 350, 3.6, { PALE, LIGHT, CYAN }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("mg_stars", "SPARKS", "Star4", "low", 0, 300, 1.6, GLINT, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.3,
				speed_range = { 6, 10 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				rot = { 0, 70 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
			em("mg_flare", "FLASH", "Flare", "full", 0, 200, 3.0, { LIGHT, LIGHT, CYAN }, "easeOut", "linearOut", {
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
					count = 8,
					lifetime = 0.5,
					speed_range = { 1, 3 },
					spread = 60,
					emit_dir = "Top",
					att_offset = { 0, 1, 0 },
					rot = { 0, 70 },
					rot_speed = { 100, 140 },
					neon = true,
				}
			),
			em("mg_glow", "GLOW", "SoftGlow", "full", 0, 300, 3.0, HALO, "easeOut", "linearOut", {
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
				count = 2,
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
					count = 6,
					lifetime = 0.4,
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
			em("sm_ring", "RING", "RingThin", "full", 0, 300, 3.4, HALO, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.1, 0 },
				neon = true,
			}),
		},
	},
}

return R01
