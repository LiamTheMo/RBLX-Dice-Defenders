-- Quest Log pure logic: row building, filtering, sorting, text formatting. No Instances (unit-tested headless).
-- Display only: claim states and targets just enable buttons; the server re-checks every ClaimQuest.

local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local PlayLogic = require(script.Parent.Parent.Play.PlayLogic)
local Sprites = require(script.Parent.Parent.Sprites)
local DiceQuestDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DiceQuestDefs"))

local QuestLogic = {}

local DAY, HOUR, MIN = 86400, 3600, 60
local SECTION_ICON = { Daily = "IconDie", Weekly = "IconGalaxyDie", Dice = "IconDie", Event = "IconCrown" }
local ART = Sprites.Quest
-- A quest's faint art, by the server counter it reads (a QuestSprites key or an image id); others take their section's icon.
local COUNTER_ICON = {
	Kills = Sprites.Wave.Regular,
	CoopKills = ART.Coop,
	BossKills = Sprites.Wave.Boss,
	Runs = ART.Runs,
	CoopRuns = ART.Coop,
	StageClears = ART.Stages,
	StageWaves = ART.Stages,
	Flawless = Sprites.Hud.HeartFull,
	RangerClears = ART.Ranger,
	ChallengeClears = ART.Challenge,
	InfWave10 = ART.Infinite,
	InfWave15 = ART.Infinite,
	InfWave20 = ART.Infinite,
	InfWave30 = ART.Infinite,
	InfWaves = ART.Infinite,
	Summons = ART.Summon,
	Merges = ART.Merge,
	Rolls = Sprites.HudIcon.Roll,
	Rerolls = Sprites.TraitCrystal,
	Shards = ART.Shards,
	Pip5 = ART.Pips,
	Pip7 = ART.Pips,
	Upgrades = ART.Upgrade,
	Evolves = ART.Evolve,
	DuelWins = ART.Duel,
}
local SECTION_ORDER = { "Daily", "Weekly", "Endless", "Event" } -- the Dice rows (QuestLogic.diceRows) follow these
-- Reward line Kind -> icon: a QuestSprites key, or the HUD coin / gem asset id (menus reuse the HUD currency icons).
local REWARD_ICON = {
	Gold = Sprites.Coin,
	Gems = Sprites.Gem,
	Xp = "BadgeXp",
	Material = "Crystals",
	Item = "Potion",
	Die = "IconDie",
	Cosmetic = "CrownPlain",
}
local COUNTER_LABEL = { Gold = "Gold", Gems = "Gems", Xp = "XP" }
local CATALOG_LIST = { Material = "Items", Item = "Items", Cosmetic = "Cosmetics", Die = "Dice" }

-- 2,500 / -2,500
function QuestLogic.format(n: number): string
	return NumberFormat.Commas(math.floor(n))
end

function QuestLogic.percent(progress: number, goal: number): number
	if goal <= 0 then
		return 0
	end
	return math.clamp(progress / goal, 0, 1)
end

