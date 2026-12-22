--!strict
-- Frozen data for the roll cutscene, a 1:1 mirror of _roll_job/design.json (director spec design.md). Times are tau
-- seconds from the Roll press, distances studs in frame L (station-local: origin the die rest centre, +Y up, +Z toward
-- the stairs), angles degrees unless named rad. Pure: no Instances, read by RollCutsceneLogic, RollFxData and the specs.

local function freeze(t: any): any
	for _, v in t do
		if type(v) == "table" and not table.isfrozen(v) then
			freeze(v)
		end
	end
	return table.freeze(t)
end

local Data = {}

Data.ORDER = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" } -- lowest to highest
Data.LIFT = 1.5 -- the die centre rises to D = (0, LIFT, 0) over shot 1
Data.DIE_HALF = 5
Data.DIE_BEVEL = 0.95
Data.DIE_CIRCUM = 7.96
Data.PLATFORM_Y = -19.4 -- the glowing cup of the flower under the die (y 27.4 in the lobby), in L
Data.HOLD_AT = 0.30 -- tau holds here until the rarity is known (only shared beats before it)
Data.REDUCED_HOLD_AT = 0.27 -- reduced motion: holds before the single colour tween
Data.PREKNOWN_SHOT = 0.6 -- pre-known camera alpha = tau / 0.6 into the player -> W move
Data.BLEND_IN = 0.25 -- crossfade from the live camera onto the rarity timeline when known
Data.WATCHDOG = 14 -- seconds after the press with no Known
Data.WATCHDOG_PAD = 2 -- after Known: deadline = tK + total - tauK + pad
Data.SPEED_EASE = 0.25 -- orbit mult and tumble omega ease to a new stage over this

-- One row per stage. Stage 6 (Secret crimson) is only reached by Rarities.Secret.crimson, never by a colour event.
Data.Stages = {
	{
		name = "Common",
		surface = "#DDE1F0",
		fx = "#F2F4FF",
		pips = "#1E2350",
		speed = 1.00,
		tumbleRad = 1.60,
		brightness = 0.6,
		tintMix = 0.10,
	},
	{
		name = "Rare",
		surface = "#2E74FA",
		fx = "#5096FF",
		pips = "#F4F5FA",
		speed = 1.25,
		tumbleRad = 2.00,
		brightness = 0.7,
		tintMix = 0.14,
	},
	{
		name = "Epic",
		surface = "#9E4CFA",
		fx = "#AA64F0",
		pips = "#F4F5FA",
		speed = 1.50,
		tumbleRad = 2.40,
		brightness = 0.8,
		tintMix = 0.18,
	},
	{
		name = "Legendary",
		surface = "#FAD84E",
		fx = "#F9C735",
		pips = "#1E2350",
		speed = 1.80,
		tumbleRad = 2.88,
		brightness = 0.9,
		tintMix = 0.22,
	},
	{
		name = "Mythic",
		surface = "#FB4FE6",
		fx = "#F78EEC",
		pips = "#1E2350",
		speed = 2.20,
		tumbleRad = 3.52,
		brightness = 1.0,
		tintMix = 0.26,
	},
	{ name = "Secret", surface = "#0D0306", fx = "#FF2A35", pips = "#FF2A35" },
}
Data.IDLE_LIGHT = "#B45CFF" -- the station's violet, before the first colour
Data.PIP_DARK = "#1E2350"
Data.PIP_LIGHT = "#F4F5FA"

Data.Sweep = { seconds = 0.6, shellScale = 1.015, lighten = 0.35 }

Data.Camera = {
	phi = 10,
	fovScene = 55,
	fovPush = 34, -- face half-width at d 10.5 and aspect 2.78 = 4.25 < flat face 4.46 (4.05 x MESH_SCALE)
	pushEnd = 10.5, -- die corners reach 7.96 x MESH_SCALE = 8.76; 1.7 studs of clearance
	faceLockU = 0.7,
	orbitYaw = 18,
	drift = 0.9, -- studs of one-way sideways camera creep during the climb
	poses = {
		W = { d = 52.0, aimY = -4.0 },
		E = { d = 47.0, aimY = -2.0 },
		M = { d = 44.0, aimY = 0.0 },
		M39 = { d = 43.6, aimY = 0.0 },
		M38 = { d = 43.2, aimY = 0.0 },
		MS = { d = 46.0, aimY = 1.5 },
		P = { d = 10.5, aimY = 0.0 },
	},
}

