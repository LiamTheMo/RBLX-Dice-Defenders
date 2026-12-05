--!strict
-- S02 Doomsday (Secret), particle-emitter style (R-044, A6_pro_vfx.md). Sheet S02-doomsday.png, study S02/study.md s6.
-- Palette is the full R-007/R-027 flip from the old red/gold: body navy #101628, silver #C8DBE6, cyan #32D9E6, saturated
-- violet #9A63EE (painted/icon colour, not the pale #98BCFF swatch) + near-white flash. Hues: cyan + violet + neutral.
-- Colour over life: white -> cyan -> violet/navy. Mesh layers: NONE; no baked text; no skull/glyph shapes at all.
-- Dominant shape: the lane sigil on the telegraph and the cyan shock ring on the strike; secondary (hit starburst,
-- merge rays, projectile) <= 40%.
-- Sigil: the sheet shape is unreadable, so it is a PLAIN ring: a double ring (vortex quads) with ring-edge ticks of two
-- unequal lengths at random spacing and a converging mote stream. No spokes, no spiral, no pseudo-runic marks. Hit ticks and
-- merge rays are uneven (counts 7+5 / 8+5+3 with random angles), never 12/16/24 equal rays.
-- Server truth: the strike period is the server `every` (30 s, wins over the sheet's 31.85 s); the chunk label "-N%" is built
-- from the server chunk fraction ctx.pct (10% base, ramps +0.5% per class from 11), never a literal 10.
-- Phases (ms): launch gather 0-100 (anticipation); impact flash 0-70 (brightest), starburst 0-260, ring 50-400; telegraph
-- 1000 (sigil draws in, ends as the strike lands); proc (strike) flash 0-80, shock ring 0-300, label 120-720; drain hit-flash
-- on each victim 120 ms; merge <= 900. Status countdown = held fill, re-run per quarter (see caller contract).
-- Tier T1 (proc, telegraph, merge), T2 hit/travel. Low: gather, glow, tick layers halved or skipped; reduced motion drops
-- `spark` layers and keeps flashes >= 0.4. Not covered here (caller/UI): sky tint (ColorCorrection cyan, cap 0.35 / 0.2
-- reduced), HP-bar chunk drain; both stay in the existing MythicSecretFx gui path.
-- Caller contract (cosmetic only):
--  * travel / launch / impact: Dice.Play as for any die.
--  * telegraph: on the server marker Dm, at Dm - 1000 ms: Dice.Play("S02","telegraph",{cf = lane centre ground point, dieSize = 4}).
--  * proc (strike): at Dm: Dice.Play("S02","proc",{cf = lane centre, dieSize = 4, pct = server doom.pct}) (bosses read bossPct);
--    drain: per victim in Ds: Dice.Play("S02","drain",{enemy = part}).
--  * status: every quarter of the period (S02.quarter(elapsedS, S02.periodSeconds(every))): cancel the previous handle and
--    Loop.run(S02.statusPhase(q), {cf = die top + 1.6, dieSize = 4}); hold safety is 10 s, a quarter is 7.5 s.
--  * merge: Dice.Play("S02","merge",{cf = die centre, dieSize}).
-- Needs Studio for: ring reads on the lane, tick unevenness read, bright-ground, phone size.

local NAVY = Color3.fromHex("101628")
local SILVER = Color3.fromHex("C8DBE6")
local CYAN = Color3.fromHex("32D9E6")
local VIOLET = Color3.fromHex("9A63EE")
local WHITE = Color3.fromHex("F4FBFF")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local S02 = {}

S02.id = "S02"
S02.name = "Doomsday"
S02.EVERY = 30 -- Config\Dice S02 doom.every; the live value is passed in

-- Server period in seconds (the server `every` wins over the sheet's 31.85 s).
function S02.periodSeconds(every: number?): number
	if type(every) == "number" and every > 0 then
		return every
	end
	return S02.EVERY
end

-- Countdown quarter 0..4 (sheet fills at 0/25/50/75/100%).
function S02.quarter(elapsedS: number, periodS: number): number
	if periodS <= 0 then
		return 0
	end
	return math.clamp(math.floor(elapsedS / periodS * 4), 0, 4)
end

-- "-N%" (one decimal at most) from the server chunk fraction; nil without one.
function S02.pctText(frac: any): string?
	if type(frac) ~= "number" or frac <= 0 then
		return nil
	end
	return ("-%s%%"):format(tostring(math.floor(frac * 1000 + 0.5) / 10))
end

-- Projectile: dark navy rock with cyan vein sparkle, cyan glow, white-cyan core streak, violet tail.
S02.travel = {
	speed = 100, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- rock: dark, LightEmission 0 so it reads on bright ground
			kind = "emitter",
			texture = "dot",
			color = fade(NAVY, NAVY, NAVY),
			rate = 24,
			lifetime = 0.1,
			size = { { 0, 0.9 }, { 1, 0.7 } },
			transparency = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
			lightEmission = 0,
			rotation = { 0, 360 },
			lockedToPart = true,
		},
		{ -- cyan crack veins
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, CYAN),
			rate = 14,
			lifetime = 0.12,
			size = { { 0, 0.6 }, { 1, 0.3 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			lockedToPart = true,
		},
		{ -- soft glow
			kind = "emitter",
			texture = "implosion",
			color = fade(CYAN, CYAN, VIOLET),
			rate = 14,
			lifetime = 0.22,
			size = { { 0, 1.5 }, { 1, 0.4 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- bright core streak
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, VIOLET),
			rate = 40,
			lifetime = 0.15,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 0.5, 2 },
			squash = -0.9,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		{ -- violet tail, darkening
			kind = "emitter",
			texture = "dot",
			color = fade(CYAN, VIOLET, NAVY),
			rate = 28,
			lifetime = 0.26,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 12,
			spark = true,
			low = "halve",
		},
	},
	core = { color = CYAN, size = 0.5 }, -- fallback only
}

-- Launch: 100 ms inward gather of cyan motes, rim glow, small flare.
S02.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(SILVER, CYAN, VIOLET),
			burst = 8,
			lifetime = 0.1,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			speed = { 5, 9 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			lightEmission = 1,
			spark = true,
			low = "skip",
		},
		rim = {
			kind = "emitter",
			texture = "implosion",
			color = fade(SILVER, CYAN, NAVY),
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 2.0 }, { 0.5, 4.5 }, { 1, 3.5 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		flare = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.3 }, { 1, 0.6 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 0, layer = "rim" }, { t = 70, layer = "flare" } },
}

