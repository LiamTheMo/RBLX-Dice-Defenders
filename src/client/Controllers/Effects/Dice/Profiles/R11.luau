--!strict
-- TEMPORARY profile for R11 Bassline: a copy of the old R06 profile until this die gets its own VFX pass.
-- R11 Hex (Rare), schema 2, EMITTER-FIRST (W-155/W-193): look only, the server owns every number (mark stacks, boss half).
-- Source: _work_vfx\dice\R11\study.json + emitter_build.md. Zero meshes: the hexagon is the FxTex_HexMark texture (a clean
-- closed hex outline) as a camera-facing core (flight / hit / marks) or a flat ring (hit stamp, idle); glows are SoftGlow,
-- ticks are plain HardGlow dots, the trail is an aimed Streak. No star, no rays, no hexagram, no occult circle: the HexMark
-- ring and the ArcCircle ring are never in the same beat.
-- Rare cap: 4 layers per beat, 6 emitters per effect, live <= 60. Palette: lilac #E0AAFF, violet #C77DFF, body #5B2A86.
-- Hot -> cool: #E0AAFF -> #C77DFF -> #5B2A86. No white stops anywhere.
local R11 = {}

local LIGHT, GLOW, BODY = "#E0AAFF", "#C77DFF", "#5B2A86"
local RAMP = { LIGHT, GLOW, BODY }
local HALO = { GLOW, BODY, BODY }
local MARK = { LIGHT, GLOW, GLOW }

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

-- A flat hexagon ring lying on the floor (VelocityPerpendicular + speed 0.01 = degenerate-safe flat orientation).
local function flatHex(id: string, tier: string, at: number, dur: number, size: number, o: { [string]: any })
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		upright = true,
		orient = "VelocityPerpendicular",
		speed = 0.01,
		spread = 0,
		rot = { 11, 37 },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "RING", "HexMark", tier, at, dur, size, RAMP, "outCubic", "linearOut", t)
end

