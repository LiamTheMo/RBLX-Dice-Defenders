--!strict
-- E02 Mirror, particle-emitter style (R-044, A6_pro_vfx.md). Source: _RD/dice/E02/study.md sections 6-7, sheet E02-mirror.png.
-- Projectile: smooth cyan-white orb with a short cyan streak. Hit = THREE SOFT camera-facing glows (0 small bright
-- glow, +100 ms larger soft ring, +300 ms faint huge ring), no sparks to speak of. Copy (server CopiedCell): a cyan
-- copy-glow shell on the die plus a link beam from the copy source die to this die. The old spiky Mirror_Flash,
-- diamond shards and glints are gone (not on the sheet, owner order).
-- Dominant shape: the soft ring-glow (hit) / the die-sized glow shell (copy); secondary (flecks, motes) <= 40%.
-- Colours (printed labels, R-017): teal #00FFE6 (fill), body #008C7A (deep end), white-cyan #EFFFFF (core). Hues: one
-- (teal) + near-white; colour over life: #EFFFFF -> #00FFE6 -> #008C7A.
-- Mesh layers: NONE (travel core is the neon-orb fallback only when no emitter could play). Beam: ribbons are the only
-- way to join two dice. Highlight: soft blue-white enemy lift on the hit.
-- Phases (ms): launch 0-100 | impact 0-100 glow + highlight, 100-300 ring, 300-600 faint ring | proc (copy) glow
-- 0-450, beam 0-300, motes to 800 | no status (instant ability), no merge of its own (merge copy = proc).
-- Tier T2 (hit). Low: flecks/motes/highlight/faint ring skipped; reduced motion drops `spark` layers, flashes >= 0.4.
-- Caller contract (copy): Dice.Play("E02","proc",{cf=dieCf, dieSize=die edge, from=sourceDiePart, to=thisDiePart})
-- when the server marker carries CopiedCell; from = the die at CopiedCell. CAUTION: that source is the LAST higher
-- die the server loop saw, not necessarily the max die (study finding 4); the beam shows "copied from here" only.
-- Nothing here changes damage, pips or timing: cosmetic, keyed on server values. No text layers.
-- Needs Studio for the look (soft rings on bright ground, copy shell size on the die, beam straightness, phone read).

local WHITE = Color3.fromHex("EFFFFF")
local TEAL = Color3.fromHex("00FFE6")
local DEEP = Color3.fromHex("008C7A")

local function fade(): { { any } }
	return { { 0, WHITE }, { 0.35, TEAL }, { 1, DEEP } }
end

local E02 = {}

E02.id = "E02"
E02.name = "Mirror"

E02.travel = {
	speed = 90, -- fallback only; the server Flight stamp wins
	emitters = {
		{ -- smooth orb body
			kind = "emitter",
			texture = "implosion",
			color = fade(),
			rate = 24,
			lifetime = 0.12,
			size = { { 0, 0.9 }, { 1, 0.2 } },
			transparency = { { 0, 0.05 }, { 0.6, 0.2 }, { 1, 1 } },
			lockedToPart = true,
		},
		{ -- short cyan streak behind it
			kind = "emitter",
			texture = "dot",
			color = fade(),
			rate = 50,
			lifetime = { 0.12, 0.18 },
			size = { { 0, 0.3 }, { 1, 0 } },
			transparency = { { 0, 0.15 }, { 0.7, 0.5 }, { 1, 1 } },
			speed = { 0.5, 2 },
			spread = 10,
			orientation = "VelocityParallel",
			squash = -0.8,
			spark = true,
			low = "halve",
		},
	},
	core = { color = WHITE, size = 0.45 },
	trail = { color = TEAL, width = 0.4, lifetime = 0.15, lightEmission = 0.9, transparency = 0.4, low = "skip" },
}

