-- Server-only catalogue of Items (every stackable: shards, tomes, pouches) and Cosmetics by id. Ids key saved
-- counts, so they are never reused. Display fields match the Bag tabs. *tune* marks
-- placeholder numbers.
--   Sell = Gold paid per unit sold (absent: not sellable)
--   Use  = reward bundle (Rules/Rewards) granted per unit used
--   Potion = { Until = profile field, Seconds } : boost time one unit adds when used (Rules/Bag)
--   Icon = BagSprites key (absent: the tab glyph tinted by rarity)
--   Slot = cosmetic equip slot
local Dice = require(script.Parent.Dice)
local Validate = require(script.Parent.Parent.Rules.Validate)
local EvoMats = require(script.Parent.EvoMats)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)

local function entry(fields)
	if fields.Use then
		table.freeze(fields.Use)
	end
	if fields.Potion then
		table.freeze(fields.Potion)
	end
	return table.freeze(fields)
end

local Inventory = {}

-- Shard material id per die rarity: BagAction "Tablet" spends the die's own rarity shard for one spare copy of it.
Inventory.TabletOf = table.freeze({
	Common = "TabletCommon",
	Rare = "TabletRare",
	Epic = "TabletEpic",
	Legendary = "TabletLegendary",
	Mythic = "TabletMythic",
	Exclusive = "TabletExclusive",
	Secret = "TabletSecret",
})

Inventory.Items = table.freeze({
	TabletCommon = entry({
		Name = "Common Shard",
		Rarity = "Common",
		Description = "Turn one shard into one spare copy of a Common die you own.",
	}),
	TabletRare = entry({
		Name = "Rare Shard",
		Rarity = "Rare",
		Description = "Turn one shard into one spare copy of a Rare die you own.",
	}),
	TabletEpic = entry({
		Name = "Epic Shard",
		Rarity = "Epic",
		Description = "Turn one shard into one spare copy of an Epic die you own.",
	}),
	TabletLegendary = entry({
		Name = "Legendary Shard",
		Rarity = "Legendary",
		Description = "Turn one shard into one spare copy of a Legendary die you own.",
	}),
	TabletMythic = entry({
		Name = "Mythic Shard",
		Rarity = "Mythic",
		Description = "Turn one shard into one spare copy of a Mythic die you own.",
	}),
	TabletSecret = entry({
		Name = "Secret Shard",
		Rarity = "Secret",
		Description = "Turn one shard into one spare copy of a Secret die you own.",
	}),
	TabletExclusive = entry({
		Name = "Exclusive Shard",
		Rarity = "Exclusive",
		Description = "Turn one shard into one spare copy of an Exclusive die you own. Drops in event modes like Odyssey.",
	}),
	DkMat1 = entry({
		Name = "Rift Shard",
		Rarity = "Common",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Rift Dungeon stage 1. Used to evolve dice.",
	}),
	DkMat2 = entry({
		Name = "Gate Fragment",
		Rarity = "Rare",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Rift Dungeon stage 2. Used to evolve dice.",
	}),
	DkMat3 = entry({
		Name = "Rank Core",
		Rarity = "Epic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Rift Dungeon stage 3. Used to evolve dice.",
	}),
	DkMat4 = entry({
		Name = "Shadow Essence",
		Rarity = "Legendary",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Rift Dungeon stage 4. Used to evolve dice.",
	}),
	DkMat5 = entry({
		Name = "Sovereign Crest",
		Rarity = "Mythic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Rift Dungeon stage 5. Used to evolve dice.",
	}),
	FpMat1 = entry({
		Name = "Lantern Ash",
		Rarity = "Common",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Infinite Rooms stage 1. Used to evolve dice.",
	}),
	FpMat2 = entry({
		Name = "Bamboo Talisman",
		Rarity = "Rare",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Infinite Rooms stage 2. Used to evolve dice.",
	}),
	FpMat3 = entry({
		Name = "Moon Fang",
		Rarity = "Epic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Infinite Rooms stage 3. Used to evolve dice.",
	}),
	FpMat4 = entry({
		Name = "Wisteria Bloom",
		Rarity = "Legendary",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Infinite Rooms stage 4. Used to evolve dice.",
	}),
	FpMat5 = entry({
		Name = "Crescent Core",
		Rarity = "Mythic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Infinite Rooms stage 5. Used to evolve dice.",
	}),
	W3Mat1 = entry({
		Name = "Lucky Charm",
		Rarity = "Common",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Spiral Town stage 1. Used to evolve dice.",
	}),
	W3Mat2 = entry({
		Name = "Jar Slime",
		Rarity = "Rare",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Spiral Town stage 2. Used to evolve dice.",
	}),
	W3Mat3 = entry({
		Name = "Ghost Orb",
		Rarity = "Epic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Spiral Town stage 3. Used to evolve dice.",
	}),
	W3Mat4 = entry({
		Name = "Alien Cell",
		Rarity = "Legendary",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Spiral Town stage 4. Used to evolve dice.",
	}),
	W3Mat5 = entry({
		Name = "Psychic Core",
		Rarity = "Mythic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Spiral Town stage 5. Used to evolve dice.",
	}),
	W4Mat1 = entry({
		Name = "Curse Shard",
		Rarity = "Common",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Cursed School stage 1. Used to evolve dice.",
	}),
	W4Mat2 = entry({
		Name = "Talisman Scrap",
		Rarity = "Rare",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Cursed School stage 2. Used to evolve dice.",
	}),
	W4Mat3 = entry({
		Name = "Cursed Knot",
		Rarity = "Epic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Cursed School stage 3. Used to evolve dice.",
	}),
	W4Mat4 = entry({
		Name = "Barrier Seal",
		Rarity = "Legendary",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Cursed School stage 4. Used to evolve dice.",
	}),
	W4Mat5 = entry({
		Name = "Void Crest",
		Rarity = "Mythic",
		Kind = "Material", -- the Items menu's Materials tab; the evolving system spends it
		Description = "Earned by clearing Cursed School stage 5. Used to evolve dice.",
	}),
	GoldPouch = entry({
		Name = "Gold Pouch",
		Rarity = "Common",
		Description = "Open it for 200 Gold.",
		Icon = "Coins",
		Use = { Gold = 200 }, -- *tune*; no Sell: it already is Gold
	}),
	-- Not "Tablet...": ids that start so are shards everywhere.
	PotionRoll = entry({
		Name = "Roll Potion",
		Rarity = "Rare",
		Description = "x1.5 luck for Legendary and better dice while it lasts. Each one adds 30 minutes.",
		Potion = { Until = "RollPotionUntil", Seconds = 1800, After = "SuperRollUntil" },
	}),
	PotionSuper = entry({
		Name = "Super Roll Potion",
		Rarity = "Mythic",
		Description = "x2 luck for Legendary and better dice while it lasts. Each one adds 30 minutes. A running Roll Potion waits for it.",
		Potion = { Until = "SuperRollUntil", Seconds = 1800, Pauses = "RollPotionUntil" },
	}),
})

