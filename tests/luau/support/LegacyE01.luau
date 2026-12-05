--!strict
-- E01 Emberstorm, particle-emitter style (R-044, research A6). Source: _RD/dice/E01/study.md section 6, sheet E01-emberstorm.png.
-- Dominant shape: an orange fire burst (hit) and a dashed ground ring with outward streaks (detonation); secondary
-- (core star, embers, smoke) <= 40%. Hues: red-orange #FF4A00 / orange #FF8A00 / yellow #FFD33A + near-white core
-- (3 hues + neutral). Colour over life: white-yellow -> orange -> dark red (hue shift), embers last.
-- NO projectile trail (sheet: "no trail object"): the tail is a world-space ember emitter, no `trail` field.
-- Swirl: the only spiral cue is `launch.swirl`, exactly 5 puffs that all curl the same way (rotSpeed one sign); never a
-- 4-fold or square-bent arrangement (moderation preflight, study section 8).
-- Mesh layers: NONE (travel core is the neon-orb fallback only when no emitter could play). Highlight flashes the enemy.
-- Phases: launch (anticipation 0-100 ms, flare+swirl), travel (core + swirl + glow + ember tail), impact (0 hit star,
-- +100 puff, +300 gone), proc = DETONATION (server timer, every 6 s), status = BURN flame (3 s, hold layers).
-- No merge cue: the sheet and study list none (R-025 spirit: the sheet wins).
-- Tiers: T1 impact/proc; T2 (Low) halves sparks, skips gather/smoke/glow/highlight; reduced motion drops `spark` layers
-- and keeps flashes >= 0.4 transparency. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract (needs additive server signals, see fw_requests.md E01):
--  * burning: the enemy snapshot flag. Rising edge: Dice.Play("E01","status",{cf=enemyPos, enemy=part}) and keep the
--    handle; falling edge (server burn expiry / death; a refresh replays): cancel it. Hold layers stop by 10 s anyway.
--  * detonation: additive event {t = server timestamp, radius}. Play E01.detonationPhase(radius) via Loop.run with
--    ctx.cf = source ground point, ctx.dieSize = 4 (world-space radius, so no die scaling) and ctx.ageMs = now - t
--    (a late event catches up, never replays from zero). Dice.Play("E01","proc") is the same at radius 10.
--    Cap pooled rings 3/s (Low 2/s); then, for each spread target within radius, play the status phase.
-- Nothing here changes damage or timing: all of it is cosmetic and keyed on server values.

local RED = Color3.fromHex("FF4A00")
local MID = Color3.fromHex("FF8A00")
local CORE = Color3.fromHex("FFD33A")
local HOT = Color3.fromHex("FFF7A3")
local DARK = Color3.fromHex("8A1F00") -- dark red end of the hue shift

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local E01 = {}

E01.id = "E01"
E01.name = "Emberstorm"
E01.detonationRadius = 10 -- Config\Dice E01 detonate radius; the live value comes from the event

