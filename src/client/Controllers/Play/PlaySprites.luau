-- Play menu sprite asset ids (only the sprites the Play menu adds; everything else reuses Bag / Quest Log / lobby sprites).
-- Source PNGs: Assets/UI/new/play menu/export/Play_<Name>.png, cut from the sheets by tools/slice_play.py (Size, Ink and the Rects below
-- are copied from its export/manifest.json; all are export pixels). Same entry format as QuestSprites.
-- Images must be owned by the experience's group (33284082). An empty id renders blank; never guess an id.
-- Slice = SliceCenter for 9-slice sprites only; no Slice = ornate art, draw unsliced by its aspect (PurpleBox is the only 9-slice).
-- Ink = the opaque (alpha >= 160) box inside the export: the art is drawn smaller than its Size by this transparent margin.
-- World* = opaque landscape interiors (no rim; the rim is a live UIStroke). Card / CardSel / Preview = ImageRectOffset/Size crops
-- (x0, y0, x1, y1) for the left-column card (363x148), the selected card (363x168) and the right preview (372x205).

return {
	PlayArrow = {
		Image = "rbxassetid://111030592508089",
		Size = Vector2.new(183, 214),
		Ink = Rect.new(11, 11, 172, 203),
	},
	LaurelL = {
		Image = "rbxassetid://90850050471758",
		Size = Vector2.new(138, 168),
		Ink = Rect.new(11, 11, 126, 157),
	},
	LaurelR = {
		Image = "rbxassetid://86406800916185",
		Size = Vector2.new(140, 168),
		Ink = Rect.new(13, 11, 128, 157),
	},
	WorldDice = {
		Image = "rbxassetid://88260523003357",
		Size = Vector2.new(867, 313),
		Ink = Rect.new(0, 0, 867, 313),
		Card = Rect.new(0, 0, 768, 313),
		CardSel = Rect.new(0, 0, 676, 313),
		Preview = Rect.new(150, 0, 718, 313),
		CardC = Rect.new(0, 0, 768, 313),
	},
	WorldFrost = {
		Image = "rbxassetid://78301219301212",
		Size = Vector2.new(331, 180),
		Ink = Rect.new(0, 0, 331, 180),
		Card = Rect.new(0, 0, 331, 135),
		CardSel = Rect.new(0, 0, 331, 153),
		Preview = Rect.new(2, 0, 329, 180),
		CardC = Rect.new(0, 26, 298, 148),
	},
	WorldMagma = {
		Image = "rbxassetid://77757739631030",
		Size = Vector2.new(317, 180),
		Ink = Rect.new(0, 0, 317, 180),
		Card = Rect.new(0, 0, 317, 129),
		CardSel = Rect.new(0, 0, 317, 147),
		Preview = Rect.new(0, 0, 317, 175),
		CardC = Rect.new(0, 0, 317, 129),
	},
	WorldShadow = {
		Image = "rbxassetid://113653597909595",
		Size = Vector2.new(319, 181),
		Ink = Rect.new(0, 0, 319, 181),
		Card = Rect.new(0, 82, 242, 181),
		CardSel = Rect.new(0, 80, 217, 181),
		Preview = Rect.new(0, 0, 319, 176),
		CardC = Rect.new(0, 82, 242, 181),
	},
	-- New-art sprites (Assets/UI/new/play menu/export/Play_<Name>.png, tools/slice_play.py). Whole assets, no slicing; Ink = the whole export.
	-- Ids are "" until the uploader fills them (the PNG name is in each comment).
	BannerDice = {
		Image = "rbxassetid://124722016600947", -- Assets/UI/icons/menus/world1.png (2026-12-18, Rift Dungeon; moderation was Reviewing at upload)
		Size = Vector2.new(1942, 809), -- the PNG's own pixels: the card crops it with ImageRectSize
		Ink = Rect.new(0, 0, 1942, 809),
	}, -- Play_BannerDice.png
	BannerFrost = {
		Image = "rbxassetid://125045901755523", -- Assets/UI/icons/menus/world2.png
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	}, -- Play_BannerFrost.png
	BannerMagma = {
		Image = "rbxassetid://132455018008470", -- Assets/UI/icons/menus/world3.png (Spiral Town)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	}, -- Play_BannerMagma.png
	BannerSchool = {
		Image = "rbxassetid://115800991167682", -- Assets/UI/icons/menus/world4.png (Cursed School)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerLobby = {
		Image = "rbxassetid://78617046226426", -- Assets/UI/icons/menus/lobby.png (Update Log only)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerUruk = {
		Image = "rbxassetid://84085558824562", -- Assets/UI/icon thumbnails/uruk/log-uruk.png (the Odyssey's unlock show, and the Update Log like the next two)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerSecrets = {
		Image = "rbxassetid://85187439960459", -- log-secrets.png
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerLapis = {
		Image = "rbxassetid://121717825128373", -- log-currency.png
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerCulling = {
		Image = "rbxassetid://93949275911511", -- Assets/UI/icons/menus/raid_culling.png (the second raid)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerWalls = {
		Image = "rbxassetid://121117443064728", -- Assets/UI/icons/menus/raid_walls.png (Legends of Uruk)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerFlood = {
		Image = "rbxassetid://91357005980909", -- Assets/UI/icons/menus/raid_flood.png (Legends of Uruk)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	BannerShibuya = {
		Image = "rbxassetid://122632907006050", -- Assets/UI/icons/menus/raid_shibuya.png (the raid)
		Size = Vector2.new(1942, 809),
		Ink = Rect.new(0, 0, 1942, 809),
	},
	Backdrop = {
		Image = "rbxassetid://87568797935225",
		Size = Vector2.new(1536, 1024),
		Ink = Rect.new(0, 0, 1536, 1024),
	}, -- Assets/UI/play menu/hub/Play_Backdrop.png (the first page)
	Platform = {
		Image = "rbxassetid://134319272010522",
		Size = Vector2.new(1000, 341),
		Ink = Rect.new(0, 0, 1000, 341),
	}, -- Assets/UI/play menu/hub/Play_Platform.png (a team place)
	Start = { Image = "rbxassetid://137516428251478", Size = Vector2.new(458, 120), Ink = Rect.new(0, 0, 458, 120) }, -- Play_Start.png (green button, play arrow, no text)
	Crown = { Image = "rbxassetid://136843704207563", Size = Vector2.new(125, 90), Ink = Rect.new(0, 0, 125, 90) }, -- Play_Crown.png
	StreakFire = {
		Image = "rbxassetid://135127056714655",
		Size = Vector2.new(379, 512),
		Ink = Rect.new(0, 0, 379, 512),
	}, -- Play_StreakFire.png
	Trophy = { Image = "rbxassetid://113168285493063", Size = Vector2.new(109, 97), Ink = Rect.new(0, 0, 109, 97) }, -- Play_Trophy.png
	Crystals = { Image = "rbxassetid://131377800166120", Size = Vector2.new(126, 105), Ink = Rect.new(0, 0, 126, 105) }, -- Play_Crystals.png
	CrownGems = { Image = "rbxassetid://90119331133176", Size = Vector2.new(141, 103), Ink = Rect.new(0, 0, 141, 103) }, -- Play_CrownGems.png
}
