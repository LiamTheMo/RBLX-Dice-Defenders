--!strict
-- R07 Tithe (Rare), emitter-style (R-044, A6_pro_vfx.md). Sheet R07-tithe.png: golden coin projectile with a motion
-- trail, sparkles and a soft glow; hit = gold 8-ray starburst + glints (no ground ring); on a PAYING kill coins pop
-- from the enemy and the label floats up (0.60 s); merge = coin shower under a warm light cone with a gold ground ring.
-- Status / floating accent: none (study s1). Mesh layers: NONE (coins = squashed hard `dot` discs, blank, no glyphs;
-- cone = tall squashed `implosion` pillars; ring = flat `shockwave`). Neon parts left: only the `travel` core fallback.
-- The HUD coin flight (enemy -> MP meter, 0.45 s) and its HUD label stay MpFlight's (UI space, not buildable as a
-- particle layer); `proc` here is the world-side coin pop plus the label at the kill point. Server truth only:
-- amounts come from the kill record Tt/Ts (R07.payoutText / R07.shouldPlay), never a literal 25; the server pays
-- nothing when the kill's base MP is under 4 (Rares.Kill), so a cheap kill has Tt nil/0 and shows NO coins and NO label.
-- Tier T2. Dominant shape: 8-point starburst (hit) / oval coin (payout); secondary < 40%. Hues: gold #FFD700, pale
-- accent #F7E7A1 (neutral), deep #B8860B; core near-white #FFF6D0 (flash) / #FCE400 (coin).
-- Phases (ms): anticipation = launch gather 0-70; impact flash 0-90 (brightest), starburst 0-200, glints +40-260;
-- payout pop 0-450 (arc time of the sheet), label 450-1050; merge cone/coins 0-1100, ring +120, ends <= 1.3 s.
-- Hot -> cool: white -> #FFD700 -> #B8860B. Low: gather, rays, glints skipped, coins halved; reduced motion drops
-- sparks and glints, keeps glows >= 0.4. Untested look (needs Studio): squashed-dot coin read, cone read, bright ground.

local WHITE = Color3.fromHex("FFF6D0")
local COIN = Color3.fromHex("FCE400")
local ACCENT = Color3.fromHex("F7E7A1")
local GOLD = Color3.fromHex("FFD700")
local BODY = Color3.fromHex("B8860B")

local R07 = {}

R07.id = "R07"
R07.name = "Tithe"

R07.PAYOUT_MS = 450 -- sheet: coin arc ease-in-out
R07.LABEL_MS = 600 -- sheet: label float up
R07.COALESCE_MS = 250 -- kills closer than this merge into one payout (RareFx.COALESCE; caller side)
R07.MAX_PAYOUTS = 6 -- simultaneous payouts (RareFx.MAX_PAYOUTS; caller side)

-- Server kill record: Tt = extra MP paid, Ts = paying seat. nil = nothing to show (no payout, cheap kill, other seat).
function R07.payoutAmount(tt: any, ts: any, localSeat: any): number?
	if type(tt) ~= "number" or tt <= 0 or ts ~= localSeat then
		return nil
	end
	return math.floor(tt)
end

function R07.shouldPlay(record: { [string]: any }?, localSeat: any): boolean
	return record ~= nil and R07.payoutAmount(record.Tt, record.Ts, localSeat) ~= nil
end

function R07.payoutText(tt: number?): string?
	if type(tt) ~= "number" or tt <= 0 then
		return nil
	end
	return ("+%d MP"):format(math.floor(tt))
end

-- Payout coins: first = the bonus coin, then 5 small; Low tier = bonus + 1 small (as RareFx.CoinSizes).
function R07.coinCount(low: boolean): number
	return if low then 2 else 6
end

-- Coin on the wing: matte gold oval + glow + sparkles + ember tail; rim colour = body gold (darker edge for bright ground).
R07.travel = {
	speed = 150, -- used only when the server Flight stamp is missing
	emitters = {
		{
			kind = "emitter", -- coin face: blank gold oval, tumbling slowly
			texture = "dot",
			color = { { 0, COIN }, { 1, GOLD } },
			rate = 16,
			lifetime = 0.2,
			size = { { 0, 0.7 }, { 0.8, 0.7 }, { 1, 0 } },
			squash = 0.3,
			transparency = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -120, 120 },
			lightEmission = 0.3,
			lockedToPart = true,
		},
		{
			kind = "emitter", -- soft yellow glow (Layer D)
			texture = "implosion",
			color = { { 0, WHITE }, { 1, GOLD } },
			rate = 16,
			lifetime = 0.25,
			size = { { 0, 1.3 }, { 1, 0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
			lockedToPart = true,
		},
		{
			kind = "emitter", -- sparkles (Layer C): small 4-point twinkles
			texture = "star",
			color = { { 0, WHITE }, { 1, GOLD } },
			rate = 14,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 0.4 }, { 0.4, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -80, 80 },
			speed = { 0.5, 2 },
			spread = 180,
			spark = true,
			low = "halve",
		},
		{
			kind = "emitter", -- ember tail: hot -> gold -> deep body gold
			texture = "dot",
			color = { { 0, ACCENT }, { 0.4, GOLD }, { 1, BODY } },
			rate = 34,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 25,
			spark = true,
			low = "halve",
		},
	},
	core = { color = COIN, size = 0.7 },
	-- motion trail (Layer B): thin gold streak, short head life
	trail = { color = GOLD, width = 0.3, lifetime = 0.16, lightEmission = 1, transparency = 0.3, low = "skip" },
}

