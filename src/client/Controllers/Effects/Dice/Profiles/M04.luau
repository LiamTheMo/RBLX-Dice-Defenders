--!strict
-- M04 Harlequin (Mythic), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (the Hq pip change, the
-- 9000 damage; nothing here gates a reward or damage). Source: spec M04-harlequin.md + _work_vfx\dice\M04\study.json,
-- emitter_build.md. Zero meshes. Hero shape = the diamond: builtin `square` turned ~45 deg (a hard diamond), the playing card is
-- the same square with a squash sweep (R17: positive squash = THIN, so a card flips face -> edge-on -> face), two emitters in
-- opposite phase (magenta face / teal face) make the two-tone flip. Soft layered look after R04: a SoftGlow under every hard
-- shape, plum smoke short under the additive layers. Palette: magenta #E0338F, teal #1FB8B0, gold #F5C542 (bell glints only),
-- plum #2A1038 (smoke / ramp ends); no white stop anywhere (pale tints stand in).
-- Mythic: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers, flight cards locked_to_part only.
-- Ability list (Dice.Play ctx.abilityIndex) is documented in emitter_build.md: 1..10 below.
local M04 = {}

local M, T, G, P = "#E0338F", "#1FB8B0", "#F5C542", "#2A1038"
local MP, TP, GP = "#F27FBC", "#7FE3DC", "#F9DE86" -- pale tints (flash starts, arrows, pip ghosts)
local MD, TD, GD = "#9E1F66", "#0F7D78", "#B8892A" -- deep ends so the ramps read on bright ground
local PL = "#4B2060" -- plum smoke start

local RAMP_M = { M, M, MD }
local RAMP_T = { T, T, TD }
local MIX = { M, T, TD } -- glows: magenta shifting to teal
local BREATH = { M, T, M }
local GOLD = { GP, G, GD }
local FLASHC = { MP, M, T }
local SMOKE = { PL, P, P }
local DEAL = { M, T, P }

M04.schema = 2
M04.id = "M04"
M04.name = "Trick Mask"
M04.palette = { hot = MP, mid = M, cool = T }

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
		texture = if tex:sub(1, 1):lower() == tex:sub(1, 1) then tex else "FxTex_" .. tex, -- builtin keys (square) stay bare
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

-- Non-emitter layer (decal, beam, light, screen).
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

-- Flat ground ring (hit rings, resolve rings): Shockwave decal.
local function ring(id: string, tier: string, at: number, dur: number, s: number, col: string)
	return plain(id, "RING", "decal", tier, at, dur, { s, 1, s }, { col }, "outCubic", "linearOut", {
		texture = "FxTex_Shockwave",
		anchor = "ground",
	})
end

-- Hit ring: opaque-start camera-facing Shockwave emitter (the ground decal never showed on the board camera).
local function hring(id: string, tier: string, at: number, dur: number, s: number, col: string)
	return em(id, "RING", "Shockwave", tier, at, dur, s, { col, col, col }, "outCubic", "linearOut", {
		count = 1,
		lifetime = dur / 1000,
		size_keys = { { 0, 0.4 }, { 1, s } },
		alpha_keys = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
		att_offset = { 0, 0.6, 0 },
	})
end

local function light(
	id: string,
	tier: string,
	at: number,
	dur: number,
	range: number,
	peak: number,
	alphaC: string,
	col: string
)
	return plain(
		id,
		"LIGHT",
		"light",
		tier,
		at,
		dur,
		{ range, peak, 1 },
		{ col },
		"easeInOut",
		alphaC,
		{ anchor = "die" }
	)
end

local function tint(id: string, at: number, dur: number, strength: number, nudge: number)
	return plain(id, "SCREEN", "screen", "full", at, dur, { strength, nudge, strength }, { M }, "pulse", "pulse")
end

-- Soft glow halo: one big burst particle, tinted (never white).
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
		{ count = 1, lifetime = dur / 1000, size_start = 0.35 * s, alpha_keys = SOFT(0.4, 0.6, 1), neon = true }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow (never a Star), tinted to the die colour, opacity capped ~0.65.
local function flash(id: string, at: number, dur: number, s: number, colors: { string }?)
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, colors or { MP, M }, "easeOut", "decay", {
		count = 1,
		lifetime = math.max(0.12, dur / 1000),
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.35, 0.5, 1),
		neon = true,
	})
end

