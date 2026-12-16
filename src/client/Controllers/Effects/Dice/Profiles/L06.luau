--!strict
-- TEMPORARY profile for L06 Phantom: a copy of the old L09 profile until this die gets its own VFX pass.
-- L06 Nexus (Legendary), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (link count, the 15%
-- share, Brute half, Boss never linked, 5 s expiry); nothing here gates damage or a reward. Source: spec L06-nexus.md +
-- _work_vfx\dice\L06\study.json, emitter_build.md. Zero meshes: nodes are HardGlow dots, the orb a SoftGlow, hexagons are
-- HexMark (flat emitter or ground decal), the flight core an aimed Streak, strands are beams (colour + width only).
-- Palette: pale nodes #D9E6FF, strands/glow #5CC8FF, body #1B4FA0 (dark under-layer so glows read on bright ground); no #FFFFFF.
-- Legendary: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, flight head locked_to_part only.
-- The web helpers (edges, rippleSchedule, shouldRipple, shareFraction) stay for DiceWiring.webSet (closed ring, never chords).
local L06 = {}

local PALE, GLOW, BODY = "#D9E6FF", "#5CC8FF", "#1B4FA0"
local RED = "#E5484D" -- only the boss-bounce X marker (the sheet draws it red)
local RAMP = { PALE, GLOW, GLOW } -- cores, stars, sparks
local HEAT = { GLOW, GLOW, BODY } -- glows end deep blue so they read on bright ground
local LINE = { PALE, GLOW, GLOW } -- streaks

L06.schema = 2
L06.id = "L06"
L06.name = "Phantom"
L06.palette = { hot = PALE, mid = GLOW, cool = BODY }

L06.LINK_MS = 300
L06.RIPPLE_STEP_MS = 150
L06.RIPPLE_DELAY_MS = 300
L06.RELINK_MS = 250
L06.FADE_MS = 250
L06.MAX_LINKS = 6

-- Server share rules: base + 0.01 per class from 7 (class 7 = one step), the Brute multiplier from the server config.
function L06.shareFraction(base: number, class: number, bruteMult: number?): number
	return (base + 0.01 * math.max(class - 6, 0)) * (bruteMult or 1)
end

function L06.shouldRipple(share: any, isBoss: any): boolean
	return type(share) == "number" and share > 0 and not isBoss
end

function L06.shareText(share: number?): string?
	if type(share) ~= "number" or share <= 0 then
		return nil
	end
	return ("%d%%"):format(math.floor(share * 100 + 0.5))
end

-- Strands of a web: a closed ring joining neighbours only (2 members = one strand, 6 = hexagon). Index pairs.
function L06.edges(members: number): { { number } }
	local n = math.min(members, L06.MAX_LINKS)
	if n == 2 then
		return { { 1, 2 } }
	end
	local out = {}
	if n >= 3 then
		for i = 1, n do
			out[i] = { i, i % n + 1 }
		end
	end
	return out
end

-- Ripple order: one strand every 150 ms round the ring, delayed 300 ms when the link has just formed.
function L06.rippleSchedule(members: number, formation: boolean): { { edge: number, t: number } }
	local out = {}
	local start = if formation then L06.RIPPLE_DELAY_MS else 0
	for i in L06.edges(members) do
		out[i] = { edge = i, t = start + (i - 1) * L06.RIPPLE_STEP_MS }
	end
	return out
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

-- Non-emitter layer (decal, beam, light, screen): size = size_studs.
-- Floating text label (schema-2 text layer): ctx.badgeText (server value) wins, else the static sheet string.
local function tx(id: string, at: number, dur: number, text: string?, color: string, anchor: string, rise: number)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full", -- Low keeps <= 2 non-flash layers: the label is dropped on Low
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

