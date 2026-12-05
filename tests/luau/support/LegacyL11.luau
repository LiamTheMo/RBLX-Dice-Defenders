--!strict
-- L11 Vault (Legendary), particle-emitter style (R-044, A6_pro_vfx.md). Sources: sheet L11-vault.png, _RD/dice/L11/study.md
-- section 6 (+ R-005 moderation, R-017, A6 checklist). Dominant shape: the gold wedge bolt (attack) and the coin pop /
-- coin ring (interest, merge); secondary (sparks, glows, accent wheel) <= 40%. Hues: slate #3A4A5C (smoke / dark end only),
-- gold #FFD34D, glow #FFE9A0, plus a white core (2 hues + neutral). Colour over life: white -> #FFE9A0 -> #FFD34D -> slate.
-- Mesh layers: NONE (no neon mesh, no uploads). Hit has NO ring (sheet).
-- Moderation R-005: the floating accent wheel has exactly 3 spokes (never 4 equal arms), the rim is the only ring and it
-- is a plain dotted circle; coins are blank round dots (no glyph, no pile). No text beyond "+N" and "-N%".
-- Server truth only: the interest "+N" is the server payout marker Va (ctx.paid = ceil of 5% of the income earned in the
-- 2 s window, never a literal +5%); the Power Up tag text is built from the server discount (ctx.discount, 0.15), never a
-- literal -15%. Nothing here is gameplay: all cosmetic.
-- Choices the sheet leaves open (stated): attack flight = the server Flight stamp, fallback speed 70 studs/s (about 0.35 s
-- over a typical 24-stud shot); hit follow-through 220 ms (study); interest buff loop period 2.0 s (one swell per 2 s
-- interest window, so the glow breathes in step with the payout).
-- Phases (ms):
--  launch   anticipation 0-90 (gold motes gather), flare 70.
--  travel   wedge bolt: streak + glow + 3-4 spark specks (window = the flight).
--  impact   flash 0-60 (brightest), starburst + 8 sparks 0-220, glow 30-250, smoke 40-380 (dark layer under the glow).
--  proc     interest payout at the die: pop 0-120, coin burst 0-300, glints 40-400, "+N" label 150-750.
--  status   interest buff, held: soft under-glow breathing every 2.0 s + 3 sparkle stars; cancel when the die leaves.
--  tag      Power Up tag pulse 0-300 (glow + 3 tick lines + "-N%"), played at the button position.
--  merge    ring of 8 coins out to ~2.4 studs 0-600, gold ring, 6 sparks, flash 0-120 (<= 800).
--  accent   floating vault wheel, held: dotted rim turning 8 s/rev + hub glow + 3 unequal spokes of flowing motes.
-- Tiers: T2 (merge T1, accent T3); Low skips smoke/glow extras and halves sparks; reduced motion drops `spark` layers and
-- keeps flashes >= 0.4 transparent. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract (cosmetic only):
--  * travel / launch / impact: Dice.Play as for any die.
--  * proc: on the server interest marker {Va} -> Dice.Play("L11","proc",{cf = die top, dieSize = 4, paid = marker.Va});
--    MpFlight still owns the coin flight and the bar bubble.
--  * status: Dice.Play("L11","status",{cf = die centre, dieSize = 4}) while the die is owned; keep the handle, cancel on remove.
--  * tag: Dice.Play("L11","tag",{cf = Power Up button, dieSize = 4, discount = server powerUpDiscount}) on menu open.
--  * accent: Dice.Play("L11","accent",{cf = die top + 4.3, dieSize = 4}) held; cancel on remove.
-- Framework asks (fw_requests.md L11): per-layer yaw so the 3 spokes can sit at 120 degrees.

local WHITE = Color3.fromHex("FFFFFF")
local GOLD = Color3.fromHex("FFD34D")
local GLOW = Color3.fromHex("FFE9A0")
local SLATE = Color3.fromHex("3A4A5C")
local DARK = Color3.fromHex("1F2A36") -- smoke under the glow (bright-ground read, A6 section 4)

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.3, mid }, { 1, to } }
end

local L11 = {}

L11.id = "L11"
L11.name = "Vault"
L11.BUFF_PERIOD_S = 2.0 -- interest buff loop (chosen): one swell per 2 s interest window
L11.LABEL_MS = 600

-- Interest label from the server payout (marker Va, MP). nil = nothing to show.
function L11.interestText(paid: any): string?
	if type(paid) ~= "number" or paid <= 0 then
		return nil
	end
	return ("+%d"):format(math.floor(paid + 0.5))
end

-- Power Up tag label from the server discount fraction (0.15 -> "-15%").
function L11.discountText(discount: any): string?
	if type(discount) ~= "number" or discount <= 0 or discount >= 1 then
		return nil
	end
	return ("-%d%%"):format(math.floor(discount * 100 + 0.5))
end

