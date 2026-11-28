--!strict
-- C06 Chill, reworked to the emitter-style rule (R-044, A6_pro_vfx.md). Source: _RD/dice/C06/study.md section 6 +
-- sheet C06-chill.png: cyan orb (white core, #6CE0FF soft outer) in flight; hit = spiky star at 0 ms, soft cyan glow
-- expanding to +100 ms and gone by +300 ms; slow = snowflake over the enemy for the server's slow duration.
-- Server owns the numbers: the 15% / 1.5 s live in Config\Dice; no text layer, nothing here shows a sheet literal.
-- Mesh layers: ONE, the `status` snowflake (Fx_Star6). Why: status layers are mesh-only and must follow ctx.enemy
-- for ctx.statusMs; an emitter plays at a fixed cf and cannot follow a moving enemy. The travel core is also a
-- mandatory Neon Fx_Orb (Layers.buildTravel). Both logged in fw_requests.md. Impact/launch are emitters only.
-- Tier T2 (every hit): core + glow + sparks + one cool mist layer (dark base under the additive layers).
-- Dominant shape: spiky 8-point star (two sparkles quads 22 deg apart); ring/glow/shards/mist < 40% of its area.
-- Phases (ms): anticipation = launch gather 0-120 + flight; impact = core flash 50 (peak), star 0-130, glow 0-300
-- (cyan, the sheet's hit window), ring 20-260, shards 30-330 (follow-through), mist 60-510.
-- Colour hot -> cool: white -> #6CE0FF -> #2FB4FF (study slow ring). Hues: cyan + ice-white, neutral white.
-- Textures: implosion / sparkles / shockwave / darkSmoke (built-in). Sizes authored for a 4-stud die.
-- Low: gather, ring, mist, snowflake skipped, others halved; reduced motion drops shards, keeps flashes >= 0.4.
-- Untested look (needs Studio): camera-facing shockwave ring faintness (alpha 87), mist on bright ground, the
-- snowflake offset against real enemy heights.

local CYAN = Color3.fromHex("6CE0FF")
local DEEP = Color3.fromHex("2FB4FF")
local SHARD = Color3.fromHex("BEEFFF")
local WHITE = Color3.fromHex("EFFFFF")

local C06 = {}

C06.id = "C06"
C06.name = "Chill"

-- Slow icon lifetime: the server's slowDuration (Config\Dice C06) when the caller knows it, else the sheet's 1.5 s.
function C06.statusMs(slowDuration: number?): number
	local s = if type(slowDuration) == "number" and slowDuration > 0 then slowDuration else 1.5
	return math.clamp(math.floor(s * 1000 + 0.5), 100, 2000) -- Layers cap a layer at FxCore.MAX_LIFETIME
end

C06.travel = {
	speed = 150, -- ProjectileFlight.Speed.C06; used only when the server stamp is missing
	core = { color = Color3.fromHex("FFFFFF"), size = 0.25 },
	glow = { color = CYAN, size = 0.5, transparency = 0.2 },
	trail = { color = CYAN, width = 0.4, lifetime = 0.15, lightEmission = 0.8, transparency = 0.5, low = "skip" },
}

C06.launch = {
	layers = {
		gather = { -- anticipation: cyan glow collapsing onto the die
			kind = "emitter",
			texture = "implosion",
			color = { { 0, CYAN }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 1.5 }, { 1, 0.2 } },
			transparency = { { 0, 0.6 }, { 1, 1 } },
			low = "skip",
		},
		frost = { -- a few ice flecks thrown with the shot
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 1, CYAN } },
			burst = 3,
			lifetime = 0.15,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 1, 2 },
			spread = 40,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 40, layer = "frost" } },
}

C06.impact = {
	layers = {
		core = { -- impact frame: brightest, 50 ms
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, SHARD }, { 1, CYAN } },
			burst = 1,
			lifetime = 0.05,
			size = { { 0, 0.5 }, { 0.3, 1.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		star = { -- spiky 8-point star, two quads 22 deg apart
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.3, SHARD }, { 1, CYAN } },
			burst = 2,
			lifetime = 0.13,
			size = { { 0, 0.4 }, { 0.5, 1.9 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.6, 0.2 }, { 1, 1 } },
			rotation = { 0, 22 },
			rotSpeed = { -30, 30 },
			flash = true,
		},
		glow = { -- the sheet's hit glow: quadOut expand ~100 ms, gone at 300 ms
			kind = "emitter",
			texture = "implosion",
			color = { { 0, SHARD }, { 0.3, CYAN }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.9 }, { 0.2, 2.8 }, { 0.5, 3.1 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.35, 0.45 }, { 1, 1 } },
			flash = true,
		},
		ring = { -- thin cold halo; the shockwave quad is faint, so LightEmission stays 1
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, SHARD }, { 1, CYAN } },
			burst = 1,
			lifetime = 0.24,
			size = { { 0, 0.5 }, { 0.6, 2.8 }, { 1, 3 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		shards = { -- ice bits, cool as they fly
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.4, SHARD }, { 1, DEEP } },
			burst = 5,
			lifetime = { 0.25, 0.3 },
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 6, 12 },
			spread = 180,
			drag = 5,
			rotation = { 0, 360 },
			spark = true,
			low = "halve",
		},
		mist = { -- cool vapour: dark base so the cyan reads on bright ground
			kind = "emitter",
			texture = "darkSmoke",
			color = { { 0, Color3.fromHex("9CC9E0") }, { 1, Color3.fromHex("5E8FB0") } },
			burst = 2,
			lifetime = { 0.4, 0.45 },
			size = { { 0, 0.5 }, { 0.5, 1.5 }, { 1, 0 } },
			transparency = { { 0, 0.55 }, { 0.3, 0.6 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 180,
			rotation = { 0, 360 },
			lightEmission = 0,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "star" },
		{ t = 0, layer = "glow" },
		{ t = 20, layer = "ring" },
		{ t = 30, layer = "shards" },
		{ t = 60, layer = "mist" },
	},
}

-- Slow mark above the enemy; play with ctx.enemy (its part) and ctx.statusMs = C06.statusMs(server slow seconds).
-- The only mesh layer (see header). Fades over its last 150 ms inside Layers.buildStatus.
C06.status = {
	layers = {
		snowflake = {
			kind = "status",
			mesh = "Fx_Star6",
			roll = 0,
			color = WHITE,
			size = 0.8,
			offset = 1.8, -- studs above the enemy part; confirm against the real enemy heights in Studio
			flash = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "snowflake" } },
}

return C06
