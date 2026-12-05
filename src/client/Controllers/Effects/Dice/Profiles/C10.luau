--!strict
-- C10 Shackle, schema 2 (look only; the server owns every number, incl. the root chance and window). Source:
-- _work_vfx\dice\C10\study.json (W-030..W-054) rebuilt EMITTER-FIRST (W-155/W-176): zero meshes, no clip. The bolt head
-- and chain are HardGlow + ChainLink emitters, the root cuff is an upright RingDash + inward ChainLink flow, the timer is
-- a shrinking ArcCircle emitter, the disc / cracked-link mark are decals. Common cap: 3 roles per beat (same-role
-- emitters = one layer, W-078), <= 6 emitters, live <= 30. Not expressible: a per-emitter speed range; the exact
-- "8%" chance (badge text is static: DiceWiring would need to pass Rc), a mark that lasts to death (decal <= beat dur).
local C10 = {}

local PALE, LIME, GREEN, DEEP = "#C4F08C", "#9BE564", "#4F8F3C", "#3F6B4F"
local SHI, STEEL, SDARK = "#CFD1CF", "#B8B8B8", "#5E625E"
local SMOKE, SMID, SDK = "#C9C9C4", "#8E908C", "#4A4D4A"

local function curves(size: string, alpha: string)
	return { size = size, alpha = alpha }
end

-- One emitter layer. o = extra fields (count, rate, lifetime, speed_range, spread, squash, rot, orient, neon ...).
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

local LIMER = { PALE, LIME, GREEN } -- lime body: pale, mid, dark (never white)
local STEELR = { SHI, STEEL, SDARK } -- steel body
local DARKSTEEL = { STEEL, SDARK, SDARK } -- chain bits trailing behind: no pale colour
local DUSTY = { SMOKE, SMID, SDK } -- smoke: light over a dark underlayer
local FLASH = { SHI, STEEL } -- hit flash (steel, not white)
local LIMEGLOW = { LIME, GREEN, GREEN }

-- Impact: steel flash + lime ripple, streak spikes, shed chain links, short dust. k grows the whole hit.
local function hit(sfx: string, durMs: number, k: number, spikes: number, links: number, dust: number, speed: number)
	return {
		dur_ms = durMs,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "SoftGlow", "low", 0, 60, 2.2 * k, FLASH, "easeOut", "decay", {
				count = 1,
				lifetime = 0.14,
				neon = true,
			}),
			em("hit_ring" .. sfx, "FLASH", "Ripple", "full", 0, 220, 2.6 * k, LIMER, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.22,
				att_offset = { 0, 1, 0 },
				neon = true,
			}),
			em("hit_spikes" .. sfx, "SPARKS", "Streak", "low", 0, 300, 1.6 * k, STEELR, "linearOut", "linearOut", {
				count = spikes,
				lifetime = 0.22,
				speed_range = { speed * 0.55, speed }, -- lengths vary across the burst
				spread = 180,
				squash = -0.6,
				orient = "VelocityParallel",
				neon = true,
			}),
			em("hit_links" .. sfx, "SPARKS", "ChainLink", "full", 0, 300, 0.9 * k, DARKSTEEL, "snap", "linearOut", {
				count = links,
				lifetime = 0.3,
				speed_range = { speed * 0.3, speed * 0.7 },
				spread = 180,
				accel = { 0, -12, 0 },
				drag = 2,
				rot = { 0, 360 },
				rot_speed = { -300, 300 },
				neon = false,
			}),
			em(
				"hit_smoke_dust" .. sfx,
				"SMOKE-DUST",
				"Smoke1",
				"low",
				80,
				300,
				1.0 * k,
				DUSTY,
				"outExpo",
				"linearOut",
				{
					count = dust,
					lifetime = 0.3,
					speed_range = { 0.3, 1.2 },
					spread = 180,
					size_keys = { { 0, 0.6 * k }, { 1, 1.0 * k } },
					neon = false,
				}
			),
		},
	}
end

