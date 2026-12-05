--!strict
-- L02 Forge (Legendary), particle-emitter style (R-044, A6_pro_vfx.md). Sources: sheet L02-forge.png, _RD/dice/L02/study.md
-- section 6 (+ R-008: the sheet beats the old vfx; hit = diamond flash -> soft expanding glow -> fade, NO trail, NO ring,
-- NO anvil/sparks on a hit). Colours (printed, R-017): die #E65100, projectile/highlight #FFD34D, molten #FF8A00, anvil
-- #8B4A00 (dark under-layer only); #FFF7B2 pale diamond core (old spec). Hues: orange + gold, near-white neutral.
-- Colour over life: pale/white -> #FFD34D -> #FF8A00 -> dark amber. Mesh layers: NONE (no Fx_* neon meshes, no core fallback).
-- Dominant shape: the gold diamond (the `star` sparkle texture is a 4-point diamond); the soft round glow is secondary (<= 40%).
-- Phases (ms): launch gather 0-90 (anticipation) + flare 70 | hit: diamond flash 0-100 (brightest, 1-3 frames), pale diamond
-- core + soft glow 100-300 (follow-through), dark amber under-glow 0-300 so it reads on bright ground | merge cue (T1): anvil
-- drops 0-200, slams at 200 (flash + ballistic sparks + glow), anvil rests to ~700, motes to ~900 | free die pop 0-450.
-- Low: gather, under-glow, motes skipped, others halved; reduced motion drops `spark` layers and keeps glows >= 0.4. Tier T2.
-- Server truth only: Match.luau pays a free pip-1 die when forge.merges % every == 0, a cell is empty and now >= freeAt + gap
-- (every 4, 3 at class 11, 2 at class 15; gap 5 s, 3 s at class 15, from Config.Dice/DiceClasses). No literal anywhere here:
-- L02.freeDieDue mirrors the rule from the server `forge` values for the CUE only; the die itself is the server's.
-- Caller contract (cosmetic): travel/launch/impact as for any die. On a forge event marker (TransformedCell) play "merge" at
-- the forged die (cf ABOVE the die, the anvil falls toward Bottom); when freeDieDue (or the new die appears) play "free" at
-- the new die's cell. Registry line needed in init.luau: L02 = require(script.Profiles.L02).
-- Needs Studio for: anvil square read (squash), fall distance, diamond read at phone scale, bright-ground glow.

local PALE = Color3.fromHex("FFF7B2")
local GOLD = Color3.fromHex("FFD34D")
local MOLTEN = Color3.fromHex("FF8A00")
local ORANGE = Color3.fromHex("E65100")
local ANVIL = Color3.fromHex("8B4A00")
local WHITE = Color3.fromHex("FFFFFF")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.4, mid }, { 1, to } }
end

local L02 = {}

L02.id = "L02"
L02.name = "Forge"

-- Server rule (Match.luau forge block), from the die's forge config { every, gap } (DiceClasses), not literals.
function L02.freeDieDue(merges: number, cfg: any, now: number, freeAt: number?, emptyCells: number): boolean
	if type(cfg) ~= "table" or type(cfg.every) ~= "number" or cfg.every <= 0 or type(cfg.gap) ~= "number" then
		return false
	end
	return merges > 0 and merges % cfg.every == 0 and emptyCells > 0 and now >= (freeAt or -math.huge) + cfg.gap
end

