-- Boss and ordinary-enemy portrait sprite asset ids: the one place to swap boss portrait art.
-- Source PNGs: Assets/UI/icons/portraits/<Name>.png (256x256: W1 bosses KingAnt/MageOrc/CrimsonKnight as front headshots, ordinary enemies) and portraits/small/<Name>.png (older bosses, 64x64).
-- Images are owned by the experience's group (33284082); user-owned images fail in-game.

local BossPortraits = {
	CrescentLord = { Image = "rbxassetid://78843557761756", RectSize = Vector2.new(380, 380), Offset = Vector2.new(340, 60) },
	DrumbeatFiend = { Image = "rbxassetid://101525887179432", RectSize = Vector2.new(340, 340), Offset = Vector2.new(300, 40) },
	MountainSerpent = { Image = "rbxassetid://72490431033490", RectSize = Vector2.new(380, 380), Offset = Vector2.new(280, 35) },
	FlowerCurse = { Image = "rbxassetid://128376729813460", Size = Vector2.new(256, 256) },
	GoblinKing = { Image = "rbxassetid://98413462146998", Size = Vector2.new(64, 64) }, -- GoblinKing.png
	CursedKing = { Image = "rbxassetid://71164671005746", Size = Vector2.new(64, 64) }, -- CursedKing.png
	KingAnt = { Image = "rbxassetid://100572092766411", Size = Vector2.new(64, 64) }, -- KingAnt.png (W1B1, uploaded 2026-12-16)
	MageOrc = { Image = "rbxassetid://126912001237039", Size = Vector2.new(64, 64) }, -- MageOrc.png (W1B2, uploaded 2026-12-16)
	CrimsonKnight = { Image = "rbxassetid://91121635750525", Size = Vector2.new(64, 64) }, -- CrimsonKnight.png (W1B3, uploaded 2026-12-16)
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
