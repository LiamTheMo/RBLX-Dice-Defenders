-- The tasks of the two Legends of Uruk raids (server Rules/RaidPlay, run by RaidFight): lights, scales, the charge, the flood, the linked stars, the gates.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local RaidFight = require(Server.Rules.RaidFight)
local RaidPlay = require(Server.Rules.RaidPlay)
local Raids = require(Server.Rules.Raids)
local Config = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local HudLogic = require(Controllers.HudLogic)
local PlayLogic = require(Controllers.Play.PlayLogic)

local WALLS, FLOOD = Config.List[9], Config.List[12]

local function die(id: number, pip: number, type: string?)
	return { id = id, type = type or Dice.Deck[1], pip = pip, cd = 1e9, hits = 0 }
end

local TASKS = {
	Auras = { Kind = "Auras", Count = 2, Seconds = 13 },
	Scales = { Kind = "Scales", Seconds = 16, Grace = 1.5, Hits = 2 },
	Charge = { Kind = "Charge", Seconds = 13, Grace = 1.5, Share = 0.7, Stride = 1.5, Surge = 7 },
	Flood = { Kind = "Flood", Rows = 2, Seconds = 14, Shift = 5 },
	Twins = { Kind = "Twins", Count = 2, Seconds = 14, Grace = 1.5 },
	Herd = { Kind = "Herd", Count = 2, Seconds = 12, Every = 3 },
	Gates = { Kind = "Gates", Count = 3, Seconds = 6, Grace = 1.2, Hits = 2 },
}

-- A run of the first stage's fight with one boss who only sets the task `kind`, with `board` ([cell] = pip, or { pip, deck slot }), at the
-- moment it starts.
local function start(kind: string, board: { [number]: any }, coop: boolean?, change: any?)
	local raid = if kind == "Flood" or kind == "Gates" then FLOOD else WALLS
	local s = Match.New(7, Random.new(3), 0, Dice.Deck, if coop then Dice.Deck else nil)
	s.stage = raid.Stage
	local mod, own = table.clone(raid.Modifier), table.clone(raid.Modifier.Fight.Bosses[1])
	mod.Fight, own.HpShare = table.clone(raid.Modifier.Fight), 1
	local first = { From = 0, Play = table.clone(TASKS[kind]), Rest = 1.5, Stop = own.Phases[1].Stop }
	for key, value in change or {} do
		first.Play[key] = value
	end
	own.Phases, mod.Fight.Bosses = { first }, { own }
	Match.SetModifier(s, mod)
	s.t = 0
	local function step(seconds: number, done: (() -> any)?): boolean
		for _ = 1, math.floor(seconds / 0.05 + 0.5) do
			s.t += 0.05
			Match.Step(s, s.t)
			if done and done() then
				return true
			end
		end
		return false
	end
	step(0.2)
	for seat = 1, if coop then 2 else 1 do
		local cells = Match.Seat(s, seat).board
		for cell, what in board do
			local pip, slot =
				if type(what) == "table" then what[1] else what, if type(what) == "table" then what[2] else 1
			cells[cell] = die(cell, pip, Dice.Deck[slot])
		end
	end
	expect(
		step(12, function()
			return s.fight and s.fight.play
		end),
		"the task comes"
	)
	return s, step, first.Play
end

local function open(s): boolean
	return (s.fight.boss.openUntil or 0) > s.lastNow
end

local function words(s): string
	return HudLogic.fight(RaidFight.View(s, 1), s.lastNow, 1).Text :: string
end

test("junk tasks are refused", function()
	for _, bad in
		{
			{ Kind = "Auras", Seconds = 10 },
			{ Kind = "Scales", Seconds = 10, Grace = 1 },
			{ Kind = "Charge", Seconds = 10, Grace = 1, Share = 2, Stride = 1, Surge = 1 },
			{ Kind = "Flood", Seconds = 10, Rows = 4, Shift = 3 },
			{ Kind = "Twins", Seconds = 10, Count = 5, Grace = 1 },
			{ Kind = "Herd", Seconds = 10, Count = 2, Every = 11 },
			{ Kind = "Gates", Seconds = 10, Count = 9, Grace = 1, Hits = 1 },
		}
	do
		expect(not RaidPlay.Valid(bad), bad.Kind)
	end
end)

