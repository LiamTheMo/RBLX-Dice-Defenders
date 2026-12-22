--!strict
-- Soulmold keeps its four-hit meter and damage badge. Move effects start at index 3.
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.1, 0 }
local E11 = {}
E11.muzzleOffset = TIP
E11.moveBeats = { touch = { 3 }, stitch = { 4 }, unmake = { 5 }, remold = { 6, 7 } }

local FLASHC, PALE, VIOLET, DEEP, STEEL, BASE = "#FFD0FF", "#F6BDFF", "#CD38FC", "#6A3CD0", "#9364C6", "#1F143A" -- sheet palette only
local HEAD = { PALE, VIOLET, DEEP } -- slash / head: pale -> violet -> deep violet
local GLOWC = { VIOLET, VIOLET, DEEP }
local SOUL = { STEEL, VIOLET, BASE } -- wisps: desaturated steel -> violet -> the sheet base #1F1B2E
local SHARD = { PALE, VIOLET, STEEL }
local RINGC = { STEEL, VIOLET, DEEP }
local MAGENTA = { "#FF67E8", "#DA14B6", "#681277" }
local VEIL = { "#88118D", "#561365", "#220E3A" }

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

-- Floating label (schema-2 text layer): ctx.badgeText when the wiring passes it, else the static text (nil = nothing).
local function tx(id: string, at: number, dur: number, text: string?, color: string, anchor: string, rise: number)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "backOut", alpha = "snap" },
		colors = { color },
		size_studs = { 2.4, rise, 2.4 },
		count = 0,
		anchor = anchor,
		text = text,
	}
end

