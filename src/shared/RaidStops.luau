-- The travelling raids (docs/EVENT_URUK.md 4 and 5): what every stop of the wagon and of the barge looks like for the rules. Shape = its roads
-- (Shared/RaidRoads, drawn by the same Python the grounds are painted from), Name = shown on arrival. The map models are
-- ReplicatedStorage.Maps.World7/8.<mode>.Stops.<stop id>. Pure; read by the server (Rules/RaidFight, Rules/Match) and the client.
local Roads = require(script.Parent.RaidRoads)

local RaidStops = {}

export type Stop = { Shape: string, Name: string }

RaidStops.List = table.freeze({
	Forest = table.freeze({ Shape = "Twin", Name = "THE CEDAR FOREST" }),
	Market = table.freeze({ Shape = "Long", Name = "THE RIVER MARKET" }),
	Fields = table.freeze({ Shape = "Three", Name = "THE PALM FIELDS" }),
	Gate = table.freeze({ Shape = "Cross", Name = "THE CITY GATES" }),
	Temple = table.freeze({ Shape = "Ring", Name = "THE HIGH TEMPLE" }),
	Street = table.freeze({ Shape = "Twin", Name = "THE DROWNED STREET" }),
	Canal = table.freeze({ Shape = "Long", Name = "THE BLACK CANAL" }),
	Lamps = table.freeze({ Shape = "Three", Name = "THE FIELD OF LAMPS" }),
	Hall = table.freeze({ Shape = "Ring", Name = "THE LAST HALL" }),
}) :: { [string]: Stop }

local COLS, ROWS = 5, 3
-- Which cells stand beside a side of the board.
local BESIDE: { [string]: (number, number) -> boolean } = {
	L = function(col)
		return col <= 2
	end,
	R = function(col)
		return col >= 4
	end,
	B = function(_, row)
		return row == 1
	end,
	F = function(_, row)
		return row == 3
	end,
}

-- "Solo/Twin/1": the name one road goes by in enemy records (Arena) and in Shared/Layout.
function RaidStops.Key(mode: string, shape: string, road: number): string
	return `{mode}/{shape}/{road}`
end

function RaidStops.Roads(mode: string, shape: string): { any }
	return Roads[shape][mode]
end

-- The side of seat `seat`'s board that runs beside the road at `share` (0 to 1) of its length; nil: it does not pass that board.
function RaidStops.Side(road: any, share: number, seat: number): string?
	for _, part in road.Sides do
		if share <= part[1] then
			return part[seat + 1] or nil
		end
	end
	local last = road.Sides[#road.Sides]
	return last[seat + 1] or nil
end

-- guards[shape][mode][seat][cell] = { [side] = true }, or false for a cell beside no road: it reaches every road, but no boss.
local guards = {}
for shape, modes in Roads do
	guards[shape] = {}
	for mode, roads in modes do
		guards[shape][mode] = {}
		for seat = 1, if mode == "Coop" then 2 else 1 do
			local sides, cells = {}, {}
			for _, road in roads do
				for _, part in road.Sides do
					if part[seat + 1] then
						sides[part[seat + 1]] = true
					end
				end
			end
			for cell = 1, COLS * ROWS do
				local col, row = (cell - 1) % COLS + 1, (cell - 1) // COLS + 1
				local mine = {}
				for side in sides do
					if BESIDE[side](col, row) then
						mine[side] = true
					end
				end
				cells[cell] = if next(mine) then table.freeze(mine) else false
			end
			guards[shape][mode][seat] = table.freeze(cells)
		end
	end
end

-- The sides a cell guards; false = it stands in the middle.
function RaidStops.Guard(mode: string, shape: string, seat: number, cell: number): { [string]: boolean } | false
	return guards[shape][mode][seat][cell]
end

-- Whether the die on a cell reaches something at `side` of its board (nil: beyond it). A boss is reached from beside him only.
function RaidStops.Reaches(guard: { [string]: boolean } | false, side: string?, boss: boolean?): boolean
	if side == nil then
		return false
	end
	return if guard then guard[side] == true else not boss
end

return table.freeze(RaidStops)
