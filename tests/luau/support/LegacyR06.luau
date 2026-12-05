--!strict
-- R06 Hex, emitter style (R-044, A6_pro_vfx.md). Source: _RD/dice/R06/study.md section 6 + sheet R06-hex.png:
-- violet hexagon bolt with a wide horizontal streak; hit (t=0) = rune circle stamp under the enemy in 4 layers
-- (L0 soft ground glow, L1 two hex rings, L2 ~12 plain tick dots on a ring, L3 flare), 0.12 s ease-out then fade;
-- status = 1-3 hexagon marks over the enemy plus a persistent rune ring under it, until the enemy dies (boss: half
-- bright); merge = rune flash (hex + eye emblem over a ground ring with a soft blurred flare).
-- Server owns every number (mark stacks +8/16/24%, boss half, 1.00 s period): the marks show the stack COUNT from
-- ctx.stacks (server Hx), no text layer, no sheet literal.
-- Colours (R-007/R-017 labels): body #5B2A86, glow #C77DFF, light #E0AAFF; bolt core #E5AFFB, marks #E9A8FC, ring
-- #702EAE. Hot -> cool: white -> #E5AFFB -> #C77DFF -> #5B2A86. Hues: violet + lilac, white neutral.
-- Moderation (A5/R-005): the merge flare is a SOFT blurred glow (implosion quad), never a sunburst or rays around
-- the eye; tick dots are plain dots (no glyphs); no hexagram anywhere (no Fx_Star6, no two overlapping triangles).
-- Mesh layers (an emitter cannot do the job, no hexagon texture exists): the neon Fx_Orb fallback core of the bolt,
-- the status marks (status layers are mesh-only, they follow ctx.enemy), and the merge emblem. All use Fx_Ring as
-- a circular STAND-IN for the hexagon outline until a hex mesh exists (fw_requests.md R06).
-- Tier T2 (hit): flare + glow + rings + dots. Dominant shape: the ground rune ring (stamp); flare/dots <= 40% of
-- its area. Sizes authored for a 4-stud die (rings 3.7/6.0 studs, mark 0.7, emblem 3.0).
-- Phases (ms): launch gather 0-100, flecks 30 | impact: flare 0-100 (brightest), glow 0-300, ring in 0-120 then
-- fade to 570, ticks 0-450, ground glow 0-570 | status: pop 0-100, marks and ground ring until the enemy dies |
-- merge 0-600 (+ motes to 950).
-- Low: gather, flecks, glow, ground glow, outer ring, motes skipped, others halved; reduced motion drops `spark`
-- layers and keeps flashes at transparency >= 0.4.
-- Untested look (needs Studio): ring read on bright ground, dot ring radius from speed/drag, circle-vs-hex stand-in,
-- mark offsets over real enemy heights, merge emblem size, phone legibility.

local WHITE = Color3.fromHex("FCF4FF")
local CORE = Color3.fromHex("E5AFFB")
local GLOW = Color3.fromHex("C77DFF")
local LIGHT = Color3.fromHex("E0AAFF")
local BODY = Color3.fromHex("5B2A86")
local RING = Color3.fromHex("702EAE")
local MARK = Color3.fromHex("E9A8FC")

local R06 = {}

R06.id = "R06"
R06.name = "Hex"

R06.MAX_STACKS = 3

-- Stacks to draw from the server Hx value (0 = no mark at all).
function R06.stacksOf(hx: number?): number
	if type(hx) ~= "number" then
		return 0
	end
	return math.clamp(math.floor(hx), 0, R06.MAX_STACKS)
end

