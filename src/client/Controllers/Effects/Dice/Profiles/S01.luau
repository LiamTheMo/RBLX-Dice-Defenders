--!strict
-- S01 Wyvern (Secret), emitter-only (R-044, A6_pro_vfx.md). Sheet S01-wyvern.png, study S01/study.md section 6.
-- NO mesh layers at all (the neon core in `travel` is only the framework's last-resort fallback, not authored here).
-- Dominant shape: a forward-pointed flame streak (projectile), a radial burst of uneven flame spikes (hit / pierce
-- hits), a round burst + shock ring (Wyrmfire trigger); secondary (embers, smoke, glow) < 40%. No dragon emblem and
-- no symbols: the sheet's emblem disc is a plain round flash (moderation: nothing letter-like, no new symbol).
-- Hues: flame red #D8190F, gold #FDC51A, cream #FFE7A0 (printed, R-017) + flame orange #FF6F00 (INFERRED, flame only)
-- + dark red end. Colour over life: cream -> gold/orange -> red -> dark red (hot to cool, hue shifted).
-- Phases (ms): launch charge 0-120 (inward gold motes + red rim), muzzle flash at 100; travel = FLIGHT_S 300 (server
-- Flight stamp wins); impact flash 0-90 (brightest), spikes + glow to 300, gone by 300; pierce hit k at +80*k, same
-- burst at 0.9 scale; Wyrmfire pre 0-300 gather, proc 0-400 (+ burn label at 120); lane burn = server duration (hold,
-- caller cancels), burn end 0-300; merge (PROPOSED on the sheet, timing inferred) 0-700.
-- Projectile growth stages (sheet: dart, medium, long flame; thresholds UNSPECIFIED): chosen by flight progress, not
-- distance, so every shot grows the same way whatever the range: dart 0-40 %, medium 30-75 %, long flame 60-100 %
-- of the flight (overlapping, so no pop). FLIGHT_S = 0.30 s is the chosen default when the record has no Flight.
-- Merge rays: 9 emitter particles with random angle and speed: uneven by construction, never 12 equal spokes.
-- Tiers: T1 proc / merge, T2 (Low) halves sparks, skips gather, smoke, glow and highlight; reduced motion drops `spark`
-- layers and keeps flashes >= 0.4 transparency. Needs Studio for the look (see the spec header).
-- Caller contract (server wins; everything here is cosmetic):
--  * shot: Dice.Play("S01","launch"), then Loop.runTravel(S01.travelFor(record.Flight), {from,to,flight,...}, host);
--    impact at the target; for k = 1..S01.pierceCount(server pierce) play "pierce" after S01.pierceDelayMs(k) at the
--    k-th enemy behind (positions from the ordinary damage events).
--  * Wyrmfire: needs the additive record field Wf (fw_requests.md S01). On Wf: "pre" at Wf.T - 300 ms, "proc" with
--    ctx.pct = Wf.Pct, then S01.lanePhase(Wf.Dur) once per segment cf (S01.laneSegments(length, lowTier)) and cancel at
--    Wf.T + Wf.Dur, playing "burnEnd" per segment at the same moment. A late record catches up via ctx.ageMs.
--  * merge: Dice.Play("S01","merge",{cf = die}) on the pip increase.

local CREAM = Color3.fromHex("FFE7A0")
local GOLD = Color3.fromHex("FDC51A")
local ORANGE = Color3.fromHex("FF6F00") -- inferred: the sheet prints no flame swatch
local RED = Color3.fromHex("D8190F")
local DARK = Color3.fromHex("5E0A06") -- dark red end of the hue shift

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local S01 = {}

S01.id = "S01"
S01.name = "Wyvern"
S01.FLIGHT_S = 0.30 -- chosen default flight (study: ~300 ms); the server Flight stamp wins
S01.PIERCE_STEP_MS = 80
S01.MAX_PIERCE = 5 -- Config\DiceClasses: 3, 4 at class 13, 5 at class 15
S01.SEGMENT_STUDS = 8
S01.MAX_SEGMENTS = 5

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

-- Projectile for a given flight time in seconds: three overlapping growth stages + ember tail + heat glow, all
-- riding the pooled carrier (no neon core). Windows are fractions of the flight.
function S01.travelFor(seconds: number?)
	local f = math.max(seconds or S01.FLIGHT_S, 0.05)
	return {
		speed = 110, -- fallback only; the server Flight stamp wins
		emitters = {
			{ -- stage 1: small dart (cream -> gold)
				kind = "emitter",
				texture = "flare",
				color = fade(CREAM, GOLD, ORANGE),
				rate = 60,
				window = { 0, 0.4 * f },
				lifetime = 0.1,
				size = { { 0, 0.8 }, { 1, 0.4 } },
				transparency = { { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } },
				lightEmission = 0.9,
				lockedToPart = true, -- the carrier is CFrame-driven (zero velocity): no velocity-based orientation here
			},
			{ -- stage 2: medium flame body (gold -> orange -> red)
				kind = "emitter",
				texture = "fire",
				color = fade(GOLD, ORANGE, RED),
				rate = 50,
				window = { 0.3 * f, 0.75 * f },
				lifetime = 0.18,
				size = { { 0, 1.1 }, { 0.5, 1.5 }, { 1, 0 } },
				transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
				rotation = { 0, 360 },
				lightEmission = 0.7,
				lockedToPart = true,
			},
			{ -- stage 3: long flame, orange tip (about 3.2 long at squash -0.9)
				kind = "emitter",
				texture = "flare",
				color = fade(CREAM, ORANGE, RED),
				rate = 50,
				window = { 0.6 * f, f },
				lifetime = 0.14,
				size = { { 0, 2.4 }, { 0.5, 2.8 }, { 1, 0 } },
				transparency = { { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } },
				lightEmission = 0.9,
				lockedToPart = true, -- the carrier is CFrame-driven (zero velocity): no velocity-based orientation here
			},
			{ -- embers (world space tail), whole flight
				kind = "emitter",
				texture = "fireSparks",
				color = { { 0, GOLD }, { 0.4, ORANGE }, { 1, DARK } },
				rate = 40,
				window = { 0, f },
				lifetime = { 0.3, 0.5 },
				size = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 0 } },
				transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
				speed = { 1, 3 },
				spread = 30,
				accel = Vector3.new(0, 2, 0),
				spark = true,
				low = "halve",
			},
			{ -- heat glow: red, soft, a darker base under the bright flame
				kind = "emitter",
				texture = "implosion",
				color = fade(RED, RED, DARK),
				rate = 16,
				window = { 0, f },
				lifetime = 0.2,
				size = { { 0, 1.8 }, { 0.5, 2.2 }, { 1, 0 } },
				transparency = { { 0, 0.55 }, { 0.6, 0.7 }, { 1, 1 } },
				lightEmission = 0.4,
				lockedToPart = true,
				low = "skip",
			},
		},
		core = { color = ORANGE, size = 0.6 }, -- fallback only
	}
