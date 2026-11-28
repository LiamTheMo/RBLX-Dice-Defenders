--!strict
-- R02 Arc (Rare), emitter-style (R-044, A6_pro_vfx.md). Sheet R02-arc.png: violet cracked orb flies with a comet
-- trail; per target: Hit (0 ms) small cracked orb, Expand (+100 ms) spiky starburst, Fade (+300 ms) faint
-- cracked-orb ghost. Chain beams follow the SERVER ChainDistances (front enemy, then up to 2 enemies behind it),
-- never the sheet's three-way fan; the 90/40/20 numbers are never drawn (damage chips are the HUD's, from server values).
-- No merge, status or floating accent (study s1). Mesh layers: NONE (cracks = `flare` ray texture on an `implosion`
-- orb; spikes = squashed `dot` streaks). Neon parts left: the `travel` core fallback (used only if its emitters fail)
-- and the `beam` ribbons (only way to join two enemies). See fw_requests (jagged/curved beam).
-- Tier T2 (Rare: orb + rays + starburst; <= 6 emitters). Dominant shape: 8-point starburst with unequal spikes;
-- secondary (orb, ghost) < 40%. Hues: white-violet #F8E6FF, violet #D77BFF, deep #9A40FF/#4A0FB9.
-- Phases (ms): anticipation = launch gather + flight; impact = cracked orb 0-110 (brightest frame, white),
-- expand +100-300 (starburst + spikes), follow-through ghost +300-550. Hot -> cool: white -> #D77BFF -> #4A0FB9.
-- Low: gather/crack rays/ghost rays skipped, spikes halved; reduced motion drops spikes, keeps glows >= 0.4.
-- Untested look (needs Studio): `flare` rays reading as cracks, beam straightness, bright-ground read.

local WHITE = Color3.fromHex("F8E6FF")
local PALE = Color3.fromHex("E9D6FF")
local VIOLET = Color3.fromHex("D77BFF")
local RING = Color3.fromHex("9A40FF")
local DEEP = Color3.fromHex("4A0FB9")

local R02 = {}

R02.id = "R02"
R02.name = "Arc"

R02.MAX_CHAIN = 2 -- Abilities cascade: front enemy + up to 2 behind it, so 1..2 extra beams
R02.CHAIN_STEP_MS = 70 -- caller delay between successive chain segments / hits
R02.CHAIN_SCALE = { 1, 0.8, 0.65 } -- visual size of hit 1 (front), 2, 3; cosmetic only

