-- Drop cutscene data: the three Mythic cutscenes (BossM03 / BossM04 / BossM05 hold the emitter events and palettes), the director
-- levers (Data.Tune) and the stage geometry (Data.Stage). Look only: nothing here decides a drop or any number.
local Timing = require(game:GetService("ReplicatedStorage").Shared.DropCutscene)
local Data = {}
Data.UNIT = 3.2 -- the stage is the design spec's coordinates x UNIT (spec die final centre (0,3,0) -> (0, 9.6, 0), camera (0,4,12) -> (0,12.8,38.4))

-- Anchors the director resolves to a stage point: home = die at rest, floor = ground under the die, apex = die at the top of the rise.
Data.ANCHORS = table.freeze({ home = true, floor = true, apex = true, boss = true })

-- Per cutscene: heroYaw / heroPitch = the die's pose from the reveal on (matches its icon / owner reference), boss = EnemyModels template (nil: no ghost), ghost = tint at first / last, void = the near-black stage colour, column = the rise beam colour.
Data.Cutscenes = table.freeze({
	XM03 = require(script.Parent.BossM03), -- rebuilt from the storyboard in its own module (shape as above, plus camera / ghostKeys / dieSil / bossPose)
	XM04 = require(script.Parent.BossM04), -- rebuilt from the storyboard in its own module (shape as above, plus camera / ghostKeys / dieSil)
	XM05 = require(script.Parent.BossM05), -- rebuilt from the storyboard in its own module (shape as above, plus camera / ghostKeys / dieSil / bossPose)
})

