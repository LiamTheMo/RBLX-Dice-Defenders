--!strict
-- Co-op popup / invite toast logic: pure, no Instances. The views draw what these return; the server owns every rule.

local CoopLogic = {}

CoopLogic.MAX = 2 -- Rules/Party.MAX
CoopLogic.INVITE_COOLDOWN = 3 -- seconds the INVITE button reads "Invited"

-- Which popup page the snapshot calls for: "Menu" (no party), "Searching" (a lone leader waiting for a random partner), "Party".
function CoopLogic.page(snap: any): "Menu" | "Searching" | "Party"
	local party = snap and snap.Party
	if type(party) ~= "table" then
		return "Menu"
	end
	if party.Searching == true and #(party.Members or {}) < 2 then
		return "Searching"
	end
	return "Party"
end

-- Members as rows: { UserId, Name, Leader }.
function CoopLogic.members(snap: any): { { UserId: number, Name: string, Leader: boolean } }
	local out = {}
	local party = snap and snap.Party
	for _, m in (if type(party) == "table" and type(party.Members) == "table" then party.Members else {}) :: { any } do
		table.insert(out, {
			UserId = m.UserId,
			Name = tostring(m.Name),
			Leader = m.UserId == party.Leader,
		})
	end
	return out
end

-- The snapshot fields the popup draws: a changed key re-renders it.
function CoopLogic.key(snap: any): string
	if not snap then
		return ""
	end
	local parts = { tostring(snap.CanParty) }
	local party = snap.Party
	if type(party) == "table" then
		table.insert(parts, `{party.Code}|{party.Leader}|{party.Searching == true}`)
		for _, m in CoopLogic.members(snap) do
			table.insert(parts, tostring(m.UserId))
		end
	end
	return table.concat(parts, ";")
end

-- What the Play menu shows of your team. On = parties work here; Need = what still locks Co-op (UnlockDefs.Need); Members = the party, or you
-- alone; Hold = why this player's START is off (only the leader starts); Key = redraw when it changes.
function CoopLogic.team(snap: any, myId: number, myName: string?, need: string?)
	local members = CoopLogic.members(snap)
	if #members == 0 then
		members = { { UserId = myId, Name = myName or "", Leader = true } }
	end
	local party = snap and snap.Party
	local hold, keys = nil, {}
	for _, m in members do
		if m.UserId == myId and not m.Leader then
			hold = "WAITING FOR THE LEADER"
		end
		table.insert(keys, `{m.UserId}{m.Leader}`)
	end
	local out: any = {
		On = snap ~= nil and snap.CanParty ~= false,
		Need = need,
		Members = members,
		Size = #members,
		Max = CoopLogic.MAX,
		Searching = CoopLogic.page(snap) == "Searching" and party ~= nil,
		Hold = hold,
	}
	out.Key = `{table.concat(keys, ",")}|{out.On}|{out.Searching}|{need or ""}`
	return out
end

-- Seconds of a search as "0:07".
function CoopLogic.clock(seconds: number): string
	local t = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", t // 60, t % 60)
end

-- A party of two where nobody was two a moment ago: a random match just formed.
function CoopLogic.formed(before: number, snap: any): boolean
	return before < 2 and #CoopLogic.members(snap) == 2
end

-- Players you may invite: everyone but you and your party, friends (isFriend[userId] == true) first, each group sorted by name.
-- players = { {UserId, Name} }.
function CoopLogic.friends(
	players: { { UserId: number, Name: string } },
	localId: number,
	isFriend: { [number]: boolean },
	inParty: { [number]: boolean }?
)
	local out = {}
	for _, p in players do
		if p.UserId ~= localId and not (inParty and inParty[p.UserId]) then
			table.insert(out, p)
		end
	end
	table.sort(out, function(a, b)
		local fa, fb = isFriend[a.UserId] == true, isFriend[b.UserId] == true
		if fa ~= fb then
			return fa
		end
		return string.lower(a.Name) < string.lower(b.Name)
	end)
	return out
end

-- True while the invited-at stamp is inside the cooldown.
function CoopLogic.invitedRecently(at: number?, now: number): boolean
	return at ~= nil and now - at < CoopLogic.INVITE_COOLDOWN
end

-- A CoopInvite payload as a clean record, or nil.
function CoopLogic.cleanInvite(p: any): { FromUserId: number, FromName: string, Seconds: number }?
	if
		type(p) ~= "table"
		or type(p.FromUserId) ~= "number"
		or type(p.FromName) ~= "string"
		or #p.FromName > 40
		or type(p.Seconds) ~= "number"
		or p.Seconds ~= p.Seconds
	then
		return nil
	end
	return { FromUserId = p.FromUserId, FromName = p.FromName, Seconds = math.clamp(p.Seconds, 1, 60) }
end

-- Invites are ignored while a match plays.
function CoopLogic.inviteBlocked(snap: any): boolean
	local phase = snap and snap.Phase
	return phase ~= nil and phase ~= "Lobby" and phase ~= "Ended"
end

-- A full team can take no invite: the card would only cover the LEAVE TEAM button.
function CoopLogic.teamFull(snap: any): boolean
	local party = snap and snap.Party
	return party ~= nil and party.Members ~= nil and #party.Members >= CoopLogic.MAX
end

-- Pending invites, shown one at a time. One entry per inviter (a newer one replaces the queued older one).
local Queue = {}
Queue.__index = Queue

function CoopLogic.queue()
	return setmetatable({ _items = {} }, Queue)
end

function Queue:push(invite)
	for i, q in self._items do
		if q.FromUserId == invite.FromUserId then
			self._items[i] = invite
			return
		end
	end
	table.insert(self._items, invite)
end

function Queue:pop()
	return table.remove(self._items, 1)
end

function Queue:size(): number
	return #self._items
end

function Queue:clear()
	table.clear(self._items)
end

-- Countdown bar fraction left (1 -> 0).
function CoopLogic.fractionLeft(startedAt: number, seconds: number, now: number): number
	return math.clamp(1 - (now - startedAt) / math.max(seconds, 0.001), 0, 1)
end

return CoopLogic
