-- Pure lookup shared by the live mixer, cue ledger and tests. Delays are measured from the
-- resolved visual beat. DiceMovePlayer has already applied the move's marker offset.
local Shared = game:GetService("ReplicatedStorage").Shared
local Movesets = require(Shared.Movesets)
local Routes = require(script.Parent.Dice.DiceMoves)
local Bosses = require(Shared.BossAbilityLib)
local BossKits = require(Shared.BossKits)
local Worlds = require(Shared.Worlds)
local Cues = {}

local THEMES = {
	C01 = { "Crystal", 0.94 },
	C02 = { "Blade", 1.23 },
	C03 = { "Stone", 0.92 },
	C04 = { "Toxin", 1.12 },
	C05 = { "Strike", 1.28 },
	C06 = { "Water", 1.13 },
	C07 = { "Electric", 1.16 },
	C08 = { "Blade", 0.96 },
	C09 = { "Wind", 1.36 },
	C10 = { "Blade", 1.37 },
	C11 = { "Wind", 1.45 },
	C12 = { "Shadow", 1.25 },
	C13 = { "Chime", 1.34 },
	C14 = { "Chime", 1.17 },
	C15 = { "Pop", 1.2 },
	C16 = { "Strike", 1.05 },
	C17 = { "Shadow", 1.12 },
	C18 = { "Blade", 1.1 },
	C19 = { "Chime", 1.25 },
	C20 = { "Stone", 1.4 },
	R01 = { "Chime", 0.98 },
	R02 = { "Crystal", 1.23 },
	R03 = { "Toxin", 0.99 },
	R04 = { "Shadow", 0.92 },
	R05 = { "Water", 0.92 },
	R06 = { "Toxin", 1.34 },
	R07 = { "Strike", 0.77 },
	R08 = { "Flame", 1.22 },
	R09 = { "Blade", 1.48 },
	R10 = { "Shadow", 0.83 },
	R11 = { "Machine", 0.73 },
	R12 = { "Wind", 0.85 },
	R13 = { "Blade", 0.8 },
	R14 = { "Shadow", 0.67 },
	R15 = { "Pop", 0.88 },
	R16 = { "Chime", 0.86 },
	E01 = { "Shadow", 0.75 },
	E02 = { "Stone", 0.73 },
	E03 = { "Crystal", 0.85 },
	E04 = { "Flame", 0.86 },
	E05 = { "Stone", 0.87 },
	E06 = { "Wind", 1.12 },
	E07 = { "Shadow", 1.04 },
	E08 = { "Chime", 0.78 },
	E09 = { "Strike", 0.88 },
	E10 = { "Shadow", 0.58 },
	E11 = { "Toxin", 0.71 },
	E12 = { "Electric", 0.79 },
	L01 = { "Toxin", 0.65 },
	L02 = { "Strike", 0.64 },
	L03 = { "Blade", 0.83 },
	L04 = { "Machine", 0.76 },
	L05 = { "Machine", 0.62 },
	L06 = { "Wind", 0.64 },
	L07 = { "Crystal", 0.78 },
	L08 = { "Chime", 0.68 },
	L09 = { "Stone", 0.66 },
	L10 = { "Crystal", 0.66 },
	L11 = { "Machine", 0.84 },
	L12 = { "Machine", 0.7 },
	L13 = { "Wind", 0.7 },
	M01 = { "Flame", 0.61 },
	M02 = { "Flame", 0.78 },
	M03 = { "Wind", 0.76 },
	M04 = { "Shadow", 0.65 },
	M05 = { "Chime", 0.72 },
	M06 = { "Toxin", 0.62 },
	M07 = { "Blade", 0.68 },
	M08 = { "Shadow", 0.6 },
	M09 = { "Blade", 0.78 },
	S01 = { "Machine", 0.57 },
	S02 = { "Blade", 0.59 },
	S03 = { "Shadow", 0.55 },
	S04 = { "Blade", 0.73 },
	S05 = { "Blade", 0.63 },
	S06 = { "Flame", 0.55 },
	S07 = { "Blade", 0.6 },
	-- Legends of Uruk
	C21 = { "Stone", 1.12 },
	C22 = { "Water", 1.08 },
	R17 = { "Strike", 0.84 },
	R18 = { "Toxin", 0.92 },
	E13 = { "Blade", 0.86 },
	E14 = { "Electric", 0.9 },
	L14 = { "Stone", 0.72 },
	L15 = { "Stone", 0.64 },
	M10 = { "Strike", 0.6 },
	M11 = { "Chime", 0.7 },
	S08 = { "Stone", 0.58 },
	S09 = { "Chime", 0.66 },
	S10 = { "Strike", 0.56 },
	S11 = { "Shadow", 0.56 },
	S12 = { "Water", 0.6 },
}

