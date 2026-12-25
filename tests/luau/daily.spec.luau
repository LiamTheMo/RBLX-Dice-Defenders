-- Daily Rewards logic on the server's shapes: card states per Streak / NextDay (also driven through the real
-- Claims.View over the 28-day calendar), claim state, the Catalog reward mapping and texts.

local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Server = game:GetService("ServerScriptService").Server
local DailyLogic = require(Controllers.Daily.DailyLogic)
local Sprites = require(Controllers.Sprites)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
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
	expectEq(DailyLogic.cardState(28, { Streak = 99 }), "Claimed", "streak above range clamps")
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
		expectEq(DailyLogic.focusDay(done), i, "stays on it " .. i)
		expectEq(DailyLogic.claimState(done), "Claimed", "button " .. i)
	end
	expectEq(Claims.View(p, N + 28 * DAY).Login.NextDay, 1, "after Day 28 comes Day 1")
	expectEq(Claims.View(p, N + 40 * DAY).Login.NextDay, 1, "however late")
	p.Login = { Streak = 3, LastDay = D }
	expectEq(Claims.View(p, N + 9 * DAY).Login.NextDay, 4, "a missed week goes on with Day 4")
end)

test("days: the Catalog calendar maps onto the view's reward kinds and fits the cards", function()
	local catalogDays = Catalog.Build().Daily.Days
	local days = DailyLogic.days(catalogDays)
	expectEq(#days, DailyLogic.DAYS, "day count")
	local viewKinds = {
		Coins = true,
		Gems = true,
		Potion = true,
		Die = true,
		RandomDie = true,
		Crystals = true,
		TraitCrystals = true,
		RollPotion = true,
		TabletPotion = true,
	}
	for i, day in days do
		expectEq(day.Day, i, "order " .. i)
		expectEq(#day.Rewards, #catalogDays[i].Rewards, "nothing dropped " .. i)
		expect(#day.Rewards <= 6, "fits the card's cells " .. i)
		if i % DailyLogic.WEEK == 0 then
			expectEq(DailyLogic.headline(day).Id, "Mythic", "milestone headline " .. i)
		end
		for _, r in day.Rewards do
			expect(viewKinds[r.Kind], "view kind " .. i .. " " .. tostring(r.Kind))
			expect(r.Amount > 0, "amount " .. i)
			if r.Kind == "Die" then
				-- art or the tinted Roll glyph, as the Bag DICE tab
				expect(Sprites.DieArt[r.Id] ~= nil or Display.Dice[r.Id] ~= nil, "die look " .. tostring(r.Id))
			end
		end
	end
	for kind, want in { Gold = "Coins", Gems = "Gems", Item = "Potion", Die = "Die" } do
		expectEq(DailyLogic.KIND[kind], want, "kind " .. kind)
	end
	local mixed = DailyLogic.days({
		{
			Day = 1,
			Rewards = { { Kind = "Cosmetic", Id = "X", Amount = 1 }, { Kind = "Die", Id = "C01", Amount = 1 } },
		},
	})
	expectEq(#mixed[1].Rewards, 1, "unmapped kinds are not drawn")
	expectEq(mixed[1].Rewards[1].Id, "C01", "die keeps its id")
end)

test("amountText", function()
	expectEq(DailyLogic.amountText({ Kind = "Coins", Amount = 750 }), "750", "750")
	expectEq(DailyLogic.amountText({ Kind = "Coins", Amount = 1000 }), "1k", "1000")
	expectEq(DailyLogic.amountText({ Kind = "Die", Amount = 1 }), "\u{00D7}1", "die")
	expectEq(DailyLogic.amountText({ Kind = "RollPotion", Amount = 1800 }), "30 min", "potion time")
end)

test("timerText", function()
	expectEq(DailyLogic.timerText(12 * 3600 + 34 * 60 + 59), "12h 34m", "12h34m59s")
	expectEq(DailyLogic.timerText(-30), "<1m", "negative")
	expectEq(DailyLogic.timerText(0), "<1m", "zero")
end)

test("noteText: streak day and tomorrow's rewards, wrapping after the last day", function()
	local days = DailyLogic.days({
		{ Day = 1, Rewards = { { Kind = "Gold", Amount = 1000 } } },
		{ Day = 2, Rewards = { { Kind = "Gold", Amount = 500 }, { Kind = "Gems", Amount = 20 } } },
		{ Day = 28, Rewards = { { Kind = "Gems", Amount = 100 } } },
	})
	expectEq(DailyLogic.noteText(days, nil), nil, "no Meta")
	expectEq(DailyLogic.noteText(days, { Streak = 1, NextDay = 2 }), "Day 2 of 28 today", "a day is open")
	local claimed = DailyLogic.noteText(days, { Streak = 1 }) :: string
	expect(string.find(claimed, "Day 1 of 28 claimed", 1, true) ~= nil, "streak day")
	expect(
		string.find(claimed, "Next: ", 1, true) ~= nil and string.find(claimed, "Gems", 1, true) ~= nil,
		"day 2 rewards"
	)
	expect(string.find(DailyLogic.noteText(days, { Streak = 28 }) :: string, "Gold", 1, true) ~= nil, "wraps to Day 1")
	local real = DailyLogic.noteText(DailyLogic.days(Catalog.Build().Daily.Days), { Streak = 5 }) :: string
	expect(string.find(real, "1 Mythic Shard", 1, true) ~= nil, "a shard is named: " .. real)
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
