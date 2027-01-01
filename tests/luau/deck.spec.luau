-- Deck: shape matrix, ownership checks, Equip copy and no-mutation-on-reject.

local Server = game:GetService("ServerScriptService").Server
local Deck = require(Server.Rules.Deck)
local Quests = require(Server.Config.Quests)

local OWNED = { C01 = {}, C02 = {}, C03 = {}, C04 = {}, C05 = {} }
local GOOD = { "C01", "C02", "C03", "C04", "C05" }

test("Shape accepts up to five distinct ids in a dense array", function()
	expect(Deck.Shape({}), "empty loadout")
	expect(Deck.Shape({ "C01", "C02" }), "partial loadout")
	expect(Deck.Shape(GOOD), "starter")
	expect(Deck.Shape({ "C05", "C01", "C04", "C02", "C03" }), "permutation")
	expect(Deck.Shape({ "a", "b", "c", "d", "12345678" }), "8 byte id")
end)

test("Shape rejects malformed input", function()
	local huge = {}
	for i = 1, 10000 do
		huge[i] = "C" .. i
	end
	local cases = {
		{ "nil", nil },
		{ "string", "C01" },
		{ "number", 5 },
		{ "bool", true },
		{ "6", { "C01", "C02", "C03", "C04", "C05", "C06" } },
		{ "dup", { "C01", "C01", "C02", "C03", "C04" } },
		{ "number value", { "C01", "C02", "C03", "C04", 5 } },
		{ "table value", { "C01", "C02", "C03", "C04", {} } },
		{ "empty string", { "C01", "C02", "C03", "C04", "" } },
		{ "9 bytes", { "C01", "C02", "C03", "C04", "123456789" } },
		{ "string key", { "C01", "C02", "C03", "C04", "C05", x = "C06" } },
		{ "string key replaces", { "C01", "C02", "C03", "C04", x = "C05" } },
		{ "0 based", { [0] = "C01", "C02", "C03", "C04", "C05" } },
		{ "sparse", { [1] = "C01", [3] = "C03" } },
		{ "fraction key", { [1] = "C01", [2] = "C02", [3] = "C03", [4] = "C04", [4.5] = "C05" } },
		{ "nan value", { "C01", "C02", "C03", "C04", NAN } },
		{ "inf key", { [INF] = "C01", "C02", "C03", "C04", "C05" } },
		{ "nested", { { "C01" }, "C02", "C03", "C04", "C05" } },
		{ "huge", huge },
	}
	for _, c in cases do
		expect(Deck.Shape(c[2]) == false, "rejects " .. c[1])
	end
end)

test("Check: UnknownDie before NotOwned, permutation ok", function()
	expect(Deck.Check(OWNED, GOOD), "starter ok")
	expect(Deck.Check(OWNED, { "C05", "C04", "C03", "C02", "C01" }), "permutation ok")
	local _, unknown = Deck.Check(OWNED, { "C01", "C02", "C03", "C04", "ZZZ" })
	expectEq(unknown, "UnknownDie", "not in catalog")
	local _, notOwned = Deck.Check({ C01 = {} }, GOOD)
	expectEq(notOwned, "NotOwned", "catalog die not owned")
	local _, bad = Deck.Check(OWNED, { [2] = "C01" })
	expectEq(bad, "BadDeck", "bad shape")
end)

test("a Rare die equips once owned and is NotOwned (not UnknownDie) otherwise; Mythic is known but unowned", function()
	local deck = { "C01", "C02", "C03", "C04", "R05" }
	local profile = { Dice = { C01 = {}, C02 = {}, C03 = {}, C04 = {}, R05 = {} }, Deck = table.clone(GOOD) }
	expect(Deck.Equip(profile, deck), "owned Rare equips")
	expectEq(profile.Deck[5], "R05", "deck holds the Rare")
	local _, code = Deck.Check(OWNED, deck)
	expectEq(code, "NotOwned", "unowned Rare")
	local _, mythic = Deck.Check(OWNED, { "C01", "C02", "C03", "C04", "M04" })
	expectEq(mythic, "NotOwned", "Mythic is known but unowned")
end)