local BOSS_THEMES = {
	KingAnt = "Toxin",
	MageOrc = "Flame",
	CrimsonKnight = "Blade",
	CrescentLord = "Blade",
	DrumbeatFiend = "Strike",
	MountainSerpent = "Crystal",
	HighwayHag = "Flame",
	CrimsonAcrobat = "Wind",
	VoidSeer = "Shadow",
	AbyssalTide = "Water",
	BriarSentinel = "Stone",
	SeamShifter = "Shadow",
	HexEmperor = "Flame",
	HighRoller = "Chime",
	GrandMagistrate = "Stone",
	StormSovereign = "Electric",
	GoblinKing = "Toxin",
	CursedKing = "Flame",
	CourtJester = "Blade",
	AvalancheKing = "Blade",
	BlizzardShaman = "Strike",
	IceDragon = "Crystal",
	CedarKeeper = "Stone",
	ScorpionGuard = "Toxin",
	HeavenBull = "Strike",
	BlackFerryman = "Water",
	Gilgamesh = "Blade",
	Ishtar = "Chime",
	Enkidu = "Stone",
	Ereshkigal = "Shadow",
	GilgameshDrowned = "Water",
	IshtarDrowned = "Water",
}

-- Keep repeated board activity below the music and reserve prominence for signature casts.
local RARITY_GAIN = { C = 0.72, R = 0.8, E = 0.9, L = 1, M = 1.13, S = 1.25 }

-- A move keeps the die's voice and adds a second sound for what actually happened.
-- Explicit pairs distinguish moves with identical names (Mender and Soulmold both have Stitch).
local special = {
	["C15.imprint"] = { "Pop", "Sparkle" },
	["C19.stitch"] = { "Chime", "Sparkle" },
	["R03.hatch"] = { "Pop", "Toxin" },
	["E04.nova"] = { "Flame", "Impact" },
	["E03.deepwinter"] = { "Wind", "Crystal" },
	["M04.collapse"] = { "Shadow", "Impact" },
	["S04.bladeoath"] = { "Blade", "Crystal" },
}

-- Prefer the signature secondary effect over a generic damage layer on mixed moves.
local effectVoice = {
	MP = "Chime",
	Free = "Chime",
	Life = "Chime",
	Pip = "Sparkle",
	PipUp = "Sparkle",
	Boon = "Chime",
	Emp = "Sparkle",
	Haste = "Wind",
	Charge = "Crystal",
	CritNext = "Sparkle",
	Reset = "Machine",
	Swap = "Pop",
	Rotate = "Machine",
	Morph = "Shadow",
	Spawn = "Pop",
	Pull = "Wind",
	Gather = "Wind",
	Slow = "Water",
	Freeze = "Crystal",
	Root = "Stone",
	Weak = "Shadow",
	Seal = "Crystal",
	Curse = "Shadow",
	Stun = "Stone",
	Link = "Electric",
	Shadow = "Shadow",
	ShadowHit = "Shadow",
	Arise = "Shadow",
	Poison = "Toxin",
	Burn = "Flame",
	Bleed = "Blade",
	Pierce = "Blade",
	Exec = "Impact",
	PctCur = "Strike",
	PctMax = "Impact",
}
local bladeMoves = {
	["C02.flurry"] = true,
	["C08.scissor"] = true,
	["C18.spin"] = true,
	["E06.gash"] = true,
	["L01.wingslash"] = true,
	["M02.slash"] = true,
	["M03.rake"] = true,
	["M03.cross"] = true,
	["S02.cleave"] = true,
	["S04.slash"] = true,
}

