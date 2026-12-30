-- Daily Rewards logic on the server's shapes: card states per Streak / NextDay (also driven through the real
-- Claims.View over the 7-day week), claim state, the reward cells and texts.

local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Server = game:GetService("ServerScriptService").Server
local DailyLogic = require(Controllers.Daily.DailyLogic)
local Catalog = require(Server.Rules.Catalog)
local Claims = require(Server.Rules.Claims)
local ProfileSchema = require(Server.Rules.ProfileSchema)

local DAY = 86400
local D = 20000 -- a UTC day number
local N = D * DAY + 3600 -- 01:00 on day D

-- "CCTUU..." for days 1..7.
local function states(login)
	local s = ""
	for day = 1, 7 do
		s ..= string.sub(DailyLogic.cardState(day, login), 1, 1)
	end
	return s
end

test("cardState: days 1..Streak claimed, NextDay today, the rest upcoming", function()
	expectEq(states({ Streak = 0, NextDay = 1 }), "TUUUUUU", "first day open")
	expectEq(states({ Streak = 0 }), "UUUUUUU", "nothing claimable")
	expectEq(states({ Streak = 3, NextDay = 4 }), "CCCTUUU", "day 4 open")
	expectEq(states({ Streak = 3 }), "CCCUUUU", "day 3 claimed today")
	expectEq(states({ Streak = 6, NextDay = 7 }), "CCCCCCT", "day 7 open")
	expectEq(states({ Streak = 7 }), "CCCCCCC", "day 7 claimed today")
	expectEq(DailyLogic.cardState(7, { Streak = 99 }), "Claimed", "streak above range clamps")
	expectEq(states({ Streak = -4, NextDay = 1 }), "TUUUUUU", "negative streak clamps")
	expectEq(states(nil), "UUUUUUU", "no Meta yet")
end)

test("claimState", function()
	expectEq(DailyLogic.claimState(nil), "Soon", "no Meta: loading card")
	expectEq(DailyLogic.claimState({ NextDay = 3 }), "Ready", "a day is open")
	expectEq(DailyLogic.claimState({}), "Claimed", "claimed today")
end)

test("the whole calendar through the server's Claims.View, then Day 1 again; a missed day only waits", function()
	local p = ProfileSchema.Default()
	for i = 1, DailyLogic.DAYS do
		local now = N + (i - 1) * DAY
		local open = Claims.View(p, now).Login
		expectEq(open.NextDay, i, "open " .. i)
		expectEq(DailyLogic.cardState(i, open), "Today", "today's card " .. i)
		expectEq(DailyLogic.focusDay(open), i, "the menu opens on it " .. i)
		expect(Claims.Claim(p, "LOGIN", now), "claim " .. i)
		local done = Claims.View(p, now + 60).Login
		expectEq(DailyLogic.cardState(i, done), "Claimed", "claimed " .. i)
		expectEq(DailyLogic.focusDay(done), i + 1, "then on the next one " .. i)
		expectEq(DailyLogic.claimState(done), "Claimed", "button " .. i)
	end
	local week = Claims.View(p, N + 6 * DAY + 3600).Login
	expectEq(DailyLogic.times(week, N + 6 * DAY + 3600)[8], 19 * 3600, "all claimed: the time to the new week")
	expectEq(Claims.View(p, N + 7 * DAY).Login.NextDay, 1, "after Day 7 comes Day 1")
	expectEq(Claims.View(p, N + 40 * DAY).Login.NextDay, 1, "however late")
	p.Login = { Streak = 3, LastDay = D }
	expectEq(Claims.View(p, N + 9 * DAY).Login.NextDay, 4, "a missed week goes on with Day 4")
end)

