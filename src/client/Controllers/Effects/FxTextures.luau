--!strict
-- Key = texture key (FxTex_*). Texture = "rbxassetid://<id>" once the upload is Approved, else nil and the layer
-- uses the built-in FxCore.EMITTER_TEXTURES key `fallback`. Ids are stored as numbers and joined at load (the preload
-- spec forbids literal asset ids outside *Sprites modules).
export type TextureInfo = { Texture: string?, fallback: string }

local PREFIX = "rbxassetid://"
local function tex(id: number?, fallback: string): TextureInfo
	return table.freeze({ Texture = if id then PREFIX .. tostring(id) else nil, fallback = fallback })
end

return table.freeze({
	FxTex_ArcCircle = tex(86955880873073, "glow"),
	FxTex_BadgePlate = tex(122902205571263, "glow"),
	FxTex_Bolt = tex(88562982833731, "glow"),
	FxTex_Bubble = tex(111064815327685, "glow"),
	FxTex_C09_CoinEmblem = tex(127605098902951, "glow"),
	FxTex_C09_Pips5 = tex(93840377841988, "glow"),
	FxTex_C09_Star5 = tex(88156568426129, "glow"),
	FxTex_C11_DashRing = tex(85263186821313, "glow"),
	FxTex_Chip = tex(71553518622166, "glow"),
	FxTex_Confetti = tex(72227116831011, "glow"),
	FxTex_Crack = tex(136576405616231, "glow"),
	FxTex_Die = tex(nil, "glow"),
	FxTex_Dust = tex(119092860313979, "glow"),
	FxTex_Ember = tex(114302645280635, "glow"),
	FxTex_Flare = tex(86312898513974, "glow"),
	FxTex_Leaf = tex(108845653499736, "glow"),
	FxTex_Mist = tex(127452504695601, "glow"),
	FxTex_R02_Fork = tex(132051159962079, "glow"),
	FxTex_RingThick = tex(113684525967356, "glow"),
	FxTex_RingThin = tex(95303698623369, "glow"),
	FxTex_Ripple = tex(105479596728683, "glow"),
	FxTex_Shockwave = tex(128028618536146, "glow"),
	FxTex_Smoke1 = tex(99120724583981, "glow"),
	FxTex_Smoke2 = tex(91308055804133, "glow"),
	FxTex_SoftGlow = tex(75674474450353, "glow"),
	FxTex_Sparkle4 = tex(70948465469830, "glow"),
	FxTex_Spiral = tex(84709713434245, "glow"),
	FxTex_Star12 = tex(137678787464212, "glow"),
	FxTex_Star4 = tex(124605263732317, "glow"),
	FxTex_Star8 = tex(95524991210836, "glow"),
	FxTex_StarBurst = tex(80276851770301, "glow"),
	FxTex_StarFine = tex(120559823432464, "glow"),
	FxTex_Streak = tex(96283547952100, "glow"),
	FxTex_Wisp1 = tex(124176910135904, "glow"),
	FxTex_S01_FlameTongue = tex(133091326663640, "glow"),
	FxTex_S01_FlamePuff = tex(88035769534284, "glow"),
	FxTex_S01_PaintFireball = tex(110254964569810, "glow"),
	FxTex_M05_Coin = tex(139775986424350, "glow"),
	FxTex_M04_Card = tex(107581758567653, "glow"),
	FxTex_StreakClean = tex(123555180752342, "glow"),
	FxTex_L03_Rays2 = tex(80925487538410, "glow"),
	FxTex_M02_CoronaRing2 = tex(112086942202519, "glow"),
	FxTex_S01_Starburst2 = tex(83352643325687, "glow"),
	FxTex_L07_Slash3 = tex(123535035625519, "glow"),
	FxTex_C08_Leaf3 = tex(122886016881164, "glow"),
	FxTex_L04_Chip4 = tex(120169891556124, "glow"),
	FxTex_StreakRev = tex(108341670116952, "glow"),
	FxTex_CrystalShard = tex(78387537948297, "glow"),
	FxTex_CurlSmoke2 = tex(83986834321511, "glow"),
	FxTex_M04_SuitDiamond = tex(114410242408223, "glow"),
	FxTex_M04_SuitSpade = tex(95479305461469, "glow"),
	FxTex_ThinStreak = tex(84768055748756, "glow"),
	FxTex_W2IceSpark = tex(111508000793795, "glow"),
	FxTex_W2IceGlint = tex(79875964086067, "glow"),
	FxTex_W2Snowflake = tex(96258015962675, "glow"),
	FxTex_W2GroundCrack = tex(102530019207122, "glow"),
	FxTex_W2Facet = tex(131257279706068, "glow"),
	FxTex_W2Updraft = tex(107308400588736, "glow"),
	FxTex_W2ShardA = tex(98946905206565, "glow"),
	FxTex_W2ShardB = tex(95494464773862, "glow"),
	FxTex_W2Pillar4 = tex(127722610375845, "glow"),
	FxTex_W2CrackVein = tex(121588509395884, "glow"),
	FxTex_KA_CrackNet = tex(85884131033943, "glow"),
	FxTex_KA_GooSplat = tex(112117570528566, "glow"),
	FxTex_KA_SpikeFan = tex(98152720275583, "glow"),
	FxTex_MO_SpikeRing = tex(104284866122923, "glow"), -- Mage Orc sprite, tools/enemies/w1/gen_mageorc_sprites.py
	FxTex_CK_Burst12 = tex(85669446767512, "glow"), -- Crimson Knight sprite, tools/enemies/w1/gen_ck_vfx_sprites.py
	FxTex_CK_CrackWeb = tex(100598935181009, "glow"), -- Crimson Knight sprite, tools/enemies/w1/gen_ck_vfx_sprites.py
	FxTex_CK_RuneSeal = tex(84157856966950, "glow"), -- Crimson Knight sprite, tools/enemies/w1/gen_ck_vfx_sprites.py
	FxTex_C04_Drop = tex(97923890606265, "glow"), -- uploaded 2026-12-17 (C04/C05 W1 Commons, tools/gen_dice_w1_commons2_sprites.py; docs/DICE_VFX_W1_COMMONS2_TEXTURES.md)
	FxTex_ManaMote = tex(90965648233487, "glow"), -- uploaded 2026-12-17 (C01 soft diamond mote), Assets/UI/vfx/dice/C01, docs/DICE_VFX_W1_COMMONS_TEXTURES.md
	FxTex_DiamondSigil = tex(107207146531976, "glow"), -- uploaded 2026-12-17 (E01 nested diamond sigil), Assets/UI/vfx/dice/E01, docs/DICE_VFX_W1_EPICS_TEXTURES.md
	FxTex_OathBlade = tex(86771508351057, "glow"), -- uploaded 2026-12-17 (S04 thin sword, point right), Assets/UI/vfx/dice/S04, tools/gen_w1_secrets_sprites.py, docs/DICE_VFX_W1_SECRETS_TEXTURES.md
	FxTex_DreadMark = tex(95232310198749, "glow"), -- uploaded 2026-12-17 (M01 ring with three flame tongues), Assets/UI/vfx/dice/M01, tools/gen_w1_legmyth_sprites.py, docs/DICE_VFX_W1_LEGMYTH_TEXTURES.md
	FxTex_BladeRose = tex(127716625451587, "glow"), -- uploaded 2026-12-17 (S04 grand secret sprite), Assets/UI/vfx/dice/S04, tools/gen_w1_grand_secrets_sprites.py
	FxTex_BloodBead = tex(129421540949853, "glow"), -- uploaded 2026-12-17 (S04 grand secret sprite), Assets/UI/vfx/dice/S04, tools/gen_w1_grand_secrets_sprites.py
	FxTex_SoulWisp = tex(126447091968199, "glow"), -- uploaded 2026-12-17 (S03 grand secret sprite), Assets/UI/vfx/dice/S03, tools/gen_w1_grand_secrets_sprites.py
	FxTex_OrbitDiamonds = tex(116041534565920, "glow"), -- uploaded 2026-12-17 (E01 ring carrying six diamonds), Assets/UI/vfx/dice/E01, tools/gen_w1_grand_epicrare_sprites.py
	FxTex_CoinRing = tex(80727828690046, "glow"), -- uploaded 2026-12-17 (R02 ring of eight coins), Assets/UI/vfx/dice/R02, tools/gen_w1_grand_epicrare_sprites.py
	FxTex_DreadSpikeRing = tex(135375681551263, "glow"), -- uploaded 2026-12-17 (M01 grand per-ability sprite), Assets/UI/vfx/dice/M01, tools/gen_w1_grand_legmyth_sprites.py
	FxTex_W1ManaRing = tex(137280128726152, "glow"), -- uploaded 2026-12-17 (C01 grand W1 Commons idle/ability sprite), Assets/UI/vfx/dice/C01, tools/gen_w1_grand_commons_sprites.py
	FxTex_PipFeathers = tex(97296402398128, "glow"), -- uploaded 2026-12-17 (pip-tier accent), Assets/UI/vfx/dice/pips, tools/gen_w1_pip_sprites.py
	FxTex_PipWisp = tex(94784028819036, "glow"), -- uploaded 2026-12-17 (pip-tier accent), Assets/UI/vfx/dice/pips, tools/gen_w1_pip_sprites.py
	FxTex_RailTrack = tex(112140567154616, "glow"), -- uploaded 2026-12-17 (LEG_A L04 idle / ability sprite), Assets/UI/vfx/dice/L04, tools/gen_lms_lega_sprites.py
	-- Legendary identity sprites (tools/gen_lms_legb_sprites.py).
	FxTex_SealTag = tex(97596651734980, "glow"), -- L07
	-- Secret identity sprites (tools/gen_lms_secret_sprites.py).
	FxTex_SilkBand = tex(102601727052041, "glow"), -- a ribbon for Beams (World 3 bosses)
	FxTex_JokerSeal = tex(127854371933921, "glow"), -- M05 card-suit floor seal, tools/gen_joker_growth_sprites.py
	FxTex_BloomSeal = tex(121251556848890, "glow"), -- M06 petal shockwave ring
	FxTex_LightShaft = tex(135584706678082, "glow"), -- M05 / M06 light column (MythicBuild.shaft)
}) :: { [string]: TextureInfo }