-- These recordings begin at the cast and include their own windup and strike.
-- Queen is available at pip one. Heavenfall and Freeze Frame are tap moves,
-- while Behead and Jump Cut are separate automatic moves on the same dice.
local signatures = {
	S06 = { skyfall = "SigS06" },
	S07 = { unravel = "SigS07" },
	M09 = { closing = "SigM09" },
	L12 = { absolute = "SigL12" },
	L13 = { swallow = "SigL13" },
	S05 = { queen = "SigS05Queen", purelove = "SigS05" },
	M07 = { heavenfall = "SigM07" },
	M08 = { spiral = "SigM08" },
	L09 = { sentence = "SigL09" },
	L10 = { collapse = "SigL10" },
	L11 = { freezeframe = "SigL11" },
	M05 = { finale = "SigM05" },
	M06 = { harvest = "SigM06" },
}

-- Region, gain and minimum seconds between repeats across the entire board.
local moveCues = {
	["C01.overflow"] = { "C01Overflow", 0.09, 0.75 },
	["C03.slam"] = { "C03Slam", 0.09, 0.75 },
	["C09.flock"] = { "C09Flock", 0.09, 0.75 },
	["C12.crush"] = { "C12Crush", 0.09, 0.75 },
	["C13.rain"] = { "C13Rain", 0.09, 0.75 },
	["C17.bellow"] = { "C17Bellow", 0.09, 0.75 },
	["C19.stitch"] = { "C19Reversal", 0.09, 0.75 },
	["C20.rain"] = { "C20Rain", 0.09, 0.75 },
	["E01.rise"] = { "E01Extract", 0.09, 0.75 },
	["E03.deepwinter"] = { "E03Deepwinter", 0.09, 0.75 },
	["E04.nova"] = { "E04Sky", 0.09, 0.75 },
	["E05.absolution"] = { "E05Absolution", 0.09, 0.75 },
	["E06.ruin"] = { "E06Ruin", 0.09, 0.75 },
	["E07.throw"] = { "E07Throw", 0.09, 0.75 },
	["E08.finale"] = { "E08Finale", 0.09, 0.75 },
	["E09.quake"] = { "E09Quake", 0.09, 0.75 },
	["E10.pounce"] = { "E10Flood", 0.09, 0.75 },
	["E11.remold"] = { "E11Remold", 0.09, 0.75 },
	["E12.calm"] = { "E12Calm", 0.09, 0.75 },
	["R01.judgement"] = { "R01Judgement", 0.09, 0.75 },
	["R02.jackpot"] = { "R02Jackpot", 0.09, 0.75 },
	["R04.hellbite"] = { "R04Hellbite", 0.09, 0.75 },
	["R05.fog"] = { "R05Fog", 0.09, 0.75 },
	["R07.score"] = { "R07Score", 0.09, 0.75 },
	["R08.rage"] = { "R08Rage", 0.09, 0.75 },
	["R09.ballet"] = { "R09Ballet", 0.09, 0.75 },
	["R10.omen"] = { "R10Omen", 0.09, 0.75 },
	["R11.finale"] = { "R11Finale", 0.09, 0.75 },
	["R12.ghosts"] = { "R12Ghosts", 0.09, 0.75 },
	["R13.comet"] = { "R13Comet", 0.09, 0.75 },
	["R14.nightfall"] = { "R14Nightfall", 0.09, 0.75 },
	["R15.encore"] = { "R15Encore", 0.09, 0.75 },
	["S04.crimsonvow"] = { "S04Crimsonvow", 0.09, 0.75 },
	["L03.crimson"] = { "L03Crimson", 0.046, 0.36 },
	["L04.express"] = { "L04Express", 0.046, 0.36 },
	["L05.missiles"] = { "L05Missiles", 0.046, 0.36 },
	["L06.twin"] = { "L06Twin", 0.046, 0.36 },
	["L07.implode"] = { "L07Implode", 0.046, 0.36 },
	["L09.court"] = { "L09Court", 0.064, 0.62 },
	["L10.horizon"] = { "L10Horizon", 0.064, 0.62 },
	["L11.doubletake"] = { "L11Doubletake", 0.046, 0.36 },
	["L11.sync"] = { "L11Directorscut", 0.09, 0.75 },
	["M01.contagion"] = { "M01Sovereign", 0.09, 0.75 },
	["M01.reign"] = { "M01Reign", 0.064, 0.62 },
	["M01.nightmare"] = { "M01Nightmare", 0.064, 0.62 },
	["M02.eight"] = { "M02Eight", 0.046, 0.36 },
	["M02.clear"] = { "M02Clear", 0.046, 0.36 },
	["M03.rake"] = { "M03Rake", 0.046, 0.36 },
	["M03.cross"] = { "M03Cross", 0.046, 0.36 },
	["M04.rift"] = { "M04Rift", 0.064, 0.62 },
	["M05.cards"] = { "M05Cards", 0.046, 0.36 },
	["M05.encore"] = { "M05Encore", 0.046, 0.36 },
	["M06.spore"] = { "M06Spore", 0.046, 0.36 },
	["M06.wildbloom"] = { "M06Wildbloom", 0.046, 0.36 },
	["M07.soulcut"] = { "M07Soulcut", 0.046, 0.36 },
	["M07.threepart"] = { "M07Threepart", 0.046, 0.36 },
	["M07.opening"] = { "M07Reaper", 0.09, 0.75 },
	["M08.legion"] = { "M08Legion", 0.046, 0.36 },
	["M08.eye"] = { "M08Eye", 0.064, 0.62 },
	["M09.seventenths"] = { "M09Seventenths", 0.046, 0.36 },
	["S01.armada"] = { "S01Armada", 0.046, 0.36 },
	["S01.descent"] = { "S01Descent", 0.046, 0.36 },
	["S02.wide"] = { "S02Wide", 0.046, 0.36 },
	["S02.twin"] = { "S02Twin", 0.046, 0.36 },
	["S02.arrow"] = { "S02Rule", 0.09, 0.75 },
	["S03.seize"] = { "S03Seize", 0.046, 0.36 },
	["S03.chainbolt"] = { "S03Chainbolt", 0.046, 0.36 },
	["S04.second"] = { "S04Second", 0.046, 0.36 },
	["S04.swornblades"] = { "S04Swornblades", 0.046, 0.36 },
	["S05.blades"] = { "S05Blades", 0.046, 0.36 },
	["L04.whistle"] = { "L04Whistle", 0.105, 1 },
	["M01.wail"] = { "M01Wail", 0.095, 1 },
	["L01.apex"] = { "L01Devour", 0.11, 1 },
	["R16.forfeit"] = { "R16Forfeit", 0.095, 1 },
	["S07.stitch"] = { "S07Stitch", 0.025, 0.36 },
	["S07.crown"] = { "S07Crown", 0.023, 0.38 },
	["S07.masterpiece"] = { "S07Masterpiece", 0.072, 0.75 },
	["S06.vents"] = { "S06Vents", 0.053, 0.45 },
	["S06.beetles"] = { "S06Beetles", 0.043, 0.38 },
	["S06.eruption"] = { "S06Eruption", 0.065, 0.65 },
	["S06.crater"] = { "S06Crater", 0.067, 0.75 },
	["M09.ratio"] = { "M09Ratio", 0.05, 0.38 },
	["M09.collapse"] = { "M09Collapse", 0.067, 0.65 },
	["M09.grid"] = { "M09Grid", 0.061, 0.75 },
	["L12.cannon"] = { "L12Cannon", 0.063, 0.52 },
	["L12.strings"] = { "L12Strings", 0.055, 0.6 },
	["L12.spare"] = { "L12Spare", 0.047, 0.55 },
	["L13.shoal"] = { "L13Shoal", 0.045, 0.38 },
	["L13.riptide"] = { "L13Riptide", 0.06, 0.65 },
	["L13.lagoon"] = { "L13Lagoon", 0.058, 0.75 },
	["S05.claw"] = { "S05Claw", 0.044, 0.35 },
	["S05.vowfield"] = { "S05VowField", 0.068, 0.65 },
	["M08.absorb"] = { "M08Absorb", 0.025, 0.55 },
	["M08.tide"] = { "M08Tide", 0.05, 0.65 },
	["L09.verdict"] = { "L09Verdict", 0.064, 0.36 },
	["L09.guilty"] = { "L09Cage", 0.072, 0.65 },
	["L10.starfall"] = { "L10Starfall", 0.058, 0.42 },
	["L11.still"] = { "L11Still", 0.06, 0.35 },
}

