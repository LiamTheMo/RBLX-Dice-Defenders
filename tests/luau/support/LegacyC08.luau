--!strict
-- C08 Anvil, REWORKED to the particle-emitter rule (R-044, research A6). Source: _RD/dice/C08/study.md section 6, sheet
-- C08-anvil.png. Dominant shape: a flat orange shock ring on the ground (the slam). Secondary (<= 40%): sparks and a
-- warm dust skirt. Hues: orange #FFB347, stone #9A99A1/#564F4C, dust #CBB6A5 + near-white core (2 + neutral).
-- Mesh layers kept, and why: (1) `travel` core is the Fx_Diamond stone stand-in for the slab: `travel` cannot carry an
-- emitter or a custom mesh yet. (2) status plate Fx_Star4: a status layer is a camera-facing mesh by construction
-- (the "xN" text sits on a solid plate; an emitter cannot hold legible text). No other mesh layers.
-- Phases (ms; every one-shot < 1.2 s, all Lifetimes <= 0.7 s):
--   launch  anticipation 0-300: heat glow on the die + rising sparks (up-arrow cue) + dust kick at the base; the slab
--           lifts/holds/slams in `travel` (server Flight stamp).
--   impact  0 white core flash (brightest, 1-3 frames) | +20 two stacked flat shock rings 6 studs | 0 sparks 10 (hot ->
--           dark, drag) | +40 dust skirt 4 | +60 two rock chips + ember tail (follow-through, gone by ~700).
--   proc    heavy hit (server Hv: Brute/Boss): same stack, ring 9 studs, sparks 20, 8 rock chunks, dust 8.
--   status  "xN" badge over Brute/Boss, text from ctx.vsMult (server vsKind), never the sheet literal.
--   merge   dust puff 12 + 4 stone chips, 0-500.
-- Tiers: T1 everything; T2 (Low) halves sparks/chips, keeps core flash + ring, skips dust/embers/anticipation extras;
-- reduced motion drops `spark` layers and keeps `flash` at transparency >= 0.4. Authored for a 4-stud die.
-- Rings use VelocityPerpendicular + speed 0.01 (no Shape field yet, fw_requests C08 rework). Needs Studio for the look.

local ORANGE = Color3.fromHex("FFB347")
local STONE = Color3.fromHex("9A99A1")
local ROCK = Color3.fromHex("564F4C")
local DUST = Color3.fromHex("CBB6A5")
local WHITE = Color3.fromHex("FFF1D6")
local EMBER = Color3.fromHex("7A3A10") -- dark burnt orange end of the hue shift

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.4, mid }, { 1, to } }
end

local C08 = {}

C08.id = "C08"
C08.name = "Anvil"

-- Badge label from the server-reported multiplier; nil when it is not a bonus.
function C08.badgeText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	local s = ("%.2f"):format(mult):gsub("0+$", ""):gsub("%.$", "")
	return "x" .. s
end

C08.travel = {
	speed = 140, -- fallback only; the server Flight stamp wins
	core = { color = STONE, size = 1.6, mesh = "Fx_Diamond" }, -- stand-in for the slab mesh, see fw_requests
	glow = { color = ORANGE, size = 1.2, transparency = 0.6, low = "skip" },
	trail = { color = ORANGE, width = 0.9, lifetime = 0.2, lightEmission = 1, transparency = 0.3, low = "skip" },
	spin = 20,
}

C08.launch = {
	layers = {
		heat = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, ORANGE, EMBER),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.2 }, { 0.6, 2.6 }, { 1, 2 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		rise = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, ORANGE, EMBER),
			burst = 5,
			lifetime = 0.3,
			size = { { 0, 0.45 }, { 1, 0 } },
			speed = { 5, 7 },
			spread = 14, -- narrow upward spray along the emitter's up axis: the "lifting" arrow cue
			drag = 3,
			orientation = "VelocityParallel",
			squash = -0.6,
			spark = true,
			low = "skip",
		},
		kick = {
			kind = "emitter",
			texture = "smoke",
			color = DUST,
			burst = 3,
			lifetime = 0.45,
			size = { { 0, 0.6 }, { 1, 1.6 } },
			speed = { 1, 2.5 },
			spread = 180,
			transparency = { { 0, 0.55 }, { 1, 1 } },
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "heat" },
		{ t = 0, layer = "rise" },
		{ t = 40, layer = "kick" },
	},
}