-- Hit: white-cyan flash, uneven ~12-spike burst (7 fast + 5 short), ring of fine irregular ticks, cyan glow, thin shock ring.
S02.impact = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, CYAN),
			burst = 2,
			lifetime = 0.07,
			size = { { 0, 1.0 }, { 0.5, 2.8 }, { 1, 1.8 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		spikesA = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 7,
			lifetime = { 0.14, 0.26 },
			size = { { 0, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 16, 26 },
			spread = 180,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		spikesB = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(SILVER, CYAN, NAVY),
			burst = 5,
			lifetime = { 0.1, 0.2 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 13 },
			spread = 180,
			drag = 5,
			squash = -0.7,
			orientation = "VelocityParallel",
			spark = true,
			low = "skip",
		},
		ticks = { -- fine ticks around the ring edge, random spacing and speed (never an even ring of marks)
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 11,
			lifetime = { 0.2, 0.4 },
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 6, 12 },
			drag = 5,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			shapePartial = 0.9,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, CYAN, NAVY),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.0 }, { 0.4, 2.8 }, { 1, 3.2 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 2,
			lifetime = 0.35,
			size = { { 0, 0.4 }, { 0.6, 6.0 }, { 1, 7.0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = 0.01,
			shape = "Disc",
			emissionDirection = "Top",
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "spikesA" },
		{ t = 20, layer = "spikesB" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "ticks" },
		{ t = 50, layer = "ring" },
	},
}

