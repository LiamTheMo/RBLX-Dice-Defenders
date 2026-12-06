--!strict
-- C03 Hammer, schema 2, EMITTER-FIRST (W-155/W-170; Overgrowth recipe). Look only: the server owns every number.
-- Source: _work_vfx\dice\C03\study.json + RECIPES.md. One small accent mesh per beat at most (Fx_C03_Hammer, the solid
-- hammer head in the draft: hit slam, proc slam, summon drop); everything else is particles: soft glows, Streak leaf
-- shards, HardGlow rock chunks, Ember motes, Dust, Shockwave/RingDash rings, a Crack decal. Common cap: 3 roles per beat
-- (same-role emitters = one layer, W-078), <= 6 emitters, live <= 30. No Chip hero shapes, no white colour stops (white
-- only on flash and glints). The note forbids a ring on hits, so the shock mark is the status Crack decal.
-- Not expressible: a per-emitter speed range on aimed lanes; the spike fan is two emitters (att_angles pitch +-20).
local C03 = {}

local HI, MID, BASE, DEEP, WHITE = "#FFC34D", "#F57C00", "#B8734A", "#7A4A2A", "#FFF3D9"
local SPIKE = { HI, HI, HI } -- flight spikes stay gold (RAMP ends copper = salmon)
local RAMP = { HI, MID, BASE } -- gold -> orange -> copper body
local EMBER = { MID, BASE, DEEP } -- chunks / dark under-layer
local GLINT = { WHITE, HI, MID }
local DUSTY = { BASE, "#8A5634", DEEP } -- dust: copper light over dark

-- "+N%" from the server's per-hit multiplier (Config\Dice vsKind); nil when the hit had no bonus.
function C03.bonusText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	return ("+%d%%"):format(math.floor((mult - 1) * 100 + 0.5))
end

-- One layer. o = extra fields (count, rate, lifetime, speed, spread, squash, rot, rot_speed, orient, neon, ...).
local function layer(
	kind: string,
	id: string,
	role: string,
	tier: string,
	tex: string?,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: { [string]: any }?
)
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = kind,
		tier = tier,
		texture = if tex then "FxTex_" .. tex else nil,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = { size, size, size },
		count = 0,
	}
	for k, v in o or {} do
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

-- The one accent mesh: the hammer head (longest side = size studs).
local function hammer(
	id: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	color: string,
	alphaC: string,
	over: { [string]: any }?
)
	return layer(
		"mesh",
		id,
		"CORE",
		tier,
		nil,
		at,
		dur,
		size,
		{ color },
		"backOut",
		alphaC,
		{ mesh = "Fx_C03_Hammer", roll = -30, neon = if over then over.neon else nil }
	)
end

local CHUNK_SQUASH = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 0.15 } }

-- Impact: starburst flash + glow, hammer-head slam accent, gold Streak leaf shards + rock chunks + embers.
local function hit(
	sfx: string,
	durMs: number,
	k: number,
	coreMs: number,
	shards: number,
	chunks: number,
	embers: number,
	speed: number
)
	return {
		dur_ms = durMs,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "Star8", "low", 0, 40, 2 * k, { HI, WHITE, HI }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.05,
				size_start = 1.2 * k,
				rot = { 0, 22 }, -- never axis-aligned
				neon = true,
			}),
			hammer("hit_core" .. sfx, "low", 0, coreMs, 1.2 * k, MID, "linearOut", { neon = false }), -- sheet: amber hammer 1.2 studs, 0-120 ms
			em("hit_sparks" .. sfx, "SPARKS", "Streak", "low", 0, 280, 3.6 * k, { HI, HI, HI }, "snap", "linearOut", {
				count = shards,
				lifetime = 0.3,
				speed_range = { speed * 0.8, speed * 1.3 },
				spread = 180,
				squash = 0.4,
				rot = { 0, 360 },
				orient = "VelocityParallel",
				size_keys = { { 0, 3.6 * k }, { 1, 1 * k } },
				neon = false,
			}),
			em("hit_chunk" .. sfx, "SPARKS", "HardGlow", "full", 0, 300, 1.2 * k, EMBER, "snap", "linearOut", {
				count = chunks,
				lifetime = 0.28,
				speed_range = { speed * 0.3, speed * 0.7 },
				spread = 180,
				squash_keys = CHUNK_SQUASH,
				size_keys = { { 0, 1.2 * k }, { 1, 0.3 * k } },
				rot = { 0, 360 },
				accel = { 0, -12, 0 },
				drag = 2,
				neon = false,
			}),
			em("hit_embers" .. sfx, "SPARKS", "Ember", "full", 40, 360, 1.2, RAMP, "linearOut", "linearOut", {
				count = embers,
				lifetime = 0.4,
				speed_range = { 1, 3.5 },
				spread = 180,
				accel = { 0, 3, 0 },
				rot = { 0, 360 },
				neon = true,
			}),
		},
	}
