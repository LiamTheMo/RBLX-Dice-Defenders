-- M04 Court Jester drop cutscene, rebuilt from the storyboard M04.png (void -> clouds, swirls and card motes -> the Jester close
-- up -> the Jester fades to a faint ghost while the die shows as a rim-lit silhouette -> flash + rays + themed burst -> hold).
-- Same shape as the other Data.Cutscenes entries plus the per-boss director levers: camera, ghostKeys, ghostPeak, dieSil,
-- rimLights, columnAlpha (all optional in the director). Look only: nothing here decides a drop. `at` / windows are SHOW seconds
-- (cutscene clock - 0.6). Layers are EmitterLayers specs (<= 6 per event, rate layers have rate x life >= 3 and a burst at start).
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function ramp(a: string, b: string, c: string): { { any } }
	return { { 0, hex(a) }, { 0.5, hex(b) }, { 1, hex(c) } }
end

-- Textures. SWITCH ON after upload: arrow = "FxTex_SwirlArrow", crystal = "FxTex_CrystalShard" (both built, not yet in FxTextures).
local TEX = {
	arrow = "FxTex_SwirlArrow", -- stand-in for FxTex_SwirlArrow (curved arrow); the sheet shows no L11 gold, only tinted streaks
	crystal = "FxTex_CrystalShard",
	diamond = "FxTex_M04_SuitDiamond", -- white glow card suits, tinted pink / teal by the layer colour
	spade = "FxTex_M04_SuitSpade",
}

local PINK = ramp("#FF9AD2", "#FF2E92", "#8A1E7A")
local TEAL = ramp("#8CFFF0", "#19E6CC", "#0E6E8A")
local PINK_SMOKE = ramp("#C04AA8", "#8A2E8E", "#5B2A7A")
local TEAL_SMOKE = ramp("#2FB8B0", "#1C7A92", "#2E4A8A")
local ARROW_WHITE = ramp("#FFC8E6", "#FF8CC8", "#B03C96") -- the white streak arrows of panels 2-3 (never a white stop)

