--!strict
-- R05 Beacon (Rare), schema 2, EMITTER-FIRST (W-155/W-180): look only, the server owns every number. Source:
-- _work_vfx\dice\R05\study.json + emitter_build.md. Zero meshes, no clip: the boost orb is a HardGlow head + SoftGlow halo,
-- strands are Streak lanes, hit/merge/summon rings are RingThin/Ripple, the mast is a rising Spike lance, link bars are
-- beams, the neighbour halo is a flat HaloRing decal under an upright ring emitter. Gold ramps never contain white.
-- Rare cap: 4 layers per beat (emitters of one role are one layer), <= 6 emitters, live <= 60. Screen layers are refused for
-- Rare, so the study's `nudge` is dropped (dicevfxprofiles.spec). Link beats are client-only (DiceWiring.beaconLinks):
--   ability[1] links_activate (once per neighbour, ctx.cf = neighbour, from/to = the two dice parts)
--   ability[2] aura_pre (hold on the Beacon while the aura applies)   ability[3] links_sustain (replayed each LINK_REPLAY_MS)
--   status.start / loop / stop = the halo on a linked neighbour.
local R05 = {}

local PALE, HI, GOLD, AMBER, DEEP = "#FFF1A8", "#FFE066", "#FFC400", "#D17A00", "#8A5100"
local RAMP = { HI, GOLD, AMBER } -- body: pale gold, gold, amber (no white)
local GLINT = { PALE, HI, GOLD }
local DARKER = { GOLD, AMBER, DEEP }

R05.MAX_LINKS = 4 -- orthogonal neighbours
R05.LINK_BEAM_MS = 1100
R05.LINK_REPLAY_MS = 1000 -- 100 ms overlap hides the seam between sustain beams

-- How many link sets to draw: only occupied neighbour cells the server aura applies to, never more than 4.
function R05.linkCount(n: number?): number
	if type(n) ~= "number" or n < 1 then
		return 0
	end
	return math.min(math.floor(n), R05.MAX_LINKS)
end

-- One emitter layer. o = extra fields (count, rate, lifetime, speed, spread, squash, rot, *_keys, orient, neon, ...).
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
): { [string]: any }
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

-- A beam / decal layer (kind other than emitter).
local function plain(
	id: string,
	role: string,
	kind: string,
	tier: string,
	dur: number,
	size: { number },
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: { [string]: any }?
): { [string]: any }
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = kind,
		tier = tier,
		start_ms = 0,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = size,
		count = 0,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

-- Impact: soft flash, gold core ball, unequal streak burst, camera-facing ring pair. k grows the whole hit.
local function hit(sfx: string, durMs: number, k: number, sparks: number, speed: number)
	local ringDur = durMs - 100
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_flash" .. sfx,
				"FLASH",
				"SoftGlow",
				"low",
				0,
				80,
				3.6 * k,
				{ PALE, HI, GOLD },
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.14,
					neon = true,
				}
			),
			em(
				"hit_core" .. sfx,
				"CORE",
				"SoftGlow",
				"low",
				0,
				300,
				1.4 * k,
				{ HI, GOLD, AMBER },
				"outCubic",
				"linearOut",
				{
					count = 2,
					lifetime = 0.3,
					spread = 180,
					speed_range = { 0.3, 1.2 },
					squash = 0,
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.6 }, { 1, 1 } },
					neon = false,
				}
			),
			em("hit_sparks" .. sfx, "SPARKS", "Streak", "low", 0, 250, 1.6 * k, RAMP, "linearOut", "linearOut", {
				count = sparks,
				lifetime = 0.25,
				speed_range = { speed * 0.6, speed },
				spread = 180,
				squash = 0.5,
				orient = "VelocityParallel",
				drag = 4,
				rot = { 0, 90 },
				neon = true,
			}),
			em(
				"hit_ring" .. sfx,
				"RING",
				"RingThin",
				"full",
				100,
				ringDur,
				3.8 * k,
				{ HI, GOLD, AMBER },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.2 + 0.05 * (k - 1) * 2,
					att_offset = { 0, 1, 0 },
					neon = true,
				}
			),
			em("hit_ring2" .. sfx, "RING", "Ripple", "full", 100, ringDur, 2.6 * k, GLINT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1, 0 },
				neon = true,
			}),
		},
	}
end

