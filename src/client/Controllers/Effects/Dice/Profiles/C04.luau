--!strict
-- C04 Twinshot, reworked to the R-044 emitter style (A6_pro_vfx.md; source _RD/dice/C04/study.md section 6, sheet
-- C04-twinshot.png). Two tiny ivory orbs; the server sends one shot record per orb (lane +-1), `travel` is ONE orb.
-- Dominant shape: soft round blob (white core, violet halo); secondary: sparks (< 40% of area). Hues: ivory/white
-- neutral + violet #8B4DFF (+ pink #D58BFF as the mid hue shift only). No status, merge, accent or text: the sheet
-- and study list none, nothing numeric is shown.
-- Mesh/beam layers: NONE. The only non-emitter part is the `travel` orb (Fx_Orb 0.45): `travel` cannot be an
-- emitter in the current framework (fw_requests: emitter-glow travel); its glow/ember trail are the pooled
-- Part/Trail the framework provides, both dropped on Low.
-- Phases (ms; launch from the shot, impact from the hit, ONE play per target = 2 hits):
--   launch  anticipation 0-80 gather motes at the die | impact 80 soft puff + 2 tiny sparks | follow 80-200 fade
--   impact  anticipation 0 (the orb arrives) | impact 0-70 core flash (<= 3 frames) + halo | burst 30 sparks |
--           follow-through 40-560 dark violet puff (bright-ground base) + 4 drifting violet embers
-- Tiers: T1 full; T2 (Low/phone) halves sparks, drops gather/smoke/embers/halo/glow/trail; reduced motion also
-- drops every `spark` layer and keeps `flash` layers at transparency >= 0.4. Sizes authored for a 4-stud die.

local IVORY = Color3.fromHex("F9EDD7")
local WHITE = Color3.fromHex("FFFFFF")
local VIOLET = Color3.fromHex("8B4DFF") -- sheet Icon Accent (R-007: sheet hex wins over Display.Color)
local PINK = Color3.fromHex("D58BFF") -- halo mid hue shift, study [inferred]
local DEEP = Color3.fromHex("3A1580") -- darker, shifted edge of the ramp

local function ramp(a: Color3, b: Color3, c: Color3): { { any } }
	return { { 0, a }, { 0.35, b }, { 1, c } }
end

local C04 = {}

C04.id = "C04"
C04.name = "Twinshot"

C04.travel = {
	speed = 155, -- ProjectileFlight.Speed.C04; used only when the server stamp is missing
	core = { color = IVORY, size = 0.45 },
	glow = { color = VIOLET, size = 0.9, transparency = 0.7, low = "skip" }, -- faint violet bloom behind the orb
	trail = { color = VIOLET, width = 0.16, lifetime = 0.14, lightEmission = 1, transparency = 0.5, low = "skip" },
	fadeIn = 0.4,
}

C04.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = ramp(IVORY, PINK, VIOLET),
			burst = 6,
			lifetime = 0.09,
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			speed = { -7, -4 }, -- negative: motes close in on the die (charge)
			spread = 180,
			spark = true,
			low = "skip",
		},
		puff = {
			kind = "emitter",
			texture = "implosion",
			color = ramp(WHITE, IVORY, VIOLET),
			burst = 2, -- one soft puff per orb
			lifetime = 0.12,
			size = { { 0, 0.3 }, { 0.4, 0.9 }, { 1, 0.2 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = ramp(IVORY, PINK, DEEP),
			burst = 4,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 14 },
			spread = 25,
			drag = 5,
			orientation = "VelocityParallel",
			squash = -0.6,
			spark = true,
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 80, layer = "puff" },
		{ t = 80, layer = "sparks" },
	},
}

C04.impact = {
	layers = {
		core = {
			kind = "emitter",
			texture = "implosion",
			color = ramp(WHITE, WHITE, IVORY),
			burst = 1,
			lifetime = 0.07, -- 1-3 frames at peak, the brightest element
			size = { { 0, 0.7 }, { 0.4, 1.4 }, { 1, 0.4 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.15 }, { 1, 1 } },
			flash = true,
		},
		halo = {
			kind = "emitter",
			texture = "implosion",
			color = ramp(PINK, VIOLET, DEEP), -- hot to cool, hue shifts
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.8 }, { 0.35, 2.4 }, { 1, 1.4 } }, -- quadOut-ish expand, gone by +300 ms
			transparency = { { 0, 0.35 }, { 0.35, 0.5 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = ramp(IVORY, VIOLET, DEEP),
			burst = 8,
			lifetime = { 0.2, 0.4 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 12, 22 },
			spread = 180,
			drag = 6,
			orientation = "VelocityParallel",
			squash = -0.6,
			spark = true,
		},
		smoke = {
			kind = "emitter",
			texture = "smoke",
			color = ramp(VIOLET, DEEP, DEEP), -- dark base so the glow never washes out on a light tile
			burst = 3,
			lifetime = { 0.4, 0.5 },
			size = { { 0, 0.5 }, { 1, 1.6 } },
			transparency = { { 0, 0.6 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 180,
			lightEmission = 0.1,
			spark = true,
			low = "skip",
		},
		embers = {
			kind = "emitter",
			texture = "fireSparks",
			color = ramp(PINK, VIOLET, DEEP),
			burst = 4,
			lifetime = { 0.45, 0.55 },
			size = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 1, 2.5 },
			spread = 60,
			accel = Vector3.new(0, 1.5, 0),
			lightEmission = 0.7,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "halo" },
		{ t = 30, layer = "sparks" },
		{ t = 40, layer = "smoke" },
		{ t = 70, layer = "embers" },
	},
}

return C04
