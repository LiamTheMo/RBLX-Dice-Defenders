--!strict
-- S01 Wyvern (Secret), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (wyrmfire every 12 s,
-- burn 6 s at 0.4 %/s, pierce count, damage); nothing here gates a reward or damage. Source: spec S01-wyvern.md +
-- _work_vfx\dice\S01\study.json, emitter_build.md, fix_2.md. Zero meshes. Flames use the die's own uploaded textures
-- hand-painted sprites (colour baked cream->gold->orange->red; make_paint_tex.py, FxTextures via gen_fx_textures.py, see rebuild_3_notes.md):
-- FxTex_S01_PaintTongueA/B/C (curled asymmetric tongues), PaintLick (flame lens along the motion), PaintBed (bed of tongues:
-- breath / carpet / burst), PaintSparks (spark + shard sheet), PaintSmoke (wisp).
-- Fat overlapping tongues of different sizes, size grows then shrinks, gold -> orange -> red, additive, SoftGlow underlay,
-- embers rising; glows are SoftGlow, flashes are flame beds or SoftGlow tinted gold (never a white Star), rings are flat RingThin.
-- Palette (note hex, no white, no orange, no emblem): #FFE7A0 cream (streak / glint tip only), #FDC51A gold, #D8190F red,
-- #5E0A06 dark red (tails), #4A4A52 neutral smoke. Secret: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash.
-- Staging: ability[1] pierce (one per victim behind the target), [2] pre, [3] trigger (die top), [4] lane (LOOP beat, one per
-- 8-stud lane segment, hold until Wf.T + Wf.Dur then cancel), [5] burn_end (per segment); status start / loop / stop are the
-- per-enemy burn. See emitter_build.md for what the wiring must send.
local S01 = {}

local CREAM, GOLD, RED, DARK, SMK = "#FFE7A0", "#FDC51A", "#D8190F", "#5E0A06", "#4A4A52"
local FLAME = { "#FFD25A", "#E5400F", RED } -- gold -> red-shifted mid (sheet has no orange) -> red flame ramp, no white
local BODY = { GOLD, RED, DARK } -- flame body, embers
local GLOWC = { RED, RED, DARK } -- red glow, dark soft tail
local HOTG = { GOLD, RED, DARK } -- bright soft start
local SMOKE = { SMK, SMK, SMK } -- neutral smoke, under the additive layers
local BASEC = { RED, DARK, DARK } -- dark red base under the lane flames
local RIM = { GOLD, GOLD, RED } -- flat rings: bright gold, red edge
local STARC = { CREAM, GOLD, RED } -- star / core flashes: cream hot centre

S01.schema = 2
S01.id = "S01"
S01.name = "Wyvern"
S01.palette = { hot = CREAM, mid = RED, cool = DARK }
S01.FLIGHT_S = 0.30 -- chosen default flight; the server Flight stamp wins
S01.PIERCE_STEP_MS = 80
S01.MAX_PIERCE = 5 -- Config\DiceClasses: 3, 4 at class 13, 5 at class 15
S01.SEGMENT_STUDS = 8
S01.MAX_SEGMENTS = 7 -- ~13 studs apart on the ~90-stud solo path; the carpet covers the whole lane
S01.SWEEP_S = 0.4 -- ignition front: exit -> entrance in this many seconds (end to end)

-- Enemies behind the target the server pierced (its `pierce` value); never above the class ceiling.
function S01.pierceCount(pierce: number?): number
	if type(pierce) ~= "number" or pierce < 1 then
		return 0
	end
	return math.min(math.floor(pierce), S01.MAX_PIERCE)
end

function S01.pierceDelayMs(k: number): number
	return S01.PIERCE_STEP_MS * k
end

-- "-N%/s" from the server burn share per second (0.004 -> "-0.4%/s"); nil without a valid value.
function S01.burnText(pct: number?): string?
	if type(pct) ~= "number" or pct <= 0 then
		return nil
	end
	return ("-%s%%/s"):format(tostring(math.floor(pct * 10000 + 0.5) / 100))
