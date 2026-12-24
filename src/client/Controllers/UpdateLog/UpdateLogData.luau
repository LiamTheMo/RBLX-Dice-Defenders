-- Update log content, newest first. Edit this list to add a release; the menu draws whatever is here.
-- Release: { Name, Date ("" = not announced yet), Title, Banner = a Play menu banner sprite name, Sections,
--   Lock = a Shared/FeatureLocks name? (while it is locked only admins see the release) }.
-- Section kinds: "Dice" / "Traits" / "Items" / "Enemies" draw cells, "Notes" draws bullet lines.
--   Dice    { Id = "R06", Tag = "NEW" | "BUFF" | "NERF" }
--   Traits  { Id = "Sharp3", Tag = "NEW" }            (TraitDefs ids)
--   Items   { Kind = "Gem" | "Coin" | "TraitCrystal" | "Item" | "RandomDie", Id?, Text = "x10", Label? }
--   Enemies { Id = "SnowSlime", Tone = "Normal" | "Fast" | "Elite" | "Boss" }   (Display.Enemies ids)
--   Weapons { Kind = "Weapon", Id = "Icicle", Label = "Icicle", Rarity = "Rare", Text = "NEW" }
--   Codes   { Code = "LEVELING", Rewards = { chips as Items } }   (display copies of server/Config/Codes)
--   Text    (no cells: just Desc)
--   Notes   "plain line"
-- Any section may carry Desc = one paragraph shown under its heading, and Banner = a picture above it (a banner sprite name).
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 }
-- Dice of the Cursed School update: listed in their own release, not in the beta's.
local raidDice = {
	{ Id = "L09", Name = "Gavel", Tag = "NEW" },
	{ Id = "L10", Name = "Massfall", Tag = "NEW" },
	{ Id = "L11", Name = "Framelock", Tag = "NEW" },
	{ Id = "M07", Name = "Nullblade", Tag = "NEW" },
	{ Id = "M08", Name = "Maelstrom", Tag = "NEW" },
	{ Id = "S05", Name = "Soulbound", Tag = "NEW" },
}
local isNew = {}
for _, d in raidDice do
	isNew[d.Id] = true
end
local betaDice = {}
for id in Display.Dice do
	if isNew[id] then
		continue
	end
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
local function enemySection(world, roles)
	local items = {}
	for _, role in roles or Worlds.Roles do
		for _, v in world.ByRole[role] or {} do
			table.insert(items, { Id = v.Model, Name = v.Name, Tone = ROLE_TONE[role], Tag = "NEW" })
		end
	end
	return { Kind = "Enemies", Title = `{world.Name} enemies`, Items = items }
end
local spiralEnemies = enemySection(Worlds.Info[3], { "Grunt", "Runner", "Brute" }) -- its bosses are in `bosses`
spiralEnemies.Title, spiralEnemies.Desc = "New Spiral Town enemies", "The town's normal, fast and elite enemies have new models, and the normal ones are bigger."
-- Every boss of the worlds players can enter, for a release that changed them all (World 4 lists its own).
local bosses = {}
for w = 1, 3 do
	for _, v in Worlds.Info[w].ByRole.Boss do
		table.insert(bosses, { Id = v.Model, Name = v.Name, Tone = "Boss", Tag = "NEW" })
	end
end
local worldLines = {}
for _, w in Worlds.Info do
	table.insert(worldLines, `{w.Name}: {w.Intro}`)
end

