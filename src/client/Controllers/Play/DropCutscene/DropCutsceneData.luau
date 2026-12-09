-- Drop cutscene data: the three Mythic cutscenes (BossM03 / BossM04 / BossM05 hold the emitter events and palettes), the director
-- levers (Data.Tune) and the stage geometry (Data.Stage). Look only: nothing here decides a drop or any number.
local Timing = require(game:GetService("ReplicatedStorage").Shared.DropCutscene)
local Data = {}
Data.UNIT = 3.2 -- the stage is the design spec's coordinates x UNIT (spec die final centre (0,3,0) -> (0, 9.6, 0), camera (0,4,12) -> (0,12.8,38.4))

-- Anchors the director resolves to a stage point: home = die at rest, floor = ground under the die, apex = die at the top of the rise.
Data.ANCHORS = table.freeze({ home = true, floor = true, apex = true, boss = true })

-- Per cutscene: heroYaw / heroPitch = the die's pose from the reveal on (matches its icon / owner reference), boss = EnemyModels template (nil: no ghost), ghost = tint at first / last, void = the near-black stage colour, column = the rise beam colour.
Data.Cutscenes = table.freeze({
	M03 = require(script.Parent.BossM03), -- rebuilt from the storyboard in its own module (shape as above, plus camera / ghostKeys / dieSil / bossPose)
	M04 = require(script.Parent.BossM04), -- rebuilt from the storyboard in its own module (shape as above, plus camera / ghostKeys / dieSil)
	M05 = require(script.Parent.BossM05), -- rebuilt from the storyboard in its own module (shape as above, plus camera / ghostKeys / dieSil / bossPose)
})

