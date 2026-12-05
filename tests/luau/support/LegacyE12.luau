--!strict
-- E12 Tether (Epic), particle-emitter style (R-044, A6_pro_vfx.md). Sources: sheet E12-tether.png, _RD/dice/E12/study.md
-- section 6 (+ rulings R-009/R-012/R-017/R-020). Dominant shape: the thin cyan thread (white core, wide additive bloom)
-- between enemies; secondary (hit starburst, marks, chevrons) <= 40%. Hues #1E6F8F base / #BFE9FF soft / #4DD2FF bright
-- + neutral white core + grey-white for a dying thread (3 hues + neutral). Colour over life: white -> #4DD2FF -> #1E6F8F.
-- Mesh layers: NONE. Beams (kind "beam") are the threads: an emitter cannot link two moving enemies. Hit has NO ground ring
-- (sheet). Hex ground plate is not buildable from built-in textures: it is a flat soft plate + faint ring (fw_requests E12).
-- Timings (brief): form 200 ms, pulse 120 ms, fade 200 ms, repick 200 ms. Phases (ms): launch gather 0-90 (anticipation),
-- impact flash 0-70 (brightest, 1-3 frames) + starburst 0-250 + glow 30; form = thread grows 0-200 with node sparks;
-- pulse = beam x1.7 for 120 + chevron row + label; fade = 200; merge weave 0-900 (<= 1.8 s). Low: gather, bloom, smoke,
-- highlight skipped, sparks halved; reduced motion drops `spark` layers, keeps glows >= 0.4. Tier T2 (merge T1).
-- Server truth only (R-009): the pulse text is the server share. Server Epics.OnHit pays floor(amount * share), share =
-- 0.30 + 0.01 per class step, HALVED on Brutes, never on Bosses (Bosses are never members). The client passes
-- ctx.share = that effective fraction (E12.shareFraction); no literal 30% anywhere. Sets may have 2 members (ONE thread).
-- Caller contract (all cosmetic, needs only fields the client already gets: Tt set formed, Sh pairs):
--  * travel / launch / impact: Dice.Play as for any die (impact ctx.enemy for the highlight).
--  * Tt (set formed with member parts m1..mN, N = 2 or 3): for each member Dice.Play("E12","status",{cf=ground point,
--    enemy=part}) and KEEP the handle (marks are hold layers, 10 s safety stop); for each edge in E12.edges(N) play
--    "form" with ctx.from/ctx.to = the two parts, ctx.cf = their midpoint. A beam lives 2 s: refresh with ageMs = 200
--    while the set lives (idle expiry is 3 s after the last record).
--  * Sh pair (id paid): play "pulse" with from/to parts, cf = CFrame.lookAt(fromPos, toPos) at the source, share =
--    E12.shareFraction(...); skip when E12.shouldPulse is false.
--  * member dies/leaves reach: cancel its mark handles and the edge handles, play "fade" per edge (cf = midpoint), wait
--    E12.REPICK_MS, then the re-formed set plays "form" again.
-- Needs Studio for: look, chevron direction (emission Front along cf), ring-above-stem read, bright ground.

local BASE = Color3.fromHex("1E6F8F")
local SOFT = Color3.fromHex("BFE9FF")
local BRIGHT = Color3.fromHex("4DD2FF")
local WHITE = Color3.fromHex("FFFFFF")
local GREY = Color3.fromHex("B0B8C0") -- dying thread / mark (study s2, inferred)

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local E12 = {}

E12.id = "E12"
E12.name = "Tether"

E12.FORM_MS = 200
E12.PULSE_MS = 120
E12.FADE_MS = 200
E12.REPICK_MS = 200
E12.BEAM_MS = 2000 -- one beam layer's life; the caller refreshes while the set lives

-- Server share rules (Epics.OnHit): base 0.30 + 0.01 per class step, half on Brutes. The caller reads base and class
-- step from the server config; nothing here is a literal share.
function E12.shareFraction(base: number, classStep: number, isBrute: boolean): number
	local share = base + 0.01 * math.max(classStep, 0)
	return if isBrute then share * 0.5 else share
end

-- Bosses are never set members; a pulse needs a positive server share.
function E12.shouldPulse(share: any, isBoss: any): boolean
	return type(share) == "number" and share > 0 and not isBoss
end

function E12.pulseText(share: number?): string?
	if type(share) ~= "number" or share <= 0 then
		return nil
	end
	return ("%d%%"):format(math.floor(share * 100 + 0.5))
end

