--!strict
-- Pip-tier escalation of the dice beats (docs/DICE_PIP_VISUALS.md). Pure data, no Instances, headless-testable.
-- The server stamps the shooter's / caster's pip count (`Pp`) on every shot and move marker; the client turns it into
-- ctx.pips / ctx.tier (tierOf) and Dice.playV2 runs the resolved beat through `apply` before playing it:
--   tier 1 = pips 1-2, tier 2 = pips 3-4 (the beat as authored), tier 3 = pips 5-6, tier 4 = pip 7 (capstone).
-- A tier grows or shrinks the props (SIZE) and the particle numbers (COUNT), clamped under the rarity live cap (Full and Low).
-- Presentation only: nothing here reads or changes a gameplay number.

local FxCore = require(script.Parent.Parent.FxCore)
local DiceVfxLogic = require(script.Parent.DiceVfxLogic)

local PipTier = {}

PipTier.TIERS = 4
PipTier.SIZE = table.freeze({ 0.8, 1, 1.12, 1.25 })
PipTier.COUNT = table.freeze({ 0.7, 1, 1.3, 1.6 })

local SCALED_KINDS = { emitter = true, mesh = true, decal = true, beam = true, trail = true, light = true }
local MAX_STUDS = 40

-- Server pip count (a number from the wire) -> integer 1..7, nil when it is not a usable number.
function PipTier.pips(pp: any): number?
	if type(pp) ~= "number" or pp ~= pp or pp == math.huge or pp == -math.huge then
		return nil
	end
	return math.clamp(math.floor(pp), 1, 7)
end

-- Pip count -> tier 1..4 (1-2, 3-4, 5-6, 7), nil for an unusable count.
function PipTier.tierOf(pp: any): number?
	local n = PipTier.pips(pp)
	if n == nil then
		return nil
	end
	return if n >= 7 then 4 elseif n >= 5 then 3 elseif n >= 3 then 2 else 1
end

-- Size / budget score of a beat: bigger tiers must score strictly higher (spec).
function PipTier.score(beat: DiceVfxLogic.Beat): number
	local total = 0
	for _, l in beat.layers do
		local s = l.size_studs
		total += (s[1] + s[2] + s[3]) / 3 * 10
		if l.kind == "emitter" then
			total += 20 + (l.count or 0) + (l.rate or 0) * (l.lifetime or 1) * 0.5
		end
	end
	return total
end

local function cloneLayer(l: { [string]: any }): { [string]: any }
	local out = table.clone(l)
	out.size_studs = table.clone(l.size_studs)
	if l.size_keys then
		out.size_keys = {}
		for i, k in l.size_keys do
			out.size_keys[i] = table.clone(k)
		end
	end
	return out
end

local function grow(l: { [string]: any }, size: number, count: number)
	local kind = l.kind
	if not SCALED_KINDS[kind] then
		return
	end
	local s = l.size_studs
	if kind == "light" then
		s[1] = math.min(MAX_STUDS, s[1] * size) -- range only: the brightness cap (<= 10) is not touched
		return
	end
	for i = 1, 3 do
		s[i] = math.min(MAX_STUDS, s[i] * size)
	end
	if l.size_start then
		l.size_start = math.min(MAX_STUDS, l.size_start * size)
	end
	if l.size_keys then
		for _, k in l.size_keys do
			k[2] = math.min(MAX_STUDS, k[2] * size)
		end
	end
	if kind == "emitter" then
		if l.count > 0 then
			l.count = math.clamp(math.floor(l.count * count + 0.5), 1, 40)
		end
		if l.rate and l.rate > 0 then
			l.rate = math.clamp(l.rate * count, 1, 100)
		end
	end
end

-- Pulls counts and rates down until the beat fits the rarity live cap on Full and Low.
local function fit(id: string, beat: DiceVfxLogic.Beat)
	local caps = DiceVfxLogic.CAPS[assert(DiceVfxLogic.rarityOf(id))]
	local full = math.min(caps.live, FxCore.LIVE_PER_EFFECT)
	for _ = 1, 6 do
		local worst = 1
		for _, q in { "Full", "Low" } do
			local cap = if q == "Low" then math.floor(caps.live / 2) else full
			local live = DiceVfxLogic.estimate(beat, q :: any).live
			if live > cap then
				worst = math.min(worst, cap / live * 0.97)
			end
		end
		if worst >= 1 then
			return
		end
		for _, l in beat.layers do
			if l.kind == "emitter" then
				if l.count > 0 then
					l.count = math.max(1, math.floor(l.count * worst))
				end
				if l.rate and l.rate > 0 then
					l.rate = math.max(1, l.rate * worst)
				end
			end
		end
	end
end

local cache: { [any]: { [number]: DiceVfxLogic.Beat } } = setmetatable({}, { __mode = "k" }) :: any

-- The beat as it plays for `tier` (1..4) of die `id`. A new table; the input is never touched.
function PipTier.apply(id: string, beat: DiceVfxLogic.Beat, tier: number): DiceVfxLogic.Beat
	if tier < 1 or tier > PipTier.TIERS or tier % 1 ~= 0 then
		return beat
	end
	local byTier = cache[beat]
	if byTier == nil then
		byTier = {}
		cache[beat] = byTier
	end
	local hit = byTier[tier]
	if hit then
		return hit
	end
	local out = table.clone(beat)
	out.layers = {}
	for i, l in beat.layers do
		out.layers[i] = cloneLayer(l)
		grow(out.layers[i], PipTier.SIZE[tier], PipTier.COUNT[tier])
	end
	fit(id, out)
	byTier[tier] = out
	return out
end

return PipTier
