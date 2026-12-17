--!strict
-- C05 Deadeye (Common, World 1), schema 2, EMITTER-FIRST: look only, the server owns every number (mark, pierce, last arrow).
-- Source: Assets/Models/Dice/_overhaul_v3/W1/C05_Deadeye/BRIEF.md. Kit structure copied (docs/VFX_KIT_ATLAS.md 2.1):
-- MageOrc_TargetCircle = the 8-stud rune plate telegraph (flat decal + closing ring), MageOrc_MeteorSpawn = the landing ring
-- burst (two flat VelocityPerpendicular rings, one delayed and smaller) without any falling object; the arrows are ArrowStreak
-- sprites. Zero meshes; Common cap: 3 roles per beat, live <= 30. Palette (icon): body #76CBAD, accent #B7ECCE, deep #2B6150,
-- ring glow #D5F5E5, glint white (flashes only). att_offset is relative to the die top: the floating arrow hovers at
-- (1.6, 0.95, 1.5), the baked sight ring sits at the rear edge (0, 0.3, 1.8) (orn.json). Axis signs: see the texture doc.
-- Ability beat names follow the CURRENT Movesets/Common C05 move ids: mark (pip 3), last (pip 5), pierce (capstone).
local C05 = {}

local MINT, PALE, DEEP, WHITE, BODY = "#B7ECCE", "#D5F5E5", "#2B6150", "#FFFFFF", "#76CBAD"
local HOT = { WHITE, PALE, MINT }
local FADE = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } } -- transparency keys: visible, then fades out
-- the floating arrow centre is (1.6, 0.95, 1.5), shaft 1.0 long along x
local TIP = { 0, 0.55, 1.8 } -- centre of the baked rear-top iron-sight aperture ring (Roblox +z = Blender +y; the arrow charm is removed, O-030)
local GROUND = { 0, -3.9, 0 } -- floor under the die in the die-top frame

local function em(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	o: { [string]: any }
): { [string]: any }
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = "emitter",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = at,
		dur_ms = dur,
		curves = { size = "linearOut", alpha = "linearOut" },
		colors = colors,
		size_studs = { size, size, size },
		alpha_keys = FADE,
		count = 0,
	}
	for k, v in o do
		l[k] = v
	end
	return l
end

-- Flat ring on the ground plane, growing (MeteorSpawn ring): one particle, VelocityPerpendicular.
local function ring(id: string, at: number, from: number, to: number, o: { [string]: any }?): { [string]: any }
	local t: { [string]: any } = {
		count = 1,
		lifetime = 0.4,
		speed = 0.01,
		orient = "VelocityPerpendicular",
		emit_dir = "Front",
		size_keys = { { 0, from }, { 0.5, (from + to) / 2 }, { 1, to } },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
		anchor = "ground",
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "RING", "RingThin", "low", at, math.floor(t.lifetime * 1000), to, { WHITE, MINT, DEEP }, t)
end

-- One hit beat; k grows flash, ring and chips with the enemy (normal 1, heavy 1.5, boss 2.2): thud star + thin ring + chips.
local function hit(sfx: string, durMs: number, k: number)
	return {
		dur_ms = durMs,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "Star4", "low", 0, 120, 2.2 * k, HOT, {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 0.5, 0 },
				rot = { 0, 45 },
				alpha_keys = { { 0, 0.1 }, { 1, 1 } },
				neon = true,
			}),
			ring(
				"hit_ring" .. sfx,
				0,
				0.6 * k,
				2.6 * k,
				{ lifetime = 0.2, anchor = "die", att_offset = { 0, 0.5, 0 } }
			),
			em("hit_chips" .. sfx, "SPARKS", "Chip", "low", 0, 200, 0.28 * k, { PALE, MINT, DEEP }, {
				count = 3,
				lifetime = 0.2,
				speed_range = { 6, 11 },
				spread = 180,
				accel = { 0, -30, 0 },
				rot = { 0, 70 },
				rot_speed = { -200, 200 },
				neon = false,
			}),
		},
	}
end

