-- Plots: one server runs several matches at once, each on its own plot, and one never touches another.

local Server = game:GetService("ServerScriptService").Server
local Plots = require(Server.Rules.Plots)
local Match = require(Server.Rules.Match)
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)

local function players(n)
	local list = {}
	for i = 1, n do
		list[i] = { Name = "P" .. i }
	end
	return list
end

test("plots: capacity is ten and a server of 20 players fills it with solo runs", function()
	expectEq(Balance.MaxPlots, 10, "ten plots")
	local plots, who = Plots.new(Balance.MaxPlots), players(20)
	for i = 1, 10 do
		local room = plots:Open({ who[i] })
		expectEq(room.plot, i, "plot " .. i)
		expectEq(plots:RoomOf(who[i]), room, "room of player " .. i)
	end
	expectEq(plots:Free(), 0, "no free plot")
	expectEq(plots:Open({ who[11] }), nil, "the eleventh match has no plot")
	expectEq(plots:RoomOf(who[11]), nil, "and the player stays in the lobby")
end)

test("plots: a Co-op pair shares one room and one plot", function()
	local plots, who = Plots.new(10), players(2)
	local room = plots:Open(who)
	expectEq(plots:Busy(), 1, "one plot")
	expectEq(plots:RoomOf(who[1]), plots:RoomOf(who[2]), "same room")
	expectEq(#room.participants, 2, "two seats")
end)

test("plots: a finished match frees its plot but keeps the room for the result card", function()
	local plots, who = Plots.new(2), players(3)
	local first = plots:Open({ who[1] })
	plots:Open({ who[2] })
	expectEq(plots:Open({ who[3] }), nil, "full")
	plots:Release(first)
	expectEq(plots:Free(), 1, "plot back")
	expectEq(plots:RoomOf(who[1]), first, "the result still shows")
	local third = plots:Open({ who[3] })
	expectEq(third.plot, 1, "the freed plot is reused")
end)

test("plots: leaving drops a room only when its last player is gone", function()
	local plots, who = Plots.new(10), players(2)
	local room = plots:Open(who)
	plots:Leave(who[1])
	expectEq(plots:RoomOf(who[1]), nil, "left")
	expectEq(plots:Busy(), 1, "partner still in it")
	plots:Leave(who[2])
	expectEq(plots:Busy(), 0, "empty room freed")
	expectEq(#plots:Rooms(), 0, "and forgotten")
	expectEq(room.held, false, "released")
end)

test("plots: starting a new match leaves the old finished room", function()
	local plots, who = Plots.new(10), players(1)
	local old = plots:Open(who)
	plots:Release(old)
	local new = plots:Open(who)
	expectEq(plots:RoomOf(who[1]), new, "new room")
	expectEq(#plots:Rooms(), 1, "old room dropped")
end)

test("ten matches run side by side without touching each other", function()
	local plots, who = Plots.new(Balance.MaxPlots), players(10)
	local rooms = {}
	for i = 1, 10 do
		local room = plots:Open({ who[i] })
		room.match = Match.New(i, Random.new(i), 0, Dice.Deck)
		rooms[i] = room
	end
	-- Only room 1 plays: summon until its MP runs out, then step everything for a while.
	local summoned = 0
	while Match.TrySummon(rooms[1].match, 1) do
		summoned += 1
	end
	expect(summoned > 0, "room 1 summoned")
	local now = 0
	for _ = 1, 600 do
		now += 1 / Balance.TickHz
		for _, room in plots:Rooms() do
			Match.Step(room.match, now)
		end
	end
	for i = 2, 10 do
		local match = rooms[i].match
		expectEq(Match.Seat(match, 1).summons, 0, "room " .. i .. " untouched by room 1's summons")
		expectEq(Match.Seat(match, 1).mp, Balance.StartMP, "room " .. i .. " keeps its MP")
		expectEq(match.runId, i, "room " .. i .. " keeps its own run")
	end
	expectEq(Match.Seat(rooms[1].match, 1).summons, summoned, "room 1 kept its own summons")
	for _, room in plots:Rooms() do
		expect(room.match.wave >= 1, "every room advanced its own waves (plot " .. room.plot .. ")")
	end
end)

test("load: ten matches stepping for five simulated minutes stay cheap", function()
	local matches = {}
	for i = 1, Balance.MaxPlots do
		matches[i] = Match.New(i, Random.new(i), 0, Dice.Deck, if i % 2 == 0 then Dice.Deck else nil)
		for _ = 1, 4 do
			Match.TrySummon(matches[i], 1)
		end
	end
	local started = os.clock()
	local now, ticks = 0, 5 * 60 * Balance.TickHz
	for _ = 1, ticks do
		now += 1 / Balance.TickHz
		for _, match in matches do
			if match.phase == "Playing" then
				Match.Step(match, now)
				Match.TakeOut(match)
			end
		end
	end
	local perTickMs = (os.clock() - started) / ticks * 1000
	expect(
		perTickMs < 8,
		("ten rooms cost %.2f ms per tick (budget 8 ms of the 100 ms tick at 10 Hz)"):format(perTickMs)
	)
end)

test("plots: an admin who looks on gets what the players get, until they stop or play themselves", function()
	local plots, who = Plots.new(3), players(4)
	local room, other = plots:Open({ who[1] }), plots:Open({ who[2] })
	expectEq(#plots:Audience(room), 1, "nobody looks on")
	plots:Watch(who[3], who[1])
	expectEq(plots:Audience(room)[2], who[3], "sent to the viewer too")
	expectEq(#room.participants, 1, "a viewer has no seat")
	expectEq(#plots:Audience(other), 1, "the other match is not shown")
	plots:Open({ who[3] })
	expectEq(plots:Watching(who[3]), nil, "their own match ends it")
	plots:Watch(who[4], who[1])
	plots:Watch(who[4], nil)
	expectEq(#plots:Audience(room), 1, "stopped")
end)

test("match: Roster shows a late viewer every enemy on the road and takes nothing from the players", function()
	local state = Match.New(7, Random.new(7), 0, Dice.Deck)
	local now, alive = 0, 0
	while alive < 2 and now < 60 do
		now += 0.1
		Match.Step(state, now)
		Match.TakeOut(state)
		alive = #state.enemies
	end
	expect(alive >= 2, "enemies on the road")
	local batch = Match.Roster(state)
	expectEq(#batch.S, alive, "all of them")
	for i, record in batch.S do
		local enemy = state.enemies[i]
		expectEq(record.Id, enemy.id, "id")
		expectEq(record.Hp, enemy.hp, "health left")
		expect(math.abs(record.Speed * (now - record.SpawnAt) - enemy.dist) < 1, "where it is now")
	end
	local after = Match.TakeOut(state)
	expectEq(#after.S + #after.H, 0, "the players' own batch is untouched")
end)
