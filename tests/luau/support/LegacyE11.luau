--!strict
-- E11 Reaper, particle-emitter style (R-044, research A6). Source: _RD/dice/E11/study.md section 6, sheet E11-reaper.png.
-- Dominant shape: a pale-to-teal OPEN tapered arc (unequal ends: a long fast tail and a short head) in the slash and the
-- sweep; the hit is a DIAGONAL swoosh streak (a stretched dot turned 35 deg, never a star, dot cluster or cross) plus
-- ~6 shard streaks; secondary (glow, soul wisps, sparks) <= 40%. Hues: dark #1F1B2E (under-layer only), pale #A0A8C0,
-- teal #7CF5D0, + near-white core #E8FFF8. Colour over life: white -> teal -> pale grey -> dark (hue shift).
-- Moderation (A5, study section 8): NO sparkles/star texture anywhere in this profile (no Fx_Star4/Star8 beside a
-- crescent), no closed crescent, no hook-in-circle, no spinning 4-fold arms; arcs use fast streaks fanned in ONE plane
-- (spread Vector2(x, 0)) with different spreads and lifetimes, so the two ends never match. Merge swirl = 5 same-way rings.
-- Mesh layers: NONE (the travel neon core is the fallback only when no emitter could play).
-- Phases (ms): launch 0-100 anticipation gather + short pale flare | windup (4th shot only, 250 ms) lit-ring pulse +
-- inward gather | travel arc smear + glow + soul-wisp tail | impact 0 streak (brightest) +30 shards +60 glow +120 wisps |
-- proc (4th hit, play at the sweep start = shot + 250 ms; if the flight is < 400 ms the caller scales ageMs) 0 sweep arc,
-- +40 wide arc, +60 wash, +100 tear sparks, text "-N%" | status ground plate (hold) | merge 0-900 swirl.
-- Server-owned numbers: chunk text and the HP-bar ghost come from the server Chunk value / enemy max HP (pct 0.03 + class
-- ramp, bosses x0.25, Brutes capped): E11.chunkFraction(chunk, maxHp) -> ctx.chunkFrac; E11.ghostFor(...) is the data
-- for the caller's HP-bar BillboardGui (own gui, never parented to the enemy; the profile has no emitter for it). No
-- literal percent exists in this file. Nothing here changes damage or timing.
-- Status (ring 1/4..4/4): E11.statusFor(reap) with reap = server Reap 0..4. The sheet's four SEGMENTS are not buildable
-- from emitters (no per-arc placement): the plate colour shifts grey -> teal and the lit-mote rate grows with n/4;
-- see fw_requests.md E11. The caller plays it when Reap changes, cancels the previous handle, and cancels on the 4/4 reset
-- (0.15 s after the chunk). Hold layers stop by 10 s anyway.
-- Tiers: T1 impact/proc; T2 (Low) halves sparks, skips gather/glow/wisps/highlight; reduced motion drops `spark` layers and
-- keeps flashes >= 0.4 transparency. Sizes authored for a 4-stud die. Needs Studio for the look.

local WHITE = Color3.fromHex("E8FFF8")
local TEAL = Color3.fromHex("7CF5D0")
local PALE = Color3.fromHex("A0A8C0")
local DARK = Color3.fromHex("1F1B2E")

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local E11 = {}

E11.id = "E11"
E11.name = "Reaper"
E11.CHUNK_EVERY = 4 -- the ring has 4 steps (Config\Dice E11 pctHit.every)
E11.WINDUP_MS = 250
E11.DRAIN_MS = 400
E11.RESET_MS = 150

-- Fraction of the enemy's max HP the server tore off (chunk / maxHp), clamped; 0 when either is missing.
function E11.chunkFraction(chunk: number?, maxHp: number?): number
	if chunk == nil or maxHp == nil or chunk <= 0 or maxHp <= 0 then
		return 0
	end
	return math.clamp(chunk / maxHp, 0, 1)
end

