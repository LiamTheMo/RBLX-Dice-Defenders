-- Retired infinite-mode milestone IDs are kept only to preserve saved claim flags.
local legacy, legacyFrost = {}, {}
for wave = 10, 100, 10 do
	table.insert(legacy, table.freeze({ Id = "P" .. wave }))
	table.insert(legacyFrost, table.freeze({ Id = "F" .. wave }))
end

return table.freeze({
	List = table.freeze({}),
	Frost = table.freeze({}),
	ById = table.freeze({}),
	LegacyList = table.freeze(legacy),
	LegacyFrost = table.freeze(legacyFrost),
})
