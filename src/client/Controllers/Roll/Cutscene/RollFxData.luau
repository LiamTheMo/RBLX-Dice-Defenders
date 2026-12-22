--!strict
-- Pure data and budgets behind RollFx: every effect of the roll cutscene as a recipe of particle layers, plus the peak-cost
-- check the spec runs against the hard budgets. Tier: "High" | "Low" (phones) | "Reduced" (reduced motion).
--
-- Layer: at "cup" (the glowing heart of the lotus) | "die" | "rim" (a source that circles the cup and aims at the die);
-- tex: FxCore.EMITTER_TEXTURES key; burst (particles at once) or rate (per second, until the effect stops); size / alpha: keys
-- { { t, value } } in design studs (x the station scale; grow: also x the stage); speed / pull / drag / spin / rot / spread /
-- orient / z / emission: the ParticleEmitter's own; white: mix of white into the stage's light; color: fixed instead;
-- low: also played on phones, at half the count.

local BossFxData = require(script.Parent.Parent.Parent.Effects.BossFxData)
local CutData = require(script.Parent.RollCutsceneData)

export type Tier = string
export type Cost = { trails: number, emitters: number, particles: number }

local FxData = {}

FxData.Budgets = table.freeze({
	High = table.freeze({ trails = 12, emitters = 18, particles = 190 }),
	Low = table.freeze({ trails = 3, emitters = 9, particles = 80 }),
	Reduced = table.freeze({ trails = 2, emitters = 0, particles = 0 }),
})
FxData.LIMITER = 3 -- of one kind at once: colours land 1.2 s apart and their last particles live up to 1.9 s

local FLAT = "VelocityPerpendicular" -- lies level: the source points up
local ALONG = "VelocityParallel"
local function twinkle(d: number): { { number } }
	return { { 0, 0 }, { 0.2, d }, { 1, 0 } }
end
local OUT = { { 0, 0 }, { 0.4, 0.25 }, { 1, 1 } } -- there at once, then fades
local SWELL = { { 0, 1 }, { 0.3, 0.2 }, { 0.7, 0.3 }, { 1, 1 } } -- fades in and out

