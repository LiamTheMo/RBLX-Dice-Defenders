-- Each floor seal, secondary colour, mote and impact mark is a key in FxTextures.
-- World 2 keeps its dedicated mesh choreography. Worlds 3 and 4 also use these
-- motifs for their breakable anchors and board impacts.
local Art = {}

local function style(main, accent, seal, mote, marks)
	return {
		main = Color3.fromHex(main),
		accent = Color3.fromHex(accent),
		seal = seal,
		mote = mote,
		marks = marks,
	}
end

Art.Looks = {
	W2B1 = style("FF1948", "94FA42", "FangRing", "CK_Crescent", {
		TwinReap = "CrossSwords",
		VenomBloom = "W1VenomPool",
		ReapingGuard = "BladeRose",
		CrimsonGyre = "SpinBlade",
	}),
	W2B2 = style("3EE4FF", "FF4FB7", "TwelveTicks", "ArrowStreak", {
		MeridianCompass = "SpokeWheel",
		PulseStep = "SpeedChevron",
		SkyHammer = "EchoKnuckles",
		FaultlineKick = "CK_CrackWeb",
	}),
	W2B3 = style("84EDFF", "FF8FCE", "W2FrostRing", "CrystalShard", {
		FrostFans = "IcicleFan",
		FrozenLotus = "W2Snowflake",
		RimeNeedles = "W2ShardB",
		WinterMirror = "FrostCrown",
		PaleGarden = "PipSnowflake",
	}),
	W3B1 = style("FF8129", "FFDC8A", "MO_RuneSeal", "SealTag", {
		CurseTalisman = "FingerTalisman",
		SpiritCall = "ShrineGate",
		Stampede = "ClawMark",
	}),
	W3B2 = style("20E5D4", "8AFFEB", "PipHoneycomb", "DroneDot", {
		AbductionBeam = "TractorCone",
		DroneDeploy = "UfoSaucer",
		ShieldGrid = "GridLattice",
		SpiralCharge = "RadarSweep",
	}),
	W3B3 = style("FF2387", "FF85CB", "W1WindRing", "BloodBead", {
		EyeBloom = "ThreeEyes",
		Engulf = "DevourOrb",
		GazeLock = "FearEye",
		SpiralWail = "PipEyeGlyph",
	}),
	W4B1 = style("766DFF", "FE92CC", "BladeRose", "Leaf", {
		DomainBarrier = "GlyphRing",
		CursedMend = "KA_Plus",
		StitchSwap = "CutLines",
	}),
	W4B2 = style("FF521B", "FFD94F", "CK_CrackWeb", "Ember", {
		MagmaVent = "HellPillar",
		MoltenStride = "CK_Flame",
		Eruption = "FlameCrown",
	}),
	W4B3 = style("60DA55", "C7FA83", "KA_ThornRing", "Leaf", {
		RootBind = "KA_WebRing",
		Bloom = "BladeRose",
		Saplings = "C08_Leaf3",
		BarkArmor = "ShellScales",
	}),
}

Art.ByAbility = {}
for look, styleData in Art.Looks do
	styleData.look = look
	for id in styleData.marks do
		Art.ByAbility[id] = look
	end
end

return Art
