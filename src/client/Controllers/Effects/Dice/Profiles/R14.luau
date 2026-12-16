--!strict
-- TEMPORARY profile for R14 Duskveil: a copy of the old R02 profile until this die gets its own VFX pass.
-- R14 Arc (Rare), schema 2, EMITTER-FIRST (W-155/W-193): look only, the server owns every number. Source:
-- _work_vfx\dice\R14\study.json + emitter_build.md. Zero meshes: the cracked orb is the R02_CrackSphere particle (spinning
-- while it flies), the impact star is the R02_Starburst particle over a SoftGlow flash, sparks are aimed Streaks, the chain
-- is a flat two-beam jagged-look line (colour + width only) with R02_Fork flecks and a halo at each struck enemy.
-- Rare cap: 4 layers (roles) per beat, 6 emitters per effect, live <= 60, Low keeps <= 2 non-flash layers.
-- Palette: pale violet #E9D6FF, violet #D77BFF, base #7A2BD8, deep #4A0FB9; no white stops.
local R14 = {}

-- DEEP #4A0FB9 is not on the sheet: it equals BASE so no stop leaves the sheet palette.
local PALE, VIOLET, BASE, DEEP = "#E9D6FF", "#D77BFF", "#7A2BD8", "#7A2BD8"
local BODY = { PALE, VIOLET, BASE }
local ORB = { "#B455EE", "#7A2BD8", "#7A2BD8" } -- fix13b: deeper violet (was flat pink #D77BFF)
local HALO = { VIOLET, BASE, DEEP }

R14.MAX_CHAIN = 2 -- Abilities cascade: front enemy + up to 2 behind it, so 1..2 extra beams
R14.CHAIN_STEP_MS = 70 -- caller delay between successive chain segments / hits
R14.CHAIN_SCALE = { 1, 0.8, 0.65 } -- visual size of hit 1 (front), 2, 3; cosmetic only

-- One entry per chain segment present in the server record: { delayMs, hitScale } (rec.ChainDistances, nil/empty = none).
-- DiceWiring plays ability[1] with from/to = (previous enemy, next enemy) after delayMs, then the hit via hitCtx.
function R14.chainPlan(chainDistances: { number }?): { { delayMs: number, hitScale: number } }
	local out = {}
	local n = math.min(if chainDistances then #chainDistances else 0, R14.MAX_CHAIN)
	for i = 1, n do
		table.insert(out, { delayMs = i * R14.CHAIN_STEP_MS, hitScale = R14.CHAIN_SCALE[i + 1] })
	end
	return out
end

-- ctx for the impact at a chained enemy: smaller, at that enemy's position.
function R14.hitCtx(ctx: any, cf: CFrame, hitScale: number): any
	local c = table.clone(ctx)
	c.cf = cf
	c.dieSize = (ctx.dieSize or 4) * hitScale
	return c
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

-- Beam / decal layer (kind other than emitter).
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
)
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

-- Hit beat. k grows flash / orb / sparks / ring with the enemy (normal 1, heavy 1.4, boss 1.9). Study: star 0-140 ms,
-- cracked orb 0-110, ring 100-300, sparks 0-300, faint ghost orb 300-550.
local function hit(sfx: string, durMs: number, k: number, sparks: number, lifeS: number, ghostMs: number)
	local orb = 1.8 * k
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_flash" .. sfx,
				"FLASH",
				"SoftGlow",
				"low",
				0,
				70,
				2.4 * k ^ 0.75,
				{ VIOLET, VIOLET, BASE },
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.1,
					alpha_keys = { { 0, 0.4 }, { 0.4, 0.5 }, { 1, 1 } },
					neon = true,
				}
			),
			-- the irregular 14-spike star, tinted (never white), out by ~140 ms
			em(
				"hit_burst" .. sfx,
				"FLASH",
				"R02_Starburst",
				"full",
				0,
				140,
				3.0 * k ^ 0.85,
				BODY,
				"easeOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.14,
					rot = { 12, 38 },
					alpha_keys = { { 0, 0.3 }, { 0.4, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
			em("hit_core" .. sfx, "CORE", "R02_CrackSphere", "low", 0, 120, orb, ORB, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.12,
				att_offset = { 0, 0.9 * k, 0 },
				rot = { 0, 360 },
				size_keys = { { 0, 0.9 * orb }, { 0.9, 1.3 * orb }, { 1, 1.3 * orb } },
				alpha_keys = { { 0, 0.05 }, { 0.5, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			-- faint ghost orb, pale over a dark base (bright-ground read)
			em(
				"hit_ghost" .. sfx,
				"CORE",
				"R02_CrackSphere",
				"full",
				300,
				ghostMs,
				2.2 * k,
				{ VIOLET, BASE, DEEP },
				"linearOut",
				"linearOut",
				{
					count = 1,
					lifetime = ghostMs / 1000,
					att_offset = { 0, 0.9 * k, 0 },
					rot = { 0, 360 },
					size_keys = { { 0, 2.2 * k }, { 1, 2.6 * k } },
					alpha_keys = { { 0, 0.78 }, { 0.5, 0.86 }, { 1, 1 } },
					neon = false,
				}
			),
			-- thin radial spikes of unequal length, thrown outward
			em(
				"hit_sparks" .. sfx,
				"SPARKS",
				"Streak",
				"low",
				0,
				300,
				2.0 * k,
				{ PALE, VIOLET, BASE },
				"linearOut",
				"linearOut",
				{
					count = sparks,
					lifetime = lifeS,
					speed_range = { 4, 9 },
					spread = 180,
					squash = -0.7,
					orient = "VelocityParallel",
					att_offset = { 0, 0.9 * k, 0 },
					size_keys = { { 0, 0.7 * k }, { 1, 0.2 * k } },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"hit_ring" .. sfx,
				"RING",
				"RingThick",
				"full",
				100,
				durMs - 260,
				2.6 * k ^ 0.8,
				{ VIOLET, VIOLET, BASE },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.2 + 0.05 * (k - 1),
					att_offset = { 0, 1, 0 },
					neon = true,
				}
			),
		},
	}
end

R14.schema = 2
R14.id = "R14"
R14.name = "Duskveil"
R14.palette = { hot = PALE, mid = VIOLET, cool = BASE }

R14.beats = {
	idle = {
		dur_ms = 2200,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2200, 1.4, HALO, "linearOut", "snap", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 1.3,
				flat = true,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_motes", "SPARKS", "Ember", "low", 0, 2200, 1.0, ORB, "linearOut", "linearOut", {
				count = 1,
				rate = 2,
				lifetime = 2,
				speed_range = { 0.3, 0.9 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				neon = true,
			}),
			-- the dashed orbit ellipse, one slow turn (study orbit r 2.6, 40 deg/s)
			em("idle_orbit", "RING", "RingDash", "full", 0, 2200, 5.2, { PALE, VIOLET, BASE }, "snap", "linearOut", {
				count = 1,
				rate = 0.5,
				lifetime = 2,
				size_start = 5.2,
				flat = true,
				att_offset = { 0, 0.5, 0 },
				rot = { 11, 37 },
				rot_speed = { 36, 44 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			-- a faint cracked orb floating over the die
			em("idle_core", "CORE", "R02_CrackSphere", "full", 0, 2200, 0.4, ORB, "snap", "linearOut", {
				count = 1,
				rate = 0.5,
				lifetime = 2,
				size_start = 0.4,
				flat = true,
				size_keys = { { 0, 0.4 }, { 1, 0.4 } },
				att_offset = { 0, 1.8, 0 },
				rot = { 0, 360 },
				rot_speed = { -20, 20 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = false,
			}),
		},
	},
	fire = {
		dur_ms = 200,
		layers = {
			-- the orb forms on the die: small to full over the wind-up
			em("fire_core", "CORE", "R02_CrackSphere", "low", 0, 200, 0.9, ORB, "easeIn", "linearOut", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1.2, 0 },
				rot = { 0, 360 },
				rot_speed = { 200, 320 },
				size_keys = { { 0, 0.2 }, { 1, 0.9 } },
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.35 }, { 1, 1 } },
				neon = true,
			}),
			-- pale slivers closing in on the orb
			em("fire_inflow", "SPARKS", "Ember", "full", 0, 200, 0.5, ORB, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.2,
				speed_range = { 6, 10 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1.2, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_glow", "GLOW", "SoftGlow", "low", 0, 200, 2.2, HALO, "easeIn", "linearOut", {
				count = 1,
				lifetime = 0.2,
				size_start = 1.4,
				att_offset = { 0, 1.2, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- every emitter rides the shot (locked_to_part); roles CORE, GLOW, TRAIL x2, SPARKS = 4 layers. Live ~28.
		dur_ms = 300,
		layers = {
			-- the spinning cracked orb
			em(
				"fl_core",
				"CORE",
				"R02_CrackSphere",
				"low",
				0,
				300,
				1.5,
				{ "#7A2BD8", "#5A1FB0", "#5A1FB0" },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 10,
					lifetime = 0.3,
					locked_to_part = true,
					rot = { 0, 360 },
					rot_speed = { 380, 520 },
					alpha_keys = { { 0, 0 }, { 0.9, 0 }, { 1, 1 } }, -- fix13d: opaque deep-violet disc, cracks read light
					neon = false, -- fix13e: neon stacking whited the head out
				}
			),
			em("fl_glow", "SPARKS", "SoftGlow", "full", 0, 300, 1.8, HALO, "snap", "linearOut", {
				rate = 20,
				lifetime = 0.3,
				locked_to_part = true,
				alpha_keys = { { 0, 0.95 }, { 0.5, 0.97 }, { 1, 1 } }, -- fix13c: fainter (cream cast)
				neon = false,
			}),
			-- comet tail: bright strand + a wider faint one (fan), aimed back along the lane
			em("fl_trail", "SPARKS", "StreakRev", "low", 0, 300, 4.2, { "#B455EE", BASE, BASE }, "snap", "linearOut", {
				count = 1,
				att_offset = { 0, 0, 3.1 }, -- live-tuned: fat band at the orb, no forward needle
				size_keys = { { 0, 5 }, { 1, 0.6 } }, -- fat at the orb, tapers to nothing
				rate = 30,
				lifetime = 0.5,
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 0,
				squash = 0,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.55 }, { 0.7, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_trail2", "SPARKS", "StreakRev", "full", 0, 300, 3.6, { VIOLET, BASE, BASE }, "snap", "linearOut", {
				count = 1,
				size_keys = { { 0, 4 }, { 1, 1 } },
				rate = 18,
				lifetime = 0.5,
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 0,
				squash = 0,
				orient = "VelocityParallel",
				aim = true,
				att_offset = { 0, 0, 2.7 }, -- live-tuned, no forward spike
				alpha_keys = { { 0, 0.6 }, { 0.7, 0.75 }, { 1, 1 } },
				neon = true,
			}),
			-- flecks shed into the tail
			em("fl_shed", "SPARKS", "Ember", "full", 0, 300, 0.6, ORB, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.5,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 2, 4 },
				spread = 15,
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 560, 1, 4, 0.45, 250),
		heavy = hit("_heavy", 610, 1.4, 5, 0.5, 300),
		boss = hit("_boss", 610, 1.9, 7, 0.55, 300),
	},
	ability = {
		-- [1] chain jump: played once per chained enemy (ctx.from = previous enemy, ctx.to = next, ctx.cf at the next enemy)
		{
			name = "chain",
			dur_ms = 340,
			layers = {
				em("chain_forks", "SPARKS", "R02_Fork", "low", 0, 100, 2.2, ORB, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.1,
					speed_range = { 3, 6 },
					emit_dir = "Back",
					spread = 40,
					rot = { -40, 25 },
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				-- one path as glow (violet, wide) + core (pale, thin); flat ribbons, hold then fade
				plain("chain_beam", "TRAIL", "beam", "low", 340, { 0.25, 0.25, 0.25 }, { VIOLET }, "linearOut", "snap"),
				plain(
					"chain_beam_core",
					"TRAIL",
					"beam",
					"full",
					340,
					{ 0.07, 0.07, 0.07 },
					{ VIOLET },
					"linearOut",
					"snap"
				),
				em("chain_halo", "GLOW", "SoftGlow", "full", 140, 120, 2.8, HALO, "pulse", "linearOut", {
					count = 1,
					lifetime = 0.12,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				em("chain_halo2", "GLOW", "SoftGlow", "full", 165, 120, 2.8, HALO, "pulse", "linearOut", {
					count = 1,
					lifetime = 0.12,
					size_start = 1.4,
					att_offset = { -0.9, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				em("chain_halo3", "GLOW", "SoftGlow", "full", 190, 120, 2.8, HALO, "pulse", "linearOut", {
					count = 1,
					lifetime = 0.12,
					size_start = 1.4,
					att_offset = { 0.9, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	status = {
		-- Ground slashes on the struck enemy (client-side, played by the impact; the study has no loop)
		start = {
			dur_ms = 400,
			layers = {
				plain("marks", "DECAL", "decal", "low", 400, { 1.2, 0.25, 0.25 }, { VIOLET }, "outCubic", "snap", {
					texture = "FxTex_Streak",
					anchor = "ground",
					alpha_keys = { { 0, 0.3 }, { 0.7, 0.35 }, { 1, 1 } },
				}),
				em(
					"status_slash",
					"SPARKS",
					"Streak",
					"full",
					0,
					400,
					1.3,
					{ VIOLET, VIOLET, BASE },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.3,
						orient = "VelocityPerpendicular",
						squash = -0.75,
						speed = 0.01,
						spread = 0,
						rot = { 35, 35 },
						att_offset = { -0.25, 0.1, 0 },
						alpha_keys = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
						neon = true,
					}
				),
				em(
					"status_slash2",
					"SPARKS",
					"Streak",
					"full",
					0,
					400,
					1.3,
					{ VIOLET, VIOLET, BASE },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.3,
						orient = "VelocityPerpendicular",
						squash = -0.75,
						speed = 0.01,
						spread = 0,
						rot = { -35, -35 },
						att_offset = { 0.25, 0.1, 0 },
						alpha_keys = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
						neon = true,
					}
				),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 400, 0.5, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 0.4,
					att_offset = { 0, 0.3, 0 },
					alpha_keys = { { 0, 0.8 }, { 0.5, 0.85 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 500,
		layers = {
			em("mg_ring", "RING", "RingThick", "low", 0, 350, 3.0, { VIOLET, VIOLET, BASE }, "outCubic", "linearOut", {
				count = 1,
				orient = "VelocityPerpendicular", -- lies flat (OWNER_LIST 45), emitted straight up
				speed = 0.01,
				spread = 0,
				lifetime = 0.35,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("mg_stars", "SPARKS", "Star4", "low", 0, 350, 1.3, { VIOLET, VIOLET, BASE }, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.45,
				speed_range = { 5, 9 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				rot = { 14, 70 },
				rot_speed = { -250, 250 },
				neon = true,
			}),
			em("mg_flash", "FLASH", "SoftGlow", "low", 0, 200, 2.6, { VIOLET, VIOLET, BASE }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1.4, 0 },
				size_keys = { { 0, 1.4 }, { 1, 2.6 } },
				alpha_keys = { { 0, 0.4 }, { 0.4, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			-- motes drawn in towards the die
			em("mg_motes", "SPARKS", "Ember", "full", 0, 500, 0.3, ORB, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.4,
				speed_range = { 2, 4 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1.2, 0 },
				rot_speed = { 100, 160 },
				neon = true,
			}),
			em("mg_glow", "GLOW", "SoftGlow", "full", 0, 350, 3.4, HALO, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			em("sm_ring", "RING", "RingThin", "low", 0, 300, 3.2, { VIOLET, VIOLET, BASE }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 1.1, 0 },
				neon = true,
			}),
			-- fork cracks converging on the new die
			em("sm_cracks", "SPARKS", "R02_Fork", "low", 0, 250, 1.5, ORB, "linearOut", "linearOut", {
				count = 2,
				lifetime = 0.35,
				speed_range = { 4, 8 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				rot = { 10, 350 },
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } },
				neon = false,
			}),
			em("sm_glow", "GLOW", "SoftGlow", "full", 0, 450, 3.2, HALO, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 1.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

return R14
