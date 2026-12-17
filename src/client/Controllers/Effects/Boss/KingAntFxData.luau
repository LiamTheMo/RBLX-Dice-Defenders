--!strict
-- King Ant (W1B1, kit HiveSovereign) VFX data: palette, per-ability beats (telegraph / windup / cast / impact / aftermath
-- with the Feel calls of each beat), EmitterLayers specs, object looks (EggSac, Chrysalis), boss-moment tables and the pure
-- maths the runtime (KingAntFx) uses. Pure and headless-testable (tests/luau/kingantfx.spec.luau).
-- Authoring scale: boss layers are written for the 52-stud boss (Worlds.TargetHeight Boss) and multiplied by Scale(height) / 52
-- (EmitterLayers `k`); board / object layers are written in studs (a cell is 6 studs) and use k = 1.
-- Palette from BOSS_ABILITY_VFX_PROMPTS 2.6: acid green + lilac = life / wind, blood red = sting and frenzy, silk cream + sand = cocoon / egg.
-- All textures are existing FxTextures keys (our own painted sprites, look-alikes of the kit art); this pass uploads nothing (Uploads is empty on purpose).

local hex = Color3.fromHex

local D: any = {}

D.Palette = table.freeze({
	Body = hex("#2B2638"),
	Plate = hex("#4A4460"),
	Wing = hex("#B9B4D6"),
	Eye = hex("#FF2A2A"),
	Green = hex("#7BE06A"),
	Lilac = hex("#B78CFF"),
	Blood = hex("#B0121C"),
	Frenzy = hex("#FF3040"),
	Silk = hex("#C8B8A0"),
	SilkLight = hex("#E8DFCB"),
	Sand = hex("#C8B070"),
	Goo = hex("#6B5A2E"),
	Gale = hex("#8FA8C8"),
	Lift = hex("#B8D0E8"),
	Devour = hex("#6B1E2A"),
	Gold = hex("#D8C45A"),
	-- mockup colours added for the flat shapes (BOSS_VFX_REF_KINGANT G3)
	LeafGreen = hex("#6BD04A"),
	Acid = hex("#6CE030"),
	AcidMote = hex("#4CD037"),
	ShardBlue = hex("#5A6A90"),
	GaleBody = hex("#7FB4F0"),
	GalePale = hex("#7C90B8"),
	GoldMark = hex("#D8B050"),
	SilkViolet = hex("#C0A8F0"),
	Purple = hex("#9B5DE0"),
	Orchid = hex("#A855F7"),
	ThornPurple = hex("#B77AE8"),
	SpikeViolet = hex("#A070E0"),
	WebCream = hex("#D8D0B8"),
	ArrowBlue = hex("#8FB8E8"),
	Cold = hex("#8FD0FF"),
	Crimson = hex("#B0203C"),
	Red = hex("#E01020"),
	PadRed = hex("#D01020"),
	Slab = hex("#8A7F95"),
	Boulder = hex("#6A7C9E"),
	Ghost = hex("#6B3FA0"),
	ThornRed = hex("#E8283A"),
	CrystalRed = hex("#E02030"),
	DustLilac = hex("#8F6FB8"),
	Shard = hex("#5A3A8A"),
	Dark = hex("#1E1A28"),
})
local P = D.Palette

-- Sprites uploaded for King Ant (group 33284082, tools/enemies/w1/gen_ka_sprites.py): FxTextures key -> asset id.
D.Uploads = table.freeze({
	FxTex_KA_ThornRing = 115951532151991,
	FxTex_KA_RuneRing = 77765599891832,
	FxTex_KA_CrackNet = 85884131033943,
	FxTex_KA_GooSplat = 112117570528566,
	FxTex_KA_SpikeFan = 98152720275583,
	FxTex_KA_WebRing = 78678124888796,
	FxTex_KA_HexDome = 107575196635440,
	FxTex_KA_Plus = 94183661381566,
	FxTex_KA_Chevron = 101481083179709,
})
D.BossHeight = 52 -- authoring height of the boss-scaled sets (Scale = height / 52); the live boss is Worlds.TargetHeight.Boss = 15 -> 15 / 52
D.Variant = "GoblinKing" -- the BossFx / BossAbilityPlayer key of W1B1 (look W1B1)
D.Look = "W1B1"

-- The abilities of the kit (BossAbilityLib theme "Hive"); the spec checks this list against the library.
D.Abilities = table.freeze({ "WingGale", "BroodSac", "Chrysalis", "Updraft", "Devour", "HiveFrenzy" })

-- Live-effect budget (Fx.Run limiter slots for the whole King Ant, parts one effect may hold) and the cap on lane enemies that
-- get their own per-enemy bubble / aura (the rest get nothing, never gameplay).
D.Budget = table.freeze({
	Effects = 24,
	ObjectParts = 22,
	EnemyAuras = 6,
	EnemyAurasLow = 3,
	Ghosts = 5,
	GhostsLow = 2,
	Chips = 10,
	Slabs = 12,
	SlabsLow = 6,
	ChipsLow = 5,
})