-- A thin diagonal slash: a Streak squashed flat and turned `rot` degrees (never a star or cross).
local function slash(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	rot: number,
	o: { [string]: any },
	tex: string?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000 + 0.04,
		speed = 0.01,
		spread = 0,
		squash = -0.85,
		rot = { rot, rot + 2 },
		size_keys = { { 0, 0.5 * size }, { 0.35, size }, { 1, 0.85 * size } },
		alpha_keys = { { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, role, tex or "Streak", tier, at, dur, size, HEAD, "outCubic", "linearOut", t)
end

-- Hit beat; k grows slash / glow / shards with the enemy (normal 1, heavy 1.4, boss 1.9).
local function hit(sfx: string, k: number, shards: number, arcs: number)
	local layers = {
		em("hit_flash" .. sfx, "FLASH", "SoftGlow", "low", 0, 90, 3.6 * k ^ 0.6, { FLASHC, VIOLET }, "easeOut", "decay", {
			count = 1,
			lifetime = 0.12,
			alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
			neon = true,
		}),
		slash("hit_streak" .. sfx, "FLASH", "low", 0, 160, 7 * k ^ 0.9, 0, { squash = 0 }, "E11_HitShards2"),
		em("hit_shards" .. sfx, "SPARKS", "Chip", "low", 30, 300, 1.1 * k, SHARD, "linearOut", "linearOut", {
			count = shards,
			lifetime = 0.3,
			speed_range = { 5, 10 },
			spread = 180,
			squash = 0.35,
			rot = { 0, 70 },
			rot_speed = { -240, 240 },
			neon = false,
		}),
		em("hit_glow" .. sfx, "GLOW", "SoftGlow", "full", 60, 250, 5 * k, GLOWC, "easeOut", "linearOut", {
			count = 1,
			lifetime = 0.3,
			alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			neon = true,
		}),
		em("hit_wisps" .. sfx, "SMOKE-DUST", "Wisp1", "full", 120, 500, 2.4 * k, SOUL, "outCubic", "linearOut", {
			count = 2,
			lifetime = 0.5,
			speed_range = { 0.6, 1.6 },
			spread = 70,
			accel = { 0, 2, 0 },
			rot = { 0, 360 },
			alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
			neon = true,
		}),
	}
	if arcs > 0 then -- heavy / boss: fast streaks fanned outward (study inner_arc)
		table.insert(
			layers,
			em("hit_inner_arc" .. sfx, "SPARKS", "Streak", "full", 40, 180, 3, HEAD, "linearOut", "linearOut", {
				count = arcs,
				lifetime = 0.14,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				speed_range = { 14, 26 },
				spread = 48,
				emit_dir = "Right", -- one-direction fan along the slash (sheet: inner arc, not a radial burst)
				squash = -0.8,
				orient = "VelocityParallel",
				neon = true,
			})
		)
	end
	return { dur_ms = 620, layers = layers }
end

E11.schema = 2
E11.id = "E11"
E11.name = "Soulmold"
E11.palette = { hot = FLASHC, mid = VIOLET, cool = DEEP }

-- Server-fed helpers kept from the first profile (DiceWiring ~1132): the ring has 4 steps (Config\Dice pctHit.every).
E11.CHUNK_EVERY = 4
E11.WINDUP_MS = 250
E11.DRAIN_MS = 400
E11.RESET_MS = 150

-- Fraction of the enemy's max HP the server tore off (chunk / maxHp), clamped; 0 when either is missing.
function E11.chunkFraction(chunk: number?, maxHp: number?): number
	if chunk == nil or maxHp == nil or chunk <= 0 or maxHp <= 0 then
		return 0
	end
	return math.clamp(chunk / maxHp, 0, 1)
end

-- "-N%" for floating text: one decimal at most, nil for no chunk.
function E11.chunkText(frac: number?): string?
	if frac == nil or frac <= 0 then
		return nil
	end
	return ("-%s%%"):format(tostring(math.floor(frac * 1000 + 0.5) / 10))
end

-- Data for the caller's HP-bar ghost (own gui, never parented to the enemy); reduced motion flashes it 150 ms.
function E11.ghostFor(chunk: number?, maxHp: number?, reduced: boolean?): { [string]: any }?
	local frac = E11.chunkFraction(chunk, maxHp)
	if frac <= 0 then
		return nil
	end
	return {
		fraction = frac,
		color = FLASHC,
		drainMs = if reduced then 150 else E11.DRAIN_MS,
		easing = if reduced then "linear" else "quadOut",
		sparks = not reduced,
	}
end

E11.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			G.plate("idle_sigil", "W2FrostSweep", "low", 0, 2000, 6.2, MAGENTA, -105, {
				att_offset = TIP, hold = true, count = 0, rate = 1, speed = 0.01, size_start = 5,
				light_emission = 0.34, alpha_keys = { { 0, 1 }, { 0.22, 0.25 }, { 0.7, 0.42 }, { 1, 1 } },
			}),
			G.stream(
				"idle_souls",
				"SPARKS",
				"Wisp1",
				"low",
				0,
				2000,
				2,
				1.7,
				1.9,
				MAGENTA,
				{ att_offset = { -1.8, 1.6, 0.4 }, emit_dir = "Top", spread = 25, hold = true, lifetime = 1.6,
					rot_speed = { 65, 100 }, light_emission = 0.42 }
			),
			G.stream(
				"idle_shroud",
				"SMOKE-DUST",
				"CurlSmoke1",
				"full",
				0,
				2000,
				3,
				1.65,
				1.65,
				VEIL,
				{ att_offset = { 1.7, 0.7, 1.6 }, emit_dir = "Top", spread = 40, hold = true, lifetime = 1.4 }
			),
		},
	},
	fire = {
		dur_ms = 310,
		layers = {
			G.flash("fire_palm", "ShadowHand", "low", 0, 2.5, HEAD, { att_offset = TIP }),
			G.burst("fire_threads", "ThinStreak", "full", 10, 0.3, 5, 8, 1.3, HEAD, { att_offset = TIP, orient = "VelocityParallel" }),
		},
	},
	flight = F.flight("CometHead", "SoulWisp", "Wisp2", HEAD, 0),
	hit = {
		normal = hit("", 1, 3, 0),
		heavy = hit("_heavy", 1.4, 5, 4),
		boss = hit("_boss", 2.7, 7, 4),
	},
	-- ability[1] = the 4th-hit chunk (DiceWiring plays "proc"); ability[2] = its windup (needs abilityIndex = 2, see notes)
	ability = {
		{
			name = "chunk",
			dur_ms = 800,
			layers = {
				tx("chunk_text", 150, 600, nil, VIOLET, "enemy", 1.6), -- "-N%": needs ctx.badgeText = E11.chunkText(chunkFrac)
				slash("chunk_sweep_arc", "CORE", "low", 0, 250, 9, 28, { squash = 0 }, "E11_ScytheArc2"),
				slash("chunk_sweep_arc2", "CORE", "full", 20, 230, 7, 52, { squash = 0 }, "E11_ScytheArc2"),
				em("chunk_wash", "GLOW", "SoftGlow", "low", 60, 300, 4.4, { PALE, VIOLET, DEEP }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.3,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("chunk_flash", "FLASH", "SoftGlow", "full", 150, 60, 1.4, { "#7CF5D0", VIOLET }, "backOut", "decay", {
					count = 1,
					lifetime = 0.1,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("chunk_inner", "SPARKS", "Streak", "full", 40, 180, 1.8, HEAD, "linearOut", "linearOut", {
					count = 4,
					lifetime = 0.16,
					speed_range = { 14, 28 },
					spread = 48,
					emit_dir = "Right",
					squash = -0.8,
					orient = "VelocityParallel",
					neon = true,
				}),
				em("chunk_tear", "SPARKS", "Streak", "full", 180, 400, 1.6, SHARD, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.4,
					speed_range = { 5, 12 },
					spread = 70,
					emit_dir = "Right",
					squash = -0.8,
					orient = "VelocityParallel",
					neon = true,
				}),
			},
		},
		{
			name = "windup",
			dur_ms = 250,
			layers = {
				em("windup_gather", "SPARKS", "HardGlow", "full", 0, 250, 0.7, { VIOLET, STEEL, DEEP }, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.25,
					speed_range = { 5, 9 },
					att_offset = { 0, 1, 0 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					squash = 0,
					neon = true,
				}),
				em("windup_pulse", "GLOW", "SoftGlow", "low", 0, 250, 3.6, GLOWC, "outCubic", "linearOut", {
					rate = 6,
					lifetime = 0.4,
					size_start = 1.2,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				-- the arc cocks back (mirrored diagonal) before the sweep
				em("windup_ring", "RING", "RingDash", "full", 0, 250, 5.6, { VIOLET, STEEL, DEEP }, "snap", "linearOut", {
					rate = 6,
					lifetime = 0.4,
					flat = true,
					att_offset = { 0, 0.4, 0 },
					rot = { 20, 22 },
					rot_speed = { 90, 140 },
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		F.beat("touch", 920, {
			G.glow("touch_hand", "ShadowHand", "low", 0, 620, 4, HEAD, { speed = 2, emit_dir = "Right", att_offset = { -1.3, 0, 0 } }),
			G.plate("touch_mark", "HexMark", "low", 100, 800, 4.5, HEAD, -90, { anchor = "ground" }),
			G.flash("touch_star", "Star4", "full", 190, 2.25, HEAD),
		}),
		F.beat("stitch", 800, {
			G.plate("stitch_knot", "SoulSpiral", "low", 0, 640, 1.4, HEAD, 280, { size_start = 5.6, att_offset = TIP }),
			G.stream(
				"stitch_wisps",
				"SPARKS",
				"SoulWisp",
				"full",
				0,
				470,
				9,
				4,
				1.15,
				HEAD,
				{ shape = "Sphere", shape_style = "Surface", shape_in_out = "Inward", att_offset = TIP }
			),
			G.flash("stitch_gain", "Star8", "low", 470, 2.8, HEAD, { att_offset = TIP }),
		}),
		F.beat("unmake", 610, {
			G.flash("unmake_cross", "L07_SlashX2", "low", 0, 5.1, HEAD),
			G.burst("unmake_shards", "E11_HitShards2", "low", 70, 0.53, 12, 15, 0.72, SHARD),
			G.glow("unmake_cloud", "CurlSmoke1", "full", 0, 590, 4.6, SOUL, { neon = false }),
		}),
		F.beat("remold", 960, {
			F.link("remold_thread", MAGENTA, 0.22, 480),
			-- The palm leans down and closes while the blade of light climbs around its target.
			G.glow("remold_grasp", "ShadowHand", "low", 0, 730, 4.4, MAGENTA, {
				size_start = 7, rot = { -36, -36 }, rot_speed = { -64, -64 },
				att_offset = { 0, 1.65, 0 }, emit_dir = "Bottom", speed = 1.8, z_offset = 1.25,
				light_emission = 0.32, alpha_keys = { { 0, 0.65 }, { 0.25, 0.22 }, { 0.7, 0.38 }, { 1, 1 } },
			}),
			G.plate("remold_seal", "W1WindRing", "full", 120, 800, 7, MAGENTA, 190, {
				anchor = "ground", speed = 0.01, light_emission = 0.38,
			}),
			G.plate("remold_coil", "W2FrostSweep", "full", 65, 625, 4.3, MAGENTA, -420, {
				anchor = "enemy", size_start = 7.5, speed = 3.4, att_offset = { 0, -0.65, 0 }, light_emission = 0.42,
			}),
			G.ring("remold_break", "ClawMark", "full", 485, 460, 4.5, MAGENTA, {
				anchor = "enemy", orient = "FacingCamera", rot = { -45, -45 }, size_start = 2.5, z_offset = 1.3,
				light_emission = 0.4, alpha_keys = { { 0, 0.14 }, { 0.45, 0.28 }, { 1, 1 } },
			}),
		}),
		F.beat("remold_cast", 680, {
			G.glow("remold_palm", "ShadowHand", "low", 0, 620, 4.8, MAGENTA, {
				att_offset = TIP, rot = { -22, -22 }, rot_speed = { -60, -60 }, light_emission = 0.35,
			}),
			G.burst("remold_souls", "Wisp1", "low", 110, 0.56, 6, 9, 2.2, MAGENTA, {
				att_offset = TIP, spread = 75, emit_dir = "Top", light_emission = 0.38,
			}),
		}),
	},
	status = {
		-- Ring step pop, held lit ring, fade. The study's 1..4 lit segments (n/4) are not expressible: see notes.
		start = {
			dur_ms = 250,
			layers = {
				em("status_pop", "FLASH", "SoftGlow", "full", 0, 250, 2.6, { FLASHC, VIOLET, DEEP }, "backOut", "decay", {
					count = 2,
					lifetime = 0.25,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("status_pop_rays", "SPARKS", "Streak", "full", 0, 200, 2.2, HEAD, "linearOut", "linearOut", {
					count = 5,
					lifetime = 0.2,
					speed_range = { 4, 8 },
					spread = 55,
					emit_dir = "Top",
					att_offset = { 0, 0.9, 0 },
					squash = -0.8,
					orient = "VelocityParallel",
					neon = true,
				}),
				em("status_segment_pop", "CORE", "RingDash", "low", 0, 200, 5.6, RINGC, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.25,
					flat = true,
					att_offset = { 0, 0.4, 0 },
					rot = { 20, 22 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		loop = {
			dur_ms = 950,
			loop = true,
			layers = {
				em("status_segments_lit", "CORE", "RingDash", "low", 0, 950, 5.6, { VIOLET, VIOLET, DEEP }, "snap", "linearOut", {
					rate = 1.5,
					lifetime = 2,
					flat = true,
					att_offset = { 0, 0.4, 0 },
					rot = { 20, 22 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}),
				em("status_lit_motes", "SPARKS", "HardGlow", "full", 0, 950, 0.8, SHARD, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.8,
					speed_range = { 0.5, 1.6 },
					spread = 180,
					att_offset = { 0, 0.6, 0 },
					squash = 0,
					neon = true,
				}),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 950, 2.2, GLOWC, "outCubic", "linearOut", {
					rate = 1.5,
					lifetime = 2,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				{
					id = "status_ring_mark",
					role = "DECAL",
					kind = "decal",
					tier = "full",
					texture = "FxTex_RingThick",
					start_ms = 0,
					dur_ms = 950,
					curves = { size = "outCubic", alpha = "snap" },
					alpha_keys = { { 0, 0.4 }, { 0.1, 0.35 }, { 0.9, 0.45 }, { 1, 1 } },
					colors = { VIOLET },
					size_studs = { 5.6, 1, 5.6 },
					count = 0,
					anchor = "ground",
				},
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				em("status_end_ring", "CORE", "RingDash", "low", 0, 250, 5.6, RINGC, "snap", "linearOut", {
					count = 1,
					lifetime = 0.2,
					flat = true,
					att_offset = { 0, 0.4, 0 },
					rot = { 20, 22 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("status_end_glow", "GLOW", "SoftGlow", "full", 0, 300, 3, GLOWC, "easeOut", "linearOut", {
					count = 2,
					lifetime = 0.3,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 650,
		layers = {
			-- soul swirl: a flat spinning Spiral, wisps rising out of it
			em("merge_swirl", "RING", "Spiral", "low", 30, 620, 6, RINGC, "outCubic", "linearOut", {
				rate = 3,
				lifetime = 0.8,
				flat = true,
				att_offset = { 0, 1.4, 0 },
				rot = { 20, 200 },
				rot_speed = { -320, -240 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_shock", "RING", "Shockwave", "full", 0, 250, 3, GLOWC, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_stars", "SPARKS", "HardGlow", "low", 0, 300, 0.8, SHARD, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.3,
				speed_range = { 3, 7 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				squash = 0,
				neon = true,
			}),
			em("merge_motes", "SPARKS", "Wisp1", "full", 80, 570, 1.0, SOUL, "outCubic", "linearOut", {
				count = 5,
				lifetime = 0.9,
				speed_range = { 1, 3 },
				spread = 180,
				accel = { 0, 2, 0 },
				att_offset = { 0, 1.4, 0 },
				rot = { 0, 360 },
				neon = true,
			}),
			em("merge_flare", "FLASH", "SoftGlow", "full", 0, 120, 2.6, { FLASHC, VIOLET, DEEP }, "backOut", "decay", {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_glow", "GLOW", "SoftGlow", "full", 0, 400, 4, GLOWC, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.4,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			-- ground arc: one flat broken ring, unequal ends via RingDash
			em(
				"summon_ground_arc",
				"RING",
				"ArcCircle", -- open arc, not a closed circle
				"low",
				0,
				200,
				3.5,
				{ PALE, VIOLET, STEEL },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.25,
					flat = true,
					att_offset = { 0, 0.6, 0 },
					rot = { 20, 22 },
					rot_speed = { -40, -30 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
			em("summon_ground_sparks", "SPARKS", "Streak", "low", 0, 200, 1.6, SHARD, "linearOut", "linearOut", {
				count = 7,
				lifetime = 0.3,
				speed_range = { 3, 8 },
				spread = 75,
				emit_dir = "Top",
				att_offset = { 0, 0.6, 0 },
				squash = -0.8,
				orient = "VelocityParallel",
				neon = true,
			}),
			em("summon_flare", "FLASH", "SoftGlow", "full", 0, 100, 1, { FLASHC, VIOLET, DEEP }, "backOut", "decay", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("summon_wisps", "SMOKE-DUST", "Wisp1", "full", 60, 340, 1.4, SOUL, "outCubic", "linearOut", {
				count = 3,
				lifetime = 0.6,
				speed_range = { 0.6, 1.6 },
				spread = 80,
				accel = { 0, 1.5, 0 },
				att_offset = { 0, 1, 0 },
				rot = { 0, 360 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

return E11
