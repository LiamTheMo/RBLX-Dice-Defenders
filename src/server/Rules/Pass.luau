-- The Odyssey Pass rules (Config/Pass). Pure, no yields.
--   profile.Pass = { Season, Xp, Premium, Free, Paid }: Free and Paid are the levels already claimed of each row (they are paid in order)
-- A claim pays everything that waits, on both rows, as ONE Rewards.Apply bundle.
local Config = require(script.Parent.Parent.Config.Pass)
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)
local Rewards = require(script.Parent.Rewards)

local Pass = {}

local MAX = #Config.Levels
local MAX_XP = (MAX - 1) * Config.XpPerLevel

local function int(x: any, max: number): number
	return if type(x) == "number" and x % 1 == 0 and x >= 0 then math.min(x, max) else 0 -- NaN % 1 ~= 0
end

-- The stored pass of this season; anything else (no pass yet, an older season) is a new one.
function Pass.Clean(stored: any)
	local p = if type(stored) == "table" and stored.Season == Config.Season then stored else {}
	return {
		Season = Config.Season,
		Xp = int(p.Xp, MAX_XP),
		Premium = p.Premium == true,
		Free = int(p.Free, MAX),
		Paid = int(p.Paid, MAX),
	}
end

function Pass.Level(xp: number): number
	return math.min(MAX, 1 + xp // Config.XpPerLevel)
end

-- `times` x a random amount of the range { least, most }.
local function roll(range: { number }, times: number, rng: Random?): number
	return (rng or Random.new()):NextInteger(range[1] * times, range[2] * times)
end

local function add(profile, xp: number): number
	local pass = profile.Pass
	local before = pass.Xp
	pass.Xp = math.min(MAX_XP, before + xp)
	return pass.Xp - before
end

local function open(now: number, isAdmin: boolean?): boolean
	return now < Config.EndsAt and FeatureLocks.CanAccess(Config.Lock, isAdmin == true)
end

-- Pass XP of a counted run; run = { Mode, Seconds (real ones), Cleared, Admin }. Returns what was added.
function Pass.Run(profile, waves: number, world: number?, run: any, now: number, rng: Random?): number
	local range = Config.WaveXp[run.Mode]
	if range == nil or not open(now, run.Admin) then
		return 0
	end
	if run.Mode == "Story" then
		range = range[world or 1]
	end
	local xp = roll(range, waves + (if run.Cleared then Config.WinWaves else 0), rng)
	return add(profile, math.min(xp, math.floor((run.Seconds or 0) / 60 * Config.MaxPerMinute)))
end

-- ... and of a claimed quest: `period` "Daily" | "Weekly" (any other pays none).
function Pass.Quest(profile, period: string?, now: number, isAdmin: boolean?): number
	local range = if period then Config.QuestXp[period] else nil
	return if range and open(now, isAdmin) then add(profile, roll(range, 1)) else 0
end

-- Adds `from` to `into`, key by key.
local function merge(into, from)
	for key, value in from do
		if type(value) == "table" then
			into[key] = into[key] or {}
			for id, n in value do
				into[key][id] = if n == true then true else (into[key][id] or 0) + n
			end
		else
			into[key] = (into[key] or 0) + value
		end
	end
end

-- Pays every level that is reached and not claimed yet. Codes: Locked, NotComplete, or a Rewards.Apply code.
function Pass.Claim(profile, isAdmin: boolean?): (boolean, string?, any?)
	if not FeatureLocks.CanAccess(Config.Lock, isAdmin == true) then
		return false, "Locked"
	end
	local pass = profile.Pass
	local level, bundle = Pass.Level(pass.Xp), {}
	for n = pass.Free + 1, level do
		merge(bundle, Config.Levels[n][1])
	end
	if pass.Premium then
		for n = pass.Paid + 1, level do
			merge(bundle, Config.Levels[n][2])
		end
	end
	if next(bundle) == nil then
		return false, "NotComplete"
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	pass.Free = level
	pass.Paid = if pass.Premium then level else pass.Paid
	return true, nil, bundle
end

-- A paid receipt of `kind` "Premium" | "Skip" (Config/Shop Pass): what it still owes in Gems because there was nothing left to give, applied
-- by Rules/Shop together with Pass.Give.
function Pass.Owed(profile, kind: string): number
	local pass = profile.Pass
	if kind == "Premium" then
		return if pass.Premium then Config.OwnedGems else 0
	end
	return math.max(0, Pass.Level(pass.Xp) + Config.SkipLevels - MAX) * Config.SpareGems
end

function Pass.Give(profile, kind: string)
	if kind == "Premium" then
		profile.Pass.Premium = true
	else
		add(profile, Config.SkipLevels * Config.XpPerLevel)
	end
end

-- Meta.Pass: { Level, Into (XP into the level), Premium, Free, Paid }.
function Pass.View(profile)
	local pass = profile.Pass
	local level = Pass.Level(pass.Xp)
	return {
		Level = level,
		Into = if level == MAX then Config.XpPerLevel else pass.Xp % Config.XpPerLevel,
		Premium = pass.Premium,
		Free = pass.Free,
		Paid = pass.Paid,
	}
end

return Pass