local moves = {}
for id, def in Movesets.Dice do
	local lead -- the ultimate (Tap) carries the die's full signature recording
	for _, move in def.moves do
		if move.on == "Tap" then
			lead = move
		end
	end
	for _, move in def.moves do
		local key = id .. "." .. move.id
		local accent
		for _, effect in move.effects or {} do
			accent = accent or effectVoice[effect.fx]
		end
		local signature = move.on == "Tap" or move.on == "Merged"
		if bladeMoves[key] then
			accent = "Blade"
		end
		local staged = false
		for _, step in Routes.steps(id, move.id) or {} do
			if (step.ms or 0) > 0 then
				staged = true
				break
			end
		end
		moves[key] = {
			signature = signature,
			accent = accent,
			cast = move.on == "Tap",
			staged = staged,
			signatureCue = if signatures[id]
				then signatures[id][move.id]
				elseif lead == move and string.match(id, "^[LMS]") then "Sig" .. id
				else nil,
		}
	end
end

-- The first visible layer is the onset. The first distinct burst, ring or other
-- attack layer marks the accent. If all layers begin together, mix them in sync.
local function timing(beat)
	local first, second = math.huge, math.huge
	for _, layer in beat.layers or {} do
		first = math.min(first, layer.start_ms or 0)
	end
	if first == math.huge then
		first = 0
	end
	for _, layer in beat.layers or {} do
		local at = layer.start_ms or 0
		if at > first and at < (beat.dur_ms or math.huge) and layer.role ~= "TRAIL" then
			second = math.min(second, at)
		end
	end
	return first, if second < math.huge then second else first