-- "-N%" for the floating text: one decimal at most (a boss quarter chunk is under 1%), nil for no chunk.
function E11.chunkText(frac: number?): string?
	if frac == nil or frac <= 0 then
		return nil
	end
	return ("-%s%%"):format(tostring(math.floor(frac * 1000 + 0.5) / 10))
end

-- Data for the caller's HP-bar ghost: the torn chunk shows pale then drains over DRAIN_MS (quadOut); reduced motion
-- flashes it 150 ms instead. nil when the server sent no chunk.
function E11.ghostFor(chunk: number?, maxHp: number?, reduced: boolean?): { [string]: any }?
	local frac = E11.chunkFraction(chunk, maxHp)
	if frac <= 0 then
		return nil
	end
	return {
		fraction = frac, -- width of the ghost as a share of the bar
		color = WHITE,
		drainMs = if reduced then 150 else E11.DRAIN_MS,
		easing = if reduced then "linear" else "quadOut",
		sparks = not reduced, -- caller: small teal sparks on the tear
	}
end

-- Projectile: arc smear (core streak + soft glow) and a soul-wisp tail left in the world. Flight is the window of every
-- rate layer; no trail object (the tail is the wisp emitter).
E11.travel = {
	speed = 100, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- smear: fast streaks fanned in one plane = open tapered arc, bright near-white core fading to teal
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TEAL, PALE),
			rate = 60,
			lifetime = { 0.1, 0.2 },
			size = { { 0, 0.5 }, { 0.5, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 3, 8 },
			spread = Vector2.new(55, 0),
			drag = 2,
			squash = -0.9,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		{ -- glow: soft teal halo hugging the head
			kind = "emitter",
			texture = "implosion",
			color = fade(TEAL, TEAL, DARK),
			rate = 18,
			lifetime = 0.22,
			size = { { 0, 1.8 }, { 1, 0.5 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- soul-wisp tail: slow teal puffs left behind, drifting up
			kind = "emitter",
			texture = "smoke",
			color = fade(TEAL, PALE, DARK),
			rate = 24,
			lifetime = { 0.3, 0.45 },
			size = { { 0, 0.5 }, { 0.5, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0.45 }, { 0.5, 0.65 }, { 1, 1 } },
			speed = { 0.5, 1.5 },
			spread = 40,
			accel = Vector3.new(0, 1.5, 0),
			rotation = { 0, 360 },
			lightEmission = 0.6,
			low = "skip",
		},
	},
	core = { color = TEAL, size = 0.5 }, -- fallback only
}

-- Launch: anticipation 0-100 ms, teal motes close onto the die rim, then a short pale flare.
E11.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(TEAL, TEAL, WHITE),
			burst = 6,
			lifetime = 0.1,
			size = { { 0, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			speed = { 4, 8 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			spark = true,
			low = "skip",
		},
		flare = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, TEAL, DARK),
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 0.5 }, { 0.4, 1.5 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 70, layer = "flare" } },
}

-- Wind-up of the 4th shot (sheet: 0.25 s pose with 3 lit arcs): a stronger gather that ends as the sweep leaves.
E11.windup = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(TEAL, PALE, WHITE),
			burst = 12,
			lifetime = 0.2,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			speed = { 5, 9 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			spark = true,
			low = "halve",
		},
		pulse = { -- die glow swells to the sweep
			kind = "emitter",
			texture = "implosion",
			color = fade(TEAL, TEAL, DARK),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.2 }, { 0.8, 3.6 }, { 1, 2.8 } },
			transparency = { { 0, 0.7 }, { 0.8, 0.4 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 30, layer = "pulse" }, { t = 120, layer = "gather" } },
}