local function plain(
	id: string,
	role: string,
	kind: string,
	tier: string,
	at: number,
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
		start_ms = at,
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

local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies flat

-- Flat decal (ground by default; anchor "die" lies on the die top).
local function dc(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	alphaC: string,
	anchor: string?
)
	return plain(id, role, "decal", tier, at, dur, { s, 1, s }, { GLOW, GLOW, GLOW }, "outCubic", alphaC, {
		texture = "FxTex_" .. tex,
		anchor = anchor or "ground",
	})
end

-- Straight strand between ctx.from / ctx.to: flat colour + width, grows with the size curve to `width` studs.
local function beam(id: string, tier: string, at: number, dur: number, width: number, sizeC: string)
	return plain(id, "TRAIL", "beam", tier, at, dur, { width, width, width }, { GLOW }, sizeC, "snap")
end

local function light(
	id: string,
	tier: string,
	at: number,
	dur: number,
	range: number,
	peak: number,
	alphaC: string,
	anchor: string
)
	return plain(
		id,
		"LIGHT",
		"light",
		tier,
		at,
		dur,
		{ range, peak, 1 },
		{ GLOW },
		"easeInOut",
		alphaC,
		{ anchor = anchor }
	)
end

local function glow(
	id: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } =
		{ count = 1, lifetime = dur / 1000, size_start = 0.35 * s, alpha_keys = SOFT(0.4, 0.6, 1) }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow (never a Star), tinted to the die colour, alpha capped ~0.65.
local function flash(id: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = { count = 1, lifetime = 0.1, size_start = 0.5 * s, alpha_keys = SOFT(0.35, 0.5, 1) }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, { PALE, GLOW }, "easeOut", "decay", t)
end

-- Network node: a small round HardGlow dot (a pale bead), burst or rate.
local function nodes(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any })
	local t: { [string]: any } = {
		lifetime = 0.2,
		squash = 0,
		size_keys = { { 0, 0.5 * s }, { 0.4, s }, { 1, 0.3 * s } },
		alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "CORE", "HardGlow", tier, at, dur, s, RAMP, "outCubic", "linearOut", t)
end

-- Summon nodes: a fixed pair (leader + follower, speeds differ) starts at a fixed offset and flies at the die along one axis;
-- three of these (+x, -x, +y) = six nodes, deterministic (no random disc positions). Deep-blue end, no pale stops.
local function sumNodes(id: string, tier: string, off: { number }, dir: string)
	return em(id, "CORE", "HardGlow", tier, 0, 300, 1.4, { GLOW, GLOW, BODY }, "linearOut", "linearOut", {
		count = 2,
		lifetime = 0.3,
		speed_range = { 6.5, 9 },
		spread = 0,
		emit_dir = dir,
		squash = 0,
		att_offset = off,
		size_keys = { { 0, 1.4 }, { 0.7, 1.0 }, { 1, 0.5 } },
		alpha_keys = { { 0, 0.15 }, { 0.6, 0.25 }, { 1, 0.8 } },
		neon = true,
	})
end

-- Star core of the hit: Star4 with unequal spin (never an equal-armed plus).
local function star(id: string, tier: string, at: number, dur: number, s: number, colors: { string }?)
	return em(id, "CORE", "Star4", tier, at, dur, s, colors or RAMP, "outCubic", "linearOut", {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.4 * s,
		rot = { 8, 38 },
		rot_speed = { -40, -15 },
		alpha_keys = { { 0, 0.2 }, { 0.5, 0.35 }, { 1, 1 } },
	})
end

local function sparks(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	speed: { number },
	life: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = n,
		lifetime = life,
		speed_range = speed,
		spread = 180,
		rot = { 8, 52 },
		rot_speed = { -90, 90 },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Sparkle4", tier, at, dur, 0.5, RAMP, "linearOut", "linearOut", t)
end

-- Flat hexagon lying on the ground (loop / pulse): HexMark with the proven flat-ring fields.
local function hex(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any })
	local t: { [string]: any } = {
		orient = FLAT.orient,
		speed = FLAT.speed,
		spread = FLAT.spread,
		rot = { 11, 37 },
		att_offset = { 0, 0.5, 0 },
		alpha_keys = SOFT(0.35, 0.45, 1),
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "RING", "L09_Web2", tier, at, dur, s, { GLOW, GLOW, BODY }, "outCubic", "linearOut", t)
end

