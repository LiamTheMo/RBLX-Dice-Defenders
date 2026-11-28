--!strict
-- C10 Shackle, particle-emitter style (R-044, research A6). Source: _RD/dice/C10/study.md section 6, sheet C10-shackle.png.
-- Dominant shape: a grey steel spike burst on every hit (no green: sheet + study finding 4); on the root the dominant
-- shape is a flat green chain ring on the ground (secondary <= 40%: wrap glow, link bits, spark). Hues: steel grey
-- #B8B8B8 + lime #9BE564 + white (2 + neutral); the hit uses grey/white only. The root cue is fitted INSIDE the server
-- root duration 1.5 s and never extended: wrap 0-150 ms | hold 150-1300 | snap 1300-1500 (every layer ends by 1500).
-- The server sends Rt only for Grunt/Runner, so callers never play proc/status on Brute/Boss (study finding 2).
-- Mesh layers: NONE (travel falls back to a small neon orb only if no emitter could play). A Highlight layer flashes
-- the enemy on hit. Tiers: T1 everything; T2 (Low) halves bursts, skips glow/disc/mark/highlight; reduced motion drops
-- `spark` layers and keeps flashes >= 0.4 transparency. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract: play `impact` every hit; on a server Rt play `proc` (wrap + snap + persistent mark) and `status`
-- (hold ring + timer) together at the enemy's ground point with ctx.rootChance = the server chance for the text;
-- cancel the returned proc handle when the enemy dies (the mark is a hold layer, 10 s safety). Once per enemy.
-- Emitter Shape fields are not used (the pooled emitter part size is unknown): rings are VelocityPerpendicular quads
-- with speed 0.01.

local GREY = Color3.fromHex("B8B8B8")
local STEEL = Color3.fromHex("4A4F4C") -- dark steel end of the hit hue shift
local WHITE = Color3.fromHex("FFFFFF")
local LIME = Color3.fromHex("9BE564")
local DEEP = Color3.fromHex("2E7A2A") -- dark green end of the root hue shift

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.4, mid }, { 1, to } }
end

local C10 = {}

C10.id = "C10"
C10.name = "Shackle"

-- "8%" from the server-reported chance (Config\Dice C10.root.chance + class bonus); nil when absent.
function C10.chanceText(chance: number?): string?
	if type(chance) ~= "number" or chance <= 0 then
		return nil
	end
	return ("%d%%"):format(math.floor(chance * 100 + 0.5))
end

C10.travel = {
	speed = 150, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- steel spearhead tip
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, GREY, GREY),
			rate = 30,
			lifetime = 0.1,
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- lime glow streak
			kind = "emitter",
			texture = "implosion",
			color = fade(LIME, LIME, DEEP),
			rate = 24,
			lifetime = 0.2,
			size = { { 0, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0.45 }, { 1, 1 } },
			lockedToPart = true,
			low = "halve",
		},
		{ -- chain tail: small steel link bits left in the world behind the bolt
			kind = "emitter",
			texture = "square",
			color = GREY,
			rate = 36,
			lifetime = 0.18,
			size = { { 0, 0.22 }, { 1, 0.08 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			rotSpeed = { -240, 240 },
			lightEmission = 0.3,
			low = "halve",
		},
	},
	core = { color = GREY, size = 0.3 }, -- fallback only
	trail = { color = LIME, width = 0.14, lifetime = 0.1, lightEmission = 1, transparency = 0.6, low = "skip" },
}

C10.launch = {
	layers = {
		charge = { -- anticipation: tiny lime swell on the die
			kind = "emitter",
			texture = "implosion",
			color = LIME,
			burst = 1,
			lifetime = 0.08,
			size = { { 0, 0.2 }, { 1, 0.8 } },
			transparency = { { 0, 0.7 }, { 0.8, 0.35 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		muzzle = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GREY, STEEL),
			burst = 4,
			lifetime = { 0.1, 0.18 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 12, 20 },
			spread = 14,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "charge" }, { t = 60, layer = "muzzle" } },
}

-- Every hit: grey spike burst. Impact flash 1-3 frames and brightest; follow-through chips.
C10.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = Color3.fromHex("E8E8E8"),
			dur = 90,
			fill = { { 0, 0.45 }, { 90, 1 } },
			outline = { { 0, 0.4 }, { 90, 1 } },
			low = "skip",
		},
		core = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, GREY),
			burst = 2,
			lifetime = 0.07,
			size = { { 0, 1.0 }, { 0.5, 2.4 }, { 1, 1.8 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		spikes = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GREY, STEEL),
			burst = 10, -- sheet: 8-10 point grey spark
			lifetime = { 0.15, 0.3 },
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
			color = fade(WHITE, GREY, STEEL),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 1.0 }, { 0.4, 2.0 }, { 1, 2.1 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.5 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		chips = { -- follow-through: dark steel bits falling
			kind = "emitter",
			texture = "square",
			color = fade(GREY, STEEL, STEEL),
			burst = 3,
			lifetime = { 0.3, 0.45 },
			size = { { 0, 0.22 }, { 1, 0.1 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 3, 6 },
			spread = 180,
			accel = Vector3.new(0, -22, 0),
			rotSpeed = { -200, 200 },
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "spikes" },
		{ t = 30, layer = "glow" },
		{ t = 50, layer = "chips" },
	},
}

