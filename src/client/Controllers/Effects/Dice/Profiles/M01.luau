--!strict
-- M01 Astral, particle-emitter style (R-044, research A6). Source: _RD/dice/M01/study.md sections 6-7, sheet M01-astral.png.
-- Old Ring, RingRim, Constellation, RayCrown and the 7 orbit sparks are dropped (sheet wins, R-003). EMITTER-ONLY: no
-- mesh layers anywhere (the 4-point star is the built-in `star` sparkle texture, the soft streak/glow are emitters),
-- no baked star decal. Dominant shape: the 4-point star; glow/streak/motes are secondary (<= 40%).
-- Hues: pink-violet family (#F7B6FF / #C58CF0 / #8A3AE0 over #4B0082 smoke) + white neutral. Colour over life:
-- white -> #F7B6FF -> #C58CF0 -> #8A3AE0 (hue shift toward violet as it fades).
-- Phases: launch (gather + star flare at the die), travel (star + soft streak + glow), impact (crisp star at 0 ms,
-- larger star + soft glow to +100, ghost gone by +300 ms), crit (EXTRA phase, see contract).
-- Tiers: Low halves motes/rays and skips gather/smoke/highlight; reduced motion drops `spark` layers and keeps flashes
-- >= 0.4 transparent. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract (see fw_requests.md M01):
--  * every shot: Dice.Play("M01","launch"), travel, Dice.Play("M01","impact",{cf = enemy}).
--  * server F event with Critical = true: additionally Dice.Play("M01","crit",{cf = enemy, enemy = part, damage =
--    server Damage}). The label text is built from ctx.damage only; the sheet's "10x" is never typed here (a lone Astral
--    crit can exceed 10x with account crit bonus). Cosmetic only: damage and the crit roll stay server-side.

local WHITE = Color3.fromHex("FFFFFF")
local PINK = Color3.fromHex("F7B6FF")
local LILAC = Color3.fromHex("C58CF0")
local VIOLET = Color3.fromHex("8A3AE0")
local INDIGO = Color3.fromHex("4B0082") -- smoke under the glow (bright-ground read)

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local M01 = {}

M01.id = "M01"
M01.name = "Astral"

-- Server Damage -> label ("1,234"). nil when the server sent no number.
function M01.damageText(damage: number?): string?
	if type(damage) ~= "number" or damage <= 0 then
		return nil
	end
	local s = tostring(math.floor(damage + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- Projectile: star + soft streak + faint glow. Flight is the window of every rate layer.
M01.travel = {
	speed = 90, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- the star
			kind = "emitter",
			texture = "star",
			color = fade(WHITE, PINK, LILAC),
			rate = 24,
			lifetime = 0.1,
			size = { { 0, 1.4 }, { 1, 1.0 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			rotation = { 0, 0 },
			lightEmission = 1,
			lockedToPart = true,
		},
		{ -- soft pink glow around the star
			kind = "emitter",
			texture = "glow",
			color = fade(PINK, LILAC, VIOLET),
			rate = 14,
			lifetime = 0.25,
			size = { { 0, 2.4 }, { 1, 0.8 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- soft streak left in the world
			kind = "emitter",
			texture = "glow",
			color = fade(PINK, LILAC, VIOLET),
			rate = 40,
			lifetime = 0.3,
			size = { { 0, 0.7 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.6, 0.6 }, { 1, 1 } },
			speed = { 0.2, 1 },
			spread = 4,
			lightEmission = 0.8,
			low = "halve",
		},
		{ -- ember motes drifting off the tail
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, PINK, VIOLET),
			rate = 20,
			lifetime = 0.3,
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 25,
			spark = true,
			low = "skip",
		},
	},
	core = { color = PINK, size = 0.7 }, -- fallback only
}

-- Launch: anticipation 0-80 ms (inward gather), star flare at the die.
M01.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, PINK, LILAC),
			burst = 6,
			lifetime = 0.08,
			size = { { 0, 0.28 }, { 1, 0 } },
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
			texture = "star",
			color = fade(WHITE, PINK, LILAC),
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 0.5 }, { 0.4, 1.8 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 60, layer = "flare" },
	},
}

-- Hit: 0 ms crisp star, +100 ms larger star + soft glow, +300 ms pale ghost gone (sheet).
M01.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = PINK,
			dur = 90,
			fill = { { 0, 0.55 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		hit = {
			kind = "emitter",
			texture = "star",
			color = fade(WHITE, WHITE, PINK),
			burst = 1,
			lifetime = 0.07,
			size = { { 0, 1.6 }, { 0.5, 2.2 }, { 1, 1.8 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
		grow = { -- larger star that fades into the ghost
			kind = "emitter",
			texture = "star",
			color = fade(PINK, LILAC, VIOLET),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.8 }, { 0.35, 3.2 }, { 1, 3.4 } },
			transparency = { { 0, 0.25 }, { 0.35, 0.5 }, { 1, 1 } },
			lightEmission = 0.8,
			flash = true,
		},
		glow = { -- big soft radial glow
			kind = "emitter",
			texture = "glow",
			color = fade(PINK, LILAC, VIOLET),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 2.0 }, { 0.4, 5.4 }, { 1, 6.0 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, PINK, VIOLET),
			burst = 6,
			lifetime = { 0.15, 0.3 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 16 },
			spread = 180,
			drag = 5,
			spark = true,
			low = "halve",
		},
		smoke = { -- dark layer under the glow so the hit reads on bright ground (A6 section 4)
			kind = "emitter",
			texture = "darkSmoke",
			color = INDIGO,
			burst = 2,
			lifetime = 0.4,
			size = { { 0, 1.0 }, { 0.5, 2.4 }, { 1, 3.0 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "hit" },
		{ t = 0, layer = "motes" },
		{ t = 40, layer = "grow" },
		{ t = 40, layer = "glow" },
		{ t = 50, layer = "smoke" },
	},
}

-- Critical (server Critical flag, played in addition to impact): bigger star, >= 8 unequal rays, violet glow, label.
M01.crit = {
	layers = {
		star = {
			kind = "emitter",
			texture = "star",
			color = fade(WHITE, PINK, LILAC),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 2.5 }, { 0.3, 4.8 }, { 1, 5.0 } },
			transparency = { { 0, 0.05 }, { 0.4, 0.35 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
		glow = { -- violet glow around the enemy
			kind = "emitter",
			texture = "glow",
			color = fade(LILAC, VIOLET, INDIGO),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 3.0 }, { 0.4, 7.5 }, { 1, 8.0 } },
			transparency = { { 0, 0.35 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		rays = { -- 10 unequal rays: sparkle quads stretched along their velocity
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, PINK, VIOLET),
			burst = 10,
			lifetime = { 0.15, 0.3 },
			size = { { 0, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 10, 26 },
			spread = 180,
			drag = 5,
			squash = -0.85,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		flash = {
			kind = "highlight",
			color = LILAC,
			dur = 160,
			fill = { { 0, 0.4 }, { 160, 1 } },
			outline = { { 0, 0.3 }, { 160, 1 } },
			low = "skip",
		},
		label = {
			kind = "text",
			dur = 900,
			color = PINK,
			format = function(ctx: any): string?
				return M01.damageText(ctx.damage)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "star" },
		{ t = 0, layer = "glow" },
		{ t = 20, layer = "rays" },
		{ t = 60, layer = "label" },
	},
}

return M01
