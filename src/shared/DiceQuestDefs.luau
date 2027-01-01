-- Dice quests (docs/QUESTS_V2.md section 5): every die has a ladder of 3 quests (4 for Mythic and Secret), generated from one
-- template plus the per-rarity numbers below. Pure and shared: the server pays and tracks, the client builds its cards from the
-- same numbers, so the Meta push carries only each owned die's counters. Ids "DQ_<die>_<slot>" are saved claim keys: never renumber.
--   slot 1  Field Test : last hit on K enemies (Common..Legendary) or B bosses (Mythic, Secret) with the die; counted per run, kept
--   slot 2  Peak Form  : merge the die to pip P in one run; the best pip is kept
--   slot 3  Level N (Common..Epic) or Evolve I; slot 4 (Mythic, Secret) Evolve II: derived from the die's saved state
-- A die's state s = { Kills, Boss, Pip } (stored) + { Level, Evo } (read from profile.Dice): Progress(id, slot, s).
-- Names are original; the roster's anime links stay internal.

local FeatureLocks = require(script.Parent.FeatureLocks)

local GOLD_PER_GEM = 1.5 -- Balance.GoldPerGem: every quest pays 1.5 x its gems in gold

-- Per rarity letter: Kind of slot 1, its Goal, the Pip goal, the slot-3 Level (nil = Evolve), then per slot Gems / Crystals / Copies.
local RARITY = {
	C = {
		Kill = "Kills",
		K = 125,
		Pip = 4,
		Level = 6,
		Gems = { 40, 60, 100 },
		Crystals = { 0, 0, 0 },
		Copies = { 1, 1, 2 },
	},
	R = {
		Kill = "Kills",
		K = 150,
		Pip = 5,
		Level = 6,
		Gems = { 60, 90, 150 },
		Crystals = { 0, 0, 0 },
		Copies = { 1, 1, 1 },
	},
	E = {
		Kill = "Kills",
		K = 200,
		Pip = 5,
		Level = 5,
		Gems = { 100, 150, 250 },
		Crystals = { 0, 0, 1 },
		Copies = { 1, 0, 1 },
	},
	L = { Kill = "Kills", K = 250, Pip = 6, Gems = { 150, 250, 500 }, Crystals = { 0, 2, 3 }, Copies = { 0, 1, 1 } },
	M = {
		Kill = "Boss",
		K = 3,
		Pip = 6,
		Gems = { 250, 350, 500, 500 },
		Crystals = { 2, 3, 5, 5 },
		Copies = { 0, 1, 1, 1 },
	},
	S = {
		Kill = "Boss",
		K = 2,
		Pip = 7,
		Gems = { 350, 450, 700, 700 },
		Crystals = { 3, 4, 6, 6 },
		Copies = { 0, 1, 1, 1 },
	},
}
RARITY.C.Rarity, RARITY.R.Rarity, RARITY.E.Rarity = "Common", "Rare", "Epic"
RARITY.L.Rarity, RARITY.M.Rarity, RARITY.S.Rarity = "Legendary", "Mythic", "Secret"
local EXCLUSIVE = table.clone(RARITY.S) -- the Exclusive dice keep the letter S: a Secret die's ladder under their own name
EXCLUSIVE.Rarity = "Exclusive"
local IS_EXCLUSIVE = { S12 = true }

