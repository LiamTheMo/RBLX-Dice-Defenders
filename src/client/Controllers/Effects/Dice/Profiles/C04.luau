--!strict
-- C04 Venomfang (Common, World 1), schema 2, EMITTER-FIRST: look only, the server owns every number (damage, poison, kill
-- crit, mist). Source: Assets/Models/Dice/_overhaul_v3/W1/C04_Venomfang/BRIEF.md. Kit structure copied (docs/VFX_KIT_ATLAS.md
-- 2.3): KingAnt_BloodPunch01 = the hit splat (flat VelocityPerpendicular sprite, scale up, hold, fade) + smear, KingAnt_Wind02 =
-- the lane mist (smoke burst with drag + spiral + a wide low puff). Zero meshes; Common cap: 3 roles per beat, live <= 30.
-- Palette (icon): lime #ABD920 accent, body #689616, deep #456218, drip core #D6F060, glint #F2FFB5; purple only in the puff.
-- att_offset is relative to the die top: the two fang tips hang from the edge (x -2.2, y -0.6, z +-0.95; model rebuilt rotated 180 deg), the drop
-- cluster floats at the rear (0, 1.6, 1.69) (orn.json). Axis signs are checked in Studio (docs/DICE_VFX_W1_COMMONS2_TEXTURES.md).
local C04 = {}

local LIME, CORE, GLINT, BODY, DEEP, PURPLE = "#ABD920", "#D6F060", "#F2FFB5", "#689616", "#456218", "#7A4C9C"
local DROP = { CORE, LIME, DEEP }
local HOT = { GLINT, CORE, LIME }
local FADE = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } } -- transparency keys: visible, then fades out
local TIP_L, TIP_R = { -2.2, -0.6, -0.95 }, { -2.2, -0.6, 0.95 }
local CLUSTER = { -2.2, -0.5, 0 } -- between the two baked fang tips (the old drop-cluster charm is removed, O-030)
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

-- One hit beat; k grows the splat, flash and drop count with the enemy (normal 1, heavy 1.4, boss 1.9). BloodPunch01: a flat
-- goo splat that pops in (10% of its life), holds to half and fades, over a lower smear.
local function hit(sfx: string, durMs: number, k: number, drops: number)
	return {
		dur_ms = durMs,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "SoftGlow", "low", 0, 100, 2.4 * k, { GLINT, LIME }, {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 0.5, 0 },
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("hit_splat" .. sfx, "CORE", "KA_GooSplat", "full", 0, 300, 2.2 * k, { CORE, LIME, BODY }, {
				count = 1,
				lifetime = 0.3,
				speed = 0.01,
				orient = "VelocityPerpendicular",
				emit_dir = "Front",
				locked_to_part = true,
				size_keys = { { 0, 1.1 * k }, { 0.1, 1.9 * k }, { 1, 2.4 * k } },
				alpha_keys = { { 0, 1 }, { 0.1, 0.05 }, { 0.5, 0.15 }, { 1, 1 } },
				neon = false,
			}),
			em("hit_drops" .. sfx, "SPARKS", "Bubble", "low", 0, 300, 0.32 * k, DROP, {
				count = drops,
				lifetime = 0.3,
				speed_range = { 4, 8 },
				spread = 180,
				accel = { 0, -22, 0 },
				neon = false,
			}),
		},
	}
end