end

-- Arbiter can learn and chip on the same hit. These share one quiet wheel
-- click across all copies. Turn and Halo are automatic, unlike Verdict.
local learn = { "ArbiterLearn", 0.044, 0.68, "wheel" }
local arbiter = {
	fire = { "ArbiterFire", 0.072, 0.31 },
	hit = { "ArbiterHit", 0.051, 0.31 },
	heavy = { "ArbiterHeavy", 0.060, 0.31 },
	summon = { "ArbiterSummon", 0.078, 0.16 },
	merge = { "ArbiterMerge", 0.083, 0.16 },
	learnG = learn,
	chip = { "ArbiterChip", 0.044, 0.68, "wheel" },
	turn = { "ArbiterTurn", 0.065, 0.72 },
	halo = { "ArbiterHalo", 0.073, 0.9 },
	verdict = { "SigL08", 0.105, 1 },
	slam = { "ArbiterSlam", 0.085, 1 },
}

function Cues.Dice(id, phase, beat, ctx)
	local theme = THEMES[id]
	if not theme then
		return nil
	end
	local gain = RARITY_GAIN[id:sub(1, 1)] or 1
	local timbre, pitch = theme[1], theme[2]
	local voice, accent, volume, gap, priority, preferred
	local preferredPitch = 1
	local name = phase
	local arbiterKey
	local castTimed = false
	if phase == "fire" or phase == "launch" then
		arbiterKey = "fire"
		voice, volume, gap, priority = timbre, 0.035, 0.27, 1
		preferred = "Fire" .. timbre
		preferredPitch = 1 + (pitch - 1) * 0.3
		pitch = math.max(1, pitch)
	elseif phase == "hit" or phase == "impact" then
		arbiterKey = if ctx.heavy or ctx.boss or ctx.impactOnly then "heavy" else "hit"
		voice = if ctx.heavy or ctx.boss then "Stone" else "Strike"
		volume, gap, priority = 0.032, 0.24, 1
		preferred = if ctx.heavy or ctx.boss or ctx.impactOnly then "Hit" .. timbre else "HitStrike"
		pitch = math.max(1, pitch)
	elseif phase == "summon" or phase == "merge" then
		arbiterKey = phase
		voice, accent = if phase == "merge" then "Chime" else "Pop", timbre
		volume, gap, priority = 0.075, 0.16, 2
		if id == "S07" and phase == "merge" then
			preferred, castTimed = "S07Sew", true
		end
	elseif phase == "ability" or phase == "proc" then
		name = tostring(ctx.moveId or beat.name or ctx.abilityIndex or phase)
		local key = id .. "." .. name
		local rule, pair = moves[key], special[key]
		local signature = rule and rule.signature
		local follow = (ctx.markerDelayMs or 0) > 0
		arbiterKey = if name == "verdict" and follow then "slam" else name
		voice = if pair then pair[1] else timbre
		accent = if pair
			then pair[2]
			elseif rule and rule.accent then rule.accent
			elseif signature then "Impact"
			else "Strike"
		if follow then
			-- A delayed hit is already a second beat. Avoid replaying the windup on every victim.
			voice, accent = accent, nil
		elseif rule and rule.cast and not pair and (beat.dur_ms or 0) >= 700 and ctx.castOrigin then
			voice, accent = "Charge", timbre
		elseif rule and rule.staged then
			-- The later strike already has its own marker-relative onset.
			accent = nil
		end
		volume, gap, priority = if signature then 0.115 else 0.06, 0.35, if signature then 3 else 2
		local clip = moveCues[key]
		if clip and not follow then
			preferred, volume, gap = clip[1], clip[2], clip[3]
			priority, castTimed = if rule and rule.cast then 3 else 2, true
		elseif rule and rule.signatureCue then
			if follow then
				preferred = "Hit" .. voice
				volume = 0.065
			else
				preferred = rule.signatureCue
				gap, priority = 1, 3
				castTimed = signatures[id] ~= nil
			end
		end
		name ..= ":" .. tostring(ctx.markerDelayMs or 0)
	else
		-- Idle and continuous flight or status loops share the launch and hit cues.
		return nil
	end
	local wheel = id == "L08" and arbiter[arbiterKey]
	local group = if priority == 1 then phase elseif priority == 2 then "ability" else nil
	if wheel then
		preferred, volume, gap, name = wheel[1], wheel[2], wheel[3], wheel[4] or arbiterKey
		preferredPitch, pitch, accent = 1, 1, nil
		voice = if arbiterKey == "fire" or arbiterKey == "verdict" then "Wind" else "Strike"
		-- Other dice can consume the shared attack gate before this short cue
		-- arrives. Give the quiet wheel its own interval and room in the mix.
		if priority == 1 then
			priority = 2
			group = "L08:attack"
		end
	end
	if voice == accent then
		accent = if voice == "Chime" then "Sparkle" elseif voice == "Blade" then "Strike" else nil
	end
	local onset, at = timing(beat)
	if castTimed then
		-- Allow distinct casts together. The move key still gates repeated victims.
		onset, at, accent, group = 0, 0, nil, nil
	end
	return {
		key = id .. ":" .. name,
		gap = gap,
		priority = priority,
		group = group,
		voice = voice,
		preferred = preferred,
		preferredPitch = preferredPitch,
		onset = onset,
		accent = accent,
		accentAt = at,
		gain = volume * gain,
		pitch = pitch,
	}
