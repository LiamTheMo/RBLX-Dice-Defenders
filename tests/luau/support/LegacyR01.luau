--!strict
-- R01 Frost, emitter style (R-044, A6_pro_vfx.md). Source: _RD/dice/R01/study.md section 6 + sheet R01-frost.png:
-- faceted ice crystal with a long soft cyan streak in flight; hit = 1 big centre spike + 4 fanned spikes, ~5-6 flying
-- shards, frost glow (hit 0, expand +100, gone +300); slow = snowflake over the enemy for the server SlowUntil;
-- every 8th hit freezes a non-boss enemy for 0.6 s (translucent ice shell + burst).
-- Server owns every number (chance, slow %, duration, "every 8th", freeze time); no text layer, no sheet literal.
-- Colours (R-007/R-017 printed labels): core #7FEFFF, glow #00D9FF, highlight/ice #E6FDFF; deep edge #0A6FBF
-- (RarityStyles R01). Hot -> cool: white -> #7FEFFF -> #00D9FF -> #0A6FBF. Hues: cyan + deep blue, white neutral.
-- Mesh layers: ONE, the `status` snowflake (Fx_Star6): status layers are mesh-only and follow ctx.enemy for
-- ctx.statusMs, which an emitter cannot do. The freeze shell is an enemy Highlight (600 ms fill) plus emitters.
-- Tier T2 (hit): core + glow + sparks + mist base. Dominant shape: big centre spike (sparkles quad) with fanned
-- spikes; glow/shards <= 40% of its area. Sizes authored for a 4-stud die.
-- Phases (ms): launch gather 0-120, flecks 40 | impact: core flash 50 (peak), spikes 0-150, glow 0-300,
-- shards 30-330 (follow-through), mist 60-510 | proc (freeze) 0-600: flash, Highlight shell, crystals, glow, vapour.
-- The freeze cue needs the R-012 FrozenUntil field (see fw_requests.md). Merge: none (sheet says none).
-- Low: gather, flecks, glow, mist, shell, vapour, trail skipped, others halved; reduced motion drops `spark`
-- layers and keeps flashes at transparency >= 0.4.
-- Untested look (needs Studio): spike read at phone size, mist on bright ground, snowflake offset on real enemy
-- heights, Highlight fill look on the enemy mesh.

local CORE = Color3.fromHex("7FEFFF")
local GLOW = Color3.fromHex("00D9FF")
local ICE = Color3.fromHex("E6FDFF")
local DEEP = Color3.fromHex("0A6FBF")
local MIST_A = Color3.fromHex("9CC9E0")
local MIST_B = Color3.fromHex("5E8FB0")

local R01 = {}

R01.id = "R01"
R01.name = "Frost"

-- Slow mark lifetime: the server's SlowUntil remainder in seconds when the caller knows it, else the sheet's 2.5 s.
function R01.statusMs(slowSeconds: number?): number
	local s = if type(slowSeconds) == "number" and slowSeconds > 0 then slowSeconds else 2.5
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 10000)
end

-- Freeze shell length: the server's freeze seconds when known (FrozenUntil), else the sheet's 0.6 s.
function R01.freezeMs(freezeSeconds: number?): number
	local s = if type(freezeSeconds) == "number" and freezeSeconds > 0 then freezeSeconds else 0.6
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 2000)
end

R01.travel = {
	speed = 150, -- ProjectileFlight.Speed.R01; used only when the server stamp is missing
	emitters = {
		{ -- crystal body glow riding the shot
			kind = "emitter",
			texture = "implosion",
			color = { { 0, ICE }, { 0.4, CORE }, { 1, GLOW } },
			rate = 24,
			lifetime = { 0.1, 0.14 },
			size = { { 0, 0.55 }, { 1, 0.2 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- long tapered cyan streak: cold embers left behind
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, CORE }, { 0.5, GLOW }, { 1, DEEP } },
			rate = 40,
			lifetime = { 0.2, 0.3 },
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 0.7, 0.5 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 25,
			rotation = { 0, 360 },
			spark = true,
			low = "halve",
		},
	},
	core = { color = ICE, size = 0.4 }, -- neon fallback if the carrier cannot be borrowed
	trail = { color = CORE, width = 0.4, lifetime = 0.2, lightEmission = 0.8, transparency = 0.5, low = "skip" },
}

R01.launch = {
	layers = {
		gather = { -- anticipation: cold glow collapsing onto the die
			kind = "emitter",
			texture = "implosion",
			color = { { 0, CORE }, { 1, GLOW } },
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 1.4 }, { 1, 0.2 } },
			transparency = { { 0, 0.6 }, { 1, 1 } },
			low = "skip",
		},
		flecks = { -- ice flecks thrown with the shot
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, ICE }, { 1, CORE } },
			burst = 3,
			lifetime = 0.15,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 35,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 40, layer = "flecks" } },
}

