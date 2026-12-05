--!strict
-- R05 Beacon (Rare), particle-emitter style (R-044, A6_pro_vfx.md). Sheet R05-beacon.png: gold plastic boost orb with a
-- yellow streak; hit = core flash (0) -> ring grows and fades (+100) -> gone (+300). Orb #FFC400 (lit #FDE854, trail
-- #FEF78E), hit ring #FDE159, tower detail #D17A00 as the deep end of the hue shift.
-- Link FX (R-018): the aura is PERSISTENT on the server (no 4 s timer, no trigger), so the links are client-only and live
-- exactly while the aura applies. Caller contract (one set per Beacon with >= 1 occupied orthogonal neighbour):
--   pre    once when the aura starts to apply to this Beacon (ctx.cf = Beacon): hold glow, cancel the handle when it ends
--   proc   once per current neighbour on activation (ctx.from = Beacon part, ctx.to = neighbour part, ctx.cf = neighbour):
--          the beam grows in over 400 ms; then replay `status` every R05.LINK_REPLAY_MS while it still applies
--   status the sustained beam (constant width, 1100 ms, tapers in its last 100 ms); simply stop replaying when the
--          aura or the neighbour goes away and the link fades within LINK_BEAM_MS. No timer is ever invented.
-- Beams are neon ribbons: the only way to join two dice. Mesh layers: NONE (travel core is the neon fallback only).
-- Tier T2 (Rare). Dominant shape: gold ring burst + 4-point star flash; secondary (links) < 40%. Hues: white-gold #FEF78E,
-- gold #FFC400, deep #D17A00. Low: gather and ghost skipped, bursts halved; reduced motion drops spark layers and
-- keeps glows >= 0.4. Untested look (needs Studio): beam read on the board, hold-glow brightness, ring on bright ground.

local WHITE = Color3.fromHex("FEF78E")
local LIT = Color3.fromHex("FDE854")
local GOLD = Color3.fromHex("FFC400")
local RING = Color3.fromHex("FDE159")
local DEEP = Color3.fromHex("D17A00")

local R05 = {}

R05.id = "R05"
R05.name = "Beacon"

R05.MAX_LINKS = 4 -- orthogonal neighbours
R05.LINK_BEAM_MS = 1100
R05.LINK_REPLAY_MS = 1000 -- 100 ms overlap hides the seam between sustain beams

-- How many link sets to draw: only occupied neighbour cells the server aura applies to, never more than 4.
function R05.linkCount(n: number?): number
	if type(n) ~= "number" or n < 1 then
		return 0
	end
	return math.min(math.floor(n), R05.MAX_LINKS)
end

