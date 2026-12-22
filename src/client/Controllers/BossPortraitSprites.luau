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
	FlowerCurse = { Image = "rbxassetid://128376729813460", Size = Vector2.new(256, 256) },
	GoblinKing = { Image = "rbxassetid://98413462146998", Size = Vector2.new(64, 64) }, -- GoblinKing.png
	CursedKing = { Image = "rbxassetid://71164671005746", Size = Vector2.new(64, 64) }, -- CursedKing.png
	KingAnt = { Image = "rbxassetid://101502151264798", Size = Vector2.new(512, 512) },
	HighwayHag = { Image = "rbxassetid://119043835846536", Size = Vector2.new(512, 512) },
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
