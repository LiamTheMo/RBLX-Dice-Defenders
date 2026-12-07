--!strict
-- E12 Tether (Epic), schema 2, EMITTER-FIRST (W-155): look only, the server owns the set, target choice and shares.
-- Source: _work_vfx\dice\E12\study.json + emitter_build.md. Zero meshes. The thread between two enemies is the only
-- beam (flat colour + width, a modest line: soft bright bloom under a pale core) with glow / bead emitters at its midpoint;
-- everything else is soft: SoftGlow flashes tinted to the die colour (no Star8 / white), Spike chevrons along the pulse,
-- flat RingThin / RingDash / Shockwave rings, a HexMark decal plate with a turning ArcCircle under each member.
-- Palette (study): #4DD2FF bright, #BFE9FF soft, #1E6F8F base, #0E3445 smoke, #B0B8C0 grey (dying thread). No white stop.
-- Epic cap: 5 layers, 6 emitters per beat (emitters of one role are one layer). Dropped: lights, camera flare light, the
-- pulse badge (R15), summon die_scale. The two draft textures (E12_Chevron / E12_Dash) do not exist yet: Spike (chevron
-- head) and RingDash stand in.
-- Beat map for the wiring (schema-2 play names): ability[1] = pulse, ability[2] = form (one per edge, ctx.from / ctx.to),
-- ability[3] = death (one per edge); status.start / loop / stop = the member mark.
local E12 = {}

local HI, MID, BASE, SMOKE, GREY = "#BFE9FF", "#4DD2FF", "#1E6F8F", "#0E3445", "#B0B8C0"
local RAMP = { HI, MID, BASE } -- pale -> bright -> body
local GLOWC = { MID, BASE, BASE }
local FLASHC = { HI, MID }
local EMB = { HI, MID, BASE }
local DARK = { BASE, SMOKE, SMOKE } -- under-glow for bright ground
local DUSTY = { SMOKE, SMOKE, SMOKE }
local GREYC = { GREY, GREY, BASE }
local A = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } } -- transparency keys: alpha cap ~0.7 on flashes / glows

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

-- Straight thread between ctx.from / ctx.to: flat colour + width, grows with the size curve to `width` studs.
local function beam(id: string, tier: string, at: number, dur: number, width: number, color: string, sizeC: string?)
	return {
		id = id,
		role = "TRAIL",
		kind = "beam",
		tier = tier,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC or "outCubic", alpha = "snap" },
		colors = { color },
		size_studs = { width, width, width },
		count = 0,
	}
end

-- A flat spinning RingDash / ring lying just above the floor (rot not 0 / 90).
local function ring(id: string, tex: string, tier: string, at: number, dur: number, size: number, o: { [string]: any })
	local t: { [string]: any } = {
		flat = true,
		att_offset = { 0, 0.4, 0 },
		rot = { 20, 22 },
		alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "RING", tex, tier, at, dur, size, RAMP, "snap", "linearOut", t)
end

local function plate(id: string, tier: string, dur: number, size: number)
	return {
		id = id,
		role = "DECAL",
		kind = "decal",
		tier = tier,
		texture = "FxTex_HexMark",
		start_ms = 0,
		dur_ms = dur,
		curves = { size = "outCubic", alpha = "snap" },
		colors = { MID },
		size_studs = { size, 1, size },
		count = 0,
		anchor = "ground",
	}
end