-- The ribbons of light around the die (RollOrbit), best first: a tier or stage shows the first n. Studs at station scale 1.
-- r: orbit radius; tilt / climb: tilt of the orbit plane from level (degrees), idle and at the end of the climb; yaw: heading of
-- that tilt; phase: so that phase - yaw spreads them evenly round the die;
-- rate: rad/s at orbit multiplier 1, one for all, or they drift into a bunch; width: studs of the bright core.
Data.Comets = {
	{ r = 15.0, tilt = 5, climb = 14, yaw = 20, phase = 20, rate = 0.95, width = 0.62 },
	{ r = 16.4, tilt = 9, climb = 62, yaw = 130, phase = 310, rate = 0.95, width = 0.5 },
	{ r = 13.6, tilt = 7, climb = 56, yaw = 250, phase = 340, rate = 0.95, width = 0.46 },
	{ r = 15.8, tilt = 3, climb = 78, yaw = 310, phase = 220, rate = 0.95, width = 0.42 },
	{ r = 12.8, tilt = 12, climb = 40, yaw = 70, phase = 115, rate = 0.95, width = 0.4 },
	{ r = 17.0, tilt = 6, climb = 88, yaw = 190, phase = 55, rate = 0.95, width = 0.4 },
}
Data.CometCount = { High = { 4, 4, 5, 5, 6, 6 }, Low = { 2, 2, 3, 3, 3, 3 }, Reduced = { 2, 2, 2, 2, 2, 2 } } -- per stage
Data.CometArc = { idle = 200, climb = 320, maxLife = 4 } -- degrees of its circle a ribbon covers
-- The climax: the comets spiral into the die (gather, before the radial burst) and are thrown out of it (fling, after).
Data.CometClimax = { gather = 0.35, core = 0.2, fling = 0.5, out = 2.6, secretStep = 0.12 }
Data.MESH_SCALE = 1.1 -- the station's die mesh is imported at 1.1x: its studs = design units x this
-- Camera depth axis in L (the wide shots look along -DepthAxis): a comet crossing 0 upward swings in front (whoosh).
Data.DepthAxis = { 0, 0.1736, 0.9848 }
Data.BuildBoost = 1.25 -- a build beat thickens the wisps of light by this
-- Tumble: one fixed axis (turn 0), omega = baseRad x the orbit multiplier, so it can only rise and never reverse.
Data.Tumble = { axis = { 0.35, 1, 0.2 }, turn = 0, baseRad = 3.2, reducedRad = 0.8 }
-- Spin ramp: orbit clock multiplier and tumble rise continuously (exponential in tau) from m0 to peak[rarity] at rampEnd
-- (= the start of the push), never stepping or dropping. Secret reaches the Mythic peak at 2.6, then keeps rising by
-- secretTail until the cut.
Data.Ramp = {
	m0 = 1.0,
	peak = { Common = 4.5, Rare = 6, Epic = 8, Legendary = 10, Mythic = 13, Secret = 13 },
	rampEnd = { Common = 1.5, Rare = 2.2, Epic = 3.2, Legendary = 4.5, Mythic = 5.5, Secret = 2.6 },
	secretTail = 1.15, -- 13 x 1.15 x tumble 3.2 = 47.8 rad/s (0.8 rad/frame at 60 fps), under the 48 rad/s cap
	maxOmega = 48,
}
Data.ReducedMult = 0.5

