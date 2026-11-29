--!strict
-- L01 Chrono, particle-emitter style (R-044, research A6). Source: _RD/dice/L01/study.md section 6, sheet L01-chrono.png.
-- SERVER WINS (R-023): the sheet's per-hit Time Rift is NOT modelled. The normal shot is a plain cyan diamond; the
-- Time Rift is the server's 10 s area event on the lead enemy (radius 18, 4 s, slow 0.60, bossSlow 0.30) = `proc`
-- (the pulse at the rift centre) + `status` (cue on each slowed enemy). Both key on the server rift/slow event.
-- Dominant shape: the cyan DIAMOND (a square emitter particle rotated 45 deg, no mesh); secondary (halo, ring, motes,
-- streaks) <= 40%. Hues: cyan #00FFF6 + teal #00C4BA/#007F7A + white neutral (2 hues + neutral). Colour over life:
-- white -> cyan -> dark teal. Single arrowhead rule: this profile draws NO arrow at all (no baked text, no digits).
-- Impact simplified from the old 12 parts (no Star8/Star4 rays, no gold hands, no spark swarm): hit diamond at 0 ms,
-- expanding diamond + halo to +100, pale ghost gone by +300 ms (sheet), plus a hit flash highlight.
-- Mesh layers: none in travel/launch/impact/proc. `status` uses two status meshes (Chrono_Ring dial + Chrono_Hands),
-- because a camera-facing clock mark above the enemy is a sharp shape an emitter cannot draw (A6 section 12).
-- Phases: launch (anticipation 0-80 ms), travel (diamond + streaks), impact, proc = rift pulse (server timer, ~0.8 s),
-- status = slow cue held for the server duration, rewind = 3rd-rift snap-back swirl (server event, ~0.5 s).
-- Tiers: T1 proc; T2 (Low) halves sparks, skips gather/smoke/halo/highlight; reduced motion drops `spark` layers and
-- keeps flashes >= 0.4 transparent. Sizes authored for a 4-stud die. Needs Studio for the look.
-- Caller contract (see fw_requests.md L01):
--  * rift event (every 10 s): Loop.run(L01.riftPhase(radius), {cf = lead enemy ground point, dieSize = 4}, host), radius
--    from the server rift config (18); world-space, so dieSize 4 keeps k = 1.
--  * slow event per slowed enemy: Dice.Play("L01","status",{cf = enemy ground point, enemy = part, statusMs = server
--    duration ms (4000), slow = server slow fraction (0.60 normal, 0.30 boss)}); cancel on rewind/death.
--  * rewind event (every 3rd rift, non-boss): Dice.Play("L01","rewind",{cf = enemy ground point}) after cancelling status.
-- Nothing here changes damage, slow or timing: all cosmetic, label text built from ctx.slow.

local WHITE = Color3.fromHex("FFFFFF")
local CYAN = Color3.fromHex("00FFF6")
local TEAL = Color3.fromHex("00C4BA")
local DEEP = Color3.fromHex("007F7A") -- cyan darkened ~50%, hue shifted toward blue-green
local DARK = Color3.fromHex("0B3B3A") -- smoke under the glow (bright-ground read)

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local L01 = {}

L01.id = "L01"
L01.name = "Chrono"
L01.riftRadius = 18 -- Config\Dice L01 rift radius; the live value comes from the event

-- Server slow fraction -> label ("-60%"). nil when the server sent no number.
function L01.slowText(slow: number?): string?
	if type(slow) ~= "number" or slow <= 0 then
		return nil
	end
	return ("-%d%%"):format(math.floor(slow * 100 + 0.5))
end

-- Projectile: diamond core + soft halo + horizontal streaks (sheet). Flight is the window of every rate layer.
L01.travel = {
	speed = 90, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- diamond core: hard square turned 45 deg, taller than wide (squash)
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, CYAN, CYAN),
			rate = 24,
			lifetime = 0.1,
			size = { { 0, 1.0 }, { 1, 0.7 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			rotation = { 45, 45 },
			squash = 0.35,
			lightEmission = 0.9,
			lockedToPart = true,
		},
		{ -- soft cyan halo behind the diamond
			kind = "emitter",
			texture = "implosion",
			color = fade(CYAN, TEAL, DEEP),
			rate = 16,
			lifetime = 0.25,
			size = { { 0, 2.0 }, { 1, 0.6 } },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
			lockedToPart = true,
			low = "skip",
		},
		{ -- 4-5 tapered streaks left in the world (fades; no Trail object)
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, DEEP),
			rate = 40,
			lifetime = 0.2,
			size = { { 0, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 6,
			squash = -0.9,
			orientation = "VelocityParallel",
			lightEmission = 0.9,
			spark = true,
			low = "halve",
		},
	},
	core = { color = CYAN, size = 0.6 }, -- fallback only
}

