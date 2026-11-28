--!strict
-- C11 Blast, particle-emitter rule (R-044, research A6). Source: _RD/dice/C11/study.md section 6, sheet C11-blast.png,
-- rulings R-016 (impact keys on the server Flight stamp; ring radius 8 is a visual only, server splash numbers win;
-- pooled ring cap + Low-tier halving; two stacked 8-point stars with EQUAL arms, no sunwheel) and R-017 (printed hex).
-- Dominant shape: the flat ground ring growing to radius 8 (the die's identity). Secondary (<= 40%): orange 8-point star
-- burst + radial spark lines. Hues: orange #FF8C42 + yellow #FFD166 + near-white core (2 + neutral).
-- Mesh layers: NONE. travel rides emitters on a pooled carrier (glow, hot core, ember streak); `core` is only the
-- framework's neon fallback if no emitter could be borrowed. Texts: none (no number is shown), so nothing to source.
-- Phases (ms; every one-shot < 1.2 s, all Lifetimes <= 0.7 s):
--   launch  anticipation 0-200 (the sheet's charge): glow on the die top + inward motes; muzzle star at 160.
--   travel  orb: soft orange glow + white-yellow hot core + tapering ember streak; length = server Flight stamp.
--   impact  0 stacked stars (orange 8-point under a smaller yellow one, both point-up, equal arms, flash) | 0 radial
--           sparks 12 | 0 ring (shockwave texture x2, radius 8 in ~180 ms, quad-out, fade by 300) | 0 dashed marker
--           (vortex outline, radius 8, same life) | +60 embers 4 (follow-through, gone by ~700).
--   impactLite  the same without ring and marker: played when the pooled ring cap is hit (C11.impactPhase).
--   merge   small ring pulse r 0.5 -> 4 + 6 sparks, 0-250.
-- Tiers: T1 everything; T2 (Low) halves sparks/ring/stars, skips marker, embers, glow and motes, and halves the ring cap;
-- reduced motion drops `spark` layers and keeps flashes >= 0.4 transparency. Authored for a 4-stud die; the ring radius
-- is a visual constant and scales with the framework's size factor k (1 for the 4-stud die).
-- Ring/marker use VelocityPerpendicular + speed 0.01 (the Disc shape has no radius control on an attachment, see
-- fw_requests C11). Needs Studio for the look.

local ORANGE = Color3.fromHex("FF8C42")
local YELLOW = Color3.fromHex("FFD166")
local WHITE = Color3.fromHex("FFF3D6")
local EMBER = Color3.fromHex("A8481A") -- dark burnt orange end of the hue shift
local BODY = Color3.fromHex("D9622B")

local RING_RADIUS = 8 -- sheet and server splash agree (R-016); visual only
local RING_CAP = 6 -- full ring effects per second across the game
local RING_CAP_LOW = 3

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.4, mid }, { 1, to } }
end

local C11 = {}

C11.id = "C11"
C11.name = "Blast"
C11.RING_RADIUS = RING_RADIUS

-- Sliding one-second gate for full ring effects. now = os.clock()-style seconds; low = Low tier. Pure state per gate.
function C11.newRingGate(): (number, boolean) -> boolean
	local stamps: { number } = {}
	return function(now: number, low: boolean): boolean
		local keep: { number } = {}
		for _, s in stamps do
			if now - s < 1 then
				table.insert(keep, s)
			end
		end
		stamps = keep
		if #stamps >= (if low then RING_CAP_LOW else RING_CAP) then
			return false
		end
		table.insert(stamps, now)
		return true
	end
end

local ringGate = C11.newRingGate()

-- Phase name the impact caller plays: "impact" while under the ring cap, else "impactLite" (stars + sparks only).
function C11.impactPhase(now: number, low: boolean): string
	return if ringGate(now, low) then "impact" else "impactLite"
end