end

-- Boss windup uses the live server lead. Cast and impact are separate hooks on the
-- cast frame, so a cancelled windup never leaves an independently scheduled strike.
local bossPairs = {}
local function assign(ids, cast, impact)
	for id in string.gmatch(ids, "%S+") do
		bossPairs[id] =
			{ cast = cast, impact = impact, preferredCast = "Cast" .. id, preferredImpact = "Hit" .. impact }
	end
end
assign("PortalSummon KnightMuster ShadowRanks", "Shadow", "Pop")
assign("HammerLock FrostSeal IceShards WinterGuard GlacialArmor", "Crystal", "Stone")
assign("DiceShuffle SashWhirl", "Wind", "Pop")
assign("WhiteoutPillars GateBulwark WarBanner WarChant", "Stone", "Chime")
assign("WhiteoutDive BladeRush AxeCleave", "Blade", "Impact")
assign("RiftSlam ThunderBeat", "Stone", "Impact")
assign("AntSwarm BroodSac Spiderlings", "Toxin", "Pop")
assign("ParryStance VowMark", "Blade", "Crystal")
assign("CrimsonFury", "Flame", "Blade")
assign("WingGale Updraft HiveFrenzy", "Wind", "Toxin")
assign("Chrysalis CocoonWeave", "Chime", "Sparkle")
assign("Devour", "Shadow", "Impact")
assign("GravityHymn", "Shadow", "Chime")
assign("RaiderCall", "Flame", "Pop")
assign("HellfireMeteor", "Flame", "Impact")
assign("HexBarrier", "Crystal", "Shadow")
assign("RibbonBind WebTrap", "Wind", "Crystal")
assign("Encore DrumRoll OffBeat", "Strike", "Chime")
assign("HighwayDash", "Wind", "Impact")
assign("HairSnare", "Wind", "Blade")
assign("EmberToll", "Flame", "Impact")
assign("TunnelHowl", "Shadow", "Wind")
assign("CrimsonPirouette", "Wind", "Blade")
assign("TrapezeVault", "Wind", "Impact")
assign("HatTrick", "Pop", "Shadow")
assign("GrandFinale", "Chime", "Impact")
assign("VoidPalm", "Shadow", "Strike")
assign("EchoStep", "Electric", "Wind")
assign("FateSpiral", "Shadow", "Electric")
assign("Singularity", "Shadow", "Impact")
assign("TidalSurge DrownedShore", "Water", "Impact")
assign("ShoalStorm", "Water", "Blade")
assign("PearlShell", "Chime", "Stone")
assign("RootLash", "Wind", "Stone")
assign("ThornOrbs", "Toxin", "Strike")
assign("LeechBuds", "Toxin", "Pop")
assign("LotusCannon", "Chime", "Impact")
assign("SoulTwist", "Shadow", "Pop")
assign("SoulSurge", "Shadow", "Wind")
assign("StitchedIdol", "Shadow", "Stone")
assign("TrueForm", "Shadow", "Impact")
assign("SeveringLine", "Blade", "Impact")
assign("WeighingCut", "Blade", "Crystal")
assign("CinderArrow", "Flame", "Impact")
assign("BoneShrine", "Shadow", "Blade")
assign("ReelDrop", "Machine", "Impact")
assign("TokenRain", "Chime", "Pop")
assign("JackpotPunch", "Machine", "Impact")
assign("LuckyDoors", "Chime", "Stone")
assign("GavelFall", "Strike", "Impact")
assign("VerdictSeal", "Pop", "Stone")
assign("ScalesOfLaw", "Chime", "Impact")
assign("IronDock", "Machine", "Stone")
assign("SkySpear", "Electric", "Impact")
assign("ChargeMarks", "Electric", "Pop")
assign("ThunderBeast", "Electric", "Impact")
assign("StormAnchor", "Electric", "Stone")
assign("TwinReap CrimsonGyre", "Blade", "Wind")
assign("VenomBloom", "Toxin", "Pop")
assign("ReapingGuard", "Blade", "Crystal")
assign("MeridianCompass", "Machine", "Chime")
assign("PulseStep", "Wind", "Strike")
assign("SkyHammer FaultlineKick", "Strike", "Impact")
assign("FrostFans RimeNeedles", "Blade", "Crystal")
assign("FrozenLotus PaleGarden", "Crystal", "Water")
assign("WinterMirror", "Crystal", "Sparkle")
assign("AshWings", "Shadow", "Wind")
assign("StarFall FallingStars", "Chime", "Impact")
assign("SapHeart", "Stone", "Pop")
assign("HoofQuake", "Strike", "Impact")
assign("GateLock KeyTurn", "Machine", "Stone")
assign("DrownedLantern", "Water", "Chime")
assign("HeavenChain", "Machine", "Impact")
assign("CedarFist TwinFists", "Stone", "Impact")
assign("BlackWave Undertow", "Water", "Impact")
assign("TwinSting", "Blade", "Toxin")
assign("VenomSac", "Toxin", "Pop")
assign("Rampart CityGate", "Stone", "Impact")
assign("CedarAxe", "Machine", "Blade")
assign("VeilDance", "Wind", "Chime")
assign("MorningStar", "Chime", "Sparkle")
assign("WildHerd", "Strike", "Stone")
assign("WakingMountain", "Stone", "Impact")
assign("SunkenWall SunkenGate", "Water", "Stone")
assign("TarAxe", "Water", "Blade")
assign("DrownedStars", "Chime", "Water")
assign("PaleStar", "Shadow", "Chime")

