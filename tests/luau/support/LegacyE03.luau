--!strict
-- E03 Gravity, particle-emitter style (R-044, A6_pro_vfx.md). Source: _RD/dice/E03/study.md section 6 + sheet
-- E03-gravity.png. Projectile = Gravity Orb (violet shell #7A3BFF, lilac core, ~3 speed lines); hit (t=0) = A core
-- burst, B 2 ground ripple rings (3.0 / 5.0 studs), C residual glow (+100 ms expanding, +300 ms gone). The sheet shows
-- NO hit shards (study finding 4): none here. Merge: none (sheet "Merge: None").
-- Pull (server, every 7 s, up to 5 enemies): E03.proc = ONE vortex, 1.2 s (client-only PULL_FX; the server only
-- stamps PullIds/PullUntil). Boss slow (server 0.35 for 1.5 s): E03.status = stopwatch badge + streaks over the boss.
-- Colours (R-017 labels): body #4B0EA8, accent #7A3BFF, planet/moon #E5C8FF; study: trail #C67AFF, flash #F5E8FF.
-- Hot -> cool: white-lilac -> #C67AFF -> #7A3BFF -> #3A0C7A. Hues: violet + lilac, white neutral.
-- Dominant shape: the vortex / ripple ring (control = spiral per A6); flash, motes and streaks <= 40%.
-- SMOOTH SPIRAL (moderation, study section 8): the vortex is the existing Gravity_Vortex mesh (one continuous spiral,
-- about 3 turns, built that way). Never four arms, never a 4-way burst: no emitter here arranges arms; the turning
-- motion comes from ONE rotating dotted ring (one sign of rotSpeed) plus inward motes.
-- Mesh layers (an emitter cannot draw a spiral: no spiral texture exists): proc vortex (Gravity_Vortex, flat) and
-- the boss stopwatch (Chrono_Ring + Chrono_Hands status marks, no clock texture exists). A mesh `spin` option would
-- let the spiral itself turn (fw_requests.md E03).
-- Phases: launch (gather 0-100, flare), travel (core + glow + 3 speed-line streaks), impact, proc, status.
-- Tiers: T1 impact/pull; T2 (Low) halves sparks, skips gather/glow/motes/highlight; reduced motion drops `spark` and
-- keeps flashes >= 0.4 transparency. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract (all additive/client-only, no number changes):
--  * pull: for each id in Timers PullIds, Dice.Play("E03","proc",{cf=enemy ground point}) once; ctx.ageMs catches up.
--    Lane speed lines are optional and left out (a single cf cannot give the lane direction).
--  * boss slow: while the boss is slowed Dice.Play("E03","status",{cf=bossPos, enemy=part, statusMs=1500}).
-- Nothing here changes damage or timing.

local ACCENT = Color3.fromHex("7A3BFF")
local TRAIL = Color3.fromHex("C67AFF")
local LIGHT = Color3.fromHex("E5C8FF")
local WHITE = Color3.fromHex("F5E8FF")
local DEEP = Color3.fromHex("3A0C7A")
local BASE = Color3.fromHex("4B0EA8")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local E03 = {}

E03.id = "E03"
E03.name = "Gravity"
E03.pullFxMs = 1200 -- Timers PULL_FX (client info)
E03.bossSlowMs = 1500 -- Config\Dice bossSlowFor; the caller passes ctx.statusMs

E03.travel = {
	speed = 80, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- A core: lilac disc inside the shell
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, LIGHT, TRAIL),
			rate = 22,
			lifetime = 0.12,
			size = { { 0, 0.7 }, { 1, 0.3 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- shell: violet round body of the orb
			kind = "emitter",
			texture = "core",
			color = fade(TRAIL, ACCENT, BASE),
			rate = 22,
			lifetime = 0.14,
			size = { { 0, 1.0 }, { 1, 0.5 } },
			transparency = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
			lightEmission = 0.8,
			lockedToPart = true,
		},
		{ -- soft glow halo
			kind = "emitter",
			texture = "implosion",
			color = fade(ACCENT, ACCENT, DEEP),
			rate = 14,
			lifetime = 0.22,
			size = { { 0, 1.8 }, { 1, 0.6 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- 3 speed lines behind the orb, left in the world (no Trail object)
			kind = "emitter",
			texture = "sparkles",
			color = fade(TRAIL, ACCENT, DEEP),
			rate = 36,
			lifetime = 0.2,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 12,
			squash = -0.8,
			orientation = "VelocityParallel",
			lightEmission = 0.8,
			spark = true,
			low = "halve",
		},
	},
	core = { color = ACCENT, size = 0.7 }, -- fallback only
}

-- Launch: anticipation 0-100 ms inward gather, then a small flare at the die.
E03.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TRAIL, ACCENT),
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
			color = fade(WHITE, TRAIL, ACCENT),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.3 }, { 1, 0.7 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Hit: 0 ms core flash, ripple rings 0-300 ms, residual glow +100 -> +300 ms. Brightest = core flash.
E03.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = ACCENT,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		core = { -- A core burst
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, TRAIL),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.8 }, { 0.5, 2.4 }, { 1, 1.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			flash = true,
		},
		ring1 = { -- B ripple, inner 3.0 studs
			kind = "emitter",
			texture = "shockwave",
			color = fade(TRAIL, TRAIL, ACCENT),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.6 }, { 0.35, 3.0 }, { 1, 3.4 } },
			transparency = { { 0, 0.25 }, { 0.5, 0.35 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			flash = true,
		},
		ring2 = { -- B ripple, outer 5.0 studs
			kind = "emitter",
			texture = "shockwave",
			color = fade(ACCENT, ACCENT, DEEP),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.0 }, { 0.35, 5.0 }, { 1, 5.6 } },
			transparency = { { 0, 0.35 }, { 0.5, 0.45 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			low = "skip",
		},
		glow = { -- C residual glow: soft violet disc, appears 100 ms, gone 300 ms
			kind = "emitter",
			texture = "implosion",
			color = fade(ACCENT, ACCENT, DEEP),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 2.2 }, { 1, 3.2 } },
			transparency = { { 0, 0.5 }, { 0.4, 0.55 }, { 1, 1 } },
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "ring1" },
		{ t = 0, layer = "ring2" },
		{ t = 100, layer = "glow" },
	},
}

