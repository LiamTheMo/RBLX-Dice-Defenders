-- Cards and trading, the parts client and server share. A CARD in the Items ("Shiny" .. die id) is the Shiny look of a die: who has at least one
-- can switch the look on for their own die (never used up), and a card of a Mythic, Exclusive or Secret die can change hands. A player's own
-- dice are never in a trade.
local Display = require(script.Parent.Display)

local TradeRules = {
	MinLevel = 10, -- account level, both players (the same number as UnlockDefs UTrading)
	Slots = 4, -- cards per side
	Countdown = 5, -- seconds after both pressed READY; any change stops it
	AskSeconds = 20,
}

local TRADED = { Mythic = true, Exclusive = true, Secret = true }

function TradeRules.Card(die: string): string
	return "Shiny" .. die
end

-- The die of a card id, nil for any other item.
function TradeRules.Parse(id: any): string?
	return (string.match(tostring(id), "^Shiny(%u%d%d)$"))
end

-- A card on the trade table: "ShinyM05#12" = the one with that number (Rules/Numbers), "ShinyM05" = one without. Returns card id, number?;
-- nil for anything else.
function TradeRules.Split(token: any): (string?, number?)
	local id, digits = string.match(tostring(token), "^(Shiny%u%d%d)#([1-9]%d*)$")
	if id then
		return id, tonumber(digits)
	end
	return if TradeRules.Parse(token) then token else nil, nil
end

-- The Shiny look of a die: nil = no card for it, true = worn, false = switched off. `owner` = a profile, or a fighter with its Dice and Items.
function TradeRules.Look(owner: any, die: string): boolean?
	if (owner.Items[TradeRules.Card(die)] or 0) < 1 then
		return nil
	end
	return owner.Dice[die] ~= nil and owner.Dice[die].ShinyOff ~= true
end

-- May this item change hands?
function TradeRules.CanTrade(id: any): boolean
	local die = TradeRules.Parse(id)
	local known = die and Display.Dice[die]
	return known ~= nil and TRADED[known.Rarity] == true
end

return table.freeze(TradeRules)
