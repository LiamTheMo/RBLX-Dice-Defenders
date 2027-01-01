-- Settings store: registry shape, cleaning, set/reset, change signal, mute, format.

local SettingsLogic =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Settings.SettingsLogic)

test("registry", function()
	local seen, perTab = {}, {}
	for _, def in SettingsLogic.DEFS do
		expect(not seen[def.id], "duplicate " .. def.id)
		seen[def.id] = true
		perTab[def.tab] = (perTab[def.tab] or 0) + 1
		expectEq(SettingsLogic.clean(def, def.default), def.default, "default valid " .. def.id)
		expectEq(SettingsLogic.byId[def.id], def, "byId " .. def.id)
	end
	for tab, n in { AUDIO = 6, GAMEPLAY = 10, GRAPHICS = 9, SOCIAL = 6, HIDDEN = 7 } do
		expectEq(perTab[tab], n, tab)
	end
	expectEq(table.concat(SettingsLogic.TABS, ","), "AUDIO,GAMEPLAY,GRAPHICS,SOCIAL", "tab order")
end)

test("clamp and step", function()
	SettingsLogic.resetAll()
	for _, c in { { "uiScale", 73, 75 }, { "uiScale", 200, 100 }, { "uiScale", 10, 70 }, { "sfxVolume", 27.4, 25 } } do
		expect(SettingsLogic.set(c[1], c[2]), "accepted " .. c[1])
		expectEq(SettingsLogic.get(c[1]), c[3], c[1] .. " " .. c[2])
	end
end)

test("bad input rejected, state unchanged, no signal", function()
	SettingsLogic.resetAll()
	local fired = 0
	local off = SettingsLogic.onChanged(function()
		fired += 1
	end)
	local bad = {
		{ "uiScale", 0 / 0 },
		{ "uiScale", math.huge },
		{ "uiScale", -math.huge },
		{ "uiScale", "80" },
		{ "uiScale", true },
		{ "shadows", 1 },
		{ "effectsQuality", "Ultra" },
		{ "nope", true },
	}
	for _, c in bad do
		expect(not SettingsLogic.set(c[1], c[2]), "rejected " .. c[1] .. " " .. tostring(c[2]))
	end
	expectEq(SettingsLogic.get("uiScale"), 100, "uiScale kept")
	expectEq(SettingsLogic.get("shadows"), true, "shadows kept")
	expectEq(SettingsLogic.get("effectsQuality"), "High", "quality kept")
	expectEq(SettingsLogic.get("nope"), nil, "unknown id")
	expectEq(fired, 0, "no signal")
	off()
end)