R07.launch = {
	layers = {
		gather = { -- anticipation: gold motes close onto the die
			kind = "emitter",
			texture = "dot",
			color = { { 0, GOLD }, { 1, WHITE } },
			burst = 6,
			lifetime = 0.08,
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 6,
			spark = true,
			low = "skip",
		},
		muzzle = { -- the coin leaves the die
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

-- Every hit: white flash first frame (brightest), 8-point starburst, ray star, trailing glints, enemy hit-flash.
R07.impact = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, ACCENT }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 0.7 }, { 0.5, 1.7 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.15 }, { 1, 1 } },
			flash = true,
		},
		burst = { -- gold flash: 8-point star
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.3, GOLD }, { 1, BODY } },
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.6 }, { 0.3, 2.2 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.25 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		rays = { -- long thin rays over the star
			kind = "emitter",
			texture = "flare",
			color = { { 0, WHITE }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.16,
			size = { { 0, 0.8 }, { 0.4, 1.9 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
			low = "skip",
		},
		glints = { -- tiny 4-point glints drifting out
			kind = "emitter",
			texture = "star",
			color = { { 0, WHITE }, { 1, GOLD } },
			burst = 5,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.35 }, { 0.4, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			speed = { 3, 8 },
			spread = 180,
			drag = 3,
			spark = true,
			low = "skip",
		},
		hit = { -- enemy hit-flash, one pooled Highlight per enemy
			kind = "highlight",
			dur = 90,
			color = GOLD,
			fill = { { 0, 0.4 }, { 90, 1 } },
			outline = { { 0, 0.3 }, { 90, 1 } },
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "burst" },
		{ t = 0, layer = "rays" },
		{ t = 0, layer = "hit" },
		{ t = 40, layer = "glints" },
	},
}

-- PAYING kill only (R07.shouldPlay): coins spill up from the enemy and arc away (blank discs: 1 bonus + 5 small),
-- label floats up. Caller never plays it for a cheap kill or another seat. Text = server Tt.
R07.proc = {
	layers = {
		coins = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, GOLD }, { 1, BODY } },
			burst = 5,
			lifetime = { 0.35, 0.45 },
			size = { { 0, 0.4 }, { 0.8, 0.4 }, { 1, 0 } },
			squash = 0.3,
			transparency = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -240, 240 },
			speed = { 8, 14 },
			spread = 40,
			drag = 1,
			lightEmission = 0.3,
			low = "halve",
		},
		bonus = { -- the larger coin (sheet: last coin bigger)
			kind = "emitter",
			texture = "dot",
			color = { { 0, COIN }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.45,
			size = { { 0, 0.75 }, { 0.8, 0.75 }, { 1, 0 } },
			squash = 0.3,
			transparency = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -240, 240 },
			speed = { 9, 12 },
			spread = 20,
			lightEmission = 0.3,
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 1, GOLD } },
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.6 }, { 0.4, 1.6 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			flash = true,
		},
		glints = {
			kind = "emitter",
			texture = "star",
			color = { { 0, WHITE }, { 1, GOLD } },
			burst = 4,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 0.35 }, { 0.4, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			speed = { 3, 8 },
			spread = 180,
			drag = 3,
			spark = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = R07.LABEL_MS,
			color = GOLD,
			format = function(ctx: any): string?
				return R07.payoutText(ctx.tt)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 0, layer = "coins" },
		{ t = 0, layer = "bonus" },
		{ t = 30, layer = "glints" },
		{ t = R07.PAYOUT_MS, layer = "label" }, -- label starts as the coins land (sheet)
	},
}

-- Merge: warm light cone (tall soft pillars), coin shower up-and-down, gold ground ring, glints.
R07.merge = {
	layers = {
		cone = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, ACCENT }, { 1, GOLD } },
			burst = 2,
			lifetime = 0.9,
			size = { { 0, 1.2 }, { 0.3, 3 }, { 1, 2 } },
			squash = 0.85,
			transparency = { { 0, 0.7 }, { 0.3, 0.6 }, { 1, 1 } },
			lightEmission = 1,
			flash = true,
		},
		coins = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, COIN }, { 0.6, GOLD }, { 1, BODY } },
			burst = 12,
			lifetime = { 0.8, 1.1 },
			size = { { 0, 0.4 }, { 0.85, 0.4 }, { 1, 0 } },
			squash = 0.3,
			transparency = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { -300, 300 },
			speed = { 14, 22 },
			spread = 35,
			accel = Vector3.new(0, -45, 0),
			lightEmission = 0.3,
			low = "halve",
		},
		ring = { -- gold ground ring, flat; two stacked, texture is faint
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, GOLD }, { 0.6, BODY }, { 1, BODY } },
			burst = 2,
			lifetime = 0.4,
			size = { { 0, 1 }, { 0.6, 4.2 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			flash = true,
			low = "skip",
		},
		glints = {
			kind = "emitter",
			texture = "star",
			color = { { 0, WHITE }, { 1, GOLD } },
			burst = 8,
			lifetime = { 0.4, 0.7 },
			size = { { 0, 0.4 }, { 0.4, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			speed = { 3, 10 },
			spread = 180,
			drag = 2,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "cone" },
		{ t = 0, layer = "coins" },
		{ t = 120, layer = "ring" },
		{ t = 150, layer = "glints" },
	},
}

return R07