-- A tumbling hard diamond (builtin square turned 45): sparks, confetti, deal, motes. s = peak size.
local function dia(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	o: { [string]: any }
)
	local t: { [string]: any } = {
		lifetime = 0.3,
		spread = 180,
		rot = { 20, 70 },
		rot_speed = { -200, 200 },
		size_keys = { { 0, 0.8 * s }, { 0.5, s }, { 1, 0.15 * s } },
		alpha_keys = { { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } },
		neon = false,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, role, "square", tier, at, dur, s, colors, "snap", "linearOut", t)
end

-- Playing card cut as a diamond: a square at 45 deg whose squash sweeps thin (edge-on) and back = the flip.
local function card(
	id: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	squashKeys: { { number } },
	o: { [string]: any }
)
	local t: { [string]: any } = {
		rot = { 42, 48 },
		squash_keys = squashKeys,
		size_keys = { { 0, s }, { 1, 0.85 * s } },
		alpha_keys = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
		neon = false,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "CORE", "square", tier, at, dur, s, colors, "snap", "linearOut", t)
end

-- Batch-7 sprite on a card()/em() layer: a painted luma burst/fan, upright and untilted (no square-at-45 rotation or squash), additive.
local function sprite(l: { [string]: any }, tex: string): { [string]: any }
	l.texture = "FxTex_" .. tex
	l.squash = 0
	l.squash_keys = nil
	l.rot = { 0, 0 }
	l.neon = true
	return l
end

local function glints(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	s: number,
	speed: { number },
	life: number,
	colors: { string },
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
	return em(id, "SPARKS", "Sparkle4", tier, at, dur, s, colors, "linearOut", "linearOut", t)
end

-- Hit beat: normal / heavy / boss grow clearly (1 / 1.4 / 1.9). Normal keeps the plum smoke and one ring, heavy and boss swap the
-- smoke for gold glints and stack two rings (every decal counts as a layer: cap 6); their glow ramps end plum so the dark base
-- stays. Screen nudges dropped for the cap.
local function hit(variant: string): { [string]: any }
	local sfx = if variant == "normal" then "" else "_" .. variant
	local k = if variant == "normal" then 1 elseif variant == "heavy" then 1.4 else 1.9
	local dur = if variant == "normal" then 450 elseif variant == "heavy" then 500 else 650
	local n = if variant == "normal" then 2 elseif variant == "heavy" then 2 else 4 -- diamonds per colour
	local speed = if variant == "normal" then { 10, 18 } elseif variant == "heavy" then { 8, 13 } else { 6, 10 }
	local cs = if variant == "normal" then 1.2 elseif variant == "heavy" then 1.5 else 2.2 -- core diamond size
	local layers = {
		flash("hit_flash" .. sfx, 0, 140, 2.4 * k ^ 0.75),
		sprite(
			card("hit_core" .. sfx, "low", 0, 160, cs, { TP, T, TD }, { { 0, 0 }, { 1, 0 } }, {
				count = 1,
				lifetime = 0.16,
				size_keys = { { 0, 1.2 * cs }, { 0.45, 2.2 * cs }, { 1, 2.6 * cs } },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
			}),
			"M04_DiamondBurst2"
		),
		glow(
			"hit_glow" .. sfx,
			"full",
			20,
			300 + 50 * (k - 1),
			3.0 * k,
			if variant == "normal" then MIX else { M, T, P },
			{ att_offset = { 0, 0.4, 0 } }
		),
		dia("hit_dia_m" .. sfx, "SPARKS", "low", 20, 300, 0.5 * k ^ 0.5, RAMP_M, {
			count = n,
			lifetime = 0.3 + 0.03 * (k - 1),
			speed_range = speed,
			drag = if variant == "boss" then 4 else 5,
		}),
		dia("hit_dia_t" .. sfx, "SPARKS", "full", 20, 300, 0.42 * k ^ 0.5, RAMP_T, {
			count = n,
			lifetime = 0.34 + 0.03 * (k - 1),
			speed_range = { speed[1] * 0.8, speed[2] * 0.9 },
			drag = if variant == "boss" then 4 else 5,
		}),
	}
	if variant == "normal" then
		table.insert(layers, hring("hit_ring_m", "full", 40, 300, 3.4, M))
	elseif variant == "heavy" then
		table.insert(layers, hring("hit_ring_m_heavy", "full", 40, 330, 5.0, M))
		table.insert(layers, ring("hit_ring_t_heavy", "full", 80, 330, 3.8, T))
	else
		table.insert(layers, hring("hit_ring_m_boss", "full", 40, 350, 3.6, M))
		table.insert(layers, ring("hit_ring_t_boss", "full", 100, 450, 4.8, T)) -- second step +60 ms
	end
	return { dur_ms = dur, layers = layers }
end

-- Card stream dealt onto a target die: both faces fall the same 5 studs in opposite flip phase, with a glow trail and an arrow
-- (no loose diamonds, no floor beam: both read as a size pop / flat bar).
local function cardRun(pre: string, up: boolean, trailC: { string }, arrowC: { string }): { { [string]: any } }
	local fall = { 0, -50, 0 }
	local src = { 0, 5, 0 }
	local flip = {
		{ { 0, 0 }, { 0.25, 0.65 }, { 0.5, 0 }, { 0.75, 0.65 }, { 1, 0 } },
		{ { 0, 0.65 }, { 0.25, 0 }, { 0.5, 0.65 }, { 0.75, 0 }, { 1, 0.65 } },
	}
	return {
		-- one constant card size from drop to landing (no pop); rate 10 so the first card is out by 100 ms
		card(pre .. "_card_m", "low", 0, 500, 1.2, RAMP_M, flip[1], {
			rate = 6,
			lifetime = 0.45,
			att_offset = src,
			speed = 0.01,
			spread = 0,
			accel = fall,
			size_keys = { { 0, 1.2 }, { 1, 1.2 } },
		}),
		card(pre .. "_card_t", "full", 0, 500, 1.2, RAMP_T, flip[2], {
			rate = 6,
			lifetime = 0.45,
			att_offset = src,
			speed = 0.01,
			spread = 0,
			accel = fall,
			size_keys = { { 0, 1.2 }, { 1, 1.2 } },
		}),
		em(pre .. "_trail", "GLOW", "SoftGlow", "low", 0, 500, 1.4, trailC, "linearOut", "linearOut", {
			rate = 14,
			lifetime = 0.35,
			att_offset = src,
			speed = 0.01,
			spread = 0,
			accel = fall,
			size_keys = { { 0, 1.2 }, { 1, 1.2 } }, -- constant, no size pop
			alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
			neon = true,
		}),
		em(
			pre .. "_arrow",
			"SPARKS",
			"Streak",
			"full",
			0,
			500,
			1.8,
			arrowC,
			"linearOut",
			"linearOut",
			if up
				then {
					rate = 3,
					lifetime = 0.25,
					att_offset = { 0, 2.0, 0 },
					emit_dir = "Top",
					speed_range = { 3, 5 },
					spread = 12,
					squash = -0.8,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.25 }, { 1, 1 } },
				}
				else {
					rate = 3,
					lifetime = 0.25,
					att_offset = src,
					emit_dir = "Bottom",
					speed_range = { 8, 11 },
					spread = 12,
					squash = -0.8,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.25 }, { 1, 1 } },
				}
		),
	}
