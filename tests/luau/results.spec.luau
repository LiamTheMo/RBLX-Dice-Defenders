-- Result card view model: Summary (solo/coop), Victory, Defeat; hidden-when-missing; thousands separators.

local ResultsLogic =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Results.ResultsLogic)

local Coach = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Coach)

test("commas", function()
	expectEq(ResultsLogic.commas(1285), "1,285", "four digits")
	expectEq(ResultsLogic.commas(1234567), "1,234,567", "millions")
	expectEq(ResultsLogic.commas(100), "100", "no leading comma")
	expectEq(ResultsLogic.commas(123456), "123,456", "exact groups")
	expectEq(ResultsLogic.commas(nil), "0", "nil")
	expectEq(ResultsLogic.commas(-1500), "-1,500", "negative")
end)

test("not ended gives nil", function()
	expectEq(ResultsLogic.view({ Phase = "Playing" }), nil, "playing")
	expectEq(ResultsLogic.view(nil), nil, "nil")
end)

test("result audio follows the outcome even when the card is a summary or draw", function()
	for result, cue in { Cleared = "Victory", Lost = "Defeat", Aborted = "GameOver", Error = "GameOver" } do
		expectEq(ResultsLogic.view({ Phase = "Ended", Result = result }).Stinger, cue, result)
	end
	for result, cue in { Win = "Victory", Loss = "Defeat", Draw = "GameOver" } do
		expectEq(ResultsLogic.view({ Phase = "Ended", DuelResult = { Outcome = result } }).Stinger, cue, result)
	end
end)

test("summary: solo full data", function()
	local v = ResultsLogic.view({
		Phase = "Ended",
		Mode = "Solo",
		Result = "Lost",
		Wave = 12,
		DurationSec = 1458,
		Kills = 1285,
		RewardGold = 1450,
		RewardGems = 75,
		RewardXp = 600,
	}, { Level = 12, XpInto = 5070, XpNeed = 6000 })
	expectEq(v.Kind, "Summary", "kind")
	expectEq(v.ModeText, "SOLO", "pill")
	expectEq(v.RunTime, "24:18", "run time")
	expectEq(v.Kills, "1,285", "kills")
	expectEq(v.Tiles[1].Text, "1,450", "coins")
	expectEq(v.Tiles[2].Text, "75", "gems")
	expectEq(v.Tiles[3].Kind, "Xp", "xp last")
	expectEq(v.Level.Text, "5,070 / 6,000 XP", "xp text")
	expectEq(v.Headline, "RUN OVER", "Infinite always ends this way")
	expect(not v.Failed, "so it is not a failure")
	expectEq(v.Place, "Solo", "unknown map and mode are left out")
	expectEq(v.BonusLine, nil, "no friend, no bonus line")
	expectEq(v.Duel, nil, "no duel block")
end)

test("a friend's gem bonus is named under the summary, other bonuses and an empty run are not", function()
	local function line(source, gems)
		local snap =
			{ Phase = "Ended", Mode = "Coop", RewardGems = gems, GemBonus = { Total = 15, Sources = { source } } }
		return ResultsLogic.view(snap).BonusLine
	end
	local friend = { Name = "Playing with a friend", Pct = 15, Friend = true }
	expect(string.find(line(friend, 40), "+15%", 1, true) ~= nil, "friend")
	expectEq(line(friend, 0), nil, "no gems, no line")
	expectEq(line({ Name = "VIP", Pct = 10 }, 40), nil, "VIP")
end)

