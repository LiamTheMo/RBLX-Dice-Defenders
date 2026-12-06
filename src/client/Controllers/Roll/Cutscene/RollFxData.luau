--!strict
-- Pure data and budgets behind RollFx (KNOWLEDGE_A3 recipes, design.md section 5). Stage rows come from
-- RollCutsceneData; this module adds the recipe numbers, the per-tier cost of each recipe and the peak-cost check the
-- spec runs against the hard budgets. Tier: "High" | "Low" (phones) | "Reduced" (reduced motion).

local BossFxData = require(script.Parent.Parent.Parent.Effects.BossFxData)
local CutData = require(script.Parent.RollCutsceneData)

export type Tier = string
export type Cost = { meshParts: number, trails: number, emitters: number, particles: number }

local FxData = {}

FxData.Budgets = table.freeze({
	High = table.freeze({ meshParts = 12, trails = 6, emitters = 6, particles = 100 }),
	Low = table.freeze({ meshParts = 7, trails = 3, emitters = 4, particles = 50 }),
	Reduced = table.freeze({ meshParts = 2, trails = 0, emitters = 0, particles = 0 }),
})
FxData.LIMITER = 2

-- Pulse: ring 1 grows 8 -> to(stage) over `seconds`; High adds a second, wider ring `echo` s later from stage 2 (layered).
FxData.Pulse = table.freeze({
	seconds = 0.8,
	from = 8,
	to = 26,
	toPerStage = 0.12, -- to x (0.7 + toPerStage x stage): the platform pulse grows per stage
	base = 0.25,
	echo = 0.15,
	echoFrom = 2,
	glowBurst = 6,
	vortexRate = 8,
	vortexWindow = 0.6,
})
-- Sparkles: one emitter whose source orbits the platform rim (radius `rim`, sense never reverses) and aims at the die, so
-- the streams converge on it; the orbit rate follows the ring clock multiplier.
FxData.Sparkles = table.freeze({
	radius = 9,
	rim = 9,
	rateK = 13,
	rateMax = 40,
	life = { 1.2, 1.5 },
	speed = { 10, 15 },
	window = 3,
	orbit = 0.9, -- rad/s at multiplier 1
	orbitMaxMult = 6, -- the source orbit stops following the spin past this (peaks reach 13)
})
FxData.Trails = table.freeze({
	perRingHigh = 2,
	perRingLow = 1,
	carrierSize = 0.3,
	fadeK = 0.8,
	maxLife = 0.9,
	widen = 0.6,
	stretchK = 0.3,
})
FxData.Radial = table.freeze({
	seconds = 0.7,
	from = 10,
	to = 34,
	echo = 0.12, -- High: second ring this much later, 1.35x wider
	flashSeconds = 0.45, -- one soft bloom / brightness spike (High only), never repeated
	flashBloom = 0.8,
	flashBright = 0.08,
	starSeconds = 0.5,
	base = 0.2,
	flareLife = 0.45,
	starK = 16,
	starMax = 24,
	reducedOpacity = 0.6,
	reducedFade = 0.3,
})
FxData.Hoop = table.freeze({ thickness = 0.35, transparency = 0.3, seconds = CutData.Sweep.seconds })
FxData.Tint = table.freeze({
	seconds = 0.6,
	rampFrom = 0.15,
	rampTo = 0.75,
	threshold = 1.1,
	size = 20,
	reducedMix = 0.10,
	saturationK = 0.1,
})

