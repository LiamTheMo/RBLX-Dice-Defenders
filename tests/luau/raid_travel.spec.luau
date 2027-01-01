-- The travelling board of the Legends of Uruk raids (server Rules/RaidTravel, run by RaidFight; Config/Raids Fight.Travel).
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local RaidFight = require(Server.Rules.RaidFight)
local RaidTravel = require(Server.Rules.RaidTravel)
local Config = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)
local RaidStops = require(Shared.RaidStops)
local Rules = require(Shared.RaidRules)

local WALLS, FLOOD = Config.List[9], Config.List[12]

local function die(id: number, pip: number, type: string?, cd: number?)
	return { id = id, type = type or Dice.Deck[1], pip = pip, cd = cd or 1e9, hits = 0 }
end

local function run(raid, coop: boolean?)
	local s = Match.New(7, Random.new(3), 0, Dice.Deck, if coop then Dice.Deck else nil)
	s.stage = raid.Stage
	Match.SetModifier(s, raid.Modifier)
	s.t = 0
	local function step(seconds: number, done: (() -> any)?): boolean
		for _ = 1, math.floor(seconds / 0.05 + 0.5) do
			s.t += 0.05
			s.lives = math.max(s.lives, 3)
			Match.Step(s, s.t)
			if done and done() then
				return true
			end
		end
		return false
	end
	expect(
		step(12, function()
			return s.fight
		end),
		"the fight begins"
	)
	return s, step
end

local function toEnd(s) -- his last hit points of this phase
	local boss = s.fight.boss
	boss.hp = math.max(boss.floor or 0, 0)
end

test("the first stops are known before the boss stands, and are the ones the fight then names", function()
	for _, raid in { WALLS, FLOOD } do
		local s = Match.New(7, Random.new(3), 0, Dice.Deck)
		Match.SetModifier(s, raid.Modifier)
		local early = RaidFight.FirstStops(s)
		for t = 1, 200 do
			Match.Step(s, t * 0.05)
		end
		local travel = RaidFight.View(s, 1).Travel
		expect(travel.N == 1 and RaidFight.FirstStops(s) == nil, "the fight has begun")
		expectEq(early.Kind .. early.Stop .. early.Ahead, travel.Kind .. travel.Stop .. travel.Ahead)
	end
	expectEq(RaidFight.FirstStops(Match.New(7, Random.new(3), 0, Dice.Deck)), nil, "no other run has stops")
end)

test("dice reach only the road beside them, the middle never the boss", function()
	local s, step = run(WALLS)
	step(0.2)
	expectEq(s.roads.shape, "Twin", "forest")
	local boss = s.fight.boss
	local left = { hp = 1, road = 1, dist = 60 }
	local right = { hp = 1, road = 2, dist = 60 }
	for cell, want in { [1] = { true, false }, [7] = { true, false }, [3] = { true, true }, [10] = { false, true } } do
		expectEq(RaidTravel.Reaches(s, 1, cell, left), want[1], "left road from " .. cell)
		expectEq(RaidTravel.Reaches(s, 1, cell, right), want[2], "right road from " .. cell)
	end
	expectEq(boss.road, 1)
	expect(RaidTravel.Reaches(s, 1, 6, boss), "beside him")
	expect(not RaidTravel.Reaches(s, 1, 8, boss), "the middle does not reach him")
	expect(not RaidTravel.Reaches(s, 1, 5, boss), "nor the other side")
	s.ruleLong = true
	expect(RaidTravel.Reaches(s, 1, 8, boss), "Long Arms")
end)

test("a die on the wrong side does the boss no harm, on his side it does", function()
	for cell, hurt in { [5] = false, [8] = false, [1] = true } do
		local s, step = run(WALLS)
		s.pending = {}
		s.board[cell] = die(1, 5, nil, 0)
		step(1.5)
		expectEq(s.fight.boss.hp < s.fight.boss.maxHp, hurt, "cell " .. cell)
	end
end)

