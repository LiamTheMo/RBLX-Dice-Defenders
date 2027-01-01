--!strict
-- Pure parts of the global Secret-roll announcement: payload validation, picking Secret results, de-duplication and the
-- per-minute cap (both with an injected clock).

local SecretAnnounce = {}

SecretAnnounce.Topic = "SecretRoll"
SecretAnnounce.DedupeSeconds = 2
SecretAnnounce.MaxPerMinute = 10

-- The die id of a valid payload ({Id = string, Name = string?}, a Secret die of `types`), else nil, and the roller's display name
-- (nil when missing or not a possible one: at most 20 characters). Extra fields are ignored.
function SecretAnnounce.Valid(payload: any, types: { [string]: any }): (string?, string?)
	if type(payload) ~= "table" then
		return nil
	end
	local id = payload.Id
	if type(id) ~= "string" then
		return nil
	end
	local die = types[id]
	if type(die) ~= "table" or die.rarity ~= "Secret" then
		return nil
	end
	local name = payload.Name
	local length = if type(name) == "string" then utf8.len(name) else nil
	return id, if length and length >= 1 and length <= 20 then name else nil
end

-- Ids of the Secret rows of a Roll.Buy result list, in order (one entry per row, duplicates kept).
function SecretAnnounce.Secrets(results: { { Id: string, Rarity: string } }): { string }
	local ids = {}
	for _, row in results do
		if row.Rarity == "Secret" then
			table.insert(ids, row.Id)
		end
	end
	return ids
end

-- true the first time a key is seen within `seconds`.
function SecretAnnounce.Dedupe(clock: () -> number, seconds: number)
	local last: { [string]: number } = {}
	return function(key: string): boolean
		local now = clock()
		for k, t in last do
			if now - t >= seconds then
				last[k] = nil
			end
		end
		if last[key] ~= nil then
			return false
		end
		last[key] = now
		return true
	end
end

-- Sliding one-minute cap: true while fewer than `max` were taken in the last 60 s.
function SecretAnnounce.Cap(clock: () -> number, max: number)
	local stamps: { number } = {}
	return function(): boolean
		local now = clock()
		while #stamps > 0 and now - stamps[1] >= 60 do
			table.remove(stamps, 1)
		end
		if #stamps >= max then
			return false
		end
		table.insert(stamps, now)
		return true
	end
end

return SecretAnnounce
