-- The ViewPlayer summary: public fields only, capped, never throws on a broken profile, NotFound for strangers.

local Server = game:GetService("ServerScriptService").Server
local ProfileSchema = require(Server.Rules.ProfileSchema)
local PublicProfile = require(Server.Rules.PublicProfile)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)

local FIELDS = {
	UserId = 1,
	Name = 1,
	DisplayName = 1,
	Level = 1,
	TitleId = 1,
	Rating = 1,
	BestWave = 1,
	RunsPlayed = 1,
	TopDice = 1,
}

local function profile()
	local p = ProfileSchema.Default()
	p.Gems, p.Gold = 777, 888
	p.Redeemed.SECRETCODE = true
	p.Settings.Music = 0.1
	p.Items.TabletRare = 5
	p.BestWave, p.RunsPlayed = 31, 12
	return p
end

local function view(id, p)
	return PublicProfile.View(id, function(uid)
		return if p then { Name = "bob", DisplayName = "Bob" } else nil
	end, function()
		return p
	end)
end

test("only whitelisted fields, never economy data", function()
	local ok, s = view(5, profile())
	expect(ok, "found")
	for k in s do
		expect(FIELDS[k] ~= nil, "unexpected field " .. k)
	end
	expectEq(s.UserId, 5)
	expectEq(s.Name, "bob")
	expectEq(s.DisplayName, "Bob")
	expectEq(s.BestWave, 31)
	expectEq(s.RunsPlayed, 12)
	expectEq(s.TitleId, "", "nothing equipped on a fresh profile")
	local function flat(v)
		if type(v) ~= "table" then
			return tostring(v) .. ";"
		end
		local out = ""
		for k, x in v do
			out ..= tostring(k) .. "=" .. flat(x)
		end
		return out
	end
	local blob = flat(s)
	expect(
		not string.find(blob, "777") and not string.find(blob, "888") and not string.find(blob, "SECRETCODE"),
		"no leaks"
	)
	expect(#blob < 2048, "small enough")
end)

test("top dice follow the deck and cap at 5", function()
	local p = profile()
	local ids = {}
	for i = 1, 8 do
		local id = "Z" .. i
		p.Dice[id] = { Level = i, Copies = 0, Evo = 1 }
		table.insert(ids, id)
	end
	p.Deck = ids
	local _, s = view(5, p)
	expectEq(#s.TopDice, 5)
	expectEq(s.TopDice[1].Id, "Z1")
	expectEq(s.TopDice[5].Level, 5)
	expectEq(s.TopDice[1].Evo, 1)
end)

test("corrupt profile tables do not error", function()
	local p = profile()
	p.Deck, p.Dice, p.Rating, p.Xp, p.Titles = "x", 5, nil, "bad", {}
	local ok, s = view(5, p)
	expect(ok, "still answers")
	expectEq(#s.TopDice, 0)
	expect(s.Rating == nil, "no rating when it is broken")
	local ok2, s2 = view(5, { BestWave = -4, RunsPlayed = "a" })
	expect(ok2 and s2.BestWave == 0 and s2.RunsPlayed == 0, "garbage numbers become 0")
end)

test("NotFound for an unknown id or a player without a loaded profile", function()
	local ok, code = view(5, nil)
	expect(not ok and code == "NotFound", "unknown player")
	local ok2, code2 = PublicProfile.View(5, function()
		return { Name = "a", DisplayName = "a" }
	end, function()
		return nil
	end)
	expect(not ok2 and code2 == "NotFound", "profile not loaded")
	expect(not (PublicProfile.View("x", function()
		return {}
	end, function()
		return {}
	end)), "non-number id")
end)

test("remote shape: integer ids 1..2^53 only, wired in the guard", function()
	expect(PublicProfile.Shape(1) and PublicProfile.Shape(2 ^ 53), "valid")
	expect(
		not PublicProfile.Shape(0)
			and not PublicProfile.Shape(1.5)
			and not PublicProfile.Shape("1")
			and not PublicProfile.Shape(2 ^ 53 + 2)
			and not PublicProfile.Shape(0 / 0),
		"invalid"
	)
	expectEq(RemoteGuard.Specs.ViewPlayer.argc, 2)
end)

test("Public Profile off: Private for others, still open for its owner", function()
	local p = profile()
	p.Settings.publicProfile = false
	local function as(viewer)
		return PublicProfile.View(5, function()
			return { Name = "bob", DisplayName = "Bob" }
		end, function()
			return p
		end, viewer)
	end
	local ok, code = as(6)
	expect(not ok and code == "Private", "a stranger")
	expect((as(5)), "the owner")
end)
