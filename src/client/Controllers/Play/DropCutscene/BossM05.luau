-- M05 Goblin King drop cutscene, rebuilt from the storyboard (Assets/Models/Dice/reference/v1.00 Release/cutscene/M05.png).
-- Same shape as the other Data.Cutscenes entries plus the optional stage fields the director reads (camera, bossPose, ghostKeys,
-- silhouette, reducedPoseT). Look only: nothing here decides a drop or any number. Times: `at` / windows in SHOW seconds
-- (= cutscene clock - 0.6); camera / ghost / silhouette keys on the cutscene clock.
--   0.0-0.6 black | 0.6-2.0 GATHER (VFX only) | 2.0-3.5 BOSS (large, close, gold arrows) | 3.5-5.3 SUSPENSE (boss a faint ghost,
--   black rim-lit die, swirl arrows, thin at 4.8-5.3) | 5.3 REVEAL (flash, rays, shards, camera push) | 6.4-8.2 HOLD | 8.2 stop.
-- Budget: <= 8 emitters emitting at once, <= ~150 live (Full), Low halves counts and drops `spark` / low = "skip" layers.
local Timing = require(game:GetService("ReplicatedStorage").Shared.DropCutscene)

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function ramp(a: string, b: string, c: string): { { any } } -- life 0 -> 1 colour keys, ends on the deepest tone
	return { { 0, hex(a) }, { 0.5, hex(b) }, { 1, hex(c) } }
end

local function showAt(id: string): number
	return (Timing.Window(id)) - Timing.SHOW_START
end

local function mk(base, o)
	local r = table.clone(base)
	for k, v in o do
		r[k] = v
	end
	return r
end

-- Textures. FxTex_CrystalShard / FxTex_SwirlArrow are built but NOT uploaded yet: flip USE_UPLOADED to true once both are in
-- FxTextures (Approved) and the dated stand-ins below are replaced by the painted sprites.
local USE_UPLOADED = true
local TEX = {
	shard = if USE_UPLOADED then "FxTex_CrystalShard" else "FxTex_L10_Diamond3", -- stand-in: faceted diamond
	swirlArrow = if USE_UPLOADED then "FxTex_SwirlArrow" else "FxTex_L11_Arrow3", -- stand-in: arrow (L11_Chevron / Streak also fit)
	gem = "FxTex_L10_Diamond3", -- plain faceted diamond (gather)
	diamond = "FxTex_Star4", -- 4-point sparkle diamond (the squashed square read as rectangular confetti)
	curl = "FxTex_Smoke2", -- soft cloud puff (the Wisp1 ribbon read as crossing beams)
	streak = "FxTex_ThinStreak", -- thin tapered line, bright head on the right
}
-- Arrow sprite roll (degrees) per side; the stand-in's native heading is a guess, tune at capture.
local ARROW_ROT = { left = { -41, -33 }, right = { -130, -122 }, up = { 8, 12 }, orbit = { -63, -57 } }

-- Palette (storyboard): lime smoke / arrows / ground rings, gold motes / rim / burst.
local GOLD = ramp("#F7D27A", "#FFC93C", "#C9822E")
local GOLD_HOT = ramp("#FFE27A", "#FFC93C", "#C9822E")
local LIME_RING = ramp("#D8F020", "#9BFF2E", "#4C9A3A")
local LIME_ARROW = ramp("#B4E44A", "#7ED030", "#3F9A2A") -- warm green, not cyan-lime
local SMOKE = ramp("#A8F848", "#48A826", "#2E8514") -- bright edge -> mid -> deep green, alpha-blended (LightEmission 0.3)
local GOLD_FLAT = ramp("#FFC840", "#FFC840", "#FFC840") -- true gold, no orange tail
local HAND = ramp("#D8F020", "#9BFF2E", "#4C9A3A")

local FLAT = { -- ground stamps: lie flat, lifted off the floor seam
	orientation = "VelocityPerpendicular",
	speed = 0.01,
	attOffset = { 0, 0.6, 0 },
}

