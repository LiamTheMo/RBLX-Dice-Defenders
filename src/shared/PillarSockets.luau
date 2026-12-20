--!strict
-- Courtyard pavers for boss pillars (shared so the server weapon hit test can read them). Keep the first two Duel slots on the wider shoulders.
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

-- World 1 (Rift Dungeon): open floor inside Layout.WalkBounds (a player can reach every socket), clear of paths, props and the medallions.
local W1 = table.freeze({
	Solo = table.freeze({ row(Layout.ORIGIN, -28, 6, 28, -8, 28, 8) }),
	Coop = table.freeze({
		row(Layout.COOP_ORIGIN, -30, 14, -20, 14, -10, 14),
		row(Layout.COOP_ORIGIN, 10, 14, 20, 14, 30, 14),
	}),
	Duel = table.freeze({
		row(Layout.DUEL_ORIGIN, -40, 14, -28, 14, -16, 14),
		row(Layout.DUEL_ORIGIN, 16, 14, 28, 14, 40, 14),
	}),
})

local W2 = table.freeze({
	Solo = table.freeze({ row(Layout.ORIGIN, -20.3, -8.5, -20.3, -3.5, -20.3, 1.5) }),
	Coop = table.freeze({
		row(Layout.COOP_ORIGIN, 18.9, -5.6, 18.7, -11, 23.7, -4.5),
		row(Layout.COOP_ORIGIN, 17.7, 4.6, 17.25, 10.3, 18.5, 16.8),
	}),
	Duel = table.freeze({
		row(Layout.DUEL_ORIGIN, 22.9, -19.6, 22.7, -9.6, -15.9, -24.4),
		row(Layout.DUEL_ORIGIN, -23.6, 4.8, 23.3, 7, -22.05, 16.2),
	}),
})

-- Indexed by mode; follows Layout.World() (the server sets it around a weapon hit, the client per run).
return setmetatable({}, {
	__index = function(_, mode)
		return (if Layout.World() == 1 then W1 else W2)[mode]
	end,
})
