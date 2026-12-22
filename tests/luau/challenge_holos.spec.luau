-- ChallengeHoloLogic: the reward cells stay inside the panel, never overlap, and the badge follows done > coming soon > locked.
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Holos = require(Controllers.ChallengeHoloLogic)

test("reward cells fit the panel at every count a challenge can pay", function()
	for n = 1, 9 do
		local seen = {}
		for i = 1, n do
			local x, y = Holos.cellAt(i, n)
			expect(x >= Holos.PAD and x + Holos.CELL <= Holos.W - Holos.PAD, `cell {i} of {n} inside the sides`)
			expect(
				y >= Holos.CELLS_Y and y + Holos.CELL <= Holos.H - Holos.FOOT,
				`cell {i} of {n} above the bottom edge`
			)
			for _, s in seen do
				expect(
					math.abs(s[1] - x) >= Holos.CELL or math.abs(s[2] - y) >= Holos.CELL,
					`cell {i} of {n} clear of the others`
				)
			end
			table.insert(seen, { x, y })
		end
	end
end)

test("badge", function()
	expectEq(Holos.badge({ Soon = true, Locked = true }, { State = "Done" }), "DONE")
	expectEq(Holos.badge({ Soon = true, Locked = true }, { State = "Ready" }), "COMING SOON")
	expectEq(Holos.badge({ Soon = false, Locked = true }, { State = "Ready" }), "LOCKED")
	expectEq(Holos.badge({ Soon = false, Locked = false }, { State = "Ready" }), nil)
end)