-- Threads of a set: 2 members = one thread, 3 = triangle. Index pairs into the member list.
function E12.edges(members: number): { { number } }
	if members == 2 then
		return { { 1, 2 } }
	elseif members >= 3 then
		return { { 1, 2 }, { 2, 3 }, { 3, 1 } }
	end
	return {}
end

-- Projectile: bright core + soft glow riding the bolt, thin streak tail left in the world.
E12.travel = {
	speed = 110, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- core streak: stretched near-white bolt
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, SOFT, BRIGHT),
			rate = 30,
			lifetime = 0.1,
			size = { { 0, 0.7 }, { 1, 0.2 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			squash = -0.8,
			lightEmission = 1,
			lockedToPart = true,
		},
		{ -- soft glow
			kind = "emitter",
			texture = "implosion",
			color = fade(SOFT, BRIGHT, BASE),
			rate = 18,
			lifetime = 0.25,
			size = { { 0, 1.8 }, { 1, 0.5 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- tail: cyan streaks, #4DD2FF -> #1E6F8F
			kind = "emitter",
			texture = "sparkles",
			color = fade(BRIGHT, BRIGHT, BASE),
			rate = 40,
			lifetime = 0.18,
			size = { { 0, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 20,
			spark = true,
			low = "halve",
		},
	},
	core = { color = SOFT, size = 0.4 }, -- fallback only
}

-- Launch: anticipation 0-90 ms inward gather, then a small flare at the die.
E12.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(SOFT, BRIGHT, BASE),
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
			color = fade(WHITE, BRIGHT, BASE),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1.3 }, { 1, 0.6 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Hit: white-cyan starburst at 0 (brightest), glow +30, faint dark-teal smoke under it, spikes fade by ~250. No ring.
E12.impact = {
	layers = {
		hit = {
			kind = "highlight",
			color = BRIGHT,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		flash = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, WHITE, BRIGHT),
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
			color = fade(WHITE, BRIGHT, BASE),
			burst = 10,
			lifetime = { 0.12, 0.25 },
			size = { { 0, 0.5 }, { 1, 0 } },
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
			color = fade(SOFT, BRIGHT, BASE),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.0 }, { 0.4, 2.8 }, { 1, 3.2 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
		},
		smoke = { -- dark layer under the glow so the burst reads on bright ground (A6 section 4)
			kind = "emitter",
			texture = "darkSmoke",
			color = Color3.fromHex("0E3445"),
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
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "spikes" },
		{ t = 30, layer = "glow" },
		{ t = 40, layer = "smoke" },
	},
}

-- Tether mark on ONE member (hold, caller cancels): hex plate on the ground (flat plate + faint ring, see header), a short
-- stem rising from it and a ring above. The ring and stem are rising streams (speed lifts them), rates are low.
E12.status = {
	layers = {
		plate = {
			kind = "emitter",
			texture = "implosion",
			color = fade(BRIGHT, BRIGHT, BASE),
			rate = 3,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.7,
			size = { { 0, 2.0 }, { 0.5, 2.3 }, { 1, 2.0 } },
			transparency = { { 0, 1 }, { 0.2, 0.55 }, { 0.8, 0.65 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 0.8,
			lockedToPart = true,
			low = "halve",
		},
		plateRim = {
			kind = "emitter",
			texture = "shockwave",
			color = fade(SOFT, BRIGHT, BRIGHT),
			rate = 3,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.7,
			size = { { 0, 2.1 }, { 1, 2.3 } },
			transparency = { { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.3 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			lockedToPart = true,
			low = "skip",
		},
		stem = {
			kind = "emitter",
			texture = "dot",
			color = fade(SOFT, BRIGHT, BASE),
			rate = 8,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.4,
			size = { { 0, 0.22 }, { 1, 0.12 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 2.2, 2.6 },
			spread = 0,
			lightEmission = 1,
			lockedToPart = true,
			spark = true,
			low = "halve",
		},
		ring = {
			kind = "emitter",
			texture = "vortex",
			color = fade(WHITE, SOFT, BRIGHT),
			rate = 2.5,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 0.9 }, { 1, 0.9 } },
			transparency = { { 0, 1 }, { 0.15, 0.1 }, { 0.8, 0.2 }, { 1, 1 } },
			speed = { 1.4, 1.4 },
			spread = 0,
			rotation = { 0, 360 },
			rotSpeed = 40,
			lightEmission = 1,
			lockedToPart = true,
		},
	},
	timeline = {
		{ t = 0, layer = "plate" },
		{ t = 0, layer = "plateRim" },
		{ t = 30, layer = "stem" },
		{ t = 60, layer = "ring" },
	},
}

-- Thread between two members (ctx.from / ctx.to parts): grows over 200 ms, then holds for BEAM_MS. White core on a wide
-- additive bloom (sheet layers B + D); node sparks at the midpoint cf as it forms.
E12.form = {
	layers = {
		bloom = {
			kind = "beam",
			dur = E12.BEAM_MS,
			color = BRIGHT,
			width = { { 0, 0.05 }, { E12.FORM_MS, 0.5 }, { E12.BEAM_MS, 0.5 } },
			lightEmission = 1,
			transparency = 0.65,
			low = "skip",
		},
		edge = {
			kind = "beam",
			dur = E12.BEAM_MS,
			color = BRIGHT,
			width = { { 0, 0.04 }, { E12.FORM_MS, 0.16 }, { E12.BEAM_MS, 0.16 } },
			lightEmission = 1,
			transparency = 0.15,
		},
		core = {
			kind = "beam",
			dur = E12.BEAM_MS,
			color = WHITE,
			width = { { 0, 0.02 }, { E12.FORM_MS, 0.07 }, { E12.BEAM_MS, 0.07 } },
			lightEmission = 1,
			transparency = 0,
		},
		nodes = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, BRIGHT, BASE),
			burst = 4,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 3, 8 },
			spread = 180,
			drag = 4,
			spark = true,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "bloom" },
		{ t = 0, layer = "edge" },
		{ t = 0, layer = "core" },
		{ t = 60, layer = "nodes" },
	},
}

-- Pulse (one paid share, 120 ms): thread swells x1.7, a row of chevrons runs along it (cf = lookAt source -> target,
-- emission Front), a diamond head flashes at the source, the share label rises (server value only).
E12.pulse = {
	layers = {
		swell = {
			kind = "beam",
			dur = E12.PULSE_MS,
			color = SOFT,
			width = { { 0, 0.27 }, { E12.PULSE_MS, 0.16 } },
			lightEmission = 1,
			transparency = 0,
		},
		chevrons = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, BRIGHT, BASE),
			burst = 6,
			lifetime = 0.12,
			size = { { 0, 0.5 }, { 1, 0.1 } },
			transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
			speed = { 20, 28 },
			spread = 0,
			emissionDirection = "Front",
			orientation = "VelocityParallel",
			squash = -0.8,
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		head = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, SOFT, BRIGHT),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.4 }, { 0.4, 1.0 }, { 1, 0.5 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		label = {
			kind = "text",
			dur = 600,
			color = BRIGHT,
			format = function(ctx: any): string?
				return E12.pulseText(ctx.share)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "swell" },
		{ t = 0, layer = "head" },
		{ t = 20, layer = "chevrons" },
		{ t = 60, layer = "label" },
	},
}

