--!strict
-- E13 Mint (Epic), particle-emitter style (R-044, A6_pro_vfx.md). Sources: sheet E13-mint.png, _RD/dice/E13/study.md
-- section 6 (+ R-017/R-020/R-022). Dominant shape: the mint timer ring on the die top and the coin pop (proc); secondary
-- (hit starburst, projectile streak, merge rays) <= 40%. Hues: green #2E8B57 / coin yellow #F4D35E / mint #A8F0B8, the
-- projectile coin in bright green #34F727 (sheet sample, finding 4) + neutral white core (3 hues + neutral).
-- Colour over life: white -> mint/yellow -> #2E8B57. Mesh layers: NONE. Hit has NO ground ring (sheet).
-- Timer ring: narrow-gap mint arcs, no spokes (moderation preflight). Emitters cannot cut 4 gaps, so the ring is one soft
-- "vortex" ring quad with NO radial layers at all; the fill is a stream of mint motes drawn in toward the die (rate tween
-- 0 -> full over the server period). A per-layer arc offset would give true arcs (fw_requests E13).
-- Server truth only: the period comes from the server (E13.periodSeconds: 10 s, 9 at class 11, 8 at class 15, never a
-- sheet literal); the "+MP" amount is the server payout marker's Mp (ctx.mp), never a literal 10.
-- Timings: pop 150 ms, coin burst after it, label 600 ms (study s6); phases (ms): launch gather 0-90 (anticipation), hit
-- flash 0-60 (brightest) + starburst 0-250 (follow-through), pop flash 0-70 + coins 0-300, merge <= 800.
-- Tier T2 (merge T1). Low: gather, glow, smoke skipped, sparks halved; reduced motion drops `spark` layers, keeps flashes.
-- Caller contract (cosmetic only):
--  * travel / launch / impact: Dice.Play as for any die.
--  * proc: on the server payout marker {Mp, MintAt} play Dice.Play("E13","proc",{cf=dieCf, dieSize=edge, mp=marker.Mp});
--    MintHud still owns the coin flight and the meter tag.
--  * status (timer): Loop.run(E13.statusPhase(E13.periodSeconds(class)), {cf=dieCf, dieSize=edge}) after each payout and
--    at spawn, keep the handle, cancel on the next payout; paused extra Mints (rank > 3) play nothing.
-- Needs Studio for: look, ring read on the top face, bright ground.

local BASE = Color3.fromHex("2E8B57")
local COIN = Color3.fromHex("F4D35E")
local MINT = Color3.fromHex("A8F0B8")
local LIME = Color3.fromHex("34F727") -- projectile coin (sheet sample)
local WHITE = Color3.fromHex("FFFFFF")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local E13 = {}

E13.id = "E13"
E13.name = "Mint"
E13.POP_MS = 150
E13.LABEL_MS = 600

-- Server period (DiceClasses E13: every 10, 9 at class 11, 8 at class 15).
function E13.periodSeconds(class: number): number
	if class >= 15 then
		return 8
	elseif class >= 11 then
		return 9
	end
	return 10
end

function E13.mpText(mp: any): string?
	if type(mp) ~= "number" or mp <= 0 then
		return nil
	end
	return ("+%d MP"):format(math.floor(mp + 0.5))
end

