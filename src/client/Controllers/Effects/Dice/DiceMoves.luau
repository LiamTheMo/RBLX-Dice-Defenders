--!strict
-- Move-marker routing table of the dice overhaul (docs/DICE_OVERHAUL_WIRING.md): which ability beats of a die's profile play
-- for each moveset move (`rec.Mv = "<Die>.<moveId>"`, Id = 0 records of Rules/Moveset), and where. Pure data + lookups, no
-- Instances; DiceWiring does the geometry. Beat numbers are `profile.beats.ability` indexes (the profile's own header table);
-- every index of `profile.moveBeats` appears here or in SKIPPED (tests/luau/dice_overhaul.spec.luau checks both).
--
-- Step fields:
--   idx   ability index to play
--   at    "die"   the die (centre frame; C04 / C05 use the die-top frame, see TOP_FRAME)
--         "tgt"   the marker's target enemy (rec.Tg, else the first of rec.Ids)
--         "tgtonly" the target only when it is still alive (a dead Dread enemy has no part to draw on: nothing plays)
--         "second" the second enemy of the marker (the first when it has one)
--         "ground" the target's ground point
--         "each"  every enemy of rec.Ids (at most EACH_MAX, 30 ms apart, one throttle key each)
--         "victims" only the damaged enemies from rec.Ids (same cap and spacing)
--         "visual" only the status recipients explicitly listed in rec.VisualIds
--         "cells" actual friendly cells from rec.Cl, or rec.Sw.A/B with cells = "Sw"
--   max   optional full-quality recipient cap (bounded by EACH_HARD_MAX)
--         "lane"  the die toward the target, aimed down the lane (a die-frame cf looking at the target)
--         "centre" the lane centre on the ground
--         "zone"   the server zone position on the lane, if supplied
--         "finishes" server positions of executed enemies, including those already gone
--         "origin" the recorded source enemy's lane position, including after it dies
--   ms    delay after the marker (a 7a / 7b pair: the second beat starts when the first ends)
--   loop  seconds a LOOP beat is held (cancelled with the die / enemy / Clear; DiceWiring replaces a running one)
--   boss  alternative idx when the target is a Boss
--   glow  seconds the ornament is held lit (OrnamentPlayer.SetGlow)
--   feel  restrained camera accent of an ultimate (env.feel(name); Shake / HitStop only, gated off on Reduced Motion by Feel)
--   from  "die": the beat connects the die model to the victim
--         "trigger": the live trigger enemy only (never substitute a victim for a removed corpse)
--         "tgt": the beat also gets ctx.from = the target part and ctx.to = the first rec.Ids enemy (flights between enemies)
--         "origin": source position carried by the marker; "prior": preceding selected enemy; "chain": preceding enemy or the die

export type Step = {
	idx: number,
	at: string,
	ms: number?,
	loop: number?,
	boss: number?,
	glow: number?,
	from: string?,
	feel: string?,
	max: number?,
	cells: string?,
}

local DiceMoves = {}

DiceMoves.EACH_MAX = 6
DiceMoves.EACH_HARD_MAX = 8
DiceMoves.EACH_GAP_MS = 30
-- Second Vow refreshes on every hit. Show the self cue once per three-second buff window.
DiceMoves.REPEAT_GAP = table.freeze({
	["S04.second"] = 3,
	["L09.guilty"] = 1.5,
	["L11.rush"] = 2,
	["M08.flow"] = 2,
}) :: { [string]: number }
-- profile att_offset frames: the die top for these two, the die centre for every other overhaul die
DiceMoves.TOP_FRAME = table.freeze({ C04 = true, C05 = true })

local function s(idx: number, at: string, extra: { [string]: any }?): Step
	local step: any = { idx = idx, at = at }
	for k, v in extra or {} do
		step[k] = v
	end
	return step
end

DiceMoves.MAP = {
	C01 = {
		splash = { s(1, "die"), s(2, "tgt", { ms = 560 }) },
		fill = { s(3, "die") },
		fillBig = { s(4, "die") },
		overflow = { s(5, "die"), s(6, "lane", { ms = 300 }) },
	},
	C02 = {
		echo = { s(1, "tgt") },
		rush = { s(2, "die"), s(3, "die", { loop = 1.5 }) },
		flurry = { s(4, "victims"), s(5, "die"), s(6, "victims", { ms = 400 }) },
	},
	C03 = {
		quake = { s(1, "die"), s(2, "victims", { ms = 500 }) },
		crack = { s(3, "tgt") },
		slam = { s(4, "die"), s(5, "lane", { ms = 500 }), s(6, "victims", { ms = 500 }) },
		aftershock = { s(1, "die"), s(2, "victims", { ms = 500 }) },
	},
	C04 = {
		rend = { s(1, "each") },
		pair = { s(2, "die", { glow = 1 }) },
		orbit = { s(3, "die"), s(4, "victims", { from = "die" }) },
	},
	C05 = {
		mark = { s(1, "tgt") },
		last = { s(2, "ground"), s(3, "tgt", { ms = 500 }), s(4, "ground", { ms = 750 }) },
		pierce = { s(5, "lane"), s(6, "victims", { ms = 90 }) },
	},
	C06 = {
		ribbon = { s(2, "each", { from = "chain" }) },
		undertow = { s(3, "each") },
		squall = { s(4, "tgt") },
		whirlpool = { s(5, "zone", { loop = 5 }) },
	},
	C07 = {
		jump = { s(3, "victims", { from = "origin" }) },
		static = { s(4, "tgt") },
		flash = { s(5, "victims") },
		thunder = { s(6, "tgt") },
		storm = { s(7, "victims", { from = "prior" }) },
	},
	C08 = {
		scissor = { s(1, "victims") },
		ambush = { s(2, "tgt") },
		gore = { s(3, "tgt") },
		charge = { s(4, "victims") },
	},
	C09 = {
		mark = { s(1, "tgt") },
		peck = { s(2, "victims") },
		caw = { s(3, "die") },
		warn = { s(4, "die") },
		flock = { s(5, "die"), s(6, "victims") },
	},
	C10 = {
		sweep = { s(1, "victims", { from = "chain" }) },
		bounce = { s(2, "victims", { from = "chain" }) },
		carry = { s(3, "victims") },
		heartstring = { s(4, "die"), s(5, "victims", { from = "chain" }) },
	},
	C11 = {
		surge = { s(1, "die") },
		dash = { s(2, "victims") },
		relay = { s(3, "die") },
		scramble = { s(4, "die") },
		lap = { s(5, "die"), s(6, "victims") },
	},
	C12 = {
		shove = { s(1, "tgt") },
		slam = { s(2, "victims") },
		rescue = { s(3, "tgt") },
		snatch = { s(4, "tgt") },
		crush = { s(5, "tgt"), s(6, "zone") },
	},
	C13 = {
		tag = { s(1, "tgt") },
		scribe = { s(2, "die") },
		scatter = { s(3, "victims") },
		seal = { s(4, "tgt") },
		rain = { s(5, "die"), s(6, "victims") },
	},
	C14 = {
		lucky = { s(1, "die") },
		punt = { s(2, "tgt") },
		bounty = { s(3, "die") },
		giant = { s(4, "die") },
		jackpot = { s(5, "die") },
	},
	C15 = {
		reroll = { s(1, "tgt") },
		hot = { s(2, "die") },
		gift = { s(3, "die") },
		sevens = { s(4, "victims") },
		imprint = { s(5, "die") },
	},
	C16 = {
		echo = { s(1, "tgt") },
		ghost = { s(2, "victims") },
		drum = { s(3, "victims") },
		afterglow = { s(4, "die") },
		chorus = { s(5, "victims") },
	},
	C17 = {
		ring = { s(1, "victims") },
		shout = { s(2, "die"), s(3, "tgt") },
		reverb = { s(4, "victims") },
		heel = { s(5, "tgt") },
		bellow = { s(6, "die"), s(7, "victims") },
	},
	C18 = {
		throw = { s(1, "victims") },
		momentum = { s(2, "die") },
		spin = { s(3, "tgt"), s(4, "victims") },
	},
	C19 = {
		patch = { s(1, "die") },
		reverse = { s(2, "die") },
		mend = { s(3, "die") },
		reversal = { s(4, "die") },
		stitch = { s(5, "cells") },
	},
	C20 = {
		curse = { s(1, "tgt") },
		hammer = { s(2, "tgt") },
		spread = { s(3, "victims") },
		rain = { s(4, "die"), s(5, "victims") },
	},
	R01 = {
		rankup = { s(1, "die"), s(2, "tgt", { ms = 250 }) },
		pass = { s(3, "each") },
		exam = { s(4, "die"), s(5, "tgt", { loop = 10 }) },
		judgement = { s(6, "lane"), s(7, "each", { ms = 350 }) },
	},
	R02 = {
		stipend = { s(1, "die") },
		bounty = { s(2, "die", { boss = 3 }) },
		freebie = { s(4, "die") },
		spoils = { s(5, "die") },
		jackpot = { s(6, "die"), s(7, "die", { ms = 900 }) },
	},
	R03 = {
		brood = { s(1, "victims", { from = "trigger" }), s(2, "victims", { ms = 250 }) },
		gnaw = { s(3, "victims", { from = "tgt" }) },
		frenzy = { s(4, "die", { loop = 4 }) },
		colony = { s(5, "die"), s(6, "victims", { ms = 160, from = "die", max = 8 }) },
		hatch = { s(7, "cells") },
	},
	R04 = {
		triplebite = { s(1, "victims", { from = "die" }) },
		lockjaw = { s(2, "tgt") },
		glare = { s(3, "die"), s(4, "tgt", { loop = 8 }) },
		packhowl = { s(5, "die") },
		fangstorm = { s(6, "victims", { from = "die" }) },
		hellbite = { s(7, "lane"), s(8, "victims", { ms = 500, from = "die" }) },
	},
	R05 = {
		brittle = { s(3, "tgt") },
		rime = { s(4, "tgt") },
		patch = { s(5, "zone", { loop = 5 }) },
		fog = { s(6, "die"), s(7, "visual", { loop = 3.125 }) },
	},
	R06 = {
		bloom = { s(15, "origin"), s(16, "victims") },
		venom = { s(17, "tgt") },
		numb = { s(18, "tgt") },
		nightbloom = { s(19, "die"), s(20, "visual", { loop = 10 }) },
	},
	R07 = {
		bomb = { s(1, "tgt") },
		finale = { s(2, "die"), s(3, "victims") },
		cadence = { s(4, "die") },
		encore = { s(5, "tgt") },
		tempo = { s(6, "cells") },
		score = { s(7, "die"), s(8, "victims") },
	},
	R08 = {
		bite = { s(1, "victims") },
		spark = { s(2, "die"), s(3, "victims", { loop = 3.75 }) },
		bloodfire = { s(4, "origin"), s(5, "victims", { loop = 3.75 }) },
		nap = { s(6, "die", { loop = 6 }) },
		rage = { s(7, "die", { loop = 12.5 }), s(8, "visual", { loop = 12.5 }) },
	},
	R09 = {
		whip = { s(1, "victims", { from = "tgt" }) },
		flip = { s(2, "victims") },
		bind = { s(3, "tgt") },
		knot = { s(4, "tgt"), s(5, "victims", { from = "tgt" }) },
		ballet = { s(6, "die"), s(7, "victims") },
	},
	R10 = {
		gaze = { s(1, "tgt") },
		scald = { s(2, "tgt") },
		steam = { s(3, "tgt"), s(4, "victims") },
		grudge = { s(5, "victims") },
		omen = { s(6, "die"), s(7, "victims") },
	},
	R11 = {
		heavy = { s(1, "tgt"), s(2, "victims") },
		well = { s(3, "zone", { loop = 4 }) },
		weight = { s(4, "tgt") },
		crescendo = { s(5, "tgt") },
		finale = { s(6, "die"), s(7, "victims") },
	},
	R12 = {
		throw = { s(1, "victims") },
		skewer = { s(2, "victims") },
		["return"] = { s(3, "victims") },
		shelter = { s(4, "die") },
		ghosts = { s(5, "die"), s(6, "victims"), s(7, "zone", { loop = 5 }) },
	},
	R13 = {
		beam = { s(1, "tgt", { from = "die" }), s(2, "victims", { from = "tgt" }) },
		charge = { s(3, "victims", { from = "die" }) },
		pool = { s(4, "zone", { loop = 3 }) },
		comet = { s(5, "die"), s(6, "victims", { from = "die", ms = 150 }) },
	},
	R14 = {
		drop = { s(1, "zone", { loop = 3 }) },
		hush = { s(2, "tgt") },
		dim = { s(3, "die") },
		fold = { s(4, "victims") },
		wide = { s(5, "zone", { loop = 4 }) },
		nightfall = { s(6, "die"), s(7, "zone", { loop = 8 }) },
	},
	R15 = {
		clap = { s(1, "victims") },
		swap = { s(2, "cells", { cells = "Sw" }) },
		again = { s(3, "cells", { cells = "Sw" }) },
		slide = { s(4, "cells") },
		slam = { s(5, "victims") },
		encore = { s(6, "cells", { cells = "Sw" }) },
	},
	R16 = {
		vow = { s(1, "die"), s(2, "victims"), s(6, "victims", { ms = 250 }) },
		tithe = { s(3, "die") },
		forfeit = { s(4, "die"), s(5, "victims", { from = "die" }) },
	},
	E01 = {
		echo = { s(1, "tgt") },
		rise = { s(2, "die") },
		surge = { s(3, "die") },
		extract = { s(4, "die"), s(5, "die", { loop = 20, glow = 20 }) },
	},
	E02 = {
		kneel = { s(1, "tgt") },
		threshold = { s(2, "tgt") },
		tribute = { s(3, "origin"), s(4, "die", { ms = 400 }) },
		prostrate = { s(5, "each") },
		reckoning = { s(6, "die"), s(7, "victims", { ms = 300 }) },
	},
	E03 = {
		spikes = { s(1, "zone") },
		rime = { s(2, "tgt") },
		coldsnap = { s(3, "tgt") },
		holdline = { s(4, "tgt") },
		ricochet = { s(5, "lane"), s(6, "victims", { ms = 150 }) },
		deepwinter = { s(7, "lane"), s(8, "centre"), s(9, "each", { ms = 200 }) },
	},
	E04 = {
		nova = { s(10, "die"), s(11, "victims", { ms = 110 }) },
		pool = { s(4, "zone") },
		spiral = { s(5, "victims", { from = "prior" }) },
		beast = { s(7, "lane"), s(6, "zone", { ms = 140 }) },
		sky = { s(8, "die"), s(9, "victims", { ms = 180 }) },
	},
	E05 = {
		toll = { s(1, "tgt") },
		drag = { s(2, "victims", { from = "die" }) },
		quake = { s(3, "zone") },
		vigil = { s(4, "tgt") },
		absolution = { s(5, "tgt"), s(6, "zone", { ms = 230 }) },
	},
	E06 = {
		scent = { s(1, "tgt") },
		gash = { s(2, "victims") },
		ripple = { s(3, "tgt") },
		ruin = { s(4, "victims"), s(5, "die", { ms = 180 }) },
	},
	E07 = {
		rescue = { s(5, "tgt") },
		grip = { s(6, "tgt") },
		well = { s(7, "zone"), s(8, "victims") },
		throw = { s(9, "victims", { from = "die" }) },
	},
	E08 = {
		recital = { s(1, "die"), s(2, "victims", { from = "die", ms = 120 }) },
		note = { s(3, "die") },
		verse = { s(4, "die") },
		haunt = { s(5, "centre") },
		duet = { s(6, "die") },
		encore = { s(7, "die") },
		finale = { s(8, "die"), s(9, "victims", { ms = 130, from = "prior" }) },
	},
	E09 = {
		bubble = { s(1, "tgt") },
		burst = { s(2, "tgt"), s(3, "victims", { ms = 90 }) },
		rush = { s(4, "die") },
		dent = { s(5, "tgt") },
		quake = { s(6, "tgt"), s(7, "zone", { ms = 170 }) },
	},
	E10 = {
		bite = { s(1, "die") },
		toad = { s(2, "victims", { from = "die" }) },
		pounce = { s(3, "victims") },
		nue = { s(4, "victims") },
		flood = { s(5, "zone"), s(6, "die") },
		litter = { s(1, "die") },
	},
	E11 = {
		touch = { s(3, "tgt") },
		stitch = { s(4, "die") },
		unmake = { s(5, "finishes") },
		reshape = { s(4, "die") },
		remold = { s(6, "victims", { from = "die" }), s(7, "die") },
	},
	E12 = {
		deep = { s(1, "tgt") },
		flash = { s(2, "tgt") },
		rush = { s(3, "die") },
		quake = { s(4, "tgt") },
		calm = { s(5, "victims"), s(6, "die") },
	},
	L01 = {
		dive = { s(1, "victims") },
		gorge = { s(2, "die") },
		gorgebrute = { s(3, "die") },
		molt = { s(4, "die") },
		brood = { s(5, "die"), s(6, "cells", { ms = 300 }) },
		brood2 = { s(5, "die"), s(6, "cells", { ms = 450 }) },
		wingslash = { s(7, "victims") },
		feast = { s(12, "tgt") },
		apex = {
			s(8, "tgt", { feel = "L01apex" }),
			s(9, "die"),
			s(10, "die", { loop = 8, glow = 8 }),
			s(11, "tgt", { ms = 450 }),
		},
	},
	L02 = {
		crush = { s(1, "tgt") },
		chant = { s(2, "die") },
		blast = { s(9, "victims") },
		pyre = { s(3, "zone"), s(4, "zone", { loop = 5 }) },
		collapse = {
			s(5, "tgtc", { feel = "L02collapse" }),
			s(6, "tgtc", { ms = 400 }),
			s(8, "tgtc", { ms = 700 }),
			s(7, "die"),
		},
	},
	M01 = {
		breath = { s(1, "each") },
		contagion = { s(2, "origin"), s(3, "victims", { ms = 200, from = "origin" }) },
		terror = { s(4, "visual"), s(5, "visual", { ms = 300, loop = 4 }) },
		wyrm = { s(6, "visual") },
		sovereign = { s(6, "visual") },
		reign = { s(8, "die"), s(9, "each", { boss = 10 }) },
		nightmare = { s(8, "die"), s(9, "each", { boss = 10 }) },
		wail = { s(7, "die", { feel = "M01roar" }), s(8, "die"), s(9, "each", { boss = 10 }) },
		roar = {
			s(7, "die", { feel = "M01roar" }),
			s(8, "die"),
			s(9, "each", { boss = 10 }),
			s(11, "die", { ms = 200 }),
		},
	},
	S03 = {
		drain = { s(1, "die") },
		rise = { s(2, "origin") },
		reckon = { s(3, "die") },
		cower = { s(4, "tgt") },
		seize = { s(5, "tgt") },
		chainbolt = { s(6, "lane"), s(7, "each", { ms = 150 }) },
		muster = {
			s(8, "die", { glow = 1 }),
			s(11, "lane", { ms = 350 }),
			s(12, "centre", { ms = 800, feel = "S03muster" }),
			s(9, "die", { ms = 1000, loop = 10, glow = 10 }),
		},
		march = { s(10, "victims") },
	},
	S04 = {
		slash = { s(1, "tgt") },
		bladeoath = { s(2, "die") },
		flyingblade = { s(3, "lane") },
		oathedge = { s(4, "die", { glow = 0.5 }) },
		challenge = { s(5, "tgt"), s(6, "tgt", { loop = 8 }) },
		retort = { s(7, "die") },
		second = { s(13, "die") },
		bladestorm = { s(8, "die") },
		swornblades = { s(8, "die") },
		crimsonvow = {
			s(11, "die", { glow = 1 }),
			s(9, "tgt", { ms = 150 }),
			s(10, "tgt", { ms = 950, feel = "S04vow" }),
			s(12, "die", { ms = 1600 }),
		},
	},
	L05 = {
		stomp = { s(1, "tgt") },
		tremor = { s(2, "die") },
		roar = { s(3, "die") },
		aftershock = { s(4, "origin") },
		muster = { s(5, "die") },
		missiles = { s(6, "victims", { max = 3 }) },
		rampage = { s(7, "die", { feel = "L05rampage" }), s(8, "tgtc", { ms = 500 }), s(9, "tgtc", { ms = 500 }) },
	},
	L06 = {
		echo = { s(1, "tgt") },
		slip = { s(2, "die") },
		strike = { s(3, "victims", { max = 1 }) },
		pact = { s(4, "die") },
		twin = { s(5, "victims", { max = 1 }) },
		outofbody = { s(6, "die", { feel = "L06outofbody" }), s(7, "die", { ms = 350 }) },
	},
	L07 = {
		seal = { s(1, "tgt") },
		lattice = { s(2, "tgt") },
		panic = { s(3, "visual") },
		realm = { s(4, "centre", { feel = "L07realm" }), s(5, "centre", { ms = 500 }) },
		implode = { s(5, "centre") },
	},
	L08 = {
		learnG = { s(1, "die") },
		learnB = { s(2, "die") },
		learnK = { s(3, "die") },
		turn = { s(4, "tgt") },
		chip = { s(5, "victims") },
		prime = { s(6, "die") },
		reckon = { s(7, "die") },
		halo = { s(8, "die") },
		verdict = { s(9, "tgtc", { feel = "L08verdict" }), s(10, "tgtc", { ms = 500 }) },
	},
	L03 = {
		split = { s(1, "tgt") },
		fan = { s(2, "die") },
		reach = { s(3, "lane") },
		moonmark = { s(4, "visual") },
		crimson = { s(5, "centre"), s(6, "visual", { ms = 300 }) },
		eclipse = { s(7, "die", { feel = "L03eclipse" }), s(8, "each", { ms = 500 }), s(9, "finishes", { ms = 720 }) },
	},
	L04 = {
		train = { s(5, "lane"), s(6, "each", { ms = 450 }) },
		doze = { s(7, "tgt") },
		sync = { s(8, "die") },
		fullbeam = { s(9, "lane", { feel = "L04beam" }), s(10, "each", { ms = 350 }) },
		whistle = { s(8, "die"), s(5, "lane", { ms = 200 }), s(6, "each", { ms = 650 }) },
		express = { s(5, "lane"), s(6, "each", { ms = 450 }) },
	},
	-- Mythic identity build (docs/_archive/DICE_IDENTITY_VFX_BUILD_MYTHIC.md): M02 Solstice, M03 Hellrush, M04 Twin Void.
	M02 = {
		slash = { s(1, "each") },
		step = { s(2, "lane"), s(1, "victims", { ms = 110, max = 4 }) },
		kindle = { s(3, "die") },
		twelve = { s(4, "die"), s(5, "each", { ms = 300 }) },
		eight = { s(6, "die"), s(1, "victims", { ms = 130 }) },
		clear = { s(7, "tgt") },
		dawn = { s(8, "die", { feel = "M02dawn" }), s(9, "lane", { ms = 700 }), s(10, "each", { ms = 1500 }) },
	},
	M03 = {
		rush = { s(1, "die") },
		peak = { s(2, "die") },
		lane = { s(3, "lane") },
		feed = { s(4, "die") },
		leash = { s(5, "die") },
		rake = { s(6, "victims") },
		cross = { s(7, "tgt") },
		overdrive = {
			s(8, "die"),
			s(9, "victims", { ms = 400, max = 7, feel = "M03overdrive" }),
			s(10, "die", { ms = 1400 }),
		},
	},
	M04 = {
		gather = { s(1, "tgt") },
		red = { s(2, "tgt") },
		purple = { s(3, "lane"), s(4, "tgt", { ms = 500 }) },
		rift = { s(5, "zone", { loop = 4 }) },
		collapse = {
			s(6, "die"),
			s(7, "lane", { ms = 700, feel = "M04collapse" }),
			s(8, "centre", { ms = 1500 }),
			s(5, "zone", { loop = 6 }),
		},
	},
	M05 = {
		trick = { s(1, "tgt") },
		cards = { s(2, "victims", { from = "die" }) },
		encore = { s(3, "tgt") },
		finale = { s(4, "die"), s(5, "lane", { ms = 450, feel = "M05finale" }), s(6, "centre", { ms = 1000 }) },
	},
	M06 = {
		thorn = { s(1, "ground") },
		spore = { s(2, "ground") },
		wildbloom = { s(3, "die"), s(4, "each", { ms = 300 }) },
		harvest = { s(5, "die"), s(6, "lane", { ms = 600, feel = "M06harvest" }), s(7, "centre", { ms = 1300 }) },
	},
	-- Raid update (docs/DICE_ROSTER_V3.md): L09 L10 M07 S05 drop in the Culling raid, L12 L13 M09 S06 in Shibuya, L11 M08 come from rolls.
	L09 = {
		verdict = { s(1, "tgt") },
		guilty = { s(2, "tgt") },
		strike = { s(3, "victims") },
		confiscate = { s(4, "tgt") },
		court = { s(5, "centre"), s(6, "centre", { ms = 450 }) },
		sentence = { s(7, "die"), s(8, "tgtc", { ms = 600, feel = "L09sentence" }) },
	},
	L10 = {
		impact = { s(1, "ground") },
		accrete = { s(2, "die") },
		starfall = { s(3, "victims") },
		orbit = { s(4, "victims") },
		horizon = { s(5, "zone", { loop = 4 }) },
		collapse = { s(6, "die"), s(7, "centre", { ms = 650, feel = "L10collapse" }) },
	},
	L11 = {
		still = { s(1, "tgt") },
		rush = { s(2, "die") },
		reel = { s(3, "lane") },
		sync = { s(4, "die") },
		doubletake = { s(5, "tgt") },
		directorscut = { s(4, "die") },
		jumpcut = { s(6, "victims") },
		freezeframe = { s(7, "die"), s(8, "centre", { ms = 500, feel = "L11freeze" }) },
	},
	L12 = {
		store = { s(1, "die") },
		rocket = { s(2, "victims") },
		cannon = { s(3, "die"), s(4, "lane", { ms = 350 }) },
		strings = { s(5, "each") },
		spare = { s(6, "die") },
		absolute = { s(7, "die"), s(8, "lane", { ms = 750, feel = "L12absolute" }), s(9, "each", { ms = 900 }) },
	},
	L13 = {
		gnaw = { s(1, "tgt") },
		shoal = { s(2, "victims") },
		frenzy = { s(3, "die") },
		riptide = { s(4, "centre") },
		lagoon = { s(5, "zone", { loop = 5 }) },
		swallow = { s(6, "die"), s(7, "centre", { ms = 600, feel = "L13swallow" }) },
	},
	M07 = {
		nullify = { s(1, "tgt") },
		chain = { s(2, "victims") },
		soulcut = { s(3, "tgt") },
		threepart = { s(4, "victims") },
		reaper = { s(5, "die") },
		behead = { s(6, "tgt") },
		heavenfall = { s(7, "die"), s(8, "tgtc", { ms = 600, feel = "M07heavenfall" }) },
	},
	M08 = {
		absorb = { s(1, "die") },
		flow = { s(2, "tgt") },
		swarm = { s(3, "victims") },
		tide = { s(4, "centre") },
		possess = { s(5, "tgt") },
		legion = { s(6, "victims") },
		eye = { s(7, "zone", { loop = 5 }) },
		spiral = { s(8, "die"), s(9, "lane", { ms = 800, feel = "M08spiral" }), s(10, "centre", { ms = 1400 }) },
	},
	M09 = {
		measure = { s(1, "tgt") },
		ratio = { s(2, "victims") },
		point = { s(3, "tgt") },
		collapse = { s(4, "centre") },
		seventenths = { s(5, "victims") },
		grid = { s(6, "centre") },
		closing = { s(7, "die", { glow = 1 }), s(8, "tgtc", { ms = 800, feel = "M09closing" }) },
	},
	S05 = {
		queen = { s(1, "die", { glow = 1 }), s(2, "tgtc", { ms = 800, feel = "S05queen" }) },
		claw = { s(3, "victims") },
		borrow = { s(4, "die") },
		blades = { s(5, "victims") },
		vowfield = { s(6, "centre") },
		purelove = {
			s(7, "die", { glow = 1 }),
			s(8, "lane", { ms = 650, feel = "S05purelove" }),
			s(9, "each", { ms = 900 }),
		},
	},
	S06 = {
		lava = { s(1, "tgt") },
		scorch = { s(2, "tgt") },
		vents = { s(3, "zone", { loop = 4 }) },
		beetles = { s(4, "victims") },
		eruption = { s(5, "each") },
		crater = { s(6, "centre") },
		skyfall = { s(7, "die", { glow = 1 }), s(8, "centre", { ms = 800, feel = "S06skyfall" }) },
	},
	S07 = {
		stitch = { s(1, "each") },
		unravel = { s(2, "centre", { glow = 1, feel = "S07unravel" }), s(3, "centre", { ms = 350 }) },
		fist = { s(4, "tgt") },
		crown = { s(5, "die") },
		masterpiece = { s(6, "die", { glow = 1 }), s(7, "centre", { ms = 450 }) },
		spools = { s(8, "zone", { loop = 5 }) },
	},
	S01 = {
		tug = { s(1, "tgt") },
		lift = { s(2, "tgt") },
		beam = { s(3, "zone"), s(4, "zone", { ms = 600, loop = 4 }) },
		warden = { s(5, "tgt") },
		tithe = { s(6, "origin") },
		escort = { s(7, "die") },
		armada = { s(8, "each") },
		descent = { s(9, "lane") },
		abduct = {
			s(10, "centre", { glow = 1 }),
			s(11, "each", { ms = 700 }),
			s(12, "centre", { ms = 1700, feel = "S01abduct" }),
			s(13, "centre", { ms = 2300 }),
		},
	},
	S02 = {
		volley = { s(1, "tgt") },
		cleave = { s(2, "tgt") },
		sweep = { s(3, "lane") },
		scar = { s(4, "tgt") },
		arrow = { s(5, "lane"), s(6, "tgt", { ms = 400 }) },
		twin = { s(7, "lane"), s(6, "tgt", { ms = 400 }) },
		finger = { s(8, "die") },
		feast = { s(9, "die") },
		wide = { s(10, "each") },
		ten = { s(11, "die") },
		king = { s(12, "tgt") },
		rule = { s(13, "tgt") },
		shrine = {
			s(14, "die", { glow = 1 }),
			s(15, "centre", { ms = 700 }),
			s(16, "centre", { ms = 1800, feel = "S02shrine" }),
			s(17, "die", { ms = 2200 }),
		},
	},
} :: { [string]: { [string]: { Step } } }

-- Profile ability beats no marker can place: id -> { [idx] = reason }.
DiceMoves.SKIPPED = table.freeze({
	L04 = table.freeze({
		[1] = "line_open: board-derived by DiceWiring.l03Rows (row becomes full), not a marker",
		[2] = "line_cell: board-derived by DiceWiring.l03Rows",
		[3] = "line_held: board-derived by DiceWiring.l03Rows (loop while the row is full)",
		[4] = "line_break: board-derived by DiceWiring.l03Rows",
	}),
})

-- Loop beats (profile ability[idx].loop): the ones a move starts and DiceWiring must stop.
function DiceMoves.loops(id: string): { [number]: boolean }
	local out = {}
	for _, steps in DiceMoves.MAP[id] or {} do
		for _, step in steps do
			if step.loop then
				out[step.idx] = true
			end
		end
	end
	return out
end

function DiceMoves.steps(id: string, moveId: string): { Step }?
	local die = DiceMoves.MAP[id]
	return if die then die[moveId] else nil
end

-- "C01.splash" -> "C01", "splash"
function DiceMoves.parse(mv: any): (string?, string?)
	if type(mv) ~= "string" then
		return nil, nil
	end
	local id, move = mv:match("^([CRELMS]%d%d)%.(%w+)$")
	return id, move
end

-- Beat index of a step for a target of `kind` (Boss variants).
function DiceMoves.index(step: Step, kind: string?): number
	return if step.boss and kind == "Boss" then step.boss else step.idx
end

return DiceMoves