-- Root triggered (server Rt): wrap 0-150, snap 1300-1500 (inside the server 1.5 s), persistent cracked-link mark.
C10.proc = {
	layers = {
		wrapRing = { -- chain loop closing on the feet (flat dotted ring, 3.4 -> 1.8 studs)
			kind = "emitter",
			texture = "vortex",
			color = fade(WHITE, LIME, LIME),
			burst = 2,
			lifetime = 0.15,
			size = { { 0, 3.4 }, { 1, 1.8 } },
			transparency = { { 0, 0.5 }, { 0.6, 0.2 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = 120,
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			flash = true,
		},
		wrapGlow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, LIME, DEEP),
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 1.2 }, { 0.5, 2.4 }, { 1, 2.0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		wrapLinks = {
			kind = "emitter",
			texture = "square",
			color = fade(LIME, LIME, DEEP),
			burst = 6,
			lifetime = 0.15,
			size = { { 0, 0.3 }, { 1, 0.15 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 3, 6 },
			spread = 180,
			rotSpeed = { -300, 300 },
			low = "halve",
		},
		snapLinks = { -- 4-link shatter in random directions (never a fixed X or plus: moderation note)
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, LIME, DEEP),
			burst = 4,
			lifetime = 0.2,
			size = { { 0, 0.4 }, { 1, 0.1 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 6, 12 },
			spread = 180,
			drag = 3,
			rotSpeed = { -400, 400 },
			spark = true,
		},
		snapFlash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LIME, DEEP),
			burst = 6,
			lifetime = { 0.12, 0.2 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 14 },
			spread = 180,
			drag = 5,
			squash = -0.7,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		mark = { -- persistent cracked-link mark: sparks beside the enemy until the caller cancels (one per enemy)
			kind = "emitter",
			texture = "sparkles",
			color = fade(LIME, LIME, DEEP),
			rate = 3,
			window = { 1.5, 2 }, -- extended to the hold safety by `hold`
			hold = true,
			lifetime = 0.5,
			size = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 1, 2 },
			spread = 40,
			accel = Vector3.new(0, 2, 0),
			lightEmission = 0.7,
			rotSpeed = { -40, 40 },
			low = "skip",
		},
		chance = {
			kind = "text",
			dur = 600,
			color = LIME,
			format = function(ctx: any): string?
				return C10.chanceText(ctx.rootChance)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "wrapRing" },
		{ t = 0, layer = "wrapGlow" },
		{ t = 20, layer = "wrapLinks" },
		{ t = 40, layer = "chance" },
		{ t = 1300, layer = "snapLinks" },
		{ t = 1300, layer = "snapFlash" },
		{ t = 1500, layer = "mark" },
	},
}

-- Hold 150-1300 ms: flat green chain ring over a dark grey disc (dark layer under the glow, A6 8/10) and a timer of
-- green motes whose rate falls to 0 (shrinking arc stand-in). All windows end by 1.3 s, particles by 1.5 s.
C10.status = {
	layers = {
		disc = {
			kind = "emitter",
			texture = "implosion",
			color = Color3.fromHex("5A605C"),
			rate = 4,
			window = { 0.15, 1.3 },
			lifetime = 0.2,
			size = { { 0, 2.8 }, { 1, 2.8 } },
			transparency = { { 0, 0.55 }, { 0.6, 0.55 }, { 1, 1 } },
			lightEmission = 0.2,
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			low = "skip",
		},
		ring = {
			kind = "emitter",
			texture = "vortex",
			color = fade(LIME, LIME, DEEP),
			rate = 8,
			window = { 0.15, 1.3 },
			lifetime = 0.2,
			size = { { 0, 2.6 }, { 1, 2.6 } }, -- ground ring radius 1.3
			transparency = { { 0, 0.3 }, { 0.6, 0.3 }, { 1, 1 } },
			rotSpeed = 60,
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			low = "halve",
		},
		timer = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LIME, DEEP),
			rate = 30,
			window = { 0.15, 1.3 },
			tween = { Rate = { { 0.15, 30 }, { 1.3, 0 } } },
			lifetime = 0.2,
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0, 0.4 },
			spread = 180,
			lightEmission = 0.8,
			spark = true,
			low = "halve",
		},
	},
	timeline = { { t = 0, layer = "disc" }, { t = 0, layer = "ring" }, { t = 0, layer = "timer" } },
}

-- Merge: diagonal green link pair with white sparkles (chain rattle shimmer), 0-500 ms.
C10.merge = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, LIME, DEEP),
			burst = 1,
			lifetime = 0.45,
			size = { { 0, 1.2 }, { 0.4, 3.0 }, { 1, 2.6 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		links = {
			kind = "emitter",
			texture = "square",
			color = fade(LIME, LIME, DEEP),
			burst = 2,
			lifetime = 0.4,
			size = { { 0, 0.6 }, { 0.7, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 40, 50 }, -- diagonal pair
			rotSpeed = { -60, 60 },
			speed = { 0.5, 1.5 },
			spread = 180,
		},
		sparkle = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, LIME),
			burst = 8,
			lifetime = { 0.25, 0.5 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 3, 8 },
			spread = 180,
			drag = 3,
			rotation = { 0, 360 },
			spark = true,
			low = "halve",
		},
	},
	timeline = { { t = 0, layer = "glow" }, { t = 30, layer = "links" }, { t = 60, layer = "sparkle" } },
}

return C10