local function fade(rate: number, ...) -- Rate tween from {t, factor} pairs
	local keys = {}
	for _, k in { ... } do
		table.insert(keys, { k[1], rate * k[2] })
	end
	return { Rate = keys }
end

-- Timeline (SHOW seconds). The hold window ends exactly at stop_emitting (clock 8.2 = show 7.6).
local T_RISE, T_BURST = showAt("die_rise_turn120"), showAt("reveal") -- 2.9, 4.7
local T_BOSS = showAt("boss_fade_in") -- 1.4
local T_HOLD = showAt("hold_die_turn20") -- 5.8
local T_STOP = showAt("stop_emitting") -- 7.6

-- GATHER 0.6-2.0 and on through the BOSS: green smoke, lime arrows streaming in, gold diamonds rising from the glowing ring.
local gather = {
	mk(FLAT, { -- concentric lime ripple rings pulsing out of the ground point
		texture = "FxTex_Ripple",
		color = LIME_RING,
		size = { { 0, 3 }, { 1, 20 } },
		transparency = { { 0, 1 }, { 0.18, 0.3 }, { 0.6, 0.55 }, { 1, 1 } },
		lifetime = 1.2,
		rotation = { 0, 360 },
		burst = 1,
		rate = 2.6,
		window = { 0, T_BOSS },
	}),
	{ -- many gold diamonds rising from the ring, thickening toward the boss (30+ visible)
		texture = TEX.gem,
		color = GOLD_FLAT,
		size = { { 0, 0.4 }, { 0.35, 0.9 }, { 1, 0.25 } },
		transparency = { { 0, 1 }, { 0.1, 0 }, { 0.7, 0.05 }, { 1, 1 } },
		squash = 0,
		lifetime = { 0.8, 1.0 }, -- all gone before the boss (clock 2.0 = show 1.4)
		speed = { 5, 13 },
		spread = 20,
		accel = Vector3.new(0, 8, 0),
		rotation = { 30, 60 },
		rotSpeed = { -25, 25 },
		shape = "Disc",
		shapeRadius = 7,
		attOffset = { 0, 1.5, 0 },
		burst = 6,
		rate = 40,
		window = { 0, 0.5 },
		tween = { Rate = { { 0, 30 }, { 0.5, 40 } } },
	},
	{ -- fewer, larger diamonds between them (unequal size, speed and spread)
		texture = TEX.gem,
		color = GOLD_FLAT,
		size = { { 0, 0.4 }, { 0.35, 0.9 }, { 1, 0.3 } },
		transparency = { { 0, 1 }, { 0.1, 0 }, { 0.6, 0.15 }, { 1, 1 } },
		squash = 0,
		lifetime = { 0.7, 0.9 }, -- gone before the boss comes up
		speed = { 4, 10 },
		spread = 30,
		accel = Vector3.new(0, 7, 0),
		rotation = { 30, 60 },
		rotSpeed = { -40, 40 },
		shape = "Disc",
		shapeRadius = 8,
		attOffset = { 0, 1.5, 0 },
		burst = 3,
		rate = 24,
		window = { 0, 0.5 },
		spark = true,
	},
	{ -- bright yellow-green pool under the ripples (panel 2), gone when the boss comes in
		texture = "FxTex_SoftGlow",
		color = LIME_RING,
		size = { { 0, 9 }, { 1, 16 } },
		transparency = { { 0, 1 }, { 0.25, 0.25 }, { 0.7, 0.4 }, { 1, 1 } },
		lifetime = 1.2,
		speed = 0,
		zOffset = -1,
		attOffset = { 0, 0.5, 0 },
		burst = 1,
		rate = 2.5,
		window = { 0, T_BOSS },
		low = "skip",
	},
	{ -- two curved gold arrows spiralling in from the top corners (panel 2)
		texture = TEX.swirlArrow,
		color = ramp("#FFC840", "#FFC840", "#FFC840"),
		size = { { 0, 6 }, { 0.4, 11 }, { 1, 9 } },
		transparency = { { 0, 1 }, { 0.2, 0.15 }, { 0.7, 0.3 }, { 1, 1 } },
		lightEmission = 0.4,
		lifetime = 1.0,
		speed = { 2, 3 },
		accel = Vector3.new(5, -9, 0),
		rotation = ARROW_ROT.left,
		zOffset = 2,
		attOffset = { -6, 6, 1 },
		burst = 1,
		rate = 3.5,
		at = 0.1,
		window = { 0.1, 1.0 },
		low = "skip",
	},
	{
		texture = TEX.swirlArrow,
		color = ramp("#FFC840", "#FFC840", "#FFC840"),
		size = { { 0, 6 }, { 0.4, 11 }, { 1, 9 } },
		transparency = { { 0, 1 }, { 0.2, 0.15 }, { 0.7, 0.3 }, { 1, 1 } },
		lightEmission = 0.4,
		lifetime = 1.0,
		speed = { 2, 3 },
		accel = Vector3.new(-5, -9, 0),
		rotation = ARROW_ROT.orbit,
		zOffset = 2,
		attOffset = { 6, 6, 1 },
		burst = 1,
		rate = 3.5,
		at = 0.2,
		window = { 0.2, 1.0 },
		low = "skip",
	},
}

