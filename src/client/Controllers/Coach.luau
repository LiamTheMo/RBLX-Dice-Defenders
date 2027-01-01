--!strict
-- What to do next, for a player who may not see it: pure, headless. Two jobs, both by rarity (base damage rises with it):
--   Coach.gained(deck, dice, new)   a die the player just got takes the place of a plain Common, on its own (Lobby)
--   Coach.afterLoss(snap, meta, catalog, levelUp?)   one thing that helps after a lost Solo Story stage, with its button (Results)
-- dice = Meta.Dice ({ { Id, Level, Trait?, Evo? } }).

local RANK = require(script.Parent.RewardRevealLogic).RANK
local RollLogic = require(script.Parent.Roll.RollLogic)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))

local Coach = {}

local function rankOf(id: string): number
	return RANK[Display.Dice[id] and Display.Dice[id].Rarity] or 0
end

local function nameOf(id: string): string
	return if Display.Dice[id] then Display.Dice[id].Name else id
end

-- The deck with `id` in place of its lowest-rarity die, or nil when there is no deck, it holds `id` already or nothing weaker. `may`: only
-- a die it accepts gives up its slot. Also returns the die that left.
function Coach.deckWith(deck: { string }?, id: string, may: ((own: string) -> boolean)?): ({ string }?, string?)
	local at, low = nil, rankOf(id)
	for i, own in deck or {} do
		if own == id then
			return nil
		end
		if rankOf(own) < low and (may == nil or may(own)) then
			at, low = i, rankOf(own)
		end
	end
	if not at then
		return nil
	end
	local out = table.clone(deck :: { string })
	out[at :: number] = id
	return out, (deck :: { string })[at :: number]
end

-- Every die of `ids`, strongest first, put where it helps. -> (deck, the strongest one added) or nil when nothing changes.
local function upgrade(deck: { string }?, ids: { string }, may: ((own: string) -> boolean)?): ({ string }?, string?)
	local order = table.clone(ids)
	table.sort(order, function(a, b)
		local ra, rb = rankOf(a), rankOf(b)
		return if ra ~= rb then ra > rb else a < b
	end)
	local out, added = deck, nil
	for _, id in order do
		local better = Coach.deckWith(out, id, may)
		if better then
			out, added = better, added or id
		end
	end
	if not added then
		return nil
	end
	return out, added
end

-- A new player who can pay for a roll, may roll here and never did: the lobby opens the Roll menu for them before their first run.
function Coach.firstRoll(meta: any): boolean
	if meta.RollAllowed ~= true or (meta.Gems or 0) < 100 then -- one roll of the Standard pool
		return false
	end
	for _, q in if type(meta.Quests) == "table" then meta.Quests else {} do
		if q.Id == "S1" then
			return (q.Progress or 0) < 1
		end
	end
	return false
end

-- New dice only ever push out a Common nobody has invested in: no trait, not evolved, level 5 at most.
function Coach.gained(deck: { string }?, dice: { any }?, new: { string }): ({ string }?, string?)
	local plain = {}
	for _, die in dice or {} do
		plain[die.Id] = rankOf(die.Id) == RANK.Common
			and die.Trait == nil
			and (die.Evo or 0) == 0
			and (die.Level or 1) <= 5
	end
	return upgrade(deck, new, function(own)
		return plain[own] == true
	end)
end

-- -> { Kind = "Equip" | "Merge" | "Level" | "Roll", Text, Button, Deck?, World?, Stage? } or nil (not a lost Solo Story stage, or nothing
-- to say). Equip and Merge start the same stage again. levelUp = a deck die the player can level up now.
function Coach.afterLoss(snap: any, meta: any?, catalog: any?, levelUp: string?): any?
	if
		snap.Result ~= "Lost"
		or snap.RunKind ~= "Story"
		or snap.Mode == "Coop"
		or type(snap.World) ~= "number"
		or type(snap.Stage) ~= "number"
	then
		return nil
	end
	local owned, special = {}, {}
	for _, die in if meta and type(meta.Dice) == "table" then meta.Dice else {} do
		table.insert(owned, die.Id)
		special[die.Id] = die.Trait ~= nil or (die.Evo or 0) > 0 -- rarity alone does not say it is the weaker one
	end
	local deck, best = upgrade(meta and meta.Deck, owned, function(own)
		return not special[own]
	end)
	if deck and best then
		local swaps = 0
		for i, id in deck do
			swaps += if meta.Deck[i] == id then 0 else 1
		end
		return {
			Kind = "Equip",
			Text = if swaps == 1
				then `{nameOf(best)} is stronger than a die you used. Put it in!`
				else `You own {swaps} stronger dice. Put them in!`,
			Button = "EQUIP + RETRY",
			Deck = deck,
			World = snap.World,
			Stage = snap.Stage,
		}
	end
	local merges, wave = tonumber(snap.Merges) or 0, tonumber(snap.Wave) or 0
	if merges < wave then -- fewer than one merge a wave: more merging helps before anything else does
		return {
			Kind = "Merge",
			Text = `You merged {merges} {if merges == 1 then "time" else "times"}. Merge every match you see!`,
			Button = "TRY AGAIN",
			World = snap.World,
			Stage = snap.Stage,
		}
	end
	if levelUp then
		return { Kind = "Level", Text = `{nameOf(levelUp)} can level up for more damage!`, Button = "LEVEL UP" }
	end
	local pool = RollLogic.pool(catalog, "Standard")
	local price, gems = RollLogic.price(pool, 1), tonumber(meta and meta.Gems) or 0
	if price and gems >= price then
		return {
			Kind = "Roll",
			Text = `You have {NumberFormat.Commas(gems)} Gems. Roll for stronger dice!`,
			Button = "ROLL DICE",
		}
	end
	return nil
end

return Coach
