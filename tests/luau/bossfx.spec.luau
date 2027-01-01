-- BossFxData: particle counts shrink on phones and vanish in reduced motion; pillar sockets are exclusive per seat.

local Data = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.BossFxData)

test("counts: full, half on Low, none when reduced", function()
	expectEq(Data.Count(10, false, false), 10, "full")
	expectEq(Data.Count(9, true, false), 5, "low")
	expectEq(Data.Count(10, false, true), 0, "reduced")
	expectEq(Data.Count(10, true, true), 0, "reduced beats low")
end)

test("three pillar sockets per seat", function()
	for arena, count in { Solo = 1, Coop = 2, Duel = 2 } do
		for seat = 1, count do
			for i = 1, 3 do
				expect(Data.Socket(arena, seat, i) ~= nil, "socket")
			end
			expectEq(Data.Socket(arena, seat, 4), nil, "cap")
		end
	end
end)