-- Projectile: gold diamond riding the bolt, small soft glow. lockedToPart + short lifetimes = no trail (sheet).
L02.travel = {
	speed = 110, -- fallback only; the server Flight stamp wins
	emitters = {
		{
			kind = "emitter",
			texture = "star",
			color = fade(PALE, GOLD, MOLTEN),
			rate = 24,
			lifetime = 0.08,
			size = { { 0, 1.5 }, { 1, 1.3 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			rotation = 0,
			lightEmission = 1,
			lockedToPart = true,
		},
		{
			kind = "emitter",
			texture = "implosion",
			color = fade(GOLD, MOLTEN, ORANGE),
			rate = 16,
			lifetime = 0.12,
			size = { { 0, 1.6 }, { 1, 1.0 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
	},
}

-- Launch: anticipation 0-90 ms inward gather, then a small diamond flare at the die.
L02.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(GOLD, MOLTEN, ORANGE),
			burst = 6,
			lifetime = 0.09,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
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
			color = fade(WHITE, GOLD, MOLTEN),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.4 }, { 1, 0.7 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Hit (sheet): diamond at 0, soft expanding glow + lighter diamond core at +100, round glow fades by +300. No ring/trail.
L02.impact = {
	layers = {
		under = { -- dark amber under-glow so the burst reads on bright ground
			kind = "emitter",
			texture = "glow",
			color = ANVIL,
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.0 }, { 0.5, 2.6 }, { 1, 3.0 } },
			transparency = { { 0, 0.6 }, { 0.4, 0.7 }, { 1, 1 } },
			lightEmission = 0,
			low = "skip",
		},
		diamond = {
			kind = "emitter",
			texture = "star",
			color = fade(WHITE, GOLD, MOLTEN),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 1.0 }, { 0.5, 2.2 }, { 1, 1.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			flash = true,
		},
		core = { -- lighter diamond inside the glow
			kind = "emitter",
			texture = "star",
			color = fade(PALE, GOLD, MOLTEN),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.8 }, { 0.4, 1.8 }, { 1, 0.4 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.4 }, { 1, 1 } },
			flash = true,
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GOLD, MOLTEN),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 1.2 }, { 0.5, 2.6 }, { 1, 3.2 } },
			transparency = { { 0, 0.35 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "under" },
		{ t = 0, layer = "diamond" },
		{ t = 100, layer = "core" },
		{ t = 100, layer = "glow" },
	},
}

-- Merge cue (forge event): anvil drops 0-200 (anticipation), slams at 200 (impact, brightest) with ballistic sparks,
-- rests and fades (follow-through). Anvil is a flat dark-amber square (no anvil texture exists).
L02.merge = {
	layers = {
		drop = {
			kind = "emitter",
			texture = "square",
			color = fade(ANVIL, ANVIL, ORANGE),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 2.2 }, { 1, 2.2 } },
			squash = 0.4,
			transparency = { { 0, 0.4 }, { 0.8, 0.1 }, { 1, 1 } },
			speed = 12,
			spread = 0,
			emissionDirection = "Bottom",
			lightEmission = 0,
		},
		rest = {
			kind = "emitter",
			texture = "square",
			color = fade(ANVIL, ANVIL, ORANGE),
			burst = 1,
			lifetime = 0.5,
			size = { { 0, 2.2 }, { 1, 2.2 } },
			squash = 0.4,
			transparency = { { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } },
			speed = 0.01,
			lightEmission = 0.1,
		},
		slam = {
			kind = "emitter",
			texture = "star",
			color = fade(WHITE, GOLD, MOLTEN),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 1.6 }, { 0.5, 4.0 }, { 1, 2.8 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(PALE, GOLD, MOLTEN),
			burst = 14,
			lifetime = { 0.35, 0.6 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 12, 22 },
			spread = 60,
			accel = Vector3.new(0, -40, 0),
			orientation = "VelocityParallel",
			squash = -0.6,
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, MOLTEN, ORANGE),
			burst = 1,
			lifetime = 0.5,
			size = { { 0, 1.5 }, { 0.4, 4.0 }, { 1, 3.0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
			flash = true,
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(GOLD, MOLTEN, ANVIL),
			burst = 6,
			lifetime = { 0.5, 0.7 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 2, 5 },
			spread = 90,
			accel = Vector3.new(0, 4, 0),
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "drop" },
		{ t = 200, layer = "slam" },
		{ t = 200, layer = "rest" },
		{ t = 210, layer = "sparks" },
		{ t = 230, layer = "glow" },
		{ t = 280, layer = "motes" },
	},
}

-- Free pip-1 die appears (server paid it): molten pop at the new cell, 0-450 ms. cf = the new die's cell.
L02.free = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "star",
			color = fade(WHITE, GOLD, MOLTEN),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 1.0 }, { 0.5, 3.0 }, { 1, 2.0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			flash = true,
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GOLD, MOLTEN),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1.2 }, { 0.4, 3.4 }, { 1, 2.4 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
			flash = true,
		},
		drops = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(GOLD, MOLTEN, ORANGE),
			burst = 8,
			lifetime = { 0.25, 0.45 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 8, 14 },
			spread = 80,
			accel = Vector3.new(0, -30, 0),
			orientation = "VelocityParallel",
			squash = -0.6,
			spark = true,
			low = "halve",
		},
	},
	timeline = { { t = 0, layer = "flash" }, { t = 30, layer = "glow" }, { t = 60, layer = "drops" } },
}

return L02
