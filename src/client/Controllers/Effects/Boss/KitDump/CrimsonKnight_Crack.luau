--!strict
-- Kit dump (data only) of the kit effect `Golden Particle Pack Anime Crack-01` (Workspace.SteaveTech MaterialService Texture Pack V1.6.Particle Pack.The Golden Particle Pack.Anime.Crack-01), copied property by property with the kit's own values.
-- Texture ids are replaced by our FxTextures keys (kit art is third party). `kitSheet` marks emitters that were flipbooks in the kit.
-- Emit schedule: attrs.EmitDelay / attrs.EmitCount (the kit plays Emit(count) after the delay); emitters without EmitCount are loops.
-- Positions `at` are studs from the effect's root, kit scale. Replayed by CrimsonKnightFxData.fromKit, see docs/BOSS_VFX_CRIMSONKNIGHT.md.
return {
	name = "Crack",
	rootAttrs = {},
	emitters = {
		{
			tex = "FxTex_Crack",
			rate = 5,
			lifetime = { 0.3, 0.3 },
			speed = { 0.001, 0.001 },
			acceleration = { 0, 0, 0 },
			drag = 0,
			spreadAngle = { 0, 0 },
			size = { { 0, 4.875, 0.312 }, { 1, 7.5, 0.25 } },
			transparency = { { 0, 1, 0 }, { 0.504, 0, 0 }, { 1, 1, 0 } },
			color = { { 0, "#ffffff" }, { 1, "#ffffff" } },
			rotation = { -360, 360 },
			rotSpeed = { 0, 0 },
			lightEmission = 1,
			squash = { { 0, 0, 0 }, { 1, 0, 0 } },
			orientation = "VelocityPerpendicular",
			at = { 0, 0, 0 },
			attrs = { EmitCount = 2 },
			n = "Floor2",
			g = "Main",
		},
		{
			tex = "FxTex_C09_Burst",
			rate = 5,
			lifetime = { 0.4, 0.4 },
			speed = { 0.001, 0.001 },
			acceleration = { 0, 0, 0 },
			drag = 0,
			spreadAngle = { 0, 0 },
			size = { { 0, 0.875, 0.875 }, { 1, 5.011, 0.5 } },
			transparency = { { 0, 1, 0 }, { 0.504, 0, 0 }, { 1, 1, 0 } },
			color = { { 0, "#ffffff" }, { 1, "#ffffff" } },
			rotation = { -360, 360 },
			rotSpeed = { 0, 0 },
			lightEmission = 1,
			squash = { { 0, 0, 0 }, { 1, 0, 0 } },
			orientation = "VelocityPerpendicular",
			zOffset = 0.1,
			at = { 0, 0, 0 },
			attrs = { EmitCount = 2 },
			n = "Floor1",
			g = "Main",
		},
	},
}