-- Hit 1-4: diagonal swoosh streak (brightest), ~6 shard streaks, soft glow, then wisps. 0 / +30 / +60 / +120 ms.
E11.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = TEAL,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		streak = { -- one stretched dot turned 35 deg: a diagonal swoosh, not a star or cross
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TEAL, PALE),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 1.2 }, { 0.3, 3.4 }, { 1, 2.4 } },
			transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
			rotation = { 30, 40 },
			speed = 0.01,
			squash = -0.92,
			lightEmission = 1,
			flash = true,
		},
		shards = { -- 6 shard sparks flung off the cut
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TEAL, DARK),
			burst = 6,
			lifetime = { 0.15, 0.3 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 10, 18 },
			spread = 180,
			drag = 5,
			squash = -0.8,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(TEAL, TEAL, DARK),
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 1.4 }, { 0.4, 3.2 }, { 1, 0 } },
			transparency = { { 0, 0.35 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		wisps = { -- follow-through: a few soul wisps curl up off the enemy
			kind = "emitter",
			texture = "smoke",
			color = fade(TEAL, PALE, DARK),
			burst = 3,
			lifetime = { 0.3, 0.5 },
			size = { { 0, 0.6 }, { 0.5, 1.3 }, { 1, 0 } },
			transparency = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 40,
			accel = Vector3.new(0, 2, 0),
			rotation = { 0, 360 },
			lightEmission = 0.5,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "streak" },
		{ t = 30, layer = "shards" },
		{ t = 60, layer = "glow" },
		{ t = 120, layer = "wisps" },
	},
}

-- 4th hit: large scythe sweep (open arc, unequal ends), a wash, tear sparks, and the server chunk text. The HP ghost is
-- the caller's gui (E11.ghostFor). ctx.chunkFrac = E11.chunkFraction(server Chunk, enemy max HP).
E11.proc = {
	layers = {
		flash = {
			kind = "highlight",
			color = WHITE,
			dur = 150,
			fill = { { 0, 0.3 }, { 150, 1 } },
			outline = { { 0, 0.3 }, { 150, 1 } },
			low = "skip",
		},
		sweep = { -- long fast tail: wide fan, pale -> teal
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TEAL, PALE),
			burst = 16,
			lifetime = { 0.12, 0.25 },
			size = { { 0, 0.8 }, { 0.5, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } },
			speed = { 26, 44 },
			spread = Vector2.new(75, 0),
			drag = 4,
			squash = -0.92,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		inner = { -- shorter, narrower arc inside: ends do not match the outer one
			kind = "emitter",
			texture = "dot",
			color = fade(TEAL, TEAL, DARK),
			burst = 10,
			lifetime = { 0.1, 0.18 },
			size = { { 0, 0.6 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } },
			speed = { 18, 30 },
			spread = Vector2.new(48, 0),
			drag = 4,
			squash = -0.88,
			orientation = "VelocityParallel",
			lightEmission = 1,
			spark = true,
			low = "skip",
		},
		wash = { -- soft teal wash over the enemy
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, TEAL, DARK),
			burst = 2,
			lifetime = 0.3,
			size = { { 0, 1.6 }, { 0.4, 4.4 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.4, 0.5 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		tear = { -- teal sparks on the torn health chunk
			kind = "emitter",
			texture = "fireSparks",
			color = fade(WHITE, TEAL, DARK),
			burst = 8,
			lifetime = { 0.2, 0.4 },
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 4, 10 },
			spread = 180,
			accel = Vector3.new(0, 3, 0),
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
		chunk = { -- "-N%" from the server chunk, never a literal
			kind = "text",
			dur = 600,
			color = TEAL,
			format = function(ctx: any): string?
				return E11.chunkText(ctx.chunkFrac)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "sweep" },
		{ t = 40, layer = "inner" },
		{ t = 60, layer = "wash" },
		{ t = 100, layer = "tear" },
		{ t = 100, layer = "chunk" },
	},
}

-- Ring status under the die (sheet: 4 segments, one per hit). reap = server Reap 0..4; plate shifts grey -> teal by n/4
-- and the lit motes scale with it; 4/4 adds a bright pop. Play at the die ground point; cancel to reset (0.15 s).
function E11.statusFor(reap: number?): any
	local n = math.clamp(math.floor(reap or 0), 0, E11.CHUNK_EVERY)
	local frac = n / E11.CHUNK_EVERY
	local layers: { [string]: any } = {
		plate = { -- flat ring plate (the dotted vortex ring), dim grey until lit
			kind = "emitter",
			texture = "vortex",
			color = { { 0, PALE:Lerp(TEAL, frac) }, { 1, PALE:Lerp(TEAL, frac) } },
			rate = 2,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 5.6 }, { 1, 5.6 } },
			transparency = { { 0, 0.55 - 0.4 * frac }, { 0.7, 0.55 - 0.4 * frac }, { 1, 1 } },
			orientation = "VelocityPerpendicular",
			speed = 0.01,
			lightEmission = 0.5 + 0.5 * frac,
			low = "halve",
		},
	}
	local timeline: { { t: number, layer: string } } = { { t = 0, layer = "plate" } }
	if n > 0 then
		layers.lit = { -- lit-segment motes rising around the ring
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TEAL, DARK),
			rate = 8 * n,
			window = { 0, 1 },
			hold = true,
			lifetime = 0.5,
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } },
			speed = { 1, 2.5 },
			spread = 20,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			lightEmission = 1,
			spark = true,
			low = "skip",
		}
		layers.pop = { -- 100 ms fill flash for the segment just lit
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, TEAL, DARK),
			burst = 1,
			lifetime = 0.12,
			size = { { 0, 0.8 }, { 0.5, if n == E11.CHUNK_EVERY then 2.4 else 1.5 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 1, 1 } },
			flash = true,
		}
		table.insert(timeline, { t = 0, layer = "lit" })
		table.insert(timeline, { t = 0, layer = "pop" })
	end
	return { layers = layers, timeline = timeline }
