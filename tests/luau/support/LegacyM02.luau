--!strict
-- M02 Eclipse, particle-emitter style (R-044, research A6). Source: _RD/dice/M02/study.md section 6, sheet M02-eclipse.png.
-- EMITTER ONLY: no neon mesh layer anywhere (travel has no `core`, no Fx_* mesh, no status mesh).
-- MODERATION R-005: the corona and the merge flash are SMOOTH RINGS and SOFT BLOOM. No spokes, no star meshes, no black
-- sun (the lane dim is a soft cloud, never a hard disc), and the sheet's merge-flash ray streaks are NOT copied. For that
-- reason no `sparkles` (8-point star), `flare` (rays) or `star` texture is used anywhere in this profile. Flame tongues
-- are irregular: `fire` cloud particles with ranged lifetime/speed/rotation, unequal by construction.
-- Dominant shape: the gold ring (corona rim); secondary (halo, dim cloud, embers) <= 40%. Hues: gold #F5C542 / #FCD446 /
-- #FFE56A + orange #FF9F1C + near-black navy #0B0B1E neutral (the buff marker adds its own red, a separate effect).
-- Colour over life: pale gold -> gold -> orange/dark. Sizes authored for a 4-stud die (k = dieSize / 4).
-- Phases (all server-keyed, cosmetic only, never change damage):
--   travel   projectile: near-black navy disc + thin gold rim ring + soft glow + gold-to-orange ember comet (4 emitters).
--   launch   anticipation 0-80 ms inward gold motes, soft gold flare at the die.
--   impact   soft gold glow + round flash 1-2 frames, orange flame flecks, orange ground ring 3.4, gold highlight.
--   proc     the 15 s Eclipse cycle on the server markers: Ec0 (telegraph start), EcOn, EcOff. eclipsePhase(radius, windowS)
--            t = 0 at Ec0: telegraph 400 ms (dim cloud ramps in, corona ring expands from the die to the radius),
--            active windowS (5 s): held rim + halo, pulse each second, rising embers; fade 500 ms. 400+5000+500+9100 = 15 s.
--   pre      the 2 celestial rings orbiting the die (held until the caller cancels; sold/merged/removed).
--   status   enemy marker on each shot that carries the server Ecl flag: red glow + label "+N%" from ctx.bonus (server
--            bonus for the class, bossBonus for Brute/Boss, never the sheet's +50% / +25%). statusFor(boss) dims it for bosses.
--   merge    eclipse flash on a pip increase: soft golden bloom + smooth ring + embers, no rays.
-- Tiers: T1 proc/merge, T2 impact (Low halves sparks, skips halo/dim/gather); reduced motion drops `spark` layers and keeps
-- flashes >= 0.4 transparent; caller passes radius 6 and a 150 ms-style fast fade (windowS unchanged) when reduced.
-- The eclipse timer arc (grey track, gold fill, fills in cooldown) stays in the existing UI: a shrinking arc is not an
-- emitter shape (fw_requests M02). Needs Studio for the look; see tests/luau/dice_profile_M02.spec.luau for what is covered.

local WHITE = Color3.fromHex("FFF3C4") -- warm near-white core (sheet ECL_WHITE)
local PALE = Color3.fromHex("FFE56A")
local YELLOW = Color3.fromHex("FCD446")
local GOLD = Color3.fromHex("F5C542")
local ORANGE = Color3.fromHex("FF9F1C")
local EMBER = Color3.fromHex("C2570A") -- orange darkened ~40%, shifted toward red (end of life)
local NAVY = Color3.fromHex("0B0B1E") -- projectile disc and the dim cloud
local BROWN = Color3.fromHex("5A3A08") -- gold darkened under bright ground
local RED = Color3.fromHex("E86A66") -- sheet buff glow
local RED_DEEP = Color3.fromHex("8E2630")
local BOSS_RED = Color3.fromHex("9F3A48") -- sheet boss glow, dimmer

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local M02 = {}

M02.id = "M02"
M02.name = "Eclipse"
-- Server cycle (Config\Dice M02.eclipse + MythicSecret TELEGRAPH/fade); the live window comes from the markers.
M02.telegraphMs = 400
M02.windowMs = 5000
M02.fadeMs = 500
M02.cooldownMs = 9100
M02.radius = 9 -- corona radius (studs); reduced motion 6
M02.reducedRadius = 6

-- Popup label from the server bonus fraction (class ramp; boss uses bossBonus). nil when the server sent no number.
function M02.bonusText(bonus: number?): string?
	if type(bonus) ~= "number" or bonus <= 0 then
		return nil
	end
	return ("+%d%%"):format(math.floor(bonus * 100 + 0.5))
end

-- Projectile: dark disc + thin gold rim + soft glow + comet. Flight is the window of every rate layer; the server Flight
-- stamp wins. Neon `core` is only the engine fallback the framework requires when emitters cannot play; none is declared.
M02.travel = {
	speed = 70, -- fallback only
	emitters = {
		{ -- near-black navy disc (normal blend, so it reads as dark on any ground)
			kind = "emitter",
			texture = "dot",
			color = NAVY,
			rate = 24,
			lifetime = 0.1,
			size = { { 0, 0.9 }, { 1, 0.8 } },
			transparency = { { 0, 0.05 }, { 0.8, 0.1 }, { 1, 1 } },
			lightEmission = 0,
			lockedToPart = true,
		},
		{ -- thin gold rim ring around the disc (outline texture)
			kind = "emitter",
			texture = "vortex",
			color = fade(YELLOW, GOLD, ORANGE),
			rate = 20,
			lifetime = 0.12,
			size = { { 0, 1.35 }, { 1, 1.25 } },
			transparency = { { 0, 0.05 }, { 0.8, 0.2 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 1,
			lockedToPart = true,
		},
		{ -- soft gold glow behind the disc
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GOLD, ORANGE),
			rate = 14,
			lifetime = 0.25,
			size = { { 0, 2.0 }, { 1, 0.7 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- comet: ember flecks stretched along the path, left in the world (no Trail object)
			kind = "emitter",
			texture = "fireSparks",
			color = fade(YELLOW, ORANGE, EMBER),
			rate = 45,
			lifetime = { 0.25, 0.4 },
			size = { { 0, 0.6 }, { 0.5, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 8,
			squash = -0.9,
			orientation = "VelocityParallel",
			lightEmission = 0.9,
			spark = true,
			low = "halve",
		},
	},
}

-- Launch: anticipation 0-80 ms (inward gold motes), soft gold flare at the die.
M02.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, GOLD, ORANGE),
			burst = 6,
			lifetime = 0.08,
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
			color = fade(WHITE, GOLD, ORANGE),
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 0.5 }, { 0.4, 1.8 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 60, layer = "flare" },
	},
}

-- Hit: 0 ms round flash (brightest, 1-2 frames) + gold highlight; +20 ms soft gold glow 2.2 and flecks; +40 ms orange
-- ground ring 3.4 (300 ms); soft glow gone by +300 ms. Round shapes only, no star.
M02.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = GOLD,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		core = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, PALE, GOLD),
			burst = 1,
			lifetime = 0.06,
			size = { { 0, 1.2 }, { 0.5, 2.4 }, { 1, 1.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GOLD, ORANGE),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.2 }, { 0.4, 2.2 }, { 1, 2.6 } },
			transparency = { { 0, 0.3 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
		},
		ring = { -- orange ground ring (faint texture: stacked x2)
			kind = "emitter",
			texture = "shockwave",
			color = fade(YELLOW, ORANGE, EMBER),
			burst = 2,
			lifetime = 0.3,
			size = { { 0, 0.4 }, { 0.5, 3.0 }, { 1, 3.4 } },
			transparency = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
		},
		flecks = { -- 8 orange flame flecks
			kind = "emitter",
			texture = "fireSparks",
			color = fade(YELLOW, ORANGE, EMBER),
			burst = 8,
			lifetime = { 0.2, 0.4 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 10, 20 },
			spread = 180,
			drag = 5,
			squash = -0.6,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		smoke = { -- dark layer under the glow so the hit reads on bright ground (A6 section 4)
			kind = "emitter",
			texture = "darkSmoke",
			color = BROWN,
			burst = 2,
			lifetime = 0.4,
			size = { { 0, 0.9 }, { 0.5, 2.0 }, { 1, 2.5 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 20, layer = "glow" },
		{ t = 20, layer = "flecks" },
		{ t = 40, layer = "ring" },
		{ t = 50, layer = "smoke" },
	},
}

-- The Eclipse cycle on the server markers. radius = corona radius in studs (server/config 9, reduced motion 6);
-- windowS = server window seconds (5). ctx.cf = the die's ground point with world up (rings lie flat), dieSize 4 gives
-- k = 1 so sizes are world studs; this is the one place a particle exceeds 8 studs because it IS the area (A6 section 3).
-- Timeline t = 0 at Ec0. Late event: pass ctx.ageMs = now - Ec0 and the cycle catches up, never replays from zero.
function M02.eclipsePhase(radius: number, windowS: number)
	local r = math.max(radius, 1)
	local d = 2 * r
	local on = M02.telegraphMs / 1000 -- window start (s)
	local off = on + math.max(windowS, 0.5) -- window end (s)
	local fadeS = M02.fadeMs / 1000
	return {
		layers = {
			dim = { -- soft navy cloud (NOT a disc): ramps in over the telegraph, ends with the fade
				kind = "emitter",
				texture = "darkSmoke",
				color = NAVY,
				rate = 3,
				window = { 0, off + fadeS - 0.9 },
				lifetime = 0.9,
				size = { { 0, d * 0.8 }, { 1, d * 0.95 } },
				transparency = { { 0, 1 }, { 0.2, 0.78 }, { 0.75, 0.78 }, { 1, 1 } },
				rotation = { 0, 360 },
				rotSpeed = { -6, 6 },
				lightEmission = 0,
				low = "skip",
			},
			expand = { -- telegraph ring leaves the die across the lane (anticipation, 400 ms)
				kind = "emitter",
				texture = "shockwave",
				color = fade(PALE, GOLD, ORANGE),
				burst = 2,
				lifetime = on,
				size = { { 0, 0.5 }, { 0.4, d * 0.75 }, { 1, d } },
				transparency = { { 0, 0.25 }, { 0.6, 0.4 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 1,
				flash = true,
			},
			rim = { -- corona rim: thin bright smooth ring held for the window
				kind = "emitter",
				texture = "shockwave",
				color = fade(YELLOW, GOLD, ORANGE),
				rate = 3,
				window = { on, off - 0.3 },
				lifetime = 0.8,
				size = { { 0, d }, { 1, d } },
				transparency = { { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.45 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 1,
				flash = true,
			},
			halo = { -- corona halo: wider soft ring, orange, behind the rim
				kind = "emitter",
				texture = "shockwave",
				color = fade(GOLD, ORANGE, EMBER),
				rate = 2,
				window = { on, off - 0.3 },
				lifetime = 0.8,
				size = { { 0, d * 1.12 }, { 1, d * 1.18 } },
				transparency = { { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.65 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 0.6,
				flash = true,
				low = "skip",
			},
			pulse = { -- 1 s pulse: ring swells +0.6 studs radius in 300 ms (server pulses 1.4 .. 5.4 s from Ec0)
				kind = "emitter",
				texture = "shockwave",
				color = fade(WHITE, PALE, GOLD),
				rate = 1,
				window = { on, off + 0.05 },
				lifetime = 0.3,
				size = { { 0, d }, { 1, d + 1.2 } },
				transparency = { { 0, 0.2 }, { 0.5, 0.45 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 1,
				flash = true,
			},
			drift = { -- irregular soft flame tongues and embers rising (ranged life/speed, random rotation: unequal)
				kind = "emitter",
				texture = "fire",
				color = fade(YELLOW, ORANGE, EMBER),
				rate = 8,
				window = { on, off },
				lifetime = { 0.6, 1.0 },
				size = { { 0, 0.4 }, { 0.4, 1.1 }, { 1, 0 } },
				transparency = { { 0, 1 }, { 0.15, 0.3 }, { 0.7, 0.55 }, { 1, 1 } },
				speed = { 1, 5 },
				spread = 40,
				accel = Vector3.new(0, 2, 0),
				rotation = { 0, 360 },
				rotSpeed = { -40, 40 },
				lightEmission = 0.7,
				spark = true,
				low = "halve",
			},
		},
		timeline = {
			{ t = 0, layer = "dim" },
			{ t = 0, layer = "expand" },
			{ t = math.floor(on * 1000), layer = "rim" },
			{ t = math.floor(on * 1000), layer = "halo" },
			{ t = math.floor(on * 1000), layer = "pulse" },
			{ t = math.floor(on * 1000), layer = "drift" },
		},
	}
end

M02.proc = M02.eclipsePhase(M02.radius, M02.windowMs / 1000)

-- Celestial rings (die placed, continuous): two thin gold dotted rings orbiting the die, 6.0 / 5.2 studs across for a
-- 4-stud die, 0.25 rev/s (90 deg/s) in opposite turn directions. Held until the caller cancels (sold, merged, removed).
-- A small spread tilts each ring a few degrees off flat (the sheet tilts ~12 deg; a fixed tilt needs a framework option).
local function celestial(size: number, turn: number, tilt: number): { [string]: any }
	return {
		kind = "emitter",
		texture = "vortex",
		color = fade(YELLOW, GOLD, ORANGE),
		rate = 1.5,
		window = { 0, 1 },
		hold = true,
		lifetime = 1.6,
		size = { { 0, size }, { 1, size } },
		transparency = { { 0, 1 }, { 0.25, 0.45 }, { 0.75, 0.45 }, { 1, 1 } },
		rotation = { 0, 360 },
		rotSpeed = turn,
		speed = 0.01,
		spread = tilt,
		orientation = "VelocityPerpendicular",
		lightEmission = 1,
		lockedToPart = true,
		low = "halve",
	}
end

M02.pre = {
	layers = {
		ringA = celestial(6.0, 90, 3),
		ringB = celestial(5.2, -90, 5),
	},
	timeline = {
		{ t = 0, layer = "ringA" },
		{ t = 0, layer = "ringB" },
	},
}

-- Enemy marker on a shot with the server Ecl flag. boss = Brute/Boss (server uses bossBonus): dimmer red, fewer motes.
-- ctx.bonus = the server bonus fraction for that enemy kind; ctx.enemy = the part for the highlight.
function M02.statusFor(boss: boolean)
	local hue = if boss then BOSS_RED else RED
	return {
		layers = {
			flash = {
				kind = "highlight",
				color = hue,
				dur = 220,
				fill = { { 0, if boss then 0.6 else 0.45 }, { 220, 1 } },
				outline = { { 0, 0.4 }, { 220, 1 } },
				low = "skip",
			},
			glow = {
				kind = "emitter",
				texture = "implosion",
				color = fade(hue, hue, RED_DEEP),
				burst = 1,
				lifetime = 0.5,
				size = { { 0, 1.5 }, { 0.4, 3.0 }, { 1, 2.4 } },
				transparency = { { 0, if boss then 0.6 else 0.4 }, { 0.5, 0.7 }, { 1, 1 } },
				flash = true,
			},
			motes = { -- rising red motes: buff
				kind = "emitter",
				texture = "dot",
				color = fade(hue, hue, RED_DEEP),
				burst = if boss then 2 else 4,
				lifetime = { 0.4, 0.6 },
				size = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 0 } },
				transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
				speed = { 2, 4 },
				spread = 25,
				accel = Vector3.new(0, 3, 0),
				spark = true,
				low = "halve",
			},
			label = {
				kind = "text",
				dur = 600,
				color = hue,
				format = function(ctx: any): string?
					return M02.bonusText(ctx.bonus)
				end,
			},
		},
		timeline = {
			{ t = 0, layer = "flash" },
			{ t = 0, layer = "glow" },
			{ t = 40, layer = "motes" },
			{ t = 60, layer = "label" },
		},
	}
end

M02.status = M02.statusFor(false)
M02.statusBoss = M02.statusFor(true)

-- Merge (pip increase): eclipse flash = soft golden bloom 2 -> 8 studs behind the die, smooth ring 0.5 -> 7, 16 embers.
-- No rays and no star (R-005): the sheet's ray streaks are not copied. <= 1.8 s total, flash 1-3 frames at the core.
M02.merge = {
	layers = {
		core = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, PALE, GOLD),
			burst = 1,
			lifetime = 0.08,
			size = { { 0, 1.5 }, { 0.5, 3.2 }, { 1, 2.4 } },
			transparency = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
		bloom = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GOLD, ORANGE),
			burst = 2,
			lifetime = 0.5,
			size = { { 0, 2 }, { 0.35, 7 }, { 1, 8 } },
			transparency = { { 0, 0.35 }, { 0.35, 0.55 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(YELLOW, GOLD, ORANGE),
			burst = 2,
			lifetime = 0.5,
			size = { { 0, 0.5 }, { 0.5, 6.2 }, { 1, 7 } },
			transparency = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
		},
		embers = { -- 16 round embers drifting out and up (dots, never streaks or stars)
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, ORANGE, EMBER),
			burst = 16,
			lifetime = { 0.5, 0.9 },
			size = { { 0, 0.4 }, { 0.5, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			speed = { 5, 12 },
			spread = 180,
			drag = 3,
			accel = Vector3.new(0, 2, 0),
			spark = true,
			low = "halve",
		},
		smoke = {
			kind = "emitter",
			texture = "darkSmoke",
			color = BROWN,
			burst = 3,
			lifetime = 0.7,
			size = { { 0, 1.5 }, { 0.5, 3.5 }, { 1, 4.5 } },
			transparency = { { 0, 0.65 }, { 0.3, 0.75 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 30, layer = "bloom" },
		{ t = 60, layer = "ring" },
		{ t = 80, layer = "embers" },
		{ t = 100, layer = "smoke" },
	},
}

return M02
