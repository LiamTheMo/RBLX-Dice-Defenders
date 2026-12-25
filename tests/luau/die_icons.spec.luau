-- Die icons (Sprites.Dice) with art have distinct group-image ids: a die can't silently keep a shared or blank old icon. Every die has art; the tinted Roll glyph is only the fallback for a die with no DieArt row.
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
	expectEq(n, 77, "all 77 dice have art")
end)
