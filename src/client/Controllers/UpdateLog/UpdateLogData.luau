-- Update log content, newest first. Edit this list to add a release; the menu draws whatever is here.
-- Release: { Name, Date ("" = not announced yet), Title, Banner = a Play menu banner sprite name, Sections }.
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

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Exclusive = 6, Secret = 7 }
-- Dice of the Cursed School update: listed in their own release, not in the beta's.
local raidDice = {
	{ Id = "L09", Name = "Hagurama", Tag = "NEW" },
	{ Id = "L10", Name = "Tsakuma", Tag = "NEW" },
	{ Id = "L11", Name = "Neoyo", Tag = "NEW" },
	{ Id = "L12", Name = "Mechumaro", Tag = "NEW" },
	{ Id = "L13", Name = "Dogan", Tag = "NEW" },
	{ Id = "M07", Name = "Tajii", Tag = "NEW" },
	{ Id = "M08", Name = "Gatoh", Tag = "NEW" },
	{ Id = "M09", Name = "Nonamin", Tag = "NEW" },
	{ Id = "S05", Name = "Yotta", Tag = "NEW" },
	{ Id = "S06", Name = "Jagu", Tag = "NEW" },
	{ Id = "S07", Name = "True Mohido", Tag = "NEW" },
}
local function dice(ids)
	local list = {}
	for id in string.gmatch(ids, "%S+") do
		table.insert(list, { Id = id, Name = Display.Dice[id].Name, Tag = "NEW" })
	end
	return list
end
local urukBanner = dice("S08 M10 M11 L14 L15 E13 E14 R17 R18 C21 C22")
local urukDrops = dice("S10 S11 S09")
local urukPass = dice("S12")
local isNew = {}
for _, list in { raidDice, urukBanner, urukDrops, urukPass } do
	for _, d in list do
		isNew[d.Id] = true
	end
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
spiralEnemies.Banner = "BannerMagma"
spiralEnemies.Title, spiralEnemies.Desc =
	"New Spiral Town enemies",
	"The town's normal, fast and elite enemies have new models, and the normal ones are bigger."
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

local function raidBosses(...)
	local list = {}
	for _, id in { ... } do
		table.insert(list, { Id = id, Name = Display.Enemies[id].Name, Tone = "Boss", Tag = "NEW" })
	end
	return list
end

