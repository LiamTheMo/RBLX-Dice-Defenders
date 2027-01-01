-- Challenge rules (Config/Challenges): one Half-hourly, three Daily and one Weekly. Pure, no yields. The set of the window is a pure function
-- of the clock, so every player and every server sees the same one and the client never names a modifier, a map or a drop: it only sends
-- (kind, index) and the server derives the rest. Keys: "M<half hour>" (time // 1800), "D<day>_<1..3>" (day = time // 86400, UTC),
-- "K<week>" (Monday-start UTC week). profile.Challenges = { [key] = true } holds a paid key: one pay per key. The raids
-- keep their "R_<id>" (stage cleared) keys in the same table (Rules/Raids.IsKey), for good.
local Config = require(script.Parent.Parent.Config.Challenges)
local EvoMats = require(script.Parent.Parent.Config.EvoMats)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Stages = require(script.Parent.Parent.Config.Stages)
local Rewards = require(script.Parent.Rewards)
local Raids = require(script.Parent.Raids)
local Validate = require(script.Parent.Validate)

local Challenges = {}

local HALF, DAY = 1800, 86400
local GRACE = 3600 -- a run that began in a window may still be cleared this long after it closed
local MODULUS = 2147483647

Challenges.KINDS = table.freeze({ "Half", "Daily", "Weekly" })

-- Park-Miller stream: integer-exact in doubles (x * 48271 < 2^53). Returns next(n) -> 1..n.
-- The seed is squared: neighbouring seeds a fixed step apart would make the picks follow a pattern from one window to the next.
local function stream(seed: number)
	local x = (seed % MODULUS) ^ 2 % (MODULUS - 1) + 1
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

local function shuffled(list: { any }, rand): { any }
	local out = table.clone(list)
	for i = #out, 2, -1 do -- Fisher-Yates
		local j = rand(i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

local function weekStart(week: number): number
	return (week * 7 - 3) * DAY
end

-- The featured drops of a tier entry: per pool, Count..MaxCount random kinds, each with the tier's chance and copies.
local function dropsOf(tier, rand)
	local out = {}
	for _, pool in { "Epic", "Legendary", "Mythic" } do
		local spec = tier.Drops[pool]
		local ids = shuffled(EvoMats.Pools[pool], rand)
		for i = 1, math.min(spec.Count + rand(spec.MaxCount - spec.Count + 1) - 1, #ids) do
			table.insert(out, { Id = ids[i], Chance = spec.Chance, Min = spec.Min, Max = spec.Max })
		end
	end
	return out
end

local function entry(
	kind: string,
	index: number,
	rand,
	key: string,
	startsAt: number,
	endsAt: number,
	modifier: string?,
	top: number? -- the map comes from the first `top` worlds
)
	local tier = Config.Tiers[kind]
	local worlds = Config.Worlds()
	local twist = modifier or Config.Order[rand(#Config.Order)] -- drawn before the map: the order is part of the clock's pick
	local world = worlds[rand(math.min(top or #worlds, #worlds))]
	return {
		Key = key,
		Kind = kind,
		Index = index,
		Modifier = twist,
		World = world,
		HpMul = Config.HpMul(kind, world),
		RewardMul = tier.RewardMul,
		Drops = dropsOf(tier, rand),
		Gems = tier.Gems,
		TraitCrystals = tier.TraitCrystals,
		StartsAt = startsAt,
		EndsAt = endsAt,
	}
end

-- Every other half hour, and one or two of the three Daily ones, stay on maps a player who has just cleared World 1 has open.
local function half(n: number)
	return entry("Half", 1, stream(n * 7 + 3), `M{n}`, n * HALF, (n + 1) * HALF, nil, if n % 2 == 0 then 1 else nil)
end

-- Unix day 0 was a Thursday, so a Monday-start week index is (day + 3) // 7.
local function weekOf(now: number): number
	return (now // DAY + 3) // 7
end

local function daily(day: number, index: number)
	-- its own seed per slot: each of the day's three picks its own map and essence; the three modifiers always differ
	local modifier = shuffled(Config.Order, stream(day * 7 + 3))[index]
	local top = if index < 3 then index else nil
	return entry(
		"Daily",
		index,
		stream(day * 7 + 3 + index),
		`D{day}_{index}`,
		day * DAY,
		(day + 1) * DAY,
		modifier,
		top
	)
end

local function weekly(week: number)
	return entry("Weekly", 1, stream(week * 7 + 11), `K{week}`, weekStart(week), weekStart(week + 1))
end

-- The (kind, index) a client may ask for: "Half" 1, "Daily" 1..DailyCount, "Weekly" 1.
function Challenges.Shape(kind: any, index: any): boolean
	return ((kind == "Half" or kind == "Weekly") and index == 1)
		or (kind == "Daily" and Validate.IsInt(index, 1, Config.DailyCount))
end

local function wholeTime(time: any): boolean
	return Validate.IsInt(time, 0, 2 ^ 40)
end

-- The challenge of (kind, index) at `time` (os.time), or nil for a bad argument.
function Challenges.Find(kind: any, index: any, time: any)
	if not (Challenges.Shape(kind, index) and wholeTime(time)) then
		return nil
	end
	if kind == "Half" then
		return half(time // HALF)
	elseif kind == "Weekly" then
		return weekly(weekOf(time))
	end
	return daily(time // DAY, index)
end

-- The entry a stored key names, or nil when it is not a well-formed key.
function Challenges.Resolve(key: any)
	if type(key) ~= "string" or #key > 20 then
		return nil
	end
	if Raids.IsKey(key) then -- a raid's cleared key shares this table and never ends
		return { Key = key, Kind = "Raid", EndsAt = math.huge }
	end
	local n = tonumber(string.match(key, "^M(%d+)$") or "")
	if n then
		return if n < 2 ^ 31 then half(n) else nil
	end
	n = tonumber(string.match(key, "^K(%d+)$") or "")
	if n then
		return if n < 2 ^ 31 / 7 then weekly(n) else nil
	end
	local day, slot = string.match(key, "^D(%d+)_([123])$")
	n = tonumber(day)
	if not n or n >= 2 ^ 31 then
		return nil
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

-- Does the player still need to clear the Story of the challenge's map? (all six stages; its HP builds on the last one)
function Challenges.Locked(profile: any, world: number): boolean
	return not Stages.InfiniteOpen(profile.StagesCleared, world)
end

-- The entry this player may start now, or (nil, "BadArgs" | "StageLocked" | "AlreadyDone"). Admins skip the Story lock.
function Challenges.Pick(profile: any, kind: any, index: any, now: number, admin: boolean?): (any, string?)
	local entry = Challenges.Find(kind, index, now)
	if entry == nil then
		return nil, "BadArgs"
	elseif Challenges.Locked(profile, entry.World) and not admin then
		return nil, "StageLocked" -- clear every Story stage of its map first
	elseif profile.Challenges[entry.Key] == true then
		return nil, "AlreadyDone"
	end
	return entry, nil
end

-- The leader pressed START: may the pick start with this partner? entry, code = Pick(leader) now; key = the key picked earlier (the window may have
-- rolled over since). The partner needs the Story lock open; one who already finished it may help (Claim pays each key once).
function Challenges.CoopReady(entry: any, code: string?, key: string, partner: any, admin: boolean?): (boolean, string?)
	if code == "AlreadyDone" or code == "StageLocked" or (entry and entry.Key ~= key) then
		return false, "ChallengeOver" -- it was open when picked: StageLocked means the new window's map is not
	elseif entry == nil then
		return false, code
	elseif partner == nil then
		return false, "NotLoaded"
	elseif Challenges.Locked(partner, entry.World) and not admin then
		return false, "PartnerLocked"
	end
	return true, nil
end

-- Rolls an entry's drops once: { [item id] = copies } of the ones that hit. `rng` is a Random (tests pass a seeded one).
function Challenges.Roll(drops: any, rng: any): { [string]: number }
	local items = {}
	for _, d in drops do
		if d.Chance >= 1 or rng:NextNumber() < d.Chance then
			items[d.Id] = (items[d.Id] or 0) + rng:NextInteger(d.Min, d.Max)
		end
	end
	return items
end

-- Pays the challenge `key` once: Rewards.Apply of its flat Gems / Trait Crystals plus the rolled materials. (The Story-style Gold / Gems /
-- XP for the waves played are paid by the run settlement.) Returns (true, bundle paid) or (false, code); codes: BadKey, Expired,
-- AlreadyDone, or a Rewards.Apply code. A refusal changes nothing.
function Challenges.Claim(profile: any, key: any, now: any, rng: any): (boolean, any)
	local e = Challenges.Resolve(key)
	if e == nil or e.Kind == "Raid" or type(profile.Challenges) ~= "table" or not wholeTime(now) then
		return false, "BadKey"
	end
	if now < e.StartsAt or now >= e.EndsAt + GRACE then
		return false, "Expired"
	end
	local done = profile.Challenges
	if done[key] == true then
		return false, "AlreadyDone"
	end
	local items = Challenges.Roll(e.Drops, rng)
	local paid = {
		Gems = if e.Gems > 0 then e.Gems else nil,
		TraitCrystals = if e.TraitCrystals > 0 then e.TraitCrystals else nil,
		Items = if next(items) then items else nil,
	}
	local ok, code = Rewards.Apply(profile, paid)
	if not ok then
		return false, code
	end
	done[key] = true
	prune(done, now)
	return true, paid
end

-- Meta payload: { Locked, Half = row, Daily = { row x3 }, Weekly = row }; row = { Key, Kind, Index, Modifier, Name, Desc, World, HpMul,
-- RewardMul, Gems, TraitCrystals, Drops = { { Id, Name, Rarity, Chance, Min, Max } }, Done, EndsAt }. Names come from the config only.
function Challenges.View(profile: any, now: number, admin: boolean?)
	local done = if type(profile.Challenges) == "table" then profile.Challenges else {}
	local function row(e)
		local mod = Config.Modifiers[e.Modifier]
		local drops = {}
		for _, d in e.Drops do
			local item = Inventory.Items[d.Id]
			table.insert(
				drops,
				{ Id = d.Id, Name = item.Name, Rarity = item.Rarity, Chance = d.Chance, Min = d.Min, Max = d.Max }
			)
		end
		return {
			Key = e.Key,
			Kind = e.Kind,
			Index = e.Index,
			Modifier = e.Modifier,
			Name = mod.Name,
			Desc = mod.Desc,
			World = e.World,
			HpMul = Config.Tiers[e.Kind].HpMul, -- shown as "x6 STORY HP": over the map's Story stage 6
			RewardMul = e.RewardMul,
			Gems = e.Gems,
			TraitCrystals = e.TraitCrystals,
			Drops = drops,
			Done = done[e.Key] == true,
			Locked = Challenges.Locked(profile, e.World) and admin ~= true, -- admins start any challenge (Pick skips the lock for them too)
			StartsAt = e.StartsAt,
			EndsAt = e.EndsAt,
		}
	end
	local days = {}
	for index = 1, Config.DailyCount do
		table.insert(days, row(daily(now // DAY, index)))
	end
	return {
		Half = row(half(now // HALF)),
		Daily = days,
		Weekly = row(weekly(weekOf(now))),
	}
end

return Challenges
