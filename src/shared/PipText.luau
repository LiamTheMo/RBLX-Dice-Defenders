-- Turns a die's slots (Shared/Movesets) into the short lines a player reads. The numbers come from the data the engine runs: a `txt`
-- names them as {field:fmt} (a field of the move), {fxN.field:fmt} (of its Nth effect) or, in a HIT line, {xN. ...} (of the Nth `extra`
-- move). Pure; client and server may require it.
--   PipText.rows(def) = { { Key, Kind, Label, Name?, Text, Aoe, With?, Cooldown? } ... }. Kind: "skill" = the player presses it,
--   "passive" = it works by itself, "merge" = it fires when two of the die merge.
--   PipText.rich(text, hex?) = the same line for a RichText label, every value in green.
-- A line stays within PipText.MaxWords words (a spec checks): longer ones are not read.
local Movesets = require(script.Parent.Movesets)

local PipText = {}

PipText.MaxWords = 10
PipText.Labels = table.freeze({
	hit = "HIT",
	skill = "PASSIVE", -- "SKILL" when it is pressed (on = "Tap")
	merge = "MERGE",
	ult = "ULT",
	bond = "BOND",
	evo1 = "EVO 1",
	evo2 = "EVO 2",
})

PipText.Green = "#7CFF8E"

local function num(x: number): string
	local r = math.floor(x * 100 + 0.5) / 100
	return if r == math.floor(r) then tostring(math.floor(r)) else (string.format("%.2f", r):gsub("0+$", ""))
end

local FMT = {
	num = num,
	pct = function(x: number): string -- 1.2 -> "120%"
		return num(x * 100) .. "%"
	end,
	secs = function(x: number): string
		return num(x) .. "s"
	end,
	ord = function(n: number): string
		local t = n % 100
		return num(n) .. (if t >= 11 and t <= 13 then "th" else ({ "st", "nd", "rd" })[n % 10] or "th")
	end,
}

-- Fills the placeholders of `template` from the move (an unknown field leaves "?" so a spec fails).
function PipText.render(template: string, move: any): string
	local out = template:gsub("{([%w_%.]+):?(%w*)}", function(path, fmt)
		local holder, field = move, path
		for _, list in { { "^x(%d+)%.(.+)$", "extra" }, { "^fx(%d+)%.(.+)$", "effects" } } do
			local n, rest = field:match(list[1])
			if n then
				holder, field = ((holder or {})[list[2]] or {})[tonumber(n)], rest
			end
		end
		local v = if holder then holder[field] else nil
		return if type(v) == "number" then (FMT[if fmt == "" then "num" else fmt] or num)(v) else "?"
	end)
	return out
end

-- Every value of a line (5th, +20%, 1.5s, 10x) in green.
function PipText.rich(text: string, hex: string?): string
	return (
		text:gsub("%+?%d[%d%.]*[%a%%]*", function(v)
			local value, dot = v:match("^(.-)(%.?)$")
			return `<font color="{hex or PipText.Green}">{value}</font>{dot}`
		end)
	)
end

function PipText.rows(def: any): { any }
	local rows = {}
	local function add(key: string)
		local move = def[key]
		if move then
			local pressed = move.on == "Tap"
			table.insert(rows, {
				Key = key,
				Kind = if pressed then "skill" elseif key == "merge" then "merge" else "passive",
				Label = if pressed and key == "skill" then "SKILL" else PipText.Labels[key],
				Cooldown = if pressed then move.cooldown else nil,
				Name = move.name,
				Text = PipText.render(move.txt, move),
				Aoe = Movesets.IsAoe(move),
				With = if move.when then move.when.With else nil, -- the partner of a BOND
			})
		end
	end
	add("hit")
	for _, slot in Movesets.Slots do
		add(slot)
	end
	return rows
end

return PipText