-- { id, die name, quest names (3 or 4) }: the 92 dice in roster order.
local ROSTER = {
	{ "C01", "Jouha", "Shard Spark", "Gem Glow", "Brimming Core" },
	{ "C02", "E-Rank Jino", "Quick Hands", "Blur of Blades", "Razor Rush" },
	{ "C03", "Tonkuma", "First Maul", "Bear Down", "Brute Force" },
	{ "C04", "Kesako", "First Sting", "Toxic Peak", "Deep Venom" },
	{ "C05", "Tai-Gyo", "Dead Aim", "Long Shot", "Steady Hand" },
	{ "C06", "Giryo", "First Ripple", "Rising Tide", "Deep Water" },
	{ "C07", "Zanitzu", "Light Sleeper", "Thunder Nap", "Storm Dream" },
	{ "C08", "Inasuki", "Wild Start", "Fang and Claw", "Unleashed" },
	{ "C09", "Kesugo", "Scout Ahead", "Murder Flight", "Dark Wings" },
	{ "C10", "Matsury", "First Lash", "Whip Dance", "Silk Storm" },
	{ "C11", "Turbo Gram", "Fast Start", "Full Sprint", "Second Wind" },
	{ "C12", "Mamu", "Mind Over", "Force Palm", "Open Mind" },
	{ "C13", "Saika", "First Seal", "Tag Chain", "Sealed Fate" },
	{ "C14", "Turbo Niko", "Lucky Start", "Nine Lives", "Fortune Paws" },
	{ "C15", "Kindo", "Take Shape", "Shifting Form", "Second Skin" },
	{ "C16", "Yajo", "First Echo", "Double Strike", "Ringing Blow" },
	{ "C17", "Inamaky", "Quiet Start", "Spoken Doom", "Voice Lost" },
	{ "C18", "Mekki", "Spear Point", "Reach Out", "Sharpened Edge" },
	{ "C19", "Shakko", "First Mend", "Patch Work", "Whole Again" },
	{ "C20", "Nabaru", "Pin Prick", "Doll Chorus", "Stitched Soul" },
	{ "C21", "Clay Scribe", "First Mark", "Full Page", "Written in Clay" },
	{ "C22", "Reed Boatman", "Cast Off", "Strong Current", "River Master" },
	{ "R01", "Go Gunho", "Rank Check", "Final Grade", "Seal of Merit" },
	{ "R02", "Yoo Janhu", "First Bounty", "Big Game", "Payday" },
	{ "R03", "Mini Borru", "Hive Start", "Thick Swarm", "Queen's Call" },
	{ "R04", "Carberos", "Fetch", "Three Heads", "Gatekeeper" },
	{ "R05", "Maichiru", "Into the Haze", "Fog of War", "Clear Skies" },
	{ "R06", "Shanobo", "First Flutter", "Wing Storm", "Chrysalis" },
	{ "R07", "Tengar", "First Beat", "Drum Roll", "Thunder Drums" },
	{ "R08", "Nazuka", "Green Shoot", "Tall Grove", "Bamboo Forest" },
	{ "R09", "Eiru", "First Flip", "Twist and Turn", "Silk Thread" },
	{ "R10", "Jejo", "Evil Glance", "Hex Sight", "Lingering Gaze" },
	{ "R11", "Ren Sawa", "Sound Check", "Drop the Bass", "Full Mix" },
	{ "R12", "Zuumo", "Light Rain", "Open Umbrella", "Storm Cover" },
	{ "R13", "Chazo", "First Draw", "Crimson Arc", "Bloodlet" },
	{ "R14", "Ijachy", "Evening Fall", "Dusk Curtain", "Night Shroud" },
	{ "R15", "Tadoh", "First Clap", "Swap Meet", "Switcheroo" },
	{ "R16", "Mei Mou", "Coin Toss", "Sworn Oath", "Heavy Purse" },
	{ "R17", "Temple Lion", "First Roar", "Bronze Mane", "Pride Leader" },
	{ "R18", "Scorpion Man", "First Sting", "Desert Watch", "Keeper of the Pass" },
	{ "E01", "Balion", "Cast a Shadow", "Deep Umbra", "Shade Lord" },
	{ "E02", "Arkitex", "Raise an Effigy", "Living Statue", "Idol Worship" },
	{ "E03", "Berukka", "First Frost", "Rime Court", "Winter's Law" },
	{ "E04", "Rangoko", "First Ember", "Burning Zeal", "Ardent Heart" },
	{ "E05", "Gyamai", "Atonement", "Heavy Chains", "Penance Paid" },
	{ "E06", "Sonemo", "Wind Cut", "Scar Storm", "Gale Force" },
	{ "E07", "Ayosei", "Reaching Hand", "Iron Grasp", "Held Fast" },
	{ "E08", "Beetavin", "Off Key", "Clashing Chords", "Pure Discord" },
	{ "E09", "Mr. Shrumpy", "Quick Snap", "Fist Frenzy", "Knuckle Law" },
	{ "E10", "Magumo", "Pack Call", "Hunting Pack", "Alpha Shadow" },
	{ "E11", "Mohido", "Soft Clay", "Shaped Spirit", "Soul Sculptor" },
	{ "E12", "Itodory", "First Spark", "Flash Point", "Black Lightning" },
	{ "E13", "Cedar Cutter", "First Notch", "Falling Giants", "Forest Road" },
	{ "E14", "Storm Bird", "First Gust", "Thunder Wings", "Storm Thief" },
	{ "L01", "Borru", "Hard Shell", "Tight Armor", "Moulting" },
	{ "L02", "Kargolan", "Rally Cry", "War Song", "Banner Raised" },
	{ "L03", "Kakushido", "Moonrise", "Silver Tide", "Lunar Crown" },
	{ "L04", "Anmo", "All Aboard", "Express Line", "Last Station" },
	{ "L05", "Vemora", "Power On", "Mecha March", "Overclock" },
	{ "L06", "Raikashi", "Haunt", "Linked Souls", "Phantom Rite" },
	{ "L07", "Kanjako", "Seal Placed", "Locked Cube", "Broken Seal" },
	{ "L08", "Mahuragu", "Judge's Gavel", "Fair Verdict", "Final Ruling" },
	{ "L09", "Hagurama", "Court Opens", "Full Bench", "Final Judgment" },
	{ "L10", "Tsakuma", "Heavy Star", "Critical Mass", "Event Horizon" },
	{ "L11", "Neoyo", "Frame One", "Final Cut", "Second Take" },
	{ "L12", "Mechumaro", "First Strings", "Full Charge", "Master of Puppets" },
	{ "L13", "Dogan", "First Bite", "Feeding Time", "The Whole Sea" },
	{ "L14", "Humbaba", "Rustling Leaves", "Seven Terrors", "Heart of Cedar" },
	{ "L15", "Lamassu", "Open Gate", "Stone Wings", "Eternal Watch" },
	{ "M01", "Komysh", "Wing Beat", "Dread Peak", "Dragon Descent", "Skyfall" },
	{ "M02", "Tenjiru", "Dawn Strike", "Sun Peak", "Eclipse", "High Noon" },
	{ "M03", "Okoron", "Hell Gate", "Rush Hour", "Inferno Form", "Hellbent" },
	{ "M04", "Gajou", "Void Walker", "Twin Peak", "Two Become One", "Void Eternal" },
	{ "M05", "Hasoko", "Opening Trick", "Full House", "Wild Hand", "Last Laugh" },
	{ "M06", "Honamy", "First Sprout", "Tall Canopy", "Deep Roots", "Evergreen" },
	{ "M07", "Tajii", "First Contract", "Lone Hunter", "Heaven Cut", "Unbound Blade" },
	{ "M08", "Gatoh", "Spirit Catch", "Rising Spiral", "Eye of the Storm", "Endless Parade" },
	{ "M09", "Nonamin", "On the Clock", "Seven to Three", "Exact Point", "Overtime Pay" },
	{ "M10", "Gugalanna", "First Hoofbeat", "Red Horns", "Sky Breaker", "Drought's End" },
	{ "M11", "Shamash", "First Light", "High Judge", "Open Scales", "Endless Noon" },
	{ "S01", "Sarpon", "Tractor Beam", "Mothership Peak", "Abduction", "Total Takeover" },
	{ "S02", "Sokuno", "Shrine Awakens", "Ruin Peak", "Desecration", "Shrine of Ruin" },
	{ "S03", "Monarch Jino", "Shadow Roll", "Sovereign Peak", "Arise", "Monarch Reborn" },
	{ "S04", "Agrys", "First Blood", "Crimson Peak", "Red Ascension", "Blood Eternal" },
	{ "S05", "Yotta", "The Ring", "Vow Peak", "Queen Unveiled", "Forever Bound" },
	{ "S06", "Jagu", "First Smoke", "Vow of Ash", "Crater Opened", "The Sky Burns" },
	{ "S07", "True Mohido", "First Stitch", "Whole Cloth", "Needle Crown", "The Masterpiece" },
	{ "S08", "King Gilga", "First Blade", "Open Treasury", "King of Uruk", "All Is Mine" },
	{ "S09", "Ashtara", "First Veil", "Seventh Gate", "Morning Star", "Queen of Heaven" },
	{ "S10", "Enkiru", "First Breath", "Wild Run", "Equal of Kings", "Heart of Clay" },
	{ "S11", "Ereshka", "First Lamp", "Seven Keys", "Queen Below", "No Way Back" },
	{ "S12", "Tiamat", "First Swell", "Rising Sea", "The Mother Wakes", "Before All Things" },
}

