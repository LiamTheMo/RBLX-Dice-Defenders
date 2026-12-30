-- Revamp refund (Rules/Refund): the formula from the real roll config, the join hook's idempotency, a new profile, an already
-- refunded one, the Mythic pity cap, the per-profile caps and the flag-off no-op.

local Server = game:GetService("ServerScriptService").Server
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)
local Progression = require(Server.Config.Progression)
local RollConfig = require(Server.Config.Roll)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Refund = require(Server.Rules.Refund)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)

local POOL = RollConfig.ById.Standard
local PRICE = 100 -- Standard's one-roll price: asserted below so a price change fails here loudly

local bossOnly = Balance.DropOnly -- boss and raid dice

local function idOf(rarity: string, boss: boolean?): string
	local ids = {}
	for id, d in Dice.Types do
		if d.rarity == rarity and (boss == true) == (bossOnly[id] == true) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids[1]
end

local function profileWith(dice)
	local p = ProfileSchema.Default()
	p.Refund = nil -- an old save, not decided yet
	for id, entry in dice do
		p.Dice[id] = entry
	end
	return p
end

local ON = table.freeze({
	Enabled = true,
	ResetInventory = true,
	Pool = "Standard",
	MaxGems = 10_000_000,
	MaxCoins = 100_000_000,
	MaxCrystals = 1_000_000,
})

test("price and odds the examples rely on", function()
	expectEq(PRICE, require(Server.Rules.Roll).Price(POOL, 1, 0), "one roll")
	expectEq(POOL.Pity.Rarity, "Mythic", "pity rarity")
	expectEq(POOL.Pity.Max, 1500, "pity cap")
end)

test("5 Legendaries = 5 / 1% rolls = 50,000 Gems", function()
	local r = Refund.Compute(profileWith({ [idOf("Legendary")] = { Level = 1, Copies = 4 } }), ON)
	expectEq(r.Gems, 50_000, "gems")
	expectEq(r.Coins, 0, "coins")
	expectEq(r.Breakdown.Legendary.Copies, 5, "copies")
end)

test("every rarity: copies / p x price, the first copy of a non-starter counts, rounded up", function()
	for rarity, p in { Common = 0.5889, Rare = 0.30, Epic = 0.10, Legendary = 0.01, Secret = 0.0001 } do
		local id = idOf(rarity)
		local r = Refund.Compute(profileWith({ [id] = { Level = 1, Copies = 2 } }), ON)
		local copies = if table.find(Dice.Deck, id) then 2 else 3 -- a starter's first copy is free
		expectEq(r.Breakdown[rarity].Copies, copies, rarity .. " copies")
		expectEq(r.Breakdown[rarity].Gems, math.ceil(copies / p * PRICE - 1e-9), rarity .. " gems")
	end
end)

test("Mythic is capped by pity: (1 - (1 - p)^1500) / p rolls, below the uncapped 1 / p", function()
	local r = Refund.Compute(profileWith({ [idOf("Mythic")] = { Level = 1, Copies = 0 } }), ON)
	local rolls = (1 - 0.999 ^ 1500) / 0.001
	expectNear(r.Gems, rolls * PRICE, 1, "capped gems")
	expect(r.Gems < 1000 * PRICE, "below the uncapped 100,000")
	expect(r.Gems > 70_000, "about 77,700")
	expectEq(Refund.ExpectedRolls(POOL, "Secret"), 10_000, "Secret has no pity")
end)

test(
	"levels: the copies a level-up spent are refunded as rolls, its Gold exactly; a starter's first copy is free",
	function()
		local r = Refund.Compute(profileWith({ C01 = { Level = 3, Copies = 2 } }), ON)
		local copies = 2 + Progression.CopiesFor("Common", 1) + Progression.CopiesFor("Common", 2)
		expectEq(r.Breakdown.Common.Copies, copies, "copies")
		expectEq(r.Coins, Progression.GoldCost("Common", 1) + Progression.GoldCost("Common", 2), "coins")
		expectEq(r.Gems, math.ceil(copies / 0.5889 * PRICE - 1e-9), "gems")
	end
)

test("a starters-only profile refunds nothing", function()
	local r = Refund.Compute(ProfileSchema.Default(), ON)
	expectEq(r.Gems + r.Coins, 0, "zero")
	expectEq(next(r.Breakdown), nil, "no rows")
end)

