--!strict
-- Effect data for XM02 Eclipse (Mythic) and XS02 Doomsday (Secret) (ND\reports\V5.md). Registered by ONE require line in
-- NewDiceStyles.luau: require(script.Parent.NewDice.StylesMythicSecret).register(NewDiceStyles). Pure data and pure timing
-- maths (tested headless in tests/luau/mythicsecretfx.spec.luau); the Instances live in MythicSecretFx.luau.
--   in flight / on hit : RarityStyles profile (core + heart + Trails + impact layers) + `emitters` (EmitterLayers)
--   ability timelines  : StylesMythicSecret.Eclipse / .Doomsday timings + the pure curves below, driven by the server's
--                        marker records (Id = 0: Ec0/EcOn/EcOff, Dm/Ds) and the Ecl flag on boosted shots
--   merge              : StylesMythicSecret.Merge[id] = EmitterLayers spec, played by MythicSecretFx on a pip increase
-- Client-only garnish: damage, chunks and rewards are server-stamped; nothing here is read back by gameplay.
-- Moderation: the Eclipse corona is smooth rings only (no spokes, no star meshes); the Doomsday sigil is ONE asymmetric
-- inward spiral (~430 degrees, tapering) inside one ring (never 3-fold or 4-fold, a cross, pentagram, hook or rune).
local FxCore = require(script.Parent.Parent.FxCore)

local Ease = FxCore.Easing

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

-- Same shape as RarityStyles.curve (that local is not exported before this module loads).
local function curve(...)
	local keys = {}
	for _, key in { ... } do
		table.insert(keys, { t = key[1], v = key[2], ease = if key[3] then Ease[key[3]] else nil })
	end
	return keys
end

local StylesMythicSecret = {}

