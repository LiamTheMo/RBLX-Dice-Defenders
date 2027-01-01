-- What the Index menu lists (pure, no instances): every die with whether the player has it and where it comes from, and every enemy and
-- boss with what its abilities do, one short sentence per ability made from its ops (Shared/BossAbilityLib).

local Shared = game:GetService("ReplicatedStorage").Shared
local BossKits = require(Shared.BossKits)
local DiceQuestDefs = require(Shared.DiceQuestDefs)
local Display = require(Shared.Display)
local HowMany = require(Shared.HowMany)
local TapConfig = require(Shared.TapConfig)
local Worlds = require(Shared.Worlds)

local IndexLogic = {}

local ORDER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Exclusive = 7, Secret = 8 }
IndexLogic.Role = table.freeze({
	Grunt = table.freeze({ Name = "Normal", Rarity = "Common", Health = "Normal", Speed = "Normal", Hearts = "1" }),
	Runner = table.freeze({ Name = "Fast", Rarity = "Rare", Health = "Low", Speed = "Fast", Hearts = "1" }),
	Brute = table.freeze({ Name = "Elite", Rarity = "Epic", Health = "High", Speed = "Slow", Hearts = "2" }),
	Boss = table.freeze({ Name = "Boss", Rarity = "Secret", Health = "Huge", Speed = "Slow", Hearts = "2" }),
})
local ROLES = { "Grunt", "Runner", "Brute", "Boss" }

-- Where a die comes from: the Roll pools (Catalog.Roll), the boss that drops it (Catalog.Repeat), the raids and Odysseys (Meta.Raids).
function IndexLogic.source(id: string, catalog: any, meta: any): string
	for _, pool in if catalog and catalog.Roll then catalog.Roll.Pools or {} else {} do
		for _, d in pool.Dice or {} do
			if d.Id == id then
				return if pool.Id == "Standard" then "Get it from Roll" else `Get it from {pool.Name}`
			end
		end
	end
	local drops = catalog and catalog.Repeat and catalog.Repeat.Drops
	local boss = drops and drops.BossDice.Bosses[id]
	if boss then
		return `{boss} can drop it`
	end
	for _, raid in meta and meta.Raids or {} do
		for _, drop in raid.Dice or {} do
			if drop.Id == id then
				return if raid.Mode == "Odyssey"
					then "Drops in Odyssey"
					else `Drops in the {raid.Group or raid.Name} raid`
			end
		end
	end
	return if id == "S12" then "Level 50 of the Odyssey Pass" else "Special reward"
end

-- { { Id, Name, Rarity, Found, Copies, Level, Hidden } ... } by rarity, then name, and how many are found.
-- Hidden = a Secret the player does not have: shown as ???. Event dice stay out until the event is open to everyone.
function IndexLogic.dice(catalog: any, meta: any)
	local owned = {}
	for _, d in meta and meta.Dice or {} do
		owned[d.Id] = d
	end
	local rows, found = {}, 0
	for _, d in catalog and catalog.Dice or {} do
		local info, have = Display.Dice[d.Id], owned[d.Id]
		if info and (have or not DiceQuestDefs.Unannounced(d.Id)) then
			found += if have then 1 else 0
			table.insert(rows, {
				Id = d.Id,
				Name = info.Name,
				Rarity = info.Rarity,
				Found = have ~= nil,
				Hidden = have == nil and info.Rarity == "Secret",
				Copies = if have then have.Copies or 0 else 0,
				Level = if have then have.Level else nil,
				Number = HowMany.Text(d.Id, have and have.No and { have.No }),
				Damage = d.Damage,
				Speed = d.AttackSpeed,
				Target = d.Targeting,
			})
		end
	end
	table.sort(rows, function(a, b)
		local x, y = ORDER[a.Rarity] or 0, ORDER[b.Rarity] or 0
		return if x ~= y then x < y else a.Id < b.Id
	end)
	return rows, found
end

local function many(n: number, one: string): string
	return if n == 1 then `1 {one}` else `{n} {if one == "die" then "dice" else one .. "s"}`
end

local function pct(x: number): string
	return `{math.floor(x * 100 + 0.5)}%`
end

