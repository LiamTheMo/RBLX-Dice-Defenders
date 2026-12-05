--!strict
-- L10 Prism, particle-emitter style (R-044, research A6). Source: _RD/dice/L10/study.md sections 6/8, sheet L10-prism.png.
-- MODERATION R-005 (binding): trigger beams are a violet -> white -> pink gradient (three stacked beams: wide violet
-- bloom, pink edge, thin white core; Beam colour is single-hue in the framework, see fw_requests L10). NO rainbow fan
-- layer, NO white beam running into a triangle, NO stripes; the floating accent is a faceted CRYSTAL (three tilted
-- diamonds, no triangle, no outline) and the merge flash is round rays. Hit rays carry no spectrum tips: the rainbow
-- tip idea is dropped, tips stay lavender -> pink.
-- SERVER WINS: the sheet cross of 4 neighbours and its unconditional "10 s cooldown" pill are NOT modelled. Beams and
-- flashes follow the server Pr.cells (any count); the lock cue exists only when Pr.lk is set and lasts Pr.lk.until - Pr.t.
-- Dominant shape: the faceted diamond (square emitter particle turned 45 deg) for projectile, hit, accent; the beam and
-- soft glows are secondary (<= 40%). Hues: lavender #C9A8FF + pink #FF8AF4 + violet #7C4DFF + white neutral (3 + neutral).
-- Colour over life: white -> lavender -> pink -> violet. Mesh layers: none (no Fx_Star4/Orb/Ring); the lock and the
-- accent are held emitters.
-- Phases (ms): launch gather 0-80 (anticipation), flare 60; impact flash 0 (1-3 frames, brightest), rays 0-250, glow
-- +40; charge 0-400 (gather, die glow grows); fan 0-150 (beams + origin flash); proc = neighbour re-fire flash 0-300;
-- status = lock cue held until cancelled (10 s safety stop = the server lock); accent = held crystal; merge <= 900.
-- Tiers: T1 proc/fan; T2 (Low) halves sparks, skips gather/smoke/glow/highlight/bloom beam; reduced motion drops
-- `spark` layers and keeps flashes >= 0.4 transparent. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract (see fw_requests.md L10):
--  * Pq marker: Dice.Play("L10","charge",{cf = die cf, dieSize}) at Pq - 550 ms (charge 400 + fan 150 before Pr.t).
--  * Pr marker (t = re-fire time, cells = cells re-fired, lk = {cell, until}?): at Pr.t - 150 per cell in L10.cells(pr):
--    Dice.Play("L10","fan",{from = source part, to = neighbour part, cf = source cf}); at Pr.t per cell:
--    Dice.Play("L10","proc",{cf = neighbour die cf}).
--  * lk set: Dice.Play("L10","status",{cf = locked die cf, lockMs = L10.lockMs(pr)}) at Pr.t, cancel at lk.until.
--  * accent: Loop.run(L10.accent, {cf = accent cf}) once per placed Prism, cancel on sell or merge-away.
-- Nothing here changes damage, timers or locks: all cosmetic, label text built from ctx.lockMs.

local WHITE = Color3.fromHex("FFFFFF")
local LAV = Color3.fromHex("C9A8FF")
local PINK = Color3.fromHex("FF8AF4")
local VIOLET = Color3.fromHex("7C4DFF")
local DARK = Color3.fromHex("2A1766") -- smoke under the glow (bright-ground read)

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local L10 = {}

L10.id = "L10"
L10.name = "Prism"
L10.FAN_MS = 150 -- beam fan before Pr.t (server CHARGE 0.55 = 0.40 + 0.15)
L10.CHARGE_MS = 400

-- Cells to draw beams and flashes on: exactly the server Pr.cells (never a fixed cross). Empty when absent.
function L10.cells(pr: any): { any }
	local out = {}
	if type(pr) == "table" and type(pr.cells) == "table" then
		for _, c in pr.cells do
			table.insert(out, c)
		end
	end
	return out
end

-- Lock duration in ms from the server marker (Pr.lk.until - Pr.t, both seconds); nil when no lock.
function L10.lockMs(pr: any): number?
	local lk = type(pr) == "table" and pr.lk or nil
	if type(lk) ~= "table" or type(pr.t) ~= "number" or type(lk[2]) ~= "number" then
		return nil
	end
	local ms = (lk[2] - pr.t) * 1000
	return if ms > 0 then ms else nil
end

-- "N s" label from the server lock length. nil when there is none.
function L10.lockText(lockMs: number?): string?
	if type(lockMs) ~= "number" or lockMs <= 0 then
		return nil
	end
	return ("%d s"):format(math.floor(lockMs / 1000 + 0.5))
end

