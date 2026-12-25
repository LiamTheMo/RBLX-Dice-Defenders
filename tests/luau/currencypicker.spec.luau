-- The lobby's currency choices: saved, on for a new player, kept by a settings reset, and never drawn in the Settings menu.

local SettingsLogic =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Settings.SettingsLogic)
local ProfileSchema = require(game:GetService("ServerScriptService").Server.Rules.ProfileSchema)

local IDS = { "showGold", "showGems", "showTraitCrystals", "showRaidTokens" }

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