-- Hit beat; k grows flash / core / ring / ticks with the enemy (normal 1, heavy 1.45, boss 2.0).
local function hit(sfx: string, durMs: number, k: number, ticks: number, ring: number)
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_flash" .. sfx,
				"FLASH",
				"SoftGlow", -- fix13c: round lilac flash (HexFlash3 rendered blue with spikes; sprite not regenerated)
				"low",
				0,
				100,
				3.4 * k,
				{ "#F4E6FF", LIGHT, GLOW },
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.1,
					size_start = 3.0 * k, -- fix13b: bolder pale-lilac flash from frame 1
					att_offset = { 0, 0.6, 0 },
					alpha_keys = { { 0, 0 }, { 0.5, 0.15 }, { 1, 1 } },
					neon = true,
				}
			),
			-- soft violet core only (a camera-facing hexagon here doubled up with the flat ring)
			em(
				"hit_core" .. sfx,
				"CORE",
				"SoftGlow",
				"low",
				0,
				120,
				2.2 * k,
				{ GLOW, GLOW, GLOW }, -- fix8: no pale centre
				"easeOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.12,
					size_start = 1.4 * k, -- fix13b: no tiny-hex frame before the glow
					att_offset = { 0, 0.9 * k, 0 },
					alpha_keys = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
					neon = true,
				}
			),
			-- flat stamp: 0.3 -> 1 in 120 ms, then holds and fades to the beat end
			flatHex("hit_ring" .. sfx, "low", 0, durMs - 30, ring, {
				upright = false, -- round 3: the edge-on flat stamp read as a vertical "!"; camera-facing hex ring instead
				orient = "FacingCamera",
				att_offset = { 0, 0.9, 0 },
				size_keys = { { 0, 0.5 * ring }, { 0.2, ring }, { 1, ring } },
				alpha_keys = { { 0, 0.6 }, { 0.2, 0.6 }, { 0.6, 0.75 }, { 1, 1 } },
			}),
			-- plain tick dots thrown round the ring, jittered speeds (no equal spacing read)
			em(
				"hit_ticks" .. sfx,
				"SPARKS",
				"HardGlow",
				"full",
				0,
				450,
				0.55 * k ^ 0.5, -- fix6: dots 0.34 -> 0.55 (read 0.2 stud)
				{ GLOW, GLOW, BODY },
				"linearOut",
				"linearOut",
				{
					count = ticks,
					lifetime = 0.45,
					speed_range = { 4 * k ^ 0.5, 9 * k ^ 0.5 },
					-- default Top emission: the Disc lies flat, so Outward is radial on the ground (Front stood it up as a column)
					spread = 180,
					drag = 4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	}
end

R11.schema = 2
R11.id = "R11"
R11.name = "Bassline"
R11.palette = { hot = LIGHT, mid = GLOW, cool = BODY }

R11.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2400, 2.6, HALO, "linearOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 2.4,
				flat = true,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			-- a faint flat hexagon turning slowly under the die
			flatHex("idle_hex", "low", 0, 2400, 4.4, {
				count = 1,
				rate = 0.5,
				lifetime = 2,
				size_start = 4.4,
				att_offset = { 0, 0.5, 0 },
				rot_speed = { 20, 30 },
				alpha_keys = { { 0, 0.65 }, { 0.5, 0.55 }, { 1, 1 } },
			}),
			em("idle_motes", "SPARKS", "HardGlow", "full", 0, 2400, 0.3, RAMP, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				speed_range = { 0.3, 0.9 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 100,
		layers = {
			em("fire_glow", "GLOW", "SoftGlow", "low", 0, 100, 2.6, HALO, "easeIn", "linearOut", {
				count = 1,
				lifetime = 0.1,
				size_start = 1.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			-- the hexagon forms on the die front
			em("fire_core", "CORE", "HexMark", "low", 0, 100, 1.8, MARK, "easeIn", "linearOut", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1.2, 0 },
				size_keys = { { 0, 0.6 }, { 1, 1.8 } },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"fire_sparks",
				"SPARKS",
				"HardGlow",
				"full",
				0,
				100,
				0.3,
				{ LIGHT, LIGHT, GLOW },
				"linearOut",
				"linearOut",
				{
					count = 3,
					lifetime = 0.14,
					speed_range = { 4, 7 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	flight = {
		-- core + halo ride the shot (locked_to_part); the trail and sparks are NOT locked, emitted Back so they stay behind.
		-- 4 layers, live ~36.
		dur_ms = 300,
		layers = {
			em("fl_core", "CORE", "HexMark", "low", 0, 300, 1.44, { GLOW, GLOW, GLOW }, "snap", "linearOut", {
				lifetime = 0.6,
				count = 1,
				rate = 10,
				lifetime = 0.3, -- round 3: overlapping particles so the hex never drops out mid-flight; fix 5: GLOW-only tint, stacked additive pale rim went cream
				locked_to_part = true,
				rot = { 0, 0 },
				rot_speed = { 0, 0 }, -- fix13: identical overlapping hexes, no ragged octagon
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } }, -- fix6: alpha cap 0.8, no rim bloom to a circle
				neon = false,
			}),
			em("fl_glow", "SPARKS", "SoftGlow", "full", 0, 300, 2.8, HALO, "snap", "linearOut", {
				count = 1,
				rate = 15,
				lifetime = 0.3,
				locked_to_part = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } }, -- r12: filled glow
				neon = true,
			}),
			-- wide violet streak behind the shot, aimed along the path
			em("fl_trail", "SPARKS", "Streak", "low", 0, 300, 3.0, { GLOW, GLOW, BODY }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.5,
				emit_dir = "Front",
				att_offset = { 0, 0, 4.4 }, -- fix13b: +0.5 so no spear line crosses the core; centred streak: spawn a full half-length (+margin) behind so no tip sits ahead of the core
				speed_range = { 2, 4 },
				spread = 2,
				squash = -0.6,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_sparks", "SPARKS", "HardGlow", "full", 0, 300, 0.8, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.4,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 1, 3 },
				spread = 40,
				alpha_keys = { { 0, 0.3 }, { 0.7, 0.5 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 570, 1, 6, 2.6),
		heavy = hit("_heavy", 600, 1.45, 8, 3.2),
		boss = hit("_boss", 650, 2.0, 10, 3.8),
	},
	ability = {
		-- [1] the hex stack pop (OWNED_FIELD Hx rises): the stamp ring is the hit's own, so this is glow + pop + flash.
		{
			name = "stack_pop",
			dur_ms = 220,
			layers = {
				em("mk_telegraph", "GLOW", "SoftGlow", "low", 0, 100, 3.0, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.1,
					size_start = 1.2,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("mk_pop", "CORE", "HexMark", "low", 120, 100, 2.4, MARK, "backOut", "linearOut", {
					count = 1,
					lifetime = 0.1,
					att_offset = { 0, 2.2, 0 },
					size_keys = { { 0, 0.6 }, { 0.5, 2.4 }, { 1, 2.2 } },
					alpha_keys = { { 0, 0.05 }, { 0.6, 0.15 }, { 1, 1 } },
					neon = true,
				}),
				em("mk_pop_flash", "FLASH", "SoftGlow", "low", 120, 100, 2.6, RAMP, "easeOut", "decay", {
					count = 1,
					lifetime = 0.1,
					size_start = 1.2,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.4, 0.3 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	status = {
		-- Held hex mark (played at ctx.cf, so everything is lifted): one hexagon above the enemy, a dark-violet ring on the
		-- floor and a glow. The stack count is not drawn (server Hx; the stack pop ability beat marks each rise).
		start = {
			dur_ms = 400,
			layers = {
				em("st_start_marks", "CORE", "HexMark", "low", 0, 400, 0.6, MARK, "backOut", "linearOut", {
					count = 1,
					lifetime = 0.4,
					att_offset = { 0, 2.2, 0 },
					size_keys = { { 0, 0.2 }, { 0.3, 0.6 }, { 1, 0.55 } },
					alpha_keys = { { 0, 0.25 }, { 0.6, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("st_start_ring", "RING", "HardGlow", "low", 0, 400, 1.6, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					upright = true,
					orient = "VelocityPerpendicular",
					speed = 0.01,
					spread = 0,
					rot = { 11, 37 },
					att_offset = { 0, 0.4, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.65 }, { 1, 1 } },
					neon = true,
				}),
				em("st_start_glow", "GLOW", "SoftGlow", "full", 0, 400, 2.0, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.0,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.75 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		loop = {
			dur_ms = 1200,
			loop = true,
			layers = {
				em("st_loop_marks", "CORE", "HexMark", "low", 0, 1200, 1.4, MARK, "snap", "linearOut", {
					count = 1,
					rate = 0.5,
					lifetime = 2,
					size_start = 1.4,
					att_offset = { 0, 2.2, 0 },
					size_keys = { { 0, 1.35 }, { 0.5, 1.5 }, { 1, 1.35 } },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("st_loop_ring", "RING", "HardGlow", "low", 0, 1200, 1.6, HALO, "snap", "linearOut", {
					count = 1,
					rate = 0.5,
					lifetime = 2,
					size_start = 1.6,
					upright = true,
					orient = "VelocityPerpendicular",
					speed = 0.01,
					spread = 0,
					rot = { 11, 37 },
					rot_speed = { 18, 22 },
					att_offset = { 0, 0.4, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}),
				em("st_loop_glow", "GLOW", "SoftGlow", "full", 0, 1200, 2.0, HALO, "snap", "snap", {
					count = 1,
					rate = 0.5,
					lifetime = 2,
					size_start = 2.0,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		stop = {
			dur_ms = 400,
			layers = {
				-- the mark dissolves into streak bits flung tangent-out; the ring fades wider
				em(
					"st_marks_dissolve",
					"CORE",
					"HardGlow",
					"low",
					0,
					300,
					0.4,
					{ GLOW, GLOW, BODY },
					"linearOut",
					"linearOut",
					{
						count = 3,
						lifetime = 0.4,
						speed_range = { 0.7, 1.2 },
						spread = 0,
						shape = "Disc",
						shape_style = "Surface",
						shape_in_out = "Outward",
						emit_dir = "Front",
						att_offset = { 0, 2.2, 0 },
						alpha_keys = { { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } },
						neon = true,
					}
				),
				em("st_ring_fade", "RING", "HardGlow", "low", 0, 400, 2.0, HALO, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.6,
					upright = true,
					orient = "VelocityPerpendicular",
					speed = 0.01,
					spread = 0,
					rot = { 11, 37 },
					att_offset = { 0, 0.4, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 500,
		layers = {
			em("mg_ring", "RING", "RingThin", "low", 0, 350, 3.0, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("mg_stars", "SPARKS", "HardGlow", "low", 0, 350, 0.3, { GLOW, GLOW, BODY }, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.45,
				speed_range = { 5, 9 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				rot = { 5, 40 },
				rot_speed = { -90, 90 },
				neon = true,
			}),
			em("mg_flash", "FLASH", "SoftGlow", "low", 0, 200, 3.2, { LIGHT, LIGHT, GLOW }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 1.0,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.4, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			-- motes spiralling in toward the die
			em("mg_motes", "SPARKS", "HardGlow", "full", 0, 300, 0.4, { GLOW, GLOW, BODY }, "linearOut", "linearOut", {
				rate = 8,
				lifetime = 0.4,
				speed_range = { 3, 5 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.4 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			em("sm_core", "CORE", "HexMark", "low", 0, 250, 2.6, MARK, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.5 }, { 1, 3.4 } },
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.35 }, { 1, 1 } },
				neon = true,
			}),
			em("sm_ring", "RING", "RingThin", "low", 200, 250, 3.4, HALO, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				size_start = 1.0,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("sm_glow", "GLOW", "SoftGlow", "full", 0, 450, 3.6, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 1.2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

-- Per-stack status looks (resolveBeat picks status beats by stage only, so these are extra ability[] entries; DiceWiring
-- plays one as the held loop instead of status.loop, status.start / stop stay): ability[1 + n] = n stacked hexagons
-- (n 1..3, slot i at y = 2.2 + (i - 1) * 1.2), ability[4 + n] = the same for a boss (marks half bright, ring and glow dimmer).
local function hexStack(n: number, boss: boolean)
	local sfx = if boss then "_boss" else ""
	local layers = {}
	for i = 1, n do
		table.insert(
			layers,
			em(
				("hx%d_mark%d%s"):format(n, i, sfx),
				"CORE",
				"HexMark",
				if i == 1 then "low" else "full",
				0,
				1200,
				1.2,
				MARK,
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 0.5,
					lifetime = 2,
					size_start = 1.2,
					att_offset = { 0, 2.2 + (i - 1) * 1.2, 0 },
					size_keys = { { 0, 1.15 }, { 0.5, 1.25 }, { 1, 1.15 } },
					alpha_keys = if boss
						then { { 0, 0.55 }, { 0.5, 0.5 }, { 1, 1 } }
						else { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
					neon = true,
				}
			)
		)
	end
	table.insert(
		layers,
		em(("hx%d_ring%s"):format(n, sfx), "RING", "HardGlow", "low", 0, 1200, 1.6, HALO, "snap", "linearOut", {
			count = 1,
			rate = 0.5,
			lifetime = 2,
			size_start = 1.6,
			upright = true,
			orient = "VelocityPerpendicular",
			speed = 0.01,
			spread = 0,
			rot = { 11, 37 },
			rot_speed = { 18, 22 },
			att_offset = { 0, 0.4, 0 },
			alpha_keys = if boss
				then { { 0, 0.7 }, { 0.5, 0.65 }, { 1, 1 } }
				else { { 0, 0.55 }, { 0.5, 0.45 }, { 1, 1 } },
			neon = true,
		})
	)
	table.insert(
		layers,
		em(("hx%d_glow%s"):format(n, sfx), "GLOW", "SoftGlow", "full", 0, 1200, 2.0, HALO, "snap", "snap", {
			count = 1,
			rate = 0.5,
			lifetime = 2,
			size_start = 2.0,
			att_offset = { 0, 0.9, 0 },
			alpha_keys = if boss
				then { { 0, 0.85 }, { 0.5, 0.8 }, { 1, 1 } }
				else { { 0, 0.7 }, { 0.5, 0.6 }, { 1, 1 } },
			neon = true,
		})
	)
	return { name = ("hex%d%s"):format(n, sfx), dur_ms = 1200, loop = true, layers = layers }
end

for _, boss in { false, true } do
	for n = 1, 3 do
		table.insert(R11.beats.ability, hexStack(n, boss))
	end
end

return R11