-- 4000 -> "4k", 1250 -> "1.25k" (Play's rule: up to two decimals, none when not needed); used wherever a menu shows an amount.
QuestLogic.short = PlayLogic.short

function QuestLogic.progressText(progress: number, goal: number): string
	return QuestLogic.short(progress) .. " / " .. QuestLogic.short(goal)
end

function QuestLogic.resetText(secondsLeft: number): string
	local s = math.floor(secondsLeft)
	if s >= DAY then
		return string.format("%dd %dh", s // DAY, s % DAY // HOUR)
	elseif s >= HOUR then
		return string.format("%dh %dm", s // HOUR, s % HOUR // MIN)
	elseif s >= MIN then
		return string.format("%dm", s // MIN)
	end
	return "<1m"
end

local function complete(row): boolean
	return row.Goal > 0 and row.Progress >= row.Goal
end

function QuestLogic.claimState(row): string
	if row.Claimed then
		return "Claimed"
	elseif complete(row) or (row.ClaimIds ~= nil and #row.ClaimIds > 0) then -- a Dice card claims its finished quests
		return "Claim"
	end
	return "Progress"
end

local function realRow(q)
	if type(q) ~= "table" or type(q.Id) ~= "string" or type(q.Name) ~= "string" then
		return nil
	end
	if type(q.Goal) ~= "number" or type(q.Progress) ~= "number" then
		return nil
	end
	return {
		Id = q.Id,
		Name = q.Name,
		Desc = if type(q.Desc) == "string" then q.Desc else "",
		Icon = if q.Chest == true
			then "IconChest"
			else COUNTER_ICON[q.Counter] or SECTION_ICON[q.Section] or "IconQuestScroll",
		Chest = q.Chest == true,
		Chapter = if type(q.Chapter) == "number" then q.Chapter else 1,
		Goal = q.Goal,
		Progress = q.Progress,
		Gold = if type(q.Gold) == "number" then q.Gold else 0,
		Gems = if type(q.Gems) == "number" and q.Gems > 0 then q.Gems else nil, -- nil hides the gems box
		TraitCrystals = if type(q.TraitCrystals) == "number" and q.TraitCrystals > 0 then q.TraitCrystals else nil,
		RandomDie = if type(q.RandomDie) == "string" then q.RandomDie else nil,
		Items = if type(q.Items) == "table" then q.Items else nil,
		Section = q.Section,
		Claimed = q.Claimed == true,
		Soon = q.Soon == true, -- the server says this step is not open yet (a locked feature; never for an admin)
	}
end

-- A quest or die row's rewards as reward-cell chips (Controllers/RewardCell): gold, gems, crystals, dice, then shards and materials.
function QuestLogic.rewardChips(row)
	local chips = {}
	local function add(kind: string, n: any, extra)
		if type(n) == "number" and n > 0 then
			local chip = extra or {}
			chip.Kind, chip.Text = kind, QuestLogic.short(n)
			table.insert(chips, chip)
		end
	end
	add("Coin", row.Gold)
	add("Gem", row.Gems)
	add("TraitCrystal", row.TraitCrystals)
	add("RandomDie", if row.RandomDie then 1 else nil, { Id = row.RandomDie })
	add("Die", row.Copies, { Id = row.Die })
	for _, item in row.Items or {} do
		if type(item) == "table" and type(item.Id) == "string" then
			local shard = string.sub(item.Id, 1, 6) == "Tablet" -- the cell names and colours a shard by its id
			add("Item", item.Amount, {
				Id = item.Id,
				Label = if shard then nil else item.Name,
				Rarity = if shard then nil else item.Rarity,
			})
		end
	end
	return chips
end

-- Meta.Quests (may be nil/malformed) grouped Daily, Weekly, Endless, Event by their Section.
function QuestLogic.questRows(quests)
	local buckets = { Daily = {}, Weekly = {}, Endless = {}, Event = {} }
	if type(quests) == "table" then
		for _, q in quests do
			local row = realRow(q)
			if row and buckets[row.Section] then
				table.insert(buckets[row.Section], row)
			end
		end
	end
	local out = {}
	for _, section in SECTION_ORDER do
		for _, row in buckets[section] do
			table.insert(out, row)
		end
	end
	return out
end

-- The completion reward row (Section "GuideFinal") of Guidebook chapter `chapter` (default: the chapter in progress), or nil.
function QuestLogic.guideFinal(quests, chapter: number?)
	chapter = chapter or QuestLogic.guideChapter(quests)
	if type(quests) == "table" then
		for _, q in quests do
			local row = realRow(q)
			if row and row.Section == "GuideFinal" and row.Chapter == chapter then
				return row
			end
		end
	end
	return nil
end

-- The Guidebook steps (Section "Guide") of every chapter, in catalog order: they never appear in the quest log's sections.
-- A step pays after the one before it, chapter I first.
function QuestLogic.guideRows(quests)
	local out = {}
	local gate -- the last step that gates the next one (a SOON step does not)
	if type(quests) == "table" then
		for _, q in quests do
			local row = realRow(q)
			if row and row.Section == "Guide" then
				row.Locked = gate ~= nil and (gate.Locked or not gate.Claimed) -- steps pay in order
				if not row.Soon then
					gate = row
				end
				table.insert(out, row)
			end
		end
	end
	return out
end

-- The chapter the Guidebook shows progress for: I until all its steps are claimed, then II.
function QuestLogic.guideChapter(quests): number
	for _, row in QuestLogic.guideRows(quests) do
		if row.Chapter == 1 and not row.Claimed and not row.Soon then
			return 1
		end
	end
	-- the chapter I completion reward keeps chapter I on screen until it is claimed (or its button would vanish)
	local final = QuestLogic.guideFinal(quests, 1)
	if final and not final.Claimed then
		return 1
	end
	return 2
end

-- How many Guidebook steps (and chapter rewards) are complete and not yet claimed (the red mark on the lobby's Guide button).
function QuestLogic.guideClaimable(quests): number
	local n = 0
	for _, chapter in { 1, 2 } do
		local final = QuestLogic.guideFinal(quests, chapter)
		if final and QuestLogic.claimState(final) == "Claim" then
			n += 1
		end
	end
	for _, row in QuestLogic.guideRows(quests) do
		if QuestLogic.claimState(row) == "Claim" and not row.Locked and not row.Soon then
			n += 1
		end
	end
	return n
end

-- Why the lobby's Guide arrow shows: "New" until the Guide is first opened with the first step unclaimed; "Done" once, when
-- that first step is finished and waiting to be claimed (`donePointed`: the Guide was already opened in that state); else nil.
function QuestLogic.guidePoint(first, guideSeen: boolean, donePointed: boolean): string?
	if first == nil then
		return nil
	elseif not guideSeen and not first.Claimed then
		return "New"
	elseif QuestLogic.claimState(first) == "Claim" and not donePointed then
		return "Done"
	end
	return nil
end

-- The Chapter I step whose reward waits after a run (its id), or nil: a step still in progress is never forced on the player.
function QuestLogic.guideReward(quests): string?
	for _, row in QuestLogic.guideRows(quests) do
		if row.Chapter == 1 and not row.Claimed and not row.Soon then
			return if QuestLogic.claimState(row) == "Claim" then row.Id else nil
		end
	end
	return nil -- only the chapter reward is left: the arrow on the Guide button points at it
end

-- How many quests are complete and not yet claimed (the red number on the lobby's Quests button).
function QuestLogic.claimableCount(quests, diceQuests): number
	local n = 0
	for _, row in QuestLogic.questRows(quests) do
		if QuestLogic.claimState(row) == "Claim" then
			n += 1
		end
	end
	for _, row in QuestLogic.diceRows(diceQuests) do
		if QuestLogic.claimState(row) == "Claim" then
			n += 1
		end
	end
	return n
end

local function trimLower(query: string?): string
	return string.lower(string.match(query or "", "^%s*(.-)%s*$") or "")
end

local function matches(item, q: string): boolean
	return q == ""
		or string.find(string.lower(item.Name or ""), q, 1, true) ~= nil
		or string.find(string.lower(item.Desc or ""), q, 1, true) ~= nil
end

-- The rows with something to claim first; the order is kept otherwise.
function QuestLogic.readyFirst(rows)
	local out, rest = {}, {}
	for _, row in rows do
		table.insert(if QuestLogic.claimState(row) == "Claim" then out else rest, row)
	end
	table.move(rest, 1, #rest, #out + 1, out)
	return out
end

-- mode: All | Daily | Weekly | Endless | Dice | Event | Claimable
function QuestLogic.filterQuests(rows, query: string?, mode: string?)
	local q = trimLower(query)
	local out = {}
	for _, row in rows do
		local ok
		if mode == "Claimable" then
			ok = QuestLogic.claimState(row) == "Claim"
		else
			ok = mode == nil or mode == "All" or row.Section == mode
		end
		if ok and matches(row, q) then
			table.insert(out, row)
		end
	end
	return out
end

-- Name-only search for achievements / mastery.
function QuestLogic.filterByName(items, query: string?)
	local q = trimLower(query)
	local out = {}
	for _, item in items do
		if q == "" or string.find(string.lower(item.Name or ""), q, 1, true) then
			table.insert(out, item)
		end
	end
	return out
end

-- Stable copy sort: `before(a, b)` is the primary order, original index breaks ties.
local function stableSort(items, before)
	local list = {}
	for i, item in items do
		list[i] = { Item = item, Index = i }
	end
	table.sort(list, function(a, b)
		if before(a.Item, b.Item) then
			return true
		elseif before(b.Item, a.Item) then
			return false
		end
		return a.Index < b.Index
	end)
	local out = {}
	for i, entry in list do
		out[i] = entry.Item
	end
	return out
end

local function achPercent(a): number
	return QuestLogic.percent(a.Progress, a.Goal)
end

-- Complete first, then in progress.
local function achGroup(a): number
	return if achPercent(a) >= 1 then 1 else 2
end

local function nameLess(a, b): boolean
	return string.lower(a.Name or "") < string.lower(b.Name or "")
end

function QuestLogic.sortAchievements(items, key: string?)
	if key == "ProgressAsc" then
		return stableSort(items, function(a, b)
			return achPercent(a) < achPercent(b)
		end)
	elseif key == "Name" then
		return stableSort(items, nameLess)
	end
	return stableSort(items, function(a, b)
		local ga, gb = achGroup(a), achGroup(b)
		if ga ~= gb then
			return ga < gb
		end
		return ga == 2 and achPercent(a) > achPercent(b)
	end)
end

function QuestLogic.sortMastery(rows, key: string?)
	if key == "LevelAsc" then
		return stableSort(rows, function(a, b)
			return a.Level < b.Level
		end)
	elseif key == "Name" then
		return stableSort(rows, nameLess)
	end
	return stableSort(rows, function(a, b)
		return a.Level > b.Level
	end)
end

function QuestLogic.achievementCount(items): (number, number)
	local done = 0
	for _, a in items do
		if achPercent(a) >= 1 then
			done += 1
		end
	end
	return done, #items
end

-- Icon for one Catalog reward line {Kind, Id?, Amount}: a QuestSprites key or a raw asset id (draw with Draw.icon).
function QuestLogic.rewardIcon(line): string
	return REWARD_ICON[line and line.Kind] or "Crystals"
end

-- "30 Gems + Gold Pouch": Catalog reward lines as text; ids are named from the catalogue lists (" x2" when more than one).
function QuestLogic.rewardsText(lines, catalog): string
	local parts = {}
	for _, line in lines or {} do
		local text = COUNTER_LABEL[line.Kind]
		if text then
			text = QuestLogic.format(line.Amount) .. " " .. text
		else
			text = line.Id or line.Kind
			for _, entry in catalog and catalog[CATALOG_LIST[line.Kind]] or {} do
				if entry.Id == line.Id then
					text = entry.Name
				end
			end
			if line.Amount > 1 then
				text ..= " x" .. QuestLogic.format(line.Amount)
			end
		end
		table.insert(parts, text)
	end
	return table.concat(parts, " + ")
end

-- Catalog.Achievements (config order) joined with Meta.Achievements by Id; one missing from either side is left out.
-- { Id, Name, Desc, Goal, Badge, Rewards, Progress, Claimed }
function QuestLogic.achievementRows(catalog, meta)
	local state = {}
	for _, s in meta and meta.Achievements or {} do
		if type(s) == "table" and type(s.Id) == "string" and type(s.Progress) == "number" then
			state[s.Id] = s
		end
	end
	local out = {}
	for _, a in catalog and catalog.Achievements or {} do
		local s = state[a.Id]
		if s then
			table.insert(out, {
				Id = a.Id,
				Name = a.Name,
				Desc = a.Desc,
				Goal = a.Goal,
				Badge = a.Badge,
				Rewards = a.Rewards or {},
				Progress = s.Progress,
				Claimed = s.Claimed == true,
			})
		end
	end
	return out
end

-- Die art: the elemental Sprites.DieArt image, else the roll glyph tinted with the Display colour (the Bag DICE rule).
local function dieArt(id: string): (string, Color3?)
	local name = Sprites.DieArt[id]
	local art = name and Sprites.Dice[name]
	if art then
		return art, nil
	end
	local info = Display.Dice[id]
	return Sprites.Icon.Roll, info and info.Color
end
QuestLogic.dieArt = dieArt -- the Roll menu's die tiles use the same rule

-- One row per Meta.Mastery entry (owned dice): { Id, Name, Level, Xp, XpGoal, Art, Tint?, Milestones }, each milestone
-- { Lv, Icon (its first reward line), Name (rewardsText), State = Done (claimed) | Claimable (Level >= Lv) | Locked }.
function QuestLogic.masteryRows(catalog, meta)
	local names = {}
	for _, d in catalog and catalog.Dice or {} do
		names[d.Id] = d.Name
	end
	local milestones = catalog and catalog.Mastery and catalog.Mastery.Milestones or {}
	local out = {}
	for _, m in meta and meta.Mastery or {} do
		if type(m) == "table" and type(m.Id) == "string" and type(m.Level) == "number" then
			local claimed = {}
			for _, lv in m.Claimed or {} do
				claimed[lv] = true
			end
			local list = {}
			for _, ms in milestones do
				table.insert(list, {
					Lv = ms.Lv,
					Icon = QuestLogic.rewardIcon(ms.Rewards[1]),
					Name = QuestLogic.rewardsText(ms.Rewards, catalog),
					State = if claimed[ms.Lv] then "Done" elseif m.Level >= ms.Lv then "Claimable" else "Locked",
				})
			end
			local art, tint = dieArt(m.Id)
			local info = Display.Dice[m.Id]
			table.insert(out, {
				Id = m.Id,
				Name = names[m.Id] or (info and info.Name) or m.Id,
				Level = m.Level,
				Xp = m.Xp or 0,
				XpGoal = m.XpGoal or 0,
				Art = art,
				Tint = tint,
				Milestones = list,
			})
		end
	end
	return out
end

-- The Mastery detail's CLAIM: ("<dieId>:<Lv>" of the lowest Claimable milestone or nil, state Claim | Claimed | Progress).
function QuestLogic.masteryClaim(row): (string?, string)
	local done = 0
	for _, m in row.Milestones do
		if m.State == "Claimable" then
			return row.Id .. ":" .. m.Lv, "Claim"
		elseif m.State == "Done" then
			done += 1
		end
	end
	return nil, if done > 0 and done == #row.Milestones then "Claimed" else "Progress"
end

-- The first two milestones not yet claimed.
function QuestLogic.nextRewards(row)
	local out = {}
	for _, m in row.Milestones do
		if m.State ~= "Done" and #out < 2 then
			table.insert(out, m)
		end
	end
	return out
end

-- The Dice tab: one row per die (owned dice first in roster order, then the unowned ones locked and greyed).
-- `meta` = Meta.DiceQuests { {Id, Kills, Boss, Pip, Level, Evo, Claimed = bitmask} }. A row: Id "DIE_<die>", Goal = the die's quest count,
-- Progress = quests done, Desc = the next open quest with its count, ClaimIds = the ClaimQuest ids of the finished ones (Gems / Gold /
-- TraitCrystals / Copies sum the waiting rewards, or show the next open quest's when none waits), Pips = { { Done, Claimed } } for the bar, Unowned = true for a die the player does not have.
function QuestLogic.diceRows(meta)
	local byDie = {}
	if type(meta) == "table" then
		for _, e in meta do
			if type(e) == "table" and type(e.Id) == "string" and DiceQuestDefs.Has(e.Id) then
				byDie[e.Id] = e
			end
		end
	end
	local function num(v)
		return if type(v) == "number" and v >= 0 then v else 0
	end
	local owned, locked = {}, {}
	for _, die in DiceQuestDefs.Ids do
		local e = byDie[die]
		if e == nil and DiceQuestDefs.Unannounced(die) then
			continue
		end
		local count = DiceQuestDefs.Count(die)
		local state = {
			Kills = num(e and e.Kills),
			Boss = num(e and e.Boss),
			Pip = num(e and e.Pip),
			Level = math.max(1, num(e and e.Level)),
			Evo = num(e and e.Evo),
		}
		local mask = num(e and e.Claimed)
		local row = {
			Id = "DIE_" .. die,
			Die = die,
			Name = DiceQuestDefs.DieName(die),
			Section = "Dice",
			Icon = dieArt(die),
			Goal = count,
			Progress = 0,
			Gold = 0,
			Desc = "",
			Pips = {},
			ClaimIds = {},
			Unowned = e == nil,
			Claimed = false,
		}
		local total, nextReward, nextText = { Gems = 0, Gold = 0, TraitCrystals = 0, Copies = 0 }, nil, nil
		local function pay(reward)
			total.Gems += reward.Gems
			total.Gold += reward.Gold
			total.TraitCrystals += reward.TraitCrystals or 0
			total.Copies += reward.Dice and reward.Dice[die] or 0
		end
		for slot = 1, count do
			local goal = DiceQuestDefs.Goal(die, slot)
			local progress = DiceQuestDefs.Progress(die, slot, state)
			local claimed = math.floor(mask / 2 ^ (slot - 1)) % 2 == 1
			local done = progress >= goal
			table.insert(row.Pips, { Done = done, Claimed = claimed })
			if done then
				row.Progress += 1
			end
			if done and not claimed then
				table.insert(row.ClaimIds, DiceQuestDefs.QuestId(die, slot))
				pay(DiceQuestDefs.Reward(die, slot))
			elseif not done and nextText == nil then
				nextReward = DiceQuestDefs.Reward(die, slot)
				nextText = `{DiceQuestDefs.Desc(die, slot)} ({QuestLogic.format(progress)} / {QuestLogic.format(goal)})`
			end
		end
		if #row.ClaimIds == 0 and nextReward then
			pay(nextReward)
		end
		row.Gold, row.Copies, row.TraitCrystals = total.Gold, total.Copies, total.TraitCrystals
		row.Gems = if total.Gems > 0 then total.Gems else nil
		row.Claimed = e ~= nil and #row.ClaimIds == 0 and row.Progress >= count
		row.Desc = if e == nil
			then "Not owned yet: roll or earn this die to start its quests"
			else nextText or "All quests complete"
		row.Progress = math.min(row.Progress, count)
		table.insert(if e == nil then locked else owned, row)
	end
	for _, row in locked do
		table.insert(owned, row)
	end
	return owned
end

return QuestLogic
