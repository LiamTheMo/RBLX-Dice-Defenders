-- Bag menu sprite asset ids: the one place to swap Bag art.
-- Source PNGs: Assets/UI/old/bag menu/export/Bag_<Name>.png (old cutter tools/slice_bag.py; new-art ids come from Assets/UI/new/bag menu/export via tools/slice_bag_new.py) (sizes and
-- Slice values below are copied from its export/manifest.json; Size and Slice are export pixels).
-- Images must be owned by the experience's group (33284082): a user-owned image fails in-game with
-- "Requester does not have permission". An empty id renders blank; never guess an id.
-- Slice = SliceCenter for 9-slice sprites only (corner arc measured on the export); no Slice = draw unsliced.
-- Ink = the opaque (alpha >= 160) box inside the export: the art is drawn smaller than its Size by this transparent margin.

return {
	BannerEmblem = {
		Image = "rbxassetid://70930091468478",
		Size = Vector2.new(116, 165),
		Ink = Rect.new(10, 10, 106, 155),
	},
	IconDice = { Image = "rbxassetid://70520619812748", Size = Vector2.new(243, 268), Ink = Rect.new(5, 6, 237, 262) },
	IconCrystals = {
		Image = "rbxassetid://100436479051738",
		Size = Vector2.new(262, 252),
		Ink = Rect.new(4, 4, 257, 247),
	},
	IconPotion = { Image = "rbxassetid://87955663373193", Size = Vector2.new(204, 268), Ink = Rect.new(5, 6, 197, 261) },
	IconCrown = { Image = "rbxassetid://115530210137734", Size = Vector2.new(266, 205), Ink = Rect.new(6, 5, 260, 199) },
	Lock = { Image = "rbxassetid://97572278907033", Size = Vector2.new(116, 136), Ink = Rect.new(4, 4, 111, 132) },
	Coins = { Image = "rbxassetid://107094953753317", Size = Vector2.new(137, 115), Ink = Rect.new(5, 4, 133, 111) },
	CardShine = { Image = "rbxassetid://139551504962093", Size = Vector2.new(512, 512) }, -- icons/status/CardShine.png (tools/ui/card_shine.py): light laid over a card
	MenuGlow = { Image = "rbxassetid://105166806777588", Size = Vector2.new(144, 144) }, -- the soft red glow around a menu frame (Assets/UI/MenuGlow.png)
	EquippedCheck = { Image = "rbxassetid://137855963021526", Size = Vector2.new(256, 223) }, -- the green tick on an equipped die cell (Assets/UI/new/bag menu/Bag_EquippedCheck.png)
	Check = { Image = "rbxassetid://84308256154435", Size = Vector2.new(138, 115), Ink = Rect.new(5, 5, 132, 109) },
	Magnifier = { Image = "rbxassetid://100509891805364", Size = Vector2.new(105, 103), Ink = Rect.new(5, 5, 100, 98) },
	-- Loop 1: rarity cards (CardIdle recoloured; each has its own measured Slice), copper cards, scrollbar (vertical 9-slice:
	-- Slice spans the full width, so draw with SliceScale = draw width / Size.X), ribbon, divider, stat row, stat icons.
	NameRibbon = {
		Image = "rbxassetid://106849464375213",
		Size = Vector2.new(547, 125),
		Ink = Rect.new(5, 5, 542, 120),
	},
	DividerGold = { Image = "rbxassetid://109715124095809", Size = Vector2.new(709, 54), Ink = Rect.new(5, 5, 704, 49) },
	IconSword = {
		Image = "rbxassetid://123699420907091",
		Size = Vector2.new(127, 128),
		Ink = Rect.new(12, 12, 115, 116),
	},
	IconHourglass = {
		Image = "rbxassetid://97862745424254",
		Size = Vector2.new(108, 134),
		Ink = Rect.new(12, 12, 96, 122),
	},
	-- Loop 2: StatsLineL has its diamond at the right end, StatsLineR is its mirror (ImageLabel cannot flip); selected copper cards keep a
	-- 14 source px glow inside Size, so Ink is the glowing card; PillWide is height-fitted (draw height = 38 -> Size.Y 76 = 2 texels per px).
	ItemsNameRibbon = {
		Image = "rbxassetid://122565481793195",
		Size = Vector2.new(731, 149),
		Ink = Rect.new(6, 6, 725, 143),
	},
	StatsLineL = {
		Image = "rbxassetid://98916366501119",
		Size = Vector2.new(187, 29),
		Ink = Rect.new(7, 5, 182, 24),
	},
	StatsLineR = {
		Image = "rbxassetid://135643487274866",
		Size = Vector2.new(187, 29),
		Ink = Rect.new(5, 5, 180, 24),
	},
	CosFlagLeft = {
		Image = "rbxassetid://85714742648147",
		Size = Vector2.new(165, 260),
		Ink = Rect.new(5, 5, 160, 255),
	},
	CosFlagRight = {
		Image = "rbxassetid://119365777858590",
		Size = Vector2.new(164, 260),
		Ink = Rect.new(5, 5, 159, 255),
	},
	GlowRing = {
		Image = "rbxassetid://91104103839060",
		Size = Vector2.new(607, 256),
		Ink = Rect.new(42, 50, 568, 225),
	},
	GlowCommon = {
		Image = "rbxassetid://93110762135131",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	GlowUncommon = {
		Image = "rbxassetid://75255030105583",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	GlowRare = {
		Image = "rbxassetid://97291881573481",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	GlowEpic = {
		Image = "rbxassetid://140666842260980",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	GlowLegendary = {
		Image = "rbxassetid://70940671313378",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	GlowMythic = {
		Image = "rbxassetid://104121367214593",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	GlowExclusive = {
		Image = "rbxassetid://88735644294070",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	GlowSecret = {
		Image = "rbxassetid://117081717361680",
		Size = Vector2.new(512, 506),
		Ink = Rect.new(144, 136, 366, 354),
	},
	-- Loop 3
	CheckWhite = { Image = "rbxassetid://101071703487201", Size = Vector2.new(40, 31), Ink = Rect.new(1, 1, 39, 30) },
	StepMinus = { Image = "rbxassetid://117801302967018", Size = Vector2.new(94, 93), Ink = Rect.new(5, 5, 89, 88) },
	StepPlus = { Image = "rbxassetid://112776734134955", Size = Vector2.new(95, 93), Ink = Rect.new(5, 5, 90, 88) },
	IconFlaskWhite = {
		Image = "rbxassetid://76935573916483",
		Size = Vector2.new(104, 128),
		Ink = Rect.new(5, 5, 99, 123),
	},
	-- New-art icons (Assets/UI/new/bag menu/export, tools/slice_bag_new.py), one per real Config/Inventory entry.
	-- Ids stay "" until uploaded: BagLogic.iconFor then keeps the older icon, so nothing renders blank meanwhile.
	MatSprout = { Image = "rbxassetid://134661070927650", Size = Vector2.new(306, 210) }, -- Bag_MatSprout.png
	MatTabletCommon = { Image = "rbxassetid://111769515252389", Size = Vector2.new(462, 429) }, -- icons/shards/export/Shard_Common.png
	MatTabletRare = { Image = "rbxassetid://129960473638534", Size = Vector2.new(465, 433) }, -- icons/shards/export/Shard_Rare.png
	MatTabletEpic = { Image = "rbxassetid://103337949803030", Size = Vector2.new(460, 467) }, -- icons/shards/export/Shard_Epic.png
	MatTabletLegendary = { Image = "rbxassetid://93224523645342", Size = Vector2.new(455, 501) }, -- icons/shards/export/Shard_Legendary.png
	MatTabletMythic = { Image = "rbxassetid://81884760977683", Size = Vector2.new(441, 486) }, -- icons/shards/export/Shard_Mythic.png
	-- "1 random <rarity> die" art: Assets/UI/icons/random dice/RandomDie_<Rarity>.png (owner art 2026-12-24)
	RandomDieCommon = { Image = "rbxassetid://134706596060875", Size = Vector2.new(512, 512) },
	RandomDieRare = { Image = "rbxassetid://90246830034967", Size = Vector2.new(512, 512) },
	RandomDieEpic = { Image = "rbxassetid://91908562960876", Size = Vector2.new(512, 512) },
	RandomDieLegendary = { Image = "rbxassetid://125074135312831", Size = Vector2.new(512, 512) },
	RandomDieMythic = { Image = "rbxassetid://93218086626840", Size = Vector2.new(512, 512) },
	RandomDieSecret = { Image = "rbxassetid://118969155224377", Size = Vector2.new(512, 512) },
	-- Roll Potion art: Assets/UI/new/real items/potion-icons
	PotionRoll = { Image = "rbxassetid://102117192650059", Size = Vector2.new(512, 512) },
	PotionSuper = { Image = "rbxassetid://120492744374051", Size = Vector2.new(512, 512) }, -- icons/potion/Potion_Super.png
	MatPotionRoll = { Image = "rbxassetid://102117192650059", Size = Vector2.new(512, 512) }, -- the same two as Bag items ("Mat" .. id)
	MatPotionSuper = { Image = "rbxassetid://120492744374051", Size = Vector2.new(512, 512) },
	MatTabletSecret = { Image = "rbxassetid://83637506258906", Size = Vector2.new(428, 467) }, -- icons/shards/export/Shard_Secret.png
	MatTabletExclusive = { Image = "rbxassetid://111076735937715", Size = Vector2.new(873, 955) }, -- icons/shards/export/Shard_Exclusive.png
	ItemCoinTicket = { Image = "rbxassetid://93734368708841", Size = Vector2.new(291, 201) }, -- Bag_ItemCoinTicket.png
	CosLeafyDie = { Image = "rbxassetid://126522423569084", Size = Vector2.new(346, 273) }, -- Bag_CosLeafyDie.png
	CosCrown = { Image = "rbxassetid://135319981707362", Size = Vector2.new(294, 229) }, -- Bag_CosCrown.png
	CosOrbitRing = { Image = "rbxassetid://84809217998528", Size = Vector2.new(371, 220) }, -- Bag_CosOrbitRing.png
	-- Evolution materials (Config/EvoMats): Assets/UI/icons/materials/export, made by tools/make_essence_icons.py
	MatEssenceViolet = { Image = "rbxassetid://73966946591838", Size = Vector2.new(512, 512) },
	MatEssenceAmber = { Image = "rbxassetid://96914615626033", Size = Vector2.new(512, 512) },
	MatEssenceAzure = { Image = "rbxassetid://104398145635748", Size = Vector2.new(512, 512) },
	MatEssenceJade = { Image = "rbxassetid://96462532458712", Size = Vector2.new(512, 512) },
	MatEssenceCrimson = { Image = "rbxassetid://81868740523984", Size = Vector2.new(512, 512) },
	MatEssencePearl = { Image = "rbxassetid://106432513935572", Size = Vector2.new(512, 512) },
	MatEssencePrismatic = { Image = "rbxassetid://77452049249711", Size = Vector2.new(512, 512) },
	MatHexEmber = { Image = "rbxassetid://87101403288214", Size = Vector2.new(512, 512) },
	MatColonySeal = { Image = "rbxassetid://88672883326909", Size = Vector2.new(512, 512) },
	MatRelicL01 = { Image = "rbxassetid://135255900656960", Size = Vector2.new(512, 512) },
	MatRelicL02 = { Image = "rbxassetid://92207418179055", Size = Vector2.new(512, 512) },
	MatRelicL03 = { Image = "rbxassetid://128452584215126", Size = Vector2.new(512, 512) },
	MatRelicL04 = { Image = "rbxassetid://99314143010529", Size = Vector2.new(512, 512) },
	MatRelicL05 = { Image = "rbxassetid://76095671552513", Size = Vector2.new(512, 512) },
	MatRelicL06 = { Image = "rbxassetid://135218758107738", Size = Vector2.new(512, 512) },
	MatRelicL07 = { Image = "rbxassetid://137654103143804", Size = Vector2.new(512, 512) },
	MatRelicL08 = { Image = "rbxassetid://131580347455951", Size = Vector2.new(512, 512) },
	MatRelicL09 = { Image = "rbxassetid://87527181714168", Size = Vector2.new(512, 512) },
	MatRelicL10 = { Image = "rbxassetid://94607698876396", Size = Vector2.new(512, 512) },
	MatRelicL11 = { Image = "rbxassetid://79055782719710", Size = Vector2.new(512, 512) },
	MatRelicL12 = { Image = "rbxassetid://74656588055318", Size = Vector2.new(512, 512) },
	MatRelicL13 = { Image = "rbxassetid://84757986310562", Size = Vector2.new(512, 512) },
	MatRelicM01 = { Image = "rbxassetid://115561531635587", Size = Vector2.new(512, 512) },
	MatRelicM02 = { Image = "rbxassetid://117552939223609", Size = Vector2.new(512, 512) },
	MatRelicM03 = { Image = "rbxassetid://83614396293613", Size = Vector2.new(512, 512) },
	MatRelicM04 = { Image = "rbxassetid://92422714376115", Size = Vector2.new(512, 512) },
	MatRelicM05 = { Image = "rbxassetid://122670384603175", Size = Vector2.new(512, 512) },
	MatRelicM06 = { Image = "rbxassetid://77024118504316", Size = Vector2.new(512, 512) },
	MatRelicM07 = { Image = "rbxassetid://115910753234743", Size = Vector2.new(512, 512) },
	MatRelicM08 = { Image = "rbxassetid://93855222678872", Size = Vector2.new(512, 512) },
	MatRelicM09 = { Image = "rbxassetid://85610270052149", Size = Vector2.new(512, 512) },
	MatRelicS01 = { Image = "rbxassetid://73376506689073", Size = Vector2.new(512, 512) },
	MatRelicS02 = { Image = "rbxassetid://83705796983563", Size = Vector2.new(512, 512) },
	MatRelicS03 = { Image = "rbxassetid://87322905015888", Size = Vector2.new(512, 512) },
	MatRelicS04 = { Image = "rbxassetid://76447892231308", Size = Vector2.new(512, 512) },
	MatRelicS05 = { Image = "rbxassetid://73222828907979", Size = Vector2.new(512, 512) },
	MatRelicS06 = { Image = "rbxassetid://116268291177695", Size = Vector2.new(512, 512) },
	MatRelicS07 = { Image = "rbxassetid://114966306475756", Size = Vector2.new(512, 512) },
	MatRelicL14 = { Image = "rbxassetid://117388190501877", Size = Vector2.new(512, 512) },
	MatRelicL15 = { Image = "rbxassetid://77715508987820", Size = Vector2.new(512, 512) },
	MatRelicM10 = { Image = "rbxassetid://118537484180320", Size = Vector2.new(512, 512) },
	MatRelicM11 = { Image = "rbxassetid://92287550635684", Size = Vector2.new(512, 512) },
	MatRelicS08 = { Image = "rbxassetid://82877071918214", Size = Vector2.new(512, 512) },
	MatRelicS09 = { Image = "rbxassetid://93071189800200", Size = Vector2.new(512, 512) },
	MatRelicS10 = { Image = "rbxassetid://108240513743201", Size = Vector2.new(512, 512) },
	MatRelicS11 = { Image = "rbxassetid://136795104169036", Size = Vector2.new(512, 512) },
	MatRelicS12 = { Image = "rbxassetid://126009126842463", Size = Vector2.new(512, 512) },
	-- Weapon icons: Assets/UI/icons/weapons (ChatGPT, dice-icon style, magenta keyed out)
	WeaponWoodenBat = { Image = "rbxassetid://100970471355548", Size = Vector2.new(512, 512) },
	WeaponIcicle = { Image = "rbxassetid://97144883099394", Size = Vector2.new(512, 512) },
}
