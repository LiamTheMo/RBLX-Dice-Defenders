-- Update log content, newest first. Edit this list to add a release; the menu draws whatever is here.
-- Release: { Name, Date, Title, Banner = a Play menu banner sprite name, Sections }.
-- Section kinds: "Dice" / "Traits" / "Items" / "Enemies" draw cells, "Notes" draws bullet lines.
--   Dice    { Id = "R06", Tag = "NEW" | "BUFF" | "NERF" }
--   Traits  { Id = "Sharp3", Tag = "NEW" }            (TraitDefs ids)
--   Items   { Kind = "Gem" | "Coin" | "TraitCrystal" | "Item" | "RandomDie", Id?, Text = "x10", Label? }
--   Enemies { Id = "SnowSlime", Tone = "Normal" | "Fast" | "Elite" | "Boss" }   (Display.Enemies ids)
--   Weapons { Kind = "Weapon", Id = "Icicle", Label = "Icicle", Rarity = "Rare", Text = "NEW" }
--   Codes   { Code = "LEVELING", Rewards = { chips as Items } }   (display copies of server/Config/Codes)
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

local Worlds = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Worlds"))
local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))
local allTraits = {}
for i, def in TraitDefs.List do
	table.insert(
		allTraits,
		{ Id = def.Id, Tag = "NEW", Rank = table.find(TraitDefs.Rarities, def.Rarity) or 9, Order = i }
	)
end
table.sort(allTraits, function(x, y) -- rarity order (Secret last), the config order within a rarity
	if x.Rank ~= y.Rank then
		return x.Rank < y.Rank
	end
	return x.Order < y.Order
end)

-- One line per world: its name and intro, and one line per enemy role listing that world's looks (read from Shared/Worlds, so the
-- list never drifts from the game).
local ROLE_TONE = { Grunt = "Normal", Runner = "Fast", Brute = "Elite", Boss = "Boss" }
local function enemySection(world)
	local items = {}
	for _, role in Worlds.Roles do
		for _, v in world.ByRole[role] or {} do
			table.insert(items, { Id = v.Model, Name = v.Name, Tone = ROLE_TONE[role], Tag = "NEW" })
		end
	end
	return { Kind = "Enemies", Title = `{world.Name} enemies`, Items = items }
end
local worldLines = {}
for _, w in Worlds.Info do
	table.insert(worldLines, `{w.Name}: {w.Intro}`)
end

