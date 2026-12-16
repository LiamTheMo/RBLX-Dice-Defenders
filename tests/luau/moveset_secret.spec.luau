-- Secret dice S01 Abductor / S02 Ruinshrine (docs/DICE_ROSTER_V3.md): the old Secret movesets belonged to dice that were retired with the
-- v22 roster, so their specs went with them. The new movesets land with their own agent; until then both stay on the placeholder.
local Server = game:GetService("ServerScriptService").Server
local Dice = require(Server.Config.Dice)
local Data = require(Server.Config.Movesets)

test("S01 and S02 exist as Secret dice with no moveset yet", function()
	for _, id in { "S01", "S02" } do
		expectEq(Dice.Types[id].rarity, "Secret", id)
		expectEq(Data[id], nil, id .. " has no moveset until the Secret movesets are written")
	end
end)
