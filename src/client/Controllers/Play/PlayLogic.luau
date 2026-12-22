--!strict
-- Play tab logic: pure, no Instances. The view draws what these return.
-- Milestone states and the repeat payout come from the server's Catalog and Meta; the client only shows them (the server
-- re-checks every claim).

local PlayLogic = {}

-- The one real, playable world is the server's trial.
PlayLogic.WORLD = { Id = "RiftDungeon", Name = "RIFT DUNGEON", Art = "WorldDice" } -- TODO art: Rift Dungeon card (Dice Kingdom's as a placeholder)

PlayLogic.STAGE_COUNT = 6 -- stages per world (mirrors Config/Stages.Count)
PlayLogic.UNLOCK_WAVE = 50 -- the best wave in a world that opens the next one

-- The other worlds (docs/WORLD_REPLACEMENT.md; Worlds.Info is the full config). Art = placeholder card sprites (TODO art).
-- Each opens once every stage of the world before it is cleared; World 4 is the event world (Event = true): the server's
-- FeatureAccess.World4 alone opens it.
PlayLogic.LOCKED_WORLDS = table.freeze({
	table.freeze({ Id = "MoonlitMountain", Name = "INFINITE ROOMS", Art = "WorldFrost", World = 2 }),
	table.freeze({ Id = "SpiralTown", Name = "SPIRAL TOWN", Art = "WorldMagma", World = 3 }),
	table.freeze({ Id = "CursedCity", Name = "CURSED CITY", Art = "WorldShadow", World = 4, Event = true }),
})

-- 1v1 rank ladder (names; Art = the RankSprites prefix: "<Art><tier>"; the server owns DR ranges). Colours live in RatingLogic.
PlayLogic.RANKS = table.freeze({
	table.freeze({ Id = "Bronze", Name = "BRONZE", Art = "Bronze", Locked = false }),
	table.freeze({ Id = "Silver", Name = "SILVER", Art = "Silver", Locked = false }),
	table.freeze({ Id = "Gold", Name = "GOLD", Art = "Gold", Locked = false }),
})

-- Repeat-reward tiles. Only materials drop from a run (Verdant Fragments); the rest are placeholders marked Soon.
PlayLogic.TILES = table.freeze({
	table.freeze({ Label = "ITEMS", Icon = "IconCrystals" }),
	table.freeze({ Label = "COSMETICS", Icon = "Crown", Soon = true }),
	table.freeze({ Label = "RARE DICE", Icon = "IconGalaxyDie", Soon = true }),
})

-- Card denominator only (every world card reads "/ 100"); not the server's playable wave count.
PlayLogic.DISPLAY_WAVES = 100

-- Reward kinds (Rewards.Lines): counters read as a word, the rest by their Catalog name.
local COUNTER = { Gold = "GOLD", Gems = "GEMS", Xp = "XP" }
local CATALOG_LIST = { Material = "Items", Item = "Items", Die = "Dice", Cosmetic = "Cosmetics" }
-- Reward line kind -> chip kind (the View draws the icon): the HUD coin / gem, a die, an item or shard, a random die of a rarity.
local CHIP = {
	Gold = "Coin",
	Gems = "Gem",
	Xp = "Xp",
	Die = "Die",
	Item = "Item",
	Material = "Item",
	RandomDie = "RandomDie",
	TraitCrystals = "TraitCrystal",
}

-- 950 -> "950", 1000 -> "1k", 1250 -> "1.25k", 2000000 -> "2m": up to two decimals, trailing zeros dropped, never rounded up
-- to the next unit (999999 -> "999.99k").
function PlayLogic.short(n: number): string
	local units = { { 1e9, "b" }, { 1e6, "m" }, { 1e3, "k" } }
	for _, u in units do
		if n >= u[1] then
			local v = math.floor(n / (u[1] / 100)) / 100 -- dividing by the hundredth unit keeps 1150 exact
			return (string.gsub(string.format("%.2f", v), "%.?0+$", "")) .. u[2]
		end
	end
	return tostring(n)
end

-- BEST pill text. `shown` lets the view pass a rich-text-wrapped number in place of `best`.
function PlayLogic.bestWaveText(best: string, form: "full" | "short" | "min", shown: string?): string
	local n = shown or best
	if form == "full" then
		return `BEST WAVE {n}`
	elseif form == "short" then
		return `BEST {n}`
	end
	return n
end

function PlayLogic.bestText(best: number?): string
	if type(best) ~= "number" or best ~= best or best < 1 then
		return "--"
	end
	return tostring(math.floor(best))
end

function PlayLogic.startState(snap: any, busy: boolean): "Ready" | "Busy" | "Disabled"
	if busy then
		return "Busy"
	end
	if snap and (snap.Phase == "Lobby" or snap.Phase == "Ended") then
		return "Ready"
	end
	return "Disabled"
end

local function stagesCleared(snap: any, world: number): number
	local n, flags = 0, if snap and type(snap.StagesCleared) == "table" then snap.StagesCleared else {}
	for s = 1, PlayLogic.STAGE_COUNT do
		n += if flags[`W{world}S{s}`] == true then 1 else 0
	end
	return n
end

function PlayLogic.worlds(snap: any)
	local W = PlayLogic.WORLD
	local out = {
		{
			Id = W.Id,
			Name = W.Name,
			Art = W.Art,
			Best = PlayLogic.bestText(snap and snap.BestWave),
			Locked = false,
			Progress = tonumber(snap and snap.BestWave) or 0, -- toward UNLOCK_WAVE, shown on the card
			Stages = stagesCleared(snap, 1),
		},
	}
	-- World N meets its requirement once every stage of world N-1 is cleared (the event world has none); the server's
	-- FeatureAccess.World<N> is the real gate. A locked card can still be previewed.
	local prevName = W.Name
	for _, w in PlayLogic.LOCKED_WORLDS do
		local met = w.Event == true
			or (snap ~= nil and snap.FeatureAccess ~= nil and snap.FeatureAccess[`World{w.World}`] == true)
			or (
				snap ~= nil
				and type(snap.StagesCleared) == "table"
				and snap.StagesCleared[`W{w.World - 1}S{PlayLogic.STAGE_COUNT}`] == true
			)
		table.insert(out, {
			Id = w.Id,
			Name = w.Name,
			Art = w.Art,
			Best = if w.World == 2 then PlayLogic.bestText(snap and snap.BestWave2) else "--", -- only worlds 1 and 2 track a best wave
			Progress = if w.World == 2 then tonumber(snap and snap.BestWave2) or 0 else nil,
			Locked = not (met and snap and snap.FeatureAccess and snap.FeatureAccess[`World{w.World}`] == true),
			Met = met,
			Soon = snap == nil or not snap.FeatureAccess or snap.FeatureAccess[`World{w.World}`] ~= true, -- shown as COMING SOON
			World = w.World,
			Event = w.Event,
			Stages = stagesCleared(snap, w.World),
			After = prevName,
		})
		prevName = w.Name
	end
	return out
end

-- "+50 GEMS", "+1 XP TOME", "+2 XP TOMES", "+1 FROST DIE". form "Icon" drops " DIE" (the row's die icon says it, and the
-- desktop text column is narrow); form "Short" keeps only the name's last word ("+5 FRAGMENTS" for Verdant Fragments).
function PlayLogic.rewardText(line: any, catalog: any, form: ("Icon" | "Short")?): string
	local label = COUNTER[line.Kind]
	if label and line.Amount == 1 then
		label = (string.gsub(label, "S$", "")) -- +1 GEM
	elseif not label then
		local name = line.Id
		local list = catalog and catalog[CATALOG_LIST[line.Kind]]
		for _, e in (if type(list) == "table" then list else {}) :: { any } do
			if e.Id == line.Id then
				name = e.Name
			end
		end
		label = string.upper(tostring(name))
		if form == "Short" then
			label = string.match(label, "(%S+)$") or label
			if line.Amount == 1 then
				label = string.gsub(label, "([^S])S$", "%1") -- FRAGMENTS -> FRAGMENT, GLASS stays
			end
		elseif line.Kind == "Die" then
			label ..= if form == "Icon" then "" else " DIE"
		elseif line.Amount ~= 1 and not string.match(label, "S$") then
			label ..= "S"
		end
	end
	return `{tostring(line.Amount)} {label}`
end

-- One row per Catalog milestone, in its order. State (the server decides via Meta): "Claimed", "Claimable", "Locked"
-- (a wave the Trial has, not reached yet) or "Soon" (a wave the game does not have yet). Busy = a claim is in flight.
-- Chips = one per reward: { Kind = "Coin"|"Gem"|"Xp"|"Die"|"Item"|"RandomDie"|"Other", Id?, Text = "+500" }, drawn as an icon
-- with its amount, no words. Malformed Catalog rows and rewards are skipped.
function PlayLogic.milestones(catalog: any, meta: any, pending: { [string]: boolean }?, frost: boolean?)
	local status = {}
	for _, list in { meta and meta.Milestones, meta and meta.MilestonesFrost } do
		for _, m in (if type(list) == "table" then list else {}) :: { any } do
			if type(m) == "table" and m.Id ~= nil then
				status[m.Id] = m
			end
		end
	end
	if frost then
		catalog = { Milestones = catalog and catalog.MilestonesFrost }
	end
	local out = {}
	for _, m in (if catalog and type(catalog.Milestones) == "table" then catalog.Milestones else {}) :: { any } do
		if type(m) ~= "table" or m.Id == nil or type(m.Wave) ~= "number" then
			continue
		end
		local s = status[m.Id]
		local state = if s and s.Claimed == true
			then "Claimed"
			elseif s and s.Claimable == true then "Claimable"
			elseif m.Reachable then "Locked"
			else "Soon"
		local chips = {}
		for _, r in (if type(m.Rewards) == "table" then m.Rewards else {}) :: { any } do
			if type(r) ~= "table" then
				continue
			end
			table.insert(chips, { Kind = CHIP[r.Kind] or "Other", Id = r.Id, Text = PlayLogic.short(r.Amount) })
		end
		table.insert(out, {
			Id = m.Id,
			Wave = m.Wave,
			Chips = chips,
			State = state,
			Busy = pending ~= nil and pending[m.Id] == true,
		})
	end
	return out
end

-- Stage rows for the Play menu's list: one per stage, then an INFINITE row. Chips = the first-clear rewards until the stage is cleared,
-- then the repeat rewards. State reuses the milestone row look: "Claimable" = a SELECT button, "Claimed" = the selected one, "Locked" = padlock.
-- The stage a world starts on: the first uncleared one, or 0 (Infinite) once all are cleared.
function PlayLogic.defaultStage(snap: any, world: number): number
	local cleared = if snap and type(snap.StagesCleared) == "table" then snap.StagesCleared else {}
	for s = 1, PlayLogic.STAGE_COUNT do
		if cleared[`W{world}S{s}`] ~= true then
			return s
		end
	end
	return 0
end

function PlayLogic.stageRows(catalog: any, snap: any, world: number, selected: number?): { any }
	local stages = catalog and catalog.Stages and catalog.Stages.Worlds and catalog.Stages.Worlds[world]
	if type(stages) ~= "table" then
		return {}
	end
	local cleared = if snap and type(snap.StagesCleared) == "table" then snap.StagesCleared else {}
	selected = selected or PlayLogic.defaultStage(snap, world)
	local allDone = cleared[`W{world}S{PlayLogic.STAGE_COUNT}`] == true
	local rows = {}
	for _, s in stages do
		local done = cleared[`W{world}S{s.Stage}`] == true
		local open = s.Stage == 1 or cleared[`W{world}S{s.Stage - 1}`] == true
		local chips = {}
		for _, r in (if done then s.Repeat else s.FirstClear) :: { any } do
			table.insert(chips, { Kind = CHIP[r.Kind] or "Other", Id = r.Id, Text = PlayLogic.short(r.Amount) })
		end
		local picked = selected == s.Stage
		table.insert(rows, {
			Id = `STAGE{s.Stage}`,
			Name = `STAGE {s.Stage}`,
			Wave = s.Stage,
			Stage = s.Stage,
			Done = done,
			Chips = chips,
			Open = open, -- a locked stage can still be picked to read its rewards; only an open one can be started
			State = if picked then "Claimed" elseif not open then "Locked" else "Claimable",
			ButtonLabel = if open then (if picked then "SELECTED" else "SELECT") else nil,
		})
	end
	table.insert(rows, {
		Id = "INFINITE",
		Name = "INFINITE",
		Wave = 0,
		Chips = {},
		Done = false,
		Open = allDone,
		State = if selected == 0 then "Claimed" elseif not allDone then "Locked" else "Claimable",
		ButtonLabel = if not allDone then nil elseif selected == 0 then "SELECTED" else "SELECT",
	})
	return rows
end

-- 1v1 trophy road: one row per Catalog.RankRewards step, preceded by the start of Bronze I. Rank and tier follow the DR rule
-- (1000 DR a tier, three tiers a rank, Gold keeps counting at tier III). State: "Start", "Claimed", "Claimable", "Locked".
-- Current = the last step the player's DR has reached. Art = the RankSprites key, RankUp = the step opens a new rank.
local RANK_NAMES = { "Bronze", "Silver", "Gold" }
local ROMAN = { "I", "II", "III" }
function PlayLogic.rankAt(dr: number)
	local step = math.max(0, math.floor(dr / 1000))
	local rank = math.min(3, step // 3 + 1)
	local tier = math.min(3, step - (rank - 1) * 3 + 1)
	return RANK_NAMES[rank], tier
end

function PlayLogic.rankRoad(catalog: any, meta: any, dr: number, pending: { [string]: boolean }?)
	local status = {}
	for _, m in (if meta and type(meta.RankRewards) == "table" then meta.RankRewards else {}) :: { any } do
		if type(m) == "table" and m.Id ~= nil then
			status[m.Id] = m
		end
	end
	local function row(id: string, at: number, state: string, chips)
		local rank, tier = PlayLogic.rankAt(at)
		local prev = if at > 0 then PlayLogic.rankAt(at - 1) else nil
		return {
			Id = id,
			DR = at,
			Rank = rank,
			Name = `{string.upper(rank)} {ROMAN[tier]}`,
			Art = rank .. tier,
			RankUp = prev ~= nil and prev ~= rank,
			Milestone = at % 1000 == 0, -- a tier starts here: the road draws its shield and name
			State = state,
			Chips = chips,
			Busy = pending ~= nil and pending[id] == true,
			Current = false,
		}
	end
	local out = { row("Start", 0, "Start", {}) }
	for _, r in (if catalog and type(catalog.RankRewards) == "table" then catalog.RankRewards else {}) :: { any } do
		if type(r) ~= "table" or r.Id == nil or type(r.DR) ~= "number" then
			continue
		end
		local s = status[r.Id]
		local state = if s and s.Claimed == true
			then "Claimed"
			elseif s and s.Claimable == true then "Claimable"
			else "Locked"
		local chips = {}
		for _, c in (if type(r.Rewards) == "table" then r.Rewards else {}) :: { any } do
			if type(c) == "table" then
				table.insert(chips, { Kind = CHIP[c.Kind] or "Other", Id = c.Id, Text = PlayLogic.short(c.Amount) })
			end
		end
		table.insert(out, row(r.Id, r.DR, state, chips))
	end
	for _, r in out do
		if r.DR <= dr then
			for _, o in out do
				o.Current = false
			end
			r.Current = true
		end
	end
	return out
end

-- The player's line under the DR leaderboard. Ranks are exact up to PlayLogic.RANKED_TO (the server reads that many entries).
PlayLogic.RANKED_TO = 300
function PlayLogic.standing(rank: number?, played: boolean): string
	if type(rank) == "number" then
		return `YOU - TOP #{math.floor(rank)}`
	end
	return if played then `YOU - OUTSIDE TOP {PlayLogic.RANKED_TO}` else "YOU - UNRANKED"
end

-- The milestone id a CLAIM press should send, or nil (not claimable, or a claim for it is already in flight).
function PlayLogic.claimTarget(row: any, pending: { [string]: boolean }): string?
	if row and row.State == "Claimable" and not pending[row.Id] then
		return row.Id
	end
	return nil
end

-- The real per-run payout (Catalog.Repeat) as payout-box lines of tokens; a token ending in ":" is a heading.
--   { {"PER WAVE:"}, {"+5 GOLD", "+1 GEM", "+10 XP"}, {"+1 FRAGMENT"}, {"BOSS WAVE:", "+3 GEMS"} }
function PlayLogic.repeatLines(catalog: any): { { string } }
	local rep = catalog and catalog.Repeat
	if type(rep) ~= "table" then
		return {}
	end
	local lines: { { string } } = { { "PER WAVE:" } }
	local function add(rewards: any, head: string?)
		local counters: { string } = if head then { head } else {}
		local named: { { string } } = {}
		for _, r in (if type(rewards) == "table" then rewards else {}) :: { any } do
			if type(r) ~= "table" then
				continue
			end
			local text = PlayLogic.rewardText(r, catalog, "Short")
			if COUNTER[r.Kind] then
				table.insert(counters, text)
			else
				table.insert(named, { text })
			end
		end
		if #counters > (if head then 1 else 0) then -- a heading alone is no line
			table.insert(lines, counters)
		end
		table.move(named, 1, #named, #lines + 1, lines)
	end
	add(rep.PerWave)
	add(rep.BossWave, "BOSS WAVE:")
	return lines
end

-- Repeat-reward tiles: one per reward kind the server pays every wave (Catalog.Repeat.PerWave, its order), plus the boss-wave
-- payout as one line (nil if none). Tile = { Label, Icon (view key), Text = "+5" }; real kinds only.
local TILE = {
	Gold = { "GOLD", "Coin" },
	Gems = { "GEMS", "Gem" },
	Xp = { "XP", "BadgeXp" },
	Item = { "ITEMS", "IconCrystals" },
}
-- 4 -> "4", 0.03 -> "0.03", 0.0014 -> "0.0014": at most 4 decimals, trailing zeros dropped.
local function pct(n: number): string
	return (string.gsub(string.gsub(string.format("%.4f", n), "0+$", ""), "%.$", ""))
end

-- "Wave 20+ · 0.15% +0.005%/wave · max 3%": the start chance, its growth per wave and the cap.
local function chanceText(d: any): string
	return `Wave {d.From}+: {pct(d.StartPct)}% +{pct(d.PerWavePct)}%/wave ({pct(d.MaxPct)}% CAP)`
end

-- A boss die's row: starts at the wave 1 chance and rises each wave.
local function bossChanceText(d: any, boss: string?): string
	return `{boss or "Boss"}: {pct(d.StartPct)}% at wave {d.From}, +{pct(d.PerWavePct)}%/wave ({pct(d.MaxPct)}% CAP)`
end

-- Chance-drop tiles from Catalog.Repeat.Drops: shards (one roll each per cleared wave) and boss dice (one roll per boss spawn, per seat
-- boss wave), whose icon and chance cycle through the possible drops (Cycle = { { Kind, Id, Text } }; the view rotates it).
-- Tip = { Title, Rows = { { Kind?, Id?, Icon?, Text } } } is the hover / tap popup: an icon per row, little text.
local function addDrops(tiles: { any }, rep: any)
	local tablets, cycle, rows = rep.Drops.Tablets, {}, {}
	for _, d in (if type(tablets) == "table" then tablets else {}) :: { any } do
		local rarity = string.match(tostring(d.Item), "^Tablet(%a+)$") -- the tile takes its rarity colours, as in the Bag
		table.insert(cycle, { Kind = "Item", Id = d.Item, Rarity = rarity, Text = `{pct(d.StartPct)}%` })
		table.insert(rows, { Kind = "Item", Id = d.Item, Text = chanceText(d) })
	end
	if #cycle > 0 then
		table.insert(tiles, {
			Label = "SHARDS",
			Icon = "IconCrystals",
			Text = cycle[1].Text,
			Cycle = cycle,
			Tip = { Title = "SHARDS", Rows = rows },
		})
	end
	local boss = rep.Drops.BossDice
	if type(boss) == "table" and type(boss.Dice) == "table" and #boss.Dice > 0 then
		local bc, brows = {}, {}
		for _, id in boss.Dice do
			table.insert(bc, {
				Kind = "Die",
				Id = id,
				Rarity = (boss.Rarities or {})[id] or "Mythic",
				Text = `{pct(boss.StartPct)}%`,
			})
			table.insert(brows, { Kind = "Die", Id = id, Text = bossChanceText(boss, (boss.Bosses or {})[id]) })
		end
		-- Co-op: every player's own boss rolls on its own.
		table.insert(brows, {
			Icon = "IconGalaxyDie",
			Text = "Co-op: each player's boss rolls alone; only the special boss's owner gets the die, once it is killed",
		})
		table.insert(tiles, {
			Label = "BOSS DICE",
			Icon = "IconGalaxyDie",
			Text = bc[1].Text,
			Cycle = bc,
			Tip = { Title = "DICE", Rows = brows },
		})
	end
end

-- The repeat rewards as World 2 pays them (display copy of the server's rules): amounts and drop chances x RewardMul, no boss dice.
local function world2Rep(rep: any, w2: any): any
	local mul = w2.RewardMul
	local function scaled(lines: any): any
		local out = {}
		for i, r in (if type(lines) == "table" then lines else {}) :: { any } do
			out[i] = if type(r) == "table" and type(r.Amount) == "number"
				then (function()
					local c = table.clone(r)
					c.Amount = math.floor(r.Amount * mul)
					return c
				end)()
				else r
		end
		return out
	end
	local out = table.clone(rep)
	out.PerWave, out.BossWave = scaled(rep.PerWave), scaled(rep.BossWave)
	if type(rep.Schedule) == "table" then
		local sched = table.clone(rep.Schedule)
		sched.Bands = {}
		for i, b in (if type(rep.Schedule.Bands) == "table" then rep.Schedule.Bands else {}) :: { any } do
			local c = table.clone(b)
			c.Wave, c.Brute, c.Boss = b.Wave * mul, b.Brute * mul, b.Boss * mul
			sched.Bands[i] = c
		end
		out.Schedule = sched
	end
	if type(rep.Drops) == "table" then
		local drops = { Tablets = {} }
		for i, d in (if type(rep.Drops.Tablets) == "table" then rep.Drops.Tablets else {}) :: { any } do
			local c = table.clone(d)
			c.StartPct, c.PerWavePct, c.MaxPct = d.StartPct * mul, d.PerWavePct * mul, d.MaxPct * mul
			drops.Tablets[i] = c
		end
		out.Drops = drops -- no BossDice
	end
	return out
end

-- `world` 2-4 (Infinite Rooms, Spiral Town, Cursed City): the same tiles with the hard-world rules (x1.5 rewards, no boss dice) plus the Trait Crystal chance.
function PlayLogic.repeatTiles(
	catalog: any,
	world: number?
): ({ { Label: string, Icon: string, Text: string } }, string?)
	local rep = catalog and catalog.Repeat
	if type(rep) ~= "table" then
		return {}, nil
	end
	local w2 = if world ~= nil
			and world >= 2
			and catalog
			and type(catalog.World2) == "table"
		then catalog.World2
		else nil
	if w2 then
		rep = world2Rep(rep, w2)
	end
	local tiles = {}
	for _, r in (if type(rep.PerWave) == "table" then rep.PerWave else {}) :: { any } do
		local t = type(r) == "table" and TILE[r.Kind]
		if t then
			table.insert(tiles, { Label = t[1], Icon = t[2], Text = tostring(r.Amount), Kind = r.Kind })
		end
	end
	local boss = {}
	for _, r in (if type(rep.BossWave) == "table" then rep.BossWave else {}) :: { any } do
		if type(r) == "table" then
			table.insert(boss, PlayLogic.rewardText(r, catalog, "Short"))
		end
	end
	local ORDER = { Gold = 1, Gems = 2, Xp = 3 }
	table.sort(tiles, function(a, b)
		return (ORDER[a.Kind] or 9) < (ORDER[b.Kind] or 9)
	end)
	local bossPay = {}
	for _, r in (if type(rep.BossWave) == "table" then rep.BossWave else {}) :: { any } do
		if type(r) == "table" then
			bossPay[r.Kind] = r.Amount
		end
	end
	local sched = rep.Schedule
	for _, t in tiles do
		local rows = { { Icon = t.Icon, Text = `{t.Text} every wave` } }
		local mul = if t.Kind == "Gems"
			then 1
			elseif t.Kind == "Gold" and type(sched) == "table" then sched.GoldPerGem
			else nil
		if mul and type(sched) == "table" and type(sched.Bands) == "table" then
			rows = {}
			-- Pay segments for a band, scaled by `scale` (a Challenge Tier multiplier); the view draws each Icon (a wave-kind skull).
			local function payParts(b: any, scale: number): { any }
				local parts = {}
				-- bands past wave 36 have no normal waves, so no regular entry
				if b.Wave > 0 then
					table.insert(parts, { Icon = "WaveRegular", Text = `{math.floor(b.Wave * mul * scale)}` })
				end
				table.insert(parts, { Icon = "WaveElite", Text = `{math.floor(b.Brute * mul * scale)}` })
				table.insert(parts, { Icon = "WaveBoss", Text = `{math.floor(b.Boss * mul * scale)}` })
				return parts
			end
			local from = 1
			local bands = sched.Bands :: { any }
			for _, b in bands do
				local range = if b.MaxWave == nil then `Wave {from}+` else `Waves {from}-{b.MaxWave}`
				table.insert(rows, { Icon = t.Icon, Text = `{range}:`, Pay = payParts(b, 1) })
				from = (b.MaxWave or from) + 1
			end
			-- one more line for every Challenge Tier step up: the band that wave falls in, times the tier's multiplier
			for _, tier in (if type(sched.Tiers) == "table" then sched.Tiers else {}) :: { any } do
				local band = bands[#bands]
				for _, b in bands do
					if b.MaxWave == nil or tier.From <= b.MaxWave then
						band = b
						break
					end
				end
				table.insert(rows, { Icon = t.Icon, Text = `Wave {tier.From}+:`, Pay = payParts(band, tier.Mul) })
			end
		elseif bossPay[t.Kind] then
			table.insert(rows, { Icon = "Crown", Text = `{bossPay[t.Kind]} on boss waves` })
		end
		t.Tip = { Title = t.Label, Rows = rows }
	end
	if type(rep.Drops) == "table" then
		addDrops(tiles, rep)
	end
	if w2 then
		local text = `{pct(w2.CrystalPct)}%`
		table.insert(tiles, {
			Label = "TRAIT",
			Icon = "IconCrystals",
			Text = text,
			Cycle = { { Kind = "TraitCrystal", Text = text } },
			Tip = {
				Title = "TRAIT CRYSTALS",
				Rows = {
					{
						Kind = "TraitCrystal",
						Text = `{text} each wave: {w2.CrystalMin}-{w2.CrystalMax} Trait Crystals`,
					},
				},
			},
		})
	end
	if w2 and type(w2.IcicleDropPct) == "number" then
		local text = `{pct(w2.IcicleDropPct)}%`
		table.insert(tiles, {
			Label = "ICICLE",
			Icon = "IconCrystals",
			Text = text,
			Cycle = { { Kind = "Weapon", Id = "Icicle", Rarity = "Rare", Label = "Icicle", Text = text } },
			Tip = {
				Title = "ICICLE WEAPON",
				Rows = { { Icon = "IconCrystals", Text = `{text} each wave: the Icicle weapon, once` } },
			},
		})
	end
	return tiles, if #boss > 0 then "BOSS WAVE: " .. table.concat(boss, " ") else nil
end

-- "12:05" under an hour, "3:12:05" above; 0 once the time has passed (the next Meta swaps the challenge).
function PlayLogic.countdown(endsAt: number, now: number): string
	local left = math.max(0, math.floor(endsAt - now))
	local h, m, sec = left // 3600, left // 60 % 60, left % 60
	return if h > 0 then string.format("%d:%02d:%02d", h, m, sec) else string.format("%d:%02d", m, sec)
end

-- Reward lines (Rewards.Lines) as reward-cell chips.
function PlayLogic.chips(lines: any)
	local out = {}
	for _, r in (if type(lines) == "table" then lines else {}) :: { any } do
		if type(r) == "table" then
			table.insert(out, { Kind = CHIP[r.Kind] or "Other", Id = r.Id, Text = PlayLogic.short(r.Amount) })
		end
	end
	return out
end

-- Raid tab (Meta.Raid from Rules/Raids.View, the party from the State snapshot). Returns nil until the first Meta.
-- Party: "None" | "Waiting" (alone in a party) | "NotReady" | "Ready" (partner pressed READY in the CO-OP popup; the server re-checks).
function PlayLogic.raid(meta: any, now: number, snap: any?, myUserId: number)
	local r = meta and meta.Raid
	if type(r) ~= "table" or type(r.Attempts) ~= "number" then
		return nil
	end
	local party = "None"
	local p = snap and snap.Party
	if type(p) == "table" and type(p.Members) == "table" then
		party = "Waiting"
		for _, m in p.Members :: { any } do
			if m.UserId ~= myUserId then
				party = if m.Ready == true then "Ready" else "NotReady"
			end
		end
	end
	local soon = snap == nil or not snap.FeatureAccess or snap.FeatureAccess.Raids ~= true -- COMING SOON for non-admins
	local locked = soon or r.Locked == true or (snap ~= nil and snap.CanSolo == false)
	local out: any = {
		Index = r.Index,
		Name = tostring(r.Name),
		Desc = tostring(r.Desc),
		Portrait = r.Portrait,
		BossName = tostring(r.BossName),
		Attempts = r.Attempts,
		Max = r.MaxAttempts,
		FirstDone = r.FirstDone == true,
		Chips = PlayLogic.chips(r.Rewards),
		Party = party,
		Locked = locked,
		Soon = soon,
		State = if locked then "Locked" elseif r.Attempts <= 0 then "Spent" else "Ready",
		DayClock = PlayLogic.countdown(r.DayEndsAt or 0, now),
		DayEndsAt = r.DayEndsAt or 0,
	}
	out.Key = `{r.Index}|{r.Attempts}|{party}|{out.State}|{soon}|{out.FirstDone}|{r.Boss}`
	return out
end

-- "100%", "10%", "0.3%": a drop chance (0-1) for a cell badge.
function PlayLogic.chance(c: number): string
	local p = math.clamp(c, 0, 1) * 100
	if p >= 10 or p == math.floor(p) then
		return `{math.floor(p + 0.5)}%`
	end
	return `{(string.gsub(string.format("%.1f", p), "%.0$", ""))}%`
end

-- "3-4", or "3" when Min = Max.
function PlayLogic.range(min: number, max: number): string
	return if min == max then PlayLogic.short(min) else `{PlayLogic.short(min)}-{PlayLogic.short(max)}`
end

-- 6 -> "6", 1.25 -> "1.25": a multiple for a pill ("x6 HP").
local function mul(n: any): string
	return string.format("%g", tonumber(n) or 1)
end

-- World number -> the Play world record (World 1 has no World field).
local function worldRec(world: number): any
	for _, w in PlayLogic.LOCKED_WORLDS do
		if w.World == world then
			return w
		end
	end
	return PlayLogic.WORLD
end
function PlayLogic.worldName(world: number): string
	return worldRec(world).Name
end
function PlayLogic.worldId(world: number): string
	return worldRec(world).Id
end

PlayLogic.BANNER = { -- world id -> PlaySprites key of its picture (Play menu pages, the lobby's challenge holograms)
	RiftDungeon = "BannerDice", -- TODO art: Cursed City still reuses an old Play banner
	MoonlitMountain = "BannerFrost",
	SpiralTown = "BannerMagma",
	CursedCity = "BannerShadow",
}

local RELIC_RARITY = { L = "Legendary", M = "Mythic", S = "Secret" } -- a relic id is "Relic" .. die id

-- Challenges tab (Meta.Challenges from Rules/Challenges.View): five cards in order: half-hourly, three dailies, weekly. Each carries its
-- map, the one modifier, the HP multiple, the pay multiple and reward cells (Gems, Trait Crystals, material drops with a chance badge).
-- State: "Ready" | "Done". Key changes whenever anything but the countdown does (the View rebuilds on it). Clocks = { [Id] = "12:05" }.
-- Returns nil until the first Meta.
local TITLE = { Half = "HALF-HOURLY", Daily = "DAILY", Weekly = "WEEKLY" }
function PlayLogic.challenges(meta: any, now: number, snap: any?)
	local c = meta and meta.Challenges
	if type(c) ~= "table" or type(c.Half) ~= "table" or type(c.Daily) ~= "table" or type(c.Weekly) ~= "table" then
		return nil
	end
	local keys, clocks = {}, {}
	local function row(r: any)
		local id = if r.Kind == "Daily" then `Daily{r.Index}` else tostring(r.Kind)
		local chips = {}
		if (r.Gems or 0) > 0 then
			table.insert(chips, { Kind = "Gem", Text = PlayLogic.short(r.Gems) })
		end
		if (r.TraitCrystals or 0) > 0 then
			table.insert(chips, { Kind = "TraitCrystal", Text = PlayLogic.short(r.TraitCrystals) })
		end
		for _, d in (if type(r.Drops) == "table" then r.Drops else {}) :: { any } do
			table.insert(chips, {
				Kind = "Item",
				Id = d.Id,
				Label = d.Name,
				Rarity = d.Rarity,
				Text = PlayLogic.range(d.Min, d.Max),
				Badge = PlayLogic.chance(d.Chance),
			})
		end
		table.insert(keys, `{r.Key}{if r.Done then "!" else ""}`)
		clocks[id] = PlayLogic.countdown(r.EndsAt or 0, now)
		return {
			Id = id,
			Kind = r.Kind,
			Index = r.Index,
			Title = if r.Kind == "Daily" then `DAILY {r.Index}` else TITLE[r.Kind] or string.upper(tostring(r.Kind)),
			Name = tostring(r.Name),
			Desc = tostring(r.Desc),
			World = r.World,
			Map = string.upper(PlayLogic.worldName(r.World or 1)),
			HpText = `x{mul(r.HpMul)} HP`,
			PayText = `STORY PAY x{mul(r.RewardMul)}`,
			Chips = chips,
			State = if r.Done == true then "Done" else "Ready",
		}
	end
	local soon = snap == nil or not snap.FeatureAccess or snap.FeatureAccess.Challenges ~= true -- COMING SOON for non-admins
	local out: any = { Soon = soon, Locked = soon or c.Locked == true or (snap ~= nil and snap.CanSolo == false) } -- Stage 6 not cleared, or no Solo run here (a Duel server)
	out.Rows = { row(c.Half) }
	for _, r in c.Daily :: { any } do
		table.insert(out.Rows, row(r))
	end
	table.insert(out.Rows, row(c.Weekly))
	out.Clocks = clocks
	out.NeedsClear = c.Locked == true -- the lock is the Story, not the build or the server
	out.Key = `{table.concat(keys, ",")}|{out.Locked}|{soon}|{out.NeedsClear}`
	return out
end

-- Ranger page (Meta.Ranger = { [world] = { level row x3 } }), laid out like Story: every world is a card (a locked one can be
-- previewed) and the picked world (default: World 1) has its three levels with their relic cells.
-- State: "Cleared" | "Ready" | "Locked" (Note says what opens it). Returns nil until the first Meta.
function PlayLogic.ranger(meta: any, snap: any?, world: number?)
	local r = meta and meta.Ranger
	if type(r) ~= "table" then
		return nil
	end
	local w = if world and type(r[world]) == "table" then world else 1
	if type(r[w]) ~= "table" then
		return nil
	end
	local flags = if snap and type(snap.StagesCleared) == "table" then snap.StagesCleared else {}
	local stories = PlayLogic.worlds(snap) -- index = world number
	-- what opens level 1 of world `i`, when the server has it shut
	local function firstNote(i: number): string
		if flags[`W{i}S{PlayLogic.STAGE_COUNT}`] ~= true or i == 1 then
			return "CLEAR ALL STORY STAGES"
		end
		return `CLEAR {stories[i - 1].Name} RANGER`
	end
	local keys, cards = {}, {}
	for i, story in stories do
		local list = r[i]
		if type(list) ~= "table" then
			continue
		end
		local done = 0
		for _, l in list :: { any } do
			done += if l.Cleared then 1 else 0
		end
		local first = list[1]
		local shut = first ~= nil and first.Locked == true
		local sub = if story.Locked
			then (if story.Soon then "COMING SOON" elseif story.Event then "EVENT" else `CLEAR {story.After} STAGES`)
			elseif shut then firstNote(i)
			else `{done}/{#list} LEVELS`
		table.insert(cards, {
			World = i,
			Id = story.Id,
			Name = story.Name,
			Locked = story.Locked or shut,
			Soon = story.Soon == true,
			Sub = sub,
		})
		table.insert(keys, sub)
	end
	local levels = {}
	for _, l in r[w] :: { any } do
		local chips = {}
		for _, d in (if type(l.Drops) == "table" then l.Drops else {}) :: { any } do
			table.insert(chips, {
				Kind = "Item",
				Id = d.Id,
				Label = d.Name,
				Rarity = RELIC_RARITY[string.sub(string.sub(d.Id, 6), 1, 1)] or "Legendary",
				Text = "1",
				Badge = PlayLogic.chance(d.Chance),
			})
			table.insert(keys, `{d.Id}{d.Chance}`)
		end
		local shut = stories[w].Locked -- a world the player cannot enter has no open level
		local locked = shut or l.Locked == true
		table.insert(keys, `{l.Level}{if locked then "L" else ""}{if l.Cleared then "C" else ""}`)
		table.insert(levels, {
			Level = l.Level,
			Id = l.Level,
			Title = `LEVEL {l.Level}`,
			HpText = `x{mul(l.HpMul)} HP`,
			PayText = `STORY PAY x{mul(l.RewardMul)}`,
			Crystals = l.FirstTraitCrystals or 0,
			Chips = chips,
			Note = if not locked
				then nil
				elseif shut and stories[w].Soon then "COMING SOON"
				elseif l.Level <= 1 then firstNote(w)
				else `CLEAR LEVEL {l.Level - 1}`,
			State = if locked then "Locked" elseif l.Cleared == true then "Cleared" else "Ready",
		})
	end
	local soon = snap == nil or not snap.FeatureAccess or snap.FeatureAccess.Ranger ~= true -- COMING SOON for non-admins
	return {
		Soon = soon,
		CanSolo = snap == nil or snap.CanSolo ~= false,
		World = w,
		Worlds = cards,
		WorldName = string.upper(PlayLogic.worldName(w)),
		Levels = levels,
		Key = `{w}|{soon}|{table.concat(keys, ",")}`,
	}
end

-- Game-mode select page: one card per mode. Page = the View page the card opens (1 story, 2 1v1, 3 challenges, 4 raids, 5 ranger); Group = its
-- heading; Tall = a full-height card, the others stack two to a column (in this order). Sub = the coloured subtitle line.
-- Soon = the mode's server feature is off for this player (COMING SOON ribbon; the page still opens, its buttons stay off).
PlayLogic.MODES = table.freeze(({
	table.freeze({
		Id = "Story",
		Page = 1,
		Group = "PROGRESSION",
		Name = "STORY",
		Sub = "Progressive Gamemode",
		Tall = true,
	}),
	table.freeze({
		Id = "Ranger",
		Page = 5,
		Group = "PROGRESSION",
		Name = "RANGER",
		Sub = "Elite Gamemode",
		Tall = true,
		Feature = "Ranger",
	}),
	table.freeze({
		Id = "Raids",
		Page = 4,
		Group = "PROGRESSION",
		Name = "RAIDS",
		Sub = "Difficult Gamemode",
		Feature = "Raids",
	}),
	table.freeze({
		Id = "Challenges",
		Page = 3,
		Group = "PROGRESSION",
		Name = "CHALLENGES",
		Sub = "Reward Gamemode",
		Feature = "Challenges",
	}),
	table.freeze({
		Id = "Duel",
		Page = 2,
		Group = "COMPETITIVE",
		Name = "1V1",
		Sub = "Competitive Gamemode",
		Tall = true,
	}),
}) :: { any })

-- A MODES id or page number -> its page (nil for anything else: the select page). Lobby passes a menu's own tab argument to Toggle,
-- which is not a mode: only a known id or a page 1-5 counts.
function PlayLogic.modePage(mode: any): number?
	for _, m in PlayLogic.MODES do
		if mode == m.Id or mode == m.Page then
			return m.Page
		end
	end
	return nil
end

-- rating = RatingLogic.rating(...) (nil on an old snapshot). Returns the MODES rows plus Lines (the 1-2 info lines), Soon, and the art
-- hints the view reads: Rank ("Bronze2" RankSprites key, Duel) / Portrait (BossPortraitSprites key, Raids). Key changes with any of them.
function PlayLogic.modes(snap: any, meta: any, now: number, myUserId: number, rating: any?)
	local out = {}
	for _, m in PlayLogic.MODES do
		local row: any = {
			Id = m.Id,
			Page = m.Page,
			Group = m.Group,
			Name = m.Name,
			Sub = m.Sub,
			Tall = m.Tall == true,
			Lines = {},
			Soon = false,
		}
		if m.Feature then
			row.Soon = snap == nil or not snap.FeatureAccess or snap.FeatureAccess[m.Feature] ~= true
		end
		if m.Id == "Story" then
			local w = PlayLogic.worlds(snap)[1]
			row.Frac = w.Stages / PlayLogic.STAGE_COUNT -- the card's progress bar
			table.insert(row.Lines, `WORLD 1, STAGE {math.min(w.Stages + 1, PlayLogic.STAGE_COUNT)}`)
			table.insert(row.Lines, `{w.Stages}/{PlayLogic.STAGE_COUNT} STAGES CLEARED`)
			if w.Best ~= "--" then
				table.insert(row.Lines, `BEST WAVE {w.Best}`)
			end
		elseif m.Id == "Duel" then
			local r = rating or { Rank = "Bronze", Tier = 1, DR = 0, Wins = 0, Losses = 0 }
			row.Rank = `{r.Rank}{r.Tier}`
			table.insert(row.Lines, `{string.upper(r.Rank)} {ROMAN[r.Tier] or "I"}: {r.DR} DR`)
			table.insert(row.Lines, `{r.Wins} WINS  {r.Losses} LOSSES`)
		elseif m.Id == "Challenges" then
			local c = PlayLogic.challenges(meta, now, snap)
			table.insert(row.Lines, "Rotating challenges")
			if c then
				local done, total = 0, #c.Rows
				for _, d in c.Rows do
					done += if d.State == "Done" then 1 else 0
				end
				table.insert(row.Lines, `{done}/{total} DONE`)
			end
			table.insert(row.Lines, "Modifiers, rare materials")
		elseif m.Id == "Ranger" then
			table.insert(row.Lines, "Harder Story replays")
			table.insert(row.Lines, "Die relics for evolutions")
		else
			local r = PlayLogic.raid(meta, now, snap, myUserId)
			if r then
				row.Portrait = r.Portrait
				table.insert(row.Lines, `ATTEMPTS: {r.Attempts}/{r.Max}`)
				table.insert(row.Lines, `BOSS: {string.upper(r.BossName)}`)
			end
		end
		row.Key =
			`{m.Id}|{row.Soon}|{row.Frac or ""}|{row.Rank or ""}|{row.Portrait or ""}|{table.concat(row.Lines, "|")}`
		table.insert(out, row)
	end
	return out
end

function PlayLogic.worldClear(snap: any): boolean
	return snap ~= nil and snap.TrialCleared == true
end

return PlayLogic
