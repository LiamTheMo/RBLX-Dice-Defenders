-- Pip ability tiers: one entry per die, base = the Dice.luau description, empty tiers are locked rows.

local PipAbilities = require(game:GetService("ReplicatedStorage").Shared.PipAbilities)
local PipTiers = require(game:GetService("ReplicatedStorage").Shared.PipTiers)
local Dice = require(game:GetService("ServerScriptService").Server.Config.Dice)
local DiceTab = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Bag.Tabs.Dice)

test("every die id has an entry, and no entry is orphaned", function()
	local n = 0
	for id in Dice.Types do
		n += 1
		expect(PipAbilities.Dice[id] ~= nil, "missing " .. id)
	end
	for id in PipAbilities.Dice do
		expect(Dice.Types[id] ~= nil, "orphan " .. id)
	end
	expectEq(n, 64, "dice count")
end)

test("base text equals the Config description", function()
	for id, info in Dice.Types do
		expectEq(PipAbilities.Dice[id].base, info.description, id)
	end
end)

test("rows: four pip tiers at pips 1, 3, 5, 7, then one EVO row per evolution (Legendary and up only)", function()
	local rows = PipAbilities.rows("L02")
	expectEq(#rows, 5, "one evolution")
	expectEq(rows[1].Label .. rows[2].Label .. rows[3].Label .. rows[4].Label, "1-23-45-67", "labels")
	expectEq(rows[1].Pips + rows[2].Pips + rows[3].Pips + rows[4].Pips, 16, "pips 1,3,5,7")
	expect(not rows[1].Locked and rows[1].Text == Dice.Types.L02.description, "base row")
	expect(rows[5].Pips == 7 and rows[5].Label == "EVO" and not rows[5].Locked, "evo row sits on the pip 7 star")
	local two = PipAbilities.rows("M04")
	expectEq(#two, 6, "second evolution")
	expectEq(two[5].Label .. "|" .. two[6].Label, "EVO 1|EVO 2", "evo labels")
	expectEq(#PipAbilities.rows("C06"), 4, "Common: no evo row")
	expectEq(#PipAbilities.rows("E04"), 4, "Epic: no evo row")
	expectEq(PipAbilities.rows("ZZZ"), nil, "unknown id")
end)

test("every die's pip and evo rows match the data they describe (no drift, none locked)", function()
	local Data = require(game:GetService("ServerScriptService").Server.Config.Movesets)
	for id, info in Dice.Types do
		local rows = PipAbilities.rows(id)
		local want = 4
		if PipTiers.EvoRarities[info.rarity] then
			want += if PipTiers.SecondEvo[id] then 2 else 1
		end
		expectEq(#rows, want, id .. " row count")
		for i, row in rows do
			expect(not row.Locked and row.Text ~= "", id .. " row " .. i .. " is written")
		end
		if Data.Dice[id] == nil then -- a placeholder die: its text IS the PipTiers row
			for i = 1, 3 do
				expectEq(rows[i + 1].Text, PipTiers.Text(PipTiers.Rows[i]), id .. " pip row " .. i)
			end
			for stage = 1, want - 4 do
				expectEq(rows[4 + stage].Text, PipTiers.Text(PipTiers.Evo[stage]), id .. " evo row " .. stage)
			end
		end
	end
	for _, row in PipTiers.Rows do
		expect(row.placeholder == true, "pip rows are marked placeholder")
	end
	for _, row in PipTiers.Evo do
		expect(row.placeholder == true, "evo rows are marked placeholder")
	end
	expectEq(PipTiers.Text(PipTiers.Rows[2]), "+8% damage, +4% attack speed.", "text format")
end)

test("Bag detail: an unlocked die carries Tiers, a locked one keeps its note", function()
	local open = DiceTab.Detail({ Id = "C01", Name = "x", Level = 1, LevelMax = 5, Copies = 0, Ability = "a" })
	expectEq(#open.Tiers, 4, "tiers")
	local locked = DiceTab.Detail({ Id = "C01", Name = "x", Level = 1, Locked = true, Note = "n", Copies = 0 })
	expectEq(locked.Tiers, nil, "locked")
end)
