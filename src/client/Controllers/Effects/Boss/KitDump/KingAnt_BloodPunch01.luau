--!strict
-- Data-only dump of a kit effect from "A Ton Of VFX.rbxl" (third-party textures replaced by our FxTextures keys; kit asset ids never stored).
-- Omitted fields take the kit/engine defaults: rot {-360,360}, rotSpeed {0,0}, accel 0, vinh 0, li 0, shape Box, style Volume, inout Outward,
-- partial 1, flip None/Loop, lock false, zoff 0, delay 0. count/delay/duration are the kit EmitCount / EmitDelay / EmitDuration attributes
-- (an emitter with count is a one-shot burst, one without is an enabled Rate emitter). at = the Attachment it sits on.
return {
	Kit = "SteaveTech GPP Anime.Blood-Punch-01 (Part, Attachment Main, no script)",
	Emitters = {
		{
			n = "Blood1",
			at = "Main",
			tex = "FxTex_R04_Splat2",
			rate = 10,
			life = { 0.5, 0.5 },
			speed = { 0.01, 0.01 },
			spread = { 10, 10 },
			size = { { 0, 2.19 }, { 1, 3.56 } },
			transp = { { 0, 1 }, { 0.106, 0 }, { 0.502, 0 }, { 1, 1 } },
			color = { { 0, "820000" }, { 1, "820000" } },
			le = 0,
			orient = "VelocityPerpendicular",
			emdir = "Front",
			flip = { "Grid4x4", "OneShot", 1 },
			lock = true,
			zoff = 0.5,
			count = 1,
		},
		{
			n = "Blood2",
			at = "Main",
			tex = "FxTex_R04_Smear3",
			rate = 5,
			life = { 0.75, 0.75 },
			speed = { 0.01, 0.01 },
			spread = { 10, 10 },
			size = { { 0, 3.25 }, { 1, 4.31 } },
			transp = { { 0, 1 }, { 0.106, 0 }, { 0.502, 0 }, { 1, 1 } },
			color = { { 0, "820000" }, { 1, "820000" } },
			le = 0,
			orient = "VelocityPerpendicular",
			emdir = "Front",
			flip = { "Grid4x4", "OneShot", 1 },
			lock = true,
			zoff = 1,
			count = 1,
		},
	},
}
