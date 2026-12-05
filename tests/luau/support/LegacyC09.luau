--!strict
-- C09 Wager (asset Dicecoin), emitter-style (R-044, research A6_pro_vfx.md). Source: _RD/dice/C09/study.md section 6,
-- sheet C09-wager.png. Dominant shape: a spinning gold-rimmed coin disc with violet glow rings; secondary (<= 40%): swirl
-- sparks and ember tail. Hues: violet #C242E3, gold #F4D03F, pink #FF5CA8 + near-white core. R-013: no rays on the die
-- top; the HIT burst rays below are the sheet's hit panel. Mesh layers: NONE (travel needs no core: emitters ride the
-- carrier; the trail is a ribbon, not a mesh). Text: the hit numeral is a `text` layer built from the server bucket
-- (ctx.bucket 1..6, the F record's Wg), never a percent or sheet literal (R-013, study finding 3).
-- Phases (ms; every one-shot < 1.2 s, every Lifetime <= 0.7 s):
--   launch  anticipation 0-150: gather glow + white flash pulse on the die top | 40 flick sparks | 500 re-roll flicker
--           (step-rate dice-face flashes on the die for 120 ms, after the shot).
--   travel  gold rim disc + cream die-face flicker (20 Hz random rotation = rolling pips) + 2 violet spin rings + violet
--           glow + swirl sparks + gold ember tail; pink Trail ribbon.
--   impact  C09.impactFor(bucket): 0 core flash (1-3 frames, brightest) | +20 burst glow | +30 rays 6..24 by bucket |
--           +50 gold stars 4..8 (bucket >= 5) | +60 embers (follow-through) | +40 numeral. Scale 0.6x (1) .. 1.6x (6).
--   merge   confetti x3 sets, 8 chips each, 0-600.
-- Tiers: T1 everything; T2 (Low) halves rays/stars/chips/swirl, skips gather, glow rings, ember tail and embers, keeps
-- flash + coin + numeral; reduced motion drops `spark` layers and keeps flashes at transparency >= 0.4.
-- Authored for a 4-stud die. Needs Studio for the look (coin readability at 667x375, bright-ground read).

local VIOLET = Color3.fromHex("C242E3")
local GOLD = Color3.fromHex("F4D03F")
local PINK = Color3.fromHex("FF5CA8")
local WHITE = Color3.fromHex("FFF6DD")
local CREAM = Color3.fromHex("FEE5B3")
local DARK = Color3.fromHex("5A1E78") -- dark violet end of the hue shift
local LAV = Color3.fromHex("B27CFF")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.4, mid }, { 1, to } }
end

local C09 = {}

C09.id = "C09"
C09.name = "Wager"

C09.BUCKETS = 6

-- Valid server bucket (integer 1..6) or nil.
function C09.bucketOf(b: any): number?
	if type(b) == "number" and b >= 1 and b <= C09.BUCKETS and b % 1 == 0 then
		return b
	end
	return nil
end

-- Numeral text from the server bucket digit; nil when the server sent none.
function C09.digitText(b: any): string?
	local n = C09.bucketOf(b)
	return if n then tostring(n) else nil
end

-- Hit scale 0.6x (bucket 1) .. 1.6x (bucket 6): the sheet's small-to-huge range without printing a percent.
function C09.scaleOf(bucket: number): number
	return 0.6 + (bucket - 1) * 0.2
end

C09.travel = {
	speed = 150, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- C coin rim: gold disc, one steady particle riding the carrier
			kind = "emitter",
			texture = "dot",
			color = GOLD,
			rate = 30,
			lifetime = 0.1,
			size = 0.9,
			transparency = { { 0, 0.05 }, { 1, 0.05 } },
			lockedToPart = true,
		},
		{ -- D die face: cream disc, 20 Hz random rotation = rolling pips
			kind = "emitter",
			texture = "flare",
			color = { { 0, WHITE }, { 1, CREAM } },
			rate = 20,
			lifetime = 0.05,
			size = 0.65,
			transparency = { { 0, 0.1 }, { 1, 0.1 } },
			rotation = { 0, 360 },
			lockedToPart = true,
			flash = true,
		},
		{ -- A spin rings: violet vortex discs rotating both ways
			kind = "emitter",
			texture = "vortex",
			color = fade(LAV, VIOLET, DARK),
			rate = 12,
			lifetime = 0.2,
			size = { { 0, 1.6 }, { 1, 1.2 } },
			transparency = { { 0, 0.35 }, { 0.7, 0.55 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -420, 420 },
			lockedToPart = true,
			low = "skip",
		},
		{ -- violet glow under the coin
			kind = "emitter",
			texture = "glow",
			color = VIOLET,
			rate = 10,
			lifetime = 0.2,
			size = { { 0, 2 }, { 1, 1.6 } },
			transparency = { { 0, 0.5 }, { 1, 1 } },
			lockedToPart = true,
			flash = true,
			low = "skip",
		},
		{ -- B swirl: pink sparks peeling off behind the coin
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, PINK, DARK),
			rate = 40,
			lifetime = 0.3,
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 180,
			rotSpeed = { -200, 200 },
			spark = true,
			low = "halve",
		},
		{ -- ember tail, gold fading to dark violet
			kind = "emitter",
			texture = "fireSparks",
			color = fade(GOLD, PINK, DARK),
			rate = 30,
			lifetime = { 0.25, 0.35 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			speed = { 0, 1.5 },
			spread = 30,
			spark = true,
			low = "skip",
		},
	},
	trail = { color = PINK, width = 0.5, lifetime = 0.18, lightEmission = 0.8, transparency = 0.45, low = "skip" },
	spin = 20,
}

