--!strict
-- R04 Venom (Rare), emitter-style (R-044, A6_pro_vfx.md). Sheet R04-venom.png: lime orb with soft glow and a forward-
-- fading trail; hit = splat of ~8 unequal round-tip spikes around a bright core, then a mottled cloud (+100), then a
-- faint mist (+300); poison status = 1..4 bubbles rising over the enemy by stack count; spread on death = grey-green
-- puff, a green streak to the SINGLE nearest enemy (server SpreadPoison), receiver gains bubbles. No merge, no accent.
-- Printed hex labels (R-019): body/orb #55D20A, highlight #B9FF57, outline/shadow #0B5A00. Hues: lime + pale + dark green.
-- Mesh layers: NONE. Neon parts left: the `travel` core fallback and the `beam` streak (only way to join two enemies).
-- Tier T2 (Rare). Dominant shape: 8-spike round-tip splat (unequal sizes, never a symmetric star); secondary (cloud,
-- glow) < 40%. Phases (ms): anticipation = launch gather + flight; impact = core 0-100 (brightest), splat 0-250,
-- cloud +100-400, mist follow-through +300-650. Hot -> cool: pale #B9FF57 -> #55D20A -> #0B5A00.
-- Low: gather/ring/mist skipped, spikes and droplets halved; reduced motion drops spark layers, keeps flashes >= 0.4.
-- Caller contract: play `impact` per hit; on the server poison field play R04.statusFor(stacks) as a hold phase on the
-- enemy (cancel the handle when PoisonUntil passes or the enemy dies; re-play with the new count when stacks change);
-- on SpreadPoison play `proc` {from = dead part, to = receiver part, cf = dead position}, then statusFor on the receiver.
-- Needs Studio: splat read at 667x375, bubble readability over the purple Grunt, bright-ground read.

local PALE = Color3.fromHex("E4FCA6")
local HI = Color3.fromHex("B9FF57")
local BODY = Color3.fromHex("55D20A")
local DEEP = Color3.fromHex("0B5A00")
local GREY = Color3.fromHex("8FA37A") -- grey-green death puff

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.4, mid }, { 1, to } }
end

local R04 = {}

R04.id = "R04"
R04.name = "Venom"

R04.MAX_BUBBLES = 4 -- sheet strip; server maxStacks ramps higher (5/6/7), the visual caps at the sheet's cluster

-- Visible bubbles for a server stack count (nil/0 -> none).
function R04.bubbleCount(stacks: number?): number
	if type(stacks) ~= "number" then
		return 0
	end
	return math.clamp(math.floor(stacks), 0, R04.MAX_BUBBLES)
end

R04.travel = {
	speed = 150, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- soft radial glow under the orb (additive halo)
			kind = "emitter",
			texture = "glow",
			color = fade(HI, BODY, DEEP),
			rate = 20,
			lifetime = 0.22,
			size = { { 0, 1.3 }, { 1, 0 } },
			transparency = { { 0, 0.4 }, { 1, 1 } },
			lockedToPart = true,
			low = "halve",
		},
		{ -- lime orb body with a pale core
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, BODY, BODY),
			rate = 24,
			lifetime = 0.16,
			size = { { 0, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- motion trail / droplet tail: lime -> dark green
			kind = "emitter",
			texture = "dot",
			color = fade(HI, BODY, DEEP),
			rate = 40,
			lifetime = { 0.15, 0.28 },
			size = { { 0, 0.26 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.7, 0.35 }, { 1, 1 } },
			speed = { 0.3, 1.5 },
			spread = 25,
			low = "halve",
		},
	},
	core = { color = BODY, size = 0.5 },
	trail = { color = HI, width = 0.4, lifetime = 0.2, lightEmission = 0.6, transparency = 0.4, low = "skip" },
}

R04.launch = {
	layers = {
		gather = { -- anticipation: lime motes drawn into the die
			kind = "emitter",
			texture = "dot",
			color = fade(HI, BODY, PALE),
			burst = 6,
			lifetime = 0.09,
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 5,
			spark = true,
			low = "skip",
		},
		muzzle = { -- orb leaves the die
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, BODY, DEEP),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.3 }, { 0.4, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 40, layer = "muzzle" } },
}

-- Sheet: Hit 0 (splat), Expand/Fade +100 (cloud), Gone +300 (mist).
R04.impact = {
	layers = {
		core = { -- bright core, 1-3 frames, brightest element
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, HI, BODY),
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 0.7 }, { 0.5, 1.5 }, { 1, 0.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			flash = true,
		},
		splat = { -- ~8 irregular round-tip spikes: dot streaks with ranged speed/size so no two match
			kind = "emitter",
			texture = "dot",
			color = fade(HI, BODY, DEEP),
			burst = 8,
			lifetime = { 0.14, 0.26 },
			size = { { 0, 0.5 }, { 0.4, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } },
			speed = { 9, 17 },
			spread = 180,
			drag = 6,
			squash = -0.7,
			orientation = "VelocityParallel",
			low = "halve",
		},
		droplets = { -- small drops flung off, falling under gravity
			kind = "emitter",
			texture = "dot",
			color = fade(HI, BODY, DEEP),
			burst = 8,
			lifetime = { 0.25, 0.4 },
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 5, 11 },
			spread = 180,
			drag = 2,
			accel = Vector3.new(0, -14, 0),
			spark = true,
			low = "halve",
		},
		cloud = { -- +100: larger soft mottled cloud, pale over a dark base so it reads on bright ground
			kind = "emitter",
			texture = "darkSmoke",
			color = fade(PALE, HI, BODY),
			burst = 3,
			lifetime = { 0.25, 0.35 },
			size = { { 0, 1.4 }, { 0.5, 2.6 }, { 1, 3.0 } },
			transparency = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -50, 50 },
			speed = { 0.5, 2 },
			spread = 180,
			lightEmission = 0.5,
			flash = true,
		},
		ring = { -- expanding ground-fade ring, peak opacity ~0.45 (sheet)
			kind = "emitter",
			texture = "shockwave",
			color = fade(HI, BODY, DEEP),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 0.8 }, { 1, 2.6 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.6 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			flash = true,
			low = "skip",
		},
		dots = { -- floating dots drifting up
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, HI, BODY),
			burst = 5,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.18 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 180,
			accel = Vector3.new(0, 3, 0),
			spark = true,
			low = "halve",
		},
		mist = { -- +300: faint pale mist (follow-through)
			kind = "emitter",
			texture = "smoke",
			color = fade(PALE, PALE, HI),
			burst = 2,
			lifetime = 0.35,
			size = { { 0, 2.2 }, { 1, 3.2 } },
			transparency = { { 0, 0.8 }, { 0.5, 0.85 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "splat" },
		{ t = 30, layer = "droplets" },
		{ t = 100, layer = "cloud" },
		{ t = 100, layer = "ring" },
		{ t = 130, layer = "dots" },
		{ t = 300, layer = "mist" },
	},
}