-- camera: { from, to, fromPose, toPose, kind? } (kind "push" | "orbit"); speed / colour: { tau, stage };
-- fx: { tau, kind, stage? }; cues: { tau, name, pitch, volume }; ret: { outStart, black, inStart, end }.
Data.Rarities = {
	Common = {
		total = 2.2,
		camera = {
			{ 0.0, 0.3, "player", "W" },
			{ 0.3, 1.1, "W", "E" },
			{ 1.1, 1.5, "E", "M" },
			{ 1.5, 1.9, "M", "P", "push" },
		},
		colour = { { 0.7, 1 } },
		fx = {
			{ 0.0, "stage", 1 },
			{ 0.7, "pulse", 1 },
			{ 0.9, "implode", 1 },
			{ 1.25, "radial", 1 },
			{ 1.5, "trailsOut" },
		},
		cues = {
			{ 0.0, "Windup", 1.0, 0.8 },
			{ 1.25, "Chime", 1.0, 0.7 },
			{ 1.5, "Push", 1.0, 0.6 },
			{ 2.05, "Confirm", 1.0, 0.7 },
		},
		ret = { 1.9, 2.0, 2.05, 2.2 },
	},
	Rare = {
		total = 3.1,
		camera = {
			{ 0.0, 0.4, "player", "W" },
			{ 0.4, 1.1, "W", "E" },
			{ 1.1, 2.2, "E", "E" },
			{ 2.2, 2.7, "E", "P", "push" },
		},
		colour = { { 1.4, 2 } },
		fx = {
			{ 0.0, "stage", 1 },
			{ 1.4, "stage", 2 },
			{ 1.6, "implode", 2 },
			{ 1.95, "radial", 2 },
			{ 2.2, "trailsOut" },
		},
		cues = {
			{ 0.0, "Windup", 1.0, 0.8 },
			{ 1.4, "Accent", 1.122, 0.7 },
			{ 1.95, "Chime", 1.122, 0.9 },
			{ 2.2, "Push", 1.0, 0.7 },
			{ 2.9, "Confirm", 1.0, 0.75 },
		},
		ret = { 2.7, 2.83, 2.9, 3.1 },
	},
	Epic = {
		total = 4.2,
		camera = {
			{ 0.0, 0.5, "player", "W" },
			{ 0.5, 1.2, "W", "E" },
			{ 1.2, 1.7, "E", "M" },
			{ 1.7, 2.8, "M", "M39" },
			{ 2.8, 3.2, "M39", "M39" },
			{ 3.2, 3.8, "M39", "P", "push" },
		},
		colour = { { 0.9, 2 }, { 2.4, 3 } },
		fx = {
			{ 0.0, "stage", 1 },
			{ 0.9, "stage", 2 },
			{ 1.65, "build", 2 },
			{ 2.4, "stage", 3 },
			{ 2.6, "implode", 3 },
			{ 2.95, "radial", 3 },
			{ 3.2, "trailsOut" },
		},
		cues = {
			{ 0.0, "Windup", 1.0, 0.8 },
			{ 0.9, "Accent", 1.122, 0.7 },
			{ 2.4, "Accent", 1.26, 0.85 },
			{ 2.95, "Chime", 1.26, 0.9 },
			{ 2.95, "Chime", 1.887, 0.45 },
			{ 3.2, "Push", 1.0, 0.8 },
			{ 4.0, "Confirm", 1.0, 0.8 },
		},
		ret = { 3.8, 3.93, 4.0, 4.2 },
	},
	Legendary = {
		total = 5.8,
		camera = {
			{ 0.0, 0.5, "player", "W" },
			{ 0.5, 1.1, "W", "E" },
			{ 1.1, 1.8, "E", "M" },
			{ 1.8, 2.6, "M", "M38" },
			{ 2.6, 3.7, "M38", "E" },
			{ 3.7, 4.5, "E", "M" },
			{ 4.5, 5.3, "M", "P", "push" },
		},
		colour = { { 0.9, 2 }, { 2.3, 3 }, { 3.7, 4 } },
		fx = {
			{ 0.0, "stage", 1 },
			{ 0.9, "stage", 2 },
			{ 1.6, "build", 2 },
			{ 2.3, "stage", 3 },
			{ 3.0, "build", 3 },
			{ 3.7, "stage", 4 },
			{ 3.9, "implode", 4 },
			{ 4.25, "radial", 4 },
			{ 4.5, "trailsOut" },
		},
		cues = {
			{ 0.0, "Windup", 1.0, 0.8 },
			{ 0.9, "Accent", 1.122, 0.7 },
			{ 2.3, "Accent", 1.26, 0.8 },
			{ 3.7, "Accent", 1.335, 0.85 },
			{ 4.25, "Chime", 1.335, 1.0 },
			{ 4.25, "Chime", 2.0, 0.5 },
			{ 4.5, "Push", 1.0, 0.9 },
			{ 5.55, "Confirm", 1.0, 0.85 },
			{ 5.55, "Chime", 2.0, 0.35 },
		},
		ret = { 5.3, 5.47, 5.55, 5.8 },
	},
	Mythic = {
		total = 7.2,
		camera = {
			{ 0.0, 0.5, "player", "W" },
			{ 0.5, 1.1, "W", "W" },
			{ 1.1, 1.8, "W", "E" },
			{ 1.8, 2.6, "E", "M" },
			{ 2.6, 3.3, "M", "M38" },
			{ 3.3, 4.4, "M38", "M" },
			{ 4.4, 5.5, "M", "M", "orbit" },
			{ 5.5, 6.5, "M", "P", "push" },
		},
		colour = { { 0.8, 2 }, { 2.1, 3 }, { 3.4, 4 }, { 4.7, 5 } },
		fx = {
			{ 0.0, "stage", 1 },
			{ 0.8, "stage", 2 },
			{ 1.45, "build", 2 },
			{ 2.1, "stage", 3 },
			{ 2.75, "build", 3 },
			{ 3.4, "stage", 4 },
			{ 4.05, "build", 4 },
			{ 4.7, "stage", 5 },
			{ 4.9, "implode", 5 },
			{ 5.25, "radial", 5 },
			{ 5.5, "trailsOut" },
		},
		cues = {
			{ 0.0, "Windup", 1.0, 0.8 },
			{ 0.8, "Accent", 1.122, 0.7 },
			{ 2.1, "Accent", 1.26, 0.8 },
			{ 3.4, "Accent", 1.335, 0.85 },
			{ 4.7, "Accent", 0.75, 0.9 },
			{ 5.25, "Accent", 1.498, 0.9 },
			{ 5.25, "Chime", 1.498, 1.0 },
			{ 5.25, "Chime", 2.245, 0.5 },
			{ 5.5, "Push", 1.0, 1.0 },
			{ 6.85, "Confirm", 1.0, 0.9 },
			{ 6.85, "Chime", 1.498, 0.3 },
		},
		ret = { 6.5, 6.73, 6.85, 7.2 },
	},
	Secret = {
		total = 12.0,
		camera = {
			{ 0.0, 0.6, "player", "W" },
			{ 0.6, 2.6, "W", "M" },
			{ 2.6, 6.3, "M", "M" },
			{ 6.3, 7.0, "M", "P", "push" },
		},
		colour = { { 0.6, 2 }, { 1.8, 3 }, { 3.0, 4 }, { 4.2, 5 } },
		crimson = 5.0, -- the first heartbeat: the die goes from Mythic pink to black with burning pips (Sweep.seconds)
		fx = {
			{ 0.0, "stage", 1 },
			{ 0.6, "stage", 2 },
			{ 1.8, "stage", 3 },
			{ 3.0, "stage", 4 },
			{ 4.2, "stage", 5 },
			{ 4.25, "implode", 5 },
			{ 4.6, "radial", 5 },
			{ 5.0, "dark", 6 },
			{ 5.0, "beat", 6 },
			{ 5.6, "beat", 6 },
			{ 6.2, "beat", 6 },
			{ 6.3, "trailsOut", 6 },
			{ 7.0, "cut" },
			{ 8.0, "still", 6 },
			{ 9.3, "shatter", 6 },
			{ 10.1, "crown", 6 },
		},
		cues = {
			{ 0.0, "Windup", 1.0, 0.8 },
			{ 0.6, "Accent", 1.122, 0.7 },
			{ 1.8, "Accent", 1.26, 0.8 },
			{ 3.0, "Accent", 1.335, 0.85 },
			{ 4.2, "Accent", 0.75, 0.9 },
			{ 4.6, "Chime", 1.498, 1.0 },
			{ 4.6, "Chime", 2.245, 0.5 },
			{ 5.0, "QMark", 1.0, 0.85 },
			{ 5.6, "QMark", 1.189, 0.85 },
			{ 6.2, "QMark", 1.414, 0.85 },
			{ 7.0, "StopAll", 0.008, 0 },
			{ 7.6, "DarkPulse", 1.0, 0.4 },
			{ 8.0, "RiseTone", 1.0, 0.6 },
			{ 9.3, "Impact", 1.0, 0.7 },
			{ 10.1, "SecretChime", 1.0, 0.9 },
			{ 11.5, "Confirm", 1.0, 0.6 },
		},
		beats = { 5.0, 5.6, 6.2 }, -- heartbeats: the lobby goes darker and the ribbons closer with each
		cut = 7.0,
		ret = { 11.0, 11.33, 11.5, 12.0 },
	},
}

