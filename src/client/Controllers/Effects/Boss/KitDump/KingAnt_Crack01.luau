--!strict
-- Data-only dump of a kit effect from "A Ton Of VFX.rbxl" (third-party textures replaced by our FxTextures keys; kit asset ids never stored).
-- Omitted fields take the kit/engine defaults: rot {-360,360}, rotSpeed {0,0}, accel 0, vinh 0, li 0, shape Box, style Volume, inout Outward,
-- partial 1, flip None/Loop, lock false, zoff 0, delay 0. count/delay/duration are the kit EmitCount / EmitDelay / EmitDuration attributes
-- (an emitter with count is a one-shot burst, one without is an enabled Rate emitter). at = the Attachment it sits on.
return {
	Kit = "SteaveTech GPP Anime.Crack-01 (Part, Attachment Main, no script)",
	Emitters = {
		{
			n = "Floor2",
			at = "Main",
			tex = "FxTex_W2GroundCrack",
			rate = 5,
			life = { 0.3, 0.3 },
			speed = { 0.001, 0.001 },
			spread = { 0, 0 },
			size = { { 0, 4.88 }, { 1, 7.5 } },
			transp = { { 0, 1 }, { 0.504, 0 }, { 1, 1 } },
			color = { { 0, "ffffff" }, { 1, "ffffff" } },
			le = 1,
			orient = "VelocityPerpendicular",
			emdir = "Top",
			flip = { "None", "OneShot", 1 },
			count = 2,
		},
		{
			n = "Floor1",
			at = "Main",
			tex = "FxTex_Crack",
			rate = 5,
			life = { 0.4, 0.4 },
			speed = { 0.001, 0.001 },
			spread = { 0, 0 },
			size = { { 0, 0.875 }, { 1, 5.01 } },
			transp = { { 0, 1 }, { 0.504, 0 }, { 1, 1 } },
			color = { { 0, "ffffff" }, { 1, "ffffff" } },
			le = 1,
			orient = "VelocityPerpendicular",
			emdir = "Top",
			flip = { "None", "OneShot", 1 },
			zoff = 0.1,
			count = 2,
		},
	},
}