-- Hand-written wording for the showcase dice: [id] = { [slot] = text }. Same conditions as the template.
-- Title hooks (docs/QUESTS_V2.md section 7) stay unset until the Titles work defines the DQT_ ids: pending names Voidbound (M04),
-- Risen (S03), Crimson Court (S04), Skyfallen (M01), Beyond the Veil (S01), Shrinebreaker (S02), Sunwarden (M02), Hellbent (M03).
local SHOWCASE = {
	M04 = {
		"Finish 3 bosses with the final blow from Gajou.",
		"Merge Gajou to pip 6.",
		"Awaken Gajou.",
		"Awaken Gajou a second time.",
	},
	S03 = {
		"Take the last hit on 2 bosses with Monarch Jino.",
		"Bring Monarch Jino to pip 7.",
		"Awaken Monarch Jino.",
		"Awaken Monarch Jino again.",
	},
	S04 = {
		"Land the last hit on 2 bosses with Agrys.",
		"Bring Agrys to pip 7.",
		"Awaken Agrys.",
		"Awaken Agrys a second time.",
	},
	M01 = {
		"Land the last hit on 3 bosses with Komysh.",
		"Bring Komysh to pip 6.",
		"Awaken Komysh.",
		"Awaken Komysh a second time.",
	},
	S01 = {
		"Land the last hit on 2 bosses with Sarpon.",
		"Bring Sarpon to pip 7.",
		"Awaken Sarpon.",
		"Awaken Sarpon a second time.",
	},
	S02 = {
		"Land the last hit on 2 bosses with Sokuno.",
		"Bring Sokuno to pip 7.",
		"Awaken Sokuno.",
		"Awaken Sokuno a second time.",
	},
	M02 = {
		"Land the last hit on 3 bosses with Tenjiru.",
		"Bring Tenjiru to pip 6.",
		"Awaken Tenjiru.",
		"Awaken Tenjiru a second time.",
	},
	M03 = {
		"Land the last hit on 3 bosses with Okoron.",
		"Bring Okoron to pip 6.",
		"Awaken Okoron.",
		"Awaken Okoron a second time.",
	},
}