end

-- Flip stage on one changed die (800-1500 ms from the merge, beat starts at 800). The ghost-clone turn is the controller's;
-- these are the sheen, pip scramble, bursts and ring. up = Co-op (gold scramble, sparkle, bell).
local function flip(pre: string, up: boolean)
	local scrC = if up then { TP, G, GD } else { MP, M, M }
	local layers: { { [string]: any } } = {
		em(
			pre .. "_sheen",
			"CORE",
			"SoftGlow",
			"low",
			0,
			300,
			1.6,
			if up then { TP, T, M } else { MP, M, T },
			"linearOut",
			"linearOut",
			{
				count = 1,
				lifetime = 0.15,
				size_start = 0.8,
				att_offset = { 0, 1.2, 0 },
				alpha_keys = SOFT(0.6, 0.7, 1),
				neon = true,
			}
		),
		em(pre .. "_scramble", "SPARKS", "SoftGlow", "low", 50, 250, 0.9, scrC, "snap", "linearOut", {
			rate = 8,
			lifetime = 0.14,
			att_offset = { 0, 2.2, 0 },
			speed = 0.01,
			spread = 0,
			size_keys = { { 0, 0.9 }, { 1, 0.5 } },
			alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			neon = true,
		}),
		flash(pre .. "_flare", 300, 120, 2.0, FLASHC),
		ring(pre .. "_ring", "full", 300, 400, 4.0, T),
	}
	if up then
		table.insert(
			layers,
			sprite(
				glints(pre .. "_sparkle", "full", 100, 600, 3, 1.8, { 3, 7 }, 0.65, { TP, T, M }, {
					emit_dir = "Top",
					spread = 70,
					accel = { 0, 4, 0 },
					rot_speed = { -60, 60 },
				}),
				"M04_DiamondBurst2"
			)
		)
		table.insert(
			layers,
			dia(pre .. "_dia", "SPARKS", "full", 100, 500, 0.6, { T, M, MD }, {
				count = 3,
				lifetime = 0.7,
				speed_range = { 4, 9 },
				emit_dir = "Top",
				spread = 60,
				accel = { 0, 4, 0 },
			})
		)
		-- sheet bell glyph at 300 ms: a flared gold cone (square, taller than wide) over a clapper dot
		table.insert(
			layers,
			em(pre .. "_bell", "CORE", "square", "full", 300, 300, 1.1, GOLD, "backOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				att_offset = { 0, 2.7, 0 },
				speed = 0.01,
				spread = 0,
				rot = { -3, 3 },
				squash = -0.3,
				size_keys = { { 0, 0.5 }, { 0.4, 1.1 }, { 1, 0.9 } },
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = false,
			})
		)
		table.insert(layers, light(pre .. "_light", "full", 0, 700, 5, 2, "pulse", T))
	else
		for _, c in { { "_down_m", RAMP_M, 4 }, { "_down_t", RAMP_T, 4 } } do
			table.insert(
				layers,
				dia(pre .. (c[1] :: string), "SPARKS", "full", 100, 500, 0.8, c[2] :: { string }, {
					count = c[3],
					lifetime = 0.5,
					speed_range = { 4, 9 },
					emit_dir = "Top",
					spread = 90,
					accel = { 0, -15, 0 },
				})
			)
		end
		table.insert(
			layers,
			em(pre .. "_smoke", "SMOKE-DUST", "Smoke2", "full", 300, 300, 1.0, SMOKE, "outCubic", "linearOut", {
				count = 2,
				lifetime = 0.3,
				speed_range = { 0.3, 1 },
				spread = 180,
				size_keys = { { 0, 0.5 }, { 1, 1.0 } },
				alpha_keys = { { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } },
				neon = false,
			})
		)
	end
	return { name = pre, dur_ms = 700, layers = layers }