local OPS: { [string]: (op: any) -> string? } = {
	Dive = function()
		return "Rushes forward"
	end,
	Slash = function(op)
		return `Stops a whole {if op.Line == "Row" then "row" else "column"} of dice for {op.Seconds}s`
	end,
	Silence = function(op)
		return `Stops {many(op.Dice, "die")} for {op.Seconds}s`
	end,
	Slow = function(op)
		return `Slows {many(op.Dice, "die")} by {pct(1 - op.Mul)} for {op.Seconds}s`
	end,
	Mark = function(op)
		return `Marks {many(op.Dice, "die")}: {if op.Dice == 1 then "it loses" else "they lose"} {many(
			op.Pips or 1,
			"pip"
		)} after {op.Delay}s`
	end,
	Swap = function(op)
		return `Swaps {many(op.Pairs, "pair")} of dice`
	end,
	Shuffle = function(op)
		return if op.Mode == "Down"
			then `Takes pips from {many(op.Dice, "die")}`
			else `Changes the pips of {many(op.Dice, "die")}`
	end,
	Haste = function(op)
		return `Makes enemies {pct(op.Mul - 1)} faster for {op.Seconds}s`
	end,
	Ward = function(op)
		local text = if op.Mul == 0
			then `Cannot be hurt for {op.Seconds}s`
			else `Takes {pct(1 - op.Mul)} less damage for {op.Seconds}s`
		return if op.Reflect then text .. " and stops dice that hit it" else text
	end,
	Shield = function()
		return "Puts up a shield"
	end,
	ShieldAura = function()
		return "Shields enemies near it"
	end,
	Heal = function()
		return "Heals itself and enemies near it"
	end,
	Regen = function(op)
		return `Heals for {op.Seconds}s`
	end,
	Consume = function()
		return "Eats its own enemies to heal"
	end,
	Summon = function()
		return "Calls more enemies"
	end,
	Portal = function(op)
		return `Opens a gate that sends enemies. Tap it {op.PortalHits} times to close it`
	end,
	Lock = function(op)
		return `Locks {many(op.LockCount, "die")}. Tap a lock {op.LockHits} times to open it`
	end,
	Pillar = function(op)
		return `Raises {many(op.Sockets, "totem")} that stop dice. Tap one {op.Hits} times to break it`
	end,
}

-- One ability's sentence, "Rushes forward. Stops a whole row of dice for 4s."
function IndexLogic.abilityText(ability: any): string
	local parts, seen = {}, {}
	for _, op in ability.Ops do
		local say = OPS[op.Op]
		local text = say and say(op)
		if text and not seen[text] then
			seen[text] = true
			table.insert(parts, text)
		end
	end
	local object = ability.Object
	if TapConfig.On and object and object.Hits then
		table.insert(
			parts,
			`Tap its object {object.Hits} times to {if object.Mode == "Cancel" then "stop this" else "end this"}`
		)
	end
	return table.concat(parts, ". ") .. "."
end

-- Every ability of a boss once, in the order of its phases: { { Name, Text } ... }. An enemy without a kit gets none.
function IndexLogic.abilities(world: number, look: any)
	local kitName = if look.Ability then BossKits.KitOf(world, look.Ability) else nil
	local rows, seen = {}, {}
	for _, phase in if kitName then BossKits.Kits[kitName].Phases else {} do
		for _, id in phase.Abilities do
			local ability = if seen[id] then nil else BossKits.Ability(kitName :: string, id)
			seen[id] = true
			if ability then
				table.insert(rows, { Name = ability.Name, Text = IndexLogic.abilityText(ability) })
			end
		end
	end
	return rows
end

-- Groups in menu order: one per world, then the raids and (open to everyone, or `event`) Odyssey: { { Name, Rows = { look rows } } }.
-- `portrait(model)` tells whether an enemy has a picture: the figures of the drop films have none and are no enemies.
function IndexLogic.enemies(portrait: (string) -> boolean, event: boolean)
	local groups = {}
	local function row(world: number, v: any, place: string)
		return { Id = v.Id, Name = v.Name, Model = v.Model, Role = v.Role, World = world, Place = place, Look = v }
	end
	for w, info in Worlds.Info do
		local rows = {}
		for _, role in ROLES do
			for _, v in info.ByRole[role] or {} do
				table.insert(rows, row(w, v, info.Name))
			end
		end
		table.insert(groups, { Name = info.Name, Rows = rows })
	end
	local raids, odyssey = {}, {}
	for w, info in Worlds.Info do
		for _, v in info.Raid or {} do
			if portrait(v.Model) then
				local isEvent = IndexLogic.IsEvent(v.Id)
				table.insert(if isEvent then odyssey else raids, row(w, v, if isEvent then "Odyssey" else "Raids"))
			end
		end
	end
	table.insert(groups, { Name = "Raids", Rows = raids })
	if event then
		table.insert(groups, { Name = "Odyssey", Rows = odyssey })
	end
	return groups
end

-- The enemies of Legends of Uruk (Worlds.Info[1].Raid from RB5 on, and the third and fourth raid's helpers).
function IndexLogic.IsEvent(id: string): boolean
	local n = tonumber(string.match(id, "^RB(%d+)$"))
	return (n ~= nil and n >= 5) or string.match(id, "^R[34]") ~= nil
end

return IndexLogic