-- Feel calls per beat: { name, args... } resolved by KingAntFx against Feel.luau (every call is guarded, reduced motion is Feel's job).
-- Numbers from GAME_FEEL_BOSS_PLAYBOOK 3.x and the per-ability (c) game-feel notes of BOSS_ABILITY_VFX_PROMPTS 3.1.
D.Beats = table.freeze({
	WingGale = table.freeze({
		Cast = 1.0,
		Clip = 1.8,
		Telegraph = table.freeze({
			From = 0,
			To = 1.0,
			What = "3 converging pale-blue crescent arcs on the lane, leaves and dust inhaled toward the boss",
			Shake = 0.1,
		}),
		Windup = table.freeze({
			From = 0.1,
			To = 1.0,
			What = "wing rim glow ramps, inhale particles, held breath in the last 0.25 s",
		}),
		Strike = table.freeze({
			From = 1.0,
			To = 1.12,
			What = "wings snap down: 3 crescent gust rings leave the boss down the lane (120 ms apart)",
			Feel = { { "Shake", 0.2 }, { "Shake", 0.2, 0.12 }, { "Shake", 0.2, 0.24 } },
		}),
		Impact = table.freeze({
			At = 1.1,
			What = "swap cells lift 0.4 stud and trade places in an arc with ghosts; silenced cells flash cold, wind-swirl, countdown ring",
			Feel = { { "Vignette", "Gale", 0.08, 40, 80, 80 } },
		}),
		Aftermath = table.freeze({
			From = 1.2,
			To = 1.8,
			What = "leaves and dust swept off the board, silence rings count down, shatter on release",
		}),
	}),
	BroodSac = table.freeze({
		Cast = 1.2,
		Clip = 2.0,
		Telegraph = table.freeze({
			From = 0,
			To = 1.2,
			What = "circle marker 4.5 route studs ahead grows in 120 ms and fills; silk lines from the mouth",
			Shake = 0,
		}),
		Windup = table.freeze({ From = 0.1, To = 1.2, What = "sand-yellow ball gathers in the mouth, jaw swells" }),
		Strike = table.freeze({ From = 1.2, To = 1.32, What = "a green goo glob arcs mouth -> marker in 120 ms" }),
		Impact = table.freeze({
			At = 1.3,
			What = "goo lands: splat ring, droplets, floor cracks; the egg sac sets with a 0.8 -> 1.25 -> 1.0 pop",
			Feel = { { "Shake", 0.25 }, { "HitStop", 2 }, { "Crack", 8, 400 }, { "Debris", 5 } },
		}),
		Aftermath = table.freeze({
			From = 1.4,
			To = 9,
			What = "sac wobble accelerates toward the hatch, hit counter, cracks grow per hit",
		}),
	}),
	Chrysalis = table.freeze({
		Cast = 1.5,
		Clip = 2.3,
		Telegraph = table.freeze({
			From = 0,
			To = 1.5,
			What = "large cream circle marker on the route, silk threads rise and spiral in",
		}),
		Windup = table.freeze({
			From = 0.3,
			To = 1.5,
			What = "crouch then rise: silk spirals from the boss to the marker",
		}),
		Strike = table.freeze({ From = 1.5, To = 1.65, What = "claws slam forward: silk lines whip and wrap" }),
		Impact = table.freeze({
			At = 1.6,
			What = "the cocoon closes 0 -> 1.1 -> 1.0; green tendril springs between cocoon and boss",
			Feel = { { "Shake", 0.3 }, { "HitStop", 4 }, { "Vignette", "Green", 0.15, 60, 120, 220 } },
		}),
		Aftermath = table.freeze({
			From = 1.7,
			To = 10,
			What = "1 Hz green pulse, motes rise cocoon -> boss, + burst per heal tick, boss regen glow",
		}),
	}),
	Updraft = table.freeze({
		Cast = 1.0,
		Clip = 1.8,
		Telegraph = table.freeze({
			From = 0,
			To = 1.0,
			What = "pale-blue up-arrow rings under every lane enemy, pulse 2 -> 4 Hz",
		}),
		Windup = table.freeze({ From = 0.1, To = 1.0, What = "wind lines rise along the lane, dust inhales" }),
		Strike = table.freeze({
			From = 1.0,
			To = 1.12,
			What = "one upward wing beat ripples the lane boss -> board",
			Feel = { { "Shake", 0.2 } },
		}),
		Impact = table.freeze({
			At = 1.1,
			What = "every lane enemy rises 1.5 studs in a pale-blue bubble over a swirling ring; shots spark off",
			Feel = {},
		}),
		Aftermath = table.freeze({
			From = 1.2,
			To = 3.1,
			What = "2 s hover with bob, then bubbles pop and they slam down: dust + shock ring, 3 s speed trail",
			Feel = { { "Shake", 0.15 } },
		}),
	}),
	Devour = table.freeze({
		Cast = 1.0,
		Clip = 1.8,
		Telegraph = table.freeze({
			From = 0,
			To = 1.0,
			What = "dark-red inhale at the jaws and a red ring at the boss' feet",
		}),
		Windup = table.freeze({
			From = 0.1,
			To = 1.0,
			What = "jaws splay, antennae spread, particles inhale into the mouth",
		}),
		Strike = table.freeze({
			From = 1.0,
			To = 1.12,
			What = "jaws snap shut: every eaten ant is yanked toward the mouth in a streak",
		}),
		Impact = table.freeze({
			At = 1.1,
			What = "each ant shrinks into the mouth with a red pop; green + heal motes and a lilac hex shield shell flash on the boss",
			Feel = { { "Shake", 0.15 }, { "HitStop", 3 } },
		}),
		Aftermath = table.freeze({
			From = 1.2,
			To = 1.8,
			What = "drifting dark-red specks, heal glow, shield settles to a thin rim",
		}),
	}),
	HiveFrenzy = table.freeze({
		Cast = 1.0,
		Clip = 1.8,
		Telegraph = table.freeze({
			From = 0,
			To = 1.0,
			What = "red chevron path strip boss -> dive end, red ring on every lane enemy",
			Shake = 0.1,
		}),
		Windup = table.freeze({
			From = 0.1,
			To = 1.0,
			What = "sprinter crouch, wings snapped open, red rim glow, rumble",
		}),
		Strike = table.freeze({
			From = 1.0,
			To = 1.3,
			What = "the boss shoots down the path leaving 3 purple afterimages, speed lines, dust trail",
			Feel = { { "Shake", 0.3 } },
		}),
		Impact = table.freeze({
			At = 1.3,
			What = "brake slide: dust cone, shock ring, floor gouges, red pulse; lane enemies gain a red aura for the haste",
			Feel = { { "Play", "RushImpact" }, { "Punch", -2, 150 }, { "Vignette", "Frenzy", 0.15, 40, 40, 120 } },
		}),
		Aftermath = table.freeze({
			From = 1.3,
			To = 7.3,
			What = "scuffs along the path, hasted enemies keep red aura + streaks for 6 s",
		}),
	}),
})

-- Boss-level moments (phases from BossKits.Phases From = 0.34 / 0.67 of the HP lost).
D.PhaseFrom = table.freeze({ 0.34, 0.67 })
D.Moments = table.freeze({
	-- The Feel presets already carry shake / hit stop / flash / slow-mo / punch (FeelLogic.Presets); these lists only add the King Ant extras.
	Spawn = table.freeze({
		Feel = { { "Shake", 0.15 }, { "Crack", 22, 900 }, { "Play", "SlamHeavy" } },
		Beats = { Crack = 0, Burst = 0.8, Land = 1.0, Downdraft = 1.15, Roar = 1.6 },
	}),
	Phase2 = table.freeze({ Feel = { { "Play", "PhaseChange" } }, Tint = "Green", RingSeconds = 0.7 }),
	Phase3 = table.freeze({
		Feel = { { "Play", "PhaseChange" }, { "Crack", 60, 1400 } },
		Tint = "Red",
		RingSeconds = 0.7,
	}),
	Death = table.freeze({ Feel = { { "Play", "BossDeath" } } }),
})

-- ===== layer specs (EmitterLayers.Play): every set is a REPLAY of a kit dump (KitDump/KingAnt_*.luau) through KingAnt_Replay =====
-- Which kit effect each set replays is in docs/BOSS_VFX_KINGANT.md. `s` scales kit sizes / speeds (kit effects are ~10 studs): boss sets are authored for
-- the 52-stud boss (the runtime multiplies by Scale(height)), board / object sets are in studs (a cell is 6 studs). Kit emitters with EmitCount are
-- bursts at EmitDelay, the others enabled Rate emitters over `dur`. Palette recolours only where the kit colour is grey / cyan / violet.
local Replay = require(script.Parent.KitDump.KingAnt_Replay)
local Wind01 = require(script.Parent.KitDump.KingAnt_Wind01)
local Wind01Beams = require(script.Parent.KitDump.KingAnt_Wind01Beams)
local Wind02 = require(script.Parent.KitDump.KingAnt_Wind02)
local Tornado = require(script.Parent.KitDump.KingAnt_Tornado01)
local BigCrack = require(script.Parent.KitDump.KingAnt_BigCrack01)
local Crack01 = require(script.Parent.KitDump.KingAnt_Crack01)
local Pull = require(script.Parent.KitDump.KingAnt_Pull)
local Blood = require(script.Parent.KitDump.KingAnt_BloodPunch01)
local Tech = require(script.Parent.KitDump.KingAnt_TechSphere)
local Shield = require(script.Parent.KitDump.KingAnt_ShieldBreak01)
D.KitDumps = table.freeze({
	Wind01 = Wind01,
	Wind01Beams = Wind01Beams,
	Wind02 = Wind02,
	Tornado01 = Tornado,
	BigCrack01 = BigCrack,
	Crack01 = Crack01,
	Pull = Pull,
	BloodPunch01 = Blood,
	TechSphere = Tech,
	ShieldBreak01 = Shield,
})
D.Replay = Replay

D.Layers = {}
local L: any = D.Layers

-- Faceted flat shapes (our KA_* sprites, FxTextures): ONE sprite per layer, hard edged, drawn flat on the floor (VelocityPerpendicular, emitted up)
-- or as a camera-facing badge. flat = one shot over `life` s, size s0 -> s (studs, boss sets are multiplied by k); flatHold = a held window of
-- overlapping 2 s sprites (fade in / out cross-fade into a steady shape). Sizes stay inside the arena cap (D.ArenaCap) on purpose.
local KB = 15 / 52 -- Scale of the 15-stud boss (Worlds.TargetHeight.Boss / 52); the spec checks it
local function flat(tex: string, o: { [string]: any }): { [string]: any }
	local tr = o.tr or 0.25
	local life = o.life or 1.2
	local m = if o.boss then 1 / KB else 1 -- boss: o.s is the size in studs AFTER the boss scale k (the runtime multiplies by KB)
	return {
		texture = tex,
		burst = 1,
		at = o.at or 0,
		lifetime = life,
		speed = 0.05,
		size = if (o.grow or 1) < 1
			then { { 0, (o.s0 or o.s) * m }, { o.grow, o.s * m }, { 1, o.s * m } } -- Roblox needs the last key at t=1
			else { { 0, (o.s0 or o.s) * m }, { 1, o.s * m } },
		transparency = { { 0, 1 }, { 0.12, tr }, { 0.7, tr }, { 1, 1 } },
		color = o.color,
		orientation = o.orient or "VelocityPerpendicular",
		lightEmission = o.le or 0.55,
		rotSpeed = o.spin,
		lockedToPart = o.lock,
		low = o.low,
	}
end
local function flatHold(tex: string, o: { [string]: any }): { [string]: any }
	local tr = o.tr or 0.3
	return {
		texture = tex,
		rate = 2,
		window = { 0, o.dur or 10 },
		hold = true,
		lifetime = 2,
		speed = 0.05,
		size = o.s,
		transparency = { { 0, 1 }, { 0.25, tr }, { 0.75, tr }, { 1, 1 } },
		color = o.color,
		orientation = o.orient or "VelocityPerpendicular",
		lightEmission = o.le or 0.55,
		rotSpeed = o.spin,
		lockedToPart = o.lock,
	}
end
-- camera-facing sparks (plus signs, diamonds, chevrons): bursts or held rates with a fixed size
local function badge(tex: string, o: { [string]: any }): { [string]: any }
	return {
		texture = tex,
		burst = o.burst,
		at = o.at or 0,
		rate = o.rate,
		window = if o.rate then { o.at or 0, (o.at or 0) + (o.dur or 1) } else nil,
		hold = o.hold,
		lifetime = o.life or 1,
		speed = o.speed or 0,
		spread = o.spread or 0,
		accel = o.accel,
		size = o.size,
		transparency = o.transp or { { 0, 1 }, { 0.15, 0.1 }, { 0.75, 0.2 }, { 1, 1 } },
		color = o.color,
		orientation = "FacingCamera",
		lightEmission = o.le or 0.5,
		rotation = o.rot,
		shape = o.shape,
		shapeRadius = o.radius,
		shapeStyle = if o.shape then "Volume" else nil,
		spark = o.spark,
		lockedToPart = o.lock,
	}
end
D.ArenaCap = 28 -- widest flat ring / floor shape in studs: the board is 5 x 3 cells of 6 = 30 x 18, so nothing flat goes past ~28 wide
D.BossScaled = table.freeze({ Entrance = true, FrenzyCrouch = true, FrenzyShock = true }) -- sets played with the boss scale k (flat sizes are in boss-authoring studs, see flat `boss`)

-- WingGale telegraph / windup: inhale streaks toward the boss + 2 tumbling green leaves (22 P1).
L.GaleInhale = {
	Replay.layer(
		Wind01Beams,
		"Wind1@Start",
		{ s = 6, rate = 8, dur = 1, color = P.Lift, speed = { 20, 28 }, shape = { "Disc", 38, "Surface", "Inward" } }
	),
	badge("FxTex_Leaf", {
		rate = 4,
		dur = 1,
		life = 1.4,
		speed = 14,
		spread = 40,
		size = { { 0, 1.6 }, { 1, 1.2 } },
		color = P.LeafGreen,
		rot = { 0, 360 },
		le = 0,
	}),
}
-- WingGale cast, cf up = lane direction: Wind-02 dust sweep + 10 leaves and 8 blue-grey chips carried down the lane (the crescent meshes are runtime).
L.GaleSweep = {
	Replay.layer(Wind02, "Smoke2", { s = 5, color = P.Gale, speed = { 60, 100 }, rate = 30, dur = 0.5 }),
	badge("FxTex_Leaf", {
		burst = 10,
		life = 1.6,
		speed = { 24, 60 },
		spread = 30,
		size = { { 0, 2 }, { 1, 1.4 } },
		color = P.LeafGreen,
		rot = { 0, 360 },
		le = 0,
	}),
	badge("FxTex_Chip", {
		burst = 8,
		life = 1.2,
		speed = { 20, 50 },
		spread = 35,
		size = { { 0, 1.8 }, { 1, 0.8 } },
		color = P.ShardBlue,
		rot = { 0, 360 },
		le = 0,
		spark = true,
	}),
}
-- flat gust dust at the boss's feet (cf up = world up): Tornado-01 Impact1 + Wind-01 Wind1 flat swirl, recoloured.
L.GaleRing = {
	Replay.layer(Tornado, "Impact1", { s = 4, dur = 0.3, color = P.Lift }),
	Replay.layer(Wind01, "Wind1", { s = 7, color = P.Lift }),
}
L.SwapLand = {
	Replay.layer(Wind01, "Wind1", { s = 0.35, color = P.Lift }),
	Replay.layer(Wind01, "Wind2", { s = 0.3, color = P.Gale, speed = { 5, 8 } }),
	Replay.layer(Wind02, "Smoke2", { s = 0.2, burst = 4, color = P.Gale, speed = { 6, 10 } }),
}
L.SilenceHit = {
	Replay.layer(Wind01Beams, "Smoke1@Start", { s = 1.1, burst = 2, color = P.Lift }),
	Replay.layer(Wind01Beams, "Wind1@Start", { s = 0.9, color = P.Lift }),
	Replay.layer(Wind01, "Wind1", { s = 0.4, color = P.Gale }),
}
L.SilenceShatter = { -- Shield-Break-01 (Specs, Shockwave, Specs2) in the lock colours
	Replay.layer(Shield, "Specs", { s = 1, rate = 60, dur = 0.2, color = P.Lift, speed = { 6, 10 } }),
	Replay.layer(Shield, "Shockwave", { s = 0.7, rate = 3, dur = 0.2, color = P.Lift }),
	Replay.layer(Shield, "Specs2", { s = 1.6, rate = 40, dur = 0.2, color = P.Gale, speed = { 5, 8 } }),
}
-- BroodSac: jagged 8-point goo splat (15 P4) on the Crack-01 floor cracks + Shield-Break droplets; the gold dashes are runtime.
L.GooLand = {
	flat("FxTex_KA_GooSplat", { s = 8, s0 = 3, grow = 0.25, life = 1.8, color = P.Green, tr = 0.12, le = 0.3, spin = 0 }),
	Replay.layer(Crack01, "Floor2", { s = 1.1, color = P.Goo }),
	Replay.layer(Crack01, "Floor1", { s = 1.1, color = P.Silk }),
	Replay.layer(
		Shield,
		"Specs",
		{
			s = 0.7,
			rate = 70,
			dur = 0.15,
			color = P.Green,
			speed = { 6, 12 },
			size = { { 0, 1.4 }, { 1, 0 } },
			spark = true,
		}
	),
}
L.SacBreak = { -- shell chunks fly (runtime) while the green flat ring + goo splat open on the floor (30 P3)
	Replay.layer(
		Shield,
		"Specs",
		{
			s = 1.2,
			rate = 70,
			dur = 0.2,
			color = P.Sand,
			speed = { 7, 12 },
			size = { { 0, 1.2 }, { 1, 0 } },
			spark = true,
		}
	),
	flat("FxTex_KA_GooSplat", { s = 10, s0 = 4, grow = 0.3, life = 1.6, color = P.Green, tr = 0.15, le = 0.3 }),
	flat("FxTex_KA_RuneRing", { s = 12, s0 = 5, grow = 0.4, life = 1.4, color = P.Green, tr = 0.2 }),
	Replay.layer(Shield, "Specs2", { s = 1.8, rate = 50, dur = 0.2, color = P.Goo, speed = { 6, 9 }, spark = true }),
	Replay.layer(Crack01, "Floor1", { s = 0.9, color = P.Goo }),
}
L.SacHatch =
	{ -- unbroken at 9 s: shell burst + goo splat and ring + Crack-01 floor crack + Big-Crack-01 Ash1 fountain
		Replay.layer(
			Shield,
			"Specs",
			{
				s = 1.4,
				rate = 80,
				dur = 0.25,
				color = P.Sand,
				speed = { 8, 14 },
				size = { { 0, 1.4 }, { 1, 0 } },
				spark = true,
			}
		),
		flat("FxTex_KA_GooSplat", { s = 10, s0 = 4, grow = 0.3, life = 1.6, color = P.Green, tr = 0.15, le = 0.3 }),
		flat("FxTex_KA_RuneRing", { s = 12, s0 = 5, grow = 0.4, life = 1.4, color = P.GoldMark, tr = 0.2 }),
		Replay.layer(Crack01, "Floor2", { s = 1.2, color = P.Goo }),
		Replay.layer(
			BigCrack,
			"Ash1",
			{ s = 0.3, rate = 70, dur = 0.2, color = P.Goo, speed = { 9, 15 }, spark = true }
		),
		Replay.layer(
			BigCrack,
			"Fire1",
			{ s = 0.3, rate = 50, dur = 0.2, color = P.Green, speed = { 9, 15 }, spark = true }
		),
	}
-- egg sac while it lives (window ends before the 9 s hatch): Tech Sphere Hex floaters + Center glow + Blue Ring pulse
L.SacIdle = {
	Replay.layer(
		Tech,
		"HexA",
		{ s = 0.5, rate = 7, dur = 9, hold = true, color = P.Green, speed = { 2, 5 }, spark = true }
	),
	Replay.layer(Tech, "Center", { s = 0.9, rate = 6, dur = 9, hold = true, color = P.Sand }),
	Replay.layer(Tech, "Blue Ring", { s = 0.6, rate = 2, dur = 9, hold = true, color = P.Green }),
}
-- BroodSac windup, cf at the mouth: sand-gold glow gathers (Pull Big Impact Effect / Ring) + HitLines drawn inward (15 P2).
L.SacSpitGather = {
	Replay.layer(Pull, "Big Impact Effect", { s = 4, rate = 14, dur = 1.1, color = P.GoldMark }),
	Replay.layer(
		Pull,
		"HitLines",
		{
			s = 3,
			rate = 30,
			dur = 1.1,
			color = P.Sand,
			speed = { 16, 26 },
			shape = { "Disc", 20, "Surface", "Inward" },
			spark = true,
		}
	),
}
-- Chrysalis windup: lilac silk spirals rising on the purple marker (18 P2 / P3).
L.SilkSpiral = {
	Replay.layer(Tornado, "Windspin1", { s = 0.55, rate = 22, dur = 1.4, emdir = "Top", color = P.SilkViolet }),
	Replay.layer(Tornado, "Windspin5", { s = 0.45, rate = 16, dur = 1.4, emdir = "Top", color = P.SilkLight }),
	Replay.layer(Tornado, "Windspin4", { s = 0.5, rate = 16, dur = 1.4, emdir = "Top", color = P.SilkViolet }),
	flatHold("FxTex_KA_WebRing", { s = 10, dur = 1.4, color = P.Purple, tr = 0.35 }),
}
-- Chrysalis closes (18 P4): a fan of purple spikes on the floor, the cream shell flash and ring
L.CocoonClose = {
	flat("FxTex_KA_SpikeFan", { s = 12, s0 = 4, grow = 0.3, life = 0.9, color = P.SpikeViolet, tr = 0.1 }),
	Replay.layer(Tech, "HexA", { s = 1.2, rate = 14, dur = 0.8, color = P.Lilac, speed = { 6, 12 }, spark = true }),
	Replay.layer(Tech, "Gold Ring", { s = 1.3, rate = 3, dur = 0.8, color = P.Silk }),
	Replay.layer(Tech, "Center", { s = 1.4, rate = 20, dur = 0.8, color = P.SilkLight }),
}
L.CocoonIdle = { -- silk web ring on the floor (24 P1), green glow, lilac diamonds
	Replay.layer(
		Tech,
		"HexA",
		{ s = 0.4, rate = 6, dur = 10, hold = true, color = P.Green, speed = { 2, 5 }, spark = true }
	),
	Replay.layer(Tech, "Center", { s = 0.35, rate = 3, dur = 10, hold = true, color = P.Green }),
	flatHold("FxTex_KA_WebRing", { s = 6, dur = 10, color = P.WebCream, tr = 0.4 }),
	badge("FxTex_M04_SuitDiamond", {
		rate = 2.5,
		dur = 10,
		hold = true,
		life = 1.8,
		speed = 3,
		spread = 20,
		accel = Vector3.new(0, 2, 0),
		size = { { 0, 1.1 }, { 1, 0.6 } },
		color = P.Lilac,
		le = 0.7,
	}),
}
L.CocoonBreak = {
	Replay.layer(
		Shield,
		"Specs",
		{
			s = 1.4,
			rate = 80,
			dur = 0.25,
			color = P.Silk,
			speed = { 8, 14 },
			size = { { 0, 1.4 }, { 1, 0 } },
			spark = true,
		}
	),
	flat("FxTex_KA_GooSplat", { s = 10, s0 = 4, grow = 0.3, life = 1.6, color = P.Green, tr = 0.12, le = 0.3 }),
	Replay.layer(Shield, "Specs2", { s = 2, rate = 50, dur = 0.25, color = P.Gold, speed = { 7, 10 }, spark = true }),
	Replay.layer(Tech, "HexB", { s = 1.2, rate = 40, dur = 0.2, color = P.Green, speed = { 6, 12 } }),
	Replay.layer(Tech, "Gold Ring", { s = 1.6, rate = 3, dur = 0.3, color = P.Gold }),
}
L.RegenAura = { -- the cocoon feeding the boss: Tech Sphere Hex + Center, held until the runtime cancels it
	Replay.layer(
		Tech,
		"HexA",
		{ s = 0.5, rate = 10, dur = 10, hold = true, color = P.Green, speed = { 3, 7 }, spark = true }
	),
	Replay.layer(Tech, "Center", { s = 1.2, rate = 8, dur = 10, hold = true, color = P.Green }),
}
L.HealTick = { -- the heal pulse above the boss on every regen tick
	Replay.layer(Tech, "Center", { s = 2.5, rate = 20, dur = 0.3, color = P.Green }),
	badge("FxTex_KA_Plus", {
		burst = 3,
		life = 0.9,
		speed = { 6, 12 },
		spread = 180,
		size = { { 0, 3 }, { 1, 1.5 } },
		color = P.LeafGreen,
		spark = true,
	}),
}
-- Updraft (27): wind streaks rise on the lane, chevron arrows over every lane enemy, rising chevrons and streaks while lifted, spikes on landing.
L.WindRise = {
	-- a column about 1.2 cells wide (kit sprite is 14 studs at s = 1), dim and half see-through so it never whites out the board
	Replay.layer(
		Tornado,
		"Windspin1",
		{ s = 0.5, rate = 14, dur = 1.4, emdir = "Top", color = P.Gale, le = 0.15, transp = { { 0, 1 }, { 0.2, 0.62 }, { 0.8, 0.7 }, { 1, 1 } } }
	),
	Replay.layer(
		Tornado,
		"Windspin5",
		{ s = 0.45, rate = 10, dur = 1.4, emdir = "Top", color = P.Gale, le = 0.15, transp = { { 0, 1 }, { 0.2, 0.7 }, { 0.8, 0.75 }, { 1, 1 } } }
	),
}
L.UpArrow = { -- telegraph over one lane enemy: giant pale-blue double chevron (about 1 cell wide, 1.3 cells tall)
	badge("FxTex_KA_Chevron", {
		rate = 2,
		dur = 1,
		life = 1,
		speed = 0,
		size = { { 0, 5 }, { 1, 7 } },
		color = P.ArrowBlue,
		transp = { { 0, 1 }, { 0.3, 0.45 }, { 0.8, 0.55 }, { 1, 1 } },
		le = 0.4,
	}),
}
L.LiftArrows = {
	badge("FxTex_KA_Chevron", {
		rate = 3,
		dur = 3.2,
		hold = true,
		life = 1.2,
		speed = 5,
		size = { { 0, 3.2 }, { 1, 3.2 } },
		color = P.ArrowBlue,
		transp = { { 0, 1 }, { 0.3, 0.4 }, { 1, 1 } },
	}),
	Replay.layer(Tornado, "Windspin5", { s = 0.14, rate = 8, dur = 3.2, hold = true, emdir = "Bottom", color = P.Gale }),
	badge("FxTex_Chip", {
		rate = 5,
		dur = 3.2,
		hold = true,
		life = 1,
		speed = { 1, 4 },
		spread = 180,
		size = { { 0, 0.7 }, { 1, 0.3 } },
		color = P.Cold,
		le = 0.6,
		spark = true,
	}),
}
L.LandShock = {
	Replay.layer(Crack01, "Floor1", { s = 0.5, color = P.Silk }),
	Replay.layer(Wind01, "Wind1", { s = 0.45, color = P.Lift }),
}
L.RushTrail = { -- the 3 s sprint after the landing: Wind-02 / Wind-01 blurred wind lines
	Replay.layer(Wind02, "Wind1", { s = 0.5, rate = 8, dur = 3, color = P.Lift }),
	Replay.layer(Wind02, "Smoke2", { s = 0.3, rate = 5, dur = 3, color = P.Gale, speed = { 4, 8 } }),
	Replay.layer(Wind01, "Wind2", { s = 0.25, rate = 8, dur = 3, color = P.Lift, speed = { 4, 8 } }),
}
-- Devour (red Pull stack): windup inhale at the mouth, the bite at the target (green plus signs, sparkles, diamonds: 14 P4), the pop where an ant was.
L.DevourInhale = {
	Replay.layer(Pull, "Lines2", { s = 4, rate = 24, dur = 1.1 }),
	Replay.layer(Pull, "Lines", { s = 3, rate = 14, dur = 1.1 }),
	Replay.layer(
		Pull,
		"HitLines",
		{ s = 4, rate = 40, dur = 1.1, speed = { 24, 36 }, shape = { "Disc", 30, "Surface", "Inward" }, spark = true }
	),
	Replay.layer(
		Pull,
		"Debris",
		{ s = 3, rate = 30, dur = 1.1, speed = { 18, 26 }, shape = { "Disc", 26, "Surface", "Inward" }, spark = true }
	),
}
L.DevourBite = {
	Replay.layer(Pull, "HitLines", { s = 5, burst = 24, spark = true }),
	Replay.layer(Pull, "Debris", { s = 3, burst = 30, spark = true }),
	badge("FxTex_KA_Plus", {
		burst = 2,
		life = 1.3,
		speed = { 4, 9 },
		spread = 180,
		size = { { 0, 7 }, { 1, 5 } },
		color = P.LeafGreen,
		le = 0.6,
		rot = 0,
	}),
	badge("FxTex_KA_Plus", {
		burst = 8,
		life = 1.2,
		speed = { 8, 20 },
		spread = 180,
		size = { { 0, 3.5 }, { 1, 2 } },
		color = P.LeafGreen,
		le = 0.6,
		rot = 0,
	}),
	badge("FxTex_Star4", {
		burst = 3,
		life = 1,
		speed = { 3, 8 },
		spread = 180,
		size = { { 0, 6 }, { 1, 2 } },
		color = P.LeafGreen,
		le = 0.9,
	}),
	badge("FxTex_M04_SuitDiamond", {
		burst = 4,
		life = 1.2,
		speed = { 8, 16 },
		spread = 180,
		size = { { 0, 4 }, { 1, 2 } },
		color = P.Lilac,
		le = 0.7,
		spark = true,
	}),
}
L.AntPop = {
	Replay.layer(Pull, "Small Impacts 2", { s = 0.5, rate = 40, dur = 0.1 }),
	Replay.layer(Pull, "Big Impact Effect", { s = 0.7, rate = 25, dur = 0.25 }),
	Replay.layer(Pull, "Debris", { s = 0.5, burst = 14, spark = true }),
	Replay.layer(Pull, "Hit", { s = 0.5, burst = 10, spark = true }),
}
-- HiveFrenzy (36): red ring and 5 red diamonds under the crouch, dust + boulders on the launch, hex ring + glowing crack web + dust cone on the brake.
L.FrenzyCrouch = {
	flat("FxTex_KA_RuneRing", { boss = true, s = 10, s0 = 5, grow = 0.5, life = 1.2, color = P.Red, tr = 0.2 }),
	badge("FxTex_M04_SuitDiamond", {
		burst = 5,
		life = 0.9,
		speed = { 14, 24 },
		spread = 25,
		size = { { 0, 3.5 }, { 1, 1.5 } },
		color = P.Frenzy,
		le = 0.8,
	}),
	Replay.layer(Crack01, "Floor2", { s = 3 }),
	Replay.layer(Wind01, "Wind1", { s = 3, color = P.Slab }),
}
L.FrenzyBrake = { -- cf up = path direction: the grey dust cone (boulders are runtime)
	Replay.layer(BigCrack, "Ash1", { s = 1.4, rate = 100, dur = 0.3, color = P.Slab, spark = true }),
	Replay.layer(Wind02, "Smoke2", { s = 3, color = P.Ghost }),
	Replay.layer(Wind01, "Wind2", { s = 3, color = P.Frenzy, spark = true }),
}
L.FrenzyShock = {
	flat("FxTex_KA_HexDome", { boss = true, s = 16, s0 = 6, grow = 0.3, life = 1.6, color = P.Red, tr = 0.3 }),
	flat("FxTex_KA_CrackNet", { boss = true, s = 14, s0 = 7, grow = 0.3, life = 2, color = P.Frenzy, tr = 0.2 }),
	Replay.layer(BigCrack, "Ash1", { s = 1.8, rate = 80, dur = 0.25, color = P.Slab, spark = true }),
	Replay.layer(Crack01, "Floor2", { s = 7 }),
}
L.HasteAura =
	{ -- red glow pad + streaks behind a hasted lane enemy (anchored on its part, 6 s): Pull LinesA / LinesB streaks
		Replay.layer(Pull, "LinesA", { s = 0.4, rate = 6, dur = 6, speed = { 8, 12 } }),
		Replay.layer(Pull, "LinesB", { s = 0.3, rate = 4, dur = 6, speed = { 8, 12 } }),
		flatHold("FxTex_SoftGlow", { s = 6, dur = 6, color = P.PadRed, tr = 0.45, lock = true }),
	}
-- Boss moments
L.Entrance =
	{ -- 13: purple hex crack ring (P1), lip ring, dust, thorn ring on the landing (P4), downdraft, screech spike shards (P5)
		flat("FxTex_KA_CrackNet", { boss = true, s = 10, s0 = 6, grow = 0.3, life = 2, color = P.Orchid, tr = 0.2 }),
		flat("FxTex_KA_RuneRing", { boss = true, s = 8, s0 = 5, grow = 0.4, at = 0.6, life = 1.4, color = P.Orchid, tr = 0.25 }),
		Replay.layer(BigCrack, "Ash1", { s = 2.2, at = 0.8, rate = 80, dur = 0.4, color = P.Slab, spark = true }),
		flat("FxTex_KA_ThornRing", { boss = true, s = 12, s0 = 6, grow = 0.4, at = 1.0, life = 1.4, color = P.ThornPurple, tr = 0.12 }),
		Replay.layer(Wind02, "Smoke2", { s = 5, at = 1.15, color = P.Gale }),
		flat("FxTex_KA_SpikeFan", { boss = true, s = 12, s0 = 5, grow = 0.4, at = 1.6, life = 0.9, color = P.Orchid, tr = 0.15 }),
	}
L.Idle = { -- 05: 8-9 green and lilac diamond motes drifting around the torso, nothing else (the ring is runtime)
	badge("FxTex_M04_SuitDiamond", {
		rate = 2.5,
		dur = 28,
		hold = true,
		life = 2,
		speed = 0.6,
		accel = Vector3.new(0, 1.5, 0),
		size = { { 0, 2.6 }, { 1, 1.6 } },
		color = P.AcidMote,
		le = 0.7,
		shape = "Sphere",
		radius = 20,
		transp = { { 0, 1 }, { 0.2, 0.15 }, { 0.8, 0.25 }, { 1, 1 } },
		lock = true,
	}),
	badge("FxTex_M04_SuitDiamond", {
		rate = 1.6,
		dur = 28,
		hold = true,
		life = 2,
		speed = 0.6,
		accel = Vector3.new(0, 1.2, 0),
		size = { { 0, 2.2 }, { 1, 1.4 } },
		color = P.Lilac,
		le = 0.7,
		shape = "Sphere",
		radius = 22,
		lock = true,
	}),
}
L.IdleRage = { -- phase 3 adds the red embers: Pull Hit / Debris
	Replay.layer(
		Pull,
		"Hit",
		{ s = 2.5, rate = 10, dur = 28, hold = true, accel = Vector3.new(0, 14, 0), spark = true }
	),
}
L.EyeGlow = { -- the breathing red eyes, anchored on the head: Pull Big Impact Effect + Ring 4
	Replay.layer(Pull, "Big Impact Effect", { s = 1.8, rate = 5, dur = 28, hold = true, lockedToPart = true }),
	Replay.layer(Pull, "Ring 4", { s = 1.4, rate = 3, dur = 28, hold = true, lockedToPart = true }),
}
L.WingBuzz = { -- phase change: wings blur, Wind-01 Wind2 / Wind-02 Wind1 off the wing parts
	Replay.layer(Wind01, "Wind2", { s = 2.2, rate = 12, dur = 1.2, color = P.Lilac, spark = true }),
	Replay.layer(Wind02, "Wind1", { s = 2.6, rate = 6, dur = 1.2, color = P.Lift }),
}
-- Phase 2 (03): the thorn crown (outer, motion-streak barbs) opens 0.3 -> 1.0 over 0.5 s, hex cracks inside, diamonds rise. Sizes are capped at the arena.
L.RoarRing = {
	flat("FxTex_KA_ThornRing", { s = 28, s0 = 9, grow = 0.5, life = 1.4, color = P.Acid, tr = 0.1 }),
	flat("FxTex_KA_CrackNet", { s = 18, s0 = 8, grow = 0.4, life = 2, color = P.Green, tr = 0.2 }),
	badge("FxTex_M04_SuitDiamond", {
		burst = 9,
		life = 1.8,
		speed = { 4, 10 },
		spread = 60,
		accel = Vector3.new(0, 3, 0),
		size = { { 0, 3 }, { 1, 2 } },
		color = P.Acid,
		le = 0.7,
		spark = true,
	}),
	Replay.layer(Wind01, "Wind1", { s = 8, color = P.Lift }),
}
-- Phase 3 (09): red thorn ring + the green glow crack branches, red crystal shards and green octahedra.
L.RoarRingRage = {
	flat("FxTex_KA_ThornRing", { s = 28, s0 = 9, grow = 0.5, life = 1.4, color = P.ThornRed, tr = 0.1 }),
	flat("FxTex_KA_CrackNet", { s = 28, s0 = 12, grow = 0.5, life = 2, color = P.Green, tr = 0.1, le = 0.8 }),
	badge("FxTex_CrystalShard", {
		burst = 12,
		life = 1.4,
		speed = { 10, 24 },
		spread = 60,
		accel = Vector3.new(0, -6, 0),
		size = { { 0, 3.5 }, { 1, 2 } },
		color = P.CrystalRed,
		le = 0.5,
		spark = true,
	}),
	badge("FxTex_M04_SuitDiamond", {
		burst = 8,
		life = 1.6,
		speed = { 4, 10 },
		spread = 60,
		accel = Vector3.new(0, 3, 0),
		size = { { 0, 3 }, { 1, 2 } },
		color = P.Acid,
		le = 0.7,
		spark = true,
	}),
}
L.Phase2Hold = { -- the settled phase floor: outer thorn ring, inner hex-crack ring, green diamonds (re-armed with the aura)
	flatHold("FxTex_KA_ThornRing", { s = 28, dur = 28, color = P.Acid, tr = 0.4 }),
	flatHold("FxTex_KA_CrackNet", { s = 18, dur = 28, color = P.Green, tr = 0.35 }),
}
L.Phase3Hold = {
	flatHold("FxTex_KA_ThornRing", { s = 28, dur = 28, color = P.ThornRed, tr = 0.35 }),
	flatHold("FxTex_KA_CrackNet", { s = 28, dur = 28, color = P.Green, tr = 0.3, le = 0.8 }),
}
L.DeathDissolve =
	{ -- Shield-Break-01 shatter at body height (the runtime stacks three) + Tech Sphere glow + Wind-01 puff
		Replay.layer(
			Shield,
			"Specs",
			{
				s = 5,
				rate = 60,
				dur = 1.2,
				color = P.Green,
				speed = { 14, 30 },
				size = { { 0, 3 }, { 1, 0 } },
				spark = true,
			}
		),
		Replay.layer(
			Shield,
			"Specs2",
			{
				s = 7,
				rate = 40,
				dur = 1.2,
				color = P.Lilac,
				speed = { 14, 28 },
				size = { { 0, 3 }, { 1, 0 } },
				spark = true,
			}
		),
		Replay.layer(Tech, "Center", { s = 3.5, rate = 4, dur = 1.2, color = P.Green }),
		badge("FxTex_M04_SuitDiamond", {
			burst = 8,
			life = 1.6,
			speed = { 6, 14 },
			spread = 180,
			accel = Vector3.new(0, 6, 0),
			size = { { 0, 2.4 }, { 1, 1.2 } },
			color = P.Lilac,
			le = 0.7,
			spark = true,
		}),
		Replay.layer(
			Wind01,
			"Wind2",
			{ s = 6, rate = 8, dur = 1.2, color = P.Green, speed = { 10, 24 }, spark = true }
		),
	}
L.DeathBurst = { -- 07: radial green spikes + broken thorn ring (P1), lilac dust ring on the collapse (P4), faint scorch ring that stays (P6)
	flat("FxTex_KA_SpikeFan", { s = 16, s0 = 6, grow = 0.4, life = 0.6, color = P.Green, tr = 0.3, le = 0.4 }),
	flat("FxTex_KA_ThornRing", { s = 18, s0 = 10, grow = 0.5, life = 0.9, color = P.Green, tr = 0.4, le = 0.35 }),
	flat("FxTex_KA_ThornRing", { s = 28, s0 = 8, grow = 0.5, at = 1.0, life = 1.2, color = P.DustLilac, tr = 0.3 }),
	flat("FxTex_KA_ThornRing", { s = 20, at = 1.9, life = 2, color = P.DustLilac, tr = 0.8, le = 0 }),
}
L.CoinGlints = { -- Shield-Break-01 Specs + Tech Sphere Gold Ring in gold
	Replay.layer(
		Shield,
		"Specs",
		{ s = 3, rate = 20, dur = 2, color = P.Gold, speed = { 2, 6 }, size = { { 0, 1.4 }, { 1, 0 } }, spark = true }
	),
	Replay.layer(Tech, "Gold Ring", { s = 0.5, rate = 3, dur = 2, color = P.Gold }),
}

-- ===== objects =====
-- Parts per object are Fx.Part meshes ("Fx_Orb" faceted ovoid body and core, "Fx_RingThick" silk bands / veins, "Fx_Spike" seams and
-- shell shards, "Fx_Ring" floor ring). Sizes in studs, a cell = 6 studs.
D.Objects = table.freeze({
	EggSac = table.freeze({
		Hits = 4,
		Body = Vector3.new(4.2, 5.6, 4.4), -- mockup 30/15/08: under 1 cell wide (~5 studs), translucent cream-sand ovoid
		Core = Vector3.new(2.1, 3, 2.2), -- pulsing acid-green core
		Veins = 3,
		Shards = 7,
		ShardColor = P.Goo,
		BodyColor = P.Sand,
		CoreColor = P.Green,
		Pop = { 0.8, 1.1, 1.0, 0.2 }, -- scale keys over seconds (spawn pop)
		WobbleHz = { 1.2, 6 }, -- wobble speed grows from the first to the second value toward the hatch (the hatch telegraph)
		WobbleDeg = 8,
		Layers = "SacIdle",
		Break = "SacBreak",
		Hatch = "SacHatch",
		Feel = table.freeze({
			Hit = { { "Shake", 0.05 } },
			Break = { { "HitStop", 5 }, { "Shake", 0.3 } },
			Hatch = { { "Shake", 0.3 }, { "Debris", 6 } },
		}),
	}),
	Chrysalis = table.freeze({
		Hits = 6,
		Body = Vector3.new(5.2, 8.4, 5.2), -- mockup 24/12/18: ~1 cell wide x 1.5 cells tall, dark-lilac husk
		Core = Vector3.new(2.2, 4.4, 2.2),
		Bands = 4, -- silk wraps
		Seams = 6, -- green-gold light slivers leaking from the seams
		Shards = 8,
		ShardColor = P.Silk,
		BodyColor = P.Ghost, -- dark lilac husk (the cream sphere overexposed)
		CoreColor = P.Green,
		Pop = { 0, 1.05, 1.0, 0.25 },
		PulseHz = 1,
		Layers = "CocoonIdle",
		Break = "CocoonBreak",
		Feel = table.freeze({
			Hit = { { "Shake", 0.05 } },
			Break = { { "HitStop", 5 }, { "Shake", 0.4 } },
			Place = { { "Shake", 0.3 }, { "HitStop", 4 } },
		}),
	}),
})
D.ObjectKinds = table.freeze({ EggSac = true, Chrysalis = true })

-- ===== pure maths =====

-- Effect scale of the boss: authored for D.BossHeight studs, clamped so a mis-measured model never explodes or vanishes.
function D.Scale(height: number?): number
	if type(height) ~= "number" or height ~= height or height <= 0 then
		return 1
	end
	return math.clamp(height / D.BossHeight, 0.25, 3)
end

-- Spawn pop of an object: 0..1 of its pop time -> scale (a, peak, 1) piecewise: start -> peak at 60%, peak -> 1 after.
function D.PopScale(pop: { number }, age: number): number
	local u = math.clamp(age / pop[4], 0, 1)
	if u < 0.6 then
		local t = u / 0.6
		return pop[1] + (pop[2] - pop[1]) * (1 - (1 - t) * (1 - t))
	end
	local t = (u - 0.6) / 0.4
	return pop[2] + (pop[3] - pop[2]) * t
end

-- Egg wobble: roll degrees `age` seconds in, `life` seconds to the hatch. Frequency ramps from Hz[1] to Hz[2], amplitude too (0.5 .. 1).
-- Integrates the frequency so the phase stays continuous.
function D.Wobble(age: number, life: number, hz: { number }, deg: number): number
	local u = math.clamp(age / math.max(life, 0.001), 0, 1)
	local f0, f1 = hz[1], hz[2]
	local phase = 2 * math.pi * (f0 * age + 0.5 * (f1 - f0) * age * u)
	return math.sin(phase) * deg * (0.5 + 0.5 * u)
end

-- Hatch progress 0..1 of an object whose server expiry is `expireAt` and which spawned at `spawnAt` (both on the match clock).
function D.Progress(now: number, spawnAt: number, expireAt: number?): number
	if expireAt == nil then
		return 0
	end
	return math.clamp((now - spawnAt) / math.max(expireAt - spawnAt, 0.001), 0, 1)
end

-- Position on the arc from a to b at u (0..1) rising `lift` studs at the middle; also returns the lateral side offset for the two dice of a pair.
function D.ArcPoint(a: Vector3, b: Vector3, u: number, lift: number): Vector3
	local p = a:Lerp(b, u)
	return p + Vector3.new(0, 4 * lift * u * (1 - u), 0)
end

-- Pairs of a Swap `Cells` list: { {c1, c2}, {c3, c4}, ... } (an odd tail is ignored).
function D.Pairs(cells: { number }?): { { number } }
	local out = {}
	local list = cells or {}
	for i = 1, #list - 1, 2 do
		table.insert(out, { list[i], list[i + 1] })
	end
	return out
end

-- The `Cells` of the Also entry with `Op` ("Swap"), or {}.
function D.AlsoCells(info: any, op: string): { number }
	local also = if type(info) == "table" then info.Also else nil
	for _, entry in also or {} do
		if type(entry) == "table" and entry.Op == op and type(entry.Cells) == "table" then
			return entry.Cells
		end
	end
	return {}
end

-- Phase (1..3) from the HP fraction left: the kit's phases open at 34% and 67% of the HP lost.
function D.PhaseOf(hp: number, maxHp: number): number
	if maxHp <= 0 then
		return 1
	end
	local lost = 1 - math.clamp(hp / maxHp, 0, 1)
	local phase = 1
	for i, from in D.PhaseFrom do
		if lost >= from - 1e-6 then
			phase = i + 1
		end
	end
	return phase
end

-- Hover offset of a lifted enemy `t` seconds after the lift began, `total` seconds hovering: back-out rise to `height`, small bob,
-- fast quad-in landing over `land` seconds at the end. 0 before the start and after the landing.
function D.Hover(t: number, total: number, height: number, land: number): number
	if t <= 0 or t >= total then
		return 0
	end
	local rise = math.clamp(t / 0.25, 0, 1)
	local c1, c3 = 1.70158, 2.70158
	local u = rise - 1
	local y = height * (1 + c3 * u * u * u + c1 * u * u)
	y += 0.15 * math.sin(t * 6) * rise
	local left = total - t
	if left < land then
		local f = left / land
		y *= f * f
	end
	return y
end

-- Wind chevron / crescent positions of the WingGale telegraph: n arcs converging from the boss toward the board, index i of n at time u (0..1).
function D.ArcAlong(i: number, n: number, u: number): number
	local base = i / (n + 1)
	return math.clamp(base + 0.3 * (1 - base) * u, 0.05, 0.95) -- drifts toward the board end of the lane
end

-- Telegraph pulse rate (Hz) of the Updraft rings: 2 Hz speeding to 4 Hz over the windup.
function D.PulseHz(u: number): number
	return 2 + 2 * math.clamp(u, 0, 1)
end

-- Seam / crack count visible after `hits` of `max` (starts with one hairline, all of `count` at the last hit).
function D.CracksShown(hits: number, max: number, count: number): number
	local done = math.clamp(max - hits, 0, max)
	return math.clamp(math.ceil(count * done / math.max(max, 1)), 0, count)
end

return D
