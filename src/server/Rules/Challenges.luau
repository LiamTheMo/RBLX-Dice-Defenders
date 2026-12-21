-- Hourly / Daily challenge rules (Config/Challenges). Pure, no yields. The set of the hour and of the UTC day is a pure function of the
-- clock, so every player and every server sees the same one and the client never names a modifier or a reward: it only sends
-- (kind, index) and the server derives the rest. Keys: "H<hour>" (hour = time // 3600), "D<day>_<1..3>" and "D<day>_C" (the day's
-- chest), day = time // 86400 (UTC). profile.Challenges = { [key] = true } holds a paid key: one pay per key. The weekly raid keeps its
-- "A<day>_<n>" (attempt used) and "R<week>" (first clear paid) keys in the same table (Rules/Raids.KeyEnd), pruned by the same rule.
local Config = require(script.Parent.Parent.Config.Challenges)
local Rewards = require(script.Parent.Rewards)
local Raids = require(script.Parent.Raids)
local Validate = require(script.Parent.Validate)

local Challenges = {}

local HOUR, DAY = 3600, 86400
local GRACE = HOUR -- a run that began in a window may still be cleared this long after it closed
local MODULUS = 2147483647

Challenges.KINDS = table.freeze({ "Hourly", "Daily" })

-- Park-Miller stream: integer-exact in doubles (x * 48271 < 2^53). Returns next(n) -> 1..n.
local function stream(seed: number)
	local x = seed % (MODULUS - 1) + 1
	local function step(): number
		x = x * 48271 % MODULUS
		return x
	end
	step()
	step() -- burn two so neighbouring seeds do not start alike
	return function(n: number): number
		return step() % n + 1
	end
end

local function entry(
	kind: string,
	index: number,
	modifier: string?,
	reward: any,
	startsAt: number,
	endsAt: number,
	key: string
)
	return {
		Key = key,
		Kind = kind,
		Index = index,
		Modifier = modifier,
		Bundle = Config.Bundle(reward),
		StartsAt = startsAt,
		EndsAt = endsAt,
	}
end