local DiceQuestDefs = {}

DiceQuestDefs.Ids = {} -- every id in roster order
local BY_ID = {}
for _, row in ROSTER do
	local id = row[1]
	assert(RARITY[string.sub(id, 1, 1)], "DiceQuestDefs: no rarity for " .. id)
	BY_ID[id] = row
	table.insert(DiceQuestDefs.Ids, id)
end
table.freeze(DiceQuestDefs.Ids)

function DiceQuestDefs.Has(id: any): boolean
	return type(id) == "string" and BY_ID[id] ~= nil
end

-- The dice of the event Legends of Uruk (Config/Balance.EventDice): a player without them does not see them before it opens.
local EVENT = "C21 C22 R17 R18 E13 E14 L14 L15 M10 M11 S08 S09 S10 S11 S12"
function DiceQuestDefs.IsEvent(id: string): boolean
	return string.find(EVENT, id, 1, true) ~= nil
end

function DiceQuestDefs.Unannounced(id: string): boolean
	return FeatureLocks.IsLocked("EventUruk") and DiceQuestDefs.IsEvent(id)
end

local function rarityOf(id: string)
	return if IS_EXCLUSIVE[id] then EXCLUSIVE else RARITY[string.sub(id, 1, 1)]
end

function DiceQuestDefs.Rarity(id: string): string
	return rarityOf(id).Rarity