return table.freeze({
	{
		Name = "BETA v0.03",
		Lock = "UpdateLog03",
		Date = "Dec 23, 2026",
		Title = "Cursed School",
		Banner = "BannerSchool",
		Sections = {
			{ Kind = "Text", Title = "Cursed School", Desc = "A new event map. The barrier is failing: hold the school through six stages, Infinite and three Ranger levels, for the most Gold per wave of any map." },
			enemySection(Worlds.Info[4]),
			{
				Kind = "Enemies",
				Title = "Raids",
				Desc = "A new Co-op mode for two players. Fight through the burning streets of Shibuya, where the Hex Emperor returns every five waves, each time stronger. A die left in fire loses a pip, so merge on that cell to put it out. You have three lives, and your first clear each week pays the most.",
				Items = { { Id = "HexEmperor", Name = "Hex Emperor", Tone = "Boss", Tag = "NEW" } },
			},
			{
				Kind = "Dice",
				Title = "Six new dice",
				Desc = "Gavel, Massfall, Nullblade and the Secret Soulbound only drop from the Hex Emperor raid. Framelock and Maelstrom join the rolls. Soulbound can be cast from pip 1.",
				Items = raidDice,
			},
			{
				Kind = "Text",
				Title = "Ruinshrine's second evolution",
				Desc = "It now needs the Emperor's Heart from the raid, and it is much stronger.",
			},
			{
				Kind = "Notes",
				Title = "New reward shows",
				Desc = "Every reward now gets its own moment on screen.",
				Items = {
					"Rewards slam in one at a time, count up, then fly into your bag. Rarer ones hit harder.",
					"CLAIM ALL in the Quests menu now pays everything in one big show.",
					"The end-of-run screen was rebuilt, with your mode, map and stage on it.",
				},
			},
			{
				Kind = "Notes",
				Title = "28-day Daily rewards",
				Desc = "The Daily calendar is now 28 days long, and you can scroll ahead to see what is coming.",
				Items = {
					"Every seventh day is a milestone with much bigger rewards.",
					"A missed day only waits for you. Nothing is lost.",
				},
			},
			{
				Kind = "Items",
				Title = "Potions you can keep",
				Desc = "Roll and Shard Potions now go into your Consumables and wait there until you use them. Each one adds 30 minutes.",
				Items = {
					{ Kind = "Item", Id = "PotionRoll", Label = "Roll", Rarity = "Rare", Text = "NEW" },
					{ Kind = "Item", Id = "PotionShard", Label = "Shard", Rarity = "Rare", Text = "NEW" },
				},
			},
			{
				Kind = "Notes",
				Title = "Quests revamped",
				Desc = "New quests, better rewards and more ways to earn them.",
				Items = {
					"Six daily and six weekly quests, picked from a much bigger list.",
					"Quests now cover the whole game: stages, Infinite, Challenges, Ranger, rolling, trait rerolls, upgrades, merges and summons.",
					"Finish any four daily or weekly quests to open that day's or week's chest.",
					"New Endless quests start again every time you claim them.",
				},
			},
			{
				Kind = "Notes",
				Title = "New settings menu",
				Desc = "Rebuilt with four tabs: Gameplay, Graphics, Audio and Social.",
				Items = {
					"Performance Mode removes map textures and heavy effects for smoother play on weaker phones.",
					"Choose your UI size, damage numbers, health bars, shadows, screen shake and more.",
					"Separate volumes for music, sound effects, menus and ambience.",
					"Choose who can invite you to Co-op, and hide your profile if you like.",
					"Auto Roll now plays the roll animation unless Skip Roll Animation is on.",
				},
			},
			{
				Kind = "Enemies",
				Title = "New boss visuals",
				Desc = "Every boss has new attack effects and animations.",
				Items = bosses,
			},
			{
				Kind = "Notes",
				Title = "Boss fights",
				Items = {
					"Every boss uses its first ability 3 seconds after it appears.",
					"Break the things bosses leave behind, like egg sacs, cocoons and snares, with your weapon to stop them early. Most of them hurt the boss too.",
					"A number above each one shows how many hits it still needs.",
				},
			},
			spiralEnemies,
			{
				Kind = "Notes",
				Title = "New dice visuals",
				Desc = `All {#betaDice} dice have new ability effects.`,
				Items = {
					"Mauler, one of your first dice, has an ability you can tap from pip 1: it smashes and stuns the three front enemies.",
				},
			},
			{
				Kind = "Notes",
				Title = "Story, Challenges and Ranger",
				Items = {
					"Challenges can be played in Co-op.",
					"The Co-op buttons show the 15% extra Gems you get for playing with a friend.",
					"Challenges and Ranger levels are harder: their difficulty now adds to the map's own.",
					"Rift Dungeon and Infinite Rooms are easier, so each map leads into the next.",
					"Infinite Rooms and Spiral Town pay more Gold and Gems for every wave.",
					"Your first win on Rift Dungeon stage 1 also gives you a random Epic die.",
					"Stages show how many waves are left and which map you are on.",
				},
			},
			{
				Kind = "Notes",
				Title = "Evolution",
				Items = {
					"Dice no longer need a level to evolve.",
					"A die's evolution item now drops from the Ranger levels of its own map, at every level. Higher levels have better odds.",
					"A map's Ranger levels open once you have cleared its Story stages.",
				},
			},
			{
				Kind = "Notes",
				Title = "Guidebook and first runs",
				Items = {
					"The Guidebook starts with playing a game, and no longer pushes you into the next step.",
					"Finishing Chapter II now gives a random Legendary die, 2,000 Gems, 5,000 Gold and 20 Trait Crystals.",
					"A finger shows new players which two dice to merge.",
				},
			},
			{
				Kind = "Notes",
				Title = "Menus and lobby",
				Items = {
					"Picking a die or a Co-op partner now opens inside the menu instead of a pop-up.",
					"On phones, the dash button sits right beside the jump button.",
					"The player list shows where everyone is, including players in a match.",
					"Spiral Town has its own leaderboard.",
					"Top Waves seasons now last 30 days, with a countdown over the reward chest and much bigger placement rewards.",
					"Dashing no longer leaves you stuck inside walls and props.",
					"Secret dice announcements name the player who rolled them.",
					"New icons for random dice, the Starter Pack and the Mythic Bundle.",
				},
			},
			{
				Kind = "Notes",
				Title = "3x Speed pass",
				Desc = "A new pass that adds a 3x button to your matches.",
				Items = {
					"In Co-op, you get 3x as long as your partner picks 2x or faster.",
				},
			},
			{
				Kind = "Notes",
				Title = "Shop changes",
				Items = {
					"Every Gem pack costs about 75% less.",
					"You can now buy the Mythic Bundle up to 3 times.",
					"The Auto Roll pass now costs 99 Robux, down from 199.",
				},
			},
			{
				Kind = "Dice",
				Title = "Mythic and Secret buffs",
				Desc = "Every Mythic die now has more base damage than any Legendary, and every Secret has more than any Mythic. Ruinshrine now puts more of its damage on its main target.",
				Items = {
					{ Id = "M01", Name = "Dreadwing", Tag = "BUFF" },
					{ Id = "M02", Name = "Solstice", Tag = "BUFF" },
					{ Id = "M03", Name = "Hellrush", Tag = "BUFF" },
					{ Id = "M04", Name = "Twin Void", Tag = "BUFF" },
					{ Id = "M05", Name = "Joker", Tag = "BUFF" },
					{ Id = "M06", Name = "Growth", Tag = "BUFF" },
					{ Id = "S01", Name = "Abductor", Tag = "BUFF" },
					{ Id = "S02", Name = "Ruinshrine", Tag = "BUFF" },
					{ Id = "S03", Name = "Revenant", Tag = "BUFF" },
					{ Id = "S04", Name = "Sanguine", Tag = "BUFF" },
				},
			},
			{
				Kind = "Notes",
				Title = "Fixes",
				Items = {
					"1v1 matches wait until both players have loaded in.",
					"Matching dice no longer refuse to merge.",
					"Enemies can no longer be held in place forever.",
					"Sounds that sometimes did not play now do.",
				},
			},
		},
	},
	{
		Name = "BETA v0.02",
		Date = "Dec 22, 2026",
		Title = "Spiral Town",
		Banner = "BannerMagma",
		Sections = {
			{ Kind = "Text", Title = "Spiral Town", Desc = "The third Story map is open. Something strange hums under the town tonight: spirits, visitors and three new bosses wait on six stages and Infinite." },
			enemySection(Worlds.Info[3]),
			{
				Kind = "Notes",
				Title = "New lobby",
				Banner = "BannerLobby",
				Desc = "The lobby was rebuilt from the ground up.",
				Items = {
					"A bigger island with new Play, Roll, Trait and Evolution stations.",
					"New roll cutscenes, with a special one for Secret dice.",
					"New shows when you reroll a trait or evolve a die.",
				},
			},
			{
				Kind = "Dice",
				Title = "Two new Mythic dice",
				Desc = "Joker turns into any die you drag it onto, as long as both show the same pips, and both dice stay. Growth gains a pip every 30 seconds and becomes a random die from your deck.",
				Items = { { Id = "M05", Name = "Joker", Tag = "NEW" }, { Id = "M06", Name = "Growth", Tag = "NEW" } },
			},
			{ Kind = "Text", Title = "Evolution", Desc = "Evolution is here. Take a Legendary, Mythic or Secret die of any level to the Evolver, pay with Essence, its own item and Gold, and it gets a big damage and speed boost plus new abilities. Mythic and Secret dice evolve twice." },
			{
				Kind = "Items",
				Title = "Essence",
				Desc = "Seven essence stones, dropped only by Challenges. Every evolution needs Violet, and every die needs its own mix of the others.",
				Items = {
					{ Kind = "Item", Id = "EssenceViolet", Label = "Violet", Rarity = "Epic", Text = "NEW" },
					{ Kind = "Item", Id = "EssenceAmber", Label = "Amber", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "EssenceAzure", Label = "Azure", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "EssenceJade", Label = "Jade", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "EssenceCrimson", Label = "Crimson", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "EssencePearl", Label = "Pearl", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "EssencePrismatic", Label = "Prismatic", Rarity = "Mythic", Text = "NEW" },
				},
			},
			{
				Kind = "Items",
				Title = "Evolution items",
				Desc = "Every die that can evolve has its own item, dropped only by Ranger levels.",
				Items = {
					{ Kind = "Item", Id = "RelicL01", Label = "Ant King's Jaw", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL02", Label = "Orc Shaman Tusk", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL03", Label = "Six-Eyed Moon", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL04", Label = "Dream Ticket", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL05", Label = "Kaiju Reactor", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL06", Label = "Stray Soul", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL07", Label = "Prison Eye", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL08", Label = "Adapting Wheel", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM01", Label = "Dragon's Wrath", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM02", Label = "Sun Earrings", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM03", Label = "Turbo Mask", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM04", Label = "Void Blindfold", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM05", Label = "Wild Card", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM06", Label = "World Seed", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicS01", Label = "Saucer Beacon", Rarity = "Secret", Text = "NEW" },
					{ Kind = "Item", Id = "RelicS02", Label = "Cursed Finger", Rarity = "Secret", Text = "NEW" },
					{ Kind = "Item", Id = "RelicS03", Label = "Shadow Crown", Rarity = "Secret", Text = "NEW" },
					{ Kind = "Item", Id = "RelicS04", Label = "Knight's Plume", Rarity = "Secret", Text = "NEW" },
				},
			},
			{
				Kind = "Notes",
				Title = "Challenges",
				Desc = "Harder runs on Story maps with better pay.",
				Items = {
					"One Half-Hourly, three Daily and one Weekly challenge, all to wave 30.",
					"Each one picks a random Story map and a twist: faster enemies, bigger swarms, iron bosses, no high merges or fewer lives.",
					"The harder the challenge, the more Essence it drops.",
				},
			},
			{
				Kind = "Notes",
				Title = "Ranger",
				Desc = "Hunt the items your dice need to evolve.",
				Items = {
					"Three levels on every Story map, each tougher than the last.",
					"Clear a map to open its first Ranger level.",
					"Each map drops the items of its own dice, with a better chance on higher levels.",
				},
			},
			{
				Kind = "Dice",
				Title = "Matching pairs",
				Desc = "Merging two of these in Solo or Co-op now does something extra. Shapeling copies its strongest neighbour, Mender gives a die a free pip, Swarmer hatches a copy at pip 3 and Ardent blasts every enemy in reach.",
				Items = {
					{ Id = "C15", Name = "Shapeling", Tag = "BUFF" },
					{ Id = "C19", Name = "Mender", Tag = "BUFF" },
					{ Id = "R03", Name = "Swarmer", Tag = "BUFF" },
					{ Id = "E04", Name = "Ardent", Tag = "BUFF" },
				},
			},
			{
				Kind = "Notes",
				Title = "Maps and sound",
				Items = {
					"Rift Dungeon and Infinite Rooms were rebuilt from the ground up.",
					"New music, menu sounds, weapon sounds and combat sounds for every die.",
					"New dice animations and ability effects, and new looks for boss attacks.",
				},
			},
			{
				Kind = "Notes",
				Title = "Menus",
				Items = {
					"New Play menu: pick a mode, then a map.",
					"Click or tap another player to see their profile and top dice.",
					"Animated titles, and a new Evolve menu.",
					"The Guidebook has chapter tabs, and the Chapter I reward can always be claimed.",
					"The Guidebook and first match give clearer directions on phones and PC.",
					"Dice that follow you in the lobby show their trait. The new Display All pass shows all 5 instead of 3.",
				},
			},
			{
				Kind = "Notes",
				Title = "Balance and economy",
				Items = {
					"Daily rewards give far more Trait Crystals, up to 50 on day 7.",
					"Trait Crystal packs cost a third less.",
					"Story maps are longer: Rift Dungeon ends at waves 10 to 30, later maps at wave 30.",
					"Levels 3 and up need more copies. Dice you already levelled keep their level.",
					"Umbra now copies two pips less than the highest die on your board.",
					"Abductor can pull the same enemy back only once every 3 seconds.",
					"Revenant and Sanguine fight harder while both are on your board, from 3 pips.",
				},
			},
			{
				Kind = "Notes",
				Title = "Fixes",
				Items = {
					"The 2x speed tip no longer stops new players from summoning.",
					"Daily quests never ask for a mode that is not open.",
					"Effects on enemies no longer vanish after a target dies.",
				},
			},
			{
				Kind = "Codes",
				Title = "Codes",
				Items = {
					{
						Code = "10CCU",
						Rewards = {
							{ Kind = "Coin", Text = "15000" },
							{ Kind = "Gem", Text = "7500" },
							{ Kind = "TraitCrystal", Text = "40" },
							{ Kind = "Item", Id = "TabletLegendary", Text = "x3" },
							{ Kind = "Item", Id = "TabletMythic", Text = "x2" },
						},
					},
					{
						Code = "LOBBYREVAMP",
						Rewards = {
							{ Kind = "Coin", Text = "2500" },
							{ Kind = "Gem", Text = "5000" },
							{ Kind = "TraitCrystal", Text = "10" },
						},
					},
					{
						Code = "SPIRAL",
						Rewards = {
							{ Kind = "Coin", Text = "5000" },
							{ Kind = "Gem", Text = "2500" },
							{ Kind = "TraitCrystal", Text = "30" },
							{ Kind = "Item", Id = "TabletLegendary", Text = "x2" },
							{ Kind = "Item", Id = "TabletMythic", Text = "x1" },
						},
					},
				},
			},
		},
	},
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