end

-- Wind-up on the merged die: diamonds sucked inward, a growing glow, a light ramp.
local function tele(pre: string, up: boolean)
	local a = if up then { 8, 5 } else { 6, 6 }
	return {
		name = pre,
		dur_ms = 300,
		layers = {
			em(
				pre .. "_suck_a",
				"SPARKS",
				"square",
				"low",
				0,
				300,
				0.9,
				if up then { T, TP, TP } else RAMP_M,
				"linearOut",
				"linearOut",
				{
					count = a[1],
					lifetime = 0.3,
					shape = "Sphere", -- Sphere + Inward: a true suck onto the die (Disc read as falling)
					shape_style = "Surface",
					shape_in_out = "Inward",
					speed_range = { 5, 10 },
					att_offset = { 0, 0.8, 0 },
					rot = { 20, 70 },
					rot_speed = { -200, 200 },
					size_keys = { { 0, 1.1 }, { 1, 0.4 } },
					alpha_keys = { { 0, 0.05 }, { 0.8, 0.15 }, { 1, 1 } },
					neon = false,
				}
			),
			em(
				pre .. "_suck_b",
				"SPARKS",
				"square",
				"full",
				0,
				300,
				0.8,
				if up then RAMP_M else RAMP_T,
				"linearOut",
				"linearOut",
				{
					count = a[2],
					lifetime = 0.3,
					shape = "Sphere", -- Sphere + Inward: a true suck onto the die (Disc read as falling)
					shape_style = "Surface",
					shape_in_out = "Inward",
					speed_range = { 5, 10 },
					att_offset = { 0, 0.8, 0 },
					rot = { 25, 65 },
					rot_speed = { -160, 160 },
					size_keys = { { 0, 1.0 }, { 1, 0.4 } },
					alpha_keys = { { 0, 0.05 }, { 0.8, 0.15 }, { 1, 1 } },
					neon = false,
				}
			),
			glow(
				pre .. "_glow",
				"low",
				0,
				300,
				4.4,
				if up then { T, TP, TD } else { M, MP, MD },
				{ att_offset = { 0, 0.8, 0 } }
			),
			light(pre .. "_light", "full", 0, 300, 7, 3, "easeIn", if up then T else M),
			-- card fan opens upward from a pivot at the die (sprite pivot is its bottom edge)
			sprite(
				em(pre .. "_fan", "CORE", "square", "full", 0, 300, 3.2, { TP, TP, T }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					att_offset = { 0, 1.9, 0 },
					speed = 0.01,
					spread = 0,
					size_keys = { { 0, 1.2 }, { 0.6, 3.2 }, { 1, 3.4 } },
					alpha_keys = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
				}),
				"M04_CardFan2"
			),
		},
	}