test("Equip copies the ids; a rejected equip leaves the profile unchanged", function()
	local profile = { Dice = OWNED, Deck = table.clone(GOOD) }
	local ids = { "C05", "C04", "C03", "C02", "C01" }
	expect(Deck.Equip(profile, ids), "equipped")
	expect(profile.Deck ~= ids, "own table")
	ids[1] = "C01"
	expectEq(profile.Deck[1], "C05", "copy independent of caller")
	local before = table.concat(profile.Deck, ",")
	for _, bad in { { [2] = "C01" }, { "C01", "C01", "C02", "C03", "C04" }, { "C01", "C02", "C03", "C04", "ZZZ" } } do
		local ok = Deck.Equip(profile, bad)
		expect(not ok, "rejected")
		expectEq(table.concat(profile.Deck, ","), before, "unchanged")
	end
	expect(Deck.IsReady(profile), "full deck is ready")
	expect(Deck.Equip(profile, { "C01" }) and not Deck.IsReady(profile), "a partial loadout is valid but cannot start")
	expect(Deck.Equip(profile, {}) and #profile.Deck == 0 and not Deck.IsReady(profile), "all slots clear")
	expect(profile.Dice.C01 ~= nil, "unequipping keeps ownership")
end)

test("quest catalog is well formed", function()
	local seen = {}
	local stats = {
		RunsPlayed = true,
		BestWave = true,
		TrialCleared = true,
		Rolls = true,
		DiceUpgraded = true,
		DiceOwned = true,
		DiceEquipped = true,
		DailyClaimed = true,
		ReleaseRedeemed = true,
		TabletsUsed = true,
		GuideClaimed = true,
		TraitRerolls = true,
		DuelsPlayed = true,
		QuestsClaimed = true,
		Summons = true,
		Merges = true,
		PeakPip = true,
		FirstStage = true,
		SecondStage = true,
		TopDieLevel = true,
		DiceQuestClaims = true,
		GuideClaimed2 = true,
	}
	expect(#Quests.List >= 1, "has quests")
	for _, q in Quests.List do
		expect(type(q.Id) == "string" and #q.Id >= 1 and #q.Id <= 16, "id " .. tostring(q.Id))
		expect(not seen[q.Id], "unique " .. q.Id)
		seen[q.Id] = true
		expect(Quests.ById[q.Id] == q, "ById " .. q.Id)
		expect(type(q.Name) == "string" and type(q.Desc) == "string", "text " .. q.Id)
		local sources = (if q.Period ~= nil then 1 else 0) + (if q.Stat ~= nil and stats[q.Stat] == true then 1 else 0)
		if q.Retired and q.Reward.Gold == nil and q.Reward.Gems == nil then
			expectEq(sources, 0, "a retired Daily / Weekly has no source " .. q.Id)
		else
			expect(q.Goal % 1 == 0 and q.Goal >= 1, "goal " .. q.Id)
			expect(((q.Reward.Gold or 0) + (q.Reward.Gems or 0)) >= 1, "pays something " .. q.Id)
			expectEq(sources, 1, "exactly one source " .. q.Id)
		end
	end
end)

test("EquipStartersIfNew equips the five starters only for a never-played empty deck", function()
	local fresh = { RunsPlayed = 0, Deck = {}, Dice = OWNED }
	expect(Deck.EquipStartersIfNew(fresh), "fresh profile equips")
	expectEq(table.concat(fresh.Deck, ","), table.concat(GOOD, ","), "starters equipped")
	local played = { RunsPlayed = 1, Deck = {}, Dice = OWNED }
	expect(not Deck.EquipStartersIfNew(played), "played profile untouched")
	expectEq(#played.Deck, 0, "played deck stays empty")
	local custom = { RunsPlayed = 0, Deck = { "C02" }, Dice = OWNED }
	expect(not Deck.EquipStartersIfNew(custom), "existing deck untouched")
	local noDice = { RunsPlayed = 0, Deck = {}, Dice = {} }
	expect(not Deck.EquipStartersIfNew(noDice), "unowned starters not equipped")
	expectEq(#noDice.Deck, 0, "no change when refused")
end)

test("Lend: the borrowed die takes the last Common's place, and the profile itself stays as it is", function()
	local Lent = { Deck = { "C01", "C02", "C03", "E01", "R01" }, Dice = {}, Items = {} }
	expectEq(table.concat(Deck.Lend(Lent, "L08").Deck, " "), "C01 C02 L08 E01 R01", "a rolled die stays in")
	expectEq(Lent.Deck[3], "C03", "a copy")
	Lent.Deck = { "E01", "R01" }
	expectEq(table.concat(Deck.Lend(Lent, "L08").Deck, " "), "E01 L08", "no Common: the last slot")
	Lent.Deck = { "L08" }
	expectEq(Deck.Lend(Lent, "L08"), Lent, "already theirs")
end)
