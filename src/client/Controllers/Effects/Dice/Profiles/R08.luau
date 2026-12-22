--!strict
-- Bamboo: sakura flame darts, green binding leaves, and a short pink rage aura.
local B = require(script.Parent.Parent.W1CommonsBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em
local PINK, ROSE, DEEP, GREEN, LEAF = "#FFC1E4", "#E65C9E", "#A83872", "#86BC62", "#3F6B2D"
local RAMP = { PINK, ROSE, DEEP }
local GREEN_RAMP = { GREEN, LEAF, LEAF }

local function firePulse(id: string, tex: string, size: number, n: number, ground: boolean?)
	return {
		name = id, dur_ms = 400,
		layers = {
			G.flash(id .. "_flame", tex, "low", 0, size, RAMP, { light_emission = 0.35 }),
			G.burst(id .. "_leaves", "Leaf", "full", 0, 0.35, n, 6, 0.5, GREEN_RAMP, { neon = false }),
			G.ring(id .. "_ring", "RingThin", "low", 0, 350, size * 1.2, RAMP, { anchor = if ground then "ground" else nil, light_emission = 0.3 }),
		},
	}
end

local function burning(id: string, tint: { string }, life: number)
	return {
		name = id, dur_ms = 1000, loop = true,
		layers = {
			em(id .. "_flame", "GLOW", "CK_Flame", "low", 0, 1000, 1.9, tint, "easeOut", "linearOut", {
				count = 1, rate = 3, lifetime = life, speed = 0.8, emit_dir = "Top", anchor = "enemy", att_offset = { 0, 2.4, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.25, 0.15 }, { 0.75, 0.35 }, { 1, 1 } }, light_emission = 0.4, hold = true,
			}),
			em(id .. "_petals", "SPARKS", "Leaf", "full", 0, 1000, 0.45, GREEN_RAMP, "snap", "linearOut", {
				rate = 2, lifetime = 0.8, speed = 1, emit_dir = "Top", spread = 65, anchor = "enemy",
				rot_speed = { -90, 90 }, neon = false, hold = true,
			}),
		},
	}
end