R01.impact = {
	layers = {
		core = { -- impact frame: brightest, 50 ms
			kind = "emitter",
			texture = "implosion",
			color = { { 0, ICE }, { 0.4, CORE }, { 1, GLOW } },
			burst = 1,
			lifetime = 0.05,
			size = { { 0, 0.5 }, { 0.3, 1.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		spikes = { -- 1 big centre spike + 4 smaller fanned spikes: sparkles quads at different angles
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, ICE }, { 0.35, CORE }, { 1, GLOW } },
			burst = 5,
			lifetime = 0.15,
			size = { { 0, 0.5 }, { 0.5, 1.9 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.6, 0.2 }, { 1, 1 } },
			rotation = { -70, 70 },
			speed = { 0, 1.5 },
			spread = 60,
			flash = true,
		},
		glow = { -- frost glow: expands ~100 ms, gone at 300 ms (sheet)
			kind = "emitter",
			texture = "implosion",
			color = { { 0, CORE }, { 0.3, GLOW }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.9 }, { 0.3, 2.8 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.35, 0.45 }, { 1, 1 } },
			flash = true,
		},
		shards = { -- 5-6 flying shards, cooling as they go
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, ICE }, { 0.4, CORE }, { 1, DEEP } },
			burst = 6,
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
		mist = { -- dark-ish cold vapour base so the cyan reads on bright ground
			kind = "emitter",
			texture = "darkSmoke",
			color = { { 0, MIST_A }, { 1, MIST_B } },
			burst = 2,
			lifetime = { 0.4, 0.45 },
			size = { { 0, 0.5 }, { 0.5, 1.6 }, { 1, 0 } },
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
		{ t = 0, layer = "spikes" },
		{ t = 0, layer = "glow" },
		{ t = 30, layer = "shards" },
		{ t = 60, layer = "mist" },
	},
}

-- Freeze (every 8th hit, non-boss): play with ctx.enemy and ctx.freezeMs = R01.freezeMs(server seconds). The shell
-- is a pooled Highlight on the enemy plus emitters at ctx.cf; plays on top of the normal impact.
R01.proc = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, ICE }, { 0.4, CORE }, { 1, GLOW } },
			burst = 1,
			lifetime = 0.06,
			size = { { 0, 0.8 }, { 0.3, 2.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } },
			flash = true,
		},
		shell = { -- translucent ice envelope: pops in 100 ms, holds, fades with the freeze
			kind = "highlight",
			color = CORE,
			outlineColor = ICE,
			dur = 600,
			fill = { { 0, 0.85 }, { 100, 0.55 }, { 450, 0.6 }, { 600, 1 } },
			outline = { { 0, 0.3 }, { 450, 0.4 }, { 600, 1 } },
			low = "skip",
		},
		crystals = { -- shell facets thrown out of the enemy
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, ICE }, { 0.4, CORE }, { 1, DEEP } },
			burst = 8,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.5 }, { 0.3, 1 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.7, 0.35 }, { 1, 1 } },
			speed = { 3, 8 },
			spread = 180,
			drag = 4,
			rotation = { 0, 360 },
			spark = true,
			low = "halve",
		},
		frostGlow = { -- cold bloom held over the freeze
			kind = "emitter",
			texture = "implosion",
			color = { { 0, CORE }, { 0.5, GLOW }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.6,
			size = { { 0, 1.2 }, { 0.2, 3.2 }, { 0.8, 3 }, { 1, 0 } },
			transparency = { { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		vapour = {
			kind = "emitter",
			texture = "darkSmoke",
			color = { { 0, MIST_A }, { 1, MIST_B } },
			burst = 3,
			lifetime = { 0.5, 0.6 },
			size = { { 0, 0.6 }, { 0.5, 1.8 }, { 1, 0 } },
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
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "shell" },
		{ t = 30, layer = "crystals" },
		{ t = 50, layer = "frostGlow" },
		{ t = 80, layer = "vapour" },
	},
}

-- Slow mark above the enemy; play with ctx.enemy and ctx.statusMs = R01.statusMs(server slow seconds). The only
-- mesh layer (see header).
R01.status = {
	layers = {
		snowflake = {
			kind = "status",
			mesh = "Fx_Star6",
			roll = 0,
			color = CORE,
			size = 0.9,
			offset = 1.8, -- studs above the enemy part; confirm against real enemy heights in Studio
			flash = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "snowflake" } },
}

return R01
