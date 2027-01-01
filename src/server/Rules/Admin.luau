local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)
local Dice = require(script.Parent.Parent.Config.Dice)
local EvoMats = require(script.Parent.Parent.Config.EvoMats)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)
local RollConfig = require(script.Parent.Parent.Config.Roll)
local Passes = require(script.Parent.Parent.Config.Passes)
local RangerConfig = require(script.Parent.Parent.Config.Ranger)
local Stages = require(script.Parent.Parent.Config.Stages)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)
local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local Economy = require(script.Parent.Economy)
local Pass = require(script.Parent.Pass)
local Evolution = require(script.Parent.Evolution)
local Progression = require(script.Parent.Parent.Config.Progression)
local ProfileSchema = require(script.Parent.ProfileSchema)
local Rewards = require(script.Parent.Rewards)
local Validate = require(script.Parent.Validate)

local Admin = {}
local ALLOWED_USERS = table.freeze({ [855002824] = true })
local CATALOGS = { Dice = Dice.Types, Shiny = Dice.Types, Items = Inventory.Items, Cosmetics = Inventory.Cosmetics }
local COUNTERS =
	{ Gold = true, Gems = true, TraitCrystals = true, RaidTokens = true, Lapis = true, Xp = true, MP = true }

function Admin.IsAllowed(userId: number): boolean
	return ALLOWED_USERS[userId] == true
end

-- RemoteGuard validator for AdminAnnounce (text): 1..120 bytes of valid UTF-8, no control characters.
function Admin.AnnounceShape(text): boolean
	return type(text) == "string"
		and #text >= 1
		and #text <= 120
		and utf8.len(text) ~= nil
		and not string.find(text, "%c")
end

-- RemoteGuard validator for AdminRoll (userId, rarity, count): count 0 clears the target's forced rarity.
function Admin.RollShape(userId, rarity, count): boolean
	return Validate.IsInt(userId, 1, 2 ^ 53 - 1)
		and type(rarity) == "string"
		and RollConfig.Pools[1].ByRarity[rarity] ~= nil
		and Validate.IsInt(count, 0, RollConfig.MaxCount * 10)
end

-- RemoteGuard validator for AdminBoss (userId, kind, variant, drop): kind Boss or Brute; variant "" or one of Bosses.All (either world).
function Admin.BossShape(userId, kind, variant, drop): boolean
	return Validate.IsInt(userId, 1, 2 ^ 53 - 1)
		and (kind == "Boss" or kind == "Brute")
		and type(drop) == "boolean"
		and type(variant) == "string"
		and (variant == "" or (kind == "Boss" and Bosses.IsVariant(variant)))
end

function Admin.Shape(action, userId, kind, id, quantity)
	if
		not Validate.IsInt(userId, 1, 2 ^ 53 - 1)
		or type(kind) ~= "string"
		or #kind > 13
		or type(id) ~= "string"
		or #id > 32
	then
		return false
	end
	if action == "Reset" then
		return kind == "" and id == "RESET" and quantity == 0
	end
	if action == "Unlock" then -- every die at its max level and every pass
		return kind == "All" and id == "UNLOCK" and quantity == 0
	end
	if action == "Evolution" then -- `quantity` of every evolution material
		return kind == "Items" and id == "EVOLUTION" and Validate.IsInt(quantity, 1, Economy.MAX)
	end
	if action == "World" then -- test hook: set the target's next run to World 1-4
		return kind == "World" and (id == "1" or id == "2" or id == "3" or id == "4") and quantity == 0
	end
	if action == "Stages" then -- clears every Story stage and Ranger level of every world
		return kind == "All" and id == "STAGES" and quantity == 0
	end
	if action == "FirstRun" then -- the first-run steps show again on the target's next Solo or Co-op run
		return kind == "All" and id == "FIRSTRUN" and quantity == 0
	end
	if action == "Level" then -- an owned die's level, up to its rarity's cap
		return kind == "Dice"
			and Dice.Types[id] ~= nil
			and Validate.IsInt(quantity, 1, Progression.MaxLevel(Dice.Types[id].rarity))
	end
	if action == "Evo" then -- an owned die's evolution stage, 0 = none
		return kind == "Dice" and Dice.Types[id] ~= nil and Validate.IsInt(quantity, 0, Evolution.MaxStage(id))
	end
	if action == "Trait" then -- an owned die's active trait: kind = the trait id, "" removes it
		return (kind == "" or TraitDefs.ById[kind] ~= nil) and Dice.Types[id] ~= nil and quantity == 0
	end
	if action == "Revoke" then
		return kind == "Dice" and #id > 0 and quantity == 1
	end
	if action ~= "Give" and action ~= "Take" then
		return false
	end
	if kind == "Passes" then
		return Passes[id] ~= nil and quantity == 1
	end
	if kind == "Titles" then -- any but the owner's; Take only takes back a given one, an earned title stays
		return TitleDefs.ById[id] ~= nil and id ~= "OWNER" and quantity == 1
	end
	if kind == "OdysseyPass" then -- what its two products give; Take starts the pass over
		return (id == "Premium" or id == "Skip") and quantity == 1
	end
	if not Validate.IsInt(quantity, 1, Economy.MAX) then
		return false
	end
	if COUNTERS[kind] then
		return id == ""
	end
	return CATALOGS[kind] ~= nil and #id > 0 and (quantity == 1 or (kind ~= "Cosmetics" and kind ~= "Shiny"))
