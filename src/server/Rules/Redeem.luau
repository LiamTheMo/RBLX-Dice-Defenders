-- Redeem codes: Normalize, Claim and a per-player guessing limiter. Pure: callers
-- pass `now` (os.time() seconds). A code pays one Rewards.Apply bundle.
local Balance = require(script.Parent.Parent.Config.Balance)
local Codes = require(script.Parent.Parent.Config.Codes)
local Rewards = require(script.Parent.Rewards)

local Redeem = {}

local LIMITS = Balance.Redeem

-- The only codes Attempt returns; anything else (Overflow) reads as Invalid, so a
-- reply never reveals more about a code than these do.
local PUBLIC = table.freeze({ Invalid = true, Expired = true, AlreadyRedeemed = true, RateLimited = true })

-- Trimmed and upper-cased, so codes compare case-insensitively; nil for a non-string.
function Redeem.Normalize(text: any): string?
	if type(text) ~= "string" then
		return nil
	end
	local trimmed = text:gsub("^%s+", ""):gsub("%s+$", "")
	return string.upper(trimmed)
end

local function bundle(entry: any)
	return {
		Gold = entry.Gold,
		Gems = entry.Gems,
		TraitCrystals = entry.TraitCrystals,
		RaidTokens = entry.RaidTokens,
		Items = entry.Items,
	}
end

-- Redeems `text` once per player. Codes: Invalid (unknown or not started yet),
-- Expired, AlreadyRedeemed, or a Rewards.Apply code (Overflow); a rejection changes
-- nothing. The bundle {Gold, Gems?, TraitCrystals?, RaidTokens?, Items?}, then the flag, with no yield between. `codes`
-- overrides the catalog (specs only).
local function grant(profile: any, entry: any, now: number): (boolean, string?)
	if entry == nil or (entry.StartsAt ~= nil and now < entry.StartsAt) then
		return false, "Invalid"
	end
	if entry.ExpiresAt ~= nil and now >= entry.ExpiresAt then
		return false, "Expired"
	end
	if profile.Redeemed[entry.Id] then
		return false, "AlreadyRedeemed"
	end
	local ok, code = Rewards.Apply(profile, bundle(entry))
	if not ok then
		return false, code
	end
	profile.Redeemed[entry.Id] = true
	return true, nil
end

-- The Codes menu's tickets, newest first: { Code, Rewards = { {Kind, Id?, Amount} }, Best?, Claimed? } for every Public code running at
-- `now`. A code that has expired stays only for players who claimed it. `codes` overrides the catalog (specs only).
function Redeem.View(profile: any, now: number, codes: any?): { any }
	local out = {}
	local list = (codes or Codes).List
	for i = #list, 1, -1 do
		local e = list[i]
		local claimed = profile.Redeemed[e.Id] == true
		local running = (e.StartsAt == nil or now >= e.StartsAt) and (e.ExpiresAt == nil or now < e.ExpiresAt)
		if e.Public and (running or claimed) then
			table.insert(
				out,
				{ Code = e.Code, Rewards = Rewards.Lines(bundle(e)), Best = e.Best, Claimed = claimed or nil }
			)
		end
	end
	return out
end

function Redeem.Claim(profile: any, text: any, now: number, codes: any?): (boolean, string?)
	local key = Redeem.Normalize(text)
	local entry = if key then (codes or Codes).ByCode[key] else nil
	if entry ~= nil and entry.Community then
		entry = nil -- paid only through ClaimId, never by typing
	end
	return grant(profile, entry, now)
end

-- Pays a catalog entry by Id (the server decided it is due, e.g. a group member at the Rewards NPC).
function Redeem.ClaimId(profile: any, id: string, now: number): (boolean, string?)
	return grant(profile, Codes.ById[id], now)
end

-- Guessing limiter for one player. failures = evaluated rejections (they drive the
-- lock); locked = replies refused while locked. Success never resets either.
function Redeem.NewLimiter()
	return { failures = 0, locked = 0, lockedUntil = -math.huge }
end

-- One attempt through `limiter`. While locked: (false, "RateLimited") without
-- evaluating the code or extending the lock (it reveals nothing, so an early retry is
-- not punished). Otherwise Claim, with the code mapped to PUBLIC. Each failure past
-- freeFailures locks for lockSeconds, doubling per failure, capped at maxLockSeconds.
-- The third value is true exactly once: on the kickFailures-th rejection of either kind.
function Redeem.Attempt(limiter, profile: any, text: any, now: number, codes: any?): (boolean, string?, boolean)
	if now < limiter.lockedUntil then
		limiter.locked += 1
		return false, "RateLimited", limiter.failures + limiter.locked == LIMITS.kickFailures
	end
	local ok, code = Redeem.Claim(profile, text, now, codes)
	if ok then
		return true, nil, false
	end
	limiter.failures += 1
	local over = limiter.failures - LIMITS.freeFailures
	if over > 0 then
		local lock = math.min(LIMITS.maxLockSeconds, LIMITS.lockSeconds * 2 ^ (over - 1))
		limiter.lockedUntil = math.max(limiter.lockedUntil, now + lock)
	end
	return false, if PUBLIC[code] then code else "Invalid", limiter.failures + limiter.locked == LIMITS.kickFailures
end

return Redeem
