-- Boss and ordinary-enemy portrait sprite asset ids: the one place to swap boss portrait art.
-- Source PNGs: Assets/UI/icons/portraits/<Name>.png (256x256: W1 bosses KingAnt/MageOrc/CrimsonKnight as front headshots, ordinary enemies) and portraits/small/<Name>.png (older bosses, 64x64).
-- Images are owned by the experience's group (33284082); user-owned images fail in-game.

local BossPortraits = {
	PalmGaze = { Image = "rbxassetid://114963421287942", Size = Vector2.new(512, 512) },
	MirrorFiend = { Image = "rbxassetid://100515923328010", Size = Vector2.new(512, 512) },
	SilkCrawler = { Image = "rbxassetid://120660144165621", Size = Vector2.new(512, 512) },
	Nightwing = { Image = "rbxassetid://106324350148154", Size = Vector2.new(512, 512) },
	MillepedeDemon = { Image = "rbxassetid://82676755095554", Size = Vector2.new(512, 512) },
	PorcelainMaw = { Image = "rbxassetid://88359076040601", Size = Vector2.new(512, 512) },
	OrbWeaver = { Image = "rbxassetid://100292012966437", Size = Vector2.new(512, 512) },
	SilkRevenant = { Image = "rbxassetid://132188550817181", Size = Vector2.new(512, 512) },
	TongueFiend = { Image = "rbxassetid://117290418070772", Size = Vector2.new(512, 512) },
	Ant = { Image = "rbxassetid://120887776593745", Size = Vector2.new(512, 512) },
	Orc = { Image = "rbxassetid://103524296266196", Size = Vector2.new(512, 512) },
	Knight = { Image = "rbxassetid://108017467707463", Size = Vector2.new(512, 512) },
	ScoutAnt = { Image = "rbxassetid://132477605343902", Size = Vector2.new(512, 512) },
	Goblin = { Image = "rbxassetid://105246236282568", Size = Vector2.new(512, 512) },
	Mage = { Image = "rbxassetid://111935185312348", Size = Vector2.new(512, 512) },
	QueenAnt = { Image = "rbxassetid://123209065678236", Size = Vector2.new(512, 512) },
	HighOrc = { Image = "rbxassetid://132030568963729", Size = Vector2.new(512, 512) },
	HeavyKnight = { Image = "rbxassetid://114219639154433", Size = Vector2.new(512, 512) },
	CrescentLord = { Image = "rbxassetid://101584520653078", Size = Vector2.new(512, 512) },
	DrumbeatFiend = { Image = "rbxassetid://94814514479973", Size = Vector2.new(512, 512) },
	MountainSerpent = { Image = "rbxassetid://82163572575444", Size = Vector2.new(512, 512) },
	GutterMaw = { Image = "rbxassetid://84951954985877", Size = Vector2.new(512, 512) },
	SootToad = { Image = "rbxassetid://103563507105317", Size = Vector2.new(512, 512) },
	HollowChanter = { Image = "rbxassetid://109938432150819", Size = Vector2.new(512, 512) },
	SwarmWisp = { Image = "rbxassetid://79119691740206", Size = Vector2.new(512, 512) },
	Stalkling = { Image = "rbxassetid://134418650908170", Size = Vector2.new(512, 512) },
	PocketHex = { Image = "rbxassetid://126155090616509", Size = Vector2.new(512, 512) },
	MossbackGlutton = { Image = "rbxassetid://81921835412749", Size = Vector2.new(512, 512) },
	ClayHusk = { Image = "rbxassetid://129773926311761", Size = Vector2.new(512, 512) },
	PorcelainReaver = { Image = "rbxassetid://80243753165825", Size = Vector2.new(512, 512) },
	AbyssalTide = { Image = "rbxassetid://83324919311056", Size = Vector2.new(512, 512) },
	BriarSentinel = { Image = "rbxassetid://74736264038503", Size = Vector2.new(512, 512) },
	SeamShifter = { Image = "rbxassetid://93992253681980", Size = Vector2.new(512, 512) },
	HexEmperor = { Image = "rbxassetid://140377040286587", Size = Vector2.new(512, 512) },
	HighRoller = { Image = "rbxassetid://92994551411877", Size = Vector2.new(512, 512) },
	GrandMagistrate = { Image = "rbxassetid://70457703364680", Size = Vector2.new(512, 512) },
	StormSovereign = { Image = "rbxassetid://85413856611155", Size = Vector2.new(512, 512) },
	TokenRunner = { Image = "rbxassetid://107249821142132", Size = Vector2.new(512, 512) },
	BarrierWarden = { Image = "rbxassetid://107741736834704", Size = Vector2.new(512, 512) },
	CedarKeeper = { Image = "rbxassetid://117730195758011", Size = Vector2.new(512, 512) },
	ScorpionGuard = { Image = "rbxassetid://85191354719450", Size = Vector2.new(512, 512) },
	HeavenBull = { Image = "rbxassetid://122260573381950", Size = Vector2.new(512, 512) },
	BlackFerryman = { Image = "rbxassetid://73825039395850", Size = Vector2.new(512, 512) },
	Ereshkigal = { Image = "rbxassetid://112336841103087", Size = Vector2.new(512, 512) },
	Gilgamesh = { Image = "rbxassetid://100084316692394", Size = Vector2.new(512, 512) },
	GilgameshDrowned = { Image = "rbxassetid://90225409594793", Size = Vector2.new(512, 512) },
	IshtarDrowned = { Image = "rbxassetid://76269057855856", Size = Vector2.new(512, 512) },
	Ishtar = { Image = "rbxassetid://80092578600262", Size = Vector2.new(512, 512) },
	Enkidu = { Image = "rbxassetid://71727721255366", Size = Vector2.new(512, 512) },
	ClaySoldier = { Image = "rbxassetid://140326687737242", Size = Vector2.new(512, 512) },
	BronzeRam = { Image = "rbxassetid://81102786507546", Size = Vector2.new(512, 512) },
	DrownedGuard = { Image = "rbxassetid://127049027001393", Size = Vector2.new(512, 512) },
	RiverHulk = { Image = "rbxassetid://99041194552997", Size = Vector2.new(512, 512) },
	GoblinKing = { Image = "rbxassetid://98413462146998", Size = Vector2.new(64, 64) }, -- GoblinKing.png
	CursedKing = { Image = "rbxassetid://71164671005746", Size = Vector2.new(64, 64) }, -- CursedKing.png
	KingAnt = { Image = "rbxassetid://101502151264798", Size = Vector2.new(512, 512) },
	HighwayHag = { Image = "rbxassetid://119043835846536", Size = Vector2.new(512, 512) },
	CrimsonAcrobat = { Image = "rbxassetid://136056327244399", Size = Vector2.new(512, 512) },
	VoidSeer = { Image = "rbxassetid://124274338949215", Size = Vector2.new(512, 512) },
	GrinningClerk = { Image = "rbxassetid://126631363856773", Size = Vector2.new(512, 512) },
	MazeInvader = { Image = "rbxassetid://80538011140059", Size = Vector2.new(512, 512) },
	BrassBrawler = { Image = "rbxassetid://137340000255129", Size = Vector2.new(512, 512) },
	LuckyCat = { Image = "rbxassetid://94291586930031", Size = Vector2.new(512, 512) },
	ConeSprite = { Image = "rbxassetid://93621088955258", Size = Vector2.new(512, 512) },
	SignalSkitter = { Image = "rbxassetid://71629801928021", Size = Vector2.new(512, 512) },
	FareCollector = { Image = "rbxassetid://119150349946167", Size = Vector2.new(512, 512) },
	SatelliteMaw = { Image = "rbxassetid://127374595562559", Size = Vector2.new(512, 512) },
	LanternWraith = { Image = "rbxassetid://125650197396085", Size = Vector2.new(512, 512) },
	MageOrc = { Image = "rbxassetid://99553260186965", Size = Vector2.new(512, 512) },
	CrimsonKnight = { Image = "rbxassetid://130543412286555", Size = Vector2.new(512, 512) },
	CourtJester = { Image = "rbxassetid://107425248234616", Size = Vector2.new(64, 64) }, -- CourtJester.png
	AvalancheKing = { Image = "rbxassetid://123257700699102", Size = Vector2.new(64, 64) }, -- AvalancheKing.png (World 2)
	BlizzardShaman = { Image = "rbxassetid://119740420219385", Size = Vector2.new(64, 64) }, -- BlizzardShaman.png (World 2)
	IceDragon = { Image = "rbxassetid://97151416766065", Size = Vector2.new(64, 64) }, -- IceDragon.png (World 2)
	Grunt = { Image = "rbxassetid://93130585066492", Size = Vector2.new(256, 256) }, -- Grunt.png (ordinary enemy, 256 px)
	Runner = { Image = "rbxassetid://122682599594947", Size = Vector2.new(256, 256) }, -- Runner.png (ordinary enemy, 256 px)
	Brute = { Image = "rbxassetid://92607807496486", Size = Vector2.new(256, 256) }, -- Brute.png (ordinary enemy, 256 px)
	SnowSlime = { Image = "rbxassetid://123037163541143", Size = Vector2.new(256, 256) }, -- SnowSlime.png (ordinary enemy, 256 px)
	FrostBandit = { Image = "rbxassetid://92929455105057", Size = Vector2.new(256, 256) }, -- FrostBandit.png (ordinary enemy, 256 px)
	GlacierGuard = { Image = "rbxassetid://73321440657803", Size = Vector2.new(256, 256) }, -- GlacierGuard.png (ordinary enemy, 256 px)
}

return BossPortraits
