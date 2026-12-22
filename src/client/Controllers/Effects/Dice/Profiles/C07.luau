--!strict
-- C07 Voltnap (Common), schema 2, EMITTER-FIRST (W-155). Look only: the server owns every number.
-- Source: _work_vfx\dice\C07\study.json + emitter_build.md. Zero meshes: the orb is a HardGlow head over a SoftGlow halo
-- riding the projectile (locked), the smear is an aimed Streak, the hit is a small SoftGlow flash + a round bloom + stalked
-- sparks (Streak along velocity), the chain arc is the one straight Beam. Common cap: 3 roles per beat, <= 6 emitters, live <= 30.
-- White only on flashes; bodies ride yellow -> amber -> orange. No ring and no star on the hit (study s8).
-- Not expressible: the fire-gather tint when the shot is Boosted (the shot record has no Boosted before launch).
local C07 = {}
local B = require(script.Parent.Parent.W1CommonsBuild)

C07.EXTRA_SCALE = 0.6 -- the chained hit is softer/smaller; the server chainMul is 0.6

-- Chain cue: the server's boosted flag AND a second enemy part (ctx.chainTo). Without chainTo nothing is drawn.
function C07.chainWanted(ctx: any): boolean
	return ctx ~= nil and ctx.boosted == true and ctx.chainTo ~= nil
end

-- ctx for the second-target hit: play the hit there with this cf/dieSize (the glow shrinks with dieSize).
function C07.extraHitCtx(ctx: any, chainCf: CFrame): any
	local extra = table.clone(ctx)
	extra.cf = chainCf
	extra.dieSize = (ctx.dieSize or 4) * C07.EXTRA_SCALE
	extra.ageMs = (ctx.ageMs or 0) + 120 -- the arc takes ~120 ms to arrive
	return extra
end

local FLASH, CORE, ARC, AMBER, EDGE = "#FFFFEE", "#FFF066", "#FFD400", "#FFB020", "#FF8A00"
local SMOKE2, SMOKE3 = "#9A9A98", "#5A5C62"
local BODY = { CORE, ARC, EDGE } -- orb / bloom: pale yellow -> yellow -> orange
local HALO = { ARC, AMBER, EDGE }
local SPARK = { CORE, AMBER, EDGE }

