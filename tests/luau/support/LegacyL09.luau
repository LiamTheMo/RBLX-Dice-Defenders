--!strict
-- L09 Nexus (Legendary), particle-emitter style (R-044, A6_pro_vfx.md). Sources: sheet L09-nexus.png, _RD/dice/L09/study.md
-- section 6 (+ rulings R-017/R-026, STUDY_ERRATA: pips/gems/glow #21F2FD). Mesh layers: NONE (no neon meshes anywhere).
-- Beams (kind "beam") are the web strands: an emitter cannot join two moving enemies. Everything else is ParticleEmitter,
-- Highlight (LINKED outline) or text. Hues: glow/strands #21F2FD, snake #28ABFB, body #1B4FA0 + neutral pale #D9E6FF/white
-- (3 hues + neutral). Colour over life: white -> #21F2FD -> #28ABFB -> #1B4FA0. Dominant shape: the closed hexagonal 6-ring
-- of strands. NEVER chords, alternate-vertex lines or a star polygon: L09.edges(n) only joins member i to member i+1 and
-- the last back to the first (spec asserts it). Secondary (node flares, aura, sparks) <= 40% of its area.
-- Timings (ms): link forms 300, ripple 150 per strand starting 300 after the link formed (formation shots only; an
-- existing web ripples at hit time), re-link 250, fade/unlink 250, merge flash 350. Phases: anticipation = launch gather
-- 0-70; impact = head flash 0-70 (brightest) + star 0-130 + glow 30-330 + sparks/smoke follow-through; one-shots < 1.2 s,
-- merge <= 1.8 s. Tier T2 (merge T1). Low: gather, bloom, smoke, aura rim, trail skipped, sparks halved; reduced motion
-- drops `spark` layers and keeps glows >= 0.4.
-- Server truth only: the ripple popup is the server share, 0.15 + 0.01 per class from 7, halved on Brutes (server
-- bruteShare), never on Bosses (Bosses are not linked). Callers pass ctx.share = L09.shareFraction(...); no literal percent
-- lives here. Boss bounce is sparks only (the red X / dashed pink line is an owner decision, study delta 7).
-- Caller contract (all cosmetic; ids Nx = web changed, Nr = relay):
--  * travel / launch / impact: Dice.Play as for any die (impact ctx.enemy for the highlight).
--  * Nx (web formed, members m1..mN, N <= 6): "aura" once with ctx.cf = web centroid on the ground, KEEP the handle and
--    cancel it on expire / re-form. Per enemy "status" (ctx.enemy = part, ctx.cf = its ground point), KEEP the handle;
--    the highlight lives 2 s (engine layer cap), so replay "status" every <= 1.8 s while linked. Per edge in L09.edges(N)
--    play "form" (ctx.from/to = the two parts, ctx.cf = the `to` node), or "formThin" when `to` is a Brute. Beams live 2 s:
--    refresh with ageMs = 300 while the web lives. The first ripple is scheduled with L09.rippleSchedule(N, true).
--  * Nr (relay): for each scheduled edge "ripple" with from/to, cf = `to` node, share = L09.shareFraction(...).
--  * member dies / strand breaks: cancel its status handle, play "unlink" on that enemy and "fade" per edge; the new link
--    plays "relink" (250 ms grow) after the server's re-pick.
--  * shot on a Boss: "bounce" at the hit point.
-- Needs Studio for: look, aura plate read, beam colour on bright ground, highlight pulse, phone and reduced-motion read.

local CYAN = Color3.fromHex("21F2FD")
local SNAKE = Color3.fromHex("28ABFB")
local BODY = Color3.fromHex("1B4FA0")
local PALE = Color3.fromHex("D9E6FF")
local WHITE = Color3.fromHex("FFFFFF")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.3, mid }, { 1, to } }
end

local L09 = {}

L09.id = "L09"
L09.name = "Nexus"

L09.LINK_MS = 300
L09.RIPPLE_STEP_MS = 150
L09.RIPPLE_DELAY_MS = 300
L09.RELINK_MS = 250
L09.FADE_MS = 250
L09.MAX_LINKS = 6
L09.BEAM_MS = 2000 -- one beam layer's life (engine cap); the caller refreshes while the web lives

-- Server share rules: base + 0.01 per class from 7 (class 7 = one step), the Brute multiplier from the server config.
function L09.shareFraction(base: number, class: number, bruteMult: number?): number
	return (base + 0.01 * math.max(class - 6, 0)) * (bruteMult or 1)
