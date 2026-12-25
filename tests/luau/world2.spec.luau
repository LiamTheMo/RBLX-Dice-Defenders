-- World 2 wiring: the run's world (default 1, only 1|2), the admin shape, and the map path/shift selection.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Admin = require(Server.Rules.Admin)
local Dice = require(Server.Config.Dice)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local function newSolo(world: number?)
	return Match.New(1, Random.new(1), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, world)
end

test("a run defaults to World 1 in every mode", function()
	expect(Match.New(1, Random.new(1), 0, Dice.Deck).world == 1, "solo")
	expect(Match.New(1, Random.new(1), 0, Dice.Deck, Dice.Deck).world == 1, "coop")
	expect(Match.NewDuel(1, Random.new(1), 0, Dice.Deck, Dice.Deck).world == 1, "duel")
end)

test("Worlds 2-4 are carried through, bad values fall back to 1", function()
	expect(newSolo(2).world == 2 and newSolo(3).world == 3 and newSolo(4).world == 4, "solo 2-4")
	expect(Match.NewDuel(1, Random.new(1), 0, Dice.Deck, Dice.Deck, 2).world == 2, "duel 2")
	for _, bad in { 0, 5, -1, 1.5, "2", true, math.huge, 0 / 0 } do
		expect(Match.ValidWorld(bad) == 1, "invalid " .. tostring(bad))
	end
end)

test("the admin World action only accepts 1-4", function()
	expect(Admin.Shape("World", 5, "World", "2", 0), "2")
	expect(Admin.Shape("World", 5, "World", "1", 0), "1")
	expect(Admin.Shape("World", 5, "World", "4", 0), "4")
	expect(not Admin.Shape("World", 5, "World", "5", 0), "5")
	expect(not Admin.Shape("World", 5, "Gold", "2", 0), "wrong kind")
	expect(not Admin.Shape("World", 5, "World", "2", 1), "quantity")
	expect(not Admin.Shape("World", 5, "World", "02", 0), "non-canonical id")
	expect(not Admin.Shape("World", 5.5, "World", "2", 0), "fractional userId")
	expect(not Admin.Shape("World", 0, "World", "2", 0), "zero userId")
end)

