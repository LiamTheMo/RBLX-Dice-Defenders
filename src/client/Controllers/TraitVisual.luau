-- Shared active-trait icons and rarity colors for owned-dice displays.
local RarityCell = require(script.Parent.RarityCell)
local UiKit = require(script.Parent.UiKit)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)
local make = UiKit.make

-- The lower-rarity tiers share artwork; the special IDs map to their displayed names.
local TRAIT_ART = {
	Sharp = "94107970370214", Nimble = "118644512571217", Siphon = "82286284822482",
	Opener = "119346638967592", Hunter = "78697301610666", Executioner = "111356866107871",
	Focus = "98076921364904", Pyre = "71542884865332", Momentum = "74883810064107",
	Overload = "86309407171690", Affliction = "91522920395887", Twin = "84430459476717",
	Echo = "79997163311147", Hex = "117451344987989", Fortune = "123700303848548",
	Apex = "139385792262579",
}
local C = Color3.fromRGB
local TRAIT_COLORS = {
	Common = { C(150, 150, 160), C(235, 235, 240) },
	Rare = { C(35, 105, 230), C(110, 205, 255) },
	Epic = { C(85, 24, 160), C(190, 100, 255) },
	Legendary = { C(255, 210, 45), C(240, 125, 10) },
	Mythic = { C(255, 90, 185), C(190, 105, 255) },
	Secret = { C(190, 15, 45), C(255, 100, 10) },
}
local function traitArt(trait)
	if not trait then return nil end
	local key = string.gsub(trait.Id, "%d+$", "")
	local id = TRAIT_ART[key]
	return if id then "rbxassetid://" .. id else nil
end
local function traitGradient(parent, rarity)
	local colors = TRAIT_COLORS[rarity] or TRAIT_COLORS.Common
	local gradient = make("UIGradient", { Name = "Gradient" }, parent)
	RarityCell.animateGradient(gradient, colors[1], colors[2])
	return gradient
end
local function setTraitIcon(icon, trait)
	local art = traitArt(trait)
	icon.Visible = art ~= nil
	icon.Image = art or ""
	local old = icon:FindFirstChild("Gradient")
	if old then old:Destroy() end
	if trait then traitGradient(icon, trait.Rarity) end
end
local function traitIcon(parent, position, size, z)
	return make("ImageLabel", { Name = "TraitIcon", BackgroundTransparency = 1, Position = position, Size = size, ScaleType = Enum.ScaleType.Fit, ZIndex = z }, parent)
end

local TraitVisual = {}
TraitVisual.Colors = TRAIT_COLORS
TraitVisual.Gradient = traitGradient
TraitVisual.Create = traitIcon

function TraitVisual.Art(id: string?): string
	return traitArt(TraitDefs.ById[id or ""]) or ""
end

function TraitVisual.Set(icon, id: string?)
	local trait = TraitDefs.ById[id or ""]
	local key = trait and trait.Id or ""
	if icon:GetAttribute("TraitId") == key then return end
	icon:SetAttribute("TraitId", key)
	setTraitIcon(icon, trait)
end

-- Most players own traits, so fetch every trait icon at startup instead of when a menu first shows one.
task.spawn(function()
	local urls = {}
	for _, id in TRAIT_ART do
		table.insert(urls, "rbxassetid://" .. id)
	end
	game:GetService("ContentProvider"):PreloadAsync(urls)
end)

return TraitVisual