test(
	"no blow carries the boss past a stop; then the board rides, the roads are cleared and a card is offered",
	function()
		local s, step = run(WALLS)
		step(14, function()
			return #s.enemies > 3
		end)
		expect(#s.enemies > 3, "guards walk")
		local roads = {}
		for _, e in s.enemies do
			if not e.standing then
				roads[e.road] = true
			end
		end
		expect(roads[1] and roads[2], "down both roads")
		local boss = s.fight.boss
		expectNear(boss.floor, boss.maxHp / 2, 1)
		boss.hp = boss.floor + 1
		s.board[1] = die(1, 7, nil, 0)
		s.board[2] = die(2, 7, nil, 0)
		expect(
			step(12, function()
				return s.travel.rideUntil
			end),
			"off"
		)
		expectNear(boss.hp, boss.maxHp / 2, 1, "he waits at the next stop with all of the phase")
		expectEq(#s.enemies, 1, "only he comes along")
		expect(boss.away, "out of reach")
		local view = RaidFight.View(s, 1).Travel
		expect(view.RideTo == "Market" and #view.Offer.Options == 3, "a ride and three cards")
		expect(RaidFight.Pick(s, 1, 2), "taken")
		expectEq(s.travel.cards.picked[1][1], view.Offer.Options[2])
		step(WALLS.Modifier.Fight.Travel.Ride + 0.2)
		expectEq(s.travel.stop, "Market")
		expect(not boss.away and s.roads.shape == "Long", "there")
		expectEq(s.fight.phase, 2)
	end
)

test("he changes roads after a warning, and comes back into reach of other dice", function()
	local s, step = run(WALLS)
	expect(
		step(90, function()
			return s.travel.next
		end),
		"marked"
	)
	local to = s.travel.next.place
	expect(to.road ~= s.fight.boss.road, "another road")
	step(WALLS.Modifier.Fight.Travel.Warn + 0.1)
	expectEq(s.fight.boss.road, to.road)
	expect(RaidTravel.Reaches(s, 1, 5, s.fight.boss), "now from the right")
end)

test("TURN swings the board round, then has to load; a chained die keeps its place", function()
	local s, step = run(WALLS)
	s.board =
		{ false, false, false, false, false, false, false, false, false, false, false, false, false, false, false }
	s.board[1], s.board[7], s.board[2] = die(1, 3), die(2, 4), die(3, 2)
	s.board[2].lockedBy = 99
	expect(Match.TurnBoard(s, 1), "turned")
	expect(s.board[15] and s.board[15].id == 1 and s.board[9].id == 2, "half a turn")
	expectEq(s.board[2].id, 3, "chained")
	expect(not Match.TurnBoard(s, 1), "loading")
	step(WALLS.Modifier.Fight.Travel.Turn + 0.2)
	s.board[1], s.board[2] = die(9, 1), false
	expect(Match.TurnBoard(s, 1), "again")
	expect(not Match.TurnBoard((run(FLOOD)), 1), "a barge does not turn")
end)

test("the water climbs row by row, dice under it rest, a merge bails, full it costs a life", function()
	local s, step = run(FLOOD)
	s.pending = {}
	s.water = 0.4
	s.board[13], s.board[14], s.board[1] = die(1, 2), die(2, 2), die(3, 2)
	step(0.05)
	expectEq(RaidTravel.Rows(s), 1)
	expect(s.board[13].wet and not s.board[1].wet, "the front row")
	local before = s.water
	expect(Match.TryMerge(s, 13, 14, 1), "merge")
	step(0.05)
	expect(s.water < before, "bailed")
	local lives = 3
	s.water = 0.9999
	s.lives = lives
	s.t += 0.05
	Match.Step(s, s.t)
	expectEq(s.lives, lives - 1, "a life")
	expect(s.water < 0.6, "and it falls back")
end)

-- The drowned pair play against the barge itself: what they put up is an object of BossAbilityLib with Leak or Plug.
local function untilObject(kind: string, index: number)
	local s, step = run(FLOOD)
	expect(
		step(400, function()
			local boss = s.fight.boss
			if boss then
				boss.hp = math.min(boss.hp, math.max(boss.floor or 0, if s.fight.index < index then 0 else 1))
			end
			s.water = math.min(s.water or 0, 0.5)
			for _, obj in s.objects or {} do
				if obj.kind == kind then
					return true
				end
			end
			return false
		end),
		kind .. " comes"
	)
	step(0.1)
	return s, step, s.objects[1]
end

test("the drowned king's gate lets the water in faster; broken, it takes water with it", function()
	local s, step, gate = untilObject("SunkenGate", 1)
	local view = RaidFight.View(s, 1).Travel
	expect(view.Leak and view.Plug == nil, "the players are told")
	s.water = 0.4
	step(1)
	local fast = s.water - 0.4
	s.water = 0.4
	for _ = 1, gate.maxHits do
		Match.ObjectHit(s, gate.id)
	end
	expect(s.water < 0.2, "a quarter of the board runs out")
	step(0.1)
	expect(RaidFight.View(s, 1).Travel.Leak == nil, "over")
	s.water = 0.4
	step(1)
	expectNear(fast / (s.water - 0.4), 2.5, 0.2, "as fast as the library says")
end)

test("while the drowned Ashtara's star burns no merge bails, broken it does again", function()
	local s, step, star = untilObject("PaleStar", 2)
	expect(RaidFight.View(s, 1).Travel.Plug, "the players are told")
	s.water, s.merges = 0.4, (s.merges or 0) + 3
	step(0.1)
	expect(s.water >= 0.4, "three merges for nothing")
	for _ = 1, star.maxHits do
		Match.ObjectHit(s, star.id)
	end
	step(0.1)
	s.water, s.merges = 0.4, s.merges + 1
	step(0.1)
	expect(s.water < 0.4, "merges bail again")
end)

test("a drowned blow taints a clean die and takes a pip only from a tainted one", function()
	local s, step = run(FLOOD)
	local seen = 0
	step(90, function()
		s.fight.boss.hp = math.max(s.fight.boss.hp, (s.fight.boss.floor or 0) + 1)
		s.water = 0
		s.fight.boss.hp = if s.fight.phase == 2 then s.fight.boss.hp else math.max(s.fight.boss.floor or 0, 0)
		local cut
		for _, c in s.fight.cuts or {} do
			cut = c
		end
		if cut and cut.cells and seen == 0 then
			local clean, black = cut.cells[1], cut.cells[2]
			s.board[clean], s.board[black] = die(901, 4), die(902, 4)
			s.board[black].taint = true
			step(math.max(0, cut.at - s.t) + 0.1)
			expect(s.board[clean].taint and s.board[clean].pip == 4, "clean -> tainted")
			expectEq(s.board[black].pip, 3, "tainted -> a pip")
			seen = 1
		end
		return seen > 0
	end)
	expectEq(seen, 1, "he cut once")
end)

test("a gate takes what it says and gives what it says, no deal twice", function()
	local seen = {}
	for _, deal in Rules.Pools.Barge do
		expect(deal.Price, deal.Id)
		local s = run(FLOOD)
		for cell = 1, 6 do
			s.board[cell] = die(cell, cell)
		end
		for cell = 7, 15 do
			s.board[cell] = false
		end
		s.mp, s.lives = 500, 3
		s.travel.cards.offers[1] = { options = { deal.Id }, at = 1e9 }
		expect(RaidFight.Pick(s, 1, 1), "picked")
		local dice, pips = 0, 0
		for cell = 1, 15 do
			dice += if s.board[cell] then 1 else 0
			pips += if s.board[cell] then s.board[cell].pip else 0
		end
		if deal.Crown then
			expectEq(pips, 19, "the crown")
		elseif deal.Fade then
			expectEq(pips, 16, "a pip each, never the last")
		elseif deal.Lose then
			expectEq(dice, 3, "three dice")
		elseif deal.Silver then
			expectEq(s.mp, 0, "MP")
		end
		expectEq(s.lives, 3 + (deal.Lives or 0), "lives")
		expectNear(s.ruleDmg, deal.Dmg or 0, 1e-9)
		seen[deal.Id] = true
		for n = 1, 40 do
			s.travel.rng = Random.new(n)
			require(Server.Rules.RaidScore).Offer(s, s.travel.cards, Rules.Pools.Barge, 1e9)
			expect(not table.find(s.travel.cards.offers[1].options, deal.Id), "not again")
			s.travel.cards.offers[1] = nil
		end
	end
end)

test("a deal nobody answers costs nothing; a card nobody answers is still given", function()
	local Score = require(Server.Rules.RaidScore)
	local s = run(FLOOD)
	local cards = s.travel.cards
	s.lives = 3
	cards.offers[1] = { options = { "Heart" }, at = 1 }
	Score.Expire(s, cards, 1)
	expectEq(s.lives, 3, "no price")
	expect(not cards.offers[1] and not cards.picked[1], "and no gift")
	cards.offers[1] = { options = { "ExtraLife" }, at = 1 }
	Score.Expire(s, cards, 1)
	expectEq(s.lives, 4, "the first card")
end)

test("both raids can be ridden from the first stop to the last, alone and together", function()
	for index = 7, 12 do
		for _, coop in { false, true } do
			local raid = Config.List[index]
			local s, step = run(raid, coop)
			local stops, want = { s.travel.stop }, 0
			for _, boss in raid.Modifier.Fight.Bosses do
				local last
				for _, phase in boss.Phases do
					expect(RaidStops.List[phase.Stop], phase.Stop)
					want += if phase.Stop ~= last then 1 else 0
					last = phase.Stop
				end
			end
			for _ = 1, 30 do
				step(0.2)
				toEnd(s)
				step(8)
				if stops[#stops] ~= s.travel.stop or s.travel.n > #stops then
					table.insert(stops, s.travel.stop)
				end
				if s.phase ~= "Playing" then
					break
				end
			end
			expectEq(s.phase, "Ended", raid.Id)
			expectEq(s.result, "Cleared", raid.Id)
			expectEq(s.travel.n, want, `{raid.Id} stops: {table.concat(stops, " ")}`)
		end
	end
end)
