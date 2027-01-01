-- Quest Log sprite asset ids: the one place to swap Quest Log art.
-- Source PNGs: Assets/UI/old/quest menu/export/Quest_<Name>.png (old cutter tools/slice_quest.py; new-art ids come from Assets/UI/new/quests menu/export via tools/slice_quests.py) (Size, Ink and Slice below
-- are copied from its export/manifest.json; all are export pixels). Same entry format as BagSprites.
-- Images must be owned by the experience's group (33284082). An empty id renders blank; never guess an id.
-- Slice = SliceCenter for 9-slice sprites only; no Slice = ornate art, draw unsliced by its aspect.
-- Ink = the opaque (alpha >= 160) box inside the export: the art is drawn smaller than its Size by this transparent margin.

return {
	Stopwatch = { Image = "rbxassetid://92866825110217", Size = Vector2.new(256, 256), Ink = Rect.new(0, 0, 256, 256) },
	IconQuestScroll = {
		Image = "rbxassetid://137802432389859",
		Size = Vector2.new(310, 268),
		Ink = Rect.new(11, 12, 299, 257),
	},
	IconDie = { Image = "rbxassetid://105826914685259", Size = Vector2.new(251, 262), Ink = Rect.new(13, 13, 237, 251) },
	IconCrystals = {
		Image = "rbxassetid://137746637738631",
		Size = Vector2.new(256, 264),
		Ink = Rect.new(13, 11, 245, 253),
	},
	IconChest = {
		Image = "rbxassetid://84360693457613",
		Size = Vector2.new(311, 261),
		Ink = Rect.new(11, 13, 300, 250),
	},
	IconCrown = {
		Image = "rbxassetid://125357506164126",
		Size = Vector2.new(326, 265),
		Ink = Rect.new(11, 11, 315, 254),
	},
	IconGalaxyDie = {
		Image = "rbxassetid://71055335238510",
		Size = Vector2.new(259, 268),
		Ink = Rect.new(11, 11, 247, 257),
	},
	BadgeKingBig = {
		Image = "rbxassetid://89750291695389",
		Size = Vector2.new(630, 364),
		Ink = Rect.new(12, 22, 618, 352),
	},
	BadgeKing = {
		Image = "rbxassetid://125598022381163",
		Size = Vector2.new(320, 232),
		Ink = Rect.new(11, 12, 309, 221),
	},
	BadgeRoyal = {
		Image = "rbxassetid://109761864655274",
		Size = Vector2.new(322, 228),
		Ink = Rect.new(12, 13, 311, 217),
	},
	BadgeTower = {
		Image = "rbxassetid://128820999703281",
		Size = Vector2.new(333, 246),
		Ink = Rect.new(13, 12, 322, 235),
	},
	BadgeBattle = {
		Image = "rbxassetid://89866337168269",
		Size = Vector2.new(328, 226),
		Ink = Rect.new(13, 12, 317, 215),
	},
	BadgeXp = {
		Image = "rbxassetid://76135727236433",
		Size = Vector2.new(1254, 1254),
		Ink = Rect.new(46, 156, 1204, 1062),
	}, -- Assets/UI/new/icons/currency/XP.png
	Crown = { Image = "rbxassetid://133130676205241", Size = Vector2.new(373, 298), Ink = Rect.new(10, 11, 361, 287) },
	Potion = { Image = "rbxassetid://96180639806384", Size = Vector2.new(243, 299), Ink = Rect.new(11, 11, 232, 288) },
	Crystals = { Image = "rbxassetid://84688389950238", Size = Vector2.new(250, 215), Ink = Rect.new(11, 11, 237, 204) },
	Sparkle1 = { Image = "rbxassetid://125951352923741", Size = Vector2.new(125, 128), Ink = Rect.new(27, 27, 94, 100) },
	Sparkle2 = { Image = "rbxassetid://72088321289923", Size = Vector2.new(112, 131), Ink = Rect.new(29, 10, 77, 103) },
	Sparkle3 = { Image = "rbxassetid://116022411205812", Size = Vector2.new(87, 85), Ink = Rect.new(28, 25, 60, 57) },
	Sparkle4 = { Image = "rbxassetid://74537580277951", Size = Vector2.new(75, 72), Ink = Rect.new(26, 26, 49, 45) },
	Halo = { Image = "rbxassetid://114426866213056", Size = Vector2.new(429, 197), Ink = Rect.new(30, 37, 399, 171) },
	Rays = { Image = "rbxassetid://85552709706701", Size = Vector2.new(403, 278), Ink = Rect.new(38, 51, 348, 250) },
	GlowRadial = {
		Image = "rbxassetid://128110272700921",
		Size = Vector2.new(256, 256),
		Ink = Rect.new(0, 0, 256, 256),
	},
	CrownPlain = {
		Image = "rbxassetid://130291183544148",
		Size = Vector2.new(163, 105),
		Ink = Rect.new(11, 11, 152, 93),
	},
	RaysBurst = { Image = "rbxassetid://125622434000742", Size = Vector2.new(256, 256), Ink = Rect.new(0, 0, 256, 256) },
	-- New QUESTS sheet icons (Assets/UI/new/quests menu/export/Quests_<Name>.png, cut by tools/slice_quests.py). Ids "" until uploaded.
	QuestStopwatch = {
		Image = "rbxassetid://92866825110217",
		Size = Vector2.new(256, 256),
		Ink = Rect.new(0, 0, 256, 256),
	}, -- Quests_Stopwatch.png
}