return table.freeze({
	{
		Name = "BETA v0.01",
		Date = "Dec 20, 2026",
		Title = "Infinite Rooms",
		Banner = "BannerFrost",
		Sections = {
			{ Kind = "Text", Title = "Infinite Rooms", Desc = "Enter World 2 and face a new roster of enemies and bosses." },
			enemySection(Worlds.Info[2]),
			{ Kind = "Codes", Title = "Codes", Items = {
				{ Code = "SLAYER", Rewards = {
					{ Kind = "Coin", Text = "5000" }, { Kind = "Gem", Text = "5000" },
					{ Kind = "TraitCrystal", Text = "25" },
				} },
			} },
		},
	},
	{
		Name = "BETA RELEASE",
		Date = "Dec 15, 2026",
		Title = "The full beta",
		Banner = "BannerDice",
		Sections = {
			{
				Kind = "Notes",
				Title = "Quests reworked",
				Desc = "Quests now follow your dice.",
				Items = {
					"Story quests are gone. The Quests menu has Daily, Weekly, Dice and Event tabs.",
					"Daily: 4 new quests every day plus a Daily Chest. Weekly: 3 a week plus a Weekly Chest.",
					"Dice tab: every die you own has its own quests (kills, pips, level, evolve) with gem, crystal and copy rewards.",
					"A run counts for quests from wave 5 with 8 summons and a merge.",
					"Guidebook II follows the first Guidebook.",
				},
			},
			{
				Kind = "Notes",
				Title = "Story",
				Desc = "Four anime-inspired Story maps, each with six stages and a never-ending Infinite mode once you clear them.",
				Items = worldLines,
			},
			{
				Kind = "Dice",
				Title = "Dice",
				Desc = "Every die, from Common to Secret. Roll for them, merge them in matches and upgrade them with copies. Each die has new abilities at pips 3, 5 and 7.",
				Items = betaDice,
			},
			{
				Kind = "Text",
				Title = "Pip abilities",
				Desc = "Merge dice up to pip 7. Pips 1-2 are the base attack, pips 3-4 unlock a new ability, pips 5-6 add a passive or a second ability, and pip 7 powers up everything the die has.",
			},
			{
				Kind = "Text",
				Title = "Evolution",
				Desc = "Take a Legendary, Mythic or Secret die at its top level to the Evolver in the lobby. An evolved die changes its whole moveset, its attack, abilities and look.",
			},
			{
				Kind = "Text",
				Title = "Masteries",
				Desc = "Spend spare copies of a maxed die on masteries for permanent bonuses.",
			},
			{
				Kind = "Text",
				Title = "Tap to cast",
				Desc = "Dice with an ultimate get a button on your deck. Tap it to cast, or switch on Auto Ultimate in Settings.",
			},
			enemySection(Worlds.Info[1]),
			{
				Kind = "Text",
				Title = "Boss fights",
				Desc = "Bosses change abilities as their health drops, and some summon objects. Run over and swing at them to break them in time and cancel the attack.",
			},
			{
				Kind = "Traits",
				Title = "Trait Rerolls",
				Desc = "Pick any die you own and reroll its trait with Trait Crystals.",
				Items = allTraits,
			},
			{
				Kind = "Weapons",
				Title = "Weapons",
				Desc = "Equip a weapon in the Bag (Items > Weapons) and swing it at enemies yourself during a match.",
				Items = {
					{ Kind = "Weapon", Id = "WoodenBat", Label = "Wooden Bat", Rarity = "Common", Text = "NEW" },
					{ Kind = "Weapon", Id = "Icicle", Label = "Icicle", Rarity = "Rare", Text = "NEW" },
				},
			},
			{
				Kind = "Text",
				Title = "Stages",
				Desc = "Every Story map has six stages with growing waves and rewards. Clear them all to unlock Infinite mode.",
			},
			{
				Kind = "Text",
				Title = "Co-op",
				Desc = "Team up with a friend in two-player co-op. Your lanes join before the exit, wave progress and lives are shared, and you can invite a friend or find a random partner.",
			},
			{
				Kind = "Text",
				Title = "Ranked 1v1 Duels",
				Desc = "Take on another player in a 1v1 duel with identical enemies on matching lanes. Climb the ranks with your Dice Rating.",
			},
			{
				Kind = "Text",
				Title = "Quests & Rewards",
				Desc = "Daily rewards, quests, milestones, leaderboard rewards and the Shop to keep you collecting.",
			},
			{
				Kind = "Text",
				Title = "Shards & Rolling",
				Desc = "Roll for dice, and use Shards to pick the die you want from a rarity.",
			},
			{
				Kind = "Text",
				Title = "2x Speed & Guidebook",
				Desc = "Vote for 2x speed in a match. The Guidebook walks new players through the game with a reward for every step.",
			},
			{
				Kind = "Codes",
				Title = "Codes",
				Items = {
					{
						Code = "BETA",
						Rewards = {
							{ Kind = "Coin", Text = "1500" },
							{ Kind = "Gem", Text = "1000" },
							{ Kind = "Item", Id = "TabletCommon", Text = "x10" },
							{ Kind = "Item", Id = "TabletRare", Text = "x5" },
							{ Kind = "Item", Id = "TabletEpic", Text = "x2" },
							{ Kind = "Item", Id = "TabletLegendary", Text = "x1" },
						},
					},
					{
						Code = "RELEASE",
						Rewards = {
							{ Kind = "Coin", Text = "2000" },
							{ Kind = "Gem", Text = "1500" },
							{ Kind = "TraitCrystal", Text = "5" },
						},
					},
					{
						Code = "LEVELING",
						Rewards = {
							{ Kind = "Coin", Text = "5000" },
							{ Kind = "Gem", Text = "3000" },
							{ Kind = "TraitCrystal", Text = "15" },
							{ Kind = "Item", Id = "TabletRare", Text = "x5" },
							{ Kind = "Item", Id = "TabletEpic", Text = "x3" },
							{ Kind = "Item", Id = "TabletLegendary", Text = "x1" },
						},
					},
				},
			},
		},
	},
})