test("summary: hidden when missing; coop pill; aborted line", function()
	local v = ResultsLogic.view({ Phase = "Ended", Mode = "Coop", Result = "Aborted", Wave = 3 })
	expectEq(v.ModeText, "COOP", "coop")
	expectEq(v.RunTime, nil, "no run time")
	expectEq(v.Kills, nil, "no kills")
	expectEq(#v.Tiles, 0, "no tiles")
	expectEq(v.Level, nil, "no level")
	expectEq(v.Headline, "RUN ABORTED", "line")
	local zero = ResultsLogic.view({ Phase = "Ended" }, { Level = 1, XpInto = 0, XpNeed = 0 })
	expectEq(zero.Level, nil, "zero need hides bar")
end)

local function duel(outcome)
	return {
		Phase = "Ended",
		Mode = "Duel",
		InDuelServer = true,
		Kills = 40,
		DurationSec = 95,
		Opponent = { Name = "BlockMaster", DR = 1220, Rank = "Silver", IsBot = false },
		OpponentUserId = 77,
		DuelResult = {
			Outcome = outcome,
			DRDelta = if outcome == "Win" then 28 else -14,
			DRAfter = 1248,
			Gold = 850,
			RankBefore = "Bronze",
			RankAfter = if outcome == "Win" then "Silver" else "Bronze",
			StreakBonus = 4,
			Streak = 3,
		},
	}
end

test("duel victory", function()
	local v = ResultsLogic.view(duel("Win"), nil, { Name = "Me", UserId = 5 })
	expectEq(v.Kind, "Victory", "kind")
	expectEq(v.Self.Winner, true, "self winner")
	expectEq(v.Opponent.Winner, false, "opp not winner")
	expectEq(v.Opponent.Silhouette, false, "has avatar")
	expectEq(v.Opponent.DRText, "1,220 DR", "opp DR")
	expectEq(v.Tiles[1].Text, "850", "coins")
	expectEq(#v.Tiles, 1, "coins only when no gems or xp")
	expectEq(v.Duel.DeltaText, "+28 DR", "delta")
	expectEq(v.Duel.DeltaKind, "Gain", "gain")
	expectEq(v.Duel.DRText, "1,248 DR", "total")
	expectEq(v.Duel.InfoLine, "RANK UP: BRONZE > SILVER", "info")
	expectEq(v.RunTime, "1:35", "run time")
end)

test("duel defeat vs bot, NoDR, loss kind", function()
	local snap = duel("Loss")
	snap.OpponentUserId = nil
	snap.Opponent.IsBot = true
	snap.DuelResult.Why = "EarlyForfeit"
	snap.DuelResult.DRDelta = 0
	snap.DuelResult.StreakBonus = 0
	local v = ResultsLogic.view(snap)
	expectEq(v.Kind, "Defeat", "kind")
	expectEq(v.Self.Winner, false, "self loser")
	expectEq(v.Opponent.Winner, true, "opp winner")
	expectEq(v.Opponent.Silhouette, true, "bot silhouette")
	expectEq(v.Duel.DeltaKind, "Zero", "zero")
	expectEq(v.Duel.NoDR, true, "noDR")
	expectEq(v.Duel.InfoLine, "Quit too early: no DR was awarded", "info")
	local loss = ResultsLogic.view(duel("Loss"))
	expectEq(loss.Duel.DeltaKind, "Loss", "loss kind")
	expectEq(loss.Duel.DeltaText, "-14 DR", "loss text")
	expectEq(loss.Duel.InfoLine, "Streak bonus +4 DR", "bonus line")
end)

test("duel draw: nobody is the winner", function()
	local v = ResultsLogic.view(duel("Draw"))
	expectEq(v.Draw, true, "draw")
	expectEq(v.Self.Winner, false, "self")
	expectEq(v.Opponent.Winner, false, "opp")
	expectEq(ResultsLogic.view(duel("Win")).Draw, false, "win is no draw")
end)

test("delta text has thousands separators; loss makes the opponent the winner", function()
	local big = duel("Win")
	big.DuelResult.DRDelta = 9999
	expectEq(ResultsLogic.view(big).Duel.DeltaText, "+9,999 DR", "gain")
	big.DuelResult.DRDelta = -12345
	expectEq(ResultsLogic.view(big).Duel.DeltaText, "-12,345 DR", "loss")
	local loss = ResultsLogic.view(duel("Loss"))
	expectEq(loss.Opponent.Winner, true, "opp wins a loss")
	expectEq(loss.Draw, false, "no draw")
	local draw = ResultsLogic.view(duel("Draw"))
	expectEq(draw.Self.Winner or draw.Opponent.Winner, false, "draw: nobody")
end)

test("tiles: order, duel gems and xp, drops, zero hidden", function()
	local snap = duel("Win")
	snap.RewardXp, snap.RewardGems = 420, 35
	snap.Drops = { { Id = "L02", Name = "Ice Dice", Rarity = "Rare" }, "junk", { Rarity = "Epic" }, { Id = "L06" } }
	local t = ResultsLogic.view(snap).Tiles
	local kinds = {}
	for _, x in t do
		table.insert(kinds, x.Kind)
	end
	expectEq(table.concat(kinds, ","), "Coins,Gems,Xp,Drop,Drop", "order, bad drops skipped")
	expectEq(t[2].Text, "35", "gems")
	expectEq(t[3].Text, "420", "xp")
	expectEq(t[4].Name, "Ice Dice", "drop name")
	expectEq(t[4].Rarity, "Rare", "rarity")
	expectEq(t[4].ArtKey, "L02", "art key falls back to id")
	expectEq(t[5].Text, "Raikashi", "a known die id shows its display name")
	snap.RewardGems, snap.Drops = 0, {}
	expectEq(#ResultsLogic.view(snap).Tiles, 3, "a real zero gems shows, empty drops none")
	snap.RewardGems = nil
	expectEq(#ResultsLogic.view(snap).Tiles, 2, "absent gems hidden")
	snap.RewardGems = 0
	snap.Drops = nil
	expectEq(#ResultsLogic.view(snap).Tiles, 3, "nil drops")
end)

test("count data: totals", function()
	local d = ResultsLogic.view(duel("Win")).Duel
	expectEq(d.TotalTo, 1248, "to")
	expectEq(d.TotalFrom, 1220, "derived from = to - delta")
	local snap = duel("Win")
	snap.RatingBefore = 1200
	expectEq(ResultsLogic.view(snap).Duel.TotalFrom, 1200, "explicit wins")
	local low = duel("Loss")
	low.DuelResult.DRAfter = 5
	expectEq(ResultsLogic.view(low).Duel.TotalFrom, 19, "loss: from above to")
	low.DuelResult.DRDelta = 30
	expectEq(ResultsLogic.view(low).Duel.TotalFrom, 0, "floors at 0")
end)

test("count data: level bar", function()
	local meta = { Level = 12, XpInto = 5070, XpNeed = 6000 }
	local v = ResultsLogic.view({ Phase = "Ended", RewardXp = 600 }, meta).Level
	expectEq(v.To.Level, 12, "to level")
	expectEq(v.From.Level, 12, "same level")
	expectEq(v.From.Frac, 0.745, "derived from")
	expectEq(v.LevelUps, 0, "no level up")
	local up = ResultsLogic.view({ Phase = "Ended", RewardXp = 6000 }, meta).Level
	expectEq(up.From, nil, "gain past this level: no animation")
	expectEq(up.LevelUps, 0, "nil from means 0 ups")
	local explicit = { Phase = "Ended", RewardXp = 6000, LevelFrom = 11, XpFrom = 3000, XpNeedFrom = 5000 }
	local ex = ResultsLogic.view(explicit, meta).Level
	expectEq(ex.From.Level, 11, "explicit level")
	expectEq(ex.From.Frac, 0.6, "explicit frac")
	expectEq(ex.LevelUps, 1, "one level up")
	expectEq(ResultsLogic.view({ Phase = "Ended", RewardXp = 0 }, meta).Level.From.Frac, 0.845, "0 xp: from = to")
	expectEq(ResultsLogic.view({ Phase = "Ended" }, meta).Level.From, nil, "unknown xp: no animation")
end)

test("summary: zero kills, zero rewards, a 0-second run still show", function()
	local v = ResultsLogic.view({
		Phase = "Ended",
		Result = "Lost",
		Wave = 1,
		Kills = 0,
		DurationSec = 5,
		RewardGold = 0,
		RewardGems = 0,
		RewardXp = 0,
	})
	expectEq(v.Kills, "0", "zero kills")
	expectEq(v.RunTime, "0:05", "run time")
	expectEq(#v.Tiles, 3, "coins, gems, xp at 0")
	expectEq(v.Tiles[1].Text, "0", "zero coins")
	expectEq(ResultsLogic.view({ Phase = "Ended", Result = "Lost", Wave = 1, DurationSec = 0 }).RunTime, "0:00", "0 s")
end)

test("summary: aborted run keeps its stats and line", function()
	local v = ResultsLogic.view({
		Phase = "Ended",
		Mode = "Coop",
		Result = "Aborted",
		Wave = 4,
		Kills = 0,
		DurationSec = 61,
		RewardGold = 0,
		RewardGems = 0,
		RewardXp = 0,
	})
	expectEq(v.Headline, "RUN ABORTED", "line")
	expectEq(v.Kills, "0", "kills")
	expectEq(v.RunTime, "1:01", "time")
	expectEq(#v.Tiles, 3, "zero tiles shown")
end)

test("restore: Restore DR button decision", function()
	local offer = { Id = "DrRestore", Price = 49, ProductId = 3738134955, Available = true }
	local cat = { Shop = { Offers = { { Id = "Other", Price = 1 }, offer } } }
	local meta = { Rating = { LostDR = 25 } }
	local function duel(outcome)
		return { Phase = "Ended", DuelResult = { Outcome = outcome, DRAfter = 1000 } }
	end
	local r = ResultsLogic.restore(duel("Loss"), meta, cat)
	expectEq(r.Text, "RESTORE +25 DR", "text")
	expectEq(r.Price, 49, "price")
	expectEq(r.ProductId, 3738134955, "product")
	expectEq(ResultsLogic.view(duel("Loss"), meta, nil, cat).Restore.Text, "RESTORE +25 DR", "view carries it")
	expectEq(ResultsLogic.restore(duel("Win"), meta, cat), nil, "win")
	expectEq(ResultsLogic.restore(duel("Draw"), meta, cat), nil, "draw")
	expectEq(ResultsLogic.restore(duel("Loss"), { Rating = { LostDR = 0 } }, cat), nil, "already restored")
	expectEq(ResultsLogic.restore(duel("Loss"), {}, cat), nil, "no rating meta")
	expectEq(ResultsLogic.restore(duel("Loss"), nil, cat), nil, "no meta")
	expectEq(ResultsLogic.restore(duel("Loss"), meta, nil), nil, "no catalog")
	expectEq(ResultsLogic.restore(duel("Loss"), meta, { Shop = { Offers = {} } }), nil, "offer missing")
	expectEq(
		ResultsLogic.restore(duel("Loss"), meta, { Shop = { Offers = { { Id = "DrRestore", Price = 49 } } } }),
		nil,
		"no ProductId"
	)
	offer.Available = false
	expectEq(ResultsLogic.restore(duel("Loss"), meta, cat), nil, "unavailable")
	local solo = { Phase = "Ended", Mode = "Solo", Result = "Lost" }
	expectEq(ResultsLogic.restore(solo, meta, cat), nil, "solo")
	expectEq(ResultsLogic.restore({ Phase = "Ended", Mode = "Coop" }, meta, cat), nil, "coop")
	expectEq(ResultsLogic.view(solo, meta, nil, cat).Restore, nil, "summary view")
end)

test("double: Double Rewards button decision (Solo / Co-op only, needs Meta.DoubleRun and the product)", function()
	local cat = { Shop = { Offers = { { Id = "DoubleRewards", Price = 49, ProductId = 123, Available = true } } } }
	local solo = { Phase = "Ended", Mode = "Solo", Result = "Lost" }
	local d = ResultsLogic.double(solo, { DoubleRun = true }, cat)
	expect(d ~= nil and d.Text == "2x REWARDS" and d.Price == 49 and d.ProductId == 123, "solo")
	expect(ResultsLogic.double({ Phase = "Ended", Mode = "Coop" }, { DoubleRun = true }, cat) ~= nil, "coop")
	expectEq(ResultsLogic.view(solo, { DoubleRun = true }, nil, cat).Restore.Text, "2x REWARDS", "the view carries it")
	expectEq(ResultsLogic.double(solo, { DoubleRun = false }, cat), nil, "nothing to double")
	expectEq(ResultsLogic.double(solo, nil, cat), nil, "no meta")
	expectEq(ResultsLogic.double(solo, { DoubleRun = true }, nil), nil, "no catalog")
	expectEq(
		ResultsLogic.double({ Phase = "Ended", DuelResult = { Outcome = "Loss" } }, { DoubleRun = true }, cat),
		nil,
		"never in a 1v1"
	)
	expectEq(
		ResultsLogic.double(
			solo,
			{ DoubleRun = true },
			{ Shop = { Offers = { { Id = "DoubleRewards", Price = 49 } } } }
		),
		nil,
		"no ProductId"
	)
end)

test("rewards: tiles become the reward show's groups; a die drawn at the clear rolls first", function()
	local v = ResultsLogic.view({
		Phase = "Ended",
		Result = "Cleared",
		RewardGold = 1450,
		RewardGems = 0,
		RewardXp = 90,
		Drops = {
			{ Id = "E01", Count = 1, Roll = true },
			{ Id = "TabletRare", Name = "Rare Shard", Rarity = "Rare", Count = 2, Item = true },
			{ Id = "TraitCrystals", Count = 3, Cell = "TraitCrystal" },
		},
	})
	local groups, won = ResultsLogic.rewards(v.Tiles)
	local by = {}
	for _, g in groups do
		by[g.Kind] = g
	end
	expectEq(by.Coin.Amount, 1450, "gold as a number")
	expectEq(by.Gem, nil, "zero gems have no card")
	expectEq(by.Item.Id .. by.Item.Amount, "TabletRare2", "shards")
	expectEq(by.Crystal.Amount, 3, "crystals")
	expectEq(by.Die.Id, "E01", "the die flies too")
	expectEq(won, "E01", "the free die goes into the deck on NEXT STAGE")
	expectEq(#ResultsLogic.rewards(nil), 0, "no tiles")
	local raid = ResultsLogic.view({
		Phase = "Ended",
		Mode = "Solo",
		Result = "Cleared",
		Drops = { { Id = "S06", Count = 1 }, { Id = "L12", Count = 1 } },
	})
	local cards, drawn, drop = ResultsLogic.rewards(raid.Tiles)
	expectEq(#cards, 2, "a raid's dice are cards like every other reward")
	expectEq(drawn, nil, "and are not drawn at the clear")
	expectEq(drop, "S06", "its Secret has its own cutscene")
end)

test("tiles: raid drops go up in rarity after the counters", function()
	local v = ResultsLogic.view({
		Phase = "Ended",
		Mode = "Solo",
		Result = "Cleared",
		RewardGems = 75,
		Drops = {
			{ Id = "L12", Count = 1 },
			{ Id = "RaidTokens", Count = 10, Cell = "RaidToken" },
			{ Id = "RelicM09", Name = "Relic", Rarity = "Mythic", Count = 1, Item = true },
			{ Id = "S06", Count = 1 },
		},
	})
	local ids = {}
	for _, t in v.Tiles do
		table.insert(ids, t.ArtKey or t.Kind)
	end
	expectEq(table.concat(ids, " "), "Gems RaidTokens L12 RelicM09 S06", "rarest last")
end)

test("summary: a stage names its outcome, waves, mode and map", function()
	local snap = { Phase = "Ended", Mode = "Coop", Result = "Lost", Wave = 12, StageWaves = 30, World = 1 }
	snap.RunKind, snap.Stage = "Ranger", 3
	local v = ResultsLogic.view(snap)
	expectEq(v.Headline, "STAGE FAILED", "lost stage")
	expect(v.Failed, "a failure")
	expectEq(v.Friend, nil, "already with a friend")
	snap.Mode = "Solo"
	expect(ResultsLogic.view(snap).Friend ~= nil, "a lost Solo stage says a friend makes it easier")
	snap.Mode = "Coop"
	expectEq(v.Wave, "12/30", "waves")
	expectEq(v.Place, "Ranger  \u{2022}  Rift Dungeon  \u{2022}  Stage 3  \u{2022}  Co-op", "place")
	local odyssey = ResultsLogic.view({
		Phase = "Ended",
		Mode = "Solo",
		RunKind = "Raid",
		Map = 8,
		Fight = { Left = 1 },
		Result = "Lost",
	})
	expectEq(odyssey.Place, "Odyssey  \u{2022}  The Black Flood  \u{2022}  Solo", "an Odyssey is never called a raid")
	snap.Result = "Cleared"
	expectEq(ResultsLogic.view(snap).Headline, "STAGE CLEARED!", "cleared")
	expectEq(ResultsLogic.view({ Phase = "Ended", DuelResult = { Outcome = "Draw" } }).Title, "DRAW", "draw")
end)

test("next: only a won Solo Story stage with a stage after it offers NEXT STAGE", function()
	local function next(change)
		local snap = {
			Phase = "Ended",
			Mode = "Solo",
			Result = "Cleared",
			RunKind = "Story",
			World = 1,
			Stage = 1,
			StageWaves = 10,
		}
		for key, value in change do
			snap[key] = value
		end
		return ResultsLogic.view(snap).Next
	end
	local v = next({})
	expect(v ~= nil and v.World == 1 and v.Stage == 2, "stage 1 leads to stage 2")
	expectEq(next({ Result = "Lost" }), nil, "lost")
	expectEq(next({ Mode = "Coop" }), nil, "Co-op")
	expectEq(next({ RunKind = "Ranger" }), nil, "Ranger")
	expectEq(next({ Stage = 6 }), nil, "the last stage, World 2 not open")
	v = next({ Stage = 6, FeatureAccess = { World2 = true } })
	expect(v ~= nil and v.World == 2 and v.Stage == 1, "the last stage leads to the next world")
end)

test("a lost Solo Story stage gets the one step that helps most", function()
	local function coach(change, meta, levelUp)
		local snap = { Phase = "Ended", Mode = "Solo", Result = "Lost", RunKind = "Story", World = 1, Stage = 2 }
		snap.StageWaves, snap.Wave, snap.Merges = 15, 8, 20
		for key, value in change do
			snap[key] = value
		end
		local catalog = { Roll = { Pools = { { Id = "Standard", Prices = { { Count = 1, Gems = 100 } } } } } }
		for _, key in { "Odds", "Dice", "Featured", "Pity" } do
			catalog.Roll.Pools[1][key] = {}
		end
		local v = ResultsLogic.view(snap, meta, nil, catalog, levelUp)
		return v.Coach, v
	end
	local deck = { "C01", "C02", "C03", "C04", "E01" }
	local function meta(gems, extra)
		local dice = { { Id = "C01" }, { Id = "C02" }, { Id = "C03" }, { Id = "C04" }, { Id = "E01" } }
		for _, die in extra or {} do
			table.insert(dice, die)
		end
		return { Deck = deck, Dice = dice, Gems = gems }
	end
	local c = coach({}, meta(500, { { Id = "L01" }, { Id = "R01" } }), "C01")
	expect(c.Kind == "Equip" and c.World == 1 and c.Stage == 2, "a stronger die in the bag comes first")
	expectEq(table.concat(c.Deck, " "), "L01 R01 C03 C04 E01", "both stronger dice go in")
	expectEq(c.Text, "You own 2 stronger dice. Put them in!")
	c = coach({}, meta(500, { { Id = "L01" } }), "C01")
	expect(string.find(c.Text, "is stronger than a die you used") ~= nil, "one die")
	c = coach({ Merges = 3 }, meta(500), "C01")
	expect(c.Kind == "Merge" and string.find(c.Text, "3 times") ~= nil, "hardly merged")
	expectEq(coach({}, meta(500), "C01").Kind, "Level", "a die can level up")
	expectEq(coach({}, meta(500)).Kind, "Roll", "Gems for a roll")
	local none, v = coach({}, meta(50))
	expect(none == nil and v.Friend ~= nil, "nothing left to try alone: bring a friend")
	expectEq(coach({ Mode = "Coop" }, meta(500)), nil, "Co-op")
	expectEq(coach({ RunKind = "Ranger" }, meta(500)), nil, "Ranger")
	expectEq(coach({ Result = "Cleared" }, meta(500)), nil, "won")
	local lucky = meta(50, { { Id = "R01" } })
	lucky.Dice[1].Trait, lucky.Dice[2].Evo = "Any", 1
	expectEq(coach({}, lucky).Deck[3], "R01", "a die with a trait or an evolution keeps its place")
end)

test("a new die pushes out a plain Common, never one the player invested in", function()
	local deck = { "C01", "C02", "R01", "R02", "R03" }
	local dice =
		{ { Id = "C01", Level = 9 }, { Id = "C02", Level = 1 }, { Id = "R01" }, { Id = "R02" }, { Id = "R03" } }
	local out, best = Coach.gained(deck, dice, { "E01", "L01" })
	expect(out ~= nil and table.concat(out, " ") == "C01 L01 R01 R02 R03" and best == "L01", "the strongest, once")
	expectEq(Coach.gained(deck, dice, { "C03" }), nil, "a Common is no upgrade")
	dice[2].Trait = "Any"
	expectEq(Coach.gained(deck, dice, { "L01" }), nil, "nobody plain left")
	expectEq(Coach.gained(nil, nil, { "L01" }), nil, "no Meta yet")
end)

test("a cleared stage shows its stars and what is left", function()
	local rows = { { Stage = 1, Goal = "Merge 10 times or fewer" } }
	local catalog = { Stages = { Stars = { Max = 3, Prize = "Legendary" }, Worlds = { rows } } }
	local function stars(s)
		local snap =
			{ Phase = "Ended", Mode = "Solo", Result = "Cleared", RunKind = "Story", World = 1, Stage = 1, Stars = s }
		return ResultsLogic.view(snap, nil, nil, catalog).Stars
	end
	local v = stars({ Got = 5, Best = 5, New = 2, World = 2, Full = false })
	expect(v.Best == 5 and v.Line == "Next star: Keep all 3 hearts", "a heart lost")
	expectEq(stars({ Got = 3, Best = 3, World = 2 }).Line, "Next star: Merge 10 times or fewer", "the stage's goal")
	expectEq(
		stars({ Got = 1, Best = 7, World = 7 }).Line,
		"7 of 18 stars. All of them pay a Legendary Die!",
		"more to win"
	)
	expectEq(
		stars({ Got = 7, Best = 7, World = 18, Full = true }).Line,
		"All 18 stars: a free Legendary Die!",
		"the prize"
	)
	expectEq(stars({ Got = 7, Best = 7, World = 18 }).Line, "All 18 stars in this world!", "nothing left")
	expectEq(stars(nil), nil, "no stars: a lost stage, Infinite")
end)

test("the Daily can be claimed on the results window, unless it draws a die", function()
	local days = { { Day = 1, Rewards = { { Kind = "Gems", Amount = 1000 } } } }
	days[2] = { Day = 2, Rewards = { { Kind = "RandomDie", Id = "Legendary", Amount = 1 } } }
	local function daily(login)
		local catalog = { Daily = { Days = days } }
		return ResultsLogic.view({ Phase = "Ended", Result = "Cleared" }, { Login = login }, nil, catalog).Daily
	end
	expect(daily({ Streak = 0, NextDay = 1 }), "day 1 waits")
	expect(not daily({ Streak = 1, NextDay = 2 }), "day 2 draws a die: in the lobby, with its cutscene")
	expect(not daily({ Streak = 1 }), "claimed")
end)

test("deckWith: the won die takes the weakest slot, and never a stronger one", function()
	local deck = { "C01", "R01", "C02", "C03", "C04" }
	local out = Coach.deckWith(deck, "E01") :: { string }
	expectEq(table.concat(out, " "), "E01 R01 C02 C03 C04", "a Common makes room")
	expectEq(deck[1], "C01", "the deck itself is untouched")
	expectEq(Coach.deckWith({ "E01", "C01" }, "E01"), nil, "already equipped")
	expectEq(Coach.deckWith({ "L01", "E02" }, "E01"), nil, "nothing weaker")
	expectEq(Coach.deckWith(nil, "E01"), nil, "no deck yet")
end)
