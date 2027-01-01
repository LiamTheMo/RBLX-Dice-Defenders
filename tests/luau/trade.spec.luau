-- Card trading: what is a card, the table's rules, and paying a trade while saves, the ledger and players fail.

task = { -- everything runs at once: a save is finished when spawn returns
	spawn = function(fn, ...)
		fn(...)
	end,
	wait = function() end,
}

local Server = game:GetService("ServerScriptService").Server
local DataStoreGateway = require(Server.Infrastructure.DataStoreGateway)
local InMemoryDataStore = require(Server.Infrastructure.InMemoryDataStore)
local Inventory = require(Server.Config.Inventory)
local Pass = require(Server.Rules.Pass)
local PassConfig = require(Server.Config.Pass)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Trade = require(Server.Rules.Trade)
local TradeDeal = require(Server.Infrastructure.TradeDeal)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)

local A, B = 11, 22
local MYTHIC, SECRET = "ShinyM05", "ShinyS05"

test("every die has a Shiny card; only Mythic and above can be traded", function()
	for _, id in { "ShinyM05", "ShinyS05", "ShinyS12" } do
		expect(TradeRules.CanTrade(id), id)
	end
	for _, id in { "ShinyL01", "ShinyC01", "CardS12", "PotionRoll", "ShinyZ99", "" } do
		expect(not TradeRules.CanTrade(id) and not Trade.Shape("Add", id), id .. " never goes on a table")
	end
	for id, item in Inventory.Items do
		expectEq(TradeRules.Parse(id) ~= nil, item.Kind == "Card", id .. " parses as a card exactly when it is one")
	end
end)

test("the last pass level pays Tiamat as a die and her look as a card", function()
	local p = ProfileSchema.Default()
	p.Pass.Xp, p.Pass.Premium = #PassConfig.Levels * PassConfig.XpPerLevel, true
	expect(Pass.Claim(p, true), "claimed")
	expect(p.Dice.S12.Copies == 2 and p.Items.ShinyS12 == 1, "three copies, one card")
end)

test("TradeAction arguments", function()
	expect(
		Trade.Shape("Ask", 5)
			and Trade.Shape("Add", MYTHIC)
			and Trade.Shape("Ready", 1)
			and Trade.Shape("Cancel", false),
		"good"
	)
	expect(not Trade.Shape("Ask", 1.5) and not Trade.Shape("Ask", "5") and not Trade.Shape("Add", "PotionRoll"), "bad")
	expect(
		not Trade.Shape("Add", "ShinyZ99") and not Trade.Shape("Ready", 0 / 0) and not Trade.Shape("Cancel", nil),
		"bad too"
	)
	expect(not Trade.Shape("Steal", false) and not Trade.Shape(nil, false), "unknown")
end)

test("the table: owned cards only, four at most, READY only for what the player saw", function()
	local s, p = Trade.New(A, B), ProfileSchema.Default()
	expectEq(select(2, Trade.Ready(s, A, s.Rev, 0)), "TradeEmpty", "nothing on the table")
	expectEq(select(2, Trade.Add(s, A, MYTHIC, p)), "NotOwned", "not owned")
	p.Items[MYTHIC] = 1
	expect(Trade.Add(s, A, MYTHIC, p), "added")
	expectEq(select(2, Trade.Add(s, A, MYTHIC, p)), "NotOwned", "the same card twice")
	p.Items[MYTHIC] = 9
	for _ = 2, TradeRules.Slots do
		expect(Trade.Add(s, A, MYTHIC, p), "more")
	end
	expectEq(select(2, Trade.Add(s, A, MYTHIC, p)), "TradeFull", "full")
	local seen = s.Rev
	expect(Trade.Ready(s, A, seen, 10) and s.At == nil, "one is ready")
	expect(Trade.Ready(s, B, seen, 12) and s.At == 12 + TradeRules.Countdown, "both: the countdown runs")
	expect(Trade.Take(s, A, MYTHIC), "a card is taken off in the last second")
	expect(s.At == nil and next(s.Ready) == nil, "that stops it and nobody is ready")
	expectEq(select(2, Trade.Ready(s, B, seen, 13)), "TradeChanged", "READY for the old table")
	Trade.Ready(s, A, s.Rev, 14)
	Trade.Ready(s, B, s.Rev, 14)
	Trade.Wait(s, B)
	expect(s.At == nil and s.Ready[A], "one steps back")
end)