-- Hit beat; k grows flash / glow / spikes with the enemy (normal 1, heavy 1.4, boss 1.9). No ring (sheet).
local function hit(sfx: string, k: number, spikes: number, smoke: number, spray: number, boss: boolean)
	local s = k ^ 0.85
	local layers = {
		em(
			"hit_flash" .. sfx,
			"FLASH",
			"Sparkle4",
			"low",
			0,
			250,
			3.6 * s,
			FLASHC,
			"easeOut",
			"decay",
			{ -- fix13h: white-hot centre at hit_01
				count = 1,
				lifetime = 0.25,
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}
		),
		em("hit_spikes" .. sfx, "SPARKS", "Streak", "low", 0, 300, 2.8 * s, RAMP, "linearOut", "linearOut", {
			count = spikes,
			lifetime = 0.25,
			speed_range = { 8, 17 },
			spread = 180,
			squash = -0.2,
			orient = "VelocityParallel",
			rot = { 0, 360 }, -- fix13d: even fan (SpreadAngle clamps at 180)
			alpha_keys = { { 0, 0.6 }, { 0.5, 0.8 }, { 1, 1 } },
			neon = true,
		}),
		em("hit_glow" .. sfx, "GLOW", "SoftGlow", "low", 0, 300, 5.5 * s, GLOWC, "easeOut", "linearOut", {
			count = 1,
			lifetime = 0.6, -- fix13g: survives to hit_03
			alpha_keys = { { 0, 0.75 }, { 0.5, 0.5 }, { 1, 1 } }, -- fix13h: faint at t0 so the star is not washed
			neon = true,
		}),
		em("hit_smoke" .. sfx, "SMOKE-DUST", "Smoke2", "full", 20, 320, 1.0, DUSTY, "outCubic", "linearOut", {
			count = smoke,
			lifetime = 0.5,
			speed_range = { 1, 3 },
			spread = 180,
			alpha_keys = { { 0, 0.4 }, { 1, 1 } },
			neon = false,
		}),
	}
	if spray > 0 then
		table.insert(
			layers,
			em("hit_spray" .. sfx, "SPARKS", "Ember", "full", 0, 300, 0.6 * s, EMB, "linearOut", "linearOut", {
				count = spray,
				lifetime = 0.3,
				speed_range = { 4, 11 },
				spread = 180,
				neon = true,
			})
		)
	end
	if boss then
		table.insert(
			layers,
			em("hit_flare_boss", "FLASH", "SoftGlow", "full", 0, 160, 3.4, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.16,
				att_offset = { 0, 1, 0 },
				alpha_keys = A,
				neon = true,
			})
		)
	end
	return { dur_ms = 420, layers = layers }
end

E12.schema = 2
E12.id = "E12"
E12.name = "Tether"
E12.palette = { hot = HI, mid = MID, cool = BASE }

E12.FORM_MS = 200
E12.PULSE_MS = 120
E12.FADE_MS = 200
E12.REPICK_MS = 200
E12.BEAM_MS = 2000 -- one thread's life; the caller refreshes while the set lives

-- Server share rules (Epics.OnHit): base 0.30 + 0.01 per class step, half on Brutes. The caller reads base and class
-- step from the server config; nothing here is a literal share.
function E12.shareFraction(base: number, classStep: number, isBrute: boolean): number
	local share = base + 0.01 * math.max(classStep, 0)
	return if isBrute then share * 0.5 else share
end

-- Bosses are never set members; a pulse needs a positive server share.
function E12.shouldPulse(share: any, isBoss: any): boolean
	return type(share) == "number" and share > 0 and not isBoss
end

function E12.pulseText(share: number?): string?
	if type(share) ~= "number" or share <= 0 then
		return nil
	end
	return ("%d%%"):format(math.floor(share * 100 + 0.5))
end

-- Threads of a set: 2 members = one thread, 3 = triangle. Index pairs into the member list.
function E12.edges(members: number): { { number } }
	if members == 2 then
		return { { 1, 2 } }
	elseif members >= 3 then
		return { { 1, 2 }, { 2, 3 }, { 3, 1 } }
	end
	return {}
end

