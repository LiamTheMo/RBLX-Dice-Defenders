--!strict
-- C06 Ripple (Common), schema 2, EMITTER-FIRST (W-155/W-176): look only, the server owns every number. Source:
-- _work_vfx\dice\C06\study.json + emitter_build.md. Zero meshes: the water current is a spinning wave ring with droplets; the flight uses a water drop and broad ribbon, while the slow and freeze retain crystalline marks. Common cap: 3 roles per beat.
-- Palette: pale ice core, #BEEFFF shards, #6CE0FF cyan, deep blue under-glow; white only on flashes.
local C06 = {}

local WHITE, PALE, ICE, CYAN, DEEP, UNDER, GRAY =
	"#F0FCFF", "#D4F6FF", "#BEEFFF", "#6CE0FF", "#2FB4FF", "#14578F", "#A3A7AD"
local BODY = { PALE, ICE, CYAN } -- core: pale -> ice -> cyan
local HALO = { ICE, CYAN, UNDER }
local ARM = { ICE, CYAN, CYAN } -- gpt2: saturated, the sprite carries its own white centre
local SHARD = { PALE, ICE, DEEP }
local GLINT = { WHITE, ICE, CYAN }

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

-- One snowflake arm: a Spike (double-ended) at a fixed rot; three arms 60 degrees apart = six arms. Unequal sizes.
local function arm(id: string, tier: string, at: number, dur: number, size: number, rot: number, o: { [string]: any })
	local t: { [string]: any } = { speed = 0.01, spread = 0, squash = -0.15, rot = { rot, rot + 2 }, neon = true } -- thick crystal arms (sheet), not hair needles
	for k, v in o do
		t[k] = v
	end
	local tex = t.tex or "Spike"
	t.tex = nil
	return em(id, "CORE", tex, tier, at, dur, size, ARM, "outCubic", "linearOut", t)
end

-- Hit beat; k grows flash / snowflake / shards with the enemy (normal 1, heavy 1.4, boss 1.9).
local function hit(sfx: string, durMs: number, k: number, shards: number, lifeS: number, snowEnd: number)
	local function snow(id: string, tier: string, f: number, rot: number)
		local size = snowEnd * f -- arm end size in studs: 1.4 / 1.8 / 2.4 for normal / heavy / boss
		return arm(id .. sfx, tier, 0, 160 + 60 * (k - 1), size, rot, {
			tex = "R02_Starburst",
			squash = 0,
			count = 1,
			lifetime = 0.2 + 0.05 * (k - 1),
			rot_speed = { 260, 300 }, -- rigid ~60 degree turn over the life (draft @60-160)
			size_keys = { { 0, 0.4 * size }, { 0.45, size }, { 1, 0.8 * size } },
			alpha_keys = { { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } },
		})
	end
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_flash" .. sfx,
				"FLASH",
				"HardGlow",
				"low",
				0,
				40,
				1.8 * k ^ 0.75,
				{ WHITE, ICE },
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.05 + 0.01 * k,
					alpha_keys = { { 0, 0.15 }, { 0.4, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			snow("hit_snowflake", "low", 2.2, 0), -- a radial water splash reads as a single burst
			em("hit_halo" .. sfx, "CORE", "Ripple", "low", 0, 200, 3.2 * k, HALO, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				anchor = "ground", orient = "VelocityPerpendicular", emit_dir = "Top",
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"hit_shards" .. sfx,
				"SPARKS",
				"C04_Drop", -- water splash droplets
				"full",
				0,
				250 + 50 * (k - 1),
				1.1 * k,
				SHARD,
				"linearOut",
				"linearOut",
				{
					count = shards,
					lifetime = lifeS,
					speed_range = { 4, 8 },
					spread = 180,
					squash = 0,
					orient = "VelocityParallel",
					rot = { 0, 70 },
					rot_speed = { -220, 220 },
					neon = false,
				}
			),
		},
	}
end

C06.schema = 2
C06.id = "C06"
C06.name = "Ripple"
C06.palette = { hot = PALE, mid = CYAN, cool = UNDER }
C06.moveBeats = { ribbon = { 2 }, undertow = { 3 }, squall = { 4 }, whirlpool = { 5 } }

-- Slow lifetime: the server's slow duration when the wiring knows it, else the sheet's 1.5 s (kept for DiceWiring ~316).
function C06.statusMs(slowDuration: number?): number
	local s = if type(slowDuration) == "number" and slowDuration > 0 then slowDuration else 1.5
	return math.clamp(math.floor(s * 1000 + 0.5), 100, 2000)