local function layer(
	kind: string,
	id: string,
	role: string,
	tier: string,
	tex: string,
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
		kind = kind,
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
	return layer("emitter", id, role, tier, tex, at, dur, size, colors, sizeC, alphaC, o)
end

-- One hit beat; k grows flash / bloom / sparks with the enemy (normal 1, heavy 1.3, boss 1.6). Sparks 4 / 6 / 8 (study).
local function hit(sfx: string, k: number, sparks: number)
	return {
		dur_ms = 420,
		layers = {
			em(
				"hit_core" .. sfx,
				"FLASH",
				"HardGlow",
				"low",
				0,
				60,
				1.8 * k,
				{ FLASH, CORE, ARC }, -- bright near-white tint, round, no star (sheet: 0-60 ms)
				"snap",
				"linearOut",
				{
					count = 1,
					lifetime = 0.06,
					size_keys = { { 0, 0.9 * k }, { 0.4, 1.8 * k }, { 1, 0.6 * k } },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"hit_glow" .. sfx,
				"GLOW",
				"C07_EmberBloom2",
				"low",
				0,
				300,
				2 * k,
				{ ARC, ARC, AMBER }, -- gpt2: sprite carries its own bright centre and ember dots
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					size_keys = { { 0, 0.9 * k }, { 0.75, 3.2 * k }, { 1, 2.6 * k } }, -- sheet: round bloom to 3.2
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.25 }, { 1, 0.6 } },
					neon = false,
				}
			),
			em(
				"hit_sparks" .. sfx,
				"SPARKS",
				"Ember",
				"full",
				30,
				300,
				1.4,
				{ AMBER, EDGE, EDGE },
				"linearOut",
				"linearOut",
				{
					count = sparks,
					lifetime = 0.5,
					speed_range = { 4, 8 }, -- sheet: a few small embers, not long spokes
					spread = 180,
					drag = 4,
					size_keys = { { 0, 2.4 }, { 1, 0.9 } },
					alpha_keys = { { 0, 0.05 }, { 0.7, 0.35 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	}
end

C07.schema = 2
C07.id = "C07"
C07.name = "Voltnap"
C07.palette = { hot = FLASH, mid = ARC, cool = EDGE }
C07.moveBeats = { jump = { 3 }, static = { 4 }, flash = { 5 }, thunder = { 6 }, storm = { 7 } }
local flightRibbon = B.flightRibbon("c07", { FLASH, ARC, AMBER }, 0.23)
flightRibbon.dur_ms = 150

C07.beats = {
	idle = {
		-- one soft pulse every ~2 s, never empty at t=0
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_arcs", "RING", "ArcCircle", "low", 0, 2400, 4.7, { ARC, AMBER, EDGE }, "snap", "snap", {
				rate = 0.55, lifetime = 1.8, size_start = 4.7, speed = 0.01,
				att_offset = { 0, -1.9, 0 }, orient = "VelocityPerpendicular", emit_dir = "Top",
				rot_speed = { 45, 45 }, alpha_keys = { { 0, 1 }, { 0.2, 0.32 }, { 0.8, 0.5 }, { 1, 1 } },
				neon = true, hold = true,
			}),
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2400, 2.2, { CORE, ARC, AMBER }, "easeOut", "snap", {
				rate = 1.5,
				lifetime = 2,
				size_keys = { { 0, 1.8 }, { 0.5, 2.4 }, { 1, 1.8 } },
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.35 }, { 0.5, 0.2 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	fire = {
		-- gather (collapsing glow, 60 ms), then the muzzle dot as the orb leaves at 150 ms
		dur_ms = 240,
		layers = {
			em("fire_gather", "GLOW", "SoftGlow", "low", 0, 80, 1.8, HALO, "snap", "linearOut", {
				count = 1,
				lifetime = 0.1,
				size_keys = { { 0, 1.8 }, { 1, 0.4 } },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_muzzle", "CORE", "HardGlow", "low", 150, 80, 2.4, { FLASH, CORE, ARC }, "snap", "linearOut", {
				count = 1,
				lifetime = 0.1,
				size_keys = { { 0, 1.2 }, { 0.4, 2.4 }, { 1, 0.5 } },
				alpha_keys = { { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- orb head + halo ride the part (locked); the smear streams back along the flight
		dur_ms = 150,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			-- the smear was a kind=trail ribbon (flat hard bar): now a soft Streak emitter
			em("flight_core", "CORE", "HardGlow", "low", 0, 150, 1.3, { CORE, CORE, CORE }, "snap", "linearOut", {
				count = 1,
				rate = 0,
				lifetime = 0.15,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.05 }, { 0.9, 0.1 }, { 1, 0.15 } },
				neon = true, -- r13b: neon core keeps #FFF066 bright (non-neon read olive); glow/smear alpha lowered to avoid white sum
			}),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 150, 3.4, HALO, "snap", "linearOut", {
				size_keys = { { 0, 3.2 }, { 1, 3.2 } },
				count = 1,
				rate = 0,
				lifetime = 0.15,
				locked_to_part = true,
				alpha_keys = { { 0, 0.6 }, { 0.6, 0.65 }, { 1, 0.7 } },
				neon = true,
			}),
			em(
				"flight_smear",
				"SPARKS",
				"StreakClean",
				"full",
				0,
				150,
				2.4,
				{ ARC, AMBER, EDGE },
				"snap",
				"linearOut",
				{
					size_keys = { { 0, 2.6 }, { 1, 2.6 } }, -- r13b: constant width
					count = 1,
					rate = 0,
					lifetime = 0.2,
					locked_to_part = true,
					att_offset = { 0, 0, 2.69 },
					speed_range = { 0.2, 0.5 },
					spread = 5,
					squash = -0.15,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					alpha_keys = { { 0, 0.4 }, { 0.8, 0.45 }, { 1, 0.5 } },
					neon = true,
				}
			),
			flightRibbon,
		},
	},
	hit = {
		normal = hit("", 1, 2),
		heavy = hit("_heavy", 1.3, 3),
		boss = hit("_boss", 1.6, 4),
	},
	ability = {
		{
			-- Boosted shot: one straight arc main enemy -> chainTo (ctx.from / ctx.to), the smaller bloom lands at +120 ms
			name = "chain",
			dur_ms = 420,
			layers = {
				layer(
					"beam",
					"proc_arc",
					"TRAIL",
					"low",
					"SoftGlow",
					0,
					150,
					0.9,
					{ CORE }, -- a beam takes one colour + width only (no FF8A00 end, no transparency)
					"snap", -- constant width to 85 percent, no taper to a wedge
					"linearOut",
					{}
				),
				em(
					"proc_extra_core",
					"FLASH",
					"SoftGlow",
					"full",
					120,
					100,
					0.9,
					{ FLASH, CORE, ARC },
					"snap",
					"linearOut",
					{
						count = 1,
						lifetime = 0.1,
						size_keys = { { 0, 0.4 }, { 0.4, 0.9 }, { 1, 0.3 } },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
						neon = true,
					}
				),
				em("proc_extra_glow", "GLOW", "SoftGlow", "low", 120, 300, 1.8, BODY, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_keys = { { 0, 0.7 }, { 0.33, 1.8 }, { 1, 2.2 } },
					alpha_keys = { { 0, 0.2 }, { 0.4, 0.4 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			-- fire telegraph of a boosted shot (server rec.Boosted at launch): played IN ADDITION to beats.fire; the gather turns gold
			name = "fire_special",
			dur_ms = 240,
			layers = {
				em("fs_gather", "GLOW", "SoftGlow", "low", 0, 120, 2.4, { ARC, ARC, AMBER }, "snap", "linearOut", {
					count = 1,
					lifetime = 0.12,
					size_keys = { { 0, 2.4 }, { 1, 0.5 } },
					alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("fs_flash", "FLASH", "HardGlow", "low", 60, 100, 1.6, { FLASH, CORE, ARC }, "snap", "linearOut", {
					count = 1,
					lifetime = 0.1,
					size_keys = { { 0, 0.8 }, { 0.4, 1.6 }, { 1, 0.4 } },
					alpha_keys = { { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } },
					neon = true,
				}),
				em("fs_motes", "SPARKS", "CometHead", "full", 0, 200, 1.4, SPARK, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.35,
					speed_range = { 4, 9 },
					spread = 180,
					drag = 3,
					squash = -0.2,
					orient = "VelocityParallel",
					size_keys = { { 0, 1.4 }, { 1, 0.3 } },
					alpha_keys = { { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [3] jump: a brief impact on the enemy selected by the kill jump
			name = "jump",
			dur_ms = 300,
			layers = {
				layer("beam", "jump_arc", "TRAIL", "low", "SoftGlow", 0, 150, 0.45, { ARC }, "snap", "linearOut", {}),
				em("jump_flash", "FLASH", "Sparkle4", "low", 0, 180, 2.0, BODY, "outCubic", "linearOut", { count = 1, lifetime = 0.18, size_start = 0.5, neon = true }),
				em("jump_sparks", "SPARKS", "Ember", "full", 0, 250, 0.5, SPARK, "linearOut", "linearOut", { count = 3, lifetime = 0.25, speed_range = { 3, 7 }, spread = 180, drag = 4, neon = true }),
			},
		},
		{ -- [4] static: a small electric glint marks the stunned enemy
			name = "static",
			dur_ms = 350,
			layers = {
				em("static_bolt", "CORE", "Bolt", "low", 0, 300, 2.2, BODY, "snap", "linearOut", { count = 1, lifetime = 0.3, rot = { -15, 15 }, neon = true }),
				em("static_glint", "FLASH", "Sparkle4", "full", 0, 200, 1.5, { FLASH, CORE, ARC }, "snap", "linearOut", { count = 1, lifetime = 0.2, neon = true }),
			},
		},
		{ -- [5] flash: a compact burst accompanies the rapid hits
			name = "flash",
			dur_ms = 300,
			layers = {
				em("flash_core", "FLASH", "StarBurst", "low", 0, 160, 2.2, { FLASH, CORE, ARC }, "snap", "linearOut", { count = 1, lifetime = 0.16, neon = true }),
				em("flash_streaks", "SPARKS", "ThinStreak", "full", 0, 250, 1.2, SPARK, "linearOut", "linearOut", { count = 3, lifetime = 0.25, speed_range = { 4, 8 }, spread = 180, drag = 5, orient = "VelocityParallel", neon = true }),
			},
		},
		{ -- [6] thunder: a stronger vertical strike for a large enemy
			name = "thunder",
			dur_ms = 450,
			layers = {
				em("thunder_bolt", "CORE", "Bolt", "low", 0, 350, 4.0, { FLASH, CORE, AMBER }, "snap", "linearOut", { count = 1, lifetime = 0.35, att_offset = { 0, 2, 0 }, neon = true }),
				em("thunder_flash", "FLASH", "W2GroundCrack", "low", 80, 300, 4.5, BODY, "outCubic", "linearOut", { count = 1, lifetime = 0.3, anchor = "ground", emit_dir = "Top", speed = 0.01, orient = "VelocityPerpendicular", neon = true }),
			},
		},
		{ -- [7] storm: a small spark at each selected enemy
			name = "storm",
			dur_ms = 300,
			layers = {
				layer("beam", "storm_arc", "TRAIL", "low", "SoftGlow", 0, 150, 0.35, { ARC }, "snap", "linearOut", {}),
				em("storm_bolt", "CORE", "Bolt", "low", 0, 250, 2.0, BODY, "snap", "linearOut", { count = 1, lifetime = 0.25, rot = { -45, 45 }, neon = true }),
				em("storm_sparks", "SPARKS", "Ember", "full", 0, 250, 0.5, SPARK, "linearOut", "linearOut", { count = 3, lifetime = 0.25, speed_range = { 3, 6 }, spread = 180, drag = 4, neon = true }),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "W2GroundCrack", "low", 0, 300, 5.4, { CORE, ARC, AMBER }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1,
				att_offset = { 0, -1.85, 0 }, speed = 0.01, emit_dir = "Top", orient = "VelocityPerpendicular",
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"merge_sparks",
				"SPARKS",
				"HardGlow",
				"low",
				0,
				300,
				1.2,
				{ CORE, ARC, AMBER },
				"linearOut",
				"linearOut",
				{
					count = 3,
					lifetime = 0.5,
					speed_range = { 6, 10 },
					spread = 180,
					att_offset = { 0, 1.4, 0 },
					size_keys = { { 0, 0.9 }, { 0.5, 0.6 }, { 1, 0.15 } },
					neon = true,
				}
			),
		},
	},
	summon = {
		dur_ms = 400,
		layers = {
			em("summon_core", "FLASH", "Bolt", "low", 0, 160, 3.0, { FLASH, CORE, ARC }, "snap", "linearOut", {
				att_offset = { 0, 2.45, 0 }, speed = 4, emit_dir = "Bottom",
				count = 1,
				lifetime = 0.12,
				size_keys = { { 0, 2.4 }, { 1, 1.0 } },
				alpha_keys = { { 0, 0.05 }, { 0.5, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"summon_smoke_dust",
				"SMOKE-DUST",
				"Smoke1",
				"full",
				0,
				300,
				0.8,
				{ SMOKE2, SMOKE3, SMOKE3 },
				"outCubic",
				"linearOut",
				{
					count = 2,
					lifetime = 0.5,
					speed_range = { 1, 3 },
					spread = 180,
					att_offset = { 0, 0.5, 0 },
					size_keys = { { 0, 0.4 }, { 1, 0.8 } },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = false,
				}
			),
			em("summon_sparks", "SPARKS", "Ember", "low", 0, 400, 1.5, SPARK, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.6,
				speed_range = { 4, 8 },
				spread = 40,
				emit_dir = "Top",
				att_offset = { 0, 0.6, 0 },
				neon = true,
			}),
		},
	},
}

return C07