C11.travel = {
	speed = 100, -- fallback only; the server Flight stamp wins
	emitters = {
		{
			kind = "emitter",
			texture = "flare",
			color = fade(YELLOW, ORANGE, EMBER),
			rate = 24,
			lifetime = 0.12,
			size = { { 0, 1.5 }, { 1, 0.9 } },
			transparency = { { 0, 0.35 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, YELLOW, ORANGE), -- hot centre
			rate = 20,
			lifetime = 0.1,
			size = { { 0, 0.7 }, { 1, 0.5 } },
			transparency = { { 0, 0 }, { 1, 0.4 } },
			lockedToPart = true,
		},
		{
			kind = "emitter",
			texture = "fireSparks",
			color = fade(ORANGE, ORANGE, EMBER), -- long tapering streak, ~3x orb length
			rate = 50,
			lifetime = { 0.12, 0.2 },
			size = { { 0, 0.55 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 8,
			squash = -0.7,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
	},
	core = { color = ORANGE, size = 0.9 }, -- neon fallback only
}

C11.launch = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(ORANGE, YELLOW, WHITE), -- charge glow on the die top
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 1.4 }, { 0.8, 3.4 }, { 1, 3.4 } },
			transparency = { { 0, 0.6 }, { 0.8, 0.3 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		motes = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(YELLOW, ORANGE, EMBER),
			burst = 6,
			lifetime = 0.2,
			size = { { 0, 0.3 }, { 1, 0.05 } },
			speed = -5, -- inward gather
			spread = 180,
			spark = true,
			low = "skip",
		},
		star = {
			kind = "emitter",
			texture = "sparkles",
			color = YELLOW,
			burst = 1,
			lifetime = 0.08,
			size = { { 0, 0.6 }, { 1, 1.3 } },
			transparency = { { 0, 0.05 }, { 1, 1 } },
			rotation = 0,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 0, layer = "motes" },
		{ t = 160, layer = "star" },
	},
}

local function ringLayers(): { [string]: any }
	return {
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(WHITE, YELLOW, ORANGE), -- thin yellow-white rim, orange glow
			burst = 2, -- stacked: the texture alpha is only ~87/255
			lifetime = 0.3,
			size = { { 0, 0.4 }, { 0.6, RING_RADIUS * 2 * 0.95 }, { 1, RING_RADIUS * 2 } }, -- quad-out: 180 ms of 300
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = 0.01, -- VelocityPerpendicular needs a non-zero speed to lie flat
			orientation = "VelocityPerpendicular",
			flash = true,
		},
		marker = {
			kind = "emitter",
			texture = "vortex", -- thin outline with bright dots: the dashed radius-8 circle
			color = YELLOW,
			burst = 1,
			lifetime = 0.3,
			size = RING_RADIUS * 2,
			transparency = { { 0, 1 }, { 0.2, 0.4 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			low = "skip",
		},
	}
end

local function impact(withRing: boolean): any
	local layers: { [string]: any } = {
		starOuter = {
			kind = "emitter",
			texture = "sparkles", -- 8-point star, equal arms, point up
			color = fade(ORANGE, ORANGE, EMBER),
			burst = 1,
			lifetime = 0.18,
			size = { { 0, 1.2 }, { 0.4, 2.6 }, { 1, 2.4 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
			rotation = 0,
			flash = true,
		},
		starInner = {
			kind = "emitter",
			texture = "sparkles", -- smaller yellow star, concentric, same orientation
			color = fade(WHITE, YELLOW, ORANGE),
			burst = 1,
			lifetime = 0.12, -- 1-3 frames of peak: the brightest element
			size = { { 0, 0.8 }, { 0.5, 1.5 }, { 1, 1.4 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = 0,
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(WHITE, ORANGE, EMBER),
			burst = 12,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 0.4 }, { 1, 0 } },
			speed = { 10, 18 },
			spread = 180,
			drag = 4,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		embers = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(ORANGE, ORANGE, EMBER),
			burst = 4,
			lifetime = { 0.5, 0.7 },
			size = { { 0, 0.3 }, { 0.5, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 2, 4 },
			spread = 40,
			accel = Vector3.new(0, 2, 0),
			spark = true,
			low = "skip",
		},
	}
	local timeline: { { any } } = {
		{ t = 0, layer = "starOuter" },
		{ t = 0, layer = "starInner" },
		{ t = 0, layer = "sparks" },
		{ t = 60, layer = "embers" },
	}
	if withRing then
		for name, layer in ringLayers() do
			layers[name] = layer
		end
		table.insert(timeline, 3, { t = 0, layer = "ring" })
		table.insert(timeline, 4, { t = 0, layer = "marker" })
	end
	return { layers = layers, timeline = timeline }
end

C11.impact = impact(true)
C11.impactLite = impact(false)

-- Merge cue: small ring pulse r 0.5 -> 4 plus 6 sparks, 0-250 ms.
C11.merge = {
	layers = {
		pulse = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(YELLOW, ORANGE, EMBER),
			burst = 2,
			lifetime = 0.25,
			size = { { 0, 1 }, { 0.6, 7.6 }, { 1, 8 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(YELLOW, ORANGE, BODY),
			burst = 6,
			lifetime = 0.25,
			size = { { 0, 0.35 }, { 1, 0 } },
			speed = { 4, 8 },
			spread = 180,
			drag = 3,
			spark = true,
			low = "halve",
		},
	},
	timeline = { { t = 0, layer = "pulse" }, { t = 0, layer = "sparks" } },
}

return C11
