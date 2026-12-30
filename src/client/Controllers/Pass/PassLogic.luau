--!strict
-- Odyssey Pass menu logic: pure, no Instances. Display only: the server counts the XP and pays (Rules/Pass).
-- pass = Meta.Pass { Level, Into, Premium, Free, Paid }; catalog.Pass = { EndsAt, XpPerLevel, SkipLevels, Levels = {{Free, Paid}} }.

local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local DailyLogic = require(script.Parent.Parent.Daily.DailyLogic)
local ShopLogic = require(script.Parent.Parent.Shop.ShopLogic)

local PassLogic = {}

-- Levels that wait to be claimed on both rows.
function PassLogic.claimable(pass: any): number
	if type(pass) ~= "table" then
		return 0
	end
	return math.max(0, pass.Level - pass.Free) + (if pass.Premium then math.max(0, pass.Level - pass.Paid) else 0)
end

-- One reward card: "Claimed", "Ready", "Locked" (the Premium row without Premium) or "Ahead".
function PassLogic.cell(pass: any, level: number, paid: boolean): string
	if level <= (if paid then pass.Paid else pass.Free) then
		return "Claimed"
	elseif paid and not pass.Premium then
		return "Locked"
	end
	return if level <= pass.Level then "Ready" else "Ahead"
end

local function count(n: number): string
	return "x" .. (if n < 10000 then tostring(n) else ShopLogic.short(n))
end

-- The one picture of a card. Level 50 of Premium pays copies and the Shiny look: the look is what counts.
function PassLogic.chip(lines: { any }): any
	local line = lines[1]
	for _, l in lines do
		if l.Kind == "ShinyDie" then
			line = l
		end
	end
	local chip = DailyLogic.chip(line)
	chip.Text = if line.Kind == "ShinyDie" then "SHINY" else count(line.Amount)
	chip.Line = line
	local relic = string.match(line.Id or "", "^Relic(.+)$")
	if relic and Display.Dice[relic] then
		chip.Rarity = Display.Dice[relic].Rarity
	end
	return chip
end

local NAME = { Gold = "Gold", Gems = "Gems", TraitCrystals = "Trait Crystals", Lapis = "Lapis" }
-- What a reward is, without its amount. itemName = Catalog item id -> name.
function PassLogic.name(l: any, itemName: (string) -> string?): string
	local die = Display.Dice[l.Id or ""]
	if l.Kind == "ShinyDie" then
		return "Shiny " .. (if die then die.Name else "Die")
	elseif l.Kind == "Die" then
		return if die then die.Name else "Die"
	elseif l.Kind == "Item" then
		return itemName(l.Id) or "Item"
	end
	return NAME[l.Kind] or l.Kind
end

-- A card in words: "2x Tiamat (Exclusive) + Shiny Tiamat".
function PassLogic.words(lines: { any }, itemName: (string) -> string?): string
	local out = {}
	for _, l in lines do
		local die, name = Display.Dice[l.Id or ""], PassLogic.name(l, itemName)
		if l.Kind == "ShinyDie" then
			table.insert(out, name)
		elseif l.Kind == "Die" then
			table.insert(out, `{l.Amount}x {name}{if die then ` ({die.Rarity})` else ""}`)
		elseif l.Kind == "Item" then
			table.insert(out, `{l.Amount}x {name}`)
		else
			table.insert(out, `{ShopLogic.priceText(l.Amount)} {name}`)
		end
	end
	return table.concat(out, " + ")
end

-- The pass's tile stands in the HUD while the event is open to this player and the season runs, or something still waits to be claimed.
function PassLogic.shown(catalog: any, meta: any, snap: any, now: number): boolean
	local info, pass = catalog and catalog.Pass, meta and meta.Pass
	local access = snap and snap.FeatureAccess
	if type(info) ~= "table" or type(pass) ~= "table" or not (access and access.EventUruk == true) then
		return false
	end
	return now < info.EndsAt or PassLogic.claimable(pass) > 0
end

function PassLogic.endsText(endsAt: number, now: number): string
	local left = endsAt - now
	if left <= 0 then
		return "Pass ended"
	end
	return "Ends in " .. (if left >= 86400 then math.floor(left / 86400) .. "d" else DailyLogic.timerText(left))
end

-- What View draws, or nil until Catalog and Meta are there.
function PassLogic.state(catalog: any, meta: any, now: number): any?
	local info, pass = catalog and catalog.Pass, meta and meta.Pass
	if type(info) ~= "table" or type(pass) ~= "table" then
		return nil
	end
	local price = {}
	for _, offer in catalog.Shop.Offers do
		if offer.Pass then
			price[offer.Pass] = offer.Price
		end
	end
	local max, ended = #info.Levels, now >= info.EndsAt
	return {
		Pass = pass,
		Levels = info.Levels,
		Need = info.XpPerLevel,
		XpText = if pass.Level >= max
			then "ALL LEVELS REACHED"
			else `{ShopLogic.priceText(pass.Into)} / {ShopLogic.priceText(info.XpPerLevel)} XP`,
		Ends = PassLogic.endsText(info.EndsAt, now),
		Claimable = PassLogic.claimable(pass),
		PremiumPrice = price.Premium,
		SkipPrice = price.Skip,
		SkipLevels = info.SkipLevels,
		CanBuy = not ended and not pass.Premium,
		CanSkip = not ended and pass.Level + info.SkipLevels <= max, -- no press that would give fewer levels than it says
	}
end

return PassLogic