function Cues.Boss(id)
	local def, pair = Bosses.Abilities[id], bossPairs[id]
	if not def or not pair then
		return nil
	end
	return pair, def.CastAt, def.ClipSeconds
end

-- A missing world rig can render as a legacy boss while the hook only says
-- "Generic". Use the assigned ability to recover its world-specific sound.
-- If two looks ever share an ability, keep the caller's model for that cue.
local modelByAbility = {}
for world, assignments in BossKits.Assign do
	for variant, kit in assignments do
		local look = Worlds.Info[world].BossLook[variant]
		local model = Worlds.Looks[look].Model
		for _, phase in BossKits.Kits[kit].Phases do
			for _, id in phase.Abilities do
				local prior = modelByAbility[id]
				modelByAbility[id] = if prior == nil or prior == model then model else false
			end
		end
	end
end

function Cues.BossTheme(modelName, variant, ability)
	return BOSS_THEMES[modelByAbility[ability] or modelName] or BOSS_THEMES[variant] or "Shadow"
end

-- Lifecycle entries carry the assigned look. Object and contact records only
-- carry an ability, which still identifies the boss behind a substitute rig.
function Cues.BossRegion(prefix, modelName, info)
	local look = Worlds.Looks[info.look]
	local model = (look and look.Model) or modelByAbility[info.Ability] or modelName
	return if model then prefix .. model else nil
