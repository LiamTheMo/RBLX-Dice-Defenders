-- DICE tab: owned dice from the Meta payload, then unowned playable dice ("Not owned"), then the
-- unreleased catalogue (Display.Locked). Pure data -> models; no UI, no authority.

local Sprites = require(script.Parent.Parent.Parent.Sprites)
local BagLogic = require(script.Parent.Parent.BagLogic)
local EvolveLogic = require(script.Parent.Parent.EvolveLogic)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local PipAbilities = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PipAbilities"))
local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local DieMastery = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DieMastery"))

local Dice = {}

Dice.Id = "DICE"
Dice.Label = "DICE"
Dice.Icon = "IconDice"
Dice.Fallback = Sprites.Icon.Roll -- tinted glyph for dice without art
Dice.Grid = "Dice"
Dice.Placeholder = "Search"
Dice.DefaultSort = "Rarity"
Dice.EmptyText = "No dice found"
Dice.DetailW = 368 -- mockup detail panel width
Dice.HasTopBar = true -- UNEQUIP ALL row above the detail panel (Bag builds it)

-- Die art asset id, or nil (the grid then tints its fallback glyph).
local function art(id: string): string?
	local name = Sprites.DieArt[id]
	return name and Sprites.Dice[name] or nil
end

local function inDeck(meta, id: string): boolean
	return meta ~= nil and meta.Deck ~= nil and table.find(meta.Deck, id) ~= nil
end

-- The account's total crit damage, shown beside the inventory's sort box: the starter 100% (a crit hits for 2x) plus the
-- crit every die level-up has earned (the server sums the same curve). Nil until the catalogue's curve has loaded.
local BASE_CRIT = 100
local BASE_CRIT_CHANCE = 3 -- the account-wide chance for every die; the Catalog's CritChance replaces it
function Dice.Count(meta, catalog): string?
	local DL = catalog and catalog.DieLevel
	if type(DL) ~= "table" or type(DL.Crit) ~= "table" or meta == nil then
		return nil
	end
	local offsets = if type(DL.Offset) == "table" then DL.Offset else {}
	local total = BASE_CRIT
	for _, die in meta.Dice or {} do
		local info = Display.Dice[die.Id]
		local off = if info and type(offsets[info.Rarity]) == "number" then offsets[info.Rarity] else 0
		for l = 1, if info and type(die.Level) == "number" then math.min(die.Level, 500) - 1 else 0 do
			local v = DL.Crit[l + off]
			total += if type(v) == "number" then v else 0
		end
		if meta.MasteryOn == true and info and type(die.Mas) == "number" then -- the same perk the server adds (Rules/Mastery.CritBonus)
			total += DieMastery.Perk(info.Rarity, die.Mas).Crit
		end
	end
	-- two rows of "label<TAB>number" (the toolbar left-aligns the labels, right-aligns the numbers): the total in deep
	-- tangerine, the account-wide crit chance (the same for every die) under it
	return ('Crit Damage\t<font color="#FF7A00">%g%%</font>\nCrit Chance\t<font color="#FFC21A">%g%%</font>'):format(
		total,
		if type(catalog.CritChance) == "number" then catalog.CritChance else BASE_CRIT_CHANCE
	)
end
Dice.CountGain = true -- the toolbar keeps room beside the total for the green "+N%" an UPGRADE hover previews