-- Hit beat. normal / heavy / boss grow clearly (core 2.0 / 3.0 / 4.0, glow 3.0 / 4.2 / 5.6). Study smoke, flare + god-rays,
-- light and nudge are dropped on heavy / boss: the 6-layer Legendary cap (spec dropped list).
local function hit(kind: string): { [string]: any }
	if kind == "normal" then
		return {
			dur_ms = 300,
			layers = {
				flash("hit_flash", 0, 50, 2.0),
				star("hit_core", "low", 0, 160, 2.8, { "#5CC8FF", "#5CC8FF", BODY }),
				dc("hit_ring", "RING", "HexMark", "full", 0, 300, 3.4, "linearOut"),
				glow("hit_glow", "low", 0, 300, 3.0, HEAT),
				sparks("hit_sparks", "full", 0, 300, 5, { 3, 8 }, 0.45),
			},
		}
	elseif kind == "heavy" then
		return {
			dur_ms = 420,
			layers = {
				flash("hit_flash_heavy", 0, 60, 2.8),
				star("hit_core_heavy", "low", 0, 200, 3.0),
				dc("hit_ring_heavy", "RING", "HexMark", "full", 0, 350, 3.6, "linearOut"),
				dc("hit_shock_heavy", "RING", "Shockwave", "full", 0, 350, 5.0, "linearOut"),
				sparks("hit_sparks_heavy", "full", 0, 420, 6, { 4, 9 }, 0.6),
				glow("hit_glow_heavy", "low", 0, 350, 4.2, HEAT),
			},
		}
	end
	return {
		dur_ms = 650,
		layers = {
			flash("hit_flash_boss", 0, 80, 3.8),
			star("hit_core_boss", "low", 0, 260, 4.0),
			dc("hit_ring_boss", "RING", "HexMark", "full", 0, 450, 4.6, "linearOut"),
			dc("hit_shock_boss", "RING", "Shockwave", "full", 0, 450, 7.0, "linearOut"),
			sparks("hit_sparks_boss", "full", 0, 500, 10, { 4, 10 }, 0.8),
			glow("hit_glow_boss", "low", 0, 450, 5.6, HEAT),
		},
	}
end

