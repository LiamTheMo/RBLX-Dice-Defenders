--!strict
-- C04 Twinshot (Common), schema 2, EMITTER-FIRST (W-155/W-170): look only, the server owns every number. Source:
-- _work_vfx\dice\C04\study.json + emitter_build.md. Zero meshes: the chevrons are C02_Dart emitters, the twin orbs are
-- HardGlow balls under SoftGlow halos, the bolt tail is a locked Streak, the hit dart is a Spike, the fork fan is three
-- Spike lanes (att_angles), marks are RingThin decals. Common cap: 3 roles per beat (same-role emitters = one layer, W-078).
-- One flight / hit beat is ONE orb (the server sends one shot record per orb, lane +-1): nothing here draws both bolts.
-- Palette: ivory #F9F3E6 core, violet #8B4DFF glow, gray #A3A7AD dust; white only on flashes and glints.
local C04 = {}

local WHITE, IVORY, LILAC, VIOLET, DEEP, GRAY, PALE =
	"#FFFFFF", "#F9F3E6", "#C9A8FF", "#8B4DFF", "#3A1580", "#A3A7AD", "#D5D8DC"
local MID2, UNDER = "#5A2FB0", "#2A1458"
local BODY = { IVORY, LILAC, VIOLET } -- orb: ivory core -> lilac -> violet
local HALO = { LILAC, VIOLET, DEEP }
local HITHALO = { LILAC, VIOLET, UNDER } -- dark violet under-glow tail
local VBLADE = { VIOLET, VIOLET, MID2 }
local VIO = { LILAC, VIOLET, VIOLET }
local GLINT = { WHITE, LILAC, VIOLET }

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

-- Two chevron lanes (C02_Dart) side by side on the die top: one layer (GLOW or CORE role), two emitters.
local function chevrons(
	idA: string,
	idB: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	o: { [string]: any },
	k: number?
): { { [string]: any } }
	local m = k or 1
	local a = em(idA, role, "C02_Dart", tier, at, dur, 1.2 * m, VIO, "easeOut", "pulse", o)
	local b = table.clone(a)
	b.id = idB
	b.curves, b.size_studs = table.clone(a.curves), { 0.9 * m, 0.9 * m, 0.9 * m } -- unequal: the second chevron is smaller
	a.att_offset = { 0.25, 1, 0.25 }
	b.att_offset = { -0.25, 1, -0.25 } -- 0.45 back and sideways (draft panel 2)
	return { a, b }
end

local function cat(...: { { [string]: any } }): { { [string]: any } }
	local out = {}
	for _, t in { ... } do
		for _, l in t do
			table.insert(out, l)
		end
	end
	return out
end

-- One hit beat; k grows flash / core / sparks with the enemy (normal 1, heavy 1.3, boss 1.8).
local function hit(sfx: string, durMs: number, k: number, sparks: number, _speed: number)
	return {
		dur_ms = durMs,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "SoftGlow", "low", 0, 60, 2.4 * k, { WHITE, LILAC }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.14,
				neon = true,
			}),
			-- clean diagonal dart (draft frame 0 ms): a thin Spike, not a bolt
			em(
				"hit_dart" .. sfx,
				"FLASH",
				"Spike",
				"full",
				0,
				60,
				2.7 * k,
				{ WHITE, VIOLET, VIOLET }, -- white only the first ~40 ms
				"easeOut",
				"linearOut",
				{ count = 1, lifetime = 0.12, squash = -0.75, rot = { 30, 40 }, neon = true }
			),
			em(
				"hit_core" .. sfx,
				"CORE",
				"HardGlow",
				"low",
				0,
				120,
				2.4 * k,
				{ IVORY, IVORY, VIOLET },
				"outCubic",
				"linearOut",
				{
					count = 2,
					lifetime = 0.35,
					speed_range = { 0.2, 1.0 },
					spread = 180,
					squash = 0,
					size_keys = { { 0, 1.0 * k }, { 0.5, 1.9 * k }, { 1, 2.4 * k } },
					alpha_keys = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
					neon = false,
				}
			),
			em("hit_halo" .. sfx, "CORE", "SoftGlow", "full", 0, 160, 3.0 * k, HITHALO, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("hit_sparks" .. sfx, "SPARKS", "Sparkle4", "low", 0, 260, 2.2 * k, VBLADE, "linearOut", "linearOut", {
				count = sparks,
				lifetime = 0.2 + 0.06 * k,
				speed_range = { 5, 8 },
				spread = 180,
				rot = { 0, 70 },
				rot_speed = { -200, 200 },
				neon = true,
			}),
		},
	}
