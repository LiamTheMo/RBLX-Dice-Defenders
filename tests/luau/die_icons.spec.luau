-- Die icons (Sprites.Dice) cover all 36 dice with distinct group-image ids: a die can't silently keep a shared or blank old icon.
local Sprites = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Sprites)

test("every die has its own icon id", function()
	local seen, n = {}, 0
	for id, name in Sprites.DieArt do
		local img = Sprites.Dice[name]
		expect(type(img) == "string" and string.match(img, "^rbxassetid://%d+$") ~= nil, id .. " icon id")
		expect(not seen[img], id .. " icon unique")
		seen[img] = true
		n += 1
	end
	expectEq(n, 36, "36 dice have art")
end)
