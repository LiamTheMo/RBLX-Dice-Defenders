-- E11 Reaper, XE12 Tether, XE13 Mint, XE14 Surge: effect data (pure, loads headless).
-- Projectile + hit = normal RarityStyles profiles (core / trails / impact / emitters, sizes at D = 5), registered
-- into NewDiceStyles by register(). Trigger / status / merge cues = StylesEpics.Cues, played by EpicCues.luau from
-- the server's F-record fields (Reap, Chunk, Tt, Sh, MintAt, Mp, Su, SuAt). Cue sizes are studs for the 4-stud die.
-- Timings and colours: new\timing-and-design-brief.txt, ND\rulings.md (Surge 8.0 s cycle, idle 1.6 s).
-- Client-only garnish: no number here decides damage, MP or buffs; the pure helpers only turn server fields into poses.
local FxCore = require(script.Parent.Parent.FxCore)

local Ease = FxCore.Easing
local hex = Color3.fromHex

local StylesEpics = {}

local function curve(...)
	local keys = {}
	for _, key in { ... } do
		table.insert(keys, { t = key[1], v = key[2], ease = if key[3] then Ease[key[3]] else nil })
	end
	return keys
end

-- Camera-facing flash (Fx_Star*): pops to `size` at popAt, gone by dur.
local function flash(mesh: string, size: number, colors: { Color3 }, popAt: number, dur: number)
	return {
		role = "flash",
		mesh = mesh,
		orient = "camera",
		full = size,
		scale = curve({ 0, 0.3 }, { popAt, 1, "quadOut" }, { dur, 0 }),
		colors = colors,
		dur = dur,
	}
end

local function groundRing(size: number, color: Color3, dur: number)
	return {
		role = "ring",
		mesh = "Fx_Ring",
		orient = "ground",
		full = size,
		scale = curve({ 0, 0.3 }, { 0.1, 1, "quadOut" }, { dur, 1.1 }),
		opacity = curve({ 0, 0.9 }, { 0.1, 0.8 }, { dur, 0, "quadOut" }),
		colors = { color },
		dur = dur,
	}
end

-- Emitter layer: small additive spark burst at the hit (reduced motion drops it: spark = true).
local function sparks(texture: string, color: Color3, burst: number, speed: { number }, size: number)
	return {
		texture = texture,
		color = color,
		burst = burst,
		lifetime = { 0.2, 0.4 },
		speed = speed,
		spread = 180,
		drag = 4,
		accel = Vector3.new(0, -12, 0),
		size = { { 0, size }, { 1, 0 } },
		transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
		spark = true,
	}
end

local function glow(color: Color3, size: number, life: number)
	return {
		texture = "implosion",
		color = color,
		burst = 1,
		lifetime = life,
		size = { { 0, size * 0.4 }, { 0.3, size }, { 1, size * 1.1 } },
		transparency = { { 0, 0.2 }, { 1, 1 } },
		flash = true,
	}
end

-- Palettes (brief). trim / dark tones are derived, named so in the study.
local P = {
	E11 = {
		body = hex("1F1B2E"),
		scythe = hex("A0A8C0"),
		glow = hex("7CF5D0"),
		trim = hex("5E5A78"),
		pale = hex("E8FFF8"),
	},
	XE12 = { body = hex("1E6F8F"), soft = hex("BFE9FF"), bright = hex("4DD2FF") },
	XE13 = { body = hex("2E8B57"), coin = hex("F4D35E"), mint = hex("A8F0B8") },
	XE14 = { body = hex("F2A900"), ring = hex("FFF3B0"), bolt = hex("FFE066"), dark = hex("7A3B00") },
}
StylesEpics.Palette = P
local WHITE = Color3.new(1, 1, 1)

-- Profiles (projectile + hit) ---------------------------------------------------------------------------------------

local profiles = {}

-- Reaper: a pale blade edge thrown sideways (aim "flat": long axis across the travel), two tip ribbons = the swoosh.
-- Hit: one diagonal slash streak (a thick swoosh, never a crescent: moderation) + 6 teal sparks.
profiles.E11 = {
	core = { mesh = "Fx_Star4", aim = "flat", size = Vector3.new(1.7, 0.12, 0.32), color = P.E11.pale, shrink = 0.05 },
	trails = {
		{ c0 = P.E11.glow, c1 = P.E11.scythe, width = 0.24, length = 2.2, life = 0.18, light = 1, offset = 0.75 },
		{ c0 = P.E11.glow, c1 = P.E11.scythe, width = 0.24, length = 2.2, life = 0.18, light = 1, offset = -0.75 },
	},
	impact = {
		{
			role = "flash",
			mesh = "Fx_Star4",
			orient = "camera",
			full = Vector3.new(3.6, 1, 0.42),
			scale = curve({ 0, 0.25 }, { 0.05, 1, "quadOut" }, { 0.2, 0, "quadIn" }),
			colors = { P.E11.pale, P.E11.glow },
			dur = 0.2,
			roll = "random",
		},
		flash("Fx_Star8", 0.9, { WHITE, P.E11.glow }, 0.03, 0.1),
	},
	emitters = { sparks("sparkles", P.E11.glow, 6, { 10, 16 }, 0.5) },
}