end

function Admin.Apply(profile, action, kind, id, quantity)
	if action == "Unlock" then
		for dieId, die in Dice.Types do
			local entry = profile.Dice[dieId] or { Level = 1, Copies = 0 }
			entry.Level = Progression.MaxLevel(die.rarity)
			entry.Copies = math.max(entry.Copies, 100)
			profile.Dice[dieId] = entry
		end
		profile.TrialCleared = true
		for passId in Passes do
			profile.GrantedPasses[passId] = true
		end
		return true
	end
	if action == "Stages" then
		for world = 1, Worlds.Count do
			for stage = 1, Stages.Count do
				profile.StagesCleared[Stages.Flag(world, stage)] = true
			end
			for level = 1, RangerConfig.Levels do
				profile.StagesCleared[RangerConfig.Flag(world, level)] = true
			end
		end
		return true
	end
	if action == "FirstRun" then
		profile.Onboarded = false
		return true
	end
	if action == "Level" or action == "Evo" or action == "Trait" then
		local die = profile.Dice[id]
		if not die then
			return false, "NotOwned"
		end
		if action == "Level" then
			die.Level = quantity
		elseif action == "Evo" then
			die.Evo = if quantity > 0 then quantity else nil
		else
			die.Trait = if kind ~= "" then kind else nil
		end
		return true
	end
	if action == "Evolution" then
		local items = {}
		for itemId in EvoMats.Items do
			items[itemId] = quantity
		end
		return Rewards.Apply(profile, { Items = items })
	end
	if action == "Reset" then
		local fresh = ProfileSchema.Migrate(nil)
		-- Store metadata and paid receipt IDs survive a gameplay reset.
		fresh.profileRevision, fresh.sessionLease = profile.profileRevision, profile.sessionLease
		fresh.adminEditId = profile.adminEditId
		fresh.Receipts = profile.Receipts
		fresh.Gifts = profile.Gifts -- a reset must not re-arm a claimed global gift
		fresh.GrantedPasses = profile.GrantedPasses -- granted passes are entitlements, not progress
		table.clear(profile)
		for key, value in fresh do
			profile[key] = value
		end
		return true
	end
	if kind == "Passes" then
		if not Passes[id] then
			return false, "UnknownItem"
		end
		profile.GrantedPasses[id] = if action == "Give" then true else nil
		return true
	end
	if kind == "Titles" then
		if action == "Take" and not profile.Titles.Granted[id] then
			return false, "NotOwned"
		end
		profile.Titles.Granted[id] = if action == "Give" then true else nil
		return true
	end
	if kind == "OdysseyPass" then
		if action == "Give" then
			Pass.Give(profile, id)
		else
			profile.Pass = Pass.Clean(nil)
		end
		return true
	end
	if COUNTERS[kind] then
		local ok, value = Economy.Sum(profile[kind], if action == "Give" then quantity else -quantity)
		if not ok then
			return false, value
		end
		profile[kind] = value
		return true
	end
	local entry = CATALOGS[kind][id]
	if not entry then
		return false, "UnknownItem"
	end
	if action == "Give" then
		return Rewards.Apply(
			profile,
			{ [kind] = { [id] = if kind == "Cosmetics" or kind == "Shiny" then true else quantity } }
		)
	end
	if kind == "Cosmetics" then
		if not profile.Cosmetics.Owned[id] then
			return false, "NotOwned"
		end
		profile.Cosmetics.Owned[id] = nil
		if profile.Cosmetics.Equipped[entry.Slot] == id then
			profile.Cosmetics.Equipped[entry.Slot] = nil
		end
		return true
	end
	if kind == "Shiny" then
		if not profile.Items[TradeRules.Card(id)] then
			return false, "NotOwned"
		end
		profile.Items[TradeRules.Card(id)] = nil -- every card of it
		profile.CardNo[TradeRules.Card(id)] = nil
		return true
	end
	if kind == "Dice" then
		local die = profile.Dice[id]
		if not die then
			return false, "NotOwned"
		elseif action ~= "Revoke" and quantity <= die.Copies then
			die.Copies -= quantity
		elseif action ~= "Revoke" and quantity ~= die.Copies + 1 then
			return false, "Insufficient"
		elseif table.find(Dice.Deck, id) then
			return false, "StarterDie"
		else
			profile.Dice[id] = nil
			local slot = table.find(profile.Deck, id)
			if slot then
				for _, starter in Dice.Deck do
					if not table.find(profile.Deck, starter) then
						profile.Deck[slot] = starter
						break
					end
				end
			end
		end
		return true
	end
	local ok, code = Rewards.Apply(profile, { [kind] = { [id] = -quantity } })
	return ok, code
end

return Admin
