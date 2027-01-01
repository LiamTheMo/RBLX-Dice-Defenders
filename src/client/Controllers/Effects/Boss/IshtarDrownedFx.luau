-- Ashtara taken by the black water (RB15, raid "The Black Flood", kit IshtarDrowned): the same veils and stars, gone pale. While her pale star burns no merge
-- bails water out of the barge.
local Look = require(script.Parent.DrownedLook)

local hex = Color3.fromHex

return require(script.Parent.IshtarFx).Build({
	name = "IshtarDrownedFx",
	names = { VeilDance = "Undertow", FallingStars = "DrownedStars", MorningStar = "PaleStar" },
	gold = hex("4FE8AE"),
	rose = hex("C4567A"),
	teal = hex("2FE39A"),
	pale = hex("E6FFF6"),
	deep = hex("1B1830"),
	rock = hex("8C8D99"),
	last = hex("4D1A2C"),
	spark = hex("1E5A48"),
	tar = true,
	texture = Look.texture,
	soak = Look.soak,
	pour = Look.pour(8, 1),
})