local FLAT = { orientation = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ground-plane stamps (speed 0 is degenerate)

local function with(base: { [string]: any }, o: { [string]: any }): { [string]: any }
	local r = table.clone(base)
	for k, v in o do
		r[k] = v
	end
	return r
end

-- A steady layer: burst at the window start, rate x lifetime >= 3. `boost` raises the rate from showT `at` (the boss entrance).
local function steady(base: { [string]: any }, w: number, rate: number, boost: { number }?): { [string]: any }
	local l = with(base, { burst = base.burst or 2, rate = rate, window = { 0, w } })
	if boost then
		l.tween =
			{ Rate = { { 0, rate }, { boost[1] - 0.2, rate }, { boost[1], rate * boost[2] }, { w, rate * boost[2] } } }
	end
	return l
end

local SMOKE = { texture = "FxTex_Smoke2", lightEmission = 0, drag = 1, accel = Vector3.new(0, 0.6, 0) }
local function smoke(color, x: number, y: number, o: { [string]: any }?)
	return with(SMOKE, {
		color = color,
		size = { { 0, 6 }, { 1, 13 } },
		transparency = { { 0, 1 }, { 0.25, 0.4 }, { 0.7, 0.6 }, { 1, 1 } },
		lifetime = { 1.0, 1.4 },
		speed = { 0.4, 1.2 },
		spread = 90,
		rotation = { 15, 330 },
		rotSpeed = { -25, 25 },
		shape = "Disc",
		shapeRadius = 6,
		attOffset = { x, y, 0 },
	}, o or {})
end

local function spiral(color, x: number, y: number, z: number, spin: { number }, o)
	return with({
		texture = "FxTex_Spiral",
		color = color,
		size = { { 0, 9 }, { 0.4, 17 }, { 1, 23 } },
		transparency = { { 0, 1 }, { 0.25, 0.35 }, { 0.7, 0.6 }, { 1, 1 } },
		lifetime = { 1.3, 1.6 },
		speed = 0.3,
		rotation = { 20, 300 },
		rotSpeed = spin,
		attOffset = { x, y, z },
	}, o or {})
end

-- Card-suit confetti (the sheet's pink and teal diamonds and spades): upright glyph, slow tumble. Pass texture = TEX.spade for spades.
local function motes(color, o)
	return with({
		texture = TEX.diamond,
		color = color,
		size = { { 0, 0.5 }, { 0.5, 1.4 }, { 1, 0.6 } },
		transparency = { { 0, 1 }, { 0.15, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
		lifetime = { 0.9, 1.8 },
		speed = { 0.4, 4.5 },
		spread = 180,
		accel = Vector3.new(0, -1, 0),
		rotation = { -25, 25 },
		rotSpeed = { -25, 25 },
		shape = "Sphere",
		shapeStyle = "Volume",
		shapeRadius = 11,
	}, o or {})
end

-- The glowing ground ring for the whole show (dashed ring = ring + streak particles, flat on the floor, no disc): 2 emitters (ring + rising motes).
local ground = {
	name = "Ground",
	at = 5.8, -- the ring belongs to the hold (clock 6.4): no dashed arcs through gather, suspense or the 6.2 flash
	anchor = "floor",
	layers = {
		steady(
			with(FLAT, {
				texture = "FxTex_RingDash",
				color = ramp("#8CFFF0", "#FF58B6", "#8A1E7A"),
				size = { { 0, 10 }, { 0.5, 14 }, { 1, 18 } },
				transparency = { { 0, 1 }, { 0.25, 0.55 }, { 0.75, 0.7 }, { 1, 1 } },
				zOffset = -5, -- behind the die, never over its lower face
				lifetime = { 1.7, 2 },
				rotation = { 10, 300 },
				rotSpeed = { 25, 55 },
				attOffset = { 0, 2.6, 0 }, -- just under the die, not on the far floor
				burst = 1,
			}),
			1.8,
			2
		),
		steady( -- diamond motes rising off the ring (panel 2 / 4)
			motes(ramp("#8CFFF0", "#FF58B6", "#FF9AD2"), {
				emissionDirection = "Top",
				shape = "Disc",
				shapeStyle = "Volume",
				shapeRadius = 8,
				spread = 15,
				speed = { 3, 8 },
				accel = Vector3.new(0, 1.5, 0),
				lifetime = { 1.6, 2.0 },
				attOffset = { 0, 2.8, -4 }, -- behind the die, never across the silhouette
			}),
			1.8,
			8
		),
	},
}

-- GATHER 0.6-2.0 and BOSS 2.0-3.5 (show 0-2.9): two opposed swirl arcs, two converging
-- arrow streaks, suit-diamond confetti, broad teal rays behind the Jester from his entrance (show 1.4). Anchor "boss".
local BOOST = { 1.4, 1.5 }
-- Gather confetti on a wide ring (a Disc facing the camera, emitted from its rim) that drifts inward round the dark centre.
local function ringMotes(base: { [string]: any }, o: { [string]: any }): { [string]: any }
	return motes(
		base.color,
		with({
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			tilt = 90,
			shapeRadius = 12,
			attOffset = { 0, 2, -6 },
			speed = { 2, 4 },
			spread = 0,
			zOffset = -5,
			burst = 14,
			lifetime = { 1.0, 1.3 },
		}, o)
	)
end
local RING_PINK = ringMotes(
	{ color = ramp("#FF4FB0", "#FF2E92", "#8A1E7A") },
	{ size = { { 0, 0.8 }, { 0.5, 1.4 }, { 1, 0.8 } } }
)
local RING_TEAL = ringMotes({ color = TEAL }, {
	texture = TEX.spade,
	size = { { 0, 0.9 }, { 0.5, 1.6 }, { 1, 0.8 } },
	transparency = { { 0, 1 }, { 0.15, 0.5 }, { 0.7, 0.62 }, { 1, 1 } },
})

local gather = {
	name = "Gather",
	at = 0,
	anchor = "boss",
	layers = {
		steady({
			texture = "FxTex_E11_ScytheArc2",
			color = TEAL,
			size = { { 0, 10 }, { 0.5, 20 }, { 1, 25 } }, -- thin tapered crescent
			squash = 0.5,
			lowFull = true,
			transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.7, 0.5 }, { 1, 1 } }, -- big teal swoosh, panel 2
			lifetime = { 1.3, 1.6 },
			speed = 0.3,
			rotation = { 200, 250 },
			rotSpeed = { -35, -15 },
			attOffset = { -6, 3, -2 },
			zOffset = -4, -- behind the Jester
			burst = 1,
		}, 2.9, 2.4, BOOST),
		steady({ -- one pink arc (not a bullseye), sweeping the opposite way to the teal one
			texture = "FxTex_E11_ScytheArc2",
			color = PINK,
			size = { { 0, 9 }, { 0.5, 18 }, { 1, 23 } },
			squash = 0.5,
			lowFull = true,
			transparency = { { 0, 1 }, { 0.2, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
			lifetime = { 1.3, 1.6 },
			speed = 0.3,
			rotation = { 20, 60 },
			rotSpeed = { -35, -15 }, -- both arcs turn the same way
			attOffset = { 6, -3, -2 },
			zOffset = -4, -- behind the Jester
			burst = 1,
		}, 2.9, 2.5, BOOST),
		steady({ -- big bottom-right arrow converging up and in (panel 2; pink ramp, never a white stop)
			texture = TEX.arrow,
			color = ARROW_WHITE,
			size = { { 0, 3 }, { 1, 4.5 } },
			squash = -0.5,
			transparency = { { 0, 0.55 }, { 0.5, 0.45 }, { 1, 1 } }, -- dimmer: no white knot where the arrows meet
			lifetime = { 0.8, 1.0 },
			speed = { 7, 10 },
			spread = 6,
			orientation = "VelocityParallel",
			emissionDirection = "Left",
			attAngles = { 0, 0, -20 },
			attOffset = { 6, -6, -2 },
			zOffset = -4, -- behind the Jester
			burst = 1,
		}, 2.9, 4),
		steady(RING_PINK, 2.5, 12, BOOST),
		steady(RING_TEAL, 2.5, 12, BOOST),
	},
}

-- Second pair of confetti emitters: the other two corners (the layer cap per effect is 6).
local gather2 = {
	name = "Gather2",
	at = 0,
	anchor = "boss",
	layers = {
		steady(with(RING_PINK, { shapeRadius = 8, attOffset = { 0, 2, -6 } }), 2.5, 10, BOOST),
		steady(with(RING_TEAL, { shapeRadius = 8, attOffset = { 0, 2, -6 } }), 2.5, 10, BOOST),
	},
}

-- One pink swoosh in FRONT of the Jester's lower torso (panel 3 foreground): zOffset +5 draws it over the body.
local foreArc = {
	name = "ForeArc",
	at = 1.5,
	anchor = "boss",
	layers = {
		steady({
			texture = "FxTex_E11_ScytheArc2",
			color = PINK,
			size = { { 0, 18 }, { 0.5, 30 }, { 1, 34 } },
			transparency = { { 0, 1 }, { 0.2, 0.5 }, { 0.7, 0.65 }, { 1, 1 } }, -- faint: bright additive over the Jester washes his hat and ruff pale in High
			lifetime = { 1.0, 1.3 },
			speed = 0.3,
			rotation = { 150, 190 },
			rotSpeed = { -30, -15 },
			attOffset = { 3, -6, 4 },
			zOffset = 5,
			burst = 1,
		}, 0.9, 3.4),
	},
}

-- SUSPENSE 3.5-5.3 (show 2.9-4.7): colour sits BEHIND the black die, two fat curved arrows at unequal angles (top right pink,
-- bottom left teal), diamond motes (the edge smoke is the director's). Anchor apex.
local rise = {
	name = "Rise",
	at = 2.9,
	anchor = "apex",
	layers = {
		steady({
			texture = "FxTex_SoftGlow",
			color = PINK,
			size = { { 0, 14 }, { 1, 21 } },
			transparency = { { 0, 1 }, { 0.2, 0.45 }, { 0.7, 0.55 }, { 1, 1 } },
			lifetime = { 1.6, 1.8 },
			speed = 0,
			attOffset = { 2.5, 0.5, -3 },
			burst = 1,
		}, 1.8, 2, { 1.0, 1.6 }),
		steady({
			texture = "FxTex_SoftGlow",
			color = TEAL,
			size = { { 0, 12 }, { 1, 18 } },
			transparency = { { 0, 1 }, { 0.2, 0.45 }, { 0.7, 0.55 }, { 1, 1 } },
			lifetime = { 1.6, 1.8 },
			speed = 0,
			attOffset = { -3.5, 0, -3 },
			burst = 1,
		}, 1.8, 2, { 1.0, 1.6 }),
		steady({
			texture = TEX.arrow,
			color = PINK,
			size = { { 0, 2.5 }, { 0.5, 3.5 }, { 1, 2.5 } },
			transparency = { { 0, 1 }, { 0.2, 0.4 }, { 0.6, 0.5 }, { 1, 1 } },
			lifetime = { 0.8, 0.9 },
			speed = 0.2,
			rotation = { -35, -15 },
			rotSpeed = { 6, 14 },
			attOffset = { 4.5, 3.5, -2 }, -- behind the silhouette
			burst = 1,
		}, 1.0, 4), -- ends by 4.8 so no arrow is left in the hold
		steady({
			texture = TEX.arrow,
			color = TEAL,
			size = { { 0, 2.5 }, { 0.5, 3.5 }, { 1, 2.5 } },
			transparency = { { 0, 1 }, { 0.2, 0.45 }, { 0.6, 0.55 }, { 1, 1 } },
			lifetime = { 0.8, 0.9 },
			speed = 0.2,
			rotation = { 100, 128 }, -- not 180 from the pink arrow: no pinwheel
			rotSpeed = { -14, -5 },
			attOffset = { -4.5, -3.5, -2 },
			burst = 1,
		}, 1.0, 4), -- ends by 4.8 so no arrow is left in the hold
		steady({ -- tapered pink swirl arc behind the silhouette (panel 4)
			texture = "FxTex_E11_ScytheArc2",
			color = PINK,
			size = { { 0, 8 }, { 0.5, 15 }, { 1, 18 } },
			squash = 0.5,
			transparency = { { 0, 1 }, { 0.2, 0.35 }, { 0.7, 0.55 }, { 1, 1 } },
			lifetime = { 1.2, 1.5 },
			speed = 0.2,
			rotation = { 20, 50 },
			rotSpeed = { -30, -15 },
			attOffset = { 4, 3, -3 },
			burst = 1,
		}, 1.7, 3),
		steady({
			texture = "FxTex_E11_ScytheArc2",
			color = PINK,
			size = { { 0, 8 }, { 0.5, 14 }, { 1, 17 } },
			squash = 0.5,
			transparency = { { 0, 1 }, { 0.2, 0.4 }, { 0.7, 0.6 }, { 1, 1 } },
			lifetime = { 1.2, 1.5 },
			speed = 0.2,
			rotation = { 190, 230 },
			rotSpeed = { -30, -15 },
			attOffset = { -4, -3, -3 },
			burst = 1,
		}, 1.7, 3),
	},
}

local riseMotes = {
	name = "RiseMotes",
	at = 2.9, -- gone before 4.4: no stray grey diamonds over the silhouette
	anchor = "apex",
	layers = {
		-- behind the black silhouette: small sphere, slow, centred at z -5
		steady(
			motes(PINK, { shapeRadius = 2.5, speed = { 0.5, 1.5 }, lifetime = { 0.5, 0.8 }, attOffset = { 0, 1, -5 } }),
			0.4,
			8
		),
		steady(
			motes(TEAL, {
				texture = TEX.spade,
				shapeRadius = 2.5,
				speed = { 0.5, 1.5 },
				lifetime = { 0.5, 0.8 },
				attOffset = { 0, 1, -5 },
			}),
			0.4,
			8
		),
	},
}

-- REVEAL 5.3 (show 4.7): big flash sprite centred on the die, dense radial rays in two hues, a diamond shard shower. Anchor apex.
local burst = {
	name = "Burst",
	at = 4.7,
	anchor = "apex",
	layers = {
		{ -- radial rays, pink, BEHIND the die so its faces stay readable (the director draws the flash sprite)
			texture = "FxTex_StarBurst",
			color = PINK,
			size = { { 0, 24 }, { 0.5, 38 }, { 1, 48 } }, -- starts wide: the rays clear the die edge at the flash
			transparency = { { 0, 0.2 }, { 0.4, 0.35 }, { 1, 1 } },
			lifetime = { 0.6, 0.9 },
			speed = 0,
			rotation = { 8, 40 },
			rotSpeed = { -25, 25 },
			attOffset = { 0, 0, -4 },
			burst = 4,
			flash = true,
		},
		{ -- teal rays, thinner, counter-turning
			texture = "FxTex_Star12",
			color = TEAL,
			size = { { 0, 22 }, { 0.5, 34 }, { 1, 42 } },
			transparency = { { 0, 0.5 }, { 0.4, 0.65 }, { 1, 1 } },
			lifetime = { 0.6, 0.9 },
			speed = 0,
			rotation = { 20, 70 },
			rotSpeed = { 30, 70 },
			attOffset = { 0, 0, -4 },
			burst = 4,
			flash = true,
		},
		{ -- theme shards + diamond confetti shower, pink to teal (panels 5-6 are full of them)
			texture = TEX.diamond, -- one layer only: a spade layer here would put 9 emitters up with Burst2; spades carry the hold
			color = ramp("#FFD0E8", "#FF58B6", "#19E6CC"),
			size = { { 0, 0.5 }, { 0.5, 0.9 }, { 1, 0.4 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			lifetime = { 0.6, 0.7 },
			speed = { 8, 24 },
			spread = 180,
			accel = Vector3.new(0, -5, 0),
			drag = 1.2,
			rotation = { -25, 25 },
			rotSpeed = { -40, 40 },
			attOffset = { 0, 0, -3 }, -- behind the die, not on its front edge
			burst = 40,
			spark = true,
		},
		{ -- slow glints that hang through the reveal and into the hold
			texture = "FxTex_Sparkle4",
			color = ramp("#FFC8E6", "#8CFFF0", "#FF58B6"),
			size = { { 0, 0.8 }, { 0.5, 1.8 }, { 1, 0.4 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			lifetime = { 0.6, 0.7 },
			speed = { 3, 12 },
			spread = 180,
			drag = 1,
			rotation = { 8, 52 },
			rotSpeed = { -40, 40 },
			burst = 24,
			spark = true,
		},
	},
}

-- m04_second_burst 5.55 (show 4.95): a shockwave ring and jagged teal/pink streaks.
local burst2 = {
	name = "Burst2",
	at = 4.95,
	anchor = "apex",
	layers = {
		{
			texture = "FxTex_Shockwave",
			color = TEAL,
			size = { { 0, 3 }, { 1, 28 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
			lifetime = 0.45,
			speed = 0,
			burst = 1,
		},
		{
			texture = "FxTex_Bolt", -- jagged lightning, pink and teal, flung out from behind the die
			color = ramp("#FFA6D8", "#19E6CC", "#FF2E92"),
			size = { { 0, 5 }, { 0.4, 10 }, { 1, 8 } },
			transparency = { { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
			lifetime = { 0.3, 0.45 },
			speed = { 6, 14 },
			spread = 180,
			rotation = { 0, 360 },
			rotSpeed = { -20, 20 },
			attOffset = { 0, 0, -3 },
			burst = 14,
			spark = true,
		},
	},
}

-- HOLD 6.4-8.2 (show 5.8-7.6): god rays from above, counter-turning orbit swirls round the die's base (the ground ring runs
-- under them), rising sparkles and diamonds. Anchor home. Emission stops at 7.6.
local holdRing = {
	name = "HoldRing",
	at = 5.8, -- orbit swirls (fade in after clock 6.4) + top god-rays up by clock 6.0
	anchor = "home",
	layers = {
		steady(
			with(FLAT, {
				texture = "FxTex_Spiral",
				color = TEAL,
				size = { { 0, 12 }, { 1, 17 } },
				transparency = { { 0, 1 }, { 0.25, 0.3 }, { 0.75, 0.4 }, { 1, 1 } },
				lifetime = { 1.6, 1.8 },
				rotation = { 20, 300 },
				rotSpeed = { -70, -50 },
				attOffset = { 0, -0.8, 0 },
				zOffset = -5,
				burst = 1,
			}),
			1.8,
			2
		),
		steady({
			texture = "FxTex_StarBurst",
			color = ramp("#FF7AC0", "#FFC0E0", "#8A1E7A"), -- pink / white shafts from above
			size = { { 0, 38 }, { 1, 46 } },
			transparency = { { 0, 0.5 }, { 0.3, 0.58 }, { 0.7, 0.75 }, { 1, 1 } },
			lifetime = 2,
			speed = 0,
			rotation = { 10, 80 },
			rotSpeed = { 4, 8 },
			attOffset = { 0, 6, -4 }, -- high, so the rays fall from above
			burst = 1,
		}, 1.8, 1.6),
	},
}

local hold = {
	name = "Hold",
	at = 5.6,
	anchor = "home",
	layers = {
		steady({
			texture = "FxTex_Sparkle4",
			color = TEAL,
			size = { { 0, 0.5 }, { 0.5, 1.3 }, { 1, 0.3 } },
			transparency = { { 0, 1 }, { 0.2, 0.25 }, { 0.7, 0.5 }, { 1, 1 } },
			lifetime = { 1.2, 1.6 },
			speed = { 0.5, 1.6 },
			spread = 180,
			accel = Vector3.new(0, 0.6, 0),
			rotation = { 8, 52 },
			rotSpeed = { -30, 30 },
			shape = "Sphere",
			shapeStyle = "Volume",
			shapeRadius = 9,
			attOffset = { 0, 2.5, 0 },
			burst = 12,
		}, 2, 26),
		steady(
			motes(ramp("#FF4FB0", "#FF2E92", "#8A1E7A"), {
				size = { { 0, 0.4 }, { 0.5, 0.9 }, { 1, 0.4 } },
				lifetime = { 1.6, 2 },
				speed = { 0.3, 1.2 },
				attOffset = { 0, 2.5, -4 }, -- back half only: nothing on the die's front edge
				shapeRadius = 6,
				accel = Vector3.new(0, 0.5, 0),
			}),
			2,
			6
		),
		steady(
			motes(TEAL, {
				texture = TEX.spade,
				lifetime = { 1.6, 2 },
				speed = { 0.3, 1.2 },
				attOffset = { 0, 2.5, -4 },
				shapeRadius = 6,
				accel = Vector3.new(0, 0.5, 0),
			}),
			2,
			6
		),
	},
}

-- Reduced motion: still stage (die at its hero pose, no boss): faint clouds and a soft glow only, no flash.
local reduced = {
	name = "Hold",
	at = 0,
	anchor = "home",
	layers = {
		steady(smoke(PINK_SMOKE, -5, -1.5, { size = { { 0, 5 }, { 1, 10 } } }), 1.4, 9),
		steady(smoke(TEAL_SMOKE, 5, -1.5, { size = { { 0, 5 }, { 1, 10 } } }), 1.4, 9),
		steady({
			texture = "FxTex_SoftGlow",
			color = PINK,
			size = { { 0, 14 }, { 1, 18 } },
			transparency = { { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.7 }, { 1, 1 } },
			lifetime = 1.6,
			speed = 0,
			attOffset = { 0, 1, -3 },
			burst = 1,
			flash = true,
		}, 1.4, 2),
	},
}

-- Camera keyframes (stage studs, cutscene clock). Close on the Jester through gather and boss (panel 3), a quick pull to the
-- die for the silhouette (panel 4), a push in at the reveal and a slow drift through the hold (panels 5-6). The die apex is
-- (0, 9.6, 0); the Jester stands at z = -12.8 with his head near y 25. Tune the numbers in the Studio capture.
local camera = {
	{ t = 0.6, pos = Vector3.new(0, 17, 22), target = Vector3.new(0, 15.5, -12.8), fov = 40, ease = "linear" },
	{ t = 2.0, pos = Vector3.new(-2.5, 19, 16), target = Vector3.new(-2.5, 16, -12.8), fov = 38, ease = "smooth" },
	{ t = 3.5, pos = Vector3.new(-2.5, 19, 14.8), target = Vector3.new(-2.5, 16.4, -12.8), fov = 36, ease = "smooth" },
	{ t = 4.1, pos = Vector3.new(0, 11.4, 19.5), target = Vector3.new(0, 9.6, 0), fov = 35, ease = "smooth" },
	{ t = 5.3, pos = Vector3.new(0, 11.4, 18.8), target = Vector3.new(0, 9.6, 0), fov = 35, ease = "smooth" },
	{ t = 6.2, pos = Vector3.new(0, 11.2, 16.8), target = Vector3.new(0, 9.7, 0), fov = 35, ease = "smooth" },
	{ t = 8.2, pos = Vector3.new(0, 11.0, 16.2), target = Vector3.new(0, 9.7, 0), fov = 35, ease = "smooth" },
}

return table.freeze({
	heroYaw = 145,
	heroPitch = 40,
	boss = "CourtJester",
	ghost = { hex("#FF2E92"), hex("#19E6CC") },
	void = hex("#050818"),
	column = hex("#FF7AC0"),
	smoke = { hex("#FF2E92"), hex("#19E6CC") }, -- the director's edge smoke (left / right)
	glow = hex("#FF2E92"),
	haze = hex("#19E6CC"),
	camera = camera,
	bossPose = { bossHeight = 22, bossBehind = 12.8, bossUp = 1.4, bossLean = 6 }, -- Jester is 6.55 studs tall: ~3.4x; head, hat and both arms inside the panel 3 frame
	-- Jester opacity on the cutscene clock (0..1 x ghostPeak): none until 2.0, in by 2.35, held to 3.5, a faint ghost from 4.1 to 8.2
	ghostKeys = { { 0, 0 }, { 2.0, 0 }, { 2.35, 1 }, { 3.4, 1 }, { 3.7, 0.18 }, { 8.2, 0.18 }, { 8.6, 0 } },
	ghostPeak = 1,
	dieSil = { 3.5, 5.3 }, -- die hidden before 3.5, a black rim-lit silhouette until 5.3, then the real die
	rimLights = 1, -- one boss rim light (the engine's other lights: key + burst) = 3 lights in all
	columnAlpha = 0.25,
	events = { ground, gather, gather2, foreArc, rise, riseMotes, burst, burst2, holdRing, hold },
	reducedEvents = { reduced },
})
