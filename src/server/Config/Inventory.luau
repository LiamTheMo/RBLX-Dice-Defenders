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
	Secret = "TabletSecret",
})

Inventory.Items = table.freeze({
	TabletCommon = entry({
		Name = "Common Shard",
		Rarity = "Common",
		Description = "Select an owned Common die in the Dice tab to turn one shard into one spare copy.",
	}),
	TabletRare = entry({
		Name = "Rare Shard",
		Rarity = "Rare",
		Description = "Select an owned Rare die in the Dice tab to turn one shard into one spare copy.",
	}),
	TabletEpic = entry({
		Name = "Epic Shard",
		Rarity = "Epic",
		Description = "Select an owned Epic die in the Dice tab to turn one shard into one spare copy.",
	}),
	TabletLegendary = entry({
		Name = "Legendary Shard",
		Rarity = "Legendary",
		Description = "Select an owned Legendary die in the Dice tab to turn one shard into one spare copy.",
	}),
	TabletMythic = entry({
		Name = "Mythic Shard",
		Rarity = "Mythic",
		Description = "Select an owned Mythic die in the Dice tab to turn one shard into one spare copy.",
	}),
	TabletSecret = entry({
		Name = "Secret Shard",
		Rarity = "Secret",
		Description = "Select an owned Secret die in the Dice tab to turn one shard into one spare copy.",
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
		Potion = { Until = "RollPotionUntil", Seconds = 1800 },
	}),
	PotionShard = entry({
		Name = "Shard Potion",
		Rarity = "Rare",
		Description = "x1.5 shard drops while it lasts. Each one adds 30 minutes.",
		Potion = { Until = "TabletPotionUntil", Seconds = 1800 },
	}),
})

-- The item each potion reward (Config/Shop, Daily and Quests, written in seconds) is paid as.
Inventory.PotionOf = table.freeze({ RollPotion = "PotionRoll", TabletPotion = "PotionShard" })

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

-- Weapons the player swings at enemies (the Bag's ITEMS > Weapons pills). Default = everyone owns it; the rest is
-- an upgrade unlock (no way to earn one yet). Attack is the verb; Effects are what a hit applies to the enemy, and
-- an effect from the same weapon never stacks (a re-hit only refreshes its timer). *tune*: Wounded's Duration.
--   Wounded = { Duration s, DamageMul }          enemy takes DamageMul x damage (multiplicative)
--   Bleed   = { Duration s, HpPctPerSec }        loses this % of its CURRENT hp each second
--   Slow    = { Duration s, Pct }                move speed reduced by Pct %
Inventory.Weapons = table.freeze({
	WoodenBat = table.freeze({
		Name = "Wooden Bat",
		Rarity = "Common",
		Type = "Weapon (Swing)",
		Default = true,
		Description = "Swing it at enemies to leave them wounded, so they take more damage.",
		Effects = table.freeze({ Wounded = table.freeze({ Duration = 10, DamageMul = 1.1 }) }),
	}),
	Icicle = table.freeze({
		Name = "Icicle",
		Rarity = "Rare",
		Type = "Weapon (Stab)",
		Description = "Stab enemies to make them bleed and slow them down. Obtained as an upgrade.",
		Effects = table.freeze({
			Bleed = table.freeze({ Duration = 10, HpPctPerSec = 0.5 }),
			Slow = table.freeze({ Duration = 10, Pct = 10 }),
		}),
	}),
})

do -- evolution materials (Config/EvoMats): essence stones and die relics join the Items map
	local merged = table.clone(Inventory.Items)
	for id, def in EvoMats.Items do
		merged[id] = entry({ Name = def.Name, Rarity = def.Rarity, Kind = def.Kind, Description = def.Description })
	end
	Inventory.Items = table.freeze(merged)
end

-- Ids share one namespace with each other and with dice (letter + two digits).
local seen = {}
for _, map in { Inventory.Items, Inventory.Cosmetics, Inventory.Weapons } do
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
