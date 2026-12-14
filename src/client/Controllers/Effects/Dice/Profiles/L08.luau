--!strict
-- L08 Overgrowth (Legendary), particle-emitter style (R-044, research A6). Sources: _RD/dice/L08/study.md section 6/7,
-- sheet L08-overgrowth.png, rulings R-007/R-017/R-020/R-024. EMITTER-ONLY: no mesh, no neon layer, no uploads. Mesh layers: none
-- (leaf shapes = hard `square` particles turned 45 deg and squashed; glow = soft `implosion`; ring = `shockwave`).
-- SERVER WINS: growth is +perWave per cleared wave (Config\Dice 0.02, +0.001 per class via DiceClasses), capped at
-- 1 + max (3x). The pulse popup is built from the server value (ctx.perWave, ctx.capped -> "MAX"), never the sheet's
-- literal "+2%". Nothing here changes damage or timing; all cosmetic.
-- Dominant shape: the pointed LEAF (a diamond chip, never a star); secondary (glow, ring, motes) <= 40%.
-- Hues (2 + neutral): leaf green #6EDC6A, pale accent #C5F0A4 (neutral highlight), body green #2D6A3E (dark end of
-- every ramp); yellow #F3F67A ONLY on the bloom centre (R-024). Colour over life: pale -> #6EDC6A -> #2D6A3E.
-- Moderation (R-024/A5): the sheet's top ring stays OPEN and its leaves unequal; this profile draws no ring figure, no
-- spiral, no equal-armed cross: leaf chips use ranges (size, rotation, speed), and the only ring is the plain
-- area-of-effect shockwave of the wave pulse.
-- Softened per R-008 spirit: the hit is a soft round glow plus ~10 leaf chips (the old Star4 impact is gone).
-- Phases (ms):
--  launch   anticipation 0-200 (charge: leaf motes gather + halo swells, ease-in), flare 170.
--  travel   leaf bolt (pointed soft streak + glow) with a leaf-shaped trail (fluttering diamond chips + ember dust).
--  impact   flash 0-70 (brightest), glow + chips 0-350, ghost motes 80-560 (the enemy settles to a ghost), smoke 40-440.
--  proc     wave-clear pulse (server wave-cleared event): swell 0 -> 200, ring 0-440, chips, text 100-900, settle at 400.
--  status   vine growth, held (cancel on wave reset / die removed); statusFor(density) denser with more waves.
--  accent   floating seedling above the die, held (stem + two unequal leaves + a pale sparkle bud).
--  merge    bloom 0-1000: yellow-centred 6-petal flower opens over the die, green glow, ring, sparks.
-- Tiers: T2 (accent T3); Low halves chips/sparks, skips smoke/ghost/flare; reduced motion drops `spark` layers and
-- keeps glows >= 0.4 transparent. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract (see fw_requests.md L08):
--  * each wave clear (server): Dice.Play("L08","proc",{cf = die top centre CFrame, dieSize = 4, perWave = server growth
--    perWave for the die's class, capped = Gw >= 1 + max}); the text appears at ctx.cf, so pass a cf ~1.3 studs above.
--  * status: Loop.run(L08.statusFor(L08.density(Gw, max)), {cf = die centre, dieSize = 4}, Layers.Host()), re-run when
--    Gw changes, cancel the previous handle first; accent: Dice.Play("L08","accent",{cf = die top + 3.9}) held.

local PALE = Color3.fromHex("C5F0A4")
local GLOW = Color3.fromHex("6EDC6A")
local BODY = Color3.fromHex("2D6A3E")
local YELLOW = Color3.fromHex("F3F67A") -- bloom centre only (R-024)
local DARK = Color3.fromHex("1B3D24") -- smoke under the glow (bright-ground read, A6 section 4)

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local L08 = {}

L08.id = "L08"
L08.name = "Overgrowth"
L08.growthMax = 2 -- Config\Dice L08 growth.max; the live value is passed in where it matters

-- Server growth per wave (fraction, e.g. 0.02) -> pulse label "+2%", "+2.1%"; capped (Gw at 1 + max) -> "MAX".
-- nil when the server sent no usable number.
function L08.growthText(perWave: number?, capped: boolean?): string?
	if capped == true then
		return "MAX"
	end
	if type(perWave) ~= "number" or perWave <= 0 then
		return nil
	end
	return ("+%g%%"):format(math.floor(perWave * 1000 + 0.5) / 10)
end

-- Server multiplier Gw (1 + growth) -> vine density 0..1, ease-out (waves 50/100 are unreachable, early waves show).
function L08.density(gw: number?, growthMax: number?): number
	local top = if type(growthMax) == "number" and growthMax > 0 then growthMax else L08.growthMax
	local g = if type(gw) == "number" then math.clamp((gw - 1) / top, 0, 1) else 0
	local u = 1 - g
	return 1 - u * u
end

-- Projectile: pointed soft leaf bolt + glow, leaf-shaped trail. Flight is the window of every rate layer.
L08.travel = {
	speed = 60, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- bolt: soft pointed streak along the flight line (leaf silhouette), hottest element
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GLOW, GLOW),
			rate = 14,
			lifetime = 0.26,
			size = { { 0, 1.1 }, { 0.5, 1.3 }, { 1, 0.3 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } },
			squash = -0.85,
			orientation = "VelocityParallel",
			lightEmission = 0.9,
			lockedToPart = true,
		},
		{ -- soft green glow around the bolt
			kind = "emitter",
			texture = "implosion",
			color = fade(GLOW, GLOW, BODY),
			rate = 7,
			lifetime = 0.5,
			size = { { 0, 1.8 }, { 1, 0.5 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- leaf-shaped trail: small diamond chips left in the world, fluttering one way (unequal sizes/rotations)
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			rate = 14,
			lifetime = { 0.4, 0.6 },
			size = { { 0, 0.2 }, { 0.3, 0.38 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 90 },
			rotSpeed = { 90, 220 },
			squash = 0.45,
			speed = { 0.5, 2.5 },
			spread = 25,
			lightEmission = 0.3,
			low = "halve",
		},
		{ -- green ember dust behind the leaves
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, GLOW, BODY),
			rate = 14,
			lifetime = 0.55,
			size = { { 0, 0.18 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 40,
			lightEmission = 0.8,
			spark = true,
			low = "halve",
		},
	},
	core = { color = GLOW, size = 0.5 }, -- fallback only (neon Fx_Orb when no emitter could play)
}

-- Launch: charge 0-200 ms (die glow swells with eased-in motes), flare at 170 ms as the bolt leaves.
L08.launch = {
	layers = {
		gather = { -- leaf motes close in on the die
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			burst = 5,
			lifetime = 0.2,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -120, 120 },
			squash = 0.45,
			speed = { 4, 8 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			spark = true,
			low = "skip",
		},
		charge = { -- die halo swells over the 200 ms (ease-in)
			kind = "emitter",
			texture = "implosion",
			color = fade(GLOW, GLOW, BODY),
			burst = 1,
			lifetime = 0.22,
			size = { { 0, 1.0 }, { 0.8, 4.5 }, { 1, 3.5 } },
			transparency = { { 0, 0.8 }, { 0.8, 0.5 }, { 1, 1 } },
			flash = true,
		},
		flare = { -- release flash
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GLOW, BODY),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.8 }, { 0.4, 2.2 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 0, layer = "charge" },
		{ t = 170, layer = "flare" },
	},
}

-- Hit: soft glow + leaf chips (the Star4 sparkle is replaced by a rounded burst), enemy ghosts out with settling specks.
L08.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = PALE,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		core = { -- brightest element, 1-3 frames
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, PALE, GLOW),
			burst = 1,
			lifetime = 0.07,
			size = { { 0, 1.2 }, { 0.5, 2.4 }, { 1, 1.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
		glow = { -- soft green bloom that carries the burst
			kind = "emitter",
			texture = "implosion",
			color = fade(GLOW, GLOW, BODY),
			burst = 1,
			lifetime = 0.35,
			size = { { 0, 1.5 }, { 0.35, 5.0 }, { 1, 5.2 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.6 }, { 1, 1 } },
			flash = true,
		},
		chips = { -- ~10 radiating leaf chips, ranges only
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			burst = 6,
			lifetime = { 0.35, 0.55 },
			size = { { 0, 0.5 }, { 0.4, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -240, 240 },
			squash = 0.5,
			speed = { 9, 18 },
			spread = 180,
			drag = 5,
			lightEmission = 0.4,
			low = "halve",
		},
		ghost = { -- the enemy settles: fading specks drift up
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, GLOW, BODY),
			burst = 4,
			lifetime = { 0.45, 0.65 },
			size = { { 0, 0.22 }, { 0.5, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 60,
			accel = Vector3.new(0, 1.2, 0),
			lightEmission = 0.5,
			spark = true,
			low = "skip",
		},
		smoke = { -- dark layer under the glow so the burst reads on bright ground
			kind = "emitter",
			texture = "darkSmoke",
			color = DARK,
			burst = 1,
			lifetime = 0.45,
			size = { { 0, 0.9 }, { 0.5, 2.2 }, { 1, 2.8 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "chips" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "smoke" },
		{ t = 80, layer = "ghost" },
	},
}

-- Wave-clear pulse (server wave-cleared event, 0.4 s ease-out): swell peak at 200 ms, settle at 400 ms, "+N%" label.
L08.proc = {
	layers = {
		swell = { -- die glow swells to the peak then eases back
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GLOW, BODY),
			burst = 1,
			lifetime = 0.45,
			size = { { 0, 2.2 }, { 0.45, 5.4 }, { 1, 3.2 } },
			transparency = { { 0, 0.5 }, { 0.45, 0.35 }, { 1, 1 } },
			lightEmission = 0.9,
			flash = true,
		},
		ring = { -- plain area-of-effect shockwave (faint texture: stacked x2), sheet r 2.0 -> diameter 4.0
			kind = "emitter",
			texture = "shockwave",
			color = fade(GLOW, GLOW, BODY),
			burst = 1,
			lifetime = 0.44,
			size = { { 0, 0.5 }, { 0.6, 4.0 }, { 1, 4.3 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.35 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
		},
		leaves = { -- leaf chips spray out of the vines (ranges only, no ring figure)
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			burst = 5,
			lifetime = { 0.4, 0.55 },
			size = { { 0, 0.45 }, { 0.4, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -200, 200 },
			squash = 0.5,
			speed = { 3, 8 },
			spread = 70,
			drag = 3,
			lightEmission = 0.4,
			low = "halve",
		},
		motes = { -- settle: pale specks float up
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, GLOW, BODY),
			burst = 4,
			lifetime = { 0.5, 0.7 },
			size = { { 0, 0.2 }, { 0.5, 0.28 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 40,
			accel = Vector3.new(0, 1.5, 0),
			lightEmission = 0.8,
			spark = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = 800,
			color = PALE,
			format = function(ctx: any): string?
				return L08.growthText(ctx.perWave, ctx.capped)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "swell" },
		{ t = 0, layer = "ring" },
		{ t = 60, layer = "leaves" },
		{ t = 100, layer = "label" },
		{ t = 400, layer = "motes" },
	},
}

-- Vine growth (held): leaf chips and green glints crowd the die as the density rises (0 = none, 1 = full). The caller
-- re-runs it when the server multiplier changes. Rate scales with density; Low halves it (study: 12 leaves, Low 6).
function L08.statusFor(density: number)
	local d = math.clamp(density, 0, 1)
	return {
		layers = {
			leaves = {
				kind = "emitter",
				texture = "square",
				color = fade(PALE, GLOW, BODY),
				rate = 0.6 + 4 * d,
				window = { 0, 1 },
				hold = true,
				lifetime = { 1.4, 2.0 },
				size = { { 0, 0.15 }, { 0.3, 0.45 }, { 0.8, 0.4 }, { 1, 0 } },
				transparency = { { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.4 }, { 1, 1 } },
				rotation = { 0, 360 },
				rotSpeed = { -60, 60 },
				squash = 0.5,
				speed = { 0.3, 1.2 },
				spread = 180,
				accel = Vector3.new(0, 0.4, 0),
				lightEmission = 0.3,
				low = "halve",
			},
			glints = {
				kind = "emitter",
				texture = "dot",
				color = fade(PALE, GLOW, BODY),
				rate = 0.4 + 1.8 * d,
				window = { 0, 1 },
				hold = true,
				lifetime = 1.6,
				size = { { 0, 0.15 }, { 0.5, 0.25 }, { 1, 0 } },
				transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.5 }, { 1, 1 } },
				speed = { 0.3, 1 },
				spread = 180,
				accel = Vector3.new(0, 0.8, 0),
				lightEmission = 0.8,
				spark = true,
				low = "skip",
			},
		},
		timeline = {
			{ t = 0, layer = "leaves" },
			{ t = 0, layer = "glints" },
		},
	}
end

L08.status = L08.statusFor(0.5)

-- Floating seedling above the die (ambient, held, T3): a faint stem, two unequal leaves, a pale sparkle bud.
-- Built from slow low-rate particles; the bob comes from the particles' own drift. Needs Studio for the read.
L08.accent = {
	layers = {
		stem = {
			kind = "emitter",
			texture = "square",
			color = fade(GLOW, GLOW, BODY),
			rate = 1.8,
			window = { 0, 1 },
			hold = true,
			lifetime = 2.0,
			size = { { 0, 0.25 }, { 0.3, 0.8 }, { 1, 0 } },
			transparency = { { 0, 1 }, { 0.25, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
			squash = 0.85,
			orientation = "FacingCameraWorldUp",
			speed = 0.01,
			lightEmission = 0.4,
			low = "halve",
		},
		leafA = { -- larger leaf, tilted left
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			rate = 1.5,
			window = { 0, 1 },
			hold = true,
			lifetime = 2.0,
			size = { { 0, 0.2 }, { 0.3, 0.55 }, { 1, 0 } },
			transparency = { { 0, 1 }, { 0.25, 0.25 }, { 0.8, 0.4 }, { 1, 1 } },
			rotation = { 50, 60 },
			squash = 0.45,
			speed = { 0.2, 0.4 },
			spread = 10,
			accel = Vector3.new(0, 0.3, 0),
			lightEmission = 0.5,
		},
		leafB = { -- smaller leaf, tilted right (unequal, never mirrored)
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			rate = 1.5,
			window = { 0, 1 },
			hold = true,
			lifetime = 2.0,
			size = { { 0, 0.15 }, { 0.3, 0.42 }, { 1, 0 } },
			transparency = { { 0, 1 }, { 0.25, 0.25 }, { 0.8, 0.4 }, { 1, 1 } },
			rotation = { -35, -25 },
			squash = 0.45,
			speed = { 0.2, 0.4 },
			spread = 10,
			accel = Vector3.new(0, 0.3, 0),
			lightEmission = 0.5,
			low = "skip",
		},
		bud = { -- pale sparkle bud twinkling at the tip
			kind = "emitter",
			texture = "star",
			color = fade(PALE, PALE, GLOW),
			rate = 1.9,
			window = { 0, 1 },
			hold = true,
			lifetime = 1.6,
			size = { { 0, 0.1 }, { 0.5, 0.45 }, { 1, 0 } },
			transparency = { { 0, 1 }, { 0.3, 0.2 }, { 1, 1 } },
			rotation = { 0, 90 },
			rotSpeed = { -40, 40 },
			speed = { 0.3, 0.8 },
			spread = 15,
			accel = Vector3.new(0, 0.6, 0),
			lightEmission = 1,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "stem" },
		{ t = 0, layer = "leafA" },
		{ t = 0, layer = "leafB" },
		{ t = 0, layer = "bud" },
	},
}

-- Merge bloom: yellow-centred flower (6 petals of ranged size) opens over the die in a green glow, 0-1000 ms.
L08.merge = {
	layers = {
		glow = { -- green glow under the flower
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GLOW, BODY),
			burst = 1,
			lifetime = 0.8,
			size = { { 0, 1.5 }, { 0.4, 5.0 }, { 1, 5.6 } },
			transparency = { { 0, 0.45 }, { 0.5, 0.5 }, { 1, 1 } },
			flash = true,
		},
		petals = { -- 6 petals opening outward in the flower plane
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			burst = 6,
			lifetime = { 0.7, 0.9 },
			size = { { 0, 0.3 }, { 0.35, 0.9 }, { 0.85, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } },
			rotation = { 0, 360 },
			squash = 0.55,
			speed = { 1.8, 2.6 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			lightEmission = 0.4,
			low = "halve",
		},
		centre = { -- yellow centre (the one use of yellow, R-024)
			kind = "emitter",
			texture = "implosion",
			color = fade(YELLOW, YELLOW, GLOW),
			burst = 1,
			lifetime = 0.8,
			size = { { 0, 0.3 }, { 0.3, 1.0 }, { 0.9, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(GLOW, GLOW, BODY),
			burst = 1,
			lifetime = 0.7,
			size = { { 0, 0.5 }, { 0.5, 4.8 }, { 1, 5.2 } },
			transparency = { { 0, 0.15 }, { 0.5, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
			low = "halve",
		},
		sparks = { -- 8 pale sparks rise out of the bloom
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, GLOW, BODY),
			burst = 5,
			lifetime = { 0.6, 0.9 },
			size = { { 0, 0.22 }, { 0.5, 0.28 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } },
			speed = { 3, 7 },
			spread = 60,
			drag = 2,
			accel = Vector3.new(0, 1, 0),
			lightEmission = 0.9,
			spark = true,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 60, layer = "petals" },
		{ t = 120, layer = "centre" },
		{ t = 150, layer = "ring" },
		{ t = 250, layer = "sparks" },
	},
}

-- Gap-fill (additive; the layers above are untouched): heavy / boss hit variants and the summon sprout. The impact layers
-- are copied at a larger size, so the look stays the same and only grows (R13: heavy >= 1.4x, boss >= 1.9x).
local function grown(base: { [string]: any }, k: number, burst: number?): { [string]: any }
	local l = table.clone(base)
	if l.size then
		local size = {}
		for i, key in l.size do
			size[i] = { key[1], key[2] * k }
		end
		l.size = size
	end
	if burst then
		l.burst = burst
	end
	return l
end

local function hitRing(k: number): { [string]: any }
	return { -- flat leaf-green shockwave on the ground under the hit
		kind = "emitter",
		texture = "shockwave",
		color = fade(PALE, GLOW, BODY),
		burst = 1,
		lifetime = 0.45,
		size = { { 0, 0.8 * k }, { 0.5, 5.5 * k }, { 1, 6 * k } },
		transparency = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
		speed = 0.01,
		orientation = "VelocityPerpendicular",
		lightEmission = 1,
		flash = true,
	}
end

local I = L08.impact.layers
-- Brute hit: ~1.6x glow and chips, a ground ring, the enemy ghost specks kept.
L08.impact_heavy = {
	layers = {
		flash = I.flash,
		core = grown(I.core, 1.6),
		glow = grown(I.glow, 1.6),
		chips = grown(I.chips, 1.6, 10),
		ghost = I.ghost,
		ring = hitRing(1),
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "chips" },
		{ t = 30, layer = "glow" },
		{ t = 60, layer = "ring" },
		{ t = 80, layer = "ghost" },
	},
}

-- Boss hit: ~2.2x, a wide ring and thorn leaves thrown upward (a bush bursting) on top of the bigger glow and chips.
L08.impact_boss = {
	layers = {
		flash = I.flash,
		core = grown(I.core, 2.2),
		glow = grown(I.glow, 2.2),
		chips = grown(I.chips, 2.2, 12),
		ring = hitRing(2),
		thorns = {
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			burst = 5,
			lifetime = { 0.5, 0.75 },
			size = { { 0, 0.5 }, { 0.4, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -200, 200 },
			squash = 0.5,
			speed = { 8, 15 },
			spread = 35,
			accel = Vector3.new(0, -14, 0),
			lightEmission = 0.4,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "chips" },
		{ t = 30, layer = "glow" },
		{ t = 50, layer = "ring" },
		{ t = 60, layer = "thorns" },
	},
}

-- Summon (board sync, fresh die): a seedling sprouts, 0-600 ms. Play at the die base: Dice.Play("L08", "summon", { cf, dieSize = 4 }).
L08.summon = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, GLOW, BODY),
			burst = 1,
			lifetime = 0.55,
			size = { { 0, 1 }, { 0.4, 4.5 }, { 1, 4.8 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
		ring = hitRing(0.8),
		leaves = { -- leaves unfurl upward out of the soil, ranges only
			kind = "emitter",
			texture = "square",
			color = fade(PALE, GLOW, BODY),
			burst = 5,
			lifetime = { 0.5, 0.7 },
			size = { { 0, 0.25 }, { 0.4, 0.65 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -120, 120 },
			squash = 0.5,
			speed = { 3, 7 },
			spread = 40,
			drag = 2,
			accel = Vector3.new(0, 1.5, 0),
			lightEmission = 0.4,
			low = "halve",
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, GLOW, BODY),
			burst = 4,
			lifetime = { 0.6, 0.9 },
			size = { { 0, 0.2 }, { 0.5, 0.26 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } },
			speed = { 1.5, 4 },
			spread = 50,
			accel = Vector3.new(0, 1, 0),
			lightEmission = 0.9,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 40, layer = "ring" },
		{ t = 80, layer = "leaves" },
		{ t = 200, layer = "motes" },
	},
}

return L08
