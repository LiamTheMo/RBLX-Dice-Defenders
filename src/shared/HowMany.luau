-- How many of a rare die or Shiny card exist, for the menus. The server (Services/NumberService) keeps the counters in one attribute.
-- The dice and cards of before this update are counted as their owners join, so their totals stay hidden until SHOW_ALL; the numbers do not.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DiceQuestDefs = require(script.Parent.DiceQuestDefs)
local TradeRules = require(script.Parent.TradeRules)

local HowMany = {
	ATTRIBUTE = "HowMany",
	SHOW_ALL = 1799276400, -- 2027-01-06 21:00 UTC, a week after Legends of Uruk
}

local raw: string?, counts: { [string]: number } = nil, {}

-- The number to show for a die or card id, nil when there is none (yet).
function HowMany.Of(id: string, now: number?): number?
	local json = ReplicatedStorage:GetAttribute(HowMany.ATTRIBUTE)
	if json ~= raw and type(json) == "string" then
		raw = json
		local ok, list = pcall(HttpService.JSONDecode, HttpService, json)
		counts = if ok and type(list) == "table" then list else {}
	end
	if (now or os.time()) < HowMany.SHOW_ALL and not DiceQuestDefs.IsEvent(TradeRules.Parse(id) or id) then
		return nil
	end
	return counts[id]
end

-- "#12 of 124", "#12", "124 exist" or nil. `mine` = the player's own numbers.
function HowMany.Text(id: string, mine: { number }?, now: number?): string?
	local all, own = HowMany.Of(id, now), nil
	if mine and #mine > 0 then
		own = "#" .. table.concat(mine, ", #", 1, math.min(#mine, 6)) .. (if #mine > 6 then " ..." else "")
	end
	if own then
		return if all then `{own} of {math.max(all, mine[#mine])}` else own
	end
	return if all then `{all} exist` else nil
end

return HowMany
