-- Global gifts: pure rules, no Instances and no clock (callers pass `now`, os.time seconds). The server alone creates a
-- gift (Create) and every claim (Claim) re-validates the stored record, so nothing a client or a message says is trusted.
--   Record (the MemoryStore value) = { Bundle = Rewards bundle, ExpiresAt = int, CreatedAt = int }
-- `board` is a MemoryStoreGateway / InMemoryMemoryStore of the active gifts, key = gift id.
local Config = require(script.Parent.Parent.Config.Gifts)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Dice = require(script.Parent.Parent.Config.Dice)
local Rewards = require(script.Parent.Rewards)
local Validate = require(script.Parent.Validate)

local Gift = {}

local KEYS = { Gems = "Gems", Gold = "Gold", TraitCrystals = "TraitCrystals" }

-- The remote's checked arguments (after seq): kind, id, quantity.
function Gift.Shape(kind, id, quantity): boolean
	local cap = if type(kind) == "string" then Config.Caps[kind] else nil
	if cap == nil or type(id) ~= "string" or #id > 32 then
		return false
	end
	if not Validate.IsInt(quantity, 1, cap) then
		return false
	end
	if KEYS[kind] then
		return id == ""
	end
	return (if kind == "Items" then Inventory.Items[id] else Dice.Types[id]) ~= nil
end

-- The AdminGift remote's checked arguments: Shape plus whether the gift is for this server's players only.
function Gift.RemoteShape(kind, id, quantity, serverOnly): boolean
	return type(serverOnly) == "boolean" and Gift.Shape(kind, id, quantity)
end

-- The Rewards bundle of a Shape-valid gift (nil when it is not Rewards.Valid).
function Gift.Bundle(kind: string, id: string, quantity: number)
	local bundle = if KEYS[kind] then { [kind] = quantity } else { [kind] = { [id] = quantity } }
	return if Rewards.Valid(bundle) then bundle else nil
end

-- A gift id from HttpService:GenerateGUID: letters and digits only, at most 16 bytes.
function Gift.CleanId(guid: any): string?
	if type(guid) ~= "string" then
		return nil
	end
	local id = string.sub(string.gsub(guid, "[^%w]", ""), 1, 16)
	return if #id >= 8 then id else nil
end

-- An id received from outside (a message, a store key): 8..16 letters and digits.
function Gift.IsId(id: any): boolean
	return type(id) == "string" and #id >= 8 and #id <= 16 and string.find(id, "^%w+$") ~= nil
end

-- Only the four gift kinds with positive amounts: Rewards.Valid alone would let a stored Gems = -5 act as a cost.
local function giftBundle(bundle: any): boolean
	if not Rewards.Valid(bundle) then
		return false
	end
	for key, value in bundle do
		if key == "Gems" or key == "Gold" or key == "TraitCrystals" then
			if value < 1 then
				return false
			end
		elseif key == "Items" or key == "Dice" then
			for _, n in value do
				if n < 1 then
					return false
				end
			end
		else
			return false
		end
	end
	return true
end

-- A stored value is a gift only if it is a well-formed Record.
function Gift.IsRecord(record: any): boolean
	return type(record) == "table"
		and Validate.IsInt(record.ExpiresAt, 1, 2 ^ 40)
		and Validate.IsInt(record.CreatedAt, 1, 2 ^ 40)
		and giftBundle(record.Bundle)
end

-- One short line for the notice toast, e.g. "Gift: 500 Gems".
function Gift.Describe(bundle: any): string
	local parts = {}
	for _, line in Rewards.Lines(bundle) do
		local name = if line.Kind == "Item"
			then Inventory.Items[line.Id].Name
			elseif line.Kind == "TraitCrystals" then "Trait Crystals"
			elseif line.Kind == "Die" then Dice.Types[line.Id].name
			elseif line.Id then line.Id
			else line.Kind
		table.insert(
			parts,
			if line.Id and line.Kind == "Die" then `{line.Amount} {name} die` else `{line.Amount} {name}`
		)
	end
	return "Gift: " .. table.concat(parts, ", ")
end

-- Creates one gift. `ctx` = { board, state = { busy, lastAt }, newId = () -> string, now = os.time }. Codes: Busy, Cooldown,
-- BadGift, Unavailable, TooManyActive. Yields on the store; `busy` and the cooldown are per server, MaxActive is global.
function Gift.Create(ctx, kind, id, quantity): (boolean, string?)
	local state, now = ctx.state, ctx.now()
	if state.busy then
		return false, "Busy"
	end
	if now - state.lastAt < Config.CooldownSeconds then
		return false, "Cooldown"
	end
	if not Gift.Shape(kind, id, quantity) then
		return false, "BadGift"
	end
	local bundle = Gift.Bundle(kind, id, quantity)
	local giftId = Gift.CleanId(ctx.newId())
	if bundle == nil or giftId == nil then
		return false, "BadGift"
	end
	state.busy = true
	local ok, rows = ctx.board:List(Config.MaxActive + 1)
	if not ok then
		state.busy = false
		return false, "Unavailable"
	end
	if #rows >= Config.MaxActive then
		state.busy = false
		return false, "TooManyActive"
	end
	for _, row in rows do
		if row.Key == giftId then
			state.busy = false
			return false, "Unavailable" -- id collision: the admin retries
		end
	end
	local record = { Bundle = bundle, ExpiresAt = now + Config.GiftWindowSeconds, CreatedAt = now }
	local saved = ctx.board:Set(giftId, record, Config.StoreTtlSeconds)
	state.busy = false
	if not saved then
		return false, "Unavailable"
	end
	state.lastAt = now
	return true, giftId
end

-- Live gifts: (true, { {Id, Record} }) or (false, reason). Malformed rows are dropped.
function Gift.Active(board, now: number)
	local ok, rows = board:List(Config.MaxActive + 1)
	if not ok then
		return false, rows
	end
	local out = {}
	for _, row in rows do
		if Gift.IsId(row.Key) and Gift.IsRecord(row.Value) and row.Value.ExpiresAt >= now then
			table.insert(out, { Id = row.Key, Record = row.Value })
		end
	end
	return true, out
end

-- Pays `record` to `profile` once. No yields. Codes: BadGift, Expired, AlreadyClaimed, or a Rewards.Apply code (Overflow,
-- ...), in which case nothing changes and the gift stays claimable. The id is appended only after the bundle landed.
function Gift.Claim(profile: any, id: any, record: any, now: number): (boolean, string?)
	if not Gift.IsId(id) or not Gift.IsRecord(record) or type(profile.Gifts) ~= "table" then
		return false, "BadGift"
	end
	if now > record.ExpiresAt then
		return false, "Expired"
	end
	if table.find(profile.Gifts, id) then
		return false, "AlreadyClaimed"
	end
	local ok, code = Rewards.Apply(profile, record.Bundle)
	if not ok then
		return false, code
	end
	table.insert(profile.Gifts, id)
	while #profile.Gifts > Config.Ring do
		table.remove(profile.Gifts, 1)
	end
	return true, nil
end

return Gift
