-- Lobby follower dice: tiny copies of a player's first equipped dice that trail behind them in the lobby.
-- Pure numbers and strings (no Instances): slot layout, smoothing, LOD choice, and the attribute the server publishes.
-- The server sets Player attribute ATTRIBUTE from the already-validated profile.Deck (Services/LobbyDiceService); clients
-- can neither write it for others nor show dice the player does not own. Drawn by Controllers/LobbyFollowers.

local TradeRules = require(script.Parent.TradeRules)

local LobbyFollowerLogic = {}

LobbyFollowerLogic.ATTRIBUTE = "LobbyDice" -- "C01:Sharp3,R02,E03": die ids in deck slot order, each with its trait id if it has one
LobbyFollowerLogic.FOLLOWER_SLOTS = 3 -- default cap per player
LobbyFollowerLogic.MAX_SLOTS = 5 -- layout and deck limit (the Display All game pass lifts the cap to this, see Config/LobbyFollowers)
LobbyFollowerLogic.DIE_SIZE = 1 -- studs per side (the board die is 4)
LobbyFollowerLogic.RADIUS = 4.2 -- studs behind the root part
LobbyFollowerLogic.STEP_DEG = 38 -- arc spacing between neighbours
LobbyFollowerLogic.BASE_Y = -0.4 -- relative to the root part (owner: lower again; was 2.0, then 1.0)
LobbyFollowerLogic.SMOOTH_RATE = 6 -- 1/s; later slots lag a little more
LobbyFollowerLogic.SNAP_DISTANCE = 30 -- studs: a teleport snaps instead of gliding
LobbyFollowerLogic.FULL_RANGE = 60 -- beyond this a player's dice are hidden and not updated
LobbyFollowerLogic.FULL_PLAYERS = 6 -- nearest other players whose dice keep their effects
LobbyFollowerLogic.ICON_RISE = 1.3 -- studs the name floats above the die: clear of the crowns and hats of the idle props

export type Offset = { x: number, y: number, z: number } -- root-relative: +z is behind the character

-- Offsets for n dice (1..MAX_SLOTS) in slot order, left to right behind the character.
function LobbyFollowerLogic.slotOffsets(n: number): { Offset }
	n = math.clamp(math.floor(n), 0, LobbyFollowerLogic.MAX_SLOTS)
	local out = {}
	for i = 1, n do
		local norm = (i - (n + 1) / 2) -- -2..2 around the centre
		local a = math.rad(LobbyFollowerLogic.STEP_DEG) * norm
		local mid = if n > 1 then 1 - (norm / ((n - 1) / 2)) ^ 2 else 1 -- centre dice ride a little higher: a gentle arc
		table.insert(out, {
			x = math.sin(a) * LobbyFollowerLogic.RADIUS,
			y = LobbyFollowerLogic.BASE_Y + 0.4 * mid,
			z = math.cos(a) * LobbyFollowerLogic.RADIUS,
		})
	end
	return out
end

-- World target: yaw (radians, 0 = facing -Z) rotates the root-relative offset around the root position.
function LobbyFollowerLogic.worldTarget(
	rx: number,
	ry: number,
	rz: number,
	yaw: number,
	o: Offset
): (number, number, number)
	local c, s = math.cos(yaw), math.sin(yaw)
	return rx + o.x * c + o.z * s, ry + o.y, rz - o.x * s + o.z * c
end

-- Yaw of a look vector (facing -Z = 0).
function LobbyFollowerLogic.yawOf(lookX: number, lookZ: number): number
	return math.atan2(-lookX, -lookZ)
end

-- Exponential follow: the fraction of the gap closed this frame (slot index 1-based lags a bit more).
function LobbyFollowerLogic.alpha(dt: number, slot: number): number
	local rate = LobbyFollowerLogic.SMOOTH_RATE - 0.6 * (slot - 1)
	return 1 - math.exp(-rate * math.max(dt, 0))
end

function LobbyFollowerLogic.step(cur: number, target: number, dt: number, slot: number): number
	return cur + (target - cur) * LobbyFollowerLogic.alpha(dt, slot)
end

-- LOD: entries {dist, isLocal}; returns "full" (model, icon, idle effects), "lite" (model + icon) or "off" (hidden, not updated).
-- Local player always full; the nearest FULL_PLAYERS others inside FULL_RANGE are full unless lowQuality (then local only).
function LobbyFollowerLogic.lod(entries: { { dist: number, isLocal: boolean } }, lowQuality: boolean): { string }
	local order = {}
	for i = 1, #entries do
		order[i] = i
	end
	table.sort(order, function(a, b)
		return entries[a].dist < entries[b].dist
	end)
	local out, fullLeft = {}, if lowQuality then 0 else LobbyFollowerLogic.FULL_PLAYERS
	for _, i in order do
		local e = entries[i]
		if e.isLocal then
			out[i] = "full"
		elseif e.dist > LobbyFollowerLogic.FULL_RANGE then
			out[i] = "off"
		elseif fullLeft > 0 then
			fullLeft -= 1
			out[i] = "full"
		else
			out[i] = "lite"
		end
	end
	return out
end

-- Server: attribute string from a deck (slot order), keeping only dice the owner (a profile) has, at most cap.
function LobbyFollowerLogic.encode(deck: any, owner: any, cap: number): string
	local ids, owned = {}, owner.Dice
	if type(deck) == "table" and type(owned) == "table" then
		for i = 1, math.min(#deck, LobbyFollowerLogic.MAX_SLOTS) do
			local id = deck[i]
			if #ids >= cap then
				break
			end
			if type(id) == "string" and type(owned[id]) == "table" then
				local trait = owned[id].Trait
				local mark = if TradeRules.Look(owner, id) then "*" else ""
				table.insert(ids, mark .. (if type(trait) == "string" and trait ~= "" then `{id}:{trait}` else id))
			end
		end
	end
	return table.concat(ids, ",")
end

-- Client: attribute value -> distinct id list (<= MAX_SLOTS), { [die id] = trait id } and { [die id] = true } for Shiny ones ("*C01"); garbage gives {}.
function LobbyFollowerLogic.parse(value: any): ({ string }, { [string]: string }, { [string]: boolean })
	local out, traits, shiny, seen = {}, {}, {}, {}
	if type(value) ~= "string" or #value > 128 then
		return out, traits, shiny
	end
	for entry in string.gmatch(value, "[^,]+") do
		local mark, id, trait = string.match(entry, "^(%*?)([^:]+):?(.*)$")
		id = id or ""
		if #out >= LobbyFollowerLogic.MAX_SLOTS then
			break
		end
		if id ~= "" and #id <= 8 and not seen[id] then
			seen[id] = true
			table.insert(out, id)
			if trait ~= "" then
				traits[id] = trait
			end
			if mark == "*" then
				shiny[id] = true
			end
		end
	end
	return out, traits, shiny
end

return LobbyFollowerLogic