-- Pull (one vortex under one enemy, 1.2 s): mesh grows 100 ms (quadOut feel), holds, shrinks over the last 200 ms.
-- The dotted ring turns one way only; motes fall inward (the pull); a lilac flash opens it.
E03.proc = {
	layers = {
		vortex = {
			kind = "mesh",
			mesh = "Gravity_Vortex",
			flat = true,
			color = ACCENT,
			dur = 1200,
			size = { { 0, 0.3 }, { 100, 1 }, { 1000, 1 }, { 1200, 0.25 } },
			transparency = { { 0, 0.35 }, { 100, 0.15 }, { 1000, 0.2 }, { 1200, 1 } },
		},
		turn = { -- one dotted ring rotating a single direction: reads as the spin
			kind = "emitter",
			texture = "vortex",
			color = fade(LIGHT, TRAIL, ACCENT),
			burst = 1,
			lifetime = 1.2,
			size = { { 0, 1.2 }, { 0.1, 4.0 }, { 0.85, 4.0 }, { 1, 1.4 } },
			transparency = { { 0, 0.5 }, { 0.1, 0.35 }, { 0.85, 0.45 }, { 1, 1 } },
			rotation = 0,
			rotSpeed = 300,
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			low = "skip",
		},
		core = { -- lilac eye of the spiral
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, LIGHT, TRAIL),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.6 }, { 0.4, 1.6 }, { 1, 1.0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
		motes = { -- fall toward the centre
			kind = "emitter",
			texture = "dot",
			color = fade(LIGHT, TRAIL, ACCENT),
			rate = 24,
			window = { 0.1, 0.9 },
			lifetime = 0.35,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 1, 1 } },
			speed = { 4, 6 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "vortex" },
		{ t = 0, layer = "turn" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "motes" },
	},
}

-- Boss slow badge (while slowed, ctx.statusMs = server 1.5 s): violet stopwatch over the boss + speed streaks.
E03.status = {
	layers = {
		face = {
			kind = "status",
			mesh = "Chrono_Ring",
			roll = 0,
			color = ACCENT,
			size = 1.0,
			offset = 2.2,
		},
		hands = {
			kind = "status",
			mesh = "Chrono_Hands",
			roll = 0,
			color = LIGHT,
			size = 0.25,
			offset = 2.2,
			low = "skip",
		},
		streaks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(TRAIL, ACCENT, DEEP),
			rate = 20,
			window = { 0, 1.5 },
			lifetime = 0.25,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } },
			speed = { 3, 6 },
			spread = 10,
			squash = -0.8,
			orientation = "VelocityParallel",
			lockedToPart = true,
			spark = true,
			low = "halve",
		},
	},
	timeline = { { t = 0, layer = "face" }, { t = 0, layer = "hands" }, { t = 0, layer = "streaks" } },
}

return E03
