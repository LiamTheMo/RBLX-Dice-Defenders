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

-- The Chapter I step whose reward waits after a run (its id), or nil: a step still in progress is never forced on the player.
function QuestLogic.guideReward(quests): string?
	for _, row in QuestLogic.guideRows(quests) do
		if row.Chapter == 1 and not row.Claimed and not row.Soon then
			return if QuestLogic.claimState(row) == "Claim" then row.Id else nil
		end
	end
	return nil -- only the chapter reward is left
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
