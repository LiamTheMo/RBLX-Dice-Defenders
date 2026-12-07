--!strict
-- C02 Needle, schema 2 (look only; the server owns every number). Source: _work_vfx\dice\C02\study.json (W-029/W-078/W-125).
-- EMITTER-FIRST rebuild (W-155): zero meshes, no clip. The die's three slanted scratch blades (draft, ~40 degrees) are three
-- Spike emitters (one layer, W-078) on separate att_offset lanes, spaced wider than blade width so they stay 3 blades;
-- darts = small Spike bursts, orb = HardGlow + SoftGlow riding the projectile, trail = one Streak ribbon.
-- Common cap: 3 roles per beat, <= 6 emitters, live <= 30. Not expressible: "+N" proc text on the badge (static text only).
local C02 = {}

-- "+N" from the server's flat proc damage (Config\Dice procFlat x class multiplier); nil without a value.
function C02.procText(flat: number?): string?
	if flat == nil or flat <= 0 then
		return nil
	end
	return ("+%d"):format(math.floor(flat + 0.5))
end

local HI, BASE, SHADOW, SMOKE, DARK, WHITE = "#F7F8FC", "#C9CED6", "#58779E", "#A3A7AD", "#3C5473", "#F3F8FF"

local function curves(size: string, alpha: string)
	return { size = size, alpha = alpha }
end

-- One emitter layer. o = extra fields (count, rate, lifetime, speed, spread, squash, rot, orient, neon, ...).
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
		curves = curves(sizeC, alphaC),
		colors = colors,
		size_studs = { size, size, size },
		count = 0,
	}
	for k, v in o do
		l[k] = v
	end
	return l
end

local LB, MB = "#A8BEE0", "#8FA5C8" -- light / mid steel blue so darts, strands and blades read blue
local BLADE = { HI, MB, SHADOW } -- pale lance edge fading into the steel shadow
local DUSTY = { SMOKE, BASE, DARK } -- light over a dark underlayer
local SLANT = -50 -- roll about Z: blades ~40 degrees off horizontal (draft B, W-078)
local PX, PY = -0.643, 0.766 -- unit vector across the blades (perpendicular to the slant)

-- One scratch blade: a pointed Spike streak slashing along the slant, offset across it by `s` studs.
local function blade(
	id: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	s: number,
	life: number,
	speed: number,
	over: { [string]: any }?
)
	local l = em(id, "CORE", "Spike", tier, at, dur, size, BLADE, "outCubic", "linearOut", {
		count = 1,
		lifetime = life,
		speed = speed,
		spread = 0,
		squash = -0.4,
		rot = { 0, 0 },
		orient = "VelocityParallel",
		att_angles = { 0, 0, SLANT },
		att_offset = { PX * s, 1 + PY * s, 0 },
		size_keys = { { 0, size * 0.9 }, { 0.4, size * 1.6 }, { 1, size * 0.7 } },
		alpha_keys = { { 0, 0 }, { 0.6, 0.05 }, { 1, 1 } },
		neon = true,
	})
	for k, v in over or {} do
		l[k] = v
	end
	return l
end

-- Three parallel blades; the third is shorter and offset (draft B +100 ms), staggered 0 / 15 / 30 ms. Only the first is "low".
local function blades(
	pre: string,
	sfx: string,
	at: number,
	dur: number,
	k: number,
	life: number,
	over: { [string]: any }?
)
	return {
		blade(pre .. sfx, "low", at, dur, 1.4 * k, 0, life, 3, over),
		blade(pre .. "2" .. sfx, "full", at + 15, dur, 1.2 * k, 1.0 * k, life, 2.6, over),
		blade(pre .. "3" .. sfx, "full", at + 30, dur, 0.9 * k, -1.0 * k, life, 3.4, over),
	}
end

local function cat(...: { any }): { any }
	local out = {}
	for _, list in { ... } do
		for _, v in list do
			table.insert(out, v)
		end
	end
	return out
end

