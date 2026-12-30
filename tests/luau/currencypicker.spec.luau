-- The lobby's currency choices: saved, on for a new player, kept by a settings reset, and never drawn in the Settings menu.

local SettingsLogic =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Settings.SettingsLogic)
local ProfileSchema = require(game:GetService("ServerScriptService").Server.Rules.ProfileSchema)

local IDS = { "showGold", "showGems", "showTraitCrystals", "showRaidTokens", "showLapis" }

test("every currency shows by default and a choice survives a reset", function()
	for _, id in IDS do
		expectEq(SettingsLogic.get(id), true, id)
		expect(not table.find(SettingsLogic.TABS, SettingsLogic.byId[id].tab), "not in the menu " .. id)
	end
	expect(SettingsLogic.set("showGold", false), "accepted")
	SettingsLogic.resetAll()
	expectEq(SettingsLogic.get("showGold"), false, "kept")
	SettingsLogic.set("showGold", true)
end)

test("the choices are saved in the profile", function()
	local p = ProfileSchema.Migrate({ Version = 24, Settings = { showGold = false, showRaidTokens = "no" } })
	expectEq(p.Settings.showGold, false, "kept")
	expectEq(p.Settings.showRaidTokens, nil, "bad value dropped")
end)

test("at most five currencies stand in the row, in list order, and only owned ones count", function()
	local Picker = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.CurrencyPicker)
	local items = {}
	for i = 1, 7 do
		items[i] = { Id = "c" .. i }
	end
	local shown, n = Picker.shown(items, function(id)
		return id ~= "c2"
	end, function(item)
		return item.Id ~= "c3"
	end)
	expectEq(n, Picker.MAX, "full")
	expect(shown.c1 and shown.c7 and not shown.c2 and not shown.c3, "off and unowned ones leave their place to others")
	_, n = Picker.shown(items, function()
		return true
	end, function()
		return true
	end)
	expectEq(n, 5, "never more than five")
end)
