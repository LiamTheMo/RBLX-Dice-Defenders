-- Pure request guard behind Net (no Instances, so specs run it headless). Order:
-- token bucket -> exact argument check -> ready check -> seq check -> handler.
-- Every refusal is (false, "Code"); the client is never trusted to be well-formed.
--
-- Hard violations (RateLimited, BadArgs, BadSeq) are logged (throttled) and counted;
-- reaching the threshold calls `kick` exactly once. Soft rejections (anything the
-- ready check or a handler returns) are never counted.
local Balance = require(script.Parent.Parent.Config.Balance)
local Admin = require(script.Parent.Parent.Rules.Admin)
local Party = require(script.Parent.Parent.Rules.Party)
local Stages = require(script.Parent.Parent.Config.Stages)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local Gift = require(script.Parent.Parent.Rules.Gift)
local Challenges = require(script.Parent.Parent.Rules.Challenges)
local Raids = require(script.Parent.Parent.Rules.Raids)
local Ranger = require(script.Parent.Parent.Rules.Ranger)
local PublicProfile = require(script.Parent.Parent.Rules.PublicProfile)
local Quests = require(script.Parent.Parent.Rules.Quests)
local Bag = require(script.Parent.Parent.Rules.Bag)
local Deck = require(script.Parent.Parent.Rules.Deck)
local Roll = require(script.Parent.Parent.Rules.Roll)
local Shop = require(script.Parent.Parent.Rules.Shop)
local Teams = require(script.Parent.Parent.Rules.Teams)
local Trade = require(script.Parent.Parent.Rules.Trade)
local Upgrade = require(script.Parent.Parent.Rules.Upgrade)
local Evolution = require(script.Parent.Parent.Rules.Evolution)
local Market = require(script.Parent.Parent.Rules.Market)
local Mastery = require(script.Parent.Parent.Rules.Mastery)
local Validate = require(script.Parent.Parent.Rules.Validate)
local SettingsDefs = require(game:GetService("ReplicatedStorage").Shared.SettingsDefs)
local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)

local RemoteGuard = {}
RemoteGuard.__index = RemoteGuard

RemoteGuard.MAX_SEQ = 2 ^ 31 - 1

