-- The numbers of the rare things: a Mythic, Exclusive or Secret die, and the Shiny card of one, gets the next number of its kind when it first
-- reaches a player ("#12" = the 12th). The highest number handed out is also how many exist. Pure, no yields: Services/NumberService runs it.
--   profile.Dice[id].No = n : stays with its owner for ever, dice cannot be traded; more copies and levels change nothing
--   profile.CardNo = { [card id] = { n, ... } } : lowest first, one per card. A traded card takes its number along (Rules/Trade)
-- A card or die without a number yet has simply not been counted: the service does it within seconds, or on the next join.
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)
local Validate = require(script.Parent.Validate)

local Numbers = {}

local DICE, CARDS = {}, {}
for id in Display.Dice do
	local card = TradeRules.Card(id)
	if TradeRules.CanTrade(card) then
		table.insert(DICE, id)
		table.insert(CARDS, card)
	end
end
table.sort(DICE)
table.sort(CARDS)

-- Puts `more` numbers of `card` into the profile, lowest first.
function Numbers.AddCards(profile, card: string, more: { number })
	if #more == 0 then
		return
	end
	local list = table.clone(profile.CardNo[card] or {})
	table.move(more, 1, #more, #list + 1, list)
	table.sort(list)
	profile.CardNo[card] = list
end

-- Takes one number away; false when the profile does not hold it.
function Numbers.TakeCard(profile, card: string, number: number): boolean
	local list = profile.CardNo[card]
	local at = list and table.find(list, number)
	if at == nil then
		return false
	end
	table.remove(list, at)
	if #list == 0 then
		profile.CardNo[card] = nil
	end
	return true
end

-- { [id] = how many numbers this profile still needs }, nil when none.
function Numbers.Missing(profile): { [string]: number }?
	local out = {}
	for _, id in DICE do
		if profile.Dice[id] and profile.Dice[id].No == nil then
			out[id] = 1
		end
	end
	for _, card in CARDS do
		local need = (profile.Items[card] or 0) - #(profile.CardNo[card] or {})
		if need > 0 then
			out[card] = need
		end
	end
	return if next(out) then out else nil
end

-- The counters after handing out `want`: the ledger's transform, so it may run more than once and changes nothing it is given.
function Numbers.Count(old: any, want: { [string]: number }): { [string]: number }
	local out = if type(old) == "table" then table.clone(old) else {}
	for id, n in want do
		out[id] = (if Validate.IsInt(out[id], 0, Validate.MAX_INT) then out[id] else 0) + n
	end
	return out
end

-- Gives `n` numbers of `id` from `first` on, as far as the profile still needs them (a card may have left meanwhile). True when it took one.
function Numbers.Give(profile, id: string, first: number, n: number): boolean
	local need = math.min(n, (Numbers.Missing(profile) or {})[id] or 0)
	if need < 1 then
		return false
	elseif profile.Dice[id] then
		profile.Dice[id].No = first
	else
		local more = {}
		for i = 0, need - 1 do
			table.insert(more, first + i)
		end
		Numbers.AddCards(profile, id, more)
	end
	return true
end

-- The stored card numbers: only known cards, whole numbers once each, never more than `items` holds of the card.
function Numbers.Clean(stored: any, items: { [string]: number }): { [string]: { number } }
	local out = {}
	for _, card in CARDS do
		local list = Numbers.CleanList(if type(stored) == "table" then stored[card] else nil, items[card] or 0)
		if #list > 0 then
			out[card] = list
		end
	end
	return out
end

function Numbers.CleanList(stored: any, most: number): { number }
	local list, seen = {}, {}
	for _, n in if type(stored) == "table" then stored else {} do
		if #list < most and Validate.IsInt(n, 1, Validate.MAX_INT) and not seen[n] then
			seen[n] = true
			table.insert(list, n)
		end
	end
	table.sort(list)
	return list
end

return Numbers
