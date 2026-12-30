-- Global gifts: Shape, Create (cooldown, busy, MaxActive, store failure), Active, Claim (once, overflow, expiry, ring),
-- two profiles over one in-memory board, Admin Reset keeps Gifts, schema v16 -> v17, RemoteGuard wiring.

local Server = game:GetService("ServerScriptService").Server
local Gift = require(Server.Rules.Gift)
local Config = require(Server.Config.Gifts)
local Admin = require(Server.Rules.Admin)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local InMemoryMemoryStore = require(Server.Infrastructure.InMemoryMemoryStore)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)

local NAN, INF = 0 / 0, math.huge
local T = 1_800_000_000

local function env()
	local e = { t = T, n = 0 }
	e.board = InMemoryMemoryStore.new(function()
		return e.t
	end)
	e.ctx = {
		board = e.board,
		state = { busy = false, lastAt = -math.huge },
		now = function()
			return e.t
		end,
		newId = function()
			e.n += 1
			return ("1234abcd-%04d-aaaa-bbbb-cccccccccccc"):format(e.n)
		end,
	}
	return e
end

test("Shape accepts every kind within its cap and rejects the rest", function()
	expect(Gift.Shape("Gems", "", 1), "gems")
	expect(Gift.Shape("Gems", "", Config.Caps.Gems), "gems at cap")
	expect(Gift.Shape("Gold", "", Config.Caps.Gold), "gold at cap")
	expect(Gift.Shape("Items", "TabletCommon", Config.Caps.Items), "item")
	expect(Gift.Shape("Dice", "R05", Config.Caps.Dice), "die")
	local bad = {
		{ "Gems", "", Config.Caps.Gems + 1 },
		{ "Gold", "", Config.Caps.Gold + 1 },
		{ "Items", "TabletCommon", Config.Caps.Items + 1 },
		{ "Dice", "R05", Config.Caps.Dice + 1 },
		{ "Gems", "", 0 },
		{ "Gems", "", -5 },
		{ "Gems", "", 1.5 },
		{ "Gems", "", NAN },
		{ "Gems", "", INF },
		{ "Gems", "", -INF },
		{ "Gems", "", "5" },
		{ "Gems", "x", 5 }, -- counters take no id
		{ "Items", "", 5 },
		{ "Items", "NoSuchItem", 5 },
		{ "Dice", "ZZZ", 5 },
		{ "Dice", "", 5 },
		{ "Xp", "", 5 }, -- not a gift kind
		{ "Cosmetics", "Trail", 1 },
		{ 5, "", 5 },
		{ "Gems", 5, 5 },
		{ "Gems", ("x"):rep(33), 5 },
	}
	for i, args in bad do
		expect(Gift.Shape(args[1], args[2], args[3], args[4]) == false, "bad case " .. i)
	end
	expect(Gift.Shape(nil, "", 5) == false and Gift.Shape("Items", "TabletCommon", nil) == false, "nil args")
end)

test("Create stores a server-made gift with the validated bundle and TTL", function()
	local e = env()
	local ok, id = Gift.Create(e.ctx, "Dice", "R05", 2)
	expect(ok and Gift.IsId(id), "created")
	local got, record = e.board:Get(id)
	expect(got and Gift.IsRecord(record), "stored record valid")
	expectEq(record.Bundle.Dice.R05, 2, "bundle")
	expectEq(record.ExpiresAt, T + Config.GiftWindowSeconds, "expiry")
	e.t += Config.StoreTtlSeconds + 1
	local _, gone = e.board:Get(id)
	expect(gone == nil, "store TTL drops it")
end)