-- argc counts every argument including the leading seq; check(...) gets the
-- arguments after seq and must return exactly true.
RemoteGuard.Specs = table.freeze({
	Start = table.freeze({ argc = 1 }),
	CoopReady = table.freeze({
		argc = 2,
		check = function(ready)
			return type(ready) == "boolean"
		end,
	}),
	PartyAction = table.freeze({ argc = 3, check = Party.Shape }),
	QueueDuel = table.freeze({
		argc = 2,
		check = function(on)
			return type(on) == "boolean"
		end,
	}),
	SetSpeed = table.freeze({
		argc = 2,
		check = function(speed)
			return speed == 1 or speed == 2 or speed == 3
		end,
	}),
	Tap = table.freeze({ -- (kind, id): what was tapped
		argc = 3,
		check = function(kind, id)
			return (kind == "Boss" or kind == "Object" or kind == "Lock") and Validate.IsInt(id, 1, RemoteGuard.MAX_SEQ)
		end,
	}),
	PickRule = table.freeze({
		argc = 2,
		check = function(slot)
			return slot == 1 or slot == 2 or slot == 3
		end,
	}),
	TurnBoard = table.freeze({ argc = 1 }),
	SendWave = table.freeze({ argc = 1 }),
	Surrender = table.freeze({ argc = 1 }),
	LeaveDuel = table.freeze({ argc = 1 }),
	LoadingDone = table.freeze({ argc = 1 }),
	SetWorld = table.freeze({
		argc = 3,
		check = function(world, stage)
			return Worlds.Valid(world) and (stage == 0 or Stages.Valid(world, stage)) -- stage 0 = Infinite mode
		end,
	}),
	SetChallenge = table.freeze({
		argc = 3,
		check = function(kind, index) -- (kind, index); kind "Raid" = a Config/Raids index
			return if kind == "Raid" then Raids.Shape(index) else Challenges.Shape(kind, index)
		end,
	}),
	StartChallenge = table.freeze({ argc = 3, check = Challenges.Shape }), -- (kind, index)
	StartRaid = table.freeze({ argc = 2, check = Raids.Shape }), -- (index)
	StartRanger = table.freeze({ argc = 3, check = Ranger.Shape }), -- (world, level)
	ViewPlayer = table.freeze({ argc = 2, check = PublicProfile.Shape }), -- (userId)
	Summon = table.freeze({ argc = 1 }),
	EquipDeck = table.freeze({ argc = 2, check = Deck.Shape }),
	TeamAction = table.freeze({ argc = 3, check = Teams.Shape }),
	ClaimQuest = table.freeze({
		argc = 2,
		check = function(id)
			return type(id) == "string" and #id >= 1 and #id <= 16
		end,
	}),
	ClaimQuests = table.freeze({ argc = 2, check = Quests.Shape }), -- (ids)
	-- 1..32 bytes of ASCII letters, digits, '-' and '_' (no spaces, control bytes or unicode).
	RedeemCode = table.freeze({
		argc = 2,
		check = function(code)
			return type(code) == "string" and #code <= 32 and string.find(code, "^[A-Za-z0-9_%-]+$") ~= nil
		end,
	}),
	ClaimBoardRewards = table.freeze({ argc = 1 }),
	ClaimCommunity = table.freeze({ argc = 1 }),
	Afk = table.freeze({
		argc = 2,
		check = function(on)
			return type(on) == "boolean"
		end,
	}),
	SaveSettings = table.freeze({ argc = 2, check = SettingsDefs.Shape }),
	BagAction = table.freeze({ argc = 4, check = Bag.Shape }),
	Roll = table.freeze({ argc = 3, check = Roll.Shape }),
	Buy = table.freeze({ argc = 2, check = Shop.Shape }),
	BuyMarket = table.freeze({ argc = 3, check = Market.Shape }),
	TradeAction = table.freeze({ argc = 3, check = Trade.Shape }), -- (action, arg)
	UpgradeDie = table.freeze({ argc = 2, check = Upgrade.Shape }),
	EvolveDie = table.freeze({ argc = 2, check = Evolution.Shape }),
	RaiseMastery = table.freeze({ argc = 2, check = Mastery.Shape }),
	EquipTitle = table.freeze({ argc = 2, check = TitleDefs.Shape }),
	ClaimRefund = table.freeze({ argc = 1 }),
	FinishOnboarding = table.freeze({ argc = 1 }),
	TraitReroll = table.freeze({
		argc = 4,
		check = function(id, active, stops)
			return Upgrade.Shape(id)
				and type(active) == "string"
				and #active <= 32
				and type(stops) == "string"
				and #stops <= 512
		end,
	}),
	TraitSwap = table.freeze({
		argc = 4,
		check = function(id, active, stored)
			return Upgrade.Shape(id)
				and type(active) == "string"
				and #active <= 32
				and type(stored) == "string"
				and #stored <= 32
		end,
	}),
	AdminAction = table.freeze({ argc = 6, check = Admin.Shape }),
	AdminGift = table.freeze({ argc = 5, check = Gift.RemoteShape }), -- (kind, id, quantity, thisServerOnly)
	AdminAnnounce = table.freeze({ argc = 2, check = Admin.AnnounceShape }), -- (text)
	AdminRoll = table.freeze({ argc = 4, check = Admin.RollShape }), -- (userId, rarity, count)
	AdminBoss = table.freeze({ argc = 5, check = Admin.BossShape }), -- (userId, kind, variant, drop)
	Cast = table.freeze({ -- a die type id, 1..8 bytes; whether it has a tap move is the rule's job
		argc = 2,
		check = function(id)
			return type(id) == "string" and #id >= 1 and #id <= 8
		end,
	}),
	Merge = table.freeze({
		argc = 3,
		check = function(from, to)
			return Validate.IsInt(from, 1, Balance.BoardCells) and Validate.IsInt(to, 1, Balance.BoardCells)
		end,
	}),
})

