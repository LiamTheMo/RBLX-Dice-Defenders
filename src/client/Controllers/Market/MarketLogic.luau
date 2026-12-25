-- Pure layout of a market shop: rows (Meta.Market) -> headings and tiles, COLS to a line, a new line for every section.
local MarketLogic = {}

MarketLogic.TILE, MarketLogic.GAP, MarketLogic.COLS = 118, 16, 5
MarketLogic.HEAD, MarketLogic.LINE = 36, 168 -- a heading's height; a tile with its price below and the gap to the next line

-- -> { { Text, Y } }, { { X, Y } } (one per row, same order), total height. Rows of one section stand together in the list.
function MarketLogic.layout(rows: { any }): ({ any }, { any }, number)
	local heads, tiles, y, col, section = {}, {}, 0, 0, nil
	for i, row in rows do
		if row.Section ~= section then
			y += if section == nil then 0 else MarketLogic.LINE
			section, col = row.Section, 0
			table.insert(heads, { Text = section, Y = y })
			y += MarketLogic.HEAD
		elseif col == MarketLogic.COLS then
			y, col = y + MarketLogic.LINE, 0
		end
		tiles[i] = { X = col * (MarketLogic.TILE + MarketLogic.GAP), Y = y }
		col += 1
	end
	return heads, tiles, if #rows > 0 then y + MarketLogic.LINE else 0
end

return MarketLogic