end

function L09.shouldRipple(share: any, isBoss: any): boolean
	return type(share) == "number" and share > 0 and not isBoss
end

function L09.shareText(share: number?): string?
	if type(share) ~= "number" or share <= 0 then
		return nil
	end
	return ("%d%%"):format(math.floor(share * 100 + 0.5))
end

-- Strands of a web: a closed ring joining neighbours only (2 members = one strand, 6 = hexagon). Index pairs.
function L09.edges(members: number): { { number } }
	local n = math.min(members, L09.MAX_LINKS)
	if n == 2 then
		return { { 1, 2 } }
	end
	local out = {}
	if n >= 3 then
		for i = 1, n do
			out[i] = { i, i % n + 1 }
		end
	end
	return out
end

-- Ripple order: one strand every 150 ms round the ring, delayed 300 ms when the link has just formed.
function L09.rippleSchedule(members: number, formation: boolean): { { edge: number, t: number } }
	local out = {}
	local start = if formation then L09.RIPPLE_DELAY_MS else 0
	for i in L09.edges(members) do
		out[i] = { edge = i, t = start + (i - 1) * L09.RIPPLE_STEP_MS }
	end
	return out
end

-- Projectile: bright head + soft glow, the beam body is a short tracer (no separate trail on the sheet).
L09.travel = {
	speed = 120, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- bright head
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, PALE, CYAN),
			rate = 30,
			lifetime = 0.1,
			size = { { 0, 0.6 }, { 1, 0.2 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			lightEmission = 1,
			lockedToPart = true,
		},
		{ -- soft glow
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, CYAN, BODY),
			rate = 18,
			lifetime = 0.25,
			size = { { 0, 1.6 }, { 1, 0.4 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- beam body: stretched streaks left in the world
			kind = "emitter",
			texture = "dot",
			color = fade(CYAN, SNAKE, BODY),
			rate = 40,
			lifetime = 0.18,
			size = { { 0, 0.34 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 12,
			squash = -0.8,
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
	},
	core = { color = PALE, size = 0.45 }, -- fallback only
}

-- Launch: anticipation 0-70 ms (nodes gather onto the die), then a small cyan flare.
L09.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, CYAN, SNAKE),
			burst = 6,
			lifetime = 0.09,
			size = { { 0, 0.28 }, { 1, 0 } },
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
			color = fade(WHITE, CYAN, SNAKE),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.2 }, { 1, 0.5 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Hit: bright head flare at 0 (brightest, 70 ms), 4-point star, glow +30, dark body-blue smoke under it, sparks. No ring.
L09.impact = {
	layers = {
		hit = {
			kind = "highlight",
			color = CYAN,
			dur = 90,
			flash = true,
			fill = { { 0, 0.55 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		head = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, PALE, CYAN),
			burst = 1,
			lifetime = 0.07,
			size = { { 0, 0.7 }, { 0.3, 1.8 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		star = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, SNAKE),
			burst = 1,
			lifetime = 0.13,
			size = { { 0, 0.8 }, { 0.5, 2.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
			rotation = { 0, 90 },
			flash = true,
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, CYAN, BODY),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.8 }, { 0.4, 2.4 }, { 1, 2.8 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, CYAN, SNAKE),
			burst = 8,
			lifetime = { 0.15, 0.3 },
			size = { { 0, 0.34 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 14, 24 },
			spread = 180,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		smoke = { -- dark layer under the glow: bright-ground safe (A6 section 4)
			kind = "emitter",
			texture = "darkSmoke",
			color = Color3.fromHex("0F2D5C"),
			burst = 1,
			lifetime = 0.35,
			size = { { 0, 0.8 }, { 0.5, 2.0 }, { 1, 2.4 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "hit" },
		{ t = 0, layer = "head" },
		{ t = 0, layer = "star" },
		{ t = 20, layer = "sparks" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "smoke" },
	},
}

-- One strand between two members (ctx.from / ctx.to parts), growing over growMs then held for BEAM_MS. widthScale thins
-- it (Brutes). White core on a cyan edge on a wide snake-blue bloom; node flare at the `to` node (ctx.cf).
local function strandPhase(growMs: number, widthScale: number)
	local function w(edge: number): { { number } }
		return {
			{ 0, 0.02 * widthScale },
			{ growMs * 0.4, edge * 0.8 * widthScale },
			{ growMs, edge * widthScale },
			{ L09.BEAM_MS, edge * widthScale },
		}
	end
	return {
		layers = {
			bloom = {
				kind = "beam",
				dur = L09.BEAM_MS,
				color = SNAKE,
				width = w(0.7),
				lightEmission = 1,
				transparency = 0.65,
				low = "skip",
			},
			edge = {
				kind = "beam",
				dur = L09.BEAM_MS,
				color = CYAN,
				width = w(0.3),
				lightEmission = 1,
				transparency = 0.15,
			},
			core = {
				kind = "beam",
				dur = L09.BEAM_MS,
				color = PALE,
				width = w(0.12),
				lightEmission = 1,
				transparency = 0,
			},
			node = { -- node pops with a small overshoot (backOut-like keys)
				kind = "emitter",
				texture = "dot",
				color = fade(WHITE, PALE, CYAN),
				burst = 1,
				lifetime = growMs / 1000 * 0.7,
				size = { { 0, 0.1 }, { 0.6, 0.55 }, { 0.8, 0.45 }, { 1, 0 } },
				transparency = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
				lightEmission = 1,
				flash = true,
			},
			flare = {
				kind = "emitter",
				texture = "sparkles",
				color = fade(WHITE, CYAN, SNAKE),
				burst = 2,
				lifetime = { 0.15, 0.25 },
				size = { { 0, 0.3 }, { 0.5, 0.8 }, { 1, 0 } },
				transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
				rotation = { 0, 90 },
				spark = true,
				low = "halve",
			},
		},
		timeline = {
			{ t = 0, layer = "bloom" },
			{ t = 0, layer = "edge" },
			{ t = 0, layer = "core" },
			{ t = growMs * 0.4, layer = "node" },
			{ t = growMs * 0.4 + 30, layer = "flare" },
		},
	}
end

L09.form = strandPhase(L09.LINK_MS, 1)
L09.formThin = strandPhase(L09.LINK_MS, 0.5) -- Brute: lighter strand (server bruteShare)
L09.relink = strandPhase(L09.RELINK_MS, 1)

-- Ripple on one strand (150 ms): width triangle 0.30 -> 0.72 -> 0.30 with a pale beam over the cyan one (colour lerp),
-- a head flare at the receiving node and the share popup (server value only).
L09.ripple = {
	layers = {
		pulse = {
			kind = "beam",
			dur = L09.RIPPLE_STEP_MS,
			color = CYAN,
			width = { { 0, 0.3 }, { L09.RIPPLE_STEP_MS / 2, 0.72 }, { L09.RIPPLE_STEP_MS, 0.3 } },
			lightEmission = 1,
			transparency = 0.1,
		},
		lerp = {
			kind = "beam",
			dur = L09.RIPPLE_STEP_MS,
			color = PALE,
			width = { { 0, 0.12 }, { L09.RIPPLE_STEP_MS / 2, 0.3 }, { L09.RIPPLE_STEP_MS, 0.12 } },
			lightEmission = 1,
			transparency = 0,
		},
		head = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, PALE, CYAN),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.4 }, { 0.4, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			rotation = { 0, 90 },
			flash = true,
		},
		label = {
			kind = "text",
			dur = 600,
			color = CYAN,
			format = function(ctx: any): string?
				return L09.shareText(ctx.share)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "pulse" },
		{ t = 0, layer = "lerp" },
		{ t = 0, layer = "head" },
		{ t = 60, layer = "label" },
	},
}

-- Strand break (250 ms): the strand thins out and goes pale-blue; motes at the node. Plays on expire and on a death.
L09.fade = {
	layers = {
		strand = {
			kind = "beam",
			dur = L09.FADE_MS,
			color = SNAKE,
			width = { { 0, 0.3 }, { L09.FADE_MS, 0.02 } },
			lightEmission = 0.6,
			transparency = 0.3,
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, SNAKE, BODY),
			burst = 4,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 180,
			lightEmission = 0.4,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "strand" }, { t = 0, layer = "motes" } },
}

-- Ground aura (hold, caller cancels): soft additive disc under the web + thin rim, a few motes rising. ctx.cf = centroid.
L09.aura = {
	layers = {
		plate = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CYAN, SNAKE, BODY),
			rate = 3,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 5 }, { 0.5, 5.6 }, { 1, 5 } },
			transparency = { { 0, 1 }, { 0.2, 0.7 }, { 0.8, 0.75 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 0.8,
			lockedToPart = true,
			low = "halve",
		},
		rim = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(PALE, CYAN, CYAN),
			rate = 3,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 5.2 }, { 1, 5.6 } },
			transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			lockedToPart = true,
			low = "skip",
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, CYAN, SNAKE),
			rate = 4,
			window = { 0, 1 },
			hold = true,
			lifetime = 1.0,
			size = { { 0, 0.22 }, { 0.5, 0.3 }, { 1, 0 } },
			transparency = { { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.5 }, { 1, 1 } },
			speed = { 0.8, 1.6 },
			spread = 25,
			lightEmission = 1,
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "plate" }, { t = 0, layer = "rim" }, { t = 40, layer = "motes" } },
}

