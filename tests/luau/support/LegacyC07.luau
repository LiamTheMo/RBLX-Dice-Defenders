--!strict
-- C07 Spark, reworked to the emitter-style rule (R-044, A6_pro_vfx.md). Sheet C07-spark.png: yellow orb #FFF066
-- flies as `travel` (soft smear only); hit = soft round glow (white-ish centre -> larger -> faint wide, no star, no
-- ring). Chain (the server's boosted shot, never a literal 4th hit): one arc from the main enemy to ctx.chainTo
-- plus the same glow there at 60% (C07.extraHitCtx). No numbers shown; no merge, status or accent (study s1).
-- Tier T2. Dominant shape: one round glow; secondary (halo, sparks) < 40%. Hues: yellow, orange + near-white.
-- Mesh layers: NONE. Neon parts left: the `travel` orb (buildTravel has no emitter core) and the `beam` arc
-- (Beam is the only ribbon between two enemies); see fw_requests. Colour hot -> cool: white -> #FFF066 -> #FF8A00.
-- Low: gather/halo skipped, sparks halved; reduced motion drops sparks and keeps glows >= 0.4 transparency.
-- Untested look (needs Studio): glow read on bright ground, arc shape. Sizes for a 4-stud die; times in ms.

local CORE = Color3.fromHex("FFF066")
local WHITE = Color3.fromHex("FFFFEE")
local ARC = Color3.fromHex("FFD400")
local EDGE = Color3.fromHex("FF8A00")
local GLOW = Color3.fromHex("FFE58A")

local C07 = {}

C07.id = "C07"
C07.name = "Spark"

C07.EXTRA_SCALE = 0.6 -- sheet: the chained hit is softer/smaller; server chainMul is 0.6

-- Chain cue: the server's boosted flag AND a second enemy part (ctx.chainTo). Without chainTo nothing is drawn.
function C07.chainWanted(ctx: any): boolean
	return ctx ~= nil and ctx.boosted == true and ctx.chainTo ~= nil
end

-- ctx for the second-target hit: play C07.impact there with this cf/dieSize (the glow shrinks with dieSize).
function C07.extraHitCtx(ctx: any, chainCf: CFrame): any
	local extra = table.clone(ctx)
	extra.cf = chainCf
	extra.dieSize = (ctx.dieSize or 4) * C07.EXTRA_SCALE
	extra.ageMs = (ctx.ageMs or 0) + 120 -- the arc takes ~120 ms to arrive
	return extra
end

C07.travel = {
	speed = 160, -- ProjectileFlight.Speed.C07; used only when the server stamp is missing
	core = { color = CORE, size = 0.5 },
	glow = { color = WHITE, size = 0.9, transparency = 0.6 },
	trail = { color = CORE, width = 0.35, lifetime = 0.1, lightEmission = 0.8, transparency = 0.6, low = "skip" }, -- the smear
}

C07.launch = {
	layers = {
		gather = { -- anticipation: soft disc collapsing onto the die (60 ms)
			kind = "emitter",
			texture = "implosion",
			color = { { 0, GLOW }, { 1, CORE } },
			burst = 1,
			lifetime = 0.06,
			size = { { 0, 1.4 }, { 1, 0.3 } },
			transparency = { { 0, 0.6 }, { 1, 1 } },
			low = "skip",
		},
		muzzle = { -- the orb leaves the die: small bright dot
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.5, CORE }, { 1, ARC } },
			burst = 1,
			lifetime = 0.08,
			size = { { 0, 0.4 }, { 0.4, 1 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 30, layer = "muzzle" } },
}

-- Hit phases (ms from the hit): anticipation = the flight; impact = core flash 60 ms (brightest), round glow
-- 0-300 (0.7 -> 1.6 at +100 -> 2.0 faint), wide halo 30-330, ember sparks 30-330 (follow-through). No star, no ring.
C07.impact = {
	layers = {
		core = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, CORE }, { 1, ARC } },
			burst = 1,
			lifetime = 0.06,
			size = { { 0, 0.5 }, { 0.5, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		glow = { -- the sheet's round glow: white-ish centre -> yellow -> orange edge
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.33, CORE }, { 1, EDGE } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.7 }, { 0.33, 1.6 }, { 0.9, 2 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 0.33, 0.35 }, { 1, 1 } },
			flash = true,
		},
		halo = { -- faint wide fade, darker so it reads on bright ground
			kind = "emitter",
			texture = "implosion",
			color = { { 0, ARC }, { 1, EDGE } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1 }, { 0.6, 2.2 }, { 1, 0 } },
			transparency = { { 0, 0.6 }, { 1, 1 } },
			lightEmission = 0.4,
			flash = true,
			low = "skip",
		},
		sparks = { -- ember tail: tiny yellow dots cooling to orange
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.4, CORE }, { 1, EDGE } },
			burst = 5,
			lifetime = { 0.2, 0.3 },
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 8, 16 },
			spread = 180,
			drag = 5,
			spark = true,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "glow" },
		{ t = 30, layer = "halo" },
		{ t = 30, layer = "sparks" },
	},
}

-- Chain arc: beam between ctx.from (main enemy part) and ctx.to (= ctx.chainTo part). Straight ribbon: the
-- framework beam has no curve, so the sheet's bent arrow is approximated (see fw_requests).
C07.proc = {
	layers = {
		fork = { -- crackle where the arc leaves the main enemy
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 1, ARC } },
			burst = 4,
			lifetime = { 0.1, 0.18 },
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 10, 18 },
			spread = 180,
			drag = 6,
			spark = true,
			low = "skip",
		},
		arc = {
			kind = "beam",
			dur = 150,
			color = ARC,
			width = { { 0, 0.3 }, { 150, 0.05 } },
			lightEmission = 1,
			transparency = 0.15,
		},
	},
	timeline = { { t = 0, layer = "arc" }, { t = 0, layer = "fork" } },
}

return C07