test("sample profiles", function()
	local mid = Refund.Compute(
		profileWith({
			[idOf("Legendary")] = { Level = 4, Copies = 1 },
			[idOf("Epic")] = { Level = 5, Copies = 3 },
			C02 = { Level = 6, Copies = 10 },
		}),
		ON
	)
	local whale = Refund.Compute(
		profileWith({
			[idOf("Mythic")] = { Level = 4, Copies = 2 },
			[idOf("Legendary")] = { Level = 9, Copies = 3 },
			[idOf("Secret")] = { Level = 1, Copies = 0 },
		}),
		ON
	)
	print(
		("mid %d Gems %d Gold; whale %d Gems %d Gold (capped %s)"):format(
			mid.Gems,
			mid.Coins,
			whale.Gems,
			whale.Coins,
			tostring(whale.Capped)
		)
	)
	expect(mid.Gems > 0 and mid.Coins > 0 and whale.Gems > mid.Gems, "ordered")
end)

test("caps: the per-profile maximum applies and is reported", function()
	local r = Refund.Compute(profileWith({ [idOf("Secret")] = { Level = 1, Copies = 12 } }), ON)
	expectEq(r.Gems, ON.MaxGems, "gems capped")
	expect(r.Capped, "flagged")
end)

test("corrupt input never makes a negative, NaN or huge amount", function()
	local p =
		profileWith({ C01 = { Level = 0 / 0, Copies = -5 }, C02 = "x", ZZZ = { Level = 1, Copies = 1 }, [5] = {} })
	local r = Refund.Compute(p, ON)
	expect(r.Gems == r.Gems and r.Gems >= 0 and r.Coins == r.Coins and r.Coins >= 0, "finite")
	expectEq(Refund.Compute(nil, ON).Gems, 0, "nil profile")
	expectEq(Refund.Compute({ Dice = 5 }, ON).Gems, 0, "bad Dice")
end)

