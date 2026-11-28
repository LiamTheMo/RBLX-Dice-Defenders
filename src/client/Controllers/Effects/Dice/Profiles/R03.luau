--!strict
-- R03 Volley (Rare), emitter style (R-044, A6_pro_vfx.md). Source: _RD/dice/R03/study.md section 6 + sheet
-- R03-volley.png: arrow-shaped red bolts with long soft red fade streaks; per bolt: hit (0 ms) white-cored spiky star
-- with ~12 red spikes, expand (+100) larger soft glow with faint spikes, halo fade (+300), gone. R-018: NO ground ring.
-- Bolt count follows the SERVER records (3 at class 1, 4 at class 10, 5 at class 15; fewer enemies repeat targets):
-- the caller flies one `travel` per record and plays `impact` per record, so nothing here assumes 3. R03.lanePlan(n)
-- gives the n lane offsets for any n; the sheet's "3" is never a literal. No text layer, no sheet number.
-- Colours (R-017 printed labels): base #FF3B3B, deep #D61F1F, highlight #FFFFFF; ember tail #B7192A (RarityStyles R03).
-- Hot -> cool: white -> #FF7A7A -> #FF3B3B -> #B7192A. Hues: red + deep red, white neutral.
-- Mesh layers: NONE. Arrowhead = a squashed `sparkles` streak on VelocityParallel (reads as a pointed dart), tail =
-- soft `implosion` + trail. Neon parts left: the `travel` core fallback and trail ribbon (cheapest tapered streak).
-- Tier T2 (Rare). Dominant shape: 12-spike star (flare rays + sparkles spikes); glow/halo <= 40% of its area.
-- Phases (ms): anticipation = launch gather 0-90 | impact: core flash 60 (brightest), spikes 0-150, expand glow
-- +100-300, follow-through halo +300-560 (faint, wide) | no proc/status/merge (sheet: none, stationary).
-- Low: gather, flare rays and halo skipped, spikes/embers halved; reduced motion drops `spark` layers, flashes >= 0.4.
-- Untested look (needs Studio): arrow read at phone size with 5 bolts overlapping, flare rays as spikes, bright ground.

local WHITE = Color3.fromHex("FFFFFF")
local HOT = Color3.fromHex("FFC9C9")
local SOFT = Color3.fromHex("FF7A7A")
local RED = Color3.fromHex("FF3B3B")
local DEEP = Color3.fromHex("D61F1F")
local EMBER = Color3.fromHex("B7192A")

local R03 = {}

R03.id = "R03"
R03.name = "Volley"

R03.LANE_STEP = 0.22 -- studs per lane at 4-stud die (study s3); caller multiplies by dieSize / 4

-- Lane offsets (in lane units) for n bolts of one volley, centred on 0: n=3 -> {-1, 0, 1}, n=4 -> {-1.5..1.5}.
-- Any n >= 1 works; n <= 0 or non-numbers give no lanes (no bolts drawn without a server record).
function R03.lanePlan(n: number?): { number }
	local out = {}
	local count = if type(n) == "number" then math.min(math.floor(n), 12) else 0
	for i = 1, count do
		table.insert(out, i - (count + 1) / 2)
	end
	return out
end

R03.travel = {
	speed = 150, -- ProjectileFlight.Speed.R03; used only when the server stamp is missing
	emitters = {
		{ -- arrowhead: pointed dart, streak lined up with travel
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.4, SOFT }, { 1, RED } },
			rate = 30,
			lifetime = 0.09,
			size = { { 0, 0.5 }, { 1, 0.15 } },
			transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
			squash = { { 0, -0.8 }, { 1, -0.5 } },
			orientation = "VelocityParallel",
			speed = 1,
			lockedToPart = true,
		},
		{ -- soft red body glow riding the shot
			kind = "emitter",
			texture = "implosion",
			color = { { 0, HOT }, { 0.5, RED }, { 1, DEEP } },
			rate = 20,
			lifetime = 0.12,
			size = { { 0, 0.5 }, { 1, 0.15 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- ember tail: hot -> red -> dark, the long fade streak
			kind = "emitter",
			texture = "dot",
			color = { { 0, HOT }, { 0.4, RED }, { 1, EMBER } },
			rate = 40,
			lifetime = { 0.15, 0.25 },
			size = { { 0, 0.18 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 15,
			spark = true,
			low = "halve",
		},
	},
	core = { color = Color3.fromHex("FFF6F6"), size = 0.45 }, -- neon fallback if the carrier cannot be borrowed
	trail = { color = RED, width = 0.3, lifetime = 0.15, lightEmission = 0.9, transparency = 0.4, low = "skip" },
}

R03.launch = {
	layers = {
		gather = { -- anticipation: red motes pulled onto the die before the volley leaves
			kind = "emitter",
			texture = "dot",
			color = { { 0, RED }, { 1, HOT } },
			burst = 8,
			lifetime = 0.09,
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 6,
			spark = true,
			low = "skip",
		},
		muzzle = { -- the bolts leave the die
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 1, RED } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.3 }, { 0.4, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 40, layer = "muzzle" } },
}

-- Per bolt record, at that bolt's enemy (repeats converge; lanes keep the bolts apart). Stages: hit 0, expand +100,
-- halo +300 (sheet). No ring (R-018).
R03.impact = {
	layers = {
		core = { -- impact frame: white-hot centre, brightest
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, SOFT }, { 1, RED } },
			burst = 1,
			lifetime = 0.06,
			size = { { 0, 0.4 }, { 0.3, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		rays = { -- flare ray star: the star's long spikes under the sparkles
			kind = "emitter",
			texture = "flare",
			color = { { 0, WHITE }, { 0.4, SOFT }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 0.6 }, { 0.4, 1.8 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			rotation = { 0, 360 },
			flash = true,
			low = "skip",
		},
		spikes = { -- ~12 spikes: unequal sparkles quads fanned around the centre
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.35, RED }, { 1, DEEP } },
			burst = 12,
			lifetime = 0.15,
			size = { { 0, 0.4 }, { 0.5, 1.2 }, { 1, 0 } },
			transparency = { { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } },
			rotation = { 0, 360 },
			speed = { 0, 2 },
			spread = 180,
			spark = true,
			low = "halve",
		},
		glow = { -- larger soft glow burst at the peak (+100), faint spikes ride it
			kind = "emitter",
			texture = "implosion",
			color = { { 0, SOFT }, { 0.3, RED }, { 1, EMBER } },
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 0.8 }, { 0.4, 2.6 }, { 1, 0 } },
			transparency = { { 0, 0.3 }, { 0.4, 0.4 }, { 1, 1 } },
			flash = true,
		},
		halo = { -- follow-through: very faint wide red halo, then gone
			kind = "emitter",
			texture = "glow",
			color = { { 0, RED }, { 1, EMBER } },
			burst = 1,
			lifetime = 0.26,
			size = { { 0, 2 }, { 0.5, 3.2 }, { 1, 0 } },
			transparency = { { 0, 0.6 }, { 0.4, 0.7 }, { 1, 1 } },
			flash = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "rays" },
		{ t = 0, layer = "spikes" },
		{ t = 100, layer = "glow" },
		{ t = 300, layer = "halo" },
	},
}

return R03
