-- Lobby HUD sprite asset ids: the one place to swap HUD art.
-- Source PNGs: Assets/UI/new/lobby hud/export/HUD_<Name>.png, cut by tools/slice_lobby_hud.py (native sizes are in LobbyHud and in export/manifest.json).
-- Images must be owned by the experience's group (33284082): a user-owned image fails in-game with
-- "Requester does not have permission". An empty id renders blank; never guess an id.
-- Kept free of Vector2/Rect: the specs require this module headless.

return {
	-- Borderless glyphs still read by the menus (Roll, Bag, Play, Codes, Daily); the HUD's own tiles are Hud below.
	Icon = {
		Roll = "rbxassetid://88652498791402",
		Bag = "rbxassetid://109669445687992",
		Play = "rbxassetid://128965276160933",
		Codes = "rbxassetid://74109008812258",
		Daily = "rbxassetid://109962548987845",
	},
	Coin = "rbxassetid://132885018986924", -- Shared_Coin.png
	Gem = "rbxassetid://116462057129692", -- Shared_Gem.png
	-- HUD tiles (label baked in), deck slot frames, plus and gear: awaiting upload.
	-- Profile block (top left): uploaded from Assets/UI/new/lobby hud/profile/export (uploads.json). Rank emblems: RankSprites.
	Profile = {
		Ring = "rbxassetid://83813084924144", -- avatar ring
		BarLv = "rbxassetid://121159629861082", -- Lv + XP bar, angled right end
		BarDR = "rbxassetid://101442059445758", -- DR bar
		XpTrack = "rbxassetid://82345159933417", -- XP track pill
		XpFill = "rbxassetid://71155793075695", -- XP fill pill (clipped to the fraction)
	},
	Hud = {
		Shop = "rbxassetid://90341484257657", -- HUD_Shop.png
		Roll = "rbxassetid://139496074840525", -- HUD_Roll.png
		Bag = "rbxassetid://131991531775420", -- HUD_Bag.png
		Play = "rbxassetid://115238837794060", -- HUD_Play.png
		Codes = "rbxassetid://103679373841650", -- HUD_Codes.png
		Daily = "rbxassetid://96058128963367", -- HUD_Daily.png
		Quests = "rbxassetid://90259542489356", -- HUD_Quests.png
		Slot = "rbxassetid://96951884025689", -- HUD_Slot.png (dark fill, white rim)
		SlotGlow = "rbxassetid://133434805661862", -- HUD_SlotGlow.png (purple neon rim: hover)
		SlotGrey = "rbxassetid://86679428947492", -- HUD_SlotGrey.png (lighter grey: loading)
		Plus = "rbxassetid://107677699351348", -- HUD_Plus.png (empty slot)
		Gear = "rbxassetid://121271384774331", -- HUD_Gear.png
		Surrender = "rbxassetid://71435271035743", -- HUD_Surrender.png: the Gear button with a white flag (in-match surrender)
		-- In-match HUD (text-free sheet, native px, whole art, no slicing; keep aspect when scaling).
		GameBar = "rbxassetid://72468083657559", -- Game_StatusBar.png 660x74
		GameDivider = "rbxassetid://105844333790925", -- Game_StatusDivider.png 8x40
		HeartFull = "rbxassetid://81382167662841", -- Game_HeartFull.png 76x76
		HeartEmpty = "rbxassetid://133273395255758", -- Game_HeartEmpty.png 76x76
		UpgradeBlank = "rbxassetid://118016473787372", -- Game_UpgradeBlank.png 128x140
	},
	-- Dice without a thumbnail use the Roll icon tinted with their Display colour.
	Dice = {
		-- Die icons (Assets/UI/new/real items/dice), group-owned Image assets uploaded 2026-11-27 after an imagery review.
		Pebble = "rbxassetid://135904969023702",
		Needle = "rbxassetid://135068284103038",
		Hammer = "rbxassetid://70930565308909",
		Twinshot = "rbxassetid://75236915889150",
		Longshot = "rbxassetid://81127830635517",
		Chill = "rbxassetid://79909786684289",
		Spark = "rbxassetid://87104629975660",
		Emberstorm = "rbxassetid://77171467197718",
		Frost = "rbxassetid://80630435736762",
		Arc = "rbxassetid://107995570219714",
		Volley = "rbxassetid://97102582263061",
		Venom = "rbxassetid://113474545942246",
		Beacon = "rbxassetid://87648154774976",
		Mirror = "rbxassetid://74215214885027",
		Gravity = "rbxassetid://80124719678888",
		Chrono = "rbxassetid://129214275076990",
		Forge = "rbxassetid://138148256873388",
		Sunder = "rbxassetid://76270870873722",
		Astral = "rbxassetid://89553372434204",
		Dragon = "rbxassetid://127683488394440", -- Wyvern (S01); replaced 2026-11-28 (was 111461360208634)
		-- New die icons (Assets/Models/Dice/reference/v1.00 Release/dice top icon), group-owned Images uploaded 2026-11-28.
		Anvil = "rbxassetid://71589744927239",
		Wager = "rbxassetid://108192381959803",
		Shackle = "rbxassetid://121007426572896",
		Blast = "rbxassetid://139935929039560",
		Hex = "rbxassetid://73403861740861",
		Tithe = "rbxassetid://136578212636993",
		Reaper = "rbxassetid://122679224861717",
		Tether = "rbxassetid://95409458579446",
		Mint = "rbxassetid://91544791512086",
		Surge = "rbxassetid://95676427037648",
		Overgrowth = "rbxassetid://108130580309554",
		Nexus = "rbxassetid://114040469420316",
		Prism = "rbxassetid://102282060171002",
		Vault = "rbxassetid://108420706206452",
		Eclipse = "rbxassetid://71107419102179",
		Doomsday = "rbxassetid://91699551363466",
	},
	-- Boss portraits by variant (HUD "approaches" strip), group-owned Image assets uploaded 2026-11-24.
	Boss = {
		GoblinKing = "rbxthumb://type=Asset&id=96056308738131&w=256&h=256",
		CursedKing = "rbxthumb://type=Asset&id=135490538869758&w=256&h=256",
		CourtJester = "rbxthumb://type=Asset&id=140208999198089&w=256&h=256",
	},
	DieArt = {
		C01 = "Pebble",
		C02 = "Needle",
		C03 = "Hammer",
		C04 = "Twinshot",
		C05 = "Longshot",
		C06 = "Chill",
		C07 = "Spark",
		R01 = "Frost",
		R02 = "Arc",
		R03 = "Volley",
		R04 = "Venom",
		R05 = "Beacon",
		E01 = "Emberstorm",
		E02 = "Mirror",
		E03 = "Gravity",
		L01 = "Chrono",
		L02 = "Forge",
		L07 = "Sunder",
		M01 = "Astral",
		S01 = "Dragon",
		C08 = "Anvil",
		C09 = "Wager",
		C10 = "Shackle",
		C11 = "Blast",
		R06 = "Hex",
		R07 = "Tithe",
		E11 = "Reaper",
		E12 = "Tether",
		E13 = "Mint",
		E14 = "Surge",
		L08 = "Overgrowth",
		L09 = "Nexus",
		L10 = "Prism",
		L11 = "Vault",
		M02 = "Eclipse",
		S02 = "Doomsday",
	},
}