-- One entry per chain segment present in the server record: { delayMs, hitScale }.
-- chainDistances = rec.ChainDistances (nil/empty: front hit only, no beams). The caller plays R02.proc with
-- from/to = (previous enemy part, next enemy part) after delayMs, then R02.impact at that enemy via hitCtx.
function R02.chainPlan(chainDistances: { number }?): { { delayMs: number, hitScale: number } }
	local out = {}
	local n = math.min(if chainDistances then #chainDistances else 0, R02.MAX_CHAIN)
	for i = 1, n do
		table.insert(out, { delayMs = i * R02.CHAIN_STEP_MS, hitScale = R02.CHAIN_SCALE[i + 1] })
	end
	return out
end

-- ctx for the impact at a chained enemy: smaller, at that enemy's position.
function R02.hitCtx(ctx: any, cf: CFrame, hitScale: number): any
	local c = table.clone(ctx)
	c.cf = cf
	c.dieSize = (ctx.dieSize or 4) * hitScale
	return c
end

-- Cracked orb: violet orb, ray "cracks", comet tail. Core is the neon fallback only.
R02.travel = {
	speed = 150, -- used only when the server Flight stamp is missing
	emitters = {
		{
			kind = "emitter", -- soft violet orb body
			texture = "implosion",
			color = { { 0, WHITE }, { 1, VIOLET } },
			rate = 20,
			lifetime = 0.22,
			size = { { 0, 0.95 }, { 1, 0 } },
			transparency = { { 0, 0.25 }, { 1, 1 } },
			lockedToPart = true,
		},
		{
			kind = "emitter", -- crack lines: rotating ray star over the orb
			texture = "flare",
			color = { { 0, WHITE }, { 1, VIOLET } },
			rate = 10,
			lifetime = 0.25,
			size = { { 0, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -140, 140 },
			lockedToPart = true,
			low = "skip",
		},
		{
			kind = "emitter", -- ember tail: hot -> violet -> deep
			texture = "dot",
			color = { { 0, WHITE }, { 0.4, VIOLET }, { 1, DEEP } },
			rate = 40,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 30,
			spark = true,
			low = "halve",
		},
	},
	core = { color = PALE, size = 0.48 },
	trail = { color = VIOLET, width = 0.4, lifetime = 0.18, lightEmission = 0.9, transparency = 0.35, low = "skip" },
}

R02.launch = {
	layers = {
		gather = { -- anticipation: motes closing onto the die
			kind = "emitter",
			texture = "dot",
			color = { { 0, VIOLET }, { 1, WHITE } },
			burst = 8,
			lifetime = 0.09,
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 6,
			spark = true,
			low = "skip",
		},
		muzzle = { -- the orb leaves the die
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 1, VIOLET } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.3 }, { 0.4, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 40, layer = "muzzle" } },
}

-- Per target (front hit and each chained hit). Stages from the sheet: Hit 0, Expand +100, Fade +300.
R02.impact = {
	layers = {
		orb = { -- stage 1: small cracked orb, white first frame = brightest
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, VIOLET }, { 1, RING } },
			burst = 1,
			lifetime = 0.11,
			size = { { 0, 0.6 }, { 0.5, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		crack = {
			kind = "emitter",
			texture = "flare",
			color = { { 0, WHITE }, { 1, VIOLET } },
			burst = 1,
			lifetime = 0.11,
			size = { { 0, 0.8 }, { 0.5, 1.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
			low = "skip",
		},
		burst = { -- stage 2: 8-point starburst
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.35, VIOLET }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.8 }, { 0.35, 2.2 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.25 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		spikes = { -- jagged bolt spikes: unequal squashed streaks, random angle
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.4, VIOLET }, { 1, RING } },
			burst = 5,
			lifetime = { 0.14, 0.22 },
			size = { { 0, 0.25 }, { 0.3, 1.7 }, { 1, 0 } },
			squash = 0.9,
			rotation = { 0, 360 },
			transparency = { { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } },
			spark = true,
			low = "halve",
		},
		ghost = { -- stage 3: faint translucent cracked-orb ghost, pale on dark base for bright ground
			kind = "emitter",
			texture = "implosion",
			color = { { 0, PALE }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.4 }, { 0.5, 2.4 }, { 1, 0 } },
			transparency = { { 0, 0.65 }, { 0.5, 0.8 }, { 1, 1 } },
			lightEmission = 0.5,
			flash = true,
		},
		ghostCrack = {
			kind = "emitter",
			texture = "flare",
			color = { { 0, PALE }, { 1, RING } },
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.2 }, { 0.5, 2.2 }, { 1, 0 } },
			transparency = { { 0, 0.7 }, { 0.5, 0.85 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "orb" },
		{ t = 0, layer = "crack" },
		{ t = 100, layer = "burst" },
		{ t = 100, layer = "spikes" },
		{ t = 300, layer = "ghost" },
		{ t = 300, layer = "ghostCrack" },
	},
}

-- One chain segment: beam from ctx.from (previous enemy part) to ctx.to (next). Straight ribbon, white core over
-- a violet glow; fork sparks at the start. Play once per R02.chainPlan entry. No text.
R02.proc = {
	layers = {
		glow = {
			kind = "beam",
			dur = 200,
			color = VIOLET,
			width = { { 0, 0.35 }, { 200, 0.05 } },
			lightEmission = 1,
			transparency = 0.3,
		},
		core = {
			kind = "beam",
			dur = 200,
			color = WHITE,
			width = { { 0, 0.12 }, { 200, 0.02 } },
			lightEmission = 1,
			transparency = 0.05,
		},
		fork = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.5, VIOLET }, { 1, DEEP } },
			burst = 5,
			lifetime = { 0.1, 0.2 },
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 10, 18 },
			spread = 180,
			drag = 6,
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "glow" }, { t = 0, layer = "core" }, { t = 0, layer = "fork" } },
}

return R02
