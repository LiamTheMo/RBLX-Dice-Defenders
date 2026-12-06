-- Co-op popup and invite toast logic (pure helpers).

local CoopLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Play.CoopLogic)

local function party(searching, members, leader)
	return {
		Phase = "Lobby",
		CanParty = true,
		Party = { Code = "AB2CD", Leader = leader or 1, Searching = searching, Members = members },
	}
end
local ONE = { { UserId = 1, Name = "Ann", Ready = false } }
local TWO = { { UserId = 1, Name = "Ann", Ready = true }, { UserId = 2, Name = "Bo", Ready = false } }

test("spaceCode spaces the letters", function()
	expectEq(CoopLogic.spaceCode("AB2CD"), "A B 2 C D", "spaced")
	expectEq(CoopLogic.spaceCode(nil), "", "nil")
end)

test("cleanInput keeps 5 upper-case letters and digits", function()
	expectEq(CoopLogic.cleanInput(" ab-2cdxyz "), "AB2CD", "clean and capped")
	expectEq(CoopLogic.cleanInput("!!"), "", "nothing left")
end)

test("page follows the snapshot", function()
	expectEq(CoopLogic.page({}), "Menu", "no party")
	expectEq(CoopLogic.page(nil), "Menu", "no snapshot")
	expectEq(CoopLogic.page(party(true, ONE)), "Searching", "lone searcher")
	expectEq(CoopLogic.page(party(false, ONE)), "Party", "friends party")
	expectEq(CoopLogic.page(party(true, TWO)), "Party", "matched")
end)

test("members mark the leader and ready flags", function()
	local m = CoopLogic.members(party(false, TWO))
	expectEq(#m, 2, "two rows")
	expect(m[1].Leader and not m[2].Leader, "leader tag")
	expect(m[1].Ready and not m[2].Ready, "ready flags")
end)

test("a member's DR emblem key needs both rank and tier", function()
	expectEq(CoopLogic.rankKey({ Rank = "Silver", Tier = 2 }), "Silver2", "key")
	expectEq(CoopLogic.rankKey({ Rank = "Silver" }), nil, "no tier")
	expectEq(CoopLogic.rankKey({}), nil, "nothing sent")
end)

test("key changes with party, ready and CanCoop", function()
	local a = CoopLogic.key(party(false, ONE))
	expect(a ~= CoopLogic.key(party(false, TWO)), "member joined")
	local s = party(false, TWO)
	local b = CoopLogic.key(s)
	s.Party.Members[2].Ready = true
	expect(b ~= CoopLogic.key(s), "ready changed")
	expectEq(CoopLogic.key(nil), "", "no snapshot")
end)

test("canOpen: CanParty false or the Roll tutorial blocks it", function()
	expect(CoopLogic.canOpen({ CanParty = true }, false), "open")
	expect(CoopLogic.canOpen({}, false), "missing field is allowed")
	expect(not CoopLogic.canOpen({ CanParty = false }, false), "duel server or live match")
	expect(not CoopLogic.canOpen({ CanParty = true }, true), "tutorial")
	expect(not CoopLogic.canOpen(nil, false), "no snapshot")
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
	expect(not CoopLogic.inviteBlocked({ Phase = "Lobby" }, nil), "lobby")
	expect(not CoopLogic.inviteBlocked({ Phase = "Ended" }, nil), "ended")
	expect(CoopLogic.inviteBlocked({ Phase = "Playing" }, nil), "playing")
	expect(CoopLogic.inviteBlocked({ Phase = "Lobby" }, "Roll"), "tutorial")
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
