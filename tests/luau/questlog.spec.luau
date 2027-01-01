-- Quest Log logic: formatting, reset timers, row building from Meta + Catalog, filters, stable sorts, milestones, claims.

local QL = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.QuestLog
local QuestLogic = require(QL.QuestLogic)
local Sprites = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Sprites)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
local DiceQuestDefs = require(game:GetService("ReplicatedStorage").Shared.DiceQuestDefs)
local CATALOG = require(game:GetService("ServerScriptService").Server.Rules.Catalog).Build()

local function ids(list)
	local out = {}
	for i, it in list do
		out[i] = it.Id
	end
	return table.concat(out, ",")
end

-- QuestSprites needs Rect/Vector2 (not stubbed headless): check a key exists by scanning its source, as catalog.spec does.
local SPRITES_SRC = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/QuestLog/QuestSprites"]
local function isSprite(key: string): boolean
	return string.find(SPRITES_SRC, "\n\t" .. key .. " = {", 1, true) ~= nil
end

local function states(row)
	local out = {}
	for i, m in row.Milestones do
		out[i] = m.State
	end
	return table.concat(out, ",")
end

test("format: grouping and negatives", function()
	expectEq(QuestLogic.format(0), "0", "0")
	expectEq(QuestLogic.format(999), "999", "999")
	expectEq(QuestLogic.format(1000), "1,000", "1000")
	expectEq(QuestLogic.format(1234567), "1,234,567", "1234567")
	expectEq(QuestLogic.format(-2500), "-2,500", "-2500")
	expectEq(QuestLogic.format(-999), "-999", "-999")
end)

test("percent and progressText", function()
	expectEq(QuestLogic.percent(5, 10), 0.5, "half")
	expectEq(QuestLogic.percent(15, 10), 1, "clamp high")
	expectEq(QuestLogic.percent(-3, 10), 0, "clamp low")
	expectEq(QuestLogic.percent(5, 0), 0, "goal 0")
	expectEq(QuestLogic.percent(5, -1), 0, "goal negative")
	expectEq(QuestLogic.progressText(50, 50), "50 / 50", "plain")
	expectEq(QuestLogic.progressText(1500, 2500), "1.5k / 2.5k", "short")
end)

test("resetText boundaries", function()
	expectEq(QuestLogic.resetText(-5), "<1m", "negative")
	expectEq(QuestLogic.resetText(0), "<1m", "0")
	expectEq(QuestLogic.resetText(59), "<1m", "59")
	expectEq(QuestLogic.resetText(60), "1m", "60")
	expectEq(QuestLogic.resetText(3599), "59m", "3599")
	expectEq(QuestLogic.resetText(3600), "1h 0m", "3600")
	expectEq(QuestLogic.resetText(86399), "23h 59m", "86399")
	expectEq(QuestLogic.resetText(86400), "1d 0h", "86400")
	expectEq(QuestLogic.resetText(6 * 86400 + 12 * 3600), "6d 12h", "6d12h")
end)

test("claimState", function()
	expectEq(QuestLogic.claimState({ Goal = 5, Progress = 5, Claimed = true }), "Claimed", "claimed")
	expectEq(QuestLogic.claimState({ Goal = 5, Progress = 5 }), "Claim", "claim")
	expectEq(QuestLogic.claimState({ Goal = 5, Progress = 7 }), "Claim", "over goal")
	expectEq(QuestLogic.claimState({ Goal = 5, Progress = 2 }), "Progress", "progress")
	expectEq(QuestLogic.claimState({ Goal = 0, Progress = 0 }), "Progress", "goal 0 never claimable")
end)

-- Meta.Quests shape (Rules/Quests.View).
local REAL = {
	{
		Id = "EV1",
		Name = "First Steps",
		Desc = "Win a wave",
		Goal = 1,
		Progress = 1,
		Gold = 50,
		Gems = 10,
		Section = "Event",
	},
	{
		Id = "D1",
		Name = "Pest Control",
		Desc = "Kill 50%",
		Goal = 50,
		Progress = 10,
		Gold = 100,
		Gems = 10,
		Section = "Daily",
	},
	{
		Id = "EV3",
		Name = "Verdant Victor",
		Desc = "Win",
		Goal = 1,
		Progress = 0,
		Gold = 250,
		Gems = 0,
		Claimed = true,
		Section = "Event",
	},
	{
		Id = "W1",
		Name = "Weed Out",
		Desc = "Defeat 1000 enemies",
		Goal = 1000,
		Progress = 1000,
		Gold = 200,
		Gems = 30,
		Section = "Weekly",
	},
	{
		Id = "WCH",
		Name = "Regular",
		Desc = "Finish 10 runs",
		Chest = true,
		Goal = 10,
		Progress = 3,
		Gold = 300,
		Gems = 30,
		Section = "Weekly",
	},
	{ Id = "X9", Name = "Mystery", Goal = 2, Progress = 0, Section = "Event" },
}