test("World 1 map path and shift are unchanged", function()
	for _, key in { "Solo", "Coop", "Duel" } do
		expect(#Layout.MapPath(key, 1) == 1 and Layout.MapPath(key, 1)[1] == key, key .. " path")
		expect(Layout.MapPath(key, nil)[1] == key, key .. " nil world")
	end
	expect(Layout.MapShift("Solo", 1) == Layout.ORIGIN.X - Layout.SOLO_MAP_X, "solo shift")
	expect(Layout.MapShift("Coop", 1) == Layout.COOP_ORIGIN.X - Layout.COOP_MAP_X, "coop shift")
	expect(Layout.MapShift("Duel", 1) == Layout.DUEL_ORIGIN.X - Layout.DUEL_MAP_X, "duel shift")
end)

test("World 2 picks Maps.World2.<mode> and shifts from the W2 authored X to the per-mode origin", function()
	local path = Layout.MapPath("Coop", 2)
	expect(path[1] == "World2" and path[2] == "Coop", "path")
	expect(Layout.MapShift("Solo", 2) == Layout.ORIGIN.X - Layout.W2_MAP_X.Solo, "solo")
	expect(Layout.MapShift("Duel", 2) == Layout.DUEL_ORIGIN.X - Layout.W2_MAP_X.Duel, "duel")
	expect(Layout.MapShift("Coop", 2) == Layout.COOP_ORIGIN.X - Layout.W2_MAP_X.Coop, "coop")
end)

local function snapshotRoutes()
	local out = {}
	for _, key in { "Solo", "Coop", "Duel" } do
		for seat = 1, if key == "Solo" then 1 else 2 do
			out[key .. seat] = {
				Layout.PositionAt(0, seat, key),
				Layout.PositionAt(40, seat, key),
				Layout.PositionAt(Layout.PathLength, seat, key),
			}
		end
	end
	return out
end

test("World 2 routes: default 1, clamp, endpoints, constant Y, monotonic, World 1 untouched", function()
	expect(Layout.World() == 1, "default")
	local w1 = snapshotRoutes()
	for _, bad in { 0, 7, -1, 1.5, 0 / 0 } do -- 5 is the raid street
		Layout.SetWorld(bad)
		expect(Layout.World() == 1, "clamp " .. tostring(bad))
	end
	Layout.SetWorld(2)
	expect(Layout.World() == 2, "set 2")
	for _, key in { "Solo", "Coop", "Duel" } do
		for seat = 1, if key == "Solo" then 1 else 2 do
			local path = Layout.Path(seat, key)
			expect(Layout.PositionAt(0, seat, key) == path[1], key .. seat .. " start")
			expect(Layout.PositionAt(Layout.PathLength, seat, key) == path[#path], key .. seat .. " end")
			expect(Layout.PositionAt(Layout.PathLength + 50, seat, key) == path[#path], key .. seat .. " clamp")
			for _, p in path do
				expect(p.Y == Layout.Y, key .. " Y")
			end
			local prev, travelled = path[1], 0
			for d = 0, Layout.PathLength, 4 do
				local p = Layout.PositionAt(d, seat, key)
				expect((p - prev).Magnitude >= 0, "x")
				travelled += (p - prev).Magnitude
				prev = p
			end
			expect(travelled > 0, key .. " moves")
		end
	end
	expect(
		(Layout.Path(1, "Solo")[1] - Layout.ORIGIN - Vector3.new(-28, Layout.Y, -20)).Magnitude < 0.001,
		"solo entrance"
	)
	expect(
		Layout.PositionAt(Layout.PathLength, 1, "Coop").X == Layout.COOP_ORIGIN.X,
		"both co-op lanes end at the middle gate"
	)
	expect(Layout.PositionAt(0, 1, "Duel").X == Layout.DUEL_ORIGIN.X - 56, "duel seat 1 portal")
	expect(Layout.PositionAt(0, 2, "Duel").X == Layout.DUEL_ORIGIN.X + 56, "duel seat 2 portal")
	-- equal timing: the balance distance maps to the same fraction of the route in both worlds
	expect(Layout.PositionAt(Layout.PathLength / 2, 1, "Solo") ~= w1.Solo1[2], "w2 differs")
	Layout.SetWorld(1)
	local again = snapshotRoutes()
	for k, v in w1 do
		for i = 1, 3 do
			expect(again[k][i] == v[i], k .. " w1 restored " .. i)
		end
	end
	expect(Layout.CoopJunction > 0 and Layout.CoopJunction < Layout.CoopPathLength, "junction")
end)

-- Worlds 2-4 rules: own wave pay (Balance.WorldPay), x2 XP and shards, no BestWave, Trait Crystals, x2 enemy HP, no boss dice.
local Quests = require(Server.Rules.Quests)
local Balance = require(Server.Config.Balance)
local Formulas = require(Server.Rules.Formulas)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local DAY = 86400

test("a plain wave pays the owner's numbers in every world", function()
	local want = { { 15, 10, 0 }, { 20, 15, 0.5 }, { 25, 20, 0.75 }, { 30, 25, 0.75 } } -- gold, gems, crystal %
	for world, w in want do
		local mul = Formulas.WorldMul(world)
		expectEq(math.floor(Formulas.WaveGold(1) * mul.Gold), w[1], "gold, world " .. world)
		expectEq(math.floor(Formulas.WaveGems(1) * mul.Gems), w[2], "gems, world " .. world)
		expectEq(Balance.WorldPay[world].CrystalPct, w[3], "crystal chance, world " .. world)
	end
end)

test("a World 2 run pays its own rate, adds the rolled crystals and never raises BestWave", function()
	local now = 20000 * DAY
	local p1, p2 = ProfileSchema.Default(), ProfileSchema.Default()
	local ok1, b1 = Quests.SettleRun(p1, 1, 20, 100, now, nil, 0, {}, {})
	local ok2, b2 = Quests.SettleRun(p2, 1, 20, 100, now, nil, 0, {}, {}, 2, 3)
	expect(ok1 and ok2, "both pay")
	expectEq(b2.Gold, math.floor(b1.Gold * 20 / 15), "gold 20 per 15")
	expectEq(b2.Gems, math.floor(b1.Gems * 15 / 10), "gems 15 per 10")
	expectEq(b2.Xp, math.floor(b1.Xp * Balance.World2.RewardMul), "xp x2")
	expectEq(b2.TraitCrystals, 3, "crystals")
	expectEq(p2.TraitCrystals - p1.TraitCrystals, 3, "crystals landed on the profile")
	expect(p1.BestWave == 20 and p2.BestWave == 0, "World 2 waves leave BestWave alone")
end)

test("World 2 shard drop chances are x2", function()
	local drop = Balance.TabletDrops[1]
	local seen = 0
	local saved = Quests.Rng
	Quests.Rng = {
		NextNumber = function()
			return 0.05 * 0.99
		end,
	} -- 4.95%: under World 2's 6%, over World 1's 4%
	for _ = 1, 3 do
		if Quests.WaveDrops(drop.From, false, 2) ~= nil then
			seen += 1
		end
	end
	local base = Quests.WaveDrops(drop.From, false, 1)
	Quests.Rng = saved
	expect(seen == 3 and (base == nil or base[drop.Item] == nil), "common shard rolls through only in World 2")
end)

test("World 2 Infinite enemies have the world's own HP", function()
	local a, b = newSolo(1), newSolo(2)
	for _, s in { a, b } do
		s.phase = "Playing"
		for t = 1, 400 do -- Step clamps dt, so walk the clock up to the first wave
			Match.Step(s, t * 0.25)
			if s.wave >= 1 then
				break
			end
		end
	end
	expect(#a.queue > 0 and #b.queue > 0, "both waves queued")
	expectEq(
		b.queue[1].hp,
		math.floor(a.queue[1].hp * Balance.WorldHpMul[2] / Balance.WorldHpMul[1] + 0.5),
		"slot 1 HP x4"
	)
end)

for world, mapX in { [2] = Layout.W2_MAP_X, [3] = Layout.W3_MAP_X, [4] = Layout.W4_MAP_X } do
	test(`World {world}: own map, World 1's co-op junction, side-by-side boards, routes clear of every cell`, function()
		expectEq(table.concat(Layout.MapPath("Coop", world), "."), `World{world}.Coop`, "map path")
		expectEq(Layout.MapShift("Solo", world), Layout.ORIGIN.X - mapX.Solo, "map shift")
		local w1Coop = Layout.Path(1, "Coop")
		Layout.SetWorld(world)
		expect(
			(Layout.PositionAt(Layout.PathLength, 1, "Coop") - w1Coop[#w1Coop]).Magnitude < 1,
			"co-op exit as in World 1"
		)
		expect(
			(Layout.PositionAt(Layout.CoopJunction, 1, "Coop") - Layout.PositionAt(Layout.CoopJunction, 2, "Coop")).Magnitude
				< 0.5,
			"the co-op lanes meet at the server's junction distance"
		)
		for _, key in { "Solo", "Coop", "Duel" } do
			for seat = 1, if key == "Solo" then 1 else 2 do
				for d = 0, Layout.PathLength, 2 do
					local p = Layout.PositionAt(d, seat, key)
					expectEq(p.Y, Layout.Y, key .. " Y")
					for viewer = 1, if key == "Solo" then 1 else 2 do
						for cell = 1, 15 do
							local c = Layout.CellPosition(cell, viewer, key)
							expect(
								math.max(math.abs(p.X - c.X), math.abs(p.Z - c.Z)) >= 5,
								`{key} S{seat} route crosses cell {cell}`
							)
						end
					end
				end
				expectEq(Layout.DiceYaw(key, seat), math.pi, "every seat is seen from the south")
			end
		end
		Layout.SetWorld(1)
	end)
end
