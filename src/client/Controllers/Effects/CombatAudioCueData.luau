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
	M01 = { "Flame", 0.61 },
	M02 = { "Flame", 0.78 },
	M03 = { "Wind", 0.76 },
	M04 = { "Shadow", 0.65 },
	M05 = { "Chime", 0.72 },
	M06 = { "Toxin", 0.62 },
	S01 = { "Machine", 0.57 },
	S02 = { "Blade", 0.59 },
	S03 = { "Shadow", 0.55 },
	S04 = { "Blade", 0.73 },
}

local BOSS_THEMES = {
	KingAnt = "Toxin",
	MageOrc = "Flame",
	CrimsonKnight = "Blade",
	CrescentLord = "Blade",
	DrumbeatFiend = "Strike",
	MountainSerpent = "Crystal",
	FlowerCurse = "Shadow",
	HighwayHag = "Flame",
	MothershipCore = "Machine",
	SpiralIdol = "Electric",
	FourHandSovereign = "Flame",
	HollowCocoonColossus = "Stone",
	GoblinKing = "Toxin",
	CursedKing = "Flame",
	CourtJester = "Blade",
	AvalancheKing = "Blade",
	BlizzardShaman = "Strike",
	IceDragon = "Crystal",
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
	["E11.stitch"] = { "Toxin", "Shadow" },
	["E11.unmake"] = { "Shadow", "Strike" },
	["E01.extract"] = { "Shadow", "Crystal" },
	["E03.deepwinter"] = { "Wind", "Crystal" },
	["M04.collapse"] = { "Shadow", "Impact" },
	["S03.rise"] = { "Shadow", "Chime" },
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
local moves = {}
for id, def in Movesets.Dice do
	-- The lead capstone can be automatic (Dream Rail, for example). Pip-seven
	-- evolution procs and secondary hits must not replay its full sound.
	local lead = def.capstone and def.capstone.moves and def.capstone.moves[1]
	for _, move in def.moves do
		local key = id .. "." .. move.id
		local accent
		for _, effect in move.effects or {} do
			accent = accent or effectVoice[effect.fx]
		end
		local signature = move.on == "Tap" or move.pip == 7 or move.pvePair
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
			capstone = lead == move and string.match(id, "^[LMS]") ~= nil,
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
	learnB = learn,
	learnK = learn,
	chip = { "ArbiterChip", 0.044, 0.68, "wheel" },
	turn = { "ArbiterTurn", 0.065, 0.72 },
	prime = { "ArbiterPrime", 0.077, 1 },
	reckon = { "ArbiterReckon", 0.079, 1 },
	halo = { "ArbiterHalo", 0.073, 0.9 },
	verdict = { "SigL08", 0.105, 1 },
	slam = { "ArbiterSlam", 0.085, 1 },
}

-- TEMPORARY: no signature stem of their own yet (bank regions may not be listed twice).
local SIGNATURE_ALIAS = { M05 = "M02", M06 = "M01" }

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
		if rule and rule.capstone then
			if follow then
				preferred = "Hit" .. voice
				volume = 0.065
			else
				preferred = "Sig" .. (SIGNATURE_ALIAS[id] or id)
				gap = 1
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
assign("DiceShuffle StitchSwap SashWhirl", "Wind", "Pop")
assign("WhiteoutPillars GateBulwark WarBanner WarChant BarkArmor", "Stone", "Chime")
assign("WhiteoutDive BladeRush AxeCleave", "Blade", "Impact")
assign("RiftSlam ThunderBeat", "Stone", "Impact")
assign("AntSwarm BroodSac Spiderlings Saplings", "Toxin", "Pop")
assign("ParryStance VowMark", "Blade", "Crystal")
assign("CrimsonFury MoltenStride", "Flame", "Blade")
assign("WingGale Updraft HiveFrenzy", "Wind", "Toxin")
assign("Chrysalis CocoonWeave Bloom CursedMend", "Chime", "Sparkle")
assign("Devour Engulf", "Shadow", "Impact")
assign("GravityHymn SpiralWail", "Shadow", "Chime")
assign("RaiderCall", "Flame", "Pop")
assign("HellfireMeteor MagmaVent Eruption", "Flame", "Impact")
assign("HexBarrier DomainBarrier", "Crystal", "Shadow")
assign("RibbonBind WebTrap RootBind", "Wind", "Crystal")
assign("Encore DrumRoll OffBeat", "Strike", "Chime")
assign("HighwayDash", "Wind", "Impact")
assign("HairSnare", "Wind", "Blade")
assign("EmberToll", "Flame", "Impact")
assign("TunnelHowl", "Shadow", "Wind")
assign("AbductionBeam DroneDeploy ShieldGrid", "Machine", "Electric")
assign("SpiralCharge", "Electric", "Impact")
assign("EyeBloom GazeLock", "Shadow", "Electric")
assign("TwinReap CrimsonGyre", "Blade", "Wind")
assign("VenomBloom", "Toxin", "Pop")
assign("ReapingGuard", "Blade", "Crystal")
assign("MeridianCompass", "Machine", "Chime")
assign("PulseStep", "Wind", "Strike")
assign("SkyHammer FaultlineKick", "Strike", "Impact")
assign("FrostFans RimeNeedles", "Blade", "Crystal")
assign("FrozenLotus PaleGarden", "Crystal", "Water")
assign("WinterMirror", "Crystal", "Sparkle")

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

function Cues.Rise(modelName, variant, duration, ability)
	local model = modelByAbility[ability] or (if BOSS_THEMES[modelName] then modelName else variant)
	local long = duration > 2
	return (if long then "LongRise" else "Rise") .. tostring(model), (if long then 3.5 else 1.4) / duration
end

return Cues