-- Palettes (brief; XS02 uses the brief palette over the sheet's cyan, rulings XS02) -------------------------------------------
local ECL_DARK, ECL_GOLD, ECL_ORANGE = hex("0B0B1E"), hex("F5C542"), hex("FF9F1C")
local ECL_WHITE, ECL_RED = hex("FFF3C4"), hex("FF2D2D")
-- XS02 keeps the die's own scheme (navy / cyan / silver, see Profiles/XS02.luau); the names are historical.
local DOOM_BODY, DOOM_RED, DOOM_GOLD, DOOM_BONE = hex("101628"), hex("32D9E6"), hex("6A86BC"), hex("C8DBE6")

StylesMythicSecret.Colors = table.freeze({
	eclDark = ECL_DARK,
	eclGold = ECL_GOLD,
	eclOrange = ECL_ORANGE,
	eclRed = ECL_RED,
	doomBody = DOOM_BODY,
	doomRed = DOOM_RED,
	doomGold = DOOM_GOLD,
	doomBone = DOOM_BONE,
})

-- XM02 Eclipse: dark disc with a gold rim ----------------------------------------------------------------------------------
-- core = dark Neon orb; heart = a thin gold Fx_Ring around it (heart.mesh, RarityEffects addFlightExtras); High tier only.
local XM02 = {
	core = {
		mesh = "Fx_Orb",
		aim = "orb",
		size = 0.9,
		color = ECL_DARK,
		heart = { mesh = "Fx_Ring", color = ECL_GOLD, scale = Vector3.new(1.4, 0.12, 1.4) },
	},
	trails = {
		{ c0 = ECL_GOLD, c1 = ECL_ORANGE, width = 0.6, length = 2.6, life = 0.22, light = 1, transparency = 0.15 },
	},
	impact = { -- 2 parts: soft gold flash (kept on Low) + one orange ground ring; no star meshes (no rays)
		{
			role = "flash",
			mesh = "Fx_Orb",
			orient = "camera",
			full = 2.2,
			scale = curve({ 0, 0.5 }, { 0.05, 1, "quadOut" }, { 0.2, 0 }),
			opacity = curve({ 0, 1 }, { 0.2, 0 }),
			colors = { ECL_WHITE, ECL_GOLD },
			dur = 0.2,
		},
		{
			role = "ring",
			mesh = "Fx_Ring",
			orient = "ground",
			full = 3.4,
			scale = curve({ 0, 0.3 }, { 0.12, 1, "quadOut" }, { 0.3, 1.1 }),
			opacity = curve({ 0, 0.9 }, { 0.3, 0 }),
			colors = { ECL_ORANGE },
			dur = 0.3,
		},
	},
	emitters = { -- <= 9 live: random gold sparks (dropped on Low / reduced) + one soft glow
		{
			texture = "sparkles",
			burst = 8,
			lifetime = { 0.25, 0.4 },
			speed = { 6, 10 },
			spread = 360,
			drag = 3,
			size = { { 0, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = { { 0, ECL_WHITE }, { 1, ECL_GOLD } },
			spark = true,
			low = "skip",
		},
		{
			texture = "glow",
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1 }, { 1, 4.5 } },
			transparency = { { 0, 0.35 }, { 1, 1 } },
			color = ECL_ORANGE,
			flash = true,
		},
	},
}

-- XS02 Doomsday: dark meteor (faceted rock with a red-hot core peeking out) -----------------------------------------------
local XS02 = {
	core = {
		mesh = "Fx_Diamond",
		aim = "y",
		size = Vector3.new(0.9, 1.0, 0.8),
		color = DOOM_BODY,
		spin = 6,
		heart = { mesh = "Fx_Orb", color = DOOM_RED, scale = 0.7 },
	},
	trails = {
		{ c0 = DOOM_RED, c1 = DOOM_BODY, width = 0.8, length = 3.0, life = 0.25, light = 0.9, transparency = 0.1 },
		{ c0 = DOOM_GOLD, c1 = DOOM_RED, width = 0.25, length = 2.0, life = 0.18, light = 1, transparency = 0.2 },
	},
	impact = { -- 2 parts: 6-point starburst flash (kept on Low) + shock ring
		{
			role = "flash",
			mesh = "Fx_Star6",
			orient = "camera",
			full = 2.6,
			scale = curve({ 0, 0.4 }, { 0.05, 1, "quadOut" }, { 0.15, 0 }),
			colors = { DOOM_BONE, DOOM_RED },
			dur = 0.15,
		},
		{
			role = "ring",
			mesh = "Fx_Ring",
			orient = "ground",
			full = 3.6,
			scale = curve({ 0, 0.2 }, { 0.12, 1, "quadOut" }, { 0.3, 1.15 }),
			opacity = curve({ 0, 1 }, { 0.3, 0 }),
			colors = { DOOM_RED, DOOM_BODY },
			dur = 0.3,
		},
	},
	emitters = { -- <= 15 live: embers (dropped on Low / reduced) + dark dust (alpha, dropped on Low)
		{
			texture = "fireSparks",
			burst = 12,
			lifetime = { 0.3, 0.5 },
			speed = { 8, 14 },
			spread = 360,
			drag = 3,
			accel = Vector3.new(0, -20, 0),
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = { { 0, DOOM_GOLD }, { 1, DOOM_RED } },
			spark = true,
			low = "skip",
		},
		{
			texture = "darkSmoke",
			burst = 3,
			lifetime = 0.6,
			speed = { 1, 3 },
			spread = 360,
			drag = 2,
			lightEmission = 0,
			size = { { 0, 1 }, { 1, 2.5 } },
			transparency = { { 0, 0.45 }, { 1, 1 } },
			color = DOOM_BODY,
			low = "skip",
		},
	},
}

-- Ability emitter cues (EmitterLayers specs; MythicSecretFx plays them at world points) -----------------------------------
StylesMythicSecret.Cues = {
	-- one corona pulse at the die's base: random sparks thrown outward, <= 12 live, one pulse alive at a time
	eclipsePulse = {
		{
			texture = "sparkles",
			burst = 12,
			lifetime = { 0.6, 0.9 },
			speed = { 7, 12 },
			spread = 80,
			drag = 2.5,
			accel = Vector3.new(0, 2, 0),
			size = { { 0, 0.7 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			color = { { 0, ECL_WHITE }, { 1, ECL_ORANGE } },
			spark = true,
			low = "skip",
		},
	},
	-- the strike at the sigil centre: embers + one hot glow, <= 31 live (shock ring itself is a mesh)
	doomStrike = {
		{
			texture = "fireSparks",
			burst = 30,
			lifetime = { 0.4, 0.7 },
			speed = { 18, 30 },
			spread = 85,
			drag = 3,
			size = { { 0, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = { { 0, DOOM_GOLD }, { 1, DOOM_RED } },
			spark = true,
		},
		{
			texture = "glow",
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 3 }, { 1, 14 } },
			transparency = { { 0, 0.4 }, { 1, 1 } },
			color = DOOM_RED,
			flash = true,
		},
	},
}

-- Merge cues ("eclipse flash" / "sigil flash"), played at the merged die's top on a pip increase --------------------------
StylesMythicSecret.Merge = {
	XM02 = { -- soft gold bloom + a smooth ring opening on the ground + random sparks (<= 19 live)
		{
			texture = "glow",
			burst = 1,
			lifetime = 0.5,
			size = { { 0, 2 }, { 1, 8 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			color = ECL_GOLD,
			flash = true,
		},
		{
			texture = "shockwave",
			burst = 1,
			lifetime = 0.5,
			speed = 0.5,
			spread = 0,
			orientation = "VelocityPerpendicular",
			size = { { 0, 0.5 }, { 1, 7 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			color = ECL_ORANGE,
			flash = true,
		},
		{
			texture = "sparkles",
			burst = 16,
			lifetime = 0.5,
			speed = 6,
			spread = 360,
			drag = 2,
			size = { { 0, 1 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = { { 0, ECL_WHITE }, { 1, ECL_GOLD } },
			spark = true,
		},
	},
	XS02 = { -- red bloom + ring + embers (<= 22 live)
		{
			texture = "glow",
			burst = 1,
			lifetime = 0.5,
			size = { { 0, 2 }, { 1, 8 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			color = DOOM_RED,
			flash = true,
		},
		{
			texture = "shockwave",
			burst = 1,
			lifetime = 0.5,
			speed = 0.5,
			spread = 0,
			orientation = "VelocityPerpendicular",
			size = { { 0, 0.5 }, { 1, 7 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			color = DOOM_RED,
			flash = true,
		},
		{
			texture = "fireSparks",
			burst = 20,
			lifetime = 0.6,
			speed = 8,
			spread = 360,
			drag = 2,
			size = { { 0, 0.7 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = { { 0, DOOM_GOLD }, { 1, DOOM_RED } },
			spark = true,
		},
	},
}

-- Timings (brief + study; seconds) ---------------------------------------------------------------------------------------
StylesMythicSecret.Eclipse = table.freeze({
	telegraph = 0.4, -- lane starts to dim, corona ring expands from the die
	active = 5.0, -- bonus window (server EcOn..EcOff)
	fade = 0.5, -- visual only
	cooldown = 9.1, -- timer arc fills
	reducedFade = 0.15,
	dim = 0.45, -- lane plate opacity at peak
	pulses = table.freeze({ 1.4, 2.4, 3.4, 4.4, 5.4 }), -- from the telegraph start, 1 s apart
	pulseGrow = 0.6, -- studs the corona swells per pulse
	pulseDur = 0.3,
	coronaRadius = 9, -- studs (world, not die-scaled)
	reducedRadius = 6,
	rings = table.freeze({ 7.5, 6.5 }), -- celestial ring diameters at D = 5 (x k)
	ringTilt = math.rad(12),
	orbit = 0.25, -- rev/s
	glowCap = 8, -- enemy glows at once
	glowTail = 0.5, -- glow holds this long after the last boosted hit when the window end is unknown
	bonusText = "+50%",
	bossText = "+25%",
})

StylesMythicSecret.Doomsday = table.freeze({
	period = 30,
	countdown = 29, -- skull fills linear over the period's first 29 s
	telegraph = 1.0, -- sigil draws in (strike = Dm)
	shock = 0.25, -- shockwave sweeps the lane
	drainDelay = 0.25, -- bars drain after the shockwave
	drain = 0.5,
	tintIn = 0.6,
	tintOut = 0.6, -- overlaps the next cycle's start
	tintPeak = 0.35, -- ColorCorrection tint opacity (cap 0.6 by rule)
	tintReduced = 0.2,
	tintCap = 0.6,
	reducedSigilFade = 0.3,
	sigilFadeOut = 0.35,
	prebuild = 0.3, -- beams are created this long before the draw-in starts (hidden), so no frame pays for them
	countShow = 1.6, -- seconds the server's victim count (Ds) stays up
})

local ECL = StylesMythicSecret.Eclipse
local DOOM = StylesMythicSecret.Doomsday

-- Pure curves (server-clock driven; t = now - Ec0 for Eclipse) ------------------------------------------------------------

-- Lane plate opacity (0..dim).
function StylesMythicSecret.laneDim(t: number, reduced: boolean): number
	local on = ECL.telegraph + ECL.active
	if t < 0 then
		return 0
	elseif t < ECL.telegraph then
		return ECL.dim * (if reduced then 1 else Ease.quadIn(t / ECL.telegraph))
	elseif t < on then
		return ECL.dim
	end
	local fade = if reduced then ECL.reducedFade else ECL.fade
	if t < on + fade then
		return ECL.dim * (1 - Ease.quadOut((t - on) / fade))
	end
	return 0
end

-- Corona ring: radius in studs and opacity, or nil when the corona is gone. Reduced motion: static radius, no pulses.
function StylesMythicSecret.corona(t: number, reduced: boolean): (number?, number)
	local on = ECL.telegraph + ECL.active
	local fade = if reduced then ECL.reducedFade else ECL.fade
	if t < 0 or t >= on + fade then
		return nil, 0
	end
	local fadeOp = if t >= on then 1 - (t - on) / fade else 1
	if reduced then
		return ECL.reducedRadius, fadeOp
	end
	if t < ECL.telegraph then
		local u = t / ECL.telegraph
		return math.max(ECL.coronaRadius * Ease.quadOut(u), 0.1), u
	end
	local bump = 0
	for _, p in ECL.pulses do
		local age = t - p
		if age >= 0 and age < ECL.pulseDur then
			bump = ECL.pulseGrow * math.sin(math.pi * age / ECL.pulseDur)
		end
	end
	return ECL.coronaRadius + bump, fadeOp
end

-- Pulses due by time t (the runtime fires each index once).
function StylesMythicSecret.pulsesDue(t: number): number
	local n = 0
	for _, p in ECL.pulses do
		if t >= p then
			n += 1
		end
	end
	return n
end

-- Timer arc fill 0..1: empty through telegraph/active/fade, then fills over the cooldown.
function StylesMythicSecret.arc(t: number): number
	local start = ECL.telegraph + ECL.active + ECL.fade
	return math.clamp((t - start) / ECL.cooldown, 0, 1)
end

-- Countdown skull fill 0..1 for the next strike at `dm` (server time).
function StylesMythicSecret.doomFill(now: number, dm: number): number
	return math.clamp((now - (dm - DOOM.period)) / DOOM.countdown, 0, 1)
end

-- When the strike happened on the client clock: the server's own Dm (the die's previous marker) while it is within 2 s
-- of receipt, so a late / early marker never shortens the 1 s draw-in; otherwise the receipt time.
function StylesMythicSecret.strikeTime(prevDm: number?, received: number): number
	if prevDm ~= nil and math.abs(received - prevDm) <= 2 then
		return prevDm
	end
	return received
end

-- Time the sigil's pooled beams get built (hidden) ahead of the draw-in at dm - telegraph.
function StylesMythicSecret.sigilBuildAt(dm: number): number
	return dm - DOOM.telegraph - DOOM.prebuild
end

-- Sigil: draw fraction (0..1 along each arc) and opacity. tele0 = dm - telegraph; strikeAt = when the strike happened
-- (nil while still waiting for it). Reduced motion / Low: no draw-in, a short fade instead.
function StylesMythicSecret.sigil(now: number, tele0: number, strikeAt: number?, still: boolean): (number, number)
	local t = now - tele0
	if t < 0 then
		return 0, 0
	end
	local draw = if still then 1 else Ease.quadOut(math.min(t / DOOM.telegraph, 1))
	local op = if still then math.min(t / DOOM.reducedSigilFade, 1) else 1
	if strikeAt then
		local after = now - strikeAt - DOOM.shock
		if after > 0 then
			op *= math.max(1 - after / DOOM.sigilFadeOut, 0)
		end
	end
	return draw, op
end

-- Sky tint opacity: in over tintIn from the telegraph, held to the strike, out over tintOut after the shockwave.
function StylesMythicSecret.tint(now: number, tele0: number, strikeAt: number?, reduced: boolean): number
	local peak = math.min(if reduced then DOOM.tintReduced else DOOM.tintPeak, DOOM.tintCap)
	local t = now - tele0
	if t < 0 then
		return 0
	end
	local a = peak * math.min(t / DOOM.tintIn, 1)
	if strikeAt then
		local after = now - strikeAt - DOOM.shock
		if after > 0 then
			a = math.min(a, peak * math.max(1 - after / DOOM.tintOut, 0))
		end
	end
	return a
end

-- Shockwave: radius fraction (0..1 of the lane reach) and opacity over its 0.25 s sweep (+0.15 s tail), nil when done.
function StylesMythicSecret.shock(t: number): (number?, number)
	if t < 0 or t >= DOOM.shock + 0.15 then
		return nil, 0
	end
	local u = math.min(t / DOOM.shock, 1)
	local op = if t < DOOM.shock then 1 - 0.3 * u else 0.7 * (1 - (t - DOOM.shock) / 0.15)
	return math.max(Ease.quadOut(u), 0.05), op
end

-- Ribbons hover this far above the pad so the draw-in clears the dice tops (the ring stays on the pad).
StylesMythicSecret.SIGIL_LIFT = 3.4

-- Sigil geometry: ONE asymmetric spiral, `turn` (~430 degrees) wound inward from radius rOuter at angle `phase` to rInner,
-- cut into pieces of <= 90 degrees so each is one accurate cubic Bezier (Beam) piece, relative to the centre in the XZ plane:
-- p0/p1 = {x, z}, d0/d1 = unit tangents, c0/c1 = control lengths (Beam CurveSize0/1, attachment X axis along d0/d1),
-- f0/f1 = the piece's share of the draw-in (by angle), w0/w1 = beam widths (thick outer end tapering to a thin tip).
-- Radius shrinks strictly with angle and the turn is not a multiple of 120 or 90: no 3-fold or 4-fold symmetry, no hooks.
function StylesMythicSecret.sigilSpiral(
	rOuter: number,
	rInner: number,
	turn: number,
	phase: number,
	wThick: number,
	wTip: number
)
	local pieces = {}
	local count = math.ceil(turn / math.rad(90))
	local dr = (rInner - rOuter) / turn
	local step = turn / count
	local function radius(a: number)
		return rOuter + dr * a
	end
	local function point(a: number)
		local r, g = radius(a), phase + a
		return { x = r * math.cos(g), z = r * math.sin(g) }
	end
	local function tangent(a: number)
		local r, g = radius(a), phase + a
		local x = dr * math.cos(g) - r * math.sin(g)
		local z = dr * math.sin(g) + r * math.cos(g)
		local len = math.sqrt(x * x + z * z)
		return { x = x / len, z = z / len }, len
	end
	for i = 0, count - 1 do
		local a0, a1 = i * step, (i + 1) * step
		local d0, l0 = tangent(a0)
		local d1, l1 = tangent(a1)
		table.insert(pieces, {
			p0 = point(a0),
			p1 = point(a1),
			d0 = d0,
			d1 = d1,
			c0 = l0 * step / 3,
			c1 = l1 * step / 3,
			f0 = a0 / turn,
			f1 = a1 / turn,
			w0 = wThick + (wTip - wThick) * a0 / turn,
			w1 = wThick + (wTip - wThick) * a1 / turn,
		})
	end
	return pieces
end

-- Beam draw-in: transparency keys {t, v} that show the first `draw` of the beam at `opacity` and hide the rest.
function StylesMythicSecret.drawKeys(draw: number, opacity: number): { { number } }
	local shown = 1 - math.clamp(opacity, 0, 1)
	if draw <= 0.001 then
		return { { 0, 1 }, { 1, 1 } }
	elseif draw >= 0.998 then
		return { { 0, shown }, { 1, shown } }
	end
	return { { 0, shown }, { draw, shown }, { draw + 0.001, 1 }, { 1, 1 } }
end

-- Flash gate: at most one flash/pulse per `gap` seconds across every die (<= 3 flashes per second at gap 1/3).
function StylesMythicSecret.newFlashGate(gap: number)
	local last = -math.huge
	return function(now: number): boolean
		if now - last < gap then
			return false
		end
		last = now
		return true
	end
end

-- Registration (called once by NewDiceStyles) ----------------------------------------------------------------------------
StylesMythicSecret.Profiles = { XM02 = XM02, XS02 = XS02 }

function StylesMythicSecret.register(reg: { profiles: { [string]: any }, Registry: { [string]: any } })
	for name, spec in StylesMythicSecret.Cues do
		local err = FxCore.validateSpec(spec)
		if err then
			error(("StylesMythicSecret cue %s: %s"):format(name, err), 2)
		end
	end
	for id, spec in StylesMythicSecret.Merge do
		local err = FxCore.validateSpec(spec)
		if err then
			error(("StylesMythicSecret %s merge: %s"):format(id, err), 2)
		end
	end
	for id, profile in StylesMythicSecret.Profiles do
		reg.profiles[id] = profile
	end
	reg.Registry.XM02 = function(style, _curve)
		return style("XM02", "Eclipse", "Orb", "F5C542", "FF9F1C", "F5C542", "0B0B1E", "FFF3C4")
	end
	reg.Registry.XS02 = function(style, _curve)
		return style("XS02", "Doomsday", "Meteor", "32D9E6", "6A86BC", "32D9E6", "101628", "C8DBE6")
	end
end

return StylesMythicSecret