test("lights: a merge with a lit die puts it out, the rest cost a pip", function()
	local s, step, cfg = start("Auras", { 1, 1, 2, 2, { 3, 2 } })
	local lights = s.fight.play.lights[1]
	expectEq(#lights, 2, "one light for every merge that can be made")
	expect(string.find(words(s), "MERGE THE LIT DICE 0/2", 1, true), "the call-out")
	local cell = lights[1].Cell
	expect(cell <= 4, "on a die with a partner")
	local mate = if cell % 2 == 1 then cell + 1 else cell - 1
	expect(Match.TryMerge(s, cell, mate, 1), "merged away from the light: it counts")
	expect(lights[1].Out, "out")
	local left = if lights[2].Out then nil else lights[2].Cell
	if left == nil then -- both lights were on one pair
		step(0.1)
		expect(s.fight.play == nil and open(s), "all out")
		return
	end
	local pip = s.board[left].pip
	step(cfg.Seconds + 0.2, function()
		return s.fight.play == nil
	end)
	expectEq(s.fight.played.won, 0.5, "half of it")
	expectEq(if s.board[left] then s.board[left].pip else 0, pip - 1, "the lit die pays")
	expect(open(s), "half an opening")
end)

test("lights: an empty board still gets a task it can do", function()
	local s = start("Auras", {})
	expectEq(#s.fight.play.lights[1], 1, "one light")
end)

test("scales: the need can always be met, both pans level open the boss", function()
	local s, step = start("Scales", { 6, 5, 4, 3, 2, 1 })
	local play = s.fight.play
	local need, pips, cells = play.need[1], {}, { play.pans[1], play.pans[2] }
	for cell = 1, 15 do
		if s.board[cell] then
			table.insert(pips, s.board[cell])
			s.board[cell] = false
		end
	end
	table.sort(pips, function(a, b)
		return a.pip > b.pip
	end)
	local sum, at = { 0, 0 }, { 0, 0 }
	for _, d in pips do
		local pan = if sum[1] <= sum[2] then 1 else 2
		at[pan] += 1
		sum[pan] += d.pip
		s.board[cells[pan][at[pan]]] = d
	end
	expect(sum[1] >= need and sum[2] >= need, "it can be done")
	step(2)
	expect(s.fight.play == nil and open(s), "level")
end)

test("scales and charge: a full board of equal dice is no free win, one merge a side is enough", function()
	for _, case in { { "Scales", 2 }, { "Charge", 1 } } do -- the task, the merges it takes
		local full = table.create(15, 2)
		local s, step = start(case[1], full)
		step(4)
		local play = s.fight.play
		expect(play ~= nil and not open(s), "not won by standing still")
		local spots = if play.pans then { play.pans[1], play.pans[2] } else { play.lanes[1].Cells }
		expectEq(#spots, case[2], "sides")
		for _, cells in spots do
			s.board[cells[1]].pip += 1 -- the merged die goes there
		end
		step(0.1)
		expect(s.fight.play == nil and open(s), "won")
	end
end)

test("scales: too late, the lighter pan loses pips and nobody dies", function()
	local s, step, cfg = start("Scales", { [1] = 5, [6] = 5, [11] = 5, [5] = 2 })
	expect(string.find(words(s), "PIPS ON BOTH SIDES", 1, true), "the call-out")
	local lives, total = s.lives, 0
	step(cfg.Seconds + 0.2)
	expect(s.fight.play == nil and not open(s), "no opening")
	for cell = 1, 15 do
		total += if s.board[cell] then s.board[cell].pip else 0
	end
	expect(total < 17, "pips are gone")
	expectEq(s.lives, lives, "no life")
end)

test("charge: the marked column asks for more than it has; stacked, it throws the bull back", function()
	local s, step = start("Charge", { [1] = 4, [2] = 3, [3] = 2, [4] = 1 })
	local lane = s.fight.play.lanes[1]
	expect(lane.Need <= 9 and lane.Need > 0, "three dice can do it")
	expect(string.find(words(s), `{lane.Need}`, 1, true), "the call-out names the need")
	step(4)
	expect(s.fight.boss.standing > s.fight.home + 3, "he runs")
	local best = { die(90, 4), die(91, 3), die(92, 2) }
	for i, cell in lane.Cells do
		s.board[cell] = best[i]
	end
	step(0.1)
	expect(s.fight.play == nil and open(s), "stopped")
	step(3)
	expectNear(s.fight.boss.standing, s.fight.home, 1e-6, "back where he was")
end)

test("charge: nobody stops him, the column loses a pip each and he gains ground", function()
	local s, step, cfg = start("Charge", { [1] = 4, [2] = 3, [3] = 2, [4] = 1, [5] = 1 }, false, { Share = 1 })
	local lane = s.fight.play.lanes[1]
	s.board[lane.Cells[1]] = die(90, 3)
	step(cfg.Seconds - 0.2)
	local at = s.fight.boss.standing
	step(0.3)
	expect(s.fight.boss.standing > at + cfg.Surge - 1, "a surge")
	expectEq(s.board[lane.Cells[1]].pip, 2, "a pip")
end)

test("linked stars: equal pips under a pair light it, the pairs left open pay a pip", function()
	local s, step, cfg = start("Twins", { 3, 3, 2, 2, 4, 5 })
	local stars = s.fight.play.stars[1]
	expectEq(#stars, 2, "a pair for every two equal dice, at most Count")
	expect(string.find(words(s), "UNDER LINKED STARS 0/2", 1, true), "the call-out: none stands at the start")
	for cell = 1, 15 do
		s.board[cell] = false
	end
	s.board[stars[1][1]], s.board[stars[1][2]] = die(90, 3), die(91, 3, Dice.Deck[2]) -- the kind of die does not matter
	s.board[stars[2][1]], s.board[stars[2][2]] = die(92, 2), die(93, 4)
	step(cfg.Seconds - 1)
	expect(string.find(words(s), "1/2", 1, true), "one is lit")
	step(1.1)
	expectEq(s.fight.played.won, 0.5, "half of it")
	expectEq(s.board[stars[1][1]].pip, 3, "a lit pair pays nothing")
	expectEq(s.board[stars[2][1]].pip + s.board[stars[2][2]].pip, 4, "the other pays a pip each")
end)

test("linked stars: a full board of equal dice is no free win, an empty one still gets a task", function()
	local s, step = start("Twins", table.create(15, 2))
	step(4)
	expect(s.fight.play ~= nil and not open(s), "not won by standing still")
	for _, pair in s.fight.play.stars[1] do
		s.board[pair[1]].pip, s.board[pair[2]].pip = 3, 3
	end
	step(0.1)
	expect(s.fight.play == nil and open(s), "won")
	expectEq(#start("Twins", {}).fight.play.stars[1], 1, "one pair")
end)

test("herd: an animal falls where its next cell is empty, the dice under the others pay a pip", function()
	local s, step, cfg = start("Herd", { 3, 3, 2, 2, 4, 5 })
	local herd = s.fight.play.herds[1]
	expectEq(#herd, 2, "at most Count")
	expect(s.board[herd[1].cell] and s.board[herd[1].next], "it stands on a die and looks at another")
	expect(herd[1].next ~= herd[2].next and herd[1].next ~= herd[2].cell, "every animal its own cell")
	expect(string.find(words(s), "3s   CAUGHT 0/2", 1, true), "the call-out counts down to the jump")
	local goal = herd[1].next
	expect(Match.TryMerge(s, goal, 15), "the die steps aside")
	step(cfg.Every)
	expect(herd[1].caught and herd[1].cell == goal, "it fell")
	expect(not herd[2].caught and s.fight.play, "the other runs on")
	step(cfg.Seconds - cfg.Every - 0.2)
	local under = s.board[herd[2].next]
	local pips = under.pip
	step(0.3)
	expectEq(s.fight.played.won, 0.5, "half of it")
	expectEq(under.pip, pips - 1, "a pip")
end)

test("herd: a full board of equal dice is no free win, a cleared one is won at the next jump", function()
	local s, step, cfg = start("Herd", table.create(15, 2))
	step(cfg.Every + 0.5)
	expect(s.fight.play ~= nil and not open(s), "not won by standing still")
	for _, beast in s.fight.play.herds[1] do
		s.board[beast.next] = false
	end
	step(cfg.Every)
	expect(s.fight.play == nil and open(s), "won")
	expectEq(#start("Herd", {}).fight.play.herds[1], 1, "an empty board still gets one")
end)

test("flood: a row whose lamp is held stays dry, the others are tainted until they merge", function()
	local s, step, cfg = start("Flood", { [6] = 3, [7] = 3, [8] = 2, [11] = 4, [12] = 4, [13] = 2 })
	local lamps = s.fight.play.lamps[1]
	expectEq(#lamps, 2, "a lamp in each of the two rows")
	step(cfg.Seconds - 1)
	expect(s.fight.play ~= nil, "it ends with the water, never before")
	for cell = 1, 15 do
		s.board[cell] = false
	end
	expectEq(s.fight.play.need[1], 4, "the second strongest die, there are two lamps")
	s.board[lamps[1].Cell] = die(80, 3)
	expect(string.find(words(s), "LAMPS WITH 4+ PIPS 0/2", 1, true), "too weak")
	s.board[lamps[1].Cell] = die(80, 4)
	expect(string.find(words(s), "LAMPS WITH 4+ PIPS 1/2", 1, true), "the call-out counts them")
	local row = (lamps[2].Cell - 1) // 5
	local a, b = row * 5 + 1, row * 5 + 2
	s.board[a], s.board[b] = die(81, 2), die(82, 2)
	if lamps[2].Cell == a or lamps[2].Cell == b then
		lamps[2].Cell = row * 5 + 5
	end
	step(1.2)
	expect(s.fight.play == nil and open(s), "one of two")
	expectEq(s.fight.played.won, 0.5)
	expect(s.board[lamps[1].Cell].taint == nil, "dry")
	expect(s.board[a].taint and s.board[a].pip == 2, "tainted, no pip lost")
	expect(Match.TryMerge(s, a, b, 1), "merge")
	expect(s.board[b].taint == nil, "washed clean")
end)

test("flood: a tainted die holds no lamp, hits half as hard, and the next water costs it a pip", function()
	local s, step, cfg = start("Flood", { [1] = 1 })
	local lamp = s.fight.play.lamps[1][1]
	step(cfg.Seconds - 0.5)
	for cell = 1, 15 do
		s.board[cell] = false
	end
	s.board[lamp.Cell] = die(80, 3)
	s.board[lamp.Cell].taint = true
	expect(not RaidFight.View(s, 1).Play.Lamps[1].Lit, "dark")
	step(0.7)
	expectEq(s.board[lamp.Cell].pip, 2, "a pip")
	local function damage(tainted: boolean?): number
		local m = Match.New(7, Random.new(3), 0, Dice.Deck)
		m.board[1] = die(1, 3)
		m.board[1].cd, m.board[1].taint = 0, tainted
		local hp, seen = 0, 0
		for i = 1, 400 do
			Match.Step(m, i * 0.05)
			for _, enemy in m.enemies do
				if enemy.hp < enemy.maxHp then
					hp, seen = enemy.maxHp - enemy.hp, seen + 1
				end
			end
			if seen > 0 then
				return hp
			end
		end
		return 0
	end
	local full = damage()
	expect(full > 0, "it hits")
	expect(math.abs(damage(true) - full * Balance.TaintMul) <= 1, "half")
end)

test("flood and gates: a full board of equal dice holds no lamp and opens no gate by standing still", function()
	local s = start("Flood", table.create(15, 2))
	expectEq(s.fight.play.need[1], 3)
	for _, lamp in RaidFight.View(s, 1).Play.Lamps do
		expect(not lamp.Lit, "dark")
	end
	local g, step = start("Gates", table.create(15, 2))
	expectEq(g.fight.play.gates[1].Need, 3)
	step(3)
	expect(not g.fight.play.gates[1].Paid and g.fight.play.n == 1, "shut")
end)

test("gates: a die with enough pips opens it and stays behind it until the last one", function()
	local s, step = start("Gates", { [1] = 4, [2] = 3 })
	local play = s.fight.play
	local gate = play.gates[1]
	expect(gate.Need >= 3 and gate.Need <= 4, "the price is a die the player has")
	expect(string.find(words(s), "GATE 1/3", 1, true), "the call-out")
	s.board[gate.Cell] = die(80, gate.Need)
	step(0.1)
	expect(not gate.Paid, "not while it is being read")
	step(1.2)
	expect(gate.Paid and play.n == 2 and play.kept == 1, "open, the next one stands")
	expectEq(play.verdict, "Kept")
	local first, last, need = s.board[gate.Cell], nil, nil
	expect(first.lockedBy and not Match.TryMerge(s, gate.Cell, if gate.Cell == 9 then 10 else 9, 1), "locked")
	expectEq(RaidFight.View(s, 1).Play.Held[1], gate.Cell)
	for n = 2, 3 do
		local now = play.gates[1]
		expect(now.Cell ~= gate.Cell, "never where a die is kept")
		need = now.Need
		last = die(80 + n, need)
		s.board[now.Cell] = last
		step(1.4)
		expect(n == 3 or last.lockedBy, "kept too")
	end
	expect(s.fight.play == nil and s.fight.played.won == 1 and open(s), "all open")
	expect(not first.lockedBy and not last.lockedBy, "they come back")
	expectEq(first.pip, gate.Need, "as it was")
	expectEq(last.pip, need + 1, "the last one is stronger")
end)

test("gates: unpaid ones strike the best dice, losing all of them costs a life", function()
	local s, step = start("Gates", { [1] = 6, [2] = 5, [3] = 1 })
	local lives = s.lives
	local gate = s.fight.play.gates[1]
	for cell = 1, 15 do
		if cell == gate.Cell then
			s.board[cell] = false
		end
	end
	step(40, function()
		return s.fight.play == nil
	end)
	expectEq(s.fight.played.won, 0, "none")
	expectEq(s.lives, lives - 1, "a life")
end)

test("two players: each board has its own task and both have to do it", function()
	for kind in TASKS do
		local s, step = start(kind, { 3, 3, 2, 2, 1 }, true)
		local view = RaidFight.View(s, 1).Play
		expect(view.Ally ~= nil and view.Ally ~= view, "each sees the other's")
		step(30, function()
			return s.fight.play == nil
		end)
		expect(s.fight.played ~= nil, "it ends")
	end
end)

test("Odyssey: COMING SOON and refused while the event is closed, their dice only drop here", function()
	expect(Raids.ValidConfig(), "valid")
	local p = ProfileSchema.Default()
	p.Xp = 4500
	local meta = { Raids = Raids.View(p) }
	local function soon(access: any): boolean
		return PlayLogic.raid(meta, { FeatureAccess = access, CanSolo = true }, nil, "Odyssey").Soon
	end
	expect(soon({ Raids = true }), "the raids alone do not open it")
	expect(not soon({ EventUruk = true }), "the event does")
	expectEq(Raids.Find(7).Feature, "EventUruk")
	local ok, paid = Raids.Claim(p, 12, {
		NextNumber = function()
			return 0
		end,
		NextInteger = function(_, low, high)
			expect(low == 170 and high == 190, "a random amount of Lapis")
			return low
		end,
	})
	expect(ok and paid.Lapis == 170 and p.Dice.S11 ~= nil and p.Dice.S09 ~= nil, "Lapis and both Secrets")
	expectEq(p.Items.TabletExclusive, 1, "an Exclusive Shard")
	for index, raid in Raids.View(p) do
		local item = raid.Items and raid.Items[1]
		expectEq(item and item.Chance, if raid.Mode == "Odyssey" then 0.05 else nil, raid.Id .. index)
	end
	local ranges = {}
	for index = 7, 12 do
		for _, chip in PlayLogic.chips(Raids.View(p)[index].Rewards) do
			if chip.Kind == "Lapis" then
				table.insert(ranges, chip.Text)
			end
		end
	end
	expectEq(table.concat(ranges, " "), "40-60 90-110 140-160 70-90 120-140 170-190", "the menu shows the range")
	local ok2, none = Raids.Claim(p, 7, {
		NextNumber = function()
			return 0.05
		end,
		NextInteger = function(_, low)
			return low
		end,
	})
	expect(ok2 and (none.Items == nil or none.Items.TabletExclusive == nil), "5 in 100, not more")
end)

test(
	"every raid map has its road, its walk limits and its camera (a missing one leaves all enemies undrawn)",
	function()
		local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
		local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
		for map in Worlds.RaidMaps do
			for _, arena in { "Solo", "Coop" } do
				expect(Layout.RAID_MAP_X[map][arena] ~= nil, "place " .. map)
				for seat = 1, if arena == "Coop" then 2 else 1 do
					local from, to = Layout.PositionAt(0, seat, arena, map), Layout.PositionAt(62, seat, arena, map)
					expect((from - to).Magnitude > 5, "road " .. map .. arena)
				end
				local own = if Worlds.RunName(map) == "Odyssey" then 7 else 5 -- the travelling boards have their own view
				expectEq(Layout.CameraFor(arena, 1, map), Layout.CameraFor(arena, 1, own), "camera " .. map)
				expectEq(Layout.BoundsFor(arena, map), Layout.BoundsFor(arena, 5), "limits " .. map)
			end
		end
	end
)
