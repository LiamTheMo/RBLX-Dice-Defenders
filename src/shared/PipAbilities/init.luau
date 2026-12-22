-- Pip abilities per die (docs/REVAMP_PLAN.md section 5): rows Pips 1-2 (base = the die's Dice.luau description), 3-4 (pip3), 5-6 (pip5), 7
-- (pip7), then one EVO row per evolution (Legendary, Mythic, Secret). Pure data: client and server may require it.
-- Where a row's text comes from, per die and tier (PipAbilities.Source[id][tier]):
--   "legacy"       hand-written in PipAbilities/<Rarity> (the entry carries `legacy = true`; the pilot dice C01-C05, M04, XS02)
--   "data"         GENERATED from the die's entry in Shared/Movesets/<Rarity> by Shared/PipText: numbers come from the engine's data
--   "placeholder"  the die has no entry: the generic PipTiers row (the same numbers the server applies)
--   "missing"      the die has an entry but nothing for this tier yet: a locked row (a spec fails until an author fills it)
local Display = require(script.Parent.Display)
local Movesets = require(script.Parent.Movesets)
local PipText = require(script.Parent.PipText)
local PipTiers = require(script.Parent.PipTiers)

local PipAbilities = {}

PipAbilities.Tiers = table.freeze({
	table.freeze({ Key = "base", Pips = 1, Label = "1-2" }),
	table.freeze({ Key = "pip3", Pips = 3, Label = "3-4" }),
	table.freeze({ Key = "pip5", Pips = 5, Label = "5-6" }),
	table.freeze({ Key = "pip7", Pips = 7, Label = "7" }),
})

local PLACEHOLDER = { pip3 = PipTiers.Rows[1], pip5 = PipTiers.Rows[2], pip7 = PipTiers.Rows[3] }

-- Builds one die's entry: `raw` = its file row ({base, legacy?, pip3?...}), `def` = its Movesets entry or nil, `id` for the evo rules.
function PipAbilities.Build(id: string, raw: any, def: any)
	local rarity = if Display.Dice[id] then Display.Dice[id].Rarity else nil
	local keys = { "pip3", "pip5", "pip7" }
	if PipTiers.EvoRarities[rarity] then
		table.insert(keys, "evo1")
		if PipTiers.SecondEvo[id] then
			table.insert(keys, "evo2")
		end
	end
	local made = if def then PipText.tiers(def, Movesets.Tags) else {}
	local out, source = { base = raw.base, legacy = raw.legacy }, {}
	for _, key in keys do
		local stage = tonumber(key:match("^evo(%d)$"))
		if raw[key] then
			out[key], source[key] = raw[key], "legacy"
		elseif made[key] then
			out[key], source[key] = made[key], "data"
		elseif def == nil or (stage and not def.hasEvo) then
			local row = if stage then PipTiers.Evo[stage] else PLACEHOLDER[key]
			out[key], source[key] = PipTiers.Text(row), "placeholder"
		else
			out[key], source[key] = "", "missing"
		end
	end
	out.Source = table.freeze(source)
	return table.freeze(out)
end

PipAbilities.Dice = (function()
	local out = {}
	for _, rarity in Movesets.Rarities do
		for id, raw in require(script[rarity]) do
			out[id] = PipAbilities.Build(id, raw, Movesets.Dice[id])
		end
	end
	return table.freeze(out)
end)()

-- Rows for one die: { { Key, Pips (first pip of the tier), Label ("1-2"), Text, Locked } ... }: the 4 pip tiers, then one "EVO" row
-- (Pips 7, drawn with the gold star) per evolution a Legendary, Mythic or Secret die has. A tier with no text is Locked (shown
-- dimmed with a lock). nil for an unknown id.
function PipAbilities.rows(id: string)
	local e = PipAbilities.Dice[id]
	if not e then
		return nil
	end
	local rows = {}
	for i, t in PipAbilities.Tiers do
		local text = e[t.Key]
		rows[i] = { Key = t.Key, Pips = t.Pips, Label = t.Label, Text = text, Locked = text == "" }
	end
	for stage = 1, 2 do
		local text = e["evo" .. stage]
		if text then
			if text ~= "" and e.Source["evo" .. stage] ~= "placeholder" then -- the placeholder text IS the stat row; own moves come on top of it
				text = PipTiers.Text(PipTiers.Evo[stage]) .. " " .. text -- Rules/Moveset.Bonus applies the stat row to every evolved die
			end
			table.insert(rows, {
				Key = "evo" .. stage,
				Pips = 7,
				Label = if e.evo2 then "EVO " .. stage else "EVO",
				Text = text,
				Locked = text == "",
			})
		end
	end
	return rows
end

return PipAbilities