end

C06.beats = {
	idle = {
		dur_ms = 2200,
		loop = true,
		layers = {
			em("idle_pool", "RING", "Ripple", "low", 0, 2200, 5.8, { ICE, CYAN, DEEP }, "snap", "snap", {
				rate = 0.55, lifetime = 1.8, count = 1, size_start = 5.5, orient = "VelocityPerpendicular",
				emit_dir = "Top", speed = 0.01, att_offset = { 0, -1.9, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.25, 0.2 }, { 0.8, 0.2 }, { 1, 1 } }, neon = true, hold = true,
			}),
			em("idle_current", "RING", "W1WindRing", "low", 0, 2200, 5.2, { PALE, CYAN, DEEP }, "snap", "snap", {
				rate = 0.6, lifetime = 1.6, orient = "VelocityPerpendicular", emit_dir = "Top", speed = 0.01,
				rot_speed = { 90, 90 }, att_offset = { 0, -1.8, 0 },
				alpha_keys = { { 0, 1 }, { 0.2, 0.22 }, { 0.75, 0.3 }, { 1, 1 } }, neon = true, hold = true,
			}),
			em("idle_drops", "SPARKS", "C04_Drop", "full", 0, 2200, 0.42, { PALE, CYAN, DEEP }, "linearOut", "linearOut", {
				rate = 1.55, lifetime = 1.1, speed_range = { 0.5, 1.2 }, spread = 35, emit_dir = "Top",
				att_offset = { 0.55, 2.05, 0.5 }, neon = true, hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 200,
		layers = {
			-- the orb forms at the die front (study fire_core_form), shards close in on it
			em("fire_core_form", "CORE", "HardGlow", "low", 0, 200, 1.6, BODY, "backOut", "linearOut", {
				count = 1,
				lifetime = 0.2,
				size_start = 0.5,
				att_offset = { 0, 1, 0 },
				squash = 0,
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.2 }, { 1, 1 } },
				neon = false,
			}),
			em("fire_shards_in", "SPARKS", "C04_Drop", "full", 0, 200, 0.45, SHARD, "linearOut", "linearOut", {
				count = 2,
				lifetime = 0.2,
				speed_range = { 5, 8 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				squash = 0.35,
				rot = { 0, 70 },
				neon = false,
			}),
			em("fire_glow", "GLOW", "SoftGlow", "full", 0, 200, 2.6, HALO, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- every emitter rides the orb (locked_to_part); window ~ flight. Roles: CORE x2, TRAIL, SPARKS (3 roles). Live ~26.
		dur_ms = 150,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			em("flight_core", "CORE", "C04_Drop", "full", 0, 150, 1.3, { WHITE, PALE, PALE }, "snap", "linearOut", {
				count = 1, -- pale water droplet on every frame
				rate = 0,
				lifetime = 0.15,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.05 }, { 0.9, 0.1 }, { 1, 1 } },
				neon = false, -- gpt2: additive core + halo + trail summed to white at 91-159 ms
			}),
			em("flight_halo", "SPARKS", "SoftGlow", "low", 0, 150, 2.8, { ICE, CYAN, CYAN }, "snap", "linearOut", {
				count = 1,
				rate = 0,
				lifetime = 0.15,
				locked_to_part = true,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"flight_trail",
				"SPARKS",
				"Wisp2",
				"low",
				0,
				150,
				5.2,
				{ CYAN, CYAN, CYAN },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 0,
					locked_to_part = true,
					att_offset = { 0, 0, 6 },
					lifetime = 0.2,
					speed_range = { 0.2, 0.5 },
					spread = 3,
					squash = -0.55,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", 400, 1, 2, 0.4, 1.4),
		heavy = hit("_heavy", 450, 1.4, 3, 0.5, 1.8),
		boss = hit("_boss", 500, 1.9, 4, 0.6, 2.4),
	},
	ability = {
		{
			-- Base slow: the status stamp plays this once per newly slowed enemy.
			name = "slow",
			dur_ms = 1500,
			layers = {
				{
					id = "proc_slow_mark",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_C06_Snowflake2",
					start_ms = 0,
					dur_ms = 1500,
					curves = { size = "outCubic", alpha = "snap" },
					alpha_keys = { { 0, 0.35 }, { 0.1, 0.3 }, { 0.9, 0.45 }, { 1, 1 } },
					colors = { CYAN },
					size_studs = { 2.4, 1, 2.4 }, -- sheet: ring 0 to 2.4 studs
					count = 0,
					anchor = "ground",
				},
				em("proc_glow", "GLOW", "SoftGlow", "full", 0, 250, 1.2, HALO, "easeOut", "linearOut", {
					count = 1,
					rate = 2,
					lifetime = 0.4,
					size_start = 0.8,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("proc_mist", "GLOW", "Mist", "full", 0, 250, 1.2, { ICE, CYAN, UNDER }, "outCubic", "linearOut", {
					count = 2,
					lifetime = 0.4,
					speed = 0.8,
					spread = 180,
					att_offset = { 0, 0.6, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = false,
				}),
			},
		},

		{ -- [2] Ribbon: wet wake and a small water ring on each affected enemy.
			name = "ribbon",
			dur_ms = 650,
			layers = {
				em(
					"ribbon_ripple",
					"RING",
					"Ripple",
					"low",
					0,
					550,
					4.2,
					{ PALE, CYAN, UNDER },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.55,
						anchor = "ground", speed = 0.01,
						orient = "VelocityPerpendicular",
						emit_dir = "Top",
						spread = 0,
						neon = true,
					}
				),
				em("ribbon_spray", "SPARKS", "C04_Drop", "full", 0, 250, 1.8, GLINT, "outCubic", "linearOut", {
					count = 4,
					lifetime = 0.5,
					speed_range = { 2, 5 },
					spread = 180,
					squash = -0.5,
					neon = true,
				}),
			},
		},
		{ -- [3] Undertow: a narrowing current indicates each gathered enemy.
			name = "undertow",
			dur_ms = 650,
			layers = {
				em("undertow_current", "RING", "Spiral", "low", 0, 650, 4.8, HALO, "snap", "linearOut", {
					count = 1,
					lifetime = 0.65,
					anchor = "ground", speed = 0.01,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					spread = 0,
					rot_speed = { -180, -180 },
					size_keys = { { 0, 4.8 }, { 0.7, 1.8 }, { 1, 0.7 } },
					neon = true,
				}),
				em("undertow_mist", "GLOW", "Mist", "full", 0, 250, 2.4, HALO, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.6,
					speed_range = { 1, 3 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					neon = false,
				}),
			},
		},
		{ -- [4] Squall: the critical-hit freeze gets its own crystalline burst.
			name = "squall",
			dur_ms = 1000,
			layers = {
				em("squall_flake", "CORE", "C06_Snowflake2", "low", 0, 1000, 4.0, GLINT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 1,
					flat = true,
					rot_speed = { 35, 35 },
					neon = true,
				}),
				em("squall_shards", "SPARKS", "R01_IceShard2", "full", 0, 400, 1, SHARD, "linearOut", "linearOut", {
					count = 5,
					lifetime = 0.6,
					speed_range = { 2, 6 },
					spread = 180,
					neon = false,
				}),
			},
		},
		{ -- [5] Whirlpool: a large, sustained rotating current on the zone's centre.
			name = "whirlpool",
			dur_ms = 1000,
			loop = true,
			layers = {
				em(
					"whirlpool_current",
					"RING",
					"Spiral",
					"low",
					0,
					1000,
					12,
					{ PALE, CYAN, UNDER },
					"snap",
					"linearOut",
					{
						count = 1,
						rate = 1,
						lifetime = 1,
						orient = "VelocityPerpendicular",
						emit_dir = "Top",
						spread = 0,
						anchor = "ground", speed = 0.01,
						rot_speed = { -90, -90 },
						alpha_keys = { { 0, 0.4 }, { 0.7, 0.45 }, { 1, 1 } },
						neon = true,
					}
				),
				em("whirlpool_wake", "GLOW", "W1WindRing", "full", 0, 1000, 9, HALO, "snap", "linearOut", {
					count = 1,
					rate = 1,
					lifetime = 1,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					spread = 0,
					anchor = "ground", speed = 0.01,
					rot_speed = { 45, 45 },
					neon = false,
				}),
			},
		},
	},
	status = {
		-- The held slow (DiceWiring ~316 plays status.start on SlowUntil): ring decal, spinning dashed orbit, glow, shards.
		start = {
			dur_ms = 1750,
			layers = {
				{
					id = "status_slow_mark",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_RingThick",
					start_ms = 150,
					dur_ms = 1600,
					curves = { size = "outCubic", alpha = "snap" },
					alpha_keys = { { 0, 0.8 }, { 0.08, 0.8 }, { 0.9, 0.85 }, { 1, 1 } }, -- faint: proc_slow_mark owns the ring, this one only tints
					colors = { CYAN },
					size_studs = { 2.4, 1, 2.4 }, -- sheet: ring 0 to 2.4 studs
					count = 0,
					anchor = "ground",
				},
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 1750, 1.6, HALO, "outCubic", "linearOut", {
					count = 1,
					rate = 0,
					lifetime = 1.75,
					size_start = 1.0,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				-- orbit: a flat broken ring spinning one turn per ~1.5 s (study shards-orbit, radius 1.4)
				em(
					"status_shards_orbit",
					"SPARKS",
					"RingDash",
					"full",
					150,
					1600,
					2.8, -- radius 1.4 (sheet)
					{ PALE, ICE, CYAN },
					"snap",
					"linearOut",
					{
						count = 1,
						rate = 0,
						lifetime = 1.6,
						flat = true,
						rot = { 0, 90 },
						rot_speed = { 220, 250 },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
						neon = true,
					}
				),
				em("status_chips", "SPARKS", "Chip", "full", 150, 1600, 0.25, SHARD, "linearOut", "linearOut", {
					rate = 2,
					lifetime = 1.5,
					speed_range = { 0.4, 1.2 },
					spread = 180,
					att_offset = { 0, 0.6, 0 },
					squash = 0.35,
					rot = { 0, 70 },
					rot_speed = { -120, 120 },
					neon = false,
				}),
			},
		},
		-- Slow lingers while hits keep extending SlowUntil (DiceWiring: play status.loop after start, hold until the slow ends).
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				em("status_loop_glow", "GLOW", "SoftGlow", "low", 0, 2000, 1.6, HALO, "outCubic", "linearOut", {
					count = 1,
					rate = 1.5,
					lifetime = 2,
					size_start = 1.2,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"status_loop_orbit",
					"SPARKS",
					"RingDash",
					"full",
					0,
					2000,
					2.8,
					{ PALE, ICE, CYAN },
					"snap",
					"linearOut",
					{
						count = 1,
						rate = 1,
						lifetime = 2,
						flat = true,
						rot = { 0, 90 },
						rot_speed = { 220, 250 },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
						neon = true,
					}
				),
				em("status_loop_flakes", "SPARKS", "Chip", "full", 0, 2000, 0.25, SHARD, "linearOut", "linearOut", {
					count = 1,
					rate = 2,
					lifetime = 1.5,
					speed_range = { 0.4, 1.2 },
					spread = 180,
					att_offset = { 0, 0.6, 0 },
					squash = 0.35,
					rot = { 0, 70 },
					rot_speed = { -120, 120 },
					neon = false,
				}),
			},
		},
		-- Thaw when the slow ends: the frost bloom pops, shards fall away, a pale ring opens.
		stop = {
			dur_ms = 450,
			layers = {
				em("status_thaw_glow", "GLOW", "SoftGlow", "low", 0, 300, 2.2, HALO, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				em("status_thaw_shards", "SPARKS", "Chip", "full", 0, 450, 0.4, SHARD, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.6,
					speed_range = { 1.5, 3.5 },
					spread = 180,
					accel = { 0, -10, 0 },
					att_offset = { 0, 0.9, 0 },
					squash = 0.35,
					rot = { 0, 70 },
					rot_speed = { -200, 200 },
					neon = false,
				}),
				em(
					"status_thaw_ring",
					"RING",
					"RingThin",
					"full",
					0,
					350,
					3.2,
					{ ICE, CYAN, UNDER },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.35,
						att_offset = { 0, 1.0, 0 },
						neon = true,
					}
				),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "Spiral", "low", 0, 300, 5.2, { ICE, GRAY, UNDER }, "outCubic", "linearOut", {
				rot_speed = { 230, 230 }, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("merge_sparks", "SPARKS", "C04_Drop", "low", 0, 350, 1.2, { PALE, ICE, CYAN }, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.5,
				speed_range = { 3, 7 },
				spread = 180,
				rot = { 0, 70 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 300,
		layers = {
			em("summon_core", "CORE", "Ripple", "low", 60, 240, 5.6, BODY, "outCubic", "linearOut", {
				count = 1, lifetime = 0.24, size_start = 1.6,
				att_offset = { 0, -1.85, 0 }, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
				squash = 0,
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			em("summon_flakes", "SPARKS", "C04_Drop", "low", 0, 300, 0.9, { ICE, CYAN, DEEP }, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.3, emit_dir = "Bottom", speed_range = { 7, 10 },
				spread = 25, att_offset = { 0, 4.2, 0 },
				neon = true,
			}),
		},
	},
}

return C06
