--!strict
-- Per-ability pip recipes of the 17 World 1 dice (docs/DICE_PIP_VISUALS.md). Pure data. W1PipTier merges them on top of its
-- baseline scale: for the beat `key` of die `id`, tier 3 (pips 5-6) adds the `t3` layers, tier 4 (pip 7) adds `t3` and `t4`.
-- Keys: "fire", "flight", "hit" (normal / heavy / boss) and every ability beat NAME of the profile (incl. loop beats).
-- A layer is L(shape, texture, colour, delayMs?, size?, count?):
--   shape    burst (chips out) | fan (narrow spray) | pop (one camera-facing flash) | ring (flat ground ring) | column (rising stream) |
--            rain (falls from above) | echo (the beat's strongest emitter again, delayed, other sprite) | tint (recolours the strongest emitter)
--   texture  an FxTex key without the prefix (kit sprite of the die's own family, or its Pip sprite)
--   colour   h = hot/mid ramp, m = mid/cool, c = cool/mid, or "#RRGGBB" over hot
-- Loop / hold beats take `tint` only (they hold until cancelled). Each recipe is distinct inside its die (spec).

local R = {}

local function L(shape: string, tex: string, col: string, delay: number?, size: number?, count: number?)
	return { shape = shape, tex = tex, col = col, delay = delay or 0, size = size, count = count }
end
local function r(t3: { any }, t4: { any }?)
	return { t3 = t3, t4 = t4 or {} }
end

R.SHAPES = table.freeze({
	burst = true,
	fan = true,
	pop = true,
	ring = true,
	column = true,
	rain = true,
	echo = true,
	tint = true,
})

R.DATA = {
	C01 = {
		fire = r({ L("fan", "ManaMote", "h") }, { L("burst", "CrystalShard", "m") }),
		flight = r({ L("burst", "ManaMote", "m") }, { L("fan", "Star4", "h") }),
		hit = r({ L("pop", "Star4", "h") }, { L("ring", "Shockwave", "m"), L("burst", "CrystalShard", "h", 60) }),
		splash_charge = r({ L("ring", "W1ManaRing", "m") }, { L("column", "ManaMote", "h") }),
		splash = r(
			{ L("burst", "CrystalShard", "h") },
			{ L("ring", "Shockwave", "m", 80), L("pop", "Star4", "h", 40) }
		),
		fill = r({ L("column", "ManaMote", "m") }, { L("burst", "PipShard", "h") }),
		fill_big = r({ L("ring", "HexMark", "m") }, { L("column", "CrystalShard", "h"), L("pop", "Star4", "h", 120) }),
		overflow_cast = r({ L("ring", "W1ManaRing", "h") }, { L("rain", "ManaMote", "h") }),
		overflow = r({ L("fan", "CrystalShard", "h") }, { L("echo", "Shockwave", "m", 150), L("burst", "Chip", "h") }),
	},
	C02 = {
		fire = r({ L("fan", "ThinStreak", "h") }, { L("burst", "C02_Dart", "m") }),
		flight = r({ L("burst", "SpeedChevron", "m") }, { L("fan", "PipWindArcs", "h") }),
		hit = r({ L("pop", "StarBurst", "h") }, { L("ring", "CK_DashRing", "m"), L("burst", "C02_Dart", "h", 50) }),
		echo = r({ L("burst", "DaggerGhost", "m") }, { L("echo", "Streak", "h", 120) }),
		rush = r({ L("fan", "SpeedChevron", "h") }, { L("ring", "W1WindRing", "m") }),
		rush_hold = r({ L("tint", "", "h") }, { L("tint", "", "c") }),
		flurry = r({ L("burst", "C02_Dart", "h") }, { L("fan", "CK_Crescent", "m") }),
		flurry_blur = r({ L("rain", "ThinStreak", "m") }, { L("burst", "PipWindArcs", "h", 60) }),
		flurry_fin = r(
			{ L("pop", "StarBurst", "h") },
			{ L("ring", "CK_DashRing", "h"), L("burst", "DaggerGhost", "m", 80) }
		),
	},
	C03 = {
		fire = r({ L("burst", "Dust", "m") }, { L("fan", "PipRake", "h") }),
		flight = r({ L("burst", "CrystalShard", "m") }, { L("fan", "C06_Snowflake2", "h") }),
		hit = r({ L("pop", "HexMark", "h") }, { L("ring", "Shockwave", "m"), L("burst", "Chip", "h", 40) }),
		quake = r({ L("ring", "KA_CrackNet", "m") }, { L("burst", "CrystalShard", "h", 100) }),
		quake_snow = r({ L("rain", "C06_Snowflake2", "h") }, { L("column", "Mist", "m") }),
		crack = r({ L("burst", "CK_CrackLine", "h") }, { L("ring", "Crack", "m") }),
		slam_windup = r({ L("column", "Dust", "m") }, { L("burst", "PipRake", "h") }),
		slam = r(
			{ L("ring", "Crack", "h") },
			{ L("burst", "CrystalShard", "m", 80), L("echo", "Shockwave", "m", 200) }
		),
		slam_stun = r({ L("burst", "PipRake", "h") }, { L("ring", "W1FrostBreath", "m") }),
	},
	C04 = {
		fire = r({ L("fan", "C04_Drop", "m") }, { L("burst", "PipFangDrops", "h") }),
		flight = r({ L("burst", "Bubble", "m") }, { L("fan", "C04_FangFlash", "h") }),
		hit = r(
			{ L("pop", "C04_FangFlash", "h") },
			{ L("burst", "KA_GooSplat", "m"), L("ring", "W1VenomPool", "m", 40) }
		),
		rend = r({ L("burst", "C04_Drop", "h") }, { L("fan", "C04_FangFlash", "m", 60) }),
		pair = r({ L("ring", "W1VenomPool", "h") }, { L("burst", "Sparkle4", "h") }),
		orbit = r({ L("burst", "Spiral", "m") }, { L("column", "Bubble", "h") }),
		orbit_motes = r({ L("pop", "MandibleCrescent", "h") }, { L("burst", "C04_Drop", "m", 60) }),
	},
	C05 = {
		fire = r({ L("fan", "ArrowStreak", "h") }, { L("pop", "C05_LensFlare", "h") }),
		flight = r({ L("burst", "ThinStreak", "m") }, { L("burst", "PipSightTicks", "h") }),
		hit = r({ L("pop", "C05_LensFlare", "h") }, { L("ring", "C05_RuneCircle", "m"), L("burst", "Chip", "h") }),
		mark = r({ L("ring", "C05_Reticle", "h") }, { L("burst", "PipSightTicks", "h") }),
		last = r({ L("column", "HardGlow", "m") }, { L("ring", "W1SightRing", "h") }),
		last_fall = r({ L("rain", "ArrowStreak", "h") }, { L("burst", "Chip", "m") }),
		last_land = r(
			{ L("ring", "C05_RuneCircle", "h") },
			{ L("pop", "C05_LensFlare", "h", 50), L("burst", "Sparkle4", "m") }
		),
		pierce = r({ L("fan", "ArrowStreak", "h") }, { L("echo", "ThinStreak", "m", 120) }),
		pierce_victim = r({ L("burst", "Chip", "m") }, { L("pop", "C05_LensFlare", "h", 40) }),
	},
	R01 = {
		fire = r({ L("fan", "StreakClean", "h") }, { L("burst", "PipChevrons", "h") }),
		flight = r({ L("burst", "R07_Glint2", "m") }, { L("fan", "E12_Chevrons2", "h") }),
		hit = r({ L("pop", "Star8", "h") }, { L("ring", "RankSigil", "m"), L("burst", "Chip", "h") }),
		rankup_flare = r({ L("column", "E12_Chevrons2", "h") }, { L("pop", "StarBurst", "h") }),
		rankup = r({ L("burst", "RankSigil", "h") }, { L("ring", "HexMark", "m") }),
		pass = r({ L("fan", "R07_Glint2", "h") }, { L("burst", "PipChevrons", "m", 80) }),
		exam = r({ L("ring", "VerdictScale", "h") }, { L("column", "StreakClean", "m") }),
		exam_hang = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		judgement_sweep = r({ L("fan", "StarBurst", "h") }, { L("echo", "Star8", "m", 140) }),
		judgement = r({ L("ring", "RankSigil", "h") }, { L("rain", "VerdictScale", "h"), L("pop", "Star8", "h", 100) }),
	},
	R02 = {
		fire = r({ L("burst", "R07_Coin2", "h") }, { L("fan", "PipCoinStar", "h") }),
		flight = r({ L("burst", "Sparkle4", "m") }, { L("burst", "E13_Coin3", "h") }),
		hit = r({ L("pop", "R02_Starburst", "h") }, { L("ring", "CoinRing", "m"), L("burst", "R07_Coin2", "h", 40) }),
		stipend = r({ L("rain", "E13_Coin3", "h") }, { L("ring", "RingThick", "m") }),
		bounty = r({ L("burst", "C09_CoinEmblem", "h") }, { L("pop", "R02_Starburst", "h", 60) }),
		bounty_boss = r(
			{ L("ring", "CoinRing", "h") },
			{ L("rain", "R07_Coin2", "h"), L("burst", "PipCoinStar", "m", 100) }
		),
		freebie = r({ L("column", "KA_Plus", "h") }, { L("burst", "Sparkle4", "h") }),
		spoils = r({ L("fan", "ScrollRibbon", "m") }, { L("rain", "E13_Coin3", "m") }),
		jackpot_cast = r({ L("ring", "PipCoinStar", "h") }, { L("column", "C09_CoinEmblem", "h") }),
		jackpot = r(
			{ L("rain", "R07_Coin2", "#FFD54A") },
			{ L("burst", "R02_Starburst", "h"), L("ring", "CoinRing", "h", 150) }
		),
	},
	R03 = {
		fire = r({ L("burst", "Ember", "m") }, { L("fan", "PipHoneycomb", "h") }),
		flight = r({ L("burst", "AntTrail", "m") }, { L("fan", "MandibleCrescent", "h") }),
		hit = r({ L("pop", "MandibleCrescent", "h") }, { L("ring", "R03_HaloRing", "m"), L("burst", "Chip", "h") }),
		brood = r({ L("burst", "AntSilhouette", "h") }, { L("ring", "R03_HaloRing", "m") }),
		brood_bite = r({ L("fan", "MandibleCrescent", "h") }, { L("burst", "PipHoneycomb", "h") }),
		gnaw = r({ L("burst", "Chip", "m") }, { L("column", "CurlSmoke1", "m") }),
		frenzy = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		colony = r(
			{ L("rain", "AntSilhouette", "h") },
			{ L("ring", "PipHoneycomb", "m"), L("burst", "Ember", "h", 100) }
		),
		colony_bite = r({ L("pop", "MandibleCrescent", "m") }, { L("burst", "AntTrail", "h", 50) }),
		hatch = r({ L("ring", "PipHoneycomb", "m") }, { L("burst", "Ember", "h", 80) }),
	},
	R04 = {
		fire = r({ L("fan", "C04_FangFlash", "h") }, { L("burst", "PipTripleBite", "h") }),
		flight = r({ L("burst", "Wisp1", "m") }, { L("fan", "CK_Crescent", "h") }),
		hit = r({ L("pop", "StarBurst", "h") }, { L("ring", "FangRing", "m"), L("burst", "C04_FangFlash", "h", 40) }),
		triplebite = r({ L("burst", "CK_Crescent", "h") }, { L("ring", "PipTripleBite", "m") }),
		lockjaw = r({ L("ring", "CK_Chain", "h") }, { L("burst", "ChainLink", "h") }),
		glare = r({ L("pop", "ThreeEyes", "h") }, { L("ring", "FangRing", "m") }),
		glare_hang = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		packhowl = r({ L("column", "Wisp1", "m") }, { L("burst", "Ember", "h") }),
		fangstorm = r({ L("rain", "C04_FangFlash", "h") }, { L("burst", "CK_Chain", "m", 80) }),
		hellbite_sweep = r({ L("fan", "Ember", "h") }, { L("echo", "CK_Crescent", "h", 140) }),
		hellbite = r({ L("ring", "PipTripleBite", "h") }, { L("pop", "StarBurst", "h"), L("rain", "Ember", "h", 80) }),
	},
	E01 = {
		fire = r({ L("fan", "StreakClean", "h") }, { L("burst", "PipEclipse", "h") }),
		flight = r({ L("burst", "CurlSmoke1", "m") }, { L("fan", "UmbraCard", "h") }),
		hit = r(
			{ L("pop", "DiamondSigil", "h") },
			{ L("ring", "OrbitDiamonds", "m"), L("burst", "E02_MirrorDiamond2", "h") }
		),
		echo = r({ L("burst", "UmbraCard", "h") }, { L("echo", "DiamondSigil", "m", 150) }),
		rise = r({ L("column", "CurlSmoke1", "m") }, { L("ring", "PipEclipse", "h") }),
		surge = r({ L("ring", "DiamondSigil", "h") }, { L("burst", "E02_MirrorDiamond2", "h") }),
		extract = r({ L("ring", "OrbitDiamonds", "h") }, { L("rain", "UmbraCard", "h") }),
		extract_ring = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
	},
	E02 = {
		fire = r({ L("burst", "Dust", "m") }, { L("fan", "PipEyeGlyph", "h") }),
		flight = r({ L("burst", "HardGlow", "m") }, { L("fan", "KneelChevron", "h") }),
		hit = r({ L("pop", "Star8", "h") }, { L("ring", "GlyphRing", "m"), L("burst", "Chip", "h") }),
		kneel = r({ L("column", "KneelChevron", "h") }, { L("ring", "MO_SpikeRing", "m") }),
		threshold = r({ L("ring", "GlyphRing", "h") }, { L("burst", "PipEyeGlyph", "h") }),
		tribute = r({ L("burst", "PrayHands", "h") }, { L("column", "HardGlow", "h") }),
		tribute_flow = r({ L("fan", "Chip", "m") }, { L("burst", "Sparkle4", "h") }),
		prostrate = r({ L("ring", "RingThick", "h") }, { L("rain", "Dust", "m") }),
		reckoning = r({ L("burst", "W2CrackVein", "h") }, { L("ring", "CK_Lock", "h") }),
		reckoning_mark = r({ L("pop", "PrayHands", "h") }, { L("burst", "Star8", "h") }),
	},
	E03 = {
		fire = r({ L("fan", "W2IceSpark", "h") }, { L("burst", "PipSnowflake", "h") }),
		flight = r({ L("burst", "W2IceGlint", "m") }, { L("fan", "IcicleFan", "h") }),
		hit = r({ L("pop", "W2FrostBurst", "h") }, { L("ring", "W2FrostRing", "m"), L("burst", "CrystalShard", "h") }),
		spikes = r({ L("burst", "CrystalShard", "h") }, { L("ring", "FrostCrown", "m") }),
		rime = r({ L("column", "Mist", "m") }, { L("burst", "C06_Snowflake2", "h") }),
		coldsnap = r({ L("ring", "W2GroundFrost", "h") }, { L("pop", "W2FrostBurst", "h") }),
		holdline = r({ L("fan", "IcicleFan", "m") }, { L("burst", "W2IceSpark", "h") }),
		ricochet = r({ L("fan", "W2IceGlint", "h") }, { L("echo", "C06_Snowflake2", "m", 120) }),
		ricochet_hit = r({ L("burst", "W2IceSpark", "m") }, { L("ring", "W2FrostRing", "h") }),
		deepwinter = r(
			{ L("rain", "C06_Snowflake2", "h") },
			{ L("ring", "FrostCrown", "h"), L("burst", "PipSnowflake", "h", 100) }
		),
		deepwinter_snow = r({ L("column", "Mist", "h") }, { L("burst", "CometHead", "m") }),
		deepwinter_shell = r({ L("ring", "E03_Shell", "h") }, { L("pop", "W2IceGlint", "h") }),
	},
	L01 = {
		fire = r({ L("fan", "WingRibbon", "h") }, { L("burst", "PipScutes", "h") }),
		flight = r({ L("burst", "Ember", "m") }, { L("fan", "Bolt", "h") }),
		hit = r({ L("pop", "Star12", "h") }, { L("ring", "ShellScales", "m"), L("burst", "Chip", "h") }),
		dive = r({ L("fan", "WingRibbon", "m") }, { L("echo", "CK_Crescent", "m", 120) }),
		gorge = r({ L("burst", "DevourOrb", "h") }, { L("ring", "KA_RuneRing", "m") }),
		gorgebrute = r({ L("ring", "Shockwave", "h") }, { L("burst", "DevourOrb", "m", 60) }),
		molt = r({ L("burst", "ShellScales", "h") }, { L("column", "Sparkle4", "h") }),
		brood = r({ L("ring", "SwarmDisc", "h") }, { L("rain", "Ember", "m") }),
		brood_drop = r({ L("rain", "SwarmDisc", "m") }, { L("burst", "PipScutes", "m") }),
		feast = r({ L("pop", "C04_FangFlash", "m", 0, 1.7) }, { L("pop", "Sparkle4", "h", 60, 1.1) }),
		wingslash = r({ L("fan", "CK_Crescent", "h") }, { L("burst", "WingRibbon", "h") }),
		apex = r({ L("pop", "Star12", "m") }, { L("ring", "MO_SpikeRing", "h") }),
		apex_burst = r({ L("burst", "Bolt", "h") }, { L("fan", "Ember", "m") }),
		apex_aura = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		apex_impact = r({ L("ring", "KA_Plus", "h") }, { L("pop", "Star12", "h", 60), L("rain", "Ember", "h") }),
	},
	L02 = {
		fire = r({ L("fan", "Ember", "h") }, { L("burst", "PipSpears", "h") }),
		flight = r({ L("burst", "S01_FlamePuff", "m") }, { L("fan", "S01_FlameTongue", "h") }),
		hit = r({ L("pop", "Star8", "h") }, { L("ring", "WarChantRing", "m"), L("burst", "Spike", "h") }),
		crush = r({ L("burst", "Spike", "h") }, { L("ring", "GravitySpoke", "m") }),
		chant = r({ L("ring", "WarChantRing", "h") }, { L("column", "Ember", "h") }),
		pyre = r({ L("column", "S01_FlameTongue", "h") }, { L("burst", "PipSpears", "h") }),
		pyre_loop = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		collapse = r({ L("ring", "MO_RuneSeal", "h") }, { L("rain", "Ember", "h") }),
		blast = r({ L("pop", "Ember", "h", 0, 1) }, { L("pop", "Star4", "m", 50, 1.2) }),
		collapse_blast = r(
			{ L("pop", "Star8", "m") },
			{ L("ring", "KA_RuneRing", "m"), L("burst", "S01_FlamePuff", "h") }
		),
		collapse_orb = r({ L("burst", "CometHead", "h") }, { L("fan", "Ember", "m") }),
		collapse_hellfire = r(
			{ L("column", "HellPillar", "h") },
			{ L("ring", "WarChantRing", "h", 100), L("rain", "S01_FlameTongue", "m") }
		),
	},
	M01 = {
		fire = r({ L("fan", "S01_FlameTongue", "h") }, { L("burst", "PipFeathers", "h") }),
		flight = r({ L("burst", "Ember", "m") }, { L("fan", "FlameStream", "h") }),
		hit = r({ L("pop", "Star12", "h") }, { L("ring", "DreadSpikeRing", "m"), L("burst", "S01_FlamePuff", "h") }),
		breath = r({ L("fan", "FlameStream", "h") }, { L("burst", "PipFeathers", "h") }),
		contagion = r({ L("burst", "DreadMark", "h") }, { L("ring", "CK_OathSeal", "m") }),
		contagion_mark = r({ L("pop", "DreadMark", "h") }, { L("burst", "CK_Chain", "h") }),
		terror = r({ L("ring", "KA_RuneRing", "h") }, { L("column", "Ember", "h") }),
		terror_loop = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		wyrm = r({ L("column", "S01_FlamePuff", "h") }, { L("fan", "FlameCrown", "h") }),
		roar = r({ L("ring", "DreadSpikeRing", "h") }, { L("rain", "Ember", "h") }),
		roar_crown = r({ L("pop", "FlameCrown", "h") }, { L("burst", "PipFeathers", "h", 60) }),
		roar_mark = r({ L("burst", "DreadMark", "m") }, { L("ring", "CK_DashRing", "m") }),
		roar_mark_boss = r({ L("ring", "CK_OathSeal", "h") }, { L("pop", "Star12", "h") }),
		roar_howl = r(
			{ L("column", "FlameStream", "h") },
			{ L("ring", "DreadSpikeRing", "h", 100), L("rain", "S01_FlamePuff", "m") }
		),
	},
	S03 = {
		fire = r({ L("fan", "Wisp2", "h") }, { L("burst", "PipWisp", "h") }),
		flight = r({ L("burst", "SoulWisp", "m") }, { L("fan", "StreakRev", "h") }),
		hit = r({ L("pop", "Star12", "h") }, { L("ring", "MO_RuneSeal", "m"), L("burst", "SoulWisp", "h") }),
		drain = r({ L("burst", "SoulWisp", "h") }, { L("column", "Wisp1", "h") }),
		rise = r({ L("column", "SoulSpiral", "h") }, { L("burst", "ReaperSkull", "h") }),
		reckon = r({ L("ring", "KA_RuneRing", "h") }, { L("burst", "PipWisp", "h") }),
		cower = r({ L("pop", "FearEye", "h") }, { L("burst", "Smoke2", "m") }),
		seize = r({ L("burst", "ShackleCuff", "h") }, { L("ring", "KA_CrackNet", "m") }),
		chainbolt = r({ L("fan", "E14_Bolt3", "h") }, { L("echo", "CK_Chain", "h", 120) }),
		chainbolt_hit = r({ L("pop", "Star12", "m") }, { L("ring", "ArcCircle", "h") }),
		muster = r({ L("ring", "MO_RuneSeal", "h") }, { L("rain", "ShadowSoldier", "h") }),
		muster_domain = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		march = r({ L("fan", "ShadowSoldier", "h") }, { L("column", "Smoke2", "h") }),
		muster_army = r(
			{ L("burst", "ShadowSoldier", "h") },
			{ L("ring", "KA_RuneRing", "m"), L("rain", "SoulWisp", "h", 100) }
		),
		muster_seize = r(
			{ L("burst", "ShackleCuff", "m") },
			{ L("pop", "ReaperSkull", "h"), L("ring", "SoulSpiral", "h", 80) }
		),
	},
	S04 = {
		fire = r({ L("fan", "BloodBead", "h") }, { L("burst", "PipBloodBlade", "h") }),
		flight = r({ L("burst", "BloodBead", "m") }, { L("fan", "OathBlade", "h") }),
		hit = r({ L("pop", "CK_Burst8", "h") }, { L("ring", "CK_DashRing", "m"), L("burst", "BladeFan", "h", 60) }),
		slash = r({ L("fan", "CK_Crescent", "h") }, { L("burst", "BladeRose", "h", 80) }),
		bladeoath = r({ L("ring", "CK_OathSeal", "m") }, { L("column", "OathBlade", "h") }),
		flyingblade = r({ L("fan", "SpinBlade", "h") }, { L("echo", "CK_Chevron", "h", 120) }),
		oathedge = r({ L("pop", "StarFine", "h") }, { L("burst", "CrossSwords", "h") }),
		challenge = r({ L("ring", "DuelBrackets", "h") }, { L("pop", "CK_Lock", "m", 100) }),
		challenge_hold = r({ L("tint", "", "h") }, { L("tint", "", "#FFD0D8") }),
		second = r({ L("pop", "SoftGlow", "m", 0, 1.3) }, { L("pop", "DiamondSigil", "h", 80, 1.1) }),
		retort = r({ L("fan", "CounterX", "h") }, { L("burst", "BladeFan", "m", 90) }),
		bladestorm = r(
			{ L("rain", "SpinBlade", "h") },
			{ L("ring", "KA_ThornRing", "m", 100), L("burst", "BloodBead", "h", 200) }
		),
		crimsonvow = r(
			{ L("column", "BladeRose", "h") },
			{ L("pop", "PipBloodBlade", "h"), L("ring", "CK_RuneSeal", "m", 100) }
		),
		crimsonvow_strike = r(
			{ L("burst", "CK_Burst12", "h") },
			{ L("ring", "CK_CrackWeb", "m"), L("fan", "CrossSwords", "h", 60) }
		),
		crimsonvow_sigil = r(
			{ L("ring", "CK_Lock", "h") },
			{ L("column", "CK_Chevron", "h"), L("echo", "BloodBead", "h", 150) }
		),
		crimsonvow_after = r({ L("column", "BloodBead", "h") }, { L("pop", "PipBloodBlade", "h") }),
	},
	-- LEG_A (L03 Lunaris, L04 Dream Rail): same recipe grammar, accent sprites MoonPhase / DreamZz.
	L03 = {
		fire = r({ L("fan", "CK_Crescent", "h") }, { L("burst", "MoonPhase", "h") }),
		flight = r({ L("burst", "ManaMote", "m") }, { L("fan", "ThinStreak", "h") }),
		hit = r({ L("pop", "Star4", "h") }, { L("ring", "Shockwave", "m"), L("burst", "MoonPhase", "h", 60) }),
		split = r({ L("burst", "CK_Crescent", "h") }, { L("echo", "ManaMote", "m", 120) }),
		fan = r({ L("fan", "ThinStreak", "h") }, { L("burst", "MoonPhase", "m") }),
		reach = r({ L("pop", "Star4", "h") }, { L("fan", "Streak", "h"), L("burst", "ManaMote", "m", 60) }),
		moonmark = r({ L("ring", "RingThin", "h") }, { L("column", "ManaMote", "m") }),
		crimson = r({ L("burst", "Ember", "c") }, { L("fan", "CK_Crescent", "c") }),
		crimson_bleed = r({ L("burst", "Chip", "c") }, { L("column", "Ember", "c") }),
		eclipse_gather = r({ L("ring", "MoonPhase", "h") }, { L("column", "ManaMote", "h") }),
		eclipse_rain = r({ L("rain", "ThinStreak", "h") }, { L("ring", "Shockwave", "h", 100), L("burst", "MoonPhase", "h", 60) }),
		eclipse_exec = r({ L("pop", "CK_Crescent", "c") }, { L("burst", "Ember", "c") }),
	},
	L04 = {
		fire = r({ L("fan", "Bubble", "h") }, { L("burst", "DreamZz", "h") }),
		flight = r({ L("burst", "Bubble", "m") }, { L("fan", "ThinStreak", "h") }),
		hit = r({ L("pop", "Star4", "h") }, { L("ring", "Shockwave", "m"), L("burst", "DreamZz", "h", 60) }),
		line_open = r({ L("ring", "RailTrack", "h") }, { L("column", "ManaMote", "h") }),
		line_cell = r({ L("burst", "Bubble", "h") }, { L("pop", "Star4", "m") }),
		line_held = r({ L("tint", "", "h") }, { L("tint", "", "m") }),
		line_break = r({ L("burst", "ManaMote", "c") }, { L("ring", "RingThin", "c") }),
		train = r({ L("fan", "Bubble", "h") }, { L("echo", "GhostTrain", "m", 150) }),
		train_hit = r({ L("burst", "Bubble", "m") }, { L("ring", "Shockwave", "h") }),
		doze = r({ L("column", "DreamZz", "h") }, { L("burst", "Bubble", "h") }),
		sync = r({ L("fan", "ManaMote", "h") }, { L("ring", "RailTrack", "m", 100) }),
		fullbeam = r({ L("fan", "ThinStreak", "h") }, { L("echo", "GhostTrain", "h", 150), L("burst", "DreamZz", "h") }),
		fullbeam_hit = r({ L("pop", "Star4", "h") }, { L("ring", "Shockwave", "h"), L("burst", "Bubble", "h", 60) }),
	},
	M02 = {
		fire = r({ L("fan", "Ember", "h") }, { L("pop", "HalfSun", "m") }),
		flight = r({ L("burst", "Ember", "m") }, { L("fan", "S01_FlameStreak", "h") }),
		hit = r({ L("pop", "C07_EmberBloom2", "h") }, { L("echo", "CK_Crescent", "m", 80) }),
		slash = r({ L("burst", "S01_PaintSparks", "m") }, { L("pop", "CK_Crescent", "h", 80) }),
		step = r({ L("fan", "S01_PaintWhip", "m") }, { L("ring", "ArcCircle", "h") }),
		kindle = r({ L("column", "Ember", "h") }, { L("pop", "TwelveTicks", "m") }),
		twelve = r({ L("ring", "TwelveTicks", "h") }, { L("pop", "RayFan", "m", 120) }),
		twelve_cut = r({ L("burst", "Ember", "h") }, { L("pop", "CK_Burst12", "m") }),
		eight = r({ L("ring", "CK_Burst8", "m") }, { L("fan", "S01_FlameStreak", "h", 90) }),
		clear = r({ L("pop", "C05_LensFlare", "h") }, { L("burst", "Star4", "h") }),
		dawn = r({ L("column", "S01_FlameTongue", "m") }, { L("pop", "HalfSun", "h", 200) }),
		dawn_corona = r({ L("fan", "RayFan", "h") }, { L("ring", "M02_CoronaRing2", "m") }),
		dawn_burn = r({ L("rain", "Ember", "h") }, { L("pop", "C07_EmberBloom2", "m") }),
	},
	M03 = {
		fire = r({ L("fan", "ThinStreak", "h") }, { L("pop", "ClawMark", "m") }),
		flight = r({ L("fan", "SpeedChevron", "m") }, { L("burst", "BloodBead", "h") }),
		hit = r({ L("burst", "BloodBead", "m") }, { L("pop", "M03_ImpactBurst2", "h") }),
		rush = r({ L("fan", "StreakRev", "m") }, { L("pop", "SpeedChevron", "h") }),
		peak = r({ L("column", "S01_PaintTall", "m") }, { L("ring", "FangRing", "h") }),
		lane = r({ L("fan", "L01_SpeedBundle2", "h") }, { L("echo", "ClawMark", "m", 80) }),
		feed = r({ L("column", "BloodBead", "h") }, { L("pop", "S01_FlamePuff", "m") }),
		leash = r({ L("ring", "Spiral", "m") }, { L("fan", "S01_PaintWhip", "h") }),
		rake = r({ L("fan", "C02_Scratches2", "m") }, { L("pop", "ClawMark", "h") }),
		cross = r({ L("pop", "L07_SlashX2", "h") }, { L("burst", "Ember", "m") }),
		overdrive = r({ L("ring", "DreadSpikeRing", "m") }, { L("column", "Ember", "h") }),
		overdrive_blur = r({ L("fan", "ClawMark", "m") }, { L("pop", "C04_FangFlash", "h", 90) }),
		overdrive_scatter = r({ L("burst", "C02_Scratches2", "h") }, { L("ring", "Shockwave", "m") }),
	},
	M04 = {
		fire = r({ L("pop", "InfinityLoop", "m") }, { L("burst", "M04_SuitDiamond", "h") }),
		flight = r({ L("fan", "ThinStreak", "#695AFF") }, { L("fan", "StreakRev", "#F32677") }),
		hit = r({ L("pop", "E02_MirrorDiamond2", "h") }, { L("ring", "GravitySpoke", "m") }),
		gather = r({ L("ring", "Spiral", "#695AFF") }, { L("pop", "L10_Orb3", "#695AFF") }),
		red = r({ L("ring", "Shockwave", "#F32677") }, { L("burst", "CrystalShard", "#F32677") }),
		purple_cross = r({ L("burst", "M04_SuitDiamond", "m") }, { L("pop", "M04_DiamondBurst2", "h", 240) }),
		purple_burst = r({ L("pop", "M05_Portal2", "m") }, { L("ring", "OrbitDiamonds", "h") }),
		rift = r({ L("tint", "CK_CrackLine", "#16032B") }, { L("tint", "CK_CrackLine", "#0A0414") }),
		collapse_fuse = r({ L("ring", "InfinityLoop", "m") }, { L("pop", "L10_Orb3", "h", 300) }),
		collapse_beam = r({ L("fan", "StreakRev", "m") }, { L("fan", "CrystalShard", "h") }),
		collapse_crush = r({ L("ring", "GravitySpoke", "h") }, { L("pop", "M04_DiamondBurst2", "m", 380) }),
	},
	M05 = {
		fire = r({ L("fan", "M04_SuitSpade", "h") }, { L("burst", "M04_Card", "m") }),
		flight = r({ L("burst", "M04_SuitDiamond", "m") }, { L("fan", "M04_Card", "h") }),
		hit = r({ L("pop", "M04_SuitSpade", "h") }, { L("ring", "Spiral", "m") }),
		trick = r({ L("burst", "M04_Card", "h") }, { L("pop", "StarBurst", "#FFC83C") }),
		cards = r({ L("fan", "M04_SuitSpade", "h") }, { L("burst", "Confetti", "m") }),
		encore = r({ L("burst", "Sparkle4", "#FFC83C") }, { L("ring", "Shockwave", "m") }),
		finale_deal = r({ L("ring", "Spiral", "h") }, { L("column", "M04_Card", "h") }),
		finale_storm = r({ L("fan", "M04_SuitDiamond", "h") }, { L("rain", "M04_Card", "m") }),
		finale_reveal = r({ L("rain", "Confetti", "h") }, { L("burst", "M04_SuitSpade", "m", 80) }),
	},
	M06 = {
		fire = r({ L("fan", "Leaf", "h") }, { L("burst", "ManaMote", "m") }),
		flight = r({ L("burst", "Leaf", "m") }, { L("fan", "ManaMote", "h") }),
		hit = r({ L("pop", "BladeRose", "h") }, { L("ring", "KA_ThornRing", "m") }),
		thorn = r({ L("burst", "Leaf", "h") }, { L("pop", "KA_SpikeFan", "m") }),
		spore = r({ L("column", "ManaMote", "h") }, { L("ring", "Ripple", "m") }),
		wildbloom = r({ L("burst", "Leaf", "h") }, { L("column", "BladeRose", "h") }),
		wildbloom_hit = r({ L("pop", "Sparkle4", "h") }, { L("burst", "ManaMote", "m") }),
		harvest_gather = r({ L("ring", "Spiral", "h") }, { L("column", "Leaf", "h") }),
		harvest_vines = r({ L("fan", "C08_Leaf3", "h") }, { L("rain", "Leaf", "m") }),
		harvest_bloom = r({ L("rain", "BladeRose", "h") }, { L("burst", "ManaMote", "h", 80) }),
	},
	L05 = {
		fire = r({ L("fan", "Spike", "h") }, { L("burst", "GearPair", "m") }),
		flight = r({ L("burst", "Dust", "m") }, { L("fan", "CometHead", "h") }),
		hit = r({ L("pop", "Star8", "h") }, { L("ring", "W2GroundCrack", "m"), L("burst", "Spike", "h", 60) }),
		stomp = r({ L("burst", "Chip", "h") }, { L("ring", "Shockwave", "m") }),
		tremor = r({ L("fan", "KA_Chevron", "h") }, { L("ring", "RingDash", "m") }),
		roar = r({ L("pop", "RadarSweep", "h") }, { L("ring", "TickRing", "m") }),
		aftershock = r({ L("burst", "Star4", "h") }, { L("column", "CurlSmoke1", "m") }),
		muster = r({ L("ring", "HexMark", "h") }, { L("burst", "GearPair", "h") }),
		missiles = r({ L("rain", "ArrowStreak", "h") }, { L("burst", "S01_FlamePuff", "h") }),
		rampage_fist = r({ L("column", "Ember", "h") }, { L("pop", "M03_Hammer", "h") }),
		rampage_slam = r({ L("ring", "CK_CrackWeb", "m") }, { L("rain", "Dust", "m"), L("burst", "Star8", "h") }),
		rampage_mark = r({ L("ring", "C05_Reticle", "h") }, { L("pop", "Flare", "h") }),
	},
	L06 = {
		fire = r({ L("fan", "SoulWisp", "h") }, { L("burst", "GhostCube", "m") }),
		flight = r({ L("burst", "SoulWisp", "m") }, { L("fan", "StreakRev", "h") }),
		hit = r({ L("pop", "Star12", "h") }, { L("ring", "RingThin", "m"), L("burst", "SoulWisp", "h", 60) }),
		echo = r({ L("burst", "Star4", "h") }, { L("echo", "GhostCube", "m", 150) }),
		slip = r({ L("fan", "SpeedChevron", "h") }, { L("burst", "GhostCube", "h") }),
		strike = r({ L("pop", "CK_SlashSheet", "h") }, { L("burst", "Star4", "h") }),
		pact = r({ L("ring", "RingThin", "h") }, { L("column", "ManaMote", "h") }),
		twin = r({ L("fan", "Bolt", "h") }, { L("burst", "Wisp2", "m") }),
		outofbody_hollow = r({ L("burst", "SoulWisp", "c") }, { L("pop", "SoftGlow", "c") }),
		outofbody_orbit = r({ L("ring", "SoulSpiral", "h") }, { L("burst", "E14_Bolt2", "h"), L("pop", "GhostCube", "h") }),
	},
	L07 = {
		fire = r({ L("fan", "CrystalShard", "h") }, { L("burst", "SealTag", "m") }),
		flight = r({ L("burst", "CrystalShard", "m") }, { L("fan", "ThinStreak", "h") }),
		hit = r({ L("pop", "Star4", "h") }, { L("ring", "TickRing", "m"), L("burst", "CrystalShard", "h", 60) }),
		seal = r({ L("burst", "SealTag", "h") }, { L("ring", "RingThick", "m") }),
		lattice = r({ L("ring", "GridLattice", "h") }, { L("burst", "CrystalShard", "h") }),
		panic = r({ L("pop", "CK_Lock", "h") }, { L("burst", "Spike", "h") }),
		realm_drop = r({ L("rain", "SealTag", "h") }, { L("ring", "GridLattice", "m") }),
		realm_close = r({ L("burst", "CrystalShard", "h") }, { L("ring", "TickRing", "m"), L("pop", "Star12", "h") }),
	},
	L08 = {
		fire = r({ L("fan", "Sparkle4", "h") }, { L("burst", "SpokeWheel", "m") }),
		flight = r({ L("burst", "ManaMote", "m") }, { L("fan", "ThinStreak", "h") }),
		hit = r({ L("pop", "Flare", "h") }, { L("ring", "RingThick", "m"), L("burst", "Sparkle4", "h", 60) }),
		learng = r({ L("burst", "Star4", "h") }, { L("pop", "HardGlow", "c") }),
		learnb = r({ L("burst", "CrystalShard", "h") }, { L("pop", "HardGlow", "h") }),
		learnk = r({ L("burst", "Ember", "h") }, { L("pop", "Star12", "h") }),
		turn = r({ L("fan", "CK_SlashSheet", "h") }, { L("ring", "SpokeWheel", "h") }),
		chip = r({ L("burst", "ThinStreak", "h") }, { L("pop", "Sparkle4", "m") }),
		prime = r({ L("pop", "Flare", "h") }, { L("ring", "KA_RuneRing", "h") }),
		reckon = r({ L("ring", "RingThick", "h") }, { L("burst", "Sparkle4", "h") }),
		halo = r({ L("burst", "E11_Arc", "h") }, { L("ring", "SpokeWheel", "m") }),
		verdict_rise = r({ L("column", "ManaMote", "h") }, { L("pop", "SpokeWheel", "h") }),
		verdict_slam = r({ L("ring", "VerdictScale", "h") }, { L("rain", "ManaMote", "h"), L("burst", "Star12", "h") }),
	},
}

function R.get(id: string, key: string): { t3: { any }, t4: { any } }?
	local die = R.DATA[id]
	return if die then die[key] else nil
end

return R
