-- Stage stars (Rules/Stars): the clear, every heart, the stage's goal; each paid once, a world's last star pays its prize; old clears start with one.
-- And the Daily set of a player whose modes are still locked (Rules/Quests setFor).

local Server = game:GetService("ServerScriptService").Server
local Balance = require(Server.Config.Balance)
local Stars = require(Server.Rules.Stars)
local Stages = require(Server.Config.Stages)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Quests = require(Server.Rules.Quests)
local Config = require(Server.Config.Quests)
local Dice = require(Server.Config.Dice)

local function owned(p, rarity: string): number
	local n = 0
	for id, entry in p.Dice do
		if Dice.Types[id].rarity == rarity then
			n += 1 + (entry.Copies or 0)
		end
	end
	return n
end

local function seat(o)
	o = o or {}
	return { deck = Dice.Deck, summons = o.summons or 0, merges = o.merges, taps = o.taps, peak = {} }
end
local FAIL = { deck = Dice.Deck, summons = 999, merges = 999, taps = 9, peak = {} } -- a seat that meets no goal but a rarity one

test("a clear, every heart and the stage's goal each give a star, once, over several runs", function()
	local p = ProfileSchema.Default()
	local gems, pay = p.Gems, Stages.Stars.Gems
	local got, bundle = Stars.Settle(p, 1, 1, 1, FAIL)
	expect(got.Got == 1 and got.New == 1 and got.World == 1 and bundle.Gems == pay[1], "only the clear")
	got, bundle = Stars.Settle(p, 1, 1, 2, seat({ summons = 15 }))
	expect(got.Got == 5 and got.Best == 5 and got.New == 1 and bundle.Gems == pay[3], "the goal without the hearts")
	got, bundle = Stars.Settle(p, 1, 1, 3, FAIL)
	expect(got.Got == 3 and got.Best == 7 and got.World == 3 and bundle.Gems == pay[2], "the hearts join it")
	got, bundle = Stars.Settle(p, 1, 1, 3, seat())
	expect(got.New == 0 and bundle == nil, "nothing left to pay")
	expectEq(p.Gems, gems + pay[1] + pay[2] + pay[3], "gems paid")
	expectEq(p.StageStars.W1S1, 7, "saved")
end)

test("each kind of goal ends exactly at its number", function()
	local function ok(world, stage, s): boolean
		return Stars.Goal(world, stage, s).Ok
	end
	expect(ok(1, 1, seat({ summons = 15 })) and not ok(1, 1, seat({ summons = 16 })), "summons")
	expect(ok(1, 2, seat({ merges = 10 })) and not ok(1, 2, seat({ merges = 11 })) and ok(1, 2, seat()), "merges")
	local s = seat()
	expect(not ok(1, 3, s) and Stars.Goal(1, 3, s).Have == 1, "nothing merged yet: 1-pip dice")
	s.peak = { C01 = 4, C02 = 5 }
	expect(ok(1, 3, s), "a 5-pip die")
	s.deck = { "C01", "R01" }
	expect(ok(1, 4, s), "Rare at most")
	s.deck = { "C01", "E01" }
	expect(not ok(1, 4, s), "an Epic die")
end)

test("every stage has a goal the player can read", function()
	for world = 1, 4 do
		for stage = 1, Stages.Count do
			local text = Stars.Text(Stages.Goals[world][stage])
			expect(Balance.Tap.On or Stages.Goals[world][stage].Kind ~= "Taps", "nobody hits a boss any more")
			expect(#text > 8 and #text <= 28, text)
			expect(stage == 1 or text ~= Stars.Text(Stages.Goals[world][stage - 1]), "differs from the stage before")
		end
	end
end)

test("a world's last star pays one Legendary die, once", function()
	local p = ProfileSchema.Default()
	local before = owned(p, Stages.Stars.Prize)
	local all = seat()
	all.peak = { C01 = 7 }
	for stage = 1, Stages.Count do
		local got, bundle = Stars.Settle(p, 2, stage, if stage == 3 then 2 else 3, all)
		expect(not got.Full and bundle.Dice == nil, "17 stars are not 18")
	end
	local got, bundle = Stars.Settle(p, 2, 3, 3, all)
	expect(got.Full and got.World == 18 and bundle.Dice ~= nil, "the 18th star")
	expectEq(owned(p, Stages.Stars.Prize), before + 1, "a Legendary die")
	expect(not Stars.Settle(p, 2, 3, 3, all).Full, "never again")
	expectEq(Stars.World(p, 1), 0, "each world counts its own")
end)

test("stars survive a save; a stage cleared before stars existed has one; junk is dropped", function()
	local p = ProfileSchema.Default()
	p.StagesCleared = { W1S1 = true, W1S2 = true, W1S3 = true, W1S4 = true }
	p.StageStars = { W1S1 = 5, W1S3 = 9, W1S4 = 6, W4S6 = 7, Nope = 2 }
	local back = ProfileSchema.Migrate(p)
	expectEq(back.StageStars.W1S1, 5, "kept")
	expectEq(back.StageStars.W1S2, 1, "an old clear")
	expectEq(back.StageStars.W1S3, 1, "an impossible mask")
	expectEq(back.StageStars.W1S4, 1, "stars without the clear")
	expect(back.StageStars.W4S6 == nil and back.StageStars.Nope == nil, "not cleared, not a stage")
end)

local function daily(p, now: number)
	local rows = {}
	for _, q in Quests.View(p, now).Quests do
		if q.Section == "Daily" then
			table.insert(rows, q)
		end
	end
	return rows
end

test("no Daily quest needs a mode the player has not opened", function()
	local p = ProfileSchema.Default()
	local early = 0
	for day = 20800, 20860 do
		local rows = daily(p, day * 86400)
		expectEq(#rows, 7, "six quests and the chest")
		for _, q in rows do
			local c = q.Counter or ""
			expect(
				string.sub(c, 1, 3) ~= "Inf" and c ~= "RangerClears" and c ~= "ChallengeClears",
				q.Id .. " is locked"
			)
			early += if Config.ById[q.Id].Early then 1 else 0
		end
	end
	expect(early > 61, "the stand-ins are used")
	for stage = 1, Stages.Count do
		p.StagesCleared[Stages.Flag(1, stage)] = true
	end
	for day = 20800, 20860 do
		for _, q in daily(p, day * 86400) do
			expect(not Config.ById[q.Id].Early, "a cleared world brings the real quests")
		end
	end
end)

test("a claimed stand-in keeps its slot for the day, and counts for the chest", function()
	local p = ProfileSchema.Default()
	local now = 20800 * 86400
	p.Daily = { Day = 20800, C = { StageWaves = 25 }, Claimed = {} }
	expect(Quests.Claim(p, "DE0", now), "25 stage waves")
	for stage = 1, Stages.Count do
		p.StagesCleared[Stages.Flag(1, stage)] = true
	end
	local found, chest = false, nil
	for _, q in daily(p, now) do
		found = found or (q.Id == "DE0" and q.Claimed)
		chest = if q.Chest then q.Progress else chest
	end
	expect(found, "still there")
	expectEq(chest, 1, "one of four")
	local ok, code = Quests.Claim(p, "DE0", now + 86400)
	expect(not ok and code == "NotActive", "tomorrow the Infinite quest is back")
end)