-- Impact: starburst flash + steel glow, three scratch blades, outward dart burst. One call per size class.
local function hit(sfx: string, durMs: number, k: number, darts: number, dartSpeed: { number }, life: number)
	local flash = {
		em("hit_flash" .. sfx, "FLASH", "Star8", "low", 0, 100, 2.4 * k, { HI, HI }, "outCubic", "decay", {
			count = 1,
			lifetime = 0.1,
			rot = { 11, 37 },
			size_keys = { { 0, 1.2 * k }, { 1, 3.2 * k } },
			alpha_keys = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
			neon = true,
		}),
		em(
			"hit_glow" .. sfx,
			"FLASH",
			"SoftGlow",
			"full",
			0,
			80,
			2.4 * k,
			{ BASE, SHADOW, SHADOW }, -- r13b: lighter, smaller under-glow (read as a dim blue disc)
			"easeOut",
			"linearOut",
			{
				count = 1,
				lifetime = 0.08,
				alpha_keys = { { 0, 0.8 }, { 0.5, 0.9 }, { 1, 1 } },
				neon = true,
			}
		),
	}
	local sparks = em(
		"hit_sparks" .. sfx,
		"SPARKS",
		"C02_Dart",
		"low",
		0,
		200,
		2.6 * math.sqrt(k),
		{ HI, LB, LB },
		"snap",
		"linearOut",
		{
			count = darts,
			lifetime = 0.2, -- sheet: 6 shards, 0-200 ms, same for all enemy types
			speed_range = dartSpeed,
			spread = 180,
			squash = 0,
			rot = { 0, 360 },
			orient = "VelocityParallel",
			neon = true,
		}
	)
	return {
		dur_ms = durMs,
		layers = cat(flash, {
			-- gpt2: FxTex_C02_Scratches2 is the three slanted blades in one sprite (replaces hit_scratch2/3)
			em(
				"hit_scratch" .. sfx,
				"CORE",
				"C02_Scratches2",
				"low",
				0,
				180,
				1.6 * k,
				BLADE,
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = life,
					speed = 0.01,
					spread = 0,
					rot = { 0, 0 },
					size_keys = { { 0, 2.0 * k }, { 0.4, 3.2 * k }, { 1, 2.6 * k } },
					alpha_keys = { { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } },
					neon = true,
				}
			),
		}, { sparks }),
	}
end

