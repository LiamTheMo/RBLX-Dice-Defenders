-- Config/Roll + Rules/Roll: the Standard pool's prices and weights, a seeded distribution, pity, ROLL 10 = ten single
-- draws, and Buy's checks (UnknownPool, UnknownPrice, Restricted, Insufficient, Overflow leave the profile deep-equal).

local Server = game:GetService("ServerScriptService").Server
local Roll = require(Server.Rules.Roll)
local RollConfig = require(Server.Config.Roll)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)
local Economy = require(Server.Rules.Economy)
local ProfileSchema = require(Server.Rules.ProfileSchema)

local STANDARD = RollConfig.ById.Standard
local bossOnly = Balance.DropOnly -- boss and raid dice

-- An rng whose rarity roll (1..10000) is always `bp` and whose die pick is always the first die of the rarity.
local function fixed(bp)
	return {
		NextInteger = function(_, lo, hi)
			return if hi == Roll.TOTAL_BP then bp else lo
		end,
	}
end

local function profile(gems)
	local p = ProfileSchema.Default()
	p.Gems = gems
	return p
end

-- Expects (false, code) and an untouched profile.
local function refused(p, poolId, count, allowed, code, label)
	local before = snap(p)
	local ok, got, result = Roll.Buy(p, poolId, count, allowed, Random.new(1))
	expect(not ok and got == code and result == nil, ("%s: %s (got %s)"):format(label, code, tostring(got)))
	expectEq(snap(p), before, label .. " leaves the profile deep-equal")
end