C05.schema = 2
C05.id = "C05"
C05.name = "Deadeye"
C05.palette = { hot = PALE, mid = MINT, cool = DEEP }
C05.beats = {
	-- Idle (<= 6 live): a slow sight ring turns on the floor (kit TargetCircle ring) over a mint pool glow, a small upright reticle
	-- pulses in the iron-sight aperture and a glint slides across it. live = 1 + 1 + 1 + 0.5.
	idle = {
		dur_ms = 2500,
		loop = true,
		layers = {
			em("idle_ring", "RING", "W1SightRing", "low", 0, 2500, 6.8, { MINT, PALE, DEEP }, {
				rate = 0.6,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				rot_speed = { -25, -25 },
				att_offset = GROUND,
				alpha_keys = { { 0, 1 }, { 0.3, 0.12 }, { 0.7, 0.12 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_pool", "GLOW", "SoftGlow", "full", 0, 2500, 6.2, { PALE, MINT, DEEP }, {
				rate = 0.6,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				speed = 0.01,
				emit_dir = "Top",
				att_offset = GROUND,
				alpha_keys = { { 0, 1 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_scope", "RING", "W1SightRing", "low", 0, 2500, 1.2, { WHITE, PALE, MINT }, {
				rate = 0.6,
				lifetime = 1.6,
				att_offset = TIP,
				emit_dir = "Front",
				orient = "VelocityPerpendicular",
				speed = 0.01,
				size_keys = { { 0, 1.5 }, { 0.5, 1.0 }, { 1, 0.7 } },
				alpha_keys = { { 0, 0.9 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_glint", "SPARKS", "Star4", "full", 0, 2500, 0.4, { WHITE, PALE, MINT }, {
				rate = 0.5,
				lifetime = 1,
				att_offset = { -0.5, 0.55, 1.8 },
				emit_dir = "Right",
				speed = 1,
				spread = 0,
				size_keys = { { 0, 0.15 }, { 0.5, 0.4 }, { 1, 0.15 } },
				alpha_keys = { { 0, 0.8 }, { 0.5, 0.1 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	fire = {
		-- the reticle snaps onto the target (0.15 s, shrinking) while the arrow draws back; a flash at the arrow tip on release
		dur_ms = 250,
		layers = {
			em("fire_reticle", "CORE", "C05_Reticle", "low", 0, 150, 2.6, { MINT, PALE, DEEP }, {
				count = 1,
				lifetime = 0.15,
				anchor = "enemy",
				att_offset = { 0, 0.5, 0 },
				size_keys = { { 0, 3.2 }, { 0.7, 1.5 }, { 1, 1.4 } },
				alpha_keys = { { 0, 0.4 }, { 0.7, 0.2 }, { 1, 1 } },
				rot = { 7, 31 },
				neon = true,
			}),
			em("fire_flash", "FLASH", "SoftGlow", "low", 150, 100, 1.4, HOT, {
				count = 1,
				lifetime = 0.1,
				att_offset = TIP,
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- very long fast streak, mint with a white core (ArrowStreak, VelocityParallel: emit_dir Front, att_offset z per the trail rule)
		dur_ms = 150,
		layers = {
			em("flight_core", "CORE", "HardGlow", "low", 0, 150, 0.9, { WHITE, PALE, MINT }, {
				count = 1,
				lifetime = 0.15,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.1 }, { 0.9, 0.2 }, { 1, 0.3 } },
				neon = false,
			}),
			em("flight_streak", "SPARKS", "ArrowStreak", "low", 0, 150, 4.8, { MINT, MINT, DEEP }, {
				count = 1,
				lifetime = 0.18,
				locked_to_part = true,
				att_offset = { 0, 0, 5.9 },
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 2,
				squash = -0.5,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_white", "SPARKS", "ArrowStreak", "full", 0, 150, 3.2, { WHITE, WHITE, PALE }, {
				count = 1,
				lifetime = 0.16,
				locked_to_part = true,
				att_offset = { 0, 0, 4.6 },
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 2,
				squash = -0.8,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.1 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 200, 1),
		heavy = hit("_heavy", 220, 1.5),
		boss = hit("_boss", 260, 2.2),
	},
	ability = {
		{
			name = "mark", -- pip 3 (moveset: Weak mark): a mint reticle floats over the target and pulses once per second for 4 s
			dur_ms = 4000,
			layers = {
				em("mark_reticle", "CORE", "C05_Reticle", "low", 0, 4000, 1.5, { MINT, PALE, DEEP }, {
					rate = 1,
					lifetime = 1,
					anchor = "enemy",
					att_offset = { 0, 2.2, 0 },
					speed = 0.01,
					size_keys = { { 0, 1.1 }, { 0.3, 1.6 }, { 1, 1.4 } },
					alpha_keys = { { 0, 0.5 }, { 0.3, 0.2 }, { 1, 1 } },
					rot = { 7, 31 },
					rot_speed = { 0, 0 },
					neon = true,
				}),
				em("mark_glow", "GLOW", "SoftGlow", "full", 0, 4000, 1.8, { PALE, MINT, DEEP }, {
					rate = 1,
					lifetime = 1,
					anchor = "enemy",
					att_offset = { 0, 2.2, 0 },
					speed = 0.01,
					size_keys = { { 0, 1.0 }, { 0.3, 2.0 }, { 1, 1.6 } },
					alpha_keys = { { 0, 0.7 }, { 0.3, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "last", -- pip 5 (moveset: last arrow) 7a telegraph 0.5 s: TargetCircle rune plate (8 studs) + a closing ring on the ground
			dur_ms = 500,
			layers = {
				{
					id = "last_circle",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_C05_RuneCircle",
					start_ms = 0,
					dur_ms = 500,
					curves = { size = "outCubic", alpha = "snap" }, -- holds, fades at the end
					colors = { MINT },
					size_studs = { 8, 1, 8 },
					count = 0,
					anchor = "ground",
				},
				ring("last_close", 0, 8, 5, { lifetime = 0.5 }),
			},
		},
		{
			name = "last_fall", -- 7b 0.25 s: one big arrow streak falls from above plus 6 small ones around it
			dur_ms = 250,
			layers = {
				em("last_fall_big", "TRAIL", "ArrowStreak", "low", 0, 250, 4.4, { WHITE, MINT, DEEP }, {
					count = 1,
					lifetime = 0.25,
					anchor = "ground",
					att_offset = { 0, 6, 0 },
					emit_dir = "Bottom",
					speed_range = { 22, 24 },
					orient = "VelocityParallel",
					aim = true,
					squash = -0.5,
					alpha_keys = { { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				em("last_fall_small", "SPARKS", "ArrowStreak", "low", 0, 250, 2.0, { MINT, MINT, DEEP }, {
					count = 6,
					lifetime = 0.25,
					anchor = "ground",
					att_offset = { 0, 6, 0 },
					emit_dir = "Bottom",
					speed_range = { 24, 30 },
					spread = 14,
					orient = "VelocityParallel",
					aim = true,
					squash = -0.5,
					alpha_keys = { { 0, 0.2 }, { 0.8, 0.3 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "last_land", -- 7c 0.4 s: MeteorSpawn ring burst (two flat rings, the second smaller and later), flash and chips
			dur_ms = 400,
			layers = {
				em("last_land_flash", "FLASH", "Star4", "low", 0, 120, 3.0, HOT, {
					count = 1,
					lifetime = 0.12,
					anchor = "ground",
					att_offset = { 0, 0.4, 0 },
					rot = { 0, 45 },
					alpha_keys = { { 0, 0.1 }, { 1, 1 } },
					neon = true,
				}),
				ring("last_land_ring", 0, 1.5, 8),
				ring("last_land_ring2", 100, 1.0, 5.5, { lifetime = 0.3, tier = "full" }),
				em("last_land_chips", "SPARKS", "Chip", "low", 0, 400, 0.3, { PALE, MINT, DEEP }, {
					count = 6,
					lifetime = 0.4,
					anchor = "ground",
					speed_range = { 6, 12 },
					spread = 180,
					accel = { 0, -30, 0 },
					rot = { 0, 70 },
					rot_speed = { -200, 200 },
					neon = false,
				}),
			},
		},
		{
			name = "pierce", -- capstone (moveset: pierce 3): a long bright line through up to 3 enemies with a lens flare at the arrow tip
			dur_ms = 180,
			layers = {
				em("pierce_beam", "TRAIL", "ArrowStreak", "low", 0, 180, 4.4, { MINT, MINT, DEEP }, {
					count = 1,
					lifetime = 0.18,
					att_offset = { 0, 0, 6 },
					emit_dir = "Front",
					speed_range = { 55, 60 },
					squash = -0.7,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				em("pierce_core", "TRAIL", "ThinStreak", "full", 0, 180, 3.6, { WHITE, WHITE, PALE }, {
					count = 1,
					lifetime = 0.16,
					att_offset = { 0, 0, 5.3 },
					emit_dir = "Front",
					speed_range = { 55, 60 },
					squash = -0.85,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.05 }, { 1, 1 } },
					neon = true,
				}),
				em("pierce_flare", "FLASH", "C05_LensFlare", "low", 0, 180, 2.6, HOT, {
					count = 1,
					lifetime = 0.18,
					att_offset = TIP,
					alpha_keys = { { 0, 0.15 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "W1SightRing", "low", 0, 300, 4, { PALE, MINT, DEEP }, {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("merge_sparks", "SPARKS", "Sparkle4", "low", 0, 350, 1.2, HOT, {
				count = 3,
				lifetime = 0.5,
				speed_range = { 3, 7 },
				spread = 180,
				rot = { 0, 70 },
				neon = true,
			}),
		},
	},
}

return C05