C02.schema = 2
C02.id = "C02"
C02.name = "Needle"
C02.palette = { hot = HI, mid = BASE, cool = SHADOW }
C02.beats = {
	idle = {
		dur_ms = 1800,
		loop = true,
		layers = {
			-- breathing rim: a flat steel ring on the top face (R4), soft glow behind, rare glints
			em("idle_rim", "GLOW", "RingThin", "low", 0, 1800, 2.4, { HI, SHADOW, SHADOW }, "easeOut", "snap", {
				rate = 3,
				lifetime = 2,
				rot = { 11, 37 },
				size_start = 1.8,
				orient = "VelocityPerpendicular",
				speed = 0.01,
				spread = 0,
				alpha_keys = { { 0, 0.85 }, { 0.5, 0.7 }, { 1, 0.9 } },
				neon = true,
			}),
			em("idle_glow", "GLOW", "SoftGlow", "full", 0, 1800, 3.0, { BASE, SHADOW, SHADOW }, "easeOut", "snap", {
				rate = 4,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 1 }, { 0.4, 0.5 }, { 1, 1 } },
				neon = false,
			}),
			em("idle_glints", "SPARKS", "Sparkle4", "low", 0, 1800, 0.35, { HI, BASE, SHADOW }, "pulse", "pulse", {
				rate = 3,
				lifetime = 0.5,
				speed = 0.4,
				spread = 90,
				rot = { 12, 70 },
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 200,
		layers = cat(
			{
				em(
					"fire_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					160,
					2.0,
					{ BASE, SHADOW, SHADOW },
					"easeOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.14,
						alpha_keys = { { 0, 0.8 }, { 0.5, 0.85 }, { 1, 1 } },
						neon = true,
					}
				),
			},
			blades("fire_scratch", "", 0, 160, 1.3, 0.17, { alpha_keys = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } } }),
			{
				em("fire_sparks", "SPARKS", "Star4", "low", 0, 140, 0.8, { WHITE, HI, LB }, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.12,
					speed = 4,
					spread = 90,
					rot = { 11, 37 },
					neon = true,
				}),
			}
		),
	},
	flight = {
		dur_ms = 400,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			em("flight_core", "CORE", "HardGlow", "low", 0, 400, 1.3, { HI, LB, SHADOW }, "snap", "linearOut", {
				count = 1,
				rate = 30,
				lifetime = 0.1,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"flight_halo",
				"SPARKS",
				"SoftGlow",
				"full",
				0,
				400,
				3.0,
				{ SHADOW, SHADOW, SHADOW },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 30,
					lifetime = 0.12,
					locked_to_part = true,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}
			),
			-- thin ribbon behind the head, starts at 25% of the flight (start_ms 100)
			em(
				"flight_trail",
				"SPARKS",
				"StreakClean",
				"low",
				100,
				300,
				3.0,
				{ MB, SHADOW, SHADOW },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 40,
					lifetime = 0.25,
					speed_range = { 0.2, 0.5 },
					spread = 3,
					squash = -0.5,
					locked_to_part = true,
					att_offset = { 0, 0, 3.68 },
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					alpha_keys = { { 0, 0.2 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"flight_sparks",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				400,
				0.5,
				{ HI, BASE, SHADOW },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 12,
					lifetime = 0.2,
					locked_to_part = true,
					emit_dir = "Back",
					speed_range = { 1, 3 },
					spread = 30,
					rot = { 12, 70 },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", 400, 1, 6, { 5, 8 }, 0.18),
		heavy = hit("_heavy", 450, 1.4, 6, { 3, 5 }, 0.18),
		boss = hit("_boss", 500, 1.9, 6, { 3, 5 }, 0.18),
	},
	ability = {
		{
			-- 6th hit (server Boosted): four separate slashes, each offset from the middle with its own roll (no plus, no pinwheel)
			name = "boosted",
			dur_ms = 400,
			layers = {
				em("proc_slash", "CORE", "Spike", "low", 0, 260, 3.6, BLADE, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.22,
					speed = 3,
					spread = 0,
					squash = 0,
					rot = { 0, 0 },
					orient = "VelocityParallel",
					att_angles = { 0, 0, -48 },
					att_offset = { 0.9, 1.7, 0 },
					size_keys = { { 0, 1.4 }, { 0.5, 3.6 }, { 1, 1.8 } },
					alpha_keys = { { 0, 0 }, { 0.6, 0.05 }, { 1, 1 } },
					neon = true,
				}),
				em("proc_slash2", "CORE", "Spike", "full", 15, 260, 2.7, BLADE, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.2,
					speed = 3,
					spread = 0,
					squash = 0,
					rot = { 0, 0 },
					orient = "VelocityParallel",
					att_angles = { 0, 0, 37 },
					att_offset = { -1.0, 1.2, 0 },
					size_keys = { { 0, 1.1 }, { 0.5, 2.7 }, { 1, 1.4 } },
					alpha_keys = { { 0, 0 }, { 0.6, 0.05 }, { 1, 1 } },
					neon = true,
				}),
				em("proc_slash3", "CORE", "Spike", "full", 30, 260, 2.2, BLADE, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.2,
					speed = 3,
					spread = 0,
					squash = 0,
					rot = { 0, 0 },
					orient = "VelocityParallel",
					att_angles = { 0, 0, -67 },
					att_offset = { -0.8, 2.4, 0 },
					size_keys = { { 0, 0.9 }, { 0.5, 2.2 }, { 1, 1.2 } },
					alpha_keys = { { 0, 0 }, { 0.6, 0.05 }, { 1, 1 } },
					neon = true,
				}),
				em("proc_slash4", "CORE", "Spike", "full", 45, 260, 1.6, BLADE, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.18,
					speed = 3,
					spread = 0,
					squash = 0,
					rot = { 0, 0 },
					orient = "VelocityParallel",
					att_angles = { 0, 0, 24 },
					att_offset = { 0.9, 0.6, 0 },
					size_keys = { { 0, 0.7 }, { 0.5, 1.6 }, { 1, 0.9 } },
					alpha_keys = { { 0, 0 }, { 0.6, 0.05 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"proc_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					300,
					4.2,
					{ BASE, SHADOW, SHADOW },
					"easeOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.26,
						alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
						neon = true,
					}
				),
				-- plate pop at 80 ms (no number: badge text is static, see emitter_build.md)
				{
					id = "proc_badge",
					role = "BADGE",
					kind = "text",
					tier = "full",
					start_ms = 60,
					dur_ms = 340,
					curves = curves("backOut", "snap"),
					colors = { HI, SHADOW },
					size_studs = { 2.4, 1.0, 2.4 },
					text = "+75", -- fallback only; the text layer reads ctx.badgeText first
					count = 0,
					anchor = "enemy",
				},
			},
		},
		{
			-- fire telegraph of the 6th attack (server rec.Boosted at launch): played IN ADDITION to beats.fire; the scratches flicker twice
			name = "fire_special",
			dur_ms = 260,
			layers = cat(
				blades("fs_scratch", "", 0, 120, 1.9, 0.12, { squash = 0 }),
				{ blade("fs2_scratch", "full", 100, 120, 2.66, 0, 0.12, 3, { squash = 0 }) },
				{
					em("fs_flash", "FLASH", "Star8", "low", 0, 100, 1.6, { HI, HI }, "outCubic", "decay", {
						count = 1,
						lifetime = 0.09,
						rot = { 11, 37 },
						size_keys = { { 0, 0.8 }, { 1, 1.6 } },
						alpha_keys = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
						neon = true,
					}),
				}
			),
		},
	},
	status = {
		-- Scratch marks left on the enemy (no server status): a steel crack mark that fades in, plus a few glints.
		start = {
			dur_ms = 550,
			layers = {
				{
					id = "status_scratch_mark",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_C02_Scratches2",
					start_ms = 0,
					dur_ms = 550,
					curves = curves("outCubic", "snap"),
					alpha_keys = { { 0, 0.4 }, { 0.4, 0 }, { 1, 0.3 } },
					colors = { SHADOW },
					size_studs = { 4, 1, 4 }, -- gpt2: Scratches2 sprite fills its square
					count = 0,
					anchor = "ground",
				},
				em(
					"status_glints",
					"SPARKS",
					"C02_Dart",
					"full",
					0,
					500,
					0.9,
					{ LB, LB, SHADOW },
					"linearOut",
					"linearOut",
					{
						count = 4,
						lifetime = 0.45,
						speed = 1.2,
						spread = 90,
						rot = { 12, 70 },
						alpha_keys = { { 0, 0.1 }, { 1, 1 } },
						att_offset = { 0, 0.9, 0 },
						neon = true,
					}
				),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "RingThick", "low", 0, 300, 4, { HI, SMOKE, BASE }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.8, 0 },
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"merge_ripple",
				"RING",
				"Ripple",
				"full",
				0,
				250,
				2.6,
				{ BASE, SHADOW, SHADOW },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.25,
					att_offset = { 0, 1.4, 0 },
					neon = true,
				}
			),
			em(
				"merge_sparks",
				"SPARKS",
				"Star4",
				"low",
				0,
				350,
				0.45,
				{ HI, BASE, SHADOW },
				"linearOut",
				"linearOut",
				{
					count = 6,
					lifetime = 0.3,
					speed = 6,
					spread = 180,
					rot = { 11, 70 },
					neon = true,
				}
			),
			em(
				"merge_glow",
				"GLOW",
				"SoftGlow",
				"full",
				0,
				300,
				2.2,
				{ BASE, SHADOW, SHADOW },
				"easeOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.25,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.75 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	summon = {
		dur_ms = 300,
		layers = cat({
			em(
				"summon_smoke_dust",
				"SMOKE-DUST",
				"Smoke1",
				"low",
				0,
				300,
				0.5,
				{ LB, MB, SHADOW },
				"outExpo",
				"linearOut",
				{
					count = 2,
					lifetime = 0.35,
					speed = 0.8,
					spread = 80,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.7 }, { 1, 1 } },
					neon = false,
				}
			),
		}, {
			-- scratches hug the ground (low att_offset), no rings
			blade(
				"summon_scratch",
				"low",
				0,
				200,
				1.6,
				0,
				0.14,
				1.6,
				{ att_offset = { 0, 0.4, 0 }, att_angles = { 0, 0, -75 } }
			),
			blade(
				"summon_scratch2",
				"full",
				15,
				200,
				1.3,
				0,
				0.14,
				1.5,
				{ att_offset = { 0, 0.4, 0 }, att_angles = { 0, 0, -50 } }
			),
			blade(
				"summon_scratch3",
				"full",
				30,
				200,
				1.0,
				0,
				0.14,
				1.6,
				{ att_offset = { 0, 0.4, 0 }, att_angles = { 0, 0, -25 } }
			),
		}),
	},
}

return C02
