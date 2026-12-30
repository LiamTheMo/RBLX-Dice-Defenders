-- The drowned Ashtara moves like the living one: her clips under the names of the drowned abilities.
return require(script.Parent.Parent.BossClipLogic).Kin(
	require(script.Parent.Ishtar),
	"IshtarDrowned",
	{ VeilDance = "Undertow", FallingStars = "DrownedStars", MorningStar = "PaleStar" }
)
