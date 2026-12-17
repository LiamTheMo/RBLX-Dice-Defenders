-- DiceFxKit (docs/DICE_VFX_KIT.md): every builder validates at Full / Low / Reduced, layer + live-particle caps, parameter
-- validation, key rule (first key 0, last key 1), phone / reduced-motion reduction, plus the clip baker fixtures (R99 dense
-- regression, R98 tween bake) and the M04 clip's structure. NOT covered (Studio): EmitterLayers.Play on real emitters, the
-- look of any effect, pooling under load.
local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local Kit = require(Dice.DiceFxKit)
local A = require(Dice.FxAnimLogic)
local FxCore = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.FxCore)
local Support = game:GetService("ServerStorage").TestSupport.vfx_clip_data

local NAMES = {}
for name in Kit.BUILDERS do
	table.insert(NAMES, name)
end
table.sort(NAMES)

local function live(layers)
	local n = 0
	for _, l in layers do
		n += FxCore.layerLive(l, l.burst or 0, l.rate or 0)
	end
	return n
end

test("nine kit effects registered", function()
	expectEq(#NAMES, 9, "builder count")
end)

test("every builder validates on every tier, within caps, with defaults and with extreme options", function()
	local extremes = {
		{},
		{
			color = Color3.new(1, 0, 0),
			color2 = Color3.new(0, 0, 1),
			size = Kit.SIZE_MAX,
			life = Kit.LIFE_MAX,
			hold = true,
		},
		{ size = Kit.SIZE_MIN, life = Kit.LIFE_MIN, dur = 0.2, radius = 0.5 },
	}
	for _, name in NAMES do
		for _, o in extremes do
			local full
			for _, q in { "Full", "Low", "Reduced" } do
				local opts = table.clone(o)
				opts.quality = q
				local layers = Kit.BUILDERS[name](opts)
				expect(#layers >= 1 and #layers <= Kit.MAX_LAYERS, name .. " " .. q .. " layer count " .. #layers)
				expectEq(Kit.validate(layers), nil, name .. " " .. q)
				expect(live(layers) <= FxCore.LIVE_PER_EFFECT, name .. " live cap " .. live(layers))
				for _, l in layers do
					expect(l.kitOpt == nil, name .. ": marker leaked")
				end
				if q == "Full" then
					full = layers
				else
					expect(#layers <= #full, name .. " " .. q .. " never has more layers than Full")
				end
			end
		end
	end
end)

test("Low and Reduced drop the optional layers, Reduced also drops sparks and spin", function()
	for _, name in NAMES do
		local f = Kit.BUILDERS[name]({ quality = "Full" })
		local r = Kit.BUILDERS[name]({ quality = "Reduced" })
		for _, l in r do
			expect(not l.spark and l.rotSpeed == nil, name .. " Reduced keeps a spark / spin layer")
		end
		expect(live(r) <= live(f), name .. " Reduced is not heavier")
	end
	expect(#Kit.groundRing({ quality = "Low" }) == 2 and #Kit.groundRing({}) == 3, "ring: second ring is Full-only")
	expect(#Kit.hitBurst({ quality = "Reduced" }) == 1, "hit burst Reduced keeps the flare only")
end)

test("key lists start at 0 and end at 1 (validator catches a bad list)", function()
	local layers = Kit.hitBurst({})
	expectEq(Kit.validate(layers), nil, "good")
	layers[1].size[1][1] = 0.1
	expect(Kit.validate(layers) ~= nil, "first key must be 0")
	layers = Kit.hitBurst({})
	layers[1].transparency[#layers[1].transparency][1] = 0.9
	expect(Kit.validate(layers) ~= nil, "last key must be 1")
	layers = Kit.hitBurst({})
	layers[1].size[2][1] = 2
	expect(Kit.validate(layers) ~= nil, "keys must ascend and end at 1")
end)

test("parameter validation", function()
	local cases = {
		{ size = 0 },
		{ size = 99 },
		{ size = 0 / 0 },
		{ life = 0 },
		{ life = 3 },
		{ color = "red" },
		{ color2 = 5 },
		{ quality = "Ultra" },
		{ dur = -1 },
		{ dur = 99 },
		{ radius = 0 },
		{ radius = 20 },
	}
	for _, c in cases do
		expect(Kit.checkOpts(c) ~= nil, "accepted a bad option")
		expect(not pcall(Kit.hitBurst, c), "builder must raise on a bad option")
	end
	expectEq(Kit.checkOpts({ size = 1, life = 0.5, color = Color3.new(1, 1, 1), quality = "Low" }), nil, "good options")
	expectEq(Kit.checkOpts(nil), nil, "nil options")
end)

test("colour options reach the layers", function()
	local red, blue = Color3.new(1, 0, 0), Color3.new(0, 0, 1)
	local l = Kit.hitBurst({ color = red, color2 = blue })[2]
	expect(l.color[1][2] == red and l.color[#l.color][2] == blue, "hot at t=0, cool at t=1")
end)

test("window effects honour hold and dur", function()
	local held = Kit.beam({ hold = true })
	expect(held[1].hold == true and held[1].window[2] > 5, "beam hold")
	local timed = Kit.projectileTrail({ dur = 0.8 })
	expect(timed[1].window[2] == 0.8, "trail runs for the flight time")
	for _, l in Kit.orbitingMotes({}) do
		expect(l.lockedToPart == true, "motes ride the anchor")
	end
end)

test("clip baker: dense fixture and tween bake are valid FxAnimLogic clips", function()
	local R99 = require(Support.R99)
	for key, clip in R99 do
		expectEq(A.validate(clip), nil, key)
	end
	local R98 = require(Support.R98)
	local clip = R98.R98_idle
	expectEq(A.validate(clip), nil, "tween bake")
	expect(clip.Loop == true and clip.Frames == 12 and clip.Fps == 30, "loop clip drops its end frame")
	expectEq(clip.Events.peak, 6, "marker 0.2 s at 30 fps")
	local lo, hi = A.sample(clip, "body", 0), A.sample(clip, "body", 6 / 30)
	expect(lo.py == 0 and math.abs(hi.py - 0.3) < 1e-3, "pos keys reached")
	local top = A.sample(clip, "body", 0.2)
	expect(top.sx > 1.09, "scale key reached")
end)

test("M04 idle clip (hand-authored, computed at require) has the documented structure", function()
	local M04 = require(Dice.ClipData.M04)
	local clip = M04.M04_idle
	expectEq(A.validate(clip), nil, "valid")
	expect(clip.Loop == true and clip.Frames == 90 and clip.Fps == 30, "90 frames at 30 fps, looping")
	expect(clip.Tracks.orb_red ~= nil and clip.Tracks.orb_blue ~= nil, "two orb tracks")
end)