end

E11.status = E11.statusFor(E11.CHUNK_EVERY) -- registry default

-- Merge: soul-wisp swirl, 5 rings all turning the same way (never a 4-fold arrangement), soft glow, orbiting motes,
-- 0-900 ms.
E11.merge = {
	layers = {
		glow = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, TEAL, DARK),
			burst = 2,
			lifetime = 0.6,
			size = { { 0, 1.8 }, { 0.3, 4.8 }, { 1, 0 } },
			transparency = { { 0, 0.35 }, { 0.4, 0.6 }, { 1, 1 } },
			flash = true,
		},
		swirl = { -- exactly 5 vortex rings, one curl direction, growing 2 -> 6
			kind = "emitter",
			texture = "vortex",
			color = fade(WHITE, TEAL, PALE),
			burst = 5,
			lifetime = 0.6,
			size = { { 0, 2 }, { 0.5, 5 }, { 1, 6 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = { 120, 180 },
			lightEmission = 0.8,
			low = "halve",
		},
		wisps = { -- soul wisps spiralling out and up
			kind = "emitter",
			texture = "smoke",
			color = fade(TEAL, PALE, DARK),
			burst = 8,
			lifetime = { 0.5, 0.9 },
			size = { { 0, 0.6 }, { 0.5, 1.4 }, { 1, 0 } },
			transparency = { { 0, 0.45 }, { 0.5, 0.65 }, { 1, 1 } },
			speed = { 2, 5 },
			spread = 180,
			drag = 2,
			accel = Vector3.new(0, 2, 0),
			rotation = { 0, 360 },
			rotSpeed = { 90, 140 },
			lightEmission = 0.6,
			low = "skip",
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, TEAL, DARK),
			burst = 20,
			lifetime = { 0.4, 0.8 },
			size = { { 0, 0.25 }, { 0.6, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } },
			speed = { 4, 8 },
			spread = 180,
			drag = 3,
			accel = Vector3.new(0, 1.5, 0),
			lightEmission = 1,
			spark = true,
			low = "halve",
		},
	},
	timeline = {
		{ t = 0, layer = "glow" },
		{ t = 30, layer = "swirl" },
		{ t = 80, layer = "wisps" },
		{ t = 120, layer = "motes" },
	},
}

return E11