-- LINKED status on one enemy (ctx.enemy): soft pulsing cyan outline (client-only Highlight, 2 s per play, replay while
-- linked) and a node mote that rides the enemy (hold, caller cancels on unlink).
local function pulse(): { { number } }
	local keys = {}
	for i = 0, 8 do
		table.insert(keys, { i * 250, if i % 2 == 0 then 0.55 else 0.8 })
	end
	return keys
end

L09.status = {
	layers = {
		outline = {
			kind = "highlight",
			color = CYAN,
			outlineColor = PALE,
			dur = 2000,
			flash = true,
			fill = pulse(),
			outline = { { 0, 0.15 }, { 500, 0.4 }, { 1000, 0.15 }, { 1500, 0.4 }, { 2000, 0.15 } },
			low = "skip",
		},
		node = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, PALE, CYAN),
			rate = 3,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.7,
			size = { { 0, 0.3 }, { 0.5, 0.55 }, { 1, 0.3 } },
			transparency = { { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.3 }, { 1, 1 } },
			speed = 0.01,
			lightEmission = 1,
			lockedToPart = true,
		},
	},
	timeline = { { t = 0, layer = "outline" }, { t = 0, layer = "node" } },
}

-- Unlink (250 ms): the outline fades out after the caller cancelled the status handle.
L09.unlink = {
	layers = {
		outline = {
			kind = "highlight",
			color = CYAN,
			outlineColor = PALE,
			dur = L09.FADE_MS,
			flash = true,
			fill = { { 0, 0.6 }, { L09.FADE_MS, 1 } },
			outline = { { 0, 0.2 }, { L09.FADE_MS, 1 } },
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "outline" } },
}