-- Telegraph (1 s): the sigil draws in over the lane. Plain double ring + converging violet motes + ring-edge ticks of two
-- lengths at random spacing; ends as the strike lands. Authored for dieSize 4 (radius ~7 studs at k = 1).
S02.telegraph = {
	layers = {
		ring = {
			kind = "emitter",
			texture = "vortex",
			color = fade(SILVER, CYAN, CYAN),
			rate = 6,
			window = { 0, 0.6 },
			lifetime = 0.4,
			size = { { 0, 12 }, { 1, 14 } },
			transparency = { { 0, 1 }, { 0.3, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			shape = "Disc",
			emissionDirection = "Top",
			lightEmission = 0.8,
		},
		inner = {
			kind = "emitter",
			texture = "vortex",
			color = fade(CYAN, VIOLET, VIOLET),
			rate = 5,
			window = { 0, 0.55 },
			lifetime = 0.4,
			size = { { 0, 6.5 }, { 1, 8 } },
			transparency = { { 0, 1 }, { 0.3, 0.4 }, { 0.8, 0.5 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			shape = "Disc",
			emissionDirection = "Top",
			lightEmission = 0.8,
		},
		ticksLong = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, VIOLET),
			rate = 11,
			window = { 0.1, 0.7 },
			lifetime = 0.35,
			size = { { 0, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 0.3, 1 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			shapePartial = 0.93,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		ticksShort = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(SILVER, CYAN, NAVY),
			rate = 17,
			window = { 0.1, 0.7 },
			lifetime = 0.3,
			size = { { 0, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.2, 1.5 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			shapePartial = 0.93,
			squash = -0.7,
			orientation = "VelocityParallel",
			spark = true,
			low = "skip",
		},
		converge = {
			kind = "emitter",
			texture = "dot",
			color = fade(CYAN, VIOLET, NAVY),
			rate = 20,
			window = { 0.2, 0.65 },
			lifetime = 0.3,
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 8, 14 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		core = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 1.0 }, { 0.5, 4.0 }, { 1, 2.0 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "ring" },
		{ t = 0, layer = "inner" },
		{ t = 0, layer = "ticksLong" },
		{ t = 0, layer = "ticksShort" },
		{ t = 0, layer = "converge" },
		{ t = 800, layer = "core" },
	},
}

-- Strike (server marker Dm): white-cyan flash, lane-wide cyan shock ring, uneven spark rim, glow; label "-N%" from ctx.pct.
S02.proc = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, CYAN),
			burst = 2,
			lifetime = 0.08,
			size = { { 0, 2.0 }, { 0.5, 6.0 }, { 1, 4.0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 2,
			lifetime = 0.3,
			size = { { 0, 1.0 }, { 0.6, 26 }, { 1, 30 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			speed = 0.01,
			shape = "Disc",
			emissionDirection = "Top",
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 18,
			lifetime = { 0.2, 0.4 },
			size = { { 0, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 20, 34 },
			drag = 4,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CYAN, CYAN, NAVY),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 3.0 }, { 0.4, 9.0 }, { 1, 7.0 } },
			transparency = { { 0, 0.45 }, { 0.4, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = 600,
			color = SILVER,
			format = function(ctx: any): string?
				return S02.pctText(ctx.pct)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "ring" },
		{ t = 30, layer = "sparks" },
		{ t = 40, layer = "glow" },
		{ t = 120, layer = "label" },
	},
}

-- Drain: a cyan hit-flash on one victim (the HP-bar chunk cut stays in the gui path).
S02.drain = {
	layers = {
		hit = {
			kind = "highlight",
			dur = 120,
			color = CYAN,
			fill = { { 0, 0.4 }, { 120, 1 } },
			outline = { { 0, 0.3 }, { 120, 1 } },
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "hit" } },
}

-- Countdown mark above the die (held): navy under-ring, cyan ring, silver-to-cyan fill motes whose density follows the
-- quarter (0..4), a faint violet core. Re-run per quarter by the caller; 7.5 s < the 10 s hold safety stop.
function S02.statusPhase(q: number)
	local p = math.clamp(q, 0, 4) / 4
	return {
		layers = {
			under = {
				kind = "emitter",
				texture = "vortex",
				color = fade(NAVY, NAVY, NAVY),
				rate = 3,
				window = { 0, 10 },
				hold = true,
				lifetime = 0.7,
				size = { { 0, 3.2 }, { 1, 3.2 } },
				transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 0,
				lockedToPart = true,
			},
			ring = {
				kind = "emitter",
				texture = "vortex",
				color = fade(CYAN, CYAN, VIOLET),
				rate = 3,
				window = { 0, 10 },
				hold = true,
				lifetime = 0.7,
				size = { { 0, 3.0 }, { 1, 3.0 } },
				transparency = { { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.45 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 0.8,
				lockedToPart = true,
			},
			fill = {
				kind = "emitter",
				texture = "dot",
				color = fade(SILVER, CYAN, VIOLET),
				rate = 2 + 22 * p,
				window = { 0, 10 },
				hold = true,
				lifetime = 0.35,
				size = { { 0, 0.22 }, { 1, 0 } },
				transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				speed = { 2, 4 },
				shape = "Disc",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				lightEmission = 1,
				lockedToPart = true,
				spark = true,
				low = "halve",
			},
			core = {
				kind = "emitter",
				texture = "implosion",
				color = fade(VIOLET, VIOLET, NAVY),
				rate = 2,
				window = { 0, 10 },
				hold = true,
				lifetime = 0.6,
				size = { { 0, 0.8 }, { 0.5, 1.2 }, { 1, 0.6 } },
				transparency = { { 0, 1 }, { 0.3, 0.5 }, { 1, 1 } },
				lockedToPart = true,
				low = "skip",
			},
		},
		timeline = {
			{ t = 0, layer = "under" },
			{ t = 0, layer = "ring" },
			{ t = 40, layer = "fill" },
			{ t = 80, layer = "core" },
		},
	}
end

S02.status = S02.statusPhase(0)

-- Merge (T1, <= 0.9 s): cyan glow, shock ring, three uneven ray groups (8 / 5 / 3, random angles, unequal reach), flash.
S02.merge = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 2,
			lifetime = 0.6,
			size = { { 0, 1.5 }, { 0.4, 4.5 }, { 1, 2.2 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
		raysA = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 8,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.7 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 10, 16 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		raysB = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(SILVER, CYAN, NAVY),
			burst = 5,
			lifetime = { 0.25, 0.4 },
			size = { { 0, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 5, 9 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			squash = -0.7,
			orientation = "VelocityParallel",
			spark = true,
			low = "skip",
		},
		raysC = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, VIOLET, NAVY),
			burst = 3,
			lifetime = { 0.3, 0.4 },
			size = { { 0, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 14, 20 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			squash = -0.9,
			orientation = "VelocityParallel",
			spark = true,
			low = "skip",
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(WHITE, CYAN, VIOLET),
			burst = 2,
			lifetime = 0.5,
			size = { { 0, 0.3 }, { 0.6, 6.5 }, { 1, 7.5 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = 0.01,
			shape = "Disc",
			emissionDirection = "Top",
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			low = "skip",
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, CYAN),
			burst = 2,
			lifetime = 0.09,
			size = { { 0, 1.6 }, { 0.5, 4.0 }, { 1, 3.0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 40, layer = "raysA" },
		{ t = 60, layer = "raysB" },
		{ t = 80, layer = "raysC" },
		{ t = 90, layer = "ring" },
		{ t = 120, layer = "flash" },
	},
}

return S02