C04.schema = 2
C04.id = "C04"
C04.name = "Venomfang"
C04.palette = { hot = CORE, mid = LIME, cool = DEEP }
C04.beats = {
	-- Idle (<= 6 live): a venom pool seeps under the die (kit BloodPunch goo look), bubbles pop up out of it, a lime drip falls
	-- from each baked fang tip (alternating) and splats on the side face. live = 1 + 1.2 + 1.8 + 0.4.
	idle = {
		dur_ms = 1200,
		loop = true,
		layers = {
			em("idle_pool", "RING", "W1VenomPool", "low", 0, 1200, 6.6, { LIME, BODY, DEEP }, {
				rate = 0.6,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				speed = 0.01,
				emit_dir = "Top",
				att_offset = GROUND,
				size_keys = { { 0, 5.8 }, { 0.5, 6.6 }, { 1, 5.8 } },
				alpha_keys = { { 0, 1 }, { 0.3, 0.12 }, { 0.7, 0.12 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_bubble", "SPARKS", "Bubble", "full", 0, 1200, 0.3, DROP, {
				rate = 1.5,
				lifetime = 1.2,
				speed = 0.8,
				spread = 25,
				emit_dir = "Top",
				accel = { 0, 0.4, 0 },
				att_offset = { 0, -3.7, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_drip", "SPARKS", "C04_Drop", "low", 0, 1200, 0.24, DROP, {
				rate = 0.83,
				lifetime = 0.7,
				att_offset = TIP_R,
				speed = 0.01,
				accel = { 0, -9, 0 },
				alpha_keys = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_drip2", "SPARKS", "C04_Drop", "full", 600, 600, 0.2, DROP, {
				rate = 0.83,
				lifetime = 0.7,
				att_offset = TIP_L,
				speed = 0.01,
				accel = { 0, -9, 0 },
				alpha_keys = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_splat", "SMOKE-DUST", "Dust", "full", 0, 1200, 0.5, { CORE, LIME, BODY }, {
				rate = 0.83,
				lifetime = 0.45,
				att_offset = { -2.05, -1.5, 0.95 },
				emit_dir = "Left",
				speed = 0.4,
				spread = 40,
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
		},
	},
	fire = {
		-- lime flash at the left fang tip, 120 ms later at the right one; two drops fly off the right tip
		dur_ms = 330,
		layers = {
			em("fire_flash", "FLASH", "C04_FangFlash", "low", 0, 120, 1.1, HOT, {
				count = 1,
				lifetime = 0.12,
				att_offset = TIP_L,
				alpha_keys = { { 0, 0.1 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_flash2", "FLASH", "C04_FangFlash", "low", 120, 120, 1.1, HOT, {
				count = 1,
				lifetime = 0.12,
				att_offset = TIP_R,
				alpha_keys = { { 0, 0.1 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_glow", "GLOW", "SoftGlow", "full", 0, 240, 1.6, { LIME, BODY, DEEP }, {
				count = 1,
				lifetime = 0.15,
				att_offset = TIP_L,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_glow2", "GLOW", "SoftGlow", "full", 120, 210, 1.6, { LIME, BODY, DEEP }, {
				count = 1,
				lifetime = 0.15,
				att_offset = TIP_R,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_drops", "SPARKS", "Bubble", "low", 120, 200, 0.3, DROP, {
				count = 3,
				lifetime = 0.35,
				att_offset = TIP_R,
				speed_range = { 2, 5 },
				spread = 60,
				accel = { 0, -18, 0 },
				neon = false,
			}),
		},
	},
	flight = {
		-- a fang bolt with a dripping tail: CometHead + Bubble drops shed backwards; every emitter rides the bolt
		dur_ms = 150,
		layers = {
			em("flight_head", "CORE", "CometHead", "low", 0, 150, 1.2, { GLINT, CORE, LIME }, {
				count = 1,
				lifetime = 0.15,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.15 }, { 0.9, 0.2 }, { 1, 0.3 } },
				neon = false,
			}),
			em("flight_halo", "GLOW", "SoftGlow", "full", 0, 150, 2.2, { LIME, BODY, DEEP }, {
				count = 1,
				lifetime = 0.15,
				locked_to_part = true,
				alpha_keys = { { 0, 0.5 }, { 0.8, 0.6 }, { 1, 0.7 } },
				neon = true,
			}),
			em("flight_drops", "SPARKS", "Bubble", "low", 0, 150, 0.3, DROP, {
				rate = 20,
				lifetime = 0.2,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 1, 3 },
				spread = 25,
				accel = { 0, -10, 0 },
				neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 300, 1, 5),
		heavy = hit("_heavy", 330, 1.4, 6),
		boss = hit("_boss", 360, 1.9, 8),
	},
	ability = {
		{
			name = "rend", -- pip 3 second dose: a purple-green puff bursts on every hit target (0.3 s)
			dur_ms = 320,
			layers = {
				em("rend_puff", "SMOKE-DUST", "Mist", "full", 0, 300, 1.8, { PURPLE, LIME, DEEP }, {
					count = 5,
					lifetime = 0.3,
					speed_range = { 1, 3 },
					spread = 180,
					rot = { 0, 90 },
					rot_speed = { -60, 60 },
					size_keys = { { 0, 0.8 }, { 1, 1.8 } },
					alpha_keys = { { 0, 0.4 }, { 1, 1 } },
					neon = false,
				}),
				em("rend_bite", "FLASH", "C04_FangFlash", "low", 0, 200, 2.4, HOT, {
					count = 2,
					lifetime = 0.2,
					speed_range = { 0.5, 1.5 },
					spread = 180,
					rot = { -40, 40 },
					size_start = 1.0,
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "pair", -- pip 5 kill crit: the drop cluster flares white-lime for 0.25 s (the lit hold is OrnamentPlayer.SetGlow)
			dur_ms = 250,
			layers = {
				em("pair_flare", "FLASH", "Star4", "low", 0, 250, 1.0, { GLINT, CORE, LIME }, {
					count = 1,
					lifetime = 0.25,
					att_offset = CLUSTER,
					size_keys = { { 0, 0.3 }, { 0.3, 1.0 }, { 1, 0.6 } },
					alpha_keys = { { 0, 0.2 }, { 1, 1 } },
					rot = { 0, 45 },
					neon = true,
				}),
				em("pair_glow", "GLOW", "SoftGlow", "full", 0, 250, 1.1, { CORE, LIME, BODY }, {
					count = 1,
					lifetime = 0.25,
					att_offset = CLUSTER,
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = false, -- Common: no Neon, the lerp stays below ratio 2.5
				}),
			},
		},
		{
			name = "orbit", -- pip 7a lane mist (0.8 s, <= 24 particles): Wind02 = smoke burst with drag + spiral + low puff, bubbles rise
			dur_ms = 800,
			layers = {
				em("orbit_smoke", "SMOKE-DUST", "CurlSmoke1", "full", 0, 800, 3.0, { LIME, BODY, DEEP }, {
					count = 10,
					lifetime = 0.8,
					emit_dir = "Front",
					speed_range = { 14, 22 },
					drag = 4,
					spread = 25,
					rot = { -180, 180 },
					rot_speed = { -40, 40 },
					size_keys = { { 0, 1.2 }, { 0.5, 3.0 }, { 1, 3.4 } },
					alpha_keys = { { 0, 0.85 }, { 0.25, 0.6 }, { 1, 1 } },
					neon = false,
				}),
				em("orbit_spiral", "SMOKE-DUST", "Spiral", "full", 0, 800, 4.5, { PURPLE, BODY, DEEP }, {
					count = 3,
					lifetime = 0.8,
					emit_dir = "Front",
					speed_range = { 0, 6 },
					drag = 6,
					spread = 14,
					orient = "VelocityPerpendicular",
					rot_speed = { -60, 60 },
					size_keys = { { 0, 0.5 }, { 0.45, 4.5 }, { 1, 4.8 } },
					alpha_keys = { { 0, 0.6 }, { 1, 1 } },
					neon = false,
				}),
				em("orbit_bubbles", "SPARKS", "Bubble", "low", 0, 800, 0.32, DROP, {
					count = 6,
					lifetime = 0.8,
					emit_dir = "Front",
					speed_range = { 3, 10 },
					spread = 50,
					accel = { 0, 6, 0 },
					neon = false,
				}),
			},
		},
		{
			name = "orbit_motes", -- pip 7b: toxic motes at the feet of poisoned enemies while the poison lasts (play with anchor = enemy)
			dur_ms = 1000,
			loop = true,
			layers = {
				em("orbit_motes", "SPARKS", "Sparkle4", "low", 0, 1000, 0.45, { CORE, LIME, DEEP }, {
					rate = 6,
					lifetime = 0.8,
					anchor = "enemy",
					att_offset = { 0, -0.4, 0 },
					emit_dir = "Top",
					speed_range = { 0.5, 1.5 },
					spread = 60,
					rot = { 0, 70 },
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
			},
		},
	},
	status = {
		-- pip 3 poison stacks: bubbles around the poisoned enemy, one more per stack (the wiring plays this per stack)
		loop = {
			dur_ms = 1000,
			loop = true,
			layers = {
				em("status_ring", "SPARKS", "Bubble", "low", 0, 1000, 0.3, DROP, {
					rate = 3,
					lifetime = 0.9,
					anchor = "enemy",
					emit_dir = "Top",
					speed_range = { 0.2, 0.6 },
					shape = "Disc",
					shape_style = "Surface",
					accel = { 0, 1.5, 0 },
					neon = false,
					hold = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "RingThin", "low", 0, 300, 4, { CORE, LIME, DEEP }, {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("merge_sparks", "SPARKS", "Bubble", "low", 0, 350, 0.5, DROP, {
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

return C04
