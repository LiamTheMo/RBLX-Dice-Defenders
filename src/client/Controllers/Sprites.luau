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
		Worlds = "rbxassetid://87758081918918", -- Play_WorldsIcon.png (Play menu WORLDS tab)
	},
	-- Lobby menu cell icons (LobbyHud cell): paste your own ids; "" shows a lettered placeholder.
	HudIcon = {
		Shop = "rbxassetid://125289299659936",
		Bag = "rbxassetid://75591026231119",
		Play = "rbxassetid://100183238680091",
		Roll = "rbxassetid://105066497016412",
		Quests = "rbxassetid://107064000719974",
		Profile = "rbxassetid://128256374862464",
		Guide = "rbxassetid://127901610537534",
		Codes = "rbxassetid://84522259260042",
		Daily = "rbxassetid://138272009659877",
	},
	-- The lobby's top-right bar (LobbyHud): event timer, player list, update notes, settings.
	TopBar = {
		Timer = "rbxassetid://92866825110217",
		Players = "rbxassetid://85506819751407",
		Megaphone = "rbxassetid://101953804328070",
		Settings = "rbxassetid://129646172601705",
	},
	-- World holograms over the Play portal and the Roll station (LobbyBeacons): Assets/UI/new/lobby hud/{lobby,roll} hologram.png, uploaded 2026-12-08.
	Beacon = {
		Play = "rbxassetid://82384461859693",
		Roll = "rbxassetid://86416212219395",
		Trait = "rbxassetid://113811641609386",
	},
	Loading = "rbxassetid://112565623237415", -- loading screen picture: Assets/UI/new/loading menu/loading screen.png
	Coin = "rbxassetid://132885018986924", -- Shared_Coin.png
	Gem = "rbxassetid://116462057129692", -- Shared_Gem.png
	TraitCrystal = "rbxassetid://100050969314234", -- Assets/UI/new/icons/currency/Trait Crystal.png
	-- Wave-kind skulls (same skull size in all three): Assets/UI/new/game hud/export/Wave_*.png, uploaded by tools/upload_wave_icons.py.
	Wave = {
		Regular = "rbxassetid://126379185361082",
		Elite = "rbxassetid://138985054296637", -- the mini-boss (Brute) wave
		Boss = "rbxassetid://116635587781673",
	},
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
		Surrender = "rbxassetid://90304780976944", -- Assets/UI/icons/hud/SurrenderFlag.png (in-match surrender flag), uploaded 2026-12-11
		-- In-match HUD (text-free sheet, native px, whole art, no slicing; keep aspect when scaling).
		GameBar = "rbxassetid://72468083657559", -- Game_StatusBar.png 660x74
		GameDivider = "rbxassetid://105844333790925", -- Game_StatusDivider.png 8x40
		HeartFull = "rbxassetid://81382167662841", -- Game_HeartFull.png 76x76
		HeartEmpty = "rbxassetid://133273395255758", -- Game_HeartEmpty.png 76x76
		UpgradeBlank = "rbxassetid://118016473787372", -- Game_UpgradeBlank.png 128x140
	},
	-- Dice without a thumbnail use the Roll icon tinted with their Display colour.
	-- Dice icons v2 (Assets/UI/icons/dice/_v2, anime reskin), group-owned Images uploaded 2026-12-15, all Approved.
	-- Keys stay the old art names that DieArt maps to; DicePrevious below holds the former icons (revert: swap the two tables).
	Dice = {
		Pebble = "rbxassetid://89906646138037", -- C01 Mana Shard
		Needle = "rbxassetid://107876251419052", -- C02 Rift Dagger
		Hammer = "rbxassetid://96764801273812", -- C03 Gate Maul
		Twinshot = "rbxassetid://108600692017065", -- C04 Twin Fang
		Longshot = "rbxassetid://113234961245441", -- C05 Hunter Bow
		Chill = "rbxassetid://107159889005716", -- C06 Tide Form
		Spark = "rbxassetid://79985055255814", -- C07 Bolt Form
		Anvil = "rbxassetid://112641786064189", -- C08 Lucky Shoe
		Wager = "rbxassetid://78753939523500", -- C09 Fate Charm
		Shackle = "rbxassetid://119565746932570", -- C10 Spirit Rope
		Blast = "rbxassetid://91755261137025", -- C11 Ember Burst
		Emberstorm = "rbxassetid://127219906838691", -- E01 Blaze Form
		Mirror = "rbxassetid://75241670675178", -- E02 Shade Twin
		Gravity = "rbxassetid://136189404600323", -- E03 Psi Orbit
		Reaper = "rbxassetid://126932854801998", -- E11 Soul Scythe
		Tether = "rbxassetid://103218356598880", -- E12 Spirit Knot
		Mint = "rbxassetid://108241477213958", -- E13 Curse Coin
		Surge = "rbxassetid://87054272424711", -- E14 Psi Zap
		Chrono = "rbxassetid://73182209252798", -- L01 Time Seal
		Forge = "rbxassetid://123866163238616", -- L02 Spiral Gear
		Meridian = "rbxassetid://89627503101080", -- L03 Beam Line
		Pillar = "rbxassetid://114330905135815", -- L04 Sky Spire
		Mosaic = "rbxassetid://118162586395232", -- L05 Rune Grid
		Pantheon = "rbxassetid://136492087840954", -- L06 Shrine Gate
		Sunder = "rbxassetid://113443453022109", -- L07 Rank Break
		Overgrowth = "rbxassetid://101254445189838", -- L08 Bamboo
		Nexus = "rbxassetid://103508434820839", -- L09 Orb Web
		Prism = "rbxassetid://79291127719954", -- L10 Dusk Prism
		Vault = "rbxassetid://110528156901314", -- L11 Gate Vault
		Astral = "rbxassetid://96819771598637", -- M01 Twin Void
		Eclipse = "rbxassetid://128487641625466", -- M02 Dome Veil
		Gavel = "rbxassetid://71197231392414", -- M03 Oath Chain
		Harlequin = "rbxassetid://130451947961055", -- M04 Trick Mask
		Marauder = "rbxassetid://122508301803110", -- M05 Hex Cleaver
		Frost = "rbxassetid://124787020148500", -- R01 Mist Veil
		Arc = "rbxassetid://127027137356240", -- R02 Moon Slash
		Volley = "rbxassetid://87025579436781", -- R03 Gale Cut
		Venom = "rbxassetid://136118124407394", -- R04 Wisteria
		Beacon = "rbxassetid://117083741846598", -- R05 Lantern
		Hex = "rbxassetid://133355846186794", -- R06 Rank Mark
		Tithe = "rbxassetid://106138280351258", -- R07 Loot Pouch
		Dragon = "rbxassetid://97458591856036", -- S01 Dawn Form
		Doomsday = "rbxassetid://105748637714047", -- S02 Doom Crown
	},
	DicePrevious = {
		-- Die icons (Assets/UI/new/real items/dice), group-owned Image assets uploaded 2026-11-27 after an imagery review.
		Pebble = "rbxassetid://121655489456322",
		Needle = "rbxassetid://99630575561018",
		Hammer = "rbxassetid://88826910378432",
		Twinshot = "rbxassetid://96649025203369",
		Longshot = "rbxassetid://91078322084884",
		Chill = "rbxassetid://102910639114106",
		Spark = "rbxassetid://74718684101696",
		Emberstorm = "rbxassetid://83435095919265",
		Frost = "rbxassetid://73085727478775",
		Arc = "rbxassetid://108779957447214",
		Volley = "rbxassetid://91406940881602",
		Venom = "rbxassetid://128060362837884",
		Beacon = "rbxassetid://102100012993419",
		Mirror = "rbxassetid://109485211892314",
		Gravity = "rbxassetid://102524671156082",
		Chrono = "rbxassetid://79993192825711",
		Forge = "rbxassetid://107137343829400",
		Sunder = "rbxassetid://102737465642805",
		Astral = "rbxassetid://72421605523441",
		Dragon = "rbxassetid://79424302978046", -- Wyvern (S01); replaced 2026-11-28 (was 111461360208634)
		-- New die icons (Assets/Models/Dice/reference/v1.00 Release/dice top icon), group-owned Images uploaded 2026-11-28.
		Anvil = "rbxassetid://132384282232669",
		Wager = "rbxassetid://85798126631582",
		Shackle = "rbxassetid://137387612157967",
		Blast = "rbxassetid://125736630903340",
		Hex = "rbxassetid://123010422424406",
		Tithe = "rbxassetid://122681526885217",
		Reaper = "rbxassetid://116928186300076",
		Tether = "rbxassetid://95883465602288",
		Mint = "rbxassetid://110217422272850",
		Surge = "rbxassetid://100255479064542",
		Overgrowth = "rbxassetid://124736580342565",
		Nexus = "rbxassetid://82172056773906",
		Prism = "rbxassetid://117515545478418",
		Vault = "rbxassetid://101912686463441",
		Eclipse = "rbxassetid://106330655348812",
		Doomsday = "rbxassetid://112995193053294",
		Meridian = "rbxassetid://110989557628869",
		Pillar = "rbxassetid://81842567682353",
		Mosaic = "rbxassetid://116992755642502",
		Pantheon = "rbxassetid://97677197854907",
		Gavel = "rbxassetid://84457988166520",
		Harlequin = "rbxassetid://114854528184522",
		Marauder = "rbxassetid://104970779323550",
	},
	-- Boss portraits by variant (HUD "approaches" strip), group-owned Image assets uploaded 2026-11-24.
	Boss = {
		GoblinKing = "rbxthumb://type=Asset&id=96056308738131&w=256&h=256",
		CursedKing = "rbxthumb://type=Asset&id=135490538869758&w=256&h=256",
		CourtJester = "rbxthumb://type=Asset&id=140208999198089&w=256&h=256",
	},
	-- Per-art size nudge for the lobby deck tiles: the art is drawn smaller inside its export than the others (1 = default).
	DiceScale = {}, -- (Sunder's nudge went into its enlarged export)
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
		L03 = "Meridian",
		L04 = "Pillar",
		L05 = "Mosaic",
		L06 = "Pantheon",
		M03 = "Gavel",
		M04 = "Harlequin",
		M05 = "Marauder",
	},
}
