--!strict
-- Co-op parties (pure: no Roblox services, no clock). A party is the pair that plays a Co-op run together: a leader, at most one
-- more member, and a short join code. One registry lives in each server (Services/PartyService); the code is also stored in
-- MemoryStore so a friend on another server can find the server that holds the party.
--   Party.new() -> registry :Create(userId, code) :Join(userId, partyId) :Leave(userId) :Of(userId) :ByCode(code) :Partner(userId)

local Validate = require(script.Parent.Validate)

local Party = {}

Party.MAX = 2
Party.CODE_LEN = 5
Party.ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" -- no 0/O/1/I: a code is read aloud and typed on a phone
Party.ACTIONS = table.freeze({ "Create", "Join", "Leave", "Invite", "Accept", "Decline", "Search" })

export type Info = { Id: number, Leader: number, Members: { number }, Code: string, Searching: boolean }

function Party.NewCode(rng: Random): string
	local out = table.create(Party.CODE_LEN)
	local n = #Party.ALPHABET
	for i = 1, Party.CODE_LEN do
		local k = rng:NextInteger(1, n)
		out[i] = string.sub(Party.ALPHABET, k, k)
	end
	return table.concat(out)
end

-- What a player typed, upper-cased with spaces and dashes dropped; nil unless it is a well-formed code. Untrusted input.
function Party.CleanCode(raw: any): string?
	if type(raw) ~= "string" or #raw > 16 then
		return nil
	end
	local code = string.upper((string.gsub(raw, "[%s%-]", "")))
	if #code ~= Party.CODE_LEN or string.find(code, "[^" .. Party.ALPHABET .. "]") then
		return nil
	end
	return code
end

-- (action, arg) after the leading seq, straight from the client. Create/Leave carry no argument (false); Join a code;
-- Invite/Accept/Decline a UserId; Search a boolean.
function Party.Shape(action: any, arg: any): boolean
	if action == "Create" or action == "Leave" then
		return arg == false
	elseif action == "Join" then
		return Party.CleanCode(arg) ~= nil
	elseif action == "Invite" or action == "Accept" or action == "Decline" then
		return Validate.IsInt(arg, 1, 2 ^ 50)
	elseif action == "Search" then
		return type(arg) == "boolean"
	end
	return false
end

local Registry = {}
Registry.__index = Registry

function Party.new()
	return setmetatable({ _byId = {}, _byUser = {}, _next = 0 }, Registry)
end

function Registry:Of(userId: number): Info?
	local id = self._byUser[userId]
	return if id then self._byId[id] else nil
end

function Registry:All(): { [number]: Info }
	return self._byId
end

function Registry:ByCode(code: string): Info?
	for _, party in self._byId do
		if party.Code == code then
			return party
		end
	end
	return nil
end

-- The other member of the player's party, or nil.
function Registry:Partner(userId: number): number?
	local party = self:Of(userId)
	if party == nil then
		return nil
	end
	for _, id in party.Members do
		if id ~= userId then
			return id
		end
	end
	return nil
end

-- A new party led by `userId`, or nil when they are already in one.
function Registry:Create(userId: number, code: string): Info?
	if self._byUser[userId] then
		return nil
	end
	self._next += 1
	local party = { Id = self._next, Leader = userId, Members = { userId }, Code = code, Searching = false }
	self._byId[party.Id] = party
	self._byUser[userId] = party.Id
	return party
end

-- (true) or (false, "AlreadyInParty" | "NoParty" | "PartyFull").
function Registry:Join(userId: number, partyId: number): (boolean, string?)
	if self._byUser[userId] then
		return false, "AlreadyInParty"
	end
	local party = self._byId[partyId]
	if party == nil then
		return false, "NoParty"
	end
	if #party.Members >= Party.MAX then
		return false, "PartyFull"
	end
	table.insert(party.Members, userId)
	party.Searching = false -- a full party stops searching
	self._byUser[userId] = partyId
	return true, nil
end

-- Removes the player. Returns the party they left (nil if none) and whether it was disbanded (nobody left). The next member
-- of a party becomes its leader.
function Registry:Leave(userId: number): (Info?, boolean)
	local party = self:Of(userId)
	if party == nil then
		return nil, false
	end
	table.remove(party.Members, table.find(party.Members, userId))
	self._byUser[userId] = nil
	if #party.Members == 0 then
		self._byId[party.Id] = nil
		return party, true
	end
	if party.Leader == userId then
		party.Leader = party.Members[1]
	end
	party.Searching = false
	return party, false
end

return Party
