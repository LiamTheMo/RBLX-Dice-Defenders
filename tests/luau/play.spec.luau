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
	for _, w in rows do
		expectEq(PlayLogic.bestWaveText(w.Best, "full"), `BEST WAVE {w.Best}`, "full " .. w.Id)
		expectEq(PlayLogic.bestWaveText(w.Best, "short"), `BEST {w.Best}`, "short " .. w.Id)
		expectEq(PlayLogic.bestWaveText(w.Best, "min"), `{w.Best}`, "min " .. w.Id)
	end
	expectEq(rows[1].Best, "35", "real best")
	expectEq(PlayLogic.bestWaveText("35", "full", "<b>35</b>"), "BEST WAVE <b>35</b>", "shown")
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
	expectEq(
		PlayLogic.rewardText({ Kind = "Item", Id = "TabletRare", Amount = 2 }, CATALOG),
		"2 RARE SHARDS",
		"plural"
	)
	expectEq(PlayLogic.rewardText({ Kind = "Die", Id = "R05", Amount = 1 }, CATALOG), "1 HAZE DIE", "die")
	expectEq(PlayLogic.rewardText({ Kind = "Die", Id = "R05", Amount = 1 }, CATALOG, "Icon"), "1 HAZE", "die icon")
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

test("milestones: one row per Catalog milestone, states from Meta", function()
	local m = meta({
		{ Id = "P10", Claimed = false, Claimable = true },
		{ Id = "P20", Claimed = false, Claimable = false },
	})
	local rows = PlayLogic.milestones(CATALOG, m, {})
	expectEq(#rows, #CATALOG.Milestones, "count")
	local want =
		{ "Claimable", "Locked", "Locked", "Locked", "Locked", "Locked", "Locked", "Locked", "Locked", "Locked" } -- endless: every milestone is reachable
	for i, row in rows do
		expectEq(row.Id, CATALOG.Milestones[i].Id, "order " .. i)
		expectEq(row.Wave, CATALOG.Milestones[i].Wave, "wave " .. i)
		expectEq(row.State, want[i], "state " .. row.Id)
		expectEq(#row.Chips, #CATALOG.Milestones[i].Rewards, "chips " .. row.Id)
		expectEq(row.Busy, false, "busy " .. row.Id)
	end
	local function chipText(row)
		local out = {}
		for i, c in row.Chips do
			out[i] = c.Kind .. (if c.Id then ":" .. c.Id else "") .. c.Text
		end
		return table.concat(out, "|")
	end
	local function gemsOf(milestone)
		for _, r in milestone.Rewards do
			if r.Kind == "Gems" then
				return r.Amount
			end
		end
		return 0
	end
	expectEq(
		chipText(rows[1]),
		"Gem" .. gemsOf(CATALOG.Milestones[1]) .. "|Item:TabletCommon5|Die:R011",
		"P10: gems, shards, the tutorial's die"
	)
	expectEq(chipText(rows[2]), "Coin500|Item:TabletRare1", "P20")
	expectEq(chipText(rows[5]), "Gem500|RandomDie:Legendary1", "P50: a random legendary die")
	expectEq(chipText(rows[8]), "RandomDie:Legendary3", "P80")

	expectEq(
		PlayLogic.milestones(CATALOG, meta({ { Id = "P10", Claimed = true, Claimable = false } }))[1].State,
		"Claimed",
		"claimed"
	)
	expectEq(PlayLogic.milestones(CATALOG, nil)[1].State, "Locked", "no Meta: reachable is Locked")
	local unreachable = table.clone(CATALOG)
	unreachable.Milestones = table.clone(CATALOG.Milestones)
	unreachable.Milestones[2] = table.clone(CATALOG.Milestones[2])
	unreachable.Milestones[2].Reachable = false
	expectEq(PlayLogic.milestones(unreachable, nil)[2].State, "Soon", "no Meta: an unreachable milestone is Soon")
	expectEq(PlayLogic.milestones(CATALOG, m, { P10 = true })[1].Busy, true, "busy")
end)

test("milestones: nil or malformed Catalog / Meta never errors", function()
	expectEq(#PlayLogic.milestones(nil, nil), 0, "nothing yet")
	expectEq(#PlayLogic.milestones(nil, meta({ { Id = "P10", Claimable = true } })), 0, "Meta before Catalog")
	expectEq(#PlayLogic.milestones({}, {}), 0, "empty")
	local rows = PlayLogic.milestones(CATALOG, meta({ { Claimable = true }, "x", { Id = "P10", Claimable = true } }))
	expectEq(rows[1].State, "Claimable", "bad Meta rows skipped")
	expectEq(#PlayLogic.repeatLines(nil), 0, "no payout before Catalog")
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
	expectEq(#PlayLogic.repeatLines(bad), 2, "malformed payout parts skipped")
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

test("repeatLines: the real per-run payout, no drop odds", function()
	local lines = PlayLogic.repeatLines(CATALOG)
	local text = {}
	for i, line in lines do
		text[i] = table.concat(line, " ")
	end
	local Balance = require(game:GetService("ServerScriptService").Server.Config.Balance)
	local bossGems = Balance.WaveGems[1].boss
	local bossGold = bossGems * Balance.GoldPerGem
	expectEq(
		table.concat(text, "|"),
		`PER WAVE:|15 GOLD 10 GEMS 10 XP|BOSS WAVE: {bossGold} GOLD {bossGems} GEMS`,
		"payout from Balance.Reward and WaveGems"
	)
	for _, t in text do
		expectEq(t:find("%", 1, true), nil, "no odds in " .. t)
	end
end)

test("tiles: the item drop is real, the rest are Soon placeholders", function()
	expectEq(PlayLogic.TILES[1].Label, "ITEMS", "first")
	expectEq(PlayLogic.TILES[1].Soon, nil, "item drop")
	for i = 2, #PlayLogic.TILES do
		expectEq(PlayLogic.TILES[i].Soon, true, PlayLogic.TILES[i].Label)
	end
end)

test("worldClear", function()
	expectEq(PlayLogic.worldClear({ TrialCleared = true }), true, "true")
	expectEq(PlayLogic.worldClear({}), false, "unset")
	expectEq(PlayLogic.worldClear(nil), false, "nil")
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
	expectEq(brow[1].Text, "Boss: 0.01% at wave 1, +0.01%/wave (1% CAP)", "boss row: any wave, then rising")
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

test("repeatTiles: the kinds Catalog.Repeat pays per wave, and the boss line", function()
	local tiles, boss = PlayLogic.repeatTiles(CATALOG)
	expectEq(#tiles, 5, "gold, gems, xp, shards, boss dice")
	local bossTile = tiles[5]
	expectEq(bossTile.Cycle[1].Id, "S04", "the Secret Sanguine is the boss die")
	expectEq(bossTile.Cycle[1].Rarity, "Secret", "tinted as a Secret")
	expect(
		string.find(bossTile.Tip.Rows[1].Text, "Crimson Knight", 1, true) ~= nil,
		"the odds name the boss that drops it"
	)
	expectEq(tiles[1].Label, "GOLD", "first")
	expectEq(tiles[1].Text, tostring(CATALOG.Repeat.PerWave[1].Amount), "amount")
	expectEq(boss ~= nil and string.sub(boss, 1, 11), "BOSS WAVE: ", "boss line")
	expectEq(#PlayLogic.repeatTiles(nil), 0, "no Catalog")
end)


test("world access uses server feature availability, not a saved unlock flag", function()
	local old = PlayLogic.worlds({ AllUnlocked = true })
	expectEq(old[2].Locked, true, "legacy profile flag cannot unlock Moonlit Mountain")
	local admin = PlayLogic.worlds({ FeatureAccess = { World2 = true }, StagesCleared = { W1S6 = true } })
	expectEq(admin[2].Locked, false, "Moonlit Mountain opens with every Rift Dungeon stage cleared and the server's go-ahead")
	expectEq(PlayLogic.worlds({ FeatureAccess = { World2 = true } })[2].Locked, false, "server-approved admin access does not need a fabricated clear")
	expectEq(PlayLogic.worlds({ FeatureAccess = { World2 = false }, StagesCleared = { W1S6 = true } })[2].Locked, true, "server denial still gates access")
end)
