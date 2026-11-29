--!strict
-- L07 Sunder (Legendary), emitter-only (R-044, A6_pro_vfx.md). Sheet L07-sunder.png, study L07/study.md section 6.
-- R-025: sheet says Stationary + Merge None + no accent: NO floating axe, NO merge phase. The 5-hit counter is functional
-- server state (record Sk), so `status` is a minimal readout only: a small "n/5" label (no orbiting pips).
-- The sheet's projectile is "Pending": a minimal steel slash (one soft streak + red ember tail) derived from the hit art.
-- Hit (every hit): red main streak + 2 thin red scratches, steel 3 thin streaks behind, ALL ONE diagonal (rotation
-- SLASH_DEG, never mirrored pairs, never 4-fold). Trigger (5th hit, server Sk == every): `pre` wind-up gather (caller
-- starts it 300 ms before impact), then ONE vertical crack (steel core + red edge) 0-100 ms and chunk text "-N%" from the
-- server Chunk. The HP-bar ghost drain (Ti+100..+500) and counter reset stay the caller's gui (LegendaryFx).
-- Mesh layers: NONE (slashes = soft `flare` squashed to a thin streak at a fixed angle). Neon parts left: `travel` core
-- fallback only. Tier T1 proc. Dominant shape: the diagonal slash; secondary (flash, motes) < 40%.
-- Hues: red #B21F2D, steel #C8CDD4, shadow #494E58 + near-white flash neutral. Hot -> cool: white -> steel -> red -> shadow.
-- Phases (ms): launch gather 0-60; impact flash 0-90 (brightest), slashes expand to 100, gone by 300; proc crack 0-100,
-- text 100-700; status readout 600. Low: gather, scratches, motes, highlight skipped; reduced motion drops sparks and keeps
-- flashes >= 0.4. Needs Studio: thin-streak squash read, angle sign, bright-ground read.
-- Caller contract: proc on the Sk == every hit with ctx.chunkFrac = L07.chunkFraction(server Chunk, enemy max HP);
-- status readout per hit: Dice.Play("L07", "status", { cf = die, sk = record.Sk, every = Config pctHit.every }).

local WHITE = Color3.fromHex("F4F6F8")
local STEEL = Color3.fromHex("C8CDD4")
local RED = Color3.fromHex("B21F2D")
local SHADOW = Color3.fromHex("494E58")

local SLASH_DEG = 40 -- the ONE diagonal for every slash (up-right to down-left)
local THIN = 0.9 -- squash: thin streak

local function fade(from: Color3, mid: Color3, to: Color3): { { any } }
	return { { 0, from }, { 0.35, mid }, { 1, to } }
end

local L07 = {}

L07.id = "L07"
L07.name = "Sunder"
L07.every = 5 -- Config\Dice L07 pctHit.every; the live value comes from the record

-- Share of the enemy's max HP the server removed (chunk / maxHp), clamped; 0 when either is missing.
function L07.chunkFraction(chunk: number?, maxHp: number?): number
	if chunk == nil or maxHp == nil or chunk <= 0 or maxHp <= 0 then
		return 0
	end
	return math.clamp(chunk / maxHp, 0, 1)
end

-- "-N%" (one decimal at most: boss 0.5%), nil for no chunk.
function L07.chunkText(frac: number?): string?
	if frac == nil or frac <= 0 then
		return nil
	end
	return ("-%s%%"):format(tostring(math.floor(frac * 1000 + 0.5) / 10))
end

-- Counter readout "n/every" from the server hit counter; nil without a valid counter.
function L07.counterText(sk: number?, every: number?): string?
	if type(sk) ~= "number" or type(every) ~= "number" or sk < 1 or every < 1 then
		return nil
	end
	return ("%d/%d"):format(math.min(math.floor(sk), math.floor(every)), math.floor(every))
end