-- The item each potion reward (Config/Shop, Daily and Quests, written in seconds) is paid as.
Inventory.PotionOf = table.freeze({ RollPotion = "PotionRoll", SuperRollPotion = "PotionSuper" })

Inventory.Cosmetics = table.freeze({
	ThornDice = entry({
		Name = "Thornbark Dice",
		Rarity = "Rare",
		Type = "Dice Skin (Cosmetic)",
		Slot = "DiceSkin",
		Description = "Bark-brown faces bound in thorny vines.",
	}),
	SproutCap = entry({
		Name = "Sprout Cap",
		Rarity = "Uncommon",
		Type = "Hat (Cosmetic)",
		Slot = "Hat",
		Description = "A little green sprout that bobs as you walk.",
	}),
	FireflyTrail = entry({
		Name = "Firefly Trail",
		Rarity = "Epic",
		Type = "Effect (Cosmetic)",
		Slot = "Effect",
		Description = "A drift of fireflies follows your dice.",
	}),
})

do -- evolution materials (Config/EvoMats) and trade cards join the Items map
	local merged = table.clone(Inventory.Items)
	for id, def in EvoMats.Items do
		merged[id] = entry({ Name = def.Name, Rarity = def.Rarity, Kind = def.Kind, Description = def.Description })
	end
	for die, def in Dice.Types do -- the cards players trade (Shared/TradeRules)
		local id = TradeRules.Card(die)
		merged[id] = entry({
			Name = `Shiny {def.name} Card`,
			Rarity = def.rarity,
			Kind = "Card",
			Description = `Own at least 1 to switch the Shiny look of {def.name} on or off in the Dice menu.`
				.. (if TradeRules.CanTrade(id) then " Trade it from the player list." else ""),
		})
	end
	Inventory.Items = table.freeze(merged)
end

-- Ids share one namespace with each other and with dice (letter + two digits).
local seen = {}
for _, map in { Inventory.Items, Inventory.Cosmetics } do
	for id, item in map do
		assert(string.match(id, "^[A-Za-z0-9]+$") and #id <= 16, "Inventory: bad id " .. id)
		assert(
			not seen[id] and Dice.Types[id] == nil and not string.match(id, "^[A-Z]%d%d$"),
			"Inventory: id taken " .. id
		)
		assert(item.Sell == nil or Validate.IsInt(item.Sell, 1, Validate.MAX_INT), "Inventory: bad Sell on " .. id)
		seen[id] = true
	end
end

return table.freeze(Inventory)