function Dice.GetItems(meta, catalog)
	local stats = {} -- Catalog entries (Damage, Rate) by die id
	for _, s in catalog and catalog.Dice or {} do
		stats[s.Id] = s
	end
	-- Level cap and per-level copy costs come from the Catalog (untrusted: numbers only). nil = not loaded.
	local DL = catalog and catalog.DieLevel
	local function whole(n) -- finite whole number >= 1 (NaN/inf/fractions/negatives fail)
		return type(n) == "number" and n >= 1 and n < math.huge and n % 1 == 0
	end
	-- one cost per level-up: also bounds the loop below (a huge finite Max is refused before it runs)
	local ok = type(DL) == "table" and type(DL.Copies) == "table" and whole(DL.Max) and #DL.Copies == DL.Max - 1
	for i = 1, ok and DL.Max - 1 or 0 do
		ok = ok and whole(DL.Copies[i])
	end
	local cap = if ok then DL.Max else nil
	local costs = if ok then DL.Copies else {}
	-- Gold and crit curves are indexed by class = level + the rarity's offset (Random Dice: rarer dice start further up)
	local goldCurve = if ok and type(DL.Gold) == "table" then DL.Gold else {}
	local critCurve = if ok and type(DL.Crit) == "table" then DL.Crit else {}
	local offsets = if ok and type(DL.Offset) == "table" then DL.Offset else {}
	local balance = if meta and type(meta.Gold) == "number" then meta.Gold else 0
	local function curve(list, rarity: string, level: number): number?
		local off = if type(offsets[rarity]) == "number" then offsets[rarity] else 0
		local v = list[level + off]
		return if type(v) == "number" then v else nil
	end
	local items = {}
	local held = {} -- owned material counts for the Evolve cost
	for _, it in meta and meta.Items or {} do
		held[it.Id] = it.Quantity
	end
	for _, die in meta and meta.Dice or {} do
		local info = Display.Dice[die.Id]
		if info then
			local equipped = inDeck(meta, die.Id)
			local s = stats[die.Id]
			-- per-rarity cap and copy costs (every die tops out at class 15); older catalogues carry one shared list
			local rarityCap = if ok and DL.MaxBy and whole(DL.MaxBy[info.Rarity]) then DL.MaxBy[info.Rarity] else cap
			local rarityCosts = if ok
					and DL.CopiesBy
					and type(DL.CopiesBy[info.Rarity]) == "table"
				then DL.CopiesBy[info.Rarity]
				else costs
			local cost = rarityCosts[die.Level]
			-- hit damage grows evenly to +DamageBonus at the cap
			local function growthAt(level: number): number
				return if rarityCap
						and rarityCap > 1
						and type(DL.DamageBonus) == "number"
					then 1 + DL.DamageBonus * (math.min(level, rarityCap) - 1) / (rarityCap - 1)
					else 1
			end
			local growth = growthAt(die.Level)
			local spare = if type(die.Copies) == "number" then die.Copies else 0
			local goldCost = curve(goldCurve, info.Rarity, die.Level)
			table.insert(items, {
				-- the Detail's UPGRADE rule (copies and gold enough, below the cap): the Guidebook outlines only these
				Upgradable = type(cost) == "number"
					and goldCost ~= nil
					and rarityCap ~= nil
					and die.Level < rarityCap
					and spare >= cost
					and balance >= goldCost,
				Id = die.Id,
				Name = info.Name,
				Rarity = info.Rarity,
				Evo = die.Evo,
				-- the EVOLVE button and panel (Bag/EvolveLogic); the die must be at its top level
				Evolve = EvolveLogic.state({
					Id = die.Id,
					Rarity = info.Rarity,
					Level = die.Level,
					LevelMax = rarityCap,
					Evo = die.Evo,
					Items = held,
					Evolution = catalog and catalog.Evolution,
				}),
				Damage = if s and type(s.Damage) == "number" then math.floor(s.Damage * growth + 1e-9) else nil,
				AttackSpeed = s and s.AttackSpeed,
				Rate = s and s.Rate,
				Shots = s and s.Shots,
				ExtraStats = s and s.Stats,
				ClassStats = s and s.ClassStats,
				DamageNext = if s
						and type(s.Damage) == "number"
						and rarityCap
						and die.Level < rarityCap
					then math.floor(s.Damage * growthAt(die.Level + 1) + 1e-9)
					else nil,
				Targeting = s and s.Targeting,
				Ability = s and s.Description,
				Level = die.Level,
				Mas = if type(die.Mas) == "number" then die.Mas else 0, -- mastery level (Rules/Mastery)
				MasteryOn = meta ~= nil and meta.MasteryOn == true,
				Trait = die.Trait,
				Equipped = equipped,
				Icon = art(die.Id),
				Tint = if art(die.Id) == nil then info.Color else nil, -- elemental art keeps its own colours
				TopTag = if equipped then "EQUIPPED" else nil,
				TopTagStyle = "Equipped",
				Count = "x" .. BagLogic.formatCount(spare), -- spare copies (the first copy unlocks the die)
				Copies = spare,
				LevelMax = rarityCap,
				LevelCost = if type(cost) == "number" then cost else nil,
				LevelGold = curve(goldCurve, info.Rarity, die.Level),
				CritGain = curve(critCurve, info.Rarity, die.Level),
				Gold = balance,
			})
		end
	end
	return items -- unowned and unreleased dice are not listed at all
end

-- Combat stats: Damage and Attack Speed (seconds per attack at 1 pip) always, then any number of ability stats the Catalog
-- lists for the die (Config/Dice `stats`: { { Label, Value, Suffix?, Icon?, Color? } }, in order: crit chance, poison damage,
-- chain damage, phase duration, MP bonus ...). A dash when the Catalog lacks a number. The panel scrolls past ~4 rows.
local UPGRADE_YELLOW = Color3.fromRGB(255, 190, 20) -- the UPGRADE button's amber (Shared.PillYellow)
local DASH = "\u{2013}"
local DEFAULT_DESC = "placeholder desc" -- shown for dice with no ability text yet
local DEFAULT_TARGETING = "Front" -- every die targets the front enemy until its Config entry says otherwise
local function num(v, suffix: string?): string
	return if type(v) == "number" then NumberFormat.Compact(v) .. (suffix or "") else DASH
