-- Group-owned UI and gameplay feedback regions, indexed in Assets/SFX/game_rework/manifest.json.
local bank = 111502961540272
local scatterBank = 102331288299447 -- RewardScatterV2.json
local uiBank = 133408410336348 -- UiFeedbackV5.json
local flashBank = 86356284008267 -- FlashStepV2.json
local showBank = 105434122343675 -- Assets/SFX/shows/manifest.json

-- Assets/SFX/rewards/manifest.json. Three impact layers may overlap the
-- number tick and rarity stamp. Keep one spare for the next frame.
local function reveal(start: number, finish: number, gain: number)
	return { id = 140331578259705, start = start, finish = finish, gain = gain, priority = 3, warm = 6 }
end

-- Raid, board and tap one-shots. The pulse is a separate, scoped loop.
local function raid(start: number, finish: number, gain: number, priority: number)
	return { id = 136993087613192, start = start, finish = finish, gain = gain, priority = priority, warm = 6 }
end

-- Assets/SFX/combat/banks/secret_drops/regions.json
local function taskCue(start: number, finish: number, gain: number, priority: number)
	return { id = 108332977983548, start = start, finish = finish, gain = gain, priority = priority, warm = 6 }
end

local function worldEvent(start: number, finish: number, gain: number)
	return { id = 70628485245739, start = start, finish = finish, gain = gain, priority = 2, warm = 4 }
end

-- Ashtara's roll: one track per rarity, as loud as the normal roll (RollCutsceneSounds). Assets/SFX/roll_event/v2
local function rollScore(id: number)
	return { id = id, gain = 0.45, priority = 3, setting = "interfaceVolume" }
end