-- Stage row (1..5 climb, 6 Secret accent) with Color3s ready for parts.
function FxData.Stage(i: number): any
	local s = CutData.Stages[math.clamp(i, 1, #CutData.Stages)]
	return {
		fx = Color3.fromHex(s.fx),
		surface = Color3.fromHex(s.surface),
		speed = s.speed or 2.2,
		brightness = s.brightness or 1,
		density = s.density or 3,
		trailLife = s.trailLife or 0.3,
		tintMix = s.tintMix or 0.26,
		bloom = s.bloom or 0.6,
	}
end

function FxData.TintMix(i: number, reduced: boolean, low: boolean): number
	return if reduced or low then FxData.Tint.reducedMix else FxData.Stage(i).tintMix
end

function FxData.Bloom(i: number, reduced: boolean, low: boolean): number
	return if reduced or low then 0 else FxData.Stage(i).bloom
end

-- Sparkle emitter rate for a stage (build beats x1.25 density), before the Low halving.
function FxData.SparkleRate(i: number, build: boolean?): number
	local dens = FxData.Stage(i).density * (if build then CutData.BuildBoost.density else 1)
	return math.min(math.floor(FxData.Sparkles.rateK * dens + 0.5), FxData.Sparkles.rateMax)
end

function FxData.StarBurst(i: number): number
	return math.min(math.floor(FxData.Radial.starK * FxData.Stage(i).density + 0.5), FxData.Radial.starMax)
end

function FxData.Carriers(tier: Tier): number
	return if tier == "High" then FxData.Trails.perRingHigh elseif tier == "Low" then FxData.Trails.perRingLow else 0
end

-- Count helper shared with BossFx: none when reduced, ceil(half) on Low.
function FxData.Count(full: number, tier: Tier): number
	return BossFxData.Count(full, tier == "Low", tier == "Reduced")
end

local function cost(m: number, t: number, e: number, p: number): Cost
	return { meshParts = m, trails = t, emitters = e, particles = p }
end

-- Live cost of one recipe instance. kinds: pulse, sparkles, trails, radial, hoop.
function FxData.Cost(kind: string, stage: number, tier: Tier, build: boolean?): Cost
	local reduced = tier == "Reduced"
	if kind == "radial" then
		if reduced then
			return cost(1, 0, 0, 0)
		end
		return cost(if tier == "High" then 3 else 1, 0, 2, 1 + FxData.Count(FxData.StarBurst(stage), tier))
	elseif reduced then
		return cost(0, 0, 0, 0)
	elseif kind == "pulse" then
		local P = FxData.Pulse
		local vortex = if tier == "High" then math.ceil(P.vortexRate * P.vortexWindow) else 0
		local rings = if tier == "High" and stage >= P.echoFrom then 2 else 1
		return cost(rings, 0, if tier == "High" then 2 else 1, FxData.Count(P.glowBurst, tier) + vortex)
	elseif kind == "sparkles" then
		local rate = FxData.Count(FxData.SparkleRate(stage, build), tier)
		return cost(0, 0, 1, math.ceil(rate * FxData.Sparkles.life[2]))
	elseif kind == "trails" then
		local n = 3 * FxData.Carriers(tier)
		return cost(n, n, 0, 0)
	elseif kind == "hoop" then
		return cost(1, 0, 0, 0)
	end
	return cost(0, 0, 0, 0)
end

-- Peak simultaneous cost of a rarity's fx list (plus the colour-sweep hoops) at a tier, sampled every 10 ms.
function FxData.PeakCost(rarity: string, tier: Tier): Cost
	local spec = CutData.Rarities[rarity]
	local peak = cost(0, 0, 0, 0)
	local steps = math.ceil(spec.total / 0.01)
	for i = 0, steps do
		local tau = i * 0.01
		local live = {}
		local persistent: { any }? = nil -- latest stage / build event, until trailsOut or cut
		for _, e in spec.fx do
			local t, kind, stage = e[1], e[2], e[3]
			if t <= tau then
				if kind == "stage" or kind == "build" then
					persistent = e
				elseif kind == "trailsOut" or kind == "cut" then
					persistent = nil
				end
			end
			if kind == "stage" or kind == "build" or kind == "pulse" then
				if tau >= t and tau < t + FxData.Pulse.seconds + FxData.Pulse.echo then
					table.insert(live, FxData.Cost("pulse", stage, tier))
				end
			elseif kind == "radial" and tau >= t and tau < t + FxData.Radial.seconds + FxData.Radial.echo then
				table.insert(live, FxData.Cost("radial", stage, tier))
			end
		end
		if persistent then
			table.insert(live, FxData.Cost("sparkles", persistent[3], tier, persistent[2] == "build"))
			if persistent[2] == "stage" or persistent[2] == "build" then
				table.insert(live, FxData.Cost("trails", persistent[3], tier))
			end
		end
		if tier ~= "Reduced" then
			for _, c in spec.colour do
				if tau >= c[1] and tau < c[1] + FxData.Hoop.seconds then
					table.insert(live, FxData.Cost("hoop", c[2], tier))
				end
			end
		end
		local sum = cost(0, 0, 0, 0)
		for _, c in live do
			sum.meshParts += c.meshParts
			sum.trails += c.trails
			sum.emitters += c.emitters
			sum.particles += c.particles
		end
		for k, v in sum do
			if v > (peak :: any)[k] then
				(peak :: any)[k] = v
			end
		end
	end
	return peak
end

return table.freeze(FxData)
