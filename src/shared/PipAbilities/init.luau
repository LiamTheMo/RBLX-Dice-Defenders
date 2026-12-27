-- The ability rows of every die (Shared/PipText builds them from Shared/Movesets), made once. Client and server may require it.
local Movesets = require(script.Parent.Movesets)
local PipText = require(script.Parent.PipText)

local PipAbilities = {}

local ROWS = {}
for id, def in Movesets.Dice do
	ROWS[id] = PipText.rows(def)
end

-- Rows of one die: { { Key, Label ("SKILL"), Name?, Text, Aoe } ... }, or nil for an unknown id.
function PipAbilities.rows(id: string): { any }?
	return ROWS[id]
end

return PipAbilities