FxData.Recipes = {
	-- a colour lands: a shockwave and a seal of light open in the lotus, a flat wave of air leaves the die
	pulse = {
		seconds = 1.1,
		layers = {
			{
				at = "cup",
				tex = "FxTex_Shockwave",
				low = true,
				burst = 1,
				life = 0.8,
				size = { { 0, 8 }, { 1, 34 } },
				grow = true,
				alpha = OUT,
				orient = FLAT,
			},
			{
				at = "cup",
				tex = "FxTex_SoftGlow",
				low = true,
				burst = 2,
				life = 0.7,
				size = { { 0, 14 }, { 1, 30 } },
				grow = true,
				alpha = { { 0, 0.2 }, { 1, 1 } },
				white = 0.35,
			},
			{
				at = "cup",
				tex = "FxTex_ArcCircle",
				burst = 1,
				life = 1.1,
				size = { { 0, 10 }, { 0.3, 24 }, { 1, 27 } },
				grow = true,
				alpha = SWELL,
				orient = FLAT,
				spin = 90,
			},
			{
				at = "die",
				tex = "FxTex_RingThick",
				burst = 1,
				life = 0.6,
				size = { { 0, 14 }, { 1, 62 } },
				grow = true,
				alpha = OUT,
				orient = FLAT,
				white = 0.3,
			},
		},
	},
	-- light drawn out of the lotus into the die for the whole climb
	wisps = {
		layers = {
			{
				at = "rim",
				tex = "FxTex_Sparkle4",
				low = true,
				rate = 15,
				life = { 0.9, 1.3 },
				size = twinkle(2),
				speed = { 12, 18 },
				spread = 8,
				white = 0.4,
			},
			{
				at = "rim",
				tex = "FxTex_StreakClean",
				rate = 12,
				life = 0.7,
				size = { { 0, 3 }, { 1, 1 } },
				alpha = SWELL,
				speed = 26,
				spread = 5,
				rot = 90,
				orient = ALONG,
				white = 0.3,
			},
		},
	},
	-- the comets are being swallowed: everything closes on the die
	implode = {
		seconds = 0.4,
		layers = {
			{
				at = "die",
				tex = "FxTex_Spiral",
				low = true,
				burst = 1,
				life = 0.35,
				size = { { 0, 52 }, { 1, 4 } },
				alpha = { { 0, 1 }, { 0.4, 0.2 }, { 1, 0 } },
				spin = -540,
				white = 0.2,
			},
			{
				at = "die",
				tex = "FxTex_Shockwave",
				burst = 1,
				life = 0.35,
				size = { { 0, 60 }, { 1, 8 } },
				alpha = { { 0, 1 }, { 1, 0.1 } },
			},
		},
	},
	-- and it bursts
	radial = {
		seconds = 1.2,
		layers = {
			{
				at = "die",
				tex = "FxTex_StarBurst",
				low = true,
				burst = 1,
				life = 0.45,
				size = { { 0, 14 }, { 0.3, 52 }, { 1, 60 } },
				alpha = OUT,
				spin = 60,
				white = 0.7,
			},
			{
				at = "die",
				tex = "FxTex_Shockwave",
				low = true,
				burst = 1,
				life = 0.6,
				size = { { 0, 12 }, { 1, 84 } },
				alpha = OUT,
			},
			{
				at = "die",
				tex = "FxTex_Sparkle4",
				low = true,
				burst = 26,
				life = { 0.5, 0.9 },
				size = twinkle(3.4),
				speed = { 24, 52 },
				spread = 180,
				drag = 2,
				white = 0.4,
			},
			{
				at = "die",
				tex = "FxTex_CrystalShard",
				burst = 14,
				life = { 0.7, 1.1 },
				size = { { 0, 2.6 }, { 0.7, 2.2 }, { 1, 0 } },
				alpha = { { 0, 0 }, { 1, 0 } },
				speed = { 20, 38 },
				spread = 180,
				drag = 1.2,
				pull = -22,
				spin = { -360, 360 },
				white = 0.25,
				emission = 0.6,
			},
			{
				at = "die",
				tex = "FxTex_RingThin",
				burst = 1,
				life = 0.75,
				size = { { 0, 10 }, { 1, 104 } },
				alpha = OUT,
				orient = FLAT,
				white = 0.5,
			},
		},
	},
	-- the camera rushes in: streaks of light fly past it
	rush = {
		seconds = 1.1,
		window = 0.6,
		layers = {
			{
				at = "die",
				tex = "FxTex_ThinStreak",
				low = true,
				rate = 60,
				life = 0.4,
				size = { { 0, 4 }, { 1, 12 } },
				alpha = SWELL,
				speed = { 60, 95 },
				spread = 180,
				rot = 90,
				orient = ALONG,
				white = 0.5,
			},
		},
	},
	-- a heartbeat in the dark: light is drawn in, cracks jump over the black die, a ring runs off
	beat = {
		seconds = 0.8,
		layers = {
			{
				at = "die",
				tex = "FxTex_Shockwave",
				low = true,
				burst = 1,
				life = 0.55,
				size = { { 0, 14 }, { 1, 70 } },
				alpha = OUT,
			},
			{
				at = "die",
				tex = "FxTex_RingThin",
				burst = 1,
				life = 0.75,
				size = { { 0, 6 }, { 1, 92 } },
				alpha = OUT,
				orient = FLAT,
				white = 0.3,
			},
			{
				at = "die",
				tex = "FxTex_Crack",
				low = true,
				burst = 4,
				life = { 0.25, 0.45 },
				size = { { 0, 20 }, { 1, 34 } },
				alpha = { { 0, 0 }, { 0.4, 0.1 }, { 1, 1 } },
				white = 0.35,
				z = 7,
			},
		},
	},
	-- the void before the break: rings run over the black water, sparks climb out of it, mist lies on it
	still = {
		seconds = 5,
		window = 3,
		layers = {
			{
				at = "cup",
				tex = "FxTex_Ripple",
				low = true,
				rate = 1.4,
				life = 2,
				size = { { 0, 4 }, { 1, 96 } },
				alpha = { { 0, 1 }, { 0.1, 0.3 }, { 1, 1 } },
				orient = FLAT,
			},
			{
				at = "cup",
				tex = "FxTex_Ember",
				low = true,
				rate = 14,
				life = { 1.4, 2 },
				size = twinkle(1.1),
				speed = { 9, 17 },
				spread = 68,
				white = 0.2,
			},
			{
				at = "cup",
				tex = "FxTex_Mist",
				rate = 3,
				life = { 1.4, 2 },
				size = { { 0, 20 }, { 1, 44 } },
				alpha = { { 0, 1 }, { 0.5, 0.86 }, { 1, 1 } },
				speed = { 6, 12 },
				spread = 88,
				spin = 12,
			},
		},
	},
	-- the black shell breaks
	shatter = {
		seconds = 1.5,
		layers = {
			{
				at = "die",
				tex = "FxTex_StarBurst",
				low = true,
				burst = 1,
				life = 0.4,
				size = { { 0, 20 }, { 0.3, 74 }, { 1, 84 } },
				alpha = OUT,
				spin = 40,
				white = 0.75,
			},
			{
				at = "die",
				tex = "FxTex_Shockwave",
				low = true,
				burst = 1,
				life = 0.7,
				size = { { 0, 12 }, { 1, 130 } },
				alpha = OUT,
				white = 0.3,
			},
			{
				at = "cup",
				tex = "FxTex_Shockwave",
				low = true,
				burst = 2,
				life = { 0.9, 1.4 },
				size = { { 0, 10 }, { 1, 190 } },
				alpha = OUT,
				orient = FLAT,
				white = 0.3,
			},
			{
				at = "die",
				tex = "FxTex_CrystalShard",
				burst = 24,
				life = { 0.8, 1.5 },
				size = { { 0, 2.4 }, { 0.7, 1.8 }, { 1, 0 } },
				alpha = { { 0, 0 }, { 1, 0 } },
				speed = { 26, 60 },
				spread = 180,
				drag = 2.4,
				spin = { -300, 300 },
				white = 0.3,
				emission = 0.7,
			},
			{
				at = "die",
				tex = "FxTex_ThinStreak",
				low = true,
				burst = 26,
				life = { 0.3, 0.55 },
				size = { { 0, 14 }, { 1, 4 } },
				alpha = OUT,
				speed = { 70, 130 },
				spread = 180,
				drag = 3,
				rot = 90,
				orient = ALONG,
				white = 0.55,
			},
		},
	},
	-- the die's own power stands up as a pillar
	crown = {
		seconds = 2.4,
		window = 1.2,
		layers = {
			{
				at = "die",
				tex = "FxTex_StarBurst",
				low = true,
				rate = 2.5,
				life = 1.1,
				size = { { 0, 50 }, { 1, 90 } },
				alpha = { { 0, 1 }, { 0.4, 0.6 }, { 1, 1 } },
				spin = 30,
				z = -14,
				white = 0.15,
			},
			{
				at = "cup",
				tex = "FxTex_StreakClean",
				low = true,
				rate = 22,
				life = { 0.6, 1 },
				size = { { 0, 3 }, { 1, 1.4 } },
				alpha = SWELL,
				speed = { 34, 60 },
				spread = 14,
				rot = 90,
				orient = ALONG,
				white = 0.4,
			},
			{
				at = "die",
				tex = "FxTex_Sparkle4",
				low = true,
				rate = 18,
				life = { 0.6, 1.1 },
				size = twinkle(3),
				speed = { 10, 24 },
				spread = 180,
				drag = 1.5,
				white = 0.6,
			},
		},
	},
}