-- Minimal projectile: one soft steel slash at the hit angle + red ember tail.
L07.travel = {
	speed = 110, -- fallback only; the server Flight stamp wins
	emitters = {
		{
			kind = "emitter",
			texture = "flare",
			color = fade(WHITE, STEEL, STEEL),
			rate = 20,
			lifetime = 0.1,
			size = { { 0, 1.5 }, { 1, 1.1 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			rotation = { SLASH_DEG, SLASH_DEG },
			squash = THIN,
			lightEmission = 0.9,
			lockedToPart = true,
		},
		{
			kind = "emitter", -- ember tail: steel -> red -> shadow
			texture = "dot",
			color = { { 0, STEEL }, { 0.4, RED }, { 1, SHADOW } },
			rate = 30,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.22 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 20,
			spark = true,
			low = "halve",
		},
	},
	core = { color = STEEL, size = 0.5 }, -- fallback only
}

L07.launch = {
	layers = {
		gather = { -- anticipation
			kind = "emitter",
			texture = "dot",
			color = fade(STEEL, RED, SHADOW),
			burst = 4,
			lifetime = 0.06,
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 5,
			spark = true,
			low = "skip",
		},
		muzzle = {
			kind = "emitter",
			texture = "flare",
			color = fade(WHITE, STEEL, RED),
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 0.3 }, { 0.4, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 30, layer = "muzzle" } },
}

-- Every hit: flash first, red main streak + 2 scratches, steel 3 streaks; all one diagonal; expand then gone by 300 ms.
L07.impact = {
	layers = {
		flash = {
			kind = "emitter",
			texture = "implosion",
			color = fade(WHITE, STEEL, RED),
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 0.5 }, { 0.5, 1.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		main = { -- long red streak (the jagged one on the sheet)
			kind = "emitter",
			texture = "flare",
			color = fade(WHITE, RED, SHADOW),
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.8 }, { 0.33, 2.4 }, { 1, 2.6 } },
			transparency = { { 0, 0.05 }, { 0.33, 0.2 }, { 1, 1 } },
			rotation = { SLASH_DEG, SLASH_DEG },
			squash = THIN,
			flash = true,
		},
		scratches = { -- 2 thin parallel scratches, same angle
			kind = "emitter",
			texture = "flare",
			color = fade(STEEL, RED, SHADOW),
			burst = 2,
			lifetime = 0.25,
			size = { { 0, 0.6 }, { 0.4, 1.9 }, { 1, 2.0 } },
			transparency = { { 0, 0.15 }, { 0.4, 0.3 }, { 1, 1 } },
			rotation = { SLASH_DEG, SLASH_DEG },
			squash = 0.95,
			speed = { 0.4, 0.8 },
			spread = 4,
			low = "skip",
		},
		steel = { -- 3 thin steel streaks behind, same angle
			kind = "emitter",
			texture = "flare",
			color = fade(WHITE, STEEL, SHADOW),
			burst = 3,
			lifetime = 0.25,
			size = { { 0, 0.5 }, { 0.4, 1.8 }, { 1, 1.9 } },
			transparency = { { 0, 0.2 }, { 0.4, 0.35 }, { 1, 1 } },
			rotation = { SLASH_DEG, SLASH_DEG },
			squash = 0.95,
			speed = { 0.4, 0.9 },
			spread = 4,
		},
		motes = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, STEEL }, { 0.4, RED }, { 1, SHADOW } },
			burst = 4,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 3, 8 },
			spread = 180,
			drag = 3,
			spark = true,
			low = "skip",
		},
		hit = {
			kind = "highlight",
			dur = 90,
			color = RED,
			fill = { { 0, 0.5 }, { 90, 1 } },
			outline = { { 0, 0.4 }, { 90, 1 } },
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "main" },
		{ t = 0, layer = "scratches" },
		{ t = 0, layer = "steel" },
		{ t = 0, layer = "hit" },
		{ t = 30, layer = "motes" },
	},
}

-- Wind-up of the 5th hit (server: next hit carries the proc): motes pulled onto the enemy; caller plays it ~300 ms early.
L07.pre = {
	layers = {
		windup = {
			kind = "emitter",
			texture = "dot",
			color = fade(STEEL, RED, WHITE),
			burst = 8,
			lifetime = 0.3,
			size = { { 0, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			shape = "Sphere",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 6,
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "windup" } },
}

-- 5th hit (server Sk == every): one vertical crack (steel core, red edge) and the chunk text.
L07.proc = {
	layers = {
		crack = {
			kind = "emitter",
			texture = "flare",
			color = fade(WHITE, STEEL, STEEL),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1.2 }, { 0.25, 3.4 }, { 1, 3.4 } },
			transparency = { { 0, 0 }, { 0.25, 0.05 }, { 1, 1 } },
			rotation = { 0, 0 },
			squash = 0.97,
			flash = true,
		},
		edge = { -- red edge of the same crack
			kind = "emitter",
			texture = "flare",
			color = fade(RED, RED, SHADOW),
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1.2 }, { 0.25, 3.6 }, { 1, 3.6 } },
			transparency = { { 0, 0.2 }, { 0.25, 0.3 }, { 1, 1 } },
			rotation = { 0, 0 },
			squash = 0.92,
			flash = true,
		},
		chunk = {
			kind = "text",
			dur = 600,
			color = RED,
			format = function(ctx: any): string?
				return L07.chunkText(ctx.chunkFrac)
			end,
		},
	},
	timeline = {
		{ t = 0, layer = "crack" },
		{ t = 0, layer = "edge" },
		{ t = 100, layer = "chunk" },
	},
}

-- Counter readout (server Sk): tiny "n/5" label, no orbiting pips, no accent.
L07.status = {
	layers = {
		count = {
			kind = "text",
			dur = 600,
			color = STEEL,
			format = function(ctx: any): string?
				return L07.counterText(ctx.sk, ctx.every)
			end,
		},
	},
	timeline = { { t = 0, layer = "count" } },
}

return L07
