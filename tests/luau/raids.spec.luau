-- Raids: the cleared key, pay rules, the remote shape, the shared profile.Challenges
-- sanitiser, and a real Co-op Match that applies the raid's fields (HP, lives, every boss the same variant).

local Server = game:GetService("ServerScriptService").Server
local Raids = require(Server.Rules.Raids)
local Config = require(Server.Config.Raids)
local Challenges = require(Server.Rules.Challenges)
local Rewards = require(Server.Rules.Rewards)
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)
local Stages = require(Server.Config.Stages)
local Inventory = require(Server.Config.Inventory)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)
local Balance = require(Server.Config.Balance)

local KEY = "R_CrimsonSiege"

local function fresh()
	local p = ProfileSchema.Default()
	p.Xp = 4500 -- level 10: both raids (Shared/UnlockDefs)
	p.Challenges = { R_CrimsonSiege1 = true, R_CrimsonSiege2 = true } -- up to the last stage
	return p
end

local NEVER = {
	NextNumber = function()
		return 1
	end,
} -- no die ever drops
local ALWAYS = {
	NextNumber = function()
		return 0
	end,
}

test("config: the raid is valid and flat", function()
	expect(Raids.ValidConfig(), "ValidConfig")
	local raid = Config.List[3]
	expect(raid.Modifier.BossVariant == "HexEmperor", "the Hex Emperor")
	expect(Rewards.Valid(Raids.Bundle(raid.Pay)), "valid bundle")
end)

