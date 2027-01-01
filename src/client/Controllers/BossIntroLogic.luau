-- Who the boss banner names (BossIntro draws it; boss_intro.spec covers this): a boss by his look in this world, with the line under his name.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Bosses = require(Shared:WaitForChild("Bosses"))
local Worlds = require(Shared:WaitForChild("Worlds"))

local BossIntroLogic = {}

-- By model name (Shared/Worlds), the same key as the portraits.
BossIntroLogic.Lines = table.freeze({
	KingAnt = "Ruler of the Hive",
	MageOrc = "Singer of the Heavy Hymn",
	CrimsonKnight = "The Blade in Red",
	CrescentLord = "Reaper of the Crescent Moon",
	DrumbeatFiend = "Fists Like Thunder",
	MountainSerpent = "Serpent of Seven Colors",
	HighwayHag = "Faster Than Your Fear",
	CrimsonAcrobat = "The Show Never Ends",
	VoidSeer = "Your End, Already Seen",
	AbyssalTide = "The Sea Comes to School",
	BriarSentinel = "Guardian of Thorns",
	SeamShifter = "Tailor of Souls",
	HexEmperor = "Ruler of All Hexes",
	HighRoller = "The House Always Wins",
	GrandMagistrate = "Court Is in Session",
	StormSovereign = "Lightning Bows to This Crown",
	CedarKeeper = "Keeper of the Cedar Forest",
	ScorpionGuard = "Warden of the Sun Gate",
	HeavenBull = "The Bull of Heaven",
	BlackFerryman = "No One Crosses Twice",
	Ereshkigal = "Queen of the World Below",
	Gilgamesh = "The Golden King of Uruk",
	Ishtar = "Star of Love and War",
	Enkidu = "Born of Clay and Wild Wind",
	GilgameshDrowned = "The King the Flood Kept",
	IshtarDrowned = "The Star Under the Sea",
})

-- { Name, Line, Color, Model } or nil for a boss nobody knows.
function BossIntroLogic.Who(variant: string, world: number?): { [string]: any }?
	local info = Bosses.Info[variant]
	local place = Worlds.Info[world or 1]
	local look = place and place.ById[place.BossLook[variant]]
	local model = if look then look.Model elseif info then info.Portrait else nil
	if model == nil then
		return nil
	end
	return {
		Name = if look then look.Name else info.Name,
		Line = BossIntroLogic.Lines[model],
		Color = if look then look.Color else info.Color,
		Model = model,
	}
end

return BossIntroLogic