-- Launch: anticipation 0-80 ms (inward gather), diamond flare at the die.
L01.launch = {
	layers = {
		gather = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, CYAN, TEAL),
			burst = 6,
			lifetime = 0.08,
			size = { { 0, 0.3 }, { 1, 0 } },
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
			texture = "square",
			color = fade(WHITE, CYAN, TEAL),
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.4 }, { 0.4, 1.2 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } },
			rotation = { 45, 45 },
			squash = 0.35,
			lightEmission = 0.9,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "gather" },
		{ t = 60, layer = "flare" },
	},
}

-- Hit: 0 ms small diamond (brightest, 1-3 frames), +100 ms larger diamond + halo, +300 ms pale ghost gone.
L01.impact = {
	layers = {
		flash = {
			kind = "highlight",
			color = CYAN,
			dur = 90,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.5 }, { 90, 1 } },
			low = "skip",
		},
		hit = {
			kind = "emitter",
			texture = "square",
			color = fade(WHITE, WHITE, CYAN),
			burst = 1,
			lifetime = 0.07,
			size = { { 0, 0.8 }, { 0.5, 1.4 }, { 1, 1.0 } },
			transparency = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } },
			rotation = { 45, 45 },
			lightEmission = 1,
			flash = true,
		},
		grow = { -- expanding diamond that fades into the pale ghost
			kind = "emitter",
			texture = "square",
			color = fade(CYAN, TEAL, DEEP),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.0 }, { 0.35, 3.4 }, { 1, 4.0 } },
			transparency = { { 0, 0.3 }, { 0.35, 0.5 }, { 1, 1 } },
			rotation = { 45, 45 },
			lightEmission = 0.7,
			flash = true,
		},
		halo = {
			kind = "emitter",
			texture = "implosion",
			color = fade(CYAN, TEAL, DEEP),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.5 }, { 0.4, 4.6 }, { 1, 5.0 } },
			transparency = { { 0, 0.4 }, { 0.4, 0.6 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = fade(WHITE, CYAN, DEEP),
			burst = 6,
			lifetime = { 0.12, 0.25 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			speed = { 12, 22 },
			spread = 180,
			drag = 6,
			squash = -0.8,
			orientation = "VelocityParallel",
			spark = true,
			low = "halve",
		},
		smoke = { -- dark layer under the glow so the hit reads on bright ground (A6 section 4)
			kind = "emitter",
			texture = "darkSmoke",
			color = DARK,
			burst = 2,
			lifetime = 0.4,
			size = { { 0, 0.9 }, { 0.5, 2.2 }, { 1, 2.8 } },
			transparency = { { 0, 0.6 }, { 0.3, 0.7 }, { 1, 1 } },
			rotation = { 0, 360 },
			lightEmission = 0,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "hit" },
		{ t = 0, layer = "sparks" },
		{ t = 40, layer = "grow" },
		{ t = 40, layer = "halo" },
		{ t = 50, layer = "smoke" },
	},
}