-- Poison bubbles rising over the enemy for `stacks` (1..4): a hold phase, the caller cancels it when the server
-- PoisonUntil passes or the enemy dies. One layer per bubble with its own size (0.45 / 0.3 / 0.2 / 0.3) and slot, so
-- the cluster grows with the count. Hue pale lime -> body -> dark; transparency starts near 0.65 like the sheet.
local BUBBLE = {
	{ size = 0.45, x = 0, z = 0, delay = 0 },
	{ size = 0.3, x = 0.6, z = 0.2, delay = 0.25 },
	{ size = 0.2, x = -0.6, z = -0.2, delay = 0.5 },
	{ size = 0.3, x = 0.2, z = -0.6, delay = 0.75 },
}

function R04.statusFor(stacks: number?): any
	local layers: { [string]: any } = {}
	local timeline = {}
	local n = math.max(R04.bubbleCount(stacks), 1) -- caller passes a poisoned enemy; at least one bubble
	for i = 1, n do
		local b = BUBBLE[i]
		local name = "bubble" .. i
		layers[name] = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, HI, BODY),
			rate = 1.6,
			window = { b.delay, b.delay + 1 },
			hold = true,
			lifetime = 0.9,
			size = { { 0, b.size * 0.5 }, { 0.3, b.size }, { 1, 0 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
			speed = { 1.4, 1.8 },
			spread = 6,
			accel = Vector3.new(b.x, 0, b.z),
			lightEmission = 0.4,
			low = if i > 2 then "skip" else nil,
		}
		table.insert(timeline, { t = math.floor(b.delay * 100), layer = name })
	end
	layers.sheen = { -- faint green aura at the head so the stack reads against the purple enemy
		kind = "emitter",
		texture = "glow",
		color = fade(HI, BODY, DEEP),
		rate = 1.5,
		window = { 0, 1 },
		hold = true,
		lifetime = 0.7,
		size = { { 0, 0.8 + 0.25 * n }, { 1, 0.8 + 0.25 * n } },
		transparency = { { 0, 0.8 }, { 0.5, 0.75 }, { 1, 1 } },
		lightEmission = 0.3,
		low = "skip",
	}
	table.insert(timeline, { t = 0, layer = "sheen" })
	return { layers = layers, timeline = timeline }
end

R04.status = R04.statusFor(1) -- registry default; callers use R04.statusFor(stacks)

-- Spread on death at the dead enemy: grey-green puff + splash, then a lime streak to the nearest enemy (ctx.to).
-- ctx.from / ctx.to are the dead part and the server-reported receiver; no streak without both. 0-450 ms.
R04.proc = {
	layers = {
		puff = {
			kind = "emitter",
			texture = "darkSmoke",
			color = fade(GREY, GREY, DEEP),
			burst = 3,
			lifetime = { 0.25, 0.4 },
			size = { { 0, 1.2 }, { 0.5, 2.4 }, { 1, 2.8 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.55 }, { 1, 1 } },
			rotation = { 0, 360 },
			speed = { 0.5, 2 },
			spread = 180,
			flash = true,
		},
		splash = {
			kind = "emitter",
			texture = "dot",
			color = fade(HI, BODY, DEEP),
			burst = 8,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 6, 12 },
			spread = 180,
			drag = 4,
			accel = Vector3.new(0, -8, 0),
			spark = true,
			low = "halve",
		},
		streakGlow = {
			kind = "beam",
			dur = 300,
			color = HI,
			width = { { 0, 0.3 }, { 300, 0.05 } },
			lightEmission = 0.8,
			transparency = 0.35,
		},
		streakCore = {
			kind = "beam",
			dur = 300,
			color = PALE,
			width = { { 0, 0.1 }, { 300, 0.02 } },
			lightEmission = 1,
			transparency = 0.1,
		},
		drips = { -- drops shed along the start of the streak
			kind = "emitter",
			texture = "dot",
			color = fade(HI, BODY, DEEP),
			burst = 5,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 3, 8 },
			spread = 60,
			accel = Vector3.new(0, -10, 0),
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "puff" },
		{ t = 0, layer = "splash" },
		{ t = 60, layer = "streakGlow" },
		{ t = 60, layer = "streakCore" },
		{ t = 100, layer = "drips" },
	},
}

return R04