L06.beats = {
	-- Idle (3000 loop): glass orb 1.8 above the top (SoftGlow), tilted ring turning round it, six node dots, motes, die glow.
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 3000, 4.0, 0.4, "pulse", "die"),
			em("idle_orb", "CORE", "SoftGlow", "low", 0, 3000, 1.3, HEAT, "easeInOut", "pulse", {
				count = 1, -- burst at t=0: no empty first frames
				rate = 1.5,
				lifetime = 2,
				size_start = 1.0,
				att_offset = { 0, 1.8, 0 },
				alpha_keys = SOFT(0.6, 0.5, 0.6), -- transparency: never near-white
			}),
			em("idle_ring", "RING", "RingThin", "low", 0, 3000, 2.2, { GLOW, GLOW, BODY }, "easeInOut", "pulse", {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 2.0,
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				rot = { 11, 37 },
				rot_speed = { -40, -25 },
				att_offset = { 0, 1.8, 0 },
				alpha_keys = SOFT(0.6, 0.5, 0.7),
				neon = true,
			}),
			nodes("idle_nodes", "full", 0, 3000, 0.5, {
				count = 6, -- the six linked nodes, visible from t=0
				rate = 3.5,
				lifetime = 1.8,
				speed_range = { 0.3, 0.8 },
				spread = 180,
				att_offset = { 0, 1.8, 0 },
			}),
			sparks("idle_motes", "full", 0, 3000, 1, { 0.6, 1.2 }, 1.5, {
				rate = 2,
				spread = 20,
				emit_dir = "Top",
				att_offset = { 0, 1.8, 0 },
				size_start = 0.3,
			}),
			glow("idle_glow", "full", 0, 3000, 3.0, HEAT, {
				rate = 2,
				count = 1,
				lifetime = 1.6,
				size_start = 2.0,
				flat = true,
				att_offset = { 0, 1, 0 },
				alpha_keys = SOFT(0.8, 0.6, 0.8),
			}),
		},
	},
	-- Fire (230): hexagon lights on the die top, nodes swell, bits flow in, flash at launch (180-230).
	fire = {
		dur_ms = 230,
		layers = {
			dc("fire_hex", "RING", "L09_Web2", "full", 0, 180, 2.4, "snap", "die"),
			nodes("fire_nodes", "low", 0, 180, 1.5, {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.6 }, { 0.6, 1.5 }, { 1, 1.1 } },
			}),
			em("fire_inflow", "SPARKS", "HardGlow", "full", 0, 180, 0.4, RAMP, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.2,
				speed_range = { 4, 7 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				squash = 0,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			flash("fire_flash", 180, 50, 1.8, { att_offset = { 0, 1, 0 } }),
			light("fire_light", "full", 0, 180, 3.0, 1.0, "easeIn", "die"),
		},
	},
	-- Flight (200): aimed core streak + steady bead ride the head (locked), halo locked; trail and glints stay behind (Back).
	flight = {
		dur_ms = 500,
		layers = {
			em(
				"flight_core",
				"CORE",
				"Streak",
				"low",
				0,
				500,
				1.8,
				{ "#5CC8FF", "#5CC8FF", "#D9E6FF" },
				"easeOut",
				"linearOut",
				{
					rate = 36,
					lifetime = 0.35,
					size_start = 1.2,
					speed = { 0.3, 0.8 },
					spread = 4,
					squash = -0.3,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					att_offset = { 0, 0, 1.25 },
					locked_to_part = true,
					alpha_keys = { { 0, 0.25 }, { 0.7, 0.4 }, { 1, 1 } },
				}
			),
			em("flight_head", "CORE", "HardGlow", "full", 0, 500, 1.5, { GLOW, GLOW, GLOW }, "snap", "linearOut", {
				rate = 18,
				count = 1,
				lifetime = 0.3,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } },
			}), -- emissive (neon) so the bead reads #D9E6FF, not matte grey
			em(
				"flight_trail",
				"SPARKS",
				"Streak",
				"low",
				0,
				500,
				1.8,
				{ GLOW, GLOW, BODY },
				"linearOut",
				"linearOut",
				{
					rate = 40,
					lifetime = 0.6,
					speed = { 1, 3 },
					spread = 4,
					squash = -0.2,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					att_offset = { 0, 0, 1.75 },
					size_start = 1.8,
					alpha_keys = { { 0, 0.3 }, { 0.8, 0.6 }, { 1, 1 } },
				}
			),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 500, 2.2, HEAT, "linearOut", "linear", {
				rate = 10,
				lifetime = 0.3,
				size_start = 1.2,
				locked_to_part = true,
				alpha_keys = SOFT(0.5, 0.65, 1),
			}),
			sparks("flight_glint", "full", 0, 500, 2, { 1.5, 3.5 }, 0.6, {
				rate = 12,
				spread = 40,
				emit_dir = "Back",
			}),
			light("flight_light", "full", 0, 500, 3.0, 0.6, "easeInOut", "projectile"),
		},
	},
	hit = { normal = hit("normal"), heavy = hit("heavy"), boss = hit("boss") },
	-- Abilities (the web), one per edge or node. Order = wiring index: 1 web_form, 2 ripple, 3 boss_bounce, 4 relink, 5 expire.
	ability = {
		-- 1 web_form: played per strand (ctx.from / ctx.to, cf = the `to` node); the strand beam is refreshed while the web lives.
		{
			name = "web_form",
			dur_ms = 2000,
			layers = {
				nodes("form_nodes", "low", 0, 150, 1.0, {
					count = 1,
					lifetime = 0.25,
					size_keys = { { 0, 0.3 }, { 0.5, 1.0 }, { 1, 0.8 } },
					att_offset = { 0, 1, 0 },
				}),
				beam("form_strands", "low", 0, 2000, 0.25, "outCubic"),
				dc("form_hex", "RING", "L09_Web2", "full", 0, 300, 3.4, "linearOut"),
				sparks("form_sparks", "full", 0, 150, 2, { 2, 6 }, 0.45, { att_offset = { 0, 1, 0 } }),
				light("form_light", "full", 0, 300, 4.0, 0.8, "easeInOut", "die"),
			},
		},
		-- 2 ripple: one strand (ctx.from / ctx.to, cf = lookAt from -> to for the bead); strand flares, bead runs, arrival flash.
		{
			name = "ripple",
			dur_ms = 600,
			layers = {
				beam("rip_strand", "low", 0, 300, 0.4, "pulse"),
				em("rip_bead", "CORE", "HardGlow", "low", 0, 200, 0.8, RAMP, "snap", "linearOut", {
					count = 1,
					lifetime = 0.15,
					emit_dir = "Front",
					speed_range = { 30, 45 },
					spread = 0,
					squash = 0,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				flash("rip_arrive", 150, 80, 1.6, { att_offset = { 0, 1, 0 } }),
				hex("rip_ring", "full", 150, 350, 2.4, { count = 1, lifetime = 0.35, size_start = 1.0 }),
				tx("rip_share", 150, 450, "15%", PALE, "enemy", 0.8), -- sheet badge; ctx.badgeText wins
			},
		},
		-- 3 boss_bounce: a Boss is never linked: a bead goes out, flashes with a ring, and comes back (cf = hit point).
		{
			name = "boss_bounce",
			dur_ms = 300,
			layers = {
				nodes("bnc_bead", "low", 0, 150, 1.2, {
					count = 2,
					lifetime = 0.3,
					emit_dir = "Front",
					speed_range = { 10, 16 },
					spread = 0,
					att_offset = { 0, 1, 0 },
				}),
				flash("bnc_flash", 150, 90, 2.4, { att_offset = { 0, 1, 0 } }),
				em(
					"bnc_x_a",
					"CORE",
					"Streak",
					"full",
					0,
					300,
					1.4,
					{ RED, RED, RED },
					"outCubic",
					"linearOut",
					{ -- sheet: red X at the boss edge
						count = 1,
						lifetime = 0.3,
						squash = -0.8,
						rot = { 40, 50 },
						speed = 0.01,
						spread = 0,
						att_offset = { 0, 1, 0 },
						alpha_keys = SOFT(0.2, 0.3, 1),
					}
				),
				em("bnc_x_b", "CORE", "Streak", "full", 0, 300, 1.4, { RED, RED, RED }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					squash = -0.8,
					rot = { 130, 140 },
					speed = 0.01,
					spread = 0,
					att_offset = { 0, 1, 0 },
					alpha_keys = SOFT(0.2, 0.3, 1),
				}),
				em(
					"bnc_ring",
					"RING",
					"RingThin",
					"full",
					150,
					150,
					3.8,
					{ GLOW, GLOW, BODY },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.15,
						size_start = 1.6,
						alpha_keys = SOFT(0.2, 0.3, 1),
						orient = FLAT.orient,
						speed = FLAT.speed,
						spread = FLAT.spread,
						att_offset = { 0, 1, 0 },
						neon = true,
					}
				),
			},
		},
		-- 4 relink: a member died and the web re-picks (ctx.from / ctx.to = old strand end, new node): old node and strand
		-- shrink, the new node pops and the new strand grows.
		{
			name = "relink",
			dur_ms = 250,
			layers = {
				nodes("rl_dead", "low", 0, 150, 1.2, {
					count = 1,
					lifetime = 0.3,
					size_keys = { { 0, 1.2 }, { 1, 0.6 } }, -- never ~0: no gap mid-travel
					att_offset = { 0, 1, 0 },
				}),
				beam("rl_lost", "low", 0, 200, 0.25, "linearOut"),
				nodes("rl_node", "full", 100, 150, 1.6, {
					count = 1,
					lifetime = 0.2,
					size_keys = { { 0, 0.8 }, { 0.5, 1.6 }, { 1, 1.1 } }, -- pop at the new node
					att_offset = { 0, 1, 0 },
				}),
				beam("rl_new", "full", 200, 50, 0.25, "outCubic"),
			},
		},
		-- 5 expire: the web fades 5 s after the last shot (strands thin out, nodes shrink).
		{
			name = "expire",
			dur_ms = 350,
			layers = {
				beam("ex_strands", "low", 0, 350, 0.25, "linearOut"),
				nodes("ex_nodes", "low", 0, 350, 0.9, {
					count = 1,
					lifetime = 0.4,
					size_keys = { { 0, 0.9 }, { 1, 0.15 } },
					att_offset = { 0, 1, 0 },
				}),
				glow("ex_glow", "full", 0, 300, 2.4, HEAT, { att_offset = { 0, 1, 0 } }),
			},
		},
		-- 6 web_form_thin / 7 ripple_thin: the Brute strand (half share, 7.5%): same beats as 1 / 2 with a thin strand, a
		-- smaller bead and node and no light. Wiring: use these when the strand's enemy is a Brute. The "7.5%" badge is
		-- not built (badges never render, R15).
		{
			name = "web_form_thin",
			dur_ms = 2000,
			layers = {
				nodes("thin_nodes", "low", 0, 150, 0.7, {
					count = 1,
					lifetime = 0.25,
					size_keys = { { 0, 0.2 }, { 0.5, 0.7 }, { 1, 0.5 } },
					att_offset = { 0, 1, 0 },
				}),
				beam("thin_strands", "low", 0, 2000, 0.12, "outCubic"),
				dc("thin_hex", "RING", "L09_Web2", "full", 0, 300, 2.4, "linearOut"),
				sparks("thin_sparks", "full", 0, 150, 1, { 1.5, 4 }, 0.4, { att_offset = { 0, 1, 0 } }),
			},
		},
		{
			name = "ripple_thin",
			dur_ms = 600,
			layers = {
				beam("thin_strand", "low", 0, 300, 0.2, "pulse"),
				em("thin_bead", "CORE", "HardGlow", "low", 0, 200, 0.5, RAMP, "snap", "linearOut", {
					count = 1,
					lifetime = 0.15,
					emit_dir = "Front",
					speed_range = { 30, 45 },
					spread = 0,
					squash = 0,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				flash("thin_arrive", 150, 80, 1.0, { att_offset = { 0, 1, 0 } }),
				tx("thin_share", 150, 450, "7.5%", PALE, "enemy", 0.8), -- Brute half share
			},
		},
	},
	-- Status on each linked enemy (ctx.cf = its ground point): hex plate on the floor, node above, soft glow; leftover scorch on stop.
	status = {
		start = {
			dur_ms = 300,
			layers = {
				dc("st_ring", "RING", "L09_Web2", "full", 0, 300, 2.2, "snap"),
				nodes("st_node", "low", 0, 150, 1.0, {
					count = 1,
					lifetime = 0.25,
					size_keys = { { 0, 0.3 }, { 0.5, 1.0 }, { 1, 0.8 } },
					att_offset = { 0, 1.6, 0 },
				}),
				glow("st_outline", "low", 0, 250, 2.4, HEAT, { count = 1, att_offset = { 0, 0.9, 0 } }),
				tx("st_share", 0, 300, nil, PALE, "enemy", 0.8), -- Brute "7.5%" (ctx.badgeText; wiring sets it on Brutes only)
			},
		},
		loop = {
			dur_ms = 2500, -- long window so emission outlasts any capture/loop wrap; particles overlap (rate*life = 8)
			loop = true,
			layers = {
				hex("st_loop_ring", "full", 0, 2500, 1.5, {
					count = 1,
					rate = 2,
					lifetime = 2,
					size_keys = { { 0, 1.5 }, { 1, 1.5 } }, -- constant, small: stays inside the frame
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.4 }, { 1, 0.5 } }, -- holds, never fades out
					neon = false, -- overlapping additive hexes drifted green-white
				}),
				nodes("st_loop_node", "low", 0, 2500, 0.9, {
					count = 1,
					rate = 2,
					lifetime = 2,
					size_keys = { { 0, 0.8 }, { 0.5, 0.9 }, { 1, 0.8 } },
					alpha_keys = { { 0, 0.25 }, { 0.5, 0.3 }, { 1, 0.25 } },
					att_offset = { 0, 1.6, 0 },
				}),
				em(
					"st_loop_glow",
					"GLOW",
					"SoftGlow",
					"low",
					0,
					2500,
					2.0,
					{ GLOW, GLOW, GLOW },
					"outCubic",
					"linearOut",
					{
						count = 1,
						rate = 2,
						lifetime = 2,
						size_start = 1.6,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = SOFT(0.7, 0.7, 0.8),
					}
				),
			},
		},
		stop = {
			dur_ms = 400,
			layers = {
				nodes("st_end_node", "low", 0, 200, 0.9, {
					count = 1,
					lifetime = 0.3,
					size_keys = { { 0, 0.9 }, { 1, 0.1 } },
					att_offset = { 0, 1.6, 0 },
				}),
				glow("st_end_glow", "full", 0, 200, 1.8, HEAT, { att_offset = { 0, 0.9, 0 } }),
				dc("scorch", "DECAL", "SoftGlow", "full", 0, 400, 1.6, "linearOut"),
			},
		},
	},
	-- Merge (800): sparks, flash, ground ring, hex web on the floor, rising pillar rays, blue tint (dust and light dropped: cap).
	merge = {
		dur_ms = 800,
		layers = {
			sparks("merge_sparks", "full", 0, 500, 7, { 3, 7 }, 0.9, { att_offset = { 0, 1, 0 } }),
			flash("merge_flare", 0, 200, 3.0, { att_offset = { 0, 1, 0 } }),
			dc("merge_ring", "RING", "Shockwave", "low", 0, 400, 5.0, "linearOut"),
			dc("merge_web", "RING", "L09_Web2", "low", 0, 300, 3.0, "linearOut"),
			em("merge_pillar", "GLOW", "Streak", "full", 0, 800, 2.4, LINE, "easeOut", "linearOut", {
				count = 2,
				lifetime = 0.8,
				speed = { 2, 5 },
				spread = 14,
				squash = -0.5,
				orient = "VelocityParallel",
				emit_dir = "Top",
				att_offset = { 0, 1, 0 },
			}),
			plain("merge_tint", "SCREEN", "screen", "full", 0, 250, { 0.25, 0.05, 0.25 }, { BODY }, "pulse", "pulse"),
		},
	},
	-- Summon (450): six nodes fly in, the hexagon draws, flash at 400, ground shock 300-450, light.
	summon = {
		dur_ms = 450,
		layers = {
			sumNodes("sum_nodes", "low", { 2.4, 1, 0 }, "Left"),
			sumNodes("sum_nodes_b", "low", { -2.4, 1, 0 }, "Right"),
			sumNodes("sum_nodes_c", "full", { 0, 3.4, 0 }, "Bottom"),
			dc("sum_strands", "RING", "HexMark", "full", 250, 200, 2.6, "linearOut"), -- ground decal: lands on the ring
			flash("sum_flash", 400, 50, 3.0, { att_offset = { 0, 1, 0 }, colors = { GLOW, GLOW, GLOW }, neon = true }),
			dc("sum_shock", "RING", "Shockwave", "full", 300, 150, 4.0, "linearOut"),
		},
	},
}

return L06
