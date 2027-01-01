-- Profile persistence: leased load, revision-checked save, release, retries, and
-- the rule that a failed load is never written over.

local FakeStores = require(game:GetService("ServerStorage").TestSupport.FakeStores)
local Server = game:GetService("ServerScriptService").Server
local ProfileStore = require(Server.Infrastructure.ProfileStore)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local DataStoreGateway = require(Server.Infrastructure.DataStoreGateway)
local Admin = require(Server.Rules.Admin)

local KEY = ProfileStore.KeyFor(1)

test("admin revoke removes a die and its spare copies and repairs the deck", function()
	local profile = ProfileSchema.Default()
	local starter = require(Server.Config.Dice).Deck[1]
	profile.Deck[1] = starter
	expect(Admin.Apply(profile, "Give", "Dice", "R05", 5), "give a die and copies")
	profile.Deck[1] = "R05"
	expect(Admin.Apply(profile, "Revoke", "Dice", "R05", 1), "revoke the whole stack")
	expectEq(profile.Dice.R05, nil, "copies and ownership removed")
	expectEq(profile.Deck[1], starter, "equipped slot repaired")
	local ok, code = Admin.Apply(profile, "Revoke", "Dice", starter, 1)
	expect(not ok and code == "StarterDie", "core starter ownership retained")
end)

test("admin edits honor active leases and replay only once, then reset defaults without erasing receipts", function()
	local a = FakeStores.new("A")
	local profile = a.store:Load(1)
	profile.Receipts = { "already-paid" }
	local b = FakeStores.new("B", a)
	local editId = "11111111-1111-1111-1111-111111111111"
	local function grant(p)
		return Admin.Apply(p, "Give", "Gold", "", 25)
	end
	local ok, code = b.store:EditOffline(1, editId, grant)
	expect(not ok, "active lease prevents the edit")
	expectEq(code, "LeaseHeld", "active lease")
	expect(a.store:Save(1, true), "owner released profile")
	expect(b.store:EditOffline(1, editId, grant), "grant applied")
	expect(b.store:EditOffline(1, editId, grant), "retry recognized")
	expectEq(a.backing._data[KEY].Gold, 25, "grant applied once")
	expect(
		b.store:EditOffline(1, "22222222-2222-2222-2222-222222222222", function(p)
			return Admin.Apply(p, "Reset", "", "RESET", 0)
		end),
		"reset applied"
	)
	local stored = a.backing._data[KEY]
	expectEq(stored.Gold, 0, "gold reset")
	expectEq(stored.Gems, ProfileSchema.Default().Gems, "ordinary gem wallet back to the starting amount")
	expectEq(Admin.IsAllowed(855002824), true, "requester allowlist survives a reset")
	expectEq(stored.Receipts[1], "already-paid", "paid receipt preserved")
end)

test("new player loads defaults, leased, and nothing else is written", function()
	local fake = FakeStores.new("A")
	local profile = fake.store:Load(1)
	expect(profile ~= nil, "loaded")
	expectEq(profile.Gold, 0, "default gold")
	expectEq(fake.backing._data[KEY].sessionLease.jobId, "A", "lease written")
	expectEq(profile.profileRevision, 1, "revision bumped")
end)

test("save persists changes and keeps the lease; release clears it", function()
	local fake = FakeStores.new("A")
	local profile = fake.store:Load(1)
	profile.Gold = 42
	fake.store:MarkDirty(1)
	expect(fake.store:IsDirty(1), "dirty")
	expect(fake.store:Save(1), "save ok")
	expect(not fake.store:IsDirty(1), "clean after save")
	expectEq(fake.backing._data[KEY].Gold, 42, "stored gold")
	expectEq(fake.backing._data[KEY].sessionLease.jobId, "A", "lease kept")
	expect(fake.store:Save(1, true), "release ok")
	expectEq(fake.backing._data[KEY].sessionLease, nil, "lease cleared")
	expect(not fake.store:IsLoaded(1), "forgotten")
end)

test("a lease held by another job blocks the load and writes nothing", function()
	local a = FakeStores.new("A")
	a.store:Load(1)
	local before = a.backing._data[KEY]
	local b = FakeStores.new("B", a)
	local profile, reason = b.store:Load(1)
	expectEq(profile, nil, "no profile")
	expectEq(reason, "LeaseHeld", "reason")
	expectEq(a.backing._data[KEY].profileRevision, before.profileRevision, "untouched")
end)

test("an expired lease can be taken over, and the old server then loses its lease", function()
	local a = FakeStores.new("A")
	local profile = a.store:Load(1)
	profile.Gold = 5
	a.store:MarkDirty(1)
	a.time.now += 10000
	local b = FakeStores.new("B", a)
	expect(b.store:Load(1) ~= nil, "B takes over")
	local ok, reason = a.store:Save(1)
	expect(not ok, "A cannot save")
	expectEq(reason, "LeaseLost", "reason")
	expectEq(a.store:Get(1), nil, "A drops the profile")
	expectEq(b.backing._data[KEY].Gold, 0, "A did not overwrite B's data")
	local again, again2 = a.store:Save(1)
	expect(not again and again2 == "LeaseLost", "A stays locked out")
end)