test("OnJoin: decides once, pays nothing, resets the dice; Claim pays once and never twice", function()
	local p = profileWith({ [idOf("Legendary")] = { Level = 1, Copies = 4 }, C01 = { Level = 2, Copies = 0 } })
	p.Gems, p.Gold = 10, 20
	expect(Refund.OnJoin(p, ProfileSchema.VERSION, ON), "decided")
	expectEq(p.Gems, 10, "nothing paid on join")
	expectEq(p.Refund.Claimed, false, "pending for the popup")
	expectEq(p.Refund.Version, ProfileSchema.VERSION, "computed at version")
	expectEq(p.Dice[idOf("Legendary")], nil, "inventory reset")
	expectEq(p.Dice.C01.Level, 1, "starter level reset")
	expectEq(#p.Deck, #Dice.Deck, "starter deck")
	local view = Refund.Pending(p)
	expect(view ~= nil and view.Gems == p.Refund.Gems and view.Breakdown.Legendary ~= nil, "popup view")
	expect(not Refund.OnJoin(p, ProfileSchema.VERSION, ON), "a second join decides nothing")
	local ok, granted = Refund.Claim(p, ON)
	expect(ok and granted.Gems == p.Refund.Gems, "claimed")
	expectEq(p.Gems, 10 + granted.Gems, "gems landed")
	expectEq(p.Gold, 20 + granted.Gold, "gold landed")
	expectEq(p.Refund.Claimed, true, "claimed in the same step")
	expectEq(Refund.Pending(p), nil, "no popup after")
	local gems = p.Gems
	local ok2, code2 = Refund.Claim(p, ON)
	expect(not ok2 and code2 == "AlreadyClaimed" and p.Gems == gems, "a repeat claim pays nothing")
	local saved = ProfileSchema.Migrate(p)
	expect(saved.Refund.Claimed and saved.Refund.Gems == granted.Gems, "record survives a save")
	expect(not Refund.OnJoin(saved, ProfileSchema.VERSION, ON), "and a reload")
end)

test("Claim: no record, and a pending record survives a save until claimed", function()
	local ok, code = Refund.Claim(ProfileSchema.Default(), ON)
	expect(not ok and code == "AlreadyClaimed", "a new profile owes nothing")
	local none = ProfileSchema.Default()
	none.Refund = nil
	local ok2, code2 = Refund.Claim(none, ON)
	expect(not ok2 and code2 == "NoRefund", "undecided")
	local p = profileWith({ [idOf("Epic")] = { Level = 1, Copies = 2 } })
	Refund.OnJoin(p, ProfileSchema.VERSION, ON)
	local saved = ProfileSchema.Migrate(p)
	expectEq(saved.Refund.Claimed, false, "still pending after a save")
	expect(Refund.Claim(saved, ON), "claimable after the reload")
end)

test("OnJoin: reset flag off keeps the inventory, still decides once", function()
	local p = profileWith({ [idOf("Epic")] = { Level = 1, Copies = 0 } })
	Refund.OnJoin(
		p,
		ProfileSchema.VERSION,
		{ Enabled = true, ResetInventory = false, Pool = "Standard", MaxGems = 1e6, MaxCoins = 1e7 }
	)
	expect(p.Dice[idOf("Epic")] ~= nil and p.Refund.Claimed == false, "kept")
end)

test("OnJoin: a new profile and an already-refunded profile get nothing", function()
	local fresh = ProfileSchema.Default()
	expect(not Refund.OnJoin(fresh, ProfileSchema.VERSION, ON) and fresh.Gems == 500 and fresh.Gold == 0, "new profile")
	local done = profileWith({ [idOf("Legendary")] = { Level = 5, Copies = 9 } })
	done.Refund = {
		Claimed = true,
		Gems = 1,
		Coins = 1,
		Version = 19,
		Breakdown = {},
		Crystals = 0,
		CrystalsClaimed = true,
		Overhaul = true,
	}
	expect(
		not Refund.OnJoin(done, ProfileSchema.VERSION, ON)
			and done.Gems == 500
			and done.Dice[idOf("Legendary")].Level == 5,
		"already refunded"
	)
end)

test("OnJoin: a record from before the overhaul is redone, its unclaimed amounts kept", function()
	local p = profileWith({ [idOf("Legendary")] = { Level = 1, Copies = 4 } })
	p.Refund =
		{ Claimed = false, Gems = 7, Coins = 3, Version = 22, Breakdown = {}, Crystals = 2, CrystalsClaimed = false }
	expect(Refund.OnJoin(p, ProfileSchema.VERSION, ON), "redone")
	expectEq(p.Refund.Gems, 50_000 + 7, "old pending gems plus the current dice")
	expectEq(p.Refund.Coins, 3, "old pending gold")
	expectEq(p.Refund.Crystals, 2, "old pending crystals")
	expect(p.Refund.Claimed == false and p.Refund.Overhaul == true, "pending, stamped")
	expectEq(p.Dice[idOf("Legendary")], nil, "dice reset")
	expect(not Refund.OnJoin(p, ProfileSchema.VERSION, ON), "once")
	local claimed = profileWith({ [idOf("Epic")] = { Level = 1, Copies = 1 } })
	claimed.Refund =
		{ Claimed = true, Gems = 9, Coins = 9, Version = 22, Breakdown = {}, Crystals = 0, CrystalsClaimed = true }
	expect(
		Refund.OnJoin(claimed, ProfileSchema.VERSION, ON) and claimed.Refund.Gems == 2_000,
		"a claimed one pays the new dice only"
	)
end)

test("OnJoin: flag off changes nothing and records nothing", function()
	local OFF = table.clone(ON)
	OFF.Enabled, OFF.ResetInventory = false, false
	local p = profileWith({ [idOf("Legendary")] = { Level = 5, Copies = 9 } })
	local before = ProfileSchema.DeepCopy(p)
	expect(not Refund.OnJoin(p, ProfileSchema.VERSION, OFF), "no change")
	expectEq(p.Refund, nil, "still undecided: enabling later still refunds")
	expectEq(p.Gems, before.Gems, "gems")
	expectEq(p.Dice[idOf("Legendary")].Level, 5, "dice")
end)

test("Claim: an overflowing grant stays pending and retries, never half-applied", function()
	local p = profileWith({ [idOf("Legendary")] = { Level = 1, Copies = 4 } })
	Refund.OnJoin(p, ProfileSchema.VERSION, ON)
	p.Gems = require(Server.Rules.Economy).MAX
	local ok, code = Refund.Claim(p, ON)
	expect(not ok and code == "Overflow" and p.Refund.Claimed == false, "pending")
	expectEq(p.Gems, require(Server.Rules.Economy).MAX, "no partial grant")
	p.Gems = 0
	expect(Refund.Claim(p, ON) and p.Gems == 50_000 and p.Refund.Claimed, "paid on the retry")
end)

test("caps: 10x the first draft, so a Secret holder is no longer capped by one die", function()
	expectEq(Balance.RevampRefund.MaxGems, 10_000_000, "gems cap")
	expectEq(Balance.RevampRefund.MaxCoins, 100_000_000, "coins cap")
	local r = Refund.Compute(profileWith({ [idOf("Secret")] = { Level = 1, Copies = 2 } }), Balance.RevampRefund)
	expectEq(r.Gems, 3_000_000, "three Secret copies are paid in full")
	expect(not r.Capped, "not capped")
end)

test("masteries: copies spent on masteries are refunded like level-up copies", function()
	local DieMastery = require(game:GetService("ReplicatedStorage").Shared.DieMastery)
	local id = idOf("Legendary")
	local plain = Refund.Compute(profileWith({ [id] = { Level = 1, Copies = 0 } }), ON)
	local mastered = Refund.Compute(profileWith({ [id] = { Level = 1, Copies = 0, Mas = 2 } }), ON)
	expectEq(
		mastered.Breakdown.Legendary.Copies - plain.Breakdown.Legendary.Copies,
		DieMastery.Spent("Legendary", 2),
		"copies"
	)
end)

test("schema: a v18 save migrates with no record, a bad record is dropped", function()
	local old = ProfileSchema.Migrate({ Version = 18, Gems = 5, Refund = { Claimed = true } })
	expectEq(old.Version, ProfileSchema.VERSION, "version")
	expectEq(old.Refund, nil, "undecided")
	local junk = ProfileSchema.Migrate({ Version = ProfileSchema.VERSION, Refund = { Claimed = "yes", Gems = 9 } })
	expectEq(junk.Refund, nil, "malformed dropped")
end)

test(
	"legacy ids: the v21 roster is priced by its own rarities, and a die the live roster lacks counts only as legacy",
	function()
		local retired = { E13 = { Level = 1, Copies = 3 }, E14 = { Level = 1, Copies = 0 } }
		local gone = { XE13 = { Level = 1, Copies = 3 }, C21 = { Level = 1, Copies = 3 } }
		local live = Refund.Compute(profileWith({ XE13 = gone.XE13 }), ON)
		expectEq(live.Gems + live.Coins, 0, "an id the live roster lacks pays nothing")
		local new = Refund.Compute(profileWith({ C21 = gone.C21 }), ON, true)
		expectEq(new.Gems + new.Coins, 0, "a die newer than v21 is not legacy")
		local legacy = Refund.Compute(profileWith(retired), ON, true)
		expectEq(legacy.Breakdown.Epic.Copies, 1 + 3 + 1, "Epic: unlock copies + spare")
		expectEq(legacy.Gems, math.ceil(5 * Refund.ExpectedRolls(POOL, "Epic") * PRICE), "gems")
	end
)

test("AddRetired: nothing owed leaves the record alone; a pending record grows and stays pending", function()
	local record = {
		Claimed = false,
		Gems = 10,
		Coins = 5,
		Version = 19,
		Breakdown = { Epic = { Copies = 1, Gems = 10, Coins = 5 } },
	}
	expect(Refund.AddRetired(record, {}, ON) == record, "empty")
	local grown = Refund.AddRetired(record, { E12 = { Level = 1, Copies = 0 } }, ON)
	expectEq(grown.Claimed, false, "pending")
	expectEq(grown.Breakdown.Epic.Copies, 2, "rows merge")
	expect(grown.Gems > 10 and record.Gems == 10, "grown without touching the input")
	expectEq(grown.Version, 22, "stamped")
end)

-- Trait Crystal refund (docs/REFUND_TRAIT_CRYSTALS.md)
local function traitOf(rarity: string): string
	for _, t in TraitDefs.List do
		if t.Rarity == rarity then
			return t.Id
		end
	end
	error("no trait of " .. rarity)
end

test("trait crystals: per tier = ceil(1 / P(tier or better) x Cost), Common and none = 0", function()
	local want = { Common = 0, Rare = 2, Epic = 5, Legendary = 15, Mythic = 36, Secret = 334 } -- weights 48.2/30/15/4/2.5/0.3
	for rarity, crystals in want do
		local p = profileWith({ C01 = { Level = 1, Copies = 0, Trait = traitOf(rarity) } })
		local r = Refund.TraitCrystals(p, ON)
		expectEq(r.Crystals, crystals * TraitDefs.Cost, rarity)
	end
	expectEq(Refund.TraitCrystals(profileWith({}), ON).Crystals, 0, "no traits")
	expectEq(
		Refund.TraitCrystals({ Dice = { C01 = 5, X99 = { Trait = traitOf("Secret") }, [1] = {} } }, ON).Crystals,
		0,
		"odd data"
	)
end)

test("trait crystals: the stored slot counts, several dice add up, nothing double counts with gems", function()
	local p = profileWith({
		C01 = { Level = 1, Copies = 0, Trait = traitOf("Legendary"), StoredTrait = traitOf("Epic") },
		C02 = { Level = 1, Copies = 0, Trait = traitOf("Mythic") },
	})
	local r = Refund.TraitCrystals(p, ON)
	expectEq(r.Crystals, 15 + 5 + 36, "sum")
	expectEq(r.Breakdown.Epic.Count, 1, "epic row")
	expectEq(Refund.Compute(p, ON).Gems, 0, "gems ignore traits")
end)

test("trait crystals: the profile cap", function()
	local cfg = table.clone(ON)
	cfg.MaxCrystals = 100
	local r = Refund.TraitCrystals(profileWith({ C01 = { Level = 1, Copies = 0, Trait = traitOf("Secret") } }), cfg)
	expectEq(r.Crystals, 100, "capped")
	expect(r.Capped, "flag")
end)

test("trait crystals: an undecided profile gets gems and crystals once; claim pays both once", function()
	local p = profileWith({
		C01 = { Level = 1, Copies = 0, Trait = traitOf("Legendary") },
		[idOf("Epic")] = { Level = 1, Copies = 0 },
	})
	p.TraitCrystals = 7
	expect(Refund.OnJoin(p, 22, ON), "decided")
	expectEq(p.Refund.Crystals, 15, "recorded before the reset")
	expect(p.Dice.C01.Trait == nil, "reset wiped the trait")
	expect(not Refund.OnJoin(p, 22, ON), "second join: nothing")
	local ok, bundle = Refund.Claim(p, ON)
	expect(ok and bundle.TraitCrystals == 15 and bundle.Gems ~= nil, "paid")
	expectEq(p.TraitCrystals, 22, "credited once")
	local again, code = Refund.Claim(p, ON)
	expect(not again and code == "AlreadyClaimed", "idempotent")
	expectEq(p.TraitCrystals, 22, "no second credit")
end)

test("trait crystals: a gem refund decided and claimed earlier still gets its crystals, once", function()
	local p = profileWith({ C01 = { Level = 1, Copies = 0, Trait = traitOf("Mythic") } })
	p.Refund = { Claimed = true, Gems = 5, Coins = 0, Version = 22, Breakdown = {} } -- old record, no Crystals key
	expect(Refund.OnJoin(p, 22, ON), "crystals decided")
	expectEq(p.Refund.Crystals, 36, "amount")
	expect(not Refund.OnJoin(p, 22, ON), "once")
	expectEq(Refund.Pending(p).Gems, 0, "popup shows crystals only")
	local ok, bundle = Refund.Claim(p, ON)
	expect(ok and bundle.Gems == nil and bundle.TraitCrystals == 36, "only crystals paid")
	expect(not (Refund.Claim(p, ON)), "no second payout")
	expectEq(p.TraitCrystals, 36, "balance")
end)

test("trait crystals: a new profile and a flag-off join get nothing", function()
	local fresh = ProfileSchema.Default()
	expect(not Refund.OnJoin(fresh, 22, ON), "new profile")
	expectEq(Refund.Pending(fresh), nil, "no popup")
	local old = profileWith({ C01 = { Level = 1, Copies = 0, Trait = traitOf("Secret") } })
	local off = table.clone(ON)
	off.Enabled = false
	expect(not Refund.OnJoin(old, 22, off), "off")
	expect(old.Refund == nil, "untouched")
end)