-- A world with two live profiles, their saves, and a ledger. fail[uid] = its save does not land.
local function world()
	local w: any = { live = {}, disk = {}, fail = {}, store = InMemoryDataStore.new() }
	for uid, card in { [A] = MYTHIC, [B] = SECRET } do
		local p = ProfileSchema.Default()
		p.Items[card] = 1
		p.CardNo[card] = { uid }
		w.live[uid], w.disk[uid] = p, ProfileSchema.DeepCopy(p)
	end
	w.env = {
		ledger = DataStoreGateway.new({ store = w.store, sleep = function() end }),
		profile = function(uid)
			return w.live[uid]
		end,
		save = function(uid)
			if w.onSave then
				w.onSave(uid)
			end
			if w.fail[uid] or w.live[uid] == nil then
				return false
			end
			w.disk[uid] = ProfileSchema.DeepCopy(w.live[uid])
			return true
		end,
		changed = function() end,
	}
	local s = Trade.New(A, B)
	Trade.Add(s, A, MYTHIC .. "#11", w.live[A])
	Trade.Add(s, B, SECRET, w.live[B]) -- put down before it was counted
	w.session = s
	-- The server is gone: both players join again from what was saved.
	function w.rejoin()
		for _, uid in { A, B } do
			w.live[uid] = ProfileSchema.Migrate(ProfileSchema.DeepCopy(w.disk[uid]))
			expect(TradeDeal.Resolve(w.env, uid), "resolved")
		end
	end
	-- Exactly one of each card exists, and both sides agree on whether the trade happened.
	function w.check(label, traded: boolean)
		local a, b = w.live[A], w.live[B]
		expect(a.Trade == nil and b.Trade == nil, label .. ": nothing pending")
		expectEq(a.Items[MYTHIC], if traded then nil else 1, label .. ": A's old card")
		expectEq(b.Items[MYTHIC], if traded then 1 else nil, label .. ": A's card at B")
		expectEq(b.Items[SECRET], if traded then nil else 1, label .. ": B's old card")
		expectEq(a.Items[SECRET], if traded then 1 else nil, label .. ": B's card at A")
		for card, number in { [MYTHIC] = A, [SECRET] = B } do
			local at, gone = if (card == MYTHIC) == traded then b else a, if (card == MYTHIC) == traded then a else b
			expectEq(at.CardNo[card] and at.CardNo[card][1], number, label .. ": the number went with " .. card)
			expectEq(gone.CardNo[card], nil, label .. ": and only once")
		end
	end
	return w
end

test("a trade swaps the cards, also when the server dies right after it", function()
	local w = world()
	expectEq(TradeDeal.Run(w.env, w.session, "t1"), "Done", "done")
	w.check("live", true)
	w.rejoin() -- the saves still hold the cards back: the ledger finishes them
	w.check("after a crash", true)
	w.rejoin()
	w.check("and once more", true)
end)

test("a failed save on either side cancels for both", function()
	for _, uid in { A, B } do
		local w = world()
		w.fail[uid] = true
		expectEq(TradeDeal.Run(w.env, w.session, "t2"), "Cancelled", "cancelled")
		w.check("live", false)
		w.rejoin()
		w.check("after a crash", false)
	end
end)