end

-- Lane carpet segments for a lane of `length` studs: spaced by SEGMENT_STUDS, capped (global emitter budget),
-- halved on Low (rounded up so a lone one survives).
function S01.laneSegments(length: number?, lowTier: boolean?): number
	local n = math.clamp(math.ceil((length or 0) / S01.SEGMENT_STUDS), 1, S01.MAX_SEGMENTS)
	return if lowTier then math.ceil(n / 2) else n
end

-- Delay (s) before lane segment `index` of `n` ignites. Segments run entrance (1) -> exit (n); the front starts at the exit.
function S01.sweepDelay(index: number, n: number): number
	return S01.SWEEP_S * (n - index) / math.max(n - 1, 1)
end

-- shortcut: legacy Loop phase kept only because DiceWiring still calls profile.lanePhase for the Wyrmfire carpet (the wiring
-- is not schema-2 yet); delete with that call once the wiring plays beats.ability[4] "lane". Nothing else reads it.
function S01.lanePhase(seconds: number?)
	local dur = math.clamp(seconds or 6, 0.5, 10)
	local function fade(a: string, b: string, d: string)
		return { { 0, Color3.fromHex(a:sub(2)) }, { 0.35, Color3.fromHex(b:sub(2)) }, { 1, Color3.fromHex(d:sub(2)) } }
	end
	return {
		layers = {
			flame = {
				kind = "emitter",
				texture = "fire",
				color = fade(GOLD, RED, DARK),
				rate = 30,
				window = { 0, dur },
				hold = true,
				lifetime = 0.45,
				size = { { 0, 1.2 }, { 0.5, 1.0 }, { 1, 0 } },
				transparency = { { 0, 0.25 }, { 0.6, 0.4 }, { 1, 1 } },
				rotation = { 0, 360 },
				speed = { 1, 2.5 },
				spread = 14,
				lightEmission = 0.7,
				lockedToPart = true,
				low = "halve",
			},
		},
		timeline = { { t = 0, layer = "flame" } },
	}
end

-- Floating text label (schema-2 text layer): the server value from ctx.badgeText (S01.burnText) when set, else `text`.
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

-- Non-emitter layer (light, screen): size = size_studs, anchor optional.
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

local EMB_ALPHA = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } }
local FLAME_ALPHA = { { 0, 0.3 }, { 0.5, 0.42 }, { 1, 1 } }

local function light(id: string, tier: string, at: number, dur: number, range: number, peak: number, alphaC: string)
	return plain(
		id,
		"LIGHT",
		"light",
		tier,
		at,
		dur,
		{ range, peak, 1 },
		{ GOLD },
		"easeInOut",
		alphaC,
		{ anchor = "die" }
	)
end

-- Core flash: PaintFireball (round hot cream core), cream -> gold -> red, never white.
local function flash(id: string, at: number, dur: number, s: number)
	return em(id, "FLASH", "S01_PaintFireball", "low", at, dur, s, STARC, "linearOut", "linearOut", {
		count = 1,
		lifetime = dur / 1000,
		rot = { 0, 360 },
		size_keys = { { 0, 0.5 * s }, { 0.3, s }, { 1, 0.7 * s } },
		alpha_keys = { { 0, 0.15 }, { 0.5, 0.4 }, { 1, 1 } },
		neon = true,
	})
end

-- Star flash: PaintStar (cream core, 11 uneven spikes); the burst of a hit / pierce / muzzle / trigger. o.tex swaps the sprite.
local function flameFlash(id: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		speed_range = { 0.2, 0.8 },
		spread = 180,
		rot = { 0, 360 },
		rot_speed = { -30, 30 },
		size_keys = { { 0, 0.45 * s }, { 0.25, s }, { 1, 0.7 * s } },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 } },
		neon = true,
	}
	local tex = "S01_Starburst2"
	if o then
		tex = o.tex or tex
		o.tex = nil
		for k, v in o do
			t[k] = v
		end
	end
	return em(id, "FLASH", tex, "low", at, dur, s, STARC, "linearOut", "linearOut", t)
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
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_keys = { { 0, 0.4 * s }, { 0.4, 0.9 * s }, { 1, s } },
		alpha_keys = SOFT(0.45, 0.6, 1),
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flat ring lying on the ground plane (RingThick, bright gold, lifted so it does not sink into the floor plate).
local function ring(id: string, tier: string, at: number, dur: number, s0: number, s1: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		orient = "VelocityPerpendicular",
		speed = 0.01,
		spread = 0,
		size_keys = { { 0, s0 }, { 1, 1.25 * s1 } },
		alpha_keys = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
		att_offset = { 0, 0.6, 0 },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "RING", "RingThick", tier, at, dur, s1, RIM, "outCubic", "linearOut", t)
