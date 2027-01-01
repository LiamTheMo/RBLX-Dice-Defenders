-- Redeem codes (docs/GDD.md). Server-only: lives under ServerScriptService and is
-- never replicated. The Codes menu gets only the Public ones (Rules/Redeem.View); a secret code stays here until someone types it.
--
-- To add a code, append an entry:
--   Id        stable key saved in profiles. NEW and unique; never rename or reuse one.
--   Code      what players type, already upper case: A-Z, 0-9, '-' and '_' only, at
--             most 32 characters. Players may type it in any case.
--   Gold      Gold granted once per player.
--   Gems      optional Gems granted with it (one Rules/Rewards bundle).
--   TraitCrystals optional Trait Crystals (the Trait Master's reroll currency) in the same bundle.
--   RaidTokens optional Raid Tokens (the Raid Shop's currency) in the same bundle.
--   Items     optional { [itemId] = count } of Config/Inventory items (shards ...) in the same bundle.
--   Public    true = a ticket in the Codes menu that anyone claims with one press. Leave it out for a secret code (typed only).
--   Best      true = the big ticket on top of the menu (one code at a time).
--   Community true = not typeable: paid only by RedeemService.ClaimCommunity (the Rewards NPC), for group members.
--   StartsAt  optional os.time() seconds (UTC): before it the code reads as Invalid.
--   ExpiresAt optional os.time() seconds (UTC): from then on it reads as Expired.
-- To retire a code, set ExpiresAt. Never delete an entry: saved flags for ids not in
-- this list are dropped on load, so re-adding that Id later would pay out again.
local function code(fields)
	return table.freeze(fields)
end

local RETIRED = 1798675200 -- 2026-12-31 UTC (owner): every code before the raids is over

local List = table.freeze({
	code({
		Id = "beta",
		Code = "BETA",
		ExpiresAt = RETIRED,
		Public = true,
		Gold = 1500,
		Gems = 1000,
		Items = table.freeze({ TabletCommon = 10, TabletRare = 5, TabletEpic = 2, TabletLegendary = 1 }),
	}),
	code({
		Id = "release",
		Code = "RELEASE",
		ExpiresAt = RETIRED,
		Public = true,
		Gold = 2000,
		Gems = 1500,
		TraitCrystals = 5,
	}),
	code({
		Id = "leveling",
		Code = "LEVELING",
		ExpiresAt = RETIRED,
		Public = true,
		Gold = 5000,
		Gems = 3000,
		TraitCrystals = 15,
		Items = table.freeze({ TabletRare = 5, TabletEpic = 3, TabletLegendary = 1 }),
	}), -- world 1 code.
	code({
		Id = "slayer",
		Code = "SLAYER",
		ExpiresAt = RETIRED,
		Public = true,
		Gold = 5000,
		Gems = 5000,
		TraitCrystals = 25,
	}), -- world 2 code.
	code({
		Id = "10ccu",
		Code = "10CCU",
		ExpiresAt = RETIRED,
		Public = true,
		Gold = 15000,
		Gems = 7500,
		TraitCrystals = 40,
		Items = table.freeze({ TabletLegendary = 3, TabletMythic = 2 }),
	}), -- 10 players online: only CHRISTMAS pays more
	code({
		Id = "lobbyrevamp",
		Code = "LOBBYREVAMP",
		ExpiresAt = RETIRED,
		Public = true,
		Gold = 2500,
		Gems = 5000,
		TraitCrystals = 10,
	}), -- the new lobby: Gems to roll with
	code({
		Id = "spiral",
		Code = "SPIRAL",
		ExpiresAt = RETIRED,
		Public = true,
		Gold = 5000,
		Gems = 2500,
		TraitCrystals = 30,
		Items = table.freeze({ TabletLegendary = 2, TabletMythic = 1 }),
	}), -- world 3 code.
	code({
		Id = "raidlaunch",
		Code = "RAIDS",
		Public = true,
		Gold = 5000,
		Gems = 2500,
		TraitCrystals = 10,
		RaidTokens = 50,
	}), -- the raids: 50 tokens buy two Legendary evolution items in the Raid Shop
	code({
		Id = "christmas2026",
		Code = "CHRISTMAS",
		Public = true,
		Best = true,
		Gold = 25000,
		Gems = 12500,
		TraitCrystals = 60,
		RaidTokens = 25,
		Items = table.freeze({ TabletLegendary = 5, TabletMythic = 3, PotionRoll = 4 }),
	}), -- the holiday gift: the best code, more than 10CCU
	code({
		Id = "odyssey2026",
		Code = "ODYSSEY",
		Public = true,
		Gold = 10000,
		Gems = 5000,
		TraitCrystals = 30,
		Items = table.freeze({ TabletLegendary = 3, TabletMythic = 1, PotionRoll = 2 }),
	}), -- Legends of Uruk, and the Guidebook's last step: under half of CHRISTMAS
	code({
		Id = "community",
		Code = "COMMUNITY_REWARD",
		Gold = 1500,
		Gems = 1000,
		TraitCrystals = 10,
		RaidTokens = 25,
		Items = table.freeze({ PotionRoll = 2, TabletEpic = 10 }),
		Community = true,
	}), -- the Rewards NPC: join the group, favorite the game (CommunityLogic shows the same amounts)
})

local FIELDS = {
	Id = "string",
	Code = "string",
	Gold = "number",
	Gems = "number",
	TraitCrystals = "number",
	RaidTokens = "number",
	Public = "boolean",
	Best = "boolean",
	Community = "boolean",
	Items = "table",
	StartsAt = "number",
	ExpiresAt = "number",
}
local function whole(n: any): boolean
	return n == nil or (type(n) == "number" and n == math.floor(n) and n >= 0)
end

local ById, ByCode = {}, {}
for _, entry in List do
	for key, value in entry do -- a typo (Gem = 5) or a wrong type must fail at boot, not pay less or charge the player
		assert(FIELDS[key] == type(value), "Codes: bad field " .. tostring(key) .. " in " .. tostring(entry.Id))
	end
	assert(whole(entry.Gold) and (entry.Gold or 0) > 0, "Codes: Gold must be a positive whole number in " .. entry.Id)
	assert(whole(entry.Gems) and entry.Gems ~= 0, "Codes: Gems must be nil or a positive whole number in " .. entry.Id)
	assert(
		whole(entry.StartsAt) and whole(entry.ExpiresAt),
		"Codes: StartsAt / ExpiresAt must be whole seconds in " .. entry.Id
	)
	assert(ById[entry.Id] == nil and ByCode[entry.Code] == nil, "Codes: duplicate " .. entry.Id)
	ById[entry.Id] = entry
	ByCode[entry.Code] = entry
end

return table.freeze({ List = List, ById = table.freeze(ById), ByCode = table.freeze(ByCode) })