R06.travel = {
	speed = 150, -- ProjectileFlight.Speed.R06; used only when the server stamp is missing
	emitters = {
		{ -- bolt body glow riding the shot
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, CORE }, { 1, GLOW } },
			rate = 24,
			lifetime = { 0.1, 0.14 },
			size = { { 0, 0.7 }, { 1, 0.25 } },
			transparency = { { 0, 0.25 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- wide horizontal streak behind the bolt
			kind = "emitter",
			texture = "dot",
			color = { { 0, CORE }, { 0.5, GLOW }, { 1, BODY } },
			rate = 60,
			lifetime = { 0.2, 0.3 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 0.7, 0.55 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 12,
			orientation = "VelocityParallel",
			squash = -0.8,
			spark = true,
			low = "halve",
		},
		{ -- ember tail: hot -> violet -> deep
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.4, GLOW }, { 1, BODY } },
			rate = 30,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 30,
			rotation = { 0, 360 },
			spark = true,
			low = "skip",
		},
	},
	core = { color = CORE, size = 0.6 }, -- neon fallback core (hexagon not buildable from emitters)
	trail = { color = GLOW, width = 0.5, lifetime = 0.2, lightEmission = 0.9, transparency = 0.4, low = "skip" },
}

R06.launch = {
	layers = {
		gather = { -- anticipation: violet motes closing onto the die rim
			kind = "emitter",
			texture = "dot",
			color = { { 0, GLOW }, { 1, WHITE } },
			burst = 6,
			lifetime = 0.1,
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 6,
			spark = true,
			low = "skip",
		},
		flecks = {
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, LIGHT }, { 1, GLOW } },
			burst = 3,
			lifetime = 0.15,
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 35,
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 30, layer = "flecks" } },
}

R06.impact = {
	layers = {
		flare = { -- L3 flare burst: brightest frame, ~100 ms
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.4, LIGHT }, { 1, GLOW } },
			burst = 3,
			lifetime = 0.1,
			size = { { 0, 0.8 }, { 0.4, 2.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.15 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
		},
		glow = { -- soft hot bloom over the stamp, gone at 300 ms
			kind = "emitter",
			texture = "implosion",
			color = { { 0, CORE }, { 0.3, GLOW }, { 1, BODY } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.2 }, { 0.3, 3.2 }, { 1, 0 } },
			transparency = { { 0, 0.25 }, { 0.35, 0.5 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
		ringIn = { -- L1 hex ring (inner 3.7): scales 0.6 -> 1 in 120 ms ease-out, fades by 570
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, LIGHT }, { 0.3, GLOW }, { 1, BODY } },
			burst = 2,
			lifetime = 0.57,
			size = { { 0, 2.2 }, { 0.21, 3.7 }, { 1, 3.7 } },
			transparency = { { 0, 0.85 }, { 0.2, 0.1 }, { 1, 1 } },
			orientation = "VelocityPerpendicular",
			speed = 0.01,
			flash = true,
		},
		ringOut = { -- L1 outer ring 6.0, same ease
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, GLOW }, { 1, BODY } },
			burst = 2,
			lifetime = 0.57,
			size = { { 0, 3.6 }, { 0.21, 6 }, { 1, 6 } },
			transparency = { { 0, 0.9 }, { 0.2, 0.3 }, { 1, 1 } },
			orientation = "VelocityPerpendicular",
			speed = 0.01,
			low = "skip",
		},
		ticks = { -- L2: ~12 plain dots round the ring (no glyphs)
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.3, LIGHT }, { 1, GLOW } },
			burst = 12,
			lifetime = 0.45,
			size = { { 0, 0.16 }, { 0.6, 0.16 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			speed = 12,
			drag = 6,
			spark = true,
			low = "halve",
		},
		ground = { -- L0 soft dark-violet disc (normal blend so it reads on bright ground)
			kind = "emitter",
			texture = "darkSmoke",
			color = { { 0, GLOW }, { 1, BODY } },
			burst = 1,
			lifetime = 0.57,
			size = { { 0, 3 }, { 0.2, 5.2 }, { 1, 5.2 } },
			transparency = { { 0, 0.8 }, { 0.2, 0.4 }, { 1, 1 } },
			lightEmission = 0,
			orientation = "VelocityPerpendicular",
			speed = 0.01,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flare" },
		{ t = 0, layer = "glow" },
		{ t = 0, layer = "ringIn" },
		{ t = 0, layer = "ticks" },
		{ t = 0, layer = "ground" },
		{ t = 40, layer = "ringOut" },
	},
}

