-- Update log content, newest first. Edit this list to add a release; the menu draws whatever is here.
-- Release: { Name, Date, Title, Banner = a Play menu banner sprite name, Sections }.
-- Section kinds: "Dice" / "Traits" / "Items" / "Enemies" draw cells, "Notes" draws bullet lines.
--   Dice    { Id = "R06", Tag = "NEW" | "BUFF" | "NERF" }
--   Traits  { Id = "Sharp3", Tag = "NEW" }            (TraitDefs ids)
--   Items   { Kind = "Gem" | "Coin" | "TraitCrystal" | "Item" | "RandomDie", Id?, Text = "x10", Label? }
--   Enemies { Id = "SnowSlime", Tone = "Normal" | "Fast" | "Elite" | "Boss" }   (Display.Enemies ids)
--   Weapons { Kind = "Weapon", Id = "Icicle", Label = "Icicle", Rarity = "Rare", Text = "NEW" }
--   Codes   { Code = "FROST", Rewards = { chips as Items } }   (display copies of server/Config/Codes)
--   Text    (no cells: just Desc)
--   Notes   "plain line"
-- Any section may carry Desc = one paragraph shown under its heading.
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 }
local betaDice = {}
for id in Display.Dice do
	table.insert(betaDice, { Id = id, Tag = "NEW", Name = Display.Dice[id].Name })
end
table.sort(betaDice, function(a, b)
	local ra, rb = RANK[Display.Dice[a.Id].Rarity] or 9, RANK[Display.Dice[b.Id].Rarity] or 9
	if ra ~= rb then
		return ra < rb
	end
	return a.Id < b.Id
end)

local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))
local allTraits = {}
for i, def in TraitDefs.List do
	table.insert(allTraits, { Id = def.Id, Tag = "NEW", Rank = table.find(TraitDefs.Rarities, def.Rarity) or 9, Order = i })
end
table.sort(allTraits, function(x, y) -- rarity order (Secret last), the config order within a rarity
	if x.Rank ~= y.Rank then
		return x.Rank < y.Rank
	end
	return x.Order < y.Order
end)

local function enemies(list: { { string } }, tag: string?)
	local out = {}
	for _, e in list do
		table.insert(out, { Id = e[1], Tone = e[2], Tag = tag })
	end
	return out
end

return table.freeze({
	{
		Name = "BETA v0.05",
		Date = "Dec 13, 2026",
		Title = "Traits & Frost Peaks",
		Banner = "BannerFrost",
		Sections = {
			{ Kind = "Traits", Title = "NEW Trait Rerolls", Desc = "Pick any die you own and reroll its trait with Trait Crystals.", Items = allTraits },
			{ Kind = "Enemies", Title = "Frost Peaks", Desc = "A new snowy world with its own enemies and three new bosses.", Items = enemies({
				{ "SnowSlime", "Normal" },
				{ "FrostBandit", "Fast" },
				{ "GlacierGuard", "Elite" },
				{ "AvalancheKing", "Boss" },
				{ "BlizzardShaman", "Boss" },
				{ "IceDragon", "Boss" },
			}, "NEW") },
			{ Kind = "Weapons", Title = "NEW Weapons", Desc = "Equip a weapon in the Bag (Items > Weapons) and swing it at enemies yourself during a match.", Items = {
				{ Kind = "Weapon", Id = "WoodenBat", Label = "Wooden Bat", Rarity = "Common", Text = "NEW" },
				{ Kind = "Weapon", Id = "Icicle", Label = "Icicle", Rarity = "Rare", Text = "NEW" },
			} },
			{
				Kind = "Text",
				Title = "NEW 2x Speed",
				Desc = "Tap the speed button at the top of a match to vote for 2x speed. It runs once everyone in the match agrees, and your first game hints at it.",
			},
			{
				Kind = "Text",
				Title = "NEW Guidebook",
				Desc = "A step-by-step tour for new players, with a reward for every step.",
			},
			{ Kind = "Codes", Title = "Codes", Items = {
				{ Code = "FROST", Rewards = {
					{ Kind = "Coin", Text = "5000" },
					{ Kind = "Gem", Text = "3000" },
					{ Kind = "TraitCrystal", Text = "15" },
					{ Kind = "Item", Id = "TabletRare", Text = "x5" },
					{ Kind = "Item", Id = "TabletEpic", Text = "x3" },
					{ Kind = "Item", Id = "TabletLegendary", Text = "x1" },
				} },
			} },
		},
	},
	{
		Name = "BETA RELEASE",
		Date = "Dec 6, 2026",
		Title = "The first release",
		Banner = "BannerDice",
		Sections = {
			{ Kind = "Dice", Title = "Dice", Desc = "Every die at launch, from Common to Secret. Roll for them, merge them in matches and upgrade them with copies.", Items = betaDice },
			{ Kind = "Enemies", Title = "Dice Kingdom", Desc = "The first world, with its own enemies and three bosses.", Items = enemies({
				{ "Grunt", "Normal" },
				{ "Runner", "Fast" },
				{ "Brute", "Elite" },
				{ "GoblinKing", "Boss" },
				{ "CursedKing", "Boss" },
				{ "CourtJester", "Boss" },
			}, "NEW") },
			{
				Kind = "Text",
				Title = "Co-op",
				Desc = "Play solo or team up with a friend in two-player co-op matches.",
			},
			{
				Kind = "Text",
				Title = "Ranked Duels",
				Desc = "Take on another player 1v1 and climb the ranks with your Dice Rating.",
			},
			{
				Kind = "Text",
				Title = "Quests & Rewards",
				Desc = "Daily rewards, quests, milestones and the Shop to keep you collecting.",
			},
			{ Kind = "Codes", Title = "Codes", Items = {
				{ Code = "BETA", Rewards = {
					{ Kind = "Coin", Text = "1500" },
					{ Kind = "Gem", Text = "1000" },
					{ Kind = "Item", Id = "TabletCommon", Text = "x10" },
					{ Kind = "Item", Id = "TabletRare", Text = "x5" },
					{ Kind = "Item", Id = "TabletEpic", Text = "x2" },
					{ Kind = "Item", Id = "TabletLegendary", Text = "x1" },
				} },
				{ Code = "RELEASE", Rewards = {
					{ Kind = "Coin", Text = "2000" },
					{ Kind = "Gem", Text = "1500" },
					{ Kind = "TraitCrystal", Text = "5" },
				} },
			} },
		},
	},
})
