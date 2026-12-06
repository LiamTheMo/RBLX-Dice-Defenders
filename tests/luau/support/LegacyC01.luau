--!strict
-- C01 Pebble, reworked to the emitter-style rule (R-044, A6_pro_vfx.md). Sheet C01-pebble.png: grey plastic orb,
-- 4-point thin sparkle hit burst + soft halo gone by ~+300 ms, 3 yellow launch ticks, "+5%" over a Grunt (this hit
-- only). No merge, no accent, no persistent status (study section 1), so there is no merge/status phase.
-- Mesh layers: NONE. The only neon part is the `travel` orb (Layers.buildTravel has no emitter core); see fw_requests.
-- Tier T2 (routine hit; Common = core + glow + sparks + one dust layer). Dominant shape: thin 4-point cross
-- (two squashed dot streaks, unequal arms, no ring, no hooks - A5). Secondary (halo/dust/chips) < 40% of its area.
-- Phases (ms): anticipation = launch gather + ticks (0-100 ms) and the flight; impact = core flash 60 ms (peak),
-- cross 0-250, halo 30-330, chips 30-330 (follow-through), dust 70-570. Colour hot -> cool: white -> light grey
-- -> darker blue-grey. Textures: dot/implosion/square/darkSmoke (built-in). Sizes authored for a 4-stud die.
-- Low: spark/dust/ticks skipped, others halved; reduced motion drops chips, keeps the cross opaque >= 0.4.
-- Untested look (needs Studio): squashed `dot` forming the cross, bright-ground read of the dust layer.

local YELLOW = Color3.fromHex("FFC21A")
local WHITE = Color3.fromHex("F4F4F8")
local LIGHT = Color3.fromHex("C8CCD2")
local EDGE = Color3.fromHex("BEBEC6")
local MID = Color3.fromHex("8F949C")
local DARK = Color3.fromHex("6B6F76")

local C01 = {}

C01.id = "C01"
C01.name = "Pebble"

-- "+N%" from the server's per-hit multiplier (Config\Dice vsKind); nil when the hit had no bonus.
function C01.bonusText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	return ("+%d%%"):format(math.floor((mult - 1) * 100 + 0.5))
end

-- Plastic orb, no real trail on the sheet: a very short faint tracer only (A6 section 3).
C01.travel = {
	speed = 140, -- study: C01 140 studs/s; used only when the server Flight stamp is missing
	core = { color = Color3.fromHex("9A9A9A"), size = 0.96 },
	glow = { color = EDGE, size = 1.4, transparency = 0.75, low = "skip" },
	trail = { color = LIGHT, width = 0.3, lifetime = 0.12, lightEmission = 0.4, transparency = 0.6, low = "skip" },
}

C01.launch = {
	layers = {
		gather = { -- anticipation: soft disc collapsing onto the die
			kind = "emitter",
			texture = "implosion",
			color = { { 0, EDGE }, { 1, MID } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 1.6 }, { 1, 0.3 } },
			transparency = { { 0, 0.55 }, { 1, 1 } },
			low = "skip",
		},
		ticks = { -- 3 small uneven yellow ticks
			kind = "emitter",
			texture = "square",
			color = YELLOW,
			burst = 3,
			lifetime = { 0.08, 0.12 },
			size = { { 0, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 1, 2.5 },
			spread = 40,
			low = "skip",
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 0, layer = "ticks" } },
}

C01.impact = {
	layers = {
		core = { -- impact frame: brightest, 60 ms
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, LIGHT }, { 1, MID } },
			burst = 1,
			lifetime = 0.06,
			size = { { 0, 0.6 }, { 0.3, 1.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
			flash = true,
		},
		crossA = { -- long thin arm
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.35, LIGHT }, { 1, DARK } },
			burst = 1,
			lifetime = 0.25,
			size = { { 0, 0.3 }, { 0.3, 2.0 }, { 0.7, 1.6 }, { 1, 0 } },
			squash = 0.9,
			rotation = 8,
			transparency = { { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } },
			flash = true,
		},
		crossB = { -- shorter arm at ~90 deg, a frame later: unequal spikes
			kind = "emitter",
			texture = "dot",
			color = { { 0, WHITE }, { 0.35, LIGHT }, { 1, DARK } },
			burst = 1,
			lifetime = 0.22,
			size = { { 0, 0.3 }, { 0.3, 1.4 }, { 0.7, 1.1 }, { 1, 0 } },
			squash = 0.9,
			rotation = 98,
			transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
			flash = true,
		},
		halo = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, LIGHT }, { 1, DARK } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 0.5 }, { 0.6, 3 }, { 1, 0 } },
			transparency = { { 0, 0.5 }, { 1, 1 } },
			lightEmission = 0.3,
			flash = true,
			low = "skip",
		},
		chips = { -- pale grey bits that cool to the rock shadow
			kind = "emitter",
			texture = "square",
			color = { { 0, LIGHT }, { 1, DARK } },
			burst = 6,
			lifetime = { 0.25, 0.35 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
			speed = { 8, 16 },
			spread = 180,
			drag = 5,
			rotation = { 0, 360 },
			rotSpeed = { -90, 90 },
			lightEmission = 0.2,
			spark = true,
			low = "halve",
		},
		dust = { -- weight under the additive layers (bright-ground safe)
			kind = "emitter",
			texture = "darkSmoke",
			color = { { 0, MID }, { 1, Color3.fromHex("5A5E66") } },
			burst = 2,
			lifetime = { 0.45, 0.5 },
			size = { { 0, 0.5 }, { 0.5, 1.4 }, { 1, 0 } },
			transparency = { { 0, 0.55 }, { 0.3, 0.6 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 180,
			rotation = { 0, 360 },
			lightEmission = 0,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "core" },
		{ t = 0, layer = "crossA" },
		{ t = 17, layer = "crossB" },
		{ t = 30, layer = "halo" },
		{ t = 30, layer = "chips" },
		{ t = 70, layer = "dust" },
	},
}

-- Grunt bonus, played only when the server hit carries a bonus (ctx.vsMult > 1): rising yellow motes (buff shape)
-- and the "+N%" label. The number comes from the server multiplier, never the sheet's 5.
C01.proc = {
	layers = {
		motes = {
			kind = "emitter",
			texture = "dot",
			color = { { 0, Color3.fromHex("FFF1B8") }, { 0.4, YELLOW }, { 1, Color3.fromHex("C98A00") } },
			burst = 3,
			lifetime = 0.35,
			size = { { 0, 0.2 }, { 0.4, 0.4 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } },
			speed = { 3, 5 },
			spread = 15,
			accel = Vector3.new(0, 4, 0),
			lightEmission = 0.5,
			low = "skip",
		},
		bonus = {
			kind = "text",
			dur = 300,
			color = YELLOW,
			format = function(ctx: any): string?
				return C01.bonusText(ctx.vsMult)
			end,
		},
	},
	timeline = { { t = 30, layer = "motes" }, { t = 30, layer = "bonus" } },
}

return C01