C09.launch = {
	layers = {
		gather = { -- anticipation: violet glow collapsing onto the die top
			kind = "emitter",
			texture = "implosion",
			color = fade(LAV, VIOLET, DARK),
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 2.2 }, { 1, 0.5 } },
			transparency = { { 0, 0.55 }, { 1, 1 } },
			low = "skip",
		},
		flick = { -- E flash pulse at the top face, white -> pink
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, PINK, VIOLET),
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 0.8 }, { 0.4, 2 }, { 1, 1.4 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			flash = true,
		},
		sparks = { -- mini-dice flick: gold chips thrown up
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GOLD, PINK),
			burst = 4,
			lifetime = 0.2,
			size = { { 0, 0.3 }, { 1, 0 } },
			speed = { 3, 6 },
			spread = 40,
			drag = 2,
			spark = true,
			low = "halve",
		},
		reroll = { -- face re-roll: 20 Hz pip flashes on the die for 120 ms
			kind = "emitter",
			texture = "flare",
			color = fade(WHITE, CREAM, PINK),
			rate = 40,
			window = { 0, 0.12 },
			lifetime = 0.05,
			size = 0.7,
			transparency = { { 0, 0.3 }, { 1, 0.6 } },
			rotation = { 0, 360 },
			flash = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 0, layer = "flick" },
		{ t = 40, layer = "sparks" },
		{ t = 500, layer = "reroll" },
	},
}

-- Hit for server bucket 1..6: rays 6..24, stars 4..8 from bucket 5, numeral = the bucket digit.
function C09.impactFor(bucket: number): any
	local b = C09.bucketOf(bucket) or 3
	local h = C09.scaleOf(b)
	local layers: { [string]: any } = {
		core = { -- core flash, 1-3 frames, the brightest element
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, GOLD),
			burst = 2,
			lifetime = 0.1,
			size = { { 0, 1 * h }, { 0.5, 2.6 * h }, { 1, 1.8 * h } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		glow = { -- burst glow, pink over violet
			kind = "emitter",
			texture = "glow",
			color = fade(PINK, VIOLET, DARK),
			burst = 2,
			lifetime = 0.35,
			size = { { 0, 0.6 * h }, { 0.5, 3 * h }, { 1, 3.6 * h } },
			transparency = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			flash = true,
		},
		rays = { -- thin spikes, count scales with the bucket
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GOLD, PINK),
			burst = 6 + math.floor((b - 1) * 3.6 + 0.5),
			lifetime = 0.3,
			size = { { 0, 0.5 * h }, { 1, 0 } },
			speed = { 8 * h, 16 * h },
			spread = 180,
			drag = 4,
			orientation = "VelocityParallel",
			squash = -0.7,
			spark = true,
			low = "halve",
		},
		embers = { -- follow-through
			kind = "emitter",
			texture = "fireSparks",
			color = fade(GOLD, PINK, DARK),
			burst = 4,
			lifetime = { 0.45, 0.65 },
			size = { { 0, 0.3 }, { 0.5, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 2, 5 },
			spread = 60,
			accel = Vector3.new(0, 3, 0),
			spark = true,
			low = "skip",
		},
		digit = {
			kind = "text",
			dur = 400,
			color = GOLD,
			format = function(ctx: any): string?
				return C09.digitText(ctx.bucket)
			end,
		},
	}
	local timeline: { { t: number, layer: string } } = {
		{ t = 0, layer = "core" },
		{ t = 20, layer = "glow" },
		{ t = 30, layer = "rays" },
		{ t = 40, layer = "digit" },
		{ t = 60, layer = "embers" },
	}
	if b >= 5 then -- stars on a high roll only
		layers.stars = {
			kind = "emitter",
			texture = "star",
			color = fade(WHITE, GOLD, PINK),
			burst = if b == 6 then 8 else 4,
			lifetime = 0.45,
			size = { { 0, 0.5 }, { 0.3, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 4, 9 },
			spread = 180,
			drag = 3,
			rotation = { 0, 360 },
			rotSpeed = { -180, 180 },
			spark = true,
			low = "halve",
		}
		table.insert(timeline, 5, { t = 50, layer = "stars" })
	end
	return { layers = layers, timeline = timeline }
end

C09.impact = C09.impactFor(3) -- registry default; callers pass Loop C09.impactFor(ctx.bucket) for the scaled hit

-- Merge cue: confetti x3 sets of 8 chips, gold / pink / lavender, 0-600 ms.
local function chips(color: Color3): any
	return {
		kind = "emitter",
		texture = "square",
		color = color,
		burst = 8,
		lifetime = 0.55,
		size = { { 0, 0.4 }, { 1, 0.15 } },
		speed = { 5, 11 },
		spread = 180,
		drag = 1.5,
		accel = Vector3.new(0, -18, 0),
		rotation = { 0, 360 },
		rotSpeed = { -300, 300 },
		low = "halve",
	}
end

C09.merge = {
	layers = {
		pop = {
			kind = "emitter",
			texture = "glow",
			color = fade(WHITE, PINK, VIOLET),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1 }, { 0.5, 3.4 }, { 1, 3 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			flash = true,
		},
		gold = chips(GOLD),
		pink = chips(PINK),
		lav = chips(LAV),
	},
	timeline = {
		{ t = 0, layer = "pop" },
		{ t = 0, layer = "gold" },
		{ t = 40, layer = "pink" },
		{ t = 80, layer = "lav" },
	},
}

return C09