-- Per-cutscene director levers over the Data.Stage defaults (ghostSeen, ghostHold, ghostGrow, ghostUp, frameLift, keyMul, rimMul),
-- kept here so the Boss modules stay content-only. Storyboard panels 4 / 6: M03 the King stays large and fairly solid behind the die,
-- M04 no boss at all (the dragon's eyes are the only pink), M05 a visible boss in the suspense and a dim 28% one in the hold.
Data.Tune = table.freeze({
	M03 = table.freeze({
		eyeBloom = 0.3,
		ringBack = 9,
		realBloom = 0.3,
		vignette = 0.3, -- corners stay mid-purple at the hold
		smokeKeep = 1.2, -- the director smoke keeps its violet: the hold ends mid-purple, not a black void
		ghostSeen = 0.55, -- a solid boss, not a washed ghost
		ghostHold = 0.55, -- the boss dims in the hold
		bossOpaque = 1, -- dim by tint only: nothing shows through the boss
		ghostGrey = 0.4, -- the hold boss lifts toward a warm mid tone (visible against the purple, not a black hole)
		opaqueMin = 1, -- the dim boss is opaque: ring and glow never show through
		bossFloor = 0.48, -- multiplicative dim ~0.5 at the hold, hue kept
		greyTint = Color3.new(0.95, 0.72, 0.62), -- warm maroon-gold, keeps his colours
		smokeWide = 1.45,
		ghostReveal = 0.3,
		ghostGrow = 1.1,
		ghostUp = 2.3,
		dieMul = 1.2,
		dieBase = 0.56, -- panels 4-6: the die is ~50% of the frame width, whole in frame (at the true FOV 35 the owner scale fills 62% and crops)
		silDrop = -0.1, -- panel 4: the silhouette centre ~62% down the frame
		dieRaise = 0.12, -- die centre ~58% down the frame (panels 5-6)
		silNoWolf = true, -- the black silhouette is the clean cube (body, pips, trim, gems), no coiled creature
		flashMul = 0.45,
		haloMul = 0.5,
		tintMul = 0,
		ambMul = 0.15,
		lightMul = 0.8,
		bodyDim = 0.05,
		handScale = 0.75,
		handReach = 0, -- the fists stay on the forearms: no gap
		bossVal = 0.6,
		bossSat = 0.9,
		holdRing = {
			-- suspense (3.6-5.3): two tilted orbit arrows round the silhouette (panel 4), one behind it on the left, one in front lower right
			{
				t = { 3.6, 5.3 },
				size = 20,
				tilt = 72,
				spin = 40,
				wobble = 0,
				color = Color3.fromHex("#E2C4FF"),
				image = "FxTex_SwirlArrow",
				turn = -45,
				back = 0,
				alpha = 0.4,
			},
			{
				t = { 3.6, 5.3 },
				size = 20,
				tilt = 72,
				spin = 40,
				wobble = 0,
				color = Color3.fromHex("#C690FF"),
				image = "FxTex_SwirlArrow",
				turn = -45,
				back = 0,
				phase = 180,
				alpha = 0.4,
			},
			-- hold: a violet radial glow just behind the die lights the centre (not the capped smoke window)
			{
				size = 26,
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#7B3FFF"),
				image = "FxTex_SoftGlow",
				alpha = 0.4,
				back = 3,
			},
			-- hold (5.6-8.6): a thin bright ribbon, two opposite arcs, no thick halo ring
			{ size = 18, tilt = 66, spin = 80, color = Color3.fromHex("#9B5CFF"), alpha = 0.2 },
			{
				size = 28,
				tilt = 62,
				spin = 60,
				wobble = 8,
				color = Color3.fromHex("#E0C8FF"),
				image = "FxTex_RingThin",
				alpha = 0.5,
			},
			{
				size = 31,
				tilt = 56,
				spin = -50,
				wobble = 8,
				color = Color3.fromHex("#C99BFF"),
				image = "FxTex_RingThin",
				phase = 90,
				alpha = 0.4,
			},
		},
		silRim = 0.5, -- soft rim, not a hard stroke
		silPipDim = 0.6, -- the silhouette's pips glow at ~40%
		recolor = {
			Pips = Color3.fromHex("#7B3FFF"),
			Gem = Color3.fromHex("#7B3FFF"),
			EyeL = Color3.fromHex("#8A44FF"),
			EyeR = Color3.fromHex("#8A44FF"),
			Body = Color3.fromHex("#3E2F6E"),
		}, -- Neon brightens: authored #9B4DFF reads magenta, so aim bluer
	}),
	M04 = table.freeze({
		ghostSeen = 0,
		ghostHold = 0,
		frameLift = 0.04,
		dieMul = 1.15,
		flashMul = 0.2,
		haloMul = 0.2,
		tintMul = 0, -- the Jester keeps his own orange / purple stripes
		dieBase = 0.68, -- FOV 35 design look: die ~45% of the frame width at 5.5 (0.5 measured 34%), the silhouette follows
		dieRaise = -0.04, -- the die sits a little lower: the wolf's ears stay inside the frame
		bossVal = 0.95, -- panel 3: saturated, not blown out
		bossSat = 1.2,
		smokeMul = 1.5,
		blowMul = 0.07, -- calmer white core behind the die: the dragon stays readable against it
		silBloom = 0.45, -- softer, glowing rim: the jagged silhouette edge blurs
		bossLook = table.freeze({ drop = {}, color = { Glove = "#C9BEDB", Mask = "#C9BEDB", Collar = "#C9BEDB" } }), -- lavender-grey gloves / mask / ruff (Color multiplies the texture)
		bloomThreshold = 0.75,
		realBloom = 0.6, -- High keeps the pips / gems glowing like Low (the engine glow is off under the show's post effects)
		lightMul = 0.55, -- smaller, calmer pip glow on the die top
		handScale = 1.25, -- near hand toward the camera, not cropped
		handReach = 0.1,
		-- no recolor: a game script cannot tint the textured die (flat colour would drop the top-face bells / spade card), and the baked colours already match
		silPips = 0, -- the silhouette's pips stay black; one dragon eye glows (panel 4)
		silEyes = 1,
		armAim = { [1] = Vector3.new(0.1, -0.1, -1), [-1] = Vector3.new(-0.9, 0.7, -0.4) }, -- right hand at the camera, left raised open
	}),
	M05 = table.freeze({
		ghostSeen = 0.4,
		ghostHold = 0.32, -- clearer green ghost behind the die, keeps its colour
		bossOpaque = 1, -- dim by tint only, never by Transparency
		lightMul = 0.55, -- the die's own light on the revealed die (pips / gems glow)
		realBloom = 0.3,
		silLightMul = 0.04, -- ... but the silhouette phase does not blow the boss chest out
		bossFloor = 0.28,
		ghostReveal = 0, -- fully gone at the reveal (5.3)
		ghostGrey = 0.7, -- the hold ghost is a muted green, not grey-olive
		greyTint = Color3.new(0.55, 0.95, 0.55),
		silRimMul = 1.1, -- even, clearly visible rim
		bossLook = { -- stage-clone-only look of the Goblin King (the EnemyModels template is never touched)
			drop = { "Medallion", "Belt_Strap", "Belly", "Skin_Torso", "Cape_Lining" }, -- yellow discs, tan bar, and the belly ball (hidden behind the cape)
			color = {
				Cape_Outer = "#5A1021",
				Cape_Lining = "#4A0C18",
				Ermine = "#7A3438", -- sleeves read as cape, not white
				Skin_Ear = "#6E7A2C",
				Ear_Inner = "#8A3A3A",
				Skin_Torso = "#5E1424", -- the lower mass is the maroon cape, not a lime ball
				Belly = "#4E1030",
				Skin_Head = "#6A8A28",
				Arm_L_Hand = "#7A9A2C",
				Arm_R_Fist = "#668626",
				Arm_L_Fore = "#506C1E",
				Arm_R_Fore = "#506C1E",
				Arm_L_Upper = "#3E5A1A",
				Arm_R_Upper = "#3E5A1A",
				Nose = "#A8505A",
				Mouth_Tongue = "#A8505A",
			},
			claws = 0, -- floating finger bars read as combs: none
			clawColor = "#C9A24A", -- bronze talons, not bone
			scale = { Skin_Torso = 0.2, Belly = 0.6, Cape_Outer = 1.3, Arm_L_Fore = 1.5, Arm_R_Fore = 1.5 }, -- smaller belly, bigger cape mass
		},
		ghostUp = 2.6, -- lower boss: the crown stays inside the frame at 4.4 / 5.25
		keyMul = 0.5,
		rimMul = 1.1, -- boss rim / backlight
		eyeDim = 0.3, -- boss eye glow clamped
		capeDim = 0.5, -- the cape hem reads as a soft shape, not a bright slab
		endDim = 0.6,
		auraMul = 0.45,
		dieRiseSpan = { 5.3, 5.9 }, -- low under the boss face to the reveal, then up to the hold height
		silBare = false, -- the black dragon coil stays: a spiky head and mane on the cube (panel 4)
		silTrim = Color3.fromHex("#060806"), -- uniform black silhouette: the thin gold rim is the only edge
		silPipDim = 0.92, -- pips almost black: no face
		recolor = { Wolf = Color3.fromHex("#E0A820"), WolfHi = Color3.fromHex("#F5CB4A") }, -- gold dragon, not orange-brown
		silNoWolf = true, -- M05 die parts Wolf / WolfHi / Eye / Nose are dropped; Body, Pips, Trim, Gem, GemFrame stay
		silDrop = 0.24, -- lower, under the boss face
		dieBase = 1.13, -- measured at FOV 35: 0.5 = 17% of the frame width, 1.25 = 49% and 93% of its height; 0.9 ~35% x ~67%; S.dieScale untouched
		dieMul = 1.0, -- die ~45-50% of the frame width, as the storyboard panels 4-6
		handScale = 0.85, -- fists ~65% of the old size, still on their forearms
		handReach = 0, -- no extra push: the fists were floating off the arms
		blowMul = 0.3, -- reveal core stays a gold-green glow, not a white blowout
		coreTint = 0.55,
		rimOutline = 0.7, -- thin outline on the cape hem, not a bright orange line
		flashMul = 0.45,
		dieRaise = -0.04, -- the die sits lower at the reveal / hold: the boss mouth stays clear
		haloMul = 0.5,
		tintMul = 0,
	}),
})

-- Stage geometry (studs): die centre height at rest, how far it rises, die scale, boss height / distance behind the die.
-- Camera: high-angle (camPitch degrees above the horizon, looking down), dist studs from the look point, slow push-in.
local U = Data.UNIT
Data.Stage = table.freeze({
	origin = Vector3.new(0, 4000, 0), -- far above the arena; clones only
	unit = U,
	floorY = 3, -- the dark floor / dais / pool sit this far below the die's rest height so they stay low in the frame
	dieY = 2.2 * U, -- rest (spec 0.45-1.00)
	rise = 0.8 * U, -- to the spec's (0, 3, 0)
	bob = 0.25,
	dieScale = 0.513 * U, -- 0.57 x 0.9: the die reads ~10% smaller in every beat (owner, 2026-12-08)
	dieSpin = 120, -- degrees short of the hero pose at the start of die_rise_turn120 (t 3.5-4.8); the turn ends exactly on it
	holdSwing = 10, -- degrees the die sways either side of the hero pose over hold_die_turn20 (t 6.4-8.2), back on it at the end
	bossHeight = 42,
	bossBehind = 4 * U, -- spec: the boss stands at (0, 3, -4)
	bossUp = -5.5, -- boss centre relative to the die's apex centre (head and shoulders fill the frame behind the die)
	bossLean = 6,
	-- Camera keyframes on the cutscene clock (placeholders until the camera studies are merged): { t, pos, target, fov, ease }.
	-- ease shapes the segment that ENDS at the key: "smooth" or "linear".
	camera = {
		{ t = 0.6, pos = Vector3.new(0, 4, 12) * U, target = Vector3.new(0, 3, 0) * U, fov = 35, ease = "linear" },
		{
			t = 3.5,
			pos = Vector3.new(0, 3.85, 11.25) * U,
			target = Vector3.new(0, 3, 0) * U,
			fov = 35,
			ease = "smooth",
		},
		{ t = 5.3, pos = Vector3.new(0, 3.7, 10.5) * U, target = Vector3.new(0, 3, 0) * U, fov = 35, ease = "smooth" },
		{ t = 8.2, pos = Vector3.new(0, 3.6, 10) * U, target = Vector3.new(0, 3, 0) * U, fov = 35, ease = "smooth" },
	},
	revealAmbient = 0.3, -- share of the palette glow lifted into Lighting.Ambient at the reveal (silhouette -> lit)
	lightRange = 28,
	lightPeak = 1.3,
	keyLight = 1.0,
	rimLight = 0.5,
	tint = 0.12,
	bloom = 0.1, -- reveal pulse only (the live bloom is switched off for the show)
	silBloom = 0.3, -- steady bloom while the die is a silhouette: the rim glows
	flashBrightness = 0, -- ColorCorrection brightness at the reveal pulse (any brightness lifted the black background to grey)
	flashPeak = 0.18, -- full-screen reveal flash peak opacity (Low tier: flashPeakLow); the flash is gone by 0.6 s
	flashPeakLow = 0.12,
	sunBrightness = 0.4, -- Lighting.Brightness for the show (the place's own is 3: blew the boss out)
	envDiffuse = 0.2,
	envSpecular = 0,
	ghostFaint = 0.18, -- the one boss ghost level from the silhouette on (cap; transparency ~0.82): faint but visible to the end of the hold
	ghostSeen = 0.4, -- what the faint level is drawn at (Logic.GhostShow): 0.18 was invisible behind the die (Data.Tune[id] overrides)
	ghostHold = 0.4, -- the same level once the die is revealed (eased in over the reveal; Data.Tune[id] overrides)
	ghostGrow = 1, -- boss scale multiplier from the silhouette on (the camera pulls back to frame the die; 1 = unchanged)
	ghostUp = 0, -- studs the boss rises with that growth (his head stays above the die)
	frameLift = 0.08, -- share of the frame height the whole group is raised from the silhouette on (die sat low)
	keyMul = 1, -- multiplier on the key light and the boss rim lights (exposure of the boss model)
	rimMul = 1,
	ghostGrey = 0, -- hold-ghost desaturation toward green-grey (0 = off)
	ghostReveal = -1, -- boss level in the reveal panel (5.3 - 6.4); < 0 = no dip (straight ease from ghostSeen to ghostHold)
	handScale = 1.6, -- the clone's hands reach at the camera, this much bigger (Data.Tune[id] overrides)
	handReach = 0.25, -- and pushed this share of the arm length further along it
	eyeDim = 0, -- 0..1: Neon parts of the boss (eyes) are darkened by this share
	capeDim = 1, -- multiplier on the Cape_Outer colour once the boss is a dim ghost
	eyeBloom = 0, -- bloom before the real die shows (Full tier): keeps the boss's neon eyes lit
	bloomThreshold = 0.95, -- post bloom threshold (a dim-lit pip under it does not glow: Tune lowers it per boss)
	ringBack = 0, -- holdRing parts are pushed this far away from the camera (a def's own `back` wins)
	realBloom = 0, -- steady bloom while the real die shows (Full tier; Low has no post effects and keeps the engine glow)
	silLightMul = -1, -- die light while it is a silhouette; < 0 = lightMul
	bossOpaque = 0, -- 1: parts the clone ships translucent are drawn opaque (the dim level is a tint only)
	bossVal = 1, -- colour grade of the stage boss only (HSV value / saturation multipliers)
	bossSat = 1,
	dieMul = 1, -- die size multiplier by the reveal (grows from the silhouette on): the die fills more of the frame
	dieBase = 1, -- constant die size factor from the silhouette on (per-boss Tune; the pulse and halo follow it)
	silRim = 0.03, -- the silhouette's glow rim: apparent size over the black shape at its start / growth over the phase
	silRimGrow = 0.05,
	silRimMul = 1,
	flashMul = 1, -- reveal flash (screen flash and bloom pulse) strength
	haloMul = 1, -- size of the white-hot halo sprites behind the die at the reveal
	tintMul = 1, -- reveal colour tint on the whole frame
	ambMul = 1, -- share of the palette lifted into the ambient light at the reveal (a lilac fill tints a near-black die body)
	lightMul = 1, -- the die's own light
	bodyDim = 1, -- value multiplier on the die's body part (1 = as authored)
	silEyes = 0, -- > 0: the silhouette's dragon eyes glow too (default: only the two pips, panel 4)
	silDrop = 0.07, -- share of the frame height the silhouette sits lower than the reveal framing (clear of the boss's mouth)
	dieRaise = 0.03, -- share of the frame height the revealed die is raised (its tail clears the frame bottom)
	smokeMul = 1, -- smoke opacity / colour kept from the theme (low = darker, moodier); vignette = edge darkening strength 0..1
	smokeKeep = 1,
	vignette = 0.55,
	bossFloor = 0.45, -- the dimmed boss never goes below this share of its own colour (no near-black mud in the hold)
	blowMul = 0.55, -- reveal white halo strength (blowout on the die's top / left)
	coreTint = 0, -- share of the palette glow mixed into the reveal core / halo (0 = white)
	rimOutline = 0.85, -- boss rim outline opacity at full level
	endDim = 0, -- share of the lights that fades out over 7.0-8.4 (a slow dim before the cut to black)
	auraMul = 1, -- the hold's steady palette glow around the die
	backglow = 0.2,
	backhaze = 0.4,
	pool = 0.4,
	ringDim = 0.6,
	columnY = 0,
	columnW = 8,
	columnH = 14,
	columnAlpha = 0.85,
	ghostAlpha = 0.55,
	ghostIn = { Timing.Window("boss_fade_in") }, -- cutscene clock 2.00-2.35
	ghostOut = { Timing.Window("boss_dissolve") }, -- cutscene clock 5.90-6.40
})

Data.CUT_LIFT = 0.55 -- the black fades away over t 0.6-1.15
Data.END_BLACK = 0.4 -- the presentation fades out over fade_out, t 8.2-8.6
Data.REDUCED_HOLD = 2.0 -- reduced motion: seconds the still stage is shown
Data.BUILD_WAIT = 1.5 -- seconds the director waits under black for the die model before it plays without it

return table.freeze(Data)
