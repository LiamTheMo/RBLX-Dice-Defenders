--!strict
-- C02 Needle, particle-emitter rework (R-044, research A6). Sheet C02-needle.png; rulings R-008 (soft round glow hit,
-- no old sparkle mesh, proc keyed on the server Boosted flag) and R-007/R-017 (sheet hex).
-- Palette: neutral white + one hue (steel blue #58779E from the scratch shadow); core near-white, glow hue-shifts
-- white -> pale steel #C9CED6 -> #58779E. Dominant shape: a soft round glow (no ring, per sheet). Proc adds three
-- unequal diagonal claw streaks echoing the top-face scratches (secondary, < 40% of the area).
-- Phases (ms): launch = anticipation glint 0-90, muzzle streaks 70; impact = core flash 0-100 (brightest, 3 frames
-- peak), glow to 300, sparks +30, dust follow-through +60 to ~560; proc = 60 ms contracting charge, then impact
-- with rays + claws + "+N" (no dust: the 6-emitter cap). Tier T2 (routine hit); one-shot well under 1.2 s. Stationary: no status, merge or accent.
-- Meshes: none. Only the `travel` core/glow are Neon parts (the framework's projectile body; an emitter cannot
-- ride a flight path through Layers.buildTravel), same white orb as the sheet, sized 0.5 core / 1.1 glow.
-- Sizes authored for a 4-stud die; texts come from server values only.

local WHITE = Color3.fromHex("FFFFFF")
local EDGE = Color3.fromHex("D9D9D9") -- sheet glow edge ~60%
local TRAIL = Color3.fromHex("BFBFBF")
local PALE = Color3.fromHex("C9CED6") -- sheet base
local STEEL = Color3.fromHex("58779E") -- sheet scratch shadow, the one hue

local C02 = {}

C02.id = "C02"
C02.name = "Needle"

-- "+N" from the server's flat proc damage (Config\Dice procFlat x class multiplier); nil without a value.
function C02.procText(flat: number?): string?
	if flat == nil or flat <= 0 then
		return nil
	end
	return ("+%d"):format(math.floor(flat + 0.5))
end

C02.travel = {
	speed = 170,
	core = { color = WHITE, size = 0.5 },
	glow = { color = EDGE, size = 1.1, transparency = 0.55, low = "skip" },
	trail = { color = TRAIL, width = 0.13, lifetime = 0.25, lightEmission = 0.8, transparency = 0.45, low = "skip" },
}

C02.launch = {
	layers = {
		glint = { -- anticipation: a small star swells for ~90 ms
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 1, EDGE } },
			burst = 1,
			lifetime = 0.09,
			size = { { 0, 0.1 }, { 0.7, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0.5 }, { 0.6, 0 }, { 1, 1 } },
			flash = true,
		},
		streaks = { -- muzzle: three tiny forward needles
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 1, PALE } },
			burst = 3,
			lifetime = { 0.08, 0.14 },
			size = { { 0, 0.3 }, { 1, 0 } },
			speed = { 14, 22 },
			spread = 14,
			drag = 4,
			squash = -0.9,
			orientation = "VelocityParallel",
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			spark = true,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "glint" }, { t = 70, layer = "streaks" } },
}

-- boost = 1 for ordinary hits, 1.25 for the proc (sizes, as the existing boost).
local function hitLayers(boost: number): { [string]: any }
	return {
		flash = { -- impact: brightest, 100 ms
			kind = "emitter",
			texture = "implosion",
			color = WHITE,
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 1.2 * boost }, { 0.5, 3.0 * boost }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } },
			flash = true,
		},
		glow = { -- the sheet's soft round glow: opaque to 100 ms, gone at 300 ms
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.35, PALE }, { 1, STEEL } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 1.6 * boost }, { 0.33, 2.0 * boost }, { 0.9, 2.0 * boost }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.33, 0.1 }, { 1, 1 } },
			flash = true,
		},
		sparks = {
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.4, PALE }, { 1, STEEL } },
			burst = if boost > 1 then 10 else 6,
			lifetime = { 0.2, 0.3 },
			size = { { 0, 0.5 }, { 1, 0 } },
			speed = { 14, 24 },
			spread = 180,
			drag = 6,
			orientation = "VelocityParallel",
			squash = -0.6,
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			spark = true,
		},
		dust = { -- follow-through; dark layer so the glow still reads on a bright tile
			kind = "emitter",
			texture = "smoke",
			color = { { 0, PALE }, { 1, STEEL } },
			burst = 2,
			lifetime = { 0.4, 0.5 },
			size = { { 0, 0.5 }, { 0.5, 1.0 }, { 1, 0 } },
			transparency = { { 0, 0.55 }, { 0.3, 0.6 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 180,
			rotSpeed = { -60, 60 },
			lightEmission = 0.1,
			low = "skip",
		},
	}
end

C02.impact = {
	layers = hitLayers(1),
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "glow" },
		{ t = 30, layer = "sparks" },
		{ t = 60, layer = "dust" },
	},
}

local procLayers = hitLayers(1.25)
procLayers.dust = nil
procLayers.charge = { -- anticipation: light contracts onto the target
	kind = "emitter",
	texture = "implosion",
	color = EDGE,
	burst = 1,
	lifetime = 0.06,
	size = { { 0, 3.0 }, { 1, 0.6 } },
	transparency = { { 0, 0.6 }, { 0.8, 0.1 }, { 1, 1 } },
	flash = true,
}
procLayers.claws = { -- three unequal diagonal streaks (lifetime range = unequal length)
	kind = "emitter",
	texture = "dot",
	color = { { 0, WHITE }, { 1, PALE } },
	burst = 3,
	lifetime = { 0.1, 0.2 },
	size = { { 0, 0.3 }, { 1, 0 } },
	speed = { 28, 44 },
	spread = 25,
	drag = 5,
	squash = -0.95,
	orientation = "VelocityParallel",
	transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
	spark = true,
}
procLayers.rays = { -- 8-point star behind the flash
	kind = "emitter",
	texture = "sparkles",
	color = { { 0, WHITE }, { 1, EDGE } },
	burst = 1,
	lifetime = 0.2,
	size = { { 0, 0.8 }, { 0.4, 2.8 }, { 1, 0 } },
	rotation = { 0, 360 },
	transparency = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	flash = true,
	low = "skip",
}
procLayers.bonus = {
	kind = "text",
	dur = 300,
	color = WHITE,
	format = function(ctx: any): string?
		return C02.procText(ctx.procFlat)
	end,
}

C02.proc = {
	layers = procLayers,
	timeline = {
		{ t = 0, layer = "charge" },
		{ t = 60, layer = "flash" },
		{ t = 60, layer = "glow" },
		{ t = 60, layer = "rays" },
		{ t = 60, layer = "bonus" },
		{ t = 70, layer = "claws" },
		{ t = 90, layer = "sparks" },
	},
}

return C02
