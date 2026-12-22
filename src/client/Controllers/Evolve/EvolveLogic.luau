-- Evolve menu logic (pure, no UI): which state a die is in and what the next stage costs. The server stays the authority
-- (Rules/Evolution); this only decides what to show. Rules: Legendary / Mythic / Secret only (PipTiers.EvoRarities, one stage,
-- two for PipTiers.SecondEvo), the die at its top level, every line of the die's recipe held (Catalog.Evolution.Recipes[die][stage]).
-- EvolveLogic.state({ Id, Rarity, Level, LevelMax, Evo, Items = { [id] = qty }, Evolution = Catalog.Evolution?, Soon = bool? }) ->
--   { State, Stage (now), Max, Next (stage the button buys, nil when Maxed or not eligible), Cost?, Show }
-- State: NotEligible | Maxed | NeedLevel | ComingSoon | NeedMaterials | Ready. Cost = { Lines = { { Id, Amount, Have } }, Short = lines not yet held, Ready = Short == 0 }.
-- Show = the confirm panel offers the evolve (eligible, at the top level, not maxed).
-- Soon = the server answered ComingSoon this session (Catalog.Evolution.Enabled == false says the same up front).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PipTiers = require(Shared:WaitForChild("PipTiers"))
local PipAbilities = require(Shared:WaitForChild("PipAbilities"))

local EvolveLogic = {}

-- Replies of the EvolveDie remote (NetClient refusals included), as toasts. Anything unlisted reads "Something went wrong".
EvolveLogic.REPLIES = {
	ComingSoon = "Coming soon",
	LevelTooLow = "Reach the top level first",
	NoMaterials = "Not enough materials",
	NoGold = "Not enough gold",
	MaxEvolution = "Already fully evolved",
	NotEvolvable = "This die cannot evolve",
	UnknownDie = "Unknown die",
	NotOwned = "You don't own that",
	BadAmount = "Something went wrong",
	WrongPhase = "Not during a match",
	RateLimited = "Too fast, try again",
	NotLoaded = "Still loading",
	NotOwner = "This server is in use",
	Network = "Connection problem",
}

-- The most stages `id` of `rarity` can reach: 0, 1 or 2 (the same rule as Rules/Evolution.MaxStage).
function EvolveLogic.maxStage(id: string, rarity: string?): number
	if rarity == nil or not PipTiers.EvoRarities[rarity] then
		return 0
	end
	return if PipTiers.SecondEvo[id] then 2 else 1
end

-- Star track: `max` entries, true for each earned stage ({ true, false } at stage 1 of 2). `preview` also fills the next one.
function EvolveLogic.stars(stage: number, max: number, preview: boolean?): { boolean }
	local out = {}
	for i = 1, max do
		out[i] = i <= stage + (if preview then 1 else 0)
	end
	return out
end

local function held(items, id: string): number
	local n = if type(items) == "table" then items[id] else nil
	return if type(n) == "number" and n > 0 then n else 0
end

function EvolveLogic.state(input)
	local max = EvolveLogic.maxStage(input.Id, input.Rarity)
	local stage = math.clamp(input.Evo or 0, 0, math.max(max, 0))
	local out = { State = "NotEligible", Stage = stage, Max = max, Show = false }
	if max == 0 then
		return out
	end
	if stage >= max then
		out.State = "Maxed"
		return out
	end
	out.Next = stage + 1
	local evo = input.Evolution
	local recipe = if type(evo) == "table"
			and type(evo.Recipes) == "table"
			and type(evo.Recipes[input.Id]) == "table"
		then evo.Recipes[input.Id][out.Next]
		else nil
	if type(recipe) ~= "table" or #recipe == 0 then
		return out -- the catalogue has not arrived: nothing to offer yet
	end
	local lines, short = {}, 0
	for i, l in recipe do
		local have = held(input.Items, l.Id)
		lines[i] = { Id = l.Id, Amount = l.Amount, Have = have }
		if have < l.Amount then
			short += 1
		end
	end
	out.Cost = { Lines = lines, Short = short, Ready = short == 0 }
	if type(input.Level) ~= "number" or type(input.LevelMax) ~= "number" or input.Level < input.LevelMax then
		out.State = "NeedLevel"
		return out
	end
	out.Show = true
	if input.Soon == true or evo.Enabled == false then
		out.State = "ComingSoon"
	elseif not out.Cost.Ready then
		out.State = "NeedMaterials"
	else
		out.State = "Ready"
	end
	return out
end

-- The die's relic line (the picker row's icon): the line whose id starts with "Relic".
local function relicId(cost): string?
	for _, l in if cost then cost.Lines else {} do
		if string.sub(l.Id, 1, 5) == "Relic" then
			return l.Id
		end
	end
	return nil