test("a crash between the saves and the ledger cancels for both", function()
	local w = world()
	w.env.ledger = {
		Update = function()
			return false, "down"
		end,
	}
	expectEq(TradeDeal.Run(w.env, w.session, "t3"), nil, "no answer")
	expect(w.live[A].Trade ~= nil and w.live[A].Items[MYTHIC] == nil, "the card waits, it cannot be used")
	expectEq(select(2, TradeDeal.Run(w.env, w.session, "t4")), "TradePending", "no second trade meanwhile")
	w.env.ledger = DataStoreGateway.new({ store = w.store, sleep = function() end })
	w.rejoin()
	w.check("after the crash", false)
end)

test("a player who leaves and joins elsewhere mid-trade settles it for both", function()
	local w = world()
	w.onSave = function(uid)
		if uid == B then -- A's save landed; A is on another server already and asks the ledger first
			local other = ProfileSchema.Migrate(ProfileSchema.DeepCopy(w.disk[A]))
			w.live[A] = nil
			local env = table.clone(w.env)
			env.profile = function()
				return other
			end
			expect(TradeDeal.Resolve(env, A), "resolved elsewhere")
			w.away = other
		end
	end
	-- saves run A first, then B
	expectEq(TradeDeal.Run(w.env, w.session, "t5"), "Cancelled", "the first answer stands")
	w.live[A] = w.away
	w.check("both", false)
end)

test("a card that is gone when the countdown ends stops the trade", function()
	local w = world()
	w.live[A].Items[MYTHIC] = nil
	local ok, code = TradeDeal.Run(w.env, w.session, "t6")
	expect(ok == false and code == "NotOwned", "refused")
	expect(w.live[B].Items[SECRET] == 1 and w.live[B].Trade == nil, "B keeps theirs")
end)

test("a numbered card: only the one you own, once", function()
	local s, p = Trade.New(A, B), ProfileSchema.Default()
	p.Items[MYTHIC], p.CardNo[MYTHIC] = 3, { 4, 9 }
	expect(Trade.Shape("Add", MYTHIC .. "#9") and not Trade.Shape("Add", MYTHIC .. "#09"), "one way to write it")
	expect(not Trade.Shape("Add", "ShinyC01#1") and not Trade.Shape("Add", MYTHIC .. "#"), "no Common, no empty number")
	expectEq(select(2, Trade.Add(s, A, MYTHIC .. "#5", p)), "NotOwned", "somebody else's")
	expect(Trade.Add(s, A, MYTHIC .. "#4", p), "mine")
	expectEq(select(2, Trade.Add(s, A, MYTHIC .. "#4", p)), "NotOwned", "twice")
	expect(Trade.Add(s, A, MYTHIC, p) and Trade.Add(s, A, MYTHIC, p), "and two without saying which")
	expectEq(select(2, Trade.Add(s, A, MYTHIC .. "#9", p)), "NotOwned", "all three are on the table")
	local q = ProfileSchema.Default()
	expect(Trade.Hold(s, { [A] = p, [B] = q }, "n1"), "held")
	expect(p.CardNo[MYTHIC] == nil and p.Items[MYTHIC] == nil, "nothing stays behind")
	expect(Trade.Settle(q, "n1", true), "settled")
	expect(q.Items[MYTHIC] == 3 and q.CardNo[MYTHIC][1] == 4 and q.CardNo[MYTHIC][2] == 9, "both numbers arrived")
end)

test("a stored pending trade is cleaned", function()
	expectEq(Trade.Clean("x"), nil, "junk")
	expectEq(Trade.Clean({ Id = "" }), nil, "no id")
	local t = Trade.Clean({ Id = "t", Out = { [MYTHIC] = 1, PotionRoll = 5, ShinyZ99 = 1 }, In = { [SECRET] = 99 } })
	expect(
		t.Out[MYTHIC] == 1 and t.Out.PotionRoll == nil and t.Out.ShinyZ99 == nil and t.In[SECRET] == nil,
		"only cards, 1 to 4"
	)
end)