test("every day of the Catalog calendar: a best reward, the others fit one row, every cell has a look", function()
	local days = Catalog.Build().Daily.Days
	expectEq(#days, DailyLogic.DAYS, "day count")
	for i, day in days do
		expectEq(day.Day, i, "order " .. i)
		local best, rest = DailyLogic.headline(day)
		expectEq(#rest, #day.Rewards - 1, "nothing dropped " .. i)
		expect(#rest <= (if i == 7 then 4 else 3), "the others fit the card " .. i)
		if i == 7 then
			expectEq(best.Id, "Mythic", "the week's big prize")
		end
		for _, line in day.Rewards do
			local chip = DailyLogic.chip(line)
			expect(chip ~= nil and chip.Text ~= "", "cell " .. i .. " " .. line.Kind)
			expect(not string.find(DailyLogic.lineText(line), "nil"), "words " .. DailyLogic.lineText(line))
		end
	end
	local function top(n: number): string
		return DailyLogic.lineText((DailyLogic.headline(days[n])))
	end
	expectEq(top(1), "1k Gems", "gems before gold")
	expectEq(top(2), "Legendary Die", "a die before the shards")
	expectEq(top(5), "Legendary Shard", "a shard before gems")
	expectEq(DailyLogic.lineText({ Kind = "Item", Id = "TabletRare", Amount = 5 }), "5 Rare Shards", "several shards")
	expectEq(DailyLogic.lineText({ Kind = "RandomDie", Id = "Mythic", Amount = 2 }), "2 Mythic Dice", "two dice")
	local best, rest = DailyLogic.headline({
		Rewards = { { Kind = "Cosmetic", Id = "X", Amount = 1 }, { Kind = "Die", Id = "C01", Amount = 1 } },
	})
	expect(best.Id == "C01" and #rest == 0, "unmapped kinds are not drawn")
end)

test("amountText", function()
	expectEq(DailyLogic.amountText({ Kind = "Gold", Amount = 750 }), "750", "750")
	expectEq(DailyLogic.amountText({ Kind = "Gold", Amount = 1000 }), "1k", "1000")
	expectEq(DailyLogic.amountText({ Kind = "Die", Amount = 1 }), "\u{00D7}1", "die")
	expectEq(DailyLogic.amountText({ Kind = "RollPotion", Amount = 1800 }), "30 min", "potion time")
end)

test("timerText", function()
	expectEq(DailyLogic.timerText(12 * 3600 + 34 * 60 + 59), "12h 34m", "12h34m59s")
	expectEq(DailyLogic.timerText(-30), "<1m", "negative")
	expectEq(DailyLogic.timerText(0), "<1m", "zero")
end)

test("tomorrowText: named only when the next day pays a Legendary die or better", function()
	local catalog = { Daily = Catalog.Build().Daily }
	local function line(login)
		return DailyLogic.tomorrowText(catalog, { Login = login })
	end
	expectEq(line({ Streak = 0, NextDay = 1 }), "Come back tomorrow for a FREE Legendary Die!", "day 1 open")
	expectEq(line({ Streak = 1 }), "Come back tomorrow for a FREE Legendary Die!", "day 1 claimed")
	expectEq(line({ Streak = 6 }), "Come back tomorrow for a FREE Mythic Die!", "day 6 claimed")
	expectEq(line({ Streak = 2 }), "Come back tomorrow for a FREE Legendary Die!", "day 3 pays one too")
	expectEq(line({ Streak = 4 }), nil, "day 5 pays no die")
	expectEq(DailyLogic.tomorrowText(nil, nil), nil, "nothing loaded yet")
end)

test("times: the next day at NextClaimAt, later ones 20 hours apart; counted from now while a day is open", function()
	local p = ProfileSchema.Default()
	Claims.Claim(p, "LOGIN", N)
	local t = DailyLogic.times(Claims.View(p, N + 3600).Login, N + 3600)
	expectEq(t[1], nil, "claimed")
	expectEq(t[2], 19 * 3600, "day 2")
	expectEq(t[3], 39 * 3600, "day 3")
	t = DailyLogic.times(Claims.View(p, N + 2 * DAY).Login, N + 2 * DAY)
	expectEq(t[2], nil, "open")
	expectEq(t[3], 20 * 3600, "20 hours after day 2 is taken")
end)