-- Projectile: gold wedge bolt (pointed soft streak), glow, 3-4 spark specks. Flight is the window of every layer.
L11.travel = {
	speed = 70, -- fallback only (chosen); the server Flight stamp wins
	emitters = {
		{ -- wedge: stretched soft streak along the flight line, hottest element
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, GOLD, GOLD),
			rate = 30,
			lifetime = 0.1,
			size = { { 0, 1.2 }, { 0.5, 1.4 }, { 1, 0.3 } },
			transparency = { { 0, 0.05 }, { 0.7, 0.2 }, { 1, 1 } },
			squash = -0.85,
			orientation = "VelocityParallel",
			speed = 0.5,
			lockedToPart = true,
		},
		{ -- soft gold glow around the wedge
			kind = "emitter",
			texture = "implosion",
			color = fade(GLOW, GOLD, SLATE),
			rate = 16,
			lifetime = 0.22,
			size = { { 0, 1.6 }, { 1, 0.4 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- 3-4 spark specks shed behind the bolt (world space: they stay where the bolt was)
			kind = "emitter",
			texture = "sparkles",
			color = fade(GLOW, GOLD, SLATE),
			rate = 18,
			lifetime = 0.2,
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 20,
			spark = true,
			low = "halve",
		},
	},
	core = { color = GOLD, size = 0.4 }, -- fallback only
}

-- Launch: anticipation 0-90 ms gather, then a small gold flare.
L11.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(GLOW, GOLD, SLATE),
			burst = 6,
			lifetime = 0.09,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			speed = { 4, 8 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			lightEmission = 1,
			spark = true,
			low = "skip",
		},
		flare = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, GOLD, SLATE),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.3 }, { 1, 0.6 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Hit: white-gold starburst (8 sparks), soft glow, dark smoke under it. No ring (sheet).
L11.impact = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, GLOW),
			burst = 2,
			lifetime = 0.06,
			size = { { 0, 1.2 }, { 0.5, 3.0 }, { 1, 2.0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		burst = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GOLD, SLATE),
			burst = 8,
			lifetime = { 0.12, 0.22 },
			size = { { 0, 0.55 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 14, 24 },
			spread = 180,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, GLOW, GOLD),
			burst = 1,
			lifetime = 0.22,
			size = { { 0, 1.0 }, { 0.4, 2.2 }, { 1, 2.4 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		smoke = {
			kind = "emitter",
			texture = "darkSmoke",
			color = DARK,
			burst = 1,
			lifetime = 0.34,
			size = { { 0, 0.8 }, { 0.5, 2.0 }, { 1, 2.4 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "burst" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "smoke" },
	},
}

-- Interest payout at the die (server marker): pop, blank coin burst, glints, "+N" from the server payout.
L11.proc = {
	layers = {
		pop = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, GLOW, GOLD),
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 1.2 }, { 0.5, 2.6 }, { 1, 2.8 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			flash = true,
		},
		coins = { -- blank round dots, a few flying up and out toward the meter
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, GOLD, GOLD),
			burst = 5,
			lifetime = { 0.2, 0.3 },
			size = { { 0, 0.5 }, { 1, 0.1 } },
			transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
			speed = { 8, 14 },
			spread = 50,
			drag = 3,
			squash = 0.4,
			spark = true,
			low = "halve",
		},
		glint = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GLOW, GOLD),
			burst = 5,
			lifetime = { 0.25, 0.4 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 3, 7 },
			spread = 90,
			drag = 2,
			spark = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = L11.LABEL_MS,
			color = GLOW,
			format = function(ctx: any): string?
				return L11.interestText(ctx.paid)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "pop" },
		{ t = 0, layer = "coins" },
		{ t = 40, layer = "glint" },
		{ t = 150, layer = "label" },
	},
}

-- Interest buff (held): soft under-glow that breathes once per BUFF_PERIOD_S plus 3 sparkle stars drifting around the
-- die. Cancel when the die is removed (10 s safety stop).
L11.status = {
	layers = {
		under = { -- one particle per period, fading in and out: a seamless slow breath
			kind = "emitter",
			texture = "implosion",
			color = fade(GLOW, GOLD, GOLD),
			rate = 1 / L11.BUFF_PERIOD_S,
			window = { 0, 1 },
			hold = true,
			lifetime = L11.BUFF_PERIOD_S,
			size = { { 0, 2.0 }, { 0.5, 3.0 }, { 1, 2.0 } },
			transparency = { { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } },
			speed = 0.01,
			lightEmission = 0.8,
			lockedToPart = true,
			low = "skip",
		},
		stars = { -- about 3 live at once: 2.5/s x 1.2 s
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GLOW, GOLD),
			rate = 2.5,
			window = { 0, 1 },
			hold = true,
			lifetime = 1.2,
			size = { { 0, 0.15 }, { 0.4, 0.55 }, { 1, 0 } },
			transparency = { { 0, 1 }, { 0.25, 0.2 }, { 0.8, 0.4 }, { 1, 1 } },
			speed = { 1.2, 2.2 },
			spread = 60,
			rotation = { 0, 360 },
			rotSpeed = { -40, 40 },
			accel = Vector3.new(0, 0.4, 0),
			lockedToPart = true,
			spark = true,
			low = "halve",
		},
	},
	timeline = { { t = 0, layer = "under" }, { t = 60, layer = "stars" } },
}