E02.launch = {
	layers = {
		gather = { -- anticipation: teal motes closing on the die
			kind = "emitter",
			texture = "dot",
			color = { { 0, TEAL }, { 1, WHITE } },
			burst = 5,
			lifetime = 0.1,
			size = { { 0, 0.2 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Inward",
			speed = 6,
			spark = true,
			low = "skip",
		},
		flash = {
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 1, TEAL } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.5 }, { 0.4, 1 }, { 1, 0 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			flash = true,
		},
	},
	timeline = { { t = 0, layer = "gather" }, { t = 30, layer = "flash" } },
}

-- Hit: three soft stages. Stage 1 is the brightest short frame; rings are camera-facing (sheet) and soft.
E02.impact = {
	layers = {
		flash = { -- stage 1 (0 ms): small bright ring-glow, <= 100 ms
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.4, WHITE }, { 1, TEAL } },
			burst = 1,
			lifetime = 0.1,
			size = { { 0, 0.6 }, { 0.5, 1.2 }, { 1, 0.9 } },
			transparency = { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } },
			flash = true,
		},
		lift = { -- enemy lit blue-white
			kind = "highlight",
			color = WHITE,
			dur = 200,
			fill = { { 0, 0.6 }, { 200, 1 } },
			outline = { { 0, 0.4 }, { 200, 1 } },
			low = "skip",
		},
		ring = { -- stage 2 (+100 ms): larger soft ring, brighter rim
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, WHITE }, { 0.3, TEAL }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.2,
			size = { { 0, 1.6 }, { 0.6, 3.4 }, { 1, 4 } },
			transparency = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
			flash = true,
		},
		faint = { -- stage 3 (+300 ms): faint huge ring, nearly transparent, gone by 600
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, TEAL }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.3,
			size = { { 0, 3.6 }, { 1, 5.4 } },
			transparency = { { 0, 0.75 }, { 0.4, 0.8 }, { 1, 1 } },
			low = "skip",
		},
		flecks = { -- small sparkle points on the lit enemy
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 1, TEAL } },
			burst = 4,
			lifetime = { 0.2, 0.35 },
			size = { { 0, 0.25 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } },
			speed = { 2, 5 },
			spread = 180,
			drag = 4,
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "flash" },
		{ t = 0, layer = "lift" },
		{ t = 100, layer = "ring" },
		{ t = 130, layer = "flecks" },
		{ t = 300, layer = "faint" },
	},
}

-- Copy (server CopiedCell, summon or merge): copy-glow shell on the die, link beam source -> die, motes follow.
-- Size is authored for a 4-stud die (ctx.dieSize scales it).
E02.proc = {
	layers = {
		shell = { -- cyan "mirror copy" glow forming around the die
			kind = "emitter",
			texture = "implosion",
			color = { { 0, WHITE }, { 0.3, TEAL }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.45,
			size = { { 0, 2 }, { 0.25, 4.6 }, { 1, 4 } },
			transparency = { { 0, 0.5 }, { 0.2, 0.25 }, { 1, 1 } },
			flash = true,
		},
		rim = { -- brighter rim that closes in on the die
			kind = "emitter",
			texture = "shockwave",
			color = { { 0, TEAL }, { 1, DEEP } },
			burst = 1,
			lifetime = 0.35,
			size = { { 0, 5.4 }, { 1, 3.6 } },
			transparency = { { 0, 0.8 }, { 0.3, 0.3 }, { 1, 1 } },
			low = "skip",
		},
		beamGlow = { -- from the copy source die to this die; straight ribbon (no curve option)
			kind = "beam",
			dur = 300,
			color = TEAL,
			width = { { 0, 0.4 }, { 300, 0.05 } },
			lightEmission = 1,
			transparency = 0.3,
		},
		beamCore = {
			kind = "beam",
			dur = 300,
			color = WHITE,
			width = { { 0, 0.14 }, { 300, 0.02 } },
			lightEmission = 1,
			transparency = 0.05,
		},
		motes = { -- follow-through: a few teal motes rising off the die
			kind = "emitter",
			texture = "sparkles",
			color = { { 0, WHITE }, { 0.4, TEAL }, { 1, DEEP } },
			burst = 5,
			lifetime = { 0.4, 0.7 },
			size = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 0 } },
			transparency = { { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } },
			speed = { 1, 3 },
			spread = 40,
			accel = Vector3.new(0, 1.5, 0),
			spark = true,
			low = "skip",
		},
	},
	timeline = {
		{ t = 0, layer = "beamGlow" },
		{ t = 0, layer = "beamCore" },
		{ t = 40, layer = "shell" },
		{ t = 80, layer = "rim" },
		{ t = 150, layer = "motes" },
	},
}

return E02