end

-- Mark on one target die while the cards come (Duel: shivering teal pulses; Co-op: a gentle held glow).
local function mark(pre: string, up: boolean)
	-- up (Co-op) keeps the same diamond shiver as Duel (R19-style shape fix) but with a calmer jitter
	return {
		name = pre,
		dur_ms = 300,
		layers = {
			em(pre .. "_shiver", "GLOW", "SoftGlow", "low", 0, 300, 2.6, { TP, T, TD }, "outCubic", "linearOut", {
				rate = 10,
				lifetime = 0.3,
				size_start = 1.4,
				att_offset = { 0, 0.8, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			dia(pre .. "_jitter", "SPARKS", "full", 0, 300, 0.8, RAMP_T, {
				rate = if up then 10 else 15,
				lifetime = 0.3,
				speed_range = { 0.3, 0.8 },
				att_offset = { 0, 1.0, 0 },
			}),
			dia(pre .. "_burst", "SPARKS", "full", 100, 200, 0.7, DEAL, {
				count = 2,
				lifetime = 0.2,
				speed_range = { 1, 3 },
				att_offset = { 0, 1.0, 0 },
			}),
		},
	}
end

-- Afterglow loop on a changed die (Duel magenta + down arrow, Co-op teal + up arrow).
local function afterglow(pre: string, name: string, up: boolean)
	local body = if up then { TP, T, TD } else { MP, M, MD }
	return {
		name = name,
		dur_ms = 2000,
		loop = true,
		layers = {
			em(pre .. "_glow", "GLOW", "SoftGlow", "low", 0, 2000, 2.8, body, "easeOut", "snap", {
				rate = 1.5, -- rate*lifetime >= 3 (R19) and overlapping, so the wrap never shows an empty frame
				lifetime = 2.0,
				size_start = 1.6,
				att_offset = { 0, 1.0, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em(
				pre .. "_flick",
				"SPARKS",
				"square",
				"full",
				0,
				2000,
				0.5,
				if up then { TP, T, T } else { MP, M, M },
				"snap",
				"linearOut",
				{
					rate = 3,
					lifetime = 1.0,
					att_offset = { 0.4, 2.1, 0.3 },
					speed_range = { 0.2, 0.6 },
					spread = 180,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				pre .. "_arrow",
				"CORE",
				"Streak",
				"low",
				0,
				2000,
				1.6,
				if up then { TP, T, TD } else { MP, M, MD },
				"linearOut",
				"linearOut",
				{
					rate = 3,
					lifetime = 1.0,
					att_offset = { 0, if up then 1.8 else 3.0, 0 },
					emit_dir = if up then "Top" else "Bottom",
					speed_range = { 0.6, 1.0 },
					spread = 0,
					squash = -0.8,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				}
			),
			-- t=0 burst so the loop shows at once in any window
			glow(pre .. "_glow0", "full", 0, 100, 2.8, body, { lifetime = 1.0, att_offset = { 0, 1.0, 0 } }),
		},
	}
end

-- One-shot 500 ms fade for the afterglow loop (pre = dgl / cgl, so the ids stay unique).
local function afterglowEnd(pre: string, name: string, up: boolean)
	local body = if up then { TP, T, TD } else { MP, M, MD }
	return {
		name = name,
		dur_ms = 500,
		layers = {
			glow(pre .. "_glow_end", "low", 0, 500, 2.8, body, {
				lifetime = 0.5,
				att_offset = { 0, 1.0, 0 },
				size_keys = { { 0, 2.8 }, { 1, 0.8 } },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
			}),
			em(pre .. "_arrow_end", "CORE", "Streak", "low", 0, 500, 1.6, body, "linearOut", "linearOut", {
				count = 2,
				lifetime = 0.5,
				att_offset = { 0, if up then 1.8 else 3.0, 0 },
				emit_dir = if up then "Top" else "Bottom",
				speed_range = { 1.5, 2.5 },
				spread = 8,
				squash = -0.8,
				orient = "VelocityParallel",
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.45 }, { 1, 1 } },
			}),
			-- loop tint, not additive, no pale first key: no white pop at the start
			em(
				pre .. "_flick_end",
				"SPARKS",
				"square",
				"full",
				0,
				500,
				0.5,
				if up then { T, T, TD } else { M, M, MD },
				"snap",
				"linearOut",
				{
					count = 4,
					lifetime = 0.3,
					att_offset = { 0.4, 2.1, 0.3 },
					speed_range = { 0.6, 1.4 },
					spread = 180,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = false,
				}
			),
		},
	}
end

M04.beats = {
	-- Idle (3000 loop): four diamonds drift round the die, gold bell glints on two top corners, a faint offset-pip ghost, a
	-- magenta/teal breath, a light that shifts colour. Glow (2.2) stays smaller than the fire glow (2.8).
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 3000, 5, 0.4, "pulse", M),
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 3000, 2.2, BREATH, "easeOut", "snap", {
				rate = 1.5,
				lifetime = 2.0,
				size_start = 1.6,
				alpha_keys = { { 0, 0.8 }, { 0.4, 0.6 }, { 1, 1 } },
				neon = false,
			}),
			dia("idle_dia_m", "SPARKS", "low", 0, 3000, 0.45, { M, M, MD }, {
				rate = 1.5,
				lifetime = 2.0,
				speed_range = { 0.5, 1.0 },
				att_offset = { 0, 0.4, 0 },
				rot_speed = { -15, 15 },
				size_keys = { { 0, 0.38 }, { 0.5, 0.45 }, { 1, 0.3 } },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			dia("idle_dia_t", "SPARKS", "full", 0, 3000, 0.38, { T, T, TD }, {
				rate = 1.5,
				lifetime = 2.0,
				speed_range = { 0.4, 0.9 },
				att_offset = { 0, 0.4, 0 },
				rot_speed = { -15, 20 },
				size_keys = { { 0, 0.3 }, { 0.5, 0.38 }, { 1, 0.26 } },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			em("idle_flicker", "SPARKS", "square", "full", 0, 3000, 0.5, { MP, M, M }, "snap", "linearOut", {
				rate = 2,
				lifetime = 1.5,
				att_offset = { 0.5, 2.1, 0.4 },
				speed_range = { 0.2, 0.6 },
				spread = 180,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			glints("idle_bell_a", "full", 0, 3000, 0, 0.9, { 0.01, 0.01 }, 2.0, GOLD, {
				rate = 1.5,
				spread = 0,
				rot_speed = { 0, 0 },
				att_offset = { -1.8, 2.0, -1.8 },
				size_keys = { { 0, 0.3 }, { 0.5, 0.9 }, { 1, 0.3 } },
				neon = true,
			}),
			glints("idle_bell_b", "full", 0, 3000, 0, 0.8, { 0.01, 0.01 }, 2.0, GOLD, {
				rate = 1.5,
				spread = 0,
				rot_speed = { 0, 0 },
				att_offset = { 1.8, 2.0, 1.8 },
				rot = { 14, 46 },
				size_keys = { { 0, 0.3 }, { 0.5, 0.8 }, { 1, 0.3 } },
				neon = true,
			}),
		},
	},
	-- Fire (200): diamonds gather in (0-120), a tinted flare at 60-180, a light ramp.
	fire = {
		dur_ms = 200,
		layers = {
			light("fire_light", "full", 0, 150, 5, 2.0, "pulse", M),
			em("fire_gather_m", "SPARKS", "square", "low", 0, 120, 0.9, RAMP_M, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.12,
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				speed_range = { 10, 16 },
				att_offset = { 0, 0.8, 0 },
				rot = { 20, 70 },
				rot_speed = { -200, 200 },
				size_keys = { { 0, 0.55 }, { 1, 0.07 } },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			em("fire_gather_t", "SPARKS", "square", "full", 0, 120, 0.8, RAMP_T, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.12,
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				speed_range = { 8, 14 },
				att_offset = { 0, 0.8, 0 },
				rot = { 25, 65 },
				rot_speed = { -160, 160 },
				size_keys = { { 0, 0.5 }, { 1, 0.07 } },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			glow("fire_glow", "low", 0, 150, 2.8, MIX, { count = 2, lifetime = 0.15, att_offset = { 0, 0.8, 0 } }),
			flash("fire_flare", 60, 90, 1.1, { MP, M, M }),
		},
	},
	-- Flight (120 -> 420): a two-tone flipping diamond card (magenta and teal in opposite phase) over a gold rim and a glow,
	-- shed diamonds and a streak trail left behind (unlocked, Back only).
	flight = {
		dur_ms = 420,
		layers = {
			-- ONE playing card (~2:3, squash 0.33 at rest), the dominant layer: the old card used the default emit dir (Top = world up), so
			-- VelocityParallel stood it upright, and an additive glow (rate 20 x 2.2 studs) piled to near-white over it. Now it emits Front at
			-- speed 1 (locked to the carrier): VelocityParallel lays its long side along the flight, tip first; colour swaps pink <-> teal at
			-- the edge-on points (squash 0.95); glow and trail sit behind it, faint and short.
			-- v3: the squash sweep made the card spin about the flight axis (tall <-> wide frames), so it is now a CONSTANT squash -0.2
			-- (long side along the flight, ~3:2 along x across) and only the colour alternates pink / teal / pink.
			card("flight_card_m", "low", 120, 300, 1.0, RAMP_M, {
				{ 0, -0.2 },
				{ 1, -0.2 },
			}, {
				count = 1,
				lifetime = 0.3, -- the colour keys span the life: pink -> teal -> pink inside the 0.3 s flight
				rot = { 0, 0 },
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Front",
				speed = 1,
				spread = 0,
				locked_to_part = true,
				z_offset = 1,
				size_keys = { { 0, 1.0 }, { 1, 1.0 } },
				alpha_keys = { { 0, 0 }, { 0.85, 0 }, { 1, 1 } },
				color_keys = { { 0, M }, { 0.32, M }, { 0.34, T }, { 0.66, T }, { 0.68, M }, { 1, M } },
			}),
			-- faint saturated halo behind the card (never white: pink / teal, high transparency, pushed back)
			em("flight_glow", "SPARKS", "SoftGlow", "full", 120, 300, 1.6, { M, T, M }, "linearOut", "linear", {
				count = 1,
				rate = 10,
				lifetime = 0.25,
				size_start = 1.2,
				locked_to_part = true,
				z_offset = -1,
				alpha_keys = SOFT(0.7, 0.8, 1),
				color_keys = { { 0, M }, { 0.24, M }, { 0.26, T }, { 0.74, T }, { 0.76, M }, { 1, MD } },
				neon = true,
			}),
			-- short faint streak tail (not a long bar: 0.9 studs behind, 0.2 s)
			em("flight_trail", "SPARKS", "Streak", "low", 120, 300, 4.0, { M, T, TD }, "linearOut", "linearOut", {
				rate = 20,
				lifetime = 0.3,
				speed_range = { 1, 2 },
				spread = 3,
				squash = -0.5,
				orient = "VelocityParallel",
				aim = true,
				z_offset = 0,
				-- trail rule: Front + z = size * (0.85 - 0.75 * squash), so the thick tail ends on the card rear
				att_offset = { 0, 0, 4.9 },
				emit_dir = "Front",
				-- r13b: wider (x1.3 size) and more opaque so the trail reads attached to the card
				alpha_keys = { { 0, 0 }, { 1, 1 } },
				color_keys = { { 0, M }, { 0.35, T }, { 0.8, M }, { 1, MD } },
			}),
			-- dealt diamonds shed behind the card (sheet: dealt sparkles), gold like the deal layer
			em("flight_deal", "SPARKS", "Sparkle4", "full", 120, 300, 0.5, GOLD, "linearOut", "linearOut", {
				count = 6,
				rate = 18,
				lifetime = 0.12, -- r13b: short and slow, so the gold sparkle stays on the card instead of floating behind
				speed_range = { 0.05, 0.2 },
				spread = 4,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.5 },
				rot = { 8, 52 },
				rot_speed = { -200, 200 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = false,
			}),
			light("flight_light", "full", 120, 300, 5, 1.0, "easeInOut", M),
		},
	},
	hit = { normal = hit("normal"), heavy = hit("heavy"), boss = hit("boss") },
	-- Abilities, all driven by the Hq marker through the wiring (see emitter_build.md for index / timing / targets).
	ability = {
		tele("duel_tele", false), -- 1 merged die, 0-300
		mark("duel_mark", false), -- 2 each target die, 0-300 (100-300 pulses)
		{ name = "duel_card", dur_ms = 500, layers = cardRun("duel", false, { M, T, TD }, { MP, M, M }) }, -- 3 each target, 300-800
		flip("duel_flip", false), -- 4 each target, 800-1500
		tele("coop_tele", true), -- 5 merged die, 0-300
		mark("coop_mark", true), -- 6 each target die, 0-300
		{ name = "coop_card", dur_ms = 500, layers = cardRun("coop", true, { T, M, MD }, { TP, T, T }) }, -- 7 each target
		flip("coop_flip", true), -- 8 each target, 800-1500
		afterglow("dgl", "afterglow_down", false), -- 9 each changed die, loop from 1500 (cancel at 3500)
		afterglow("cgl", "afterglow_up", true), -- 10
		-- 11 coop_tint (Co-op merged die, played at merge T+0): the teal screen tint at 800 ms + a teal ground ring, so the Co-op
		-- merge reads teal where the Duel one stays magenta (the generic merge beat keeps its magenta tint).
		{
			name = "coop_tint",
			dur_ms = 1500,
			layers = {
				plain(
					"coop_tint_screen",
					"SCREEN",
					"screen",
					"full",
					800,
					600,
					{ 0.2, 0.08, 0.2 },
					{ T },
					"pulse",
					"pulse"
				),
				ring("coop_tint_ring", "full", 700, 800, 7.5, T),
				-- teal wash on the die from 0 so the beat is never empty before the ring
				glow("coop_tint_glow", "low", 0, 1500, 6.5, { TP, T, TD }, {
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.4, 0.45 }, { 1, 1 } },
				}),
			},
		},
		-- 12 / 13 afterglow end (500, once on each changed die when the loop is cancelled at ~3500): the glow shrinks away and
		-- the last arrow drifts off, so the loop does not just cut out.
		afterglowEnd("dgl", "afterglow_down_end", false), -- 12
		afterglowEnd("cgl", "afterglow_up_end", true), -- 13
	},
	-- Merge (1500): baseline (ground rings, light, tint, snap flare) + the card deal (fan 0-300, confetti 300-1200, bell).
	merge = {
		dur_ms = 1500,
		layers = {
			flash("merge_snap", 300, 120, 3.4, FLASHC),
			sprite(
				card("merge_fan_m", "low", 0, 350, 1.2, { TP, TP, T }, { { 0, 0 }, { 1, 0 } }, {
					count = 1,
					lifetime = 0.35,
					att_offset = { 0, 2.2, 0 },
					speed = 0.01,
					spread = 0,
					size_keys = { { 0, 1.2 }, { 0.4, 3.4 }, { 1, 3.2 } },
				}),
				"M04_CardFan2"
			),
			dia("merge_conf_m", "SPARKS", "low", 300, 900, 0.5, RAMP_M, {
				rate = 5,
				lifetime = 0.9,
				speed_range = { 6, 14 },
				emit_dir = "Top",
				spread = 70,
				accel = { 0, -12, 0 },
				att_offset = { 0, 1.0, 0 },
			}),
			dia("merge_conf_t", "SPARKS", "full", 300, 900, 0.45, RAMP_T, {
				rate = 5,
				lifetime = 0.9,
				speed_range = { 5, 12 },
				emit_dir = "Top",
				spread = 70,
				accel = { 0, -12, 0 },
				att_offset = { 0, 1.0, 0 },
			}),
			glints("merge_bell", "full", 300, 200, 2, 1.1, { 0.01, 0.01 }, 0.2, GOLD, {
				att_offset = { 0, 2.4, 0 },
				spread = 0,
				neon = true,
			}),
			ring("merge_ring_m", "full", 0, 500, 5.0, M),
			light("merge_light", "full", 0, 650, 6, 3, "pulse", M),
			tint("merge_tint", 200, 600, 0.25, 0.1),
		},
	},
	-- Summon (550): a card flips in from edge-on, diamonds spiral out, gold bell glints, a soft glow, a light.
	summon = {
		dur_ms = 550,
		layers = {
			sprite(
				card("sum_card", "low", 0, 350, 1.2, { TP, TP, T }, { { 0, 0 }, { 1, 0 } }, {
					count = 1,
					lifetime = 0.35,
					att_offset = { 0, 1.5, 0 },
					size_keys = { { 0, 0.8 }, { 0.5, 2.8 }, { 1, 2.4 } },
				}),
				"M04_CardFan2"
			),
			dia("sum_dia", "SPARKS", "low", 0, 400, 0.56, DEAL, {
				count = 4,
				lifetime = 0.4,
				speed_range = { 4, 8 },
				emit_dir = "Top",
				spread = 120,
				att_offset = { 0, 1.0, 0 },
			}),
			glints("sum_bell", "full", 150, 300, 2, 1.0, { 0.01, 0.01 }, 0.3, GOLD, {
				att_offset = { 0.8, 2.0, 0.8 },
				spread = 0,
				neon = true,
			}),
			glow("sum_glow", "full", 0, 400, 3.2, MIX, { count = 2, lifetime = 0.35, att_offset = { 0, 1.0, 0 } }),
			ring("sum_ring", "full", 0, 400, 3.4, M),
			light("sum_light", "full", 0, 500, 6, 2, "pulse", M),
		},
	},
}

return M04
