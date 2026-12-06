-- Co-op party rules: codes, the client argument shape, joining, leaving and leader hand-over.

local Server = game:GetService("ServerScriptService").Server
local Party = require(Server.Rules.Party)

test("codes use the unambiguous alphabet and clean up what a player types", function()
	local rng = Random.new(5)
	for _ = 1, 50 do
		local code = Party.NewCode(rng)
		expectEq(#code, Party.CODE_LEN, "length")
		expectEq(Party.CleanCode(code), code, "a generated code is its own clean form")
	end
	expectEq(Party.CleanCode(" ab-cd 2 "), "ABCD2", "case, spaces and dashes")
	expectEq(Party.CleanCode("ABCD0"), nil, "0 is not in the alphabet")
	expectEq(Party.CleanCode("ABCD"), nil, "too short")
	expectEq(Party.CleanCode(12345), nil, "not a string")
end)

test("PartyAction arguments are checked per action", function()
	expect(Party.Shape("Create", false), "Create carries no argument")
	expect(not Party.Shape("Create", "x"), "Create with an argument")
	expect(Party.Shape("Join", "abcd2"), "Join with a code")
	expect(not Party.Shape("Join", "nope"), "Join with a bad code")
	expect(Party.Shape("Invite", 123), "Invite with a UserId")
	expect(not Party.Shape("Invite", 1.5), "fractional UserId")
	expect(not Party.Shape("Accept", -3), "negative UserId")
	expect(Party.Shape("Search", true), "Search on")
	expect(not Party.Shape("Search", 1), "Search needs a boolean")
	expect(not Party.Shape("Teleport", false), "unknown action")
end)

test("two players share a party; a third is refused", function()
	local reg = Party.new()
	local party = reg:Create(1, "AAAAA") :: any
	expectEq(reg:Create(1, "BBBBB"), nil, "already in a party")
	expect(reg:Join(2, party.Id), "second member joins")
	local ok, code = reg:Join(3, party.Id)
	expect(not ok and code == "PartyFull", "full party")
	expectEq(reg:Partner(1), 2, "partner of the leader")
	expectEq(reg:Partner(2), 1, "partner of the member")
	expectEq((reg:ByCode("AAAAA") :: any).Id, party.Id, "found by code")
end)

test("the leader leaving hands the party over; the last one out disbands it", function()
	local reg = Party.new()
	local party = reg:Create(1, "AAAAA") :: any
	reg:Join(2, party.Id)
	local left, disbanded = reg:Leave(1)
	expect(left ~= nil and not disbanded, "party lives on")
	expectEq((reg:Of(2) :: any).Leader, 2, "member leads")
	expectEq(reg:Partner(2), nil, "no partner now")
	local _, gone = reg:Leave(2)
	expect(gone, "disbanded")
	expectEq(reg:ByCode("AAAAA"), nil, "code released")
end)
