-- The Trade menu's words and lists. Pure (tests/luau/tradelogic.spec.luau). Cards: Shared/TradeRules; the table is the server's (Rules/Trade.View).
local TradeRules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TradeRules"))

local TradeLogic = {}

local TEXT = {
	Locked = "Trading is not open yet",
	TradeUnavailable = "Trading is not available right now",
	TradeLevel = `You need level {TradeRules.MinLevel} to trade`,
	TradePolicy = "Trading is not available in your country",
	WrongPhase = "Finish your run first",
	NotInServer = "That player left",
	TradeCooldown = "Wait a moment before you ask again",
	TheirLevel = `That player is not level {TradeRules.MinLevel} yet`,
	TheyCannot = "That player can't trade right now",
	TheyAreBusy = "That player is busy",
	InvitesOff = "That player does not take requests",
	InviteExpired = "That request is over",
	TradePending = "Your last trade is still being saved",
	TradeOver = "That trade is over",
	TradeFull = `{TradeRules.Slots} cards at most`,
	NotOwned = "You don't have that card any more",
	TradeChanged = "The offer just changed. Look again!",
	TradeEmpty = "Put a card in first",
	-- how a table ends
	Done = "Trade complete!",
	Cancelled = "Trade cancelled",
	TheyLeft = "They left. Your cards are safe.",
	Failed = "The trade did not go through. Your cards are back.",
	Pending = "The trade is still being saved. Your cards are safe.",
}

-- A refusal or an ending in words; nil for one that needs none.
function TradeLogic.Text(code: string?): string?
	return if code == "Throttled" then nil else TEXT[code or ""] or "Something went wrong, try again"
end

local RANK = { Secret = 1, Exclusive = 2, Mythic = 3 }

-- The cards in the Bag that can be traded and are not on the table: { { Id, Card, No?, Left } }, the rarest first, then the lowest number. A
-- card with a number is a cell of its own, so its owner picks which one goes. Card = what the server is told. `numbers` = Meta.CardNo.
function TradeLogic.Cards(
	items: { any }?,
	mine: { string }?,
	rarityOf: (string) -> string?,
	numbers: { [string]: { number } }?
): { any }
	local used, placed = {}, {}
	for _, card in mine or {} do
		local id, n = TradeRules.Split(card)
		placed[card] = true
		if id and n == nil then
			used[id] = (used[id] or 0) + 1
		end
	end
	local out = {}
	for _, it in items or {} do
		local die = TradeRules.Parse(it.Id)
		if not TradeRules.CanTrade(it.Id) then
			continue
		end
		local own = numbers and numbers[it.Id] or {}
		local rank = RANK[rarityOf(die :: string) or ""] or 9
		for _, n in own do
			local card = `{it.Id}#{n}`
			if not placed[card] then
				table.insert(out, { Id = it.Id, Card = card, No = n, Left = 1, Rank = rank })
			end
		end
		local left = it.Quantity - #own - (used[it.Id] or 0)
		if left > 0 then
			table.insert(out, { Id = it.Id, Card = it.Id, Left = left, Rank = rank })
		end
	end
	table.sort(out, function(a, b)
		if a.Rank ~= b.Rank then
			return a.Rank < b.Rank
		end
		return if a.Id ~= b.Id then a.Id < b.Id else (a.No or math.huge) < (b.No or math.huge)
	end)
	return out
end

-- The line between the buttons, and its mood: "Go" | "Warn" | "Plain".
function TradeLogic.Status(view: any, left: number?): (string, string)
	if view.Closing then
		return "Saving the trade...", "Go"
	elseif left then
		return `Trading in {math.max(1, math.ceil(left))}`, "Go"
	elseif #view.Mine + #view.Theirs == 0 then
		return "Press a card below to offer it", "Plain"
	elseif #view.Theirs == 0 then
		return "You get nothing for this!", "Warn"
	elseif view.Ready then
		return `Waiting for {view.Name}`, "Plain"
	elseif view.TheirReady then
		return `{view.Name} is ready. Check the cards!`, "Plain"
	end
	return "Check both offers, then press READY", "Plain"
end

return TradeLogic