test("a failed load is never overwritten: newer version and corrupt data", function()
	local fake = FakeStores.new("A")
	fake.backing._data[KEY] = { Version = 99, Gold = 7 }
	local profile, reason = fake.store:Load(1)
	expectEq(profile, nil, "no profile")
	expectEq(reason, "NewerVersion", "reason")
	expectEq(fake.backing._data[KEY].Gold, 7, "stored data untouched")
	expectEq(fake.backing._data[KEY].sessionLease, nil, "no lease taken")
	expect(fake.store:Save(1) == false, "nothing to save")

	fake.backing._data[KEY] = "garbage"
	local _, reason2 = fake.store:Load(1)
	expectEq(reason2, "Corrupt", "corrupt reason")
	expectEq(fake.backing._data[KEY], "garbage", "garbage untouched")

	fake.backing._data[KEY] = { Version = "1", Gold = 71 }
	local rejected, reason3 = fake.store:Load(1)
	expectEq(rejected, nil, "bad version type not loaded")
	expectEq(reason3, "Corrupt", "bad version reason")
	expectEq(fake.backing._data[KEY].Gold, 71, "bad save untouched")
	expectEq(fake.backing._data[KEY].sessionLease, nil, "no lease for bad save")
end)

test("a DataStore outage on load fails after retries without writing", function()
	local fake = FakeStores.new("A")
	fake.backing.failNext = 100
	local profile, reason = fake.store:Load(1)
	expectEq(profile, nil, "no profile")
	expect(string.find(reason, "DataStoreError", 1, true) ~= nil, "reason: " .. tostring(reason))
	expectEq(#fake.sleeps, DataStoreGateway.MAX_ATTEMPTS - 1, "backed off between attempts")
	expectEq(fake.sleeps[2], fake.sleeps[1] * 2, "exponential")
	expectEq(fake.backing._data[KEY], nil, "nothing written")
	expect(not fake.store:IsLoaded(1), "not loaded")
end)

test("save retries through transient failures and keeps data on permanent ones", function()
	local fake = FakeStores.new("A")
	local profile = fake.store:Load(1)
	profile.Gold = 9
	fake.store:MarkDirty(1)
	fake.backing.failNext = 2
	expect(fake.store:Save(1), "succeeds on third attempt")
	expectEq(fake.backing._data[KEY].Gold, 9, "stored")

	profile.Gold = 11
	fake.store:MarkDirty(1)
	fake.backing.failNext = 100
	local ok, reason = fake.store:Save(1)
	expect(not ok and string.find(reason, "DataStoreError", 1, true) ~= nil, "reports failure")
	expectEq(fake.store:Get(1).Gold, 11, "live profile kept")
	expect(fake.store:IsDirty(1), "still dirty")
	fake.backing.failNext = 0
	expect(fake.store:Save(1), "later save works")
	expectEq(fake.backing._data[KEY].Gold, 11, "stored later")
end)

test("a release that races a change saves the change too", function()
	local fake = FakeStores.new("A")
	local profile = fake.store:Load(1)
	-- Mutate from inside the write, as a yielding save would allow.
	local real = fake.backing.UpdateAsync
	local mutated = false
	fake.backing.UpdateAsync = function(self, key, transform)
		local result = real(self, key, transform)
		if not mutated then
			mutated = true
			profile.Gold = 77
			fake.store:MarkDirty(1)
		end
		return result
	end
	expect(fake.store:Save(1, true), "release ok")
	expectEq(fake.backing._data[KEY].Gold, 77, "late change saved")
	expectEq(fake.backing._data[KEY].sessionLease, nil, "released")
end)

test("stored data repaired on load is written back with the lease", function()
	local fake = FakeStores.new("A")
	local stored = ProfileSchema.Default()
	stored.Gold = -5.7
	stored.BestWave = 3.5
	stored.Extra = 1
	fake.backing._data[KEY] = stored
	local profile = fake.store:Load(1)
	expectEq(profile.Gold, 0, "repaired gold")
	expectEq(profile.BestWave, 0, "repaired best wave")
	expectEq(fake.backing._data[KEY].BestWave, 0, "repair persisted")
	expectEq(fake.backing._data[KEY].Extra, nil, "unknown field dropped")
end)

test("release and Forget only clear their own entry, never a newer load", function()
	local fake = FakeStores.new("A")
	local first = fake.store:Load(1)
	local token = fake.store:Peek(1)
	expect(token == first, "peek returns the live table")
	fake.store:Forget(1, {}) -- some other table: ignored
	expect(fake.store:IsLoaded(1), "foreign token does not forget")
	fake.store:Forget(1, token)
	expect(not fake.store:IsLoaded(1), "matching token forgets")

	-- A newer entry for the same user survives a stale entry's release.
	local second = fake.store:Load(1)
	expect(second ~= nil and fake.store:IsLoaded(1), "reloaded")
	fake.store:Forget(1, first)
	expect(fake.store:IsLoaded(1), "stale token leaves the newer entry")
	expect(fake.store:Get(1) == second, "newer profile still live")
end)