-- Projectile: bright green coin (flat pill, tumbling squash) + soft glow + short green streak.
E13.travel = {
	speed = 100, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- coin: near-white centre fading to bright green
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, LIME, BASE),
			rate = 28,
			lifetime = 0.1,
			size = { { 0, 0.8 }, { 1, 0.3 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			squash = 0.5,
			rotation = { 0, 360 },
			lockedToPart = true,
		},
		{ -- soft green glow
			kind = "emitter",
			texture = "implosion",
			color = fade(MINT, LIME, BASE),
			rate = 16,
			lifetime = 0.22,
			size = { { 0, 1.5 }, { 1, 0.4 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- streak tail, mint to dark green
			kind = "emitter",
			texture = "sparkles",
			color = fade(LIME, MINT, BASE),
			rate = 36,
			lifetime = 0.2,
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 15,
			spark = true,
			low = "halve",
		},
	},
	core = { color = LIME, size = 0.4 }, -- fallback only
}

-- Launch: anticipation 0-90 ms inward gather, then a small green flare.
E13.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(MINT, LIME, BASE),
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
			color = fade(WHITE, LIME, BASE),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.3 }, { 1, 0.6 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Hit: white-yellow starburst of spikes (5-7 on the sheet), glow +30, dark green smoke under it. No ground ring.
E13.impact = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, COIN),
			burst = 2,
			lifetime = 0.07,
			size = { { 0, 1.0 }, { 0.5, 2.6 }, { 1, 1.8 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		spikes = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, COIN, BASE),
			burst = 7,
			lifetime = { 0.12, 0.25 },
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
			color = fade(WHITE, COIN, BASE),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.0 }, { 0.4, 2.6 }, { 1, 3.0 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		smoke = { -- dark layer under the glow so the burst reads on bright ground (A6 section 4)
			kind = "emitter",
			texture = "darkSmoke",
			color = Color3.fromHex("14402A"),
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
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "spikes" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "smoke" },
	},
}

-- Payout (server marker): die pops 150 ms with a top glow, coins burst out; "+MP" rises with the server Mp.
E13.proc = {
	layers = {
		pop = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, MINT, BASE),
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 1.5 }, { 0.5, 3.4 }, { 1, 3.8 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			flash = true,
		},
		coins = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, COIN, COIN),
			burst = 6,
			lifetime = { 0.2, 0.3 },
			size = { { 0, 0.55 }, { 1, 0.1 } },
			transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
			speed = { 8, 14 },
			spread = 60,
			drag = 3,
			squash = 0.4,
			spark = true,
			low = "halve",
		},
		glint = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, COIN, BASE),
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
			dur = E13.LABEL_MS,
			color = MINT,
			format = function(ctx: any): string?
				return E13.mpText(ctx.mp)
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

-- Timer on the die top: a mint ring (held) and a fill stream drawing in toward the die whose rate climbs over the server
-- period (seconds). Hold layers; the caller cancels at the next payout (10 s safety stop = longest period).
function E13.statusPhase(periodS: number)
	local p = math.clamp(periodS, 1, 10)
	return {
		layers = {
			ring = {
				kind = "emitter",
				texture = "vortex",
				color = fade(MINT, MINT, BASE),
				rate = 3,
				window = { 0, p },
				hold = true,
				lifetime = 0.7,
				size = { { 0, 3.0 }, { 1, 3.0 } },
				transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 0.8,
				lockedToPart = true,
			},
			fill = {
				kind = "emitter",
				texture = "dot",
				color = fade(WHITE, MINT, BASE),
				rate = 2,
				window = { 0, p },
				hold = true,
				lifetime = 0.35,
				size = { { 0, 0.22 }, { 1, 0 } },
				transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				speed = { 2, 4 },
				shape = "Disc",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				lightEmission = 1,
				lockedToPart = true,
				tween = { Rate = { { 0, 2 }, { p, 30 } } },
				spark = true,
				low = "halve",
			},
		},
		timeline = { { t = 0, layer = "ring" }, { t = 40, layer = "fill" } },
	}
end

E13.status = E13.statusPhase(E13.periodSeconds(0))

-- Merge (mint stamp, T1, ~0.8 s): green glow, outward ray burst, one gold diagonal slash (a single streak), flash.
E13.merge = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(MINT, LIME, BASE),
			burst = 2,
			lifetime = 0.6,
			size = { { 0, 1.5 }, { 0.4, 4.0 }, { 1, 2.0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
		rays = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, MINT, BASE),
			burst = 14,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 8, 14 },
			drag = 3,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		slash = { -- the single gold diagonal stamp mark
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, COIN, COIN),
			burst = 1,
			lifetime = 0.35,
			size = { { 0, 0.5 }, { 0.3, 3.2 }, { 1, 2.4 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			rotation = 45,
			squash = -0.9,
			flash = true,
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, MINT),
			burst = 2,
			lifetime = 0.09,
			size = { { 0, 1.6 }, { 0.5, 4.0 }, { 1, 3.0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 40, layer = "rays" },
		{ t = 90, layer = "slash" },
		{ t = 120, layer = "flash" },
	},
}

return E13