-- Time Rift pulse (server 10 s timer on the lead enemy). diameter = 2 x radius at k = 1: the one place a particle
-- exceeds 8 studs, because it IS the danger/slow area (A6: size effects to the real area). ~0.8 s total.
function L01.riftPhase(radius: number)
	local r = math.max(radius, 1)
	local diameter = 2 * r
	return {
		layers = {
			gather = { -- anticipation: motes close in on the centre
				kind = "emitter",
				texture = "dot",
				color = fade(WHITE, CYAN, TEAL),
				burst = 8,
				lifetime = 0.15,
				size = { { 0, 0.4 }, { 1, 0 } },
				transparency = { { 0, 0.2 }, { 1, 1 } },
				speed = { 6, 10 },
				shape = "Disc",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				spark = true,
				low = "skip",
			},
			diamond = { -- impact: big pale diamond at the centre
				kind = "emitter",
				texture = "square",
				color = fade(WHITE, CYAN, TEAL),
				burst = 1,
				lifetime = 0.2,
				size = { { 0, 1.5 }, { 0.3, 5.0 }, { 1, 6.0 } },
				transparency = { { 0, 0.1 }, { 0.4, 0.4 }, { 1, 1 } },
				rotation = { 45, 45 },
				lightEmission = 0.9,
				flash = true,
			},
			ring = { -- cyan ground ring expands to the slow radius, then fades (faint texture: stacked x2)
				kind = "emitter",
				texture = "shockwave",
				color = fade(CYAN, TEAL, DEEP),
				burst = 2,
				lifetime = 0.6,
				size = { { 0, 0.5 }, { 0.5, diameter }, { 1, diameter } },
				transparency = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 1,
				flash = true,
			},
			dots = { -- dotted orbit ring, one turn direction
				kind = "emitter",
				texture = "vortex",
				color = fade(WHITE, CYAN, DEEP),
				burst = 1,
				lifetime = 0.7,
				size = { { 0, 0.5 }, { 0.5, diameter * 0.8 }, { 1, diameter * 0.8 } },
				transparency = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
				rotation = { 0, 360 },
				rotSpeed = 40,
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				flash = true,
				low = "skip",
			},
			ticks = { -- outward speed streaks along the ground
				kind = "emitter",
				texture = "sparkles",
				color = fade(WHITE, CYAN, DEEP),
				burst = 8,
				lifetime = { 0.25, 0.4 },
				size = { { 0, 0.6 }, { 1, 0 } },
				transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
				speed = { r * 2, r * 3 },
				drag = 3,
				squash = -0.8,
				orientation = "VelocityParallel",
				shape = "Disc",
				shapeStyle = "Surface",
				shapeInOut = "Outward",
				spark = true,
				low = "halve",
			},
		},
		timeline = {
			{ t = 0, layer = "gather" },
			{ t = 120, layer = "diamond" },
			{ t = 130, layer = "ring" },
			{ t = 150, layer = "dots" },
			{ t = 150, layer = "ticks" },
		},
	}
end

L01.proc = L01.riftPhase(L01.riftRadius)

-- Slow cue (server rift/slow event, ctx.statusMs = server duration, ctx.slow = server slow fraction): cyan dial + hands
-- over the enemy, held ground ring, "-N%" label from the server value. No arrow, no digits baked in.
L01.status = {
	layers = {
		face = {
			kind = "status",
			mesh = "Chrono_Ring",
			roll = 0,
			color = CYAN,
			size = 1.0,
			offset = 2.2,
		},
		hands = {
			kind = "status",
			mesh = "Chrono_Hands",
			roll = 0,
			color = WHITE,
			size = 0.25,
			offset = 2.2,
			low = "skip",
		},
		ring = { -- cyan ground ring pulsing under the enemy
			kind = "emitter",
			texture = "shockwave",
			color = fade(CYAN, TEAL, DEEP),
			rate = 2,
			window = { 0, 4 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 2.5 }, { 1, 5.0 } },
			transparency = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			lockedToPart = true,
			low = "halve",
		},
		motes = { -- slow cyan motes rising: time dragging
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, CYAN, DEEP),
			rate = 4,
			window = { 0, 4 },
			hold = true,
			lifetime = 0.8,
			size = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			speed = { 0.5, 1.5 },
			spread = 30,
			accel = Vector3.new(0, 1, 0),
			lockedToPart = true,
			spark = true,
			low = "skip",
		},
		label = {
			kind = "text",
			dur = 900,
			color = CYAN,
			format = function(ctx: any): string?
				return L01.slowText(ctx.slow)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "face" },
		{ t = 0, layer = "hands" },
		{ t = 0, layer = "ring" },
		{ t = 0, layer = "motes" },
		{ t = 0, layer = "label" },
	},
}

-- Rewind (server, every 3rd rift, normal enemy): cyan motes spiral back in one direction over a closing ring.
L01.rewind = {
	layers = {
		swirl = {
			kind = "emitter",
			texture = "vortex",
			color = fade(WHITE, CYAN, DEEP),
			burst = 1,
			lifetime = 0.45,
			size = { { 0, 4.0 }, { 1, 0.5 } },
			transparency = { { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } },
			rotation = { 0, 360 },
			rotSpeed = -120,
			speed = 0.01,
			orientation = "VelocityPerpendicular",
			lightEmission = 1,
			flash = true,
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = fade(WHITE, CYAN, TEAL),
			burst = 8,
			lifetime = 0.3,
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 1, 1 } },
			speed = { 5, 9 },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			spark = true,
			low = "halve",
		},
		pop = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, CYAN, TEAL),
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 0.5 }, { 0.4, 2.2 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "swirl" },
		{ t = 0, layer = "motes" },
		{ t = 300, layer = "pop" },
	},
}

return L01