end
-- The green "+N" an UPGRADE adds to a stat: nil when the next level changes nothing. Only % and s units are shown.
local function gainText(now, nxt, suffix: string?): string?
	if type(now) ~= "number" or type(nxt) ~= "number" or math.abs(nxt - now) < 1e-9 then
		return nil
	end
	local unit = if suffix == "%" or suffix == "s" or suffix == "%/s" then suffix else ""
	return (if nxt > now then "+" else "-") .. NumberFormat.Compact(math.abs(nxt - now)) .. unit
end

-- `preview`: the next level exists and can be previewed (loaded, owned, below the cap).
local function stats(item, preview: boolean?)
	local cs = if type(item.ClassStats) == "table" then item.ClassStats else nil
	local level = item.Level
	local function classValue(row: number, at: number): number?
		local values = cs and cs.Values and cs.Values[at]
		return if values then values[row] else nil
	end
	local shotsNow = (cs and cs.Shots and cs.Shots[level]) or item.Shots or 1
	local shotsNext = (cs and cs.Shots and cs.Shots[level + 1]) or shotsNow
	local dpsNow = if type(item.Damage) == "number" and type(item.Rate) == "number"
		then item.Damage * shotsNow * item.Rate
		else nil
	local dpsNext = if type(item.DamageNext) == "number" and type(item.Rate) == "number"
		then item.DamageNext * shotsNext * item.Rate
		else nil
	local list = {
		{
			Icon = "IconSword",
			Label = "Damage",
			Value = num(item.Damage),
			Gain = if preview then gainText(item.Damage, item.DamageNext) else nil,
		},
		{ Icon = "IconHourglass", Label = "SPA", Value = num(item.AttackSpeed, "s") },
		{
			Icon = "IconDice",
			Label = "Target",
			Value = if type(item.Targeting) == "string" then item.Targeting else DEFAULT_TARGETING,
		},
		{
			Icon = "IconSword",
			Label = "DPS",
			Value = if dpsNow then NumberFormat.Compact(dpsNow) else DASH,
			Gain = if preview then gainText(dpsNow, dpsNext) else nil,
		},
	}
	-- the die's own ability numbers by level (Catalog ClassStats), in the same order as Config/DiceClasses.Stats
	for row, label in if cs and type(cs.Labels) == "table" then cs.Labels else {} do
		local now = classValue(row, level)
		if now ~= nil then
			local suffix = if type(cs.Suffixes) == "table" then cs.Suffixes[row] else nil
			table.insert(list, {
				Icon = "IconDice",
				Label = label,
				Value = num(now, suffix),
				Gain = if preview then gainText(now, classValue(row, level + 1), suffix) else nil,
			})
		end
	end
	if item.MasteryOn and item.Rarity then -- the mastery level and what it gives (Shared/DieMastery), once the switch is on
		local masMax = DieMastery.Max(item.Rarity)
		if masMax > 0 and item.Level >= (item.LevelMax or math.huge) then
			local perk = DieMastery.Perk(item.Rarity, item.Mas or 0)
			table.insert(list, { Icon = "IconDice", Label = "Mastery", Value = ("%d/%d"):format(item.Mas or 0, masMax) })
			table.insert(list, {
				Icon = "IconSword",
				Label = "Mastery perk",
				Value = ("+%g%% dmg +%g%% crit"):format(perk.Dmg * 100, perk.Crit),
			})
		end
	end
	for _, st in if type(item.ExtraStats) == "table" then item.ExtraStats else {} do
		if type(st) == "table" and type(st.Label) == "string" and st.Value ~= nil then
			table.insert(list, {
				Icon = if type(st.Icon) == "string" then st.Icon else "IconDice",
				Label = st.Label,
				Value = if type(st.Value) == "number" then num(st.Value, st.Suffix) else tostring(st.Value),
				Color = if typeof(st.Color) == "Color3" then st.Color else nil,
			})
		end
	end
	return list
end