local assets = {
	MergeStreak = { id = 103980771257757, start = 0, finish = 1.9, gain = 0.343, priority = 3, warm = 2 }, -- Assets/SFX/streak, lands at 576 ms with StreakFx
	EventRollScoreCommon = rollScore(132663751813637),
	EventRollScoreRare = rollScore(93867066003468),
	EventRollScoreEpic = rollScore(101984160436274),
	EventRollScoreLegendary = rollScore(125685445554183),
	EventRollScoreMythic = rollScore(103833632936969),
	EventRollScoreSecret = rollScore(121544691885107),
	MiniBossSpawn = worldEvent(0, 1.2, 0.15),
	BossWaveWarning = worldEvent(1.4, 3, 0.17),
	WaveStart = worldEvent(3.2, 3.8, 0.095),
	WaveClear = worldEvent(4, 4.9, 0.098),
	MergeDenied = worldEvent(5.1, 5.4, 0.106),
	UiError = worldEvent(5.6, 5.95, 0.11),
	UiEquip = worldEvent(6.15, 6.6, 0.115),
	LevelUp = worldEvent(6.8, 8.4, 0.158),
	FilmSceneS02 = { id = 135464261654543, gain = 0.42, priority = 3 },
	FilmScoreS02 = { id = 91212470820134, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS03 = { id = 137390587845315, gain = 0.42, priority = 3 },
	FilmScoreS03 = { id = 108308526715618, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS06 = { id = 108778759732453, gain = 0.42, priority = 3 },
	FilmScoreS06 = { id = 88500256320340, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS04 = { id = 79531487054250, gain = 0.42, priority = 3 },
	FilmScoreS04 = { id = 120757390703933, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS05 = { id = 110957906146814, gain = 0.42, priority = 3 },
	FilmScoreS05 = { id = 128519071100275, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS07 = { id = 105636723433628, gain = 0.42, priority = 3 },
	FilmScoreS07 = { id = 120772423192128, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS11 = { id = 104469810438617, gain = 0.42, priority = 3 },
	FilmScoreS11 = { id = 96112244094840, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS10 = { id = 136553949160948, gain = 0.42, priority = 3 },
	FilmScoreS10 = { id = 134440922584183, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS09 = { id = 70718008603510, gain = 0.42, priority = 3 },
	FilmScoreS09 = { id = 82922975433335, gain = 0.245, priority = 3, setting = "musicVolume" },
	FilmSceneS08 = { id = 93742083288313, gain = 0.42, priority = 3 },
	FilmScoreS08 = { id = 119186673870568, gain = 0.245, priority = 3, setting = "musicVolume" },
	TaskReels = taskCue(0, 1.2, 0.16, 3),
	DrumLit = taskCue(1.4, 1.8, 0.13, 2),
	TaskLaws = taskCue(2, 3.2, 0.15, 3),
	LawKept = taskCue(3.4, 4, 0.13, 2),
	LawBroken = taskCue(4.2, 5, 0.18, 3),
	TaskCircuit = taskCue(5.2, 6.4, 0.16, 3),
	CircuitLink = taskCue(6.6, 6.95, 0.09, 2),
	-- Legends of Uruk: stand-ins until its own sounds are made (docs/EVENT_URUK.md)
	TaskAuras = taskCue(0, 1.2, 0.16, 3),
	TaskScales = taskCue(2, 3.2, 0.15, 3),
	TaskCharge = taskCue(5.2, 6.4, 0.16, 3),
	TaskFlood = taskCue(0, 1.2, 0.16, 3),
	TaskGates = taskCue(2, 3.2, 0.15, 3),
	TaskTwins = taskCue(0, 1.2, 0.16, 3),
	TaskHerd = taskCue(0, 1.2, 0.16, 3),
	SovereignStep = taskCue(7.15, 7.65, 0.11, 2),
	ThrownBack = taskCue(7.85, 9.25, 0.2, 3),
	RevealToken = taskCue(9.45, 9.9, 0.12, 2),
	RewardCollectToken = taskCue(10.1, 10.28, 0.095, 2),
	MarketBuy = taskCue(10.48, 11.18, 0.15, 3),
	MarketSoldOut = taskCue(11.38, 11.73, 0.18, 3),
	ClashPulse = { id = 137761555420133, gain = 0.14, priority = 3, looped = true },
	ScoreUp = raid(0.2, 0.4, 0.052, 1),
	RoundWon = raid(0.6, 1.8, 0.21, 3),
	RoundLost = raid(2, 3.2, 0.22, 3),
	RuleOffer = raid(3.4, 4.1, 0.14, 2),
	RulePick = raid(4.3, 5.1, 0.16, 2),
	ClockLow = raid(5.3, 6.3, 0.085, 2),
	NextChampion = raid(6.5, 8.5, 0.2, 3),
	CutWarn = raid(8.7, 9.7, 0.145, 3),
	DieStep = raid(9.9, 10.2, 0.1, 2),
	CutHit = raid(10.4, 11, 0.178, 3),
	EmperorOpen = raid(11.2, 12.4, 0.18, 3),
	ClashStart = raid(12.6, 14.2, 0.22, 3),
	ClashWin = raid(14.4, 15.8, 0.22, 3),
	ClashLose = raid(16, 17.4, 0.22, 3),
	PhaseUp = raid(17.6, 19.4, 0.21, 3),
	LastSeconds = raid(19.6, 20.6, 0.084, 2),
	PunchSwing = raid(20.8, 21.05, 0.085, 1),
	PunchHit = raid(21.25, 21.55, 0.15, 2),
	BossBreak = raid(21.75, 22.95, 0.235, 3),
	ScoreUp2 = raid(23.15, 23.35, 0.052, 1),
	ScoreUp3 = raid(23.55, 23.75, 0.052, 1),
	PunchHit2 = raid(23.95, 24.25, 0.15, 2),
	PunchHit3 = raid(24.45, 24.75, 0.15, 2),
	PunchHit4 = raid(24.95, 25.25, 0.15, 2),
	RevealSlam1 = reveal(0.2, 0.5, 0.23),
	RevealSlam2 = reveal(0.7, 1, 0.23),
	RevealSlam3 = reveal(1.2, 1.5, 0.23),
	RevealWhoosh = reveal(1.7, 1.84, 0.14),
	RevealTick = reveal(2.04, 2.08, 0.093),
	RevealTotal = reveal(2.28, 2.53, 0.164),
	RevealCoin = reveal(2.73, 3.18, 0.148),
	RevealGem = reveal(3.38, 3.83, 0.133),
	RevealCrystal = reveal(4.03, 4.53, 0.127),
	RevealXp = reveal(4.73, 5.13, 0.128),
	RevealItem = reveal(5.33, 5.78, 0.14),
	RevealPotion = reveal(5.98, 6.43, 0.158),
	RevealDie = reveal(6.63, 7.13, 0.151),
	RevealChargeLegendary = reveal(7.33, 7.77, 0.178),
	RevealChargeMythic = reveal(7.97, 8.51, 0.197),
	RevealChargeSecret = reveal(8.71, 9.4, 0.237),
	RevealSlamLegendary = reveal(9.6, 10.8, 0.292),
	RevealSlamMythic = reveal(11, 12.5, 0.322),
	RevealSlamSecret = reveal(12.7, 14.5, 0.36),
	RevealStamp = reveal(14.7, 15.05, 0.211),
	-- The scores include blackout and riser. Only variable layers play alongside them.
	MythicTrait = { id = 78459054017643, gain = 0.34, priority = 3 },
	SecretTrait = { id = 133071016681424, gain = 0.34, priority = 3 },
	Evolution = { id = 114372199129131, gain = 0.34, priority = 3 },
	MythicSparkle = { id = showBank, start = 0.2, finish = 2, gain = 0.105, priority = 3 },
	SecretCrackle1 = { id = showBank, start = 2.2, finish = 2.4, gain = 0.16, priority = 3 },
	SecretCrackle2 = { id = showBank, start = 2.6, finish = 2.8, gain = 0.16, priority = 3 },
	SecretCrackle3 = { id = showBank, start = 3, finish = 3.2, gain = 0.16, priority = 3 },
	EvolveAbsorb1 = { id = showBank, start = 3.4, finish = 3.65, gain = 0.21, priority = 3 },
	EvolveAbsorb2 = { id = showBank, start = 3.85, finish = 4.1, gain = 0.21, priority = 3 },
	EvolveAbsorb3 = { id = showBank, start = 4.3, finish = 4.55, gain = 0.21, priority = 3 },
	EvolveAbsorb4 = { id = showBank, start = 4.75, finish = 5, gain = 0.21, priority = 3 },
	EvolveAbsorb5 = { id = showBank, start = 5.2, finish = 5.45, gain = 0.21, priority = 3 },
	HologramTeleport = { id = showBank, start = 5.65, finish = 6.15, gain = 0.195, priority = 2 },
	Defeat = { id = bank, start = 25.475079, finish = 28.425079, gain = 0.34, priority = 3, fallback = 104867204342762 },
	-- The first game's hits: tiny dry pops, 0.12 s each. Every die shares them, the owner wants them kept (2026-12-26).
	DiceHit1 = { id = 137084730581181, gain = 0.35, priority = 1, warm = 2 },
	DiceHit2 = { id = 79178142430899, gain = 0.35, priority = 1, warm = 2 },
	DiceHit3 = { id = 123542209920769, gain = 0.35, priority = 1, warm = 2 },
	DiceHit4 = { id = 114424909471898, gain = 0.35, priority = 1, warm = 2 },
	EnemyLeak = {
		id = bank,
		start = 15.015079,
		finish = 15.695079,
		gain = 0.27,
		priority = 3,
		fallback = 101039008689312,
	},
	FlashArrival = { id = flashBank, start = 0.66, finish = 0.92, gain = 0.19, priority = 2 },
	FlashVanish = { id = flashBank, start = 0.22, finish = 0.44, gain = 0.22, priority = 2 },
	GameOver = {
		id = bank,
		start = 28.645079,
		finish = 31.285079,
		gain = 0.34,
		priority = 3,
		fallback = 136323057125162,
	},
	RewardBurst = { id = scatterBank, start = 0.22, finish = 0.5, gain = 0.13, priority = 2 },
	RewardCollectCoin1 = {
		id = bank,
		start = 6.165034,
		finish = 6.415034,
		gain = 0.10,
		priority = 1,
		fallback = 80131966419687,
	},
	RewardCollectCoin2 = {
		id = bank,
		start = 8.135034,
		finish = 8.385034,
		gain = 0.10,
		priority = 1,
		fallback = 81917476730909,
	},
	RewardCollectCoin3 = {
		id = bank,
		start = 10.105034,
		finish = 10.355034,
		gain = 0.10,
		priority = 1,
		fallback = 94835177325922,
	},
	RewardCollectCrystal1 = {
		id = bank,
		start = 7.105034,
		finish = 7.445034,
		gain = 0.10,
		priority = 1,
		fallback = 84273282701305,
	},
	RewardCollectCrystal2 = {
		id = bank,
		start = 9.075034,
		finish = 9.415034,
		gain = 0.10,
		priority = 1,
		fallback = 77761678563365,
	},
	RewardCollectCrystal3 = {
		id = bank,
		start = 11.045034,
		finish = 11.385034,
		gain = 0.10,
		priority = 1,
		fallback = 136973607556153,
	},
	RewardCollectGem1 = {
		id = bank,
		start = 6.635034,
		finish = 6.885034,
		gain = 0.10,
		priority = 1,
		fallback = 84273282701305,
	},
	RewardCollectGem2 = {
		id = bank,
		start = 8.605034,
		finish = 8.855034,
		gain = 0.10,
		priority = 1,
		fallback = 77761678563365,
	},
	RewardCollectGem3 = {
		id = bank,
		start = 10.575034,
		finish = 10.825034,
		gain = 0.10,
		priority = 1,
		fallback = 136973607556153,
	},
	RewardCollectXp1 = {
		id = bank,
		start = 7.665034,
		finish = 7.915034,
		gain = 0.10,
		priority = 1,
		fallback = 93092396105632,
	},
	RewardCollectXp2 = {
		id = bank,
		start = 9.635034,
		finish = 9.885034,
		gain = 0.10,
		priority = 1,
		fallback = 96626801856772,
	},
	RewardCollectXp3 = {
		id = bank,
		start = 11.605034,
		finish = 11.855034,
		gain = 0.10,
		priority = 1,
		fallback = 123892714642423,
	},
	RewardPlop = {
		id = bank,
		start = 5.585034,
		finish = 5.945034,
		gain = 0.15,
		priority = 1,
		fallback = 130268998922708,
	},
	RewardScatter = { id = scatterBank, start = 0.72, finish = 0.94, gain = 0.105, priority = 2 },
	TraitBlackout = {
		id = bank,
		start = 15.915079,
		finish = 16.465079,
		gain = 0.29,
		priority = 3,
		fallback = 124754266044864,
	},
	TraitClick1 = { id = bank, start = 2.2, finish = 2.295011, gain = 0.13, priority = 1, fallback = 74189515006064 },
	TraitClick2 = {
		id = bank,
		start = 2.945011,
		finish = 3.040023,
		gain = 0.13,
		priority = 1,
		fallback = 84498490916857,
	},
	TraitClick3 = {
		id = bank,
		start = 3.690023,
		finish = 3.785034,
		gain = 0.13,
		priority = 1,
		fallback = 94178836154609,
	},
	TraitPop = {
		id = bank,
		start = 17.385079,
		finish = 17.785079,
		gain = 0.22,
		priority = 2,
		fallback = 126497960519235,
	},
	TraitReveal = {
		id = bank,
		start = 19.185079,
		finish = 20.425079,
		gain = 0.31,
		priority = 3,
		fallback = 124501558289515,
	},
	TraitRiser = {
		id = bank,
		start = 16.685079,
		finish = 17.165079,
		gain = 0.24,
		priority = 2,
		fallback = 73951685763502,
	},
	TraitScatter = {
		id = bank,
		start = 20.645079,
		finish = 21.755079,
		gain = 0.16,
		priority = 2,
		fallback = 122085405882350,
	},
	TraitSweep = {
		id = bank,
		start = 18.005079,
		finish = 18.965079,
		gain = 0.21,
		priority = 2,
		fallback = 113414971928875,
	},
	UiClick = { id = uiBank, start = 0.515011, finish = 0.62102, gain = 0.177, priority = 1 },
	UiClose = { id = uiBank, start = 1.346009, finish = 1.564014, gain = 0.177, priority = 2 },
	UiHover = { id = uiBank, start = 0.22, finish = 0.295011, gain = 0.066, priority = 1 },
	UiOpen = { id = uiBank, start = 0.84102, finish = 1.126009, gain = 0.185, priority = 2 },
	UiPop1 = { id = uiBank, start = 1.784014, finish = 1.903016, gain = 0.093, priority = 1 },
	UiPop2 = { id = uiBank, start = 2.123016, finish = 2.242018, gain = 0.093, priority = 1 },
	UiPop3 = { id = uiBank, start = 2.462018, finish = 2.58102, gain = 0.093, priority = 1 },
	Victory = { id = bank, start = 21.975079, finish = 25.255079, gain = 0.34, priority = 3, fallback = 74531418914980 },
}
-- The owner chose the original button, menu, shop, reward, dice hit and trait reroll sounds (2026-12-26): nothing replaces one.
local function isKept(key: string): boolean
	return key == "LevelUp"
		or key:match("^Ui")
		or key:match("^Market")
		or key:match("^Reward")
		or key:match("^Reveal")
		or key:match("^DiceHit")
		or key:match("^Trait")
		or key:match("Trait$") -- the scores of the two trait cutscenes, and their layers
		or key == "MythicSparkle"
		or key:match("^SecretCrackle")
end

-- Any other older sound is only replaced by a generated one. The first Astra set was synthesised by code.
for key, region in require(script.Parent.AstraFeedback) :: { [string]: any } do
	if not assets[key] or (region.generated and not isKept(key)) then
		assets[key] = region
	end
end
assets.CoopReadyFirst = table.clone(assets.CoopReady)
assets.CoopReadyFirst.takes = nil
return table.freeze(assets)
