-- Player titles: one ordered registry for client and server. A title is EARNED when the player's Stat reaches Goal (the stats
-- are derived from the profile by server Rules/Titles, so nothing is granted or migrated). The equipped id is saved in
-- profile.Titles.Equipped ("" = none), copied to the Player attribute `Title` for the overhead tag (NameTagLogic).
-- Stat = Level | RunsPlayed | BestWave | DuelWins | Kills | PlaySeconds | DiceOwned | Rolls | TrialCleared | GuideDone |
-- Legendary | Mythic | Secret (1 once a die of that rarity is owned)
-- Ids are saved: never reuse or renumber. Pure Luau, no services: runs headless.

local COMMON = Color3.fromRGB(205, 205, 215)
local UNCOMMON = Color3.fromRGB(120, 225, 130)
local RARE = Color3.fromRGB(95, 175, 255)
local EPIC = Color3.fromRGB(195, 120, 255)
local LEGENDARY = Color3.fromRGB(255, 199, 46)
local MYTHIC = Color3.fromRGB(247, 142, 236)
local CRIMSON = Color3.fromRGB(255, 111, 111) -- the Secret rarity red (Bag Parts.RarityColor.Secret)
local LIME = Color3.fromRGB(176, 255, 82)
local BETA = Color3.fromRGB(90, 225, 215)

local function def(id: string, text: string, color: Color3, stat: string, goal: number, hint: string)
	return table.freeze({ id = id, text = text, color = color, stat = stat, goal = goal, hint = hint })
end

local List = table.freeze({
	def("OWNER", "Owner", CRIMSON, "Owner", 1, "Reserved for the owner."),
	def("VIP", "VIP", LEGENDARY, "Vip", 1, "Own the VIP gamepass."), -- granted by VipService
	def("DEVPICK", "Dev's Pick", LIME, "DevPick", 1, "Only the developer gives this one."), -- admin panel only
	def("BETA", "BETA", BETA, "Beta", 1, "Joined during the beta."), -- granted on join while BETA_OPEN (ProfileService)
	def("T01", "Newcomer", COMMON, "Level", 1, "Everyone starts here."),
	def("T02", "Apprentice", UNCOMMON, "Level", 5, "Reach level 5."),
	def("T03", "Adept", UNCOMMON, "Level", 10, "Reach level 10."),
	def("T04", "Veteran", RARE, "Level", 20, "Reach level 20."),
	def("T05", "Master", EPIC, "Level", 35, "Reach level 35."),
	def("T06", "Grandmaster", LEGENDARY, "Level", 50, "Reach level 50."),
	def("T07", "Regular", COMMON, "RunsPlayed", 10, "Play 10 runs."),
	def("T08", "Seasoned", UNCOMMON, "RunsPlayed", 50, "Play 50 runs."),
	def("T09", "Relentless", RARE, "RunsPlayed", 200, "Play 200 runs."),
	def("T10", "Marathoner", EPIC, "RunsPlayed", 1000, "Play 1,000 runs."),
	def("T11", "Wave Walker", UNCOMMON, "BestWave", 15, "Reach wave 15."),
	def("T12", "Wave Breaker", RARE, "BestWave", 30, "Reach wave 30."),
	def("T13", "Tide Turner", EPIC, "BestWave", 47, "Reach wave 47."),
	def("T14", "Unbroken", LEGENDARY, "BestWave", 75, "Reach wave 75."),
	def("T15", "Eternal", MYTHIC, "BestWave", 100, "Reach wave 100."),
	def("T16", "Challenger", COMMON, "DuelWins", 1, "Win a 1v1 duel."),
	def("T17", "Duelist", RARE, "DuelWins", 10, "Win 10 duels."),
	def("T18", "Arena Champion", LEGENDARY, "DuelWins", 50, "Win 50 duels."),
	def("T19", "Slayer", UNCOMMON, "Kills", 1000, "Defeat 1,000 enemies."),
	def("T20", "Horde Breaker", EPIC, "Kills", 10000, "Defeat 10,000 enemies."),
	def("T21", "Dedicated", RARE, "PlaySeconds", 36000, "Play for 10 hours."),
	def("T22", "Collector", RARE, "DiceOwned", 20, "Own 20 different dice."),
	def("T23", "Hoarder", EPIC, "DiceOwned", 40, "Own 40 different dice."),
	def("T24", "Lucky Hand", UNCOMMON, "Rolls", 100, "Roll 100 times."),
	def("T25", "Verdant Victor", RARE, "TrialCleared", 1, "Clear the Verdant Trial."),
	def("T26", "Graduate", UNCOMMON, "GuideDone", 1, "Finish the Guidebook."),
	def("T27", "Gold Hand", LEGENDARY, "Legendary", 1, "Own a Legendary die."),
	def("T28", "Mythbound", MYTHIC, "Mythic", 1, "Own a Mythic die."),
	def("T29", "Secret Keeper", CRIMSON, "Secret", 1, "Own a Secret die."),
})

local ById = {}
for _, t in List do
	assert(ById[t.id] == nil, "TitleDefs: duplicate id " .. t.id)
	ById[t.id] = t
end
table.freeze(ById)

local TitleDefs = {}

TitleDefs.List = List
TitleDefs.ById = ById
TitleDefs.BETA_OPEN = false -- closed 2026-12-30 (owner): who has the title keeps it. Every player who joins while this is true gets the BETA title; set false to close it
TitleDefs.MAX_ID = 8 -- bytes: the EquipTitle argument limit

-- The id if it names a title, else "" (none): the one cleaner for saved and sent values.
function TitleDefs.clean(id: any): string
	return if type(id) == "string" and ById[id] ~= nil then id else ""
end

-- How far `stats` (Meta.Titles.Stats) are toward a title: 0..1 and "7 / 20" (play time in hours). nil for a granted title.
function TitleDefs.progress(def, stats: any): (number?, string?)
	local have = type(stats) == "table" and stats[def.stat]
	if type(have) ~= "number" then
		return nil, nil
	end
	local per = if def.stat == "PlaySeconds" then 3600 else 1
	have = math.clamp(have, 0, def.goal)
	return have / def.goal, `{have // per} / {def.goal // per}{if per > 1 then " hrs" else ""}`
end

-- EquipTitle guard: "" (unequip) or 1..8 bytes. Whether it exists and is earned is the rule's job.
function TitleDefs.Shape(id: any): boolean
	return type(id) == "string" and #id <= TitleDefs.MAX_ID
end

return table.freeze(TitleDefs)
