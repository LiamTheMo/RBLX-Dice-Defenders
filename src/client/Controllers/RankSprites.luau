-- Rank emblems (9 tiers: Bronze / Silver / Gold x I, II, III). Source PNGs: Assets/UI/new/lobby hud/profile/export/,
-- cut by tools/slice_profile_hud.py and uploaded to group 33284082 (ids in export/uploads.json). The one place rank art lives:
-- the 1v1 tab and the profile HUD both read it. Keys: "<Rank><Tier>", e.g. "Bronze2".
-- Kept free of Vector2/Rect so it stays headless-friendly; the views build the Vector2 from Size.

return {
	Bronze1 = { Image = "rbxassetid://92861716246398", W = 290, H = 342 }, -- RankBronze1
	Bronze2 = { Image = "rbxassetid://131867125612526", W = 294, H = 349 }, -- RankBronze2
	Bronze3 = { Image = "rbxassetid://118911266424651", W = 363, H = 353 }, -- RankBronze3
	Silver1 = { Image = "rbxassetid://92390204811663", W = 293, H = 345 }, -- RankSilver1
	Silver2 = { Image = "rbxassetid://136838532619443", W = 296, H = 350 }, -- RankSilver2
	Silver3 = { Image = "rbxassetid://125213398983409", W = 367, H = 356 }, -- RankSilver3
	Gold1 = { Image = "rbxassetid://81330003734808", W = 300, H = 356 }, -- RankGold1
	Gold2 = { Image = "rbxassetid://110188236294824", W = 305, H = 362 }, -- RankGold2
	Gold3 = { Image = "rbxassetid://139535992102887", W = 384, H = 369 }, -- RankGold3
}