-- Projectile: lavender-white diamond bolt + pink bloom + thin streaks.
L10.travel = {
	speed = 90, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- diamond core, taller than wide
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, LAV, PINK),
			rate = 24,
			lifetime = 0.1,
			size = { { 0, 0.9 }, { 1, 0.6 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			rotation = { 45, 45 },
			squash = 0.4,
			lightEmission = 0.9,
			lockedToPart = true,
		},
		{ -- pink bloom
			kind = "emitter",
			texture = "implosion",
			color = fade(PINK, VIOLET, VIOLET),
			rate = 16,
			lifetime = 0.25,
			size = { { 0, 1.9 }, { 1, 0.6 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- thin streaks left behind (fade, no Trail object)
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LAV, VIOLET),
			rate = 40,
			lifetime = 0.2,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 6,
			squash = -0.9,
			orientation = "VelocityParallel",
			lightEmission = 0.9,
			spark = true,
			low = "halve",
		},
	},
}

-- Launch: anticipation 0-80 ms (motes gather), diamond flare at the die.
L10.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, LAV, PINK),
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
			texture = "square",
			color = fade(WHITE, LAV, PINK),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.4 }, { 0.4, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
			rotation = { 45, 45 },
			squash = 0.4,
			lightEmission = 0.9,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 60, layer = "flare" },
	},
}

-- Hit: thin rays + soft glow, white core, no ground ring. 0 ms flash, rays to 250, glow +40.
L10.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = LAV,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		core = {
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, WHITE, LAV),
			burst = 1,
			lifetime = 0.07,
			size = { { 0, 0.8 }, { 0.5, 1.5 }, { 1, 1.0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 45, 45 },
			lightEmission = 1,
			flash = true,
		},
		rays = { -- 12 thin rays, lavender -> pink tips
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LAV, PINK),
			burst = 12,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 12, 22 },
			spread = 180,
			drag = 6,
			squash = -0.85,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(LAV, PINK, VIOLET),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.5 }, { 0.4, 4.0 }, { 1, 4.4 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		smoke = { -- dark layer under the glow so the hit reads on bright ground
			kind = "emitter",
			texture = "darkSmoke",
			color = DARK,
			burst = 2,
			lifetime = 0.3,
			size = { { 0, 0.9 }, { 0.5, 2.0 }, { 1, 2.4 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "rays" },
		{ t = 40, layer = "glow" },
		{ t = 50, layer = "smoke" },
	},
}

-- Charge (Pq marker, 400 ms): motes close in on the die, glow swells, crystal flares at the end.
L10.charge = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, LAV, PINK),
			rate = 20,
			window = { 0, 0.3 },
			lifetime = 0.2,
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			speed = { 5, 9 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PINK, VIOLET, VIOLET),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1.5 }, { 0.8, 3.6 }, { 1, 4.0 } },
			transparency = { { 0, 0.7 }, { 0.8, 0.4 }, { 1, 1 } },
			flash = true,
		},
		crystal = { -- diamond swells and spins up
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, LAV, PINK),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 0.5 }, { 0.8, 1.5 }, { 1, 0 } },
			transparency = { { 0, 0.4 }, { 0.8, 0.1 }, { 1, 1 } },
			rotation = { 45, 45 },
			rotSpeed = 120,
			lightEmission = 0.9,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 0, layer = "gather" },
		{ t = 40, layer = "crystal" },
	},
}

-- Fan: one beam per Pr.cells entry (ctx.from = source part, ctx.to = neighbour part), 150 ms. Violet -> white -> pink
-- across the width: wide violet bloom, pink edge, thin white core. Origin flash at ctx.cf. No triangle, no rainbow.
L10.fan = {
	layers = {
		bloom = {
			kind = "beam",
			dur = L10.FAN_MS,
			color = VIOLET,
			width = { { 0, 0.1 }, { 50, 0.6 }, { 150, 0.35 } },
			lightEmission = 1,
			transparency = 0.6,
			low = "skip",
		},
		edge = {
			kind = "beam",
			dur = L10.FAN_MS,
			color = PINK,
			width = { { 0, 0.06 }, { 50, 0.3 }, { 150, 0.18 } },
			lightEmission = 1,
			transparency = 0.2,
		},
		core = {
			kind = "beam",
			dur = L10.FAN_MS,
			color = WHITE,
			width = { { 0, 0.03 }, { 50, 0.12 }, { 150, 0.07 } },
			lightEmission = 1,
			transparency = 0,
		},
		origin = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, PINK, VIOLET),
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 1.2 }, { 0.4, 3.0 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.4 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "origin" },
		{ t = 0, layer = "bloom" },
		{ t = 0, layer = "edge" },
		{ t = 0, layer = "core" },
	},
}