test("questRows: sections from Meta, order, icons, gems", function()
	local rows = QuestLogic.questRows(REAL)
	expectEq(ids(rows), "D1,W1,WCH,EV1,EV3,X9", "Daily, Weekly, Event; config order inside")
	expectEq(rows[1].Icon, "IconDie", "daily icon")
	expectEq(rows[2].Section, "Weekly", "weekly from Section")
	expectEq(rows[2].Icon, "IconGalaxyDie", "weekly icon")
	expectEq(rows[3].Icon, "IconChest", "a chest has its own icon")
	expectEq(rows[2].Gems, 30, "real gems carried")
	expectEq(rows[4].Gold, 50, "gold carried")
	expectEq(rows[5].Gems, nil, "0 gems hides the box")
	expectEq(rows[5].Claimed, true, "claimed carried")
	expectEq(rows[6].Icon, "IconCrown", "event icon")
	expectEq(rows[6].Desc, "", "missing desc")
	expectEq(rows[6].Gold, 0, "missing gold")
	for _, row in rows do
		expect(isSprite(row.Icon), "icon sprite exists " .. row.Id)
	end
end)

test("Endless rows sit after Weekly; art follows the counter; every reward becomes a chip", function()
	local rows = QuestLogic.questRows({
		{ Id = "EN1", Name = "Hunt", Goal = 5, Progress = 5, Section = "Endless", Counter = "BossKills" },
		{
			Id = "WCH",
			Name = "Chest",
			Goal = 4,
			Progress = 1,
			Section = "Weekly",
			Chest = true,
			Gold = 0,
			Gems = 2000,
			TraitCrystals = 10,
			RandomDie = "Epic",
			Items = {
				{ Id = "EssenceViolet", Amount = 4, Name = "Violet", Rarity = "Epic" },
				{ Id = "TabletLegendary", Amount = 1, Name = "Legendary Shard", Rarity = "Legendary" },
			},
		},
	})
	expectEq(ids(rows), "WCH,EN1", "Weekly, then Endless")
	expectEq(rows[2].Icon, Sprites.Wave.Boss, "boss art")
	expectEq(#QuestLogic.rewardChips(rows[2]), 0, "no rewards, no chips")
	local text = {}
	for _, c in QuestLogic.rewardChips(rows[1]) do
		table.insert(text, `{c.Kind}:{c.Id or ""}:{c.Label or ""}:{c.Text}`)
	end
	expectEq(
		table.concat(text, " "),
		"Gem:::2k TraitCrystal:::10 RandomDie:Epic::1 Item:EssenceViolet:Violet:4 Item:TabletLegendary::1",
		"chips in order, a shard keeps its own name"
	)
	expectEq(ids(QuestLogic.readyFirst(rows)), "EN1,WCH", "the finished quest leads")
end)

test("claimableCount: only finished, unclaimed quests count", function()
	local function q(id, progress, claimed)
		return { Id = id, Name = id, Goal = 5, Progress = progress, Section = "Daily", Claimed = claimed }
	end
	local list = { q("a", 5), q("b", 9), q("c", 2), q("d", 5, true) }
	expectEq(QuestLogic.claimableCount(list), 2, "a and b are finished, c is not, d is already claimed")
	expectEq(QuestLogic.claimableCount(nil), 0, "nil")
	expectEq(QuestLogic.claimableCount("bad"), 0, "wrong type")
end)

test("questRows: nil and malformed meta", function()
	expectEq(#QuestLogic.questRows(nil), 0, "nil")
	expectEq(#QuestLogic.questRows("bad"), 0, "wrong type")
	local rows = QuestLogic.questRows({
		7,
		{},
		{ Id = "A", Name = "n" },
		{ Id = 1, Name = "n", Goal = 1, Progress = 0, Section = "Story" },
		{ Id = "B", Name = "n", Goal = 1, Progress = 0 }, -- no Section
		{ Id = "C", Name = "n", Goal = 1, Progress = 0, Section = "Bogus" },
	})
	expectEq(#rows, 0, "malformed skipped")
end)

test("filterQuests: modes and query", function()
	local rows = QuestLogic.questRows(REAL)
	expectEq(#QuestLogic.filterQuests(rows, "", "All"), 6, "all")
	expectEq(#QuestLogic.filterQuests(rows, nil, nil), 6, "nil mode is all")
	expectEq(#QuestLogic.filterQuests(rows, "", "Daily"), 1, "daily")
	expectEq(#QuestLogic.filterQuests(rows, "", "Weekly"), 2, "weekly")
	expectEq(#QuestLogic.filterQuests(rows, "", "Event"), 3, "event")
	expectEq(ids(QuestLogic.filterQuests(rows, "", "Claimable")), "W1,EV1", "claimable: complete unclaimed only")
	expectEq(ids(QuestLogic.filterQuests(rows, "  PEST ", "All")), "D1", "mixed case + trim, name")
	expectEq(ids(QuestLogic.filterQuests(rows, "10 runs", "All")), "WCH", "desc match")
	expectEq(ids(QuestLogic.filterQuests(rows, "%", "All")), "D1", "percent is literal")
	expectEq(#QuestLogic.filterQuests(rows, ".", "All"), 0, "dot is literal")
	expectEq(#QuestLogic.filterQuests(rows, "zzz", "All"), 0, "none")
	expectEq(#QuestLogic.filterQuests(rows, "weed", "Weekly"), 1, "query within mode")
end)

test("diceRows: one card per die, owned first, pips, claim ids, unowned locked", function()
	local event = game:GetService("ReplicatedStorage").Shared.FeatureLocks
	local cards = if require(event).IsLocked("EventUruk") then 77 else 92 -- the event's 15 wait for its opening
	local rows = QuestLogic.diceRows({
		{ Id = "C01", Kills = 250, Boss = 0, Pip = 3, Level = 1, Evo = 0, Claimed = 1 }, -- 1 claimed, 2 and 3 not done
		{ Id = "M04", Kills = 0, Boss = 9, Pip = 0, Level = 1, Evo = 0, Claimed = 0 },
		{ Id = "Z99", Kills = 5 },
		"junk",
	})
	expectEq(#rows, cards, "every die has a card")
	expectEq(rows[1].Id, "DIE_C01", "owned dice first, in roster order")
	expect(rows[2].Id == "DIE_M04" and not rows[2].Unowned, "second owned die")
	expect(rows[3].Unowned and rows[#rows].Unowned, "the rest are locked at the bottom")
	local c = rows[1]
	expect(c.Section == "Dice" and c.Goal == 3 and c.Progress == 1 and c.Claimed == false, "C01 summary")
	expectEq(#c.ClaimIds, 0, "the one finished quest is claimed")
	expect(c.Pips[1].Claimed and not c.Pips[2].Done, "pips")
	expect(
		string.find(c.Desc, "250", 1, true) == nil and string.find(c.Desc, "/", 1, true) ~= nil,
		"next open quest with its count"
	)
	expectEq(QuestLogic.claimState(c), "Progress", "nothing to claim")
	expect(c.Gems ~= nil and #QuestLogic.rewardChips(c) > 0, "an open die shows its next quest's reward")
	local open = QuestLogic.diceRows({ { Id = "C01", Kills = 250, Pip = 5, Level = 1, Evo = 0, Claimed = 0 } })[1]
	expectEq(table.concat(open.ClaimIds, ","), "DQ_C01_1,DQ_C01_2", "finished quests are claimable in order")
	expectEq(QuestLogic.claimState(open), "Claim", "claim state")
	expect(open.Gems ~= nil and open.Gold > 0, "waiting rewards add up")
	expectEq(
		QuestLogic.claimableCount({}, { { Id = "C01", Kills = 250, Pip = 5, Level = 1, Evo = 0, Claimed = 0 } }),
		1,
		"badge counts dice"
	)
	expectEq(#QuestLogic.diceRows(nil), cards, "no meta: all locked")
	expectEq(#QuestLogic.diceRows({ { Id = "S08" } }), math.max(cards, 78), "an owned event die has its card")
	local Balance = require(game:GetService("ServerScriptService").Server.Config.Balance)
	for _, list in Balance.EventDice do
		for _, die in list do
			expectEq(DiceQuestDefs.Unannounced(die), cards == 77, die)
		end
	end
	expectEq(QuestLogic.diceRows(nil)[1].ClaimIds[1], nil, "nothing to claim")
	local done = QuestLogic.diceRows({ { Id = "C01", Kills = 250, Pip = 5, Level = 9, Evo = 0, Claimed = 7 } })[1]
	expect(done.Claimed and done.Progress == 3 and done.Desc == "All quests complete", "fully claimed die")
	expectEq(#QuestLogic.rewardChips(done), 0, "nothing left to earn")
end)

test("Guidebook chapters: final per chapter, chapter in progress", function()
	local function step(id, chapter, claimed)
		return { Id = id, Name = id, Goal = 1, Progress = 1, Section = "Guide", Chapter = chapter, Claimed = claimed }
	end
	local function final(id, chapter, claimed)
		return {
			Id = id,
			Name = id,
			Goal = 1,
			Progress = 0,
			Section = "GuideFinal",
			Chapter = chapter,
			Claimed = claimed,
		}
	end
	local q = { step("G1", 1, true), step("G12", 2, false), final("GF", 1, false), final("GF2", 2, false) }
	expectEq(QuestLogic.guideChapter(q), 1, "an unclaimed chapter I reward keeps chapter I on screen")
	q[3].Claimed = true
	expectEq(QuestLogic.guideChapter(q), 2, "chapter I claimed: chapter II shows")
	expectEq(QuestLogic.guideFinal(q).Id, "GF2", "chapter II final")
	expectEq(QuestLogic.guideFinal(q, 1).Id, "GF", "chapter I final on request")
	q[1].Claimed = false
	expectEq(QuestLogic.guideChapter(q), 1, "an open chapter I step keeps chapter I")
	expectEq(QuestLogic.guideFinal(q).Id, "GF", "chapter I final")
	expectEq(QuestLogic.guideRows(q)[2].Locked, true, "chapter II waits for chapter I")
end)