R05.travel = {
	speed = 150, -- fallback only; the server Flight stamp wins
	emitters = {
		{
			kind = "emitter", -- glossy orb body
			texture = "implosion",
			color = { { 0, WHITE }, { 1, GOLD } },
			rate = 20,
			lifetime = 0.2,
			size = { { 0, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			lockedToPart = true,
		},
		{
			kind = "emitter", -- soft yellow streak behind the orb
			texture = "glow",
			color = { { 0, LIT }, { 1, GOLD } },
			rate = 30,
			lifetime = 0.2,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			speed = { 0.5, 1.5 },
			low = "halve",
		},
		{
			kind = "emitter", -- ember tail: pale -> gold -> deep orange
			texture = "dot",
			color = { { 0, WHITE }, { 0.4, GOLD }, { 1, DEEP } },
			rate = 35,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 30,
			spark = true,
			low = "halve",
		},
	},
	core = { color = GOLD, size = 0.5 },
	trail = { color = WHITE, width = 0.4, lifetime = 0.18, lightEmission = 0.9, transparency = 0.35, low = "skip" },
}

R05.launch = {
	layers = {
		gather = { -- anticipation: gold motes closing on the die
			kind = "emitter",
			texture = "dot",
			color = { { 0, GOLD }, { 1, WHITE } },
			burst = 8,
			lifetime = 0.09,
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 6,
			spark = true,
			low = "skip",
		},
		muzzle = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.3 }, { 0.4, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 40, layer = "muzzle" } },
}

-- Sheet: Hit 0 core flash, Expand +100 ring grows and fades, Gone +300.
R05.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = WHITE,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.4 }, { 90, 1 } },
			low = "skip",
		},
		core = { -- brightest frame
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, LIT }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.7 }, { 0.5, 1.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		star = { -- spiky flash
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.4, GOLD }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.14,
			size = { { 0, 0.8 }, { 0.4, 2 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.25 }, { 1, 1 } },
			rotation = { 0, 90 },
			flash = true,
		},
		rim = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.4, GOLD }, { 1, DEEP } },
			burst = 8,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 8, 14 },
			spread = 180,
			drag = 5,
			spark = true,
			low = "halve",
		},
		ring = { -- stage 2: ring grows and fades
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, RING }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.9 }, { 1, 3 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			flash = true,
		},
		ghost = { -- stage 3: faint glow, fully gone by +300 ms
			kind = "emitter",
			texture = "glow",
			color = { { 0, RING }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 1.6 }, { 1, 2.4 } },
			transparency = { { 0, 0.7 }, { 1, 1 } },
			lightEmission = 0.6,
			flash = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "core" },
		{ t = 0, layer = "star" },
		{ t = 0, layer = "rim" },
		{ t = 100, layer = "ring" },
		{ t = 100, layer = "ghost" },
	},
}

-- Aura starts to apply: soft gold glow on the Beacon, held until the caller cancels the handle (10 s safety).
R05.pre = {
	layers = {
		aura = {
			kind = "emitter",
			texture = "glow",
			color = { { 0, GOLD }, { 1, DEEP } },
			rate = 2,
			window = { 0, 1 }, -- extended to the hold safety by `hold`
			hold = true,
			lifetime = 1,
			size = { { 0, 2.8 }, { 0.5, 3.4 }, { 1, 2.8 } },
			transparency = { { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } },
			lightEmission = 0.8,
		},
		motes = {
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 1, GOLD } },
			rate = 2,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 0.25 }, { 0.5, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 1.2 },
			spread = 60,
			accel = Vector3.new(0, 1.5, 0),
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "aura" }, { t = 0, layer = "motes" } },
}

-- Link activation, one per neighbour: beam grows in over 400 ms, neighbour pulses (ctx.cf = neighbour).
R05.proc = {
	layers = {
		glow = {
			kind = "beam",
			dur = R05.LINK_BEAM_MS,
			color = GOLD,
			width = { { 0, 0.05 }, { 400, 0.3 }, { 1000, 0.3 }, { 1100, 0.1 } },
			lightEmission = 1,
			transparency = 0.3,
		},
		core = {
			kind = "beam",
			dur = R05.LINK_BEAM_MS,
			color = WHITE,
			width = { { 0, 0.02 }, { 400, 0.1 }, { 1000, 0.1 }, { 1100, 0.04 } },
			lightEmission = 1,
			transparency = 0.1,
		},
		pulse = {
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, WHITE }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1 }, { 1, 3.2 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "glow" }, { t = 0, layer = "core" }, { t = 0, layer = "pulse" } },
}

-- Sustained link beam for one neighbour: replay every LINK_REPLAY_MS while the aura applies. Constant width.
R05.status = {
	layers = {
		glow = {
			kind = "beam",
			dur = R05.LINK_BEAM_MS,
			color = GOLD,
			width = { { 0, 0.3 }, { 1000, 0.3 }, { 1100, 0.1 } },
			lightEmission = 1,
			transparency = 0.3,
		},
		core = {
			kind = "beam",
			dur = R05.LINK_BEAM_MS,
			color = WHITE,
			width = { { 0, 0.1 }, { 1000, 0.1 }, { 1100, 0.04 } },
			lightEmission = 1,
			transparency = 0.1,
		},
	},
	timeline = { { t = 0, layer = "glow" }, { t = 0, layer = "core" } },
}

return R05