-- Boss exclusion: the strand bounces off. Sparks and a short pale puff only (no X / dashed line: owner decision).
L09.bounce = {
	layers = {
		sparks = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, CYAN, SNAKE),
			burst = 5,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.28 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 8, 16 },
			spread = 60,
			drag = 5,
			squash = -0.8,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		puff = {
			kind = "emitter",
			texture = "implosion",
			color = fade(PALE, SNAKE, BODY),
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.4 }, { 0.4, 1.2 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "puff" }, { t = 20, layer = "sparks" } },
}

-- Merge (web flash, T1, 350 ms main + tail): bright glow, flat ring expanding to ~r 2.8, six node orbs fanning out round
-- the die (Disc surface burst; hex positions are approximate, the ring of strands is not drawn), sparks, flash.
L09.merge = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(PALE, CYAN, SNAKE),
			burst = 6,
			lifetime = 0.1,
			size = { { 0, 0.28 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			speed = { 6, 10 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			lightEmission = 1,
			spark = true,
			low = "skip",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, CYAN, BODY),
			burst = 2,
			lifetime = 0.5,
			size = { { 0, 1.5 }, { 0.4, 4.0 }, { 1, 2.5 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
		ring = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(PALE, CYAN, SNAKE),
			burst = 2,
			lifetime = 0.35,
			size = { { 0, 0.5 }, { 0.6, 5.2 }, { 1, 5.6 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			low = "halve",
		},
		nodes = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, PALE, CYAN),
			burst = 6,
			lifetime = 0.35,
			size = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
			speed = { 8, 11 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			lightEmission = 1,
			low = "halve",
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, BODY),
			burst = 10,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 6, 14 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			spark = true,
			low = "halve",
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, CYAN),
			burst = 2,
			lifetime = 0.09,
			size = { { 0, 1.4 }, { 0.5, 3.6 }, { 1, 2.6 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 90 },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 80, layer = "glow" },
		{ t = 100, layer = "ring" },
		{ t = 110, layer = "nodes" },
		{ t = 130, layer = "sparks" },
		{ t = 150, layer = "flash" },
	},
}

return L09