-- Proc (Pr.t, per re-fired cell, 300 ms): the neighbour flashes pink-violet, its timer re-fires.
L10.proc = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, PINK, VIOLET),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 1.0 }, { 0.4, 3.0 }, { 1, 3.4 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
			rotation = { 45, 45 },
			lightEmission = 1,
			flash = true,
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PINK, VIOLET, VIOLET),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.5 }, { 0.4, 3.4 }, { 1, 3.8 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		ring = { -- flat ring, faint texture: stacked x2
			kind = "emitter",
			texture = "shockwave",
			color = fade(PINK, VIOLET, VIOLET),
			burst = 2,
			lifetime = 0.25,
			size = { { 0, 0.8 }, { 0.6, 2.6 }, { 1, 2.8 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
			low = "skip",
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LAV, PINK),
			burst = 8,
			lifetime = { 0.15, 0.3 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 6, 12 },
			spread = 180,
			drag = 4,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "sparks" },
		{ t = 40, layer = "glow" },
		{ t = 50, layer = "ring" },
	},
}

-- Lock cue (only when the server sent Pr.lk; held until the caller cancels at lk.until, 10 s safety stop): violet
-- ring plus slow motes on the locked die, "N s" label from ctx.lockMs. No padlock mesh.
L10.status = {
	layers = {
		plate = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(LAV, VIOLET, VIOLET),
			rate = 2,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 2.6 }, { 1, 3.0 } },
			transparency = { { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.45 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 0.8,
			lockedToPart = true,
			low = "halve",
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, LAV, VIOLET),
			rate = 4,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 1.5 },
			spread = 30,
			accel = Vector3.new(0, 1, 0),
			lockedToPart = true,
			spark = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = 900,
			color = LAV,
			format = function(ctx: any): string?
				return L10.lockText(ctx.lockMs)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "plate" },
		{ t = 0, layer = "motes" },
		{ t = 0, layer = "label" },
	},
}

-- Floating accent (idle, held): a faceted crystal = three tilted diamonds, soft violet glow, slow glints. No triangle,
-- no outline, no arrows.
L10.accent = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(VIOLET, VIOLET, VIOLET),
			rate = 2,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 1.4 }, { 0.5, 1.7 }, { 1, 1.4 } },
			transparency = { { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.65 }, { 1, 1 } },
			lightEmission = 0.8,
			lockedToPart = true,
			low = "skip",
		},
		gemA = {
			kind = "emitter",
			texture = "square",
			color = fade(LAV, LAV, PINK),
			rate = 2,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 0.8 }, { 1, 0.8 } },
			transparency = { { 0, 1 }, { 0.2, 0.15 }, { 0.8, 0.2 }, { 1, 1 } },
			rotation = { 45, 45 },
			squash = 0.3,
			lightEmission = 0.7,
			lockedToPart = true,
		},
		gemB = {
			kind = "emitter",
			texture = "square",
			color = fade(PINK, PINK, VIOLET),
			rate = 2,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 0.6 }, { 1, 0.6 } },
			transparency = { { 0, 1 }, { 0.2, 0.25 }, { 0.8, 0.3 }, { 1, 1 } },
			rotation = { 20, 20 },
			squash = 0.1,
			lightEmission = 0.7,
			lockedToPart = true,
		},
		gemC = {
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, LAV, LAV),
			rate = 2,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 0.5 }, { 1, 0.5 } },
			transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.35 }, { 1, 1 } },
			rotation = { 70, 70 },
			squash = 0.2,
			lightEmission = 0.8,
			lockedToPart = true,
			low = "skip",
		},
		glints = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LAV, PINK),
			rate = 3,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.6,
			size = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.3, 0.8 },
			spread = 180,
			lockedToPart = true,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 0, layer = "gemA" },
		{ t = 0, layer = "gemB" },
		{ t = 0, layer = "gemC" },
		{ t = 0, layer = "glints" },
	},
}

-- Merge: round burst of rays + soft ring, lavender/pink/violet tips, no stripes, <= 900 ms.
L10.merge = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, PINK, VIOLET),
			burst = 2,
			lifetime = 0.6,
			size = { { 0, 1.5 }, { 0.4, 4.4 }, { 1, 3.0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(LAV, PINK, VIOLET),
			burst = 2,
			lifetime = 0.5,
			size = { { 0, 1.0 }, { 0.6, 4.4 }, { 1, 4.8 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
			low = "skip",
		},
		rays = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LAV, PINK),
			burst = 16,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 14 },
			drag = 3,
			squash = -0.85,
			orientation = "VelocityParallel",
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		flash = {
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, WHITE, LAV),
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 1.0 }, { 0.5, 2.4 }, { 1, 1.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 45, 45 },
			lightEmission = 1,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "rays" },
		{ t = 40, layer = "glow" },
		{ t = 80, layer = "ring" },
	},
}

return L10
