-- TenseLogic.BondPairs (drawn by Effects/BondFx): which bonds are complete on a board. Not covered (needs Studio): how the ribbon and the rings look.
local TenseLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.TenseLogic)

test("a bond needs both dice, counts once and works from either side", function()
	expectEq(next(TenseLogic.BondPairs({ [3] = { T = "L09", P = 1 }, [4] = { T = "L09", P = 2 } })), nil, "half a pair")
	local pairs = TenseLogic.BondPairs({
		[3] = { T = "L10", P = 1 },
		[7] = { T = "L09", P = 1 },
		[9] = { T = "L09", P = 4 },
		[12] = { T = "C01", P = 1 },
		[13] = false, -- an empty cell, as the State sends it
	})
	local n = 0
	for name, cells in pairs do
		n += 1
		expectEq(name, "L09L10")
		table.sort(cells)
		expectEq(`{cells[1]},{cells[2]}`, "3,7", "the first copy of each")
	end
	expectEq(n, 1)
end)
