-- @release XM04
-- Play tab logic: best text, start gating, world rows, milestone rows from Catalog + Meta, claim target, repeat payout.

local Play = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Play
local PlayLogic = require(Play.PlayLogic)
local Catalog = require(game:GetService("ServerScriptService").Server.Rules.Catalog)

local CATALOG = Catalog.Build()

local function meta(rows)
	return { Milestones = rows }
end

test("BEST WAVE denominator is 100 on every world card", function()
	local rows = PlayLogic.worlds({ BestWave = 35 })
	table.move(PlayLogic.worlds(nil), 1, #rows, #rows + 1, rows)
	expectEq(rows[1].Best, "35", "real best")
end)

test("bestText", function()
	expectEq(PlayLogic.bestText(nil), "--", "nil")
	expectEq(PlayLogic.bestText(0), "--", "0")
	expectEq(PlayLogic.bestText(7), "7", "7")
	expectEq(PlayLogic.bestText(7.9), "7", "7.9")
	expectEq(PlayLogic.bestText("x" :: any), "--", "x")
end)

test("startState", function()
	for phase, want in
		{
			Lobby = "Ready",
			Ended = "Ready",
			Loading = "Disabled",
			Failed = "Disabled",
			NotOwner = "Disabled",
			Playing = "Disabled",
		}
	do
		expectEq(PlayLogic.startState({ Phase = phase }, false), want, phase)
		expectEq(PlayLogic.startState({ Phase = phase }, true), "Busy", phase .. " busy")
	end
	expectEq(PlayLogic.startState(nil, false), "Disabled", "nil snap")
	expectEq(PlayLogic.startState(nil, true), "Busy", "nil busy")
end)

test("worlds: real first, the others locked", function()
	local list = PlayLogic.worlds({ BestWave = 4 })
	expectEq(#list, #PlayLogic.LOCKED_WORLDS + 1, "count")
	expectEq(list[1].Id, "RiftDungeon", "first")
	expectEq(list[1].Locked, false, "real unlocked")
	expectEq(list[1].Best, "4", "best")
	for i = 2, #list do
		expectEq(list[i].Locked, true, "locked " .. list[i].Id)
		expectEq(list[i].Best, "--", "locked best " .. list[i].Id)
	end
end)

test("rewardText: counters, Catalog names, dice, plurals, unknown ids", function()
	expectEq(PlayLogic.rewardText({ Kind = "Gold", Amount = 100 }, CATALOG), "100 GOLD", "gold")
	expectEq(PlayLogic.rewardText({ Kind = "Gems", Amount = 50 }, CATALOG), "50 GEMS", "gems")
	expectEq(PlayLogic.rewardText({ Kind = "Xp", Amount = 10 }, CATALOG), "10 XP", "xp")
	expectEq(PlayLogic.rewardText({ Kind = "Item", Id = "TabletRare", Amount = 1 }, CATALOG), "1 RARE SHARD", "item")
	expectEq(PlayLogic.rewardText({ Kind = "Item", Id = "TabletRare", Amount = 2 }, CATALOG), "2 RARE SHARDS", "plural")
	expectEq(PlayLogic.rewardText({ Kind = "Die", Id = "R05", Amount = 1 }, CATALOG), "1 MAICHIRU DIE", "die")
	expectEq(PlayLogic.rewardText({ Kind = "Die", Id = "R05", Amount = 1 }, CATALOG, "Icon"), "1 MAICHIRU", "die icon")
	local frag = { Kind = "Material", Id = "TabletCommon", Amount = 5 }
	expectEq(PlayLogic.rewardText(frag, CATALOG), "5 COMMON SHARDS", "material")
	expectEq(PlayLogic.rewardText(frag, CATALOG, "Short"), "5 SHARD", "short")
	frag.Amount = 1
	expectEq(PlayLogic.rewardText(frag, CATALOG, "Short"), "1 SHARD", "short one")
	expectEq(PlayLogic.rewardText({ Kind = "Item", Id = "Nope", Amount = 1 }, nil), "1 NOPE", "no catalog: the id")
end)

test("short: k / m / b suffixes, up to two decimals, never rounded up", function()
	local want = {
		[1] = "1",
		[950] = "950",
		[1000] = "1k",
		[1150] = "1.15k",
		[1250] = "1.25k",
		[1500] = "1.5k",
		[2000] = "2k",
		[999999] = "999.99k",
		[1000000] = "1m",
		[2500000] = "2.5m",
	}
	for n, text in want do
		expectEq(PlayLogic.short(n), text, tostring(n))
	end
end)

test("rankRoad: start row, a step every 100 DR, states from Meta, the current step is the last one reached", function()
	local roadMeta = { RankRewards = { { Id = "DR1000", Claimed = true }, { Id = "DR2000", Claimable = true } } }
	local rows = PlayLogic.rankRoad(CATALOG, roadMeta, 2600)
	local by = {}
	for _, r in rows do
		by[r.Id] = r
	end
	expectEq(#rows, #CATALOG.RankRewards + 1, "start + steps")
	expectEq(rows[2].DR, 100, "a step every 100 DR")
	expectEq(rows[1].State, "Start", "start")
	expectEq(by.DR1000.State, "Claimed", "DR1000")
	expectEq(by.DR2000.State, "Claimable", "DR2000")
	expectEq(by.DR3000.State, "Locked", "DR3000")
	expectEq(by.DR2600.Current, true, "2600 DR sits on the 2600 step")
	expectEq(by.DR2000.Current, false, "only one current step")
	expectEq(by.DR3000.RankUp, true, "Silver I opens a new rank")
	expectEq(by.DR3100.RankUp, false, "only the first step of a rank is NEW RANK")
	expectEq(by.DR2900.RankUp, false, "a late Bronze step is not")
	expectEq(by.DR3000.Milestone, true, "a tier boundary")
	expectEq(by.DR2300.Milestone, false, "a plain step")
	expectEq(by.DR3000.Art, "Silver1", "art key")
	expectEq(by.DR2000.Name, "BRONZE III", "name")
	expectEq(select(2, PlayLogic.rankAt(12000)), 3, "Gold stays at tier III")
	expectEq(#PlayLogic.rankRoad(nil, nil, 0), 1, "no catalog: just the start row")
end)

test("standing: the player's line under the DR leaderboard", function()
	expectEq(PlayLogic.standing(15, true), "YOU - TOP #15", "ranked")
	expectEq(PlayLogic.standing(nil, true), "YOU - OUTSIDE TOP 300", "played but beyond the exact ranks")
	expectEq(PlayLogic.standing(nil, false), "YOU - UNRANKED", "never played")
end)

test("infinite milestones are absent from the catalog", function()
	expectEq(#CATALOG.Milestones, 0)
	expectEq(#CATALOG.MilestonesFrost, 0)
	expectEq(#PlayLogic.milestones(CATALOG, meta({ { Id = "P10", Claimable = true } })), 0)
end)

test("milestones: nil or malformed Catalog / Meta never errors", function()
	expectEq(#PlayLogic.milestones(nil, nil), 0, "nothing yet")
	expectEq(#PlayLogic.milestones(nil, meta({ { Id = "P10", Claimable = true } })), 0, "Meta before Catalog")
	expectEq(#PlayLogic.milestones({}, {}), 0, "empty")
	local rows = PlayLogic.milestones(CATALOG, meta({ { Claimable = true }, "x", { Id = "P10", Claimable = true } }))
	expectEq(#rows, 0, "retired milestones stay hidden")
	local bad = {
		Milestones = {
			7,
			{ Id = "X" },
			{ Wave = 5 },
			{ Id = "P10", Wave = 10, Reachable = true, Rewards = { 1, { Kind = "Gold", Amount = 5 } } },
		},
		Repeat = { PerWave = { 2, { Kind = "Xp", Amount = 1 }, { Kind = "Gold", Amount = 3 } } },
	}
	local good = PlayLogic.milestones(bad, nil)
	expectEq(#good, 1, "malformed Catalog rows skipped")
	expectEq(#good[1].Chips, 1, "malformed rewards skipped")
	expectEq(good[1].Chips[1].Text, "5", "the good reward")
end)

test("claimTarget: only a claimable row with no claim in flight", function()
	local row = { Id = "P10", State = "Claimable" }
	expectEq(PlayLogic.claimTarget(row, {}), "P10", "claimable")
	expectEq(PlayLogic.claimTarget(row, { P10 = true }), nil, "in flight: a double tap sends once")
	for _, state in { "Claimed", "Locked", "Soon" } do
		expectEq(PlayLogic.claimTarget({ Id = "P10", State = state }, {}), nil, state)
	end
	expectEq(PlayLogic.claimTarget(nil, {}), nil, "nil row")
end)

test("repeatTiles: Drops add cycling shard and boss-die tiles with a tip, and the boss-wave tile", function()
	local cat = table.clone(CATALOG)
	cat.Repeat = table.clone(CATALOG.Repeat)
	cat.Repeat.Drops = {
		Tablets = {
			{ Item = "TabletCommon", From = 1, StartPct = 4, PerWavePct = 0.2, MaxPct = 30 },
			{ Item = "TabletRare", From = 5, StartPct = 1, PerWavePct = 0.1, MaxPct = 12 },
		},
		BossDice = { From = 1, StartPct = 0.01, PerWavePct = 0.01, MaxPct = 1, Dice = { "M04" } },
	}
	local tiles = PlayLogic.repeatTiles(cat)
	expectEq(#tiles, 5, "gold, gems, xp, shards, boss dice")
	expectEq(#tiles[4].Cycle, 2, "one entry per shard")
	expectEq(tiles[4].Cycle[1].Text, "4%", "shard tile shows the chance only")
	expectEq(tiles[5].Cycle[1].Kind, "Die", "boss die")
	expectEq(tiles[5].Cycle[1].Text, "0.01%", "boss die chance")
	local brow = tiles[5].Tip.Rows
	expectEq(brow[1].Text, "Gajou: 0.01% at wave 1, +0.01%/wave (1% CAP)", "the die by its name: any wave, then rising")
	expect(string.find(brow[#brow].Text, "Co-op", 1, true) ~= nil, "co-op per-player note")
	expect(string.find(brow[1].Text, "past wave", 1, true) == nil, "no stale gate text")
	expectEq(tiles[4].Tip.Rows[1].Id, "TabletCommon", "tip row per shard")
	expect(string.find(tiles[4].Tip.Rows[1].Text, "Wave 1+", 1, true) ~= nil, "tip row text")
	expect(string.find(tiles[4].Tip.Rows[1].Text, "30% CAP", 1, true) ~= nil, "tip row cap")
	expectEq(tiles[1].Tip.Title, "GOLD", "gold is first")
	expectEq(tiles[2].Label, "GEMS", "then gems")
	expectEq(tiles[3].Label, "XP", "then xp")
	cat.Repeat.Schedule = {
		Bands = { { Wave = 10, Brute = 20, Boss = 30, MaxWave = 35 }, { Wave = 0, Brute = 20, Boss = 60 } },
		GoldPerGem = 1.5,
		Tiers = { { From = 112, Mul = 2 } },
	}
	local sched = PlayLogic.repeatTiles(cat)
	local function pay(row: any): string
		local out = {}
		for _, seg in row.Pay do
			table.insert(out, seg.Icon .. seg.Text)
		end
		return table.concat(out, " ")
	end
	expect(string.find(sched[2].Tip.Rows[1].Text, "Waves 1-35", 1, true) ~= nil, "gems: first band")
	expectEq(pay(sched[2].Tip.Rows[1]), "WaveRegular10 WaveElite20 WaveBoss30", "gems: first band pays all three kinds")
	expectEq(pay(sched[2].Tip.Rows[2]), "WaveElite20 WaveBoss60", "gems: no regular entry past wave 36")
	expectEq(pay(sched[1].Tip.Rows[1]), "WaveRegular15 WaveElite30 WaveBoss45", "gold = gems x 1.5")
	expectEq(pay(sched[2].Tip.Rows[3]), "WaveElite40 WaveBoss120", "a line per tier, multiplied")
end)

test("repeatTiles: each world shows its own gold, gems and Trait Crystal chance", function()
	local want =
		{ [2] = { "20", "15", "0.5%", "60" }, [3] = { "25", "20", "0.75%", "75" }, [4] = { "30", "25", "0.75%", "90" } }
	for world, w in want do
		local by = {}
		for _, t in PlayLogic.repeatTiles(CATALOG, world) do
			by[t.Label] = t
		end
		expectEq(by.GOLD.Text, w[1], "gold, world " .. world)
		expectEq(by.GEMS.Text, w[2], "gems, world " .. world)
		expectEq(by.TRAIT.Text, w[3], "crystal chance, world " .. world)
		local pay = by.GOLD.Tip.Rows[1].Pay
		expectEq(pay[1].Text, w[1], "tip: plain wave gold, world " .. world)
		expectEq(pay[3].Text, w[4], "tip: boss wave gold, world " .. world)
	end
end)

test("repeatTiles: the kinds Catalog.Repeat pays per wave, and the boss line", function()
	local tiles, boss = PlayLogic.repeatTiles(CATALOG)
	expectEq(#tiles, 5, "gold, gems, xp, shards, boss dice")
	local bossTile = tiles[5]
	expectEq(bossTile.Cycle[1].Id, "S04", "the Secret Agrys is the boss die")
	expectEq(bossTile.Cycle[1].Rarity, "Secret", "tinted as a Secret")
	expect(string.find(bossTile.Tip.Rows[1].Text, "Agrys: 0.025% at wave 1", 1, true) ~= nil, "the odds name the die")
	expectEq(tiles[1].Label, "GOLD", "first")
	expectEq(tiles[1].Text, tostring(CATALOG.Repeat.PerWave[1].Amount), "amount")
	expectEq(boss ~= nil and string.sub(boss, 1, 11), "BOSS WAVE: ", "boss line")
	expectEq(#PlayLogic.repeatTiles(nil), 0, "no Catalog")
end)

test("world access uses server feature availability, not a saved unlock flag", function()
	local old = PlayLogic.worlds({ AllUnlocked = true })
	expectEq(old[2].Locked, true, "legacy profile flag cannot unlock Infinite Rooms")
	local admin = PlayLogic.worlds({ FeatureAccess = { World2 = true }, StagesCleared = { W1S6 = true } })
	expectEq(
		admin[2].Locked,
		false,
		"Infinite Rooms opens with every Rift Dungeon stage cleared and the server's go-ahead"
	)
	expectEq(
		PlayLogic.worlds({ FeatureAccess = { World2 = true } })[2].Locked,
		false,
		"server-approved admin access does not need a fabricated clear"
	)
	expectEq(
		PlayLogic.worlds({ FeatureAccess = { World2 = false }, StagesCleared = { W1S6 = true } })[2].Locked,
		true,
		"server denial still gates access"
	)
end)

local OPEN = { FeatureAccess = { Challenges = true, Raids = true, Ranger = true } } -- admins: the Challenges and Raids features are open

test(
	"challenges tab: five rows from Meta.Challenges, cells with chance badges, countdown, locked and done states",
	function()
		expectEq(PlayLogic.challenges(nil, 0), nil, "nothing before the first Meta")
		expectEq(PlayLogic.challenges({ Challenges = {} }, 0), nil, "a malformed payload")
		local Challenges = require(game:GetService("ServerScriptService").Server.Rules.Challenges)
		local ProfileSchema = require(game:GetService("ServerScriptService").Server.Rules.ProfileSchema)
		local profile = ProfileSchema.Default()
		for s = 1, 6 do
			profile.StagesCleared[`W1S{s}`] = true
			profile.StagesCleared[`W2S{s}`] = true
			profile.StagesCleared[`W3S{s}`] = true
			profile.StagesCleared[`W4S{s}`] = true
		end
		local now = 20000 * 86400 + 600
		local view = Challenges.View(profile, now)
		local data = PlayLogic.challenges({ Challenges = view }, now, OPEN)
		expectEq(#data.Rows, 5, "half-hourly, three dailies, weekly")
		expectEq(
			data.Rows[1].Kind .. data.Rows[2].Id .. data.Rows[4].Id .. data.Rows[5].Kind,
			"HalfDaily1Daily3Weekly",
			"row order and ids"
		)
		expectEq(
			data.Rows[1].Title .. "|" .. data.Rows[3].Title .. "|" .. data.Rows[5].Title,
			"HALF-HOURLY|DAILY 2|WEEKLY",
			"titles"
		)
		expect(not data.Locked and not data.Soon, "open for an admin who cleared the Story")
		for _, r in data.Rows do
			expectEq(r.State, "Ready", "ready")
			expect(
				string.match(r.HpText, "^x%d+ STORY HP$") ~= nil and string.match(r.PayText, "^STORY PAY x") ~= nil,
				"pills"
			)
			expect(r.Map ~= "" and r.Desc ~= "", "map and the one twist")
			local drops = 0
			for _, c in r.Chips do
				if c.Kind == "Item" then
					drops += 1
					expect(
						c.Badge ~= nil and c.Text ~= nil and c.Rarity ~= nil and c.Label ~= nil,
						"material cell: chance, amount, rarity, name"
					)
				end
			end
			expect(drops >= 1, "every challenge drops a material")
			expect(data.Clocks[r.Id] ~= nil, "a clock per row")
		end
		expect(
			PlayLogic.challenges({ Challenges = view }, now, { FeatureAccess = {} }).Soon,
			"COMING SOON without the feature"
		)
		expectEq(data.Clocks.Half, "20:00", "10 minutes into the half hour")
		expectEq(PlayLogic.countdown(now + 3661, now), "1:01:01", "hours")
		expectEq(PlayLogic.countdown(now - 5, now), "0:00", "past")
		Challenges.Claim(profile, view.Daily[1].Key, now, Random.new(1))
		local after = PlayLogic.challenges({ Challenges = Challenges.View(profile, now) }, now, OPEN)
		expectEq(after.Rows[2].State, "Done", "claimed row is done")
		expect(after.Key ~= data.Key, "the view key changes on a claim")
		expectEq(PlayLogic.challenges({ Challenges = view }, now + 30, OPEN).Key, data.Key, "but not with the clock")
		expect(
			PlayLogic.challenges({ Challenges = view }, now, { CanSolo = false, FeatureAccess = OPEN.FeatureAccess }).Locked,
			"no Solo run here: locked"
		)
		expect(data.CanCoop, "CO-OP is on")
		expect(
			not PlayLogic.challenges(
				{ Challenges = view },
				now,
				{ CanParty = false, FeatureAccess = OPEN.FeatureAccess }
			).CanCoop,
			"no party here: CO-OP is off"
		)
		local fresh = PlayLogic.challenges({ Challenges = Challenges.View(ProfileSchema.Default(), now) }, now, OPEN)
		expect(
			fresh.Rows[1].State == "Locked" and fresh.Rows[1].Note == `CLEAR {fresh.Rows[1].Map} STORY`,
			"Story not cleared: locked, naming the map to clear"
		)
		expect(fresh.Key ~= data.Key, "the view key follows the locks")
	end
)

test("chance / range text", function()
	expectEq(PlayLogic.chance(1), "100%", "sure")
	expectEq(PlayLogic.chance(0.1), "10%", "ten")
	expectEq(PlayLogic.chance(0.003), "0.3%", "tenths")
	expectEq(PlayLogic.chance(0.05), "5%", "whole")
	expectEq(PlayLogic.chance(0.025), "2.5%", "half")
	expectEq(PlayLogic.range(3, 4), "3-4", "range")
	expectEq(PlayLogic.range(2, 2), "2", "single")
end)

test("ranger page: levels of the picked world, relic cells, notes for locked levels, Soon, worlds", function()
	local Ranger = require(game:GetService("ServerScriptService").Server.Rules.Ranger)
	local ProfileSchema = require(game:GetService("ServerScriptService").Server.Rules.ProfileSchema)
	expectEq(PlayLogic.ranger(nil, OPEN), nil, "nothing before the first Meta")
	local profile = ProfileSchema.Default()
	local snap = { FeatureAccess = { Ranger = true } }
	local data = PlayLogic.ranger({ Ranger = Ranger.View(profile) }, snap)
	expectEq(#data.Levels, 3, "three levels")
	expectEq(data.World, 1, "world 1")
	expectEq(data.Levels[1].State .. data.Levels[1].Note, "LockedCLEAR ALL STORY STAGES", "level 1 needs the Story")
	expectEq(data.Levels[2].Note, "CLEAR LEVEL 1", "level 2 needs level 1")
	expect(not data.Soon, "open with the feature")
	expect(
		PlayLogic.ranger({ Ranger = Ranger.View(profile) }, { FeatureAccess = {} }).Soon,
		"COMING SOON without the feature"
	)
	for s = 1, 6 do
		profile.StagesCleared[`W1S{s}`] = true
	end
	profile.StagesCleared.W1R1 = true
	local open = PlayLogic.ranger({ Ranger = Ranger.View(profile) }, snap)
	expectEq(open.Levels[1].State, "Cleared", "cleared tick")
	expectEq(open.Levels[2].State, "Ready", "next level open")
	expectEq(open.Levels[3].State, "Locked", "level 3 still shut")
	expectEq(open.Levels[1].HpText, "x4 STORY HP", "hp pill")
	local relic
	local pay = {}
	for level = 1, 2 do
		pay[level] = {}
		for _, chip in open.Levels[level].Chips do
			pay[level][chip.Kind] = true
			relic = if level == 1 and chip.Kind == "Item" and not relic then chip else relic
		end
	end
	expect(pay[1].Gem and pay[1].Coin and pay[1].Xp and not pay[1].TraitCrystal, "a repeat clear shows the run's pay")
	expect(pay[2].Gem and pay[2].TraitCrystal, "a first clear also shows its Trait Crystals")
	expectEq(
		Ranger.Find(2, 1).HpMul,
		4 * require(game:GetService("ServerScriptService").Server.Config.Stages).HardHpMul(2),
		"HP is on top of the map's Story stage 6"
	)
	expect(
		relic.Kind == "Item" and relic.Badge ~= nil and relic.Label ~= nil and relic.Rarity == "Legendary",
		"relic cell with name and chance"
	)
	expectEq(open.Levels[3].Chips[1].Label, relic.Label, "level 3 drops the same relics")
	expect(open.Levels[3].Chips[1].Badge ~= relic.Badge, "at another chance")
	expect(open.Key ~= data.Key, "the key follows the clears")
	expectEq(#open.Worlds, 4, "every world is a card, as in Story")
	local shut = PlayLogic.ranger({ Ranger = Ranger.View(profile) }, snap, 3)
	expectEq(shut.World, 3, "a locked world can be previewed")
	expectEq(shut.Levels[1].State .. shut.Levels[1].Note, "LockedCOMING SOON", "a world the server has not opened")
	-- World 2 needs its own Story only, not World 1's Ranger; a level cleared before that opens nothing
	expect(not Ranger.Open({ W2R1 = true }, 2, 1), "World 2 waits for its Story")
	expect(not Ranger.Open({ W2R1 = true }, 2, 2), "and so does its level 2")
	for s = 1, 6 do
		profile.StagesCleared[`W2S{s}`] = true
	end
	expect(not profile.StagesCleared.W1R3 and Ranger.Open(profile.StagesCleared, 2, 1), "open with its Story alone")
	expect(not Ranger.Open(profile.StagesCleared, 2, 2), "level 2 still needs level 1")
	local stray = ProfileSchema.Default()
	stray.StagesCleared.W2R1 = true
	local two = { FeatureAccess = { Ranger = true, World2 = true } }
	expectEq(
		PlayLogic.ranger({ Ranger = Ranger.View(stray) }, two, 2).Levels[2].Note,
		"CLEAR ALL STORY STAGES",
		"level 1 is done, so the note names what is missing"
	)
end)

test("raids page: a card per raid from Meta.Raids, co-op from the snapshot, locked / ready states", function()
	local Raids = require(game:GetService("ServerScriptService").Server.Rules.Raids)
	local ProfileSchema = require(game:GetService("ServerScriptService").Server.Rules.ProfileSchema)
	local profile = ProfileSchema.Default()
	profile.Xp = 1000 -- level 5: Shibuya is open, The Culling is not
	local m = { Raids = Raids.View(profile) }
	expectEq(PlayLogic.raid(nil, OPEN), nil, "nothing before the first Meta")
	expectEq(PlayLogic.raid({ Raids = {} }, OPEN), nil, "a malformed payload")
	local data = PlayLogic.raid(m, OPEN)
	expectEq(data.State, "Ready", "ready")
	expectEq(#data.List, 2, "a card per raid")
	local event = PlayLogic.raid(m, OPEN, nil, "Odyssey")
	expect(#event.List == 2 and event.Soon, "Odyssey has its own two, COMING SOON until the event opens")
	local all = { FeatureAccess = table.clone(OPEN.FeatureAccess) }
	all.FeatureAccess.EventUruk = true
	event = PlayLogic.raid(m, all, nil, "Odyssey")
	expect(not event.Soon and event.List[1].Index == 7, "then open")
	expectEq(#PlayLogic.raid(m, all).List, 2, "and never on the raids page")
	expect(event.Deck.Tag == "LENT TO YOU" and #event.Deck.Chips == 5 and data.Deck == nil, "it shows the lent deck")
	local mine = PlayLogic.raid({
		Raids = m.Raids,
		Deck = { "C01", "S12", "M10", "C02", "C03" },
		Dice = { { Id = "S12", Level = 5 }, { Id = "M10", Level = 1 } },
	}, all, nil, "Odyssey")
	expect(
		mine.Deck.Chips[2].Text == "Lvl 5" and mine.Deck.Chips[3].Text == "Lvl 3",
		"event dice at their level, 3 at least"
	)
	expect(mine.Deck.Tag == "2 OF YOURS" and mine.Key ~= event.Key, "and the page notices")
	expectEq(#data.Levels, 3, "three stages")
	expect(data.Level == 1 and data.Levels[2].Locked, "opens on the first stage")
	profile.Challenges = { R_CrimsonSiege1 = true }
	local on = PlayLogic.raid({ Raids = Raids.View(profile) }, OPEN)
	expect(on.Level == 2 and on.List[1].Index == 2 and on.List[1].Cleared == 1, "then on the next stage to clear")
	expectEq(data.List[1].Name, "SHIBUYA", "the first card")
	expect(data.List[1].Need == nil and data.List[2].Need == "REACH LEVEL 10", "each card says what opens it")
	expectEq(PlayLogic.raid(m, OPEN, 4).Need, "REACH LEVEL 10", "a locked raid can be looked at")
	expect(PlayLogic.raid(m, { FeatureAccess = {} }).Soon, "COMING SOON without the feature")
	expect(#data.Chips >= 2 and data.Chips[1].Text ~= nil, "reward cells")
	local names = {}
	for _, chip in data.Chips do
		names[chip.Label or chip.Id or chip.Kind] = chip.Badge
	end
	expect(names.Dogan ~= nil and names["Puppet Core"] == nil, "a raid die cell says which die; no materials")
	local ids = {}
	for _, chip in PlayLogic.raid(m, OPEN, 3).Chips do
		table.insert(ids, chip.Id or chip.Kind)
	end
	expectEq(table.concat(ids, " "), "S06 M09 L12 L13 Gem RaidToken", "the rarest first, the sure pay last")
	expectEq(
		PlayLogic.raid(m, { CanSolo = false, FeatureAccess = OPEN.FeatureAccess }).State,
		"Locked",
		"no Solo run here: locked"
	)
	expectEq(PlayLogic.raid({ Raids = Raids.View(ProfileSchema.Default()) }, OPEN).State, "Locked", "below its level")
end)

test(
	"modes: six cards in groups, Soon from FeatureAccess, info lines from the snapshot, Key follows the content",
	function()
		local Raids = require(game:GetService("ServerScriptService").Server.Rules.Raids)
		local Challenges = require(game:GetService("ServerScriptService").Server.Rules.Challenges)
		local ProfileSchema = require(game:GetService("ServerScriptService").Server.Rules.ProfileSchema)
		local profile = ProfileSchema.Default()
		profile.StagesCleared.W1S1, profile.StagesCleared.W1S2 = true, true
		local now = 20003 * 86400 + 600
		local m = { Raids = Raids.View(profile), Challenges = Challenges.View(profile, now) }
		local rows = PlayLogic.modes(OPEN, m, now, 1, { Rank = "Silver", Tier = 2, DR = 1234, Wins = 5, Losses = 3 })
		local by = {}
		for _, r in rows do
			by[r.Id] = r
		end
		expectEq(#rows, 6, "six modes")
		expectEq(by.Odyssey.Page, 6, "odyssey page")
		expectEq(PlayLogic.modePage("Odyssey"), 6, "odyssey id")
		expect(by.Odyssey.Group == "EVENT" and by.Odyssey.Soon, "Odyssey shows as COMING SOON until its event")
		expectEq(by.Story.Page, 1, "story page")
		expectEq(by.Duel.Page, 2, "1v1 page")
		expectEq(by.Challenges.Page, 3, "challenges page")
		expectEq(by.Raids.Page, 4, "raids page")
		expectEq(by.Ranger.Page, 5, "ranger page")
		expectEq(PlayLogic.modePage("Ranger"), 5, "ranger id")
		expect(
			by.Story.Tall and by.Duel.Tall and by.Ranger.Tall and not by.Raids.Tall and not by.Challenges.Tall,
			"story, ranger and 1v1 are full-height cards"
		)
		expectEq(by.Story.Sub, "Progressive Gamemode", "story subtitle")
		expectEq(by.Duel.Group, "COMPETITIVE", "1v1 group")
		expectEq(by.Story.Group, "PROGRESSION", "story group")
		expectEq(by.Challenges.Group, "PROGRESSION", "challenges group")
		expectEq(by.Raids.Group, "PROGRESSION", "raids group")
		expectEq(by.Ranger.Group, "PROGRESSION", "ranger group")
		expect(not by.Challenges.Soon and not by.Raids.Soon and not by.Story.Soon, "open with the features on")
		expectEq(by.Duel.Rank, "Silver2", "emblem key")
		expectEq(by.Duel.Lines[1], "SILVER II: 1234 DR", "rank line")
		expectEq(by.Duel.Lines[2], "5 WINS  3 LOSSES", "record line")
		expectEq(by.Challenges.Lines[2], "0/5 DONE", "challenge progress")
		expectEq(by.Raids.Lines[1], "BOSS: HEX EMPEROR", "raid boss line")
		expect(by.Raids.Portrait ~= nil, "raid boss portrait")
		expectEq(by.Story.Lines[1], "WORLD 1, STAGE 1", "story stage line")
		expectEq(by.Story.Lines[2], "0/6 STAGES CLEARED", "story progress line")
		expectEq(by.Story.Frac, 0, "story progress fraction")
		local soon = PlayLogic.modes({ FeatureAccess = {} }, m, now, 1)
		local sb = {}
		for _, r in soon do
			sb[r.Id] = r
		end
		expect(
			sb.Challenges.Soon and sb.Raids.Soon and sb.Ranger.Soon and not sb.Story.Soon and not sb.Duel.Soon,
			"Soon only on challenges / raids / ranger"
		)
		local shut = PlayLogic.modes(OPEN, { Locked = { URaids = true } }, now, 1)
		expect(
			shut[3].Need == "REACH LEVEL 5" and shut[2].Need == nil and by.Raids.Need == nil,
			"a locked mode says why"
		)
		expectEq(#PlayLogic.modes(OPEN, nil, now, 1)[4].Lines, 2, "static lines only before the first Meta")
		expect(PlayLogic.modes(OPEN, m, now, 1)[6].Key ~= rows[6].Key, "key follows the rating")
		expectEq(
			PlayLogic.modes(OPEN, m, now + 30, 1, { Rank = "Silver", Tier = 2, DR = 1234, Wins = 5, Losses = 3 })[3].Key,
			rows[3].Key,
			"but not the clock"
		)
	end
)

test("modePage: ids and page numbers open their page, anything else the select page", function()
	expectEq(PlayLogic.modePage("Raids"), 4, "raids id")
	expectEq(PlayLogic.modePage("Story"), 1, "story id")
	expectEq(PlayLogic.modePage(2), 2, "page number")
	expectEq(PlayLogic.modePage(nil), nil, "nil")
	expectEq(PlayLogic.modePage(0), nil, "zero")
	expectEq(PlayLogic.modePage("Ranks"), nil, "unknown")
end)
