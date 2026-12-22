--!strict
-- Manacite: a violet gate crystal gathering mana from kills and discharging it.
-- The emitters borrow the reference kit's contracting mana rings, converging
-- traces, and layered impact shapes. All sizes are authored for a 4-stud die.
local B = require(script.Parent.Parent.W1CommonsBuild)
local em = B.em
local C01 = {}

local ACC, BODY, DEEP, GLOW, GLINT = "#C77EF8", "#AA54F4", "#531F81", "#D9A6FB", "#ECD5F9"
local HOT = { GLINT, GLOW, ACC }
local RAMP = { GLOW, BODY, DEEP }
local ORN = { -1.42, 2.46, 1.46 } -- centre of the actual Manacite OrnGlow mesh
local FLOOR = { 0, -1.9, 0 }

local function ring(
	id: string,
	texture: string,
	at: number,
	life: number,
	from: number,
	to: number,
	offset: { number }?,
	tier: string?
)
	return em(id, "RING", texture, tier or "low", at, math.floor(life * 1000), to, RAMP, "outCubic", "linearOut", {
		count = 1,
		lifetime = life,
		size_keys = { { 0, from }, { 0.65, from + (to - from) * 0.82 }, { 1, to } },
		alpha_keys = { { 0, 1 }, { 0.12, 0.12 }, { 0.65, 0.32 }, { 1, 1 } },
		speed = 0.01,
		orient = "VelocityPerpendicular",
		emit_dir = "Top",
		att_offset = offset,
		neon = true,
	})
end

local function flare(id: string, at: number, life: number, size: number, offset: { number }?)
	return em(id, "FLASH", "Star4", "low", at, math.floor(life * 1000), size, HOT, "easeOut", "decay", {
		count = 1,
		lifetime = life,
		size_keys = { { 0, size * 0.38 }, { 0.16, size }, { 1, size * 0.27 } },
		alpha_keys = { { 0, 0.23 }, { 0.22, 0.08 }, { 1, 1 } },
		att_offset = offset,
		neon = true,
	})
end

-- Three fixed attachment origins and their inward angles create genuine
-- convergence even when the effect rides a tiny invisible carrier.
local function influx(
	id: string,
	role: string,
	texture: string,
	tier: string,
	x: number,
	z: number,
	rx: number,
	rz: number,
	count: number,
	size: number
)
	return em(id, role, texture, tier, 0, 400, size, HOT, "linearOut", "linearOut", {
		count = count,
		lifetime = 0.4,
		speed = 6,
		spread = 4,
		emit_dir = "Bottom",
		orient = "VelocityParallel",
		att_offset = { ORN[1] + x, ORN[2] + 2.08, ORN[3] + z },
		att_angles = { rx, 0, rz },
		size_keys = { { 0, size * 0.3 }, { 0.25, size }, { 1, size * 0.12 } },
		alpha_keys = { { 0, 1 }, { 0.15, 0.08 }, { 0.85, 0.12 }, { 1, 1 } },
		neon = true,
	})
end

local function fragments(id: string, count: number, k: number)
	return em(id, "SPARKS", "CrystalShard", "full", 0, 350, 0.5 * k, { ACC, BODY, DEEP }, "snap", "linearOut", {
		count = count,
		lifetime = 0.35,
		speed_range = { 7, 14 },
		spread = 150,
		drag = 5,
		accel = { 0, -22, 0 },
		rot = { -90, 90 },
		rot_speed = { -180, 180 },
		size_keys = { { 0, 0.5 * k }, { 0.5, 0.4 * k }, { 1, 0.05 * k } },
		alpha_keys = { { 0, 0 }, { 0.6, 0.12 }, { 1, 1 } },
		light_emission = 0.2,
		neon = false,
	})
end

