-- Paid random items: the dice a RandomDie offer can give (published in the Catalog for the odds popup) are exactly the dice
-- its draw can return, each once, so the displayed 1 / #pool odds are the real odds.

local Server = game:GetService("ServerScriptService").Server
local Shop = require(Server.Rules.Shop)
local DiceConfig = require(Server.Config.Dice)

test("RandomPool: non-empty, unique, only that rarity, sorted", function()
	local pool = Shop.RandomPool("Mythic")
	expect(#pool > 0, "has dice")
	local seen = {}
	for i, id in pool do
		expect(not seen[id], "unique " .. id)
		seen[id] = true
		expectEq(DiceConfig.Types[id].rarity, "Mythic", id .. " is Mythic")
		expect(i == 1 or pool[i - 1] < id, "sorted")
	end
end)

test("the random draw never leaves the published pool, and reaches all of it", function()
	local pool = Shop.RandomPool("Mythic")
	local inPool = {}
	for _, id in pool do
		inPool[id] = true
	end
	local reached = {}
	for _ = 1, 400 do
		local id = Shop.RandomDie("Mythic")
		expect(inPool[id], "drawn die is in the pool: " .. tostring(id))
		reached[id] = true
	end
	for _, id in pool do
		expect(reached[id], "pool die can be drawn: " .. id)
	end
end)
