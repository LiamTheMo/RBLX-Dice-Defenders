-- Pays one agreed trade so that no failed save, crash or leaving player can double or lose a card. Two profiles are two DataStore keys and
-- cannot be written together, so the trade goes through a third one, the ledger:
--   1. both players' cards leave their Items and wait in profile.Trade; both profiles are saved like that
--   2. the ledger entry of this trade is written once: "Done" if both saves landed, else "Cancelled". The first answer stands for ever
--   3. each profile takes the other side's cards (Done) or its own back (Cancelled), whenever it is next in a server's hands
-- A crash or a leave between 1 and 3 leaves profile.Trade in the save, and Resolve finishes it on the next join from the same ledger entry.
-- Ledger entries are never deleted: a profile saved before step 3 may still come and ask.
--   env = { profile = (userId) -> profile?, save = (userId) -> boolean, changed = (userId) -> (), ledger = DataStoreGateway }
local Trade = require(script.Parent.Parent.Rules.Trade)

local TradeDeal = {}

-- The answer of trade `id`: what the ledger says already, else `want`. nil = the ledger could not be reached. Yields.
function TradeDeal.Decide(ledger, id: string, want: string): string?
	local ok, answer = ledger:Update(id, function(old)
		return old or want
	end)
	return if ok and (answer == "Done" or answer == "Cancelled") then answer else nil
end

local function settle(env, userId: number, id: string, answer: string)
	local profile = env.profile(userId)
	if profile and Trade.Settle(profile, id, answer == "Done") then
		env.changed(userId)
	end
end

-- Runs `session` as trade `id`. Returns "Done", "Cancelled", or nil when the ledger did not answer (both profiles keep their pending trade:
-- Resolve them later), or (false, code) when nothing was started. Yields.
function TradeDeal.Run(env, session, id: string): (any, string?)
	local profiles = {}
	for _, userId in session.Players do
		local profile = env.profile(userId)
		if profile == nil then
			return false, "NotLoaded"
		end
		profiles[userId] = profile
	end
	local held, code = Trade.Hold(session, profiles, id)
	if not held then
		return false, code
	end
	local saved, waiting = true, #session.Players
	for _, userId in session.Players do
		env.changed(userId)
		task.spawn(function()
			local ran, ok = pcall(env.save, userId)
			saved = saved and ran and ok == true
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait(0.05)
	end
	local answer = TradeDeal.Decide(env.ledger, id, if saved then "Done" else "Cancelled")
	if answer then
		for _, userId in session.Players do
			settle(env, userId, id, answer)
		end
	end
	return answer
end

-- Finishes a pending trade found in a loaded profile. True once nothing is pending. Yields.
function TradeDeal.Resolve(env, userId: number): boolean
	local profile = env.profile(userId)
	local held = profile and profile.Trade
	if held == nil then
		return true
	end
	local answer = TradeDeal.Decide(env.ledger, held.Id, "Cancelled")
	if answer then
		settle(env, userId, held.Id, answer)
	end
	return answer ~= nil
end

return TradeDeal
