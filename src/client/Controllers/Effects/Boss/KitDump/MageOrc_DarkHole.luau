-- Kit dump of VFX.Folder.Dark Hole (A Ton Of VFX.rbxl), read with execute_luau on 2026-12-16. DATA ONLY: kit asset ids are replaced by our FxTextures keys
-- (Look = what the kit sprite is). Offsets are studs from the effect origin (centre). Kit scripts: none (timing = Rate while enabled, EmitCount = one burst).
-- mesh discs only
return {
	Name = "DarkHole",
	Source = "VFX.Folder.Dark Hole",
	Nodes = {
		{
			Kind = "Part",
			Name = "MeshPart",
			At = { 0, 0, 0 },
			Color = "#4d2559",
			Size = { 73.59, 0.05, 88.25 },
			Transparency = 0,
			Material = "ForceField",
			Mesh = "Fx_Orb",
		},
		{
			Kind = "Part",
			Name = "MeshPart",
			At = { 0, 0, 0 },
			Color = "#111111",
			Size = { 69.59, 0.05, 75.97 },
			Transparency = 0,
			Material = "Neon",
			Mesh = "Fx_Orb",
		},
		{
			Kind = "Part",
			Name = "Meshes/shockwave",
			At = { -1.4, -7.616, 2.9 },
			Color = "#000000",
			Size = { 54.09, 22.6, 50.38 },
			Transparency = 0,
			Material = "Neon",
			Mesh = "Fx_Ring",
		},
		{
			Kind = "Part",
			Name = "Dark hole",
			At = { -1.4, 0.239, 1.9 },
			Color = "#111111",
			Size = { 53.48, 0.05, 54.37 },
			Transparency = 0.25,
			Material = "Neon",
			Mesh = "Fx_Orb",
		},
		{
			Kind = "Part",
			Name = "Meshes/shockwave",
			At = { -1.4, -7.616, 2.9 },
			Color = "#4d2559",
			Size = { 54.09, 24.6, 50.38 },
			Transparency = 0,
			Material = "ForceField",
			Mesh = "Fx_Ring",
		},
	},
}
