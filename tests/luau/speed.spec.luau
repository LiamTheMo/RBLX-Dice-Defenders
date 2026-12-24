-- 2x / 3x match speed: the vote rule, the room clock (sim time), the saved vote on the profile, RemoteGuard wiring.

local Server = game:GetService("ServerScriptService").Server
local Speed = require(Server.Rules.Speed)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)
local Balance = require(Server.Config.Balance)

local A, B = { name = "A" }, { name = "B" }

test("Mult is the lowest vote of the seated humans", function()
	for speed = 1, 3 do
		expectEq(Speed.Mult({ [A] = speed }, { A }), speed, "solo")
		expectEq(Speed.Mult({ [A] = speed, [B] = speed }, { A, B }), speed, "both agree")
	end
	expectEq(Speed.Mult({ [A] = 3, [B] = 2 }, { A, B }), 2, "3x and 2x run at 2x")
	expectEq(Speed.Mult({ [A] = 3, [B] = 1 }, { A, B }), 1, "one of two")
	expectEq(Speed.Mult({ [A] = 2 }, { A, B }), 1, "a missing vote is no")
	expectEq(Speed.Mult({ [A] = 3, [B] = 1 }, { A }), 3, "a human who left no longer counts")
	expectEq(Speed.Mult({}, {}), 1, "nobody seated")
end)

test("Co-op: one 3x vote is enough once the partner votes 2x; a 1x vote still holds the room", function()
	expectEq(Speed.Mult({ [A] = 3, [B] = 2 }, { A, B }, true), 3, "3x and 2x run at 3x")
	expectEq(Speed.Mult({ [A] = 2, [B] = 3 }, { A, B }, true), 3, "either way round")
	expectEq(Speed.Mult({ [A] = 2, [B] = 2 }, { A, B }, true), 2, "nobody asked for 3x")
	expectEq(Speed.Mult({ [A] = 3, [B] = 1 }, { A, B }, true), 1, "1x holds")
	expectEq(Speed.Mult({ [A] = 3 }, { A, B }, true), 1, "a missing vote holds")
	expectEq(Speed.Mult({ [A] = 3, [B] = 2 }, { B }, true), 2, "the 3x voter left")
	expectEq(Speed.Mult({}, {}, true), 1, "nobody seated")
	expectEq(Speed.TripleCount({ [A] = 3, [B] = 2 }, { A, B }, true), 2, "both back 3x")
	expectEq(Speed.TripleCount({ [A] = 3, [B] = 1 }, { A, B }, true), 1, "one still missing")
	expectEq(Speed.TripleCount({ [A] = 2, [B] = 2 }, { A, B }, true), 0, "nobody wants 3x: no count shown")
	expectEq(Speed.TripleCount({ [A] = 3, [B] = 2 }, { A, B }, false), 1, "a Duel needs both 3x votes")
end)

test("Count is how many of the seated humans voted for a speed or faster", function()
	expectEq(Speed.Count({ [A] = 3, [B] = 2 }, { A, B }, 2), 2, "a 3x vote also backs 2x")
	expectEq(Speed.Count({ [A] = 3, [B] = 2 }, { A, B }, 3), 1, "one for 3x")
	expectEq(Speed.Count({ [A] = 2, [B] = 2 }, { A }, 2), 1, "only seated humans")
	expectEq(Speed.Count({}, { A, B }, 2), 0, "none")
end)

test("a 3x vote needs the pass; without it the vote is 2x", function()
	expectEq(Speed.Allowed(3, false), 2, "no pass")
	expectEq(Speed.Allowed(3, true), 3, "pass")
	expectEq(Speed.Allowed(1, true), 1, "the pass never forces a speed")
end)

test("two Steps cover a whole 3x tick, so the match keeps up with its clock", function()
	expect(Speed.TRIPLE / Balance.TickHz <= 2 * Balance.MaxStep, "2 x MaxStep")
end)

test("the clock runs sim time at the multiplier and re-anchors on a change", function()
	local clock = Speed.NewClock(100)
	expectEq(Speed.Advance(clock, 101), 101, "1x: sim = real")
	clock.mult = 2
	expectEq(Speed.Advance(clock, 103), 105, "2 real seconds at 2x are 4 sim seconds")
	clock.mult = 1
	expectEq(Speed.Advance(clock, 104), 106, "back to 1x: continues from where it was")
	expectEq(Speed.Advance(clock, 103), 106, "real time never runs backwards")
	expectEq(clock.real, 103, "anchor follows the latest real time")
end)

test("the saved vote lives on the profile and survives a reload; the older 2x vote is kept", function()
	expectEq(ProfileSchema.Default().SpeedVote, 1, "default is 1x")
	local p = ProfileSchema.Default()
	p.SpeedVote = 3
	expectEq(ProfileSchema.Migrate(p).SpeedVote, 3, "kept")
	p.SpeedVote = 9
	expectEq(ProfileSchema.Migrate(p).SpeedVote, 1, "junk is dropped")
	p.SpeedVote = nil
	expectEq(ProfileSchema.Migrate(p).SpeedVote, 1, "older saves read as 1x")
	p.FastSpeed = true
	expectEq(ProfileSchema.Migrate(p).SpeedVote, 2, "an older 2x vote")
end)

test("RemoteGuard SetSpeed takes 1, 2 or 3 and is rate limited", function()
	local spec = RemoteGuard.Specs.SetSpeed
	expect(spec ~= nil and spec.argc == 2, "seq + vote")
	expect(spec.check(1) and spec.check(2) and spec.check(3), "the three speeds")
	expect(
		not (spec.check(true) or spec.check(0) or spec.check(2.5) or spec.check(4) or spec.check(nil)),
		"nothing else"
	)
	expect(Balance.Remotes.SetSpeed ~= nil, "bucket")
end)
