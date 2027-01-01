-- The 92-die roster (docs/DICE_ROSTER_V3.md): counts, ids, names, every table that must know every die, evolution stages, and the admin
-- tools that let the owner grant any of them (Rules/Admin Give / Unlock / Revoke take their ids from Config/Dice, no whitelist).
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Admin = require(Server.Rules.Admin)
local Dice = require(Server.Config.Dice)
local Progression = require(Server.Config.Progression)
local Evolution = require(Server.Rules.Evolution)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Display = require(Shared.Display)
local PipAbilities = require(Shared.PipAbilities)
local PipTiers = require(Shared.PipTiers)
local DiceVfx = require(Controllers.Effects.Dice)

local COUNTS = { Common = 22, Rare = 18, Epic = 14, Legendary = 15, Mythic = 11, Secret = 11, Exclusive = 1 }
local PREFIX = { C = "Common", R = "Rare", E = "Epic", L = "Legendary", M = "Mythic", S = "Secret" }

test(
	"92 dice: the per-rarity counts, ids C01..S12, and a rarity that matches the id letter (an Exclusive die keeps S)",
	function()
		local counts, total = {}, 0
		for id, d in Dice.Types do
			total += 1
			counts[d.rarity] = (counts[d.rarity] or 0) + 1
			expectEq(
				PREFIX[id:sub(1, 1)],
				if d.rarity == "Exclusive" then "Secret" else d.rarity,
				id .. " letter = rarity"
			)
			expect(id:match("^%u%d%d$") ~= nil, id .. " shape")
		end
		expectEq(total, 92, "total")
		for rarity, n in COUNTS do
			expectEq(counts[rarity], n, rarity)
			for i = 1, if rarity == "Exclusive" then 0 else n do
				local id = ("%s%02d"):format(rarity == "Common" and "C" or rarity:sub(1, 1), i)
				expect(Dice.Types[id] ~= nil and Dice.Types[id].rarity == rarity, id .. " exists")
			end
		end
		expectEq(#Dice.Deck, 5, "starter deck")
		for i, id in { "C01", "C02", "C03", "C04", "C05" } do
			expectEq(Dice.Deck[i], id, "starter " .. i)
		end
	end
)

test(
	"every die has a Display row (unique name of at most 12 characters, same rarity), a PipAbilities entry and a VFX profile",
	function()
		local names = {}
		for id, d in Dice.Types do
			local row = Display.Dice[id]
			expect(row ~= nil, id .. " Display")
			expectEq(row.Name, d.name, id .. " Display name = Config name")
			expectEq(row.Rarity, d.rarity, id .. " Display rarity")
			expect(#row.Name <= 12, id .. " name length")
			expect(names[row.Name:lower()] == nil, id .. " duplicate name " .. row.Name)
			names[row.Name:lower()] = id
			expect(PipAbilities.rows(id) ~= nil, id .. " ability lines")
			expect(DiceVfx.Get(id) ~= nil, id .. " VFX profile")
		end
		for id in Display.Dice do
			expect(Dice.Types[id] ~= nil, id .. " Display row has no die")
		end
	end
)

test("evolution stages: Legendary one, Mythic and better two", function()
	for id, d in Dice.Types do
		local want = if d.rarity == "Legendary"
			then 1
			elseif table.find({ "Mythic", "Exclusive", "Secret" }, d.rarity) then 2
			else 0
		expectEq(Evolution.MaxStage(id), want, id)
		expectEq(PipTiers.SecondEvo[id] == true, want == 2, id .. " SecondEvo")
	end
end)

local function fresh()
	return ProfileSchema.Default()
end

test("admin Give takes every one of the 92 dice and unlocks it at Level 1", function()
	for id in Dice.Types do
		expect(Admin.Shape("Give", 1, "Dice", id, 1), id .. " passes the shape check")
		local p = fresh()
		expect(Admin.Apply(p, "Give", "Dice", id, 1), id .. " Give")
		expect(p.Dice[id] ~= nil and p.Dice[id].Level == 1, id .. " owned")
	end
	expectEq(Admin.Apply(fresh(), "Give", "Dice", "ZZZ", 1), false, "unknown id refused")
end)

test("admin Unlock owns all 92 dice at each rarity's top level; Revoke removes a non-starter die", function()
	local p = fresh()
	expect(Admin.Apply(p, "Unlock", "All", "UNLOCK", 0), "unlock")
	local n = 0
	for id, d in Dice.Types do
		n += 1
		expectEq(p.Dice[id].Level, Progression.MaxLevel(d.rarity), id .. " level")
	end
	expectEq(n, 92, "92 dice")
	expect(Admin.Apply(p, "Revoke", "Dice", "L07", 1), "revoke")
	expectEq(p.Dice.L07, nil, "gone")
	expectEq(select(2, Admin.Apply(p, "Revoke", "Dice", "C01", 1)), "StarterDie", "starters stay")
	expectEq(ProfileSchema.Migrate(p).Dice.S02 ~= nil, true, "the unlocked profile still loads with every die")
end)

test("every Mythic shows more base damage than any Legendary, every Secret more than any Mythic", function()
	local low, high = {}, {}
	for _, d in Dice.Types do
		low[d.rarity] = math.min(low[d.rarity] or math.huge, d.base)
		high[d.rarity] = math.max(high[d.rarity] or 0, d.base)
	end
	expect(low.Legendary > high.Epic, "Legendary over Epic")
	expect(low.Mythic > high.Legendary, "Mythic over Legendary")
	expect(low.Secret > high.Mythic, "Secret over Mythic")
end)