-- What fills the air while a colour rules the die: water, lightning, sunlight, blossom, blood-dark smoke.
FxData.Auras = {
	{ -- Common: pale mist and glints
		{
			at = "die",
			tex = "FxTex_StarFine",
			rate = 4,
			life = 0.5,
			size = twinkle(9),
			speed = { 14, 24 },
			spread = 180,
		},
		{
			at = "cup",
			tex = "FxTex_Mist",
			low = true,
			rate = 2,
			life = 1.6,
			size = { { 0, 14 }, { 1, 26 } },
			alpha = { { 0, 1 }, { 0.5, 0.72 }, { 1, 1 } },
			speed = 4,
			spin = 20,
		},
	},
	{ -- Rare: bubbles rise, ripples run off the die
		{
			at = "cup",
			tex = "FxTex_Bubble",
			low = true,
			rate = 12,
			life = { 1, 1.6 },
			size = { { 0, 0.8 }, { 1, 3 } },
			alpha = { { 0, 1 }, { 0.2, 0.1 }, { 0.9, 0.2 }, { 1, 1 } },
			speed = { 10, 19 },
			spread = 24,
			white = 0.3,
		},
		{
			at = "die",
			tex = "FxTex_Ripple",
			rate = 3,
			life = 0.9,
			size = { { 0, 16 }, { 1, 50 } },
			alpha = { { 0, 1 }, { 0.2, 0.35 }, { 1, 1 } },
			orient = FLAT,
		},
	},
	{ -- Epic: lightning crawls over the die
		{
			at = "die",
			tex = "FxTex_Bolt",
			low = true,
			rate = 13,
			life = { 0.1, 0.18 },
			size = { { 0, 17 }, { 1, 20 } },
			alpha = { { 0, 0 }, { 1, 0.4 } },
			speed = { 30, 80 },
			spread = 180,
			white = 0.45,
			z = 6,
		},
		{
			at = "cup",
			tex = "FxTex_R02_Fork",
			rate = 8,
			life = 0.16,
			size = { { 0, 16 }, { 1, 19 } },
			alpha = { { 0, 0 }, { 1, 0.4 } },
			speed = { 30, 70 },
			spread = 70,
			white = 0.35,
			z = 2,
		},
	},
	{ -- Legendary: a slow sun behind the die, embers climbing
		{
			at = "die",
			tex = "FxTex_L03_Rays2",
			low = true,
			rate = 2,
			life = 1.4,
			size = { { 0, 44 }, { 1, 62 } },
			alpha = { { 0, 1 }, { 0.5, 0.35 }, { 1, 1 } },
			spin = 35,
			z = -11,
			white = 0.4,
		},
		{
			at = "cup",
			tex = "FxTex_Ember",
			rate = 18,
			life = { 1, 1.7 },
			size = twinkle(1.7),
			speed = { 12, 24 },
			spread = 28,
			drag = 0.4,
			white = 0.15,
		},
	},
	{ -- Mythic: a cyclone of blossom
		{
			at = "rim",
			tex = "FxTex_Leaf",
			low = true,
			rate = 20,
			life = { 1, 1.6 },
			size = { { 0, 0 }, { 0.15, 2 }, { 0.85, 1.8 }, { 1, 0 } },
			alpha = { { 0, 0 }, { 1, 0 } },
			speed = { 14, 24 },
			spread = 22,
			spin = { -260, 260 },
			white = 0.3,
			emission = 0.5,
		},
		{
			at = "die",
			tex = "FxTex_Spiral",
			rate = 1.6,
			life = 1.4,
			size = { { 0, 58 }, { 1, 36 } },
			alpha = { { 0, 1 }, { 0.5, 0.45 }, { 1, 1 } },
			spin = -130,
			z = -11,
		},
	},
	{ -- Secret: smoke pours over the lotus, cracks of red light
		{
			at = "cup",
			tex = "FxTex_Smoke1",
			low = true,
			rate = 12,
			life = { 1.3, 1.9 },
			size = { { 0, 8 }, { 1, 24 } },
			alpha = { { 0, 1 }, { 0.25, 0.15 }, { 1, 1 } },
			speed = { 4, 11 },
			spread = 75,
			spin = { -40, 40 },
			color = "#1C0508",
			emission = 0,
		},
		{
			at = "die",
			tex = "FxTex_Crack",
			rate = 5,
			life = 0.3,
			size = { { 0, 20 }, { 1, 30 } },
			alpha = { { 0, 0.1 }, { 1, 1 } },
			z = 6,
		},
	},
}