local function hourly(hour: number)
	local rand = stream(hour * 7 + 3)
	local modifier = Config.Order[rand(#Config.Order)]
	local reward = Config.HourlyRewards[rand(#Config.HourlyRewards)]
	return entry("Hourly", 1, modifier, reward, hour * HOUR, (hour + 1) * HOUR, `H{hour}`)
end

local function daily(day: number, index: number)
	local rand = stream(day * 7 + 5)
	local list = table.clone(Config.Order)
	for i = #list, 2, -1 do -- Fisher-Yates: the first DailyCount are distinct
		local j = rand(i)
		list[i], list[j] = list[j], list[i]
	end
	return entry("Daily", index, list[index], Config.DailyRewards[index], day * DAY, (day + 1) * DAY, `D{day}_{index}`)
end

local function chest(day: number)
	return entry("Chest", 0, nil, Config.DailyChest, day * DAY, (day + 1) * DAY, `D{day}_C`)
end

-- The (kind, index) a client may ask for: "Hourly" 1, or "Daily" 1..DailyCount.
function Challenges.Shape(kind: any, index: any): boolean
	return (kind == "Hourly" and index == 1) or (kind == "Daily" and Validate.IsInt(index, 1, Config.DailyCount))
end

local function wholeTime(time: any): boolean
	return Validate.IsInt(time, 0, 2 ^ 40)
end

-- The challenge of (kind, index) at `time` (os.time), or nil for a bad argument.
function Challenges.Find(kind: any, index: any, time: any)
	if not (Challenges.Shape(kind, index) and wholeTime(time)) then
		return nil
	end
	return if kind == "Hourly" then hourly(time // HOUR) else daily(time // DAY, index)
end

-- The whole set of a kind at `time`: "Hourly" -> { 1 entry }, "Daily" -> { DailyCount entries }.
function Challenges.Pick(kind: any, time: any): { any }
	local out = {}
	for index = 1, if kind == "Hourly" then 1 else Config.DailyCount do
		table.insert(out, Challenges.Find(kind, index, time))
	end
	return out
end

-- The entry a stored key names, or nil when it is not a well-formed key.
function Challenges.Resolve(key: any)
	if type(key) ~= "string" or #key > 20 then
		return nil
	end
	local raidEnd = Raids.KeyEnd(key) -- "A<day>_<n>" / "R<week>": the raid's attempt and weekly keys share this table and its prune rule
	if raidEnd then
		return { Key = key, Kind = "Raid", EndsAt = raidEnd }
	end
	local hour = string.match(key, "^H(%d+)$")
	if hour then
		local n = tonumber(hour)
		return if n and n < 2 ^ 31 then hourly(n) else nil
	end
	local day, slot = string.match(key, "^D(%d+)_([123C])$")
	local n = tonumber(day)
	if not n or n >= 2 ^ 31 then
		return nil
	end
	if slot == "C" then
		return chest(n)
	end
	local index = tonumber(slot) :: number
	return if index <= Config.DailyCount then daily(n, index) else nil
end

-- Keeps the well-formed keys that are still inside the keep window, at most Config.MaxKeys (the newest). In place.
local function prune(map: { [string]: boolean }, now: number)
	local keep = {}
	for key in map do
		local e = Challenges.Resolve(key)
		if map[key] == true and e and e.EndsAt >= now - Config.KeepSeconds then
			table.insert(keep, { key, e.EndsAt })
		else
			map[key] = nil
		end
	end
	if #keep > Config.MaxKeys then
		table.sort(keep, function(a, b)
			return a[2] > b[2] or (a[2] == b[2] and a[1] < b[1])
		end)
		for i = Config.MaxKeys + 1, #keep do
			map[keep[i][1]] = nil
		end
	end
end

-- Load sanitiser (ProfileSchema): booleans only, bounded key count and length, old keys pruned. A missing field is {}.
function Challenges.Clean(stored: any, now: number?): { [string]: boolean }
	local map = {}
	if type(stored) == "table" then
		for key, value in stored do
			if type(key) == "string" and #key <= 20 and value == true then
				map[key] = true
			end
		end
	end
	prune(map, now or os.time())
	return map
end

local function add(into: any, bundle: any)
	for key, value in bundle do
		if type(value) == "table" then
			into[key] = into[key] or {}
			for id, n in value do
				into[key][id] = (into[key][id] or 0) + n
			end
		else
			into[key] = (into[key] or 0) + value
		end
	end
end

-- Does the player need to clear Stage 1 first? (the first-run player is not offered modifiers)
function Challenges.Locked(profile: any): boolean
	return type(profile.StagesCleared) ~= "table" or profile.StagesCleared.W1S1 ~= true
end

-- Pays the challenge `key` once: Rewards.Apply of its flat bundle, plus the day's chest when this clears the last of the three.
-- Returns (true, bundle paid) or (false, code); codes: BadKey, Expired, AlreadyDone, or a Rewards.Apply code. A refusal changes nothing.
function Challenges.Claim(profile: any, key: any, now: any): (boolean, any)
	local e = Challenges.Resolve(key)
	if
		e == nil
		or e.Kind == "Chest"
		or e.Kind == "Raid"
		or type(profile.Challenges) ~= "table"
		or not wholeTime(now)
	then
		return false, "BadKey"
	end
	if now < e.StartsAt or now >= e.EndsAt + GRACE then
		return false, "Expired"
	end
	local done = profile.Challenges
	if done[key] == true then
		return false, "AlreadyDone"
	end
	local paid = {}
	add(paid, e.Bundle)
	local chestKey
	if e.Kind == "Daily" then
		local day = e.StartsAt // DAY
		local all = true
		for index = 1, Config.DailyCount do
			all = all and (index == e.Index or done[`D{day}_{index}`] == true)
		end
		chestKey = `D{day}_C`
		if all and done[chestKey] ~= true then
			add(paid, Config.Bundle(Config.DailyChest))
		else
			chestKey = nil
		end
	end
	local ok, code = Rewards.Apply(profile, paid)
	if not ok then
		return false, code
	end
	done[key] = true
	if chestKey then
		done[chestKey] = true
	end
	prune(done, now)
	return true, paid
end

-- Meta payload: { Locked, Hourly = row, Daily = { row x3 }, Chest = { Rewards, Done }, DailyEndsAt }; row = { Key, Index, Name, Desc,
-- Rewards (Rewards.Lines), Done, EndsAt }. Names and rewards come from the config only.
function Challenges.View(profile: any, now: number)
	local done = if type(profile.Challenges) == "table" then profile.Challenges else {}
	local function row(e)
		local mod = Config.Modifiers[e.Modifier]
		return {
			Key = e.Key,
			Index = e.Index,
			Modifier = e.Modifier,
			Name = mod.Name,
			Desc = mod.Desc,
			Rewards = Rewards.Lines(e.Bundle),
			Done = done[e.Key] == true,
			EndsAt = e.EndsAt,
		}
	end
	local days = {}
	for _, e in Challenges.Pick("Daily", now) do
		table.insert(days, row(e))
	end
	local c = chest(now // DAY)
	return {
		Locked = Challenges.Locked(profile),
		Hourly = row(Challenges.Pick("Hourly", now)[1]),
		Daily = days,
		Chest = { Rewards = Rewards.Lines(c.Bundle), Done = done[c.Key] == true },
		DailyEndsAt = c.EndsAt,
	}
end

return Challenges