local function hit(sfx: string, k: number, chips: number)
	return {
		dur_ms = 400,
		layers = {
			flare("hit_star" .. sfx, 0, 0.18, 2.8 * k),
			fragments("hit_chips" .. sfx, chips, k),
			ring("hit_ring" .. sfx, "RingThin", 0, 0.32, 0.8 * k, 2.5 * k),
		},
	}
end

function C01.bonusText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	return ("+%d%%"):format(math.floor((mult - 1) * 100 + 0.5))
end

C01.schema = 2
C01.id = "C01"
C01.name = "Manacite"
C01.palette = { hot = GLINT, mid = ACC, cool = DEEP }
C01.muzzleOffset = ORN
C01.moveBeats = { splash = { 1, 2 }, fill = { 3 }, fillBig = { 4 }, overflow = { 5, 6 } }
C01.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_floor", "RING", "RingThin", "low", 0, 2400, 4.4, { ACC, BODY, DEEP }, "snap", "linearOut", {
				rate = 0.5,
				lifetime = 2,
				speed = 0.01,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				att_offset = FLOOR,
				size_start = 4.2,
				alpha_keys = { { 0, 1 }, { 0.25, 0.78 }, { 0.75, 0.78 }, { 1, 1 } },
				light_emission = 0.25,
				hold = true,
			}),
			-- One soft diamond lifts from the actual crystal, waxes and fades.
			em("idle_mote", "SPARKS", "ManaMote", "low", 0, 2400, 0.5, RAMP, "linearOut", "linearOut", {
				rate = 0.67,
				lifetime = 1.2,
				speed = 0.8,
				spread = 13,
				emit_dir = "Top",
				att_offset = ORN,
				size_keys = { { 0, 0.12 }, { 0.28, 0.5 }, { 1, 0.2 } },
				alpha_keys = { { 0, 1 }, { 0.28, 0.12 }, { 0.75, 0.32 }, { 1, 1 } },
				hold = true,
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			flare("fire_flare", 0, 0.13, 1.7, ORN),
			em("fire_bloom", "GLOW", "SoftGlow", "low", 0, 160, 2.4, RAMP, "linearOut", "linearOut", {
				count = 1,
				lifetime = 0.16,
				att_offset = ORN,
				size_keys = { { 0, 0.6 }, { 0.22, 2.4 }, { 1, 1.3 } },
				alpha_keys = { { 0, 0.48 }, { 0.25, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_chips", "SPARKS", "ManaMote", "full", 0, 200, 0.24, HOT, "snap", "linearOut", {
				count = 3,
				lifetime = 0.17,
				speed = 5,
				spread = 65,
				att_offset = ORN,
				emit_dir = "Top",
				neon = true,
			}),
		},
	},
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CrystalShard", "low", 0, 400, 1.2, RAMP, "snap", "linearOut", {
				count = 1,
				rate = 24,
				lifetime = 0.12,
				speed = 0.01,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				size_keys = { { 0, 1.2 }, { 1, 1.2 } },
				alpha_keys = { { 0, 0.05 }, { 0.8, 0.05 }, { 1, 1 } },
				light_emission = 0.35,
			}),
			-- The actual carrier ribbon follows the shot at its true flight speed.
			{
				id = "fl_tail",
				role = "TRAIL",
				kind = "trail",
				tier = "low",
				start_ms = 0,
				dur_ms = 400,
				curves = { size = "linearOut", alpha = "linearOut" },
				colors = { ACC, DEEP },
				size_studs = { 0.65, 1, 1 },
				count = 0,
				lifetime = 0.11,
			},
			em("fl_motes", "SPARKS", "ManaMote", "full", 0, 400, 0.3, HOT, "linearOut", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.18,
				speed = 0.6,
				spread = 14,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.35 },
				aim = true,
				size_keys = { { 0, 0.3 }, { 1, 0.04 } },
				alpha_keys = { { 0, 0.05 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = { normal = hit("", 1, 6), heavy = hit("_heavy", 1.25, 8), boss = hit("_boss", 1.7, 10) },
	ability = {
		{
			name = "splash_charge",
			dur_ms = 560,
			layers = {
				ring("chg_ground", "W1ManaRing", 0, 0.48, 5, 0.8, FLOOR),
				influx("chg_needles_left", "GLOW", "Streak", "low", -1.2, 0, 0, 30, 3, 0.9),
				influx("chg_needles_right", "GLOW", "Streak", "full", 1.2, 0, 0, -30, 3, 0.9),
				influx("chg_needles_front", "GLOW", "Streak", "full", 0, -1.2, -30, 0, 3, 0.9),
				flare("chg_flare", 380, 0.15, 2.7, ORN),
			},
		},
		{
			name = "splash",
			dur_ms = 800,
			layers = {
				ring("blast_ring", "Shockwave", 0, 0.4, 1.5, 8),
				ring("blast_plate", "W1ManaRing", 150, 0.65, 6.0, 7.5, nil, "full"),
				fragments("blast_chips", 10, 1.2),
				B.decal("blast_crack", "Crack", "low", 800, 7, 7, ACC),
			},
		},
		{
			name = "fill",
			dur_ms = 400,
			layers = {
				em("fill_mote", "GLOW", "ManaMote", "low", 0, 350, 0.45, HOT, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.35,
					speed = 6,
					spread = 0,
					emit_dir = "Bottom",
					att_offset = { ORN[1], ORN[2] + 2.1, ORN[3] },
					alpha_keys = { { 0, 1 }, { 0.18, 0.1 }, { 0.88, 0.12 }, { 1, 1 } },
					neon = true,
				}),
				flare("fill_glint", 250, 0.15, 0.9, ORN),
			},
		},
		{
			name = "fill_big",
			dur_ms = 650,
			layers = {
				-- Three streams converge separately onto the crystal tip.
				influx("fb_mote_left", "TRAIL", "ManaMote", "low", -1.2, 0, 0, 30, 1, 0.55),
				influx("fb_mote_right", "TRAIL", "ManaMote", "full", 1.2, 0, 0, -30, 1, 0.55),
				influx("fb_mote_front", "TRAIL", "ManaMote", "full", 0, -1.2, -30, 0, 1, 0.55),
				ring("fb_ring", "RingDash", 280, 0.3, 1, 2.4, ORN, "full"),
				flare("fb_pulse", 380, 0.27, 2.1, ORN),
			},
		},
		{
			name = "overflow_cast",
			dur_ms = 300,
			layers = {
				ring("oc_ring", "W1ManaRing", 0, 0.25, 2, 6, FLOOR),
				flare("oc_flash", 0, 0.18, 3.2, ORN),
				em("oc_glow", "GLOW", "SoftGlow", "full", 0, 260, 2.8, RAMP, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.26,
					size_start = 1.2,
					att_offset = ORN,
					alpha_keys = { { 0, 0.34 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "overflow",
			dur_ms = 400,
			layers = {
				em("sw_sheet", "TRAIL", "StreakClean", "low", 0, 300, 4.5, RAMP, "linearOut", "linearOut", {
					count = 1,
					rate = 14,
					lifetime = 0.3,
					speed = 75,
					spread = 2,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					size_keys = { { 0, 4.5 }, { 0.4, 3.8 }, { 1, 0.4 } },
					alpha_keys = { { 0, 0.18 }, { 0.55, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				em("sw_sparks", "SPARKS", "ManaMote", "full", 0, 300, 0.5, HOT, "linearOut", "linearOut", {
					rate = 30,
					lifetime = 0.3,
					speed_range = { 65, 74 },
					spread = 8,
					emit_dir = "Front",
					rot = { 0, 90 },
					neon = true,
				}),
				B.light("sw_light", "low", 0, 250, 16, 4, ACC),
			},
		},
	},
	merge = B.merge("c01", RAMP, GLINT, "ManaMote", "W1ManaRing"),
	summon = B.summon("c01", RAMP, "ManaMote", "CrystalShard"),
}

return C01
