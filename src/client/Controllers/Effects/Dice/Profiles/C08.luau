--!strict
-- C08 Anvil (Common), schema 2, EMITTER-FIRST (W-155/W-176; Overgrowth recipe). Look only: the server owns every number.
-- Source: _work_vfx\dice\C08\study.json + emitter_build.md. Zero meshes: the slab is a stone HardGlow bar (squash) with a
-- lighter top bar, the lifted/dropped anvil is the solid C08_AnvilMark silhouette over a dark bar, sparks are HardGlow chunks
-- (SparkLens almonds, sheet), flash is a small SoftGlow over a SoftGlow halo, dust is Smoke1. Common cap: 3 roles per beat (same-role
-- emitters = one layer, W-078), <= 6 emitters, live <= 30. White only on flashes; bodies ride stone -> orange -> dark.
-- Not expressible: the slab telegraph tint (the shot record carries no target kind) and the 360 deg tumble is a particle spin.
local C08 = {}

local FLASH, ORANGE, EMBER, DEEP = "#FFF1D6", "#FFB347", "#E8861A", "#5A3A30"
local TOP, STONE, SHADE = "#A9AEB8", "#6B7380", "#3A3F4A"
local SMOKE, SMOKE2, SMOKE3 = "#C9C9C4", "#9A9A98", "#5A5C62"
local SPARK = { "#FFE3B0", ORANGE, DEEP } -- hot lens -> orange -> dark burnt end
local LENS = { ORANGE, ORANGE, EMBER } -- chunky orange almonds: no pale start (they read as beige dots)
local BODY = { TOP, STONE, SHADE } -- stone bar / anvil
local HALO = { "#FFD9A0", ORANGE, EMBER }
local DUSTY = { SMOKE, SMOKE2, SMOKE3 }

-- Badge label from the server-reported multiplier; nil when it is not a bonus.
function C08.badgeText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	local s = ("%.2f"):format(mult):gsub("0+$", ""):gsub("%.$", "")
	return "x" .. s
end

local function layer(
	kind: string,
	id: string,
	role: string,
	tier: string,
	tex: string,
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
		kind = kind,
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
	return layer("emitter", id, role, tier, tex, at, dur, size, colors, sizeC, alphaC, o)
end

-- A stone bar: HardGlow squashed wide (CORE role); id/size/offset per use.
local function bar(
	id: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	o: { [string]: any }
)
	local l = em(id, "CORE", "HardGlow", tier, at, dur, size, colors, "snap", "linearOut", {
		squash = 0.5,
		neon = false,
		alpha_keys = { { 0, 0.15 }, { 0.8, 0.25 }, { 1, 1 } },
	})
	for k, v in o do
		l[k] = v
	end
	return l
end

-- One hit beat; k grows flash / halo / dust with the enemy (normal 1, heavy 1.45, boss 2.0). Counts are the study's:
-- boss sparks 20 exactly fills the Common live cap with flash 1 + halo 1 + dust 8.
local function hit(sfx: string, durMs: number, k: number, sparks: number, dust: number, speed: number)
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_flash" .. sfx,
				"FLASH",
				"SoftGlow",
				"low",
				0,
				100,
				3.0 * k,
				{ ORANGE, ORANGE, EMBER },
				"snap",
				"linearOut",
				{
					count = 2, -- sheet: burst 2, 0.1 s, 1.2 to 3.0 to 2.0 studs
					lifetime = 0.1,
					size_keys = { { 0, 1.2 * k }, { 0.4, 3.0 * k }, { 1, 2.0 * k } },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em("hit_sparks" .. sfx, "SPARKS", "C08_SparkLens", "low", 0, 400, 1.0, LENS, "linearOut", "linearOut", {
				count = sparks,
				lifetime = 0.4 + 0.02 * (k - 1),
				speed_range = { speed * 0.55, speed },
				spread = 180,
				accel = { 0, -20, 0 },
				orient = "VelocityParallel",
				size_keys = { { 0, 1.0 }, { 1, 0.3 } },
				neon = true,
			}),
			em(
				"hit_smoke_dust" .. sfx,
				"SMOKE-DUST",
				"Smoke1",
				"full",
				40,
				500,
				2.4 * k,
				DUSTY,
				"outCubic",
				"linearOut",
				{
					count = dust,
					lifetime = 0.5, -- sheet: grey skirt 2.4 / 3.6 / 4.8 studs wide, 0.6 s
					speed_range = { 1, 4 },
					spread = 180,
					size_keys = { { 0, 0.8 * k }, { 0.5, 1.8 * k }, { 1, 2.4 * k } },
					alpha_keys = { { 0, 0.5 }, { 0.6, 0.7 }, { 1, 1 } },
					neon = false,
				}
			),
		},
	}