end

-- Pip marks resolve by die. A merged or sold die produces an
-- empty strike, and the later object cleanup must not repeat the sound.
local MARKS = {
	VerdictSeal = "VerdictSealDue",
	ChargeMarks = "ChargeMarksDue",
	EmberToll = "EmberTollCollect",
	FateSpiral = "FateStrike",
	LeechBuds = "LeechBudDue",
	WeighingCut = "HexSealDue",
}
local TIMEOUT = {
	HairKnot = "HairKnotTighten",
	PhantomHat = "PhantomHatVanish",
	GiantClam = "PearlShellExpire",
	RootKnot = "RootKnotExpire",
	SoulIdol = "SoulIdolExpire",
	BoneShrine = "BoneShrineExpire",
}
local HIT_BLOCK = {
	HighRoller = true,
	GrandMagistrate = true,
	StormSovereign = true,
	HighwayHag = true,
	CrimsonAcrobat = true,
	VoidSeer = true,
	AbyssalTide = true,
	BriarSentinel = true,
	SeamShifter = true,
	HexEmperor = true,
}

function Cues.BossPenalty(record)
	local info = record.Info
	if not info or info.Cancelled then
		return nil
	end
	if info.Op == "strike" and info.Cells and info.Cells[1] then
		return MARKS[record.Ability]
	elseif info.Op == "expire" and info.Mode == "Persist" and info.TimedOut then
		return TIMEOUT[info.Kind]
	end
	return nil
end

function Cues.BossObject(record)
	local op = record.Info and record.Info.Op
	if op == "break" then
		return "BossBreak"
	end
	-- Older kits use the block cue on spawn. The later banks use weapon hits.
	local onHit = HIT_BLOCK[modelByAbility[record.Ability]]
	if (onHit and op == "hit") or (not onHit and op == "spawn") then
		return "BossBlock"
	end
	return nil
end

function Cues.Rise(modelName, variant, duration, ability)
	local model = modelByAbility[ability] or (if BOSS_THEMES[modelName] then modelName else variant)
	if ability == "IronDock" then
		return "RiseIronDock", 1.4 / duration
	end
	-- Double speed shortens the lead but preserves the ultimate's identity.
	local def = Bosses.Abilities[ability]
	local long = duration > 2 or (HIT_BLOCK[model] and def and def.CastAt > 2)
	local culling = model == "HighRoller" or model == "GrandMagistrate" or model == "StormSovereign"
	local length = if not long then 1.4 elseif culling then 3 else 3.5
	return (if long then "LongRise" else "Rise") .. tostring(model), length / duration
end

-- Keep the legacy resolver as a fallback for unrecorded actions and cold banks.
function Cues.Region(id, phase, ctx)
	if phase == "merge" then
		local pips = math.clamp(ctx.audioPips or 1, 1, 7)
		return id .. ".merge" .. (if pips == 1 then "" else "." .. pips)
	elseif phase == "fire" or phase == "launch" then
		return id .. ".fire"
	elseif phase == "hit" or phase == "impact" then
		return id .. ".hit"
	elseif (phase == "ability" or phase == "proc") and ctx.moveId then
		return id .. "." .. tostring(ctx.moveId)
	end
	return nil
end

-- Fast recordings use the same tuning with shorter envelopes and marker distances.
function Cues.AtSpeed(key, mult)
	return if mult == 2 or mult == 3 then key .. "@" .. mult else key
end

return Cues