end

S01.travel = S01.travelFor(S01.FLIGHT_S)

-- Charge (120 ms ease-in): gold motes gather on the die with a red rim, muzzle flash at the end.
S01.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(GOLD, ORANGE, RED),
			burst = 6,
			lifetime = 0.12,
			size = { { 0, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 8,
			spark = true,
			low = "skip",
		},
		rim = {
			kind = "emitter",
			texture = "implosion",
			color = fade(RED, GOLD, RED),
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 2.0 }, { 1, 4.5 } },
			transparency = { { 0, 0.7 }, { 0.6, 0.4 }, { 1, 1 } },
			lightEmission = 0.5,
			low = "skip",
		},
		muzzle = {
			kind = "emitter",
			texture = "flare",
			color = fade(CREAM, GOLD, ORANGE),
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 0.4 }, { 0.4, 1.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 0, layer = "rim" }, { t = 100, layer = "muzzle" } },
}

-- One flame hit: flash (frame one, brightest), glow core, ~10 uneven radiating spikes, embers, smoke.
-- scale 1 = target (r 2.0), 0.9 = pierce hit (r 1.8); `full` adds the smoke and the enemy highlight.
local function hitPhase(scale: number, spikes: number, full: boolean)
	return {
		layers = {
			flash = {
				kind = "emitter",
				texture = "implosion",
				color = fade(CREAM, GOLD, ORANGE),
				burst = 1,
				lifetime = 0.09,
				size = { { 0, 0.6 * scale }, { 0.5, 1.8 * scale }, { 1, 0 } },
				transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
				flash = true,
			},
			glow = {
				kind = "emitter",
				texture = "implosion",
				color = fade(ORANGE, RED, DARK),
				burst = 1,
				lifetime = 0.3,
				size = { { 0, 1.0 * scale }, { 0.3, 3.0 * scale }, { 1, 0 } },
				transparency = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
				lightEmission = 0.5,
				low = "skip",
			},
			spikes = {
				kind = "emitter",
				texture = "flare",
				color = fade(CREAM, ORANGE, RED),
				burst = spikes,
				lifetime = { 0.2, 0.3 },
				size = { { 0, 0.9 * scale }, { 1, 0 } },
				transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
				speed = { 12 * scale, 22 * scale },
				drag = 6,
				spread = 180,
				squash = -0.9,
				orientation = "VelocityParallel",
				shape = "Disc",
				shapeStyle = "Surface",
				shapeInOut = "Outward",
				spark = true,
				low = "halve",
			},
			embers = {
				kind = "emitter",
				texture = "fireSparks",
				color = { { 0, GOLD }, { 0.4, ORANGE }, { 1, DARK } },
				burst = 5,
				lifetime = { 0.2, 0.3 },
				size = { { 0, 0.3 * scale }, { 1, 0 } },
				transparency = { { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } },
				speed = { 3, 8 },
				spread = 180,
				drag = 3,
				spark = true,
				low = "halve",
			},
			smoke = {
				kind = "emitter",
				texture = "darkSmoke",
				color = fade(RED, DARK, DARK),
				burst = 2,
				lifetime = 0.3,
				size = { { 0, 0.8 * scale }, { 0.5, 1.6 * scale }, { 1, 0 } },
				transparency = { { 0, 0.6 }, { 0.4, 0.65 }, { 1, 1 } },
				lightEmission = 0,
				rotation = { 0, 360 },
				low = "skip",
			},
			hit = {
				kind = "highlight",
				dur = 90,
				color = ORANGE,
				fill = { { 0, 0.5 }, { 90, 1 } },
				outline = { { 0, 0.4 }, { 90, 1 } },
				low = "skip",
			},
		},
		timeline = if full
			then {
				{ t = 0, layer = "flash" },
				{ t = 0, layer = "spikes" },
				{ t = 0, layer = "hit" },
				{ t = 30, layer = "glow" },
				{ t = 40, layer = "smoke" },
				{ t = 60, layer = "embers" },
			}
			else {
				{ t = 0, layer = "flash" },
				{ t = 0, layer = "spikes" },
				{ t = 30, layer = "glow" },
				{ t = 60, layer = "embers" },
			},
	}