end

C08.schema = 2
C08.id = "C08"
C08.name = "Anvil"
C08.palette = { hot = FLASH, mid = ORANGE, cool = STONE }
C08.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2400, 0.7, HALO, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 0.5 } },
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_embers", "SPARKS", "Ember", "full", 0, 2400, 0.9, SPARK, "linearOut", "linearOut", {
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
		-- Wind-up: the anvil rises 1.6 studs over 500 ms and holds; embers rise with it; a dust kick at 500 ms.
		dur_ms = 720,
		layers = {
			bar("fire_slab", "low", 0, 600, 3.2, BODY, { -- the stone slab (sheet), not the anvil glyph
				count = 1,
				lifetime = 0.6,
				speed = 2.6,
				spread = 0,
				emit_dir = "Top",
				att_offset = { 0, 1.2, 0 },
			}),
			bar(
				"fire_slab_bar",
				"full",
				0,
				600,
				3.6,
				{ SHADE, SHADE, SHADE },
				{ -- dark under-bar behind the anvil: depth
					count = 1,
					lifetime = 0.6,
					speed = 2.6,
					spread = 0,
					emit_dir = "Top",
					att_offset = { 0, 0.8, 0 },
				}
			),
			em("fire_rise", "SPARKS", "HardGlow", "low", 0, 500, 0.5, SPARK, "linearOut", "linearOut", {
				rate = 20,
				lifetime = 0.3,
				speed_range = { 5, 8 },
				spread = 14,
				emit_dir = "Top",
				att_offset = { 0, 0.8, 0 },
				size_keys = { { 0, 0.5 }, { 1, 0 } },
				neon = true,
			}),
			em("fire_smoke_dust", "SMOKE-DUST", "Smoke1", "full", 500, 200, 0.8, DUSTY, "outExpo", "linearOut", {
				count = 4,
				lifetime = 0.3,
				size_start = 0.4,
				speed_range = { 0.8, 2.5 },
				spread = 180,
				att_offset = { 0, 0.4, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = false,
			}),
		},
	},
	flight = {
		-- The slam bar: stone bar with a lit top, tumbling, orange comet tail and glow; all ride the part (locked).
		dur_ms = 150,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			-- hard-rectangle slab (R05_LinkBar on a square quad draws ~1.7:1) tumbling; anchor = lit top at 1.44, big stone body on SPARKS
			em(
				"flight_slab",
				"SPARKS",
				"R05_LinkBar",
				"low",
				0,
				150,
				1.7,
				{ STONE, STONE, STONE },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 30,
					lifetime = 0.12,
					locked_to_part = true,
					squash = 0.4,
					rot = { 0, 20 },
					rot_speed = { 420, 600 },
					neon = false,
					alpha_keys = { { 0, 0.1 }, { 0.8, 0.15 }, { 1, 0.3 } },
				}
			),
			em(
				"flight_slab_top",
				"CORE",
				"R05_LinkBar",
				"full",
				0,
				150,
				0.8,
				{ TOP, TOP, STONE },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 30,
					lifetime = 0.12,
					locked_to_part = true,
					att_offset = { 0, 0.2, 0 },
					squash = 0.4,
					rot = { 0, 20 },
					rot_speed = { 420, 600 },
					neon = false,
					alpha_keys = { { 0, 0.05 }, { 0.8, 0.1 }, { 1, 0.3 } },
				}
			),
			-- wide orange ribbon (sheet width 0.9), behind only
			em("flight_trail", "SPARKS", "Streak", "low", 0, 150, 4.2, { ORANGE, EMBER, DEEP }, "snap", "linearOut", {
				count = 1,
				rate = 50,
				lifetime = 0.2,
				locked_to_part = true,
				att_offset = { 0, 0, 2.3 },
				speed_range = { 1.5, 3 },
				spread = 3,
				squash = -0.2,
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Back",
				alpha_keys = { { 0, 0.25 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"flight_glow",
				"SPARKS",
				"RingThin",
				"full",
				0,
				150,
				3.0,
				{ ORANGE, ORANGE, EMBER },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 40,
					lifetime = 0.15,
					locked_to_part = true,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 0.35 } },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", 640, 1, 10, 4, 14),
		heavy = hit("_heavy", 640, 1.45, 16, 6, 16),
		boss = hit("_boss", 640, 2.0, 20, 8, 15),
	},
	ability = {
		{
			-- fire telegraph for a Brute/Boss target (client knows the kind at launch): played IN ADDITION to beats.fire; the slab tints orange
			name = "fire_special",
			dur_ms = 720,
			layers = {
				bar("fs_slab_tint", "low", 0, 720, 3.3, { ORANGE, ORANGE, EMBER }, {
					count = 1,
					lifetime = 0.72,
					speed = 2.6,
					spread = 0,
					emit_dir = "Top",
					att_offset = { 0, 1.2, 0 },
				}),
				em("fs_halo", "GLOW", "SoftGlow", "full", 400, 320, 4.5, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					att_offset = { 0, 1.2, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("fs_embers", "SPARKS", "Ember", "full", 0, 600, 0.9, SPARK, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.5,
					speed_range = { 1, 3 },
					spread = 30,
					emit_dir = "Top",
					att_offset = { 0, 1, 0 },
					neon = true,
				}),
			},
		},
	},
	status = {
		-- Brute/Boss mark: the "xN" badge (text from ctx.badgeText) + a full-tier orange glow and a rising anvil glyph at the hit.
		start = {
			dur_ms = 2520,
			layers = {
				layer(
					"badge",
					"status_badge",
					"BADGE",
					"low",
					"BadgePlate",
					0,
					2520, -- sheet: pop 720, bob, fade 2220-2520
					1.1,
					{ ORANGE, EMBER },
					"backOut",
					"snap",
					{
						anchor = "enemy", -- the "xN" text comes from ctx.badgeText (C08.badgeText(rec.Vs))
					}
				),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 400, 2.4, HALO, "outCubic", "linearOut", {
					count = 3,
					lifetime = 0.4,
					size_start = 1.2,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"status_mark",
					"CORE",
					"C08_AnvilMark",
					"full",
					0,
					1400,
					0.9,
					{ ORANGE, ORANGE, EMBER },
					"snap",
					"linearOut",
					{
						count = 1,
						lifetime = 1.3,
						speed = 0.3,
						spread = 0,
						emit_dir = "Top",
						att_offset = { 0, 2.0, 0 },
						alpha_keys = { { 0, 0.5 }, { 0.8, 0.55 }, { 1, 1 } },
						neon = false, -- additive neon blew the tint out to cream-white
					}
				),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "RingThick", "low", 0, 300, 4.5, DUSTY, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.6,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"merge_stars",
				"SPARKS",
				"Star4",
				"low",
				0,
				300,
				1.8,
				{ FLASH, ORANGE, EMBER },
				"linearOut",
				"linearOut",
				{
					count = 6,
					lifetime = 0.3,
					speed_range = { 6, 10 },
					spread = 180,
					rot = { 0, 70 },
					rot_speed = { -250, 250 },
					size_keys = { { 0, 1.8 }, { 0.5, 1.1 }, { 1, 0.3 } }, -- unequal: the draft stars vary 2-3x
					neon = true,
				}
			),
		},
	},
	summon = {
		-- The anvil drops 3 studs in 250 ms and lands: dust and a spark fan at 250 ms.
		dur_ms = 400,
		layers = {
			bar("summon_slab", "low", 0, 250, 3.2, BODY, {
				count = 1,
				lifetime = 0.25,
				speed = 12,
				spread = 0,
				emit_dir = "Bottom",
				att_offset = { 0, 4.2, 0 },
			}),
			bar("summon_slab_bar", "full", 0, 250, 3.6, { SHADE, SHADE, SHADE }, {
				count = 1,
				lifetime = 0.25,
				speed = 12,
				spread = 0,
				emit_dir = "Bottom",
				att_offset = { 0, 3.8, 0 },
			}),
			em("summon_smoke_dust", "SMOKE-DUST", "Smoke1", "full", 250, 150, 1, DUSTY, "outCubic", "linearOut", {
				count = 4,
				lifetime = 0.3,
				size_start = 0.5,
				speed_range = { 1, 3 },
				spread = 180,
				att_offset = { 0, 0.5, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = false,
			}),
			em("summon_sparks", "SPARKS", "HardGlow", "low", 250, 150, 0.55, SPARK, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.25,
				speed_range = { 5, 9 },
				spread = 180,
				att_offset = { 0, 0.6, 0 },
				size_keys = { { 0, 0.55 }, { 1, 0.15 } },
				neon = true,
			}),
		},
	},
}

return C08
