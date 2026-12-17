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
--         "lane"  the die toward the target, aimed down the lane (a die-frame cf looking at the target)
--         "centre" the lane centre on the ground
--   ms    delay after the marker (a 7a / 7b pair: the second beat starts when the first ends)
--   loop  seconds a LOOP beat is held (cancelled with the die / enemy / Clear; DiceWiring replaces a running one)
--   boss  alternative idx when the target is a Boss
--   glow  seconds the ornament is held lit (OrnamentPlayer.SetGlow)
--   feel  restrained camera accent of an ultimate (env.feel(name); Shake / HitStop only, gated off on Reduced Motion by Feel)
--   from  "tgt": the beat also gets ctx.from = the target part and ctx.to = the first rec.Ids enemy (flights between enemies)

export type Step = {
	idx: number,
	at: string,
	ms: number?,
	loop: number?,
	boss: number?,
	glow: number?,
	from: string?,
	feel: string?,
}

local DiceMoves = {}

DiceMoves.EACH_MAX = 6
DiceMoves.EACH_GAP_MS = 30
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
		flurry = { s(4, "tgt"), s(5, "die"), s(6, "tgt", { ms = 400 }) },
	},
	C03 = {
		quake = { s(1, "die"), s(2, "each", { ms = 500 }) },
		crack = { s(3, "tgt") },
		slam = { s(4, "die"), s(5, "lane", { ms = 500 }), s(6, "each", { ms = 500 }) },
	},
	C04 = {
		rend = { s(1, "each") },
		pair = { s(2, "die", { glow = 1 }) },
		orbit = { s(3, "lane"), s(4, "each", { loop = 4 }) },
	},
	C05 = {
		mark = { s(1, "tgt") },
		last = { s(2, "ground"), s(3, "tgt", { ms = 500 }), s(4, "ground", { ms = 750 }) },
		pierce = { s(5, "lane") },
	},
	R01 = {
		rankup = { s(1, "die"), s(2, "tgt", { ms = 250 }) },
		pass = { s(3, "each") },
		exam = { s(4, "die"), s(5, "tgt", { loop = 10 }) },
		judgement = { s(6, "lane"), s(7, "each", { ms = 350 }) },
	},
	R02 = {
		stipend = { s(1, "die") },
		bounty = { s(2, "tgt", { boss = 3 }) },
		freebie = { s(4, "die") },
		spoils = { s(5, "die") },
		jackpot = { s(6, "die"), s(7, "die", { ms = 900 }) },
	},
	R03 = {
		brood = { s(1, "tgt", { from = "tgt" }), s(2, "second", { ms = 250 }) },
		gnaw = { s(3, "lane") },
		frenzy = { s(4, "die", { loop = 4 }) },
		colony = { s(5, "lane") },
	},
	R04 = {
		triplebite = { s(1, "each") },
		lockjaw = { s(2, "tgt") },
		glare = { s(3, "die"), s(4, "tgt", { loop = 8 }) },
		packhowl = { s(5, "die") },
		fangstorm = { s(6, "each") },
		hellbite = { s(7, "lane"), s(8, "each", { ms = 500 }) },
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
		tribute = { s(3, "tgt"), s(4, "die", { ms = 400 }) },
		prostrate = { s(5, "each") },
		reckoning = { s(6, "die"), s(7, "each", { ms = 300 }) },
	},
	E03 = {
		spikes = { s(1, "tgt") },
		rime = { s(2, "tgt") },
		coldsnap = { s(3, "tgt") },
		holdline = { s(4, "tgt") },
		ricochet = { s(5, "lane"), s(6, "each", { ms = 150 }) },
		deepwinter = { s(7, "lane"), s(8, "centre"), s(9, "each", { ms = 200 }) },
	},
	L01 = {
		dive = { s(1, "tgt") },
		gorge = { s(2, "die") },
		gorgebrute = { s(3, "die") },
		molt = { s(4, "die") },
		brood = { s(5, "die") },
		brood2 = { s(5, "die") },
		wingslash = { s(7, "tgt") },
		apex = { s(8, "tgt", { feel = "L01apex" }), s(9, "die"), s(10, "die", { loop = 8, glow = 8 }), s(11, "tgt", { ms = 450 }) },
	},
	L02 = {
		crush = { s(1, "tgt") },
		chant = { s(2, "die") },
		pyre = { s(3, "tgt"), s(4, "tgt", { loop = 5 }) },
		collapse = { s(5, "tgtc", { feel = "L02collapse" }), s(6, "tgtc", { ms = 400 }), s(8, "tgtc", { ms = 700 }), s(7, "die") },
	},
	M01 = {
		breath = { s(1, "each") },
		contagion = { s(2, "tgtonly"), s(3, "each", { ms = 200, from = "tgt" }) },
		terror = { s(4, "each"), s(5, "each", { ms = 300, loop = 4 }) },
		wyrm = { s(6, "each") },
		sovereign = { s(6, "each") },
		roar = { s(7, "die", { feel = "M01roar" }), s(8, "die"), s(9, "each", { boss = 10 }), s(11, "die", { ms = 200 }) },
	},
	S03 = {
		drain = { s(1, "die") },
		rise = { s(2, "tgt") },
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
		march = { s(10, "tgt") },
	},
	S04 = {
		slash = { s(1, "tgt") },
		bladeoath = { s(2, "die") },
		flyingblade = { s(3, "lane") },
		oathedge = { s(4, "die", { glow = 0.5 }) },
		challenge = { s(5, "tgt"), s(6, "tgt", { loop = 8 }) },
		retort = { s(7, "die") },
		bladestorm = { s(8, "die") },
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
		aftershock = { s(4, "tgt") },
		muster = { s(5, "die") },
		missiles = { s(6, "tgt") },
		rampage = { s(7, "die", { feel = "L05rampage" }), s(8, "tgtc", { ms = 500 }), s(9, "tgtc", { ms = 500 }) },
	},
	L06 = {
		echo = { s(1, "tgt") },
		slip = { s(2, "die") },
		strike = { s(3, "tgt") },
		pact = { s(4, "die") },
		twin = { s(5, "tgt") },
		outofbody = { s(6, "die", { feel = "L06outofbody" }), s(7, "die", { ms = 350 }) },
	},
	L07 = {
		seal = { s(1, "tgt") },
		lattice = { s(2, "tgt") },
		panic = { s(3, "each") },
		realm = { s(4, "centre", { feel = "L07realm" }), s(5, "centre", { ms = 500 }) },
	},
	L08 = {
		learnG = { s(1, "die") },
		learnB = { s(2, "die") },
		learnK = { s(3, "die") },
		turn = { s(4, "tgt") },
		chip = { s(5, "tgt") },
		prime = { s(6, "die") },
		reckon = { s(7, "die") },
		halo = { s(8, "die") },
		verdict = { s(9, "tgtc", { feel = "L08verdict" }), s(10, "tgtc", { ms = 500 }) },
	},
	L03 = {
		split = { s(1, "tgt") },
		fan = { s(2, "die") },
		reach = { s(3, "lane") },
		moonmark = { s(4, "tgt") },
		crimson = { s(5, "centre"), s(6, "each", { ms = 300 }) },
		eclipse = { s(7, "die", { feel = "L03eclipse" }), s(8, "each", { ms = 500 }) },
	},
	L04 = {
		train = { s(5, "lane"), s(6, "each", { ms = 450 }) },
		doze = { s(7, "tgt") },
		sync = { s(8, "die") },
		fullbeam = { s(9, "lane", { feel = "L04beam" }), s(10, "each", { ms = 350 }) },
	},
	-- Mythic identity build (docs/DICE_IDENTITY_VFX_BUILD_MYTHIC.md): M02 Solstice, M03 Hellrush, M04 Twin Void.
	M02 = {
		slash = { s(1, "each") },
		step = { s(2, "lane") },
		kindle = { s(3, "die") },
		twelve = { s(4, "die"), s(5, "each", { ms = 300 }) },
		eight = { s(6, "die") },
		clear = { s(7, "tgt") },
		dawn = { s(8, "die", { feel = "M02dawn" }), s(9, "lane", { ms = 700 }), s(10, "each", { ms = 1500 }) },
	},
	M03 = {
		rush = { s(1, "die") },
		peak = { s(2, "die") },
		lane = { s(3, "lane") },
		feed = { s(4, "die") },
		leash = { s(5, "die") },
		rake = { s(6, "each") },
		cross = { s(7, "tgt") },
		overdrive = { s(8, "die"), s(9, "each", { ms = 400, feel = "M03overdrive" }), s(10, "die", { ms = 1400 }) },
	},
	M04 = {
		gather = { s(1, "tgt") },
		red = { s(2, "tgt") },
		purple = { s(3, "lane"), s(4, "tgt", { ms = 500 }) },
		rift = { s(5, "tgt", { loop = 4 }) },
		collapse = { s(6, "die"), s(7, "lane", { ms = 700, feel = "M04collapse" }), s(8, "centre", { ms = 1500 }) },
	},
	S01 = {
		tug = { s(1, "tgt") },
		lift = { s(2, "tgt") },
		beam = { s(3, "ground"), s(4, "ground", { ms = 600, loop = 4 }) },
		warden = { s(5, "tgt") },
		tithe = { s(6, "tgt") },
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
	L03 = table.freeze({
		[9] = "eclipse_exec is the Evo 1 execute flash: the marker carries no evo flag",
	}),
	L04 = table.freeze({
		[1] = "line_open: board-derived by DiceWiring.l03Rows (row becomes full), not a marker",
		[2] = "line_cell: board-derived by DiceWiring.l03Rows",
		[3] = "line_held: board-derived by DiceWiring.l03Rows (loop while the row is full)",
		[4] = "line_break: board-derived by DiceWiring.l03Rows",
	}),
	L01 = table.freeze({
		[6] = "brood_drop plays at each empty cell that gets a free die: the marker carries enemy ids only",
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
