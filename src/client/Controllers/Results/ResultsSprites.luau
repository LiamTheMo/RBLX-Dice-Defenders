-- Results menu sprite asset ids: the one place to swap Results art.
-- Source PNGs: Assets/UI/new/result menus/export/Results_<Name>.png (sizes from manifest.json).
-- Images are owned by the experience's group (33284082); user-owned images fail in-game.

local PlaySprites = require(script.Parent.Parent.Play.PlaySprites)
local QuestSprites = require(script.Parent.Parent.QuestLog.QuestSprites)
local RollSprites = require(script.Parent.Parent.Roll.RollSprites)

local Results = {
	CrestShieldDie = { Image = "rbxassetid://136895909006505", Size = Vector2.new(229, 253) }, -- Results_CrestShieldDie.png
	ShieldCube = { Image = "rbxassetid://125884155005926", Size = Vector2.new(174, 244) }, -- Results_ShieldCube.png
	Skull = { Image = "rbxassetid://91740360066715", Size = Vector2.new(199, 215) }, -- Results_Skull.png
	TrophyGold = { Image = "rbxassetid://112542137478480", Size = Vector2.new(266, 199) }, -- Results_TrophyGold.png
}

Results.XpStar = QuestSprites.BadgeXp -- the one XP icon (the Play menu reward cell's star and laurels)
Results.Star = RollSprites.StarCommon -- a stage star, tinted gold or dark
Results.Crown = PlaySprites.Crown
Results.Trophy = PlaySprites.Trophy
Results.Stopwatch = QuestSprites.Stopwatch

return Results
