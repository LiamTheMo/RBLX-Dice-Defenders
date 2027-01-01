-- Co-op popup and invite toast logic (pure helpers).

local CoopLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Play.CoopLogic)

local function party(searching, members, leader)
	return {
		Phase = "Lobby",
		CanParty = true,
		Party = { Code = "AB2CD", Leader = leader or 1, Searching = searching, Members = members },
	}
end
local ONE = { { UserId = 1, Name = "Ann" } }
local TWO = { { UserId = 1, Name = "Ann" }, { UserId = 2, Name = "Bo" } }

test("page follows the snapshot", function()
	expectEq(CoopLogic.page({}), "Menu", "no party")
	expectEq(CoopLogic.page(nil), "Menu", "no snapshot")
	expectEq(CoopLogic.page(party(true, ONE)), "Searching", "lone searcher")
	expectEq(CoopLogic.page(party(false, ONE)), "Party", "friends party")
	expectEq(CoopLogic.page(party(true, TWO)), "Party", "matched")
end)

test("members mark the leader", function()
	local m = CoopLogic.members(party(false, TWO))
	expectEq(#m, 2, "two rows")
	expect(m[1].Leader and not m[2].Leader, "leader tag")
end)

test("key changes with the party", function()
	local a = CoopLogic.key(party(false, ONE))
	expect(a ~= CoopLogic.key(party(false, TWO)), "member joined")
	expect(a ~= CoopLogic.key(party(true, ONE)), "searching")
	expectEq(CoopLogic.key(nil), "", "no snapshot")
end)

test("team: you alone, a full team, and who may press START", function()
	local alone = CoopLogic.team({ Phase = "Lobby", CanParty = true }, 1, "Ann", nil)
	expect(alone.On and alone.Size == 1 and alone.Members[1].UserId == 1 and alone.Hold == nil, "alone you may start")
	local leader, second = CoopLogic.team(party(false, TWO), 1), CoopLogic.team(party(false, TWO), 2)
	expectEq(leader.Size, 2)
	expectEq(leader.Hold, nil, "the leader starts")
	expectEq(second.Hold, "WAITING FOR THE LEADER")
	expect(CoopLogic.team(party(true, ONE), 1).Searching, "searching")
	expect(leader.Key ~= alone.Key, "redraw when somebody joins")
	expect(not CoopLogic.team({ CanParty = false }, 1).On, "no team in a duel server")
	expect(not CoopLogic.team(nil, 1).On, "no snapshot")
	expectEq(
		CoopLogic.MAX,
		require(game:GetService("ServerScriptService").Server.Rules.Party).MAX,
		"as many as the server takes"
	)
	expectEq(CoopLogic.clock(67.9), "1:07")
end)

test("formed fires when the party becomes two", function()
	expect(CoopLogic.formed(1, party(false, TWO)), "1 -> 2")
	expect(not CoopLogic.formed(2, party(false, TWO)), "already two")
	expect(not CoopLogic.formed(0, party(false, ONE)), "still one")
end)

test("friends: everyone but you and the party, friends first, sorted", function()
	local players = {
		{ UserId = 1, Name = "me" },
		{ UserId = 2, Name = "zed" },
		{ UserId = 3, Name = "Amy" },
		{ UserId = 4, Name = "stranger" },
		{ UserId = 5, Name = "inparty" },
	}
	local out = CoopLogic.friends(players, 1, { [1] = true, [2] = true, [3] = true, [5] = true }, { [5] = true })
	expectEq(#out, 3, "three left")
	expectEq(out[1].Name, "Amy", "friends first, sorted by name")
	expectEq(out[2].Name, "zed", "second friend")
	expectEq(out[3].Name, "stranger", "non-friends after")
end)

test("invite cooldown", function()
	expect(CoopLogic.invitedRecently(10, 12), "inside")
	expect(not CoopLogic.invitedRecently(10, 13.5), "after")
	expect(not CoopLogic.invitedRecently(nil, 1), "never invited")
end)

test("cleanInvite validates the payload", function()
	expect(CoopLogic.cleanInvite({ FromUserId = 5, FromName = "Ann", Seconds = 20 }) ~= nil, "valid")
	expectEq(CoopLogic.cleanInvite({ FromUserId = "5", FromName = "Ann", Seconds = 20 }), nil, "bad id")
	expectEq(CoopLogic.cleanInvite({ FromUserId = 5, FromName = string.rep("x", 41), Seconds = 20 }), nil, "long name")
	expectEq(CoopLogic.cleanInvite({ FromUserId = 5, FromName = "A", Seconds = 0 / 0 }), nil, "NaN seconds")
	expectEq(CoopLogic.cleanInvite("x"), nil, "not a table")
end)

test("invites are blocked during a match or the Roll tutorial", function()
	expect(not CoopLogic.teamFull({}) and not CoopLogic.teamFull({ Party = { Members = { 1 } } }), "room in the team")
	expect(CoopLogic.teamFull({ Party = { Members = { 1, 2 } } }), "full team: no invite card")
	expect(not CoopLogic.inviteBlocked({ Phase = "Lobby" }), "lobby")
	expect(not CoopLogic.inviteBlocked({ Phase = "Ended" }), "ended")
	expect(CoopLogic.inviteBlocked({ Phase = "Playing" }), "playing")
end)

test("invite queue: order, one per inviter, clear", function()
	local q = CoopLogic.queue()
	q:push({ FromUserId = 1, FromName = "A", Seconds = 10 })
	q:push({ FromUserId = 2, FromName = "B", Seconds = 10 })
	q:push({ FromUserId = 1, FromName = "A2", Seconds = 10 })
	expectEq(q:size(), 2, "deduped")
	expectEq(q:pop().FromName, "A2", "newer replaces older, keeps place")
	expectEq(q:pop().FromName, "B", "next")
	expectEq(q:pop(), nil, "empty")
	q:push({ FromUserId = 3, FromName = "C", Seconds = 10 })
	q:clear()
	expectEq(q:size(), 0, "cleared")
end)

test("fractionLeft counts down and clamps", function()
	expectEq(CoopLogic.fractionLeft(0, 10, 0), 1, "start")
	expectEq(CoopLogic.fractionLeft(0, 10, 5), 0.5, "half")
	expectEq(CoopLogic.fractionLeft(0, 10, 99), 0, "done")
end)