end

-- 3 (Common to Legendary) or 4 (Mythic and better).
function DiceQuestDefs.Count(id: string): number
	return #rarityOf(id).Gems
end

function DiceQuestDefs.DieName(id: string): string
	return BY_ID[id][2]
end

-- The saved claim key / ClaimQuest id of a slot: "DQ_C01_2".
function DiceQuestDefs.QuestId(id: string, slot: number): string
	return "DQ_" .. id .. "_" .. slot
end

-- (dieId, slot) for a well-formed quest id of a known die and an existing slot, else nil. The digit must be written plainly.
function DiceQuestDefs.Parse(questId: any): (string?, number?)
	if type(questId) ~= "string" then
		return nil, nil
	end
	local die, digit = string.match(questId, "^DQ_(%w+)_(%d)$")
	if die == nil or BY_ID[die] == nil then
		return nil, nil
	end
	local slot = tonumber(digit)
	if slot == nil or slot < 1 or slot > DiceQuestDefs.Count(die) then
		return nil, nil
	end
	return die, slot
end

-- Which stored counter slot 1 reads: "Kills" or "Boss".
function DiceQuestDefs.KillField(id: string): string
	return rarityOf(id).Kill
end

function DiceQuestDefs.Goal(id: string, slot: number): number
	local r = rarityOf(id)
	if slot == 1 then
		return r.K
	elseif slot == 2 then
		return r.Pip
	elseif slot == 3 then
		return r.Level or 1 -- a Level, or Evo 1
	end
	return 2 -- Evo 2
end

-- Quest title and condition text.
function DiceQuestDefs.Name(id: string, slot: number): string
	return BY_ID[id][2 + slot]
end

function DiceQuestDefs.Desc(id: string, slot: number): string
	local shown = SHOWCASE[id]
	if shown and shown[slot] then
		return shown[slot]
	end
	local r, die, goal = rarityOf(id), BY_ID[id][2], DiceQuestDefs.Goal(id, slot)
	if slot == 1 then
		return string.format(
			"Land the last hit on %d %s with %s.",
			goal,
			if r.Kill == "Boss" then "bosses" else "enemies",
			die
		)
	elseif slot == 2 then
		return string.format("Merge %s to pip %d in one run.", die, goal)
	elseif slot == 3 and r.Level then
		return string.format("Raise %s to level %d.", die, goal)
	end
	return if slot == 3 then "Awaken " .. die .. "." else "Awaken " .. die .. " a second time."
end

-- Reward bundle of a slot (Rules/Rewards shape): Gold, Gems, TraitCrystals?, Dice = { [id] = copies }?.
function DiceQuestDefs.Reward(id: string, slot: number)
	local r = rarityOf(id)
	local gems = r.Gems[slot]
	return {
		Gold = math.floor(gems * GOLD_PER_GEM + 0.5),
		Gems = gems,
		TraitCrystals = if r.Crystals[slot] > 0 then r.Crystals[slot] else nil,
		Dice = if r.Copies[slot] > 0 then { [id] = r.Copies[slot] } else nil,
	}
end

-- Progress of a slot, capped at its Goal. s = { Kills, Boss, Pip, Level, Evo } (missing = 0; Level defaults to 1).
function DiceQuestDefs.Progress(id: string, slot: number, s: any): number
	local goal = DiceQuestDefs.Goal(id, slot)
	local value
	if slot == 1 then
		value = s[DiceQuestDefs.KillField(id)] or 0
	elseif slot == 2 then
		value = s.Pip or 0
	elseif slot == 3 and rarityOf(id).Level then
		value = s.Level or 1
	else
		value = s.Evo or 0
	end
	return math.min(goal, value)
end

return table.freeze(DiceQuestDefs)
