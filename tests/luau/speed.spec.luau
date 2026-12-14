-- 2x match speed: the vote rule, the room clock (sim time), the saved vote on the profile, RemoteGuard wiring.

local Server = game:GetService("ServerScriptService").Server
local Speed = require(Server.Rules.Speed)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)
local Balance = require(Server.Config.Balance)

local A, B = { name = "A" }, { name = "B" }

test("Mult is 2 only when every human voted fast", function()
	expectEq(Speed.Mult({ [A] = true }, { A }), 2, "solo, voted")
	expectEq(Speed.Mult({ [A] = false }, { A }), 1, "solo, not voted")
	expectEq(Speed.Mult({ [A] = true, [B] = true }, { A, B }), 2, "both")
	expectEq(Speed.Mult({ [A] = true, [B] = false }, { A, B }), 1, "one of two")
	expectEq(Speed.Mult({ [A] = true }, { A, B }), 1, "a missing vote is no")
	expectEq(Speed.Mult({ [A] = true, [B] = true }, { A }), 2, "a human who left no longer counts")
	expectEq(Speed.Mult({}, {}), 1, "nobody seated")
end)

test("Count is how many of the seated humans voted fast", function()
	expectEq(Speed.Count({ [A] = true, [B] = false }, { A, B }), 1, "one")
	expectEq(Speed.Count({ [A] = true, [B] = true }, { A }), 1, "only seated humans")
	expectEq(Speed.Count({}, { A, B }), 0, "none")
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

test("the saved vote lives on the profile and survives a reload; anything but true is off", function()
	expectEq(ProfileSchema.Default().FastSpeed, false, "default is 1x")
	local p = ProfileSchema.Default()
	p.FastSpeed = true
	expectEq(ProfileSchema.Migrate(p).FastSpeed, true, "kept")
	p.FastSpeed = "yes"
	expectEq(ProfileSchema.Migrate(p).FastSpeed, false, "junk is dropped")
	p.FastSpeed = nil
	expectEq(ProfileSchema.Migrate(p).FastSpeed, false, "older saves read as 1x")
end)

test("RemoteGuard SetSpeed takes one boolean and is rate limited", function()
	local spec = RemoteGuard.Specs.SetSpeed
	expect(spec ~= nil and spec.argc == 2, "seq + vote")
	expect(spec.check(true) == true and spec.check(false) == true, "booleans")
	expect(spec.check("true") ~= true and spec.check(1) ~= true and spec.check(nil) ~= true, "nothing else")
	expect(Balance.Remotes.SetSpeed ~= nil, "bucket")
end)