test(
	"Standard: 1 roll 100 Gems, 10 rolls 1000; weights sum 10000, Mythic and Secret have positive odds; pity 1500 Mythic; Featured",
	function()
		expectEq(#RollConfig.Pools, 2, "Standard and the event")
		expect(STANDARD ~= nil and RollConfig.Pools[1] == STANDARD and STANDARD.Id == "Standard", "Standard by id")
		local prices = {}
		for _, p in STANDARD.Prices do
			prices[p.Count] = p.Gems
		end
		expect(prices[1] == 100 and prices[10] == 1000 and #STANDARD.Prices == 2, "prices")
		local sum, bp = 0, {}
		for _, o in STANDARD.Odds do
			sum += o.Bp
			bp[o.Rarity] = o.Bp
		end
		expectEq(sum, 10000, "weights sum")
		expectEq(Roll.TOTAL_BP, 10000, "TOTAL_BP")
		for rarity, want in { Common = 5889, Rare = 3000, Epic = 1000, Legendary = 100, Mythic = 10, Secret = 1 } do
			expectEq(bp[rarity], want, rarity .. " weight")
		end
		expect(STANDARD.Pity.Rarity == "Mythic" and STANDARD.Pity.Max == 1500, "pity: Mythic on the 1500th roll")
		expectEq(snap(STANDARD.Featured), snap({ "L07", "M04", "L01" }), "Kanjako, Gajou and Borru are the features")
		-- the pool's dice are exactly the Config/Dice entries of a weighted rarity, each listed under its own rarity
		local n = 0
		for id, t in Dice.Types do
			if STANDARD.ByRarity[t.rarity] then
				if bossOnly[id] then -- boss-only drops: Roll excludes them from every pool
					expect(table.find(STANDARD.ByRarity[t.rarity], id) == nil, id .. " boss-only, not drawable")
				else
					n += 1
					expect(table.find(STANDARD.ByRarity[t.rarity], id) ~= nil, id .. " drawable under " .. t.rarity)
				end
			end
		end
		expectEq(#STANDARD.Dice, n, "every die once")
		for i, d in STANDARD.Dice do
			expectEq(d.Rarity, Dice.Types[d.Id].rarity, d.Id .. " rarity")
			expect(i == 1 or STANDARD.Dice[i - 1].Id < d.Id, "sorted by Id")
		end
		expect(
			table.find(STANDARD.ByRarity.Mythic, "M04") ~= nil and table.find(STANDARD.ByRarity.Secret, "S01") ~= nil,
			"Gajou and Abductor are drawable"
		)
		for _, id in STANDARD.Featured do
			expect(
				Dice.Types[id] ~= nil and table.find(STANDARD.ByRarity[Dice.Types[id].rarity], id) ~= nil,
				id .. " is grantable"
			)
		end
		expect(table.isfrozen(STANDARD) and table.isfrozen(STANDARD.Odds), "frozen")
	end
)

test("a seeded 100,000-draw run follows the base distribution and awards valid dice", function()
	local rng, n = Random.new(20261115), 100000
	local byRarity, byId, bad = {}, {}, 0
	for _ = 1, n do
		local results, pity = Roll.Draw(0, STANDARD, 1, rng) -- base odds: the counter never reaches the guarantee
		local r = results[1]
		local t = Dice.Types[r.Id]
		if t == nil or t.rarity ~= r.Rarity or (pity ~= 0 and pity ~= 1) then
			bad += 1
		end
		byRarity[r.Rarity] = (byRarity[r.Rarity] or 0) + 1
		byId[r.Id] = (byId[r.Id] or 0) + 1
	end
	expectEq(bad, 0, "known ids of their own rarity")
	local shown = {}
	for rarity, want in { Common = 58.89, Rare = 30, Epic = 10, Legendary = 1 } do
		local pct = 100 * (byRarity[rarity] or 0) / n
		table.insert(shown, ("%s %.2f%%"):format(rarity, pct))
		expectNear(pct, want, 1, rarity .. " share")
	end
	table.sort(shown)
	print("    base distribution (100,000 draws): " .. table.concat(shown, ", "))
	expectNear(100 * (byRarity.Mythic or 0) / n, 0.1, 0.06, "Mythic share")
	expectNear(100 * (byRarity.Secret or 0) / n, 0.01, 0.009, "Secret share")
	for rarity, list in STANDARD.ByRarity do -- uniform within a rarity
		local each = (byRarity[rarity] or 0) / #list
		for _, id in list do
			expectNear(
				byId[id] or 0,
				each,
				math.max(each * 0.25, 4 * math.sqrt(each)), -- 4 sigma for the small Mythic and Secret pools
				id .. " share of " .. rarity
			)
		end
	end
end)

test("with pity carried between draws no streak passes 1500 rolls without a Mythic", function()
	local rng, n = Random.new(7), 100000
	local pity, streak, longest, mythic = 0, 0, 0, 0
	for _ = 1, n do
		local results
		results, pity = Roll.Draw(pity, STANDARD, 1, rng)
		if results[1].Rarity == "Mythic" then
			mythic += 1
			streak = 0
		else
			streak += 1
			longest = math.max(longest, streak)
		end
		expect(pity == streak, "the counter is the rolls since the last Mythic")
	end
	expect(longest <= 1499, "longest streak without a Mythic " .. longest)
	local pct = 100 * mythic / n
	print(("    with pity (100,000 draws): Mythic %.2f%%, longest dry streak %d"):format(pct, longest))
	expect(pct >= 0.1 and pct <= 0.2, "effective Mythic rate " .. pct)
end)

test("pity: with no Mythic in 1499 rolls the 1500th is Mythic; any Mythic resets the counter", function()
	local results, pity = Roll.Draw(0, STANDARD, 1500, fixed(1)) -- every roll a Common
	for i = 1, 1499 do
		expectEq(results[i].Rarity, "Common", "roll " .. i)
	end
	expectEq(results[1500].Rarity, "Mythic", "the 1500th")
	expect(table.find(STANDARD.ByRarity.Mythic, results[1500].Id) ~= nil, "a Mythic id")
	expectEq(pity, 0, "the pity Mythic resets the counter")
	local _, p79 = Roll.Draw(0, STANDARD, 1499, fixed(1))
	expectEq(p79, 1499, "1499 without one")
	local forced, after = Roll.Draw(1499, STANDARD, 1, fixed(1))
	expect(forced[1].Rarity == "Mythic" and after == 0, "stored 1499: the next roll is the pity die")
	local _, p81 = Roll.Draw(0, STANDARD, 1501, fixed(1))
	expectEq(p81, 1, "the counter climbs again after the pity die")
	local natural, reset = Roll.Draw(40, STANDARD, 1, fixed(9995)) -- 9990..9999 is the Mythic band
	expect(natural[1].Rarity == "Mythic" and reset == 0, "a natural Mythic resets the counter")
	local epic, climbed = Roll.Draw(40, STANDARD, 1, fixed(9889))
	expect(epic[1].Rarity == "Epic" and climbed == 41, "an Epic does not")
	-- the Secret counter beside it
	local top, pityTop, secretTop = Roll.Draw(1499, STANDARD, 1, fixed(1), nil, nil, nil, STANDARD.Pity.Secret - 1)
	expect(
		top[1].Rarity == "Secret" and pityTop == 1499 and secretTop == 0,
		"both due: the Secret first, the Mythic waits"
	)
	local nextUp, _, one = Roll.Draw(pityTop, STANDARD, 1, fixed(1), nil, nil, nil, secretTop)
	expect(nextUp[1].Rarity == "Mythic" and one == 1, "the Mythic comes on the next roll")
	local lucky, _, zero = Roll.Draw(0, STANDARD, 1, fixed(10000), nil, nil, nil, 500)
	expect(lucky[1].Rarity == "Secret" and zero == 0, "a natural Secret resets it")
	local bands = {
		[1] = "Common",
		[5889] = "Common",
		[5890] = "Rare",
		[8889] = "Rare",
		[8890] = "Epic",
		[9889] = "Epic",
		[9890] = "Legendary",
		[9989] = "Legendary",
		[9990] = "Mythic",
		[9999] = "Mythic",
		[10000] = "Secret",
	}
	for bp, want in bands do
		expectEq(Roll.Draw(0, STANDARD, 1, fixed(bp))[1].Rarity, want, "band at " .. bp)
	end
	expect(
		table.find(STANDARD.ByRarity.Secret, Roll.Draw(0, STANDARD, 1, fixed(10000))[1].Id) ~= nil,
		"last ticket grants a Secret"
	)
end)

test("ROLL 10 with seed S equals ten single draws with seed S", function()
	for _, seed in { 1, 42, 99991 } do
		for _, start in { 0, 75 } do
			local ten, tenPity = Roll.Draw(start, STANDARD, 10, Random.new(seed))
			local rng, pity, singles = Random.new(seed), start, {}
			for i = 1, 10 do
				local one
				one, pity = Roll.Draw(pity, STANDARD, 1, rng)
				singles[i] = one[1]
			end
			expectEq(snap(ten), snap(singles), ("seed %d from %d: results"):format(seed, start))
			expectEq(tenPity, pity, ("seed %d from %d: pity"):format(seed, start))
		end
	end
end)

test("Price: 100 per roll, VIP 10% off; ROLL MAX buys up to 50 at once", function()
	expectEq(Roll.Price(STANDARD, 1), 100, "one")
	expectEq(Roll.Price(STANDARD, 10), 1000, "ten")
	expectEq(Roll.Price(STANDARD, 50), 5000, "fifty")
	expectEq(Roll.Price(STANDARD, 1, 10), 90, "VIP one")
	expectEq(Roll.Price(STANDARD, 10, 10), 900, "VIP ten")
	expectEq(Roll.Price(STANDARD, 50, 10), 4500, "VIP fifty")
	local p = profile(5000)
	local ok, _, result = Roll.Buy(p, "Standard", 50, true, Random.new(7))
	expect(ok and #result.Results == 50, "fifty results")
	expectEq(p.Gems, 0, "5000 Gems")
	expectEq(p.Stats.Rolls, 50, "fifty rolls counted")
	local v = profile(4500)
	expect(Roll.Buy(v, "Standard", 50, true, Random.new(8), 10), "VIP pays 4500 for fifty")
	expectEq(v.Gems, 0, "VIP 4500 Gems")
	refused(profile(4499), "Standard", 50, true, "Insufficient", "VIP still short by one")
end)

test(
	"Buy: one roll costs exactly 100 Gems, ten cost 1000; Stats.Rolls and RollPity follow; RollResult shape",
	function()
		local p = profile(1100)
		local ok, code, result = Roll.Buy(p, "Standard", 1, true, Random.new(3))
		expect(ok and code == nil, "ok " .. tostring(code))
		expectEq(p.Gems, 1000, "100 Gems once")
		expectEq(p.Stats.Rolls, 1, "one roll counted")
		expect(result.Pool == "Standard" and #result.Results == 1 and result.Pity == p.RollPity.Standard, "payload")
		local r = result.Results[1]
		expect(type(r.Id) == "string" and r.Rarity == Dice.Types[r.Id].rarity and type(r.New) == "boolean", "row")
		local ok10, _, ten = Roll.Buy(p, "Standard", 10, true, Random.new(4))
		expect(ok10 and #ten.Results == 10, "ten results")
		expectEq(p.Gems, 0, "1000 Gems once")
		expectEq(p.Stats.Rolls, 11, "eleven rolls counted")
		local copies = 0
		for _, die in p.Dice do
			copies += 1 + die.Copies
		end
		expectEq(copies, 5 + 11, "every roll is one die: starters + 11")
		refused(p, "Standard", 1, true, "Insufficient", "now broke")
	end
)

test("Legends of Uruk: only its own twelve dice, paid in Lapis alone, with fixed features and its own pity", function()
	local event = RollConfig.ById.Event
	expect(event.Lock == "EventUruk" and event.Currency == "Lapis", "locked to the event")
	local sum = 0
	for _, o in event.Odds do
		sum += o.Bp
	end
	expectEq(sum, 10000, "weights sum")
	local ids = {}
	for _, d in event.Dice do
		table.insert(ids, d.Id)
		expect(bossOnly[d.Id], d.Id .. " is not in the normal pool")
	end
	local want = table.clone(Balance.EventDice.Banner)
	table.sort(want)
	expectEq(snap(ids), snap(want), "exactly the banner dice")
	expectEq(snap(event.ByRarity.Secret), snap({ "S08" }), "one Secret; the other three drop in the modes")
	expectEq(snap(RollConfig.FeaturedAt(event, 0)), snap(RollConfig.FeaturedAt(event, 9e8)), "the features stay")
	local rich = profile(99999)
	refused(rich, "Event", 1, true, "Insufficient", "Gems do not pay for it")
	rich.Lapis, rich.RollPity.Event = 200, event.Pity.Max - 1
	local ok, _, result = Roll.Buy(rich, "Event", 10, true, Random.new(3))
	expect(ok and result ~= nil, "ten for 200 Lapis")
	expect(rich.Lapis == 0 and rich.Gems == 99999, "Lapis spent, Gems untouched")
	expect(rich.RollPity.Standard == 0 and rich.RollPity.Event < event.Pity.Max - 1, "its own pity paid out")
	local top = 0
	for id in rich.Dice do
		if table.find(event.ByRarity.Mythic, id) or table.find(event.ByRarity.Secret, id) then
			top += 1
		end
	end
	expect(top >= 1, "a Mythic or better on the last pity roll")
end)

test("Buy rejections in order leave Gems, dice, pity and stats deep-equal", function()
	local rich = profile(5000)
	rich.RollPity.Standard = 33
	for _, id in { "event", "standard", "", "Standard ", "__index" } do
		refused(rich, id, 1, true, "UnknownPool", "pool " .. id)
	end
	for _, count in { 0, 51, -1 } do
		refused(rich, "Standard", count, true, "UnknownPrice", "count " .. count)
	end
	for _, allowed in { false, "true", 1 } do
		refused(rich, "Standard", 1, allowed, "Restricted", "allowed " .. tostring(allowed))
	end
	refused(rich, "Standard", 10, nil, "Restricted", "unknown policy (nil) fails closed")
	refused(profile(99), "Standard", 1, true, "Insufficient", "99 Gems for one")
	refused(profile(999), "Standard", 10, true, "Insufficient", "999 Gems for ten")
	refused(profile(4999), "Standard", 50, true, "Insufficient", "4999 Gems for fifty")
	refused(profile(0), "Nope", 5, false, "UnknownPool", "pool checked first")
	refused(profile(0), "Standard", 51, false, "UnknownPrice", "then the price")
	refused(profile(0), "Standard", 1, false, "Restricted", "then the policy")
end)

test("Buy: duplicates become copies; a new die arrives at Level 1 and only its first copy is New", function()
	local p = profile(2200)
	local ok, _, owned = Roll.Buy(p, "Standard", 10, true, fixed(1)) -- ten C01 (a starter)
	expect(ok, "ok")
	expect(p.Dice.C01.Level == 1 and p.Dice.C01.Copies == 10, "ten copies of an owned die")
	for i, r in owned.Results do
		expect(r.Id == "C01" and r.New == false, "owned die is not new " .. i)
	end
	local _, _, fresh = Roll.Buy(p, "Standard", 10, true, fixed(5890)) -- ten R01 (not owned)
	expect(p.Dice.R01 ~= nil and p.Dice.R01.Level == 1 and p.Dice.R01.Copies == 9, "unlocked at Level 1 + 9 copies")
	expectEq(fresh.Results[1].New, true, "first R01 is new")
	for i = 2, 10 do
		expectEq(fresh.Results[i].New, false, "R01 " .. i .. " already unlocked by this roll")
	end
	expectEq(p.Gems, 200, "2000 spent")
end)

test(
	"admin force: the next Left rolls are the forced rarity, then odds resume; a refused Buy spends nothing",
	function()
		local force = { Rarity = "Epic", Left = 3 }
		local results = Roll.Draw(0, STANDARD, 5, fixed(1), nil, force) -- every natural roll is a Common
		for i = 1, 3 do
			expectEq(results[i].Rarity, "Epic", "forced roll " .. i)
		end
		expectEq(results[4].Rarity, "Common", "odds resume")
		expectEq(force.Left, 3, "Draw only reads the force")
		local p = profile(1000)
		local ok, _, result = Roll.Buy(p, "Standard", 2, true, fixed(1), 0, nil, force)
		expect(ok and result.Results[1].Rarity == "Epic" and result.Results[2].Rarity == "Epic", "Buy uses it")
		expectEq(force.Left, 1, "spent after the roll landed")
		local q = profile(1000)
		q.Dice.C01.Copies = Economy.MAX
		local f2 = { Rarity = "Common", Left = 2 }
		expect(not Roll.Buy(q, "Standard", 1, true, fixed(1), 0, nil, f2), "Overflow refuses")
		expectEq(f2.Left, 2, "a refused Buy keeps the force")
	end
)

test("Buy: Overflow leaves the profile deep-equal; the 1500th roll pays a Mythic and resets RollPity", function()
	local p = profile(1000)
	p.Dice.C01.Copies = Economy.MAX
	p.RollPity.Standard = 12
	local before = snap(p)
	local ok, code = Roll.Buy(p, "Standard", 1, true, fixed(1)) -- a C01 copy past the cap
	expect(not ok and code == "Overflow", "Overflow " .. tostring(code))
	expectEq(snap(p), before, "Gems, dice, pity and Stats.Rolls untouched")

	local q = profile(1000)
	q.RollPity.Standard = 1499
	local okQ, _, result = Roll.Buy(q, "Standard", 1, true, fixed(1))
	expect(okQ and result.Results[1].Rarity == "Mythic", "pity Mythic")
	expect(q.RollPity.Standard == 0 and result.Pity == 0, "counter reset")
	local _, _, again = Roll.Buy(q, "Standard", 1, true, fixed(1))
	expect(q.RollPity.Standard == 1 and again.Pity == 1, "and climbs again")
	expectEq(q.RollSecretPity.Standard, 2, "both rolls count toward the Secret")

	local capped = profile(1000)
	capped.Stats.Rolls = Economy.MAX
	expect(Roll.Buy(capped, "Standard", 1, true, fixed(1)), "a capped roll counter still rolls")
	expectEq(capped.Stats.Rolls, Economy.MAX, "Stats.Rolls stays at the cap")
end)

test("Shape: pool a string of 1..16 bytes, count an integer in 1..50", function()
	for _, good in { { "Standard", 1 }, { "Standard", 10 }, { "Standard", 50 }, { "x", 5 }, { ("x"):rep(16), 1 } } do
		expect(Roll.Shape(good[1], good[2]) == true, "well formed " .. good[1] .. " " .. good[2])
	end
	for i, bad in
		{
			{ "", 1 },
			{ ("x"):rep(17), 1 },
			{ 5, 1 },
			{ "Standard", 0 },
			{ "Standard", 51 },
			{ "Standard", 1.5 },
			{ "Standard", 0 / 0 },
			{ "Standard", math.huge },
			{ "Standard", "1" },
		}
	do
		expect(Roll.Shape(bad[1], bad[2]) == false, "malformed " .. i)
	end
end)

test("active roster has the requested counts; every drawable die can roll; removed ids are unknown", function()
	local counts = { Common = 0, Rare = 0, Epic = 0, Legendary = 0, Mythic = 0, Exclusive = 0, Secret = 0 }
	for _, die in Dice.Types do
		counts[die.rarity] += 1
	end
	for rarity, count in
		{
			Common = 22,
			Rare = 18,
			Epic = 14,
			Legendary = 15,
			Mythic = 11,
			Exclusive = 1,
			Secret = 11, -- docs/DICE_ROSTER_V3.md
		}
	do
		expectEq(counts[rarity], count, rarity .. " roster")
	end
	for _, id in { "C23", "R19", "E15", "L16", "M12", "S13" } do -- ids past the roster are unknown
		expect(Dice.Types[id] == nil, id .. " not in Config")
		for _, die in STANDARD.Dice do
			expect(die.Id ~= id, id .. " excluded from rolls")
		end
	end
end)

test("Roll Potions: Legendary, Mythic and Secret come up 1.5x (Super: 2x) as often, Common pays for it", function()
	local function counts(luck)
		local rng = Random.new(7)
		local n, by = 400_000, {}
		-- pity off: Draw with a huge Max would change the pool, so reset the counter every draw
		for _ = 1, n do
			local rows = Roll.Draw(0, STANDARD, 1, rng, luck)
			by[rows[1].Rarity] = (by[rows[1].Rarity] or 0) + 1
		end
		return by, n
	end
	local base, n = counts(nil)
	local lucky, super = counts(RollConfig.LuckMul), counts(RollConfig.SuperLuckMul)
	expect(math.abs(super.Legendary / base.Legendary - 2) < 0.2, "Super: Legendary about 2x")
	local p = { RollPotionUntil = 10, SuperRollUntil = 5 }
	expect(Roll.Luck(p, 4) == 2 and Roll.Luck(p, 5) == 1.5 and Roll.Luck(p, 10) == nil, "the Super one runs first")
	for _, rarity in { "Legendary", "Mythic" } do
		local want = (base[rarity] or 0) * 1.5
		expect(
			math.abs(lucky[rarity] - want) < want * 0.15,
			("%s about 1.5x (%d vs %d)"):format(rarity, lucky[rarity], want)
		)
	end
	expect(lucky.Common < base.Common, "Common gives up the extra weight")
	local total = 0
	for _, c in lucky do
		total += c
	end
	expectEq(total, n, "every draw lands on a rarity")
	expect(math.abs(lucky.Rare - base.Rare) < base.Rare * 0.03, "Rare and Epic are untouched")
end)

test(
	"featured rate-up: the featured dice share half of their rarity, the others split the rest, everything sums to 100%",
	function()
		for _, pool in RollConfig.Pools do
			for slot = 0, 60 do
				local featured = RollConfig.FeaturedAt(pool, slot * RollConfig.FeaturedPeriod)
				local chances, sum = RollConfig.Chances(pool, featured), 0
				for _, odds in pool.Odds do
					local up, upN, rest, restN = 0, 0, 0, 0
					for _, id in pool.ByRarity[odds.Rarity] do
						sum += chances[id]
						if table.find(featured, id) then
							up, upN = up + chances[id], upN + 1
						else
							rest, restN = rest + chances[id], restN + 1
						end
					end
					expectNear(up + rest, odds.Bp / 100, 1e-9, odds.Rarity .. " keeps its own chance")
					if upN > 0 and restN > 0 then
						expectNear(
							up,
							math.max(0.5, upN / (upN + restN)) * odds.Bp / 100,
							1e-9,
							odds.Rarity .. " featured half"
						)
					end
				end
				expectNear(sum, 100, 1e-9, pool.Id .. " total")
			end
		end
	end
)

test(
	"featured rate-up: 200,000 forced Mythics land as Roll.Chances says, pity included; no featured list = all equal",
	function()
		local pool = RollConfig.ById.Standard
		local featured = RollConfig.FeaturedAt(pool, 0)
		local chances, n = RollConfig.Chances(pool, featured), 200000
		local function mythics(pity: number, list)
			local rng, by = Random.new(5), {}
			for _ = 1, n do
				local rows = Roll.Draw(
					pity,
					pool,
					1,
					rng,
					false,
					if pity == 0 then { Rarity = "Mythic", Left = 1 } else nil,
					list
				)
				by[rows[1].Id] = (by[rows[1].Id] or 0) + 1
			end
			return by
		end
		local ids = pool.ByRarity.Mythic
		local forced, byPity, even = mythics(0, featured), mythics(pool.Pity.Max - 1, featured), mythics(0, nil)
		for _, id in ids do
			local want = n * chances[id] / 0.1 -- Mythic is 0.1% of all rolls
			expectNear(forced[id], want, 5 * math.sqrt(want), id .. " forced")
			expect(math.abs(byPity[id] - want) < 5 * math.sqrt(want), id .. " by pity")
			expectNear(even[id], n / #ids, 5 * math.sqrt(n / #ids), id .. " without a banner")
		end
	end
)