-- Per-cutscene director levers over the Data.Stage defaults (ghostSeen, ghostHold, ghostGrow, ghostUp, frameLift, keyMul, rimMul),
-- kept here so the Boss modules stay content-only. Storyboard panels 4 / 6: XM03 the King stays large and fairly solid behind the die,
-- XM04 no boss at all (the dragon's eyes are the only pink), XM05 a visible boss in the suspense and a dim 28% one in the hold.
Data.Tune = table.freeze({
	XM03 = table.freeze({
		hideParts = { { "UpperArm", "Pauldron" }, 3.8, 5.4 }, -- r37: the lower arm ghosted through smoke and ring glow
		silRimMul = 0.9, -- a wider, softer violet rim shell
		rimOutline = 0.5, -- violet outline on the fists, thin
		rimMul = 0.5, -- weaker boss rim light: no lilac wash on the torso
		bossLook = table.freeze({
			drop = { "GoldBack" }, -- r33: its gold showed through the ghost as a pale patch on the forearm (found by hiding parts one at a time)
			holdKeep = true,
			color = {
				Fist = "#524C8A",
				Chest = "#1E0A28",
				UpperArm = "#4C3068",
				Belly = "#4A2448",
				GoldBack = "#4A2A62",
			},
		}), -- dark grey-violet fists (Color multiplies the texture)
		silBloom = 0.15, -- the silhouette phase blooms less: the ghost King's crown stays gold, not pale peach
		eyeBloom = 0.12, -- the visor must not bloom white: only the eye sprites glow
		keepHue = { CrownGold = 0.8, EarKnobs = 0.8, GoldBack = 0.8 }, -- parts that keep their own gold through the hold (no grey / dim drift)
		ringBack = 9,
		realBloom = 0.1,
		endFade = 8.5, -- r33: die and fur are hidden from this time (the show clamps at 8.6): the end is pure black
		vignette = 0.32, -- corners stay mid-purple at the hold
		smokeCentre = 0.5, -- the gather centre is not a hot wash
		smokeCentreFrom = 2.6, -- the centre fog bank starts after the gather: 1.3 / 1.9 keep the dark cloud
		smokeBottom = 7, -- a dark bank under the boss at the bottom edge (no hard edge on flat violet)
		smokeHigh = 0.4, -- Full tier thins the edge smoke towards Low's density: dark voids and a vignette, not a flat bright wash
		silPipColor = Color3.fromHex("#9B50FF"), -- the silhouette's pips read purple (#8B3CFF on screen), not indigo
		smokeKeep = 1.2, -- the director smoke keeps its violet: the hold ends mid-purple, not a black void
		ghostSeen = 0.55, -- a solid boss, not a washed ghost
		ghostHold = 0.55, -- the boss dims in the hold
		bossOpaque = 1, -- dim by tint only: nothing shows through the boss
		ghostGrey = 0.25, -- the hold boss lifts toward a violet mid tone (visible against the purple, not a black hole)
		opaqueMin = 1, -- the dim boss is opaque: ring and glow never show through
		bossFloor = 0.72, -- constant dim, opaque: never below ~60% of his colour through 8.4
		greyTint = Color3.new(0.72, 0.62, 1), -- violet-tinted dim boss: not grey-brown
		smokeWide = 1.45,
		ghostReveal = 0.3,
		ghostGrow = 1.1,
		ghostUp = 3.2,
		dieMul = 1.2,
		dieBase = 0.5, -- panels 4-6: the die is ~50% of the frame width, whole in frame (at the true FOV 35 the owner scale fills 62% and crops)
		silDrop = -0.07, -- panel 4: the silhouette sits lower: the boss's chin and collar show above it
		dieRaise = 0.03, -- die centre ~64% down the frame (panels 5-6), clear of the boss's chin / collar
		silNoWolf = true, -- the black silhouette is the clean cube (body, pips, trim, gems), no coiled creature
		flashMul = 0.2,
		haloMul = 0.5,
		tintMul = 0,
		ambMul = 0.15,
		lightMul = 0.6, -- the lit boss stays a readable dim violet-maroon (higher washes him lilac at the flash)
		silLightMul = 0.05, -- the silhouette phase does not light the boss lilac
		bodyDim = 0.05,
		handScale = 0.75,
		handReach = 0, -- the fists stay on the forearms: no gap
		bossVal = 0.6,
		bossSat = 0.9,
		holdRing = {
			-- suspense (3.6-5.3): two tilted orbit arrows round the silhouette (panel 4), one behind it on the left, one in front lower right
			{
				t = { 3.6, 5.55 }, -- still turning at the 5.25 flash
				size = 14,
				tilt = 70,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#B58CFF"),
				image = "FxTex_SwirlArrow",
				turn = -45,
				back = 4, -- hugs the silhouette
				onRay = true,
				alpha = 0.9,
			},
			{
				t = { 3.3, 5.55 }, -- still turning at the 5.25 flash
				size = 14,
				tilt = 70,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#9A66FF"),
				image = "FxTex_SwirlArrow",
				turn = -45,
				back = 4.5, -- hugs the silhouette: the second arc is exactly opposite the first (phase 180, same turn)
				onRay = true,
				phase = 180,
				alpha = 0.9,
			},
			-- hold: a violet radial glow just behind the die lights the centre (not the capped smoke window)
			{
				size = 44,
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#7B3FFF"),
				image = "FxTex_SoftGlow",
				alpha = 1,
				back = 14, -- behind the boss: the glow never shows through his belly
				t = { 5.6, 9.4 }, -- full strength through the 8.4 frame
			},
			{ -- thick bright additive swirl band round the boss and die, turning to the end of the hold (the old in-front band read as a smudge across the torso)
				size = 46,
				tilt = 62,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#B07CFF"),
				image = "FxTex_Spiral",
				turn = 40,
				alpha = 0.68, -- r38: ripples fainter again
				back = 13.5,
				t = { 5.6, 9.4 },
			},
			{ -- a second wider band turning the other way: layered swirl
				size = 56,
				tilt = 56,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#8A52FF"),
				image = "FxTex_Spiral",
				turn = -30,
				alpha = 0.51,
				back = 14,
				t = { 5.6, 9.4 },
			},
			{ -- violet halo right behind the die, alive to 8.4
				size = 37, -- r31: pushed behind the boss (back 16): no translucent dome over his belly; size keeps the same on-screen width
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#D0A0FF"),
				image = "FxTex_SoftGlow",
				alpha = 1,
				back = 16,
				onRay = true,
				t = { 5.6, 9.4 },
			},
			{ -- r30: a die-centred glow sprite for the whole hold (6.4-8.6), on the camera ray through the die
				size = 29, -- r31: behind the boss too (same on-screen width)
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#C89BFF"),
				image = "FxTex_SoftGlow",
				alpha = 0.9,
				back = 16,
				onRay = true,
				t = { 6.4, 8.6 },
			},
			{ -- takes over from the backlight emitter (gone by 7.8): the hold glow keeps its level to the end (8.4 as bright as 7.0)
				size = 46,
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#8A52FF"),
				image = "FxTex_SoftGlow",
				alpha = 0.8,
				back = 14.5,
				t = { 7.0, 9.4 },
			},
			{ -- a wide deep-violet fill: the centre never drops to black before the end fade (9.0)
				size = 70,
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#5A2A9E"),
				image = "FxTex_SoftGlow",
				alpha = 0.75,
				back = 15,
				t = { 5.6, 9.4 },
			},
			-- hold (5.6-8.6): a thin bright ribbon, two opposite arcs, no thick halo ring
			{ size = 26, tilt = 66, spin = 80, color = Color3.fromHex("#9B5CFF"), alpha = 0.35, back = 14 },
			{
				size = 30,
				back = 14,
				tilt = 62,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#E0C8FF"),
				image = "FxTex_RingThin",
				alpha = 0.4,
			},
			{
				size = 32,
				back = 14,
				tilt = 56,
				spin = -30,
				wobble = 0,
				color = Color3.fromHex("#C99BFF"),
				image = "FxTex_RingThin",
				phase = 90,
				alpha = 0.3,
			},
		},
		silRimWhite = 0, -- violet rim, not white
		silShell = 0, -- no engine stroke or shell: a layered soft violet halo is the rim
		silRim = 1, -- no Highlight stroke: the rim is the soft shell + halo glow
		silPipDim = 0.15, -- the silhouette's pips glow purple (#8B3CFF), not a dark indigo
		recolor = {
			Pips = Color3.fromHex("#7B3FFF"),
			Gem = Color3.fromHex("#7B3FFF"),
			EyeL = Color3.fromHex("#8A44FF"),
			EyeR = Color3.fromHex("#8A44FF"),
			Body = Color3.fromHex("#3E2F6E"),
		}, -- Neon brightens: authored #9B4DFF reads magenta, so aim bluer
	}),
	XM04 = table.freeze({
		ghostSeen = 0,
		ghostHold = 0,
		frameLift = 0.04,
		dieMul = 1.15,
		flashMul = 0.1,
		haloMul = 0.1,
		tintMul = 0, -- the Jester keeps his own orange / purple stripes
		dieBase = 0.62, -- FOV 35 design look: die ~45% of the frame width at 5.5 (0.5 measured 34%), the silhouette follows
		dieRaise = -0.08, -- the die sits lower: the wolf's ears stay inside the frame
		vignette = 0.32,
		bloomDip = 0.8, -- r35: the reveal (5.3-6.0) keeps the fur facets readable under the post bloom
		vignetteDip = 0.15, -- the vignette greyed the teal haze at the reveal (5.3-6.4)
		bossVal = 0.82, -- panel 3: saturated, not blown out
		bossSat = 1.1,
		smokeMul = 1.5,
		blowMul = 0.07, -- calmer white core behind the die: the dragon stays readable against it
		silBloom = 0.45, -- softer, glowing rim: the jagged silhouette edge blurs
		bossLook = table.freeze({
			drop = { "GoldBack", "CapeWingR_Lining" }, -- Lining z-fights CapeOut (doubled left-robe stripes, r32); -- r33: its gold showed through the ghost as a pale patch on the forearm (found by hiding parts one at a time)
			claws = 0,
			shade = "#8A78AA",
			color = { Glove = "#7A68AA", Mask = "#968BB4", Collar = "#7C68B0" },
		}), -- lavender-grey gloves / mask / ruff (Color multiplies the texture)
		bloomThreshold = 0.92,
		realBloom = 0.1, -- High keeps the pips / gems glowing like Low (the engine glow is off under the show's post effects)
		eyeBloom = 0.12, -- High had no bloom before the die (default 0): the neon eyes glow; 0.4 blew the whole boss white
		pipTone = "#FF4FB8", -- pale pink pips: the pattern shows instead of white blobs
		lightMul = 0.35, -- smaller, calmer pip glow on the die top
		handScale = 0.8, -- near hand toward the camera, not cropped
		handReach = 0.2,
		-- no recolor: a game script cannot tint the textured die (flat colour would drop the top-face bells / spade card), and the baked colours already match
		silPips = 0, -- the silhouette's pips stay black; one dragon eye glows (panel 4)
		silEyes = 1,
		silRimMul = 0, -- no offset duplicate rim shell: only the clean screen-space outline (the shell's mesh stepped at ear / chin)
		holdRing = { -- vortex swirl behind the silhouette (storyboard panel 4)
			{
				size = 30,
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#FF58B6"),
				image = "FxTex_Spiral",
				turn = -70,
				back = 3,
				phase = 20,
				alpha = 0.55,
				t = { 3.9, 5.5 },
			},
			{
				size = 24,
				tilt = 90,
				spin = 0,
				wobble = 0,
				color = Color3.fromHex("#19E6CC"),
				image = "FxTex_Spiral",
				turn = 70,
				back = 3.5,
				phase = 200,
				alpha = 0.45,
				t = { 3.9, 5.5 },
			},
		},
		auraMul = 0.45, -- r38: 6.2 read as flat hot magenta (was 1.4, 0.7)
		sideRimMul = 2.5,
		lowKeyMul = 0.65, -- Low 2.7 / 3.2: face, eyes and collar blew out
		openHand = true,
		armAim = { [1] = Vector3.new(0.1, -0.1, -1), [-1] = Vector3.new(-0.9, 0.7, -0.4) }, -- right hand at the camera, left raised open
	}),
	XM05 = table.freeze({
		ghostSeen = 0.4,
		ghostHold = 0.32, -- clearer green ghost behind the die, keeps its colour
		bossOpaque = 1, -- dim by tint only, never by Transparency
		lightMul = 0.42, -- the die's own light on the revealed die (pips / gems glow)
		realBloom = 0.3,
		silLightMul = 0.04, -- ... but the silhouette phase does not blow the boss chest out
		bossFloor = 0.32, -- Low's hold ghost keeps its green, not near-black
		ghostReveal = 0, -- fully gone at the reveal (5.3)
		ghostGrey = 0.25, -- the hold ghost is a muted green, not grey-olive
		ghostBrighten = 0.15, -- r37: the hold boss is 15% brighter
		greyTint = Color3.new(0.55, 0.95, 0.55),
		silRimMul = 1.1, -- even, clearly visible rim
		bossLook = { -- stage-clone-only look of the Goblin King (the EnemyModels template is never touched)
			drop = { "Medallion", "Belt_Strap", "Belly", "Skin_Torso", "Cape_Lining", "Cape_Ermine_Strip" }, -- r34: ermine front strips drew the two posts -- yellow discs, tan bar, and the belly ball (hidden behind the cape)
			color = {
				Cape_Outer = "#5A1E2E",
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
				Crown_Gems = "#6A2BD0", -- r35: deep violet
				Mouth_Tongue = "#A8505A",
			},
			claws = 0, -- floating finger bars read as combs: none
			clawColor = "#C9A24A", -- bronze talons, not bone
			scale = {
				Skin_Torso = 0.2,
				Belly = 0.6,
				Cape_Outer = 1.3,
				Arm_L_Fore = 1.5,
				Arm_R_Fore = 1.5,
				Arm_L_Hand = 1.1,
				Arm_R_Fist = 1.1,
			}, -- smaller belly, bigger cape mass
		},
		ghostUp = 13, -- the boss sits 2.5 lower (bossUp): the same height in the silhouette phase
		capeStretch = {
			k = 3.2,
			narrow = 0.55,
			haze = 0.6,
			hazeT = { 1.6, 2.6 },
			hideT = { 3.6, 5.4 }, -- r38: cape hidden only from the lunge to the reveal (bars at 4.4 / 5.25); 2.0-3.6 keeps the hazed cape so the torso is not empty
			fade = 0.75,
			pats = { "Cape_Outer", "Cape_Lining" },
		}, -- r33: long (hem below the frame) but a narrow column, not a tombstone; bottomFade dissolves the lower frame
		bottomFade = { color = Color3.fromHex("#05140A"), from = 0.62, t = { 3.5, 5.3 } }, -- r33: the lower frame sinks into the dark while the silhouette phase shows the cape
		gemKeep = true, -- r33: crown gems stay violet (no grey / green paint in the hold)
		ghostSide = -11.1, -- left fist ~40 px off x=0 at 7.5; the curl-to-ear gap ~40 px (a more centred die would put its ear under the curl)
		dieSide = 3.7, -- hold: the die steps right with him, the crown curl well clear of the dragon ear -- hold: ~125 px right of r29, the left fist clear of the frame edge; -- hold: the boss left, the die low-right, face and crown clear
		ghostLow = 4.3,
		bossSat = 0.8,
		bossBright = 0.7,
		bossGrey = 0.2,
		cutLift = 0.1, -- the black lifts over 0.2 s, not 0.55: the gather swirl is visible at clock 0.7
		bossGold = Color3.fromHex("#B8720E"), -- the crown is gold in the storyboard: the grade must not pale it to mint
		-- hemFade disabled (r28: drew a hard-edged rectangle at 4.4 and never covered the real cut) = { color = Color3.fromHex("#3F7A0C") }, -- fog gradient over the cut hem (2.7 / 3.2 slab, 4.4 / 5.25 line, hold cape edge)
		ghostGrow = 1.0, -- a smaller boss behind the die: framed with room above the crown -- lower boss: the crown stays inside the frame at 4.4 / 5.25
		keyMul = 0.5,
		rimMul = 3, -- boss rim / backlight (green, not gold)
		eyeDim = 0.54, -- the boss eyes were blown yellow at 2.7
		capeDim = 0.5, -- the cape hem reads as a soft shape, not a bright slab
		endDim = 0.6,
		auraMul = 0.45,
		dieRiseSpan = { 5.3, 5.65 }, -- low under the boss face to the reveal, then up to the hold height
		-- r33: rimHide / silHide { "WolfHi" } removed: the black silhouette and its rim keep the horns / mane (both are flat black Neon, no colour to z-fight); if they fragment, restore both
		-- r32 (silBare removed): the silhouette keeps the dragon ears; if its mesh edge fragments again, restore silBare = true and rimHide = { "Wolf" }
		silTrim = Color3.fromHex("#060806"), -- uniform black silhouette: the thin gold rim is the only edge
		silPipDim = 0.92, -- pips almost black: no face
		recolor = { Wolf = Color3.fromHex("#E0A820"), WolfHi = Color3.fromHex("#F5CB4A") }, -- gold dragon, not orange-brown
		silHide = { "Tail" }, -- r38: the detached tail crescent under the silhouette
		ghostHoldScale = 0.9, -- r38: the hold boss 10% smaller from 6.4
		silWolfScale = 1.1, -- r34: bolder horns / mane on the silhouette and rim
		silNoWolf = true, -- XM05 die parts Wolf / WolfHi / Eye / Nose are dropped; Body, Pips, Trim, Gem, GemFrame stay
		silDrop = 0.17, -- lower, under the boss face
		dieBase = 1.2, -- measured at FOV 35: 0.5 = 17% of the frame width, 1.25 = 49% and 93% of its height; 0.9 ~35% x ~67%; S.dieScale untouched
		dieMul = 1.0, -- die ~45-50% of the frame width, as the storyboard panels 4-6
		handScale = 0.85, -- fists ~65% of the old size, still on their forearms
		handReach = 0, -- no extra push: the fists were floating off the arms
		blowMul = 0.3, -- reveal core stays a gold-green glow, not a white blowout
		coreTint = 0.55,
		rimOutline = 0.25, -- r36: faint outline (the green fringe on the translucent cape); thin outline on the cape hem, not a bright orange line
		flashMul = 0.45,
		dieRaise = -0.06, -- r34: ~0.9 stud lower at the hold -- the die sits lower at the reveal / hold: the boss mouth stays clear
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
	ghostHoldScale = 1, -- extra boss scale over the hold (6.3 - 6.6); 1 = off
	ghostGrow = 1, -- boss scale multiplier from the silhouette on (the camera pulls back to frame the die; 1 = unchanged)
	ghostUp = 0, -- studs the boss rises with that growth (his head stays above the die)
	ghostSide = 0, -- studs the boss steps sideways (world x) over the reveal rise, for the hold
	ghostLow = 0, -- studs the boss drops again over the reveal rise, for the hold
	dieSide = 0, -- studs the die steps sideways (world x) over the reveal rise, for the hold
	bossGrey = 0, -- 0..1: share of the boss colour desaturated at the dimming step (Tune bossSat is the build-time grade)
	bossBright = 1, -- boss colour value multiplier at the dimming step
	frameLift = 0.08, -- share of the frame height the whole group is raised from the silhouette on (die sat low)
	lowKeyMul = 1, -- extra key / light multiplier on the Low tier (no post bloom to absorb it)
	keyMul = 1, -- multiplier on the key light and the boss rim lights (exposure of the boss model)
	rimMul = 1,
	ghostGrey = 0, -- hold-ghost desaturation toward green-grey (0 = off)
	ghostBrighten = 0, -- extra value multiplier on the boss over the hold (5.3 - 6.3)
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
	silShell = 1, -- 0: no rim shell copy behind the silhouette (the halo emitters are the only rim)
	silRimWhite = 0.25, -- how white the rim shell is (0 = the pure palette glow)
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
	smokeCentre = 0,
	smokeCentreFrom = 0, -- clock before which the centre bank emits nothing
	smokeBottom = 1, -- rate multiplier of the director smoke along the bottom edge
	smokeHigh = 1, -- Full-tier multiplier on the director smoke rate (Low is x0.5) -- > 0: one extra smoke bank across the frame centre
	vignette = 0.55,
	bossFloor = 0.45, -- the dimmed boss never goes below this share of its own colour (no near-black mud in the hold)
	blowMul = 0.55, -- reveal white halo strength (blowout on the die's top / left)
	coreTint = 0, -- share of the palette glow mixed into the reveal core / halo (0 = white)
	rimOutline = 0.85, -- boss rim outline opacity at full level
	endDim = 0, -- share of the lights that fades out over 7.0-8.4 (a slow dim before the cut to black)
	sideRimMul = 0, -- teal / pink side lights on the boss before the die shows (0 = off)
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