end

C03.schema = 2
C03.id = "C03"
C03.name = "Hammer"
C03.palette = { hot = HI, mid = MID, cool = BASE }
C03.beats = {
	idle = {
		-- Emblem glow on the die top (pulsing), gold motes. Non-empty at t=0 (size_start >= 1, alpha floor).
		dur_ms = 1818,
		loop = true,
		layers = {
			em("idle_emblem_glow", "GLOW", "SoftGlow", "low", 0, 1818, 2.8, { HI, MID, BASE }, "easeOut", "snap", {
				rate = 4,
				lifetime = 1.6,
				size_start = 1.8,
				squash = 0.6,
				orient = "VelocityPerpendicular", -- flat on the die top (R4), not a vertical oval
				upright = true,
				speed = 0.01,
				spread = 0,
				alpha_keys = { { 0, 0.9 }, { 0.4, 0.5 }, { 1, 0.9 } },
				neon = true,
			}),
			hammer("idle_hammer", "low", 0, 1818, 1.2, HI, "snap"),
			em("idle_halo", "GLOW", "HardGlow", "full", 0, 1818, 3, { BASE, DEEP, DEEP }, "easeOut", "snap", {
				rate = 3,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 1 }, { 0.4, 0.7 }, { 1, 1 } },
				neon = false,
			}),
			em("idle_motes", "SPARKS", "Ember", "full", 0, 1818, 1.1, RAMP, "pulse", "pulse", {
				rate = 3,
				lifetime = 1.2,
				speed_range = { 0.6, 1.6 },
				spread = 60,
				accel = { 0, 1, 0 },
				neon = true,
			}),
		},
	},
	fire = {
		-- Hammer glow lifts off the die (back-out), copper dust, gold sparks. World-up emission (fire is not aimed).
		dur_ms = 450,
		layers = {
			hammer("fire_emblem_lift", "low", 0, 400, 1.0, HI, "linearOut"),
			em("fire_dust", "SMOKE-DUST", "Dust", "full", 0, 450, 1.0, DUSTY, "outExpo", "linearOut", {
				count = 3,
				lifetime = 0.6,
				size_start = 0.4,
				speed = 0.8,
				spread = 50,
				att_offset = { 0, 0.3, 0 },
				neon = false,
			}),
			em("fire_sparks", "SPARKS", "Ember", "low", 0, 350, 1.3, RAMP, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.35,
				speed_range = { 1.5, 4 },
				spread = 40,
				emit_dir = "Top",
				neon = true,
			}),
		},
	},
	flight = {
		-- Round head + halo + two short forward spikes riding the projectile (locked), copper embers behind, aimed trail.
		dur_ms = 400,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			em("flight_core", "CORE", "HardGlow", "low", 0, 400, 1.44, { HI, HI, HI }, "snap", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.2,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 0.4 } },
				neon = true,
			}),
			-- amber glossy body (~1.2 studs visible) + bright halo
			em("flight_halo", "SPARKS", "SoftGlow", "full", 0, 400, 4.6, { HI, MID, MID }, "snap", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.25,
				locked_to_part = true,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_spike", "CORE", "Streak", "full", 0, 400, 1.4, SPIKE, "snap", "linearOut", {
				count = 1,
				rate = 12,
				att_offset = { 0, 0, -0.28 },
				lifetime = 0.2,
				locked_to_part = true,
				aim = true,
				emit_dir = "Front",
				speed = 8,
				spread = 0,
				squash = -0.4,
				orient = "VelocityParallel",
				att_angles = { -20, 0, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.15 }, { 1, 0.2 } },
				neon = true,
			}),
			em("flight_spike3", "CORE", "Streak", "full", 0, 400, 1.3, SPIKE, "snap", "linearOut", {
				count = 1,
				rate = 12,
				att_offset = { 0, 0, -0.26 },
				lifetime = 0.2,
				locked_to_part = true,
				aim = true,
				emit_dir = "Front",
				speed = 8,
				spread = 0,
				squash = -0.4,
				orient = "VelocityParallel",
				att_angles = { 0, 0, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.15 }, { 1, 0.2 } },
				neon = true,
			}),
			em("flight_spike2", "CORE", "Streak", "full", 0, 400, 1.2, SPIKE, "snap", "linearOut", {
				count = 1,
				rate = 12,
				att_offset = { 0, 0, -0.24 },
				lifetime = 0.2,
				locked_to_part = true,
				aim = true,
				emit_dir = "Front",
				speed = 8,
				spread = 0,
				squash = -0.4,
				orient = "VelocityParallel",
				att_angles = { 20, 0, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.15 }, { 1, 0.2 } },
				neon = true,
			}),
			em("flight_streak", "SPARKS", "Streak", "low", 0, 400, 4.5, { HI, HI, MID }, "linearOut", "linearOut", {
				size_keys = { { 0, 4.5 }, { 1, 3.6 } },
				count = 1,
				rate = 30,
				lifetime = 0.35,
				locked_to_part = true,
				att_offset = { 0, 0, 2.5 },
				speed_range = { 1.5, 3 },
				spread = 5,
				squash = -0.3,
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Back",
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 400, 1, 120, 8, 3, 4, 9),
		heavy = hit("_heavy", 450, 1.25, 140, 10, 4, 5, 6),
		boss = hit("_boss", 500, 1.7, 160, 12, 5, 6, 5),
	},
	ability = {
		{
			-- Armoured proc: a second, gold slam (accent), gold shards and glints, and the "+N%" badge.
			name = "armoured",
			dur_ms = 500,
			layers = {
				hammer("proc_slam_2", "low", 60, 200, 2, HI, "linearOut"),
				em("proc_chunk", "SPARKS", "HardGlow", "full", 60, 300, 0.7, EMBER, "snap", "linearOut", {
					count = 3,
					lifetime = 0.3,
					speed_range = { 2, 5 },
					spread = 180,
					squash_keys = CHUNK_SQUASH,
					size_keys = { { 0, 0.7 }, { 1, 0.15 } },
					rot = { 0, 360 },
					accel = { 0, -12, 0 },
					drag = 2,
					neon = false,
				}),
				em("proc_sparks", "SPARKS", "Streak", "full", 60, 300, 1.8, { HI, HI, HI }, "snap", "linearOut", {
					count = 10,
					lifetime = 0.3,
					speed_range = { 5, 10 },
					spread = 180,
					squash = 0.4,
					rot = { 0, 360 },
					orient = "VelocityParallel",
					size_keys = { { 0, 1.8 }, { 1, 0.5 } },
					neon = false,
				}),
				em("proc_glints", "SPARKS", "Sparkle4", "full", 60, 300, 1.6, GLINT, "linearOut", "linearOut", {
					count = 5,
					lifetime = 0.3,
					speed = 3,
					spread = 180,
					rot = { 0, 90 },
					neon = true,
				}),
				layer(
					"badge",
					"proc_badge",
					"BADGE",
					"low",
					"BadgePlate",
					80,
					420,
					1,
					{ HI, MID },
					"backOut",
					"snap",
					{
						anchor = "enemy", -- the "+N%" text comes from ctx.badgeText (server multiplier)
					}
				),
			},
		},
		{
			-- fire telegraph vs an armoured target (client knows the target kind at launch): played IN ADDITION to beats.fire; heavier gold wind-up
			name = "fire_special",
			dur_ms = 450,
			layers = {
				hammer("fs_emblem_gold", "low", 0, 400, 1.6, HI, "linearOut"),
				em("fs_glow", "GLOW", "SoftGlow", "full", 0, 400, 3.4, { HI, MID, BASE }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.6,
					att_offset = { 0, 0.6, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("fs_sparks", "SPARKS", "Ember", "low", 0, 400, 1.3, { HI, MID, BASE }, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.4,
					speed_range = { 2, 5 },
					spread = 40,
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
	},
	status = {
		-- The hit mark: a copper Crack decal fading over 600 ms (starts 300 ms after the landing) + a little dust.
		start = {
			dur_ms = 900,
			layers = {
				layer(
					"decal",
					"status_disc",
					"DECAL",
					"low",
					"Crack",
					0,
					900,
					8,
					{ HI, MID },
					"outCubic",
					"linearOut",
					{
						anchor = "ground", -- gold shock mark, held the whole beat
						alpha_keys = { { 0, 0.2 }, { 0.8, 0.5 }, { 1, 1 } },
					}
				),
				em("status_dust", "SMOKE-DUST", "Dust", "full", 0, 500, 2.4, DUSTY, "outExpo", "linearOut", {
					count = 12,
					lifetime = 0.5,
					size_start = 1,
					speed = 0.6,
					spread = 80,
					att_offset = { 0, 0.9, 0 },
					neon = false,
				}),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "Shockwave", "low", 0, 300, 4, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.5,
				att_offset = { 0, 1.8, 0 },
				neon = true,
			}),
			em("merge_dash", "RING", "RingDash", "full", 0, 300, 3, GLINT, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.5,
				rot = { 0, 90 },
				rot_speed = { 60, 360 },
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("merge_sparks", "SPARKS", "Streak", "low", 0, 350, 0.8, RAMP, "snap", "linearOut", {
				count = 6,
				lifetime = 0.35,
				speed_range = { 3, 7 },
				spread = 180,
				squash = 0.4,
				rot = { 0, 360 },
				orient = "VelocityParallel",
				size_keys = { { 0, 0.8 }, { 1, 0.2 } },
				neon = true,
			}),
			em("merge_dust", "SMOKE-DUST", "Dust", "full", 0, 350, 0.9, DUSTY, "outExpo", "linearOut", {
				count = 3,
				lifetime = 0.35,
				size_start = 0.4,
				speed = 1,
				spread = 80,
				att_offset = { 0, 1, 0 },
				neon = false,
			}),
		},
	},
	summon = {
		dur_ms = 300,
		layers = {
			hammer("summon_hammer_drop", "low", 0, 150, 2.2, HI, "linearOut"),
			em("summon_smoke_dust", "SMOKE-DUST", "Dust", "low", 150, 150, 1.6, DUSTY, "outExpo", "linearOut", {
				count = 3,
				lifetime = 0.15,
				size_start = 0.5,
				speed = 0.8,
				spread = 80,
				att_offset = { 0, 1, 0 },
				neon = false,
			}),
			em("summon_ripple", "RING", "Ripple", "full", 150, 150, 2.2, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.15,
				size_start = 0.6,
				att_offset = { 0, 1.1, 0 },
				neon = true,
			}),
		},
	},
}

return C03