E12.beats = {
	idle = {
		dur_ms = 2400,
		loop = true,
		layers = {
			em("idle_rim", "GLOW", "SoftGlow", "low", 0, 2400, 3.0, GLOWC, "easeOut", "snap", {
				count = 1,
				rate = 3,
				lifetime = 1.6,
				size_start = 1.8,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.4, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			-- three nodes at the triangle corners (sheet), not one disc at the centre
			em("idle_nodes", "CORE", "HardGlow", "low", 0, 2400, 0.8, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 4,
				lifetime = 0.9,
				speed_range = { 0.1, 0.3 },
				spread = 20,
				att_offset = { 0, 1, 1.8 },
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_node2", "CORE", "HardGlow", "full", 0, 2400, 0.8, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 4,
				lifetime = 0.9,
				speed_range = { 0.1, 0.3 },
				spread = 20,
				att_offset = { 1.6, 1, -0.9 },
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_node3", "CORE", "HardGlow", "full", 0, 2400, 0.8, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 4,
				lifetime = 0.9,
				speed_range = { 0.1, 0.3 },
				spread = 20,
				att_offset = { -1.6, 1, -0.9 },
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_hum", "SPARKS", "Ember", "full", 0, 2400, 0.7, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 4,
				lifetime = 0.9,
				speed_range = { 0.3, 1 },
				spread = 180,
				att_offset = { 0, 1, 0 },
				neon = true,
			}),
		},
	},
	fire = {
		dur_ms = 200,
		layers = {
			em("fire_gather", "SPARKS", "HardGlow", "low", 0, 100, 0.5, EMB, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.09,
				speed_range = { 4, 8 },
				att_offset = { 0, 1, 0 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				squash = 0,
				neon = true,
			}),
			em("fire_flare", "FLASH", "SoftGlow", "low", 70, 100, 3.2, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = A,
				neon = true,
			}),
			em("fire_flare_bloom", "GLOW", "HardGlow", "full", 70, 110, 2.4, GLOWC, "backOut", "linearOut", {
				count = 1,
				lifetime = 0.11,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	flight = {
		-- core + halo ride the head (locked); tail and motes stay behind (unlocked, Back); live ~19
		dur_ms = 300,
		layers = {
			em("flight_core", "CORE", "HardGlow", "low", 0, 300, 1.2, { MID, MID, BASE }, "snap", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.15,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.55 }, { 0.8, 0.55 }, { 1, 0.85 } },
				neon = true,
			}),
			em("flight_tail", "SPARKS", "StreakRev", "low", 0, 300, 2.6, GLOWC, "snap", "linearOut", {
				count = 1,
				rate = 100, -- live: short dense chain, fat near the head
				lifetime = 0.15,
				size_keys = { { 0, 3.0 }, { 0.4, 1.2 }, { 1, 0.1 } }, -- fix13i: StreakRev (fat head)
				att_offset = { 0, 0, 3.0 }, -- fix13e: 2.6*(0.85+0.7125); fix13c, thinner; r13: one-sided CometTail (wide end on the head)
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 }, -- fix12: trail rule; 2-5 drifted the symmetric Streak ahead of the head
				spread = 2,
				squash = -0.8,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } }, -- fix13f: tail fades toward the far end
				neon = true,
			}),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 300, 1.8, GLOWC, "snap", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.2,
				locked_to_part = true,
				alpha_keys = { { 0, 0.3 }, { 0.8, 0.4 }, { 1, 0.9 } },
				neon = true,
			}),
			em("flight_motes", "SPARKS", "Ember", "full", 0, 300, 0.5, EMB, "linearOut", "linearOut", {
				count = 1,
				rate = 60,
				lifetime = 0.3,
				emit_dir = "Back",
				speed_range = { 1, 3 },
				spread = 40,
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 10, 2, 0, false),
		heavy = hit("_heavy", 1.4, 18, 3, 8, false),
		boss = hit("_boss", 1.9, 24, 4, 8, true),
	},
	-- ability[1] = one paid share (pulse, ctx.from / ctx.to, cf = lookAt source -> target); ability[2] = one thread (form,
	-- refreshed while the set lives); ability[3] = one thread dying (death).
	ability = {
		{
			name = "pulse",
			dur_ms = 400,
			layers = {
				beam("pulse_swell", "low", 0, 180, 0.27, HI), -- sheet: thread swells 0.16 -> 0.27
				em("pulse_head", "FLASH", "SoftGlow", "low", 0, 180, 3.5, FLASHC, "easeOut", "decay", {
					count = 1,
					lifetime = 0.18,
					alpha_keys = A,
					neon = true,
				}),
				em(
					"pulse_chevrons",
					"SPARKS",
					"E12_Chevrons2",
					"low",
					20,
					140,
					3.6,
					{ MID, MID, BASE },
					"snap",
					"linearOut",
					{
						count = 6,
						lifetime = 0.3,
						emit_dir = "Front", -- needs ctx.cf = lookAt(from, to): DiceWiring passes world.lookAt for pulses
						speed_range = { 14, 18 },
						spread = 20, -- fan of arrow streaks
						squash = 0,
						alpha_keys = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } },
						orient = "VelocityParallel",
						neon = true,
					}
				),
				tx("pulse_text", 0, 400, nil, HI, "enemy", 1.2), -- share "30%": needs ctx.badgeText = E12.pulseText(ctx.share)
				em("pulse_halo", "GLOW", "SoftGlow", "full", 0, 160, 2.6, GLOWC, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.16,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "form",
			dur_ms = 2000,
			layers = {
				beam("form_core", "low", 0, 2000, 0.07, HI), -- sheet: bloom 0.5, edge 0.16, core 0.07
				beam("form_edge", "full", 0, 2000, 0.16, MID),
				beam("form_bloom", "low", 0, 2000, 0.5, MID),
				em("form_nodes", "SPARKS", "Sparkle4", "full", 60, 400, 1.4, EMB, "linearOut", "linearOut", {
					count = 4,
					lifetime = 0.4,
					speed_range = { 2, 6 },
					spread = 180,
					rot = { 10, 70 },
					neon = true,
				}),
				em("form_glow", "GLOW", "SoftGlow", "full", 0, 400, 2.8, GLOWC, "easeOut", "linearOut", {
					count = 3,
					lifetime = 0.3,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{
			name = "death",
			dur_ms = 400,
			layers = {
				beam("death_dashes", "low", 0, 200, 0.4, GREY, "pulse"),
				ring("death_dashes_ring", "RingDash", "low", 0, 300, 2.6, {
					count = 2,
					lifetime = 0.3,
					colors = GREYC,
					rot_speed = { 90, 140 },
					att_offset = { 0, 0.6, 0 },
				}),
				em("death_snap", "FLASH", "SoftGlow", "low", 0, 120, 3.0, { GREY, MID }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.12,
					alpha_keys = A,
					neon = true,
				}),
				em(
					"death_motes",
					"SPARKS",
					"Sparkle4",
					"full",
					0,
					300,
					1.2,
					{ HI, GREY, BASE },
					"linearOut",
					"linearOut",
					{
						count = 10,
						lifetime = 0.25,
						speed_range = { 1, 4 },
						spread = 180,
						neon = true,
					}
				),
				em(
					"death_dust",
					"SMOKE-DUST",
					"Smoke2",
					"full",
					0,
					300,
					0.8,
					{ GREY, GREY, SMOKE },
					"outCubic",
					"linearOut",
					{
						count = 2,
						lifetime = 0.3,
						alpha_keys = { { 0, 0.7 }, { 0.5, 0.8 }, { 1, 1 } },
						speed_range = { 0.5, 1.5 },
						spread = 180,
						neon = false,
					}
				),
			},
		},
	},
	status = {
		-- The mark on one member (ground ctx.cf): HexMark decal plate, flat rim ring, turning ArcCircle, a short Spike stem.
		start = {
			dur_ms = 300,
			layers = {
				plate("status_plate", "low", 300, 2.2),
				em("status_flash", "FLASH", "SoftGlow", "full", 0, 250, 1.8, FLASHC, "backOut", "decay", {
					count = 3,
					lifetime = 0.25,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				ring("status_rim", "RingThin", "full", 0, 250, 2.3, {
					count = 1,
					lifetime = 0.25,
					att_offset = { 0, 0.4, 0 },
				}),
				ring("status_arc", "ArcCircle", "low", 40, 250, 1.4, {
					count = 1,
					lifetime = 0.25,
					rot_speed = { 30, 50 },
					att_offset = { 0, 0.6, 0 },
				}),
				em("status_stem", "SPARKS", "Spike", "full", 30, 220, 0.9, RAMP, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.2,
					emit_dir = "Top",
					speed_range = { 2, 3 },
					spread = 0,
					att_offset = { 0, 0.5, 0 },
					squash = -0.6,
					orient = "VelocityParallel",
					neon = true,
				}),
			},
		},
		loop = {
			dur_ms = 1000,
			loop = true,
			layers = {
				ring("loop_plate", "HexMark", "low", 0, 1000, 2.2, {
					rate = 3,
					lifetime = 1.2,
					rot = { 11, 37 },
					att_offset = { 0, 0.5, 0 },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.15 }, { 1, 0.8 } },
				}),
				ring("loop_arc", "ArcCircle", "low", 0, 1000, 1.4, {
					rate = 2.5,
					lifetime = 0.8,
					rot_speed = { 30, 50 },
					att_offset = { 0, 0.6, 0 },
				}),
				em("loop_glow", "GLOW", "SoftGlow", "full", 0, 1000, 2.2, DARK, "outCubic", "linearOut", {
					rate = 3,
					lifetime = 1.0,
					size_start = 1.2,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				ring("loop_rim", "RingThin", "full", 0, 1000, 2.3, {
					rate = 3,
					lifetime = 0.7,
					att_offset = { 0, 0.4, 0 },
				}),
				em("loop_stem", "SPARKS", "Spike", "full", 0, 1000, 0.9, RAMP, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 0.35,
					emit_dir = "Top",
					speed_range = { 2, 3 },
					spread = 0,
					att_offset = { 0, 0.5, 0 },
					squash = -0.6,
					orient = "VelocityParallel",
					neon = true,
				}),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				em("stop_glow", "GLOW", "SoftGlow", "full", 0, 250, 2.4, GLOWC, "easeOut", "linearOut", {
					count = 3,
					lifetime = 0.25,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}),
				ring("stop_ring", "RingThin", "low", 0, 200, 2.6, {
					count = 1,
					lifetime = 0.2,
					att_offset = { 0, 0.5, 0 },
				}),
				em("stop_motes", "SPARKS", "Ember", "full", 0, 200, 0.4, GREYC, "linearOut", "linearOut", {
					count = 4,
					lifetime = 0.2,
					speed_range = { 1, 3 },
					spread = 180,
					att_offset = { 0, 0.6, 0 },
					neon = false,
				}),
			},
		},
	},
	merge = {
		-- thread weave: two flat rings of different size / spin (one turn direction) + a shock ring, stars, flare, motes
		dur_ms = 650,
		layers = {
			em("merge_flare", "FLASH", "SoftGlow", "low", 0, 160, 2.2, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.15,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = A,
				neon = true,
			}),
			ring("merge_weave_a", "RingThin", "low", 0, 600, 3.4, {
				count = 1,
				lifetime = 0.6,
				size_keys = { { 0, 1.2 }, { 0.6, 3.4 }, { 1, 3.8 } },
				rot_speed = { 120, 160 },
				att_offset = { 0, 1.4, 0 },
			}),
			ring("merge_weave_b", "RingDash", "full", 0, 600, 2.8, {
				count = 1,
				lifetime = 0.55,
				size_keys = { { 0, 0.9 }, { 0.6, 2.8 }, { 1, 3.1 } },
				rot = { 50, 52 },
				rot_speed = { 160, 200 },
				att_offset = { 0, 1.2, 0 },
			}),
			em("merge_stars", "SPARKS", "Sparkle4", "full", 0, 300, 0.9, EMB, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.3,
				speed_range = { 4, 9 },
				spread = 180,
				rot = { 10, 70 },
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("merge_motes", "SPARKS", "Ember", "full", 80, 570, 0.5, EMB, "linearOut", "linearOut", {
				count = 8,
				lifetime = 0.5,
				speed_range = { 1.5, 4 },
				spread = 180,
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em("merge_shock", "RING", "Shockwave", "full", 0, 350, 3.4, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 1.0, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	summon = {
		-- three node bursts at the triangle points (0 / 80 / 160 ms), flare, ring and a dashed triangle ring
		dur_ms = 450,
		layers = {
			em("summon_flare", "FLASH", "SoftGlow", "low", 0, 100, 1.8, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = A,
				neon = true,
			}),
			em("summon_node1", "CORE", "SoftGlow", "low", 0, 250, 1.4, GLOWC, "backOut", "linearOut", {
				count = 3,
				lifetime = 0.2,
				att_offset = { 0, 1, 2.8 },
				alpha_keys = { { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("summon_node2", "CORE", "SoftGlow", "full", 80, 250, 1.4, GLOWC, "backOut", "linearOut", {
				count = 3,
				lifetime = 0.2,
				att_offset = { 2.8, 1, -1.6 },
				alpha_keys = { { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("summon_node3", "CORE", "SoftGlow", "full", 160, 250, 1.4, GLOWC, "backOut", "linearOut", {
				count = 3,
				lifetime = 0.2,
				att_offset = { -2.8, 1, -1.6 },
				alpha_keys = { { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
			}),
			em("summon_ring", "RING", "Shockwave", "low", 0, 250, 3.6, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			ring("summon_tri", "RingDash", "full", 100, 250, 2.8, {
				count = 1,
				lifetime = 0.25,
				rot_speed = { 60, 90 },
				att_offset = { 0, 1, 0 },
			}),
		},
	},
}

return E12
