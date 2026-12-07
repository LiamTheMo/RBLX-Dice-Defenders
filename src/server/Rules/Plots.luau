-- Plot registry: one server hosts several matches at once, each on its own plot (a slot, not a place in the world: the
-- match is simulated by the server and drawn only for its own players, so nobody else ever sees it).
--   Plots.new(capacity)            -> registry
--   :Open(players)                 -> room or nil (every plot busy). room = { plot, participants }; the players leave older rooms
--   :RoomOf(player)                -> room or nil
--   :Release(room)                 the match ended: its plot is free again (the room stays so the result can still show)
--   :Leave(player)                 drops the player; a room nobody is in any more is forgotten and its plot freed
--   :Busy() / :Free() / :Rooms()   plots in use / free, and a copy of every room
local Plots = {}
Plots.__index = Plots

function Plots.new(capacity: number)
	return setmetatable({ capacity = capacity, rooms = {}, roomOf = {} }, Plots)
end

function Plots:Busy(): number
	local n = 0
	for _, room in self.rooms do
		if room.held then
			n += 1
		end
	end
	return n
end

function Plots:Free(): number
	return self.capacity - self:Busy()
end

function Plots:Rooms()
	return table.clone(self.rooms)
end

function Plots:RoomOf(player)
	return self.roomOf[player]
end

function Plots:Leave(player)
	local room = self.roomOf[player]
	if room == nil then
		return
	end
	self.roomOf[player] = nil
	for _, other in room.participants do
		if self.roomOf[other] == room then
			return -- someone is still in it: it stays (the seat list is kept for the result card)
		end
	end
	room.held = false
	table.remove(self.rooms, table.find(self.rooms, room))
end

function Plots:Release(room)
	room.held = false
end

function Plots:Open(players)
	local taken = {}
	for _, room in self.rooms do
		if room.held then
			taken[room.plot] = true
		end
	end
	local plot
	for i = 1, self.capacity do
		if not taken[i] then
			plot = i
			break
		end
	end
	if plot == nil then
		return nil
	end
	for _, player in players do
		self:Leave(player)
	end
	local room = { plot = plot, participants = table.clone(players), held = true }
	table.insert(self.rooms, room)
	for _, player in players do
		self.roomOf[player] = room
	end
	return room
end

return Plots