test("find and keys", function()
	local e = Raids.Find(3)
	expectEq(e.Stage, 3, "stage")
	expectEq(e.Boss, "HexEmperor", "boss")
	expectEq(Raids.Find(#Config.List + 1), nil, "bad index")
	expect(Raids.IsKey(KEY), "the cleared key")
	for _, bad in { "A20000_1", "R", "R_", "R_Nope", "R2929", "H5", "" } do
		expect(not Raids.IsKey(bad), "bad key " .. bad)
	end
end)

test("locked until its account level", function()
	expect(Raids.Locked(ProfileSchema.Default(), 1) and not Raids.Locked(fresh(), 1), "locked, then open")
end)

test("stages: three per raid, each opens the next, harder and richer to the raid as written", function()
	local p = fresh()
	p.Challenges = {}
	expect(not Raids.Locked(p, 4) and Raids.Locked(p, 5) and Raids.Locked(p, 6), "only the first stage is open")
	expect(Raids.Claim(p, 4, Random.new(1)), "stage 1 cleared")
	expect(
		not Raids.Locked(p, 5) and Raids.Locked(p, 6) and Raids.Locked(p, 2),
		"it opens stage 2 of its own raid only"
	)
	for i, raid in Config.List do
		expectEq(raid.Of, 3, "three stages")
		local last = Config.List[i - 1]
		if raid.Level > 1 then
			expect(raid.Group == last.Group and raid.Modifier.Fight.Hp > last.Modifier.Fight.Hp, "harder")
			for kind, n in raid.Pay do
				local least = function(v)
					return if type(v) == "table" then v[1] else v
				end
				expect(least(n) >= least(last.Pay[kind]), `{raid.Id} pays at least as much {kind}`)
			end
			for _, d in last.Dice do
				for _, e in raid.Dice do
					expect(e.Id ~= d.Id or e.Chance > d.Chance, `{raid.Id} {d.Id}`)
				end
			end
		end
	end
end)

test("raid dice only drop, their relics are only sold in the token shop", function()
	local EvoMats = require(Server.Config.EvoMats)
	local Ranger = require(Server.Rules.Ranger)
	local Market = require(Server.Config.Market)
	local sold = {}
	for name, shop in Market.Shops do
		for _, list in { shop.Offers, shop.Pool or {} } do
			for _, o in list do
				expect(o.Bundle.Dice == nil, o.Id .. " is no die")
				for id in o.Bundle.Items or {} do
					sold[id] = name ~= "Uruk" -- Ranger drops the event dice's items too, once the event has opened
				end
			end
		end
	end
	for _, die in Balance.RaidDice do
		expect(EvoMats.RaidRelics[die] and sold["Relic" .. die], die .. " sold")
	end
	for world = 1, 4 do
		for _, d in Ranger.Drops(world, 3) do
			expect(not sold[d.Id], d.Id .. " is the shop's")
		end
	end
	local p = fresh()
	local ok, paid = Raids.Claim(p, 3, ALWAYS)
	expect(ok and paid.Items == nil and p.Dice.S06 ~= nil, "a clear drops dice, no items")
end)

test(
	"raid dice: each drops by its own chance, only from the raid, and the Heart pays Sokuno's second evolution",
	function()
		local Balance = require(game:GetService("ServerScriptService").Server.Config.Balance)
		local EvoMats = require(game:GetService("ServerScriptService").Server.Config.EvoMats)
		local p = fresh()
		local ok, paid = Raids.Claim(p, 3, ALWAYS)
		expect(ok, "claimed")
		expectEq(p.RaidTokens, 10, "tokens of a clear")
		local ok1, paid1 = Raids.Claim(fresh(), 6, ALWAYS)
		expect(ok1, "second raid claimed")
		for _, id in Balance.RaidDice do
			expectEq((paid.Dice[id] or 0) + (paid1.Dice[id] or 0), 1, id .. " drops in exactly one raid")
			expect(paid.Dice[id] == nil or p.Dice[id] ~= nil, id .. " owned")
		end
		local ok2, none = Raids.Claim(p, 3, NEVER)
		expect(ok2 and none.Dice == nil, "a bad roll drops no die")
		expectEq(p.RaidTokens, 20, "the same again")
		local has = {}
		for stage = 1, 2 do
			for _, line in EvoMats.Cost("S02", "Secret", stage) :: any do
				has[stage .. line.Id] = line.Amount
			end
		end
		expect(has["1RelicS02"] and not has["1RaidTokens"], "evolution 1 keeps the relic")
		expect(has["2RaidTokens"] == 120 and not has["2RelicS02"], "evolution 2 needs the raid")
	end
)

test("claim: every clear pays the same, the first one too", function()
	local p = fresh()
	local pay = Config.List[3].Pay
	for n = 1, 2 do
		local gems = p.Gems
		local ok, paid = Raids.Claim(p, 3, NEVER)
		expect(ok and Rewards.Valid(paid), "clear " .. n)
		expectEq(p.Gems - gems, pay.Gems, "gems")
		expectEq(paid.TraitCrystals, pay.TraitCrystals, "crystals")
		expect(p.Challenges[KEY] == true, "flagged")
	end
	expectEq(select(2, Raids.Claim(p, #Config.List + 1, NEVER)), "BadKey", "bad index")
	local bad = fresh()
	bad.Challenges = nil
	expectEq(select(2, Raids.Claim(bad, 3, NEVER)), "BadKey", "a corrupt profile is refused")
	expectEq(select(2, Challenges.Claim(p, KEY, os.time())), "BadKey", "the challenge claimer never pays a raid key")
end)

test("view: Meta.Raids carries only config-derived display data", function()
	local p = fresh()
	local rows = Raids.View(p)
	expectEq(#rows, #Config.List, "a row per raid")
	local v = rows[3]
	expect(not v.Locked and not v.Done, "fresh")
	expect(v.Rewards[1] ~= nil and v.Portrait == "HexEmperor" and v.BossName == "Hex Emperor", "rewards and boss")
	Raids.Claim(p, 3, NEVER)
	local v2 = Raids.View(p)[3]
	expect(not v2.Locked and v2.Done, "cleared, still open")
	expectEq(v2.Rewards[1].Amount, v.Rewards[1].Amount, "the same pay next")
	expect(Raids.View(ProfileSchema.Default())[3].Locked, "locked below stage 3")
end)

test("remote shape: StartRaid(index) only", function()
	local shape = RemoteGuard.Specs.StartRaid
	expectEq(shape.argc, 2, "seq, index")
	expect(shape.check(1), "valid")
	for _, bad in { 0, #Config.List + 1, 1.5, "1", true, 0 / 0, math.huge } do
		expect(not shape.check(bad), "rejects " .. tostring(bad))
	end
	expect(not shape.check(nil), "rejects nil")
	expect(Balance.Remotes.StartRaid.rate > 0 and Balance.Remotes.StartRaid.burst > 0, "has a bucket")
end)

test("profile: the raid key stays for good; bad, old and weekly keys are pruned, no version bump", function()
	local now = os.time()
	local p = ProfileSchema.Default()
	local version = ProfileSchema.Migrate(ProfileSchema.Default()).Version
	p.Challenges = { [KEY] = true, ["R2929"] = true, ["R"] = true, ["R_Nope"] = true }
	local loaded = ProfileSchema.Migrate(p)
	local n = 0
	for _ in loaded.Challenges do
		n += 1
	end
	expect(loaded.Challenges[KEY] == true and n == 1, "only the raid's key survives")
	expectEq(loaded.Version, version, "no version bump")
	local many = { [KEY] = true }
	for i = 0, 300 do
		many[`M{now // 1800 + i}`] = true
	end
	local clean, count = Challenges.Clean(many, now), 0
	for _ in clean do
		count += 1
	end
	expect(count <= 240 and clean[KEY] == true, "the key count stays bounded and the raid key is not the one dropped")
end)

-- Two-seat Co-op states on the raid stage.
local function raidState()
	local state = Match.New(7, Random.new(3), 0, Dice.Deck, Dice.Deck)
	state.stage = Config.List[3].Stage
	return state
end

local function plainState()
	local state = Match.New(7, Random.new(3), 0, Dice.Deck, Dice.Deck)
	state.stage = Config.List[3].Stage
	return state
end

local function bossQueue(state, wave)
	state.wave = wave - 1
	local t = 0
	for _ = 1, 600 do
		t += 0.1
		Match.Step(state, t)
		if state.wave == wave then
			break
		end
	end
	return state.queue
end

test("match: the raid's fields apply in a real Co-op match", function()
	local mod = Config.List[3].Modifier
	local state = raidState()
	expectEq(state.mode, "Coop", "two seats")
	expect(Match.SetModifier(state, mod), "a raid field table is accepted")
	expectEq(state.lives, math.min(Balance.StartLives, mod.Lives), "lives capped")
	expectEq(state.nextBossVariant, mod.BossVariant, "the first boss is the raid boss")
	expect(not Match.SetModifier(plainState(), 5) and not Match.SetModifier(plainState(), true), "junk is refused")
	for _, entry in Match.BossPlan(state, 4) do
		expectEq(entry.Variant, mod.BossVariant, "every planned boss is the raid boss")
	end
	state.stage = Config.List[3].Stage
	for t = 1, 60 do
		Match.Step(state, t * 0.1)
	end
	expectEq(#state.enemies, 1, "one long fight: the boss, no wave")
	expectEq(state.enemies[1].maxHp, mod.Fight.Hp * mod.Fight.CoopHpMul, "his health for two")
end)

test("match: the boss variant stays the raid boss after every boss spawns", function()
	local mod = Config.List[3].Modifier
	local state = raidState()
	state.stage = Config.List[3].Stage
	Match.SetModifier(state, mod)
	state.lives = 1e6 -- an undefended board must survive to the third boss
	local t = 0
	for _ = 1, 20000 do
		t += 0.1
		Match.Step(state, t)
		if state.bossCount >= 3 or state.phase ~= "Playing" then
			break
		end
	end
	for wave, variant in state.bossByWave do
		expectEq(variant, mod.BossVariant, "wave " .. wave .. " boss")
	end
	expect(state.bossCount >= 1, "at least one boss spawned")
	expectEq(state.nextBossVariant, mod.BossVariant, "the next one too")
end)
