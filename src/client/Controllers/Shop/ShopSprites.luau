-- Shop menu sprite asset ids: whole product art, cut by tools/slice_shop.py from Assets/UI/new/shop menu/sheets/ into
-- Assets/UI/new/shop menu/export/Shop_<Name>.png (Size = export px, Ink = the whole image: every cut is a tight crop, never sliced).
-- Window, tabs, close X, pills, Coin and Gem are the shared ones (SharedSprites, Sprites). Images must be owned by group 33284082.
-- An empty id renders blank; never guess an id (the overseer's uploader fills them).

return {
	GoldMarketBanner = {
		Image = "rbxassetid://103733903454100",
		Size = Vector2.new(1130, 170),
		Ink = Rect.new(0, 0, 1130, 170),
	}, -- Assets/UI/shop menu/market/GoldMarketBanner.png
	RaidShopBanner = {
		Image = "rbxassetid://74641853424701",
		Size = Vector2.new(1130, 170),
		Ink = Rect.new(0, 0, 1130, 170),
	}, -- Assets/UI/shop menu/market/RaidShopBanner.png
	OdysseyShopBanner = {
		Image = "rbxassetid://133422964903287",
		Size = Vector2.new(1130, 170),
		Ink = Rect.new(0, 0, 1130, 170),
	}, -- Assets/UI/shop menu/market/OdysseyShopBanner.png
	HeroArt = {
		Image = "rbxassetid://75577328346501",
		Size = Vector2.new(1024, 1024),
		Ink = Rect.new(0, 0, 1024, 1024),
	}, -- StarterPack_v2.png
	MythArt = {
		Image = "rbxassetid://76663562324550",
		Size = Vector2.new(1024, 1024),
		Ink = Rect.new(0, 0, 1024, 1024),
	}, -- MythicBundle_v2.png (Assets/UI/icons/shop, group 33284082)
	ShibuyaArt = {
		Image = "rbxassetid://97313630534621",
		Size = Vector2.new(1024, 1024),
		Ink = Rect.new(0, 0, 1024, 1024),
	}, -- ShibuyaBundle.png
	CullingArt = {
		Image = "rbxassetid://86972931357557",
		Size = Vector2.new(1024, 1024),
		Ink = Rect.new(0, 0, 1024, 1024),
	}, -- CullingBundle.png
	GemBag = { Image = "rbxassetid://74905164109034", Size = Vector2.new(178, 189), Ink = Rect.new(0, 0, 178, 189) }, -- Shop_GemBag.png
	ChestOpenGems = {
		Image = "rbxassetid://135207190790007",
		Size = Vector2.new(201, 188),
		Ink = Rect.new(0, 0, 201, 188),
	}, -- Shop_ChestOpenGems.png
	BundleGemGroup = {
		Image = "rbxassetid://121074493367429",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gem_Group.png
	BundleGemPouch = {
		Image = "rbxassetid://123701064635718",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gem_Pouch.png
	BundleGemBarrel = {
		Image = "rbxassetid://122221443243811",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gem_Barrel.png
	BundleGemChest = {
		Image = "rbxassetid://127242907583305",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gem_Chest.png
	BundleLapisGroup = {
		Image = "rbxassetid://136188544272437",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Lapis_Group.png
	BundleLapisPouch = {
		Image = "rbxassetid://89165532466213",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Lapis_Pouch.png
	BundleLapisBarrel = {
		Image = "rbxassetid://71634068708732",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Lapis_Barrel.png
	BundleLapisChest = {
		Image = "rbxassetid://77336091740661",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Lapis_Chest.png
	BundleGoldPouch = {
		Image = "rbxassetid://92792500530245",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gold_Pouch.png
	BundleGoldBarrel = {
		Image = "rbxassetid://120040831155097",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gold_Barrel.png
	BundleGoldChest = {
		Image = "rbxassetid://117815173724608",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gold_Chest.png
	BundleTraitGroup = {
		Image = "rbxassetid://113032252068363",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Trait_Group.png
	BundleTraitPouch = {
		Image = "rbxassetid://109281383553353",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Trait_Pouch.png
	BundleTraitBarrel = {
		Image = "rbxassetid://79650434674122",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Trait_Barrel.png
	BundleTraitChest = {
		Image = "rbxassetid://103593083896974",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Trait_Chest.png
	BundleGoldGroup = {
		Image = "rbxassetid://78770561224044",
		Size = Vector2.new(512, 512),
		Ink = Rect.new(0, 0, 512, 512),
	}, -- Bundle_Gold_Group.png
	Clover = { Image = "rbxassetid://111437107375643", Size = Vector2.new(179, 191), Ink = Rect.new(0, 0, 179, 191) }, -- Shop_Clover.png
	Crown = { Image = "rbxassetid://96910090967843", Size = Vector2.new(230, 188), Ink = Rect.new(0, 0, 230, 188) }, -- Shop_Crown.png
	VipPass = { Image = "rbxassetid://126869110345567", Size = Vector2.new(512, 512), Ink = Rect.new(0, 0, 512, 512) }, -- VIP game pass badge (Assets/UI/new/shop menu/gamepasses/VIP.png, Image asset in group 33284082)
	AutoRollPass = {
		Image = "rbxassetid://108728319331370",
		Size = Vector2.new(1254, 1254),
		Ink = Rect.new(0, 0, 1254, 1254),
	}, -- Auto Roll pass badge (Assets/UI/new/shop menu/gamepasses/AutoRoll.png, group 33284082)
	DisplayAllPass = {
		Image = "rbxassetid://81828588375105",
		Size = Vector2.new(1254, 1254),
		Ink = Rect.new(0, 0, 1254, 1254),
	}, -- Display All pass badge (Assets/UI/icons/shop/DisplayAll.png, group 33284082)
	TripleSpeedPass = {
		Image = "rbxassetid://112353627123148",
		Size = Vector2.new(1254, 1254),
		Ink = Rect.new(0, 0, 1254, 1254),
	}, -- 3x Speed pass badge (Assets/UI/icons/shop/3xSpeed.png, group 33284082)
	Robux = { Image = "rbxassetid://74672180062997", Size = Vector2.new(94, 104), Ink = Rect.new(0, 0, 94, 104) }, -- Shop_Robux.png
}
