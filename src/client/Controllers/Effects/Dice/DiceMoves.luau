--!strict
-- Move-marker routing table of the dice overhaul (docs/DICE_OVERHAUL_WIRING.md): which ability beats of a die's profile play
-- for each moveset move (`rec.Mv = "<Die>.<moveId>"`, Id = 0 records of Rules/Moveset), and where. Pure data + lookups, no
-- Instances; DiceWiring does the geometry. Beat numbers are `profile.beats.ability` indexes (the profile's own header table);
-- every move of a kit (Shared/Movesets) has a route here; beats of moves a kit no longer has stay in the profile, unused.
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
--   along "centre" only: the frame's X runs along the row of enemies, to the viewer's right
--   max   optional full-quality recipient cap (bounded by EACH_HARD_MAX)
--         "lane"  the die toward the target, aimed down the lane (a die-frame cf looking at the target)
--         "centre" the ground where most of the enemies stand
--         "zone"   the server zone position on the lane, if supplied
--         "finishes" server positions of executed enemies, including those already gone
--         "origin" the recorded source enemy's lane position, including after it dies
--   ms    delay after the marker (a 7a / 7b pair: the second beat starts when the first ends)
--   loop  seconds a LOOP beat is held (cancelled with the die / enemy / Clear; DiceWiring replaces a running one)
--   boss  alternative idx when the target is a Boss
--   vary  { idx, ... }: the first enemy gets the first of these beats, the second the next one, and round again (same length each)
--   glow  seconds the ornament is held lit (OrnamentPlayer.SetGlow)
--   hit   the blow of the move lands with this step (default: DiceMoves.impact)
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
	vary: { number }?,
	glow: number?,
	from: string?,
	feel: string?,
	hit: boolean?,
	max: number?,
	along: boolean?,
	cells: string?,
}

local DiceMoves = {}