-- Reduced motion: one short version for every rarity (Secret its own). colourAt: the single tween to the final surface.
Data.Reduced = {
	total = 1.35,
	fadeOut = { 0.0, 0.12 },
	cutToM = 0.12,
	fadeIn = { 0.12, 0.27 },
	colour = { 0.27, 0.57 },
	radial = 0.87,
	ret = { 1.05, 1.2, 1.2, 1.35 },
	cues = { { 0.87, "Chime", 1.0, 0.6 }, { 1.2, "Confirm", 1.0, 0.7 } },
	Secret = {
		total = 2.9,
		dark = { 0.95, 1.1, 1.25, 1.4 },
		ret = { 2.4, 2.6, 2.6, 2.9 },
		cues = {
			{ 0.87, "QMark", 1.0, 0.6 },
			{ 1.1, "StopAll", 0.008, 0 },
			{ 1.4, "Chime", 1.0, 0.7 },
			{ 2.6, "Confirm", 1.0, 0.6 },
		},
	},
}

-- Station missing (or not in range): a short fade with the reward under it, no world shots.
Data.Fade = { total = 0.4, ret = { 0, 0.15, 0.15, 0.4 } }

Data.Whoosh = { minGap = 0.35, volume = 0.45, window = 0.3 }

-- The Secret roll (scene in SecretVoid). The climb ends like a Mythic; then three heartbeats put the lobby's lights out, the die
-- turns black and the camera falls into it: that is the blackout. A cut of light splits the dark and it parts on a black sea
-- under an eclipse, where the black die breaks open and the real one is inside, lit in its own colour.
-- Studs at station scale 1 round the die's centre in the void.
Data.SecretVoid = {
	dark = { 6.92, 7.0, 8.0, 8.001 }, -- the blackout: out, black, gone (the halves of the cut cover the last moment)
	slash = { 7.55, 7.75 }, -- the line of light crosses the screen
	open = { 8.0, 8.55 }, -- and the two halves part
	tilt = -9, -- degrees of the cut
	shatter = 9.3,
	crown = 10.1, -- the die's own effects wake, a pillar of light stands on it
	dim = { 0.5, 0.22, 0.04 }, -- lobby light left after each heartbeat
	veil = { 0.55, 0.25, 0 }, -- transparency of the black sheet behind the station after each
	veilBack = 62, -- how far behind the die it stands
	kick = 5, -- degrees the camera zooms in on a heartbeat
	up = 190, -- world studs above the station: over the roofs, but near, as the engine draws a far place seconds late
	water = -13,
	sky = 100, -- distance of the eclipse behind the die
	eclipse = 43, -- its radius
	-- { tau, distance, yaw, height, aim height, fov }, eased from one to the next
	camera = {
		{ 8.0, 46, -16, -11, 1, 68 },
		{ 9.3, 29, -3, -10.5, 1.5, 60 },
		{ 9.55, 35, -1, -10.5, 1.5, 66 },
		{ 11.4, 25, 14, -9, 1.5, 58 },
	},
	still = 10.6, -- reduced motion shows this one moment
	shards = 26,
	shake = 1.1, -- studs, at the break
}

Data.Skip = {
	after = 0.5,
	out = 0.15,
	up = 0.25,
	priority = 3000,
	action = "RollCutSkip",
}

-- range: the cutscene flies its own camera to the station, so distance only matters for streaming; 160 made real rolls fall back
-- to the plain fade whenever a phone stood further away (the admin preview was tested next to the station).
Data.Availability = { range = 1000, phase = "Lobby", path = { "Lobby_v3", "Pois", "RollingStation" } }

return freeze(Data)