FxData.Column = { width = 7, grow = 8, height = 12, alpha = 0.35 } -- the beam from the lotus to just over the die, studs
FxData.Rim = { radius = 9, orbit = 0.9, maxMult = 6 } -- studs; rad/s at orbit multiplier 1, up to that multiplier
FxData.Flash = { seconds = 0.45, bloom = 0.8, bright = 0.08 } -- one soft spike at the burst (High only), never repeated
FxData.Tint = table.freeze({
	seconds = 0.6,
	rampFrom = 0.15,
	rampTo = 0.75,
	threshold = 1.1,
	size = 20,
	reducedMix = 0.10,
	saturationK = 0.1,
})

-- Stage row (1..5 climb, 6 Secret crimson) with its light as a Color3.
function FxData.Stage(i: number): any
	local s = CutData.Stages[math.clamp(i, 1, #CutData.Stages)]
	return {
		fx = Color3.fromHex(s.fx),
		brightness = s.brightness or 1,
		tintMix = s.tintMix or 0.26,
	}
end

function FxData.TintMix(i: number, reduced: boolean, low: boolean): number
	return if reduced or low then FxData.Tint.reducedMix else FxData.Stage(i).tintMix
end

-- Rate multiplier of the wisps for a stage (build beats x1.25 density).
function FxData.WispK(i: number, build: boolean?): number
	return (0.7 + 0.2 * i) * (if build then CutData.BuildBoost else 1)
end

-- Count helper shared with BossFx: none when reduced, ceil(half) on Low.
function FxData.Count(full: number, tier: Tier): number
	return BossFxData.Count(full, tier == "Low", tier == "Reduced")
end

function FxData.Plays(layer: any, tier: Tier): boolean
	return tier == "High" or tier == "Low" and layer.low == true
end

function FxData.MaxLife(layer: any): number
	return if type(layer.life) == "table" then layer.life[2] else layer.life
end

local function add(sum: Cost, layers: { any }, tier: Tier, k: number?)
	for _, l in layers do
		if FxData.Plays(l, tier) then
			sum.emitters += 1
			local n = if l.burst then l.burst else l.rate * (k or 1) * FxData.MaxLife(l)
			sum.particles += FxData.Count(math.ceil(n), tier)
		end
	end
end

-- Peak simultaneous cost of a rarity's fx list (with its comets) at a tier, sampled every 10 ms.
function FxData.PeakCost(rarity: string, tier: Tier): Cost
	local spec = CutData.Rarities[rarity]
	local R = FxData.Recipes :: any
	local peak = { trails = 0, emitters = 0, particles = 0 }
	for i = 0, math.ceil(spec.total / 0.01) do
		local tau = i * 0.01
		local sum = { trails = 0, emitters = 0, particles = 0 }
		local ruling: { any }? = nil -- latest stage / build / dark event, until trailsOut or cut
		local stage = 1
		for _, e in spec.fx do
			local t, kind = e[1], e[2]
			if t <= tau then
				if kind == "stage" or kind == "build" or kind == "dark" then
					ruling, stage = e, e[3]
				elseif kind == "trailsOut" or kind == "cut" then
					ruling = nil
				end
				local recipe = if kind == "stage" or kind == "build"
					then R.pulse
					elseif kind == "trailsOut" then R.rush
					else R[kind]
				if recipe and recipe.seconds and tau < t + recipe.seconds then
					add(sum, recipe.layers, tier)
				end
			end
		end
		if ruling then
			if ruling[2] ~= "dark" then
				add(sum, R.wisps.layers, tier, FxData.WispK(ruling[3], ruling[2] == "build"))
			end
			add(sum, FxData.Auras[ruling[3]], tier)
			local n = CutData.CometCount[tier][stage]
			sum.trails = if tier == "High" then n * 2 else n
		end
		for key, v in sum :: any do
			(peak :: any)[key] = math.max((peak :: any)[key], v)
		end
	end
	return peak
end

return table.freeze(FxData)
