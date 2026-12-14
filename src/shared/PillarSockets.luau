--!strict
-- World 2 courtyard pavers (shared so the server weapon hit test can read them). Keep the first two Duel slots on the wider shoulders.
-- Effects fit a radius of 2 studs in Solo and Coop, 1.8 / 1.8 / 1.1 in Duel.
local Layout = require(script.Parent.Layout)

local function row(origin: Vector3, x1: number, z1: number, x2: number, z2: number, x3: number, z3: number)
	local floor = origin + Vector3.new(0, 2.5, 0)
	return table.freeze({
		floor + Vector3.new(x1, 0, z1),
		floor + Vector3.new(x2, 0, z2),
		floor + Vector3.new(x3, 0, z3),
	})
end

return table.freeze({
	Solo = table.freeze({ row(Layout.ORIGIN, -9.1, 12, 0, 11.2, 10.3, 12) }),
	Coop = table.freeze({
		row(Layout.COOP_ORIGIN, 18.9, -5.6, 18.7, -11, 23.7, -4.5),
		row(Layout.COOP_ORIGIN, 17.7, 4.6, 17.25, 10.3, 18.5, 16.8),
	}),
	Duel = table.freeze({
		row(Layout.DUEL_ORIGIN, 22.9, -19.6, 22.7, -9.6, -15.9, -24.4),
		row(Layout.DUEL_ORIGIN, -24.3, 4.8, 23.3, 7, -22.05, 16.2),
	}),
})
