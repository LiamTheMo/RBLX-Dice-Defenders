-- Periodic idle flare + ground light pool (ruling O-032, docs/DICE_IDLE_PERSISTENT.md): global gate, jittered timing, schema + rarity caps,
-- pool scale by ctx.context, and that a flare layer is counted as transient (not as a steady idle particle).
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)
local IdleRegistry = require(Effects.Dice.IdleRegistry)
local Layers = require(Effects.Dice.Layers)

local function deep(x)
	if type(x) ~= "table" then
		return x
	end
	local out = {}
	for k, v in x do
		out[k] = deep(v)
	end
	return out
end

test("flare gate: at most 2 at once across all dice, slots free after their span or on release", function()
	local g = IdleRegistry.newFlareGate()
	local a = g.acquire(0, 2)
	local b = g.acquire(0.1, 2)
	expect(a ~= nil and b ~= nil, "two granted")
	expectEq(g.acquire(0.2, 2), nil, "the third is refused")
	expectEq(g.active(0.2), 2)
	g.release(a :: number)
	expect(g.acquire(0.3, 2) ~= nil, "a released slot is reusable")
	expectEq(g.acquire(0.4, 2), nil, "full again")
	expect(g.acquire(2.2, 2) ~= nil, "expired slots free themselves")
end)

test("flare timing: the first delay spreads over one period, later delays stay within +-10%", function()
	expectEq(IdleRegistry.flareFirstDelay(8, 0), 1)
	expectEq(IdleRegistry.flareFirstDelay(8, 0.5), 5)
	local seen = {}
	for i = 0, 14 do
		seen[IdleRegistry.flareFirstDelay(8, i / 15)] = true
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	expectEq(n, 15, "15 dice, 15 different first flares")
	expectEq(IdleRegistry.flareNextDelay(10, 0), 9)
	expect(math.abs(IdleRegistry.flareNextDelay(10, 1) - 11) < 1e-9, "upper bound 11")
end)

local function secretWithFlare(flare)
	local S03 = deep(require(Effects.Dice.Profiles.S03))
	S03.beats.idle.flare = flare
	return S03
end
local function inlineLayer(id, dur, count)
	local l = deep(require(Effects.Dice.Profiles.S03).beats.idle.flare.beat[1]) -- the star flash, re-shaped as a longer burst
	l.id, l.dur_ms, l.start_ms, l.count, l.rate, l.hold, l.lifetime, l.tier = id, dur, 0, count, nil, nil, 0.6, "full"
	l.alpha_keys = nil
	return l
end

test("schema + caps: a Secret flare is valid within 3 layers / 1.5 s / 8 live and every 6 s or slower", function()
	expectEq(Logic.validate("S03", secretWithFlare({ every = 8, beat = { inlineLayer("fl_a", 800, 4) } })), nil)
	local e = Logic.validate("S03", secretWithFlare({ every = 4, beat = { inlineLayer("fl_a", 800, 4) } }))
	expect(e ~= nil and e:find("every", 1, true) ~= nil, "too frequent: " .. tostring(e))
	e = Logic.validate("S03", secretWithFlare({ every = 8, beat = { inlineLayer("fl_a", 1900, 4) } }))
	expect(e ~= nil, "too long: " .. tostring(e))
	e = Logic.validate("S03", secretWithFlare({ every = 8, beat = { inlineLayer("fl_a", 800, 40) } }))
	expect(e ~= nil and e:find("live", 1, true) ~= nil, "too many particles: " .. tostring(e))
	e = Logic.validate("S03", secretWithFlare({ every = 8, beat = "nonexistent_beat" }))
	expect(e ~= nil and e:find("resolves", 1, true) ~= nil, "unknown name: " .. tostring(e))
	e = Logic.validate("S03", secretWithFlare({ beat = "x" }))
	expect(e ~= nil, "every is required: " .. tostring(e))
end)

test("a named flare resolves to the die's beat of that name; Legendary and below cannot flare", function()
	local S03 = deep(require(Effects.Dice.Profiles.S03))
	local name = S03.beats.ability[1].name
	local fb = Logic.flareBeat(S03, { every = 8, beat = name })
	expect(fb ~= nil and fb.name == name, "ability by name")
	local L02 = deep(require(Effects.Dice.Profiles.L02))
	L02.beats.idle.flare = { every = 10, beat = { inlineLayer("fl_a", 500, 2) } }
	local e = Logic.validate("L02", L02)
	expect(e ~= nil, "Legendary flare refused: " .. tostring(e))
	expect(Logic.FLARE_CAPS.L == nil and Logic.FLARE_CAPS.E == nil, "only M and S in the cap table")
end)

test(
	"a flare layer is not a steady idle particle: estimate counts it by burst (transient), the idle by 1 per decal",
	function()
		local fb = { dur_ms = 800, layers = { inlineLayer("fl_a", 800, 4) } }
		expectEq(Logic.estimate(fb, "Full", false, false).live, 4)
	end
)

test("pool scale: lobby keeps the lobby size, board is capped at 3x the footprint and one cell of margin", function()
	expectEq(IdleRegistry.poolCap("S", "lobby", 4), 20, "Secret lobby 5x")
	expectEq(IdleRegistry.poolCap("M", "lobby", 4), 10, "Mythic lobby 2.5x")
	expectEq(IdleRegistry.poolCap("S", "board", 4), 12, "Secret board 3x")
	expectEq(IdleRegistry.poolCap("M", "board", 4), 10, "Mythic board keeps 2.5x (under 3x)")
	expectEq(IdleRegistry.poolCap("S", "board", 8), 18, "a big die: one cell of margin (6 x 3) wins over 3x")
	expectEq(IdleRegistry.poolScale(20, "S", "board", 4), 0.6)
	expectEq(IdleRegistry.poolScale(20, "S", "lobby", 4), 1)
	expectEq(IdleRegistry.poolScale(6, "S", "board", 4), 1, "never enlarges")
	expectEq(IdleRegistry.poolCap("L", "board", 4), math.huge, "no pool for Legendary: no cap applied")
end)

test("Layers.expand scales a pool layer by context and leaves other steady layers alone", function()
	local pool = {
		kind = "emitter",
		texture = "sparkles",
		role = "GLOW",
		rate = 1,
		lifetime = 2,
		window = { 0, 2 },
		hold = true,
		pool = true,
		size = { { 0, 20 }, { 1, 20 } },
		transparency = { { 0, 1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	local plain = table.clone(pool)
	plain.pool = nil
	local lobby = Layers.expand(pool, { persist = true, dieSize = 4, rarity = "S", context = "lobby" })
	local board = Layers.expand(pool, { persist = true, dieSize = 4, rarity = "S", context = "board" })
	expectEq(lobby.size[1][2], 20, "lobby full size")
	expect(math.abs(board.size[1][2] - 12) < 1e-9 and math.abs(board.size[2][2] - 12) < 1e-9, "board 12")
	expectEq(
		Layers.expand(plain, { persist = true, dieSize = 4, rarity = "S", context = "board" }).size[1][2],
		Layers.EDGE * Layers.STEADY_GLOW_MULT,
		"unmarked layers are not pool-scaled, only held to the steady glow footprint cap"
	)
	expectEq(board.burst, 1, "still ONE steady particle")
	expect(board.steady ~= nil, "still steady")
end)
