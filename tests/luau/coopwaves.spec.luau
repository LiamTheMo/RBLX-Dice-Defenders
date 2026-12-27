-- Random Dice HP model (Config/CoopWaves): step table, the b chain, Fast / Mini-Boss / Boss multipliers, and the schedule.
local Server = game:GetService("ServerScriptService").Server
local CoopWaves = require(Server.Config.CoopWaves)

-- Solo / Co-op on top of the model: a mob takes the floor and the full Tough, a Boss or Brute its share of Tough.
local function tough(wave)
	return CoopWaves.Tough * (1 + CoopWaves.ToughPerWave * (wave - 1))
end
local function mob(base, wave, growth)
	return math.floor((base + CoopWaves.Floor) * (growth or 1) * tough(wave) + 0.5)
end
local function big(hp, wave)
	return math.floor(hp * tough(wave) * CoopWaves.BigShare + 0.5)
end

test(
	"step d (owner's Random Dice spec): 10 at wave 1, +10/wave to 10, then +10 x ceil(w/10) to 50, +50 x ceil(w/10) from 51",
	function()
		local want = {
			[1] = 10,
			[2] = 20,
			[10] = 100,
			[11] = 120,
			[20] = 300,
			[21] = 330,
			[30] = 600,
			[40] = 1000,
			[50] = 1500,
			[51] = 1800,
			[52] = 2100,
		}
		for w, d in want do
			expectEq(CoopWaves.Step(w), d, "d " .. w)
		end
	end
)

test("wave 1: ten slots from b + d to b + 10 d (b 100, d 10); the next wave starts at the last regular base", function()
	local queue, nextBase = CoopWaves.Next(1, CoopWaves.InitialHp)
	expectEq(#queue, 10, "ten regular slots")
	expectEq(queue[1].hp, mob(110, 1), "slot 1")
	expectEq(queue[10].hp, mob(200, 1), "slot 10")
	expectEq(queue[10].kind, "Grunt", "no runner on wave 1")
	expectEq(nextBase, 200, "b2 = 200")
end)

test("the base chain carries across waves: b2 200, b10 4600, b11 5600, b12 6800", function()
	local base, want = CoopWaves.InitialHp, { 200, 400, 700, 1100, 1600, 2200, 2900, 3700, 4600, 5600, 6800 }
	for wave = 1, 11 do
		local _, nextBase = CoopWaves.Next(wave, base)
		base = nextBase
		expectEq(base, want[wave], "b" .. wave + 1)
	end
	local queue = CoopWaves.Next(11, 5600)
	expectEq(queue[1].hp, mob(5720, 11, 1.1), "wave 11 slot 1: x 1.1 (two boss waves so far)")
	expectEq(queue[10].hp, mob(6800, 11, 1.1), "wave 11 slot 10")
end)

test(
	"Mini-Boss (brute) x5 on the first brute (wave 4), x6.5 on the second (wave 9); the last slot is a Runner at half HP",
	function()
		local queue = CoopWaves.Next(4, 700)
		expectEq(queue[1].kind, "Brute", "wave 4 brute")
		expectEq(queue[1].hp, big(3700, 4), "(700 + 40) x 5")
		expectEq(queue[10].kind, "Runner", "fast slot")
		expectEq(queue[10].hp, mob(550, 4), "(700 + 400) / 2")
		expectEq(CoopWaves.Next(9, 3700)[1].hp, big(24635, 9), "(3700 + 90) x 6.5")
		expectEq(CoopWaves.Next(3, 400)[1].kind, "Grunt", "wave 3 is a plain wave now")
	end
)

test("Boss x10 on wave 5, x11.5 on the second boss (wave 10)", function()
	local queue, nextBase = CoopWaves.Next(5, 1100)
	expectEq(#queue, 1, "boss waves queue one boss")
	expectEq(queue[1].kind, "Boss", "wave 5 boss")
	expectEq(queue[1].hp, big(11500, 5), "(1100 + 50) x 10")
	expectEq(nextBase, 1600, "wave 6 starts at 1600")
	expectEq(CoopWaves.Next(10, 4600)[1].hp, big(54050, 10), "(4600 + 100) x 11.5")
end)

test(
	"regular waves harden with the boss count; bosses take only their share, Duel waves keep the plain model",
	function()
		expectEq(CoopWaves.Next(4, 700)[10].hp, mob(550, 4), "no boss yet: no growth")
		expectEq(CoopWaves.Next(5, 1100)[1].hp, big(11500, 5), "first boss")
		expectEq(
			CoopWaves.Next(21, 24000)[1].hp,
			mob(24000 + CoopWaves.Step(21), 21, 1.3),
			"four boss waves so far: x1.3"
		)
		expectEq(CoopWaves.Next(21, 24000, true)[1].hp, 24000 + CoopWaves.Step(21) / 2, "Duel: no growth")
	end
)

test("Duel plain waves: twenty mobs and Runners grow with the wave, no boss or brute", function()
	local queue = CoopWaves.Next(3, 400, true)
	expectEq(queue[1].kind, "Grunt", "no brute in Duel")
	expectEq(#queue, 20, "twenty mobs")
	expectEq(queue[20].kind, "Runner", "two runners from wave 3")
	expectEq(queue[20].hp, 350, "runner half HP")
end)

test(
	"schedule: boss every 5th wave to 35 then odd waves; brute on x4/x9 to 35, then x3/x8 with a boss winning a clash",
	function()
		local bosses, brutes = {}, {}
		for w = 1, 60 do
			if CoopWaves.IsBoss(w) then
				table.insert(bosses, w)
			end
			if CoopWaves.HasBrute(w) then
				table.insert(brutes, w)
			end
			expect(not (CoopWaves.IsBoss(w) and CoopWaves.HasBrute(w)), "never both on wave " .. w)
		end
		expectEq(table.concat(bosses, ","), "5,10,15,20,25,30,35,37,39,41,43,45,47,49,51,53,55,57,59", "boss waves")
		expectEq(table.concat(brutes, ","), "4,9,14,19,24,29,34,38,48,58", "brute waves (43 and 53 are boss waves)")
	end
)

test(
	"deep chain: b20 23600, b50 267600 (tenth 282600), wave 51 300600 last, b112 8361100; stays exact at wave 1500",
	function()
		local base, b = CoopWaves.InitialHp, {}
		for wave = 1, 1500 do
			b[wave] = base
			local _, nextBase = CoopWaves.Next(wave, base, true)
			base = nextBase
		end
		expectEq(b[20], 23600, "b20")
		expectEq(b[50], 267600, "b50")
		expectEq(b[51], 282600, "b51")
		expectEq(CoopWaves.Next(51, 282600, true)[1].hp, 283500, "wave 51 first")
		expectEq(b[52], 300600, "wave 51 tenth / b52")
		expectEq(b[112], 8361100, "b112")
		expectEq(b[1000], 8388055100, "b1000")
		expectEq(b[1500], 28290492600, "b1500")
	end
)

test("the mini-boss keeps its own multiplier, not the boss-count growth", function()
	expectEq(
		CoopWaves.Next(24, 600000)[1].hp,
		big((600000 + CoopWaves.Step(24)) * 11, 24),
		"wave 24: x11 (5th brute), no x1.8"
	)
end)
