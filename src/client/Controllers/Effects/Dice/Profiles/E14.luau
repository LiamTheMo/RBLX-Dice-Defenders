--!strict
-- E14 Surge (Epic), particle-emitter style (R-044, A6_pro_vfx.md). Sources: sheet E14-surge.png, _RD/dice/E14/study.md
-- section 6 (+ rulings R-005/R-009/R-017). Dominant shape: ONE jagged bolt (teal, white core). Secondary (<= 40%): the
-- magenta die outline, the cream buff ring, hit starburst. Hues: #1FB8D6 bolt, #FFF3B0 ring, #FF4FD8 telegraph (+ white
-- neutral). R-005: the VFX bolt is teal like the derived top texture and reads as a jagged streak with ~2 bends, never a
-- recognisable hero emblem; there is exactly ONE bolt per effect (no doubling). Colour over life: white -> #1FB8D6 -> deep teal.
-- Mesh layers: NONE (zigzag = spread-jittered streak emitter; ring = three unequal partial-disc arcs).
-- Server truth (R-009, study Findings 2/3): cycle 8000 ms, telegraph 300 + strike 100 (SURGE_DELAY 400), buff 6000 from
-- +400, idle 1600 (the sheet's 2000 loses); the buff text uses ctx.speed (server surge speed), never a literal 50%.
-- Hit has NO ground ring (sheet). Tier T2 (merge T1). Low: glow/smoke skipped, sparks halved; reduced motion drops
-- `spark` layers and keeps glows >= 0.4.
-- Caller contract (cosmetic, fields the client already gets):
--  * travel / launch / impact: Dice.Play as for any die (impact ctx.enemy for the highlight).
--  * pre (telegraph, 300 ms): ctx.enemy = the target board die part (magenta outline highlight), ctx.cf = its base.
--  * proc (strike, 100 ms): ctx.cf = the die top; the bolt falls from above.
--  * status (buff ring): KEEP the handle (hold layers, 10 s safety); cancel at SuAt or on merge; a refresh re-plays it.
--    ctx.speed = server surge speed for the label. warn (last 500 ms of the buff): play at buff end - 500.
-- Needs Studio for: zigzag read, arc offsets (all three arcs start at the same angle), outline on a die, bright ground.

local TEAL = Color3.fromHex("1FB8D6")
local DEEP = Color3.fromHex("0B4F61")
local CREAM = Color3.fromHex("FFF3B0")
local MAGENTA = Color3.fromHex("FF4FD8")
local WHITE = Color3.fromHex("FFFFFF")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local E14 = {}

E14.id = "E14"
E14.name = "Surge"

E14.CYCLE_MS = 8000
E14.TELEGRAPH_MS = 300
E14.STRIKE_MS = 100
E14.BUFF_MS = 6000
E14.WARN_MS = 500
E14.IDLE_MS = 1600 -- CYCLE - TELEGRAPH - STRIKE - BUFF (server wins over the sheet's 2000)

-- Buff label from the server value (0.5 + 0.01 per class step from class 5).
function E14.buffText(speed: number?): string?
	if type(speed) ~= "number" or speed <= 0 then
		return nil
	end
	return ("+%d%%"):format(math.floor(speed * 100 + 0.5))
end

-- Projectile: ONE core, a jittered streak (wide SpreadAngle gives the zigzag), soft glow.
E14.travel = {
	speed = 110, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- the single bolt core: stretched near-white streak
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TEAL, TEAL),
			rate = 30,
			lifetime = 0.1,
			size = { { 0, 0.6 }, { 1, 0.15 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			squash = -0.8,
			lightEmission = 1,
			lockedToPart = true,
		},
		{ -- zigzag: short fast streaks thrown wide, they read as bends behind the core
			kind = "emitter",
			texture = "sparkles",
			color = fade(TEAL, TEAL, DEEP),
			rate = 36,
			lifetime = 0.14,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			speed = { 4, 9 },
			spread = 40,
			orientation = "VelocityParallel",
			squash = -0.7,
			spark = true,
			low = "halve",
		},
		{ -- soft glow
			kind = "emitter",
			texture = "implosion",
			color = fade(CREAM, TEAL, DEEP),
			rate = 16,
			lifetime = 0.22,
			size = { { 0, 1.5 }, { 1, 0.4 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.75 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
	},
	core = { color = TEAL, size = 0.35 }, -- fallback only
}

-- Launch: anticipation 0-90 ms gather, then a small teal flare.
E14.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(CREAM, TEAL, DEEP),
			burst = 6,
			lifetime = 0.09,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			speed = { 4, 8 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			lightEmission = 1,
			spark = true,
			low = "skip",
		},
		flare = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, TEAL, DEEP),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.2 }, { 1, 0.6 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Hit (no ground ring): white starburst at 0 (brightest), glow +30, jagged sparks, dark smoke under the glow.
E14.impact = {
	layers = {
		hit = {
			kind = "highlight",
			color = TEAL,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, TEAL),
			burst = 2,
			lifetime = 0.08,
			size = { { 0, 1.0 }, { 0.5, 2.6 }, { 1, 1.8 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, TEAL, DEEP),
			burst = 10,
			lifetime = { 0.12, 0.25 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 14, 24 },
			spread = 180,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CREAM, TEAL, DEEP),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.0 }, { 0.4, 2.6 }, { 1, 3.0 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
		},
		smoke = {
			kind = "emitter",
			texture = "darkSmoke",
			color = DEEP,
			burst = 1,
			lifetime = 0.35,
			size = { { 0, 0.8 }, { 0.5, 1.9 }, { 1, 2.2 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "hit" },
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "sparks" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "smoke" },
	},
}

-- Telegraph (pre, 300 ms): magenta outline on the target die (highlight on ctx.enemy) pulsing once, a flat magenta ring
-- at its base and a few motes. Anticipation for the strike.
E14.pre = {
	layers = {
		outline = {
			kind = "highlight",
			color = MAGENTA,
			dur = E14.TELEGRAPH_MS,
			fill = { { 0, 1 }, { 150, 0.85 }, { E14.TELEGRAPH_MS, 1 } },
			outline = { { 0, 0.4 }, { 150, 0 }, { E14.TELEGRAPH_MS, 0.5 } },
			low = "skip",
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(MAGENTA, MAGENTA, DEEP),
			burst = 2,
			lifetime = 0.3,
			size = { { 0, 3.4 }, { 1, 5.0 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, MAGENTA, DEEP),
			burst = 6,
			lifetime = 0.25,
			size = { { 0, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			speed = { 3, 6 },
			spread = 25,
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "outline" }, { t = 0, layer = "ring" }, { t = 60, layer = "motes" } },
}

-- Strike (proc, 100 ms): the single bolt falls from above as jagged streaks thrown downward, near-white flash, sparks,
-- glow and a dark smoke puff so it reads on bright ground. Brightest element lasts 1-3 frames.
E14.proc = {
	layers = {
		bolt = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, TEAL, DEEP),
			burst = 6,
			lifetime = 0.1,
			size = { { 0, 1.0 }, { 1, 0.3 } },
			transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
			speed = { 70, 90 },
			spread = 14,
			emissionDirection = "Bottom",
			orientation = "VelocityParallel",
			squash = -0.9,
			lightEmission = 1,
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, TEAL),
			burst = 2,
			lifetime = 0.08,
			size = { { 0, 1.6 }, { 0.5, 3.6 }, { 1, 2.4 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(WHITE, TEAL, DEEP),
			burst = 12,
			lifetime = { 0.2, 0.4 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 16 },
			spread = 180,
			drag = 4,
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CREAM, TEAL, DEEP),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.5 }, { 0.4, 3.6 }, { 1, 4.0 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
		},
		smoke = {
			kind = "emitter",
			texture = "darkSmoke",
			color = DEEP,
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1.0 }, { 0.5, 2.4 }, { 1, 2.8 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "bolt" },
		{ t = 30, layer = "flash" },
		{ t = 50, layer = "sparks" },
		{ t = 50, layer = "glow" },
		{ t = 80, layer = "smoke" },
	},
}

-- Buff ring: three UNEQUAL partial-disc arcs (sweep 0.34 / 0.26 / 0.18 of a circle, different radii), then rising speed
-- lines, a soft glow and the server label. Hold layers: the caller cancels at buff end or on merge.
local function arc(sweep: number, speed: number, rate: number): { [string]: any }
	return {
		kind = "emitter",
		texture = "shockwave",
		color = fade(CREAM, CREAM, TEAL),
		rate = rate,
		window = { 0, 1 },
		hold = true,
		lifetime = 0.5,
		size = { { 0, 0.5 }, { 1, 0.3 } },
		transparency = { { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.35 }, { 1, 1 } },
		speed = speed,
		shape = "Disc",
		shapeStyle = "Surface",
		shapeInOut = "Outward",
		shapePartial = sweep,
		rotation = { 0, 360 },
		rotSpeed = 90,
		lightEmission = 1,
		lockedToPart = true,
	}
end

E14.status = {
	layers = {
		arcA = arc(0.34, 5.6, 8),
		arcB = arc(0.26, 6.4, 6),
		arcC = arc(0.18, 7.2, 5),
		lines = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(CREAM, TEAL, DEEP),
			rate = 20,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.3,
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 5, 8 },
			spread = 12,
			emissionDirection = "Top",
			orientation = "VelocityParallel",
			squash = -0.8,
			lockedToPart = true,
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CREAM, TEAL, DEEP),
			rate = 3,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.7,
			size = { { 0, 3.4 }, { 1, 3.8 } },
			transparency = { { 0, 1 }, { 0.2, 0.7 }, { 0.8, 0.75 }, { 1, 1 } },
			speed = 0.01,
			lockedToPart = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = 700,
			color = CREAM,
			format = function(ctx: any): string?
				return E14.buffText(ctx.speed)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "arcA" },
		{ t = 40, layer = "arcB" },
		{ t = 80, layer = "arcC" },
		{ t = 80, layer = "lines" },
		{ t = 80, layer = "glow" },
		{ t = 120, layer = "label" },
	},
}

-- Warning (last 500 ms of the buff): the ring flickers at 6 Hz (3 bursts); Low and reduced motion keep one fade only.
E14.warn = {
	layers = {
		flicker = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(CREAM, CREAM, DEEP),
			burst = 2,
			lifetime = 0.1,
			size = { { 0, 2.6 }, { 1, 3.2 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			low = "skip",
			spark = true,
		},
		fade = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(CREAM, TEAL, DEEP),
			burst = 1,
			lifetime = 0.5,
			size = { { 0, 2.8 }, { 1, 3.6 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "flicker" },
		{ t = 0, layer = "fade" },
		{ t = 167, layer = "flicker" },
		{ t = 333, layer = "flicker" },
	},
}

-- Merge (T1, ~500 ms): spark burst at the merge point, no lift or slam.
E14.merge = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CREAM, TEAL, DEEP),
			burst = 2,
			lifetime = 0.5,
			size = { { 0, 1.5 }, { 0.4, 4.0 }, { 1, 2.0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(WHITE, TEAL, DEEP),
			burst = 14,
			lifetime = { 0.25, 0.5 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 16 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			spark = true,
			low = "halve",
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, TEAL),
			burst = 2,
			lifetime = 0.09,
			size = { { 0, 1.4 }, { 0.5, 3.4 }, { 1, 2.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "glow" }, { t = 40, layer = "sparks" }, { t = 60, layer = "flash" } },
}

return E14