DiceMoves.EACH_MAX = 6
DiceMoves.EACH_HARD_MAX = 8
DiceMoves.EACH_GAP_MS = 30
-- Second Vow refreshes on every hit. Show the self cue once per three-second buff window.
DiceMoves.REPEAT_GAP = table.freeze({
	["S04.second"] = 3,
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
		overflow = { s(5, "die"), s(6, "lane", { ms = 300 }) },
	},
	C02 = {
		echo = { s(1, "tgt") },
		flurry = { s(4, "victims"), s(5, "die"), s(6, "victims", { ms = 400 }) },
	},
	C03 = {
		quake = { s(1, "die"), s(2, "victims", { ms = 500 }) },
		slam = { s(4, "die"), s(5, "victims", { ms = 500 }), s(6, "victims", { ms = 725 }) },
	},
	C04 = {
		rend = { s(1, "each") },
		orbit = { s(3, "die"), s(4, "victims", { from = "die" }) },
	},
	C05 = {
		last = { s(2, "ground"), s(3, "tgt", { ms = 500 }), s(4, "ground", { ms = 750 }) },
		pierce = { s(5, "lane"), s(6, "victims", { ms = 90 }) },
	},
	C06 = {
		ribbon = { s(2, "each", { from = "chain" }) },
		undertow = { s(6, "lane"), s(3, "each", { ms = 350 }) },
	},
	C07 = {
		thunder = { s(7, "victims", { from = "prior" }), s(6, "victims", { ms = 120 }) },
	},
	C08 = {
		scissor = { s(1, "victims") },
		charge = { s(4, "victims") },
	},
	C09 = {
		mark = { s(1, "tgt") },
		flock = { s(5, "die"), s(6, "victims") },
	},
	C10 = {
		sweep = { s(1, "victims", { from = "chain" }) },
		heartstring = { s(4, "die"), s(5, "victims", { from = "chain" }) },
	},
	C11 = {
		surge = { s(1, "die") },
		dash = { s(2, "victims") },
		lap = { s(5, "die"), s(6, "victims") },
	},
	C12 = {
		shove = { s(1, "tgt") },
		crush = { s(5, "victims"), s(6, "ground", { ms = 300 }) },
	},
	C13 = {
		tag = { s(1, "tgt") },
		rain = { s(5, "die"), s(6, "victims") },
	},
	C14 = {
		lucky = { s(1, "die") },
		jackpot = { s(5, "die") },
	},
	C15 = {
		sevens = { s(4, "victims") },
		imprint = { s(5, "die") },
	},
	C16 = {
		echo = { s(1, "tgt") },
		drum = { s(3, "victims") },
		chorus = { s(5, "victims") },
	},
	C17 = {
		ring = { s(1, "victims") },
		shout = { s(2, "die"), s(3, "tgt") },
		bellow = { s(6, "die"), s(7, "victims") },
	},
	C18 = {
		throw = { s(1, "victims") },
		spin = { s(3, "tgt"), s(4, "victims") },
	},
	C19 = {
		patch = { s(1, "die") },
		stitch = { s(5, "cells") },
	},
	C20 = {
		hammer = { s(2, "tgt") },
		rain = { s(4, "die"), s(5, "victims") },
	},
	R01 = {
		pass = { s(3, "each") },
		judgement = { s(6, "lane"), s(7, "each", { ms = 350 }) },
	},
	R02 = {
		stipend = { s(1, "die") },
		jackpot = { s(6, "die"), s(7, "die", { ms = 900 }) },
	},
	R03 = {
		colony = { s(5, "die"), s(6, "victims", { ms = 160, from = "die", max = 8 }) },
		hatch = { s(7, "cells") },
	},
	R04 = {
		triplebite = { s(1, "victims", { from = "die" }) },
		hellbite = { s(7, "lane"), s(8, "victims", { ms = 500, from = "die" }) },
	},
	R05 = {
		fog = { s(6, "die"), s(7, "visual", { loop = 3.125 }) },
	},
	R06 = {
		bloom = { s(15, "origin"), s(16, "victims") },
		nightbloom = { s(19, "die"), s(20, "visual", { loop = 10 }) },
	},
	R07 = {
		bomb = { s(1, "tgt") },
		finale = { s(2, "die"), s(3, "victims") },
		score = { s(7, "die"), s(8, "victims") },
	},
	R08 = {
		spark = { s(2, "die"), s(3, "victims", { loop = 3.75 }) },
		rage = { s(7, "die", { loop = 12.5 }), s(8, "visual", { loop = 12.5 }) },
	},
	R09 = {
		whip = { s(1, "victims", { from = "tgt" }) },
		flip = { s(2, "victims") },
		ballet = { s(6, "die"), s(7, "victims") },
	},
	R10 = {
		gaze = { s(1, "tgt") },
		steam = { s(3, "tgt"), s(4, "victims") },
		omen = { s(6, "die"), s(7, "victims") },
	},
	R11 = {
		heavy = { s(1, "tgt"), s(2, "victims") },
		finale = { s(6, "die"), s(7, "victims") },
	},
	R12 = {
		throw = { s(1, "victims") },
		skewer = { s(2, "victims") },
		ghosts = { s(5, "die"), s(6, "victims"), s(7, "zone", { loop = 5 }) },
	},
	R13 = {
		beam = { s(1, "tgt", { from = "die" }), s(2, "victims", { from = "tgt" }) },
		charge = { s(3, "victims", { from = "die" }) },
		comet = { s(5, "die"), s(6, "victims", { from = "die", ms = 150 }) },
	},
	R14 = {
		drop = { s(1, "zone", { loop = 3 }) },
		dim = { s(3, "die") },
		nightfall = { s(6, "die"), s(7, "zone", { loop = 8 }) },
	},
	R15 = {
		clap = { s(1, "victims") },
		slam = { s(5, "victims") },
		encore = { s(6, "cells", { cells = "Sw" }) },
	},
	R16 = {
		vow = { s(1, "die"), s(2, "victims"), s(6, "victims", { ms = 250 }) },
		forfeit = { s(4, "die"), s(5, "victims", { from = "die" }) },
	},
	E01 = {
		echo = { s(1, "tgt") },
		rise = { s(2, "die") },
	},
	E02 = {
		kneel = { s(1, "tgt") },
		reckoning = { s(6, "die"), s(7, "victims", { ms = 300 }) },
	},
	E03 = {
		ricochet = { s(5, "lane"), s(6, "victims", { ms = 150 }) },
		deepwinter = { s(7, "lane"), s(8, "centre"), s(9, "each", { ms = 200 }) },
	},
	E04 = {
		nova = { s(10, "die"), s(11, "victims", { ms = 270 }) },
	},
	E05 = {
		quake = { s(3, "zone") },
		absolution = { s(5, "victims"), s(6, "ground", { ms = 450 }) },
	},
	E06 = {
		gash = { s(2, "victims") },
		ruin = { s(4, "victims"), s(5, "die", { ms = 180 }) },
	},
	E07 = {
		throw = { s(9, "victims", { from = "die" }) },
	},
	E08 = {
		recital = { s(1, "die"), s(2, "victims", { from = "die", ms = 120 }) },
		finale = { s(8, "die"), s(9, "victims", { ms = 130, from = "prior" }) },
	},
	E09 = {
		burst = { s(2, "tgt"), s(3, "victims", { ms = 90 }) },
		quake = { s(6, "tgt"), s(7, "ground", { ms = 350 }) },
	},
	E10 = {
		bite = { s(1, "die") },
		pounce = { s(3, "victims") },
		nue = { s(4, "victims") },
	},
	E11 = {
		remold = { s(6, "victims", { from = "die" }), s(7, "die") },
	},
	E12 = {
		flash = { s(2, "tgt") },
		calm = { s(5, "victims"), s(6, "die") },
	},
	L01 = {
		dive = { s(1, "victims") },
		wingslash = { s(7, "victims") },
		feast = { s(5, "die"), s(12, "victims", { ms = 200 }) },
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
		contagion = { s(12, "lane"), s(3, "victims", { ms = 450 }) },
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
		reckon = { s(3, "die"), s(11, "lane", { ms = 200 }), s(10, "victims", { ms = 500 }) },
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
		second = { s(13, "die") },
		bladestorm = { s(8, "die"), s(10, "victims", { ms = 300 }) },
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
		muster = { s(5, "die"), s(10, "tgt", { ms = 200 }), s(9, "victims", { ms = 550 }) },
		missiles = { s(6, "victims", { max = 3 }) },
		rampage = { s(7, "die", { feel = "L05rampage" }), s(8, "tgtc", { ms = 500 }), s(9, "tgtc", { ms = 500 }) },
	},
	L06 = {
		echo = { s(1, "tgt") },
		strike = { s(3, "victims", { max = 1 }) },
		twin = { s(5, "victims", { max = 1 }) },
		outofbody = { s(6, "die", { feel = "L06outofbody" }), s(7, "die", { ms = 350 }) },
		haunt = { s(4, "die"), s(8, "victims", { ms = 250 }) },
	},
	L07 = {
		panic = { s(3, "visual") },
		realm = { s(4, "centre", { feel = "L07realm" }), s(5, "centre", { ms = 500 }) },
		implode = { s(5, "centre") },
	},
	L08 = {
		learnG = { s(1, "die") },
		turn = { s(4, "tgt") },
		chip = { s(4, "die"), s(5, "victims", { ms = 300 }) },
		halo = { s(8, "die") },
		verdict = { s(9, "tgtc", { feel = "L08verdict" }), s(10, "tgtc", { ms = 500 }) },
	},
	L03 = {
		split = { s(1, "tgt") },
		fan = { s(2, "die") },
		reach = { s(3, "lane") },
		crimson = { s(5, "centre"), s(6, "visual", { ms = 300 }) },
		eclipse = { s(7, "die", { feel = "L03eclipse" }), s(8, "each", { ms = 500 }), s(9, "finishes", { ms = 720 }) },
	},
	L04 = {
		doze = { s(7, "victims") },
		whistle = { s(8, "die"), s(5, "lane", { ms = 200 }), s(6, "each", { ms = 650 }) },
		express = { s(5, "lane"), s(6, "each", { ms = 450 }) },
	},
	-- Mythic identity build (docs/_archive/DICE_IDENTITY_VFX_BUILD_MYTHIC.md): M02 Tenjiru, M03 Okoron, M04 Gajou.
	M02 = {
		slash = { s(1, "each") },
		step = { s(2, "lane"), s(1, "victims", { ms = 110, max = 4 }) },
		twelve = { s(4, "die"), s(5, "each", { ms = 300 }) },
		eight = { s(6, "die"), s(1, "victims", { ms = 130 }) },
		clear = { s(7, "tgt") },
		dawn = { s(8, "die", { feel = "M02dawn" }), s(9, "lane", { ms = 700 }), s(10, "each", { ms = 1500 }) },
	},
	M03 = {
		rush = { s(1, "die") },
		lane = { s(3, "lane") },
		feed = { s(4, "die"), s(10, "die", { ms = 200 }), s(9, "victims", { ms = 200 }) },
		rake = { s(6, "victims") },
		cross = { s(7, "tgt") },
		overdrive = {
			s(8, "die"),
			s(9, "victims", { ms = 400, max = 7, feel = "M03overdrive" }),
			s(10, "die", { ms = 1400 }),
		},
	},
	M04 = {
		gather = { s(1, "victims"), s(8, "centre", { ms = 400 }) },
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
		thorn = { s(3, "die"), s(1, "ground", { ms = 200 }), s(4, "victims", { ms = 350 }) },
		spore = { s(2, "ground") },
		wildbloom = { s(3, "die"), s(4, "each", { ms = 300 }) },
		harvest = { s(5, "die"), s(6, "lane", { ms = 600, feel = "M06harvest" }), s(7, "centre", { ms = 1300 }) },
	},
	-- Legends of Uruk (docs/EVENT_URUK.md). Ability beats: 1 skill, 2 merge, then ult, evo 1, evo 2 (M11: 1 is its burning ray).
	C21 = {
		mark = { s(1, "tgt") },
		bricks = { s(2, "centre", { along = true, hit = true }), s(3, "victims", { ms = 380 }) },
	},
	C22 = {
		wake = { s(1, "centre", { along = true, hit = true }), s(3, "victims", { ms = 420 }) },
		tide = { s(2, "centre", { along = true, hit = true }), s(3, "victims", { ms = 480 }) },
	},
	R17 = {
		roar = { s(1, "centre", { along = true, hit = true }), s(3, "victims", { ms = 600 }) },
		pride = { s(2, "centre", { along = true, hit = true }), s(3, "victims", { ms = 470 }) },
	},
	R18 = {
		sting = { s(1, "tgt") },
		sandstorm = { s(2, "centre", { hit = true }), s(3, "victims", { ms = 520 }) },
	},
	E13 = {
		timber = { s(1, "centre", { along = true, hit = true }), s(3, "victims", { ms = 530 }) },
		clearing = { s(2, "centre", { along = true, hit = true }), s(3, "victims", { ms = 520 }) },
	},
	E14 = {
		squall = { s(1, "centre", { along = true, hit = true }), s(3, "victims", { ms = 240 }) },
		stolen = { s(2, "centre", { hit = true }), s(3, "victims", { ms = 560 }) },
	},
	L14 = {
		terror = { s(1, "centre", { along = true, hit = true }), s(5, "victims", { ms = 480 }) },
		seven = { s(2, "centre", { hit = true }), s(5, "victims", { ms = 600 }) },
		forest = { s(3, "centre", { feel = "L14forest" }) },
		roots = { s(4, "victims") },
	},
	L15 = {
		ward = { s(1, "die") },
		wings = { s(2, "centre", { hit = true }), s(5, "victims", { ms = 620 }) },
		guardian = { s(3, "centre", { feel = "L15guardian" }) },
		fifthleg = { s(4, "centre", { hit = true }), s(5, "victims", { ms = 330 }) },
	},
	M10 = {
		gore = { s(1, "centre", { along = true, hit = true }), s(6, "victims", { ms = 380 }) },
		stampede = { s(2, "centre", { along = true, hit = true }), s(6, "victims", { ms = 500 }) },
		chasm = { s(3, "centre", { along = true, feel = "M10chasm" }) },
		drought = { s(4, "centre", { along = true, hit = true }) },
		hoofbeat = { s(5, "centre", { hit = true }), s(6, "victims", { ms = 350 }) },
	},
	M11 = {
		ray = { s(1, "tgt") },
		verdict = { s(2, "victims") },
		dawn = { s(3, "centre", { hit = true }), s(7, "victims", { ms = 760 }) },
		noon = { s(4, "centre", { feel = "M11noon" }) },
		scales = { s(5, "centre", { along = true, hit = true }), s(7, "victims", { ms = 330 }) },
		zenith = { s(6, "die") },
	},
	S08 = {
		chains = { s(1, "zone", { loop = 4 }) },
		treasury = { s(2, "victims", { vary = { 2, 6, 7, 8 } }) },
		redstorm = { s(3, "centre", { feel = "S08redstorm" }) },
		armory = { s(9, "die"), s(4, "victims", { from = "die", ms = 180 }) },
		crownfall = { s(5, "centre") },
	},
	S09 = {
		veil = { s(1, "centre", { along = true, hit = true }), s(6, "victims", { ms = 200 }) },
		veils = { s(2, "centre", { hit = true }), s(6, "victims", { ms = 330 }) },
		starfall = { s(3, "centre", { feel = "S09starfall" }) },
		daybreak = { s(4, "centre", { along = true, hit = true }), s(6, "victims", { ms = 300 }) },
		eightpoint = { s(5, "centre", { hit = true }), s(6, "victims", { ms = 430 }) },
	},
	S10 = {
		herd = { s(1, "centre", { along = true, hit = true }), s(6, "victims", { ms = 380 }) },
		wildrun = { s(2, "centre", { along = true, hit = true }), s(6, "victims", { ms = 420 }) },
		mountain = { s(3, "centre", { feel = "S10mountain" }) },
		horns = { s(4, "centre", { hit = true }), s(6, "victims", { ms = 280 }) },
		steppe = { s(5, "centre", { hit = true }), s(6, "victims", { ms = 420 }) },
	},
	S11 = {
		lock = { s(1, "centre", { along = true, hit = true }), s(6, "victims", { ms = 640 }) },
		toll = { s(2, "centre", { hit = true }), s(6, "victims", { ms = 440 }) },
		sevenlocks = { s(3, "centre", { feel = "S11sevenlocks" }) },
		owls = { s(4, "centre", { hit = true }), s(6, "victims", { ms = 380 }) },
		dust = { s(5, "centre", { hit = true }), s(6, "victims", { ms = 600 }) },
	},
	S12 = {
		tide = { s(1, "centre", { along = true, hit = true }), s(6, "victims", { ms = 420 }) },
		brood = { s(7, "die"), s(2, "victims", { from = "die", ms = 260 }) },
		deluge = { s(3, "centre", { feel = "S12deluge" }) },
		serpents = { s(4, "victims") },
		maelstrom = { s(5, "centre", { hit = true }), s(6, "victims", { ms = 420 }) },
	},
	-- Raid update (docs/DICE_ROSTER_V3.md): L09 L10 M07 S05 drop in the Culling raid, L12 L13 M09 S06 in Shibuya, L11 M08 come from rolls.
	L09 = {
		verdict = { s(1, "tgt") },
		guilty = { s(2, "victims") },
		court = { s(5, "centre"), s(6, "centre", { ms = 450 }) },
		sentence = { s(7, "die"), s(8, "tgtc", { ms = 600, feel = "L09sentence" }) },
	},
	L10 = {
		impact = { s(1, "ground") },
		starfall = { s(3, "victims") },
		orbit = { s(4, "victims") },
		horizon = { s(5, "zone", { loop = 4 }) },
		collapse = { s(6, "die"), s(7, "centre", { ms = 650, feel = "L10collapse" }) },
	},
	L11 = {
		still = { s(1, "tgt") },
		sync = { s(4, "die") },
		doubletake = { s(5, "tgt") },
		freezeframe = { s(7, "die"), s(8, "centre", { ms = 500, feel = "L11freeze" }) },
	},
	L12 = {
		cannon = { s(3, "die"), s(4, "lane", { ms = 350 }) },
		strings = { s(5, "each") },
		spare = { s(6, "die") },
		absolute = { s(7, "die"), s(8, "lane", { ms = 750, feel = "L12absolute" }), s(9, "each", { ms = 900 }) },
	},
	L13 = {
		shoal = { s(2, "victims") },
		riptide = { s(4, "centre") },
		lagoon = { s(5, "zone", { loop = 5 }) },
		swallow = { s(6, "die"), s(7, "centre", { ms = 600, feel = "L13swallow" }) },
	},
	M07 = {
		chain = { s(2, "victims") },
		soulcut = { s(3, "tgt") },
		threepart = { s(4, "victims") },
		heavenfall = { s(7, "die"), s(8, "tgtc", { ms = 600, feel = "M07heavenfall" }) },
		opening = { s(5, "die"), s(9, "victims", { ms = 250 }) },
	},
	M08 = {
		absorb = { s(1, "die") },
		flow = { s(2, "tgt") },
		swarm = { s(3, "victims") },
		tide = { s(4, "centre") },
		legion = { s(6, "victims") },
		eye = { s(7, "zone", { loop = 5 }) },
		spiral = { s(8, "die"), s(9, "lane", { ms = 800, feel = "M08spiral" }), s(10, "centre", { ms = 1400 }) },
	},
	M09 = {
		ratio = { s(2, "victims") },
		collapse = { s(4, "centre") },
		seventenths = { s(5, "victims") },
		grid = { s(9, "die"), s(6, "centre", { ms = 300 }) },
		closing = { s(7, "die", { glow = 1 }), s(8, "tgtc", { ms = 800, feel = "M09closing" }) },
	},
	S05 = {
		queen = { s(1, "die", { glow = 1 }), s(2, "tgtc", { ms = 800, feel = "S05queen" }) },
		claw = { s(3, "victims") },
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
		vents = { s(3, "zone", { loop = 4 }) },
		beetles = { s(7, "die"), s(5, "victims", { ms = 350 }) },
		eruption = { s(5, "each") },
		crater = { s(6, "centre") },
		skyfall = { s(7, "die", { glow = 1 }), s(8, "centre", { ms = 800, feel = "S06skyfall" }) },
	},
	S07 = {
		stitch = { s(1, "each") },
		unravel = { s(2, "centre", { glow = 1, feel = "S07unravel" }), s(3, "centre", { ms = 350 }) },
		crown = { s(5, "die") },
		masterpiece = { s(6, "die", { glow = 1 }), s(7, "centre", { ms = 450 }) },
	},
	S01 = {
		tug = { s(1, "tgt") },
		lift = { s(2, "tgt") },
		beam = { s(3, "centre"), s(1, "victims", { ms = 350 }) },
		armada = { s(8, "each") },
		descent = { s(9, "lane") },
		abduct = {
			s(10, "centre", { glow = 1 }),
			s(11, "each", { ms = 700 }),
			s(12, "centre", { ms = 1700, feel = "S01abduct", hit = true }),
			s(13, "centre", { ms = 2300 }),
		},
	},
	S02 = {
		volley = { s(1, "tgt") },
		cleave = { s(2, "tgt") },
		arrow = { s(5, "lane"), s(6, "tgt", { ms = 400 }) },
		twin = { s(7, "lane"), s(6, "tgt", { ms = 400 }) },
		wide = { s(10, "each") },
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

-- Seconds from the marker to the moment the blow of the move lands: the impact of its last beat out on the lane (a beat on the die
-- only counts when there is no other). Damage numbers, the health bar and the hit marks wait for it.
function DiceMoves.impact(profile: any, steps: { Step }): number
	local best, rank, at = nil, -1, 0
	for _, step in steps do
		local beat = profile.beats.ability[step.idx]
		if beat and not step.loop then
			local r = if step.hit then 2 elseif step.at == "die" or step.at == "cells" then 0 else 1
			local ms = (step.ms or 0) + (beat.impact_ms or beat.dur_ms * 0.3)
			if r > rank or (r == rank and (step.ms or 0) >= (best :: any)) then
				best, rank, at = step.ms or 0, r, ms
			end
		end
	end
	return at / 1000
end

-- Beat index of a step for the `n`-th target, of `kind` (Boss variants).
function DiceMoves.index(step: Step, kind: string?, n: number?): number
	if step.vary then
		return step.vary[((n or 1) - 1) % #step.vary + 1]
	end
	return if step.boss and kind == "Boss" then step.boss else step.idx
end

return DiceMoves