-- Green smoke curls at both frame edges, the whole show: thins at 4.2-4.7 (held breath), returns with the reveal, stops at 7.6.
local function curl(side: number)
	return {
		texture = TEX.curl,
		color = SMOKE,
		size = { { 0, 9 }, { 0.5, 16 }, { 1, 22 } }, -- smaller, spinning wisps rather than static fog
		transparency = { { 0, 1 }, { 0.3, 0.45 }, { 0.7, 0.68 }, { 1, 1 } }, -- soft, no hard blob edge
		lifetime = { 1.6, 2.0 },
		speed = { 0.5, 2.5 },
		accel = Vector3.new(-side * 1.2, 0.8, 0),
		rotation = { 0, 360 },
		rotSpeed = { -100, 100 },
		lightEmission = 0.3,
		zOffset = -5,
		shape = "Sphere",
		shapeRadius = 12,
		attOffset = { side * 4, 3, -2 },
		burst = 3,
		rate = 3,
		window = { 0, T_STOP },
		tween = fade(
			3,
			{ 0, 1 },
			{ 0.4, 1 },
			{ 0.7, 0 }, -- off while the boss shows (clock 2.0-3.5; puffs last 2 s): smoke drew over his body as a green veil
			{ 2.9, 0 },
			{ 3.4, 1 },
			{ 4.1, 1 },
			{ 4.6, 0.45 },
			{ T_BURST, 0.45 },
			{ T_BURST + 0.4, 1 },
			{ T_STOP - 0.4, 1 },
			{ T_STOP, 0 }
		),
	}
end
local smoke = { curl(-1), curl(1) }