end

S01.impact = hitPhase(1, 10, true)
S01.pierce = hitPhase(0.9, 8, false) -- played per enemy behind, after S01.pierceDelayMs(k)

-- Wyrmfire anticipation (caller plays it 300 ms before the server tick): inward motes on the die.
S01.pre = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(GOLD, ORANGE, RED),
			burst = 10,
			lifetime = 0.3,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			shape = "Sphere",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 7,
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "gather" } },
}

-- Wyrmfire trigger (server tick, 400 ms): round red-orange burst + uneven starburst + shock ring + burn label.
S01.proc = {
	layers = {
		disc = { -- the sheet's round emblem disc, as a plain flash (no emblem)
			kind = "emitter",
			texture = "implosion",
			color = fade(CREAM, GOLD, RED),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1.0 }, { 0.25, 5.0 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.3, 0.2 }, { 1, 1 } },
			flash = true,
		},
		star = {
			kind = "emitter",
			texture = "flare",
			color = fade(CREAM, ORANGE, RED),
			burst = 9,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 12, 24 },
			drag = 5,
			spread = 180,
			squash = -0.9,
			orientation = "VelocityParallel",
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			spark = true,
			low = "halve",
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(GOLD, ORANGE, RED),
			burst = 2,
			lifetime = 0.4,
			size = { { 0, 0.5 }, { 0.6, 5.5 }, { 1, 6.0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		embers = {
			kind = "emitter",
			texture = "fireSparks",
			color = { { 0, GOLD }, { 0.4, ORANGE }, { 1, DARK } },
			burst = 8,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } },
			speed = { 3, 9 },
			spread = 180,
			accel = Vector3.new(0, 3, 0),
			spark = true,
			low = "halve",
		},
		label = {
			kind = "text",
			dur = 600,
			color = ORANGE,
			format = function(ctx: any): string?
				return S01.burnText(ctx.pct)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "disc" },
		{ t = 0, layer = "star" },
		{ t = 40, layer = "ring" },
		{ t = 80, layer = "embers" },
		{ t = 120, layer = "label" },
	},
}

