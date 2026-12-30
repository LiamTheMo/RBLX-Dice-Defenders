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
		Areas = "rbxassetid://124393405410742", -- Menu_Areas.png
		Index = "rbxassetid://117950539241987", -- Menu_Index.png
		Pass = "rbxassetid://74449366471591", -- Menu_Pass.png
	},
	-- The lobby's top-right bar (LobbyHud): event timer, player list, update notes, settings.
	TopBar = {
		Timer = "rbxassetid://92866825110217",
		Players = "rbxassetid://85506819751407",
		Megaphone = "rbxassetid://101953804328070",
		Settings = "rbxassetid://129646172601705",
	},
	Landmark = "rbxassetid://108070100537347", -- the pin over every lobby area (LobbyBeacons tints it): Assets/UI/icons/hologram/landmark_tint.png
	Loading = "rbxassetid://123459713943762", -- loading screen picture: the lobby from LoadingScreen LOBBY_VIEW
	Coin = "rbxassetid://132885018986924", -- Shared_Coin.png
	Gem = "rbxassetid://116462057129692", -- Shared_Gem.png
	TraitCrystal = "rbxassetid://100050969314234", -- Assets/UI/new/icons/currency/Trait Crystal.png
	RaidToken = "rbxassetid://97211708839135", -- Assets/UI/icons/currency/Raid Token.png
	Lapis = "rbxassetid://106227117102354", -- Assets/UI/icons/currency/Lapis.png (event currency)
	Stat = { -- a die's combat stats (Bag die page, DiceStatsPopup; Assets/UI/icons/status2, ChatGPT art)
		Damage = "rbxassetid://105528931920767",
		Speed = "rbxassetid://89704891758237",
		Target = "rbxassetid://73213040679418",
		Crit = "rbxassetid://79047316356098",
		Mastery = "rbxassetid://79231410773367",
		Ability = "rbxassetid://73374987837212",
	},
	Quest = { -- quest cards' faint art, Assets/UI/icons/quests
		Runs = "rbxassetid://122484579867918",
		Stages = "rbxassetid://139457041540557",
		Ranger = "rbxassetid://89699688605918",
		Challenge = "rbxassetid://128946712273698",
		Infinite = "rbxassetid://73634472877943",
		Summon = "rbxassetid://126572286659805",
		Merge = "rbxassetid://134039954048393",
		Pips = "rbxassetid://84413821135126",
		Upgrade = "rbxassetid://79495553754376",
		Evolve = "rbxassetid://106887609201478",
		Duel = "rbxassetid://103893744723984",
		Coop = "rbxassetid://126658065849548",
		Shards = "rbxassetid://103337949803030", -- the Epic shard (BagSprites.MatTabletEpic)
	},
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
		HeartFull = "rbxassetid://81382167662841", -- Game_HeartFull.png 76x76
		HeartEmpty = "rbxassetid://133273395255758", -- Game_HeartEmpty.png 76x76
		UpgradeBlank = "rbxassetid://118016473787372", -- Game_UpgradeBlank.png 128x140
		-- Match HUD v2 plates, drawn by Assets/UI/game hud/v2/draw.py (blank; text and bars are live)
		Status = "rbxassetid://95393678862931", -- Status.png 726x88 design px
		Boss = "rbxassetid://133285358913686", -- Boss.png 800x104 design px
		Ribbon = "rbxassetid://71798255632756", -- Ribbon.png 400x88 px, sliced, tinted in code
		MpCrystal = "rbxassetid://123353877438445", -- Assets/UI/icons/currency/MP Crystal.png
		RaidCards = "rbxassetid://99434860935645", -- Assets/UI/game hud/raid3/card_icons.png 4x3 of 256 px: RaidRules.March, RaidRules.Deals, the TURN button
		RaidRules = "rbxassetid://136319130870960", -- Assets/UI/game hud/raid2/rule_icons.png 3x3 of 256 px, in RaidRules.List order
	},
	-- Every die has its own icon (63). Group-owned Images uploaded 2026-12-15 from Assets/UI/icons/dice/_v2 (file -> id in docs/DICE_ICONS_V3_UPLOAD.md), all Approved.
	-- Keys are the Display names without spaces; DieArt maps die id -> key. The earlier icon sets live in git history.
	Dice = {
		Manacite = "rbxassetid://129992145769758", -- C01 W1_C_Crystal.png
		Flurry = "rbxassetid://86468744947852", -- C02 W1_C_Dagger.png
		Mauler = "rbxassetid://77518821280036", -- C03 W1_C_PolarBear.png
		Venomfang = "rbxassetid://133927763267028", -- C04 W1_C_Fang.png
		Deadeye = "rbxassetid://136730549748175", -- C05 W1_C_LongShot.png
		Ripple = "rbxassetid://132401519472075", -- C06 W2_C_Tsunami.png
		Voltnap = "rbxassetid://112525729343119", -- C07 W2_C_Bolt.png
		Feral = "rbxassetid://107526614682837", -- C08 W2_C_WildFang.png
		Corvid = "rbxassetid://100423578535114", -- C09 W2_C_Crow.png
		Ribbonlash = "rbxassetid://115397976476046", -- C10 W2_C_LoveWhip.png
		Hustle = "rbxassetid://103184787116932", -- C11 W3_C_SprintCharm.png
		Telekin = "rbxassetid://126354056693473", -- C12 W3_C_PsiPalm.png
		PaperTag = "rbxassetid://137631430456840", -- C13 W3_C_PaperTag.png
		LuckyCat = "rbxassetid://82450327532372", -- C14 W3_C_LuckyCat.png
		Shapeling = "rbxassetid://138888286789345", -- C15 W3_C_WishSkin.png
		EchoFist = "rbxassetid://105861790718028", -- C16 W4_C_EchoFist.png
		Hushword = "rbxassetid://108703004054266", -- C17 W4_C_Hush.png
		Glaive = "rbxassetid://127270434946641", -- C18 W4_C_CloudSpear.png
		Mender = "rbxassetid://140320120256578", -- C19 W4_C_Mender.png
		Poppet = "rbxassetid://124719752206517", -- C20 W4_C_Doll.png
		Umbra = "rbxassetid://80936986130069", -- E01 W1_E_ShadeSoldier.png
		Effigy = "rbxassetid://91371569241195", -- E02 W1_E_Effigy.png
		Rimelord = "rbxassetid://85843619945244", -- E03 W1_E_FrostWarlord.png
		Ardent = "rbxassetid://96147642004979", -- E04 W2_E_Blaze.png
		Penance = "rbxassetid://93413003014281", -- E05 W2_E_FailofDespair.png
		Scargale = "rbxassetid://100229263143206", -- E06 W2_E_Gale.png
		Grasp = "rbxassetid://127344922736524", -- E07 W3_E_GhostHands.png
		Dissonance = "rbxassetid://109636848358578", -- E08 W3_E_GhostlyPiano.png
		Snapfist = "rbxassetid://107596327994073", -- E09 W3_E_Mantis.png
		Shadowpack = "rbxassetid://104143461493612", -- E10 W4_E_Shadow.png
		Soulmold = "rbxassetid://114645428492214", -- E11 W4_E_SoulMolder.png
		BlackSpark = "rbxassetid://99543043242292", -- E12 W4_E_BlackSpark.png
		Carapax = "rbxassetid://92529625059670", -- L01 W1_L_Ant.png
		Warchant = "rbxassetid://91473904800082", -- L02 W1_L_Orc.png
		Lunaris = "rbxassetid://131204848089706", -- L03 W2_L_PaleCrescent.png
		DreamRail = "rbxassetid://137455727269105", -- L04 W2_L_DreamRail.png
		Gigabot = "rbxassetid://117826083545529", -- L05 W3_L_Mech.png
		Phantom = "rbxassetid://132238891895175", -- L06 W3_L_SoulSlip.png
		Sealcube = "rbxassetid://85889950581209", -- L07 W4_L_PrisonCube.png
		Arbiter = "rbxassetid://98757933984345", -- L08 W4_L_Adaptation.png
		Sanguine = "rbxassetid://88865593651730", -- S04 W1_M_CrimsonKnight.png (uploaded when Sanguine was Mythic)
		Dreadwing = "rbxassetid://116111899913062", -- M01 M01_Dreadwing.png
		Solstice = "rbxassetid://131303383965650", -- M02 W2_M_SunDance.png
		Hellrush = "rbxassetid://128874027027381", -- M03 W3_M_Dasher.png
		TwinVoid = "rbxassetid://107913339316643", -- M04 W4_M_DoubleVoid.png
		Joker = "rbxassetid://114263997771975", -- M05 M05_Joker.png
		Growth = "rbxassetid://105551544311061", -- M06 M06_Growth.png
		Gavel = "rbxassetid://113352507978620", -- L09 L09_Gavel.png
		Massfall = "rbxassetid://98637888050926", -- L10 L10_Massfall.png
		Framelock = "rbxassetid://110352752041550", -- L11 L11_Framelock.png
		Nullblade = "rbxassetid://84436183847808", -- M07 M07_Nullblade.png
		Maelstrom = "rbxassetid://130341403000479", -- M08 M08_Maelstrom.png
		Soulbound = "rbxassetid://78817919369614", -- S05 S05_Soulbound.png
		Marionette = "rbxassetid://129182933654243", -- L12 L12_Marionette.png
		Reefmaw = "rbxassetid://107731264111476", -- L13 L13_Reefmaw.png
		Sevensplit = "rbxassetid://122710360932869", -- M09 M09_Sevensplit.png
		Caldera = "rbxassetid://87685993682261", -- S06 S06_Caldera.png
		Patchwork = "rbxassetid://137336018813752", -- S07 S07_Patchwork.png
		ClayScribe = "rbxassetid://81845833756181", -- C21 C21_Clay_Scribe.png
		ReedBoatman = "rbxassetid://77813399941059", -- C22 C22_Reed_Boatman.png
		TempleLion = "rbxassetid://93016774018460", -- R17 R17_Temple_Lion.png
		ScorpionMan = "rbxassetid://110451319294157", -- R18 R18_Scorpion_Man.png
		CedarCutter = "rbxassetid://104364589494709", -- E13 E13_Cedar_Cutter.png
		StormBird = "rbxassetid://104828574533321", -- E14 E14_Storm_Bird.png
		Humbaba = "rbxassetid://88688422038757", -- L14 L14_Humbaba.png
		Lamassu = "rbxassetid://135432700223159", -- L15 L15_Lamassu.png
		Gugalanna = "rbxassetid://102510522002352", -- M10 M10_Gugalanna.png
		Shamash = "rbxassetid://99391146445115", -- M11 M11_Shamash.png
		Gilgamesh = "rbxassetid://121603800902357", -- S08 S08_Gilgamesh.png
		Ishtar = "rbxassetid://129923672161532", -- S09 S09_Ishtar.png
		Enkidu = "rbxassetid://72919555536864", -- S10 S10_Enkidu.png
		Ereshkigal = "rbxassetid://98668192706585", -- S11 S11_Ereshkigal.png
		Tiamat = "rbxassetid://135132429051102", -- S12 S12_Tiamat.png
		Verdict = "rbxassetid://73287967181236", -- R01 W1_R_RankSeal.png
		Bounty = "rbxassetid://137000332341002", -- R02 W1_R_QuestChest.png
		Swarmer = "rbxassetid://110265349130487", -- R03 W1_R_HiveSoldier.png
		GateHound = "rbxassetid://88482577893684", -- R04 W1_R_GateHound.png
		Haze = "rbxassetid://77318674324685", -- R05 W2_R_Mist.png
		Papilio = "rbxassetid://98180117639780", -- R06 W2_R_Stinger.png
		Taiko = "rbxassetid://111244987662143", -- R07 W2_R_Drum.png
		Bamboo = "rbxassetid://102459195025647", -- R08 W2_R_Bamboo.png
		Silkflip = "rbxassetid://78349823234728", -- R09 W3_R_Silk.png
		Maleye = "rbxassetid://90697999177479", -- R10 W3_R_Gaze.png
		Bassline = "rbxassetid://117584439856072", -- R11 W3_R_HeavyNote.png
		Brolly = "rbxassetid://115709693609743", -- R12 W3_R_BoneBrolly.png
		Hemobow = "rbxassetid://84024510258860", -- R13 W4_R_BloodBow.png
		Duskveil = "rbxassetid://103786204712361", -- R14 W4_R_DuskCurtain.png
		Clapswap = "rbxassetid://92137748456780", -- R15 W4_R_Switcher.png
		Vowcoin = "rbxassetid://98567806055369", -- R16 W4_R_Vow.png
		Abductor = "rbxassetid://125653770929093", -- S01 W3_S_Mothership.png
		Ruinshrine = "rbxassetid://117171240969589", -- S02 W4_S_Shrine.png
		Revenant = "rbxassetid://106321346420582", -- S03 W1_S_Monarch.png
	},
	-- Boss portraits by variant (HUD "approaches" strip), group-owned Image assets uploaded 2026-11-24.
	Boss = {
		GoblinKing = "rbxthumb://type=Asset&id=96056308738131&w=256&h=256",
		CursedKing = "rbxthumb://type=Asset&id=135490538869758&w=256&h=256",
		CourtJester = "rbxthumb://type=Asset&id=140208999198089&w=256&h=256",
		CrimsonKnight = "rbxthumb://type=Asset&id=71800775554211&w=256&h=256",
		KingAnt = "rbxthumb://type=Asset&id=76731164124186&w=256&h=256",
		MageOrc = "rbxthumb://type=Asset&id=95538982543516&w=256&h=256",
	},
	-- Per-art size nudge for the lobby deck tiles: the art is drawn smaller inside its export than the others (1 = default).
	DiceScale = {}, -- (Sunder's nudge went into its enlarged export)
	DieArt = {
		C01 = "Manacite",
		C02 = "Flurry",
		C03 = "Mauler",
		C04 = "Venomfang",
		C05 = "Deadeye",
		C06 = "Ripple",
		C07 = "Voltnap",
		C08 = "Feral",
		C09 = "Corvid",
		C10 = "Ribbonlash",
		C11 = "Hustle",
		C12 = "Telekin",
		C13 = "PaperTag",
		C14 = "LuckyCat",
		C15 = "Shapeling",
		C16 = "EchoFist",
		C17 = "Hushword",
		C18 = "Glaive",
		C19 = "Mender",
		C20 = "Poppet",
		E01 = "Umbra",
		E02 = "Effigy",
		E03 = "Rimelord",
		E04 = "Ardent",
		E05 = "Penance",
		E06 = "Scargale",
		E07 = "Grasp",
		E08 = "Dissonance",
		E09 = "Snapfist",
		E10 = "Shadowpack",
		E11 = "Soulmold",
		E12 = "BlackSpark",
		L01 = "Carapax",
		L02 = "Warchant",
		L03 = "Lunaris",
		L04 = "DreamRail",
		L05 = "Gigabot",
		L06 = "Phantom",
		L07 = "Sealcube",
		L08 = "Arbiter",
		L09 = "Gavel",
		L10 = "Massfall",
		L11 = "Framelock",
		L12 = "Marionette",
		L13 = "Reefmaw",
		M01 = "Dreadwing",
		M02 = "Solstice",
		M03 = "Hellrush",
		M04 = "TwinVoid",
		M05 = "Joker",
		M06 = "Growth",
		M07 = "Nullblade",
		M08 = "Maelstrom",
		M09 = "Sevensplit",
		R01 = "Verdict",
		R02 = "Bounty",
		R03 = "Swarmer",
		R04 = "GateHound",
		R05 = "Haze",
		R06 = "Papilio",
		R07 = "Taiko",
		R08 = "Bamboo",
		R09 = "Silkflip",
		R10 = "Maleye",
		R11 = "Bassline",
		R12 = "Brolly",
		R13 = "Hemobow",
		R14 = "Duskveil",
		R15 = "Clapswap",
		R16 = "Vowcoin",
		S01 = "Abductor",
		S02 = "Ruinshrine",
		S03 = "Revenant",
		S04 = "Sanguine",
		S05 = "Soulbound",
		S06 = "Caldera",
		S07 = "Patchwork",
		C21 = "ClayScribe",
		C22 = "ReedBoatman",
		R17 = "TempleLion",
		R18 = "ScorpionMan",
		E13 = "CedarCutter",
		E14 = "StormBird",
		L14 = "Humbaba",
		L15 = "Lamassu",
		M10 = "Gugalanna",
		M11 = "Shamash",
		S08 = "Gilgamesh",
		S09 = "Ishtar",
		S10 = "Enkidu",
		S11 = "Ereshkigal",
		S12 = "Tiamat",
	},
}