test("Create refuses bad shapes, cooldown, a busy lock, MaxActive and a store failure", function()
	local e = env()
	local ok, code = Gift.Create(e.ctx, "Gems", "", 0)
	expect(not ok and code == "BadGift", "shape")
	expect(Gift.Create(e.ctx, "Gems", "", 5), "first")
	ok, code = Gift.Create(e.ctx, "Gems", "", 5)
	expect(not ok and code == "Cooldown", "cooldown")
	e.t += Config.CooldownSeconds
	e.ctx.state.busy = true
	ok, code = Gift.Create(e.ctx, "Gems", "", 5)
	expect(not ok and code == "Busy", "busy")
	e.ctx.state.busy = false
	e.board.failNext = 1
	ok, code = Gift.Create(e.ctx, "Gems", "", 5)
	expect(not ok and code == "Unavailable", "store down")
	expect(e.ctx.state.busy == false, "busy released after a failure")
	for _ = 1, Config.MaxActive do
		e.ctx.state.lastAt = -math.huge -- skip the cooldown: the window is only 60 s
		Gift.Create(e.ctx, "Gems", "", 5)
	end
	e.ctx.state.lastAt = -math.huge
	ok, code = Gift.Create(e.ctx, "Gems", "", 5)
	expect(not ok and code == "TooManyActive", "max active")
	local _, rows = e.board:List(100)
	expectEq(#rows, Config.MaxActive, "never above the cap")
end)

test("Claim applies once; a second claim and a second profile behave", function()
	local e = env()
	local _, id = Gift.Create(e.ctx, "Gems", "", 500)
	local ok, gifts = Gift.Active(e.board, e.t)
	expect(ok and #gifts == 1 and gifts[1].Id == id, "listed")
	local a, b = ProfileSchema.Default(), ProfileSchema.Default()
	local gemsA = a.Gems
	expect(Gift.Claim(a, id, gifts[1].Record, e.t), "first claim")
	expectEq(a.Gems, gemsA + 500, "paid")
	local again, code = Gift.Claim(a, id, gifts[1].Record, e.t)
	expect(not again and code == "AlreadyClaimed", "second claim refused")
	expectEq(a.Gems, gemsA + 500, "not paid twice")
	expect(Gift.Claim(b, id, gifts[1].Record, e.t), "another account claims once too")
	expectEq(#b.Gifts, 1, "flag stored")
	e.t = T + 59
	expect(Gift.Claim(ProfileSchema.Default(), id, gifts[1].Record, e.t), "a late joiner claims at 59 s")
	e.t = T + 61
	local _, later = Gift.Active(e.board, e.t)
	expectEq(#later, 0, "expired gift not listed")
	local late, lateCode = Gift.Claim(ProfileSchema.Default(), id, gifts[1].Record, e.t)
	expect(not late and lateCode == "Expired", "expired record refused")
end)

test("Claim: overflow leaves the gift claimable, forged records and ids are refused, the ring trims", function()
	local e = env()
	local _, id = Gift.Create(e.ctx, "Gold", "", 1000)
	local _, gifts = Gift.Active(e.board, e.t)
	local p = ProfileSchema.Default()
	p.Gold = 1_000_000_000
	local ok, code = Gift.Claim(p, id, gifts[1].Record, e.t)
	expect(not ok and code == "Overflow", "overflow")
	expectEq(#p.Gifts, 0, "not marked claimed")
	expectEq(p.Gold, 1_000_000_000, "untouched")
	p.Gold = 0
	expect(Gift.Claim(p, id, gifts[1].Record, e.t), "retry works")
	local forged = { Bundle = { Gems = -5 }, ExpiresAt = e.t + 10, CreatedAt = e.t }
	expect(not Gift.Claim(p, "forgedid1234", forged, e.t), "negative bundle refused")
	forged.Bundle = { Gems = 5, Bogus = 1 }
	expect(not Gift.Claim(p, "forgedid1234", forged, e.t), "unknown key refused")
	expect(not Gift.Claim(p, "../bad id", gifts[1].Record, e.t), "bad id refused")
	expect(not Gift.Claim(p, id, nil, e.t), "no record refused")
	local record = { Bundle = { Gems = 1 }, ExpiresAt = e.t + 10, CreatedAt = e.t }
	for i = 1, Config.Ring + 5 do
		expect(Gift.Claim(p, ("gift%05d"):format(i), record, e.t), "claim " .. i)
	end
	expectEq(#p.Gifts, Config.Ring, "ring trimmed")
	expectEq(p.Gifts[#p.Gifts], ("gift%05d"):format(Config.Ring + 5), "newest kept")
end)

test("Describe and CleanId", function()
	expectEq(Gift.Describe({ Gems = 500 }), "Gift: 500 Gems", "gems")
	expectEq(Gift.Describe({ TraitCrystals = 5 }), "Gift: 5 Trait Crystals", "crystals")
	expectEq(Gift.Describe({ Dice = { S12 = 2 } }), "Gift: 2 Tiamat die", "a die by name")
	expect(
		Gift.Bundle("TraitCrystals", "", 5) ~= nil and Admin.Shape("Give", 123, "TraitCrystals", "", 5),
		"bundle and per-player"
	)
	expectEq(Gift.CleanId("{ABCDEF12-3456-7890-ABCD-EF1234567890}"), "ABCDEF1234567890", "stripped to 16")
	expect(Gift.CleanId("--") == nil and Gift.CleanId(5) == nil, "unusable ids")
end)

test("Admin Reset preserves Gifts", function()
	local p = ProfileSchema.Default()
	p.Gifts = { "abcdef12" }
	p.Gold = 99
	expect(Admin.Apply(p, "Reset", "", "RESET", 0), "reset")
	expectEq(p.Gifts[1], "abcdef12", "gift ids kept")
	expectEq(p.Gold, 0, "progress reset")
end)

test("Admin Evolution action: one amount of every evolution material", function()
	local p = ProfileSchema.Default()
	expect(Admin.Shape("Evolution", 123, "Items", "EVOLUTION", 5), "every evolution material")
	expect(not Admin.Shape("Evolution", 123, "Items", "EVOLUTION", 0), "a whole amount")
	expect(Admin.Apply(p, "Evolution", "Items", "EVOLUTION", 5), "give all materials")
	expect(p.Items.EssenceViolet == 5 and p.Items.RelicS04 == 5, "essence and die items")
end)

test("Admin pass grants: shape, give/take, survive Reset and a save round trip", function()
	expect(Admin.Shape("Give", 123, "Passes", "Vip", 1), "valid grant")
	expect(not Admin.Shape("Give", 123, "Passes", "Nope", 1), "unknown pass")
	expect(not Admin.Shape("Give", 123, "Passes", "Vip", 2), "quantity must be 1")
	local p = ProfileSchema.Default()
	expect(Admin.Apply(p, "Give", "Passes", "Vip", 1), "give")
	expect(ProfileSchema.Migrate(p).GrantedPasses.Vip, "saved")
	expect(Admin.Apply(p, "Reset", "", "RESET", 0), "reset")
	expect(p.GrantedPasses.Vip, "kept by reset")
	expect(Admin.Apply(p, "Take", "Passes", "Vip", 1), "take")
	expect(p.GrantedPasses.Vip == nil, "removed")
end)

test("the admin panel can gift every game pass", function()
	local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
	local listed = {}
	for _, e in require(Controllers.Shop.ShopLogic).passes() do
		expect(Admin.Shape("Give", 123, "Passes", e.Key, 1), e.Key .. " is accepted by the server")
		listed[e.Key] = true
	end
	for key in require(Server.Config.Passes) do
		expect(listed[key], key .. " can be gifted")
	end
end)

test("schema v17: Gifts cleaned, v16 profile starts empty, stray values dropped", function()
	expect(ProfileSchema.VERSION >= 17, "version")
	expectEq(#ProfileSchema.Migrate(ProfileSchema.Default()).Gifts, 0, "default empty")
	local old = ProfileSchema.Default()
	old.Version, old.Gifts = 16, { "forged123" }
	expectEq(#ProfileSchema.Migrate(old).Gifts, 0, "v16 had none")
	local cur = ProfileSchema.Default()
	cur.Gifts = { "abcdef12", "abcdef12", 5, "x", "bad id!!!", "ghijkl34" }
	expectEq(table.concat(ProfileSchema.Migrate(cur).Gifts, ","), "abcdef12,ghijkl34", "deduped and filtered")
	local many = {}
	for i = 1, 80 do
		many[i] = ("gift%05d"):format(i)
	end
	cur.Gifts = many
	expectEq(#ProfileSchema.Migrate(cur).Gifts, Config.Ring, "ring cap on load")
end)

test("RemoteGuard spec for AdminGift", function()
	local spec = RemoteGuard.Specs.AdminGift
	expect(spec ~= nil and spec.argc == 5, "declared with seq + 4 args")
	expect(spec.check("Gems", "", 5, false) == true, "valid")
	expect(spec.check("TraitCrystals", "", 5, true) == true, "crystals, this server")
	expect(spec.check("TraitCrystals", "", Config.Caps.TraitCrystals + 1, false) ~= true, "crystals over cap")
	expect(spec.check("Gems", "", 5, nil) ~= true, "scope must be a boolean")
	expect(spec.check("Gems", "", NAN, false) ~= true, "NaN")
	expect(require(Server.Config.Balance).Remotes.AdminGift ~= nil, "rate limited")
end)

test("Admin Stages, Level, Evo and Trait edit the profile and survive a save", function()
	local p = ProfileSchema.Default()
	p.Onboarded, p.RunsPlayed = true, 5
	for _, a in
		{
			{ "Stages", "All", "STAGES", 0 },
			{ "FirstRun", "All", "FIRSTRUN", 0 },
			{ "Level", "Dice", "C01", 5 },
			{ "Trait", "Echo", "C01", 0 },
			{ "Give", "Dice", "S01", 1 },
			{ "Evo", "Dice", "S01", 2 },
		}
	do
		expect(Admin.Shape(a[1], 123, a[2], a[3], a[4]), a[1] .. " shape")
		expect(Admin.Apply(p, table.unpack(a)), a[1] .. " applied")
	end
	local back = ProfileSchema.Migrate(p)
	expectEq(back.Onboarded, false, "first-run steps are due again")
	expect(back.StagesCleared.W1S6 and back.StagesCleared.W1R1, "stages and Ranger levels cleared")
	expectEq(back.Dice.C01.Level, 5, "level")
	expectEq(back.Dice.C01.Trait, "Echo", "trait")
	expectEq(back.Dice.S01.Evo, 2, "evolution stage")
	expect(Admin.Apply(p, "Trait", "", "C01", 0) and p.Dice.C01.Trait == nil, "trait removed")
	local ok, code = Admin.Apply(p, "Level", "Dice", "S04", 2)
	expect(not ok and code == "NotOwned", "a die they do not own")
end)