-- BOSS 2.0-3.5: gold arrows arc up past the claws, soft glow behind the hands (its first burst is the entrance pulse).
local function goldArrow(side: number) -- from the bottom corners, heads curving up
	return {
		texture = TEX.swirlArrow,
		color = GOLD_HOT,
		size = { { 0, 0.5 }, { 0.4, 0.9 }, { 1, 0.7 } }, -- ~25% of the first pass: small, under the claws
		transparency = { { 0, 1 }, { 0.15, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
		lightEmission = 0.3,
		lifetime = 1.0,
		speed = { 3, 5 },
		accel = Vector3.new(-side * 3, 11, 0),
		rotation = if side < 0 then ARROW_ROT.up else { -14, -9 },
		zOffset = -3,
		attOffset = { side * 6, -0.5, 1 },
		burst = 1,
		rate = 3.2,
		window = { 0, 1.5 },
		low = "skip",
	}
end
local boss = {
	goldArrow(-1),
	goldArrow(1),
	{ -- gold diamond burst at the floor centre, kept below the claws
		texture = TEX.diamond,
		color = GOLD_HOT,
		size = { { 0, 0.12 }, { 0.4, 0.28 }, { 1, 0.08 } }, -- small, and not flying over the face
		transparency = { { 0, 1 }, { 0.1, 0 }, { 0.7, 0.1 }, { 1, 1 } },
		squash = 0,
		lifetime = { 0.8, 1.2 },
		speed = { 1, 3 },
		spread = 30,
		accel = Vector3.new(0, 1.5, 0),
		rotation = { 30, 60 },
		rotSpeed = { -30, 30 },
		shape = "Disc",
		shapeRadius = 4,
		attOffset = { 0, 0.4, 0 },
		burst = 14,
		rate = 40,
		window = { 0, 1.5 },
		spark = true,
	},
}

-- SUSPENSE 3.5-5.3: the die is a black rim-lit silhouette; swirl arrows orbit it, floor rings and a spiral turn; thins at 4.8-5.3.
local function swirlArrow(side: number)
	return {
		texture = TEX.swirlArrow,
		color = ramp("#FFD84A", "#FFD84A", "#FFD84A"), -- one colour, no muddy orange tail
		size = if side < 0 then { { 0, 4 }, { 0.4, 7.5 }, { 1, 6 } } else { { 0, 4 }, { 0.4, 7 }, { 1, 5.5 } },
		transparency = { { 0, 1 }, { 0.1, 0 }, { 0.6, 0.08 }, { 1, 1 } }, -- both clearly visible
		lightEmission = 1,
		zOffset = 3,
		lifetime = 1.0,
		speed = 0,
		accel = Vector3.new(-side * 2, 6, 0), -- both sweep up from the low corners
		rotation = if side < 0 then ARROW_ROT.up else { -14, -9 },
		attOffset = { side * 6, -3, 3 }, -- flank the die low, heads curving up (panel 4)
		burst = 1,
		rate = 3.2,
		window = { 0, 1.3 }, -- last arrow leaves before the reveal (lifetime 1.0: gone by clock 5.2)
		tween = fade(3.2, { 0, 1 }, { 0.9, 1 }, { 1.3, 0.3 }),
		low = "skip",
	}
end
local rise = {
	{ -- green rim glow round the die
		texture = "FxTex_SoftGlow",
		color = LIME_RING,
		size = { { 0, 11 }, { 1, 15 } },
		transparency = { { 0, 1 }, { 0.25, 0.65 }, { 0.7, 0.72 }, { 1, 1 } },
		lifetime = 1.4,
		speed = 0,
		zOffset = -5,
		attOffset = { 0, 5.5, 0 },
		burst = 1,
		rate = 2.5,
		window = { 0, 1.8 },
	},
	mk(FLAT, { -- lime spiral turning on the floor (the swirl)
		texture = "FxTex_Spiral",
		color = LIME_RING,
		size = { { 0, 5 }, { 1, 11 } },
		transparency = { { 0, 1 }, { 0.2, 0.4 }, { 0.7, 0.6 }, { 1, 1 } },
		lifetime = 1.4,
		rotation = { 0, 360 },
		rotSpeed = { 90, 140 },
		burst = 1,
		rate = 2.4,
		window = { 0, 1.8 },
		tween = fade(2.4, { 0, 1 }, { 1.2, 1 }, { 1.4, 0.4 }, { 1.8, 0.4 }),
		low = "skip",
	}),
	swirlArrow(-1),
	swirlArrow(1),
	{ -- gold halo behind the die: the rim glow
		texture = "FxTex_SoftGlow",
		color = GOLD,
		size = { { 0, 8 }, { 1, 12 } },
		transparency = { { 0, 1 }, { 0.2, 0.45 }, { 0.7, 0.55 }, { 1, 1 } },
		lifetime = 1.4,
		speed = 0,
		zOffset = -4,
		attOffset = { 0, 5.5, 0 },
		burst = 1,
		rate = 2.5,
		window = { 0, 1.8 },
	},
	{ -- a few gold motes off the floor
		texture = TEX.diamond,
		color = GOLD,
		size = { { 0, 0.4 }, { 0.4, 0.8 }, { 1, 0.2 } },
		transparency = { { 0, 1 }, { 0.12, 0.15 }, { 0.7, 0.35 }, { 1, 1 } },
		squash = 0,
		lifetime = { 1.0, 1.4 },
		speed = { 1, 3 },
		spread = 30,
		rotation = { 38, 52 },
		rotSpeed = { -15, 15 },
		shape = "Disc",
		shapeRadius = 4,
		attOffset = { 0, 0.8, 0 },
		burst = 4,
		rate = 12,
		window = { 0, 1.8 },
		tween = fade(12, { 0, 1 }, { 1.2, 1 }, { 1.4, 0.3 }, { 1.8, 0.3 }),
		spark = true,
	},
}

-- REVEAL 5.3: flash, two ray fans, diamond shard spray, glints, floor shockwave.
local burst = {
	{ -- flash (kept pale gold, never white)
		texture = "FxTex_SoftGlow",
		color = GOLD_HOT,
		size = { { 0, 2 }, { 0.2, 3.5 }, { 1, 5 } }, -- small core: the die top face stays visible
		transparency = { { 0, 0.7 }, { 0.35, 0.88 }, { 1, 1 } },
		lifetime = 0.4,
		speed = 0,
		burst = 1,
		flash = true,
	},
	{ -- 12 fat rays, slow spin
		texture = "FxTex_Star12",
		color = ramp("#FFC93C", "#FFB020", "#C9822E"),
		size = { { 0, 4 }, { 0.25, 26 }, { 1, 32 } }, -- big radial burst, ~2x the cube
		transparency = { { 0, 0.5 }, { 0.3, 0.65 }, { 1, 1 } },
		lifetime = 0.5,
		speed = 0,
		rotation = { 0, 360 },
		rotSpeed = { -14, 14 },
		burst = 5,
		flash = true,
	},
	{ -- second fan, other roll and spin so the rays do not line up
		texture = "FxTex_StarFine", -- finer, varied-length rays
		color = ramp("#FFC93C", "#E3A64B", "#C9822E"),
		size = { { 0, 4 }, { 0.25, 22 }, { 1, 28 } },
		transparency = { { 0, 0.5 }, { 0.3, 0.65 }, { 1, 1 } },
		lifetime = 0.45,
		speed = 0,
		rotation = { 0, 360 },
		rotSpeed = { 10, 22 },
		burst = 4,
		flash = true,
	},
	{ -- big diamond shards flung out in every direction
		texture = TEX.shard,
		color = GOLD_HOT,
		size = { { 0, 0.7 }, { 0.4, 1.3 }, { 1, 0.4 } }, -- smaller, brighter, quicker; gone by clock 6.2
		transparency = { { 0, 0 }, { 0.6, 0 }, { 1, 1 } },
		lifetime = { 0.6, 0.85 },
		zOffset = -5, -- drawn behind the die: shards never lie over its faces
		speed = { 14, 30 }, -- fast; stays to stay in frame at the 26-stud camera
		spread = 180,
		accel = Vector3.new(0, -5, 0),
		drag = 1.5,
		rotation = { 15, 75 },
		rotSpeed = { -90, 90 },
		burst = 24,
		spark = true,
	},
	{ -- 20 small gold diamond shards flying outward (gone by clock 6.2)
		texture = TEX.gem,
		color = GOLD_FLAT,
		size = { { 0, 0.5 }, { 0.4, 1 }, { 1, 0.3 } },
		transparency = { { 0, 0 }, { 0.6, 0 }, { 1, 1 } },
		squash = 0,
		lifetime = { 0.6, 0.85 },
		zOffset = -5,
		speed = { 12, 26 },
		spread = 180,
		accel = Vector3.new(0, -3, 0),
		drag = 1.2,
		rotation = { 0, 360 },
		rotSpeed = { -150, 150 },
		burst = 22,
		spark = true,
	},
	mk(FLAT, { -- green rim ring round the burst
		texture = "FxTex_Shockwave",
		color = LIME_RING,
		size = { { 0, 4 }, { 1, 18 } },
		transparency = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
		lifetime = 0.8,
		attOffset = { 0, -5.7, 0 },
		burst = 1,
	}),
}

-- HOLD 6.4-8.2: sparse gold drift around the die, a breathing halo; the smoke curls keep going. Emission stops at 7.6.
local hold = {
	{
		texture = TEX.diamond,
		color = GOLD,
		size = { { 0, 0.6 }, { 0.4, 1.1 }, { 1, 0.35 } },
		transparency = { { 0, 1 }, { 0.12, 0 }, { 0.8, 0.1 }, { 1, 1 } },
		squash = 0,
		lifetime = { 1.8, 2.0 }, -- visible at clock 7.5 and 8.2: emitted up to 7.6, alive to 9.4
		speed = { 1, 3 },
		accel = Vector3.new(0, 2.5, 0),
		rotation = { 38, 52 },
		rotSpeed = { -20, 20 },
		shape = "Sphere",
		shapeStyle = "Surface", -- sparkles ring the die instead of hiding behind it
		shapeRadius = 5.5,
		burst = 4,
		rate = 20,
		window = { 0, 1.8 },
		spark = true,
	},
	{
		texture = TEX.diamond, -- a second ring of bright diamonds, wider and quicker
		color = GOLD_HOT,
		size = { { 0, 0.4 }, { 0.4, 0.85 }, { 1, 0.25 } },
		transparency = { { 0, 1 }, { 0.12, 0 }, { 0.8, 0.1 }, { 1, 1 } },
		squash = 0,
		lifetime = { 1.5, 2.0 },
		speed = { 1.5, 4 },
		accel = Vector3.new(0, 2, 0),
		rotation = { 38, 52 },
		rotSpeed = { -30, 30 },
		shape = "Sphere",
		shapeStyle = "Surface",
		shapeRadius = 7.5,
		burst = 3,
		rate = 12,
		window = { 0, 1.8 },
	},
	{ -- swirling green smoke at the bottom of the frame
		texture = TEX.curl,
		color = SMOKE,
		size = { { 0, 7 }, { 0.5, 12 }, { 1, 17 } },
		transparency = { { 0, 1 }, { 0.3, 0.45 }, { 0.7, 0.68 }, { 1, 1 } },
		lifetime = 2.0,
		speed = { 0.5, 2 },
		accel = Vector3.new(2, 0.6, 0),
		rotation = { 0, 360 },
		rotSpeed = { 70, 130 },
		lightEmission = 0.3,
		zOffset = -3,
		shape = "Disc",
		shapeRadius = 9,
		attOffset = { 0, -6, 0 },
		burst = 2,
		rate = 3,
		window = { 0, 1.8 },
		low = "skip",
	},
	{ -- gold halo, kept low so the green die still reads
		texture = "FxTex_SoftGlow",
		color = GOLD,
		size = { { 0, 10 }, { 1, 15 } }, -- wide and faint: no hard disc
		transparency = { { 0, 1 }, { 0.2, 0.85 }, { 0.7, 0.9 }, { 1, 1 } }, -- faint warm glow: a strong one washed the hold boss gold
		lifetime = 2.0,
		speed = 0,
		zOffset = -4,
		burst = 1,
		rate = 2,
		window = { 0, 1.8 },
	},
}

-- Reduced motion: one still stage, a halo and a few sparks, nothing above 0.6 opacity.
local reduced = {
	{
		texture = "FxTex_SoftGlow",
		color = GOLD,
		size = { { 0, 10 }, { 1, 12 } },
		transparency = { { 0, 1 }, { 0.2, 0.6 }, { 0.8, 0.65 }, { 1, 1 } },
		lifetime = 2.0,
		speed = 0,
		zOffset = -4,
		burst = 1,
	},
	{
		texture = "FxTex_HardGlow",
		color = GOLD,
		size = { { 0, 0.3 }, { 0.5, 0.6 }, { 1, 0.15 } },
		transparency = { { 0, 1 }, { 0.2, 0.4 }, { 1, 1 } },
		squash = 0,
		lifetime = 1.5,
		speed = { 0.2, 1 },
		shape = "Sphere",
		shapeRadius = 6,
		burst = 6,
		spark = true,
	},
}

return table.freeze({
	heroYaw = 145, -- die pose from the reveal on (_job/ref/hero_pose_M05_owner.png)
	heroPitch = 40,
	boss = "GoblinKing",
	ghost = { hex("#FFC93C"), hex("#7CFF2E") }, -- boss rim light first -> last
	void = hex("#030A06"),
	column = hex("#D8F020"),
	smoke = { hex("#4CB82A"), hex("#4CB82A") }, -- the director's edge smoke (left / right): deep green
	glow = hex("#FFC93C"),
	haze = hex("#7CFF2E"),
	events = {
		{ name = "Gather", at = 0, anchor = "floor", layers = gather },
		{ name = "Smoke", at = 0, anchor = "floor", layers = smoke },
		{ name = "Boss", at = T_BOSS, anchor = "floor", layers = boss },
		{ name = "Rise", at = T_RISE, anchor = "floor", layers = rise },
		{ name = "Burst", at = T_BURST, anchor = "apex", layers = burst },
		{ name = "Hold", at = T_HOLD, anchor = "apex", layers = hold },
	},
	reducedEvents = { { name = "Hold", at = 0.2, anchor = "apex", layers = reduced } },

	-- Stage fields read by the director when present (clock seconds; studs from the stage origin; tune at capture).
	reducedPoseT = 6.6, -- reduced motion: the still stage is the hold pose
	bossPose = { bossHeight = 40, bossBehind = 12.8, bossUp = -6.6, bossLean = 6 }, -- crown ~21 studs up, hands near the floor
	-- panel 2 low wide on the ring / panel 3 close on the boss (die hidden) / panel 4 die framed, boss above / panel 5 push / panel 6 hold
	camera = {
		{ t = 0.6, pos = Vector3.new(0, 11, 32), target = Vector3.new(0, 11, 0), fov = 35, ease = "linear" },
		{ t = 1.8, pos = Vector3.new(0, 10.5, 30), target = Vector3.new(0, 11, 0), fov = 35, ease = "smooth" },
		{ t = 2.45, pos = Vector3.new(0, 8, 17.5), target = Vector3.new(0, 6.3, -12.8), fov = 40, ease = "smooth" },
		{ t = 3.5, pos = Vector3.new(0, 8, 16.5), target = Vector3.new(0, 6.3, -12.8), fov = 40, ease = "smooth" },
		{ t = 4.4, pos = Vector3.new(0, 11.5, 27), target = Vector3.new(0, 10, 0), fov = 35, ease = "smooth" },
		{ t = 5.3, pos = Vector3.new(0, 11.3, 26), target = Vector3.new(0, 10, 0), fov = 35, ease = "smooth" },
		{ t = 5.8, pos = Vector3.new(0, 11.4, 20.5), target = Vector3.new(0, 10.2, 0), fov = 31, ease = "smooth" },
		{ t = 8.2, pos = Vector3.new(0, 11.8, 22.5), target = Vector3.new(0, 11.6, 0), fov = 33, ease = "smooth" },
	},
	-- boss opacity (not scaled): in 2.0-2.35, held, a dim ghost from 3.5 on, fainter through the hold
	ghostKeys = {
		{ 2.0, 0 },
		{ 2.35, 1 },
		{ 3.4, 1 },
		{ 3.8, 0.18 }, -- the Stage ghost level (Data.Stage.ghostFaint), held to the end of the hold
		{ 8.2, 0.18 }, -- (Tune ghostReveal 0 takes him to nothing at the reveal)
	},
	ghostPeak = 1, -- ghostKeys are final opacities
	dieSil = { 3.5, 5.3 }, -- die hidden before 3.5, a black rim-lit silhouette (gold rim) until the reveal, then the real die
	rimLights = 1, -- one boss rim light: key + burst + rim = 3 lights
	columnAlpha = 0, -- the storyboard has no light column
})
