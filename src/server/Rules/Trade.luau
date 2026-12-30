-- One trade between two players (Shared/TradeRules). Pure, no yields: Services/TradeService runs it, Infrastructure/TradeDeal pays it.
--   session = { Players = { a, b } (user ids), Cards = { [user id] = { card id, ... } }, Ready = { [user id] = true }, Rev, At? }
-- Rev goes up with every change and READY names the Rev the player saw, so nobody agrees to a table that changed under their finger.
--   profile.Trade = { Id, Out, In } : a trade being paid. Its cards have left the Items and wait here until the ledger says Done or Cancelled.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Inventory = require(script.Parent.Parent.Config.Inventory)
local Rewards = require(script.Parent.Rewards)
local TradeRules = require(ReplicatedStorage.Shared.TradeRules)
local Validate = require(script.Parent.Validate)

local Trade = {}

local ARG = { -- what each action carries
	Ask = "user",
	Accept = "user",
	Decline = "user",
	Add = "card",
	Take = "card",
	Ready = "rev",
	Wait = "none", -- READY off again
	Cancel = "none",
}

-- RemoteGuard validator for (action, arg).
function Trade.Shape(action: any, arg: any): boolean
	local kind = if type(action) == "string" then ARG[action] else nil
	if kind == "user" then
		return Validate.IsInt(arg, 1, 2 ^ 53)
	elseif kind == "card" then
		return type(arg) == "string" and #arg <= 16 and TradeRules.CanTrade(arg) and Inventory.Items[arg] ~= nil
	elseif kind == "rev" then
		return Validate.IsInt(arg, 1, Validate.MAX_INT)
	end
	return kind == "none" and arg == false
end

function Trade.New(a: number, b: number)
	return { Players = { a, b }, Cards = { [a] = {}, [b] = {} }, Ready = {}, Rev = 1, At = nil :: number? }
end

function Trade.Other(session, userId: number): number
	return session.Players[if session.Players[1] == userId then 2 else 1]
end

local function changed(session)
	session.Rev += 1
	session.Ready, session.At = {}, nil
end

local function counts(cards: { string }): { [string]: number }
	local out = {}
	for _, id in cards do
		out[id] = (out[id] or 0) + 1
	end
	return out
end

-- Codes: TradeFull, NotOwned.
function Trade.Add(session, userId: number, id: string, profile): (boolean, string?)
	local cards = session.Cards[userId]
	if #cards >= TradeRules.Slots then
		return false, "TradeFull"
	elseif (profile.Items[id] or 0) <= (counts(cards)[id] or 0) then
		return false, "NotOwned"
	end
	table.insert(cards, id)
	changed(session)
	return true
end

function Trade.Take(session, userId: number, id: string): (boolean, string?)
	local at = table.find(session.Cards[userId], id)
	if at == nil then
		return false, "NotOwned"
	end
	table.remove(session.Cards[userId], at)
	changed(session)
	return true
end

-- Codes: TradeChanged (the table is not the one this player saw), TradeEmpty.
function Trade.Ready(session, userId: number, rev: number, now: number): (boolean, string?)
	local other = Trade.Other(session, userId)
	if rev ~= session.Rev then
		return false, "TradeChanged"
	elseif #session.Cards[userId] + #session.Cards[other] == 0 then
		return false, "TradeEmpty"
	end
	session.Ready[userId] = true
	if session.Ready[other] and session.At == nil then
		session.At = now + TradeRules.Countdown
	end
	return true
end

function Trade.Wait(session, userId: number)
	session.Ready[userId], session.At = nil, nil
end

local function costs(items: { [string]: number }): { [string]: number }
	local out = {}
	for id, n in items do
		out[id] = -n
	end
	return out
end

-- Takes both sides' cards out of the Items and into profile.Trade under `id`: both or neither. Codes: TradePending (an older one is still
-- being paid), NotOwned.
function Trade.Hold(session, profiles: { [number]: any }, id: string): (boolean, string?)
	for _, userId in session.Players do
		local profile = profiles[userId]
		if profile.Trade ~= nil then
			return false, "TradePending"
		end
		for card, n in counts(session.Cards[userId]) do
			if (profile.Items[card] or 0) < n then
				return false, "NotOwned"
			end
		end
	end
	for _, userId in session.Players do
		local profile, out = profiles[userId], counts(session.Cards[userId])
		assert(Rewards.Apply(profile, { Items = costs(out) })) -- checked above
		profile.Trade = { Id = id, Out = out, In = counts(session.Cards[Trade.Other(session, userId)]) }
	end
	return true
end

-- Ends the pending trade `id` of one profile: the other side's cards when `done`, else its own back. False when it is not pending (any more).
function Trade.Settle(profile, id: string, done: boolean): boolean
	local held = profile.Trade
	if held == nil or held.Id ~= id then
		return false
	end
	local ok = Rewards.Apply(profile, { Items = if done then held.In else held.Out })
	if ok then
		profile.Trade = nil
	end
	return ok
end

-- The stored pending trade, nil when there is none.
function Trade.Clean(stored: any): any
	if type(stored) ~= "table" or type(stored.Id) ~= "string" or stored.Id == "" or #stored.Id > 50 then
		return nil
	end
	local out = { Id = stored.Id, Out = {}, In = {} }
	for _, side in { "Out", "In" } do
		for id, n in if type(stored[side]) == "table" then stored[side] else {} do
			if TradeRules.Parse(id) and Inventory.Items[id] and Validate.IsInt(n, 1, TradeRules.Slots) then
				out[side][id] = n
			end
		end
	end
	return out
end

-- What one of the two sees.
function Trade.View(session, userId: number, now: number)
	local other = Trade.Other(session, userId)
	return {
		Rev = session.Rev,
		Mine = session.Cards[userId],
		Theirs = session.Cards[other],
		Ready = session.Ready[userId] == true,
		TheirReady = session.Ready[other] == true,
		Left = if session.At then math.max(0, session.At - now) else nil,
		Closing = session.Closing == true,
	}
end

return Trade