profiles.XE12 = {
	core = { mesh = "Fx_Diamond", aim = "y", size = Vector3.new(0.35, 1.4, 0.3), color = P.XE12.soft },
	trails = { { c0 = P.XE12.bright, c1 = P.XE12.body, width = 0.4, length = 2.2, life = 0.18, light = 1 } },
	impact = {
		flash("Fx_Star6", 1.6, { WHITE, P.XE12.bright }, 0.04, 0.15),
		groundRing(2.6, P.XE12.bright, 0.3),
	},
	emitters = { sparks("sparkles", P.XE12.bright, 6, { 8, 14 }, 0.45) },
}

-- Mint: a flat coin tumbling about its travel axis (aim "z", spin), pale mint face with a deep-green trail as its rim.
profiles.XE13 = {
	core = { mesh = "Fx_Orb", aim = "z", size = Vector3.new(0.6, 0.14, 0.6), color = P.XE13.mint, spin = 18 },
	trails = { { c0 = P.XE13.body, c1 = P.XE13.mint, width = 0.35, length = 1.6, life = 0.15, light = 0.6 } },
	impact = {
		flash("Fx_Star5", 1.2, { WHITE, P.XE13.mint }, 0.04, 0.12),
		groundRing(2.2, P.XE13.body, 0.3),
	},
	emitters = { sparks("sparkles", P.XE13.mint, 5, { 7, 12 }, 0.45) },
}

-- Surge: a straight charged streak, NOT a zigzag: the strike bolt is the only bolt on screen (rulings XE14:
-- never two bolts in one frame; two Surge shots or a shot during a strike would make a pair).
profiles.XE14 = {
	core = { mesh = "Fx_Diamond", aim = "y", size = Vector3.new(0.3, 1.5, 0.25), color = P.XE14.ring },
	trails = { { c0 = P.XE14.bolt, c1 = P.XE14.body, width = 0.45, length = 2.6, life = 0.2, light = 1 } },
	impact = {
		flash("Fx_Star8", 1.8, { WHITE, P.XE14.bolt }, 0.03, 0.12),
		groundRing(2.4, P.XE14.body, 0.25),
	},
	emitters = { sparks("fireSparks", P.XE14.bolt, 8, { 10, 18 }, 0.6) },
}

StylesEpics.profiles = profiles

-- name / shape / main / streak / ring / accent / flash, as RarityStyles.Styles rows.
local ROWS = {
	E11 = { "Reaper", "Slash", "7CF5D0", "A0A8C0", "7CF5D0", "1F1B2E", "E8FFF8" },
	XE12 = { "Tether", "Bolt", "4DD2FF", "BFE9FF", "4DD2FF", "1E6F8F", "FFFFFF" },
	XE13 = { "Mint", "Coin", "A8F0B8", "2E8B57", "2E8B57", "F4D35E", "FFFFFF" },
	XE14 = { "Surge", "Bolt", "FFE066", "F2A900", "F2A900", "7A3B00", "FFF3B0" },
}

function StylesEpics.register(registry)
	for id, profile in profiles do
		registry.profiles[id] = profile
		local row = ROWS[id]
		registry.Registry[id] = function(style, _curve)
			return style(id, row[1], row[2], row[3], row[4], row[5], row[6], row[7])
		end
	end
end

-- Cues (trigger / status / merge), played by EpicCues -------------------------------------------------------------

local Cues = {}

