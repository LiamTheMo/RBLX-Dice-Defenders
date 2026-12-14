-- Uploaded Model asset ids per weapon, and the part colours Roblox drops on FBX import (part name -> hex; see
-- Assets/Models/Weapons/WoodenBat/spec.md and Icicle/spec.md). All parts are opaque SmoothPlastic, no glow.
-- Ids are the group 33284082 uploads (see Assets/Models/Weapons/uploads.json); WeaponService skips a weapon with id 0.
-- Colours are keyed by the part name with any trailing ".001" stripped; Wrap1..6 alternate cream tones.
-- stylua: ignore
return {
	Models = {
		WoodenBat = 88671451899290,
		Icicle = 74980418232315,
	},
	Colors = {
		WoodenBat = {
			Knob = "E9A04C", HandleCore = "B2692C", Collar = "D08038", Barrel = "F0A850", TopCut = "FFDCA0",
			Wrap1 = "FBF3E4", Wrap2 = "E8DCC8", Wrap3 = "FBF3E4", Wrap4 = "E8DCC8", Wrap5 = "FBF3E4", Wrap6 = "E8DCC8",
		},
		Icicle = {
			Blade_White = "FAFCFE", Blade_Light = "96F3FE", Blade_Bright = "3FE7FD", Blade_Mid = "14BFF3", Blade_Shade = "3988B8",
			SideSpike1 = "3FE7FD", SideSpike2 = "3FE7FD", SideSpike3 = "3FE7FD", SideSpike4 = "3FE7FD", SideSpike5 = "3FE7FD",
			Collar = "14BFF3", WrapCore = "7FB4DC", Pommel_A = "10D5FC", Pommel_B = "3FE7FD", Pommel_C = "96F3FE",
			WrapBand1 = "DEE7F2", WrapBand2 = "DEE7F2", WrapBand3 = "DEE7F2", WrapBand4 = "DEE7F2",
		},
	},
}
