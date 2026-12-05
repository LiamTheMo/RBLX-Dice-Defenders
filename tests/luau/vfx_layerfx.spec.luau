-- Dice VFX LayerFx pure parts: the reduced-motion flash limiter (<= 3 per second, W-019) and Quality.limitFlashes,
-- plus LayerFxLogic field refusals and clipSpeed. Instances (pools, decal, badge, light, tint, FOV) need Studio.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxLogic = require(Effects.Dice.LayerFxLogic)
local Quality = require(Effects.Dice.Quality)

test("flash limiter: 3 per second, the window slides", function()
	local lim = Quality.newFlashLimiter()
	expectEq(lim.allow(0), true)
	expectEq(lim.allow(0.2), true)
	expectEq(lim.allow(0.4), true)
	expectEq(lim.allow(0.6), false)
	expectEq(lim.allow(1.05), true) -- the t=0 stamp has aged out
	expectEq(lim.allow(1.1), false)
end)

test("limitFlashes: drops FLASH layers only when the limiter refuses", function()
	local lim = Quality.newFlashLimiter()
	local layers = { { id = "f", role = "FLASH" }, { id = "c", role = "CORE" } }
	for i = 1, 3 do
		expectEq(#Quality.limitFlashes(layers, lim, i * 0.1), 2)
	end
	local kept = Quality.limitFlashes(layers, lim, 0.5)
	expectEq(#kept, 1)
	expectEq(kept[1].id, "c")
end)

test("limitFlashes: a beat without a flash never uses up the allowance", function()
	local lim = Quality.newFlashLimiter()
	local plain = { { id = "c", role = "CORE" } }
	for i = 1, 10 do
		expectEq(#Quality.limitFlashes(plain, lim, i * 0.01), 1)
	end
	expectEq(lim.allow(0.2), true)
end)

test("awaitMeshes: waits up to the budget, then gives up so the non-mesh layers play", function()
	local Logic = require(Effects.Dice.DiceVfxLogic)
	local beat: any =
		{ layers = { { kind = "mesh", mesh = "A" }, { kind = "emitter" }, { kind = "mesh", mesh = "A" } } }
	local now, ready = 0, {}
	local function wait()
		now += 0.01
	end
	local function clock()
		return now
	end
	local function isReady(k: string)
		return ready[k] == true
	end
	expectEq(#Logic.missingMeshes(beat, isReady), 1)
	expectEq(Logic.awaitMeshes(beat, isReady, clock, wait, 1 / 30), false)
	expectEq(now > 0.03, true)
	now, ready.A = 0, true
	expectEq(Logic.awaitMeshes(beat, isReady, clock, wait, 1 / 30), true)
	expectEq(now, 0)
end)

test("LayerFxLogic.validate: anchor, text and light brightness refusals", function()
	expectEq(FxLogic.validate({ kind = "decal", anchor = "sky" }, "C") ~= nil, true)
	expectEq(FxLogic.validate({ kind = "decal", anchor = "ground" }, "C"), nil)
	expectEq(FxLogic.validate({ kind = "decal", text = "x" }, "C") ~= nil, true)
	expectEq(FxLogic.validate({ kind = "badge", text = "" }, "C") ~= nil, true)
	expectEq(FxLogic.validate({ kind = "badge", text = string.rep("x", 13) }, "C") ~= nil, true)
	expectEq(FxLogic.validate({ kind = "badge", text = "+75" }, "C"), nil)
	expectEq(FxLogic.validate({ kind = "light", size_studs = { 10, 11, 1 } }, "E") ~= nil, true)
end)

test("LayerFxLogic.clipSpeed: lands the impact event on the server hit time", function()
	local clip = { Fps = 30, Events = { impact = 15 } }
	expectEq(FxLogic.clipSpeed(clip, 1), 0.5)
	expectEq(FxLogic.clipSpeed(clip, 0), 1)
	expectEq(FxLogic.clipSpeed({ Fps = 30 }, 1), 1)
end)