-- Power Up tag pulse (UI anchor, 300 ms): gold glow swell + 3 tick lines fanning up-right; the "-N%" label is built from
-- the server discount. The tag's red-orange is HUD art, not repeated here (keeps the 2-hue palette).
L11.tag = {
	layers = {
		pulse = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, GLOW, GOLD),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.8 }, { 0.35, 1.6 }, { 1, 1.2 } },
			transparency = { { 0, 0.4 }, { 0.35, 0.55 }, { 1, 1 } },
			flash = true,
		},
		ticks = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, GOLD, GOLD),
			burst = 3,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 6, 9 },
			spread = 35,
			drag = 4,
			squash = -0.9,
			orientation = "VelocityParallel",
			spark = true,
		},
		label = {
			kind = "text",
			dur = 500,
			color = WHITE,
			format = function(ctx: any): string?
				return L11.discountText(ctx.discount)
			end,
		},
	},
	timeline = { { t = 0, layer = "pulse" }, { t = 0, layer = "ticks" }, { t = 30, layer = "label" } },
}

-- Merge (T1, 600 ms + fade): 8 blank coins burst out to about 2.4 studs, a gold ring, 6 sparks, white flash.
L11.merge = {
	layers = {
		coins = { -- speed 12, drag 4: about 2.7 studs travelled over 0.6 s
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, GOLD, GOLD),
			burst = 8,
			lifetime = 0.6,
			size = { { 0, 0.45 }, { 0.7, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			speed = 12,
			drag = 4,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			squash = 0.35,
			lightEmission = 0.7,
		},
		ring = { -- soft gold ground ring (flat); the texture is faint, so two stacked bursts
			kind = "emitter",
			texture = "shockwave",
			color = fade(GLOW, GOLD, SLATE),
			burst = 2,
			lifetime = 0.5,
			size = { { 0, 0.8 }, { 0.6, 5.0 }, { 1, 6.0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, GLOW, GOLD),
			burst = 6,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 6, 12 },
			spread = 180,
			drag = 3,
			spark = true,
			low = "halve",
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, GLOW),
			burst = 2,
			lifetime = 0.09,
			size = { { 0, 1.4 }, { 0.5, 3.6 }, { 1, 2.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "ring" },
		{ t = 30, layer = "coins" },
		{ t = 60, layer = "sparks" },
		{ t = 120, layer = "flash" },
	},
}

-- Floating vault wheel (held, T3): dotted rim turning 8 s/rev, hub glow, and exactly 3 spokes of flowing motes in unequal
-- lengths (R-005: never 4 equal arms). Emission faces Front / Left / Right of the cf, so today the arms sit 90 degrees
-- apart (a T-shaped junction, not a cross); true 120 degrees needs a per-layer yaw (fw_requests L11).
local function spoke(dir: string, speed: number): { [string]: any }
	return {
		kind = "emitter",
		texture = "dot",
		color = fade(WHITE, GLOW, GOLD),
		rate = 14,
		window = { 0, 1 },
		hold = true,
		lifetime = 0.3,
		size = { { 0, 0.22 }, { 0.6, 0.18 }, { 1, 0 } },
		transparency = { { 0, 0.4 }, { 0.2, 0.15 }, { 0.8, 0.4 }, { 1, 1 } },
		speed = speed,
		spread = 0,
		emissionDirection = dir,
		orientation = "VelocityParallel",
		squash = -0.6,
		lightEmission = 0.6,
		lockedToPart = true,
		low = "halve",
	}
end

L11.accent = {
	layers = {
		rim = {
			kind = "emitter",
			texture = "vortex",
			color = fade(GLOW, GOLD, GOLD),
			rate = 1,
			window = { 0, 1 },
			hold = true,
			lifetime = 2.0,
			size = { { 0, 2.2 }, { 1, 2.2 } },
			transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
			speed = 0.01,
			rotSpeed = 45, -- 8 s per revolution
			orientation = "VelocityPerpendicular",
			lightEmission = 0.8,
			lockedToPart = true,
		},
		hub = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, GLOW, GOLD),
			rate = 1,
			window = { 0, 1 },
			hold = true,
			lifetime = 2.0,
			size = { { 0, 0.5 }, { 0.5, 0.8 }, { 1, 0.5 } },
			transparency = { { 0, 1 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = 0.01,
			lockedToPart = true,
		},
		armA = spoke("Front", 3.6),
		armB = spoke("Left", 3.0),
		armC = spoke("Right", 2.4),
	},
	timeline = {
		{ t = 0, layer = "rim" },
		{ t = 0, layer = "hub" },
		{ t = 40, layer = "armA" },
		{ t = 40, layer = "armB" },
		{ t = 40, layer = "armC" },
	},
}

return L11