R05.schema = 2
R05.id = "R05"
R05.name = "Beacon"
R05.palette = { hot = HI, mid = GOLD, cool = AMBER }
R05.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2000, 3.0, { GOLD, GOLD, AMBER }, "easeOut", "snap", {
				rate = 4,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 0.9 }, { 0.4, 0.5 }, { 1, 1 } },
				neon = false,
			}),
			em("idle_halo", "GLOW", "SoftGlow", "full", 0, 2000, 4.6, { HI, GOLD, AMBER }, "easeOut", "snap", {
				rate = 3,
				lifetime = 2,
				size_start = 3,
				alpha_keys = { { 0, 1 }, { 0.5, 0.75 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_motes", "SPARKS", "Ember", "low", 0, 2000, 0.5, { HI, GOLD, AMBER }, "linearOut", "linearOut", {
				rate = 4,
				lifetime = 0.9,
				speed_range = { 0.8, 1.8 },
				spread = 40,
				emit_dir = "Top",
				neon = true,
			}),
			em("idle_ring", "RING", "RingThin", "full", 0, 2000, 3.6, { GOLD, AMBER, DEEP }, "outCubic", "linearOut", {
				rate = 3,
				lifetime = 1.6,
				orient = "VelocityPerpendicular",
				upright = true,
				speed = 0.01,
				spread = 0,
				att_offset = { 0, 0.4, 0 },
				alpha_keys = { { 0, 0.65 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 120,
		layers = {
			em("fire_core", "CORE", "SoftGlow", "low", 0, 120, 2.0, { PALE, HI, GOLD }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.16,
				neon = true,
			}),
			em("fire_glow", "GLOW", "SoftGlow", "full", 0, 120, 3.6, { GOLD, GOLD, AMBER }, "easeOut", "snap", {
				count = 1,
				lifetime = 0.16,
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_sparks", "SPARKS", "Streak", "low", 0, 120, 1.4, RAMP, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.18,
				speed_range = { 4, 8 },
				emit_dir = "Top",
				spread = 50,
				squash = 0.5,
				orient = "VelocityParallel",
				rot = { 0, 90 },
				neon = true,
			}),
			em("fire_ring", "RING", "RingThin", "full", 0, 120, 2.0, GLINT, "inQuad", "linearOut", {
				count = 1,
				lifetime = 0.16,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 2.0 }, { 1, 0.6 } }, -- gathers inward onto the tower tip
				neon = true,
			}),
		},
	},
	flight = {
		dur_ms = 400,
		layers = {
			-- gold ball head + halo ride the projectile; three Streak strands trail behind (no hard ribbon)
			em("fl_core", "CORE", "SoftGlow", "low", 0, 400, 2.0, { HI, GOLD, AMBER }, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.2,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.7, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_glow", "GLOW", "SoftGlow", "full", 0, 400, 3.6, { GOLD, GOLD, AMBER }, "snap", "linearOut", {
				rate = 20,
				lifetime = 0.25,
				locked_to_part = true,
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.75 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_trail", "TRAIL", "Streak", "low", 0, 400, 2.8, RAMP, "linearOut", "linearOut", {
				rate = 36,
				lifetime = 0.3,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 3, 5 },
				spread = 6,
				squash = 0.5,
				orient = "VelocityParallel",
				neon = true,
			}),
			em("fl_trail2", "TRAIL", "Streak", "full", 0, 400, 2.0, DARKER, "linearOut", "linearOut", {
				rate = 30,
				lifetime = 0.3,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 3, 5 },
				spread = 6,
				squash = 0.5,
				orient = "VelocityParallel",
				att_offset = { 0, 0.3, 0 },
				neon = true,
			}),
			em("fl_trail3", "TRAIL", "Streak", "full", 0, 400, 2.0, DARKER, "linearOut", "linearOut", {
				rate = 30,
				lifetime = 0.3,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 3, 5 },
				spread = 6,
				squash = 0.5,
				orient = "VelocityParallel",
				att_offset = { 0, -0.3, 0 },
				neon = true,
			}),
			em("fl_sparks", "SPARKS", "Ember", "full", 0, 400, 0.5, GLINT, "linearOut", "linearOut", {
				rate = 25,
				lifetime = 0.25,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 1, 3 },
				spread = 40,
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 300, 1, 4, 14),
		heavy = hit("_heavy", 350, 1.4, 6, 12),
		boss = hit("_boss", 400, 1.8, 8, 10),
	},
	ability = {
		{
			name = "links_activate", -- once per neighbour: the bar grows in over 400 ms, the neighbour pulses
			dur_ms = 1100,
			layers = {
				plain("link_beam", "TRAIL", "beam", "low", 450, { 0.15, 0.1, 0.1 }, { GOLD }, "linearOut", "snap"),
				em("link_pulse", "GLOW", "SoftGlow", "full", 0, 400, 3.4, { HI, GOLD, AMBER }, "easeOut", "snap", {
					count = 1,
					lifetime = 0.4,
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				em("link_ring", "RING", "RingThin", "low", 0, 400, 4.4, { HI, GOLD, AMBER }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					att_offset = { 0, 1, 0 },
					neon = true,
				}),
				em("link_motes", "SPARKS", "Ember", "full", 0, 400, 0.6, GLINT, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.45,
					speed_range = { 1.5, 4 },
					spread = 60,
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{
			name = "aura_pre", -- hold on the Beacon while the aura applies (the caller cancels the handle)
			dur_ms = 300,
			layers = {
				em("pre", "RING", "RingThick", "low", 0, 300, 5.6, { HI, GOLD, AMBER }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					orient = "VelocityPerpendicular",
					upright = true,
					speed = 0.01,
					spread = 0,
					att_offset = { 0, 0.4, 0 },
					size_keys = { { 0, 4.4 }, { 1, 5.6 } },
					neon = true,
				}),
				em("aura_glow", "GLOW", "SoftGlow", "low", 0, 300, 3.4, { GOLD, GOLD, AMBER }, "easeOut", "snap", {
					rate = 3,
					lifetime = 1.6,
					hold = true,
					size_start = 2,
					alpha_keys = { { 0, 0.85 }, { 0.4, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"aura_motes",
					"SPARKS",
					"Ember",
					"full",
					0,
					300,
					0.45,
					{ HI, GOLD, AMBER },
					"linearOut",
					"linearOut",
					{
						rate = 4,
						lifetime = 0.9,
						hold = true,
						speed_range = { 0.6, 1.4 },
						spread = 50,
						emit_dir = "Top",
						neon = true,
					}
				),
			},
		},
		{
			name = "links_sustain", -- replayed every LINK_REPLAY_MS (100 ms overlap) while the neighbour is linked
			dur_ms = 1100,
			layers = {
				plain("link_beam_sustain", "TRAIL", "beam", "low", 1100, { 0.12, 0.1, 0.1 }, { GOLD }, "snap", "snap"),
				em("link_flow", "SPARKS", "Ember", "low", 0, 1000, 0.5, GLINT, "linearOut", "linearOut", {
					rate = 10,
					lifetime = 0.5,
					speed_range = { 0.5, 1.5 },
					spread = 70,
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
	},
	status = {
		-- Halo on a buffed neighbour: a flat HaloRing decal (3D read) + an upright ring emitter, never a fill over the top.
		start = {
			dur_ms = 200,
			layers = {
				plain("halo_start", "DECAL", "decal", "low", 200, { 5.6, 1, 5.6 }, { GOLD }, "outCubic", "snap", {
					texture = "FxTex_RingThin",
					anchor = "ground",
				}),
				em(
					"halo_ring",
					"RING",
					"RingThin",
					"full",
					0,
					200,
					4.0,
					{ HI, GOLD, AMBER },
					"outCubic",
					"linearOut",
					{
						count = 2,
						lifetime = 0.3,
						orient = "VelocityPerpendicular",
						upright = true,
						speed = 0.01,
						spread = 0,
						att_offset = { 0, 0.3, 0 },
						size_keys = { { 0, 1.0 }, { 1, 4.0 } },
						alpha_keys = { { 0, 0.5 }, { 0.6, 0.55 }, { 1, 1 } },
						neon = true,
					}
				),
				em("halo_motes", "GLOW", "SoftGlow", "full", 0, 200, 2.6, { GOLD, GOLD, AMBER }, "easeOut", "snap", {
					count = 3,
					lifetime = 0.3,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		loop = {
			dur_ms = 1000,
			loop = true,
			layers = {
				plain("halo_loop", "DECAL", "decal", "low", 1000, { 5.6, 1, 5.6 }, { GOLD }, "outCubic", "snap", {
					texture = "FxTex_RingThin",
					anchor = "ground",
				}),
				em("halo_ring_loop", "RING", "RingThin", "low", 0, 1000, 2.4, { HI, GOLD, AMBER }, "easeOut", "snap", {
					rate = 3,
					lifetime = 1.6,
					orient = "VelocityPerpendicular",
					upright = true,
					speed = 0.01,
					spread = 0,
					att_offset = { 0, 0.3, 0 },
					size_keys = { { 0, 2.0 }, { 0.5, 2.4 }, { 1, 2.0 } },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.45 }, { 1, 0.85 } },
					neon = true,
				}),
				em(
					"halo_ring_inner",
					"RING",
					"RingThin",
					"full",
					0,
					1000,
					1.8,
					{ GOLD, AMBER, DEEP },
					"easeOut",
					"snap",
					{
						rate = 3,
						lifetime = 1.6,
						orient = "VelocityPerpendicular",
						upright = true,
						speed = 0.01,
						spread = 0,
						att_offset = { 0, 0.3, 0 },
						size_keys = { { 0, 1.6 }, { 0.5, 1.8 }, { 1, 1.6 } },
						alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 0.9 } },
						neon = true,
					}
				),
				em(
					"halo_motes_loop",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					1000,
					2.0,
					{ GOLD, GOLD, AMBER },
					"easeOut",
					"snap",
					{
						rate = 3,
						lifetime = 1.2,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = { { 0, 0.6 }, { 0.5, 0.5 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				plain("halo_end", "DECAL", "decal", "low", 300, { 6.4, 1, 6.4 }, { AMBER }, "outCubic", "linearOut", {
					texture = "FxTex_RingThin",
					anchor = "ground",
				}),
				em(
					"halo_ring_end",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					250,
					1.5,
					{ GOLD, GOLD, AMBER },
					"easeOut",
					"snap",
					{
						count = 2,
						lifetime = 0.25,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = { { 0, 0.4 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
	},
	merge = {
		dur_ms = 500,
		layers = {
			em("mg_ring", "RING", "RingThin", "low", 0, 350, 6.0, { HI, GOLD, AMBER }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				orient = "VelocityPerpendicular",
				upright = true,
				speed = 0.01,
				spread = 0,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("mg_ring2", "RING", "Ripple", "full", 0, 350, 4.2, { GOLD, AMBER, DEEP }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				orient = "VelocityPerpendicular",
				upright = true,
				speed = 0.01,
				spread = 0,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("mg_flash", "FLASH", "Star4", "low", 0, 200, 4.2, { PALE, HI, GOLD }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				rot = { 10, 35 },
				neon = true,
			}),
			em("mg_stars", "SPARKS", "Sparkle4", "low", 0, 350, 0.9, GLINT, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.35,
				speed_range = { 3, 6 },
				spread = 180,
				rot = { 5, 80 },
				neon = true,
			}),
			em("mg_motes", "SPARKS", "Ember", "full", 0, 500, 0.7, { HI, GOLD, AMBER }, "linearOut", "linearOut", {
				count = 8,
				lifetime = 0.5,
				speed_range = { 1.5, 4 },
				emit_dir = "Top",
				spread = 50,
				accel = { 0, 3, 0 },
				neon = true,
			}),
			em("mg_glow", "GLOW", "SoftGlow", "full", 0, 350, 3.6, { GOLD, GOLD, AMBER }, "easeOut", "snap", {
				count = 2,
				lifetime = 0.35,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			-- the mast: a rising gold lance of light (Spike, aimed up) between two soft pillars
			em("sm_mast", "CORE", "Spike", "low", 0, 250, 4.0, { HI, GOLD, AMBER }, "easeOut", "linearOut", {
				count = 3,
				lifetime = 0.3,
				speed_range = { 4, 8 },
				spread = 8,
				emit_dir = "Top",
				orient = "VelocityParallel",
				squash = -0.2,
				neon = true,
			}),
			em("sm_ring", "RING", "RingThin", "low", 150, 300, 5.0, { GOLD, AMBER, DEEP }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				orient = "VelocityPerpendicular",
				upright = true,
				speed = 0.01,
				spread = 0,
				att_offset = { 0, 0.5, 0 },
				size_keys = { { 0, 1.2 }, { 1, 5.0 } },
				neon = true,
			}),
			em("sm_glints", "SPARKS", "Sparkle4", "full", 200, 250, 0.8, GLINT, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				speed_range = { 1.5, 4 },
				spread = 120,
				emit_dir = "Top",
				rot = { 5, 80 },
				neon = true,
			}),
			em("sm_glow", "GLOW", "SoftGlow", "full", 0, 250, 3.2, { HI, GOLD, AMBER }, "easeOut", "snap", {
				count = 2,
				lifetime = 0.3,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

return R05