-- Reaper: 4 equal arcs (70 deg, 20 deg gaps) of a plain ground ring, one more lit per hit (Reap), all four on the
-- chunk hit; 2 straight chords per arc. Hit 4 (record carries Chunk): wind-up 0.25, sweep 0.15, HP-bar ghost drains
-- 0.40 ease-out from the server landing time, then the ring resets in 0.15.
Cues.E11 = {
	segments = 4,
	chords = 2,
	arc = math.rad(70),
	radius = 2.8,
	stroke = 0.18,
	thick = 0.06,
	lift = 0.05,
	idle = { color = P.E11.trim, transparency = 0.55 },
	lit = { color = P.E11.glow, transparency = 0 },
	fill = 0.1,
	windup = 0.25,
	sweep = 0.15,
	drain = 0.4,
	reset = 0.15,
	sweepWidth = { 1.0, 0.12 },
	sweepSpan = 3.6,
	sweepBulge = 1.6,
	ghost = P.E11.pale,
	merge = {
		{
			texture = "sparkles",
			color = P.E11.glow,
			burst = 24,
			lifetime = { 0.8, 1.2 },
			speed = { 2, 5 },
			spread = 180,
			drag = 1.5,
			accel = Vector3.new(0, 4, 0),
			rotSpeed = { -200, 200 },
			size = { { 0, 0.2 }, { 0.3, 0.8 }, { 1, 0 } },
			transparency = { { 0, 1 }, { 0.15, 0.1 }, { 1, 1 } },
			low = "skip",
		},
		{
			texture = "vortex",
			color = P.E11.glow,
			burst = 2,
			lifetime = 0.6,
			rotSpeed = { 180, 240 },
			size = { { 0, 2 }, { 1, 6 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
}

-- Tether: threads between the marked enemies (triangle for 3), a ground node ring under each, pulses (one dart per
-- share in Sh) along the thread from the hit enemy to the paid one. Brief timings.
Cues.XE12 = {
	form = 0.2,
	pulse = 0.12,
	fade = 0.2,
	idleExpire = 3, -- no record from the die for this long (sold / merged): threads go
	maxSets = 2, -- rendered sets (beam pool is shared, 12 game-wide); Low tier: 1
	width = 0.16,
	flashWidth = 1.7, -- beam width multiplier while a pulse runs
	chest = 0.25, -- thread height as a share of the enemy height above its centre
	thread = P.XE12.bright,
	node = P.XE12.soft,
	nodeScale = 1.25, -- node ring diameter / enemy width
	dart = Vector3.new(0.22, 0.7, 0.2),
	merge = {
		{
			texture = "vortex",
			color = P.XE12.bright,
			burst = 3,
			lifetime = 0.7,
			rotSpeed = { -300, 300 },
			size = { { 0, 1.5 }, { 1, 5 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
		},
		{
			texture = "sparkles",
			color = P.XE12.soft,
			burst = 16,
			lifetime = { 0.5, 0.8 },
			speed = { 4, 8 },
			spread = 180,
			drag = 3,
			size = { { 0, 0.5 }, { 1, 0 } },
			low = "skip",
			spark = true,
		},
	},
}

-- Mint: circular timer fill on the die top, coin pop 0.15 ease-out, flight 0.5 to the HUD MP meter, "+MP" label 0.6
-- starting at arrival (0.65 s after the server credit, which the HUD number also waits for). Three cap slots.
Cues.XE13 = {
	every = 10, -- display-only fallback until two payouts give the server's real period
	pop = 0.15,
	flight = 0.5,
	label = 0.6,
	ticks = 20,
	ringOuter = 2.4,
	ringInner = 2.1,
	fillOn = P.XE13.mint,
	fillOff = P.XE13.body,
	paused = Color3.fromRGB(120, 120, 120),
	coin = P.XE13.coin,
	rim = P.XE13.body,
	coinSize = 0.8,
	slots = 3,
	idleExpire = 4,
	popEmit = {
		{
			texture = "square",
			color = P.XE13.coin,
			burst = 6,
			lifetime = { 0.5, 0.7 },
			speed = { 8, 12 },
			spread = 35,
			accel = Vector3.new(0, -40, 0),
			rotSpeed = { -360, 360 },
			rotation = { 0, 360 },
			size = 0.35,
			transparency = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } },
			lightEmission = 0.3,
			low = "skip",
		},
	},
	merge = {
		{
			texture = "shockwave",
			color = P.XE13.coin,
			burst = 1,
			at = 0.2,
			lifetime = 0.35,
			size = { { 0, 1 }, { 1, 6 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			flash = true,
		},
		{
			texture = "square",
			color = P.XE13.mint,
			burst = 10,
			at = 0.2,
			lifetime = { 0.4, 0.6 },
			speed = { 6, 10 },
			spread = 60,
			accel = Vector3.new(0, -30, 0),
			rotSpeed = { -360, 360 },
			size = 0.3,
			lightEmission = 0.3,
			low = "skip",
		},
	},
	stamp = { from = 2.0, scale = { 1.4, 1.0 }, press = 0.2, hold = 0.15 },
}

-- Surge (rulings): 8.0 s start to start = telegraph 0.3 + strike 0.1 + buff 6.0 (warning = its last 0.5) + idle 1.6.
-- ONE strike bolt (Arc_Bolt, upright, 8 studs); a strike that would overlap another waits for it (strikeGap).
-- Buff ring = 3 open chevrons (unequal size, angle and gap), tilted 20 deg, 1 turn per 1.2 s. Buff end comes from the server (SuAt).
Cues.XE14 = {
	interval = 8.0,
	telegraph = 0.3,
	strike = 0.1,
	buff = 6.0,
	warn = 0.5,
	idle = 1.6,
	strikeGap = 0.05,
	boltHeight = 8,
	boltWidth = 0.9,
	ringRadius = 3.0,
	chevrons = 3,
	-- moderation: unequal sizes, flare angles and gaps (100 / 135 / 125 degrees) so the ring never reads as a 3-fold pinwheel
	chevronSet = table.freeze({
		table.freeze({ at = 0, arm = 0.55, angle = math.rad(35) }),
		table.freeze({ at = math.rad(100), arm = 0.4, angle = math.rad(52) }),
		table.freeze({ at = math.rad(235), arm = 0.7, angle = math.rad(26) }),
	}),
	tilt = math.rad(20),
	spin = 1.2,
	warnHz = 6, -- High tier only; Low / reduced motion fade once (<= 3 flashes/s)
	padRing = 5.2,
	shell = 4.3,
	shellOpacity = 0.22,
	colors = { outline = P.XE14.ring, bolt = P.XE14.bolt, chevron = P.XE14.ring, shell = P.XE14.body },
	strikeEmit = {
		glow(P.XE14.bolt, 4, 0.25),
		{
			texture = "fireSparks",
			color = P.XE14.bolt,
			burst = 12,
			lifetime = { 0.3, 0.5 },
			speed = { 12, 20 },
			spread = 70,
			drag = 3,
			accel = Vector3.new(0, -30, 0),
			size = { { 0, 0.7 }, { 1, 0 } },
			spark = true,
		},
	},
	speedLines = {
		{
			texture = "sparkles",
			color = P.XE14.bolt,
			rate = 20,
			window = { 0, 5.5 },
			lifetime = 0.4,
			speed = { 6, 9 },
			spread = 20,
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			low = "skip",
		},
	},
	merge = {
		{
			texture = "fireSparks",
			color = P.XE14.bolt,
			burst = 14,
			lifetime = { 0.3, 0.5 },
			speed = { 10, 16 },
			spread = 180,
			drag = 3,
			size = { { 0, 0.6 }, { 1, 0 } },
			spark = true,
		},
		glow(P.XE14.ring, 4, 0.3),
	},
}

StylesEpics.Cues = Cues

-- Pure helpers (spec-tested) ----------------------------------------------------------------------------------------

-- Reaper ring: lit segments (fraction allowed for the one filling in) at `age` seconds after the record.
-- land = server flight seconds; chunk = the record carried a Chunk (the trigger hit).
function StylesEpics.reaperLit(reap: number, chunk: boolean, age: number, land: number, reduced: boolean): number
	local c = Cues.E11
	if chunk then
		local resetAt = land + c.drain
		if age < resetAt then
			return c.segments
		end
		if reduced then
			return 0
		end
		return c.segments * (1 - math.clamp((age - resetAt) / c.reset, 0, 1))
	end
	local lit = math.clamp(reap, 0, c.segments)
	local before = math.max(lit - 1, 0)
	if age < land then
		return before
	end
	if reduced then
		return lit
	end
	return before + (lit - before) * math.clamp((age - land) / c.fill, 0, 1)
end

-- Chord poses of the ring: { angle (rad, centre of the chord), radius (to the chord's middle), length }.
function StylesEpics.ringChords()
	local c = Cues.E11
	local out = {}
	local step = c.arc / c.chords
	for s = 0, c.segments - 1 do
		local centre = math.pi / 4 + s * (2 * math.pi / c.segments) -- arcs sit on the die's diagonals
		for j = 0, c.chords - 1 do
			local angle = centre - c.arc / 2 + (j + 0.5) * step
			table.insert(out, {
				angle = angle,
				segment = s + 1,
				radius = c.radius * math.cos(step / 2),
				length = 2 * c.radius * math.sin(step / 2),
			})
		end
	end
	return out
end

-- Sweep / drain windows of the chunk hit, scaled when the flight is shorter than wind-up + sweep (study ruling 3:
-- damage is never delayed; the sweep ends on the landing).
function StylesEpics.reaperSweep(land: number): (number, number)
	local c = Cues.E11
	local f = math.min(1, land / (c.windup + c.sweep))
	local sweep = c.sweep * f
	return land - sweep, sweep
end

-- Ghost chunk width left at `t` seconds after landing (1 = full chunk); reduced motion flashes 0.15 s instead.
function StylesEpics.ghostLeft(t: number, reduced: boolean): number
	if t < 0 then
		return 0
	end
	if reduced then
		return if t < 0.15 then 1 else 0
	end
	return 1 - Ease.quadOut(t / Cues.E11.drain)
end

-- Thread pairs for a tether set of n members (index pairs).
function StylesEpics.tetherEdges(n: number): { { number } }
	if n >= 3 then
		return { { 1, 2 }, { 2, 3 }, { 3, 1 } }
	elseif n == 2 then
		return { { 1, 2 } }
	end
	return {}
end

-- Pairs the record's Sh list {id, amt, id, amt...} with the hit enemy: { from, to, amount } per share.
function StylesEpics.shares(hitId: number, sh: { number }?): { { number } }
	local out = {}
	if type(sh) ~= "table" then
		return out
	end
	for i = 1, #sh - 1, 2 do
		table.insert(out, { hitId, sh[i], sh[i + 1] })
	end
	return out
end

-- Mint timer fill 0..1 from the server's next payout time.
function StylesEpics.mintFill(now: number, nextAt: number?, period: number?): number
	if nextAt == nil then
		return 0
	end
	local p = if period and period > 0.5 then period else Cues.XE13.every
	return math.clamp(1 - (nextAt - now) / p, 0, 1)
end

-- Payout timeline after the marker: "pop" | "flight" | "label" | "done", and progress 0..1 inside that phase.
function StylesEpics.mintPhase(t: number): (string, number)
	local c = Cues.XE13
	if t < c.pop then
		return "pop", t / c.pop
	elseif t < c.pop + c.flight then
		return "flight", (t - c.pop) / c.flight
	elseif t < c.pop + c.flight + c.label then
		return "label", (t - c.pop - c.flight) / c.label
	end
	return "done", 1
end

function StylesEpics.mintLag(): number
	return Cues.XE13.pop + Cues.XE13.flight
end

-- Surge phase at `age` seconds since the marker, `remaining` = SuAt - server now, strikeAt = local strike start age.
function StylesEpics.surgePhase(age: number, remaining: number, strikeAt: number): string
	local c = Cues.XE14
	if remaining <= 0 then
		return "done"
	elseif age < strikeAt then
		return "telegraph"
	elseif age < strikeAt + c.strike then
		return "strike"
	elseif remaining <= c.warn then
		return "warning"
	end
	return "buff"
end

-- Buff opacity multiplier in the warning window (remaining 0..warn). High: square flicker at warnHz between 1 and
-- 0.35; Low / reduced motion: one linear dim (no flashes).
function StylesEpics.warnOpacity(remaining: number, low: boolean): number
	local c = Cues.XE14
	local u = math.clamp(remaining / c.warn, 0, 1)
	if low then
		return u
	end
	local on = math.floor((c.warn - remaining) * c.warnHz * 2) % 2 == 0
	return (if on then 1 else 0.35) * (0.4 + 0.6 * u)
end

-- One bolt at a time: a strike requested at `now` (local clock) starts after the telegraph, but never before the
-- previous bolt is gone. Returns (start, newBusyUntil).
function StylesEpics.strikeSlot(now: number, busyUntil: number): (number, number)
	local c = Cues.XE14
	local start = math.max(now + c.telegraph, busyUntil)
	return start, start + c.strike + c.strikeGap
end

-- Merge = the snapshot cell's pip grew (BoardView's rule) and the result is one of these dice.
function StylesEpics.isMerge(before, now): boolean
	return (before and now and now.P ~= nil and before.P ~= nil and now.P > before.P and Cues[now.T] ~= nil) == true
end

-- Parts each cue may hold at once (budget <= 12 per effect).
StylesEpics.PARTS = {
	E11 = Cues.E11.segments * Cues.E11.chords, -- ring chords (the sweep is a beam, the ghost is UI)
	XE12 = 6, -- 3 node rings + 3 darts (+ 3 pooled beams)
	XE13 = 2, -- timer plate + pop coin (+ stamp ring at merge)
	XE14 = 2 + Cues.XE14.chevrons * 2 + 1, -- pad ring, bolt, 3 chevrons x 2 arms, glow shell
}

return StylesEpics
