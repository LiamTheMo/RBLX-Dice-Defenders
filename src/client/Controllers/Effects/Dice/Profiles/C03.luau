--!strict
-- C03 Hammer, reworked to the R-044 emitter-style rule (A6_pro_vfx.md). Source: _RD/dice/C03/study.md section 6,
-- sheet C03-hammer.png, rulings R-009. Tier T2 (Common, hits every 1.8 s). Dominant shape: a heavy radial SPIKE
-- burst (fast streaks), secondary: ground ring (<= 40% of area). Hues: amber #FFC34D, orange #F57C00, neutral
-- near-white hub #FFE9B0 (sheet hex per R-017/R-026/R-027). Hot -> saturated -> dark orange over every life.
-- Phases (ms): anticipation = launch charge 0-110 (gather glow shrinks, ease-in); launch pop 110-230;
-- impact = hit flash 0-80 (core, brightest, 1-3 frames) + body burst 0-300 + ring 100-460;
-- follow-through = dust 60-560, embers 80-800. Total one-shot <= 0.9 s.
-- Meshes: only the `travel` core/glow (Layers.buildTravel can fly nothing else; request in fw_requests.md) -
-- every hit/launch/proc layer is a ParticleEmitter. Built-in textures only. Launch and impact sizes are authored
-- for a 4-stud die; the "+N%" text comes from the server's armored multiplier (ctx.vsMult), never the sheet's 12.
-- Bright-ground: dust layer is dark brown, LightEmission 0, under the additive glow; ring/glow stay <= 4.5 studs.
-- Low tier: dust, ring, embers skipped, others halved. Reduced motion: spark layers dropped, flashes >= 0.4 transparent.

local AMBER = Color3.fromHex("FFC34D")
local ORANGE = Color3.fromHex("F57C00")
local HUB = Color3.fromHex("FFE9B0")
local DEEP = Color3.fromHex("A94A05") -- orange darkened ~45%, hue shifted red
local DUST = Color3.fromHex("6B4A2B")

local C03 = {}

C03.id = "C03"
C03.name = "Hammer"

-- "+N%" from the server's armored multiplier (ctx.vsMult); nil when the hit was not armored / had no bonus.
function C03.bonusText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	return ("+%d%%"):format(math.floor((mult - 1) * 100 + 0.5))
end

-- Projectile: amber orb with a soft rim glow and a motion streak (the orb is the only mesh; see header).
C03.travel = {
	speed = 145,
	core = { color = AMBER, size = 0.9 },
	glow = { color = HUB, size = 1.6, transparency = 0.65 },
	trail = { color = AMBER, width = 1.3, lifetime = 0.3, lightEmission = 1, transparency = 0.35 },
}

C03.launch = {
	layers = {
		charge = { -- anticipation: warm glow gathers inward (size shrinks), ease-in
			kind = "emitter",
			texture = "implosion",
			color = { { 0, ORANGE }, { 1, AMBER } },
			burst = 1,
			lifetime = 0.11,
			size = { { 0, 2.0 }, { 0.6, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0.8 }, { 0.8, 0.3 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		pop = { -- release: 1-2 frame near-white flare
			kind = "emitter",
			texture = "flare",
			color = { { 0, HUB }, { 0.4, AMBER }, { 1, ORANGE } },
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 0.8 }, { 0.2, 1.9 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
		ticks = {
			kind = "emitter",
			texture = "square",
			color = { { 0, AMBER }, { 1, DEEP } },
			burst = 3,
			lifetime = 0.1,
			size = { { 0, 0.4 }, { 0.7, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 1, 2 },
			spread = 40,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "charge" },
		{ t = 110, layer = "pop" },
		{ t = 110, layer = "ticks" },
	},
}

C03.impact = {
	layers = {
		core = { -- impact flash, brightest, ~3 frames
			kind = "emitter",
			texture = "implosion",
			color = { { 0, HUB }, { 1, AMBER } },
			burst = 1,
			lifetime = 0.08,
			size = { { 0, 0.8 }, { 0.3, 2.6 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.4, 0.2 }, { 1, 1 } },
			flash = true,
		},
		glow = { -- saturated bloom, hot -> saturated -> dark
			kind = "emitter",
			texture = "implosion",
			color = { { 0, HUB }, { 0.3, AMBER }, { 1, DEEP } },
			burst = 2,
			lifetime = 0.3,
			at = 0.02,
			size = { { 0, 0.6 }, { 0.3, 2.2 }, { 1, 0 } },
			transparency = { { 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 } },
			flash = true,
		},
		burst = { -- dominant shape: heavy radial spikes, streaks stretched along travel
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, HUB }, { 0.3, AMBER }, { 1, ORANGE } },
			burst = 12,
			lifetime = { 0.2, 0.3 },
			size = { { 0, 0.9 }, { 0.6, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			squash = -0.8,
			speed = { 18, 28 },
			drag = 6,
			spread = 180,
			orientation = "VelocityParallel",
			low = "halve",
		},
		ring = { -- ground shock, lies flat (VelocityPerpendicular, near-zero speed); two stacked, texture is faint
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, AMBER }, { 0.6, ORANGE }, { 1, DEEP } },
			burst = 2,
			lifetime = 0.35,
			at = 0.1,
			size = { { 0, 0.9 }, { 0.6, 4.2 }, { 0.95, 4.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			flash = true,
			low = "skip",
		},
		dust = { -- weight + dark base under the additive layers
			kind = "emitter",
			texture = "darkSmoke",
			color = DUST,
			burst = 3,
			lifetime = 0.5,
			at = 0.06,
			size = { { 0, 0.5 }, { 0.5, 1.4 }, { 1, 0 } },
			transparency = { { 0, 0.55 }, { 0.3, 0.6 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -60, 60 },
			speed = { 2, 4 },
			spread = 180,
			lightEmission = 0,
			low = "skip",
		},
		embers = { -- follow-through: fast sparks that slow (drag) and linger as a drifting ember tail
			kind = "emitter",
			texture = "fireSparks",
			color = { { 0, AMBER }, { 1, DEEP } },
			burst = 8,
			lifetime = { 0.5, 0.72 },
			at = 0.08,
			size = { { 0, 0.5 }, { 0.5, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 4, 14 },
			drag = 3,
			accel = Vector3.new(0, 1.5, 0),
			spread = 180,
			spark = true,
			low = "skip",
		},
		bonus = {
			kind = "text",
			dur = 200,
			color = AMBER,
			format = function(ctx: any): string?
				return C03.bonusText(ctx.vsMult)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "burst" },
		{ t = 0, layer = "bonus" },
		{ t = 20, layer = "glow" },
		{ t = 60, layer = "dust" },
		{ t = 80, layer = "embers" },
		{ t = 100, layer = "ring" },
	},
}

-- Armored trigger (play in addition to impact when the server's armored bonus applied): a short upward chevron
-- spray, the sheet's "shield + up-arrow" cue; the "+N%" label stays in impact so it is never doubled.
C03.proc = {
	layers = {
		arrow = {
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, HUB }, { 0.4, AMBER }, { 1, ORANGE } },
			burst = 3,
			lifetime = 0.28,
			size = { { 0, 0.6 }, { 0.6, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			squash = -0.9,
			speed = { 6, 9 },
			drag = 2,
			spread = 12,
			orientation = "VelocityParallel",
			low = "halve",
		},
		shield = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, AMBER }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.3,
			at = 0.05,
			size = { { 0, 0.4 }, { 0.4, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "arrow" },
		{ t = 50, layer = "shield" },
	},
}

return C03