end

-- One fork-fan blade (Spike lane); same role = one layer.
local function blade(id: string, size: number, rz: number, x: number)
	return em(id, "FLASH", "Spike", "full", 279, 120, size, VBLADE, "linearOut", "linearOut", {
		count = 1,
		lifetime = 0.14,
		speed = 5,
		squash = -0.8,
		orient = "VelocityParallel",
		att_angles = { 0, 0, rz },
		att_offset = { x, 1, 0 },
		neon = true,
	})
end

C04.schema = 2
C04.id = "C04"
C04.name = "Twinshot"
C04.palette = { hot = IVORY, mid = VIOLET, cool = DEEP }
C04.beats = {
	idle = {
		dur_ms = 1053,
		loop = true,
		layers = cat(
			chevrons("idle_chev_glow", "idle_chev2", "GLOW", "full", 0, 1053, {
				count = 1,
				rate = 3,
				lifetime = 1.6,
				size_start = 1,
				speed = 0.01,
				orient = "FacingCameraWorldUp",
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.35 }, { 1, 1 } }, -- pulses 0.6 -> 0.3 opacity
				neon = true,
			}),
			{
				em("idle_glow", "GLOW", "SoftGlow", "full", 0, 1053, 2.4, { VIOLET, DEEP, DEEP }, "easeOut", "snap", {
					rate = 4,
					lifetime = 1.6,
					size_start = 1.6,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.85 }, { 0.4, 0.7 }, { 1, 1 } },
					neon = false,
				}),
			}
		),
	},
	fire = {
		dur_ms = 250,
		layers = cat(
			chevrons("fire_chev_slide", "fire_chev2", "CORE", "full", 0, 150, {
				count = 1,
				lifetime = 0.15,
				speed = 1, -- slides +0.15 stud
				spread = 0,
				orient = "FacingCameraWorldUp",
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				neon = true,
			}, 1.4),
			{
				em("fire_orb_spawn", "CORE", "HardGlow", "low", 100, 50, 1.0, BODY, "backOut", "linearOut", {
					count = 1,
					lifetime = 0.2,
					size_start = 0.3,
					att_offset = { 0.35, 1, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
					neon = false,
				}),
				em("fire_orb2", "CORE", "HardGlow", "low", 100, 50, 0.8, BODY, "backOut", "linearOut", {
					count = 1,
					lifetime = 0.2,
					size_start = 0.3,
					att_offset = { -0.35, 1, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
					neon = false,
				}),
				em("fire_glow", "GLOW", "SoftGlow", "full", 100, 100, 2.2, HALO, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.2,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = true,
				}),
			}
		),
	},
	flight = {
		-- one orb per shot record; every emitter rides the orb (locked_to_part), window ~ flight (90-130 ms)
		dur_ms = 150,
		layers = {
			em("flight_core", "CORE", "HardGlow", "low", 0, 150, 1.0, BODY, "snap", "linearOut", {
				rate = 60,
				lifetime = 0.12,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_halo", "CORE", "SoftGlow", "full", 0, 150, 1.8, HALO, "snap", "linearOut", {
				rate = 40,
				lifetime = 0.15,
				locked_to_part = true,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			-- violet comet tail: aimed streak trailing the orb
			em("flight_tail", "TRAIL", "Streak", "low", 0, 150, 2.6, { LILAC, VIOLET, DEEP }, "snap", "linearOut", {
				rate = 50,
				lifetime = 0.18,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 3, 6 },
				spread = 4,
				squash = -0.7,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_motes", "SPARKS", "Sparkle4", "full", 0, 150, 0.9, GLINT, "linearOut", "linearOut", {
				rate = 24,
				lifetime = 0.2,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 1, 3 },
				spread = 40,
				rot = { 0, 70 },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 400, 1, 4, 8.5),
		heavy = hit("_heavy", 450, 1.45, 6, 9),
		boss = hit("_boss", 500, 2.0, 8, 8),
	},
	ability = {
		{
			name = "fork", -- second shot went to another enemy: mark at the record, fan + sparks at the hit frame
			dur_ms = 600,
			layers = {
				{
					id = "proc_fork_mark",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_RingThin",
					start_ms = 0,
					dur_ms = 580,
					curves = { size = "snap", alpha = "snap" }, -- mark holds, fades at the end
					colors = { VIOLET },
					size_studs = { 2.4, 1, 2.4 },
					count = 0,
					anchor = "ground",
				},
				em("proc_fork_glow", "FLASH", "SoftGlow", "low", 279, 80, 2.8, { WHITE, LILAC }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.16,
					att_offset = { 0, 1, 0 },
					neon = true,
				}),
				-- fork fan: three thin Spike blades from one point (centre + two at +-40 deg), unequal sizes
				blade("proc_fork_flash", 3.6, 0, 0),
				blade("proc_fork_flash_l", 3.6, -40, -1),
				blade("proc_fork_flash_r", 3.6, 40, 1),
				em(
					"proc_fork_flash_sparks",
					"SPARKS",
					"Sparkle4",
					"full",
					279,
					300,
					0.9,
					{ LILAC, VIOLET, MID2 },
					"linearOut",
					"linearOut",
					{
						count = 6,
						lifetime = 0.3,
						speed_range = { 4, 6 },
						spread = 180,
						rot = { 0, 70 },
						rot_speed = { -200, 200 },
						neon = true,
					}
				),
			},
		},
	},
	status = {
		-- The per-hit violet afterglow (no status on C04): DiceWiring plays this stage on every landed hit.
		start = {
			dur_ms = 300,
			layers = {
				em(
					"status_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					300,
					2.4,
					{ LILAC, VIOLET, UNDER },
					"outCubic",
					"linearOut",
					{
						count = 3,
						rate = 8,
						lifetime = 0.3,
						size_start = 1.2,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = { { 0, 0.25 }, { 0.5, 0.3 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "RingThin", "low", 0, 300, 4, { PALE, GRAY, DEEP }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em(
				"merge_sparks",
				"SPARKS",
				"Sparkle4",
				"low",
				0,
				350,
				1.4,
				{ IVORY, LILAC, VIOLET },
				"linearOut",
				"linearOut",
				{
					count = 6,
					lifetime = 0.3,
					speed_range = { 3, 7 },
					spread = 180,
					rot = { 0, 70 },
					rot_speed = { -250, 250 },
					neon = true,
				}
			),
			em("merge_glow", "GLOW", "SoftGlow", "full", 0, 300, 2.4, HALO, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 300,
		layers = cat(
			chevrons("summon_chev_drop", "summon_chev2", "CORE", "full", 0, 150, {
				count = 1,
				lifetime = 0.15,
				speed = 0.01,
				accel = { 0, -50, 0 }, -- drops 0.6 stud
				orient = "FacingCameraWorldUp",
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
				neon = true,
			}, 1.4),
			{
				em(
					"summon_puff",
					"SMOKE-DUST",
					"SoftGlow",
					"low",
					150,
					150,
					1.2,
					{ IVORY, IVORY, LILAC },
					"outCubic",
					"linearOut",
					{
						count = 3,
						lifetime = 0.3,
						size_start = 0.3,
						speed = 0.8,
						spread = 80,
						att_offset = { 0, 1, 0 },
						neon = false,
					}
				),
				em("summon_ripple", "RING", "SoftGlow", "low", 150, 150, 2.2, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.25,
					att_offset = { 0, 1.1, 0 },
					neon = true,
				}),
			}
		),
	},
}

return C04