C10.schema = 2
C10.id = "C10"
C10.name = "Shackle"
C10.palette = { hot = PALE, mid = LIME, cool = DEEP }
C10.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			-- lime glow breathing on the top face, a slow dashed chain ring, rare steel link motes
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2000, 3.0, LIMEGLOW, "easeOut", "snap", {
				rate = 4,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 1 }, { 0.4, 0.45 }, { 1, 1 } },
				neon = false,
			}),
			em("idle_ring", "RING", "RingDash", "low", 0, 2000, 1.7, { LIME, GREEN, DEEP }, "outCubic", "linearOut", {
				rate = 3,
				lifetime = 2,
				size_start = 1.2,
				rot = { 11, 37 },
				rot_speed = { 40, 70 },
				orient = "VelocityPerpendicular",
				upright = true,
				speed = 0.01,
				spread = 0,
				att_offset = { 0, 0.8, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_links", "SPARKS", "ChainLink", "full", 0, 2000, 0.7, DARKSTEEL, "pulse", "pulse", {
				rate = 3,
				lifetime = 0.9,
				speed = 0.5,
				spread = 90,
				rot = { 0, 360 },
				rot_speed = { -90, 90 },
				neon = false,
			}),
		},
	},
	fire = {
		dur_ms = 260,
		layers = {
			-- lime cuff ring tightens on the face, then steel slivers + links leave the muzzle
			em("fire_glow_charge", "GLOW", "RingThick", "low", 0, 100, 4.5, LIMER, "easeOut", "linearOut", {
				count = 1,
				size_studs = { 0.4, 1.3, 2.2 },
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.35 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_glow", "GLOW", "SoftGlow", "full", 0, 130, 3.6, LIMEGLOW, "easeOut", "decay", {
				count = 2,
				lifetime = 0.13,
				alpha_keys = { { 0, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_sparks_muzzle", "SPARKS", "Streak", "low", 120, 130, 1.2, STEELR, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.14,
				speed_range = { 9, 15 },
				spread = 25,
				emit_dir = "Front",
				squash = -0.6,
				orient = "VelocityParallel",
				neon = true,
			}),
			em("fire_links", "SPARKS", "ChainLink", "full", 120, 130, 0.8, DARKSTEEL, "snap", "linearOut", {
				count = 3,
				lifetime = 0.13,
				speed_range = { 4, 8 },
				spread = 40,
				emit_dir = "Front",
				rot = { 0, 360 },
				rot_speed = { -250, 250 },
				neon = false,
			}),
		},
	},
	flight = {
		dur_ms = 400,
		layers = {
			-- steel bolt head + lime halo ride the projectile; a chain of links and an aimed lime streak trail behind
			em(
				"flight_head_chain",
				"CORE",
				"SoftGlow",
				"low",
				0,
				400,
				2.0,
				{ LIME, GREEN, GREEN }, -- soft lime orb, not a grey disc
				"snap",
				"linearOut",
				{
					rate = 30,
					lifetime = 0.2,
					locked_to_part = true,
					squash = 0,
					alpha_keys = { { 0, 0.35 }, { 0.7, 0.5 }, { 1, 1 } }, -- no white hot spot
					neon = false,
				}
			),
			em("flight_halo", "CORE", "SoftGlow", "full", 0, 400, 2.0, LIMEGLOW, "snap", "linearOut", {
				rate = 18,
				lifetime = 0.25,
				locked_to_part = true,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_chain", "TRAIL", "ChainLink", "full", 0, 400, 2.0, DARKSTEEL, "snap", "linearOut", {
				rate = 18,
				lifetime = 0.25,
				locked_to_part = true,
				emit_dir = "Back", -- links hang right behind the head
				speed_range = { 2, 4 },
				spread = 20,
				size_keys = { { 0, 2.0 }, { 1, 1.0 } },
				rot = { 0, 360 },
				rot_speed = { -200, 200 },
				neon = false,
			}),
			em(
				"flight_streak",
				"TRAIL",
				"Streak",
				"low",
				0,
				400,
				3.2,
				{ LIME, GREEN, DEEP },
				"linearOut",
				"linearOut",
				{
					rate = 30,
					lifetime = 0.3,
					speed_range = { 0.5, 1.5 },
					spread = 5,
					squash = -0.5,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Back",
					alpha_keys = { { 0, 0.25 }, { 1, 1 } },
					neon = true,
				}
			),
			em("flight_shed", "SPARKS", "ChainLink", "full", 0, 400, 1.0, DARKSTEEL, "snap", "linearOut", {
				rate = 12,
				lifetime = 0.2,
				emit_dir = "Back",
				speed_range = { 1, 3 },
				spread = 40,
				rot = { 0, 360 },
				rot_speed = { -300, 300 },
				neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 400, 1, 8, 4, 2, 15),
		heavy = hit("_heavy", 450, 1.4, 11, 5, 3, 12),
		boss = hit("_boss", 500, 2.6, 14, 6, 3, 11),
	},
	ability = {
		{
			-- root: a lime cuff contracts on the enemy (dashed ring + links flowing inward), holds, then the links snap.
			name = "root",
			dur_ms = 1800,
			layers = {
				em("proc_wrap", "RING", "RingDash", "low", 0, 450, 4.6, LIMER, "easeIn", "linearOut", {
					count = 1,
					lifetime = 0.45,
					rot = { 11, 37 },
					rot_speed = { 90, 180 },
					orient = "VelocityPerpendicular",
					upright = true,
					speed = 0.01,
					spread = 0,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("proc_wrap_links", "RING", "ChainLink", "full", 0, 400, 0.9, DARKSTEEL, "snap", "linearOut", {
					count = 8,
					lifetime = 0.4,
					speed_range = { 5, 8 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 0.8, 0 },
					rot = { 0, 360 },
					rot_speed = { -200, 200 },
					neon = false,
				}),
				em("proc_wrap_glow", "RING", "SoftGlow", "full", 0, 500, 3.4, LIMEGLOW, "easeOut", "snap", {
					count = 2,
					lifetime = 0.5,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				em("proc_snap", "SPARKS", "ChainLink", "low", 1550, 220, 1.0, LIMER, "snap", "linearOut", {
					count = 4,
					lifetime = 0.22,
					speed_range = { 5, 10 },
					spread = 180,
					rot = { 0, 360 },
					rot_speed = { -400, 400 },
					neon = true,
				}),
				em("proc_snap_glints", "SPARKS", "Sparkle4", "full", 1550, 220, 0.9, LIMER, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.22,
					speed_range = { 3, 8 },
					spread = 180,
					rot = { 0, 70 },
					neon = true,
				}),
				{
					id = "proc_badge",
					role = "BADGE",
					kind = "badge",
					tier = "full",
					texture = "FxTex_BadgePlate",
					start_ms = 0,
					dur_ms = 600,
					curves = curves("backOut", "snap"),
					alpha_keys = { { 0, 0.1 }, { 0.85, 0.1 }, { 1, 1 } },
					colors = { SHI, DEEP },
					size_studs = { 2.4, 2.4, 2.4 },
					text = "8%", -- static; the server chance is not wired
					count = 0,
					anchor = "enemy",
				},
			},
		},
	},
	status = {
		-- Held root (DiceWiring plays status.start on Rt): dark disc under a spinning dashed chain ring and a shrinking arc timer.
		start = {
			dur_ms = 1550,
			layers = {
				{
					id = "status_disc",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_HardGlow",
					start_ms = 0,
					dur_ms = 1550,
					curves = curves("outCubic", "snap"),
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					colors = { DEEP },
					size_studs = { 2.2, 1, 2.2 },
					count = 0,
					anchor = "ground",
				},
				em(
					"status_ring",
					"RING",
					"RingDash",
					"low",
					0,
					1550,
					2.0,
					{ LIME, GREEN, DEEP },
					"outCubic",
					"linearOut",
					{
						rate = 3,
						lifetime = 2,
						size_start = 1.6,
						rot = { 11, 37 },
						rot_speed = { -70, -40 },
						orient = "VelocityPerpendicular",
						upright = true,
						speed = 0.01,
						spread = 0,
						att_offset = { 0, 0.8, 0 },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
						neon = true,
					}
				),
				em("status_links", "RING", "ChainLink", "full", 0, 1550, 0.7, DARKSTEEL, "pulse", "pulse", {
					rate = 4,
					lifetime = 0.9,
					speed_range = { 0.4, 1 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 0.8, 0 },
					rot = { 0, 360 },
					rot_speed = { -120, 120 },
					neon = false,
				}),
				em(
					"status_timer",
					"GLOW",
					"ArcCircle",
					"full",
					0,
					1550,
					2.0,
					{ LIME, LIME, GREEN },
					"linearOut",
					"linearOut",
					{
						count = 1,
						lifetime = 1.5, -- the arc shrinks over the 1.5 s root
						rot = { 11, 37 },
						rot_speed = { 30, 50 },
						orient = "VelocityPerpendicular",
						upright = true,
						speed = 0.01,
						spread = 0,
						att_offset = { 0, 1.1, 0 },
						alpha_keys = { { 0, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
						neon = true,
					}
				),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 1550, 3.0, LIMEGLOW, "easeOut", "snap", {
					rate = 4,
					lifetime = 1.6,
					size_start = 2,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 1 }, { 0.4, 0.5 }, { 1, 1 } },
					neon = false,
				}),
			},
		},
		-- Root ends: the cracked link stays on the ground (a short decal; the study mark lasts to death), lime ticks pop.
		stop = {
			dur_ms = 2500,
			layers = {
				{
					id = "status_mark",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_ChainLink",
					start_ms = 0,
					dur_ms = 2500,
					curves = curves("outCubic", "snap"),
					colors = { GREEN },
					size_studs = { 2.4, 1, 2.4 },
					count = 0,
					anchor = "ground",
				},
				em("status_ticks", "SPARKS", "Sparkle4", "full", 0, 300, 0.8, LIMER, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.3,
					speed_range = { 1.5, 4 },
					spread = 70,
					emit_dir = "Top",
					att_offset = { 0, 0.9, 0 },
					rot = { 0, 70 },
					neon = true,
				}),
			},
		},
		-- Mark that lasts until the enemy dies (design sec. 7): a cracked link floats beside the enemy. DiceWiring plays this after the root ends (status.stop), loops it on the enemy, cancels at death.
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				em("status_mark_link", "SPARKS", "ChainLink", "low", 0, 2000, 0.9, LIMER, "pulse", "pulse", {
					count = 1,
					rate = 3,
					lifetime = 1.2,
					speed = 0.01,
					spread = 0,
					att_offset = { 0.9, 1.4, 0 },
					rot = { 20, 50 },
					rot_speed = { -20, 20 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				em("status_mark_glints", "SPARKS", "Sparkle4", "full", 0, 2000, 0.6, LIMER, "linearOut", "linearOut", {
					count = 1,
					rate = 4,
					lifetime = 0.8,
					speed_range = { 1, 2 },
					spread = 60,
					emit_dir = "Top",
					att_offset = { 0.9, 1.4, 0 },
					rot = { 10, 70 },
					neon = true,
				}),
				em("status_mark_glow", "GLOW", "SoftGlow", "full", 0, 2000, 1.4, LIMEGLOW, "easeOut", "snap", {
					count = 1,
					rate = 3,
					lifetime = 1.2,
					size_start = 1.0,
					att_offset = { 0.9, 1.4, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 400,
		layers = {
			em("merge_ring", "RING", "RingThin", "low", 0, 350, 5.0, STEELR, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 1.6, 0 },
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_dash", "RING", "RingDash", "full", 0, 350, 3.4, LIMER, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.35,
				rot = { 11, 37 },
				rot_speed = { 90, 300 },
				att_offset = { 0, 1.3, 0 },
				neon = true,
			}),
			em("merge_stars", "SPARKS", "Star4", "low", 0, 300, 0.7, LIMER, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.3,
				speed_range = { 3, 7 },
				spread = 180,
				rot = { 0, 70 },
				neon = true,
			}),
			em("merge_links", "SPARKS", "ChainLink", "full", 0, 350, 0.8, DARKSTEEL, "snap", "linearOut", {
				count = 4,
				lifetime = 0.3,
				speed_range = { 2, 5 },
				spread = 180,
				rot = { 0, 360 },
				rot_speed = { -300, 300 },
				neon = false,
			}),
			em("merge_glow", "GLOW", "SoftGlow", "full", 0, 300, 3.0, LIMEGLOW, "easeOut", "decay", {
				count = 1,
				lifetime = 0.3,
				alpha_keys = { { 0, 0.5 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			-- two pairs of steel links drop and settle, then lime glints; a lime ring settles flat on the cell
			em("summon_links", "CORE", "ChainLink", "low", 0, 250, 1.4, STEELR, "snap", "linearOut", {
				count = 2,
				lifetime = 0.3,
				speed_range = { 0.5, 2 },
				spread = 20,
				emit_dir = "Bottom",
				att_offset = { 0, 2.5, 0 },
				accel = { 0, -18, 0 },
				rot = { -25, 25 },
				rot_speed = { -80, 80 },
				neon = false,
			}),
			em("summon_links2", "CORE", "ChainLink", "full", 40, 250, 1.1, DARKSTEEL, "snap", "linearOut", {
				count = 2,
				lifetime = 0.3,
				speed_range = { 0.5, 2 },
				spread = 20,
				emit_dir = "Bottom",
				att_offset = { 0, 2.1, 0 },
				accel = { 0, -18, 0 },
				rot = { 20, 60 },
				rot_speed = { -80, 80 },
				neon = false,
			}),
			em("summon_glint", "SPARKS", "Sparkle4", "low", 300, 150, 0.9, LIMER, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.25,
				speed_range = { 2, 6 },
				spread = 180,
				rot = { 0, 70 },
				neon = true,
			}),
			em("summon_glow", "GLOW", "RingThick", "full", 0, 300, 3.2, LIMER, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.1, 0 },
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

return C10