local function hit(heavy: boolean): any
	local h = if heavy then 1.5 else 1
	local ringEnd = if heavy then 9 else 6
	local layers: { [string]: any } = {
		core = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, ORANGE),
			burst = 2,
			lifetime = 0.1, -- 1-3 frames, the brightest element
			size = { { 0, 1.2 * h }, { 0.5, 3 * h }, { 1, 2 * h } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(WHITE, ORANGE, EMBER),
			burst = 2, -- stacked: the texture alpha is only ~87/255
			lifetime = 0.4,
			size = { { 0, 0.4 }, { 0.6, ringEnd * 0.95 }, { 1, ringEnd } }, -- quad-out: most of the growth early
			transparency = { { 0, 0.1 }, { 0.5, 0.4 }, { 1, 1 } },
			speed = 0.01, -- VelocityPerpendicular needs a non-zero speed to lie flat
			orientation = "VelocityPerpendicular",
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(WHITE, ORANGE, EMBER),
			burst = if heavy then 20 else 10,
			lifetime = if heavy then 0.45 else 0.4,
			size = { { 0, if heavy then 0.45 else 0.35 }, { 1, 0 } },
			speed = if heavy then { 7, 15 } else { 6, 12 },
			spread = 180,
			drag = 2,
			accel = Vector3.new(0, -20, 0),
			spark = true,
			low = "halve",
		},
		dust = {
			kind = "emitter",
			texture = "smoke",
			color = DUST,
			burst = if heavy then 8 else 4,
			lifetime = if heavy then 0.7 else 0.6,
			size = { { 0, 0.8 * h }, { 1, 2.4 * h } },
			speed = { 1, 4 },
			spread = 180,
			transparency = { { 0, 0.5 }, { 1, 1 } },
			low = "skip",
		},
		chips = {
			kind = "emitter",
			texture = "square",
			color = ROCK,
			burst = if heavy then 8 else 2,
			lifetime = 0.5,
			size = { { 0, 0.4 }, { 1, 0.2 } },
			speed = if heavy then { 4, 9 } else { 3, 6 },
			spread = 180,
			accel = Vector3.new(0, -25, 0),
			rotSpeed = { -200, 200 },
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
	return {
		layers = layers,
		timeline = {
			{ t = 0, layer = "core" },
			{ t = 0, layer = "sparks" },
			{ t = 20, layer = "ring" },
			{ t = 40, layer = "dust" },
			{ t = 60, layer = "chips" },
			{ t = 60, layer = "embers" },
		},
	}
end

C08.impact = hit(false)
-- Heavy hit on Brute/Boss (server Hv flag): ring 1.5x, sparks x2, dust x2, dark rock chunks.
C08.proc = hit(true)

-- Badge over a Brute/Boss; play with ctx.enemy, ctx.statusMs and ctx.vsMult (server vsKind value).
C08.status = {
	layers = {
		plate = {
			kind = "status",
			mesh = "Fx_Star4",
			roll = 0,
			color = ORANGE,
			size = 1.1,
			offset = 3.2,
			flash = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = 600,
			color = ORANGE,
			format = function(ctx: any): string?
				return C08.badgeText(ctx.vsMult)
			end,
		},
	},
	timeline = { { t = 0, layer = "plate" }, { t = 0, layer = "label" } },
}

-- Merge cue: dust puff 12 + 4 stone chips, 0-500 ms.
C08.merge = {
	layers = {
		puff = {
			kind = "emitter",
			texture = "smoke",
			color = DUST,
			burst = 12,
			lifetime = 0.5,
			size = { { 0, 0.8 }, { 1, 2.4 } },
			speed = { 1.5, 4 },
			spread = 180,
			transparency = { { 0, 0.5 }, { 1, 1 } },
			low = "halve",
		},
		chips = {
			kind = "emitter",
			texture = "square",
			color = STONE,
			burst = 4,
			lifetime = 0.45,
			size = { { 0, 0.35 }, { 1, 0.15 } },
			speed = { 3, 6 },
			spread = 180,
			accel = Vector3.new(0, -22, 0),
			rotSpeed = { -200, 200 },
			low = "halve",
		},
	},
	timeline = { { t = 0, layer = "puff" }, { t = 30, layer = "chips" } },
}

return C08
