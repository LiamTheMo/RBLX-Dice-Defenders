-- The Index menu's lists: every die has a source and is shown as it should be, every enemy has a picture, and every boss ability is
-- said in full (an op without words would silently leave a hole in its sentence).

local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local BossKits = require(Shared.BossKits)
local Catalog = require(Server.Rules.Catalog)
local IndexLogic = require(Controllers.Index.IndexLogic)
local Portraits = require(Controllers.BossPortraitSprites)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Raids = require(Server.Rules.Raids)

local catalog = Catalog.Build()

test("dice: every one has a source; a Secret you do not have is hidden, a found one is not", function()
	local meta = { Dice = { { Id = "C01", Copies = 3, Level = 2 } }, Raids = Raids.View(ProfileSchema.Default()) }
	local rows, found = IndexLogic.dice(catalog, meta)
	expectEq(found, 1, "one found")
	expect(#rows > 70, "the whole collection but the event dice: " .. #rows)
	local special = {}
	for _, row in rows do
		expectEq(row.Hidden, row.Rarity == "Secret", "hidden " .. row.Id)
		expect(row.Damage and row.Speed and row.Target, "facts " .. row.Id)
		if IndexLogic.source(row.Id, catalog, meta) == "Special reward" then
			table.insert(special, row.Id)
		end
	end
	expectEq(table.concat(special, " "), "", "no die without a place to get it")
	local first = rows[1]
	expect(first.Id == "C01" and first.Found and first.Level == 2, "the owned Common first")
	local again = IndexLogic.dice(catalog, { Dice = { { Id = "S01", Copies = 1, Level = 1 } } })
	for _, row in again do
		if row.Id == "S01" then
			expect(row.Found and not row.Hidden, "an owned Secret is shown")
		end
	end
	expectEq(#IndexLogic.dice(nil, nil), 0, "nothing loaded yet")
end)

test("enemies: every world, raid and Odyssey boss has a picture and a role", function()
	local function portrait(model)
		return Portraits[model] ~= nil
	end
	local groups = IndexLogic.enemies(portrait, true)
	local bosses = 0
	for _, group in groups do
		expect(#group.Rows > 0, group.Name .. " is not empty")
		for _, row in group.Rows do
			expect(IndexLogic.Role[row.Role] ~= nil, row.Name .. " role")
			expect(portrait(row.Model), row.Name .. " picture")
			if row.Role == "Boss" then
				bosses += 1
				expect(#IndexLogic.abilities(row.World, row.Look) > 0, row.Name .. " abilities")
			end
		end
	end
	expect(bosses >= 12, "bosses " .. bosses)
	expect(#IndexLogic.enemies(portrait, false) == #groups - 1, "Odyssey stays out until the event is open")
end)

test("abilities: every op of every boss has words", function()
	for kitName, kit in BossKits.Kits do
		for _, phase in kit.Phases do
			for _, id in phase.Abilities do
				local ability = BossKits.Ability(kitName, id)
				for _, op in ability.Ops do
					local one = IndexLogic.abilityText({ Ops = { op } })
					expect(#one > 1 and not string.find(one, "nil", 1, true), `{kitName} {id} {op.Op}: "{one}"`)
				end
			end
		end
	end
end)
