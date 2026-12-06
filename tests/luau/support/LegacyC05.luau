--!strict
-- C05 Longshot, REWORKED to the particle-emitter rule (R-044, research A6). Source: _RD/dice/C05/study.md section 6,
-- sheet C05-longshot.png. Stationary, no status, no merge, no accent, no text (server Brute/Boss slow is not shown, R-011).
-- Dominant shape: one lime sniper orb with a white core, tight and clean (the sheet's whole identity). Secondary: ring
-- under the target (<= 40% of the read). Hues: lime #66FF33 + white, dark lime for the fade (2 + neutral).
-- Mesh layers: NONE. travel is the framework's projectile (Fx_Orb mesh core + glow, short lime Trail): an emitter
-- core is not available inside `travel` (fw_requests C05).
-- Phases (ms; every one-shot < 1.2 s, all Lifetimes <= 0.7 s):
--   pre     target-acquired ring: vortex-outline ring, spinning, settles 3.2 -> 2.4, caller cancels it at launch.
--   launch  anticipation 0-80 soft lime charge bloom grows on the die; at 60 white muzzle star + 5 forward sparks
--           (lime -> dark).
--   impact  0 white core flash (1-2 frames, brightest); +30 big soft lime glow (white -> lime -> dark green);
--           0 sparks (8, drag, hot -> dark); +40 flat shock ring (two stacked, faint texture); +60 4 drifting
--           embers (follow-through, gone by ~700). Sheet's 300 ms read is the glow + ring; the embers are the tail.
-- Tiers: T1 everything; T2 (Low) halves sparks/ring, skips embers, glow, charge and muzzle sparks; reduced motion
-- drops `spark` layers and keeps flashes >= 0.4 transparency. Sizes authored for a 4-stud die. Needs Studio for the look.

local LIME = Color3.fromHex("66FF33")
local WHITE = Color3.fromHex("FFFFFF")
local DARK = Color3.fromHex("1F6B14") -- dark lime end of the hue shift

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.4, mid }, { 1, to } }
end

local C05 = {}

C05.id = "C05"
C05.name = "Longshot"

C05.travel = {
	speed = 165, -- ProjectileFlight.Speed.C05; used only when the server stamp is missing
	core = { color = WHITE, size = 0.25 },
	glow = { color = LIME, size = 0.5, transparency = 0.25 }, -- the opaque orb would hide the white core
	trail = { color = LIME, width = 0.2, lifetime = 0.12, lightEmission = 1, transparency = 0.5 }, -- sheet's faint smear
}

C05.pre = {
	layers = {
		mark = {
			kind = "emitter",
			texture = "vortex",
			color = LIME,
			burst = 1,
			lifetime = 0.8,
			size = { { 0, 3.2 }, { 0.25, 2.4 }, { 1, 2.4 } }, -- settles onto the target
			transparency = { { 0, 0.6 }, { 0.25, 0.25 }, { 0.85, 0.35 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = 45,
			orientation = "FacingCamera",
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "mark" } },
}

C05.launch = {
	layers = {
		charge = {
			kind = "emitter",
			texture = "implosion",
			color = LIME,
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 0.2 }, { 1, 0.9 } }, -- anticipation: swell
			transparency = { { 0, 0.7 }, { 0.8, 0.3 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		star = {
			kind = "emitter",
			texture = "sparkles",
			color = WHITE,
			burst = 1,
			lifetime = 0.07,
			size = { { 0, 0.6 }, { 1, 1.1 } },
			transparency = { { 0, 0.05 }, { 1, 1 } },
			rotation = { 0, 90 },
			flash = true,
		},
		jet = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LIME, DARK),
			burst = 5,
			lifetime = { 0.12, 0.2 },
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 14, 22 },
			spread = 14,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "charge" },
		{ t = 60, layer = "star" },
		{ t = 60, layer = "jet" },
	},
}

C05.impact = {
	layers = {
		core = {
			kind = "emitter",
			texture = "implosion",
			color = WHITE,
			burst = 1,
			lifetime = 0.06,
			size = { { 0, 1.0 }, { 1, 1.8 } },
			transparency = { { 0, 0.02 }, { 1, 1 } },
			flash = true,
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, LIME, DARK),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.6 }, { 0.33, 3.2 }, { 1, 3.4 } },
			transparency = { { 0, 0.35 }, { 0.33, 0.4 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, LIME, DARK),
			burst = 8,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 14, 22 },
			spread = 180,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(WHITE, LIME, DARK),
			burst = 2, -- stacked: the texture alpha is only ~87/255
			lifetime = 0.3,
			size = { { 0, 0.5 }, { 1, 2.6 } },
			transparency = { { 0, 0.1 }, { 0.4, 0.3 }, { 1, 1 } },
			speed = 0.01, -- VelocityPerpendicular needs a non-zero speed to lie flat
			orientation = "VelocityPerpendicular",
			flash = true,
		},
		embers = {
			kind = "emitter",
			texture = "fireSparks",
			color = fade(LIME, LIME, DARK),
			burst = 4,
			lifetime = { 0.5, 0.7 },
			size = { { 0, 0.3 }, { 0.5, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 2, 4 },
			spread = 40,
			accel = Vector3.new(0, 2, 0),
			lightEmission = 0.7,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "sparks" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "ring" },
		{ t = 60, layer = "embers" },
	},
}

return C05
