-- Guards the "white flashes across the map" bug (docs/DICE_IDLE_PERSISTENT.md, "screen flashes"): a sprite that is not uploaded yet falls back
-- to the built-in soft glow disc, which at ring / pool size (10-20 studs, additive) is a huge white blob; and steady idle decals that stack.
-- Not covered (needs Studio): how many dice overlap on a real board, camera distance.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)
local Layers = require(Effects.Dice.Layers)
local FxCore = require(Effects.FxCore)

local COUNTS = { C = 20, E = 12, L = 8, M = 4, R = 16, S = 4 }
local IDLE_AREA_BUDGET = { C = 80, R = 80, E = 80, L = 100, M = 150, S = 220 } -- sum of size^2 x opacity over one die's steady layers (authored studs, pools excluded)

local function maxKey(keys: any, pick: (number) -> number): number
	if type(keys) ~= "table" then
		return pick(keys or 0)
	end
	local m = 0
	for _, k in keys do
		m = math.max(m, pick(k[2]))
	end
	return m
end

local function eachProfile(fn: (string, any) -> ())
	for prefix, n in COUNTS do
		for i = 1, n do
			local id = ("%s%02d"):format(prefix, i)
			local ok, profile = pcall(function()
				return require(Effects.Dice.Profiles[id])
			end)
			if ok then
				fn(id, profile)
			end
		end
	end
end

test("a layer whose sprite is not uploaded yet is clamped to a faint die-sized glow, in every beat", function()
	local seen = 0
	eachProfile(function(id, profile)
		for _, e in Logic.beatList(profile) do
			local phase = Logic.toPhase(e.beat, "Full", false, {})
			for name, l in phase.layers do
				if l.kind == "emitter" and FxCore.isPlaceholderTexture(l.texture) then
					seen += 1
					expect(
						maxKey(l.size, function(v)
							return v
						end) <= Logic.PLACEHOLDER_MAX_STUDS,
						("%s %s %s over the placeholder size"):format(id, e.name, name)
					)
					expect(
						maxKey(l.transparency, function(v)
							return 1 - v
						end) <= Logic.PLACEHOLDER_OPACITY + 1e-6,
						("%s %s %s over the placeholder opacity"):format(id, e.name, name)
					)
				end
			end
		end
	end)
	print("placeholder-textured emitter layers checked: " .. seen)
end)

test("steady idle decals stay inside the additive footprint budget (die edges, opacity, total area)", function()
	eachProfile(function(id, profile)
		local idle = profile.beats.idle
		if idle == nil then
			return
		end
		local phase = Logic.toPhase(idle, "Full", false, {})
		local area = 0
		for name, l in phase.layers do
			if l.kind == "emitter" then
				local ex = Layers.expand(l, { persist = true, rarity = id:sub(1, 1), context = "board", dieSize = 4 })
				if ex.steady and not l.pool then
					local size = maxKey(ex.size, function(v)
						return v
					end)
					local op = maxKey(ex.transparency, function(v)
						return 1 - v
					end)
					local cap = Layers.EDGE
						* (if l.role == "GLOW" then Layers.STEADY_GLOW_MULT else Layers.STEADY_DECAL_MULT)
					expect(size <= cap + 1e-6, ("%s %s steady size %.1f over %.1f"):format(id, name, size, cap))
					if l.role == "GLOW" then
						expect(
							op <= Layers.STEADY_GLOW_OPACITY + 1e-6,
							("%s %s steady glow opacity %.2f"):format(id, name, op)
						)
					end
					area += size * size * op
				end
			end
		end
		local budget = IDLE_AREA_BUDGET[id:sub(1, 1)]
		expect(area <= budget, ("%s steady idle area %.0f over %d"):format(id, area, budget))
	end)
end)