-- Thread death (200 ms): thread flickers into dashes and goes grey-white; grey motes at the midpoint cf. Marks are
-- cancelled by the caller (their hold layers end at once).
E12.fade = {
	layers = {
		dashes = {
			kind = "beam",
			dur = E12.FADE_MS,
			color = GREY,
			width = { { 0, 0.14 }, { 50, 0.02 }, { 100, 0.14 }, { 150, 0.02 }, { E12.FADE_MS, 0.02 } },
			lightEmission = 0.3,
			transparency = 0.45,
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(GREY, GREY, BASE),
			burst = 4,
			lifetime = { 0.15, 0.2 },
			size = { { 0, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 180,
			lightEmission = 0.2,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "dashes" }, { t = 0, layer = "motes" } },
}

-- Merge (thread weave, T1): glow core, 3 orbit rings turning the same way, outward sparks, flash. ~0.9 s.
E12.merge = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(SOFT, BRIGHT, BASE),
			burst = 2,
			lifetime = 0.7,
			size = { { 0, 1.5 }, { 0.4, 4.0 }, { 1, 2.0 } },
			transparency = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			flash = true,
		},
		orbits = { -- 3 swirling thread orbits
			kind = "emitter",
			texture = "vortex",
			color = fade(WHITE, BRIGHT, BASE),
			burst = 3,
			lifetime = 0.8,
			size = { { 0, 1.2 }, { 0.5, 3.4 }, { 1, 4.2 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { 120, 200 },
			lightEmission = 1,
		},
		weave = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, BRIGHT, BASE),
			burst = 12,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 6, 12 },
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
			color = fade(WHITE, WHITE, BRIGHT),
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
		{ t = 40, layer = "orbits" },
		{ t = 60, layer = "weave" },
		{ t = 80, layer = "flash" },
	},
}

return E12