-- Projectile: ember core + swirl band + soft glow (sheet layers A, B, C). Flight is the window of every rate layer.
E01.travel = {
	speed = 90, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- A ember core: small bright yellow-white orb
			kind = "emitter",
			texture = "implosion",
			color = fade(HOT, CORE, MID),
			rate = 24,
			lifetime = 0.12,
			size = { { 0, 1.1 }, { 1, 0.2 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- B flame swirl: turning fire cloud around the core (one curl direction)
			kind = "emitter",
			texture = "fire",
			color = fade(CORE, MID, RED),
			rate = 28,
			lifetime = 0.22,
			size = { { 0, 1.5 }, { 0.5, 1.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.35 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { 160, 240 },
			lightEmission = 0.7,
			lockedToPart = true,
		},
		{ -- C glow: soft additive halo
			kind = "emitter",
			texture = "implosion",
			color = fade(MID, MID, RED),
			rate = 18,
			lifetime = 0.25,
			size = { { 0, 2.2 }, { 1, 0.6 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- tapering orange tail: embers left in the world (not a Trail object)
			kind = "emitter",
			texture = "fireSparks",
			color = fade(CORE, MID, DARK),
			rate = 40,
			lifetime = 0.2,
			size = { { 0, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 30,
			lightEmission = 0.8,
			spark = true,
			low = "halve",
		},
	},
	core = { color = CORE, size = 0.6 }, -- fallback only
}

-- Launch: anticipation 0-100 ms (inward gather), flare + 5-puff swirl at the die.
E01.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(HOT, CORE, MID),
			burst = 6,
			lifetime = 0.1,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			speed = { 4, 8 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			spark = true,
			low = "skip",
		},
		flare = {
			kind = "emitter",
			texture = "implosion",
			color = fade(HOT, CORE, MID),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.4 }, { 1, 0.8 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
		swirl = { -- exactly 5 puffs, all curling the same way (never a symmetric 4-hook)
			kind = "emitter",
			texture = "fire",
			color = fade(CORE, MID, RED),
			burst = 5,
			lifetime = 0.2,
			size = { { 0, 0.6 }, { 0.5, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { 200, 260 },
			speed = { 3, 5 },
			spread = 180,
			lightEmission = 0.7,
			low = "halve",
		},
		muzzle = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(HOT, MID, DARK),
			burst = 5,
			lifetime = { 0.1, 0.2 },
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 12, 20 },
			spread = 20,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 70, layer = "flare" },
		{ t = 70, layer = "swirl" },
		{ t = 90, layer = "muzzle" },
	},
}

-- Hit: 0 ms yellow-white spiked star, +100 ms big soft fire puff, +300 ms gone (faint embers). Brightest = star.
E01.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = MID,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		star = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(HOT, HOT, CORE),
			burst = 2,
			lifetime = 0.07,
			size = { { 0, 1.2 }, { 0.5, 3.0 }, { 1, 2.2 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		spikes = { -- irregular spiked burst with an orange rim
			kind = "emitter",
			texture = "sparkles",
			color = fade(HOT, MID, RED),
			burst = 12,
			lifetime = { 0.12, 0.25 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 14, 26 },
			spread = 180,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		puff = { -- expand/fade: fire cloud grows 100 -> 300 ms
			kind = "emitter",
			texture = "core",
			color = fade(CORE, MID, DARK),
			burst = 2,
			lifetime = 0.3,
			size = { { 0, 1.2 }, { 0.4, 3.6 }, { 1, 4.4 } },
			transparency = { { 0, 0.35 }, { 0.4, 0.45 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -40, 40 },
			lightEmission = 0.6,
			flash = true,
		},
		smoke = { -- dark layer under the glow so the burst reads on bright ground (A6 section 4)
			kind = "emitter",
			texture = "darkSmoke",
			color = Color3.fromHex("3A1608"),
			burst = 2,
			lifetime = 0.45,
			size = { { 0, 1.0 }, { 0.5, 2.6 }, { 1, 3.2 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
		embers = { -- follow-through: faint embers drift off
			kind = "emitter",
			texture = "fireSparks",
			color = fade(CORE, MID, DARK),
			burst = 6,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 3, 7 },
			spread = 180,
			accel = Vector3.new(0, 4, 0),
			spark = true,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "star" },
		{ t = 0, layer = "spikes" },
		{ t = 30, layer = "puff" },
		{ t = 40, layer = "smoke" },
		{ t = 100, layer = "embers" },
	},
}

-- Detonation (server timer, radius from the event): flame above the source, then star + dashed ground ring + outward
-- streaks, ~0.55 s. diameter = 2 x radius at k = 1 (a 10 stud ring is the one place a particle exceeds 8 studs: it is
-- the danger area, the sheet shows it, and A6 says size effects to the real area). Streaks stand in for the sheet's two
-- arrows (a single cf cannot aim two); they fan outward in the ring plane.
function E01.detonationPhase(radius: number)
	local r = math.max(radius, 1)
	local diameter = 2 * r
	return {
		layers = {
			flame = {
				kind = "emitter",
				texture = "fire",
				color = fade(CORE, MID, RED),
				burst = 3,
				lifetime = 0.4,
				size = { { 0, 1.0 }, { 0.4, 2.2 }, { 1, 0 } },
				transparency = { { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
				rotation = { 0, 360 },
				speed = { 2, 4 },
				spread = 20,
				lightEmission = 0.7,
				low = "halve",
			},
			star = {
				kind = "emitter",
				texture = "sparkles",
				color = fade(HOT, CORE, MID),
				burst = 2,
				lifetime = 0.08,
				size = { { 0, 1.8 }, { 0.5, 4.0 }, { 1, 3.0 } },
				transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
				rotation = { 0, 360 },
				flash = true,
			},
			ring = { -- dashed orange ring on the ground: vortex dots, expands to the radius then fades
				kind = "emitter",
				texture = "vortex",
				color = fade(CORE, MID, RED),
				burst = 2,
				lifetime = 0.55,
				size = { { 0, 0.5 }, { 0.45, diameter }, { 1, diameter } },
				transparency = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
				rotation = { 0, 360 },
				rotSpeed = 30,
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				flash = true,
			},
			streaks = { -- outward arrows
				kind = "emitter",
				texture = "sparkles",
				color = fade(HOT, MID, RED),
				burst = 10,
				lifetime = { 0.25, 0.4 },
				size = { { 0, 0.7 }, { 1, 0 } },
				transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
				speed = { r * 2, r * 3 },
				drag = 3,
				squash = -0.8,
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
				color = fade(CORE, MID, DARK),
				burst = 8,
				lifetime = { 0.35, 0.55 },
				size = { { 0, 0.4 }, { 1, 0 } },
				transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
				speed = { 3, 8 },
				spread = 180,
				accel = Vector3.new(0, 4, 0),
				spark = true,
				low = "halve",
			},
		},
		timeline = {
			{ t = 0, layer = "flame" },
			{ t = 60, layer = "star" },
			{ t = 60, layer = "ring" },
			{ t = 70, layer = "streaks" },
			{ t = 130, layer = "embers" },
		},
	}
end

E01.proc = E01.detonationPhase(E01.detonationRadius)

-- Burn (server 3 s, 375 DPS): flame above the enemy, hold layers; the caller cancels when `burning` clears. Authored
-- ~0.7 of a Grunt's height; the rate wobbles for the 1.5 s tick read. lockedToPart so it rides an anchored enemy.
E01.status = {
	layers = {
		flame = {
			kind = "emitter",
			texture = "fire",
			color = fade(CORE, MID, RED),
			rate = 14,
			window = { 0, 3 },
			hold = true,
			tween = { Rate = { { 0, 14 }, { 0.5, 20 }, { 1, 12 }, { 1.5, 22 }, { 2, 12 }, { 2.5, 20 }, { 3, 12 } } },
			lifetime = 0.5,
			size = { { 0, 1.3 }, { 0.5, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0.25 }, { 0.6, 0.4 }, { 1, 1 } },
			rotation = { 0, 360 },
			speed = { 1.5, 3 },
			spread = 12,
			lightEmission = 0.7,
			lockedToPart = true,
			low = "halve",
		},
		core = { -- yellow core tongue under the orange body
			kind = "emitter",
			texture = "implosion",
			color = fade(HOT, CORE, MID),
			rate = 8,
			window = { 0, 3 },
			hold = true,
			lifetime = 0.35,
			size = { { 0, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 1, 2 },
			spread = 8,
			lockedToPart = true,
			low = "skip",
		},
		embers = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(CORE, MID, DARK),
			rate = 4,
			window = { 0, 3 },
			hold = true,
			lifetime = 0.6,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 40,
			accel = Vector3.new(0, 3, 0),
			lockedToPart = true,
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "flame" }, { t = 0, layer = "core" }, { t = 0, layer = "embers" } },
}

return E01