-- Lane burn, ONE segment (play once per S01.laneSegments cf): hold layers up to the server duration; the caller
-- cancels at Wf.T + Wf.Dur. Rate flickers like a flame carpet; sized for a ground-hugging 0.6 stud row.
function S01.lanePhase(seconds: number?)
	local dur = math.clamp(seconds or 6, 0.5, 10)
	return {
		layers = {
			flame = {
				kind = "emitter",
				texture = "fire",
				color = fade(GOLD, ORANGE, RED),
				rate = 30,
				window = { 0, dur },
				hold = true,
				tween = { Rate = { { 0, 26 }, { 0.5, 34 }, { 1, 24 }, { 1.5, 34 }, { 2, 26 } } },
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
			core = {
				kind = "emitter",
				texture = "implosion",
				color = fade(CREAM, GOLD, ORANGE),
				rate = 12,
				window = { 0, dur },
				hold = true,
				lifetime = 0.3,
				size = { { 0, 0.8 }, { 1, 0 } },
				transparency = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
				speed = { 0.5, 1.5 },
				spread = 8,
				lockedToPart = true,
				low = "skip",
			},
			embers = {
				kind = "emitter",
				texture = "fireSparks",
				color = { { 0, GOLD }, { 0.4, ORANGE }, { 1, DARK } },
				rate = 8,
				window = { 0, dur },
				hold = true,
				lifetime = 0.8,
				size = { { 0, 0.25 }, { 0.5, 0.35 }, { 1, 0 } },
				transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
				speed = { 1, 3 },
				spread = 40,
				accel = Vector3.new(0, 3, 0),
				lockedToPart = true,
				spark = true,
				low = "skip",
			},
			base = { -- dark red under the bright flame so it reads on a light lane
				kind = "emitter",
				texture = "darkSmoke",
				color = fade(RED, DARK, DARK),
				rate = 4,
				window = { 0, dur },
				hold = true,
				lifetime = 0.6,
				size = { { 0, 1.0 }, { 0.5, 1.8 }, { 1, 0 } },
				transparency = { { 0, 0.6 }, { 0.4, 0.65 }, { 1, 1 } },
				lightEmission = 0,
				rotation = { 0, 360 },
				speed = { 0.5, 1 },
				lockedToPart = true,
				low = "skip",
			},
		},
		timeline = {
			{ t = 0, layer = "base" },
			{ t = 0, layer = "flame" },
			{ t = 0, layer = "core" },
			{ t = 0, layer = "embers" },
		},
	}
end

S01.status = S01.lanePhase(6) -- default for Dice.Play("S01","status"); live callers use lanePhase(Wf.Dur)

-- Burn end (300 ms ease-in), per segment: the last flames shrink, embers and a dark puff fade together.
S01.burnEnd = {
	layers = {
		flames = {
			kind = "emitter",
			texture = "fire",
			color = fade(ORANGE, RED, DARK),
			burst = 3,
			lifetime = 0.3,
			size = { { 0, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0.6,
			low = "halve",
		},
		embers = {
			kind = "emitter",
			texture = "fireSparks",
			color = { { 0, GOLD }, { 0.4, ORANGE }, { 1, DARK } },
			burst = 4,
			lifetime = 0.3,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 60,
			accel = Vector3.new(0, 2, 0),
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "flames" }, { t = 0, layer = "embers" } },
}

-- Merge (PROPOSED on the sheet, timing inferred, 700 ms): round gold flash, shock ring, 9 uneven rays, embers.
S01.merge = {
	layers = {
		disc = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CREAM, GOLD, RED),
			burst = 1,
			lifetime = 0.5,
			size = { { 0, 1.0 }, { 0.25, 4.8 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.3, 0.2 }, { 1, 1 } },
			flash = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(GOLD, ORANGE, RED),
			burst = 2,
			lifetime = 0.6,
			size = { { 0, 0.5 }, { 0.6, 5.0 }, { 1, 5.5 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		rays = { -- random angle and speed: uneven, never 12 equal spokes
			kind = "emitter",
			texture = "flare",
			color = fade(CREAM, GOLD, RED),
			burst = 9,
			lifetime = { 0.3, 0.7 },
			size = { { 0, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 20 },
			drag = 4,
			spread = 180,
			squash = -0.9,
			orientation = "VelocityParallel",
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			spark = true,
			low = "halve",
		},
		embers = {
			kind = "emitter",
			texture = "fireSparks",
			color = { { 0, GOLD }, { 0.4, ORANGE }, { 1, DARK } },
			burst = 10,
			lifetime = { 0.5, 0.9 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } },
			speed = { 3, 9 },
			spread = 180,
			accel = Vector3.new(0, 3, 0),
			spark = true,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "disc" },
		{ t = 0, layer = "rays" },
		{ t = 50, layer = "ring" },
		{ t = 100, layer = "embers" },
	},
}

return S01