return table.freeze({
	{
		Name = "FULL RELEASE",
		Date = "Dec 30, 2026",
		Title = "Legends of Uruk",
		Banner = "BannerUruk",
		Sections = {
			{
				Kind = "Text",
				Title = "Legends of Uruk",
				Desc = "A new event about the oldest city in the world. It brings Odyssey, a new mode where your board travels, a pass with 50 levels and 15 new dice.\nThe beta is over: this is the full release. Thank you for playing it with me!",
			},
			{
				Kind = "Notes",
				Title = "New mode: Odyssey",
				Items = {
					"Walk over the new bridge in the lobby to the Odyssey island, or open ODYSSEY in the Play menu.",
					"Everyone can play it from level 1, alone or in Co-op. The event lends you five dice, so your own deck does not matter.",
					"Only event dice may replace the lent ones. Equip one and it fights for you with its own level, trait and evolution.",
					"There are two journeys with three stages each. Clear a stage to open the next one.",
				},
			},
			{
				Kind = "Enemies",
				Title = "Odyssey: Walls of Uruk",
				Banner = "BannerWalls",
				Desc = "Your board is a war wagon that rolls to the city. When a boss phase ends, you ride on to the next stop, and every stop has other roads.",
				Items = raidBosses("CedarKeeper", "ScorpionGuard", "HeavenBull", "Enkidu", "Ishtar", "Gilgamesh"),
			},
			{
				Kind = "Notes",
				Title = "How to beat Walls of Uruk",
				Items = {
					"Only the dice beside the boss can hit it. The gold squares show which ones.",
					"When the boss changes roads, the next road flashes red. Move your best dice there in time.",
					"Press TURN to swing your whole board around.",
					"On every ride you pick one of three cards. They last for the whole journey.",
				},
			},
			{
				Kind = "Enemies",
				Title = "Odyssey: The Black Flood",
				Banner = "BannerFlood",
				Desc = "Your board is a barge that sinks from gate to gate under the earth, while black water climbs over your dice.",
				Items = raidBosses("BlackFerryman", "IshtarDrowned", "GilgameshDrowned", "Ereshkigal"),
			},
			{
				Kind = "Notes",
				Title = "How to beat The Black Flood",
				Items = {
					"Dice under water do not attack. Every merge pushes the water back.",
					"If the water covers the whole board, you lose a life.",
					"Every gate offers three deals. Each one takes something and gives something, so read before you pick.",
				},
			},
			{
				Kind = "Notes",
				Title = "Every boss plays a game of its own",
				Desc = "Win it and the boss is stunned: your dice deal double damage.",
				Items = {
					"Humbaba: lights land on your dice. Merge a die to put its light out.",
					"Gugalanna: he runs down a column. Put enough pips there to throw him back.",
					"Enkiru: clay animals jump from die to die. Empty the square they jump to and you catch them.",
					"Ashtara: the two dice under a pair of stars must have the same pips.",
					"King Gilga: a golden scale stands on your board. Put enough pips on both sides.",
					"Ereshka: put a strong die on each gate to open it. Open them all and the last die gains a pip.",
				},
			},
			{
				Kind = "Items",
				Title = "Lapis",
				Banner = "BannerLapis",
				Desc = "The event currency. Every Odyssey clear pays it. Stage 3 of The Black Flood pays this each time:",
				Items = {
					{ Kind = "Lapis", Text = "170-190" },
					{ Kind = "Gem", Text = "x600" },
				},
			},
			{
				Kind = "Dice",
				Title = "Roll at Ashtara's",
				Desc = "Ashtara stands on the Odyssey island and rolls the event dice. A roll costs 20 Lapis, and you get a Mythic within 300 rolls. King Gilga is the only Secret here.",
				Items = urukBanner,
			},
			{
				Kind = "Text",
				Title = "The Odyssey Shop",
				Desc = "King Gilga opens his treasury next to her. Spend Lapis on the evolution items of the event dice, on Prismatic Essence and on new offers every day.",
			},
			{
				Kind = "Dice",
				Title = "Three Secrets from Odyssey",
				Desc = "Enkiru drops in Walls of Uruk. Ereshka and Ashtara drop in The Black Flood. The chance is 0.3% on stage 2 and 1% on stage 3, on every clear.",
				Items = urukDrops,
			},
			{
				Kind = "Dice",
				Title = "Tiamat, the first Exclusive die",
				Desc = "Stronger than a Mythic. She waits at level 50 of the Odyssey Pass, and you get her for free.",
				Items = urukPass,
			},
			{
				Kind = "Notes",
				Title = "The Odyssey Pass",
				Items = {
					"50 levels of rewards. Every wave and every daily or weekly quest gives Pass XP. Longer modes give more, Odyssey the most.",
					"Premium adds a second reward to every level. Its last one is Tiamat's Shiny look.",
					"The pass ends on January 27.",
				},
			},
			{
				Kind = "Notes",
				Title = "Shiny dice",
				Items = {
					"Every die you roll or win has a 1% chance to be Shiny.",
					"You get the die and its Shiny card. While you own the card, you can turn the Shiny look on or off in the Dice menu.",
					"A Shiny die looks different and plays the same.",
				},
			},
			{
				Kind = "Notes",
				Title = "Trading",
				Desc = "Open the player list, select a player in your server and press TRADE. Both of you need level 10.",
				Items = {
					"Shiny cards of Mythic, Secret and Exclusive dice can be traded, up to four on each side.",
					"Your own dice, levels and traits are never part of a trade.",
					"Both press READY, then a countdown of 5 seconds runs. Any change stops it.",
				},
			},
			{
				Kind = "Notes",
				Title = "New Play page",
				Items = {
					"Play fills the whole screen now. Your team stands on the left, the modes are on the right, and a mode opens its stages in a window.",
					"Press the empty stand to invite a friend, then pick any stage: the game starts it for both of you.",
					"There is one START button now. Alone you play Solo, as a team you play Co-op.",
					"The leader starts the match. Your team stays together after a run.",
				},
			},
			{
				Kind = "Notes",
				Title = "Merge Streaks",
				Items = {
					"Merge five times quickly, each merge within 4 seconds of the last, and a giant die crashes down on every enemy.",
					"Dots above your board count your streak. It works in every mode except 1v1.",
				},
			},
			{
				Kind = "Notes",
				Title = "Rare dice",
				Items = {
					"Exclusive Shards: every cleared Odyssey stage has a 5% chance to drop one. Use it for one more copy of an Exclusive die you own.",
					"Every Mythic, Exclusive and Secret die and its Shiny card now has a number, such as #12. The number of a die is yours for good, the number of a card moves with it in a trade.",
					"You can see how many of the event dice exist. The other dice follow on January 6.",
				},
			},
			{
				Kind = "Notes",
				Title = "New menus",
				Items = {
					"Shop, Items, Roll, Index, Daily Rewards, Codes, Traits, Evolution and the match summary all have a new look.",
					"Select a player in the player list to open their profile, trade or invite them.",
				},
			},
			{
				Kind = "Notes",
				Title = "Shorter stages",
				Items = {
					"Stages 2 to 6 of World 1 now end at wave 15, and every stage of Worlds 2 to 4 at wave 20.",
					"The first clear still pays what it paid before.",
					"The first stages of both raids are much easier, so you can start raiding sooner.",
				},
			},
			{
				Kind = "Text",
				Title = "Four new cutscenes",
				Banner = "BannerSecrets",
				Desc = "Each new Secret has a film of its own that plays when you get it. Tap to skip it.",
			},
			{
				Kind = "Notes",
				Title = "Easier to read fights",
				Items = {
					"Far less text pops up when dice use their abilities.",
					"White numbers are hits, orange numbers are abilities, and gold numbers with a ! are crits.",
				},
			},
			{
				Kind = "Notes",
				Title = "Changes and fixes",
				Items = {
					"1v1: you and your opponent meet in a public server now, so you can both stay and play on after the match.",
					"New sounds for Ashtara's roll, the Secret cutscenes and the Merge Streak.",
					"In your very first run, the first wave waits until you have merged once.",
					"Quests are easier to read. Mastery and Achievements are gone.",
					"New VIP title for everyone who owns the VIP pass.",
					"Lapis from Odyssey is a random amount now, such as 40 to 60. The last stages pay less than before.",
					"Pass XP depends on the mode now: short Story stages give little, raids and Odyssey give a lot. You keep every level you have.",
					"In Odyssey the land appears before the boss does.",
					"The player list sits above the buttons.",
					"Clicking a player to see their profile works again after a match.",
				},
			},
			{
				Kind = "Codes",
				Title = "Codes",
				Items = {
					{
						Code = "ODYSSEY",
						Rewards = {
							{ Kind = "Coin", Text = "10000" },
							{ Kind = "Gem", Text = "5000" },
							{ Kind = "TraitCrystal", Text = "30" },
							{ Kind = "Item", Id = "TabletLegendary", Text = "x3" },
							{ Kind = "Item", Id = "TabletMythic", Text = "x1" },
							{ Kind = "Item", Id = "PotionRoll", Text = "x2" },
						},
					},
				},
			},
		},
	},
	{
		Name = "BETA v0.03",
		Date = "Dec 25, 2026",
		Title = "Cursed School",
		Banner = "BannerSchool",
		Sections = {
			{
				Kind = "Text",
				Title = "Cursed School",
				Desc = "A new event map. The barrier is failing: hold the school through six stages, Infinite and three Ranger levels, for the most Gold and Gems per wave of any map.",
			},
			enemySection(Worlds.Info[4]),
			{
				Kind = "Notes",
				Title = "Merging matters now",
				Desc = "Every die has a new, short kit: one hit, one skill and one merge ability. Select a die to see it at a glance.",
				Items = {
					"Every die does something when you merge it, like exploding, freezing the front enemy or speeding up your board.",
					"Many more dice hit groups: blasts, chains, piercing hits and attacks on every enemy. Look for the orange AOE tag.",
					"Higher pips are worth much more, and a merge never gives you a die of a lower rarity in Solo or Co-op.",
				},
			},
			{
				Kind = "Notes",
				Title = "Tougher enemies, closer fights",
				Items = {
					"Waves have half as many enemies, and each one is much tougher, so you can see who you are fighting.",
					"DANGER! The screen turns red when an enemy gets near your base, and shows you what can save you.",
					"Quests that count defeated enemies now need half as many.",
				},
			},
			{
				Kind = "Notes",
				Title = "Better with a friend",
				Items = {
					"New Duo Merge in Co-op: merge within 8 seconds of your friend to hit every enemy on the map.",
					"Two boards, shared fights and 15% more Gems. Lost a stage? Press BRING A FRIEND and try it together.",
				},
			},
			{
				Kind = "Text",
				Title = "New dice names",
				Desc = "All 77 dice have new names. Your dice, levels, traits and teams are exactly as you left them.",
			},
			{
				Kind = "Enemies",
				Title = "Raid: Shibuya",
				Banner = "BannerShibuya",
				Desc = "A new mode, alone or with a friend, any time you like. One long fight with the Hex Emperor in the burning streets of Shibuya. Drag your dice out of his red cuts, strike while he is stunned, and merge together to win each domain clash. Later the street burns too: merge on a burning cell to put it out, and watch for Cursed School bosses on the path. You have three lives.",
				Items = { { Id = "HexEmperor", Name = "Hex Emperor", Tone = "Boss", Tag = "NEW" } },
			},
			{
				Kind = "Enemies",
				Title = "Raid: The Culling",
				Banner = "BannerCulling",
				Desc = "Three bosses, one after another, inside a sealed colony, alone or with a friend. Each one plays a different game with you. Every round also has a score to reach before the clock runs out: win it and pick a rule card, miss it and you lose a life.",
				Items = {
					{ Id = "HighRoller", Name = "High Roller", Tone = "Boss", Tag = "NEW" },
					{ Id = "GrandMagistrate", Name = "Grand Magistrate", Tone = "Boss", Tag = "NEW" },
					{ Id = "StormSovereign", Name = "Storm Sovereign", Tone = "Boss", Tag = "NEW" },
				},
			},
			{
				Kind = "Notes",
				Title = "How to beat The Culling",
				Items = {
					"High Roller: drums land on your board and show pips. Put a die with the same pips on every drum. Drop a die on another one to swap them.",
					"Grand Magistrate: obey his laws, like no merging, no summoning or emptying a row. Break one and your best die loses a pip. Break them all and you lose a life.",
					"Storm Sovereign: he walks to your base. Link the two rods with a chain of dice to throw him back, or tap him until he is stunned.",
					"Win a boss's game and he is stunned: your dice deal double damage.",
				},
			},
			{
				Kind = "Notes",
				Title = "Raid stages and drops",
				Items = {
					"Each raid has three stages. Clear one to open the next, harder one.",
					"Legendary raid dice drop from the first stage, Mythics from the second and the Secret from the third.",
					"Every clear pays Raid Tokens and Gems, as often as you like.",
					"Shibuya pays 4, 7 or 10 Raid Tokens a clear. The Culling is harder and pays 8, 14 or 20.",
				},
			},
			{
				Kind = "Items",
				Title = "Best raid clear",
				Desc = "Every clear of The Culling's last stage pays all of this. Its dice also drop more often than Shibuya's.",
				Items = {
					{ Kind = "RaidToken", Text = "x20" },
					{ Kind = "Gem", Text = "x150" },
				},
			},
			{
				Kind = "Text",
				Title = "Raid Tokens",
				Desc = "A new currency. Raids pay them, and the Raid Shop takes them. Sokuno's second evolution now needs them too, and it is much stronger.",
			},
			{
				Kind = "Notes",
				Title = "Two new shops in the Market",
				Banner = "BannerLobby",
				Desc = "Two stalls in the lobby Market are open.",
				Items = {
					"Gold Shop: spend Gold on potions, essences, shards, Trait Crystals and Gems.",
					"Raid Shop: the Hex Emperor beside the raid portal takes Raid Tokens for everything raid dice need to evolve, as much as you like.",
					"It also has 10 Trait Crystals every day, and nine offers that change daily.",
					"Everything else has a daily limit and restocks each day.",
					"Each shop has a Deal of the Day at 25% off.",
				},
			},
			{
				Kind = "Notes",
				Title = "Two raid bundles",
				Desc = "New in the Shop, up to three of each.",
				Items = {
					"Shibuya Bundle: the Mythic die Nonamin, Gems, Trait Crystals, Raid Tokens, Hex Embers and Spotted Wraps.",
					"Culling Bundle: the Mythic die Tajii, Gems, Trait Crystals, Raid Tokens, Colony Seals and Broken Chain Links.",
				},
			},
			{
				Kind = "Codes",
				Title = "Codes",
				Items = {
					{
						Code = "CHRISTMAS",
						Rewards = {
							{ Kind = "Coin", Text = "25000" },
							{ Kind = "Gem", Text = "12500" },
							{ Kind = "TraitCrystal", Text = "60" },
							{ Kind = "RaidToken", Text = "25" },
							{ Kind = "Item", Id = "TabletLegendary", Text = "x5" },
							{ Kind = "Item", Id = "TabletMythic", Text = "x3" },
							{ Kind = "Item", Id = "PotionRoll", Text = "x4" },
						},
					},
					{
						Code = "RAIDS",
						Rewards = {
							{ Kind = "Coin", Text = "5000" },
							{ Kind = "Gem", Text = "2500" },
							{ Kind = "TraitCrystal", Text = "10" },
							{ Kind = "RaidToken", Text = "50" },
						},
					},
				},
			},
			{
				Kind = "Dice",
				Title = "Eleven new dice",
				Desc = "Mechumaro, Dogan, Nonamin and the Secret Jagu drop in the Shibuya raid. Hagurama, Tsakuma, Tajii and the Secret Yotta drop in The Culling. Neoyo and Gatoh join the rolls. The Secret True Mohido drops from Seam Shifter in Cursed School Infinite: merge other dice into it and it keeps their abilities. Yotta can be cast from pip 1.",
				Items = raidDice,
			},
			{
				Kind = "Dice",
				Title = "New decks to build",
				Desc = "Raid dice now power each other up. Nonamin and Jagu boost your whole board together, and so do Hagurama with Tsakuma and Mechumaro with Dogan. Yotta and Tajii boost each other. Tajii, Tsakuma and Mechumaro hit weakened enemies harder, and Dogan hits burning ones harder.",
				Items = {
					{ Id = "S05", Name = "Yotta", Tag = "NEW" },
					{ Id = "M07", Name = "Tajii", Tag = "NEW" },
					{ Id = "S06", Name = "Jagu", Tag = "NEW" },
					{ Id = "M09", Name = "Nonamin", Tag = "NEW" },
					{ Id = "L09", Name = "Hagurama", Tag = "NEW" },
					{ Id = "L10", Name = "Tsakuma", Tag = "NEW" },
					{ Id = "L12", Name = "Mechumaro", Tag = "NEW" },
					{ Id = "L13", Name = "Dogan", Tag = "NEW" },
				},
			},
			{
				Kind = "Items",
				Title = "New evolution items",
				Desc = "Every new die can evolve. All Shibuya dice need Hex Embers and all dice from The Culling need Colony Seals, on top of their own item. The Raid Shop sells all of these for Raid Tokens. Items of Neoyo, Gatoh and True Mohido drop from the Ranger levels of Cursed School.",
				Items = {
					{ Kind = "Item", Id = "HexEmber", Label = "Hex Ember", Rarity = "Epic", Text = "NEW" },
					{ Kind = "Item", Id = "ColonySeal", Label = "Colony Seal", Rarity = "Epic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL09", Label = "Judge's Gavel", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL10", Label = "Star Core", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL11", Label = "Last Film Reel", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL12", Label = "Puppet Core", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicL13", Label = "Leviathan Tooth", Rarity = "Legendary", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM07", Label = "Broken Chain Link", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM08", Label = "Spirit Orb", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicM09", Label = "Spotted Wrap", Rarity = "Mythic", Text = "NEW" },
					{ Kind = "Item", Id = "RelicS05", Label = "Promise Ring", Rarity = "Secret", Text = "NEW" },
					{ Kind = "Item", Id = "RelicS06", Label = "Molten Heartstone", Rarity = "Secret", Text = "NEW" },
					{ Kind = "Item", Id = "RelicS07", Label = "Threadbound Needle", Rarity = "Secret", Text = "NEW" },
				},
			},
			{
				Kind = "Notes",
				Title = "Easier to evolve",
				Items = {
					"A die's evolution item now drops from every Ranger level of its own map, with better odds on higher levels.",
					"A map's Ranger levels open once you have cleared its Story stages.",
					"The Evolve menu lists your dice like Trait Reroll does, rarest first.",
				},
			},
			{
				Kind = "Notes",
				Title = "Abilities and evolutions reworked",
				Items = {
					"Legendary, Mythic and Secret dice have an ultimate that is ready from pip 3, and even earlier once they are evolved.",
					"Evolutions hit much harder, and many add a new move.",
					"Secret dice that drop from bosses get their own cutscene.",
					"Agrys now drops more often in Rift Dungeon Infinite.",
				},
			},
			{
				Kind = "Dice",
				Title = "Mythic and Secret buffs",
				Desc = "Every Mythic die now has more base damage than any Legendary, and every Secret has more than any Mythic. Sokuno now puts more of its damage on its main target.",
				Items = {
					{ Id = "M01", Name = "Komysh", Tag = "BUFF" },
					{ Id = "M02", Name = "Tenjiru", Tag = "BUFF" },
					{ Id = "M03", Name = "Okoron", Tag = "BUFF" },
					{ Id = "M04", Name = "Gajou", Tag = "BUFF" },
					{ Id = "M05", Name = "Hasoko", Tag = "BUFF" },
					{ Id = "M06", Name = "Honamy", Tag = "BUFF" },
					{ Id = "S01", Name = "Sarpon", Tag = "BUFF" },
					{ Id = "S02", Name = "Sokuno", Tag = "BUFF" },
					{ Id = "S03", Name = "Monarch Jino", Tag = "BUFF" },
					{ Id = "S04", Name = "Agrys", Tag = "BUFF" },
				},
			},
			{
				Kind = "Notes",
				Title = "Weapons are gone. Tap to hit!",
				Desc = "Fight bosses with your bare hands, with nothing to equip.",
				Items = {
					"Tap or click a boss and your character dashes over and punches it. Hold to keep hitting.",
					"Fill the yellow bar under a boss's health to stun it. Your dice hit harder until it recovers.",
					"Tap the things bosses leave behind, like egg sacs, cocoons and snares, to break them early. Most of them hurt the boss too.",
					"A number above each one shows how many taps it still needs.",
					"If you owned the Icicle, you get 2,500 Gems for it.",
				},
			},
			{
				Kind = "Notes",
				Title = "New match screen",
				Items = {
					"Wave, health and MP now sit together at the top, with a new SUMMON button.",
					"On phones and tablets the dice are bigger on every map, and nothing covers your board.",
					"Your character stands still while you drag a die.",
				},
			},
			{
				Kind = "Notes",
				Title = "28-day Daily rewards",
				Desc = "The Daily calendar is now 28 days long, and you can scroll ahead to see what is coming.",
				Items = {
					"Day 2 now gives a random Legendary die.",
					"Every seventh day is a milestone with much bigger rewards.",
					"Your next reward opens 20 hours after the last one. A missed day only waits for you, nothing is lost.",
				},
			},
			{
				Kind = "Notes",
				Title = "Rewards while you are away",
				Items = {
					"New Away Chest: it fills with up to 2,500 Gems, 5 Trait Crystals and 5,000 Gold, even while you are offline. It is full after 24 hours.",
					"New AFK Chamber: stay idle in the lobby for 15 minutes and you earn Gems and Gold every 5 minutes. VIP and Roblox Plus players earn more.",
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
				Kind = "Items",
				Title = "Potions you can keep",
				Desc = "Roll Potions now go into your Consumables and wait there until you use them. Each one adds 30 minutes.",
				Items = {
					{ Kind = "Item", Id = "PotionRoll", Label = "Roll", Rarity = "Rare", Text = "NEW" },
				},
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
				Title = "Story, Challenges and Ranger",
				Items = {
					"Won a stage? Press NEXT STAGE to go straight to the next one.",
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
				Kind = "Enemies",
				Title = "New boss visuals",
				Desc = "Every boss has new attack effects and animations, and uses its first ability 3 seconds after it appears.",
				Items = bosses,
			},
			spiralEnemies,
			{
				Kind = "Notes",
				Title = "New dice visuals",
				Desc = `All {#betaDice} dice have new ability effects.`,
				Items = {
					"Tonkuma, one of your first dice, has an ability you can tap from pip 1: it smashes and stuns the three front enemies.",
				},
			},
			{
				Kind = "Notes",
				Title = "Shop changes",
				Items = {
					"New 3x Speed pass: adds a 3x button to your matches. In Co-op, you get 3x as long as your partner picks 2x or faster.",
					"Every Gem pack costs about 75% less.",
					"You can now buy the Mythic Bundle up to 3 times.",
					"The Auto Roll pass now costs 99 Robux, down from 199.",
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
				Kind = "Notes",
				Title = "Menus and lobby",
				Items = {
					"Picking a die or a Co-op partner now opens inside the menu instead of a pop-up.",
					"Raid Tokens sit next to your other currencies, and the small gear there picks which ones you see.",
					"On phones, the dash button sits right beside the jump button.",
					"The player list shows where everyone is, including players in a match.",
					"Spiral Town has its own leaderboard.",
					"Top Waves seasons now last 30 days, with a countdown over the reward chest and much bigger placement rewards.",
					"Dashing no longer leaves you stuck inside walls and props.",
					"Secret dice announcements name the player who rolled them.",
					"New icons for shards, random dice, the Starter Pack and the Mythic Bundle.",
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
				Title = "Fixes",
				Items = {
					"1v1 matches wait until both players have loaded in.",
					"Matching dice no longer refuse to merge.",
					"Enemies can no longer be held in place forever.",
					"The camera no longer slowly zooms in during a match.",
					"Enemies in Rift Dungeon no longer flash bright white when hit.",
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
			{
				Kind = "Text",
				Title = "Spiral Town",
				Desc = "The third Story map is open. Something strange hums under the town tonight: spirits, visitors and three new bosses wait on six stages and Infinite.",
			},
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
				Desc = "Hasoko turns into any die you drag it onto, as long as both show the same pips, and both dice stay. Honamy gains a pip every 30 seconds and becomes a random die from your deck.",
				Items = { { Id = "M05", Name = "Hasoko", Tag = "NEW" }, { Id = "M06", Name = "Honamy", Tag = "NEW" } },
			},
			{
				Kind = "Text",
				Title = "Evolution",
				Desc = "Evolution is here. Take a Legendary, Mythic or Secret die of any level to the Evolver, pay with Essence, its own item and Gold, and it gets a big damage and speed boost plus new abilities. Mythic and Secret dice evolve twice.",
			},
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
				Desc = "Merging two of these in Solo or Co-op now does something extra. Kindo copies its strongest neighbour, Shakko gives a die a free pip, Mini Borru hatches a copy at pip 3 and Rangoko blasts every enemy in reach.",
				Items = {
					{ Id = "C15", Name = "Kindo", Tag = "BUFF" },
					{ Id = "C19", Name = "Shakko", Tag = "BUFF" },
					{ Id = "R03", Name = "Mini Borru", Tag = "BUFF" },
					{ Id = "E04", Name = "Rangoko", Tag = "BUFF" },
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
					"Balion now copies two pips less than the highest die on your board.",
					"Sarpon can pull the same enemy back only once every 3 seconds.",
					"Monarch Jino and Agrys fight harder while both are on your board, from 3 pips.",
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
		},
	},
	{
		Name = "BETA v0.01",
		Date = "Dec 20, 2026",
		Title = "Infinite Rooms",
		Banner = "BannerFrost",
		Sections = {
			{
				Kind = "Text",
				Title = "Infinite Rooms",
				Desc = "Enter World 2 and face a new roster of enemies and bosses.",
			},
			enemySection(Worlds.Info[2]),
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
		},
	},
})
