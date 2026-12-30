-- King Gilga taken by the black water (RB14, raid "The Black Flood", kit GilgameshDrowned): the living king's chains, armory and vault in slate and silver. His
-- vault lets the river in: while it stands the water climbs the barge faster.
local Look = require(script.Parent.DrownedLook)

local hex = Color3.fromHex

return require(script.Parent.GilgameshFx).Build({
	name = "GilgameshDrownedFx",
	names = { Rampart = "SunkenWall", CedarAxe = "TarAxe", CityGate = "SunkenGate" },
	gold = hex("4FE8AE"),
	second = hex("8E7CD0"),
	pale = hex("E6FFF6"),
	deep = hex("1B1830"),
	rock = hex("3A3645"),
	last = hex("1E5A48"),
	texture = Look.texture,
	soak = Look.soak,
	pour = Look.pour(5, 6),
})
