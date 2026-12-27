-- Ability lines (Shared/PipText, Shared/PipAbilities) as the Bag shows them. The lines themselves are checked in kits.spec.

local Shared = game:GetService("ReplicatedStorage").Shared
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)
local PipTiers = require(Shared.PipTiers)
local DiceTab = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Bag.Tabs.Dice)

test("a template takes its numbers from the move and its effects; an unknown field shows ?", function()
	local move = { every = 4, effects = { { mul = 1.5, secs = 2 }, { add = 0.125 } } }
	expectEq(
		PipText.render("Every {every:ord} hit: {fx1.mul:pct} for {fx1.secs:secs}", move),
		"Every 4th hit: 150% for 2s"
	)
	expectEq(PipText.render("+{fx2.add:pct}", move), "+12.5%")
	expectEq(PipText.render("{fx3.mul:pct}", move), "?")
end)

test("rows: hit, skill, merge, then the ultimate and one line per evolution; nothing for an unknown die", function()
	local function keys(id)
		local out = {}
		for _, row in PipAbilities.rows(id) do
			table.insert(out, row.Key)
		end
		return table.concat(out, " ")
	end
	expectEq(keys("C01"), "hit skill merge")
	expectEq(keys("M04"), "hit skill merge ult evo1 evo2")
	expectEq(PipAbilities.rows("X99"), nil)
end)

test("Bag detail: an unlocked die carries its ability lines, a locked one keeps its note", function()
	local open = DiceTab.Detail({ Id = "C01", Name = "x", Level = 1, LevelMax = 5, Copies = 0, Ability = "a" })
	expectEq(#open.Tiers, 3, "lines")
	local locked = DiceTab.Detail({ Id = "C01", Name = "x", Level = 1, Locked = true, Note = "n", Copies = 0 })
	expectEq(locked.Tiers, nil, "locked")
end)

test("stat bonus text of an evolution", function()
	expectEq(PipTiers.Text(PipTiers.Rows[2]), "+8% damage, +4% attack speed.", "text format")
end)