-- Marks over a marked enemy: play with ctx.enemy and a long ctx.statusMs (the layers also end when the enemy is
-- gone) and R06.statusFor(R06.stacksOf(hx), isBoss). Marks pop in over 120 ms; boss marks are half bright.
-- Marks are stacked vertically for now (status layers have no sideways offset, fw_requests.md R06).
function R06.statusFor(stacks: number, boss: boolean): any
	local n = math.clamp(stacks, 1, R06.MAX_STACKS)
	local tint = if boss then BODY:Lerp(MARK, 0.5) else MARK
	local layers: { [string]: any } = {
		ground = { -- persistent rune ring under the enemy
			kind = "status",
			mesh = "Fx_Ring",
			roll = 0,
			color = if boss then BODY:Lerp(RING, 0.5) else RING,
			size = 3.7,
			offset = -0.6,
			low = "skip",
		},
		pop = { -- 100 ms pop flash (+8% scale feel) at the new mark
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 1, tint } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.6 }, { 0.5, 1.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			flash = true,
		},
	}
	local timeline: { { t: number, layer: string } } = { { t = 0, layer = "ground" }, { t = 0, layer = "pop" } }
	for i = 1, n do
		local name = "mark" .. i
		layers[name] = {
			kind = "status",
			mesh = "Fx_Ring",
			roll = 0,
			color = tint,
			size = if boss then 1.0 else 0.7,
			offset = 1.6 + (i - 1) * 0.8,
			flash = true,
		}
		table.insert(timeline, { t = 0, layer = name })
	end
	return { layers = layers, timeline = timeline }
end

R06.status = R06.statusFor(R06.MAX_STACKS, false) -- registry default (the largest stack)

-- Rune flash on a merge: emblem stand-in over a ground ring, SOFT blurred flare behind (never rays), dots ring.
R06.merge = {
	layers = {
		flare = { -- soft blurred flare: wide low-alpha glow, no rays (A5)
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.3, LIGHT }, { 1, GLOW } },
			burst = 2,
			lifetime = 0.45,
			size = { { 0, 1.5 }, { 0.3, 4.2 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.4, 0.55 }, { 1, 1 } },
			flash = true,
		},
		ring = { -- ground ring under the emblem
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, LIGHT }, { 0.4, GLOW }, { 1, BODY } },
			burst = 2,
			lifetime = 0.6,
			size = { { 0, 1.8 }, { 0.3, 4.6 }, { 1, 4.6 } },
			transparency = { { 0, 0.7 }, { 0.25, 0.1 }, { 1, 1 } },
			orientation = "VelocityPerpendicular",
			speed = 0.01,
		},
		dots = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.4, LIGHT }, { 1, GLOW } },
			burst = 12,
			lifetime = 0.5,
			size = { { 0, 0.16 }, { 0.6, 0.16 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			speed = 14,
			drag = 6,
			spark = true,
			low = "halve",
		},
		motes = { -- follow-through: a few lilac motes drifting up
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, LIGHT }, { 1, BODY } },
			burst = 5,
			lifetime = { 0.5, 0.8 },
			size = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 40,
			accel = Vector3.new(0, 1.5, 0),
			spark = true,
			low = "skip",
		},
		emblem = { -- hex + eye stand-in (circular ring mesh); lingers 600 ms
			kind = "mesh",
			mesh = "Fx_Ring",
			color = MARK,
			size = { { 0, 1.2 }, { 120, 3 }, { 450, 3 }, { 600, 3.2 } },
			transparency = { { 0, 0.6 }, { 120, 0.1 }, { 450, 0.2 }, { 600, 1 } },
			dur = 600,
			flash = true,
		},
	},
	timeline = {
		{ t = 0, layer = "flare" },
		{ t = 0, layer = "emblem" },
		{ t = 30, layer = "ring" },
		{ t = 60, layer = "dots" },
		{ t = 150, layer = "motes" },
	},
}

return R06