export type Options = {
	clock: () -> number,
	-- (owner, name) -> true, or (false, softCode). Throwing counts as "NotLoaded".
	ready: ((any, string) -> (boolean, string?))?,
	-- (owner, reason) -> (); called once per player at the threshold.
	kick: ((any, string) -> ())?,
	warn: ((string) -> ())?,
	kickThreshold: number?,
	logInterval: number?,
}

function RemoteGuard.new(options: Options)
	return setmetatable({
		_clock = options.clock,
		_ready = options.ready,
		_kick = options.kick,
		_warn = options.warn or warn,
		_threshold = options.kickThreshold or Balance.KickThreshold,
		_logInterval = options.logInterval or Balance.LogInterval,
		_players = {}, -- owner -> { buckets, lastSeq, violations, kicked, lastLog }
	}, RemoteGuard)
end

function RemoteGuard:_state(owner: any)
	local state = self._players[owner]
	if state == nil then
		state = { buckets = {}, lastSeq = 0, violations = 0, kicked = false, lastLog = -math.huge }
		self._players[owner] = state
	end
	return state
end

-- Drops all of a leaving player's state (PlayerRemoving).
function RemoteGuard:Forget(owner: any)
	self._players[owner] = nil
end

function RemoteGuard:Violations(owner: any): number
	local state = self._players[owner]
	return state and state.violations or 0
end

local function take(self, state, name: string, rate: number, burst: number): boolean
	local now = self._clock()
	local bucket = state.buckets[name]
	if bucket == nil then
		bucket = { tokens = burst, at = now }
		state.buckets[name] = bucket
	end
	bucket.tokens = math.min(burst, bucket.tokens + math.max(0, now - bucket.at) * rate)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function violation(self, owner: any, state, name: string, code: string)
	state.violations += 1
	local now = self._clock()
	if now - state.lastLog >= self._logInterval then
		state.lastLog = now
		pcall(self._warn, ("[Net] %s from %s: %s (%d)"):format(name, tostring(owner), code, state.violations))
	end
	if state.violations >= self._threshold and not state.kicked then
		state.kicked = true
		if self._kick then
			local ok, err = pcall(self._kick, owner, code)
			if not ok then
				pcall(self._warn, "[Net] kick failed: " .. tostring(err))
			end
		end
	end
	return false, code
end

-- Counts a hard violation outside Call (e.g. a client firing a server->client event).
function RemoteGuard:Strike(owner: any, name: string, code: string)
	return violation(self, owner, self:_state(owner), name, code)
end

-- Runs one request. `handler(owner, ...)` gets the arguments after seq and returns
-- (ok, code?). Returns (ok, code?). Never throws.
function RemoteGuard:Call(owner: any, name: string, handler: (any, ...any) -> (boolean, string?), ...)
	local spec = RemoteGuard.Specs[name]
	local limits = Balance.Remotes[name]
	if spec == nil or limits == nil then
		return false, "BadArgs"
	end
	local state = self:_state(owner)
	if not take(self, state, name, limits.rate, limits.burst) then
		return violation(self, owner, state, name, "RateLimited")
	end

	if select("#", ...) ~= spec.argc then
		return violation(self, owner, state, name, "BadArgs")
	end
	local seq = ...
	if spec.check then
		local checked, valid = pcall(spec.check, select(2, ...))
		if not checked or valid ~= true then
			return violation(self, owner, state, name, "BadArgs")
		end
	end

	if self._ready then
		local readyOk, ready, code = pcall(self._ready, owner, name)
		if not readyOk or ready ~= true then
			return false, if readyOk and type(code) == "string" then code else "NotLoaded"
		end
	end

	if not Validate.IsInt(seq, 1, RemoteGuard.MAX_SEQ) or seq <= state.lastSeq then
		return violation(self, owner, state, name, "BadSeq")
	end
	state.lastSeq = seq -- consumed even if the rules reject

	local ran, ok, code = pcall(handler, owner, select(2, ...))
	if not ran then
		pcall(self._warn, ("[Net] %s handler failed: %s"):format(name, tostring(ok)))
		return false, "Error"
	end
	return ok == true, if type(code) == "string" then code else nil
end

return RemoteGuard