end

-- The picker's chip for one die: what stops it (independent of the coming-soon switch, which the panel reports).
local CHIP_RANK = { Ready = 1, NeedMaterials = 2, NeedLevel = 3, Maxed = 4 }
local RARITY_RANK = { Secret = 3, Mythic = 2, Legendary = 1 }

-- The Evolver's first screen: the owned dice that can evolve, ready first, then short on materials, short on level, maxed last
-- (rarer, then Id, within a group). entries = { { Id, Name?, Rarity, Level, LevelMax? (per rarity), Evo } }, common = { LevelMax, Items, Evolution, Soon }.
-- -> { Rows = { { Id, Name, Rarity, Chip, State, Stage, Max, MatId? } }, Counts = { Ready, NeedMaterials, NeedLevel, Maxed }, Empty = bool }
function EvolveLogic.list(entries, common)
	local rows = {}
	local counts = { Ready = 0, NeedMaterials = 0, NeedLevel = 0, Maxed = 0 }
	for _, e in entries do
		local st = EvolveLogic.state({
			Id = e.Id,
			Rarity = e.Rarity,
			Level = e.Level,
			LevelMax = e.LevelMax or common.LevelMax,
			Evo = e.Evo,
			Items = common.Items,
			Evolution = common.Evolution,
			Soon = common.Soon,
		})
		if st.State ~= "NotEligible" then
			local chip = if st.State == "Maxed"
				then "Maxed"
				elseif st.State == "NeedLevel" then "NeedLevel"
				elseif st.Cost and not st.Cost.Ready then "NeedMaterials"
				else "Ready"
			counts[chip] += 1
			table.insert(rows, {
				Id = e.Id,
				Name = e.Name or e.Id,
				Rarity = e.Rarity,
				Chip = chip,
				State = st.State,
				Stage = st.Stage,
				Max = st.Max,
				MatId = relicId(st.Cost),
			})
		end
	end
	table.sort(rows, function(a, b)
		if a.Chip ~= b.Chip then
			return CHIP_RANK[a.Chip] < CHIP_RANK[b.Chip]
		end
		local ra, rb = RARITY_RANK[a.Rarity] or 0, RARITY_RANK[b.Rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.Id < b.Id
	end)
	return { Rows = rows, Counts = counts, Empty = #rows == 0 }
end

-- The die the screen opens on: `current` if it is still listed, else the first Ready die, else the first listed (rows are sorted), else nil.
function EvolveLogic.defaultSelection(rows, current: string?): string?
	for _, r in rows do
		if r.Id == current then
			return current
		end
	end
	for _, r in rows do
		if r.Chip == "Ready" then
			return r.Id
		end
	end
	return if rows[1] then rows[1].Id else nil
end

-- The requirement rows of a state's cost, one per line in recipe order: { { Id, Name?, Have, Need, Missing, Enough } }; {} without a cost.
-- names = { [itemId] = display name }?
function EvolveLogic.requirements(state, names: { [string]: string }?)
	local out = {}
	for i, l in if state and state.Cost then state.Cost.Lines else {} do
		local missing = math.max(0, l.Amount - l.Have)
		out[i] = {
			Id = l.Id,
			Name = names and names[l.Id] or nil,
			Have = l.Have,
			Need = l.Amount,
			Missing = missing,
			Enough = missing == 0,
		}
	end
	return out
end

-- What stage `stage` of `id` adds, as short lines for the "What's New" chips: the die's EVO row text (PipAbilities) split at sentence ends,
-- at most `maxLines` lines (the rest joins the last one). {} when the die has no such row.
function EvolveLogic.whatsNew(id: string, stage: number, maxLines: number?): { string }
	local out = {}
	for _, row in PipAbilities.rows(id) or {} do
		if row.Key == "evo" .. stage and row.Text ~= "" then
			local text, start = row.Text, 1
			while true do
				local at = string.find(text, ". ", start, true)
				if at == nil then
					break
				end
				table.insert(out, string.sub(text, start, at))
				start = at + 2
			end
			if start <= #text then
				table.insert(out, string.sub(text, start))
			end
		end
	end
	local cap = maxLines or 3
	while #out > cap do
		out[cap] = out[cap] .. " " .. table.remove(out, cap + 1)
	end
	return out
end

-- The toast for a disabled confirm (nil when Ready).
EvolveLogic.HINT = {
	NotEligible = "This die cannot evolve",
	Maxed = "Already fully evolved",
	NeedLevel = "Reach the top level first",
	ComingSoon = "Coming soon",
	NeedMaterials = "Not enough materials",
}

return EvolveLogic
