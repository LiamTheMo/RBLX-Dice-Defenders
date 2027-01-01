--!strict
-- Standing spots for boss pillars (shared so server and client agree on them).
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

-- Worlds 1 and 2 (Rift Dungeon, Infinite Rooms; the 1v1 slots stand between the two halls): open floor inside Layout.WalkBounds (a player can reach every socket), clear of paths, props and the medallions.
local W1 = table.freeze({
	Solo = table.freeze({ row(Layout.ORIGIN, -28, 6, 28, -8, 28, 8) }),
	Coop = table.freeze({
		row(Layout.COOP_ORIGIN, -30, 14, -20, 14, -10, 14),
		row(Layout.COOP_ORIGIN, 10, 14, 20, 14, 30, 14),
	}),
	Duel = table.freeze({
		row(Layout.DUEL_ORIGIN, -3, -9, -3, 0, -3, 9),
		row(Layout.DUEL_ORIGIN, 3, -9, 3, 0, 3, 9),
	}),
})

-- World 3 (Spiral Town): the left forecourt in Solo, the pavement below the boards in Co-op and Duel.
local W3 = table.freeze({
	Solo = table.freeze({ row(Layout.ORIGIN, -19.8, -9.8, -19.8, -5.2, -19.8, -0.6) }),
	Coop = W1.Coop,
	Duel = table.freeze({
		row(Layout.DUEL_ORIGIN, -38, 13, -28, 13, -18, 13),
		row(Layout.DUEL_ORIGIN, 18, 13, 28, 13, 38, 13),
	}),
})
-- World 4 (Cursed School): Solo's left yard, above the wide exit gate.
local W4 = table.freeze({
	Solo = table.freeze({ row(Layout.ORIGIN, -18, -9.2, -23, -9.2, -20.5, -4.6) }),
	Coop = W1.Coop,
	Duel = W3.Duel,
})
local SETS = { W1, W1, W3, W4, W4, W4 } -- 5, 6 = the raid maps, built on the same yard

-- Indexed by mode; follows Layout.World() (the client sets it per run).
return setmetatable({}, {
	__index = function(_, mode)
		return (SETS[Layout.World()] or W1)[mode]
	end,
})