test("signal once per real change; disconnect; throwing listener", function()
	SettingsLogic.resetAll()
	local log = {}
	local off = SettingsLogic.onChanged(function(id, value)
		table.insert(log, id .. "=" .. tostring(value))
	end)
	local bomb = SettingsLogic.onChanged(function()
		error("boom")
	end)
	expect(SettingsLogic.set("shadows", false), "set")
	expect(SettingsLogic.set("shadows", false), "same value still accepted")
	expectEq(#log, 1, "once")
	expectEq(log[1], "shadows=false", "payload")
	expectEq(SettingsLogic.get("shadows"), false, "stored despite throwing listener")
	SettingsLogic.set("uiScale", 72) -- cleans to 70
	SettingsLogic.set("uiScale", 70)
	expectEq(#log, 2, "cleaned-equal value is not a change")
	off()
	bomb()
	SettingsLogic.set("shadows", true)
	expectEq(#log, 2, "disconnected")
end)

test("resetTab and resetAll", function()
	SettingsLogic.resetAll()
	SettingsLogic.set("shadows", false)
	SettingsLogic.set("masterVolume", 10)
	local log = {}
	local off = SettingsLogic.onChanged(function(id)
		table.insert(log, id)
	end)
	SettingsLogic.resetTab("GRAPHICS")
	expectEq(SettingsLogic.get("shadows"), true, "graphics reset")
	expectEq(SettingsLogic.get("masterVolume"), 10, "audio untouched")
	expectEq(#log, 1, "fired once per changed setting")
	SettingsLogic.resetAll()
	expectEq(SettingsLogic.get("masterVolume"), 100, "all reset")
	expectEq(#log, 2, "only the changed one fired")
	off()
end)

test("format", function()
	SettingsLogic.resetAll()
	expectEq(SettingsLogic.format("shadows"), "On", "on")
	expectEq(SettingsLogic.format("shadows", false), "Off", "off")
	expectEq(SettingsLogic.format("sfxVolume"), "85%", "percent")
	expectEq(SettingsLogic.format("effectsQuality"), "High", "select")
end)

test("removed defs", function()
	for _, id in { "language", "rangeRings", "autoSkipWaves", "effectScale", "highContrast", "notifications" } do
		expect(SettingsLogic.byId[id] == nil, id .. " has no def")
		expectEq(SettingsLogic.get(id), nil, id .. " get")
	end
end)

test("fromFraction", function()
	expectEq(SettingsLogic.fromFraction("uiScale", 0), 70, "min")
	expectEq(SettingsLogic.fromFraction("uiScale", 1), 100, "max")
	expectEq(SettingsLogic.fromFraction("uiScale", 0.5), 85, "mid")
	expectEq(SettingsLogic.fromFraction("uiScale", 0.52), 85, "snaps down")
	expectEq(SettingsLogic.fromFraction("uiScale", 0.6), 90, "snaps up")
	expectEq(SettingsLogic.fromFraction("uiScale", -3), 70, "clamps low")
	expectEq(SettingsLogic.fromFraction("uiScale", 9), 100, "clamps high")
	expectEq(SettingsLogic.fromFraction("masterVolume", 0.333), 35, "0..100")
	expectEq(SettingsLogic.fromFraction("uiScale", 0 / 0), nil, "NaN")
	expectEq(SettingsLogic.fromFraction("shadows", 0.5), nil, "not a slider")
	expectEq(SettingsLogic.fromFraction("nope", 0.5), nil, "unknown id")
end)

test("reducedMotion: the Reduce Motion switch or Effects Quality Low", function()
	SettingsLogic.resetAll()
	expectEq(SettingsLogic.get("reducedMotion"), false, "High is full motion")
	SettingsLogic.set("effectsQuality", "Low")
	expectEq(SettingsLogic.get("reducedMotion"), true, "Low is reduced")
	SettingsLogic.set("effectsQuality", "Medium")
	expectEq(SettingsLogic.get("reducedMotion"), false, "Medium is full motion")
	SettingsLogic.set("reduceMotion", true)
	expectEq(SettingsLogic.get("reducedMotion"), true, "the switch")
	SettingsLogic.resetAll()
end)

test("Performance Mode forces the low values and gives the player's own back", function()
	SettingsLogic.resetAll()
	SettingsLogic.set("effectsQuality", "Medium")
	SettingsLogic.set("lobbyDice", "Off")
	local log = {}
	local off = SettingsLogic.onChanged(function(id)
		log[id] = true
	end)
	SettingsLogic.set("performanceMode", true)
	for id, low in SettingsLogic.LOW do
		expect(SettingsLogic.clean(SettingsLogic.byId[id], low) ~= nil, "a real value for " .. id)
		expect(log[id], "listeners told about " .. id)
		expect(SettingsLogic.locked(id), "locked " .. id)
		if id ~= "lobbyDice" then
			expectEq(SettingsLogic.get(id), low, id)
		end
	end
	expectEq(SettingsLogic.get("lobbyDice"), "Off", "never raised")
	expectEq(SettingsLogic.get("reducedMotion"), true, "calms motion like Low")
	expect(not SettingsLogic.locked("screenShake"), "others stay free")
	SettingsLogic.set("performanceMode", false)
	expectEq(SettingsLogic.get("effectsQuality"), "Medium", "own quality back")
	expectEq(SettingsLogic.get("shadows"), true, "own shadows back")
	off()
	SettingsLogic.resetAll()
end)

test("mute silences without changing the saved volume", function()
	SettingsLogic.resetAll()
	SettingsLogic.set("masterVolume", 60)
	local log = {}
	local off = SettingsLogic.onChanged(function(id, value)
		table.insert(log, id .. "=" .. value)
	end)
	SettingsLogic.mute(true)
	SettingsLogic.mute(true)
	expectEq(SettingsLogic.get("masterVolume"), 0, "reads silent")
	SettingsLogic.mute(false)
	expectEq(SettingsLogic.get("masterVolume"), 60, "back")
	expectEq(
		table.concat(log, ","),
		"masterVolume=60,masterVolume=60",
		"listeners told once each way, with the real value"
	)
	off()
	SettingsLogic.resetAll()
end)

test("every drawn setting has an icon", function()
	local Sprites =
		require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Settings.SettingsSprites)
	for _, def in SettingsLogic.DEFS do
		if def.tab ~= "HIDDEN" then
			expect(Sprites[def.id], "icon for " .. def.id)
		end
	end
end)