function Dice.Detail(item)
	local locked = item.Locked == true
	local equipped = item.Equipped == true
	local hint = if locked then item.Footer else nil
	local max, cost, goldCost = item.LevelMax, item.LevelCost, item.LevelGold
	local loaded = max ~= nil and ((cost ~= nil and goldCost ~= nil) or item.Level >= max)
	local atMax = loaded and item.Level >= max
	local haveGold = (item.Gold or 0) >= (goldCost or 0)
	local upOk = not locked and loaded and not atMax and item.Copies >= cost and haveGold
	local upHint = if locked
		then item.Footer
		elseif not loaded then "Still loading"
		elseif atMax then "Max level"
		elseif upOk then "Upgrade"
		elseif item.Copies < cost then ("Need %d copies"):format(cost)
		else ("Need %s gold"):format(BagLogic.formatCount(goldCost))
	-- At the top level, with masteries on, the UPGRADE slot becomes MASTER: spare copies buy the next mastery level.
	local masMax = if item.Rarity then DieMastery.Max(item.Rarity) else 0
	local masMode = atMax and not locked and item.MasteryOn == true and masMax > 0
	local masCost = if masMode then DieMastery.Cost(item.Rarity, (item.Mas or 0) + 1) else nil
	local masOk = masCost ~= nil and item.Copies >= masCost
	local copies = if loaded and not locked
		then (
			if masMode and masCost then ("Copies %d / %d"):format(item.Copies, masCost)
			elseif atMax then ("Copies %d"):format(item.Copies)
			else ("Copies %d / %d"):format(item.Copies, cost)
		)
		else nil
	local showEvolve = item.Evolve ~= nil and item.Evolve.Show and not locked
	local model = {
		Name = item.Name,
		Rarity = item.Rarity,
		StatusTag = if equipped then "EQUIPPED" else nil,
		Icon = item.Icon,
		Tint = item.Tint,
		BtnW = if showEvolve then { 100, 100, 100 } else { 125, 125 },
		TopY = 14,
		ArtY = 20,
		ArtH = 94,
		NameY = 108,
		Ys = { Sub = 150, Desc = 180, Extra = 240 }, -- the panel is shorter now (it sits under the action row)
		Subline = if copies
			then {
				Kind = "Level",
				Value = item.Level,
				Max = max,
				Copies = copies,
				FillColor = UPGRADE_YELLOW, -- the same amber as the UPGRADE button
				Progress = if masCost then math.min(1, item.Copies / masCost) elseif atMax then 1 else math.min(1, item.Copies / cost), -- the bar: spare copies toward the next level (or mastery)
			}
			else nil,
		Tiers = if locked or type(item.Id) ~= "string" then nil else PipAbilities.rows(item.Id), -- replaces the paragraph; nil keeps it
		Description = if type(item.Ability) == "string" and item.Ability ~= ""
			then item.Ability
			elseif locked then item.Note
			else DEFAULT_DESC,
		Stats = stats(item, loaded and not locked and not atMax),
		-- the crit damage the next level adds: the toolbar's Crit Damage total shows it in green while UPGRADE is hovered or held
		Preview = if loaded
				and not locked
				and not atMax
				and type(item.CritGain) == "number"
				and item.CritGain > 0
			then "+" .. string.format("%g", item.CritGain) .. "%"
			else nil,
		ActionDrop = -3, -- the buttons sit a little lower than on the other tabs
		-- the gold price of the next level, shown on a tag above UPGRADE
		UpgradeCost = if loaded and not locked and not atMax then { Amount = goldCost, Afford = haveGold } else nil,
		Buttons = {
			if masMode
				then {
					Id = "Mastery",
					Label = "MASTER",
					Style = "Yellow",
					Enabled = masOk,
					Hint = if masCost == nil then "Max mastery" elseif masOk then "Master" else ("Need %d copies"):format(masCost),
				}
				else {
					Id = "Upgrade",
					Label = "UPGRADE",
					Style = "Yellow",
					Enabled = upOk,
					Hint = upHint,
				},
			{
				Id = if equipped then "Unequip" else "Equip",
				Label = if equipped then "UNEQUIP" else "EQUIP",
				Style = if equipped then "Red" else "Green",
				Enabled = not locked,
				Hint = hint,
			},
		},
	}
	if showEvolve then -- the gold-star EVOLVE button between UPGRADE and EQUIP opens the Evolve panel
		table.insert(model.Buttons, 2, { Id = "Evolve", Label = "\u{2605} EVOLVE", Style = "Yellow", Enabled = true })
	end
	return model
end

-- The action row above the detail panel: UNEQUIP ALL (red), enabled while the loadout holds a die.
function Dice.TopBar(meta)
	local deck = meta and meta.Deck or {}
	return {
		UnequipAll = {
			Label = "UNEQUIP ALL",
			Enabled = #deck > 0,
			Hint = if meta then "No dice equipped" else "Still loading",
		},
	}
end

return Dice