end

-- Radial burst of FAT flame lenses (PaintLick lying along their velocity): random speed, never equal spokes; they swell then shrink.
local function spikes(id: string, tier: string, at: number, dur: number, s: number, n: number, v: number)
	return em(id, "CORE", "S01_PaintLick", tier, at, dur, s, FLAME, "linearOut", "linearOut", {
		count = n,
		lifetime = dur / 1000 - 0.02,
		speed_range = { 4 * v, 10 * v },
		spread = 180,
		drag = 4,
		squash = 0.05,
		orient = "VelocityParallel",
		size_keys = { { 0, 0.5 * s }, { 0.3, s }, { 1, 0.2 * s } },
		alpha_keys = FLAME_ALPHA,
		neon = true,
	})
end

local function embers(id: string, tier: string, at: number, dur: number, s: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = math.max(1, n // 3), -- each PaintSparks particle is a sheet of ~16 sparks and shards
		lifetime = dur / 1000,
		speed_range = { 3, 8 },
		spread = 180,
		drag = 3,
		rot = { 0, 360 },
		size_keys = { { 0, 2.4 * s }, { 1, 0.4 * s } },
		alpha_keys = EMB_ALPHA,
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "S01_PaintSparks", tier, at, dur, s, BODY, "linearOut", "linearOut", t)
end

-- Upright flame tongues (PaintTongueA/B/C sprites, o.tex picks one: curled asymmetric tongues with side licks), rising (emit_dir Top), small roll so they sway,
-- size grows then shrinks, gold -> orange -> red, additive. Overlapping layers of different sizes build the fire.
local function tongues(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	life: number,
	o: { [string]: any }
): { [string]: any }
	local tex = o.tex or "S01_PaintTongueA"
	o.tex = nil
	local t: { [string]: any } = {
		lifetime = life,
		speed_range = { 1.5, 3 },
		spread = 22,
		emit_dir = "Top",
		rot = { -14, 14 },
		rot_speed = { -20, 20 },
		squash = 0.1,
		size_keys = { { 0, 0.45 * s }, { 0.3, s }, { 1, 0.15 * s } },
		alpha_keys = FLAME_ALPHA,
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, role, tex, tier, at, dur, s, FLAME, "linearOut", "linearOut", t)
end

-- A second, smaller and quicker flame layer over the body (different size and lifetime so the tongues do not stack as one).
local function licks(id: string, tier: string, at: number, dur: number, s: number, life: number, o: { [string]: any })
	local t: { [string]: any } = {
		tex = "S01_PaintTongueB",
		speed_range = { 2.5, 4.5 },
		spread = 16,
		rot = { -22, 22 },
		size_keys = { { 0, 0.5 * s }, { 0.35, s }, { 1, 0.1 * s } },
	}
	for k, v in o do
		t[k] = v
	end
	return tongues(id, "CORE", tier, at, dur, s, life, t)
end

-- Wide flame carpet / breath bed (PaintBed) that drifts sideways while it stays upright to the camera.
local function bed(id: string, tier: string, at: number, dur: number, s: number, life: number, o: { [string]: any })
	local t: { [string]: any } = {
		tex = "S01_PaintBed",
		speed_range = { 1, 4 },
		spread = 80,
		rot = { -5, 5 },
		squash = 0.05,
		size_keys = { { 0, 0.45 * s }, { 0.4, s }, { 1, 0.35 * s } },
	}
	for k, v in o do
		t[k] = v
	end
	return tongues(id, "CORE", tier, at, dur, s, life, t)
end

local AT = { 0, 0.9, 0 }

-- Hit beat; k = 1 normal, 1.4 heavy, 1.9 boss. A cream star flash + radial fat flame lenses + red glow held to the end + embers +
-- smoke; heavy / boss add the flat gold ring (boss: two rings, no smoke) and are visibly larger and longer. Every window ends inside durMs.
local function hit(sfx: string, durMs: number, k: number, flashMs: number, n: number, withRing: boolean)
	local v = math.sqrt(k)
	local layers = {
		flameFlash("hit_flash" .. sfx, 0, flashMs, 3.2 * k),
		spikes("hit_spikes" .. sfx, "low", 0, math.floor(durMs * 0.85), 2.6 * k, n, v),
		glow("hit_glow" .. sfx, "low", 30, durMs - 30, 4.6 * v, GLOWC),
		embers("hit_embers" .. sfx, "full", 60, durMs - 80, 0.6 * k, n // 2, { lifetime = 0.3 }),
		em(
			"hit_smoke" .. sfx,
			"SMOKE-DUST",
			"S01_PaintSmoke",
			"full",
			40,
			durMs - 60,
			1.8 * k,
			SMOKE,
			"outCubic",
			"linearOut",
			{
				count = 2,
				lifetime = 0.4,
				speed_range = { 0.3, 1.2 },
				spread = 180,
				rot = { 0, 360 },
				size_keys = { { 0, 0.8 * k }, { 0.5, 1.8 * k }, { 1, 1.0 } },
				alpha_keys = { { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } },
				neon = false,
			}
		),
	}
	if withRing then
		local rd = math.floor(durMs * 0.7)
		table.insert(layers, ring("hit_ring" .. sfx, "full", 0, rd, 0.8, 2.0 + 0.9 * k))
		if k > 1.5 then -- boss: a second, later, smaller ring replaces the smoke (6-layer cap)
			table.remove(layers, 5)
			table.insert(layers, ring("hit_ring2" .. sfx, "full", 90, rd - 90, 0.6, 1.6 * k))
		end
	end

	return { dur_ms = durMs, layers = layers }
end

S01.beats = {
	-- Idle (3000 loop): red heat halo under, fat gold-red flame tongues licking up from the dragon head in two sizes, embers, soft rim.
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 3000, 5.0, 0.45, "pulse"),
			em("idle_heat", "GLOW", "SoftGlow", "low", 0, 3000, 3.0, GLOWC, "easeOut", "snap", {
				rate = 4,
				count = 1,
				lifetime = 2.0,
				size_start = 2.0,
				att_offset = AT,
				alpha_keys = SOFT(0.7, 0.55, 0.7),
			}),
			tongues("idle_flame", "CORE", "low", 0, 3000, 2.4, 1.0, {
				tex = "S01_PaintRoll",
				rate = 6,
				count = 2,
				att_offset = { 0, 0.8, 0 },
				speed_range = { 0.2, 0.6 },
			}),
			licks("idle_flame2", "full", 0, 3000, 1.6, 0.7, {
				tex = "S01_PaintTall",
				rate = 8,
				count = 2,
				att_offset = { 0, 0.9, 0 },
				speed_range = { 0.4, 1.0 },
			}),
			em("idle_embers", "SPARKS", "S01_PaintSparks", "full", 0, 3000, 1.0, BODY, "linearOut", "linearOut", {
				rate = 3,
				count = 1,
				lifetime = 1.1,
				rot = { 0, 360 },
				speed_range = { 0.4, 1.4 },
				spread = 40,
				emit_dir = "Top",
				att_offset = { 0, 1.1, 0 },
				size_keys = { { 0, 1.0 }, { 1, 0.3 } },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("idle_rim", "RING", "RingThin", "full", 0, 3000, 3.0, { GOLD, GOLD, RED }, "linearOut", "snap", {
				rate = 1,
				count = 1,
				lifetime = 2,
				size_start = 2.8,
				orient = "VelocityPerpendicular",
				speed = 0.01,
				spread = 0,
				rot = { 11, 37 },
				rot_speed = { 14, 22 },
				att_offset = { 0, 0.8, 0 },
				alpha_keys = SOFT(0.8, 0.7, 0.8),
			}),
		},
	},
	-- Fire (200): gold motes gather into the die (0-120), the red rim swells, a flame jet leaves forward at 100.
	fire = {
		dur_ms = 200,
		layers = {
			em("fire_gather", "SPARKS", "HardGlow", "low", 0, 120, 0.7, BODY, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.12,
				speed_range = { 4, 8 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				squash = 0,
				size_keys = { { 0, 0.7 }, { 1, 0.15 } },
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
			}),
			em("fire_rim", "CORE", "S01_PaintStreak", "low", 0, 120, 2.2, FLAME, "linearOut", "linearOut", {
				count = 7,
				lifetime = 0.12,
				speed_range = { 8, 12 },
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				orient = "VelocityParallel",
				att_offset = { 0, 1, 0 },
				squash = 0.1,
				size_keys = { { 0, 1.0 }, { 0.5, 2.2 }, { 1, 0.5 } },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("fire_muzzle", "FLASH", "S01_PaintStreak", "low", 100, 90, 4.0, FLAME, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.09,
				speed_range = { 6, 12 },
				spread = 10,
				emit_dir = "Front",
				orient = "VelocityParallel",
				squash = 0.1,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 1.4 }, { 0.4, 4.0 }, { 1, 0.8 } },
				alpha_keys = { { 0, 0.25 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			flameFlash("fire_flare", 100, 100, 2.4, { att_offset = { 0, 1, 0 } }),
			light("fire_light", "full", 0, 200, 6.0, 1.2, "easeOut"),
		},
	},
	-- Flight (300): ONE connected, growing meteor-fire. A small round locked head (CORE, <= 1.3 studs: Layers.travelScale pins the
	-- largest non-SPARKS size to ~1.2-1.44, so everything big rides role SPARKS). A locked PaintStreak grows 1.2 -> 5.2 studs over the
	-- flight (one particle lives 0.4 s, re-seeded every 1/6 s), a world-space ragged lens trail and a red-maroon streak tail are
	-- emitted at 100 / 60 per s so neighbours overlap, embers shed behind, a red glow locked to the head. All start at 0.
	flight = {
		dur_ms = 300,
		layers = {
			em("flight_dart", "CORE", "S01_PaintFireball", "low", 0, 300, 1.3, STARC, "linearOut", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.14,
				locked_to_part = true,
				speed_range = { 0.01, 0.05 },
				spread = 0,
				rot = { 0, 360 },
				rot_speed = { -120, 120 },
				size_keys = { { 0, 0.8 }, { 0.4, 1.3 }, { 1, 0.9 } },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_body", "SPARKS", "S01_PaintStreak", "low", 0, 300, 5.2, FLAME, "linearOut", "linearOut", {
				count = 1,
				rate = 6,
				lifetime = 0.4,
				locked_to_part = true,
				speed_range = { 0.2, 0.5 },
				spread = 0,
				emit_dir = "Back",
				orient = "VelocityParallel",
				aim = true,
				squash = 0.05,
				size_keys = { { 0, 1.2 }, { 0.7, 5.0 }, { 1, 5.4 } },
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.35 }, { 1, 0.85 } },
				neon = true,
			}),
			em("flight_long", "SPARKS", "S01_PaintLick", "full", 0, 300, 3.4, FLAME, "linearOut", "linearOut", {
				count = 2,
				rate = 100,
				lifetime = 0.16,
				speed_range = { 1, 3 },
				spread = 5,
				squash = 0.1,
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Back",
				size_keys = { { 0, 1.4 }, { 0.3, 3.4 }, { 1, 0.8 } },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"flight_tail",
				"SPARKS",
				"S01_PaintStreak",
				"full",
				0,
				300,
				4.2,
				{ RED, RED, DARK },
				"linearOut",
				"linearOut",
				{
					count = 2,
					rate = 60,
					lifetime = 0.26,
					speed_range = { 2, 4 },
					spread = 4,
					squash = 0.05,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Back",
					size_keys = { { 0, 2.4 }, { 0.3, 4.2 }, { 1, 2.8 } },
					alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}
			),
			em("flight_embers", "SPARKS", "S01_PaintSparks", "full", 0, 300, 1.0, BODY, "linearOut", "linearOut", {
				count = 1,
				rot = { 0, 360 },
				rate = 18,
				lifetime = 0.3,
				speed_range = { 1, 3 },
				spread = 30,
				emit_dir = "Back",
				size_keys = { { 0, 1.4 }, { 1, 0.4 } },
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 300, 2.4, GLOWC, "snap", "linearOut", {
				count = 1,
				rate = 16,
				lifetime = 0.2,
				locked_to_part = true,
				speed_range = { 0, 0.1 },
				spread = 0,
				size_keys = { { 0, 1.4 }, { 0.5, 2.4 }, { 1, 1.6 } },
				alpha_keys = SOFT(0.55, 0.7, 1),
			}),
		},
	},
	hit = {
		normal = hit("", 350, 1, 220, 8, false),
		heavy = hit("_heavy", 400, 1.4, 300, 10, true),
		boss = hit("_boss", 700, 1.9, 480, 14, true),
	},
	ability = {
		-- [1] pierce (per victim behind the target): not the normal hit: a flame burst + 8 fat flame lenses + 4 embers, no glow, no smoke.
		{
			name = "pierce",
			dur_ms = 300,
			layers = {
				flameFlash("pierce_flash", 0, 220, 3.2),
				spikes("pierce_spikes", "low", 0, 280, 2.4, 8, 1.0),
				embers("pierce_embers", "full", 60, 220, 0.55, 6, { lifetime = 0.22 }),
			},
		},
		-- [2] pre (Wyrmfire telegraph, 300 ms before the tick): fat flame lenses stream INTO the die from a sphere, a flame swells
		-- on the die, a red glow grows and a flat gold ring shrinks inward.
		{
			name = "pre",
			dur_ms = 300,
			layers = {
				em("pre_gather", "SPARKS", "S01_PaintLick", "low", 0, 300, 1.6, FLAME, "linearOut", "linearOut", {
					count = 14,
					lifetime = 0.28,
					speed_range = { 8, 12 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					orient = "VelocityParallel",
					att_offset = { 0, 1, 0 },
					squash = 0.1,
					size_keys = { { 0, 0.6 }, { 0.5, 1.6 }, { 1, 0.3 } },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				tongues("pre_flame", "CORE", "full", 0, 300, 2.6, 0.22, {
					tex = "S01_PaintTongueC",
					rate = 24,
					att_offset = { 0, 0.9, 0 },
					speed_range = { 0.5, 1.5 },
					size_keys = { { 0, 0.5 }, { 1, 2.6 } },
					alpha_keys = { { 0, 0.5 }, { 0.7, 0.4 }, { 1, 1 } },
				}),
				glow("pre_glow", "full", 0, 300, 4.5, GLOWC, {
					att_offset = { 0, 1, 0 },
					size_keys = { { 0, 1.4 }, { 1, 4.5 } },
					alpha_keys = SOFT(0.45, 0.55, 1),
				}),
				ring("pre_ring", "full", 0, 280, 3.0, 0.8),
			},
		},
		-- [3] trigger (server tick, die top): a big flame burst, 9 uneven fat flame lenses, flat ring, embers, light + tint.
		{
			name = "trigger",
			dur_ms = 720,
			layers = {
				flameFlash("proc_disc", 0, 450, 5.4, {
					tex = "S01_PaintFireball",
					att_offset = { 0, 1, 0 },
					size_keys = { { 0, 1.8 }, { 0.3, 5.2 }, { 1, 3.4 } },
				}),
				flameFlash("proc_star", 0, 420, 7.0, { att_offset = { 0, 1, 0 } }),
				ring("proc_ring", "low", 40, 360, 0.8, 4.5),
				tx("proc_label", 120, 600, nil, CREAM, "die", 1.2),
				embers("proc_embers", "full", 80, 420, 0.5, 8, { speed_range = { 3, 9 }, accel = { 0, 3, 0 } }),
				light("proc_light", "full", 0, 400, 6.0, 1.2, "easeOut"),
				-- (the gold screen tint was dropped: a Secret die is capped at 6 layers per beat, and 7 stopped the whole Dice module loading)
			},
		},
		-- [4] lane (LOOP, one per segment, ~13 studs apart along the REAL path, ignited exit -> entrance by the wiring with S01.sweepDelay,
		-- cancelled at Wf.T + Wf.Dur): a CARPET of painted flame. A wide PaintBed drifts and swells (the ignition pop is its t=0 burst),
		-- curled tongues lick over it, hold = true keeps both emitters up to ctx.holdS (loop=true alone does nothing). 2 emitters x 7 segments = 14 of the 24-emitter FxCore pool (the old 4 x 7 = 28 starved segments), ~6 live each.
		{
			name = "lane",
			dur_ms = 1000,
			loop = true,
			layers = {
				bed("lane_flame", "low", 0, 1000, 7.0, 1.8, {
					rate = 10, -- ~14 live of big overlapping beds: continuous carpet, neighbours (13 studs apart) overlap
					count = 3, -- ignition pop at t=0 (the flame front as each segment lights)
					hold = true,
					spread = 15,
					speed_range = { 0.2, 1 },
					size_keys = { { 0, 4.0 }, { 0.25, 7.0 }, { 1, 5.0 } },
					att_offset = { 0, 0.3, 0 },
				}),
				tongues("lane_flame2", "CORE", "low", 0, 1000, 3.2, 1.6, {
					tex = "S01_PaintTongueB",
					rate = 9,
					count = 3,
					hold = true,
					att_offset = { 0, 0.4, 0 },
					speed_range = { 0.5, 1.5 },
					spread = 25,
					size_keys = { { 0, 1.6 }, { 0.3, 3.2 }, { 1, 1.0 } },
				}),
			},
		},
		-- [5] burn_end (per segment, 300): the carpet collapses: a flame bed and fat tongues shrink to red, a red glow, embers rise.
		{
			name = "burn_end",
			dur_ms = 300,
			layers = {
				tongues("burnend_flames", "CORE", "low", 0, 300, 4.0, 0.28, {
					tex = "S01_PaintTongueC",
					count = 3,
					att_offset = { 0, 0.4, 0 },
					spread = 70,
					size_keys = { { 0, 3.0 }, { 0.3, 4.0 }, { 1, 0.3 } },
				}),
				bed("burnend_puff", "full", 0, 300, 9.0, 0.28, {
					count = 3,
					att_offset = { 0, 0.3, 0 },
					size_keys = { { 0, 9.0 }, { 1, 1.6 } },
				}),
			},
		},
	},
	-- Per-enemy burn (status label badges never render, R15): start flame puff, 1 s loop of licking flames, end puff.
	status = {
		start = {
			dur_ms = 280,
			layers = {
				tx("st_label", 0, 280, nil, CREAM, "enemy", 0.9),
				tongues("status_flame", "CORE", "low", 0, 280, 1.8, 0.28, {
					tex = "S01_PaintTongueC",
					count = 3,
					att_offset = AT,
					spread = 40,
				}),
				embers("status_puff", "low", 0, 280, 0.5, 6, {
					lifetime = 0.3,
					speed_range = { 1, 3 },
					spread = 70,
					att_offset = AT,
					accel = { 0, 2, 0 },
				}),
				em("status_glow", "GLOW", "SoftGlow", "full", 0, 280, 2.0, HOTG, "outCubic", "linearOut", {
					count = 3,
					lifetime = 0.28,
					size_start = 1.0,
					att_offset = AT,
					alpha_keys = SOFT(0.6, 0.7, 1),
					neon = true,
				}),
			},
		},
		loop = {
			dur_ms = 1000,
			loop = true,
			layers = {
				tongues("loop_puff", "CORE", "low", 0, 1000, 1.9, 0.8, {
					tex = "S01_PaintTongueB",
					rate = 9,
					count = 2,
					att_offset = { 0, 0.9, 0 },
					speed_range = { 0.8, 1.8 },
				}),
				em("loop_embers", "SPARKS", "S01_PaintSparks", "low", 0, 1000, 0.9, BODY, "linearOut", "linearOut", {
					rate = 5,
					count = 1,
					lifetime = 0.7,
					rot = { 0, 360 },
					speed_range = { 0.5, 1.5 },
					spread = 50,
					emit_dir = "Top",
					att_offset = AT,
					size_keys = { { 0, 0.9 }, { 1, 0.3 } },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				em("loop_glow", "GLOW", "SoftGlow", "full", 0, 1000, 2.0, GLOWC, "outCubic", "linearOut", {
					rate = 4,
					count = 1,
					lifetime = 1.1,
					size_start = 1.4,
					att_offset = AT,
					alpha_keys = SOFT(0.65, 0.7, 1),
				}),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				tongues("end_puff", "CORE", "low", 0, 300, 1.8, 0.3, {
					tex = "S01_PaintTongueA",
					count = 4,
					att_offset = AT,
					size_keys = { { 0, 1.6 }, { 1, 0.2 } },
					colors = { RED, RED, DARK },
				}),
			},
		},
	},
	-- Merge (1400): soft gold flare + flat ground ring, a fat flame breath forward (0-600), a red glow peaking ~900, the flame carpet
	-- from 400, embers. The dust ring, sparks, pillar and tint are dropped (6-layer cap).
	merge = {
		dur_ms = 1400,
		layers = {
			flash("ma_flare", 0, 120, 4.5),
			ring("mb_ring", "low", 0, 500, 0.8, 4.6),
			em("md_breath", "CORE", "S01_PaintStreak", "full", 0, 600, 6.0, FLAME, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.6,
				speed_range = { 8, 16 },
				spread = 6,
				squash = 0.1,
				orient = "VelocityParallel",
				emit_dir = "Right",
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 1.5 }, { 0.4, 6.0 }, { 1, 1.2 } },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			glow("md_glow", "full", 200, 900, 5.0, GLOWC, {
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 2.0 }, { 0.5, 5.0 }, { 1, 4.0 } },
			}),
			bed(
				"md_carpet",
				"low",
				400,
				1000,
				4.0,
				0.7,
				{ tex = "S01_PaintRoll", rate = 14, count = 2, att_offset = { 0, 0.4, 0 } }
			),
			embers(
				"md_embers",
				"full",
				300,
				700,
				0.45,
				10,
				{ lifetime = 0.5, att_offset = { 0, 1, 0 }, accel = { 0, 3, 0 } }
			),
		},
	},
	-- Summon (550): flat ring, a flame bed + fat tongues burst up, a soft gold core that pops and fades by 300, embers last.
	summon = {
		dur_ms = 550,
		layers = {
			ring("summon_ring", "low", 0, 350, 0.8, 3.5),
			bed("summon_flame_puff", "low", 0, 400, 3.6, 0.4, {
				tex = "S01_PaintRoll",
				count = 3,
				att_offset = { 0, 0.6, 0 },
				spread = 30,
				size_keys = { { 0, 1.2 }, { 0.5, 3.6 }, { 1, 0.6 } },
			}),
			tongues("summon_tongues", "CORE", "full", 0, 400, 2.2, 0.4, {
				tex = "S01_PaintTall",
				count = 5,
				att_offset = { 0, 0.8, 0 },
				spread = 35,
			}),
			flash("summon_core", 0, 300, 3.0),
			embers("summon_embers", "full", 0, 500, 0.45, 10, { lifetime = 0.4, att_offset = { 0, 1, 0 } }),
		},
	},
}

return S01