return {
	schema = 2, id = "R08", name = "Bamboo",
	palette = { hot = PINK, mid = ROSE, cool = DEEP },
	muzzleOffset = { 0, 2.05, 0 },
	moveBeats = { bite = { 1 }, spark = { 2, 3 }, bloodfire = { 4, 5 }, nap = { 6 }, rage = { 7, 8 } },
	beats = {
		idle = {
			dur_ms = 2000, loop = true,
			layers = {
				em("idle_ring", "RING", "RingThin", "low", 0, 2000, 4.5, GREEN_RAMP, "snap", "linearOut", {
					rate = 0.5, lifetime = 2, speed = 0.01, orient = "VelocityPerpendicular", emit_dir = "Top",
					att_offset = { 0, -1.9, 0 }, alpha_keys = { { 0, 1 }, { 0.2, 0.55 }, { 0.8, 0.55 }, { 1, 1 } },
					hold = true, light_emission = 0.3,
				}),
				em("idle_flame", "GLOW", "CK_Flame", "low", 0, 2000, 0.8, RAMP, "easeOut", "linearOut", {
					rate = 1.5, lifetime = 1.4, emit_dir = "Top", speed = 0.7, spread = 30, att_offset = { 0, 2.05, 0 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.45 }, { 0.75, 0.6 }, { 1, 1 } }, light_emission = 0.3, hold = true,
				}),
				em("idle_leaf", "SPARKS", "Leaf", "full", 0, 2000, 0.45, GREEN_RAMP, "snap", "linearOut", {
					rate = 0.8, lifetime = 1.2, emit_dir = "Top", speed = 1, spread = 60, att_offset = { 0, 1.9, 0 },
					neon = false, hold = true,
				}),
			},
		},
		fire = {
			dur_ms = 220, layers = {
				G.flash("fire_pink", "CK_Flame", "low", 0, 1.6, RAMP, { att_offset = { 0, 2.05, 0 }, light_emission = 0.35 }),
				G.burst("fire_leaf", "Leaf", "full", 0, 0.2, 3, 4, 0.4, GREEN_RAMP, { att_offset = { 0, 2, 0 }, neon = false }),
			},
		},
		flight = {
			dur_ms = 400, layers = {
				em("fl_head", "CORE", "FlameStream", "low", 0, 400, 1.3, RAMP, "snap", "linearOut", {
					count = 1, lifetime = 0.4, speed = 0.05, orient = "VelocityParallel", emit_dir = "Front", locked_to_part = true,
					aim = true, light_emission = 0.3, alpha_keys = { { 0, 0.05 }, { 0.9, 0.15 }, { 1, 1 } },
				}),
				{ id = "fl_tail", role = "TRAIL", kind = "trail", tier = "low", start_ms = 0, dur_ms = 400,
					lifetime = 0.12, curves = { size = "linearOut", alpha = "linearOut" },
					colors = { ROSE, DEEP }, size_studs = { 0.36, 1, 1 }, count = 0 },
				em("fl_leaves", "SPARKS", "Leaf", "full", 0, 400, 0.35, GREEN_RAMP, "snap", "linearOut", {
					count = 1, rate = 8, lifetime = 0.25, speed = 0.8, emit_dir = "Back", spread = 20, neon = false,
				}),
			},
		},
		hit = { normal = firePulse("normal", "CK_Flame", 2.1, 3, true), heavy = firePulse("heavy", "CK_Flame", 2.7, 4, true), boss = firePulse("boss", "CK_Flame", 3.4, 6, true) },
		ability = {
			{
				name = "bite", dur_ms = 1500, layers = {
					G.flash("bite_jaws", "MandibleCrescent", "low", 0, 3.3, RAMP, {
						att_offset = { 0, 1.65, 0 }, speed = 6, emit_dir = "Bottom", rot = { -90, -90 },
						size_start = 3.3, light_emission = 0.35,
					}),
					G.flash("bite_lower", "MandibleCrescent", "low", 0, 3.3, RAMP, {
						att_offset = { 0, -1.65, 0 }, speed = 6, emit_dir = "Top", rot = { 90, 90 },
						size_start = 3.3, light_emission = 0.35,
					}),
					em("bite_bind", "RING", "W1WindRing", "low", 0, 1500, 3.2, GREEN_RAMP, "snap", "linearOut", {
						count = 1, rate = 0.9, lifetime = 1.1, orient = "VelocityPerpendicular", emit_dir = "Top",
						speed = 0.01, rot_speed = { 125, 125 }, anchor = "ground", alpha_keys = { { 0, 0.35 }, { 0.7, 0.45 }, { 1, 1 } }, light_emission = 0.3,
					}),
				},
			},
			{
				name = "spark", dur_ms = 550, layers = {
					G.plate("spark_ring", "FlameCrown", "low", 0, 500, 12, RAMP, 70, { anchor = "ground", light_emission = 0.35 }),
					G.burst("spark_petals", "CK_Flame", "full", 0, 0.5, 6, 7, 0.8, RAMP, { neon = false }),
				},
			},
			burning("spark_victim", RAMP, 0.8),
			{
				name = "bloodfire", dur_ms = 600, layers = {
					G.plate("bloodfire_ring", "FlameCrown", "low", 0, 600, 16, RAMP, 150, { anchor = "ground", light_emission = 0.35 }),
					G.burst("bloodfire_petals", "CK_Flame", "full", 0, 0.5, 8, 6, 1.0, RAMP, { spread = 170, light_emission = 0.3 }),
				},
			},
			burning("bloodfire_victim", { ROSE, DEEP, DEEP }, 0.9),
			{
				name = "nap", dur_ms = 1000, loop = true, layers = {
					em("nap_halo", "CORE", "DreamZz", "low", 0, 1000, 2.2, RAMP, "easeOut", "linearOut", {
						count = 1, rate = 0.7, lifetime = 1.4, att_offset = { 0, 4.0, -1.5 }, speed = 0.2, emit_dir = "Top",
						alpha_keys = { { 0, 0.25 }, { 0.3, 0.1 }, { 0.8, 0.3 }, { 1, 1 } }, light_emission = 0.4, hold = true,
					}),
					em("nap_leaf", "SPARKS", "Leaf", "full", 0, 1000, 0.45, GREEN_RAMP, "snap", "linearOut", {
						rate = 1, lifetime = 1.2, speed = 0.4, emit_dir = "Top", att_offset = { 0, 2, 0 }, neon = false, hold = true,
					}),
				},
			},
			{
				name = "rage", dur_ms = 1000, loop = true, layers = {
					em("rage_flame", "GLOW", "FlameCrown", "low", 0, 1000, 4.5, RAMP, "easeOut", "linearOut", {
						rate = 2, lifetime = 1, att_offset = { 0, 1.8, 0 }, speed = 0.6, emit_dir = "Top",
						alpha_keys = { { 0, 0.7 }, { 0.3, 0.3 }, { 0.8, 0.45 }, { 1, 1 } }, light_emission = 0.35, hold = true,
					}),
					em("rage_leaf", "SPARKS", "Leaf", "full", 0, 1000, 0.6, GREEN_RAMP, "snap", "linearOut", {
						rate = 3, lifetime = 1, speed = 2, emit_dir = "Top", spread = 90, att_offset = { 0, 2, 0 }, neon = false, hold = true,
					}),
				},
			},
			burning("rage_victim", { PINK, ROSE, DEEP }, 1.0),
		},
		status = {
			start = { dur_ms = 300, layers = { G.burst("slow_leaf", "Leaf", "low", 0, 0.25, 3, 3, 0.4, GREEN_RAMP, { neon = false }) } },
			loop = {
				dur_ms = 1000, loop = true, layers = {
					em("slow_ring", "RING", "RingThin", "low", 0, 1000, 2.8, GREEN_RAMP, "snap", "linearOut", {
						rate = 1, lifetime = 1, orient = "VelocityPerpendicular", speed = 0.01, emit_dir = "Top", anchor = "ground",
						alpha_keys = { { 0, 0.85 }, { 0.5, 0.55 }, { 1, 0.85 } }, hold = true, neon = false,
					}),
				},
			},
			stop = { dur_ms = 220, layers = { G.burst("slow_release", "Leaf", "low", 0, 0.2, 2, 2, 0.4, GREEN_RAMP, { neon = false }) } },
		},
		merge = G.merge("r08", "R", { ramp = RAMP, glint = PINK, ring = "FangRing", mote = "Leaf" }),
		summon = G.summon("r08", "R", { ramp = RAMP, mote = "Leaf" }),
	},
}
